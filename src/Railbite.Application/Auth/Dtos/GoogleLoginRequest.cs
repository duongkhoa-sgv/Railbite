using System.ComponentModel.DataAnnotations;

namespace Railbite.Application.Auth.Dtos;

public class GoogleLoginRequest
{
    [Required, MaxLength(4096)]
    public string IdToken { get; set; } = string.Empty;
}
