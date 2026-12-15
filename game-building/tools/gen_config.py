"""EXAMPLE ONLY (game-building/tools): Roll Up Animals' full config generator (odds solved by bisection, "1 IN N",
walls and prices), kept to read and copy from. It runs only against Roll Up Animals' own config/economy.json, which
is not included. A new game gets the small working version in starter/tools/gen_config.py (new_game.sh copies the
starter's first and never overwrites it), and grows that one, borrowing from this file (manual
06-economy-and-numbers.md).

Generate src/shared/EconomyConfig.luau from config/economy.json (never hand-copy numbers).

  python3 tools/gen_config.py           check the JSON, work out the derived tables and write the module
  python3 tools/gen_config.py --check   exit 1 if the module is out of date
  python3 tools/gen_config.py --odds    print the derived odds and "1 IN N" table

Copied from Fight for Animals' tools/gen_config.py (itself adapted from Steal a Ride) and adapted for Roll Up Animals.
Keys starting with "_" (notes) are dropped, and so are the groups only tools read ("sim", "targets"). The module
carries the JSON's checksum (EconomyConfig._checksum) so a playtest log can prove which numbers it ran with, and
every table is frozen, so no system can change a number at runtime by accident.

What is worked out here and never typed (bible 5.4), under EconomyConfig.derived:

  * the chance of a single try for each animal size and mutation. The tables in "sizes" and "mutations" are what a
    FULL ball gets with three plain dice and the first ball (luck.odds_for). LUCK xN is N tries and the best counts,
    so with q the chance that one try gives at least size s, the chance over N tries is 1 - (1 - q)^N; q is solved by
    bisection so that its average over every roll of those dice is the table's chance of at least s (Fight for
    Animals' sim_economy._base, the same method). The tables are then exactly true for that ball, and more luck only
    improves on them. sizeTry[i] is one try's chance of exactly size i, sizeAtLeastTry[i] of size i or bigger; the
    same for mutations, where index 0 is no mutation;
  * oneIn[size][mutation] (mutation "None" for none): the "1 IN N" a reveal prints, the chance of that size and that
    mutation together under those same odds, a whole number under 10 and two significant figures above it; and
    oneInSize[size], the chance of the size alone, which a reveal prints while luck.mutations_live is false (no
    mutation is rolled before build step 10, so the size alone is the truth of what is shown);
  * ballSecs and ballTop: what a FULL ball of each limit bursts into and its keeper, from the simulator (step 12);
  * the walls of every zone in Roll Power, the points at which a ball of each limit is FULL and HALF, and the price of
    every ROLL FASTER level and BIGGER PEN slot once their first price is set.
"""
import hashlib
import json
import math
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "config", "economy.json")
DST = os.path.join(ROOT, "src", "shared", "EconomyConfig.luau")
IDENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*$")
TOOLS_ONLY = ("sim", "targets")


def lua(v, ind=0):
    pad = "\t" * (ind + 1)
    end = "\t" * ind
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        if isinstance(v, float) and (math.isnan(v) or math.isinf(v)):
            raise ValueError("no NaN or infinity in the config")
        return repr(v)
    if isinstance(v, str):
        return json.dumps(v)
    if isinstance(v, list):
        assert all(x is not None for x in v), "a null inside a list would leave a hole in a Luau array"
        if all(not isinstance(x, (dict, list)) for x in v):
            return "{ " + ", ".join(lua(x) for x in v) + " }"
        return "{\n" + "".join(f"{pad}{lua(x, ind + 1)},\n" for x in v) + end + "}"
    if isinstance(v, dict):
        items = [(k, x) for k, x in v.items() if not k.startswith("_") and x is not None]
        if not items:
            return "{}"
        out = "{\n"
        for k, x in items:
            key = k if IDENT.match(k) else f"[{json.dumps(k)}]"
            out += f"{pad}{key} = {lua(x, ind + 1)},\n"
        return out + end + "}"
    raise TypeError(type(v))


# ---------------------------------------------------------------- the odds (bible 5.4)


def luck_dist(data, dice, ball_luck=1.0, rebirths=0, extra=1.0):
    """Every LUCK the dice can give, with its chance: the faces multiplied together, times the ball, rebirths and any
    other multiple, capped (luck.cap). Returns [(N, chance)]."""
    faces = data["dice"]["faces"]
    acc = {1: 1.0}
    for _ in range(dice):
        grown = {}
        for n, p in acc.items():
            for f in faces:
                grown[n * f] = grown.get(n * f, 0.0) + p / len(faces)
        acc = grown
    mult = ball_luck * (1 + data["luck"]["rebirth_each"] * rebirths) * extra
    out = {}
    for n, p in acc.items():
        m = min(n * mult, data["luck"]["cap"])
        out[m] = out.get(m, 0.0) + p
    return sorted(out.items())


def tries(q, n):
    """N tries at a chance q, the best counts: the chance that at least one gives it."""
    return 1 - (1 - q) ** n


def solve_try(dist, P):
    """The chance of one try that gives the chance P on average over every roll of the dice (Fight for Animals' _base)."""
    if P <= 0:
        return 0.0
    if P >= 1:
        return 1.0
    lo, hi = 0.0, 1.0
    for _ in range(100):
        q = (lo + hi) / 2
        if sum(p * tries(q, n) for n, p in dist) < P:
            lo = q
        else:
            hi = q
    return (lo + hi) / 2


def table_chances(rows):
    """Each row's chance of exactly it; a row whose chance is null is 'the rest'."""
    rest = 1 - sum(r["chance"] for r in rows if r.get("chance") is not None)
    return [rest if r.get("chance") is None else r["chance"] for r in rows]


def at_least_tries(dist, exact):
    """From the exact chances of a ladder ordered from least to most rare (index 0 the plain one), one try's chance of
    each step or rarer, and of exactly each step."""
    cum = [sum(exact[i:]) for i in range(len(exact))]
    atleast = [1.0] + [solve_try(dist, cum[i]) for i in range(1, len(exact))]
    exact_try = [atleast[i] - (atleast[i + 1] if i + 1 < len(atleast) else 0.0) for i in range(len(atleast))]
    return atleast, exact_try


def shown_one_in(n):
    """'1 IN N' as a reveal prints it: a whole number under 10, two significant figures from 10 up."""
    if n < 10:
        return max(1, int(math.floor(n + 0.5)))
    unit = 10 ** (int(math.floor(math.log10(n))) - 1)
    return int(math.floor(n / unit + 0.5)) * unit


def ball_luck(data, ball_id):
    return next(b["luck"] for b in data["balls"] if b["id"] == ball_id)


def odds(data):
    of = data["luck"]["odds_for"]
    dist = luck_dist(data, of["dice"], ball_luck(data, of["ball"]), of["rebirths"])
    size_exact = table_chances(data["sizes"])
    mut_rows = [{"id": "None", "chance": None}] + data["mutations"]
    mut_exact = table_chances(mut_rows)
    size_atleast, size_try = at_least_tries(dist, size_exact)
    mut_atleast, mut_try = at_least_tries(dist, mut_exact)
    one_in, one_in_exact = {}, {}
    one_in_size = {s["id"]: shown_one_in(1 / ps) for s, ps in zip(data["sizes"], size_exact)}
    for s, ps in zip(data["sizes"], size_exact):
        one_in[s["id"]], one_in_exact[s["id"]] = {}, {}
        for m, pm in zip(mut_rows, mut_exact):
            n = 1 / (ps * pm)
            one_in_exact[s["id"]][m["id"]] = n
            one_in[s["id"]][m["id"]] = shown_one_in(n)
    return {
        "_doc": "Worked out by tools/gen_config.py (docs/ECONOMY.md section 3). Index 1 of the size lists is Normal; index 1 of the mutation lists is no mutation, then the mutations in order.",
        "sizeTry": size_try,
        "sizeAtLeastTry": size_atleast,
        "mutationIds": [m["id"] for m in mut_rows],
        "mutationTry": mut_try,
        "mutationAtLeastTry": mut_atleast,
        "oneIn": one_in,
        "oneInSize": one_in_size,
    }, dist, one_in_exact


def check_odds(data, derived, dist):
    """The single-try chances give back every table exactly under luck.odds_for (to a billionth)."""
    for name, rows, atleast in (
        ("sizes", data["sizes"], derived["sizeAtLeastTry"]),
        ("mutations", [{"id": "None", "chance": None}] + data["mutations"], derived["mutationAtLeastTry"]),
    ):
        exact = table_chances(rows)
        got = [sum(p * tries(q, n) for n, p in dist) for q in atleast] + [0.0]
        for i, r in enumerate(rows):
            back = got[i] - got[i + 1]
            assert abs(back - exact[i]) < 1e-9, f"{name}[{r['id']}]: the single tries give {back}, the table {exact[i]}"


# ---------------------------------------------------------------- what the game reads, checked


def check(data):
    ids = lambda rows: [r["id"] for r in rows]
    rar = ids(data["rarities"])
    assert rar == ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine"], "rarities: the eight, in order"
    earns = [r["earn"] for r in data["rarities"]]
    assert all(a < b for a, b in zip(earns, earns[1:])), "rarities[].earn must climb"
    assert data["rarities"][3]["earn"] < data["alphas"]["earn"] < data["rarities"][4]["earn"], "an alpha earns between Epic and Legendary"

    zones = data["zones"]
    live = [z for z in zones if z["launch"]]
    assert len(live) == 8, "eight zones at launch"
    step = data["money"]["zone_step"]
    for i, z in enumerate(live):
        assert z["cash"] == step**i, f"zones[{z['id']}].cash must be money.zone_step^{i} = {step**i}"
        assert len(z["herd"]) == 4, f"zones[{z['id']}]: four herd animals"
        assert z["herd_density"] and z["herd_density"] > 0
        if i:
            assert z["gate"] > live[i - 1]["gate"], f"zones[{z['id']}].gate must be above the zone before"
    assert live[0]["gate"] == 0, "the Sunny Farm is open from the start"
    alpha_ids = [z["alpha"] for z in zones]
    assert len(set(alpha_ids)) == len(alpha_ids), "one alpha a zone"
    animals = [a for z in zones for a in z["herd"]] + alpha_ids + [z[k] for z in zones for k in ("legendary", "mythic", "secret", "divine") if z[k]]
    assert len(set(animals)) == len(animals), "every animal id once"
    counts = {k: sum(1 for z in live if z[k]) for k in ("legendary", "mythic", "secret", "divine")}
    assert counts == {"legendary": 7, "mythic": 5, "secret": 3, "divine": 1}, f"7 Legendaries, 5 Mythics, 3 Secrets, 1 Divine (bible section 4): {counts}"
    assert len([a for z in live for a in z["herd"]]) + len(live) + 16 == 56, "56 animals at launch"
    # (round four) the rare four: one a ball size in every live zone, each in rare.animals with its zone and slot
    rare = data["rare"]
    ra = rare["animals"]
    rare_ids = [a for z in zones for a in z.get("rare", [])]
    assert len(set(rare_ids)) == len(rare_ids) and not set(rare_ids) & set(animals), "rare ids once each, none another animal's"
    assert sorted(rare_ids) == sorted(ra), "zones[].rare and rare.animals name the same animals"
    for z in live:
        assert len(z["rare"]) == 4, f"zones[{z['id']}].rare: four, one a ball size"
        for i, a in enumerate(z["rare"]):
            r = ra[a]
            assert r["zone"] == z["id"] and r["slot"] == i + 1, f"rare.animals.{a}: zone {z['id']}, slot {i + 1}"
            assert r["rarity"] in rar and rar.index(r["rarity"]) >= 3, f"rare.animals.{a}: Epic or rarer"
            assert 2.5 <= r["stands"] <= 8.5 and r["earn"] > data["rarities"][3]["earn"], f"rare.animals.{a}: stands, earn above Epic"
        earns = [ra[a]["earn"] for a in z["rare"]]
        tiers = [rar.index(ra[a]["rarity"]) for a in z["rare"]]
        assert all(a <= b for a, b in zip(tiers, tiers[1:])) and all(a < b for a, b in zip(earns, earns[1:])), f"zones[{z['id']}].rare: rarer and earning more slot by slot"
    for g in (rare, rare["stampede"]):
        assert len(g["weights"]) == 4 and all(w > 0 for w in g["weights"]) and g["divine_weight"] > 0
        assert 0 < g["every_s"][0] <= g["every_s"][1] and 1 <= g["max_at_once"] <= 4 * rare["slots_per_species"]
    assert rare["stays_s"] > 0 and rare["leave_speed"] > 0 and 1 <= rare["slots_per_species"] <= 4

    herd = data["herd"]
    assert list(herd["mix"]) == rar[:4], "herd.mix: Common to Epic"
    assert sum(herd["mix"].values()) + herd["props"] == herd["animals"], "herd.mix and herd.props add up to herd.animals"

    ball = data["ball"]
    froms = [s["from"] for s in ball["sizes"]]
    assert [s["size"] for s in ball["sizes"]] == list(range(1, 7)), "ball.sizes: 1 to 5 and MEGA"
    assert froms[0] == 0 and all(a < b for a, b in zip(froms, froms[1:])) and ball["mega_full"] > froms[-1], "ball sizes in order"
    assert list(ball["points"]) == rar[:4] + ["prop"]
    acr = [s["across"] for s in ball["sizes"]]
    assert all(a < b for a, b in zip(acr, acr[1:]))
    assert len(data["run"]["sticks_per_s"]) == 6 and len(data["run"]["chute_trip_s"]) == 6, "run tables: one a ball size, MEGA last"
    assert 0 <= ball["swell"] < min(b / a - 1 for a, b in zip(acr, acr[1:])), "ball.swell must stay below the next size's across"
    assert data["run"]["chute_out_s"] > 0

    field = data["field"]
    assert field["chute_mouths"] >= 1 and field["mouth_across"] >= acr[-1] * (1 + ball["swell"]) + 6, "field: a FULL MEGA ball and its rider fit a chute mouth"
    assert field["chute_mouths"] * field["mouth_across"] < field["width"], "field: the chute mouths fit along the front edge"
    assert 4 <= field["front_clear_studs"] <= field["length"] * 0.1, "field.front_clear_studs: a strip in front of the chutes, small"
    assert 10 <= field["wall_studs"] <= 40, "field.wall_studs: the strip between the field and each side's wall (build step 22b)"
    assert list(herd["bands"]) == rar[:4] + ["prop"], "herd.bands: Common to Epic, then prop"
    for k, (a, b) in herd["bands"].items():
        assert 0 <= a < b <= 1, f"herd.bands.{k}: a share of the field's length, front to back"
    assert herd["graze_studs"][0] < herd["graze_studs"][1] and herd["graze_pause_s"][0] < herd["graze_pause_s"][1]
    assert 0 < herd["flee_speed"] < data["speed"]["base"], "herd.flee_speed: a ball must outrun what it can take"
    assert 0 < herd["tick_s"] <= 0.25 and herd["flee_studs"] > 0 and herd["flee_s"] > 0
    assert 0 <= herd["flee_turn"][0] < herd["flee_turn"][1] <= 1.6, "herd.flee_turn: radians off straight away"
    chk = data["checks"]
    assert 0 < chk["lag_s"] <= 1 and 0 <= chk["lag_studs"] <= 8 and chk["hop_studs"] > 0 and chk["hop_s"] > 0
    assert 0.5 <= chk["track_s"] <= 3 and 1 <= chk["speed_slack"] <= 3 and 1 <= chk["steady_slack"] <= chk["speed_slack"]
    assert 0 <= chk["jump_studs"] <= 12 and 0 <= chk["window_studs"] <= chk["jump_studs"] and 0 < chk["window_s"] < chk["track_s"]
    assert 0 <= chk["steady_studs"] <= 12 and 0 < chk["settle_s"] <= 1.5 and 0 < chk["flag_s"] <= 3 and 0 < chk["chute_back_s"] <= 1
    assert 0 < chk["wheel_wait_s"] <= 3
    feel = data["feel"]
    assert len(feel["camera_studs"]) == 6 and all(a < b for a, b in zip(feel["camera_studs"], feel["camera_studs"][1:])), "feel.camera_studs: one a ball size, stepping back"
    assert 0 < feel["stick_squash"] < 0.2 and 0 <= feel["sizeup_overshoot"] < 0.5
    assert 8 <= feel["rider_rise"] <= 60, "feel.rider_rise: fast enough to keep up with a size-up, slow enough not to throw the rider"

    walls = data["walls"]
    for k in ("farm", "later"):
        assert len(walls[k]) == 5 and all(a <= b for a, b in zip(walls[k], walls[k][1:])), f"walls.{k}: sizes 1 to 5, never falling"
    assert walls["farm"][0] == walls["farm"][1] == 0 and walls["later"][0] == walls["later"][1] == 1, "sizes 1 and 2 open with the zone"

    wl = data["wheels"]["list"]
    assert len(wl) == 10 and wl[0]["price"] == 0 and wl[0]["first_buy_min"] == 0, "ten wheels, the first free"
    assert all(a["rp"] < b["rp"] for a, b in zip(wl, wl[1:])) and all(a["first_buy_min"] < b["first_buy_min"] for a, b in zip(wl, wl[1:]))
    zone_ids = ids(zones)
    assert all(w["zone"] in zone_ids for w in wl)

    balls = data["balls"]
    assert len(balls) == 12 and balls[0]["price"] == 0, "twelve balls, the first free"
    assert all(a["luck"] < b["luck"] for a, b in zip(balls, balls[1:])) and all(a["first_buy_min"] < b["first_buy_min"] for a, b in zip(balls, balls[1:]))
    assert balls[-1]["luck"] == 10, "balls are luck x1 to x10"

    sp = data["speed"]
    steps = sp["steps"]
    assert sp["base"] + len(steps) * sp["per_level"] == 46 and sp["base"] == 26, "roll speed 26 to 46 (bible 5.2, 5.11)"
    assert steps[0] > 0 and all(a < b for a, b in zip(steps, steps[1:])), "speed.steps: the Roll Power of each step, climbing"
    was = [m for m, _ in sp["was"]]
    assert all(a < b for a, b in zip(was, was[1:])) and sp["tolerance"] > 0, "speed.was: [real minutes, speed], in order"
    assert data["pen"]["start_slots"] + data["bigger_pen"]["slots"] == data["pen"]["cash_slots"], "BIGGER PEN takes the pen to pen.cash_slots"
    # (round three, build step 23a) the backpack and an animal in your hands
    assert isinstance(data["backpack"]["max"], int) and data["backpack"]["max"] >= 20, "the backpack holds at least a full pen"
    hold = data["hold"]
    # (2026-12-13, the reference game's designer) carried exactly as big as it stands in the pen: only where one hand ends is a number here
    assert 2 <= hold["two_hands_studs"] <= 6, "one hand holds a small animal (a Chick), two hands anything longer"
    assert not {"scale", "max_studs", "max_tall_studs"} & set(hold), "a carried animal is never shrunk from its pen size"
    assert 0 < hold["jump_s"] <= 1.5 and 0 < hold["place_s"] <= 1.5 and 0 <= hold["wait_s"] < 1
    assert 0 < hold["roam_studs"] <= 8 and 0 < hold["roam_every_s"][0] <= hold["roam_every_s"][1]

    lv = data["rebirths"]["levels"]
    assert len(lv) == 12, "twelve rebirths at launch"
    for i, l in enumerate(lv):
        assert l["n"] == i + 1, f"rebirths.levels[{i}].n is {l['n']}: append, never reorder"
        for need in l["needs"]:
            assert need in alpha_ids, f"rebirth {l['n']} asks for {need}: no such alpha"
        assert l["hamster"] == (l["n"] in data["hamsters"]["at_rebirths"]), f"rebirth {l['n']}: hamster must match hamsters.at_rebirths"
    for key in ("cash", "laps", "at_min"):
        vals = [l[key] for l in lv]
        assert all(a < b for a, b in zip(vals, vals[1:])), f"rebirths.levels[].{key} must climb"

    for rows, name in ((data["sizes"], "sizes"), (data["mutations"], "mutations")):
        ch = [r["chance"] for r in rows if r.get("chance") is not None]
        assert all(a > b for a, b in zip(ch, ch[1:])) and 0 < sum(ch) < 1, f"{name}: each rarer than the last, and some chance left for the plain one"
        ea = [r["earn"] for r in rows]
        assert all(a < b for a, b in zip(ea, ea[1:])), f"{name}[].earn must climb"
    assert data["sizes"][0]["chance"] is None and data["sizes"][0]["earn"] == 1
    wmuts = {w["mutation"]: w["id"] for w in data["weather"]["list"]}
    assert wmuts == {m["id"]: m["weather"] for m in data["mutations"]}, "one weather a mutation, both ways"
    assert data["luck"]["odds_for"]["ball"] in ids(balls)

    pop = data["pop"]
    h = pop["hatch"]
    assert 0 < pop["perfect_window_s"] <= 0.5 and pop["seen_studs"] > 0
    assert len(h["grow_s"]) == len(data["sizes"]) - 1 and all(0 < g <= 1.5 for g in h["grow_s"]), "pop.hatch.grow_s: one growth for each size above Normal"
    assert 0 < h["open_s"] < h["void_s"] <= h["long_void_s"], "pop.hatch: a void is longer than a plain opening, a long void longer still"
    rar = [r["id"] for r in data["rarities"]]
    assert h["void_rarity"] in rar and h["long_void_rarity"] in rar and rar.index(h["void_rarity"]) < rar.index(h["long_void_rarity"]), "pop.hatch: void_rarity, then long_void_rarity, both rarities"
    assert 1 < h["void_one_in"] < h["long_void_one_in"], "pop.hatch: void_one_in under long_void_one_in"
    assert h["watch"] >= 0 and 0 < h["arm_s"] < 3 and h["sim_skip_s"] >= h["arm_s"]
    assert all(h[k] > 0 for k in ("coins_s", "luck_s", "die_s", "squeeze_s", "egg_s", "crack_s", "name_s", "hold_s", "turn_s", "out_s", "prize_gap_s"))
    assert isinstance(data["luck"]["mutations_live"], bool)
    assert isinstance(data["hamsters"]["live"], bool), "hamsters.live: true or false (build step 8)"
    mm = data["rebirths"]["muscle_memory"]
    assert mm["laps"] > 1 and 0 < mm["owned_wheel_price"] <= 1, "rebirths.muscle_memory: laps above 1, owned_wheel_price a share"
    assert isinstance(data["rebirths"]["fence_every"], int) and data["rebirths"]["fence_every"] >= 1
    tallest = max(r["stands"] for r in data["rarities"][:4]) * data["sizes"][-1]["stands_herd"]
    giant = max(data["alphas"]["stands"], max(r["stands"] for r in data["rarities"][4:])) * data["sizes"][-1]["stands_giant"]
    assert max(tallest, giant) <= data["pen"]["max_stand_studs"], "a Cosmic animal must stand inside pen.max_stand_studs"
    assert data["first_minute"]["first_keeper"] in ids(data["sizes"])

    leaders = data["stampede"]["leaders"]
    assert set(leaders) == {z["id"] for z in live}, "stampede.leaders: one a launch zone"
    for z in live:
        kind = leaders[z["id"]]
        assert kind == "shiny_alpha" or z[kind], f"stampede.leaders[{z['id']}] is its {kind}, which it does not have"
    assert any(z["divine"] for z in live if leaders[z["id"]] == "secret")

    assert "daily" not in data, "the Daily Ball is gone (round three, build step 23c): no daily section"
    mins = [g["min"] for g in data["gifts"]["list"]]
    assert mins == [1, 3, 5, 10, 15, 20, 30, 40, 50, 60] and "size_up" in data["gifts"]["list"][-1], "the playtime gifts of bible 5.10; the last a Size-Up Ball"
    assert data["quests"]["per_day"] <= len(data["quests"]["pool"])

    def no_prices(v, path):
        if isinstance(v, dict):
            for k, x in v.items():
                assert k.lower() not in ("price", "robux", "prices"), f"{path}.{k}: no Robux price is kept in economy.json (bible section 11)"
                no_prices(x, f"{path}.{k}")
        elif isinstance(v, list):
            for x in v:
                no_prices(x, path)
    no_prices(data["robux_effects"], "robux_effects")

    for path, price in priced(data):
        assert price is None or (isinstance(price, (int, float)) and price >= 0), f"{path}: a price is null (not yet solved) or a sum of cash"


def priced(data):
    yield from ((f"wheels.list[{w['id']}].price", w["price"]) for w in data["wheels"]["list"])
    yield from ((f"balls[{b['id']}].price", b["price"]) for b in data["balls"])
    yield from ((f"rebirths.levels[{l['n']}].price", l["price"]) for l in data["rebirths"]["levels"])
    yield "bigger_pen.price", data["bigger_pen"]["price"]


def derive(data):
    d, dist, _ = odds(data)
    check_odds(data, d, dist)
    live = [z for z in data["zones"] if z["launch"]]
    w = data["walls"]
    d["walls"] = {
        z["id"]: [w["farm"][i] if z["gate"] == 0 else z["gate"] * w["later"][i] for i in range(5)] for z in live
    }
    sizes = data["ball"]["sizes"]
    full = [sizes[i + 1]["from"] for i in range(len(sizes) - 1)] + [data["ball"]["mega_full"]]
    d["fullAt"] = full
    d["halfAt"] = [f * data["ball"]["half"] for f in full]
    pen = data["bigger_pen"]
    if pen["price"] is not None:
        d["penPrices"] = [pen["price"] * pen["growth"] ** i for i in range(pen["slots"])]
    # (build step 12) what a ball brought home without a run pays: a night ball, the welcome-back ball (the Daily Ball's
    # until build step 23c took it away).
    # The simulator's own FULL ball (sim_economy.path, the first roll speed, no stampede): ballSecs[limit] is what it bursts
    # into, keeper included, in seconds of a Common's pay; ballTop[limit] the rarity index (1 Common) of its keeper.
    # (imported here, not at the top: the simulator imports this module)
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import sim_economy  # noqa: E402

    paths = [sim_economy.path(0, lim, 0, False) for lim in range(1, len(full) + 1)]
    d["ballSecs"] = [round(p["value"], 3) for p in paths]
    d["ballTop"] = [p["top"] + 1 for p in paths]
    d["_balls"] = "ballSecs[limit] / ballTop[limit]: a FULL ball of that limit as the simulator rolls it (tools/sim_economy.py path): what it bursts into in seconds of a Common's pay (times money.base_income, the zone's cash and the cash multipliers), and its keeper's rarity (1 Common). A gift ball pays its fill of it (bible 5.10)."
    d["_walls"] = "walls[zone][size]: the Roll Power that lets a ball reach that size there. fullAt[limit] / halfAt[limit]: the points at which a ball whose limit is that size is FULL / HALF (limit 6 is MEGA)."
    return d


def render():
    raw = open(SRC, "rb").read()
    data = json.loads(raw)
    check(data)
    digest = hashlib.sha1(raw).hexdigest()[:12]
    game = {k: v for k, v in data.items() if k not in TOOLS_ONLY}
    game["derived"] = derive(data)
    return (
        "--!nocheck\n"
        "-- GENERATED by tools/gen_config.py from config/economy.json: do not edit by hand.\n"
        "-- Every number of the game lives in the JSON (Roll Up Animals' docs/ECONOMY.md); EconomyConfig.derived is worked out from it.\n\n"
        f"local EconomyConfig: any = {lua(game)}\n\n"
        f'EconomyConfig._checksum = "{digest}"\n\n'
        "local function deepFreeze(t)\n"
        "\tfor _, v in t do\n"
        '\t\tif type(v) == "table" then\n'
        "\t\t\tdeepFreeze(v)\n"
        "\t\tend\n"
        "\tend\n"
        "\treturn table.freeze(t)\n"
        "end\n\n"
        "return deepFreeze(EconomyConfig)\n"
    ), digest


def print_odds():
    data = json.load(open(SRC))
    d, dist, exact = odds(data)
    check_odds(data, d, dist)
    print(f"LUCK under luck.odds_for: {len(dist)} values, average x{sum(n * p for n, p in dist):.2f}")
    print("size        table      one try")
    for s, q, p in zip(data["sizes"], d["sizeTry"], table_chances(data["sizes"])):
        print(f"  {s['id']:10s} {p:9.5%}  {q:11.7%}")
    print("mutation    table      one try")
    rows = [{"id": "None", "chance": None}] + data["mutations"]
    for m, q, p in zip(rows, d["mutationTry"], table_chances(rows)):
        print(f"  {m['id']:10s} {p:9.5%}  {q:11.7%}")
    print("1 IN N shown (exact):")
    for s in data["sizes"]:
        print("  " + s["id"].ljust(10) + "  ".join(f"{m['id'][:6]} {d['oneIn'][s['id']][m['id']]:,} ({exact[s['id']][m['id']]:,.1f})" for m in rows))


def main():
    if "--odds" in sys.argv:
        return print_odds()
    text, digest = render()
    if "--check" in sys.argv:
        current = open(DST).read() if os.path.exists(DST) else ""
        if current != text:
            print("src/shared/EconomyConfig.luau is out of date: run python3 tools/gen_config.py")
            sys.exit(1)
        print(f"EconomyConfig.luau up to date (economy.json sha1 {digest})")
        return
    with open(DST, "w") as f:
        f.write(text)
    print(f"wrote {os.path.relpath(DST, ROOT)} (economy.json sha1 {digest})")


if __name__ == "__main__":
    main()
