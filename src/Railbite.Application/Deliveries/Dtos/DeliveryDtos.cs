using System.ComponentModel.DataAnnotations;
using Railbite.Domain.Enums;

namespace Railbite.Application.Deliveries.Dtos;

public class DeliveryDto
{
    public Guid Id { get; set; }
    public Guid OrderId { get; set; }
    public string OrderNumber { get; set; } = string.Empty;
    public Guid DeliveryPersonId { get; set; }
    public string DeliveryPersonName { get; set; } = string.Empty;
    public OrderStatus OrderStatus { get; set; }
    public DateTime AssignedAt { get; set; }
    public DateTime? PickedUpAt { get; set; }
    public DateTime? DeliveredAt { get; set; }
}

public class AssignDeliveryRequest
{
    [Required]
    public Guid OrderId { get; set; }

    [Required]
    public Guid DeliveryPersonId { get; set; }
}

public class UpdateDeliveryStatusRequest
{
    [Required]
    public OrderStatus Status { get; set; }
}