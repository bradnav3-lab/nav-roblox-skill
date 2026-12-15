"""The clips of the 2026-12-04 overhaul (Tide, Stone, Flame, Gust and Sand): pick a Surge take for each move by its
numbers, cut it onto the move's own frame data, draw it, export it, upload it, and switch the game to it.

  python3 art/anim/arts.py pick [Clip ...]     score every take of each clip's batch, print the table, cut the best
                                               (or the one named in PICK), draw art/anim/out/review/arts_<group>.png
  python3 art/anim/arts.py export [Clip ...]   + art/anim/out/arts/<Clip>.rbxmx and <Clip>_U.rbxmx
  python3 art/anim/arts.py upload [Clip ...]   + upload what changed (Open Cloud), record ids in
                                               art/anim/out/arts/ids.json, and write each new id into
                                               src/shared/AnimIds.luau and art/anim/out/ids.json

Why its own tool (like art/anim/bag.py): the recovered build.py cannot build clips cut from takes, and
tools/gen_anims.py would drop the 360 fight clips art/anim/out/ids.json no longer holds. This one changes only the
`id` of the clips it uploads: each clip keeps its name, its length and its markers (the server's frame data does not
move), and the entry it replaces is kept in art/anim/out/arts/previous.json so any clip can be put back.

How a clip is cut (docs/ANIM_VFX_GUIDE.md 1.7, 1.9): the contact is where the striking part stops after its fastest
moment (the arm locked out); it lands on the clip's Hit marker; the wind-up before it plays up to 2.4 times as fast
as the take; a slow kime holds the contact; then the take's own recovery. The upper-body copy a walking caster
plays (<Clip>_U) is the same frames on the upper joints only.
"""
import hashlib
import json
import math
import os
import re
import sys
import types

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, "tools"))

_stub = types.ModuleType("clips")
_stub.ALLOW = {}
sys.modules.setdefault("clips", _stub)

import rig  # noqa: E402
from lib import ALL, UPPER  # noqa: E402

BAKED = os.path.join(HERE, "baked")
OUT = os.path.join(HERE, "out", "arts")
ANIMIDS = os.path.join(ROOT, "src", "shared", "AnimIds.luau")
FPS = 30

# clip: (batches, the part that strikes ("hands" = whichever hand is faster), kind)
#   kind "strike": a blow held at the target; "cast": a gather and a release; "kick": the foot; "spin": a turning kick
CLIPS = {
    "Fire_M1_1": (["Gen_FlM1"], "LeftHand", "strike"),
    "Fire_M1_2": (["Gen_FlM2"], "RightHand", "strike"),
    "Fire_M1_3": (["Gen_FlM3"], "LeftHand", "strike"),
    "Fire_M1_4": (["Gen_FlM4"], "RightFoot", "kick"),
    "Flame_Z_FireFist": (["Gen_FlZb", "Gen_FlZ"], "RightHand", "strike"),
    "Flame_X_Fireball": (["Gen_FlX"], "hands", "cast"),
    "Flame_C_FlameRing": (["Gen_FlC"], "hands", "cast"),
    "Flame_V_InfernoPillar": (["Gen_FlV"], "hands", "cast"),
    "Water_M1_1": (["Gen_TiM1"], "RightHand", "strike"),
    "Water_M1_2": (["Gen_TiM2"], "LeftHand", "strike"),
    "Water_M1_3": (["Gen_TiM3"], "hands", "strike"),
    "Water_M1_4": (["Gen_TiM4"], "hands", "strike"),
    "Tide_Z_WaterWhip": (["Gen_TiZ"], "RightHand", "strike"),
    "Tide_X_TideBolt": (["Gen_TiX"], "RightHand", "strike"),
    "Tide_C_Undertow": (["Gen_TiC"], "hands", "cast"),
    "Tide_V_RogueWave": (["Gen_TiV"], "hands", "cast"),
    "Earth_M1_1": (["Gen_StM1"], "RightHand", "strike"),
    "Earth_M1_2": (["Gen_StM2"], "LeftHand", "strike"),
    "Earth_M1_3": (["Gen_StM3"], "RightHand", "strike"),
    "Earth_M1_4": (["Gen_StM4"], "RightFoot", "kick"),
    "Stone_Z_RockPunch": (["Gen_StZ"], "RightHand", "strike"),
    "Stone_X_BoulderToss": (["Gen_StX"], "hands", "cast"),
    "Stone_C_StoneWall": (["Gen_StC"], "hands", "cast"),
    "Stone_V_PillarBarrage": (["Gen_StV"], "hands", "cast"),
    "Air_M1_1": (["Gen_GuM1"], "RightHand", "strike"),
    "Air_M1_2": (["Gen_GuM2"], "LeftHand", "strike"),
    "Air_M1_3": (["Gen_GuM3"], "RightHand", "strike"),
    "Air_M1_4": (["Gen_GuM4"], "RightFoot", "spin"),
    "Gust_Z_AirPalm": (["Gen_GuZ"], "RightHand", "strike"),
    "Gust_X_GustShot": (["Gen_GuX"], "hands", "cast"),
    "Gust_C_AirShield": (["Gen_GuC"], "hands", "cast"),
    "Gust_V_Tornado": (["Gen_GuV"], "hands", "cast"),
    "Sand_Z_SandWhip": (["Gen_SaZ"], "LeftHand", "strike"),
    "Sand_X_Sandblast": (["Gen_SaX"], "hands", "cast"),
    "Sand_C_QuicksandPit": (["Gen_SaC"], "RightHand", "cast"),
    "Sand_V_DesertStorm": (["Gen_SaV"], "hands", "cast"),
}
GROUPS = {"flame": ["Fire_M1", "Flame_"], "tide": ["Water_M1", "Tide_"], "stone": ["Earth_M1", "Stone_"],
          "gust": ["Air_M1", "Gust_"], "sand": ["Sand_"]}

# a take chosen by eye over the best score (clip: take), and a contact moved by hand (clip: seconds in the take)
PICK = {}
CONTACT = {}

# What ships (2026-12-04). Every batch was scored and its best take cut and drawn (out/review/arts_*.png), and only
# the clips whose take is clearly strong go to the game: a fast committed strike or release (the striking part
# peaks at 28 studs/s or more), a held contact, a body that reads from behind. The other batches came back slow or
# nearly still (the Fireball's hands peak at 2 studs/s, the Gust Shot's at 10, the Tornado's at 5, the Boulder
# Toss's at 11): a still take is worse than the clip the game has, so those moves keep their clips, as do the
# mobility moves (their bodies are carried or hidden) and the fire, water and earth punch chains (tuned to swing
# into one another in Elementborn: a blind re-cut would break the chain).
SHIP = ["Flame_Z_FireFist", "Flame_C_FlameRing", "Flame_V_InfernoPillar",
        "Tide_Z_WaterWhip", "Tide_V_RogueWave",
        "Stone_Z_RockPunch", "Stone_V_PillarBarrage",
        "Gust_Z_AirPalm", "Air_M1_2", "Air_M1_3", "Air_M1_4",
        "Sand_Z_SandWhip", "Sand_X_Sandblast", "Sand_C_QuicksandPit"]


# ------------------------------------------------------------------ the game's entries

def entries():
    """{clip: {id, length, markers}} read from src/shared/AnimIds.luau."""
    src = open(ANIMIDS).read()
    out = {}
    for m in re.finditer(r'^\t(\w+) = \{\n\t\tid = "rbxassetid://(\d+)",\n\t\tlength = ([\d.]+),\n\t\tloop = (\w+),\n'
                         r'\t\tpriority = "(\w+)",\n\t\tupper = (\w+),\n\t\tmarkers = \{([^}]*)\},', src, re.M):
        marks = {k: float(v) for k, v in re.findall(r"(\w+) = ([\d.]+)", m.group(7))}
        out[m.group(1)] = {"id": int(m.group(2)), "length": float(m.group(3)), "loop": m.group(4) == "true",
                           "priority": m.group(5), "upper": m.group(6) == "true", "markers": marks}
    return out


# ------------------------------------------------------------------ reading a take

def load(take):
    d = json.load(open(os.path.join(BAKED, take + ".json")))
    frames = [{j: rig.m4(np.array(v[3:], float).reshape(3, 3), v[:3]) for j, v in fr.items()} for fr in d["frames"]]
    parts = [{p: np.array(v[:3], float) for p, v in ps.items()} for ps in d["parts"]]
    yaw = [math.degrees(math.atan2(-ps["UpperTorso"][5], ps["UpperTorso"][11])) for ps in d["parts"]]
    return d["fps"], frames, parts, np.degrees(np.unwrap(np.radians(yaw)))


def measure(take, part, kind, hit_at):
    """The take's strike: when it lands, how hard, how far out, how readable from behind; and a score."""
    fps, frames, parts, yaw = load(take)
    n = len(parts)
    names = ["LeftHand", "RightHand"] if part == "hands" else [part]
    pos = {p: np.array([f[p] for f in parts]) for p in names + ["Head", "UpperTorso", "LowerTorso"]}
    speed = np.zeros(n)
    which = [names[0]] * n
    for p in names:
        s = np.r_[0, np.linalg.norm(np.diff(pos[p], axis=0), axis=1) * fps]
        for i in range(n):
            if s[i] > speed[i]:
                speed[i], which[i] = s[i], p
    # the fastest moment, leaving room for a wind-up before it and a hold after it
    lo = int(max(0.25, hit_at * 0.9) * fps)
    hi = n - int(0.2 * fps)
    if hi <= lo:
        lo, hi = 1, n - 1
    ip = lo + int(np.argmax(speed[lo:hi]))
    peak = float(speed[ip])
    tc = ip
    for j in range(ip + 1, min(n, ip + int(0.22 * fps) + 1)):
        tc = j
        if speed[j] < 0.38 * peak:
            break
    striker = which[ip]
    if take.rsplit("_", 1)[0] and CONTACT.get("_take_" + take):
        tc = int(round(CONTACT["_take_" + take] * fps))
    p = pos[striker][tc]
    chest = pos["UpperTorso"][tc]
    reach = float(np.linalg.norm(p - chest))
    forward = float(-(p[2] - chest[2]))
    off_head = float(abs(p[0] - pos["Head"][tc][0]))
    turn = float(yaw.max() - yaw.min())
    drift = float(np.linalg.norm((pos["LowerTorso"] - pos["LowerTorso"][0])[:, [0, 2]], axis=1).max())
    held = 0
    for j in range(tc, n):
        if speed[j] > 0.3 * peak:
            break
        held += 1
    score = min(reach, 4.2) + 0.035 * min(peak, 70) + 0.25 * min(held / fps, 0.4) / 0.4
    if kind == "strike":
        score += 0.5 * min(max(forward, 0), 3) / 3 + 0.4 * min(off_head, 2)
    if kind != "spin" and turn > 200:
        score -= 2.5          # the model spun the body round
    score -= 0.6 * max(0, drift - 0.6)
    if tc / fps < hit_at * 1.05:
        score -= 1.5          # no room for the wind-up
    return {"take": take, "fps": fps, "n": n, "tc": tc / fps, "peak": peak, "reach": reach, "forward": forward,
            "off_head": off_head, "turn": turn, "drift": drift, "held": held / fps, "striker": striker,
            "score": score}


# ------------------------------------------------------------------ cutting

def anchors_for(m, length, hit_at, kind):
    """[(clip seconds, take seconds)]: the wind-up, the contact on the hit frame, a slow kime, the recovery."""
    take_len = (m["n"] - 1) / m["fps"]
    tc = m["tc"]
    kime = 0.07 if hit_at < 0.25 else 0.1 if hit_at < 0.6 else 0.3
    wind = min(tc, hit_at * (2.3 if hit_at < 0.6 else 1.7))
    t0 = max(0.0, tc - wind)
    t_k = min(take_len - 0.02, tc + (0.035 if hit_at < 0.6 else 0.12))
    rest = max(0.05, length - hit_at - kime)
    t_end = min(take_len, t_k + rest * 1.35)
    if t_end <= t_k + 0.02:
        t_end = min(take_len, t_k + 0.03)
    return [(0.0, t0), (hit_at, tc), (hit_at + kime, t_k), (length, t_end)]


def time_map(anchors):
    import baked
    return baked.time_map(anchors)


def cut(take, anchors, length):
    """The take's joint transforms resampled along the anchors at FPS: [{joint: 4x4}]."""
    fps, frames, _, _ = load(take)
    f = time_map(anchors)
    out = []
    count = int(round(length * FPS))
    for i in range(count + 1):
        s = min(max(f(i / FPS), 0.0), (len(frames) - 1) / fps) * fps
        a = int(math.floor(s))
        b = min(a + 1, len(frames) - 1)
        k = s - a
        out.append({j: rig.cf_lerp(frames[a][j], frames[b][j], k) for j in ALL})
    return out


def as_data(frames, entry, upper):
    keyed, passing = (UPPER, ["Root"]) if upper else (ALL, [])
    return {"fps": FPS, "loop": False, "priority": entry["priority"], "length": entry["length"], "keyed": keyed,
            "pass": passing, "markers": entry["markers"], "spec": None,
            "frames": [{j: [float(x) for x in (*T[j][:3, 3], *T[j][:3, :3].reshape(-1))] for j in keyed}
                       for T in frames]}


# ------------------------------------------------------------------ pick

def pick(only):
    import glob
    have = entries()
    os.makedirs(OUT, exist_ok=True)
    picks_path = os.path.join(OUT, "picks.json")
    picks = json.load(open(picks_path)) if os.path.exists(picks_path) else {}
    for clip, (batches, part, kind) in CLIPS.items():
        if only and clip not in only:
            continue
        e = have[clip]
        hit_at = e["markers"]["Hit"]
        rows = []
        for b in batches:
            for fp in sorted(glob.glob(os.path.join(BAKED, b + "_[0-9]*.json"))):
                rows.append(measure(os.path.basename(fp)[:-5], part, kind, hit_at))
        rows.sort(key=lambda r: -r["score"])
        best = next((r for r in rows if r["take"] == PICK.get(clip)), rows[0])
        if clip in CONTACT:
            best = {**best, "tc": CONTACT[clip]}
        anchors = anchors_for(best, e["length"], hit_at, kind)
        picks[clip] = {"take": best["take"], "anchors": anchors, "part": best["striker"], "kind": kind,
                       "tc": round(best["tc"], 3), "score": round(best["score"], 2),
                       "others": [(r["take"], round(r["score"], 2)) for r in rows[:4]]}
        print(f"{clip:24s} {best['take']:11s} contact {best['tc']:.2f}s peak {best['peak']:4.0f} reach {best['reach']:.1f} "
              f"fwd {best['forward']:+.1f} offHead {best['off_head']:.1f} turn {best['turn']:3.0f} held {best['held']:.2f} "
              f"score {best['score']:.2f} | wind-up x{(best['tc'] - anchors[0][1]) / max(hit_at, 1e-3):.1f} | next "
              + " ".join(f"{t.split('_')[-1]}:{s:.1f}" for t, s in picks[clip]["others"][1:]))
    json.dump(picks, open(picks_path, "w"), indent=1)
    return picks


def sheets(picks, only):
    import sketch as S
    from PIL import Image, ImageDraw
    S.S, S.W = 40, 250
    have = entries()
    os.makedirs(os.path.join(HERE, "out", "review"), exist_ok=True)
    for group, prefixes in GROUPS.items():
        names = [c for c in CLIPS if any(c.startswith(p) for p in prefixes) and (not only or c in only)]
        if not names:
            continue
        rows = []
        for clip in names:
            e = have[clip]
            frames = cut(picks[clip]["take"], [tuple(a) for a in picks[clip]["anchors"]], e["length"])
            hit = int(round(e["markers"]["Hit"] * FPS))
            n = len(frames) - 1
            idx = sorted(set([0, hit // 2, max(0, hit - 2), hit, min(n, hit + 2), min(n, hit + (n - hit) // 3),
                              min(n, hit + 2 * (n - hit) // 3), n]))
            for view in ("game", "side"):
                row = []
                for i in idx:
                    tag = " HIT" if i == hit else ""
                    row.append(S.draw(rig.fk(frames[i]), S.VIEWS[view], f"{i / FPS:.2f}{tag}"))
                rows.append((f"{clip}  {picks[clip]['take']}  {view}", row))
        W = S.W
        cols = max(len(r) for _, r in rows)
        out = Image.new("RGB", (cols * (W + 2), len(rows) * (W + 20)), (10, 10, 12))
        d = ImageDraw.Draw(out)
        for r, (label, row) in enumerate(rows):
            d.text((4, r * (W + 20) + 3), label, fill=(255, 255, 255))
            for k, im in enumerate(row):
                out.paste(im, (k * (W + 2), r * (W + 20) + 18))
        path = os.path.join(HERE, "out", "review", f"arts_{group}.png")
        out.save(path)
        print(path)


# ------------------------------------------------------------------ export, upload

def export(picks, only):
    import to_rbxmx
    have = entries()
    data = {}
    for clip in CLIPS:
        if only and clip not in only:
            continue
        e = have[clip]
        frames = cut(picks[clip]["take"], [tuple(a) for a in picks[clip]["anchors"]], e["length"])
        for name, upper in ((clip, False), (clip + "_U", True)):
            if name not in have:
                continue
            d = as_data(frames, have[name], upper)
            data[name] = d
            n = to_rbxmx.write(name, d, os.path.join(OUT, name + ".rbxmx"))
            print(f"{name:26s} {len(d['frames']):3d} keyframes {n // 1024} KB")
    return data


def upload(data):
    import opencloud
    ids_path = os.path.join(OUT, "ids.json")
    prev_path = os.path.join(OUT, "previous.json")
    ids = json.load(open(ids_path)) if os.path.exists(ids_path) else {}
    prev = json.load(open(prev_path)) if os.path.exists(prev_path) else {}
    have = entries()
    for name, d in data.items():
        sha = hashlib.sha1(json.dumps(d, sort_keys=True).encode()).hexdigest()
        if ids.get(name, {}).get("sha") == sha:
            print("same", name, ids[name]["animation"])
            continue
        aid = int(opencloud.upload_asset(os.path.join(OUT, name + ".rbxmx"), "Animation", f"FBE {name}",
                                         f"Elementborn: {name} (Surge, 2026-12-04)"))
        prev.setdefault(name, have[name]["id"])   # (the first id it replaced: the clip from before the overhaul)
        ids[name] = {"animation": aid, "sha": sha}
        json.dump(ids, open(ids_path, "w"), indent=1)
        json.dump(prev, open(prev_path, "w"), indent=1)
        print("uploaded", name, aid)
    apply_ids(ids)


def apply_ids(ids):
    """Write each uploaded clip's id into AnimIds.luau (only the id: its length and markers stay) and ids.json."""
    src = open(ANIMIDS).read()
    changed = 0
    for name, v in ids.items():
        pat = re.compile(r'(^\t' + re.escape(name) + r' = \{\n\t\tid = "rbxassetid://)(\d+)(")', re.M)
        m = pat.search(src)
        if not m:
            raise SystemExit(f"{name}: not in AnimIds.luau")
        if m.group(2) != str(v["animation"]):
            src = pat.sub(lambda mm: mm.group(1) + str(v["animation"]) + mm.group(3), src, count=1)
            changed += 1
    open(ANIMIDS, "w").write(src)
    idj = os.path.join(HERE, "out", "ids.json")
    d = json.load(open(idj))
    for name, v in ids.items():
        c = d.get("clips", {}).get(name)
        if isinstance(c, dict):
            for k in ("id", "asset", "animation"):
                if k in c:
                    c[k] = v["animation"] if not isinstance(c[k], str) else f"rbxassetid://{v['animation']}"
    json.dump(d, open(idj, "w"), indent=1)
    print(f"AnimIds.luau: {changed} ids changed")


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "pick"
    only = set(sys.argv[2:])
    if what in ("export", "upload") and not only:
        only = set(SHIP)
    if what == "restore":
        prev = json.load(open(os.path.join(OUT, "previous.json")))
        apply_ids({n: {"animation": i} for n, i in prev.items() if not only or n in only})
        sys.exit(0)
    picks = pick(only)
    if what == "pick":
        sheets(picks, only)
    if what in ("export", "upload"):
        data = export(picks, only)
        if what == "upload":
            upload(data)
