# Coffee Bun (bun) Installer for Windows PowerShell
# Usage:
#   irm https://raw.githubusercontent.com/KennethanCeyer/coffee-bun/main/install.ps1 | iex

$ErrorActionPreference = "Stop"

$Repo = if ($env:COFFEE_BUN_REPO) { $env:COFFEE_BUN_REPO } else { "KennethanCeyer/coffee-bun" }
$BinDir = if ($env:COFFEE_BUN_INSTALL_DIR) { $env:COFFEE_BUN_INSTALL_DIR } else { Join-Path $HOME ".local\bin" }
$Version = if ($env:COFFEE_BUN_VERSION) { $env:COFFEE_BUN_VERSION } else { "latest" }
$FromSource = ($env:COFFEE_BUN_FROM_SOURCE -eq "1")

Write-Host "`nCoffee Bun (bun) - Windows Bootstrap Installer`n" -ForegroundColor Cyan

New-Item -ItemType Directory -Force -Path $BinDir | Out-Null
$BunExe = Join-Path $BinDir "bun.exe"
$AliasExe = Join-Path $BinDir "coffee-bun.exe"

function Resolve-LatestTag {
    param([string]$RepoName)
    try {
        $release = Invoke-RestMethod -Uri "https://api.github.com/repos/$RepoName/releases/latest" -Headers @{ "User-Agent" = "coffee-bun-installer" }
        return $release.tag_name
    } catch {
        return ""
    }
}

$Installed = $false
$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("coffee-bun-install-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $TmpDir | Out-Null

try {
    if (-not $FromSource) {
        $Tag = if ($Version -eq "latest") { Resolve-LatestTag -RepoName $Repo } else { if ($Version.StartsWith("v")) { $Version } else { "v$Version" } }
        if ($Tag) {
            $Archive = "coffee-bun-$Tag-windows-x86_64.zip"
            $BaseUrl = "https://github.com/$Repo/releases/download/$Tag"
            $ZipPath = Join-Path $TmpDir $Archive
            $SumsPath = Join-Path $TmpDir "SHA256SUMS.txt"

            Write-Host "  [..] Downloading $Archive..." -ForegroundColor Cyan
            try {
                Invoke-WebRequest -Uri "$BaseUrl/$Archive" -OutFile $ZipPath -UseBasicParsing
                try {
                    Invoke-WebRequest -Uri "$BaseUrl/SHA256SUMS.txt" -OutFile $SumsPath -UseBasicParsing
                    $ExpectedLine = Get-Content $SumsPath | Where-Object { $_ -match ("\s+\*?" + [regex]::Escape($Archive) + "$") } | Select-Object -First 1
                    if ($ExpectedLine) {
                        $Expected = ($ExpectedLine -split "\s+")[0].ToLowerInvariant()
                        $Actual = (Get-FileHash -Path $ZipPath -Algorithm SHA256).Hash.ToLowerInvariant()
                        if ($Actual -ne $Expected) {
                            throw "SHA-256 mismatch for $Archive (expected $Expected, got $Actual)"
                        }
                        Write-Host "  [OK] Verified SHA-256 ($($Actual.Substring(0, 12))...)" -ForegroundColor Green
                    }
                } catch {
                    if ($_.Exception.Message -like "SHA-256 mismatch*") { throw }
                }

                $ExtractDir = Join-Path $TmpDir "extract"
                Expand-Archive -Path $ZipPath -DestinationPath $ExtractDir -Force
                $SrcExe = Join-Path $ExtractDir "bin\bun.exe"
                if (-not (Test-Path $SrcExe)) { $SrcExe = Join-Path $ExtractDir "bun.exe" }
                if (Test-Path $SrcExe) {
                    if (Test-Path $BunExe) { Remove-Item -Force $BunExe }
                    if (Test-Path $AliasExe) { Remove-Item -Force $AliasExe }
                    Copy-Item -Force $SrcExe $BunExe
                    Copy-Item -Force $BunExe $AliasExe
                    $Installed = $true
                }
            } catch {
                if ($_.Exception.Message -like "SHA-256 mismatch*") { throw }
                Write-Host "  [..] Prebuilt release archive unavailable; falling back to source build..." -ForegroundColor Yellow
            }
        }
    }

    if (-not $Installed) {
        if (-not (Get-Command "up" -ErrorAction SilentlyContinue)) {
            Write-Host "  [..] Installing up compiler..." -ForegroundColor Yellow
            irm https://raw.githubusercontent.com/KennethanCeyer/up/main/install.ps1 | iex
            $UpBin = Join-Path $env:LOCALAPPDATA "up\bin"
            $env:Path = "$UpBin;$env:Path"
        }

        if ((Test-Path "src\main.up") -and (Test-Path "upkg.toml")) {
            $SrcDir = (Get-Location).Path
        } else {
            $SrcDir = Join-Path $TmpDir "src"
            git clone --depth 1 "https://github.com/$Repo.git" $SrcDir
        }

        if (Test-Path $BunExe) { Remove-Item -Force $BunExe }
        if (Test-Path $AliasExe) { Remove-Item -Force $AliasExe }

        Push-Location $SrcDir
        try {
            up build -O2 -o $BunExe src/main.up
            Copy-Item -Force $BunExe $AliasExe
        } finally {
            Pop-Location
        }
    }
} finally {
    if (Test-Path $TmpDir) {
        Remove-Item -Recurse -Force $TmpDir -ErrorAction SilentlyContinue
    }
}

$UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
if (-not $UserPath) { $UserPath = "" }
$PathParts = $UserPath -split ";" | Where-Object { $_ -ne "" }
if ($PathParts -notcontains $BinDir) {
    $NewPath = if ($UserPath) { "$BinDir;$UserPath" } else { $BinDir }
    [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
    $env:Path = "$BinDir;$env:Path"
}

Write-Host "`n[OK] Coffee Bun installed successfully to $BunExe (alias: coffee-bun.exe)!`n" -ForegroundColor Green
Write-Host "Run 'bun', 'bun check', or 'bun doctor' to get started.`n"
