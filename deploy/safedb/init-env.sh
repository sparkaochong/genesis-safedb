#!/usr/bin/env bash
# Genesis SafeDB MCP — 环境前置体检 + 安全随机 .env 生成（零明文回显、600 权限、保护主密钥）
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE="${SCRIPT_DIR}/.env.safedb.example"
TARGET="${SCRIPT_DIR}/.env"
FORCE=false
SKIP_PREFLIGHT=false

for arg in "$@"; do
  case "$arg" in
    --force) FORCE=true ;;
    --skip-preflight) SKIP_PREFLIGHT=true ;;
    -h|--help)
      echo "用法: $0 [--force] [--skip-preflight]"
      echo "  1. 前置体检：检查 Docker / Compose 版本、宿主机内存与端口冲突。"
      echo "  2. 在 deploy/safedb/ 下生成带随机强密钥的 .env（chmod 600，不向终端回显口令）。"
      echo "  若 .env 已存在默认中止以保护 GENESIS_CREDENTIAL_KEY；传 --force 可显式覆盖。"
      exit 0
      ;;
    *)
      echo "未知参数: $arg" >&2
      exit 2
      ;;
  esac
done

preflight_check() {
  echo "── SafeDB 环境前置体检 ──"
  if command -v docker >/dev/null 2>&1; then
    local dv
    dv="$(docker version --format '{{.Server.Version}}' 2>/dev/null || echo 'unreachable')"
    echo "  Docker Engine: ${dv}"
    if docker compose version >/dev/null 2>&1; then
      echo "  Docker Compose: $(docker compose version --short 2>/dev/null || echo 'ok')"
    else
      echo "  ⚠ 未检测到 docker compose v2 插件（需要 Compose >= 2.20）" >&2
    fi
  else
    echo "  ⚠ 当前环境未安装 docker 命令（稍后在目标 Linux 服务器运行即可）"
  fi

  if [[ -r /proc/meminfo ]]; then
    local mem_mb
    mem_mb="$(awk '/MemTotal:/ {printf "%d", $2/1024}' /proc/meminfo)"
    if (( mem_mb < 3500 )); then
      echo "  ⚠ 宿主机总内存 ${mem_mb} MB，低于推荐下限 4096 MB（SafeDB 最低 2C4G，推荐 4C8G）" >&2
    else
      echo "  宿主机内存: ${mem_mb} MB ✓"
    fi
  fi

  local port="${SAFEDB_HTTP_PORT:-18080}"
  if command -v ss >/dev/null 2>&1 && ss -ltn 2>/dev/null | awk '{print $4}' | grep -qE "[:.]${port}$"; then
    echo "  ⚠ 端口 ${port} 已被占用，请在 .env 中修改 SAFEDB_HTTP_PORT" >&2
  elif command -v lsof >/dev/null 2>&1 && lsof -iTCP:"${port}" -sTCP:LISTEN >/dev/null 2>&1; then
    echo "  ⚠ 端口 ${port} 已被占用，请在 .env 中修改 SAFEDB_HTTP_PORT" >&2
  else
    echo "  默认端口 ${port}: 可用 ✓"
  fi
}

if [[ "$SKIP_PREFLIGHT" != "true" ]]; then
  preflight_check
fi

if [[ ! -f "$TEMPLATE" ]]; then
  echo "缺少模板文件: $TEMPLATE" >&2
  exit 1
fi

if [[ -f "$TARGET" && "$FORCE" != "true" ]]; then
  echo "已存在 $TARGET，默认拒绝覆盖（防止丢失 GENESIS_CREDENTIAL_KEY 导致已有数据源口令无法解密）。" >&2
  echo "如确认重建全新空库，请备份旧 .env 后执行: $0 --force" >&2
  exit 1
fi

gen_hex() {
  local bytes="$1"
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -hex "$bytes"
  elif command -v python3 >/dev/null 2>&1; then
    python3 -c "import secrets; print(secrets.token_hex(${bytes}))"
  else
    od -An -tx1 -N "$bytes" /dev/urandom | tr -d ' \n'
    echo
  fi
}

MYSQL_ROOT_PW="$(gen_hex 24)"
MYSQL_PW="$(gen_hex 24)"
REDIS_PW="$(gen_hex 24)"
JWT_KEY="$(gen_hex 32)"
CRED_KEY="$(gen_hex 32)"
ADMIN_PW="$(gen_hex 18)"
DEMO_ROOT_PW="$(gen_hex 20)"
DEMO_RO_PW="$(gen_hex 20)"
DEMO_PG_ROOT_PW="$(gen_hex 20)"
DEMO_PG_RO_PW="$(gen_hex 20)"

umask 077
TMP_FILE="${TARGET}.tmp.$$"
trap 'rm -f "$TMP_FILE"' EXIT

sed \
  -e "s|^SAFEDB_MYSQL_ROOT_PASSWORD=.*|SAFEDB_MYSQL_ROOT_PASSWORD=${MYSQL_ROOT_PW}|" \
  -e "s|^SAFEDB_MYSQL_PASSWORD=.*|SAFEDB_MYSQL_PASSWORD=${MYSQL_PW}|" \
  -e "s|^SAFEDB_REDIS_PASSWORD=.*|SAFEDB_REDIS_PASSWORD=${REDIS_PW}|" \
  -e "s|^JWT_SECRET=.*|JWT_SECRET=${JWT_KEY}|" \
  -e "s|^GENESIS_CREDENTIAL_KEY=.*|GENESIS_CREDENTIAL_KEY=${CRED_KEY}|" \
  -e "s|^GENESIS_BOOTSTRAP_ADMIN_PASSWORD=.*|GENESIS_BOOTSTRAP_ADMIN_PASSWORD=${ADMIN_PW}|" \
  -e "s|^SAFEDB_DEMO_DB_ROOT_PASSWORD=.*|SAFEDB_DEMO_DB_ROOT_PASSWORD=${DEMO_ROOT_PW}|" \
  -e "s|^SAFEDB_DEMO_DB_PASSWORD=.*|SAFEDB_DEMO_DB_PASSWORD=${DEMO_RO_PW}|" \
  -e "s|^SAFEDB_DEMO_PG_ROOT_PASSWORD=.*|SAFEDB_DEMO_PG_ROOT_PASSWORD=${DEMO_PG_ROOT_PW}|" \
  -e "s|^SAFEDB_DEMO_PG_PASSWORD=.*|SAFEDB_DEMO_PG_PASSWORD=${DEMO_PG_RO_PW}|" \
  "$TEMPLATE" > "$TMP_FILE"

chmod 600 "$TMP_FILE"
mv "$TMP_FILE" "$TARGET"
trap - EXIT

echo "✓ 已生成 ${TARGET}（权限 600，未回显任何密钥明文）。"
echo ""
echo "【重要恢复提示】请立即将 .env 中的 GENESIS_CREDENTIAL_KEY 离线备份至企业密码库（如 Bitwarden）。"
echo "  丢失该主密钥将导致元库中 AES-256-GCM 加密保存的数据源口令无法解密。"
echo ""
echo "下一步："
echo "  1. 仅启动 SafeDB：docker compose -f ${SCRIPT_DIR}/docker-compose.safedb.yml up -d"
echo "  2. 叠加 MySQL 8 + PG 16 零风险演练库："
echo "     docker compose -f ${SCRIPT_DIR}/docker-compose.safedb.yml -f ${SCRIPT_DIR}/docker-compose.safedb.demo.yml -f ${SCRIPT_DIR}/docker-compose.safedb.demo-pg.yml up -d"
echo "  3. 打开控制台：http://localhost:18080/safedb（可自助注册，或用 .env 中 admin 初始密码登录并立即改密）"
echo "  4. 若需内网 HTTPS，可执行：${SCRIPT_DIR}/enable-selfsigned-https.sh <内网域名或IP>"
