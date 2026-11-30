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
}
