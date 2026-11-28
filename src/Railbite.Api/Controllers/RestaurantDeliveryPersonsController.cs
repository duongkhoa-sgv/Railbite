using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Railbite.Application.DeliveryAccounts;
using Railbite.Application.DeliveryAccounts.Dtos;

namespace Railbite.Api.Controllers;

[ApiController]
[Route("api/v1/restaurant/delivery-persons")]
[Authorize(Roles = "Restaurant")]
public class RestaurantDeliveryPersonsController : ControllerBase
{
    private readonly IDeliveryPersonService _deliveryPersons;

    public RestaurantDeliveryPersonsController(IDeliveryPersonService deliveryPersons)
    {
        _deliveryPersons = deliveryPersons;
    }

    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<DeliveryPersonDto>>> GetAll(CancellationToken ct)
    {
        return Ok(await _deliveryPersons.GetAllAsync(ct));
    }

    [HttpPost]
    public async Task<ActionResult<DeliveryPersonDto>> Create(
        CreateDeliveryPersonRequest request,
        CancellationToken ct)
    {
        var deliveryPerson = await _deliveryPersons.CreateAsync(request, ct);
        return Created(
            $"/api/v1/restaurant/delivery-persons/{deliveryPerson.Id}",
            deliveryPerson);
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<DeliveryPersonDto>> Update(
        Guid id,
        UpdateDeliveryPersonRequest request,
        CancellationToken ct)
    {
        return Ok(await _deliveryPersons.UpdateAsync(id, request, ct));
    }

    [HttpPost("{id:guid}/reset-password")]
    public async Task<IActionResult> ResetPassword(
        Guid id,
        ResetDeliveryPasswordRequest request,
        CancellationToken ct)
    {
        await _deliveryPersons.ResetPasswordAsync(id, request, ct);
        return NoContent();
    }

    [HttpPost("{id:guid}/deactivate")]
    public async Task<IActionResult> Deactivate(Guid id, CancellationToken ct)
    {
        await _deliveryPersons.SetActiveAsync(id, false, ct);
        return NoContent();
    }

    [HttpPost("{id:guid}/activate")]
    public async Task<IActionResult> Activate(Guid id, CancellationToken ct)
    {
        await _deliveryPersons.SetActiveAsync(id, true, ct);
        return NoContent();
    }
}
