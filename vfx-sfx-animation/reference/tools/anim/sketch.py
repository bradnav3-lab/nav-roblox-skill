"""An offline look at a clip without Studio (when Studio is busy): every frame's solved R15 parts drawn as solid
boxes from fixed cameras, painter-sorted, colour-coded like the Studio review dummy (right limbs orange, left blue).
Rougher than art/anim/review.py (no lighting, the blocky default rig only) but enough for silhouettes, twist, reach
and timing. Run art/anim/review.py in Studio before upload.

  python3 art/anim/sketch.py <Clip> [--views front,three,side] [--frames 0,3,5]   -> out/review/<Clip>_sketch.png
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build  # noqa: E402
import rig  # noqa: E402
from lib import CLIPS  # noqa: E402
import clips  # noqa: E402,F401  (registers every clip)

COLORS = {
    "Head": (235, 220, 200), "UpperTorso": (150, 152, 162), "LowerTorso": (110, 112, 122),
    "RightUpperArm": (240, 150, 60), "RightLowerArm": (240, 150, 60), "RightHand": (190, 95, 30),
    "RightUpperLeg": (240, 150, 60), "RightLowerLeg": (240, 150, 60), "RightFoot": (190, 95, 30),
    "LeftUpperArm": (80, 140, 230), "LeftLowerArm": (80, 140, 230), "LeftHand": (40, 85, 170),
    "LeftUpperLeg": (80, 140, 230), "LeftLowerLeg": (80, 140, 230), "LeftFoot": (40, 85, 170),
}
# camera yaw (degrees about +Y, from the character's front) and a slight look down
VIEWS = {"front": 0, "three": 45, "side": 90, "back": 180, "game": 165}   # game: from behind and a little to the right, as the play camera sits
S, W = 52, 300      # pixels per stud, tile size


def hull(pts):
    pts = sorted(set(map(tuple, pts)))
    if len(pts) < 3:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up) >= 2 and cross(up[-2], up[-1], p) <= 0:
            up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]


def draw(parts, yaw, label):
    im = Image.new("RGB", (W, W), (196, 208, 220))
    d = ImageDraw.Draw(im)
    a = math.radians(yaw)
    # camera on the character's front (-Z) turned by yaw toward its right (+X); screen x = camera right
    fwd = np.array([math.sin(a), 0, -math.cos(a)])          # from the character toward the camera
    right = np.array([-math.cos(a), 0, -math.sin(a)])
    up = np.array([0, 1, 0])
    tilt = math.radians(12)
    upv = up * math.cos(tilt) - fwd * math.sin(tilt)
    floor = rig.GROUND
    gy = W * 0.84
    d.line((0, gy, W, gy), fill=(150, 160, 172), width=2)
    items = []
    for name, m in parts.items():
        if name == "HumanoidRootPart":
            continue
        s = np.asarray(rig.SIZES[name]) / 2
        corners = [(m @ np.array([sx * s[0], sy * s[1], sz * s[2], 1]))[:3]
                   for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
        pts2 = [(W / 2 + S * c.dot(right), gy - S * (c.dot(upv) - floor * math.cos(tilt))) for c in corners]
        depth = float(m[:3, 3].dot(fwd))
        items.append((depth, name, pts2))
    for depth, name, pts2 in sorted(items):
        poly = hull([(round(x, 1), round(y, 1)) for x, y in pts2])
        d.polygon(poly, fill=COLORS[name], outline=(40, 40, 46))
    d.rectangle((0, 0, 8 * len(label) + 8, 16), fill=(20, 20, 24))
    d.text((4, 2), label, fill=(255, 255, 255))
    return im


def main():
    a = sys.argv[1:]
    name = a[0]
    views = a[a.index("--views") + 1].split(",") if "--views" in a else ["front", "three", "side"]
    c = CLIPS[name]
    frames = build.frames_of(c)
    pick = [int(f) for f in a[a.index("--frames") + 1].split(",")] if "--frames" in a else list(range(len(frames)))
    marks = {round(t * 30): m for m, t in c["markers"].items() if m not in ("Windup", "End")}
    rows = []
    for v in views:
        row = []
        for i in pick:
            parts = frames[i][3]
            row.append(draw(parts, VIEWS[v], f"{i} {v}" + (f" {marks[i]}" if i in marks else "")))
        rows.append(row)
    cols = len(pick)
    out = Image.new("RGB", (cols * (W + 2), len(rows) * (W + 2)), (10, 10, 12))
    for r, row in enumerate(rows):
        for k, im in enumerate(row):
            out.paste(im, (k * (W + 2), r * (W + 2)))
    path = os.path.join(HERE, "out", "review", f"{name}_sketch.png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    out.save(path)
    print(path)


if __name__ == "__main__":
    main()
