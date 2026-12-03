using Railbite.Application.CartWallet.Dtos;

namespace Railbite.Application.CartWallet;

public interface ICartWalletService
{
    Task<CartDto> GetCartAsync(Guid passengerId, CancellationToken ct = default);
    Task<CartDto> AddAsync(Guid passengerId, AddCartItemRequest request, CancellationToken ct = default);
    Task<CartDto> UpdateAsync(Guid passengerId, Guid id, UpdateCartItemRequest request, CancellationToken ct = default);
    Task<CartDto> RemoveAsync(Guid passengerId, Guid id, CancellationToken ct = default);
    Task<CartDto> ClearAsync(Guid passengerId, CancellationToken ct = default);
    Task<WalletDto> GetWalletAsync(Guid passengerId, CancellationToken ct = default);
    Task<WalletDto> TopUpAsync(Guid passengerId, TopUpRequest request, CancellationToken ct = default);
    Task<IReadOnlyList<TransactionDto>> GetTransactionsAsync(Guid passengerId, CancellationToken ct = default);
    Task<TopUpChallengeDto> StartQrTopUpAsync(Guid passengerId, TopUpStartRequest request, CancellationToken ct = default);
    Task<WalletDto> ConfirmQrTopUpAsync(Guid passengerId, Guid challengeId, CancellationToken ct = default);
    Task<PlacedOrderDto> CheckoutAsync(Guid passengerId, CheckoutRequest request, CancellationToken ct = default);
    Task<IReadOnlyList<PlacedOrderDto>> GetPlacedOrdersAsync(Guid passengerId, CancellationToken ct = default);
    Task<PlacedOrderDto> CancelPlacedOrderAsync(Guid passengerId, Guid orderId, CancellationToken ct = default);
}
