--!strict
-- World.example.luau: Roll Up Animals' server world builder, as an example to read, not a drop-in. It needs that
-- game's RunRules, PlotRules, RebirthRules, CannonRules, WorldZones, UIKit and Data modules. Read field() for the
-- walls, colliders, camera stop, cliff tiles, pipes and the seeded edge strip; lobby() and plot() for the home.
-- Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
-- history, kept because they say why, not this game's numbering.
-- World: the zones' fields (the Sunny Farm, then each one up the hill: build step 11a builds them all from data,
-- Shared/WorldZones), the lobby and the five plots, built for real (build step 6; it replaced step 3's grey stand-ins). The server builds Workspace.GAME_World at start from the world's kit (Shared/WorldKit: the pieces made
-- by art/world, loaded into the place) on the numbers in Shared/RunRules and Shared/PlotRules, so moving a number
-- moves the piece, and nothing of the world is saved into the place but its kit.
--
-- What is solid (rule 16): the ground, the edge walls, the wheels, the shops and the boards. Every piece of the kit is
-- run through; what has to be solid gets a plain collider: the floors are plain Parts with the stud variant (they
-- are the ground you stand on), and the faces of the huge walls (build step 22b), the wheels' treads and the shops'
-- bodies are unseen Parts. Nothing is see-through that can be seen.
--
-- A plot shows its owner's: the wheel they use (wheelOn, ten looks), a fence by their rebirths (a better one every
-- second rebirth, seven looks: BIBLE.md 4), and their best ball, a gold copy on the post at the gate with its worth.
-- Everybody sees everybody's (the plot is the wealth display). The signs and the cannon's board are not here: each
-- screen draws its own player's (Client/Game/PlotSigns, CannonBoard), so nobody sees another player's.
--   World.plot(n) -> Model?   World.folder() -> Folder?

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunRules = require(Shared:WaitForChild("RunRules"))
local PlotRules = require(Shared:WaitForChild("PlotRules"))
local RebirthRules = require(Shared:WaitForChild("RebirthRules"))
local WorldKit = require(Shared:WaitForChild("WorldKit"))
local CannonRules = require(Shared:WaitForChild("CannonRules"))
local WorldZones = require(Shared:WaitForChild("WorldZones"))
local UIKit = require(Shared:WaitForChild("UIKit")) :: any
local Data = require(script.Parent.Data)

local World = {}

local LAWN = Color3.fromRGB(122, 210, 88) -- the lobby
local WHEELS = 10 -- (the plot wheel's looks in the kit, one a wheel)
local OUT = 700 -- the ground runs this far out every way (past it is only sky: a floor's edge would show)
local FENCES = 7
local CANNON_RED = Color3.fromRGB(255, 74, 61) -- (build step 22c) the cannon's belly, the red of the rest of its barrel
local LOBBY_WALL = 0.83 -- (build step 22b) the lobby's walls: the Farm's cliff pieces at this size (64 to 81 tall)

local root: Folder

-- a plain part: a floor (solid, stud tiles), or an unseen collider behind something seen
local function floor(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Plastic
	p.MaterialVariant = "GAME_Studs"
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = true
	p.CanQuery = true
	p.CanTouch = false
	p.Parent = parent
	return p
end

local function wall(name: string, size: Vector3, cf: CFrame, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1 -- (an unseen collider behind a seen fence, hedge or body)
	p.CastShadow = false
	p.CanCollide = true
	p.CanQuery = true
	p.CanTouch = false
	p.Parent = parent
	return p
end

local function put(name: string, cf: CFrame, parent: Instance, scale: number?): Model
	local m = WorldKit.clone(name, cf, scale)
	m.Parent = parent
	return m
end

-- (build step 22b) a piece standing in the strip beside a field: moved out toward the wall if any of it would reach
-- in past `inner` (a world x distance from the field's middle line at x0), so nothing stands in the herd's field
local function keepOut(m: Model, x0: number, side: number, inner: number)
	local lo = math.huge
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local r, h = p.CFrame, p.Size / 2
			local ex = math.abs(r.XVector.X) * h.X
				+ math.abs(r.YVector.X) * h.Y
				+ math.abs(r.ZVector.X) * h.Z
			lo = math.min(lo, side * (r.Position.X - x0) - ex)
		end
	end
	if lo < inner then
		m:PivotTo(m:GetPivot() + Vector3.new(side * (inner - lo), 0, 0))
	end
end

local function yaw(deg: number): CFrame
	return CFrame.Angles(0, math.rad(deg), 0)
end

-- -------------------------------------------------------------------------------------------------------------------
-- the fields (build step 11a: every zone's field from its data, Shared/WorldZones from config/world.json "zones"; the
-- Sunny Farm was step 6's, and is built the same way): the ground, the huge walls, the cliff, the chute's mouths
-- and pipes, the alpha's den and the dressing round it. Everything is placed from the field's origin (its
-- top-front-middle), so a field up the hill is the same build in another place.

local function field(z: WorldZones.Zone, index: number)
	local f = Instance.new("Folder")
	f.Name = z.id
	f.Parent = root
	local o = z.origin
	local HW, F, B = RunRules.HALF_W, RunRules.FRONT_Z, RunRules.BACK_Z
	local drop = RunRules.dropOf(z.id)
	local function at(x: number, y: number, zz: number): CFrame
		return CFrame.new(o.X + x, o.Y + y, o.Z + zz)
	end
	local function v(x: number, y: number, zz: number): Vector3
		return Vector3.new(o.X + x, o.Y + y, o.Z + zz)
	end
	-- the ground: the field and the land round it, one block whose front face is the cliff down to what is below
	-- (the lobby under the first field; the field in front under each one up the hill, on whose ground it stands)
	local x0, x1, z0 = -OUT, OUT, -OUT
	floor(
		"Ground",
		Vector3.new(x1 - x0, drop, F - z0),
		at((x0 + x1) / 2, -drop / 2, (F + z0) / 2),
		z.ground,
		f
	)

	-- (build step 22b) the edge walls: huge walls up both sides in the zone's own look, from the field's front edge
	-- back to the next zone's cliff (the reference game's designer: "instead of fencing around the areas it should have the huge walls like
	-- the fight bosses for animals game"), each solid along its face; an unseen wall at the field's back edge, which is
	-- open to the cliff behind. The last zone's end has a wall across it.
	local WX = RunRules.WALL_X
	local nxt = WorldZones[index + 1]
	local prev = WorldZones[index - 1]
	local span = if nxt then o.Z - nxt.origin.Z elseif prev then prev.origin.Z - o.Z else 340
	local walls = Instance.new("Folder")
	walls.Name = "Walls"
	walls.Parent = f
	local looks = z.cliffwalls
	local seg = tonumber(WorldKit.attr(looks[1], "Seg")) or 42.5
	local count = math.max(1, math.floor(span / seg + 0.5))
	local step = span / count
	local scale: number? = if math.abs(step - seg) > 0.05 then step / seg else nil
	local rnd = Random.new(z.edge.seed)
	for _, side in { -1, 1 } do
		for k = 0, count - 1 do
			local look = looks[rnd:NextInteger(1, #looks)]
			put(
				look,
				at(side * WX, 0, F - step * (k + 0.5)) * yaw(if side > 0 then 90 else -90),
				walls,
				scale
			)
		end
		wall(
			if side < 0 then "WallLeft" else "WallRight",
			Vector3.new(2, 240, span + 4),
			at(side * (WX + 1), 120, F - span / 2),
			walls
		)
	end
	if not nxt then
		local across = math.ceil((WX + 60) * 2 / seg)
		for k = 0, across - 1 do
			local look = looks[rnd:NextInteger(1, #looks)]
			put(look, at(-across * seg / 2 + seg * (k + 0.5), 0, F - span) * yaw(180), walls)
		end
	end
	local wallH = 30
	wall("WallBack", Vector3.new(WX * 2 + 4, wallH, 2), at(0, wallH / 2, B - 1), f)

	-- the front edge: low walls between the chute's mouths (8 tall, as the grey ones), and a mouth in each gap
	local frontH = 8
	local edges: { number } = { -WX }
	for i = 1, RunRules.MOUTHS do
		local x = RunRules.mouthX(i)
		table.insert(edges, x - RunRules.PIPE_R - 1)
		table.insert(edges, x + RunRules.PIPE_R + 1)
		put(z.mouth, at(x, 0, F + 1.5), f)
	end
	table.insert(edges, WX)
	for k = 1, #edges, 2 do
		local a, b = edges[k], edges[k + 1]
		if b - a > 0.5 then
			local n = math.max(1, math.floor((b - a) / z.wall_len + 0.5))
			for i = 0, n - 1 do
				put(z.wall, at(a + (b - a) * (i + 0.5) / n, 0, F + 0.4), f)
			end
			wall("WallFront", Vector3.new(b - a, frontH, 2), at((a + b) / 2, frontH / 2, F + 1), f)
		end
	end
	-- (build step 22b) the camera's stop across the front edge. The kit's pieces take no raycasts, so RunCamera's clamp
	-- (which looks into the Walls folders) never saw the mouths; this keeps the camera in front of them and the low
	-- walls. The ball rolls through it into a mouth.
	local stop = wall("CamStop", Vector3.new(WX * 2 + 4, 120, 1), at(0, 60, F + 1), walls)
	stop.CanCollide = false

	-- the cliff's face in rock tiles (each 24 wide and as tall as the drop it was built for), plain rock past them
	local w = 24
	local tiles = math.ceil(z.cliff_w * 2 / w)
	for i = 0, tiles - 1 do
		local x = -tiles * w / 2 + (i + 0.5) * w
		put(z.cliff, at(x, -drop, F + 1.2) * yaw(180), f)
	end
	local edge = tiles * w / 2
	for _, side in { -1, 1 } do
		floor(
			"CliffSide",
			Vector3.new(OUT - edge, drop, 2),
			at(side * (edge + OUT) / 2, -drop / 2, F + 1),
			z.rock,
			f
		)
	end

	-- the chute: its pipes are built in place (their numbers are PlotRules' curves, art/world/curves.py)
	local chute = Instance.new("Folder")
	chute.Name = "Chute"
	chute.Parent = f
	for _, name in z.pipes do
		put(name, CFrame.identity, chute)
		-- (build step 22b) each pipe as built must end where the ride's way does (PlotRules' curves, which
		-- art/world/curves.py keeps equal): its ends, as the kit gives them, against the curves
		local want: { Vector3 }? = nil
		local flat = false
		local mi = tonumber(string.match(name, "^pipe_mouth(%d+)$"))
		local pn = tonumber(string.match(name, "^pipe_plot(%d+)$"))
		local um = tonumber(string.match(name, "^pipe_z%d+_mouth(%d+)$"))
		if mi then
			local c = PlotRules.mouthCurve(mi)
			want = { c[1], c[4] }
		elseif pn then
			local c = PlotRules.plotCurve(pn)
			want = { c[1], c[4] }
		elseif um then
			local c = PlotRules.upperMouthCurve(z.id, um)
			want = { c[1], c[4] }
		elseif name == "pipe_collector" then
			-- (its drawn middle sits a little under the ball's way: only along it and out from the cliff)
			local cz = PlotRules.COLLECTOR_Z
			want = {
				Vector3.new(PlotRules.COLLECTOR_X0, 0, cz),
				Vector3.new(PlotRules.COLLECTOR_X1, 0, cz),
			}
			flat = true
		end
		local e1, e2 = WorldKit.attr(name, "End1"), WorldKit.attr(name, "End2")
		if want and typeof(e1) == "Vector3" and typeof(e2) == "Vector3" then
			local k = if flat then Vector3.new(1, 0, 1) else Vector3.one
			local off = math.max(((e1 - want[1]) * k).Magnitude, ((e2 - want[2]) * k).Magnitude)
			if off > 0.6 then
				warn(
					`[World] {name}: its ends are {math.floor(off * 10) / 10} studs off the ride's way (art/world/curves.py and PlotRules)`
				)
			end
		elseif want and not um then
			warn(
				`[World] {name}: the kit gives no ends to check against the ride's way (rebuild the pipes pack)`
			)
		end
	end

	-- the alpha's den (config alphas.den_back_studs and den_across): its pieces in a horseshoe inside the back fence,
	-- open to the field. Run-through like everything else.
	local den = Instance.new("Folder")
	den.Name = "Den"
	den.Parent = f
	local denZ = B + RunRules.ALPHA.den_back_studs
	local denR = RunRules.ALPHA.den_across / 2
	for k = 0, 6 do
		local ang = math.rad(70 + k * 220 / 6) -- (from beside the opening, round the back, to the other side)
		local x, dz = math.sin(ang) * denR, denZ + math.cos(ang) * denR
		put(z.den, CFrame.lookAt(v(x, 0, dz), v(0, 0, denZ)) * yaw(90), den)
	end

	-- the land round the field: its pieces where the data puts them (behind the field, and hills beyond the walls),
	-- and (build step 22b) the edge: big things against each wall and smaller ones in front of them, in the strip
	-- between the field and the wall (Fight for Animals' "models in the floor up against the wall"). Only the sides:
	-- the field's middle is open, for the herd and the ball.
	local land = Instance.new("Folder")
	land.Name = "Land"
	land.Parent = f
	for _, p in z.props do
		put(p[1] :: string, at(p[2] :: number, 0, p[3] :: number) * yaw(p[4] :: number), land)
	end
	local e = z.edge
	local strip = WX - HW
	for _, side in { -1, 1 } do
		local zz = F - rnd:NextNumber(4, 10)
		while zz > F - span + 6 do
			local s = rnd:NextNumber(e.big_scale[1], e.big_scale[2])
			local x = side * (WX - strip * rnd:NextNumber(0.3, 0.42))
			local m = put(
				e.big[rnd:NextInteger(1, #e.big)],
				at(x, 0, zz) * yaw(rnd:NextNumber(0, 360)),
				land,
				s
			)
			keepOut(m, o.X, side, HW + 1.5)
			zz -= rnd:NextNumber(e.big_gap[1], e.big_gap[2])
		end
		zz = F - rnd:NextNumber(8, 16)
		while zz > F - span + 6 do
			local s = rnd:NextNumber(e.small_scale[1], e.small_scale[2])
			local x = side * (HW + strip * rnd:NextNumber(0.12, 0.38))
			local m = put(
				e.small[rnd:NextInteger(1, #e.small)],
				at(x, 0, zz) * yaw(rnd:NextNumber(0, 360)),
				land,
				s
			)
			keepOut(m, o.X, side, HW + 1)
			zz -= rnd:NextNumber(e.small_gap[1], e.small_gap[2])
		end
	end
	f:SetAttribute("Index", index)
end

-- -------------------------------------------------------------------------------------------------------------------
-- the lobby: the floor at the cliff's foot, its huge walls (build step 22b: they replaced the hedges), the BALLS shop
-- (step 22a: no WHEELS shop), the SELL shop (step 23c: where the Daily Ball stand stood), the statue and the update board

local function shop(which: string, parent: Instance)
	local cf = PlotRules.shop(which)
	local name = "shop_" .. which
	local m = Instance.new("Model")
	m.Name = "ShopBalls"
	m:SetAttribute("Shop", which)
	m.Parent = parent
	local body = put(name, cf, m)
	body.Name = "Body"
	-- solid (rule 16): an unseen box round its walls and roof
	wall(
		"Solid",
		Vector3.new(PlotRules.SHOP_W, PlotRules.SHOP_H + 1, PlotRules.SHOP_D),
		cf * CFrame.new(0, (PlotRules.SHOP_H + 1) / 2, PlotRules.SHOP_D / 2),
		m
	)
	-- the word over the counter
	local at = WorldKit.attr(name, "Sign")
	local signCf = cf
		* CFrame.new(if typeof(at) == "Vector3" then at else Vector3.new(0, 14.2, -0.1))
	local board = WorldKit.board("shop_sign", signCf, m, "Sign")
	local g = Instance.new("SurfaceGui")
	g.Name = "Word"
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(760, 760 * board.Size.Y / board.Size.X)
	g.LightInfluence = 0
	g.MaxDistance = 400
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = board
	local tint = Color3.fromRGB(120, 220, 255)
	UIKit.text(g, "BALLS", 120, {
		font = "fat",
		fit = true,
		color = tint,
		size = UDim2.new(1, -40, 1, -24),
		position = UDim2.fromOffset(20, 12),
		name = "Word",
	})
	-- its walk-in ring (Client/Game/Shops sees you in it; the window is step 7)
	local ring = put("ring", CFrame.new(PlotRules.shopRing(which)), m)
	ring.Name = "Ring"
	-- the ladder on its racks: the twelve balls, in order, front step first
	local count = tonumber(WorldKit.attr(name, "SpotCount")) or 0
	for i = 1, math.min(count, 12) do
		local spot = WorldKit.attr(name, "Spot" .. i)
		if typeof(spot) ~= "Vector3" then
			continue
		end
		local p = cf * spot
		local r = 1.35
		put("ball_" .. i, CFrame.new(p + Vector3.new(0, r, 0)) * yaw(i * 37), m, r).Name = "Item"
			.. i
	end
end

-- (build step 23c) the SELL shop where the Daily Ball stand stood (bible 4, "The lobby"; 5.11, "Selling"): the market
-- stall (its coin and its drawer are turned and slid by each screen, Client/Game/SellShop), solid round its deck and
-- its crates (rule 16), the word SELL on the board in its marquee, its walk-in ring in money green, and its shopkeeper
-- on his step behind the counter (each screen turns his head and his flippers)
local function sellShop(parent: Instance)
	local cf = PlotRules.sellShop()
	local m = Instance.new("Model")
	m.Name = "ShopSell"
	m:SetAttribute("Shop", "sell")
	m.Parent = parent
	local body = put("shop_sell", cf, m)
	body.Name = "Body"
	local solid = WorldKit.attr("shop_sell", "Solid")
	local size = if typeof(solid) == "Vector3" then solid else Vector3.new(42, 17, 20)
	wall("Solid", size, cf * CFrame.new(0, size.Y / 2, -1.8 + size.Z / 2), m)
	-- the word, on a plain board inside the marquee's gold frame
	local at = WorldKit.attr("shop_sell", "Sign")
	local wh = WorldKit.attr("shop_sell", "SignSize")
	local board = Instance.new("Part")
	board.Name = "Sign"
	board.Anchored = true
	board.CanCollide = true
	board.CanTouch = false
	board.CanQuery = true
	board.CastShadow = false
	board.Size = if typeof(wh) == "Vector3"
		then Vector3.new(wh.X, wh.Y, 0.1)
		else Vector3.new(21, 4.4, 0.1)
	board.CFrame = cf
		* CFrame.new(if typeof(at) == "Vector3" then at else Vector3.new(0, 19, -2.75))
	board.Color = Color3.fromRGB(26, 92, 50)
	board.Material = Enum.Material.SmoothPlastic
	board.TopSurface = Enum.SurfaceType.Smooth
	board.BottomSurface = Enum.SurfaceType.Smooth
	board.Parent = m
	local g = Instance.new("SurfaceGui")
	g.Name = "Word"
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(760, 760 * board.Size.Y / board.Size.X)
	g.LightInfluence = 0
	g.MaxDistance = 400
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = board
	UIKit.text(g, "SELL", 120, {
		font = "fat",
		fit = true,
		color = Color3.fromRGB(255, 214, 70),
		size = UDim2.new(1, -40, 1, -16),
		position = UDim2.fromOffset(20, 8),
		name = "Word",
	})
	-- its walk-in ring (Client/Game/Shops sees you in it and opens the SELL window)
	local ring = put("ring", CFrame.new(PlotRules.sellRing()), m)
	ring.Name = "Ring"
	for _, p in ring:GetDescendants() do
		if p:IsA("BasePart") then
			p.Color = PlotRules.SELL_GREEN
		end
	end
	-- the shopkeeper, on his step, looking out over the counter
	local keep = WorldKit.attr("shop_sell", "Keeper")
	local keeper = put(
		"shop_keeper",
		cf * CFrame.new(if typeof(keep) == "Vector3" then keep else Vector3.new(0, 2.2, 6.6)),
		m
	)
	keeper.Name = "Keeper"
end

-- (build step 22b) the statue: the best ball popped in this server today (BIBLE.md 5, "Your best ball"), a gold ball on
-- a tall post with its owner's name and its worth on the plate; an empty cup until the day's first pop. It is this
-- server's only (rule 18), and starts again at midnight UTC.
local STATUE = 3 -- (the best ball's post, three times over)
local statue: Model? = nil
local today: { day: string, worth: number, size: number, name: string }? = nil

-- the words of a UIKit.text found by its name: that is its outline's label, with its own (named "Label") inside, and
-- UIKit.setText is given the inner one (the plates showed only their dark outline layer until build step 22b)
local function setWords(box: Instance?, str: string)
	local inner = box and box:FindFirstChild("Label")
	if inner and inner:IsA("TextLabel") then
		UIKit.setText(inner, str)
	elseif box and box:IsA("TextLabel") then
		box.Text = str
	end
end

local function dayKey(): string
	return os.date("!%Y-%j") :: string
end

local function showStatue()
	local m = statue
	if not m then
		return
	end
	local old = m:FindFirstChild("Ball")
	if old then
		old:Destroy()
	end
	local plate = m:FindFirstChild("Plate")
	local who = plate and plate:FindFirstChild("Who", true)
	local worth = plate and plate:FindFirstChild("Worth", true)
	local t = today
	setWords(who, if t then t.name else "BEST BALL TODAY")
	setWords(worth, if t then "$" .. UIKit.short(t.worth) else "")
	if t then
		local cup = (tonumber(WorldKit.attr("best_post", "Cup")) or 4.6) * STATUE
		local d = (1.6 + 0.4 * math.clamp(t.size, 1, 6)) * STATUE
		local cf = m:GetPivot()
		put("ball_13", cf * CFrame.new(0, cup + d / 2 - 0.35 * STATUE, 0), m, d / 2).Name = "Ball"
	end
end

local function statueAt(f: Instance)
	local y = PlotRules.FLOOR_Y
	local F = RunRules.FRONT_Z
	local m = Instance.new("Model")
	m.Name = "Statue"
	local p = Vector3.new(160, y, F + 18)
	local cf = CFrame.lookAt(p, p + Vector3.zAxis)
	local post = WorldKit.clone("best_post", cf, STATUE)
	post.Name = "Post"
	post.Parent = m
	m.WorldPivot = cf
	local at = WorldKit.attr("best_post", "Plate")
	local ps = WorldKit.attr("best_post", "PlateSize")
	local pos = (if typeof(at) == "Vector3" then at else Vector3.new(0, 2.6, -1)) * STATUE
	local size = (if typeof(ps) == "Vector3" then ps else Vector3.new(3, 1.3, 0)) * STATUE
	local plate = Instance.new("Part")
	plate.Name = "Plate"
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanQuery = false
	plate.CanTouch = false
	plate.Transparency = 1 -- (only a place for the words: the plate itself is the post's)
	plate.Size = Vector3.new(size.X, size.Y, 0.05)
	plate.CFrame = cf * CFrame.new(pos.X, pos.Y, pos.Z - 0.2)
	plate.Parent = m
	local g = Instance.new("SurfaceGui")
	g.Name = "Words"
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(400, 400 * size.Y / size.X)
	g.LightInfluence = 0
	g.MaxDistance = 220
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = plate
	local hgt = 400 * size.Y / size.X
	UIKit.text(g, "BEST BALL TODAY", 60, {
		font = "fat",
		fit = true,
		color = Color3.fromRGB(70, 50, 30),
		size = UDim2.new(1, -24, 0, hgt * 0.46),
		position = UDim2.fromOffset(12, 8),
		name = "Who",
	})
	UIKit.text(g, "", 60, {
		font = "fat",
		fit = true,
		color = Color3.fromRGB(214, 150, 20),
		size = UDim2.new(1, -24, 0, hgt * 0.42),
		position = UDim2.fromOffset(12, hgt * 0.5),
		name = "Worth",
	})
	m.Parent = f
	statue = m
	-- the update board beside it: COMING SOON (BIBLE.md 4; the owner's countdown on it is not built yet)
	local bp = Vector3.new(190, y + PlotRules.BOARD_UP + PlotRules.BOARD.Y / 2, F + 8)
	local board = WorldKit.board(
		"board_frame",
		CFrame.lookAt(bp, bp + Vector3.new(-0.35, 0, 1)),
		f,
		"UpdateBoard"
	)
	local bg = Instance.new("SurfaceGui")
	bg.Name = "Words"
	bg.Face = Enum.NormalId.Front
	bg.CanvasSize = Vector2.new(400, 400 * board.Size.Y / board.Size.X)
	bg.LightInfluence = 0
	bg.MaxDistance = 300
	bg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	bg.Parent = board
	local bh = 400 * board.Size.Y / board.Size.X
	UIKit.text(bg, "NEXT UPDATE", 70, {
		font = "fat",
		fit = true,
		color = Color3.fromRGB(255, 214, 70),
		size = UDim2.new(1, -40, 0, bh * 0.2),
		position = UDim2.fromOffset(20, bh * 0.18),
		name = "Title",
	})
	UIKit.text(bg, "COMING SOON", 90, {
		font = "fat",
		fit = true,
		color = Color3.fromRGB(255, 255, 255),
		size = UDim2.new(1, -40, 0, bh * 0.34),
		position = UDim2.fromOffset(20, bh * 0.46),
		name = "Words",
	})
	showStatue()
end

-- a ball was popped (Server/Game/Systems/Run, after it is saved): the statue shows it if it is the day's best here
function World.popped(player: Player, worth: number, size: number)
	local day = dayKey()
	local t = today
	if t and t.day ~= day then
		today = nil
		t = nil
	end
	if t and worth <= t.worth then
		return
	end
	today = { day = day, worth = worth, size = size, name = player.DisplayName }
	showStatue()
end

local function lobby()
	local f = Instance.new("Folder")
	f.Name = "Lobby"
	f.Parent = root
	local F = RunRules.FRONT_Z
	local y = PlotRules.FLOOR_Y
	local hw = PlotRules.LOBBY_HALF_W
	local endZ = PlotRules.LOBBY_END_Z
	-- the floor, one part out under the walls
	local out, back = OUT, OUT
	floor(
		"Floor",
		Vector3.new(out * 2, 4, back - F),
		CFrame.new(0, y - 2, F + (back - F) / 2),
		LAWN,
		f
	)
	-- (build step 22b) huge walls round the home floor, in Fight for Animals' lobby style (Steal a Ride's yard: the
	-- grass sunk between big brown studded dirt cliffs topped with grass), the reference game's designer: "also make the base lobby area have
	-- huge walls around too". The Sunny Farm's cliff pieces, a little smaller, up both sides from the cliff to the back
	-- and across the back past the corners, trees on their tops; each solid along its face (an unseen wall). They
	-- took the place of the hedges and the trees beyond them.
	local walls = Instance.new("Folder")
	walls.Name = "Walls"
	walls.Parent = f
	local looks = { "farm_cliffwall_a", "farm_cliffwall_b", "farm_cliffwall_c" }
	local trees = { "tree_a", "tree_b", "tree_c" }
	local seg = tonumber(WorldKit.attr(looks[1], "Seg")) or 42.5
	local rnd = Random.new(7)
	local wx, wz = hw + 1, endZ + 4 -- (the back stands a little behind the plots' backs: a piece's boulder pokes out)
	local function piece(cf: CFrame, s: number, tree: boolean)
		local look = looks[rnd:NextInteger(1, #looks)]
		put(look, cf, walls, s)
		if tree then
			local top = (tonumber(WorldKit.attr(look, "Top")) or 60) - 4
			put(
				trees[rnd:NextInteger(1, #trees)],
				cf
					* CFrame.new(rnd:NextNumber(-8, 8) * s, top * s, 33 * s)
					* yaw(rnd:NextNumber(0, 360)),
				walls,
				rnd:NextNumber(1.1, 1.5)
			)
		end
	end
	local len = wz - F
	local n = math.max(1, math.floor(len / (seg * LOBBY_WALL) + 0.5))
	local s = len / n / seg
	for _, side in { -1, 1 } do
		for k = 0, n - 1 do
			piece(
				CFrame.new(side * wx, y, F + len * (k + 0.5) / n)
					* yaw(if side > 0 then 90 else -90),
				s,
				k % 2 == 1
			)
		end
		wall(
			if side < 0 then "WallLeft" else "WallRight",
			Vector3.new(2, 200, len),
			CFrame.new(side * (wx + 1), y + 100, F + len / 2),
			walls
		)
	end
	local across = (wx + 36 * s) * 2
	local nb = math.max(1, math.floor(across / (seg * s) + 0.5))
	local sb = across / nb / seg
	for k = 0, nb - 1 do
		piece(CFrame.new(-across / 2 + across * (k + 0.5) / nb, y, wz), sb, k % 2 == 0)
	end
	wall("WallBack", Vector3.new(wx * 2, 200, 2), CFrame.new(0, y + 100, wz + 1), walls)
	-- the shops: BALLS by the cliff, SELL in the middle (build step 23c)
	for _, which in PlotRules.SHOPS do
		shop(which, f)
	end
	sellShop(f)
	-- flowers by the spawns, in front of the walls
	local beds = Instance.new("Folder")
	beds.Name = "Flowers"
	beds.Parent = f
	for _, side in { -1, 1 } do
		for k = 0, 1 do
			put("flower_bed", CFrame.new(side * (hw - 9), y, F + 58 + k * 24) * yaw(90), beds)
		end
	end
	-- (build step 22b) the statue of the best ball popped in this server today and the update board, at the foot of
	-- the cliff across the lobby from the BALLS shop (where the WHEELS shop stood until step 22a)
	statueAt(f)
end

-- -------------------------------------------------------------------------------------------------------------------
-- the plots

-- the wheel of tier t (the parts called Spin* are its drum, which each screen turns while its owner runs: Client/Game
-- Wheel), on its spot, with its unseen treads (solid: wheels are not run through)
local function wheel(n: number, tier: number, m: Model)
	local old = m:FindFirstChild("Wheel")
	if old then
		old:Destroy()
	end
	local w = Instance.new("Model")
	w.Name = "Wheel"
	w:SetAttribute("Tier", tier)
	local spin = Instance.new("Model")
	spin.Name = "Spin"
	spin.Parent = w
	-- (turned a quarter: its open side faces the ring and the camera behind a player, who is seen running inside)
	local src = WorldKit.clone(
		"wheel_" .. tier,
		CFrame.new(PlotRules.at(n, PlotRules.WHEEL_X, 21)) * CFrame.Angles(0, -math.pi / 2, 0)
	)
	for _, p in src:GetChildren() do
		p.Parent = if p.Name:sub(1, 4) == "Spin" then spin else w
	end
	src:Destroy()
	local solid = Instance.new("Model")
	solid.Name = "Solid"
	solid.Parent = w
	local c = PlotRules.wheelCenter(n)
	local R = PlotRules.WHEEL_D / 2
	local planks = 20
	local plankW = 2 * (R + 0.5) * math.tan(math.pi / planks) + 0.2
	for k = 0, planks - 1 do
		local a = k * 2 * math.pi / planks
		local cf = CFrame.new(c) * CFrame.Angles(0, 0, a) * CFrame.new(0, -(R + 0.5), 0)
		wall("Tread", Vector3.new(plankW, 1, 5), cf, solid)
	end
	w.Parent = m
end

local function fence(n: number, look: number, m: Model)
	local old = m:FindFirstChild("Fence")
	if old then
		old:Destroy()
	end
	local f = put("fence_" .. look, CFrame.new(PlotRules.at(n, 0, 0)), m)
	f.Name = "Fence"
	f:SetAttribute("Look", look)
end

-- the best ball: a gold ball in the post's cup (bigger for a bigger ball) and its worth on the plate; an empty cup
-- and no words when there is none yet
local function best(n: number, size: number?, worth: number?, m: Model)
	local post = m:FindFirstChild("BestPost")
	if not post then
		return
	end
	local ball = post:FindFirstChild("Ball")
	if ball then
		ball:Destroy()
	end
	local plate = post:FindFirstChild("Plate")
	local word = plate and plate:FindFirstChild("Worth", true)
	if not size or not worth then
		setWords(word, "")
		return
	end
	local cup = tonumber(WorldKit.attr("best_post", "Cup")) or 4.6
	local d = 1.6 + 0.4 * math.clamp(size, 1, 6)
	local b =
		put("ball_13", PlotRules.bestPost(n) * CFrame.new(0, cup + d / 2 - 0.35, 0), post, d / 2)
	b.Name = "Ball"
	setWords(word, "$" .. UIKit.short(worth))
end

local function bestPost(n: number, m: Model)
	local cf = PlotRules.bestPost(n)
	local post = put("best_post", cf, m)
	post.Name = "BestPost"
	local at = WorldKit.attr("best_post", "Plate")
	local ps = WorldKit.attr("best_post", "PlateSize")
	local pos = if typeof(at) == "Vector3" then at else Vector3.new(0, 2.6, -1)
	local size = if typeof(ps) == "Vector3" then ps else Vector3.new(3, 1.3, 0)
	local plate = Instance.new("Part")
	plate.Name = "Plate"
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanQuery = false
	plate.CanTouch = false
	plate.Transparency = 1 -- (only a place for the words: the plate itself is the post's)
	plate.Size = Vector3.new(size.X, size.Y, 0.05)
	plate.CFrame = cf * CFrame.new(pos.X, pos.Y, pos.Z + 0.1)
	plate.Parent = post
	local g = Instance.new("SurfaceGui")
	g.Name = "Words"
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(300, 300 * size.Y / size.X)
	g.LightInfluence = 0
	g.MaxDistance = 120
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = plate
	UIKit.text(g, "", 64, {
		font = "fat",
		fit = true,
		color = Color3.fromRGB(255, 214, 70),
		size = UDim2.new(1, -16, 1, -12),
		position = UDim2.fromOffset(8, 6),
		name = "Worth",
	})
end

local function plot(n: number, parent: Instance)
	local m = Instance.new("Model")
	m.Name = "Plot" .. n
	m:SetAttribute("Plot", n)
	m.Parent = parent
	put("plot_edge", CFrame.new(PlotRules.at(n, 0, 0)), m).Name = "Edge"
	-- the POP pad: a drum (stood on: the unseen collider is its ground)
	local padAt = PlotRules.pad(n)
	put("pad", CFrame.new(padAt), m).Name = "Pad"
	local col = wall(
		"PopPad",
		Vector3.new(PlotRules.PAD_H, PlotRules.PAD, PlotRules.PAD),
		CFrame.new(padAt + Vector3.new(0, PlotRules.PAD_H / 2, 0))
			* CFrame.Angles(0, 0, math.pi / 2),
		m
	)
	col.Shape = Enum.PartType.Cylinder
	-- the cannon and its ring (both run through), aimed up the lane at the hill. (Build step 22c) the cannon the player
	-- climbs into, with its belly a piece of its own: every screen swells it before the boom (Game/CannonView).
	local cannon = PlotRules.cannon(n)
	put("ring", CFrame.new(cannon), m).Name = "CannonRing"
	local gun = put("big_cannon", CannonRules.cframe(n), m)
	gun.Name = "Cannon"
	local belly = put("big_cannon_belly", CannonRules.bellyCF(n), gun)
	belly.Name = "Belly"
	for _, p in belly:GetDescendants() do
		if p:IsA("BasePart") then
			p.Color = CANNON_RED
		end
	end
	-- the wheel's ring and the wheel (its look is its owner's: looks())
	put("ring", CFrame.new(PlotRules.wheel(n)), m).Name = "WheelRing"
	wheel(n, 1, m)
	fence(n, 1, m)
	bestPost(n, m)
	local animals = Instance.new("Folder")
	animals.Name = "Animals"
	animals.Parent = m
	-- where its owner appears (Server/Game/Systems/Plots points them here)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = PlotRules.spawn(n) + Vector3.new(0, 0.5, 0)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.CanTouch = false
	spawn.Parent = m
end

-- the plot's model in the world (nil before init)
function World.plot(n: number): Model?
	local plots = root and root:FindFirstChild("Plots")
	local m = plots and plots:FindFirstChild("Plot" .. n)
	return if m and m:IsA("Model") then m else nil
end

function World.folder(): Folder?
	return root
end

-- a plot's looks from its owner's save (none: the first wheel, the first fence, an empty cup)
local shown: { [number]: string } = {}
local function looks(n: number)
	local m = World.plot(n)
	if not m then
		return
	end
	local uid = m:GetAttribute("Owner")
	local owner = if type(uid) == "number" then Players:GetPlayerByUserId(uid) else nil
	local d = owner and Data.get(owner)
	local tier = if d then math.clamp(math.floor(tonumber(d.wheelOn) or 1), 1, WHEELS) else 1
	local look = if d then RebirthRules.fence(math.floor(tonumber(d.rebirths) or 0), FENCES) else 1
	local b = d and d.best
	local key = `{tier}|{look}|{if b then b.size else "-"}|{if b then b.worth else "-"}`
	if shown[n] == key then
		return
	end
	shown[n] = key
	local w = m:FindFirstChild("Wheel")
	if not w or w:GetAttribute("Tier") ~= tier then
		wheel(n, tier, m)
	end
	local f = m:FindFirstChild("Fence")
	if not f or f:GetAttribute("Look") ~= look then
		fence(n, look, m)
	end
	best(n, if b then b.size else nil, if b then b.worth else nil, m)
end

function World.init()
	for _, name in { "GAME_World", "GAME_GreyWorld" } do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	-- (Studio's template baseplate and spawn, if a place still has them, would bury the lobby: step 6 took them out
	-- of the place, and they go here too)
	for _, name in { "Baseplate", "SpawnLocation" } do
		local p = workspace:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
	root = Instance.new("Folder")
	root.Name = "GAME_World"
	for i, z in WorldZones do
		field(z, i)
	end
	lobby()
	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	plots.Parent = root
	for n = 1, PlotRules.COUNT do
		plot(n, plots)
	end
	root.Parent = workspace
end

function World.start()
	for n = 1, PlotRules.COUNT do
		local m = World.plot(n)
		if m then
			m:GetAttributeChangedSignal("Owner"):Connect(function()
				looks(n)
			end)
		end
	end
	local function mine(player: Player)
		local n = player:GetAttribute("GAME_Plot")
		if type(n) == "number" then
			looks(n)
		end
	end
	Data.loaded:connect(mine)
	Data.changed:connect(mine)
	-- (the statue starts again at midnight UTC)
	task.spawn(function()
		while true do
			task.wait(60)
			local t = today
			if t and t.day ~= dayKey() then
				today = nil
				showStatue()
			end
		end
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(function()
			for n = 1, PlotRules.COUNT do
				looks(n)
			end
		end)
	end)
end

return World
