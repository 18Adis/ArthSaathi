#!/bin/sh
set -eu
psql --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -v ON_ERROR_STOP=1 --set=app_password="$APP_DB_PASSWORD" <<'SQL'
CREATE ROLE arthsaathi_app LOGIN PASSWORD :'app_password';
ALTER DATABASE arthsaathi OWNER TO arthsaathi_app;
ALTER SCHEMA public OWNER TO arthsaathi_app;
SQL
