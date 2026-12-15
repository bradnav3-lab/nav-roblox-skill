"""Put a test Script into this game's place (config/roblox.json; it stands in for a lab while unpublished), or take it out.

  python3 art/pets/roblox/lab_test.py add <file.server.luau> [Edit|Server]    as ServerScriptService.<file's name>
  python3 art/pets/roblox/lab_test.py remove <Name> [Edit|Server]             the Script, and workspace.<Name>
  python3 art/pets/roblox/lab_test.py state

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
    # Fight Bosses for Eggs: no separate lab place yet; this game's own place (config/roblox.json) stands in while it
    # is unpublished.
    return studio_mcp.studio_id(c)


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
    elif cmd == "remove":
        dm = sys.argv[3] if len(sys.argv) > 3 else "Edit"
        print(c.call("execute_luau", {"code": REMOVE % json.dumps(sys.argv[2]), "datamodel_type": dm, "studio_id": sid}))
    c.p.terminate()
