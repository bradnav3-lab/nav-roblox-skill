--!strict
-- Makes the game's own remotes (Shared/GameRemotes) once, on first require, so every system that requires this can
-- fire them at once. (Roll Up Animals' module, as it is.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameRemotes = require(ReplicatedStorage.Shared.GameRemotes)

local folder = ReplicatedStorage:FindFirstChild(GameRemotes.FOLDER)
if not folder then
	folder = Instance.new("Folder")
	folder.Name = GameRemotes.FOLDER
	folder.Parent = ReplicatedStorage
end

local Remotes: { [string]: RemoteEvent } = {}
for _, name in GameRemotes.EVENTS do
	local found = (folder :: Folder):FindFirstChild(name)
	local e: RemoteEvent
	if found and found:IsA("RemoteEvent") then
		e = found
	else
		e = Instance.new("RemoteEvent")
		e.Name = name
		e.Parent = folder
	end
	Remotes[name] = e
	-- (a server audit found this) these only go to clients: one fired at the server is dropped here, not queued until Roblox warns
	e.OnServerEvent:Connect(function() end)
end

return Remotes
