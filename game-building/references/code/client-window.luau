--!strict
-- EXCERPT, annotated: a client window, from Roll Up Animals' full source (Client/Game/Windows/ShopWindows.luau, the
-- BALLS shop: one ladder bought in order). Not a module to require: the complete, working version of the same
-- pattern is starter/src/client/Game/Windows/UpgradesWindow.luau. Comments marked ">>" are this excerpt's notes.
-- >> The shape every window in the kit has:
-- >>   1. Windows.register({...}) once, at start. Nothing is built yet.
-- >>   2. build(win) runs the first time the window opens (Windows builds windows one a frame, never all at once).
-- >>      It fills win.scroll and returns { onOpen = fn }.
-- >>   3. The cells are made once, on the first open; after that a change of cash or of what is owned only RECOLOURS
-- >>      them (Store.changed), so an open window never rebuilds while the player watches.
-- >>   4. A press only asks: Store.send(kind, { i = i }). The server answers with an event; Store.on turns it into a
-- >>      sound and a toast. The window never decides a price, an order or whether the player can pay.

local function ladderWindow(
	line: Line,
	title: string,
	fam: string,
	icon: string,
	intro: string,
	key: Enum.KeyCode
)
	local cells: { Cell }? = nil
	local grid: Frame? = nil
	local scroll: ScrollingFrame? = nil
	Windows.register({
		id = line.id, -- >> the name everything else uses: Windows.open("Balls"), the HUD's button, the key row
		title = title, -- >> "BALLS": fat words in the title bar
		family = fam, -- >> a colour family from UIKit.FAMILIES ("Ice"): the frame, the title, the corner icon
		icon = icon, -- >> a UIImages name for the corner picture ("icon_ball"); empty until Codex's arrives
		size = SIZE, -- >> Vector2.new(736, 424) at the 1280 x 592 design canvas; the kit scales it to the screen
		key = key, -- >> the default key (Enum.KeyCode.L); Settings > Controls can change it
		effect = "icons", -- >> what floats behind the window: "icons", "studs" or "sunburst"
		showCash = true, -- >> the player's cash over the window's corner (from the player's Cash attribute)
		build = function(win: any)
			UIParts.column(win.scroll, 6)
			scroll = win.scroll
			Kit.text(win.scroll, intro, 20, {
				size = UDim2.new(1, -8, 0, 26),
				order = 1,
				color = UIKit.FAMILIES.Sun.top,
			})
			grid = UIParts.grid(win.scroll, Vector2.new(CELL_W, CELL_H), GAP, 2, "Ladder")
			-- >> a save change repaints only while this window is the one showing
			Store.changed:connect(function()
				if Windows.current() == line.id and cells then
					paint(line, cells)
				end
			end)
			return {
				onOpen = function()
					if not cells and grid then
						cells = buildLadder(line, grid) -- >> made once, on the first open
					end
					if cells then
						paint(line, cells)
					end
					local d = Store.data
					if d and scroll and grid then
						-- >> scrolled so the next one to buy is in view
						scrollTo(scroll, grid, math.min(line.count, (d[line.owned] or 1) + 1))
					end
				end,
			}
		end,
	})
end

-- >> One cell's buy button, inside buildLadder: the kit's price pill (UIKit.pill, the cash glyph and the number), made
-- >> pressable by UIFx. The press checks only what the screen can see (is this the next one?) and then ASKS.
local pill = UIKit.pill(holder, "Sun", UIKit.short(item.price), UDim2.fromOffset(124, 44), "cash")
pill.holder.AnchorPoint = Vector2.new(0.5, 0)
pill.holder.Position = UDim2.new(0.5, 0, 0, y - 5)
if pill.hit then
	UIFx.pressable(pill.surface, pill.hit, {
		burst = true, -- >> the little burst of icons on press
		sound = "buy",
		quiet = true,
		onPress = function()
			local d = Store.data
			if d and (d[line.owned] or 1) + 1 == i then
				Store.send(line.buy, { i = i }) -- >> "ball_buy" { i }: which one, never how much
			end
		end,
	}, nil, nil)
end

-- >> paint(): recolour only. A locked cell goes "Dark" with its picture blacked out; the next one shows the price
-- >> pill, Sun when affordable and Off when not; owned ones show EQUIP or the in-use tag.
local isNext = i == have + 1
local isLocked = i > have + 1
UIKit.recolor(c.tile, if isLocked then "Dark" else c.family)
c.icon.ImageColor3 = if isLocked then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
c.buy.holder.Visible = isNext
if isNext then
	UIKit.recolor(c.buy.surface, if (d.cash or 0) >= price then "Sun" else "Off")
end

-- >> what the server says back, registered once at start
Store.on("ballBought", function(msg: any)
	if type(msg) == "table" and type(msg.i) == "number" then
		Sfx.play("bought")
		HUD.toast(string.upper(LoopRules.words(LuckRules.ball(msg.i).id)) .. " BALL BOUGHT!")
	end
end)
Store.on("shopNo", function(_msg: any)
	HUD.toast("NOT ENOUGH CASH", Color3.fromHex("FF5C7A"))
end)
