using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Railbite.Application.Common.Exceptions;
using Railbite.Application.Tickets;
using Railbite.Application.Tickets.Dtos;

namespace Railbite.Api.Controllers;

[ApiController]
[Authorize(Roles = "Passenger")]
[Route("api/v1/tickets")]
public class TicketsController : ControllerBase
{
    private readonly ITicketService _tickets;

    public TicketsController(ITicketService tickets)
    {
        _tickets = tickets;
    }

    private Guid GetPassengerId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier);

        if (!Guid.TryParse(value, out var passengerId))
        {
            throw new UnauthorizedException("Invalid token.");
        }

        return passengerId;
    }

    [HttpPost]
    public async Task<ActionResult<TicketDto>> Create(
        [FromBody] CreateTicketRequest request,
        CancellationToken ct)
    {
        var result = await _tickets.CreateAsync(
            GetPassengerId(), request, ct);

        return CreatedAtAction(
            nameof(GetTicket),
            new { id = result.Id },
            result);
    }

    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<TicketDto>>> GetTickets(
        CancellationToken ct)
    {
        var result = await _tickets.GetTicketsAsync(
            GetPassengerId(), ct);

        return Ok(result);
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<TicketDto>> GetTicket(
        Guid id,
        CancellationToken ct)
    {
        var result = await _tickets.GetTicketAsync(
            GetPassengerId(), id, ct);

        return Ok(result);
    }

    [HttpPost("{id:guid}/confirm")]
    public async Task<ActionResult<TicketDto>> Confirm(
        Guid id,
        CancellationToken ct)
    {
        var result = await _tickets.ConfirmAsync(
            GetPassengerId(), id, ct);

        return Ok(result);
    }
}