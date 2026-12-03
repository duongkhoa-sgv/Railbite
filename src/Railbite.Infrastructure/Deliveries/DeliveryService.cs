using Microsoft.EntityFrameworkCore;
using Railbite.Application.Common.Exceptions;
using Railbite.Application.Deliveries;
using Railbite.Application.Deliveries.Dtos;
using Railbite.Domain.Entities;
using Railbite.Domain.Enums;
using Railbite.Infrastructure.Persistence;

namespace Railbite.Infrastructure.Deliveries;

public class DeliveryService : IDeliveryService
{
    private readonly AppDbContext _db;

    public DeliveryService(AppDbContext db)
    {
        _db = db;
    }

    public async Task<DeliveryDto> AssignAsync(
        Guid restaurantUserId,
        AssignDeliveryRequest request,
        CancellationToken ct = default)
    {
        var order = await _db.Orders
            .Include(o => o.Delivery)
            .FirstOrDefaultAsync(o => o.Id == request.OrderId, ct)
            ?? throw new NotFoundException("Order not found.");

        if (order.Status is not (OrderStatus.Approved or OrderStatus.DeliveryFailed))
        {
            throw new AppValidationException("Đơn hàng phải được xác nhận trước khi phân công giao hàng.");
        }

        if (order.Delivery is not null)
        {
            if (order.Status != OrderStatus.DeliveryFailed)
                throw new ConflictException("This order has already been assigned a delivery.");
        }

        var deliveryPerson = await _db.DeliveryPersons
            .FirstOrDefaultAsync(d => d.Id == request.DeliveryPersonId, ct)
            ?? throw new NotFoundException("Delivery person not found.");

        if (!deliveryPerson.IsActive)
        {
            throw new AppValidationException("Delivery person account is inactive.");
        }

        var now = DateTime.UtcNow;
        Delivery delivery;
        if (order.Delivery is not null)
        {
            delivery = order.Delivery;
            delivery.DeliveryPersonId = deliveryPerson.Id;
            delivery.AssignedAt = now;
            delivery.PickedUpAt = null;
            delivery.DeliveredAt = null;
        }
        else
        {
            delivery = new Delivery
            {
                OrderId = order.Id,
                DeliveryPersonId = deliveryPerson.Id,
                AssignedAt = now
            };
            _db.Deliveries.Add(delivery);
        }

        order.DeliveryPersonId = deliveryPerson.Id;
        order.Status = OrderStatus.OutForDelivery;
        order.UpdatedAt = now;

        await _db.SaveChangesAsync(ct);

        return new DeliveryDto
        {
            Id = delivery.Id,
            OrderId = order.Id,
            OrderNumber = order.OrderNumber,
            DeliveryPersonId = deliveryPerson.Id,
            DeliveryPersonName = deliveryPerson.Name,
            OrderStatus = order.Status,
            AssignedAt = delivery.AssignedAt,
            PickedUpAt = delivery.PickedUpAt,
            DeliveredAt = delivery.DeliveredAt
        };
    }

    public async Task<DeliveryDto?> GetByOrderIdAsync(Guid orderId, CancellationToken ct = default)
    {
        var delivery = await _db.Deliveries
            .Include(d => d.Order)
            .Include(d => d.DeliveryPerson)
            .FirstOrDefaultAsync(d => d.OrderId == orderId, ct);

        if (delivery is null)
        {
            return null;
        }

        return Map(delivery);
    }

    public async Task<IReadOnlyList<DeliveryDto>> GetMyDeliveriesAsync(
        Guid deliveryPersonId,
        CancellationToken ct = default)
    {
        var deliveries = await _db.Deliveries
            .Include(d => d.Order)
            .Include(d => d.DeliveryPerson)
            .Where(d => d.DeliveryPersonId == deliveryPersonId)
            .OrderByDescending(d => d.AssignedAt)
            .ToListAsync(ct);

        return deliveries.Select(Map).ToList();
    }

    public async Task<DeliveryDto> UpdateStatusAsync(
        Guid deliveryId,
        Guid deliveryPersonId,
        UpdateDeliveryStatusRequest request,
        CancellationToken ct = default)
    {
        var delivery = await _db.Deliveries
            .Include(d => d.Order)
            .Include(d => d.DeliveryPerson)
            .FirstOrDefaultAsync(d => d.Id == deliveryId, ct)
            ?? throw new NotFoundException("Delivery not found.");

        if (delivery.DeliveryPersonId != deliveryPersonId)
        {
            throw new AppValidationException("You are not assigned to this delivery.");
        }

        if (delivery.Order is null)
        {
            throw new NotFoundException("Associated order not found.");
        }

        if (delivery.Order.Status == OrderStatus.Cancelled)
        {
            throw new AppValidationException("Đơn hàng đã bị hủy.");
        }

        var now = DateTime.UtcNow;

        if (request.Status == OrderStatus.OutForDelivery)
        {
            delivery.PickedUpAt ??= now;
            delivery.Order.Status = OrderStatus.OutForDelivery;
        }
        else if (request.Status == OrderStatus.Delivered)
        {
            delivery.PickedUpAt ??= now;
            delivery.DeliveredAt = now;
            delivery.Order.Status = OrderStatus.Delivered;
        }
        else if (request.Status == OrderStatus.DeliveryFailed)
        {
            delivery.FailedAttempts += 1;
            delivery.Order.Status = delivery.FailedAttempts >= 2
                ? OrderStatus.Cancelled
                : OrderStatus.DeliveryFailed;
        }
        else
        {
            throw new AppValidationException("Invalid delivery status transition.");
        }

        delivery.Order.UpdatedAt = now;
        await _db.SaveChangesAsync(ct);

        return Map(delivery);
    }

    private static DeliveryDto Map(Delivery delivery)
    {
        return new DeliveryDto
        {
            Id = delivery.Id,
            OrderId = delivery.OrderId,
            OrderNumber = delivery.Order?.OrderNumber ?? string.Empty,
            DeliveryPersonId = delivery.DeliveryPersonId,
            DeliveryPersonName = delivery.DeliveryPerson?.Name ?? string.Empty,
            OrderStatus = delivery.Order?.Status ?? OrderStatus.Pending,
            AssignedAt = delivery.AssignedAt,
            PickedUpAt = delivery.PickedUpAt,
            DeliveredAt = delivery.DeliveredAt
        };
    }
}