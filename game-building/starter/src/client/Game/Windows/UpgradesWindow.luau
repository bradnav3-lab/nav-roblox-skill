--!strict
-- UPGRADES: the starter's sample window, Roll Up Animals' ladder shop (its Game/Windows/ShopWindows, which is Mine A
-- Diamond's) cut to one ladder. It shows how a window joins the kit:
--   * Windows.register({ id, title, family, icon, size, key, effect, showCash, build }) once at start; build() runs the
--     first time the window opens and returns { onOpen = fn };
--   * every piece is the kit's (UIKit.tile, UIKit.pill, UIKit.text, UIParts.grid, Kit.button): no style of its own;
--   * the cells are built once, the first time it opens; a change of cash or of what is owned only recolours them;
--   * a press asks the server (Store.send("upgrade_buy", { i })) and names the one pressed, never an amount or a price;
--     the server checks the order, the price and the cash (Game/Systems/Upgrades) and answers "upgradeBought" or
--     "shopNo", which this window turns into a sound and a toast.
-- The next one to buy has a cash price pill; the ones owned say OWNED (the best one IN USE); the rest are dark with
-- their price. Each tile's picture is a slot (upgrade_N in Shared/UIImages) that the picture tools fill; until then
-- the tile shows its own colour.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameRules = require(Shared:WaitForChild("GameRules"))
local Kit = require(script.Parent:WaitForChild("Kit")) :: any
local Store = require(script.Parent.Parent:WaitForChild("Store"))
local HUD = require(script.Parent.Parent:WaitForChild("HUD"))
local Sfx = require(script.Parent.Parent.Parent:WaitForChild("Sfx"))

local UpgradesWindow = {}

local UIKit, UIFx, UIParts, Windows = Kit.UIKit, Kit.UIFx, Kit.UIParts, Kit.Windows
local new = Kit.new

local SIZE = Vector2.new(736, 424)
local CELL_W, CELL_H, TILE = 132, 178, 104
local GAP = 8
-- the ladder's colours, one a step up (the last is the best: Rainbow)
local LADDER =
	{ "Steel", "Lime", "Ice", "Azure", "Tiki", "Violet", "Sun", "Ember", "Hot", "Rainbow" }

type Cell = {
	tile: any,
	family: string,
	icon: ImageLabel,
	using: Frame,
	owned: Frame,
	buy: any,
	locked: Frame,
	role: TextLabel,
}

local function family(i: number, count: number): string
	if i == count then
		return "Rainbow"
	end
	return LADDER[math.clamp(
		math.floor((i - 1) / math.max(1, count - 1) * (#LADDER - 1)) + 1,
		1,
		#LADDER - 1
	)]
end

local function label(parent: Instance, fam: string, words: string, y: number): Frame
	local l = UIParts.label(parent, fam, words, 34)
	l.holder.AnchorPoint = Vector2.new(0.5, 0)
	l.holder.Position = UDim2.new(0.5, 0, 0, y)
	return l.holder
end

local function build(grid: Frame): { Cell }
	local cells: { Cell } = {}
	local count = #GameRules.UPGRADES
	for i = 1, count do
		local u = GameRules.upgrade(i)
		local fam = family(i, count)
		local holder = new("Frame", {
			Name = "T" .. i,
			BackgroundTransparency = 1,
			LayoutOrder = i,
			Parent = grid,
		})
		local tile = UIKit.tile(holder, fam, TILE, nil, "×" .. u.click, {
			position = UDim2.new(0.5, -TILE / 2, 0, 0),
		})
		local icon = UIKit.icon(tile.visual, "upgrade_" .. i, UDim2.fromScale(0.78, 0.78), {
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromScale(0.5, 0.46),
			z = 5,
			name = "Picture",
		})
		UIKit.text(tile.visual, GameRules.words(u.id), 18, {
			font = "fat",
			fit = true,
			size = UDim2.new(1, -6, 0, 22),
			position = UDim2.new(0, 3, 1, -24),
			z = 8,
			name = "Name",
		})
		local role = UIKit.text(holder, "+" .. UIKit.rate(u.income) .. "/s", 18, {
			font = "fat",
			fit = true,
			color = UIKit.FAMILIES.Sun.top,
			size = UDim2.new(1, -4, 0, 22),
			position = UDim2.fromOffset(2, TILE + 2),
			name = "Role",
		})
		local y = TILE + 28
		local using = label(holder, "Lime", "IN USE", y)
		local owned = label(holder, "Steel", "OWNED", y)
		local locked = label(holder, "Off", "$" .. UIKit.short(u.price), y)
		-- (the price beside the kit's cash icon: docs/UI.md 7, the price pill)
		local pill =
			UIKit.pill(holder, "Sun", UIKit.short(u.price), UDim2.fromOffset(124, 44), "cash")
		pill.holder.AnchorPoint = Vector2.new(0.5, 0)
		pill.holder.Position = UDim2.new(0.5, 0, 0, y - 5)
		if pill.hit then
			UIFx.pressable(pill.surface, pill.hit, {
				burst = true,
				sound = "buy",
				quiet = true,
				onPress = function()
					local d = Store.data
					if d and (d.upgrades or 1) + 1 == i then
						Store.send("upgrade_buy", { i = i })
					end
				end,
			}, nil, nil)
		end
		cells[i] = {
			tile = tile,
			family = fam,
			icon = icon,
			using = using,
			owned = owned,
			buy = pill,
			locked = locked,
			role = role,
		}
	end
	return cells
end

local function paint(cells: { Cell })
	local d = Store.data
	if not d then
		return
	end
	local have = d.upgrades or 1
	for i, c in cells do
		local price = GameRules.upgrade(i).price
		local isNext = i == have + 1
		local isLocked = i > have + 1
		UIKit.recolor(c.tile, if isLocked then "Dark" else c.family)
		c.icon.ImageColor3 = if isLocked then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
		c.icon.ImageTransparency = if isLocked then 0.3 else 0
		c.using.Visible = i == have
		c.owned.Visible = i < have
		c.locked.Visible = isLocked
		c.buy.holder.Visible = isNext
		if isNext then
			UIKit.recolor(c.buy.surface, if (d.cash or 0) >= price then "Sun" else "Off")
		end
		c.role.TextTransparency = if isLocked then 0.45 else 0
	end
end

function UpgradesWindow.start()
	local cells: { Cell }? = nil
	local grid: Frame? = nil
	Windows.register({
		id = "Upgrades",
		title = "UPGRADES",
		family = "Lime",
		icon = "icon_upgrade",
		size = SIZE,
		key = Enum.KeyCode.U,
		effect = "icons",
		showCash = true,
		build = function(win: any)
			UIParts.column(win.scroll, 6)
			Kit.text(win.scroll, "EVERY UPGRADE EARNS MORE A PRESS AND A SECOND", 20, {
				size = UDim2.new(1, -8, 0, 26),
				order = 1,
				color = UIKit.FAMILIES.Sun.top,
			})
			grid = UIParts.grid(win.scroll, Vector2.new(CELL_W, CELL_H), GAP, 2, "Ladder")
			Store.changed:connect(function()
				if Windows.current() == "Upgrades" and cells then
					paint(cells)
				end
			end)
			return {
				onOpen = function()
					if not cells and grid then
						cells = build(grid)
					end
					if cells then
						paint(cells)
					end
					Store.send("shop_seen", { shop = "Upgrades" })
				end,
			}
		end,
	})

	-- what the server says back
	Store.on("upgradeBought", function(msg: any)
		if type(msg) == "table" and type(msg.i) == "number" then
			Sfx.play("bought")
			HUD.toast(GameRules.words(GameRules.upgrade(msg.i).id) .. " BOUGHT!")
		end
	end)
	Store.on("shopNo", function(msg: any)
		local why = if type(msg) == "table" then msg.why else nil
		HUD.toast(
			if why == "order" then "BUY THE ONE BEFORE IT FIRST" else "NOT ENOUGH CASH",
			Color3.fromHex("FF5C7A")
		)
	end)
end

return UpgradesWindow
