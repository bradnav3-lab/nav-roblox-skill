# 3. Materials and looks: how each element is drawn

Each element has its own shape language, palette, materials and motion. Start from the closest one here, then make
the new power its own: **nothing it draws may be another power's piece recoloured.**

## Shape language by element

| Element | Shapes | Material | Motion |
|---|---|---|---|
| Fire | teardrops, tongues, rising flames | Neon tongues over darker bodies, VolumeFX fire, scorch decals after | catch, roar, lick upward, burn down |
| Water | curves, droplets, sheets, crowns | Glass bodies (bent tubes), real drops, wet patches | lash, curl, crash, drip |
| Earth / rock | slabs, shards, spires, chunks | Slate / Basalt chunks that tumble and settle, cracks, crust plates | burst up, stand, crumble |
| Sand | lumps, billows (heaps of lobes), dunes, glints | opaque Sand material, kit cloud lobes, a little warm dust | lash, roar, pour, pile, settle |
| Air / wind | rings, spirals, thin lines, ribbons | white wind lines, turning helix ribbons, carried leaves and grit; never a glass skin | spin, sweep, carry |
| Lightning | jagged bolts with sheaths, plasma balls | thick Neon bolts (white core, yellow, violet edge), scorch | crack, branch, flash |
| Ice | shards, facets, crowns of spikes | Glass and Ice chunks, frost | grow, snap, shatter |
| Cosmic (Meteor) | meteors, starbursts, rings, craters, a rift | Basalt rocks with a burning crust, half-bright violet and gold Neon | fall, crash, bloom, settle |
| Smoke | billows, rings, a rising column | thick soft sheets, ember sparks | roll, swallow, rise |
| Lava | crusted molten volumes, glowing cracks | black basalt over molten orange | ooze, burst, cool |

## Fire (Flame)

- **Palette:** WHITE_HOT `#FFF7DC`, YELLOW `#FFD53D`, ORANGE `#FF7B14`, RED `#E5360F`, DEEP `#7C1708`.
- **The tongue, three deep:** outer layer RED fading to DEEP at full size, middle ORANGE to RED at 0.8, inner YELLOW
  to ORANGE at 0.5; one tongue in three burns cooler (redder). Each layer is a kit flame mesh (`ak_flame_a/b/c`) in
  Neon, through `ArtTools.staged`: it leaps off its base, stretches, thins and dies. `hot = true` turns the inner
  layer white for the release frame only.
- **An additive core over a normal-blend body.** The dark body keeps the shape against a bright sky; all-additive
  washes out to white.
- **Start hot yellow, not white.** Starting fire at the near-white core washed every burst into a cream cloud.
  White stays in contact flashes. Particle brightness 1.1 to 1.3 (embers up to 2), mesh glow 1.2 to 2.
- **Smoke is smoke, not ink:** soot RGB(92, 78, 72), big clouds RGB(140, 128, 122), and it comes later and higher
  than the burst (0.3 s).
- **A scorch appears after the fire passes** (about 0.18 s late), never on the hit frame.
- What the moves are made of (in `arts/Flame.luau` and `design-pages/arts/flame.md`): a lance with a **crown of
  flame at its far end** (the only thing the camera behind can see), a man-high wall of flame, a 56-stud pillar
  that leaves the ground burning, small fires left on the ground for seconds.

## Water (Tide)

- **Palette:** foam white, aqua, sea blue, deep blue.
- **Bent glass bodies:** `WaterFX.body` is a tube with bones that bends along a path: a whip that lashes the whole
  front (its cracks swing far out to each side, since a lash straight ahead is invisible from behind), a double-helix
  bolt, a wave 22 studs tall with a foam crest running the line.
- **Real drops** (`WaterFX.drops`) that fall, splash with a crown and leave a **wet patch** (`WaterFX.wet`).
- **A standing jet:** fat at the foot, thin at the head, white is the spray and foam thrown off the head. **No
  highlight ribbon scrolling up it** (it read as beads in a pipe).
- **Terrain water comes back from a raycast as Glass**: `ArtTools.isWater(g)` checks it, so a splash lands on the
  water's surface and not on the lake bed.

## Rock (Stone)

- **Palette:** granite grey, dark and pale rock, earth, dust; a jade blink in the cracks only.
- **Real chunks** (`WaterFX.rocks`, `WaterFX.chunks`) that burst, tumble, clatter and lie there for seconds; jagged
  spires and shards in Slate; crust plates heaved up; cracks in the ground; low dust after.
- **Light with white.** A jade point light turned grey pillars green.
- **Pillars zigzag either side of the line and grow taller each one** (12 to 27 studs), so each shows past the last
  from behind.
- Untextured crescents read as dark bands from behind: give rock crescents a glow of about 1.1.

## Sand

- **Palette:** SUN `#FFF2C4` (glints), GOLD `#F4C768` (sunlit), OCHRE `#D69A3E`, SIENNA `#A8642C`, UMBER `#6A4222`
  (the shaded underside), DUST RGB(232, 196, 136).
- **Lumps:** opaque `VolumeFX.puff` in Sand material, falling (`rise = -70`), drag 0.6, shrinking to 15% of their size
  by the end of life (they never fade). Tone picked from GOLD, OCHRE, OCHRE, SIENNA, darkened toward UMBER.
- **Billows:** a heap, never one cloud. A body lobe plus 2 or 3 smaller lobes bulging out of its top and sides, each
  turned any way up and rolling as it drifts; lobes on top are gold, lobes low on the sides are shaded. Each lobe is
  `ArtTools.staged("ak_cloud")` through three stages: swell fast ("back" ease), roll and grow 12% ("sine"), sink and
  shrink to 30% ("in", fade from 70%).
- **Dunes:** mounds heaved up and left for seconds, then sinking.
- **Glints:** tiny pale-gold puffs, 0.25 to 0.45 studs, living 0.2 to 0.35 s.
- **Soft dust: little, low, short.** The first Sand drowned in haze and read as brown smudges.
- The ultimate (Desert Storm) is a wall 46 wide and 40 tall with rocks caught in it.

## Wind (Gust)

- **Palette:** white, pale, mint, teal glass, storm grey.
- **Seen by what it bends and carries:** thin white wind lines, turning helix ribbons (`ak_helix`, `FX.ribbon`),
  leaves, dust and grit carried along.
- **Never a smooth round glass shape.** However clear, it reads as a soap bubble. A shield is ribbons turning
  against each other.
- A tornado 35 to 66 studs tall that walks the line.

## Cosmic (Meteor, the most detailed design)

- **Palette:** VOID `#0D0619`, NIGHT `#2A0F5C`, VIOLET `#7A35FF`, LILAC `#C7A4FF`, STAR `#FFF4D6`, GOLD `#FFC85A`,
  ORANGE `#FF6F1E`, EMBER `#C8361A`, ROCK `#2E2538` (Basalt), ASH `#4A4152`, SCORCH `#19121C`, DIM `#9C7CFF` (the
  world dim during the charge). On Neon, the violet and gold are set at about half: RGB(60, 26, 175) and
  RGB(210, 130, 24).
- **Pieces:** a meteor (`ak_meteor`) in Basalt with a burning crust (`ak_crust`), starbursts of thin bright rays,
  cosmic rings (`ak_torus`, `ak_torus_fat`, `ak_ripple`), arcs (`ak_arc`), domes, cracks (`ak_crack`), funnels and
  spikes.
- **Never a big see-through sphere** (it reads as a bubble).
- `design-pages/arts/meteor.md` (314 lines) gives every move second by second and a sound "beats" list for each
  move: copy its level of detail for any power you care about.

## The other powers

Each has a design page in `reference/design-pages/arts/` and a module in `reference/luau/arts/`. In short:

| Power | Palette | Made of | Signature |
|---|---|---|---|
| Smoke | grey-violet, soot, ember orange | thick billowing smoke sheets, ember sparks, glowing ember eyes | smoke cannon blasts, a rolling smoke dome, a 30-stud smoke titan |
| Cloud | white, sky grey, storm blue | cloud sheets, real 3D rain that splashes, vapour cones | a cloud punch, a storm cloud raining, a cumulus hammer from the sky |
| Lightning | white core, electric yellow, violet edge | thick jagged Neon bolts with glow sheaths, plasma balls, scorch | branching discharges, an instant beam, a pillar from a gathering storm |
| Ghostfire | spectral cyan-green, white, violet | translucent spectral flames, wisps with faces of light | flames that curl the wrong way, a spectral serpent of flame |
| Bubble | iridescent cyan, pink, white | clear bubbles with sheen that pop into real drops | volleys, a trap bubble, a dome shield, hundreds of bubbles chain-popping |
| Lodestone | iron grey, magnetic red and blue, spark orange | iron chunks and filings, field-line arcs, armour plates | gauntlets built from filings, a metal storm vortex |
| Sound | violet, magenta, white | distortion rings and lenses, shockwaves, ground ripples | visible sound: cone blasts, a resonance dome |
| Abyss | navy, black, bioluminescent cyan | deep dark water, glowing specks, a leviathan's head | dark blade arcs, an imploding orb, a leviathan maw from a rift |
| Lava | black basalt, molten orange, yellow-white | crusted molten volumes, glowing cracks, lava rivers | molten fists, the floor melting, a volcano |
| Tempest | storm blue-grey, white lightning, spray | storm water, rain, lightning, waterspouts | squall blades, a hurricane with funnels |
| Phoenix | gold, orange, crimson, white-hot | VolumeFX fire, flame feathers, wings | burning feathers, a rebirth pillar, the Phoenix form |
| River Serpent | river teal, pearl, deep blue | glass water bodies, water serpents with heads | serpent-shaped shots, a whirlpool, the serpent form |
| Ice | WHITE, RIME `#EAF8FF`, GLOW `#5FD8FF`, BODY `#8AC8EE` (clear glass ice: paler vanished against sand and sky), DEEP `#3F7FBF`, GLACIER `#2A5E9E` | glass ice, chunks, frost on the ground, cold light in cracks | spears with frost spirals, a glacier floor, a crown of ice towers |

## Transformations

A form (the Phoenix, the River Serpent) is a hero model posed in code on its own bones (`runtime/PactForms.luau`:
the body follows the flight path, wings beat, the jaw opens on attacks), with a transform-in (the element swallows
the caster, a flash, the creature bursts out with a roar and a shockwave) and a transform-out. **The caster's
character is hidden for every screen while the form lasts** (`ArtKit.hide` / `reveal`), and also while a move turns
the caster into something else (a bolt, smoke, water, underground). The models are built by
`reference/tools/forms/` in Blender.

## Textures

Grayscale, value-banded sheets tinted in code, painted procedurally by `reference/tools/vfx/make_textures.py`
(periodic noise, so loops are seamless): flipbooks (`flame` 8x8 loop, `burst` 4x4, `smoke` 4x4), sprites (`spark`,
`streak`, `star`, `glow`, `impact`), ground decals (`ring`, `scorch`, `sigil`), strips (`strip_ring`,
`strip_tornado`, `strip_slash`, `strip_beam`). Hard anime bands (core, mid, edge), not soft gradients.
`reference/source-docs/VFX_TEXTURES.md` has the details. Gotchas:

- A MeshPart's `TextureID` can't be tinted: use a Part with a SpecialMesh tinted by `VertexColor`.
- A sheet's alpha only cuts out when the part is at least 0.02 transparent.
- Shells and cones are one-sided (a double-sided shell's far streaks cross into a lattice).
- Check every effect at midday and at night.
