# =====================================================================
#  DEMO PART 1 - "BEFORE": run the app the INSECURE way
#   plain HTTP :8080, database port 5432 open, hardcoded password
# =====================================================================
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

Write-Host "`n== Starting the INSECURE stack ==" -ForegroundColor Yellow
docker compose -f demo/before/docker-compose.yml up -d --build
if ($LASTEXITCODE -ne 0) { throw "docker compose failed" }

Write-Host "Waiting for http://localhost:8080" -NoNewline
for ($i = 0; $i -lt 60; $i++) {
    try { Invoke-WebRequest 'http://localhost:8080/' -UseBasicParsing -TimeoutSec 2 | Out-Null; break } catch { }
    Write-Host '.' -NoNewline; Start-Sleep -Seconds 2
}
Write-Host ''
docker compose -f demo/before/docker-compose.yml ps

Write-Host @"

INSECURE app running: http://localhost:8080

WIRESHARK:
  1. Capture on  'Adapter for loopback traffic capture'
  2. Display filter:   http.request.method == "POST"
  3. Log in on the page (admin / Admin@2026)
  4. Right-click the packet > Follow > HTTP Stream  ->  password in CLEAR TEXT

Also open:  .\scripts\attack-test.ps1 -Target before   (SQL injection works!)
"@ -ForegroundColor Yellow
Start-Process 'http://localhost:8080'
