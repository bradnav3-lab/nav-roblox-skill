--!strict
-- The moment something becomes yours (the reference game's designer, 2026-11-29: "a success animation when purchasing something and like
-- pop up over the middle of the screen showing what you purchased and make it look just as nice"). The thing you
-- got lands big in the middle of the screen on turning rays in its color, its name under it, icons bursting out,
-- the success sound; it leaves on its own after a moment, or at once on a tap. Built once, hidden, like the windows.
--   PurchaseFX.show(iconName, title, line?, family?, top?, portrait?)
--   (portrait: a 3D picture drawn in the icon's place, for a thing with no flat icon)
-- Shown only when the server says so: a purchase that went through, a gift, a reward.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit"))
local UIImages = require(Shared:WaitForChild("UIImages")) :: any
local UIFx = require(script.Parent:WaitForChild("UIFx"))

local PurchaseFX = {}
local new = UIKit.new

local STAY = 2.4

local root: Frame
local dim: TextButton
local raysA: ImageLabel
local raysB: ImageLabel
local glow: ImageLabel
local stage: Frame
local icon: ImageLabel
local topLabel: TextLabel
local titleLabel: TextLabel
local lineLabel: TextLabel
local serial = 0
local queue: { { icon: string, title: string, line: string?, family: string?, top: string?, portrait: any } } =
	{}
local showing = false

local function hide()
	if not showing then
		return
	end
	showing = false
	serial += 1
	if UIFx.motion == "full" then
		local sc = UIFx.scaleOf(stage)
		local tw =
			UIFx.tween(sc, 0.14, { Scale = 0.7 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		UIFx.tween(dim, 0.14, { BackgroundTransparency = 1 })
		tw.Completed:Once(function()
			if not showing then
				dim.Visible = false
			end
		end)
	else
		dim.Visible = false
	end
	if #queue > 0 then
		local nextOne = table.remove(queue, 1)
		task.delay(0.18, function()
			if nextOne then
				PurchaseFX.show(
					nextOne.icon,
					nextOne.title,
					nextOne.line,
					nextOne.family,
					nextOne.top,
					nextOne.portrait
				)
			end
		end)
	end
end

function PurchaseFX.show(
	iconName: string,
	title: string,
	line: string?,
	family: string?,
	top: string?,
	portrait: ((parent: GuiObject) -> ())?
)
	if not root then
		return
	end
	if showing then
		table.insert(queue, {
			icon = iconName,
			title = title,
			line = line,
			family = family,
			top = top,
			portrait = portrait,
		})
		return
	end
	showing = true
	serial += 1
	local mine = serial
	local f = UIKit.FAMILIES[family or "Sun"] or UIKit.FAMILIES.Sun
	local tint = if family == "Rainbow" then UIKit.WHITE else f.glow
	raysA.ImageColor3, raysB.ImageColor3, glow.ImageColor3 = tint, UIKit.WHITE, tint
	UIImages.set(icon, if UIKit.hasImage(iconName) then iconName else "icon_star")
	for _, c in icon:GetChildren() do
		if c:IsA("ViewportFrame") then
			c:Destroy()
		end
	end
	icon.ImageTransparency = if portrait then 1 else 0
	if portrait then
		portrait(icon)
	end
	UIKit.setText(topLabel, top or "YOU GOT")
	UIKit.setText(titleLabel, title)
	UIKit.setText(lineLabel, line or "")
	titleLabel.TextColor3 = if family == "Rainbow" then UIKit.WHITE else f.top
	dim.Visible = true
	UIFx.sound("success")
	local sc = UIFx.scaleOf(stage)
	local isc = UIFx.scaleOf(icon)
	if UIFx.motion ~= "full" then
		sc.Scale, isc.Scale = 1, 1
		dim.BackgroundTransparency = 0.3
	else
		dim.BackgroundTransparency = 1
		UIFx.tween(dim, 0.15, { BackgroundTransparency = 0.3 })
		sc.Scale = 0.3
		UIFx.tween(sc, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
		-- the thing itself lands a beat later, bigger, and settles
		isc.Scale = 0
		task.delay(0.08, function()
			if serial ~= mine then
				return
			end
			local up = UIFx.tween(isc, 0.2, { Scale = 1.25 }, Enum.EasingStyle.Back)
			up.Completed:Once(function()
				if serial == mine then
					UIFx.tween(isc, 0.18, { Scale = 1 })
					UIFx.wiggleNow(icon, 9)
					UIFx.burst(icon, iconName)
				end
			end)
		end)
		task.delay(0.55, function()
			if serial == mine then
				UIFx.burst(icon, "icon_star")
			end
		end)
		for i, label in { topLabel, titleLabel, lineLabel } do
			local box = UIKit.textBox(label)
			local lsc = UIFx.scaleOf(box)
			lsc.Scale = 0
			task.delay(0.12 + i * 0.06, function()
				if serial == mine then
					UIFx.tween(lsc, 0.24, { Scale = 1 }, Enum.EasingStyle.Back)
				end
			end)
		end
		UIFx.gleamOnce(titleLabel, 0.7)
	end
	task.delay(STAY, function()
		if serial == mine then
			hide()
		end
	end)
end

-- a card is up, or another one waits for it
function PurchaseFX.busy(): boolean
	return showing or #queue > 0
end

function PurchaseFX.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local gui = new(
		"ScreenGui",
		{ Name = "GAME_Success", DisplayOrder = 25, IgnoreGuiInset = true, Parent = playerGui }
	)
	root = UIKit.root(gui, Enum.ScreenInsets.None)
	dim = new("TextButton", {
		Name = "Dim",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Selectable = false,
		Parent = root,
	})
	dim.Activated:Connect(hide)
	stage = new("Frame", {
		Name = "Stage",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(700, 480),
		Parent = dim,
	})
	raysA = UIKit.icon(stage, "sunburst", UDim2.fromOffset(620, 620), {
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.42),
		transparency = 0.25,
		z = 1,
		name = "Rays",
	})
	raysB = UIKit.icon(stage, "sunburst", UDim2.fromOffset(420, 420), {
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.42),
		transparency = 0.55,
		z = 2,
		name = "Rays2",
	})
	UIFx.spin(raysA, 28)
	UIFx.spin(raysB, -40)
	glow = UIKit.icon(stage, "glow", UDim2.fromOffset(360, 360), {
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.42),
		transparency = 0.35,
		z = 3,
		name = "Glow",
	})
	icon = UIKit.icon(stage, "icon_star", UDim2.fromOffset(230, 230), {
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.42),
		z = 5,
		name = "Thing",
	})
	topLabel = UIKit.text(stage, "YOU GOT", 26, {
		font = "fat",
		anchor = Vector2.new(0.5, 0),
		position = UDim2.fromScale(0.5, 0),
		size = UDim2.fromOffset(600, 34),
		z = 6,
		name = "Top",
	})
	titleLabel = UIKit.text(stage, "", 50, {
		font = "pixel",
		fit = true,
		anchor = Vector2.new(0.5, 0),
		position = UDim2.fromScale(0.5, 0.72),
		size = UDim2.fromOffset(680, 62),
		z = 6,
		name = "Title",
	})
	lineLabel = UIKit.text(stage, "", 22, {
		font = "fat",
		fit = true,
		anchor = Vector2.new(0.5, 0),
		position = UDim2.new(0.5, 0, 0.72, 66),
		size = UDim2.fromOffset(640, 30),
		z = 6,
		name = "Line",
	})
	UIFx.gleam(titleLabel, 1.4, 1.2)
end

return PurchaseFX
