$ErrorActionPreference = "Stop"

$BaseDir = $PSScriptRoot

$CommunityBuild = $false
$env:cables_electron = "true"
if ($args -contains "--community")
{
    $CommunityBuild = $true
    $env:cables_electron = "false"
}

$Clean = $false
if ($args -contains "--clean")
{
    Write-Host "--clean deletes node_modules/ in every repository." -ForegroundColor Red
    $answer = Read-Host "type 'yes' to continue, anything else aborts"
    if ($answer -ne "yes")
    {
        Write-Host "aborted" -ForegroundColor Yellow
        exit 1
    }
    $Clean = $true
}

# ==============================================
# PREFLIGHT
# ==============================================

$repos = @("cables_shared", "cables", "cables_ui", "cables_electron")
if ($CommunityBuild)
{
    $repos += "cables_api"
}

$missing = @()
foreach ($r in $repos)
{
    if (-not (Test-Path (Join-Path $BaseDir (Join-Path $r "package.json"))))
    {
        $missing += $r
    }
}

if ($missing.Count -gt 0)
{
    Write-Host "missing repositories: $($missing -join ', ')" -ForegroundColor Red
    Write-Host "run ./setup_repos.sh first (from WSL)" -ForegroundColor Red
    exit 1
}

# ==============================================
# NODE VERSION
# ==============================================

if (-not (Get-Command node -ErrorAction SilentlyContinue))
{
    Write-Host "node not found on PATH" -ForegroundColor Red
    exit 1
}

$wanted = (Get-Content (Join-Path $BaseDir ".nvmrc") -TotalCount 1).Trim()
$actual = (node --version).TrimStart("v")

if ($actual -ne $wanted)
{
    Write-Host "NODE VERSION MISMATCH: have $actual, need $wanted" -ForegroundColor Red
    Write-Host "engine-strict=true means every npm command will fail." -ForegroundColor Red
    Write-Host "with nvm-windows:  nvm install $wanted ; nvm use $wanted" -ForegroundColor Yellow
    exit 1
}

Write-Host "USING NODEJS VERSION $actual" -ForegroundColor Green

if ($CommunityBuild)
{
    Write-Host "NOTE: the --community build compiles native modules." -ForegroundColor Yellow
    Write-Host "      that needs Visual Studio Build Tools and python on windows;" -ForegroundColor Yellow
    Write-Host "      install_local.sh installs those via apt, this script cannot." -ForegroundColor Yellow
}

# ==============================================
# INSTALL + BUILD
# ==============================================

function Remove-NodeModules
{
    if ($Clean -and (Test-Path "node_modules"))
    {
        Write-Host "  ...deleting node modules"
        Remove-Item -Recurse -Force "node_modules"
    }
}

function Install-And-Build
{
    param(
        [string] $Name,
        [string] $Dir
    )

    Push-Location (Join-Path $BaseDir $Dir)
    try
    {
        Write-Host ""
        Write-Host "INSTALLING $Name..." -ForegroundColor Green

        Remove-NodeModules

        npm install --no-save
        if ($LASTEXITCODE -ne 0)
        {
            throw "$Name install failed with exit code $LASTEXITCODE"
        }

        Write-Host ""
        Write-Host "BUILDING $Name..." -ForegroundColor Green

        npm run build
        if ($LASTEXITCODE -ne 0)
        {
            throw "$Name build failed with exit code $LASTEXITCODE"
        }
    }
    finally
    {
        Pop-Location
    }
}

# cables_dev itself has no build script, so it gets an install only
Push-Location $BaseDir
try
{
    Write-Host ""
    Write-Host "INSTALLING CABLES_DEV..." -ForegroundColor Green

    Remove-NodeModules

    npm install --no-save
    if ($LASTEXITCODE -ne 0)
    {
        throw "cables_dev install failed with exit code $LASTEXITCODE"
    }
}
finally
{
    Pop-Location
}

Install-And-Build "SHARED"   "cables_shared"
Install-And-Build "CORE"     "cables"
Install-And-Build "UI"       "cables_ui"
Install-And-Build "ELECTRON" "cables_electron"

if ($CommunityBuild)
{
    Install-And-Build "API" "cables_api"
}

# ==============================================
# DONE
# ==============================================

$startCmd = if ($CommunityBuild) { "npm run start" } else { "npm run watch:standalone" }

Write-Host ""
Write-Host "BEFORE YOU RUN '$startCmd' MAKE SURE YOUR NODE VERSION MATCHES $wanted BY RUNNING 'node --version'" -ForegroundColor Yellow
if (-not $CommunityBuild)
{
    Write-Host "...then change into cables_electron/ and run 'npm run start' to fire up cables standalone for development" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "DONE" -ForegroundColor Green
