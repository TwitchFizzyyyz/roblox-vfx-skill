--!nonstrict
-- VFXKit: plays an effect written as DATA, on one clock that can be slowed, frozen or scrubbed.
-- The same definition runs in the game and in the photo harness (VFXEyes), so what you checked is what players see.
--
--   local fx = Kit.play(def, { from = attacker anchor, to = receiver anchor, cf = CFrame? })   -> handle
--     an anchor is a Vector3, or a BasePart or Attachment that moves: each layer lands where the anchor is when that layer starts
--   fx:SetSpeed(0)  freeze (hit-stop)     fx:Stop()  end now     fx.Done  true when finished
--   endless effects (auras, weather): give the layers dur = math.huge and end them with fx:Finish(), which stops new particles and lets
--   the living ones die. An endless beam or part sits at the START of its drive curves and plays them, in 0.3 s, as its shutdown
--
-- def = { name, dur, tex = {key = "rbxassetid://..."}, layers = { layer, ... } }
-- layer = { n = "name", kind = ..., at = seconds, ... }   kinds:
--   burst   one ParticleEmitter, :Emit(count) at `at` (add rate + dur for a stream). p = {property = value}
--   ribbon  a Beam that travels a curved path: head/tail are envelopes 0..1 along the path. Freezes; Trails do not
--   beam    a Beam between two points. drive = { Width0 = env, ... }
--   hoop    a ring made of brush-stroke ARCS (Beams). Radius, thickness, turn and break-up each have their own curve. Write it with Kit.ring, see below
--   trail   real Trails on something that really moves: a hand, a foot, a weapon, or a point riding a ribbon's path. Not freezable: judge it on film
--   part    a Part/MeshPart. drive = { Size = env of Vector3 or number (x size), Transparency = env, Color = env, CFrame = fn(u,t) }
--   stamp   a flat drawing on a BillboardGui: THE way to draw an impact frame. It ignores colour correction, light, fog and depth, so black stays black,
--           a colour stays that colour in a grey world, and thin tips stay sharp (particle tips dissolve against a white sky)
--           p = { tex, color = "000000", rot = degrees, w = width / height }, size = env in studs across, z = draw order
--   iframe  impact frames. frames = { {mode = "ink", d = 3/60}, {mode = "negative", d = 2/60}, ... }
--   call    fn(ctx) once at `at` (sound, damage event, camera shake)
-- where a layer sits: on = "cf" (default) | "from" | "to", or along = 0..1 on the line between them; offset = CFrame or Vector3
--   ride = { path = or points =, head = env } carries the layer along a ribbon's path (Kit.comet uses it for the head and the flecks it sheds)
--   follow = true keeps the layer glued to its anchor while it lives (a charge in a moving hand). Leave it off for hits: they stay where they landed
-- Roblox fades particles that are close to a solid surface, so a burst centred on a body goes see-through.
-- Cure: ZOffset of at least 0.65 x the particle's Size on every layer that must cover a character.

local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")

local Kit = {}

---------------------------------------------------------------- curves
-- env: { {t, value, ease?}, ... } with t 0..1. The ease on a key shapes the move INTO that key.
local EASE = {
	lin = function(x) return x end,
	hold = function(x) return x >= 1 and 1 or 0 end,
	out = function(x) return 1 - (1 - x) ^ 3 end, -- fast then settles: impacts, rings
	outx = function(x) return x >= 1 and 1 or 1 - 2 ^ (-10 * x) end, -- violent snap
	["in"] = function(x) return x ^ 3 end, -- slow then rushes: charges, shutdowns
	io = function(x) return x * x * (3 - 2 * x) end,
	back = function(x) local c = 1.7; return 1 + (c + 1) * (x - 1) ^ 3 + c * (x - 1) ^ 2 end, -- overshoot
}
Kit.Ease = EASE

local function lerp(a, b, k)
	if type(a) == "number" then return a + (b - a) * k end
	return a:Lerp(b, k)
end

function Kit.eval(env, u)
	if type(env) ~= "table" then return env end
	if u <= env[1][1] then return env[1][2] end
	for i = 2, #env do
		local b = env[i]
		if u <= b[1] then
			local a = env[i - 1]
			return lerp(a[2], b[2], EASE[b[3] or "lin"]((u - a[1]) / math.max(b[1] - a[1], 1e-6)))
		end
	end
	return env[#env][2]
end

-- Kit.seq bakes eased keys into a NumberSequence (Roblox joins keys with straight lines and allows 20 keys).
-- key = {t, value, ease?, envelope?}. Envelope is per-particle randomness and is clamped so it never goes below 0.
function Kit.seq(keys, scale)
	scale = scale or 1
	if type(keys) == "number" then return NumberSequence.new(keys * scale) end
	local curved = 0
	for i = 2, #keys do if keys[i][3] and keys[i][3] ~= "lin" then curved += 1 end end
	local extra = curved > 0 and math.min(6, math.floor((20 - #keys) / curved)) or 0
	local out, lastT = {}, -1
	local function add(t, v, e)
		t = math.clamp(t, 0, 1); if t <= lastT then return end
		v = math.max(v * scale, 0); lastT = t
		table.insert(out, NumberSequenceKeypoint.new(t, v, math.min((e or 0) * scale, v)))
	end
	for i, k in keys do
		local a = keys[i - 1]
		if a and k[3] == "hold" then add(k[1] - 0.001, a[2], a[4])
		elseif a and k[3] and k[3] ~= "lin" then
			for s = 1, extra do
				local x = s / (extra + 1)
				add(a[1] + (k[1] - a[1]) * x, lerp(a[2], k[2], EASE[k[3]](x)), lerp(a[4] or 0, k[4] or 0, x))
			end
		end
		add(k[1], k[2], k[4])
	end
	if out[1].Time > 0 then table.insert(out, 1, NumberSequenceKeypoint.new(0, out[1].Value, out[1].Envelope)) end
	if lastT < 1 then table.insert(out, NumberSequenceKeypoint.new(1, out[#out].Value, out[#out].Envelope)) end
	return NumberSequence.new(out)
end

function Kit.hex(h) return Color3.fromHex(h) end
function Kit.col(keys)
	if type(keys) == "string" then return ColorSequence.new(Color3.fromHex(keys)) end
	if typeof(keys) == "Color3" then return ColorSequence.new(keys) end
	local out = {}
	for _, k in keys do table.insert(out, ColorSequenceKeypoint.new(k[1], type(k[2]) == "string" and Color3.fromHex(k[2]) or k[2])) end
	return ColorSequence.new(out)
end

---------------------------------------------------------------- building
local SEQ = { Size = true, Transparency = true, Squash = true }
local function apply(inst, props, ctx)
	for k, v in props do
		if k == "Turn" then continue
		elseif k == "tex" then inst.Texture = ctx.def.tex[v] or v
		elseif k == "Color" and inst:IsA("ParticleEmitter") or k == "Color" and inst:IsA("Beam") then inst.Color = typeof(v) == "ColorSequence" and v or Kit.col(v)
		elseif SEQ[k] and type(v) ~= "userdata" and typeof(v) ~= "NumberSequence" and not inst:IsA("BasePart") then
			inst[k] = k == "Squash" and Kit.rawseq(v) or Kit.seq(v, k == "Size" and ctx.scale or 1)
		elseif (k == "Lifetime" or k == "Speed" or k == "Rotation" or k == "RotSpeed" or k == "FlipbookFramerate") and type(v) ~= "userdata" and typeof(v) ~= "NumberRange" then
			local a, b = v, v
			if type(v) == "table" then a, b = v[1], v[2] or v[1] end
			if k == "Speed" then a *= ctx.scale; b *= ctx.scale end
			inst[k] = NumberRange.new(a, b)
		elseif k == "SpreadAngle" and type(v) == "table" then inst.SpreadAngle = Vector2.new(v[1], v[2])
		elseif k == "Acceleration" then inst.Acceleration = v * ctx.scale
		else inst[k] = v end
	end
end

function Kit.rawseq(keys) -- Squash may be negative, so no clamp at 0
	if type(keys) == "number" then return NumberSequence.new(keys) end
	local out = {}
	for _, k in keys do table.insert(out, NumberSequenceKeypoint.new(k[1], k[2], k[4] or 0)) end
	return NumberSequence.new(out)
end

local function anchor(ctx, layer, cf)
	local p = Instance.new("Part")
	p.Name = layer.n or layer.kind; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.CastShadow = false; p.Transparency = 1; p.Size = layer.box or Vector3.one * 0.05; p.CFrame = cf; p.Parent = ctx.folder
	return p
end

local function place(ctx, layer)
	local base = layer.on == "from" and ctx.from or layer.on == "to" and ctx.to or ctx.cf
	if layer.along then base = ctx.from:Lerp(ctx.to, layer.along) end -- a point part way along the from -> to line
	local cf = typeof(base) == "Vector3" and CFrame.new(base) or base
	local off = layer.offset or CFrame.identity
	if typeof(off) == "Vector3" then off = CFrame.new(off) end
	return cf * CFrame.new(off.Position * ctx.scale) * off.Rotation
end

-- exact piece [a,b] of a cubic curve, as a Beam: no drift from the full path at any moment
local function cut(P, a, b)
	local function split(q, t)
		local p01, p12, p23 = q[1]:Lerp(q[2], t), q[2]:Lerp(q[3], t), q[3]:Lerp(q[4], t)
		local p012, p123 = p01:Lerp(p12, t), p12:Lerp(p23, t)
		local m = p012:Lerp(p123, t)
		return { q[1], p01, p012, m }, { m, p123, p23, q[4] }
	end
	local left = split(P, math.max(b, 1e-4))
	local _, right = split(left, math.clamp(a / math.max(b, 1e-4), 0, 0.9999))
	return right
end
local function along(pos, dir)
	if dir.Magnitude < 1e-4 then dir = Vector3.xAxis end
	local x = dir.Unit; local up = math.abs(x.Y) > 0.99 and Vector3.zAxis or Vector3.yAxis
	local z = x:Cross(up).Unit
	return CFrame.fromMatrix(pos, x, z:Cross(x), z)
end

local function pathOf(ctx, layer)
	local A, B = ctx.from, ctx.to
	if type(layer.points) == "function" then return layer.points(A, B) elseif layer.points then return layer.points end
	local d = B - A; local side = d:Cross(Vector3.yAxis); side = side.Magnitude > 0.01 and side.Unit or Vector3.xAxis -- straight up or down has no side
	local s, up = (layer.path or {}).side or 0, (layer.path or {}).up or 0
	return { A, A + d * 0.3 + side * s * 1.33 + Vector3.yAxis * up * 1.33, A + d * 0.7 + side * s * 1.33 + Vector3.yAxis * up * 1.33, B }
end
local function riding(ctx, ride, u) -- where a rider is now, its X axis along the path
	local P, t = pathOf(ctx, ride), math.clamp(Kit.eval(ride.head, u), 0, 1); local q = cut(P, math.max(t - 0.02, 0), math.max(t, 0.02))
	return along(q[4], q[4] - q[3])
end

local MAKE = {}

function MAKE.burst(ctx, layer)
	local host = anchor(ctx, layer, place(ctx, layer))
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false; e.Rate = layer.rate or 0; e.LightInfluence = 0; e.Speed = NumberRange.new(0); e.Rotation = NumberRange.new(0, 360)
	e.Transparency = NumberSequence.new(0); e.EmissionDirection = Enum.NormalId.Front
	apply(e, layer.p or {}, ctx); e.Name = layer.n; e.Parent = host
	table.insert(ctx.emitters, e)
	local life = e.Lifetime.Max
	-- Roblox draws a particle at Rotation + RotSpeed x (time it has LEFT), so Rotation is the angle at the END and layers with different lifetimes drift apart.
	-- Turn = { angle at birth, degrees per second, + = anticlockwise } does what you expect. Give the layer one fixed Lifetime
	local turn = layer.p and layer.p.Turn
	if turn then e.RotSpeed = NumberRange.new(-turn[2]); e.Rotation = NumberRange.new(turn[1] + turn[2] * life) end
	e.LockedToPart = layer.follow == true or e.LockedToPart
	if layer.ride then
		return { inst = e, dur = (layer.dur or 0) + life, start = function() host.CFrame = riding(ctx, layer.ride, 0); if layer.count then e:Emit(layer.count) end; if layer.rate then e.Enabled = true end end,
			step = function(_, t) host.CFrame = riding(ctx, layer.ride, math.clamp(t / layer.dur, 0, 1)); if layer.rate and t >= layer.dur then e.Enabled = false end end }
	end
	return { inst = e, dur = (layer.dur or 0) + life,
		start = function() host.CFrame = place(ctx, layer); if layer.count then e:Emit(layer.count) end; if layer.rate then e.Enabled = true end end,
		step = function(_, t) if layer.follow then host.CFrame = place(ctx, layer) end; if layer.rate and t >= (layer.dur or 0) then e.Enabled = false end end }
end

-- Parking. Roblox draws a Beam BLANK (a solid slab) for a frame or two when it first appears or when its Texture is changed, even if the texture is preloaded.
-- So every beam waits in front of the camera as an invisible speck, already loaded, and is only moved into place when its moment comes. Never swap a Texture mid-life
local parked = setmetatable({}, { __mode = "k" })
local function park(ctx, b)
	if parked[b] then return end
	if not ctx.dock then
		local d = Instance.new("Part"); d.Name = "dock"; d.Anchored = true; d.CanCollide = false; d.CanQuery = false; d.CanTouch = false; d.Transparency = 1; d.Size = Vector3.one * 0.05
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment"); a1.Position = Vector3.new(0, 0.02, 0); a0.Parent = d; a1.Parent = d; d.Parent = ctx.folder; ctx.dock = { d, a0, a1 }
	end
	parked[b] = { Attachment0 = b.Attachment0, Attachment1 = b.Attachment1, Width0 = b.Width0, Width1 = b.Width1, CurveSize0 = b.CurveSize0, CurveSize1 = b.CurveSize1, Transparency = b.Transparency }
	b.Attachment0 = ctx.dock[2]; b.Attachment1 = ctx.dock[3]; b.Width0 = 0.02; b.Width1 = 0.02; b.CurveSize0 = 0; b.CurveSize1 = 0; b.Transparency = NumberSequence.new(0.98); b.Enabled = true
end
local function unpark(ctx, b) -- true once the beam is in place
	local was = parked[b]
	if was and ctx.frame >= 4 then for k, v in was do b[k] = v end; parked[b] = nil; was = nil end
	return was == nil
end

local function newBeam(ctx, layer)
	local host = anchor(ctx, layer, CFrame.identity)
	local a0, a1, b = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	a0.Parent = host; a1.Parent = host; b.Attachment0 = a0; b.Attachment1 = a1; b.Segments = 24; b.FaceCamera = true; b.LightInfluence = 0
	b.TextureMode = Enum.TextureMode.Stretch; b.TextureLength = 1; b.Transparency = NumberSequence.new(0); b.Enabled = false
	apply(b, layer.p or {}, ctx); b.Name = layer.n; b.Parent = host
	table.insert(ctx.beams, { b, b.TextureSpeed }); park(ctx, b)
	return b, a0, a1
end

local function drive(inst, d, u, t, scale)
	for k, env in d do
		if type(env) == "function" then inst[k] = env(u, t)
		else
			local v = Kit.eval(env, u)
			if k == "Width0" or k == "Width1" then v *= scale
			elseif k == "Transparency" and inst:IsA("Beam") then v = NumberSequence.new(math.clamp(v, 0, 1)) end
			inst[k] = v
		end
	end
end

function MAKE.beam(ctx, layer)
	local b, a0, a1 = newBeam(ctx, layer)
	local function put()
		local cf = place(ctx, layer)
		a0.WorldCFrame = along(cf * ((layer.a or Vector3.zero) * ctx.scale), cf:VectorToWorldSpace((layer.b or Vector3.yAxis) - (layer.a or Vector3.zero)))
		a1.WorldCFrame = a0.WorldCFrame.Rotation + cf * ((layer.b or Vector3.yAxis) * ctx.scale)
	end
	return { inst = b, dur = layer.dur, start = put, stop = function() b.Enabled = false end,
		step = function(u, t) if layer.follow then put() end; if not unpark(ctx, b) then return end; drive(b, layer.drive or {}, u, t, ctx.scale) end }
end

-- path = { side = studs, up = studs } bends the A->B line, or points = fn(from, to) -> 4 cubic points (Kit.helix makes them); head/tail say which piece of it is visible
-- a piece of a screw thread round a vertical axis, for ribbons that climb a pillar. angles in degrees, arc up to about 120
function Kit.helix(centre, radius, a0, arc, y0, y1)
	local r0, r1 = math.rad(a0), math.rad(a0 + arc)
	local function at(a, y) return centre + Vector3.new(math.cos(a) * radius, y, math.sin(a) * radius) end
	local function tan(a) return Vector3.new(-math.sin(a), 0, math.cos(a)) end
	local k, up = 4 / 3 * math.tan(math.rad(arc) / 4) * radius, Vector3.yAxis * (y1 - y0) / 3
	return { at(r0, y0), at(r0, y0) + tan(r0) * k + up, at(r1, y1) - tan(r1) * k - up, at(r1, y1) }
end

function MAKE.ribbon(ctx, layer)
	local b, a0, a1 = newBeam(ctx, layer)
	local P
	local function aim() P = pathOf(ctx, layer) end
	return { inst = b, dur = layer.dur, start = aim, stop = function() b.Enabled = false end,
		step = function(u, t)
			if layer.follow then aim() end
			if not unpark(ctx, b) then return end
			local h, tl = math.clamp(Kit.eval(layer.head, u), 0, 1), math.clamp(Kit.eval(layer.tail, u), 0, 1)
			local q = cut(P, math.min(tl, h - 1e-3), math.max(h, 2e-3))
			a0.WorldCFrame = along(q[1], q[2] - q[1]); a1.WorldCFrame = along(q[4], q[4] - q[3])
			b.CurveSize0 = (q[2] - q[1]).Magnitude; b.CurveSize1 = (q[4] - q[3]).Magnitude
			drive(b, layer.drive or {}, u, t, ctx.scale)
		end }
end

-- a ring lies in the host's XZ plane, so offset = CFrame.identity is flat on the floor and CFrame.Angles tilts it. face = true turns it to the camera
-- arcs = { { start angle, span, variant "a"|"b", radius factor }, ... }. radius and width are envs in studs, turn an env in degrees, open an env 1 (whole) .. 0 (gone)
-- lag = how much later each next arc breaks, as a share of its life: they must not all vanish on the same frame
Kit.ARCS = { { 0, 152, "a", 1 }, { 128, 120, "b", 0.93 }, { 238, 140, "a", 1.05 } }
function MAKE.hoop(ctx, layer)
	local host = anchor(ctx, layer, place(ctx, layer)); local arcs, list = layer.arcs or Kit.ARCS, {}
	for i, arc in arcs do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment"); a0.Parent = host; a1.Parent = host
		local it = { a0 = a0, a1 = a1, arc = arc }; list[i] = it
		for k, tone in { fresh = layer.tone, torn = layer.worn } do -- the whole and the torn drawing are two beams, see Parking
			local tex = ctx.def.tex["stroke_" .. layer.style .. arc[3] .. "_" .. tone]; if tone == "" or not tex then continue end
			local b = Instance.new("Beam"); b.Attachment0 = a0; b.Attachment1 = a1; b.Segments = layer.segments or 20; b.FaceCamera = false; b.LightInfluence = 0; b.LightEmission = 0
			b.TextureMode = Enum.TextureMode.Stretch; b.TextureLength = 1; b.TextureSpeed = 0; b.Transparency = NumberSequence.new(0); b.Texture = tex
			apply(b, layer.p or {}, ctx); b.Name = layer.n .. " " .. i .. " " .. k; b.Parent = host; table.insert(ctx.beams, { b, 0 }); park(ctx, b); it[k] = b
		end
	end
	local function hide(it) for _, k in { "fresh", "torn" } do if it[k] then park(ctx, it[k]) end end end
	local colors, placed, last, over = layer.colors, false, -1, false
	return { inst = host, dur = layer.dur, start = function() end, stop = function() for _, it in list do hide(it) end end,
		step = function(u, t)
			if layer.every then -- endless rings: a new one every `every` seconds. fx:Finish() restarts the clock, which is the sign to stop
				over = over or t < last; last = t; t %= layer.every; u = math.min(t / layer.cycle, 1)
				if over or t > layer.cycle then for _, it in list do hide(it) end; return end
			end
			if not placed or layer.follow or layer.face then
				placed = true; host.CFrame = place(ctx, layer)
				if layer.face then host.CFrame = CFrame.lookAt(host.Position, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(math.rad(-90), 0, 0) end
			end
			local c = math.min(t / (layer.clock or layer.cycle or layer.dur), 1) -- shape runs on the ring's own clock, so back, body and fill can't drift apart although they live for different times
			local R, W, turn = Kit.eval(layer.radius, c) * ctx.scale, Kit.eval(layer.width, c) * ctx.scale, math.rad(Kit.eval(layer.turn or 0, c))
			for i, it in list do
				local arc = it.arc; local late = (layer.lag or 0.12) * (i * 2 % #list) / math.max(#list - 1, 1)
				local open = math.clamp(Kit.eval(layer.open or 1, math.clamp(u - late, 0, 1) / (1 - (layer.lag or 0.12))), 0, 1)
				local worn = u >= (layer.wear or 2) - (layer.lag or 0.12) + late
				local b, other = worn and it.torn or not worn and it.fresh, worn and it.fresh or not worn and it.torn -- the fill has no torn drawing: it simply goes first
				if other then park(ctx, other) end
				if open <= 0.02 then hide(it); continue end
				if not b or not unpark(ctx, b) then continue end
				local span = math.rad(arc[2]) * open; local r = math.max(R * (arc[4] or 1), 0.01); local s = math.rad(arc[1]) + turn + math.rad(arc[2]) * (1 - open) -- its tail lets go, the head keeps running
				local w = math.min(W * (0.35 + 0.65 * open), r * 1.3);
				local function at(q) local rad = Vector3.new(math.cos(q), 0, math.sin(q)); local tan = Vector3.new(-math.sin(q), 0, math.cos(q)); return CFrame.fromMatrix(rad * r, tan, -rad, tan:Cross(-rad)) end -- the right side of the drawing points outwards
				it.a0.CFrame = at(s); it.a1.CFrame = at(s + span); local k = 4 / 3 * math.tan(span / 4) * r; b.CurveSize0 = k; b.CurveSize1 = k; b.Width0 = w; b.Width1 = w
				if colors then b.Color = ColorSequence.new(Kit.eval(colors, u)) end
			end
		end }
end

-- Kit.ring: one finished ring = black back, body and hot fill as three hoops cut from one drawing. Returns layers: for _, l in Kit.ring{...} do add(l) end
--   Kit.ring{ n =, at =, dur =, style = "shock"|"brush"|"petal"|"splat", r = final radius, w = thickness at its fattest, ramp = { WHITE, PALE, BODY, DEEP },
--             on =, offset =, follow =, face =, z = ZOffset, turn = degrees it travels, arcs =, ink = outline colour (black), every = seconds (an endless pulse), close = true (a ring that shrinks and slams shut at at + dur), fill = false (no hot layer) }
-- Its life: born fat and small -> 85% of its radius in the first fifth -> hangs, thin, still turning -> tears -> the arcs let go one after another. Opacity never changes
function Kit.ring(o)
	local out, W, P, B, D = {}, Color3.fromHex(o.ramp[1]), Color3.fromHex(o.ramp[2]), Color3.fromHex(o.ramp[3]), Color3.fromHex(o.ramp[4])
	local r, w, turn = o.r, o.w or o.r * 0.8, o.turn or 70
	local radius = o.close and { { 0, r }, { 0.55, r * 0.8, "io" }, { 1, r * 0.06, "in" } } or { { 0, r * 0.34 }, { 0.2, r * 0.86, "out" }, { 1, r * 1.04, "out" } }
	local width = o.close and { { 0, w * 0.25 }, { 0.6, w * 0.6 }, { 1, w, "in" } } or { { 0, w * 0.75 }, { 0.09, w, "out" }, { 0.45, w * 0.7, "io" }, { 1, w * 0.42 } }
	local open = o.close and { { 0, 0.15 }, { 0.5, 0.9, "out" }, { 1, 1 } } or { { 0, 1 }, { 0.5, 1 }, { 1, 0, "io" } }
	local spin = o.close and { { 0, 0 }, { 1, turn * 2.4, "in" } } or { { 0, 0 }, { 0.25, turn * 0.6, "out" }, { 1, turn } }
	local function hoop(tone, worn, z, life, bright, colors)
		table.insert(out, { n = o.n .. " " .. tone, kind = "hoop", at = o.at, dur = o.every and math.huge or o.dur * life, every = o.every, cycle = o.dur * life, on = o.on, along = o.along, offset = o.offset, follow = o.follow, face = o.face, arcs = o.arcs, segments = o.segments, style = o.style or "shock", tone = tone, worn = worn, wear = o.close and 2 or (o.wear or 0.42) / life, peek = o.peek or { 0.12, 0.55 },
			clock = o.dur, radius = radius, width = width, turn = spin, open = open, lag = o.close and 0 or o.lag, colors = colors, p = { Brightness = bright, ZOffset = (o.z or 0) + z } })
	end
	hoop("back", "wornback", 0, o.close and 1 or 1.08, o.ink and 1 or 0, { { 0, Color3.fromHex(o.ink or "000000") }, { 1, Color3.fromHex(o.ink or "000000") } }) -- the outline outlives the light
	hoop("body", "worn", 0.15, 1, o.bright or 2, o.close and { { 0, D }, { 0.7, B }, { 1, P } } or { { 0, P }, { 0.1, B }, { 0.6, B }, { 1, D } })
	if o.fill ~= false then hoop("hot", "", 0.3, o.close and 1 or 0.46, 1.5, { { 0, Color3.new(1, 1, 1) }, { 0.3, W }, { 1, P } }) end
	return out
end
-- Kit.comet: something that flies and can be FOLLOWED BY EYE. Returns layers. from -> to on a curved path:
--   a bright redrawn head on the tip + the main ribbon (dark, lit, hot) + two thin strokes that braid round it + flecks shed along the way + a dark after-line that marks the route and lets go last
--   Kit.comet{ n =, at =, dur = flight time, path = { side =, up = } or points =, w = width of the main ribbon, ramp =, tex = "strands", head = "core" or false, headSize = x w, braid = 0.6 (studs of swing x w), z = }
function Kit.comet(o)
	local out, w, z, W, P, B, D = {}, o.w or 2, o.z or 0, o.ramp[1], o.ramp[2], o.ramp[3], o.ramp[4]
	local fly, land = o.dur, o.ease or "in"
	local function add(l) l.at = l.at or o.at; l.path = l.path or not l.ride and o.path or nil; l.points = l.points or not l.ride and o.points or nil; table.insert(out, l) end
	local function env(life, late) return { { 0, 0 }, { math.min(fly / life, 0.98), 1, land }, { 1, 1 } }, { { 0, 0 }, { math.min(fly / life, 0.98), late }, { 1, 1, "io" } } end
	for _, k in { { "dark", 1.7, -0.3, "000000", 0, 0.17 }, { "lit", 1.45, 0, { { 0, D }, { 0.5, B }, { 1, P } }, 1.9, 0.13 }, { "hot", 1.3, 0.2, W, 1.5, 0.08 } } do
		local life = fly + k[6]; local head, tail = env(life, 0.38)
		add({ n = o.n .. " " .. k[1], kind = "ribbon", dur = life, head = head, tail = tail, peek = { 0.5 }, p = { tex = (o.tex or "strands") .. (k[1] == "hot" and "_hot" or ""), Color = k[4], Brightness = k[5], LightEmission = 0, ZOffset = z + k[3], TextureSpeed = -1.5, TextureLength = 9, TextureMode = Enum.TextureMode.Wrap },
			drive = { Width0 = 0.05, Width1 = { { 0, w * k[2] }, { math.min(fly / life, 0.98), w * k[2] }, { 1, 0, "in" } } } })
	end
	for i, s in { 1, -1 } do -- the braid: same paint, same ramp, a little late, swinging to opposite sides, so the eye gets three lines to one point
		local life = fly + 0.18 + 0.06 * i; local head, tail = env(life, 0.2)
		local function points(A, C)
			local q = pathOf({ from = A, to = C }, o); local d = (q[4] - q[1]); local up = d:Cross(q[2] - q[1]); up = up.Magnitude > 0.1 and up.Unit or Vector3.yAxis; local swing = up * s * w * (o.braid or 0.9) * 1.6
			return { q[1], q[2] + swing, q[3] - swing * 1.2, q[4] }
		end
		for _, k in { { "back", 1.15, -0.5, "000000", 0 }, { "body", 1.15, -0.4, i == 1 and { { 0, B }, { 1, P } } or { { 0, D }, { 1, B } }, 2.1 } } do
			add({ n = o.n .. " trail " .. i .. " " .. k[1], kind = "ribbon", dur = life, points = points, head = head, tail = tail, peek = { 0.5 }, p = { tex = "stroke_brush" .. (i == 1 and "a" or "b") .. "_" .. k[1], Color = k[4], Brightness = k[5], LightEmission = 0, ZOffset = z + k[3], TextureSpeed = 0, TextureLength = 1, TextureMode = Enum.TextureMode.Stretch }, drive = { Width0 = w * k[2], Width1 = w * k[2] } })
		end
	end
	do -- after-line: the route stays readable for a moment after the hit, then unwinds from its start
		local life = fly + 0.30
		add({ n = o.n .. " after-line", kind = "ribbon", dur = life, head = { { 0, 0 }, { fly / life, 1, land }, { 1, 1 } }, tail = { { 0, 0 }, { fly / life, 0.04 }, { 1, 1, "in" } }, peek = { 0.75 }, p = { tex = "stroke_brusha_worn", Color = D, Brightness = 1.6, LightEmission = 0, ZOffset = z - 0.7, TextureSpeed = 0, TextureLength = 1, TextureMode = Enum.TextureMode.Stretch }, drive = { Width0 = w * 0.8, Width1 = w * 0.8 } })
	end
	local ride = { path = o.path, points = o.points, head = { { 0, 0 }, { 1, 1, land } } }
	if o.head ~= false then
		for _, k in { { "back", 1.12, 0, "000000", 0 }, { "body", 1, 0.2, B, 2.3 }, { "hot", 0.86, 0.4, W, 1.7 } } do
			add({ n = o.n .. " head " .. k[1], kind = "burst", ride = ride, rate = 1 / 0.05, count = 1, dur = fly, p = { tex = (o.head or "core") .. "_" .. k[1], Lifetime = 0.055, Rotation = k[1] == "x" and 0 or 40, LockedToPart = true, ZOffset = z + w * 0.6 + k[3], Color = k[4], Brightness = k[5], LightEmission = 0, Size = w * (o.headSize or 0.8) * k[2] } })
		end
	end
	add({ n = o.n .. " flecks", kind = "burst", ride = ride, rate = o.flecks or 70, dur = fly, p = { tex = "shard2x2_body", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = 0, FlipbookStartRandom = true, Orientation = Enum.ParticleOrientation.VelocityParallel, EmissionDirection = Enum.NormalId.Left, SpreadAngle = { 35, 35 },
		Rotation = -90, Speed = { w * 3, w * 9 }, Drag = 5, Lifetime = { 0.14, 0.32 }, ZOffset = z + 0.3, Color = { { 0, W }, { 0.3, P }, { 1, B } }, Brightness = 2.4, LightEmission = 0, Size = { { 0, w * 0.1 }, { 0.15, w * 0.24, "out", w * 0.1 }, { 1, 0, "in" } }, Squash = { { 0, 1.8 }, { 1, 0.6 } } } })
	return out
end

-- trail: real motion, so it follows whatever the animation does. where it sits: limb = "RightHand" (R15) or a list of names, on the character of `on`; or ride = like above
--   a, b = the two edges in studs in the limb's space. Three Trails: wide black, body, narrow pale, all with one texture. life = seconds the line stays
function MAKE.trail(ctx, layer)
	local host = anchor(ctx, layer, CFrame.identity); local limb, list = nil, {}
	local a, b = layer.a or Vector3.new(0, -0.4, 0), layer.b or Vector3.new(0, -1.6, 0); local mid = (a + b) / 2
	for _, k in { { 1.3, "000000", 0, 1.2, "" }, { 1, layer.color, layer.bright or 1.9, 1, "" }, { 0.45, layer.hot, 1.5, 0.6, "" } } do
		if not k[2] then continue end
		local a0, a1, t = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
		a0.Position = (mid + (a - mid) * k[1]) * ctx.scale; a1.Position = (mid + (b - mid) * k[1]) * ctx.scale; a0.Parent = host; a1.Parent = host
		t.Attachment0 = a0; t.Attachment1 = a1; t.FaceCamera = layer.face ~= false; t.LightInfluence = 0; t.LightEmission = 0; t.Brightness = k[3]; t.Color = Kit.col(k[2]); t.Lifetime = (layer.life or 0.22) * k[4]; t.MinLength = 0.05
		t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.8), NumberSequenceKeypoint.new(1, 0) }); t.Transparency = NumberSequence.new(0)
		t.Texture = ctx.def.tex[layer.tex or "strands"] or ""; t.TextureMode = Enum.TextureMode.Wrap; t.TextureLength = layer.length or 7; t.Enabled = false; t.Parent = host; table.insert(list, t)
	end
	local function put(u)
		if layer.ride then host.CFrame = riding(ctx, layer.ride, u); return true end
		if not limb or not limb.Parent then
			local who = ctx.target[layer.on or "from"]; local m = typeof(who) == "Instance" and who:FindFirstAncestorOfClass("Model"); limb = nil
			for _, name in type(layer.limb) == "table" and layer.limb or { layer.limb } do limb = limb or m and m:FindFirstChild(name) end
		end
		if limb then host.CFrame = limb.CFrame end
		return limb ~= nil
	end
	local function on(v) for _, t in list do t.Enabled = v end end
	return { inst = host, dur = layer.dur + (layer.life or 0.22) * 1.2, start = function() local ok = put(0); for _, t in list do t:Clear() end; on(ok) end, stop = function() on(false) end,
		step = function(_, t) put(math.clamp(t / layer.dur, 0, 1)); if t >= layer.dur then on(false) end end }
end

function MAKE.part(ctx, layer)
	local p = layer.template and layer.template:Clone() or Instance.new("Part")
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	if not layer.template then p.Material = Enum.Material.Neon end
	apply(p, layer.p or {}, ctx)
	local base, cf = (layer.p and layer.p.Size or p.Size) * ctx.scale, place(ctx, layer)
	p.CFrame = cf; p.Name = layer.n; local shown = p.Transparency; p.Transparency = 1; p.Parent = ctx.folder
	return { inst = p, dur = layer.dur, start = function() cf = place(ctx, layer); p.CFrame = cf; p.Transparency = shown end, stop = function() p.Transparency = 1 end,
		step = function(u, t)
			local d = layer.drive or {}
			for k, env in d do
				if k == "Size" then
					local v = type(env) == "function" and env(u, t) or Kit.eval(env, u)
					p.Size = type(v) == "number" and base * v or v * ctx.scale
				elseif k == "CFrame" then p.CFrame = cf * env(u, t)
				else p[k] = type(env) == "function" and env(u, t) or Kit.eval(env, u) end
			end
		end }
end

function MAKE.stamp(ctx, layer)
	local host = anchor(ctx, layer, place(ctx, layer))
	local g, i = Instance.new("BillboardGui"), Instance.new("ImageLabel")
	g.AlwaysOnTop = true; g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; g.ClipsDescendants = false; i.ZIndex = 1; g.LightInfluence = 0; g.Enabled = false; g.Adornee = host; g.StudsOffset = Vector3.new(0, 0, layer.z or 0); g.Parent = host
	i.BackgroundTransparency = 1; i.Size = UDim2.fromScale(1, 1); i.Image = ctx.def.tex[layer.p.tex] or layer.p.tex; i.ImageColor3 = Color3.fromHex(layer.p.color or "000000"); i.Rotation = -(layer.p.rot or 0); -- a GUI turns clockwise, a particle anticlockwise: this makes rot equal Rotation
	i.Parent = g
	return { inst = i, dur = layer.dur, start = function() host.CFrame = place(ctx, layer); g.Enabled = true end, stop = function() g.Enabled = false end,
		step = function(u) local s = Kit.eval(layer.size, u) * ctx.scale; g.Size = UDim2.fromScale(s, s / (layer.p.w or 1)); i.ImageTransparency = Kit.eval(layer.fade or 0, u) end }
end

function MAKE.call(ctx, layer) return { dur = 0, start = function() if not ctx.preview or layer.always then layer.fn(ctx) end end, step = function() end } end

---------------------------------------------------------------- impact frames
-- ink       VFX and characters solid black, world pushed to white but still readable (works on bright AND dark maps)
-- negative  the whole picture inverted, greyscale (best on dark maps, where a bright effect turns black)
-- white     world white, VFX black, no world detail     black  world black, VFX white-hot
-- duo       two flat inks: near-black and the frame's tint (tint = Color3)
-- exposure and ambient are for a DARK map; daylight() fades them out so a bright map is not burnt to blank white
local function daylight() -- 0 = night or cave, 1 = midday
	local sun = math.clamp(Lighting:GetSunDirection().Y * 1.6, 0, 1) * math.clamp(Lighting.Brightness / 2, 0, 1)
	local o = Lighting.OutdoorAmbient; return math.clamp(sun * 0.75 + math.max(o.R, o.G, o.B) * 0.5, 0, 1)
end
Kit.Frames = {
	ink = { Saturation = -1, Contrast = 0.6, Brightness = 0.1, exposure = 2.2, ambient = 200, sky = 96, vfx = "ink", chars = Color3.new() },
	negative = { Saturation = -1, Contrast = -3, Brightness = 0 },
	white = { Saturation = -1, Contrast = 6, Brightness = 3.2, vfx = "ink", chars = Color3.new() },
	black = { Saturation = -1, Contrast = 4, Brightness = -2, vfx = "hot", chars = Color3.new() },
	duo = { Saturation = -1, Contrast = 0.6, Brightness = 0.1, exposure = 2.2, ambient = 200, sky = 96, vfx = "ink", chars = Color3.new() },
	none = { Saturation = 0, Contrast = 0, Brightness = 0 },
}
local owner -- only one effect may own the screen at a time
local lastFrame, lastOwner = -math.huge, nil
Kit.FrameGap = 1 -- seconds between the impact frames of two different effects on one screen (photosensitivity: see references/impact-frames.md)
function MAKE.iframe(ctx, layer)
	local total = 0
	for _, f in layer.frames do total += f.d end
	local cc, saved, marks, current, light, daylight_, sky, quiet = nil, {}, {}, nil, nil, 0, nil, {}
	local function ink(mode)
		for e, b in saved do if e.Parent then e.Brightness = b end end
		if not mode then return end
		for _, list in { ctx.emitters, ctx.beams } do
			for _, it in list do
				local e = type(it) == "table" and it[1] or it
				if saved[e] == nil then saved[e] = e.Brightness end
				e.Brightness = mode == "ink" and 0 or math.max(saved[e], 6)
			end
		end
	end
	local function chars(color)
		for _, h in marks do h:Destroy() end
		table.clear(marks)
		if not color then return end
		for _, m in ctx.chars do
			local h = Instance.new("Highlight"); h.FillColor = color; h.FillTransparency = 0; h.OutlineTransparency = 1
			h.DepthMode = Enum.HighlightDepthMode.Occluded; h.Adornee = m; h.Parent = ctx.folder; table.insert(marks, h)
		end
	end
	local allowed = not GuiService.ReducedMotionEnabled
	return { dur = total, start = function()
			local soon = lastOwner ~= ctx and os.clock() - lastFrame < Kit.FrameGap and not ctx.preview
			if not allowed or soon or (owner and owner ~= ctx) or ctx.local_ == false then allowed = false; return end
			owner = ctx; lastOwner = ctx; daylight_ = daylight(); light = { ExposureCompensation = Lighting.ExposureCompensation, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient }
			for _, e in Lighting:GetChildren() do -- bloom, blur and depth of field smear a silhouette: an impact frame must be crisp
				if e:IsA("PostEffect") and e.Enabled then e.Enabled = false; table.insert(quiet, e) end
			end
			cc = Instance.new("ColorCorrectionEffect"); cc.Name = "VFXImpactFrame"; cc.Parent = Lighting
		end,
		step = function(_, t)
			if not cc then return end
			local acc, now = 0, layer.frames[#layer.frames]
			for _, f in layer.frames do acc += f.d; if t < acc then now = f; break end end
			if now == current then return end
			current = now
			local m = Kit.Frames[now.mode] or Kit.Frames.none
			cc.Saturation = now.Saturation or m.Saturation; cc.Contrast = now.Contrast or m.Contrast
			cc.Brightness = now.Brightness or m.Brightness; cc.TintColor = now.tint or Color3.new(1, 1, 1)
			-- exposure MULTIPLIES, so black ink stays exactly black while a dark map is lifted to readable white
			local dim = 1 - daylight_
			Lighting.ExposureCompensation = light.ExposureCompensation + (now.exposure or (m.exposure or 0) * (0.18 + 0.82 * dim))
			local a = dim > 0.4 and (now.ambient or m.ambient)
			Lighting.Ambient = a and Color3.fromRGB(a, a, a) or light.Ambient
			Lighting.OutdoorAmbient = a and Color3.fromRGB(a, a, a) or light.OutdoorAmbient
			-- a night sky ignores exposure and stays black, which would swallow a black silhouette: put a pale wall far behind the scene
			local wall = dim > 0.4 and (now.sky or m.sky)
			if sky then sky:Destroy(); sky = nil end
			if wall then
				local cam = workspace.CurrentCamera
				sky = Instance.new("Part"); sky.Name = "VFXSkyWall"; sky.Anchored = true; sky.CanCollide = false; sky.CanQuery = false; sky.CanTouch = false; sky.CastShadow = false
				sky.Material = Enum.Material.Neon; sky.Color = Color3.fromRGB(wall, wall, wall); sky.Size = Vector3.new(2048, 2048, 1)
				sky.CFrame = cam.CFrame * CFrame.new(0, 0, -600); sky.Parent = ctx.folder
			end
			ink(m.vfx); chars(m.chars)
		end,
		stop = function()
			if not cc then return end
			if sky then sky:Destroy(); sky = nil end
			cc:Destroy(); cc = nil; ink(nil); chars(nil); owner = nil; lastFrame = os.clock()
			for k, v in light do Lighting[k] = v end
			for _, e in quiet do e.Enabled = true end; table.clear(quiet)
		end }
end

---------------------------------------------------------------- playing
function Kit.play(def, o)
	o = o or {}
	local folder = Instance.new("Folder"); folder.Name = "FX_" .. (def.name or "effect"); folder.Parent = o.parent or workspace
	local function where(a) return typeof(a) == "Instance" and (a:IsA("Attachment") and a.WorldPosition or a.Position) or a end
	local cf = o.cf or CFrame.new(where(o.to) or Vector3.zero)
	local ctx = { def = def, folder = folder, cf = cf, from = where(o.from) or cf.Position, to = where(o.to) or cf.Position, scale = o.scale or 1,
		emitters = {}, beams = {}, frame = 0, chars = o.chars or {}, preview = o.preview, local_ = o.screen, target = o }
	local fx = { t = 0, speed = o.speed or 1, Done = false, ctx = ctx }
	ctx.fx = fx
	local items, dur = {}, def.dur or 0
	for _, layer in def.layers do
		if (not o.solo or layer.n == o.solo) and not (o.hide and o.hide[layer.n]) then
			local it = MAKE[layer.kind](ctx, layer)
			it.at = layer.at or 0; it.state = 0; it.layer = layer; it.dur = it.dur or 0.2
			dur = math.max(dur, it.at + it.dur); table.insert(items, it)
		end
	end
	fx.dur = dur
	function fx:SetSpeed(s)
		self.speed = s
		for _, e in ctx.emitters do e.TimeScale = math.clamp(s, 0, 1) end
		for _, b in ctx.beams do b[1].TextureSpeed = b[2] * s end
	end
	function fx:Tick(dt)
		self.t += dt * self.speed; ctx.frame += 1
		if ctx.dock and workspace.CurrentCamera then ctx.dock[1].CFrame = workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -6) end
		if typeof(o.from) == "Instance" and o.from.Parent then ctx.from = where(o.from) end
		if typeof(o.to) == "Instance" and o.to.Parent then ctx.to = where(o.to) end
		for _, it in items do
			local t = self.t - it.at
			if it.state == 0 and t >= 0 then it.state = 1; it.start() end
			if it.state == 1 then
				if t >= it.dur then it.step(1, it.dur); it.state = 2; if it.stop then it.stop() end
				else it.step(math.clamp(t / it.dur, 0, 1), t) end
			end
		end
		if self.t >= dur + 0.05 then self:Stop() end
	end
	function fx:Finish()
		if self.ending then return end
		self.ending = true; dur = self.t
		for _, it in items do
			if it.state == 0 then it.state = 2
			elseif it.state == 1 then
				if it.inst and it.inst:IsA("ParticleEmitter") then it.inst.Enabled = false; it.dur = self.t - it.at + it.inst.Lifetime.Max
				elseif it.dur == math.huge then it.at = self.t; it.dur = 0.3 end
				dur = math.max(dur, it.at + it.dur)
			end
		end
	end
	function fx:Stop()
		if self.Done then return end
		self.Done = true; if self.conn then self.conn:Disconnect() end
		for _, it in items do if it.state == 1 and it.stop then it.stop() end end
		folder:Destroy()
	end
	fx:SetSpeed(fx.speed)
	if not o.manual then
		local signal = RunService:IsClient() and RunService.RenderStepped or RunService.Heartbeat
		fx.conn = signal:Connect(function(dt) fx:Tick(math.min(dt, 1 / 20)) end)
	end
	return fx
end

-- Hit-stop: freezes the fighters' animations and slows the effect to a crawl, then puts both back. Use it from a call layer:
--   { n = "hit-stop", kind = "call", at = BEAT.hit, fn = function(ctx) Kit.hitstop(ctx, 0.07) end }
-- bodiesOnly = true during an impact frame: the frame is timed by the effect's clock, so slowing that clock would stretch the frame
local held = setmetatable({}, { __mode = "k" })
function Kit.hitstop(ctx, seconds, bodiesOnly)
	local mine, fx = {}, ctx.fx
	for _, c in ctx.chars do
		local animator = c:FindFirstChildWhichIsA("Animator", true)
		for _, track in animator and animator:GetPlayingAnimationTracks() or {} do
			if held[track] == nil then held[track] = track.Speed; table.insert(mine, track); track:AdjustSpeed(0) end -- a second hit-stop on top must not save the 0
		end
	end
	local was = fx.speed; local slow = not bodiesOnly and not fx.held
	if slow then fx.held = true; fx:SetSpeed(was * 0.05) end
	task.delay(seconds, function()
		for _, track in mine do track:AdjustSpeed(held[track] or 1); held[track] = nil end
		if slow then fx.held = nil; if not fx.Done then fx:SetSpeed(was) end end
	end)
end

-- Upload is not enough: a texture drawn for the first time appears late. Call this when the attack is equipped.
-- downloads every texture, then draws each one once as a speck in front of the camera. Both halves matter: a Beam whose texture was never drawn before
-- shows up as a solid white band for its first frames, and a ring would open as a white disc
local warmed = {}
function Kit.preload(def)
	local list, fresh = {}, {}
	for _, id in def.tex do
		if not warmed[id] then
			warmed[id] = true; table.insert(fresh, id)
			local d = Instance.new("Decal"); d.Texture = id; table.insert(list, d) -- instances, not bare ids: PreloadAsync fails on the id text of an image
		end
	end
	if #list == 0 then return end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
	local cam = workspace.CurrentCamera; if not cam or not RunService:IsClient() then return end
	local host = Instance.new("Part"); host.Name = "FX_warm"; host.Anchored = true; host.CanCollide = false; host.CanQuery = false; host.CanTouch = false; host.Transparency = 1; host.Size = Vector3.one * 0.05
	for i, id in fresh do
		local a0, a1, b = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a0.Position = Vector3.new((i % 12) * 0.02 - 0.12, 0, 0); a1.Position = a0.Position + Vector3.new(0, 0.02, 0); a0.Parent = host; a1.Parent = host
		b.Attachment0 = a0; b.Attachment1 = a1; b.Width0 = 0.02; b.Width1 = 0.02; b.FaceCamera = true; b.Segments = 1; b.Texture = id; b.Transparency = NumberSequence.new(0.98); b.Parent = host
	end
	host.CFrame = cam.CFrame * CFrame.new(0, 0, -6); host.Parent = workspace
	local t0 = os.clock()
	while os.clock() - t0 < 1 do host.CFrame = cam.CFrame * CFrame.new(0, 0, -6); RunService.RenderStepped:Wait() end
	host:Destroy()
end

return Kit
