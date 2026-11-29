namespace FitGym.Web.Models;

/// <summary>How far a membership period has run, for the shared plan bar.</summary>
public sealed record PlanBarModel(DateTime Start, DateTime End, bool Paid, bool Large = false)
{
    public static DateTime VietnamToday => DateTimeOffset.UtcNow.ToOffset(TimeSpan.FromHours(7)).Date;

    public int TotalDays => Math.Max(1, (End.Date - Start.Date).Days + 1);
    public int DaysLeft => Math.Max(0, (End.Date - VietnamToday).Days + 1);
    public bool NotStarted => VietnamToday < Start.Date;
    public bool Over => VietnamToday > End.Date;
    public bool Ending => !Over && !NotStarted && DaysLeft <= 7;

    public double UsedPercent => NotStarted ? 0 : Over ? 100
        : Math.Clamp(((VietnamToday - Start.Date).Days + 1) * 100.0 / TotalDays, 0, 100);
}
