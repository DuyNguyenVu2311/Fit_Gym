using FitGym.Application.Common;

namespace FitGym.Application.Features.Training;

/// A session can be logged, finished or marked done only on its day or up to 6 days later (UTC+7); later it is read-only.
public static class SessionWindow
{
    public const int Days = 7;
    public const string ClosedMessage = "Chỉ ghi được buổi tập trong 7 ngày gần nhất, không ghi trước cho ngày sau.";
    public static DateTime Today => DateTime.UtcNow.AddHours(7).Date;
    public static bool IsOpen(DateTime sessionDate, DateTime today) => sessionDate.Date <= today && sessionDate.Date > today.AddDays(-Days);
}

/// One logged set; WeightKg only for weighted exercises. Warm-up sets stay in the log but not in progress figures.
public sealed record LoggedSet(int ExerciseId, int SetNumber, int Reps, decimal? WeightKg, bool Warmup = false);

public sealed record ExerciseLog(
    int ExerciseId,
    string Name,
    string MuscleGroup,
    bool UsesWeight,
    int PlannedSets,
    int PlannedReps,
    int RestSeconds,
    IReadOnlyList<LoggedSet> Sets,
    IReadOnlyList<LoggedSet> Previous,
    bool SupportsAi = false);

public sealed record SessionLog(int SessionId, DateTime Date, string Status, IReadOnlyList<ExerciseLog> Exercises);

public sealed record SessionSummary(int SessionId, int Sets, decimal VolumeKg, int Minutes, IReadOnlyList<string> NewRecords);

/// On-device form-check summary; no images or landmarks reach the server. ManualReps, Fps, Device and the
/// per-rule Faults feed the accuracy table (KET_QUA_PHAN_TICH_AI, CHI_TIET_LOI_AI) that used to be a CSV on the phone.
public sealed record AnalysisInput(int ExerciseId, int Reps, decimal Confidence, string? Note, string ModelVersion,
    int? ManualReps = null, decimal? Fps = null, string? Device = null, IReadOnlyList<AiFaultCount>? Faults = null,
    IReadOnlyList<AiRepMeasure>? RepDetails = null, string? PainArea = null, string? TiredArea = null);
/// One counted rep (CHI_TIET_LAN_TAP_AI); Index starts at 1 and follows the set. Faults holds the codes of the faults and hints
/// found in it (LOI_TUNG_LAN_AI), null from an app older than luat-1.4.
public sealed record AiRepMeasure(int Index, decimal KneeDeg, decimal? TorsoDeg, decimal? HeelRise, decimal? DescentSeconds, bool Passed,
    decimal? ShinDeg = null, IReadOnlyList<string>? Faults = null);
/// Answers to the two questions after a form check.
public static class FormFeedback
{
    public static readonly string[] PainAreas = ["Không đau", "Đầu gối", "Lưng dưới", "Hông", "Cổ chân", "Nơi khác"];
    public static readonly string[] TiredAreas = ["Đùi trước", "Mông", "Lưng dưới", "Chưa thấy mỏi"];
}
/// Reps one form rule flagged, e.g. ("SQ-DEPTH", 2).
public sealed record AiFaultCount(string Code, int Count);
/// SessionId and SessionDate are null for a practice run; PassedReps is null for checks saved before reps were stored one by one.
public sealed record AnalysisRecord(int Id, int? SessionId, DateTime? SessionDate, DateTime AnalyzedUtc, int ExerciseId, string ExerciseName, int Reps, decimal Confidence, string? Note,
    int? PassedReps = null, string? PainArea = null, string? TiredArea = null, string ModelVersion = "");

/// Reps totals the sets without weight (bodyweight reps), which VolumeKg cannot show.
public sealed record WeekProgress(DateTime WeekStart, int Sessions, decimal VolumeKg, int Reps);
/// Weighted records are the set with the highest estimated one-rep max; Estimated1RmKg is null outside 1–10 reps.
/// Records by kind (warm-ups excluded): HeaviestKg and BestSetVolumeKg only for weighted exercises, MostReps for all.
public sealed record ExerciseRecord(int ExerciseId, string Name, decimal? BestWeightKg, int BestReps, DateTime Date, decimal? Estimated1RmKg,
    decimal? HeaviestKg = null, decimal? BestSetVolumeKg = null, int MostReps = 0);
public sealed record ProgressSummary(IReadOnlyList<WeekProgress> Weeks, IReadOnlyList<ExerciseRecord> Records);
public sealed record ExerciseHistoryPoint(int SessionId, DateTime Date, int Sets, decimal? BestWeightKg, int BestReps, decimal VolumeKg);
/// State: VuaTap (< 48 h since the last set), DangHoiPhuc (48–96 h), SanSang (> 96 h), ChuaTap (never).
/// A group counts when an exercise works it as a primary or secondary muscle (guide), or as its NhomCoChinh when there is no guide;
/// SecondaryOnly is true when no trained exercise works it as a primary muscle.
public sealed record MuscleActivity(string Group, int Sets, DateTime? LastTrainedUtc, string State, bool SecondaryOnly);

/// AI form rules read from SQL (CAU_HINH_AI_BAI_TAP, DANH_MUC_LOI_AI, BAI_SUA_LOI); the app scores reps on the phone with them.
public sealed record AiFix(int ExerciseId, string Name, int Sets, int Reps, string Source);
/// Hint: told to the member, never fails a rep. WithCode: the rule counts only in a rep that also breaks that one.
public sealed record AiRule(string Code, string Name, string Metric, string Unit, decimal? Min, decimal? Max, int Severity,
    string Advice, string Good, string? Of, int Window, int MinReps, string Source, IReadOnlyList<AiFix> Fixes, bool Hint, string? WithCode);
public sealed record AiRuleSet(int ExerciseId, string Version, string SetupHint, string RetryHint, decimal MinVisibility, int SmoothWindow,
    decimal MissingSeconds, decimal StandAboveDeg, decimal DownBelowDeg, int MinFaultReps, IReadOnlyList<AiRule> Rules);

public interface IWorkoutLogService
{
    Task<AiRuleSet?> AiRulesAsync(int exerciseId, CancellationToken cancellationToken = default);
    /// Adds a corrective of [faultCode] to the member's next scheduled session; returns that session's id.
    Task<OperationResult<int>> AddCorrectiveAsync(int memberId, string faultCode, int exerciseId, DateTime today, CancellationToken cancellationToken = default);
    Task<SessionLog?> GetLogAsync(int memberId, int sessionId, CancellationToken cancellationToken = default);
    Task<OperationResult> SaveSetAsync(int memberId, int sessionId, LoggedSet set, CancellationToken cancellationToken = default);
    Task<OperationResult> DeleteSetAsync(int memberId, int sessionId, int exerciseId, int setNumber, CancellationToken cancellationToken = default);
    Task<OperationResult<SessionSummary>> FinishAsync(int memberId, int sessionId, DateTime startedUtc, CancellationToken cancellationToken = default);
    Task<ProgressSummary> SummaryAsync(int memberId, DateTime today, int weeks, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<ExerciseHistoryPoint>> HistoryAsync(int memberId, int exerciseId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<MuscleActivity>> MuscleActivityAsync(int memberId, DateTime nowUtc, int days, CancellationToken cancellationToken = default);
    Task<OperationResult<int>> SaveAnalysisAsync(int memberId, int sessionId, AnalysisInput input, CancellationToken cancellationToken = default);
    /// A practice run opened from the library: no session, the member owns it directly.
    Task<OperationResult<int>> SavePracticeAnalysisAsync(int memberId, AnalysisInput input, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<AnalysisRecord>> AnalysesAsync(int memberId, int take, CancellationToken cancellationToken = default);
}
