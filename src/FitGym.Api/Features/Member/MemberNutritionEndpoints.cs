using FitGym.Application.Models;
using System.Globalization;
using System.Security.Claims;
using FitGym.Application.Features.Nutrition;
using FitGym.Infrastructure.Persistence;

namespace FitGym.Api.Features.Member;

public sealed record NutritionMealStatusRequest(string Status);
public sealed record NutritionMealSwapRequest(int DishId);
public sealed record NutritionBoughtRequest(string? Start, bool Bought);
public sealed record NutritionWeekRequest(string? Start);

public static class MemberNutritionEndpoints
{
    public static IEndpointRouteBuilder MapMemberNutritionEndpoints(this IEndpointRouteBuilder endpoints)
    {
        var group = endpoints.MapGroup(string.Empty).RequireAuthorization();
        MemberEndpoints.AddSessionAndPasswordGate(group);
        group.MapGet("/api/member/nutrition/profile", GetProfileAsync);
        group.MapPut("/api/member/nutrition/profile", SaveProfileAsync);
        group.MapGet("/api/member/nutrition/week", GetWeekAsync);
        group.MapPost("/api/member/nutrition/week", CreateWeekAsync);
        group.MapPut("/api/member/nutrition/meals/{id:int}", UpdateMealAsync);
        group.MapGet("/api/member/nutrition/dishes", GetAlternativeDishesAsync);
        group.MapPut("/api/member/nutrition/meals/{id:int}/dish", SwapMealDishAsync);
        group.MapPut("/api/member/nutrition/shopping/{foodId:int}", SetFoodBoughtAsync);
        group.MapGet("/api/member/nutrition/prices", GetPricesAsync);
        group.MapPut("/api/member/nutrition/prices", SavePriceAsync);
        group.MapGet("/api/member/nutrition/warnings", WarningsAsync);
        return endpoints;
    }

    private static async Task<IResult> GetProfileAsync(ClaimsPrincipal principal, FitGymDbContext db,
        INutritionService nutrition, CancellationToken cancellationToken)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        return member is null ? Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." })
            : Results.Ok(await nutrition.GetProfileAsync(member.MaHoiVien, cancellationToken));
    }

    private static async Task<IResult> SaveProfileAsync(ClaimsPrincipal principal, FitGymDbContext db,
        INutritionService nutrition, NutritionProfileUpdate request, CancellationToken cancellationToken)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var result = await nutrition.SaveProfileAsync(member.MaHoiVien, request, cancellationToken);
        return result.Succeeded ? Results.Ok(result.Value) : Results.BadRequest(new { message = result.Error });
    }

    private static async Task<IResult> GetWeekAsync(ClaimsPrincipal principal, FitGymDbContext db,
        INutritionService nutrition, string? start, CancellationToken cancellationToken)
    {
        if (!TryWeekStart(start, out var weekStart)) return InvalidDate();
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        return member is null ? Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." })
            : Results.Ok(await nutrition.GetWeekAsync(member.MaHoiVien, weekStart, cancellationToken));
    }

    private static async Task<IResult> CreateWeekAsync(ClaimsPrincipal principal, FitGymDbContext db,
        INutritionService nutrition, NutritionWeekRequest request, CancellationToken cancellationToken)
    {
        if (!TryWeekStart(request.Start, out var weekStart)) return InvalidDate();
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var result = await nutrition.CreateWeekAsync(member.MaHoiVien, weekStart, cancellationToken);
        return result.Succeeded ? Results.Ok(result.Value) : Results.BadRequest(new { message = result.Error });
    }

    private static async Task<IResult> UpdateMealAsync(ClaimsPrincipal principal, FitGymDbContext db,
        INutritionService nutrition, int id, NutritionMealStatusRequest request, CancellationToken cancellationToken)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var result = await nutrition.UpdateMealAsync(member.MaHoiVien, id, request.Status, cancellationToken);
        return result.Succeeded ? Results.NoContent() : Results.BadRequest(new { message = result.Error });
    }

    private static async Task<IResult> GetAlternativeDishesAsync(ClaimsPrincipal principal, FitGymDbContext db,
        INutritionService nutrition, string meal, CancellationToken cancellationToken)
    {
        if (meal is not ("Sang" or "Trua" or "Toi"))
            return Results.BadRequest(new { message = "Loại bữa phải là Sang, Trua hoặc Toi." });
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        return member is null ? Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." })
            : Results.Ok(await nutrition.GetAlternativeDishesAsync(member.MaHoiVien, meal, cancellationToken));
    }

    private static async Task<IResult> SwapMealDishAsync(ClaimsPrincipal principal, FitGymDbContext db,
        INutritionService nutrition, int id, NutritionMealSwapRequest request, CancellationToken cancellationToken)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var result = await nutrition.SwapMealDishAsync(member.MaHoiVien, id, request.DishId, cancellationToken);
        return result.Succeeded ? Results.NoContent() : Results.BadRequest(new { message = result.Error });
    }

    private static async Task<IResult> SetFoodBoughtAsync(ClaimsPrincipal principal, FitGymDbContext db,
        INutritionService nutrition, int foodId, NutritionBoughtRequest request, CancellationToken cancellationToken)
    {
        if (!TryWeekStart(request.Start, out var weekStart)) return InvalidDate();
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var result = await nutrition.SetFoodBoughtAsync(member.MaHoiVien, weekStart, foodId, request.Bought, cancellationToken);
        return result.Succeeded ? Results.NoContent() : Results.BadRequest(new { message = result.Error });
    }

    private static async Task<IResult> GetPricesAsync(ClaimsPrincipal principal, FitGymDbContext db,
        INutritionService nutrition, CancellationToken cancellationToken)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        return member is null ? Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." })
            : Results.Ok(await nutrition.GetPricesAsync(member.MaHoiVien, cancellationToken));
    }

    private static async Task<IResult> SavePriceAsync(ClaimsPrincipal principal, FitGymDbContext db,
        INutritionService nutrition, NutritionPriceUpdate request, CancellationToken cancellationToken)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var result = await nutrition.SavePriceAsync(member.MaHoiVien, request, cancellationToken);
        return result.Succeeded ? Results.NoContent() : Results.BadRequest(new { message = result.Error });
    }

    private static async Task<IResult> WarningsAsync(ClaimsPrincipal principal, FitGymDbContext db,
        INutritionService nutrition, string? start, CancellationToken cancellationToken)
    {
        if (!TryWeekStart(start, out var weekStart)) return InvalidDate();
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        return member is null ? Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." })
            : Results.Ok(await nutrition.WarningsAsync(member.MaHoiVien, weekStart, cancellationToken));
    }

    private static bool TryWeekStart(string? value, out DateTime start)
    {
        if (string.IsNullOrWhiteSpace(value))
        {
            var today = DateTime.Today;
            start = today.AddDays(-(((int)today.DayOfWeek + 6) % 7));
            return true;
        }
        return DateTime.TryParseExact(value, "yyyy-MM-dd", CultureInfo.InvariantCulture,
            DateTimeStyles.None, out start) && DateLimits.IsUsable(start);
    }

    private static IResult InvalidDate() => Results.BadRequest(new { message = "Ngày bắt đầu không hợp lệ (định dạng yyyy-MM-dd, từ năm 2000 đến 2100)." });
}
