# =====================================================================
#  DEMO PART 3 - "AFTER": the secure app deployed by Jenkins
#   only HTTPS 443, WAF in front, database not reachable from outside
# =====================================================================
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

Write-Host "`n== Stopping the insecure stack ==" -ForegroundColor Cyan
docker compose -f demo/before/docker-compose.yml down

Write-Host "`n== Secure stack (deployed by Jenkins) ==" -ForegroundColor Cyan
docker compose -p devsecops ps
Write-Host "`nOpen ports on the host (only 80 -> redirect and 443):"
docker ps --filter "name=devsecops" --format "  {{.Names}}  ->  {{.Ports}}"

Write-Host @"

SECURE app: https://localhost   (self-signed certificate: click Advanced > Continue)

WIRESHARK:
  1. Capture on  'Adapter for loopback traffic capture'
  2. Display filter:   tls
  3. Log in again  ->  only 'Application Data' (encrypted), no password visible

Then run:  .\scripts\attack-test.ps1 -Target after   (WAF blocks the SQL injection: 403)
"@ -ForegroundColor Green
Start-Process 'https://localhost'
