"""Look at a power's move frame by frame in a Studio playtest, from the game's camera (the overhaul's quick check).

  python3 tools/art_review.py <power> <move> [index] [--times 0.1,0.3,0.6] [--views game,side] [--tag name]
                              [--point 24] [--reach 40] [--hit tier] [--floor grass|sand|stone|dark] [--night]
  python3 tools/art_review.py flame v --times 0.5,1.0,1.3,2,3,5 --views game,wide
  python3 tools/art_review.py tide m1 4 --times 0.1,0.23,0.4

The 2026-12-04 replacement for art/vfx/review.py (which needs the clip's frames on disk; most are lost). Written in
Fight Bosses For Animals and brought here 2026-12-10 (client scripts are PlayerScripts.Client in this game). Studio must be in Play with the scripts synced, and the Studio lock held. It does not touch the
player's real character or the server:
- a copy of the player's character is stood on a floor far from the map (STAGE), on this client only;
- the move's uploaded clip (Shared.AnimIds, by its spec key) plays on the copy, and PowerFX.cast draws the move
  from this session's own copies of the effect modules (execute_luau has its own require cache), with FX.staged on
  so everything is drawn in full;
- effect time runs in slow motion up to each time in --times (seconds from the cast), is held there, and the
  screen is captured from each view; the tiles go into art/vfx/out/review/<power>_<move>[_<index>]<tag>_<view>.png.
--hit <tier> also calls the Art's hit reaction on a dummy copy standing --point studs ahead, on the first pulse.
Nothing here plays a sound (sounds come from the real cast path).
"""
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
from studio_mcp import Client, studio_id  # noqa: E402

OUT = os.path.join(ROOT, "art", "vfx", "out", "review")
SLOW = 0.1           # effect time per real second while running up to a time
STAGE = (6000.0, 400.0, 6000.0)   # the floor's top, far from the map
# cameras: (eye, look) offsets from the copy's root (it faces -Z)
VIEWS = {
    "game": ((3.5, 4.5, 13), (0, 1, -8)),
    "far": ((5, 9, 26), (0, 3, -16)),
    "side": ((20, 4, -6), (0, 2, -6)),
    "front": ((9, 4, -18), (0, 1.5, -3)),
    "wide": ((34, 16, 12), (0, 8, -16)),
    "top": ((0.1, 46, -8), (0, 0, -10)),
    "close": ((2.5, 2.5, 7), (0, 0.5, -3)),
}
FLOORS = {
    "grass": ("Grass", (86, 132, 74)),
    "sand": ("Sand", (214, 190, 140)),
    "stone": ("Slate", (120, 122, 128)),
    "dark": ("Concrete", (58, 60, 66)),
}

SETUP = r"""
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local char = player.Character or player.CharacterAdded:Wait()
local F = player.PlayerScripts:WaitForChild("Client")
local old = _G.FBR
if old then
	pcall(function() old.FX.setTimeScale(1) end)
	pcall(function() old.FX.staged = false end)
	if old.conn then old.conn:Disconnect() end
end
-- what earlier review copies of FX left behind (each run requires its own copy; the old one's pieces are orphans)
for _, f in workspace:GetChildren() do
	if f.Name == "EB_FX" and f:IsA("Folder") then f:ClearAllChildren() end
end
local FX = require(F.FX)
local PowerFX = require(F.PowerFX)
local ArtsRegistry = require(F.ArtsRegistry)
local CombatRules = require(RS.Shared.CombatRules)
local AnimIds = require(RS.Shared.AnimIds)
local kit = RS:WaitForChild("EB_VFXKit")
local t0 = os.clock()
while not (kit:GetAttribute("EB_Ready") and kit:GetAttribute("EB_ArtReady")) and os.clock() - t0 < 15 do task.wait(0.2) end
local S = Vector3.new(%f, %f, %f)
local stage = workspace:FindFirstChild("_FBReview")
if stage then stage:Destroy() end
stage = Instance.new("Folder")
stage.Name = "_FBReview"
stage.Parent = workspace
local floor = Instance.new("Part")
floor.Name = "Floor"
floor.Anchored = true
floor.Size = Vector3.new(500, 4, 500)
floor.CFrame = CFrame.new(S - Vector3.new(0, 2, 0))
floor.Material = Enum.Material.%s
floor.Color = Color3.fromRGB(%d, %d, %d)
floor.Parent = stage
local function copy(name, at, face)
	char.Archivable = true
	local m = char:Clone()
	char.Archivable = false
	m.Name = name
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("ForceField") or d:IsA("Highlight") then
			d:Destroy()
		end
	end
	local root = m:WaitForChild("HumanoidRootPart")
	local hum = m:WaitForChild("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	root.Anchored = true
	m:PivotTo(CFrame.lookAt(at + Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0),
		at + Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0) + face))
	m.Parent = stage
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	for _, t in animator:GetPlayingAnimationTracks() do t:Stop(0) end
	return m, root, animator
end
local me, root, animator = copy("Caster", S, Vector3.new(0, 0, -1))
for _, g in player.PlayerGui:GetChildren() do
	if g:IsA("ScreenGui") then g.Enabled = false end
end
FX.settings.shake = 0
FX.settings.impactFrames = false
FX.staged = true
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 70
if %s then Lighting.ClockTime = 0.5 end
-- the game's own camera code writes the camera every frame: this runs after it and puts the review's view back
local RunService = game:GetService("RunService")
pcall(function() RunService:UnbindFromRenderStep("FBReviewCam") end)
RunService:BindToRenderStep("FBReviewCam", Enum.RenderPriority.Last.Value + 5, function()
	local R = _G.FBR
	if R and R.camCF then
		local c = workspace.CurrentCamera
		c.CameraType = Enum.CameraType.Scriptable
		c.CFrame = R.camCF
		c.FieldOfView = 70
		c.Focus = CFrame.new(R.root.Position)
	end
end)
_G.FBR = { FX = FX, PowerFX = PowerFX, CombatRules = CombatRules, AnimIds = AnimIds, ArtsRegistry = ArtsRegistry,
	root = root, char = me, animator = animator, cam = cam, copy = copy, S = S, start = nil }
return string.format("ready kit=%%s art=%%s", tostring(kit:GetAttribute("EB_Ready")), tostring(kit:GetAttribute("EB_ArtReady")))
"""

CAST = r"""
local R = _G.FBR
local FX, PowerFX, CombatRules, AnimIds = R.FX, R.PowerFX, R.CombatRules, R.AnimIds
local power, move, index = "%s", "%s", %d
local spec = CombatRules.spec("power", power, move, index)
if not spec then return "ERROR no spec" end
local root = R.root
local aim = Vector3.new(0, 0, -1)
local reach, pointAt, hitTier = %f, %f, "%s"
local point = Vector3.new(root.Position.X, R.S.Y, root.Position.Z) + aim * pointAt
-- the clip (the element's chain for an M1 with no clip of its own)
local key = string.format("power:%%s:%%s:%%d", power, move, index)
local clipName = AnimIds.bySpec[key]
if not clipName and move == "m1" then
	local el = ({ fire = "Fire", water = "Water", earth = "Earth", air = "Air" })[spec.element or ""]
	clipName = el and (el .. "_M1_" .. index) or nil
end
local clip = clipName and AnimIds.clips[clipName]
local track = nil
if clip then
	local a = Instance.new("Animation")
	a.AnimationId = clip.id
	track = R.animator:LoadAnimation(a)
	track.Priority = Enum.AnimationPriority.Action4
	local w0 = os.clock()
	while track.Length == 0 and os.clock() - w0 < 6 do task.wait() end
end
if R.track then R.track:Stop(0) end
R.track = track
local dummy = nil
if hitTier ~= "" then
	if R.dummy then R.dummy:Destroy() end
	dummy = R.copy("Dummy", point, Vector3.new(0, 0, 1))
	R.dummy = dummy
end
FX.setTimeScale(0)
if track then
	track:Play(0)
	track:AdjustSpeed(0)
	track.TimePosition = 0
end
R.start = FX.now()
R.spec = spec
PowerFX.cast(R.char, spec, aim, point, 0)
if R.conn then R.conn:Disconnect() R.conn = nil end
local RunService = game:GetService("RunService")
local flying = nil
local hitDone = false
local firstHit = spec.hitAt + (spec.delay or 0)
R.conn = RunService.RenderStepped:Connect(function()
	local e = FX.now() - R.start
	if spec.kind == "projectile" then
		local speed = (spec.raw and spec.raw.speed) or 140
		if not flying and e >= spec.hitAt then
			local hand = R.char:FindFirstChild("RightHand")
			local o = (hand and hand.Position or root.Position) + aim * 1.5
			local radius = (spec.projectile and spec.projectile.radius) or (spec.raw and spec.raw.radius) or 1.5
			flying = { f = PowerFX.projectile(spec.id, radius, o, R.char), o = o, t = spec.hitAt, done = false }
		end
		if flying and not flying.done then
			local d = math.min((e - flying.t) * speed, reach)
			flying.f.part.CFrame = CFrame.lookAt(flying.o + aim * d, flying.o + aim * (d + 1))
			if d >= reach then
				flying.done = true
				flying.f.ended(flying.o + aim * d, dummy ~= nil, nil)
				firstHit = e
			end
		end
	end
	if dummy and not hitDone and e >= firstHit and (spec.kind ~= "projectile" or (flying and flying.done)) then
		hitDone = true
		local art = R.ArtsRegistry.get(power)
		local droot = dummy:FindFirstChild("HumanoidRootPart")
		if art and art.hit and droot then
			art.hit(dummy, spec, droot.Position, true, hitTier)
		end
	end
end)
return string.format("cast %%s hitAt=%%.3f dur=%%.3f clip=%%s len=%%.3f", spec.id, spec.hitAt, spec.duration,
	tostring(clipName), track and track.Length or 0)
"""

RUN_TO = r"""
local R = _G.FBR
local FX = R.FX
local target = %f
FX.setTimeScale(%f)
if R.track then R.track:AdjustSpeed(%f) end
local t0 = os.clock()
while FX.now() - R.start < target and os.clock() - t0 < 90 do task.wait() end
FX.setTimeScale(0)
if R.track then
	R.track:AdjustSpeed(0)
	if R.track.Length > 0 then R.track.TimePosition = math.min(target, R.track.Length - 1e-3) end
end
task.wait()
return string.format("at %%.3f", FX.now() - R.start)
"""

CAMERA = r"""
local R = _G.FBR
local p = R.root.Position
R.camCF = CFrame.lookAt(p + Vector3.new(%f, %f, %f), p + Vector3.new(%f, %f, %f))
task.wait()
task.wait()
return "cam"
"""

RESET = r"""
local R = _G.FBR
if R then
	if R.conn then R.conn:Disconnect() R.conn = nil end
	R.FX.setTimeScale(8)
	task.wait(1.2)
	R.FX.setTimeScale(1)
	if R.track then R.track:Stop(0) end
end
return "reset"
"""

DONE = r"""
local R = _G.FBR
local Players = game:GetService("Players")
pcall(function() game:GetService("RunService"):UnbindFromRenderStep("FBReviewCam") end)
if R then
	if R.conn then R.conn:Disconnect() end
	R.FX.setTimeScale(1)
	R.FX.staged = false
end
local stage = workspace:FindFirstChild("_FBReview")
if stage then stage:Destroy() end
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Custom
for _, g in Players.LocalPlayer.PlayerGui:GetChildren() do
	if g:IsA("ScreenGui") then g.Enabled = true end
end
_G.FBR = nil
return "done"
"""


def run(c, sid, code, dm="Client"):
    out = c.call("execute_luau", {"code": code, "datamodel_type": dm, "studio_id": sid})
    if out.startswith("ERROR") or "ERROR no spec" in out:
        raise SystemExit(out[:1200])
    return out


def shoot(c, sid, path):
    c.image_path = path
    out = c.call("screen_capture", {"capture_id": "ScreenCapture_1", "studio_id": sid})
    if "saved" not in out:
        raise SystemExit("capture failed: " + out[:300])


def tile(path, label, w=640):
    im = Image.open(path).convert("RGB")
    h = int(im.height * w / im.width)
    im = im.resize((w, h), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 8 + 7 * len(label), 18), fill=(20, 20, 24))
    d.text((4, 3), label, fill=(255, 255, 255))
    return im


def sheet(tiles, path, cols=3):
    w, h = tiles[0].size
    cols = min(cols, len(tiles))
    rows = (len(tiles) + cols - 1) // cols
    out = Image.new("RGB", (cols * w + (cols - 1) * 2, rows * h + (rows - 1) * 2), (10, 10, 12))
    for i, t in enumerate(tiles):
        out.paste(t, ((i % cols) * (w + 2), (i // cols) * (h + 2)))
    out.save(path, quality=88)


def main():
    a = sys.argv[1:]
    if a and a[0] == "done":
        c = Client()
        print(run(c, studio_id(c), DONE))
        c.p.terminate()
        return
    if len(a) < 2:
        raise SystemExit(__doc__)
    power, move = a[0], a[1]
    index = int(a[2]) if len(a) > 2 and a[2].isdigit() else 1
    opt = lambda k, d=None: a[a.index(k) + 1] if k in a else d  # noqa: E731
    views = opt("--views", "game").split(",")
    times = [float(x) for x in opt("--times", "0.15,0.3,0.45,0.7,1.1,1.8").split(",")]
    floor = FLOORS[opt("--floor", "grass")]
    c = Client()
    sid = studio_id(c)
    print(run(c, sid, SETUP % (*STAGE, floor[0], *floor[1], "true" if "--night" in a else "false")))
    os.makedirs(os.path.join(OUT, "raw"), exist_ok=True)
    tiles = {v: [] for v in views}
    print(run(c, sid, CAST % (power, move, index, float(opt("--reach", "40")), float(opt("--point", "24")),
                              opt("--hit", ""))))
    name = f"{power}_{move}" + (f"_{index}" if move == "m1" else "") + opt("--tag", "")
    for t in times:
        print(run(c, sid, RUN_TO % (t, SLOW, SLOW)), end=" ", flush=True)
        for v in views:
            (ex, ey, ez), (lx, ly, lz) = VIEWS[v]
            run(c, sid, CAMERA % (ex, ey, ez, lx, ly, lz))
            p = os.path.join(OUT, "raw", f"{name}_{v}_{int(round(t * 1000)):05d}.png")
            shoot(c, sid, p)
            tiles[v].append(tile(p, f"{t:.2f}s"))
    print()
    run(c, sid, RESET)
    for v in views:
        out = os.path.join(OUT, f"{name}_{v}.jpg")
        sheet(tiles[v], out)
        print("sheet", out)
    c.p.terminate()


if __name__ == "__main__":
    main()
