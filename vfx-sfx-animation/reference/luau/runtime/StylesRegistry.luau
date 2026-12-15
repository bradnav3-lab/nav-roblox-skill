--!strict
-- Which module draws a fighting style (the styles and ranged overhaul, 2026-11-11;
-- docs/STYLES_RANGED_OVERHAUL.md). Every style has its own module in src/client/Styles/<Name>.luau, drawn with
-- ArtKit and StyleKit; CombatFX hands it the style's regular punches (m1), its Z, X and C (cast) and the hits it
-- lands (hit). Built the way BladesRegistry is: loaded on first use, every entry guarded, a module that errors
-- switched off with one warning (CombatFX then draws the old plain smear).

local StyleKit = require(script.Parent.StyleKit)

export type StyleModule = {
	-- a regular punch or kick (spec.move "m1", spec.index 1 to 4, spec.finisher on the last): the style's own trail
	-- on the striking limb through the swing and its release exactly on spec.hitAt
	m1: (c: StyleKit.Ctx) -> (),
	-- a skill (spec.move z, x or c; spec.id names it): anticipation, release on spec.hitAt, impact, aftermath, sized
	-- by c.tier and coloured by c.look. Self moves (a counter stance, a rooted wall) are drawn here too.
	cast: (c: StyleKit.Ctx) -> (),
	-- a hit the style landed on `victim` (punches and skills). spec is nil when this client does not know the move
	-- (a victim's screen for an M1); mine = this client struck it; tier = "light", "skill", "heavy", "finisher"...
	hit: ((
		victim: Model,
		spec: any,
		at: Vector3,
		mine: boolean,
		tier: string,
		style: string
	) -> ())?,
}

local StylesRegistry = {}

local FILES: { [string]: string } = {
	brawler = "Brawler",
	iron_palm = "IronPalm",
	crane_wing = "CraneWing",
	ember_fist = "EmberFist",
	river_fist = "RiverFist",
	vital_strike = "VitalStrike",
}

local loaded: { [string]: StyleModule | false } = {}
local warned: { [string]: boolean } = {}

local function fail(style: string, what: string, err: any)
	loaded[style] = false
	if not warned[style] then
		warned[style] = true
		warn(
			`[Styles] {FILES[style] or style}.{what} failed; its effects are off until rejoin: {err}`
		)
	end
end

local function guard(style: string, what: string, fn: (...any) -> ...any): (...any) -> ...any
	return function(...: any): ...any
		local results = table.pack(pcall(fn, ...))
		if results[1] then
			return table.unpack(results, 2, results.n)
		end
		fail(style, what, results[2])
		return nil
	end
end

-- The module that draws `style`, or nil (not written yet, or it failed).
function StylesRegistry.get(style: string?): StyleModule?
	if not style or style == "" then
		return nil
	end
	local cached = loaded[style]
	if cached == false then
		return nil
	elseif cached ~= nil then
		return cached :: StyleModule
	end
	local file = FILES[style]
	local folder = script.Parent:FindFirstChild("Styles")
	local m = if file and folder then folder:FindFirstChild(file) else nil
	if m and m:IsA("ModuleScript") then
		local ok, mod = pcall(require, m)
		if
			ok
			and type(mod) == "table"
			and type((mod :: any).cast) == "function"
			and type((mod :: any).m1) == "function"
		then
			local w: any = {
				cast = guard(style, "cast", (mod :: any).cast),
				m1 = guard(style, "m1", (mod :: any).m1),
			}
			if type((mod :: any).hit) == "function" then
				w.hit = guard(style, "hit", (mod :: any).hit)
			end
			loaded[style] = w
			return w
		end
		fail(
			style,
			"require",
			if ok then "the module must return a table with cast and m1" else mod
		)
		return nil
	end
	loaded[style] = false
	return nil
end

function StylesRegistry.preload()
	for style in FILES do
		-- (performance pass) a frame apart: every module in one go held the client's start-up (yields: call it
		-- from its own thread)
		task.wait()
		StylesRegistry.get(style)
	end
end

return StylesRegistry
