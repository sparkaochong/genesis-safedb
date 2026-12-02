#!/usr/bin/env bash
# 在 PostgreSQL 16 初始化阶段显式创建数据库级纯只读角色 demo_ro（从未拥有写权限）
set -euo pipefail

if [[ -z "${SAFEDB_DEMO_PG_RO_PASSWORD:-}" ]]; then
  echo "SAFEDB_DEMO_PG_RO_PASSWORD is required" >&2
  exit 1
fi

ESCAPED_PW="${SAFEDB_DEMO_PG_RO_PASSWORD//\'/\'\'}"

psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname "${POSTGRES_DB}" <<-SQL
DO \$\$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'demo_ro') THEN
    CREATE ROLE demo_ro WITH LOGIN PASSWORD '${ESCAPED_PW}';
  ELSE
    ALTER ROLE demo_ro WITH LOGIN PASSWORD '${ESCAPED_PW}';
  END IF;
END
\$\$;
REVOKE ALL ON DATABASE ${POSTGRES_DB} FROM demo_ro;
GRANT CONNECT ON DATABASE ${POSTGRES_DB} TO demo_ro;
GRANT USAGE ON SCHEMA public TO demo_ro;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO demo_ro;
ALTER ROLE demo_ro SET default_transaction_read_only = on;
ALTER ROLE demo_ro SET statement_timeout = '30s';
SQL
