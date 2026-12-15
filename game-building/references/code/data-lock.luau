--!strict
-- EXCERPT, annotated: the save's session lock, from Roll Up Animals' Server/Game/Systems/Data.luau (Mine A Diamond's,
-- finished there). The complete module is starter/src/server/Game/Systems/Data.luau; this is the part that keeps two
-- servers from ever writing the same save. Comments marked ">>" are this excerpt's notes.
-- >> The entry in the DataStore is { data = <the save>, lock = { job, sid, t } }. job is the server (game.JobId), sid
-- >> is this session (a GUID made at load), t is when the lock was last written (os.time()).
-- >> Constants: LOCK_SECONDS = 1800 (a lock older than this is abandoned), AUTOSAVE = 60, LOAD_TRIES = 6,
-- >> RELEASE_TRIES = 4.

-- ================================================================== loading: take the lock or wait for it
local loadKey = key(player) -- (worked out once, here: the session keeps it)
-- >> On 2026-12-05 (Fight for Animals) a Studio test save was written over a real one, because the closing save
-- >> worked the key out again after the player's test-save choice was forgotten. The key is worked out ONCE, here,
-- >> stored in the session (s.key), and every later save writes to exactly that key.
local sid = HttpService:GenerateGUID(false)
for try = 1, LOAD_TRIES do
	local locked = false
	local ok, err = pcall(function()
		ds.update(loadKey, function(old: any)
			old = if type(old) == "table" then old else {}
			local lock = old.lock
			if
				type(lock) == "table"
				and lock.job ~= game.JobId -- >> held by ANOTHER server
				and os.time() - (tonumber(lock.t) or 0) < LOCK_SECONDS -- >> and not abandoned
				-- (the last try takes a lock that will not let go: its server is gone. Only one not written for two
				-- autosaves; a fresher one may be a slow leaving save still trying)
				and (try < LOAD_TRIES or os.time() - (tonumber(lock.t) or 0) < 2 * AUTOSAVE)
			then
				locked = true
				return nil -- >> returning nil from UpdateAsync writes nothing
			end
			old.lock = { job = game.JobId, sid = sid, t = os.time() } -- >> ours now
			data = old.data
			return old
		end, "load")
	end)
	if ok and not locked then
		break
	end
	if not ok then
		if not live then
			memoryOnly = true -- >> Studio without DataStore access: a save in memory, said in one plain line
			break
		end
		warn(`[Data] load try {try} failed for {player.Name}: {err}`)
		if try == LOAD_TRIES then
			-- >> a live server that cannot load a save KICKS. It never starts the player on an empty save, which the
			-- >> next autosave would write over their real one.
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
	task.wait(if locked then 3 else 1.5 * try) -- >> 3 s between tries while locked; a growing wait after an error
end
-- >> Then: a save from a NEWER version (data.v > Data.VERSION) is never written by this older server: the lock is let
-- >> go and the player is kicked with "This game has been updated. Please rejoin to play the new version."
-- >> Otherwise the save is migrated one version at a time, mended from Data.fresh(), and the session is kept with
-- >> key = loadKey and sid = sid.

-- ================================================================== saving: write only while the lock is ours
local saveKey: string = s.key -- >> the key it was LOADED from, never worked out again
local tries = if release then RELEASE_TRIES else 1 -- >> leaving and closing try 4 times; an autosave once
local ok, err, blocked = false, nil :: any, false
for try = 1, tries do
	ok, err = pcall(function()
		ds.update(saveKey, function(old: any)
			old = if type(old) == "table" then old else {}
			local lock = old.lock
			blocked = type(lock) == "table"
				and lock.sid ~= s.sid -- >> someone else's session holds it
				and os.time() - (tonumber(lock.t) or 0) < LOCK_SECONDS
			if blocked then
				return nil -- another server took it: never write over its save
			end
			snapshot.left = os.time() -- >> when they were last here (offline income counts from it)
			old.data = snapshot
			-- >> an autosave refreshes the lock's time; the save on leaving lets it go (nil), so the next server
			-- >> they join loads at once instead of waiting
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
-- >> blocked counts as NOT saved: Data.saveNow returns false, so a purchase's receipt answers NotProcessedYet and
-- >> Roblox sends it again later, rather than calling a grant done that was never written.

-- ================================================================== the only writer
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
	schedule(player) -- >> the player's view (the save without its receipts) is pushed at most every 0.2 s
	Data.changed:fire(player, s.data)
	if not ok then
		error(err, 2)
	end
	return true
end
