# =====================================================================
#  Reset everything to the start of the demo (to rehearse again)
#   - stops the before/after app stacks
#   - puts the INSECURE backend/app.py back (as a new commit, nothing is lost)
#   -StopJenkins also stops Jenkins
# =====================================================================
param([switch]$StopJenkins)
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

Write-Host "`n== Stopping app stacks ==" -ForegroundColor Cyan
docker compose -f demo/before/docker-compose.yml down -v
docker compose -p devsecops down -v
if ($StopJenkins) { docker compose -f jenkins/docker-compose.yml down }

Write-Host "`n== Restoring the insecure code ==" -ForegroundColor Cyan
git checkout v1-insecure -- backend/app.py
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
    git commit -q -m "demo: reset to insecure version"
    Write-Host "  backend/app.py is insecure again (committed)"
} else {
    Write-Host "  backend/app.py is already the insecure version"
}
Write-Host "`nReady to start the demo again: .\scripts\demo-before.ps1`n" -ForegroundColor Green
