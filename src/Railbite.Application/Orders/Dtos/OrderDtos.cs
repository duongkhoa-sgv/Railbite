namespace Railbite.Application.Orders.Dtos;

public record CreateOrderRequest(Guid TicketId, Guid StopId, string? Notes);

public record OrderItemDto(Guid FoodId, string FoodName, decimal UnitPrice, int Quantity, decimal Total);

public record OrderDto(
    Guid Id,
    string OrderNumber,
    string Status,
    decimal TotalAmount,
    string? DeliveryAddress,
    string? Notes,
    Guid TicketId,
    string PnrNumber,
    string PassengerName,
    string? DeliveryPersonName,
    DateTime CreatedAt,
    DateTime UpdatedAt,
    IReadOnlyList<OrderItemDto> Items);