namespace FitGym.Application.Features.Training;

/// The fixed muscle-group list (design v2 §5); the app's body map draws exactly these.
public static class MuscleGroups
{
    public static readonly string[] All =
        ["Ngực", "Lưng", "Vai", "Tay trước", "Tay sau", "Bụng", "Mông", "Đùi trước", "Đùi sau", "Bắp chân"];

    public static bool IsValid(string? value) => value is not null && All.Contains(value.Trim());

    /// <summary>Guide muscle keys (BAI_TAP.HuongDan, docs/exercise-guides/guides.json) → the fixed group they belong to.</summary>
    public static readonly IReadOnlyDictionary<string, string> GuideMuscles = new Dictionary<string, string>
    {
        ["pectoralisMajor"] = "Ngực",
        ["deltoid"] = "Vai",
        ["latissimusDorsi"] = "Lưng",
        ["trapezius"] = "Lưng",
        ["rhomboidMajor"] = "Lưng",
        ["erectorSpinae"] = "Lưng",
        ["bicepsBrachii"] = "Tay trước",
        ["brachialis"] = "Tay trước",
        ["brachioradialis"] = "Tay trước",
        ["tricepsBrachii"] = "Tay sau",
        ["rectusAbdominis"] = "Bụng",
        ["transversusAbdominis"] = "Bụng",
        ["obliques"] = "Bụng",
        ["gluteusMaximus"] = "Mông",
        ["gluteusMedius"] = "Mông",
        ["quadriceps"] = "Đùi trước",
        ["hamstrings"] = "Đùi sau",
        // No inner-thigh group in the fixed list; adductor magnus sits at the back of the thigh (same call as the app figure).
        ["adductorMagnus"] = "Đùi sau",
        ["gastrocnemius"] = "Bắp chân",
        ["soleus"] = "Bắp chân",
    };
}
