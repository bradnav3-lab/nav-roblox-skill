# Animation and VFX method: research for the Phase 1 touch-ups (2026-11-03)

**The how-to is `docs/ANIM_VFX_GUIDE.md`; read that first.** This file is the research and reasoning behind it.

**Status (2026-11-03): in use.** the owner gave the go and Flame was rebuilt with it (PROGRESS.md). The tools are
`art/anim/review.py` (clips in Edit mode), `art/vfx/review.py` (effects with their clip in Play mode, slow motion)
and `art/vfx/make_textures.py` (the sheets). The research below answered the owner's three questions: can we
animate in Blender and bring it to Studio, can Claude take over the computer and work frame by frame, and what it
takes to reach the top tier of Roblox combat games.

**Lessons from the Flame pass:**
- MeshPart.TextureID can't be tinted; use a SpecialMesh with VertexColor.
- A double-sided textured shell shows its far side's streaks crossing into a lattice; make shells one-sided.
- A wide shape needs its UVs to repeat, or the strip stretches into blocks.
- Roblox drops point lights when effect lights stack, so judge effects without fill lights.
- Additive fire washes to white against a bright sky; keep the core frames short and carry the shape with a
  normal-blend dark body.
- Visual size isn't the hitbox: the fireball's 6-stud hit radius drew a ball that filled the screen.
- StyLua reflows code, so a text replacement written against older formatting can silently miss. Match
  strictly, and fail loudly on a miss.

## Why Phase 1 looks bad

1. **Nobody looked at the clips.** `art/anim` writes key poses as numbers and checks them only with math (IK
   misses, foot slide, loop seams). Example: Inferno Pillar's Hit frame (1.0 s), seen from the side in Studio, is a
   closed crouch with the arms tucked in. It has no line of action and no readable silhouette.
2. **The effects have no art.** They use Roblox's stock particle textures (`FX.TEX`) and untextured Neon meshes.
   Top games get their look from custom grayscale textures on flipbook particles, UV-mapped meshes, beams and
   trails. Code can't make up for missing textures.
3. **The rules forbade looking.** `CLAUDE.md` says no playtests and no screen captures, so every effect and clip
   shipped without being seen.

The bible's spec (Sections 15 and 16) is sound. The work was done without looking at it.

## What was tested in Studio (Edit mode, all removed afterwards)

| Test | Result |
| --- | --- |
| `Animator:StepAnimations` in Edit mode on a temporary R15 dummy | Works. The uploaded Inferno Pillar clip stopped at exactly 1.0 s and was captured from a chosen camera |
| Particles in an Edit-mode capture | They render, and `TimeScale = 0` freezes them mid-flight, so a pose and its effect are captured together |
| `KeyframeSequenceProvider:RegisterKeyframeSequence` on a clip written in code | Previews without uploading. A shoulder keyed 0° to 90° read exactly 45° at the midpoint |
| Blender MCP | Connected (Blender 5.2.2 LTS), but its open file belongs to Steal a Ride, so it was not touched |
| Computer use | Installed, no apps granted |

**The whole loop runs through tools, without the mouse:** write keys, preview them, step frame by frame, capture
from any angle with the effects in the shot, fix, then upload through Open Cloud as today.

## Q1: Animate in Blender, then bring it to Studio?

Viable, but it should be **the asset workshop, not the main animation loop.**

- **Getting clips in:** Studio's FBX/glTF importer improved in 2026 (rig scale, rest pose, track choice), but
  every import and publish is GUI clicks. The Den_S rig exporter is reported broken from Blender 4.3. The clean
  headless route is to sample the Blender armature every frame and write our own KeyframeSequence `.rbxmx`. Open
  Cloud has accepted Animation uploads as `.rbxm`/`.rbxmx` since Oct 2025, which is our current path.
- **Why not the main loop:** Blender's strengths (IK, the graph editor, onion skin) help a human with a mouse. I
  write numbers either way, and our pose solver already has IK. Blender also can't show how Roblox draws the
  effects: additive blending, Bloom, flipbook crossfade, the 1024 px texture cap. So the final look has to be judged
  in Studio anyway. Animating in Studio leaves out a conversion step that could silently change poses.
- **What Blender is for:** VFX meshes with proper UVs, flipbook renders, and maybe one skinned VFX mesh.
  - Meshes: twisted tornado shells, crescent slashes, flame cards and rings. U runs around or along the shape, V
    fades.
  - Flipbooks: EEVEE, a 4D noise or Voronoi shader into a Constant color ramp for hard-edged anime fire, rendered
    in grayscale with alpha and packed into 4x4 or 8x8 sheets. On the 8 GB M1 that is about a second per
    256 px frame.
  - Skinned meshes play with an AnimationController and no Humanoid. It is simpler to drive `Bone.Transform`
    from Luau.
  - Blender work goes through `tools/one_blender.sh`, headless.

## Q2: Take over the computer and work frame by frame?

- **Frame by frame: yes. It is proven, and it is the core of the new method** (table above).
- **Mouse and keyboard control: not needed.** The Studio and Blender tool links do the same job through code,
  faster and more precisely. Computer use would only matter for a GUI-only plugin like Arc or Moon Animator, and
  we don't need those: our own `FX` system plays effects at runtime. `CLAUDE.md`'s "never use computer use"
  rule can stay.

## Q3: What top Roblox combat VFX actually are

**Building blocks**
- **Particles:** flipbooks (2x2, 4x4, 8x8 or custom, 30 fps max, 1024 px sheets, padding between frames).
  - `LightEmission 1` for additive cores and normal blending for dark smoke; an all-additive effect washes out.
  - `ZOffset` sets the layer order.
  - `Squash` plus `VelocityParallel` makes ember and spark streaks.
  - Disc or Sphere shapes with Outward emission make ring bursts.
- **Textured meshes:** use one of these:
  - MeshPart plus SurfaceAppearance with `AlphaMode = Transparency` and a grayscale ColorMap tinted by its Color.
    Emissive masks have been live since Feb 2026 and give glow without Neon.
  - The older trick: SpecialMesh `TextureId` plus `VertexColor` above 1.
  - In both cases the part's Transparency must be at least about 0.02, or the alpha shows black.
- **No UV scrolling on meshes:** fake it.
  - Spin pre-twisted shells, which reads like a barber pole.
  - Swap textures for a mesh flipbook.
  - Tween Texture offsets.
- **Beams and trails** with scrolling textures, for jets and swirl ribbons.
- **Sequencing:** timed `Emit()` bursts (EmitCount, EmitDelay, EmitDuration) fired off animation markers, plus
  impact frames (ColorCorrection, Saturation -1, Contrast ±25000 for 0.1 to 0.2 s), shake, a light spike and Bloom.

**Fire tornado (the Inferno Pillar target), layer by layer**
- **Shells:** 3 to 4 twisted, tapered cylinder shells.
  - The core is near-white and additive and spins fastest (about 720°/s).
  - The mid layer is orange (about 360°/s).
  - The outer layer is dark red, normal blend, 30 to 50% transparent, and counter-spins at about 180°/s.
  - The fades at the top and bottom are painted into the texture.
- **Particles:** flame-tongue flipbooks on the surface, rising embers, and smoke at the base to hide banding.
- **Ground:** a ground sigil and scorch decal, a shockwave ring, crater debris.
- **Hit:** an impact frame on the hit.

**The fire texture kit (none of these exist yet)**
- Flipbooks: a flame-tongue loop, a burst one-shot, dark smoke.
- Small sprites: a spark streak, an ember, a 4-point star, a soft glow.
- Mesh and beam textures: a crescent-slash gradient, a swirl ribbon (tiles around, fades top and bottom), a
  flame-streak beam, a shockwave ring.
- Decals and frames: a ground sigil, a scorch decal, an anime impact starburst.
- Meshes: twisted shells, flame cards, crescent ribbons and rings, all with UVs.

**Tools seen in the research:**
- Arc (free, Sep 2026): a timeline plugin.
- Effect Designer Suite (free, about 5,800 bundled textures, licensing unclear).
- VFX Forge (paid).
- Moon Animator 2 (its Emit keys are reported unreliable).

All four are GUI plugins. We keep our own `FX` system and author effects as data.

## Animation craft

**Stiffness comes from** even spacing, every joint keyed on the same frames, no hold on contact, and mirror-image
poses. Fixing spacing, offsets and holds does more than adding keys.

**Frame budgets at 30 fps** (scaled from SF6 frame data, slightly slower for Roblox camera distance and ping):

| Move | Wind-up | Strike | Contact hold + hitstop | Recovery | Total |
| --- | --- | --- | --- | --- | --- |
| Long punch (Fire Fist) | 3 to 4 | 1 to 2 | 1 to 2 + 3 to 4 | 6 to 8 | 12 to 16 |
| Heavy bow-stance palm | 7 to 10 | 2 | 2 to 3 + 6 to 8 | 10 to 14 | 22 to 30 |
| Spinning or crescent kick | 6 to 9 | 2 (6 to 8 airborne) | 2 + 5 to 7 | 8 to 12 | 28 to 36 |
| Ultimate (Inferno Pillar) | 20 to 45 | 2 to 3 | 4 to 6 + 8 to 12 | 15 to 25 | 50 to 90 |

- **Craft rules:**
  - Block the key poses stepped and approve the timing first, then add breakdowns.
  - Leave the strike stepped or linear for snap.
  - Overshoot one frame past contact and settle in 2 to 4 frames.
  - Fake stretch by pushing the hand or forearm out 0.3 to 0.6 studs on the strike frame.
- **Keys at 60 fps** are allowed for the strike frames. The server frame data stays at 30 fps.

**Frame-by-frame rubric** (screenshots from three cameras, side, front and the gameplay camera, plus logged
positions of the root, head, hands and feet every frame):

1. Markers within ±1 frame of plan; the strike is 3 frames or fewer.
2. Silhouette: the striking limb breaks the body outline and reads at gameplay distance.
3. One clear line of action on wind-up and contact.
4. One full-extension contact frame, held 2 frames or more, with the biggest spacing just before it.
5. Spacing ramps small, large, small; 3 or more equal steps in a row outside a hold looks robotic.
6. Hand and foot paths are smooth arcs; no sharp turns except at contact.
7. Overlap: hips, then chest, then shoulder, then hand, 1 to 2 frames apart.
8. Weight: the torso stays over the feet and shifts to the front foot before contact.
9. Planted feet move less than 0.05 studs; in a bow stance the front shin is vertical and the back leg straight.
10. No "T-rex arms"; punches reach 90% of the arm; the other fist pulls back to the waist.
11. No mirror-image limbs.
12. The head leads and stays steady at contact.
13. Overshoot, then a settle with no jitter.
14. No dead hold longer than 6 frames without 1 to 3° of drift.
15. No hyperextension and no limbs through the torso.
16. The last frame blends into idle without a pop.

Northern Shaolin reference (bow stance, crescent kick, tornado kick), from wushu technique pages:
- Bow stance: the front knee is at 90° with the shin vertical, the back leg straight, and both heels down.
- The rear fist pulls back to the waist.
- The punching fist turns palm-down at full extension.

*Superseded: AI motion is the default now. Surge (NoCapMocap, Tencent HY-Motion) first, chosen by the owner on
2026-11-05 over Kimodo after a side-by-side; Kimodo (the guide, 1.8) is the backup. The paragraph below is the
earlier view.*

**AI motion tools** are weakest at exactly our moves: fast strikes, spins and kicks that pivot on one foot. They
are also hard to retarget to R15, and their commercial licenses vary.
- Tools covered: Roblox Animation Capture, Cascadeur, Meshy text-to-motion, DeepMotion, Rokoko, Uthana,
  Move One and Plask.
- Roblox announced no text-to-animation at RDC 2026.
- Use them for idles and stances at most, never on footage from another game. Meshy is connected here but spends
  credits.

## Proposed method (pilot on one flame move, then the other four)

1. **Spec sheet per move:** five phases with frame numbers, key poses in words, VFX layers per phase, sound.
2. **Review stage in Studio:** a temporary dummy far from the map, with the game's lighting by day and by night.
   It is removed after every batch, under `tools/studio_lock.sh`.
3. **Block:** key poses only, stepped. Capture a contact sheet from three cameras and run the rubric.
4. **Polish:** breakdowns, arcs, overlap. Capture every frame, check spacing numerically, and fix until the rubric
   passes.
5. **Fire textures and meshes:** render them in Blender (headless) and upload them through Open Cloud.
6. **VFX on the same timeline:** effects become data the review stage can step to any time. Particles run in slow
   motion and are frozen for each capture. The pose and the effects are reviewed together.
7. **Ship:** KeyframeSequence `.rbxmx` and assets through Open Cloud, `FX` and `PowerFX` updated, then one
   play-mode check of the real move.
8. **The owner's review:** a contact sheet or GIF made from the captured frames, then he playtests.

## Decisions for the owner

- Let sessions look at their own animation and VFX work in Studio. This changes `CLAUDE.md`'s "don't playtest,
  no screen captures" rule for this work only.
- Where VFX textures come from now, instead of in the 2D Art Pass at the end:
  - Claude renders them in Blender (recommended: grayscale and consistent).
  - Codex paints them from specs.
  - Licensed packs.
- The pilot move: Fire Fist (recommended: short, used constantly, proves the pose-effect sync) or Inferno Pillar
  (the showpiece).

## Sources (main ones read)

- Roblox docs: [particle emitters](https://create.roblox.com/docs/effects/particle-emitters),
  [beams](https://create.roblox.com/docs/effects/beams),
  [Open Cloud assets](https://create.roblox.com/docs/cloud/guides/usage-assets),
  [modeling specs](https://create.roblox.com/docs/art/modeling/specifications),
  [SurfaceAppearance](https://create.roblox.com/docs/art/modeling/surface-appearance).
- DevForum:
  [Intro to VFX particles](https://devforum.roblox.com/t/introduction-to-vfx-particles/2068650),
  [custom flipbook layouts](https://devforum.roblox.com/t/client-beta-optimize-your-particle-animations-with-custom-flipbook-layouts/4005128),
  [emissive masks live](https://devforum.roblox.com/t/emissive-masks-are-now-live-for-published-experiences/4357705),
  [scrollable mesh textures](https://devforum.roblox.com/t/scrollable-textures-for-meshparts/2820890),
  [tornado VFX](https://devforum.roblox.com/t/tornado-vfx-doesnt-look-quite-right/3668521),
  [impact frame module](https://devforum.roblox.com/t/open-source-impactframe-module/2963136),
  [Arc](https://devforum.roblox.com/t/arc-a-vfx-animation-plugin/4903133),
  [Open Cloud asset types](https://devforum.roblox.com/t/open-cloud-upload-support-for-more-asset-types/4022082),
  [animation import improvements](https://devforum.roblox.com/t/animation-import-improvements/4775593),
  [skinned rigs guide](https://devforum.roblox.com/t/skinneddeformation-rigs-your-pro-guide/1275799),
  [RDC26 announcements](https://devforum.roblox.com/t/rdc26-what-we-announced/4865880).
- Craft:
  [80.lv Unity tornado breakdown](https://80.lv/articles/creating-a-tornado-in-unity/),
  [Guilty Gear Xrd GDC talk](https://gdcvault.com/play/1021712/),
  [Skullgirls animation](https://www.siliconera.com/fluid-powerful-animations-skullgirls-achieved/),
  [Sakurai on hitstop](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/),
  [frame-rate modulation](https://wavemotioncannon.com/2016/12/31/an-introduction-to-framerate-modulation/),
  [SF6 frame data (FAT)](https://raw.githubusercontent.com/D4RKONION/FAT/main/src/js/constants/framedata/SF6FrameData.json),
  [video mocap limits](https://pulsekim.github.io/blog_en/2026/2026-0213-VideoKillTheMocapStar),
  [wushu bow stance](https://flashmavi.com/learn/wushu-bow-stance).
