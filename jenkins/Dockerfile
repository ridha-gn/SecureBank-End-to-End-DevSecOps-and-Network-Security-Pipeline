# =====================================================================
#  Jenkins with all security tools pre-installed:
#   Docker CLI + Compose, Gitleaks, Bandit, Semgrep, Trivy
#  (OWASP ZAP runs as its own container during the DAST stage)
# =====================================================================
FROM jenkins/jenkins:lts-jdk21

USER root

# Docker CLI + compose plugin (talks to Docker Desktop through the mounted socket)
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl gnupg python3 python3-venv \
 && install -m 0755 -d /etc/apt/keyrings \
 && curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc \
 && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo $VERSION_CODENAME) stable" \
      > /etc/apt/sources.list.d/docker.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends docker-ce-cli docker-compose-plugin \
 && rm -rf /var/lib/apt/lists/*

# Secret scanner: Gitleaks
ARG GITLEAKS_VERSION=8.18.4
RUN curl -fsSL "https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}/gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz" \
      | tar -xz -C /usr/local/bin gitleaks

# Container image scanner: Trivy (official apt repo, so its CVE database format always matches)
RUN curl -fsSL https://aquasecurity.github.io/trivy-repo/deb/public.key | gpg --dearmor -o /usr/share/keyrings/trivy.gpg \
 && echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" \
      > /etc/apt/sources.list.d/trivy.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends trivy \
 && rm -rf /var/lib/apt/lists/*

# SAST scanners: Bandit (Python) + Semgrep (multi-language)
RUN python3 -m venv /opt/scanners \
 && /opt/scanners/bin/pip install --no-cache-dir bandit==1.9.4 semgrep==1.180.0
ENV PATH="/opt/scanners/bin:${PATH}"

# Allow Jenkins to clone the project folder mounted at /project
RUN git config --system --add safe.directory '*'

# Plugins + configuration-as-code (no setup wizard, job is created automatically)
COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt
COPY casc.yaml /usr/share/jenkins/casc.yaml
ENV CASC_JENKINS_CONFIG=/usr/share/jenkins/casc.yaml
