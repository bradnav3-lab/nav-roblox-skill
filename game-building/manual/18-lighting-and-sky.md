# 18 Lighting and sky

How a game in this style is lit: the `Lighting` service's settings, the `Atmosphere`, the `Sky`, the post effects
(bloom, colour correction, sun rays, depth of field), the blur behind windows, and how weather and other moments change
the light for a while and give it back. Read it once the first zone stands ([17](17-world-and-maps.md)), and again
before adding weather, a cutscene grade or a zone with a light of its own. The bright, saturated, matte toy look comes
mostly from the pieces' own colours ([16](16-studs-color-texture.md)); lighting only has to keep it bright, soft and
clear. A cutscene's own grade and every particle are the VFX part: [`../../vfx-sfx-animation/SKILL.md`](../../vfx-sfx-animation/SKILL.md).

## Rules (always)

- **Shadow maps, never voxel or Future lighting.** Roblox replaced `Lighting.Technology` (deprecated, and no script
  can read or write it) with two script-settable properties: `LightingStyle` (`Soft` is the stylized look,
  `Realistic` the naturalistic one) and `PrioritizeLightingQuality`. `Soft` with `PrioritizeLightingQuality = true`
  renders with shadow maps, which is what this style uses. Set both in Edit through the Studio MCP
  ([02](02-studio-and-sync.md)) and save the place.
- **The base light is set once, in Edit, from a script kept in the repo** (`tools/lighting.luau` below), and saved in
  the place. Never tune it by hand in the Properties pane without writing the values back into that script.
- **Client code reads the base, never types it.** Anything that changes the light for a while (weather, a zone, a
  cutscene) reads the place's values when it starts, blends away from them, and blends back to exactly them.
- **One owner for each effect instance.** Each script makes and names its own (`GAME_UIBlur`, `GAME_Weather`,
  `GAME_SceneGrade`, `GAME_SceneBlur`) and never touches another's. The base `Sky`, `Atmosphere` and post effects
  belong to `tools/lighting.luau` alone.
- **Nothing hides the world or the player.** No fog (`FogEnd` 100000). The `Atmosphere`'s haze and density never go up
  for an effect; a weather changes its `Color` and `Decay` only. No flash, no full-screen white-out in normal play.
- **Matte.** Bloom is set so only `Neon` blooms (a threshold above 1). Glow is on purpose only.
- **Readable on a phone.** Never so dark that the HUD's colours or an animal's colour are lost. A dusk keeps the sun
  low, never night.
- **Changes ease, never switch.** A weather blends in and out over 4 seconds; a window's blur tweens in 0.22 s and out
  in 0.14 s.
- **Depth of field is off in normal play.** A cutscene may use its own, and turns it off after.
- **The blur behind windows is a `BlurEffect`, never a `CanvasGroup` fade,** and the player can turn it off in
  Settings ([10](10-gui-and-hud.md), [11](11-settings-keys-haptics.md)).
- **Judge a look only in the real place, with Studio in front.** A lab place's lighting is not the game's, and a
  Studio behind other windows renders at 15 fps.

## The look (default, a reference overrides it)

Bright midday, a little after noon, so shadows have a direction and every wall face gets light. Soft shadows. Neutral
grey ambient, Roblox's default light haze in the distance, never close in. A bright, cartoon-blue sky. No colour
correction in normal play: the saturation comes from the pieces' palettes, not from post effects.

### The reference game's values (read from its place, 2026-12-14)

These were read straight from Roll Up Animals' saved place, so they are the real look, not a guess. The game's code
sets none of them; it only blends away from them for a while (weather, windows, cutscenes) and back.

| Setting | Value | Note |
|---|---|---|
| `LightingStyle` | `Soft` | the stylized look |
| `PrioritizeLightingQuality` | `true` | with `Soft`, this means shadow maps |
| `ClockTime` | 14.1 | a little after midday: shadows have a direction and every wall face gets light |
| `GeographicLatitude` | 0 | |
| `Brightness` | 2.1 | bright without washing out the palettes |
| `Ambient` | 70, 70, 70 | neutral grey; shade under things stays readable |
| `OutdoorAmbient` | 70, 70, 70 | neutral grey fill in outdoor shadow |
| `ColorShift_Top`, `ColorShift_Bottom` | 0, 0, 0 | no tint on the sun: colour comes from the pieces |
| `EnvironmentDiffuseScale` | 1 | full sky light on every face |
| `EnvironmentSpecularScale` | 1 | |
| `GlobalShadows` | true | |
| `ShadowSoftness` | 0.2 | soft-edged shadows |
| `ExposureCompensation` | 0 | |
| `FogEnd` | 100000 | no fog |
| `Sky` | a custom bright skybox (six faces) with custom sun and moon textures; `SunAngularSize` 11, `MoonAngularSize` 11, `StarCount` 3000, celestial bodies shown | its asset ids belong to that place and are not shared: give the new game its own bright, cartoon-blue skybox (Creator Store or uploaded faces), or keep Roblox's default sky |
| `Atmosphere` | `Density` 0.3, `Offset` 0.25, `Color` 199, 199, 199, `Decay` 106, 112, 125, `Glare` 0, `Haze` 0 | Roblox's defaults: a light distance haze, nothing close in |
| `BloomEffect` | `Intensity` 1, `Size` 24, `Threshold` 2 | Roblox's defaults; the threshold of 2 means only `Neon` and very bright things bloom |
| `SunRaysEffect` | `Intensity` 0.01, `Spread` 0.1 | barely there, only when looking at the sun |
| `DepthOfFieldEffect` | disabled | |
| `ColorCorrectionEffect` | none in the place | the saturation is all in the palettes; weather and cutscenes add their own at run time |
| Weather looks | the table below | code (`WeatherView`), blended over the base |
| Window blur | `BlurEffect` size 14, the screen dimmed to 30% black | code (`Windows.luau` in the starter) |
| Cutscene grade and blur | per act (blur 3 under the dice) | code; the VFX part |

The lesson in these numbers: **the toy look is not made by lighting.** It is Roblox's plain defaults (neutral grey
ambient, default atmosphere and bloom, no colour correction) over strongly coloured, studded, matte pieces. Push
the colour in the palettes ([16](16-studs-color-texture.md)), not in post effects.

Other games in the family for comparison: Unbox An Animal's island pushed it a little further (warm sun
`ColorShift_Top` 255, 240, 214; ambient 74, 78, 90 and outdoor 126, 130, 142; a blue `Atmosphere` with `Density`
0.235, `Haze` 0.9; bloom 0.55 at threshold 1.35; colour correction `Contrast` 0.08 and `Saturation` 0.16). Fight
for Animals used `ClockTime` 13.5 and `Brightness` 3. Either is a fair choice when a reference asks for warmer or
hazier air.

Other place settings in the reference game that shape how the world feels: `Workspace.StreamingEnabled` true,
`StreamingMinRadius` 512, `StreamingTargetRadius` 1024, `StreamingIntegrityMode` `PauseOutsideLoadedArea`;
`StarterPlayer.CharacterWalkSpeed` 24 (raised from Roblox's 16), `CharacterJumpHeight` 7.2, `CameraMaxZoomDistance` 128,
`CameraMinZoomDistance` 0.5, classic camera, mouse lock allowed; `SoundService.AmbientReverb` `NoReverb`.

### Zones

The reference game does **not** change the light per zone. Each zone's theme comes from its ground, rock, walls and
props: white snow and blue rock in the Frozen Peaks, dark basalt and `Neon` lava in the Volcano. The same sun over
every zone is what makes it "the same box of toys".

If a new game needs a zone with its own light (a cave, under water, a night zone), blend by where the camera is, from
the base read at start, as Mine A Diamond does underground: as "dark" goes from 0 to 1 it moves `Ambient` and
`OutdoorAmbient` toward its underground colours, lowers `ExposureCompensation` by 0.1 × dark, and scales
`EnvironmentDiffuseScale` by (1 − 0.85 × dark) and `EnvironmentSpecularScale` by (1 − 0.9 × dark). Ease it; keep it
readable on a phone.

### Weather

A weather lasts 3 minutes every 12 to 15 minutes. Over 4 seconds the screen blends `Ambient`, `OutdoorAmbient`,
`ColorShift_Top`, `ExposureCompensation`, sometimes `ClockTime`, the `Atmosphere`'s `Color` and `Decay` (to the sky
colour, both), and its own `ColorCorrectionEffect` (`GAME_Weather`: `TintColor` and `Saturation`), and drifts small
specks round the camera (an unseen 60 x 24 x 60 box 10 studs over the camera, Roblox's built-in sparkle texture,
`LightEmission` 0.3, 60 to 90 a second). Values as built, RGB:

| Weather | Ambient | OutdoorAmbient | ColorShift_Top | Tint | Saturation | Sky (Atmosphere Color and Decay) | Other | Specks |
|---|---|---|---|---|---|---|---|---|
| Gold Rush | 150, 120, 70 | 170, 140, 90 | 255, 214, 140 | 255, 226, 160 | +0.18 | 255, 214, 120 | | gold glints |
| Snowfall | 120, 136, 160 | 150, 166, 190 | 214, 232, 255 | 214, 230, 255 | −0.12 | 200, 224, 255 | | flakes drifting down |
| Heat Wave | 150, 100, 76 | 170, 120, 90 | 255, 176, 110 | 255, 208, 168 | +0.18 | 255, 150, 90 | | embers rising |
| Thunder | 96, 104, 130 | 120, 128, 152 | 176, 190, 220 | 200, 210, 236 | −0.22 | 120, 130, 160 | exposure −0.35 | pale specks blowing by |
| Rainbow Skies | 130, 126, 140 | 156, 150, 166 | 255, 236, 236 | 255, 244, 252 | +0.40 | 255, 190, 230 | | glints of every colour |
| Starfall | 130, 120, 170 | 140, 130, 190 | 200, 186, 255 | 222, 206, 255 | +0.15 | 150, 110, 230 | exposure −0.05, `ClockTime` 17.75 (a violet dusk) | stars sinking slowly |

The weather's name, which mutation it favours and its time left are words on the HUD; the light alone never has to
say it ([10](10-gui-and-hud.md)).

### Behind windows and in cutscenes

- **Windows:** one `BlurEffect` named `GAME_UIBlur` in `Lighting`, made once, `Size` 0 and disabled until a window
  opens; it tweens to 14 on open and back to 0 on close, then disables. A dim sheet goes to 70% transparency (30%
  black) behind the window. The Settings switch "Blur behind windows" (on by default) turns the blur off. The
  starter's `src/client/Windows.luau` does all of this.
- **Cutscenes** (the hatch in the reference game): their own `ColorCorrectionEffect` and `BlurEffect`, graded darker
  and softer behind what is shown and given back exactly. The dice's blur is 3, softer than Fight for Animals' 9, so
  the ball squeezing in behind the dice is still seen. The values per act belong to the VFX part.

## How to make it

1. Keep the base light in `tools/lighting.luau`, start from the values above, and apply it to the open place in Edit:

```lua
-- tools/lighting.luau: the base light, Roll Up Animals' values (read from its place). Tune in play.
--   python3 tools/studio_mcp.py luau tools/lighting.luau Edit      (then save the place)
local L = game:GetService("Lighting")
L.LightingStyle = Enum.LightingStyle.Soft
L.PrioritizeLightingQuality = true -- with Soft: shadow maps
L.ClockTime = 14.1; L.GeographicLatitude = 0; L.Brightness = 2.1
L.EnvironmentDiffuseScale = 1; L.EnvironmentSpecularScale = 1
L.Ambient = Color3.fromRGB(70, 70, 70); L.OutdoorAmbient = Color3.fromRGB(70, 70, 70)
L.ExposureCompensation = 0; L.GlobalShadows = true; L.ShadowSoftness = 0.2
L.ColorShift_Top = Color3.fromRGB(0, 0, 0); L.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
L.FogStart = 0; L.FogEnd = 100000
for _, c in L:GetChildren() do
	-- the base effects this script owns, by class; never the run-time ones (GAME_UIBlur, GAME_Weather ...)
	if (c:IsA("Atmosphere") or c:IsA("BloomEffect") or c:IsA("SunRaysEffect")) and not c.Name:find("^GAME_") then
		c:Destroy()
	elseif c:IsA("DepthOfFieldEffect") and not c.Name:find("^GAME_") then
		c.Enabled = false
	end
end
-- The Sky is left alone: give the place its own bright skybox once (Creator Store or uploaded faces).
local a = Instance.new("Atmosphere")
a.Density = 0.3; a.Offset = 0.25; a.Glare = 0; a.Haze = 0
a.Color = Color3.fromRGB(199, 199, 199); a.Decay = Color3.fromRGB(106, 112, 125); a.Parent = L
local b = Instance.new("BloomEffect"); b.Intensity = 1; b.Size = 24; b.Threshold = 2; b.Parent = L
local s = Instance.new("SunRaysEffect"); s.Intensity = 0.01; s.Spread = 0.1; s.Parent = L
return "lighting set"
```

   It replaces only the base instances it owns, by class, and skips anything named `GAME_...` (the run-time
   effects; in Edit there are none anyway). It doesn't touch the `Sky`: set that once. Don't try to set
   `Lighting.Technology`: it is deprecated and no script can reach it.
2. Hold the Studio lock, run it, save the place, and write the values into the bible's look section if they changed.
3. Tune in a playtest, Studio in front: look at the Farm forward, a wall, the lobby from a plot, the darkest and the
   brightest zone, at 844 x 390 and 1920 x 1080. Change one number at a time in the script, run it again.
4. For weather, copy the pattern of the reference game's `WeatherView`: read the base in `start()`, make one
   `ColorCorrectionEffect` and one unseen speck box, blend each frame by each weather's weight (0 to 1 over 4 s), and
   set the result. Never set a value without the base it came from.

## References

- The sunny look in play: [`../references/world/zone1-farm-forward.jpg`](../references/world/zone1-farm-forward.jpg),
  `overview-lobby-pipes-and-hill.jpg` (the haze toward the skyline), `zone4-frozen-peaks-wall.jpg` and
  `zone8-volcano-wall-lava-falls.jpg` (the same sun on the palest and the darkest zone, `Neon` lava as the only glow),
  `zone3-jungle-forward.jpg` (a weather's specks in the air).
- Window blur and dim: the GUI references ([10](10-gui-and-hud.md), `../references/gui/`).

## Before calling it done

- [ ] `tools/lighting.luau` holds every base value, and the place matches it (run it, save the place).
- [ ] `LightingStyle` is `Soft` with `PrioritizeLightingQuality` on (shadow maps); no fog; depth of field off.
- [ ] Only `Neon` blooms: no plastic or HUD colour glows at the threshold.
- [ ] The Farm, the darkest zone and the lobby read clearly at 844 x 390; animals' colours are true.
- [ ] Every weather is plainly visible and none hides a zone, an animal or a player; Starfall (or any dusk) is not
      night on a phone.
- [ ] Opening and closing a window blurs and clears with no flash; turning "Blur behind windows" off leaves only the
      dim.
- [ ] After a weather, a window and a cutscene, the light is exactly the base again.
- [ ] Judged in the real place with Studio in front.

## Mistakes that already happened

| What went wrong | Fix |
|---|---|
| The first weather changed the light so little that nobody could see it. | Stronger looks (the table above): ambient, sun colour, colour correction and the sky's colour together, plus specks in the air and the weather's words on the HUD. |
| A starry weather set at night went too dark for a phone. | A violet dusk: `ClockTime` 17.75, exposure −0.05, never night. |
| Fight for Animals' glass ice and waterfalls were see-through. | Opaque in this style; lava glows with `Neon` instead of lights. |
| The dice scene's blur copied from Fight for Animals (9) would hide the ball squeezing in behind the dice. | Blur 3 here. A copied value is checked against what this game shows behind it. |
| Frame rates and looks judged with Studio behind other windows were wrong (15 fps). | Judge only with Studio in front, or on a phone. |
| An old guide said to set `Lighting.Technology` from a script; Roblox deprecated it and scripts can't read or write it. | Use `LightingStyle` and `PrioritizeLightingQuality`, which scripts can set. |
