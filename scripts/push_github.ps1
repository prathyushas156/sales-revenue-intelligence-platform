# Push to https://github.com/prathyushas156/sales-revenue-intelligence-platform
$ErrorActionPreference = "Stop"
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

$ProjectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $ProjectRoot

$Repo = "prathyushas156/sales-revenue-intelligence-platform"

Write-Host "=== Push to GitHub: $Repo ===" -ForegroundColor Cyan

$authStatus = gh auth status 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "GitHub login required. A browser window will open." -ForegroundColor Yellow
    Write-Host "Complete login at https://github.com/login/device if prompted." -ForegroundColor Yellow
    gh auth login --hostname github.com --git-protocol https --web
}

Write-Host "Authenticated as:" -ForegroundColor Green
gh api user --jq .login

if (git remote get-url origin 2>$null) {
    git remote set-url origin "https://github.com/$Repo.git"
} else {
    git remote add origin "https://github.com/$Repo.git"
}

$repoExists = gh repo view $Repo 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Creating public repository..." -ForegroundColor Cyan
    gh repo create $Repo --public `
        --description "Enterprise sales analytics — Python ETL, PostgreSQL star schema, Power BI, forecasting" `
        --source=. --remote=origin --push
} else {
    Write-Host "Repository exists. Pushing..." -ForegroundColor Cyan
    git push -u origin main
}

Write-Host "`nDone! Repository URL:" -ForegroundColor Green
Write-Host "https://github.com/$Repo"
