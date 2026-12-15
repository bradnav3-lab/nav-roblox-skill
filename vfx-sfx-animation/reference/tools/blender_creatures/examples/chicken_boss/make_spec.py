"""Chicken (the first boss, the Forest). The user, 2026-12-02: "the first white chicken boss with red eyes". Built the
block way, never Meshy (the user: "all of the bosses will be built with the blender small animal pipeline ... so that
the animations are all cleaner and the fighting is great"): the same small studded bricks as the Penguin and the
Duckling, at boss size, one rigid part on each joint.

A big round white hen with a puffed chest, stubby wings, a fan of tail feathers and orange legs. What makes it a boss:
square RED eyes with white shines under two dark angry brows that stand out from the face, a tall red comb and a
dangling red wattle, a thick orange beak whose lower half (the Jaw) opens to squawk and peck. The comb, wattle, wings
and tail are their own parts so they follow through on every move. Built 46 bricks tall (11.5 studs); the game sets
its height (about 16 studs, three players tall). One stud on every brick: at boss size each stud comes out about 0.35
of a stud, the size the rare animals' studs are."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from blockkit import Spec  # noqa: E402

s = Spec("chicken_boss", "Chicken", "Boss", __doc__, {
    "white": "#FAF8F2", "white_sh": "#E2DED4", "white_dk": "#CFCAC0", "comb": "#E7302D", "comb_dk": "#B81E21",
    "beak": "#FFB627", "beak_dk": "#E58A16", "leg": "#FF9F1C", "leg_dk": "#DE7A0E", "eye": "#D9141C",
    "brow": "#2A1E25", "shine": "#FFFFFF"},
    res=1024)

s.part("Body", None, [0, 1, 14])
s.part("Head", "Body", [0, -8, 27])
s.part("Comb", "Head", [0, -8, 41])
s.part("Jaw", "Head", [0, -15, 31])
s.part("Wattle", "Head", [0, -16, 30])
s.parts2("WingL", "Body", [11, -3, 24])
s.parts2("LegL", "Body", [4, 1, 10])
s.part("Tail", "Body", [0, 10, 21])

# legs and feet: thin orange legs, three toes forward and one back
s.sym("LegL", 3, 0, 1, 5, 2, 10, "leg")
s.sym("LegL", 1, -5, 0, 7, 1, 1, "leg")
s.psym("LegL", 1, -5, 0, 7, -4, 1, "leg_dk")
s.sym("LegL", 2, -4, 1, 6, 1, 2, "leg")
s.sym("LegL", 3, 2, 0, 5, 4, 1, "leg")
s.psym("LegL", 3, 0, 8, 5, 2, 10, "leg_dk")

# the body: a big round hen, the chest puffed forward, a shaded belly
s.box("Body", -11, -9, 9, 11, 11, 29, "white", round=3)
s.box("Body", -9, -12, 12, 9, -6, 26, "white", round=2)
s.paint("Body", -11, -12, 9, 11, 11, 12, "white_sh")
s.paint("Body", -8, -12, 12, 8, -9, 14, "white_sh")
s.box("Body", -6, -10, 26, 6, -3, 29, "white", round=1)       # where the neck sits

# the tail: a fan of white feathers standing up at the back, tipped grey
s.box("Tail", -7, 9, 19, 7, 14, 33, "white", round=2)
s.box("Tail", -4, 10, 29, 4, 15, 38, "white", round=1)
s.box("Tail", -9, 10, 23, -6, 13, 32, "white", round=1)
s.box("Tail", 6, 10, 23, 9, 13, 32, "white", round=1)
s.paint("Tail", -4, 10, 35, 4, 15, 38, "white_sh")
s.paint("Tail", -9, 10, 30, 9, 14, 33, "white_sh")

# the wings: stubby, with feather rows painted on and grey tips
s.sym("WingL", 10, -7, 13, 13, 9, 26, "white", round=1)
s.sym("WingL", 10, 5, 11, 13, 11, 18, "white_sh", round=1)
s.psym("WingL", 12, -7, 17, 13, 9, 18, "white_sh")
s.psym("WingL", 12, -7, 21, 13, 9, 22, "white_sh")
s.psym("WingL", 10, -7, 13, 13, 9, 15, "white_dk")

# the head: square at the front so the eyes are whole bricks, a neck under it
s.box("Head", -5, -11, 23, 5, -3, 29, "white", round=1)
s.box("Head", -7, -15, 27, 7, -2, 41, "white", round=2)
s.box("Head", -6, -15, 31, 6, -13, 39, "white")                # the flat face behind the eyes
s.eyes("Head", 2, 33, 3, 4, -15)                               # red square eyes with their shines
s.sym("Head", 1, -16, 37, 3, -15, 38, "brow")                  # angry brows: low by the beak, high at the sides
s.sym("Head", 3, -16, 38, 6, -15, 39, "brow")

# the beak (the Jaw opens), the wattle under it, the comb on top
s.box("Head", -3, -19, 32, 3, -15, 35, "beak", round=1)
s.paint("Head", -3, -19, 32, 3, -18, 35, "beak_dk")
s.box("Jaw", -2, -18, 30, 2, -15, 32, "beak_dk")
s.box("Wattle", -1, -17, 26, 1, -15, 30, "comb")
s.paint("Wattle", -1, -17, 26, 1, -15, 27, "comb_dk")
s.box("Comb", -2, -13, 40, 2, -9, 44, "comb", round=1)       # four bricks wide, so it reads from the front
s.box("Comb", -2, -9, 40, 2, -5, 46, "comb", round=1)
s.box("Comb", -2, -5, 40, 2, -2, 43, "comb", round=1)
s.paint("Comb", -2, -13, 40, 2, -2, 41, "comb_dk")
s.save()
