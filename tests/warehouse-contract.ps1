$ErrorActionPreference = 'Stop'

function Assert-Contains([string]$Path, [string]$Pattern, [string]$Message) {
    if (-not (Test-Path $Path)) { throw "Missing file: $Path" }
    if ((Get-Content -Raw $Path) -notmatch $Pattern) { throw $Message }
}

$contract = 'src/FitGym.Application/Features/Warehouse/IWarehouseService.cs'
$service = 'src/FitGym.Infrastructure/Features/Warehouse/WarehouseService.cs'
$goodsController = 'src/FitGym.Web/Features/Warehouse/GoodsController.cs'
$documentsController = 'src/FitGym.Web/Features/Warehouse/WarehouseDocumentsController.cs'
$salesController = 'src/FitGym.Web/Features/Sales/SalesController.cs'

Assert-Contains $contract 'GoodsCreateRequest' 'Goods create contract is missing.'
Assert-Contains $contract 'StockMoveRequest' 'Receipt/issue contract is missing.'
Assert-Contains $contract 'CreateSaleAsync' 'Counter sale contract is missing.'
Assert-Contains $contract 'WarehouseStockItem' 'Derived stock contract is missing.'
Assert-Contains $service 'IsolationLevel\.Serializable' 'Stock writes must use a serializable transaction.'
Assert-Contains $service 'sp_getapplock' 'Stock writes must be serialized so concurrent sales cannot oversell.'
Assert-Contains $service 'DocumentStatuses\.Confirmed' 'Only confirmed documents may affect stock.'
Assert-Contains $service 'DocumentTypes\.Inbound' 'Inbound stock calculation is missing.'
Assert-Contains $service 'MaPhieuKho' 'Sales must record their payment against the document.'
Assert-Contains $service 'available\s*<\s*quantity' 'Sales and issues must reject insufficient stock.'
Assert-Contains $service 'MaYeuCau\s*==\s*requestCode' 'A resubmitted sale must be idempotent.'
Assert-Contains $service 'AnyAsync.*MaHangHoa' 'Used goods must be deactivated instead of hard-deleted.'
if ((Get-Content -Raw $service) -match 'NhaCungCap|TonToiThieu|ChiNhanh|BaoHanh') { throw 'Warehouse service contains unsupported fields.' }
Assert-Contains $goodsController 'Authorize\(Roles\s*=\s*FitGymRoles\.QuanLy\)' 'Goods catalog must be manager-only.'
Assert-Contains $documentsController 'Authorize\(Roles\s*=\s*FitGymRoles\.QuanLy\)' 'Receipts and issues must be manager-only.'
Assert-Contains $documentsController 'ValidateAntiForgeryToken' 'Warehouse mutations must validate anti-forgery.'
Assert-Contains $documentsController 'CurrentEmployeeService' 'Document writes must resolve the current employee.'
Assert-Contains $salesController 'ValidateAntiForgeryToken' 'Sales mutations must validate anti-forgery.'
Assert-Contains $salesController 'CurrentEmployeeService' 'Sales must record the selling employee.'

foreach ($view in @(
    'Views/Goods/Index.cshtml', 'Views/Goods/Create.cshtml', 'Views/Goods/Edit.cshtml',
    'Views/WarehouseDocuments/Index.cshtml', 'Views/WarehouseDocuments/Create.cshtml', 'Views/WarehouseDocuments/Details.cshtml',
    'Views/Sales/Index.cshtml', 'Views/Sales/Details.cshtml')) {
    if (-not (Test-Path "src/FitGym.Web/$view")) { throw "Missing view: $view" }
}

'warehouse contract: PASS'
