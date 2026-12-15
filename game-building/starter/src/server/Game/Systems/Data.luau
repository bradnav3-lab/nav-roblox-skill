--!strict
-- Data: every player's save. Copied from Roll Up Animals (which took it from Mine A Diamond) with that game's own
-- fields taken out. One DataStore entry a player, session-locked so two servers never write the same save (a lock
-- older than LOCK_SECONDS counts as abandoned), autosaved every minute, saved and released on leaving (tried
-- RELEASE_TRIES times) and on shutdown. Every change goes through Data.update, the only writer, which marks the save
-- dirty and pushes the player's view (everything but the receipts) to their screen at most every PUSH seconds.
--
-- The save's shape is Shared/SaveTypes. It carries a schema version (Data.VERSION); an older save is brought up to
-- date as it loads by MIGRATIONS, one version at a time, and anything missing or broken is mended from a fresh save.
-- A save from a newer version (it reached an old server after an update) is never written by this server: the
-- player is told to rejoin, and the lock is let go.
--
-- Where it is kept:
--   * a live server: the DataStore. A save that will not load after its tries kicks the player with a message, and
--     nothing is ever written for them: never an empty save over a real one.
--   * Studio, a play started with test arguments { standIn = ... }: the stand-in store (DataStandIn), under the
--     live server's rules (a failed load kicks), for testing saves without the real store.
--   * any other Studio play: the DataStore if Studio may reach it, else a save in memory (one plain line, no
--     warning). Studio has no DataStore access until "Enable Studio Access to API Services" is turned on.
-- To add a field: Shared/SaveTypes, Data.fresh, mend (its bounds), and a MIGRATIONS step only if an old field
-- changes meaning. Bump Data.VERSION when you add a step. (manual 05-saves-remotes-security.md)

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(Shared:WaitForChild("Signal"))
local SaveTypes = require(Shared:WaitForChild("SaveTypes"))
local Remotes = require(script.Parent.Remotes)
local DataStandIn = require(script.Parent.DataStandIn)

export type Save = SaveTypes.Save

local Data = {}

Data.VERSION = 1
local STORE_NAME = "MyGame_Save_1" -- (this game's own name: never another game's, and never changed once live)
local LOCK_SECONDS = 1800
local AUTOSAVE = 60
local PUSH = 0.2
local LOAD_TRIES = 6
local RELEASE_TRIES = 4 -- (a leaving or closing save: the last chance to keep what was done since the last autosave)
local RECEIPTS_KEPT = 200 -- (Robux receipts remembered: Game/Systems/Robux)
local KICK_WORDS = "Your save could not load right now. Please rejoin in a moment."
local NEWER_WORDS = "This game has been updated. Please rejoin to play the new version."

local studio = RunService:IsStudio()

Data.loaded = Signal.new() :: Signal.Signal<Player, Save>
Data.changed = Signal.new() :: Signal.Signal<Player, Save>
-- (a player is leaving: fired before their last save is written, while Data.get still answers)
Data.leaving = Signal.new() :: Signal.Signal<Player, Save>

-- the store as Data uses it: the real DataStore, or the Studio stand-in, behind the same four calls
type Store = {
	get: (key: string) -> any,
	set: (key: string, value: any) -> (),
	update: (key: string, fn: (any) -> any, why: string) -> any,
	remove: (key: string) -> (),
	real: DataStore?, -- (the real one's older versions, for Data.rewind)
	standIn: DataStandIn.T?,
}

type Session = {
	data: Save,
	dirty: boolean,
	saving: boolean,
	memoryOnly: boolean,
	pushAt: number?,
	left: boolean,
	key: string, -- the DataStore key it was loaded from: every write goes back there
	released: boolean, -- written for the last time (the lock let go): nothing writes it again
	away: number, -- seconds since this save was last written, measured as it loaded (0 for a new one)
	sid: string, -- this session's own id, in the lock: a lock with another id is another session's
	counted: number, -- (os.clock) play time up to here is in data.played
	loadedAt: number, -- (os.clock) when it loaded
}
local sessions: { [Player]: Session } = {}
-- (user ids whose leaving save is still being written here: the same player back on this server waits for it, so
-- they never load the older copy)
local releasing: { [number]: number } = {}
local store: Store? = nil
local storeFailed = false
local live = not studio -- (the live server's rules: a failed load kicks)
local standInMode = false

-- Run on a save just before every write of it (the autosave, a purchase, leaving, shutdown): what must be exact in
-- the store at that moment and is otherwise only written now and then (the playtime clock).
local saveHooks: { (Player, Save) -> () } = {}
function Data.onSave(fn: (Player, Save) -> ())
	table.insert(saveHooks, fn)
end

-- Adds to what a player's screen is sent with their save: things of this visit that are not in the save (the
-- server's clock, the income a second).
local viewHooks: { (Player, Save, { [string]: any }) -> () } = {}
function Data.onView(fn: (Player, Save, { [string]: any }) -> ())
	table.insert(viewHooks, fn)
end

-- A new save (Shared/SaveTypes says what each field is).
function Data.fresh(): Save
	return {
		v = Data.VERSION,
		cash = 0,
		earned = 0,
		upgrades = 1,
		stats = { collects = 0, bonuses = 0 },
		passes = {},
		settings = {},
		played = 0,
		receipts = {},
		left = nil,
		born = os.time(),
	}
end

-- One step up from each old version. A step changes only what changed its meaning; a field that is simply new is
-- filled from Data.fresh by mend() afterwards. Example, the day a version 2 renames "gold" to "cash":
--   [1] = function(d: any) d.cash = tonumber(d.gold) or 0; d.gold = nil end,
-- and Data.VERSION becomes 2. Never edit a step that has shipped: add the next one.
local MIGRATIONS: { [number]: (any) -> () } = {}

local function number(v: any, default: number, lo: number, hi: number): number
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
		return default
	end
	return math.clamp(v, lo, hi)
end

local function whole(v: any, default: number, lo: number, hi: number): number
	return math.floor(number(v, default, lo, hi))
end

-- every field there and of its kind (a hand-edited or damaged save never breaks a system that reads it)
local function mend(d: any): Save
	local fresh = Data.fresh() :: any
	for k, v in fresh do
		if d[k] == nil or type(d[k]) ~= type(v) then
			d[k] = v
		end
	end
	local MAX = 1e30
	d.cash = number(d.cash, 0, 0, MAX)
	d.earned = number(d.earned, 0, 0, MAX)
	d.upgrades = whole(d.upgrades, 1, 1, 1000)
	for k, v in fresh.stats do
		d.stats[k] = number(d.stats[k], v, 0, MAX)
	end
	d.played = number(d.played, 0, 0, MAX)
	d.born = whole(d.born, os.time(), 0, 1e12)
	-- passes owned: short string keys, true only
	local passes: { [string]: boolean } = {}
	for k, v in d.passes do
		if type(k) == "string" and #k <= 32 and v == true then
			passes[k] = true
		end
	end
	d.passes = passes
	-- what Robux bought: a receipt kept is its PurchaseId and when; the oldest go once there are more than
	-- RECEIPTS_KEPT (Roblox stops sending a receipt again long before)
	local kept: { { id: string, at: number } } = {}
	for k, v in d.receipts do
		if type(k) == "string" and #k <= 64 then
			table.insert(kept, { id = k, at = if type(v) == "number" and v == v then v else 0 })
		end
	end
	table.sort(kept, function(a, b)
		return a.at > b.at
	end)
	local receipts: { [string]: number } = {}
	for i = 1, math.min(#kept, RECEIPTS_KEPT) do
		receipts[kept[i].id] = kept[i].at
	end
	d.receipts = receipts
	return d :: Save
end

-- Brings a save up to date, whatever it is. A save from a newer version keeps its number.
local function migrate(raw: any): Save
	if type(raw) ~= "table" then
		return Data.fresh()
	end
	local v = whole(raw.v, 1, 1, 1e6)
	while v < Data.VERSION do
		local step = MIGRATIONS[v]
		if step then
			step(raw)
		end
		v += 1
	end
	local d = mend(raw)
	d.v = math.max(v, Data.VERSION)
	return d
end
Data.migrate = migrate -- (QA: the migration check runs it on an old save)

-- (QA, Studio only) Another save for the same account: the dev command "profile <name>" writes which one a Studio
-- playtest loads (the key prof_<userId>), so a tester can be a brand new player (the tutorial) without touching their
-- real save. "main", or none, is the real one. A live server never reads it, nor does a stand-in play.
local profiles: { [Player]: string } = {}

local function key(player: Player): string
	local profile = profiles[player]
	if profile and profile ~= "" and profile ~= "main" then
		return "p_" .. player.UserId .. "_" .. profile
	end
	return "p_" .. player.UserId
end

-- Is this error Studio saying it may not reach the DataStore (Game Settings > Security > "Enable Studio Access to API
-- Services" is off)?
local function studioBlocked(err: any): boolean
	local text = tostring(err)
	return studio
		and (
			string.find(text, "Studio access", 1, true) ~= nil
			or string.find(text, "API access", 1, true) ~= nil
		)
end

local function realStore(ds: DataStore): Store
	return {
		get = function(k: string): any
			return ds:GetAsync(k)
		end,
		set = function(k: string, v: any)
			ds:SetAsync(k, v)
		end,
		update = function(k: string, fn: (any) -> any, _why: string): any
			return ds:UpdateAsync(k, function(old: any)
				return fn(old)
			end)
		end,
		remove = function(k: string)
			ds:RemoveAsync(k)
		end,
		real = ds,
		standIn = nil,
	}
end

local function standInStore(s: DataStandIn.T): Store
	return {
		get = function(k: string): any
			return DataStandIn.get(s, k)
		end,
		set = function(k: string, v: any)
			DataStandIn.set(s, k, v)
		end,
		update = function(k: string, fn: (any) -> any, why: string): any
			return DataStandIn.update(s, k, fn, why)
		end,
		remove = function(k: string)
			DataStandIn.remove(s, k)
		end,
		real = nil,
		standIn = s,
	}
end

local function getStore(): Store?
	if storeFailed then
		return nil
	end
	if store then
		return store
	end
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		local made = realStore(s)
		store = made
		return made
	end
	storeFailed = true
	warn("[Data] no DataStore (" .. tostring(s) .. ")")
	return nil
end

-- What the player's own screen sees.
function Data.view(player: Player): { [string]: any }?
	local s = sessions[player]
	if not s then
		return nil
	end
	local out = table.clone(s.data :: any) :: { [string]: any }
	out.receipts = nil
	out.serverNow = workspace:GetServerTimeNow()
	for _, fn in viewHooks do
		fn(player, s.data, out)
	end
	return out
end

local function push(player: Player)
	local s = sessions[player]
	if not s or s.left then
		return
	end
	s.pushAt = nil
	local view = Data.view(player)
	if view then
		Remotes.State:FireClient(player, view)
	end
end

local function schedule(player: Player)
	local s = sessions[player]
	if not s or s.pushAt then
		return
	end
	s.pushAt = os.clock() + PUSH
	task.delay(PUSH, push, player)
end

function Data.get(player: Player): Save?
	local s = sessions[player]
	return s and s.data
end

-- the play time since this session loaded or was last counted, added to the save's `played`
local function count(s: Session)
	local c = os.clock()
	s.data.played += math.max(0, c - s.counted)
	s.counted = c
end

-- Seconds this player has played, to the moment (the save's `played` plus this session's time not yet counted), or
-- nil with no save loaded.
function Data.playedNow(player: Player): number?
	local s = sessions[player]
	if not s then
		return nil
	end
	return s.data.played + math.max(0, os.clock() - s.counted)
end

-- How long this player had been away when their save loaded, in seconds (0: a new save, or no save yet).
function Data.away(player: Player): number
	local s = sessions[player]
	return if s then s.away else 0
end

-- Waits for a player's save (nil if they left first).
function Data.wait(player: Player): Save?
	while player.Parent == Players and not sessions[player] do
		task.wait(0.1)
	end
	local s = sessions[player]
	return s and s.data
end

-- Changes a save: fn edits the data in place. The only way a save is changed. Marks it dirty, pushes the view,
-- fires Data.changed. Returns whether there was a save to change.
function Data.update(player: Player, fn: (Save) -> ()): boolean
	local s = sessions[player]
	if not s or s.released then
		return false
	end
	-- (an edit that fails part way has still changed the save: it is marked to be written all the same, and the
	-- error goes on to the caller)
	local data = s.data
	local ok, err = pcall(function()
		fn(data)
	end)
	s.dirty = true
	schedule(player)
	Data.changed:fire(player, s.data)
	if not ok then
		error(err, 2)
	end
	return true
end

-- The view now (a window that must show a change at once, a purchase).
function Data.pushNow(player: Player)
	push(player)
end

local function save(player: Player, release: boolean, why: string): boolean
	local s = sessions[player]
	if not s or s.memoryOnly then
		return true
	end
	local ds = getStore()
	if not ds then
		return false
	end
	if s.saving then
		-- one write at a time; a release waits for the write in flight
		while s.saving do
			task.wait(0.1)
		end
	end
	if s.released then
		-- written and let go already (the leaving save and the closing save both ask). (A server audit found:) A change made
		-- after that write (a receipt granted while the player left) was not saved: say so, so it is asked again
		return not s.dirty
	end
	if s.left and not release then
		return false -- (an autosave that waited on a leaving save's tries: it must never take the lock back)
	end
	s.saving = true
	for _, fn in saveHooks do
		local hookOk, hookErr = pcall(fn :: any, player, s.data)
		if not hookOk then
			warn(`[Data] a save hook failed for {player.Name}: {hookErr}`)
		end
	end
	local snapshot = s.data
	-- (clean from here: a change made while the write is on its way marks it again; a failed write puts it back)
	s.dirty = false
	-- The key this save was LOADED from, never worked out again: on 2026-12-05 a Studio test save was written over
	-- the real one, because the closing save waited for the leaving save, which then forgot which test save the
	-- player was on, and the key worked out afterwards was the real save's.
	local saveKey: string = s.key
	-- A leaving or closing save tries again (after it the session is gone, and with it everything since the last
	-- autosave); an autosave does not need to: the next one, a minute later, is its second try.
	local tries = if release then RELEASE_TRIES else 1
	local ok, err, blocked = false, nil :: any, false
	for try = 1, tries do
		ok, err = pcall(function()
			ds.update(saveKey, function(old: any)
				old = if type(old) == "table" then old else {}
				local lock = old.lock
				blocked = type(lock) == "table"
					and lock.sid ~= s.sid
					and os.time() - (tonumber(lock.t) or 0) < LOCK_SECONDS
				if blocked then
					return nil -- another server took it: never write over its save
				end
				snapshot.left = os.time() -- (when they were last here: the OFFLINE CASH pass counts from it)
				old.data = snapshot
				old.lock = if release then nil else { job = game.JobId, sid = s.sid, t = os.time() }
				return old
			end, "save")
		end)
		if ok or try == tries then
			break
		end
		warn(`[Data] save try {try} failed for {player.Name}: {err}`)
		task.wait(1.5 * try)
	end
	s.saving = false
	if ok and blocked then
		-- They joined another server before this one let go, and it holds their save now: its copy is the newer one,
		-- so this one is never written over it. Not a success (a purchase's receipt must not say done on it).
		warn(`[Data] {player.Name}'s save was not written: another server holds it`)
		if release then
			s.released = true
		else
			s.dirty = true
		end
		return false
	end
	if ok then
		if release then
			s.released = true
		end
		if standInMode then
			-- (the stand-in's record in the output, which outlives the play: a closing save shows here after Stop)
			print(
				`[Data] stand-in: {player.Name}'s save written ({why}{if release
					then ", released"
					else ""}): cash {math.floor(snapshot.cash)}, upgrades {snapshot.upgrades}`
			)
		end
	else
		s.dirty = true
		warn(`[Data] save failed for {player.Name} ({why}): {err}`)
	end
	return ok
end

-- Writes the save now (a pop, a purchase: the save before it is shown or the receipt says done). Returns whether it
-- was written.
function Data.saveNow(player: Player): boolean
	return save(player, false, "now")
end

local function kick(player: Player, why: string)
	warn(`[Data] {player.Name}: {why}; kicked rather than risk their save`)
	player:Kick(KICK_WORDS)
end

local function load(player: Player)
	local ds = getStore()
	local data: any = nil
	local memoryOnly = false
	if not ds then
		if live then
			kick(player, "no store")
			return
		end
		memoryOnly = true
	end
	if ds and studio and not standInMode then
		local ok, name = pcall(function()
			return (ds :: Store).get("prof_" .. player.UserId)
		end)
		if not ok and studioBlocked(name) then
			-- (Studio without API access: the save lives in memory, said once below, and the store is not asked
			-- again this session, so the output holds one line of Roblox's, not three)
			storeFailed = true
			ds = nil
			memoryOnly = true
		end
		if ok and type(name) == "string" and name ~= "" and name ~= "main" then
			profiles[player] = name
			player:SetAttribute("GAME_Profile", name)
			print(
				`[Data] {player.Name}: the test save "{name}" (the dev command "profile main" goes back to the real one)`
			)
		end
	end
	local loadKey = key(player) -- (worked out once, here: the session keeps it)
	local sid = HttpService:GenerateGUID(false)
	-- (the same player back on this server: their leaving save goes first, so what loads is the newest copy)
	local waitFrom = os.clock()
	while (releasing[player.UserId] or 0) > 0 and os.clock() - waitFrom < 30 do
		if player.Parent ~= Players then
			return
		end
		task.wait(0.1)
	end
	if ds then
		for try = 1, LOAD_TRIES do
			local locked = false
			local ok, err = pcall(function()
				(ds :: Store).update(loadKey, function(old: any)
					old = if type(old) == "table" then old else {}
					local lock = old.lock
					if
						type(lock) == "table"
						and lock.job ~= game.JobId
						and os.time() - (tonumber(lock.t) or 0) < LOCK_SECONDS
						-- (the last try takes a lock that will not let go: its server is gone. A server audit: only one
						-- not written for two autosaves; a fresher one may be a slow leaving save still trying)
						and (try < LOAD_TRIES or os.time() - (tonumber(lock.t) or 0) < 2 * AUTOSAVE)
					then
						locked = true
						return nil
					end
					old.lock = { job = game.JobId, sid = sid, t = os.time() }
					data = old.data
					return old
				end, "load")
			end)
			if ok and not locked then
				break
			end
			if not ok then
				if not live then
					-- (a Studio playtest: the in-memory save is said below, in one plain line)
					memoryOnly = true
					break
				end
				warn(`[Data] load try {try} failed for {player.Name}: {err}`)
				if try == LOAD_TRIES then
					kick(player, `the save did not load after {LOAD_TRIES} tries`)
					return
				end
			elseif locked then
				print(`[Data] {player.Name}'s save is held by another server; waiting (try {try})`)
				if try == LOAD_TRIES then
					kick(player, "your save is still open on another server: rejoin in a minute")
					return
				end
			end
			if player.Parent ~= Players then
				return
			end
			task.wait(if locked then 3 else 1.5 * try)
		end
	end
	-- (the lock this load took is let go, the save untouched)
	local function unlock()
		if ds and not memoryOnly then
			pcall(function()
				(ds :: Store).update(loadKey, function(old: any)
					if
						type(old) == "table"
						and type(old.lock) == "table"
						and old.lock.sid == sid
					then
						old.lock = nil
						return old
					end
					return nil
				end, "unlock")
			end)
		end
	end
	if player.Parent ~= Players then
		-- they left while the save was on its way: the lock taken for them is let go, so the server they join next
		-- does not wait on it (it used to stand for LOCK_SECONDS)
		unlock()
		return
	end
	if type(data) == "table" and (tonumber(data.v) or 0) > Data.VERSION then
		-- a save from a newer version of the game: this server would drop what it does not know, so it never writes
		-- it
		unlock()
		if live then
			warn(
				`[Data] {player.Name}: their save is version {data.v}, this server knows {Data.VERSION}`
			)
			player:Kick(NEWER_WORDS)
			return
		end
		memoryOnly = true
	end
	local away = 0
	if type(data) == "table" and tonumber(data.left) then
		away = math.max(0, os.time() - (tonumber(data.left) :: number))
	end
	local migrated, result = pcall(migrate, data or Data.fresh())
	if not migrated then
		-- (a save the migration cannot read: never written over, and on a live server the player is kicked)
		warn(`[Data] {player.Name}: the save could not be brought up to date: {result}`)
		unlock()
		if live then
			kick(player, "the save could not be brought up to date")
			return
		end
		memoryOnly = true
		result = Data.fresh()
	end
	local d: Save = result
	sessions[player] = {
		data = d,
		dirty = data == nil,
		saving = false,
		memoryOnly = memoryOnly,
		pushAt = nil,
		left = false,
		key = loadKey, -- where it came from is where it goes back to (see save)
		released = false,
		away = away,
		sid = sid,
		counted = os.clock(),
		loadedAt = os.clock(),
	}
	if memoryOnly and studio then
		print(
			`[Data] {player.Name}: in-memory save (Studio without API access, or the store failed)`
		)
	elseif standInMode then
		print(
			`[Data] stand-in: {player.Name}'s save loaded from {loadKey} ({if data
				then "found"
				else "new"}, version {d.v})`
		)
	end
	push(player)
	Data.loaded:fire(player, d)
end

local function leave(player: Player)
	local s = sessions[player]
	if not s then
		profiles[player] = nil
		return
	end
	s.left = true
	count(s)
	Data.leaving:fire(player, s.data)
	local uid = player.UserId
	releasing[uid] = (releasing[uid] or 0) + 1
	save(player, true, "leaving")
	releasing[uid] = (releasing[uid] or 1) - 1
	if releasing[uid] <= 0 then
		releasing[uid] = nil
	end
	sessions[player] = nil
	profiles[player] = nil
end

-- The server is closing: every save written and let go, waiting up to 25 seconds (Roblox gives 30).
local function closeAll(): number
	local waiting, n = 0, 0
	for player, s in sessions do
		waiting += 1
		n += 1
		count(s)
		task.spawn(function()
			save(player, true, "closing")
			waiting -= 1
		end)
	end
	local t0 = os.clock()
	while waiting > 0 and os.clock() - t0 < 25 do
		task.wait(0.1)
	end
	return n
end

-- (QA, Studio only) Which save the next Studio playtest loads for this player: "main" is the real one, any other name
-- a test save of its own (made new the first time); wipe: that test save starts over. Never the real save.
function Data.setProfile(player: Player, name: string, wipe: boolean?): string
	if not studio then
		return "Studio only"
	end
	local ds = getStore()
	if not ds or standInMode then
		return "no DataStore here"
	end
	name = string.lower((string.gsub(name, "[^%w]", "")))
	if name == "" then
		name = "main"
	end
	local ok, err = pcall(function()
		(ds :: Store).set("prof_" .. player.UserId, name)
		if wipe and name ~= "main" then
			(ds :: Store).remove("p_" .. player.UserId .. "_" .. name)
		end
	end)
	if not ok then
		return "could not set it: " .. tostring(err)
	end
	return if name == "main"
		then "the real save from the next Play on (stop and press Play)"
		else `the test save "{name}"{if wipe then " (new)" else ""} from the next Play on (stop and press Play)`
end

function Data.profile(player: Player): string
	return profiles[player] or "main"
end

-- Wipes a save back to a fresh one (the dev menu).
function Data.reset(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	local settings = s.data.settings
	s.data = Data.fresh()
	s.data.settings = settings
	s.dirty = true
	push(player)
	Data.changed:fire(player, s.data)
end

-- (QA) Puts back the save as the DataStore held it at least `minutes` ago, in place of this session's: undoes what a
-- test changed (win rewards, a rebirth) when its numbers were not written down first. The store keeps its own older
-- versions; this takes the newest one that old. Returns when that version was written, or nil if there is none.
function Data.rewind(player: Player, minutes: number): string?
	local s = sessions[player]
	local st = getStore()
	local ds = st and st.real
	if not (s and ds) then
		return nil
	end
	local before = DateTime.now().UnixTimestampMillis - math.floor(math.max(0, minutes) * 60000)
	local ok, found = pcall(function(): any
		local pages = (ds :: DataStore):ListVersionsAsync(
			s.key,
			Enum.SortDirection.Descending,
			nil,
			before,
			1
		)
		local info = pages:GetCurrentPage()[1]
		if not info then
			return nil
		end
		local value = (ds :: DataStore):GetVersionAsync(s.key, info.Version)
		return { value = value, at = info.CreatedTime }
	end)
	if not ok or type(found) ~= "table" then
		return nil
	end
	local value = found.value
	if type(value) ~= "table" or type(value.data) ~= "table" then
		return nil
	end
	s.data = migrate(value.data)
	s.dirty = true
	push(player)
	Data.changed:fire(player, s.data)
	return DateTime.fromUnixTimestampMillis(found.at):ToIsoDate()
end

-- (Studio only) a play started with test arguments { standIn = { store = {...}, failLoad = true } } uses the
-- stand-in store under the live rules
local function useStandIn()
	if not studio then
		return
	end
	local ok, args = pcall(function(): any
		return game:GetService("StudioTestService"):GetTestArgs()
	end)
	if not ok or type(args) ~= "table" or type(args.standIn) ~= "table" then
		return
	end
	local seed = args.standIn.store
	local s =
		DataStandIn.new(if type(seed) == "table" then seed else nil, args.standIn.failLoad == true)
	store = standInStore(s)
	standInMode = true
	live = true
	local n = 0
	for _ in s.entries do
		n += 1
	end
	print(
		`[Data] stand-in store: {n} entries seeded{if s.failLoad then ", every load fails" else ""} (live rules)`
	)
end

-- (QA, Studio only) ServerStorage.GAME_DataQA:Invoke(cmd, ...):
--   "store"                  the stand-in's every entry, as JSON ("none" without one)
--   "save", name             that player's save as the session holds it, as JSON
--   "close"                  what the server does as it closes (every save written and let go), now
--   "lock", name             another server's lock written into that player's entry (the stand-in only)
--   "migrate", json          a save run through the migration, as JSON
--   "set", name, json        fields of that player's save set through Data.update (a test's starting point)
--   "key", name              the key that player's save was loaded from
--   "played", name           the save's played, played to the moment, and this session's seconds since it loaded
local function qa()
	local fn = Instance.new("BindableFunction")
	fn.Name = "GAME_DataQA"
	fn.OnInvoke = function(cmd: any, a: any, b: any): any
		local function who(name: any): Player?
			local p = if type(name) == "string" then Players:FindFirstChild(name) else nil
			return if p and p:IsA("Player") then p else nil
		end
		if cmd == "store" then
			local st = store
			return if st and st.standIn then DataStandIn.dump(st.standIn) else "none"
		elseif cmd == "save" then
			local p = who(a)
			local s = p and sessions[p]
			return if s then HttpService:JSONEncode(s.data) else "none"
		elseif cmd == "close" then
			return closeAll()
		elseif cmd == "lock" then
			local p = who(a)
			local st = store
			local s = p and sessions[p]
			if not (st and st.standIn and s) then
				return "no"
			end
			local entry = DataStandIn.get(st.standIn, s.key) or {}
			entry.lock = { job = "another-server", t = os.time() }
			DataStandIn.set(st.standIn, s.key, entry)
			return "locked"
		elseif cmd == "migrate" then
			return HttpService:JSONEncode(migrate(HttpService:JSONDecode(a)))
		elseif cmd == "set" then
			local p = who(a)
			local fields = HttpService:JSONDecode(b)
			if not p or type(fields) ~= "table" then
				return "no"
			end
			local done = Data.update(p, function(d)
				for k, v in fields do
					(d :: any)[k] = v
				end
				mend(d)
			end)
			return if done then "set" else "no save"
		elseif cmd == "key" then
			local p = who(a)
			local s = p and sessions[p]
			return if s then s.key else "none"
		elseif cmd == "played" then
			local p = who(a)
			local s = p and sessions[p]
			if not p or not s then
				return "none"
			end
			return HttpService:JSONEncode({
				played = s.data.played,
				now = Data.playedNow(p),
				uncounted = os.clock() - s.counted,
				loadedFor = os.clock() - s.loadedAt,
			})
		end
		return "unknown"
	end
	fn.Parent = ServerStorage
end

function Data.start()
	useStandIn()
	if studio then
		qa()
	end
	Players.PlayerAdded:Connect(function(player)
		task.spawn(load, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(leave)
	-- the play clock and autosave
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for player, s in sessions do
				-- (only the time since this session loaded or was last counted: one that loaded seconds ago gets
				-- seconds)
				count(s)
				if s.dirty then
					task.spawn(save, player, false, "autosave")
				end
			end
		end
	end)
	game:BindToClose(function()
		local n = closeAll()
		if standInMode then
			print(`[Data] stand-in: the server closed with {n} saves to write`)
		end
	end)
end

return Data
