param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('baseline', 'delta')]
    [string]$Phase
)

$demoRoot = $PSScriptRoot
$sourceDirectory = Join-Path $demoRoot "landing\$Phase"
$activeDirectory = Join-Path $demoRoot 'active'

if (-not (Test-Path -LiteralPath $sourceDirectory)) {
    throw "Khong tim thay du lieu demo: $sourceDirectory"
}

New-Item -ItemType Directory -Force -Path $activeDirectory | Out-Null
foreach ($fileName in @('building_metadata.csv', 'train.csv', 'weather_train.csv')) {
    Copy-Item -LiteralPath (Join-Path $sourceDirectory $fileName) `
        -Destination (Join-Path $activeDirectory $fileName) -Force
}

Write-Host "Da kich hoat du lieu demo: $Phase"
