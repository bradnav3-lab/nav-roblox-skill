"""Generate src/shared/EconomyConfig.luau from config/economy.json (never hand-copy numbers).

  python3 tools/gen_config.py           check the JSON, work out the derived numbers and write the module
  python3 tools/gen_config.py --check   exit 1 if the module is out of date (run it before every sync)
  python3 tools/gen_config.py --odds    print the derived odds and their "1 IN N"

The starter's version of Roll Up Animals' tools/gen_config.py (itself from Fight for Animals and Steal a Ride), cut
down to the sample loop. The full one, with dice, luck and solved odds, is game-building/tools/gen_config.py.

Keys starting with "_" (notes) are dropped, and so are the groups only tools read ("sim", "targets"). The module
carries the JSON's checksum (EconomyConfig._checksum, the first 12 hex digits of its sha1) so a playtest log can
prove which numbers it ran with, and every table is frozen, so no system can change a number at run time.

What is worked out here and never typed, under EconomyConfig.derived:
  * bonusOneIn: the "1 IN N" the screen prints for a bonus press, from collect.bonus_chance (shown_one_in);
  * prices: each upgrade's price in order, for the screen and the simulator.
A new game adds its own checks to check() and its own derived numbers to derive(): an odds table, a solved chance,
a price curve. Anything the screen prints as a chance comes from derive(), never from a number typed in Luau.
"""
import hashlib
import json
import math
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.environ.get("GAME_ECONOMY_JSON") or os.path.join(ROOT, "config", "economy.json")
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


def shown_one_in(n):
    """'1 IN N' as the screen prints it: a whole number under 10, two significant figures from 10 up."""
    if n < 10:
        return max(1, int(math.floor(n + 0.5)))
    unit = 10 ** (int(math.floor(math.log10(n))) - 1)
    return int(math.floor(n / unit + 0.5)) * unit


def fail(msg):
    print("economy.json: " + msg)
    sys.exit(1)


def check(data):
    for group in ("money", "collect", "upgrades", "robux"):
        if group not in data:
            fail(f"missing group {group}")
    c = data["collect"]
    if not (0 < c["bonus_chance"] < 1):
        fail("collect.bonus_chance must be between 0 and 1")
    if c["cooldown_s"] <= 0 or c["cash"] <= 0 or c["bonus_mult"] < 1:
        fail("collect: cash and cooldown_s must be above 0, bonus_mult at least 1")
    ups = data["upgrades"]["list"]
    if not ups or ups[0]["price"] != 0:
        fail("upgrades.list: the first upgrade is free (price 0) and owned from the start")
    ids = set()
    for i, u in enumerate(ups):
        if u["id"] in ids:
            fail(f"upgrades.list: {u['id']} twice")
        ids.add(u["id"])
        if i > 0:
            prev = ups[i - 1]
            if u["price"] <= prev["price"] or u["click"] < prev["click"] or u["income"] < prev["income"]:
                fail(f"upgrades.list: {u['id']} must cost more and give at least as much as {prev['id']}")
    r = data["robux"]
    if not r["cash_pack_minutes"] or any(m <= 0 for m in r["cash_pack_minutes"]):
        fail("robux.cash_pack_minutes: one positive number a cash pack")


def derive(data):
    c = data["collect"]
    return {
        "_doc": "Worked out by tools/gen_config.py, never typed.",
        "bonusOneIn": shown_one_in(1 / c["bonus_chance"]),
        "prices": [u["price"] for u in data["upgrades"]["list"]],
    }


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
        "-- Every number of the game lives in the JSON; EconomyConfig.derived is worked out from it.\n\n"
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
    c = data["collect"]
    exact = 1 / c["bonus_chance"]
    print(f"bonus press: chance {c['bonus_chance']:.4%}, exactly 1 in {exact:,.2f}, shown 1 IN {shown_one_in(exact):,}")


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
