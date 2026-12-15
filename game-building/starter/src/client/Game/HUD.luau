--!strict
-- HUD: the interface over the world, cut down from Roll Up Animals' HUD (which is Fight for Animals' and so Unbox An
-- Animal's kit: the same columns, corners and words) to the starter's sample loop. Every piece comes from the kit
-- (UIKit, UIFx); nothing is styled by hand (manual 10-gui-and-hud.md).
--   * Roblox's top bar: the Settings circle, in Roblox's own look (a game adds its own circles beside it).
--   * Left column: UPGRADES (Lime), a word-only bar that opens the Upgrades window.
--   * Bottom left: cash, and cash a second under it; nothing drawn behind them.
--   * Bottom centre: what the moment needs (here the COLLECT button: HUD.actions() is where each system puts its row),
--     with a hint line over it.
--   * Top centre and middle: words only (headline, toasts and big words, on their own layer over the windows).
-- While a window is open the HUD steps off the screen, and comes back when it closes.
--   HUD.setCash(n, income?)  HUD.toast(words, color?)  HUD.headline(words?, color?, s?)  HUD.hint(words?, color?, s?)
--   HUD.bigWords(words, color?)  HUD.actions()  HUD.button(name)  HUD.cashTarget()  HUD.topButton(name)  HUD.start()

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit")) :: any
local Client = script.Parent.Parent
local UIFx = require(Client:WaitForChild("UIFx")) :: any
local UISettings = require(Client:WaitForChild("UISettings"))
local Windows = require(Client:WaitForChild("Windows")) :: any
local Input = require(Client:WaitForChild("Input")) :: any

local HUD = {}

local new = UIKit.new
local player = Players.LocalPlayer
local touch = Input.touch

local GAP, EDGE, TOP = 8, 16, 96
local BAR_W, BAR_H = 150, 54
local ACT_H = 64 -- the bottom row's height
local GREEN = Color3.fromHex("4BE25C") -- the cash counter
local INCOME = Color3.fromHex("C4F59A") -- cash a second

local holder: Frame -- (the canvas: the layout sits in it, or in the fade group while hudFade is above 0)
local fadeGroup: CanvasGroup? = nil
local root: Frame
local groups: { [string]: Frame } = {}
local columns: { [string]: Frame } = {}
local buttons: { [string]: any } = {}
local counters: Frame
local cashLabel: TextLabel
local incomeLabel: TextLabel
local actions: Frame
local hintLabel: TextLabel
local headlineLabel: TextLabel
local toastHolder: Frame
local bigLabel: TextLabel
local wordsGui: ScreenGui? = nil
local cashShown = -1
local topButtons: { [string]: TextButton } = {}

-- ---------------------------------------------------------------------------------------------------------------
-- placing (the column is one drawing on every screen, scaled up on a small one so a finger has room)

local BAR_PITCH = BAR_H + GAP + 4

local function place()
	if not root then
		return
	end
	local s = UIKit.scale()
	local k = math.max(1, UIKit.TOUCH_MIN / (BAR_PITCH * s))
	for _, c in columns do
		c.Size = UDim2.fromScale(1 / k, 1 / k)
		UIFx.scaleOf(c).Scale = k
	end
	local mirrored = UISettings.get("leftHanded") == true
	local menu = columns.Menu
	menu.Position = UDim2.fromOffset(if mirrored then -EDGE else EDGE, TOP)
	local y = 0
	for _, name in { "Upgrades" } do
		local b = buttons[name]
		if b then
			UIKit.fitExact(b.label, k)
			UIKit.capTouch(b.hit, BAR_W, BAR_PITCH)
			b.holder.Size = UDim2.fromOffset(BAR_W, BAR_H)
			b.holder.AnchorPoint = if mirrored then Vector2.new(1, 0) else Vector2.zero
			b.holder.Position = if mirrored then UDim2.new(1, 0, 0, y) else UDim2.fromOffset(0, y)
			y += BAR_H + GAP + 4
		end
	end
	counters.AnchorPoint, counters.Position = Vector2.new(0, 1), UDim2.new(0, EDGE, 1, -10)
end

-- ---------------------------------------------------------------------------------------------------------------
-- the circles in Roblox's top bar (Roblox's look, not ours)

function HUD.topButton(name: string): TextButton?
	return topButtons[name]
end

local function buildTopBar(playerGui: PlayerGui)
	local old = playerGui:FindFirstChild("GAME_TopBar")
	if old then
		old:Destroy()
	end
	local tb = new("ScreenGui", {
		Name = "GAME_TopBar",
		DisplayOrder = 7,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		-- (Sibling, as every other screen of the kit's: with Roblox's default, Global, a word's white label drew under
		-- its own dark shadow label)
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})
	tb.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	local slots: { TextButton } = {}
	local function circle(name: string, glyph: string, press: () -> ())
		local b = new("TextButton", {
			Name = name,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = Color3.fromRGB(18, 18, 21),
			BackgroundTransparency = 0.08,
			Size = UDim2.fromOffset(44, 44),
			Parent = tb,
		})
		UIKit.corner(b, 22)
		local icon = UIKit.icon(
			b,
			glyph,
			UDim2.fromScale(0.52, 0.52),
			{ anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.5), z = 2 }
		)
		local sc = UIFx.scaleOf(icon)
		b.MouseEnter:Connect(function()
			b.BackgroundTransparency = 0
			UIFx.tween(sc, 0.12, { Scale = 1.12 })
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundTransparency = 0.08
			UIFx.tween(sc, 0.15, { Scale = 1 })
		end)
		b.Activated:Connect(function()
			UIFx.sound("press")
			press()
		end)
		table.insert(slots, b)
		topButtons[name] = b
	end
	circle("Settings", "glyph_settings", function()
		Windows.toggle("Settings")
	end)
	local function placeBar()
		local barH = GuiService.TopbarInset.Height
		local on = barH > 0
		local want = if on
			then Enum.ScreenInsets.TopbarSafeInsets
			else Enum.ScreenInsets.DeviceSafeInsets
		if tb.ScreenInsets ~= want then
			tb.ScreenInsets = want
		end
		local h = if on then math.clamp(barH - 14, 32, 44) else 44
		local x = if on then 8 else 16
		local y = if on then barH - h - 2 else 12
		for _, b in slots do
			b.Size = UDim2.fromOffset(h, h)
			b.Position = UDim2.fromOffset(x, y)
			local corner = b:FindFirstChildOfClass("UICorner")
			if corner then
				corner.CornerRadius = UDim.new(0, h / 2)
			end
			x += h + 8
		end
	end
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeBar)
	placeBar()
end

-- ---------------------------------------------------------------------------------------------------------------
-- building

local function menuBar(name: string, family: string, word: string, window: string)
	local b = UIKit.bar(
		columns.Menu,
		family,
		word,
		UDim2.fromOffset(BAR_W, BAR_H),
		nil,
		{ name = name, glow = true }
	)
	UIFx.button(b, {
		jump = true,
		onPress = function()
			Windows.toggle(window)
		end,
	})
	if b.label then
		UIFx.gleam(b.label, 0.8, 19.2)
	end
	buttons[name] = b
end

local function build(playerGui: PlayerGui)
	local gui = new(
		"ScreenGui",
		{ Name = "GAME_HUD", DisplayOrder = 5, ResetOnSpawn = false, Parent = playerGui }
	)
	local canvas = UIKit.root(gui)
	holder = canvas
	root = new("Frame", {
		Name = "Layout",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = canvas,
	})
	for _, name in { "Menu", "Corner", "Bottom" } do
		groups[name] = new(
			"Frame",
			{ Name = name, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = root }
		)
	end
	columns.Menu = new("Frame", {
		Name = "Column",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = groups.Menu,
	})
	menuBar("Upgrades", "Lime", "UPGRADES", "Upgrades")

	-- bottom left: cash and cash a second (nothing drawn behind them)
	counters = new("Frame", {
		Name = "Counters",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, EDGE, 1, -10),
		Size = UDim2.fromOffset(380, 72),
		Parent = groups.Corner,
	})
	UIKit.icon(
		counters,
		"icon_cash",
		UDim2.fromOffset(54, 54),
		{ position = UDim2.fromOffset(0, 0), name = "CashIcon" }
	)
	cashLabel = UIKit.text(counters, "0", 38, {
		font = "fat",
		color = GREEN,
		alignX = Enum.TextXAlignment.Left,
		size = UDim2.fromOffset(320, 46),
		position = UDim2.fromOffset(60, 2),
		outline = 4.5,
		name = "Cash",
	})
	UIKit.text(counters, "+", 16, {
		font = "fat",
		color = INCOME,
		size = UDim2.fromOffset(14, 20),
		position = UDim2.fromOffset(62, 48),
		name = "Plus",
	})
	UIKit.icon(
		counters,
		"icon_cash",
		UDim2.fromOffset(20, 20),
		{ position = UDim2.fromOffset(78, 48), name = "IncomeIcon" }
	)
	incomeLabel = UIKit.text(counters, "0/s", 16, {
		font = "fat",
		color = INCOME,
		alignX = Enum.TextXAlignment.Left,
		size = UDim2.fromOffset(250, 20),
		position = UDim2.fromOffset(102, 48),
		name = "Income",
	})

	-- bottom centre: what the moment needs (each system puts its own row here: HUD.actions())
	actions = new("Frame", {
		Name = "Actions",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(600, ACT_H),
		Parent = groups.Bottom,
	})
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Parent = actions,
	})
	local actScale = new("UIScale", { Scale = 1, Parent = actions })
	hintLabel = UIKit.text(groups.Bottom, "", 20, {
		font = "fat",
		fit = true,
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, -16 - ACT_H - 12),
		size = UDim2.fromOffset(620, 26),
		name = "Hint",
	})
	UIKit.textBox(hintLabel).Visible = false

	-- words: headlines, toasts and the big words (their own layer, so they stay while a window is open)
	local words = new(
		"ScreenGui",
		{ Name = "GAME_HUDWords", DisplayOrder = 20, ResetOnSpawn = false, Parent = playerGui }
	)
	wordsGui = words
	local wordsRoot = UIKit.root(words)
	headlineLabel = UIKit.text(wordsRoot, "", 26, {
		font = "fat",
		anchor = Vector2.new(0.5, 0),
		position = UDim2.new(0.5, 0, 0, 12),
		size = UDim2.fromOffset(560, 32),
		name = "Headline",
		transparency = 1,
	})
	toastHolder = new("Frame", {
		Name = "Toasts",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.26),
		Size = UDim2.fromOffset(600, 120),
		Parent = wordsRoot,
	})
	new("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Parent = toastHolder,
	})
	-- (a fifth of the way down, never over the middle: no effect hides the player)
	bigLabel = UIKit.text(wordsRoot, "", 44, {
		font = "fat",
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.2),
		size = UDim2.fromOffset(900, 60),
		name = "BigWords",
		transparency = 1,
	})
	UIKit.textBox(bigLabel).Visible = false
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)

	-- the bottom row is bigger for a finger (Settings > Controls > Touch button size)
	local function hands()
		local s = UISettings.get("touchSize")
		actScale.Scale = if not touch()
			then 1
			elseif s == "Small" then 0.9
			elseif s == "Large" then 1.3
			else 1.12
		place()
	end
	Input.onChange(hands)
	UISettings.onChange("touchSize", hands)
	hands()
	UIKit.onScale(function()
		place()
	end)
end

-- ---------------------------------------------------------------------------------------------------------------
-- what the game calls

local function fadeText(label: TextLabel, to: number, t: number)
	local box = UIKit.textBox(label)
	for _, l in { label, box } do
		UIFx.tween(l, t, { TextTransparency = to })
		local st = l:FindFirstChild("Outline")
		if st then
			UIFx.tween(st, t, { Transparency = to })
		end
	end
end

-- the cash counter counts up to a new amount; a jump bigger than a few seconds of income bumps it
function HUD.setCash(amount: number, income: number?)
	if cashShown < 0 then
		cashShown = amount
		UIKit.setText(cashLabel, UIKit.short(amount))
	elseif amount ~= cashShown then
		local up = amount - cashShown
		local rate = income or 0
		UIFx.countTo(
			cashLabel,
			cashShown,
			amount,
			UIKit.short,
			if math.abs(up) > rate * 3 + 1 then 0.5 else 0.9
		)
		if math.abs(up) > rate * 2.5 + 1 then
			UIFx.bump(UIKit.textBox(cashLabel))
		end
		cashShown = amount
	end
	if income then
		UIKit.setText(incomeLabel, UIKit.rate(income) .. "/s")
	end
end

-- a line over the bottom row (nil: none); it goes by itself after `seconds`
local hintSerial = 0
function HUD.hint(words: string?, color: Color3?, seconds: number?)
	hintSerial += 1
	local mine = hintSerial
	local box = UIKit.textBox(hintLabel)
	if not words then
		if box.Visible then
			fadeText(hintLabel, 1, 0.25)
		end
		return
	end
	UIKit.setText(hintLabel, words)
	hintLabel.TextColor3 = color or UIKit.WHITE
	box.Visible = true
	fadeText(hintLabel, 0, 0.12)
	UIFx.popIn(box)
	task.delay(seconds or 2.6, function()
		if hintSerial == mine then
			fadeText(hintLabel, 1, 0.35)
		end
	end)
end

local headSerial = 0
function HUD.headline(words: string?, color: Color3?, seconds: number?)
	headSerial += 1
	local mine = headSerial
	if words then
		UIKit.setText(headlineLabel, words)
		headlineLabel.TextColor3 = color or UIKit.WHITE
		fadeText(headlineLabel, 0, 0.2)
		UIFx.bump(UIKit.textBox(headlineLabel))
		task.delay(seconds or 4, function()
			if headSerial == mine then
				fadeText(headlineLabel, 1, 0.4)
			end
		end)
	else
		fadeText(headlineLabel, 1, 0.4)
	end
end

type Toast = { label: TextLabel, box: TextLabel, words: string, serial: number, gone: boolean }
local toasts: { Toast } = {}

local function untoast(t: Toast)
	if t.gone then
		return
	end
	t.gone = true
	fadeText(t.label, 1, 0.4)
	task.wait(0.45)
	local i = table.find(toasts, t)
	if i then
		table.remove(toasts, i)
	end
	t.box:Destroy()
end

-- a short line in the middle (three at most; the same words again bump the one showing instead of stacking)
function HUD.toast(words: string, color: Color3?)
	for _, t in toasts do
		if t.words == words and not t.gone then
			t.serial += 1
			UIFx.bump(t.box)
			local mine = t.serial
			task.delay(2.2, function()
				if t.serial == mine then
					untoast(t)
				end
			end)
			return
		end
	end
	while #toasts >= 3 do
		local old = table.remove(toasts, 1) :: Toast
		old.gone = true
		old.box:Destroy()
	end
	local label = UIKit.text(
		toastHolder,
		words,
		18,
		{ font = "fat", size = UDim2.new(1, 0, 0, 24), color = color, name = "Toast" }
	)
	local t: Toast =
		{ label = label, box = UIKit.textBox(label), words = words, serial = 1, gone = false }
	table.insert(toasts, t)
	UIFx.popIn(t.box)
	task.delay(2.2, function()
		if t.serial == 1 then
			untoast(t)
		end
	end)
end

-- fat words a fifth of the way down for a big moment (Settings > Interface > Big words turns them off)
local bigSerial = 0
function HUD.bigWords(words: string, color: Color3?)
	if UISettings.get("bigWords") == false then
		return
	end
	local box = UIKit.textBox(bigLabel)
	bigSerial += 1
	local mine = bigSerial
	UIKit.setText(bigLabel, words)
	bigLabel.TextColor3 = color or UIKit.WHITE
	box.Visible = true
	fadeText(bigLabel, 0, 0.05)
	local sc = UIFx.scaleOf(box)
	if UIFx.motion == "full" then
		sc.Scale = 0.4
		UIFx.tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	task.delay(1.8, function()
		if bigSerial == mine then
			fadeText(bigLabel, 1, 0.4)
		end
	end)
end

function HUD.actions(): Frame
	return actions
end

function HUD.button(name: string): any
	return buttons[name]
end

function HUD.cashTarget(): GuiObject
	return UIKit.textBox(cashLabel)
end

-- ---------------------------------------------------------------------------------------------------------------

function HUD.start()
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	build(playerGui)
	buildTopBar(playerGui)
	local hiddenByKey = false
	local away = {
		Menu = function(): UDim2
			return UDim2.fromOffset(if UISettings.get("leftHanded") then 360 else -360, 0)
		end,
		Corner = function(): UDim2
			return UDim2.fromOffset(-460, 0)
		end,
		Bottom = function(): UDim2
			return UDim2.fromOffset(0, 240)
		end,
	}
	local function refresh()
		local hide = Windows.current() ~= nil or hiddenByKey
		for name, frame in groups do
			if UIFx.motion ~= "full" then
				frame.Position = UDim2.new()
				frame.Visible = not hide
			elseif hide then
				frame.Visible = true
				UIFx.tween(
					frame,
					0.14,
					{ Position = away[name]() },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
			else
				frame.Visible = true
				UIFx.tween(frame, 0.24, { Position = UDim2.new() }, Enum.EasingStyle.Back)
			end
		end
		local w = wordsGui
		if w then
			w.Enabled = true
		end
	end
	-- Settings > Interface > HUD see-through: the one place a CanvasGroup is used, and only while it is above 0 (a
	-- window is never faded with one: a switched-off ScreenGui with a CanvasGroup kept a stale size on real phones)
	local function applyFade()
		local a = (UISettings.get("hudFade") or 0) / 100
		if a > 0 then
			local g = fadeGroup
			if not g then
				g = new("CanvasGroup", {
					Name = "Fade",
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 1),
					Parent = holder,
				})
				fadeGroup = g
			end
			(g :: CanvasGroup).GroupTransparency = a
			root.Parent = g
		else
			root.Parent = holder
		end
	end
	applyFade()
	UISettings.onChange("hudFade", applyFade)
	Windows.onChange(refresh)
	UISettings.onChange("leftHanded", function()
		place()
		refresh()
	end)
	UIFx.onMotion(refresh)
	UISettings.onChange("hideHud", function(on: boolean)
		hiddenByKey = on
		refresh()
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if hiddenByKey and input.UserInputType == Enum.UserInputType.Keyboard then
			UISettings.set("hideHud", false)
		end
	end)
	place()
	refresh()
end

return HUD
