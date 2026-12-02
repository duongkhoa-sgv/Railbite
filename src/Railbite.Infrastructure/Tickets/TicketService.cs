using Microsoft.EntityFrameworkCore;
using Railbite.Application.Common.Exceptions;
using Railbite.Application.Tickets;
using Railbite.Application.Tickets.Dtos;
using Railbite.Domain.Entities;
using Railbite.Infrastructure.Persistence;

namespace Railbite.Infrastructure.Tickets;

public class TicketService : ITicketService
{
    private readonly AppDbContext _db;

    public TicketService(AppDbContext db)
    {
        _db = db;
    }

    public async Task<TicketDto> CreateAsync(
        Guid passengerId,
        CreateTicketRequest request,
        CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.PnrNumber) ||
            request.PnrNumber.Trim().Length > 30)
        {
            throw new AppValidationException("Invalid PNR number.");
        }

        if (string.IsNullOrWhiteSpace(request.ImageUrl) ||
            request.ImageUrl.Trim().Length > 500 ||
            !Uri.TryCreate(request.ImageUrl.Trim(), UriKind.Absolute, out var uri) ||
            (uri.Scheme != Uri.UriSchemeHttp && uri.Scheme != Uri.UriSchemeHttps))
        {
            throw new AppValidationException("Invalid ticket image URL.");
        }

        if (request.TrainId == Guid.Empty ||
            request.FromStopId == Guid.Empty ||
            request.ToStopId == Guid.Empty ||
            request.FromStopId == request.ToStopId ||
            request.TravelDate == default)
        {
            throw new AppValidationException("Invalid ticket details.");
        }

        if (request.Coach?.Length > 10 || request.SeatNumber?.Length > 10)
        {
            throw new AppValidationException("Invalid coach or seat number.");
        }

        if (!await _db.Passengers.AnyAsync(p => p.Id == passengerId, ct))
        {
            throw new NotFoundException("Passenger not found.");
        }

        if (!await _db.Trains.AnyAsync(t => t.Id == request.TrainId, ct))
        {
            throw new NotFoundException("Train not found.");
        }

        var fromStop = await _db.TrainStops
            .FirstOrDefaultAsync(
                s => s.Id == request.FromStopId &&
                     s.TrainId == request.TrainId,
                ct);

        var toStop = await _db.TrainStops
            .FirstOrDefaultAsync(
                s => s.Id == request.ToStopId &&
                     s.TrainId == request.TrainId,
                ct);

        if (fromStop == null || toStop == null)
        {
            throw new AppValidationException(
                "Departure or arrival station does not belong to this train.");
        }

        if (fromStop.StopOrder >= toStop.StopOrder)
        {
            throw new AppValidationException(
                "Departure station must come before arrival station.");
        }

        var ticket = new Ticket
        {
            PassengerId = passengerId,
            PnrNumber = request.PnrNumber.Trim(),
            ImageUrl = request.ImageUrl.Trim(),
            TrainId = request.TrainId,
            FromStopId = request.FromStopId,
            ToStopId = request.ToStopId,
            Coach = request.Coach?.Trim(),
            SeatNumber = request.SeatNumber?.Trim(),
            TravelDate = request.TravelDate,
            IsConfirmed = false
        };

        _db.Tickets.Add(ticket);
        await _db.SaveChangesAsync(ct);

        return await GetTicketAsync(passengerId, ticket.Id, ct);
    }

    public async Task<IReadOnlyList<TicketDto>> GetTicketsAsync(
        Guid passengerId,
        CancellationToken ct = default)
    {
        var tickets = await _db.Tickets
            .AsNoTracking()
            .Where(t => t.PassengerId == passengerId)
            .Include(t => t.Train)
            .Include(t => t.FromStop)
            .Include(t => t.ToStop)
            .OrderByDescending(t => t.CreatedAt)
            .ToListAsync(ct);

        return tickets.Select(Map).ToList();
    }

    public async Task<TicketDto> GetTicketAsync(
        Guid passengerId,
        Guid id,
        CancellationToken ct = default)
    {
        var ticket = await _db.Tickets
            .AsNoTracking()
            .Where(t => t.Id == id && t.PassengerId == passengerId)
            .Include(t => t.Train)
            .Include(t => t.FromStop)
            .Include(t => t.ToStop)
            .FirstOrDefaultAsync(ct);

        if (ticket == null)
        {
            throw new NotFoundException("Ticket not found.");
        }

        return Map(ticket);
    }

    public async Task<TicketDto> ConfirmAsync(
        Guid passengerId,
        Guid id,
        CancellationToken ct = default)
    {
        var ticket = await _db.Tickets
            .Where(t => t.Id == id && t.PassengerId == passengerId)
            .Include(t => t.Train)
            .Include(t => t.FromStop)
            .Include(t => t.ToStop)
            .FirstOrDefaultAsync(ct);

        if (ticket == null)
        {
            throw new NotFoundException("Ticket not found.");
        }

        if (!ticket.IsConfirmed)
        {
            ticket.IsConfirmed = true;
            await _db.SaveChangesAsync(ct);
        }

        return Map(ticket);
    }

    private static TicketDto Map(Ticket ticket)
    {
        return new TicketDto
        {
            Id = ticket.Id,
            PnrNumber = ticket.PnrNumber,
            ImageUrl = ticket.ImageUrl,

            TrainId = ticket.TrainId,
            TrainNumber = ticket.Train?.TrainNumber ?? string.Empty,
            TrainName = ticket.Train?.TrainName ?? string.Empty,

            FromStopId = ticket.FromStopId,
            FromStation = ticket.FromStop?.StationName ?? string.Empty,

            ToStopId = ticket.ToStopId,
            ToStation = ticket.ToStop?.StationName ?? string.Empty,

            Coach = ticket.Coach,
            SeatNumber = ticket.SeatNumber,

            TravelDate = ticket.TravelDate,
            IsConfirmed = ticket.IsConfirmed,
            CreatedAt = ticket.CreatedAt
        };
    }
}