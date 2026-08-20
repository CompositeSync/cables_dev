$ErrorActionPreference = "Stop"

$baseDir = $PSScriptRoot

if (-not (Get-Command node -ErrorAction SilentlyContinue))
{
    Write-Host "node not found on PATH" -ForegroundColor Red
    exit 1
}

$wanted = (Get-Content (Join-Path $baseDir ".nvmrc") -TotalCount 1).Trim()
$actual = (node --version).TrimStart("v")

if ($actual -ne $wanted)
{
    Write-Host "NODE VERSION MISMATCH: have $actual, need $wanted" -ForegroundColor Red
    exit 1
}

Write-Host "USING NODEJS VERSION $actual" -ForegroundColor Green

Push-Location (Join-Path $baseDir "cables_electron")
try
{
    Write-Host "BUILDING ELECTRON..." -ForegroundColor Green
    npm run build
    if ($LASTEXITCODE -ne 0) { throw "electron build failed with exit code $LASTEXITCODE" }
}
finally
{
    Pop-Location
}

Write-Host "STARTING WATCHERS..." -ForegroundColor Green
Start-Process -FilePath "pwsh" -ArgumentList @(
    "-NoExit",
    "-Command",
    "Set-Location '$baseDir'; npm run watch:standalone"
)

Push-Location (Join-Path $baseDir "cables_electron")
try
{
    Write-Host "STARTING STANDALONE..." -ForegroundColor Green
    npm run start
    if ($LASTEXITCODE -ne 0) { throw "electron start failed with exit code $LASTEXITCODE" }
}
finally
{
    Pop-Location
}
