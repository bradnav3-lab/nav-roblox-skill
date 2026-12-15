--!strict
-- The interface kit (docs/UI.md). One recipe draws every button, header, card, tile and pill: glow, lip, thick black
-- outline, two-tone fill, light inner rim, stamped studs, soft shines, white outlined text. Change the recipe here and
-- every surface in the game changes. Nothing here moves: motion is client/UIFx.
--   UIKit.root(gui) -> Frame            the design canvas (1280 x 592), scaled to the screen as one piece
--   UIKit.surface(parent, family, o)    the stack; returns { holder, visual, base, face, ... }
--   UIKit.text(parent, str, size, o)    white, black outline, hard drop shadow; "pixel" or "fat"
--   UIKit.icon(parent, name, size, o)   one of Codex's icons or portraits (UIImages)
--   UIKit.bar / square / pill / offer / tile / window / hit   the components of docs/UI.md section 7

local RunService = game:GetService("RunService")

local UIImages = require(script.Parent:WaitForChild("UIImages")) :: any

local UIKit = {}

UIKit.DESIGN = Vector2.new(1280, 592)
UIKit.WINDOW_MAX = Vector2.new(780, 424) -- 61% x 72% of the canvas: the world shows on every side
UIKit.OUTLINE = Color3.fromHex("0D0D12")
UIKit.BODY = Color3.new(0, 0, 0) -- a window's body: straight black, see-through, no studs (the reference game's designer, 2026-11-29)
UIKit.BODY_ALPHA = 0.3
UIKit.NEUTRAL = Color3.fromHex("66615D")
UIKit.WHITE = Color3.new(1, 1, 1)
UIKit.FONT_FAT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
UIKit.FONT_BODY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
UIKit.STUD_STRENGTH = 0.36 -- quiet: the studs sit in the surface, they do not pop (the reference game's designer, 2026-11-29)
UIKit.TOUCH_MIN = 44 -- real pixels; no touch target is ever smaller (docs/UI.md section 10)
UIKit.ROBUX = utf8.char(0xE002) -- Roblox's own Robux glyph (in every built-in font)

export type Family = {
	top: Color3,
	bottom: Color3,
	lip: Color3,
	rim: Color3,
	glow: Color3,
	fill: ColorSequence?,
}
local function fam(top: string, bottom: string, lip: string, rim: string, glow: string): Family
	return {
		top = Color3.fromHex(top),
		bottom = Color3.fromHex(bottom),
		lip = Color3.fromHex(lip),
		rim = Color3.fromHex(rim),
		glow = Color3.fromHex(glow),
	}
end

-- docs/UI.md section 5, measured from the reference game's designer's picture
UIKit.FAMILIES = {
	Sun = fam("FFD60A", "F9A006", "CB8909", "FFF3A0", "FFC21A"),
	Hot = fam("F2456F", "F21F47", "B30A14", "FFC9D6", "FF5C7A"),
	Lime = fam("E4F512", "7BF40E", "33D212", "F6FF9A", "9BFF2E"),
	Violet = fam("7B30F4", "6603F4", "B40FE0", "C9A6FF", "C13BFF"),
	Ice = fam("E9F9F9", "7DF8F8", "13CACC", "FFFFFF", "7DF8F8"),
	Steel = fam("F2F2F2", "9A9FA8", "5E636E", "FFFFFF", "C8CCD4"),
	-- the one that is not from the picture: the Strength offer that takes INDEX's place (the reference game's designer, 2026-11-30: "make it blue
	-- still a different shade of blue"), a deep bright blue beside Ice's pale one
	Azure = fam("38ACFF", "0A58FF", "06309F", "C4E7FF", "4FB0FF"),
	-- nor is this one: the OG tag's own (the reference game's designer, 2026-12-01: "a red orange gradient"), its frame and nothing else
	Ember = fam("FF3A1C", "FF9A12", "A81F08", "FFD6AA", "FF6A1E"),
	-- nor this: the tiki's window (the Tide update, 2026-12-01: "a colour family no neighbouring window uses"), the jade of its paint
	Tiki = fam("3DF0C4", "10B898", "06705E", "CBFFF1", "3DFFD6"),
	Rainbow = fam("F86146", "C13BFF", "3A1A8A", "FFFFFF", "FFFFFF"),
	Off = fam("6B7383", "565D6B", "3B404B", "A3AAB6", "000000"), -- disabled
	Dark = fam("2A2A33", "1D1D24", "0F0F14", "4A4A58", "000000"), -- quiet tiles inside a window
} :: { [string]: Family }

do
	local stops = { "F86146", "F89E1F", "F3E71F", "56E920", "2F7BFF", "6A1DE5", "C13BFF" }
	local keys = {}
	for i, hex in stops do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#stops - 1), Color3.fromHex(hex)))
	end
	UIKit.FAMILIES.Rainbow.fill = ColorSequence.new(keys)
end

-- which family a rarity wears when it needs a surface (docs/UI.md section 5)
UIKit.RARITY_FAMILY = {
	Common = "Steel",
	Uncommon = "Lime",
	Rare = "Ice",
	Epic = "Violet",
	Legendary = "Sun",
	Mythic = "Hot",
	Secret = "Dark",
	Divine = "Rainbow",
} :: { [string]: string }

type Props = { [string]: any }

function UIKit.new(class: string, props: Props?, children: { Instance }?): any
	local inst = Instance.new(class)
	local parent: Instance? = nil
	if props then
		for k, v in props do
			if k == "Parent" then
				parent = v
			else
				(inst :: any)[k] = v
			end
		end
	end
	if children then
		for _, c in children do
			c.Parent = inst
		end
	end
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	inst.Parent = parent
	return inst
end
local new = UIKit.new

function UIKit.corner(parent: Instance, r: number): UICorner
	return new("UICorner", { CornerRadius = UDim.new(0, r), Parent = parent })
end

function UIKit.outline(parent: Instance, thick: number, color: Color3?): UIStroke
	return new("UIStroke", {
		Name = "Outline",
		Thickness = thick,
		Color = color or UIKit.OUTLINE,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		BorderStrokePosition = Enum.BorderStrokePosition.Outer,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
end

function UIKit.pad(parent: Instance, l: number, t: number?, r: number?, b: number?): UIPadding
	return new("UIPadding", {
		PaddingLeft = UDim.new(0, l),
		PaddingTop = UDim.new(0, t or l),
		PaddingRight = UDim.new(0, r or l),
		PaddingBottom = UDim.new(0, b or t or l),
		Parent = parent,
	})
end

function UIKit.shade(c: Color3, k: number): Color3
	if k >= 0 then
		return c:Lerp(Color3.new(1, 1, 1), k)
	end
	return c:Lerp(Color3.new(0, 0, 0), -k)
end

function UIKit.fillOf(f: Family): ColorSequence
	return f.fill or ColorSequence.new(f.top, f.bottom)
end

-- ---------------------------------------------------------------------------------------------------------------
-- The shines (docs/UI.md section 4, layer 8): two soft white bars tilted 20 degrees in the left third, 25% and 15%
-- strong. They are a gradient on one white layer the face's own size with the face's own rounded corners, so they
-- stop at the rounded edge, as UIFx.glint's band does. Until 2026-12-13 they were two pictures of a bar, bigger than
-- the face and cut by its ClipsDescendants, which cuts square (a UICorner never clips what is inside it): on a round
-- or rounded face they showed as a faint square in its corners, the ×2 LAPS bubble's and the luck dice most of all.
-- The reference game's designer, 2026-12-13: "the background square you can barely see this is happening in a lot of different places
-- can you fix them all".

local SHINE_TILT = math.rad(20)
-- each bar where the old picture put it, in the face's height: where its box began across the face (a share of the
-- width), how wide its box was (in heights) and how strong it is. The bar fills the middle 34% of its box and is
-- blurred by 3.5% of it (tools/gen_ui_textures.py shine()).
local SHINES = {
	{ at = 0.06, box = 1.65, strength = 0.25 },
	{ at = 0.2, box = 0.75, strength = 0.15 },
}

-- Abramowitz and Stegun 7.1.26 (off by under 1.5e-7): the blurred edge of a bar
local function erf(x: number): number
	local sign = if x < 0 then -1 else 1
	local a = math.abs(x)
	local t = 1 / (1 + 0.3275911 * a)
	local poly = (
		(((1.061405429 * t - 1.453152027) * t + 1.421413741) * t - 0.284496736) * t + 0.254829592
	) * t
	return sign * (1 - poly * math.exp(-a * a))
end

-- Whether this client has UIGradient.Scale (a newer property): a very long or narrow face needs it to reach both bars.
-- Without it the far bar is only cut short.
local CAN_STRETCH = pcall(function()
	local g = Instance.new("UIGradient")
	g.Scale = 1
	g:Destroy()
end)

type ShineFit = { curve: NumberSequence, offset: Vector2, stretch: number }

-- the shines along the gradient, for a face `aspect` times as wide as it is tall. A UIGradient keeps its Rotation in the
-- face's own pixels, and runs along the line through its middle (moved by Offset, a share of the face's size) from
-- where that line meets the face's edge to where it leaves it, that chord times Scale long (UIGradient.Rotation and
-- .Scale; measured on screen 2026-12-13, where a box with its bars set to the corner-to-corner span came out half as
-- wide and to the right). So the middle goes where the bars are, as far as the face shows them, and Scale stretches the
-- chord only when the bars are further apart than it (a header 26 times as wide as it is tall).
local function shineFit(aspect: number): ShineFit
	local c, s = math.cos(SHINE_TILT), math.sin(SHINE_TILT)
	local lean = 0.5 * s / c -- how far a bar runs across from half way down to the top or bottom
	local lo, hi = math.huge, -math.huge
	for _, b in SHINES do
		local mid = b.at * aspect + b.box / 2 -- the bar's middle across the face, half way down
		lo = math.min(lo, mid - 0.275 * b.box) -- its half width and three blurs
		hi = math.max(hi, mid + 0.275 * b.box)
	end
	lo, hi = math.max(lo, -lean), math.min(hi, aspect + lean)
	local centre = (lo + hi) / 2
	local chord = math.min(aspect / c, 1 / s)
	local stretch = if CAN_STRETCH then math.max(1, (hi - lo) * c / chord * 1.02) else 1
	local span = chord * stretch
	type Bar = { t: number, half: number, blur: number, strength: number }
	local bars: { Bar } = {}
	for _, b in SHINES do
		local mid = b.at * aspect + b.box / 2
		table.insert(bars, {
			t = 0.5 + (mid - centre) * c / span,
			half = 0.17 * b.box * c / span,
			blur = 0.035 * b.box * c / span,
			strength = b.strength,
		})
	end
	local function clear(t: number): number
		local k = 1
		for _, b in bars do
			local w = b.blur * math.sqrt(2)
			k *= 1 - b.strength * 0.5 * (erf((t - b.t + b.half) / w) - erf((t - b.t - b.half) / w))
		end
		return k
	end
	-- nine points a bar (its middle, and each edge 3 and 1.5 blurs outside, on it and 1.5 inside), those inside the
	-- gradient, and both ends clear: 20 at most, a NumberSequence's most. Past either end it stays clear, and those
	-- ends lie off the face.
	local at: { number } = {}
	for _, b in bars do
		table.insert(at, b.t)
		for _, side in { -1, 1 } do
			local edge = b.t + side * b.half
			for _, k in { 3, 1.5, 0, -1.5 } do
				table.insert(at, edge + side * k * b.blur)
			end
		end
	end
	table.sort(at)
	local keys: { NumberSequenceKeypoint } = { NumberSequenceKeypoint.new(0, 1) }
	local last = 0
	for _, t in at do
		if t - last > 1e-4 and t < 1 - 1e-4 then
			table.insert(keys, NumberSequenceKeypoint.new(t, math.clamp(clear(t), 0, 1)))
			last = t
		end
	end
	table.insert(keys, NumberSequenceKeypoint.new(1, 1))
	return {
		curve = NumberSequence.new(keys),
		offset = Vector2.new((centre - aspect / 2) / aspect, 0),
		stretch = stretch,
	}
end

local function fitShine(g: UIGradient, aspect: number)
	local fit = shineFit(aspect)
	g.Transparency = fit.curve
	g.Offset = fit.offset
	if CAN_STRETCH then
		(g :: any).Scale = fit.stretch
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- The surface stack (docs/UI.md section 4)

export type SurfaceOpts = {
	size: UDim2?,
	position: UDim2?,
	anchor: Vector2?,
	h: number?, -- the surface's height in design pixels, when size does not say it (scale-sized surfaces)
	radius: number?,
	lip: number?, -- design pixels; 0 = none
	outline: number?,
	glow: boolean?,
	studs: boolean?,
	studSize: number?,
	studStrength: number?,
	shines: boolean?,
	halftone: boolean?,
	rim: boolean?,
	diagonal: Color3?, -- a second color: the fill runs corner to corner (cash cards)
	z: number?,
	name: string?,
	order: number?,
}
export type Surface = {
	holder: Frame,
	visual: Frame,
	base: Frame,
	face: Frame,
	gradient: UIGradient,
	glow: ImageLabel?,
	family: string,
	lip: number,
}

function UIKit.surface(parent: Instance?, family: string, o: SurfaceOpts?): Surface
	local opts: SurfaceOpts = o or {}
	local f = UIKit.FAMILIES[family] or UIKit.FAMILIES.Steel
	local size = opts.size or UDim2.fromOffset(120, 40)
	local h = opts.h or (if size.Y.Offset > 0 then size.Y.Offset else 40)
	local radius = opts.radius or math.min(14, math.floor(h * 0.15 + 0.5))
	local lip = opts.lip or math.max(3, math.floor(h * 0.07 + 0.5))
	local outline = opts.outline or math.max(3, math.floor(h * 0.04 + 0.5))

	local holder = new("Frame", {
		Name = opts.name or "Surface",
		BackgroundTransparency = 1,
		Size = size,
		Position = opts.position or UDim2.new(),
		AnchorPoint = opts.anchor or Vector2.zero,
		ZIndex = opts.z or 1,
		LayoutOrder = opts.order or 0,
		Parent = parent,
	})
	-- everything that grows on hover lives in Visual, so the holder keeps its place in a layout
	local visual = new("Frame", {
		Name = "Visual",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Parent = holder,
	})
	local glow: ImageLabel? = nil
	if opts.glow and family ~= "Off" and family ~= "Dark" then
		local g = math.floor(h * 0.26 + 0.5)
		local img = new("ImageLabel", {
			Name = "Glow",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, g * 2, 1, g * 2),
			ImageColor3 = f.glow,
			ImageTransparency = 0.45,
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(48, 48, 80, 80),
			SliceScale = math.clamp(g / 24, 0.25, 2),
			ZIndex = 0,
			Parent = visual,
		})
		UIImages.set(img, "glow")
		glow = img
	end
	local base = new("Frame", {
		Name = "Base",
		BackgroundColor3 = if lip > 0 then f.lip else f.bottom,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
		Parent = visual,
	})
	UIKit.corner(base, radius)
	if outline > 0 then
		UIKit.outline(base, outline)
	end
	local face = new("Frame", {
		Name = "Face",
		BackgroundColor3 = UIKit.WHITE,
		Size = UDim2.new(1, 0, 1, -lip),
		ClipsDescendants = true,
		Parent = base,
	})
	UIKit.corner(face, radius)
	local gradient = new("UIGradient", {
		Color = if opts.diagonal then ColorSequence.new(f.top, opts.diagonal) else UIKit.fillOf(f),
		Rotation = if opts.diagonal then 35 elseif f.fill then 0 else 90,
		Parent = face,
	})
	if opts.rim ~= false then
		local rim = new("UIStroke", {
			Name = "Rim",
			Thickness = math.max(1.5, h * 0.03),
			Color = UIKit.WHITE,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			BorderStrokePosition = Enum.BorderStrokePosition.Inner,
			Parent = face,
		})
		new("UIGradient", {
			Color = ColorSequence.new(f.rim, UIKit.shade(f.rim, -0.45)),
			Transparency = NumberSequence.new(0.05, 0.4),
			Rotation = 55,
			Parent = rim,
		})
	end
	if opts.studs ~= false then
		-- one stud and its gap; the tile is the video's 2 x 2 checker (one popped out, the next pressed in)
		local cell = opts.studSize or math.clamp(math.floor(h * 0.25 + 0.5), 12, 22)
		local tile = cell * 2
		local studs = new("ImageLabel", {
			Name = "Studs",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(tile, tile),
			ImageTransparency = 1 - (opts.studStrength or UIKit.STUD_STRENGTH),
			ZIndex = 1,
			Parent = face,
		})
		UIImages.set(studs, "stud_tile")
		UIKit.corner(studs, radius)
	end
	if opts.halftone then
		-- the dots in the bottom-right corner, the face's height and 0.7 of it wide, with the face's rounded corners on
		-- its right side: the lower 10/16 of the picture, which once stood 1.6 heights tall and was cut square by the
		-- face (the shines' note above)
		local ht = new("ImageLabel", {
			Name = "Halftone",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(1, 1),
			Size = UDim2.fromScale(0.7, 1),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			ImageTransparency = 0.8,
			ZIndex = 2,
			Parent = face,
		})
		UIImages.set(ht, "halftone")
		local off, px = ht.ImageRectOffset, ht.ImageRectSize
		if px.X <= 0 then
			px = Vector2.new(256, 256) -- the whole picture (tools/gen_ui_textures.py halftone())
		end
		ht.ImageRectOffset = off + Vector2.new(0, px.Y * 6 / 16)
		ht.ImageRectSize = Vector2.new(px.X, px.Y * 10 / 16)
		UIKit.corner(ht, radius)
	end
	if opts.shines ~= false and family ~= "Off" then
		local shine = new("Frame", {
			Name = "Shine",
			BackgroundColor3 = UIKit.WHITE,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 3,
			Parent = face,
		})
		UIKit.corner(shine, radius)
		local curve = new("UIGradient", { Rotation = math.deg(SHINE_TILT), Parent = shine })
		-- fitted to the design size when that is known, then to the face as drawn whenever its shape changes (by 2%:
		-- not a hover's growth)
		local fw = if size.X.Scale == 0 then size.X.Offset else 0
		local aspect = if fw > 0 and h - lip > 0 then fw / (h - lip) else 1
		fitShine(curve, aspect)
		face:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			local a = face.AbsoluteSize
			if a.X < 1 or a.Y < 1 then
				return
			end
			local now = a.X / a.Y
			if math.abs(now - aspect) > aspect * 0.02 then
				aspect = now
				fitShine(curve, now)
			end
		end)
	end
	return {
		holder = holder,
		visual = visual,
		base = base,
		face = face,
		gradient = gradient,
		glow = glow,
		family = family,
		lip = lip,
	}
end

-- repaint a surface in another family (disabled, lit tab, owned ...)
function UIKit.recolor(s: Surface, family: string)
	local f = UIKit.FAMILIES[family] or UIKit.FAMILIES.Steel
	s.family = family
	s.base.BackgroundColor3 = if s.lip > 0 then f.lip else f.bottom
	s.gradient.Color = UIKit.fillOf(f)
	s.gradient.Rotation = if f.fill then 0 else 90
	local rim = s.face:FindFirstChild("Rim")
	local rg = rim and rim:FindFirstChildOfClass("UIGradient")
	if rg then
		rg.Color = ColorSequence.new(f.rim, UIKit.shade(f.rim, -0.45))
	end
	if s.glow then
		s.glow.ImageColor3 = f.glow
		s.glow.Visible = family ~= "Off"
	end
	local sh = s.face:FindFirstChild("Shine")
	if sh and sh:IsA("GuiObject") then
		sh.Visible = family ~= "Off"
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Text (docs/UI.md section 6). The label that comes back sits inside its own hard drop shadow.

export type TextOpts = {
	font: string?, -- "pixel" (titles, bar words, prices) | "fat" (names, card titles) | "body"
	color: Color3?,
	size: UDim2?,
	position: UDim2?,
	anchor: Vector2?,
	alignX: Enum.TextXAlignment?,
	alignY: Enum.TextYAlignment?,
	outline: number?, -- 0 = none
	shadow: boolean?,
	wrap: boolean?,
	fit: boolean?, -- shrink to fit its box, never above `size`
	z: number?,
	name: string?,
	rotation: number?,
	order: number?,
	transparency: number?,
	auto: boolean?, -- size to the words (AutomaticSize XY)
}

local HIGH_CONTRAST = false

local currentScale = 1 -- the canvas's scale right now (fitAll)

-- Text that shrinks to fit: Roblox's limit on how big scaled text may get is in real pixels and takes no notice of a
-- UIScale, so it is kept in step with the canvas here (or a button's word is small on a big screen and fat on a phone)
local fits: { [UITextSizeConstraint]: number } = {}
local exactFit: { [UITextSizeConstraint]: number } = {} -- words drawn exactly in step with their button (UIKit.fitExact)
local function fitText(c: UITextSizeConstraint, px: number)
	local l = c.Parent
	local root = l and l:FindFirstAncestor("Root")
	local sc = root and root:FindFirstChildOfClass("UIScale")
	local sim = root and root.Parent and root.Parent:FindFirstChildOfClass("UIScale")
	local k = (if sc then sc.Scale else currentScale) * (if sim then sim.Scale else 1)
	local exact = exactFit[c]
	if exact then
		c.MaxTextSize = math.max(7, math.floor(px * k * exact + 0.5))
		return
	end
	c.MaxTextSize = math.max(7, math.floor(px * math.max(k, 0.8) + 0.5)) -- on a small phone it fills more of its box
end

function UIKit.text(parent: Instance?, str: string, px: number, o: TextOpts?): TextLabel
	local opts: TextOpts = o or {}
	local kind = opts.font or "fat"
	-- one font everywhere: the fat rounded one (the reference game's designer, 2026-11-29: "use it everywhere"). "pixel" is kept only as
	-- a name for titles and prices, which are drawn a little heavier.
	local face = if kind == "body" then UIKit.FONT_BODY else UIKit.FONT_FAT
	local outline = opts.outline or math.max(2, px * (if kind == "pixel" then 0.11 else 0.1))
	local drop = if opts.shadow == false then 0 else math.max(1.5, px * 0.07)
	local common = {
		BackgroundTransparency = 1,
		FontFace = face,
		Text = str,
		TextSize = px,
		TextXAlignment = opts.alignX or Enum.TextXAlignment.Center,
		TextYAlignment = opts.alignY or Enum.TextYAlignment.Center,
		TextWrapped = opts.wrap or false,
	}
	local shadow = new("TextLabel", common)
	shadow.Name = opts.name or "Text"
	shadow.TextColor3 = UIKit.OUTLINE
	shadow.TextTransparency = if drop > 0 then (opts.transparency or 0) else 1
	shadow.Size = opts.size or UDim2.fromScale(1, 1)
	shadow.Position = (opts.position or UDim2.new()) + UDim2.fromOffset(0, drop)
	shadow.AnchorPoint = opts.anchor or Vector2.zero
	shadow.ZIndex = opts.z or 5
	shadow.Rotation = opts.rotation or 0
	shadow.LayoutOrder = opts.order or 0
	if opts.auto then
		shadow.AutomaticSize = Enum.AutomaticSize.XY
		shadow.Size = UDim2.new()
	end
	local label = new("TextLabel", common)
	label.Name = "Label"
	label.TextColor3 = opts.color or UIKit.WHITE
	label.TextTransparency = opts.transparency or 0
	label.Size = UDim2.fromScale(1, 1)
	label.Position = UDim2.fromOffset(0, -drop)
	if opts.auto then
		label.AutomaticSize = Enum.AutomaticSize.XY
		label.Size = UDim2.new()
	end
	if opts.fit then
		-- (after TextWrapped: setting that to false switches TextScaled off again)
		for _, l in { shadow, label } do
			local c = new("UITextSizeConstraint", {
				MaxTextSize = math.max(7, math.floor(px * math.max(currentScale, 0.8) + 0.5)),
				MinTextSize = 6,
				Parent = l,
			})
			l.TextScaled = true
			fits[c] = px
			c.Destroying:Once(function()
				fits[c] = nil
				exactFit[c] = nil
			end)
			task.defer(fitText, c, px)
		end
	end
	if outline > 0 then
		for _, l in { shadow, label } do
			new("UIStroke", {
				Name = "Outline",
				Thickness = if HIGH_CONTRAST then outline * 1.5 else outline,
				Color = UIKit.OUTLINE,
				Transparency = opts.transparency or 0,
				LineJoinMode = Enum.LineJoinMode.Round,
				Parent = l,
			}):SetAttribute("Base", outline)
		end
	end
	label.Parent = shadow
	shadow.Parent = parent
	-- (the words hidden, their shadow with them: the shadow is the box, so a label hidden alone left a dark copy)
	label:GetPropertyChangedSignal("Visible"):Connect(function()
		shadow.Visible = label.Visible
	end)
	return label
end

-- the words of a label made by UIKit.text (keeps its shadow in step)
function UIKit.setText(label: TextLabel, str: string)
	label.Text = str
	local shadow = label.Parent
	if shadow and shadow:IsA("TextLabel") then
		shadow.Text = str
	end
end

-- the outer object of a label (what to move, hide or lay out)
function UIKit.textBox(label: TextLabel): TextLabel
	local p = label.Parent
	return if p and p:IsA("TextLabel") then p else label
end

function UIKit.setHighContrast(on: boolean)
	HIGH_CONTRAST = on
	local player = game:GetService("Players").LocalPlayer
	local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
	-- every outline remembers its own weight, so nothing has to keep a list of labels
	for _, d in playerGui:GetDescendants() do
		if d:IsA("UIStroke") then
			local base = d:GetAttribute("Base")
			if typeof(base) == "number" then
				d.Thickness = if on then base * 1.5 else base
			end
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Images

export type IconOpts = {
	position: UDim2?,
	anchor: Vector2?,
	rotation: number?,
	z: number?,
	name: string?,
	color: Color3?,
	transparency: number?,
	order: number?,
}

function UIKit.icon(parent: Instance?, name: string, size: UDim2, o: IconOpts?): ImageLabel
	local opts: IconOpts = o or {}
	local img = new("ImageLabel", {
		Name = opts.name or name,
		BackgroundTransparency = 1,
		Size = size,
		Position = opts.position or UDim2.new(),
		AnchorPoint = opts.anchor or Vector2.zero,
		Rotation = opts.rotation or 0,
		ScaleType = Enum.ScaleType.Fit,
		ImageColor3 = opts.color or UIKit.WHITE,
		ImageTransparency = opts.transparency or 0,
		ZIndex = opts.z or 4,
		LayoutOrder = opts.order or 0,
		Parent = parent,
	})
	UIImages.set(img, name)
	return img
end

function UIKit.hasImage(name: string): boolean
	return UIImages.has(name)
end

-- ---------------------------------------------------------------------------------------------------------------
-- The canvas (docs/UI.md section 10): one scale for everything, the player's UI size on top

-- ok: Roblox has laid this layer out since it was last switched on, so its AbsoluteSize is the real one (see `live`)
local roots: {
	{
		gui: ScreenGui,
		sim: Frame,
		root: Frame,
		scale: UIScale,
		simScale: UIScale,
		canvas: boolean,
		ok: boolean,
	}
} =
	{}
local userScale = 1
local testSize: Vector2? = nil
local scaleListeners: { (number) -> () } = {}
-- strong on purpose: a weak table drops an Instance's Lua handle while the Instance is still on screen
local FREE = Vector2.new(10000, 10000)
local hitLimits: { [UISizeConstraint]: Vector2 } = {} -- and how far each may grow (a neighbour is never covered)

-- A layer that is switched off keeps the size it had when it was made (800 x 600 in Studio; on a phone whatever the
-- screen was before the game turned it on its side), and only gets its real one the first time it is shown. Nothing
-- may be measured from one: the fight HUD's layer is the first the kit makes, and every window took its limit from it,
-- so on a phone the windows were small until the first fight or Test Power (the reference game's designer, 2026-12-06).
type Root = typeof(roots[1])
local function live(r: Root): boolean
	local abs = r.gui.AbsoluteSize
	return r.ok and r.gui.Enabled and abs.X >= 2 and abs.Y >= 2
end

-- the layer everything else is measured by: the first one that is on and sits inside Roblox's own buttons (the HUD,
-- the windows); with none of those, any layer that is on
local function mainRoot(): Root?
	local other: Root? = nil
	for _, r in roots do
		if r.canvas and live(r) then
			if r.gui.ScreenInsets == Enum.ScreenInsets.CoreUISafeInsets then
				return r
			end
			other = other or r
		end
	end
	return other
end

local function fitAll()
	-- what each kind of layer measures right now, read from the layers that are on
	local seen: { [Enum.ScreenInsets]: Vector2 } = {}
	for _, r in roots do
		if live(r) then
			seen[r.gui.ScreenInsets] = r.gui.AbsoluteSize
		end
	end
	for _, r in roots do
		-- (a layer that is off is fitted as its like that is on, so it is right the moment it is shown)
		local abs = if live(r)
			then r.gui.AbsoluteSize
			else (seen[r.gui.ScreenInsets] or r.gui.AbsoluteSize)
		if abs.X < 2 or abs.Y < 2 then
			continue
		end
		local view = testSize or abs
		if testSize then
			-- a pretend screen (the size checks of docs/UI.md section 10), shrunk to fit the real one
			local k = math.min(abs.X / view.X, abs.Y / view.Y, 1)
			r.sim.Size = UDim2.fromOffset(view.X, view.Y)
			r.sim.AnchorPoint = Vector2.new(0.5, 0.5)
			r.sim.Position = UDim2.fromScale(0.5, 0.5)
			r.sim.ClipsDescendants = true
			r.simScale.Scale = k
		else
			r.sim.Size = UDim2.fromScale(1, 1)
			r.sim.AnchorPoint = Vector2.zero
			r.sim.Position = UDim2.new()
			r.sim.ClipsDescendants = false
			r.simScale.Scale = 1
		end
		if r.canvas then
			local s = math.clamp(
				math.min(view.X / UIKit.DESIGN.X, view.Y / UIKit.DESIGN.Y),
				0.45,
				1.6
			) * userScale
			r.scale.Scale = s
			r.root.Size = UDim2.fromOffset(view.X / s, view.Y / s)
		end
	end
	local main = mainRoot()
	if main then
		currentScale = main.scale.Scale
	end
	local minPx = UIKit.TOUCH_MIN / currentScale
	for limit, cap in hitLimits do
		if limit.Parent == nil then
			hitLimits[limit] = nil
		else
			limit.MinSize = Vector2.new(math.min(minPx, cap.X), math.min(minPx, cap.Y))
		end
	end
	for c, px in fits do
		fitText(c, px)
	end
	for _, fn in scaleListeners do
		task.spawn(fn, currentScale)
	end
end

-- a shrink-to-fit text whose words keep the same share of their button at every size (the menu columns: a phone's are the
-- PC's drawing, smaller). k: the scale its own column has on top of the canvas's
function UIKit.fitExact(label: TextLabel, k: number)
	for _, l in { label, UIKit.textBox(label) } do
		local c = l:FindFirstChildOfClass("UITextSizeConstraint")
		if c and fits[c] then
			exactFit[c] = k
			fitText(c, fits[c])
		end
	end
end

-- canvas = false gives a root in real pixels (the top-bar circles, which copy Roblox's own sizes)
function UIKit.root(gui: ScreenGui, insets: Enum.ScreenInsets?, canvas: boolean?): Frame
	gui.ScreenInsets = insets or Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	local sim = new(
		"Frame",
		{ Name = "Sim", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui }
	)
	local simScale = new("UIScale", { Parent = sim })
	local root = new(
		"Frame",
		{ Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = sim }
	)
	local scale = new("UIScale", { Parent = root })
	local entry = {
		gui = gui,
		sim = sim,
		root = root,
		scale = scale,
		simScale = simScale,
		canvas = canvas ~= false,
		ok = false,
	}
	table.insert(roots, entry)
	-- A layer's size is believed once Roblox has laid it out while it is on: when its AbsoluteSize changes, or, when
	-- the old size was already the right one, two frames after it was made or switched on.
	local turn = 0
	local function settle()
		turn += 1
		local mine = turn
		entry.ok = false
		if not gui.Enabled then
			return
		end
		task.spawn(function()
			RunService.Heartbeat:Wait()
			RunService.Heartbeat:Wait()
			if turn == mine and gui.Enabled and not entry.ok then
				entry.ok = true
				fitAll()
			end
		end)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if gui.Enabled then
			entry.ok = true
		end
		fitAll()
	end)
	gui:GetPropertyChangedSignal("Enabled"):Connect(settle)
	settle()
	task.defer(fitAll)
	fitAll()
	return root
end

function UIKit.scale(): number
	return currentScale
end

-- the canvas's size in design pixels right now (wider than 1280 on wide screens, taller than 592 on tablets): the
-- main layer's, never a layer that is switched off (see `live`)
function UIKit.canvasSize(): Vector2
	local main = mainRoot()
	if main then
		local size = main.root.Size
		if size.X.Offset > 0 and size.Y.Offset > 0 then
			return Vector2.new(size.X.Offset, size.Y.Offset)
		end
	end
	return UIKit.DESIGN
end

-- A window is never more than 61% of the canvas wide or 72% high (docs/UI.md section 10), whatever UI size the
-- player picked: past that it stops growing. What it is scaled by, on top of the canvas's own scale
function UIKit.windowFit(size: Vector2): number
	local c = UIKit.canvasSize()
	return math.min(1, c.X * 0.61 / size.X, c.Y * 0.72 / size.Y)
end

function UIKit.onScale(fn: (number) -> ())
	table.insert(scaleListeners, fn)
end

function UIKit.setUserScale(k: number)
	userScale = math.clamp(k, 0.8, 1.2)
	fitAll()
end

-- pretend the screen is this size (nil = the real one): the five sizes every screen is checked at
function UIKit.setTestSize(size: Vector2?)
	testSize = size
	fitAll()
end

function UIKit.testSize(): Vector2?
	return testSize
end

-- ---------------------------------------------------------------------------------------------------------------
-- Pressing. The button itself is see-through and never under 44 real pixels, whatever its surface measures.

local selectionRing: Frame? = nil
local function ring(): Frame
	if not selectionRing then
		local f = new("Frame", {
			Name = "SelectionRing",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 8, 1, 8),
			Position = UDim2.fromOffset(-4, -4),
		})
		UIKit.corner(f, 10)
		new("UIStroke", { Thickness = 4, Color = UIKit.WHITE, Parent = f })
		selectionRing = f
	end
	return selectionRing :: Frame
end

function UIKit.hit(holder: GuiObject, grow: boolean?): TextButton
	local b = new("TextButton", {
		Name = "Hit",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 20,
		SelectionImageObject = ring(),
		Parent = holder,
	})
	if grow ~= false then
		local minPx = UIKit.TOUCH_MIN / currentScale
		local limit = new("UISizeConstraint", { MinSize = Vector2.new(minPx, minPx), Parent = b })
		hitLimits[limit] = FREE
		limit.Destroying:Once(function()
			hitLimits[limit] = nil
		end)
	end
	return b
end

-- any other button that must never be under 44 real pixels (a slider's track)
function UIKit.limitTouch(b: GuiObject)
	local minPx = UIKit.TOUCH_MIN / currentScale
	local limit = new("UISizeConstraint", { MinSize = Vector2.new(minPx, minPx), Parent = b })
	hitLimits[limit] = FREE
end

-- a touch area with neighbours: on a small screen it never grows wider or taller than this (design pixels), so it cannot
-- swallow a press meant for the button beside it
function UIKit.capTouch(b: GuiObject, maxW: number?, maxH: number?)
	local limit = b:FindFirstChildOfClass("UISizeConstraint")
	if limit then
		local cap = Vector2.new(maxW or FREE.X, maxH or FREE.Y)
		hitLimits[limit] = cap
		local minPx = UIKit.TOUCH_MIN / currentScale
		limit.MinSize = Vector2.new(math.min(minPx, cap.X), math.min(minPx, cap.Y))
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Components (docs/UI.md section 7)

export type Button = {
	surface: Surface,
	hit: TextButton,
	label: TextLabel?,
	icon: ImageLabel?,
	holder: Frame,
	iconName: string?,
}

-- Bar button (video 1): 3:1, the word centred in pixel letters, the icon big behind it and cropped by the bar
function UIKit.bar(
	parent: Instance?,
	family: string,
	word: string,
	size: UDim2,
	iconName: string?,
	o: SurfaceOpts?
): Button
	local opts: SurfaceOpts = o or {}
	opts.size = size
	local s = UIKit.surface(parent, family, opts)
	local h = opts.h or size.Y.Offset
	local icon: ImageLabel? = nil
	if iconName then
		local img = UIKit.icon(s.face, iconName, UDim2.fromScale(1.7, 1.7), {
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromScale(0.5, 0.62),
			z = 2,
			transparency = 0.1,
		})
		img.SizeConstraint = Enum.SizeConstraint.RelativeYY
		icon = img
	end
	local label = UIKit.text(s.face, word, math.floor(h * 0.66), {
		font = "pixel",
		z = 6,
		fit = true,
		size = UDim2.new(1, -h * 0.56, 0.8, 0),
		position = UDim2.new(0, h * 0.28, 0.1, 0),
	})
	return {
		surface = s,
		hit = UIKit.hit(s.holder),
		label = label,
		icon = icon,
		holder = s.holder,
		iconName = iconName,
	}
end

-- Square menu button (video 2): the icon fills the top and pokes out, the word runs across the bottom over it
function UIKit.square(
	parent: Instance?,
	family: string,
	word: string,
	iconName: string,
	px: number,
	o: SurfaceOpts?
): Button
	local opts: SurfaceOpts = o or {}
	opts.size = UDim2.fromOffset(px, px)
	if opts.glow == nil then
		opts.glow = true
	end
	local s = UIKit.surface(parent, family, opts)
	local icon = UIKit.icon(s.visual, iconName, UDim2.fromScale(0.86, 0.86), {
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.4),
		z = 4,
		name = "Icon",
	})
	local label = UIKit.text(s.visual, word, math.max(10, math.floor(px * 0.3)), {
		font = "fat",
		z = 6,
		fit = true,
		size = UDim2.fromScale(1.1, 0.32),
		position = UDim2.fromScale(-0.05, 0.7),
	})
	return {
		surface = s,
		hit = UIKit.hit(s.holder),
		label = label,
		icon = icon,
		holder = s.holder,
		iconName = iconName,
	}
end

-- Sticker: a picture that is the whole button, with nothing behind it (the OG badge over ANIMALS). It hovers, presses and shakes
-- like a square one
function UIKit.sticker(parent: Instance?, iconName: string, px: number, o: SurfaceOpts?): Button
	local opts: SurfaceOpts = o or {}
	local holder = new("Frame", {
		Name = opts.name or "Sticker",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(px, px),
		ZIndex = opts.z or 1,
		Parent = parent,
	})
	local visual = new("Frame", {
		Name = "Visual",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Parent = holder,
	})
	local face = new(
		"Frame",
		{ Name = "Face", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = visual }
	)
	local icon = UIKit.icon(visual, iconName, UDim2.fromScale(1.16, 1.16), {
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.5),
		z = 4,
		name = "Icon",
	})
	local s: Surface = {
		holder = holder,
		visual = visual,
		base = face,
		face = face,
		gradient = new("UIGradient", {}),
		glow = nil,
		family = "Off",
		lip = 0,
	}
	return {
		surface = s,
		hit = UIKit.hit(holder),
		label = nil,
		icon = icon,
		holder = holder,
		iconName = iconName,
	}
end

export type Pill = {
	surface: Surface,
	hit: TextButton?,
	label: TextLabel,
	holder: Frame,
	icon: GuiObject?,
}

-- Price pill: a flat bar with halftone, the currency then the number in pixel letters. currency: "robux" | "cash" | nil
function UIKit.pill(
	parent: Instance?,
	family: string,
	amount: string,
	size: UDim2,
	currency: string?,
	pressable: boolean?
): Pill
	local h = size.Y.Offset
	local s = UIKit.surface(parent, family, {
		name = "Pill",
		size = size,
		radius = 4,
		lip = 0,
		halftone = true,
		shines = false,
		studStrength = UIKit.STUD_STRENGTH * 0.8,
		outline = 3,
	})
	local row = new("Frame", {
		Name = "Row",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 5,
		Parent = s.face,
	})
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, math.floor(h * 0.14)),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	local icon: GuiObject? = nil
	if currency == "robux" then
		local g = UIKit.text(row, UIKit.ROBUX, math.floor(h * 0.66), {
			font = "body",
			auto = true,
			order = 1,
			shadow = false,
			outline = math.max(2, h * 0.07),
		})
		icon = UIKit.textBox(g)
	elseif currency == "cash" then
		icon =
			UIKit.icon(row, "icon_cash", UDim2.fromOffset(h * 0.82, h * 0.82), { order = 1, z = 5 })
	elseif currency == "gem" then
		-- (Fight for Animals) Steal a Ride's pink gem: what a power spin costs
		icon =
			UIKit.icon(row, "icon_gem", UDim2.fromOffset(h * 0.82, h * 0.82), { order = 1, z = 5 })
	end
	local label =
		UIKit.text(row, amount, math.floor(h * 0.6), { font = "pixel", auto = true, order = 2 })
	return {
		surface = s,
		hit = if pressable ~= false then UIKit.hit(s.holder) else nil,
		label = label,
		holder = s.holder,
		icon = icon,
	}
end

export type Offer = {
	surface: Surface,
	hit: TextButton,
	label: TextLabel,
	icon: ImageLabel,
	holder: Frame,
	iconName: string,
	word: TextLabel,
	price: TextLabel,
	tag: TextLabel?,
	h: number,
	wide: boolean?,
}

-- Offer: one thing for Robux where a menu button stood, Steal a Ride's "x2 Grip / ONLY 3" in this kit (the reference game's designer, 2026-11-30:
-- "bigger stand out more and center the only 3 robux at the bottom of the button"). What it multiplies by is big over its
-- name, its picture is tilted over the top-left corner, and the price stands in words on the bottom edge. All three lines
-- are on the button's own middle. `label` is the big one, `word` the name, `price` the price. `tag` (FOREVER) is in gold
-- across the top-right corner, leaning the other way from the picture on the left one (the reference game's designer, 2026-11-30).
function UIKit.offer(
	parent: Instance?,
	family: string,
	big: string,
	word: string,
	price: string,
	size: UDim2,
	iconName: string,
	o: SurfaceOpts?,
	tag: string?
): Offer
	local opts: SurfaceOpts = o or {}
	opts.size = size
	local h = opts.h or size.Y.Offset
	opts.radius = opts.radius or 12
	opts.lip = opts.lip or math.floor(h * 0.08)
	opts.outline = opts.outline or math.floor(h * 0.05)
	opts.studSize = opts.studSize or 17
	local s = UIKit.surface(parent, family, opts)
	local label = UIKit.text(s.face, big, math.floor(h * 0.53), {
		font = "pixel",
		name = "Big",
		z = 6,
		outline = h * 0.054,
		size = UDim2.new(1, -20, 0, math.floor(h * 0.54)),
		position = UDim2.fromOffset(10, math.floor(h * 0.015)),
	})
	local name = UIKit.text(s.face, word, math.floor(h * 0.335), {
		font = "pixel",
		name = "Word",
		z = 7,
		outline = h * 0.045,
		size = UDim2.new(1, -20, 0, math.floor(h * 0.36)),
		position = UDim2.fromOffset(10, math.floor(h * 0.45)),
	})
	local icon =
		UIKit.icon(s.visual, iconName, UDim2.fromOffset(math.floor(h * 0.8), math.floor(h * 0.8)), {
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromOffset(math.floor(h * 0.235), math.floor(h * 0.14)),
			rotation = -12,
			z = 8,
			name = "Icon",
		})
	local cost = UIKit.text(s.visual, price, math.floor(h * 0.275), {
		font = "fat",
		name = "Price",
		z = 9,
		outline = h * 0.044,
		anchor = Vector2.new(0.5, 0.5),
		size = UDim2.new(1, 0, 0, math.floor(h * 0.32)),
		position = UDim2.new(0.5, 0, 1, -1),
	})
	local corner: TextLabel? = nil
	if tag then
		corner = UIKit.text(s.visual, tag, math.floor(h * 0.235), {
			font = "pixel",
			name = "Tag",
			color = UIKit.FAMILIES.Sun.top,
			outline = h * 0.04,
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.new(1, -math.floor(h * 0.24), 0, math.floor(h * 0.11)),
			size = UDim2.fromOffset(math.floor(h * 1.3), math.floor(h * 0.3)),
			rotation = 18,
			z = 8,
		})
	end
	return {
		surface = s,
		hit = UIKit.hit(s.holder),
		label = label,
		icon = icon,
		holder = s.holder,
		iconName = iconName,
		word = name,
		price = cost,
		tag = corner,
		h = h,
	}
end

-- shrink-to-fit switched on or off on a label that was made without it (`px`: its size when it has the room)
local function setFit(label: TextLabel, px: number, on: boolean)
	for _, l in { label, UIKit.textBox(label) } do
		local c = l:FindFirstChildOfClass("UITextSizeConstraint")
		if on then
			if not c then
				local made = new("UITextSizeConstraint", { MinTextSize = 6, Parent = l })
				made.Destroying:Once(function()
					fits[made] = nil
					exactFit[made] = nil
				end)
				c = made
			end
			fits[c :: UITextSizeConstraint] = px
			l.TextScaled = true
			fitText(c :: UITextSizeConstraint, px)
		else
			if c then
				c:Destroy()
			end
			l.TextScaled = false
			l.TextSize = px
		end
	end
end

-- An offer whose big line is a few words ("5 SPINS", not "2X") is laid out for them (the reference game's designer, 2026-12-06, of the
-- Starter Pack's button on a phone: "looks bad ... make sure it is readable"): the picture is smaller and stays on
-- its corner, the big line has the room beside it, the tag lies along the top edge instead of across the big line,
-- and every line shrinks to fit its room, so no word is ever cut or covered. wide = false: the offer as it is made.
function UIKit.offerLay(b: Offer, wide: boolean)
	if (b.wide == true) == wide then
		return
	end
	b.wide = wide
	local h = b.h
	local big, word, tag = UIKit.textBox(b.label), UIKit.textBox(b.word), b.tag
	if wide then
		local left = math.floor(h * 0.42)
		b.icon.Size = UDim2.fromOffset(math.floor(h * 0.6), math.floor(h * 0.6))
		b.icon.Position = UDim2.fromOffset(math.floor(h * 0.15), math.floor(h * 0.17))
		big.Position = UDim2.fromOffset(left, -math.floor(h * 0.02))
		big.Size = UDim2.new(1, -(left + 8), 0, math.floor(h * 0.6))
		word.Position = UDim2.fromOffset(10, math.floor(h * 0.5))
		word.Size = UDim2.new(1, -20, 0, math.floor(h * 0.31))
	else
		b.icon.Size = UDim2.fromOffset(math.floor(h * 0.8), math.floor(h * 0.8))
		b.icon.Position = UDim2.fromOffset(math.floor(h * 0.235), math.floor(h * 0.14))
		big.Position = UDim2.fromOffset(10, math.floor(h * 0.015))
		big.Size = UDim2.new(1, -20, 0, math.floor(h * 0.54))
		word.Position = UDim2.fromOffset(10, math.floor(h * 0.45))
		word.Size = UDim2.new(1, -20, 0, math.floor(h * 0.36))
	end
	setFit(b.label, math.floor(h * 0.53), wide)
	setFit(b.word, math.floor(h * (if wide then 0.3 else 0.335)), wide)
	if tag then
		local box = UIKit.textBox(tag)
		if wide then
			box.Position = UDim2.new(1, -math.floor(h * 0.5), 0, -math.floor(h * 0.04))
			box.Size = UDim2.fromOffset(math.floor(h * 1.0), math.floor(h * 0.28))
			box.Rotation = 5
		else
			box.Position = UDim2.new(1, -math.floor(h * 0.24), 0, math.floor(h * 0.11))
			box.Size = UDim2.fromOffset(math.floor(h * 1.3), math.floor(h * 0.3))
			box.Rotation = 18
		end
		setFit(tag, math.floor(h * 0.235), wide)
	end
end

-- Item tile: a dark tinted square, the item, and a pixel tag in its top-left corner (odds are always shown)
function UIKit.tile(
	parent: Instance?,
	family: string,
	px: number,
	iconName: string?,
	tag: string?,
	o: SurfaceOpts?
): Surface
	local opts: SurfaceOpts = o or {}
	opts.size = opts.size or UDim2.fromOffset(px, px)
	opts.radius = opts.radius or 4
	opts.lip = opts.lip or 0
	opts.outline = opts.outline or 3
	if opts.shines == nil then
		opts.shines = false
	end
	if opts.studs == nil then
		opts.studs = false -- flat and clean: studs are for headers, buttons and price pills
	end
	local s = UIKit.surface(parent, family, opts)
	if family ~= "Rainbow" and family ~= "Dark" then
		-- "a dark tinted fill": the family's color, pushed toward black
		local f = UIKit.FAMILIES[family]
		s.gradient.Color = ColorSequence.new(UIKit.shade(f.top, -0.45), UIKit.shade(f.bottom, -0.6))
	end
	if iconName then
		UIKit.icon(s.visual, iconName, UDim2.fromScale(0.82, 0.82), {
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromScale(0.5, 0.52),
			z = 4,
			name = "Icon",
		})
	end
	if tag then
		UIKit.text(s.visual, tag, math.max(14, math.floor(px * 0.24)), {
			font = "pixel",
			name = "Tag",
			auto = true,
			position = UDim2.fromOffset(-2, -3),
			z = 7,
			alignX = Enum.TextXAlignment.Left,
		})
	end
	return s
end

-- ---------------------------------------------------------------------------------------------------------------
-- The hotbar and the backpack (Roll Up Animals; docs/UI.md 7: the context square, and the backpack panel)

-- the frame a slot or a card's portrait goes in (the caller fills it: Client/Game/Windows/Face)
local function picFrame(parent: Instance, size: UDim2, position: UDim2): Frame
	return new("Frame", {
		Name = "Pic",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = position,
		Size = size,
		ZIndex = 4,
		Parent = parent,
	})
end

export type Slot = {
	holder: Frame,
	surface: Surface,
	pic: Frame,
	name: TextLabel,
	size: TextLabel,
	ring: UIStroke,
	hit: TextButton,
}

-- Hotbar slot: a plain see-through dark square with the black outline (docs/UI.md's context square), the animal's
-- portrait in it and its name and size small under that. The one in your hands has a thick white ring (slot.ring).
function UIKit.slot(parent: Instance?, px: number, o: SurfaceOpts?): Slot
	local opts: SurfaceOpts = o or {}
	opts.size = UDim2.fromOffset(px, px)
	opts.radius = opts.radius or 6
	opts.lip = 0
	opts.outline = opts.outline or 3
	opts.studs, opts.shines, opts.rim, opts.glow = false, false, false, false
	local s = UIKit.surface(parent, "Dark", opts)
	s.base.BackgroundTransparency = 1
	s.face.BackgroundTransparency = 0.25
	s.gradient.Color = ColorSequence.new(Color3.fromHex("26262E"), Color3.fromHex("050507"))
	local pic = picFrame(s.visual, UDim2.fromScale(0.8, 0.62), UDim2.fromScale(0.5, 0.03))
	local name = UIKit.text(s.visual, "", math.max(9, math.floor(px * 0.17)), {
		font = "fat",
		fit = true,
		position = UDim2.fromScale(0.04, 0.62),
		size = UDim2.fromScale(0.92, 0.2),
		outline = 2,
		z = 6,
		name = "Name",
	})
	local size = UIKit.text(s.visual, "", math.max(8, math.floor(px * 0.14)), {
		font = "fat",
		fit = true,
		position = UDim2.fromScale(0.04, 0.8),
		size = UDim2.fromScale(0.92, 0.17),
		outline = 2,
		color = Color3.fromHex("D7D7E0"),
		z = 6,
		name = "Size",
	})
	local heldRing = UIKit.outline(s.holder, math.max(3, math.floor(px * 0.06 + 0.5)), UIKit.WHITE)
	heldRing.Enabled = false
	UIKit.corner(s.holder, opts.radius :: number)
	local hit = UIKit.hit(s.holder)
	UIKit.capTouch(hit, px + 4, px + 4) -- (its neighbours are a few pixels away)
	return {
		holder = s.holder,
		surface = s,
		pic = pic,
		name = name,
		size = size,
		ring = heldRing,
		hit = hit,
	}
end

export type Card = {
	holder: Frame,
	surface: Surface,
	pic: Frame,
	name: TextLabel,
	size: TextLabel,
	ring: UIStroke,
	hit: TextButton,
	lock: Frame,
	lockIcon: ImageLabel,
	lockHit: TextButton,
}

-- Backpack card: the animal's portrait on its rarity's colour (a tile, deepened so the portrait stands out of it), its
-- name and size at the bottom, and a small lock to tap at the top right (card.lockHit: its own press, 44 real pixels
-- where the card's top-right quarter allows it, never past the card's edge). The one in your hands has a thick white
-- ring (card.ring).
function UIKit.card(parent: Instance?, family: string, px: number, o: SurfaceOpts?): Card
	local s = UIKit.tile(parent, family, px, nil, nil, o)
	if family ~= "Rainbow" and family ~= "Dark" then
		local f = UIKit.FAMILIES[family]
		s.gradient.Color =
			ColorSequence.new(UIKit.shade(f.top, -0.35), UIKit.shade(f.bottom, -0.55))
	end
	local pic = picFrame(s.visual, UDim2.fromScale(0.78, 0.66), UDim2.fromScale(0.5, 0.05))
	local name = UIKit.text(s.visual, "", math.max(10, math.floor(px * 0.15)), {
		font = "fat",
		fit = true,
		position = UDim2.fromScale(0.04, 0.66),
		size = UDim2.fromScale(0.92, 0.17),
		outline = 2.5,
		z = 7,
		name = "Name",
	})
	local size = UIKit.text(s.visual, "", math.max(9, math.floor(px * 0.12)), {
		font = "fat",
		fit = true,
		position = UDim2.fromScale(0.04, 0.82),
		size = UDim2.fromScale(0.92, 0.15),
		outline = 2,
		color = Color3.fromHex("E2E2EA"),
		z = 7,
		name = "Size",
	})
	local heldRing = UIKit.outline(s.holder, 4, UIKit.WHITE)
	heldRing.Enabled = false
	UIKit.corner(s.holder, 4)
	local hit = UIKit.hit(s.holder, false)
	hit.ZIndex = 20
	-- the lock: a small dark circle with the lock glyph, top right
	local lpx = math.floor(px * 0.26 + 0.5)
	local lock = new("Frame", {
		Name = "Lock",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(lpx, lpx),
		BackgroundColor3 = UIKit.OUTLINE,
		BackgroundTransparency = 0.25,
		ZIndex = 8,
		Parent = s.visual,
	})
	UIKit.corner(lock, lpx)
	UIKit.outline(lock, 2)
	local lockIcon = UIKit.icon(lock, "glyph_lock", UDim2.fromScale(0.62, 0.62), {
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.5),
		z = 9,
		name = "Icon",
	})
	-- (anchored at the card's top-right corner, so the 44 real pixels it grows to stay on the card)
	local lockHit = new("TextButton", {
		Name = "LockHit",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(lpx + 8, lpx + 8),
		ZIndex = 22,
		SelectionImageObject = ring(),
		Parent = s.holder,
	})
	UIKit.limitTouch(lockHit)
	-- (never more than the card's top-right quarter, so a tap on the portrait holds it and never locks it; where that
	-- quarter is under 44 real pixels the caller hides LockHit and shows the lock as a badge, as the backpack's small
	-- cards do, Client/Game/Hotbar)
	UIKit.capTouch(lockHit, px * 0.5, px * 0.5)
	return {
		holder = s.holder,
		surface = s,
		pic = pic,
		name = name,
		size = size,
		ring = heldRing,
		hit = hit,
		lock = lock,
		lockIcon = lockIcon,
		lockHit = lockHit,
	}
end

export type Panel = {
	holder: Frame,
	title: TextLabel,
	count: TextLabel,
	search: TextBox,
	scroll: ScrollingFrame,
	empty: TextLabel,
	headerH: number,
}

-- Backpack panel: a window's body with no header bar (straight black, see-through, the black outline: docs/UI.md
-- 7), its title and a count on the left of its top row, a search box on the right, and a scrolling space under them.
-- It has no X: the button that opened it shuts it.
export type PanelOpts = { name: string?, z: number? }
function UIKit.panel(parent: Instance?, title: string, size: Vector2, o: PanelOpts?): Panel
	local opts: PanelOpts = o or {}
	local headerH = 52
	local holder = new("Frame", {
		Name = opts.name or "Panel",
		BackgroundColor3 = UIKit.BODY,
		BackgroundTransparency = UIKit.BODY_ALPHA,
		Size = UDim2.fromOffset(size.X, size.Y),
		ZIndex = opts.z or 1,
		Parent = parent,
	})
	UIKit.corner(holder, 6)
	UIKit.outline(holder, 4)
	local titleLabel = UIKit.text(holder, title, 26, {
		font = "pixel",
		fit = true,
		alignX = Enum.TextXAlignment.Left,
		position = UDim2.fromOffset(14, 4),
		size = UDim2.new(0.5, -14, 0, 28),
		z = 3,
		name = "Title",
	})
	local count = UIKit.text(holder, "", 16, {
		font = "fat",
		fit = true,
		alignX = Enum.TextXAlignment.Left,
		color = Color3.fromHex("D7D7E0"),
		position = UDim2.fromOffset(15, 31),
		size = UDim2.new(0.5, -15, 0, 18),
		z = 3,
		name = "Count",
	})
	local search = new("TextBox", {
		Name = "Search",
		BackgroundColor3 = UIKit.FAMILIES.Dark.top, -- (lighter than the body, so its black outline reads)
		BackgroundTransparency = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 9),
		Size = UDim2.new(0.42, 0, 0, 36),
		FontFace = UIKit.FONT_FAT,
		PlaceholderText = "SEARCH",
		PlaceholderColor3 = Color3.fromHex("8C8C9A"),
		Text = "",
		TextSize = 17,
		TextColor3 = UIKit.WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		ZIndex = 4,
		Parent = holder,
	})
	UIKit.corner(search, 4)
	UIKit.outline(search, 3)
	UIKit.pad(search, 10, 0, 10, 0)
	UIKit.limitTouch(search)
	local scroll = new("ScrollingFrame", {
		Name = "Scroll",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, headerH + 4),
		Size = UDim2.new(1, -14, 1, -(headerH + 12)),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Color3.fromHex("5A5A68"),
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		ZIndex = 2,
		Parent = holder,
	})
	local empty = UIKit.text(holder, "", 20, {
		font = "fat",
		fit = true,
		wrap = true,
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.new(0.5, 0, 0.5, headerH / 2),
		size = UDim2.new(0.86, 0, 0, 56),
		color = Color3.fromHex("D7D7E0"),
		z = 3,
		name = "Empty",
	})
	UIKit.textBox(empty).Visible = false
	return {
		holder = holder,
		title = titleLabel,
		count = count,
		search = search,
		scroll = scroll,
		empty = empty,
		headerH = headerH,
	}
end

-- Gift square: a small Violet square with a white gift, left of a Robux price that can be gifted
function UIKit.gift(parent: Instance?, px: number, order: number?): Button
	local s = UIKit.surface(parent, "Violet", {
		name = "Gift",
		size = UDim2.fromOffset(px, px),
		radius = 4,
		lip = 0,
		shines = false,
		outline = 3,
		order = order,
	})
	local icon = UIKit.icon(s.visual, "glyph_gift", UDim2.fromScale(0.7, 0.7), {
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.5),
		z = 4,
		name = "Icon",
	})
	local hit = UIKit.hit(s.holder)
	UIKit.capTouch(hit, px + 6, nil) -- the price is right beside it
	return {
		surface = s,
		hit = hit,
		label = nil,
		icon = icon,
		holder = s.holder,
		iconName = "glyph_gift",
	}
end

-- Badge: a Hot circle with a white "!" on a button's top-right corner
function UIKit.badge(parent: Instance, px: number?): Frame
	local size = px or 20
	local b = new("Frame", {
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -3, 0, 3),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = UIKit.FAMILIES.Hot.bottom,
		ZIndex = 12,
		Parent = parent,
	})
	UIKit.corner(b, size)
	UIKit.outline(b, 2.5)
	UIKit.text(
		b,
		"!",
		math.floor(size * 0.74),
		{ font = "pixel", shadow = false, outline = 0, z = 13 }
	)
	return b
end

-- Tilted pixel tag on a corner ("10x", "NEW!")
function UIKit.cornerTag(parent: Instance, str: string, px: number, tilt: number?): TextLabel
	return UIKit.text(parent, str, px, {
		font = "pixel",
		name = "CornerTag",
		auto = true,
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.new(1, -30, 0, 8),
		rotation = tilt or 16,
		z = 9,
	})
end

export type Window = {
	holder: Frame,
	header: Surface,
	title: TextLabel,
	cornerIcon: ImageLabel?,
	close: Button,
	body: Frame,
	scroll: ScrollingFrame,
	tabs: Frame,
	size: Vector2,
	family: string,
	headerH: number,
}

-- Window (video 3): a loud header on a quiet dark body; the corner icon hangs off the top-left; the X is always
-- the same Hot square at the header's right end. `size` is the whole window, header included.
function UIKit.window(
	parent: Instance?,
	title: string,
	family: string,
	iconName: string?,
	size: Vector2
): Window
	local headerH = math.floor(math.min(size.Y * 0.13, 56) + 0.5)
	local holder = new("Frame", {
		Name = "Window",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		Parent = parent,
	})
	local body = new("Frame", {
		Name = "Body",
		BackgroundColor3 = UIKit.BODY,
		BackgroundTransparency = UIKit.BODY_ALPHA,
		Position = UDim2.fromOffset(0, headerH - 2),
		Size = UDim2.new(1, 0, 1, -(headerH - 2)),
		ZIndex = 1,
		Parent = holder,
	})
	UIKit.corner(body, 4)
	UIKit.outline(body, 4)
	local scroll = new("ScrollingFrame", {
		Name = "Scroll",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, 10),
		Size = UDim2.new(1, -16, 1, -18),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Color3.fromHex("5A5A68"),
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		ZIndex = 2,
		Parent = body,
	})
	local header = UIKit.surface(holder, family, {
		name = "Header",
		size = UDim2.new(1, 0, 0, headerH),
		h = headerH,
		radius = 4,
		lip = 4,
		outline = 4,
		studSize = 15,
		z = 3,
	})
	local titleLabel = UIKit.text(header.face, title, math.floor(headerH * 0.7), {
		font = "pixel",
		fit = true,
		alignX = Enum.TextXAlignment.Left,
		position = UDim2.fromOffset(if iconName then headerH * 1.25 else 14, 0),
		size = UDim2.new(1, -(headerH * 2.5 + 8), 1, 0),
		z = 6,
		name = "Title",
	})
	local cornerIcon: ImageLabel? = nil
	if iconName then
		local px = math.floor(headerH * 1.34)
		cornerIcon = UIKit.icon(holder, iconName, UDim2.fromOffset(px, px), {
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromOffset(headerH * 0.42, headerH * 0.36),
			rotation = -12,
			z = 8,
			name = "CornerIcon",
		})
	end
	local cs = UIKit.surface(holder, "Hot", {
		name = "Close",
		size = UDim2.fromOffset(headerH, headerH),
		anchor = Vector2.new(1, 0),
		position = UDim2.fromScale(1, 0),
		radius = 4,
		lip = 4,
		outline = 4,
		z = 9,
	})
	local x = UIKit.text(cs.face, "X", math.floor(headerH * 0.7), { font = "pixel", z = 6 })
	local close: Button = {
		surface = cs,
		hit = UIKit.hit(cs.holder),
		label = x,
		icon = nil,
		holder = cs.holder,
		iconName = nil,
	}
	local tabs = new("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		Position = UDim2.new(1, 8, 0, headerH + 6),
		Size = UDim2.new(0, 40, 1, -(headerH + 6)),
		ZIndex = 3,
		Parent = holder,
	})
	return {
		holder = holder,
		header = header,
		title = titleLabel,
		cornerIcon = cornerIcon,
		close = close,
		body = body,
		scroll = scroll,
		tabs = tabs,
		size = size,
		family = family,
		headerH = headerH,
	}
end

-- A section title inside a window: pixel letters with a thin line either side
function UIKit.sectionTitle(parent: Instance?, str: string, family: string, order: number?): Frame
	local row = new("Frame", {
		Name = "Section_" .. str,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -8, 0, 38),
		LayoutOrder = order or 0,
		Parent = parent,
	})
	UIKit.text(row, "-- " .. str .. " --", 24, {
		font = "pixel",
		color = UIKit.FAMILIES[family].top,
		position = UDim2.fromOffset(0, 4),
		size = UDim2.new(1, 0, 1, -4),
	})
	return row
end

-- ---------------------------------------------------------------------------------------------------------------
-- Numbers: the same everywhere (1.2K, 3.4M); a setting switches to full numbers

local FULL_NUMBERS = false
local UNITS = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No" }

function UIKit.setFullNumbers(on: boolean)
	FULL_NUMBERS = on
end

function UIKit.commas(n: number): string
	local s = string.format("%.0f", math.floor(n)) -- (tostring writes the very big ones as 1e+21)
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

function UIKit.short(n: number): string
	if FULL_NUMBERS or n < 1000 then
		return UIKit.commas(n)
	end
	local i = 1
	while n >= 1000 and i < #UNITS do
		n /= 1000
		i += 1
	end
	-- three figures, no trailing zeros: 1.2K, 3.45K, 12.5M, 340B
	local str = if n >= 100
		then string.format("%d", math.floor(n))
		elseif n >= 10 then string.format("%.1f", math.floor(n * 10) / 10)
		else string.format("%.2f", math.floor(n * 100) / 100)
	if string.find(str, ".", 1, true) then
		str = (str:gsub("0+$", ""))
		str = (str:gsub("%.$", ""))
	end
	return str .. UNITS[i]
end

-- money a second: one decimal under 10 (a gem of 1.8/s is not one of 1/s), else as UIKit.short. The pens' signs
-- (Server/Game/Systems/Pens) write it the same way.
function UIKit.rate(n: number): string
	if n > 0 and n < 10 and math.floor(n) ~= n then
		local str = string.format("%.1f", math.floor(n * 10 + 1e-6) / 10)
		return (str:gsub("%.0$", ""))
	end
	return UIKit.short(n)
end

-- a count and its word, one or many: 1 GEM, 2 GEMS, 1,200 ORES
function UIKit.plural(n: number, word: string): string
	return UIKit.commas(n) .. " " .. word .. (if n == 1 then "" else "S")
end

-- a multiplier as people read it: ×1.5, ×2, ×12.5, ×340, ×1.2K (never rounded down to a smaller one; a final pass found the
-- multiplication sign everywhere, as the windows always wrote it)
function UIKit.times(n: number): string
	if n >= 1000 then
		return "×" .. UIKit.short(n)
	end
	local str = if n >= 100
		then string.format("%d", math.floor(n + 0.5))
		elseif n >= 10 then string.format("%.1f", math.floor(n * 10 + 0.5) / 10)
		else string.format("%.2f", math.floor(n * 100 + 0.5) / 100)
	if string.find(str, ".", 1, true) then
		str = (str:gsub("0+$", ""))
		str = (str:gsub("%.$", ""))
	end
	return "×" .. str
end

function UIKit.mmss(t: number): string
	t = math.max(0, math.ceil(t))
	if t >= 3600 then
		return string.format("%d:%02d:%02d", t // 3600, (t % 3600) // 60, t % 60)
	end
	return string.format("%d:%02d", t // 60, t % 60)
end

return UIKit
