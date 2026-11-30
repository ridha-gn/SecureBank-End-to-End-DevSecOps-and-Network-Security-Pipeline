# Frontend container: nginx that runs as a non-root user
FROM nginxinc/nginx-unprivileged:alpine
# Patch OS packages (fixes CVEs found by Trivy in the base image), then drop back to non-root
USER root
RUN apk upgrade --no-cache
USER 101
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY html/ /usr/share/nginx/html/
EXPOSE 8080
