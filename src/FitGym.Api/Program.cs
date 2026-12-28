using FitGym.Api.Features.Member;
using FitGym.Api.Features.Organization;
using FitGym.Api.Features.Gate;
using FitGym.Infrastructure;
using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.DataProtection;
using System.Threading.RateLimiting;

var builder = WebApplication.CreateBuilder(args);
var installation = CustomerInstallation.Resolve(builder.Configuration["FitGymDeployment:InstallationId"], builder.Environment.IsDevelopment());
builder.Services.AddDataProtection().SetApplicationName(installation.ApplicationName);

builder.Services.AddOpenApi();
builder.Services.AddFitGymInfrastructure(
    builder.Configuration.GetConnectionString("FitGym")
    ?? throw new InvalidOperationException("Missing ConnectionStrings:FitGym."));
var faceSettings = builder.Configuration.GetSection("Face").Get<FitGym.Application.Features.CheckIns.FaceSettings>() ?? new();
faceSettings.ModelDirectory = Path.Combine(builder.Environment.ContentRootPath, faceSettings.ModelDirectory);
builder.Services.AddSingleton(faceSettings);
builder.Services
    .AddAuthentication(IdentityConstants.BearerScheme)
    .AddBearerToken(IdentityConstants.BearerScheme);
builder.Services.AddAuthorization();
builder.Services.AddCors(options =>
{
    // The phone app is not a browser and needs no CORS. Browsers: the listed origins, plus localhost while developing (flutter run -d chrome).
    var origins = builder.Configuration.GetSection("Cors:AllowedOrigins").Get<string[]>() ?? [];
    var development = builder.Environment.IsDevelopment();
    options.AddDefaultPolicy(policy => policy
        .SetIsOriginAllowed(origin => origins.Contains(origin, StringComparer.OrdinalIgnoreCase)
            || development && Uri.TryCreate(origin, UriKind.Absolute, out var uri) && uri.IsLoopback)
        .AllowAnyMethod()
        .AllowAnyHeader());
});

// Account lockout counts per account only, so one device could try the same password on every phone number.
// shortcut: counts by socket address, behind a reverse proxy add UseForwardedHeaders first or everyone shares one quota.
builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    options.AddPolicy(MemberEndpoints.SignInLimitPolicy, context => RateLimitPartition.GetFixedWindowLimiter(
        context.Connection.RemoteIpAddress?.ToString() ?? "unknown",
        _ => new FixedWindowRateLimiterOptions { PermitLimit = 40, Window = TimeSpan.FromMinutes(1) }));
    options.OnRejected = async (context, cancellationToken) => await context.HttpContext.Response.WriteAsJsonAsync(
        new { message = "Bạn thử quá nhiều lần. Vui lòng đợi một phút rồi thử lại." }, cancellationToken);
});

// Unreadable input is thrown in every environment, so the handler below always answers it with a message.
builder.Services.Configure<Microsoft.AspNetCore.Routing.RouteHandlerOptions>(options => options.ThrowOnBadRequest = true);

var app = builder.Build();

if (app.Environment.IsDevelopment())
    app.MapOpenApi();

app.UseHttpsRedirection();
app.UseCors();
// The app shows "message"; the real error stays in the server log.
app.UseExceptionHandler(handler => handler.Run(async context =>
{
    var error = context.Features.Get<Microsoft.AspNetCore.Diagnostics.IExceptionHandlerFeature>()?.Error;
    var (status, message) = error switch
    {
        BadHttpRequestException bad => (bad.StatusCode, "Dữ liệu gửi lên không hợp lệ."),
        _ when SqlConflict.Is(error) => (StatusCodes.Status409Conflict, SqlConflict.Message),
        _ => (StatusCodes.Status500InternalServerError, "Máy chủ gặp lỗi. Vui lòng thử lại sau.")
    };
    context.Response.StatusCode = status;
    await context.Response.WriteAsJsonAsync(new { message });
}));
app.UseRateLimiter();
app.UseAuthentication();
app.UseAuthorization();

app.MapGet("/", () => Results.Redirect("/api/health"));

app.MapGet("/api/health", async (FitGymDbContext db) =>
    await db.Database.CanConnectAsync()
        ? Results.Ok(new { service = "FitGym.Api", database = "connected" })
        : Results.Problem("The FitGym database is unavailable."));

app.MapMemberEndpoints();
app.MapMemberFreezeEndpoints();
app.MapMemberNutritionEndpoints();
app.MapOrganizationEndpoints();
app.MapGateEndpoints();

app.Run();
