"""The owner's hand-made clips (Animation Editor, art/anim/workshop): pull them out of Studio as sampled joint
Transforms so they can be cut, retimed and given markers like any other clip.

  python3 art/anim/baked.py pull <name> <assetId> [Brawler|Sword]   -> art/anim/baked/<name>.json
  python3 art/anim/baked.py info <name>                             speeds and reach per frame (where it strikes)

Pulling runs in the AnimWorkshop place (its own Studio window, so it needs no Studio lock): the clip is loaded on
the workshop rig, stepped in Edit mode (Animator:StepAnimations) at SAMPLE fps, and every Motor6D.Transform is read,
plus the world CFrame of the parts that strike (relative to the HumanoidRootPart). Transforms are what Roblox
computes from the clip, so easing and missing poses come out exactly as the clip plays.
"""
import json
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
sys.path.insert(0, HERE)
from studio_mcp import Client  # noqa: E402
import rig  # noqa: E402

SAMPLE = 60
OUT = os.path.join(HERE, "baked")
PARTS = ["Head", "UpperTorso", "LowerTorso", "LeftHand", "RightHand", "LeftFoot", "RightFoot", "Blade"]

LOAD_LUA = """
local KSP = game:GetService("KeyframeSequenceProvider")
local rig = workspace:FindFirstChild("%s")
local animator = rig.Humanoid:FindFirstChildOfClass("Animator")
for _, t in animator:GetPlayingAnimationTracks() do t:Stop(0) end
animator:StepAnimations(0)
local ks = KSP:GetKeyframeSequenceAsync("rbxassetid://%s")
local anim = Instance.new("Animation")
anim.AnimationId = KSP:RegisterKeyframeSequence(ks)
local track = animator:LoadAnimation(anim)
local t0 = os.clock()
while track.Length == 0 and os.clock() - t0 < 5 do task.wait() end
track:Play(0)
track:AdjustSpeed(0)
track.TimePosition = 0
animator:StepAnimations(0)
return string.format("%%.6f %%s %%s", track.Length, tostring(ks.Loop), ks.Priority.Name)
"""

SAMPLE_LUA = """
local rig = workspace:FindFirstChild("%s")
local animator = rig.Humanoid.Animator
local track = animator:GetPlayingAnimationTracks()[1]
local joints = {}
for _, d in rig:GetDescendants() do
	if d:IsA("Motor6D") then joints[d.Name] = d end
end
local hrp = rig.HumanoidRootPart
local names = { %s }
local function cf(c)
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = c:GetComponents()
	return { x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 }
end
local out = {}
for _, t in { %s } do
	track.TimePosition = math.min(t, track.Length - 1e-4)
	animator:StepAnimations(0)
	local fr = { j = {}, p = {} }
	for n, m in joints do fr.j[n] = cf(m.Transform) end
	for _, n in names do
		local p = rig:FindFirstChild(n, true)
		if p then fr.p[n] = cf(hrp.CFrame:ToObjectSpace(p.CFrame)) end
	end
	table.insert(out, fr)
end
return game:GetService("HttpService"):JSONEncode(out)
"""


def workshop(c):
    for st in json.loads(c.call("list_roblox_studios", {}))["studios"]:
        if "AnimWorkshop" in (st["name"] or ""):
            return st["id"]
    raise SystemExit("the AnimWorkshop place isn't open in Studio (see art/anim/workshop/README.md)")


def run(c, sid, code):
    out = c.call("execute_luau", {"code": code, "datamodel_type": "Edit", "studio_id": sid})
    if out.startswith("ERROR"):
        raise SystemExit(out[:600])
    return out


def pull(name, asset, rig_name="Brawler"):
    c = Client()
    sid = workshop(c)
    length, loop, prio = run(c, sid, LOAD_LUA % (rig_name, asset)).split()
    length = float(length)
    n = int(math.floor(length * SAMPLE + 1e-6)) + 1
    times = [i / SAMPLE for i in range(n)]
    frames = []
    names = ", ".join(f'"{p}"' for p in PARTS)
    for k in range(0, n, 30):
        chunk = ", ".join(f"{t:.6f}" for t in times[k:k + 30])
        frames += json.loads(run(c, sid, SAMPLE_LUA % (rig_name, names, chunk)))
    c.p.terminate()
    os.makedirs(OUT, exist_ok=True)
    d = {"name": name, "asset": int(asset), "rig": rig_name, "length": length, "loop": loop == "true",
         "priority": prio, "fps": SAMPLE, "frames": [f["j"] for f in frames], "parts": [f["p"] for f in frames]}
    json.dump(d, open(os.path.join(OUT, name + ".json"), "w"))
    print(f"pulled {name} ({asset}): {n} samples, {length:.3f} s, loop {loop}, {prio}")


def load(name):
    return json.load(open(os.path.join(OUT, name + ".json")))


def pos(m):
    return np.array(m[:3])


# ------------------------------------------------------------------ cutting and retiming (build.py)

FPS = 60   # baked clips are written at 60 fps: retimed hand-made motion keeps every source key through the fast parts
_cache = {}


def mat(v):
    return rig.m4(np.array(v[3:], float).reshape(3, 3), v[:3])


def source(name):
    if name not in _cache:
        d = load(name)
        _cache[name] = (d["fps"], [{j: mat(v) for j, v in fr.items()} for fr in d["frames"]])
    return _cache[name]


def time_map(anchors):
    """[(clip time, source time)] -> source time of any clip time, through a monotone cubic (Fritsch-Carlson), so
    the speed changes smoothly across anchors instead of jumping. Equal source times in a row make a held pose."""
    xs = np.array([a[0] for a in anchors], float)
    ys = np.array([a[1] for a in anchors], float)
    h = np.diff(xs)
    dl = np.diff(ys) / h
    m = np.zeros(len(xs))
    m[0], m[-1] = dl[0], dl[-1]
    for i in range(1, len(xs) - 1):
        if dl[i - 1] * dl[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / dl[i - 1] + w2 / dl[i])

    def f(t):
        i = int(np.clip(np.searchsorted(xs, t) - 1, 0, len(xs) - 2))
        s = (t - xs[i]) / h[i]
        s2, s3 = s * s, s * s * s
        return float((2 * s3 - 3 * s2 + 1) * ys[i] + (s3 - 2 * s2 + s) * h[i] * m[i]
                     + (-2 * s3 + 3 * s2) * ys[i + 1] + (s3 - s2) * h[i] * m[i + 1])
    return f


def clip_time(anchors, s):
    """The clip time at which the source reaches s (the inverse of time_map), for markers placed on the source."""
    f = time_map(anchors)
    lo, hi = anchors[0][0], anchors[-1][0]
    for _ in range(40):
        mid = (lo + hi) / 2
        lo, hi = (mid, hi) if f(mid) < s else (lo, mid)
    return round((lo + hi) / 2, 4)


def transforms(name, s):
    """{joint: 4x4 Transform} of a pulled clip at source time s, slerped between its samples."""
    fps, frames = source(name)
    x = min(max(s * fps, 0.0), len(frames) - 1.0)
    i = min(int(x), len(frames) - 2)
    k = x - i
    return {j: rig.cf_lerp(frames[i][j], frames[i + 1][j], k) for j in frames[i]}


def render(c):
    """A baked clip's frames as build.frames_of returns them: [(t, None, T, parts, 0.0)] at FPS."""
    b = c["baked"]
    f = time_map(b["anchors"])
    out = []
    for i in range(c["frames"] + 1):
        t = i / FPS
        T = transforms(b["src"], f(t))
        out.append((t, None, T, rig.fk(T), 0.0))
    return out


def yaw_of(r):
    """The yaw (degrees, about +Y) of a rotation taken as yaw, then pitch, then roll (rig.eul)."""
    return math.degrees(math.atan2(r[0, 2], r[2, 2]))


def walk(c, joints):
    """The walking copy's upper-body frames (walk="fold"): the hips' yaw moved into the waist, so the chest turns
    as far as it does in the full-body clip while the legs walk."""
    out = []
    for _, _, T, _, _ in render(c):
        root = T["Root"][:3, :3]
        y = rig.ry(yaw_of(root))
        T = dict(T)
        T["Waist"] = rig.m4(y @ T["Waist"][:3, :3], T["Waist"][:3, 3])
        out.append({j: [float(x) for x in (*T[j][:3, 3], *T[j][:3, :3].reshape(-1))] for j in joints})
    return out


def info(name):
    """Per sample: each striking part's speed (studs/s) and reach from the chest, to find the strikes."""
    d = load(name)
    fps = d["fps"]
    watch = [p for p in ("LeftHand", "RightHand", "LeftFoot", "RightFoot", "Blade") if p in d["parts"][0]]
    prev = None
    print(f"{name}: {d['length']:.3f} s at {fps} fps   speed studs/s | reach from chest | hips yaw")
    for i, ps in enumerate(d["parts"]):
        chest = pos(ps["UpperTorso"])
        row = []
        for p in watch:
            v = 0.0 if prev is None else float(np.linalg.norm(pos(ps[p]) - pos(prev[p]))) * fps
            row.append(f"{p[:5]} {v:5.1f} {np.linalg.norm(pos(ps[p]) - chest):4.2f}")
        lt = ps["LowerTorso"]
        yaw = math.degrees(math.atan2(-lt[5], lt[11]))   # LowerTorso look (-Z) yaw relative to the HRP
        print(f"{i:3d} {i / fps:5.3f}  " + "  ".join(row) + f"  hips {yaw:6.1f}")
        prev = ps


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "pull":
        pull(a[1], a[2], a[3] if len(a) > 3 else "Brawler")
    elif a[0] == "info":
        info(a[1])
