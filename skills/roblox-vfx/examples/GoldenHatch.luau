--!nonstrict
-- GoldenHatch: worked example of a friendly reveal (egg hatch, prize, rare drop). It sits on cf, about 3 studs above the floor.
-- three pulses that speed up -> contract -> one empty frame -> golden burst -> confetti, rings -> slow rays behind the prize.
-- Cute rules: plump drawings (vfx_gen.py --look cute), warm brown instead of black, nothing spiky, and the middle is free again after 0.3 s so the prize can be seen
return function(Kit, tex)
	local D = 5
	local BEAT = { pulses = { 0.05, 0.42, 0.68 }, contract = 0.88, burst = 1.06, rays = 1.10 }
	local WHITE, PALE, BODY, DEEP, DARK, PINK = "FFFBEA", "FFE48A", "FFA800", "D86A00", "5A2600", "FF5FA2"
	local B, M, P = Enum.ParticleFlipbookLayout, Enum.ParticleFlipbookMode, Enum.ParticleOrientation
	local L = {}
	local function one(n, at, p, o) o = o or {}; table.insert(L, { n = n, kind = "burst", at = at, offset = o.offset, count = o.count or 1, rate = o.rate, dur = o.dur, box = o.box, p = p }) end
	-- one drawing, three cuts. "rim" is the outline with an open middle: a dark centre would turn it into a sunflower, a light one into a burst
	local function petals(n, at, life, size, rot, spin, sizes)
		for _, k in { { "rim", 1.05, 0, DARK, 0.9 }, { "body", 1, 0.2, { { 0, BODY }, { 1, DEEP } }, 1.7 }, { "heart", 1, 0.4, { { 0, "FFFFFF" }, { 0.4, WHITE }, { 1, PALE } }, 1.4 } } do
			local env = {}; for i, s in sizes do env[i] = { s[1], s[2] * size * k[2], s[3] } end
			one(n .. " " .. k[1], at, { tex = "petal_" .. k[1], Lifetime = life * (k[1] == "rim" and 1.12 or 1), Turn = { rot, spin }, ZOffset = size * 0.9 + k[3], Color = k[4], Brightness = k[5], Size = env })
		end
	end
	for i, t in BEAT.pulses do -- anticipation: each pulse is quicker, bigger and brighter
		petals("pulse " .. i, t, 0.30 - i * 0.05, D * ({ 0.36, 0.56, 0.86 })[i], i * 25, 0, { { 0, 0.6 }, { 0.3, 1, "back" }, { 1, 0.15, "in" } })
		one("pulse light " .. i, t, { tex = "glow", Lifetime = 0.28 - i * 0.05, ZOffset = 5, Color = WHITE, Brightness = 2, Size = { { 0, D * 0.2 }, { 0.3, D * 0.13 * (i + 1), "out" }, { 1, 0, "in" } } }, { count = 2 })
	end
	-- everything is pulled in, then one empty frame. The closing ring shuts on the last frame before the burst
	for _, l in Kit.ring{ n = "closing ring", at = BEAT.burst - 0.32, dur = 0.30, close = true, style = "petal", r = D * 1.5, w = D * 0.7, ramp = { WHITE, PALE, BODY, DEEP }, face = true, ink = "4A1206", z = 1 } do table.insert(L, l) end
	one("contract glow", BEAT.contract, { tex = "glow", Lifetime = 0.15, ZOffset = 1, Color = BODY, LightEmission = 0.6, Brightness = 1.4, Size = { { 0, D * 1.1 }, { 0.5, D * 0.8 }, { 1, 0, "in" } }, Transparency = 0.25 })
	one("contract bits", BEAT.contract - 0.12, { tex = "streak", Orientation = P.VelocityParallel, Rotation = -90, Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Speed = 15, Lifetime = 0.24, Color = PALE, Brightness = 2, ZOffset = 2, Size = { { 0, 0.3 }, { 0.5, 0.9 }, { 1, 0.1 } } }, { count = 14, box = Vector3.one * 8 })

	-- a second copy half a petal further round, pink and longer-lived, breaks the flower into a firework
	one("under rim", BEAT.burst, { tex = "petal_rim", Lifetime = 0.46, Turn = { 34, -30 }, ZOffset = D * 1.2, Color = DARK, Brightness = 0.9, Size = { { 0, D * 1.6 }, { 0.3, D * 1.95, "out" }, { 1, D * 0.2, "in" } } })
	one("under", BEAT.burst, { tex = "petal_body", Lifetime = 0.42, Turn = { 34, -30 }, ZOffset = D * 1.2 + 0.2, Color = { { 0, "FFD0E4" }, { 0.2, PINK }, { 1, "C22A70" } }, Brightness = 1.5, Size = { { 0, D * 1.54 }, { 0.3, D * 1.87, "out" }, { 1, D * 0.15, "in" } } })
	one("light", BEAT.burst, { tex = "glow", Lifetime = 0.32, ZOffset = D * 1.7 + 1, Color = "FFFFFF", Brightness = 2, Size = { { 0, D * 1.15 }, { 0.3, D * 0.95 }, { 1, 0, "in" } } }, { count = 2 })
	petals("burst", BEAT.burst, 0.34, D * 1.7, 12, 20, { { 0, 1 }, { 0.12, 1.06 }, { 0.45, 0.92 }, { 1, 0.05, "in" } })
	one("halo", BEAT.burst, { tex = "glow", Lifetime = 0.5, ZOffset = -2, Color = { { 0, PALE }, { 1, BODY } }, LightEmission = 0.5, Brightness = 1.2, Size = { { 0, D * 2.4 }, { 1, D * 3 } }, Transparency = { { 0, 0.35 }, { 1, 1 } } })
	for i, k in { { 0.04, 2.0, 0.55, { WHITE, PALE, BODY, DEEP }, 50 }, { 0.13, 2.7, 0.6, { "FFF0F7", "FFD0E4", PINK, "C22A70" }, -40 } } do -- scalloped, gold then pink, turning against each other
		for _, l in Kit.ring{ n = "ring " .. i, at = BEAT.burst + k[1], dur = k[3], style = "petal", r = D * k[2], w = D * 1.2, ramp = k[4], face = true, ink = "4A1206", z = 1 - i, turn = k[5], fill = i == 1 } do table.insert(L, l) end
	end
	-- confetti goes UP in a cone, hangs, then falls: gravity and drag make it feel like paper
	for i, k in { { BODY, 14 }, { PINK, 8 }, { "FFFFFF", 8 } } do
		one("confetti " .. i, BEAT.burst + 0.02 * i, { tex = "bits2x2_out", FlipbookLayout = B.Grid2x2, FlipbookMode = M.Loop, FlipbookFramerate = 0, FlipbookStartRandom = true, EmissionDirection = Enum.NormalId.Top, SpreadAngle = { 62, 62 },
			Speed = { 26, 58 }, Drag = 3.2, Acceleration = Vector3.new(0, -26, 0), Lifetime = { 0.8, 1.5 }, RotSpeed = { -260, 260 }, ZOffset = 3, Color = k[1], Brightness = 1.5, Size = { { 0, 0.3 }, { 0.12, 0.95, "out", 0.3 }, { 0.75, 0.85, "lin", 0.25 }, { 1, 0, "in" } } }, { count = k[2] })
	end
	-- the stage for the prize: two sunbursts turning against each other far behind it, fading together. No glow ball in the middle: white over a bright sky goes grey, and the prize stands there anyway
	for i, k in { { 2.15, 1.9, 16, DEEP, 0.45 }, { 1.75, 2.2, -22, BODY, 0.2 } } do
		one("rays " .. i, BEAT.rays, { tex = "rays", Lifetime = k[2], Turn = { i * 17, k[3] }, ZOffset = -6 + i * 0.3, Color = { { 0, PALE }, { 0.2, k[4] }, { 1, k[4] } }, Brightness = 1.7, Size = { { 0, D * 0.5 }, { 0.14, D * k[1] * 1.08, "back" }, { 0.8, D * k[1] }, { 1, D * k[1] * 0.8, "in" } }, Transparency = { { 0, k[5] }, { 0.7, k[5] + 0.1 }, { 1, 1 } } })
	end
	one("twinkles", BEAT.rays + 0.25, { tex = "flare", Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Lifetime = { 0.25, 0.4 }, Rotation = 0, ZOffset = 4, LightEmission = 1, Color = WHITE, Brightness = 2, Size = { { 0, 0 }, { 0.4, 1.3, "out", 0.5 }, { 1, 0, "in" } } }, { rate = 9, dur = 1.5, count = 0, box = Vector3.one * 7 })
	return { name = "GoldenHatch", tex = tex, layers = L, beat = BEAT, D = D }
end
