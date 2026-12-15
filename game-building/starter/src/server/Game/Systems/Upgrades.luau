--!strict
-- Upgrades: the starter's sample loop, the spending half. One request, upgrade_buy { i }, validated the way every
-- request in this kit is: the field is checked for type and range (a whole number from 2 to the ladder's length),
-- the order is the server's (only the next one may be bought), the price is the config's (never the client's), the
-- cash is checked and taken inside the same Data.update that gives the upgrade, and the answer goes back as an event.
-- Rate-limited at the door: 2 a second, burst 4.
-- Tells the screen: "upgradeBought" { i } or "shopNo" { why = "cash" | "order" }.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameRules = require(Shared:WaitForChild("GameRules"))
local Actions = require(script.Parent.Actions)
local Analytics = require(script.Parent.Analytics)
local Data = require(script.Parent.Data)

local Upgrades = {}

-- a whole number in [lo, hi], or nil (NaN, infinities, fractions, strings and tables all fail)
local function whole(v: any, lo: number, hi: number): number?
	if type(v) ~= "number" or v ~= math.floor(v) or v < lo or v > hi then
		return nil
	end
	return v
end

local function onBuy(player: Player, msg: { [string]: any })
	local i = whole(msg.i, 2, #GameRules.UPGRADES)
	if not i then
		return
	end
	local d = Data.get(player)
	if not d then
		return
	end
	if i ~= d.upgrades + 1 then
		Actions.tell(player, "shopNo", { why = "order" })
		return
	end
	local price = GameRules.upgrade(i).price
	local bought = false
	Data.update(player, function(s)
		-- (checked again inside the change: nothing can slip between the check and the spend)
		if s.upgrades + 1 == i and s.cash >= price then
			s.cash -= price
			s.upgrades = i
			bought = true
		end
	end)
	if not bought then
		Actions.tell(player, "shopNo", { why = "cash" })
		return
	end
	Analytics.cash(player, price, "Upgrade")
	Analytics.step(player, "Loop", "Upgraded")
	if i == 2 then
		Analytics.onboarding(player, "First Upgrade")
		Analytics.step(player, "Milestones", "First Upgrade")
	elseif i == 6 then
		Analytics.step(player, "Milestones", "Fifth Upgrade")
	end
	if i == #GameRules.UPGRADES then
		Analytics.step(player, "Milestones", "Every Upgrade")
	end
	Actions.tell(player, "upgradeBought", { i = i })
end

function Upgrades.start()
	Actions.on("upgrade_buy", onBuy, 2, 4)
end

return Upgrades
