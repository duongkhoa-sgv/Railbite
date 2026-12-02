namespace Railbite.Domain.Enums;

public enum OrderStatus
{
    Pending = 0,
    Approved = 1,
    Rejected = 2,
    Preparing = 3,
    OutForDelivery = 4,
    Delivered = 5,
    Cancelled = 6,
    DeliveryFailed = 7
}
