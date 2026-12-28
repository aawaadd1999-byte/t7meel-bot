#!/bin/sh
set -e
if [ -f /opt/bgutil/server/build/main.js ] && command -v node >/dev/null 2>&1; then
  ( cd /opt/bgutil/server && node build/main.js > /tmp/pot.log 2>&1 & ) || true
  sleep 3
fi
exec python3 /app/bot.py
