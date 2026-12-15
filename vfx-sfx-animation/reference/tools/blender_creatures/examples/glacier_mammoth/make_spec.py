"""Glacier Mammoth (Legendary, a block giant). docs/BIOMES.md, Frosty Fjord: "both tusks, ice blue".
A block giant: the same few bricks as a small animal, sized up in Roblox with smaller studs (studs=2). A shaggy mammoth
the blue of old ice: a great domed head with a tuft of white on top, a trunk in two pieces, small ears, a coat that
hangs to its knees in points. The real feature: two huge tusks that sweep down, out and up, and glow ice blue."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from blockkit import Spec

s = Spec("glacier_mammoth", "Glacier Mammoth", "Legendary", __doc__, {
    "fur": "#5E97CF", "fur_dk": "#3F70A6", "fur_lt": "#9CC6EA", "snow": "#FFFFFF", "skin": "#B9D4EA", "toe": "#E9F4FC", "inner": "#E6A9C4",
    "tusk": "#4FE3FF", "tusk_lt": "#C9FAFF", "eye": "#0E1222", "shine": "#FFFFFF", "pink": "#FF9DB8"},
    res=1024, studs=2, glow={"tusk": 0.8, "tusk_lt": 1.0})
s.part("Body", None, [0, 6, 12])
s.part("Head", "Body", [0, -6, 18])
s.part("Trunk", "Head", [0, -16, 18])
s.part("TrunkTip", "Trunk", [0, -19, 9])
s.parts2("EarL", "Head", [8, -10, 24])
s.parts2("LegFL", "Body", [5, -3, 8])
s.parts2("LegBL", "Body", [5, 13, 8])
s.part("Tail", "Body", [0, 18, 17])

s.box("Body", -10, -6, 7, 10, 18, 25, "fur", round=3)
s.box("Body", -8, -4, 24, 8, 6, 28, "fur", round=2)           # the shoulder hump
s.paint("Body", -8, -4, 26, 8, 6, 28, "fur_lt")
s.box("Body", -10, -6, 5, 10, 17, 10, "fur_dk", round=1)      # the hanging coat, in points
for y in (-5, 0, 5, 10):
    s.sym("Body", 8, y, 4, 10, y + 3, 6, "fur_dk")
s.paint("Body", -10, -6, 10, 10, 18, 12, "fur_lt")
for part, y in (("LegFL", -5), ("LegBL", 10)):
    s.sym(part, 2, y, 0, 9, y + 6, 9, "fur", round=1)
    s.sym(part, 3, y - 1, 0, 8, y, 2, "toe")
    s.psym(part, 2, y, 0, 9, y + 6, 2, "fur_dk")
s.box("Tail", -1, 18, 9, 1, 20, 18, "fur_dk")
s.box("Tail", -2, 18, 6, 2, 21, 10, "snow", round=1)
s.box("Head", -9, -17, 15, 9, -5, 32, "fur", round=3)         # the great dome
s.box("Head", -5, -15, 31, 5, -7, 34, "snow", round=1)
s.box("Head", -3, -17, 29, 3, -14, 34, "snow", round=1)
s.psym("Head", 6, -17, 15, 9, -16, 19, "fur_lt")
s.psym("Head", 2, -17, 20, 7, -16, 27, "fur_lt")                # paler round the eyes, so they read
s.eyes("Head", 3, 21, 3, 5, -17)
s.cheeks("Head", 6, 19, -17, w=2, h=1)
s.sym("EarL", 8, -12, 17, 13, -9, 26, "fur_dk", round=1)
s.psym("EarL", 9, -12, 18, 12, -11, 25, "inner")
s.box("Trunk", -3, -20, 9, 3, -15, 21, "fur", round=1)
for z in (11, 15, 19):
    s.paint("Trunk", -3, -20, z, 3, -19, z + 1, "fur_dk")
s.box("TrunkTip", -2, -21, 2, 2, -16, 10, "fur", round=1)
s.box("TrunkTip", -2, -24, 1, 2, -19, 5, "fur_lt", round=1)
s.paint("TrunkTip", -2, -24, 4, 2, -20, 5, "fur_dk")
s.sym("Head", 5, -20, 12, 9, -15, 18, "tusk", round=1)        # the tusks: down, out, forward and up
s.sym("Head", 7, -24, 9, 11, -18, 14, "tusk", round=1)
s.sym("Head", 8, -29, 9, 12, -23, 13, "tusk", round=1)
s.sym("Head", 8, -31, 12, 11, -27, 18, "tusk", round=1)
s.sym("Head", 8, -30, 17, 10, -27, 22, "tusk_lt", round=1)
s.save()
