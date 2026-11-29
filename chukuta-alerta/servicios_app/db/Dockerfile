FROM postgres:16-alpine
COPY 01_schema.sql /docker-entrypoint-initdb.d/01_schema.sql
COPY 02_datos.sql /docker-entrypoint-initdb.d/02_datos.sql
