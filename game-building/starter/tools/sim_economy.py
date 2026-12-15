"""Simulate the starter's sample loop from config/economy.json and judge it against its targets.

  python3 tools/sim_economy.py            run sim.players seeded players, print the medians and the verdict
  python3 tools/sim_economy.py --story    one player's minute-by-minute story (seed 1)

It prints ALL TARGETS OK (exit 0) when the median player reaches every target in config "targets" within
sim.tolerance, and TARGETS FAILED (exit 1) otherwise. Run it after every change to economy.json.

This is the pattern every game's simulator follows (manual 06-economy-and-numbers.md):
  1. read the same JSON the game reads, through gen_config (so the numbers can never differ);
  2. play the loop second by second the way a real player would: press, wait, buy the next thing when it is affordable,
     and stand idle part of the time (sim.idle_share), with a seeded random so a run is repeatable;
  3. record the simulated second at which each milestone happens;
  4. take the median over many seeded players, turn it into real minutes (times sim.real_over_sim: real play is
     slower than a perfect simulated player), and compare each with its target.
Roll Up Animals' full simulator (game-building/tools/sim_economy.py) does the same for a much bigger loop: runs, pops,
rolls, rebirths and income, with --solve to tune prices to the targets.
"""
import json
import os
import random
import statistics
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_config  # noqa: E402  (the same JSON, the same checks)

MILESTONES = {"first_upgrade": 2, "third_upgrade": 4, "fifth_upgrade": 6, "every_upgrade": None}


def load():
    data = json.load(open(gen_config.SRC))
    gen_config.check(data)
    return data


def play(data, seed, story=False):
    rng = random.Random(seed)
    c, ups, sim = data["collect"], data["upgrades"]["list"], data["sim"]
    last = len(ups)
    milestones = dict(MILESTONES)
    milestones["every_upgrade"] = last
    reached = {}
    cash, owned, t = float(data["money"]["start_cash"]), 1, 0.0
    step = c["cooldown_s"]
    press_every = max(step, 1.0 / sim["presses_per_s"])
    next_press = 0.0
    limit = sim["max_minutes"] * 60
    while t < limit and len(reached) < len(milestones):
        t += step
        best = ups[owned - 1]
        cash += best["income"] * step
        idle = rng.random() < sim["idle_share"]
        if not idle and t >= next_press:
            pay = c["cash"] * best["click"]
            if rng.random() < c["bonus_chance"]:
                pay *= c["bonus_mult"]
            cash += pay
            next_press = t + press_every
        while owned < last and cash >= ups[owned]["price"]:
            cash -= ups[owned]["price"]
            owned += 1
            if story:
                print(f"  {t / 60:6.2f} min  bought {ups[owned - 1]['id']}")
        for name, need in milestones.items():
            if name not in reached and owned >= need:
                reached[name] = t
    return reached


def main():
    data = load()
    sim, targets = data["sim"], {k: v for k, v in data["targets"].items() if not k.startswith("_")}
    if "--story" in sys.argv:
        print("one simulated player (seed 1), simulated minutes:")
        play(data, 1, story=True)
        return
    runs = [play(data, seed) for seed in range(1, sim["players"] + 1)]
    ok = True
    print(f"{sim['players']} players, real minutes = simulated x {sim['real_over_sim']}, tolerance {sim['tolerance']:.0%}")
    print(f"  {'target':16s} {'want':>8s} {'median':>8s}")
    for name, want in targets.items():
        times = [r.get(name) for r in runs]
        if any(x is None for x in times):
            print(f"  {name:16s} {want:8.2f}    never  FAIL")
            ok = False
            continue
        real = statistics.median(times) / 60 * sim["real_over_sim"]
        good = abs(real - want) <= want * sim["tolerance"]
        ok = ok and good
        print(f"  {name:16s} {want:8.2f} {real:8.2f}  {'ok' if good else 'FAIL'}")
    print("ALL TARGETS OK" if ok else "TARGETS FAILED")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
