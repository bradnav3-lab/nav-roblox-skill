--!strict
-- Motion for the interface (docs/UI.md section 8): Smooth, Gleam, Jump, Lean, Burst, Spin, Spring, Wiggle, Fall.
-- Every number is a starting value to tune in play. One Heartbeat drives every looping effect, and only the ones on
-- screen: each entry's visibility (hidden ancestors, and being scrolled out of a list) is rechecked a few entries a
-- frame, so nothing is walked all at once. Constant drifts (falling icons, the stud grid) are engine tweens, bursts
-- come from a pool, and a loop that is at rest returns before it touches anything.
--   UIFx.button(btn, { onPress, jump, lean, burst, sound })   hover / press / release for anything from UIKit
--   UIFx.gleam(label, period)    UIFx.spin(img)    UIFx.wiggle(obj)    UIFx.fall(card, icon)    UIFx.spring(icon)
--   UIFx.pulse(icon)    UIFx.glint(surface)    what an offer on the HUD does to be noticed; nothing else there has either
--   UIFx.shake(btn, on)   REBIRTH on the HUD while you can: it shakes itself every couple of seconds
--   UIFx.motion = "full" | "reduced" | "off"   (Settings > Interface > Motion; set with UIFx.setMotion)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit"))
local UIImages = require(Shared:WaitForChild("UIImages")) :: any

local UIFx = {}

UIFx.motion = "full"
UIFx.effects = "full" -- "full" | "reduced" | "minimal" (Settings > Picture > Effects amount)

-- sounds: hover, press, release, open, close, tab, buy, claim, refuse, success (client/UISound plays them)
local soundHook: ((string) -> ())? = nil
function UIFx.setSoundHook(fn: (string) -> ())
	soundHook = fn
end
function UIFx.sound(name: string)
	if soundHook then
		soundHook(name)
	end
end

local function moving(): boolean
	return UIFx.motion == "full"
end

local function tween(
	obj: Instance,
	t: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
): Tween
	local tw = TweenService:Create(
		obj,
		TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end
UIFx.tween = tween

local function scaleOf(g: GuiObject): UIScale
	local sc = g:FindFirstChild("FxScale")
	if sc and sc:IsA("UIScale") then
		return sc
	end
	local n = Instance.new("UIScale")
	n.Name = "FxScale"
	n.Parent = g
	return n
end
UIFx.scaleOf = scaleOf

-- ---------------------------------------------------------------------------------------------------------------
-- One loop for everything that keeps moving

type Loop = { obj: GuiObject, step: (dt: number, t: number) -> (), on: boolean }
local loops: { Loop } = {}
local clock = 0
local cursor = 0
-- a one-shot (a wiggle as a window lands, a single gleam) owns its object until this time: the loop keeps off it
local hold: { [Instance]: number } = {}

local function visible(g: GuiObject): boolean
	local p: Instance? = g
	local scroll: ScrollingFrame? = nil
	while p do
		if p:IsA("GuiObject") then
			if not p.Visible then
				return false
			end
			if not scroll and p:IsA("ScrollingFrame") then
				scroll = p
			end
		elseif p:IsA("ScreenGui") then
			if not p.Enabled then
				return false
			end
			break
		end
		p = p.Parent
	end
	if p == nil then
		return false
	end
	if scroll then
		-- scrolled out of its list: not on screen
		local top, bottom =
			scroll.AbsolutePosition.Y, scroll.AbsolutePosition.Y + scroll.AbsoluteSize.Y
		local y = g.AbsolutePosition.Y
		if y > bottom or y + g.AbsoluteSize.Y < top then
			return false
		end
	end
	return true
end

local function addLoop(obj: GuiObject, step: (dt: number, t: number) -> ())
	table.insert(loops, { obj = obj, step = step, on = false })
end
UIFx.loop = addLoop

RunService.Heartbeat:Connect(function(dt: number)
	clock += dt
	local n = #loops
	if n == 0 then
		return
	end
	-- recheck a slice each frame: every entry about four times a second
	local slice = math.max(1, math.ceil(n / 15))
	for _ = 1, slice do
		cursor += 1
		if cursor > #loops then
			cursor = 1
		end
		local l = loops[cursor]
		if not l then
			break
		end
		if l.obj.Parent == nil then
			hold[l.obj] = nil
			table.remove(loops, cursor)
			cursor -= 1
		else
			l.on = visible(l.obj)
		end
	end
	if UIFx.motion ~= "full" then
		return
	end
	for _, l in loops do
		if l.on then
			l.step(dt, clock)
		end
	end
end)

-- ---------------------------------------------------------------------------------------------------------------
-- Constant drifts are engine tweens (no script runs while they move); Motion pauses and resumes them

local drifts: { Tween } = {}

local function drift(obj: Instance, seconds: number, props: { [string]: any }): Tween
	local tw = TweenService:Create(
		obj,
		TweenInfo.new(seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
		props
	)
	table.insert(drifts, tw)
	if moving() then
		tw:Play()
	end
	return tw
end
UIFx.drift = drift

local motionListeners: { () -> () } = {}
function UIFx.onMotion(fn: () -> ())
	table.insert(motionListeners, fn)
end

function UIFx.setMotion(mode: string)
	UIFx.motion = mode
	for i = #drifts, 1, -1 do
		local tw = drifts[i]
		local target = tw.Instance :: Instance?
		if target == nil or target.Parent == nil then
			tw:Cancel()
			table.remove(drifts, i)
		elseif mode == "full" then
			tw:Play()
		else
			tw:Pause()
		end
	end
	for _, fn in motionListeners do
		task.spawn(fn)
	end
end

function UIFx.setEffects(mode: string)
	UIFx.effects = mode
	for _, fn in motionListeners do
		task.spawn(fn)
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Burst pool

local POOL = 28
local pool: { ImageLabel } = {}
local poolGui: ScreenGui? = nil
local poolNext = 1

function UIFx.mount(gui: ScreenGui)
	poolGui = gui
	for i = 1, POOL do
		local img = Instance.new("ImageLabel")
		img.Name = "Fx" .. i
		img.BackgroundTransparency = 1
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.ScaleType = Enum.ScaleType.Fit
		img.Visible = false
		img.ZIndex = 50
		img.Parent = gui
		pool[i] = img
	end
end

local function take(): ImageLabel
	local img = pool[poolNext]
	poolNext = poolNext % POOL + 1
	return img
end

-- hide a pooled image when ITS tween ends; a tween cut short by the slot being reused must not hide the new one
local function release(tw: Tween, img: ImageLabel, after: (() -> ())?)
	tw.Completed:Once(function(state: Enum.PlaybackState)
		if state == Enum.PlaybackState.Completed then
			img.Visible = false
			if after then
				after()
			end
		end
	end)
end

-- Burst: 12 small copies of the icon fly out of the button's centre, 0.6 s in the air, shrinking as they fade
function UIFx.burst(from: GuiObject, iconName: string?)
	if #pool == 0 or not poolGui or UIFx.effects == "minimal" then
		return
	end
	local centre = from.AbsolutePosition + from.AbsoluteSize / 2
	local inset = (poolGui :: ScreenGui).AbsolutePosition
	local h = from.AbsoluteSize.Y
	if not moving() then
		-- reduced motion: a single flash
		local flash = take()
		local id, off, size = UIImages.get("glow")
		flash.Image, flash.ImageRectOffset, flash.ImageRectSize = id, off, size
		flash.Position = UDim2.fromOffset(centre.X - inset.X, centre.Y - inset.Y)
		flash.Size = UDim2.fromOffset(h * 2.4, h * 2.4)
		flash.ImageTransparency = 0.3
		flash.Rotation = 0
		flash.Visible = true
		release(tween(flash, 0.3, { ImageTransparency = 1 }), flash)
		return
	end
	local id, off, size = UIImages.get(iconName or "icon_star")
	if id == "" then
		id, off, size = UIImages.get("icon_star")
	end
	local reach = h * 0.5 + h * 0.6
	for i = 1, 12 do
		local img = take()
		local ang = (i / 12) * math.pi * 2 + math.random() * 0.4
		local dist = reach * (0.75 + math.random() * 0.5)
		local px = h * (0.26 + math.random() * 0.14)
		img.Image, img.ImageRectOffset, img.ImageRectSize = id, off, size
		img.ImageTransparency = 0
		img.Position = UDim2.fromOffset(centre.X - inset.X, centre.Y - inset.Y)
		img.Size = UDim2.fromOffset(px, px)
		img.Rotation = math.random(-30, 30)
		img.Visible = true
		release(
			tween(img, 0.6, {
				Position = UDim2.fromOffset(
					centre.X - inset.X + math.cos(ang) * dist * 1.5,
					centre.Y - inset.Y + math.sin(ang) * dist
				),
				Size = UDim2.fromOffset(px * 0.3, px * 0.3),
				ImageTransparency = 1,
				Rotation = img.Rotation + math.random(-90, 90),
			}, Enum.EasingStyle.Quart),
			img
		)
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Smooth (+ Jump, Lean, Burst): every pressable thing

export type ButtonFx = {
	onPress: (() -> ())?,
	jump: boolean?, -- the icon hops on hover
	lean: boolean?, -- the icon tilts on hover
	burst: boolean?, -- icons fly out on click
	sound: string?, -- the release sound (default "release")
	quiet: boolean?, -- no growth on hover (rows in a list)
}

local REST, HOVER, DOWN =
	Color3.fromRGB(255, 255, 255), Color3.fromRGB(226, 226, 232), Color3.fromRGB(190, 190, 198)

local function iconRest(icon: ImageLabel): (UDim2, number)
	local p = icon:GetAttribute("RestPos")
	if typeof(p) ~= "UDim2" then
		icon:SetAttribute("RestPos", icon.Position)
		icon:SetAttribute("RestRot", (icon:GetAttribute("RestRot") :: number?) or icon.Rotation) -- (a shake has written it down already)
		return icon.Position, (icon:GetAttribute("RestRot") :: number?) or 0
	end
	return p, (icon:GetAttribute("RestRot") :: number?) or 0
end

function UIFx.button(btn: UIKit.Button, fx: ButtonFx?)
	local opts: ButtonFx = fx or {}
	local s = btn.surface
	local sc = scaleOf(s.visual)
	local hovering, down = false, false
	local enabled = true
	local function settle()
		local target = if down then 0.94 elseif hovering and not opts.quiet then 1.08 else 1
		if not moving() then
			-- reduced motion: Smooth becomes a color change
			sc.Scale = 1
			s.face.BackgroundColor3 = if down then DOWN elseif hovering then HOVER else REST
			s.face.Position = UDim2.fromOffset(0, if down then s.lip else 0)
			return
		end
		s.face.BackgroundColor3 = REST
		if down then
			tween(sc, 0.06, { Scale = target })
			tween(s.face, 0.06, { Position = UDim2.fromOffset(0, s.lip) })
		else
			tween(
				sc,
				if hovering then 0.12 else 0.22,
				{ Scale = target },
				if hovering then Enum.EasingStyle.Quad else Enum.EasingStyle.Back
			)
			tween(s.face, 0.1, { Position = UDim2.new() })
		end
	end
	local function hover(on: boolean)
		if hovering == on or not enabled then
			return
		end
		hovering = on
		settle()
		if on then
			UIFx.sound("hover")
		end
		local icon = btn.icon
		if icon and moving() then
			local rest, rot = iconRest(icon)
			if on and opts.jump then
				local up = tween(icon, 0.11, { Position = rest - UDim2.fromOffset(0, 8) })
				up.Completed:Once(function(state: Enum.PlaybackState)
					if hovering and state == Enum.PlaybackState.Completed then
						tween(icon, 0.3, { Position = rest }, Enum.EasingStyle.Bounce)
					end
				end)
			elseif on and opts.lean then
				local over = tween(icon, 0.14, { Rotation = rot + 10 })
				over.Completed:Once(function(state: Enum.PlaybackState)
					if state == Enum.PlaybackState.Completed then
						tween(icon, 0.35, { Rotation = rot }, Enum.EasingStyle.Back)
					end
				end)
			elseif not on then
				tween(icon, 0.15, { Position = rest, Rotation = rot })
			end
		end
	end
	local hit = btn.hit
	hit.MouseEnter:Connect(function()
		if UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
			hover(true)
		end
	end)
	hit.MouseLeave:Connect(function()
		hover(false)
		if down then
			down = false
			settle()
		end
	end)
	hit.SelectionGained:Connect(function()
		hover(true)
	end)
	hit.SelectionLost:Connect(function()
		hover(false)
	end)
	hit.MouseButton1Down:Connect(function()
		if not enabled then
			return
		end
		down = true
		settle()
		UIFx.sound("press")
	end)
	hit.MouseButton1Up:Connect(function()
		if down then
			down = false
			settle()
		end
	end)
	hit.Activated:Connect(function()
		if not enabled then
			UIFx.sound("refuse")
			return
		end
		down = false
		settle()
		UIFx.sound(opts.sound or "release")
		if opts.burst then
			UIFx.burst(s.visual, btn.iconName)
		end
		if opts.onPress then
			opts.onPress()
		end
	end)
	btn.holder:SetAttribute("FxEnabled", true)
	btn.holder:GetAttributeChangedSignal("FxEnabled"):Connect(function()
		enabled = btn.holder:GetAttribute("FxEnabled") == true
		if not enabled then
			hovering, down = false, false
			settle()
		end
	end)
end

-- a pill or a tile that has only a surface and a hit
function UIFx.pressable(
	surface: UIKit.Surface,
	hit: TextButton,
	fx: ButtonFx?,
	icon: ImageLabel?,
	iconName: string?
)
	UIFx.button({
		surface = surface,
		hit = hit,
		label = nil,
		icon = icon,
		holder = surface.holder,
		iconName = iconName,
	}, fx)
end

function UIFx.setEnabled(btn: UIKit.Button, on: boolean)
	btn.holder:SetAttribute("FxEnabled", on)
end

-- ---------------------------------------------------------------------------------------------------------------
-- Gleam: a band of light sweeps left to right across the letters and their outline, then pauses, forever

local PARKED = Vector2.new(-1, 0)

function UIFx.gleam(label: TextLabel, sweepS: number?, pauseS: number?, offset: number?)
	local sweepT, pause = sweepS or 1.8, pauseS or 2
	local band = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(236, 236, 240)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(236, 236, 240)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(236, 236, 240)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(236, 236, 240)),
	})
	local strokeBand = ColorSequence.new({
		ColorSequenceKeypoint.new(0, UIKit.OUTLINE),
		ColorSequenceKeypoint.new(0.38, UIKit.OUTLINE),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 150, 170)),
		ColorSequenceKeypoint.new(0.62, UIKit.OUTLINE),
		ColorSequenceKeypoint.new(1, UIKit.OUTLINE),
	})
	local g = Instance.new("UIGradient")
	g.Name = "Gleam"
	g.Color = band
	g.Rotation = 20
	g.Offset = PARKED
	g.Parent = label
	local sg: UIGradient? = nil
	local stroke = label:FindFirstChild("Outline")
	if stroke then
		local n = Instance.new("UIGradient")
		n.Name = "Gleam"
		n.Color = strokeBand
		n.Rotation = 20
		n.Offset = PARKED
		n.Parent = stroke
		sg = n
	end
	local period = sweepT + pause
	local shift = offset or (math.random() * period)
	local parked = true
	addLoop(label, function(_dt: number, t: number)
		local k = ((t + shift) % period) / sweepT
		if k >= 1 then
			-- the pause: park once, then cost nothing until the next sweep
			if not parked then
				parked = true
				g.Offset = PARKED
				if sg then
					sg.Offset = PARKED
				end
			end
			return
		end
		local owned = hold[label]
		if owned and owned > clock then
			return
		end
		parked = false
		local at = Vector2.new(-1 + k * 2, 0)
		g.Offset = at
		if sg then
			sg.Offset = at
		end
	end)
	return g
end

-- one sweep now (a window's title as it opens)
function UIFx.gleamOnce(label: TextLabel, sweepS: number?)
	local g = label:FindFirstChild("Gleam")
	if not (g and g:IsA("UIGradient")) or not moving() then
		return
	end
	local t = sweepS or 0.6
	hold[label] = clock + t + 0.05
	g.Offset = PARKED
	tween(g, t, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Linear)
	local stroke = label:FindFirstChild("Outline")
	local sg = stroke and stroke:FindFirstChild("Gleam")
	if sg and sg:IsA("UIGradient") then
		sg.Offset = PARKED
		tween(sg, t, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Linear)
	end
end

-- Spin: a white sunburst turning about 20 degrees a second
function UIFx.spin(img: GuiObject, degPerS: number?)
	local speed = degPerS or 20
	addLoop(img, function(dt: number)
		img.Rotation = (img.Rotation + speed * dt) % 360
	end)
end

-- Wiggle: swings side to side briefly every few seconds, then rests
function UIFx.wiggle(obj: GuiObject, everyS: number?, deg: number?)
	local rest = obj.Rotation
	local every, amp = everyS or 4, deg or 8
	local shift = math.random() * every
	local resting = true
	addLoop(obj, function(_dt: number, t: number)
		local owned = hold[obj]
		if owned and owned > clock then
			return
		end
		local k = (t + shift) % every
		if k < 0.6 then
			resting = false
			obj.Rotation = rest + math.sin(k / 0.6 * math.pi * 4) * amp * (1 - k / 0.6)
		elseif not resting then
			resting = true
			obj.Rotation = rest
		end
	end)
end

function UIFx.wiggleNow(obj: GuiObject, deg: number?)
	if not moving() then
		return
	end
	local rest = (obj:GetAttribute("WiggleRest") :: number?) or obj.Rotation
	obj:SetAttribute("WiggleRest", rest)
	local amp = deg or 10
	hold[obj] = clock + 0.5
	local a = tween(obj, 0.07, { Rotation = rest + amp })
	a.Completed:Once(function(state: Enum.PlaybackState)
		if state ~= Enum.PlaybackState.Completed then
			return
		end
		local b = tween(obj, 0.1, { Rotation = rest - amp * 0.7 })
		b.Completed:Once(function(state2: Enum.PlaybackState)
			if state2 == Enum.PlaybackState.Completed then
				tween(obj, 0.25, { Rotation = rest }, Enum.EasingStyle.Back)
			end
		end)
	end)
end

-- Shake: while on() says so, a button gives itself a quick shake every couple of seconds, then rests (REBIRTH on the HUD when
-- you can: the reference game's designer, 2026-12-01). It jumps from side to side and its picture rattles; the first shake comes at once. Only the
-- picture is ever turned: Roblox does not clip what is inside a turned frame, and the shines would stand out of it.
local SHAKE_S = 0.8
function UIFx.shake(btn: UIKit.Button, on: () -> boolean, everyS: number?, px: number?)
	local obj, icon = btn.surface.visual, btn.icon
	local rest, turn = obj.Position, if icon then icon.Rotation else 0
	if icon then
		icon:SetAttribute("RestRot", turn) -- (a first hover in the middle of a shake must not take its tilt for how it stands)
	end
	local every, amp = everyS or 2.2, px or 7
	local from: number? = nil -- since when it has been on
	local resting = true
	local function still()
		if not resting then
			resting = true
			obj.Position = rest
			if icon then
				icon.Rotation = turn
			end
		end
	end
	addLoop(obj, function(_dt: number, t: number)
		if not on() then
			from = nil
			still()
			return
		end
		local start = from or t
		from = start
		local k = ((t - start) % every) / SHAKE_S
		if k >= 1 then
			still()
			return
		end
		resting = false
		local left = (1 - k) ^ 0.7
		obj.Position = rest
			+ UDim2.fromOffset(
				math.sin(k * math.pi * 10) * amp * left,
				-math.abs(math.sin(k * math.pi * 3)) * amp * left
			)
		if icon then
			icon.Rotation = turn + math.sin(k * math.pi * 10 + 0.6) * 18 * left
		end
	end)
	UIFx.onMotion(function()
		if not moving() then
			still()
		end
	end)
end

-- Breathe: a badge's slow pulse
function UIFx.breathe(obj: GuiObject, amount: number?)
	local sc = scaleOf(obj)
	local amp = amount or 0.08
	addLoop(obj, function(_dt: number, t: number)
		sc.Scale = 1 + math.sin(t * 3.2) * amp
	end)
end

-- Pulse: a quick swell every couple of seconds, then rest (an offer's picture: Steal a Ride's gloves)
function UIFx.pulse(obj: GuiObject, everyS: number?, amount: number?)
	local sc = scaleOf(obj)
	local every, amp = everyS or 2, amount or 0.22
	local resting = true
	addLoop(obj, function(_dt: number, t: number)
		local k = t % every
		if k < 0.18 then
			resting = false
			local q = 1 - k / 0.18
			sc.Scale = 1 + amp * (1 - q * q)
		elseif k < 0.58 then
			-- back down, with one overshoot
			local q = (k - 0.18) / 0.4 - 1
			sc.Scale = 1 + amp * (1 - (1 + 2.7 * q ^ 3 + 1.7 * q ^ 2))
		elseif not resting then
			resting = true
			sc.Scale = 1
		end
	end)
	UIFx.onMotion(function()
		if not moving() then
			sc.Scale = 1
		end
	end)
end

-- Glint: a band of light and a thin one after it run across a whole surface every few seconds, and its glow swells with
-- them (Steal a Ride's x2 button). Under the words, inside the rounded corners.
local GLINT_S = 0.75
function UIFx.glint(s: UIKit.Surface, everyS: number?)
	local every = everyS or 2.8
	local f = Instance.new("Frame")
	f.Name = "Glint"
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Size = UDim2.fromScale(1, 1)
	f.ZIndex = 4
	f.Visible = false
	local corner = s.face:FindFirstChildOfClass("UICorner")
	if corner then
		corner:Clone().Parent = f
	end
	local g = Instance.new("UIGradient")
	g.Rotation = 24
	g.Offset = Vector2.new(-1.3, 0)
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.36, 1),
		NumberSequenceKeypoint.new(0.44, 0.75),
		NumberSequenceKeypoint.new(0.49, 0.45),
		NumberSequenceKeypoint.new(0.52, 0.45),
		NumberSequenceKeypoint.new(0.57, 0.75),
		NumberSequenceKeypoint.new(0.63, 1),
		NumberSequenceKeypoint.new(0.67, 1),
		NumberSequenceKeypoint.new(0.69, 0.65),
		NumberSequenceKeypoint.new(0.71, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = f
	f.Parent = s.face
	local glow = s.glow
	local rest = if glow then glow.ImageTransparency else 0
	local function still()
		f.Visible = false
		if glow then
			glow.ImageTransparency = rest
		end
	end
	addLoop(s.face, function(_dt: number, t: number)
		local k = (t % every) / GLINT_S
		if k >= 1 then
			if f.Visible then
				still()
			end
			return
		end
		f.Visible = true
		g.Offset = Vector2.new(-1.3 + 2.6 * (if k < 0.5 then 2 * k * k else 1 - 2 * (1 - k) ^ 2), 0)
		if glow then
			glow.ImageTransparency = rest * (1 - 0.75 * math.sin(k * math.pi))
		end
	end)
	s.holder:GetPropertyChangedSignal("Visible"):Connect(still) -- (taken away in the middle of a sweep: it comes back plain)
	UIFx.onMotion(function()
		if not moving() then
			still()
		end
	end)
end

-- Fall: faint copies of an icon drift down, clipped to `card`. Engine tweens: no script runs while they fall.
function UIFx.fall(
	card: GuiObject,
	iconName: string,
	count: number?,
	strength: number?,
	sizeScale: number?
)
	local n = count or 12
	local layer = Instance.new("Frame")
	layer.Name = "Fall"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ClipsDescendants = true
	layer.ZIndex = 2
	layer.Parent = card
	local px = sizeScale or 0.34
	for i = 1, n do
		local img = UIKit.icon(
			layer,
			iconName,
			UDim2.fromScale(px, px),
			{ anchor = Vector2.new(0.5, 0.5), transparency = 1 - (strength or 0.25), z = 2 }
		)
		img.SizeConstraint = Enum.SizeConstraint.RelativeYY
		local x = (i - 0.5) / n + (math.random() - 0.5) * 0.06
		local seconds = 7 + math.random() * 6
		img.Rotation = math.random(-25, 25)
		local top, bottom = UDim2.fromScale(x, -0.25), UDim2.fromScale(x, 1.25)
		-- each starts part of the way down, so they are spread out from the first frame; after that first fall it
		-- loops from the top for good
		local y0 = -0.25 + math.random() * 1.5
		img.Position = UDim2.fromScale(x, y0)
		local first = TweenService:Create(
			img,
			TweenInfo.new(seconds * (1.25 - y0) / 1.5, Enum.EasingStyle.Linear),
			{ Position = bottom }
		)
		table.insert(drifts, first)
		first.Completed:Once(function(state: Enum.PlaybackState)
			if state ~= Enum.PlaybackState.Completed then
				return
			end
			local at = table.find(drifts, first)
			if at then
				table.remove(drifts, at)
			end
			img.Position = top
			drift(img, seconds, { Position = bottom })
		end)
		if moving() then
			first:Play()
		end
	end
	return layer
end

-- Spring: the big icon on a feature card follows the pointer a little and tilts toward it
function UIFx.spring(icon: GuiObject, within: GuiObject)
	local rest = icon.Position
	local restRot = icon.Rotation
	local tx, ty, tr = 0, 0, 0
	local x, y, r = 0, 0, 0
	local function aim(pos: Vector2)
		local c = within.AbsolutePosition + within.AbsoluteSize / 2
		local d = (pos - c) / math.max(1, within.AbsoluteSize.X)
		tx, ty = math.clamp(d.X, -0.5, 0.5) * 10, math.clamp(d.Y, -0.5, 0.5) * 8
		tr = math.clamp(d.X, -0.5, 0.5) * 20
	end
	within.InputChanged:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			aim(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	within.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then
			aim(Vector2.new(input.Position.X, input.Position.Y))
			task.delay(0.6, function()
				tx, ty, tr = 0, 0, 0
			end)
		end
	end)
	within.MouseLeave:Connect(function()
		tx, ty, tr = 0, 0, 0
	end)
	addLoop(icon, function(dt: number)
		-- at rest: nothing to do
		if math.abs(tx - x) < 0.02 and math.abs(ty - y) < 0.02 and math.abs(tr - r) < 0.02 then
			return
		end
		local k = math.min(1, dt * 9)
		x += (tx - x) * k
		y += (ty - y) * k
		r += (tr - r) * k
		icon.Position = rest + UDim2.fromOffset(x, y)
		icon.Rotation = restRot + r
	end)
end

-- pop in with one overshoot (a badge, a chip, a toast)
function UIFx.popIn(obj: GuiObject, delayS: number?)
	local sc = scaleOf(obj)
	if not moving() then
		sc.Scale = 1
		obj.Visible = true
		return
	end
	sc.Scale = 0
	obj.Visible = true
	task.delay(delayS or 0, function()
		if obj.Parent then
			tween(sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
end

-- a counter that bumps when something lands in it
function UIFx.bump(obj: GuiObject)
	if not moving() then
		return
	end
	local sc = scaleOf(obj)
	sc.Scale = 1.18
	tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Numbers count up (or down) to their new value over a short moment
function UIFx.countTo(
	label: TextLabel,
	from: number,
	to: number,
	fmt: (number) -> string,
	seconds: number?
)
	if not moving() or from == to then
		UIKit.setText(label, fmt(to))
		return
	end
	local t0 = os.clock()
	local span = seconds or 0.5
	local id = (label:GetAttribute("CountId") :: number? or 0) + 1
	label:SetAttribute("CountId", id)
	task.spawn(function()
		while label.Parent and label:GetAttribute("CountId") == id do
			local k = math.min(1, (os.clock() - t0) / span)
			local e = 1 - (1 - k) ^ 3
			UIKit.setText(label, fmt(from + (to - from) * e))
			if k >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
	end)
end

-- Rewards fly from where they were earned into a counter, which bumps when they land
function UIFx.flyTo(iconName: string, from: Vector2, to: GuiObject, count: number?)
	if #pool == 0 or not poolGui or not moving() then
		UIFx.bump(to)
		return
	end
	local id, off, size = UIImages.get(iconName)
	local inset = (poolGui :: ScreenGui).AbsolutePosition
	local dest = to.AbsolutePosition + to.AbsoluteSize / 2 - inset
	for i = 1, count or 6 do
		local img = take()
		img.Image, img.ImageRectOffset, img.ImageRectSize = id, off, size
		img.ImageTransparency = 0
		img.Rotation = 0
		img.Size = UDim2.fromOffset(34, 34)
		img.Position = UDim2.fromOffset(
			from.X - inset.X + math.random(-30, 30),
			from.Y - inset.Y + math.random(-30, 30)
		)
		img.Visible = true
		task.delay((i - 1) * 0.05, function()
			release(
				tween(
					img,
					0.45,
					{ Position = UDim2.fromOffset(dest.X, dest.Y), Size = UDim2.fromOffset(18, 18) },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				),
				img,
				function()
					UIFx.bump(to)
				end
			)
		end)
	end
end

return UIFx
