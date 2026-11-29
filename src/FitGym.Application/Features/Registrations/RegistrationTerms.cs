namespace FitGym.Application.Features.Registrations;

public sealed record RegistrationTerms(DateTime StartDate, DateTime EndDate, decimal Total)
{
    /// <summary>Day-based package (walk-in day pass): usable from the start day through day N.</summary>
    public static RegistrationTerms CalculateDays(DateTime startDate, int durationDays, decimal price)
    {
        if (startDate == default) throw new ArgumentException("Vui lòng chọn ngày bắt đầu.", nameof(startDate));
        if (durationDays is < 1 or > 31) throw new ArgumentOutOfRangeException(nameof(durationDays), "Vé ngày phải từ 1 đến 31 ngày.");
        if (price < 0) throw new ArgumentOutOfRangeException(nameof(price), "Giá gói tập không thể âm.");
        return new(startDate.Date, startDate.Date.AddDays(durationDays - 1), price);
    }

    public static RegistrationTerms Calculate(DateTime startDate, int durationMonths, decimal price)
    {
        if (startDate == default) throw new ArgumentException("Vui lòng chọn ngày bắt đầu.", nameof(startDate));
        if (durationMonths is < 1 or > 120)
            throw new ArgumentOutOfRangeException(nameof(durationMonths), "Thời hạn gói tập phải từ 1 đến 120 tháng.");
        if (price < 0) throw new ArgumentOutOfRangeException(nameof(price), "Giá gói tập không thể âm.");
        try
        {
            // The end date is a usable day (RegistrationValidity), so the period ends the day before the same date
            // n months later. When that month has no such day (31 Jan -> Feb), AddMonths already clamped to month end:
            // keep it, otherwise 29/30/31 Jan would all end on 27 Feb and days are lost.
            var start = startDate.Date;
            var same = start.AddMonths(durationMonths);
            return new(start, same.Day == start.Day ? same.AddDays(-1) : same, price);
        }
        catch (ArgumentOutOfRangeException)
        {
            throw new ArgumentException("Ngày kết thúc vượt quá phạm vi hỗ trợ. Vui lòng chọn ngày bắt đầu khác.", nameof(startDate));
        }
    }
}
