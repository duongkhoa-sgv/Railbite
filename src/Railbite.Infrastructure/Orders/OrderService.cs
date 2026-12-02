using Microsoft.EntityFrameworkCore;
using Railbite.Application.Common.Exceptions;
using Railbite.Application.Orders;
using Railbite.Application.Orders.Dtos;
using Railbite.Domain.Entities;
using Railbite.Domain.Enums;
using Railbite.Infrastructure.Persistence;

namespace Railbite.Infrastructure.Orders;

public class OrderService : IOrderService
{
    private readonly AppDbContext _db;

    public OrderService(AppDbContext db) { _db = db; }

    public async Task<IReadOnlyList<OrderDto>> GetRestaurantOrdersAsync(Guid restaurantId, CancellationToken ct = default)
    {
        var rows = await _db.Orders
            .AsNoTracking()
            .Include(o => o.Items)
            .Include(o => o.Passenger)
            .Include(o => o.DeliveryPerson)
            .Include(o => o.Delivery)
            .Where(o => o.RestaurantId == restaurantId)
            .OrderByDescending(o => o.CreatedAt)
            .ToListAsync(ct);
        return rows.Select(Map).ToList();
    }

    public async Task<OrderDto> ConfirmAsync(Guid restaurantId, Guid orderId, CancellationToken ct = default)
    {
        var order = await _db.Orders
            .Include(o => o.Items)
            .Include(o => o.Passenger)
            .Include(o => o.DeliveryPerson)
            .Include(o => o.Delivery)
            .FirstOrDefaultAsync(o => o.Id == orderId && o.RestaurantId == restaurantId, ct)
            ?? throw new NotFoundException("Order not found.");
        if (order.Status != OrderStatus.Pending)
            throw new AppValidationException("Đơn hàng không ở trạng thái chờ xác nhận.");
        order.Status = OrderStatus.Approved;
        order.UpdatedAt = DateTime.UtcNow;
        await _db.SaveChangesAsync(ct);
        return Map(order);
    }

    public async Task<int> PurgeCompletedOrdersAsync(int retentionDays = 10, CancellationToken ct = default)
    {
        var cutoff = DateTime.UtcNow.AddDays(-retentionDays);
        var old = await _db.Orders
            .Where(o => (o.Status == OrderStatus.Delivered || o.Status == OrderStatus.Cancelled) && o.UpdatedAt < cutoff)
            .ToListAsync(ct);
        if (old.Count == 0) return 0;
        _db.Orders.RemoveRange(old);
        await _db.SaveChangesAsync(ct);
        return old.Count;
    }

    private static OrderDto Map(Order o) => new()
    {
        Id = o.Id,
        OrderNumber = o.OrderNumber,
        Status = o.Status.ToString(),
        TotalAmount = o.TotalAmount,
        CreatedAt = o.CreatedAt,
        UpdatedAt = o.UpdatedAt,
        PassengerName = o.Passenger?.Name ?? string.Empty,
        DeliveryPersonName = o.DeliveryPerson?.Name,
        FailedDeliveryAttempts = o.Delivery?.FailedAttempts ?? 0,
        Notes = o.Notes,
        DeliveryAddress = o.DeliveryAddress,
        Items = o.Items
            .Select(i => new OrderItemDto
            {
                FoodName = i.FoodName,
                Quantity = i.Quantity,
                UnitPrice = i.UnitPrice,
            })
            .ToList(),
    };
}
