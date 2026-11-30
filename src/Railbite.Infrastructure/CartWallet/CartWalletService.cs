using System.Data;
using Microsoft.EntityFrameworkCore;
using Railbite.Application.CartWallet;
using Railbite.Application.CartWallet.Dtos;
using Railbite.Application.Common.Exceptions;
using Railbite.Domain.Entities;
using Railbite.Domain.Enums;
using Railbite.Infrastructure.Persistence;
namespace Railbite.Infrastructure.CartWallet;
public class CartWalletService(AppDbContext db) : ICartWalletService
{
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
    {
        if (request.Amount <= 0 || request.Amount > 10000000m || decimal.Round(request.Amount, 2) != request.Amount)
            throw new AppValidationException("Invalid top-up amount.");
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, ct);
        var wallet = await LoadWallet(passengerId, ct);
        if (wallet.Balance > 9999999999999999.99m - request.Amount) throw new AppValidationException("Balance limit exceeded.");
        wallet.Balance += request.Amount;
        db.Transactions.Add(new Transaction { WalletId = wallet.Id, Amount = request.Amount, Type = TransactionType.Credit, Description = "Mock top-up" });
        await db.SaveChangesAsync(ct); await tx.CommitAsync(ct);
        return new(wallet.Id, wallet.Balance);
    }
    public async Task<IReadOnlyList<TransactionDto>> GetTransactionsAsync(Guid passengerId, CancellationToken ct = default)
    {
        var wallet = await LoadWallet(passengerId, ct);
        var rows = await db.Transactions.AsNoTracking().Where(x => x.WalletId == wallet.Id).OrderByDescending(x => x.CreatedAt).ToListAsync(ct);
        return rows.Select(x => new TransactionDto(x.Id, x.Amount, x.Type.ToString(), x.Description, x.CreatedAt)).ToList();
    }
}
