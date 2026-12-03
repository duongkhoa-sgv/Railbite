using System.Data;
using Microsoft.EntityFrameworkCore;
using Railbite.Application.Common.Exceptions;
using Railbite.Application.Orders;
using Railbite.Application.Orders.Dtos;
using Railbite.Domain.Entities;
using Railbite.Domain.Enums;
using Railbite.Infrastructure.Persistence;

namespace Railbite.Infrastructure.Orders;

public class OrderService(AppDbContext db) : IOrderService
{
    private IQueryable<Order> Query() =>
        db.Orders.AsNoTracking()
            .Include(o => o.Items)
            .Include(o => o.Ticket)
            .Include(o => o.Passenger)
            .Include(o => o.DeliveryPerson);

    private static OrderDto Map(Order o) => new(
        o.Id,
        o.OrderNumber,
        o.Status.ToString(),
        o.TotalAmount,
        o.DeliveryAddress,
        o.Notes,
        o.TicketId,
        o.Ticket?.PnrNumber ?? string.Empty,
        o.Passenger?.Name ?? string.Empty,
        o.DeliveryPerson?.Name,
        o.CreatedAt,
        o.UpdatedAt,
        o.Items
            .Select(i => new OrderItemDto(i.FoodId, i.FoodName, i.UnitPrice, i.Quantity, i.UnitPrice * i.Quantity))
            .ToList());

    public async Task<OrderDto> CreateAsync(
        Guid passengerId,
        CreateOrderRequest request,
        CancellationToken ct = default)
    {
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, ct);

        var ticket = await db.Set<Ticket>()
            .Include(t => t.FromStop)
            .Include(t => t.ToStop)
            .FirstOrDefaultAsync(t => t.Id == request.TicketId && t.PassengerId == passengerId, ct)
            ?? throw new NotFoundException("Ticket not found.");

        if (!ticket.IsConfirmed)
        {
            throw new AppValidationException("Ticket must be confirmed before ordering.");
        }

        var stop = await db.Set<TrainStop>()
            .FirstOrDefaultAsync(s => s.Id == request.StopId && s.TrainId == ticket.TrainId, ct)
            ?? throw new AppValidationException("Delivery station does not belong to the ticket's train.");

        if (!stop.IsDeliveryAvailable)
        {
            throw new AppValidationException("This station does not support food delivery.");
        }

        if (ticket.FromStop is null || ticket.ToStop is null
            || stop.StopOrder <= ticket.FromStop.StopOrder
            || stop.StopOrder > ticket.ToStop.StopOrder)
        {
            throw new AppValidationException("Delivery station must be after the boarding station and not beyond the destination.");
        }

        var cart = await db.Carts
            .Include(c => c.Items).ThenInclude(i => i.Food)
            .SingleOrDefaultAsync(c => c.PassengerId == passengerId, ct)
            ?? throw new NotFoundException("Cart not found.");

        if (cart.Items.Count == 0)
        {
            throw new AppValidationException("Cart is empty.");
        }

        if (cart.Items.Any(i => i.Food is null || !i.Food.IsAvailable))
        {
            throw new AppValidationException("Some foods in the cart are unavailable.");
        }

        var restaurantIds = cart.Items.Select(i => i.Food!.RestaurantId).Distinct().ToList();
        if (restaurantIds.Count != 1 || restaurantIds[0] is null)
        {
            throw new AppValidationException("All items in an order must come from one restaurant.");
        }

        var total = cart.Items.Sum(i => i.Quantity * i.Food!.Price);

        var wallet = await db.Wallets
            .SingleOrDefaultAsync(w => w.PassengerId == passengerId, ct)
            ?? throw new NotFoundException("Wallet not found.");

        if (wallet.Balance < total)
        {
            throw new AppValidationException("Insufficient wallet balance.");
        }

        var orderNumber = $"RB{DateTime.UtcNow:yyMMddHHmmss}{Random.Shared.Next(100, 999)}";

        var seatParts = new List<string>();
        if (!string.IsNullOrWhiteSpace(ticket.Coach)) seatParts.Add($"Coach {ticket.Coach}");
        if (!string.IsNullOrWhiteSpace(ticket.SeatNumber)) seatParts.Add($"Seat {ticket.SeatNumber}");
        var address = seatParts.Count == 0
            ? stop.StationName
            : $"{stop.StationName} - {string.Join(", ", seatParts)}";

        var notes = string.IsNullOrWhiteSpace(request.Notes) ? null : request.Notes.Trim();
        if (notes is { Length: > 500 })
        {
            throw new AppValidationException("Notes must be at most 500 characters.");
        }

        var order = new Order
        {
            OrderNumber = orderNumber,
            PassengerId = passengerId,
            TicketId = ticket.Id,
            RestaurantId = restaurantIds[0],
            TotalAmount = total,
            DeliveryAddress = address,
            Notes = notes
        };

        foreach (var item in cart.Items)
        {
            order.Items.Add(new OrderItem
            {
                FoodId = item.FoodId,
                FoodName = item.Food!.Name,
                UnitPrice = item.Food.Price,
                Quantity = item.Quantity
            });
        }

        wallet.Balance -= total;
        db.Transactions.Add(new Transaction
        {
            WalletId = wallet.Id,
            Amount = total,
            Type = TransactionType.Debit,
            Description = $"Payment for order {orderNumber}"
        });

        db.Orders.Add(order);
        db.CartItems.RemoveRange(cart.Items.ToList());

        await db.SaveChangesAsync(ct);
        await tx.CommitAsync(ct);

        return Map(await Query().SingleAsync(o => o.Id == order.Id, ct));
    }

    public async Task<IReadOnlyList<OrderDto>> GetMyOrdersAsync(Guid passengerId, CancellationToken ct = default)
    {
        var orders = await Query()
            .Where(o => o.PassengerId == passengerId)
            .OrderByDescending(o => o.CreatedAt)
            .ToListAsync(ct);
        return orders.Select(Map).ToList();
    }

    public async Task<OrderDto> GetMyOrderAsync(Guid passengerId, Guid id, CancellationToken ct = default)
    {
        var order = await Query().FirstOrDefaultAsync(o => o.Id == id && o.PassengerId == passengerId, ct)
            ?? throw new NotFoundException("Order not found.");
        return Map(order);
    }

    public async Task<OrderDto> CancelAsync(Guid passengerId, Guid id, CancellationToken ct = default)
    {
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, ct);

        var order = await db.Orders.FirstOrDefaultAsync(o => o.Id == id && o.PassengerId == passengerId, ct)
            ?? throw new NotFoundException("Order not found.");

        if (order.Status != OrderStatus.Pending)
        {
            throw new ConflictException("Only pending orders can be cancelled.");
        }

        order.Status = OrderStatus.Cancelled;
        order.UpdatedAt = DateTime.UtcNow;
        await RefundAsync(order, "Refund for cancelled order", ct);

        await db.SaveChangesAsync(ct);
        await tx.CommitAsync(ct);

        return await GetMyOrderAsync(passengerId, id, ct);
    }

    public async Task<IReadOnlyList<OrderDto>> GetRestaurantOrdersAsync(Guid restaurantId, CancellationToken ct = default)
    {
        var orders = await Query()
            .Where(o => o.RestaurantId == restaurantId)
            .OrderByDescending(o => o.CreatedAt)
            .ToListAsync(ct);
        return orders.Select(Map).ToList();
    }

    public Task<OrderDto> ApproveAsync(Guid restaurantId, Guid id, CancellationToken ct = default) =>
        DecideAsync(restaurantId, id, approve: true, ct);

    public Task<OrderDto> RejectAsync(Guid restaurantId, Guid id, CancellationToken ct = default) =>
        DecideAsync(restaurantId, id, approve: false, ct);

    private async Task<OrderDto> DecideAsync(Guid restaurantId, Guid id, bool approve, CancellationToken ct)
    {
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, ct);

        var order = await db.Orders.FirstOrDefaultAsync(o => o.Id == id && o.RestaurantId == restaurantId, ct)
            ?? throw new NotFoundException("Order not found.");

        if (order.Status != OrderStatus.Pending)
        {
            throw new ConflictException("Only pending orders can be approved or rejected.");
        }

        order.UpdatedAt = DateTime.UtcNow;
        if (approve)
        {
            order.Status = OrderStatus.Approved;
        }
        else
        {
            order.Status = OrderStatus.Rejected;
            await RefundAsync(order, "Refund for rejected order", ct);
        }

        await db.SaveChangesAsync(ct);
        await tx.CommitAsync(ct);

        return Map(await Query().SingleAsync(o => o.Id == id, ct));
    }

    private async Task RefundAsync(Order order, string description, CancellationToken ct)
    {
        var wallet = await db.Wallets
            .SingleOrDefaultAsync(w => w.PassengerId == order.PassengerId, ct)
            ?? throw new NotFoundException("Wallet not found.");

        wallet.Balance += order.TotalAmount;
        db.Transactions.Add(new Transaction
        {
            WalletId = wallet.Id,
            Amount = order.TotalAmount,
            Type = TransactionType.Credit,
            Description = $"{description} {order.OrderNumber}"
        });
    }
}