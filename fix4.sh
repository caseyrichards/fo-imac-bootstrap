#!/bin/bash
# Fo fix 4: mcp 2.x removed the v1 FastMCP API the server code speaks; pin mcp<2 as the error message advises
exec 2>&1
echo "== fix4 $(date)"
V="$HOME/agents-server/venv/bin/python"
UV="$HOME/.local/bin/uv"; command -v uv >/dev/null && UV="$(command -v uv)"
echo "== pin mcp<2"
"$UV" pip install --python "$V" "mcp<2" 2>&1 | tail -4
echo "== import check (v1 API)"
"$V" -c 'from mcp.server.fastmcp import FastMCP; import uvicorn; print("v1 fastmcp ok")' 2>&1 | tail -3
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
