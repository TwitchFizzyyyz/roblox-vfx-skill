--!nonstrict
-- VoidBarrage: worked example. Charge on the attacker, release, ribbons, five hits on the receiver, impact frame, payoff.
-- Every size comes from D (the hero star's half-width in studs) and every time from the BEAT table, so it can be retuned in two places.
return function(Kit, tex)
	local D = 6
	local BEAT = { charge = 0, release = 0.86, travel = 0.90, hits = 1.24, gap = 0.17, frame = 2.16, payoff = 2.27 }
	-- Brightness multiplies colour, and anything pushed past 1 drifts to white: a body colour must be MORE saturated than the violet you want to see
	local WHITE, PALE, LILAC, BODY, DEEP, DARK = "FDEEFF", "DDB4FF", "B388FF", "5B2EFF", "3A1FD0", "140C3C"
	local L = {}
	local function add(l) table.insert(L, l) end
	local function all(t) for _, l in t do add(l) end end
	local RAMP = { WHITE, PALE, BODY, DEEP }

	-- one hero star = 4 emitters cut from ONE drawing. Same rotation, same size curve, different depth and colour.
	-- lift = 0.9 x size (0.65 x the biggest layer) keeps the star solid in front of the character (Roblox fades particles near surfaces)
	local function star(name, set, at, size, rot, life, on, curve, squash)
		local lift = size * 0.9
		curve = curve or { { 0, 1 }, { 0.3, 0.94 }, { 1, 0.42, "in" } }
		local function part(role, sizeMul, z, color, bright, lifeMul)
			add({ n = name .. " " .. role, kind = "burst", at = at, on = on, count = 1, peek = { 0.15 }, p = {
				tex = set .. "_" .. role, Lifetime = life * lifeMul, Rotation = rot, ZOffset = z, Color = color, Brightness = bright, LightEmission = 0,
				Size = (function() local c = {}; for i, k in curve do c[i] = { k[1], k[2] * size * sizeMul, k[3] } end; return c end)(),
				Squash = squash or 0, Transparency = { { 0, 0 }, { 0.8, 0 }, { 1, 1 } } } })
		end
		add({ n = name .. " halo", kind = "burst", at = at, on = on, count = 1, peek = { 0.15 }, p = { tex = "glow", Lifetime = life * 1.3, ZOffset = lift - 0.3, Color = BODY, Brightness = 2.2, LightEmission = 1,
			Size = { { 0, size * 1.25 }, { 1, size * 0.7, "in" } }, Transparency = { { 0, 0.2 }, { 1, 1 } } } }) -- saturated light around the drawing, never on top of it
		part("back", 1.05, lift, "000000", 0, 1.25) -- black outlives the light: the eye keeps the shape
		part("body", 1.00, lift + 0.2, { { 0, BODY }, { 0.5, BODY }, { 1, DEEP } }, 2.3, 1)
		part("hot", 0.86, lift + 0.4, { { 0, "FFFFFF" }, { 0.35, WHITE }, { 1, PALE } }, 1.6, 0.85) -- pale fill, pure white only on the first frame
		if set ~= "splash" then part("ink", set == "star" and 1.35 or 0.95, lift + 0.6, "000000", 0, 1.1) end -- the black core: about 40% of the star
	end

	---------------------------------------------------------------- 1. charge (attacker sphere)
	add({ n = "glint", kind = "burst", at = 0, on = "from", count = 1, peek = { 0.2 }, p = { tex = "flare", Lifetime = 0.09, Rotation = 24, ZOffset = 1, Color = WHITE, Brightness = 4, LightEmission = 1,
		Size = { { 0, D * 1.5 }, { 1, D * 0.5, "in" } } } })
	add({ n = "charge glow", kind = "burst", at = 0.03, on = "from", count = 1, p = { tex = "glow", Lifetime = 0.86, ZOffset = -1.5, Color = BODY, Brightness = 1.4, LightEmission = 0.4,
		Size = { { 0, D * 1.1 }, { 0.2, D * 0.62, "out" }, { 0.85, D * 0.8, "in" }, { 1, 0.2, "in" } }, Transparency = { { 0, 0.35 }, { 0.8, 0.45 }, { 1, 1 } } } })
	for i = 0, 5 do -- redrawn every 0.14 s with a new turn and size: reads as hand-animated, not as one scaling picture
		local g = 0.36 + 0.055 * i
		star("orb " .. (i + 1), "core", 0.04 + i * 0.135, D * g, (i * 137) % 360, 0.155, "from", { { 0, 0.88 }, { 0.4, 1, "out" }, { 1, 0.93 } })
	end
	add({ n = "gather shards", kind = "burst", at = 0.10, on = "from", rate = 34, dur = 0.5, peek = { 0.55 }, p = { tex = "shard2x2_body", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop,
		FlipbookFramerate = 0, FlipbookStartRandom = true, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = -90, Speed = { 13, 19 }, Lifetime = { 0.2, 0.3 }, Color = { { 0, BODY }, { 1, PALE } }, Brightness = 2.5,
		Size = { { 0, 0.1 }, { 0.3, 0.62, "out", 0.25 }, { 1, 0.05, "in" } }, Squash = 0.9 }, box = Vector3.one * D * 1.6 })

	---------------------------------------------------------------- 2. release: full size on frame one, gone in 0.1 s
	star("release", "star", BEAT.release, D * 1.5, 200, 0.115, "from")
	-- ring 1 is a countdown: it slams shut on the exact frame of the release. ring 2 is the answer: it stands ACROSS the line of fire, like a muzzle blast
	all(Kit.ring{ n = "closing ring", at = BEAT.release - 0.24, dur = 0.24, close = true, style = "brush", r = D * 1.25, w = D * 0.55, ramp = RAMP, on = "from", face = true, follow = true, z = 2 })
	all(Kit.ring{ n = "release ring", at = BEAT.release + 0.03, dur = 0.34, style = "shock", r = D * 1.75, ramp = RAMP, on = "from", offset = CFrame.Angles(math.rad(38), 0, math.rad(48)), z = 3 })

	---------------------------------------------------------------- 3. travel: two comets the eye can follow, two thin ribbons between them, quiet screen
	-- the first comet lands on the exact frame of hit 1, the second one feeds hit 3
	all(Kit.comet{ n = "comet 1", at = BEAT.travel, dur = BEAT.hits - BEAT.travel, path = { side = 3, up = 5 }, w = 2.6, ramp = RAMP })
	all(Kit.comet{ n = "comet 2", at = BEAT.hits + BEAT.gap * 2 - 0.26, dur = 0.26, path = { side = -2.5, up = -2.2 }, w = 1.9, ramp = RAMP })
	for i, r in { { 0.09, -3, 1.5 }, { 0.52, 4, 1.7 } } do
		for _, layer in { { "dark", 1.18, -0.3, "000000", 0, 0.04 }, { "lit", 1, 0, nil, 1.9, 0 }, { "hot", 1, 0.2, PALE, 1.4, -0.03 } } do
			add({ n = "ribbon " .. i .. " " .. layer[1], kind = "ribbon", at = BEAT.travel + r[1], dur = 0.36 + layer[6], path = { side = r[2] * 0.6, up = r[2] }, peek = { 0.5 },
				head = { { 0, 0 }, { 0.62, 1, "in" }, { 1, 1 } }, tail = { { 0, 0 }, { 0.35, 0.05 }, { 1, 1, "io" } },
				p = { tex = layer[1] == "hot" and "strands_hot" or "strands", Color = layer[4] or { { 0, DEEP }, { 0.5, BODY }, { 1, LILAC } }, Brightness = layer[5], LightEmission = 0, ZOffset = layer[3], TextureSpeed = -1.5, TextureLength = 9, TextureMode = Enum.TextureMode.Wrap },
				drive = { Width0 = { { 0, 0.05 }, { 1, 0.05 } }, Width1 = { { 0, r[3] * layer[2] }, { 0.6, r[3] * layer[2] }, { 1, 0, "in" } }, Transparency = 0 } })
		end
	end

	---------------------------------------------------------------- 4. five hits: every one a new silhouette, turn, size and place
	local HITS = { { "star", 15, 1.0, 0, 0, 0.25 }, { "core", 118, 0.95, 0.9, 0.7, -0.12 }, { "star", 262, 1.12, -0.8, -0.6, -0.2 }, { "splash", -28, 1.2, 0.6, 0.4, 0 }, { "star", 140, 1.25, 0, 0.2, 0.15 } }
	for i, h in HITS do
		local at = BEAT.hits + (i - 1) * BEAT.gap
		local off = CFrame.new(h[4], h[5], 0)
		star("hit " .. i, h[1], at, D * h[3], h[2], 0.12, "to", nil, h[6])
		for _, l in L do if string.sub(l.n, 1, 5) == "hit " .. i then l.offset = off end end
		for _, layer in { { "dark", 1.07, 3, "000000", 0, 0.05 }, { "lit", 1, 3.2, nil, 1.9, 0 }, { "hot", 1, 3.4, nil, 1.3, -0.06 } } do
			add({ n = "crescent " .. i .. " " .. layer[1], kind = "burst", at = at + 0.03, on = "to", offset = off * CFrame.Angles(math.rad(20 + 47 * i), math.rad(15 + 71 * i), 0), count = 1, peek = { 0.4 }, p = {
				tex = "cres" .. ({ "A", "B", "C" })[i % 3 + 1] .. "flip_" .. (layer[1] == "hot" and "hot" or "body"), FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookBlendFrames = false,
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = 0.005, Turn = { 67 * i + (i % 2 == 0 and 57 or -57), i % 2 == 0 and -210 or 210 }, Lifetime = 0.27 + layer[6], ZOffset = layer[3],
				Color = layer[4] or layer[1] == "hot" and WHITE or { { 0, LILAC }, { 0.3, BODY }, { 1, DEEP } }, Brightness = layer[5], LightEmission = 0,
				Size = { { 0, D * h[3] * 0.55 * layer[2] }, { 0.35, D * h[3] * 0.95 * layer[2], "out" }, { 1, D * h[3] * 1.1 * layer[2] } } } })
		end
		add({ n = "shards " .. i, kind = "burst", at = at + 0.015, on = "to", offset = off, count = 7, peek = { 0.3 }, p = { tex = "shard2x2_body", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = 0, FlipbookStartRandom = true,
			Orientation = Enum.ParticleOrientation.VelocityParallel, SpreadAngle = { 180, 180 }, Rotation = -90, Speed = { D * 7, D * 15 }, Drag = 9, Lifetime = { 0.16, 0.34 }, ZOffset = 0.4,
			Color = { { 0, WHITE }, { 0.3, LILAC }, { 1, DEEP } }, Brightness = 2.6, Size = { { 0, D * 0.10 }, { 0.12, D * 0.22, "out", D * 0.09 }, { 1, 0, "in" } }, Squash = { { 0, 2 }, { 0.4, 1.2 }, { 1, 0.4 } } } })
	end

	---------------------------------------------------------------- 5. impact frame: the drawing changes twice, the black/white polarity only once
	add({ n = "frame", kind = "iframe", at = BEAT.frame, frames = { { mode = "ink", d = 0.11 } } })
	for i, k in { { "splash_back", D * 2.6, -20 }, { "star_back", D * 4.5, 25 } } do -- stamps: razor sharp in any light. The last one matches the payoff star, so the lift is seamless
		add({ n = "frame drawing " .. i, kind = "stamp", at = BEAT.frame + 0.055 * (i - 1), dur = 0.055, on = "to", p = { tex = k[1], rot = k[3], color = "000000" }, size = { { 0, k[2] * 0.95 }, { 1, k[2] } } })
	end

	---------------------------------------------------------------- 6. payoff: already full size when the frame lifts
	star("payoff", "star", BEAT.payoff, D * 2.2, 25, 0.22, "to", { { 0, 1 }, { 0.25, 0.97 }, { 1, 0.3, "in" } })
	add({ n = "payoff glow", kind = "burst", at = BEAT.payoff, on = "to", count = 1, p = { tex = "glow", Lifetime = 0.4, ZOffset = -2, Color = BODY, Brightness = 1.6, LightEmission = 0.6,
		Size = { { 0, D * 2.6 }, { 1, D * 1.2, "in" } }, Transparency = { { 0, 0.25 }, { 1, 1 } } } })
	all(Kit.ring{ n = "payoff ring", at = BEAT.payoff + 0.035, dur = 0.55, style = "shock", r = D * 2.1, ramp = RAMP, on = "to", offset = CFrame.Angles(math.rad(24), 0, math.rad(-14)), z = 2, turn = 90 })
	for i = 2, 3 do
		for _, layer in { { "dark", 1.05, 0.8, "000000", 0, 0.06 }, { "lit", 1, 1.1, nil, 1.9, 0 }, { "hot", 1, 1.4, nil, 1.3, -0.1 } } do
			add({ n = "payoff crescent " .. i .. " " .. layer[1], kind = "burst", at = BEAT.payoff + 0.035 * i, on = "to", offset = CFrame.Angles(math.rad(({ 82, 35, -40 })[i]), math.rad(({ 0, 60, 120 })[i]), 0), count = 1, peek = { 0.3 }, p = { tex = (i == 2 and "cresB" or "cresC") .. "flip_" .. (layer[1] == "hot" and "hot" or "body"),
				FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookBlendFrames = false, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = 0.005, Turn = { 90 * i + 60, -120 },
				Lifetime = 0.5 + layer[6], ZOffset = layer[3], Color = layer[4] or layer[1] == "hot" and WHITE or { { 0, LILAC }, { 0.3, BODY }, { 1, DARK } }, Brightness = layer[5],
				Size = { { 0, D * 0.6 * layer[2] }, { 0.4, D * (1.5 + 0.2 * i) * layer[2], "out" }, { 1, D * (1.75 + 0.2 * i) * layer[2] } }, Transparency = 0 } })
		end
	end
	add({ n = "payoff shards", kind = "burst", at = BEAT.payoff, on = "to", count = 26, peek = { 0.25 }, p = { tex = "shard2x2_body", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = 0, FlipbookStartRandom = true,
		Orientation = Enum.ParticleOrientation.VelocityParallel, SpreadAngle = { 180, 180 }, Rotation = -90, Speed = { D * 8, D * 26 }, Drag = 8, Lifetime = { 0.3, 0.75 }, ZOffset = 0.4,
		Color = { { 0, WHITE }, { 0.3, LILAC }, { 1, DEEP } }, Brightness = 2.6, Size = { { 0, D * 0.12 }, { 0.1, D * 0.3, "out", D * 0.16 }, { 1, 0, "in" } }, Squash = { { 0, 2.4 }, { 0.4, 1.3 }, { 1, 0.4 } } } })
	add({ n = "dark smoke", kind = "burst", at = BEAT.payoff + 0.05, on = "to", count = 11, peek = { 0.4 }, p = { tex = "smoke4x4_cel", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookBlendFrames = false,
		SpreadAngle = { 180, 180 }, Speed = { D * 2, D * 6 }, Drag = 5, Lifetime = { 0.55, 1.05 }, RotSpeed = { -30, 30 }, ZOffset = -1.2,
		Color = { { 0, "3B2DA2" }, { 0.2, "221C65" }, { 1, "0B0820" } }, Brightness = 0.8, Size = { { 0, D * 0.5 }, { 0.3, D * 0.8, "out", D * 0.3 }, { 1, D * 0.9, "lin", D * 0.3 } } } })
	return { name = "VoidBarrage", tex = tex, layers = L, beat = BEAT, D = D }
end
