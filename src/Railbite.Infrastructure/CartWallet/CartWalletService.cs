using System.Data;
using Microsoft.EntityFrameworkCore;
using Railbite.Application.CartWallet;
using Railbite.Application.CartWallet.Dtos;
using Railbite.Application.Common.Exceptions;
using Railbite.Domain.Entities;
using Railbite.Domain.Enums;
using Railbite.Infrastructure.Persistence;
namespace Railbite.Infrastructure.CartWallet;
public class CartWalletService(AppDbContext db, TopUpChallengeStore challenges) : ICartWalletService
{
    private const decimal MinTopUp = 10000m;
    private const decimal MaxTopUp = 10000000m;
    private async Task<Cart> LoadCart(Guid passengerId, CancellationToken ct) =>
        await db.Carts.Include(x => x.Items).ThenInclude(x => x.Food)
            .SingleOrDefaultAsync(x => x.PassengerId == passengerId, ct)
        ?? throw new NotFoundException("Cart not found.");
    private async Task<Wallet> LoadWallet(Guid passengerId, CancellationToken ct) =>
        await db.Wallets.SingleOrDefaultAsync(x => x.PassengerId == passengerId, ct)
        ?? throw new NotFoundException("Wallet not found.");
    private static CartDto Map(Cart cart)
    {
        var items = cart.Items.Select(x => new CartItemDto(x.Id, x.FoodId, x.Food?.Name ?? "", x.Food?.ImageUrl, x.Quantity, x.UnitPrice, x.Quantity * x.UnitPrice)).ToList();
        return new CartDto(cart.Id, items, items.Sum(x => x.Total));
    }
    private static void ValidateQuantity(int quantity)
    {
        if (quantity < 1 || quantity > 99) throw new AppValidationException("Quantity must be between 1 and 99.");
    }
    private async Task<Food> AvailableFood(Guid id, CancellationToken ct) =>
        await db.Foods.SingleOrDefaultAsync(x => x.Id == id && x.IsAvailable && x.Category != null && x.Category.IsActive, ct)
        ?? throw new AppValidationException("Food is unavailable.");
    public async Task<CartDto> GetCartAsync(Guid passengerId, CancellationToken ct = default) => Map(await LoadCart(passengerId, ct));
    public async Task<CartDto> AddAsync(Guid passengerId, AddCartItemRequest request, CancellationToken ct = default)
    {
        ValidateQuantity(request.Quantity);
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, ct);
        var cart = await LoadCart(passengerId, ct);
        var food = await AvailableFood(request.FoodId, ct);
        var item = cart.Items.FirstOrDefault(x => x.FoodId == food.Id);
        if (item is null)
        {
            item = new CartItem { CartId = cart.Id, FoodId = food.Id, Food = food, Quantity = request.Quantity, UnitPrice = food.Price };
            cart.Items.Add(item);
            db.CartItems.Add(item);
        }
        else { ValidateQuantity(item.Quantity + request.Quantity); item.Quantity += request.Quantity; item.UnitPrice = food.Price; }
        await db.SaveChangesAsync(ct);
        await tx.CommitAsync(ct);
        return Map(cart);
    }
    public async Task<CartDto> UpdateAsync(Guid passengerId, Guid id, UpdateCartItemRequest request, CancellationToken ct = default)
    {
        ValidateQuantity(request.Quantity);
        var cart = await LoadCart(passengerId, ct);
        var item = cart.Items.SingleOrDefault(x => x.Id == id) ?? throw new NotFoundException("Cart item not found.");
        var food = await AvailableFood(item.FoodId, ct);
        item.Quantity = request.Quantity; item.UnitPrice = food.Price;
        await db.SaveChangesAsync(ct);
        return Map(cart);
    }
    public async Task<CartDto> RemoveAsync(Guid passengerId, Guid id, CancellationToken ct = default)
    {
        var cart = await LoadCart(passengerId, ct);
        var item = cart.Items.SingleOrDefault(x => x.Id == id) ?? throw new NotFoundException("Cart item not found.");
        db.CartItems.Remove(item); cart.Items.Remove(item);
        await db.SaveChangesAsync(ct); return Map(cart);
    }
    public async Task<CartDto> ClearAsync(Guid passengerId, CancellationToken ct = default)
    {
        var cart = await LoadCart(passengerId, ct);
        db.CartItems.RemoveRange(cart.Items.ToList()); cart.Items.Clear();
        await db.SaveChangesAsync(ct); return Map(cart);
    }
    public async Task<WalletDto> GetWalletAsync(Guid passengerId, CancellationToken ct = default)
    {
        var wallet = await LoadWallet(passengerId, ct); return new(wallet.Id, wallet.Balance);
    }
    public async Task<WalletDto> TopUpAsync(Guid passengerId, TopUpRequest request, CancellationToken ct = default)
        => await CreditAsync(passengerId, request.Amount, "Mock top-up", ct);

    public Task<TopUpChallengeDto> StartQrTopUpAsync(Guid passengerId, TopUpStartRequest request, CancellationToken ct = default)
    {
        ValidateTopUpAmount(request.Amount);
        var challenge = challenges.Create(passengerId, request.Amount);
        var dto = new TopUpChallengeDto(
            challenge.Id,
            challenge.Amount,
            $"RAILBITE|TOPUP|{challenge.Id}|{challenge.Amount:0}",
            challenge.ExpiresAt);
        return Task.FromResult(dto);
    }

    public async Task<WalletDto> ConfirmQrTopUpAsync(Guid passengerId, Guid challengeId, CancellationToken ct = default)
    {
        var challenge = challenges.Find(challengeId);
        if (challenge is null || challenge.PassengerId != passengerId)
            throw new AppValidationException("Giao dịch QR không hợp lệ hoặc đã hết hạn.");
        challenges.Consume(challenge.Id);
        return await CreditAsync(passengerId, challenge.Amount, $"Nạp tiền qua QR #{challenge.Id.ToString()[..8]}", ct);
    }

    public async Task<PlacedOrderDto> CheckoutAsync(Guid passengerId, CheckoutRequest request, CancellationToken ct = default)
    {
        var station = request.StationName?.Trim();
        if (string.IsNullOrWhiteSpace(station)) throw new AppValidationException("Chưa chọn ga nhận món.");
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, ct);
        var cart = await LoadCart(passengerId, ct);
        if (cart.Items.Count == 0) throw new AppValidationException("Giỏ hàng đang trống.");
        var items = cart.Items.ToList();
        if (items.Any(x => x.Food?.RestaurantId == null))
            throw new AppValidationException("Món ăn chưa thuộc quán nào.");
        var restaurantIds = items.Select(x => x.Food!.RestaurantId!.Value).Distinct().ToList();
        if (restaurantIds.Count != 1)
            throw new AppValidationException("Giỏ hàng chứa món từ nhiều quán. Vui lòng chỉ đặt món của một quán.");
        var restaurantId = restaurantIds[0];
        var total = items.Sum(x => x.Quantity * x.UnitPrice);
        var wallet = await LoadWallet(passengerId, ct);
        if (wallet.Balance < total) throw new AppValidationException("Số dư ví không đủ để thanh toán.");
        wallet.Balance -= total;
        db.Transactions.Add(new Transaction { WalletId = wallet.Id, Amount = total, Type = TransactionType.Debit, Description = "Thanh toán đơn hàng" });
        var ticketId = await db.Tickets
            .Where(t => t.PassengerId == passengerId)
            .OrderByDescending(t => t.CreatedAt)
            .Select(t => (Guid?)t.Id)
            .FirstOrDefaultAsync(ct);
        var now = DateTime.UtcNow;
        var order = new Order
        {
            OrderNumber = $"ORD-{now:yyyyMMddHHmmss}-{Guid.NewGuid().ToString("N")[..4].ToUpperInvariant()}",
            PassengerId = passengerId,
            TicketId = ticketId,
            RestaurantId = restaurantId,
            Status = OrderStatus.Pending,
            TotalAmount = total,
            DeliveryAddress = station,
            CreatedAt = now,
            UpdatedAt = now,
            Items = items.Select(i => new OrderItem
            {
                FoodId = i.FoodId,
                FoodName = i.Food?.Name ?? "",
                Quantity = i.Quantity,
                UnitPrice = i.UnitPrice,
            }).ToList(),
        };
        db.Orders.Add(order);
        db.CartItems.RemoveRange(items);
        cart.Items.Clear();
        await db.SaveChangesAsync(ct);
        await tx.CommitAsync(ct);
        return MapOrderToPlaced(order);
    }

    public async Task<IReadOnlyList<PlacedOrderDto>> GetPlacedOrdersAsync(Guid passengerId, CancellationToken ct = default)
    {
        var rows = await db.Orders.AsNoTracking().Include(x => x.Items).Include(x => x.Delivery)
            .Where(x => x.PassengerId == passengerId)
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync(ct);
        return rows.Select(MapOrderToPlaced).ToList();
    }

    public async Task<PlacedOrderDto> CancelPlacedOrderAsync(Guid passengerId, Guid orderId, CancellationToken ct = default)
    {
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, ct);
        var order = await db.Orders.Include(x => x.Items).Include(x => x.Delivery)
            .FirstOrDefaultAsync(x => x.Id == orderId && x.PassengerId == passengerId, ct)
            ?? throw new NotFoundException("Order not found.");
        if (order.Status == OrderStatus.Delivered)
            throw new AppValidationException("Đơn đã giao thành công, không thể hủy.");
        if (order.Status == OrderStatus.Cancelled)
            throw new AppValidationException("Đơn đã hủy.");
        var wallet = await LoadWallet(passengerId, ct);
        if (wallet.Balance > 9999999999999999.99m - order.TotalAmount)
            throw new AppValidationException("Balance limit exceeded.");
        wallet.Balance += order.TotalAmount;
        db.Transactions.Add(new Transaction
        {
            WalletId = wallet.Id,
            Amount = order.TotalAmount,
            Type = TransactionType.Credit,
            Description = $"Hoàn tiền hủy đơn #{order.Id.ToString()[..8]}"
        });
        order.Status = OrderStatus.Cancelled;
        order.UpdatedAt = DateTime.UtcNow;
        await db.SaveChangesAsync(ct);
        await tx.CommitAsync(ct);
        return MapOrderToPlaced(order);
    }

    private static PlacedOrderDto MapOrderToPlaced(Order order) => new(
        order.Id,
        order.DeliveryAddress ?? string.Empty,
        order.Status.ToString(),
        order.TotalAmount,
        order.Delivery?.FailedAttempts ?? 0,
        order.CreatedAt,
        order.Items.Select(i => new PlacedOrderItemDto(i.FoodId, i.FoodName, i.Quantity, i.UnitPrice)).ToList());

    private static void ValidateTopUpAmount(decimal amount)
    {
        if (amount < MinTopUp || amount > MaxTopUp || decimal.Round(amount, 2) != amount)
            throw new AppValidationException("Số tiền nạp phải từ 10.000 đến 10.000.000.");
    }

    private async Task<WalletDto> CreditAsync(Guid passengerId, decimal amount, string description, CancellationToken ct)
    {
        ValidateTopUpAmount(amount);
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, ct);
        var wallet = await LoadWallet(passengerId, ct);
        if (wallet.Balance > 9999999999999999.99m - amount) throw new AppValidationException("Balance limit exceeded.");
        wallet.Balance += amount;
        db.Transactions.Add(new Transaction { WalletId = wallet.Id, Amount = amount, Type = TransactionType.Credit, Description = description });
        await db.SaveChangesAsync(ct);
        await tx.CommitAsync(ct);
        return new(wallet.Id, wallet.Balance);
    }
    public async Task<IReadOnlyList<TransactionDto>> GetTransactionsAsync(Guid passengerId, CancellationToken ct = default)
    {
        var wallet = await LoadWallet(passengerId, ct);
        var rows = await db.Transactions.AsNoTracking().Where(x => x.WalletId == wallet.Id).OrderByDescending(x => x.CreatedAt).ToListAsync(ct);
        return rows.Select(x => new TransactionDto(x.Id, x.Amount, x.Type.ToString(), x.Description, x.CreatedAt)).ToList();
    }
}
