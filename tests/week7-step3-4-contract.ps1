$ErrorActionPreference = 'Stop'
$projects = @(
    'FitGym.ReportsFunctionalTests',
    'FitGym.TrainingFunctionalTests',
    'FitGym.ApiFunctionalTests',
    'FitGym.WebWorkflowTests'
)
foreach ($name in $projects) {
    $project = Join-Path $PSScriptRoot "$name/$name.csproj"
    dotnet run --project $project
    if ($LASTEXITCODE -ne 0) { throw "$name failed (exit $LASTEXITCODE)." }
}
'Week 7 steps 3 and 4 contract: PASS'
