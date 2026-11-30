# =====================================================================
#  FIREWALL / GATEWAY  ("next-gen firewall" layer of the demo)
#   - TLS termination  -> the only door is HTTPS (443); HTTP 80 redirects
#   - WAF              -> ModSecurity + OWASP Core Rule Set blocks attacks
#                         (SQL injection, XSS, path traversal, scanners...)
#   - Single entry     -> frontend/backend/db are on private networks
# =====================================================================

# Stage 1: create a self-signed TLS certificate (demo only - use a real CA in production)
FROM alpine:3.20 AS certs
RUN apk add --no-cache openssl \
 && mkdir /certs \
 && openssl req -x509 -nodes -newkey rsa:2048 -days 365 \
      -keyout /certs/server.key -out /certs/server.crt \
      -subj "/CN=localhost/O=DevSecOps Demo" \
      -addext "subjectAltName=DNS:localhost,DNS:firewall,IP:127.0.0.1" \
 && chmod 644 /certs/server.key /certs/server.crt

# Stage 2: nginx + ModSecurity + OWASP CRS (official image, runs as non-root)
FROM owasp/modsecurity-crs:nginx-alpine
# Patch OS packages (CVE fixes), then drop back to the non-root nginx user
USER root
RUN apk upgrade --no-cache
USER nginx
COPY --from=certs /certs/ /etc/nginx/certs/

ENV BACKEND=http://frontend:8080 \
    PORT=8080 \
    SSL_PORT=8443 \
    SSL_CERT_FILE=/etc/nginx/certs/server.crt \
    SSL_CERT_KEY_FILE=/etc/nginx/certs/server.key \
    NGINX_ALWAYS_TLS_REDIRECT=on \
    SSL_REDIRECT_PORT=443 \
    MODSEC_RULE_ENGINE=On \
    PARANOIA=1 \
    BLOCKING_PARANOIA=1 \
    ANOMALY_INBOUND=5 \
    ANOMALY_OUTBOUND=4
