using Microsoft.Extensions.FileProviders;
using Railbite.Application.CartWallet;
using Railbite.Infrastructure.CartWallet;
using System.Text;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Railbite.Api.Auth;
using Railbite.Api.Middleware;
using Railbite.Application.Auth;
using Railbite.Application.Foods;
using Railbite.Infrastructure.Foods;
using Railbite.Application.DeliveryAccounts;
using Railbite.Application.Trains;
using Railbite.Infrastructure.Auth;
using Railbite.Infrastructure.DeliveryAccounts;
using Railbite.Infrastructure.Persistence;
using Railbite.Infrastructure.Trains;
using Railbite.Application.Deliveries;
using Railbite.Infrastructure.Deliveries;
using Railbite.Api.Services;
using Railbite.Application.Orders;
using Railbite.Infrastructure.Orders;
using Railbite.Application.Tickets;
using Railbite.Infrastructure.Tickets;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers().AddJsonOptions(options =>
    options.JsonSerializerOptions.Converters.Add(new System.Text.Json.Serialization.JsonStringEnumConverter()));
builder.Services.AddOpenApi();

builder.Services.Configure<GoogleAuthOptions>(builder.Configuration.GetSection("Google"));

builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddSingleton<ITokenService, TokenService>();
builder.Services.AddScoped<ITrainService, TrainService>();
builder.Services.AddScoped<IFoodService, FoodService>();
builder.Services.AddScoped<ICartWalletService, CartWalletService>();
builder.Services.AddScoped<IDeliveryPersonService, DeliveryPersonService>();
builder.Services.AddScoped<IDeliveryService, DeliveryService>();
builder.Services.AddScoped<IOrderService, OrderService>();
builder.Services.AddScoped<ITicketService, TicketService>();
builder.Services.AddSingleton<TopUpChallengeStore>();
builder.Services.AddHostedService<OrderCleanupService>();
builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseSqlServer(builder.Configuration.GetConnectionString("DefaultConnection")));

var jwtKey = builder.Configuration["Jwt:Key"]
    ?? throw new InvalidOperationException("Jwt:Key is not configured.");

var uploadsDir = Path.Combine(builder.Environment.ContentRootPath, "wwwroot", "uploads");
Directory.CreateDirectory(uploadsDir);
builder.Environment.WebRootFileProvider = new PhysicalFileProvider(
    Path.Combine(builder.Environment.ContentRootPath, "wwwroot"));

builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = builder.Configuration["Jwt:Issuer"],
            ValidAudience = builder.Configuration["Jwt:Audience"],
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtKey))
        };
    });

builder.Services.AddAuthorization();
builder.Services.AddCors(options =>
    options.AddDefaultPolicy(policy =>
        policy.AllowAnyOrigin().AllowAnyHeader().AllowAnyMethod()));

var app = builder.Build();

app.UseMiddleware<ExceptionHandlingMiddleware>();

using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
    await DbSeeder.SeedAsync(db, builder.Configuration["Seed:Password"]);
}

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
}

app.UseCors();
app.UseStaticFiles();
app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();
app.MapGet("/", () => Results.Ok(new { name = "Railbite API", status = "ok" }));
app.MapGet("/health", () => Results.Ok(new { status = "healthy", utc = DateTime.UtcNow }));

app.Run();
