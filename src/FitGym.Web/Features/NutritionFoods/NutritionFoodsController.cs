using System.Globalization;
using System.Text;
using FitGym.Application.Models;
using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using FitGym.Web.Features.Shared;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Web.Features.NutritionFoods;

public sealed record FoodCategoryOption(string Code, string Label);

public sealed record NutritionFoodRowVm(
    int MaThucPham,
    string TenThucPham,
    string NhomThucPham,
    int NhomNOVA,
    decimal KcalMoi100G,
    decimal ProteinGMoi100G,
    decimal CarbGMoi100G,
    decimal ChatBeoGMoi100G,
    decimal ChatXoGMoi100G,
    decimal KaliMgMoi100G,
    string Nguon,
    decimal? GiaVnd,
    decimal? KhoiLuongGram,
    int? MaNoiBan,
    string? TenNoiBan,
    DateTime? NgayGhiNhan);

public sealed class NutritionFoodsIndexVm
{
    public string? Search { get; set; }
    public string? Category { get; set; }
    public IReadOnlyList<FoodCategoryOption> Categories { get; set; } = [];
    public IReadOnlyList<NoiBan> Stores { get; set; } = [];
    public IReadOnlyList<NutritionFoodRowVm> Foods { get; set; } = [];
}

[Authorize(Roles = FitGymRoles.QuanLy)]
public sealed class NutritionFoodsController(FitGymDbContext db) : Controller
{
    public static readonly IReadOnlyList<FoodCategoryOption> Categories =
    [
        new("ThitCa", "Thịt & Cá"),
        new("TrungSuaDau", "Trứng, Sữa & Đậu"),
        new("TinhBot", "Tinh bột"),
        new("RauCu", "Rau củ"),
        new("TraiCay", "Trái cây"),
        new("ChatBeoHat", "Chất béo & Hạt")
    ];

    private const decimal MaxPriceVnd = 100_000_000m;
    private const decimal MaxPackageGram = 1_000_000m;

    private static readonly HashSet<string> ValidCategoryCodes = Categories.Select(x => x.Code).ToHashSet(StringComparer.Ordinal);

    [HttpGet]
    public async Task<IActionResult> Index(string? search, string? category, CancellationToken cancellationToken)
    {
        var stores = await db.NoiBan.AsNoTracking().OrderBy(x => x.TenNoiBan).ToListAsync(cancellationToken);
        var storeById = stores.ToDictionary(x => x.MaNoiBan, x => x.TenNoiBan);

        var foodQuery = db.ThucPham.AsNoTracking().AsQueryable();
        if (!string.IsNullOrWhiteSpace(category) && ValidCategoryCodes.Contains(category))
            foodQuery = foodQuery.Where(x => x.NhomThucPham == category);

        var foods = await foodQuery.OrderBy(x => x.NhomThucPham).ThenBy(x => x.TenThucPham).ToListAsync(cancellationToken);
        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = NormalizeSearch(search);
            foods = foods.Where(x => NormalizeSearch(x.TenThucPham).Contains(term, StringComparison.Ordinal)).ToList();
        }
        var foodIds = foods.Select(x => x.MaThucPham).ToList();
        var prices = await db.GiaThucPham.AsNoTracking()
            .Where(x => foodIds.Contains(x.MaThucPham))
            .OrderByDescending(x => x.NgayGhiNhan)
            .ThenBy(x => x.LaDuLieuMau)
            .ToListAsync(cancellationToken);
        var latestByFood = prices.GroupBy(x => x.MaThucPham).ToDictionary(g => g.Key, g => g.First());

        var rows = foods.Select(f =>
        {
            latestByFood.TryGetValue(f.MaThucPham, out var p);
            string? storeName = p is not null && storeById.TryGetValue(p.MaNoiBan, out var s) ? s : null;
            return new NutritionFoodRowVm(
                f.MaThucPham, f.TenThucPham, f.NhomThucPham, f.NhomNOVA,
                f.KcalMoi100G, f.ProteinGMoi100G, f.CarbGMoi100G, f.ChatBeoGMoi100G,
                f.ChatXoGMoi100G, f.KaliMgMoi100G, f.Nguon,
                p?.GiaVnd, p?.KhoiLuongGram, p?.MaNoiBan, storeName, p?.NgayGhiNhan);
        }).ToList();

        return View(new NutritionFoodsIndexVm
        {
            Search = search,
            Category = category,
            Categories = Categories,
            Stores = stores,
            Foods = rows
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UpdatePrice(
        int maThucPham, int maNoiBan, decimal giaVnd, decimal khoiLuongGram,
        string? search, string? category, CancellationToken cancellationToken)
    {
        var isAjax = string.Equals(Request.Headers["X-Requested-With"], "XMLHttpRequest", StringComparison.OrdinalIgnoreCase);

        if (maThucPham <= 0 || maNoiBan <= 0 || giaVnd is <= 0 or > MaxPriceVnd || khoiLuongGram is <= 0 or > MaxPackageGram)
        {
            const string msg = "Giá (tối đa 100 triệu đ) và khối lượng gói (tối đa 1.000 kg) phải lớn hơn 0 và chọn nơi bán hợp lệ.";
            if (isAjax) return BadRequest(new { ok = false, message = msg });
            TempData["Error"] = msg;
            return RedirectToAction(nameof(Index), new { search, category });
        }
        var foodExists = await db.ThucPham.AnyAsync(x => x.MaThucPham == maThucPham, cancellationToken);
        var store = await db.NoiBan.AsNoTracking().SingleOrDefaultAsync(x => x.MaNoiBan == maNoiBan, cancellationToken);
        if (!foodExists || store is null)
        {
            const string msg = "Không tìm thấy thực phẩm hoặc nơi bán.";
            if (isAjax) return BadRequest(new { ok = false, message = msg });
            TempData["Error"] = msg;
            return RedirectToAction(nameof(Index), new { search, category });
        }

        var today = DateTime.Today;
        var existing = await db.GiaThucPham.SingleOrDefaultAsync(
            x => x.MaThucPham == maThucPham && x.MaNoiBan == maNoiBan && x.NgayGhiNhan == today,
            cancellationToken);
        if (existing is null)
        {
            db.GiaThucPham.Add(new GiaThucPham
            {
                MaThucPham = maThucPham,
                MaNoiBan = maNoiBan,
                GiaVnd = giaVnd,
                KhoiLuongGram = khoiLuongGram,
                NgayGhiNhan = today,
                LaKhuyenMai = false,
                LaDuLieuMau = false
            });
        }
        else
        {
            existing.GiaVnd = giaVnd;
            existing.KhoiLuongGram = khoiLuongGram;
            existing.LaDuLieuMau = false;
        }
        await db.SaveChangesAsync(cancellationToken);
        await AuditTrail.WriteAsync(db, User, "Sửa giá thực phẩm", "Thực phẩm", maThucPham, $"{VndMoney.Format(giaVnd)} / {khoiLuongGram:0.##} g, {store.TenNoiBan}", cancellationToken);
        if (isAjax)
        {
            return Json(new
            {
                ok = true,
                message = "Đã lưu",
                meta = $"{store.TenNoiBan} · {today:dd/MM/yyyy}"
            });
        }
        TempData["Success"] = "Đã cập nhật giá bán lẻ thực phẩm.";
        return RedirectToAction(nameof(Index), new { search, category });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(
        string tenThucPham, string nhomThucPham, int nhomNOVA,
        decimal kcalMoi100G, decimal proteinGMoi100G, decimal carbGMoi100G,
        decimal chatBeoGMoi100G, decimal chatXoGMoi100G, decimal kaliMgMoi100G,
        string? nguon, int? maNoiBan, decimal? giaVnd, decimal? khoiLuongGram,
        CancellationToken cancellationToken)
    {
        tenThucPham = (tenThucPham ?? string.Empty).Trim();
        if (string.IsNullOrWhiteSpace(tenThucPham) || !ValidCategoryCodes.Contains(nhomThucPham) || nhomNOVA is < 1 or > 4)
        {
            TempData["Error"] = "Vui lòng nhập tên thực phẩm, nhóm hợp lệ và phân loại NOVA từ 1 đến 4.";
            return RedirectToAction(nameof(Index));
        }
        if (kcalMoi100G < 0 || proteinGMoi100G < 0 || carbGMoi100G < 0 || chatBeoGMoi100G < 0 || chatXoGMoi100G < 0 || kaliMgMoi100G < 0)
        {
            TempData["Error"] = "Các chỉ số dinh dưỡng trên 100g phải lớn hơn hoặc bằng 0.";
            return RedirectToAction(nameof(Index));
        }
        // Limits follow THUC_PHAM column sizes and what 100 g of food can contain.
        if (!ModelState.IsValid || tenThucPham.Length > 200 || nguon?.Trim().Length > 300 || kcalMoi100G > 1000 || kaliMgMoi100G > 100_000
            || proteinGMoi100G > 100 || carbGMoi100G > 100 || chatBeoGMoi100G > 100 || chatXoGMoi100G > 100
            || giaVnd > MaxPriceVnd || khoiLuongGram > MaxPackageGram)
        {
            TempData["Error"] = "Dữ liệu không hợp lệ: tên tối đa 200 ký tự, nguồn tối đa 300 ký tự, mỗi 100g không quá 1.000 kcal và 100g mỗi chất, giá tối đa 100 triệu đ.";
            return RedirectToAction(nameof(Index));
        }
        var hasPriceInput = giaVnd.HasValue || khoiLuongGram.HasValue;
        if (hasPriceInput && (giaVnd is null or <= 0 || khoiLuongGram is null or <= 0 || maNoiBan is null or <= 0))
        {
            TempData["Error"] = "Khi nhập giá khởi tạo, cần điền đủ nơi bán, giá bán (> 0) và khối lượng gói (> 0).";
            return RedirectToAction(nameof(Index));
        }
        var lowerName = tenThucPham.ToLower();
        if (await db.ThucPham.AnyAsync(x => x.TenThucPham.ToLower() == lowerName, cancellationToken))
        {
            TempData["Error"] = "Tên thực phẩm đã tồn tại trong danh mục.";
            return RedirectToAction(nameof(Index));
        }

        var food = new ThucPham
        {
            TenThucPham = tenThucPham,
            NhomThucPham = nhomThucPham,
            NhomNOVA = nhomNOVA,
            KcalMoi100G = kcalMoi100G,
            ProteinGMoi100G = proteinGMoi100G,
            CarbGMoi100G = carbGMoi100G,
            ChatBeoGMoi100G = chatBeoGMoi100G,
            ChatBeoBaoHoaGMoi100G = 0,
            ChatXoGMoi100G = chatXoGMoi100G,
            KaliMgMoi100G = kaliMgMoi100G,
            DuongTuDoGMoi100G = 0,
            MuoiGMoi100G = 0,
            Nguon = string.IsNullOrWhiteSpace(nguon) ? "Quản lý nhập" : nguon.Trim()
        };
        db.ThucPham.Add(food);
        await db.SaveChangesAsync(cancellationToken);

        if (maNoiBan is > 0 && giaVnd is > 0 && khoiLuongGram is > 0
            && await db.NoiBan.AnyAsync(x => x.MaNoiBan == maNoiBan.Value, cancellationToken))
        {
            db.GiaThucPham.Add(new GiaThucPham
            {
                MaThucPham = food.MaThucPham,
                MaNoiBan = maNoiBan.Value,
                GiaVnd = giaVnd.Value,
                KhoiLuongGram = khoiLuongGram.Value,
                NgayGhiNhan = DateTime.Today,
                LaKhuyenMai = false,
                LaDuLieuMau = false
            });
            await db.SaveChangesAsync(cancellationToken);
        }

        await AuditTrail.WriteAsync(db, User, "Thêm thực phẩm", "Thực phẩm", food.MaThucPham, tenThucPham, cancellationToken);
        TempData["Success"] = $"Đã thêm thực phẩm \"{tenThucPham}\".";
        return RedirectToAction(nameof(Index), new { category = nhomThucPham });
    }

    private static string NormalizeSearch(string value)
    {
        var normalized = value.Trim().Normalize(NormalizationForm.FormD);
        var sb = new StringBuilder(normalized.Length);
        foreach (var c in normalized)
        {
            if (CharUnicodeInfo.GetUnicodeCategory(c) == UnicodeCategory.NonSpacingMark)
                continue;
            sb.Append(c switch
            {
                'đ' or 'Đ' => 'd',
                _ => char.ToLowerInvariant(c)
            });
        }
        return sb.ToString();
    }
}
