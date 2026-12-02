using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Railbite.Application.CartWallet;
using Railbite.Application.CartWallet.Dtos;
using Railbite.Application.Common.Exceptions;
namespace Railbite.Api.Controllers;
[ApiController]
[Authorize(Roles = "Passenger")]
[Route("api/v1/wallet")]
public class WalletController(ICartWalletService service) : ControllerBase
{
    private Guid GetUserId() => Guid.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : throw new UnauthorizedException("Invalid token.");
    [HttpGet("")]
    public async Task<IActionResult> GetWalletAsync(CancellationToken ct) => Ok(await service.GetWalletAsync(GetUserId(), ct));
    [HttpPost("top-up")]
    public async Task<IActionResult> TopUpAsync(TopUpRequest request, CancellationToken ct) => Ok(await service.TopUpAsync(GetUserId(), request, ct));
    [HttpPost("topup/qr/start")]
    public async Task<IActionResult> StartQrTopUpAsync(TopUpStartRequest request, CancellationToken ct) => Ok(await service.StartQrTopUpAsync(GetUserId(), request, ct));
    [HttpPost("topup/qr/{id:guid}/confirm")]
    public async Task<IActionResult> ConfirmQrTopUpAsync(Guid id, CancellationToken ct) => Ok(await service.ConfirmQrTopUpAsync(GetUserId(), id, ct));
    [HttpGet("transactions")]
    public async Task<IActionResult> GetTransactionsAsync(CancellationToken ct) => Ok(await service.GetTransactionsAsync(GetUserId(), ct));
}
