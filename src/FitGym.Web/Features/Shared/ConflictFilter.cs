using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.AspNetCore.Mvc.ViewFeatures;

namespace FitGym.Web.Features.Shared;

/// <summary>Two staff members pressed a button at the same moment: the one SQL Server refused goes back to the form with a message.</summary>
public sealed class ConflictFilter(ITempDataDictionaryFactory tempData) : IExceptionFilter
{
    public void OnException(ExceptionContext context)
    {
        var request = context.HttpContext.Request;
        if (!HttpMethods.IsPost(request.Method) || !SqlConflict.Is(context.Exception)) return;
        tempData.GetTempData(context.HttpContext)["Conflict"] = SqlConflict.Message;
        // Only this site's own page may be the way back.
        var back = Uri.TryCreate(request.Headers.Referer, UriKind.Absolute, out var page) && page.Authority == request.Host.Value ? page.PathAndQuery : "/";
        context.Result = new LocalRedirectResult(back.StartsWith("//") ? "/" : back);
        context.ExceptionHandled = true;
    }
}
