# Database container: PostgreSQL with the schema baked in
FROM postgres:16-alpine
# Patch OS packages (CVE fixes found by Trivy)
RUN apk upgrade --no-cache
COPY init.sql /docker-entrypoint-initdb.d/01-init.sql
HEALTHCHECK --interval=5s --timeout=3s --retries=10 \
  CMD pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" || exit 1
