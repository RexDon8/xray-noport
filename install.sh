#!/usr/bin/env bash
# xray-noport installer: Xray-core only, VMess+VLESS+Trojan WS behind Nginx.
# Usage: DOMAIN=your.domain.example ./install.sh
set -euo pipefail

DOMAIN="${DOMAIN:?Set DOMAIN=your.domain.example}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
XRAY_VERSION="${XRAY_VERSION:-v26.11.9}"

[ "$(id -u)" = "0" ] || { echo "Run as root"; exit 1; }

apt-get update
apt-get install -y unzip ca-certificates curl nginx openssl

# --- Xray-core (official release, checksum verified) ---
cd /tmp
curl -fsSL -o xray.zip \
  "https://github.com/XTLS/Xray-core/releases/download/${XRAY_VERSION}/Xray-linux-64.zip"
curl -fsSL -o xray.zip.dgst \
  "https://github.com/XTLS/Xray-core/releases/download/${XRAY_VERSION}/Xray-linux-64.zip.dgst"
grep -i "SHA2-256" xray.zip.dgst | awk '{print $2"  xray.zip"}' | sha256sum -c -
unzip -o xray.zip xray geoip.dat geosite.dat
install -m755 xray /usr/local/bin/xray
mkdir -p /usr/local/share/xray /usr/local/etc/xray /var/log/xray
install -m644 geoip.dat geosite.dat /usr/local/share/xray/

# --- Credentials (fresh per install) ---
UUID="$(cat /proc/sys/kernel/random/uuid)"
TROJAN_PASSWORD="$(openssl rand -hex 16)"
printf 'UUID=%s\nTROJAN_PASSWORD=%s\n' "$UUID" "$TROJAN_PASSWORD" > /root/xray-credentials.txt
chmod 600 /root/xray-credentials.txt

# --- Xray config ---
sed -e "s/__UUID__/${UUID}/g" -e "s/__TROJAN_PASSWORD__/${TROJAN_PASSWORD}/g" \
  "$SCRIPT_DIR/templates/xray-config.json" > /usr/local/etc/xray/config.json
chmod 600 /usr/local/etc/xray/config.json
/usr/local/bin/xray run -test -config /usr/local/etc/xray/config.json

# --- Nginx ---
cp /etc/nginx/sites-enabled/default /root/nginx-default.bak 2>/dev/null || true
cp "$SCRIPT_DIR/templates/nginx-default" /etc/nginx/sites-enabled/default
nginx -t && (nginx -s reload || nginx)

# --- cloudflared ---
if ! command -v cloudflared >/dev/null; then
  curl -fsSL -o /usr/local/bin/cloudflared \
    https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64
  chmod +x /usr/local/bin/cloudflared
fi

# --- Start scripts (no systemd assumed) ---
cp "$SCRIPT_DIR/templates/start-xray.sh" /root/start-xray.sh
cp "$SCRIPT_DIR/templates/start-cloudflared.sh" /root/start-cloudflared.sh
chmod +x /root/start-xray.sh /root/start-cloudflared.sh
grep -q start-xray.sh /root/.bashrc || echo '/root/start-xray.sh >/dev/null 2>&1' >> /root/.bashrc
grep -q start-cloudflared.sh /root/.bashrc || echo '/root/start-cloudflared.sh >/dev/null 2>&1' >> /root/.bashrc
/root/start-xray.sh

# --- Client links ---
VMESS_JSON=$(printf '{"v":"2","ps":"VMess-WS","add":"%s","port":"443","id":"%s","aid":"0","scy":"auto","net":"ws","type":"none","host":"%s","path":"/vmess","tls":"tls","sni":"%s","alpn":"http/1.1","fp":"chrome"}' \
  "$DOMAIN" "$UUID" "$DOMAIN" "$DOMAIN")
{
  echo "vmess://$(printf '%s' "$VMESS_JSON" | base64 -w0)"
  echo "vless://${UUID}@${DOMAIN}:443?encryption=none&security=tls&sni=${DOMAIN}&alpn=http%2F1.1&fp=chrome&type=ws&host=${DOMAIN}&path=%2Fvless#VLESS-WS"
  echo "trojan://${TROJAN_PASSWORD}@${DOMAIN}:443?security=tls&sni=${DOMAIN}&alpn=http%2F1.1&fp=chrome&type=ws&host=${DOMAIN}&path=%2Ftrojan#Trojan-WS"
} > /root/xray-links.txt
chmod 600 /root/xray-links.txt

echo "Done. Links in /root/xray-links.txt"
echo "Next: cloudflared tunnel login / create / route dns ${DOMAIN},"
echo "write /root/.cloudflared/config.yml, then /root/start-cloudflared.sh"
