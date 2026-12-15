--!strict
-- WorldKit.luau: reads ReplicatedStorage.GAME_WorldKit (clone, attr, board). Copy it into src/shared/ as it is.
-- From Roll Up Animals.
-- Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
-- history, kept because they say why, not this game's numbering.
-- WorldKit: the world's pieces (build step 6), as the place holds them: ReplicatedStorage.GAME_WorldKit, one Model per
-- piece, put there by art/world/install_kit.py from the uploaded packs (each Model's pivot at the piece's own origin,
-- its parts dressed with the stud variants and never solid; its meta from art/world/build/pieces.json as attributes).
-- Server/Game/Systems/World builds the world from it at start; a screen takes from it what it draws for its own
-- player (the signs' frames, the ball's looks).
--   WorldKit.clone(name, cf?, scale?) -> Model     WorldKit.attr(name, key) -> any
--   WorldKit.board(kind, cf, parent, name) -> Part  (a frame and the solid, clickable board in it)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldKit = {}

local kit: Instance? = nil

function WorldKit.folder(): Instance
	local k = kit or ReplicatedStorage:WaitForChild("GAME_WorldKit", 60)
	assert(k, "[WorldKit] ReplicatedStorage.GAME_WorldKit is missing (art/world/install_kit.py)")
	kit = k
	return k
end

function WorldKit.has(name: string): boolean
	return WorldKit.folder():FindFirstChild(name) ~= nil
end

function WorldKit.attr(name: string, key: string): any
	local m = WorldKit.folder():FindFirstChild(name)
	return m and m:GetAttribute(key)
end

-- a copy of a piece, its origin at cf, scaled about its origin
function WorldKit.clone(name: string, cf: CFrame?, scale: number?): Model
	local src = WorldKit.folder():FindFirstChild(name)
	assert(src and src:IsA("Model"), `[WorldKit] no piece {name}`)
	local m = src:Clone()
	if scale and scale ~= 1 then
		m:ScaleTo(scale)
	end
	if cf then
		m:PivotTo(cf)
	end
	return m
end

-- a board in its frame: cf is the middle of the face, looking out of it. The board is a plain Part filling the
-- frame (solid: boards are not run through, rule 16; a click has to land on it), with the frame's parts inside it
-- so that one Destroy takes both. A SurfaceGui on its Front face writes on it.
function WorldKit.board(kind: string, cf: CFrame, parent: Instance, name: string): Part
	local w = tonumber(WorldKit.attr(kind, "W")) or 10
	local h = tonumber(WorldKit.attr(kind, "H")) or 6
	local b = Instance.new("Part")
	b.Name = name
	b.Anchored = true
	b.CanCollide = true
	b.CanTouch = false
	b.CanQuery = true
	b.CastShadow = false
	if kind == "shop_sign" then
		-- (a plank board: the words go on its front)
		b.Size = Vector3.new(w - 1.2, h - 1.2, 0.1)
		b.CFrame = cf * CFrame.new(0, 0, -0.26)
	else
		-- (a frame: the board sits in it, a little behind its border)
		b.Size = Vector3.new(w - 1.2, h - 1.2, 0.3)
		b.CFrame = cf * CFrame.new(0, 0, 0.2)
	end
	b.Color = Color3.fromRGB(36, 30, 48)
	b.Material = Enum.Material.SmoothPlastic
	b.TopSurface = Enum.SurfaceType.Smooth
	b.BottomSurface = Enum.SurfaceType.Smooth
	local frame = WorldKit.clone(kind, cf)
	frame.Name = "Frame"
	frame.Parent = b
	b.Parent = parent
	return b
end

return WorldKit
