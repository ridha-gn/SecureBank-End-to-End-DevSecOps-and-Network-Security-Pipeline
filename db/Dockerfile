# Database container: PostgreSQL with the schema baked in
FROM postgres:16-alpine
# Patch OS packages (CVE fixes found by Trivy)
# + replace 'gosu' (Go binary with an outdated stdlib, CRITICAL CVE in Trivy)
#   by Alpine's 'su-exec', a drop-in replacement written in C
RUN apk upgrade --no-cache \
 && apk add --no-cache su-exec \
 && rm /usr/local/bin/gosu \
 && ln -s /sbin/su-exec /usr/bin/gosu
COPY init.sql /docker-entrypoint-initdb.d/01-init.sql
HEALTHCHECK --interval=5s --timeout=3s --retries=10 \
  CMD pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" || exit 1
