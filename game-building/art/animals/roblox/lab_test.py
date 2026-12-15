# Skill copy: Puts a test script into the animal lab place, or takes it out; never the real place.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: python3 art/animals/roblox/lab_test.py add|remove|state|run ...   (needs tools/studio_mcp.py)
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Put a test Script into the animal lab (art/lab/animal_lab.rbxlx), or take it out. Never the real place.

  python3 art/animals/roblox/lab_test.py add <file.server.luau> [Edit|Server]    as ServerScriptService.<file's name>
  python3 art/animals/roblox/lab_test.py remove <Name> [Edit|Server]             the Script, and workspace.<Name>
  python3 art/animals/roblox/lab_test.py state
  python3 art/animals/roblox/lab_test.py run <file.luau> [Edit|Server|Client]       run a file once in the lab (step 6)

In Edit the Script stays in the lab and runs on every playtest; in Server it runs in the playtest that is on now."""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import studio_mcp  # noqa: E402

ADD = r'''
local name, src = %s, %s
local sss = game:GetService("ServerScriptService")
local old = sss:FindFirstChild(name)
if old then old:Destroy() end
local s = Instance.new("Script")
s.Name = name
s.Source = src
s.Parent = sss
return "added ServerScriptService." .. name .. " (" .. #src .. " characters)"
'''
REMOVE = r'''
local name = %s
local n = 0
for _, where in { game:GetService("ServerScriptService"), workspace } do
	local it = where:FindFirstChild(name)
	if it then it:Destroy(); n += 1 end
end
return "removed " .. n
'''


def lab(c):
    for st in json.loads(c.call("list_roblox_studios", {}))["studios"]:
        if str(st.get("name", "")).startswith("animal_lab"):
            return st["id"]
    raise SystemExit("the animal lab is not open (art/lab/animal_lab.rbxlx: python3 art/lab/make_lab.py, then open it in Studio)")


if __name__ == "__main__":
    c = studio_mcp.Client()
    sid = lab(c)
    cmd = sys.argv[1]
    if cmd == "state":
        print(c.call("get_studio_state", {"studio_id": sid}))
    elif cmd == "add":
        path = sys.argv[2]
        name = os.path.basename(path).split(".")[0]
        dm = sys.argv[3] if len(sys.argv) > 3 else "Edit"
        code = ADD % (json.dumps(name), "[==[" + open(path).read() + "]==]")
        print(c.call("execute_luau", {"code": code, "datamodel_type": dm, "studio_id": sid}))
    elif cmd == "run":
        dm = sys.argv[3] if len(sys.argv) > 3 else "Edit"
        print(c.call("execute_luau", {"code": open(sys.argv[2]).read(), "datamodel_type": dm, "studio_id": sid}))
    elif cmd == "remove":
        dm = sys.argv[3] if len(sys.argv) > 3 else "Edit"
        print(c.call("execute_luau", {"code": REMOVE % json.dumps(sys.argv[2]), "datamodel_type": dm, "studio_id": sid}))
    c.p.terminate()
