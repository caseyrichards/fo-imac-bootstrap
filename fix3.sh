#!/bin/bash
# Fo fix 3: the plist was never copied to the standard folder, so bootstrap had nothing to load
exec 2>&1
echo "== fix3 $(date)"
mkdir -p "$HOME/Library/LaunchAgents"
cp ~/agents-server/com.fo.agents-server.plist "$HOME/Library/LaunchAgents/" && echo "plist copied"
echo "== lint"
plutil -lint "$HOME/Library/LaunchAgents/com.fo.agents-server.plist"
echo "== load"
launchctl bootout gui/$(id -u)/com.fo.agents-server 2>/dev/null
launchctl bootstrap gui/$(id -u) "$HOME/Library/LaunchAgents/com.fo.agents-server.plist" 2>&1
sleep 4
echo "== job state"
launchctl print gui/$(id -u)/com.fo.agents-server 2>&1 | grep -E 'state =|last exit|pid =' | head -6
echo "== log tail"
tail -5 ~/agents-server/logs/server.log
echo "== err tail"
tail -5 ~/agents-server/logs/server.err.log
echo "== local probe"
curl -s -o /dev/null -m 5 -w "local8767:%{http_code}\n" http://127.0.0.1:8767/mcp
echo "== done"
