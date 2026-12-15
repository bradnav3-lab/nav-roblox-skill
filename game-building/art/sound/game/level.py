"""Shape a game's sound takes by its manifest. Nothing here generates anything.

  /usr/bin/python3 art/sound/game/level.py [pack ... | loops | music]
      raw/<take>.mp3|flac  ->  out/pack_<pack>.flac (a pack's one-shots joined), out/<id>.flac (each loop),
      raw_music/<id>.mp3   ->  out/mus_<id>.flac, and shaped.json (where each sound sits, its moment, volume, group)
  then: python3 art/sound/game/upload.py

From Roll Up Animals' art/sound/game/level.py, which is Fight for Animals' copy of Unbox An Animal's shaping. The
sound processing is theirs, unchanged. What changed: the tables that were written into the script (each sound's
level, volume, cut, pack and group) now come from art/sound/game/manifest.json, so the manifest is the one file to
edit. references/sound/manifest.example.json is Roll Up Animals' whole list in this format.

What it does:
- a one-shot: the silence before it cut away, its loudest 0.4 s brought to its "db", peaks held under -1 dB, a 2 ms
  fade in and a short fade out, `hit` recorded (when it lands, so the game can line it up: Sfx's `sync`); a pack's
  one-shots are joined into one file with 0.35 s between them, and shaped.json keeps where each starts (`at`) and
  how long it is (`len`). One upload a pack, played with Sound.PlaybackRegion (Roblox counts audio uploads a month);
- a loop ("loop": {fade, db, flatten}): evened out, its end crossfaded into its start, levelled; a file of its own;
- a song: the best loop point found by comparing its bars, levelled to -18 (or its "db"); a file of its own.
Shaping is deterministic: run again on the same takes, it writes the same files, so nothing uploads twice.

Needs numpy and ffmpeg. On the reference Mac /usr/bin/python3 had numpy; Homebrew's python3 did not.
"""
import json
import os
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "out"); SR = 44100
os.makedirs(OUT, exist_ok=True)


# ------------------------------------------------------------------ the shaping (Unbox An Animal's, unchanged)

def load(p, ch=1):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-f", "f32le", "-ac", str(ch), "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(b, np.float32).astype(np.float64)
    return x.reshape(-1, 2) if ch == 2 else x
def save(p, x):
    ch = 2 if x.ndim == 2 else 1
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", str(ch), "-ar", str(SR), "-i", "-", "-c:a", "flac", "-sample_fmt", "s16", p], input=x.astype(np.float32).tobytes(), check=True)
def env(x, w):
    k = int(w*SR); c = np.cumsum(np.concatenate([[0], x*x])); return np.sqrt(np.maximum(0, (c[k:]-c[:-k])/k)) if len(x) > k else np.array([np.sqrt((x*x).mean())])
def limit(x, top=0.89, rel=0.06):
    need = np.minimum(1.0, top/np.maximum(np.abs(x), 1e-9)); k = int(0.005*SR); pad = np.concatenate([need, np.ones(2*k)])
    m = need.copy()
    for i in range(0, 2*k, max(1, k//8)): m = np.minimum(m, pad[i:i+len(need)])
    for i in range(0, k, max(1, k//8)): m = np.minimum(m, np.concatenate([np.ones(i), need[:len(need)-i]]) if i else need)
    if m.min() > 0.999: return x
    g = np.empty_like(m); a = np.exp(-1/(rel*SR)); cur = 1.0
    for i, v in enumerate(m):
        cur = v if v < cur else 1-(1-cur)*a if (1-(1-cur)*a) < v else v
        g[i] = cur
    ker = np.ones(k)/k; g = np.minimum(np.convolve(g, ker, "same"), 1.0); return np.clip(x*g, -top*1.02, top*1.02)
def level(x, db, w=0.4, most=34):
    pk = np.abs(x).max()
    if pk <= 0: return x
    g = min(most, db-20*np.log10(env(x, w).max()+1e-9)); g = min(g, 5-20*np.log10(pk)); return limit(x*10**(g/20))
def shot(x, db=-14, fin=0.002, fout=0.1, lead=0.004, gate=0.03):
    e = env(x, 0.01); big = e.max(); on = np.nonzero(e > big*gate)[0]
    a = max(0, (on[0] if len(on) else 0)-int(lead*SR)); last = np.nonzero(e > big*0.006)[0]; b = min(len(x), (last[-1] if len(last) else len(x))+int(0.03*SR))
    x = level(x[a:b].copy(), db); k = int(fin*SR); x[:k] *= np.linspace(0, 1, k); k = min(len(x)//2, int(fout*SR)); x[-k:] *= np.linspace(1, 0, k)**1.5; return x
def flatten(x, win, strength):
    k = int(win*SR); e = np.sqrt(np.convolve(np.concatenate([x[-k:], x, x[:k]])**2, np.hanning(k)/np.hanning(k).sum(), "same"))[k:-k]; m = np.sqrt((x*x).mean())
    return x*np.clip((m/np.maximum(e, m*0.03)), 0.1, 12)**strength
def loop(x, fade, db):
    k = int(fade*SR); body = x[:len(x)-k].copy(); t = np.linspace(0, 1, k); body[:k] = x[:k]*np.sin(t*np.pi/2)+x[len(x)-k:]*np.cos(t*np.pi/2)
    r = np.sqrt((body*body).mean()); g = min(34, db-20*np.log10(r+1e-9)); return limit(body*10**(g/20))
def hitOf(y):
    e = env(y, 0.01); return float(np.argmax(e > e.max()*0.6))/SR

shaped = {}

def pack(items, where):
    gap = np.zeros(int(0.35*SR)); parts = [np.zeros(int(0.1*SR))]; at = len(parts[0])
    for name, y, extra in items:
        shaped[name] = dict(file=where, hit=round(hitOf(y), 3), len=round(len(y)/SR, 3), at=round(at/SR, 4), **extra)
        parts += [y, gap]; at += len(y)+len(gap)
    save(os.path.join(OUT, where+".flac"), np.concatenate(parts)); print(f"{where:14s} {len(items):3d} sounds {at/SR:6.1f} s", flush=True)

# Unbox An Animal's music(), as it is: the best loop point found by comparing the bars, levelled, one file each
def music(name, p, db, v):
    x = load(p, 2); m = x.mean(axis=1); hop = 1024; n = 4096
    w = np.hanning(n); F = np.array([np.abs(np.fft.rfft(m[i:i+n]*w)) for i in range(0, len(m)-n, hop)])
    f = np.fft.rfftfreq(n, 1/SR); edge = np.geomspace(60, 9000, 49); B = np.array([F[:, (f >= edge[i]) & (f < edge[i+1])].sum(axis=1) if ((f >= edge[i]) & (f < edge[i+1])).any() else F[:, np.argmin(np.abs(f-edge[i]))] for i in range(48)]).T
    B = np.log1p(B); B -= B.mean(axis=0); flux = np.maximum(0, np.diff(B, axis=0)).sum(axis=1); N = len(B)
    U = B/np.maximum(np.linalg.norm(B, axis=1, keepdims=True), 1e-9)
    look = int(2.2*SR/hop); lead = int(0.5*SR/hop)
    quiet = env(m, 0.5)[::hop]; live = np.nonzero(quiet > np.median(quiet)*0.45)[0]; last = min(N-1, live[-1])
    best = None
    for a in range(lead, int(N*0.45)):
        lo = max(a+int(N*0.45), int(N*0.5))
        for b in range(lo, last-lead+1):
            if flux[max(0, a-1)] < np.median(flux)*1.4: break
            s = (U[a-lead:a]*U[b-lead:b]).sum(axis=1).mean()
            if s < 0.62: continue
            k = min(look, last-b)
            t = (U[a:a+k]*U[b:b+k]).sum(axis=1).mean() if k > 4 else s
            if t < 0.55: continue
            score = 0.6*s+0.4*t+0.42*(b-a)/N
            if best is None or score > best[0]: best = (score, a, b, s, t)
    long = best is None
    if long:
        on = [i for i in range(lead, int(N*0.3)) if flux[i-1] > np.median(flux)*2.2] or [lead]
        a = on[0]; b = max(range(int(N*0.7), last-lead), key=lambda j: (U[a-lead:a]*U[j-lead:j]).sum(axis=1).mean()); s = float((U[a-lead:a]*U[b-lead:b]).sum(axis=1).mean()); t = 0
    else: score, a, b, s, t = best
    A, Bt = a*hop, b*hop
    win = int(0.12*SR); ref = m[A-win:A+win]; r = int(0.04*SR); top = None
    for d in range(-r, r, 8):
        seg = m[Bt+d-win:Bt+d+win]
        if len(seg) < 2*win: continue
        c = float((seg*ref).sum()/(np.linalg.norm(seg)*np.linalg.norm(ref)+1e-9))
        if top is None or c > top[0]: top = (c, d)
    for d in range(top[1]-8, top[1]+9):
        seg = m[Bt+d-win:Bt+d+win]
        if len(seg) < 2*win: continue
        c = float((seg*ref).sum()/(np.linalg.norm(seg)*np.linalg.norm(ref)+1e-9))
        if c > top[0]: top = (c, d)
    Bt += top[1]; k = int((0.9 if long else 0.06 if top[0] > 0.6 else 0.14)*SR); k = min(k, A)
    y = x[A:Bt].copy(); t_ = np.linspace(0, 1, k)[:, None]
    y[-k:] = y[-k:]*np.cos(t_*np.pi/2)+x[A-k:A]*np.sin(t_*np.pi/2)
    g = db-20*np.log10(np.sqrt((y*y).mean())+1e-9); y = y*10**(g/20); pk = np.abs(y).max()
    if pk > 0.95:
        mono = np.abs(y).max(axis=1); gain = limit(mono, 0.93)/np.maximum(mono, 1e-9); y = y*gain[:, None]
    save(os.path.join(OUT, "mus_"+name+".flac"), y)
    shaped["mus_"+name] = dict(file="mus_"+name, hit=0, len=round(len(y)/SR, 3), v=v, loop=True, group="Music")
    print(f"music {name:10s} {len(y)/SR:5.1f} s from {A/SR:5.2f} to {Bt/SR:5.2f}  before {s:.2f} after {t:.2f} wave {top[0]:.2f}", flush=True)


# ------------------------------------------------------------------ the manifest (what used to be the tables)

def raw_path(folder, name):
    for e in (".flac", ".mp3", ".wav", ".ogg"):
        p = os.path.join(HERE, folder, name + e)
        if os.path.exists(p):
            return p
    return None

def take(s):
    """A sound's take: its raw file, cut ("cut": [from, to or null]), joined ("join") or reversed ("reverse")."""
    p = raw_path("raw", s.get("take", s["id"]))
    x = load(p)
    if s.get("join"):
        k = int(0.004*SR); parts = []
        for (a, b) in s["join"]:
            y = x[int(a*SR):int(b*SR)].copy(); y[:k] *= np.linspace(0, 1, k); y[-k:] *= np.linspace(1, 0, k); parts.append(y)
        return np.concatenate(parts)
    a, b = (s.get("cut") or [0.0, None])
    x = x[int(a*SR):(int(b*SR) if b else len(x))]
    return x[::-1].copy() if s.get("reverse") else x

def main():
    only = sys.argv[1:]
    with open(os.path.join(HERE, "manifest.json")) as f:
        M = json.load(f)
    packs = M.get("packs", {})
    # (a run for some packs keeps what the others had; a whole run starts clean, so a sound taken out is gone)
    if only and os.path.exists(os.path.join(HERE, "shaped.json")):
        with open(os.path.join(HERE, "shaped.json")) as f:
            shaped.update(json.load(f))
    missing, order = [], list(packs)
    by_pack = {}
    for s in M.get("sounds", []):
        if s.get("later") or s.get("loop") or not s.get("pack"):
            continue
        if s["pack"] not in order:
            order.append(s["pack"])
        by_pack.setdefault(s["pack"], []).append(s)
    for g in order:
        if only and g not in only:
            continue
        info = packs.get(g, {})
        items = []
        for s in by_pack.get(g, []):
            if not raw_path("raw", s.get("take", s["id"])):
                missing.append(s["id"]); continue
            first = s.get("first", info.get("first", False))
            extra = dict(v=s.get("v", 0.7), **({"first": True} if first else {}), group=info.get("group", "Effects"))
            items.append((s["id"], shot(take(s), db=s.get("db", -14), gate=s.get("gate", 0.03)), extra))
        if items:
            pack(items, "pack_" + g)
    loops = [s for s in M.get("sounds", []) if s.get("loop") and not s.get("later")]
    if not only or "loops" in only or any(s["id"] in only for s in loops):
        n = 0
        for s in loops:
            if only and "loops" not in only and s["id"] not in only:
                continue
            if not raw_path("raw", s.get("take", s["id"])):
                missing.append(s["id"]); continue
            L = s["loop"]; x = take(s)
            x = flatten(x, *L["flatten"]) if L.get("flatten") else x
            y = loop(x, L.get("fade", 0.4), L.get("db", -20)); save(os.path.join(OUT, s["id"]+".flac"), y)
            shaped[s["id"]] = dict(file=s["id"], hit=0, len=round(len(y)/SR, 3), v=s.get("v", 0.5), loop=True,
                                   group=s.get("group", "Effects"), **({"first": True} if s.get("first") else {}))
            n += 1
        print("loops", n)
    if not only or "music" in only:
        for s in sorted(M.get("music", []), key=lambda e: e["id"]):
            p = raw_path("raw_music", s["id"])
            if not p:
                missing.append("music " + s["id"]); continue
            music(s["id"], p, s.get("db", -18), s.get("v", 0.5))
    with open(os.path.join(HERE, "shaped.json"), "w") as f:
        json.dump(shaped, f, indent=0)
    for n in sorted(shaped):
        d = shaped[n]; print(f"  {n:18s} len {d['len']:5.2f} s  hit {d['hit']:5.3f} s  v {d['v']}")
    if missing:
        print("no take yet (skipped):", ", ".join(missing))
    print(len(shaped), "sounds shaped")

main()
