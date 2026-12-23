--!nonstrict
-- FrameStyles: eight impact frames on one hit, 0.5 s apart, so they can be photographed and compared. Pick ONE per attack.
-- The world mode is only half of an impact frame. The other half is the DRAWING, and it must change during the hold.
return function(Kit, tex)
	local L, D = {}, 7
	local function add(l) table.insert(L, l) end
	-- one flat drawing, held like a frame of animation. Stamps, not particles: see "stamp" in VFXKit
	local function draw(n, at, d, tx, size, rot, color, grow, w, z)
		add({ n = n, kind = "stamp", at = at, dur = d, on = "to", z = z or 0, p = { tex = tx, rot = rot, color = color or "000000", w = w }, size = { { 0, size }, { 1, size * (grow or 1.04) } } })
	end
	local function world(n, at, ...) add({ n = n, kind = "iframe", at = at, frames = { ... } }) end

	-- 1 INK MORPH: white readable world, black drawing goes splat -> burst -> bigger burst. The default for a heavy hit
	world("1 world", 0.0, { mode = "ink", d = 0.12 })
	draw("1a", 0.00, 0.04, "splash_back", D * 1.7, -20); draw("1b", 0.04, 0.04, "core_back", D * 2.2, 60); draw("1c", 0.08, 0.04, "star_back", D * 3.4, 25)
	-- 2 SPEED LINES: ink world plus manga lines that jump to a new turn on every drawing
	world("2 world", 0.5, { mode = "ink", d = 0.12 })
	draw("2a", 0.50, 0.06, "star_back", D * 2.0, 200); draw("2b", 0.56, 0.06, "star_back", D * 2.5, 215)
	draw("2 lines a", 0.50, 0.06, "lines", 52, 0); draw("2 lines b", 0.56, 0.06, "lines", 52, 23)
	-- 3 CUT: black world, one white stroke, then the same stroke gone long and thin. For blades and dashes
	world("3 world", 1.0, { mode = "black", d = 0.10 })
	draw("3a", 1.00, 0.05, "slash", 26, -32, "FFFFFF", 1, 1); draw("3b", 1.05, 0.05, "slash", 46, -32, "FFFFFF", 1, 3)
	-- 4 SPOT COLOUR: grey world, black drawing, one accent colour survives
	world("4 world", 1.5, { mode = "ink", d = 0.12 })
	draw("4a", 1.50, 0.12, "star_back", D * 3.0, 25); draw("4b", 1.50, 0.12, "star_hot", D * 2.86, 25, "7A2BFF", 1.04, nil, 0.1)
	-- 5 NEGATIVE: the real picture inverted, so real particles are used and nothing is redrawn. Best on dark maps with a bright effect
	for _, r in { { "body", "FFFFFF", 2, 0 }, { "ink", "000000", 0, 0.4 } } do
		add({ n = "5 " .. r[1], kind = "burst", at = 1.998, on = "to", count = 1, p = { tex = "star_" .. r[1], Lifetime = 0.125, Rotation = 110, ZOffset = D * 1.3 + r[4], Color = r[2], Brightness = r[3], Size = D * 1.4 } })
	end
	world("5 world", 2.0, { mode = "negative", d = 0.12 })
	-- 6 TWO INKS: black and one colour, no white at all. For fire, blood, curse
	world("6 world", 2.5, { mode = "duo", tint = Color3.fromRGB(255, 52, 40), d = 0.10 })
	draw("6a", 2.50, 0.05, "core_back", D * 2.2, 10); draw("6b", 2.55, 0.05, "star_back", D * 3.2, 300)
	-- 7 DARK ROOM: black world, white-hot drawing. Follow it with a DARK payoff, or the eye gets two whites in a row
	world("7 world", 3.0, { mode = "black", d = 0.10 })
	draw("7a", 3.00, 0.05, "splash_body", D * 2.3, 150, "FFFFFF"); draw("7b", 3.05, 0.05, "star_body", D * 3.2, 160, "FFFFFF")
	-- 8 CRACKED WORLD: ink world split by a lightning web that runs past the screen edge. For the last hit of an ultimate
	world("8 world", 3.5, { mode = "ink", d = 0.13 })
	draw("8a", 3.50, 0.065, "web_body", D * 3.4, 0); draw("8b", 3.565, 0.065, "web_body", D * 7, 40); draw("8c", 3.50, 0.13, "core_back", D * 1.6, 0)
	return { name = "FrameStyles", tex = tex, layers = L, D = D }
end
