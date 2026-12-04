param(
    [Parameter(Mandatory)][string]$ManagerUser,
    [Parameter(Mandatory)][string]$ManagerPassword,
    [string]$BaseUrl = 'https://localhost:7295'
)

$ErrorActionPreference = 'Stop'
$cookie = Join-Path $env:TEMP 'fitgym-member-package-cookies.txt'
$headers = Join-Path $env:TEMP 'fitgym-member-package-headers.txt'
$body = Join-Path $env:TEMP 'fitgym-member-package-body.html'

function Get-Token([string]$Html) {
    $match = [regex]::Match($Html, 'name="__RequestVerificationToken" type="hidden" value="([^"]+)"')
    if (-not $match.Success) { throw 'Anti-forgery token not found.' }
    return $match.Groups[1].Value
}

try {
    $login = curl.exe -k -s -c $cookie "$BaseUrl/Account/Login"
    $token = Get-Token $login
    $loginStatus = curl.exe -k -s -o NUL -w '%{http_code}' -b $cookie -c $cookie `
        -X POST "$BaseUrl/Account/Login" `
        --data-urlencode "__RequestVerificationToken=$token" `
        --data-urlencode "UserNameOrEmail=$ManagerUser" `
        --data-urlencode 'Role=QuanLy' `
        --data-urlencode "Password=$ManagerPassword"
    if ($loginStatus -ne '302') { throw "Manager login returned HTTP $loginStatus." }

    foreach ($path in @('/Members', '/Packages')) {
        $status = curl.exe -k -s -o NUL -w '%{http_code}' -b $cookie "$BaseUrl$path"
        if ($status -ne '200') { throw "$path returned HTTP $status." }
    }

    $run = (Get-Date).ToString('HHmmss')  # unique names and phone so the smoke can run again on the same database
    $packageForm = curl.exe -k -s -b $cookie "$BaseUrl/Packages/Create"
    $token = Get-Token $packageForm
    $packageStatus = curl.exe -k -s -o $body -D $headers -w '%{http_code}' -b $cookie `
        -X POST "$BaseUrl/Packages/Create" `
        --data-urlencode "__RequestVerificationToken=$token" `
        --data-urlencode "TenGoi=__FITGYM_TEST_PACKAGE_$run" `
        --data-urlencode 'ThoiHanThang=1' `
        --data-urlencode 'GiaTien=1000'
    if ($packageStatus -ne '302') { throw "Package creation returned HTTP $packageStatus." }
    $location = ([regex]::Match((Get-Content -Raw $headers), '(?im)^Location:\s*(.+?)\r?$')).Groups[1].Value.Trim()
    $packageId = ([regex]::Match($location, '(\d+)$')).Groups[1].Value
    if (-not $packageId) { throw 'Created package id was not returned.' }

    # Members are created only by the one-page registration (new customer = MaHoiVien -1).
    function New-CustomerRegistration([string]$Name) {
        $form = curl.exe -k -s -b $cookie "$BaseUrl/Registrations/Create"
        $formToken = Get-Token $form
        $today = [DateTime]::Today.ToString('yyyy-MM-dd')
        $quote = (curl.exe -k -s -b $cookie "$BaseUrl/Registrations/Quote?memberId=-1&packageId=$packageId&startDate=$today") | ConvertFrom-Json
        return curl.exe -k -s -o $body -w '%{http_code}' -b $cookie `
            -X POST "$BaseUrl/Registrations/Create" `
            --data-urlencode "__RequestVerificationToken=$formToken" `
            --data-urlencode 'MaHoiVien=-1' `
            --data-urlencode "HoTenMoi=$Name" `
            --data-urlencode "SoDienThoaiMoi=0900$run" `
            --data-urlencode "MaGoiTap=$packageId" `
            --data-urlencode "QuoteToken=$($quote.quoteToken)" `
            --data-urlencode "NgayBatDau=$today" `
            --data-urlencode 'PhuongThucThanhToan=TienMat' `
            --data-urlencode 'CashReceived=true'
    }

    $memberStatus = New-CustomerRegistration '__FITGYM_TEST_MEMBER__'
    if ($memberStatus -ne '302') { throw "New customer registration returned HTTP $memberStatus." }
    $memberList = curl.exe -k -s -b $cookie "$BaseUrl/Members?search=0900$run"
    $memberId = ([regex]::Match($memberList, '/Members/Details/(\d+)')).Groups[1].Value
    if (-not $memberId) { throw 'Created member was not found by phone.' }

    $duplicateStatus = New-CustomerRegistration '__FITGYM_DUPLICATE_MEMBER__'
    if ($duplicateStatus -ne '200') { throw "Duplicate phone validation returned HTTP $duplicateStatus." }

    $details = curl.exe -k -s -b $cookie "$BaseUrl/Members/Details/$memberId"
    $token = Get-Token $details
    $statusChange = curl.exe -k -s -o NUL -w '%{http_code}' -b $cookie `
        -X POST "$BaseUrl/Members/SetStatus" `
        --data-urlencode "__RequestVerificationToken=$token" `
        --data-urlencode "id=$memberId" `
        --data-urlencode 'status=NgungHoatDong'
    if ($statusChange -ne '302') { throw "Member status change returned HTTP $statusChange." }

    $invalidForm = curl.exe -k -s -b $cookie "$BaseUrl/Packages/Create"
    $token = Get-Token $invalidForm
    $invalidStatus = curl.exe -k -s -o $body -w '%{http_code}' -b $cookie `
        -X POST "$BaseUrl/Packages/Create" `
        --data-urlencode "__RequestVerificationToken=$token" `
        --data-urlencode 'TenGoi=__FITGYM_INVALID_PACKAGE__' `
        --data-urlencode 'ThoiHanThang=0' `
        --data-urlencode 'GiaTien=-1'
    if ($invalidStatus -ne '200') { throw "Invalid package validation returned HTTP $invalidStatus." }

    # Status chips keep the other query values: "Tất cả" drops only status.
    $chipPage = (curl.exe -k -s -b $cookie "$BaseUrl/Packages?search=__FITGYM&status=HoatDong") -join "`n"
    if ($chipPage -notmatch 'class="filter-chip "[^>]*href="/Packages\?search=__FITGYM"') { throw 'Package status chips do not keep the search value.' }
    if ($chipPage -notmatch 'class="filter-chip active"[^>]*href="/Packages\?search=__FITGYM&amp;status=HoatDong"') { throw 'Active package status chip is not marked.' }

    'member/package runtime smoke: PASS'
}
finally {
    foreach ($path in @($cookie, $headers, $body)) {
        if (Test-Path $path) { Remove-Item -LiteralPath $path -Force }
    }
}
