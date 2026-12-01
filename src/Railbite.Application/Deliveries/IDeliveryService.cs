using Railbite.Application.Deliveries.Dtos;

namespace Railbite.Application.Deliveries;

public interface IDeliveryService
{
    Task<DeliveryDto> AssignAsync(Guid restaurantUserId, AssignDeliveryRequest request, CancellationToken ct = default);
    Task<DeliveryDto?> GetByOrderIdAsync(Guid orderId, CancellationToken ct = default);
    Task<IReadOnlyList<DeliveryDto>> GetMyDeliveriesAsync(Guid deliveryPersonId, CancellationToken ct = default);
    Task<DeliveryDto> UpdateStatusAsync(
        Guid deliveryId,
        Guid deliveryPersonId,
        UpdateDeliveryStatusRequest request,
        CancellationToken ct = default);
}