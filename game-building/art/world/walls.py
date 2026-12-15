# walls.py: the huge themed walls (three looks a zone, each SEG = 42.5 studs long) and the big rock crags that stand
# against them, as kit pieces. From Roll Up Animals' art/world/walls.py, itself remade from Fight for Animals' wall
# makers. Imported by the last line of pieces.py; not run by itself. Its recipes (cliff, peak, mesa) and palettes are
# the ones to reuse; the per-zone functions show how a zone picks heights and colours.
# Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
# history, kept because they say why, not this game's numbering.
"""The zones' huge walls and the lobby's (build step 22b, 2026-12-12). The reference game's designer, after trying the build: "instead of
fencing around the areas it should have the huge walls like the fight bosses for animals game with models in the floor
up against the wall like how the other game does it. also make the base lobby area have huge walls around too"; asked
where, they chose "Up both sides".

Made again from Fight for Animals' wall makers (Fight for Animals' art/map/fbe_world.py cliff_z, cliff_x,
peak_wall and wall_piece; sar/sarprops.py mesa), read and never written to (CLAUDE.md rule 6), as this kit's pieces: its
walls were plain Parts, these are vertex-coloured meshes drawn with the stud variants, so nothing is modelled for the
studs and a piece costs a few hundred triangles. The recipes are its: a studded cliff of three tiers stepping up away
from the field, a lip of the top colour over the face, drips down it and darker strata across it; a stepped mountain
narrowing to its top, snow from part way up; a striped mesa. Every piece here is scaled for this game's wider field
(Fight for Animals' lane is 128 across, this game's walls stand 220 apart), and nothing is see-through: its glass ice
and waterfalls are opaque here (CLAUDE.md rule 16).

A wall piece: SEG studs along its x (centred), standing on y = 0, its face toward the field at z = 0 (the kit's front,
-z) and its body going back (+z). World.luau stands eight a side along each zone, faces turned to the field, from the
field's front edge back to the next zone's cliff (config/world.json "cliffwalls"), and the lobby's round the home
floor. A wall is solid (rule 16's edge walls): World puts an unseen collider along its face.
Edge pieces (`*_crag_*`): big rock clusters for the strip between the field and the wall, the big things against the
wall in front of which the smaller pieces stand (config/world.json "edge")."""
import math, random
from pieces import piece, meta, PIECES, dark, Piece, K, rgb, mix, TAU
import pieces as PC

SEG = 42.5   # a wall piece's length: eight to a zone's 340 studs (each zone is 340 behind the last)

def _pick(rnd, pal, j=0.04):
    c = rnd.choice(pal); k = 1+rnd.choice((-1, 0, 1))*j
    return tuple(max(0.0, min(1.0, v*k)) for v in c)

def bx(p, g, x0, x1, y0, y1, z0, z1, col, grad=0.78, skip=()):
    """a box from its extents, lighter at its top"""
    x0, x1 = min(x0, x1), max(x0, x1); y0, y1 = min(y0, y1), max(y0, y1); z0, z1 = min(z0, z1), max(z0, z1)
    top = tuple(min(1.0, v*1.04) for v in col); bot = dark(col, grad) if grad else None
    p.box(g, ((x0+x1)/2, (y0+y1)/2, (z0+z1)/2), (x1-x0, y1-y0, z1-z0), col, top=top if grad else None, bot=bot, skip=skip)

# ---- the recipes --------------------------------------------------------------------------------------------------------
def cliff(p, rnd, L, H, rock, top, tiers=((1.0, 18, 0), (1.25, 16, 14), (1.5, 16, 26)), drips=6, strata=3, vines=None,
          split=True, lip=True):
    """Fight for Animals' cliff_z: tiers (height share, depth, start back from the face), each with a top of the top
    colour; a lip over the first tier's face; drips (or vines) hanging from it; darker strata across the face. With
    split, a tier's top steps once along the piece. Returns the first tier's height."""
    hs = []
    for ti, (hf, d, off) in enumerate(tiers):
        h = round(H*hf); last = ti == len(tiers)-1
        cuts = [-L/2, L/2]
        if split and ti > 0: cuts = [-L/2, rnd.uniform(-L*0.2, L*0.2), L/2]
        for k in range(len(cuts)-1):
            hh = h+(0 if k == 0 else rnd.choice((-4, -2, 2, 4)))
            bx(p, "Rock_S1", cuts[k], cuts[k+1], 0, hh, off, off+d, _pick(rnd, rock), skip=("y-",) if last else ("y-", "z+"))
            bx(p, "Top_S2", cuts[k]-(0.3 if k == 0 else 0), cuts[k+1]+(0.3 if k == len(cuts)-2 else 0), hh, hh+2, off-0.6*(ti == 0)-0.01*k,
               off+d, _pick(rnd, top), grad=0.9, skip=("y-",))
        hs.append(h)
    for ti in range(1, len(tiers)):                      # shorter drips off each higher tier's edge
        off = tiers[ti][2]
        for _ in range(max(1, drips//2)):
            vL = rnd.uniform(1.5, 3.5); w = rnd.uniform(1.4, 2.8); x = rnd.uniform(-L/2+2, L/2-2)
            bx(p, "Trim_P", x-w/2, x+w/2, hs[ti]-vL, hs[ti]+0.4, off-0.9, off-0.1, _pick(rnd, top if vines is None else vines, 0.06),
               grad=0.8, skip=("z+",))
    h0 = hs[0]
    if lip:
        bx(p, "Top_S2", -L/2, L/2, h0-1.2, h0+0.2, -1.4, -0.4, _pick(rnd, top), grad=0.85, skip=("z+",))
    for _ in range(drips):
        if vines is None:
            vL = rnd.uniform(1.8, 5.0); w = rnd.uniform(1.5, 3.2); col = _pick(rnd, top, 0.06)
        else:
            vL = rnd.uniform(8, h0*0.7); w = rnd.uniform(0.7, 1.1); col = _pick(rnd, vines, 0.06)
        x = rnd.uniform(-L/2+2, L/2-2)
        bx(p, "Trim_P", x-w/2, x+w/2, h0-1.2-vL, h0-1.2, -1.0, -0.2, col, grad=0.8, skip=("z+",))
    for _ in range(strata):
        y = rnd.uniform(5, h0-7); w = rnd.uniform(6, 14); x = rnd.uniform(-L/2+w/2+1, L/2-w/2-1)
        bx(p, "Trim_P", x-w/2, x+w/2, y, y+rnd.choice((1.0, 1.4)), -0.45, 0.0, dark(rock[0], 0.8), grad=0, skip=("z+",))
    return hs

def peak(p, rnd, L, w, h, rock, snow=None, snow_from=0.5, steps=7):
    """Fight for Animals' peak_wall: a stepped mountain, its bottom step's face flush with the wall and as long as the
    piece, the steps above it narrowing toward the middle of its base. Returns a step's height."""
    sh = h/steps; p.steps = []
    for k in range(steps):
        t = k/steps
        ww = max(4.0, w*(1-t)**1.1); dd = L if k == 0 else max(4.0, L*(1-t)**1.1)
        col = _pick(rnd, snow) if snow is not None and t >= snow_from else _pick(rnd, rock)
        ox = 0.0 if k == 0 else rnd.uniform(-0.05, 0.05)*L; oz = 0.0 if k == 0 else rnd.uniform(-0.04, 0.04)*w
        g = "Top_S2" if snow is not None and t >= snow_from else "Rock_S1"
        zc = w/2+oz
        bx(p, g, ox-dd/2, ox+dd/2, sh*k, sh*(k+1), zc-ww/2, zc+ww/2, col, grad=0.86, skip=("y-",))
        p.steps.append((ox-dd/2, ox+dd/2, zc-ww/2))   # (each step's two ends along the wall, and its face)
    return sh

def mesa(p, rnd, L, w, h, bands, cap, tiers=3):
    """Fight for Animals' mesa, against the wall: striped tiers each a little smaller (the face of each set back), a
    flat top. Returns its height."""
    yy = 0.0
    for k in range(tiers):
        hh = round(h/tiers); ww = max(4.0, w*(1-0.18*k)); dd = max(4.0, L*(1-0.18*k)) if k else L
        n = max(1, int(hh//4)); zc = w/2
        for s in range(n):
            j = rnd.uniform(-0.5, 0.5) if k else 0.0
            bx(p, "Rock_S1", j-dd/2, j+dd/2, yy+s*hh/n, yy+(s+1)*hh/n, zc-ww/2, zc+ww/2, bands[(k*3+s) % len(bands)], grad=0.92, skip=("y-",))
        yy += hh
    ww = max(4.0, w*(1-0.18*(tiers-1)))-2; dd = max(4.0, L*(1-0.18*(tiers-1)))-2
    bx(p, "Top_S2", -dd/2, dd/2, yy, yy+1.2, w/2-ww/2, w/2+ww/2, cap, grad=0.9, skip=("y-",))
    return yy

# ---- small things on a wall -------------------------------------------------------------------------------------------
def tuft_row(p, rnd, L, y, z, cols, n=8, big=1.0):
    """a row of leafy tufts along a ledge's front edge (a fern lip)"""
    for _ in range(n):
        x = rnd.uniform(-L/2+1.5, L/2-1.5); s = rnd.uniform(1.6, 3.0)*big
        bx(p, "Leaf_S4", x-s/2, x+s/2, y, y+s*rnd.uniform(0.6, 1.1), z-s/2, z+s/2, _pick(rnd, cols), grad=0.75, skip=("y-",))

def crown_tree(p, rnd, x, y, z, R, trunk, leaves):
    """a blocky crown tree standing on a ledge: a trunk and three stacked leafy blocks"""
    th = R*1.2
    bx(p, "Wood_S4", x-1.1, x+1.1, y, y+th, z-1.1, z+1.1, trunk, skip=("y-",))
    for k, (s, dy) in enumerate(((1.0, 0.0), (0.78, 0.55), (0.5, 1.0))):
        r = R*s; yy = y+th+dy*R*0.9
        bx(p, "Leaf_S4", x-r, x+r, yy-R*0.35, yy+R*0.35, z-r, z+r, _pick(rnd, leaves), grad=0.72)

def boulder(p, rnd, x, z, s, rock, cap=None, y=0.0):
    """a blocky boulder half sunk at a wall's foot or on a ledge"""
    w, h, d = s*rnd.uniform(0.9, 1.3), s*rnd.uniform(0.6, 0.9), s*rnd.uniform(0.8, 1.1)
    bx(p, "Rock_S2", x-w/2, x+w/2, y-0.5, y+h, z-d/2, z+d/2, _pick(rnd, rock), skip=("y-",))
    if cap is not None:
        bx(p, "Top_S2", x-w/2+0.3, x+w/2-0.3, y+h, y+h+0.8, z-d/2+0.3, z+d/2-0.3, _pick(rnd, cap), grad=0.9, skip=("y-",))

def fall(p, x, y0, y1, w, col, foam, z=-0.35, neon=False):
    """a fall down the face, opaque (nothing see-through), with a pool of foam at its foot"""
    g = "Lava_N" if neon else "Water_P"
    bx(p, g, x-w/2, x+w/2, y0, y1, z-0.6, z, col, grad=0 if neon else 0.85, skip=("z+",))
    bx(p, g, x-w*0.18, x+w*0.18, y0, y1-1, z-0.9, z-0.6, foam if not neon else col, grad=0, skip=("z+",))
    bx(p, g, x-w/2-2, x+w/2+2, -0.2, 0.25, z-5, z-0.2, foam, grad=0, skip=("y-",))

# ---- the palettes (each zone's own colours, BIBLE.md 4; Fight for Animals' where it had them) --------------------------
DIRT_WALL = [rgb("#a0653a"), rgb("#965d34"), rgb("#a96d40")]       # Fight for Animals' yard cliffs (Steal a Ride's)
GRASS_TOP = [rgb("#5ccc33"), rgb("#52c02d"), rgb("#63d43a")]
FLOWERS = [rgb("#FF5FA8"), rgb("#FFD23F"), rgb("#FFFFFF"), rgb("#FF8A1F")]
SAV_TOP = [PC.SAV_T, PC.SAV_M, rgb("#EFC96A")]
SAV_BANDS = [PC.SAND_ROCK[0], PC.SAND_ROCK[1], PC.SAND_ROCK[2], PC.SAND_ROCK[3]]
JUN_ROCK = [rgb("#6e6450"), rgb("#625946"), rgb("#7a6f58")]       # Fight for Animals' jungle cliffs
JUN_MOSS = [rgb("#3f8a2e"), rgb("#357a27"), rgb("#4a9a35")]
JUN_VINE = [rgb("#2b8f17"), rgb("#247f15"), rgb("#2f9a1a")]
JUN_CROWN = [rgb("#2c7a20"), rgb("#3f9a2e"), rgb("#5cbf3a")]
STONE = [rgb("#6f7479"), rgb("#5d6267"), rgb("#80858a")]
SNOW_ROCK = [rgb("#8fa3b5"), rgb("#7d93a6"), rgb("#9fb2c3")]      # Fight for Animals' arctic peaks
SNOWS = [rgb("#f4f9ff"), rgb("#e8f1fb"), rgb("#fdfeff")]
ICES = [rgb("#a8d8f5"), rgb("#8cc8ee"), rgb("#c0e6fb")]
DES_BANDS = [rgb("#e07b39"), rgb("#d36f30"), rgb("#f0b070"), rgb("#b5542a"), rgb("#e88a47"), rgb("#f3d39a")]
DES_CAP = rgb("#f2c46b")
DIN_ROCK = PC.DIN_ROCK
DIN_FERN = [rgb("#3FB44E"), rgb("#2E9440"), rgb("#62CC52")]
STO_ROCK = PC.STO_ROCK
STO_MOSS = [rgb("#4cc9a0"), rgb("#3db08a"), rgb("#62d8b0")]
BASALT = [rgb("#2b2626"), rgb("#352f2f"), rgb("#3a3440")]           # Fight for Animals' volcano peaks
ASHES = [rgb("#8a8790"), rgb("#7a7680"), rgb("#9a96a0")]
LAVA, LAVA_HOT = rgb("#ff6a1c"), rgb("#ffb02e")
WATER, FOAM = rgb("#4fb3ff"), rgb("#e8f6ff")

# ---- the walls, three looks a zone ---------------------------------------------------------------------------------------
def _wall(prefix, build):
    for v, seed in (("a", 1), ("b", 2), ("c", 3)):
        def f(v=v, seed=seed):
            p = Piece("%s_cliffwall_%s" % (prefix, v)); rnd = random.Random(sum(map(ord, prefix))*101+seed)
            top = build(p, rnd, v)
            return meta(p, kind="wall", seg=SEG, top=top)
        PIECES["%s_cliffwall_%s" % (prefix, v)] = f

def _farm(p, rnd, v):
    """the Sunny Farm's (and, smaller, the lobby's): Steal a Ride's yard cliffs, brown studded dirt topped with grass"""
    H = {"a": 50, "b": 58, "c": 64}[v]
    hs = cliff(p, rnd, SEG, H, DIRT_WALL, GRASS_TOP, drips=8, strata=5)
    for _ in range(2):                                   # bushes on the ledges
        k = rnd.choice((1, 2)); y = hs[k]+2; z = (14, 26)[k-1]+rnd.uniform(5, 10); x = rnd.uniform(-SEG/2+5, SEG/2-5)
        for j in range(3):
            s = rnd.uniform(3.0, 4.6); dx = rnd.uniform(-2.5, 2.5)
            bx(p, "Leaf_S4", x+dx-s/2, x+dx+s/2, y, y+s*0.8, z-s/2, z+s/2, _pick(rnd, PC.LEAF), grad=0.72, skip=("y-",))
    for _ in range(5):                                   # flowers in the grass of the first ledge
        x = rnd.uniform(-SEG/2+2, SEG/2-2); y = hs[0]+2; z = rnd.uniform(1, 12)
        bx(p, "Leaf_S4", x-0.5, x+0.5, y, y+0.9, z-0.5, z+0.5, rnd.choice(FLOWERS), grad=0, skip=("y-",))
    if v != "a":                                         # a grey boulder half sunk in the foot of the face
        boulder(p, rnd, rnd.uniform(-SEG/2+6, SEG/2-6), -1.5, rnd.uniform(5, 8), STONE, GRASS_TOP)
    return hs[-1]+2
_wall("farm", _farm)

def _sav(p, rnd, v):
    """the Savanna's: red sandstone in bands, golden grass on top, an acacia on a ledge"""
    H = {"a": 52, "b": 60, "c": 68}[v]; hs = []
    for ti, (hf, d, off) in enumerate(((1.0, 18, 0), (1.22, 16, 14), (1.45, 16, 26))):
        h = round(H*hf); n = max(2, int(h//6)); last = ti == 2
        for s in range(n):
            bx(p, "Rock_S1", -SEG/2-(0.3 if s % 2 else 0), SEG/2+(0.3 if s % 2 else 0), h*s/n, h*(s+1)/n, off-(0.25 if s % 2 else 0), off+d,
               SAV_BANDS[(s+ti) % len(SAV_BANDS)], grad=0.93, skip=("y-",) if last else ("y-", "z+"))
        bx(p, "Top_S2", -SEG/2-0.3, SEG/2+0.3, h, h+2, off-0.8*(ti == 0), off+d, _pick(rnd, SAV_TOP), grad=0.9, skip=("y-",))
        hs.append(h)
    for _ in range(6):                                   # golden grass hanging over the first edge
        x = rnd.uniform(-SEG/2+2, SEG/2-2); vL = rnd.uniform(1.5, 4.0); w = rnd.uniform(1.4, 2.8)
        bx(p, "Trim_P", x-w/2, x+w/2, hs[0]-vL, hs[0]+0.5, -1.4, -0.6, _pick(rnd, SAV_TOP), grad=0.8, skip=("z+",))
    if v != "c":                                         # an acacia on a ledge: a trunk and a flat canopy
        k = 1 if v == "a" else 2; y = hs[k]+2; z = (14, 26)[k-1]+rnd.uniform(6, 10); x = rnd.uniform(-SEG/2+8, SEG/2-8)
        bx(p, "Wood_S4", x-0.9, x+0.9, y, y+9, z-0.9, z+0.9, PC.BARK, skip=("y-",))
        bx(p, "Leaf_S4", x-7, x+7, y+9, y+11.2, z-5, z+5, _pick(rnd, PC.ACACIA), grad=0.75)
        bx(p, "Leaf_S4", x-4.5, x+4.5, y+11.2, y+12.6, z-3.5, z+3.5, _pick(rnd, PC.ACACIA), grad=0.8)
    return hs[-1]+2
_wall("sav", _sav)

def _jun(p, rnd, v):
    """the Jungle's: mossy rock in tiers, vines down the face, a crown tree on the top ledge, now and then a carved face"""
    H = {"a": 64, "b": 72, "c": 78}[v]
    hs = cliff(p, rnd, SEG, H, JUN_ROCK, JUN_MOSS, tiers=((0.75, 20, 0), (1.0, 18, 14), (1.25, 18, 28)), drips=5, strata=2, vines=JUN_VINE)
    for _ in range(4):                                   # moss drips as well as the vines
        x = rnd.uniform(-SEG/2+2, SEG/2-2); vL = rnd.uniform(1.5, 4.0); w = rnd.uniform(1.5, 3)
        bx(p, "Trim_P", x-w/2, x+w/2, hs[0]-1.2-vL, hs[0]-1.2, -1.0, -0.2, _pick(rnd, JUN_MOSS), grad=0.8, skip=("z+",))
    crown_tree(p, rnd, rnd.uniform(-SEG/2+9, SEG/2-9), hs[2]+2, 28+rnd.uniform(6, 10), rnd.uniform(7, 9), PC.JBARK, JUN_CROWN)
    tuft_row(p, rnd, SEG, hs[0]+2, 1.5, PC.JLEAF, n=6)
    if v == "c":                                         # a carved stone face set in the cliff
        x = rnd.uniform(-8, 8); y0 = 10
        bx(p, "Rock_S2", x-6, x+6, y0, y0+14, -1.2, 0.0, _pick(rnd, STONE), skip=("z+",))
        for u in (-1, 1):
            bx(p, "Trim_P", x+u*3-1.2, x+u*3+1.2, y0+8, y0+10.4, -1.6, -1.2, rgb("#2a2418"), grad=0, skip=("z+",))
        bx(p, "Trim_P", x-3.2, x+3.2, y0+3, y0+4.6, -1.6, -1.2, rgb("#2a2418"), grad=0, skip=("z+",))
        bx(p, "Top_S2", x-7, x+7, y0+13, y0+15, -2.0, 0.0, _pick(rnd, JUN_MOSS), grad=0.85, skip=("z+",))
    return hs[-1]+2
_wall("jun", _jun)

def _fro(p, rnd, v):
    """the Frozen Peaks': stepped snow peaks, icicles off the first step, a frozen fall now and then (opaque ice)"""
    h = {"a": 126, "b": 140, "c": 156}[v]
    sh = peak(p, rnd, SEG, 64, h, SNOW_ROCK, snow=SNOWS, snow_from=0.43, steps=7)
    bx(p, "Top_S2", -SEG/2, SEG/2, sh-0.4, sh+1.0, 1.0, 5.5, _pick(rnd, SNOWS), grad=0.9, skip=("y-",))   # snow on the first ledge
    for _ in range(7):                                   # icicles hanging off it
        x = rnd.uniform(-SEG/2+1.5, SEG/2-1.5); iL = rnd.uniform(2.5, 7.0)
        p.push((x, sh-0.4, -0.6)); p.lathe("Ice_S4", [(0.0, -iL), (0.9, 0.0)], 4, _pick(rnd, ICES), cap0=False, cap1=True); p.pop()
    if v == "b":
        fall(p, rnd.uniform(-8, 8), 0.0, sh-0.4, 7, ICES[0], ICES[2])
    if v != "a":
        boulder(p, rnd, rnd.uniform(-SEG/2+6, SEG/2-6), -1.0, rnd.uniform(4, 7), SNOW_ROCK, SNOWS)
    return h
_wall("fro", _fro)

def _des(p, rnd, v):
    """the Desert's: a striped mesa against the field, now and then a cliff dwelling, dry vines"""
    h = {"a": 78, "b": 90, "c": 102}[v]
    top = mesa(p, rnd, SEG, 48, h, DES_BANDS, DES_CAP, tiers=3)
    if v != "a":                                         # a cliff dwelling: dark doorways over a ledge
        y0 = rnd.choice((8, 14))
        for k in range(3):
            x = (k-1)*8+rnd.uniform(-1, 1)
            bx(p, "Trim_P", x-1.6, x+1.6, y0+1, y0+6, -0.5, 0.0, rgb("#3a2418"), grad=0, skip=("z+",))
        bx(p, "Rock_S2", -14, 14, y0-0.6, y0+0.6, -2.4, 0.0, DES_CAP, grad=0.85)
    for _ in range(3):                                   # dry vines down the face
        vL = rnd.uniform(6, 14); x = rnd.uniform(-SEG/2+3, SEG/2-3); y1 = rnd.uniform(18, 30)
        bx(p, "Trim_P", x-0.25, x+0.25, y1-vL, y1, -0.6, -0.1, _pick(rnd, [rgb("#8a7a3a"), rgb("#766a30")]), grad=0.8, skip=("z+",))
    return top+1.2
_wall("des", _des)

def _din(p, rnd, v):
    """Dino Valley's: red-brown tiers under a lip of ferns, vines, amber in the rock, a waterfall now and then"""
    H = {"a": 58, "b": 66, "c": 74}[v]
    hs = cliff(p, rnd, SEG, H, DIN_ROCK, [PC.DIN_M, PC.DIN_B, PC.DIN_T], tiers=((0.8, 20, 0), (1.05, 18, 14), (1.3, 18, 28)),
               drips=4, strata=2, vines=[PC.VINE, dark(PC.VINE, 0.85)])
    for k, z in ((0, 1.2), (1, 15.2), (2, 29.2)):
        tuft_row(p, rnd, SEG, hs[k]+2, z, DIN_FERN, n=7 if k == 0 else 4, big=1.3)
    for _ in range(3):                                   # amber set in the rock
        x = rnd.uniform(-SEG/2+3, SEG/2-3); y = rnd.uniform(6, hs[0]-8); s = rnd.uniform(1.4, 2.4)
        bx(p, "Rock_S4", x-s/2, x+s/2, y, y+s*1.3, -0.7, 0.0, rnd.choice([PC.AMBER, PC.AMBER_L]), grad=0.8, skip=("z+",))
    if v == "c":
        fall(p, rnd.uniform(-8, 8), 0.0, hs[0]-1.0, 7, WATER, FOAM)
    return hs[-1]+2
_wall("din", _din)

def _sto(p, rnd, v):
    """Storybook Woods': lilac stone in tiers under teal moss, toadstools on the ledges, now and then a little door"""
    H = {"a": 56, "b": 64, "c": 70}[v]
    hs = cliff(p, rnd, SEG, H, STO_ROCK, STO_MOSS, drips=6, strata=2)
    for _ in range(3):                                   # toadstools on the ledges
        k = rnd.choice((0, 1, 2)); y = hs[k]+2; z = (0, 14, 26)[k]+rnd.uniform(3, 10); x = rnd.uniform(-SEG/2+4, SEG/2-4); s = rnd.uniform(1.0, 1.6)
        bx(p, "Wood_S4", x-0.7*s, x+0.7*s, y, y+3*s, z-0.7*s, z+0.7*s, PC.PAGES, skip=("y-",))
        bx(p, "Leaf_S4", x-2.2*s, x+2.2*s, y+3*s, y+4.4*s, z-2.2*s, z+2.2*s, rnd.choice([PC.RED, PC.CAP_T, PC.CAP_L]), grad=0.8)
        for dx, dz in ((-1, -1), (1, 0.4), (0, 1.2)):
            bx(p, "Trim_P", x+dx*s-0.4, x+dx*s+0.4, y+4.4*s, y+4.4*s+0.3, z+dz*s-0.4, z+dz*s+0.4, (1, 1, 1), grad=0, skip=("y-",))
    if v == "c":                                         # a little round-topped door in the foot of the face
        x = rnd.uniform(-10, 10)
        bx(p, "Rock_S2", x-4.2, x+4.2, 0, 10.2, -0.8, 0.0, _pick(rnd, STO_ROCK), skip=("z+", "y-"))
        bx(p, "Wood_S4", x-3, x+3, 0, 7, -1.1, -0.8, PC.SBARK, grad=0.8, skip=("z+", "y-"))
        bx(p, "Wood_S4", x-2, x+2, 7, 8.6, -1.1, -0.8, PC.SBARK, grad=0.8, skip=("z+",))
        bx(p, "Trim_P", x+1.6, x+2.4, 3.2, 4.0, -1.5, -1.1, PC.YELLOW, grad=0, skip=("z+",))
    return hs[-1]+2
_wall("sto", _sto)

def _vol(p, rnd, v):
    """the Volcano's: stepped basalt peaks, lava falls down the face and glowing veins (Neon), ash on the steps"""
    h = {"a": 96, "b": 110, "c": 124}[v]
    sh = peak(p, rnd, SEG, 58, h, BASALT, snow=ASHES, snow_from=0.72, steps=6)
    bx(p, "Top_S2", -SEG/2, SEG/2, sh-0.4, sh+0.8, 1.0, 5.0, _pick(rnd, ASHES), grad=0.9, skip=("y-",))
    if v != "b":                                         # a lava fall down three steps' faces, pooling at the foot
        w = rnd.uniform(4.5, 6.5); x = rnd.uniform(-5, 5)
        for k in range(3):
            x0, x1, zf = p.steps[k]; xx = max(x0+w, min(x1-w, x))
            bx(p, "Lava_N", xx-w/2, xx+w/2, sh*k, sh*(k+1)+0.4, zf-0.6, zf, LAVA, grad=0, skip=("z+",))
            bx(p, "Lava_N", xx-w*0.18, xx+w*0.18, sh*k, sh*(k+1), zf-0.9, zf-0.6, LAVA_HOT, grad=0, skip=("z+",))
            if k:                                        # where it runs over the step below
                px0, px1, pzf = p.steps[k-1]
                bx(p, "Lava_N", xx-w/2, xx+w/2, sh*k-0.2, sh*k+0.3, pzf-0.6, zf, LAVA, grad=0, skip=("y-",))
        bx(p, "Lava_N", x-w/2-2.5, x+w/2+2.5, -0.2, 0.25, -6.0, -0.2, LAVA_HOT, grad=0, skip=("y-",))
    for _ in range(rnd.randint(3, 5)):                   # glowing veins
        x = rnd.uniform(-SEG/2+2, SEG/2-2); y = rnd.uniform(3, sh-4); vL = rnd.uniform(3, 8); a = rnd.uniform(-0.5, 0.5)
        p.push((x, y, -0.15), (0, 0, a)); bx(p, "Lava_N", -0.25, 0.25, -vL/2, vL/2, -0.5, 0.0, LAVA, grad=0, skip=("z+",)); p.pop()
    return h
_wall("vol", _vol)

# ---- the edge: big rock clusters against each zone's wall ----------------------------------------------------------------
def _crag(prefix, rock, cap):
    for v, seed in (("a", 11), ("b", 12)):
        def f(v=v, seed=seed):
            p = Piece("%s_crag_%s" % (prefix, v)); rnd = random.Random(sum(map(ord, prefix))*101+seed)
            n = 4 if v == "a" else 5
            for k in range(n):
                s = rnd.uniform(5, 9)*(1.6 if k == 0 else 1.0); x = rnd.uniform(-6, 6) if k else 0.0; z = rnd.uniform(-4, 4) if k else 0.0
                w, h, d = s*rnd.uniform(0.9, 1.2), s*rnd.uniform(0.8, 1.3), s*rnd.uniform(0.8, 1.1)
                c = _pick(rnd, rock)
                p.box("Rock_S2", (x, (h-0.5)/2, z), (w, h+0.5, d), c, min(1.2, s*0.12), top=tuple(min(1, v*1.05) for v in c), bot=dark(c, 0.74), skip=("y-",))
                if cap is not None:
                    bx(p, "Top_S2", x-w/2-0.3, x+w/2+0.3, h, h+1.0, z-d/2-0.3, z+d/2+0.3, _pick(rnd, cap), grad=0.9, skip=("y-",))
            return meta(p, kind="edge")
        PIECES["%s_crag_%s" % (prefix, v)] = f
for _pre, _rock, _cap in (("farm", DIRT_WALL, GRASS_TOP), ("sav", SAV_BANDS, SAV_TOP), ("jun", JUN_ROCK, JUN_MOSS), ("fro", SNOW_ROCK, SNOWS),
                          ("des", DES_BANDS[:4], [DES_CAP]), ("din", DIN_ROCK, DIN_FERN), ("sto", STO_ROCK, STO_MOSS), ("vol", BASALT, ASHES)):
    _crag(_pre, _rock, _cap)

WALL_PIECES = [n for n in PIECES if "_cliffwall_" in n or "_crag_" in n]
