using Railbite.Application.Orders.Dtos;

namespace Railbite.Application.Orders;

public interface IOrderService
{
    Task<IReadOnlyList<OrderDto>> GetRestaurantOrdersAsync(Guid restaurantId, CancellationToken ct = default);
    Task<OrderDto> ConfirmAsync(Guid restaurantId, Guid orderId, CancellationToken ct = default);
    Task<int> PurgeCompletedOrdersAsync(int retentionDays = 10, CancellationToken ct = default);
}
