# 3-Minute Demo Script

**Before you start (not on camera):**
- Docker Desktop running, Jenkins started (`.\scripts\start-jenkins.ps1`), logged in to Jenkins
- `.\scripts\reset-demo.ps1` then `.\scripts\demo-before.ps1` (app already up)
- Pipeline already run **once** so images and scanner databases are cached
- Open windows: Browser (app + Jenkins tabs), Wireshark, PowerShell
- Wireshark interface: *Adapter for loopback traffic capture*

---

## 0:00 – 0:15 · Intro

> "We have a classic 3-tier app: frontend, backend, database. Let's see how secure it is,
> then secure it with a DevSecOps pipeline."

## 0:15 – 0:45 · The problem (Wireshark BEFORE)

**Do:** start capture, filter `http.request.method == "POST"`, log in as `admin / Admin@2026`,
right-click → *Follow → HTTP Stream*.

> "The app uses plain HTTP. Anyone on the network sees the username and password in clear text."

**Do:** `.\scripts\attack-test.ps1 -Target before`

> "And with a SQL injection, an attacker logs in as admin **without knowing the password**.
> The database port is also open, and the DB password is hardcoded in the code."

## 0:45 – 1:20 · Pipeline catches the bugs (RED)

**Do:** Jenkins → *Build Now* (show the stage view).

> "Every commit goes through the pipeline. First Gitleaks scans for secrets: it finds the hardcoded password.
> Then SAST, static analysis with Bandit and Semgrep, reads the code: it finds the SQL injection and the debug mode.
> The **security gate** stops the pipeline: vulnerable code is never built or deployed."

(Open the console output, show the red findings for 5 seconds.)

## 1:20 – 2:15 · Fix + pipeline GREEN

**Do:** `.\scripts\apply-fix.ps1` → Jenkins *Build Now*.

> "The developer fixes the code: parameterized SQL query, password moved to Jenkins credentials, no debug mode.
> Now the scans pass. The pipeline builds the three containers, Trivy scans the images for known vulnerabilities,
> and deploys them **behind the firewall**: only HTTPS port 443 is open, the database is on a private network.
> Finally DAST: OWASP ZAP attacks the running app like a real hacker."

(While it runs, show `docker-compose.yml` network diagram in README for 5 seconds. Then open *ZAP DAST Report*.)

## 2:15 – 2:50 · The result (Wireshark AFTER)

**Do:** `.\scripts\demo-after.ps1`, Wireshark filter `tls`, log in on https://localhost.

> "Same login, but now Wireshark only sees encrypted TLS data. The password is protected."

**Do:** `.\scripts\attack-test.ps1 -Target after`

> "And the same SQL injection is now blocked by the web application firewall: 403 Forbidden."

## 2:50 – 3:00 · Conclusion

> "Security is now automatic: every change is scanned before build, before deploy, and after deploy.
> That's DevSecOps: **shift left**, and security at every step of the pipeline."

---

### Bonus talking point (if someone asks "did Trivy ever find anything?")
Yes, real ones, while building this project: a **CRITICAL CVE in `brotli-libs`** in the nginx base image
(fixed with `apk upgrade` in every Dockerfile) and a **CRITICAL Go stdlib CVE in `gosu`** inside the official
PostgreSQL image (fixed by replacing it with `su-exec`). The pipeline refused to deploy until both were fixed.

### Backup plan
If the GREEN pipeline is too slow live, run it **before** the demo and only show the result (stage view + ZAP report),
then run `apply-fix` live just to show the diff (`git show --stat`).
