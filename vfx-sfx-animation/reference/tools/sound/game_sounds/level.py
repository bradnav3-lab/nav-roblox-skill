"""Shape the game's takes (ElevenLabs, one each; manifest.json). Nothing here generates anything (BUILD_PROMPT.md 4.3).

  python3 art/sound/game/level.py        raw/*.mp3  ->  out/pack_<group>.flac and shaped.json

Unbox An Animal's shaping, as it is (its art/sound/game/level.py: the same functions, copied): one-shots have the
silence before them cut away, their loudest 0.4 s brought to the level in SHOTS (quieter kinds lower), peaks held
under -1 dB, `hit` recorded (when they land, so the game can line it up: Sfx's `sync`), then a group's one-shots are
joined into one pack file and shaped.json keeps where each starts and ends in it.

This game's own part is CUTS: a take is cut to a window first when only part of it is the sound (the hurt squawk comes
after three quiet clucks; the cluck take is a long run of clucks, and two short runs of three are cut from it, played
as variants: Sfx plays chicken_cluck as chicken_cluck_1 or _2, never the same twice running). Loops, voice and music
come over from Unbox's level.py when this game has any.
"""
import json, os, subprocess, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "out"); SR = 44100
os.makedirs(OUT, exist_ok=True)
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

# pack -> name: (level of its loudest 0.4 s, volume in the game)
SHOTS = {
 "chicken": dict(chicken_wake=(-13, .85), chicken_peck=(-15, .8), chicken_flap=(-15, .6), chicken_stomp=(-12, 1.0), chicken_hurt=(-14, .65),
   chicken_flop=(-14, .75), chicken_shake=(-16, .6), chicken_cluck_1=(-17, .5), chicken_cluck_2=(-17, .5)),
 # the fight's feel (the user, 2026-12-03: "a hit marker sound to know you hit it and a damage sound for when you hit the
 # animal"): the tick plays on every hit, so it is short and bright rather than loud; the egg countdown rides along
 "fight": dict(fight_hitmarker=(-13, .6), fight_hit_light=(-14, .7), fight_hit_heavy=(-12, .9), fight_crit=(-12, .85),
   fight_ko=(-11, 1.0), fight_win=(-12, .9), fight_knocked=(-13, .8), fight_revive=(-14, .8), egg_tick=(-15, .7),
   egg_grab=(-13, .85)),
 # the lobby: the bag, the power spin (its tick plays for every tile, so it sits low), a gem taken in
 "lobby": dict(train_hit=(-15, .6), spin_tick=(-18, .45), spin_start=(-15, .7), spin_common=(-15, .7),
   spin_rare=(-14, .8), spin_legendary=(-12, .9), spin_mythical=(-11, 1.0), gem_use=(-13, .85)),
 # the ten punching bags (the user, 2026-12-03, approved "about 14 ElevenLabs sounds"): each bag's own hit, played every
 # half second while training, so they are short and sit a little under a fight's hits, the finer bags a touch fuller;
 # the sting when a new bag is bought, and stepping up to the bag
 "bags": dict(bag_wood=(-16, .6), bag_stone=(-15, .6), bag_iron=(-15, .6), bag_champion=(-15, .65), bag_dojo=(-15, .65),
   bag_frost=(-15, .65), bag_thunder=(-14, .7), bag_magma=(-14, .7), bag_titan=(-14, .75), bag_supernova=(-14, .75),
   bag_bought=(-13, .85), bag_start=(-16, .6)),
}
# hatching an egg: Unbox An Animal's crate opening and transform, its own takes copied as files (the user, 2026-12-04:
# "copy the collect rare crates mutation animations out of the crate and do the same thing for when hatching eggs"),
# at Unbox's levels (its art/sound/game/level.py "crate" and "big" packs); no credits spent
SHOTS["hatch"] = dict(pad_land=(-15, .6), pet_land=(-18, .4), crate_start=(-15, .6), crate_rock_s=(-15, .5),
   crate_rock_m=(-14, .6), crate_rock_l=(-12, .8), crate_tick=(-17, .45), burst_s=(-13, .7), burst_m=(-12, .85),
   burst_l=(-10, 1.0), shard=(-20, .25), pop_animal=(-15, .6), reveal_land=(-13, .75), one_in=(-16, .5),
   light_up=(-16, .55), grow=(-15, .6), mut_golden=(-14, .65), mut_frozen=(-14, .65), mut_lava=(-14, .65),
   mut_storm=(-13, .65), mut_rainbow=(-14, .65), mut_galaxy=(-13, .7), coins=(-16, .5), trap_zap=(-14, .65))
# the floaty 2x on the punching bag (the user, 2026-12-06: "the same thing as the collect rare crates game where the 2x
# button pops up"): Unbox's own two takes, copied as files, at Unbox's levels (its "ui" pack); no credits spent. A pack
# of their own, so the bags' pack is not uploaded again
SHOTS["boost"] = dict(boost_offer=(-16, .55), boost_take=(-14, .65))
SHOTS["sting"] = dict(sting_rare=(-14, .65), sting_epic=(-13, .7), sting_legendary=(-12, .8), sting_mythic=(-11, .85),
   sting_secret=(-11, .9), thunder_1=(-11, .75), thunder_2=(-13, .65), star_fall=(-16, .5))
# Unbox's loops (its LOOPS): name -> (crossfade s, level, flatten (window s, strength) or None, volume)
LOOPS = dict(drum_roll=(.25, -20, (.5, .6), .5))
# every other boss: one pack each, its wake roar, hurt, flop and shake-off and one sound per move (manifest.json); a
# move's landing (_hit) a touch quieter, its call for minions like a roar
CALLS = {"bees", "chicks", "monkeys", "spiderlings"}
BOSS_PACKS = {
 "queen_bee": ["dive", "honey", "honey_hit", "spin", "bees"],
 "armadillo": ["roll", "tailwhip", "dig", "sand"],
 "penguin": ["slide", "icicles", "slam", "snowballs", "snowballs_hit", "chicks"],
 "crocodile": ["chomp", "roll", "tail", "geysers"],
 "gorilla": ["pound", "throw", "throw_hit", "charge", "monkeys"],
 "kangaroo": ["combo", "uppercut", "jumpkick", "tailkick"],
 "eagle": ["dive", "feathers", "tornado", "screech"],
 "spider": ["shards", "spikes", "flurry", "pounce", "spiderlings"],
 "rhino": ["charge", "stomp", "boulder", "boulder_hit", "meteors"],
}
for _boss, _moves in BOSS_PACKS.items():
    _pack = {_boss + "_wake": (-13, .85), _boss + "_hurt": (-15, .6), _boss + "_flop": (-14, .75), _boss + "_shake": (-16, .6)}
    for _m in _moves:
        _pack[_boss + "_" + _m] = (-14, .75) if _m in CALLS else (-15, .7) if _m.endswith("_hit") else (-14, .8)
    SHOTS[_boss] = _pack
SHOTS["fight"]["minion_pop"] = (-16, .6)
# name -> (the take it comes from, from s, to s or None for the end); a name not here is its whole take
CUTS = {
 "chicken_cluck_1": ("chicken_cluck", 1.76, 2.37),
 "chicken_cluck_2": ("chicken_cluck", 2.38, 3.08),
 "chicken_hurt": ("chicken_hurt", 0.84, None),
 "fight_hit_heavy": ("fight_hit_heavy", 0.0, 1.1),     # the boom without its two-second rumble (hits come fast)
 "spin_start": ("spin_start", 0.0, 1.45),              # the whoosh and rattle; the reel's own ticks follow
 # the bags' hits come every half second: each take is cut to its one blow and a short tail
 "bag_wood": ("bag_wood", 0.84, 1.50), "bag_stone": ("bag_stone", 0.0, 0.75), "bag_iron": ("bag_iron", 0.0, 0.70),
 "bag_champion": ("bag_champion", 0.0, 0.75), "bag_frost": ("bag_frost", 0.10, 1.0), "bag_thunder": ("bag_thunder", 0.0, 0.90),
 "bag_magma": ("bag_magma", 0.10, 0.90), "bag_titan": ("bag_titan", 0.05, 1.20), "bag_start": ("bag_start", 0.20, 1.20),
 # the hatch: three of the wobble take's five knocks; the second crack without the ticks before it; the gift's pop
 "egg_wobble": ("egg_wobble", 0.95, 1.72), "egg_crack_2": ("egg_crack_2", 0.80, 1.30), "gift_get": ("gift_get", 0.0, 0.40),
}
# the animals' calls (the user, 2026-12-04: every animal): Unbox plays an animal's call as it lands out of its crate, on
# its Animals volume; this game does the same as it lands out of its egg. Unbox's own takes for the animals that came
# from it (copied as files), one ElevenLabs take for each new one; two packs, by area
_roster = json.load(open(os.path.join(HERE, "..", "..", "..", "config", "roster.json")))
_area_ids = [[a["id"] for a in b["animals"]] for b in _roster["biomes"]]
SHOTS["animals_a"] = {"pet_" + i: (-15, .8) for ids_ in _area_ids[:5] for i in ids_}
SHOTS["animals_b"] = {"pet_" + i: (-15, .8) for ids_ in _area_ids[5:] for i in ids_}
GROUP = {"animals_a": "Animals", "animals_b": "Animals"}
# the eggs' reset and the pen (the user, 2026-12-04: "the eggs will reset after some time just like how steal an egg
# does it"): its warning, the wall rising, being sent home, the nests filling; an egg ready to hatch, a Speed Up, a
# Lucky Reset
SHOTS["eggs"] = dict(reset_warn=(-14, .8), reset_wall=(-12, .9), reset_home=(-15, .7), eggs_refill=(-15, .7),
   egg_ready=(-15, .7), hatch_skip=(-14, .8), lucky_reset=(-14, .8))
# the hatch cracks and opens (the user, 2026-12-05: "more of like a crack and open not the glow and open"): the egg
# rocking as it starts, a crack for each of its three knocks, each bigger, and the shell splitting open; and the
# tutorial's step and its end, and a gift arriving (one ElevenLabs take each, 2026-12-05)
SHOTS["eggs"].update(egg_wobble=(-16, .6), egg_crack_1=(-15, .65), egg_crack_2=(-14, .75), egg_crack_3=(-13, .85),
   egg_open=(-12, .95), tut_step=(-15, .7), tut_done=(-13, .85), gift_get=(-14, .8))
# the power reveal (the user, 2026-12-05: "make the success animation cooler after getting a power really show it off
# what you got and make it cooler based on rarity"; six ElevenLabs takes approved, one each): the gem charging up, its
# slam into the middle of the screen (under every rarity's own sound, so it sits lower), an Uncommon's own chime, the
# deep boom under a Legendary or Mythical, the sparkles after the burst, and a Mythical's second burst
SHOTS["reveal"] = dict(reveal_rise=(-15, .75), reveal_slam=(-13, .8), spin_uncommon=(-15, .72), reveal_boom=(-11, 1.0),
   reveal_sparkle=(-17, .6), reveal_mythic_tail=(-12, .95))
# a win's cutscene (the user, 2026-12-05: "I want the cutscene animation to be even better then this more dramatic you
# can't hear the actually gameplay sounds but make them so satisfying and so much dopamine"; about 18 ElevenLabs takes
# approved, one each): the luck slamming in, the dice (hopping in, tumbling, landing: a tick low in the mix since four
# to six land in a row; a 1 lands dull; a bonus die rings), the total, the boss's poof, the egg popping up and showing
# its colours, its swelling and the word that flies in with it, the odds ticking up (many, so it is the quietest), the
# dive into a rare egg, its heartbeat, the burst out of it, the name typed letter by letter, and what it earns
SHOTS["scene"] = dict(luck_slam=(-13, .85), dice_in=(-17, .5), dice_roll=(-18, .45), dice_land=(-14, .75),
   dice_dud=(-15, .65), dice_bonus=(-13, .8), luck_total=(-11, 1.0), boss_poof=(-12, .9), egg_pop=(-13, .8),
   egg_show=(-15, .7), egg_grow=(-13, .85), scene_callout=(-12, .9), odds_tick=(-19, .4), void_in=(-13, .85),
   void_beat=(-12, .9), hatch_burst=(-11, 1.0), name_tick=(-18, .45), income_ching=(-13, .85))
CUTS.update({
 "dice_in": ("dice_in", 0.13, 0.36),            # its one clack (the take opens with 0.13 s of nothing)
 "dice_roll": ("dice_roll", 0.0, 0.45),         # the flick and its flutter, without the long quiet tail
 "dice_land": ("dice_land", 0.0, 0.85),
 "boss_poof": ("boss_poof", 0.08, 0.95),
 "egg_pop": ("egg_pop", 0.03, 0.45),
 "scene_callout": ("scene_callout", 0.0, 0.75), # the stab, without the second of room after it
 "odds_tick": ("odds_tick", 0.0, 0.055),        # the take is a run of seven ticks: the first one
 "void_beat": ("void_beat", 0.02, 0.85),
 "name_tick": ("name_tick", 0.0, 0.16),
})
# a name made of several pieces of its take, one after the other (seconds from, to): the dud die's thud, then its low
# blip, which the take plays half a second later
JOINS = {"dice_dud": [(0.0, 0.05), (0.56, 1.0)]}
# preloaded first (Sfx.start): what the first fight uses
FIRST = set(n for n in SHOTS["chicken"]) | set(SHOTS["fight"])
shaped = {}

def pack(group, items, where):
    gap = np.zeros(int(0.35*SR)); parts = [np.zeros(int(0.1*SR))]; at = len(parts[0])
    for name, y, extra in items:
        shaped[name] = dict(file=where, hit=round(hitOf(y), 3), len=round(len(y)/SR, 3), at=round(at/SR, 4), **extra)
        parts += [y, gap]; at += len(y)+len(gap)
    save(os.path.join(OUT, where+".flac"), np.concatenate(parts)); print(f"{where:14s} {len(items):3d} sounds {at/SR:6.1f} s", flush=True)

# Unbox An Animal's music(), as it is: the best loop point found by comparing the bars, levelled, one file each
def music(name, p, db):
    x = load(p, 2); m = x.mean(axis=1); hop = 1024; n = 4096
    w = np.hanning(n); F = np.array([np.abs(np.fft.rfft(m[i:i+n]*w)) for i in range(0, len(m)-n, hop)])
    # 48 log-spaced bands, so that "the same notes" looks the same
    f = np.fft.rfftfreq(n, 1/SR); edge = np.geomspace(60, 9000, 49); B = np.array([F[:, (f >= edge[i]) & (f < edge[i+1])].sum(axis=1) if ((f >= edge[i]) & (f < edge[i+1])).any() else F[:, np.argmin(np.abs(f-edge[i]))] for i in range(48)]).T
    B = np.log1p(B); B -= B.mean(axis=0); flux = np.maximum(0, np.diff(B, axis=0)).sum(axis=1); N = len(B)
    U = B/np.maximum(np.linalg.norm(B, axis=1, keepdims=True), 1e-9)
    look = int(2.2*SR/hop); lead = int(0.5*SR/hop)
    quiet = env(m, 0.5)[::hop]; live = np.nonzero(quiet > np.median(quiet)*0.45)[0]; last = min(N-1, live[-1])
    best = None
    # the loop: frame b sounds like frame a (what comes after both, and what came just before), b as late as it can be
    for a in range(lead, int(N*0.45)):
        lo = max(a+int(N*0.45), int(N*0.5))
        for b in range(lo, last-lead+1):
            if flux[max(0, a-1)] < np.median(flux)*1.4: break      # start on a hit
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
    # line the waves up to the sample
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
    # the end fades into what came just before the start, so the seam is the music playing straight through
    y[-k:] = y[-k:]*np.cos(t_*np.pi/2)+x[A-k:A]*np.sin(t_*np.pi/2)
    g = db-20*np.log10(np.sqrt((y*y).mean())+1e-9); y = y*10**(g/20); pk = np.abs(y).max()
    if pk > 0.95:
        mono = np.abs(y).max(axis=1); gain = limit(mono, 0.93)/np.maximum(mono, 1e-9); y = y*gain[:, None]
    save(os.path.join(OUT, "mus_"+name+".flac"), y)
    shaped["mus_"+name] = dict(file="mus_"+name, hit=0, len=round(len(y)/SR, 3), v=.5, loop=True, group="Music")
    print(f"music {name:10s} {len(y)/SR:5.1f} s from {A/SR:5.2f} to {Bt/SR:5.2f}  before {s:.2f} after {t:.2f} wave {top[0]:.2f}", flush=True)

def take(name):
    src, a, b = CUTS.get(name, (name, 0.0, None))
    p = next(os.path.join(HERE, "raw", src+e) for e in (".flac", ".mp3") if os.path.exists(os.path.join(HERE, "raw", src+e)))
    x = load(p)
    if name in JOINS:
        k = int(0.004*SR); parts = []
        for (s, t) in JOINS[name]:
            y = x[int(s*SR):int(t*SR)].copy(); y[:k] *= np.linspace(0, 1, k); y[-k:] *= np.linspace(1, 0, k); parts.append(y)
        return np.concatenate(parts)
    return x[int(a*SR):(int(b*SR) if b else len(x))]

def main():
    only = sys.argv[1:]
    old = json.load(open(os.path.join(HERE, "shaped.json"))) if os.path.exists(os.path.join(HERE, "shaped.json")) else {}
    shaped.update(old)
    for g, items in SHOTS.items():
        if only and g not in only: continue          # level.py chicken: only that pack
        pack(g, [(n, shot(take(n), db=db), dict(v=v, **({"first": True} if n in FIRST else {}), **({"group": GROUP[g]} if g in GROUP else {})))
                 for n, (db, v) in items.items()], "pack_"+g)
    if not only or "loops" in only:
        for n, (fade, db, flat, v) in LOOPS.items():
            x = take(n); x = flatten(x, *flat) if flat else x; y = loop(x, fade, db); save(os.path.join(OUT, n+".flac"), y)
            shaped[n] = dict(file=n, hit=0, len=round(len(y)/SR, 3), v=v, loop=True)
        print("loops", len(LOOPS))
    if not only or "music" in only:
        d = os.path.join(HERE, "raw_music")
        for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
            music(f[:-4], os.path.join(d, f), -18)
    json.dump(shaped, open(os.path.join(HERE, "shaped.json"), "w"), indent=0)
    for n in sorted(shaped):
        d = shaped[n]; print(f"  {n:18s} len {d['len']:5.2f} s  hit {d['hit']:5.3f} s  v {d['v']}")
    print(len(shaped), "sounds shaped")
main()
