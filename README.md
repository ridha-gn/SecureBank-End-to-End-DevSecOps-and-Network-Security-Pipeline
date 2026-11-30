# DevSecOps Project

An insecure 3-tier web app (frontend, backend, database) is made secure by a **Jenkins DevSecOps pipeline**.
**Wireshark** shows the difference: passwords in clear text **before**, only encrypted HTTPS **after**.

```
 BEFORE                                   AFTER
 Browser --HTTP:8080--> app               Browser --HTTPS:443--> FIREWALL (WAF+TLS) --> app
 password visible in Wireshark            Wireshark sees only encrypted TLS
 SQL injection logs in as admin           SQL injection -> 403 blocked
 database port 5432 open                  database on a private network
```

---

## 1. Architecture

```mermaid
flowchart LR
    U[User / Attacker] -- "HTTPS 443 only" --> FW
    subgraph edge [edge network]
      FW["FIREWALL<br/>nginx + ModSecurity WAF<br/>OWASP CRS + TLS"]
    end
    subgraph app [app network - internal]
      FE["FRONTEND<br/>nginx (HTML/JS)"]
      BE["BACKEND<br/>Python Flask API"]
    end
    subgraph data [data network - internal]
      DB[("DATABASE<br/>PostgreSQL")]
    end
    FW --> FE --> BE --> DB
```

| Layer | What it does | Security added |
|---|---|---|
| **Firewall** | Single entry point | HTTPS (TLS), HTTP→HTTPS redirect, WAF blocks SQLi/XSS/scanners |
| **Frontend** | Login page | Security headers (CSP, X-Frame-Options...), non-root, read-only |
| **Backend** | `/api/login` | Parameterized SQL, secret from Jenkins, Gunicorn, non-root |
| **Database** | Users table | Bcrypt-hashed passwords, not reachable from outside |

> **About the "Next-Gen Firewall" layer:** a real NGFW (Palo Alto, Fortinet, pfSense) is too heavy for a demo.
> We implement its key functions with containers: **TLS termination + Web Application Firewall (layer 7) + network segmentation**.

---

## 2. The pipeline (Jenkins)

```mermaid
flowchart LR
    A[Checkout] --> B[Secret Scan<br/>Gitleaks] --> C[SAST<br/>Bandit + Semgrep] --> G{Security<br/>Gate}
    G -- fail --> X[STOP - fix the code]
    G -- pass --> D[Build Images<br/>Docker] --> E[Image Scan<br/>Trivy] --> F[Deploy<br/>behind firewall] --> H[DAST<br/>OWASP ZAP]
```

| Stage | Tool | Question it answers | Finds in v1 |
|---|---|---|---|
| Secret scan | **Gitleaks** | Are there passwords/keys in the code? | `DB_PASSWORD = "..."` in `app.py` |
| SAST | **Bandit, Semgrep** | Is the source code dangerous? | SQL injection, Flask debug mode |
| Security gate | Jenkins | Can this code be built? | **No → pipeline stops (red)** |
| Build | **Docker** | Package each tier in a container | - |
| Image scan | **Trivy** | Do the images contain known CVEs? | Fails on fixable CRITICAL CVEs |
| Deploy | **Docker Compose** | Run it behind the firewall | Only port 443 exposed |
| DAST | **OWASP ZAP** | Attack the *running* app: is it safe? | Report in Jenkins |

**SAST** = Static testing: reads the code without running it.
**DAST** = Dynamic testing: attacks the running app from outside, like a hacker.

The DB password is stored in **Jenkins Credentials** (shown as `****` in logs), never in git.

---

## 3. Project structure

```
devsecops-project/
├── frontend/              login page (HTML/JS) + nginx config
├── backend/               Flask API  (v1 = INSECURE on purpose)
├── db/                    PostgreSQL + init.sql
├── firewall/              nginx + ModSecurity WAF + TLS certificate
├── docker-compose.yml     SECURE deployment (used by Jenkins)
├── Jenkinsfile            the DevSecOps pipeline
├── .gitleaks.toml         secret-scan rules
├── .semgrep/              SAST rules
├── jenkins/               Jenkins image, plugins, config-as-code
├── demo/
│   ├── before/            INSECURE deployment (HTTP, open ports) for Wireshark "before"
│   └── fix/               the fixed backend/app.py (applied during the demo)
├── scripts/               one-click PowerShell scripts for the demo
└── docs/                  design + 3-minute demo script
```

---

## 4. Prerequisites (Windows)

| Tool | Why | Link |
|---|---|---|
| **Docker Desktop** (WSL2) | runs everything | https://www.docker.com/products/docker-desktop/ |
| **Wireshark** + **Npcap** (tick *"Support loopback traffic"*) | traffic capture | https://www.wireshark.org/download.html |
| **Git** | Jenkins pulls the code from a local repo | already installed |

- At least **8 GB RAM** (give Docker ~4 GB).
- Ports **80, 443, 8080, 8081** free.
- Internet for the **first** build (images, plugins, scanner databases).

---

## 5. Setup (once, before demo day)

```powershell
.\scripts\setup.ps1          # checks tools, creates secrets, creates git repo
.\scripts\start-jenkins.ps1  # builds + starts Jenkins on http://localhost:8081 (first time ~10 min)
```

**Rehearse the whole demo once.** The first pipeline run downloads ZAP + the Trivy database (slow).
The next runs take about 1-2 minutes.

> If PowerShell blocks the scripts: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`

---

## 6. Run the demo

| # | Command | What you show |
|---|---|---|
| 1 | `.\scripts\demo-before.ps1` | Login on http://localhost:8080 → Wireshark filter `http` → **password in clear text** |
| 2 | `.\scripts\attack-test.ps1 -Target before` | SQL injection → **logged in as admin without password** |
| 3 | Jenkins → **Build Now** | **RED**: Gitleaks + Bandit + Semgrep find the bugs, Security Gate stops the pipeline |
| 4 | `.\scripts\apply-fix.ps1` then **Build Now** | **GREEN**: build → Trivy → deploy → ZAP. Open *ZAP DAST Report* |
| 5 | `.\scripts\demo-after.ps1` | https://localhost → Wireshark filter `tls` → **only encrypted data** |
| 6 | `.\scripts\attack-test.ps1 -Target after` | Same attack → **403 blocked by WAF** |

To rehearse again: `.\scripts\reset-demo.ps1`

See **[docs/demo-script.md](docs/demo-script.md)** for the exact 3-minute script with what to say.

**Demo accounts:** `admin / Admin@2026` and `alice / alice123`

---

## 7. Troubleshooting

| Problem | Fix |
|---|---|
| Port 80/443 already used | Stop IIS/Skype/other web server, or change `ports` in `docker-compose.yml` |
| Wireshark shows no localhost traffic | Use interface *Adapter for loopback traffic capture* (reinstall Npcap with loopback support) |
| Browser warns about the certificate | Normal: self-signed demo cert. Click *Advanced → Continue* |
| Trivy stage fails | A new CRITICAL CVE appeared in a base image: rebuild (`docker compose build --pull`), or read the table in the log - that is the tool doing its job |
| Jenkins can't use Docker | Make sure Docker Desktop is running, then `docker compose -f jenkins/docker-compose.yml up -d --force-recreate` |
| Logs | `docker logs jenkins`, `docker compose -p devsecops logs firewall` |

---

## 8. Demo-only shortcuts (say this if asked: "what would you change in production?")

- Self-signed certificate → real certificate (Let's Encrypt / company CA)
- Jenkins runs as root with the Docker socket → dedicated build agents, rootless Docker/Kaniko
- Jenkins Credentials → HashiCorp Vault / cloud secret manager
- WAF container → also a real NGFW / cloud WAF at the network edge
- Add: SBOM generation, image signing (cosign), monitoring/alerting (SIEM)
