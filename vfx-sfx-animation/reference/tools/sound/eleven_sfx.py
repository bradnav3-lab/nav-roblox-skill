"""Every ElevenLabs sound in the game: fetch, shape, upload, register (docs/NEW_POWERS_AND_SWORDS.md "Sounds").

  python3 tools/eleven_sfx.py fetch <generation_id>=<signature> ...   download finished takes into audio/eleven/raw/
        (creative_get_generations gives each take's signed link; only its Signature differs from take to take, so the
        link is rebuilt from the manifest's session and generation ids; give the links' Expires value with --expires N
        or ELEVENLABS_EXPIRES, and your workspace id with ELEVENLABS_WORKSPACE)
  python3 tools/eleven_sfx.py shape      raw/*.mp3 -> out/pack_<item>.flac (the one-shots of an item, joined) and
                                         out/loop_<name>.flac (each loop, closed with a crossfade), and shaped.json
  python3 tools/eleven_sfx.py upload     upload what changed as Audio (Open Cloud), ids in audio/eleven/ids.json
  python3 tools/eleven_sfx.py register   fighting slots: each slot's take into audio/pass/picks.json (its only option,
                                         A), wave.json and pool.json, for tools/sound_pass.py build.
                                         Plain sounds: each key into config/sounds.json, then tools/gen_sounds.py

Nothing here generates anything. Two kinds of line in audio/eleven/manifest.json:
- a fighting sound has `slot` (a slot of audio/pass/slots.py or audio/pass/arts/<file>.py); its kind comes from the
  slot, its pack is its item (`flame.*` -> pack_flame);
- any other sound in the game (interface, world, creature, quest, cutscene; the owner 2026-12-10: every future sound
  is ElevenLabs) has `key` (its key in config/sounds.json, played with SoundController like any other key), `kind`
  (how it is shaped: impact, crash, whoosh, cast, tail, after or loop), `volume` (its Sound.Volume, default 1) and
  optionally `pack` (default: the key's first word; its file is pack_game_<pack>, never an Art's pack).
A one-shot is a piece of its pack: the game plays it from `start` to `stop` of that file (SoundController's
PlaybackRegion), so an item's 13 to 17 sounds are 1 upload plus its loops, not 17. Adding a sound to a pack
re-uploads that pack under a new id; `register` then moves every sound in it to the new id.
Shaping (written for Unbox An Animal, copied here): the silence before a take cut away, levelled, peaks under -1 dB.
"""
import hashlib
import json
import os
import subprocess
import sys
import urllib.request

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
E = os.path.join(ROOT, "audio", "eleven")
RAW, OUT = os.path.join(E, "raw"), os.path.join(E, "out")
PASS = os.path.join(ROOT, "audio", "pass")
SR = 44100
# Your ElevenLabs workspace id: it is in every signed link creative_get_generations returns
# (https://elevenlabsusercontent.com/database/workspace/<THIS PART>/content_generation/...). Set it in the
# environment; it is your account's, so never write it into a file you share.
BASE = "https://elevenlabsusercontent.com/database/workspace/" + os.environ.get("ELEVENLABS_WORKSPACE", "<set ELEVENLABS_WORKSPACE>") + "/content_generation"
sys.path.insert(0, PASS)


def manifest():
    return json.load(open(os.path.join(E, "manifest.json")))


def name_of(s):
    """A manifest line's name: its fighting slot, or its plain sound key."""
    return s.get("slot") or s["key"]


def fetch(args):
    expires = os.environ.get("ELEVENLABS_EXPIRES", "")   # the Expires value of YOUR flow's signed links
    if "--expires" in args:
        i = args.index("--expires")
        expires = args[i + 1]
        args = args[:i] + args[i + 2:]
    if not expires:
        sys.exit("fetch needs the Expires value from one of your flow's signed links: --expires N or ELEVENLABS_EXPIRES")
    by = {s["generation_id"]: s for s in manifest()["sounds"] if "generation_id" in s}
    os.makedirs(RAW, exist_ok=True)
    for pair in args:
        gen, sig = pair.split("=", 1)
        s = by[gen]
        out = os.path.join(RAW, name_of(s) + ".mp3")
        if os.path.exists(out) and os.path.getsize(out) > 500:
            print("have", name_of(s))
            continue
        url = f"{BASE}/{s['session_id']}/{gen}/content.mp3?Expires={expires}&KeyName=assets-cdn-key-1&Signature={sig}"
        with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "curl/8"}), timeout=60) as r:
            data = r.read()
        open(out, "wb").write(data)
        print(name_of(s), len(data))
    left = [name_of(s) for s in manifest()["sounds"] if not os.path.exists(os.path.join(RAW, name_of(s) + ".mp3"))]
    print(len(left), "still to fetch")


def load(p):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
                       capture_output=True, check=True).stdout
    return np.frombuffer(b, np.float32).astype(np.float64)


def save(p, x):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-i", "-", "-c:a", "flac",
                    "-sample_fmt", "s16", p], input=x.astype(np.float32).tobytes(), check=True)


def env(x, w):
    k = int(w * SR)
    c = np.cumsum(np.concatenate([[0], x * x]))
    return np.sqrt(np.maximum(0, (c[k:] - c[:-k]) / k)) if len(x) > k else np.array([np.sqrt((x * x).mean())])


def limit(x, top=0.89, rel=0.06):
    """The limiter (Unbox An Animal's shaping, copied)."""
    need = np.minimum(1.0, top / np.maximum(np.abs(x), 1e-9))
    k = int(0.005 * SR)
    pad = np.concatenate([need, np.ones(2 * k)])
    m = need.copy()
    for i in range(0, 2 * k, max(1, k // 8)):
        m = np.minimum(m, pad[i:i + len(need)])
    for i in range(0, k, max(1, k // 8)):
        m = np.minimum(m, np.concatenate([np.ones(i), need[:len(need) - i]]) if i else need)
    if m.min() > 0.999:
        return x
    g = np.empty_like(m)
    a = np.exp(-1 / (rel * SR))
    cur = 1.0
    for i, v in enumerate(m):
        cur = v if v < cur else 1 - (1 - cur) * a if (1 - (1 - cur) * a) < v else v
        g[i] = cur
    ker = np.ones(k) / k
    g = np.minimum(np.convolve(g, ker, "same"), 1.0)
    return np.clip(x * g, -top * 1.02, top * 1.02)


def level(x, db, w=0.4, most=34):
    """Its levelling: the loudest `w` seconds brought to `db`, peaks held under -1 dB."""
    pk = np.abs(x).max()
    if pk <= 0:
        return x
    g = min(most, db - 20 * np.log10(env(x, w).max() + 1e-9))
    g = min(g, 5 - 20 * np.log10(pk))
    return limit(x * 10 ** (g / 20))


# how each kind of slot is shaped: (level of its loudest 0.4 s in dB, longest it may run in seconds, fade out)
KIND = {"impact": (-13, 2.4, 0.25), "crash": (-12, 4.2, 0.5), "whoosh": (-15, 1.6, 0.15), "cast": (-16, 3.2, 0.3),
        "tail": (-18, 2.4, 0.4), "after": (-17, 5.5, 1.2), "loop": (-18, 5.0, 0.0)}


def shot(x, db, longest, fout):
    e = env(x, 0.01)
    big = e.max()
    on = np.nonzero(e > big * 0.03)[0]
    a = max(0, (on[0] if len(on) else 0) - int(0.004 * SR))
    last = np.nonzero(e > big * 0.006)[0]
    b = min(len(x), (last[-1] if len(last) else len(x)) + int(0.03 * SR))
    b = min(b, a + int(longest * SR))
    y = level(x[a:b].copy(), db)
    k = int(0.002 * SR)
    y[:k] *= np.linspace(0, 1, k)
    k = min(len(y) // 2, int(fout * SR))
    if k > 0:
        y[-k:] *= np.linspace(1, 0, k) ** 1.5
    return y


def loop(x, db, longest):
    e = env(x, 0.05)
    big = e.max()
    on = np.nonzero(e > big * 0.25)[0]
    a, b = (on[0], on[-1]) if len(on) else (0, len(x))
    a += int(0.15 * SR)
    b -= int(0.15 * SR)
    b = min(b, a + int(longest * SR))
    y = x[a:b].copy()
    n = min(len(y) // 3, int(0.5 * SR))
    t = np.linspace(0, 1, n)
    body = y[n:].copy()
    body[-n:] = body[-n:] * np.cos(t * np.pi / 2) + y[:n] * np.sin(t * np.pi / 2)   # the end runs into the start
    return level(body, db, w=1.0)


def measure(y):
    e = env(y, 0.01)
    act = np.abs(y) > np.abs(y).max() * 0.05
    return {"peak": round(float(np.argmax(e)) / SR, 4), "max": round(float(np.abs(y).max()), 4),
            "rms": round(float(np.sqrt((y[act] ** 2).mean())) if act.any() else 0.0, 5), "len": round(len(y) / SR, 4)}


def shape():
    from slots import SLOTS
    os.makedirs(OUT, exist_ok=True)
    shaped = {}
    packs = {}
    plain = {}
    for s in manifest()["sounds"]:
        slot = name_of(s)
        p = os.path.join(RAW, slot + ".mp3")
        if not os.path.exists(p):
            print("MISSING", slot)
            continue
        if "key" in s:
            # any other sound in the game: its kind is written on its line; its pack never shares an Art's file
            kind = s["kind"]
            item = "game_" + (s.get("pack") or slot.split(".")[0].split("_")[0])
            plain[slot] = {"plain": True, "volume": s.get("volume", 1)}
        else:
            kind = SLOTS[slot][0]
            item = slot.split(".")[0]
        db, longest, fout = KIND[kind]
        x = load(p)
        if kind == "loop":
            y = loop(x, db, longest)
            f = "loop_" + slot.replace(".", "_")
            save(os.path.join(OUT, f + ".flac"), y)
            shaped[slot] = {"file": f, "kind": kind, "loop": True, "start": 0.0, "stop": round(len(y) / SR, 4),
                            **measure(y)}
        else:
            y = shot(x, db, longest, fout)
            packs.setdefault(item, []).append((slot, kind, y))
    gap = np.zeros(int(0.3 * SR))
    for item, parts in packs.items():
        f = "pack_" + item
        at = int(0.1 * SR)
        chunks = [np.zeros(at)]
        for slot, kind, y in parts:
            shaped[slot] = {"file": f, "kind": kind, "loop": False, "start": round(at / SR, 4),
                            "stop": round((at + len(y)) / SR, 4), **measure(y)}
            chunks += [y, gap]
            at += len(y) + len(gap)
        save(os.path.join(OUT, f + ".flac"), np.concatenate(chunks))
    for slot, extra in plain.items():
        shaped[slot].update(extra)
    json.dump(shaped, open(os.path.join(E, "shaped.json"), "w"), indent=1)
    files = sorted({v["file"] for v in shaped.values()})
    print(len(shaped), "slots in", len(files), "files:", " ".join(files))
    for slot, v in shaped.items():
        print(f"  {slot:20s} {v['kind']:7s} {v['file']:22s} {v['stop'] - v['start']:5.2f}s peak@{v['peak']:.2f} max {v['max']:.2f} rms {v['rms']:.3f}")


def upload():
    import opencloud
    rec = os.path.join(E, "ids.json")
    ids = json.load(open(rec)) if os.path.exists(rec) else {}
    shaped = json.load(open(os.path.join(E, "shaped.json")))
    for f in sorted({v["file"] for v in shaped.values()}):
        p = os.path.join(OUT, f + ".flac")
        h = hashlib.sha256(open(p, "rb").read()).hexdigest()[:16]
        if ids.get(f, {}).get("sha") == h:
            print("same", f, ids[f]["id"])
            continue
        try:
            aid = opencloud.upload_asset(p, "Audio", "EB " + f.replace("_", " "),
                                         "Elementborn sounds, made with ElevenLabs")
        except Exception as e:   # a 401 or 403: say what is missing and stop (CLAUDE.md)
            msg = str(e)
            if "HTTP 401" in msg or "HTTP 403" in msg:
                msg = ("Open Cloud refused the Audio upload (the key is missing asset write for Audio, or the "
                       "account's audio upload allowance is used up): " + msg)
            print("STOPPED at", f, ":", msg[:400])
            return
        ids[f] = {"id": int(aid), "sha": h}
        json.dump(ids, open(rec, "w"), indent=1)
        print(f, aid, flush=True)


def register():
    ids = json.load(open(os.path.join(E, "ids.json")))
    shaped = json.load(open(os.path.join(E, "shaped.json")))
    picks_p, wave_p, pool_p = (os.path.join(PASS, n) for n in ("picks.json", "wave.json", "pool.json"))
    picks, wave, pool = json.load(open(picks_p)), json.load(open(wave_p)), json.load(open(pool_p))
    n = 0
    sounds_p = os.path.join(ROOT, "config", "sounds.json")
    sounds, plain = json.load(open(sounds_p)), 0
    for slot, v in shaped.items():
        if v["file"] not in ids:
            print("not uploaded yet:", slot)
            continue
        aid = ids[v["file"]]["id"]
        if v.get("plain"):
            # any other sound in the game: one key in config/sounds.json, the shape tools/add_sound.py writes
            take = {"id": aid, "name": f"{slot} (ElevenLabs)", "creator": "ElevenLabs",
                    "duration": round(v["stop"] - v["start"], 3), "volume": v.get("volume", 1), "loop": bool(v["loop"])}
            if not v["loop"]:
                take.update(start=v["start"], stop=v["stop"], peak=v["peak"])
            sounds[slot] = [take]
            plain += 1
            continue
        w = {"start": v["start"], "stop": v["stop"], "peak": v["peak"], "rms": v["rms"], "max": v["max"],
             "len": v["len"], "events": 1, "noise": 0.0, "clip": 0.0, "cut12": False}
        title = f"{slot} (ElevenLabs)"
        if v["loop"]:
            # a loop is its own file: registered the way a library take was
            picks[slot] = {"A": [aid]}
            wave[str(aid)] = w
            pool["items"][str(aid)] = {"title": title, "creator": "ElevenLabs"}
        else:
            # a piece of a pack: the pick carries its own region of the file (tools/sound_pass.py build reads it)
            picks[slot] = {"A": [{"id": aid, "title": title, "creator": "ElevenLabs", "wave": w}]}
        n += 1
    json.dump(picks, open(picks_p, "w"), indent=1)
    json.dump(wave, open(wave_p, "w"))
    json.dump(pool, open(pool_p, "w"))
    print(n, "slots registered")
    if plain:
        json.dump(dict(sorted(sounds.items(), key=lambda kv: (kv[0] != "_doc", kv[0]))), open(sounds_p, "w"), indent=1)
        subprocess.run([sys.executable, os.path.join(ROOT, "tools", "gen_sounds.py")], check=True)
        print(plain, "plain sounds written to config/sounds.json")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    {"fetch": lambda: fetch(sys.argv[2:]), "shape": shape, "upload": upload, "register": register}.get(
        cmd, lambda: sys.exit(__doc__))()
