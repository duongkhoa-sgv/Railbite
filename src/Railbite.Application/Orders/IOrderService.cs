using Railbite.Application.Orders.Dtos;

namespace Railbite.Application.Orders;

public interface IOrderService
{
    Task<OrderDto> CreateAsync(Guid passengerId, CreateOrderRequest request, CancellationToken ct = default);
    Task<IReadOnlyList<OrderDto>> GetMyOrdersAsync(Guid passengerId, CancellationToken ct = default);
    Task<OrderDto> GetMyOrderAsync(Guid passengerId, Guid id, CancellationToken ct = default);
    Task<OrderDto> CancelAsync(Guid passengerId, Guid id, CancellationToken ct = default);

    Task<IReadOnlyList<OrderDto>> GetRestaurantOrdersAsync(Guid restaurantId, CancellationToken ct = default);
    Task<OrderDto> ApproveAsync(Guid restaurantId, Guid id, CancellationToken ct = default);
    Task<OrderDto> RejectAsync(Guid restaurantId, Guid id, CancellationToken ct = default);
}