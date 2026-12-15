--!strict
-- Move data and per-hit math for the four loadout slots (bible Sections 6, 7 and 16). Pure: the
-- server validates and applies hits with it, the client predicts timing with it, tests check it.
-- Every number comes from EconomyConfig (config/economy.json).

local C = require("./EconomyConfig")
local Formulas = require("./Formulas")

local CombatRules = {}

-- Plain strings (the checker narrows literal unions badly once they flow through tables and
-- remotes). Slot: style, power, blade, ranged. Move: m1, z, x, c, v, f. Kind: melee (box in front,
-- claimed by the client), cone, area, line (resolved by the server in pulses), projectile (server
-- owned), self (counter stance, shield, wall, transform), mobility (dash, ride, leap, flight,
-- blink), chain (jumps from target to target, resolved by the server). Tier: light, heavy,
-- finisher, ultimate (net.zap's Tier enum).
export type Slot = string
export type Move = string
export type Kind = string
export type Tier = string

export type Projectile = {
	speed: number,
	range: number,
	radius: number,
	shots: number,
	bounces: number,
	spacing: number, -- seconds between shots of a volley
}

-- One resolved move: everything the server needs to validate and apply it, and the client
-- needs to predict it. Times are seconds after the cast starts.
export type Spec = {
	slot: Slot,
	move: Move,
	item: string,
	id: string, -- move id (text key move.<id>); "m1" for chain hits
	kind: Kind,
	index: number, -- M1 chain position (1 for skills)
	finisher: boolean,
	coef: number, -- slot coefficient per hit
	hits: number,
	stat: string, -- the stat that scales it: fist, blade, ranged or shaping
	rarityMult: number,
	chiPct: number, -- share of the base pool
	cooldown: number,
	hitAt: number,
	strikes: { number }?, -- every strike's time when one swing hits more than once (strikes[1] == hitAt)
	activeFor: number,
	duration: number, -- when the fighter may act again
	range: number,
	width: number,
	height: number,
	stun: number, -- hitstun on the target
	hard: boolean, -- hard crowd control (anti-stunlock diminishing returns)
	knockback: number, -- studs
	launch: boolean,
	dashStuds: number,
	counterWindow: number,
	maxTargets: number,
	tier: Tier,
	holdAim: boolean, -- aims while held, fires on release
	projectile: Projectile?,
	-- Powers (Arts)
	element: string?, -- the Art's element: birth affinity, element cycle and reactions
	power: string?, -- the Art id (reactions like Frostbite need a specific power)
	status: string?, -- the status every hit applies (Soaked, Burn, Freeze)
	angle: number, -- cone width in degrees
	radius: number, -- area radius
	around: string, -- area center: "self" or "aim"
	speed: number, -- line travel speed (0 = the default line time)
	pierce: boolean, -- projectiles fly on through targets
	pull: number, -- studs a hit drags the target toward the caster
	seconds: number, -- how long a wall, shield, ride or glide lasts
	speedMult: number, -- ride speed
	-- Phase 2a mechanics
	delay: number, -- seconds an aimed area takes to land after the hit frame (falling meteors, a cloud crash)
	jumps: number, -- chain: how many more targets the hit jumps to
	jumpRange: number, -- chain: studs from one target to the next
	flight: boolean, -- mobility: fly for `seconds` at speedMult
	blink: boolean, -- mobility: teleport dashStuds along the aim (no travel)
	transform: boolean, -- the Pact's V: become the Pact form
	raw: any, -- the move's config entry, for one-off fields (wall size, deflects, freezes water)
}

local SLOTS: { Slot } = { "style", "power", "blade", "ranged" }
local MOVES: { Move } = { "m1", "z", "x", "c", "v", "f" }
CombatRules.SLOTS = table.freeze(SLOTS)
CombatRules.MOVES = table.freeze(MOVES)

local timing = C.timing
local fps = timing.fps
local combat = C.combat

local function frames(name: string): (number, number, number)
	local f = timing.frames[name]
	assert(f, "unknown frame set " .. name)
	return f.startup / fps, f.active / fps, f.recovery / fps
end

local function knockbackStuds(kind: string?): number
	if kind == "skill" then
		return C.status.knockback.skillStuds
	elseif kind == "heavy" then
		return C.status.knockback.heavyStuds
	end
	return 0
end

type Item = {
	stat: string,
	rarityMult: number,
	m1: any,
	moves: any,
	element: string?,
	power: string?,
	rarity: string,
}

-- A Legendary blade's signature move rides on its class's Z and X as its C (Section 7). Cached per item.
local signed: { [string]: any } = {}
local function withSignature(item: string, moves: any, signature: any): any
	if not signature then
		return moves
	end
	local cached = signed[item]
	if not cached then
		cached = table.clone(moves)
		cached.c = signature
		signed[item] = cached
	end
	return cached
end

-- The data behind an equipped item, or nil if the id is unknown.
local function itemData(slot: Slot, item: string): Item?
	if item == "" then
		return nil
	end
	if slot == "power" then
		local p = C.powers[item]
		if not p or type(p) ~= "table" then
			return nil
		end
		return {
			stat = "shaping",
			rarityMult = Formulas.rarityMult(p.rarity),
			m1 = combat.powerM1, -- the element strike chain
			moves = p.moves,
			element = p.element,
			power = item,
			rarity = p.rarity,
		}
	elseif slot == "style" then
		local s = C.styles[item]
		if not s then
			return nil
		end
		return {
			stat = "fist",
			rarityMult = C.formulas.styleTierMult[s.tier],
			m1 = s.m1,
			moves = s.moves,
			element = nil,
			power = nil,
			rarity = "",
		}
	elseif slot == "blade" or slot == "ranged" then
		local w = if slot == "blade" then C.blades[item] else C.ranged[item]
		if not w then
			return nil
		end
		local class = C.weaponClasses[w.class]
		assert(class, "unknown weapon class " .. tostring(w.class))
		local stat: string = slot
		return {
			stat = stat,
			rarityMult = Formulas.rarityMult(w.rarity),
			m1 = class.m1,
			moves = withSignature(item, class.moves, (w :: any).signature),
			element = nil,
			power = nil,
			rarity = w.rarity,
		}
	end
	return nil
end

-- The rarity of a blade or ranged weapon ("" for styles), for unlock rules.
local function rarityOf(slot: Slot, item: string): string
	local w = if slot == "blade"
		then C.blades[item]
		elseif slot == "ranged" then C.ranged[item]
		else nil
	return if w then w.rarity else ""
end

function CombatRules.known(slot: Slot, item: string): boolean
	return itemData(slot, item) ~= nil
end

-- How many times one cast strikes (a swing that cuts twice, like the straight sword's spin finisher).
function CombatRules.strikeCount(spec: Spec): number
	return if spec.strikes then #spec.strikes else 1
end

-- When strike k lands, seconds after the cast starts.
function CombatRules.strikeAt(spec: Spec, k: number): number
	local strikes = spec.strikes
	return if strikes then strikes[k] or spec.hitAt else spec.hitAt
end

-- The last strike: a cast can't be cancelled or dashed out of before it.
function CombatRules.lastStrikeAt(spec: Spec): number
	local strikes = spec.strikes
	return if strikes then strikes[#strikes] else spec.hitAt
end

-- The spec strike k hits with. Only the last strike of a multi-strike finisher is the finisher; the
-- ones before it are regular M1 hits (light, no knockback, the M1 coefficient), so the target stays
-- in reach for the last one.
function CombatRules.strikeSpec(spec: Spec, k: number): Spec
	if not spec.strikes or k >= #spec.strikes or not spec.finisher then
		return spec
	end
	local early = table.clone(spec)
	early.finisher = false
	early.tier = "light"
	early.knockback = 0
	early.coef = C.formulas.slots.m1.coef
	early.hitAt = spec.strikes[k]
	return early
end

-- Number of hits in the item's M1 chain (ranged weapons fire single shots).
function CombatRules.chainLength(slot: Slot, item: string): number
	local data = itemData(slot, item)
	if not data then
		return 0
	end
	return if data.m1.kind == "projectile" then 1 else data.m1.hits
end

local function m1Spec(slot: Slot, item: string, data: Item, index: number): Spec
	local m1 = data.m1
	local slots = C.formulas.slots.m1
	local projectile = m1.kind == "projectile"
	local hits = if projectile then 1 else m1.hits
	index = math.clamp(index, 1, hits)
	local finisher = not projectile and index == hits
	local startup, active, recovery = frames(if finisher then "m1Finisher" else "m1")
	local duration
	local strikes: { number }? = nil
	-- An item whose chain was timed to its own clips (Brawler, the straight sword) gives each hit's frames.
	local own = m1.frames and m1.frames[index]
	if own then
		local at: { number } = own.strikes or { own.startup }
		startup, active, duration = at[1] / fps, own.active / fps, own.duration / fps
		if #at > 1 then
			strikes = {}
			for i, f in at do
				(strikes :: { number })[i] = f / fps
			end
		end
	elseif projectile then
		duration = m1.spacing
	elseif finisher then
		duration = startup + active + recovery
	else
		duration = timing.m1Spacing[index]
	end
	return {
		slot = slot,
		move = "m1",
		item = item,
		id = "m1",
		kind = if projectile then "projectile" else "melee",
		index = index,
		finisher = finisher,
		coef = if finisher then slots.finisherCoef else slots.coef,
		hits = 1,
		stat = data.stat,
		rarityMult = data.rarityMult,
		chiPct = slots.chiPct,
		cooldown = 0,
		hitAt = startup,
		strikes = strikes,
		activeFor = active,
		duration = duration,
		range = m1.range or 0,
		width = m1.width or 0,
		height = combat.hitboxHeight,
		stun = timing.m1Hitstun,
		hard = false,
		knockback = if finisher then C.status.knockback.heavyStuds else 0,
		launch = false,
		dashStuds = 0,
		counterWindow = 0,
		maxTargets = combat.maxTargets.m1,
		tier = if finisher then "finisher" else "light",
		holdAim = false,
		element = data.element,
		power = data.power,
		status = nil,
		angle = 0,
		radius = 0,
		around = "self",
		speed = 0,
		pierce = false,
		pull = 0,
		seconds = 0,
		speedMult = 1,
		delay = 0,
		jumps = 0,
		jumpRange = 0,
		flight = false,
		blink = false,
		transform = false,
		raw = m1,
		projectile = if projectile
			then {
				speed = m1.speed,
				range = m1.range,
				radius = m1.radius,
				shots = 1,
				bounces = 0,
				spacing = 0,
			}
			else nil,
	}
end

local function skillSpec(slot: Slot, item: string, data: Item, move: Move): Spec?
	local m = data.moves[move]
	if not m then
		return nil
	end
	local slotData = C.formulas.slots[move]
	local hits = m.hits or 1
	local frameSet = m.frames or (if move == "v" then "ultimate" else "skill")
	local startup, active, recovery = frames(frameSet)
	local kind: Kind = m.kind
	local duration = startup + active + recovery
	local seconds = m.duration or m.glideSeconds or 0
	if kind == "mobility" then
		if m.blink then
			active = 0 -- a teleport: there and done
			duration = startup + recovery
		elseif m.dashStuds then
			active = combat.mobilitySeconds -- a dash along the aim
			duration = startup + active + recovery
		else
			-- A ride (surf, skate) or a leap: the move ends quickly and its effect runs on.
			active = seconds
			duration = startup + recovery
		end
	elseif kind == "self" then
		active = m.counterWindow or active
		duration = startup + active + recovery
	elseif kind == "projectile" then
		local shots = m.shots or 1
		duration = math.max(duration, startup + (shots - 1) * combat.shotSpacing + recovery)
	elseif kind == "cone" or kind == "area" then
		-- Hits land in pulses, pulseSpacing apart.
		active = (hits - 1) * combat.pulseSpacing
		duration = startup + active + recovery
	elseif kind == "line" then
		-- A strip that travels from the caster along the aim; one pulse per hit as it goes. An
		-- instant line (Bolt) lands all at once.
		active = if m.instant
			then combat.instantLineSeconds
			elseif m.speed then (m.range or 0) / m.speed
			else combat.lineSeconds
		duration = startup + active + recovery
	elseif kind == "chain" then
		active = combat.chainJumpSeconds * (m.jumps or 0)
		duration = startup + recovery
	end
	local holdAim = m.holdAim
	if holdAim == nil then
		holdAim = (move == "x" or move == "v") and kind ~= "self"
	end
	return {
		slot = slot,
		move = move,
		item = item,
		id = m.id,
		kind = kind,
		index = 1,
		finisher = false,
		coef = slotData.coef / math.max(hits, 1),
		hits = hits,
		stat = data.stat,
		rarityMult = data.rarityMult,
		chiPct = slotData.chiPct,
		cooldown = m.cooldown,
		hitAt = startup,
		activeFor = active,
		duration = duration,
		range = m.range or data.m1.range or 0,
		width = m.width or (if kind == "mobility" and not m.dashStuds
			then combat.rideClaimWidth
			else nil) or data.m1.width or 6,
		height = m.height or combat.hitboxHeight,
		stun = m.stun or combat.skillHitstun,
		hard = m.hard == true,
		knockback = knockbackStuds(m.knockback),
		launch = m.launcher == true,
		dashStuds = m.dashStuds or 0,
		counterWindow = m.counterWindow or 0,
		maxTargets = combat.maxTargets.skill,
		tier = if move == "v" then "ultimate" else "heavy",
		holdAim = holdAim == true,
		element = data.element,
		power = data.power,
		status = m.status,
		angle = m.angle or 0,
		radius = m.radius or 0,
		around = m.around or "self",
		speed = m.speed or 0,
		pierce = m.pierce == true,
		pull = m.pull or 0,
		seconds = seconds,
		speedMult = m.speedMult or 1,
		delay = m.delay or 0,
		jumps = m.jumps or 0,
		jumpRange = m.jumpRange or 0,
		flight = m.flight == true,
		blink = m.blink == true,
		transform = m.transform == true,
		raw = m,
		projectile = if kind == "projectile"
			then {
				speed = m.speed,
				range = m.range,
				radius = m.radius,
				shots = m.shots or 1,
				bounces = m.bounces or 0,
				spacing = combat.shotSpacing,
			}
			else nil,
	}
end

-- The move an item does on a slot key, or nil if it has none. index = M1 chain position.
function CombatRules.spec(slot: Slot, item: string, move: Move, index: number?): Spec?
	local data = itemData(slot, item)
	if not data then
		return nil
	end
	if move == "m1" then
		return m1Spec(slot, item, data, index or 1)
	end
	return skillSpec(slot, item, data, move)
end

-- Mastery an item needs before a move unlocks (Section 7: styles Z 1, X 100, C 200, V 300;
-- weapons Z 1, X 100, and C 250 on Legendary and Mythical blades). M1 is always open.
function CombatRules.unlockMastery(slot: Slot, item: string, move: Move): number
	if move == "m1" then
		return 0
	end
	if slot == "style" then
		return C.mastery.styleUnlocks[move] or math.huge
	end
	if slot == "power" then
		local p = C.powers[item]
		return if p then Formulas.powerUnlock(p.rarity, move) else math.huge
	end
	if slot == "blade" or slot == "ranged" then
		if move == "c" then
			local rarity = rarityOf(slot, item)
			if rarity ~= "legendary" and rarity ~= "mythical" then
				return math.huge
			end
		end
		return C.mastery.weaponUnlocks[move] or math.huge
	end
	return math.huge
end

function CombatRules.chiCost(spec: Spec, level: number): number
	return spec.chiPct * Formulas.basePool(level)
end

-- Damage of one hit before blocks and reductions. vsPlayer applies the default PvP scalar.
function CombatRules.hitDamage(
	spec: Spec,
	level: number,
	stat: number,
	mastery: number,
	vsPlayer: boolean
): number
	local base = Formulas.moveBase(spec.coef, spec.rarityMult, level)
	local modifiers = if vsPlayer then C.formulas.damage.pvpScalarDefault else 1
	return Formulas.damage(base, stat, mastery, modifiers)
end

-- Cooldowns are kept per item, so each slot keeps its own when you swap.
function CombatRules.cooldownKey(slot: Slot, item: string, move: Move): string
	return `{slot}:{item}:{move}`
end

-- The next M1 chain position. The chain restarts after the finisher or after comboReset
-- seconds without an M1 (counted from the end of the last swing).
function CombatRules.nextChainIndex(
	lastIndex: number,
	lastEndsAt: number,
	hits: number,
	now: number
): number
	if lastIndex <= 0 or lastIndex >= hits or now - lastEndsAt > timing.comboReset then
		return 1
	end
	return lastIndex + 1
end

-- Hitstop for a hit tier (Section 16); PvP caps it except on finishers.
function CombatRules.hitstop(tier: Tier, pvp: boolean): number
	local h = timing.hitstop
	local seconds = if tier == "light"
		then h.m1
		elseif tier == "heavy" then h.skill
		elseif tier == "finisher" then h.finisher
		else h.ultimate
	if pvp and tier ~= "finisher" then
		seconds = math.min(seconds, h.pvpCap)
	end
	return seconds
end

return CombatRules
