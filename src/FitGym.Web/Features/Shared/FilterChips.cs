namespace FitGym.Web.Features.Shared;

/// <summary>A row of filter chips for one query parameter; "" is the "all" option. Other query values are kept.</summary>
public sealed record FilterChips(string Param, string? Current, string Label, IReadOnlyList<(string Value, string Text)> Options);
