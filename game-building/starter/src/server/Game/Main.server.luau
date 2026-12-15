--!strict
-- The game's server systems (Game/Systems): Fight for Animals' two-phase boot (Roll Up Animals' copy). Every
-- ModuleScript in Systems is required, then every system's init(), then every start(), in name order; one failing is
-- reported and skipped, never the whole server. A new system is a new file in Systems with a start() (and an init()
-- if others need something from it before they start): nothing to register here.

type System = { init: (() -> ())?, start: (() -> ())? }

local loaded: { { name: string, system: System } } = {}
local modules = script.Parent:WaitForChild("Systems"):GetChildren()
table.sort(modules, function(a, b)
	return a.Name < b.Name
end)
for _, module in modules do
	if module:IsA("ModuleScript") then
		local ok, result = pcall(require :: any, module)
		if ok then
			table.insert(loaded, { name = module.Name, system = result })
		else
			warn(`[Game] {module.Name} failed to load: {result}`)
		end
	end
end
for _, entry in loaded do
	local init = entry.system.init
	if init then
		local ok, err = pcall(init :: any)
		if not ok then
			warn(`[Game] {entry.name}.init failed: {err}`)
			entry.system.start = nil
		end
	end
end
for _, entry in loaded do
	local start = entry.system.start
	if start then
		task.spawn(function()
			local ok, err = xpcall(start :: any, debug.traceback)
			if not ok then
				warn(`[Game] {entry.name}.start failed: {err}`)
			end
		end)
	end
end
workspace:SetAttribute("GAME_ServerReady", true)
print(`[Game] server started ({#loaded} systems)`)
