using Railbite.Application.DeliveryAccounts.Dtos;

namespace Railbite.Application.DeliveryAccounts;

public interface IDeliveryPersonService
{
    Task<IReadOnlyList<DeliveryPersonDto>> GetAllAsync(CancellationToken ct = default);
    Task<DeliveryPersonDto> CreateAsync(CreateDeliveryPersonRequest request, CancellationToken ct = default);
    Task<DeliveryPersonDto> UpdateAsync(Guid id, UpdateDeliveryPersonRequest request, CancellationToken ct = default);
    Task ResetPasswordAsync(Guid id, ResetDeliveryPasswordRequest request, CancellationToken ct = default);
    Task SetActiveAsync(Guid id, bool isActive, CancellationToken ct = default);
}
