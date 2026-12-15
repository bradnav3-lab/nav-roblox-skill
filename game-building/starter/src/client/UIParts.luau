--!strict
-- Pieces more than one window uses, each built from UIKit's stack: window tabs, the feature card, the cash card,
-- progress bars, rows and grids (docs/UI.md section 7).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit"))
local UIFx = require(script.Parent:WaitForChild("UIFx"))

local UIParts = {}
local new = UIKit.new

-- what a card's price (and its gift square) does
export type Does = { buy: (() -> ())?, gift: (() -> ())? }

-- a vertical list in a window's scroll area
function UIParts.column(scroll: GuiObject, gap: number?): UIListLayout
	return new("UIListLayout", {
		Padding = UDim.new(0, gap or 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		Parent = scroll,
	})
end

-- a see-through row or block that sizes to what is in it
function UIParts.block(parent: Instance?, height: number, order: number?, name: string?): Frame
	return new("Frame", {
		Name = name or "Block",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -8, 0, height),
		LayoutOrder = order or 0,
		Parent = parent,
	})
end

function UIParts.grid(
	parent: Instance?,
	cell: Vector2,
	gap: number,
	order: number?,
	name: string?
): Frame
	local f = new("Frame", {
		Name = name or "Grid",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order or 0,
		Parent = parent,
	})
	new("UIGridLayout", {
		CellSize = UDim2.fromOffset(cell.X, cell.Y),
		CellPadding = UDim2.fromOffset(gap, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = f,
	})
	UIKit.pad(f, 4, 4, 0, 6)
	return f
end

function UIParts.hrow(
	parent: Instance?,
	gap: number,
	alignX: Enum.HorizontalAlignment?,
	alignY: Enum.VerticalAlignment?
): UIListLayout
	return new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = alignX or Enum.HorizontalAlignment.Left,
		VerticalAlignment = alignY or Enum.VerticalAlignment.Center,
		Parent = parent,
	})
end

-- ---------------------------------------------------------------------------------------------------------------
-- Tabs: square menu buttons at half size down the outside of the window's right edge; the lit one in its family,
-- the rest Steel

export type TabItem = { id: string, icon: string, family: string, word: string? }
export type Tabs = { pick: (id: string) -> (), buttons: { [string]: UIKit.Button } }

function UIParts.tabs(win: UIKit.Window, items: { TabItem }, onPick: (id: string) -> ()): Tabs
	-- as big as a finger needs on a small screen, as far as the window's height has room for that many; tabs that carry a
	-- word under their picture (the index's two) are bigger
	local n = math.max(1, #items)
	local words = false
	for _, item in items do
		words = words or item.word ~= nil
	end
	local least = if words then 70 else 38
	local lower = if words then 12 else 0 -- (wide ones stay clear of the room a finger has round the window's X)
	local function measure(): (number, number)
		local room = win.size.Y - win.headerH - 10 - lower
		local finger = UIKit.TOUCH_MIN / (UIKit.scale() * UIKit.windowFit(win.size))
		local px = math.clamp(
			math.floor((room - 6 * (n - 1)) / n),
			least,
			math.max(least, math.ceil(finger))
		)
		return px, math.min(8, math.floor((room - n * px) / math.max(1, n - 1)))
	end
	local px, gap = measure()
	local buttons: { [string]: UIKit.Button } = {}
	local families: { [string]: string } = {}
	local lit: string? = nil
	local function pick(id: string)
		if lit == id then
			return
		end
		lit = id
		for tid, b in buttons do
			UIKit.recolor(b.surface, if tid == id then families[tid] else "Steel")
		end
	end
	for i, item in items do
		local s = UIKit.surface(win.tabs, "Steel", {
			name = "Tab_" .. item.id,
			size = UDim2.fromOffset(px, px),
			position = UDim2.fromOffset(0, lower + (i - 1) * (px + gap)),
			radius = 6,
			lip = 3,
			outline = 3,
			shines = false,
			glow = false,
		})
		local size, y = if item.word then 0.68 else 0.84, if item.word then 0.38 else 0.46
		local icon = UIKit.icon(
			s.visual,
			item.icon,
			UDim2.fromScale(size, size),
			{ anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, y), name = "Icon" }
		)
		if item.word then
			UIKit.text(s.visual, item.word, 16, {
				font = "fat",
				fit = true,
				position = UDim2.new(0, 2, 1, -25),
				size = UDim2.new(1, -4, 0, 20),
				z = 7,
				name = "Word",
			})
		end
		local hit = UIKit.hit(s.holder, false) -- never over the tab above or below it
		hit.Size = UDim2.new(1, 18, 1, gap)
		local b: UIKit.Button = {
			surface = s,
			hit = hit,
			label = nil,
			icon = icon,
			holder = s.holder,
			iconName = item.icon,
		}
		UIFx.button(b, {
			jump = true,
			sound = "tab",
			onPress = function()
				pick(item.id)
				onPick(item.id)
			end,
		})
		buttons[item.id] = b
		families[item.id] = item.family
	end
	UIKit.onScale(function()
		local p, g = measure()
		if p == px and g == gap then
			return
		end
		px, gap = p, g
		for i, item in items do
			local b = buttons[item.id]
			b.holder.Size = UDim2.fromOffset(p, p)
			b.holder.Position = UDim2.fromOffset(0, lower + (i - 1) * (p + g))
			b.hit.Size = UDim2.new(1, 18, 1, g)
		end
	end)
	if items[1] then
		pick(items[1].id)
	end
	return { pick = pick, buttons = buttons }
end

-- Scroll a window's body so `target` sits exactly at its top. A ScrollingFrame's CanvasPosition is in REAL screen
-- pixels, whatever the canvas scale (measured in Studio, 2026-11-30: 100 canvas units moved the content 100 screen
-- pixels at scale 0.79), so the distance on screen is added as it is, never divided by the scale. Clamped to the
-- end of the list: the last section stops when the list runs out, it never overshoots.
function UIParts.scrollTo(scroll: ScrollingFrame, target: GuiObject, instant: boolean?): Tween?
	local onScreen = target.AbsolutePosition.Y - scroll.AbsolutePosition.Y
	local maxY = math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y)
	local y = math.clamp(scroll.CanvasPosition.Y + onScreen - 2, 0, maxY)
	if instant or UIFx.motion ~= "full" then
		scroll.CanvasPosition = Vector2.new(0, y)
		return nil
	end
	return UIFx.tween(scroll, 0.25, { CanvasPosition = Vector2.new(0, y) })
end

-- Tabs that jump to sections of one long page, and light up as you scroll past them by hand
export type SectionTabs = { pick: (id: string) -> (), go: (id: string, instant: boolean?) -> () }

function UIParts.sectionTabs(
	win: UIKit.Window,
	scroll: ScrollingFrame,
	items: { TabItem },
	sections: { [string]: GuiObject }
): SectionTabs
	local quietUntil = 0 -- while a tap's own scroll is running, the tapped tab stays lit
	local tabs: Tabs
	local function go(id: string, instant: boolean?)
		local target = sections[id]
		if not target then
			return
		end
		tabs.pick(id)
		quietUntil = os.clock() + (if instant then 0.1 else 0.4)
		UIParts.scrollTo(scroll, target, instant)
	end
	tabs = UIParts.tabs(win, items, function(id: string)
		go(id)
	end)
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if os.clock() < quietUntil then
			return
		end
		local top = scroll.AbsolutePosition.Y + 10
		local lit = items[1] and items[1].id
		for _, item in items do
			local target = sections[item.id]
			if target and target.AbsolutePosition.Y <= top then
				lit = item.id
			end
		end
		if lit then
			tabs.pick(lit)
		end
	end)
	return { pick = tabs.pick, go = go }
end

-- ---------------------------------------------------------------------------------------------------------------
-- Feature card: a wide card in a loud family with halftone, a pixel title across the top, a big icon on the left
-- that pokes out past the card's top-left corner, and a row of content on the right

export type Feature = { surface: UIKit.Surface, content: Frame, icon: ImageLabel, title: TextLabel }

function UIParts.feature(
	parent: Instance?,
	family: string,
	title: string,
	iconName: string,
	height: number,
	order: number?,
	fall: boolean?
): Feature
	local wrap = new("Frame", {
		Name = "Feature_" .. title,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -8, 0, height + 10),
		LayoutOrder = order or 0,
		Parent = parent,
	})
	local s = UIKit.surface(wrap, family, {
		name = "Card",
		size = UDim2.new(1, -8, 0, height),
		position = UDim2.fromOffset(4, 8),
		h = height,
		radius = 4,
		lip = 5,
		outline = 4,
		glow = true,
		halftone = true,
		studs = false,
		shines = false,
	})
	if fall then
		UIFx.fall(s.face, iconName, 10, 0.22)
	end
	local titleLabel = UIKit.text(s.visual, title, 28, {
		font = "pixel",
		fit = true,
		alignX = Enum.TextXAlignment.Left,
		position = UDim2.fromOffset(height * 0.92, 6),
		size = UDim2.new(1, -(height * 0.92 + 120), 0, 36),
		z = 6,
		name = "Title",
	})
	UIFx.gleam(titleLabel, 1.8, 2)
	local iconPx = math.floor(height * 0.98)
	local icon = UIKit.icon(s.visual, iconName, UDim2.fromOffset(iconPx, iconPx), {
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromOffset(height * 0.44, height * 0.46),
		rotation = -6,
		z = 7,
		name = "BigIcon",
	})
	UIFx.spring(icon, s.holder)
	local content = new("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(height * 0.92, 46),
		Size = UDim2.new(1, -(height * 0.92 + 10), 1, -56),
		ZIndex = 6,
		Parent = s.visual,
	})
	return { surface = s, content = content, icon = icon, title = titleLabel }
end

-- ---------------------------------------------------------------------------------------------------------------
-- Cash card: a two-color diagonal gradient, the title in fat letters on top, the icon in the middle poking up over
-- the title's baseline, a price pill along the bottom (with a gift square when it can be gifted)

export type Card = {
	surface: UIKit.Surface,
	pill: UIKit.Pill,
	icon: ImageLabel,
	gift: UIKit.Button?,
	title: TextLabel,
	line: TextLabel?,
}

function UIParts.cashCard(
	parent: Instance?,
	family: string,
	second: string?,
	title: string,
	iconName: string,
	price: string,
	currency: string,
	order: number?,
	does: Does?
): Card
	local gift = does ~= nil and does.gift ~= nil
	local s = UIKit.surface(parent, family, {
		name = "Card_" .. title,
		size = UDim2.fromOffset(100, 100), -- the grid sets the real size
		h = 120,
		radius = 4,
		lip = 5,
		outline = 4,
		halftone = true,
		shines = false,
		studs = false,
		diagonal = if second then Color3.fromHex(second) else nil,
		order = order,
	})
	local titleLabel = UIKit.text(s.visual, title, 25, {
		font = "fat",
		fit = true,
		position = UDim2.fromOffset(6, 6),
		size = UDim2.new(1, -12, 0, 28),
		z = 8,
		name = "Title",
	})
	local icon = UIKit.icon(s.visual, iconName, UDim2.fromScale(0.6, 0.6), {
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.46),
		z = 6,
		name = "Icon",
	})
	icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
	local row = new("Frame", {
		Name = "Buy",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -14, 0, 42),
		ZIndex = 7,
		Parent = s.visual,
	})
	UIParts.hrow(row, 5, Enum.HorizontalAlignment.Center)
	local giftBtn: UIKit.Button? = nil
	if gift then
		local g = UIKit.gift(row, 42, 1)
		UIFx.button(g, { jump = true, onPress = does and does.gift })
		giftBtn = g
	end
	local pill = UIKit.pill(
		row,
		if currency == "cash" then "Sun" else "Lime",
		price,
		UDim2.new(1, if gift then -47 else 0, 0, 42),
		currency
	)
	pill.holder.LayoutOrder = 2
	if pill.hit then
		UIFx.pressable(pill.surface, pill.hit, {
			burst = true,
			sound = "buy",
			quiet = true,
			onPress = does and does.buy,
		}, nil, iconName)
	end
	return { surface = s, pill = pill, icon = icon, gift = giftBtn, title = titleLabel }
end

-- a wide card: the icon on the left poking out, a title and one line, gift + price on the right
function UIParts.wideCard(
	parent: Instance?,
	family: string,
	second: string?,
	title: string,
	line: string?,
	iconName: string,
	price: string,
	currency: string,
	order: number?,
	does: Does?
): Card
	local gift = does ~= nil and does.gift ~= nil
	local s = UIKit.surface(parent, family, {
		name = "Card_" .. title,
		size = UDim2.fromOffset(100, 100),
		h = 120,
		radius = 4,
		lip = 5,
		outline = 4,
		halftone = true,
		shines = false,
		studs = false,
		diagonal = if second then Color3.fromHex(second) else nil,
		order = order,
	})
	local icon = UIKit.icon(s.visual, iconName, UDim2.fromScale(1.02, 1.02), {
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.new(0, 58, 0.5, -4),
		z = 7,
		rotation = -5,
		name = "Icon",
	})
	icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
	local titleLabel = UIKit.text(s.visual, title, 25, {
		font = "fat",
		fit = true,
		alignX = Enum.TextXAlignment.Left,
		position = UDim2.fromOffset(120, 7),
		size = UDim2.new(1, -128, 0, 28),
		z = 8,
		name = "Title",
	})
	local lineLabel: TextLabel? = nil
	if line then
		lineLabel = UIKit.text(s.visual, line, 14, {
			font = "body",
			wrap = true,
			alignX = Enum.TextXAlignment.Left,
			alignY = Enum.TextYAlignment.Top,
			position = UDim2.fromOffset(120, 36),
			size = UDim2.new(1, -128, 0, 34),
			z = 8,
			name = "Line",
			outline = 2.5,
			shadow = false,
		})
	end
	local row = new("Frame", {
		Name = "Buy",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -8, 1, -12),
		Size = UDim2.new(1, -126, 0, 38),
		ZIndex = 7,
		Parent = s.visual,
	})
	UIParts.hrow(row, 5, Enum.HorizontalAlignment.Right)
	local giftBtn: UIKit.Button? = nil
	if gift then
		local g = UIKit.gift(row, 38, 1)
		UIFx.button(g, { jump = true, onPress = does and does.gift })
		giftBtn = g
	end
	local pill = UIKit.pill(
		row,
		if currency == "cash" then "Sun" else "Lime",
		price,
		UDim2.fromOffset(140, 38),
		currency
	)
	pill.holder.LayoutOrder = 2
	if pill.hit then
		UIFx.pressable(pill.surface, pill.hit, {
			burst = true,
			sound = "buy",
			quiet = true,
			onPress = does and does.buy,
		}, nil, iconName)
	end
	return {
		surface = s,
		pill = pill,
		icon = icon,
		gift = giftBtn,
		title = titleLabel,
		line = lineLabel,
	}
end

-- ---------------------------------------------------------------------------------------------------------------
-- A progress bar: a dark track with the black outline, a family fill, words over it

export type Bar = { set: (frac: number, words: string?) -> (), holder: Frame }

function UIParts.progress(
	parent: Instance?,
	family: string,
	size: UDim2,
	words: string?,
	order: number?
): Bar
	local track = new("Frame", {
		Name = "Progress",
		BackgroundColor3 = Color3.fromHex("0F0F14"),
		Size = size,
		LayoutOrder = order or 0,
		Parent = parent,
	})
	UIKit.corner(track, 4)
	UIKit.outline(track, 3)
	local f = UIKit.FAMILIES[family]
	local fill = new("Frame", {
		Name = "Fill",
		BackgroundColor3 = UIKit.WHITE,
		Size = UDim2.fromScale(0, 1),
		Parent = track,
	})
	UIKit.corner(fill, 4)
	new(
		"UIGradient",
		{ Color = UIKit.fillOf(f), Rotation = if f.fill then 0 else 90, Parent = fill }
	)
	local label = UIKit.text(track, words or "", 20, {
		font = "pixel",
		fit = true,
		size = UDim2.new(1, -8, 1, -4),
		position = UDim2.fromOffset(4, 2),
		z = 6,
	})
	return {
		holder = track,
		set = function(frac: number, str: string?)
			UIFx.tween(fill, 0.3, { Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1) })
			if str then
				UIKit.setText(label, str)
			end
		end,
	}
end

-- a small pill of words on a rarity's color (the rarity's name, a size, "OWNED")
function UIParts.label(
	parent: Instance?,
	family: string,
	words: string,
	height: number,
	order: number?
): UIKit.Surface
	local s = UIKit.surface(parent, family, {
		name = "Tag_" .. words,
		size = UDim2.fromOffset(0, height),
		h = height,
		radius = 4,
		lip = 0,
		outline = 2.5,
		shines = false,
		studs = false,
		order = order,
	})
	for _, part in { s.holder, s.visual, s.base, s.face } do
		part.AutomaticSize = Enum.AutomaticSize.X
	end
	s.visual.AnchorPoint = Vector2.zero
	s.visual.Position = UDim2.new()
	local row = new("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		ZIndex = 5,
		Parent = s.face,
	})
	UIKit.pad(row, 7, 0, 7, 0)
	UIParts.hrow(row, 0)
	UIKit.text(row, words, math.floor(height * 0.56), { font = "fat", auto = true })
	return s
end

-- the white rays that turn slowly behind the best thing in a row
function UIParts.rays(parent: Instance, strength: number?): ImageLabel
	local img = UIKit.icon(parent, "sunburst", UDim2.fromScale(1.5, 1.5), {
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.5),
		transparency = 1 - (strength or 0.5),
		z = 3,
		name = "Rays",
	})
	UIFx.spin(img, 20)
	return img
end

return UIParts
