"""Look at a clip frame by frame in the open Studio place (docs/ANIM_VFX_METHOD.md): the clip from out/anims.json
goes onto a review dummy as a KeyframeSequence registered in Studio (no upload), is stepped to each frame in Edit
mode (Animator:StepAnimations) and captured from fixed cameras; the captures are tiled into contact sheets.

  python3 art/anim/review.py <Clip> [--views side,front,three,game] [--frames 0,3,9 | --every 2] [--clean]
  python3 art/anim/review.py --clean          remove the review stage from the place

The dummy is the default R15 (the rig art/anim authors on), colour-coded so a frame reads at a glance: right
limbs orange, left limbs blue, torso grey. The stage stands far from the map at STAGE. Take the Studio lock first
(tools/studio_lock.sh acquire <Owner>). Sheets land in art/anim/out/review/<Clip>_<view>.png.
"""
import json
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
sys.path.insert(0, HERE)
from studio_mcp import Client, studio_id  # noqa: E402
import rig  # noqa: E402

STAGE = (4000.0, 200.0, 4000.0)   # the floor's top; the dummy stands on it facing -Z
HRP_Y = STAGE[1] + rig.HIP_HEIGHT + 1
# camera offsets from the HumanoidRootPart (eye, look-at): the dummy faces -Z, its right is +X
VIEWS = {
    "side": ((11, 0.6, -0.8), (0, -0.4, -0.8)),       # from its right: the rear (right) arm and the lead leg
    "front": ((0, 0.8, -11), (0, -0.4, 0)),
    "three": ((7.5, 1.6, -7.5), (0, -0.4, -0.5)),     # front-right three-quarter: silhouettes
    "game": ((2.2, 3.6, 10.5), (0, 0.2, -5)),         # the gameplay camera, behind and above
    "back": ((0, 3.4, 11.5), (0, 0.8, -5)),           # Roblox's follow camera straight behind (the fighter faces the aim)
}
TILE = 300
OUT = os.path.join(HERE, "out", "review")


def lua_frames(d):
    rows = []
    for fr in d["frames"]:
        rows.append("{" + ",".join(f"{j}={{{','.join(f'{v:.5g}' for v in fr[j])}}}" for j in d["keyed"]) + "}")
    return "{" + ",\n".join(rows) + "}"


STAGE_LUA = """
local Players = game:GetService("Players")
local S = Vector3.new(%f, %f, %f)
local stage = workspace:FindFirstChild("_EBReview")
if not stage then
	stage = Instance.new("Folder")
	stage.Name = "_EBReview"
	local floor = Instance.new("Part")
	floor.Name = "Floor"
	floor.Anchored = true
	floor.Size = Vector3.new(80, 1, 80)
	floor.CFrame = CFrame.new(S - Vector3.new(0, 0.5, 0))
	floor.Color = Color3.fromRGB(78, 80, 88)
	floor.Material = Enum.Material.Concrete
	floor.Parent = stage
	-- grid lines every 2 studs: spacing and foot slide read against them
	for i = -10, 10 do
		for axis = 0, 1 do
			local l = Instance.new("Part")
			l.Anchored = true
			l.CanCollide = false
			l.Size = if axis == 0 then Vector3.new(0.06, 0.02, 40) else Vector3.new(40, 0.02, 0.06)
			l.Position = S + (if axis == 0 then Vector3.new(i * 2, 0.01, 0) else Vector3.new(0, 0.01, i * 2))
			l.Color = if i == 0 then Color3.fromRGB(150, 150, 160) else Color3.fromRGB(98, 100, 110)
			l.Material = Enum.Material.SmoothPlastic
			l.Parent = floor
		end
	end
	for _, off in { Vector3.new(14, 10, -6), Vector3.new(-10, 8, 12), Vector3.new(4, 12, 14) } do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.Transparency = 1
		p.Size = Vector3.one
		p.Position = S + off
		local l = Instance.new("PointLight")
		l.Range = 40
		l.Brightness = 1.4
		l.Shadows = false
		l.Parent = p
		p.Parent = stage
	end
	local rig = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	rig.Name = "Dummy"
	local colors = {
		Head = Color3.fromRGB(235, 220, 200), UpperTorso = Color3.fromRGB(150, 152, 162),
		LowerTorso = Color3.fromRGB(110, 112, 122),
		RightUpperArm = Color3.fromRGB(240, 150, 60), RightLowerArm = Color3.fromRGB(240, 150, 60),
		RightHand = Color3.fromRGB(190, 95, 30), RightUpperLeg = Color3.fromRGB(240, 150, 60),
		RightLowerLeg = Color3.fromRGB(240, 150, 60), RightFoot = Color3.fromRGB(190, 95, 30),
		LeftUpperArm = Color3.fromRGB(80, 140, 230), LeftLowerArm = Color3.fromRGB(80, 140, 230),
		LeftHand = Color3.fromRGB(40, 85, 170), LeftUpperLeg = Color3.fromRGB(80, 140, 230),
		LeftLowerLeg = Color3.fromRGB(80, 140, 230), LeftFoot = Color3.fromRGB(40, 85, 170),
	}
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") then
			p.Color = colors[p.Name] or p.Color
			p.Material = Enum.Material.SmoothPlastic
		elseif p:IsA("Decal") or p:IsA("Accessory") then
			p:Destroy()
		end
	end
	rig.HumanoidRootPart.Anchored = true
	rig:PivotTo(CFrame.new(S.X, %f, S.Z))
	rig.Parent = stage
	stage.Parent = workspace
end
return stage
"""

LOAD_LUA = """
local KSP = game:GetService("KeyframeSequenceProvider")
local stage = workspace._EBReview
local rig = stage.Dummy
local animator = rig.Humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", rig.Humanoid)
for _, t in animator:GetPlayingAnimationTracks() do t:Stop(0) end
animator:StepAnimations(0)
local frames = %s
local keyed = { %s }
local passing = { %s }
local KIDS = { %s }
local fps = %d
local kfs = Instance.new("KeyframeSequence")
kfs.Loop = false
kfs.Priority = Enum.AnimationPriority.Action
local function tree(part, frame)
	local out = {}
	for _, jc in KIDS[part] or {} do
		local joint, child = jc[1], jc[2]
		if keyed[joint] or passing[joint] then
			local sub = tree(child, frame)
			if keyed[joint] then
				local v = frame[joint]
				local p = Instance.new("Pose")
				p.Name = child
				p.EasingStyle = Enum.PoseEasingStyle.Linear
				p.CFrame = CFrame.new(v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], v[10], v[11], v[12])
				for _, s in sub do s.Parent = p end
				table.insert(out, p)
			elseif #sub > 0 then
				local p = Instance.new("Pose")
				p.Name = child
				p.Weight = 0
				for _, s in sub do s.Parent = p end
				table.insert(out, p)
			end
		end
	end
	return out
end
for i, frame in frames do
	local k = Instance.new("Keyframe")
	k.Time = (i - 1) / fps
	local root = Instance.new("Pose")
	root.Name = "HumanoidRootPart"
	root.Weight = 0
	for _, p in tree("HumanoidRootPart", frame) do p.Parent = root end
	root.Parent = k
	k.Parent = kfs
end
local anim = Instance.new("Animation")
anim.AnimationId = KSP:RegisterKeyframeSequence(kfs)
local track = animator:LoadAnimation(anim)
local t0 = os.clock()
while track.Length == 0 and os.clock() - t0 < 5 do task.wait() end
track:Play(0)
track:AdjustSpeed(0)
track.TimePosition = 0
animator:StepAnimations(0)
return string.format("loaded %%d frames, length %%.3f", #frames, track.Length)
"""

STEP_LUA = """
local animator = workspace._EBReview.Dummy.Humanoid.Animator
local tracks = animator:GetPlayingAnimationTracks()
local track = tracks[1]
track.TimePosition = math.min(%f, track.Length - 1e-4)
animator:StepAnimations(0)
return "ok"
"""

CLEAN_LUA = """
local s = workspace:FindFirstChild("_EBReview")
if s then s:Destroy() end
return "clean"
"""


def kids_lua():
    rows = {}
    for name, p, c, a0, a1 in rig.JOINTS:
        rows.setdefault(p, []).append(f'{{"{name}","{c}"}}')
    return ", ".join(f"{p}={{{','.join(v)}}}" for p, v in rows.items())


def run(c, sid, code):
    out = c.call("execute_luau", {"code": code, "datamodel_type": "Edit", "studio_id": sid})
    if out.startswith("ERROR"):
        raise SystemExit(out[:600])
    return out


def shoot(c, sid, path, view):
    eye, look = VIEWS[view]
    hrp = (STAGE[0], HRP_Y, STAGE[2])
    c.image_path = path
    out = c.call("screen_capture", {"camera_position": [hrp[i] + eye[i] for i in range(3)],
                                    "look_at_position": [hrp[i] + look[i] for i in range(3)],
                                    "capture_id": "ScreenCapture_1", "studio_id": sid})
    if "saved" not in out:
        raise SystemExit("capture failed: " + out[:300])


def tile(path, label, mark):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    s = int(h * 0.82)
    box = ((w - s) // 2, int(h * 0.06), (w - s) // 2 + s, int(h * 0.06) + s)
    im = im.crop(box).resize((TILE, TILE), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 92 if mark else 34, 18), fill=(200, 40, 30) if mark else (20, 20, 24))
    d.text((4, 3), label + (" " + mark if mark else ""), fill=(255, 255, 255))
    return im


def sheet(tiles, path, cols=6):
    rows = (len(tiles) + cols - 1) // cols
    out = Image.new("RGB", (cols * TILE + (cols - 1) * 2, rows * TILE + (rows - 1) * 2), (10, 10, 12))
    for i, t in enumerate(tiles):
        out.paste(t, ((i % cols) * (TILE + 2), (i // cols) * (TILE + 2)))
    out.save(path)


def main():
    args = sys.argv[1:]
    c = Client()
    sid = studio_id(c)
    if args == ["--clean"]:
        print(run(c, sid, CLEAN_LUA))
        return
    clip = args[0]
    views = ["side", "front", "three"]
    frames = None
    every = 1
    if "--views" in args:
        views = args[args.index("--views") + 1].split(",")
    if "--frames" in args:
        frames = [int(f) for f in args[args.index("--frames") + 1].split(",")]
    if "--every" in args:
        every = int(args[args.index("--every") + 1])
    d = json.load(open(os.path.join(HERE, "out", "anims.json")))[clip]
    run(c, sid, STAGE_LUA % (*STAGE, HRP_Y))
    keyed = ", ".join(f"{j}=true" for j in d["keyed"])
    passing = ", ".join(f"{j}=true" for j in d["pass"])
    print(run(c, sid, LOAD_LUA % (lua_frames(d), keyed, passing, kids_lua(), d["fps"])))
    n = len(d["frames"])
    frames = frames or list(range(0, n, every)) + ([n - 1] if (n - 1) % every else [])
    marks = {}
    for m, t in d["markers"].items():
        marks.setdefault(int(round(t * d["fps"])), []).append(m)
    raw = os.path.join(OUT, "raw", clip)
    os.makedirs(raw, exist_ok=True)
    for view in views:
        tiles = []
        for i in frames:
            run(c, sid, STEP_LUA % (i / d["fps"]))
            p = os.path.join(raw, f"{view}_{i:03d}.png")
            shoot(c, sid, p, view)
            mk = ",".join(m for m in marks.get(i, []) if m not in ("Windup", "End"))
            tiles.append(tile(p, f"{i}", mk))
        out = os.path.join(OUT, f"{clip}_{view}.png")
        sheet(tiles, out)
        print("sheet", out)
    if "--clean" in args:
        run(c, sid, CLEAN_LUA)
    c.p.terminate()


if __name__ == "__main__":
    main()
