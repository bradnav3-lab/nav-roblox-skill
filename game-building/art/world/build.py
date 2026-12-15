# build.py: builds the world packs, one FBX per pack (art/world/build/pack_<name>.fbx, meshes named <piece>__<group>)
# and art/world/build/pieces.json (triangles, boxes, meta, z-fights left). From Roll Up Animals.
# Run: tools/one_blender.sh -P art/world/build.py -- [pack ...]     (no pack names = every pack)
# Edit PACKS for your own game: one pack per zone keeps an upload small and a rebuild cheap.
# Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
# history, kept because they say why, not this game's numbering.
"""Build the world's packs (build step 6): tools/one_blender.sh -P art/world/build.py -- [pack ...]
-> art/world/build/pack_<name>.fbx (one Model asset each; meshes named <piece>__<group>), art/world/build/pieces.json
(each piece's triangles, its meshes' boxes, its meta, and the z-fights the kit's zfix found and left).
Copied in method from Unbox An Animal's art/map/build_packs.py (packs of named meshes, each box centred on the stud grid)."""
import json, math, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(os.path.dirname(HERE), "kit"))
import studkit as K, pieces
OUT = os.path.join(HERE, "build"); os.makedirs(OUT, exist_ok=True)
PACKS = {
    "plot": ["ring", "pad", "cannon", "sign_frame", "board_frame", "best_post", "plot_edge", "shop_sign"],
    "wheels": ["wheel_%d" % t for t in range(1, 11)],
    "fences": ["fence_%d" % f for f in range(1, 8)],
    "balls": ["ball_%d" % b for b in range(1, len(pieces.BALLS)+1)],
    "lobby": ["shop_wheels", "shop_balls", "hedge", "flower_bed"],
    # (build step 23c) the SELL shop where the Daily Ball stand stood, and its shopkeeper
    "sell": ["shop_sell", "shop_keeper"],
    "farm": ["field_fence", "hay_wall", "mouth", "cliff", "tree_a", "tree_b", "tree_c", "bush", "hay_bale", "prop_bale", "hay_stack", "sunflowers",
             "pumpkins", "barn", "silo", "windmill", "hill_a", "hill_b", "rock"],
    "pipes": [n for n in pieces.PIECES if n.startswith("pipe_") and not n.startswith("pipe_z")],
    # (build step 11a) the Savanna: its edges, cliff, land, prop and its own mouths' pipes
    "savanna": ["sav_fence", "sav_wall", "sav_mouth", "sav_cliff", "acacia_a", "acacia_b", "baobab", "termite_mound", "tall_grass",
                "sav_rock", "sav_boulder", "sav_hill_a", "sav_hill_b", "watering_hole", "prop_shrub"]
               + [n for n in pieces.PIECES if n.startswith("pipe_z2_")],
    # (build step 15a) the Jungle: its edges, cliff, land, prop and its own mouths' pipes
    "jungle": ["jun_fence", "jun_wall", "jun_mouth", "jun_cliff", "palm_a", "palm_b", "jungle_tree", "kapok", "fern", "jun_flower",
               "jun_rock", "jun_boulder", "jun_ruin", "jun_pond", "jun_hill_a", "jun_hill_b", "prop_coconut"]
              + [n for n in pieces.PIECES if n.startswith("pipe_z3_")],
    # (build step 15b) the Frozen Peaks: its edges, cliff, land, prop and its own mouths' pipes
    "frozen": ["fro_fence", "fro_wall", "fro_mouth", "fro_cliff", "pine_a", "pine_b", "ice_crystal", "snow_drift", "fro_rock",
               "fro_boulder", "fro_pond", "peak", "fro_hill_a", "fro_hill_b", "cabin", "prop_snowball"]
              + [n for n in pieces.PIECES if n.startswith("pipe_z4_")],
    # (build step 15c) the Desert: its edges, cliff, land, prop and its own mouths' pipes
    "desert": ["des_fence", "des_wall", "des_mouth", "des_cliff", "cactus_a", "cactus_b", "barrel_cactus", "des_rock", "des_boulder",
               "tumbleweed", "hoodoo", "oasis", "mesa", "des_hill_a", "des_hill_b", "prop_tumbleweed"]
              + [n for n in pieces.PIECES if n.startswith("pipe_z5_")],
    # (build step 15d) Dino Valley: its edges, cliff, land, prop and its own mouths' pipes
    "dino": ["din_fence", "din_wall", "din_mouth", "din_cliff", "cycad_a", "cycad_b", "tree_fern", "horsetail", "din_rock", "din_boulder",
             "egg_nest", "amber", "din_pond", "spires", "din_hill_a", "din_hill_b", "prop_egg"]
            + [n for n in pieces.PIECES if n.startswith("pipe_z6_")],
    # (build step 15e) Storybook Woods: its edges, cliff, land, prop and its own mouths' pipes
    "storybook": ["sto_fence", "sto_wall", "sto_mouth", "sto_cliff", "sto_tree_a", "sto_tree_b", "toadstool_a", "toadstool_b", "bluebells",
                  "sto_rock", "sto_boulder", "book_tower", "sto_pond", "sto_hill_a", "sto_hill_b", "prop_book"]
                 + [n for n in pieces.PIECES if n.startswith("pipe_z7_")],
    # (build step 15f) the Volcano: its edges, cliff, land, prop and its own mouths' pipes
    "volcano": ["vol_fence", "vol_wall", "vol_mouth", "vol_cliff", "basalt_a", "basalt_b", "vent", "obsidian", "char_tree", "ember_bush",
                "vol_rock", "vol_boulder", "lava_pool", "volcano", "vol_hill_a", "vol_hill_b", "prop_lavarock"]
               + [n for n in pieces.PIECES if n.startswith("pipe_z8_")],
    # (build step 14) the guide: the tutorial's chevrons on the ground and the arrow over the thing
    "guide": ["chevron", "arrow"],
    # (build step 22b) the huge walls up both sides of every zone and round the lobby, and the big rock clusters against them
    "walls": [n for n in pieces.PIECES if "_cliffwall_" in n or "_crag_" in n],
    # (build step 22c) the cannon the player climbs into, and its belly that swells
    "cannon": ["big_cannon", "big_cannon_belly"],
}
NOZFIX = ("pipe_", "hill_", "chevron", "arrow")
G = {"1": 1.0, "2": 0.5, "4": 0.25}
only = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
J = os.path.join(OUT, "pieces.json"); info = json.load(open(J)) if os.path.exists(J) else {}
for pack, names in PACKS.items():
    if only and pack not in only: continue
    K.reset(); obs = []; tri = 0; left = 0
    for name in names:
        p = pieces.PIECES[name]()
        zf = K.zfix(p) if not name.startswith(NOZFIX) else (0, 0); left += zf[1]
        boxes = {}
        for m in p.m.values():
            lo = [min(v[k] for v in m.v) for k in range(3)]; hi = [max(v[k] for v in m.v) for k in range(3)]; g = G.get(m.name[-1], 1.0)
            c = [round((a+b)/2/g)*g for a, b in zip(lo, hi)]; e = [math.ceil(max(b-cc, cc-a)/g+1e-6)*g for a, b, cc in zip(lo, hi, c)]
            for s in (1, -1): q = [cc+s*ee for cc, ee in zip(c, e)]; m.face([tuple(q), (q[0]-s*.002, q[1], q[2]), (q[0], q[1], q[2]-s*.002)], (.5, .5, .5))
            boxes[m.name] = {"c": c, "e": e, "lo": lo, "hi": hi}
            m.name = name+"__"+m.name
        t = K.tris(p); n = sum(t.values())-2*len(t); tri += n
        info[name] = {"pack": pack, "tris": n, "meshes": len(t), "boxes": boxes, "zfights": zf, **getattr(p, "meta", {})}
        print("PIECE", name, n, "tris", len(t), "meshes", "zfix", zf, flush=True)
        obs += K.to_blender(p, 0.01)
    K.export_fbx(os.path.join(OUT, f"pack_{pack}.fbx"), obs)
    print("PACK", pack, len(obs), "meshes", tri, "triangles, z-fights left", left, os.path.getsize(os.path.join(OUT, f"pack_{pack}.fbx"))//1024, "KB", flush=True)
json.dump(info, open(J, "w"), indent=1)
