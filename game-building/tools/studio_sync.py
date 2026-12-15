"""Push the project's scripts (and its localization table) into this game's open Studio place through the Studio MCP,
and check each one by checksum. No Rojo plugin is needed. Scripts are never edited in Studio: edit src/, lint, then
sync. From Roll Up Animals (Elementborn's, nested folders via the Rojo sourcemap; first written for Steal a Ride).

  python3 tools/studio_sync.py src/client/Hud.luau src/shared/Foo.luau    sync the files named (the usual way)
  python3 tools/studio_sync.py                                            every .luau and .csv under src/

Each file's place in Studio comes from the Rojo sourcemap (rojo sourcemap default.project.json), so it always matches
default.project.json, nested folders included. Missing parent folders are made; a script whose class changed is
replaced. Each line prints "ok" (Studio's copy has the file's checksum) or "BAD"; the run exits 1 on any BAD.
Before it: hold the Studio lock (tools/studio_lock.sh acquire <Owner>) and stop any playtest (the sync writes the
edit copy; a running play keeps the old code until the next Play). After it: save the place (manual/02-studio-and-sync.md).
Needs rojo on PATH (rokit), and tools/studio_mcp.py beside this file.
"""
import csv
import glob
import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio_mcp import Client, studio_id  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPT_CLASSES = ("Script", "LocalScript", "ModuleScript")


def sourcemap():
    out = subprocess.run(["rojo", "sourcemap", "default.project.json", "--include-non-scripts"], cwd=ROOT,
                         capture_output=True, text=True, check=True).stdout
    tree = json.loads(out)
    found = {}

    def walk(node, chain):
        for child in node.get("children", []):
            here = chain + [(child["name"], child["className"])]
            for fp in child.get("filePaths", []):
                path = os.path.normpath(os.path.join(ROOT, fp))
                if path.endswith((".luau", ".lua", ".csv")):
                    found[path] = here
            walk(child, here)

    walk(tree, [])
    return found


def checksum(src):
    h = 0
    for b in src.encode():
        h = (h * 31 + b) % 2**32
    return h


def lua_long(s):
    n = 1
    # also when s ends in "]=..=": the closer appended after it would end the string early
    while ("]" + "=" * n + "]") in s or s.endswith("]" + "=" * n):
        n += 1
    eq = "=" * n
    return f"[{eq}[\n{s}]{eq}]"


def lua_str(s):
    return json.dumps(s)


PREAMBLE = """
local function sum(s) local h = 0 for i = 1, #s do h = (h * 31 + string.byte(s, i)) % 2^32 end return h end
local function parentOf(chain)
  local node = game:GetService(chain[1][1])
  for i = 2, #chain - 1 do
    local name, class = chain[i][1], chain[i][2]
    local nxt = node:FindFirstChild(name)
    if nxt and nxt.ClassName ~= class then
      error(name .. " is a " .. nxt.ClassName .. " in Studio but " .. class .. " in the repo: fix it by hand once")
    end
    if not nxt then nxt = Instance.new(class); nxt.Name = name; nxt.Parent = node end
    node = nxt
  end
  return node
end
"""


def chain_lua(chain):
    return "{" + ", ".join("{" + lua_str(n) + ", " + lua_str(c) + "}" for n, c in chain) + "}"


# execute_luau takes at most 200,000 characters of code, so a bigger script (one passed it in a sibling game) goes up
# in pieces: each lands in a StringValue under ServerStorage.GAME_SyncBuf, then the last call joins them, writes them
# through ScriptEditorService and removes the buffer.
CHUNK = 90000


def push_chunks(c, sid, src):
    """Upload src in pieces; returns the Luau expression that joins them (it checks the count and the checksum and
    removes the buffer, so a dropped piece raises instead of overwriting the script with a broken file)."""
    clear = ('local f = game:GetService("ServerStorage"):FindFirstChild("GAME_SyncBuf") '
             'if f then f:Destroy() end return "ok"')
    c.call("execute_luau", {"code": clear, "datamodel_type": "Edit", "studio_id": sid})
    count = 0
    for i in range(0, len(src), CHUNK):
        part = src[i:i + CHUNK]
        code = f"""
local ss = game:GetService("ServerStorage")
local f = ss:FindFirstChild("GAME_SyncBuf")
if not f then f = Instance.new("Folder"); f.Name = "GAME_SyncBuf"; f.Parent = ss end
local v = Instance.new("StringValue")
v.Name = {lua_str(f"{i // CHUNK:04d}")}
v.Value = {lua_long(part)}
v.Parent = f
return "ok"
"""
        got = c.call("execute_luau", {"code": code, "datamodel_type": "Edit", "studio_id": sid}).strip()
        if not got.endswith("ok"):
            c.call("execute_luau", {"code": clear, "datamodel_type": "Edit", "studio_id": sid})
            raise SystemExit(f"sync: piece {count} of a big script failed, Studio's copy is unchanged: {got[:200]}")
        count += 1
    # a long bracket string drops one leading newline, so lua_long's own newline is what each piece starts after
    return f"""(function()
  local f = game:GetService("ServerStorage"):FindFirstChild("GAME_SyncBuf")
  if not f then error("sync buffer missing") end
  local kids = f:GetChildren()
  table.sort(kids, function(a, b) return a.Name < b.Name end)
  local parts = {{}}
  for i, v in kids do parts[i] = v.Value end
  pcall(function() f:Destroy() end)
  local joined = table.concat(parts)
  if #kids ~= {count} or sum(joined) ~= {checksum(src)} then
    error("sync: the pieces came back wrong (" .. #kids .. " of {count}); Studio's copy is unchanged")
  end
  return joined
end)()"""


def push_script(c, sid, path, chain):
    name, cls = chain[-1]
    src = open(path).read()
    big = len(src) > CHUNK * 2
    body = push_chunks(c, sid, src) if big else lua_long(src)
    # setting Source from a plugin stops at 200,000 characters; ScriptEditorService takes any length
    assign = (f'local new = {body}\ngame:GetService("ScriptEditorService"):UpdateSourceAsync(s, function() return new end)'
              if big else f"s.Source = {body}")
    code = PREAMBLE + f"""
local parent = parentOf({chain_lua(chain)})
local s = parent:FindFirstChild({lua_str(name)})
if s and s.ClassName ~= {lua_str(cls)} then s:Destroy(); s = nil end
if not s then s = Instance.new({lua_str(cls)}); s.Name = {lua_str(name)}; s.Parent = parent end
{assign}
return tostring(sum(s.Source))
"""
    got = c.call("execute_luau", {"code": code, "datamodel_type": "Edit", "studio_id": sid}).strip()
    want = str(checksum(src))
    ok = got.endswith(want)
    where = ".".join(n for n, _ in chain)
    print(f"{'ok ' if ok else 'BAD'} {os.path.relpath(path, ROOT)} -> {where} ({cls}) {got[-12:]} vs {want}")
    return ok


def push_table(c, sid, path, chain):
    name, _ = chain[-1]
    entries = []
    with open(path, newline="") as f:
        for row in csv.DictReader(f):
            values = {k: v for k, v in row.items() if k not in ("Key", "Source", "Context", "Example") and v}
            entries.append({"Key": row["Key"], "Source": row["Source"], "Context": row.get("Context") or "",
                            "Example": row.get("Example") or "", "Values": values})
    code = PREAMBLE + f"""
local parent = parentOf({chain_lua(chain)})
local t = parent:FindFirstChild({lua_str(name)})
if t and not t:IsA("LocalizationTable") then t:Destroy(); t = nil end
if not t then t = Instance.new("LocalizationTable"); t.Name = {lua_str(name)}; t.Parent = parent end
t:SetEntries(game:GetService("HttpService"):JSONDecode({lua_long(json.dumps(entries))}))
return tostring(#t:GetEntries())
"""
    got = c.call("execute_luau", {"code": code, "datamodel_type": "Edit", "studio_id": sid}).strip()
    ok = got.endswith(str(len(entries)))
    print(f"{'ok ' if ok else 'BAD'} {os.path.relpath(path, ROOT)} -> LocalizationTable ({got[-8:]} of {len(entries)} rows)")
    return ok


def main():
    mapping = sourcemap()
    files = [os.path.abspath(f) for f in sys.argv[1:]] or sorted(
        glob.glob(os.path.join(ROOT, "src", "**", "*.luau"), recursive=True)
        + glob.glob(os.path.join(ROOT, "src", "**", "*.csv"), recursive=True))
    missing = [f for f in files if os.path.normpath(f) not in mapping]
    if missing:
        raise SystemExit("not in default.project.json: " + ", ".join(os.path.relpath(f, ROOT) for f in missing))
    c = Client()
    sid = studio_id(c)
    bad = []
    for f in files:
        chain = mapping[os.path.normpath(f)]
        push = push_table if f.endswith(".csv") else push_script
        if chain[-1][1] not in SCRIPT_CLASSES and push is push_script:
            raise SystemExit(f"{f} maps to a {chain[-1][1]}, not a script")
        if not push(c, sid, f, chain):
            bad.append(f)
    c.p.terminate()
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
