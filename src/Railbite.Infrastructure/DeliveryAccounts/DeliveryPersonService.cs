using Microsoft.EntityFrameworkCore;
using Railbite.Application.Common.Exceptions;
using Railbite.Application.DeliveryAccounts;
using Railbite.Application.DeliveryAccounts.Dtos;
using Railbite.Domain.Entities;
using Railbite.Domain.Enums;
using Railbite.Infrastructure.Persistence;

namespace Railbite.Infrastructure.DeliveryAccounts;

public class DeliveryPersonService : IDeliveryPersonService
{
    private readonly AppDbContext _db;

    public DeliveryPersonService(AppDbContext db)
    {
        _db = db;
    }

    public async Task<IReadOnlyList<DeliveryPersonDto>> GetAllAsync(CancellationToken ct = default)
    {
        var deliveryPersons = await _db.DeliveryPersons
            .OrderBy(d => d.Name)
            .ToListAsync(ct);

        return deliveryPersons.Select(Map).ToList();
    }

    public async Task<DeliveryPersonDto> CreateAsync(
        CreateDeliveryPersonRequest request,
        CancellationToken ct = default)
    {
        var email = request.Email.Trim().ToLowerInvariant();
        if (await _db.Users.AnyAsync(u => u.Email == email, ct))
        {
            throw new ConflictException("Email is already registered.");
        }

        var deliveryPerson = new DeliveryPerson
        {
            Name = request.Name.Trim(),
            Email = email,
            Phone = request.Phone.Trim(),
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.Password),
            Role = UserRole.DeliveryPerson,
            IsActive = true,
            IsAvailable = true
        };

        _db.DeliveryPersons.Add(deliveryPerson);
        await _db.SaveChangesAsync(ct);

        return Map(deliveryPerson);
    }

    public async Task<DeliveryPersonDto> UpdateAsync(
        Guid id,
        UpdateDeliveryPersonRequest request,
        CancellationToken ct = default)
    {
        var deliveryPerson = await GetDeliveryPersonAsync(id, ct);
        var email = request.Email.Trim().ToLowerInvariant();

        if (await _db.Users.AnyAsync(u => u.Email == email && u.Id != id, ct))
        {
            throw new ConflictException("Email is already registered.");
        }

        deliveryPerson.Name = request.Name.Trim();
        deliveryPerson.Email = email;
        deliveryPerson.Phone = request.Phone.Trim();

        await _db.SaveChangesAsync(ct);
        return Map(deliveryPerson);
    }

    public async Task ResetPasswordAsync(
        Guid id,
        ResetDeliveryPasswordRequest request,
        CancellationToken ct = default)
    {
        var deliveryPerson = await GetDeliveryPersonAsync(id, ct);
        deliveryPerson.PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.NewPassword);
        await _db.SaveChangesAsync(ct);
    }

    public async Task SetActiveAsync(Guid id, bool isActive, CancellationToken ct = default)
    {
        var deliveryPerson = await GetDeliveryPersonAsync(id, ct);
        deliveryPerson.IsActive = isActive;
        await _db.SaveChangesAsync(ct);
    }

    private async Task<DeliveryPerson> GetDeliveryPersonAsync(Guid id, CancellationToken ct)
    {
        return await _db.DeliveryPersons.FirstOrDefaultAsync(d => d.Id == id, ct)
            ?? throw new NotFoundException("Delivery person not found.");
    }

    private static DeliveryPersonDto Map(DeliveryPerson deliveryPerson)
    {
        return new DeliveryPersonDto
        {
            Id = deliveryPerson.Id,
            Name = deliveryPerson.Name,
            Email = deliveryPerson.Email,
            Phone = deliveryPerson.Phone,
            IsActive = deliveryPerson.IsActive,
            CreatedAt = deliveryPerson.CreatedAt
        };
    }
}
