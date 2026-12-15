--!strict
-- Lightning: the Lightning Art (the Arts overhaul, 2026-11-08). The brief is docs/ARTS_OVERHAUL.md; this Art's design,
-- beats and captures are docs/arts/lightning.md. The owner: "100X more dramatic ... these affects NEED TO GRAB
-- ATTENTION".
-- Lightning is the one Art that never moves smoothly. A bolt is drawn whole in one frame, holds, goes dark for a frame
-- and re-strikes on a new path; thin violet leaders creep ahead of the big strokes; arcs keep hopping round whatever
-- was struck; every big strike floods the ground with light; and the ground keeps the scars: Lichtenberg figures (the
-- fern a real strike burns into the ground) that glow and cool to soot, and fulgurite glass round the craters. Yellow
-- bolts in violet halos under an indigo storm.
--   z  Lightning Jab     three forks off the left fist (up-left, up-right, a centre thunderclap); the struck point
--                        keeps crackling
--   x  Bolt              a stepped leader, then one fat stroke down the 70-stud line with rings racing along it, a
--                        strike from the sky at its far end and a glowing seam burnt into the ground under it
--   c  Chain Lightning   the arm coils, seeking forks lash the cone; arc() draws the server's chain link by link
--   v  Thunder Judgment  a storm gathers over the circle while the ground sends streamers up, then a colossal pillar
--                        re-striking through the five hits, a crater, fulgurites, smoke and crawling arcs
--   f  Bolt Step         the body becomes a bolt (hidden for everyone) and strikes down where it lands
--   m1                   a jagged crackling trail on the striking limb and a starburst on contact
-- Everything runs on effect time (ArtKit.cue / tickAs / every, FX.after) and is drawn as the caster's (FX.others).
-- Bolts are this module's own pooled Neon cylinders, placed again on every strike (BulkMoveTo); the rest is FX meshes,
-- the kit's rocks and soft smoke sheets. Sounds come from the beats in docs/arts/lightning.md.

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local ArtsRegistry = require(Client.ArtsRegistry)
local FX = require(Client.FX)
local T = require(Client.FXTemplates)
local WaterFX = require(Client.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec

-- ------------------------------------------------------------------ palette (docs/arts/lightning.md)

local WHITE = Color3.new(1, 1, 1)
local CORE = Color3.fromHex("#FFF4B8") -- a bolt's core after its white frames
local VOLT = Color3.fromHex("#FFE14D") -- electric yellow: sheaths, plasma, hot scars
local AMBER = Color3.fromHex("#FFB12E")
local EMBER = Color3.fromHex("#FF6A1A") -- a scar just before it goes dark
local VIOLET = Color3.fromHex("#8A5CFF") -- the halo round every bolt, the ionised channel left behind
local INDIGO = Color3.fromHex("#4B2FB8")
local LEADER = Color3.fromHex("#B49BFF") -- leaders and streamers: faint violet-white
local STORM_LIT = Color3.fromHex("#6A58A8")
local SCORCH = Color3.fromHex("#1C1714")
local FULGURITE = Color3.fromHex("#3A3550")
local DIM = Color3.fromHex("#5A50AA")
local SMOKE = Color3.fromHex("#8E889A")
local BILLOW = Color3.fromRGB(70, 62, 96)
local PRESSURE = Color3.fromHex("#C9BCFF") -- the thunderclap's pressure front (Glass)
local FLOOD = Color3.fromHex("#F4ECFF") -- the light a strike throws on the ground (pale: yellow light washed the bolts out)

local PAL = T.PALETTES.lightning
local UP = Vector3.yAxis
local TAU = math.pi * 2

-- ------------------------------------------------------------------ small helpers

local function rand(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function coin(): number
	return if math.random() < 0.5 then -1 else 1
end

local function randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else UP
end

-- Two unit vectors square to d: sideways, then round it toward up.
local function across(d: Vector3): (Vector3, Vector3)
	local u = if d.Magnitude > 1e-4 then d.Unit else UP
	local side = u:Cross(UP)
	if side.Magnitude < 1e-3 then
		side = u:Cross(Vector3.xAxis)
	end
	side = side.Unit
	return side, side:Cross(u).Unit
end

-- A cylinder's CFrame at p along d (Roblox cylinders run along X).
local function alongX(p: Vector3, d: Vector3): CFrame
	if d.Magnitude < 1e-4 then
		return CFrame.new(p)
	end
	local u = d.Unit
	local up = if math.abs(u.Y) > 0.98 then Vector3.xAxis else UP
	return CFrame.lookAt(p, p + u, up) * CFrame.Angles(0, math.pi / 2, 0)
end

-- The flat way from p toward this client's camera (rings that stand facing whoever watches).
local function toCamera(p: Vector3, fallback: Vector3): Vector3
	local cam = workspace.CurrentCamera
	if not cam then
		return fallback
	end
	local d = cam.CFrame.Position - p
	d = Vector3.new(d.X, 0, d.Z)
	return if d.Magnitude > 1e-3 then d.Unit else fallback
end

-- How much someone else's effect is faded by the opacity setting (0 for this player's own).
local function fadeNow(): number
	return if FX.others then 1 - FX.settings.otherOpacity else 0
end

-- Tickers run inside FX's frame step, where one error would stop every effect: each is guarded.
local warned = false
local function guard(fn: (e: number) -> ()): (e: number) -> ()
	local broken = false
	return function(e: number)
		if broken then
			return
		end
		local ok, err = pcall(fn :: any, e)
		if not ok then
			broken = true
			if not warned then
				warned = true
				warn(`[Lightning] {err}`)
			end
		end
	end
end

-- Lightning lives on glow: hold the bloom up through a strike's window (ArtKit.punch only lifts it for a beat), for
-- the caster fully and for anyone whose camera is near the strike less.
local function bloomUp(c: Ctx, at: Vector3, peak: number, hold: number)
	local k = 1
	if not c.mine then
		local cam = workspace.CurrentCamera
		local d = if cam then (cam.CFrame.Position - at).Magnitude else math.huge
		k = math.clamp(1 - (d - 30) / 60, 0, 1) * 0.6
	end
	if k > 0.05 then
		-- (kept moderate: at a full boost the threshold drops so far that sunlit sand blooms and washes out)
		FX.after(0.17, function()
			ArtKit.bloom(peak * k, 0.05, hold, 0.5)
		end)
	end
end

local NOBODY = Instance.new("Model") -- the caster when the server names none

-- A context for what isn't a cast (hits, server effects, the chain's path).
local function ctxOf(model: Model?, mine: boolean, at: Vector3): Ctx
	return {
		model = model or NOBODY,
		spec = nil :: any,
		dir = Vector3.new(0, 0, -1),
		point = at,
		late = 0,
		mine = mine,
		pal = PAL,
	}
end

local lineParams = RaycastParams.new()
lineParams.FilterType = Enum.RaycastFilterType.Exclude
lineParams.RespectCanCollide = true

-- ------------------------------------------------------------------ bolts (pooled Neon cylinders)

local SEG_CAP = 620 -- live bolt segments at full quality (scaled by the quality setting)
local POOL_MAX = 420
local pool: { Part } = {}
local liveSegs = 0

local function takeSeg(): Part
	liveSegs += 1
	local p = table.remove(pool)
	if p then
		return p
	end
	local q = Instance.new("Part")
	q.Name = "EB_Arc"
	q.Shape = Enum.PartType.Cylinder
	q.Anchored = true
	q.CanCollide = false
	q.CanQuery = false
	q.CanTouch = false
	q.CastShadow = false
	q.Massless = true
	q.Material = Enum.Material.Neon
	q.TopSurface = Enum.SurfaceType.Smooth
	q.BottomSurface = Enum.SurfaceType.Smooth
	return q
end

local function giveSeg(p: Part)
	liveSegs = math.max(0, liveSegs - 1)
	p.Parent = nil
	if #pool < POOL_MAX then
		table.insert(pool, p)
	else
		p:Destroy()
	end
end

local function room(): number
	return SEG_CAP * FX.quality() - liveSegs
end

-- A jagged path from a to b (midpoint displacement: big kinks first, smaller ones between): 2^depth segments.
local function zigzag(a: Vector3, b: Vector3, jag: number, depth: number): { Vector3 }
	local side, lift = across(b - a)
	local pts = { a, b }
	local amp = (b - a).Magnitude * jag
	for _ = 1, depth do
		local nxt = { pts[1] }
		for i = 1, #pts - 1 do
			local m = (pts[i] + pts[i + 1]) * 0.5
			local off = side * (math.random() * 2 - 1) * amp
				+ lift * (math.random() * 2 - 1) * amp * 0.75
			table.insert(nxt, m + off)
			table.insert(nxt, pts[i + 1])
		end
		pts = nxt
		amp *= 0.55
	end
	return pts
end

local function depthFor(len: number, seg: number): number
	return math.clamp(math.floor(math.log(math.max(len / seg, 1), 2) + 0.5), 2, 5)
end

export type ArcOpts = {
	from: Vector3,
	to: Vector3,
	fromPart: BasePart?, -- the start rides this part (keeping from's offset from it)
	toPart: BasePart?,
	path: ((a: Vector3, b: Vector3) -> { Vector3 })?, -- a custom main path, drawn anew each strike (same count)
	width: number, -- the core's thickness (the sheath is 2.6x, the halo 6x)
	life: number?, -- the strikes' window (default 0.2)
	strikes: number?, -- strikes on new paths over the life (default 2)
	jag: number?, -- sideways kinks as a share of the length (default 0.13)
	seg: number?, -- segment length (default about a tenth of the bolt)
	forks: number?,
	reach: number?, -- fork length as a share of the bolt (default 0.3)
	glow: boolean?, -- the violet halo (default true)
	after: number?, -- how long the violet channel lingers after the last strike (default 0.25)
	delay: number?,
	grow: number?, -- the first strike's head races from `from` to `to` over this long (a leader)
	faint: boolean?, -- a leader or streamer: thin violet-white, no white core
	minor: boolean?, -- garnish: refused once the bolts pass 60% of their budget
	hot: Color3?, -- the core after its white frames (default CORE)
}

type Run = {
	pts: { Vector3 },
	u0: number, -- a fork: how far along the main path it leaves from (it rides that point); -1 on the main path
	layers: { { Part } },
	widths: { number },
	kinds: { number }, -- 1 core, 2 sheath, 3 halo
}

-- One bolt: a white-hot core (white for its first two frames, then pale yellow) in a yellow sheath and a violet
-- halo, re-striking on new paths with a dark frame between strikes; the violet channel lingers after the last.
local function arc(o: ArcOpts): boolean
	local delay = o.delay or 0
	if delay > 0.001 then
		-- ends riding a part keep the offset they have now
		local copy = table.clone(o)
		copy.delay = 0
		local fOff = if o.fromPart then o.from - o.fromPart.Position else nil
		local tOff = if o.toPart then o.to - o.toPart.Position else nil
		FX.after(delay, function()
			local fpart, tpart = copy.fromPart, copy.toPart
			if fpart and fOff then
				copy.from = fpart.Position + fOff
			end
			if tpart and tOff then
				copy.to = tpart.Position + tOff
			end
			arc(copy)
		end)
		return true
	end
	local fade = fadeNow()
	if fade > 0.97 then
		return false
	end
	local cap = SEG_CAP * FX.quality()
	if o.minor and liveSegs > cap * 0.6 then
		return false
	end
	local fp, tp = o.fromPart, o.toPart
	local fromOff = if fp then o.from - fp.Position else Vector3.zero
	local toOff = if tp then o.to - tp.Position else Vector3.zero
	local a0, b0 = o.from, o.to
	local len = (b0 - a0).Magnitude
	if len < 0.2 and not o.path then
		return false
	end
	local faint = o.faint == true
	local w = o.width
	local jag = o.jag or 0.13
	local depth = depthFor(len, o.seg or math.clamp(len / 5, 0.9, 5))
	local glow = if o.glow == nil then not o.minor else o.glow
	local nForks = o.forks or 0
	local reach = o.reach or 0.3
	local first: { Vector3 } = if o.path then o.path(a0, b0) else zigzag(a0, b0, jag, depth)
	local nseg = #first - 1
	if nseg < 1 then
		return false
	end
	local fdepth = math.clamp(depth - 2, 1, 2)
	local fseg = 2 ^ fdepth
	local function cost(): number
		local layers = (if faint then 1 else 2) + (if glow then 1 else 0)
		return nseg * layers + nForks * fseg * (if faint then 1 else 2)
	end
	local free = cap - liveSegs
	if cost() > free then
		glow = false
	end
	if cost() > free then
		nForks = 0
	end
	if cost() > free then
		return false
	end
	local widths: { number } = {}
	local kinds: { number } = {}
	if not faint then
		table.insert(widths, w)
		table.insert(kinds, 1)
	end
	table.insert(widths, if faint then w else w * 2.2)
	table.insert(kinds, 2)
	if glow then
		table.insert(widths, if faint then w * 2.6 else w * 4.5)
		table.insert(kinds, 3)
	end
	local hot = o.hot or CORE
	local sheathColor = if faint then LEADER else VOLT
	local haloColor = if faint then INDIGO else VIOLET
	local folder = FX.folder()
	local all: { Part } = {}
	local function newRun(n: number, ws: { number }, ks: { number }, u0: number): Run
		local layers = {}
		for li = 1, #ws do
			local list = {}
			local kind = ks[li]
			local col = if kind == 1 then WHITE elseif kind == 2 then sheathColor else haloColor
			for i = 1, n do
				local s = takeSeg()
				s.Color = col
				s.Transparency = 1
				s.Parent = folder
				list[i] = s
				table.insert(all, s)
			end
			layers[li] = list
		end
		return { pts = {}, u0 = u0, layers = layers, widths = ws, kinds = ks }
	end
	local mainRun = newRun(nseg, widths, kinds, -1)
	local forkW = if faint then { w * 0.7 } else { w * 0.5, w * 1.35 }
	local forkK = if faint then { 2 } else { 1, 2 }
	local forkRuns: { Run } = {}
	for _ = 1, nForks do
		table.insert(forkRuns, newRun(fseg, forkW, forkK, 0))
	end

	local function reFork(run: Run, pts: { Vector3 }, a: Vector3, b: Vector3)
		local n = #pts - 1
		local lo = math.max(2, math.floor(n * 0.12) + 1)
		local hi = math.max(lo, math.min(n, math.ceil(n * 0.88)))
		local i = math.random(lo, hi)
		local origin = pts[math.min(i, #pts)]
		local d = b - a
		local dir = if d.Magnitude > 1e-3 then d.Unit else UP
		local side, lift = across(dir)
		local fd = dir * rand(0.35, 1) + side * rand(-1, 1) + lift * rand(-0.7, 0.9)
		if fd.Magnitude < 1e-3 then
			fd = side
		end
		local flen = d.Magnitude * reach * rand(0.55, 1.25)
		run.pts = zigzag(origin, origin + fd.Unit * flen, jag * 1.4 + 0.05, fdepth)
		run.u0 = (i - 1) / math.max(n, 1)
	end

	local plist: { BasePart } = {}
	local clist: { CFrame } = {}
	local function placeRun(run: Run, da: Vector3, db: Vector3, shifted: boolean)
		local pts = run.pts
		local n = math.min(#pts - 1, #run.layers[1])
		for i = 1, n do
			local p, q = pts[i], pts[i + 1]
			if shifted then
				if run.u0 >= 0 then
					local s = da * (1 - run.u0) + db * run.u0
					p += s
					q += s
				else
					local u1, u2 = (i - 1) / n, i / n
					p += da * (1 - u1) + db * u1
					q += da * (1 - u2) + db * u2
				end
			end
			local d = q - p
			local cf = alongX((p + q) * 0.5, d)
			local L = d.Magnitude
			for li, list in run.layers do
				local part = list[i]
				local wv = run.widths[li]
				part.Size = Vector3.new(L + wv * 0.55, wv, wv)
				table.insert(plist, part)
				table.insert(clist, cf)
			end
		end
	end
	local function shadeRun(run: Run, tc: number, ts: number, th: number, visible: number)
		for li, list in run.layers do
			local kind = run.kinds[li]
			local t = if kind == 1 then tc elseif kind == 2 then ts else th
			t = t + (1 - t) * fade
			for i, part in list do
				part.Transparency = if i > visible then 1 else t
			end
		end
	end
	local function paintCore(run: Run, col: Color3)
		for li, list in run.layers do
			if run.kinds[li] == 1 then
				for _, part in list do
					part.Color = col
				end
			end
		end
	end

	local strikes = math.max(1, math.floor(o.strikes or 2))
	local life = math.max(o.life or 0.2, 0.02)
	local each = life / strikes
	local after = math.max(o.after or 0.25, 0)
	local total = life + after + 0.03
	local grow = o.grow or 0
	local moving = fp ~= nil or tp ~= nil
	local k = -1
	local white = false
	local baseA, baseB = a0, b0
	local done = false
	local function cleanup()
		if done then
			return
		end
		done = true
		for _, s in all do
			giveSeg(s)
		end
		table.clear(all)
	end
	local step = guard(function(e: number)
		if done then
			return
		end
		if e >= total then
			cleanup()
			return
		end
		local a = if fp and fp.Parent then fp.Position + fromOff else baseA
		local b = if tp and tp.Parent then tp.Position + toOff else baseB
		local dirty = moving
		if e < life then
			local kk = math.min(strikes - 1, math.floor(e / each))
			if kk ~= k then
				k = kk
				baseA, baseB = a, b
				if kk == 0 and not moving then
					mainRun.pts = first
				else
					local pth = o.path
					mainRun.pts = if pth then pth(a, b) else zigzag(a, b, jag, depth)
				end
				for _, f in forkRuns do
					reFork(f, mainRun.pts, a, b)
				end
				paintCore(mainRun, WHITE)
				for _, f in forkRuns do
					paintCore(f, WHITE)
				end
				white = true
				dirty = true
			end
		end
		if dirty then
			table.clear(plist)
			table.clear(clist)
			local da, db = a - baseA, b - baseB
			local shifted = moving and (da.Magnitude > 1e-3 or db.Magnitude > 1e-3)
			placeRun(mainRun, da, db, shifted)
			for _, f in forkRuns do
				placeRun(f, da, db, shifted)
			end
			if #plist > 0 then
				workspace:BulkMoveTo(plist, clist, Enum.BulkMoveMode.FireCFrameChanged)
			end
			table.clear(plist)
		end
		local se = e - math.max(k, 0) * each
		if white and se > 0.034 then
			white = false
			paintCore(mainRun, hot)
			for _, f in forkRuns do
				paintCore(f, hot)
			end
		end
		local tc, ts, th
		local visible = nseg
		if e < life then
			local s = se / each
			local bright = if k < strikes - 1 and s > 0.8 then 0 else 1 - 0.45 * math.min(s, 1)
			if faint then
				tc, ts, th = 1, 1 - 0.58 * bright, 1 - 0.16 * bright
			else
				tc, ts, th = 1 - bright, 1 - 0.62 * bright, 1 - 0.15 * bright
			end
			if grow > 0 and k == 0 then
				visible = math.floor(nseg * math.clamp(e / grow, 0, 1)) + 1
			end
		else
			local f = e - life
			local kc = math.max(0, 1 - f / 0.08)
			if faint then
				tc, ts = 1, 1 - 0.5 * kc
			else
				tc, ts = 1 - 0.5 * kc, 1 - 0.35 * kc
			end
			th = math.min(
				1,
				0.87 + 0.13 * math.clamp(f / math.max(after, 0.01), 0, 1) + rand(0, 0.03)
			)
		end
		shadeRun(mainRun, tc, ts, th, visible)
		local fv = if visible < nseg then 0 else math.huge
		for _, f in forkRuns do
			shadeRun(f, tc, ts, th, fv)
		end
	end)
	FX.tick(total + 0.1, step)
	step(0)
	FX.after(total + 0.4, cleanup)
	return true
end

-- A short crackle (garnish).
local function zap(a: Vector3, b: Vector3, w: number, life: number?, glow: boolean?)
	arc({
		from = a,
		to = b,
		width = w,
		life = life or 0.07,
		strikes = 1,
		jag = 0.3,
		glow = glow == true,
		after = 0.03,
		minor = true,
	})
end

-- ------------------------------------------------------------------ the Art's other pieces

-- A white-hot flash cooling to yellow inside a violet glow (and a light flooding the ground if `light`).
local function flash(c: Ctx, at: Vector3, size: number, life: number?, light: number?)
	if not ArtKit.seen(c, at) then
		return
	end
	local l = life or 0.3
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.35,
		toSize = Vector3.one * size,
		color = WHITE,
		toColor = VOLT,
		t = 0,
		toT = 1,
		fadeAt = 0.22,
		life = l,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.7,
		toSize = Vector3.one * size * 1.6,
		color = VIOLET,
		toColor = INDIGO,
		t = 0.84,
		toT = 1,
		life = l * 1.1,
		ease = "out",
	})
	if light then
		ArtKit.light(at, FLOOD, math.min(light, 34), 1.5, l * 2)
	end
end

-- Sparks: white-hot streaks flung out along their flight, falling and cooling to amber.
local function sparks(c: Ctx, at: Vector3, count: number, speed: number, bias: Vector3?)
	if not ArtKit.seen(c, at) then
		return
	end
	local lean = bias or Vector3.new(0, 0.5, 0)
	for _ = 1, ArtKit.n(c, count, at, 2) do
		local d = randomUnit() + lean
		d = if d.Magnitude > 1e-3 then d.Unit else UP
		local v = d * speed * rand(0.55, 1.25)
		local len = rand(0.9, 2)
		FX.mesh("cylinder", {
			cf = alongX(at, v),
			size = Vector3.new(len, 0.17, 0.17),
			toSize = Vector3.new(len * 0.25, 0.08, 0.08),
			color = WHITE,
			toColor = AMBER,
			t = 0,
			toT = 1,
			fadeAt = 0.45,
			life = rand(0.25, 0.55),
			vel = v,
			grav = 55,
		})
	end
end

type RingOpts = {
	color: Color3?,
	toColor: Color3?,
	height: number?,
	t0: number?,
	delay: number?,
	rise: number?, -- studs it climbs along its axis as it grows
	fat: boolean?,
	spin: number?,
	material: Enum.Material?,
}

-- A thunderclap ring racing out round `up` (the Art kit's torus, or the main kit's ring until it loads).
local function ringAt(
	c: Ctx,
	at: Vector3,
	up: Vector3,
	r0: number,
	r1: number,
	life: number,
	o: RingOpts?
)
	if not ArtKit.seen(c, at) then
		return
	end
	local opts: RingOpts = o or {}
	local piece = if opts.fat then "ak_torus_fat" else "ak_torus"
	if not ArtKit.has(piece) then
		piece = "ring"
	end
	local h = opts.height or math.max(0.3, r1 * 0.03)
	local rise = opts.rise
	FX.mesh(piece, {
		cf = ArtKit.along(at, up),
		toCF = if rise then ArtKit.along(at + up.Unit * rise, up) else nil,
		size = Vector3.new(r0 * 2, h, r0 * 2),
		toSize = Vector3.new(r1 * 2, h * 0.4, r1 * 2),
		color = opts.color or VOLT,
		toColor = opts.toColor or INDIGO,
		material = opts.material,
		t = opts.t0 or 0.3,
		toT = 1,
		fadeAt = 0.3,
		life = life,
		ease = "expo",
		spin = opts.spin,
		delay = opts.delay,
	})
end

-- A ring of lightning racing out over the ground: a jagged closed loop re-struck every 0.04 s, each strike wider
-- than the last (it strobes outward), lying just above the ground at `floor`.
local function shockRing(
	c: Ctx,
	floor: Vector3,
	r0: number,
	r1: number,
	life: number,
	w: number,
	segs: number?
)
	if not ArtKit.seen(c, floor) then
		return
	end
	local n = segs or 28
	local born = FX.now()
	arc({
		from = floor,
		to = floor + UP,
		path = function(_a: Vector3, _b: Vector3): { Vector3 }
			local k = math.clamp((FX.now() - born) / life, 0, 1)
			local rr = r0 + (r1 - r0) * (1 - (1 - k) * (1 - k))
			local turn = rand(0, TAU)
			local pts = {}
			for i = 0, n do
				local a = turn + TAU * i / n
				local rj = rr * (1 + rand(-0.1, 0.1))
				table.insert(
					pts,
					floor + Vector3.new(math.cos(a) * rj, 0.25 + rand(0, 0.6), math.sin(a) * rj)
				)
			end
			return pts
		end,
		width = w,
		life = life,
		strikes = math.max(3, math.floor(life / 0.04)),
		glow = false,
		after = 0.1,
	})
end

type ScarOpts = {
	arms: number?,
	width: number?,
	life: number?,
	crawl: number?, -- seconds the figure takes to burn out to its tips
	delay: number?,
	soot: boolean?, -- soot under the main branches (default true)
}

-- A Lichtenberg figure burnt into the ground round g: forking branches glowing yellow, cooling through amber to
-- ember, with soot left under the main ones.
local function scar(c: Ctx, g: FX.Ground, r: number, o: ScarOpts?)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local opts: ScarOpts = o or {}
	local life = opts.life or 2.4
	local crawl = opts.crawl or 0.14
	local delay = opts.delay or 0
	local w0 = opts.width or math.clamp(r * 0.075, 0.28, 1.4)
	local arms = ArtKit.n(c, opts.arms or math.clamp(math.floor(3 + r * 0.25), 3, 9), g.pos, 3)
	local cap =
		ArtKit.n(c, math.floor(8 + math.min(r, 10) * 1.9 + math.max(r - 10, 0) * 1.1), g.pos, 6)
	local soot = opts.soot ~= false
	local base = FX.onGround(g, rand(0, TAU))
	local count = 0
	local function seg(p: Vector2, q: Vector2, w: number, dist: number)
		if count >= cap then
			return
		end
		local d = q - p
		local L = d.Magnitude
		if L < 0.05 then
			return
		end
		count += 1
		local mid = (p + q) * 0.5
		local cf = base * CFrame.new(mid.X, 0.03, mid.Y) * CFrame.Angles(0, math.atan2(d.X, d.Y), 0)
		local wait = delay + crawl * math.clamp(dist / r, 0, 1)
		FX.mesh("block", {
			cf = cf,
			size = Vector3.new(w, 0.06, L + w * 0.6),
			color = VOLT,
			toColor = EMBER,
			t = 0,
			toT = 1,
			fadeAt = 0.4,
			life = life * rand(0.45, 0.65),
			delay = wait,
		})
		if soot and w > math.max(0.3, w0 * 0.55) then
			FX.mesh("block", {
				cf = cf * CFrame.new(0, -0.012, 0),
				size = Vector3.new(w * 2.4, 0.04, L + w),
				color = SCORCH,
				material = Enum.Material.SmoothPlastic,
				t = 0.25,
				toT = 1,
				fadeAt = 0.65,
				life = life * 1.5,
				delay = wait + 0.05,
			})
		end
	end
	local function walk(
		start: Vector2,
		ang0: number,
		length: number,
		width: number,
		forks: number,
		dist0: number
	)
		local p = start
		local ang = ang0
		local remaining = length
		local w = width
		local dist = dist0
		local stepLen = math.max(0.6, r / 6)
		while remaining > 0.05 and count < cap do
			local L = math.min(stepLen * rand(0.6, 1.2), remaining)
			ang += rand(-0.6, 0.6)
			local q = p + Vector2.new(math.sin(ang), math.cos(ang)) * L
			seg(p, q, w, dist)
			dist += L
			remaining -= L
			if forks > 0 and math.random() < 0.42 then
				walk(
					q,
					ang + coin() * rand(0.5, 1.1),
					remaining * rand(0.35, 0.7),
					w * 0.6,
					forks - 1,
					dist
				)
			end
			p = q
			w = math.max(0.12, w * 0.86)
		end
	end
	for i = 1, arms do
		walk(Vector2.zero, TAU * i / arms + rand(-0.3, 0.3), r * rand(0.7, 1.05), w0, 2, 0)
	end
	-- the burnt spot at the heart, and soot round it
	FX.mesh("cylinder", {
		cf = alongX(g.pos + g.normal * 0.06, g.normal),
		size = Vector3.new(0.08, r * 0.15, r * 0.15),
		toSize = Vector3.new(0.08, r * 0.4, r * 0.4),
		color = WHITE,
		toColor = EMBER,
		t = 0.05,
		toT = 1,
		fadeAt = 0.3,
		life = life * 0.4,
		delay = delay,
	})
	FX.mesh("decal", {
		tex = "scorch",
		cf = FX.onGround(g, rand(0, TAU)),
		size = Vector3.new(r * 1.3, 0.05, r * 1.3),
		color = SCORCH,
		t = 0.2,
		toT = 1,
		fadeAt = 0.6,
		life = life * 1.6,
		delay = delay + 0.05,
	})
end

-- A glowing fracture seam burnt along the ground from a to b (ground points), burning out from a, with soot under
-- it and short side cracks.
local function seam(c: Ctx, a: Vector3, b: Vector3, width: number, life: number)
	local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = flat.Magnitude
	if len < 2 or not (ArtKit.seen(c, a) or ArtKit.seen(c, b)) then
		return
	end
	local dir = flat.Unit
	local side = dir:Cross(UP).Unit
	local n = ArtKit.n(c, math.clamp(math.floor(len / 5), 4, 16), a:Lerp(b, 0.5), 4)
	local pts: { Vector3 } = {}
	for i = 0, n do
		local jitter = if i == 0 or i == n then 0 else rand(-0.9, 0.9)
		table.insert(pts, a:Lerp(b, i / n) + side * jitter + UP * 0.04)
	end
	for i = 1, n do
		local p, q = pts[i], pts[i + 1]
		local L = (q - p).Magnitude
		local cf = CFrame.lookAt((p + q) * 0.5, q)
		local wait = 0.06 * i / n
		local w = width * rand(0.75, 1.15)
		FX.mesh("block", {
			cf = cf,
			size = Vector3.new(w, 0.07, L + w * 0.5),
			color = VOLT,
			toColor = EMBER,
			t = 0,
			toT = 1,
			fadeAt = 0.35,
			life = life * rand(0.5, 0.75),
			delay = wait,
		})
		FX.mesh("block", {
			cf = cf * CFrame.new(0, -0.02, 0),
			size = Vector3.new(w * 3, 0.04, L + w),
			color = SCORCH,
			material = Enum.Material.SmoothPlastic,
			t = 0.3,
			toT = 1,
			fadeAt = 0.6,
			life = life * 1.35,
			delay = wait + 0.06,
		})
		if math.random() < 0.35 then
			local tip = p
				+ (side * coin() * rand(0.7, 1.3) + dir * rand(-0.3, 0.6)).Unit * rand(1, 2.6)
			FX.mesh("block", {
				cf = CFrame.lookAt((p + tip) * 0.5, tip),
				size = Vector3.new(w * 0.5, 0.06, (tip - p).Magnitude),
				color = VOLT,
				toColor = EMBER,
				t = 0.1,
				toT = 1,
				fadeAt = 0.3,
				life = life * 0.45,
				delay = wait + 0.03,
			})
		end
	end
end

-- A plasma orb riding a hand: a white-hot heart swelling (slowly, then fast toward the release) in a violet glow.
local function plasma(c: Ctx, part: BasePart?, s0: number, s1: number, life: number)
	if not part or not ArtKit.seen(c, part.Position) then
		return
	end
	FX.mesh("ball", {
		cf = CFrame.new(),
		follow = part,
		size = Vector3.one * s0,
		toSize = Vector3.one * s1,
		color = WHITE,
		toColor = VOLT,
		t = 0.05,
		toT = 1,
		fadeAt = 0.88,
		life = life,
		ease = "in",
	})
	FX.mesh("ball", {
		cf = CFrame.new(),
		follow = part,
		size = Vector3.one * s0 * 2.2,
		toSize = Vector3.one * s1 * 2.3,
		color = VIOLET,
		t = 0.8,
		toT = 1,
		fadeAt = 0.85,
		life = life,
		ease = "in",
	})
end

-- A ring spinning round a hand (Chain Lightning's coil).
local function halo(c: Ctx, part: BasePart?, r: number, life: number)
	if not part or not ArtKit.seen(c, part.Position) then
		return
	end
	local piece = if ArtKit.has("ak_torus") then "ak_torus" else "ring"
	FX.mesh(piece, {
		cf = CFrame.Angles(math.pi / 2, 0, 0),
		follow = part,
		size = Vector3.new(r * 0.6, 0.25, r * 0.6),
		toSize = Vector3.new(r * 2, 0.3, r * 2),
		color = VOLT,
		toColor = VIOLET,
		t = 0.2,
		toT = 1,
		fadeAt = 0.85,
		life = life,
		ease = "out",
		spin = 9,
	})
end

-- Crackles leaping off a part (a charging hand), reaching further as the charge builds.
local function fizz(
	c: Ctx,
	part: BasePart?,
	life: number,
	step: number,
	r0: number,
	r1: number,
	w: number
)
	if not part then
		return
	end
	ArtKit.every(
		c,
		life,
		step,
		guard(function(e: number)
			if not part.Parent then
				return
			end
			local k = e / math.max(life, 0.01)
			local p = part.Position
			local to = p + randomUnit() * (r0 + (r1 - r0) * k) * rand(0.6, 1)
			arc({
				from = p,
				to = to,
				fromPart = part,
				width = w,
				life = 0.07,
				strikes = 1,
				jag = 0.32,
				glow = false,
				after = 0.03,
				minor = true,
			})
		end)
	)
end

-- Arcs crawling along a chain of body parts (up an arm).
local function crawl(c: Ctx, names: { string }, life: number, step: number, w: number)
	local parts: { BasePart } = {}
	for _, name in names do
		local p = ArtKit.part(c, name)
		if p then
			table.insert(parts, p)
		end
	end
	if #parts < 2 then
		return
	end
	ArtKit.every(
		c,
		life,
		step,
		guard(function(_e: number)
			local i = math.random(1, #parts - 1)
			local p, q = parts[i], parts[i + 1]
			if not (p.Parent and q.Parent) then
				return
			end
			arc({
				from = p.Position + randomUnit() * 0.35,
				to = q.Position + randomUnit() * 0.35,
				fromPart = p,
				toPart = q,
				width = w,
				life = 0.06,
				strikes = 1,
				jag = 0.35,
				glow = false,
				after = 0.02,
				minor = true,
			})
		end)
	)
end

local BODY = {
	"Head",
	"UpperTorso",
	"LowerTorso",
	"LeftHand",
	"RightHand",
	"LeftFoot",
	"RightFoot",
	"LeftLowerArm",
	"RightLowerArm",
	"LeftUpperArm",
	"RightUpperArm",
	"LeftLowerLeg",
	"RightLowerLeg",
}

local function bodyOf(model: Model): { BasePart }
	local list: { BasePart } = {}
	for _, name in BODY do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			table.insert(list, p)
		end
	end
	return list
end

-- Electricity crawling over a body: arcs between random pairs of its parts (or points round a body without named
-- parts), each riding the parts it joins, every `step` seconds for `life`.
local function cage(c: Ctx, model: Model, life: number, step: number, w: number, glowShare: number)
	local parts = bodyOf(model)
	local root = FX.rootOf(model)
	local ext = if #parts < 2 and root then model:GetExtentsSize() else Vector3.new(2, 5, 2)
	ArtKit.every(
		c,
		life,
		step,
		guard(function(e: number)
			local k = 1 - e / math.max(life, 0.01)
			local glow = math.random() < glowShare
			local wv = w * (0.55 + 0.45 * k)
			if #parts >= 2 then
				local p = parts[math.random(1, #parts)]
				local q = parts[math.random(1, #parts)]
				if p == q or not (p.Parent and q.Parent) then
					return
				end
				arc({
					from = p.Position + randomUnit() * 0.4,
					to = q.Position + randomUnit() * 0.4,
					fromPart = p,
					toPart = q,
					width = wv,
					life = 0.07,
					strikes = 1,
					jag = 0.28,
					glow = glow,
					after = 0.03,
					minor = true,
				})
			elseif root and root.Parent then
				local half = ext * 0.5
				local rp = root.Position
				local p = rp
					+ Vector3.new(rand(-1, 1) * half.X, rand(-1, 1) * half.Y, rand(-1, 1) * half.Z)
				local q = rp
					+ Vector3.new(rand(-1, 1) * half.X, rand(-1, 1) * half.Y, rand(-1, 1) * half.Z)
				arc({
					from = p,
					to = q,
					fromPart = root,
					toPart = root,
					width = wv,
					life = 0.07,
					strikes = 1,
					jag = 0.28,
					glow = glow,
					after = 0.03,
					minor = true,
				})
			end
		end)
	)
end

local SKELETON = {
	{ "Head", "UpperTorso" },
	{ "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftHand" },
	{ "UpperTorso", "RightHand" },
	{ "LowerTorso", "LeftFoot" },
	{ "LowerTorso", "RightFoot" },
}

-- A body drawn in lightning: arcs between head, chest, hands and feet, re-striking (riding the parts when `ride`).
local function skeleton(c: Ctx, model: Model, life: number, w: number, ride: boolean)
	if not ArtKit.seen(c, (FX.rootOf(model) or { Position = c.point } :: any).Position) then
		return
	end
	for _, pair in SKELETON do
		local p = model:FindFirstChild(pair[1])
		local q = model:FindFirstChild(pair[2])
		if p and q and p:IsA("BasePart") and q:IsA("BasePart") then
			arc({
				from = p.Position,
				to = q.Position,
				fromPart = if ride then p else nil,
				toPart = if ride then q else nil,
				width = w,
				life = life,
				strikes = math.max(2, math.floor(life / 0.045)),
				jag = 0.22,
				after = 0.12,
			})
		end
	end
end

-- Static spitting from the feet into the ground.
local function footStatic(c: Ctx, life: number, step: number)
	local r = ArtKit.root(c)
	if not r then
		return
	end
	local gy = FX.ground(r.Position, c.model).pos.Y
	local feet: { BasePart } = {}
	for _, name in { "LeftFoot", "RightFoot" } do
		local f = ArtKit.part(c, name)
		if f then
			table.insert(feet, f)
		end
	end
	if #feet == 0 then
		return
	end
	ArtKit.every(
		c,
		life,
		step,
		guard(function(_e: number)
			local foot = feet[math.random(1, #feet)]
			if not foot.Parent then
				return
			end
			local p = foot.Position
			local a = rand(0, TAU)
			local d = rand(1.2, 3)
			arc({
				from = p,
				to = Vector3.new(p.X + math.cos(a) * d, gy + 0.05, p.Z + math.sin(a) * d),
				fromPart = foot,
				width = 0.12,
				life = 0.07,
				strikes = 1,
				jag = 0.3,
				after = 0.04,
				minor = true,
			})
		end)
	)
end

-- The struck point left crackling: a plasma knot spitting arcs (and some into the ground) as it dies.
local function knot(c: Ctx, at: Vector3, size: number, life: number, gy: number?)
	if not ArtKit.seen(c, at) then
		return
	end
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size,
		toSize = Vector3.one * size * 0.3,
		color = CORE,
		toColor = VOLT,
		t = 0.05,
		toT = 1,
		fadeAt = 0.55,
		life = life,
		ease = "in",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 2,
		toSize = Vector3.one * size * 1.1,
		color = VIOLET,
		t = 0.9,
		toT = 1,
		fadeAt = 0.4,
		life = life,
		ease = "in",
	})
	ArtKit.every(
		c,
		life,
		0.06,
		guard(function(e: number)
			local k = 1 - e / life
			for _ = 1, if k > 0.5 then 2 else 1 do
				zap(
					at,
					at + randomUnit() * rand(1.1, 2.6) * (0.5 + 0.5 * k),
					0.08 + 0.14 * k,
					0.07,
					math.random() < 0.3
				)
			end
			if gy and math.random() < 0.35 then
				arc({
					from = at,
					to = Vector3.new(at.X + rand(-2.2, 2.2), gy + 0.05, at.Z + rand(-2.2, 2.2)),
					width = 0.1 + 0.14 * k,
					life = 0.08,
					strikes = 1,
					jag = 0.22,
					after = 0.05,
					minor = true,
				})
			end
		end)
	)
end

-- A violet plume of ionised air shooting up off a strike.
local function plume(c: Ctx, at: Vector3, height: number, width: number, life: number)
	if not ArtKit.seen(c, at) then
		return
	end
	FX.mesh("cylinder", {
		cf = alongX(at + UP * height * 0.25, UP),
		toCF = alongX(at + UP * height * 0.6, UP),
		size = Vector3.new(height * 0.5, width, width),
		toSize = Vector3.new(height, width * 1.6, width * 1.6),
		color = VIOLET,
		toColor = INDIGO,
		t = 0.35,
		toT = 1,
		fadeAt = 0.2,
		life = life,
		ease = "out",
	})
	FX.mesh("cylinder", {
		cf = alongX(at + UP * height * 0.2, UP),
		toCF = alongX(at + UP * height * 0.45, UP),
		size = Vector3.new(height * 0.4, width * 0.35, width * 0.35),
		toSize = Vector3.new(height * 0.8, width * 0.2, width * 0.2),
		color = WHITE,
		toColor = VOLT,
		t = 0.05,
		toT = 1,
		fadeAt = 0.1,
		life = life * 0.5,
		ease = "out",
	})
end

-- Fulgurites: glass spikes fused out of the ground round a big strike, erupting white-hot and cooling to dark glass.
local function fulgurites(
	c: Ctx,
	g: FX.Ground,
	r: number,
	count: number,
	life: number,
	delay: number
)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local piece = if ArtKit.has("ak_bolt") then "ak_bolt" else "shard"
	for _ = 1, ArtKit.n(c, count, g.pos, 2) do
		local a = rand(0, TAU)
		local d = rand(r * 0.35, r)
		local p = g.pos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local h = rand(1.8, 3.8)
		local rest = CFrame.new(p)
			* CFrame.Angles(rand(-0.55, 0.55), rand(0, TAU), rand(-0.55, 0.55))
			* CFrame.new(0, h * 0.3, 0)
		local size = Vector3.new(h * 0.3, h, h * 0.3)
		FX.mesh(piece, {
			cf = rest * CFrame.new(0, -h * 0.7, 0),
			toCF = rest,
			size = size,
			color = WHITE,
			toColor = AMBER,
			t = 0,
			toT = 1,
			fadeAt = 0.55,
			life = 0.8,
			ease = "back",
			delay = delay,
		})
		FX.mesh(piece, {
			cf = rest,
			size = size,
			color = FULGURITE,
			material = Enum.Material.Glass,
			t = 0.15,
			toT = 1,
			fadeAt = 0.75,
			life = life,
			delay = delay + 0.55,
		})
	end
end

local function smoke(c: Ctx, at: Vector3, count: number, scale: number)
	ArtKit.sheet(
		c,
		at + UP * 1.4,
		T.fireSmoke,
		math.max(1, math.floor(count * 0.6)),
		SMOKE,
		scale * 0.7
	)
end

-- A struck body, electrocuted: arcs crawl over it between its parts and it strobes yellow (a Highlight flicker).
-- One per body: a hit on a body already crackling extends it (an ultimate's five pulses on a crowd would otherwise
-- stack five cages and five Highlights on every victim, and Roblox draws at most 31 Highlights).
type Shock = {
	untilT: number,
	born: number,
	step: number,
	w: number,
	nextAt: number,
	parts: { BasePart },
	root: BasePart?,
	ext: Vector3,
	h: Highlight?,
	opacity: number,
	others: boolean,
}
local shocks: { [Model]: Shock } = {}

local function electrocute(c: Ctx, model: Model, life: number, arcs: number, w: number)
	local now = FX.now()
	local step = 0.12 / math.max(arcs, 1)
	local live = shocks[model]
	if live then
		live.untilT = math.max(live.untilT, now + life)
		live.w = math.max(live.w, w)
		live.step = math.min(live.step, step)
		return
	end
	local root = FX.rootOf(model)
	if not ArtKit.seen(c, if root then root.Position else c.point) then
		return
	end
	local parts = bodyOf(model)
	local h = Instance.new("Highlight")
	h.FillColor = WHITE
	h.OutlineColor = VIOLET
	h.FillTransparency = 1
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = FX.folder()
	local s: Shock = {
		untilT = now + life,
		born = now,
		step = step,
		w = w,
		nextAt = 0,
		parts = parts,
		root = root,
		ext = if #parts < 2 and root then model:GetExtentsSize() else Vector3.new(2, 5, 2),
		h = h,
		opacity = if c.mine then 1 else FX.settings.otherOpacity,
		others = not c.mine,
	}
	shocks[model] = s
	local handle: FX.TickHandle? = nil
	local function finish()
		if shocks[model] == s then
			shocks[model] = nil
		end
		local hl = s.h
		if hl then
			s.h = nil
			hl:Destroy()
		end
		if handle then
			handle.stop()
		end
	end
	handle = FX.tick(
		math.huge,
		guard(function(e: number)
			local t = FX.now()
			if t >= s.untilT or model.Parent == nil then
				finish()
				return
			end
			local k = math.clamp((s.untilT - t) / math.max(s.untilT - s.born, 0.05), 0, 1)
			-- the strobe: white for the first frames, then yellow flickering on and off
			local hl = s.h
			if hl then
				local on = math.floor(e / 0.035) % 2 == 0
				hl.FillColor = if e < 0.07 then WHITE else VOLT
				hl.FillTransparency = 1 - (if on then 0.75 else 0.2) * math.max(k, 0.25) * s.opacity
				hl.OutlineTransparency = 1 - 0.8 * math.max(k, 0.25) * s.opacity
			end
			if e < s.nextAt then
				return
			end
			s.nextAt = e + s.step / math.max(FX.quality(), 0.35)
			local prev = FX.others
			FX.others = s.others
			local wv = s.w * (0.55 + 0.45 * k)
			local glowArc = math.random() < 0.4
			local ps = s.parts
			if #ps >= 2 then
				local p = ps[math.random(1, #ps)]
				local q = ps[math.random(1, #ps)]
				if p ~= q and p.Parent and q.Parent then
					arc({
						from = p.Position + randomUnit() * 0.4,
						to = q.Position + randomUnit() * 0.4,
						fromPart = p,
						toPart = q,
						width = wv,
						life = 0.07,
						strikes = 1,
						jag = 0.28,
						glow = glowArc,
						after = 0.03,
						minor = true,
					})
				end
			else
				local r = s.root
				if r and r.Parent then
					local half = s.ext * 0.5
					local rp = r.Position
					arc({
						from = rp + Vector3.new(
							rand(-1, 1) * half.X,
							rand(-1, 1) * half.Y,
							rand(-1, 1) * half.Z
						),
						to = rp + Vector3.new(
							rand(-1, 1) * half.X,
							rand(-1, 1) * half.Y,
							rand(-1, 1) * half.Z
						),
						fromPart = r,
						toPart = r,
						width = wv,
						life = 0.07,
						strikes = 1,
						jag = 0.28,
						glow = glowArc,
						after = 0.03,
						minor = true,
					})
				end
			end
			FX.others = prev
		end)
	)
	FX.after(life + 6, function()
		-- a safety net: a body whose extensions stopped coming is let go
		if shocks[model] == s and FX.now() >= s.untilT then
			finish()
		end
	end)
end

-- A bolt slamming down from `height` up onto a ground point.
local function skyStrike(at: Vector3, height: number, w: number, life: number, forks: number)
	arc({
		from = at + Vector3.new(rand(-3, 3), height, rand(-3, 3)),
		to = at,
		width = w,
		life = life,
		strikes = 3,
		jag = 0.1,
		seg = height / 8,
		forks = forks,
		reach = 0.25,
		after = 0.45,
	})
end

-- A starburst of forks spraying across the line round a contact point.
local function starburst(at: Vector3, fwd: Vector3, n: number, len: number, w: number)
	local side, lift = across(fwd)
	local spin = rand(0, TAU)
	for i = 1, n do
		local a = spin + TAU * i / n + rand(-0.25, 0.25)
		local d = side * math.cos(a) + lift * math.sin(a) + fwd * rand(0.15, 0.55)
		arc({
			from = at,
			to = at + d.Unit * len * rand(0.7, 1),
			width = w,
			life = 0.16,
			strikes = 2,
			jag = 0.24,
			seg = len / 4,
			forks = if n > 4 then 1 else 0,
			reach = 0.4,
			glow = i % 2 == 1,
			after = 0.12,
		})
	end
end

-- ------------------------------------------------------------------ Z: Lightning Jab

local JAB = {
	{ side = -5, up = 3.2, forks = 3, flash = 3.4, ring = 3.2, burst = 4 },
	{ side = 5, up = 2.6, forks = 3, flash = 3.4, ring = 3.2, burst = 4 },
	{ side = 0.8, up = 1.7, forks = 4, flash = 5.5, ring = 5.5, burst = 6 },
}

local function jab(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local times = spec.strikes or ArtKit.pulses(spec)
	-- the fist charges: a plasma knot, arcs up the arm, static from the feet
	ArtKit.cue(c, 0, function()
		ArtKit.charge(c, { color = VOLT, seconds = hitAt, strength = 0.6 })
		local lh = ArtKit.part(c, "LeftHand")
		plasma(c, lh, 0.5, 1.4, hitAt + 0.04)
		fizz(c, lh, hitAt, 0.05, 1, 2.4, 0.13)
		crawl(c, { "LeftHand", "LeftLowerArm", "LeftUpperArm", "UpperTorso" }, hitAt, 0.045, 0.12)
		fizz(c, ArtKit.part(c, "RightHand"), hitAt, 0.11, 0.8, 1.6, 0.1)
		footStatic(c, hitAt, 0.07)
	end)
	-- pre-sparks
	ArtKit.cue(c, math.max(0, hitAt - 0.08), function()
		if not ArtKit.root(c) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local from = ArtKit.hand(c, "LeftHand")
		for s = -1, 1, 2 do
			zap(from, from + fwd * 3.2 + right * s * 1.4 + UP * rand(0.2, 1), 0.16, 0.08, true)
		end
	end)
	-- three forks: up-left, up-right, then the centre thunderclap
	for i, t in times do
		local aim = JAB[math.min(i, #JAB)]
		local big = i == #times
		ArtKit.cue(c, t, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local fwd, right = ArtKit.basis(c)
			local from = ArtKit.hand(c, "LeftHand")
			local to = r.Position + fwd * 9 + right * aim.side + UP * aim.up
			if not ArtKit.seen(c, to) then
				return
			end
			arc({
				from = from,
				to = to,
				width = if big then 0.5 else 0.42,
				life = 0.24,
				strikes = 3,
				jag = 0.14,
				seg = (to - from).Magnitude / 8,
				forks = aim.forks,
				reach = 0.45,
				after = 0.45,
			})
			-- the contact crackles out in every direction round the struck point
			starburst(
				to,
				(to - from).Unit,
				aim.burst,
				if big then 4.2 else 3,
				if big then 0.32 else 0.26
			)
			flash(c, to, aim.flash, 0.3, if big then 26 else nil)
			ringAt(c, to, toCamera(to, -fwd), 0.8, aim.ring, 0.42, { height = 0.3, t0 = 0.45 })
			sparks(c, to, if big then 12 else 6, 26, fwd * 0.5 + UP * 0.4)
			if not big then
				ArtKit.punch(c, to, "light")
				return
			end
			local g = FX.ground(to, c.model)
			shockRing(c, g.pos, 1, 11, 0.45, 0.22, 18)
			ArtKit.punch(c, to, "skill", VOLT)
			bloomUp(c, to, 0.45, 0.3)
			ArtKit.dome(
				c,
				{ at = to - UP * 0.5, r0 = 1, r1 = 6, life = 0.35, color = PRESSURE, t0 = 0.8 }
			)
			knot(c, to, 1, 1.5, g.pos.Y)
			scar(c, g, 5, { life = 2.2 })
			fizz(c, ArtKit.part(c, "LeftHand"), 0.7, 0.08, 0.6, 1.4, 0.1)
			FX.after(0.25, function()
				smoke(c, g.pos + UP * 0.5, 3, 2.2)
			end)
			FX.after(0.8, function()
				smoke(c, g.pos + UP * 0.5, 2, 2.6)
			end)
		end)
	end
end

-- ------------------------------------------------------------------ X: Bolt

local function boltMove(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	-- the hand gathers: a plasma orb, bolts leaping into it from all round
	ArtKit.cue(c, 0, function()
		ArtKit.charge(c, { color = VOLT, seconds = hitAt, strength = 0.7 })
		local rh = ArtKit.part(c, "RightHand")
		plasma(c, rh, 0.4, 2, hitAt + 0.03)
		local r = ArtKit.root(c)
		if not (r and rh) then
			return
		end
		local gy = FX.ground(r.Position, c.model).pos.Y
		local center = r.Position
		ArtKit.every(
			c,
			hitAt,
			0.05,
			guard(function(e: number)
				if not rh.Parent then
					return
				end
				local k = e / hitAt
				for _ = 1, 1 + math.floor(k * 1.6) do
					local a = rand(0, TAU)
					local src = center + Vector3.new(math.cos(a), 0, math.sin(a)) * rand(4, 7)
					src = if math.random() < 0.45
						then Vector3.new(src.X, gy + 0.05, src.Z)
						else src + UP * rand(-1.5, 4)
					arc({
						from = src,
						to = rh.Position,
						toPart = rh,
						width = 0.1 + 0.08 * k,
						life = 0.08,
						strikes = 1,
						jag = 0.2,
						after = 0.05,
						minor = true,
					})
				end
			end)
		)
		footStatic(c, hitAt, 0.08)
	end)
	-- the stepped leader creeps out along the line
	ArtKit.cue(c, math.max(0, hitAt - 0.18), function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local tip = r.Position + UP * 1.4 + fwd * 1.5
		for s = 1, 7 do
			local nextTip = tip
				+ fwd * rand(5.5, 7)
				+ right * rand(-1.2, 1.2)
				+ UP * rand(-0.5, 0.5)
			local wait = (s - 1) * 0.024
			local remain = math.max(0.06, 0.2 - wait)
			arc({
				from = tip,
				to = nextTip,
				width = 0.26,
				faint = true,
				glow = false,
				life = remain,
				strikes = math.max(1, math.floor(remain / 0.04)),
				jag = 0.22,
				forks = if s % 2 == 0 then 1 else 0,
				reach = 0.7,
				after = 0.02,
				delay = wait,
			})
			tip = nextTip
		end
	end)
	-- the orb flares and a ring snaps in, a beat before the stroke
	ArtKit.cue(c, math.max(0, hitAt - 0.04), function()
		local p = ArtKit.hand(c, "RightHand")
		local fwd = ArtKit.basis(c)
		flash(c, p, 2.4, 0.12)
		ringAt(c, p, -fwd, 3, 0.6, 0.12, { height = 0.4 })
	end)
	-- the stroke
	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local from = ArtKit.hand(c, "RightHand") + fwd * 0.6
		lineParams.FilterDescendantsInstances = { c.model, FX.folder() }
		local wall = workspace:Raycast(from, fwd * spec.range, lineParams)
		local to = if wall then wall.Position else from + fwd * spec.range
		local len = (to - from).Magnitude
		if not (ArtKit.seen(c, from) or ArtKit.seen(c, to)) then
			return
		end
		-- one stroke in two halves sharing a kink: finely broken near the camera, coarser far off
		local mid = from:Lerp(to, math.min(0.3, 18 / math.max(len, 1)))
			+ right * rand(-0.8, 0.8)
			+ UP * rand(-0.4, 0.6)
		arc({
			from = from,
			to = mid,
			width = 0.55,
			life = 0.65,
			strikes = 5,
			jag = 0.16,
			seg = 1.2,
			forks = 3,
			reach = 0.45,
			after = 1.2,
		})
		arc({
			from = mid,
			to = to,
			width = 0.6,
			life = 0.65,
			strikes = 5,
			jag = 0.05,
			seg = 5,
			forks = 3,
			reach = 0.2,
			after = 1.2,
		})
		-- forks diving into the ground along the line
		for _ = 1, 2 do
			local p = from:Lerp(to, rand(0.2, 0.75))
			local gp = FX.ground(p + right * rand(-3, 3), c.model)
			arc({
				from = p,
				to = gp.pos,
				width = 0.3,
				life = 0.32,
				strikes = 2,
				jag = 0.2,
				seg = 1.3,
				glow = false,
				after = 0.35,
			})
			sparks(c, gp.pos + UP * 0.3, 6, 20)
		end
		-- thunderclap rings racing out along the line (concentric from behind)
		for i, d in { 16, 30, 48 } do
			if d < len - 2 then
				ringAt(
					c,
					from + fwd * d,
					-fwd,
					1.5,
					6,
					0.45,
					{ height = 0.25, t0 = 0.4, delay = (i - 1) * 0.03 }
				)
			end
		end
		flash(c, from, 3.6, 0.22)
		ringAt(c, from, -fwd, 0.8, 4.5, 0.3, { height = 0.3 })
		-- the release crackles out round the hand, past the body's outline
		starburst(from, fwd, 3, 3.8, 0.26)
		ArtKit.punch(c, from, "heavy", VOLT)
		bloomUp(c, from, 0.55, 0.45)
		-- the far end: a towering strike from the sky on the same frame
		local ge = FX.ground(to, c.model)
		local endAt = ge.pos
		arc({
			from = endAt + Vector3.new(rand(-4, 4), 64, rand(-4, 4)),
			to = endAt,
			width = 0.95,
			life = 0.45,
			strikes = 3,
			jag = 0.08,
			seg = 6,
			forks = 3,
			reach = 0.22,
			after = 0.6,
		})
		flash(c, endAt + UP * 1.5, 12, 0.42, 40)
		-- two more strikes land round it a beat later: the far end is a storm, not a point
		for j = 1, 2 do
			local a = rand(0, TAU)
			local gp = FX.ground(
				endAt + Vector3.new(math.cos(a), 0, math.sin(a)) * rand(4, 7) + UP * 3,
				c.model
			).pos
			arc({
				from = gp + Vector3.new(rand(-5, 5), 48, rand(-5, 5)),
				to = gp,
				width = 0.6,
				life = 0.3,
				strikes = 2,
				jag = 0.09,
				seg = 6,
				forks = 2,
				reach = 0.2,
				glow = false,
				after = 0.4,
				delay = 0.05 * j,
			})
			FX.after(0.05 * j, function()
				flash(c, gp + UP, 4, 0.25)
				sparks(c, gp, 5, 20)
			end)
		end
		ArtKit.dome(c, { at = endAt, r0 = 2, r1 = 16, life = 0.55, color = PRESSURE, t0 = 0.8 })
		shockRing(c, endAt, 2, 24, 0.5, 0.3, 20)
		ringAt(c, endAt + UP * 0.2, UP, 2, 30, 0.75, { height = 0.4, delay = 0.05 })
		plume(c, endAt, 30, 3.5, 0.8)
		WaterFX.rocks({
			at = endAt + UP * 0.5,
			dir = UP,
			speed = 36,
			count = ArtKit.n(c, 10, endAt, 4),
			size = 1,
			spread = 0.75,
			color = ge.color,
			ignore = c.model,
		})
		scar(c, ge, 8, { life = 3 })
		fulgurites(c, ge, 4.5, 6, 3, 0.12)
		-- the seam burnt under the whole bolt
		local g0 = FX.ground(r.Position + fwd * 1.5, c.model)
		seam(c, g0.pos, endAt, 0.5, 2.6)
		-- the ionised channel: arcs hopping along the line
		ArtKit.every(
			c,
			1.7,
			0.1,
			guard(function(_e: number)
				local u = rand(0, 1)
				local p = from:Lerp(to, u)
				local q = from:Lerp(to, math.clamp(u + rand(5, 9) / math.max(len, 1), 0, 1))
				arc({
					from = p + randomUnit() * 0.6,
					to = q + randomUnit() * 0.6,
					width = 0.16,
					life = 0.08,
					strikes = 1,
					jag = 0.2,
					after = 0.06,
					minor = true,
				})
			end)
		)
		-- the far end keeps crackling
		ArtKit.every(
			c,
			2.1,
			0.07,
			guard(function(_e: number)
				arc({
					from = ArtKit.inDisc(endAt, 5) + UP * rand(0, 2.5),
					to = ArtKit.inDisc(endAt, 5) + UP * rand(0, 0.4),
					width = 0.2,
					life = 0.08,
					strikes = 1,
					jag = 0.25,
					glow = math.random() < 0.5,
					after = 0.05,
					minor = true,
				})
			end)
		)
		for i = 1, 3 do
			FX.after(0.4 + i * 0.3, function()
				smoke(c, g0.pos:Lerp(endAt, rand(0.15, 1)), 2, 2.4)
			end)
		end
	end)
end

-- ------------------------------------------------------------------ C: Chain Lightning

-- A ring of lightning coiling round the body at chest height, re-struck every 0.05 s and turning (Chain
-- Lightning's charge).
local function coil(c: Ctx, life: number)
	local r = ArtKit.root(c)
	if not r or not ArtKit.seen(c, r.Position) then
		return
	end
	local n = 14
	arc({
		from = r.Position,
		to = r.Position + UP,
		fromPart = r,
		toPart = r,
		path = function(a: Vector3, _b: Vector3): { Vector3 }
			local pts = {}
			local turn = FX.now() * 7
			for i = 0, n do
				local ang = turn + TAU * i / n
				local rr = 2.5 + rand(-0.35, 0.35)
				table.insert(
					pts,
					a + Vector3.new(math.cos(ang) * rr, 0.5 + rand(-0.5, 0.5), math.sin(ang) * rr)
				)
			end
			return pts
		end,
		width = 0.17,
		life = life,
		strikes = math.max(2, math.floor(life / 0.05)),
		glow = false,
		after = 0.08,
	})
end

local function chainCast(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	-- the arm coils: a plasma orb with a spinning ring, arcs winding up the arm, a ring of lightning round the body
	ArtKit.cue(c, 0, function()
		ArtKit.charge(c, { color = VOLT, seconds = hitAt, strength = 0.7 })
		local rh = ArtKit.part(c, "RightHand")
		plasma(c, rh, 0.4, 1.8, hitAt + 0.04)
		halo(c, rh, 1.5, hitAt + 0.04)
		crawl(
			c,
			{ "RightHand", "RightLowerArm", "RightUpperArm", "UpperTorso" },
			hitAt,
			0.035,
			0.14
		)
		cage(c, c.model, hitAt, 0.07, 0.12, 0.2)
	end)
	ArtKit.cue(c, 0.08, function()
		coil(c, math.max(0.1, hitAt - 0.06))
	end)
	ArtKit.cue(c, math.max(0, hitAt - 0.08), function()
		if not ArtKit.root(c) then
			return
		end
		local p = ArtKit.hand(c, "RightHand")
		local fwd, right = ArtKit.basis(c)
		for i = 1, 3 do
			zap(
				p,
				p + fwd * rand(2.5, 3.5) + right * (i - 2) * 1.2 + UP * rand(-0.3, 0.8),
				0.16,
				0.08,
				true
			)
		end
	end)
	-- the release: seeking forks lash out across the cone (the chain itself is arc(), from the server's path)
	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local from = ArtKit.hand(c, "RightHand")
		flash(c, from, 3.5, 0.28, 24)
		ringAt(c, from, -fwd, 1, 5, 0.35, { height = 0.3, t0 = 0.3 })
		starburst(from, fwd, 4, 3.6, 0.26)
		ArtKit.punch(c, from, "heavy", VOLT)
		bloomUp(c, from, 0.5, 0.35)
		for i = 1, 6 do
			local yaw = math.rad(-35 + 70 * (i - 1) / 5 + rand(-5, 5))
			local d = (fwd * math.cos(yaw) + right * math.sin(yaw) + UP * rand(-0.12, 0.16)).Unit
			local reachLen = rand(13, 28)
			local tip = from + d * reachLen
			local wait = rand(0, 0.05)
			arc({
				from = from,
				to = tip,
				width = 0.42,
				life = 0.42,
				strikes = 3,
				jag = 0.15,
				seg = reachLen / 7,
				forks = 1,
				reach = 0.35,
				glow = i % 2 == 0,
				after = 0.3,
				delay = wait,
			})
			FX.after(wait + 0.05, function()
				sparks(c, tip, 4, 14)
				flash(c, tip, 1.8, 0.2)
			end)
		end
		fizz(c, ArtKit.part(c, "RightHand"), 0.9, 0.07, 0.6, 1.6, 0.11)
		scar(c, FX.ground(r.Position, c.model), 4, { life = 2, soot = false })
	end)
end

-- One link of the chain landing on a victim (b is the victim's eye height).
local function link(c: Ctx, a: Vector3, b: Vector3, i: number, last: boolean)
	if not (ArtKit.seen(c, a) or ArtKit.seen(c, b)) then
		return
	end
	local grow = 1 + 0.15 * (i - 1)
	local ends = i == 1 or last
	local len = (b - a).Magnitude
	arc({
		from = a,
		to = b,
		width = 0.46 * grow,
		life = 0.45,
		strikes = 4,
		jag = 0.14,
		seg = math.max(1, len / 8),
		forks = 3,
		reach = 0.3,
		glow = ends,
		after = 0.2,
	})
	-- the two stay tethered a moment
	arc({
		from = a,
		to = b,
		width = 0.24,
		faint = true,
		glow = false,
		life = 1,
		strikes = 12,
		jag = 0.2,
		after = 0.15,
		delay = 0.45,
		minor = true,
	})
	flash(c, b, 5 * (0.85 + 0.15 * grow), 0.3, if last then 30 else nil)
	ringAt(c, b, toCamera(b, UP), 1, 4.5, 0.4, { height = 0.3, t0 = 0.35 })
	sparks(c, b, 6, 24)
	-- a cage over where the body stands (the victim's own hit() draws one on its parts for the caster and victim)
	local body = b - UP * 1.5
	ArtKit.every(
		c,
		0.7,
		0.08,
		guard(function(e: number)
			local k = math.max(0, 1 - e / 0.7)
			local p = body + Vector3.new(rand(-1.1, 1.1), rand(-2.4, 2), rand(-1.1, 1.1))
			local q = body + Vector3.new(rand(-1.1, 1.1), rand(-2.4, 2), rand(-1.1, 1.1))
			arc({
				from = p,
				to = q,
				width = 0.12 + 0.12 * k,
				life = 0.07,
				strikes = 1,
				jag = 0.3,
				after = 0.03,
				minor = true,
			})
		end)
	)
	local g = FX.ground(b, c.model)
	if ends then
		scar(c, g, 4, { life = 2, soot = false })
	end
	if i == 1 then
		ArtKit.punch(c, b, "light")
	end
	if last then
		arc({
			from = g.pos + Vector3.new(rand(-2, 2), 26, rand(-2, 2)),
			to = g.pos,
			width = 0.7,
			life = 0.35,
			strikes = 3,
			jag = 0.1,
			seg = 3.3,
			forks = 2,
			reach = 0.25,
			after = 0.45,
		})
		shockRing(c, g.pos, 1, 12, 0.4, 0.22, 18)
		ArtKit.punch(c, b, "skill", VOLT)
	end
end

-- The server's chain path (Net.Arc): each link lands chainJumpSeconds (0.08) after the last, from server time `at`.
local function chainArc(points: { Vector3 }, at: number, caster: Instance?, _move: string)
	if type(points) ~= "table" or #points < 2 then
		return
	end
	local model = if caster and caster:IsA("Model") then caster else nil
	local mine = model ~= nil and FX.isMine(model)
	local c = ctxOf(model, mine, points[1])
	local lead = at - workspace:GetServerTimeNow()
	local prev = FX.others
	FX.others = not mine
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local last = i == #points - 1
		FX.after(math.max(0, lead + (i - 1) * 0.08), function()
			local ok, err = pcall(function()
				local from = a
				if i == 1 and model then
					local hand = FX.partOf(model, "RightHand")
					from = if hand then hand.Position else a
				end
				link(c, from, b, i, last)
			end)
			if not ok then
				warn(`[Lightning] chain: {err}`)
			end
		end)
	end
	FX.others = prev
end

-- ------------------------------------------------------------------ V: Thunder Judgment

-- The storm's billows: the dust sheet swollen into dark cloud masses that hang and roll (clouds stay soft sheets;
-- solid lumps read as rocks and balloons in the quick check).
local STORM_TPL: FX.Template = {
	texture = FX.tex("dust"),
	flip = { grid = 4, mode = Enum.ParticleFlipbookMode.OneShot },
	life = NumberRange.new(1.6, 2.4),
	speed = NumberRange.new(0.5, 2),
	size = FX.curve({ 0, 9 }, { 1, 24 }),
	transparency = FX.curve({ 0, 0.92 }, { 0.25, 0.3 }, { 0.7, 0.38 }, { 1, 1 }),
	rotation = NumberRange.new(-30, 30),
	rotSpeed = NumberRange.new(-12, 12),
	drag = 1,
	accel = Vector3.new(0, 0.3, 0),
	light = 0,
	zOffset = -2,
}

-- The storm over the circle: dark billows pouring out across the sky over it, lit from inside by violet flashes with
-- crawler bolts along the cloud base; it stops gathering at `breakAt` and its billows drift apart.
local function storm(c: Ctx, floor: Vector3, base: number, r: number, life: number, breakAt: number)
	if not ArtKit.seen(c, floor) then
		return
	end
	local carrier = Instance.new("Part")
	carrier.Name = "EB_Storm"
	carrier.Anchored = true
	carrier.CanCollide = false
	carrier.CanQuery = false
	carrier.CanTouch = false
	carrier.CastShadow = false
	carrier.Transparency = 1
	carrier.Size = Vector3.new(r * 2, 5, r * 2)
	carrier.CFrame = CFrame.new(floor + UP * (base - floor.Y + 3))
	carrier.Parent = FX.folder()
	local billows = FX.stream(carrier, STORM_TPL, 42, BILLOW, breakAt)
	-- a first heave so the sky fills fast
	FX.emit(
		carrier.CFrame,
		STORM_TPL,
		{ area = carrier.Size, count = ArtKit.n(c, 14, floor, 6), color = BILLOW }
	)
	local nextFlash = 0.12
	local done = false
	local function cleanup()
		if done then
			return
		end
		done = true
		billows.stop()
		FX.after(STORM_TPL.life.Max + 0.3, function()
			carrier:Destroy()
		end)
	end
	local function inCloud(): Vector3
		local p = ArtKit.inDisc(floor, r * 0.85)
		return Vector3.new(p.X, base + rand(0, 4), p.Z)
	end
	ArtKit.tickAs(
		c,
		life + 0.1,
		guard(function(e: number)
			if done then
				return
			end
			if e >= life then
				cleanup()
				return
			end
			-- a flash inside, and a crawler along the cloud base
			if e >= nextFlash and e < breakAt + 0.4 then
				nextFlash = e + rand(0.1, 0.22)
				local fp = inCloud()
				local fq = fp + Vector3.new(rand(-14, 14), rand(-1.5, 0), rand(-14, 14))
				FX.mesh("ball", {
					cf = CFrame.new(fp),
					size = Vector3.one * rand(9, 13),
					toSize = Vector3.one * rand(13, 17),
					color = LEADER,
					toColor = INDIGO,
					t = 0.5,
					toT = 1,
					life = 0.16,
				})
				arc({
					from = fp - UP * 1.5,
					to = fq - UP * 1.5,
					width = 0.3,
					life = 0.16,
					strikes = 2,
					jag = 0.16,
					forks = 2,
					reach = 0.35,
					glow = false,
					after = 0.1,
					minor = true,
				})
				if math.random() < 0.3 then
					ArtKit.light(fp - UP * 3, STORM_LIT, 40, 2.5, 0.18)
				end
			end
		end)
	)
	FX.after(life + 0.4, cleanup)
end

-- The pillar's heart: a white-hot line from the ground to `height` in a soft yellow sheath and a faint violet glow
-- (the braided bolts round it carry the lightning), snapping open on the release, flaring on every pulse, swelling
-- on the last, then collapsing to a thread.
local function pillar(c: Ctx, floor: Vector3, height: number, rel: { number })
	if not ArtKit.seen(c, floor) then
		return
	end
	local fade = fadeNow()
	local layers = {
		{ w = 1.6, t = 0, color = CORE },
		{ w = 3.4, t = 0.55, color = VOLT },
		{ w = 15, t = 0.88, color = VIOLET },
	}
	local folder = FX.folder()
	local cf = alongX(floor + UP * height * 0.5, UP)
	local parts: { Part } = {}
	for i, l in layers do
		local p = takeSeg()
		p.Color = l.color
		p.Transparency = 1
		p.Size = Vector3.new(height, 0.5, 0.5)
		p.CFrame = cf
		p.Parent = folder
		parts[i] = p
	end
	local lastRel = rel[#rel] or 0.8
	local collapse0 = lastRel + 0.06
	local life = collapse0 + 0.55
	local done = false
	local function cleanup()
		if done then
			return
		end
		done = true
		for _, p in parts do
			giveSeg(p)
		end
		table.clear(parts)
	end
	local step = guard(function(e: number)
		if done then
			return
		end
		if e >= life then
			cleanup()
			return
		end
		local open = math.clamp(e / 0.06, 0, 1)
		local bump = 0
		local white = e < 0.035
		for i, r in rel do
			if e >= r then
				local since = e - r
				local amp = if i == #rel then 0.75 elseif i == 1 then 0.5 else 0.4
				bump = math.max(bump, amp * math.exp(-since / 0.09))
				if since < 0.035 then
					white = true
				end
			end
		end
		local swell = if e >= lastRel then 1 + 0.45 * math.clamp((e - lastRel) / 0.05, 0, 1) else 1
		local gone = if e >= collapse0 then math.clamp((e - collapse0) / 0.5, 0, 1) else 0
		local shrink = (1 - gone) * (1 - gone)
		local flick = 1 + 0.06 * math.sin(e * 90)
		for i, l in layers do
			local p = parts[i]
			local wv = l.w * open * (1 + bump * (if i == 1 then 1.6 else 0.6)) * swell * flick
			if i == 3 then
				wv *= math.max(shrink, 0.4 * (1 - gone))
			else
				wv *= shrink
			end
			wv = math.max(wv, 0.05)
			p.Size = Vector3.new(height, wv, wv)
			if i == 1 then
				p.Color = if white then WHITE else CORE
			end
			local t = l.t + (1 - l.t) * gone
			p.Transparency = t + (1 - t) * fade
		end
	end)
	FX.tick(life + 0.1, step)
	step(0)
	FX.after(life + 0.4, cleanup)
end

-- Six bolts braided round the pillar from the storm into the ground, re-striking every 0.06 s.
local function braid(floor: Vector3, base: number, life: number)
	for i = 1, 5 do
		local a = TAU * i / 5 + rand(-0.3, 0.3)
		local rr = rand(3, 8)
		arc({
			from = floor
				+ Vector3.new(math.cos(a) * rr, base - floor.Y + rand(0, 20), math.sin(a) * rr),
			to = floor + Vector3.new(rand(-2.5, 2.5), 0.1, rand(-2.5, 2.5)),
			width = 0.7,
			life = life,
			strikes = math.max(2, math.floor(life / 0.06)),
			jag = 0.12,
			forks = if i <= 2 then 2 else 1,
			reach = 0.22,
			glow = i <= 2,
			after = 0.3,
		})
	end
end

-- A violet helix winding up the pillar (the Art kit's helix spinning, or two spiral bolts turning).
local function helix(c: Ctx, floor: Vector3, life: number)
	if not ArtKit.seen(c, floor) then
		return
	end
	if ArtKit.has("ak_helix") then
		FX.mesh("ak_helix", {
			cf = CFrame.new(floor + UP * 17),
			size = Vector3.new(11, 34, 11),
			toSize = Vector3.new(14, 40, 14),
			color = VIOLET,
			toColor = VOLT,
			t = 0.5,
			toT = 1,
			fadeAt = 0.7,
			life = life + 0.3,
			spin = 10,
		})
		return
	end
	local n = 16
	for s = 0, 1 do
		local phase0 = s * math.pi
		arc({
			from = floor,
			to = floor + UP * 34,
			path = function(_a: Vector3, _b: Vector3): { Vector3 }
				local pts = {}
				local turn = phase0 + FX.now() * 9
				for i = 0, n do
					local u = i / n
					local ang = turn + u * TAU * 2
					local rr = 5 + rand(-0.4, 0.4)
					table.insert(
						pts,
						floor
							+ Vector3.new(
								math.cos(ang) * rr,
								1 + u * 34 + rand(-0.4, 0.4),
								math.sin(ang) * rr
							)
					)
				end
				return pts
			end,
			width = 0.35,
			life = life,
			strikes = math.max(2, math.floor(life / 0.09)),
			glow = false,
			after = 0.2,
		})
	end
end

-- Rings climbing the pillar.
local function climb(c: Ctx, floor: Vector3, heights: { number }, r1: number)
	for i, h in heights do
		ringAt(
			c,
			floor + UP * h,
			UP,
			3,
			r1,
			0.6,
			{ height = 0.45, rise = 6, delay = (i - 1) * 0.05 }
		)
	end
end

-- A bolt from the storm onto a random point in the circle.
local function sideBolt(c: Ctx, floor: Vector3, base: number, radius: number, withScar: boolean)
	local gp = FX.ground(ArtKit.inDisc(floor, radius * 0.9) + UP * 4, c.model)
	arc({
		from = gp.pos + Vector3.new(rand(-5, 5), base - gp.pos.Y, rand(-5, 5)),
		to = gp.pos,
		width = 0.55,
		life = 0.24,
		strikes = 2,
		jag = 0.11,
		seg = 3.3,
		forks = 1,
		reach = 0.25,
		glow = false,
		after = 0.3,
	})
	flash(c, gp.pos + UP, 4, 0.25)
	ringAt(c, gp.pos + UP * 0.2, UP, 0.8, 6, 0.4, { height = 0.3 })
	sparks(c, gp.pos, 6, 22)
	if withScar then
		scar(c, gp, 3, { life = 1.6, arms = 3, soot = false })
	end
end

-- The world stays storm-dark through the strikes (for the caster and anyone near).
local function keepDim(c: Ctx, hold: number)
	local cam = workspace.CurrentCamera
	local r = ArtKit.root(c)
	if c.mine or (cam and r and (cam.CFrame.Position - r.Position).Magnitude < 90) then
		FX.dim(DIM, 0.6, 0.12, hold, 1.6)
	end
end

local function judgment(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local times = ArtKit.pulses(spec)
	local lastT = times[#times] or hitAt
	local radius = if spec.radius > 0 then spec.radius else 16
	local center = ArtKit.center(c)
	local g = FX.ground(center + UP * 4, c.model)
	local floor = g.pos
	local base = floor.Y + 26 -- the storm's underside
	local near = ArtKit.seen(c, floor)
	local lifted: { Vector3 } = {}

	-- the charge: the body glows, the world dims to storm violet, the view narrows; static over the body
	ArtKit.cue(c, 0, function()
		ArtKit.charge(c, { color = VOLT, seconds = hitAt, strength = 1, dim = DIM })
		cage(c, c.model, hitAt, 0.06, 0.14, 0.25)
		footStatic(c, hitAt, 0.06)
	end)
	-- the summoning: a bolt from the raised hand into the sky, then a tether hand to sky until the strike
	ArtKit.cue(c, 0.08, function()
		local rh = ArtKit.part(c, "RightHand")
		local p = ArtKit.hand(c, "RightHand")
		arc({
			from = p,
			to = p + Vector3.new(rand(-4, 4), 48, rand(-4, 4)),
			fromPart = rh,
			width = 0.42,
			life = 0.22,
			strikes = 2,
			jag = 0.1,
			forks = 3,
			reach = 0.25,
			after = 0.35,
		})
		flash(c, p, 2.4, 0.2)
		if rh then
			arc({
				from = p,
				to = p + Vector3.new(rand(-3, 3), 44, rand(-3, 3)),
				fromPart = rh,
				width = 0.22,
				faint = true,
				life = math.max(0.1, hitAt - 0.2),
				strikes = 16,
				jag = 0.08,
				after = 0.1,
				delay = 0.12,
			})
		end
	end)
	-- the storm gathers over the circle (started even when the cast arrives late: it hangs there for seconds)
	local stormLate = math.max(0, c.late - 0.1)
	if lastT + 2.7 - stormLate > 0.5 then
		ArtKit.cue(c, math.max(0.1, c.late), function()
			storm(
				c,
				floor,
				base,
				radius + 10,
				lastT + 2.7 - stormLate,
				math.max(0, lastT - stormLate)
			)
		end)
	end
	-- the ground answers: a ring of lightning traces the true circle, tendrils crawl in from it
	ArtKit.cue(c, 0.2, function()
		if not near then
			return
		end
		local n = 28
		arc({
			from = floor,
			to = floor + UP,
			path = function(_a: Vector3, _b: Vector3): { Vector3 }
				local pts = {}
				local turn = rand(0, TAU)
				for i = 0, n do
					local a = turn + TAU * i / n
					local rr = radius + rand(-0.5, 0.5)
					table.insert(
						pts,
						floor
							+ Vector3.new(math.cos(a) * rr, 0.15 + rand(0, 0.25), math.sin(a) * rr)
					)
				end
				return pts
			end,
			width = 0.45,
			faint = true,
			life = math.max(0.1, hitAt - 0.2),
			strikes = 10,
			after = 0.15,
		})
	end)
	ArtKit.cue(c, 0.35, function()
		if not near then
			return
		end
		ArtKit.every(
			c,
			math.max(0.1, hitAt - 0.4),
			0.09,
			guard(function(_e: number)
				local a = rand(0, TAU)
				local b = a + rand(-0.2, 0.2)
				local inward = rand(0.55, 0.8)
				arc({
					from = floor + Vector3.new(math.cos(a) * radius, 0.12, math.sin(a) * radius),
					to = floor + Vector3.new(
						math.cos(b) * radius * inward,
						0.12,
						math.sin(b) * radius * inward
					),
					width = 0.24,
					faint = true,
					life = 0.22,
					strikes = 2,
					jag = 0.18,
					forks = 1,
					reach = 0.4,
					after = 0.1,
					minor = true,
				})
			end)
		)
	end)
	-- upward streamers leap off the ground inside the circle, and static lifts rocks
	ArtKit.cue(c, 0.3, function()
		if not near then
			return
		end
		local span = math.max(0.1, hitAt - 0.3)
		ArtKit.every(
			c,
			span,
			0.045,
			guard(function(e: number)
				local k = e / span
				for _ = 1, 1 + math.floor(k * 2.2) do
					local p = ArtKit.inDisc(floor, radius) + UP * 0.1
					local h = rand(2, 4) + 4 * k * math.random()
					arc({
						from = p,
						to = p + Vector3.new(rand(-1.2, 1.2), h, rand(-1.2, 1.2)),
						width = 0.2 + 0.1 * k,
						faint = true,
						life = 0.12,
						strikes = 2,
						jag = 0.22,
						forks = if math.random() < 0.3 then 1 else 0,
						reach = 0.5,
						after = 0.05,
						minor = true,
					})
				end
			end)
		)
		for _ = 1, ArtKit.n(c, 10, floor, 4) do
			local p = ArtKit.inDisc(floor, radius * 0.8)
			local s = rand(0.7, 1.6)
			local top = p + UP * rand(2.2, 4.2)
			table.insert(lifted, top)
			FX.mesh(WaterFX.ROCKS[math.random(1, #WaterFX.ROCKS)], {
				cf = CFrame.new(p + UP * s * 0.3) * CFrame.Angles(rand(0, TAU), rand(0, TAU), 0),
				toCF = CFrame.new(top) * CFrame.Angles(rand(0, TAU), rand(0, TAU), rand(0, TAU)),
				size = Vector3.one * s,
				color = g.color,
				material = Enum.Material.Slate,
				t = 0,
				toT = 0,
				life = span + 0.02,
				ease = "out",
			})
		end
	end)
	-- pre-strikes on the circle's edge, the small spurts before the boom
	for _, dt in { 0.3, 0.18, 0.08 } do
		ArtKit.cue(c, math.max(0, hitAt - dt), function()
			if not near then
				return
			end
			local a = rand(0, TAU)
			local gp = FX.ground(
				floor + Vector3.new(math.cos(a) * radius, 3, math.sin(a) * radius),
				c.model
			).pos
			arc({
				from = gp + Vector3.new(rand(-4, 4), base - gp.Y, rand(-4, 4)),
				to = gp,
				width = 0.38,
				life = 0.18,
				strikes = 2,
				jag = 0.12,
				seg = 3.3,
				forks = 2,
				reach = 0.25,
				after = 0.25,
			})
			flash(c, gp + UP * 0.8, 2.6, 0.2)
			ringAt(c, gp + UP * 0.15, UP, 0.5, 4.5, 0.35, { height = 0.4 })
			sparks(c, gp, 5, 18)
		end)
	end
	-- the eye opens over the centre
	ArtKit.cue(c, math.max(0, hitAt - 0.15), function()
		if not near then
			return
		end
		FX.mesh("cylinder", {
			cf = alongX(floor + UP * (base - floor.Y - 1), UP),
			size = Vector3.new(0.6, 4, 4),
			toSize = Vector3.new(0.6, 18, 18),
			color = INDIGO,
			toColor = VIOLET,
			t = 0.85,
			toT = 0.3,
			life = 0.17,
			ease = "in",
		})
	end)
	-- the strike: the pillar
	ArtKit.cue(c, hitAt, function()
		ArtKit.punch(c, floor, "ultimate", VOLT)
		bloomUp(c, floor, 0.9, lastT - hitAt)
		keepDim(c, lastT - hitAt + 0.25)
		if not near then
			return
		end
		ArtKit.light(floor + UP * 6, FLOOD, 60, 2.2, 0.9)
		local rel: { number } = {}
		for _, t in times do
			table.insert(rel, t - hitAt)
		end
		pillar(c, floor, 90, rel)
		braid(floor, base, lastT - hitAt + 0.05)
		flash(c, floor + UP * 2, 10, 0.4)
		-- rings of lightning racing out over the ground, and a thunderclap band behind them
		shockRing(c, floor, 4, 46, 0.6, 0.45, 28)
		shockRing(c, floor, 2, 24, 0.45, 0.3, 18)
		ringAt(c, floor + UP * 0.3, UP, 3, 56, 0.9, { height = 0.6, delay = 0.06 })
		climb(c, floor, { 4, 12, 22, 34 }, 14)
		helix(c, floor, lastT - hitAt + 0.05)
		ArtKit.crater(c, g, radius, { rocks = 14, life = 5 })
		scar(c, g, radius + 6, { life = 5.5, arms = 7, crawl = 0.3, width = 1.1 })
		if #lifted > 0 then
			WaterFX.rocks({
				at = lifted,
				dir = UP,
				speed = 50,
				count = ArtKit.n(c, 16, floor, 6),
				size = 1.1,
				spread = 0.95,
				color = g.color,
				ignore = c.model,
			})
		end
		WaterFX.rocks({
			at = floor + UP * 0.5,
			dir = UP,
			speed = 60,
			count = ArtKit.n(c, 12, floor, 4),
			size = 1.4,
			spread = 0.6,
			color = g.color,
			ignore = c.model,
		})
		fulgurites(c, g, radius * 0.75, 8, 4.5, 0.05)
	end)
	-- the pulses: the column flares, rings race out, side bolts strike the circle; the last swells
	for i, t in times do
		if i > 1 then
			local final = i == #times
			ArtKit.cue(c, t, function()
				ArtKit.punch(c, floor, "heavy", if final then VOLT else nil)
				if not near then
					return
				end
				shockRing(
					c,
					floor,
					3,
					if final then 62 else 28,
					if final then 0.7 else 0.4,
					if final then 0.5 else 0.3,
					if final then 28 else 20
				)
				climb(c, floor, { 8, 26 }, if final then 20 else 12)
				for s = 1, 2 do
					sideBolt(c, floor, base, radius, s == 1 and FX.quality() >= 0.6)
				end
				if final then
					ringAt(c, floor + UP * 0.3, UP, 3, 72, 1, { height = 0.7 })
					flash(c, floor + UP * 3, 18, 0.45, 60)
					WaterFX.rocks({
						at = floor + UP * 0.5,
						dir = UP,
						speed = 55,
						count = ArtKit.n(c, 12, floor, 4),
						size = 1.2,
						spread = 0.8,
						color = g.color,
						ignore = c.model,
					})
				elseif i == 3 then
					ArtKit.light(floor + UP * 5, FLOOD, 50, 2.5, 0.3)
				end
			end)
		end
	end
	-- the aftermath: an ion column fading, arcs hopping over the scorched ground, smoke columns, sparks rising
	ArtKit.cue(c, lastT + 0.05, function()
		if not near then
			return
		end
		FX.mesh("cylinder", {
			cf = alongX(floor + UP * 15, UP),
			size = Vector3.new(30, 10, 10),
			toSize = Vector3.new(36, 6, 6),
			color = VIOLET,
			toColor = INDIGO,
			t = 0.9,
			toT = 1,
			fadeAt = 0.3,
			life = 2.4,
		})
		ArtKit.every(
			c,
			3.2,
			0.08,
			guard(function(e: number)
				local k = 1 - e / 3.2
				if math.random() > 0.35 + 0.65 * k then
					return
				end
				local p = ArtKit.inDisc(floor, radius * 0.95) + UP * rand(0.1, 1.2)
				arc({
					from = p,
					to = p + Vector3.new(rand(-5, 5), rand(-0.5, 0.8), rand(-5, 5)),
					width = 0.18 + 0.12 * k,
					life = 0.09,
					strikes = 1,
					jag = 0.24,
					glow = math.random() < 0.6,
					after = 0.06,
					minor = true,
				})
			end)
		)
		for i = 0, 5 do
			FX.after(i * 0.3, function()
				smoke(c, ArtKit.inDisc(floor, radius * 0.6) + UP * 0.8, 3, 3.2)
			end)
		end
		for i = 0, 4 do
			FX.after(i * 0.35, function()
				sparks(c, ArtKit.inDisc(floor, radius * 0.7), 4, 12, UP * 1.5)
			end)
		end
	end)
end

-- ------------------------------------------------------------------ F: Bolt Step

local function boltStep(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local hideAt = math.max(0.02, hitAt - 0.04)
	local reform = hitAt + 0.16
	local studs = if spec.dashStuds > 0 then spec.dashStuds else 40
	local startPos: Vector3? = nil
	local endPos: Vector3? = nil
	-- the body charges: arcs crawl over it, the feet spit into the ground
	ArtKit.cue(c, 0, function()
		ArtKit.charge(c, { color = VOLT, seconds = hideAt, strength = 0.8 })
		cage(c, c.model, hideAt, 0.035, 0.16, 0.3)
		footStatic(c, hideAt, 0.05)
	end)
	-- a faint leader snakes out along the path
	ArtKit.cue(c, math.max(0, hideAt - 0.12), function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local from = r.Position + UP * 0.8
		arc({
			from = from,
			to = from + fwd * studs,
			width = 0.24,
			faint = true,
			glow = false,
			grow = 0.09,
			life = 0.13,
			strikes = 2,
			jag = 0.06,
			seg = 3,
			forks = 2,
			reach = 0.15,
			after = 0.02,
		})
	end)
	-- the body becomes lightning: hidden, a strike where it stood, a bolt ripping along the path
	ArtKit.cue(c, hideAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local start = r.Position
		-- where the blink lands (MovementController.blink: 2 studs short of the first wall)
		lineParams.FilterDescendantsInstances = { c.model }
		local wall = workspace:Raycast(start, fwd * studs, lineParams)
		local dist = if wall then math.max(0, wall.Distance - 2) else studs
		local dest = start + fwd * dist
		startPos, endPos = start, dest
		ArtKit.hide(c.model, reform - hideAt)
		local gs = FX.ground(start, c.model)
		flash(c, start + UP * 0.5, 3.6, 0.28)
		skyStrike(gs.pos, 30, 0.5, 0.22, 2)
		shockRing(c, gs.pos, 1, 10, 0.4, 0.2, 16)
		skeleton(c, c.model, 0.5, 0.24, false)
		scar(c, gs, 6, { life = 2.2 })
		sparks(c, start, 10, 24)
		ArtKit.punch(c, start, "light")
		if dist > 1 then
			local a = start + UP * 0.6
			local b = dest + UP * 0.6
			arc({
				from = a,
				to = b,
				width = 0.55,
				life = 0.3,
				strikes = 3,
				jag = 0.07,
				seg = 2.4,
				forks = 4,
				reach = 0.2,
				grow = 0.04,
				after = 0.8,
			})
			for _ = 1, 4 do
				local p = a:Lerp(b, rand(0.15, 0.9))
				local gp = FX.ground(p + right * rand(-2.5, 2.5), c.model)
				arc({
					from = p,
					to = gp.pos,
					width = 0.35,
					life = 0.25,
					strikes = 2,
					jag = 0.2,
					seg = 1.3,
					glow = false,
					after = 0.25,
					delay = 0.03,
				})
			end
			for i, u in { 0.3, 0.6 } do
				ringAt(c, a:Lerp(b, u), -fwd, 1.2, 5, 0.35, { height = 0.5, delay = 0.01 * i })
			end
		end
	end)
	-- the arrival: a strike slams down where it lands
	ArtKit.cue(c, hitAt, function()
		local dest, start = endPos, startPos
		if not (dest and start) then
			return
		end
		local ge = FX.ground(dest, c.model)
		skyStrike(ge.pos, 34, 0.75, 0.3, 3)
		flash(c, dest + UP * 0.5, 5, 0.35, 34)
		ArtKit.dome(c, { at = ge.pos, r0 = 2, r1 = 10, life = 0.45, color = PRESSURE, t0 = 0.8 })
		shockRing(c, ge.pos, 1, 15, 0.45, 0.24, 20)
		ringAt(c, ge.pos + UP * 0.2, UP, 1, 18, 0.55, { height = 0.35, delay = 0.04 })
		WaterFX.rocks({
			at = ge.pos + UP * 0.5,
			dir = UP,
			speed = 28,
			count = ArtKit.n(c, 6, ge.pos, 3),
			size = 0.8,
			spread = 0.7,
			color = ge.color,
			ignore = c.model,
		})
		scar(c, ge, 7, { life = 2.4 })
		ArtKit.punch(c, dest, "skill", VOLT)
		bloomUp(c, dest, 0.5, 0.35)
		local gs = FX.ground(start, c.model)
		seam(c, gs.pos, ge.pos, 0.5, 2.2)
		local along = ge.pos - gs.pos
		local dir = if along.Magnitude > 1e-3 then along.Unit else UP
		ArtKit.every(
			c,
			1.3,
			0.09,
			guard(function(_e: number)
				local p = gs.pos:Lerp(ge.pos, rand(0, 1)) + UP * rand(0.2, 1.4)
				arc({
					from = p,
					to = p
						+ dir * rand(3, 6)
						+ Vector3.new(rand(-1, 1), rand(-0.5, 0.5), rand(-1, 1)),
					width = 0.2,
					life = 0.08,
					strikes = 1,
					jag = 0.22,
					after = 0.05,
					minor = true,
				})
			end)
		)
		for i = 1, 3 do
			FX.after(0.2 + i * 0.25, function()
				smoke(c, gs.pos:Lerp(ge.pos, rand(0, 1)) + UP * 0.4, 2, 2)
			end)
		end
	end)
	-- re-forming: arcs converge into where the body will be
	ArtKit.cue(c, hitAt + 0.05, function()
		local dest = endPos
		if not dest then
			return
		end
		local heart = dest + UP * 0.4
		ArtKit.every(
			c,
			math.max(0.05, reform - hitAt - 0.05),
			0.03,
			guard(function(_e: number)
				arc({
					from = heart + randomUnit() * rand(3.5, 6),
					to = heart + randomUnit() * 0.6,
					width = 0.24,
					life = 0.07,
					strikes = 1,
					jag = 0.22,
					after = 0.04,
					minor = true,
				})
			end)
		)
	end)
	ArtKit.cue(c, reform, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		flash(c, r.Position, 3.5, 0.2)
		cage(c, c.model, 0.85, 0.05, 0.15, 0.3)
	end)
end

-- ------------------------------------------------------------------ M1

local M1 = {
	{ parts = { "LeftHand" }, from = 1 / 30, side = -1 },
	{ parts = { "RightHand" }, from = 1 / 30, side = 1 },
	{ parts = { "LeftHand", "RightHand" }, from = 1.5 / 30, side = 0 },
	{ parts = { "RightFoot" }, from = 3 / 30, side = 1 },
}

-- A crackling trail on a striking limb: jittering segments along the last 0.12 s of its path, redrawn jagged each
-- frame, thinning toward the tail.
local function trail(c: Ctx, part: BasePart, life: number, w: number)
	local fade = fadeNow()
	if fade > 0.97 or not ArtKit.seen(c, part.Position) then
		return
	end
	local K = 6
	if room() < K * 3 then
		return
	end
	local keep = 0.12
	local tail = 0.14
	local widths = { w, w * 2.2, w * 4.5 }
	local base = { 0, 0.4, 0.87 }
	local colors = { CORE, VOLT, VIOLET }
	local layers: { { Part } } = {}
	local all: { Part } = {}
	local folder = FX.folder()
	for li = 1, 3 do
		local list = {}
		for i = 1, K do
			local s = takeSeg()
			s.Color = colors[li]
			s.Transparency = 1
			s.Parent = folder
			list[i] = s
			table.insert(all, s)
		end
		layers[li] = list
	end
	local ts: { number } = {}
	local ps: { Vector3 } = {}
	local lastE = -1
	local done = false
	local plist: { BasePart } = {}
	local clist: { CFrame } = {}
	local function cleanup()
		if done then
			return
		end
		done = true
		for _, s in all do
			giveSeg(s)
		end
		table.clear(all)
	end
	local function sample(t: number): Vector3
		if t <= ts[1] then
			return ps[1]
		end
		for i = 2, #ts do
			if ts[i] >= t then
				local k = (t - ts[i - 1]) / math.max(ts[i] - ts[i - 1], 1e-4)
				return ps[i - 1]:Lerp(ps[i], k)
			end
		end
		return ps[#ps]
	end
	local step = guard(function(e: number)
		if done then
			return
		end
		if e >= life + tail or not part.Parent then
			cleanup()
			return
		end
		local fresh = e > lastE + 1e-4
		if fresh and e <= life then
			table.insert(ts, e)
			table.insert(ps, part.Position)
		end
		lastE = math.max(lastE, e)
		while #ts > 2 and ts[2] < e - keep do
			table.remove(ts, 1)
			table.remove(ps, 1)
		end
		if #ts < 2 then
			return
		end
		if fresh then
			local t0, t1 = ts[1], ts[#ts]
			local pts: { Vector3 } = {}
			for j = 0, K do
				local p = sample(t0 + (t1 - t0) * j / K)
				if j > 0 and j < K then
					p += randomUnit() * w * 0.9
				end
				pts[j + 1] = p
			end
			table.clear(plist)
			table.clear(clist)
			for i = 1, K do
				local p, q = pts[i], pts[i + 1]
				local d = q - p
				local cf = alongX((p + q) * 0.5, d)
				local L = d.Magnitude
				local taper = 0.35 + 0.65 * (i / K)
				for li = 1, 3 do
					local seg = layers[li][i]
					local wv = widths[li] * taper
					seg.Size = Vector3.new(L + wv * 0.5, wv, wv)
					table.insert(plist, seg)
					table.insert(clist, cf)
				end
			end
			workspace:BulkMoveTo(plist, clist, Enum.BulkMoveMode.FireCFrameChanged)
			table.clear(plist)
		end
		local out = if e > life then (e - life) / tail else 0
		for li = 1, 3 do
			for i, seg in layers[li] do
				local age = 1 - i / K
				local t = base[li] + (1 - base[li]) * math.min(1, age * 0.7 + out)
				seg.Transparency = t + (1 - t) * fade
			end
		end
	end)
	FX.tick(life + tail + 0.1, step)
	step(0)
	FX.after(life + tail + 0.4, cleanup)
end

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hitAt = spec.hitAt
	local big = idx == #M1 or spec.finisher
	for _, name in m.parts do
		ArtKit.cue(c, m.from, function()
			local p = ArtKit.part(c, name)
			if p then
				trail(c, p, math.max(0.08, hitAt + 0.06 - m.from), if big then 0.34 else 0.26)
			end
		end)
	end
	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local at = r.Position
			+ fwd * 4.5
			+ right * (if m.side == 0 then 1.2 else m.side * 2.4)
			+ UP * (if idx == 4 then 0.8 else 1.8)
		if not ArtKit.seen(c, at) then
			return
		end
		starburst(at, fwd, if big then 6 else 5, if big then 5.5 else 4.6, if big then 0.4 else 0.3)
		flash(c, at, if big then 4.5 else 3, 0.22, if big then 22 else nil)
		ringAt(c, at, -fwd, 0.6, if big then 5 else 3.4, 0.3, { height = 0.3 })
		sparks(c, at, if big then 10 else 5, 24, fwd * 0.5 + UP * 0.3)
		if not big then
			ArtKit.punch(c, at, "light")
			return
		end
		local g = FX.ground(at, c.model)
		arc({
			from = g.pos + Vector3.new(rand(-2, 2), 22, rand(-2, 2)),
			to = at,
			width = 0.45,
			life = 0.2,
			strikes = 2,
			jag = 0.12,
			seg = 2.75,
			forks = 2,
			reach = 0.25,
			after = 0.3,
		})
		shockRing(c, g.pos, 1, 9, 0.35, 0.18, 14)
		scar(c, g, 4, { life = 1.8, soot = false })
		ArtKit.punch(c, at, "skill", VOLT)
	end)
end

-- ------------------------------------------------------------------ hits, server effects

local HIT = {
	light = { arcs = 2, life = 0.35, flash = 2.4, sparks = 4, w = 0.16, ring = 0, sky = false },
	heavy = { arcs = 5, life = 0.7, flash = 4, sparks = 8, w = 0.22, ring = 0, sky = false },
	finisher = { arcs = 6, life = 0.9, flash = 5, sparks = 10, w = 0.26, ring = 7, sky = false },
	ultimate = { arcs = 8, life = 1.4, flash = 7, sparks = 14, w = 0.3, ring = 10, sky = true },
}

-- A hit this Art landed: the electricity crawls over the victim's body, which strobes yellow.
local function hit(victim: Model, _spec: Spec?, at: Vector3, mine: boolean, tier: string)
	local h = HIT[tier] or HIT.heavy
	local root = FX.rootOf(victim)
	local pos = if root then root.Position else at
	local c = ctxOf(victim, mine, pos)
	if not ArtKit.seen(c, pos) then
		return
	end
	local prev = FX.others
	FX.others = not mine
	local ok, err = pcall(function()
		electrocute(c, victim, h.life, h.arcs, h.w)
		flash(c, at, h.flash, 0.22, if h.sky then 30 else nil)
		sparks(c, at, h.sparks, 22)
		if h.ring > 0 then
			local g = FX.ground(pos, victim)
			shockRing(c, g.pos, 1, h.ring, 0.35, 0.18, 14)
			if h.sky then
				skyStrike(g.pos, 24, 0.5, 0.25, 2)
				scar(c, g, 4, { life = 2, soot = false })
			end
		end
	end)
	FX.others = prev
	if not ok then
		warn(`[Lightning] hit: {err}`)
	end
end

-- A hit passed through the Lightning user (Phase): the body turns to lightning for a moment.
local function phaseOut(model: Model, at: Vector3)
	local mine = FX.isMine(model)
	local c = ctxOf(model, mine, at)
	local prev = FX.others
	FX.others = not mine
	ArtKit.hide(model, 0.3)
	skeleton(c, model, 0.3, 0.22, true)
	local chest = FX.partOf(model, "UpperTorso")
	flash(c, if chest then chest.Position else at, 3, 0.2)
	sparks(c, at + UP, 6, 18)
	FX.others = prev
end

-- Where the server saw the blink: a short static crackle (the cast draws the rest).
local function blinkSpark(model: Model, at: Vector3)
	local mine = FX.isMine(model)
	local c = ctxOf(model, mine, at)
	if not ArtKit.seen(c, at) then
		return
	end
	ArtKit.every(
		c,
		0.5,
		0.06,
		guard(function(e: number)
			local k = 1 - e / 0.5
			local p = at + Vector3.new(rand(-1.5, 1.5), rand(-2.5, 1.5), rand(-1.5, 1.5))
			zap(p, p + randomUnit() * rand(1, 2.2), 0.1 + 0.1 * k, 0.07, true)
		end)
	)
end

local function effect(id: string, at: Vector3, target: Instance?): boolean
	if id ~= "phase" and id ~= "blink" then
		return false
	end
	if target and target:IsA("Model") then
		local ok, err = pcall(function()
			if id == "phase" then
				phaseOut(target, at)
			else
				blinkSpark(target, at)
			end
		end)
		if not ok then
			warn(`[Lightning] {id}: {err}`)
		end
	end
	return true
end

-- ------------------------------------------------------------------ the module

local MOVES: { [string]: (Ctx) -> () } = {
	lightning_jab = jab,
	bolt = boltMove,
	chain_lightning = chainCast,
	thunder_judgment = judgment,
	bolt_step = boltStep,
}

local function cast(c: Ctx)
	local fn = MOVES[c.spec.id]
	if not fn then
		return
	end
	local ok, err = pcall(fn :: any, c)
	if not ok then
		warn(`[Lightning] {c.spec.id}: {err}`)
	end
end

local function m1Safe(c: Ctx)
	local ok, err = pcall(m1 :: any, c)
	if not ok then
		warn(`[Lightning] m1: {err}`)
	end
end

local Lightning: ArtsRegistry.ArtModule = {
	cast = cast,
	m1 = m1Safe,
	effect = effect,
	hit = hit,
	arc = chainArc,
}

return Lightning
