# Skill copy: EXAMPLE: a block giant's spec (Big Stomp, an alpha elephant, 12 studs, studs=2, 1024 texture).
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: /usr/bin/python3 art/animals/big_stomp/make_spec.py, then art/animals/make.sh big_stomp
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Big Stomp (the Savanna's alpha, an Epic tagged ALPHA; BIBLE.md 4, 5.5 and 5.6: stands 12 studs).
A block giant (BIBLE.md 9: Unbox's block giant, the herd's build sized up, with smaller studs): a big slate-blue
elephant, all head and ears like the rest of the toy line, a paler belly, two huge round ears that flap, a trunk in
three jointed pieces (it swings: his kick is a trunk swing), two short cream tusks, stubby legs with cream toenails, a
little tail with a dark tuft, and cross brows. One prop: a red bandana tied round his head, its knot and ends behind.
Our own design. Why blocks and not Meshy: BIBLE.md 9, "Big Stomp" (his trunk must swing a long way, which a Meshy
skin's soft bones are held to a few degrees of; jointed bricks swing as far as they like and never stretch).
Its special move: the trumpet stomp (he rears up on his back legs, trumpets with his trunk high, and lands with a
stomp and a shake of his ears)."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from blockkit import Spec

s = Spec("big_stomp", "Big Stomp", "Epic", __doc__, {
    "slate": "#8296C2", "slate_dk": "#62749E", "belly": "#B7C5E0", "ear_in": "#F6A6BA", "tusk": "#FFF4D6",
    "nail": "#F3EBD9", "band": "#EE4A3C", "band_dk": "#B8322A", "brow": "#2C3247", "nostril": "#3E4A66",
    "eye": "#0E1222", "shine": "#FFFFFF", "pink": "#FF9DB8"},
    res=1024, studs=2, grad={"slate": ["#7589B7", "#96A9D0"]})
s.d["giant"] = True
s.d["stands"] = 12
s.d["brick"] = 12 / 35.0                                 # 35 bricks tall, 12 studs
s.part("Body", None, [0, 2, 11])
s.part("Head", "Body", [0, -9, 22])
s.parts2("EarL", "Head", [9, -11, 26])
s.part("Trunk1", "Head", [0, -20, 22])
s.part("Trunk2", "Trunk1", [0, -22, 16])
s.part("Trunk3", "Trunk2", [0, -22, 9])
s.parts2("LegFL", "Body", [6, -5, 11])
s.parts2("LegBL", "Body", [6, 9, 11])
s.part("Tail", "Body", [0, 14, 21])

s.box("Body", -10, -8, 8, 10, 14, 26, "slate", round=3)
s.paint("Body", -8, -8, 8, 8, 14, 10, "belly")                 # the paler belly
for part, y in (("LegFL", -8), ("LegBL", 6)):
    s.sym(part, 3, y, 0, 9, y + 6, 11, "slate", round=1)
    for x in (4, 6):
        s.psym(part, x, y, 0, x + 1, y + 1, 2, "nail")         # toenails on the front of each foot
s.box("Tail", -1, 14, 15, 1, 15, 22, "slate_dk")
s.box("Tail", -1, 14, 12, 1, 15, 15, "brow")                   # its tuft

s.box("Head", -9, -20, 15, 9, -7, 35, "slate", round=3)        # the big head
s.paint("Head", -10, -21, 31, 10, -6, 33, "band")              # the bandana round his head
s.box("Head", -2, -8, 28, 2, -5, 33, "band")                   # its knot behind
s.box("Head", -2, -6, 23, 0, -5, 28, "band_dk")                # and its two ends
s.box("Head", 0, -6, 24, 2, -5, 28, "band_dk")
s.eyes("Head", 3, 24, 3, 4, -20)
s.sym("Head", 2, -21, 28, 4, -20, 29, "brow")                  # cross brows: low inside, high outside
s.sym("Head", 4, -21, 29, 7, -20, 30, "brow")
s.cheeks("Head", 6, 22, -20, w=2, h=1)
s.sym("Head", 4, -22, 17, 6, -20, 20, "tusk")                  # short tusks beside the trunk, curving up
s.sym("Head", 4, -24, 19, 6, -22, 21, "tusk")
s.sym("EarL", 8, -12, 15, 17, -10, 34, "slate", round=2)      # the huge ears, out to the sides
s.psym("EarL", 10, -12, 18, 16, -11, 31, "ear_in")

s.box("Trunk1", -3, -23, 15, 3, -20, 24, "slate")              # the trunk, three pieces down and a curl
s.box("Trunk2", -2, -24, 9, 2, -21, 16, "slate")
s.box("Trunk3", -2, -24, 3, 2, -21, 9, "slate")
s.box("Trunk3", -2, -27, 3, 2, -24, 6, "slate")
for z in (18, 12, 6):
    s.paint(None, -3, -24, z, 3, -20, z + 1, "slate_dk")       # rings round it
s.decal("Trunk3", "y", -27, -1, [-1.2, 4.0, -0.2, 5.0], "nostril")
s.decal("Trunk3", "y", -27, -1, [0.2, 4.0, 1.2, 5.0], "nostril")
s.save()
