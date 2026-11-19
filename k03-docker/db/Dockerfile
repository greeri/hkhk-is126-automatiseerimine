ARG HUB=docker.io/library
FROM ${HUB}/mariadb:11.4
COPY db/schema.sql /docker-entrypoint-initdb.d/01-schema.sql
COPY db/seed.sql /docker-entrypoint-initdb.d/02-seed.sql