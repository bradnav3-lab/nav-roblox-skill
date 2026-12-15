"""Codex draws the interface's 2D pictures: icons, glyphs, shop tiles, animal portraits with silly twins, and
index banners. One job at a time, most-needed first, until every picture exists or Codex stops delivering.

From Roll Up Animals (which took it from Unbox An Animal). How to run, from the project root:

  python3 tools/codex_ui_art.py list                 what is done and what is left
  python3 tools/codex_ui_art.py refs                 (re)make art/gui/refs/animals/ from the models' renders
  python3 tools/codex_ui_art.py run [--max-jobs N] [--only a,b,c] [--tier 1]
  python3 tools/codex_ui_art.py add <id> "<silly face>"   a portrait for an animal built later: writes its refs and
                                                          queues it (art/gui/extra_animals.json), then
                                                          `run --only <id>` draws it

Needs: the Codex CLI logged in (`codex login`; no key file), Python 3 with Pillow.
The prompt is art/gui/prompts/ui_art.md. Your style pictures (one or two of your own approved icons, or the
user's references) go in art/gui/refs/style/; every icon, glyph, item and animal job attaches them.

The lists below (ICONS, BANNERS, ITEMS, GLYPHS, ANIMALS) are Roll Up Animals' own, kept as worked examples of
how to describe a picture. Replace them with your game's things before the first run.

A picture is done when its finished file exists in art/gui/out/. Codex runs sandboxed to art/gui with its
browser and computer-use plugins off (nothing takes over the screen). Logs: art/gui/review/codex_<n>.log. A
file art/gui/review/STOP stops the run before its next job. Two jobs in a row that deliver nothing means the
usage limit (or a failure): the run stops with exit code 3 and says so; art/gui/review/STATUS.txt always holds
the last line. Never send a job again that failed or timed out: it may already be paid for, so look in
art/gui/raw/ for what it made first. Codex never draws a word or a digit: a script sets those.
"""
import json
import os
import subprocess
import sys
import time

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GUI = os.path.join(ROOT, "art", "gui")
OUT = os.path.join(GUI, "out")
REFS = os.path.join(GUI, "refs")
REVIEW = os.path.join(GUI, "review")
PROMPT = os.path.join(GUI, "prompts", "ui_art.md")
ANIMALS_DIR = os.path.join(ROOT, "art", "animals")
EXTRA = os.path.join(GUI, "extra_animals.json")

M, G = "magenta", "green"

# ---- EXAMPLES from Roll Up Animals: replace every list below with your own game's pictures ----

# (tier, name, key color, what it is). Original designs of this game's own things. Tier 1 is what shows in every
# picture of the game (the HUD, the top bar, the windows' corner icons and the Settings tabs).
ICONS = [
    (1, "icon_cash", M, "cash: a thick banded bundle of bright green banknotes, a cream paper band round the middle, two notes fanned out on top; the notes are blank green with a plain lighter oval in the middle (no symbols)"),
    (1, "icon_power", M, "Roll Power: a fat chunky ice-blue cartoon fist, seen from the side, pushing hard against a small round sunny-orange toy ball; the ball is squashed a little flat where the knuckles press it"),
    (1, "icon_shop", M, "the shop: a chunky striped market stall awning in red and white over a little wooden counter, a fat green banknote bundle and a small orange toy ball sitting on the counter"),
    (1, "icon_index", G, "the index: a fat closed book, bright sky-blue cover, cream pages, a red ribbon bookmark hanging out of the bottom, a big white paw print stamped on the cover"),
    (1, "icon_animals", M, "your animals: a short chunky wooden pen fence, three fat pickets and a cross rail, with a small round yellow block-built chick peeking over the top rail"),
    (1, "icon_rebirth", G, "rebirth: two fat curved arrows chasing each other in a ring, one hot red and one white, around a small gold five-point star in the middle"),
    (1, "icon_settings", M, "settings: one fat silver-grey cog wheel with eight stubby teeth and a round hole in the middle"),
    (1, "icon_daily", M, "the Daily Ball: a fat round sunny-yellow toy ball wrapped as a present, a wide red ribbon crossing over it both ways and a big floppy red bow on top"),
    (1, "icon_quests", M, "quests: a chunky brown wooden clipboard holding a blank cream page, three fat green tick marks down the left side of the page (no writing), a short yellow pencil lying across the bottom corner"),
    (1, "icon_gift", G, "a gift: a fat white gift box with a lid, a wide violet ribbon and a violet bow"),
    (1, "icon_star", M, "a fat gold five-point star with rounded points"),
    # (second try, 2026-12-11: the first, raw/icons/icon_hand.try1.png, read as a rude gesture because the raised finger
    # stood in the middle of the hand. Never that: the raised finger is the INDEX finger, at the thumb's side)
    (1, "icon_hand", M, "a pointing hand like the classic 'pointing up' emoji: a fat white cartoon glove seen from the palm side and a little from the left, a closed fist with ONLY the INDEX finger pointing straight UP; the index finger rises from the LEFT edge of the fist, right next to the thumb, which is folded across the front of the curled fingers; the middle, ring and little fingers are curled tight into the fist to the right of it, all three clearly folded down and the same height; a small blue cuff at the wrist; thick black outline; the fingertip is at the very top of the picture. It must read as friendly 'tap here', never as any rude gesture"),
    (1, "icon_info", M, "odds and info: a fat magnifying glass with a wooden handle over a pair of white dice with plain round pips"),
    (1, "icon_wheel", M, "the wheels shop: one chunky hamster wheel on a little stand, seen from the front three-quarters, its drum striped red and white, a sky-blue rim"),
    (1, "icon_ball", G, "the balls shop: one fat round sky-blue toy ball with a white stripe, three tiny chunky block-built animals stuck to its surface (a yellow chick, a pink piglet, a white sheep), each poking out of the ball's side"),
    (1, "tab_sound", M, "sound: a fat grey speaker cone with three curved blue sound bars coming out of it"),
    (1, "tab_picture", M, "picture: a chunky desktop monitor with a tiny sunny farm on its screen (yellow sun, blue sky, green grass, a red barn)"),
    (1, "tab_interface", M, "interface: two overlapping fat rounded window panels, one blue and one yellow, with a white arrow cursor on top"),
    (1, "tab_controls", M, "controls: a fat game controller, white body, two thumbsticks and four colored round buttons"),
    (1, "tab_game", M, "game: a small fat orange toy ball rolling on a patch of green grass with a red flag on a short wooden pole stuck beside it"),
    (1, "tab_extras", M, "extras: a gold ticket stub with a notch cut out of each end and a big red star on it"),
    # tier 4: the badges' pictures (files only: no badge is created without your user's yes). tools/badge_art.py puts each
    # on its round badge plate and sets any number by script.
    (4, "badge_first_pop", M, "the first pop: a fat round orange toy ball bursting open from the middle, its two halves flying apart, small yellow and white confetti pieces and one tiny block-built chick tumbling out between them"),
    (4, "badge_legendary", M, "a fat glossy gold five-point star wearing a small red jewelled crown, with two little gold laurel sprigs under it"),
    (4, "badge_mythic", G, "a fat glossy hot-pink and red faceted crystal heart, two small white feathered wings on its sides"),
    (4, "badge_ancient", M, "a chunky ancient stone tablet, mossy grey stone, a big carved paw print in its middle filled with glowing teal, two cracks in its corners (no writing)"),
    (4, "badge_sunroller", M, "the Sunroller: a fat round golden ball glowing like the sun, short stubby golden sun rays round its edge, rolling on a small puff of white cloud"),
    (4, "badge_rebirth", G, "a rebirth medal: a thick round gold coin medal with two curved arrows in a ring embossed on its face, a short red ribbon hanging above it"),
    (4, "badge_og", M, "the OG: a fat gold crown with five round points and a red gem, sitting on top of a small orange toy ball"),
    # tier 5: the Robux SHOP's pictures (the names in shared/Products: pass_<key>, prod_*). The shop picks each by
    # name through Kit.img, so a drawn one replaces its stand-in on its own. Ladders read by how many things, never digits.
    (5, "pass_Cash2x", M, "2x Cash forever: two fat bundles of bright green banknotes side by side, each with a cream paper band, a big glossy gold arrow curving up over them (no symbols on the notes)"),
    (5, "pass_Lucky", M, "Lucky Dice: one fat glossy GOLD die with plain round white pips, tumbling, a few small sparkles and a little four-leaf clover beside it"),
    (5, "pass_VIP", G, "VIP: a fat gold crown with five round points and three jewels (red, blue, green), sitting on a plush royal-purple cushion with gold tassels"),
    (5, "pass_Pen4", M, "a bigger pen: a long chunky wooden pen fence, extra fence sections sliding in from the side with a fat green plus-shaped block over them (a plain cross shape, not a letter), a little yellow block chick and pink block piglet inside"),
    (5, "pass_AwayPass", M, "away pass: a fat crescent moon with a sleepy closed-eye smile, wearing a little blue night cap, a small green banknote bundle resting on it and two tiny stars"),
    (5, "prod_fast_laps_2", M, "fast laps, first level: a chunky red-and-white hamster wheel on its stand with ONE fat bronze lightning bolt beside it and short white speed streaks"),
    (5, "prod_fast_laps_4", M, "fast laps, second level: the same chunky hamster wheel, now sky-blue and white, with TWO fat silver lightning bolts beside it and longer speed streaks"),
    (5, "prod_fast_laps_8", M, "fast laps, top level: the same chunky hamster wheel, now gold and purple and glowing, with THREE fat gold lightning bolts around it and blazing orange speed streaks"),
    (5, "prod_starter_pack", M, "a starter pack: an open fat wooden treasure chest spilling a green banknote bundle, a small gold four-leaf clover and a small striped beach ball"),
    (5, "prod_luck_boost", M, "a luck boost: a fat glowing four-leaf clover in bright green with a small gold hourglass tucked beside it"),
    (5, "prod_cash_boost", M, "a cash boost: a fat green banknote bundle with a cream band, a small gold hourglass tucked beside it, a fat up arrow in glossy green behind"),
    (5, "prod_laps_boost", M, "a laps boost: a small chunky hamster wheel with a small gold hourglass tucked beside it and a fat orange up arrow behind"),
    (5, "prod_server_luck", M, "luck for the whole server: a big glowing gold four-leaf clover floating over a small round green hill with three tiny block-built animals (chick, piglet, sheep) looking up at it"),
    (5, "prod_stampede", M, "a stampede: a cloud of tan dust with three chunky block-built animals charging out of it to the right (a black-and-white cow in front, a pink piglet and a white sheep behind)"),
    (5, "prod_weather_bottle", M, "weather in a bottle: a fat round glass potion bottle with a cork, inside it a tiny swirling storm cloud with a little rainbow and sparkles"),
    (5, "prod_size_up", M, "a size-up ball: a small orange toy ball and a big orange toy ball side by side, a fat glossy green up arrow between them pointing from the small to the big"),
    (5, "prod_cash_1", M, "a little cash: one small green banknote bundle with a cream band"),
    (5, "prod_cash_2", M, "more cash: two green banknote bundles stacked with a cream band each and two gold coins"),
    (5, "prod_cash_3", M, "a pile of cash: a neat stack of four green banknote bundles with a scatter of gold coins"),
    (5, "prod_cash_4", M, "a big pile of cash: a wide heap of green banknote bundles and gold coins overflowing a small wooden crate"),
    (5, "prod_cash_5", M, "a mountain of cash: a huge heap of green banknote bundles and gold coins spilling out of an open steel vault door, sparkles over it"),
    (5, "prod_hamster", G, "one more hamster: a chubby orange-and-cream block-built hamster with round cheeks running happily, a small hamster wheel behind it"),
    # the mutation looks' badges, the INDEX tabs, and two small icons for the windows
    (4, "look_golden", M, "the Golden mutation look: one fat shiny gold nugget, smooth and rounded like a pebble, bright yellow gold with warm orange shading"),
    (4, "look_frozen", M, "the Frozen mutation look: one chunky pale-blue ice cube with rounded corners, a white frost cap on its top and two short icicles hanging from its front edge"),
    (4, "look_lava", M, "the Lava mutation look: one fat round dark charcoal rock cracked open, bright orange and yellow molten lava filling the cracks and one fat lava drip running down its side"),
    (4, "look_storm", M, "the Storm mutation look: one fat round dark-grey storm cloud with a chunky bright yellow lightning bolt coming out of its bottom"),
    (4, "look_rainbow", G, "the Rainbow mutation look: one fat chunky arched rainbow made of five thick bands (red, orange, yellow, sky blue, violet; no green), a small fluffy white cloud at each foot"),
    (4, "look_galaxy", G, "the Galaxy mutation look: one fat round planet swirled in deep purple, navy and pink, a chunky tilted gold ring round it, two small solid gold four-point stars stuck to the ring"),
    (4, "tab_world", M, "the zones: one fat little round planet, bright green grassy land with a blue sea, a tiny red barn and one round tree standing on its top"),
    (4, "tab_rare", G, "the rare creatures: one fat golden crown with three rounded points, a big round red jewel in the middle and two small round blue jewels"),
    (4, "icon_clock", M, "playtime: one fat round alarm clock, bright red body, a plain cream face with two chunky dark hands and no numbers or marks on it, two silver bells on top and two stubby feet"),
    (4, "icon_dice", M, "golden dice: two fat chunky golden dice tumbling together, rounded corners, each face showing plain round dark pips"),
]

# (name, what the scene shows) The INDEX's page headers: one wide scene a zone, plus one for the rare page.
BANNERS = [
    ("SunnyFarm", "a sunny farm: rolling bright green hills, a big red barn with white trim and a round silo, golden hay bales, a wooden fence, a windmill, fat white clouds in a blue sky"),
    ("Savanna", "a golden savanna: wide golden grass plains under a warm sky, red sandstone rocks and boulders, flat-topped acacia trees, one fat baobab tree, termite mounds and a blue watering hole"),
    ("Jungle", "a deep jungle: giant broad leaves and ferns framing both ends, tall trees hung with vines, a waterfall falling into a turquoise pool, mossy stone ruins, big red and yellow flowers"),
    ("FrozenPeaks", "frozen peaks: big rounded snowy mountains with blue ice cliffs, snow-covered pine trees, a frozen blue lake, chunky ice crystals, a pale blue sky"),
    ("Desert", "a hot desert: big rounded orange sand dunes, tall green cactuses with arms, sandstone mesas and a rock arch, a small palm oasis with blue water, a bright warm sky"),
    ("DinoValley", "a prehistoric valley: giant ferns and cycad palms, a round smoking volcano far off, big mossy boulders, a winding blue river, a nest of sticks holding three big speckled eggs"),
    ("StorybookWoods", "a storybook forest: huge round friendly trees with little round doors and windows in their trunks, giant red-and-white toadstools, a winding stone path, a little arched bridge over a stream, warm lantern yellow and leafy green"),
    ("Volcano", "a volcano land: a huge dark volcano at the back pouring bright orange lava, rivers of orange lava between black rocks, charcoal cliffs, chunky ember-orange crystals, a red and orange sky"),
    ("Rare", "a magical treasure meadow for the rarest creatures: a sunrise sky in pink, gold and blue, rolling pastel hills, giant shining crystals in rainbow colors, a golden archway in the middle, fat round clouds"),
]
BANNER_STYLE = ["style_banner_a.png", "style_banner_b.png"]

# the wheels and balls in the shops, each repainted from a render of its own model (art/gui/refs/items/<name>.png, made
# by art/gui/tools/render_items.py). (name, key color, what it is)
ITEMS = [
    ("wheel_1", M, "the Rusty wheel"), ("wheel_2", M, "the Wooden wheel"), ("wheel_3", M, "the Sporty wheel"),
    ("wheel_4", M, "the Turbo wheel"), ("wheel_5", G, "the Neon wheel"), ("wheel_6", M, "the Rocket wheel"),
    ("wheel_7", M, "the Laser wheel"), ("wheel_8", G, "the Plasma wheel"), ("wheel_9", M, "the Warp wheel"),
    ("wheel_10", M, "the Star wheel"),
    ("ball_1", M, "the Plastic ball"), ("ball_2", M, "the Bouncy ball"), ("ball_3", M, "the Beach ball"),
    ("ball_4", M, "the Gum ball"), ("ball_5", G, "the Disco ball"), ("ball_6", M, "the Jelly ball"),
    ("ball_7", G, "the Magnet ball"), ("ball_8", M, "the Honey ball"), ("ball_9", M, "the Crystal ball"),
    ("ball_10", M, "the Clover ball"), ("ball_11", M, "the Comet ball"), ("ball_12", M, "the Wishing ball"),
]

GLYPHS = [
    (1, "glyph_settings", "a cog wheel with eight teeth and a round hole"),
    (1, "glyph_gift", "a gift box with a lid and a bow, as chunky and simple as possible"),
    # (a lesson from Roll Up Animals: its first Daily glyph, a ball with a bow, read as a face at 44 px. Test a glyph small)
    (1, "glyph_backpack", "a chunky school backpack seen straight from the front: a rounded upright body, a short carry loop on top, a front pocket with a rounded flap across its lower half; no straps hanging, no zips drawn, no lines inside the body except the pocket's outline cut through in black, every shape solid and bold"),
    (1, "glyph_lock", "a plain padlock seen from the front: a thick round shackle arching over a solid rounded rectangle body, one keyhole cut through the body in black; nothing else"),
]

# (id, key color, the silly face). Every animal that exists: the eight zones' herds and alphas, the hamster, and the
# rare creatures built so far. A creature built later is added with `add` (art/gui/extra_animals.json).
ANIMALS = [
    ("chick", G, "eyes crossed toward each other, a tiny wobbly beak grin"),
    ("piglet", G, "cheeks puffed out full of air, eyes squeezed into happy arcs"),
    ("sheep", G, "tongue poking out sideways, one eye winking shut"),
    ("cow", G, "a huge goofy buck-toothed grin and one winking eye"),
    ("big_cluck", G, "dizzy: eyes turned to little spirals, beak hanging open"),
    ("meerkat", G, "eyes wide as saucers and a tiny round 'o' mouth, startled"),
    ("warthog", G, "a huge goofy toothy grin, one eyebrow up"),
    ("zebra", G, "a big buck-toothed grin and one winking eye"),
    ("giraffe", G, "a long blue-purple tongue hanging out sideways, eyes looking up at it"),
    ("big_stomp", G, "cheeks blown out round, eyes squeezed shut"),
    ("tree_frog", M, "a long pink tongue flopped out, eyes rolled up and outward"),
    ("toucan", M, "eyes crossed looking down at its own giant beak, tongue tip out"),
    ("monkey", G, "blowing a raspberry: tongue out, eyes squeezed shut"),
    ("panther", G, "a tiny pink tongue blep and crossed eyes"),
    ("big_thump", G, "a proud pout: bottom lip pushed out, one eyebrow raised"),
    ("snow_hare", G, "cheeks stuffed full, eyes happy arcs, one ear flopped down"),
    ("puffin", G, "one eye huge and one eye a tiny dot, beak hanging open"),
    ("seal", G, "a slow sleepy yawn: mouth wide, eyes half shut"),
    ("polar_bear", M, "a cool crooked smirk, one eyebrow raised high"),
    ("big_tusk", G, "eyes crossed looking down at its own tusks, a tiny grin"),
    ("gecko", M, "licking its own eye with a long tongue, the other eye looking at us"),
    ("fennec", G, "a tiny pink tongue blep, eyes happy arcs, one ear flopped down"),
    ("armadillo", G, "startled: eyes wide as saucers, a tiny round 'o' mouth"),
    ("camel", G, "lips pushed out to spit, eyes crossed"),
    ("big_pinch", G, "an enormous cheesy grin, eyes shut happy"),
    ("hatchling", M, "a huge yawn with its tiny tongue curled up, eyes squeezed shut"),
    ("pterodactyl", G, "dizzy: eyes turned to little spirals, beak in a wobbly grin"),
    ("raptor", G, "an enormous cheesy grin showing every tooth, eyes shut happy"),
    ("triceratops", M, "tongue licking its own nose, eyes crossed looking at it"),
    ("big_chomp", G, "a dramatic gasp: eyes wide, mouth a tiny 'o'"),
    ("glowbug", M, "cheeks puffed out, eyes squeezed into happy arcs"),
    ("hedgehog", M, "tongue tip out, one eye winking shut"),
    ("fox", G, "tongue lolling out sideways, eyes happy arcs"),
    ("stag", G, "a snooty face: eyes half shut, one eyebrow raised high"),
    ("big_huff", G, "cheeks puffed out in a huff, eyebrows down, eyes squeezed shut"),
    ("ember_newt", G, "eyes crossed looking up, a long tongue tip out"),
    ("coal_crab", G, "eyes on their stalks crossed toward each other, a tiny wobbly smile"),
    ("cinder_fox", G, "a big goofy grin and one winking eye"),
    ("magma_boar", G, "cheeks blown out round, eyes squeezed shut"),
    ("big_rumble", G, "eyes crossed looking at its own horn, tongue tip out"),
    ("hamster", G, "cheeks stuffed huge with seeds, eyes happy arcs"),
    ("pinwheel_ostrich", G, "eyes bulging in surprise, beak a tiny 'o'"),
    ("yoyo_chameleon", G, "its two turret eyes pointing in different directions, a long pink tongue curled out"),
    ("snowball_yak", G, "chewing with its cheeks stuffed full, eyes half shut"),
    ("aurora_fox", G, "a proud smirk with one eye winking shut"),
]



def style_refs():
    """Up to two style pictures from art/gui/refs/style/ (your own approved icons, or your user's references).
    Never another studio's game art: match a look, never copy a picture."""
    d = os.path.join(REFS, "style")
    if not os.path.isdir(d):
        return []
    files = sorted(f for f in os.listdir(d) if f.lower().endswith((".png", ".jpg", ".jpeg")))
    return [os.path.join(d, f) for f in files[:2]]


def all_animals():
    out = list(ANIMALS)
    if os.path.exists(EXTRA):
        have = {a for a, _, _ in out}
        for e in json.load(open(EXTRA)):
            if e["id"] not in have:
                out.append((e["id"], e.get("key", G), e["silly"]))
    return out


def items():
    out = []
    for tier, name, key, desc in ICONS:
        out.append({"tier": tier, "kind": "icon", "name": name, "key": key, "desc": desc,
                    "done": os.path.join(OUT, "icons", name + ".png"), "refs": []})
    for name, key, desc in ITEMS:
        out.append({"tier": 2, "kind": "item", "name": name, "key": key, "desc": desc,
                    "done": os.path.join(OUT, "icons", name + ".png"),
                    "refs": [os.path.join(REFS, "items", name + ".png")]})
    for tier, name, desc in GLYPHS:
        out.append({"tier": tier, "kind": "glyph", "name": name, "key": "black", "desc": desc,
                    "done": os.path.join(OUT, "glyphs", name + ".png"), "refs": []})
    for n, (bid, desc) in enumerate(BANNERS):
        out.append({"tier": 4, "kind": "banner", "name": "biome_" + bid, "id": bid, "key": "none", "desc": desc,
                    "done": os.path.join(OUT, "biomes", bid + ".png"), "order": n,
                    "refs": [os.path.join(REFS, "banners", f) for f in BANNER_STYLE]})
    for n, (aid, key, silly) in enumerate(all_animals()):
        refs = [os.path.join(REFS, "animals", aid + s) for s in ("_3q.png", "_front.png")]
        out.append({"tier": 3, "kind": "animal", "name": aid, "key": key, "desc": silly,
                    "done": os.path.join(OUT, "animals", aid + "_silly.png"), "refs": refs, "order": n})
    return out


def cell(im, cols, rows, c, r):
    w, h = im.width // cols, im.height // rows
    return im.crop((c * w, r * h, (c + 1) * w, (r + 1) * h))


def refs_for(aid):
    """art/gui/refs/animals/<id>_3q.png and _front.png from the model's own renders: the build sheet (4 x 2, the
    three-quarter view first and the front second) where there is one, else the preview (3 x 2: front top left,
    three-quarter bottom middle). A Meshy animal has its own three views (meshy_views.png)."""
    d = os.path.join(REFS, "animals")
    os.makedirs(d, exist_ok=True)
    o = os.path.join(ANIMALS_DIR, aid, "out")
    a, b = os.path.join(d, aid + "_3q.png"), os.path.join(d, aid + "_front.png")
    if os.path.exists(os.path.join(o, "meshy_views.png")):  # a Meshy animal: its three views, front first
        im = Image.open(os.path.join(o, "meshy_views.png")).convert("RGB")
        q, f = cell(im, 3, 1, 2, 0), cell(im, 3, 1, 0, 0)
    elif os.path.exists(os.path.join(o, "sheet.png")) and Image.open(os.path.join(o, "sheet.png")).size == (1200, 600):
        im = Image.open(os.path.join(o, "sheet.png")).convert("RGB")
        q, f = cell(im, 4, 2, 0, 0), cell(im, 4, 2, 1, 0)
    elif os.path.exists(os.path.join(o, "preview.png")):
        im = Image.open(os.path.join(o, "preview.png")).convert("RGB")
        q, f = cell(im, 3, 2, 1, 1), cell(im, 3, 2, 0, 0)
    else:
        return False
    q.resize((q.width * 3, q.height * 3), Image.LANCZOS).save(a)
    f.resize((f.width * 3, f.height * 3), Image.LANCZOS).save(b)
    return True


def make_refs():
    made = [aid for aid, _, _ in all_animals() if refs_for(aid)]
    os.makedirs(os.path.join(REFS, "style"), exist_ok=True)
    print("refs for %d animals: %s" % (len(made), ", ".join(made)))
    print("style pictures: %s" % (", ".join(os.path.basename(p) for p in style_refs()) or "none yet (art/gui/refs/style/)"))


def queue(only=None, tier=None):
    q = []
    for it in items():
        if os.path.exists(it["done"]):
            continue
        if only and it["name"] not in only:
            continue
        if tier and it["tier"] > tier:
            continue
        if it["refs"] and not all(os.path.exists(r) for r in it["refs"]):
            continue
        q.append(it)
    q.sort(key=lambda it: (it["tier"], {"glyph": 0, "icon": 1, "item": 2, "animal": 3, "banner": 4}[it["kind"]], it.get("order", 0)))
    return q


def next_job(q):
    """One job: up to 4 icons, items or glyphs, 3 banners or 2 animals, all of one kind and tier."""
    first = q[0]
    same = [it for it in q if it["kind"] == first["kind"] and it["tier"] == first["tier"]]
    return same[: {"animal": 2, "banner": 3}.get(first["kind"], 4)]


def line(it):
    rel = lambda p: os.path.relpath(p, GUI)
    if it["kind"] == "icon":
        return "- **icon** `%s`, key color **%s**: %s." % (it["name"], it["key"], it["desc"])
    if it["kind"] == "item":
        return ("- **item** `%s`, key color **%s**: %s. Its render in the game is attached (`%s`): draw that same object."
                % (it["name"], it["key"], it["desc"], os.path.basename(it["refs"][0])))
    if it["kind"] == "glyph":
        return "- **glyph** `%s`: %s." % (it["name"], it["desc"])
    if it["kind"] == "banner":
        return ("- **banner** `%s`: %s. The finish to copy (never the places): `%s`, `%s` (attached)."
                % (it["id"], it["desc"], os.path.basename(it["refs"][0]), os.path.basename(it["refs"][1])))
    return ("- **animal** `%s`, key color **%s**. Renders of the model: `%s`, `%s` (attached). Silly face: %s."
            % (it["name"], it["key"], rel(it["refs"][0]), rel(it["refs"][1]), it["desc"]))


def wait_for_other_codex():
    """One Codex job at a time, across every session in this folder (codex_concept.py and the others wait too)."""
    waited = 0
    while subprocess.run(["pgrep", "-f", "codex exec"], stdout=subprocess.DEVNULL).returncode == 0:
        if waited == 0:
            print("  another Codex job is running: waiting for it", flush=True)
        time.sleep(10)
        waited += 10


def run_job(n, job, tag=""):
    wait_for_other_codex()
    os.makedirs(REVIEW, exist_ok=True)
    for sub in ("icons", "glyphs", "animals", "biomes"):
        os.makedirs(os.path.join(OUT, sub), exist_ok=True)
        os.makedirs(os.path.join(GUI, "raw", sub), exist_ok=True)
    prompt = open(PROMPT).read() + "\n" + "\n".join(line(it) for it in job) + "\n"
    imgs = [] if job[0]["kind"] == "banner" else style_refs()
    for it in job:
        imgs += [r for r in it["refs"] if r not in imgs]
    cmd = ["codex", "exec", "--skip-git-repo-check", "--sandbox", "workspace-write", "-C", GUI,
           "-c", 'plugins."computer-use@openai-bundled".enabled=false',
           "-c", 'plugins."unified-computer-use@openai-bundled".enabled=false',
           "-c", 'plugins."browser@openai-bundled".enabled=false',
           "-o", os.path.join(REVIEW, "codex_%s%d_last.txt" % (tag, n))]
    for p in imgs[:8]:
        cmd += ["-i", p]
    cmd += ["-"]
    t0 = time.time()
    with open(os.path.join(REVIEW, "codex_%s%d.log" % (tag, n)), "w") as log:
        try:
            subprocess.run(cmd, input=prompt, text=True, stdout=log, stderr=subprocess.STDOUT, timeout=2700)
        except subprocess.TimeoutExpired:
            log.write("\n[driver] timed out\n")
    done = [it["name"] for it in job if os.path.exists(it["done"])]
    status("job %s%d: %d/%d done in %.0fs: %s" % (tag, n, len(done), len(job), time.time() - t0,
                                                 ", ".join(done) or "(nothing)"))
    return done


def status(msg):
    os.makedirs(REVIEW, exist_ok=True)
    print(msg, flush=True)
    with open(os.path.join(REVIEW, "STATUS.txt"), "a") as f:
        f.write(time.strftime("%H:%M:%S ") + msg + "\n")


def main():
    args = sys.argv[1:]
    if args[:1] == ["refs"]:
        return make_refs()
    if args[:1] == ["add"]:
        aid, silly = args[1], args[2]
        extra = json.load(open(EXTRA)) if os.path.exists(EXTRA) else []
        extra = [e for e in extra if e["id"] != aid] + [{"id": aid, "silly": silly, "key": G}]
        json.dump(extra, open(EXTRA, "w"), indent=1)
        if not refs_for(aid):
            raise SystemExit("no renders for %s in art/animals/%s/out (sheet.png or preview.png)" % (aid, aid))
        print("queued %s: now run  python3 tools/codex_ui_art.py run --only %s  and then  python3 tools/ui_art_pack.py upload" % (aid, aid))
        return
    if args[:1] == ["list"]:
        its = items()
        done = [it for it in its if os.path.exists(it["done"])]
        print("%d of %d pictures done" % (len(done), len(its)))
        for t in sorted({it["tier"] for it in its}):
            left = [it["name"] for it in its if it["tier"] == t and not os.path.exists(it["done"])]
            print("tier %d left (%d): %s" % (t, len(left), ", ".join(left)))
        return
    if args[:1] != ["run"]:
        print(__doc__)
        sys.exit(2)
    max_jobs = int(args[args.index("--max-jobs") + 1]) if "--max-jobs" in args else 999
    only = set(args[args.index("--only") + 1].split(",")) if "--only" in args else None
    tier = int(args[args.index("--tier") + 1]) if "--tier" in args else None
    tag = (args[args.index("--tag") + 1] + "_") if "--tag" in args else ""   # a second stream beside the first: its own log names
    existing = [f for f in os.listdir(REVIEW)] if os.path.isdir(REVIEW) else []
    n = max([int(f[6:-4]) for f in existing if f.startswith("codex_") and f.endswith(".log") and f[6:-4].isdigit()] or [0])
    ran = dry = 0
    while ran < max_jobs:
        if os.path.exists(os.path.join(REVIEW, "STOP")):
            status("STOP file found: stopping")
            break
        q = queue(only, tier)
        if not q:
            status("ALL DONE: every queued picture exists")
            break
        n += 1
        ran += 1
        if run_job(n, next_job(q), tag):
            dry = 0
        else:
            dry += 1
            if dry >= 2:
                status("STOPPED: two jobs in a row delivered nothing (Codex usage limit, or a failure): see review/codex_%d.log" % n)
                sys.exit(3)
            time.sleep(30)


if __name__ == "__main__":
    main()
