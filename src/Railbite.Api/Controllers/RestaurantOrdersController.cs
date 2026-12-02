using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Railbite.Application.Common.Exceptions;
using Railbite.Application.Orders;
using Railbite.Application.Orders.Dtos;

namespace Railbite.Api.Controllers;

[ApiController]
[Route("api/v1/restaurant/orders")]
[Authorize(Roles = "Restaurant")]
public class RestaurantOrdersController : ControllerBase
{
    private readonly IOrderService _orders;

    public RestaurantOrdersController(IOrderService orders) { _orders = orders; }

    private Guid GetUserId() => Guid.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : throw new UnauthorizedException("Invalid token.");

    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<OrderDto>>> GetAll(CancellationToken ct) => Ok(await _orders.GetRestaurantOrdersAsync(GetUserId(), ct));

    [HttpPost("{id:guid}/confirm")]
    public async Task<ActionResult<OrderDto>> Confirm(Guid id, CancellationToken ct) => Ok(await _orders.ConfirmAsync(GetUserId(), id, ct));
}
