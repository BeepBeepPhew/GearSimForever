<#
.SYNOPSIS
    One-click migration script: copies GearSimForever into its own standalone Git repo,
    initializes Git with a clean v1.0.0 commit + tag, and re-points the WoW Forever AddOns junction.
#>
param(
    [string]$TargetDir = (Join-Path $HOME "GearSimForever"),
    [string]$WowAddonLink = "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\GearSimForever"
)

$ErrorActionPreference = "Stop"
$SourceDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

Write-Host "=== GearSimForever Standalone Repo Setup ===" -ForegroundColor Cyan
Write-Host "Source : $SourceDir"
Write-Host "Target : $TargetDir"

if (Test-Path $TargetDir) {
    Write-Error "Target directory already exists: $TargetDir. Delete or pass a different -TargetDir."
    exit 1
}

# 1. Copy addon files cleanly (excluding tools/cache and any existing .git)
New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
robocopy $SourceDir $TargetDir /E /XD ".git" "cache" "__pycache__" /XF "*.zip" | Out-Null
if ($LASTEXITCODE -ge 8) {
    Write-Error "robocopy failed with exit code $LASTEXITCODE"
    exit 1
}
Write-Host "[OK] Copied files to $TargetDir" -ForegroundColor Green

# 2. Initialize standalone Git repo + initial v1.0.0 commit & tag
Push-Location $TargetDir
try {
    git init -b main
    git add .
    git commit -m "Release v1.0.0: GearSim Forever"
    git tag -a "v1.0.0" -m "GearSim Forever v1.0.0"
    Write-Host "[OK] Initialized Git repo on 'main' with tag v1.0.0" -ForegroundColor Green
} finally {
    Pop-Location
}

# 3. Re-point WoW Forever AddOns junction to the new repo
if (Test-Path $WowAddonLink) {
    $item = Get-Item $WowAddonLink -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        cmd /c rmdir "$WowAddonLink"
        cmd /c mklink /J "$WowAddonLink" "$TargetDir"
        Write-Host "[OK] Updated WoW Forever junction -> $TargetDir" -ForegroundColor Green
    } else {
        Write-Warning "Skipped junction update because $WowAddonLink is a real folder, not a junction."
    }
} else {
    Write-Host "[INFO] WoW AddOns path not found ($WowAddonLink); skipping junction update." -ForegroundColor Yellow
}

# 4. Build a fresh v1.0.0 zip next to the new repo
python (Join-Path $TargetDir "tools\package_release.py")

Write-Host ""
Write-Host "All set! Next step to push to GitHub:" -ForegroundColor Cyan
Write-Host "  cd `"$TargetDir`""
Write-Host "  git remote add origin https://github.com/<YOUR-USERNAME>/GearSimForever.git"
Write-Host "  git push -u origin main --tags"
