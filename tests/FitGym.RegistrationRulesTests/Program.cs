using FitGym.Application.Features.Registrations;
using FitGym.Application.Security;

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
var quarter = RegistrationTerms.Calculate(new DateTime(2026, 12, 1), 3, 1m);
Ensure(quarter.EndDate == new DateTime(2027, 2, 28), "A three-month package ends the day before the same date three months later.");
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

// Staff PIN format, HMAC-SHA256 hashing, Vietnam shift resolution, and lockout rules.
Ensure(StaffPinRules.IsValidPin("482913") && StaffPinRules.IsValidPin("000000") && StaffPinRules.IsValidPin("999999"),
    "6-digit numeric PINs must be accepted.");
Ensure(!StaffPinRules.IsValidPin("") && !StaffPinRules.IsValidPin("12345") && !StaffPinRules.IsValidPin("1234567")
    && !StaffPinRules.IsValidPin("12345a") && !StaffPinRules.IsValidPin(" 12345"),
    "Non-6-digit or non-numeric PINs must be rejected.");

var hash1 = StaffPinRules.HashPin("482913", "pepper-a");
var hash2 = StaffPinRules.HashPin("482913", "pepper-a");
var hashOtherPin = StaffPinRules.HashPin("482914", "pepper-a");
var hashOtherPepper = StaffPinRules.HashPin("482913", "pepper-b");
Ensure(hash1.Length == 64 && hash1 == hash2 && hash1 != hashOtherPin && hash1 != hashOtherPepper,
    "HMAC-SHA256 PIN hash must be deterministic 64-char hex and depend on both PIN and pepper.");
Reject(() => StaffPinRules.HashPin("482913", ""), "Missing pepper");
Reject(() => StaffPinRules.HashPin("12345", "pepper-a"), "Invalid PIN");

Ensure(StaffPinRules.ResolveShift(new DateTime(2026, 12, 19, 23, 0, 0, DateTimeKind.Utc)) == StaffPinRules.ShiftMorning, "06:00 VN must be Sang.");
Ensure(StaffPinRules.ResolveShift(new DateTime(2026, 12, 20, 6, 59, 0, DateTimeKind.Utc)) == StaffPinRules.ShiftMorning, "13:59 VN must be Sang.");
Ensure(StaffPinRules.ResolveShift(new DateTime(2026, 12, 20, 7, 0, 0, DateTimeKind.Utc)) == StaffPinRules.ShiftAfternoon, "14:00 VN must be Chieu.");
Ensure(StaffPinRules.ResolveShift(new DateTime(2026, 12, 20, 14, 59, 0, DateTimeKind.Utc)) == StaffPinRules.ShiftAfternoon, "21:59 VN must be Chieu.");
Ensure(StaffPinRules.ResolveShift(new DateTime(2026, 12, 20, 15, 0, 0, DateTimeKind.Utc)) is null, "22:00 VN must be outside shift.");
Ensure(StaffPinRules.ResolveShift(new DateTime(2026, 12, 19, 22, 59, 0, DateTimeKind.Utc)) is null, "05:59 VN must be outside shift.");

var t0 = new DateTime(2026, 12, 20, 10, 0, 0, DateTimeKind.Utc);
var fourFails = new[]
{
    new StaffLoginAttempt(t0, StaffPinRules.ResultWrongPin),
    new StaffLoginAttempt(t0.AddMinutes(1), StaffPinRules.ResultWrongPin),
    new StaffLoginAttempt(t0.AddMinutes(2), StaffPinRules.ResultWrongPin),
    new StaffLoginAttempt(t0.AddMinutes(3), StaffPinRules.ResultWrongPin)
};
var state4 = StaffPinRules.EvaluateLockout(fourFails, t0.AddMinutes(3.5));
Ensure(!state4.IsLocked && state4.RemainingAttempts == 1, "4 failures in 5m must leave 1 attempt.");

var fiveFails = fourFails.Append(new StaffLoginAttempt(t0.AddMinutes(4), StaffPinRules.ResultWrongPin)).ToArray();
var state5 = StaffPinRules.EvaluateLockout(fiveFails, t0.AddMinutes(4.5));
Ensure(state5.IsLocked && state5.LockedUntilUtc == t0.AddMinutes(9) && state5.RemainingAttempts == 0,
    "5th failure in 5m must lock for 5 minutes from 5th failure.");

var stillLocked = StaffPinRules.EvaluateLockout(fiveFails, t0.AddMinutes(6));
Ensure(stillLocked.IsLocked && stillLocked.LockedUntilUtc == t0.AddMinutes(9),
    "Lock must remain active until 5th failure + 5m even after 1st failure ages out.");

var duringLock = fiveFails.Append(new StaffLoginAttempt(t0.AddMinutes(6), StaffPinRules.ResultLocked)).ToArray();
var notExtended = StaffPinRules.EvaluateLockout(duringLock, t0.AddMinutes(7));
Ensure(notExtended.IsLocked && notExtended.LockedUntilUtc == t0.AddMinutes(9),
    "BiKhoa attempts during lock must not extend the lock.");

var afterLock = StaffPinRules.EvaluateLockout(duringLock, t0.AddMinutes(9));
Ensure(!afterLock.IsLocked && afterLock.RemainingAttempts == 5,
    "Lock must expire exactly 5 minutes after 5th failure.");

var oldFail = new[]
{
    new StaffLoginAttempt(t0.AddMinutes(-6), StaffPinRules.ResultWrongPin),
    new StaffLoginAttempt(t0, StaffPinRules.ResultWrongPin),
    new StaffLoginAttempt(t0.AddMinutes(1), StaffPinRules.ResultWrongPin),
    new StaffLoginAttempt(t0.AddMinutes(2), StaffPinRules.ResultWrongPin),
    new StaffLoginAttempt(t0.AddMinutes(3), StaffPinRules.ResultWrongPin)
};
var windowState = StaffPinRules.EvaluateLockout(oldFail, t0.AddMinutes(3.5));
Ensure(!windowState.IsLocked && windowState.RemainingAttempts == 1,
    "Failures outside the 5-minute window must not count toward lockout.");

var resetBySuccess = fourFails.Append(new StaffLoginAttempt(t0.AddMinutes(3.5), StaffPinRules.ResultSuccess)).ToArray();
var resetState = StaffPinRules.EvaluateLockout(resetBySuccess, t0.AddMinutes(4));
Ensure(!resetState.IsLocked && resetState.RemainingAttempts == 5,
    "A successful login must clear previous failed attempts.");
Console.WriteLine("staff pin rules behavioral tests: PASS");

static void Ensure(bool value, string message) { if (!value) throw new InvalidOperationException(message); }
static void Reject(Action action, string scenario)
{
    try { action(); }
    catch (ArgumentException) { return; }
    throw new InvalidOperationException(scenario + " must be rejected.");
}
