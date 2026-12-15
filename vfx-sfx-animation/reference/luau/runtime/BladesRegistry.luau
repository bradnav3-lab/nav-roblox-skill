--!strict
-- Which module draws a blade class's moves (the blades overhaul, 2026-11-10; docs/BLADES_OVERHAUL.md). Every melee
-- class has its own module in src/client/Blades/<Name>.luau, drawn with ArtKit and BladeKit; CombatFX hands it the
-- class's Z and X and its Legendaries' signature (C), with the blade's look and rarity tier in the context. Built the
-- way ArtsRegistry is: loaded on first use, every entry guarded, a module that errors switched off with one warning
-- (CombatFX then draws the plain blade cut).

local BladeKit = require(script.Parent.BladeKit)

export type BladeModule = {
	-- a skill (spec.move z, x or c; spec.id names it): anticipation, release on spec.hitAt, impact, aftermath, sized
	-- by c.tier and coloured by c.look. Returns nothing; draws the blade's own trail through the cut too.
	cast: (c: BladeKit.Ctx) -> (),
	-- a hit one of the class's skills landed on `victim` (not M1s: BladeKit.hit draws those). spec is nil on the
	-- victim's screen; item is the attacker's blade.
	hit: ((
		victim: Model,
		spec: any,
		at: Vector3,
		mine: boolean,
		tier: string,
		item: string
	) -> ())?,
}

local BladesRegistry = {}

local FILES: { [string]: string } = {
	straight_sword = "StraightSword",
	saber = "Saber",
	dual_blades = "DualBlades",
	polearm = "Polearm",
	staff = "Staff",
	hook_swords = "HookSwords",
	greatsword = "Greatsword",
}

local loaded: { [string]: BladeModule | false } = {}
local warned: { [string]: boolean } = {}

local function fail(class: string, what: string, err: any)
	loaded[class] = false
	if not warned[class] then
		warned[class] = true
		warn(
			`[Blades] {FILES[class] or class}.{what} failed; its move effects are off until rejoin: {err}`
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

-- The module that draws `class`'s moves, or nil (not a melee class, not written yet, or it failed).
function BladesRegistry.get(class: string?): BladeModule?
	if not class then
		return nil
	end
	local cached = loaded[class]
	if cached == false then
		return nil
	elseif cached ~= nil then
		return cached :: BladeModule
	end
	local file = FILES[class]
	local folder = script.Parent:FindFirstChild("Blades")
	local m = if file and folder then folder:FindFirstChild(file) else nil
	if m and m:IsA("ModuleScript") then
		local ok, mod = pcall(require, m)
		if ok and type(mod) == "table" and type((mod :: any).cast) == "function" then
			local w: any = { cast = guard(class, "cast", (mod :: any).cast) }
			if type((mod :: any).hit) == "function" then
				w.hit = guard(class, "hit", (mod :: any).hit)
			end
			loaded[class] = w
			return w
		end
		fail(class, "require", if ok then "the module must return a table with cast" else mod)
		return nil
	end
	loaded[class] = false
	return nil
end

-- The module for the blade `item`.
function BladesRegistry.of(item: string?): BladeModule?
	return if item and item ~= "" then BladesRegistry.get(BladeKit.class(item)) else nil
end

function BladesRegistry.preload()
	for class in FILES do
		-- (performance pass) a frame apart: every module in one go held the client's start-up (yields: call it
		-- from its own thread)
		task.wait()
		BladesRegistry.get(class)
	end
end

return BladesRegistry
