# =====================================================================
#  DEMO PART 2 - the developer FIXES the code and commits
#  (copies the secure version of backend/app.py and commits it)
#  Then click "Build Now" in Jenkins again -> pipeline goes green.
# =====================================================================
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

Copy-Item 'demo\fix\backend\app.py' 'backend\app.py' -Force
git add backend/app.py
git commit -q -m "fix(security): remove hardcoded secret, parameterized SQL, no debug mode"
if ($LASTEXITCODE -ne 0) { Write-Host "Nothing to commit - the fix is already applied." -ForegroundColor Yellow; exit 0 }

Start-Sleep -Seconds 3   # let Docker Desktop sync the folder Jenkins reads from
Write-Host "`n== Fix committed ==" -ForegroundColor Green
git --no-pager log --oneline -2
Write-Host @"

What changed in backend/app.py:
  - DB password now read from env var (Jenkins credential)   -> Gitleaks OK
  - SQL uses placeholders (%s) instead of f-strings          -> Bandit/Semgrep OK
  - No Flask debug server (Gunicorn runs the app)            -> Bandit OK

Now go to Jenkins and click 'Build Now'.
"@
