--!nonstrict
-- VFXEyes: freezes an effect at exact moments so scripts/vfx_eyes.py can photograph them.
-- Runs in Studio EDIT mode in a blank, unpublished place. It never runs in a game.
--   Eyes.shoot(Kit, def, { times = {0, .05, .1}, from =, to =, cf =, cam = {pos, look, fov}, stage = "day"|"dark"|"mid" })
--     markers = "spheres" shows two thin balls instead of the grey bodies; dummies = false shows neither
--   Eyes.stack(Kit, def, { t =, order = {names} })   layer breakdown: each layer alone, then building up
--   Eyes.film(Kit, def, { film = 0.25, ... })   slow playback for "vfx_eyes.py film", to judge the motion (endless effects: len = seconds, then the shutdown)
--   Eyes.panels(Kit, def, o)   one photo per layer, that layer alone, at its best moment (layer.peek or 35% of its life)
-- A strip of coloured cells at the top left tells Python which photo is on screen; the label at the bottom names it.

local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Eyes = {}

local STAGE = {
	day = { ClockTime = 14, Brightness = 2, Ambient = Color3.fromRGB(70, 70, 70), OutdoorAmbient = Color3.fromRGB(128, 128, 128), ExposureCompensation = 0 },
	mid = { ClockTime = 17.8, Brightness = 1.2, Ambient = Color3.fromRGB(60, 60, 75), OutdoorAmbient = Color3.fromRGB(80, 80, 100), ExposureCompensation = 0 },
	dark = { ClockTime = 0, Brightness = 0.4, Ambient = Color3.fromRGB(22, 22, 30), OutdoorAmbient = Color3.fromRGB(26, 26, 36), ExposureCompensation = 0 },
}

local function gui()
	local core = game:GetService("CoreGui")
	local old = core:FindFirstChild("VFXEyesGui"); if old then old:Destroy() end
	local g = Instance.new("ScreenGui"); g.Name = "VFXEyesGui"; g.IgnoreGuiInset = true; g.DisplayOrder = 1e6; g.Parent = core
	local function cell(x, color, right)
		local f = Instance.new("Frame"); f.BorderSizePixel = 0; f.Size = UDim2.fromOffset(24, 24); f.BackgroundColor3 = color
		f.AnchorPoint = right and Vector2.new(1, 1) or Vector2.zero
		f.Position = right and UDim2.fromScale(1, 1) or UDim2.fromOffset(x * 24, 0); f.Parent = g
		return f
	end
	cell(0, Color3.new(1, 0, 1)); cell(9, Color3.new(0, 1, 1)); cell(0, Color3.new(0, 1, 1), true)
	local bits = {}
	for i = 1, 8 do bits[i] = cell(i, Color3.new()) end
	local t = Instance.new("TextLabel"); t.BorderSizePixel = 0; t.BackgroundColor3 = Color3.new(); t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.GothamBold; t.TextSize = 40; t.TextXAlignment = Enum.TextXAlignment.Left; t.AnchorPoint = Vector2.new(0, 1)
	t.Position = UDim2.new(0, 0, 1, 0); t.Size = UDim2.new(1, -24, 0, 56); t.Text = ""; t.Parent = g
	return g, function(index, text)
		for i = 1, 8 do bits[i].BackgroundColor3 = bit32.extract(index, i - 1) == 1 and Color3.new(1, 1, 1) or Color3.new() end
		if text then t.Text = "  " .. text end
	end
end

local function dummies(o)
	local m = Instance.new("Model"); m.Name = "VFXEyesStage"; m.Parent = workspace
	local list = {}
	if o.dummies == false then return m, list end
	for name, pos in { attacker = o.from, receiver = o.to } do
		local who = Instance.new("Model"); who.Name = name; who.Parent = m
		if o.markers == "spheres" then -- two thin balls: clean view of the effect. Check once with bodies too, they hide and fade particles
			local s = Instance.new("Part"); s.Shape = Enum.PartType.Ball; s.Anchored = true; s.CanCollide = false; s.CastShadow = false; s.Material = Enum.Material.ForceField
			s.Color = Color3.fromRGB(120, 120, 130); s.Transparency = 0.4; s.Size = Vector3.one * 4; s.Position = pos; s.Parent = who
			continue
		end
		local function part(size, off, color)
			local p = Instance.new("Part"); p.Anchored = true; p.CanCollide = false; p.Size = size; p.CFrame = CFrame.new(pos + off); p.Color = color
			p.TopSurface = Enum.SurfaceType.Smooth; p.Material = Enum.Material.SmoothPlastic; p.Parent = who
		end
		local c = Color3.fromRGB(163, 162, 165)
		part(Vector3.new(2, 2, 1), Vector3.zero, c); part(Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 1.6, 0), c)
		part(Vector3.new(1, 2, 1), Vector3.new(-1.5, 0, 0), c); part(Vector3.new(1, 2, 1), Vector3.new(1.5, 0, 0), c)
		part(Vector3.new(0.95, 2, 1), Vector3.new(-0.5, -2, 0), c); part(Vector3.new(0.95, 2, 1), Vector3.new(0.5, -2, 0), c)
		table.insert(list, who)
	end
	return m, list
end

-- marks: list of { t = seconds, label = string, solo = layer name? }, sorted by time inside each solo group
local function run(Kit, def, o, groups)
	assert(game.PlaceId == 0 or o.force, "VFXEyes only runs in a blank unpublished place")
	local cam = workspace.CurrentCamera
	local keep = { cf = cam.CFrame, fov = cam.FieldOfView, light = {} }
	for k, v in STAGE[o.stage or "mid"] do keep.light[k] = Lighting[k]; Lighting[k] = v end
	local pos, look = o.cam and o.cam[1] or Vector3.new(0, 7, 26), o.cam and o.cam[2] or Vector3.new(0, 5.5, 0)
	cam.CFrame = CFrame.lookAt(pos, look); cam.FieldOfView = o.cam and o.cam[3] or 60; cam.Focus = CFrame.new(look)
	local hidden = {} -- other plugins may draw over the viewport
	for _, x in game:GetService("CoreGui"):GetChildren() do if x:IsA("ScreenGui") and x.Enabled then pcall(function() x.Enabled = false; table.insert(hidden, x) end) end end
	local g, mark = gui()
	o.from = o.from or Vector3.new(-11, 5, 0); o.to = o.to or Vector3.new(9, 5, 0)
	local stage, chars = dummies(o)
	Kit.preload(def)
	local index, hold, log = 0, o.hold or 0.28, {}
	local ok, err = pcall(function()
		-- unseen warm-up: textures drawn for the first time appear late, which would spoil the first photos
		mark(0, "warming up")
		local warm = Kit.play(def, { cf = o.cf, from = o.from, to = o.to, chars = chars, scale = o.scale, manual = true, preview = true, screen = false })
		while not warm.Done do if warm.dur == math.huge and warm.t > 1.5 then warm:Finish() end; warm:Tick(math.max(RunService.RenderStepped:Wait(), 1 / 60) * 2.5) end
		if o.film then -- play it once in slow motion while vfx_eyes.py film records
			mark(2, ""); task.wait(0.35)
			local fx = Kit.play(def, { cf = o.cf, from = o.from, to = o.to, chars = chars, scale = o.scale, manual = true, preview = true, speed = o.film })
			while not fx.Done do if fx.dur == math.huge and fx.t > (o.len or 3) then fx:Finish() end; fx:Tick(RunService.RenderStepped:Wait()) end
			mark(255); task.wait(0.6); return
		end
		index = 1; mark(1, "empty stage"); task.wait(hold); mark(0); task.wait(0.05) -- photo 1 is always the empty scene: the base for measuring
		for _, group in groups do
			local fx = Kit.play(def, { cf = o.cf, from = o.from, to = o.to, chars = chars, scale = o.scale, manual = true, preview = true, solo = group.solo, hide = group.hide })
			for _, shot in group.shots do
				-- run fast through the gaps, then slowly up to the moment, so a 0.03 s flash is hit exactly
				while not fx.Done and fx.t < shot.t do
					local left = shot.t - fx.t
					fx:SetSpeed(left > 0.12 and 1 or 0.2)
					fx:Tick(math.min(RunService.RenderStepped:Wait(), left / fx.speed + 1e-4))
				end
				if fx.Done then break end
				fx:SetSpeed(0); fx:Tick(0)
				RunService.RenderStepped:Wait(); RunService.RenderStepped:Wait()
				index += 1; mark(index, shot.label); table.insert(log, shot.label)
				task.wait(hold)
				mark(0)
			end
			if not fx.Done then fx:Stop() end
		end
		mark(255, "done"); task.wait(0.6)
	end)
	g:Destroy(); stage:Destroy()
	for _, x in hidden do pcall(function() x.Enabled = true end) end
	for k, v in keep.light do Lighting[k] = v end
	cam.CFrame = keep.cf; cam.FieldOfView = keep.fov
	if not ok then error(err) end
	return table.concat(log, " | ")
end

function Eyes.shoot(Kit, def, o)
	local shots = {}
	for _, t in o.times do table.insert(shots, { t = t, label = string.format("%.3f s", t) .. (o.solo and "  " .. o.solo or "") }) end
	return run(Kit, def, o, { { solo = o.solo, shots = shots } })
end

-- film = 0.25 plays at quarter speed; the recorder speeds it back up, so the video is smooth and in real time
function Eyes.film(Kit, def, o) o.film = o.film or 0.25; return run(Kit, def, o, {}) end

function Eyes.panels(Kit, def, o)
	local groups = {}
	for _, layer in def.layers do
		if layer.kind ~= "call" and layer.kind ~= "iframe" and not (o.only and not o.only[layer.n]) then
			local life = layer.dur or 0
			if layer.p and layer.p.Lifetime then
				local l = layer.p.Lifetime; life += typeof(l) == "NumberRange" and l.Max or type(l) == "table" and (l[2] or l[1]) or l
			end
			local shots = {}
			for _, u in layer.peek or { 0.35 } do
				table.insert(shots, { t = (layer.at or 0) + math.max(0.02, life * u), label = string.format("%s  %.2f s", layer.n, (layer.at or 0) + life * u) })
			end
			table.insert(groups, { solo = layer.n, shots = shots })
		end
	end
	return run(Kit, def, o, groups)
end

-- The layer breakdown: every named layer group alone at one frozen moment, then the same groups stacked up one by one.
--   Eyes.stack(Kit, def, { t = 2.31, order = { "payoff halo", "payoff back", ... }, cam = ... })   names are matched by their start
--   python vfx_eyes.py sheet DIR --cols <number of groups>   -> top row alone, bottom row building up
function Eyes.stack(Kit, def, o)
	local groups = {}
	local function has(name, k) return string.sub(name, 1, #o.order[k]) == o.order[k] end
	for pass = 1, 2 do
		for i, title in o.order do
			local hide = {}
			for _, layer in def.layers do
				local show = false
				for k = pass == 1 and i or 1, i do show = show or has(layer.n, k) end
				hide[layer.n] = not show
			end
			table.insert(groups, { hide = hide, shots = { { t = o.t, label = (pass == 1 and "" or "+ ") .. (o.titles and o.titles[i] or title) } } })
		end
	end
	return run(Kit, def, o, groups)
end

return Eyes
