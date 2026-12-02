#!/usr/bin/env bash
# 在 MySQL 初始化阶段显式创建纯只读账号 demo_ro（从未拥有任何写权限）
set -euo pipefail

if [[ -z "${SAFEDB_DEMO_RO_PASSWORD:-}" ]]; then
  echo "SAFEDB_DEMO_RO_PASSWORD is required" >&2
  exit 1
fi

# 仅支持安全随机十六进制/常规口令；转义单引号防止 SQL 语法异常
ESCAPED_PW="${SAFEDB_DEMO_RO_PASSWORD//\'/\'\'}"

MYSQL_PWD="${MYSQL_ROOT_PASSWORD}" mysql -u root <<-SQL
CREATE USER IF NOT EXISTS 'demo_ro'@'%' IDENTIFIED BY '${ESCAPED_PW}';
CREATE USER IF NOT EXISTS 'demo_ro'@'localhost' IDENTIFIED BY '${ESCAPED_PW}';
GRANT SELECT ON safedb_demo.* TO 'demo_ro'@'%';
GRANT SELECT ON safedb_demo.* TO 'demo_ro'@'localhost';
FLUSH PRIVILEGES;
SQL
