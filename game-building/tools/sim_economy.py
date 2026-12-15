"""EXAMPLE ONLY (game-building/tools): Roll Up Animals' full economy simulator (median of seeded players against target
windows, --solve), kept to read and copy from. It runs only against Roll Up Animals' own config/economy.json, which
is not included. A new game gets the small working version in starter/tools/sim_economy.py (new_game.sh copies the
starter's first and never overwrites it), and grows that one, borrowing from this file (manual
06-economy-and-numbers.md).

Pacing check for config/economy.json: plays simulated players through Roll Up Animals' loop from their first second
to their twelfth rebirth and checks when the median one reaches each milestone of BIBLE.md section 7.

  python3 tools/sim_economy.py                   the table and the checks; ALL TARGETS OK or TARGETS FAILED (exit 1)
  python3 tools/sim_economy.py --solve [--write] set every price the bible says the simulator sets (wheels, balls,
                                                 BIGGER PEN, rebirths); --write puts them in
                                                 config/economy.json and runs tools/gen_config.py
  python3 tools/sim_economy.py --story [min]     what one player does, minute by minute, for its first min minutes
  python3 tools/sim_economy.py --share 0.125     the same with another share of play in the wheel (not checked)

Copied from Unbox An Animal's tools/sim_economy.py (its shape: the median of many seeded players against target
windows, ALL TARGETS OK) and rewritten for this game's loop. Every number of the game comes from config/economy.json,
and so does every assumption about the player (its "sim" group); none is typed here. docs/ECONOMY.md section 9 says
how play is modelled and what is not. The method and the 1.5 are Fight for Animals': a simulated player never wastes a
second, so it must reach each target 1.5 times sooner than a real one (sim.real_over_sim), within sim.tolerance.

The player: a free player, alone, playing straight through. It rolls in the zone that pays it most a second, fills
every ball to FULL and goes home, and spends sim.wheel_share of its time in its wheel (catching every bubble), going
there first after a rebirth while muscle memory is on. It buys the next wheel the moment it can, then the cheaper of
the next pen slot and ball, and rebirths the moment the cash and the alphas are there. Its roll speed is the step its
Roll Power is on (speed.steps; build step 22a took ROLL FASTER, the sign that sold it, away). Saving for
a rebirth whose alphas are home, it still buys the next wheel if that wheel's zone is one the rebirth needs (the
Farm, or up to its alpha's zone), but nothing else that the rebirth takes. It goes for
the alpha a rebirth asks for, any alpha it has never brought home (its badge and index page), a visitor sent to it,
and a stampede's leader where its ball can go MEGA.
"""
import bisect
import json
import math
import os
import random
import statistics
import sys
from multiprocessing import Pool

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.environ.get("GAME_ECONOMY_JSON") or os.path.join(ROOT, "config", "economy.json")  # a scratch copy, for trials
sys.path.insert(0, os.path.join(ROOT, "tools"))
import gen_config  # noqa: E402  (the same odds the game will roll with)

E = json.load(open(PATH))
S = E["sim"]
if "--share" in sys.argv:
    S["wheel_share"] = float(sys.argv[sys.argv.index("--share") + 1])
REAL = S["real_over_sim"]
TOL = S["tolerance"]
MIN = 60.0
HOUR = 3600.0

ZONES = [z for z in E["zones"] if z["launch"]]
NZ = len(ZONES)
ZID = [z["id"] for z in ZONES]
ZCASH = [z["cash"] * E["money"]["base_income"] for z in ZONES]
DENS = [z["herd_density"] for z in ZONES]
ALPHA_OF = [z["alpha"] for z in ZONES]
ZONE_IX = {z["id"]: i for i, z in enumerate(ZONES)}
ALPHA_ZONE = {a: i for i, a in enumerate(ALPHA_OF)}
RARITY = {r["id"]: r for r in E["rarities"]}
TIERS = [r["id"] for r in E["rarities"][:4]]
EARN = [RARITY[t]["earn"] for t in TIERS]
ALPHA_EARN = E["alphas"]["earn"]
MIX = [E["herd"]["mix"][t] for t in TIERS]
PROPS = E["herd"]["props"]
POINTS = [E["ball"]["points"][t] for t in TIERS]
PROP_POINTS = E["ball"]["points"]["prop"]
BSIZES = E["ball"]["sizes"]
FROM = [s["from"] for s in BSIZES]  # FROM[i]: points at which the ball is size i + 1
FULL_AT = FROM[1:] + [E["ball"]["mega_full"]]  # FULL_AT[limit - 1]
ACROSS = [s["across"] for s in BSIZES]
REACH = E["ball"]["reach_studs"]
FV = E["fever"]
RUN = E["run"]
STICKS = RUN["sticks_per_s"]
TRIP = RUN["chute_trip_s"]
POP = E["pop"]
# (round four) the rare four: each zone's four, their slot (the ball size it needs), earn, and the clocks
RARE = E["rare"]
FOUR = [[(s, RARE["animals"][s]["slot"], RARE["animals"][s]["earn"], RARE["animals"][s]["rarity"]) for s in z.get("rare", [])]
        for z in ZONES]
HATCH = POP["hatch"]
RAR_AT = {r["id"]: i + 1 for i, r in enumerate(E["rarities"])}


def hatch_len(dice, r, z, m):
    """Step 22d: the pop's show (Shared/HatchRules), seconds from the ball touching the pad to the keeper setting off.
    A pale void for Epic and up or a rare size or mutation (the size and mutation odds stood in for by their places)."""
    void = 2 if r >= RAR_AT[HATCH["long_void_rarity"]] or z >= 5 else 1 if r >= RAR_AT[HATCH["void_rarity"]] or z >= 4 or m >= 4 else 0
    t = HATCH["coins_s"] + HATCH["luck_s"] + HATCH["die_s"] * dice + HATCH["squeeze_s"] + HATCH["egg_s"]
    t += sum(HATCH["grow_s"][:z]) + HATCH["crack_s"] + [HATCH["open_s"], HATCH["void_s"], HATCH["long_void_s"]][void]
    t += HATCH["name_s"] + (HATCH["turn_s"] if m else 0) + HATCH["hold_s"] + HATCH["hold_rarity_s"] * r + HATCH["out_s"]
    return t
SPD = E["speed"]
WALL = E["walls"]
WALLS = [[WALL["farm"][i] if z["gate"] == 0 else z["gate"] * WALL["later"][i] for i in range(5)] for z in ZONES]
WH = E["wheels"]
WHEELS = WH["list"]
BUB = WH["bubble"]
BUB_EVERY = sum(BUB["every_s"]) / len(BUB["every_s"])
HAM = E["hamsters"]
LEVELS = E["rebirths"]["levels"]
MM = E["rebirths"]["muscle_memory"]
BALLS = E["balls"]
PEN = E["pen"]
BPEN = E["bigger_pen"]
DICE = E["dice"]
LUCK = E["luck"]
PITY = E["pity"]
SIZES = E["sizes"]
MUTS = E["mutations"]
SIZE_EARN = [s["earn"] for s in SIZES]
MUT_EARN = [1.0] + [m["earn"] for m in MUTS]  # index 0: no mutation
MUT_TABLE = [m["chance"] for m in MUTS]
AL = E["alphas"]
VIS = E["visitors"]
ST = E["stampede"]
SHINY_P = 1 / E["shinies"]["one_in"]
WEA = E["weather"]
FM = E["first_minute"]
GIFTS = E["gifts"]["list"]
Q = E["quests"]
PAGE = E["index"]["page_cash"]
SLOW = E["players"]["prize_slow"]
TARGETS = {k: v for k, v in E["targets"].items() if not k.startswith("_")}

_ODDS, _, _ = gen_config.odds(E)
SIZE_AT = _ODDS["sizeAtLeastTry"]
MUT_TRY = _ODDS["mutationTry"]  # exact chance of one try, index 0 none


def _atleast(exact):
    return [1.0] + [sum(exact[i:]) for i in range(1, len(exact))]


MUT_AT = _atleast(MUT_TRY)
MUT_AT_WEATHER = []  # under each weather: that mutation weather.mult times likelier on a single try
for _j in range(len(MUTS)):
    _ex = list(MUT_TRY)
    _ex[_j + 1] *= WEA["mult"]
    _ex[0] = 1 - sum(_ex[1:])
    MUT_AT_WEATHER.append(_atleast(_ex))
LEADER_KIND = ST["leaders"]


def tries(q, n):
    return 1 - (1 - q) ** n


def full_s(limit):
    return FULL_AT[limit - 1]


def leader_creature(zi, rng):
    """(rarity, earn, fixed mutation index or None) of zone zi's stampede leader."""
    kind = LEADER_KIND[ZID[zi]]
    z = ZONES[zi]
    if kind == "secret" and z["divine"] and rng.random() < 1 / ST["sunroller_one_in"]:
        return "Divine", RARITY["Divine"]["earn"]
    if kind == "shiny_alpha":
        return "Alpha", ALPHA_EARN
    return {"legendary": "Legendary", "mythic": "Mythic", "secret": "Secret"}[kind], RARITY[{"legendary": "Legendary", "mythic": "Mythic", "secret": "Secret"}[kind]]["earn"]


# ---------------------------------------------------------------- a run, as rolling goes (cached: it is deterministic)

_PATHS = {}


def roll_speed(level):
    return SPD["base"] + SPD["per_level"] * level


def speed_level(rp):
    """The step of speed.steps that Roll Power rp has reached (0: none, the base speed)."""
    return bisect.bisect_right(SPD["steps"], rp)


TOP_LEVEL = len(SPD["steps"])


def path(zi, limit, level, stampede, first_gap=None, flock=1.0):
    """Roll a ball in zone zi from empty to FULL: limit is the biggest size it may reach (6 = MEGA), level the roll
    speed's step (speed_level). Each stick adds the herd's mix of what this ball can take (round four: everything up to its
    limit from the first second, not up to its size; expected shares, so the run is smooth and
    the same every time), at run.sticks_per_s for the size, times roll speed over speed.base, the zone's
    herd_density, stampede.herd_mult in a stampede and FEVER's speed and reach while it lasts. Returns the time to
    FULL, when each size was reached, what is on the ball and what it would burst into (in seconds of a Common's pay)."""
    key = (zi, limit, level, stampede, first_gap, flock)
    if key in _PATHS:
        return _PATHS[key]
    dens = DENS[zi] * (ST["herd_mult"] if stampede else 1) * flock
    sp = roll_speed(level) / SPD["base"]
    pay_st = ST["pay_mult"] if stampede else 1
    full = full_s(limit)
    pts, t, size = 0.0, 0.0, 1
    counts = [0.0] * 4
    props = 0.0
    value = 0.0
    streak, fever_until, fever_s, sticks = 0, -1.0, 0.0, 0
    size_t = {1: 0.0}
    first_t = {}
    first_stick = None
    while pts < full - 1e-9:
        fever = t < fever_until
        rate = STICKS[size - 1] * dens * sp
        if fever:
            d = ACROSS[size - 1]
            rate *= FV["speed"] * (d + 2 * REACH * FV["reach"]) / (d + 2 * REACH)
        gap = 1 / rate
        if first_gap is not None and sticks == 0:
            gap = first_gap
        t += gap
        if fever:
            fever_s += gap
        sticks += 1
        if first_stick is None:
            first_stick = t
        if not fever:
            streak = streak + 1 if gap <= FV["gap_s"] else 1
            if streak >= FV["sticks"]:
                fever_until, streak = t + FV["lasts_s"], 0
        pay = (FV["pay"] if fever else 1) * pay_st
        elig = min(limit, 4)  # (round four: anything up to the upgrade sticks, from the first second)
        tot = sum(MIX[:elig]) + PROPS
        for k in range(elig):
            sh = MIX[k] / tot
            counts[k] += sh
            pts += sh * POINTS[k]
            value += sh * POP["animal_s"] * EARN[k] * pay
        sh = PROPS / tot
        props += sh
        pts += sh * PROP_POINTS
        value += sh * POP["prop_s"] * pay
        while size < limit and pts >= FROM[size] - 1e-9:
            size += 1
            size_t[size] = t
        for k in range(4):
            if k not in first_t and counts[k] >= 1:
                first_t[k] = t
    top = max((k for k in range(4) if counts[k] >= 1), default=0)
    out = {"t_full": t, "size_t": size_t, "counts": counts, "props": props, "value": value, "sticks": sticks,
           "first_t": first_t, "first_stick": first_stick, "fever_s": fever_s, "top": top, "speed": sp}
    _PATHS[key] = out
    return out


def plain_pen_seconds(limit, zi=0):
    """What a FULL ball pays (no stampede, the base roll speed, its keeper not burst) in seconds of a plain full pen of the
    best herd animal that limit rolls, from the same zone (bible 5.11's 'about a minute')."""
    p = path(zi, limit, 0, False)
    keeper = POP["animal_s"] * EARN[p["top"]]
    return (p["value"] - keeper) / (PEN["start_slots"] * EARN[min(limit, 4) - 1])


# ---------------------------------------------------------------- prices (the solved ones are None until set)


def prices_from(e):
    return {
        "wheel": [w["price"] for w in e["wheels"]["list"]],
        "ball": [b["price"] for b in e["balls"]],
        "rebirth": [l["price"] for l in e["rebirths"]["levels"]],
        "pen": e["bigger_pen"]["price"],
    }


PRICES = prices_from(E)


# ---------------------------------------------------------------- the player


class Player:
    def __init__(self, seed, log=None):
        self.rng = random.Random(seed)
        r = self.rng
        self.t = 0.0
        self.cash = 0.0
        self.rp = 0.0
        self.best = 0.0
        self.wheel = 0
        self.wheel_owned = 0
        self.speeds = [(0.0, 0)]  # (time, roll speed step) each time the step changes, for the check against was
        self.slots = PEN["start_slots"]
        self.ball = 0
        self.rb = 0
        self.hamsters = 0
        self.pen = []
        self.pages = set()
        self.fours = {}  # (round four) the rare four found, by zone
        self.alphas_life = set()
        self.ready_life = {}
        self.wheel_time = 0.0
        self.pity_size = 0
        self.pity_mut = 0
        self.golden = 0
        self.size_up = 0
        self.boosts = []
        self.weather = None
        self.weather_end = 0.0
        self.weather_next = r.uniform(*WEA["every_s"])
        self.last_weather = 0
        self.alpha_phase = r.uniform(0, AL["every_s"])
        self.st_phase = r.uniform(0, ST["every_s"])
        self.visitor_next = r.uniform(0, VIS["every_s"])
        self.pending = None
        self.leader_taken = None
        self.day = -1
        self.gift_i = 0
        self.quests = []
        self.quest_bonus = False
        self.keepers = 0
        self.shows = 0
        self.golden_used = False
        self.ms = {}
        self.life_start = 0.0
        self.lives = []
        self.needs_log = []
        self.src = {"pen": 0.0, "pop": 0.0, "gift": 0.0, "sold": 0.0}
        self.src_life = dict(self.src)
        self.wheel_life = 0.0
        self.runs = 0
        self.log = log
        for zi in range(NZ):
            if WALLS[zi][0] <= 0:
                self.mark("zone_" + ZID[zi])

    # -- small things
    @property
    def speed(self):
        """the roll speed's step, from Roll Power (speed.steps)"""
        return speed_level(self.rp)

    def note_speed(self):
        lv = speed_level(self.rp)
        if lv != self.speeds[-1][1]:
            self.speeds.append((self.t, lv))

    def say(self, text):
        if self.log is not None:
            self.log.append(f"{self.t / MIN:7.2f} min  {text}")

    def mark(self, key, t=None):
        if key not in self.ms:
            self.ms[key] = self.t if t is None else t

    def found_four(self, zi, name):
        """(round four) one of a zone's rare four found: its index page counts once all four are"""
        self.mark("first_four")
        got = self.fours.setdefault(zi, set())
        got.add(name)
        if len(got) >= len(FOUR[zi]):
            self.pages.add(("rare", zi))
            self.mark("four_page_" + ZID[zi])

    def cash_mult(self):
        m = LEVELS[self.rb - 1]["cash"] if self.rb else 1
        return m * (1 + PAGE * len(self.pages))

    def laps_mult(self):
        return LEVELS[self.rb - 1]["laps"] if self.rb else 1

    def lap_rp(self):
        return WHEELS[self.wheel]["rp"] * self.laps_mult()

    def income(self):
        return sum(self.pen) * self.cash_mult()

    def luck_extra(self):
        m = 1.0
        for end, mult in self.boosts:
            if end > self.t:
                m *= mult
        return m

    def limit(self, zi):
        lim = 0
        for i in range(5):
            if self.rp >= WALLS[zi][i]:
                lim = i + 1
        return lim

    def opened(self):
        return [zi for zi in range(NZ) if self.rp >= WALLS[zi][0]]

    def awake(self, T):
        return ((T + self.alpha_phase) % AL["every_s"]) < AL["awake_s"] or self.stampede_at(T) is not None

    def next_awake(self, T):
        if self.awake(T):
            return T
        k = math.ceil((T + self.alpha_phase) / AL["every_s"])
        wake = k * AL["every_s"] - self.alpha_phase
        st = self.next_stampede(T)
        return min(wake, st)

    def stampede_at(self, T):
        """(start, end) of the stampede running at time T, or None."""
        k = math.floor((T + self.st_phase) / ST["every_s"])
        start = k * ST["every_s"] - self.st_phase
        if start >= 0 and T - start < ST["lasts_s"]:
            return start, start + ST["lasts_s"]
        return None

    def next_stampede(self, T):
        k = math.floor((T + self.st_phase) / ST["every_s"]) + 1
        return k * ST["every_s"] - self.st_phase

    # -- time passing: the pen earns, hamsters run, the clocks tick
    def advance(self, dt):
        end = self.t + dt
        while True:
            day_end = (self.day + 1) * 24 * HOUR
            nxt = min(self.weather_next, self.visitor_next, self.next_gift_t(), day_end)
            if nxt > end:
                self._flow(end - self.t)
                self.t = end
                break
            self._flow(nxt - self.t)
            self.t = nxt
            if self.t >= day_end:
                self.new_day()
            elif self.t >= self.weather_next:
                self.weather = self.rng.randrange(len(MUTS))
                self.last_weather = self.weather
                self.weather_end = self.t + WEA["lasts_s"]
                self.weather_next = self.t + self.rng.uniform(*WEA["every_s"])
            elif self.t >= self.visitor_next:
                self.visitor()
                self.visitor_next += VIS["every_s"]
            else:
                self.gift()

    def weather_now(self):
        return self.weather if self.weather is not None and self.t < self.weather_end else None

    def _flow(self, dt):
        if dt <= 0:
            return
        earned = self.income() * dt
        self.cash += earned
        self.src["pen"] += earned
        if self.hamsters:
            self.add_rp(self.hamsters * HAM["laps_per_s"] * dt, bubble=1)

    def add_rp(self, laps, bubble):
        """laps of the current wheel; muscle memory counts each laps times until Roll Power is back at its best."""
        per = self.lap_rp() * bubble
        if self.rp < self.best:
            fast = per * MM["laps"]
            need = (self.best - self.rp) / fast
            if laps <= need:
                self.rp += laps * fast
                laps = 0
            else:
                self.rp = self.best
                laps -= need
        self.rp += laps * per
        if self.rp > self.best:
            self.best = self.rp
        self.note_speed()
        for zi in range(NZ):
            if self.rp >= WALLS[zi][0]:
                self.mark("zone_" + ZID[zi])
            if self.rp >= WALLS[zi][4] and zi not in self.ready_life:
                self.ready_life[zi] = self.t
                self.mark("alpha_ready_" + ZID[zi])

    # -- the day: gifts and quests (the stand went in build step 23c)
    def next_gift_t(self):
        if self.gift_i >= len(GIFTS) or self.day < 0:
            return math.inf
        return self.day * 24 * HOUR + GIFTS[self.gift_i]["min"] * MIN

    def new_day(self):
        self.day += 1
        self.gift_i = 0
        self.quests = [[q["id"], q["count"], 0, q["pay_min"]] for q in self.rng.sample(Q["pool"], Q["per_day"])]
        self.quest_bonus = False

    def gift(self):
        g = GIFTS[self.gift_i]
        self.gift_i += 1
        if "cash_min" in g:
            c = self.income() * g["cash_min"] * MIN
            self.cash += c
            self.src["gift"] += c
        if "luck" in g:
            self.boosts.append((self.t + g["luck"]["min"] * MIN, g["luck"]["mult"]))
        self.golden += g.get("golden", 0)
        self.size_up += g.get("size_up", 0)

    def quest(self, kind, n=1):
        for q in self.quests:
            if q[0] == kind and q[2] < q[1]:
                q[2] += n
                if q[2] >= q[1]:
                    c = self.income() * q[3] * MIN
                    self.cash += c
                    self.src["gift"] += c
        if self.quests and not self.quest_bonus and all(q[2] >= q[1] for q in self.quests):
            self.quest_bonus = True
            self.boosts.append((self.t + Q["all_three"]["min"] * MIN, Q["all_three"]["mult"]))

    # -- visitors (bible 5.7)
    def visitor(self):
        zs = [zi for zi in range(1, NZ) if self.limit(zi) >= VIS["needs_size"]]
        if not zs or self.rng.random() >= 1 / (1 + S["visitor_rivals"]):
            return
        zi = zs[-1]
        kind = "Mythic" if ZONES[zi]["mythic"] and self.rng.random() < VIS["mythic_share"] else "Legendary"
        self.pending = (zi, kind, self.t + VIS["stays_s"])

    # -- the dice (bible 5.4)
    def luck(self, dice, golden):
        faces = [self.rng.choice(DICE["faces"]) for _ in range(dice + golden)]
        if self.rng.random() < S["perfect_pop"]:
            lo = min(range(len(faces)), key=lambda i: faces[i])
            faces[lo] = max(faces[lo], self.rng.choice(DICE["faces"]))
        n = 1
        for f in faces:
            n *= f
        n *= BALLS[self.ball]["luck"] * (1 + LUCK["rebirth_each"] * self.rb) * self.luck_extra()
        return min(n, LUCK["cap"])

    def roll(self, n, fixed_mut=None, size_floor=0, pity=False):
        u = self.rng.random()
        z = 0
        for i in range(len(SIZE_AT) - 1, 0, -1):
            if u < tries(SIZE_AT[i], n):
                z = i
                break
        if fixed_mut is not None:
            m = fixed_mut
        else:
            w = self.weather_now()
            at = MUT_AT if w is None else MUT_AT_WEATHER[w]
            u = self.rng.random()
            m = 0
            for i in range(len(at) - 1, 0, -1):
                if u < tries(at[i], n):
                    m = i
                    break
        if pity:
            self.pity_size = 0 if z >= 1 else self.pity_size + 1
            if z == 0 and self.pity_size >= PITY["big_or_better_every"]:
                z, self.pity_size = 1, 0
            self.pity_mut = 0 if m >= 1 else self.pity_mut + 1
            if m == 0 and self.pity_mut >= PITY["mutation_every"]:
                m, self.pity_mut = 1 + self.rng.choices(range(len(MUTS)), weights=MUT_TABLE)[0], 0
        return max(z, size_floor), m

    def shiny_mut(self):
        w = list(MUT_TABLE)
        wn = self.weather_now()
        if wn is not None:
            w[wn] *= WEA["mult"]
        return 1 + self.rng.choices(range(len(MUTS)), weights=w)[0]

    def to_pen(self, earn):
        if len(self.pen) < self.slots:
            self.pen.append(earn)
            return
        lo = min(range(len(self.pen)), key=lambda i: self.pen[i])
        sold = min(self.pen[lo], earn)
        if earn > self.pen[lo]:
            self.pen[lo] = earn
        c = POP["animal_s"] * sold * self.cash_mult()
        self.cash += c
        self.src["sold"] += c

    # -- the shop and the rebirth
    def can_rebirth(self):
        if self.rb >= len(LEVELS):
            return False
        lv, price = LEVELS[self.rb], PRICES["rebirth"][self.rb]
        return price is not None and self.cash >= price and all(a in self.alphas_life for a in lv["needs"])

    def rebirth(self):
        lv = LEVELS[self.rb]
        self.cash -= PRICES["rebirth"][self.rb]
        tot = sum(self.src.values()) - sum(self.src_life.values())
        self.lives.append({"n": lv["n"], "len": self.t - self.life_start, "rp": self.rp, "income": self.income(),
                           "wheel": self.wheel, "speed": self.speed, "pen": sorted(self.pen),
                           "pop_share": (self.src["pop"] - self.src_life["pop"]) / tot if tot else 0.0,
                           "wheel_share": (self.wheel_time - self.wheel_life) / max(1.0, self.t - self.life_start)})
        self.src_life = dict(self.src)
        self.wheel_life = self.wheel_time
        for a in lv["needs"]:
            zi = ALPHA_ZONE[a]
            self.needs_log.append((lv["n"], a, self.ready_life.get(zi), self.t))
        self.rb += 1
        self.mark(f"rebirth_{self.rb}")
        self.say(f"REBIRTH {self.rb} (rp {self.rp:,.0f}, income ${self.income():,.0f}/s)")
        self.cash, self.rp, self.wheel = 0.0, 0.0, 0
        self.note_speed()
        self.alphas_life, self.ready_life = set(), {}
        self.life_start = self.t
        if lv["hamster"]:
            self.hamsters += 1

    def offers(self):
        out = []
        if self.wheel + 1 < len(WHEELS) and PRICES["wheel"][self.wheel + 1] is not None:
            p = PRICES["wheel"][self.wheel + 1] * (MM["owned_wheel_price"] if self.wheel + 1 <= self.wheel_owned else 1)
            out.append(("wheel", p, False))
        if self.slots < PEN["cash_slots"] and PRICES["pen"] is not None:
            out.append(("pen", PRICES["pen"] * BPEN["growth"] ** (self.slots - PEN["start_slots"]), True))
        if self.ball + 1 < len(BALLS) and PRICES["ball"][self.ball + 1] is not None:
            out.append(("ball", PRICES["ball"][self.ball + 1], True))
        return out

    def shop(self):
        while True:
            if self.can_rebirth():
                self.rebirth()
                continue
            offers = self.offers()
            if self.rb < len(LEVELS) and PRICES["rebirth"][self.rb] is not None:
                rp_ = PRICES["rebirth"][self.rb]
                needs = LEVELS[self.rb]["needs"]
                if all(a in self.alphas_life for a in needs) and self.cash >= S["save_from"] * rp_:
                    # the next wheel still, if its zone is one this rebirth needs (a wheel for a later zone would be
                    # gone with the rebirth minutes later); else only what is kept and cheap
                    reach = max((ALPHA_ZONE[a] for a in needs), default=0)
                    nxt = WHEELS[min(self.wheel + 1, len(WHEELS) - 1)]
                    offers = [
                        o
                        for o in offers
                        if (o[0] == "wheel" and ZONE_IX[nxt["zone"]] <= reach) or (o[2] and o[1] <= S["save_frac"] * rp_)
                    ]
            ok = [o for o in offers if o[1] <= self.cash]
            if not ok:
                return
            wheel = [o for o in ok if o[0] == "wheel"]
            kind, price, _ = wheel[0] if wheel else min(ok, key=lambda o: o[1])
            self.cash -= price
            if kind == "wheel":
                self.wheel += 1
                self.wheel_owned = max(self.wheel_owned, self.wheel)
                self.mark(f"wheel_{self.wheel}")
                self.say(f"buys the {WHEELS[self.wheel]['id']} wheel for ${price:,.0f}")
            elif kind == "pen":
                self.slots += 1
                self.mark(f"pen_{self.slots}")
                self.say(f"buys pen slot {self.slots} for ${price:,.0f}")
            else:
                self.ball += 1
                self.mark(f"ball_{self.ball}")
                self.say(f"buys the {BALLS[self.ball]['id']} ball for ${price:,.0f}")

    # -- the wheel (bible 5.2)
    def wheel_session(self, dur, walk=True):
        if walk:
            self.advance(S["walk_s"])
        laps = 0
        for s in range(1, int(round(dur)) + 1):
            bubble = BUB["laps"] if s >= BUB_EVERY and (s % BUB_EVERY) < BUB["lasts_s"] else 1
            self.advance(1 / WH["laps_per_s"])
            self.add_rp(1, bubble)
            laps += 1
        self.wheel_time += dur
        self.quest("Laps", laps)

    def want_wheel(self):
        ahead = self.wheel_time - S["wheel_share"] * self.t
        if self.rp < self.best and ahead < S["wheel_ahead_s"]:
            return True
        return ahead < 0

    # -- where to roll
    def cash_rate(self, zi, extra=0):
        lim = min(6, self.limit(zi) + extra)
        p = path(zi, lim, self.speed, False)
        t = S["walk_s"] + RUN["cannon_load_s"] + RUN["cannon_s"] + p["t_full"] + TRIP[lim - 1] / p["speed"] + RUN["chute_s"] + RUN["chute_out_s"]
        return p["value"] * ZCASH[zi] / t

    def choose(self, stampede):
        zs = self.opened()
        extra = ST["extra_size"] if stampede else (1 if self.size_up else 0)
        if self.pending and self.t < self.pending[2] and self.limit(self.pending[0]) >= VIS["needs_size"]:
            return self.pending[0], False
        if stampede:
            mega = [zi for zi in zs if self.limit(zi) + extra >= 6]
            if mega:
                return max(mega, key=lambda zi: ZCASH[zi]), False
        if self.rb < len(LEVELS):
            for a in LEVELS[self.rb]["needs"]:
                zi = ALPHA_ZONE[a]
                if a not in self.alphas_life and zi in zs and self.limit(zi) + extra >= 5:
                    return zi, True
        for zi in zs:  # an alpha never brought home: its badge and its index page (+5% cash for ever)
            if zi not in self.pages and self.limit(zi) + extra >= 5:
                return zi, True
        top = zs[-2:]
        return max(top, key=lambda zi: (self.cash_rate(zi, extra), zi)), False

    # -- a run (bible 5.1) and its pop (5.3)
    def run(self, stampede=None, tutorial=False):
        zi, want_alpha = (0, False) if tutorial else self.choose(stampede is not None)
        base = self.limit(zi)
        extra, used_up = 0, False
        if stampede is not None:
            extra = ST["extra_size"]
        elif self.size_up > 0:
            extra, used_up = 1, True
            self.size_up -= 1
        limit = min(6, base + extra)
        if tutorial:
            pre = FM["control_after_s"]
            p = path(zi, limit, self.speed, False, first_gap=FM["flock_ring_studs"] / roll_speed(self.speed), flock=FM["flock_density"])
        else:
            pre = S["walk_s"] + RUN["cannon_load_s"] + RUN["cannon_s"]
            p = path(zi, limit, self.speed, stampede is not None)
        t0 = self.t + pre
        t_full = t0 + p["t_full"]
        if self.runs == 1:
            self.mark("first_minute", t0)
        self.mark("first_stick", t0 + p["first_stick"])
        if 2 in p["first_t"]:
            self.mark("first_rare", t0 + p["first_t"][2])
        if 3 in p["first_t"]:
            self.mark("first_epic", t0 + p["first_t"][3])
        start = self.t
        prizes, caught_at, wait = [], None, 0.0
        if self.awake(t0):
            self.quest("DodgeAlpha")  # it hunts every ball under size 5, and this player dodges
        if limit >= 5:
            t5 = t0 + p["size_t"][5]
            wake = self.next_awake(t5)
            if wake <= t_full or want_alpha:
                if wake > t_full:
                    wait = wake - t_full  # a FULL ball can still take a prize: it waits for the alpha to wake
                for _ in range(max(1, int(AL["awake_s"] // AL["respawn_s"]))):
                    if self.rng.random() < S["alpha_catch"]:
                        prizes.append(("Alpha", ALPHA_EARN, zi, None))
                        caught_at = wake
                        break
        if self.pending and self.pending[0] == zi and base + (extra if not used_up else 0) >= VIS["needs_size"]:
            t5 = t0 + p["size_t"][5]
            if t5 <= self.pending[2] and self.rng.random() < S["visitor_catch"]:
                kind = self.pending[1]
                prizes.append((kind, RARITY[kind]["earn"], zi, None))
                caught_at = min(caught_at or t5, t5)
            self.pending = None
        if stampede is not None and limit == 6 and base + extra == 6 and self.leader_taken != stampede[0]:
            t6 = t0 + p["size_t"][6]
            self.leader_taken = stampede[0]  # one leader a zone a stampede: the first MEGA ball to reach it
            if t6 < stampede[1] and self.rng.random() < S["leader_win"]:
                kind, earn = leader_creature(zi, self.rng)
                prizes.append((kind, earn, zi, (1 + self.last_weather) if kind == "Alpha" else None))
                caught_at = min(caught_at or t6, t6)
        # (round four) the rare four: while this ball is on the field its zone's clock sends them in (every_s, in a
        # stampede its own); one that this ball can take is caught rare_catch of the time
        clock = RARE["stampede"] if stampede is not None else RARE
        tt = t0 + self.rng.uniform(0, clock["every_s"][1])
        fours = FOUR[zi]
        while fours and tt < t_full:
            w = [clock["divine_weight"] if f[3] == "Divine" else clock["weights"][f[1] - 1] for f in fours]
            name, slot, earn, rarity = self.rng.choices(fours, weights=w)[0]
            if slot <= min(limit, 4) and self.rng.random() < S["rare_catch"]:
                prizes.append(("Four", earn, zi, name))
            tt += self.rng.uniform(*clock["every_s"])
        slow = 1 / (1 - SLOW) if prizes else 1
        extra_fill = (t_full - caught_at) * (slow - 1) if caught_at is not None and caught_at < t_full else 0.0
        t_pop = t_full + wait + extra_fill + TRIP[limit - 1] / p["speed"] * slow + RUN["chute_s"] + RUN["chute_out_s"]
        self.advance(t_pop - self.t)
        self.runs += 1
        self.quest("RollUp", p["sticks"])
        self.quest("SizeUp", len(p["size_t"]) - 1)
        cash0 = self.cash
        self.pop(zi, p, prizes, tutorial)
        self.say(f"pops a FULL size-{limit if limit < 6 else 'MEGA'} ball in {ZID[zi]}{' (stampede)' if stampede else ''}: {p['sticks']} sticks, {t_pop - start:.0f} s, +${self.cash - cash0:,.0f}; rp {self.rp:,.0f}, ${self.income():,.1f}/s"
                 + (f"; with {', '.join(x[0] for x in prizes)}" if prizes else ""))

    def pop(self, zi, p, prizes, tutorial=False):
        c = p["value"]
        counts = p["counts"]
        kt, km = p["top"], 0
        n_animals = int(round(sum(counts)))
        for _ in range(n_animals):
            if self.rng.random() < SHINY_P:
                tier = self.rng.choices(range(4), weights=counts)[0]
                m = self.shiny_mut()
                c += POP["animal_s"] * EARN[tier] * (MUT_EARN[m] - 1)
                if EARN[tier] * MUT_EARN[m] > EARN[kt] * MUT_EARN[km]:
                    kt, km = tier, m
        fours = sorted([x for x in prizes if x[0] == "Four"], key=lambda x: -x[1])
        prizes = fours[1:] + [x for x in prizes if x[0] != "Four"]
        four_keeper = fours[0] if fours else None
        if four_keeper is None:
            c -= POP["animal_s"] * EARN[kt] * MUT_EARN[km]
        cash = c * ZCASH[zi] * self.cash_mult()
        self.cash += cash
        self.src["pop"] += cash
        self.mark("first_pop")
        self.quest("PopFull")
        n = self.luck(DICE["full"], 1 if self.golden > 0 else 0)
        self.golden_used = self.golden > 0
        if self.golden > 0:
            self.golden -= 1
        z, m = self.roll(n, fixed_mut=km if km else None, size_floor=1 if self.keepers == 0 else 0, pity=True)
        self.keepers += 1
        if four_keeper is not None:
            self.found_four(zi, four_keeper[3])
            self.to_pen(four_keeper[1] * ZCASH[zi] * SIZE_EARN[z] * MUT_EARN[m])
        else:
            self.to_pen(EARN[kt] * ZCASH[zi] * SIZE_EARN[z] * MUT_EARN[m])
        dice = DICE["full"] + (1 if self.golden_used else 0) + 1
        show = hatch_len(dice, kt + 1, z, m)
        self.mark("first_earning", self.t + show / REAL)
        for kind, earn, pz, fixed in prizes:
            if kind == "Four":
                z, m = self.roll(n)
                self.to_pen(earn * ZCASH[pz] * SIZE_EARN[z] * MUT_EARN[m])
                self.found_four(pz, fixed)
                continue
            z, m = self.roll(n, fixed_mut=fixed)
            self.to_pen(earn * ZCASH[pz] * SIZE_EARN[z] * MUT_EARN[m])
            if kind == "Alpha":
                self.alphas_life.add(ALPHA_OF[pz])
                self.pages.add(pz)
                self.mark("first_alpha")
                self.mark("alpha_home_" + ZID[pz])
                self.quest("CatchAlpha")
            else:
                self.mark("first_" + kind.lower())
                if kind == "Divine":
                    self.mark("sunroller")
                if kind == "Secret":
                    self.mark("first_ancient")
        # (step 22d) the show is a cutscene: the player waits through it (each prize hatching after the keeper), the
        # whole of the first pop.hatch.watch, a skip's sim_skip_s after them
        for _kind, _earn, _pz, _fixed in prizes:
            show += HATCH["prize_gap_s"] + hatch_len(0, 5, 1, 0) - (HATCH["coins_s"] + HATCH["luck_s"] + HATCH["squeeze_s"])
        self.watch_show(show)

    def watch_show(self, length):
        """(step 22d) a pop's show: watched whole while the save has seen fewer than pop.hatch.watch, skipped after. A
        cutscene runs in real seconds, which a real player spends no slower than the simulated one: it costs its
        length over sim.real_over_sim of the simulator's time."""
        self.shows += 1
        self.advance((length if self.shows <= HATCH["watch"] else HATCH["sim_skip_s"]) / REAL)

    # -- the first minute (bible section 6), then play
    def tutorial(self):
        self.new_day()
        self.run(tutorial=True)
        self.advance(S["walk_s"])
        laps = 0
        while self.rp < FM["first_wheel_rp"]:
            laps += 1
            bubble = BUB["laps"] if laps >= BUB_EVERY and (laps % BUB_EVERY) < BUB["lasts_s"] else 1
            self.advance(1 / WH["laps_per_s"])
            self.add_rp(1, bubble)
            self.wheel_time += 1 / WH["laps_per_s"]

    def step(self):
        self.shop()
        st = self.stampede_at(self.t)
        if st:
            return self.run(stampede=st)
        nxt = self.next_stampede(self.t)
        if nxt - self.t <= ST["warn_s"]:
            self.wheel_session(nxt - self.t)
            return self.run(stampede=(nxt, nxt + ST["lasts_s"]))
        if self.pending and self.t < self.pending[2]:
            return self.run()
        if self.want_wheel():
            return self.wheel_session(S["wheel_session_s"])
        return self.run()

    def play(self, until_s, stop=None):
        if self.runs == 0:
            self.tutorial()
        while self.t < until_s and self.rb < len(LEVELS):
            if stop and stop(self):
                return
            self.step()
        if stop:
            stop(self)


# ---------------------------------------------------------------- many players, the median


def _play(seed):
    p = Player(seed)
    p.play(S["hours"] * HOUR)
    return {"ms": p.ms, "lives": p.lives, "needs": p.needs_log, "src": p.src, "wheel_time": p.wheel_time, "t": p.t,
            "rb": p.rb, "pen": sorted(p.pen), "speeds": p.speeds}


def play_all(n):
    seeds = [S["seed"] * 1000 + i for i in range(n)]
    with Pool() as pool:
        return pool.map(_play, seeds)


def words(sec):
    m = sec / MIN
    if m < 1.5:
        return f"{sec:.0f} s"
    if m < 100:
        return f"{m:.1f} min"
    return f"{m / 60:.2f} h"


def window(key):
    lo, hi = TARGETS[key]
    return lo * MIN / REAL * (1 - TOL), (hi * MIN / REAL * (1 + TOL)) if hi is not None else math.inf


def report(runs):
    ok = True
    n = len(runs)
    print(f"{n} players, {S['hours']:g} h each at most; the targets are minutes of real play, held to 1/{REAL:g} of them, +-{TOL:.0%}")
    print(f"  {'milestone':18s} {'target (real)':>15s} {'target / ' + format(REAL, 'g'):>15s} {'simulated (median)':>19s} {'1 in 10 .. 9 in 10':>22s}  result")

    def line(key, label=None, target=None, need=True):
        nonlocal ok
        vals = sorted(r["ms"][key] for r in runs if key in r["ms"])
        if target is None and key in TARGETS:
            target = TARGETS[key]
        lo_t, hi_t = target if target else (None, None)
        tgt = "" if not target else (f"{lo_t:g}" if lo_t == hi_t else (f"{lo_t:g} to {hi_t:g}" if hi_t else f"{lo_t:g} or more")) + " min"
        div = "" if not target else (words(lo_t * MIN / REAL) if lo_t == hi_t else (f"{words(lo_t * MIN / REAL)}+" if not hi_t else f"{words(lo_t * MIN / REAL)} to {words(hi_t * MIN / REAL)}"))
        if not vals or len(vals) < n / 2:
            reached = f"{len(vals)} of {n} reach it"
            if target and hi_t is None:
                print(f"  {label or key:18s} {tgt:>15s} {div:>15s} {'most never':>19s} {reached:>22s}  pass")
                return
            print(f"  {label or key:18s} {tgt:>15s} {div:>15s} {'-':>19s} {reached:>22s}  {'FAIL' if target and need else 'info'}")
            if target and need:
                ok = False
            return
        med = statistics.median(vals)
        spread = f"{words(vals[int(len(vals) * 0.1)])} .. {words(vals[min(len(vals) - 1, int(len(vals) * 0.9))])}"
        if target:
            a = lo_t * MIN / REAL * (1 - TOL)
            b = hi_t * MIN / REAL * (1 + TOL) if hi_t else math.inf
            good = a <= med <= b
            if need:
                ok = ok and good
            res = ("pass" if good else "FAIL") if need else ("ok" if good else "off")
        else:
            res = "info"
        print(f"  {label or key:18s} {tgt:>15s} {div:>15s} {words(med):>19s} {spread:>22s}  {res}")

    print("  -- bible section 7")
    zone_key = {z["id"].lower(): "zone_" + z["id"] for z in ZONES}
    for key in TARGETS:
        line(zone_key.get(key.replace("_", ""), key), label=key, target=TARGETS[key])
    print("  -- rebirths (bible 5.11), priced by --solve")
    for lv in LEVELS:
        line(f"rebirth_{lv['n']}", target=[lv["at_min"], lv["at_min"]])
    print("  -- wheels first bought (bible 5.2), priced by --solve")
    for i, w in enumerate(WHEELS[1:], 1):
        line(f"wheel_{i}", label=f"{w['id']} wheel", target=[w["first_buy_min"], w["first_buy_min"]])
    print("  -- balls and BIGGER PEN first bought (the session's schedule, bible 5.11), priced by --solve")
    for i, b in enumerate(BALLS[1:], 1):
        line(f"ball_{i}", label=f"{b['id']} ball", target=[b["first_buy_min"], b["first_buy_min"]])
    line(f"pen_{PEN['start_slots'] + 1}", label=f"pen slot {PEN['start_slots'] + 1}", target=[BPEN["first_buy_min"], BPEN["first_buy_min"]])
    print("  -- the rest (not targets)")
    for s in range(PEN["start_slots"] + 2, PEN["cash_slots"] + 1):
        line(f"pen_{s}", label=f"pen slot {s}")
    for zi in range(NZ):
        line("alpha_ready_" + ZID[zi], label=f"{ALPHA_OF[zi]} ready")

    print("  -- every alpha can be rolled up before the rebirth that asks for it (bible 5.2): median of when it was")
    print("     ready in that life, against that rebirth's target (sim)")
    for lv in LEVELS:
        if not lv["needs"]:
            continue
        due = lv["at_min"] * MIN / REAL * (1 + TOL)
        worst = []
        for r in runs:
            per = [x for x in r["needs"] if x[0] == lv["n"]]
            if per:
                worst.append(max((x[2] if x[2] is not None else x[3]) for x in per))
        if not worst:
            continue
        med = statistics.median(worst)
        good = med <= due
        ok = ok and good
        names = "all eight" if len(lv["needs"]) > 1 else lv["needs"][0]
        print(f"     rebirth {lv['n']:2d} ({names:9s}) ready by {words(med):>9s}   rebirth due by {words(due):>9s}   {'pass' if good else 'FAIL'}")

    print(f"  -- roll speed from Roll Power against ROLL FASTER's old timeline (speed.was, bible 5.2): median, within {SPD['tolerance']:g}")
    cells = []
    for minutes, was in SPD["was"]:
        T = minutes * MIN / REAL
        vals = []
        for r in runs:
            if r["t"] < T:
                continue  # (finished the game before then)
            i = bisect.bisect_right([x[0] for x in r["speeds"]], T) - 1
            vals.append(roll_speed(r["speeds"][max(0, i)][1]))
        if len(vals) < n / 2:
            continue
        med = statistics.median(vals)
        good = abs(med - was) <= SPD["tolerance"]
        ok = ok and good
        cells.append(f"{minutes:g} min {was:g} > {med:g}{'' if good else ' FAIL'}")
    for i in range(0, len(cells), 7):
        print("     " + "   ".join(cells[i : i + 7]))
    lo, hi = S["full_ball_s"]
    print(f"  -- a FULL ball pays about a minute of a plain full pen from the same zone (bible 5.11): {lo:g} to {hi:g} s")
    secs = {lim: plain_pen_seconds(lim) for lim in range(2, 6)}
    good = all(lo <= s <= hi for s in secs.values())
    ok = ok and good
    print("     " + "   ".join(f"limit {lim}: {s:.0f} s" for lim, s in secs.items()) + f"   {'pass' if good else 'FAIL'}")

    print("  -- how it played (info)")
    share = statistics.median(r["wheel_time"] / r["t"] for r in runs)
    src = {k: statistics.median(r["src"][k] / max(1, sum(r["src"].values())) for r in runs) for k in runs[0]["src"]}
    print(f"     share of time in the wheel {share:.0%}; of all cash ever earned (the last lives dwarf the rest): the pen {src['pen']:.0%}, pops {src['pop']:.0%}, gifts {src['gift']:.0%}, animals sold {src['sold']:.0%}")
    for i, lv in enumerate(LEVELS):
        lens = [r["lives"][i]["len"] for r in runs if len(r["lives"]) > i]
        if lens:
            l0 = [r["lives"][i] for r in runs if len(r["lives"]) > i]
            print(f"     life {lv['n']:2d}: {words(statistics.median(lens)):>9s}, ends with Roll Power {statistics.median(x['rp'] for x in l0):,.3g} and ${statistics.median(x['income'] for x in l0):,.3g}/s, wheel {WHEELS[int(statistics.median(x['wheel'] for x in l0))]['id']}, roll speed {roll_speed(statistics.median(x['speed'] for x in l0)):.0f}; pops paid {statistics.median(x['pop_share'] for x in l0):.0%} of its cash, wheel {statistics.median(x['wheel_share'] for x in l0):.0%} of its time")
    for lim in range(2, 7):
        p = path(NZ - 1, lim, TOP_LEVEL, False)
        q = path(0, lim, 0, False)
        print(f"     a FULL size-{lim if lim < 6 else 'MEGA'} ball: {q['sticks']} sticks in {q['t_full']:.0f} s at the start; in the Volcano at full speed {p['t_full']:.0f} s, {p['sticks'] / p['t_full']:.1f} a second")
    print("ALL TARGETS OK" if ok else "TARGETS FAILED")
    return ok


# ---------------------------------------------------------------- --solve: the prices the bible says the simulator sets


def solve_targets():
    out = []
    for i, w in enumerate(WHEELS[1:], 1):
        out.append((w["first_buy_min"], "wheel", i, f"wheel_{i}"))
    for i, b in enumerate(BALLS[1:], 1):
        out.append((b["first_buy_min"], "ball", i, f"ball_{i}"))
    for i, lv in enumerate(LEVELS):
        out.append((lv["at_min"], "rebirth", i, f"rebirth_{lv['n']}"))
    out.append((BPEN["first_buy_min"], "pen", None, f"pen_{PEN['start_slots'] + 1}"))
    return sorted(out, key=lambda x: x[0])


def set_price(kind, idx, value):
    if idx is None:
        PRICES[kind] = value
    else:
        PRICES[kind][idx] = value


def get_price(kind, idx):
    return PRICES[kind] if idx is None else PRICES[kind][idx]


def _replay(args):
    """A fresh player with these prices, played until key happens (or cap): when it happened."""
    prices, key, cap, seed = args
    global PRICES
    PRICES = prices
    p = Player(seed)
    p.tutorial()
    while p.t < cap and p.rb < len(LEVELS) and key not in p.ms:
        p.step()
    return p.ms.get(key, math.inf)


def round_figs(x, figs, how=round):
    """x to figs significant figures; how is round, math.floor or math.ceil."""
    if x <= 0:
        return 0
    unit = 10 ** (math.floor(math.log10(x)) - figs + 1)
    return int(how(x / unit)) * unit if unit >= 1 else round(how(x / unit) * unit, 6)


def solve(write):
    """Each price is found by bisection: the price at which the median of fresh players first buys the thing (or presses
    the rebirth) at its target, a 1.5th of the bible's minutes. The players are the check's own: all sim.players of them
    for a target before sim.solve_all_before_min (real), the first sim.solve_players after it. The search starts from the price
    in config/economy.json (or from nothing with --fresh) and widens until the target lies between its ends; of the two
    prices either side of the target, the one that lands nearer is kept, rounded to sim.price_figures. A rebirth that
    waits for its alphas even when its cash is nothing is given the most cash that still does not hold it back (within a
    fiftieth). Every price is solved in order of target time with the others in place, sweep after sweep, until every
    price lands within half the tolerance, or a sweep changes no price, or sim.solve_sweeps. With --write the prices are saved after every
    sweep, and the module is written at the end."""
    global PRICES
    if "--fresh" in sys.argv or any(v is None or (isinstance(v, list) and None in v) for v in PRICES.values()):
        for kind in ("wheel", "ball", "rebirth"):
            PRICES[kind] = [PRICES[kind][0]] + [None] * (len(PRICES[kind]) - 1)
        PRICES["pen"] = None
    every = [S["seed"] * 1000 + i for i in range(S["players"])]  # the same players the check plays
    pool = Pool()

    def med(key, cap):
        # the first minutes are lumpy and cheap to play, so they are priced on every player the check plays; later
        # ones on the first sim.solve_players of them
        seeds = every if cap <= 2 * S["solve_all_before_min"] * MIN / REAL + 10 * MIN else every[: S["solve_players"]]
        return statistics.median(pool.map(_replay, [(PRICES, key, cap, sd) for sd in seeds]))

    def at(kind, idx, price, key, cap):
        set_price(kind, idx, price)
        return med(key, cap)

    floor = 1.0
    for sweep in range(1, S["solve_sweeps"] + 1):
        worst = 0.0
        before = json.dumps(PRICES)
        for minutes, kind, idx, key in solve_targets():
            T = minutes * MIN / REAL
            cap = T * 2 + 10 * MIN
            old = get_price(kind, idx)
            lo, hi = (max(floor, old / 3), old * 3) if old else (floor, 1e40)
            while lo > floor and at(kind, idx, lo, key, cap) >= T:
                lo = max(floor, lo / 30)
            while hi < 1e40 and at(kind, idx, hi, key, cap) < T:
                hi *= 30
            m_floor = at(kind, idx, floor, key, cap) if lo <= floor and kind == "rebirth" and LEVELS[idx]["needs"] else None
            if m_floor is not None and m_floor >= T:
                # held back by something that is not cash (a rebirth's alphas): the most it can cost without waiting
                lo, hi = floor, max(hi, floor * 30)
                while hi < 1e40 and at(kind, idx, hi, key, cap) <= m_floor * 1.02:
                    lo, hi = hi, hi * 30
                while hi / lo > 1.002:
                    mid = math.sqrt(lo * hi)
                    if at(kind, idx, mid, key, cap) <= m_floor * 1.02:
                        lo = mid
                    else:
                        hi = mid
                cands = [round_figs(lo, S["price_figures"], math.floor)]
            else:
                while hi / lo > 1.002:
                    mid = math.sqrt(lo * hi)
                    if at(kind, idx, mid, key, cap) < T:
                        lo = mid
                    else:
                        hi = mid
                # rounded away from each other, so that a price at a jump (a pop either side) is tried on both sides
                cands = sorted({round_figs(lo, S["price_figures"], math.floor), round_figs(hi, S["price_figures"], math.ceil)})
            best = None
            for cand in cands:
                m = at(kind, idx, cand, key, cap)
                if best is None or abs(m - T) < abs(best[1] - T):
                    best = (cand, m)
            set_price(kind, idx, best[0])
            off = (best[1] - T) / T
            if m_floor is None or m_floor < T:
                worst = max(worst, abs(off))
            note = "  (waits for its alphas: priced not to hold them back)" if m_floor is not None and m_floor >= T else ""
            print(f"  sweep {sweep}  {key:11s} target {T / MIN:8.2f} min sim  price ${best[0]:<12,.6g} bought at {best[1] / MIN:8.2f} min sim  ({off:+.0%}){note}", flush=True)
        print(f"sweep {sweep}: the furthest cash-bound price lands {worst:.0%} from its target", flush=True)
        if write:
            write_prices()
        if worst <= TOL / 2 or json.dumps(PRICES) == before:
            break  # close enough, or a sweep that changed nothing (a target between two pops stays where it is)
    pool.close()
    if write:
        gen_config.main()


def write_prices():
    data = json.load(open(PATH))
    for i, w in enumerate(data["wheels"]["list"]):
        w["price"] = PRICES["wheel"][i]
    for i, b in enumerate(data["balls"]):
        b["price"] = PRICES["ball"][i]
    for i, lv in enumerate(data["rebirths"]["levels"]):
        lv["price"] = PRICES["rebirth"][i]
    data["bigger_pen"]["price"] = PRICES["pen"]
    import fmt_json
    text = fmt_json.fmt(data) + "\n"
    assert json.loads(text) == data
    open(PATH, "w").write(text)
    print("wrote the prices into config/economy.json", flush=True)


def story(minutes):
    log = []
    p = Player(S["seed"] * 1000, log)
    p.play(minutes * MIN)
    print("\n".join(log))
    print("milestones:", ", ".join(f"{k} {words(v)}" for k, v in sorted(p.ms.items(), key=lambda kv: kv[1])))


def main():
    if "--solve" in sys.argv:
        return solve("--write" in sys.argv)
    if "--story" in sys.argv:
        i = sys.argv.index("--story")
        return story(float(sys.argv[i + 1]) if len(sys.argv) > i + 1 and not sys.argv[i + 1].startswith("-") else 30)
    missing = [k for k, v in list(PRICES.items()) if v is None or (isinstance(v, list) and None in v)]
    if missing:
        print(f"prices not set yet ({', '.join(missing)}): run python3 tools/sim_economy.py --solve --write")
        sys.exit(1)
    ok = report(play_all(S["players"]))
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
