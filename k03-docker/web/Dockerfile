# web01 image (praktikum 2.4): ametlik Nginx ja starteri nginx.conf mallina.
# See on mall: täida TODO-read. Ehituskontekst on kaust web/.
ARG HUB=docker.io/library
FROM ${HUB}/nginx:1.30-alpine
ENV NGINX_ENTRYPOINT_LOCAL_RESOLVERS=1
COPY nginx.conf /etc/nginx/templates/default.conf.template
HEALTHCHECK --interval=10s --timeout=3s --start-period=10s --retries=3 \
  CMD wget -qO- http://127.0.0.1/health || exit 1
