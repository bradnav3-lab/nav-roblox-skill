--!strict
-- EXCERPT, annotated: a server system with a typed, rate-limited request, from Roll Up Animals' full source
-- (Server/Game/Systems/Actions.luau, the one door, and Server/Game/Systems/Shop.luau, the SELL shop). Not a module
-- to require: read it beside starter/src/server/Game/Systems/Actions.luau and Upgrades.luau, which are the same
-- pattern, complete. Comments marked ">>" are this excerpt's notes; the rest are the game's own.

-- ================================================================== 1. The door (Actions.luau)
-- >> Every client request in the game arrives on ONE RemoteEvent, "Action", as { kind = "...", ... }. A system never
-- >> makes its own remote: it registers a kind. The door checks four things before any system's code runs.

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
	-- >> two buckets: one for everything this player sends (30 a second after a burst of 60) ...
	local all = mine["*"]
	if not all then
		all = TokenBucket.new(30, 60, now)
		mine["*"] = all
	end
	-- >> ... and one for this kind (its own rate, set where the system registers it)
	local b = mine[kind]
	if not b then
		b = TokenBucket.new(h.rate, h.burst, now)
		mine[kind] = b
	end
	return TokenBucket.take(all, now) and TokenBucket.take(b, now)
end

local function receive(player: Player, msg: any)
	-- >> check 1: the shape. Anything that is not a table with a string kind is dropped without a word.
	if type(msg) ~= "table" or type(msg.kind) ~= "string" then
		return
	end
	-- >> check 2: the player is still here (a late request would make tables for them that nothing clears)
	if player.Parent ~= Players then
		return
	end
	-- >> check 3: a known kind, and check 4: inside both buckets. A flood is dropped here, before any system.
	local h = handlers[msg.kind]
	if not h or not allowed(player, msg.kind) then
		return
	end
	-- >> one bad request never breaks the door: each handler runs in a pcall
	local ok, err = pcall(function()
		h.fn(player, msg)
	end)
	if not ok then
		warn(`[Actions] {msg.kind} from {player.Name}: {err}`)
	end
end
-- >> Remotes.Action.OnServerEvent:Connect(receive), and PlayerRemoving clears the player's buckets.

-- ================================================================== 2. A system's handler (Shop.luau)
-- >> The handler checks every FIELD (the door only checked the kind): type, whole number, range. Then it checks the
-- >> WORLD by the server's own reading (where the character stands), never by anything the client said.

-- a whole number in [lo, hi], or nil (NaN, infinities, fractions, strings and tables all fail)
local function whole(v: any, lo: number, hi: number): number?
	if type(v) ~= "number" or v ~= math.floor(v) or v < lo or v > hi then
		return nil
	end
	return v
end

-- whether the player stands at the SELL shop (their root, by the server's own reading of it)
function Shop.atSell(player: Player): boolean
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (hum and hum.Health > 0 and r and r:IsA("BasePart")) then
		return false
	end
	return PlotRules.atSell(r.Position) -- >> a pure rule in Shared: within the ring's reach of its middle
end

-- sells one of the backpack's; returns what it paid, or nil and why not ("locked", "none")
function Shop.sell(player: Player, id: number): (number?, string?)
	local d = Data.get(player)
	if not d then
		return nil, "none"
	end
	local t = now()
	local paid: number? = nil
	local why = "none"
	-- >> the check and the change happen inside ONE Data.update: nothing can slip between them (two fast requests
	-- >> for the same animal sell it once)
	Data.update(player, function(s)
		for i, a in s.pack do
			if a.id == id then
				if a.lock then
					why = "locked"
					return
				end
				if a.at > t then
					return
				end
				local value = LoopRules.sellValue(s, a) -- >> the price is the server's, from the config
				table.remove(s.pack, i)
				s.cash += value
				s.earned += value
				s.stats.sold += 1
				paid = value
				return
			end
		end
	end)
	if paid then
		Analytics.cash(player, paid, "SellAnimal") -- >> every cash change names its source
		Analytics.step(player, "ComingBack", "Sold At Shop")
	end
	return paid, if paid then nil else why
end

function Shop.start()
	-- >> sell { id }: the client names WHICH animal, never what it is worth
	Actions.on("sell", function(player, msg)
		local id = whole(msg.id, 1, MAX_ID)
		if not id then
			return
		end
		if not Shop.atSell(player) then
			Actions.tell(player, "sellNo", { why = "far" }) -- >> an answer the screen turns into words
			return
		end
		local value, why = Shop.sell(player, id)
		if value then
			Actions.tell(player, "animalSold", { id = id, value = value })
		elseif why == "locked" then
			Actions.tell(player, "sellNo", { why = "locked" })
		end
	end, 4, 8) -- >> 4 a second after a burst of 8: enough for a fast finger, too few for a script
	-- >> sell_all {}: no fields at all, and a tighter limit (1 a second, burst 2): it does the most work
	Actions.on("sell_all", function(player, _msg)
		if not Shop.atSell(player) then
			Actions.tell(player, "sellNo", { why = "far" })
			return
		end
		local n, value = Shop.sellAll(player)
		if n > 0 then
			Actions.tell(player, "soldAll", { n = n, value = value })
		else
			Actions.tell(player, "sellNo", { why = "none" })
		end
	end, 1, 2)
end
