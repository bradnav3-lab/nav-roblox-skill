--!strict
-- HitFeel: making every hit on a boss felt (the user, 2026-12-03, their main concern: "make the fight as satisfying as
-- possible nice hitmarker sound and animation and sync up the boss turning red when getting hit over just really polish
-- and make the fights soooo satisfying the games success all comes down to that"; "there needs to be a hit marker sound
-- to know you hit it and a damage sound for when you hit the animal and the fight needs to be way more satisfying with
-- sounds and vibrations and feels").
--
-- On the frame this client claims a hit on its boss or a minion (CombatFX.onLocalHit), before the server answers:
--   * a hit-marker: a white X that snaps in where the hit landed and shrinks away (bigger and red on a heavy one)
--   * its tick, and the damage thud on the body (light, heavy)
--   * the boss flashes white for one frame, then red, fading in 0.18 s, and recoils away from the hit
--   * a vibration (gamepad and phone), scaled by the hit
-- When the server's damage arrives (CombatFX.onDamage): the number, big Montserrat, popping out and falling away. A
-- crewmate's hit (the boss's health dropping with no hit of ours just before) flashes it too. The knockout: a white
-- flash, a slow moment, K.O.!

local HapticService = game:GetService("HapticService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UIKit = require(ReplicatedStorage.Shared.UIKit) :: any
local Fighting = script.Parent.Parent:WaitForChild("Fighting")
local CombatFX = require(Fighting:WaitForChild("Controllers"):WaitForChild("CombatFX")) :: any
local FX = require(Fighting:WaitForChild("FX")) :: any
local Sfx = require(script.Parent.Parent:WaitForChild("Sfx")) :: any
local UISound = require(script.Parent.Parent:WaitForChild("UISound")) :: any
local UISettings = require(script.Parent.Parent:WaitForChild("UISettings")) :: any

local HitFeel = {}

local player = Players.LocalPlayer
local INK = Color3.fromRGB(13, 13, 18)
local RED = Color3.fromRGB(255, 52, 52)
local GOLD = Color3.fromRGB(255, 214, 10)
local HOT = Color3.fromRGB(255, 92, 58)

local lastLocalFlash: { [Model]: number } = {}

local function isFoe(model: Instance): boolean
	return model:IsA("Model")
		and (model:GetAttribute("EB_Boss") == true or model:GetAttribute("FBE_MinionOf") ~= nil)
end

local function heavy(tier: string?): boolean
	return tier == "heavy" or tier == "finisher" or tier == "ultimate"
end

local function setting(name: string, default: any): any
	local ok, v = pcall(function()
		return UISettings.get(name)
	end)
	if ok and v ~= nil then
		return v
	end
	return default
end

-- ------------------------------------------------------------------ vibration

local buzzUntil = 0
function HitFeel.buzz(strength: number, seconds: number)
	if setting("vibration", true) == false then
		return
	end
	buzzUntil = os.clock() + seconds
	for _, input in { Enum.UserInputType.Gamepad1, Enum.UserInputType.Touch } do
		pcall(function()
			if HapticService:IsVibrationSupported(input) then
				for _, motor in { Enum.VibrationMotor.Large, Enum.VibrationMotor.Small } do
					if HapticService:IsMotorSupported(input, motor) then
						HapticService:SetMotor(input, motor, math.clamp(strength, 0, 1))
					end
				end
			end
		end)
	end
	task.delay(seconds, function()
		if os.clock() + 0.005 < buzzUntil then
			return
		end
		for _, input in { Enum.UserInputType.Gamepad1, Enum.UserInputType.Touch } do
			pcall(function()
				for _, motor in { Enum.VibrationMotor.Large, Enum.VibrationMotor.Small } do
					HapticService:SetMotor(input, motor, 0)
				end
			end)
		end
	end)
end

-- ------------------------------------------------------------------ the hit-marker

local screen: ScreenGui? = nil
local function gui(): ScreenGui
	local g = screen
	if g then
		return g
	end
	local made = Instance.new("ScreenGui")
	made.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	made.Name = "FBE_HitFX"
	made.ResetOnSpawn = false
	made.IgnoreGuiInset = true
	made.DisplayOrder = 15
	made.Parent = player:WaitForChild("PlayerGui")
	screen = made
	return made
end

local markerPool: { Frame } = {}

local function newMarker(): Frame
	local holder = Instance.new("Frame")
	holder.Name = "HitMarker"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Size = UDim2.fromOffset(40, 40)
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	for i = 0, 3 do
		local arm = Instance.new("Frame")
		arm.Name = "Arm"
		arm.AnchorPoint = Vector2.new(0.5, 0.5)
		arm.BorderSizePixel = 0
		arm.BackgroundColor3 = Color3.new(1, 1, 1)
		arm.Size = UDim2.fromOffset(4, 13)
		local ang = math.rad(45 + i * 90)
		arm.Position = UDim2.new(0.5, math.sin(ang) * 11, 0.5, -math.cos(ang) * 11)
		arm.Rotation = 45 + i * 90
		local stroke = Instance.new("UIStroke")
		stroke.Color = INK
		stroke.Thickness = 1.6
		stroke.Parent = arm
		arm.Parent = holder
	end
	return holder
end

-- The hit-marker at a world point (on the screen where the hit landed).
function HitFeel.marker(at: Vector3, big: boolean, red: boolean)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local p, onScreen = cam:WorldToViewportPoint(at)
	if not onScreen then
		local v = cam.ViewportSize
		p = Vector3.new(v.X / 2, v.Y / 2, 0)
	end
	local m = table.remove(markerPool) or newMarker()
	m.Position = UDim2.fromOffset(p.X, p.Y)
	m.Rotation = math.random(-8, 8)
	local color = if red then RED else Color3.new(1, 1, 1)
	for _, arm in m:GetChildren() do
		if arm:IsA("Frame") then
			arm.BackgroundColor3 = color
			arm.BackgroundTransparency = 0
			arm.Size = UDim2.fromOffset(if big then 5 else 4, if big then 17 else 12)
		end
	end
	local scale = m:FindFirstChildOfClass("UIScale") :: UIScale
	scale.Scale = if big then 1.9 else 1.5
	m.Parent = gui()
	TweenService
		:Create(scale, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = if big then 1.15 else 0.95,
		})
		:Play()
	task.delay(0.11, function()
		TweenService
			:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Scale = if big then 1.6 else 1.25,
			})
			:Play()
		for _, arm in m:GetChildren() do
			if arm:IsA("Frame") then
				TweenService:Create(arm, TweenInfo.new(0.16), { BackgroundTransparency = 1 }):Play()
			end
		end
		task.delay(0.17, function()
			m.Parent = nil
			table.insert(markerPool, m)
		end)
	end)
end

-- ------------------------------------------------------------------ the flash and the recoil

local highlights: { [Model]: Highlight } = {}
local flashTokens: { [Model]: number } = {}

-- The boss flashes white for a frame, then red, and fades (every hit, in step with it).
function HitFeel.flash(model: Model, strength: number?)
	local s = math.clamp(strength or 1, 0.3, 1.4)
	local h = highlights[model]
	if not h or h.Parent == nil then
		local made = Instance.new("Highlight")
		made.Name = "FBE_HitFlash"
		made.DepthMode = Enum.HighlightDepthMode.Occluded
		made.OutlineTransparency = 1
		made.FillTransparency = 1
		made.Adornee = model
		made.Parent = model
		highlights[model] = made
		h = made
	end
	local hl = h :: Highlight
	local token = (flashTokens[model] or 0) + 1
	flashTokens[model] = token
	hl.FillColor = Color3.new(1, 1, 1)
	hl.FillTransparency = 0.12
	hl.OutlineColor = Color3.new(1, 1, 1)
	hl.OutlineTransparency = 0.4
	task.delay(0.035, function()
		if flashTokens[model] ~= token then
			return
		end
		hl.FillColor = RED
		hl.OutlineColor = Color3.fromRGB(255, 140, 140)
		hl.FillTransparency = 0.55 - 0.3 * s
		hl.OutlineTransparency = 0.6
		TweenService
			:Create(hl, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				FillTransparency = 1,
				OutlineTransparency = 1,
			})
			:Play()
	end)
end

type Recoil = {
	weld: Weld,
	base: CFrame,
	offset: Vector3,
	tilt: Vector3,
	vel: Vector3,
	tvel: Vector3,
}
local recoils: { [Model]: Recoil } = {}
-- A boss in one of these states (BossFight's FBE_State) lies knocked out, or is getting up and walking home: its body
-- is put back exactly where it belongs and no hit jolts it.
local LYING = { ko = true, shake = true, home = true, rest = true }
local RECOIL_STEP = 1 / 120 -- the spring is stepped in slices no longer than this

-- The body jolts away from the hit and springs back (a nudge of its weld on this screen only).
function HitFeel.recoil(model: Model, from: Vector3, strength: number)
	local root = model.PrimaryPart
	local weld = root and root:FindFirstChild("BodyWeld")
	if not (root and weld and weld:IsA("Weld")) then
		return
	end
	if LYING[model:GetAttribute("FBE_State")] then
		return -- knocked out, or getting up and going home: nothing jolts it
	end
	local r = recoils[model]
	if not r then
		r = {
			weld = weld,
			base = weld.C0,
			offset = Vector3.zero,
			tilt = Vector3.zero,
			vel = Vector3.zero,
			tvel = Vector3.zero,
		}
		recoils[model] = r
	end
	local rec = r :: Recoil
	local away = root.Position - from
	away = Vector3.new(away.X, 0, away.Z)
	away = if away.Magnitude > 0.1 then away.Unit else -root.CFrame.LookVector
	local localAway = root.CFrame:VectorToObjectSpace(away)
	local size = math.clamp(root.Size.Y / 16, 0.6, 2.2)
	rec.vel += localAway * (9 * strength * size)
	-- tip back away from the hit
	rec.tvel += Vector3.new(localAway.Z, 0, -localAway.X) * (0.9 * strength)
end

local function stepRecoils(dt: number)
	for model, r in recoils do
		if model.Parent == nil or r.weld.Parent == nil then
			recoils[model] = nil
			continue
		end
		if LYING[model:GetAttribute("FBE_State")] then
			r.weld.C0 = r.base
			recoils[model] = nil
			continue
		end
		-- a stiff spring: fast out, quick settle. Stepped in short slices: taken in one step, a slow frame (the
		-- hitch at the knockout, a weak phone) made this spring gain energy instead of losing it, and the body then
		-- flipped over and back for seconds (the user, 2026-12-04: "the chicken glitches gets back up and then back
		-- down again")
		local k, damp = 420, 26
		local left = math.min(dt, 0.1)
		while left > 1e-5 do
			local h = math.min(left, RECOIL_STEP)
			left -= h
			r.vel += (-r.offset * k - r.vel * damp) * h
			r.offset += r.vel * h
			r.tvel += (-r.tilt * k - r.tvel * damp) * h
			r.tilt += r.tvel * h
		end
		local o = r.offset
		if o.Magnitude > 2.5 then
			o = o.Unit * 2.5
			r.offset = o
		end
		local tilt = r.tilt
		if tilt.Magnitude > 1.2 then
			tilt = tilt.Unit * 1.2
			r.tilt = tilt
		end
		if
			o.Magnitude < 0.002
			and tilt.Magnitude < 0.002
			and r.vel.Magnitude < 0.02
			and r.tvel.Magnitude < 0.02
		then
			r.weld.C0 = r.base -- settled: exactly back, and nothing left to step
			recoils[model] = nil
			continue
		end
		r.weld.C0 = r.base * CFrame.new(o) * CFrame.Angles(tilt.X * 0.25, 0, tilt.Z * 0.25)
	end
end

-- ------------------------------------------------------------------ numbers

local numberPool: { BillboardGui } = {}

local function newNumber(): BillboardGui
	local g = Instance.new("BillboardGui")
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Size = UDim2.fromOffset(240, 76)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.MaxDistance = 300
	local label =
		UIKit.text(g, "0", 40, { size = UDim2.fromScale(1, 1), name = "Number", outline = 4.5 })
	local scale = Instance.new("UIScale")
	scale.Parent = UIKit.textBox(label)
	return g
end

-- A damage number popping out of the boss (big, Montserrat, outlined), then falling away.
function HitFeel.number(at: Vector3, amount: number, tier: string?, crit: boolean?)
	local g = table.remove(numberPool) or newNumber()
	local shadow = g:FindFirstChild("Number") :: TextLabel?
	local label = shadow and shadow:FindFirstChild("Label") :: TextLabel?
	if not (shadow and label) then
		return
	end
	local big = heavy(tier) or crit == true
	local color = if crit then HOT elseif big then GOLD else Color3.new(1, 1, 1)
	UIKit.setText(label, UIKit.short(amount) .. (if crit then "!" else ""))
	label.TextColor3 = color
	local px = if crit then 58 elseif big then 48 else 38
	shadow.TextSize = px
	label.TextSize = px
	shadow.TextTransparency = 0
	label.TextTransparency = 0
	for _, d in shadow:GetDescendants() do
		if d:IsA("UIStroke") then
			d.Transparency = 0
		end
	end
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.1
	local side = (math.random() - 0.5) * 6
	anchor.CFrame =
		CFrame.new(at + Vector3.new(side, 3 + math.random() * 2, (math.random() - 0.5) * 2))
	anchor.Parent = FX.folder()
	g.Adornee = anchor
	g.Parent = anchor
	local scale = shadow:FindFirstChildOfClass("UIScale")
	if scale then
		scale.Scale = if big then 2.1 else 1.7
		TweenService:Create(
			scale,
			TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
	end
	-- up a little, then fall away to one side
	TweenService
		:Create(anchor, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = anchor.CFrame + Vector3.new(side * 0.4, 2.5, 0),
		})
		:Play()
	task.delay(0.45, function()
		TweenService
			:Create(anchor, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				CFrame = anchor.CFrame + Vector3.new(side * 0.6, -4, 0),
			})
			:Play()
		for _, d in { shadow, label } do
			TweenService:Create(d, TweenInfo.new(0.42), { TextTransparency = 1 }):Play()
		end
		for _, d in shadow:GetDescendants() do
			if d:IsA("UIStroke") then
				TweenService:Create(d, TweenInfo.new(0.42), { Transparency = 1 }):Play()
			end
		end
		task.delay(0.46, function()
			g.Parent = nil
			anchor:Destroy()
			table.insert(numberPool, g)
		end)
	end)
end

-- ------------------------------------------------------------------ sounds

local function play(name: string, fallback: string?, volume: number?)
	if Sfx.has(name) then
		Sfx.play(name, { v = volume, spread = 0.06 })
	elseif fallback then
		pcall(UISound.play, fallback)
	end
end

-- ------------------------------------------------------------------ the hooks

-- This client's own hit, on the frame it is claimed.
local function onLocalHit(model: Instance, spec: any)
	if not isFoe(model) then
		return
	end
	local m = model :: Model
	local root = m.PrimaryPart
	if not root then
		return
	end
	local tier = spec and spec.tier or "light"
	local big = heavy(tier)
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local from = if myRoot and myRoot:IsA("BasePart")
		then myRoot.Position
		else root.Position + root.CFrame.LookVector * 10
	-- where on the body it landed: the side facing us, at chest height
	local toward = from - root.Position
	toward = Vector3.new(toward.X, 0, toward.Z)
	toward = if toward.Magnitude > 0.1 then toward.Unit else root.CFrame.LookVector
	local radius = math.min(root.Size.X, root.Size.Z) * 0.45
	local at = root.Position
		+ toward * radius
		+ Vector3.new(0, (math.random() - 0.3) * root.Size.Y * 0.3, 0)
	HitFeel.marker(at, big, big)
	play("fight_hitmarker", "hover", 0.9)
	play(if big then "fight_hit_heavy" else "fight_hit_light", nil, nil)
	HitFeel.flash(m, if big then 1.3 else 0.9)
	lastLocalFlash[m] = os.clock()
	HitFeel.recoil(m, from, if big then 1.4 else 0.7)
	HitFeel.buzz(if big then 0.75 else 0.35, if big then 0.09 else 0.05)
end

-- Every damage message: the number for hits on a boss or a minion (ours, from here).
local function onDamage(data: any): boolean
	local target = data.target
	if not (target and isFoe(target)) then
		return false
	end
	local root = (target :: Model).PrimaryPart
	if not root then
		return true
	end
	if (data.amount or 0) > 0 then
		local crit = data.tier == "finisher" or data.tier == "ultimate" or data.kind == "reaction"
		HitFeel.number(
			root.Position + Vector3.new(0, root.Size.Y * 0.25, 0),
			data.amount,
			data.tier,
			crit
		)
		if crit then
			play("fight_crit", nil, nil)
		end
	end
	return true
end

-- A crewmate's hit: the health dropped with none of ours just before.
function HitFeel.others(model: Model, damage: number)
	if os.clock() - (lastLocalFlash[model] or 0) < 0.15 then
		return
	end
	HitFeel.flash(model, 0.7)
	local root = model.PrimaryPart
	if root then
		HitFeel.recoil(model, root.Position + root.CFrame.LookVector * 10, 0.4)
		if damage > 0 then
			HitFeel.number(
				root.Position + Vector3.new(0, root.Size.Y * 0.25, 0),
				damage,
				"light",
				false
			)
		end
	end
end

-- The knockout: a white flash, a slow beat, K.O.!
function HitFeel.knockout(model: Model)
	pcall(function()
		FX.flash(Color3.new(1, 1, 1), 0.55, 0.35)
	end)
	pcall(function()
		FX.setTimeScale(0.3)
		task.delay(0.55, function()
			FX.setTimeScale(1)
		end)
	end)
	pcall(function()
		CombatFX.fovKick(10)
		CombatFX.shake(0.9)
	end)
	HitFeel.flash(model, 1.4)
	HitFeel.buzz(1, 0.35)
	play("fight_ko", "success", 1)
end

function HitFeel.start()
	CombatFX.onLocalHit = onLocalHit
	CombatFX.onDamage = onDamage
	RunService.RenderStepped:Connect(stepRecoils)
end

return HitFeel
