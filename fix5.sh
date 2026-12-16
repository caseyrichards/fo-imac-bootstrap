#!/bin/bash
# Fo fix 5: the code looks for the key at ~/.agents-server/.keys/fo-shell.key; stage it there (never print it)
exec 2>&1
echo "== fix5 $(date)"
echo "== check where the build staged the key"
ls -la ~/agents-server/.keys 2>&1
echo "== stage key where the code looks"
mkdir -p "$HOME/.agents-server/.keys"
if [ -f "$HOME/agents-server/.keys/fo-shell.key" ]; then
  cp "$HOME/agents-server/.keys/fo-shell.key" "$HOME/.agents-server/.keys/fo-shell.key"
  echo "copied the build's key"
else
  ( umask 077; head -c 32 /dev/urandom | base64 | tr -d '=+/\n' | head -c 40 > "$HOME/.agents-server/.keys/fo-shell.key" )
  echo "generated a fresh key"
fi
chmod 600 "$HOME/.agents-server/.keys/fo-shell.key"
ls -la "$HOME/.agents-server/.keys"
echo "== restart job"
launchctl bootout gui/$(id -u)/com.fo.agents-server 2>/dev/null
launchctl bootstrap gui/$(id -u) "$HOME/Library/LaunchAgents/com.fo.agents-server.plist" 2>&1
sleep 5
echo "== job state"
launchctl print gui/$(id -u)/com.fo.agents-server 2>&1 | grep -E 'state =|last exit|pid =' | head -6
echo "== log tail"
tail -5 ~/agents-server/logs/server.log
echo "== err tail"
tail -3 ~/agents-server/logs/server.err.log
echo "== local probe"
curl -s -o /dev/null -m 5 -w "local8767:%{http_code}\n" http://127.0.0.1:8767/mcp
echo "== done"
