--!strict
-- Settings (Fight for Animals' SettingsWindow, by way of Mine A Diamond and Roll Up Animals; rows from Client/UISettings): one
-- window, Steel, tabs down the right edge. Every row is a name on the left and a control on the right (a switch, a
-- slider, a row of chips, a key). Every setting applies the moment it changes and each tab has "Reset this tab". This
-- is the only place a key is ever shown.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit")) :: any
local Client = script.Parent.Parent
local UIFx = require(Client:WaitForChild("UIFx")) :: any
local UIParts = require(Client:WaitForChild("UIParts")) :: any
local UISettings = require(Client:WaitForChild("UISettings"))
local Windows = require(Client:WaitForChild("Windows")) :: any
local HUD = require(script.Parent:WaitForChild("HUD"))
local Store = require(script.Parent:WaitForChild("Store"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local SettingsWindow = {}
local new = UIKit.new

local ROW_H = 52
-- keys Roblox already uses are off limits (docs/UI.md section 12)
local RESERVED: { [Enum.KeyCode]: boolean } = {
	[Enum.KeyCode.W] = true,
	[Enum.KeyCode.A] = true,
	[Enum.KeyCode.S] = true,
	[Enum.KeyCode.D] = true,
	[Enum.KeyCode.Space] = true,
	[Enum.KeyCode.LeftShift] = true,
	[Enum.KeyCode.RightShift] = true,
	[Enum.KeyCode.I] = true,
	[Enum.KeyCode.O] = true,
	[Enum.KeyCode.Tab] = true,
	[Enum.KeyCode.Escape] = true,
	[Enum.KeyCode.Slash] = true,
	[Enum.KeyCode.Backquote] = true,
	[Enum.KeyCode.E] = true, -- (Roblox's prompts)
	[Enum.KeyCode.Up] = true,
	[Enum.KeyCode.Down] = true,
	[Enum.KeyCode.Left] = true, -- (walking, and turning the camera)
	[Enum.KeyCode.Right] = true,
	[Enum.KeyCode.F9] = true,
	[Enum.KeyCode.F11] = true,
}

local function rowFrame(parent: Instance, row: UISettings.Row, order: number): Frame
	local s = UIKit.surface(parent, "Dark", {
		name = "Row_" .. row.key,
		size = UDim2.new(1, -12, 0, ROW_H),
		h = ROW_H,
		radius = 4,
		lip = 0,
		outline = 3,
		studs = false,
		shines = false,
		rim = false,
		order = order,
	})
	UIKit.text(s.visual, row.name, 21, {
		font = "fat",
		fit = true,
		alignX = Enum.TextXAlignment.Left,
		position = UDim2.fromOffset(12, 0),
		size = UDim2.new(1, -330, 1, 0),
		z = 6,
		name = "Name",
	})
	local right = new("Frame", {
		Name = "Control",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(300, ROW_H - 10),
		ZIndex = 6,
		Parent = s.visual,
	})
	return right
end

local function toggle(right: Frame, row: UISettings.Row)
	local b = UIKit.bar(
		right,
		"Lime",
		"ON",
		UDim2.fromOffset(92, 40),
		nil,
		{ anchor = Vector2.new(1, 0.5), position = UDim2.fromScale(1, 0.5), shines = false }
	)
	local function show(v: boolean)
		UIKit.recolor(b.surface, if v then "Lime" else "Off")
		if b.label then
			UIKit.setText(b.label, if v then "ON" else "OFF")
		end
	end
	UIFx.button(b, {
		quiet = true,
		onPress = function()
			if row.locked then
				return
			end
			UISettings.set(row.key, not UISettings.get(row.key))
		end,
	})
	if row.locked then
		UIKit.text(right, "always", 18, {
			font = "fat",
			alignX = Enum.TextXAlignment.Right,
			size = UDim2.new(1, -104, 1, 0),
			outline = 2,
			shadow = false,
		})
	end
	UISettings.onChange(row.key, show)
	show(UISettings.get(row.key) == true)
end

local function slider(right: Frame, row: UISettings.Row)
	local min, max, step = row.min or 0, row.max or 100, row.step or 1
	local track = new("Frame", {
		Name = "Track",
		BackgroundColor3 = Color3.fromHex("0F0F14"),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.fromOffset(204, 16),
		ZIndex = 6,
		Parent = right,
	})
	UIKit.corner(track, 8)
	UIKit.outline(track, 3)
	local fill = new("Frame", {
		Name = "Fill",
		BackgroundColor3 = UIKit.WHITE,
		Size = UDim2.fromScale(0, 1),
		ZIndex = 6,
		Parent = track,
	})
	UIKit.corner(fill, 8)
	new("UIGradient", { Color = UIKit.fillOf(UIKit.FAMILIES.Ice), Rotation = 90, Parent = fill })
	local knob = new("Frame", {
		Name = "Knob",
		BackgroundColor3 = UIKit.WHITE,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(24, 28),
		ZIndex = 7,
		Parent = track,
	})
	UIKit.corner(knob, 6)
	UIKit.outline(knob, 3)
	local value = UIKit.text(right, "", 18, {
		font = "fat",
		alignX = Enum.TextXAlignment.Right,
		size = UDim2.new(0, 76, 1, 0),
		position = UDim2.new(1, -76, 0, 0),
		name = "Value",
	})
	local function show(v: number)
		local frac = math.clamp((v - min) / (max - min), 0, 1)
		fill.Size = UDim2.fromScale(frac, 1)
		knob.Position = UDim2.fromScale(frac, 0.5)
		UIKit.setText(
			value,
			if row.unit == "s" then string.format("%.1f s", v) else string.format("%d%%", v)
		)
	end
	local hit = new("TextButton", {
		Name = "Hit",
		Text = "",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -10, 0.5, 0),
		Size = UDim2.new(1, 20, 0, 44),
		ZIndex = 8,
		Parent = track,
	})
	UIKit.limitTouch(hit)
	local dragging = false
	local function at(x: number)
		local frac =
			math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		local v = min + frac * (max - min)
		v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
		UISettings.set(row.key, v)
	end
	hit.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			at(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if
			dragging
			and (
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			at(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)
	UISettings.onChange(row.key, show)
	show(UISettings.get(row.key) :: number)
end

local function chips(right: Frame, row: UISettings.Row)
	UIParts.hrow(right, 6, Enum.HorizontalAlignment.Right)
	local made: { [string]: any } = {}
	local function show(v: string)
		for option, b in made do
			UIKit.recolor(b.surface, if option == v then "Ice" else "Off")
		end
	end
	local options: { string } = row.options or {}
	for i, option in options do
		local width = 40 + math.ceil(#option * 10.5)
		local b = UIKit.bar(
			right,
			"Off",
			option,
			UDim2.fromOffset(width, 38),
			nil,
			{ shines = false, order = i }
		)
		b.holder.LayoutOrder = i
		UIFx.button(b, {
			quiet = true,
			sound = "tab",
			onPress = function()
				UISettings.set(row.key, option)
			end,
		})
		made[option] = b
	end
	UISettings.onChange(row.key, show)
	show(UISettings.get(row.key) :: string)
end

local listening: { row: UISettings.Row, done: () -> () }? = nil
local toastFn: ((string) -> ())? = function(words: string)
	HUD.toast(words)
end

local function keyRow(right: Frame, row: UISettings.Row)
	local b = UIKit.bar(
		right,
		"Steel",
		"",
		UDim2.fromOffset(150, 40),
		nil,
		{ anchor = Vector2.new(1, 0.5), position = UDim2.fromScale(1, 0.5), shines = false }
	)
	local function show(v: Enum.KeyCode)
		if b.label then
			UIKit.setText(b.label, string.upper(v.Name))
		end
		UIKit.recolor(b.surface, "Steel")
	end
	UIFx.button(b, {
		quiet = true,
		onPress = function()
			if listening then
				listening.done()
			end
			UIKit.recolor(b.surface, "Sun")
			if b.label then
				UIKit.setText(b.label, "PRESS A KEY")
			end
			Windows.setKeysEnabled(false) -- or the key being picked would open or close a window
			listening = {
				row = row,
				done = function()
					Windows.setKeysEnabled(true)
					show(UISettings.get(row.key) :: Enum.KeyCode)
				end,
			}
		end,
	})
	UISettings.onChange(row.key, function(v: Enum.KeyCode)
		show(v)
		if row.window then
			Windows.setKey(row.window, v)
		end
	end)
	show(UISettings.get(row.key) :: Enum.KeyCode)
end

function SettingsWindow.build(win: any): any
	win.scroll.Visible = false
	local pages: { [string]: any } = {}
	local tabItems: { any } = {}
	for _, tab in UISettings.TABS do
		local page = win.scroll:Clone()
		page.Name = "Page_" .. tab.id
		page.Visible = false
		page.Parent = win.body
		UIParts.column(page, 6)
		for i, row in tab.rows do
			if row.kind == "note" then
				local n = UIParts.block(page, 44, i, "Note_" .. row.key)
				UIKit.text(n, row.name, 18, {
					font = "fat",
					fit = true,
					wrap = true,
					alignX = Enum.TextXAlignment.Left,
					position = UDim2.fromOffset(12, 0),
					size = UDim2.new(1, -24, 1, 0),
					outline = 2,
					shadow = false,
					transparency = 0.15,
				})
				continue
			end
			local right = rowFrame(page, row, i)
			if row.kind == "toggle" then
				toggle(right, row)
			elseif row.kind == "slider" then
				slider(right, row)
			elseif row.kind == "chips" then
				chips(right, row)
			elseif row.kind == "key" then
				keyRow(right, row)
			elseif row.kind == "button" then
				local b = UIKit.bar(
					right,
					if row.key == "resetAll" then "Hot" else "Ice",
					row.action or "GO",
					UDim2.fromOffset(130, 40),
					nil,
					{
						anchor = Vector2.new(1, 0.5),
						position = UDim2.fromScale(1, 0.5),
						shines = false,
					}
				)
				UIFx.button(b, {
					quiet = true,
					onPress = function()
						if row.key == "resetAll" then
							UISettings.resetAll()
							HUD.toast("Every setting is back to normal!")
						elseif row.key == "credits" then
							HUD.toast(
								GameConfig.TITLE .. ". Thank you for playing!" -- (the credits' wording is the game's owner's call)
							)
						end
					end,
				})
			elseif row.kind == "code" then
				local box = new("TextBox", {
					Name = "Code",
					BackgroundColor3 = Color3.fromHex("0F0F14"),
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromScale(0, 0.5),
					Size = UDim2.fromOffset(170, 40),
					FontFace = UIKit.FONT_FAT,
					PlaceholderText = "CODE",
					Text = "",
					TextSize = 17,
					TextColor3 = UIKit.WHITE,
					ClearTextOnFocus = false,
					ZIndex = 6,
					Parent = right,
				})
				UIKit.corner(box, 4)
				UIKit.outline(box, 3)
				local b = UIKit.bar(right, "Lime", "REDEEM", UDim2.fromOffset(120, 40), nil, {
					anchor = Vector2.new(1, 0.5),
					position = UDim2.fromScale(1, 0.5),
					shines = false,
				})
				local busy = false
				local function redeem()
					local code =
						string.upper((string.match(box.Text, "^%s*(.-)%s*$") :: string?) or "")
					if busy or code == "" then
						return
					end
					busy = true
					-- (the server answers with a "codeResult" event: Client/Game/Interface shows it)
					Store.send("code", { code = code })
					box.Text = ""
					task.delay(1, function()
						busy = false
					end)
				end
				UIFx.button(b, { quiet = true, burst = true, onPress = redeem })
				box.FocusLost:Connect(function(enter: boolean)
					if enter then
						redeem()
					end
				end)
			end
		end
		for _, d in page:GetDescendants() do
			if d.Name == "Hit" and d:IsA("GuiObject") then
				UIKit.capTouch(d, nil, ROW_H + 4)
			end
		end
		if tab.id ~= "Extras" then
			local foot = UIParts.block(page, 56, 900, "Reset")
			local reset = UIKit.bar(
				foot,
				"Hot",
				"RESET THIS TAB",
				UDim2.fromOffset(250, 46),
				nil,
				{ anchor = Vector2.new(0.5, 0), position = UDim2.new(0.5, 0, 0, 4), shines = false }
			)
			UIFx.button(reset, {
				onPress = function()
					UISettings.reset(tab.id)
				end,
			})
		end
		pages[tab.id] = page
		table.insert(tabItems, { id = tab.id, icon = tab.icon, family = "Ice" })
	end
	local function show(id: string)
		for pid, page in pages do
			page.Visible = pid == id
		end
		if listening then
			listening.done()
			listening = nil
		end
	end
	local tabs = UIParts.tabs(win, tabItems, show)

	-- a key being picked: the next key pressed is it
	UserInputService.InputBegan:Connect(function(input: InputObject)
		local l = listening
		if not l or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		listening = nil
		if RESERVED[input.KeyCode] or input.KeyCode.Value == 0 then -- (0: a key Roblox has no name for)
			l.done()
			if toastFn then
				toastFn("That key is taken")
			end
			return
		end
		for _, tab in UISettings.TABS do
			for _, other in tab.rows do
				if
					other.kind == "key"
					and other.key ~= l.row.key
					and UISettings.get(other.key) == input.KeyCode
				then
					l.done()
					if toastFn then
						toastFn("That key already does: " .. other.name)
					end
					return
				end
			end
		end
		UISettings.set(l.row.key, input.KeyCode)
		l.done()
	end)

	return {
		onOpen = function()
			tabs.pick("Sound")
			show("Sound")
		end,
		onClose = function()
			if listening then
				listening.done()
				listening = nil
			end
		end,
	}
end

function SettingsWindow.setToast(fn: (string) -> ())
	toastFn = fn
end

function SettingsWindow.start()
	Windows.register({
		id = "Settings",
		title = "SETTINGS",
		family = "Steel",
		icon = "icon_settings",
		size = Vector2.new(736, 424),
		key = Enum.KeyCode.P,
		pad = Enum.KeyCode.DPadDown,
		effect = "studs",
		build = SettingsWindow.build,
	})
	UISettings.onChange("motion", function(v: string)
		UIFx.setMotion(string.lower(v))
	end)
	UISettings.onChange("effects", function(v: string)
		UIFx.setEffects(string.lower(v))
	end)
end

return SettingsWindow
