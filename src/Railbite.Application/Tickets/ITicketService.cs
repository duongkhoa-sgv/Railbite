using Railbite.Application.Tickets.Dtos;

namespace Railbite.Application.Tickets;

public interface ITicketService
{
    Task<TicketDto> CreateAsync(
        Guid passengerId,
        CreateTicketRequest request,
        CancellationToken ct = default);

    Task<IReadOnlyList<TicketDto>> GetTicketsAsync(
        Guid passengerId,
        CancellationToken ct = default);

    Task<TicketDto> GetTicketAsync(
        Guid passengerId,
        Guid id,
        CancellationToken ct = default);

    Task<TicketDto> ConfirmAsync(
        Guid passengerId,
        Guid id,
        CancellationToken ct = default);
}