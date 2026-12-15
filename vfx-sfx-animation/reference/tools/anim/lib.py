"""Authoring helpers and the clip registry for Elementborn's R15 clips.

Every move clip is authored to the server's frame data (CombatRules, dumped to out/specs.json by
`lune run tools/dump_specs`): the contact pose lands exactly on the spec's hit frame, the clip lasts the spec's
duration. Bible Section 16: startup / active / recovery, contact held 1 to 3 frames, anticipation before every
strike, overshoot and settle after it, finishers and ultimates never cancel.

Key modes (pose.interp): None = smooth Hermite through the key, "hold" = settle into and out of it, "snap" =
fast in with a soft landing (strikes), "windup" = slow start into the key (anticipation), "linear".
"""
import json
import math
import os

import numpy as np

import pose as P
from pose import V, ANKLE_Y, FPS, with_, interp, curve

HERE = os.path.dirname(os.path.abspath(__file__))
SPECS = json.load(open(os.path.join(HERE, "out", "specs.json")))


def spec(key):
    """A move's frame data from CombatRules: slot:item:move:index (index 1 for skills)."""
    s = SPECS[key]
    return {**s, "hitF": round(s["hitAt"] * FPS), "durF": max(1, round(s["duration"] * FPS)),
            "actF": round(s["activeFor"] * FPS)}


# ------------------------------------------------------------------ registry

CLIPS = {}
# keyed kinds: which joints a clip writes, and the ones it passes through at weight 0 to reach them
ALL = ["Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow",
       "RightWrist", "LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle"]
UPPER = ["Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist"]
KEYED = {"all": (ALL, []), "upper": (UPPER, ["Root"])}


def clip(name, frames, fn, *, loop=False, priority="Action", keyed="all", hands="ut", markers=None,
         kind="foot", spec_key=None, note=""):
    """Register a clip. fn(t) -> pose. frames = length in frames (the clip runs frames + 1 keyframes)."""
    assert name not in CLIPS, name
    CLIPS[name] = {"name": name, "fn": fn, "frames": frames, "loop": loop, "priority": priority,
                   "keyed": keyed, "hands": hands, "markers": markers or {}, "kind": kind,
                   "spec": spec_key, "note": note}


BAKED_FPS = 60


def baked(name, src, length, anchors, *, priority="Action", markers=None, kind="foot", spec_key=None, note="",
          prop=None, walk=None):
    """Register a clip cut from one of the owner's hand-made clips (art/anim/baked/<src>.json, pulled by baked.py).
    anchors: [(clip seconds, source seconds)] from 0 to `length`; baked.time_map runs a smooth monotone curve
    through them, so the hand-made motion is cut and retimed to the move's frame data without being re-posed.
    loop: a looping clip (an idle or walk from art/anim/gen.py, its seam already blended by retarget.loop).
    Written at BAKED_FPS; build.py checks it like any clip, minus the IK."""
    assert name not in CLIPS, name
    assert anchors[0][0] == 0 and abs(anchors[-1][0] - length) < 1e-6, (name, anchors)
    CLIPS[name] = {"name": name, "fn": None, "frames": round(length * BAKED_FPS), "fps": BAKED_FPS, "loop": loop,
                   "priority": priority, "keyed": "all", "hands": "ut", "markers": markers or {}, "kind": kind,
                   "spec": spec_key, "note": note, "prop": prop, "walk": walk, "after": None,
                   "baked": {"src": src, "anchors": anchors}}


def K(frame, p, mode=None):
    return (frame / FPS, p, mode) if mode else (frame / FPS, p)


def timeline(keys, loop=None, post=None):
    """fn(t) through key poses; post(t, pose) may add procedural layers (breath, shake)."""
    def fn(t):
        d = interp(keys, t, loop)
        return post(t, d) if post else d
    return fn


def hit_markers(s, extra=None):
    """The markers every move clip carries: Hit on the spec's hit frame (and each pulse), End."""
    m = {"Hit": s["hitF"] / FPS, "End": s["durF"] / FPS}
    if extra:
        m.update(extra)
    return m


# ------------------------------------------------------------------ the body's base poses

def guard(**k):
    """The fighting guard, upper body (hands in UpperTorso space): bladed a little to the right (left side
    forward), fists up at chin height in front of the face, elbows tucked, eyes on the target."""
    base = dict(
        waist=(3, -12, 0), neck=(-3, 12, 0),
        wL=(-0.32, 0.72, -1.28), pL=(-0.45, -1, 0.15), hL=(0.05, 0.75, -0.66),
        wR=(0.48, 0.6, -1.08), pR=(0.55, -1, 0.25), hR=(-0.08, 0.75, -0.66),
    )
    base.update(k)
    return P.pose(**base)


def stance(**k):
    """The full-body fighting stance: orthodox (left foot forward), knees bent, hips turned a little right,
    weight centred, the guard up."""
    base = dict(
        rootP=(0, -0.3, 0.05), rootR=(4, -16, 0),
        waist=(2, 4, 0), neck=(-3, 12, 0),
        aL=(-0.42, ANKLE_Y, -0.62), kL=(-0.15, 0.1, -1), ftL=(0, -8, 0),
        aR=(0.62, ANKLE_Y, 0.52), kR=(0.3, 0.1, -1), ftR=(0, -38, 0),
        wL=(-0.32, 0.72, -1.28), pL=(-0.45, -1, 0.15), hL=(0.05, 0.75, -0.66),
        wR=(0.48, 0.6, -1.08), pR=(0.55, -1, 0.25), hR=(-0.08, 0.75, -0.66),
    )
    base.update(k)
    return P.pose(**base)


def square(**k):
    """A square, wide, rooted stance (both feet level, knees out): earth, casting, ultimates."""
    base = dict(
        rootP=(0, -0.55, 0.05), rootR=(6, 0, 0), waist=(0, 0, 0), neck=(-5, 0, 0),
        aL=(-0.95, ANKLE_Y, -0.05), kL=(-0.7, 0.1, -1), ftL=(0, 22, 0),
        aR=(0.95, ANKLE_Y, -0.05), kR=(0.7, 0.1, -1), ftR=(0, -22, 0),
        wL=(-0.55, 0.35, -1.1), pL=(-0.6, -1, 0.2), hL=(0.1, 0.6, -0.8),
        wR=(0.55, 0.35, -1.1), pR=(0.6, -1, 0.2), hR=(-0.1, 0.6, -0.8),
    )
    base.update(k)
    return P.pose(**base)


def arm(d, side, w, p=None, h=None, t=None):
    """Set one arm of a pose (side "R" or "L"): wrist target, elbow pole, fingertip direction, prop axis."""
    d = with_(d)
    d["w" + side] = V(*w)
    if p is not None:
        d["p" + side] = P.unit(V(*p))
    if h is not None:
        d["h" + side] = P.unit(V(*h))
    if t is not None:
        d["t" + side] = P.unit(V(*t))
    return d


def leg(d, side, a, k=None, ft=None):
    d = with_(d)
    d["a" + side] = V(*a)
    if k is not None:
        d["k" + side] = V(*k)
    if ft is not None:
        d["ft" + side] = V(*ft)
    return d


def body(d, rootP=None, rootR=None, waist=None, neck=None, spin=None):
    d = with_(d)
    for k, v in (("rootP", rootP), ("rootR", rootR), ("waist", waist), ("neck", neck), ("spin", spin)):
        if v is not None:
            d[k] = V(*v)
    return d


def step(t, start, plan, height=0.25):
    """A foot's ankle target: planted at `start`, moved only while lifted. plan: [(t0, t1, to)] in frames."""
    p = V(*start)
    for t0, t1, to in plan:
        t0, t1 = t0 / FPS, t1 / FPS
        to = V(*to)
        if t <= t0:
            return p
        if t < t1:
            k = P.smooth((t - t0) / (t1 - t0))
            return p + (to - p) * k + V(0, height * math.sin(k * math.pi), 0)
        p = to
    return p


def breath(t, d, amp=1.0, period=2.0):
    """A slow breath on top of a held pose: the chest rises, the head settles."""
    a = math.sin(2 * math.pi * t / period)
    d = with_(d)
    d["waist"] = d["waist"] + V(-1.2 * amp * a, 0, 0)
    d["neck"] = d["neck"] + V(0.8 * amp * a, 0, 0)
    return d


def shake(t, d, amp, freq=26.0, until=None):
    """A short impact shake on the torso (decays to nothing by `until` seconds)."""
    if until is not None and t > until:
        return d
    k = 1.0 if until is None else max(0.0, 1 - t / until)
    d = with_(d)
    d["waist"] = d["waist"] + V(amp * k * math.sin(t * freq), amp * 0.6 * k * math.sin(t * freq * 1.3), 0)
    return d


def ft(frame):
    return frame / FPS
