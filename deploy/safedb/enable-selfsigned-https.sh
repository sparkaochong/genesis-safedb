#!/usr/bin/env bash
# 为内网私有化部署生成自签 TLS 证书与 Nginx HTTPS 反代片段（解决内网纯 HTTP 下浏览器 WebCrypto 限制与安全漏扫）
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOST="${1:-safedb.local}"
OUT_DIR="${SCRIPT_DIR}/tls"
mkdir -p "$OUT_DIR"
chmod 700 "$OUT_DIR"

if ! command -v openssl >/dev/null 2>&1; then
  echo "缺少 openssl，请先安装 openssl" >&2
  exit 1
fi

SAN="DNS:${HOST},DNS:localhost,IP:127.0.0.1"
if [[ "$HOST" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  SAN="IP:${HOST},DNS:localhost,IP:127.0.0.1"
fi

openssl req -x509 -nodes -days 825 -newkey rsa:2048 \
  -keyout "${OUT_DIR}/privkey.pem" \
  -out "${OUT_DIR}/fullchain.pem" \
  -subj "/CN=${HOST}/O=Genesis SafeDB Internal" \
  -addext "subjectAltName=${SAN}" >/dev/null 2>&1

chmod 600 "${OUT_DIR}/privkey.pem"
chmod 644 "${OUT_DIR}/fullchain.pem"

cat > "${OUT_DIR}/nginx-https-proxy.conf" <<CONF
# 可直接挂入宿主 Nginx / Caddy 或企业网关，将 443 转发至 SafeDB 18080
server {
    listen 443 ssl http2;
    server_name ${HOST};

    ssl_certificate     ${OUT_DIR}/fullchain.pem;
    ssl_certificate_key ${OUT_DIR}/privkey.pem;
    ssl_protocols       TLSv1.2 TLSv1.3;

    add_header X-Content-Type-Options nosniff always;
    add_header X-Frame-Options DENY always;

    location / {
        proxy_pass http://127.0.0.1:18080;
        proxy_http_version 1.1;
        proxy_set_header Host \$http_host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$remote_addr;
        proxy_set_header X-Forwarded-Proto https;
        proxy_buffering off;
    }
}
CONF

echo "✓ 已生成内网自签 TLS 证书与反代模板："
echo "  证书：${OUT_DIR}/fullchain.pem"
echo "  私钥：${OUT_DIR}/privkey.pem (0600)"
echo "  Nginx 反代配置：${OUT_DIR}/nginx-https-proxy.conf"
echo "提示：开启 HTTPS 后请同步在 .env 设置 GENESIS_CORS_ORIGINS=https://${HOST}"
