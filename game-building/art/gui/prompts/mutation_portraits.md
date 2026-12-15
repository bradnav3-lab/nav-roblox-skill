# The mutation portraits (run by `tools/codex_mutation_portraits.py`; do not paste by hand)

(From Roll Up Animals' prompt 06, which came from Unbox An Animal's. Fill in the line marked FILL IN. If your game's
mutation looks are not these six, rewrite the six descriptions and the LOOKS lists in the tool and in
`art/gui/tools/process_mut.py` together.)

You are repainting one finished 2D portrait of an animal from an original Roblox game (FILL IN: the game's name) as
its six mutations. Work only inside this folder (`art/gui/`). Two pictures in all, each a sheet of six.

The attached pictures, in this order:
1. `guide.png`: the sheet to **edit**. The animal's finished portrait six times on flat pure green `#00FF00`, three
   across and two down, 1536 x 1024.
2. `looks.png`: renders of the six real 3D models, in the same six places. They show **what each body is made of and
   which pieces are added, and where**. They are covered in small studs and a floor: leave both out.
3. `silly.png`: the animal's silly face.

The six places: **top row Golden, Frozen, Lava; bottom row Storm, Rainbow, Galaxy.**

## Picture 1: the six looks

Edit `guide.png` with your image tool. Every copy keeps its own place, size, pose, outline, shapes, eyes and face.
Its whole body is repainted in its look, following the same place in `looks.png`, and the added pieces of that render
are painted on (a crown, gems, crystals, icicles, spikes, a cloud with bolts, a ring with stars: only the ones the
render has, where it has them). Nothing is lost: a hat, a scarf, a horn, a wing stays, in the look's colours. **No
part keeps its plain colour**: hats, badges, buttons, beaks, horns, props are all the look's material too (only the
eyes, the pink cheeks, the inside of an open mouth and teeth stay as they are). A gem or a prism is one plain faceted
crystal: never a triangle made of triangles, never a logo, a badge or a symbol from any game or brand.

- **Golden**: polished metal gold; its dark parts deep antique gold, its pale parts pale gold, its coloured parts
  rose, green or white gold. Ruby and sapphire gems.
- **Frozen**: glossy pale-blue ice with fine pale cracks, frost on the edges; its coloured parts lilac or sea-green ice.
- **Lava**: near-black basalt split by a net of bright orange and yellow magma cracks; pale parts ember brown.
- **Storm**: slate-blue storm cloud with thin white-blue electric veins; the bolts are bright yellow.
- **Rainbow**: clean bright bands of colour flowing through the spectrum over the whole body, in the order its render
  has. Its greens are lime `#A6E800` or teal `#00CDA0`, never the pure green of the background.
- **Galaxy**: deep navy and black with violet, pink and blue nebula clouds and a few small white stars; a ring in
  pink, violet and cyan with small gold stars.

**The finish is the portrait's own:** a fat chunky toy drawn as a clean 2D game icon, flat cel shading in two or three
tones, one very thick near-black outline (`#0D0D12`) around the whole silhouette and around every added piece, a few
small sharp white glints. Patterns are few and big enough to read at 60 pixels.

**Never:** studs, dots or grid texture; text, letters, numbers; ground, shadow, frame, border, divider lines between
the places; glow, light rays, sparkles or particles in the air; a different pose, a different animal, another face; a
copy that touches its neighbour or the edge of the picture.

**Background:** flat pure green `#00FF00` edge to edge, also between the legs and inside rings. Nothing on the
animals is that green.

Save it as `raw/animals_mut/<id>.png`.

## Picture 2: the six silly faces

Edit picture 1 (give it back to the image tool). Everything stays exactly where it is: body, pose, size, colours,
pieces, outline, background. **Only the six faces change**, all to the silly face of `silly.png`, in each look's own
colours (a tongue stays pink). Save it as `raw/animals_mut/<id>_silly.png`.

## Finish and check

`python3 tools/process_mut.py raw/animals_mut/<id>.png raw/animals_mut/<id>_silly.png <id>`
It cuts the twelve finished pictures into `out/animals_mut/` and prints `ok` or what is wrong. Look at
`review/mut/<id>.png` (it writes it: all twelve) once. Make a picture **one** more time only if the script prints a
problem or a copy is clearly the wrong animal, has lost a part, or has another look's material. Never more than two
tries a picture: usage is limited. A size other than 1536 x 1024, a slightly different green or a small shift is
fine. Make nothing else. Reply with one line: the id and `ok`, or what is still wrong.

## This run
