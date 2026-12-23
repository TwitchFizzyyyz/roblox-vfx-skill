--!nonstrict
-- CrimsonSweep: worked example of a heavy melee slash in under a second. from = attacker, to = target.
-- glint -> smear -> full crescent -> contact star -> black CUT frame -> the crescent breaks up, a thin wound line stays, shards fly on along the swing
return function(Kit, tex)
	local D = 6
	local BEAT = { glint = 0, smear = 0.10, sweep = 0.135, contact = 0.15, frame = 0.19, after = 0.29 }
	local WHITE, PALE, BODY, DEEP = "FFECEC", "FF9A9A", "F01028", "8A0018"
	local B, M, P = Enum.ParticleFlipbookLayout, Enum.ParticleFlipbookMode, Enum.ParticleOrientation
	local L = {}
	local function one(n, at, p, o) o = o or {}; table.insert(L, { n = n, kind = "burst", at = at, on = o.on, along = o.along, offset = o.offset, count = o.count or 1, p = p }) end
	local function with(a, b) local c = table.clone(a); for k, v in b do c[k] = v end; return c end
	-- the crescent: three cuts of one drawing. "heart" is the narrow hot fill, so the red keeps most of the area. It sits at 62% of the way, so its outer edge passes through the target
	local function sweep(n, at, life, size, rot, squash, alpha)
		local lift = size * 0.9
		for _, k in { { "back", 1.04, 0, "000000", 0, 1.2 }, { "body", 1, 0.2, { { 0, BODY }, { 1, DEEP } }, 1.9, 1 }, { "heart", 1, 0.4, { { 0, "FFFFFF" }, { 0.4, WHITE }, { 1, PALE } }, 1.5, 0.85 } } do
			one(n .. " " .. k[1], at, { tex = "sweep_" .. k[1], Lifetime = life * k[6], Rotation = rot, ZOffset = lift + k[3], Color = k[4], Brightness = k[5], Size = size * k[2], Squash = squash, Transparency = alpha or 0 }, { along = 0.62 })
		end
	end
	one("glint", BEAT.glint, { tex = "flare", Lifetime = 0.09, Rotation = 30, ZOffset = 2, Color = WHITE, Brightness = 4, LightEmission = 1, Size = { { 0, D * 0.8 }, { 1, D * 0.25, "in" } } }, { on = "from", offset = Vector3.new(1.5, 2, 0) })
	sweep("smear", BEAT.smear, 0.035, D * 0.95, 55, 0.55) -- one frame of a stretched, turned drawing: the eye reads it as the swing
	sweep("sweep", BEAT.sweep, 0.06, D * 1.35, 0, 0)

	for _, k in { { "back", 1.05, 0, "000000", 0 }, { "body", 1, 0.2, BODY, 2 }, { "hot", 0.86, 0.4, WHITE, 1.6 }, { "ink", 1.2, 0.6, "000000", 0 } } do
		one("contact " .. k[1], BEAT.contact, { tex = "star_" .. k[1], Lifetime = 0.05, Rotation = 70, ZOffset = D * 1.45 + k[3], Color = k[4], Brightness = k[5], Size = D * 0.8 * k[2] }, { on = "to" })
	end

	-- the CUT frame: black world, one white stroke, then the same stroke longer and thinner. The angle matches the wound line that follows
	table.insert(L, { n = "frame", kind = "iframe", at = BEAT.frame, frames = { { mode = "black", d = 0.10 } } })
	table.insert(L, { n = "cut 1", kind = "stamp", at = BEAT.frame, dur = 0.05, on = "to", p = { tex = "slash", rot = 38, color = "FFFFFF", w = 1 }, size = { { 0, 24 }, { 1, 26 } } })
	table.insert(L, { n = "cut 2", kind = "stamp", at = BEAT.frame + 0.05, dur = 0.05, on = "to", p = { tex = "slash", rot = 38, color = "FFFFFF", w = 3 }, size = { { 0, 44 }, { 1, 48 } } })

	-- after the frame: saturated and dark first, never white straight after white
	-- the sheet's first frames are drawn small, so Size starts large and falls: on screen the crescent is a little BIGGER than before the frame, never smaller
	for _, k in { { "body", { { 0, "000000" }, { 1, "000000" } }, 0, 0, 1.05, 0.40 }, { "body", { { 0, BODY }, { 0.4, BODY }, { 1, DEEP } }, 2, 0.2, 1, 0.36 }, { "hot", { { 0, WHITE }, { 1, PALE } }, 1.4, 0.4, 1, 0.30 } } do
		one("break up " .. k[4], BEAT.after, { tex = "sweepflip_" .. k[1], FlipbookLayout = B.Grid4x4, FlipbookMode = M.OneShot, FlipbookBlendFrames = false, Lifetime = k[6], Turn = { 0, -50 }, ZOffset = D * 1.2 + k[4], Color = k[2], Brightness = k[3], Size = { { 0, D * 2.1 * k[5] }, { 0.2, D * 1.8 * k[5] }, { 0.4, D * 1.66 * k[5] }, { 1, D * 1.8 * k[5] } } }, { along = 0.62 })
	end
	for _, k in { { "dark", "000000", 0, 0, 1.5, 0.36 }, { "lit", { { 0, "FFFFFF" }, { 0.3, PALE }, { 1, BODY } }, 2.2, 0.3, 1, 0.30 } } do
		one("wound " .. k[1], BEAT.after, { tex = "slash", Lifetime = k[6], Rotation = 38, ZOffset = D * 1.6 + k[4], Color = k[2], Brightness = k[3], Size = { { 0, D * 1.25 * k[5] ^ 0.3 }, { 1, D * 1.5 } }, Transparency = { { 0, 0 }, { 0.7, 0 }, { 1, 1 } }, Squash = 0 }, { on = "to" })
	end
	local fly = { tex = "shard2x2_body", FlipbookLayout = B.Grid2x2, FlipbookMode = M.Loop, FlipbookFramerate = 0, FlipbookStartRandom = true, Orientation = P.VelocityParallel, Rotation = -90, ZOffset = 2, Squash = { { 0, 2.2 }, { 0.4, 1.2 }, { 1, 0.4 } } }
	local onward = CFrame.Angles(math.rad(12), math.rad(-90), 0) -- Front of the host now points attacker -> target, a little upwards
	one("shards", BEAT.after, with(fly, { SpreadAngle = { 32, 32 }, Speed = { 60, 170 }, Drag = 8, Lifetime = { 0.25, 0.55 }, Color = { { 0, WHITE }, { 0.25, BODY }, { 1, DEEP } }, Brightness = 2.4, Size = { { 0, 0.7 }, { 0.1, 1.7, "out", 0.8 }, { 1, 0, "in" } } }), { on = "to", offset = onward, count = 18 })
	one("dark shards", BEAT.after, with(fly, { SpreadAngle = { 45, 45 }, Speed = { 40, 120 }, Drag = 7, Lifetime = { 0.3, 0.6 }, Color = "000000", Brightness = 0, Size = { { 0, 0.6 }, { 0.1, 1.3, "out", 0.6 }, { 1, 0, "in" } } }), { on = "to", offset = onward, count = 8 })
	-- the ring stands across the cut and is thrown on along the swing, two frames after the shards. The hand leaves the same red paint behind it
	for _, l in Kit.ring{ n = "ring", at = BEAT.after + 0.035, dur = 0.4, style = "brush", r = D * 1.35, ramp = { WHITE, PALE, BODY, DEEP }, on = "to", offset = CFrame.Angles(0, math.rad(18), math.rad(-66)), z = 3, turn = 110 } do table.insert(L, l) end
	table.insert(L, { n = "hand trail", kind = "trail", at = 0, dur = 0.34, on = "from", limb = { "RightHand", "Right Arm" }, a = Vector3.new(0, 0.5, 0), b = Vector3.new(0, -1.4, 0), color = { { 0, BODY }, { 1, DEEP } }, hot = PALE, life = 0.2 })
	return { name = "CrimsonSweep", tex = tex, layers = L, beat = BEAT, D = D }
end
