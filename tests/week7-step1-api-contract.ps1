$ErrorActionPreference = 'Stop'
$project = Join-Path $PSScriptRoot 'FitGym.ApiFunctionalTests/FitGym.ApiFunctionalTests.csproj'
dotnet run --project $project
if ($LASTEXITCODE -ne 0) { throw "Member API contract failed (exit $LASTEXITCODE)." }
'Week 7 step 1 API contract: PASS'
