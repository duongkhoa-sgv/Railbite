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
    private readonly IWebHostEnvironment _env;
    public RestaurantFoodsController(IFoodService foods, IWebHostEnvironment env) { _foods = foods; _env = env; }
    private Guid GetUserId() => Guid.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : throw new UnauthorizedException("Invalid token.");
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<FoodDto>>> GetAll(CancellationToken ct) => Ok(await _foods.GetRestaurantFoodsAsync(GetUserId(), ct));
    [HttpPost("upload-image")]
    [RequestSizeLimit(10 * 1024 * 1024)]
    public async Task<ActionResult> UploadImage(IFormFile? file, CancellationToken ct)
    {
        if (file is null || file.Length == 0)
            return BadRequest(new { detail = "Chưa chọn tệp ảnh." });
        if (file.Length > 5 * 1024 * 1024)
            return BadRequest(new { detail = "Ảnh tối đa 5MB." });
        var ext = Path.GetExtension(file.FileName ?? string.Empty).ToLowerInvariant();
        if (ext is not (".jpg" or ".jpeg" or ".png" or ".webp"))
            return BadRequest(new { detail = "Chỉ chấp nhận ảnh jpg, png, webp." });
        var filename = $"{Guid.NewGuid()}{ext}";
        var dir = Path.Combine(_env.ContentRootPath, "wwwroot", "uploads");
        Directory.CreateDirectory(dir);
        await using (var stream = System.IO.File.Create(Path.Combine(dir, filename)))
        {
            await file.CopyToAsync(stream, ct);
        }
        return Ok(new { url = $"/uploads/{filename}" });
    }
    [HttpPost]
    public async Task<ActionResult<FoodDto>> Create(CreateFoodRequest request, CancellationToken ct)
    {
        var food = await _foods.CreateAsync(GetUserId(), request, ct); return Created($"/api/v1/foods/{food.Id}", food);
    }
    [HttpPut("{id:guid}")]
    public async Task<ActionResult<FoodDto>> Update(Guid id, UpdateFoodRequest request, CancellationToken ct) => Ok(await _foods.UpdateAsync(GetUserId(), id, request, ct));
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct) { await _foods.DeleteAsync(GetUserId(), id, ct); return NoContent(); }
    [HttpPost("{id:guid}/activate")]
    public async Task<IActionResult> Activate(Guid id, CancellationToken ct) { await _foods.SetAvailableAsync(GetUserId(), id, true, ct); return NoContent(); }
    [HttpPost("{id:guid}/deactivate")]
    public async Task<IActionResult> Deactivate(Guid id, CancellationToken ct) { await _foods.SetAvailableAsync(GetUserId(), id, false, ct); return NoContent(); }
}
