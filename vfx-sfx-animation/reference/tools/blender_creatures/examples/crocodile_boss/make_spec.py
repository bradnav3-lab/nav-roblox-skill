"""Crocodile (the fifth boss, the Swamp). Built the block way like every boss (the user, 2026-12-02: never Meshy, "so
that the animations are all cleaner and the fighting is great").

A big cartoon crocodile, mossy green with a pale yellow belly: a huge head and a long snout full of white teeth, the
lower jaw its own part so it can gape and snap, eyes up on two mounds (dark square eyes with shines under angry brows),
nostrils on the snout tip, a row of dark ridges down its back and tail, four splayed stubby legs with pale claws, and
a lily pad with a pink flower growing on its back (Lily: it bobs). The tail is in two pieces so it whips. Built 22
bricks tall and 74 long; the game makes it about 12 studs tall."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from blockkit import Spec  # noqa: E402

s = Spec("crocodile_boss", "Crocodile", "Boss", __doc__, {
    "moss": "#5E8C3A", "moss_dk": "#3F6627", "moss_lt": "#7FAE4E", "belly": "#E3D99A", "belly_dk": "#C7BB78",
    "tooth": "#FFFDF2", "ridge": "#2F4D1E", "eye": "#141A10", "brow": "#1E2A14", "shine": "#FFFFFF",
    "nose": "#22301A", "lily": "#4FBF4A", "lily_dk": "#34913A", "flower": "#FF8FCB", "flower_dk": "#FF5FAE",
    "gold": "#FFD60A", "claw": "#F4ECD0", "pink": "#FF9DB8", "mouth": "#B2333F"},
    res=1024)

s.part("Body", None, [0, 0, 12])
s.part("Head", "Body", [0, -9, 11])
s.part("Jaw", "Head", [0, -10, 7])
s.part("Lily", "Body", [0, 2, 21])
s.parts2("LegFL", "Body", [10, -6, 7])
s.parts2("LegBL", "Body", [10, 8, 7])
s.part("Tail", "Body", [0, 12, 11])
s.part("Tail2", "Tail", [0, 26, 10])

# the body: long and low, a pale belly, dark ridges down the back
s.box("Body", -10, -10, 5, 10, 12, 19, "moss", round=3)
s.paint("Body", -10, -10, 5, 10, 12, 8, "belly")
s.paint("Body", -10, -10, 8, 10, 12, 9, "belly_dk")
for y0 in (-8, -4, 0, 4, 8):
    s.box("Body", -5, y0, 19, -3, y0 + 2, 21, "ridge")
    s.box("Body", 3, y0, 19, 5, y0 + 2, 21, "ridge")
s.paint("Body", -9, -6, 16, -6, -2, 19, "moss_lt")
s.paint("Body", 6, 4, 16, 9, 8, 19, "moss_lt")

# the head: big and wide, the long snout with its teeth, eyes up on mounds, nostrils at the tip
s.box("Head", -8, -24, 5, 8, -8, 17, "moss", round=2)
s.box("Head", -6, -36, 7, 6, -24, 13, "moss", round=1)
s.box("Head", -6, -36, 7, 6, -24, 8, "belly")
for y0 in range(-35, -24, 3):
    s.box("Head", 5, y0, 6, 6, y0 + 1, 7, "tooth")
    s.box("Head", -6, y0, 6, -5, y0 + 1, 7, "tooth")
s.box("Head", -3, -36, 6, 3, -35, 7, "tooth")
s.box("Head", 2, -35, 13, 4, -33, 14, "nose")
s.box("Head", -4, -35, 13, -2, -33, 14, "nose")
s.box("Head", 2, -22, 17, 7, -17, 22, "moss", round=1)          # the eye mounds
s.box("Head", -7, -22, 17, -2, -17, 22, "moss", round=1)
s.eye("Head", 3, 17, 3, 4, -22)
s.eye("Head", -6, 17, 3, 4, -22)
s.box("Head", 2, -23, 21, 4, -22, 22, "brow")                     # angry brows: low inside, high outside
s.box("Head", 4, -23, 22, 7, -22, 23, "brow")
s.box("Head", -4, -23, 21, -2, -22, 22, "brow")
s.box("Head", -7, -23, 22, -4, -22, 23, "brow")
s.paint("Head", -8, -24, 9, 8, -8, 10, "mouth")                   # the mouth's line along the sides

# the lower jaw: the length of the head and snout, pale, its own teeth pointing up
s.box("Jaw", -6, -35, 3, 6, -10, 7, "belly", round=1)
s.box("Jaw", -6, -35, 6, 6, -11, 7, "mouth")
for y0 in range(-34, -24, 3):
    s.box("Jaw", 5, y0, 7, 6, y0 + 1, 8, "tooth")
    s.box("Jaw", -6, y0, 7, -5, y0 + 1, 8, "tooth")

# the lily pad on its back, a pink flower in the middle
s.box("Lily", -6, -3, 21, 6, 8, 22, "lily")
s.box("Lily", -1, -3, 21, 1, 1, 22, "lily_dk")
s.box("Lily", -2, 1, 22, 2, 5, 24, "flower")
s.box("Lily", -1, 2, 24, 1, 4, 25, "flower_dk")
s.box("Lily", -1, 2, 22, 1, 4, 23, "gold")

# four splayed stubby legs with pale claws
s.sym("LegFL", 8, -9, 0, 14, -3, 8, "moss_dk")
s.sym("LegFL", 9, -11, 0, 14, -9, 2, "claw")
s.sym("LegBL", 8, 5, 0, 14, 11, 8, "moss_dk")
s.sym("LegBL", 9, 3, 0, 14, 5, 2, "claw")

# the tail, ridged, in two pieces
s.box("Tail", -7, 12, 6, 7, 26, 15, "moss", round=2)
s.paint("Tail", -7, 12, 6, 7, 26, 8, "belly")
for y0 in (14, 18, 22):
    s.box("Tail", -1, y0, 15, 1, y0 + 2, 17, "ridge")
s.box("Tail2", -4, 26, 7, 4, 38, 12, "moss", round=1)
s.box("Tail2", -1, 28, 12, 1, 30, 14, "ridge")
s.box("Tail2", -1, 32, 12, 1, 34, 13, "ridge")
s.box("Tail2", -2, 38, 8, 2, 41, 11, "moss_dk")
s.save()
