"""Look at a move's animation and effects together, frame by frame, in the real game code (docs/ANIM_VFX_METHOD.md).

  python3 art/vfx/review.py <power> <move> [index] [--frames 0,5,9,...] [--views game,side] [--night] [--clip Name]
  python3 art/vfx/review.py flame z            (Fire Fist: its clip from art/anim/out/anims.json)

Studio must be in Play mode with this place's scripts synced (tools/studio_sync.py). The client's character stands
on the review stage (art/anim/review.py builds it), the HUD is hidden, the camera is scripted, and the move's clip
(registered from anims.json, not uploaded) plays with PowerFX.cast in slow motion (FX.setTimeScale): each frame
is run up to, held (time scale 0), captured and tiled into art/vfx/out/review/<power>_<move>_<view>.png.
Projectiles fly at their speed in effect time. Take the Studio lock first.
"""
import json
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
sys.path.insert(0, os.path.join(HERE, "..", "anim"))
from studio_mcp import Client, studio_id  # noqa: E402
import review as anim_review  # noqa: E402  (the clip -> KeyframeSequence Luau and the stage)

OUT = os.path.join(HERE, "out", "review")
SLOW = 0.08          # effect time per real second while running to a frame
STAGE = anim_review.STAGE
# cameras: (eye, look) offsets from the character's root (it faces -Z)
VIEWS = {
    "game": ((3.5, 4.5, 13), (0, 1, -8)),
    "side": ((17, 3, -5), (0, 1.5, -5)),
    "front": ((9, 4, -15), (0, 1.5, -3)),
    "wide": ((30, 14, 8), (0, 6, -14)),
    "top": ((10, 34, 10), (0, 0, -10)),
}

SETUP = r"""
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local KSP = game:GetService("KeyframeSequenceProvider")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer
local char = player.Character or player.CharacterAdded:Wait()
local root = char:WaitForChild("HumanoidRootPart")
local hum = char:WaitForChild("Humanoid")
local client = player.PlayerScripts:WaitForChild("Client")
local FX = require(client.FX)
local PowerFX = require(client.PowerFX)
local CombatRules = require(game.ReplicatedStorage.Shared.CombatRules)
local kit = game.ReplicatedStorage:WaitForChild("EB_VFXKit")
local t0 = os.clock()
while not kit:GetAttribute("EB_Ready") and os.clock() - t0 < 15 do task.wait(0.2) end
local S = Vector3.new(%f, %f, %f)
local stage = workspace:FindFirstChild("_EBReview")
if stage and stage:FindFirstChild("Dummy") then stage.Dummy.Parent = nil end
if stage and stage:FindFirstChild("TexTest") then stage.TexTest:Destroy() end
root.Anchored = true
root.CFrame = CFrame.new(S + Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0))
local animate = char:FindFirstChild("Animate")
if animate then animate.Disabled = true end
local animator = hum:FindFirstChildOfClass("Animator")
for _, t in animator:GetPlayingAnimationTracks() do t:Stop(0) end
for _, g in player.PlayerGui:GetChildren() do
	if g:IsA("ScreenGui") then g.Enabled = false end
end
FX.settings.shake = 0
FX.settings.impactFrames = false
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 70
if %s then
	Lighting.ClockTime = 0.5
end
-- the clip
local frames = %s
local keyed = { %s }
local passing = { %s }
local KIDS = { %s }
local kfs = Instance.new("KeyframeSequence")
kfs.Priority = Enum.AnimationPriority.Action4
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
	k.Time = (i - 1) / 30
	local r = Instance.new("Pose")
	r.Name = "HumanoidRootPart"
	r.Weight = 0
	for _, p in tree("HumanoidRootPart", frame) do p.Parent = r end
	r.Parent = k
	k.Parent = kfs
end
local anim = Instance.new("Animation")
anim.AnimationId = KSP:RegisterKeyframeSequence(kfs)
local track = animator:LoadAnimation(anim)
local w0 = os.clock()
while track.Length == 0 and os.clock() - w0 < 5 do task.wait() end
_G.EBR = { FX = FX, PowerFX = PowerFX, CombatRules = CombatRules, root = root, char = char, track = track,
	cam = cam, start = nil, flight = nil }
return string.format("ready len=%%.3f kit=%%s", track.Length, tostring(kit:GetAttribute("EB_Ready")))
"""

CAST = r"""
local R = _G.EBR
local FX, PowerFX, CombatRules = R.FX, R.PowerFX, R.CombatRules
local spec = CombatRules.spec("power", "%s", "%s", %d)
local root = R.root
local aim = Vector3.new(0, 0, -1)
local point = root.Position + Vector3.new(0, -3, -%f)
FX.setTimeScale(0)
R.track:Play(0)
R.track:AdjustSpeed(0)
R.track.TimePosition = 0
R.start = FX.now()
R.spec = spec
PowerFX.cast(R.char, spec, aim, point, 0)
-- a projectile flies on effect time, released on the hit frame from the casting hand
if spec.kind == "projectile" then
	local RunService = game:GetService("RunService")
	local speed = (spec.raw and spec.raw.speed) or 140
	local flying = nil
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local e = FX.now() - R.start
		if not flying and e >= spec.hitAt then
			local hand = R.char:FindFirstChild("RightHand")
			local o = (hand and hand.Position or root.Position) + aim * 1.5
			flying = { f = PowerFX.projectile(spec.id, spec.projectile and spec.projectile.radius or 1.5, o), o = o, t = spec.hitAt }
		end
		if flying then
			local d = math.min((e - flying.t) * speed, %f)
			flying.f.part.CFrame = CFrame.lookAt(flying.o + aim * d, flying.o + aim * (d + 1))
			if d >= %f then
				flying.f.ended(flying.o + aim * d)
				conn:Disconnect()
			end
		end
	end)
end
return "cast " .. spec.id .. " hitAt=" .. spec.hitAt
"""

RUN_TO = r"""
local R = _G.EBR
local FX = R.FX
local target = %f
FX.setTimeScale(%f)
R.track:AdjustSpeed(%f)
local t0 = os.clock()
while FX.now() - R.start < target and os.clock() - t0 < 30 do task.wait() end
FX.setTimeScale(0)
R.track:AdjustSpeed(0)
R.track.TimePosition = math.min(target, R.track.Length - 1e-3)
return string.format("at %%.3f", FX.now() - R.start)
"""

CAMERA = r"""
local R = _G.EBR
local p = R.root.Position
R.cam.CameraType = Enum.CameraType.Scriptable
R.cam.CFrame = CFrame.lookAt(p + Vector3.new(%f, %f, %f), p + Vector3.new(%f, %f, %f))
return "cam"
"""

RESET = r"""
local R = _G.EBR
if R then
	R.FX.setTimeScale(1)
	R.track:Stop(0)
end
return "reset"
"""


def run(c, sid, code, dm="Client"):
    out = c.call("execute_luau", {"code": code, "datamodel_type": dm, "studio_id": sid})
    if out.startswith("ERROR"):
        raise SystemExit(out[:800])
    return out


def shoot(c, sid, path):
    c.image_path = path
    out = c.call("screen_capture", {"capture_id": "ScreenCapture_1", "studio_id": sid})
    if "saved" not in out:
        raise SystemExit("capture failed: " + out[:300])


def tile(path, label, mark, w=560):
    im = Image.open(path).convert("RGB")
    h = int(im.height * w / im.width)
    im = im.resize((w, h), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 110 if mark else 40, 18), fill=(200, 40, 30) if mark else (20, 20, 24))
    d.text((4, 3), label + (" " + mark if mark else ""), fill=(255, 255, 255))
    return im


def sheet(tiles, path, cols=4):
    w, h = tiles[0].size
    rows = (len(tiles) + cols - 1) // cols
    out = Image.new("RGB", (cols * w + (cols - 1) * 2, rows * h + (rows - 1) * 2), (10, 10, 12))
    for i, t in enumerate(tiles):
        out.paste(t, ((i % cols) * (w + 2), (i // cols) * (h + 2)))
    out.save(path)


CLIPS = {("flame", "z"): "Flame_Z_FireFist", ("flame", "x"): "Flame_X_Fireball", ("flame", "c"): "Flame_C_FlameRing",
         ("flame", "v"): "Flame_V_InfernoPillar", ("flame", "f"): "Flame_F_FlameJet"}


def main():
    a = sys.argv[1:]
    power, move = a[0], a[1]
    index = int(a[2]) if len(a) > 2 and a[2].isdigit() else 1
    opt = lambda k, d=None: a[a.index(k) + 1] if k in a else d  # noqa: E731
    clip = opt("--clip", CLIPS.get((power, move)) or f"El_{power}_{index}")
    views = opt("--views", "game,side").split(",")
    d = json.load(open(os.path.join(HERE, "..", "anim", "out", "anims.json")))[clip]
    marks = {}
    for m, t in d["markers"].items():
        marks.setdefault(int(round(t * 30)), []).append(m)
    n = len(d["frames"])
    frames = [int(f) for f in opt("--frames").split(",")] if opt("--frames") else list(range(0, n, 2))
    reach = float(opt("--reach", "28"))
    c = Client()
    sid = studio_id(c)
    keyed = ", ".join(f"{j}=true" for j in d["keyed"])
    passing = ", ".join(f"{j}=true" for j in d["pass"])
    print(run(c, sid, SETUP % (*STAGE, "true" if "--night" in a else "false", anim_review.lua_frames(d), keyed, passing,
                               anim_review.kids_lua())))
    os.makedirs(os.path.join(OUT, "raw"), exist_ok=True)
    tiles = {v: [] for v in views}
    print(run(c, sid, CAST % (power, move, index, float(opt("--point", "24")), reach, reach)))
    for f in frames:
        print(run(c, sid, RUN_TO % (f / 30, SLOW, SLOW)), end=" ")
        for v in views:
            (ex, ey, ez), (lx, ly, lz) = VIEWS[v]
            run(c, sid, CAMERA % (ex, ey, ez, lx, ly, lz))
            p = os.path.join(OUT, "raw", f"{power}_{move}_{v}_{f:03d}.png")
            shoot(c, sid, p)
            mk = ",".join(m for m in marks.get(f, []) if m not in ("Windup", "End"))
            tiles[v].append(tile(p, str(f), mk))
    print()
    run(c, sid, RESET)
    tag = opt("--tag", "")
    for v in views:
        out = os.path.join(OUT, f"{power}_{move}{tag}_{v}.png")
        sheet(tiles[v], out)
        print("sheet", out)
    c.p.terminate()


if __name__ == "__main__":
    main()
