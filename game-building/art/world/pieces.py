# pieces.py: every world piece as a function that returns a studkit Piece (the plot, wheels, fences, balls, lobby,
# shops, each zone's field dressing, pipes, the guide's chevrons) and, at its end, imports walls.py for the huge walls.
# From Roll Up Animals' art/world/pieces.py (copied; prefixes renamed GAME_). Not run by itself: build.py, sheet.py,
# shot_scene.py and cannon_shot.py import it inside headless Blender. Needs art/kit/studkit.py, art/world/curves.py,
# config/economy.json `field` and config/world.json `zones` (read by curves.py). Replace the zone sections with your
# own game's pieces; keep the helpers (piece, meta, canopy, the tags) and the plot's frame rules.
# Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
# history, kept because they say why, not this game's numbering.
"""Roll Up Animals' world pieces (build step 6, 2026-12-11): every function returns a studkit Piece standing on y = 0,
its front toward -z, in studs. Mesh groups carry their material tag (_S1 _S2 _S4 studs, _M4 metal studs, _N neon, _P
plain). A group named Accent_* is drawn white and takes its colour from the part (the server or the screen tints it).
A group named Spin* belongs to a wheel's drum, which the screens turn. Built by art/world/build.py.

Where the numbers come from: a plot's frame is Shared/PlotRules' (x to the plot's left, z back from its front edge,
y up from its lawn); the field's and the pipes' are world studs from config/economy.json `field` and PlotRules' curves
(art/world/curves.py). Anything here that must match PlotRules says so, and the server checks it when it builds."""
import math, os, random, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(os.path.dirname(HERE), "kit")); sys.path.insert(0, HERE)
import studkit as K
from studkit import Piece, rgb, mix, jitter, TAU
from mathutils import Vector
import curves as C

PIECES = {}
def piece(f): PIECES[f.__name__] = f; return f
R = lambda s: random.Random(s)
WHITE = (1.0, 1.0, 1.0)
def meta(p, **kw): p.meta = kw; return p
def dark(c, k): return tuple(v*k for v in c)

# ---- the farm's colours -----------------------------------------------------------------------------------------------
GRASS_T, GRASS_M, GRASS_B = rgb("#9BE35A"), rgb("#62C43D"), rgb("#2F8A35")
WOOD, WOOD_D, WOOD_L = rgb("#C98A4B"), rgb("#8A5A2E"), rgb("#E2AE6E")
HAY, HAY_D, HAY_L = rgb("#F2C94C"), rgb("#C99A2E"), rgb("#FFE38A")
BARN, BARN_D = rgb("#E04A3A"), rgb("#A8302A")
ROCK = [rgb("#C9A27E"), rgb("#B38B68"), rgb("#D8B590"), rgb("#A77D5D")]
LEAF = [rgb("#4CC24A"), rgb("#3BA845"), rgb("#62D45A")]
ORANGE, YELLOW, RED, BLUE, PINK, GREEN = rgb("#FF8A1F"), rgb("#FFD23F"), rgb("#FF4A3D"), rgb("#3D8BFF"), rgb("#FF5FA8"), rgb("#3DDC5A")

def canopy(y0, y1, seed, cols=LEAF):
    from mathutils import noise
    def f(x, y, z, n):
        t = max(0, min(1, (y-y0)/max(y1-y0, 1e-6))); c = mix(dark(cols[1], 0.62), cols[2], t)
        if n[1] > 0: c = mix(c, rgb("#9BE35A"), 0.35)
        k = 1+0.10*noise.noise(Vector((x*0.3+seed, y*0.3, z*0.3))); return tuple(max(0, min(1, v*k)) for v in c)
    return f

# =========================================================================================================================
# the plot (PlotRules' frame)
# =========================================================================================================================
@piece
def ring():
    """a walk-in ring on the floor (r 6, PlotRules.RING_R), white: the part's colour tints it. Six arrows point in."""
    p = Piece("ring"); n = 40
    p.lathe("Accent_S4", [(6.0, 0.0), (6.0, 0.32), (5.75, 0.42), (4.95, 0.42), (4.8, 0.32), (4.8, 0.0)], n, WHITE, cap0=False, cap1=False,
            colf=lambda k, i: [(.72, .72, .72), WHITE, WHITE, WHITE, (.86, .86, .86), (.72, .72, .72)][i])
    for k in range(6):
        a = TAU*k/6; ca, sa = math.cos(a), math.sin(a)
        def P(r, s): return (ca*r-sa*s, 0.36, -(sa*r+ca*s))
        p.push((0, 0, 0)); tip, back, w = 2.6, 4.2, 0.85
        p.add("Accent_S4", [P(back, -w), P(back, w), P(tip, 0)][::-1], [(.9, .9, .9)]*3); p.pop()
    return meta(p, kind="ring")

@piece
def pad():
    """the POP pad: a round drum 30 across (PlotRules.PAD), a target on top"""
    p = Piece("pad"); n = 36
    rings = [(15.0, ORANGE), (11.0, YELLOW), (7.2, WHITE), (3.6, RED)]
    prof = [(15.0, 0.0), (15.0, 0.9), (14.5, 1.2)]
    cols = [dark(ORANGE, 0.62), ORANGE, ORANGE]
    for r, c in rings[1:]:
        prof.append((r+0.15, 1.2)); cols.append(rings[[x[0] for x in rings].index(r)-1][1]); prof.append((r, 1.25)); cols.append(c)
    prof.append((0, 1.25)); cols.append(RED)
    p.lathe("Pad_S2", prof, n, ORANGE, cap0=False, cap1=False, colf=lambda k, i: cols[i])
    K.shade(p, 3.0, 0.25, 0.1)
    return meta(p, kind="plot")

@piece
def cannon():
    """the cannon over its ring: a red barrel on a wooden carriage, aimed up the lane (-z), 35 degrees up"""
    p = Piece("cannon"); r = R(7)
    p.box("Wood_S4", (0, 1.25, 0.4), (4.2, 1.5, 6.2), WOOD, 0.2, top=WOOD_L, bot=WOOD_D)
    p.box("Wood_S4", (0, 2.4, 1.6), (3.4, 1.4, 2.6), WOOD, 0.2, top=WOOD_L, bot=WOOD_D)
    for sx in (-1, 1):
        for z in (-1.8, 2.4):
            p.disc("Wheel_S4", (sx*2.55, 1.35, z), "x", 1.35, 0.7, 12, rgb("#3A3F55"), 0.15)
            p.disc("Hub_M4", (sx*2.95, 1.35, z), "x", 0.55, 0.3, 8, YELLOW, 0.05)
    # the barrel, built along +y and turned onto the aim
    p.push((0, 3.4, 0.6), (-math.radians(55), 0, 0))
    prof = [(0.0, -3.4), (1.0, -3.3), (1.75, -2.6), (2.05, -1.8), (1.9, 1.5), (1.75, 4.6), (2.25, 4.7), (2.3, 5.6), (1.55, 5.6), (1.4, 4.9)]
    cols = [RED, RED, RED, RED, RED, RED, YELLOW, YELLOW, rgb("#2B2233"), rgb("#2B2233")]
    p.lathe("Barrel_S4", prof, 16, RED, cap0=False, cap1=True, colf=lambda k, i: cols[i])
    for y in (-1.2, 1.8):
        p.lathe("Band_M4", [(2.0, y-0.35), (2.12, y-0.25), (2.12, y+0.25), (2.0, y+0.35)], 16, YELLOW, cap0=False, cap1=False)
    p.pop()
    K.shade(p, 2.0, 0.3, 0.08)
    return meta(p, kind="plot")

# (build step 22c) the cannon the player climbs into: a barrel an avatar fits in, on a wooden carriage, aimed up the
# lane (-z) at CAN_ELEV, its middle (the belly) a piece of its own that the screens swell before the boom. Barrel space:
# y along the bore from the trunnions (CAN_PIVOT), +z its top. The kit holds the points the game needs (big_cannon's
# meta: the muzzle, the seat where the rider waits unseen, the belly's middle, the fuse, the top) so they live here only.
CAN_ELEV = 60.0                   # degrees over the ground
CAN_PIVOT = (0.0, 3.5, 2.4)       # the trunnions (barrel y 0)
CAN_BORE = 2.45                   # the bore's radius: a player fits
CAN_R = 3.3                       # the barrel's outside
CAN_BAND = 3.9                    # the two bands that hold the belly
CAN_BELLY = (1.1, 6.9)            # barrel y of the belly's ends (its own piece; the bands cover its ends)
CAN_MUZZLE = 9.9                  # barrel y of the muzzle's lip
CAN_FLOOR = 6.7                   # barrel y of the bore's dark floor (the rider below it is out of sight)
CAN_SEAT = 3.3                    # barrel y of the rider's root while it waits: head and feet inside
CAN_SWELL = 1.4                   # the most the belly swells across (its ends stay under the bands)
def can_tilt(): return -math.radians(90-CAN_ELEV)
def can_axis(): a = can_tilt(); return (0.0, math.cos(a), math.sin(a))
def can_topdir(): a = can_tilt(); return (0.0, -math.sin(a), math.cos(a))
def can_at(y, up=0.0):
    d, u = can_axis(), can_topdir()
    return tuple(round(CAN_PIVOT[i]+d[i]*y+u[i]*up, 4) for i in range(3))

@piece
def big_cannon():
    """the cannon the player climbs into (all but its belly): a wide red barrel on a wooden carriage with four wheels,
    yellow bands either side of the belly, a flared yellow muzzle, a dark bore floor and a fuse on top of the breech"""
    p = Piece("big_cannon")
    INK = rgb("#2B2233")
    # the carriage: a low bed, two cheeks holding the trunnions, four wheels
    p.box("Wood_S4", (0, 0.95, 0.3), (5.6, 1.1, 8.8), WOOD, 0.25, top=WOOD_L, bot=WOOD_D)
    for sx in (-1, 1):
        p.box("Wood_S4", (sx*4.25, 2.7, 2.2), (0.8, 3.6, 5.2), WOOD, 0.2, top=WOOD_L, bot=WOOD_D)
        p.disc("Hub_M4", (sx*4.75, CAN_PIVOT[1], CAN_PIVOT[2]), "x", 0.85, 0.35, 10, YELLOW, 0.06)
        for z in (-3.1, 3.7):
            p.disc("Wheel_S4", (sx*3.35, 1.55, z), "x", 1.55, 0.8, 14, rgb("#3A3F55"), 0.15)
            p.disc("Hub_M4", (sx*3.8, 1.55, z), "x", 0.6, 0.3, 8, YELLOW, 0.05)
    # the barrel, built along +y in barrel space and turned onto the aim
    p.push(CAN_PIVOT, (can_tilt(), 0, 0))
    b0, b1 = CAN_BELLY
    # the breech: a knob at the back, closed under the first band
    prof = [(0.0, -1.95), (0.75, -1.9), (0.9, -1.55), (0.55, -1.3), (2.8, -1.2), (CAN_R-0.05, -0.85), (CAN_R, 0.0), (CAN_R, b0+0.1)]
    p.lathe("Barrel_S4", prof, 20, RED, cap0=False, cap1=True, smooth=True)
    # the muzzle: from under the second band to the flared lip, then down the bore to its dark floor
    prof = [(CAN_R-0.2, b1-0.1), (CAN_R-0.25, CAN_MUZZLE-1.4), (CAN_R+0.2, CAN_MUZZLE-0.95), (CAN_R+0.55, CAN_MUZZLE-0.45),
            (CAN_R+0.55, CAN_MUZZLE), (CAN_BORE+0.15, CAN_MUZZLE), (CAN_BORE, CAN_MUZZLE-0.15), (CAN_BORE, CAN_FLOOR), (0.0, CAN_FLOOR)]
    cols = [RED, RED, YELLOW, YELLOW, YELLOW, YELLOW, INK, INK, INK]
    p.lathe("Barrel_S4", prof, 20, RED, cap0=True, cap1=False, colf=lambda k, i: cols[i])
    for y in (b0, b1):
        p.lathe("Band_M4", [(CAN_R+0.2, y-0.62), (CAN_BAND, y-0.48), (CAN_BAND, y+0.48), (CAN_R+0.2, y+0.62)], 20, YELLOW, cap0=False, cap1=False)
    # the fuse on top of the breech: a short cord, its tip where the sparks come from
    p.push((0, -0.2, CAN_R-0.1), (math.radians(60), 0, 0))   # (barrel +y turned 60 toward +z: up and back in the world)
    p.lathe("Fuse_S4", [(0.35, 0.0), (0.3, 0.7), (0.22, 1.1), (0.0, 1.25)], 8, rgb("#5B4A3A"), cap0=True, cap1=False)
    p.pop()
    p.pop()
    K.shade(p, 2.0, 0.3, 0.08)
    return meta(p, kind="plot", elev=CAN_ELEV, pivot=CAN_PIVOT, axis=can_axis(), muzzle=can_at(CAN_MUZZLE), seat=can_at(CAN_SEAT),
                belly=can_at((b0+b1)/2), floor=can_at(CAN_FLOOR), fuse=can_at(-0.2+1.25*0.5, CAN_R-0.1+1.25*0.866), top=round(can_at(CAN_MUZZLE, CAN_R+0.55)[1], 3),
                bore=CAN_BORE, swell=CAN_SWELL)

@piece
def big_cannon_belly():
    """the cannon's belly, which swells before the boom: a cask round the barrel's middle, built along +y about its own
    middle (the game puts it at big_cannon's Belly point, turned onto the aim). White: the part's colour tints it."""
    p = Piece("big_cannon_belly"); h = (CAN_BELLY[1]-CAN_BELLY[0])/2
    prof = [(2.75, -h), (3.1, -h*0.8), (3.42, -h*0.42), (3.55, 0.0), (3.42, h*0.42), (3.1, h*0.8), (2.75, h)]
    p.lathe("Accent_S4", prof, 22, WHITE, cap0=True, cap1=True, smooth=True,
            colf=lambda k, i: [(.8, .8, .8), (.9, .9, .9), WHITE, WHITE, WHITE, (.9, .9, .9), (.8, .8, .8)][i])
    return meta(p, kind="plot", half=h)

def frame(name, w, h, up):
    """a board's frame: the face's middle at the origin (the screen puts its words on a face of w-1.2 by h-1.2 there),
    a wooden border, a back, and two posts down to the floor, up studs under the face's bottom"""
    p = Piece(name); fy = -(h/2+up)
    b = 0.6
    for x0, x1, y0, y1 in ((-w/2, w/2, h/2-b, h/2), (-w/2, w/2, -h/2, -h/2+b), (-w/2, -w/2+b, -h/2, h/2), (w/2-b, w/2, -h/2, h/2)):
        p.box("Wood_S4", ((x0+x1)/2, (y0+y1)/2, 0.05), (x1-x0, y1-y0, 0.7), WOOD, 0.12, top=WOOD_L, bot=WOOD_D)
    p.box("Wood_S4", (0, 0, 0.42), (w-0.4, h-0.4, 0.25), WOOD_D, 0.0, skip=("z-",))
    for sx in (-1, 1):
        x = sx*(w/2-1.1)
        p.box("Wood_S4", (x, (fy+(-h/2))/2, 0.55), (0.7, -h/2-fy, 0.7), WOOD, 0.1, top=WOOD_L, bot=WOOD_D, skip=("y-",))
    p.box("Accent_S4", (0, h/2+0.25, 0.05), (w+0.4, 0.5, 0.9), WHITE, 0.15, bot=(.75, .75, .75))
    K.shade(p, 1.0, 0.25, 0.05)
    return meta(p, kind="plot", w=w, h=h, up=up)

SIGN_W, SIGN_H, SIGN_UP = 11.0, 7.5, 4.5     # PlotRules.SIGN, PlotRules.SIGN_UP
BOARD_W, BOARD_H, BOARD_UP = 10.0, 13.0, 9.0  # PlotRules.BOARD, PlotRules.BOARD_UP
@piece
def sign_frame(): return frame("sign_frame", SIGN_W, SIGN_H, SIGN_UP)
@piece
def board_frame(): return frame("board_frame", BOARD_W, BOARD_H, BOARD_UP)
@piece
def shop_sign():
    """the board over a shop's counter (the word is drawn by the game on a face of 22.8 by 4.8)"""
    p = Piece("shop_sign")
    p.box("Wood_S4", (0, 0, 0.2), (24.0, 6.0, 0.8), WOOD, 0.2, top=WOOD_L, bot=WOOD_D)
    p.box("Accent_S4", (0, 3.2, 0.2), (24.6, 0.6, 1.0), WHITE, 0.15)
    p.box("Accent_S4", (0, -3.2, 0.2), (24.6, 0.6, 1.0), WHITE, 0.15)
    return meta(p, kind="shop", w=24.0, h=6.0)

@piece
def best_post():
    """the best ball's post by the pen's gate: a cup 4.6 up for the gold ball, a plate on its front for its worth"""
    p = Piece("best_post")
    p.box("Wood_S4", (0, 2.0, 0), (1.4, 4.0, 1.4), WOOD, 0.15, top=WOOD_L, bot=WOOD_D, skip=("y-",))
    p.box("Wood_S4", (0, 0.25, 0), (2.4, 0.5, 2.4), WOOD_D, 0.12, skip=("y-",))
    p.lathe("Cup_M4", [(0.0, 4.0), (0.8, 4.0), (1.25, 4.35), (1.35, 4.6), (1.1, 4.6), (0.0, 4.45)], 14, YELLOW, cap0=False, cap1=False)
    p.box("Plate_S4", (0, 2.6, -0.85), (3.2, 1.5, 0.3), rgb("#FFF3D6"), 0.08)
    K.shade(p, 1.0, 0.25, 0.05, groups=("Wood_S4",))
    return meta(p, kind="plot", cup=4.6, plate=(0, 2.6, -1.0), plate_size=(3.0, 1.3))

@piece
def plot_edge():
    """the curb round a plot's lawn (72 by 124: PlotRules.WIDTH, DEPTH) with a post at each corner; the caps take the
    plot's own colour"""
    p = Piece("plot_edge"); W2, D = 36.0, 124.0
    c, ct, cb = rgb("#EAD8B0"), rgb("#FFF1D0"), rgb("#B9A06E")
    p.box("Curb_S2", (0, 0.4, 0.5), (2*W2, 0.8, 1.0), c, 0.15, top=ct, bot=cb, skip=("y-",))
    p.box("Curb_S2", (0, 0.4, D-0.5), (2*W2, 0.8, 1.0), c, 0.15, top=ct, bot=cb, skip=("y-",))
    for s in (-1, 1): p.box("Curb_S2", (s*(W2-0.5), 0.4, D/2), (1.0, 0.8, D-2.0), c, 0.15, top=ct, bot=cb, skip=("y-",))
    for sx in (-1, 1):
        for z in (0.9, D-0.9):
            p.box("Curb_S2", (sx*(W2-0.9), 1.0, z), (1.8, 2.0, 1.8), c, 0.2, top=ct, bot=cb, skip=("y-",))
            p.box("Accent_S2", (sx*(W2-0.9), 2.3, z), (2.1, 0.6, 2.1), WHITE, 0.2, bot=(.75, .75, .75))
    return meta(p, kind="plot")

# ---- the hamster wheel: ten tiers, one size (PlotRules.WHEEL_D 12; its middle 7 up: PlotRules.wheelCenter) ----------------
WR, WW, WY = 6.0, 5.0, 7.0
WHEELS = [
    # name, tread a, tread b, rim, spokes, stand, glow (None: none), extras
    ("rusty", "#B8733A", "#8E5428", "#6E4A33", "#7B5A44", "#5E4636", None, ("rivets",)),
    ("wooden", "#E2AE6E", "#C98A4B", "#8A5A2E", "#A86E3A", "#8A5A2E", None, ("planks",)),
    ("sporty", "#F4F6FA", "#2E7CF6", "#FF4A3D", "#2E7CF6", "#2E7CF6", None, ("pads",)),
    ("turbo", "#FF8A1F", "#2A2A33", "#2A2A33", "#FF8A1F", "#3A3A44", None, ("pipes",)),
    ("neon", "#22223A", "#30304E", "#22223A", "#30304E", "#22223A", "#39FF7A", ("stripes",)),
    ("rocket", "#F4F6FA", "#FF4A3D", "#F4F6FA", "#FF4A3D", "#C9CED8", "#FF9A2E", ("boosters",)),
    ("laser", "#5A2BD0", "#3A1A8C", "#2A1466", "#5A2BD0", "#2A1466", "#FF4FD8", ("stripes", "emitters")),
    ("plasma", "#0D3A57", "#11618A", "#0D3A57", "#11618A", "#0D2A40", "#3FF2FF", ("stripes", "glowspokes")),
    ("warp", "#1A1446", "#2C1F7A", "#1A1446", "#2C1F7A", "#120E33", "#B45CFF", ("stripes", "glowspokes", "swirl")),
    ("star", "#FFC93C", "#E0A800", "#FFC93C", "#FFE27A", "#B8860B", "#FFF27A", ("stripes", "star")),
]
def _ring_x(p, g, x0, x1, ri, ro, n, colf):
    """a ring round the x axis (the drum's axle), from x0 to x1, centred WY up"""
    p.push((0, WY, 0), (0, 0, -TAU/4))
    p.lathe(g, [(ro, x0), (ro, x1), (ri, x1), (ri, x0), (ro, x0)], n, WHITE, cap0=False, cap1=False, colf=colf)
    p.pop()
def wheel(tier):
    name, ta, tb, rim, spk, std, glow, extra = WHEELS[tier-1]
    ta, tb, rim, spk, std = rgb(ta), rgb(tb), rgb(rim), rgb(spk), rgb(std)
    glow = rgb(glow) if glow else None
    p = Piece("wheel_%d" % tier); n = 24
    mt = "M4" if name in ("star",) else "S4"
    # the drum: treads, then a rim at each side; it turns (Spin*)
    _ring_x(p, "Spin_" + mt, -WW/2, WW/2, WR, WR+0.9, n, lambda k, i: (ta if k % 2 == 0 else tb) if i != 2 else dark(ta if k % 2 == 0 else tb, 0.82))
    for s in (-1, 1):
        x0, x1 = (s*WW/2, s*(WW/2+0.55)) if s > 0 else (s*(WW/2+0.55), s*WW/2)
        _ring_x(p, "Spin_" + mt, x0, x1, WR-0.35, WR+1.35, n, lambda k, i: rim)
        if glow and "stripes" in extra:
            gx0, gx1 = (s*(WW/2+0.56), s*(WW/2+0.68)) if s > 0 else (s*(WW/2+0.68), s*(WW/2+0.56))
            _ring_x(p, "SpinGlow_N", gx0, gx1, WR+0.15, WR+0.85, n, lambda k, i: glow)
    # spokes and a hub on the outer side (+x) only, so the runner is seen from the plot's middle
    ns = 4 if name == "rusty" else 6
    sx = WW/2+0.4
    for k in range(ns):
        a = TAU*k/ns + 0.3; g = "SpinGlow_N" if (glow and "glowspokes" in extra) else "Spin_" + mt
        c = glow if g == "SpinGlow_N" else spk
        if "swirl" in extra:
            pts = [(sx, WY+math.sin(a+t*0.9)*(1.2+t*(WR-0.8)), math.cos(a+t*0.9)*(1.2+t*(WR-0.8))) for t in (0, 0.5, 1.0)]
            for u, v in zip(pts, pts[1:]): p.bar(g, u, v, 0.45, 0.4, c)
        else:
            p.bar(g, (sx, WY+math.sin(a)*1.1, math.cos(a)*1.1), (sx, WY+math.sin(a)*(WR+0.2), math.cos(a)*(WR+0.2)), 0.5, 0.45, c, 0.08)
    p.disc("Spin_" + mt, (sx+0.2, WY, 0), "x", 1.25, 0.6, 10, spk if not glow else glow, 0.12)
    if "star" in extra:
        for k in range(5):
            a = TAU*k/5; ca, sa = math.cos(a), math.sin(a)
            for s in (-1, 1):
                xx = s*(WW/2+0.3)
                p.hull("SpinGlow_N", [(xx-0.25, WY+sa*(WR+1.2)-ca*0.7, ca*(WR+1.2)+sa*0.7), (xx+0.25, WY+sa*(WR+1.2)-ca*0.7, ca*(WR+1.2)+sa*0.7),
                                     (xx-0.25, WY+sa*(WR+1.2)+ca*0.7, ca*(WR+1.2)-sa*0.7), (xx+0.25, WY+sa*(WR+1.2)+ca*0.7, ca*(WR+1.2)-sa*0.7),
                                     (xx, WY+sa*(WR+2.6), ca*(WR+2.6))], lambda q, nn: glow)
    if "pads" in extra:
        for k in range(0, n, 2):
            a = TAU*(k+0.5)/n
    if "rivets" in extra:
        for k in range(8):
            a = TAU*k/8
            for s in (-1, 1): p.box("Spin_S4", (s*(WW/2+0.6), WY+math.sin(a)*(WR+0.5), math.cos(a)*(WR+0.5)), (0.2, 0.4, 0.4), rgb("#4A3426"), 0.05)
    # the stand (it stays still): an A-frame and the axle stub on the outer side (+x) only, a foot each side. Step 6
    # dropped the inner side's frame: the open side faces the ring and the camera, and the frame stood across the runner
    sm = "Stand_M4" if name in ("star", "rocket", "plasma") else "Stand_S4"
    for s in (-1, 1):
        x = s*(WW/2+1.25)
        if s < 0:
            p.box(sm, (x, 0.3, 0), (1.2, 0.6, 7.6), dark(std, 0.8), 0.12, skip=("y-",))
            continue
        for z in (-3.2, 3.2):
            p.bar(sm, (x, 0.0, z), (x, WY, 0), 0.7, 0.7, std, 0.1)
        p.box(sm, (x, 0.3, 0), (1.2, 0.6, 7.6), dark(std, 0.8), 0.12, skip=("y-",))
        p.disc(sm, (x, WY, 0), "x", 0.75, 1.3, 8, dark(std, 1.15) if max(std) < 0.8 else std, 0.1)
    if "pipes" in extra:
        for s in (1,):
            p.lathe("Stand_M4", [(0.35, 0), (0.35, 2.6), (0.5, 2.8), (0.5, 3.2), (0.3, 3.2)], 8, rgb("#C9CED8"), c=(s*(WW/2+1.25), 0.6, 2.2), cap0=False)
    if "boosters" in extra:
        for s in (1,):
            c0 = (s*(WW/2+2.3), 0.6, 0.0)
            p.lathe("Stand_S4", [(0.0, 0), (0.6, 0.3), (0.7, 3.8), (0.0, 5.2)], 10, WHITE, c=c0, cap0=False, cap1=False, colf=lambda k, i: [RED, RED, WHITE, RED][i])
            p.lathe("StandGlow_N", [(0.45, 0.0), (0.0, -0.9)], 8, glow, c=c0, cap0=False, cap1=False)
            p.box("Stand_S4", (c0[0], 1.2, 0.0), (0.2, 1.4, 1.8), RED, 0.05)
    if "emitters" in extra:
        for s in (-1, 1):
            for z in (-3.2, 3.2):
                p.disc("StandGlow_N", (s*(WW/2+1.25), 0.95, z), "y", 0.42, 0.3, 8, glow)
    if glow and "stripes" in extra:
        for s in (-1, 1): p.box("StandGlow_N", (s*(WW/2+1.25), 0.62, 0), (0.5, 0.12, 6.8), glow)
    K.shade(p, 1.6, 0.25, 0.06, groups=tuple(g for g in p.m if not g.endswith("_N")))
    return meta(p, kind="wheel", tier=tier, look=name, center=(0, WY, 0))
for _t in range(1, 11):
    PIECES["wheel_%d" % _t] = (lambda t: (lambda: wheel(t)))(_t)

# ---- the pen's fence: seven looks (one for every second rebirth), round the whole pen ------------------------------------
PEN_HW, PEN_Z0, PEN_Z1, GATE = 33.0, 50.0, 120.0, 7.0   # PlotRules.PEN_W / 2, PEN_FRONT, PEN_FRONT + PEN_D, the gate's half
PEN_SEGS = [((GATE, PEN_Z0), (PEN_HW, PEN_Z0)), ((PEN_HW, PEN_Z0), (PEN_HW, PEN_Z1)), ((PEN_HW, PEN_Z1), (-PEN_HW, PEN_Z1)),
            ((-PEN_HW, PEN_Z1), (-PEN_HW, PEN_Z0)), ((-PEN_HW, PEN_Z0), (-GATE, PEN_Z0))]
def _run(p, span, post, panel):
    seen = set()
    for (ax, az), (bx, bz) in PEN_SEGS:
        L = math.hypot(bx-ax, bz-az); n = max(1, round(L/span)); s = L/n; yaw = math.atan2(-(bz-az), bx-ax)
        for i in range(n+1):
            x, z = ax+(bx-ax)*i/n, az+(bz-az)*i/n; key = (round(x, 2), round(z, 2))
            if key not in seen: seen.add(key); p.push((x, 0, z), (0, yaw, 0)); post(i in (0, n), len(seen)); p.pop()
            if i < n: p.push((x, 0, z), (0, yaw, 0)); p.push((s/2, 0, 0)); panel(s, i); p.pop(); p.pop()
FENCES = ["picket", "ranch", "stone", "hedge", "iron", "gold", "candy"]
RAINBOW = [rgb(c) for c in ("#FF4A3D", "#FF8A1F", "#FFD23F", "#3DDC5A", "#3D8BFF", "#9B5CFF", "#FF5FA8")]
def fence(look):
    name = FENCES[look-1]; p = Piece("fence_%d" % look); r = R(200+look)
    if name == "picket":
        W0 = rgb("#DCE4EE")
        def post(k, i): p.box("Wood_S4", (0, 1.8, 0), (0.7, 3.6, 0.7), WHITE, 0, bot=W0, skip=("y-",)); p.hull("Wood_S4", [(-.35, 3.6, -.35), (.35, 3.6, -.35), (.35, 3.6, .35), (-.35, 3.6, .35), (0, 4.1, 0)], lambda q, n: WHITE)
        def panel(s, i):
            for y in (1.0, 2.4): p.box("Wood_S4", (0, y, 0.15), (s-0.7, 0.32, 0.2), W0, 0, skip=("x+", "x-"))
            for k in range(int(s//1.9)):
                x = -s/2+0.7+(k+0.5)*(s-1.4)/max(1, int(s//1.9)); p.box("Wood_S4", (x, 1.5, -0.05), (0.42, 2.6, 0.18), WHITE, 0, bot=W0, skip=("y-",))
    elif name == "ranch":
        def post(k, i): p.box("Wood_S4", (0, 1.9, 0), (0.8, 3.8, 0.8), BARN, 0, top=rgb("#FF7A66"), bot=BARN_D, skip=("y-",)); p.box("Wood_S4", (0, 3.9, 0), (1.0, 0.3, 1.0), WHITE, 0)
        def panel(s, i):
            for y in (1.2, 2.7): p.box("Wood_S4", (0, y, 0), (s-0.8, 0.5, 0.35), WHITE, 0, bot=rgb("#D8DEE6"), skip=("x+", "x-"))
            p.bar("Wood_S4", (-s/2+0.4, 1.2, 0.1), (s/2-0.4, 2.7, 0.1), 0.4, 0.3, WHITE)
    elif name == "stone":
        def post(k, i): p.box("Stone_S4", (0, 1.6, 0), (1.4, 3.2, 1.4), rgb("#B9BCC4"), 0, top=rgb("#D9DCE2"), bot=rgb("#7E828C"), skip=("y-",))
        def panel(s, i):
            nn = max(1, round((s-1.4)/2.2))
            for row, y in enumerate((0.7, 2.1)):
                off = 0.8 if row % 2 else 0
                for k in range(nn):
                    w = (s-1.4)/nn; x = -s/2+0.7+(k+0.5)*w
                    c = jitter(mix(rgb("#A9ADB6"), rgb("#C9CCD3"), r.random()), 0.05, r); p.box("Stone_S4", (x, y, 0), (w-0.08, 1.35, 1.0), c, 0, skip=("y-",) if row == 0 else ())
    elif name == "hedge":
        def post(k, i): p.box("Leaf_S4", (0, 1.8, 0), (1.6, 3.6, 1.6), LEAF[1], 0, top=GRASS_T, bot=GRASS_B, skip=("y-",))
        def panel(s, i):
            p.box("Leaf_S4", (0, 1.55, 0), (s-1.5, 3.1, 1.3), LEAF[0], 0, top=GRASS_T, bot=GRASS_B, skip=("y-", "x+", "x-"))
            for k in range(2):
                x = r.uniform(-s/2+1.2, s/2-1.2); y = r.uniform(1.2, 2.6); c = r.choice([PINK, YELLOW, WHITE, rgb("#B07BFF")])
                p.box("Flower_S4", (x, y, -0.7), (0.5, 0.5, 0.2), c, 0, skip=("z+",))
    elif name == "iron":
        IRON = rgb("#2C2F3A")
        def post(k, i): p.box("Iron_M4", (0, 1.9, 0), (0.6, 3.8, 0.6), IRON, 0, skip=("y-",)); p.hull("Tip_M4", [(-.3, 3.8, -.3), (.3, 3.8, -.3), (.3, 3.8, .3), (-.3, 3.8, .3), (0, 4.4, 0)], lambda q, n: YELLOW)
        def panel(s, i):
            for y in (0.6, 3.2): p.box("Iron_M4", (0, y, 0), (s-0.6, 0.22, 0.22), IRON, 0, skip=("x+", "x-"))
            nb = int(s//1.6)
            for k in range(nb):
                x = -s/2+0.3+(k+0.5)*(s-0.6)/nb; p.box("Iron_M4", (x, 1.9, 0), (0.14, 2.6, 0.14), IRON, 0, skip=("y-", "y+"))
                p.hull("Tip_M4", [(x-.12, 3.32, -.12), (x+.12, 3.32, -.12), (x+.12, 3.32, .12), (x-.12, 3.32, .12), (x, 3.7, 0)], lambda q, n: YELLOW)
    elif name == "gold":
        G, GD = rgb("#FFC93C"), rgb("#C99A1E")
        def post(k, i): p.box("Gold_M4", (0, 2.0, 0), (0.9, 4.0, 0.9), G, 0, bot=GD, skip=("y-",)); p.ball("Gold_M4", (0, 4.3, 0), 0.6, 6, 4, rgb("#FFE27A"))
        def panel(s, i):
            for y in (1.0, 3.0): p.box("Gold_M4", (0, y, 0), (s-0.9, 0.35, 0.3), G, 0, bot=GD, skip=("x+", "x-"))
            nb = max(1, int(s//4.5))
            for k in range(nb):
                x = -s/2+0.45+(k+0.5)*(s-0.9)/nb; p.lathe("Gold_M4", [(0.0, 1.17), (0.4, 1.5), (0.55, 2.0), (0.4, 2.5), (0.0, 2.83)], 6, G, c=(x, 0, 0), cap0=False, cap1=False)
    elif name == "candy":
        def post(k, i):
            c = RAINBOW[i % 7]; p.box("Candy_S4", (0, 1.9, 0), (0.9, 3.8, 0.9), c, 0, top=mix(c, WHITE, 0.35), bot=dark(c, 0.7), skip=("y-",)); p.ball("Candy_S4", (0, 4.2, 0), 0.62, 6, 4, WHITE)
        def panel(s, i):
            for y, c in ((1.1, WHITE), (2.8, WHITE)):
                nn = 3
                for k in range(nn):
                    w = (s-0.9)/nn; x = -s/2+0.45+(k+0.5)*w; cc = RAINBOW[(i+k) % 7] if (k % 2 == 0) else WHITE
                    p.box("Candy_S4", (x, y, 0), (w, 0.55, 0.45), cc, 0, skip=("x+", "x-"))
    _run(p, 10.0, post, panel)  # (10-stud spans and unbevelled posts: step 6 held every look to about 3K triangles)
    # the gate's two posts, taller
    for s in (-1, 1):
        c = {"picket": WHITE, "ranch": BARN, "stone": rgb("#B9BCC4"), "hedge": LEAF[1], "iron": rgb("#2C2F3A"), "gold": rgb("#FFC93C"), "candy": PINK}[name]
        g = {"picket": "Wood_S4", "ranch": "Wood_S4", "stone": "Stone_S4", "hedge": "Leaf_S4", "iron": "Iron_M4", "gold": "Gold_M4", "candy": "Candy_S4"}[name]
        p.box(g, (s*GATE, 2.4, PEN_Z0), (1.5, 4.8, 1.5), c, 0.2, top=mix(c, WHITE, 0.3), bot=dark(c, 0.7), skip=("y-",))
        p.box("Accent_S4", (s*GATE, 5.05, PEN_Z0), (1.8, 0.5, 1.8), WHITE, 0.15, bot=(.75, .75, .75))
    K.shade(p, 1.2, 0.22, 0.04, groups=tuple(g for g in p.m if not g.startswith("Accent")))
    return meta(p, kind="fence", look=name)
for _f in range(1, 8):
    PIECES["fence_%d" % _f] = (lambda f: (lambda: fence(f)))(_f)

# ---- the balls: twelve looks, 2 studs across (the game sizes them), and the best ball's gold ---------------------------------
BALLS = ["plastic", "bouncy", "beach", "gum", "disco", "jelly", "magnet", "honey", "crystal", "clover", "comet", "wishing", "gold"]
def _sphere(p, g, colf, n=24, m=14):
    """a ball of radius 1, colour by the direction of each corner"""
    for j in range(m):
        t0, t1 = math.pi*j/m, math.pi*(j+1)/m
        for i in range(n):
            a0, a1 = TAU*i/n, TAU*(i+1)/n
            def P(t, a): return (math.sin(t)*math.cos(a), -math.cos(t), -math.sin(t)*math.sin(a))
            q = [P(t0, a0), P(t0, a1), P(t1, a1), P(t1, a0)]
            mid = Vector(P((t0+t1)/2, (a0+a1)/2))
            col = colf(mid)
            if j == 0: p.add(g, [q[0], q[2], q[3]], col, True)
            elif j == m-1: p.add(g, [q[0], q[1], q[2]], col, True)
            else: p.add(g, q, col, True)
def _facets(p, g, colf, count=72):
    pts = []
    ga = math.pi*(3-math.sqrt(5))
    for i in range(count):
        y = 1-2*(i+0.5)/count; rr = math.sqrt(1-y*y); a = ga*i; pts.append((rr*math.cos(a), y, rr*math.sin(a)))
    p.hull(g, pts, lambda q, n: colf(Vector(n)))
def ball(look):
    name = BALLS[look-1]; p = Piece("ball_%d" % look); r = R(300+look)
    if name == "plastic":
        _sphere(p, "Ball_S4", lambda d: RED if d.y > 0.04 else (WHITE if d.y < -0.04 else rgb("#2B2233")))
    elif name == "bouncy":
        _sphere(p, "Ball_S4", lambda d: BLUE if abs(d.y) < 0.22 else ORANGE)
    elif name == "beach":
        cols = [RED, WHITE, YELLOW, WHITE, BLUE, WHITE]
        _sphere(p, "Ball_S4", lambda d: WHITE if abs(d.y) > 0.86 else cols[int(((math.atan2(d.z, d.x)/TAU)+1)*6) % 6])
    elif name == "gum":
        spots = [Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized() for _ in range(18)]
        _sphere(p, "Ball_S4", lambda d: rgb("#FF3D8B") if any(d.dot(s) > 0.95 for s in spots) else rgb("#FF8CC6"))
    elif name == "disco":
        tiles = [rgb("#E8ECF4"), rgb("#B9C2D6"), rgb("#9AD8FF"), rgb("#FFB0F0"), rgb("#FFF2A0")]
        _facets(p, "Ball_M4", lambda n: tiles[int(abs(n.x*7.1+n.y*3.3+n.z*5.7)*5) % 5], 96)
    elif name == "jelly":
        bubbles = [Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized() for _ in range(12)]
        _sphere(p, "Ball_S4", lambda d: rgb("#C8FF8A") if any(d.dot(s) > 0.94 for s in bubbles) else mix(rgb("#59D93A"), rgb("#9BF05A"), (d.y+1)/2))
    elif name == "magnet":
        _sphere(p, "Ball_M4", lambda d: (RED if d.x > 0 else rgb("#C9CED8")) if abs(d.y) > 0.18 else rgb("#2B2233"))
    elif name == "honey":
        def hc(d):
            a = math.atan2(d.z, d.x)/TAU*12; b = (d.y+1)*4
            fa, fb = a-math.floor(a), b-math.floor(b)
            return rgb("#C97A0A") if (fa < 0.12 or fb < 0.12) else mix(rgb("#FFB21E"), rgb("#FFD36A"), (d.y+1)/2)
        _sphere(p, "Ball_S4", hc)
    elif name == "crystal":
        _facets(p, "Ball_S4", lambda n: mix(rgb("#7FE7FF"), rgb("#E6FCFF"), max(0, n.y*0.5+0.5)) if (abs(n.x)+abs(n.z)) % 0.5 < 0.33 else rgb("#4FC6E8"), 48)
    elif name == "clover":
        leaves = []
        for _ in range(7):
            c0 = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized(); t = c0.orthogonal().normalized(); u = c0.cross(t)
            for k in range(4):
                a = TAU*k/4; leaves.append((c0*0.97+(t*math.cos(a)+u*math.sin(a))*0.14).normalized())
        _sphere(p, "Ball_S4", lambda d: rgb("#B8FF7A") if any(d.dot(s) > 0.988 for s in leaves) else rgb("#2FB24A"))
    elif name == "comet":
        # a bright head and three streaks painted round it (painted, so nothing sticks out of the ball)
        AX = [(math.cos(TAU*k/3+0.4), math.sin(TAU*k/3+0.4)) for k in range(3)]
        _sphere(p, "Ball_S4", lambda d: mix(rgb("#3D5BFF"), WHITE, (d.x-0.55)/0.45) if d.x >= 0.55 else
                (rgb("#8FD8FF") if any(abs(d.z*c-d.y*s) < 0.07 for c, s in AX) else rgb("#1B1F4A")), 32, 18)
    elif name == "wishing":
        stars = [Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized() for _ in range(10)]
        _sphere(p, "Ball_M4", lambda d: rgb("#FFF6B0") if any(d.dot(s) > 0.975 for s in stars) else mix(rgb("#FFC93C"), rgb("#FF9AD5"), (d.y+1)/2))
        for s in stars[:5]:
            t = s.orthogonal().normalized(); u = s.cross(t); c = s*1.0
            pts = [tuple(c+(t*math.cos(TAU*k/5)+u*math.sin(TAU*k/5))*0.12) for k in range(5)]+[tuple(s*1.09)]
            p.hull("Star_N", pts, lambda q, n: rgb("#FFF27A"))
    elif name == "gold":
        _sphere(p, "Ball_M4", lambda d: mix(rgb("#E0A800"), rgb("#FFE27A"), (d.y+1)/2), 20, 12)
    return meta(p, kind="ball", look=name, radius=1.0)
for _b in range(1, len(BALLS)+1):
    PIECES["ball_%d" % _b] = (lambda b: (lambda: ball(b)))(_b)

# =========================================================================================================================
# the lobby
# =========================================================================================================================
SHOP_STEPS = [(-1.2, 1.4, 2.4), (-3.6, 0.7, 2.4)]  # (z of the step's middle, its top, its depth): back step high, front low
def shop(kind):
    """a shop booth 40 wide, 24 deep, its front at z 0 (facing -z), its counter in the middle, and on each side a rack of
    two steps out in front holding its ladder (12 spots: meta 'spots', front step first, left to right)"""
    stripe = GREEN if kind == "wheels" else PINK
    trim = ORANGE if kind == "wheels" else BLUE
    p = Piece("shop_" + kind); r = R(400 if kind == "wheels" else 401)
    cream = rgb("#FFD45C") if kind == "wheels" else rgb("#8FD6FF")   # bright walls: a sunny yellow WHEELS, a sky-blue BALLS
    creamd = dark(cream, 0.8)
    p.box("Base_S2", (0, 0.5, 12), (40, 1.0, 24), creamd, 0.2, skip=("y-",))
    # walls: back, sides, and the front either side of the counter
    p.box("Wall_S2", (0, 10, 23), (38, 18, 2), cream, 0.2, bot=creamd)
    for s in (-1, 1):
        p.box("Wall_S2", (s*19, 10, 12), (2, 18, 22), cream, 0.2, bot=creamd)
        p.box("Wall_S2", (s*13, 10, 1.2), (12, 18, 2.4), cream, 0.2, bot=creamd)
    p.box("Wall_S2", (0, 15.5, 1.2), (14, 7, 2.4), cream, 0.2, bot=creamd)
    p.box("Counter_S2", (0, 3.0, 1.2), (14, 4.0, 3.0), trim, 0.25, top=mix(trim, WHITE, 0.3), bot=dark(trim, 0.7))
    p.box("Inside_S2", (0, 8.0, 14), (14, 10, 0.5), dark(stripe, 0.45), 0.0)
    # the striped awning, sloping out over the front
    n = 10
    for k in range(n):
        x0 = -20+40*k/n; x1 = -20+40*(k+1)/n; c = stripe if k % 2 == 0 else WHITE
        p.add("Awning_S2", [(x0, 19.5, 2.4), (x1, 19.5, 2.4), (x1, 17.0, -5.0), (x0, 17.0, -5.0)][::-1], [c, c, dark(c, 0.85), dark(c, 0.85)][::-1])
        p.add("Awning_S2", [(x0, 19.5, 2.4), (x1, 19.5, 2.4), (x1, 17.0, -5.0), (x0, 17.0, -5.0)], [dark(c, 0.6)]*4)
        # the scalloped edge
        p.hull("Awning_S2", [(x0, 17.0, -5.0), (x1, 17.0, -5.0), ((x0+x1)/2, 15.6, -5.05), (x0, 17.0, -5.2), (x1, 17.0, -5.2), ((x0+x1)/2, 15.6, -5.25)], lambda q, nn, c=c: c)
    p.box("Roof_S2", (0, 19.5, 12.5), (41, 1.2, 23), trim, 0.3, top=mix(trim, WHITE, 0.25), bot=dark(trim, 0.7))
    # the emblem on the roof: a wheel or a ball
    if kind == "wheels":
        p.push((0, 25.0, 14), (TAU/4, 0, 0))
        p.lathe("Emblem_S4", [(5.0, -1.0), (5.0, 1.0), (4.0, 1.0), (4.0, -1.0), (5.0, -1.0)], 20, stripe, cap0=False, cap1=False,
                colf=lambda k, i: (stripe if k % 2 == 0 else WHITE) if i in (0, 2) else dark(stripe, 0.75))
        for k in range(6):
            a = TAU*k/6; p.bar("Emblem_S4", (math.cos(a)*0.8, 0, math.sin(a)*0.8), (math.cos(a)*4.1, 0, math.sin(a)*4.1), 0.6, 0.6, trim)
        p.disc("Emblem_S4", (0, 0, 0), "y", 1.1, 1.0, 10, YELLOW)
        p.pop()
        for s in (-1, 1): p.bar("Emblem_S4", (s*3.2, 20.1, 14), (s*1.2, 22.0, 14), 0.8, 0.8, trim)
    else:
        cols = [RED, WHITE, YELLOW, WHITE, BLUE, WHITE]
        p.push((0, 25.0, 14)); p.push((0, 0, 0), (0, 0, 0), 5.0)
        _sphere(p, "Emblem_S4", lambda d: WHITE if abs(d.y) > 0.86 else cols[int(((math.atan2(d.z, d.x)/TAU)+1)*6) % 6], 16, 10)
        p.pop(); p.pop()
        p.lathe("Emblem_S4", [(3.0, 20.1), (2.2, 20.8), (0.0, 20.9)], 12, trim, c=(0, 0, 14), cap0=True, cap1=False)
    # the racks: two steps out in front of each wing
    spots = []
    for s in (-1, 1):
        for si, (z, top, dep) in enumerate(SHOP_STEPS[::-1]):
            p.box("Rack_S2", (s*13, top/2+0.5, z), (12, top, dep), trim if si == 0 else mix(trim, WHITE, 0.35), 0.15, top=mix(trim, WHITE, 0.5), bot=dark(trim, 0.7), skip=("y-",))
    for (z, top, dep) in SHOP_STEPS[::-1]:
        for s in (-1, 1):
            for k in range(3):
                x = s*13+(k-1)*3.9 if s < 0 else s*13+(k-1)*3.9
                spots.append((x, top+0.5, z))
    spots.sort(key=lambda q: (-q[2] < 0, q[2] > -2, q[0]))
    front = sorted([q for q in spots if q[2] < -2], key=lambda q: -q[0]); back = sorted([q for q in spots if q[2] >= -2], key=lambda q: -q[0])
    # (the ladder reads left to right as you face the shop: +x is the viewer's left, so from +x down; the low front step
    # first, then the back step)
    spots = front+back
    # lamps either side of the counter
    for s in (-1, 1):
        p.bar("Wall_S2", (s*7.8, 1.0, -0.4), (s*7.8, 13.5, -0.4), 0.7, 0.7, trim)
        p.ball("Lamp_N", (s*7.8, 14.2, -0.4), 0.85, 10, 6, rgb("#FFF2B0"))
    K.shade(p, 2.5, 0.28, 0.06, groups=tuple(g for g in p.m if not g.endswith("_N")))
    return meta(p, kind="shop", spots=spots, sign=(0, 14.2, -0.1), sign_size=(24.0, 6.0))
@piece
def shop_wheels(): return shop("wheels")
@piece
def shop_balls(): return shop("balls")

# ---- the SELL shop (round three, build step 23c, 2026-12-13; the reference game's designer: "where the daily ball place was replace it with a
# sell shop where they can all go to sell their animals that are in the backpack ... make everything perfect and the shop
# model perfect"). A market stall in money colours where the Daily Ball stand stood, facing the plots: a deck, a counter
# with a big brass cash register, a balance scale, stacks of cash and piles of coins, money bags on the floor and on the
# back shelves, empty crates stacked at both sides, a striped green awning with a scalloped edge and string lights, a
# marquee for the word SELL (drawn by the game on a board in it, as BALLS's) and a big gold coin over it (the screens
# turn it). The shopkeeper is a piece of its own (shop_keeper), behind the counter; the screens move his head and
# flippers. Its pivot: the middle of the counter's front edge on the floor; its front toward -z. ------------------------
MONEY, MONEY_D, MONEY_L = rgb("#2EB84E"), rgb("#1B7A35"), rgb("#86E896")
GOLD, GOLD_D, GOLD_L = rgb("#FFC21F"), rgb("#B87A0E"), rgb("#FFE47A")
CREAM = rgb("#FFF3D2")
BILL, BILL_D, BILL_L = rgb("#62C96C"), rgb("#2E8A44"), rgb("#A6EC9C")
BURLAP, BURLAP_D, BURLAP_L = rgb("#D8AE72"), rgb("#9C7140"), rgb("#EBCB94")
DECK, DECK_D = rgb("#B97B45"), rgb("#7E4E26")
DOLLAR = ["..#..", ".####", "#.#..", ".###.", "..#.#", "####.", "..#.."]
SELL_SIGN = (0.0, 19.0, -2.75)     # the middle of the board the game writes SELL on (World.luau), its face toward -z
SELL_SIGN_SIZE = (21.0, 4.4)
SELL_COIN = (0.0, 25.5, -2.25)     # the big coin's middle (on the stud grid: the screens turn it about its own middle)
SELL_KEEPER = (0.0, 2.2, 6.6)      # where the shopkeeper stands (his feet), on the step behind the counter
SELL_DRAWER = (-7.0, 5.9, 0.0)     # the register's drawer (the screens slide it out at a sale)
SELL_DECK = 1.0                    # the deck's top

def _cash(p, g, c, yaw=0.0):
    """a brick of banknotes with a paper band, 1.6 by 0.8, 0.42 high, its bottom middle at c"""
    p.push(c, (0, yaw, 0))
    p.box(g, (0, 0.21, 0), (1.6, 0.42, 0.8), BILL, 0.0, top=BILL_L, bot=BILL_D, skip=("y-",))
    p.box(g, (0, 0.21, 0), (0.34, 0.44, 0.83), CREAM, 0.0, skip=("y-",))
    p.pop()

def _coin_pile(p, g, c, k=1.0):
    """a heap of gold coins, stepped like stacked coins, 3.2 across and 1.1 high at k 1, a few loose ones on it"""
    p.push(c, (0, 0.3, 0), k)
    prof = [(1.6, 0.0), (1.6, 0.2), (1.3, 0.3), (1.25, 0.55), (0.95, 0.65), (0.85, 0.88), (0.0, 1.06)]
    p.lathe(g, prof, 10, GOLD, cap0=False, cap1=False, colf=lambda kk, i: [GOLD_D, GOLD, GOLD_L, GOLD, GOLD_L, GOLD, GOLD_L][i])
    for (x, z, a) in ((0.95, -0.95, 0.5), (-1.3, 0.35, -0.6)):
        p.push((x, 0.14, z), (a, 0, 0.3))
        p.disc(g, (0, 0, 0), "y", 0.42, 0.12, 8, GOLD_L)
        p.pop()
    p.pop()

def _bag(p, g, c, k=1.0, yaw=0.0, mark=True):
    """a money bag: a burlap sack tied with gold cord, a green $ on its front (mark); 3.2 across, 3.0 high at k 1"""
    p.push(c, (0, yaw, 0), k)
    prof = [(0.0, 0.0), (1.1, 0.04), (1.6, 0.7), (1.45, 1.6), (0.75, 2.2), (0.56, 2.36), (0.95, 2.8), (0.0, 2.95)]
    p.lathe(g, prof, 10 if mark else 8, BURLAP, cap0=False, cap1=False,
            colf=lambda kk, i: [BURLAP_D, BURLAP, BURLAP_L, BURLAP, BURLAP, GOLD, BURLAP_L, BURLAP][i])
    if mark: p.pixels(g, DOLLAR, 0.21, (0, 1.12, -1.5), 0.2, MONEY)
    p.pop()

def _crate(p, g, c, size=(4.0, 3.0, 4.0), yaw=0.0):
    """an empty wooden crate, open at the top, a plank band round it and darker corner posts"""
    w, h, d = size; t = 0.3
    p.push(c, (0, yaw, 0))
    p.box(g, (0, 0.2, 0), (w-2*t, 0.4, d-2*t), dark(WOOD_D, 0.7), 0.0, skip=("y-", "x+", "x-", "z+", "z-"))
    for s in (-1, 1):
        p.box(g, (0, h/2, s*(d/2-t/2)), (w, h, t), WOOD, 0.0, top=WOOD_L, bot=WOOD_D, skip=("y-",))
        p.box(g, (s*(w/2-t/2), h/2, 0), (t, h, d-2*t), WOOD, 0.0, top=WOOD_L, bot=WOOD_D, skip=("y-",))
    for s in (-1, 1):
        p.box(g, (0, h*0.5, s*(d/2+0.04)), (w-0.6, 0.5, 0.1), WOOD_D, 0.0, skip=("z+" if s < 0 else "z-",))
        p.box(g, (s*(w/2+0.04), h*0.5, 0), (0.1, 0.5, d-0.6), WOOD_D, 0.0, skip=("x+" if s < 0 else "x-",))
    p.pop()

def _register(p):
    """the big brass cash register on the counter's right (as you face it): its drawer is the group Drawer_M4"""
    x0, y0, z0 = -7.0, 5.4, 0.0
    G = "Register_M4"
    p.box(G, (x0, y0+0.95, z0+1.75), (5.0, 1.9, 3.3), GOLD, 0.16, top=GOLD_L, bot=GOLD_D)
    # (the slanted key deck from the front up to the tower)
    p.hull(G, [(x0-2.5, y0+1.85, z0+0.25), (x0+2.5, y0+1.85, z0+0.25), (x0-2.5, y0+1.85, z0+2.4), (x0+2.5, y0+1.85, z0+2.4),
               (x0-2.5, y0+3.1, z0+2.4), (x0+2.5, y0+3.1, z0+2.4)], lambda q, n: GOLD_L if n[1] > 0.3 else GOLD)
    # (the tower at the back, and the window on top where the sum pops up)
    p.box(G, (x0, y0+2.9, z0+2.9), (5.0, 2.2, 1.0), GOLD, 0.12, top=GOLD_L, bot=GOLD_D)
    p.box(G, (x0, y0+4.35, z0+2.9), (3.4, 0.9, 1.1), GOLD_D, 0.1, top=GOLD)
    p.box("Keys_S4", (x0, y0+4.35, z0+2.32), (2.8, 0.62, 0.1), CREAM, 0.0)
    p.box(G, (x0, y0+5.3, z0+2.95), (1.3, 1.1, 0.3), MONEY, 0.06, top=MONEY_L)
    p.pixels("Keys_S4", DOLLAR, 0.13, (x0, y0+5.3, z0+2.79), 0.08, GOLD_L)
    for s in (-1, 1):
        p.ball(G, (x0+s*2.2, y0+4.05, z0+2.9), 0.32, 8, 4, GOLD_L)
    # (the keys: three rows of four on the slope, cream with a few coloured tops)
    slope = math.atan2(3.1-1.85, 2.4-0.25)
    tops = [MONEY_L, CREAM, CREAM, rgb("#FF7A6A"), CREAM, GOLD_L, CREAM, CREAM, rgb("#7AC8FF"), CREAM, MONEY_L, CREAM]
    for j in range(3):
        for i in range(4):
            u = (j+0.5)/3
            p.push((x0+(i-1.5)*1.05, y0+1.85+u*1.25+0.16, z0+0.25+u*2.15), (slope, 0, 0))
            p.box("Keys_S4", (0, 0, 0), (0.78, 0.34, 0.5), CREAM, 0.0, top=tops[j*4+i], skip=("y-",))
            p.pop()
    # (the crank on its side)
    p.disc(G, (x0-2.65, y0+1.6, z0+1.9), "x", 0.55, 0.3, 10, GOLD_D, 0.05)
    p.bar(G, (x0-2.85, y0+1.6, z0+1.9), (x0-2.85, y0+0.4, z0+1.0), 0.28, 0.28, GOLD_D)
    p.box("Keys_S4", (x0-3.1, y0+0.4, z0+1.0), (0.55, 0.55, 0.55), rgb("#E8463A"), 0.15)
    # (the drawer: a tray of notes and coins, shut; the screens slide it toward -z at a sale)
    D = "Drawer_M4"; dx, dy, dz = SELL_DRAWER
    p.box(D, (dx, dy, dz+1.3), (4.4, 0.16, 2.6), GOLD_D, 0.0)
    for s in (-1, 1): p.box(D, (dx+s*2.12, dy+0.35, dz+1.3), (0.16, 0.7, 2.6), GOLD_D, 0.0)
    p.box(D, (dx, dy+0.4, dz-0.08), (4.6, 0.95, 0.3), GOLD_L, 0.08, top=GOLD_L, bot=GOLD)
    p.ball(D, (dx, dy+0.4, dz-0.3), 0.22, 8, 4, MONEY_D)
    for i in range(3):
        p.box(D, (dx-1.4+i*1.4, dy+0.3, dz+1.0), (1.2, 0.3, 1.5), BILL if i != 1 else BILL_L, 0.0, skip=("y-",))
    p.disc(D, (dx+0.7, dy+0.26, dz+2.1), "y", 0.4, 0.2, 8, GOLD_L)

def _scale(p):
    """a brass balance on the counter's left (as you face it), tipped by the coins in one pan; cash in the other"""
    x0, y0, z0 = 7.5, 5.4, 1.5
    G = "Scale_M4"
    p.box("Wood_S4", (x0, y0+0.25, z0), (3.4, 0.5, 2.0), WOOD_D, 0.1, top=WOOD)
    p.bar(G, (x0, y0+0.5, z0), (x0, y0+4.3, z0), 0.36, 0.36, GOLD_D)
    p.ball(G, (x0, y0+4.55, z0), 0.34, 8, 4, GOLD_L)
    a, b = (x0+1.95, y0+3.75, z0), (x0-1.95, y0+4.45, z0)
    p.bar(G, a, b, 0.3, 0.3, GOLD)
    for (ex, ey, ez), drop in ((a, 2.1), (b, 1.3)):
        py = ey-drop
        for s in (-1, 1): p.bar(G, (ex, ey, ez), (ex+s*0.75, py+0.15, ez), 0.08, 0.08, GOLD_D)
        p.lathe(G, [(0.0, py-0.15), (0.5, py-0.14), (0.95, py+0.12), (0.9, py+0.2), (0.0, py+0.02)], 12, GOLD,
                c=(ex, 0, ez), cap0=False, cap1=False, colf=lambda kk, i: [GOLD_D, GOLD, GOLD_L, GOLD_L, GOLD][i])
    # (coins in the low pan, a note in the high one)
    lx, ly = a[0], a[1]-2.1+0.05
    for i in range(3): p.disc("Coins_M4", (lx, ly+0.06+i*0.13, z0), "y", 0.52-0.04*i, 0.12, 8, GOLD_L if i % 2 else GOLD)
    _cash(p, "Cash_S4", (b[0], b[1]-1.3+0.06, z0), 0.4)

@piece
def shop_sell():
    """the SELL shop: a market stall 32 wide and 19 deep (its crates out to x 21), its counter's front at z 0 facing -z"""
    p = Piece("shop_sell"); r = R(402)
    # the deck, a step at its front
    p.box("Deck_S2", (0, SELL_DECK/2, 8.5), (32, SELL_DECK, 19), DECK, 0.15, top=rgb("#CF9157"), bot=DECK_D, skip=("y-",))
    for i in range(7):
        p.box("Deck_S2", (-14.25+i*4.75, SELL_DECK+0.02, 8.5), (0.18, 0.04, 18.6), DECK_D, 0.0, skip=("y-",))
    # the back wall: green planks, a cream band and gold trim along its top
    p.box("Wall_S2", (0, 10.3, 17.4), (32, 18.6, 1.2), MONEY, 0.2, top=MONEY_L, bot=MONEY_D)
    p.box("Wall_S2", (0, 12.6, 16.75), (30, 1.2, 0.2), CREAM, 0.0)
    p.box("Trim_M4", (0, 19.6, 17.4), (32.6, 0.6, 1.5), GOLD, 0.12)
    # its two shelves of stock (money bags, cash, coins), each on two gold brackets
    for y in (7.6, 11.4):
        p.box("Shelf_S4", (0, y, 15.6), (27, 0.4, 2.4), WOOD, 0.08, top=WOOD_L, bot=WOOD_D)
        for s in (-1, 1): p.bar("Trim_M4", (s*11, y-0.2, 16.7), (s*11, y-1.3, 16.7), 0.3, 0.3, GOLD_D)
    for x, y, k, yaw in ((-11.0, 7.8, 0.62, 0.3), (-7.6, 7.8, 0.72, -0.2), (11.2, 7.8, 0.66, 0.1), (-10.4, 11.6, 0.56, -0.4),
                         (10.2, 11.6, 0.6, 0.5), (6.6, 11.6, 0.5, -0.1)):
        _bag(p, "Bag_S4", (x, y, 15.6), k, yaw, mark=False)
    for x, y, n in ((7.4, 7.8, 3), (-6.2, 11.6, 2), (3.0, 11.6, 2)):
        for i in range(n): _cash(p, "Cash_S4", (x+(i % 2)*0.25, y+i*0.42, 15.4), 0.1*(i % 2))
    for x, y in ((3.4, 7.8), (-1.4, 11.6)):
        _coin_pile(p, "Coins_M4", (x, y, 15.5), 0.6)
    # the low side walls (counter high) and the posts: striped gold and green
    for s in (-1, 1):
        p.box("Wall_S2", (s*15.4, 3.4, 10.0), (1.2, 4.8, 14.2), WOOD, 0.15, top=WOOD_L, bot=WOOD_D)
        p.box("Wall_S2", (s*15.4, 6.0, 10.0), (1.6, 0.5, 14.6), MONEY, 0.1, top=MONEY_L)
        for zz in (1.4, 16.4):
            top = 15.6+(20.2-15.6)*(zz+2.6)/(18.1+2.6)-0.1     # (up to the awning over it)
            for k in range(7):
                y0, y1 = SELL_DECK+k*(top-SELL_DECK)/7, SELL_DECK+(k+1)*(top-SELL_DECK)/7
                c = GOLD if k % 2 == 0 else MONEY
                p.box("Post_S4", (s*15.4, (y0+y1)/2, zz), (1.3, y1-y0, 1.3), c, 0.0, top=mix(c, WHITE, 0.15), bot=dark(c, 0.85),
                      skip=(("y-",) if k == 0 else ()))
    # the counter: a wooden top, a green front with gold trim, a big gold coin on its front
    p.box("Counter_S2", (0, 3.0, 1.6), (24, 4.0, 3.2), MONEY, 0.2, top=MONEY_L, bot=MONEY_D)
    p.box("Deck_S2", (0, (SELL_DECK+SELL_KEEPER[1])/2, 8.6), (20, SELL_KEEPER[1]-SELL_DECK, 10.0), DECK, 0.1, top=rgb("#CF9157"), bot=DECK_D, skip=("y-",))
    p.box("Counter_S4", (0, 5.15, 1.5), (25.2, 0.5, 3.8), WOOD, 0.12, top=WOOD_L, bot=WOOD_D)
    p.box("Trim_M4", (0, 4.6, -0.08), (24.2, 0.35, 0.22), GOLD, 0.04)
    p.box("Trim_M4", (0, 1.4, -0.08), (24.2, 0.35, 0.22), GOLD, 0.04)
    for x in (-8.0, 8.0):
        p.box("Counter_S4", (x, 3.0, -0.12), (5.2, 2.4, 0.2), MONEY_D, 0.05)
    p.disc("Trim_M4", (0, 3.0, -0.18), "z", 1.5, 0.3, 14, GOLD, 0.06)
    p.pixels("Trim_M4", DOLLAR, 0.26, (0, 3.0, -0.32), 0.14, GOLD_L)
    _register(p)
    _scale(p)
    # (on the counter, in front of the shopkeeper: a few stacks of cash and a pile of coins)
    for x, n in ((-4.1, 3), (-4.3, 2)):
        for i in range(n): _cash(p, "Cash_S4", (x, 5.4+i*0.42, 0.75 if n == 3 else 2.0), 0.15*(1 if i % 2 else -1))
    _coin_pile(p, "Coins_M4", (4.3, 5.4, 1.1), 0.62)
    # the awning: green and cream stripes sloping out over the front, gold along its edge, a scalloped valance
    n = 10; ya, za, yb, zb = 20.2, 18.1, 15.6, -2.6
    for k in range(n):
        x0 = -17+34*k/n; x1 = -17+34*(k+1)/n; c = MONEY if k % 2 == 0 else CREAM
        p.add("Awning_S2", [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)][::-1], [c, c, dark(c, 0.86), dark(c, 0.86)][::-1])
        p.add("Awning_S2", [(x0, ya-0.3, za), (x1, ya-0.3, za), (x1, yb-0.3, zb), (x0, yb-0.3, zb)], [dark(c, 0.55)]*4)
        p.hull("Awning_S2", [(x0, yb, zb), (x1, yb, zb), ((x0+x1)/2, yb-1.7, zb-0.05), (x0, yb, zb-0.22), (x1, yb, zb-0.22),
                             ((x0+x1)/2, yb-1.7, zb-0.27)], lambda q, nn, c=c: c)
    for s in (-1, 1):
        p.add("Awning_S2", [(s*17, ya, za), (s*17, yb, zb), (s*17, yb-0.3, zb), (s*17, ya-0.3, za)][::(1 if s > 0 else -1)], [MONEY_D]*4)
    p.bar("Trim_M4", (-17.2, yb+0.05, zb-0.1), (17.2, yb+0.05, zb-0.1), 0.45, 0.45, GOLD)
    # string lights along the valance
    for i in range(12):
        if i in (0, 11): continue
        x = -15.4+i*2.8
        p.ball("Bulb_N", (x, yb-2.05+0.18*math.cos(i*1.7), zb-0.3), 0.3, 6, 4, GOLD_L if i % 2 else CREAM)
    for i in range(11):
        xa = -15.4+i*2.8
        p.bar("Wire_S4", (xa, yb-1.85+0.18*math.cos(i*1.7), zb-0.3), (xa+2.8, yb-1.85+0.18*math.cos((i+1)*1.7), zb-0.3), 0.08, 0.08, rgb("#2E3A2A"))
    # the marquee for SELL: a wooden board in a gold frame standing on the awning's front edge, a coin at each end
    sx, sy, sz = SELL_SIGN; sw, sh = SELL_SIGN_SIZE
    p.box("Sign_S4", (sx, sy, sz+0.55), (sw+1.0, sh+1.0, 0.7), WOOD_D, 0.1)
    for (x0, x1, y0, y1) in ((-sw/2-0.9, sw/2+0.9, sh/2, sh/2+0.9), (-sw/2-0.9, sw/2+0.9, -sh/2-0.9, -sh/2), (-sw/2-0.9, -sw/2, -sh/2, sh/2),
                             (sw/2, sw/2+0.9, -sh/2, sh/2)):
        p.box("Trim_M4", (sx+(x0+x1)/2, sy+(y0+y1)/2, sz+0.25), (x1-x0, y1-y0, 0.7), GOLD, 0.1, top=GOLD_L, bot=GOLD_D)
    for s in (-1, 1):
        p.disc("Trim_M4", (sx+s*(sw/2+2.0), sy, sz+0.3), "z", 2.05, 0.6, 14, GOLD, 0.1)
        p.pixels("Trim_M4", DOLLAR, 0.3, (sx+s*(sw/2+2.0), sy, sz-0.02), 0.16, GOLD_L)
        p.bar("Post_S4", (s*7.5, yb, sz+1.2), (s*7.5, sy-sh/2-0.5, sz+1.2), 0.6, 0.6, WOOD_D)
    # the big coin over the marquee (its own group: the screens turn it slowly), on a short gold stand
    cx, cy, cz = SELL_COIN
    p.box("Trim_M4", (cx, sy+sh/2+1.15, cz), (1.6, 0.5, 1.0), GOLD_D, 0.1)
    p.bar("Trim_M4", (cx, sy+sh/2+1.3, cz), (cx, cy-2.3, cz), 0.5, 0.5, GOLD_D)
    p.disc("TopCoin_M4", (cx, cy, cz), "z", 2.7, 0.7, 18, GOLD, 0.14)
    for k in (1, -1):
        p.push((cx, cy, cz), (0, 0 if k > 0 else math.pi, 0))
        p.torus("TopCoin_M4", (0, 0, -0.36), "z", 2.25, 0.12, 16, 3, GOLD_L)
        p.pixels("TopCoin_M4", DOLLAR, 0.42, (0, 0, -0.34), 0.16, GOLD_L)
        p.pop()
    # out in front, by the posts: a money bag and a pile of coins on the deck's corners
    _bag(p, "Bag_S4", (13.3, SELL_DECK, -0.2), 0.78, -0.4)
    _coin_pile(p, "Coins_M4", (-13.2, SELL_DECK, -0.1), 0.85)
    # the empty crates stacked at both sides, with a bag or a pile of coins by them
    for s in (-1, 1):
        _crate(p, "Crate_S4", (s*18.6, 0, 6.0), (4.2, 3.0, 4.2), 0.12*s)
        _crate(p, "Crate_S4", (s*18.7, 0, 11.6), (3.8, 2.8, 3.8), -0.08*s)
    _crate(p, "Crate_S4", (18.4, 3.0, 6.3), (3.6, 2.6, 3.6), -0.22)
    _bag(p, "Bag_S4", (18.4, 0, 1.4), 0.9, 0.5)
    _coin_pile(p, "Coins_M4", (-18.3, 0, 1.6), 0.9)
    _cash(p, "Cash_S4", (-19.0, 0, 15.2), 0.4); _cash(p, "Cash_S4", (-18.9, 0.42, 15.25), 0.2)
    K.shade(p, 2.5, 0.3, 0.06, groups=("Deck_S2", "Wall_S2", "Counter_S2", "Awning_S2", "Shelf_S4", "Crate_S4"))
    return meta(p, kind="shop", sign=list(SELL_SIGN), sign_size=list(SELL_SIGN_SIZE), coin=list(SELL_COIN),
                keeper=list(SELL_KEEPER), drawer=list(SELL_DRAWER), deck=SELL_DECK, solid=[42.0, 17.0, 20.0])

# ---- the shopkeeper: a walrus cashier of this game's own (a block build): tan, a green cashier's visor with a gold
# rim, a green waistcoat with gold buttons and a red bow tie, a cream moustache and two tusks, big dark eyes with two
# shine squares and pink cheeks (bible 9's face), 12 studs tall. Four groups the screens move: KeepBody, KeepHead (about the neck),
# KeepArmL and KeepArmR (each about its shoulder), modelled hanging; the screens lay the flippers on the counter, turn
# the head to the nearest player, wave one flipper when someone walks in and both at a sale. He stands on y = 0,
# facing -z.
WAL, WAL_D, WAL_L = rgb("#C08560"), rgb("#8C5A3A"), rgb("#E0AA82")
MUZ, TUSK, TASH = rgb("#F4D3AC"), rgb("#FFFBEA"), rgb("#FFF0D6")
KEEP_K = 1.15                      # (drawn at this size: everything below is in his own studs at 1)
KEEP_NECK = (0.0, 5.9, 0.2)
KEEP_SHOULDER = (3.2, 5.3, 0.1)    # the right one (his right is +x); the left is its mirror
@piece
def shop_keeper():
    p = Piece("shop_keeper")
    p.push((0, 0, 0), (0, 0, 0), KEEP_K)
    B, H = "KeepBody_S4", "KeepHead_S4"
    # the body: round, a darker base, a green waistcoat over it with a cream shirt front, gold buttons, a red bow tie
    p.box(B, (0, 0.9, 0), (5.4, 1.8, 4.2), WAL_D, 0.5, top=WAL)
    p.box(B, (0, 3.8, 0), (6.4, 4.4, 4.8), WAL, 0.95, top=WAL_L, bot=WAL_D)
    p.box(B, (0, 3.9, 0), (6.6, 2.9, 5.0), MONEY, 0.7, top=MONEY_L, bot=MONEY_D)
    p.box(B, (0, 4.0, -2.45), (0.22, 2.7, 0.14), MONEY_D, 0.0)
    for y in (2.95, 3.75, 4.55):
        for s in (-1, 1): p.box(B, (s*0.55, y, -2.55), (0.42, 0.42, 0.16), GOLD, 0.05, top=GOLD_L)
    p.box(B, (0, 5.62, -2.35), (0.55, 0.55, 0.5), rgb("#C7302A"), 0.08)
    for s in (-1, 1):
        p.hull(B, [(s*0.2, 5.62, -2.3), (s*0.2, 5.62, -2.62), (s*1.25, 6.0, -2.32), (s*1.25, 5.25, -2.32), (s*1.25, 6.0, -2.6),
                   (s*1.25, 5.25, -2.6)], lambda q, n: rgb("#E8463A"))
    # the head (moves about the neck): tan with a light muzzle, a cream moustache, a pink nose, two tusks
    p.box(H, (0, 7.85, 0), (5.2, 3.9, 4.3), WAL, 0.95, top=WAL_L, bot=WAL)
    p.box(H, (0, 6.75, -2.45), (4.0, 1.7, 1.5), MUZ, 0.55, top=rgb("#FFE3C2"), bot=rgb("#E0B88E"))
    for s in (-1, 1):
        p.push((s*0.9, 7.15, -3.1), (0, 0, s*0.18))
        p.box(H, (0, 0, 0), (1.75, 0.78, 0.72), TASH, 0.32, top=rgb("#FFF7E6"), bot=rgb("#D9BF98"))
        p.pop()
        p.push((s*1.0, 6.2, -2.95), (0, 0, s*0.1))
        p.box(H, (0, -0.85, 0), (0.42, 2.1, 0.42), TUSK, 0.15, bot=rgb("#EADFBE"))
        p.pop()
    p.box(H, (0, 7.72, -3.16), (1.0, 0.56, 0.6), rgb("#B4525E"), 0.2, top=rgb("#D0707C"))
    # the face (bible 9: big dark eyes with two shine squares, pink cheeks), brows up: he is pleased to see you
    for s in (-1, 1):
        p.box(H, (s*1.22, 8.7, -2.18), (1.0, 1.15, 0.12), rgb("#1E1B2C"), 0.05)
        p.box(H, (s*1.22-0.18, 8.95, -2.25), (0.32, 0.32, 0.04), WHITE, 0.0)
        p.box(H, (s*1.22+0.22, 8.42, -2.25), (0.17, 0.17, 0.04), WHITE, 0.0)
        p.box(H, (s*2.1, 7.95, -2.17), (0.72, 0.44, 0.1), rgb("#FF9AA8"), 0.04)
        p.push((s*1.22, 9.48, -2.19), (0, 0, -s*0.22))
        p.box(H, (0, 0, 0), (0.95, 0.24, 0.12), WAL_D, 0.04)
        p.pop()
    # the cashier's visor: a green band round the head, its brim out over the eyes with a gold rim
    p.box(H, (0, 9.6, 0.05), (5.45, 0.6, 4.55), MONEY, 0.12, top=MONEY_L, bot=MONEY_D)
    p.hull(H, [(-2.5, 9.36, -2.1), (2.5, 9.36, -2.1), (-2.5, 9.88, -2.1), (2.5, 9.88, -2.1), (-2.0, 9.62, -3.75), (2.0, 9.62, -3.75),
               (-2.0, 9.78, -3.75), (2.0, 9.78, -3.75)], lambda q, n: MONEY_L if n[1] > 0.3 else MONEY_D)
    p.bar(H, (-2.0, 9.7, -3.8), (2.0, 9.7, -3.8), 0.26, 0.26, GOLD)
    # the flippers, hanging from the shoulders: a round upper arm and a broad flat flipper, its face toward -z
    for s, g in ((1, "KeepArmR_S4"), (-1, "KeepArmL_S4")):
        sx, sy, sz = s*KEEP_SHOULDER[0], KEEP_SHOULDER[1], KEEP_SHOULDER[2]
        p.box(g, (sx+s*0.25, sy-1.25, sz), (1.5, 3.0, 1.7), WAL, 0.55, top=WAL_L, bot=WAL_D)
        p.box(g, (sx+s*0.35, sy-3.35, sz-0.1), (2.0, 2.1, 0.7), WAL_D, 0.3, top=WAL)
        for k in (-1, 0, 1): p.box(g, (sx+s*0.35+k*0.62, sy-4.3, sz-0.32), (0.32, 0.4, 0.2), WAL_D, 0.05)
    p.pop()
    K.shade(p, 1.6*KEEP_K, 0.22, 0.0, groups=(B,))
    kk = lambda v: [round(c*KEEP_K, 4) for c in v]
    return meta(p, kind="shop", neck=kk(KEEP_NECK), shoulder_r=kk(KEEP_SHOULDER),
                shoulder_l=kk((-KEEP_SHOULDER[0], KEEP_SHOULDER[1], KEEP_SHOULDER[2])), tall=round(10.6*KEEP_K, 3))

@piece
def hedge():
    """a lobby hedge bay, 8 long, 4 tall"""
    p = Piece("hedge"); r = R(51)
    p.box("Leaf_S2", (0, 2.0, 0), (8.0, 4.0, 3.0), LEAF[0], 0.4, top=GRASS_T, bot=GRASS_B, skip=("y-",))
    for k in range(3):
        x = r.uniform(-3.2, 3.2); y = r.uniform(1.4, 3.2); c = r.choice([PINK, YELLOW, WHITE, rgb("#B07BFF")])
        p.box("Flower_S4", (x, y, -1.55), (0.6, 0.6, 0.2), c, 0.05)
    return meta(p, kind="scenery")

# =========================================================================================================================
# the field and its sides (world studs; a piece is placed by World.luau)
# =========================================================================================================================
@piece
def field_fence():
    """a bay of the white farm fence round the field: 6 long (x 0 to 6), its post at x 0"""
    p = Piece("field_fence")
    p.box("Wood_S2", (0, 1.7, 0), (0.8, 3.4, 0.8), WHITE, 0.1, bot=rgb("#D5DCE6"), skip=("y-",))
    p.hull("Wood_S2", [(-.4, 3.4, -.4), (.4, 3.4, -.4), (.4, 3.4, .4), (-.4, 3.4, .4), (0, 3.9, 0)], lambda q, n: WHITE)
    for y in (1.2, 2.6): p.box("Wood_S2", (3.0, y, 0), (5.2, 0.45, 0.3), WHITE, 0.0, bot=rgb("#D5DCE6"), skip=("x+", "x-"))
    return meta(p, kind="field")

@piece
def hay_wall():
    """the low wall between the chute mouths: hay bales 9 long, 8 tall, 3 deep (config field: 8 tall)"""
    p = Piece("hay_wall"); r = R(61)
    for row in range(3):
        off = 1.5 if row % 2 else 0.0
        xs = [-4.5+off+3*k for k in range(4)]
        for x in xs:
            x0, x1 = max(-4.5, x), min(4.5, x+3.0)
            if x1-x0 < 0.4: continue
            c = jitter(HAY, 0.06, r); y = 0.0+row*2.67
            p.box("Hay_S4", ((x0+x1)/2, y+1.3, 0), (x1-x0-0.06, 2.6, 3.0), c, 0.18, top=HAY_L, bot=HAY_D, skip=("y-",) if row == 0 else ())
            for t in (0.3, 0.7):
                xx = x0+(x1-x0)*t
                if x1-x0 > 1.5: p.box("Twine_S4", (xx, y+1.3, 0), (0.2, 2.65, 3.06), rgb("#B5702E"), 0.0, skip=("y-", "y+"))
    return meta(p, kind="field")

def hoop(name, stripe, rim):
    """a chute mouth: a striped hoop round the pipe's end (the pipe is 40 across: config field.mouth_across), its middle
    20 up, at the field's front edge, the field side toward -z"""
    p = Piece(name); n = 28; RI, RO = 21.0, 24.5
    p.push((0, 20, 0), (TAU/4, 0, 0))
    p.lathe("Hoop_S2", [(RO, -1.6), (RO, 1.6), (RI, 1.6), (RI-0.3, -1.6), (RO, -1.6)], n, WHITE, cap0=False, cap1=False,
            colf=lambda k, i: (stripe if (k//2) % 2 == 0 else WHITE) if i in (0, 1) else (dark(stripe if (k//2) % 2 == 0 else WHITE, 0.8)))
    p.lathe("Hoop_S2", [(RO+0.6, -2.4), (RO+0.6, -1.6), (RO-0.5, -1.6), (RO-0.5, -2.4), (RO+0.6, -2.4)], n, rim, cap0=False, cap1=False,
            colf=lambda k, i: rim if i != 2 else dark(rim, 0.8))
    p.pop()
    K.shade(p, 3.0, 0.2, 0.0)
    return meta(p, kind="field")
@piece
def mouth(): return hoop("mouth", RED, YELLOW)

def cliff_tile(name, rocks, lip, seed):
    """a tile of the cliff under a field's front: 24 wide, 48 tall (config field.cliff), rock courses and a grass lip;
    its face toward -z. Its rocks are unbevelled (step 6: 1144 triangles a tile bevelled, 18 tiles across the lobby)"""
    p = Piece(name); r = R(seed); W2 = 12.0; H = 48.0
    y = 0.0
    courses = [7.0, 8.5, 7.5, 8.0, 7.0, 7.0]
    for ci, h in enumerate(courses):
        x = -W2; k = 0
        while x < W2-0.01:
            w = min(W2-x, r.uniform(5.0, 9.5)) if W2-x > 10 else W2-x
            c = jitter(r.choice(rocks), 0.05, r); out = r.uniform(0.0, 0.7)
            p.box("Rock_S2", (x+w/2, y+h/2, -out/2), (w-0.08, h-0.08, 2.0+out), c, 0, top=mix(c, WHITE, 0.18), bot=dark(c, 0.78), skip=("z+",))
            x += w; k += 1
        y += h
    gt, gm, gb = lip
    p.box("Grass_S2", (0, H-1.0, -0.6), (2*W2, 2.4, 3.6), gm, 0.3, top=gt, bot=gb, skip=("z+",))
    for k in range(5):
        x = r.uniform(-W2+1, W2-1); p.box("Grass_S2", (x, H-2.6, -2.0), (r.uniform(1.5, 3.5), 1.6, 0.8), gb, 0.2)
    return meta(p, kind="field")
@piece
def cliff(): return cliff_tile("cliff", ROCK, (GRASS_T, GRASS_M, GRASS_B), 71)

def tree(seed, h, rx, ry, cols=LEAF, apples=False):
    p = Piece("tree"); r = R(seed)
    p.lathe("Trunk_S2", [(1.3, 0), (1.0, h*0.45), (0.8, h*0.62)], 7, WOOD, cap0=False, colf=lambda k, i: [WOOD_D, WOOD, WOOD_L][i])
    cell = 1.2; cy = h*0.62+ry*cell*0.7
    s = K.blob(rx, ry, rx, seed, bump=0.22, freq=0.32)
    K.voxels(p, "Leaf_S2", s, canopy(cy-ry*cell, cy+ry*cell, seed, cols), cell=cell, origin=(0, cy, 0))
    if apples:
        for k in range(9):
            a = r.uniform(0, TAU); yy = cy+r.uniform(-0.5, 0.6)*ry*cell; rr = rx*cell*0.98*math.sqrt(max(0.15, 1-((yy-cy)/(ry*cell))**2))
            p.box("Fruit_S4", (math.cos(a)*rr, yy, math.sin(a)*rr), (0.9, 0.9, 0.9), RED, 0.15)
    return meta(p, kind="scenery")
@piece
def tree_a(): return tree(11, 9.0, 4.2, 3.4)
@piece
def tree_b(): return tree(12, 8.0, 3.6, 3.0, apples=True)
@piece
def tree_c(): return tree(13, 12.0, 3.0, 4.6, cols=[rgb("#3FAE4A"), rgb("#2E8F40"), rgb("#55C455")])
@piece
def bush():
    p = Piece("bush"); s = K.blob(2.6, 1.8, 2.4, 21, bump=0.25, freq=0.4, flat=-1)
    K.voxels(p, "Leaf_S2", s, canopy(0, 3.6, 21), cell=1.0, origin=(0, 1.1, 0))
    return meta(p, kind="scenery")
@piece
def hay_bale():
    p = Piece("hay_bale")
    p.box("Hay_S4", (0, 1.3, 0), (3.2, 2.6, 2.4), HAY, 0.22, top=HAY_L, bot=HAY_D, skip=("y-",))
    for x in (-0.8, 0.8): p.box("Twine_S4", (x, 1.3, 0), (0.22, 2.66, 2.46), rgb("#B5702E"), 0.0, skip=("y-",))
    return meta(p, kind="scenery")
@piece
def prop_bale():
    """the field's roll-up prop (BIBLE.md 5.1's hay bales): hay_bale closed on every side, its middle at the origin,
    because it tumbles on a ball and every face shows. Scaled by code to RunRules.HEIGHT.prop (2.6 tall here)."""
    p = Piece("prop_bale")
    p.box("Hay_S4", (0, 0, 0), (3.2, 2.6, 2.4), HAY, 0.22, top=HAY_L, bot=HAY_D)
    for x in (-0.8, 0.8): p.box("Twine_S4", (x, 0, 0), (0.22, 2.66, 2.46), rgb("#B5702E"), 0.0)
    return meta(p, kind="prop")
@piece
def hay_stack():
    p = Piece("hay_stack"); r = R(81)
    for row, n in enumerate((3, 2, 1)):
        for k in range(n):
            x = (k-(n-1)/2)*3.3; y = row*2.6; c = jitter(HAY, 0.06, r)
            p.box("Hay_S4", (x, y+1.3, 0), (3.2, 2.6, 2.4), c, 0.22, top=HAY_L, bot=HAY_D, skip=("y-",) if row == 0 else ())
            for xx in (-0.8, 0.8): p.box("Twine_S4", (x+xx, y+1.3, 0), (0.22, 2.66, 2.46), rgb("#B5702E"), 0.0, skip=("y-", "y+"))
    return meta(p, kind="scenery")
@piece
def sunflowers():
    p = Piece("sunflowers"); r = R(91)
    for k in range(7):
        x, z = r.uniform(-4, 4), r.uniform(-2.5, 2.5); h = r.uniform(4.5, 6.5)
        p.box("Stem_S4", (x, h/2, z), (0.35, h, 0.35), rgb("#3BA845"), 0.0, skip=("y-",))
        p.box("Stem_S4", (x+0.5, h*0.45, z), (1.0, 0.18, 0.6), rgb("#4CC24A"), 0.05)
        p.push((x, h, z), (-0.35, r.uniform(-0.6, 0.6), 0))
        for a in range(8):
            ang = TAU*a/8; p.box("Petal_S4", (math.cos(ang)*0.95, math.sin(ang)*0.95, 0), (0.85, 0.85, 0.18), YELLOW, 0.1)
        p.box("Petal_S4", (0, 0, -0.12), (1.2, 1.2, 0.3), rgb("#7A4A1E"), 0.15)
        p.pop()
    return meta(p, kind="scenery")
@piece
def pumpkins():
    p = Piece("pumpkins"); r = R(101)
    for k in range(5):
        x, z = r.uniform(-4, 4), r.uniform(-3, 3); s = r.uniform(0.8, 1.3)
        p.lathe("Pumpkin_S4", [(0, 0), (1.3*s, 0.25*s), (1.6*s, 1.0*s), (1.2*s, 1.8*s), (0.0, 1.95*s)], 10, ORANGE, c=(x, 0, z), cap0=False, cap1=False,
                colf=lambda kk, i: (ORANGE if kk % 2 == 0 else rgb("#F07514")) if i not in (0, 4) else dark(ORANGE, 0.7))
        p.box("Stem_S4", (x, 2.1*s, z), (0.35, 0.6, 0.35), rgb("#3BA845"), 0.05)
    for k in range(6):
        x, z = r.uniform(-4.5, 4.5), r.uniform(-3.5, 3.5); p.box("Leaf_S4", (x, 0.15, z), (1.8, 0.3, 1.4), LEAF[1], 0.1)
    return meta(p, kind="scenery")
@piece
def barn():
    """the red barn behind the field's back fence: 40 wide, 26 deep, 30 tall, its doors toward -z"""
    p = Piece("barn"); W2, D2 = 20.0, 13.0
    p.box("Barn_S2", (0, 8.5, 0), (2*W2, 17, 2*D2), BARN, 0.3, bot=BARN_D)
    # the gambrel roof, front and back
    prof = [(-W2-1.2, 16.5), (-W2*0.62, 25.0), (0, 30.0), (W2*0.62, 25.0), (W2+1.2, 16.5)]
    for z0, z1 in ((-D2-1.2, D2+1.2),):
        for (xa, ya), (xb, yb) in zip(prof, prof[1:]):
            c = rgb("#6E7A8C") if True else BARN
            p.add("Roof_S2", [(xa, ya, z1), (xb, yb, z1), (xb, yb, z0), (xa, ya, z0)], [c, mix(c, WHITE, 0.2), mix(c, WHITE, 0.2), c])
    for z, sg in ((-D2, -1), (D2, 1)):
        pts = [(-W2, 17.0), (-W2*0.6, 24.6), (0, 29.4), (W2*0.6, 24.6), (W2, 17.0)]
        for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
            q = [(xa, 17.0, z), (xb, 17.0, z), (xb, yb, z), (xa, ya, z)]
            p.add("Barn_S2", q if sg > 0 else q[::-1], BARN)
    # white trim and the doors with their X
    for s in (-1, 1): p.box("Trim_S2", (s*(W2-0.4), 8.5, -D2-0.3), (1.0, 17.2, 0.8), WHITE, 0.1)
    p.box("Trim_S2", (0, 16.8, -D2-0.3), (2*W2, 0.9, 0.8), WHITE, 0.1)
    p.box("Door_S2", (0, 6.0, -D2-0.25), (14, 12, 0.6), BARN_D, 0.1)
    for x0 in (-7, 0):
        p.bar("Trim_S2", (x0+0.3, 0.3, -D2-0.65), (x0+6.7, 11.7, -D2-0.65), 0.7, 0.3, WHITE)
        p.bar("Trim_S2", (x0+6.7, 0.3, -D2-0.66), (x0+0.3, 11.7, -D2-0.66), 0.7, 0.3, WHITE)
        for (a, b) in (((x0, 0), (x0, 12)), ((x0+7, 0), (x0+7, 12)), ((x0, 12), (x0+7, 12))):
            p.bar("Trim_S2", (a[0], a[1], -D2-0.7), (b[0], b[1], -D2-0.7), 0.7, 0.35, WHITE)
    p.box("Door_S2", (0, 21.5, -D2-0.25), (5, 5, 0.6), BARN_D, 0.1)
    p.box("Trim_S2", (0, 21.5, -D2-0.5), (5.8, 5.8, 0.25), WHITE, 0.0, skip=("z+",))
    K.shade(p, 3.0, 0.2, 0.05, groups=("Barn_S2",))
    return meta(p, kind="scenery")
@piece
def silo():
    p = Piece("silo")
    p.lathe("Silo_S2", [(4.2, 0), (4.2, 24), (4.25, 24.2)], 14, rgb("#D9DDE6"), cap0=False, cap1=False, colf=lambda k, i: [rgb("#B9BFCC"), rgb("#EEF1F6"), rgb("#EEF1F6")][i])
    for y in (6, 12, 18): p.lathe("Band_S2", [(4.35, y-0.3), (4.35, y+0.3)], 14, BARN, cap0=False, cap1=False)
    p.lathe("Dome_M4", [(4.5, 24.0), (4.0, 26.5), (2.6, 28.4), (0.0, 29.3)], 14, rgb("#C9CED8"), cap0=True, cap1=False)
    return meta(p, kind="scenery")
@piece
def windmill():
    p = Piece("windmill")
    p.lathe("Mill_S2", [(4.0, 0), (2.6, 16), (2.4, 16.5)], 8, WHITE, cap0=False, cap1=False, colf=lambda k, i: [rgb("#D5DCE6"), WHITE, WHITE][i])
    p.lathe("Mill_S2", [(3.0, 16.0), (0.0, 20.5)], 8, BARN, cap0=True, cap1=False)
    p.push((0, 16.8, -3.0))
    for k in range(4):
        a = TAU*k/4+0.4
        p.push((0, 0, 0), (0, 0, a)); p.box("Blade_S2", (0, 5.6, 0), (2.2, 9.0, 0.3), rgb("#FFF1D0"), 0.05); p.box("Blade_S2", (0, 3.0, 0.1), (0.45, 6.4, 0.4), WOOD_D, 0.05); p.pop()
    p.disc("Mill_S2", (0, 0, 0), "z", 0.9, 0.8, 10, BARN, 0.1)
    p.pop()
    p.box("Mill_S2", (0, 2.4, -3.3), (2.4, 4.8, 0.4), WOOD_D, 0.1)
    return meta(p, kind="scenery")
def hill(seed, w, h):
    p = Piece("hill"); r = R(seed); n = 12
    prof = [(w*1.0, 0), (w*0.92, h*0.28), (w*0.72, h*0.62), (w*0.42, h*0.9), (0.0, h)]
    p.lathe("Hill_S1", prof, n, GRASS_M, cap0=False, cap1=False, colf=lambda k, i: jitter(mix(GRASS_B, GRASS_T, i/4), 0.04, R(seed*31+k*7+i)), phase=r.uniform(0, 1))
    return meta(p, kind="scenery")
@piece
def hill_a(): return hill(1, 40.0, 26.0)
@piece
def hill_b(): return hill(2, 55.0, 34.0)
@piece
def rock():
    p = Piece("rock"); r = R(111)
    s = K.blob(2.2, 1.4, 1.8, 111, bump=0.2, freq=0.5, flat=-1)
    K.voxels(p, "Rock_S2", s, lambda x, y, z, n: mix(ROCK[3], ROCK[2], max(0, min(1, (y+0.5)/3))), cell=0.9, origin=(0, 0.9, 0))
    return meta(p, kind="scenery")
@piece
def flower_bed():
    p = Piece("flower_bed"); r = R(121)
    p.box("Soil_S2", (0, 0.4, 0), (8.0, 0.8, 4.0), rgb("#8A5A2E"), 0.2, top=rgb("#A86E3A"), skip=("y-",))
    for k in range(14):
        x, z = r.uniform(-3.4, 3.4), r.uniform(-1.5, 1.5); c = r.choice([PINK, YELLOW, WHITE, RED, rgb("#B07BFF")]); h = r.uniform(1.0, 1.8)
        p.box("Stem_S4", (x, 0.8+h/2, z), (0.2, h, 0.2), rgb("#3BA845"), 0.0, skip=("y-",)); p.box("Flower_S4", (x, 0.8+h+0.25, z), (0.7, 0.5, 0.7), c, 0.12)
    return meta(p, kind="scenery")

# ---- the pipes: built along Shared/PlotRules' curves (art/world/curves.py), in world studs -------------------------------
class Tube:
    """a pipe's solid for cutting another pipe's skins (build step 22b): its axis (points), its outside and inside radius.
    A point counts as in it only between its two ends (the tube stops flat at each end)."""
    def __init__(s, pts, ro, ri):
        s.P = [Vector(q) for q in pts]; s.ro, s.ri = ro, ri
        s.lo = Vector([min(q[k] for q in s.P)-ro-2 for k in range(3)]); s.hi = Vector([max(q[k] for q in s.P)+ro+2 for k in range(3)])
    def dist(s, q):
        if any(q[k] < s.lo[k] or q[k] > s.hi[k] for k in range(3)): return None
        best = None; n = len(s.P)-1
        for i in range(n):
            a = s.P[i]; d = s.P[i+1]-a; t = (q-a).dot(d)/max(d.length_squared, 1e-9)
            if (t < 0 and i == 0) or (t > 1 and i == n-1): continue
            t = min(1.0, max(0.0, t)); dd = (q-(a+d*t)).length
            if best is None or dd < best: best = dd
        return best
    def field(s, outer):
        r = s.ro if outer else s.ri
        def f(q):
            d = s.dist(q); return 1e9 if d is None else d-r
        return f

def _clip(poly, cols, f):
    """the part of a face where f >= 0 (outside the other pipe), cut on the other pipe's surface"""
    vals = [f(q) for q in poly]
    if min(vals) >= 0: return poly, cols
    if max(vals) < 0: return None, None
    out, oc, n = [], [], len(poly)
    for i in range(n):
        a, b, fa, fb, ca, cb = poly[i], poly[(i+1) % n], vals[i], vals[(i+1) % n], cols[i], cols[(i+1) % n]
        if fa >= 0: out.append(a); oc.append(ca)
        if (fa >= 0) != (fb >= 0):
            lo, hi = 0.0, 1.0
            for _ in range(14):
                m = (lo+hi)/2
                if (f(a.lerp(b, m)) >= 0) == (fa >= 0): lo = m
                else: hi = m
            t = (lo+hi)/2; out.append(a.lerp(b, t)); oc.append(mix(ca, cb, t))
    return (out, oc) if len(out) >= 3 else (None, None)

def _cut_face(p, g, quad, col, fields, sub=2):
    """add a skin quad, cut by the other pipes (fields): a quad near a cut is split sub x sub first, so the cut follows
    the other pipe's round surface"""
    Q = [Vector(q) for q in quad]; C4 = [col]*4 if not isinstance(col[0], (tuple, list)) else list(col)
    near = []
    for f in fields:
        v = [f(q) for q in Q]
        if max(v) < -0.6: return          # wholly inside the other pipe: gone
        if min(v) < 0.6: near.append(f)   # across its surface: cut
    if not near: p.add(g, quad, col); return
    def bil(u, v, L):
        return L[0]*(1-u)*(1-v)+L[1]*u*(1-v)+L[2]*u*v+L[3]*(1-u)*v
    parts = []
    k = sub
    for i in range(k):
        for j in range(k):
            us, vs = (i/k, (i+1)/k), (j/k, (j+1)/k)
            corners = [(us[0], vs[0]), (us[1], vs[0]), (us[1], vs[1]), (us[0], vs[1])]
            pts = [bil(u, v, Q) for u, v in corners]
            cs = [tuple(bil(u, v, [Vector(c) for c in C4])) for u, v in corners]
            parts.append((pts, cs))
    for pts, cs in parts:
        for f in near:
            pts, cs = _clip(pts, cs, f)
            if pts is None: break
        if pts is not None: p.add(g, [tuple(q) for q in pts], cs)

def _rings_at(pts):
    """the pipe's frames, with each point's distance along it"""
    fr = C.frames(pts); L = [0.0]
    for i in range(1, len(pts)): L.append(L[-1]+(Vector(pts[i])-Vector(pts[i-1])).length)
    return fr, L

def _frame_at(fr, L, s):
    """centre, tangent, u, v at s studs along"""
    s = max(0.0, min(L[-1], s)); i = 0
    while i < len(L)-2 and L[i+1] < s: i += 1
    k = (s-L[i])/max(L[i+1]-L[i], 1e-9); c0, t0, u0, v0 = fr[i]; c1, t1, u1, v1 = fr[i+1]
    t = t0.lerp(t1, k).normalized(); u = u0.lerp(u1, k); u = (u-t*u.dot(t)).normalized()
    return Vector(c0).lerp(Vector(c1), k), t, u, t.cross(u).normalized()

def _collar(p, fr, L, ro, main, toward, n=32):
    """a yellow collar round a pipe where it meets the main pipe (on the seam, just outside it): toward is +1 when the
    pipe runs into the main pipe (a mouth), -1 when it leaves it (a plot's pipe)"""
    f = main.field(True); ring = []
    for k in range(n):
        a = TAU*k/n
        def q(s):
            c, t, u, v = _frame_at(fr, L, s); return c+(u*math.cos(a)+v*math.sin(a))*ro
        lo, hi = 0.0, L[-1]
        if toward > 0:   # outside at 0, inside at the end
            for _ in range(30):
                m = (lo+hi)/2
                if f(q(m)) >= 0: lo = m
                else: hi = m
            s1 = lo; s0 = s1-1.5
        else:            # inside at 0, outside further on
            for _ in range(30):
                m = (lo+hi)/2
                if f(q(m)) < 0: lo = m
                else: hi = m
            s0 = hi; s1 = s0+1.5
        def P(s, r):
            c, t, u, v = _frame_at(fr, L, s); return tuple(c+(u*math.cos(a)+v*math.sin(a))*r)
        ring.append((P(s0, ro-0.05), P(s0, ro+0.9), P(s1, ro+0.9), P(s1, ro-0.05)))
    for k in range(n):
        A, B = ring[k], ring[(k+1) % n]
        p.add("Rib_S2", [A[1], A[2], B[2], B[1]][::-1], YELLOW)
        p.add("Rib_S2", [A[0], A[1], B[1], B[0]][::-1], dark(YELLOW, 0.8))
        p.add("Rib_S2", [A[3], A[2], B[2], B[3]], dark(YELLOW, 0.8))

def pipe(name, pts, ro=None, ri=None, cuts=(), main=None, toward=0, n=14, rib_clip=False):
    """a ribbed toy tube along these points: 42 across outside (the ball's way is 40: config field.mouth_across), inside
    and out, a yellow rib every 12 studs (6 in the first build: step 6 halved them for the triangle budget).
    (build step 22b) cuts: the other pipes it meets, which cut its outside skin with their outside and its inside skin
    with their inside, so the two meet as a real joint with no pipe passing through another's inside; main: the pipe
    it joins, where it gets a collar (toward: see _collar); rib_clip: its ribs are cut at a joint (the collector's)
    instead of left out (a branch leaves out a rib that would cross the joint)."""
    p = Piece(name); ro = C.R+1.0 if ro is None else ro; ri = C.R+0.2 if ri is None else ri
    frames = C.frames(pts)
    body, inner, rib = ORANGE, dark(ORANGE, 0.55), YELLOW
    fo = [t.field(True) for t in cuts]; fi = [t.field(False) for t in cuts]
    def ring(c, t, u, v, rad):
        return [tuple(Vector(c)+(u*math.cos(TAU*k/n)+v*math.sin(TAU*k/n))*rad) for k in range(n)]
    L = 0.0; next_rib = 6.0
    for s in range(len(pts)-1):
        c0, t0, u0, v0 = frames[s]; c1, t1, u1, v1 = frames[s+1]
        A, B = ring(c0, t0, u0, v0, ro), ring(c1, t1, u1, v1, ro)
        Ai, Bi = ring(c0, t0, u0, v0, ri), ring(c1, t1, u1, v1, ri)
        for k in range(n):
            k1 = (k+1) % n
            _cut_face(p, "Pipe_S1", [A[k], B[k], B[k1], A[k1]][::-1], body, fo)
            _cut_face(p, "Pipe_S1", [Ai[k], Bi[k], Bi[k1], Ai[k1]], inner, fi)
        seg = (Vector(c1)-Vector(c0)).length
        while next_rib <= L+seg:
            f = (next_rib-L)/seg; c = Vector(c0).lerp(Vector(c1), f); t = t0.lerp(t1, f).normalized(); u = u0.lerp(u1, f).normalized(); v = t.cross(u).normalized()
            a, b = c-t*0.6, c+t*0.6
            RA, RB = ring(a, t, u, v, ro+0.9), ring(b, t, u, v, ro+0.9); SA, SB = ring(a, t, u, v, ro-0.05), ring(b, t, u, v, ro-0.05)
            near = any(min(g(Vector(q)) for q in RA+RB) < 1.0 for g in fo)
            next_rib += 12.0
            if near and not rib_clip: continue
            for k in range(n):
                k1 = (k+1) % n
                for quad, col, flip in (([RA[k], RB[k], RB[k1], RA[k1]], rib, True), ([SA[k], RA[k], RA[k1], SA[k1]], dark(rib, 0.8), True),
                                        ([SB[k], RB[k], RB[k1], SB[k1]], dark(rib, 0.8), False)):
                    q = quad[::-1] if flip else quad
                    if near: _cut_face(p, "Rib_S2", q, col, fo, sub=2)
                    else: p.add("Rib_S2", q, col)
        L += seg
    if main is not None:
        fr, LL = _rings_at(pts); _collar(p, fr, LL, ro, main, toward)
    return meta(p, kind="pipe", world=True, ends=[list(pts[0]), list(pts[-1])])

# (build step 22b) the Sunny Farm's chute: the collector level with the mouths, the mouths' necks and the plots' pipes
# joined to it as real joints (each cut where they meet, a collar on the seam). The fields up the hill keep theirs.
_CURVES = C.all_curves()
_COLL = Tube(_CURVES["collector"], C.COLLECTOR_RO, C.COLLECTOR_RI)
_BRANCH = {k: Tube(v, C.R+1.0, C.R+0.2) for k, v in _CURVES.items() if k.startswith(("mouth", "plot"))}
for _name, _pts in _CURVES.items():
    if _name == "collector":
        PIECES["pipe_collector"] = (lambda pt: (lambda: pipe("pipe_collector", pt, C.COLLECTOR_RO, C.COLLECTOR_RI, list(_BRANCH.values()), n=18,
                                                               rib_clip=True)))(_pts)
    elif _name.startswith("mouth"):
        PIECES["pipe_" + _name] = (lambda nm, pt: (lambda: pipe("pipe_" + nm, pt, cuts=[_COLL], main=_COLL, toward=1, n=16)))(_name, _pts)
    elif _name.startswith("plot"):
        PIECES["pipe_" + _name] = (lambda nm, pt: (lambda: pipe("pipe_" + nm, pt, cuts=[_COLL], main=_COLL, toward=-1, n=16)))(_name, _pts)
    else:
        PIECES["pipe_" + _name] = (lambda nm, pt: (lambda: pipe("pipe_" + nm, pt)))(_name, _pts)
@piece
def pipe_caps():
    """the collector's two end caps"""
    p = Piece("pipe_caps"); ro = C.COLLECTOR_RO
    for x, sg in ((C.COLLECTOR_X0, -1), (C.COLLECTOR_X1, 1)):
        p.push((x, C.COLLECTOR_DRAW_Y, C.COLLECTOR_Z), (0, 0, -TAU/4 if sg > 0 else TAU/4))
        p.lathe("Rib_S2", [(ro+1.0, -0.2), (ro+1.0, 1.0), (ro-3.0, 1.6), (0.0, 1.8)], 24, YELLOW, cap0=False, cap1=False,
                colf=lambda k, i: [dark(YELLOW, 0.8), YELLOW, YELLOW, YELLOW][i])
        p.pop()
    return meta(p, kind="pipe", world=True)

# =========================================================================================================================
# the Savanna (build step 11a): its field's edges, its cliff, the land round it and its roll-up prop. World studs,
# placed by World.luau from config/world.json "zones" (field-local: the field's top-front-middle is the origin).
# Its own colours: golden grass, red sandstone, acacia greens (BIBLE.md 4's Savanna).
# =========================================================================================================================
SAV_T, SAV_M, SAV_B = rgb("#F6DA82"), rgb("#E2B95A"), rgb("#B98A3A")
SAND_ROCK = [rgb("#E58E52"), rgb("#CF7443"), rgb("#EEA66C"), rgb("#BA6434")]
ACACIA = [rgb("#8CC63F"), rgb("#6AA832"), rgb("#A9D85A")]
BARK, BARK_D = rgb("#8A5A3C"), rgb("#5E3B26")
CLAY, CLAY_D, CLAY_L = rgb("#C8683A"), rgb("#94462A"), rgb("#E08A56")

@piece
def sav_fence():
    """a bay of the Savanna's fence round its field: rough poles lashed with rope, 6 long (x 0 to 6), its post at x 0"""
    p = Piece("sav_fence")
    p.box("Wood_S2", (0, 1.8, 0), (0.9, 3.6, 0.9), BARK, 0.0, top=rgb("#B07A52"), bot=BARK_D, skip=("y-",))
    p.box("Rope_S4", (0, 2.7, 0), (1.05, 0.35, 1.05), rgb("#E9D3A0"), 0.0, skip=("y-", "y+"))
    for y, w in ((1.3, 0.5), (2.7, 0.45)): p.box("Wood_S2", (3.0, y, 0), (5.2, w, w), rgb("#A06E48"), 0.0, top=rgb("#BE8A5E"), bot=BARK_D, skip=("x+", "x-"))
    return meta(p, kind="field")

@piece
def sav_wall():
    """the low wall between the Savanna's chute mouths: sandstone blocks 9 long, 8 tall, 3 deep (config field: 8 tall)"""
    p = Piece("sav_wall"); r = R(161)
    for row in range(3):
        off = 1.5 if row % 2 else 0.0
        for x in [-4.5+off+3*k for k in range(4)]:
            x0, x1 = max(-4.5, x), min(4.5, x+3.0)
            if x1-x0 < 0.4: continue
            c = jitter(r.choice(SAND_ROCK), 0.05, r); y = row*2.67
            p.box("Rock_S2", ((x0+x1)/2, y+1.33, 0), (x1-x0-0.1, 2.6, 3.0), c, 0.18, top=mix(c, WHITE, 0.2), bot=dark(c, 0.78), skip=("y-",) if row == 0 else ())
    return meta(p, kind="field")

@piece
def sav_mouth(): return hoop("sav_mouth", ORANGE, rgb("#2FB8A6"))

@piece
def sav_cliff(): return cliff_tile("sav_cliff", SAND_ROCK, (SAV_T, SAV_M, SAV_B), 171)

def acacia(seed, h, rx, lean):
    """an acacia: a leaning trunk that forks, under one wide flat canopy"""
    p = Piece("acacia"); r = R(seed)
    top = (lean, h, 0.0)
    p.bar("Trunk_S2", (0, 0, 0), top, 1.5, 1.5, BARK)
    for s in (-1, 1):
        p.bar("Trunk_S2", top, (lean+s*rx*0.45, h+2.2, r.uniform(-1.0, 1.0)), 0.9, 0.9, BARK)
    cell = 1.3; cy = h+3.2
    sh = K.blob(rx, 1.2, rx*0.8, seed, bump=0.25, freq=0.35)
    K.voxels(p, "Leaf_S2", sh, canopy(cy-1.5*cell, cy+1.5*cell, seed, ACACIA), cell=cell, origin=(lean, cy, 0))
    return meta(p, kind="scenery")
@piece
def acacia_a(): return acacia(181, 9.0, 6.5, 1.5)
@piece
def acacia_b(): return acacia(182, 11.0, 5.2, -2.0)

@piece
def baobab():
    """the big baobab behind the Savanna's back fence: a fat bottle trunk and short branches with leaf tufts"""
    p = Piece("baobab"); r = R(191)
    p.lathe("Trunk_S2", [(6.0, 0), (6.6, 4.0), (6.0, 11.0), (4.4, 17.0), (3.2, 19.0)], 12, BARK, cap0=False, cap1=True,
            colf=lambda k, i: [BARK_D, BARK, rgb("#A27250"), BARK, BARK][i])
    for k in range(6):
        a = TAU*k/6+0.3; ex, ez = math.cos(a)*7.5, math.sin(a)*7.5; ey = 23.0+r.uniform(-1, 1.5)
        p.bar("Trunk_S2", (math.cos(a)*1.8, 18.5, math.sin(a)*1.8), (ex, ey, ez), 1.1, 1.1, BARK)
        sh = K.blob(2.4, 1.3, 2.4, 191+k, bump=0.25, freq=0.4)
        K.voxels(p, "Leaf_S2", sh, canopy(ey-1, ey+2.5, 191+k, ACACIA), cell=1.0, origin=(ex, ey+0.8, ez))
    return meta(p, kind="scenery")

@piece
def termite_mound():
    """a tall lumpy termite mound of red clay"""
    p = Piece("termite_mound"); r = R(201)
    p.lathe("Clay_S2", [(3.4, 0), (3.0, 2.5), (2.2, 6.0), (1.4, 9.5), (0.0, 11.5)], 9, CLAY, cap0=False, cap1=False,
            colf=lambda k, i: [CLAY_D, CLAY, CLAY, CLAY_L, CLAY_L][i])
    for k in range(3):
        a = r.uniform(0, TAU); h = r.uniform(4.0, 6.5)
        p.lathe("Clay_S2", [(1.2, 0), (0.9, h*0.5), (0.0, h)], 7, CLAY, c=(math.cos(a)*2.8, 0, math.sin(a)*2.8), cap0=False, cap1=False,
                colf=lambda kk, i: [CLAY_D, CLAY, CLAY_L][i])
    return meta(p, kind="scenery")

@piece
def tall_grass():
    """a clump of tall golden grass"""
    p = Piece("tall_grass"); r = R(211)
    for k in range(9):
        x, z = r.uniform(-1.8, 1.8), r.uniform(-1.4, 1.4); h = r.uniform(2.0, 3.6)
        p.push((x, 0, z), (r.uniform(-0.25, 0.25), r.uniform(0, TAU), r.uniform(-0.25, 0.25)))
        p.box("Grass_S4", (0, h/2, 0), (0.5, h, 0.2), mix(SAV_M, SAV_T, r.uniform(0, 1)), 0.0, top=SAV_T, bot=SAV_B, skip=("y-",))
        p.pop()
    return meta(p, kind="scenery")

def sav_stone(name, seed, rx, ry, rz, cell):
    p = Piece(name)
    s = K.blob(rx, ry, rz, seed, bump=0.2, freq=0.5, flat=-1)
    K.voxels(p, "Rock_S2", s, lambda x, y, z, n: mix(SAND_ROCK[3], SAND_ROCK[2], max(0, min(1, (y+0.5)/(ry*cell*2)))), cell=cell, origin=(0, cell, 0))
    return meta(p, kind="scenery")
@piece
def sav_rock(): return sav_stone("sav_rock", 221, 2.2, 1.4, 1.8, 0.9)
@piece
def sav_boulder(): return sav_stone("sav_boulder", 222, 2.0, 1.6, 1.8, 1.0)

def sav_hill(seed, w, h):
    p = Piece("sav_hill"); r = R(seed); n = 12
    prof = [(w*1.0, 0), (w*0.92, h*0.28), (w*0.72, h*0.62), (w*0.42, h*0.9), (0.0, h)]
    p.lathe("Hill_S1", prof, n, SAV_M, cap0=False, cap1=False, colf=lambda k, i: jitter(mix(SAV_B, SAV_T, i/4), 0.04, R(seed*31+k*7+i)), phase=r.uniform(0, 1))
    return meta(p, kind="scenery")
@piece
def sav_hill_a(): return sav_hill(231, 42.0, 22.0)
@piece
def sav_hill_b(): return sav_hill(232, 56.0, 30.0)

@piece
def watering_hole():
    """a round watering hole: blue water in a rim of sand and stones (walked through like everything else)"""
    p = Piece("watering_hole"); r = R(241)
    p.disc("Water_S1", (0, 0.15, 0), "y", 11.0, 0.3, 16, rgb("#3DB4E8"))
    p.lathe("Sand_S2", [(13.5, 0.0), (12.6, 0.7), (11.0, 0.55)], 16, SAV_T, cap0=False, cap1=False, colf=lambda k, i: [SAV_B, SAV_T, SAV_M][i])
    for k in range(7):
        a = r.uniform(0, TAU); p.box("Rock_S2", (math.cos(a)*12.6, 0.6, math.sin(a)*12.6), (1.6, 1.0, 1.3), r.choice(SAND_ROCK), 0.2, skip=("y-",))
    return meta(p, kind="scenery")

@piece
def prop_shrub():
    """the Savanna's roll-up prop: a round thorn shrub closed on every side, its middle at the origin, because it tumbles
    on a ball and every face shows. Scaled by code to RunRules.HEIGHT.prop (2.6 tall here, as the hay bale)."""
    p = Piece("prop_shrub"); r = R(251)
    s = K.blob(1.5, 1.2, 1.4, 251, bump=0.2, freq=0.5)
    K.voxels(p, "Leaf_S4", s, lambda x, y, z, n: mix(rgb("#5E8F2E"), rgb("#9CC84A"), max(0, min(1, (y+1.3)/2.6))), cell=0.95, origin=(0, 0, 0))
    for k in range(5):
        a = r.uniform(0, TAU); e = r.uniform(-0.6, 0.6)
        p.box("Berry_S4", (math.cos(a)*1.35, e, math.sin(a)*1.25), (0.5, 0.5, 0.5), rgb("#FF5A3C"), 0.1)
    return meta(p, kind="prop")

# =========================================================================================================================
# the Jungle (build step 15a): zone 3, built as the Savanna was. World studs, placed by World.luau from config/world.json
# "zones". Its own colours: deep leaf greens, mossy grey stone, bamboo, pink and orange flowers (BIBLE.md 4's Jungle).
# =========================================================================================================================
JUN_T, JUN_M, JUN_B = rgb("#6FD45A"), rgb("#3DA94E"), rgb("#23763A")
MOSS_ROCK = [rgb("#8E9A8A"), rgb("#7A8778"), rgb("#A2AE9A"), rgb("#6C7A6A")]
MOSS = rgb("#5FBF4A")
JLEAF = [rgb("#2FA84A"), rgb("#1F8A3E"), rgb("#4CC65A")]
BAMBOO, BAMBOO_D, BAMBOO_L = rgb("#B8D45A"), rgb("#7FA03A"), rgb("#D8EC86")
JBARK, JBARK_D = rgb("#7A5A3E"), rgb("#4E3828")
FLOWER_A, FLOWER_B = rgb("#FF4F9A"), rgb("#FF9A2E")

@piece
def jun_fence():
    """a bay of the Jungle's fence round its field: a bamboo post and two bamboo rails, 6 long (x 0 to 6), its post at x 0"""
    p = Piece("jun_fence")
    p.lathe("Wood_S2", [(0.48, 0.0), (0.48, 1.9), (0.56, 2.0), (0.48, 2.1), (0.48, 3.8), (0.0, 3.9)], 7, BAMBOO, cap0=False,
            colf=lambda k, i: [BAMBOO_D, BAMBOO, BAMBOO_L, BAMBOO, BAMBOO_L, BAMBOO_L][i])
    for y in (1.3, 2.7): p.box("Wood_S2", (3.0, y, 0), (5.3, 0.42, 0.42), BAMBOO, 0.0, top=BAMBOO_L, bot=BAMBOO_D, skip=("x+", "x-"))
    p.box("Rope_S4", (0, 2.7, 0), (1.1, 0.32, 1.1), rgb("#D9C28A"), 0.0, skip=("y-", "y+"))
    return meta(p, kind="field")

@piece
def jun_wall():
    """the low wall between the Jungle's chute mouths: mossy stone blocks 9 long, 8 tall, 3 deep (config field: 8 tall)"""
    p = Piece("jun_wall"); r = R(361)
    for row in range(3):
        off = 1.5 if row % 2 else 0.0
        for x in [-4.5+off+3*k for k in range(4)]:
            x0, x1 = max(-4.5, x), min(4.5, x+3.0)
            if x1-x0 < 0.4: continue
            c = jitter(r.choice(MOSS_ROCK), 0.05, r); y = row*2.67
            p.box("Rock_S2", ((x0+x1)/2, y+1.33, 0), (x1-x0-0.1, 2.6, 3.0), c, 0.18, top=mix(c, WHITE, 0.15), bot=dark(c, 0.78), skip=("y-",) if row == 0 else ())
    for k in range(4):                                  # moss on top
        x = r.uniform(-3.6, 3.6); p.box("Moss_S4", (x, 8.1, r.uniform(-0.6, 0.6)), (r.uniform(1.6, 2.8), 0.45, r.uniform(1.4, 2.4)), MOSS, 0.1, skip=("y-",))
    return meta(p, kind="field")

@piece
def jun_mouth(): return hoop("jun_mouth", rgb("#7BD63A"), FLOWER_A)

@piece
def jun_cliff(): return cliff_tile("jun_cliff", MOSS_ROCK, (JUN_T, JUN_M, JUN_B), 371)

def palm(seed, h, lean):
    """a coconut palm: a ringed trunk that leans and curves, a crown of long drooping fronds and coconuts"""
    p = Piece("palm"); r = R(seed); n = 7
    pts = [(lean*(t/n)**1.6, h*t/n, 0.0) for t in range(n+1)]
    for i in range(n):
        p.bar("Trunk_S2", pts[i], pts[i+1], 1.1-0.05*i, 1.1-0.05*i, JBARK if i % 2 else rgb("#93704C"))
    top = Vector(pts[-1])
    for k in range(7):
        a = TAU*k/7+r.uniform(-0.15, 0.15)
        d = Vector((math.cos(a), 0, math.sin(a)))
        mid = top+d*3.2+Vector((0, 1.0, 0)); tip = top+d*6.4+Vector((0, -1.6, 0))
        col = jitter(r.choice(JLEAF), 0.05, r)
        p.bar("Leaf_S2", tuple(top), tuple(mid), 1.5, 0.3, col)
        p.bar("Leaf_S2", tuple(mid), tuple(tip), 1.1, 0.25, dark(col, 0.9))
    for k in range(3):
        a = TAU*k/3+0.4; p.box("Fruit_S4", (top.x+math.cos(a)*0.8, top.y-0.7, math.sin(a)*0.8), (0.9, 0.9, 0.9), rgb("#7A4A26"), 0.2)
    return meta(p, kind="scenery")
@piece
def palm_a(): return palm(381, 12.0, 2.5)
@piece
def palm_b(): return palm(382, 10.0, -3.0)

@piece
def jungle_tree():
    """a tall jungle tree: a straight trunk with buttress roots, a wide lumpy canopy, and vines hanging from it"""
    p = Piece("jungle_tree"); r = R(391); h = 13.0
    p.lathe("Trunk_S2", [(1.6, 0), (1.2, h*0.4), (1.0, h)], 8, JBARK, cap0=False, colf=lambda k, i: [JBARK_D, JBARK, rgb("#94704E")][i])
    for k in range(4):
        a = TAU*k/4+0.4; p.hull("Trunk_S2", [(0, 0, 0), (0, 3.2, 0), (math.cos(a)*3.0, 0, math.sin(a)*3.0), (math.cos(a)*0.8, 0, math.sin(a)*0.8+0.3)], lambda q, n_: JBARK_D)
    cell = 1.3; cy = h+2.0
    sh = K.blob(5.5, 2.4, 5.0, 391, bump=0.25, freq=0.33)
    K.voxels(p, "Leaf_S2", sh, canopy(cy-2.4*cell, cy+2.4*cell, 391, JLEAF), cell=cell, origin=(0, cy, 0))
    for k in range(5):
        a = r.uniform(0, TAU); rr = r.uniform(3.0, 5.6); L = r.uniform(4.0, 7.0)
        p.box("Vine_S4", (math.cos(a)*rr, cy-2.0-L/2, math.sin(a)*rr), (0.3, L, 0.3), rgb("#3E9A3A"), 0.0, skip=("y+",))
    return meta(p, kind="scenery")

@piece
def kapok():
    """the giant tree behind the Jungle's den: a wide trunk on great buttress roots, a huge layered canopy"""
    p = Piece("kapok"); r = R(401); h = 22.0
    p.lathe("Trunk_S2", [(3.2, 0), (2.6, h*0.35), (2.1, h)], 10, JBARK, cap0=False, colf=lambda k, i: [JBARK_D, JBARK, rgb("#94704E")][i])
    for k in range(6):
        a = TAU*k/6+0.2; p.hull("Trunk_S2", [(0, 0, 0), (0, 7.0, 0), (math.cos(a)*6.5, 0, math.sin(a)*6.5), (math.cos(a)*2.0, 0, math.sin(a)*2.0+0.6)], lambda q, n_: JBARK_D)
    for k, (y, rx) in enumerate(((h, 9.0), (h+6.0, 6.5))):
        sh = K.blob(rx, 2.0, rx*0.9, 401+k, bump=0.22, freq=0.3)
        K.voxels(p, "Leaf_S2", sh, canopy(y-3, y+3, 401+k, JLEAF), cell=1.6, origin=(0, y+1.5, 0))
    for k in range(6):
        a = r.uniform(0, TAU); rr = r.uniform(4.0, 8.0); L = r.uniform(6.0, 11.0)
        p.box("Vine_S4", (math.cos(a)*rr, h-1.0-L/2, math.sin(a)*rr), (0.35, L, 0.35), rgb("#3E9A3A"), 0.0, skip=("y+",))
    return meta(p, kind="scenery")

@piece
def fern():
    """a clump of big fern fronds"""
    p = Piece("fern"); r = R(411)
    for k in range(7):
        a = TAU*k/7+r.uniform(-0.2, 0.2); d = Vector((math.cos(a), 0, math.sin(a))); L = r.uniform(2.4, 3.4)
        mid = d*L*0.5+Vector((0, 1.6, 0)); tip = d*L+Vector((0, 0.5, 0))
        col = jitter(JLEAF[k % 3], 0.05, r)
        p.bar("Leaf_S4", (0, 0.1, 0), tuple(mid), 0.9, 0.18, col); p.bar("Leaf_S4", tuple(mid), tuple(tip), 0.7, 0.16, dark(col, 0.88))
    return meta(p, kind="scenery")

@piece
def jun_flower():
    """a jungle flower: broad leaves round a tall bright bloom"""
    p = Piece("jun_flower"); r = R(421)
    for k in range(5):
        a = TAU*k/5; d = Vector((math.cos(a), 0, math.sin(a)))
        p.bar("Leaf_S4", (0, 0.1, 0), tuple(d*1.6+Vector((0, 1.2, 0))), 0.9, 0.18, JLEAF[k % 3])
    p.bar("Stem_S4", (0, 0, 0), (0, 2.6, 0), 0.3, 0.3, rgb("#3E9A3A"))
    for k in range(5):
        a = TAU*k/5+0.3; p.box("Bloom_S4", (math.cos(a)*0.55, 2.8, math.sin(a)*0.55), (0.75, 0.4, 0.75), FLOWER_A if k % 2 else FLOWER_B, 0.1)
    p.box("Bloom_S4", (0, 2.95, 0), (0.5, 0.5, 0.5), rgb("#FFE04A"), 0.1)
    return meta(p, kind="scenery")

def jun_stone(name, seed, rx, ry, rz, cell):
    p = Piece(name)
    s = K.blob(rx, ry, rz, seed, bump=0.2, freq=0.5, flat=-1)
    def col(x, y, z, n):
        c = mix(MOSS_ROCK[3], MOSS_ROCK[2], max(0, min(1, (y+0.5)/(ry*cell*2))))
        return mix(c, MOSS, 0.7) if n[1] > 0.5 else c                       # moss on its top
    K.voxels(p, "Rock_S2", s, col, cell=cell, origin=(0, cell, 0))
    return meta(p, kind="scenery")
@piece
def jun_rock(): return jun_stone("jun_rock", 431, 2.2, 1.4, 1.8, 0.9)
@piece
def jun_boulder(): return jun_stone("jun_boulder", 432, 2.0, 1.6, 1.8, 1.0)

@piece
def jun_ruin():
    """an old block pillar overgrown with moss and a vine (a toy jungle ruin; no carvings)"""
    p = Piece("jun_ruin"); r = R(441); y = 0.0
    for k, (w, h) in enumerate(((5.0, 3.0), (4.2, 3.2), (4.4, 2.6), (3.6, 2.4))):
        c = jitter(r.choice(MOSS_ROCK), 0.05, r); dx = r.uniform(-0.3, 0.3)
        p.box("Rock_S2", (dx, y+h/2, 0), (w, h-0.08, w), c, 0.2, top=mix(c, WHITE, 0.15), bot=dark(c, 0.8), skip=("y-",) if k == 0 else ())
        y += h
    p.box("Moss_S4", (0.3, y+0.2, 0.2), (3.4, 0.5, 3.0), MOSS, 0.12, skip=("y-",))
    p.box("Vine_S4", (1.9, y*0.55, -2.0), (0.35, y*0.9, 0.35), rgb("#3E9A3A"), 0.0)
    return meta(p, kind="scenery")

@piece
def jun_pond():
    """a round jungle pool: green-blue water with lily pads and a pink flower, in a rim of mossy stones"""
    p = Piece("jun_pond"); r = R(451)
    p.disc("Water_S1", (0, 0.15, 0), "y", 11.0, 0.3, 16, rgb("#38C2B8"))
    p.lathe("Sand_S2", [(13.5, 0.0), (12.6, 0.7), (11.0, 0.55)], 16, JUN_M, cap0=False, cap1=False, colf=lambda k, i: [JUN_B, JUN_T, JUN_M][i])
    for k in range(7):
        a = r.uniform(0, TAU); p.box("Rock_S2", (math.cos(a)*12.6, 0.6, math.sin(a)*12.6), (1.6, 1.0, 1.3), r.choice(MOSS_ROCK), 0.2, skip=("y-",))
    for k in range(6):
        a = r.uniform(0, TAU); rr = r.uniform(2.0, 8.5)
        p.disc("Pad_S4", (math.cos(a)*rr, 0.38, math.sin(a)*rr), "y", r.uniform(1.0, 1.6), 0.12, 8, rgb("#4CC65A"))
    p.box("Bloom_S4", (3.0, 0.6, 2.0), (0.8, 0.5, 0.8), FLOWER_A, 0.12)
    return meta(p, kind="scenery")

def jun_hill(seed, w, h):
    p = Piece("jun_hill"); r = R(seed); n = 12
    prof = [(w*1.0, 0), (w*0.92, h*0.28), (w*0.72, h*0.62), (w*0.42, h*0.9), (0.0, h)]
    p.lathe("Hill_S1", prof, n, JUN_M, cap0=False, cap1=False, colf=lambda k, i: jitter(mix(JUN_B, JUN_T, i/4), 0.05, R(seed*31+k*7+i)), phase=r.uniform(0, 1))
    return meta(p, kind="scenery")
@piece
def jun_hill_a(): return jun_hill(461, 44.0, 28.0)
@piece
def jun_hill_b(): return jun_hill(462, 58.0, 36.0)

@piece
def prop_coconut():
    """the Jungle's roll-up prop: a big coconut closed on every side, its middle at the origin, because it tumbles on a
    ball and every face shows. Scaled by code to RunRules.HEIGHT.prop (2.6 tall here, as the hay bale)."""
    p = Piece("prop_coconut")
    s = K.blob(1.4, 1.3, 1.35, 471, bump=0.08, freq=0.5)
    K.voxels(p, "Shell_S4", s, lambda x, y, z, n: mix(rgb("#5E3A22"), rgb("#8E5A34"), max(0, min(1, (y+1.3)/2.6))), cell=0.9, origin=(0, 0, 0))
    for k in range(3):                                  # its three dark eyes on top
        a = TAU*k/3; p.box("Eye_S4", (math.cos(a)*0.4, 1.28, math.sin(a)*0.4), (0.32, 0.12, 0.32), rgb("#2E1A10"), 0.0)
    return meta(p, kind="prop")

# =========================================================================================================================
# the Frozen Peaks (build step 15b): zone 4, built as the Jungle was. World studs, placed by World.luau from
# config/world.json "zones". Its own colours: snow white and ice blue, blue-grey stone, dark pine green, a lilac dusk
# in the shadows, and warm red and orange in the mouths and the cabin's lantern (BIBLE.md 4's Frozen Peaks).
# =========================================================================================================================
FRO_T, FRO_M, FRO_B = rgb("#FFFFFF"), rgb("#E4F1FF"), rgb("#B6CCEB")
ICE_ROCK = [rgb("#8FA2C2"), rgb("#7A8DB0"), rgb("#A6B8D6"), rgb("#6A7C9E")]
ICE, ICE_D, ICE_L = rgb("#8EE3FF"), rgb("#4FB4E8"), rgb("#D6F7FF")
PINE = [rgb("#2E7D5B"), rgb("#1F5F46"), rgb("#3F9A6E")]
SNOW = rgb("#F7FBFF")
FWOOD, FWOOD_D = rgb("#8A6046"), rgb("#5C3E2C")

def snowcap(c):
    """a snowy top: white on any face looking up, the colour elsewhere"""
    return lambda x, y, z, n: SNOW if n[1] > 0.5 else c

@piece
def fro_fence():
    """a bay of the Frozen Peaks' fence round its field: a stout log post with a snow cap and two log rails, 6 long"""
    p = Piece("fro_fence")
    p.lathe("Wood_S2", [(0.55, 0.0), (0.55, 3.6), (0.7, 3.7), (0.7, 4.2), (0.0, 4.5)], 7, FWOOD, cap0=False,
            colf=lambda k, i: [FWOOD_D, FWOOD, SNOW, SNOW, SNOW][i])
    for y in (1.3, 2.8):
        p.box("Wood_S2", (3.0, y, 0), (5.2, 0.5, 0.5), FWOOD, 0.0, top=SNOW, bot=FWOOD_D, skip=("x+", "x-"))
    return meta(p, kind="field")

@piece
def fro_wall():
    """the low wall between the Frozen Peaks' chute mouths: packed ice blocks 9 long, 8 tall, 3 deep, snow on top"""
    p = Piece("fro_wall"); r = R(561)
    for row in range(3):
        off = 1.5 if row % 2 else 0.0
        for x in [-4.5+off+3*k for k in range(4)]:
            x0, x1 = max(-4.5, x), min(4.5, x+3.0)
            if x1-x0 < 0.4: continue
            c = jitter(mix(ICE, ICE_L, r.uniform(0, 0.6)), 0.04, r); y = row*2.67
            p.box("Ice_S2", ((x0+x1)/2, y+1.33, 0), (x1-x0-0.1, 2.6, 3.0), c, 0.18, top=ICE_L, bot=ICE_D, skip=("y-",) if row == 0 else ())
    p.box("Snow_S4", (0, 8.25, 0), (9.0, 0.6, 3.2), SNOW, 0.2, skip=("y-",))
    for k in range(3):
        x = r.uniform(-3.4, 3.4); p.box("Snow_S4", (x, 8.7, r.uniform(-0.4, 0.4)), (r.uniform(1.6, 2.6), 0.5, r.uniform(1.6, 2.4)), SNOW, 0.15, skip=("y-",))
    return meta(p, kind="field")

@piece
def fro_mouth(): return hoop("fro_mouth", rgb("#3FB8FF"), rgb("#FF5A6E"))

@piece
def fro_cliff(): return cliff_tile("fro_cliff", ICE_ROCK, (FRO_T, FRO_M, FRO_B), 571)

def pine(seed, h, rx):
    """a snowy pine: a short trunk under three stacked cones of dark needles, each tier's top deep in snow"""
    p = Piece("pine"); r = R(seed)
    p.lathe("Trunk_S2", [(0.9, 0), (0.75, h*0.3)], 7, FWOOD, cap0=False, cap1=True, colf=lambda k, i: [FWOOD_D, FWOOD][i])
    y = h*0.18
    for t in range(3):
        w = rx*(1.0-0.26*t); th = h*(0.36-0.04*t)
        col = jitter(PINE[t % 3], 0.04, r)
        p.lathe("Leaf_S2", [(w, y), (w*0.55, y+th*0.45), (0.0, y+th)], 9, col, cap0=True, cap1=False, phase=r.uniform(0, 1),
                colf=lambda k, i, c=col: [dark(c, 0.8), SNOW if i == 1 and k % 2 == 0 else c, SNOW][i])
        y += th*0.62
    return meta(p, kind="scenery")
@piece
def pine_a(): return pine(581, 14.0, 5.0)
@piece
def pine_b(): return pine(582, 10.0, 3.8)

@piece
def ice_crystal():
    """a cluster of tall ice crystals growing out of the snow"""
    p = Piece("ice_crystal"); r = R(591)
    for k in range(5):
        a = TAU*k/5+r.uniform(-0.3, 0.3); d = 0.0 if k == 0 else r.uniform(1.0, 1.8)
        h = 6.0 if k == 0 else r.uniform(2.6, 4.4); w = 1.3 if k == 0 else r.uniform(0.7, 1.0)
        c = (math.cos(a)*d, 0, math.sin(a)*d); tip = (math.cos(a)*(d+0.8*(k > 0)), h, math.sin(a)*(d+0.8*(k > 0)))
        p.hull("Ice_S4", [(c[0]+w*math.cos(a+TAU*j/6), 0, c[2]+w*math.sin(a+TAU*j/6)) for j in range(6)]
               + [(tip[0]+w*0.55*math.cos(a+TAU*j/6), h*0.8, tip[2]+w*0.55*math.sin(a+TAU*j/6)) for j in range(6)] + [tip],
               lambda q, n_: mix(ICE, ICE_L, max(0, min(1, q[1]/6.0))))
    return meta(p, kind="scenery")

@piece
def snow_drift():
    """a soft low drift of snow"""
    p = Piece("snow_drift")
    s = K.blob(2.6, 0.8, 1.8, 601, bump=0.2, freq=0.5, flat=-1)
    K.voxels(p, "Snow_S4", s, lambda x, y, z, n: SNOW if n[1] > 0.3 else FRO_M, cell=0.9, origin=(0, 0.9, 0))
    return meta(p, kind="scenery")

def fro_stone(name, seed, rx, ry, rz, cell):
    p = Piece(name)
    s = K.blob(rx, ry, rz, seed, bump=0.2, freq=0.5, flat=-1)
    def col(x, y, z, n):
        c = mix(ICE_ROCK[3], ICE_ROCK[2], max(0, min(1, (y+0.5)/(ry*cell*2))))
        return SNOW if n[1] > 0.5 else c                                   # snow on its top
    K.voxels(p, "Rock_S2", s, col, cell=cell, origin=(0, cell, 0))
    return meta(p, kind="scenery")
@piece
def fro_rock(): return fro_stone("fro_rock", 611, 2.2, 1.4, 1.8, 0.9)
@piece
def fro_boulder(): return fro_stone("fro_boulder", 612, 2.0, 1.6, 1.8, 1.0)

@piece
def fro_pond():
    """a round frozen pond: pale blue ice with white cracks, in a rim of snowy stones (walked through like the rest)"""
    p = Piece("fro_pond"); r = R(621)
    p.disc("Ice_S1", (0, 0.15, 0), "y", 11.0, 0.3, 16, rgb("#A8E6FF"))
    p.lathe("Snow_S2", [(13.5, 0.0), (12.6, 0.7), (11.0, 0.55)], 16, SNOW, cap0=False, cap1=False, colf=lambda k, i: [FRO_B, SNOW, FRO_M][i])
    for k in range(7):
        a = r.uniform(0, TAU); p.box("Rock_S2", (math.cos(a)*12.6, 0.6, math.sin(a)*12.6), (1.6, 1.0, 1.3), r.choice(ICE_ROCK), 0.2, top=SNOW, skip=("y-",))
    for k in range(4):
        a = r.uniform(0, TAU); L = r.uniform(4.0, 7.0)
        p.push((math.cos(a)*3.0, 0.32, math.sin(a)*3.0), (0, a, 0))
        p.box("Crack_S4", (L/2, 0, 0), (L, 0.06, 0.22), rgb("#FFFFFF"), 0.0, skip=("y-",))
        p.pop()
    return meta(p, kind="scenery")

@piece
def peak():
    """the great snowy peak behind the Frozen Peaks' den: a tall blue-grey mountain, its upper half deep in snow"""
    p = Piece("peak"); r = R(631); h = 46.0; w = 30.0
    prof = [(w, 0), (w*0.82, h*0.22), (w*0.6, h*0.45), (w*0.38, h*0.68), (w*0.16, h*0.9), (0.0, h)]
    p.lathe("Hill_S1", prof, 9, ICE_ROCK[0], cap0=False, cap1=False, phase=0.13,
            colf=lambda k, i: jitter([ICE_ROCK[3], ICE_ROCK[0], ICE_ROCK[2] if k % 3 else SNOW, SNOW, SNOW, SNOW][i], 0.03, R(631*31+k*7+i)))
    return meta(p, kind="scenery")

def fro_hill(seed, w, h):
    """a snowy mountain on the field's sides: its foot blue-grey, its top in snow"""
    p = Piece("fro_hill"); r = R(seed); n = 12
    prof = [(w*1.0, 0), (w*0.86, h*0.3), (w*0.62, h*0.62), (w*0.32, h*0.88), (0.0, h)]
    p.lathe("Hill_S1", prof, n, FRO_M, cap0=False, cap1=False, phase=r.uniform(0, 1),
            colf=lambda k, i: jitter([ICE_ROCK[0], FRO_B, FRO_M, SNOW, SNOW][i], 0.03, R(seed*31+k*7+i)))
    return meta(p, kind="scenery")
@piece
def fro_hill_a(): return fro_hill(641, 44.0, 34.0)
@piece
def fro_hill_b(): return fro_hill(642, 58.0, 44.0)

@piece
def cabin():
    """a small log cabin with a snowy roof, a red door and a warm lit window (a toy mountain hut; no sign, no words)"""
    p = Piece("cabin"); r = R(651)
    W, D, H = 12.0, 9.0, 7.0
    for k in range(5):
        y = 0.7+k*1.35; c = FWOOD if k % 2 else rgb("#9A6C50")
        for s in (-1, 1):
            p.box("Wood_S2", (0, y, s*D/2), (W+1.0, 1.3, 1.1), c, 0.2, top=dark(c, 1.05), bot=FWOOD_D, skip=("y-",) if k == 0 else ())
            p.box("Wood_S2", (s*W/2, y, 0), (1.1, 1.3, D-1.1), c, 0.2, bot=FWOOD_D, skip=("y-",) if k == 0 else ())
    for s in (-1, 1):                                  # the snowy roof, two slopes
        p.push((0, H, s*D/4), (s*0.5, 0, 0))
        p.box("Snow_S2", (0, 0.6, 0), (W+3.0, 1.0, D*0.62), SNOW, 0.3, bot=FWOOD_D)
        p.pop()
    p.box("Wood_S2", (0, H+0.2, 0), (W-0.2, 1.4, D*0.4), FWOOD, 0.0, skip=("y-", "y+"))
    p.box("Door_S4", (2.6, 2.2, -D/2-0.6), (2.6, 4.2, 0.3), rgb("#E8473C"), 0.1)
    p.box("Window_N", (-2.8, 3.6, -D/2-0.6), (2.4, 2.0, 0.2), rgb("#FFC85A"), 0.0)
    p.box("Wood_S4", (-2.8, 3.6, -D/2-0.72), (2.8, 0.3, 0.12), FWOOD_D, 0.0)
    p.box("Wood_S2", (-3.8, H+1.6, 1.0), (1.6, 4.0, 1.6), ICE_ROCK[3], 0.1, top=SNOW)   # its chimney
    return meta(p, kind="scenery")

@piece
def prop_snowball():
    """the Frozen Peaks' roll-up prop: a big lumpy snowball closed on every side, its middle at the origin, because it
    tumbles on a ball and every face shows. Scaled by code to RunRules.HEIGHT.prop (2.6 tall here, as the hay bale)."""
    p = Piece("prop_snowball")
    s = K.blob(1.4, 1.3, 1.35, 661, bump=0.12, freq=0.6)
    K.voxels(p, "Snow_S4", s, lambda x, y, z, n: mix(rgb("#CFE2F7"), SNOW, max(0, min(1, (y+1.3)/2.6))), cell=0.9, origin=(0, 0, 0))
    return meta(p, kind="prop")

# =========================================================================================================================
# the Desert (build step 15c): zone 5, built as the Frozen Peaks were. World studs, placed by World.luau from
# config/world.json "zones". Its own colours: warm sand gold, banded red and orange sandstone, sage cactus green, a
# turquoise oasis, and gold and purple in the mouths (BIBLE.md 4's Desert).
# =========================================================================================================================
DES_T, DES_M, DES_B = rgb("#FFE3A3"), rgb("#F4C978"), rgb("#D9A057")
SANDSTONE = [rgb("#E08A4E"), rgb("#C9693C"), rgb("#F0A866"), rgb("#B4583A")]
CACTUS, CACTUS_D, CACTUS_L = rgb("#4FA85A"), rgb("#357A44"), rgb("#7CCB73")
ADOBE, ADOBE_D, TERRA = rgb("#E6B07A"), rgb("#B98152"), rgb("#D9643A")
DWOOD, DWOOD_D = rgb("#B08A62"), rgb("#7A5C40")

def banded(rocks, h):
    """sandstone in level bands: the colour follows the height"""
    return lambda x, y, z, n: DES_T if n[1] > 0.6 else rocks[int(max(0, y)/max(0.1, h)*7) % len(rocks)]

@piece
def des_fence():
    """a bay of the Desert's fence round its field: a short adobe post with a terracotta cap and two pole rails, 6 long"""
    p = Piece("des_fence")
    p.box("Adobe_S2", (0, 1.8, 0), (1.2, 3.6, 1.2), ADOBE, 0.12, top=ADOBE, bot=ADOBE_D, skip=("y-",))
    p.box("Adobe_S4", (0, 3.85, 0), (1.5, 0.5, 1.5), TERRA, 0.1, bot=dark(TERRA, 0.8))
    for y in (1.3, 2.8):
        p.box("Wood_S2", (3.0, y, 0), (4.9, 0.42, 0.42), DWOOD, 0.0, top=mix(DWOOD, WHITE, 0.2), bot=DWOOD_D, skip=("x+", "x-"))
    return meta(p, kind="field")

@piece
def des_wall():
    """the low wall between the Desert's chute mouths: sandstone blocks 9 long, 8 tall, 3 deep, a sand lip on top"""
    p = Piece("des_wall"); r = R(761)
    for row in range(3):
        off = 1.5 if row % 2 else 0.0
        for x in [-4.5+off+3*k for k in range(4)]:
            x0, x1 = max(-4.5, x), min(4.5, x+3.0)
            if x1-x0 < 0.4: continue
            c = jitter(SANDSTONE[(row+int(x0+5)) % 4], 0.04, r); y = row*2.67
            p.box("Rock_S2", ((x0+x1)/2, y+1.33, 0), (x1-x0-0.1, 2.6, 3.0), c, 0.18, top=mix(c, WHITE, 0.2), bot=dark(c, 0.8), skip=("y-",) if row == 0 else ())
    for k in range(3):
        x = r.uniform(-3.4, 3.4); p.box("Sand_S4", (x, 8.2, r.uniform(-0.4, 0.4)), (r.uniform(1.8, 2.8), 0.45, r.uniform(1.6, 2.4)), DES_M, 0.15, top=DES_T, skip=("y-",))
    return meta(p, kind="field")

@piece
def des_mouth(): return hoop("des_mouth", rgb("#FFC23D"), rgb("#8A4FFF"))

@piece
def des_cliff(): return cliff_tile("des_cliff", SANDSTONE, (DES_T, DES_M, DES_B), 771)

def saguaro(seed, h, arms):
    """a tall cactus: a ribbed column with arms that bend up, and a pink flower on its top"""
    p = Piece("saguaro"); r = R(seed)
    rib = lambda k, i: CACTUS_L if k % 2 else CACTUS
    p.lathe("Cactus_S2", [(1.1, 0), (1.1, h-1.0), (0.8, h-0.3), (0.0, h)], 8, CACTUS, cap0=False, colf=lambda k, i: [CACTUS_D, rib(k, i), CACTUS_L, CACTUS_L][i])
    for side, y0, up in arms:
        x0 = side*1.0; out = side*2.6
        p.box("Cactus_S2", (side*1.8, y0, 0), (1.8, 1.3, 1.3), CACTUS, 0.25, top=CACTUS_L, bot=CACTUS_D)
        p.lathe("Cactus_S2", [(0.65, y0-0.5), (0.65, y0+up-0.4), (0.0, y0+up)], 7, CACTUS, c=(out, 0, 0), cap0=True, colf=lambda k, i: [CACTUS, rib(k, i), CACTUS_L][i])
    p.box("Bloom_S4", (0, h+0.15, 0), (0.8, 0.4, 0.8), rgb("#FF5FA8"), 0.1)
    return meta(p, kind="scenery")
@piece
def cactus_a(): return saguaro(781, 10.0, [(-1, 4.5, 3.5), (1, 6.0, 2.6)])
@piece
def cactus_b(): return saguaro(782, 7.0, [(1, 3.4, 2.4)])

@piece
def barrel_cactus():
    """a round little barrel cactus with a ring of yellow flowers on top"""
    p = Piece("barrel_cactus"); r = R(791)
    p.lathe("Cactus_S4", [(1.2, 0), (1.5, 0.9), (1.4, 1.8), (0.8, 2.4), (0.0, 2.55)], 10, CACTUS, cap0=False,
            colf=lambda k, i: [CACTUS_D, CACTUS if k % 2 else CACTUS_L, CACTUS if k % 2 else CACTUS_L, CACTUS_L, CACTUS_L][i])
    for k in range(4):
        a = TAU*k/4+0.3; p.box("Bloom_S4", (math.cos(a)*0.5, 2.6, math.sin(a)*0.5), (0.5, 0.35, 0.5), rgb("#FFD23F"), 0.1)
    return meta(p, kind="scenery")

def des_stone(name, seed, rx, ry, rz, cell):
    p = Piece(name)
    s = K.blob(rx, ry, rz, seed, bump=0.2, freq=0.5, flat=-1)
    K.voxels(p, "Rock_S2", s, banded(SANDSTONE, ry*cell*0.9), cell=cell, origin=(0, cell, 0))
    return meta(p, kind="scenery")
@piece
def des_rock(): return des_stone("des_rock", 811, 2.2, 1.4, 1.8, 0.9)
@piece
def des_boulder(): return des_stone("des_boulder", 812, 2.0, 1.6, 1.8, 1.0)

@piece
def tumbleweed():
    """a dry tumbleweed resting on the sand"""
    p = Piece("tumbleweed")
    s = K.blob(1.2, 1.0, 1.2, 821, bump=0.3, freq=0.7)
    K.voxels(p, "Twig_S4", s, lambda x, y, z, n: mix(rgb("#9A7448"), rgb("#D9B47A"), max(0, min(1, (y+1.0)/2.0))), cell=0.7, origin=(0, 1.0, 0))
    return meta(p, kind="scenery")

@piece
def hoodoo():
    """a tall hoodoo: a column of banded sandstone, narrow in the middle, with a wide balanced cap rock (no arch: nothing
    here may read as a gate with a bar across its top)"""
    p = Piece("hoodoo"); r = R(831); y = 0.0
    for k, (w, h) in enumerate(((6.0, 3.2), (5.0, 3.4), (4.0, 3.2), (3.4, 3.0), (4.0, 2.6))):
        c = jitter(SANDSTONE[k % 4], 0.04, r)
        p.box("Rock_S2", (r.uniform(-0.2, 0.2), y+h/2, 0), (w, h-0.08, w*0.9), c, 0.2, top=mix(c, WHITE, 0.2), bot=dark(c, 0.8), skip=("y-",) if k == 0 else ())
        y += h
    c = SANDSTONE[3]
    p.box("Rock_S2", (0.4, y+1.1, 0), (7.4, 2.2, 6.4), c, 0.3, top=DES_T, bot=dark(c, 0.8))
    return meta(p, kind="scenery")

@piece
def oasis():
    """a round oasis: turquoise water in a ring of sand and grass tufts, two little date palms at its edge"""
    p = Piece("oasis"); r = R(841)
    p.disc("Water_S1", (0, 0.15, 0), "y", 11.0, 0.3, 16, rgb("#2FD0D6"))
    p.lathe("Sand_S2", [(13.5, 0.0), (12.6, 0.7), (11.0, 0.55)], 16, DES_M, cap0=False, cap1=False, colf=lambda k, i: [DES_B, DES_T, DES_M][i])
    for k in range(6):
        a = r.uniform(0, TAU); p.box("Grass_S4", (math.cos(a)*12.4, 0.8, math.sin(a)*12.4), (1.4, 1.0, 1.2), rgb("#7CCB4A"), 0.2, top=rgb("#A6E06A"), skip=("y-",))
    for a, h in ((0.6, 9.0), (2.2, 7.5)):
        bx, bz = math.cos(a)*12.8, math.sin(a)*12.8; lean = 1.6
        pts = [(bx+lean*(t/4)**1.5, h*t/4, bz) for t in range(5)]
        for i in range(4): p.bar("Trunk_S2", pts[i], pts[i+1], 0.9-0.05*i, 0.85-0.05*i, DWOOD if i % 2 else rgb("#C49A6C"))
        top = Vector(pts[-1])
        for k in range(6):
            q = TAU*k/6+r.uniform(-0.15, 0.15); d = Vector((math.cos(q), 0, math.sin(q)))
            col = jitter(JLEAF[k % 3], 0.05, r)
            p.bar("Leaf_S2", tuple(top), tuple(top+d*3.0+Vector((0, 0.8, 0))), 1.3, 0.3, col)
            p.bar("Leaf_S2", tuple(top+d*3.0+Vector((0, 0.8, 0))), tuple(top+d*5.4+Vector((0, -1.4, 0))), 1.0, 0.22, dark(col, 0.9))
    return meta(p, kind="scenery")

@piece
def mesa():
    """the great flat-topped mesa behind the Desert's den: steep banded sandstone with a sand top"""
    p = Piece("mesa"); h = 40.0; w = 30.0
    prof = [(w, 0), (w*0.9, h*0.2), (w*0.78, h*0.4), (w*0.72, h*0.6), (w*0.66, h*0.8), (w*0.62, h), (0.0, h+0.6)]
    p.lathe("Hill_S1", prof, 10, SANDSTONE[0], cap0=False, cap1=False, phase=0.17,
            colf=lambda k, i: jitter([SANDSTONE[3], SANDSTONE[1], SANDSTONE[0], SANDSTONE[2], SANDSTONE[1], SANDSTONE[2], DES_T][i], 0.03, R(851*31+k*7+i)))
    return meta(p, kind="scenery")

def dune(seed, w, h):
    """a big sand dune on the field's sides"""
    p = Piece("dune"); r = R(seed); n = 12
    prof = [(w*1.0, 0), (w*0.86, h*0.3), (w*0.6, h*0.66), (w*0.28, h*0.92), (0.0, h)]
    p.lathe("Hill_S1", prof, n, DES_M, cap0=False, cap1=False, phase=r.uniform(0, 1),
            colf=lambda k, i: jitter([DES_B, DES_M, DES_M, DES_T, DES_T][i], 0.03, R(seed*31+k*7+i)))
    return meta(p, kind="scenery")
@piece
def des_hill_a(): return dune(861, 46.0, 26.0)
@piece
def des_hill_b(): return dune(862, 60.0, 34.0)

@piece
def prop_tumbleweed():
    """the Desert's roll-up prop: a big round tumbleweed closed on every side, its middle at the origin, because it
    tumbles on a ball and every face shows. Scaled by code to RunRules.HEIGHT.prop (2.6 tall here, as the hay bale)."""
    p = Piece("prop_tumbleweed")
    s = K.blob(1.4, 1.3, 1.35, 871, bump=0.3, freq=0.8)
    K.voxels(p, "Twig_S4", s, lambda x, y, z, n: mix(rgb("#8E6A3E"), rgb("#E0BE84"), max(0, min(1, (y+1.3)/2.6))), cell=0.8, origin=(0, 0, 0))
    return meta(p, kind="prop")

# =========================================================================================================================
# Dino Valley (build step 15d): zone 6, built as the Desert was. World studs, placed by World.luau from config/world.json
# "zones". Its own colours: bright fern lime, warm red-brown stone with amber in it, cream bone, and teal and orange in
# the mouths (BIBLE.md 4's Dino Valley). Toy prehistoric plants only: cycads, tree ferns, horsetails; no volcano (that is
# zone 8's) and no arch (rule 16).
# =========================================================================================================================
DIN_T, DIN_M, DIN_B = rgb("#C4EC6E"), rgb("#96CD55"), rgb("#5E9A3A")
DIN_ROCK = [rgb("#A0644A"), rgb("#8A5240"), rgb("#B87A58"), rgb("#74463A")]
DLEAF = [rgb("#3FB44E"), rgb("#2E9440"), rgb("#62CC52")]
BONE, BONE_D = rgb("#F4E9CF"), rgb("#CDBB96")
VINE = rgb("#3E9A3A")
AMBER, AMBER_D, AMBER_L = rgb("#FFA51F"), rgb("#D9730F"), rgb("#FFD45A")
SCALE, SCALE_D = rgb("#9A7350"), rgb("#6E5038")

@piece
def din_fence():
    """a bay of Dino Valley's fence round its field: an upright cream bone post with knobbed ends and two vine rails, 6
    long (x 0 to 6), its post at x 0"""
    p = Piece("din_fence")
    p.lathe("Bone_S2", [(0.5, 0.0), (0.42, 0.4), (0.38, 3.0)], 8, BONE, cap0=False, cap1=False, colf=lambda k, i: [BONE_D, BONE, BONE][i])
    for dx in (-0.32, 0.32):                             # the two knobs on its top
        p.box("Bone_S4", (dx, 3.35, 0), (0.75, 0.9, 0.9), BONE, 0.22, bot=BONE_D)
    for y in (1.3, 2.6):
        p.box("Vine_S2", (3.0, y, 0), (5.3, 0.4, 0.4), VINE, 0.0, top=mix(VINE, WHITE, 0.2), bot=dark(VINE, 0.75), skip=("x+", "x-"))
    p.box("Leaf_S4", (2.2, 2.6, -0.3), (0.9, 0.2, 0.7), DLEAF[2], 0.0)
    return meta(p, kind="field")

@piece
def din_wall():
    """the low wall between Dino Valley's chute mouths: red-brown stone blocks 9 long, 8 tall, 3 deep, ferns on top"""
    p = Piece("din_wall"); r = R(1061)
    for row in range(3):
        off = 1.5 if row % 2 else 0.0
        for x in [-4.5+off+3*k for k in range(4)]:
            x0, x1 = max(-4.5, x), min(4.5, x+3.0)
            if x1-x0 < 0.4: continue
            c = jitter(DIN_ROCK[(row+int(x0+5)) % 4], 0.04, r); y = row*2.67
            p.box("Rock_S2", ((x0+x1)/2, y+1.33, 0), (x1-x0-0.1, 2.6, 3.0), c, 0.18, top=mix(c, WHITE, 0.18), bot=dark(c, 0.8), skip=("y-",) if row == 0 else ())
    for k in range(4):
        x = r.uniform(-3.6, 3.6); p.box("Moss_S4", (x, 8.1, r.uniform(-0.5, 0.5)), (r.uniform(1.6, 2.6), 0.45, r.uniform(1.4, 2.2)), DIN_M, 0.1, top=DIN_T, skip=("y-",))
    return meta(p, kind="field")

@piece
def din_mouth(): return hoop("din_mouth", rgb("#2FC8C0"), rgb("#FF8A2A"))

@piece
def din_cliff(): return cliff_tile("din_cliff", DIN_ROCK, (DIN_T, DIN_M, DIN_B), 1071)

def cycad(seed, h, fronds):
    """a cycad: a stubby trunk of brown diamond scales and a crown of long stiff fronds round an orange cone"""
    p = Piece("cycad"); r = R(seed)
    prof = [(1.3, 0.0), (1.2, h*0.35), (1.05, h*0.7), (0.9, h)]
    p.lathe("Trunk_S2", prof, 8, SCALE, cap0=False, cap1=False, colf=lambda k, i: SCALE if (k+i) % 2 else SCALE_D)
    for k in range(fronds):
        a = TAU*k/fronds+r.uniform(-0.12, 0.12); d = Vector((math.cos(a), 0, math.sin(a)))
        top = Vector((0, h, 0)); mid = top+d*2.6+Vector((0, 1.8, 0)); tip = top+d*5.2+Vector((0, 1.0, 0))
        col = jitter(DLEAF[k % 3], 0.05, r)
        p.bar("Leaf_S2", tuple(top), tuple(mid), 1.2, 0.25, col); p.bar("Leaf_S2", tuple(mid), tuple(tip), 1.0, 0.2, dark(col, 0.9))
    p.lathe("Cone_S4", [(0.7, h-0.1), (0.6, h+0.8), (0.0, h+1.4)], 6, AMBER, cap0=False, colf=lambda k, i: [AMBER_D, AMBER, AMBER_L][i])
    return meta(p, kind="scenery")
@piece
def cycad_a(): return cycad(1081, 4.0, 8)
@piece
def cycad_b(): return cycad(1082, 2.6, 7)

@piece
def tree_fern():
    """a tall tree fern: a thin shaggy trunk and a crown of long fronds that arch out and droop"""
    p = Piece("tree_fern"); r = R(1091); h = 11.0; n = 5
    pts = [(0.8*math.sin(t/n*2.0), h*t/n, 0.0) for t in range(n+1)]
    for i in range(n): p.bar("Trunk_S2", pts[i], pts[i+1], 1.0-0.05*i, 1.0-0.05*i, SCALE if i % 2 else SCALE_D)
    top = Vector(pts[-1])
    for k in range(9):
        a = TAU*k/9+r.uniform(-0.15, 0.15); d = Vector((math.cos(a), 0, math.sin(a)))
        mid = top+d*3.0+Vector((0, 1.4, 0)); tip = top+d*5.8+Vector((0, -1.8, 0))
        col = jitter(DLEAF[k % 3], 0.05, r)
        p.bar("Leaf_S2", tuple(top), tuple(mid), 1.3, 0.22, col); p.bar("Leaf_S2", tuple(mid), tuple(tip), 1.0, 0.2, dark(col, 0.88))
    p.box("Leaf_S4", tuple(top+Vector((0, 0.5, 0))), (1.0, 1.0, 1.0), DLEAF[2], 0.25)     # a curled new frond
    return meta(p, kind="scenery")

@piece
def horsetail():
    """a clump of horsetails: tall green stalks banded with dark rings"""
    p = Piece("horsetail"); r = R(1101)
    for k in range(6):
        a = TAU*k/6+r.uniform(-0.3, 0.3); rr = r.uniform(0.3, 1.2); h = r.uniform(3.0, 5.2)
        x, z = math.cos(a)*rr, math.sin(a)*rr; segs = int(h/1.1)
        p.lathe("Stem_S4", [(0.32, 0.0)]+[(0.32 if j % 2 == 0 else 0.3, h*(j+1)/segs) for j in range(segs)]+[(0.0, h+0.4)], 5, DLEAF[1],
                c=(x, 0, z), cap0=False, colf=lambda kk, i, segs=segs: rgb("#2A5A2A") if 0 < i < segs and i % 2 == 0 else DLEAF[i % 2*2])
    return meta(p, kind="scenery")

def din_stone(name, seed, rx, ry, rz, cell):
    p = Piece(name)
    s = K.blob(rx, ry, rz, seed, bump=0.2, freq=0.5, flat=-1)
    def col(x, y, z, n):
        c = mix(DIN_ROCK[3], DIN_ROCK[2], max(0, min(1, (y+0.5)/(ry*cell*2))))
        return mix(c, DIN_M, 0.7) if n[1] > 0.6 else c                     # a fern-green top
    K.voxels(p, "Rock_S2", s, col, cell=cell, origin=(0, cell, 0))
    return meta(p, kind="scenery")
@piece
def din_rock(): return din_stone("din_rock", 1111, 2.2, 1.4, 1.8, 0.9)
@piece
def din_boulder(): return din_stone("din_boulder", 1112, 2.0, 1.6, 1.8, 1.0)

def egg(p, g, c, h, base, spot, seed):
    """an egg h tall standing on c (closed: its bottom tip and top tip are points), a few of its faces spotted"""
    r = R(seed); w = h*0.36
    prof = [(0.0, 0.0), (w*0.72, h*0.08), (w, h*0.3), (w*0.96, h*0.55), (w*0.74, h*0.8), (w*0.4, h*0.95), (0.0, h)]
    p.lathe(g, prof, 8, base, c=c, cap0=False, cap1=False, colf=lambda k, i: spot if (k*3+i) % 7 == 2 and 1 < i < 5 else (dark(base, 0.86) if i <= 1 else (mix(base, WHITE, 0.25) if i >= 5 else base)))

@piece
def egg_nest():
    """a big nest of twigs on the ground with three spotted eggs in it"""
    p = Piece("egg_nest"); r = R(1121)
    p.lathe("Twig_S4", [(4.2, 0.0), (4.4, 0.9), (3.6, 1.7), (2.6, 1.3), (2.4, 0.5)], 12, rgb("#A07A4E"), cap0=False, cap1=True,
            colf=lambda k, i: [rgb("#6E5034"), rgb("#A07A4E"), rgb("#C79E68"), rgb("#8A6440"), rgb("#6E5034")][i] if k % 2 else [rgb("#7A5A3A"), rgb("#B08A5A"), rgb("#D2AC74"), rgb("#94704A"), rgb("#7A5A3A")][i])
    for k in range(5):
        a = r.uniform(0, TAU); p.bar("Twig_S4", (math.cos(a)*3.0, 1.6, math.sin(a)*3.0), (math.cos(a+0.5)*4.6, 1.2, math.sin(a+0.5)*4.6), 0.3, 0.3, rgb("#8A6440"))
    for k, (x, z, col) in enumerate(((-1.0, 0.4, rgb("#BFF0E6")), (1.1, 0.6, rgb("#FFF2C2")), (0.1, -1.0, rgb("#FFD8E8")))):
        egg(p, "Egg_S4", (x, 0.5, z), 3.0, col, rgb("#4FB89A") if k != 1 else rgb("#E8853A"), 1122+k)
    return meta(p, kind="scenery")

@piece
def amber():
    """a cluster of glowing amber crystals bursting from a rock"""
    p = Piece("amber"); r = R(1131)
    p.box("Rock_S2", (0, 0.6, 0), (3.4, 1.2, 2.8), DIN_ROCK[3], 0.3, top=DIN_ROCK[2], skip=("y-",))
    for k in range(5):
        a = TAU*k/5+r.uniform(-0.3, 0.3); lean = r.uniform(0.25, 0.5); h = r.uniform(2.2, 4.2)
        base = Vector((math.cos(a)*0.7, 0.9, math.sin(a)*0.7)); tip = base+Vector((math.cos(a)*lean*h, h, math.sin(a)*lean*h))
        p.bar("Amber_N", tuple(base), tuple(tip), 0.9, 0.9, AMBER if k % 2 else AMBER_L)
        p.box("Amber_N", tuple(tip), (0.55, 0.55, 0.55), AMBER_L, 0.15)
    return meta(p, kind="scenery")

@piece
def din_pond():
    """a round valley pool: blue water with stepping stones and horsetail reeds, in a rim of ferny ground"""
    p = Piece("din_pond"); r = R(1141)
    p.disc("Water_S1", (0, 0.15, 0), "y", 11.0, 0.3, 16, rgb("#3CC0E0"))
    p.lathe("Sand_S2", [(13.5, 0.0), (12.6, 0.7), (11.0, 0.55)], 16, DIN_M, cap0=False, cap1=False, colf=lambda k, i: [DIN_B, DIN_T, DIN_M][i])
    for k in range(5):
        a = TAU*k/5+0.4; rr = 3.0+k*1.2; p.disc("Rock_S2", (math.cos(a)*rr, 0.45, math.sin(a)*rr), "y", r.uniform(1.0, 1.4), 0.6, 7, DIN_ROCK[k % 4])
    for k in range(6):
        a = r.uniform(0, TAU); x, z = math.cos(a)*12.4, math.sin(a)*12.4
        for j in range(3): p.bar("Stem_S4", (x+j*0.4, 0.4, z), (x+j*0.4+r.uniform(-0.3, 0.3), r.uniform(2.4, 3.6), z), 0.3, 0.3, DLEAF[j])
    return meta(p, kind="scenery")

@piece
def spires():
    """the great rock spires behind Dino Valley's den: three tall stepped columns of red-brown stone, ferns on their tops
    and amber glinting in their sides (three free columns: nothing joins them across the top)"""
    p = Piece("spires"); r = R(1151)
    for (cx, cz, H, W) in ((0.0, 0.0, 46.0, 15.0), (-17.0, 6.0, 32.0, 11.0), (16.0, 8.0, 26.0, 10.0)):
        y = 0.0; k = 0
        while y < H-0.1:
            h = min(H-y, r.uniform(6.0, 9.0)); w = W*(1.0-0.35*y/H)+r.uniform(-0.6, 0.6)
            c = jitter(DIN_ROCK[k % 4], 0.04, r)
            p.box("Rock_S1", (cx+r.uniform(-0.6, 0.6), y+h/2, cz), (w, h-0.1, w*0.92), c, 0.5, top=mix(c, WHITE, 0.15), bot=dark(c, 0.8), skip=("y-",) if k == 0 else ())
            if k % 2 == 1: p.box("Amber_N", (cx+w/2, y+h*0.5, cz+r.uniform(-w/4, w/4)), (1.2, 1.8, 1.4), AMBER, 0.3)
            y += h; k += 1
        p.box("Moss_S2", (cx, H+0.5, cz), (W*0.66, 1.2, W*0.6), DIN_M, 0.4, top=DIN_T, skip=("y-",))
    return meta(p, kind="scenery")

def din_hill(seed, w, h):
    p = Piece("din_hill"); r = R(seed); n = 12
    prof = [(w*1.0, 0), (w*0.92, h*0.28), (w*0.72, h*0.62), (w*0.42, h*0.9), (0.0, h)]
    p.lathe("Hill_S1", prof, n, DIN_M, cap0=False, cap1=False, colf=lambda k, i: jitter(mix(DIN_B, DIN_T, i/4), 0.05, R(seed*31+k*7+i)), phase=r.uniform(0, 1))
    return meta(p, kind="scenery")
@piece
def din_hill_a(): return din_hill(1161, 44.0, 28.0)
@piece
def din_hill_b(): return din_hill(1162, 58.0, 36.0)

@piece
def prop_egg():
    """Dino Valley's roll-up prop: a big spotted egg closed on every side, its middle at the origin, because it tumbles on
    a ball and every face shows. Scaled by code to RunRules.HEIGHT.prop (2.6 tall here, as the hay bale)."""
    p = Piece("prop_egg")
    egg(p, "Egg_S4", (0, -1.3, 0), 2.6, rgb("#BFF0E6"), rgb("#2FA88C"), 1171)
    return meta(p, kind="prop")

# =========================================================================================================================
# Storybook Woods (build step 15e): zone 7, built as Dino Valley was. World studs, placed by World.luau from
# config/world.json "zones". Its own colours: a mossy teal-green floor, lilac stone, giant books in candy colours with
# cream pages, teal and lilac toadstools with cream spots, bluebells, and mint and rose in the mouths (BIBLE.md 4's
# Storybook Woods). This game's own storybook world: no cottage, no mushroom houses, no path of crumbs, nothing from any
# tale, book, film or game; no arch and nothing across a top (rule 16).
# =========================================================================================================================
STO_T, STO_M, STO_B = rgb("#A6EFA0"), rgb("#5CC48E"), rgb("#2F8A68")
STO_ROCK = [rgb("#968CB8"), rgb("#7F76A2"), rgb("#ADA5CC"), rgb("#686088")]
SLEAF = [rgb("#2FB89A"), rgb("#239A80"), rgb("#56D4AE")]
COVERS = [rgb("#E8473C"), rgb("#3D8BFF"), rgb("#FFC23D"), rgb("#8A5CFF"), rgb("#2FC87A"), rgb("#FF6FA8")]
PAGES, PAGES_D = rgb("#FFF4DA"), rgb("#E6D4AE")
SBARK, SBARK_D = rgb("#8A5E4A"), rgb("#5E3E34")
CAP_T, CAP_L = rgb("#2FC8C0"), rgb("#B48CFF")
BELL = rgb("#5A7CFF")

def book(p, c, w, h, d, col, rot=0.0, ch=0.15):
    """a closed book lying flat, its middle bottom at c: w along x, h thick, d deep; the cover in col, a band of cream
    pages showing on its +x and -z (front) sides"""
    p.push(c, (0, rot, 0))
    p.box("Book_S2", (0, h/2, 0), (w, h, d), col, ch, top=mix(col, WHITE, 0.18), bot=dark(col, 0.8))
    p.box("Page_S4", (0.12, h/2, -0.12), (w-0.1, h*0.7, d-0.1), PAGES, 0.0, skip=("y-", "y+", "z+", "x-"))
    p.pop()

@piece
def sto_fence():
    """a bay of Storybook Woods' fence round its field: a post of three stacked books, a ribbon rail at two heights, 6
    long (x 0 to 6), its post at x 0"""
    p = Piece("sto_fence")
    for k, (h, col, rot) in enumerate(((1.2, COVERS[1], 0.0), (1.0, COVERS[0], 0.25), (1.1, COVERS[2], -0.15))):
        book(p, (0, sum((1.2, 1.0, 1.1)[:k]), 0), 1.7, h, 1.4, col, rot, 0.1)
    for y in (1.2, 2.5):
        p.box("Ribbon_S2", (3.0, y, 0), (5.3, 0.5, 0.25), COVERS[5], 0.0, top=mix(COVERS[5], WHITE, 0.25), bot=dark(COVERS[5], 0.75), skip=("x+", "x-"))
    return meta(p, kind="field")

@piece
def sto_wall():
    """the low wall between Storybook Woods' chute mouths: giant books lying in stacks, 9 long, 8 tall, 3 deep, moss and
    a toadstool on top"""
    p = Piece("sto_wall"); r = R(1261)
    for (x0, x1) in ((-4.5, 0.1), (0.1, 4.5)):
        y = 0.0; k = int(x0 > 0)
        while y < 7.4:
            h = min(8.0-y, r.uniform(1.6, 2.4))
            book(p, ((x0+x1)/2+r.uniform(-0.2, 0.2), y, 0), x1-x0-0.15, h-0.05, 3.0, COVERS[(k*2+int(y)) % 6], 0.0, 0.12)
            y += h; k += 1
    p.box("Moss_S4", (r.uniform(-2, 2), 8.15, 0), (r.uniform(2.6, 3.6), 0.35, 2.0), STO_M, 0.1, top=STO_T, skip=("y-",))
    p.lathe("Stem_S4", [(0.35, 8.0), (0.3, 9.0)], 6, PAGES, cap0=False, cap1=False)
    p.lathe("Cap_S4", [(0.95, 8.9), (0.8, 9.4), (0.0, 9.8)], 7, CAP_L, cap0=True, cap1=False, colf=lambda k, i: PAGES if i == 1 and k % 2 else [dark(CAP_L, 0.8), CAP_L, CAP_L][i])
    return meta(p, kind="field")

@piece
def sto_mouth(): return hoop("sto_mouth", rgb("#38D6A0"), rgb("#FF6FA8"))

@piece
def sto_cliff(): return cliff_tile("sto_cliff", STO_ROCK, (STO_T, STO_M, STO_B), 1271)

def toadstool(p, c, h, r_, cap, seed):
    """a toadstool on c: a cream stem h tall and a round cap r_ across, a ring of cream spots painted on its faces"""
    x, y, z = c
    p.lathe("Stem_S2", [(r_*0.32, y), (r_*0.26, y+h*0.6), (r_*0.3, y+h)], 7, PAGES, c=(x, 0, z), cap0=False, cap1=False,
            colf=lambda k, i: [PAGES_D, PAGES, PAGES][i])
    prof = [(r_*0.3, y+h-0.1), (r_, y+h+0.1), (r_*0.92, y+h+r_*0.38), (r_*0.6, y+h+r_*0.68), (0.0, y+h+r_*0.8)]
    p.lathe("Cap_S2", prof, 10, cap, c=(x, 0, z), cap0=True, cap1=False, phase=R(seed).uniform(0, 1),
            colf=lambda k, i: PAGES if (i == 2 and k % 2 == 0) or (i == 3 and k % 3 == 1) else [PAGES_D, dark(cap, 0.85), cap, mix(cap, WHITE, 0.15), mix(cap, WHITE, 0.25)][i])

@piece
def toadstool_a():
    """a big teal toadstool with cream spots"""
    p = Piece("toadstool_a"); toadstool(p, (0, 0, 0), 4.2, 3.4, CAP_T, 1281)
    return meta(p, kind="scenery")

@piece
def toadstool_b():
    """a cluster of three small lilac toadstools"""
    p = Piece("toadstool_b")
    for k, (x, z, h, rr) in enumerate(((0, 0, 2.2, 1.6), (1.9, 0.8, 1.4, 1.1), (-1.5, 1.1, 1.0, 0.9))):
        toadstool(p, (x, 0, z), h, rr, CAP_L if k != 1 else CAP_T, 1291+k)
    return meta(p, kind="scenery")

def sto_tree(name, seed, h, rx, ry, crook):
    """a storybook tree: a crooked plum-brown trunk in three leaning pieces and a round teal canopy"""
    p = Piece(name); r = R(seed)
    pts = [(0.0, 0.0, 0.0)]
    for i in range(3):
        a = r.uniform(0, TAU); x, y, z = pts[-1]
        pts.append((x+math.cos(a)*crook, h*(i+1)/3, z+math.sin(a)*crook))
    for i in range(3): p.bar("Trunk_S2", pts[i], pts[i+1], 1.6-0.3*i, 1.6-0.3*i, SBARK if i % 2 else SBARK_D)
    cell = 1.2; cx, cy, cz = pts[-1]; cy += ry*cell*0.6
    s = K.blob(rx, ry, rx, seed, bump=0.25, freq=0.35)
    K.voxels(p, "Leaf_S2", s, canopy(cy-ry*cell, cy+ry*cell, seed, SLEAF), cell=cell, origin=(cx, cy, cz))
    return meta(p, kind="scenery")
@piece
def sto_tree_a(): return sto_tree("sto_tree_a", 1301, 10.0, 4.4, 3.4, 1.2)
@piece
def sto_tree_b(): return sto_tree("sto_tree_b", 1302, 13.0, 3.4, 4.2, 1.6)

@piece
def bluebells():
    """a clump of bluebells: green stems bowed over, a blue bell at each tip"""
    p = Piece("bluebells"); r = R(1311)
    for k in range(5):
        a = TAU*k/5+r.uniform(-0.3, 0.3); rr = r.uniform(0.3, 1.0); h = r.uniform(1.8, 2.8)
        x, z = math.cos(a)*rr, math.sin(a)*rr; tx, tz = x+math.cos(a)*0.8, z+math.sin(a)*0.8
        p.bar("Stem_S4", (x, 0, z), (tx, h, tz), 0.25, 0.25, SLEAF[1])
        p.lathe("Bell_S4", [(0.15, h+0.1), (0.5, h-0.5), (0.6, h-0.9)], 6, BELL, c=(tx, 0, tz), cap0=False, cap1=True,
                colf=lambda kk, i: [mix(BELL, WHITE, 0.2), BELL, dark(BELL, 0.8)][i])
    return meta(p, kind="scenery")

def sto_stone(name, seed, rx, ry, rz, cell):
    p = Piece(name)
    s = K.blob(rx, ry, rz, seed, bump=0.2, freq=0.5, flat=-1)
    def col(x, y, z, n):
        c = mix(STO_ROCK[3], STO_ROCK[2], max(0, min(1, (y+0.5)/(ry*cell*2))))
        return mix(c, STO_M, 0.7) if n[1] > 0.6 else c                     # a mossy top
    K.voxels(p, "Rock_S2", s, col, cell=cell, origin=(0, cell, 0))
    return meta(p, kind="scenery")
@piece
def sto_rock(): return sto_stone("sto_rock", 1321, 2.2, 1.4, 1.8, 0.9)
@piece
def sto_boulder(): return sto_stone("sto_boulder", 1322, 2.0, 1.6, 1.8, 1.0)

@piece
def book_tower():
    """the great stack of giant books behind Storybook Woods' den: books lying one on another, each turned a little, a
    ribbon bookmark hanging down its side and a toadstool on top (one free column: nothing across a top)"""
    p = Piece("book_tower"); r = R(1331)
    y = 0.0; k = 0
    while y < 40.0:
        w = 26.0-y*0.22+r.uniform(-1.2, 1.2); h = r.uniform(4.2, 6.2); d = w*0.72
        book(p, (r.uniform(-0.8, 0.8), y, r.uniform(-0.8, 0.8)), w, h, d, COVERS[k % 6], r.uniform(-0.35, 0.35), 0.4)
        y += h; k += 1
    p.box("Ribbon_S2", (-6.0, y-9.0, -8.5), (2.2, 18.0, 0.3), COVERS[5], 0.0, skip=("y+",))
    toadstool(p, (2.0, y, 0.0), 4.0, 4.0, CAP_T, 1332)
    return meta(p, kind="scenery")

@piece
def sto_pond():
    """a round woodland pool: blue water with lily pads and stepping stones, bluebells round its mossy rim"""
    p = Piece("sto_pond"); r = R(1341)
    p.disc("Water_S1", (0, 0.15, 0), "y", 11.0, 0.3, 16, rgb("#4CB8F0"))
    p.lathe("Sand_S2", [(13.5, 0.0), (12.6, 0.7), (11.0, 0.55)], 16, STO_M, cap0=False, cap1=False, colf=lambda k, i: [STO_B, STO_T, STO_M][i])
    for k in range(5):
        a = TAU*k/5+0.4; rr = 3.0+k*1.2; p.disc("Rock_S2", (math.cos(a)*rr, 0.45, math.sin(a)*rr), "y", r.uniform(1.0, 1.4), 0.6, 7, STO_ROCK[k % 4])
    for k in range(4):
        a = r.uniform(0, TAU); rr = r.uniform(5.0, 9.0); p.disc("Leaf_S4", (math.cos(a)*rr, 0.36, math.sin(a)*rr), "y", r.uniform(1.0, 1.6), 0.12, 8, SLEAF[k % 3])
    for k in range(6):
        a = r.uniform(0, TAU); x, z = math.cos(a)*12.4, math.sin(a)*12.4; h = r.uniform(1.6, 2.4)
        p.bar("Stem_S4", (x, 0.4, z), (x, h, z), 0.25, 0.25, SLEAF[1])
        p.lathe("Bell_S4", [(0.15, h+0.1), (0.5, h-0.4), (0.55, h-0.8)], 6, BELL, c=(x, 0, z), cap0=False, cap1=True)
    return meta(p, kind="scenery")

def sto_hill(seed, w, h):
    p = Piece("sto_hill"); r = R(seed); n = 12
    prof = [(w*1.0, 0), (w*0.92, h*0.28), (w*0.72, h*0.62), (w*0.42, h*0.9), (0.0, h)]
    p.lathe("Hill_S1", prof, n, STO_M, cap0=False, cap1=False, colf=lambda k, i: jitter(mix(STO_B, STO_T, i/4), 0.05, R(seed*31+k*7+i)), phase=r.uniform(0, 1))
    return meta(p, kind="scenery")
@piece
def sto_hill_a(): return sto_hill(1361, 44.0, 30.0)
@piece
def sto_hill_b(): return sto_hill(1362, 58.0, 38.0)

@piece
def prop_book():
    """Storybook Woods' roll-up prop: a closed storybook, its cover all round and its pages on three sides, its middle at
    the origin, because it tumbles on a ball and every face shows. Scaled by code to RunRules.HEIGHT.prop (2.6 tall)."""
    p = Piece("prop_book"); c = COVERS[3]
    for x in (-0.38, 0.38):                                      # the two covers
        p.box("Book_S4", (x, 0, 0), (0.14, 2.6, 2.0), c, 0.05, top=mix(c, WHITE, 0.2), bot=dark(c, 0.8))
    p.box("Book_S4", (0, 0, -0.93), (0.62, 2.6, 0.14), dark(c, 0.9), 0.0, skip=("x+", "x-"))   # the spine
    p.box("Page_S4", (0, 0, 0.05), (0.62, 2.4, 1.86), PAGES, 0.0, skip=("x+", "x-", "z-"))
    p.box("Gold_S4", (0, 0.6, -1.0), (0.66, 0.3, 0.06), rgb("#FFD23F"), 0.0)
    p.box("Gold_S4", (0, -0.6, -1.0), (0.66, 0.3, 0.06), rgb("#FFD23F"), 0.0)
    return meta(p, kind="prop")

# =========================================================================================================================
# The Volcano (build step 15f): zone 8, the last zone, built as Storybook Woods was. World studs, placed by World.luau
# from config/world.json "zones". Its own colours: rusty red-brown ash ground, charcoal-violet basalt, glowing orange and
# yellow lava (Neon), purple-black obsidian, and orange and gold in the mouths (BIBLE.md 4's Volcano). A toy volcano land
# of this game's own: no castle, no skulls, no fire creatures in the scenery; no arch and nothing across a top (rule 16).
# =========================================================================================================================
VOL_T, VOL_M, VOL_B = rgb("#D08A64"), rgb("#A8604A"), rgb("#6E3A30")
VOL_ROCK = [rgb("#4E4858"), rgb("#3C3746"), rgb("#625A6E"), rgb("#2E2A36")]
LAVA, LAVA_L, LAVA_D = rgb("#FF6A1A"), rgb("#FFC83A"), rgb("#F0401A")
OBS, OBS_L = rgb("#3A2A5E"), rgb("#8A64E0")
ASH = rgb("#B8AEB0")
EMBER_LEAF = [rgb("#FF5A2A"), rgb("#FF8A1F"), rgb("#FFC23D")]

@piece
def vol_fence():
    """a bay of the Volcano's fence round its field: a six-sided basalt column post with a glowing ember on its top and
    two rust-red stone rails, 6 long (x 0 to 6), its post at x 0"""
    p = Piece("vol_fence")
    p.lathe("Rock_S2", [(0.75, 0.0), (0.7, 1.6), (0.66, 3.1)], 6, VOL_ROCK[0], cap0=False, cap1=True, colf=lambda k, i: [VOL_ROCK[3], VOL_ROCK[0], VOL_ROCK[2]][i])
    p.box("Lava_N", (0, 3.35, 0), (0.7, 0.5, 0.7), LAVA, 0.15)
    for y in (1.2, 2.5):
        p.box("Rail_S2", (3.0, y, 0), (5.3, 0.5, 0.4), rgb("#B04A30"), 0.0, top=rgb("#D06A44"), bot=rgb("#7A3022"), skip=("x+", "x-"))
    return meta(p, kind="field")

@piece
def vol_wall():
    """the low wall between the Volcano's chute mouths: basalt blocks 9 long, 8 tall, 3 deep, a glowing lava seam
    between its courses and grey ash on top"""
    p = Piece("vol_wall"); r = R(1461)
    for row in range(3):
        off = 1.5 if row % 2 else 0.0
        for x in [-4.5+off+3*k for k in range(4)]:
            x0, x1 = max(-4.5, x), min(4.5, x+3.0)
            if x1-x0 < 0.4: continue
            c = jitter(VOL_ROCK[(row+int(x0+5)) % 4], 0.04, r); y = row*2.67
            p.box("Rock_S2", ((x0+x1)/2, y+1.33, 0), (x1-x0-0.1, 2.5, 3.0), c, 0.18, top=mix(c, WHITE, 0.15), bot=dark(c, 0.8), skip=("y-",) if row == 0 else ())
    for row in (1, 2):
        p.box("Lava_N", (0, row*2.67-0.04, -0.05), (8.8, 0.26, 2.9), LAVA if row == 1 else LAVA_L, 0.0, skip=("x+", "x-", "z+"))
    for k in range(3):
        x = r.uniform(-3.4, 3.4); p.box("Ash_S4", (x, 8.1, r.uniform(-0.5, 0.5)), (r.uniform(1.6, 2.6), 0.4, r.uniform(1.4, 2.2)), ASH, 0.1, top=mix(ASH, WHITE, 0.3), skip=("y-",))
    return meta(p, kind="field")

@piece
def vol_mouth(): return hoop("vol_mouth", rgb("#FF5A1F"), rgb("#FFC23A"))

@piece
def vol_cliff(): return cliff_tile("vol_cliff", VOL_ROCK, (VOL_T, VOL_M, VOL_B), 1471)

def basalt(name, seed, cols):
    """a clump of six-sided basalt columns of different heights, flat-topped, each its own free column (nothing across a
    top), a little ash on the tallest"""
    p = Piece(name); r = R(seed)
    for k, (x, z, h) in enumerate(cols):
        c = jitter(VOL_ROCK[k % 4], 0.04, r)
        p.lathe("Rock_S2", [(1.25, 0.0), (1.2, h)], 6, c, c=(x, 0, z), cap0=False, cap1=True, phase=r.uniform(0, 1),
                colf=lambda kk, i, c=c: dark(c, 0.8) if i == 0 else mix(c, WHITE, 0.12))
    x, z, h = max(cols, key=lambda q: q[2]); p.disc("Ash_S4", (x, h+0.15, z), "y", 0.9, 0.3, 6, ASH)
    return meta(p, kind="scenery")
@piece
def basalt_a(): return basalt("basalt_a", 1481, [(0, 0, 9.0), (2.2, 0.6, 6.5), (-1.2, 1.9, 7.6), (1.0, -2.0, 4.8), (-2.3, -0.9, 3.6)])
@piece
def basalt_b(): return basalt("basalt_b", 1482, [(0, 0, 5.5), (2.1, 0.8, 3.8), (-1.1, 1.8, 2.6)])

@piece
def vent():
    """a small lava vent: a cone of dark rock, an orange glow in its open top"""
    p = Piece("vent")
    p.lathe("Rock_S2", [(3.2, 0.0), (2.6, 1.4), (1.6, 3.0), (1.1, 3.4), (0.8, 3.0)], 8, VOL_ROCK[0], cap0=False, cap1=False, phase=0.2,
            colf=lambda k, i: [VOL_ROCK[3], VOL_ROCK[0], VOL_ROCK[2], LAVA_D, LAVA][i])
    p.disc("Lava_N", (0, 3.0, 0), "y", 0.9, 0.2, 8, LAVA_L)
    return meta(p, kind="scenery")

@piece
def obsidian():
    """a cluster of glossy purple-black obsidian shards with violet edges, growing out of the ash"""
    p = Piece("obsidian"); r = R(1491)
    for k in range(5):
        a = TAU*k/5+r.uniform(-0.3, 0.3); d = 0.0 if k == 0 else r.uniform(1.0, 1.8)
        h = 5.4 if k == 0 else r.uniform(2.4, 4.0); w = 1.2 if k == 0 else r.uniform(0.7, 1.0)
        c = (math.cos(a)*d, 0, math.sin(a)*d); tip = (math.cos(a)*(d+0.8*(k > 0)), h, math.sin(a)*(d+0.8*(k > 0)))
        p.hull("Glass_S4", [(c[0]+w*math.cos(a+TAU*j/5), 0, c[2]+w*math.sin(a+TAU*j/5)) for j in range(5)]
               + [(tip[0]+w*0.5*math.cos(a+TAU*j/5), h*0.8, tip[2]+w*0.5*math.sin(a+TAU*j/5)) for j in range(5)] + [tip],
               lambda q, n_: mix(OBS, OBS_L, max(0, min(1, q[1]/5.4))))
    return meta(p, kind="scenery")

@piece
def char_tree():
    """a charred tree: a crooked black trunk with three bare branches, each tip glowing like an ember"""
    p = Piece("char_tree"); r = R(1501); h = 9.0
    pts = [(0.0, 0.0, 0.0), (0.5, h*0.45, 0.2), (0.1, h*0.8, -0.3)]
    for i in range(2): p.bar("Trunk_S2", pts[i], pts[i+1], 1.4-0.3*i, 1.4-0.3*i, rgb("#3A2E30") if i else rgb("#2A2224"))
    for k in range(3):
        a = TAU*k/3+r.uniform(-0.3, 0.3); base = Vector(pts[1 if k == 0 else 2]); tip = base+Vector((math.cos(a)*3.2, r.uniform(1.6, 2.8), math.sin(a)*3.2))
        p.bar("Trunk_S2", tuple(base), tuple(tip), 0.6, 0.6, rgb("#3A2E30"))
        p.box("Lava_N", tuple(tip), (0.7, 0.7, 0.7), LAVA if k % 2 else LAVA_L, 0.15)
    return meta(p, kind="scenery")

@piece
def ember_bush():
    """a round bush of bright ember-coloured leaves, red at its foot to gold at its top"""
    p = Piece("ember_bush"); cell = 1.0; rx, ry = 2.6, 1.8
    s = K.blob(rx, ry, rx, 1511, bump=0.25, freq=0.4, flat=-1)
    def col(x, y, z, n):
        t = max(0, min(1, (y+0.5)/(ry*cell*2))); c = mix(EMBER_LEAF[0], EMBER_LEAF[1], min(1, t*1.6))
        return mix(c, EMBER_LEAF[2], 0.7) if n[1] > 0.6 else c             # a golden top
    K.voxels(p, "Leaf_S2", s, col, cell=cell, origin=(0, cell, 0))
    return meta(p, kind="scenery")

def vol_stone(name, seed, rx, ry, rz, cell):
    p = Piece(name)
    s = K.blob(rx, ry, rz, seed, bump=0.2, freq=0.5, flat=-1)
    def col(x, y, z, n):
        c = mix(VOL_ROCK[3], VOL_ROCK[2], max(0, min(1, (y+0.5)/(ry*cell*2))))
        return mix(c, ASH, 0.55) if n[1] > 0.6 else c                      # an ashy top
    K.voxels(p, "Rock_S2", s, col, cell=cell, origin=(0, cell, 0))
    return meta(p, kind="scenery")
@piece
def vol_rock(): return vol_stone("vol_rock", 1521, 2.2, 1.4, 1.8, 0.9)
@piece
def vol_boulder(): return vol_stone("vol_boulder", 1522, 2.0, 1.6, 1.8, 1.0)

@piece
def lava_pool():
    """a round pool of glowing lava with dark crust plates floating in it, in a rim of basalt and ash"""
    p = Piece("lava_pool"); r = R(1531)
    p.disc("Lava_N", (0, 0.15, 0), "y", 11.0, 0.3, 16, LAVA)
    p.lathe("Rock_S2", [(13.5, 0.0), (12.6, 0.8), (11.0, 0.6)], 16, VOL_ROCK[0], cap0=False, cap1=False, colf=lambda k, i: [VOL_ROCK[3], VOL_ROCK[2], VOL_ROCK[1]][i])
    for k in range(5):
        a = TAU*k/5+0.4; rr = 2.5+k*1.5; p.disc("Rock_S2", (math.cos(a)*rr, 0.42, math.sin(a)*rr), "y", r.uniform(1.2, 1.8), 0.5, 6, VOL_ROCK[k % 4])
    for k in range(3):
        a = r.uniform(0, TAU); rr = r.uniform(4.0, 8.0); p.disc("Lava_N", (math.cos(a)*rr, 0.34, math.sin(a)*rr), "y", r.uniform(0.8, 1.2), 0.1, 6, LAVA_L)
    return meta(p, kind="scenery")

@piece
def volcano():
    """the great volcano behind the Volcano's den: a tall cone of charcoal rock, its crater open and glowing, three lava
    streams running down its front"""
    p = Piece("volcano"); h = 52.0; w = 36.0
    prof = [(w, 0), (w*0.8, h*0.22), (w*0.56, h*0.5), (w*0.34, h*0.8), (w*0.22, h), (w*0.17, h-3.0)]
    STREAM = (0, 1, 15)                                    # the faces the streams run down (toward -z, the field)
    p.lathe("Hill_S1", prof, 16, VOL_ROCK[0], cap0=False, cap1=False, phase=TAU*0.25-TAU/32,
            colf=lambda k, i: (LAVA if k in STREAM and 1 <= i <= 4 else jitter([VOL_ROCK[3], VOL_ROCK[1], VOL_ROCK[0], VOL_ROCK[2], ASH, LAVA_D][i], 0.03, R(1541*31+k*7+i))))
    p.disc("Lava_N", (0, h-2.8, 0), "y", w*0.18, 0.4, 12, LAVA_L)
    for a in (-0.32, 0.0, 0.32):                           # the streams: glowing bars laid just over the cone's front
        pts = []
        for (rr, y) in prof[:5]:
            pts.append((math.sin(a)*(rr+0.4), y, -math.cos(a)*(rr+0.4)))
        for i in range(4): p.bar("Lava_N", pts[i], pts[i+1], 2.4-0.4*i, 0.5, LAVA if i % 2 else LAVA_L)
    return meta(p, kind="scenery")

def vol_hill(seed, w, h):
    p = Piece("vol_hill"); r = R(seed); n = 12
    prof = [(w*1.0, 0), (w*0.92, h*0.28), (w*0.72, h*0.62), (w*0.42, h*0.9), (0.0, h)]
    p.lathe("Hill_S1", prof, n, VOL_M, cap0=False, cap1=False, phase=r.uniform(0, 1),
            colf=lambda k, i: jitter([VOL_B, VOL_M, VOL_ROCK[2], VOL_ROCK[0], ASH][i], 0.05, R(seed*31+k*7+i)))
    return meta(p, kind="scenery")
@piece
def vol_hill_a(): return vol_hill(1561, 44.0, 30.0)
@piece
def vol_hill_b(): return vol_hill(1562, 58.0, 38.0)

@piece
def prop_lavarock():
    """the Volcano's roll-up prop: a chunky lava rock, black with glowing orange cracks painted round it, closed on every
    side with its middle at the origin, because it tumbles on a ball and every face shows. Scaled by code to
    RunRules.HEIGHT.prop (2.6 tall, as the hay bale)."""
    p = Piece("prop_lavarock")
    prof = [(0.0, -1.3), (0.95, -1.0), (1.3, -0.3), (1.2, 0.4), (0.85, 1.0), (0.0, 1.3)]
    p.lathe("Rock_S4", prof, 7, VOL_ROCK[3], cap0=False, cap1=False, phase=0.3,
            colf=lambda k, i: LAVA if (k*2+i) % 5 == 1 and 0 < i < 5 else (LAVA_L if (k*2+i) % 5 == 3 and i == 2 else [VOL_ROCK[3], VOL_ROCK[1], VOL_ROCK[0], VOL_ROCK[2], VOL_ROCK[0], VOL_ROCK[2]][i]))
    return meta(p, kind="prop")

# ---- the guide (build step 14): the tutorial's and the lessons' way-showing pieces, from Unbox's gear (copied, then
# changed: this kit's groups; no column of light, never a beam) ------------------------------------------------------------
@piece
def chevron():
    """one of the gold chevrons that lie on the ground and flow from the player to the thing (Client/Game/Guide): a fat
    V pointing to -z, a dark edge under a bright top, 2.7 wide. The screen moves fourteen of them every frame."""
    p = Piece("chevron"); G, G2, D = rgb("#FFD23A"), rgb("#FFF0A0"), rgb("#8A4A08"); t, w = 0.62, 1.35
    def vee(g, o, y0, y1, col, top):
        a = [(-w-o, 0.62+o*0.4), (-w-o, 0.62-t-o*1.1), (0, -0.62-o*1.6), (w+o, 0.62-t-o*1.1), (w+o, 0.62+o*0.4), (0, -0.62+t+o*0.7)]
        L, R_ = [a[0], a[1], a[2], a[5]], [a[5], a[2], a[3], a[4]]
        for q in (L, R_):
            p.add(g, [(x, y1, z) for x, z in q][::-1], top); p.add(g, [(x, y0, z) for x, z in q], col)
        for i in range(6):
            (x0, z0), (x1, z1) = a[i], a[(i+1) % 6]; p.add(g, [(x0, y0, z0), (x0, y1, z0), (x1, y1, z1), (x1, y0, z1)][::-1], col)
    vee("Edge_S4", 0.16, 0.0, 0.12, D, D); vee("Top_N", 0.0, 0.10, 0.26, G, G2)
    return meta(p, kind="guide")

@piece
def arrow():
    """the fat gold arrow that bobs over the thing to go to (Client/Game/Guide): points down, its tip at the origin, 5.1
    wide and 4.8 tall, a dark edge, a gold body and a bright middle."""
    p = Piece("arrow"); G, D, W = rgb("#FFC832"), rgb("#7A3E06"), rgb("#FFF6C8")
    shape = [(0, 0), (1.9, 2.1), (0.86, 2.1), (0.86, 4.1), (-0.86, 4.1), (-0.86, 2.1), (-1.9, 2.1)]
    out = [(0, -0.42), (2.55, 2.38), (1.14, 2.38), (1.14, 4.4), (-1.14, 4.4), (-1.14, 2.38), (-2.55, 2.38)]
    p.extrude("Edge_S4", out, -0.42, 0.42, D); p.extrude("Body_S4", shape, -0.62, 0.62, G, rgb("#E89A12"))
    inner = [(0, 0.62), (1.05, 1.78), (0.50, 1.78), (0.50, 3.75), (-0.50, 3.75), (-0.50, 1.78), (-1.05, 1.78)]
    p.extrude("Glow_N", inner, -0.68, 0.68, W)
    return meta(p, kind="guide")

# (build step 22b) the zones' huge walls, the lobby's, and the big rock clusters against them: art/world/walls.py
import walls  # noqa: E402,F401
