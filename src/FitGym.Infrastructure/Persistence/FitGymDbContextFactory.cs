using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace FitGym.Infrastructure.Persistence;

public sealed class FitGymDbContextFactory : IDesignTimeDbContextFactory<FitGymDbContext>
{
    public FitGymDbContext CreateDbContext(string[] args)
    {
        // ConnectionStrings__FitGym is the variable the web and API read, so one setting covers all three.
        var connectionString = Environment.GetEnvironmentVariable("FITGYM_CONNECTION_STRING")
            ?? Environment.GetEnvironmentVariable("ConnectionStrings__FitGym")
            ?? "Server=.\\SQLEXPRESS;Database=FitGymDev;Trusted_Connection=True;TrustServerCertificate=True;MultipleActiveResultSets=true";
        var options = new DbContextOptionsBuilder<FitGymDbContext>()
            .UseSqlServer(connectionString)
            .Options;
        return new FitGymDbContext(options);
    }
}
