--!strict
-- GameRules: the sample loop's rules, worked out from EconomyConfig and a save, the same on the server and the screen.
-- Pure functions only (no services, no state), so the server decides with them and the screen shows the same
-- numbers. (Roll Up Animals keeps one such module a system: LoopRules, LuckRules, RebirthRules ...; the server never
-- trusts the screen's copy of a result, it works it out again.)
--   GameRules.upgrade(i)        the ladder's step i (1 = the free first one)
--   GameRules.best(save)        the best upgrade owned
--   GameRules.cashMult(save)    every multiplier on cash earned (the VIP pass)
--   GameRules.clickPay(save)    cash for one plain COLLECT press
--   GameRules.income(save)      cash a second
--   GameRules.nextPrice(save)   the next upgrade's price (nil: every one owned)

local Shared = script.Parent
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig")) :: any

export type Upgrade = { id: string, price: number, click: number, income: number }

local GameRules = {}

GameRules.UPGRADES = EconomyConfig.upgrades.list :: { Upgrade }
GameRules.BONUS_ONE_IN = EconomyConfig.derived.bonusOneIn :: number -- (the "1 IN N" the screen prints)

function GameRules.upgrade(i: number): Upgrade
	local list = GameRules.UPGRADES
	return list[math.clamp(i, 1, #list)]
end

function GameRules.best(save: any): Upgrade
	return GameRules.upgrade(save.upgrades or 1)
end

function GameRules.cashMult(save: any): number
	local m = 1
	if save.passes and save.passes.VIP then
		m *= EconomyConfig.robux.vip_cash_mult
	end
	return m
end

function GameRules.clickPay(save: any): number
	return EconomyConfig.collect.cash * GameRules.best(save).click * GameRules.cashMult(save)
end

function GameRules.income(save: any): number
	return GameRules.best(save).income * GameRules.cashMult(save)
end

function GameRules.nextPrice(save: any): number?
	local i = (save.upgrades or 1) + 1
	local u = GameRules.UPGRADES[i]
	return if u then u.price else nil
end

-- "bare_hands" -> "BARE HANDS"
function GameRules.words(id: string): string
	return string.upper((string.gsub(id, "_", " ")))
end

return GameRules
