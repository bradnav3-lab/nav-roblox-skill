--!strict
-- Which module draws an Art (the Arts overhaul, 2026-11-08; docs/ARTS_OVERHAUL.md). Every one of the 14 Phase 2a/2b
-- Arts gets its own module in src/client/Arts/<Name>.luau, drawn with ArtKit; PowerFX and CombatFX hand it the Art's
-- casts, M1 hits, projectile flights, server effects and the hits it lands. A module is loaded the first time its
-- Art is used. (The old shared PowerFX2a/PowerFX2b modules were removed on 2026-11-10 once all 14 were ported; a
-- module that fails now draws nothing for that Art, with a warning.)

local ArtKit = require(script.Parent.ArtKit)

export type ArtModule = {
	-- the five skills (spec.move z, x, c, v, f); every one draws its own anticipation, release, impact, aftermath
	cast: (c: ArtKit.Ctx) -> (),
	-- the M1 chain's hits (spec.index 1 to 4; the clips are the element's): the Art's own trail and contact
	m1: ((c: ArtKit.Ctx) -> ())?,
	-- projectile moves this Art flies itself, and their flights (CombatFX moves `p`, its -Z along the flight;
	-- d = the hit radius x 2)
	flies: { [string]: boolean }?,
	flight: ((
		move: string,
		d: number,
		p: BasePart,
		pal: ArtKit.Palette,
		mine: boolean,
		others: boolean
	) -> ((Vector3, boolean?, number?) -> (), () -> ()))?, -- returns impact(at, endedOnFighter, hold), stop()
	-- the server's effects for this Art's fighter: "blink", "phase", "transform", "form_end", "shield_pop", "heal";
	-- true when drawn
	effect: ((id: string, at: Vector3, target: Instance?) -> boolean)?,
	-- a hit this Art landed on `victim` (every kind of move): the Art catches on the body, sized by `tier` ("light",
	-- "heavy", "finisher", "ultimate"...). spec is the move when this client knows it (the caster's own hits), nil
	-- on the victim's screen (the server only says the tier); mine = this client cast it
	hit: ((victim: Model, spec: ArtKit.Spec?, at: Vector3, mine: boolean, tier: string) -> ())?,
	-- Chain Lightning style arcs the server traced from point to point (Net.Arc), starting at server time `at`
	arc: ((points: { Vector3 }, at: number, caster: Instance?, move: string) -> ())?,
	-- (2026-12-04, Stone) the server's wall part for this Art (EB_StoneWall), handed over by PowerFX.dressWall when it
	-- appears: the module hides the plain collider on this screen and draws its own wall over it
	wall: ((wall: BasePart) -> ())?,
}

local ArtsRegistry = {}

local FILES: { [string]: string } = {
	sand = "Sand",
	smoke = "Smoke",
	cloud = "Cloud",
	lightning = "Lightning",
	river_serpent = "RiverSerpent",
	ghostfire = "Ghostfire",
	meteor = "Meteor",
	bubble = "Bubble",
	lodestone = "Lodestone",
	sound = "Sound",
	abyss = "Abyss",
	lava = "Lava",
	tempest = "Tempest",
	phoenix = "Phoenix",
	ice = "Ice", -- (2026-11-10: the Phase 1 Ice Art, rebuilt to the same bar)
	-- (2026-12-04: the four starter Arts, rebuilt to the same bar; PowerFX's old tide/stone/flame/gust only draw
	-- now if one of these fails to load)
	flame = "Flame",
	tide = "Tide",
	stone = "Stone",
	gust = "Gust",
}

local loaded: { [string]: ArtModule | false } = {}
local warned: { [string]: boolean } = {}

-- A module that errors is switched off for the rest of the session (the Art draws nothing), with one warning: its
-- code runs in front of gameplay (casts, claims, flights), so an effect bug must never cost a hit or a movement.
local function fail(power: string, what: string, err: any)
	loaded[power] = false
	if not warned[power] then
		warned[power] = true
		warn(
			`[Arts] {FILES[power] or power}.{what} failed; its effects are off until rejoin: {err}`
		)
	end
end

local function guard(power: string, what: string, fn: (...any) -> ...any): (...any) -> ...any
	return function(...: any): ...any
		local results = table.pack(pcall(fn, ...))
		if results[1] then
			return table.unpack(results, 2, results.n)
		end
		fail(power, what, results[2])
		return nil
	end
end

local function noop() end

-- The module as PowerFX and CombatFX see it: every entry point guarded, a failed flight still handing back callable
-- impact and stop functions.
local function wrap(power: string, mod: any): ArtModule
	local w: any = { flies = if type(mod.flies) == "table" then mod.flies else nil }
	w.cast = guard(power, "cast", mod.cast)
	for _, name in { "m1", "effect", "hit", "arc", "wall" } do
		if type(mod[name]) == "function" then
			w[name] = guard(power, name, mod[name])
		end
	end
	if type(mod.flight) == "function" then
		local flight = mod.flight
		w.flight = function(...: any): ((Vector3, boolean?, number?) -> (), () -> ())
			local ok, impact, stop = pcall(flight, ...)
			if not ok or type(impact) ~= "function" or type(stop) ~= "function" then
				fail(
					power,
					"flight",
					if ok then "flight must return impact and stop functions" else impact
				)
				return noop, noop
			end
			return guard(power, "flight impact", impact) :: any,
				guard(power, "flight stop", stop) :: any
		end
	end
	return w :: ArtModule
end

-- The module that draws `power`, or nil (not one of the 14, its module isn't written yet, or it failed).
function ArtsRegistry.get(power: string?): ArtModule?
	if not power then
		return nil
	end
	local cached = loaded[power]
	if cached == false then
		return nil
	elseif cached ~= nil then
		return cached :: ArtModule
	end
	local file = FILES[power]
	local folder = script.Parent:FindFirstChild("Arts")
	local m = if file and folder then folder:FindFirstChild(file) else nil
	if m and m:IsA("ModuleScript") then
		local ok, mod = pcall(require, m)
		if ok and type(mod) == "table" and type((mod :: any).cast) == "function" then
			local w = wrap(power, mod)
			loaded[power] = w
			return w
		end
		fail(power, "require", if ok then "the module must return a table with cast" else mod)
		return nil
	end
	loaded[power] = false
	return nil
end

-- Loads every Art module now (from CombatFX.init, off the hit path: a module's first require can take a moment).
function ArtsRegistry.preload()
	for power in FILES do
		-- (performance pass) a frame apart: every module in one go held the client's start-up (yields: call it
		-- from its own thread)
		task.wait()
		ArtsRegistry.get(power)
	end
end

-- Is `power` one of the 14 overhauled Arts?
function ArtsRegistry.isArt(power: string?): boolean
	return power ~= nil and FILES[power] ~= nil
end

return ArtsRegistry
