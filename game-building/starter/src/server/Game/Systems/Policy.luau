--!strict
-- Policy: what Roblox says this player may be sold (its paid-random-items rules:
-- create.roblox.com/docs/production/monetization/paid-random-items; Roll Up Animals' module, which is Mine A Diamond's). PolicyService
-- answers for each player:
--   ArePaidRandomItemsRestricted  they may not buy a random item, or anything that changes the odds of one, with Robux
--                                 (in Roll Up Animals: luck passes and boosts, Server Luck; mark them
--                                 `random = true` in Shared/Products)
--   IsPaidItemTradingAllowed      false: they may not hand a paid item to someone else, nor take one
-- Until Roblox has answered, a player counts as restricted (Unbox An Animal's rule): nothing random is sold to them in
-- that moment. The answer is on the player for their own screen (GAME_NoRandom, GAME_NoTrade: true while restricted,
-- nil when free), so the shop hides what it may not sell.

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")

local Policy = {}

local TRIES = 5

local random: { [Player]: boolean } = {} -- true: may buy random items
local trade: { [Player]: boolean } = {} -- true: may trade paid items

-- May this player be sold (or given) a paid random item?
function Policy.randomOk(player: Player): boolean
	return random[player] == true
end

-- May this player hand a paid item to someone else, or take one?
function Policy.tradeOk(player: Player): boolean
	return trade[player] == true
end

local function ask(player: Player)
	player:SetAttribute("GAME_NoRandom", true)
	player:SetAttribute("GAME_NoTrade", true)
	for attempt = 1, TRIES do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if player.Parent ~= Players then
			return
		end
		if ok and type(info) == "table" then
			local mayRandom = info.ArePaidRandomItemsRestricted ~= true
			local mayTrade = info.IsPaidItemTradingAllowed == true
			random[player] = mayRandom
			trade[player] = mayTrade
			player:SetAttribute("GAME_NoRandom", if mayRandom then nil else true)
			player:SetAttribute("GAME_NoTrade", if mayTrade then nil else true)
			return
		end
		if attempt == TRIES then
			warn(`[Policy] no answer for {player.Name}: {info}`)
		else
			task.wait(attempt * 2)
		end
	end
end

function Policy.start()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(ask, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(ask, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		random[player] = nil
		trade[player] = nil
	end)
end

return Policy
