--!strict
-- Every sound effect that is not a button's (Unbox An Animal's, copied: BUILD_PROMPT.md 4.4). The list is shared/GameSounds
-- (generated: ElevenLabs, one take each, levelled to one loudness). A name with variants (bonk_1, bonk_2 ...) is played by
-- its stem and never the same take twice running. Volumes follow Settings > Sound.
--   Sfx.play(name, opts?)            in your ears
--   Sfx.at(name, where, opts?)       at a place or on a part
--   Sfx.loop(name, where?, opts?)    -> a handle: set(volume, pitch?), stop(fadeS?)
--   opts: v (volume), pitch, far, others (someone else did it), delay, sync (start so that its `hit` lands now + sync s)

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameSounds = require(Shared:WaitForChild("GameSounds")) :: any
local UISettings = require(script.Parent:WaitForChild("UISettings"))

local Sfx = {}

export type Opts = {
	v: number?,
	pitch: number?,
	far: number?,
	near: number?,
	others: boolean?,
	delay: number?,
	sync: number?,
	spread: number?,
}
export type Handle = { sound: Sound?, set: (number, number?) -> (), stop: (number?) -> () }

local groups: { [string]: SoundGroup } = {}
local variants: { [string]: { string } } = {}
local lastTake: { [string]: number } = {}
local MAX_EACH = 4
type Voice = { s: Sound, a: Attachment?, at: number, due: number, turn: number } -- due: when what it was last asked to play starts
local flat: { [string]: { Voice } } = {}
local placed: { [string]: { Voice } } = {}
local focused = true
local quiet = RunService:IsStudio() and Workspace:GetAttribute("Quiet") == true -- (a session's playtest is not heard: OceanSound too)

for name in GameSounds do
	local stem = string.match(name, "^(.-)_%d+$")
	if stem then
		variants[stem] = variants[stem] or {}
		table.insert(variants[stem], name)
	end
end
for _, list in variants do
	table.sort(list)
end

local function pick(name: string): string?
	local list = variants[name]
	if list and #list > 0 then
		local i = math.random(1, #list)
		if i == lastTake[name] and #list > 1 then
			i = i % #list + 1
		end
		lastTake[name] = i
		return list[i]
	end
	return if GameSounds[name] then name else nil
end
function Sfx.has(name: string): boolean
	return variants[name] ~= nil or GameSounds[name] ~= nil
end
function Sfx.len(name: string): number
	local d = GameSounds[name] or (variants[name] and GameSounds[variants[name][1]])
	return if d then d.len or 1 else 0
end

local function groupOf(def: any): SoundGroup
	return groups[def.group or "Effects"] or groups.Effects
end

local function voice(pool: { [string]: { Voice } }, name: string, def: any, at: boolean): Voice
	local list = pool[name]
	if not list then
		list = {}
		pool[name] = list
	end
	local l = list :: { Voice }
	local oldest: Voice? = nil
	local now = os.clock()
	for _, v in l do
		if not v.s.IsPlaying and now >= v.due then
			return v
		end
		if not oldest or v.at < oldest.at then
			oldest = v
		end
	end
	if #l >= MAX_EACH and oldest then
		return oldest
	end
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = def.id
	s.SoundGroup = groupOf(def)
	if def.from then
		-- a piece of a pack (art/sound/game/level.py): it plays from here to there of the file
		s.PlaybackRegion = NumberRange.new(def.from, def.to)
		s.PlaybackRegionsEnabled = true
	end
	local a: Attachment? = nil
	if at then
		local na = Instance.new("Attachment")
		na.Name = "Sfx"
		na.Parent = Workspace.Terrain
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.Parent = na
		a = na
	else
		s.Parent = SoundService
	end
	local v: Voice = { s = s, a = a, at = 0, due = 0, turn = 0 }
	table.insert(l, v)
	return v
end

local function run(v: Voice, def: any, o: Opts, mult: number)
	local s = v.s
	s.Volume = (def.v or 0.7) * (o.v or 1) * mult
	local spread = o.spread or 0.04
	local pitch = (o.pitch or 1)
		* (if spread > 0 then 1 - spread + math.random() * spread * 2 else 1)
	s.PlaybackSpeed = pitch
	v.at = os.clock()
	local wait = o.delay or 0
	local from = 0
	if o.sync then
		-- its moment (the hit) is to land `sync` seconds from now
		local lead = (def.hit or 0) / pitch
		wait = math.max(0, o.sync - lead)
		from = math.max(0, (lead - o.sync) * pitch)
	end
	local start = (def.from or 0) + from
	v.turn += 1
	local turn = v.turn
	local function go()
		if v.turn == turn then -- (it has not been given to something newer meanwhile)
			s.TimePosition = start
			s:Play()
		end
	end
	if wait > 0.01 then
		v.due = v.at + wait + 0.02
		task.delay(wait, go)
	else
		v.due = 0
		go()
	end
end

function Sfx.play(name: string, opts: Opts?)
	local n = pick(name)
	local def = n and GameSounds[n]
	if not n or not def then
		return
	end
	local o: Opts = opts or {}
	run(
		voice(flat, n, def, false),
		def,
		o,
		if o.others then (UISettings.get("volOthers") or 100) / 100 else 1
	)
end

function Sfx.at(name: string, where: Vector3 | Instance, opts: Opts?)
	local n = pick(name)
	local def = n and GameSounds[n]
	if not n or not def then
		return
	end
	local o: Opts = opts or {}
	local pos: Vector3? = nil
	if typeof(where) == "Vector3" then
		pos = where
	elseif typeof(where) == "Instance" then
		if where:IsA("BasePart") then
			pos = where.Position
		elseif where:IsA("Attachment") then
			pos = where.WorldPosition
		end
	end
	if not pos then
		return
	end
	local cam = Workspace.CurrentCamera
	local far = o.far or 160
	if cam and (cam.CFrame.Position - pos).Magnitude > far * 1.05 then
		return -- nobody would hear it
	end
	local v = voice(placed, n, def, true)
	if v.a then
		v.a.WorldPosition = pos
	end
	v.s.RollOffMinDistance = o.near or 14
	v.s.RollOffMaxDistance = far
	run(v, def, o, if o.others then (UISettings.get("volOthers") or 100) / 100 else 1)
end

local function silent(): Handle
	return {
		sound = nil,
		set = function(_v: number, _p: number?) end,
		stop = function(_f: number?) end,
	}
end

-- a looping sound that somebody holds on to
function Sfx.loop(name: string, where: Instance?, opts: Opts?): Handle
	local n = pick(name)
	local def = n and GameSounds[n]
	if not n or not def then
		return silent()
	end
	local o: Opts = opts or {}
	local s = Instance.new("Sound")
	s.Name = n
	s.SoundId = def.id
	s.Looped = true
	s.SoundGroup = groupOf(def)
	s.Volume = (def.v or 0.7) * (o.v or 1)
	s.PlaybackSpeed = o.pitch or 1
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = o.near or 14
	s.RollOffMaxDistance = o.far or 120
	s.Parent = where or SoundService
	s:Play()
	local gone = false
	return {
		sound = s,
		set = function(v: number, p: number?)
			if not gone then
				s.Volume = (def.v or 0.7) * v
				if p then
					s.PlaybackSpeed = p
				end
			end
		end,
		stop = function(fade: number?)
			if gone then
				return
			end
			gone = true
			if fade and fade > 0 then
				local tw = TweenService:Create(s, TweenInfo.new(fade), { Volume = 0 })
				tw.Completed:Once(function()
					s:Destroy()
				end)
				tw:Play()
			else
				s:Destroy()
			end
		end,
	}
end

function Sfx.group(name: string): SoundGroup
	return groups[name] or groups.Effects
end

-- ------------------------------------------------------------------------------------------------------- volumes

local function apply()
	local master = if quiet or (not focused and UISettings.get("muteUnfocused"))
		then 0
		else (UISettings.get("volMaster") or 100) / 100
	local function set(name: string, key: string)
		local g = groups[name]
		if g then
			g.Volume = master * ((UISettings.get(key) or 100) / 100)
		end
	end
	set("Effects", "volEffects")
	set("Music", "volMusic")
	set("Voice", "volAnnouncer")
	set("Animals", "volAnimals")
end

for _, name in { "Effects", "Music", "Voice", "Animals" } do
	local g = Instance.new("SoundGroup")
	g.Name = "FBE_" .. name
	g.Parent = SoundService
	groups[name] = g
end

function Sfx.start()
	apply()
	for _, key in
		{ "volMaster", "volEffects", "volMusic", "volAnnouncer", "volAnimals", "muteUnfocused" }
	do
		UISettings.onChange(key, apply)
	end
	UserInputService.WindowFocused:Connect(function()
		focused = true
		apply()
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		focused = false
		apply()
	end)
	-- what the first minute uses is fetched first, so nothing is late the first time
	task.delay(3, function()
		local first, rest = {}, {}
		local seen: { [string]: boolean } = {}
		for pass = 1, 2 do
			for _, def in GameSounds do
				if not seen[def.id] and (pass == 2 or def.first) and not (def.group == "Music") then
					seen[def.id] = true
					local s = Instance.new("Sound")
					s.SoundId = def.id
					table.insert(if pass == 1 then first else rest, s)
				end
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(first)
		end)
		task.wait(4)
		for i = 1, #rest, 8 do
			local part = {}
			for k = i, math.min(i + 7, #rest) do
				table.insert(part, rest[k])
			end
			pcall(function()
				ContentProvider:PreloadAsync(part)
			end)
			task.wait(0.4)
		end
	end)
end

return Sfx
