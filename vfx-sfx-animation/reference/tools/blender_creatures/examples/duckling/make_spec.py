"""Duckling (Common). docs/BIOMES.md, Sunny Shore: "a beach pail for a hat".
A round yellow duckling with a cream belly, stubby wings, a flat orange bill and big feet. One prop: a red beach
pail worn upside down on its head, on its own part, so it can drop over its eyes."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from blockkit import Spec

s = Spec("duckling", "Duckling", "Common", __doc__, {
    "yellow": "#FFD93B", "yellow_dk": "#F0B90F", "cream": "#FFF3C4", "orange": "#FF8A2A", "orange_dk": "#E8652A",
    "pail": "#FF5A4A", "pail_dk": "#D93A2E", "rim": "#B52A20", "white": "#F7F6F0", "star": "#FFE27A",
    "eye": "#0E1222", "shine": "#FFFFFF", "pink": "#FF9DB8"})
s.part("Body", None, [0, 0, 1])
s.part("Head", "Body", [0, 0, 6])
s.part("Pail", "Head", [0, 0, 13])
s.parts2("WingL", "Body", [3, 0, 5])
s.parts2("FootL", "Body", [2, -1, 1])
s.part("Tail", "Body", [0, 3, 4])

s.box("Body", -3, -3, 1, 3, 3, 6, "yellow", round=1)
s.paint("Body", -2, -3, 2, 2, -2, 6, "cream")
s.box("Tail", -1, 3, 3, 1, 5, 5, "yellow_dk")
s.sym("WingL", 3, -1, 2, 4, 3, 5, "yellow_dk", round=1)
s.sym("FootL", 1, -4, 0, 4, 0, 1, "orange")
s.box("Head", -4, -4, 6, 4, 3, 13, "yellow", round=1)
s.box("Head", -2, -6, 7, 2, -4, 9, "orange")
s.paint("Head", -2, -6, 7, 2, -4, 8, "orange_dk")
s.eyes("Head", 1, 9, 2, 3, -4)
s.cheeks("Head", 3, 8, -4)
s.box("Pail", -4, -4, 13, 4, 3, 14, "rim")                    # upside down: the open end sits on its head
s.box("Pail", -3, -4, 14, 3, 3, 18, "pail", round=1)
s.paint("Pail", -3, -4, 17, 3, 3, 18, "pail_dk")
s.sym("Pail", 4, -1, 12, 5, 0, 15, "white")                   # the handle, hanging down each side
s.decal("Pail", "y", -4, -1, [-1.5, 15.3, 1.5, 16.0], "star")
s.decal("Pail", "y", -4, -1, [-0.5, 14.5, 0.5, 17.0], "star")
s.decal("Pail", "y", -4, -1, [-1.0, 14.6, 1.0, 15.2], "star")
s.save()
