"""A quick look at the splash sim's frames (art/vfx/out/splash/*.obj) without Blender or Studio: each frame drawn as
a shaded triangle mesh from the side and from above the game camera, tiled into out/splash/_sheet.png.

  python3 art/vfx/splash_sheet.py [--frames 4,6,8]
"""
import glob
import os
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402
from mpl_toolkits.mplot3d.art3d import Poly3DCollection  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
SPLASH = os.path.join(HERE, "out", "splash")


def load(path):
    vs, fs = [], []
    for line in open(path):
        if line.startswith("v "):
            vs.append([float(x) for x in line.split()[1:4]])
        elif line.startswith("f "):
            fs.append([int(t.split("/")[0]) - 1 for t in line.split()[1:]])
    return np.array(vs), fs


def main():
    files = sorted(glob.glob(os.path.join(SPLASH, "frame_*.obj")))
    if "--frames" in sys.argv:
        want = {int(x) for x in sys.argv[sys.argv.index("--frames") + 1].split(",")}
        files = [f for f in files if int(os.path.basename(f)[6:8]) in want]
    views = [("side", 5, -90), ("game", 28, -90)]
    fig = plt.figure(figsize=(3.2 * len(files), 6.4))
    for i, path in enumerate(files):
        v, f = load(path)
        tris = [v[t] for t in f if len(t) >= 3]
        for r, (name, elev, azim) in enumerate(views):
            ax = fig.add_subplot(2, len(files), r * len(files) + i + 1, projection="3d")
            pc = Poly3DCollection(tris, facecolor=(0.25, 0.65, 0.95), edgecolor="none", shade=True,
                                  lightsource=matplotlib.colors.LightSource(azdeg=225, altdeg=45))
            ax.add_collection3d(pc)
            ax.set_xlim(-1.5, 1.5)
            ax.set_ylim(-1.5, 1.5)
            ax.set_zlim(v[:, 2].min() if len(v) else 0, (v[:, 2].min() if len(v) else 0) + 1.6)
            ax.set_box_aspect((3, 3, 1.6))
            ax.view_init(elev=elev, azim=azim)
            ax.set_axis_off()
            ax.set_title(f"{os.path.basename(path)[6:8]} {name}", fontsize=8)
    plt.tight_layout()
    out = os.path.join(SPLASH, "_sheet.png")
    plt.savefig(out, dpi=70)
    print(out)


main()
