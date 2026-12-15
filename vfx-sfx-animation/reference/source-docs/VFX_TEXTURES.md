# VFX textures for the 2D Art Pass (bible Sections 14 and 15)

Every effect runs on Roblox's built-in particle textures today (`FX.TEX` in `src/client/FX.luau`) and on the
untextured VFX mesh kit (`art/vfx/build_vfx.py`). These are the grayscale sheets the 2D Art Pass makes in Codex
to replace them; each is tinted in code by the power's palette (Section 15 rule 3), so one sheet serves every
power. Keep 512 px or smaller except hero flipbooks (1024 px, 8x8, 30 fps max, frame blending off).

| Sheet | Replaces | Used by (FXTemplates) | Notes |
| --- | --- | --- | --- |
| Impact star, 4x4 OneShot | `explosion01_core` | `flash` | the contact-frame star; hard edges, anime style |
| Streak spark | `sparkles` | `sparks` | a thin tapered line, read with VelocityParallel |
| Shock ring, 4x4 OneShot | `explosion01_shockwave` | `shockPuff` | a flat ring that thins as it grows |
| Soft orb | `forcefield_glow` | `gather`, `glow`, `droplets`, `drips`, `spirit` | round falloff, no texture noise |
| Twinkle, 2x2 Random | `sparkles` | `twinkle` | four-point star |
| Water splash, 8x8 OneShot | `explosion01_smoke` | `mist`, water impacts | curled droplets and foam |
| Foam fleck | `sparkles` | `foam` | |
| Ice chip | `SquareParticle` | `chips` | a faceted triangle |
| Frost puff | `explosion01_smoke` | `frostMist` | |
| Dust puff, 4x4 | `smoke` | `dust`, `windDust` | billowy, low contrast |
| Pebble | `SquareParticle` | `pebbles` | a chunky rock silhouette |
| Flame, 8x8 Loop, StartRandom | `fire` | `flames` | teardrop tongues, rising |
| Ember | `fire_sparks` | `embers` | |
| Smoke, 4x4 | `smoke` | `smoke` | darker, for fire |
| Wind swirl | `forcefield_vortex` | `swirl` | a spiral stroke |
| Ground crack decal | (none: a dark disc) | earth slams, ground rings | radial cracks |
| Scorch decal | (none: a dark disc) | fire impacts | soot ring |
| Frost decal | (none: an Ice-material disc) | Glacier Floor, Ice Path | frost ferns |
| Slash gradient | (none: Neon crescent) | crescent meshes | a bright-to-clear gradient across the arc |
| Beam ribbon, tileable | (none: plain beams) | water whips, lashes | for TextureSpeed scrolling (fast over slow) |
