#!/bin/bash
# Fo fix 1: install mcp+uvicorn into the agents-server venv, make the job reboot-proof, restart
exec 2>&1
echo "== fix1 $(date)"
cd ~/agents-server
UV="$(command -v uv || true)"; [ -z "$UV" ] && UV="$HOME/.local/bin/uv"
echo "uv: $UV"; "$UV" --version
echo "== install mcp+uvicorn into the venv (explicit --python)"
"$UV" pip install --python "$HOME/agents-server/venv/bin/python" mcp uvicorn 2>&1 | tail -4
echo "== import check"
"$HOME/agents-server/venv/bin/python" -c 'import mcp, uvicorn; print("import ok")' 2>&1 | tail -3
echo "== server config (port/host lines)"
grep -nE "port|host|run\(" ~/agents-server/shell_server.py | head -8
echo "== copy plist to standard LaunchAgents (reboot-proof)"
mkdir -p "$HOME/Library/LaunchAgents"
cp ~/agents-server/com.fo.agents-server.plist "$HOME/Library/LaunchAgents/" && echo plist copied
echo "== restart job"
launchctl bootout gui/$(id -u)/com.fo.agents-server 2>/dev/null; launchctl bootstrap gui/$(id -u) "$HOME/Library/LaunchAgents/com.fo.agents-server.plist" 2>&1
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
