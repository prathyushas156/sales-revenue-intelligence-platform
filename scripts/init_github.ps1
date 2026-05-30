# Replace YOUR_GITHUB_USERNAME with your actual GitHub username before running.

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot

Set-Location $ProjectRoot

Write-Host "=== Sales Revenue Intelligence Platform — GitHub Init ===" -ForegroundColor Cyan
Write-Host "Project root: $ProjectRoot"

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Error "Git is not installed. Install from https://git-scm.com/download/win"
}

if (-not (Test-Path ".git")) {
    git init
    Write-Host "Git repository initialized." -ForegroundColor Green
} else {
    Write-Host "Git repository already exists." -ForegroundColor Yellow
}

Write-Host "`nStaged files preview:" -ForegroundColor Cyan
git add --dry-run . 2>$null
git add .
git status

Write-Host "`n--- Next steps ---" -ForegroundColor Cyan
Write-Host "1. Review 'git status' output above"
Write-Host "2. Commit:  git commit -m `"Initial commit: Sales Revenue Intelligence Platform`""
Write-Host "3. Create repo at https://github.com/new (name: sales-revenue-intelligence-platform)"
Write-Host "4. Push:    git branch -M main"
Write-Host "            git remote add origin https://github.com/YOUR_USERNAME/sales-revenue-intelligence-platform.git"
Write-Host "            git push -u origin main"
Write-Host "`nFull guide: docs/github_setup.md"
