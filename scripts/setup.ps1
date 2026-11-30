# =====================================================================
#  STEP 0 - One-time setup (run once, before the demo day)
#   - checks Docker + Git
#   - creates random secrets in jenkins/.env (never committed)
#   - turns the project folder into a git repo (Jenkins clones from it)
# =====================================================================
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

Write-Host "`n== Checking tools ==" -ForegroundColor Cyan
foreach ($tool in 'docker', 'git') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        throw "$tool is not installed. See README.md > Prerequisites."
    }
    Write-Host "  OK  $tool"
}
docker info *> $null
if ($LASTEXITCODE -ne 0) { throw "Docker Desktop is not running. Start it and run this script again." }
Write-Host "  OK  Docker Desktop is running"

Write-Host "`n== Creating secrets (jenkins/.env) ==" -ForegroundColor Cyan
$envFile = Join-Path $Root 'jenkins\.env'
if (Test-Path $envFile) {
    Write-Host "  jenkins/.env already exists - keeping it"
} else {
    function New-RandomSecret {
        $bytes = New-Object byte[] 18
        [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
        return ([Convert]::ToBase64String($bytes) -replace '[+/=]', 'x')
    }
    $lines = @(
        "DB_PASSWORD=$(New-RandomSecret)",
        "JENKINS_ADMIN_PASSWORD=$(New-RandomSecret)"
    )
    [System.IO.File]::WriteAllLines($envFile, $lines)   # UTF-8 without BOM
    Write-Host "  Created jenkins/.env with random passwords"
}

Write-Host "`n== Creating the local git repository ==" -ForegroundColor Cyan
if (Test-Path (Join-Path $Root '.git')) {
    Write-Host "  Git repo already exists - nothing to do"
} else {
    git init -q -b main
    if (-not (git config user.name))  { git config user.name  "DevSecOps Demo" }
    if (-not (git config user.email)) { git config user.email "demo@devsecops.local" }
    git add -A
    git commit -q -m "v1: initial application (insecure version)"
    git tag v1-insecure
    if ($LASTEXITCODE -ne 0) { throw "git commit failed" }
    Write-Host "  Repo created on branch 'main', tagged v1-insecure"
}

Write-Host "`nSetup done. Next: .\scripts\start-jenkins.ps1`n" -ForegroundColor Green
