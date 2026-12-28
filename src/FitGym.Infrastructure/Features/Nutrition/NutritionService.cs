using FitGym.Application.Common;
using FitGym.Application.Features.Nutrition;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Features.Nutrition;

public sealed class NutritionService(FitGymDbContext db) : INutritionService
{
    private const string ExpertAdvice = "Vui lòng hỏi bác sĩ hoặc chuyên gia dinh dưỡng trước khi dùng thực đơn.";
    private static readonly string[] MealTypes = ["Sang", "Trua", "Toi"];

    public async Task<NutritionProfileDto> GetProfileAsync(int memberId, CancellationToken cancellationToken = default)
    {
        var profile = await db.HoSoDinhDuong.AsNoTracking()
            .SingleOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (profile is null)
            return new(false, null, null, null, false, false, false, false, null, null, BudgetTiers.Suggest());

        var member = await db.HoiVien.AsNoTracking().SingleOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (member is null)
            return new(false, profile.MucTieu, profile.HeSoVanDong, profile.NganSachNgayVnd,
                profile.BenhThan, profile.MangThai, profile.ChoConBu, profile.BenhNenKhac, null,
                "Không tìm thấy hồ sơ hội viên.", BudgetTiers.Suggest());

        var metric = await db.ChiSoCoThe.AsNoTracking().Where(x => x.MaHoiVien == memberId)
            .OrderByDescending(x => x.NgayDo).ThenByDescending(x => x.MaChiSo)
            .Select(x => new { x.ChieuCaoCm, x.CanNangKg }).FirstOrDefaultAsync(cancellationToken);
        var enabled = await db.CaiDatHoiVien.AsNoTracking()
            .AnyAsync(x => x.MaHoiVien == memberId && x.BatDinhDuong, cancellationToken);
        return MakeProfile(profile, member.GioiTinh, member.NgaySinh, metric?.ChieuCaoCm, metric?.CanNangKg, enabled, DateTime.Today);
    }

    public async Task<OperationResult<NutritionProfileDto>> SaveProfileAsync(
        int memberId, NutritionProfileUpdate request, CancellationToken cancellationToken = default)
    {
        if (request.Goal is not (NutritionGoals.GiamCan or NutritionGoals.TangCan or NutritionGoals.DuyTri or NutritionGoals.TangCoGiamMo))
            return OperationResult<NutritionProfileDto>.Failure("Mục tiêu dinh dưỡng không hợp lệ.");
        if (request.ActivityFactor is < 1.2m or > 1.9m)
            return OperationResult<NutritionProfileDto>.Failure("Hệ số vận động phải từ 1,2 đến 1,9.");
        if (request.DailyBudgetVnd is < 1m or > 100_000_000m)
            return OperationResult<NutritionProfileDto>.Failure("Ngân sách mỗi ngày phải lớn hơn 0 và không quá 100 triệu đồng.");

        var member = await db.HoiVien.SingleOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (member is null) return OperationResult<NutritionProfileDto>.Failure("Không tìm thấy hồ sơ hội viên.");
        var metric = await db.ChiSoCoThe.AsNoTracking().Where(x => x.MaHoiVien == memberId)
            .OrderByDescending(x => x.NgayDo).ThenByDescending(x => x.MaChiSo)
            .Select(x => new { x.ChieuCaoCm, x.CanNangKg }).FirstOrDefaultAsync(cancellationToken);
        var proposed = new HoSoDinhDuong
        {
            MaHoiVien = memberId,
            MucTieu = request.Goal,
            HeSoVanDong = request.ActivityFactor,
            NganSachNgayVnd = request.DailyBudgetVnd,
            BenhThan = request.KidneyDisease,
            MangThai = request.Pregnant,
            ChoConBu = request.Breastfeeding,
            BenhNenKhac = request.OtherCondition
        };
        var targets = CalculateTargets(proposed, member.GioiTinh, member.NgaySinh, metric?.ChieuCaoCm, metric?.CanNangKg, DateTime.Today);
        if (targets?.Status == NutritionStatuses.DuoiNguongToiThieu)
            return OperationResult<NutritionProfileDto>.Failure("Mức năng lượng tính được không vượt ngưỡng 800 kcal/ngày.");

        var profile = await db.HoSoDinhDuong.SingleOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (profile is null) db.HoSoDinhDuong.Add(proposed);
        else
        {
            profile.MucTieu = proposed.MucTieu;
            profile.HeSoVanDong = proposed.HeSoVanDong;
            profile.NganSachNgayVnd = proposed.NganSachNgayVnd;
            profile.BenhThan = proposed.BenhThan;
            profile.MangThai = proposed.MangThai;
            profile.ChoConBu = proposed.ChoConBu;
            profile.BenhNenKhac = proposed.BenhNenKhac;
        }

        var settings = await db.CaiDatHoiVien.SingleOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (settings is null)
            db.CaiDatHoiVien.Add(new CaiDatHoiVien { MaHoiVien = memberId, BatDinhDuong = true });
        else settings.BatDinhDuong = true;
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult<NutritionProfileDto>.Success(await GetProfileAsync(memberId, cancellationToken));
    }

    public async Task<NutritionWeekDto> GetWeekAsync(int memberId, DateTime start, CancellationToken cancellationToken = default)
    {
        start = start.Date;
        var stored = await db.BuaAnGoiY.AsNoTracking()
            .Where(x => x.MaHoiVien == memberId && x.Ngay >= start && x.Ngay < start.AddDays(7))
            .OrderBy(x => x.Ngay).ThenBy(x => x.LoaiBua == "Sang" ? 0 : x.LoaiBua == "Trua" ? 1 : 2)
            .ToListAsync(cancellationToken);
        var dishes = await LoadDishesAsync(memberId, cancellationToken);
        var byId = dishes.ToDictionary(x => int.Parse(x.Option.Id), x => x);
        var meals = stored.Select(row =>
        {
            byId.TryGetValue(row.MaMonAn, out var dish);
            var scaledIngredients = dish is null
                ? Array.Empty<NutritionIngredientDto>()
                : dish.Ingredients.Select(i => new NutritionIngredientDto(
                    i.FoodId,
                    i.FoodName,
                    decimal.Round(i.Grams * row.SoPhan, 1, MidpointRounding.AwayFromZero),
                    decimal.Round(i.Kcal * row.SoPhan, 1, MidpointRounding.AwayFromZero),
                    decimal.Round(i.ProteinG * row.SoPhan, 1, MidpointRounding.AwayFromZero),
                    decimal.Round(i.CarbG * row.SoPhan, 1, MidpointRounding.AwayFromZero),
                    decimal.Round(i.FatG * row.SoPhan, 1, MidpointRounding.AwayFromZero),
                    decimal.Round(i.FiberG * row.SoPhan, 1, MidpointRounding.AwayFromZero),
                    decimal.Round(i.PotassiumMg * row.SoPhan, 0, MidpointRounding.AwayFromZero),
                    decimal.Round(i.CostVnd * row.SoPhan, 0, MidpointRounding.AwayFromZero))).ToArray();
            return new NutritionMealDto(row.MaBuaAn, row.Ngay, row.LoaiBua,
                dish?.Name ?? string.Empty,
                decimal.Round((dish?.Option.Kcal ?? 0) * row.SoPhan, 1, MidpointRounding.AwayFromZero),
                decimal.Round((dish?.Option.ProteinG ?? 0) * row.SoPhan, 1, MidpointRounding.AwayFromZero),
                decimal.Round((dish?.Option.CostVnd ?? 0) * row.SoPhan, 0, MidpointRounding.AwayFromZero),
                row.SoPhan, row.TrangThai,
                decimal.Round(scaledIngredients.Sum(x => x.CarbG), 1, MidpointRounding.AwayFromZero),
                decimal.Round(scaledIngredients.Sum(x => x.FatG), 1, MidpointRounding.AwayFromZero),
                decimal.Round(scaledIngredients.Sum(x => x.FiberG), 1, MidpointRounding.AwayFromZero),
                decimal.Round(scaledIngredients.Sum(x => x.PotassiumMg), 0, MidpointRounding.AwayFromZero),
                scaledIngredients);
        }).ToList();
        var profile = await db.HoSoDinhDuong.AsNoTracking().SingleOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        var targets = await GetProfileAsync(memberId, cancellationToken);
        var dailyBudget = profile?.NganSachNgayVnd ?? 0;
        var targetKcal = targets.Targets?.Kcal ?? 0;
        var targetProtein = targets.Targets?.ProteinG ?? 0;
        var dailySummaries = meals
            .GroupBy(m => m.Date.Date)
            .OrderBy(g => g.Key)
            .Select(g =>
            {
                var aggregated = g
                    .SelectMany(m => m.Ingredients ?? Array.Empty<NutritionIngredientDto>())
                    .GroupBy(i => new { i.FoodId, i.FoodName })
                    .Select(ig => new NutritionIngredientDto(
                        ig.Key.FoodId,
                        ig.Key.FoodName,
                        decimal.Round(ig.Sum(x => x.Grams), 1, MidpointRounding.AwayFromZero),
                        decimal.Round(ig.Sum(x => x.Kcal), 1, MidpointRounding.AwayFromZero),
                        decimal.Round(ig.Sum(x => x.ProteinG), 1, MidpointRounding.AwayFromZero),
                        decimal.Round(ig.Sum(x => x.CarbG), 1, MidpointRounding.AwayFromZero),
                        decimal.Round(ig.Sum(x => x.FatG), 1, MidpointRounding.AwayFromZero),
                        decimal.Round(ig.Sum(x => x.FiberG), 1, MidpointRounding.AwayFromZero),
                        decimal.Round(ig.Sum(x => x.PotassiumMg), 0, MidpointRounding.AwayFromZero),
                        decimal.Round(ig.Sum(x => x.CostVnd), 0, MidpointRounding.AwayFromZero)))
                    .OrderByDescending(x => x.CostVnd)
                    .ToArray();
                var totalCost = decimal.Round(g.Sum(x => x.CostVnd), 0, MidpointRounding.AwayFromZero);
                var overrunVnd = dailyBudget > 0 && totalCost > dailyBudget ? totalCost - dailyBudget : 0m;
                var overrunPct = dailyBudget > 0 && overrunVnd > 0
                    ? decimal.Round(overrunVnd * 100m / dailyBudget, 1, MidpointRounding.AwayFromZero)
                    : 0m;
                var reason = MenuPlanner.DescribeBudgetOverrun(totalCost, dailyBudget, targetKcal, targetProtein);
                return new NutritionDaySummaryDto(
                    g.Key,
                    decimal.Round(g.Sum(x => x.Kcal), 1, MidpointRounding.AwayFromZero),
                    decimal.Round(g.Sum(x => x.ProteinG), 1, MidpointRounding.AwayFromZero),
                    decimal.Round(g.Sum(x => x.CarbG), 1, MidpointRounding.AwayFromZero),
                    decimal.Round(g.Sum(x => x.FatG), 1, MidpointRounding.AwayFromZero),
                    decimal.Round(g.Sum(x => x.FiberG), 1, MidpointRounding.AwayFromZero),
                    decimal.Round(g.Sum(x => x.PotassiumMg), 0, MidpointRounding.AwayFromZero),
                    totalCost,
                    dailyBudget,
                    overrunVnd,
                    overrunPct,
                    reason,
                    aggregated);
            }).ToList();
        var minimumBudget = profile is null || targets.Targets is null || !MealTypes.All(m => dishes.Any(d => d.Option.Bua == m))
            ? 0
            : MenuPlanner.MinimumBudgetPerDay(dishes.Select(x => x.Option).ToList(), targets.Targets.ProteinG);
        var persistentNotes = dailySummaries
            .Where(s => s.BudgetOverrunReason is not null)
            .Select(s => $"{s.Date:dd/MM}: {s.BudgetOverrunReason}")
            .Distinct()
            .ToList();
        var bought = await db.NguyenLieuDaMua.AsNoTracking()
            .Where(x => x.MaHoiVien == memberId && x.TuanBatDau == start)
            .Select(x => x.MaThucPham).ToListAsync(cancellationToken);
        return new(start, meals, minimumBudget, persistentNotes, dailySummaries, bought);
    }

    public async Task<OperationResult<NutritionWeekDto>> CreateWeekAsync(
        int memberId, DateTime start, CancellationToken cancellationToken = default)
    {
        start = start.Date;
        var profile = await db.HoSoDinhDuong.AsNoTracking().SingleOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (profile is null) return OperationResult<NutritionWeekDto>.Failure("Hãy lưu hồ sơ dinh dưỡng trước khi tạo thực đơn.");
        if (profile.BenhThan || profile.MangThai || profile.ChoConBu || profile.BenhNenKhac)
            return OperationResult<NutritionWeekDto>.Failure(ExpertAdvice);

        var profileDto = await GetProfileAsync(memberId, cancellationToken);
        if (profileDto.Targets is null)
            return OperationResult<NutritionWeekDto>.Failure(profileDto.Recommendation ?? "Cần cập nhật thông tin cơ thể trước khi tạo thực đơn.");
        if (profileDto.Targets.Status != NutritionStatuses.BinhThuong)
            return OperationResult<NutritionWeekDto>.Failure(string.Join(" ", profileDto.Targets.Notes));

        var dishes = await LoadDishesAsync(memberId, cancellationToken);
        if (!MealTypes.All(m => dishes.Any(d => d.Option.Bua == m)))
            return OperationResult<NutritionWeekDto>.Failure("Chưa có đủ thực phẩm, giá và món ăn có nguồn để tạo thực đơn.");

        var dishById = dishes.ToDictionary(x => int.Parse(x.Option.Id));
        var existingRows = await db.BuaAnGoiY.AsNoTracking()
            .Where(x => x.MaHoiVien == memberId && x.Ngay >= start && x.Ngay < start.AddDays(7))
            .ToListAsync(cancellationToken);
        var lockedMeals = new Dictionary<(int Day, string Meal), DishOption>();
        foreach (var row in existingRows.Where(x => x.TrangThai == "DaAn"))
        {
            var dayIndex = (row.Ngay.Date - start).Days;
            if (dayIndex is >= 0 and < 7 && dishById.TryGetValue(row.MaMonAn, out var dish))
                lockedMeals[(dayIndex, row.LoaiBua)] = dish.Option with { Portion = row.SoPhan };
        }
        var rotationOffset = existingRows.Count > 0
            ? ((existingRows.Sum(x => x.MaMonAn) + DateTime.UtcNow.Second) % 11) + 1
            : 0;
        var plan = MenuPlanner.PlanWeek(dishes.Select(x => x.Option).ToList(), profile.NganSachNgayVnd,
            profileDto.Targets.Kcal, profileDto.Targets.ProteinG, rotationOffset, lockedMeals);
        var newRows = plan.Days.SelectMany((day, offset) => day.Meals
            .Where(option => !lockedMeals.ContainsKey((offset, option.Bua)))
            .Select(option => new BuaAnGoiY
            {
                MaHoiVien = memberId,
                Ngay = start.AddDays(offset),
                LoaiBua = option.Bua,
                MaMonAn = int.Parse(option.Id),
                SoPhan = option.Portion,
                TrangThai = "GoiY"
            })).ToList();

        await using var transaction = await db.Database.BeginTransactionAsync(cancellationToken);
        db.BuaAnGoiY.RemoveRange(db.BuaAnGoiY.Where(x => x.MaHoiVien == memberId && x.Ngay >= start && x.Ngay < start.AddDays(7) && x.TrangThai != "DaAn"));
        await db.SaveChangesAsync(cancellationToken);
        db.BuaAnGoiY.AddRange(newRows);
        await db.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        var result = await GetWeekAsync(memberId, start, cancellationToken);
        return OperationResult<NutritionWeekDto>.Success(result with { MinBudgetPerDayVnd = plan.MinBudgetPerDayVnd, Notes = plan.Notes });
    }

    public async Task<OperationResult> UpdateMealAsync(int memberId, int mealId, string status, CancellationToken cancellationToken = default)
    {
        if (status is not ("DaAn" or "AnKhac"))
            return OperationResult.Failure("Trạng thái bữa ăn phải là DaAn hoặc AnKhac.");
        var meal = await db.BuaAnGoiY.SingleOrDefaultAsync(x => x.MaBuaAn == mealId && x.MaHoiVien == memberId, cancellationToken);
        if (meal is null) return OperationResult.Failure("Không tìm thấy bữa ăn được gợi ý.");
        meal.TrangThai = status;
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<IReadOnlyList<NutritionDishOptionDto>> GetAlternativeDishesAsync(
        int memberId, string meal, CancellationToken cancellationToken = default)
    {
        if (meal is not ("Sang" or "Trua" or "Toi"))
            return Array.Empty<NutritionDishOptionDto>();
        var dishes = await LoadDishesAsync(memberId, cancellationToken);
        return dishes
            .Where(x => x.Option.Bua == meal)
            .OrderBy(x => x.Option.CostVnd)
            .ThenBy(x => x.Name)
            .Select(x => new NutritionDishOptionDto(
                int.Parse(x.Option.Id),
                x.Name,
                x.Option.Bua,
                decimal.Round(x.Option.Kcal, 1),
                decimal.Round(x.Option.ProteinG, 1),
                decimal.Round(x.Ingredients.Sum(i => i.CarbG), 1),
                decimal.Round(x.Option.FatG, 1),
                x.Option.CostVnd))
            .ToList();
    }

    public async Task<OperationResult> SwapMealDishAsync(
        int memberId, int mealId, int dishId, CancellationToken cancellationToken = default)
    {
        if (dishId <= 0) return OperationResult.Failure("Mã món ăn không hợp lệ.");
        var meal = await db.BuaAnGoiY.SingleOrDefaultAsync(x => x.MaBuaAn == mealId && x.MaHoiVien == memberId, cancellationToken);
        if (meal is null) return OperationResult.Failure("Không tìm thấy bữa ăn được gợi ý.");
        if (string.Equals(meal.TrangThai, "DaAn", StringComparison.Ordinal))
            return OperationResult.Failure("Bữa ăn đã đánh dấu hoàn thành, không thể đổi món.");
        var targetDish = await db.MonAn.AsNoTracking().SingleOrDefaultAsync(x => x.MaMonAn == dishId, cancellationToken);
        if (targetDish is null) return OperationResult.Failure("Không tìm thấy món ăn thay thế.");
        if (!string.Equals(targetDish.LoaiBua, meal.LoaiBua, StringComparison.Ordinal))
            return OperationResult.Failure("Món thay thế phải thuộc cùng loại bữa ăn.");
        meal.MaMonAn = dishId;
        meal.TrangThai = "GoiY";
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<OperationResult> SetFoodBoughtAsync(
        int memberId, DateTime weekStart, int foodId, bool bought, CancellationToken cancellationToken = default)
    {
        weekStart = weekStart.Date;
        if (weekStart.DayOfWeek != DayOfWeek.Monday)
            return OperationResult.Failure("Tuần đi chợ phải bắt đầu từ thứ Hai.");
        var rows = db.NguyenLieuDaMua.Where(x => x.MaHoiVien == memberId && x.TuanBatDau == weekStart && x.MaThucPham == foodId);
        if (!bought)
        {
            await rows.ExecuteDeleteAsync(cancellationToken);
            return OperationResult.Success();
        }

        var onTheMenu = await (from meal in db.BuaAnGoiY
                               join recipe in db.CongThucMon on meal.MaMonAn equals recipe.MaMonAn
                               where meal.MaHoiVien == memberId && recipe.MaThucPham == foodId
                                   && meal.Ngay >= weekStart && meal.Ngay < weekStart.AddDays(7)
                               select recipe.MaThucPham).AnyAsync(cancellationToken);
        if (!onTheMenu) return OperationResult.Failure("Nguyên liệu này không có trong thực đơn tuần.");
        if (await rows.AnyAsync(cancellationToken)) return OperationResult.Success();
        db.NguyenLieuDaMua.Add(new NguyenLieuDaMua
        {
            MaHoiVien = memberId, TuanBatDau = weekStart, MaThucPham = foodId, NgayMua = DateTime.Today
        });
        try
        {
            await db.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException exception) when (SqlConflict.Is(exception))
        {
            // The same tick was saved by another request at this moment.
            if (!await rows.AsNoTracking().AnyAsync(cancellationToken)) throw;
        }
        return OperationResult.Success();
    }

    public async Task<IReadOnlyList<NutritionPriceDto>> GetPricesAsync(int memberId, CancellationToken cancellationToken = default)
    {
        var overrides = await db.GiaRiengHoiVien.AsNoTracking().Where(x => x.MaHoiVien == memberId)
            .ToDictionaryAsync(x => x.MaThucPham, cancellationToken);
        var marketPrices = await (from price in db.GiaThucPham.AsNoTracking()
                                  join store in db.NoiBan.AsNoTracking() on price.MaNoiBan equals store.MaNoiBan
                                  join food in db.ThucPham.AsNoTracking() on price.MaThucPham equals food.MaThucPham
                                  orderby food.TenThucPham, price.NgayGhiNhan descending
                                  select new { price, store.TenNoiBan, food.TenThucPham }).ToListAsync(cancellationToken);
        var foods = await db.ThucPham.AsNoTracking()
            .Select(x => new
            {
                x.MaThucPham,
                x.TenThucPham,
                x.NhomThucPham,
                x.KcalMoi100G,
                x.ProteinGMoi100G,
                x.CarbGMoi100G,
                x.ChatBeoGMoi100G,
                x.ChatXoGMoi100G,
                x.KaliMgMoi100G,
            }).ToListAsync(cancellationToken);
        var current = MarketPrices.Current(marketPrices.Select(x => x.price)).Select(x => x.MaGia).ToHashSet();
        var marketPricesByFood = marketPrices.Where(x => current.Contains(x.price.MaGia)).GroupBy(x => x.price.MaThucPham)
            .ToDictionary(x => x.Key, x => x.ToArray());
        var result = new List<NutritionPriceDto>();
        foreach (var food in foods)
        {
            if (overrides.TryGetValue(food.MaThucPham, out var own))
            {
                result.Add(new(food.MaThucPham, food.TenThucPham, own.GiaVnd, own.KhoiLuongGram, own.NgayCapNhat,
                    null, true, false, null, food.NhomThucPham, food.KcalMoi100G, food.ProteinGMoi100G,
                    food.CarbGMoi100G, food.ChatBeoGMoi100G, food.ChatXoGMoi100G, food.KaliMgMoi100G));
                continue;
            }
            if (!marketPricesByFood.TryGetValue(food.MaThucPham, out var foodPrices))
            {
                result.Add(new(food.MaThucPham, food.TenThucPham, null, null, null, null, false, false, null,
                    food.NhomThucPham, food.KcalMoi100G, food.ProteinGMoi100G, food.CarbGMoi100G,
                    food.ChatBeoGMoi100G, food.ChatXoGMoi100G, food.KaliMgMoi100G));
                continue;
            }

            var realPrices = foodPrices.Where(x => !x.price.LaDuLieuMau).ToArray();
            result.AddRange((realPrices.Length > 0 ? realPrices : foodPrices).Select(x => new NutritionPriceDto(
                food.MaThucPham, food.TenThucPham, x.price.GiaVnd, x.price.KhoiLuongGram,
                x.price.NgayGhiNhan, x.TenNoiBan, false, x.price.LaDuLieuMau, x.price.NguonUrl,
                food.NhomThucPham, food.KcalMoi100G, food.ProteinGMoi100G, food.CarbGMoi100G,
                food.ChatBeoGMoi100G, food.ChatXoGMoi100G, food.KaliMgMoi100G)));
        }
        return result.OrderBy(x => x.FoodName).ThenBy(x => x.Seller).ToList();
    }

    public async Task<OperationResult> SavePriceAsync(int memberId, NutritionPriceUpdate request, CancellationToken cancellationToken = default)
    {
        // Same limits as the staff price page; below them decimal(18,2) would round to 0.
        if (request.FoodId <= 0 || request.PriceVnd is < 1m or > 100_000_000m || request.PackageWeightGram is < 1m or > 1_000_000m)
            return OperationResult.Failure("Giá phải từ 1 đến 100 triệu đồng, khối lượng gói từ 1 g đến 1.000 kg.");
        if (!await db.ThucPham.AnyAsync(x => x.MaThucPham == request.FoodId, cancellationToken))
            return OperationResult.Failure("Không tìm thấy thực phẩm.");
        var price = await db.GiaRiengHoiVien.SingleOrDefaultAsync(
            x => x.MaHoiVien == memberId && x.MaThucPham == request.FoodId, cancellationToken);
        if (price is null)
            db.GiaRiengHoiVien.Add(new GiaRiengHoiVien
            {
                MaHoiVien = memberId,
                MaThucPham = request.FoodId,
                GiaVnd = request.PriceVnd,
                KhoiLuongGram = request.PackageWeightGram,
                NgayCapNhat = DateTime.Today
            });
        else
        {
            price.GiaVnd = request.PriceVnd;
            price.KhoiLuongGram = request.PackageWeightGram;
            price.NgayCapNhat = DateTime.Today;
        }
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<IReadOnlyList<NutritionWarningDto>> WarningsAsync(
        int memberId, DateTime start, CancellationToken cancellationToken = default)
    {
        start = start.Date;
        var profile = await db.HoSoDinhDuong.AsNoTracking().SingleOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (profile is null) return Array.Empty<NutritionWarningDto>();
        if (profile.BenhThan || profile.MangThai || profile.ChoConBu || profile.BenhNenKhac)
            return [new NutritionWarningDto(null, new("GROUP", "Red", ExpertAdvice, "Thông tin người dùng"))];

        var meals = await db.BuaAnGoiY.AsNoTracking()
            .Where(x => x.MaHoiVien == memberId && x.Ngay >= start && x.Ngay < start.AddDays(7))
            .ToListAsync(cancellationToken);
        var dishData = await LoadDishesAsync(memberId, cancellationToken);
        var dishes = dishData.ToDictionary(x => int.Parse(x.Option.Id));
        if (meals.Count == 0 || !meals.All(x => dishes.ContainsKey(x.MaMonAn))) return Array.Empty<NutritionWarningDto>();
        var thresholds = await db.NguongAnToan.AsNoTracking().ToListAsync(cancellationToken);
        IReadOnlyList<SafetyThreshold> rules = thresholds.Count == 0
            ? SafetyThreshold.Defaults
            : thresholds.Select(x => new SafetyThreshold(x.MaNguong, x.GiaTri, x.DonVi, x.MucCanhBao, x.DieuKienApDung, x.Nguon)).ToList();
        var metricWeight = await db.ChiSoCoThe.AsNoTracking().Where(x => x.MaHoiVien == memberId)
            .OrderByDescending(x => x.NgayDo).ThenByDescending(x => x.MaChiSo)
            .Select(x => (decimal?)x.CanNangKg).FirstOrDefaultAsync(cancellationToken);
        if (metricWeight is null or <= 0) return Array.Empty<NutritionWarningDto>();

        var flags = new SafetyFlags(profile.BenhNenKhac, profile.BenhThan);
        var alerts = new List<NutritionWarningDto>();
        foreach (var day in Enumerable.Range(0, 7).Select(offset => start.AddDays(offset)))
        {
            var selected = meals.Where(x => x.Ngay == day)
                .Select(x => new DishPortion(dishes[x.MaMonAn], x.SoPhan)).ToList();
            if (selected.Count == 0) continue;
            var totals = Totals(selected);
            alerts.AddRange(SafetyCheck.Evaluate(totals, metricWeight.Value, flags,
                    rules.Where(x => x.AppliesTo != "WeeklyRedMeat").ToList())
                .Select(x => new NutritionWarningDto(day, x)));
        }
        var weekTotals = Totals(meals.Select(x => new DishPortion(dishes[x.MaMonAn], x.SoPhan)).ToList());
        alerts.AddRange(SafetyCheck.Evaluate(weekTotals, metricWeight.Value, flags,
                rules.Where(x => x.AppliesTo == "WeeklyRedMeat").ToList())
            .Select(x => new NutritionWarningDto(null, x)));
        return alerts;
    }

    private async Task<List<DishData>> LoadDishesAsync(int memberId, CancellationToken cancellationToken)
    {
        var ingredients = await (from recipe in db.CongThucMon.AsNoTracking()
                                 join dish in db.MonAn.AsNoTracking() on recipe.MaMonAn equals dish.MaMonAn
                                 join food in db.ThucPham.AsNoTracking() on recipe.MaThucPham equals food.MaThucPham
                                 select new { recipe, dish, food }).ToListAsync(cancellationToken);
        var ownPrices = await db.GiaRiengHoiVien.AsNoTracking().Where(x => x.MaHoiVien == memberId)
            .ToDictionaryAsync(x => x.MaThucPham, cancellationToken);
        var marketPrices = MarketPrices.Current(await db.GiaThucPham.AsNoTracking().ToListAsync(cancellationToken));
        var groups = ingredients.GroupBy(x => x.dish.MaMonAn);
        var result = new List<DishData>();
        foreach (var group in groups)
        {
            decimal cost = 0, kcal = 0, protein = 0, fat = 0, satFat = 0, sugar = 0, salt = 0;
            decimal eggs = 0, redMeat = 0, processedMeat = 0, highMercury = 0;
            var dishIngredients = new List<NutritionIngredientDto>();
            var missingPrice = false;
            string? name = null;
            string? meal = null;
            foreach (var row in group)
            {
                name = row.dish.TenMon;
                meal = row.dish.LoaiBua;
                var grams = row.recipe.SoGram;
                var factor = grams / 100m;
                var rowKcal = row.food.KcalMoi100G * factor;
                var rowProtein = row.food.ProteinGMoi100G * factor;
                var rowCarb = row.food.CarbGMoi100G * factor;
                var rowFat = row.food.ChatBeoGMoi100G * factor;
                var rowFiber = row.food.ChatXoGMoi100G * factor;
                var rowPotassium = row.food.KaliMgMoi100G * factor;
                kcal += rowKcal;
                protein += rowProtein;
                fat += rowFat;
                satFat += row.food.ChatBeoBaoHoaGMoi100G * factor;
                sugar += row.food.DuongTuDoGMoi100G * factor;
                salt += row.food.MuoiGMoi100G * factor;
                eggs += row.recipe.SoTrung ?? 0;
                if (row.food.LaThitDo) redMeat += grams;
                if (row.food.LaThitCheBien) processedMeat += grams;
                if (row.food.LaCaNhieuThuyNgan) highMercury += row.recipe.SoPhanCaNhieuThuyNgan ?? 0;
                decimal rowCost = 0;
                if (ownPrices.TryGetValue(row.food.MaThucPham, out var own))
                    rowCost = own.GiaVnd * grams / own.KhoiLuongGram;
                else
                {
                    var availablePrices = marketPrices.Where(x => x.MaThucPham == row.food.MaThucPham && x.KhoiLuongGram > 0).ToArray();
                    var realPrices = availablePrices.Where(x => !x.LaDuLieuMau).ToArray();
                    var preferredPrices = realPrices.Length > 0 ? realPrices : availablePrices;
                    var marketPrice = preferredPrices.OrderBy(x => x.GiaVnd / x.KhoiLuongGram)
                        .ThenByDescending(x => x.NgayGhiNhan).FirstOrDefault();
                    if (marketPrice is null) missingPrice = true;
                    else rowCost = marketPrice.GiaVnd * grams / marketPrice.KhoiLuongGram;
                }
                cost += rowCost;
                dishIngredients.Add(new NutritionIngredientDto(
                    row.food.MaThucPham, row.food.TenThucPham, grams,
                    rowKcal, rowProtein, rowCarb, rowFat, rowFiber, rowPotassium, rowCost));
            }
            if (missingPrice || name is null || meal is null) continue;
            var option = new DishOption(group.Key.ToString(), meal, kcal, protein, fat, satFat,
                sugar, salt, (int)decimal.Round(eggs, MidpointRounding.AwayFromZero), redMeat,
                processedMeat > 0, highMercury > 0, decimal.Round(cost, 0, MidpointRounding.AwayFromZero));
            result.Add(new DishData(name, option, redMeat, processedMeat, highMercury, dishIngredients));
        }
        return result;
    }

    private static NutritionTotals Totals(IEnumerable<DishPortion> dishes)
    {
        var list = dishes.ToList();
        return new NutritionTotals(list.Sum(x => x.Dish.Option.Eggs * x.Portion),
            list.Sum(x => x.Dish.Option.ProteinG * x.Portion), list.Sum(x => x.Dish.Option.SaltG * x.Portion),
            list.Sum(x => x.Dish.Option.FreeSugarG * x.Portion), list.Sum(x => x.Dish.Option.SatFatG * x.Portion),
            list.Sum(x => x.Dish.Option.Kcal * x.Portion), list.Sum(x => x.Dish.RedMeatG * x.Portion),
            list.Sum(x => x.Dish.ProcessedMeatG * x.Portion), list.Sum(x => x.Dish.HighMercuryServings * x.Portion));
    }

    private static NutritionProfileDto MakeProfile(HoSoDinhDuong profile, string? gender, DateTime? birthDate,
        decimal? heightCm, decimal? weightKg, bool enabled, DateTime today)
    {
        var targets = CalculateTargets(profile, gender, birthDate, heightCm, weightKg, today);
        var blocked = profile.BenhThan || profile.MangThai || profile.ChoConBu || profile.BenhNenKhac;
        var age = AgeOnDate(birthDate, today);
        var recommendation = blocked || age is < 18
            ? ExpertAdvice
            : targets is null ? "Cần cập nhật ngày sinh, giới tính, chiều cao và cân nặng trước khi tính nhu cầu." : null;
        return new(enabled, profile.MucTieu, profile.HeSoVanDong, profile.NganSachNgayVnd,
            profile.BenhThan, profile.MangThai, profile.ChoConBu, profile.BenhNenKhac,
            blocked ? null : targets, recommendation, BudgetTiers.Suggest());
    }

    private static NutritionResult? CalculateTargets(HoSoDinhDuong profile, string? gender, DateTime? birthDate,
        decimal? heightCm, decimal? weightKg, DateTime today)
    {
        if (gender is not ("Nam" or "Nữ") || birthDate is null || heightCm is null or <= 0 || weightKg is null or <= 0)
            return null;
        var age = AgeOnDate(birthDate, today);
        if (age is null or < 18) return null;
        return NutritionTargets.Calculate(new NutritionInput(gender, age.Value, heightCm.Value, weightKg.Value,
            profile.HeSoVanDong, profile.MucTieu, profile.BenhThan, profile.MangThai, profile.ChoConBu, profile.BenhNenKhac));
    }

    private static int? AgeOnDate(DateTime? birthDate, DateTime today)
    {
        if (birthDate is null || birthDate.Value.Date > today.Date) return null;
        var age = today.Year - birthDate.Value.Year;
        if (birthDate.Value.Date > today.AddYears(-age)) age--;
        return age;
    }

    private sealed record DishData(string Name, DishOption Option, decimal RedMeatG,
        decimal ProcessedMeatG, decimal HighMercuryServings, IReadOnlyList<NutritionIngredientDto> Ingredients);
    private sealed record DishPortion(DishData Dish, decimal Portion);
}
