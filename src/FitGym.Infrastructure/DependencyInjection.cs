using FitGym.Application.Features.CheckIns;
using FitGym.Application.Features.Equipment;
using FitGym.Application.Features.Members;
using FitGym.Application.Features.Packages;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Features.Reports;
using FitGym.Application.Features.Training;
using FitGym.Application.Features.Warehouse;
using FitGym.Application.Features.Organization;
using FitGym.Application.Features.Nutrition;
using FitGym.Infrastructure.Features.Organization;
using FitGym.Infrastructure.Features.CheckIns;
using FitGym.Infrastructure.Features.Equipment;
using FitGym.Infrastructure.Features.Members;
using FitGym.Infrastructure.Features.Packages;
using FitGym.Infrastructure.Features.Registrations;
using FitGym.Infrastructure.Features.Reports;
using FitGym.Infrastructure.Features.Training;
using FitGym.Infrastructure.Features.Nutrition;
using FitGym.Infrastructure.Features.Warehouse;
using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace FitGym.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddFitGymInfrastructure(
        this IServiceCollection services, string connectionString)
    {
        services.AddDbContext<FitGymDbContext>(options => options.UseSqlServer(connectionString));
        services.AddIdentityCore<AppUser>(options =>
            {
                options.User.RequireUniqueEmail = false;
                options.Lockout.MaxFailedAccessAttempts = 5;
                options.Lockout.DefaultLockoutTimeSpan = TimeSpan.FromMinutes(15);
                options.Password.RequiredLength = 8;
                options.Password.RequireDigit = true;
                options.Password.RequireLowercase = true;
                options.Password.RequireUppercase = true;
                options.Password.RequireNonAlphanumeric = true;
            })
            .AddRoles<IdentityRole<int>>()
            .AddSignInManager()
            .AddErrorDescriber<FitGym.Infrastructure.Identity.VietnameseIdentityErrorDescriber>()
            .AddDefaultTokenProviders()
            .AddEntityFrameworkStores<FitGymDbContext>();
        services.AddScoped<IMemberService, MemberService>();
        services.AddScoped<IPackageService, PackageService>();
        services.AddScoped<IRegistrationService, RegistrationService>();
        services.AddScoped<ICheckInService, CheckInService>();
        Microsoft.Extensions.DependencyInjection.Extensions.ServiceCollectionDescriptorExtensions.TryAddSingleton(services, TimeProvider.System);
        services.AddSingleton<ICheckInCodeService, CheckInCodeService>();
        services.AddScoped<IWarehouseService, WarehouseService>();
        services.AddScoped<FitGym.Application.Features.Promotions.IPromotionService, Features.Promotions.PromotionService>();
        services.AddScoped<FitGym.Application.Features.Freezes.IFreezeService, Features.Freezes.FreezeService>();
        services.AddScoped<IEquipmentService, EquipmentService>();
        services.AddScoped<ITrainingFoundationService, TrainingFoundationService>();
        services.AddScoped<IPlanSuggestionService, PlanSuggestionService>();
        services.AddScoped<IWorkoutLogService, WorkoutLogService>();
        services.AddScoped<IProgressService, ProgressService>();
        services.AddScoped<INutritionService, NutritionService>();
        services.AddScoped<IOnboardingService, OnboardingService>();
        // Default settings; the API registers its configured FaceSettings afterwards (last registration wins).
        services.AddSingleton(new FaceSettings());
        services.AddSingleton<IFaceEmbedder>(sp => new OpenCvFaceEmbedder(sp.GetRequiredService<FaceSettings>()));
        services.AddScoped<IFaceService, FaceService>();
        services.AddScoped<IReportService, ReportService>();
        services.AddScoped<IOrganizationService, OrganizationService>();
        services.AddScoped<FitGym.Application.Features.Payments.IMembershipPaymentConfirmation, FitGym.Infrastructure.Features.Payments.MembershipPaymentConfirmation>();
        return services;
    }
}
