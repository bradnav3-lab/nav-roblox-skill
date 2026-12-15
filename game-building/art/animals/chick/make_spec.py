# Skill copy: EXAMPLE: a Common block herd animal's spec (the Farm's Chick, 2.5 studs). Copy it to start a new animal.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: /usr/bin/python3 art/animals/chick/make_spec.py, then art/animals/make.sh chick
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Chick (Common, the Sunny Farm; BIBLE.md 4 and 5.5: stands 2.5 studs, 10 bricks).
A round yellow chick, almost all head, with a cream front, stub wings, an orange beak and orange feet. One prop: the
top of its own eggshell, still on its head like a cap, with a zigzag edge. Our own design (BIBLE.md 2 and 9).
Its special move: the flutter-hop (it flaps so hard it hangs in the air a moment)."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from blockkit import Spec

s = Spec("chick", "Chick", "Common", __doc__, {
    "yellow": "#FFD43A", "yellow_dk": "#F7B514", "cream": "#FFF0B0", "orange": "#FF8C1A",
    "shell": "#FFFBF0", "shell_dk": "#E8DFCB", "eye": "#0E1222", "shine": "#FFFFFF", "pink": "#FF9DB8"},
    grad={"yellow": ["#FFCC2E", "#FFE061"]})
s.part("Body", None, [0, 0, 1])
s.part("Head", "Body", [0, 0, 4])
s.part("Shell", "Head", [0, 0, 8])
s.parts2("WingL", "Body", [3, 0, 4])
s.parts2("FootL", "Body", [2, -1, 1])
s.part("Tail", "Body", [0, 3, 3])

s.box("Body", -3, -3, 1, 3, 3, 4, "yellow", round=1)
s.paint("Body", -2, -3, 1, 2, -2, 4, "cream")              # the cream front
s.sym("WingL", 3, -1, 1, 4, 2, 4, "yellow_dk")             # stub wings on its sides
s.box("Tail", -1, 3, 2, 1, 4, 4, "yellow_dk")              # a tuft of a tail
s.sym("FootL", 1, -4, 0, 3, 0, 1, "orange")                # feet, toes forward

s.box("Head", -4, -4, 4, 4, 3, 9, "yellow", round=1)
s.box("Head", -1, -5, 5, 1, -4, 6, "orange")               # the beak
s.eyes("Head", 1, 6, 2, 2, -4)
s.cheeks("Head", 2, 5, -4)
s.box("Shell", -3, -3, 8, 3, 3, 9, "shell")                # the eggshell cap, sat on the top of its head
for x, y in ((-3, -3), (0, -3), (2, -2), (2, 1), (-1, 2), (-3, 0)):
    s.box("Shell", x, y, 9, x + 1, y + 1, 10, "shell")     # its zigzag edge
s.paint("Shell", -3, -3, 8, 3, 3, 9, "shell_dk")
s.paint("Shell", -2, -2, 8, 2, 2, 9, "shell")
s.save()
