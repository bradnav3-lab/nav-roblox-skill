--!strict
-- The interface's sounds (the reference game's designer, 2026-11-29: ElevenLabs for every sound when opening or buying, "so satisfying").
-- Ten one-shots made once with ElevenLabs and uploaded for this game, listed in Shared/UISounds (empty until then:
-- an unknown name plays nothing). Everything that
-- moves in the interface asks UIFx.sound(name); this plays it at Settings > Sound's levels.
--   hover press release tab  open close  buy claim refuse  success

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UISounds = require(Shared:WaitForChild("UISounds"))
local UIFx = require(script.Parent:WaitForChild("UIFx"))
local UISettings = require(script.Parent:WaitForChild("UISettings"))
local Haptics = require(script.Parent:WaitForChild("Haptics"))

local UISound = {}

local CLICKS: { [string]: boolean } = { hover = true, press = true, release = true, tab = true }
local sounds: { [string]: Sound } = {}
local base: { [string]: number } = {}
local lastHover = 0
local focused = true

local function level(): number
	if not focused and UISettings.get("muteUnfocused") then
		return 0
	end
	return ((UISettings.get("volMaster") or 100) / 100)
		* ((UISettings.get("volInterface") or 100) / 100)
end

function UISound.play(name: string)
	Haptics.sound(name) -- (a button is felt as well as heard, sound on or off)
	local s = sounds[name]
	if not s then
		return
	end
	if CLICKS[name] and UISettings.get("buttonSounds") == false then
		return
	end
	if name == "hover" then
		local now = os.clock()
		if now - lastHover < 0.06 then
			return
		end
		lastHover = now
	end
	s.Volume = base[name] * level()
	-- a small change of pitch on the clicks so a fast run of them never sounds like a machine
	s.PlaybackSpeed = if CLICKS[name] then 0.96 + math.random() * 0.08 else 1
	s.TimePosition = 0
	s:Play()
end

function UISound.start()
	local group = SoundService:FindFirstChild("GAME_UI")
	if group then
		group:Destroy()
	end
	local folder = Instance.new("SoundGroup")
	folder.Name = "GAME_UI"
	folder.Parent = SoundService
	local list: { Instance } = {}
	for name, def in UISounds do
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = def.id
		s.Volume = def.volume
		s.SoundGroup = folder
		s.Parent = folder
		sounds[name] = s
		base[name] = def.volume
		table.insert(list, s)
	end
	UIFx.setSoundHook(UISound.play)
	UserInputService.WindowFocused:Connect(function()
		focused = true
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		focused = false
	end)
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
	end)
end

return UISound
