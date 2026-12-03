using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Railbite.Application.Orders;
using Railbite.Application.Orders.Dtos;

namespace Railbite.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/v1")]
public class OrdersController(IOrderService orders) : ControllerBase
{
    private bool TryGetUserId(out Guid id) =>
        Guid.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out id);

    [HttpPost("orders")]
    [Authorize(Roles = "Passenger")]
    public async Task<IActionResult> Create([FromBody] CreateOrderRequest request, CancellationToken ct)
    {
        if (!TryGetUserId(out var userId)) return Unauthorized();
        return Ok(await orders.CreateAsync(userId, request, ct));
    }

    [HttpGet("orders")]
    [Authorize(Roles = "Passenger")]
    public async Task<IActionResult> GetMine(CancellationToken ct)
    {
        if (!TryGetUserId(out var userId)) return Unauthorized();
        return Ok(await orders.GetMyOrdersAsync(userId, ct));
    }

    [HttpGet("orders/{id:guid}")]
    [Authorize(Roles = "Passenger")]
    public async Task<IActionResult> GetOne(Guid id, CancellationToken ct)
    {
        if (!TryGetUserId(out var userId)) return Unauthorized();
        return Ok(await orders.GetMyOrderAsync(userId, id, ct));
    }

    [HttpPost("orders/{id:guid}/cancel")]
    [Authorize(Roles = "Passenger")]
    public async Task<IActionResult> Cancel(Guid id, CancellationToken ct)
    {
        if (!TryGetUserId(out var userId)) return Unauthorized();
        return Ok(await orders.CancelAsync(userId, id, ct));
    }

    [HttpGet("restaurant/orders")]
    [Authorize(Roles = "Restaurant")]
    public async Task<IActionResult> GetRestaurantOrders(CancellationToken ct)
    {
        if (!TryGetUserId(out var userId)) return Unauthorized();
        return Ok(await orders.GetRestaurantOrdersAsync(userId, ct));
    }

    [HttpPost("restaurant/orders/{id:guid}/approve")]
    [Authorize(Roles = "Restaurant")]
    public async Task<IActionResult> Approve(Guid id, CancellationToken ct)
    {
        if (!TryGetUserId(out var userId)) return Unauthorized();
        return Ok(await orders.ApproveAsync(userId, id, ct));
    }

    [HttpPost("restaurant/orders/{id:guid}/reject")]
    [Authorize(Roles = "Restaurant")]
    public async Task<IActionResult> Reject(Guid id, CancellationToken ct)
    {
        if (!TryGetUserId(out var userId)) return Unauthorized();
        return Ok(await orders.RejectAsync(userId, id, ct));
    }
}