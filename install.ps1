# Coffee Bun (bun) Installer for Windows PowerShell (built natively in up)
# Usage:
#   irm https://raw.githubusercontent.com/KennethanCeyer/coffee-bun/main/install.ps1 | iex

$ErrorActionPreference = "Stop"

Write-Host "`nCoffee Bun (bun) - Windows Bootstrap Installer (up)`n" -ForegroundColor Cyan

# 1. Verify up compiler is available
if (-not (Get-Command "up" -ErrorAction SilentlyContinue)) {
    Write-Host "  [..] up compiler not found. Installing up..." -ForegroundColor Yellow
    irm https://raw.githubusercontent.com/KennethanCeyer/up/main/install.ps1 | iex
    $env:Path = "$(Join-Path $HOME '.local\bin');$env:Path"
}

$upVer = (up version)
Write-Host "  [OK] up compiler ready ($upVer)" -ForegroundColor Green

# 2. Prepare installation directory
$binDir = Join-Path $HOME ".local\bin"
if (-not (Test-Path $binDir)) {
    New-Item -ItemType Directory -Force -Path $binDir | Out-Null
}

# 3. Determine source directory
if ((Test-Path "src\main.up") -and (Test-Path "upkg.toml")) {
    $srcDir = (Get-Location).Path
    Write-Host "  [..] Building Coffee Bun from current repository..." -ForegroundColor Cyan
} else {
    $srcDir = Join-Path $HOME ".coffee-bun"
    if (Test-Path (Join-Path $srcDir ".git")) {
        Write-Host "  [..] Updating Coffee Bun source at $srcDir..." -ForegroundColor Cyan
        git -C $srcDir pull --rebase
    } else {
        if (Test-Path $srcDir) { Remove-Item -Recurse -Force $srcDir }
        Write-Host "  [..] Cloning Coffee Bun repository to $srcDir..." -ForegroundColor Cyan
        git clone --depth 1 https://github.com/KennethanCeyer/coffee-bun.git $srcDir
    }
}

# 4. Build bun.exe and coffee-bun.exe natively with up
$bunExe = Join-Path $binDir "bun.exe"
$aliasExe = Join-Path $binDir "coffee-bun.exe"

if (Test-Path $bunExe) { Remove-Item -Force $bunExe }
if (Test-Path $aliasExe) { Remove-Item -Force $aliasExe }

Push-Location $srcDir
try {
    up build -O2 -o $bunExe src/main.up
    Copy-Item -Force $bunExe $aliasExe
} finally {
    Pop-Location
}

# 5. Add ~/.local/bin to User PATH if not already present
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($userPath -notlike "*$binDir*") {
    [Environment]::SetEnvironmentVariable("Path", "$binDir;$userPath", "User")
    $env:Path = "$binDir;$env:Path"
}

Write-Host "`n[OK] Coffee Bun installed successfully to $bunExe!`n" -ForegroundColor Green
Write-Host "Run 'bun', 'bun check', or 'bun doctor' to get started.`n"
