--!strict
-- Kit: the few things every one of this game's windows does the same way, built only from Unbox An Animal's kit (UIKit, UIFx,
-- UIParts): a button that does something, words, a picture with a stand-in until Codex's arrives, the colour of a
-- rarity, a page with a list, the "are you sure?" window. Never a style of its own (manual 10-gui-and-hud.md).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit")) :: any
local Client = script.Parent.Parent.Parent
local UIFx = require(Client:WaitForChild("UIFx")) :: any
local UIParts = require(Client:WaitForChild("UIParts")) :: any
local Windows = require(Client:WaitForChild("Windows")) :: any

local Kit = {}

Kit.UIKit = UIKit
Kit.UIFx = UIFx
Kit.UIParts = UIParts
Kit.Windows = Windows
Kit.new = UIKit.new

-- the rarity families (UIKit.RARITY_FAMILY): eggs and powers
local FAMILY = {
	common = "Steel",
	uncommon = "Lime",
	rare = "Ice",
	epic = "Violet",
	legendary = "Sun",
	mythical = "Hot",
	mythic = "Hot",
	secret = "Rainbow", -- (Dark is an empty tile in a window: a Secret must never look like one)
}
function Kit.family(rarity: string): string
	return FAMILY[rarity] or "Steel"
end

local RARITY_COLOR = {
	common = Color3.fromRGB(242, 242, 242),
	uncommon = Color3.fromRGB(123, 244, 14),
	rare = Color3.fromRGB(125, 248, 248),
	epic = Color3.fromRGB(193, 59, 255),
	legendary = Color3.fromRGB(255, 214, 10),
	mythical = Color3.fromRGB(242, 31, 71),
	mythic = Color3.fromRGB(255, 61, 110),
	secret = Color3.fromRGB(255, 92, 230),
}
function Kit.color(rarity: string): Color3
	return RARITY_COLOR[rarity] or Color3.new(1, 1, 1)
end

-- a picture, or its stand-in while Codex's is still to come
function Kit.img(name: string, fallback: string): string
	return if UIKit.hasImage(name) then name else fallback
end

-- a pressable bar that does something
function Kit.button(
	parent: Instance,
	family: string,
	word: string,
	size: UDim2,
	onPress: () -> (),
	o: any?
): any
	local opts = o or {}
	local b = UIKit.bar(parent, family, word, size, opts.icon, {
		anchor = opts.anchor,
		position = opts.position,
		shines = if opts.shines == false then false else nil,
		glow = opts.glow,
		order = opts.order,
		name = opts.name,
		z = opts.z,
	})
	UIFx.button(
		b,
		{ burst = opts.burst, sound = opts.sound, quiet = opts.quiet, onPress = onPress }
	)
	return b
end

-- words, white with the black outline (UIKit.text), left or centred
function Kit.text(parent: Instance, str: string, px: number, o: any?): TextLabel
	local opts = o or {}
	return UIKit.text(parent, str, px, {
		font = opts.font or "fat",
		color = opts.color,
		alignX = opts.alignX,
		alignY = opts.alignY,
		position = opts.position,
		size = opts.size,
		anchor = opts.anchor,
		fit = opts.fit ~= false,
		wrap = opts.wrap,
		z = opts.z or 6,
		name = opts.name,
		outline = opts.outline,
		order = opts.order,
	})
end

-- a page in a window body: a scrolling list (like win.scroll), hidden until picked
function Kit.page(win: any, name: string, gap: number?): ScrollingFrame
	local page = win.scroll:Clone()
	page.Name = "Page_" .. name
	page.Visible = false
	for _, c in page:GetChildren() do
		if c:IsA("GuiObject") or c:IsA("UIGridLayout") or c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	page.Parent = win.body
	UIParts.column(page, gap or 8)
	return page
end

-- empties a frame of what was drawn in it (keeps its layouts and padding)
function Kit.clear(f: Instance)
	for _, c in f:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

-- ------------------------------------------------------------------ "are you sure?"

local confirmYes: (() -> ())? = nil
local confirmText: TextLabel? = nil
local confirmWhat = ""

-- `what` names what is asked (for example "sell"), so a tutorial can point only at the YES it means
function Kit.confirm(question: string, onYes: () -> (), what: string?)
	confirmYes = onYes
	confirmWhat = what or ""
	if confirmText then
		UIKit.setText(confirmText, question)
	end
	Windows.open("Confirm")
end

function Kit.confirmWhat(): string
	return confirmWhat
end

function Kit.startConfirm()
	Windows.register({
		id = "Confirm",
		title = "SURE?",
		family = "Steel",
		icon = "icon_info",
		size = Vector2.new(520, 260),
		effect = "studs",
		build = function(win: any)
			win.scroll.Visible = false
			confirmText = Kit.text(win.body, "", 24, {
				wrap = true,
				position = UDim2.fromOffset(16, 14),
				size = UDim2.new(1, -32, 0, 90),
			})
			Kit.button(win.body, "Lime", "YES", UDim2.fromOffset(190, 64), function()
				local fn = confirmYes
				confirmYes = nil
				Windows.close()
				if fn then
					fn()
				end
			end, {
				anchor = Vector2.new(1, 1),
				position = UDim2.new(0.5, -10, 1, -16),
				sound = "claim",
				name = "Yes",
			})
			Kit.button(win.body, "Hot", "NO", UDim2.fromOffset(190, 64), function()
				confirmYes = nil
				Windows.close()
			end, {
				anchor = Vector2.new(0, 1),
				position = UDim2.new(0.5, 10, 1, -16),
				sound = "refuse",
				name = "No",
			})
			return {}
		end,
	})
end

return Kit
