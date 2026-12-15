"""What every blade class shares (docs/BLADES_OVERHAUL.md section 6, the owner 2026-11-10: "the sounds for all the
[sword] moves should be better and like how the arts sounds are now"): the Legendary's short riser, and the blades'
elements. The classes' own slots and recipes are in arts/blade_<class>.py; how the tiers and the element layers
work is in arts/blade_kit.py.

An element belongs to a blade (each class file's BLADE_ELEMENTS), and has three roles a tiered recipe can call for
("elem.charge", "elem.burst", "elem.tail"; the slot here is "elem.<element>.<role>"):
  frost    Frostfang, the Frost Sickle: ice creaking as it grows, a glassy crack and shatter, shards tinkling down
  sea      the Coral Cutlass, the Tidebreaker: water gathering, a hard splash of thrown water, rain and drips
  lantern  the Lighthouse Halberd: a warm flame flaring up, a soft burst of fire, a small fire crackling
  storm    the Storm Pike: static fizzing, the crack of an arc, sparks crackling away
  moon     the Moonsteel Blade: a soft high glassy shimmer (real chimes and glass, never a synth pad), a clear
           bright chime, chimes fading
  rings    the Nine-Ring Saber (Uncommon: its `.t2`): the nine rings chattering, thrown jingling, landing

This file has no recipes, so it has no tab on the board: its slots are heard inside the classes' moves.
"""
from arts.blade_kit import JUNK

GROUP = "Blades"
ITEM = "blades"
IDENTITY = "bl_riser"
ELEMENTS = ("frost", "sea", "lantern", "storm", "moon", "rings")

POOLS = {
    "bl_riser": ["rising whoosh", "reverse whoosh", "suck whoosh", "reverse suck", "reverse swoosh",
                 "ascending whoosh", "tube suck", "riser", "whoosh suction"],
    "el_frost": ["ice crack", "ice shatter", "ice break", "glass shatter", "ice crackle", "ice freeze", "ice cubes",
                 "glass debris", "ice chunk", "glass break", "icicle", "ice cracking", "glass crack", "ice"],
    "el_sea": ["water splash", "splash", "wave crash", "water slap", "water spray", "big splash", "rain on water",
               "water drips", "drip", "wave", "rain", "water movement", "water impact", "water burst", "water swirl",
               "water pour", "water whoosh"],
    "el_lantern": ["torch", "fire whoosh", "flame", "fire burst", "ignite", "fire crackle", "campfire", "fireplace",
                   "embers", "lantern", "candle", "match", "fire"],
    "el_storm": ["electric spark", "electric arc", "electricity", "sparks", "static discharge", "electrical",
                 "electric zap", "short circuit", "arc welder", "electric zaps", "electrical discharge",
                 "electric burst"],
    "el_moon": ["wind chime", "chime", "glass tinks", "finger cymbal", "hand bell", "triangle", "bell tree",
                "glass ring", "crystal glass", "tuning fork", "wine glass", "bowl ring", "small bell", "glass ping"],
    "el_rings": ["jingle", "metal rings", "keys jingle", "dog tags", "metal hook", "coins", "chain mail", "bells",
                 "horse harness", "metal clink", "key dings", "metal rattle", "chain rattle"],
}
SOURCE = {
    "bl_riser": ["whoosh", "swoosh", "suck", "swish"],
    "el_frost": ["ice", "icy", "glass", "frost", "freez", "frozen", "icicle"],
    "el_sea": ["water", "splash", "wave", "surf", "drip", "rain", "spray", "ocean", "sea"],
    "el_lantern": ["fire", "flame", "torch", "ember", "ignit", "campfire", "fireplace", "lantern", "candle", "match",
                   "pyro"],
    "el_storm": ["electr", "spark", "arc", "zap", "static", "discharge", "short circuit"],
    "el_moon": ["chime", "glass tink", "finger cymbal", "hand bell", "triangle", "bell tree", "tuning fork",
                "harness bell", "ring off", "glass ping"],
    "el_rings": ["jingl", "dog tags", "chain mail", "harness bell", "clink", "coins", "key ding", "keys", "rattle"],
}
DENY = {
    "bl_riser": JUNK + ["fire", "water", "metal", "electric", "spirit", "vocal", "organic"],
    "el_frost": JUNK + ["pig", "rock", "rocks", "stone", "dirt", "wood", "metal", "fire", "pipe", "freezer", "maker",
                        "zamboni", "puck", "stick", "kayak", "canoe", "paddle", "board", "scissor", "scissors", "dry",
                        "bite", "gulp", "swallow", "pour", "water", "stirring", "lamp", "chandelier", "bowl", "tv",
                        "truck", "bell", "snow", "wine", "champagne", "ashtray", "brick", "tap", "taps", "safety",
                        "windshield", "bulb", "light"],
    "el_sea": JUNK + ["pig", "fire", "rock", "rocks", "fish", "bath", "bathtub", "bathing", "coffee", "tin", "bucket",
                      "leaf", "ceramic", "sink", "faucet", "shower", "hose", "pool", "boat", "paddle", "canoe",
                      "kayak", "logs", "boards", "wood", "knife", "gasoline", "oil", "mud", "swamp", "boil",
                      "boiling", "underwater", "raincoat", "roof", "sand", "debris", "tunnel", "cave", "building",
                      "umbrella", "tent", "metal", "body", "dive", "swim", "swimmer", "swimming", "bowl"],
    "el_lantern": JUNK + ["water", "rain", "steam", "lighter", "lighters", "gun", "cannon", "gas", "propane",
                          "flamethrower", "napalm", "truck", "alarm", "extinguisher", "wind", "dragon", "arrow",
                          "air", "steak", "door", "hose", "nail", "crossbow", "sheet", "lava", "toxic", "macho",
                          "shock", "grate", "iron", "candles", "blow", "fireball", "sizzle", "house", "forest", "building",
                          "matchbox", "matches", "box"],
    "el_storm": JUNK + ["synth", "soccer", "robot", "motor", "scrolling", "timer", "shaver", "amp", "sparkle",
                        "bar", "police", "neon", "transformer", "flesh", "slash", "stylus", "hose", "fire", "sci",
                        "fi", "chatter", "wheelchair", "light", "lights", "soldering", "metal", "metallic",
                        "footsteps", "water", "rain", "lion", "storm", "strike", "strikes"],
    "el_moon": JUNK + ["two", "three", "melodies", "sequences", "truck", "flashing", "key", "keys", "shop", "wood",
                       "bamboo", "water", "drip", "drips", "anvil", "blacksmith", "hammer", "tow", "chain", "pipe",
                       "pipes", "crowbar", "tire", "break", "breaks", "shatter", "smash", "ceramic", "school",
                       "bicycle", "bike", "dinner", "cow", "sleigh", "telephone", "boxing", "ship", "buoy", "fire",
                       "train", "crossing", "service", "hotel", "counter", "random"],
    "el_rings": JUNK + ["clown", "phone", "truck", "pipe", "anvil", "car", "ignition", "lock", "fence", "light",
                        "switch", "tow", "bike", "bicycle", "cash", "register", "slot", "purse", "pocket", "glass",
                        "glassy", "aircraft", "fuselage", "frame", "rotate", "reel", "skate", "wood", "drop",
                        "dropped", "jumping", "violently", "heavy", "hook"],
}
UNBAN = {"el_storm": ["electric", "zap"]}
NOT = {"bl_riser": ["water", "fire", "metal", "ice"],
       "el_frost": ["water", "fire", "earth"],
       "el_sea": ["fire", "earth", "ice", "metal"],
       "el_lantern": ["water", "earth", "ice", "metal"],
       "el_storm": ["water", "earth", "ice"],
       "el_moon": ["water", "fire", "earth", "punch"],
       "el_rings": ["water", "fire", "earth", "punch"]}
GENERIC = {"bl_riser": "a whoosh of air rising before a hit"}

SLOTS = {
    # the Legendary's short riser: a real whoosh pulled backwards or sucked in, ending on the release. Half a second
    # at most: a blade skill's charge is 0.23 to 0.3 s, and SoundController drops a layer that is more than 60%
    # over when its cast starts (the first, longer picks never played: found in the live check)
    "bl.riser": ("whoosh", "bl_riser", "a short whoosh of air rising and sucking in quickly before a hit",
                 {"noise": 0.3, "events": 2, "len": (0.2, 0.5)}),
    # frost
    "elem.frost.charge": ("cast", "el_frost", "ice creaking and cracking under strain",
                          {"share": True, "noise": 0.5, "events": 40}),
    "elem.frost.burst": ("impact", "el_frost", "ice cracking and shattering in a sharp glassy burst",
                         {"share": True, "noise": 0.25, "events": 6}),
    "elem.frost.tail": ("tail", "el_frost", "small shards of ice and glass tinkling as they fall",
                        {"share": True, "noise": 0.3, "events": 14}),
    # sea
    "elem.sea.charge": ("cast", "el_sea", "water swirling and gathering with drips and trickles",
                        {"share": True, "noise": 0.6, "events": 40, "need": ["water"]}),
    "elem.sea.burst": ("impact", "el_sea", "a hard splash of water thrown and slapping down",
                       {"share": True, "noise": 0.3, "events": 4}),
    "elem.sea.tail": ("after", "el_sea", "water raining down and dripping onto wet ground", {"share": True}),
    # lantern
    "elem.lantern.charge": ("cast", "el_lantern", "a flame flaring up with a soft warm whoosh",
                            {"share": True, "noise": 0.6, "events": 30}),
    "elem.lantern.burst": ("impact", "el_lantern", "a soft warm whoomph of a flame bursting alight",
                           {"share": True, "noise": 0.4, "events": 4}),
    "elem.lantern.tail": ("after", "el_lantern", "a small fire gently burning and crackling", {"share": True}),
    # storm
    "elem.storm.charge": ("cast", "el_storm", "static electricity fizzing and crackling as it builds",
                          {"share": True, "noise": 0.6, "events": 40}),
    "elem.storm.burst": ("impact", "el_storm", "a sharp crack of an electric arc snapping",
                         {"share": True, "noise": 0.3, "events": 5}),
    "elem.storm.tail": ("tail", "el_storm", "small electric sparks crackling and fading out",
                        {"share": True, "noise": 0.6, "events": 14}),
    # moon
    "elem.moon.charge": ("cast", "el_moon", "soft high glassy chimes shimmering", {"share": True, "noise": 0.5, "events": 40}),
    "elem.moon.burst": ("impact", "el_moon", "one clear bright high chime ringing out",
                        {"share": True, "noise": 0.3, "events": 4, "len": (0.08, 4.0)}),
    "elem.moon.tail": ("after", "el_moon", "soft wind chimes tinkling gently and fading", {"share": True}),
    # rings
    "elem.rings.charge": ("cast", "el_rings", "small metal rings chattering and jingling",
                          {"share": True, "noise": 0.6, "events": 40}),
    "elem.rings.burst": ("impact", "el_rings", "a bright jingle of small metal rings shaken once",
                         {"share": True, "noise": 0.4, "events": 6}),
    "elem.rings.tail": ("tail", "el_rings", "small metal rings and coins landing and tinkling on the ground",
                        {"share": True, "noise": 0.5, "events": 14}),
}
