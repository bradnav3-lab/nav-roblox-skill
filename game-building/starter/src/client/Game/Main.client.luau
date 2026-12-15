--!strict
-- The game's client (Roll Up Animals' Game/Main, which is Mine A Diamond's): the sound players first (Sfx, UISound and
-- Haptics, beside this folder), then each module's start(), in the order of the list; one failing is reported and
-- skipped. A new client controller is a ModuleScript in this folder with a start(), and a line in the list.
-- (QA, Studio only) GAME_Qa, a BindableFunction beside this script: Invoke(module, key, ...) gives that module's key,
-- or calls it with the rest, and returns the answer as JSON. A test driven from outside (the Studio MCP's
-- execute_luau) runs in its own copy of every module, so it reads and drives the game's own through this. Never
-- made outside Studio.

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local list = {
	{ script.Parent.Parent, "Sfx" },
	{ script.Parent.Parent, "UISound" },
	{ script.Parent.Parent, "Haptics" }, -- (a buzz on a phone, a tablet or a controller, with your sounds)
	{ script.Parent.Parent, "UISettings" }, -- (no start: listed so GAME_Qa can read and set a setting)
	{ script.Parent, "Store" },
	{ script.Parent, "Interface" },
	{ script.Parent, "Collect" }, -- (the starter's sample controller: the COLLECT button)
}

local loaded: { [string]: any } = {}

for _, entry in list do
	local module = entry[1] and entry[1]:FindFirstChild(entry[2])
	if not module then
		warn(`[Game] {entry[2]} is missing`)
		continue
	end
	local name = module.Name
	local ok, result = pcall(require :: any, module)
	if not ok then
		warn(`[Game] {name} failed to load: {result}`)
		continue
	end
	loaded[name] = result
	local start = (result :: any).start
	if start then
		task.spawn(function()
			local ran, err = xpcall(start, debug.traceback)
			if not ran then
				warn(`[Game] {name}.start failed: {err}`)
			end
		end)
	end
end

if RunService:IsStudio() then
	local function plain(v: any, depth: number): any
		local kind = type(v)
		if kind == "table" then
			if depth > 6 then
				return "<deep>"
			end
			local t = {}
			for k, x in v do
				t[tostring(k)] = plain(x, depth + 1)
			end
			return t
		elseif kind == "number" or kind == "string" or kind == "boolean" or v == nil then
			return v
		end
		return tostring(v)
	end
	local qa = Instance.new("BindableFunction")
	qa.Name = "GAME_Qa"
	qa.OnInvoke = function(name: string, key: string, ...: any): string
		local m = loaded[name]
		if not m then
			return HttpService:JSONEncode({ err = "no module " .. tostring(name) })
		end
		local v = m[key]
		local ok, res = true, v
		if type(v) == "function" then
			ok, res = pcall(v, ...)
		end
		return HttpService:JSONEncode(if ok then { v = plain(res, 0) } else { err = tostring(res) })
	end
	qa.Parent = script.Parent
end
print("[Game] client started")
