--!strict
-- Every window: built once at join and kept hidden; opening one only switches it on and plays the 0.22 s pop
-- (docs/UI.md sections 8, 9, 11, 12). Behind an open window the world blurs and dims, the HUD steps back, and one
-- subtle effect in the window's color plays outside the frame. Each window opens and closes with its own key; keys
-- are never drawn anywhere but Settings > Controls.
--   Windows.register(def)   Windows.start()   Windows.open(id)   Windows.close()   Windows.toggle(id)
--   Windows.onChange(fn(id?))   Windows.setKey(id, keyCode)   Windows.keyOf(id)

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit"))
local UIFx = require(script.Parent:WaitForChild("UIFx"))
local UISettings = require(script.Parent:WaitForChild("UISettings"))
local Input = require(script.Parent:WaitForChild("Input"))
local State = require(script.Parent:WaitForChild("State"))

local Windows = {}

export type Built = {
	rise: { GuiObject }?, -- the cards that rise in one after another as the window opens
	onOpen: (() -> ())?,
	onClose: (() -> ())?,
}
export type Def = {
	id: string,
	title: string,
	family: string,
	icon: string?,
	size: Vector2,
	key: Enum.KeyCode?,
	pad: Enum.KeyCode?,
	effect: string?, -- "sunburst" | "studs" | "icons": one per window, never all
	showCash: boolean?, -- the window spends cash: the cash counter stays, at its top-right
	when: (() -> boolean)?, -- it opens only while this says so (the OG tag's: while there is one to get)
	phone: number?, -- on a phone it grows to this share of the screen's height (past the 72% every window stops at)
	build: (win: UIKit.Window) -> Built?,
}
type Entry =
	{ def: Def, stage: Frame, scale: UIScale, win: UIKit.Window, built: Built, cash: Frame? }

local MARGIN = 96 -- room round the window inside its stage for the corner icon, the tabs and the pop's overshoot
local OPEN_S, CLOSE_S = 0.22, 0.14

local defs: { Def } = {}
local entries: { [string]: Entry } = {}
local current: string? = nil
local listeners: { (string?) -> () } = {}
local keys: { [string]: Enum.KeyCode } = {}
local bindings: { [string]: InputBinding } = {}

local windowsRoot: Frame
local backRoot: Frame
local dim: TextButton
local effects: { [string]: GuiObject } = {}
local blur: BlurEffect
local started = false
local openAt: string? = nil
local menuContext: InputContext? = nil

-- A screen under this many real pixels high is a phone held sideways.
local PHONE_H = 500

-- What a window is scaled by on top of the canvas's own scale. A window that says `phone` (the Power Spin: the reference game's designer,
-- 2026-12-06, "the frame was also too small on phone") grows on a phone to that share of the screen's height, and
-- never wider than leaves its tabs their room. Measured on the windows' own layer, never through UIKit.scale(), which
-- is the scale of whichever layer the kit fitted last.
-- Every window's limit (61% of the canvas wide, 72% high) is counted on the windows' own layer as well: on a phone
-- the kit once took it from the fight HUD's switched-off layer, and every window was small until the first fight or
-- Test Power (the reference game's designer, 2026-12-06, "after I did a test power and went back they went back to the right size").
local function fitOf(def: Def): number
	local fit = UIKit.windowFit(def.size)
	local sc = if windowsRoot then windowsRoot:FindFirstChildOfClass("UIScale") else nil
	if not sc then
		return fit
	end
	local w, h = windowsRoot.Size.X.Offset, windowsRoot.Size.Y.Offset
	if w <= 0 or h <= 0 then
		return fit
	end
	fit = math.min(1, w * 0.61 / def.size.X, h * 0.72 / def.size.Y)
	local share = def.phone
	if share and h * sc.Scale < PHONE_H then
		fit = math.min(1.5, w * 0.74 / def.size.X, h * share / def.size.Y)
	end
	return fit
end

function Windows.register(def: Def)
	table.insert(defs, def)
	if def.key then
		keys[def.id] = def.key
	end
end

-- a key that is not a window's (the backpack's): in the menus' context with them, so
-- Settings > Controls rebinds it as it does theirs (Windows.setKey(id, key)) and two of them never share a key
type Extra = { id: string, key: Enum.KeyCode?, pad: Enum.KeyCode?, fn: () -> () }
local extras: { Extra } = {}
local addExtra: ((Extra) -> ())? = nil -- (the menus' context is built: an extra key goes straight in)
function Windows.addKey(id: string, key: Enum.KeyCode?, pad: Enum.KeyCode?, fn: () -> ())
	local x = { id = id, key = key, pad = pad, fn = fn }
	table.insert(extras, x)
	if key then
		keys[id] = key
	end
	if addExtra then
		addExtra(x)
	end
end

function Windows.onChange(fn: (string?) -> ())
	table.insert(listeners, fn)
end

function Windows.current(): string?
	return current
end

function Windows.keyOf(id: string): Enum.KeyCode?
	return keys[id]
end

function Windows.setKey(id: string, key: Enum.KeyCode)
	keys[id] = key
	local b = bindings[id]
	if b then
		b.KeyCode = key
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Behind the window

local function buildBackdrop(playerGui: PlayerGui)
	local gui = UIKit.new(
		"ScreenGui",
		{ Name = "GAME_Backdrop", DisplayOrder = 10, IgnoreGuiInset = true, Parent = playerGui }
	)
	backRoot = UIKit.root(gui, Enum.ScreenInsets.None, false)
	dim = UIKit.new("TextButton", {
		Name = "Dim",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Selectable = false,
		Parent = backRoot,
	})
	dim.Activated:Connect(function()
		Windows.close()
	end)
	-- a slow sunburst centred behind the window
	local sun = UIKit.icon(dim, "sunburst", UDim2.fromScale(2.1, 2.1), {
		name = "Sunburst",
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.5),
		transparency = 0.88,
		z = 2,
	})
	sun.SizeConstraint = Enum.SizeConstraint.RelativeYY
	sun.Visible = false
	UIFx.spin(sun, 6)
	effects.sunburst = sun
	-- a faint stud grid drifting diagonally
	local studs = UIKit.new("ImageLabel", {
		Name = "StudDrift",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 128, 1, 128),
		Position = UDim2.fromOffset(-128, -128),
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(96, 96),
		ImageTransparency = 0.9,
		Visible = false,
		ZIndex = 2,
		Parent = dim,
	})
	studs.Image = (require(Shared:WaitForChild("UIImages")) :: any).get("stud_tile")
	UIFx.drift(studs, 96 / 9, { Position = UDim2.fromOffset(-128 + 96, -128 + 96) })
	effects.studs = studs
	-- a few of the window's icons falling, far apart
	local icons = UIKit.new("Frame", {
		Name = "IconFall",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 2,
		Parent = dim,
	})
	UIFx.fall(icons, "icon_star", 7, 0.14, 0.11)
	effects.icons = icons

	local existing = Lighting:FindFirstChild("GAME_UIBlur")
	if existing then
		existing:Destroy()
	end
	blur = UIKit.new(
		"BlurEffect",
		{ Name = "GAME_UIBlur", Size = 0, Enabled = false, Parent = Lighting }
	)
end

local function showEffect(def: Def?)
	local wanted = if def
			and UISettings.get("effectsBehind")
			and UIFx.effects ~= "minimal"
			and UIFx.motion == "full"
		then (def.effect or "sunburst")
		else ""
	for name, obj in effects do
		obj.Visible = name == wanted
	end
	if not def then
		return
	end
	local f = UIKit.FAMILIES[def.family]
	local tint = if def.family == "Rainbow" then UIKit.WHITE else f.glow
	local sun = effects.sunburst :: ImageLabel
	sun.ImageColor3 = tint
	local studs = effects.studs :: ImageLabel
	studs.ImageColor3 = tint
	if wanted == "icons" and def.icon then
		local images = require(Shared:WaitForChild("UIImages")) :: any
		for _, child in effects.icons:GetDescendants() do
			if child:IsA("ImageLabel") then
				images.set(child, def.icon)
			end
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Building (once, hidden)

local function buildOne(def: Def)
	local stage = UIKit.new("Frame", {
		Name = "Stage_" .. def.id,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(def.size.X + MARGIN * 2, def.size.Y + MARGIN * 2),
		Visible = false,
		Parent = windowsRoot,
	})
	local scale = UIKit.new("UIScale", { Parent = stage })
	local win = UIKit.window(stage, def.title, def.family, def.icon, def.size)
	-- taps on the window itself must not fall through to the dim behind it
	local shield = UIKit.new("TextButton", {
		Name = "Shield",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 0,
		Selectable = false,
		Parent = win.holder,
	})
	shield.Activated:Connect(function() end)
	UIFx.button(win.close, {
		onPress = function()
			Windows.close()
		end,
		sound = "close",
	})
	UIFx.gleam(win.title, 3, 2)
	if win.cornerIcon then
		UIFx.wiggle(win.cornerIcon, 5, 7)
	end
	local cash: Frame? = nil
	if def.showCash then
		local row = UIKit.new("Frame", {
			Name = "Cash",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, 0, 0, -6),
			Size = UDim2.fromOffset(260, 34),
			Parent = win.holder,
		})
		UIKit.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = row,
		})
		UIKit.icon(row, "icon_cash", UDim2.fromOffset(34, 34), { order = 1 })
		local amount = UIKit.text(row, "0", 24, {
			font = "fat",
			color = Color3.fromHex("4BE25C"),
			auto = true,
			order = 2,
			name = "Amount",
		})
		local player = Players.LocalPlayer
		local function show()
			UIKit.setText(amount, UIKit.short((player:GetAttribute("Cash") :: number?) or 0))
		end
		player:GetAttributeChangedSignal("Cash"):Connect(function()
			if stage.Visible then
				show()
			end
		end)
		stage:GetPropertyChangedSignal("Visible"):Connect(show)
		show()
		cash = row
	end
	local built: Built = def.build(win) or {}
	entries[def.id] =
		{ def = def, stage = stage, scale = scale, win = win, built = built, cash = cash }
end

-- ---------------------------------------------------------------------------------------------------------------
-- Opening and closing

local function notify()
	for _, fn in listeners do
		task.spawn(fn, current)
	end
end

local function hide(e: Entry, instant: boolean?)
	if e.built.onClose then
		task.spawn(e.built.onClose)
	end
	if instant or UIFx.motion ~= "full" then
		e.stage.Visible = false
		return
	end
	-- Roblox can only fade a whole window through a CanvasGroup, and a CanvasGroup softens everything in it, so the
	-- close is a quick shrink and gone instead of a fade (docs/UI.md section 8)
	local tw = UIFx.tween(
		e.scale,
		CLOSE_S,
		{ Scale = 0.86 * fitOf(e.def) },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	tw.Completed:Once(function()
		if current ~= e.def.id then
			e.stage.Visible = false
		end
	end)
end

local function show(e: Entry)
	local full = UIFx.motion == "full"
	e.stage.Visible = true
	local fit = fitOf(e.def)
	e.scale.Scale = if full then 0.85 * fit else fit
	if full then
		UIFx.tween(e.scale, OPEN_S, { Scale = fit }, Enum.EasingStyle.Back)
	end
	if full then
		local icon = e.win.cornerIcon
		if icon then
			-- the corner icon lands 0.05 s late with a wiggle
			local sc = UIFx.scaleOf(icon)
			sc.Scale = 0
			task.delay(0.05, function()
				UIFx.tween(sc, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
				UIFx.wiggleNow(icon, 12)
			end)
		end
		UIFx.gleamOnce(e.win.title, 0.6)
		-- the cards rise in from 12 px below, one after another 0.02 s apart
		local cards: { GuiObject } = e.built.rise or {}
		for i, card in cards do
			local rest = card:GetAttribute("RestPos")
			if typeof(rest) ~= "UDim2" then
				rest = card.Position
				card:SetAttribute("RestPos", rest)
			end
			card.Position = (rest :: UDim2) + UDim2.fromOffset(0, 12)
			task.delay((i - 1) * 0.02, function()
				UIFx.tween(card, 0.16, { Position = rest })
			end)
		end
	end
	if e.built.onOpen then
		task.spawn(e.built.onOpen)
	end
end

local function setWorld(open: boolean, def: Def?)
	local wantBlur = open and UISettings.get("blur")
	if wantBlur then
		blur.Enabled = true
	end
	local t = if open then OPEN_S else CLOSE_S
	local tw = UIFx.tween(blur, t, { Size = if wantBlur then 14 else 0 })
	if not wantBlur then
		tw.Completed:Once(function()
			if not current or not UISettings.get("blur") then
				blur.Enabled = false
			end
		end)
	end
	if open then
		dim.Visible = true
		UIFx.tween(dim, t, { BackgroundTransparency = 0.7 })
		showEffect(def)
	else
		showEffect(nil)
		local out = UIFx.tween(dim, t, { BackgroundTransparency = 1 })
		out.Completed:Once(function()
			if not current then
				dim.Visible = false
			end
		end)
	end
end

local reported: { [string]: boolean } = {}

-- `at` is where inside the window to open (a section of the Shop); the window reads it with Windows.openedAt()
function Windows.open(id: string, at: string?)
	local e = entries[id]
	if not e or (current ~= id and e.def.when and not e.def.when()) then
		return
	end
	openAt = at
	if current == id then
		if at and e.built.onOpen then
			task.spawn(e.built.onOpen)
		end
		return
	end
	if current then
		-- another window's key swaps straight to that window: the world stays blurred, the HUD stays away
		local old = entries[current]
		if old then
			hide(old, true)
		end
		UIFx.sound("tab")
	else
		UIFx.sound("open")
	end
	current = id
	setWorld(true, e.def)
	show(e)
	notify()
	if not reported[id] then
		reported[id] = true
		State.fire("an.win", { id = id }) -- (the server counts the first time a visit opens each window: server/Analytics)
	end
end

function Windows.openedAt(): string?
	return openAt
end

function Windows.close()
	if not current then
		return
	end
	local e = entries[current]
	current = nil
	if e then
		hide(e)
	end
	UIFx.sound("close")
	setWorld(false, nil)
	notify()
end

function Windows.toggle(id: string)
	if current == id then
		Windows.close()
	else
		Windows.open(id)
	end
end

function Windows.get(id: string): UIKit.Window?
	local e = entries[id]
	return if e then e.win else nil
end

-- ---------------------------------------------------------------------------------------------------------------
-- Keys: Roblox's Input Action System. One context for menus, one action per window, a binding each for keyboard and
-- gamepad. Rebinding is setting the binding's KeyCode.

local function buildKeys(playerGui: PlayerGui)
	local old = playerGui:FindFirstChild("GAME_Menus")
	if old then
		old:Destroy()
	end
	local context =
		UIKit.new("InputContext", { Name = "GAME_Menus", Priority = 1500, Sink = false })
	menuContext = context
	local function action(
		name: string,
		key: Enum.KeyCode?,
		pad: Enum.KeyCode?,
		fn: () -> ()
	): InputBinding?
		local a = UIKit.new(
			"InputAction",
			{ Name = name, Type = Enum.InputActionType.Bool, Parent = context }
		)
		local kb: InputBinding? = nil
		if key then
			kb = UIKit.new("InputBinding", { Name = "Keyboard", KeyCode = key, Parent = a })
		end
		if pad then
			UIKit.new("InputBinding", { Name = "Gamepad", KeyCode = pad, Parent = a })
		end
		a.Pressed:Connect(function()
			if Input.typing() then
				return
			end
			fn()
		end)
		return kb
	end
	for _, def in defs do
		local kb = action("Open_" .. def.id, keys[def.id], def.pad, function()
			Windows.toggle(def.id)
		end)
		if kb then
			bindings[def.id] = kb
		end
	end
	local function extra(x: Extra)
		local kb = action("Key_" .. x.id, keys[x.id], x.pad, x.fn)
		if kb then
			bindings[x.id] = kb
		end
	end
	for _, x in extras do
		extra(x)
	end
	addExtra = extra
	local closeKb = action(
		"Close",
		UISettings.get("key_Close") :: Enum.KeyCode? or Enum.KeyCode.X,
		Enum.KeyCode.ButtonB,
		function()
			Windows.close()
		end
	)
	if closeKb then
		bindings.Close = closeKb
	end
	keys.Close = Enum.KeyCode.X
	context.Parent = playerGui
end

-- every menu key off or on (Settings switches them off while it waits for a new key to be pressed)
function Windows.setKeysEnabled(on: boolean)
	if menuContext then
		menuContext.Enabled = on
	end
end

-- which window (or "Close") already uses this key, if any
function Windows.keyUser(key: Enum.KeyCode, except: string?): string?
	for id, k in keys do
		if k == key and id ~= except then
			return id
		end
	end
	return nil
end

function Windows.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	buildBackdrop(playerGui)
	local gui =
		UIKit.new("ScreenGui", { Name = "GAME_Windows", DisplayOrder = 11, Parent = playerGui })
	windowsRoot = UIKit.root(gui)
	local fxGui = UIKit.new("ScreenGui", {
		Name = "GAME_Fx",
		DisplayOrder = 30,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		Parent = playerGui,
	})
	fxGui.ScreenInsets = Enum.ScreenInsets.None
	UIFx.mount(fxGui)
	buildKeys(playerGui)
	-- one window a frame, in the order they were registered (the shop first), so a slow phone never hitches
	task.spawn(function()
		for _, def in defs do
			local ok, err = pcall(function(): string?
				buildOne(def)
				return nil
			end)
			if not ok then
				warn(`[Windows] {def.id} failed to build: {err}`)
			end
			RunService.Heartbeat:Wait()
		end
		Windows.ready = true
	end)
	UIKit.onScale(function()
		if current then
			local e = entries[current]
			e.scale.Scale = fitOf(e.def)
		end
	end)
	UISettings.onChange("blur", function()
		if current then
			setWorld(true, entries[current].def)
		end
	end)
	UIFx.onMotion(function()
		if current then
			showEffect(entries[current].def)
		end
	end)
	UISettings.onChange("effectsBehind", function()
		if current then
			showEffect(entries[current].def)
		end
	end)
end

Windows.ready = false

return Windows
