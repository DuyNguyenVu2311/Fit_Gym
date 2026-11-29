using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;

namespace FitGym.Web.Features.Shared;

/// <summary>After a manager reset, the employee can only reach Account pages until a new password is chosen.</summary>
public sealed class PasswordChangeFilter(UserManager<AppUser> users) : IAsyncActionFilter
{
    public async Task OnActionExecutionAsync(ActionExecutingContext context, ActionExecutionDelegate next)
    {
        // shortcut: one user lookup per authenticated request; fine for a single gym's desk traffic, move to a claim if it shows up in profiling.
        if (context.HttpContext.User.Identity?.IsAuthenticated == true
            && context.RouteData.Values["controller"] as string != "Account"
            && await users.GetUserAsync(context.HttpContext.User) is { PhaiDoiMatKhau: true })
        {
            context.Result = new RedirectToActionResult("ChangePassword", "Account", null);
            return;
        }
        await next();
    }
}
