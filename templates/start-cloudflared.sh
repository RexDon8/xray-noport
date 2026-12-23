#!/usr/bin/env bash
if pgrep -f "cloudflared tunnel" >/dev/null; then
  echo "cloudflared already running"
else
  nohup cloudflared tunnel --config /root/.cloudflared/config.yml run \
    >> /var/log/cloudflared-tunnel.log 2>&1 &
  echo "cloudflared started (pid $!)"
fi
