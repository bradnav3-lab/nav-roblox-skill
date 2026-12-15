--!strict
-- Robux: passes and developer products (Shared/Products). A PROPOSAL until the game's owner says yes: nothing is
-- created on Roblox until they have seen every product and price (manual 09-monetization.md); until then every id in
-- Shared/ProductIds is 0, the shop says SOON, and this system opens no purchase window for anything.
-- (Roll Up Animals' module, with that game's products taken out; the pattern is unchanged.)
--   * A window opens only when a player pressed a button with a price on it: the screen asks with robux_buy { key }
--     (or robux_gift { key, to } for a pass as a gift), and this system checks the id (0: no), what the player may be
--     sold (what they own, PolicyService's paid random items and trading) and only then asks Roblox for its window.
--   * A purchase is granted only in ProcessReceipt (Robux.handle), through Data.update, the receipt's PurchaseId
--     recorded in the same change: a receipt seen twice grants once. The save is written before PurchaseGranted is
--     returned; if it cannot be, NotProcessedYet, and Roblox sends it again (it is then only saved, not granted).
--     A "once" product the player already has when its receipt comes (bought twice in a race) is paid back in cash.
--   * Passes: Roblox's word (UserOwnsGamePassAsync), asked at every join and cached for PASS_TTL, and again when a
--     purchase window says one was bought (that report is the buyer's own screen's, so it only starts the asking).
--     A pass owned is written into save.passes (a gift is written there too), which every system reads (GameRules).
--   * To add a product: a line in Shared/Products, a branch in grant() below, a refuse() rule if it can be owned, and
--     its numbers in config/economy.json.
-- Test switches (Studio only, during play; never in a live server):
--   Workspace GAME_TestReceipt = "<key> <purchaseId>": a fake receipt for the first player, through Robux.handle
--   exactly as a real one, by the product's key (its id is 0); the decision is written to GAME_TestReceiptResult.
--   Send the same purchaseId twice: the second must answer PurchaseGranted without granting again.
--   Workspace GAME_TestPass = "<key>": as if Roblox said the first player owns that pass.
--   (QA) ServerStorage.GAME_RobuxQA:Invoke(cmd, userId, key?, purchaseId?): "receipt" (the decision's name), "pass",
--   "state" (the Robux side of the save, JSON), "prompts" (purchase windows opened by this server: 0 while every id
--   is 0), "buy" (a press of a priced button, through the same checks as the screen's: the refusal, or "prompted").

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Products = require(Shared:WaitForChild("Products"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig")) :: any
local GameRules = require(Shared:WaitForChild("GameRules"))
local Data = require(script.Parent.Data)
local Actions = require(script.Parent.Actions)
local Analytics = require(script.Parent.Analytics)
local Policy = require(script.Parent.Policy)

type Save = Data.Save
type Decision = Enum.ProductPurchaseDecision

local Robux = {}

local studio = RunService:IsStudio()
local PASS_TTL = 600 -- (seconds Roblox's word on a pass is kept before it is asked again)
local GIFT_TTL = 600 -- (seconds a gift's friend is remembered for its receipt)
local KEY_MAX = 32
local MAX = EconomyConfig.money.max :: number

-- Roblox's word on each pass: [player][key] = { has, at (os.clock) }
local passWord: { [Player]: { [string]: { has: boolean, at: number } } } = {}
-- a gift asked for, waiting for its receipt: [buyer][pass key] = { to (user id), at (os.clock) }
local giftTo: { [Player]: { [string]: { to: number, at: number } } } = {}
local prompts = 0 -- (purchase windows opened by this server: QA)

-- the cash packs in order (config robux.cash_pack_minutes, one each)
local CASH_PACKS = { "CashPack1" }

local function now(): number
	return os.time()
end

-- ---------------------------------------------------------------------------------------------------------------
-- passes

-- what a pass shows (an attribute other systems and the screen read: a VIP tag, a chat tag)
local function applied(player: Player, d: Save)
	local vip = d.passes.VIP == true
	if (player:GetAttribute("GAME_Vip") == true) ~= vip then
		player:SetAttribute("GAME_Vip", if vip then true else nil)
	end
end

-- a pass is theirs: into the save once (the gift's too), and what it shows
local function setPass(player: Player, key: string)
	if not Products.passByKey[key] then
		return
	end
	local d = Data.get(player)
	if not d then
		return
	end
	if not d.passes[key] then
		Data.update(player, function(s)
			s.passes[key] = true
		end)
		Data.pushNow(player)
	end
	applied(player, d)
end

-- does Roblox say they own it? (nil: it would not answer). fresh: ask again whatever is cached
local function owns(player: Player, key: string, fresh: boolean?): boolean?
	local ps = Products.passByKey[key]
	if not ps or ps.id == 0 then
		return false
	end
	local mine = passWord[player]
	if not mine then
		mine = {}
		passWord[player] = mine
	end
	local w = mine[key]
	if w and not fresh and os.clock() - w.at < PASS_TTL then
		return w.has
	end
	local ok, has = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, ps.id)
	end)
	if not ok then
		return nil
	end
	mine[key] = { has = has == true, at = os.clock() }
	return has == true
end

-- every pass Roblox says they own, into the save (at join; nothing to ask while every id is 0)
local function checkPasses(player: Player)
	for _, ps in Products.passes do
		if ps.id ~= 0 and player.Parent == Players then
			local has: boolean? = nil
			for attempt = 1, 3 do
				has = owns(player, ps.key)
				if has ~= nil then
					break
				end
				task.wait(attempt)
			end
			if has then
				setPass(player, ps.key)
			end
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- what may be sold to whom

-- what a "once" product gave, by key (a game fills this: a starter pack, a look)
local function had(s: Save, pr: Products.Product): boolean
	return pr.once == true and s.passes["once_" .. pr.key] == true
end

-- why this player may not be sold this (nil: they may). Asked before a window opens, never after a receipt
local function refuse(player: Player, key: string, d: Save): string?
	if Products.idOf(key) == 0 then
		return "soon"
	end
	local ps = Products.passByKey[key]
	if ps then
		if d.passes[key] then
			return "owned"
		end
		return if ps.off then "soon" else nil
	end
	local pr = Products.productByKey[key]
	if not pr or pr.off or pr.hidden or pr.gift then
		return "soon"
	end
	if pr.random and not Policy.randomOk(player) then
		return "restricted"
	end
	if had(d, pr) then
		return "owned"
	end
	return nil
end

-- ---------------------------------------------------------------------------------------------------------------
-- the grants (inside Data.update: they change the save they are given and return what the screen is told)

-- `minutes` of this save's income, at least the config's floor
local function cashOf(s: Save, minutes: number): number
	return math.max(EconomyConfig.robux.cash_pack_floor, GameRules.income(s) * 60 * minutes)
end

-- the biggest cash pack a price covers (a once-only product received twice is paid back so)
local function payBack(s: Save, price: number): number
	local mins = EconomyConfig.robux.cash_pack_minutes[1]
	for i, key in CASH_PACKS do
		local pk = Products.productByKey[key]
		if pk and pk.price <= price then
			mins = EconomyConfig.robux.cash_pack_minutes[i]
		end
	end
	return cashOf(s, mins)
end

local function addCash(s: Save, cash: number)
	s.cash = math.min(MAX, s.cash + cash)
	s.earned = math.min(MAX, s.earned + cash)
end

type Given = { words: string, cash: number }

local function grant(s: Save, pr: Products.Product): Given
	local key = pr.key
	if pr.once and had(s, pr) then
		local cash = payBack(s, pr.price)
		addCash(s, cash)
		return { words = "YOU HAD IT: CASH INSTEAD", cash = cash }
	end
	for i, ck in CASH_PACKS do
		if ck == key then
			local cash = cashOf(s, EconomyConfig.robux.cash_pack_minutes[i])
			addCash(s, cash)
			return { words = string.upper(pr.name), cash = cash }
		end
	end
	if pr.once then
		s.passes["once_" .. key] = true
		return { words = string.upper(pr.name), cash = 0 }
	end
	error(`no grant for {key}`)
end

-- ---------------------------------------------------------------------------------------------------------------
-- the receipt

local function pruneGifts(player: Player)
	local g = giftTo[player]
	if g then
		for k, v in g do
			if os.clock() - v.at > GIFT_TTL then
				g[k] = nil
			end
		end
	end
end

-- A receipt, real or a Studio fake, by the product it is for. Granted once by PurchaseId, saved before it is said done.
function Robux.handle(player: Player, pr: Products.Product, purchaseId: string): Decision
	local NOT = Enum.ProductPurchaseDecision.NotProcessedYet
	local DONE = Enum.ProductPurchaseDecision.PurchaseGranted
	local d = Data.wait(player)
	if not d or player.Parent ~= Players then
		return NOT
	end
	if d.receipts[purchaseId] then
		-- (granted already: only said done once it is safely written)
		return if Data.saveNow(player) then DONE else NOT
	end
	-- a pass as a gift: to the friend it was asked for, if they are here and may take it; else to the buyer
	if pr.gift then
		local passKey = pr.gift
		pruneGifts(player)
		local q = giftTo[player] and giftTo[player][passKey]
		local friend = q and Players:GetPlayerByUserId(q.to)
		local fd = friend and Data.get(friend)
		local target: Player = player
		if friend and fd and friend ~= player and not fd.passes[passKey] then
			target = friend
		end
		local td = Data.get(target)
		local got = td ~= nil and not td.passes[passKey]
		if got then
			setPass(target, passKey)
		end
		local cash = 0
		local ok = pcall(function()
			Data.update(player, function(s)
				if s.receipts[purchaseId] then
					return
				end
				if not got then
					-- (nobody could take it: the buyer is paid back in cash)
					cash = payBack(s, pr.price)
					s.cash += cash
					s.earned += cash
				end
				s.receipts[purchaseId] = now()
			end)
		end)
		if not ok then
			return NOT
		end
		if giftTo[player] then
			giftTo[player][passKey] = nil
		end
		if target ~= player then
			Actions.tell(target, "robuxGot", { key = passKey, from = player.DisplayName })
			Actions.tell(player, "robuxGave", { key = passKey, to = target.DisplayName })
			if not studio and not Data.saveNow(target) then
				return NOT
			end
		else
			Actions.tell(player, "robuxGot", { key = passKey, cash = cash })
		end
		Analytics.step(player, "Shop", "Bought", { pr.key })
		if cash > 0 then
			Analytics.cash(player, cash, "Robux")
		end
		return if Data.saveNow(player) then DONE else NOT
	end
	local given: Given? = nil
	local first = false
	local ok, err = pcall(function()
		Data.update(player, function(s)
			if s.receipts[purchaseId] then
				return
			end
			given = grant(s, pr)
			s.receipts[purchaseId] = now()
			first = true
		end)
	end)
	if not ok or not given then
		warn(`[Robux] {pr.key} for {player.Name} not granted: {err}`)
		return NOT
	end
	local g = given :: Given
	if first then
		Actions.tell(player, "robuxGot", { key = pr.key, words = g.words, cash = g.cash })
		Analytics.step(player, "Shop", "Bought", { pr.key })
		if g.cash > 0 then
			Analytics.cash(player, g.cash, "Robux")
		end
		applied(player, Data.get(player) or d)
		Data.pushNow(player)
	end
	return if Data.saveNow(player) then DONE else NOT
end

local function receipt(info: any): Decision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local pr = Products.productById[info.ProductId]
	if
		not player
		or not pr
		or (type(info.PurchaseId) ~= "string" and type(info.PurchaseId) ~= "number")
	then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Robux.handle(player, pr, tostring(info.PurchaseId))
end

-- ---------------------------------------------------------------------------------------------------------------
-- the windows: opened only for a press on a priced button, and never for an id of 0

local function ask(player: Player, key: string): string
	local d = Data.get(player)
	if not d then
		return "nosave"
	end
	local why = refuse(player, key, d)
	if why then
		return why
	end
	local id = Products.idOf(key)
	if id == 0 then
		return "soon" -- (refuse said so already; kept so no path can ever prompt a 0)
	end
	Analytics.step(player, "Shop", "Prompt Shown", { key })
	prompts += 1
	if Products.passByKey[key] then
		MarketplaceService:PromptGamePassPurchase(player, id)
	else
		MarketplaceService:PromptProductPurchase(player, id)
	end
	return "prompted"
end

local function onBuy(player: Player, msg: { [string]: any })
	local key = msg.key
	if type(key) ~= "string" or #key > KEY_MAX then
		return
	end
	if not Products.passByKey[key] and not Products.productByKey[key] then
		return
	end
	local res = ask(player, key)
	if res ~= "prompted" then
		Actions.tell(player, "robuxNo", { key = key, why = res })
	end
end

local function onGift(player: Player, msg: { [string]: any })
	local key, to = msg.key, msg.to
	if type(key) ~= "string" or #key > KEY_MAX or type(to) ~= "number" or to ~= to then
		return
	end
	local ps = Products.passByKey[key]
	local g = Products.giftOf[key]
	local friend = Players:GetPlayerByUserId(math.floor(to))
	local fd = friend and Data.get(friend)
	if not ps or not g or not friend or friend == player or not fd then
		return
	end
	local why: string? = nil
	if g.id == 0 or ps.off then
		why = "soon"
	elseif fd.passes[key] then
		why = "theyown"
	elseif not Policy.tradeOk(player) or not Policy.tradeOk(friend) then
		why = "restricted"
	end
	if why then
		Actions.tell(player, "robuxNo", { key = key, why = why })
		return
	end
	local mine = giftTo[player]
	if not mine then
		mine = {}
		giftTo[player] = mine
	end
	mine[key] = { to = friend.UserId, at = os.clock() }
	Analytics.step(player, "Shop", "Prompt Shown", { g.key })
	prompts += 1
	MarketplaceService:PromptProductPurchase(player, g.id)
end

-- their screen says a pass window closed with a purchase: ask Roblox (a few times; it can lag) until it agrees
local confirmPassNow: (Player, Products.Pass) -> ()
local confirming: { [string]: boolean } = {} -- (a server audit's find) one confirm a player and pass at a time
local function confirmPass(player: Player, ps: Products.Pass)
	local key = player.UserId .. ":" .. ps.key
	if confirming[key] then
		return
	end
	confirming[key] = true
	local ok, err = pcall(function()
		confirmPassNow(player, ps)
	end)
	confirming[key] = nil
	if not ok then
		warn("[Robux] confirm:", err)
	end
end

function confirmPassNow(player: Player, ps: Products.Pass)
	for i = 1, 12 do
		if player.Parent ~= Players then
			return
		end
		if owns(player, ps.key, true) then
			setPass(player, ps.key)
			Actions.tell(player, "robuxGot", { key = ps.key })
			Analytics.step(player, "Shop", "Bought", { ps.key })
			return
		end
		task.wait(if i < 6 then 2 else 5)
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Studio: the fake receipt and the QA bridge (never in a live server)

local function first(): Player?
	return Players:GetPlayers()[1]
end

local function stateOf(player: Player): string
	local d = Data.get(player)
	if not d then
		return "{}"
	end
	local n = 0
	for _ in d.receipts do
		n += 1
	end
	return HttpService:JSONEncode({
		cash = d.cash,
		earned = d.earned,
		passes = d.passes,
		receipts = n,
		income = GameRules.income(d),
		cashMult = GameRules.cashMult(d),
		vip = player:GetAttribute("GAME_Vip"),
	})
end

local function studioBridge()
	local qa = Instance.new("BindableFunction")
	qa.Name = "GAME_RobuxQA"
	qa.OnInvoke = function(cmd: any, userId: any, key: any, purchaseId: any): any
		if cmd == "prompts" then
			return prompts
		end
		local player = if type(userId) == "number"
			then Players:GetPlayerByUserId(userId)
			else first()
		if not player then
			return "noplayer"
		end
		if cmd == "state" then
			return stateOf(player)
		elseif cmd == "receipt" and type(key) == "string" then
			local pr = Products.productByKey[key]
			if not pr then
				return "noproduct"
			end
			return Robux.handle(player, pr, tostring(purchaseId or HttpService:GenerateGUID(false))).Name
		elseif cmd == "pass" and type(key) == "string" then
			setPass(player, key)
			return "ok"
		elseif cmd == "buy" and type(key) == "string" then
			return ask(player, key)
		end
		return "unknown"
	end
	qa.Parent = ServerStorage
	task.spawn(function()
		while true do
			task.wait(0.5)
			local r = workspace:GetAttribute("GAME_TestReceipt")
			if type(r) == "string" and r ~= "" then
				workspace:SetAttribute("GAME_TestReceipt", nil)
				local key, id = string.match(r, "^(%w+)%s+(%S+)$")
				local p = first()
				local pr = key and Products.productByKey[key]
				local res = if p and pr and id then Robux.handle(p, pr, id).Name else "bad"
				workspace:SetAttribute("GAME_TestReceiptResult", `{r} {res}`)
			end
			local ps = workspace:GetAttribute("GAME_TestPass")
			if type(ps) == "string" and ps ~= "" then
				workspace:SetAttribute("GAME_TestPass", nil)
				local p = first()
				if p then
					setPass(p, ps)
				end
			end
		end
	end)
end

-- ---------------------------------------------------------------------------------------------------------------

function Robux.start()
	MarketplaceService.ProcessReceipt = receipt
	Actions.on("robux_buy", onBuy, 1, 3)
	Actions.on("robux_gift", onGift, 1, 3)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, passId: number, bought: boolean)
			local ps = Products.passById[passId]
			if ps and bought then
				task.spawn(confirmPass, player, ps)
			end
		end
	)
	Data.loaded:connect(function(player, d)
		applied(player, d)
		task.spawn(checkPasses, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		passWord[player] = nil
		giftTo[player] = nil
	end)
	if studio then
		studioBridge()
	end
end

return Robux
