--!strict
-- Actions: the one door every player request comes in by (the Action remote: { kind = "...", ... }). Each system
-- registers its kinds with Actions.on(kind, handler); a request is dropped if its kind is unknown, its payload is not
-- a table, or the player sends too many (a token bucket a player, and one a kind). Handlers check everything else:
-- the client is never trusted with money, rolls, rewards or damage (manual 05). Roll Up Animals' module, as it is.
--   Actions.on(kind, fn(player, msg), rate?, burst?)   Actions.tell(player, kind, extra?)   Actions.tellAll(kind, extra?, except?)
--   Actions.toast(player, text, color?)
-- The defaults are 4 requests a second after a burst of 8, a kind; every kind also shares one bucket of 30 a second
-- (burst 60) a player.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local TokenBucket = require(ReplicatedStorage.Shared.TokenBucket)
local Remotes = require(script.Parent.Remotes)

local Actions = {}

type Handler = (player: Player, msg: { [string]: any }) -> ()
local handlers: { [string]: { fn: Handler, rate: number, burst: number } } = {}
local buckets: { [Player]: { [string]: TokenBucket.Bucket } } = {}

-- Registers a request kind. rate: requests a second allowed after the first `burst`.
function Actions.on(kind: string, fn: Handler, rate: number?, burst: number?)
	handlers[kind] = { fn = fn, rate = rate or 4, burst = burst or 8 }
end

local function allowed(player: Player, kind: string): boolean
	local h = handlers[kind]
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local now = os.clock()
	local all = mine["*"]
	if not all then
		all = TokenBucket.new(30, 60, now)
		mine["*"] = all
	end
	local b = mine[kind]
	if not b then
		b = TokenBucket.new(h.rate, h.burst, now)
		mine[kind] = b
	end
	return TokenBucket.take(all, now) and TokenBucket.take(b, now)
end

function Actions.start()
	local function receive(player: Player, msg: any)
		if type(msg) ~= "table" or type(msg.kind) ~= "string" then
			return
		end
		if player.Parent ~= Players then
			return -- (gone: a late request would make tables for them that nothing clears)
		end
		local h = handlers[msg.kind]
		if not h or not allowed(player, msg.kind) then
			return
		end
		local ok, err = pcall(function()
			h.fn(player, msg)
		end)
		if not ok then
			warn(`[Actions] {msg.kind} from {player.Name}: {err}`)
		end
	end
	Remotes.Action.OnServerEvent:Connect(receive)
	-- (QA, Studio only) A request as if this player's screen had sent it, for a test that drives the SERVER with
	-- several players : ServerStorage.GAME_ActionAs:Fire(player, { kind = ... }).
	-- Through the same checks as the real door. Never made in a live server; ServerStorage reaches no client.
	if RunService:IsStudio() then
		local as = Instance.new("BindableEvent")
		as.Name = "GAME_ActionAs"
		as.Event:Connect(function(player: any, msg: any)
			if typeof(player) == "Instance" and player:IsA("Player") then
				receive(player, msg)
			end
		end)
		as.Parent = ServerStorage
	end
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

-- A message to one player's screen.
function Actions.tell(player: Player, kind: string, extra: { [string]: any }?)
	local msg: { [string]: any } = { kind = kind }
	if extra then
		for k, v in extra do
			msg[k] = v
		end
	end
	Remotes.GameEvent:FireClient(player, msg)
end

-- The same message to every screen in this server but one (except nil: all of them). Never another server's: nothing
-- a player does or wins is told to other servers.
function Actions.tellAll(kind: string, extra: { [string]: any }?, except: Player?)
	local msg: { [string]: any } = { kind = kind }
	if extra then
		for k, v in extra do
			msg[k] = v
		end
	end
	for _, p in Players:GetPlayers() do
		if p ~= except then
			Remotes.GameEvent:FireClient(p, msg)
		end
	end
end

-- A toast on one player's screen (big words, no box).
function Actions.toast(player: Player, text: string, color: string?)
	Actions.tell(player, "toast", { text = text, color = color })
end

return Actions
