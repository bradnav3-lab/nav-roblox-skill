"""The attack sound pass (bible Section 17; the owner 2026-11-06): every attack its own sound, element first,
locked to the animation, licensed library only, picked on the /eb sounds board. Takes are chosen by
tools/sound_ear.py (real waveforms + CLAP); this writes the game's config from its picks.

  python3 tools/sound_pass.py build      config/sounds.json keys + config/attack_sounds.json from audio/pass
                                         (picks.json, wave.json, recipes.py)
  python3 tools/sound_pass.py rights     log every id it uses in audio/RIGHTS.md

Only ProSoundEffects (Roblox's licensed sound library) is searched (RIGHTS.md). Searches are cached in
audio/pass/cache.
"""
import json
import os
import re
import subprocess
import sys
import time
import urllib.parse
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASS = os.path.join(ROOT, "audio", "pass")
CACHE = os.path.join(PASS, "cache")
PICKS = os.path.join(PASS, "picks.json")
WAVE = os.path.join(PASS, "wave.json")
POOL = os.path.join(PASS, "pool.json")
sys.path.insert(0, PASS)
from slots import SLOTS  # noqa: E402

SOUNDS = os.path.join(ROOT, "config", "sounds.json")
ATTACKS = os.path.join(ROOT, "config", "attack_sounds.json")
LIBRARY = {7462895450: "ProSoundEffects", 1: "Roblox"}
# music, beds, UI and footsteps play whole (no trimming, no levelling)
KEEP_WHOLE = {
    "azure_explore", "azure_combat", "azure_boss", "driftwood_hub", "harbor_bed", "swamp_bed", "ocean_bed",
    "click", "hover", "panel_open", "panel_close", "purchase", "quest_complete", "level_up", "notification",
    "error", "boat_water", "wave_lap", "footstep_sand", "glide_wind", "fire_crackle", "water_wave", "tornado",
    "magma_bubble",
}
STOP = {"the", "a", "of", "and", "by", "in", "on", "sfx", "fast", "big", "small", "short", "heavy", "huge"}


def family(title):
    t = re.sub(r"\s*\(SFX\)\s*$", "", title).strip()
    return re.sub(r"\s+\d+$", "", t).strip()


def search(query, user, pages=1):
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, re.sub(r"[^a-z0-9]+", "_", f"{user}_{query}".lower()) + ".json")
    if os.path.exists(path):
        return json.load(open(path))
    out, token = [], None
    for _ in range(pages):
        url = (
            "https://apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Audio"
            f"&query={urllib.parse.quote(query)}&maxPageSize=100&userId={user}"
        )
        if token:
            url += f"&pageToken={urllib.parse.quote(token)}"
        for attempt in range(4):
            try:
                with urllib.request.urlopen(url, timeout=30) as r:
                    d = json.load(r)
                break
            except Exception:  # rate limits and blips: back off and retry
                time.sleep(2 + attempt * 3)
        else:
            raise SystemExit(f"search failed: {query}")
        for x in d.get("creatorStoreAssets", []):
            if x["creator"].get("userId") not in LIBRARY:
                continue
            a = x["asset"]
            out.append({"id": a["id"], "title": a["title"], "dur": a.get("durationSeconds"),
                        "creator": x["creator"]["name"], "type": a.get("audioType")})
        token = d.get("nextPageToken")
        time.sleep(0.25)
        if not token:
            break
    json.dump(out, open(path, "w"))
    return out



# loudness each kind is levelled to, from the waveform (sound_ear analyze): the quieter of the two gains wins, so
# a sustained sound isn't pushed up by its peak. rms is the RMS of the take's active part.
TARGET = {"impact": (0.7, 0.2), "crash": (0.7, 0.2), "whoosh": (0.55, 0.15), "cast": (0.45, 0.12), "tail": (0.4, 0.1), "loop": (0.3, 0.06),
          "after": (0.45, 0.09)}  # after: an Art's aftermath bed (rain, crackling fire, rumbling thunder), 3 to 6 s
MAX_GAIN = 3.0
MAX_LEN = {"impact": 2.2, "crash": 4.0, "whoosh": 1.4, "cast": 6.0, "tail": 3.0, "after": 6.0}
OPTIONS = "ABC"


def variant(kind, w, item, boom=False):
    tp, tr = TARGET[kind]
    vol = max(0.1, min(MAX_GAIN, tp / max(w["max"], 1e-3), tr / max(w["rms"], 1e-3)))
    base = {"id": int(item["id"]), "name": item["title"], "creator": item["creator"], "volume": round(vol, 3)}
    if kind == "loop":
        return dict(base, duration=round(w["len"], 2), loop=True, start=None)
    cap = 4.0 if boom else MAX_LEN[kind]
    start = w["start"]
    stop = min(w["stop"], start + cap)
    return dict(base, duration=round(stop - start, 3), loop=False, start=round(start, 4), stop=round(stop, 4),
                peak=round(min(w["peak"], stop - start), 4))


def pass_keys():
    """The sound keys the last build made (config/attack_sounds.json "slots": slot -> option -> key)."""
    if not os.path.exists(ATTACKS):
        return set()
    return {key for options in json.load(open(ATTACKS)).get("slots", {}).values() for key in options.values()}


def cmd_build():
    sys.path.insert(0, PASS)
    from recipes import BLADE_ELEMENTS, EFFECTS, GROUPS, LEVELS, RECIPES
    from arts.blades import ELEMENTS
    from arts import ARTS

    picks = {k: v for k, v in json.load(open(PICKS)).items() if not k.startswith("_")}
    wave = json.load(open(WAVE))
    pool = json.load(open(POOL))["items"]
    sounds = json.load(open(SOUNDS))
    # drop the keys an earlier build made: exactly the ones it listed (attack_sounds.json "slots"). Dotted keys
    # added by hand (tools/add_sound.py: "tut.*", "enemy.*") are not the pass's and stay (2026-11-12: a build
    # deleted 17 of them when it dropped every dotted key).
    made = pass_keys()
    sounds = {k: v for k, v in sounds.items() if k not in made}
    slots, report = {}, []
    for slot, options in picks.items():
        kind = SLOTS[slot][0]
        slots[slot] = {}
        for opt, ids in options.items():
            key = slot if opt == "_" else f"{slot}.{opt}"
            # (2026-12-04) an ElevenLabs take that is a piece of a pack (tools/eleven_sfx.py) carries its own region
            # of the file in the pick; a library take or a whole file is looked up by its id as before
            vs = [variant(kind, i["wave"], {"id": i["id"], "title": i["title"], "creator": i["creator"]},
                          slot == "ult.boom") if isinstance(i, dict)
                  else variant(kind, wave[str(i)], dict(pool[str(i)], id=i), slot == "ult.boom") for i in ids]
            for v in vs:
                if v.get("start") is None:
                    v.pop("start")
            sounds[key] = vs
            slots[slot][opt] = key
            report.append(f"{key:30s} " + "  ".join(f"{v['id']} {v['name'][:38]} v{v['volume']}" for v in vs))
    # the older shared keys (dash, block, parry, reactions): trimmed to their real start too
    for key, vs in sounds.items():
        if key.startswith("_") or "." in key or key in KEEP_WHOLE:
            continue
        for v in vs:
            w = wave.get(str(v["id"]))
            if not w or v.get("loop"):
                continue
            for f in ("start", "stop", "peak"):
                v.pop(f, None)
            if w["start"] >= 0.02:
                v["start"], v["stop"], v["peak"] = w["start"], min(w["stop"], w["start"] + 3.0), w["peak"]
    sounds["_doc"] = (
        "Sound ids (bible Section 17): free Roblox Creator Store audio from Roblox's licensed library (every id "
        "logged in audio/RIGHTS.md) and, since 2026-12-04, ElevenLabs takes made for this game "
        "(audio/eleven/manifest.json; several are pieces of one pack file, told apart by start and stop). "
        "Each key is a list of variants: one is picked at random, impacts add "
        "+/-5% pitch. volume is the Sound.Volume that levels it; start and stop play only that part of the file "
        "(from its real first transient; no silence before the hit, no long tail); peak is when its loudest "
        "moment comes after start. Keys with dots are the attack sound pass (tools/sound_ear.py picks, "
        "tools/sound_pass.py build): <slot>.<option>."
    )
    json.dump(dict(sorted(sounds.items(), key=lambda kv: (kv[0] != "_doc", kv[0]))), open(SOUNDS, "w"), indent=1)
    old = json.load(open(ATTACKS)) if os.path.exists(ATTACKS) else {}
    attacks = {
        "_doc": "Every attack's sound recipe (audio/pass/recipes.py and audio/pass/arts, built by tools/sound_pass.py "
                "build). slots maps a layer slot to its sound key per option (A, B, C; _ = one fixed key). picks is "
                "the option each attack (and each Art's effect) plays (the /eb sounds board changes it live in "
                "Studio). effects are the Arts' server-effect sounds (<item>.<effect id>); levels how far above the "
                "old mix each Art's group sits (gain on every layer, near: full level out to that many studs).",
        "groups": GROUPS,
        "slots": slots,
        "picks": {k: v for k, v in old.get("picks", {}).items() if k in RECIPES or k in EFFECTS},
        "recipes": RECIPES,
        "effects": EFFECTS,
        "levels": LEVELS,
        # the blades' elements (audio/pass/arts/blade_kit.py): an "elem.<role>" layer plays the slot
        # "elem.<element>.<role>" of the blade that cast the move
        "elements": list(ELEMENTS),
        # the ranged weapons' own voices (audio/pass/arts/ranged_<class>.py ELEMENTS; the styles and ranged
        # overhaul, 2026-11-11): a class skill shared by several weapons names its weapon layers by role the same
        # way, and each weapon's element is in bladeElements with the blades'
        "rangedElements": sorted({e for a in ARTS if a.ITEM.startswith("ranged_") for e in getattr(a, "ELEMENTS", ())}),
        "bladeElements": dict(sorted(BLADE_ELEMENTS.items())),
    }
    for key in list(RECIPES) + list(EFFECTS):
        attacks["picks"].setdefault(key, "A")
    json.dump(attacks, open(ATTACKS, "w"), indent=1)
    open(os.path.join(PASS, "build_report.txt"), "w").write("\n".join(report) + "\n")
    print(f"{len(slots)} slots, {sum(len(v) for v in slots.values())} sound keys, {len(RECIPES)} recipes")


RIGHTS = os.path.join(ROOT, "audio", "RIGHTS.md")
RIGHTS_BEGIN = "<!-- attack sound pass: written by tools/sound_pass.py rights -->"
RIGHTS_END = "<!-- end attack sound pass -->"


def cmd_rights():
    """Logs every id the attack sound pass uses in audio/RIGHTS.md (its own section, rewritten each time)."""
    sounds = json.load(open(SOUNDS))
    rows = []
    made = pass_keys()
    for key in sorted(k for k in sounds if k in made):
        slot = key if key in SLOTS else key.rsplit(".", 1)[0]
        opt = "" if key in SLOTS else f", option {key.rsplit('.', 1)[1]}"
        brief = SLOTS[slot][2]
        for v in sounds[key]:
            basis = ("Roblox licensed sound library (Pro Sound Effects), free for use in Roblox experiences"
                     if v["creator"] == "ProSoundEffects" else "Roblox-owned library audio, free for use in Roblox experiences")
            title = v["name"].replace("|", "/")
            rows.append(f"| {key} | {v['id']} | {title} | {v['creator']} | {v['duration']} | "
                        f"{slot}{opt}: {brief} | Roblox Creator Store | {basis} | {time.strftime('%Y-%m-%d')} |")
    section = "\n".join([
        RIGHTS_BEGIN,
        "## Attack sound pass (2026-11-06)",
        "",
        "Every attack's own sounds (the owner 2026-11-06: element first, locked to the animation; licensed library only),",
        "picked from ProSoundEffects' uploads by ear (`tools/sound_ear.py`: real waveforms + CLAP). Each layer has",
        "options A, B and C for the `/eb sounds` board.",
        "Duration is the part that plays (seconds) after trimming the silence before the hit and the long tail.",
        "",
        "| Sound key | Asset id | Title on the Creator Store | Publisher | Plays (s) | Used for | Source | License basis | Added |",
        "|---|---|---|---|---|---|---|---|---|",
        *rows,
        RIGHTS_END,
    ])
    text = open(RIGHTS).read()
    if RIGHTS_BEGIN in text:
        a = text.index(RIGHTS_BEGIN)
        b = text.index(RIGHTS_END) + len(RIGHTS_END)
        text = text[:a] + section + text[b:]
    else:
        marker = "\n## Not found"
        i = text.index(marker) if marker in text else len(text)
        text = text[:i].rstrip("\n") + "\n\n" + section + "\n" + text[i:]
    open(RIGHTS, "w").write(text)
    print(f"logged {len(rows)} ids in audio/RIGHTS.md")


if __name__ == "__main__":
    cmds = {"build": cmd_build, "rights": cmd_rights}
    if len(sys.argv) < 2 or sys.argv[1] not in cmds:
        raise SystemExit(__doc__)
    cmds[sys.argv[1]]()
