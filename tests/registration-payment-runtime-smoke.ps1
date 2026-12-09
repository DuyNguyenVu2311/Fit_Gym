param(
    [Parameter(Mandatory)][string]$BootstrapUser,
    [Parameter(Mandatory)][string]$BootstrapPassword,
    [Parameter(Mandatory)][string]$OperatorUser,
    [Parameter(Mandatory)][string]$OperatorPassword,
    [string]$OperatorRole = 'QuanLy',
    [string]$BaseUrl = 'https://localhost:7295'
)

$ErrorActionPreference = 'Stop'
$bootstrapCookie = Join-Path $env:TEMP 'fitgym-registration-bootstrap.txt'
$operatorCookie = Join-Path $env:TEMP 'fitgym-registration-operator.txt'
$headers = Join-Path $env:TEMP 'fitgym-registration-headers.txt'
$body = Join-Path $env:TEMP 'fitgym-registration-body.html'

function Get-Token([string]$Html) {
    $match = [regex]::Match($Html, 'name="__RequestVerificationToken" type="hidden" value="([^"]+)"')
    if (-not $match.Success) { throw 'Anti-forgery token not found.' }
    return $match.Groups[1].Value
}

function Login([string]$UserName, [string]$Password, [string]$Cookie, [string]$Role) {
    $html = curl.exe -k -s -c $Cookie "$BaseUrl/Account/Login"
    $token = Get-Token $html
    $status = curl.exe -k -s -o NUL -w '%{http_code}' -b $Cookie -c $Cookie `
        -X POST "$BaseUrl/Account/Login" `
        --data-urlencode "__RequestVerificationToken=$token" `
        --data-urlencode "UserNameOrEmail=$UserName" `
        --data-urlencode "Role=$Role" `
        --data-urlencode "Password=$Password"
    if ($status -ne '302') { throw "Login for $UserName returned HTTP $status." }
}

function Read-RedirectId {
    $headerText = Get-Content -Raw $headers
    $location = ([regex]::Match($headerText, '(?im)^Location:\s*(.+?)\r?$')).Groups[1].Value.Trim()
    $id = ([regex]::Match($location, '(\d+)$')).Groups[1].Value
    if (-not $id) { throw "Redirect id not found in $location." }
    return $id
}

try {
    Login $BootstrapUser $BootstrapPassword $bootstrapCookie 'QuanLy'
    $accountForm = curl.exe -k -s -b $bootstrapCookie "$BaseUrl/Accounts/Create"
    $token = Get-Token $accountForm
    $accountStatus = curl.exe -k -s -o $body -D $headers -w '%{http_code}' -b $bootstrapCookie `
        -X POST "$BaseUrl/Accounts/Create" `
        --data-urlencode "__RequestVerificationToken=$token" `
        --data-urlencode "UserName=$OperatorUser" `
        --data-urlencode "Email=$OperatorUser@example.test" `
        --data-urlencode "Password=$OperatorPassword" `
        --data-urlencode 'HoTen=__FITGYM_TEST_OPERATOR__' `
        --data-urlencode 'ChucVu=Quan ly kiem thu' `
        --data-urlencode "NgayVaoLam=$([DateTime]::Today.ToString('yyyy-MM-dd'))" `
        --data-urlencode 'Role=QuanLy'
    if ($accountStatus -ne '302') { throw "Operator creation returned HTTP $accountStatus." }

    Login $OperatorUser $OperatorPassword $operatorCookie $OperatorRole
    # A new account starts with the manager-chosen password and must replace it before any other page opens.
    $changeForm = curl.exe -k -s -b $operatorCookie "$BaseUrl/Account/ChangePassword"
    $token = Get-Token $changeForm
    $operatorNewPassword = "$OperatorPassword-N1"
    $changeStatus = curl.exe -k -s -o NUL -w '%{http_code}' -b $operatorCookie -c $operatorCookie `
        -X POST "$BaseUrl/Account/ChangePassword" `
        --data-urlencode "__RequestVerificationToken=$token" `
        --data-urlencode "CurrentPassword=$OperatorPassword" `
        --data-urlencode "NewPassword=$operatorNewPassword" `
        --data-urlencode "ConfirmPassword=$operatorNewPassword"
    if ($changeStatus -ne '302') { throw "Operator first password change returned HTTP $changeStatus." }

    $run = (Get-Date).ToString('HHmmss') # unique per run so the smoke can be repeated on one database
    $packageForm = curl.exe -k -s -b $operatorCookie "$BaseUrl/Packages/Create"
    $token = Get-Token $packageForm
    $packageStatus = curl.exe -k -s -o $body -D $headers -w '%{http_code}' -b $operatorCookie `
        -X POST "$BaseUrl/Packages/Create" `
        --data-urlencode "__RequestVerificationToken=$token" `
        --data-urlencode "TenGoi=__FITGYM_REGISTRATION_PACKAGE_$run" `
        --data-urlencode 'ThoiHanThang=3' `
        --data-urlencode 'GiaTien=250000'
    if ($packageStatus -ne '302') { throw "Package creation returned HTTP $packageStatus." }
    $packageId = Read-RedirectId

    $registrationForm = curl.exe -k -s -b $operatorCookie "$BaseUrl/Registrations/Create"
    $token = Get-Token $registrationForm
    $registrationQuote = (curl.exe -k -s -b $operatorCookie "$BaseUrl/Registrations/Quote?memberId=-1&packageId=$packageId&startDate=$([DateTime]::Today.ToString('yyyy-MM-dd'))") | ConvertFrom-Json
    $registrationStatus = curl.exe -k -s -o $body -D $headers -w '%{http_code}' -b $operatorCookie `
        -X POST "$BaseUrl/Registrations/Create" `
        --data-urlencode "__RequestVerificationToken=$token" `
        --data-urlencode 'MaHoiVien=-1' `
        --data-urlencode 'HoTenMoi=__FITGYM_REGISTRATION_MEMBER__' `
        --data-urlencode "SoDienThoaiMoi=0901$run" `
        --data-urlencode "MaGoiTap=$packageId" `
        --data-urlencode "QuoteToken=$($registrationQuote.quoteToken)" `
        --data-urlencode "NgayBatDau=$([DateTime]::Today.ToString('yyyy-MM-dd'))" `
        --data-urlencode 'PhuongThucThanhToan=TienMat' `
        --data-urlencode 'CashReceived=true' `
        --data-urlencode 'DongYSinhTracHoc=true'
    if ($registrationStatus -ne '302') { throw "Cash registration returned HTTP $registrationStatus." }
    $registrationId = Read-RedirectId

    $renewForm = curl.exe -k -s -b $operatorCookie "$BaseUrl/Registrations/Renew/$registrationId"
    $token = Get-Token $renewForm
    $renewalQuote = (curl.exe -k -s -b $operatorCookie "$BaseUrl/Registrations/RenewalQuote?registrationId=$registrationId&packageId=$packageId") | ConvertFrom-Json
    $renewStatus = curl.exe -k -s -o $body -D $headers -w '%{http_code}' -b $operatorCookie `
        -X POST "$BaseUrl/Registrations/Renew" `
        --data-urlencode "__RequestVerificationToken=$token" `
        --data-urlencode "MaDangKyGoc=$registrationId" `
        --data-urlencode 'HoTenHoiVien=__FITGYM_REGISTRATION_MEMBER__' `
        --data-urlencode "MaGoiTap=$packageId" `
        --data-urlencode "QuoteToken=$($renewalQuote.quoteToken)" `
        --data-urlencode 'PhuongThucThanhToan=QR'
    if ($renewStatus -ne '302') { throw "QR renewal returned HTTP $renewStatus." }

    'registration/payment runtime smoke: PASS'
}
finally {
    foreach ($path in @($bootstrapCookie, $operatorCookie, $headers, $body)) {
        if (Test-Path $path) { Remove-Item -LiteralPath $path -Force }
    }
}
