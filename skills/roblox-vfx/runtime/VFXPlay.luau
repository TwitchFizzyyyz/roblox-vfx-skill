--!nonstrict
-- VFXPlay: gets an effect from "the server says it hit" to "everyone sees it", without the server ever making a particle.
--   server   VFXPlay.broadcast("VoidBarrage", { from = attackerPart, to = targetPart, chars = { attacker, target }, owner = player })
--   client   VFXPlay.listen({ VoidBarrage = def, Skyfall = def2 })         once, in a LocalScript
--   client   VFXPlay.predict("VoidBarrage", { from = , to = , chars = })   the attacker's own screen, at the button press; the server then skips that player
-- The server owns damage and timing. The client owns pictures. Nothing a client sends here is trusted for damage.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Kit = require(script.Parent:WaitForChild("VFXKit"))

local Play = { MaxDistance = 260, MaxAtOnce = 10, ReducedFlashes = false }
local REMOTE = "VFXPlayRemote"

local function remote()
	if RunService:IsServer() then
		local r = script:FindFirstChild(REMOTE)
		if not r then r = Instance.new("RemoteEvent"); r.Name = REMOTE; r.Parent = script end
		return r
	end
	return script:WaitForChild(REMOTE)
end

local function spot(a) return typeof(a) == "Instance" and (a:IsA("Attachment") and a.WorldPosition or a.Position) or a end

---------------------------------------------------------------- server
function Play.broadcast(id, data)
	assert(RunService:IsServer(), "broadcast is for the server")
	local at = spot(data.to or data.from)
	local packet = { from = data.from, to = data.to, fromPos = spot(data.from), toPos = spot(data.to), chars = data.chars, scale = data.scale, t = workspace:GetServerTimeNow() }
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if player ~= data.owner and (not root or (root.Position - at).Magnitude <= Play.MaxDistance) then remote():FireClient(player, id, packet) end
	end
end

---------------------------------------------------------------- client
local defs, live = {}, {}

local function start(id, data, late)
	local def = defs[id]; if not def then warn("VFXPlay: no effect called " .. tostring(id)); return end
	for i = #live, 1, -1 do if live[i].Done then table.remove(live, i) end end
	if #live >= Play.MaxAtOnce then table.remove(live, 1):Stop() end -- drop the oldest, never the newest
	local me, mine = Players.LocalPlayer.Character, false
	for _, c in data.chars or {} do if c == me then mine = true end end
	local fx = Kit.play(def, { from = data.from or data.fromPos, to = data.to or data.toPos, chars = data.chars, scale = data.scale,
		screen = mine and not Play.ReducedFlashes }) -- impact frames only for the people in the fight
	if late > 0 then fx:Tick(math.min(late, 0.12)) end -- catch up a slow packet, but never skip the first hit completely
	table.insert(live, fx)
	return fx
end

function Play.listen(list)
	for id, def in list do defs[id] = def; task.spawn(Kit.preload, def) end
	remote().OnClientEvent:Connect(function(id, p) start(id, p, workspace:GetServerTimeNow() - p.t) end)
end

function Play.predict(id, data) return start(id, data, 0) end

-- the server must make the remote as soon as it loads this module, or every client waits for it until the first attack. Require VFXPlay in a server Script
if RunService:IsRunning() and RunService:IsServer() then remote() end

return Play
