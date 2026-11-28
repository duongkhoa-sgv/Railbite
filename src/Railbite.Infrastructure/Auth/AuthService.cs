using Google.Apis.Auth;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Railbite.Application.Auth;
using Railbite.Application.Auth.Dtos;
using Railbite.Application.Common.Exceptions;
using Railbite.Domain.Entities;
using Railbite.Domain.Enums;
using Railbite.Infrastructure.Persistence;

namespace Railbite.Infrastructure.Auth;

public class AuthService : IAuthService
{
    private readonly AppDbContext _db;
    private readonly ITokenService _tokens;
    private readonly IOptions<GoogleAuthOptions> _google;

    public AuthService(
        AppDbContext db,
        ITokenService tokens,
        IOptions<GoogleAuthOptions> google)
    {
        _db = db;
        _tokens = tokens;
        _google = google;
    }

    public async Task<AuthResponse> GoogleLoginAsync(
        GoogleLoginRequest request,
        CancellationToken ct = default)
    {
        var clientId = _google.Value.WebClientId;
        if (string.IsNullOrWhiteSpace(clientId))
        {
            throw new ServiceUnavailableException("Google:WebClientId is not configured.");
        }

        GoogleJsonWebSignature.Payload payload;
        try
        {
            payload = await GoogleJsonWebSignature.ValidateAsync(
                request.IdToken,
                new GoogleJsonWebSignature.ValidationSettings
                {
                    Audience = new[] { clientId }
                });
        }
        catch (Exception)
        {
            throw new UnauthorizedException("Google token is invalid.");
        }

        if (!payload.EmailVerified
            || string.IsNullOrWhiteSpace(payload.Email)
            || string.IsNullOrWhiteSpace(payload.Subject))
        {
            throw new UnauthorizedException("Google account email is not verified.");
        }

        var email = payload.Email.Trim().ToLowerInvariant();
        var subject = payload.Subject.Trim();
        var user = await _db.Users.FirstOrDefaultAsync(u => u.GoogleSubject == subject, ct);

        if (user is not null && user is not Passenger)
        {
            throw new ConflictException(
                "This Google account belongs to a staff account.");
        }

        if (user is null)
        {
            user = await _db.Users.FirstOrDefaultAsync(u => u.Email == email, ct);
            if (user is not null)
            {
                if (user is not Passenger)
                {
                    throw new ConflictException(
                        "This email belongs to a staff account. Use email and password to sign in.");
                }

                if (!string.IsNullOrWhiteSpace(user.GoogleSubject))
                {
                    throw new ConflictException("This email is linked to another Google account.");
                }

                user.GoogleSubject = subject;
            }
        }

        if (user is null)
        {
            var passenger = new Passenger
            {
                Name = string.IsNullOrWhiteSpace(payload.Name) ? email : payload.Name.Trim(),
                Email = email,
                Phone = string.Empty,
                GoogleSubject = subject,
                Role = UserRole.Passenger
            };
            passenger.Wallet = new Wallet { PassengerId = passenger.Id, Balance = 0m };
            passenger.Cart = new Cart { PassengerId = passenger.Id };

            _db.Passengers.Add(passenger);
            await _db.SaveChangesAsync(ct);
            user = passenger;
        }
        else
        {
            if (!user.IsActive)
            {
                throw new UnauthorizedException("Account is disabled.");
            }

            await _db.SaveChangesAsync(ct);
        }

        var (token, expires) = _tokens.CreateToken(user);
        return new AuthResponse
        {
            Token = token,
            ExpiresAtUtc = expires,
            User = MapProfile(user, await GetWalletBalanceAsync(user, ct))
        };
    }

    public async Task<AuthResponse> LoginAsync(LoginRequest request, CancellationToken ct = default)
    {
        var email = request.Email.Trim().ToLowerInvariant();
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Email == email, ct);

        if (user is null
            || string.IsNullOrWhiteSpace(user.PasswordHash)
            || !BCrypt.Net.BCrypt.Verify(request.Password, user.PasswordHash))
        {
            throw new UnauthorizedException();
        }

        if (!user.IsActive)
        {
            throw new UnauthorizedException("Account is disabled.");
        }

        var (token, expires) = _tokens.CreateToken(user);
        return new AuthResponse
        {
            Token = token,
            ExpiresAtUtc = expires,
            User = MapProfile(user, await GetWalletBalanceAsync(user, ct))
        };
    }

    public async Task<UserProfileDto> GetProfileAsync(Guid userId, CancellationToken ct = default)
    {
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == userId, ct)
            ?? throw new NotFoundException("User not found.");

        if (!user.IsActive)
        {
            throw new UnauthorizedException("Account is disabled.");
        }

        return MapProfile(user, await GetWalletBalanceAsync(user, ct));
    }

    public async Task ChangePasswordAsync(Guid userId, ChangePasswordRequest request, CancellationToken ct = default)
    {
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == userId, ct)
            ?? throw new NotFoundException("User not found.");

        if (string.IsNullOrWhiteSpace(user.PasswordHash)
            || !string.IsNullOrWhiteSpace(user.GoogleSubject))
        {
            throw new AppValidationException("Google accounts cannot change password.");
        }

        if (!BCrypt.Net.BCrypt.Verify(request.CurrentPassword, user.PasswordHash))
        {
            throw new AppValidationException("Current password is incorrect.");
        }

        if (request.CurrentPassword == request.NewPassword)
        {
            throw new AppValidationException("New password must be different from the current password.");
        }

        user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.NewPassword);
        await _db.SaveChangesAsync(ct);
    }

    private async Task<decimal?> GetWalletBalanceAsync(User user, CancellationToken ct)
    {
        if (user is not Passenger passenger)
        {
            return null;
        }

        return await _db.Wallets
            .Where(w => w.PassengerId == passenger.Id)
            .Select(w => (decimal?)w.Balance)
            .FirstOrDefaultAsync(ct) ?? 0m;
    }

    private static UserProfileDto MapProfile(User user, decimal? walletBalance)
    {
        var dto = new UserProfileDto
        {
            Id = user.Id,
            Name = user.Name,
            Email = user.Email,
            Phone = user.Phone,
            Role = user.Role.ToString(),
            IsActive = user.IsActive,
            CreatedAt = user.CreatedAt,
            WalletBalance = walletBalance
        };

        switch (user)
        {
            case Passenger passenger:
                dto.Address = passenger.Address;
                break;
            case Restaurant restaurant:
                dto.Address = restaurant.Address;
                dto.RestaurantName = restaurant.RestaurantName;
                break;
            case DeliveryPerson deliveryPerson:
                dto.VehicleNumber = deliveryPerson.VehicleNumber;
                break;
        }

        return dto;
    }
}
