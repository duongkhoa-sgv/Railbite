using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Railbite.Application.Common.Exceptions;
using Railbite.Application.Foods;
using Railbite.Application.Foods.Dtos;
namespace Railbite.Api.Controllers;
[ApiController]
[Route("api/v1/restaurant/foods")]
[Authorize(Roles = "Restaurant")]
public class RestaurantFoodsController : ControllerBase
{
    private readonly IFoodService _foods;
    public RestaurantFoodsController(IFoodService foods) { _foods = foods; }
    private Guid GetUserId() => Guid.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : throw new UnauthorizedException("Invalid token.");
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<FoodDto>>> GetAll(CancellationToken ct) => Ok(await _foods.GetRestaurantFoodsAsync(GetUserId(), ct));
    [HttpPost]
    public async Task<ActionResult<FoodDto>> Create(CreateFoodRequest request, CancellationToken ct)
    {
        var food = await _foods.CreateAsync(GetUserId(), request, ct); return Created($"/api/v1/foods/{food.Id}", food);
    }
    [HttpPut("{id:guid}")]
    public async Task<ActionResult<FoodDto>> Update(Guid id, UpdateFoodRequest request, CancellationToken ct) => Ok(await _foods.UpdateAsync(GetUserId(), id, request, ct));
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct) { await _foods.SetAvailableAsync(GetUserId(), id, false, ct); return NoContent(); }
    [HttpPost("{id:guid}/activate")]
    public async Task<IActionResult> Activate(Guid id, CancellationToken ct) { await _foods.SetAvailableAsync(GetUserId(), id, true, ct); return NoContent(); }
    [HttpPost("{id:guid}/deactivate")]
    public async Task<IActionResult> Deactivate(Guid id, CancellationToken ct) { await _foods.SetAvailableAsync(GetUserId(), id, false, ct); return NoContent(); }
}
