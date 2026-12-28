namespace FitGym.Application.Models;

/// <summary>Dates typed into a URL: outside 2000–2100 the day arithmetic can overflow, and no gym data exists there.</summary>
public static class DateLimits
{
    public static bool IsUsable(DateTime? value) => value is null || value.Value.Year is >= 2000 and <= 2100;
}
