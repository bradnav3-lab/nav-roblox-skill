--!strict
-- Settings: a player's Settings window, kept in their save (Roll Up Animals' module, as it is). The
-- screen sends every value 2 s after the last change (Client/Game/Interface); only plain values are kept: booleans,
-- finite numbers, short strings, short keys, at most 80 of them. Nothing in a setting changes what a player can win.

local Actions = require(script.Parent.Actions)
local Data = require(script.Parent.Data)

local Settings = {}

local MAX_KEYS = 80

function Settings.start()
	Actions.on("settings", function(player, msg)
		if type(msg.values) ~= "table" then
			return
		end
		local clean: { [string]: any } = {}
		local n = 0
		for k, v in msg.values do
			local fine = type(v) == "boolean"
				or (type(v) == "number" and v == v and math.abs(v) < 1e9)
				or (type(v) == "string" and #v <= 24)
			if type(k) == "string" and #k <= 32 and fine then
				clean[k] = v
				n += 1
				if n >= MAX_KEYS then
					break
				end
			end
		end
		Data.update(player, function(d)
			d.settings = clean
		end)
	end, 1, 3)
end

return Settings
