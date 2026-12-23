--!nonstrict
-- PowerAura: worked example of an ENDLESS effect on a moving character. fx = Kit.play(def, { from = rootPart }); later fx:Finish()
-- A loop has no climax, so it lives on rhythm: a steady bed (flames, glow), a pulse from the ground ring every 0.6 s, and rare sharp accents. Nothing loops at the same length.
return function(Kit, tex)
	local D, ON = 4, math.huge
	local WHITE, PALE, BODY, DEEP, DARK = "FFF7E0", "FFD27A", "FF7A12", "C23A00", "1C0600"
	local P, B, M = Enum.ParticleOrientation, Enum.ParticleFlipbookLayout, Enum.ParticleFlipbookMode
	local L = {}
	local function loop(n, rate, box, offset, p, o) o = o or {}; table.insert(L, { n = n, kind = "burst", at = o.at or 0, on = "from", follow = true, rate = rate, dur = ON, box = box, offset = offset, p = p }) end
	local feet = CFrame.new(0, -2.6, 0)
	local flat = { Orientation = P.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Speed = 0.005, ZOffset = 1.5 }
	local function with(a, b) local c = table.clone(a); for k, v in b do c[k] = v end; return c end

	loop("bed glow", 3, nil, CFrame.new(0, -0.5, 0), { tex = "glow", Lifetime = 0.9, Color = BODY, Brightness = 1.2, LightEmission = 0.6, ZOffset = -2, Size = { { 0, D * 0.9 }, { 0.5, D * 1.1 }, { 1, D * 0.9 } }, Transparency = { { 0, 1 }, { 0.3, 0.72 }, { 0.7, 0.72 }, { 1, 1 } } })
	for _, l in Kit.ring{ n = "ground ring", at = 0, dur = 0.52, every = 0.6, style = "brush", r = D * 1.25, ramp = { WHITE, PALE, BODY, DEEP }, on = "from", follow = true, offset = feet, z = 1.5, turn = 120 } do table.insert(L, l) end
	-- hands and feet paint their own path in the aura's colours: standing still it is quiet, running it draws the run
	for _, k in { { "RightHand", "Right Arm" }, { "LeftHand", "Left Arm" }, { "RightFoot", "Right Leg" }, { "LeftFoot", "Left Leg" } } do
		table.insert(L, { n = "trail " .. k[1], kind = "trail", at = 0, dur = ON, on = "from", limb = k, a = Vector3.new(0, 0.45, 0), b = Vector3.new(0, -0.45, 0), color = { { 0, PALE }, { 0.3, BODY }, { 1, DEEP } }, hot = WHITE, life = 0.3 })
	end
	-- the primary shape: big flames BEHIND the body, small ones in front of the feet. "_out" textures carry their own black outline, so random picks stay outlined.
	-- "_grad" has the whole colour ramp painted in (vfx_tex.py grad), so one particle shows black, deep, body and hot at once. Color only cools it down at the end
	local flame = { tex = "flame2x2_out_grad", FlipbookLayout = B.Grid2x2, FlipbookMode = M.Loop, FlipbookFramerate = 0, FlipbookStartRandom = true, Orientation = P.FacingCameraWorldUp, EmissionDirection = Enum.NormalId.Top, Rotation = { -6, 6 },
		Color = { { 0, "FFFFFF" }, { 0.55, "FFFFFF" }, { 1, "C46A4A" } }, Brightness = 1.15, Squash = { { 0, -0.12 }, { 0.3, 0.1 }, { 1, 0.45 } }, Transparency = { { 0, 0 }, { 0.8, 0 }, { 1, 1 } } }
	local function grown(s) return { { 0, s * 0.72 }, { 0.25, s, "out", s * 0.12 }, { 1, s * 0.8, "in", s * 0.1 } } end
	loop("flames back", 7, Vector3.new(1.6, 0.2, 0.2), CFrame.new(0, 1.0, 0), with(flame, { Speed = { 2, 5 }, Lifetime = { 0.36, 0.52 }, ZOffset = -2.2, Size = grown(D * 1.05) }))
	loop("flames front", 8, Vector3.new(4.2, 0.2, 1), CFrame.new(0, -1.7, 0), with(flame, { Speed = { 1, 3 }, Lifetime = { 0.28, 0.42 }, ZOffset = 1.9, Size = grown(D * 0.36) }))
	loop("licks", 9, Vector3.new(5, 1, 4), CFrame.new(0, -1, 0), { tex = "shard2x2_out", FlipbookLayout = B.Grid2x2, FlipbookMode = M.Loop, FlipbookFramerate = 0, FlipbookStartRandom = true, EmissionDirection = Enum.NormalId.Top,
		Speed = { 9, 17 }, Lifetime = { 0.3, 0.55 }, Rotation = { -8, 8 }, ZOffset = 1.2, Color = { { 0, PALE }, { 0.3, BODY }, { 1, DEEP } }, Brightness = 2, Size = { { 0, 0.4 }, { 0.25, 0.85, "out", 0.35 }, { 1, 0.1, "in" } }, Squash = { { 0, 0.3 }, { 1, 1.2 } } })
	for i, k in { { 0.9, 25, 200 }, { 0.62, -30, -170 } } do -- orbiting crescents that erode from their ends
		loop("orbit " .. i, k[1], nil, CFrame.new(0, 0.4 * i, 0) * CFrame.Angles(math.rad(90 + k[2]), 0, 0), { tex = "cres" .. (i == 1 and "A" or "B") .. "flip_body", FlipbookLayout = B.Grid4x4, FlipbookMode = M.OneShot, FlipbookBlendFrames = false, Orientation = P.VelocityPerpendicular, Speed = 0.005,
			Lifetime = 0.55, RotSpeed = k[3], ZOffset = 1.4, Color = { { 0, WHITE }, { 0.35, BODY }, { 1, DEEP } }, Brightness = 2, Size = { { 0, D * 0.6 }, { 0.4, D * 0.85, "out" }, { 1, D * 0.95 } } })
	end
	loop("sparks", 7, Vector3.new(4, 4, 4), nil, { tex = "streak", Orientation = P.VelocityParallel, Rotation = -90, EmissionDirection = Enum.NormalId.Top, SpreadAngle = { 18, 18 }, Speed = { 10, 24 }, Drag = 2, Lifetime = { 0.25, 0.5 }, ZOffset = 1.5, Color = { { 0, WHITE }, { 1, BODY } }, Brightness = 3, Size = { { 0, 0.5 }, { 1, 0.1 } } })
	loop("dark motes", 5, Vector3.new(4, 2, 4), feet, { tex = "shard2x2_body", FlipbookLayout = B.Grid2x2, FlipbookMode = M.Loop, FlipbookFramerate = 0, FlipbookStartRandom = true, EmissionDirection = Enum.NormalId.Top, Speed = { 4, 9 }, Lifetime = { 0.5, 0.9 }, RotSpeed = { -160, 160 }, ZOffset = 1.6, Color = "000000", Brightness = 0, Size = { { 0, 0.3, "lin", 0.12 }, { 1, 0 } } })
	loop("arc flicker", 1.1, nil, CFrame.new(0, 0.3, 0), { tex = "web_body", Lifetime = 0.09, ZOffset = 3, Color = PALE, Brightness = 2.4, Size = D * 0.62 }, { at = 0.4 })
	return { name = "PowerAura", tex = tex, layers = L, D = D }
end
