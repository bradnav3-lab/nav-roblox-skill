# Skill copy: Collects every uploaded animal's ids and measures into config/animals.json and writes src/shared/AnimalAssets.luau.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: python3 tools/gen_animals.py --collect | --check
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""The animals' uploaded ids and measures: config/animals.json, and the module the game reads, src/shared/AnimalAssets.luau
(never edited by hand; CLAUDE.md rule 4: ids live in config, never typed into code).

  python3 tools/gen_animals.py --collect   read art/animals/<id>/roblox/ (model_id, anim_ids.json, meta.json, rest.json)
                                           for every animal built there, write them into config/animals.json, then the module
  python3 tools/gen_animals.py             write the module from config/animals.json
  python3 tools/gen_animals.py --check     exit 1 if the module is out of date

config/roblox.json names the file ("animals_file"). Each animal: its rarity, the model's asset id and its one MeshPart's name and
size in studs (its height is the rarity's "stands" in config/economy.json: the build checks that), the clips' Animation ids, and
from meta.json how fast its Walk carries it (studs a second) and how long its Reveal lasts.
A zone's alpha (config/economy.json zones[].alpha, BIBLE.md 5.5) is an Epic tagged ALPHA: it stands alphas.stands, is
written with alpha = true and its zone, and must have the alpha's clips too (Wake, Warn, Kick, Flee; added in step 5b).
Step 10: an animal's mutation looks (BIBLE.md 5.3), each its own uploaded model, from art/animals/<id>/mutations/ids.json
(art/animals/mutations/upload_looks.py), written as looks = {Golden = {model, tris, reveal?}, ...}. reveal is the look's own
lifted Reveal clip (anim_ids.json Reveal<Look>, made by art/animals/mutations/reveal_lift.py) where the plain one would
push a piece under the ground. --collect refuses an animal that has some looks but not all six."""
import hashlib
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROBLOX = json.load(open(os.path.join(ROOT, "config", "roblox.json")))
SRC = os.path.join(ROOT, ROBLOX.get("animals_file", "config/animals.json"))
DST = os.path.join(ROOT, "src", "shared", "AnimalAssets.luau")
ART = os.path.join(ROOT, "art", "animals")
ECON = json.load(open(os.path.join(ROOT, "config", "economy.json")))
CLIPS = ("Idle", "Idle2", "Walk", "Stuck", "Reveal")
ALPHA_CLIPS = ("Wake", "Warn", "Kick", "Flee")
LOOKS = tuple(m["id"] for m in ECON.get("mutations", []))
RARE_FOUR = ECON.get("rare", {}).get("animals", {})   # (skill copy) a game without rare four, hamsters or alphas still works


CREATURES = ("legendary", "mythic", "secret", "divine")   # (step 11b) a zone's invented creatures: visitors and leaders


def rarity_of(name):
    """(rarity, stands, the zone it is the alpha of or None). A zone's Legendary, Mythic, Secret or Divine (step 11b)
    is that rarity, stands its rarity's height, and has a Flee clip (a visitor or a stampede leader running)."""
    if name == ECON.get("hamsters", {}).get("species"):
        # (step 12) the helper: at a Common's height, with the herd's five clips; no zone's animal
        return "Common", ECON["hamsters"]["stands"], None
    for z in ECON["zones"]:
        if z.get("alpha") == name:
            return "Epic", ECON.get("alphas", {}).get("stands", 12), z["id"]
        for c in CREATURES:
            if z.get(c) == name:
                r = next(r for r in ECON["rarities"] if r["id"].lower() == c)
                return r["id"], r["stands"], None
        for i, s in enumerate(z.get("herd", [])):
            if s == name:
                r = ECON["rarities"][i]
                return r["id"], r["stands"], None
        if name in z.get("rare", []):
            # (round four) one of its rare four: its own rarity and height (config rare.animals); it runs with its Walk
            # as the herd does, so it needs no Flee
            a = RARE_FOUR[name]
            return a["rarity"], a["stands"], None
    raise SystemExit("%s is in no zone's herd or rare four and is no zone's alpha or creature (config/economy.json)" % name)


def collect():
    data = json.load(open(SRC)) if os.path.exists(SRC) else {}
    animals = data.get("animals", {})
    for pid in sorted(os.listdir(ART)):
        d = os.path.join(ART, pid, "roblox")
        need = [os.path.join(d, f) for f in ("model_id", "anim_ids.json", "meta.json", "rest.json")]
        if not all(os.path.exists(p) for p in need):
            continue
        rest = json.load(open(need[3]))
        meta = json.load(open(need[2]))
        ids = json.load(open(need[1]))
        name = rest["part"]
        r, stands, alpha_of = rarity_of(name)
        four = name in RARE_FOUR
        want = CLIPS + (
            ALPHA_CLIPS if alpha_of
            else ("Flee",) if r not in ("Common", "Uncommon", "Rare", "Epic") and not four
            else ())
        missing = [c for c in want if c not in ids]
        if missing:
            raise SystemExit("%s has no upload for %s" % (name, missing))
        h = rest["size"][1]
        if abs(h - stands) > 0.02:
            raise SystemExit("%s stands %.2f, its rarity %s stands %.2f" % (name, h, r, stands))
        animals[name] = {
            "id": pid,
            "rarity": r,
            "model": int(open(need[0]).read().strip()),
            "part": name,
            "size": [round(v, 3) for v in rest["size"]],
            "walk_speed": meta["walk_speed"],
            "reveal_s": meta["reveal_s"],
            "clips": {c: int(ids[c]) for c in want},
        }
        if alpha_of:
            animals[name]["alpha"] = alpha_of
        lp = os.path.join(ART, pid, "mutations", "ids.json")
        if os.path.exists(lp):
            got = json.load(open(lp))
            lacking = [m for m in LOOKS if m not in got]
            if lacking:
                raise SystemExit("%s has looks but none uploaded for %s" % (name, lacking))
            looks = {}
            for m in LOOKS:
                looks[m] = {"model": int(got[m]["model"]), "tris": int(got[m]["tris"])}
                if ("Reveal" + m) in ids:
                    looks[m]["reveal"] = int(ids["Reveal" + m])
            animals[name]["looks"] = looks
    data = {
        "_doc": "Every animal built and uploaded for this game (written by tools/gen_animals.py --collect from "
        "art/animals/<id>/roblox/; the game reads src/shared/AnimalAssets.luau, made from this). size: the one MeshPart's "
        "size in studs, its height the rarity's stands. clips: Animation ids (Idle, Idle2 in the pen; Walk; Stuck on the "
        "ball; Reveal at the pop, step 7; an alpha's Wake, Warn, Kick and Flee, step 9; a Legendary or rarer creature's Flee, step 11b). alpha: the zone it is the alpha of. walk_speed: studs a second its Walk clip carries it. looks: each mutation's own "
        "model (step 10), its triangles, and reveal, the look's own lifted Reveal clip where it has one. Never another game's ids.",
        "animals": dict(sorted(animals.items())),
    }
    with open(SRC, "w") as f:
        json.dump(data, f, indent=2)
        f.write("\n")
    print("wrote", os.path.relpath(SRC, ROOT), len(animals), "animals")


def lua_module():
    raw = open(SRC, "rb").read()
    data = json.loads(raw)
    out = [
        "--!nocheck",
        "-- GENERATED by tools/gen_animals.py from %s: do not edit by hand." % os.path.relpath(SRC, ROOT),
        "-- Each animal's uploaded model and clips (asset ids) and its measures; Shared/Animals reads it.",
        "",
        "local AnimalAssets: any = {",
    ]
    for name, a in data["animals"].items():
        out.append("\t%s = {" % name)
        out.append('\t\trarity = "%s",' % a["rarity"])
        if a.get("alpha"):
            out.append('\t\talpha = "%s",' % a["alpha"])
        out.append("\t\tmodel = %d," % a["model"])
        out.append('\t\tpart = "%s",' % a["part"])
        out.append("\t\tsize = Vector3.new(%s, %s, %s)," % tuple(repr(float(v)) for v in a["size"]))
        out.append("\t\twalkSpeed = %s," % repr(float(a["walk_speed"])))
        out.append("\t\trevealS = %s," % repr(float(a["reveal_s"])))
        out.append("\t\tclips = {")
        for c in CLIPS + ALPHA_CLIPS:
            if c in a["clips"]:
                out.append("\t\t\t%s = %d," % (c, a["clips"][c]))
        out.append("\t\t},")
        if a.get("looks"):
            out.append("\t\tlooks = {")
            for m, l in a["looks"].items():
                extra = (", reveal = %d" % l["reveal"]) if l.get("reveal") else ""
                out.append("\t\t\t%s = { model = %d, tris = %d%s }," % (m, l["model"], l["tris"], extra))
            out.append("\t\t},")
        out.append("\t},")
    out.append("}")
    out.append("")
    out.append('AnimalAssets._checksum = "%s"' % hashlib.sha1(raw).hexdigest()[:12])
    out.append("")
    out.append("for _, a in AnimalAssets do")
    out.append('\tif type(a) == "table" then')
    out.append("\t\ttable.freeze(a.clips)")
    out.append("\t\tif a.looks then")
    out.append("\t\t\tfor _, l in a.looks do")
    out.append("\t\t\t\ttable.freeze(l)")
    out.append("\t\t\tend")
    out.append("\t\t\ttable.freeze(a.looks)")
    out.append("\t\tend")
    out.append("\t\ttable.freeze(a)")
    out.append("\tend")
    out.append("end")
    out.append("")
    out.append("return table.freeze(AnimalAssets)")
    return "\n".join(out) + "\n"


if __name__ == "__main__":
    if "--collect" in sys.argv:
        collect()
    text = lua_module()
    if "--check" in sys.argv:
        ok = os.path.exists(DST) and open(DST).read() == text
        print("AnimalAssets up to date" if ok else "AnimalAssets OUT OF DATE: run python3 tools/gen_animals.py")
        sys.exit(0 if ok else 1)
    open(DST, "w").write(text)
    print("wrote", os.path.relpath(DST, ROOT))
