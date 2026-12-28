using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ModelBinding.Metadata;

namespace FitGym.Web.Features.Shared;

/// <summary>Vietnamese text for every validation attribute that does not set its own message, on the server and in the browser.</summary>
public sealed class VietnameseValidationMessages : IValidationMetadataProvider
{
    public static void Configure(MvcOptions options)
    {
        options.ModelMetadataDetailsProviders.Add(new VietnameseValidationMessages());
        var binding = options.ModelBindingMessageProvider;
        binding.SetValueMustNotBeNullAccessor(_ => "Vui lòng nhập giá trị.");
        binding.SetMissingBindRequiredValueAccessor(name => $"Vui lòng nhập {name}.");
        binding.SetMissingKeyOrValueAccessor(() => "Vui lòng nhập giá trị.");
        binding.SetMissingRequestBodyRequiredValueAccessor(() => "Yêu cầu không có nội dung.");
        binding.SetValueMustBeANumberAccessor(name => $"{name} phải là số.");
        binding.SetNonPropertyValueMustBeANumberAccessor(() => "Giá trị phải là số.");
        binding.SetValueIsInvalidAccessor(value => $"Giá trị \"{value}\" không hợp lệ.");
        binding.SetAttemptedValueIsInvalidAccessor((value, name) => $"{name}: giá trị \"{value}\" không hợp lệ.");
        binding.SetNonPropertyAttemptedValueIsInvalidAccessor(value => $"Giá trị \"{value}\" không hợp lệ.");
        binding.SetUnknownValueIsInvalidAccessor(name => $"{name} không hợp lệ.");
        binding.SetNonPropertyUnknownValueIsInvalidAccessor(() => "Giá trị không hợp lệ.");
    }

    public void CreateValidationMetadata(ValidationMetadataProviderContext context)
    {
        // MVC adds its own English "required" to every int, decimal and date input; declaring it here lets the text below apply.
        var validators = context.ValidationMetadata.ValidatorMetadata;
        if (context.Key.MetadataKind == ModelMetadataKind.Property && context.Key.ModelType.IsValueType
            && Nullable.GetUnderlyingType(context.Key.ModelType) is null && !validators.OfType<RequiredAttribute>().Any())
            validators.Add(new RequiredAttribute());
        foreach (var attribute in context.ValidationMetadata.ValidatorMetadata.OfType<ValidationAttribute>())
        {
            if (attribute.ErrorMessage is not null || attribute.ErrorMessageResourceName is not null) continue;
            attribute.ErrorMessage = attribute switch
            {
                RequiredAttribute => "Vui lòng nhập {0}.",
                StringLengthAttribute { MinimumLength: > 0 } => "{0} phải từ {2} đến {1} ký tự.",
                StringLengthAttribute => "{0} tối đa {1} ký tự.",
                RangeAttribute => "{0} phải từ {1} đến {2}.",
                EmailAddressAttribute or PhoneAttribute or UrlAttribute => "{0} không đúng định dạng.",
                CompareAttribute => "{0} không khớp.",
                _ => null
            };
        }
    }
}
