using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Railbite.Application.Common.Exceptions;
using Railbite.Application.Deliveries;
using Railbite.Application.Deliveries.Dtos;

namespace Railbite.Api.Controllers;

[ApiController]
[Route("api/v1/deliveries")]
[Authorize]
public class DeliveriesController : ControllerBase
{
    private readonly IDeliveryService _deliveries;

    public DeliveriesController(IDeliveryService deliveries)
    {
        _deliveries = deliveries;
    }

    [HttpPost("assign")]
    [Authorize(Roles = "Restaurant")]
    public async Task<ActionResult<DeliveryDto>> Assign(
        AssignDeliveryRequest request,
        CancellationToken ct)
    {
        var result = await _deliveries.AssignAsync(GetUserId(), request, ct);
        return Ok(result);
    }

    [HttpGet("by-order/{orderId:guid}")]
    public async Task<ActionResult<DeliveryDto>> GetByOrder(Guid orderId, CancellationToken ct)
    {
        var result = await _deliveries.GetByOrderIdAsync(orderId, ct);
        if (result is null)
        {
            return NotFound();
        }

        return Ok(result);
    }

    [HttpGet("my")]
    [Authorize(Roles = "DeliveryPerson")]
    public async Task<ActionResult<IReadOnlyList<DeliveryDto>>> GetMyDeliveries(CancellationToken ct)
    {
        return Ok(await _deliveries.GetMyDeliveriesAsync(GetUserId(), ct));
    }

    [HttpPatch("{id:guid}/status")]
    [Authorize(Roles = "DeliveryPerson")]
    public async Task<ActionResult<DeliveryDto>> UpdateStatus(
        Guid id,
        UpdateDeliveryStatusRequest request,
        CancellationToken ct)
    {
        var result = await _deliveries.UpdateStatusAsync(id, GetUserId(), request, ct);
        return Ok(result);
    }

    private Guid GetUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(value, out var id))
        {
            throw new UnauthorizedException("Invalid token.");
        }

        return id;
    }
}