namespace Railbite.Application.Tickets.Dtos;

public class CreateTicketRequest
{
    public string PnrNumber { get; set; } = string.Empty;
    public string ImageUrl { get; set; } = string.Empty;

    public Guid TrainId { get; set; }
    public Guid FromStopId { get; set; }
    public Guid ToStopId { get; set; }

    public string? Coach { get; set; }
    public string? SeatNumber { get; set; }

    public DateOnly TravelDate { get; set; }
}

public class TicketDto
{
    public Guid Id { get; set; }
    public string PnrNumber { get; set; } = string.Empty;
    public string? ImageUrl { get; set; }

    public Guid TrainId { get; set; }
    public string TrainNumber { get; set; } = string.Empty;
    public string TrainName { get; set; } = string.Empty;

    public Guid FromStopId { get; set; }
    public string FromStation { get; set; } = string.Empty;

    public Guid ToStopId { get; set; }
    public string ToStation { get; set; } = string.Empty;

    public string? Coach { get; set; }
    public string? SeatNumber { get; set; }

    public DateOnly TravelDate { get; set; }
    public bool IsConfirmed { get; set; }
    public DateTime CreatedAt { get; set; }
}