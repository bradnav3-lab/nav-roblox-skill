--!strict
-- Income: the starter's sample loop, the earning half (Upgrades is the spending half). It shows how a system joins
-- the kit: Actions for the one request it takes, Data.update for every change, GameRules for the numbers, Analytics
-- for what is measured, Actions.tell for what the screen shows.
--   * collect {}: one COLLECT press. The client sends NO amount: the server works out the pay (GameRules.clickPay),
--     refuses a press sooner than collect.cooldown_s after the last one that paid, and rolls the bonus itself
--     (collect.bonus_chance, shown on screen as 1 IN derived.bonusOneIn). Rate-limited at the door too: 8 a second,
--     burst 12, so a flood is dropped before it reaches this code.
--   * every second, each loaded player is paid GameRules.income(save).
--   * Data.onView adds "income" (cash a second) to the save's view, so the screen never works it out alone.
-- Tells the screen: "collected" { cash, bonus } after a press that paid.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig")) :: any
local GameRules = require(Shared:WaitForChild("GameRules"))
local Actions = require(script.Parent.Actions)
local Analytics = require(script.Parent.Analytics)
local Data = require(script.Parent.Data)

local Income = {}

local MAX = EconomyConfig.money.max :: number
local COOLDOWN = EconomyConfig.collect.cooldown_s :: number
local rng = Random.new()
local lastPaid: { [Player]: number } = {}

-- gives cash earned (never spent): the one place this loop adds cash, so analytics and the ceiling are never missed
function Income.give(player: Player, amount: number, source: string): number
	if amount ~= amount or amount <= 0 then
		return 0
	end
	local given = 0
	Data.update(player, function(d)
		local before = d.cash
		d.cash = math.min(MAX, d.cash + amount)
		given = d.cash - before
		d.earned = math.min(MAX, d.earned + given)
	end)
	if given > 0 then
		Analytics.cash(player, given, source)
	end
	return given
end

local function onCollect(player: Player, _msg: { [string]: any })
	local d = Data.get(player)
	if not d then
		return
	end
	local now = os.clock()
	if now - (lastPaid[player] or -math.huge) < COOLDOWN then
		return -- (too soon: dropped without a word, as a flood is)
	end
	lastPaid[player] = now
	local bonus = rng:NextNumber() < EconomyConfig.collect.bonus_chance
	local pay = GameRules.clickPay(d) * (if bonus then EconomyConfig.collect.bonus_mult else 1)
	local given = Income.give(player, pay, "Collect")
	Data.update(player, function(s)
		s.stats.collects += 1
		if bonus then
			s.stats.bonuses += 1
		end
	end)
	Actions.tell(player, "collected", { cash = given, bonus = bonus })
	if d.stats.collects == 1 then -- (the first press that ever paid: d is the save Data.update just changed)
		Analytics.onboarding(player, "First Collect")
	end
	Analytics.step(player, "Loop", "Collected")
	if bonus then
		Analytics.step(player, "Loop", "Bonus")
	end
end

function Income.start()
	Actions.on("collect", onCollect, 8, 12)
	Data.onView(function(_player, save, view)
		view.income = GameRules.income(save)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastPaid[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local d = Data.get(player)
				if d then
					local amount = GameRules.income(d)
					if amount > 0 then
						Income.give(player, amount, "Income")
					end
				end
			end
		end
	end)
end

return Income
