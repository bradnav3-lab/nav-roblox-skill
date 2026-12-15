--!strict
-- Haptics (Roll Up Animals' module): a buzz with what you feel in the game, on a phone, a tablet or a controller
-- (Roblox's HapticEffect: most iPhones, Pixels and Galaxies, PlayStation and Xbox pads). It follows the game's own
-- sounds: Sfx.play and the button sounds call Haptics.sound(name), and a sound that is felt has a buzz in OF_SOUND
-- below (a small pickup a light tick, a hit a bump, a big reward a boom). Add a line there for each new sound. Only what happens to you is
-- felt: another player's sounds never buzz. A buzz of a kind never comes again within its own gap, so a fast run of
-- sticks is a purr, not a rattle. Settings > Controls > Vibration turns it off. A keyboard and mouse feel nothing.
--   Haptics.sound(name, strength?)   Haptics.buzz(kind, strength?)   Haptics.start()

local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UISettings = require(script.Parent:WaitForChild("UISettings"))

local Haptics = {}

type Buzz = {
	type: Enum.HapticEffectType,
	keys: { { number } }?, -- a Custom one's waveform: { milliseconds, 0 to 1 }
	gap: number, -- seconds before the same kind buzzes again
}

local LINEAR = Enum.KeyInterpolationMode.Linear
local CUSTOM = Enum.HapticEffectType.Custom

-- the kinds of buzz
local BUZZ: { [string]: Buzz } = {
	-- a button, a coin, a small thing: Roblox's crisp click
	tap = { type = Enum.HapticEffectType.UIClick, gap = 0.06 },
	-- an animal sticks to your ball: the lightest tick there is
	tick = { type = CUSTOM, keys = { { 0, 0.32 }, { 35, 0.12 }, { 60, 0 } }, gap = 0.07 },
	-- a die lands, a crack in the egg, a heartbeat in the void: short and firm
	thud = { type = CUSTOM, keys = { { 0, 0.85 }, { 50, 0.45 }, { 140, 0 } }, gap = 0.1 },
	-- a shove, a bump, a landing, FULL: Roblox's collision
	bump = { type = Enum.HapticEffectType.GameplayCollision, gap = 0.18 },
	-- the cannon, the egg bursting open, a stampede: Roblox's explosion
	boom = { type = Enum.HapticEffectType.GameplayExplosion, gap = 0.45 },
	-- something swells: the egg grows, the cannon strains, SIZE UP
	swell = {
		type = CUSTOM,
		keys = { { 0, 0.1 }, { 180, 0.45 }, { 300, 0.75 }, { 360, 0 } },
		gap = 0.3,
	},
	-- something to look at: a prize caught, a rare one walking in, a gift
	notify = { type = Enum.HapticEffectType.UINotification, gap = 0.6 },
}

-- the sounds that are felt, and how (Shared/GameSounds and the button sounds)
local OF_SOUND: { [string]: string } = {
	-- the starter's sample loop (Shared/GameSounds names; empty until tools fill GameSounds)
	collect = "tick",
	bonus = "thud",
	bought = "tap",
	reward = "notify",
	big_reward = "boom",
	hit = "bump",
	-- buttons (Client/UISound)
	press = "tap",
	buy = "tap",
	claim = "notify",
	success = "notify",
}

local folder: Folder? = nil
local made: { [string]: HapticEffect } = {}
local last: { [string]: number } = {}
local on = true

-- the device in hand can buzz: a touch screen or a controller (never a keyboard and mouse)
local function canFeel(): boolean
	local ok, preferred = pcall(function()
		return (UserInputService :: any).PreferredInput
	end)
	if ok and typeof(preferred) == "EnumItem" then
		return preferred ~= (Enum :: any).PreferredInput.KeyboardAndMouse
	end
	return UserInputService.TouchEnabled or UserInputService.GamepadEnabled
end

local function effect(kind: string, b: Buzz, strength: number): HapticEffect?
	local f = folder
	if not f then
		return nil
	end
	-- a Custom one at a strength of its own is its own effect (a strength is one of a few steps, so there are few)
	local step = if b.keys then math.clamp(math.floor(strength * 4 + 0.5), 1, 4) else 4
	local key = kind .. step
	local e = made[key]
	if e and e.Parent then
		return e
	end
	local ok, made_ = pcall(function()
		local h = Instance.new("HapticEffect")
		h.Name = key
		h.Type = b.type
		local keys = b.keys
		if keys then
			local list = {}
			for _, k in keys do
				table.insert(
					list,
					FloatCurveKey.new(k[1], math.clamp(k[2] * step / 4, 0, 1), LINEAR)
				)
			end
			h:SetWaveformKeys(list)
		end
		h.Parent = f
		return h
	end)
	if not ok then
		return nil
	end
	made[key] = made_
	return made_
end

-- a buzz of that kind now (strength 0 to 1: a Custom one is softer; Roblox's own kinds are as they are)
function Haptics.buzz(kind: string, strength: number?)
	if not on then
		return
	end
	local b = BUZZ[kind]
	if not b then
		return
	end
	local t = os.clock()
	if t - (last[kind] or -1) < b.gap then
		return
	end
	if not canFeel() then
		return
	end
	last[kind] = t
	local e = effect(kind, b, math.clamp(strength or 1, 0, 1))
	if e then
		pcall(e.Play, e)
	end
end

-- a sound of yours was played: its buzz, if it is felt
function Haptics.sound(name: string, strength: number?)
	local kind: string? = OF_SOUND[name]
	if not kind then
		-- (a sound's variants are name_1, name_2 ...: felt as the stem is)
		local stem = string.match(name, "^(.-)_%d+$")
		kind = if stem then OF_SOUND[stem] else nil
	end
	if kind then
		Haptics.buzz(kind, strength)
	end
end

function Haptics.start()
	if folder then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "GAME_Haptics"
	f.Parent = Workspace
	folder = f
	on = UISettings.get("vibration") ~= false
	UISettings.onChange("vibration", function(v: any)
		on = v ~= false
	end)
end

return Haptics
