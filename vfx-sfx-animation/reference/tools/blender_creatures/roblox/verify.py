"""Load every uploaded animal and its four clips in the map lab and say what came back (nothing is left behind).

  python3 art/pets/roblox/verify.py [id ...]        (the lab may be in Edit or in a playtest)

For each art/pets/<id>/roblox/ids.json: InsertService:LoadAsset on the model (it must be one MeshPart named as the
file says, with Bones, a SurfaceAppearance and an AnimationController) and KeyframeSequenceProvider on each clip
(it must have keyframes, and loop unless it is the Reveal)."""
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
import studio_mcp  # noqa: E402

LUAU = r'''
local items = game:GetService("HttpService"):JSONDecode([==[%s]==])
local KSP = game:GetService("KeyframeSequenceProvider")
local out = {}
for _, it in items do
	local line = it.id .. ": "
	local ok, m = pcall(function() return game:GetService("InsertService"):LoadAsset(it.model) end)
	if not ok then
		line ..= "MODEL FAILED " .. tostring(m)
	else
		local parts, bones, sa, ac = 0, 0, false, m:FindFirstChildWhichIsA("AnimationController", true) ~= nil
		local name, size = "", Vector3.zero
		for _, d in m:GetDescendants() do
			if d:IsA("MeshPart") then parts += 1; name = d.Name; size = d.Size end
			if d:IsA("Bone") then bones += 1 end
			if d:IsA("SurfaceAppearance") and d.ColorMap ~= "" and d.NormalMap ~= "" then sa = true end
		end
		m:Destroy()
		local good = parts == 1 and name == it.part and bones == it.bones and sa and ac and math.abs(size.Y - it.h) < 0.05
		line ..= string.format("%%s model: %%d part %%s, %%d bones, %%.2f tall, maps %%s, controller %%s",
			good and "ok" or "WRONG", parts, name, bones, size.Y, tostring(sa), tostring(ac))
		for clip, id in it.anims do
			local ok2, ks = pcall(function() return KSP:GetKeyframeSequenceAsync("rbxassetid://" .. id) end)
			if not ok2 then
				line ..= "; " .. clip .. " FAILED"
			else
				local n = #ks:GetKeyframes()
				local wantLoop = clip ~= "Reveal"
				line ..= string.format("; %%s %%d%%s", clip, n, (n > 5 and ks.Loop == wantLoop) and "" or " WRONG")
				ks:Destroy()
			end
		end
	end
	table.insert(out, line)
	task.wait()
end
return table.concat(out, "\n")
'''

if __name__ == "__main__":
    want = sys.argv[1:]
    items = []
    for p in sorted(glob.glob(os.path.join(HERE, "*", "roblox", "ids.json"))):
        pid = p.split(os.sep)[-3]
        if want and pid not in want:
            continue
        d = json.load(open(p))
        items.append({"id": pid, "model": d["model"], "part": d["part"], "bones": len(d["bones"]), "h": d["native_height"], "anims": d["anims"]})
    c = studio_mcp.Client()
    sid = studio_mcp.studio_id(c)
    dm = "Server" if "Mode: Play" in c.call("get_studio_state", {"studio_id": sid}) else "Edit"
    for i in range(0, len(items), 8):
        print(c.call("execute_luau", {"code": LUAU % json.dumps(items[i:i + 8]), "datamodel_type": dm, "studio_id": sid}))
    c.p.terminate()
