#!/usr/bin/env bash
if pgrep -f "xray run -c /usr/local/etc/xray" >/dev/null; then
  echo "xray already running"
else
  nohup /usr/local/bin/xray run -c /usr/local/etc/xray/config.json \
    >> /var/log/xray/xray.log 2>&1 &
  echo "xray started (pid $!)"
fi
