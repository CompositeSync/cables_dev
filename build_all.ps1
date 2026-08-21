$ErrorActionPreference = "Stop"

$baseDir = $PSScriptRoot

$env:cables_electron = "true"
if ($args -contains "--community")
{
    $env:cables_electron = "false"
}

$cleanInstall =  $false
if ($args -contains "--clean")
{
    $cleanInstall =  $true
}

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
    Write-Host "engine-strict=true means every npm command will fail." -ForegroundColor Red
    Write-Host "with nvm-windows:  nvm install $wanted ; nvm use $wanted" -ForegroundColor Yellow
    exit 1
}

Write-Host "USING NODEJS VERSION $actual" -ForegroundColor Green

function Install-Repo
{
    param(
        [string] $name,
        [string] $dir
    )

    $path = Join-Path $baseDir $dir
    if (-not (Test-Path (Join-Path $path "package.json")))
    {
        return
    }

    Write-Host ""
    Write-Host "INSTALLING $name..." -ForegroundColor Green

    Push-Location $path
    try
    {
        if($cleanInstall)
        {
            npm clean-install
        }
        else
        {
            npm install --no-save
        }

        if ($LASTEXITCODE -ne 0)
        {
            throw "$name install failed"
        }
    }
    finally
    {
        Pop-Location
    }
}

function Build-Repo
{
    param(
        [string] $name,
        [string] $dir
    )

    $path = Join-Path $baseDir $dir
    if (-not (Test-Path (Join-Path $path "package.json")))
    {
        return
    }

    Write-Host ""
    Write-Host "BUILDING $name..." -ForegroundColor Green

    Push-Location $path
    try
    {
        npm run build
        if ($LASTEXITCODE -ne 0)
        {
            throw "$name build failed with exit code $LASTEXITCODE"
        }
    }
    finally
    {
        Pop-Location
    }
}

Install-Repo "DEV"        "."
Install-Repo "SHARED"     "cables_shared"
Install-Repo "SHARED\API" "cables_shared\api"
Install-Repo "CORE"       "cables"
Install-Repo "UI"         "cables_ui"
Install-Repo "ELECTRON"   "cables_electron"
Install-Repo "API"        "cables_api"

Build-Repo "SHARED"   "cables_shared"
Build-Repo "CORE"     "cables"
Build-Repo "UI"       "cables_ui"
Build-Repo "ELECTRON" "cables_electron"
Build-Repo "API"      "cables_api"

Write-Host ""
Write-Host "DONE" -ForegroundColor Green
