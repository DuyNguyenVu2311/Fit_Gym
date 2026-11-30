namespace FitGym.Application.Features.Training;

/// The fixed muscle-group list (design v2 §5); the app's body map draws exactly these.
public static class MuscleGroups
{
    public static readonly string[] All =
        ["Ngực", "Lưng", "Vai", "Tay trước", "Tay sau", "Bụng", "Mông", "Đùi trước", "Đùi sau", "Bắp chân"];

    public static bool IsValid(string? value) => value is not null && All.Contains(value.Trim());
}
