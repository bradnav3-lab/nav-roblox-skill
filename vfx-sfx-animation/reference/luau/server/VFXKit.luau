--!strict
-- VFXKit: loads the VFX mesh kit (Shared.VFXAssets, art/vfx) once at server start and puts its MeshParts in
-- ReplicatedStorage.EB_VFXKit, where every client's FX.mesh clones them (clients can't LoadAsset). Until it
-- arrives, or if it fails to load, clients draw plain part shapes instead. The folder's EB_Ready attribute is
-- true once the meshes are in; EB_Failed is set if the load failed. The 3D water kit (VFXAssets.water: a bendable
-- tube with its bones, drops, a crown splash per frame) goes in the same folder (EB_WaterReady); until then the
-- client draws water the old way (WaterFX.on). The Art kit (VFXAssets.artkit: the Arts' ak_ pieces) goes in the
-- same folder too; EB_ArtReady is true once they're in, false if they failed (callers check for a piece by name).

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local VFXAssets = require(Shared.VFXAssets)

local VFXKit = {}

local TRIES = 3

function VFXKit.init()
	local folder = Instance.new("Folder")
	folder.Name = "EB_VFXKit"
	folder:SetAttribute("EB_Ready", false)
	folder:SetAttribute("EB_ArtReady", false)
	folder.Parent = ReplicatedStorage
end

-- Loads one kit asset and moves the MeshParts named in `keep` into the folder (retried; true if any arrived).
local function loadPieces(
	folder: Folder,
	id: number,
	keep: { [string]: number },
	label: string
): boolean
	if id == 0 then
		return false
	end
	for attempt = 1, TRIES do
		local ok, result = pcall(function()
			return InsertService:LoadAsset(id)
		end)
		if ok then
			local count = 0
			for _, d in result:GetDescendants() do
				if d:IsA("MeshPart") and keep[d.Name] then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
					d.CastShadow = false
					d.Massless = true
					d.Parent = folder
					count += 1
				end
			end
			result:Destroy()
			print(`[VFXKit] {count} {label} meshes ready`)
			return count > 0
		end
		warn(`[VFXKit] {label} kit load {attempt}/{TRIES} failed: {result}`)
		if attempt < TRIES then
			task.wait(2 * attempt)
		end
	end
	return false
end

function VFXKit.start()
	local folder = ReplicatedStorage:FindFirstChild("EB_VFXKit") :: Folder
	task.spawn(function()
		-- the rigged tube is its own asset (its bones); the client checks the pieces before switching to them
		local water = VFXAssets.water.pieces
		local kitOk = loadPieces(folder, VFXAssets.water.kit, water, "water")
		local tubeOk = loadPieces(folder, VFXAssets.water.tube, water, "water")
		folder:SetAttribute("EB_WaterReady", kitOk and tubeOk)
		-- the Rogue Wave's sheet (its own asset, for its bones); the wave falls back to columns until it's in
		loadPieces(folder, VFXAssets.water.wave, water, "water")
	end)
	task.spawn(function()
		-- the Art kit: until its pieces are in, ArtKit falls back to the main kit's (ArtKit.has)
		folder:SetAttribute(
			"EB_ArtReady",
			loadPieces(folder, VFXAssets.artkit, VFXAssets.artPieces, "art")
		)
	end)
	task.spawn(function()
		local model: Instance? = nil
		for attempt = 1, TRIES do
			local ok, result = pcall(function()
				return InsertService:LoadAsset(VFXAssets.kit)
			end)
			if ok then
				model = result
				break
			end
			warn(`[VFXKit] load {attempt}/{TRIES} failed: {result}`)
			task.wait(2 * attempt)
		end
		if not model then
			folder:SetAttribute("EB_Failed", true)
			return
		end
		local count = 0
		for _, d in model:GetDescendants() do
			if d:IsA("MeshPart") and VFXAssets.pieces[d.Name] then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
				d.CastShadow = false
				d.Massless = true
				d.Parent = folder
				count += 1
			end
		end
		model:Destroy()
		folder:SetAttribute("EB_Ready", true)
		print(`[VFXKit] {count} VFX meshes ready`)
	end)
end

return VFXKit
