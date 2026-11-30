namespace Railbite.Application.Foods.Dtos;

public class CreateFoodRequest
{
    public Guid CategoryId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
    public decimal Price { get; set; }
    public string? ImageUrl { get; set; }
    public int PreparationTimeMinutes { get; set; } = 15;
    public bool IsAvailable { get; set; } = true;
}
