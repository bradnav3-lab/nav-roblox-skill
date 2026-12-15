--!strict
-- The music: one song at a time, crossfaded; a song stepped away from pauses where it was and picks up again after.
-- Roll Up Animals' Client/Game/Music (itself Fight for Animals'), made general for this folder: its rule for which
-- song plays (a ball rolling, a stampede, the pop's show) became Music.decide, which your game sets.
-- To use it: copy it to src/client/Game/Music.luau, add "Music" to the module list in Client/Game/Main, and set
-- Music.decide (and call Music.silence at a reveal's first frame) from your own modules. manual/19-sound-and-music.md.
--
-- Songs are GameSounds entries named mus_<name> (art/sound/game/upload.py writes them; a licensed song too, once the
-- user said yes and its public id is in the manifest). Volume follows Settings > Sound > Music (the "Music" sound
-- group, Client/Sfx). The reference game's plan:
--   * "lobby" at home (a licensed song there; if it never loads, the game's own "rolling" plays in its place);
--   * "fever" the whole time the player rides a ball, lifted 1.35 times during FEVER; "stampede" during a stampede;
--   * nothing from the ball's landing through the dice and the hatch: the reveal's sounds carry it (decide returns
--     nil while a reveal plays, and Music.silence cuts the song at its first frame).
--   Music.decide = function(): (string?, number?) return name or nil for silence, and a lift (1 = as made) end
--   Music.play(name?, seconds?)   Music.silence(seconds?)   Music.current() -> string?

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameSounds = require(Shared:WaitForChild("GameSounds")) :: any
local Sfx = require(script.Parent.Parent:WaitForChild("Sfx"))

local Music = {}

type Track = { s: Sound, v: number }
local tracks: { [string]: Track } = {}
local playing: string? = nil
local lift = 1
local FADE = 1.2
-- a song that may not load (a licensed one): this game's own plays instead after this many seconds
local FALLBACK: { [string]: string } = { lobby = "rolling" }
local FALLBACK_WAIT = 12
-- silence held until this clock time (a reveal), whatever decide says
local quietUntil = 0

-- Your game's rule, asked five times a second: the song that should play now (nil: none) and its lift.
Music.decide = function(): (string?, number?)
	return "lobby", 1
end

local function track(name: string): Track?
	local have = tracks[name]
	if have then
		return have
	end
	local def = GameSounds["mus_" .. name]
	if not def then
		local other = FALLBACK[name]
		return if other then track(other) else nil
	end
	local s = Instance.new("Sound")
	s.Name = "GAME_Music_" .. name
	s.SoundId = def.id
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = Sfx.group("Music")
	s.Parent = SoundService
	local t: Track = { s = s, v = def.v or 0.5 }
	tracks[name] = t
	local other = FALLBACK[name]
	local spare = other and GameSounds["mus_" .. other]
	if spare then
		-- (taken down or moderated away, it never loads: the game's own song plays in its place)
		task.spawn(function()
			local ok = pcall(function()
				ContentProvider:PreloadAsync({ s })
			end)
			local waited = 0
			while ok and not s.IsLoaded and waited < FALLBACK_WAIT and s.Parent do
				waited += task.wait(0.5)
			end
			if s.Parent and not s.IsLoaded then
				local was = s.IsPlaying
				s.SoundId = spare.id
				t.v = spare.v or 0.5
				if was then
					s:Play()
				end
				if playing == name then
					s.Volume = t.v * lift
				end
			end
		end)
	end
	return t
end

local function fade(t: Track, to: number, seconds: number, after: (() -> ())?)
	local tw =
		TweenService:Create(t.s, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { Volume = to })
	if after then
		tw.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				after()
			end
		end)
	end
	tw:Play()
end

-- Play this song (crossfading from whatever is on); nil for silence.
function Music.play(name: string?, seconds: number?)
	if name == playing then
		return
	end
	local secs = seconds or FADE
	local old = if playing then tracks[playing] else nil
	playing = name
	if old then
		fade(old, 0, secs, function()
			if playing ~= nil and tracks[playing] == old then
				return
			end
			old.s:Pause()
		end)
	end
	local t = if name then track(name) else nil
	if t then
		if t.s.IsPaused then
			t.s:Resume()
		elseif not t.s.IsPlaying then
			t.s:Play()
		end
		fade(t, t.v * lift, secs)
	end
end

-- Silence now (a reveal's first frame: the dice and the hatch play without music), held for `hold` seconds.
function Music.silence(hold: number?)
	quietUntil = os.clock() + (hold or 2)
	Music.play(nil, 0.3)
end

local function setLift(k: number, seconds: number)
	if k == lift then
		return
	end
	lift = k
	local t = if playing then tracks[playing] else nil
	if t then
		fade(t, t.v * lift, seconds)
	end
end

function Music.current(): string?
	return playing
end

function Music.start()
	task.spawn(function()
		while true do
			local want: string?, k: number? = nil, 1
			if os.clock() >= quietUntil then
				want, k = Music.decide()
			end
			Music.play(want, if want == nil then 0.4 elseif playing == nil then 2 else FADE)
			setLift(k or 1, 0.3)
			task.wait(0.2)
		end
	end)
end

return Music
