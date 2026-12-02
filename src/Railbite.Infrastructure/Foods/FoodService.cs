using Microsoft.EntityFrameworkCore;
using Railbite.Application.Common.Exceptions;
using Railbite.Application.Foods;
using Railbite.Application.Foods.Dtos;
using Railbite.Domain.Entities;
using Railbite.Infrastructure.Persistence;
namespace Railbite.Infrastructure.Foods;
public class FoodService : IFoodService
{
    private readonly AppDbContext _db;
    public FoodService(AppDbContext db) { _db = db; }
    public async Task<IReadOnlyList<CategoryDto>> GetCategoriesAsync(CancellationToken ct = default)
        => await _db.Categories.AsNoTracking().Where(c => c.IsActive).OrderBy(c => c.Name)
            .Select(c => new CategoryDto { Id = c.Id, Name = c.Name, Description = c.Description, IsActive = c.IsActive }).ToListAsync(ct);
    private IQueryable<Food> Browse() => _db.Foods.AsNoTracking().Where(f => f.IsAvailable && f.Category != null && f.Category.IsActive);
    public async Task<IReadOnlyList<FoodDto>> GetFoodsAsync(Guid? categoryId, string? search, Guid? restaurantId, CancellationToken ct = default)
    {
        var query = Browse();
        if (categoryId.HasValue) query = query.Where(f => f.CategoryId == categoryId.Value);
        if (restaurantId.HasValue) query = query.Where(f => f.RestaurantId == restaurantId.Value);
        if (!string.IsNullOrWhiteSpace(search)) { var term = search.Trim(); query = query.Where(f => f.Name.Contains(term) || (f.Description != null && f.Description.Contains(term))); }
        return (await query.OrderBy(f => f.Name).ToListAsync(ct)).Select(Map).ToList();
    }
    public async Task<FoodDto> GetFoodAsync(Guid id, CancellationToken ct = default)
        => Map(await Browse().FirstOrDefaultAsync(f => f.Id == id, ct) ?? throw new NotFoundException("Food not found."));
    public async Task<IReadOnlyList<FoodDto>> GetRestaurantFoodsAsync(Guid restaurantId, CancellationToken ct = default)
        => (await _db.Foods.AsNoTracking().Where(f => f.RestaurantId == restaurantId).OrderBy(f => f.Name).ToListAsync(ct)).Select(Map).ToList();
    private async Task<Food> Owned(Guid restaurantId, Guid id, CancellationToken ct)
        => await _db.Foods.FirstOrDefaultAsync(f => f.Id == id && f.RestaurantId == restaurantId, ct) ?? throw new NotFoundException("Food not found.");
    private async Task Apply(Food food, Guid categoryId, string name, string? description, decimal price, string? imageUrl, int minutes, bool available, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(name) || name.Trim().Length > 150 || description?.Length > 500 || imageUrl?.Length > 500 || price <= 0 || price > 99999999.99m || decimal.Round(price, 2) != price || minutes <= 0)
            throw new AppValidationException("Invalid food details.");
        if (!await _db.Categories.AnyAsync(c => c.Id == categoryId && c.IsActive, ct)) throw new AppValidationException("Invalid category.");
        food.CategoryId = categoryId; food.Name = name.Trim(); food.Description = description; food.Price = price; food.ImageUrl = imageUrl; food.PreparationTimeMinutes = minutes; food.IsAvailable = available;
    }
    public async Task<FoodDto> CreateAsync(Guid restaurantId, CreateFoodRequest request, CancellationToken ct = default)
    {
        if (!await _db.Restaurants.AnyAsync(r => r.Id == restaurantId, ct)) throw new NotFoundException("Restaurant not found.");
        var food = new Food { RestaurantId = restaurantId };
        await Apply(food, request.CategoryId, request.Name, request.Description, request.Price, request.ImageUrl, request.PreparationTimeMinutes, request.IsAvailable, ct);
        _db.Foods.Add(food); await _db.SaveChangesAsync(ct); return Map(food);
    }
    public async Task<FoodDto> UpdateAsync(Guid restaurantId, Guid id, UpdateFoodRequest request, CancellationToken ct = default)
    {
        var food = await Owned(restaurantId, id, ct);
        await Apply(food, request.CategoryId, request.Name, request.Description, request.Price, request.ImageUrl, request.PreparationTimeMinutes, request.IsAvailable, ct);
        await _db.SaveChangesAsync(ct); return Map(food);
    }
    public async Task SetAvailableAsync(Guid restaurantId, Guid id, bool available, CancellationToken ct = default)
    {
        var food = await Owned(restaurantId, id, ct); food.IsAvailable = available; await _db.SaveChangesAsync(ct);
    }
    public async Task DeleteAsync(Guid restaurantId, Guid id, CancellationToken ct = default)
    {
        var food = await Owned(restaurantId, id, ct);
        if (await _db.OrderItems.AnyAsync(x => x.FoodId == id, ct))
            throw new ConflictException("Không thể xóa món đã có trong đơn hàng.");
        var cartItems = await _db.CartItems.Where(x => x.FoodId == id).ToListAsync(ct);
        if (cartItems.Count > 0) _db.CartItems.RemoveRange(cartItems);
        _db.Foods.Remove(food);
        await _db.SaveChangesAsync(ct);
    }
    private static FoodDto Map(Food f) => new() { Id = f.Id, CategoryId = f.CategoryId, RestaurantId = f.RestaurantId, Name = f.Name, Description = f.Description, Price = f.Price, ImageUrl = f.ImageUrl, PreparationTimeMinutes = f.PreparationTimeMinutes, IsAvailable = f.IsAvailable };
}
