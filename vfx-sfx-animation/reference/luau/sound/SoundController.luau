--!strict
-- SoundController: every sound on this client (bible Section 17), from Shared.SoundIds (config/sounds.json,
-- rights in audio/RIGHTS.md).
--   * four sound groups (Music, Combat, UI, Ambience), each with a volume the Settings menu sets
--   * 3D sounds at a point or on a part: combat fades out by 150 studs, ultimates carry to 400
--   * a random variant per play, +-5% pitch on impacts; at most 4 copies of one sound and 32 in all
--   * every attack its own recipe (Shared.AttackSounds, the 2026-11-06 sound pass): layers timed on the cast,
--     impacts by move where hits land, shot travel loops, landings and bounces, ride and storm beds; options
--     A, B and C per attack, switched live by the /eb sounds board; parries, blocks, guard breaks, reactions,
--     damage taken, death
--   * the Arts (2026-11-08 overhaul): each Art's group sits above the old mix (AttackSounds.levels: gain, and full
--     level further from the listener), its Pact form adds the creature under its moves, and its server effects
--     (transform, form_end, blink, phase, shield_pop, heal) and chain arcs play its own sounds (effect, arc); casters
--     hear every kind of hit they land, each hit once, a pulse on many targets capped (admitHit)
--   * each sound plays only the part of its file with the sound in it (no silence before the hit), levelled
--   * music by region (the Driftwood hub theme, Azure Isles explore tracks at sea and on Mangrove Hollow),
--     a combat layer in within 2 s of a fight and out 6 s after, boss music by a boss arena in a fight, an
--     ambience bed per island, and the ultimate duck (everything else down 60% for 0.3 s before it lands)

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local AnimIds = require(Shared.AnimIds)
local StandIns = require(Shared.StandIns)
local AttackSounds = require(Shared.AttackSounds)
local CombatRules = require(Shared.CombatRules)
local EconomyConfig = require(Shared.EconomyConfig)
local SoundIds = require(Shared.SoundIds)
local WorldAssets = require(Shared.WorldAssets)
local Net = require(script.Parent.Parent.Net)

local SoundController = {}

local player = Players.LocalPlayer

local MAX_SAME = 4
local MAX_ALL = 32
local COMBAT_RANGE = 150
local ULTIMATE_RANGE = 400
local COMBAT_IN, COMBAT_OUT = 2, 6
local DUCK = 0.4 -- what everything else drops to before an ultimate lands
local DUCK_LEAD = 0.3

-- ------------------------------------------------------------------ groups

local GROUPS = { "Music", "Combat", "UI", "Ambience" }
local groups: { [string]: SoundGroup } = {}
local groupVolume: { [string]: number } = { Music = 0.8, Combat = 1, UI = 1, Ambience = 0.8 }
local duckFactor = 1

local function applyGroup(name: string)
	local g = groups[name]
	if g then
		local duck = if name == "UI" then 1 else duckFactor
		g.Volume = (groupVolume[name] or 1) * duck
	end
end

-- The Settings menu sets these (0..1).
function SoundController.setVolume(group: string, volume: number)
	groupVolume[group] = math.clamp(volume, 0, 1)
	applyGroup(group)
end

function SoundController.volume(group: string): number
	return groupVolume[group] or 1
end

-- ------------------------------------------------------------------ playing

local live: { [string]: number } = {}
local liveAll = 0
local holder: Part? = nil

local function host(): Part
	local h = holder
	if h and h.Parent then
		return h
	end
	local p = Instance.new("Part")
	p.Name = "EB_Sounds"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.CFrame = CFrame.identity
	p.Parent = workspace
	holder = p
	return p
end

export type PlayOpts = {
	at: Vector3?, -- a world point (3D)
	on: any, -- a part or attachment to follow (3D); any, so a BasePart or an Attachment passes as is
	group: string?,
	volume: number?, -- multiplies the variant's volume
	pitch: number?, -- base pitch
	jitter: boolean?, -- +-5% (impacts)
	range: number?, -- 3D falloff distance
	looped: boolean?,
	variant: number?, -- a variant picked beforehand (SoundController.pick), so its timing was known
	offset: number?, -- seconds into the sound to start from (a layer that was already due)
	span: number?, -- cut it off, with a short fade, after this many seconds of the sound
	fade: number?, -- how long that fade lasts (an aftermath bed's long fade; otherwise at most 0.08 s)
	near: number?, -- 3D: full level out to this many studs (RollOffMinDistance, 8 unless an Art's level says more)
}

-- A random variant of a key (its index), so a caller can read its timing before playing it.
function SoundController.pick(key: string): number
	local variants = SoundIds.sounds[key]
	return if variants and #variants > 0 then math.random(1, #variants) else 1
end

function SoundController.variant(key: string, index: number?): SoundIds.Variant?
	local variants = SoundIds.sounds[key]
	if not variants then
		return nil
	end
	return variants[index or 1] or variants[1]
end

-- How long a variant plays (only the part of the file between start and stop).
local function lengthOf(v: SoundIds.Variant): number
	if v.start and v.stop then
		return v.stop - v.start
	end
	return v.duration
end

-- Plays a sound key. Returns the Sound (for loops, to stop later) or nil when capped or unknown.
function SoundController.play(key: string, o: PlayOpts?): Sound?
	local variants = SoundIds.sounds[key]
	if not variants or #variants == 0 then
		return nil
	end
	local opts: PlayOpts = o or {}
	-- music and beds have their own few channels and never count toward (or wait on) the 32-sound cap
	local counted = opts.group ~= "Music" and opts.group ~= "Ambience"
	if (live[key] or 0) >= MAX_SAME or (counted and liveAll >= MAX_ALL) then
		return nil
	end
	local v = variants[opts.variant or math.random(1, #variants)] or variants[1]
	local s = Instance.new("Sound")
	s.SoundId = v.id
	s.Volume = v.volume * (opts.volume or 1)
	s.PlaybackSpeed = (opts.pitch or 1) * (if opts.jitter then 0.95 + math.random() * 0.1 else 1)
	s.Looped = opts.looped == true -- only callers that stop it loop it (a loop-flagged file plays once)
	s.SoundGroup = groups[opts.group or "Combat"]
	-- only the part of the file with the sound in it: no silence before the hit, no long tail
	local region = v.start ~= nil and v.stop ~= nil and not s.Looped
	if region then
		s.PlaybackRegionsEnabled = true
		s.PlaybackRegion = NumberRange.new(v.start :: number, v.stop :: number)
	end
	local attach: Attachment? = nil
	if opts.on then
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = opts.near or 8
		s.RollOffMaxDistance = opts.range or COMBAT_RANGE
		s.Parent = opts.on
	elseif opts.at then
		local a = Instance.new("Attachment")
		a.WorldPosition = opts.at
		a.Parent = host()
		attach = a
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = opts.near or 8
		s.RollOffMaxDistance = opts.range or COMBAT_RANGE
		s.Parent = a
	else
		s.Parent = SoundService
	end
	live[key] = (live[key] or 0) + 1
	if counted then
		liveAll += 1
	end
	local done = false
	local function finish()
		if done then
			return
		end
		done = true
		live[key] = math.max(0, (live[key] or 1) - 1)
		if counted then
			liveAll = math.max(0, liveAll - 1)
		end
		s:Destroy()
		if attach then
			attach:Destroy()
		end
	end
	s.Ended:Connect(finish)
	s.Destroying:Connect(finish)
	-- a layer that was already due starts part-way in: how far it was due, plus however long it took to load
	local want = math.max(0, opts.offset or 0)
	local t0 = os.clock()
	local offset = 0
	local armed = false
	local function seek(): boolean
		if want <= 0 or s.Looped then
			return true
		end
		local into = want + (os.clock() - t0) * s.PlaybackSpeed
		if into >= lengthOf(v) * 0.6 then
			finish() -- mostly over by now
			return false
		end
		s.TimePosition = (v.start or 0) + into
		offset = into
		return true
	end
	-- fade out at the end of its part (or its span) so a cut never clicks, then free the slot
	local function arm()
		armed = true
		if s.Looped then
			return
		end
		local playFor = math.max(0.05, lengthOf(v) - offset)
		local span = opts.span
		if span then
			playFor = math.min(playFor, math.max(0.05, span - offset))
		end
		local secs = playFor / s.PlaybackSpeed
		local fade = if opts.fade
			then math.min(opts.fade, secs * 0.5)
			else math.min(0.08, secs * 0.3)
		task.delay(math.max(0, secs - fade), function()
			if not done then
				TweenService:Create(s, TweenInfo.new(fade), { Volume = 0 }):Play()
			end
		end)
		task.delay(secs + 0.05, finish)
	end
	if s.IsLoaded then
		if seek() then
			s:Play()
			arm()
		end
	else
		s:Play() -- starts once it loads
		local c: RBXScriptConnection
		c = s.Loaded:Connect(function()
			c:Disconnect()
			if not done and seek() then
				arm()
			end
		end)
		if not s.Looped then
			-- one that never loads frees its slot too
			task.delay(math.max(lengthOf(v), 1) / s.PlaybackSpeed + 3, function()
				if not armed then
					finish()
				end
			end)
		end
	end
	return s
end

-- Stops a looped sound (fading it out over `fade` seconds).
function SoundController.stop(s: Sound?, fade: number?)
	if not s or s.Parent == nil then
		return
	end
	local t = fade or 0.25
	TweenService:Create(s, TweenInfo.new(t), { Volume = 0 }):Play()
	task.delay(t, function()
		s:Destroy()
	end)
end

-- A UI sound (no 3D, the UI group).
function SoundController.ui(key: string)
	SoundController.play(key, { group = "UI" })
end

local function rootOf(model: Instance?): BasePart?
	if not model or not model:IsA("Model") then
		return nil
	end
	local p = model:FindFirstChild("HumanoidRootPart")
	return if p and p:IsA("BasePart") then p else nil
end

-- ------------------------------------------------------------------ the ultimate duck

local duckToken = 0

-- Everything but UI drops to 40% for `seconds`, then the full mix comes back (the ultimate's hit plays
-- into it).
function SoundController.duck(seconds: number)
	duckToken += 1
	local token = duckToken
	duckFactor = DUCK
	for _, name in GROUPS do
		applyGroup(name)
	end
	task.delay(seconds, function()
		if token == duckToken then
			duckFactor = 1
			for _, name in GROUPS do
				applyGroup(name)
			end
		end
	end)
end

-- ------------------------------------------------------------------ attack recipes (the sound pass)

-- Every attack has its own recipe (Shared.AttackSounds, from audio/pass/recipes.py): layers timed on its cast,
-- on each hit that lands, where its shot ends or bounces, and loops for shots, rides and storms. Most layers
-- come in options A, B and C; AttackSounds.picks is the one each attack plays, and the /eb sounds board
-- (SoundBoardController) switches them live in Studio so the owner can pick by ear.

type Layer = AttackSounds.Layer
-- on: as PlayOpts.on; volume: the Art's gain times any extra; near: the Art's full-level distance; pitch: a step on
-- every layer's own pitch (each link of a chain a little higher)
type Place = {
	on: any,
	at: Vector3?,
	range: number,
	volume: number?,
	owner: Instance?,
	near: number?,
	pitch: number?,
	item: string?, -- the blade that cast it: picks its element's take for "elem.<role>" layers (StandIns.layerSlot)
}

-- How far above the old mix a recipe's group sits (AttackSounds.levels, the Arts' LEVEL in audio/pass/arts): every
-- layer's volume times gain (the offline render checks nothing clips), and full level out to `near` studs from the
-- listener instead of 8 (the camera is 12 to 24 studs from the fight, where 8 costs 4 to 8 dB). 1 and nil for the
-- Phase 1 groups, which play exactly as before.
local function levelOf(group: string?): (number, number?)
	local lv = if group then AttackSounds.levels[group] else nil
	if lv then
		return lv.gain, lv.near
	end
	return 1, nil
end

-- seconds of hitstop each fighter has been frozen for in all: a layer still waiting when its caster freezes
-- waits that much longer, so sounds after a hit stay on the (paused) animation
local hold: { [Instance]: number } = {}

function SoundController.hitstop(model: Instance?, seconds: number)
	if model and seconds > 0 then
		hold[model] = (hold[model] or 0) + seconds
	end
end

-- task.delay that also waits out any hitstop the owner gets while it waits
local function after(owner: Instance?, seconds: number, fn: () -> ())
	local h0 = if owner then hold[owner] or 0 else 0
	local function fire()
		local extra = if owner then (hold[owner] or 0) - h0 else 0
		if extra > 0.001 then
			h0 += extra
			task.delay(extra, fire)
			return
		end
		fn()
	end
	task.delay(seconds, fire)
end

local override: { [string]: string } = {}
-- the last attack each fighter started, so a hit, shot or bounce from them plays that attack's own layers
-- (a plain table, pruned on each cast: weak keys could drop a fighter whose Lua handle was collected)
local lastCast: { [Instance]: { key: string, opt: string, t: number, item: string? } } = {}

function SoundController.option(key: string): string
	return override[key] or AttackSounds.picks[key] or "A"
end

local function slotKey(slot: string, opt: string): string?
	local s = AttackSounds.slots[slot]
	if not s then
		return nil
	end
	return s[opt] or s["_"] or s["A"]
end

-- An attack's recipe key: chain hits by item and position ("brawler.m1.2", "tide.m1.4"), skills by move id.
local function recipeKey(spec: {
	slot: string?,
	move: string?,
	item: string?,
	index: number?,
	id: string?,
}): string
	-- a move without its own recipe yet plays its stand-in's (shared/StandIns)
	if spec.slot and spec.item and spec.move then
		return StandIns.recipeKey(spec.slot, spec.item, spec.move, spec.index or 1, spec.id or "?")
	end
	if spec.move == "m1" then
		return `{spec.item or "?"}.m1.{spec.index or 1}`
	end
	return spec.id or "?"
end

-- The move's hit pulses (PowerFX's pulseTimes: lines spread over their travel, the rest over their window), after
-- the delay of anything that falls (a meteor, a cloud crash; 0 for the rest).
local function pulseTimes(spec: CombatRules.Spec): { number }
	local times = {}
	local start = spec.hitAt + (spec.delay or 0)
	if spec.kind == "line" then
		for i = 1, spec.hits do
			table.insert(times, start + spec.activeFor * i / spec.hits)
		end
	else
		local spacing = if spec.hits > 1 then spec.activeFor / (spec.hits - 1) else 0
		for i = 1, math.max(spec.hits, 1) do
			table.insert(times, start + (i - 1) * spacing)
		end
	end
	return times
end

-- A move's clip markers (Shared.AnimIds: Hit, Hit1, Crack2, DashStart, Stomp, Land, Shot1...), by its spec.
local function markersOf(spec: CombatRules.Spec): { [string]: number }
	local name = StandIns.clip(spec.slot, spec.item, spec.move, spec.index)
	local clip = if name then AnimIds.clips[name] else nil
	return if clip then clip.markers else {}
end

-- When a layer plays: seconds, a clip marker with an optional offset ("Stomp+0.25"), "pulses", or "Delay" (the
-- moment a falling thing lands: the hit frame plus the move's delay, "Delay-0.2").
local function timesOf(at: number | string, spec: CombatRules.Spec?): { number }
	if type(at) == "number" then
		return { at }
	end
	if not spec then
		return { 0 }
	end
	if at == "pulses" then
		return pulseTimes(spec)
	end
	local name, sign, amount = string.match(at :: string, "^(%a+%d*)([%+%-]?)([%d%.]*)$")
	local base = if name then markersOf(spec)[name] else nil
	if base == nil and name == "Delay" then
		base = spec.hitAt + (spec.delay or 0)
	end
	if base == nil then
		base = spec.hitAt -- "Hit" on a clip without markers, or a marker this clip lacks
	end
	local d = tonumber(amount) or 0
	return { (base :: number) + (if sign == "-" then -d else d) }
end

-- One layer at time t (seconds from the cast start), arriving `late` seconds into it.
local function layer(l: Layer, opt: string, t: number, late: number, place: Place)
	-- (a blade's element layer plays its blade's element, or nothing for a blade without one)
	local slot = StandIns.layerSlot(l.slot, place.item)
	local key = if slot then slotKey(slot, opt) else nil
	if not key then
		return
	end
	local index = SoundController.pick(key)
	local v = SoundController.variant(key, index)
	if not v then
		return
	end
	local pitch = l.pitch * (place.pitch or 1)
	local length = lengthOf(v)
	if l.span then
		length = math.min(length, l.span)
	end
	local lead = 0
	if l.align == "peak" then
		-- (never past half of what plays: a take whose peak comes after its cut still sounds on time)
		lead = math.min(v.peak or 0, length * 0.5) / pitch
	elseif l.align == "end" then
		lead = length / pitch
	end
	local due = t - lead - late
	if due < 0 and -due >= length / pitch * 0.6 then
		return -- mostly over before this viewer heard of it
	end
	local function go()
		local on = place.on :: Instance?
		if on and not on.Parent then
			return
		end
		SoundController.play(key :: string, {
			on = place.on,
			at = place.at,
			range = place.range,
			volume = l.vol * (place.volume or 1),
			pitch = pitch,
			jitter = true,
			variant = index,
			offset = if due < 0 then -due * pitch else nil,
			span = l.span,
			fade = l.fade,
			near = place.near,
		})
	end
	if due <= 0 then
		go()
	else
		after(place.owner, due, go)
	end
end

local function layers(
	list: { Layer }?,
	opt: string,
	spec: CombatRules.Spec?,
	late: number,
	place: Place
)
	if not list then
		return
	end
	for _, l in list do
		for _, t in timesOf(l.at, spec) do
			layer(l, opt, t, late, place)
		end
	end
end

-- A recipe's bed (rides, flights, storms, the wave): a loop on the caster for its seconds (0: the move's own
-- duration, a flight's or a ride's spec.seconds).
local function playBed(
	recipe: AttackSounds.Recipe,
	opt: string,
	spec: CombatRules.Spec?,
	late: number,
	place: Place
)
	local loop = recipe.loop
	if not loop then
		return
	end
	local key = slotKey(loop.slot, opt)
	if not key then
		return
	end
	local start = timesOf(loop.at, spec)[1] or 0
	local due = start - late
	local seconds = if loop.seconds > 0 then loop.seconds elseif spec then spec.seconds else 0
	local span = seconds + math.min(0, due)
	if span <= 0 then
		return
	end
	task.delay(math.max(0, due), function()
		local on = place.on :: Instance?
		if on and not on.Parent then
			return
		end
		local s = SoundController.play(key :: string, {
			on = place.on,
			at = place.at,
			range = place.range,
			looped = true,
			volume = place.volume,
			near = place.near,
		})
		task.delay(span, SoundController.stop, s, 0.4)
	end)
end

-- The older generic layers, for anything without a recipe yet (a new item before its sound pass).
local ELEMENT_SWING: { [string]: string } =
	{ water = "water_splash", earth = "rock_crunch", fire = "fire_whoosh", air = "gust" }

local function legacyCast(r: BasePart, spec: CombatRules.Spec, late: number, range: number)
	local function at(t: number, key: string, volume: number?)
		local due = t - late
		if due < -0.05 then
			return
		end
		task.delay(math.max(0, due), function()
			if r.Parent then
				SoundController.play(key, { on = r, range = range, volume = volume, jitter = true })
			end
		end)
	end
	if spec.move == "m1" then
		local n = CombatRules.strikeCount(spec)
		for k = 1, n do
			at(
				CombatRules.strikeAt(spec, k) - 0.06,
				if spec.finisher and k == n then "swing_heavy" else "swing_light"
			)
		end
		local swing = if spec.element then ELEMENT_SWING[spec.element] else nil
		if spec.slot == "ranged" then
			at(spec.hitAt, "slingshot_fire")
		elseif swing then
			at(spec.hitAt, swing, 0.45)
		end
	elseif spec.slot == "ranged" then
		at(spec.hitAt, "slingshot_fire")
	elseif spec.slot == "blade" and spec.kind ~= "self" then
		at(spec.hitAt - 0.04, "blade_slash")
	elseif spec.kind ~= "self" then
		at(spec.hitAt - 0.06, "swing_heavy")
	end
end

-- A move's sound layers on `model` (own predicted cast, or another fighter's from CastStarted).
function SoundController.cast(model: Model, spec: CombatRules.Spec, late: number)
	local r = rootOf(model)
	if not r then
		return
	end
	-- V again leaves a Pact form: the creature folding up before the release is the transform recipe's own `form`
	-- layers (the move cast in form), and the server's form_end effect sounds the release (SoundController.effect,
	-- the Art's "<item>.form_end"); the recipe's cast (riser and boom) is only for going in
	local form = model:GetAttribute("EB_Form")
	local inForm = type(form) == "string" and form ~= ""
	local leaving = spec.transform == true and inForm
	local ultimate = spec.tier == "ultimate"
	local range = if ultimate then ULTIMATE_RANGE else COMBAT_RANGE
	local key = recipeKey(spec)
	local recipe = AttackSounds.recipes[key]
	if leaving then
		if recipe and recipe.form then
			local gain, near = levelOf(recipe.group)
			layers(recipe.form, SoundController.option(key), spec, late, {
				on = r,
				range = range,
				owner = model,
				volume = if gain ~= 1 then gain else nil,
				near = near,
			})
		end
		return
	end
	if not recipe then
		lastCast[model] = nil -- a later hit from this move must not play the previous move's impact
		legacyCast(r, spec, late, range)
		return
	end
	local opt = SoundController.option(key)
	local now = os.clock()
	for m, lc in lastCast do
		if now - lc.t > 10 or not m.Parent then
			lastCast[m] = nil
		end
	end
	for m in hold do
		if not m.Parent then
			hold[m] = nil
		end
	end
	local item = if spec.slot == "blade" or spec.slot == "ranged" then spec.item else nil
	lastCast[model] = { key = key, opt = opt, t = now, item = item }
	local gain, near = levelOf(recipe.group)
	local place: Place = {
		on = r,
		range = range,
		owner = model,
		volume = if gain ~= 1 then gain else nil,
		near = near,
		item = item,
	}
	layers(recipe.cast, opt, spec, late, place)
	if inForm then
		layers(recipe.form, opt, spec, late, place) -- a Pact form's creature under the move (its roar, its wings)
	end
	playBed(recipe, opt, spec, late, place)
	if ultimate and r.Parent then
		local due = spec.hitAt - DUCK_LEAD - late
		local dist = (
			r.Position
			- (workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or r.Position)
		).Magnitude
		if due >= 0 and dist <= ULTIMATE_RANGE then
			task.delay(due, SoundController.duck, DUCK_LEAD)
		end
	end
end

-- The recipe (and option) for something `attacker` did: their last attack, if it was recent.
local function recentOf(attacker: Instance?, within: number): (string?, string?, string?)
	local lc = if attacker then lastCast[attacker] else nil
	if lc and os.clock() - lc.t <= within then
		return lc.key, lc.opt, lc.item
	end
	return nil, nil, nil
end

local function legacyHit(
	r: BasePart,
	spec: { slot: string?, element: string?, tier: string?, finisher: boolean? }?,
	volume: number,
	extra: boolean
)
	local tier = if spec then spec.tier else "light"
	local key = "punch_hit"
	if spec then
		if spec.slot == "blade" then
			key = "blade_hit"
		elseif spec.slot == "ranged" then
			key = "pellet_hit"
		elseif spec.finisher then
			key = "kick_hit"
		end
		local swing = if spec.element then ELEMENT_SWING[spec.element] else nil
		if swing and not extra then
			SoundController.play(swing, { on = r, jitter = true, volume = 0.6 * volume })
		end
	end
	SoundController.play(
		if tier == "light" or tier == nil then key else "heavy_hit",
		{ on = r, jitter = true, volume = if volume ~= 1 then volume else nil }
	)
end

-- Hits already heard (2026-11-08, the Arts overhaul: casters hear every kind of hit they land).
--   * A hit this client claimed plays at once (CombatFX.localHit, no attacker) and the server confirms it a moment
--     later (CombatFX passes every hit the local player dealt, with the attacker): that confirmation is skipped.
--   * The same target hit by the same attack again within HIT_SAME is the same hit (a melee's pulses 0.05 s
--     apart, or two events for one pulse).
--   * One pulse landing on many targets plays the first at full level and PULSE_EXTRA more, quieter and only
--     their main impact layer (no body hit or boom); the rest are silent. A 6-pulse area on 5 targets plays 6 full
--     hits and 12 quiet ones, not 30.
local HIT_SAME = 0.12
local PULSE = 0.08 -- hits of one attack this close together are one pulse
local PULSE_EXTRA = { 0.45, 0.3 } -- the level of the second and third target of a pulse
local CLAIM_WINDOW = 1.5 -- a confirmation this long after a claimed hit is that hit
local heard: { [Instance]: { [string]: number } } = {} -- target -> attack -> when it last sounded
local claims: { [Instance]: { [string]: { number } } } = {} -- target -> attack -> claimed hits not yet confirmed
local pulses: { [Instance]: { [string]: { t: number, n: number } } } = {} -- attacker -> attack -> its pulse
local prunedAt = 0

local function pruneHits(now: number)
	if now - prunedAt < 5 then
		return
	end
	prunedAt = now
	for target, byKey in heard do
		for k, t in byKey do
			if now - t > 2 then
				byKey[k] = nil
			end
		end
		if next(byKey) == nil or not target.Parent then
			heard[target] = nil
		end
	end
	for target, byKey in claims do
		for k, list in byKey do
			while #list > 0 and now - list[1] > CLAIM_WINDOW do
				table.remove(list, 1)
			end
			if #list == 0 then
				byKey[k] = nil
			end
		end
		if next(byKey) == nil or not target.Parent then
			claims[target] = nil
		end
	end
	for who, byKey in pulses do
		for k, p in byKey do
			if now - p.t > 1 then
				byKey[k] = nil
			end
		end
		if next(byKey) == nil or not who.Parent then
			pulses[who] = nil
		end
	end
end

-- Whether a hit should sound, and how loud (1, or quieter for the extra targets of a pulse); false: already heard.
local function admitHit(
	target: Instance,
	id: string,
	attacker: Instance?,
	claimed: boolean
): (boolean, number)
	local now = os.clock()
	pruneHits(now)
	local mine = player.Character
	if claimed then
		local byKey = claims[target] or {}
		claims[target] = byKey
		local list = byKey[id] or {}
		byKey[id] = list
		table.insert(list, now)
	elseif attacker ~= nil and attacker == mine then
		local list = claims[target] and claims[target][id]
		if list then
			while #list > 0 and now - list[1] > CLAIM_WINDOW do
				table.remove(list, 1)
			end
			if #list > 0 then
				table.remove(list, 1) -- the server confirming a hit this client claimed and already heard
				return false, 0
			end
		end
	end
	local seen = heard[target] or {}
	heard[target] = seen
	local last = seen[id]
	if last and now - last < HIT_SAME then
		return false, 0
	end
	seen[id] = now
	local who = attacker or mine
	if not who then
		return true, 1
	end
	local byKey = pulses[who] or {}
	pulses[who] = byKey
	local p = byKey[id]
	if p and now - p.t < PULSE then
		p.n += 1
		local v = PULSE_EXTRA[p.n - 1]
		if not v then
			return false, 0
		end
		return true, v
	end
	byKey[id] = { t = now, n = 1 }
	return true, 1
end

-- The impact layers of a hit that landed on `target` (the attacker and the victim hear it). A hit this client
-- claimed passes its spec and no attacker (CombatFX.localHit); the server's damage passes the attacker: for the
-- victim (their last attack picks the recipe) and for the attacker's own client, every kind of hit (pass the full
-- spec when known). Each hit sounds once, and a pulse on many targets is capped (admitHit).
function SoundController.hit(
	target: Instance?,
	spec: {
		slot: string?,
		element: string?,
		tier: string?,
		finisher: boolean?,
		move: string?,
		item: string?,
		index: number?,
		id: string?,
	}?,
	attacker: Instance?
)
	local r = rootOf(target)
	if not r then
		return
	end
	local key: string?, opt: string? = nil, nil
	local item: string? = nil -- the blade it was cast with (its element's layers)
	if spec and spec.move then
		key = recipeKey(spec)
		item = if spec.slot == "blade" or spec.slot == "ranged" then spec.item else nil
	else
		key, opt, item = recentOf(attacker, 4)
	end
	local id = key or (if spec and spec.tier then spec.tier else "hit")
	local ok, volume = admitHit(
		target :: Instance,
		id,
		attacker,
		attacker == nil and spec ~= nil and spec.move ~= nil
	)
	if not ok then
		return
	end
	local extra = volume < 1
	local recipe = if key then AttackSounds.recipes[key] else nil
	if recipe and recipe.hit then
		local o = opt or SoundController.option(key :: string)
		local gain, near = levelOf(recipe.group)
		for i, l in recipe.hit do
			if extra and i > 1 then
				break -- an extra target of a pulse: its main impact only
			end
			local v = gain * volume
			layer(l, o, if type(l.at) == "number" then l.at else 0, 0, {
				on = r,
				range = COMBAT_RANGE,
				volume = if v ~= 1 then v else nil,
				near = near,
				item = item,
			})
		end
		return
	end
	legacyHit(r, spec, volume, extra)
end

-- Shots: the recipe of the move that fired (a chain shot is the owner's last chain hit, else the Slingshot's).
local function shotRecipe(move: string, owner: Instance?): (AttackSounds.Recipe?, string, string?)
	-- item = the weapon that fired it (its own take for a recipe's "elem.<role>" layers: StandIns.layerSlot)
	local key: string?, opt: string?, item: string? = recentOf(owner, 10)
	if move == "m1" then
		local r = if key then AttackSounds.recipes[key] else nil
		if not (key and string.find(key, ".m1.", 1, true) and r and (r.shot or r.travel)) then
			key, opt = "slingshot.m1.1", nil
		end
	elseif key ~= move then
		key, opt = move, nil
	end
	local k = key :: string
	return AttackSounds.recipes[k], opt or SoundController.option(k), item
end

local SHOT_IMPACT: { [string]: { string } } = {
	fireball = { "fire_boom" },
	tide_bolt = { "water_splash" },
	frost_spear = { "ice_shatter" },
	boulder_toss = { "rock_crunch", "sub_thump" },
	gust_shot = { "gust" },
}

-- Where a shot of this recipe sounds (its Art's level).
local function shotPlace(recipe: AttackSounds.Recipe, at: Vector3, item: string?): Place
	local gain, near = levelOf(recipe.group)
	return {
		at = at,
		range = COMBAT_RANGE,
		volume = if gain ~= 1 then gain else nil,
		near = near,
		item = item,
	}
end

function SoundController.shotEnded(move: string, at: Vector3, owner: Instance?)
	local recipe, opt, item = shotRecipe(move, owner)
	if recipe and recipe.shot then
		layers(recipe.shot, opt, nil, 0, shotPlace(recipe, at, item))
		return
	end
	local keys: { string } = SHOT_IMPACT[move] or { "pellet_hit" }
	for _, key in keys do
		SoundController.play(key, { at = at, jitter = true })
	end
end

-- A shot bouncing (the Bouncing Shot's ricochet).
function SoundController.shotBounce(move: string, at: Vector3, owner: Instance?)
	local recipe, opt, item = shotRecipe(move, owner)
	if recipe and recipe.bounce then
		layers(recipe.bounce, opt, nil, 0, shotPlace(recipe, at, item))
	end
end

-- A shot's travel loop (moves with its flight part).
function SoundController.shotTravel(move: string, part: BasePart, owner: Instance?): Sound?
	local recipe, opt, item = shotRecipe(move, owner)
	-- (a weapon's own flight loop: "elem.fly" plays the firing weapon's take, or nothing)
	local slot = if recipe and recipe.travel then StandIns.layerSlot(recipe.travel, item) else nil
	local key = if slot then slotKey(slot, opt) else nil
	if not key then
		return nil
	end
	local gain, near = levelOf((recipe :: AttackSounds.Recipe).group)
	return SoundController.play(
		key :: string,
		{ on = part, looped = true, volume = if gain ~= 1 then gain else nil, near = near }
	)
end

local EFFECT_KEYS: { [string]: string } = {
	guard_break = "guard_break",
	deflect = "gust",
	dissolve = "dissolve",
	steam = "steam_hiss",
	shatter = "shatter_glass",
	frostbite = "ice_shatter",
	magma_pool = "magma_bubble",
	firestorm = "firestorm_roar",
	electrocute = "fire_crackle",
	sandstorm = "wind_swirl",
	mudlock = "rock_crunch",
}

-- The Art a fighter carries (its power id), for its own effect sounds.
local function powerOf(model: Instance?): string?
	local p = if model then model:GetAttribute("EB_Power") else nil
	return if type(p) == "string" and p ~= "" then p else nil
end

-- Plays an Art's effect recipe (AttackSounds.effects["<item>.<id>"], its picked option) on `on`, else at `at`.
-- Returns false when that Art has none.
local function artEffect(
	key: string,
	at: Vector3,
	on: BasePart?,
	range: number,
	volume: number?,
	pitch: number?
): boolean
	local e = AttackSounds.effects[key]
	if not e then
		return false
	end
	local gain, near = levelOf(e.group)
	local v = gain * (volume or 1)
	layers(e.layers, SoundController.option(key), nil, 0, {
		on = on,
		at = if on then nil else at,
		range = range,
		volume = if v ~= 1 then v else nil,
		near = near,
		pitch = pitch,
	})
	return true
end

-- A Pact form's own bed (the Art's "<item>.form_loop" effect: its first layer's slot, looped at that layer's level):
-- on the formed fighter from the server's transform effect until the form ends (its form_end effect, EB_Form
-- cleared, or the fighter gone). One per fighter.
type FormBed = { sound: Sound?, conns: { RBXScriptConnection } }
local formBeds: { [Instance]: FormBed } = {}

local function stopFormBed(model: Instance)
	local bed = formBeds[model]
	if not bed then
		return
	end
	formBeds[model] = nil
	for _, c in bed.conns do
		c:Disconnect()
	end
	SoundController.stop(bed.sound, 0.8)
end

local function startFormBed(model: Instance, power: string)
	local key = `{power}.form_loop`
	local e = AttackSounds.effects[key]
	local root = rootOf(model)
	local l = if e then e.layers[1] else nil
	if not (e and l and root) then
		return
	end
	stopFormBed(model)
	local sound = slotKey(l.slot, SoundController.option(key))
	if not sound then
		return
	end
	local gain, near = levelOf(e.group)
	local bed: FormBed = {
		sound = SoundController.play(sound, {
			on = root,
			looped = true,
			volume = gain * l.vol,
			pitch = l.pitch,
			near = near,
		}),
		conns = {},
	}
	formBeds[model] = bed
	table.insert(
		bed.conns,
		model:GetAttributeChangedSignal("EB_Form"):Connect(function()
			local f = model:GetAttribute("EB_Form")
			if not (type(f) == "string" and f ~= "") then
				stopFormBed(model)
			end
		end)
	)
	table.insert(
		bed.conns,
		model.AncestryChanged:Connect(function()
			if not model:IsDescendantOf(workspace) then
				stopFormBed(model)
			end
		end)
	)
end

-- A server effect at `at`. The Arts' own effects (transform, form_end, blink, phase, shield_pop, heal) play the Art's
-- "<item>.<id>" recipe: item is the power id (when not given, the target's EB_Power), target the fighter it
-- happened to (the sound follows them; a blink stays where they left). Everything else plays its fixed sound. A
-- transform also starts the form's bed (startFormBed) and a form_end stops it.
function SoundController.effect(id: string, at: Vector3, target: Instance?, item: string?)
	local power = item or powerOf(target)
	if power and target then
		if id == "transform" then
			startFormBed(target, power)
		elseif id == "form_end" then
			stopFormBed(target)
		end
	end
	if power then
		local root = if id == "blink" then nil else rootOf(target)
		local range = if id == "transform" or id == "form_end" then ULTIMATE_RANGE else COMBAT_RANGE
		if artEffect(`{power}.{id}`, at, root, range) then
			return
		end
	end
	if id == "counter" or id == "deflect" then
		-- a blade skill that caught it (the Flowing Parry's catch, the Spinning Wall's deflect) sounds its own
		-- recipe's `parry` layers, at its blade's tier and in its element
		local key, opt, blade = recentOf(target, 3)
		local recipe = if key then AttackSounds.recipes[key] else nil
		if key and recipe and recipe.parry then
			local gain, near = levelOf(recipe.group)
			layers(recipe.parry, opt or SoundController.option(key), nil, 0, {
				at = at,
				range = COMBAT_RANGE,
				volume = if gain ~= 1 then gain else nil,
				near = near,
				item = blade,
			})
			return
		end
		if id == "counter" and key and recipe then
			-- (the styles and ranged overhaul) a counter from a move with its own recipe and no parry layers (River
			-- Fist's Push Hands) is heard through that recipe's hit, never the Flowing Parry's steel ring
			return
		end
	end
	if id == "parry" or id == "counter" then
		-- a perfect parry (or a counter from anything else) rings with the Flowing Parry's ring (its picked option)
		local recipe = AttackSounds.recipes.flowing_parry
		if recipe and recipe.parry then
			local gain, near = levelOf(recipe.group)
			layers(recipe.parry, SoundController.option("flowing_parry"), nil, 0, {
				at = at,
				range = COMBAT_RANGE,
				volume = if gain ~= 1 then gain else nil,
				near = near,
			})
			return
		end
		SoundController.play("parry", { at = at })
		return
	end
	local key = EFFECT_KEYS[id]
	if key then
		SoundController.play(key, { at = at, jitter = true, span = 1.6 })
	end
end

-- The power each move id belongs to (built once from the config), for a chain whose caster has no EB_Power.
local powerOfMove: { [string]: string }? = nil
local function moveOwner(move: string): string?
	local map = powerOfMove
	if not map then
		local built: { [string]: string } = {}
		for name, p in (EconomyConfig :: any).powers do
			if type(p) == "table" and type(p.moves) == "table" then
				for _, m in p.moves do
					if type(m) == "table" and type(m.id) == "string" then
						built[m.id] = name
					end
				end
			end
		end
		powerOfMove = built
		map = built
	end
	return (map :: { [string]: string })[move]
end

-- A chain move's arcs (Chain Lightning; CombatFX's onArc calls this at the first link's server time): the Art's
-- "<item>.arc" layers on every target as its link lands, on the chain's own spacing (the server's
-- combat.chainJumpSeconds, the same the Art draws its links on): the link from the caster's hand lands on the first
-- target at once, each next target one jump later, a step higher and a little quieter (at most 5 targets). The hand
-- itself is the cast recipe's release.
local CHAIN_JUMP: number = (EconomyConfig :: any).combat.chainJumpSeconds or 0.08
function SoundController.arc(move: string, points: { Vector3 }, caster: Instance?)
	local power = powerOf(caster) or moveOwner(move)
	local key = if power then `{power}.arc` else nil
	if not (key and AttackSounds.effects[key]) then
		return
	end
	for i = 2, math.min(#points, 6) do
		local link = i - 2
		task.delay(
			link * CHAIN_JUMP,
			artEffect,
			key :: string,
			points[i],
			nil,
			COMBAT_RANGE,
			0.85 ^ link,
			1.06 ^ link
		)
	end
end

-- ------------------------------------------------------------------ the audition board's hooks

-- Every sound key an attack's (or an Art effect's) option uses (not its loops), to load before it is first heard.
local function keysOf(key: string, opt: string): { string }
	local recipe = AttackSounds.recipes[key]
	local out = {}
	local effect = AttackSounds.effects[key]
	if effect then
		for _, l in effect.layers do
			local k = slotKey(l.slot, opt)
			if k and not table.find(out, k) then
				table.insert(out, k)
			end
		end
		return out
	end
	if not recipe then
		return out
	end
	local lists: { { Layer }? } =
		{ recipe.cast, recipe.hit, recipe.shot, recipe.bounce, recipe.parry, recipe.form }
	for i = 1, 6 do
		local list = lists[i]
		if not list then
			continue
		end
		for _, l in list do
			local k = slotKey(l.slot, opt)
			if k and not table.find(out, k) then
				table.insert(out, k)
			end
			-- a blade's or a ranged weapon's element layer ("elem.<role>"): every element's take of it that exists
			local role = if string.sub(l.slot, 1, 5) == "elem." then string.sub(l.slot, 6) else ""
			if role ~= "" and not string.find(role, ".", 1, true) then
				for _, elements in { AttackSounds.elements, AttackSounds.rangedElements } do
					for _, element in elements do
						local eslot = `elem.{element}.{role}`
						local ek = if AttackSounds.slots[eslot] then slotKey(eslot, opt) else nil
						if ek and not table.find(out, ek) then
							table.insert(out, ek)
						end
					end
				end
			end
		end
	end
	return out
end

local preloaded: { [string]: boolean } = {}

-- Loads sounds before they are first heard: in the background, or (wait) before returning.
local function preload(keys: { string }, wait: boolean?)
	local sounds = {}
	for _, k in keys do
		if not preloaded[k] then
			preloaded[k] = true
			local variants = SoundIds.sounds[k]
			if not variants then
				continue
			end
			for _, v in variants do
				local s = Instance.new("Sound")
				s.SoundId = v.id
				table.insert(sounds, s)
			end
		end
	end
	if #sounds == 0 then
		return
	end
	local function run()
		pcall(function()
			ContentProvider:PreloadAsync(sounds)
		end)
		for _, s in sounds do
			s:Destroy()
		end
	end
	if wait then
		run()
	else
		task.spawn(run)
	end
end

-- The board switches an attack's option live (this client only, this session). wait: yields until that
-- option's sounds have loaded, so its first listen has the right timing.
function SoundController.setOption(key: string, opt: string, wait: boolean?)
	override[key] = opt
	preload(keysOf(key, opt), wait)
end

-- Loads every option of these attacks in the background (the board's open group).
function SoundController.preloadOptions(keys: { string })
	local all = {}
	for _, key in keys do
		for _, opt in { "A", "B", "C" } do
			for _, k in keysOf(key, opt) do
				table.insert(all, k)
			end
		end
	end
	preload(all)
end

-- The Arts' effect sounds of a board group, in a fixed order ("phoenix.form_end", "phoenix.heal", ...).
function SoundController.effectsOf(group: string): { string }
	local out = {}
	for key, e in AttackSounds.effects do
		if e.group == group then
			table.insert(out, key)
		end
	end
	table.sort(out)
	return out
end

-- Every attack's (and Art effect's) option now, "key=A" pairs in board order (what the owner sends back).
function SoundController.picks(): { string }
	local out = {}
	for _, key in AttackSounds.order do
		table.insert(out, `{key}={SoundController.option(key)}`)
	end
	for _, group in AttackSounds.groups do
		for _, key in SoundController.effectsOf(group) do
			table.insert(out, `{key}={SoundController.option(key)}`)
		end
	end
	return out
end

-- The spec an attack's recipe is timed on (any item that has the move).
local specCache: { [string]: CombatRules.Spec } = {}
local SLOT_OF: { [string]: string } =
	{ styles = "style", blades = "blade", ranged = "ranged", powers = "power" }

local function specFor(key: string): CombatRules.Spec?
	local cached = specCache[key]
	if cached then
		return cached
	end
	local item, index = string.match(key, "^(.-)%.m1%.(%d+)$")
	for section, slot in SLOT_OF do
		local list = (EconomyConfig :: any)[section]
		for name in list or {} do
			if string.sub(name, 1, 1) == "_" then
				continue
			end
			local found: CombatRules.Spec? = nil
			if item then
				if name == item then
					found = CombatRules.spec(slot :: any, name, "m1", tonumber(index))
				end
			else
				for _, move in { "z", "x", "c", "v", "f" } do
					local s = CombatRules.spec(slot :: any, name, move :: any)
					-- (a blade skill's recipe grows with rarity: the spec of a blade that plays this key,
					-- "piercing_thrust.t3" on Frostfang; a tier no blade plays yet has no spec, so its row on the
					-- board plays nothing)
					if
						s
						and (
							if slot == "blade"
								then StandIns.recipeKey(slot, name, move, 1, s.id) == key
								else s.id == key
						)
					then
						found = s
						break
					end
				end
			end
			if found then
				specCache[key] = found
				return found
			end
		end
	end
	return nil
end

SoundController.specFor = specFor

-- The board's demo (CombatFX.demo) plays the real cast, animation and effects; this is its hit: the attack's
-- impact layers (its picked option) at a point, as if it landed on someone there.
function SoundController.demoHit(key: string, at: Vector3)
	local recipe = AttackSounds.recipes[key]
	if recipe and recipe.hit then
		local gain, near = levelOf(recipe.group)
		local spec = specFor(key)
		layers(recipe.hit, SoundController.option(key), nil, 0, {
			at = at,
			range = ULTIMATE_RANGE,
			volume = if gain ~= 1 then gain else nil,
			near = near,
			item = if spec and (spec.slot == "blade" or spec.slot == "ranged")
				then spec.item
				else nil,
		})
	end
end

-- An Art's effect sound (its picked option) at a point, for the board ("phoenix.transform", "lightning.arc").
function SoundController.demoEffect(key: string, at: Vector3)
	artEffect(key, at, nil, ULTIMATE_RANGE)
end

-- A parry or counter ring for the board's demo of the Flowing Parry.
function SoundController.demoParry(key: string, at: Vector3)
	local recipe = AttackSounds.recipes[key]
	if recipe and recipe.parry then
		local gain, near = levelOf(recipe.group)
		local spec = specFor(key)
		layers(recipe.parry, SoundController.option(key), nil, 0, {
			at = at,
			range = ULTIMATE_RANGE,
			volume = if gain ~= 1 then gain else nil,
			near = near,
			item = if spec and (spec.slot == "blade" or spec.slot == "ranged")
				then spec.item
				else nil,
		})
	end
end

-- Loads the sounds every attack (and Art effect) plays now (not its loops), in the background.
local function preloadPicks()
	local keys = {}
	for _, key in AttackSounds.order do
		for _, k in keysOf(key, SoundController.option(key)) do
			table.insert(keys, k)
		end
	end
	for key in AttackSounds.effects do
		for _, k in keysOf(key, SoundController.option(key)) do
			table.insert(keys, k)
		end
	end
	preload(keys)
end

-- ------------------------------------------------------------------ music and ambience

-- Island regions from the world layout's bounds (x0, z0, x1, z1; the Phase 2b row and the Stormwall included, the
-- layout grows them) and each island's music and bed. The hub theme plays on Driftwood; islands without their own
-- tracks yet (the Phase 2a and 2b islands until their music pass) use the Azure Isles explore track and the ocean
-- bed, the harbor towns the harbor bed.
local ISLAND_SOUND: { [string]: { explore: string, bed: string } } = {
	driftwood_harbor = { explore = "driftwood_hub", bed = "harbor_bed" },
	mangrove_hollow = { explore = "azure_explore", bed = "swamp_bed" },
	fountain_port = { explore = "azure_explore", bed = "harbor_bed" },
	rockjaw_prison = { explore = "azure_explore", bed = "harbor_bed" },
}
type Region = { id: string, bounds: { number }, explore: string, bed: string }
local REGIONS: { Region } = {}
for id, island in (WorldAssets.layout :: any).islands do
	local sound = ISLAND_SOUND[id] or { explore = "azure_explore", bed = "ocean_bed" }
	table.insert(
		REGIONS,
		{ id = id, bounds = island.bounds, explore = sound.explore, bed = sound.bed }
	)
end
local SEA: Region =
	{ id = "sea", bounds = { 0, 0, 0, 0 }, explore = "azure_explore", bed = "ocean_bed" }

local lastFight = -math.huge

-- Called on any hit dealt or taken: the combat layer comes in.
function SoundController.fighting()
	lastFight = os.clock()
end

local function regionAt(p: Vector3): Region
	for _, r in REGIONS do
		local b = r.bounds
		if p.X >= b[1] and p.X <= b[3] and p.Z >= b[2] and p.Z <= b[4] then
			return r
		end
	end
	return SEA
end

local function nearBoss(p: Vector3): boolean
	local world = workspace:FindFirstChild("World")
	local markers = world and world:FindFirstChild("Markers")
	if not markers then
		return false
	end
	for _, m in markers:GetChildren() do
		if m:IsA("BasePart") and m:GetAttribute("Boss") then
			local radius = m:GetAttribute("Radius")
			if type(radius) == "number" and (m.Position - p).Magnitude <= radius + 10 then
				return true
			end
		end
	end
	-- bosses placed away from arena markers (the Bridge Trial, a moving Varrus, Ascended copies): a live boss nearby
	local enemies = workspace:FindFirstChild("EB_Enemies")
	if enemies then
		for _, e in enemies:GetChildren() do
			if e:GetAttribute("EB_Boss") and not e:GetAttribute("EB_Hidden") and e:IsA("Model") then
				local root = e.PrimaryPart or e:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") and (root.Position - p).Magnitude <= 90 then
					return true
				end
			end
		end
	end
	return false
end

type Channel = { key: string?, sound: Sound?, target: number }
local music: Channel = { key = nil, sound = nil, target = 1 }
local combatLayer: Channel = { key = nil, sound = nil, target = 0 }
local bed: Channel = { key = nil, sound = nil, target = 1 }

-- Crossfades a channel to `key` (2 s), or just to a new level.
local function setChannel(ch: Channel, key: string?, group: string, level: number)
	if ch.key ~= key then
		local old = ch.sound
		if old then
			SoundController.stop(old, 2)
		end
		ch.key = key
		ch.sound = nil
		if key then
			local s = SoundController.play(key, { group = group, looped = true })
			if not s then
				ch.key = nil -- refused: try again on the next step
			end
			if s then
				local full = s.Volume
				s:SetAttribute("EB_Full", full)
				s.Volume = 0
				TweenService:Create(s, TweenInfo.new(2), { Volume = full * level }):Play()
				ch.sound = s
			end
		end
		ch.target = level
	elseif ch.sound and ch.target ~= level then
		local s = ch.sound :: Sound
		local full = s:GetAttribute("EB_Full")
		local t = if level > ch.target then COMBAT_IN else COMBAT_OUT
		ch.target = level
		TweenService:Create(
			s,
			TweenInfo.new(t * 0.5),
			{ Volume = (if type(full) == "number" then full else 0.35) * level }
		):Play()
	end
end

-- (prompt 9) how many scores are playing (SoundController.score): the world's own music keeps quiet under them
local scores = 0

local function musicStep()
	local character = player.Character
	local r = rootOf(character)
	if not r then
		return
	end
	local region = regionAt(r.Position)
	local fighting = os.clock() - lastFight < COMBAT_OUT
	local boss = fighting and nearBoss(r.Position)
	if scores > 0 then
		-- a cutscene's own music is playing: the region's track and the combat layer wait, silent
		setChannel(music, music.key or region.explore, "Music", 0)
		setChannel(combatLayer, combatLayer.key, "Music", 0)
		setChannel(bed, region.bed, "Ambience", 1)
		return
	end
	setChannel(
		music,
		if boss then "azure_boss" else region.explore,
		"Music",
		if fighting and not boss then 0.45 else 1
	)
	setChannel(
		combatLayer,
		if boss then nil else "azure_combat",
		"Music",
		if fighting then 1 else 0
	)
	setChannel(bed, region.bed, "Ambience", 1)
end

-- (prompt 9) A piece of music played over a moment (a cutscene, the choice of an Art): it fades in, the world's
-- own music keeps quiet under it, and the returned function fades it out (over `fade` seconds) and lets the
-- world's music back. Safe to call the stop twice.
-- stop(fade, linger): with `linger` seconds the music plays on that long first, and if the same key is asked for
-- again meanwhile it simply carries on under the new moment (the cutscenes of a chain share one piece: it must
-- not start again at each).
local lingering: { key: string, sound: Sound, token: number }? = nil
local lingerToken = 0

function SoundController.score(
	key: string,
	volume: number?,
	fadeIn: number?
): (fade: number?, linger: number?) -> ()
	local s: Sound? = nil
	local carried = lingering
	if carried and carried.key == key and carried.sound.Parent and carried.sound.IsPlaying then
		-- the piece is still playing from the moment before: it carries on (still counted as a score)
		lingering = nil
		s = carried.sound
	else
		s = SoundController.play(key, { group = "Music", looped = true, volume = volume })
		if s then
			scores += 1
			local full = s.Volume
			s.Volume = 0
			TweenService:Create(s, TweenInfo.new(fadeIn or 0.6), { Volume = full }):Play()
		end
	end
	if not s then
		return function() end
	end
	local sound: Sound = s
	musicStep()
	local stopped = false
	local function fadeOut(fade: number?)
		scores = math.max(0, scores - 1)
		SoundController.stop(sound, fade or 1.2)
	end
	return function(fade: number?, linger: number?)
		if stopped then
			return
		end
		stopped = true
		if linger and linger > 0 then
			lingerToken += 1
			local mine = lingerToken
			local held = { key = key, sound = sound, token = mine }
			-- (one piece lingers at a time: an older one goes now)
			local old = lingering
			lingering = held
			if old then
				scores = math.max(0, scores - 1)
				SoundController.stop(old.sound, 0.6)
			end
			task.delay(linger, function()
				if lingering == held then
					lingering = nil
					fadeOut(fade)
				end
			end)
			return
		end
		fadeOut(fade)
	end
end

-- (prompt 9) An attack's recipe key (what demoHit and the board play), for anything that stages a real move.
SoundController.keyOf = function(spec: CombatRules.Spec): string
	return recipeKey(spec :: any)
end

-- ------------------------------------------------------------------ own character

local function watchOwn(character: Model)
	local h = character:WaitForChild("Humanoid", 10)
	if not (h and h:IsA("Humanoid")) then
		return
	end
	h.Died:Connect(function()
		SoundController.play("death", { group = "Combat" })
	end)
	local wasRagdoll = false
	character:GetAttributeChangedSignal("EB_State"):Connect(function()
		local state = character:GetAttribute("EB_State")
		if state == "ragdoll" and not wasRagdoll then
			SoundController.play("knockdown", { group = "Combat", jitter = true })
		end
		wasRagdoll = state == "ragdoll"
	end)
	local swimming = false
	h.StateChanged:Connect(function(_, new)
		local nowSwim = new == Enum.HumanoidStateType.Swimming
		if nowSwim and not swimming then
			SoundController.play("splash_enter", { group = "Combat", jitter = true })
		end
		swimming = nowSwim
	end)
end

function SoundController.init()
	for _, name in GROUPS do
		local g = SoundService:FindFirstChild("EB_" .. name)
		if not (g and g:IsA("SoundGroup")) then
			local ng = Instance.new("SoundGroup")
			ng.Name = "EB_" .. name
			ng.Parent = SoundService
			g = ng
		end
		groups[name] = g :: SoundGroup
		applyGroup(name)
	end
	Net.Damage.On(function(data)
		local mine = player.Character
		if not mine then
			return
		end
		if data.target == mine or data.attacker == mine then
			if data.kind ~= "burn" then
				SoundController.fighting()
			end
		end
		if
			data.target == mine
			and data.amount > 0
			and data.kind ~= "blocked"
			and data.kind ~= "burn"
		then
			SoundController.play("damage_taken", { group = "Combat", jitter = true })
		end
		if data.kind == "blocked" then
			local r = rootOf(data.target)
			if r then
				SoundController.play("block_hit", { on = r, jitter = true })
			end
		end
	end)
end

function SoundController.start()
	task.delay(3, preloadPicks)
	player.CharacterAdded:Connect(watchOwn)
	if player.Character then
		task.spawn(watchOwn, player.Character)
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.5 then
			acc = 0
			musicStep()
		end
	end)
end

return SoundController
