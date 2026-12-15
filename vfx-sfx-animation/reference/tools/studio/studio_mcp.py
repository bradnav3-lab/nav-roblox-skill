"""Tiny client for Roblox Studio's MCP proxy (StudioMCP, stdio JSON-RPC).

Claude Code sessions here don't get the Studio MCP tools, so this talks to the proxy directly.
  python3 tools/studio_mcp.py list
  python3 tools/studio_mcp.py call <tool> '<json args>'
  python3 tools/studio_mcp.py shot <out.png> x,y,z lookx,looky,lookz   # edit-mode screenshot
  python3 tools/studio_mcp.py luau <file.luau> [Edit|Server|Client]   # execute_luau
"""
import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
try:
    from opencloud import PLACE_ID  # noqa: E402  (the one copy of the place id on the Python side)
except ImportError:  # the game-building opencloud.py keeps the ids in config/roblox.json
    _cfg = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "config", "roblox.json")
    PLACE_ID = json.load(open(_cfg)).get("place_id", 0) if os.path.exists(_cfg) else 0

BIN = "/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"


def studio_id(c):
    """The game's Studio window (its title holds the place id from config/roblox.json)."""
    studios = json.loads(c.call("list_roblox_studios", {}))["studios"]
    for st in studios:
        if PLACE_ID and str(PLACE_ID) in (st["name"] or ""):
            return st["id"]
    if not PLACE_ID and len(studios) == 1:  # no place yet: the one open Studio (a local file)
        return studios[0]["id"]
    if len(studios) == 1 and studios[0]["name"] is None:  # name not reported yet; check game.PlaceId in the script
        return studios[0]["id"]
    if len(studios) == 1 and not studios[0].get("name"):
        return studios[0]["id"]  # after a reconnect Studio sometimes reports no name yet
    raise SystemExit(f"Elementborn Studio not connected: {studios}")


class Client:
    def __init__(self):
        self.p = subprocess.Popen([BIN, "--stdio"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=subprocess.DEVNULL, text=True, bufsize=1)
        self.n = 0
        self.image_path = None
        self.rpc("initialize", {"protocolVersion": "2025-03-26", "capabilities": {},
                                "clientInfo": {"name": "elementborn-cli", "version": "1"}})
        self.send({"jsonrpc": "2.0", "method": "notifications/initialized"})

    def send(self, msg):
        self.p.stdin.write(json.dumps(msg) + "\n")
        self.p.stdin.flush()

    def rpc(self, method, params):
        self.n += 1
        mid = self.n
        self.send({"jsonrpc": "2.0", "id": mid, "method": method, "params": params})
        while True:
            line = self.p.stdout.readline()
            if not line:
                raise SystemExit("StudioMCP closed")
            msg = json.loads(line)
            if msg.get("id") == mid:
                if "error" in msg:
                    raise SystemExit(json.dumps(msg["error"]))
                return msg["result"]

    def call(self, tool, args):
        res = self.rpc("tools/call", {"name": tool, "arguments": args})
        out = []
        for c in res.get("content", []):
            if c.get("type") == "image" and self.image_path:
                import base64
                with open(self.image_path, "wb") as f:
                    f.write(base64.b64decode(c["data"]))
                out.append(f"image saved to {self.image_path}")
            else:
                out.append(c.get("text", json.dumps(c)[:500]))
        return ("ERROR: " if res.get("isError") else "") + "\n".join(out)


if __name__ == "__main__":
    c = Client()
    cmd = sys.argv[1]
    if cmd == "list":
        for t in c.rpc("tools/list", {})["tools"]:
            print("==", t["name"], "::", t.get("description", "")[:300].replace("\n", " "))
            print("   args:", json.dumps(t.get("inputSchema", {}).get("properties", {}))[:400])
    elif cmd == "call":
        args = json.loads(sys.argv[3]) if len(sys.argv) > 3 else {}
        if sys.argv[2] != "list_roblox_studios":
            args.setdefault("studio_id", studio_id(c))
        print(c.call(sys.argv[2], args))
    elif cmd == "shot":
        # shot <out.png> x,y,z lx,ly,lz
        c.image_path = sys.argv[2]
        cam = [float(v) for v in sys.argv[3].split(",")]
        look = [float(v) for v in sys.argv[4].split(",")]
        print(c.call("screen_capture", {"camera_position": cam, "look_at_position": look, "capture_id": "ScreenCapture_1",
                                         "studio_id": studio_id(c)}))
    elif cmd == "luau":
        dm = sys.argv[3] if len(sys.argv) > 3 else "Edit"
        print(c.call("execute_luau", {"code": open(sys.argv[2]).read(), "datamodel_type": dm, "studio_id": studio_id(c)}))
    c.p.terminate()
