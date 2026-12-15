--!strict
-- Analytics: the one module that calls AnalyticsService. Every other system calls this, never the service.
-- (Roll Up Animals' module, with that game's funnels and events taken out; manual 20-testing-and-release.md.)
--
-- What is sent:
--   * Funnels, ten at most (Roblox's limit), each with a fixed list of steps: Roblox's one-time onboarding funnel
--     (ONBOARDING, logged with Analytics.onboarding) and recurring funnels (FUNNELS, logged with Analytics.step). A step
--     is logged by its name; an unknown funnel or step is refused (a warning in Studio), so no name is ever made up at
--     run time.
--   * Economy: one currency, Cash. Every change in cash names its source (SOURCES): a source not in the list is
--     refused. Income paid every second is added up and sent once a minute and as the player leaves.
--   * Custom events from a fixed list (CUSTOM): SessionEnd as the player leaves, with what they did last.
-- Names are fixed words: never a number or a rarity in a funnel's, a step's or an event's name (spell a number out:
-- "Upgrade Two"). Field values are plain words, letters, digits and spaces only (a comma and a slash once blanked a
-- field in Unbox An Animal).
--
-- Who sends nothing: Studio (Roblox drops Studio's events anyway; here nothing is even asked), and the owner's own
-- accounts (Shared/DevAccess.ACCOUNTS, and the place's creator), so the owner's play never shows in the numbers.
-- A test switch (Studio only, during play): Workspace attribute GAME_AnalyticsEcho = true records what WOULD have been
-- sent, read through ServerStorage.GAME_AnalyticsQA:Invoke("log") (also "clear", "count", "funnels"; "leave", name:
-- SessionEnd as if that player left now; "owner", userId: whether live leaves that account out). It never sends.
-- A gateway for what only the screen sees: shop_seen { shop } (a shop window opened), rate-limited.

local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DevAccess = require(Shared:WaitForChild("DevAccess"))
local Actions = require(script.Parent.Actions)
local Data = require(script.Parent.Data)

local Analytics = {}

local studio = RunService:IsStudio()
local CURRENCY = "Cash"
local INCOME_EVERY = 60 -- seconds between the income's batched events
local ECHO_MAX = 400

-- ---------------------------------------------------------------------------------------------------------------
-- the funnels. session: "run" a new traversal each time step 1 is logged (a loop, a shop window); "player" one long
-- traversal for the account (milestones); "visit" one a visit.

type Funnel = { session: string, steps: { string }, at: { [string]: number } }
local FUNNELS: { [string]: Funnel } = {}

local function funnel(name: string, session: string, steps: { string })
	local at: { [string]: number } = {}
	for i, s in steps do
		assert(not string.find(s, "%d"), "a funnel step's name never has a number in it")
		at[s] = i
	end
	FUNNELS[name] = { session = session, steps = steps, at = at }
end

-- the starter's sample funnels (a game writes its own: its core loop, its shops, its milestones)
funnel("Loop", "run", { "Collected", "Bonus", "Upgraded" })
funnel("Shop", "run", { "Window Opened", "Prompt Shown", "Bought" })
funnel("Milestones", "player", { "First Upgrade", "Fifth Upgrade", "Every Upgrade" })

-- Roblox's one-time onboarding funnel (the tenth): the first minute's steps, in order
local ONBOARDING: { string } = { "Joined", "First Collect", "First Upgrade", "Opened Settings" }

-- every source and sink of cash, and Roblox's transaction type for it
local SOURCES: { [string]: { flow: string, kind: string } } = {
	Collect = { flow = "Source", kind = Enum.AnalyticsEconomyTransactionType.Gameplay.Name },
	Income = { flow = "Source", kind = Enum.AnalyticsEconomyTransactionType.Gameplay.Name },
	Upgrade = { flow = "Sink", kind = Enum.AnalyticsEconomyTransactionType.Shop.Name },
	Robux = { flow = "Source", kind = Enum.AnalyticsEconomyTransactionType.IAP.Name },
	Dev = { flow = "Source", kind = "Dev" }, -- (the dev command: Studio and the owner only, who send nothing)
}
local BATCHED: { [string]: boolean } = { Income = true } -- (added up and sent once a minute)

local CUSTOM: { [string]: boolean } = { SessionEnd = true }

-- ---------------------------------------------------------------------------------------------------------------
-- state

type PlayerState = {
	sessions: { [string]: string }, -- funnel -> this traversal's id
	logged: { [string]: { [number]: boolean } }, -- funnel -> steps logged in this traversal
	last: string, -- the last thing they did (SessionEnd)
	income: number, -- batched income not yet sent
}
local states: { [Player]: PlayerState } = {}
local echo: { any } = {}
local sent = 0
local minuteFrom, minuteCount = 0, 0

local function stateOf(player: Player): PlayerState
	local st = states[player]
	if not st then
		st = { sessions = {}, logged = {}, last = "Joined", income = 0 }
		-- (a call after the player left gets a throwaway: kept, it was never cleared again; a server audit's find)
		if player.Parent == Players then
			states[player] = st
		end
	end
	return st
end

-- one of the owner's own accounts (their play never counts)
local function ownerId(userId: number): boolean
	if DevAccess.ACCOUNTS[userId] then
		return true
	end
	return game.CreatorType == Enum.CreatorType.User and userId == game.CreatorId
end

local function owner(player: Player): boolean
	return ownerId(player.UserId)
end

-- may this player's events be sent? Never from Studio, never for the owner's own accounts
local function sends(player: Player): boolean
	if studio or owner(player) then
		return false
	end
	return true
end

-- plain words: letters, digits and spaces, at most 50
local function plain(s: string): string
	local out = (string.gsub(s, "[^%w ]", " "))
	out = (string.gsub(out, "%s+", " "))
	out = (string.gsub(out, "^ ", ""))
	out = (string.gsub(out, " $", ""))
	return string.sub(out, 1, 50)
end

local function fieldsOf(f: { string }?): { [string]: string }?
	if not f then
		return nil
	end
	local keys = {
		Enum.AnalyticsCustomFieldKeys.CustomField01.Name,
		Enum.AnalyticsCustomFieldKeys.CustomField02.Name,
		Enum.AnalyticsCustomFieldKeys.CustomField03.Name,
	}
	local out: { [string]: string } = {}
	for i = 1, 3 do
		local v = f[i]
		if v then
			out[keys[i]] = plain(v)
		end
	end
	return out
end

-- Roblox allows about 120 + 20 a player in the server events a minute for the place; this server keeps well under its
-- share (anything over is dropped, never queued)
local function room(): boolean
	local t = os.clock()
	if t - minuteFrom >= 60 then
		minuteFrom, minuteCount = t, 0
	end
	local cap = 100 + 18 * #Players:GetPlayers()
	if minuteCount >= cap then
		return false
	end
	minuteCount += 1
	return true
end

-- the one place an event leaves (or, with the test switch on, is written down instead)
local function emit(player: Player, what: string, record: { [string]: any }, send: () -> ())
	if studio and workspace:GetAttribute("GAME_AnalyticsEcho") == true then
		record.what = what
		record.player = player.Name
		record.liveWouldSend = not owner(player) -- (what a live server would do for this player)
		record.t = math.floor(os.clock() * 100) / 100
		table.insert(echo, record)
		if #echo > ECHO_MAX then
			table.remove(echo, 1)
		end
	end
	if not sends(player) or not room() then
		return
	end
	local ok, err = pcall(function()
		send()
	end)
	if ok then
		sent += 1
	else
		warn(`[Analytics] {what}: {err}`)
	end
end

local function refuse(why: string)
	if studio then
		warn("[Analytics] refused: " .. why)
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- funnels

-- the traversal id for this funnel; a "run" funnel starts a new one at step 1
local function session(
	player: Player,
	st: PlayerState,
	name: string,
	f: Funnel,
	step: number
): string
	local id = st.sessions[name]
	local fresh = false
	if f.session == "player" then
		id = id or tostring(player.UserId)
	elseif f.session == "visit" then
		id = id or HttpService:GenerateGUID(false)
	elseif step == 1 or not id then
		id, fresh = HttpService:GenerateGUID(false), true
	end
	if fresh or st.sessions[name] ~= id then
		st.logged[name] = {}
	end
	st.sessions[name] = id :: string
	return id :: string
end

-- logs a step of a funnel by its name (a step already logged in this traversal is not sent again)
function Analytics.step(player: Player, name: string, stepName: string, fields: { string }?)
	local f = FUNNELS[name]
	local i = f and f.at[stepName]
	if not f or not i then
		refuse(`no step "{stepName}" in funnel "{name}"`)
		return
	end
	local st = stateOf(player)
	local id = session(player, st, name, f, i)
	local done = st.logged[name] or {}
	st.logged[name] = done
	if done[i] then
		return
	end
	done[i] = true
	st.last = stepName
	local cf = fieldsOf(fields)
	emit(player, "funnel", {
		funnel = name,
		session = id,
		step = i,
		stepName = stepName,
		fields = cf,
	}, function()
		AnalyticsService:LogFunnelStepEvent(player, name, id, i, stepName, cf)
	end)
end

-- Roblox's one-time onboarding funnel (each step once an account: Roblox keeps the first)
function Analytics.onboarding(player: Player, stepName: string)
	local i = table.find(ONBOARDING, stepName)
	if not i then
		refuse(`no onboarding step "{stepName}"`)
		return
	end
	stateOf(player).last = stepName
	emit(player, "onboarding", { step = i, stepName = stepName }, function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, i, stepName)
	end)
end

-- ---------------------------------------------------------------------------------------------------------------
-- cash

local function economy(player: Player, source: string, amount: number, sku: string?)
	local s = SOURCES[source]
	local d = Data.get(player)
	if not s or not d or amount <= 0 then
		return
	end
	local balance = math.floor(d.cash)
	local whole = math.max(1, math.floor(amount + 0.5))
	emit(player, "economy", {
		flow = s.flow,
		source = source,
		amount = whole,
		balance = balance,
		kind = s.kind,
	}, function()
		AnalyticsService:LogEconomyEvent(
			player,
			if s.flow == "Source"
				then Enum.AnalyticsEconomyFlowType.Source
				else Enum.AnalyticsEconomyFlowType.Sink,
			CURRENCY,
			whole,
			balance,
			s.kind,
			sku or source
		)
	end)
end

-- a change in cash, after it was made: `amount` is how much (always positive), `source` names where it came from or
-- went (SOURCES). A BATCHED source is added up and sent once a minute.
function Analytics.cash(player: Player, amount: number, source: string)
	local s = SOURCES[source]
	if not s then
		refuse(`no cash source "{source}"`)
		return
	end
	if amount ~= amount or amount <= 0 then
		return
	end
	local st = stateOf(player)
	if BATCHED[source] then
		st.income += amount
		return
	end
	st.last = source
	economy(player, source, amount)
end

local function flushIncome(player: Player)
	local st = states[player]
	if st and st.income >= 1 then
		local amount = st.income
		st.income = 0
		economy(player, "Income", amount)
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- custom events

function Analytics.event(player: Player, name: string, value: number?, fields: { string }?)
	if not CUSTOM[name] then
		refuse(`no custom event "{name}"`)
		return
	end
	local cf = fieldsOf(fields)
	emit(player, "custom", { name = name, value = value, fields = cf }, function()
		AnalyticsService:LogCustomEvent(player, name, value, cf)
	end)
end

local function sessionEnd(player: Player, d: Data.Save)
	local st = stateOf(player)
	Analytics.event(player, "SessionEnd", math.floor(d.upgrades), { st.last })
end

-- ---------------------------------------------------------------------------------------------------------------

local function qa()
	local fn = Instance.new("BindableFunction")
	fn.Name = "GAME_AnalyticsQA"
	fn.OnInvoke = function(cmd: any, a: any): any
		if cmd == "log" then
			return HttpService:JSONEncode(echo)
		elseif cmd == "clear" then
			table.clear(echo)
			return "cleared"
		elseif cmd == "count" then
			return sent
		elseif cmd == "funnels" then
			local out = {}
			for name, f in FUNNELS do
				out[name] = f.steps
			end
			return HttpService:JSONEncode(out)
		elseif cmd == "leave" then
			-- what SessionEnd would carry if that player left now (they stay)
			local p = if type(a) == "string" then Players:FindFirstChild(a) else nil
			if not (p and p:IsA("Player")) then
				return "no"
			end
			local d = Data.get(p)
			if not d then
				return "no"
			end
			flushIncome(p)
			sessionEnd(p, d)
			return "logged"
		elseif cmd == "owner" then
			-- whether a live server leaves that account out (the owner's accounts send nothing)
			return if type(a) == "number" then ownerId(a) else "no"
		end
		return "unknown"
	end
	fn.Parent = ServerStorage
end

function Analytics.start()
	if studio then
		qa()
	end
	-- (the screen's one gateway: a shop window opened; the server starts that window's traversal)
	local SHOPS = { Upgrades = true, Shop = true }
	Actions.on("shop_seen", function(player, msg)
		local shop = msg.shop
		if type(shop) ~= "string" or not SHOPS[shop] then
			return
		end
		Analytics.step(player, "Shop", "Window Opened", { shop })
	end, 1, 3)
	Data.loaded:connect(function(player, _d)
		stateOf(player)
		Analytics.onboarding(player, "Joined")
	end)
	Data.leaving:connect(function(player, d)
		flushIncome(player)
		sessionEnd(player, d)
		states[player] = nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		task.defer(function()
			states[player] = nil
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(INCOME_EVERY)
			for player in states do
				flushIncome(player)
			end
		end
	end)
end

return Analytics
