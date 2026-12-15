--!strict
-- Runs first on the client (ReplicatedFirst). No loading screen: the lobby should be on screen as fast as Roblox can
-- draw it. The interface's pictures are asked for here, so they are waiting before they are needed (a player never
-- waits for a frame's pictures to load in): the HUD's own sheet and the shared textures
-- first, then every other sheet in the background, one at a time, in the order a player is likely to meet them. A
-- window never waits on them: until a picture arrives its place is the surface's own colour.
-- (Unbox An Animal's Preload, as it is. Roll Up Animals had none at first: the first time each window opened, its
-- icons came in a moment after it.)
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIImages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UIImages")) :: any

task.spawn(function()
	local ids: { string } = UIImages.all()
	local seen: { [string]: boolean } = {}
	local holders: { Instance } = {}
	for _, id in ids do
		if not seen[id] then
			seen[id] = true
			local img = Instance.new("ImageLabel")
			img.Image = id
			table.insert(holders, img)
		end
	end
	for _, img in holders do
		pcall(function()
			ContentProvider:PreloadAsync({ img })
		end)
	end
	for _, img in holders do
		img:Destroy()
	end
end)
