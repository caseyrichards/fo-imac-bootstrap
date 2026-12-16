exec > >(tee -a /tmp/fo-build.log) 2>&1
echo "== build $(date)"
uname -m; sw_vers -productVersion
echo "== net"; curl -sI -m 6 https://pypi.org | head -1
mkdir -p ~/agents-server/.keys ~/agents-server/logs; cd ~/agents-server
echo "== uv"
[ -x "$HOME/.local/bin/uv" ] || curl -LsSf https://astral.sh/uv/install.sh | sh
~/.local/bin/uv venv venv --python 3.12 2>&1 | tail -1
~/.local/bin/uv pip install --python venv/bin/python mcp uvicorn 2>&1 | tail -2
echo "== key"
[ -s .keys/fo-shell.key ] || { umask 077; /usr/bin/openssl rand -hex 32 > .keys/fo-shell.key; }
chmod 600 .keys/fo-shell.key; echo "key staged (not printed)"
echo "== code"
cat > shell_server.py <<'PY'
from mcp.server.fastmcp import FastMCP
import subprocess, json, datetime, pathlib, os, uvicorn
KEY = open(os.path.expanduser("~/.agents-server/.keys/fo-shell.key")).read().strip()
mcp = FastMCP("fo-shell")

@mcp.tool()
def run(command: str, timeout_seconds: int = 180) -> dict:
    """Run a zsh command on this Mac as caseyrichards; returns exit code, stdout, stderr."""
    started = datetime.datetime.now().isoformat()
    try:
        p = subprocess.run(["/bin/zsh", "-c", command], capture_output=True, text=True, timeout=timeout_seconds)
        result = {"exit_code": p.returncode, "stdout": p.stdout[-20000:], "stderr": p.stderr[-8000:]}
    except subprocess.TimeoutExpired:
        result = {"exit_code": 124, "stdout": "", "stderr": "timed out after %ss" % timeout_seconds}
    except Exception as e:
        result = {"exit_code": -1, "stdout": "", "stderr": repr(e)}
    a = pathlib.Path.home() / "Library/Logs/fo-shell-audit.jsonl"
    with open(a, "a") as f:
        f.write(json.dumps({"t": started, "cmd": command[:400], "exit": result["exit_code"]}) + "\n")
    return result

class Gate:
    def __init__(self, app): self.app = app
    async def __call__(self, scope, receive, send):
        if scope["type"] == "http":
            h = dict(scope.get("headers") or [])
            if h.get(b"authorization", b"").decode("latin-1") != "Bearer " + KEY:
                await send({"type": "http.response.start", "status": 401, "headers": [(b"content-type", b"text/plain")]})
                await send({"type": "http.response.body", "body": b"unauthorized"})
                return
        await self.app(scope, receive, send)

uvicorn.run(Gate(mcp.streamable_http_app()), host="127.0.0.1", port=8767, log_level="warning")
PY
cat > com.fo.agents-server.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>com.fo.agents-server</string>
<key>ProgramArguments</key><array>
<string>/Users/caseyrichards/agents-server/venv/bin/python</string>
<string>/Users/caseyrichards/agents-server/shell_server.py</string>
</array>
<key>RunAtLoad</key><true/>
<key>KeepAlive</key><true/>
<key>WorkingDirectory</key><string>/Users/caseyrichards/agents-server</string>
<key>StandardOutPath</key><string>/Users/caseyrichards/agents-server/logs/server.log</string>
<key>StandardErrorPath</key><string>/Users/caseyrichards/agents-server/logs/server.err.log</string>
</dict></plist>
PLIST
echo "== launchd"
launchctl bootout gui/$(id -u)/com.fo.agents-server 2>/dev/null
launchctl bootstrap gui/$(id -u) ~/agents-server/com.fo.agents-server.plist && echo bootstrapped
sleep 3
launchctl list | grep fo.agents || echo "launchd: NOT LISTED"
echo "== health"
curl -s -m 5 -o /dev/null -w "nokey:%{http_code}\n" http://127.0.0.1:8767/mcp
K=$(cat .keys/fo-shell.key)
curl -s -m 5 -o /dev/null -w "withkey:%{http_code}\n" -H "Authorization: Bearer $K" http://127.0.0.1:8767/mcp
echo "== funnel"
TS=/Applications/Tailscale.app/Contents/MacOS/Tailscale
$TS funnel --bg 127.0.0.1:8767 2>&1 | tail -4
$TS serve status 2>&1 | head -6
echo "== screensharing (imac)"
launchctl print-disabled system 2>/dev/null | grep -i screensharing
launchctl list 2>/dev/null | grep -i com.apple.screensharing | head -2
echo "== osascript self-test"
osascript -e 'tell application "System Events" to get name of first process whose frontmost is true' 2>&1 | head -2
echo "== screencapture self-test"
screencapture -x /tmp/fo_probe.png 2>/dev/null; ls -la /tmp/fo_probe.png 2>/dev/null
echo "== mini key"
[ -f ~/.ssh/fo_to_mini ] || ssh-keygen -t ed25519 -N "" -f ~/.ssh/fo_to_mini -C fo-from-imac >/dev/null 2>&1
cat ~/.ssh/fo_to_mini.pub
echo "== mini ssh attempts"
ssh -o ConnectTimeout=6 -o BatchMode=yes caseyrichards@macmini 'echo MINI-DEFAULT-OK' 2>&1 | tail -1
ssh -o ConnectTimeout=6 -o BatchMode=yes -i ~/.ssh/fo_to_mini caseyrichards@macmini 'echo MINI-OK' 2>&1 | tail -1
echo "== done"
