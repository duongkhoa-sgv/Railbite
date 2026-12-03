using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Railbite.Application.CartWallet;
using Railbite.Application.CartWallet.Dtos;
using Railbite.Application.Common.Exceptions;
namespace Railbite.Api.Controllers;
[ApiController]
[Authorize(Roles = "Passenger")]
[Route("api/v1/cart")]
public class CartController(ICartWalletService service) : ControllerBase
{
    private Guid GetUserId() => Guid.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : throw new UnauthorizedException("Invalid token.");
    [HttpGet("")]
    public async Task<IActionResult> GetCartAsync(CancellationToken ct) => Ok(await service.GetCartAsync(GetUserId(), ct));
    [HttpPost("items")]
    public async Task<IActionResult> AddAsync(AddCartItemRequest request, CancellationToken ct) => Ok(await service.AddAsync(GetUserId(), request, ct));
    [HttpPut("items/{id:guid}")]
    public async Task<IActionResult> UpdateAsync(Guid id, UpdateCartItemRequest request, CancellationToken ct) => Ok(await service.UpdateAsync(GetUserId(), id, request, ct));
    [HttpDelete("items/{id:guid}")]
    public async Task<IActionResult> RemoveAsync(Guid id, CancellationToken ct) => Ok(await service.RemoveAsync(GetUserId(), id, ct));
    [HttpDelete("items")]
    public async Task<IActionResult> ClearAsync(CancellationToken ct) => Ok(await service.ClearAsync(GetUserId(), ct));
    [HttpPost("checkout")]
    public async Task<IActionResult> CheckoutAsync(CheckoutRequest request, CancellationToken ct) => Ok(await service.CheckoutAsync(GetUserId(), request, ct));
    [HttpGet("placed-orders")]
    public async Task<IActionResult> GetPlacedOrdersAsync(CancellationToken ct) => Ok(await service.GetPlacedOrdersAsync(GetUserId(), ct));
    [HttpPost("placed-orders/{id:guid}/cancel")]
    public async Task<IActionResult> CancelPlacedOrderAsync(Guid id, CancellationToken ct) => Ok(await service.CancelPlacedOrderAsync(GetUserId(), id, ct));
}
