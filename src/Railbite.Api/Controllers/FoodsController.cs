using Microsoft.AspNetCore.Mvc;
using Railbite.Application.Foods;
using Railbite.Application.Foods.Dtos;
namespace Railbite.Api.Controllers;
[ApiController]
[Route("api/v1")]
public class FoodsController : ControllerBase
{
    private readonly IFoodService _foods;
    public FoodsController(IFoodService foods) { _foods = foods; }
    [HttpGet("categories")]
    public async Task<ActionResult<IReadOnlyList<CategoryDto>>> GetCategories(CancellationToken ct) => Ok(await _foods.GetCategoriesAsync(ct));
    [HttpGet("foods")]
    public async Task<ActionResult<IReadOnlyList<FoodDto>>> GetFoods([FromQuery] Guid? categoryId, [FromQuery] string? search, [FromQuery] Guid? restaurantId, CancellationToken ct) => Ok(await _foods.GetFoodsAsync(categoryId, search, restaurantId, ct));
    [HttpGet("foods/{id:guid}")]
    public async Task<ActionResult<FoodDto>> GetFood(Guid id, CancellationToken ct) => Ok(await _foods.GetFoodAsync(id, ct));
}
