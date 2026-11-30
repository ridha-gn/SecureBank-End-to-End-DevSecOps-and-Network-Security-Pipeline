# =====================================================================
#  Start Jenkins (first time: builds the image, takes ~5-10 minutes)
#  Jenkins -> http://localhost:8081   user: admin
# =====================================================================
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

if (-not (Test-Path 'jenkins\.env')) { throw "Run .\scripts\setup.ps1 first." }

Write-Host "`n== Building and starting Jenkins ==" -ForegroundColor Cyan
docker compose -f jenkins/docker-compose.yml up -d --build
if ($LASTEXITCODE -ne 0) { throw "docker compose failed" }

Write-Host "Waiting for Jenkins to be ready" -NoNewline
$ready = $false
for ($i = 0; $i -lt 90; $i++) {
    try {
        $r = Invoke-WebRequest -Uri 'http://localhost:8081/login' -UseBasicParsing -TimeoutSec 3
        if ($r.StatusCode -eq 200) { $ready = $true; break }
    } catch { }
    Write-Host '.' -NoNewline
    Start-Sleep -Seconds 2
}
Write-Host ''
if (-not $ready) { throw "Jenkins did not start. Check: docker logs jenkins" }

$adminPass = (Get-Content 'jenkins\.env' | Where-Object { $_ -like 'JENKINS_ADMIN_PASSWORD=*' }) -replace '^JENKINS_ADMIN_PASSWORD=', ''
Write-Host "`nJenkins is ready: http://localhost:8081" -ForegroundColor Green
Write-Host "  user:     admin"
Write-Host "  password: $adminPass   (stored in jenkins/.env)"
Write-Host "  job:      devsecops-pipeline -> click 'Build Now'`n"
Start-Process 'http://localhost:8081/job/devsecops-pipeline/'
