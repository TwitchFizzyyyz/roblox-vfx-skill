--!nonstrict
-- Skyfall: worked example of a heavy ultimate. Sky charge, fall, contact, a short build-up, an ink impact frame that HIDES THE SWAP, a pillar, an orderly shutdown.
-- from = point in the sky, to = point on the ground. D sets every size, BEAT sets every time.
return function(Kit, tex)
	local D, H = 6, 60
	local BEAT = { charge = 0, fall = 0.80, contact = 1.04, build = 1.10, frame = 1.62, payoff = 1.70, close = 2.75 }
	local WHITE, PALE, BODY, DEEP, DARK, WARM = "F5FEFF", "BEDFFD", "2F5CFF", "1A34C0", "050B24", "FF6A2B"
	local P, OV = Enum.ParticleOrientation, { FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookBlendFrames = false }
	local L = {}
	local function add(l) table.insert(L, l) end
	local function all(t) for _, l in t do add(l) end end
	local RAMP = { WHITE, PALE, BODY, DEEP }
	local function burst(n, at, on, count, p, o) o = o or {}; o.n, o.kind, o.at, o.on, o.count, o.p = n, "burst", at, on, count, p; add(o) end
	local function with(a, b) local c = table.clone(a); for k, v in b do c[k] = v end; return c end

	-- same drawing cut into halo, black back, body and hot fill (see VoidBarrage for the full story)
	local function star(n, set, at, on, size, rot, life, rim, o)
		local lift = size * 0.9; o = o or {}
		local function curve(m) return { { 0, size * m }, { 0.3, size * m * 0.95 }, { 1, size * m * (o.to or 0.5), "in" } } end
		burst(n .. " halo", at, on, 1, { tex = "glow", Lifetime = life * 1.3, ZOffset = lift - 0.3, Color = rim or BODY, Brightness = 1.8, LightEmission = 1, Size = curve(1.3), Transparency = { { 0, 0.3 }, { 1, 1 } } }, { offset = o.offset })
		for _, r in { { "back", 1.05, 0, "000000", 0, 1.25 }, { "body", 1, 0.2, rim or { { 0, BODY }, { 1, DEEP } }, 2.2, 1 }, { "hot", 0.88, 0.4, { { 0, "FFFFFF" }, { 0.4, WHITE }, { 1, PALE } }, 1.7, 0.85 } } do
			burst(n .. " " .. r[1], at, on, 1, { tex = set .. "_" .. r[1], Lifetime = life * r[6], Rotation = rot, ZOffset = lift + r[3], Color = r[4], Brightness = r[5], Size = curve(r[2]), Squash = o.squash or 0 }, { offset = o.offset, peek = { 0.15 } })
		end
	end

	---------------------------------------------------------------- 1. charge in the sky: small, restless, mostly dark
	burst("glint", 0, "from", 1, { tex = "flare", Lifetime = 0.1, Rotation = 20, ZOffset = 4, Color = WHITE, Brightness = 4, LightEmission = 1, Size = { { 0, D * 1.6 }, { 1, D * 0.4, "in" } } })
	for i = 0, 5 do
		star("orb " .. i + 1, "core", 0.04 + 0.13 * i, "from", D * (0.55 + 0.09 * i), i * 137 % 360, 0.15, nil, { to = 0.95 })
		burst("shell " .. i + 1, 0.10 + 0.13 * i, "from", 1, { tex = "web_body", Lifetime = 0.09, Rotation = i * 71, ZOffset = D, Color = PALE, Brightness = 2, Size = D * (0.95 + 0.12 * i) }) -- cracked shell, on for 0.09 s and off for 0.04 s
	end
	burst("warm arc", 0.35, "from", 1, with(OV, { tex = "cresAflip_body", Lifetime = 0.4, Rotation = 40, RotSpeed = 160, ZOffset = D + 1, Color = WARM, Brightness = 2, Size = { { 0, D * 1.0 }, { 1, D * 1.5, "out" } } })) -- the accent: one per beat, under 3% of the picture

	---------------------------------------------------------------- 2. fall: a comet: redrawn head, main ribbon, two braided trails
	all(Kit.comet{ n = "fall", at = BEAT.fall, dur = BEAT.contact - BEAT.fall, path = { side = 1.5, up = 0 }, w = 4.6, ramp = RAMP, ease = "lin", headSize = 1.15, flecks = 110 })

	---------------------------------------------------------------- 3. contact, then a held breath
	star("contact", "star", BEAT.contact, "to", D * 1.25, 70, 0.12, nil, { offset = Vector3.new(0, 2, 0) })
	all(Kit.ring{ n = "contact ring", at = BEAT.contact + 0.02, dur = 0.42, style = "splat", r = D * 2, ramp = RAMP, on = "to", offset = Vector3.new(0, 0.3, 0), z = 5 })
	all(Kit.ring{ n = "closing ring", at = BEAT.frame - 0.34, dur = 0.34, close = true, style = "brush", r = D * 3, w = D, ramp = RAMP, on = "to", offset = Vector3.new(0, 0.4, 0), z = 5 }) -- a countdown on the floor: shuts on the first black frame
	for i = 0, 3 do -- build-up: the shell closes in while shards are pulled to the centre
		local g = 1.05 - 0.17 * i
		burst("build shell " .. i + 1, BEAT.build + 0.12 * i, "to", 1, { tex = "web_body", Lifetime = 0.10, Rotation = 50 + i * 113, ZOffset = D * 1.5, Color = i == 2 and WARM or PALE, Brightness = 2, Size = D * g }, { offset = Vector3.new(0, 4, 0) })
		star("seed " .. i + 1, "core", BEAT.build + 0.12 * i, "to", D * (0.35 + 0.1 * i), i * 77, 0.13, nil, { to = 0.95, offset = Vector3.new(0, 4, 0) })
	end
	burst("gather", BEAT.build, "to", nil, { tex = "shard2x2_body", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = 0, FlipbookStartRandom = true, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = P.VelocityParallel, Rotation = -90, Speed = { 24, 34 }, Lifetime = { 0.2, 0.28 }, Color = { { 0, BODY }, { 1, PALE } }, Brightness = 2, Size = { { 0, 0.1 }, { 0.4, 1, "out" }, { 1, 0.1, "in" } }, Squash = 1.2 }, { rate = 60, dur = 0.28, offset = Vector3.new(0, 4, 0), box = Vector3.one * D * 2.6 })

	---------------------------------------------------------------- 4. impact frame: splat, taller, and by the third drawing the pillar is already standing
	add({ n = "frame", kind = "iframe", at = BEAT.frame, frames = { { mode = "ink", d = 0.12 } } })
	add({ n = "drawing 1", kind = "stamp", at = BEAT.frame, dur = 0.04, on = "to", offset = Vector3.new(0, 4, 0), p = { tex = "star_back", rot = 70 }, size = D * 3.2 })
	add({ n = "drawing 2", kind = "stamp", at = BEAT.frame + 0.04, dur = 0.04, on = "to", offset = Vector3.new(0, 14, 0), p = { tex = "core_back", rot = 0, w = 0.42 }, size = D * 3 })
	add({ n = "drawing 3", kind = "stamp", at = BEAT.frame + 0.08, dur = 0.04, on = "to", offset = Vector3.new(0, 4, 0), p = { tex = "star_back", rot = 200 }, size = D * 4.4 })

	-- the core stays at Brightness 1.5: past about 2 the white is so strong that black bands in front of it turn grey
	---------------------------------------------------------------- 5. pillar: full size on its first frame, settles thinner, closes by WIDTH
	local life = BEAT.close - BEAT.payoff + 0.42
	local on, off = 0.10 / life, (BEAT.close - BEAT.payoff) / life
	local function width(w) return { { 0, w * 1.35 }, { on * 3, w, "out" }, { off, w * 0.92 }, { 1, 0, "in" } } end
	for _, k in { { "glow", 26, -1.2, BODY, 1.6, "softbar", 1, 0.25 }, { "back", 11, -0.6, "000000", 0, "strands", 0, 0 }, { "body", 10.2, -0.3, BODY, 1.8, "strands", 0, 0 }, { "shoulder", 6.4, 0, "4C7DFF", 1.9, "bar", 0, 0 }, { "core", 4.0, 0.4, WHITE, 1.5, "bar", 0, 0 } } do
		add({ n = "pillar " .. k[1], kind = "beam", at = BEAT.payoff, dur = life, on = "to", a = Vector3.new(0, 0, 0), b = Vector3.new(0, H, 0), p = { tex = k[6], Color = k[4], Brightness = k[5], LightEmission = k[7], ZOffset = k[3], TextureLength = 22, TextureSpeed = -2.4, TextureMode = Enum.TextureMode.Wrap, Segments = 10 },
			drive = { Width0 = width(k[2] * 1.15), Width1 = width(k[2]), Transparency = k[8] }, peek = { 0.3 } })
	end
	for i = 0, 12 do -- ribbons and dark bands climb across the FRONT of the pillar in waves (black on white core is the strongest contrast there is); they stop BEFORE the core closes
		local dark = i % 2 == 1
		for _, k in dark and { { "band", 3.6, 3.2, "000000", 0, "strands" } } or { { "dark", 4.0, 2.4, "000000", 0, "strands" }, { "lit", 3.4, 2.6, { { 0, BODY }, { 1, PALE } }, 2.2, "strands" } } do
			add({ n = "climb " .. i + 1 .. " " .. k[1], kind = "ribbon", at = BEAT.payoff + 0.01 + 0.07 * i, dur = 0.5, points = function(_, to) return Kit.helix(to, 4.8 + 0.5 * (i % 3), 22 + (i * 23) % 26, 116, 1 + (i * 7) % 24, 13 + (i * 7) % 24) end,
				head = { { 0, 0 }, { 0.6, 1, "out" }, { 1, 1 } }, tail = { { 0, 0 }, { 0.3, 0 }, { 1, 1, "io" } }, p = { tex = k[6], Color = k[4], Brightness = k[5], ZOffset = k[3], TextureLength = 12, TextureSpeed = -1.5, TextureMode = Enum.TextureMode.Wrap }, drive = { Width0 = 0.1, Width1 = { { 0, k[2] }, { 0.6, k[2] }, { 1, 0.1, "in" } } } })
		end
	end

	---------------------------------------------------------------- 6. ground: crack, rings, crown of shards, dark smoke. The ground glow is the last light to leave
	-- ZOffset: a flat drawing on the floor fades out unless it is pulled a few studs towards the camera
	local flat = { ZOffset = 5, Orientation = P.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Speed = 0.005 }
	for _, k in { { "dark", "crack_back", 0.30, "000000", 0, 2.4, 1.02 }, { "lit", "crack_body", 0.34, { { 0, WHITE }, { 0.12, BODY }, { 0.7, BODY }, { 1, DEEP } }, 3, 2.3, 1 } } do
		burst("crack " .. k[1], BEAT.payoff, "to", 1, with(flat, { tex = k[2], Lifetime = k[6], Rotation = 30, Color = k[4], Brightness = k[5], Size = { { 0, D * 1.6 }, { 0.06, D * 2.7 * k[7], "out" }, { 1, D * 2.7 * k[7] } }, Transparency = { { 0, 0 }, { 0.75, 0 }, { 1, 1 } } }), { offset = Vector3.new(0, k[3], 0) })
	end
	-- two rings with two jobs: a heavy slow splash that shows how far the hit reaches, and a thin fast one that runs ahead of it, turning the other way
	all(Kit.ring{ n = "ground ring", at = BEAT.payoff + 0.03, dur = 0.8, style = "splat", r = D * 3, ramp = RAMP, on = "to", offset = Vector3.new(0, 0.5, 0), z = 5, turn = 40 })
	all(Kit.ring{ n = "front ring", at = BEAT.payoff + 0.10, dur = 0.5, style = "shock", r = D * 4.3, w = D * 1.5, ramp = RAMP, on = "to", offset = Vector3.new(0, 0.8, 0), z = 5, turn = -60, fill = false })
	star("foot", "star", BEAT.payoff, "to", D * 1.9, 200, 0.2, nil, { offset = Vector3.new(0, 4, 0) })
	burst("crown", BEAT.payoff, "to", 34, { tex = "shard2x2_body", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = 0, FlipbookStartRandom = true, Orientation = P.VelocityParallel, Rotation = -90, EmissionDirection = Enum.NormalId.Top, SpreadAngle = { 70, 70 },
		Speed = { 40, 130 }, Drag = 6, Acceleration = Vector3.new(0, -40, 0), Lifetime = { 0.35, 0.9 }, ZOffset = 1, Color = { { 0, WHITE }, { 0.3, BODY }, { 1, DEEP } }, Brightness = 2.4, Size = { { 0, 0.8 }, { 0.1, 1.9, "out", 0.9 }, { 1, 0, "in" } }, Squash = { { 0, 2.4 }, { 0.5, 1.2 }, { 1, 0.4 } } }, { offset = Vector3.new(0, 1, 0) })
	burst("embers", BEAT.payoff + 0.05, "to", nil, { tex = "shard2x2_body", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = 0, FlipbookStartRandom = true, EmissionDirection = Enum.NormalId.Top, SpreadAngle = { 25, 25 }, Speed = { 14, 40 }, Lifetime = { 0.4, 0.8 }, ZOffset = 2,
		RotSpeed = { -200, 200 }, Color = { { 0, PALE }, { 1, BODY } }, Brightness = 2.4, Size = { { 0, 0.5 }, { 0.3, 0.7, "lin", 0.3 }, { 1, 0 } } }, { rate = 26, dur = 1, box = Vector3.new(14, 1, 14) })
	burst("smoke", BEAT.payoff + 0.03, "to", 16, with(OV, { tex = "smoke4x4_cel", Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, EmissionDirection = Enum.NormalId.Top, SpreadAngle = { 75, 75 }, Speed = { 14, 38 }, Drag = 4, Lifetime = { 0.8, 1.5 }, RotSpeed = { -25, 25 }, ZOffset = -2,
		Color = { { 0, "1E3E9C" }, { 0.2, "0E204A" }, { 1, "04081A" } }, Brightness = 0.9, Size = { { 0, D * 0.4 }, { 0.3, D * 0.85, "out", D * 0.3 }, { 1, D * 1.0, "lin", D * 0.3 } } }), { box = Vector3.new(24, 0.1, 24), offset = Vector3.new(0, 1.5, 0) })
	burst("last smoke", BEAT.close + 0.1, "to", 7, with(OV, { tex = "smoke4x4_cel", Shape = Enum.ParticleEmitterShape.Disc, EmissionDirection = Enum.NormalId.Top, SpreadAngle = { 30, 30 }, Speed = { 5, 12 }, Drag = 2, Lifetime = { 0.8, 1.2 }, ZOffset = 1,
		Color = { { 0, "0E204A" }, { 1, "04081A" } }, Brightness = 0.9, Size = { { 0, D * 0.3 }, { 0.4, D * 0.6, "out", D * 0.2 }, { 1, D * 0.7 } } }), { box = Vector3.new(14, 0.1, 14), offset = Vector3.new(0, 1.5, 0) })
	return { name = "Skyfall", tex = tex, layers = L, beat = BEAT, D = D }
end
