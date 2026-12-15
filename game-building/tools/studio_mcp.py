"""A tiny client for Roblox Studio's built-in MCP server (StudioMCP, stdio JSON-RPC), for the tools that push files or
read ids without a Claude session in the loop (studio_sync.py, studio_place.py, ui_art_pack.py ...).
From Roll Up Animals (which took it from Steal a Ride). Needs Studio open with "Enable Studio as MCP server" on
(Assistant > ... > Manage MCP Servers; manual/02-studio-and-sync.md).

  python3 tools/studio_mcp.py list                                    the MCP's tools and their arguments
  python3 tools/studio_mcp.py studios                                 every connected Studio: id, name, place id
  python3 tools/studio_mcp.py call <tool> '<json args>'               any tool, on this game's Studio
  python3 tools/studio_mcp.py shot <out.png> x,y,z lookx,looky,lookz  an edit-mode picture from a set camera
  python3 tools/studio_mcp.py grab <out.png>                          the screen as it is (in play too)
  python3 tools/studio_mcp.py luau <file.luau> [Edit|Server|Client]   execute_luau

Every command works only on the Studio whose place id is config/roblox.json's place_id (it refuses any other), or,
with STUDIO_LAB=1 in the environment, on the lab place (a Studio whose name starts with "animal_lab" or LAB_NAME).
STUDIO_MCP_BIN overrides where the server binary is.
"""
import base64
import json
import os
import re
import subprocess
import sys

BIN = os.environ.get("STUDIO_MCP_BIN") or "/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def _place_of(st):
    """A Studio's place id. Newer Studio MCPs give it only in the name, as "<name> (placeId: <id>)"."""
    pid = str(st.get("placeId") or "")
    if not pid:
        m = re.search(r"\(placeId: (\d+)\)$", str(st.get("name") or ""))
        pid = m.group(1) if m else ""
    return pid


def studios(c):
    return json.loads(c.call("list_roblox_studios", {}))["studios"]


def lab_id(c, prefix=None):
    """The lab place's Studio (art/lab/: a local file with no place id, opened with the MCP's open_place)."""
    prefix = prefix or os.environ.get("LAB_NAME") or "animal_lab"
    for st in studios(c):
        if str(st.get("name", "")).startswith(prefix):
            return st["id"]
    raise SystemExit(f"the lab place ({prefix}) is not open in Studio")


def studio_id(c):
    """This game's Studio: the place in config/roblox.json, matched by place id only (never by a name that merely
    contains it). Refuses every other place. STUDIO_LAB=1 picks the lab place instead."""
    if os.environ.get("STUDIO_LAB") == "1":
        return lab_id(c)
    with open(os.path.join(ROOT, "config", "roblox.json")) as f:
        place = str(json.load(f).get("place_id") or 0)
    if place == "0":
        raise SystemExit("config/roblox.json has no place_id yet: nothing in Studio is touched")
    found = studios(c)
    for st in found:
        if _place_of(st) == place:
            return st["id"]
    names = ", ".join("%s (%s)" % (st.get("name"), _place_of(st) or "no place id") for st in found) or "none"
    raise SystemExit(f"this game's place {place} is not open in Studio. Open: {names}")


class Client:
    def __init__(self):
        if not os.path.exists(BIN):
            raise SystemExit(f"no Studio MCP server at {BIN}: install Roblox Studio, or set STUDIO_MCP_BIN")
        self.p = subprocess.Popen([BIN, "--stdio"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=subprocess.DEVNULL, text=True, bufsize=1)
        self.n = 0
        self.image_path = None
        self.rpc("initialize", {"protocolVersion": "2025-03-26", "capabilities": {},
                                "clientInfo": {"name": "game-cli", "version": "1"}})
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
                raise SystemExit("StudioMCP closed (is Studio open, with Enable Studio as MCP server on?)")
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
                data = base64.b64decode(c["data"])
                with open(self.image_path, "wb") as f:
                    f.write(data)
                # (Studio sends a JPEG: a .png path gets a real PNG, so the name says what is in the file)
                if self.image_path.lower().endswith(".png") and not data.startswith(b"\x89PNG"):
                    tmp = self.image_path + ".tmp"
                    subprocess.run(["sips", "-s", "format", "png", self.image_path, "--out", tmp],
                                   check=True, capture_output=True)
                    subprocess.run(["mv", tmp, self.image_path], check=True)
                out.append(f"image saved to {self.image_path}")
            else:
                out.append(c.get("text", json.dumps(c)[:500]))
        return ("ERROR: " if res.get("isError") else "") + "\n".join(out)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(2)
    c = Client()
    cmd = sys.argv[1]
    if cmd == "list":
        for t in c.rpc("tools/list", {})["tools"]:
            print("==", t["name"], "::", t.get("description", "")[:300].replace("\n", " "))
            print("   args:", json.dumps(t.get("inputSchema", {}).get("properties", {}))[:400])
    elif cmd == "studios":
        for st in studios(c):
            print(st.get("id"), "|", st.get("name"), "| place", _place_of(st) or "none")
    elif cmd == "call":
        args = json.loads(sys.argv[3]) if len(sys.argv) > 3 else {}
        if sys.argv[2] != "list_roblox_studios":
            args.setdefault("studio_id", studio_id(c))
        print(c.call(sys.argv[2], args))
    elif cmd == "shot":
        c.image_path = sys.argv[2]
        cam = [float(v) for v in sys.argv[3].split(",")]
        look = [float(v) for v in sys.argv[4].split(",")]
        print(c.call("screen_capture", {"camera_position": cam, "look_at_position": look,
                                         "capture_id": "ScreenCapture_1", "studio_id": studio_id(c)}))
    elif cmd == "grab":
        c.image_path = sys.argv[2]
        print(c.call("screen_capture", {"capture_id": "ScreenCapture_1", "studio_id": studio_id(c)}))
    elif cmd == "luau":
        dm = sys.argv[3] if len(sys.argv) > 3 else "Edit"
        with open(sys.argv[2]) as f:
            code = f.read()
        print(c.call("execute_luau", {"code": code, "datamodel_type": dm, "studio_id": studio_id(c)}))
    else:
        print(__doc__)
    c.p.terminate()
