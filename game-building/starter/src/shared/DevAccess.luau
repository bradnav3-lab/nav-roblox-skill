--!strict
-- Who may use the dev commands: anyone in Studio, and in a live server only the owner's own accounts. Fill ACCOUNTS
-- from config/roblox.json owner_user_id (and any alt the owner names), never from another game. The server checks
-- again on every command (Game/Systems/Dev). Analytics also skips these accounts (Game/Systems/Analytics).

local RunService = game:GetService("RunService")

local DevAccess = {}

DevAccess.ACCOUNTS = {} :: { [number]: boolean } -- [userId] = true (config/roblox.json owner_user_id)

function DevAccess.allowed(player: Player): boolean
	return RunService:IsStudio() or DevAccess.ACCOUNTS[player.UserId] == true
end

return DevAccess
