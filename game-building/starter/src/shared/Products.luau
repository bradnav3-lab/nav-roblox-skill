--!strict
-- Everything sold for Robux, as a PROPOSAL ONLY: nothing here exists on Roblox until the game's owner has seen every
-- product and every price and said yes (manual 09-monetization.md). Until then every id in ProductIds.luau is 0: the
-- shop says SOON on each, and no purchase window can open for one (the screen never asks, and Game/Systems/Robux
-- refuses).
--
-- This is the one list: tools/create_products.py reads the pass(...) and product(...) lines below one by one, so each
-- entry stays on ONE line, with NO comment inside it (a comment inside an entry broke Unbox An Animal's product tool).
-- The price here is only what a product is created with: a player is shown Roblox's own live price (regional pricing).
-- What each one does is the server's (Game/Systems/Robux GRANTS); the amounts are config/economy.json's.
-- A pass also has a "(Gift)" product, because a pass cannot be handed to another player.
--   flags: random  changes a roll (luck, odds): hidden where Roblox restricts paid random items (Game/Systems/Policy)
--          server  for everybody in this server, the buyer named
--          once    bought once only (a starter pack)
--          hidden  not shown in the shop (a gift, or a look whose art is not built yet)
-- (The pattern is Roll Up Animals'; the two entries are the starter's samples.)

local Ids = require(script.Parent:WaitForChild("ProductIds")) :: any

local Products = {}

export type Pass = {
	key: string,
	id: number,
	price: number,
	name: string,
	desc: string,
	icon: string,
	off: boolean?,
}
export type Product = {
	key: string,
	id: number,
	price: number,
	name: string,
	desc: string,
	icon: string,
	gift: string?, -- the pass this product gives as a gift
	random: boolean?,
	server: boolean?,
	once: boolean?,
	hidden: boolean?,
	off: boolean?,
}

local function pass(key: string, price: number, name: string, desc: string, off: boolean?): Pass
	return {
		key = key,
		id = (Ids.passes[key] :: number?) or 0,
		price = price,
		name = name,
		desc = desc,
		icon = "pass_" .. key,
		off = off,
	}
end

local function product(
	key: string,
	price: number,
	name: string,
	desc: string,
	icon: string,
	o: { [string]: any }?
): Product
	local p: any = {
		key = key,
		id = (Ids.products[key] :: number?) or 0,
		price = price,
		name = name,
		desc = desc,
		icon = icon,
	}
	if o then
		for k, v in o do
			p[k] = v
		end
	end
	return p
end

-- (each on one line: the product tool reads them so)
-- stylua: ignore start
Products.passes = {
	pass("VIP", 199, "VIP", "+20% cash from everything, forever."),
} :: { Pass }

Products.products = {
	product("CashPack1", 49, "10 Minutes of Cash", "10 minutes of everything you earn, right now.", "prod_cash_1"),
} :: { Product }
-- stylua: ignore end

-- the gift of each pass: a product, since a pass cannot be handed on (made here, and by the product tool, the same way)
Products.giftOf = {} :: { [string]: Product } -- [pass key] = its gift
for _, p in Products.passes do
	local g = product(
		"gift_" .. p.key,
		p.price,
		p.name .. " (Gift)",
		"A gift for a friend: " .. p.desc,
		p.icon,
		{ gift = p.key, hidden = true, off = p.off }
	)
	table.insert(Products.products, g)
	Products.giftOf[p.key] = g
end

Products.passByKey = {} :: { [string]: Pass }
Products.passById = {} :: { [number]: Pass }
for _, p in Products.passes do
	Products.passByKey[p.key] = p
	if p.id ~= 0 then
		Products.passById[p.id] = p
	end
end

Products.productByKey = {} :: { [string]: Product }
Products.productById = {} :: { [number]: Product }
for _, p in Products.products do
	Products.productByKey[p.key] = p
	if p.id ~= 0 then
		Products.productById[p.id] = p
	end
end

-- Is there anything at all to buy yet? (false while every id is 0: the shop says SOON on everything)
function Products.anyLive(): boolean
	return next(Products.passById) ~= nil or next(Products.productById) ~= nil
end

-- The id to ask Roblox for (0: not made yet: nothing may be prompted)
function Products.idOf(key: string): number
	local ps = Products.passByKey[key]
	if ps then
		return ps.id
	end
	local pr = Products.productByKey[key]
	return if pr then pr.id else 0
end

return table.freeze(Products)
