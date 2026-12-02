using Railbite.Application.Foods.Dtos;
namespace Railbite.Application.Foods;
public interface IFoodService
{
    Task<IReadOnlyList<CategoryDto>> GetCategoriesAsync(CancellationToken ct = default);
    Task<IReadOnlyList<FoodDto>> GetFoodsAsync(Guid? categoryId, string? search, Guid? restaurantId, CancellationToken ct = default);
    Task<FoodDto> GetFoodAsync(Guid id, CancellationToken ct = default);
    Task<IReadOnlyList<FoodDto>> GetRestaurantFoodsAsync(Guid restaurantId, CancellationToken ct = default);
    Task<FoodDto> CreateAsync(Guid restaurantId, CreateFoodRequest request, CancellationToken ct = default);
    Task<FoodDto> UpdateAsync(Guid restaurantId, Guid id, UpdateFoodRequest request, CancellationToken ct = default);
    Task SetAvailableAsync(Guid restaurantId, Guid id, bool available, CancellationToken ct = default);
    Task DeleteAsync(Guid restaurantId, Guid id, CancellationToken ct = default);
}
