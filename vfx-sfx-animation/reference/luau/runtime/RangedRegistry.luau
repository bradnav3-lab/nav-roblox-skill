--!strict
-- Which module draws a ranged weapon class (the styles and ranged overhaul, 2026-11-11;
-- docs/STYLES_RANGED_OVERHAUL.md). Every ranged class has its own module in src/client/Ranged/<Name>.luau, drawn
-- with ArtKit and RangedKit; CombatFX hands it every cast (the regular shot's release and the class's Z and X),
-- PowerFX.projectile its shots' flights, and CombatFX the hits they land. Built the way BladesRegistry is: loaded on
-- first use, every entry guarded, a module that errors switched off with one warning (the old stone and puff are
-- drawn then).

local RangedKit = require(script.Parent.RangedKit)

export type RangedModule = {
	-- every move: the regular shot (spec.move "m1") and the class's Z and X. The draw or throw, the release exactly
	-- on spec.hitAt (and each later shot of a volley), and for moves that are not shots (an aimed area like Arrow
	-- Rain) the whole move. The shot's flight and landing are `flight`'s.
	cast: (c: RangedKit.Ctx) -> (),
	-- a shot in flight: build its real body and trail on f.part, return impact(at, endedOnFighter, hold) (the
	-- landing: called once, where it stops) and stop() (take the flying body away; called just before impact)
	flight: (f: RangedKit.Flight) -> ((Vector3, boolean?, number?) -> (), () -> ()),
	-- a hit one of the class's shots or moves landed on `victim`. spec is nil when this client does not know the
	-- move; mine = this client fired it; tier = "light", "skill", "heavy"...; item = the attacker's weapon
	hit: ((
		victim: Model,
		spec: any,
		at: Vector3,
		mine: boolean,
		tier: string,
		item: string
	) -> ())?,
}

local RangedRegistry = {}

local FILES: { [string]: string } = {
	thrown = "Thrown",
	bow = "Bow",
	crossbow = "Crossbow",
	launcher = "Launcher",
}

local loaded: { [string]: RangedModule | false } = {}
local warned: { [string]: boolean } = {}

local function fail(class: string, what: string, err: any)
	loaded[class] = false
	if not warned[class] then
		warned[class] = true
		warn(
			`[Ranged] {FILES[class] or class}.{what} failed; its effects are off until rejoin: {err}`
		)
	end
end

local function guard(class: string, what: string, fn: (...any) -> ...any): (...any) -> ...any
	return function(...: any): ...any
		local results = table.pack(pcall(fn, ...))
		if results[1] then
			return table.unpack(results, 2, results.n)
		end
		fail(class, what, results[2])
		return nil
	end
end

-- The module that draws `class`, or nil (not a ranged class, not written yet, or it failed).
function RangedRegistry.get(class: string?): RangedModule?
	if not class or class == "" then
		return nil
	end
	local cached = loaded[class]
	if cached == false then
		return nil
	elseif cached ~= nil then
		return cached :: RangedModule
	end
	local file = FILES[class]
	local folder = script.Parent:FindFirstChild("Ranged")
	local m = if file and folder then folder:FindFirstChild(file) else nil
	if m and m:IsA("ModuleScript") then
		local ok, mod = pcall(require, m)
		if
			ok
			and type(mod) == "table"
			and type((mod :: any).cast) == "function"
			and type((mod :: any).flight) == "function"
		then
			local w: any = { cast = guard(class, "cast", (mod :: any).cast) }
			local flight = guard(class, "flight", (mod :: any).flight)
			-- a flight that fails must still hand PowerFX two functions (the shot then flies unseen)
			w.flight = function(f: RangedKit.Flight)
				local impact, stop = flight(f)
				local function nothing() end
				return if type(impact) == "function"
					then guard(class, "flight impact", impact)
					else nothing,
					if type(stop) == "function" then guard(class, "flight stop", stop) else nothing
			end
			if type((mod :: any).hit) == "function" then
				w.hit = guard(class, "hit", (mod :: any).hit)
			end
			loaded[class] = w
			return w
		end
		fail(
			class,
			"require",
			if ok then "the module must return a table with cast and flight" else mod
		)
		return nil
	end
	loaded[class] = false
	return nil
end

-- The module for the ranged weapon `item`.
function RangedRegistry.of(item: string?): RangedModule?
	return if item and item ~= "" then RangedRegistry.get(RangedKit.class(item)) else nil
end

function RangedRegistry.preload()
	for class in FILES do
		-- (performance pass) a frame apart: every module in one go held the client's start-up (yields: call it
		-- from its own thread)
		task.wait()
		RangedRegistry.get(class)
	end
end

return RangedRegistry
