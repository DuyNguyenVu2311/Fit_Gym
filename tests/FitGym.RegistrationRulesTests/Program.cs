using FitGym.Application.Features.Registrations;

var monthEnd = RegistrationTerms.Calculate(new DateTime(2027, 1, 31, 14, 30, 0), 1, 650000m);
Ensure(monthEnd.StartDate == new DateTime(2027, 1, 31), "Start date must discard time.");
// The end date itself is usable, so a period ends the day before the same date next month (decided 29/11/2026).
// When next month has no such day (31 Jan -> February), the period runs to the end of that month instead of losing days.
Ensure(monthEnd.EndDate == new DateTime(2027, 2, 28), "January 31 plus one month ends on the last day of February, not earlier.");
Ensure(RegistrationTerms.Calculate(new DateTime(2027, 1, 29), 1, 1m).EndDate == new DateTime(2027, 2, 28)
    && RegistrationTerms.Calculate(new DateTime(2027, 1, 28), 1, 1m).EndDate == new DateTime(2027, 2, 27), "Only starts with no matching day next month are clamped to month end.");
Ensure(RegistrationTerms.Calculate(new DateTime(2027, 3, 31), 1, 1m).EndDate == new DateTime(2027, 4, 30), "31 March plus one month keeps 30 April.");
var plain = RegistrationTerms.Calculate(new DateTime(2026, 12, 1), 1, 1m);
Ensure(plain.EndDate == new DateTime(2026, 12, 31), "A one-month package bought on 1 December is usable through 31 December, not 1 January.");
var year = RegistrationTerms.Calculate(new DateTime(2026, 12, 1), 12, 1m);
Ensure(year.EndDate == new DateTime(2027, 11, 30), "A one-year package ends the day before the same date next year.");
var dayPass = RegistrationTerms.CalculateDays(new DateTime(2026, 12, 1, 18, 0, 0), 1, 30000m);
Ensure(dayPass.StartDate == new DateTime(2026, 12, 1) && dayPass.EndDate == new DateTime(2026, 12, 1) && dayPass.Total == 30000m, "A day pass is usable on the day it is sold only.");
Ensure(RegistrationValidity.Evaluate(RegistrationStatuses.Active, dayPass.StartDate, dayPass.EndDate, true, new DateTime(2026, 12, 2)) == RegistrationValidity.Expired, "A day pass has expired the next day.");
Reject(() => RegistrationTerms.CalculateDays(DateTime.Today, 0, 1), "Zero-day pass");
Ensure(monthEnd.Total == 650000m, "Quote must preserve database price without invented fees or discounts.");
var leap = RegistrationTerms.Calculate(new DateTime(2028, 1, 31), 1, 0m);
Ensure(leap.EndDate == new DateTime(2028, 2, 29), "Leap year: 31 January plus one month ends on 29 February.");
Ensure(leap.Total == 0m, "Zero-price package is permitted by the current model.");
Reject(() => RegistrationTerms.Calculate(DateTime.Today, 0, 1), "Zero duration");
Reject(() => RegistrationTerms.Calculate(DateTime.Today, 121, 1), "Duration beyond configured package limit");
Reject(() => RegistrationTerms.Calculate(DateTime.Today, 1, -1), "Negative amount");
Reject(() => RegistrationTerms.Calculate(default, 1, 1), "Missing date");
Reject(() => RegistrationTerms.Calculate(DateTime.MaxValue, 1, 1), "Overflowing end date");
Ensure(RegistrationValidity.Evaluate(RegistrationStatuses.Active, DateTime.Today.AddDays(-1), DateTime.Today.AddDays(1), false, DateTime.Today) == RegistrationValidity.PaymentUnconfirmed,
    "An active database status without a successful payment must not be shown as usable.");
Ensure(RegistrationValidity.Evaluate(RegistrationStatuses.Active, DateTime.Today.AddDays(1), DateTime.Today.AddDays(2), true, DateTime.Today) == RegistrationValidity.NotStarted,
    "A paid future registration must not be shown as currently usable.");
Ensure(RegistrationValidity.Evaluate(RegistrationStatuses.Active, DateTime.Today.AddDays(-2), DateTime.Today.AddDays(-1), true, DateTime.Today) == RegistrationValidity.Expired,
    "An expired paid registration must be shown as expired.");
Ensure(RegistrationValidity.Evaluate(RegistrationStatuses.Active, DateTime.Today.AddDays(-1), DateTime.Today, true, DateTime.Today) == RegistrationValidity.Usable,
    "The displayed final day must still be usable.");
Console.WriteLine("registration terms behavioral tests: PASS");

static void Ensure(bool value, string message) { if (!value) throw new InvalidOperationException(message); }
static void Reject(Action action, string scenario)
{
    try { action(); }
    catch (ArgumentException) { return; }
    throw new InvalidOperationException(scenario + " must be rejected.");
}
