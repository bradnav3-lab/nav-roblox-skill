# Skill copy: How a spec's boxes become bricks (round, ball, paint, erase), shared by the spec kit and the builder.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: imported by blockkit.py and build_block_pet.py
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""(Copied from Unbox An Animal, 2026-12-11.) How a spec's boxes become bricks. One place, used by both the builder (art/animals/build_block_pet.py, inside Blender)
and the spec kit (art/animals/blockkit.py, plain python3), so a preview and a build can never disagree.

A box is {"part", "box": [x0, y0, z0, x1, y1, z1] (bricks, half open), "color"} plus, optionally:
  round: true / 1   knock the bricks off the box's edges and corners (the Penguin's rounding)
  round: 2, 3 ...   a deeper stepped chamfer, for the bigger animals
  ball: true        keep only the bricks inside the ellipsoid that fills the box
  paint: true       only recolor bricks that are already there (and hand them to this box's part)
  paint with no "part"   recolor and leave each brick with the part it already had (stripes across body and legs)
  erase: true       remove bricks (a mouth, the gap between two legs)
Boxes are laid in order; a later one replaces what it overlaps."""


def fill(bricks):
    vox = {}                                    # (x, y, z) -> (part, color)
    for b in bricks:
        x0, y0, z0, x1, y1, z1 = b["box"]
        size = (x1 - x0, y1 - y0, z1 - z0)
        r = int(b.get("round", 0))
        ball = b.get("ball")
        for x in range(x0, x1):
            for y in range(y0, y1):
                for z in range(z0, z1):
                    if r:
                        d = sorted(min(v - lo, hi - 1 - v) for v, lo, hi, s in
                                   ((x, x0, x1, size[0]), (y, y0, y1, size[1]), (z, z0, z1, size[2])) if s >= 3)
                        if len(d) >= 2 and d[0] + d[1] < r:
                            continue
                    if ball:
                        e = sum(((v + 0.5 - (lo + hi) / 2.0) / (s / 2.0)) ** 2 for v, lo, hi, s in
                                ((x, x0, x1, size[0]), (y, y0, y1, size[1]), (z, z0, z1, size[2])))
                        if e > 1.0:
                            continue
                    k = (x, y, z)
                    if b.get("erase"):
                        vox.pop(k, None)
                        continue
                    if b.get("paint"):
                        if k not in vox:
                            continue
                        vox[k] = (b.get("part") or vox[k][0], b["color"])
                        continue
                    vox[k] = (b["part"], b["color"])
    return vox
