# DevSecOps Project — Design

## Why
A school-style DevSecOps demo, max 3 minutes, that is **simple to understand and to explain**.
Story: an insecure 3-tier app → Wireshark shows the problem → a CI/CD pipeline secures it
(SAST → containers → firewall → DAST) → Wireshark shows only encrypted HTTPS.

## Goals / non-goals
- Goal: a clear before/after you can show live in 3 minutes.
- Goal: every tool's output is visible on screen (red stage → fix → green stage).
- Non-goal: a production-grade app or a real hardware/VM NGFW.
- Anti-goal: anything that needs long setup during the demo, or that you can't explain in one sentence.

## Constraints
- Runs on one Windows PC. Needs **Docker Desktop** and **Wireshark (+ Npcap)** installed (not installed yet).
- CI/CD: **Jenkins, running locally** (chosen by you).

## Approaches considered (CI/CD)
| Option | Trade-off | Status |
|---|---|---|
| GitHub Actions | Free, needs a GitHub account + internet | not chosen |
| **Jenkins (local, in Docker)** | Works offline, classic DevSecOps tool, nice stage view | **chosen** |

## Architecture
```
 Browser ──HTTPS:443──▶ [ firewall: Nginx + ModSecurity WAF + TLS ] ──▶ [ frontend ]
                                         │                                   
                                         └──/api──▶ [ backend: Flask ] ──▶ [ db: PostgreSQL ]
                                                     (private network, DB never exposed)
```
- **Before (insecure):** frontend + backend on plain HTTP :8080, DB published on :5432,
  hardcoded password, SQL injection in the login API.
- **After (secure):** only port 443 is open (80 redirects to 443), WAF (OWASP Core Rule Set)
  blocks attacks, DB on an internal-only network, secrets from env vars, parameterized SQL.

## The Jenkins pipeline (Jenkinsfile)
1. **Checkout** — pulls the project from a local git repo.
2. **Secret scan** — Gitleaks (hardcoded passwords/keys).
3. **SAST** — Bandit + Semgrep (finds the SQL injection).
4. **Build** — Docker images for frontend, backend, db.
5. **Image scan** — Trivy (known CVEs in the images).
6. **Deploy** — `docker compose` behind the firewall gateway.
7. **DAST** — OWASP ZAP baseline scan against `https://` through the firewall.
8. Reports archived in Jenkins (HTML), visible with one click.

Jenkins itself runs in Docker, **pre-configured** (plugins + job created automatically, no setup
wizard), so `scripts/start-jenkins.ps1` is the only step.

## Demo flow (3 min)
1. `scripts/demo-before.ps1` → open http://localhost:8080, log in → Wireshark filter `http` shows the password in clear text.
2. Run Jenkins job on the insecure version → **red at SAST** (SQLi + hardcoded secret).
3. `scripts/apply-fix.ps1` (commits the fixed code) → run again → **all green**, ZAP report clean.
4. Open https://localhost → Wireshark filter `tls` → only encrypted data. Try `' OR 1=1--` → **403 blocked by WAF**.

## Decided by me (you can change any)
- Firewall layer: **Nginx + ModSecurity WAF** presented as the NGFW layer (TLS + WAF + segmentation).
- Backend: **Python Flask**. Frontend: plain HTML/JS served by Nginx. DB: PostgreSQL.
- Docs and demo script in **English**.
- Self-signed TLS certificate (browser warning is expected; we explain it in the demo).

## Deliverables
App code (insecure + fixed versions), Dockerfiles, docker-compose files, Jenkinsfile + Jenkins setup,
firewall config, PowerShell demo scripts, README with diagram, and a 3-minute demo script with what to say.
