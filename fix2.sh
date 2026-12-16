#!/bin/bash
# Fo fix 2: cryptography has no prebuilt wheel for this Intel mac, pin an older one that does
exec 2>&1
echo "== fix2 $(date)"
V="$HOME/agents-server/venv/bin/python"
UV="$HOME/.local/bin/uv"; command -v uv >/dev/null && UV="$(command -v uv)"
echo "uv: $UV ($("$UV" --version 2>&1))"
echo "== install older cryptography (prebuilt wheel)"
"$UV" pip install --python "$V" "cryptography<44" 2>&1 | tail -3
if ! "$V" -c 'import cryptography' 2>/dev/null; then
  echo "== fallback: cryptography 43.0.3"
  "$UV" pip install --python "$V" "cryptography==43.0.3" 2>&1 | tail -3
fi
echo "== now mcp + uvicorn"
"$UV" pip install --python "$V" mcp uvicorn 2>&1 | tail -4
echo "== import check"
"$V" -c 'import mcp, uvicorn, cryptography; print("import ok, cryptography", cryptography.__version__)' 2>&1 | tail -3
echo "== restart job"
launchctl bootout gui/$(id -u)/com.fo.agents-server 2>/dev/null
launchctl bootstrap gui/$(id -u) "$HOME/Library/LaunchAgents/com.fo.agents-server.plist" 2>&1
sleep 4
echo "== job state"
launchctl print gui/$(id -u)/com.fo.agents-server 2>&1 | grep -E 'state =|last exit|pid =' | head -6
echo "== err tail"
tail -4 ~/agents-server/logs/server.err.log
echo "== log tail"
tail -4 ~/agents-server/logs/server.log
echo "== local probe"
curl -s -o /dev/null -m 5 -w "local8767:%{http_code}\n" http://127.0.0.1:8767/mcp
echo "== done"
