using FitGym.Application.Features.Training;
using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using FitGym.Web.Features.Shared;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FitGym.Web.Features.Training;

// Staff web keeps only the exercise library (content the member app reads).
// Training profiles, plan suggestion/approval and AI analysis live in the member app via FitGym.Api.
// Catalog, stock and exercise library are manager work; desk staff only sell and check members in.
[Authorize(Roles = FitGymRoles.QuanLy)]
public sealed class TrainingController(ITrainingFoundationService service, FitGymDbContext auditDb) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Exercises(string? search, CancellationToken cancellationToken)
    {
        var exercises = await service.ListExercisesAsync(search, cancellationToken);
        return View(new ExerciseIndexViewModel { Search = search, Exercises = exercises });
    }

    [HttpGet]
    [Authorize(Roles = FitGymRoles.QuanLy)]
    public IActionResult CreateExercise() => View("ExerciseForm", new ExerciseFormViewModel());

    [HttpPost]
    [Authorize(Roles = FitGymRoles.QuanLy)]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CreateExercise(ExerciseFormViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View("ExerciseForm", model);
        var result = await service.CreateExerciseAsync(ToRequest(model), cancellationToken);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View("ExerciseForm", model);
        }
        await AuditTrail.WriteAsync(auditDb, User, "Thêm bài tập", "Bài tập", result.Value, model.TenBaiTap, cancellationToken);
        TempData["Success"] = "Đã thêm bài tập.";
        return RedirectToAction(nameof(Exercises));
    }

    [HttpGet]
    [Authorize(Roles = FitGymRoles.QuanLy)]
    public async Task<IActionResult> EditExercise(int id, CancellationToken cancellationToken)
    {
        var exercise = await service.GetExerciseAsync(id, cancellationToken);
        if (exercise is null) return NotFound();
        return View("ExerciseForm", new ExerciseFormViewModel
        {
            MaBaiTap = exercise.MaBaiTap,
            TenBaiTap = exercise.TenBaiTap,
            NhomCoChinh = exercise.NhomCoChinh,
            MoTa = exercise.MoTa,
            LinkVideo = exercise.LinkVideo,
            HoTroAI = exercise.HoTroAI,
            CoTa = exercise.CoTa,
            DungCu = exercise.DungCu,
            LaBaiChinh = exercise.LaBaiChinh
        });
    }

    [HttpPost]
    [Authorize(Roles = FitGymRoles.QuanLy)]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> EditExercise(ExerciseFormViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View("ExerciseForm", model);
        var result = await service.UpdateExerciseAsync(ToRequest(model), cancellationToken);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View("ExerciseForm", model);
        }
        await AuditTrail.WriteAsync(auditDb, User, "Sửa bài tập", "Bài tập", model.MaBaiTap, model.TenBaiTap, cancellationToken);
        TempData["Success"] = "Đã cập nhật bài tập.";
        return RedirectToAction(nameof(Exercises));
    }

    private static ExerciseRequest ToRequest(ExerciseFormViewModel model) => new(
        model.MaBaiTap,
        model.TenBaiTap,
        model.NhomCoChinh,
        model.MoTa,
        model.LinkVideo,
        model.HoTroAI,
        model.CoTa,
        model.DungCu,
        model.LaBaiChinh);
}
