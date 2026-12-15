--!strict
-- Ids and switches that are not numbers of the economy (those live in config/economy.json, generated into
-- EconomyConfig.luau by tools/gen_config.py). The interface kit reads TITLE and VERSION.
-- The ids mirror config/roblox.json. They stay 0 until the game's own universe and place exist; copy them from
-- config/roblox.json (filled from the connected Studio or the Creator Dashboard, never from another game).

local GameConfig = {}

GameConfig.TITLE = "My Game" -- (the working title; the public name is the game's owner's call)
GameConfig.VERSION = "0.1"
GameConfig.UNIVERSE_ID = 0 -- (config/roblox.json universe_id)
GameConfig.PLACE_ID = 0 -- (config/roblox.json place_id)

-- The dev menu and admin commands (Shared/DevAccess decides who sees the dev menu).
GameConfig.ADMINS = {} :: { [number]: boolean } -- [userId] = true (config/roblox.json owner_user_id)

function GameConfig.isAdmin(userId: number): boolean
	return GameConfig.ADMINS[userId] == true
end

return GameConfig
