--!strict
-- Detail: this device's graphics tier (the owner 2026-11-12: smaller machines get lower graphics by themselves, better
-- machines keep the full look; docs/GRAPHICS_TIERS.md). One number, 1 to 4 (lowest, low, medium, high), and the
-- row of economy.json "graphics.tiers" that goes with it. HIGH IS THE GAME AS IT WAS BUILT: every reader must do
-- exactly what it did before the tiers when the tier is high.
--   Detail.tier()            1..4
--   Detail.get()             the tier's row: decorRadius, treeRadius, decorDensity, walkers, walkerDistance, lamps, fx, sway,
--                            shadows
--   Detail.changed           fires (tier) when it moves; readers that keep things drawn re-read their numbers
-- Who decides (Controllers/DetailController drives all of it; this module only holds the answer, so anything may
-- require it without a cycle):
--   * the Graphics Quality setting when it is not 0 (economy "graphics.slider": 1-2 lowest ... 8-10 high)
--   * else the device: where its kind starts ("graphics.start"), capped by a low graphics level the player chose
--     in Roblox's own menu, then moved by the governor, which watches the real frame rate and steps a tier down
--     when the device cannot hold it and back up when it has room
--   * in Studio, workspace attribute EB_ForceTier (1..4) wins over both (QA)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage.Shared.EconomyConfig)
local Signal = require(ReplicatedStorage.Shared.Signal)

local Detail = {}

export type Tier = {
	name: string,
	decorRadius: number,
	treeRadius: number,
	decorDensity: number,
	decorPool: number,
	walkers: number,
	walkerSpares: number,
	walkerDistance: number,
	lamps: number,
	fx: number,
	sway: number,
	shadows: boolean,
}

local cfg = EconomyConfig.graphics :: any
local tiers: { Tier } = cfg.tiers

Detail.LOWEST = 1
Detail.HIGH = #tiers
Detail.changed = Signal.new() :: Signal.Signal<number>

-- (high until the controller has looked at the device: nothing is ever drawn thinner than it should be by mistake)
local current = #tiers

function Detail.tier(): number
	return current
end

function Detail.get(): Tier
	return tiers[current]
end

function Detail.row(tier: number): Tier
	return tiers[math.clamp(tier, 1, #tiers)]
end

-- Set by Controllers/DetailController only.
function Detail.set(tier: number)
	local to = math.clamp(math.floor(tier + 0.5), 1, #tiers)
	if to ~= current then
		current = to
		Detail.changed:fire(to)
	end
end

return Detail
