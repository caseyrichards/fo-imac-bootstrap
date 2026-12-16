#!/bin/bash
# Fo read-only diagnostic for the iMac agents-server job
exec 2>&1
echo "== diag $(date)"
echo "== launchctl print"
launchctl print gui/$(id -u)/com.fo.agents-server 2>&1 | tail -22
echo "== agents-server tree"
ls -la ~/agents-server 2>&1
echo "-- logs"
ls -la ~/agents-server/logs 2>&1
echo "-- venv python"
ls -la ~/agents-server/venv/bin/python 2>&1
echo "== plist"
plutil -p ~/Library/LaunchAgents/com.fo.agents-server.plist 2>&1
echo "== server.err tail"
tail -30 ~/agents-server/logs/server.err.log 2>&1
echo "== server.log tail"
tail -10 ~/agents-server/logs/server.log 2>&1
echo "== python import check"
cd ~/agents-server && ./venv/bin/python -c 'import sys; print(sys.version.split()[0]); import mcp; import uvicorn; print("mcp+uvicorn import ok")' 2>&1 | tail -6
echo "== mini hop"
ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new -i ~/.ssh/fo_to_mini caseyrichards@macmini 'echo MINI-OK' 2>&1 | tail -1
echo "== done"
