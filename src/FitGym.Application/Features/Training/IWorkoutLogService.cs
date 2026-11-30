using FitGym.Application.Common;

namespace FitGym.Application.Features.Training;

/// One logged set: exactly one of Reps and Seconds; WeightKg only for weighted exercises.
public sealed record LoggedSet(int ExerciseId, int SetNumber, int? Reps, int? Seconds, decimal? WeightKg);

public sealed record ExerciseLog(
    int ExerciseId,
    string Name,
    string MuscleGroup,
    string Measure,
    bool UsesWeight,
    int PlannedSets,
    int? PlannedReps,
    int? PlannedSeconds,
    int RestSeconds,
    IReadOnlyList<LoggedSet> Sets,
    IReadOnlyList<LoggedSet> Previous);

public sealed record SessionLog(int SessionId, DateTime Date, string Status, IReadOnlyList<ExerciseLog> Exercises);

public sealed record SessionSummary(int SessionId, int Sets, decimal VolumeKg, int Minutes, IReadOnlyList<string> NewRecords);

public interface IWorkoutLogService
{
    Task<SessionLog?> GetLogAsync(int memberId, int sessionId, CancellationToken cancellationToken = default);
    Task<OperationResult> SaveSetAsync(int memberId, int sessionId, LoggedSet set, CancellationToken cancellationToken = default);
    Task<OperationResult> DeleteSetAsync(int memberId, int sessionId, int exerciseId, int setNumber, CancellationToken cancellationToken = default);
    Task<OperationResult<SessionSummary>> FinishAsync(int memberId, int sessionId, DateTime startedUtc, CancellationToken cancellationToken = default);
}
