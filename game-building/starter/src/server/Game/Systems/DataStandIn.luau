--!strict
-- DataStandIn: (Studio only; Roll Up Animals' module, as it is) a stand-in for a DataStore, so the saves can be tested
-- where Studio may not reach the real one (Studio has no DataStore access until it is turned on in Game Settings).
-- It answers the same four calls Data makes (get, set, update, remove), keeps every entry as JSON text the way the real store does (so a value the real store
-- would refuse fails here too), and fails on demand:
--   * the play's test arguments (StudioTestService) { standIn = { store = { [key] = entry }, failLoad = true } }
--     seed the store and fail every load (a failed load must kick);
--   * Workspace attributes during the play: GAME_FailLoad = true fails loads from then on, GAME_FailSave = true fails
--     every write of a save.
-- It is used only when the play was started with a standIn argument (Data decides); it lives and dies with the play,
-- and nothing of it is ever in the place. Never on a live server: Data never makes one there.

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local DataStandIn = {}

export type T = {
	entries: { [string]: string },
	failLoad: boolean,
	writes: number,
}

function DataStandIn.new(seed: { [string]: any }?, failLoad: boolean?): T
	assert(RunService:IsStudio(), "the stand-in store is Studio only")
	local s: T = { entries = {}, failLoad = failLoad == true, writes = 0 }
	if seed then
		for key, value in seed do
			if type(key) == "string" then
				s.entries[key] = HttpService:JSONEncode(value)
			end
		end
	end
	return s
end

local function failing(s: T, why: string): boolean
	if why == "load" then
		return s.failLoad or workspace:GetAttribute("GAME_FailLoad") == true
	elseif why == "save" then
		return workspace:GetAttribute("GAME_FailSave") == true
	end
	return false
end

local function read(s: T, key: string): any
	local text = s.entries[key]
	return if text then HttpService:JSONDecode(text) else nil
end

function DataStandIn.get(s: T, key: string): any
	return read(s, key)
end

function DataStandIn.set(s: T, key: string, value: any)
	s.entries[key] = HttpService:JSONEncode(value)
	s.writes += 1
end

function DataStandIn.remove(s: T, key: string)
	s.entries[key] = nil
end

-- the real UpdateAsync's shape: fn sees a copy of the entry; returning nil writes nothing
function DataStandIn.update(s: T, key: string, fn: (any) -> any, why: string): any
	-- (a moment's wait, as the real call takes: a test sees the same order of things)
	task.wait(0.05)
	if failing(s, why) then
		error(`stand-in store: {why} failed on purpose (the test asked for it)`)
	end
	local new = fn(read(s, key))
	if new ~= nil then
		s.entries[key] = HttpService:JSONEncode(new)
		s.writes += 1
	end
	return new
end

-- every entry, as one JSON object (the QA bridge hands it out, so the next play can be seeded with it)
function DataStandIn.dump(s: T): string
	local out: { [string]: any } = {}
	for key in s.entries do
		out[key] = read(s, key)
	end
	return HttpService:JSONEncode(out)
end

return DataStandIn
