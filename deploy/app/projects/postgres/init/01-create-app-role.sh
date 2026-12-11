#!/bin/sh
set -eu

app_password="$(cat /run/secrets/postgres_app_password)"
POSTGRES_APP_PASSWORD="$app_password" psql \
  --username "$POSTGRES_USER" \
  --dbname "$POSTGRES_DB" \
  --set ON_ERROR_STOP=1 <<'SQL'
\getenv app_password POSTGRES_APP_PASSWORD
SELECT format('CREATE ROLE sailadmin LOGIN PASSWORD %L', :'app_password') \gexec
ALTER DATABASE sail_admin OWNER TO sailadmin;
ALTER SCHEMA public OWNER TO sailadmin;
SQL
unset app_password
