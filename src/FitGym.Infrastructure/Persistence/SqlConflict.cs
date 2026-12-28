using Microsoft.Data.SqlClient;

namespace FitGym.Infrastructure.Persistence;

/// <summary>Two requests touched the same rows at the same moment and SQL Server refused one of them (deadlock victim or duplicate key).</summary>
public static class SqlConflict
{
    public const string Message = "Có thao tác khác vừa diễn ra cùng lúc. Vui lòng tải lại rồi thử lại.";

    // EF Core may wrap a deadlock in one or two other exceptions.
    public static bool Is(Exception? error)
    {
        for (; error is not null; error = error.InnerException)
            if (error is SqlException { Number: 1205 or 2601 or 2627 }) return true;
        return false;
    }
}
