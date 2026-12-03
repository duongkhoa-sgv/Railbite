namespace Railbite.Application.CartWallet.Dtos;
public record CartItemDto(Guid Id, Guid FoodId, string Name, string? ImageUrl, int Quantity, decimal UnitPrice, decimal Total);
public record CartDto(Guid Id, IReadOnlyList<CartItemDto> Items, decimal Total);
public record AddCartItemRequest(Guid FoodId, int Quantity);
public record UpdateCartItemRequest(int Quantity);
public record WalletDto(Guid Id, decimal Balance);
public record TopUpRequest(decimal Amount);
public record TopUpStartRequest(decimal Amount);
public record TopUpChallengeDto(Guid ChallengeId, decimal Amount, string? QrPayload, DateTime ExpiresAt);
public record CheckoutRequest(string? StationName);
public record PlacedOrderItemDto(Guid FoodId, string FoodName, int Quantity, decimal UnitPrice);
public record PlacedOrderDto(Guid Id, string StationName, string Status, decimal TotalAmount, int FailedDeliveryAttempts, DateTime CreatedAt, IReadOnlyList<PlacedOrderItemDto> Items);
public record TransactionDto(Guid Id, decimal Amount, string Type, string? Description, DateTime CreatedAt);

