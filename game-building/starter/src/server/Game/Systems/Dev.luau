--!strict
-- Dev: commands for testing (Shared/DevAccess: anyone in Studio, only the owner's accounts live). Through the one
-- door, as the Action "dev" { cmd, n, name }:
--   cash n       adds n cash (default 1M)
--   upgrades n   sets how many upgrades are owned
--   wipe         the save back to a new one (settings kept)                                     (Studio only)
--   profile name which save the NEXT Studio playtest loads ("main" is the real one; n = 1 starts that test save over)
--                                                                                               (Studio only)
-- A system adds its own commands with Dev.add(cmd, fn). Roll Up Animals' server audit: on a live server the owner keeps
-- the testing commands, but never the ones that wipe a real save (STUDIO_ONLY answers "studio only").
-- (Roll Up Animals' module, with that game's commands taken out.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DevAccess = require(Shared:WaitForChild("DevAccess"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig")) :: any
local Data = require(script.Parent.Data)
local Actions = require(script.Parent.Actions)
local Analytics = require(script.Parent.Analytics)

local Dev = {}

local MAX = 1e30 -- (a sane ceiling: a test number never breaks the save)

type Command = (Player, number?, string?) -> string
local STUDIO_ONLY: { [string]: boolean } = { wipe = true, profile = true }
local extra: { [string]: Command } = {}

-- a later system's own command (its handler gets the player, n and name, the access already checked)
function Dev.add(cmd: string, fn: Command)
	extra[cmd] = fn
end

function Dev.run(player: Player, cmd: string, n: number?, name: string?): string
	if not DevAccess.allowed(player) then
		return "no"
	end
	if STUDIO_ONLY[cmd] and not RunService:IsStudio() then
		return "studio only"
	end
	if not Data.get(player) then
		return "no save"
	end
	if cmd == "cash" then
		local add = math.clamp(n or 1e6, -MAX, MAX)
		Data.update(player, function(d)
			d.cash = math.clamp(d.cash + add, 0, MAX)
			if add > 0 then
				d.earned = math.clamp(d.earned + add, 0, MAX)
			end
		end)
		if add > 0 then
			Analytics.cash(player, add, "Dev")
		end
	elseif cmd == "upgrades" then
		Data.update(player, function(d)
			d.upgrades = math.clamp(math.floor(n or 1), 1, #EconomyConfig.upgrades.list)
		end)
	elseif cmd == "wipe" then
		Data.reset(player)
		Actions.tell(player, "wiped")
	elseif cmd == "profile" then
		Actions.toast(player, Data.setProfile(player, name or "main", n == 1))
	elseif extra[cmd] then
		return extra[cmd](player, n, name)
	else
		return "unknown"
	end
	return "ok"
end

function Dev.start()
	Actions.on("dev", function(player, msg)
		if type(msg.cmd) ~= "string" or #msg.cmd > 16 then
			return
		end
		local n = msg.n
		-- (a number that is a number: NaN or an infinity would go into the save and break it)
		local fine = type(n) == "number" and n == n and math.abs(n) ~= math.huge
		local name = if type(msg.name) == "string" and #msg.name <= 24 then msg.name else nil
		Dev.run(player, msg.cmd, if fine then n else nil, name)
	end, 4, 8)
end

return Dev
