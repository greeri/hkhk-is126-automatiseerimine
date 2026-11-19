# db01 image (praktikum 2.2): ametlik MariaDB, millele lisanduvad skeem ja näidisandmed.
# See on mall: täida TODO-read. Ehituskontekst on repositooriumi juur (..).
ARG HUB=docker.io/library
FROM ${HUB}/mariadb:11.4
COPY db/schema.sql /docker-entrypoint-initdb.d/01-schema.sql
COPY db/seed.sql /docker-entrypoint-initdb.d/02-seed.sql
