-- World events: The Daily Haar news ticker, Edinburgh weather, ambient muttering,
-- and the special characters who turn up on the Mile.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local L = require(Shared.Layout)
local D = require(Shared.Dialogue)
local Remotes = require(Shared.Remotes)

local NPCService = require(script.Parent.NPCService)
local PlayerData = require(script.Parent.PlayerData)

local EventService = {}
local pick = D.Pick

---------------------------------------------------------------------------
-- Lighting / weather
---------------------------------------------------------------------------
local atmosphere: Atmosphere
local clouds: Clouds?

local BASE = { density = 0.32, haze = 1.6, brightness = 2.2, cover = 0.82, color = Color3.fromRGB(205, 196, 186) }
local WEATHER = {
	clear = BASE,
	rain = { density = 0.42, haze = 2.2, brightness = 1.5, cover = 0.96, color = Color3.fromRGB(170, 168, 168) },
	haar = { density = 0.66, haze = 3.2, brightness = 1.8, cover = 0.9, color = Color3.fromRGB(218, 214, 208) },
	sun = { density = 0.22, haze = 0.8, brightness = 3.2, cover = 0.45, color = Color3.fromRGB(220, 206, 186) },
}

function EventService.SetupLighting()
	Lighting.ClockTime = 16.3
	Lighting.GeographicLatitude = 56
	Lighting.Brightness = BASE.brightness
	Lighting.Ambient = Color3.fromRGB(92, 84, 80)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 128, 118)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.5
	Lighting.GlobalShadows = true
	for _, c in Lighting:GetChildren() do
		if c:IsA("Atmosphere") or c:IsA("ColorCorrectionEffect") or c:IsA("BloomEffect") then
			c:Destroy()
		end
	end
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = BASE.density
	atmosphere.Offset = 0.1
	atmosphere.Color = BASE.color
	atmosphere.Decay = Color3.fromRGB(132, 116, 102)
	atmosphere.Glare = 0
	atmosphere.Haze = BASE.haze
	atmosphere.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.02
	cc.Contrast = 0.06
	cc.TintColor = Color3.fromRGB(255, 246, 232)
	cc.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 20
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	pcall(function()
		local c = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
		c.Cover = BASE.cover
		c.Density = 0.7
		c.Color = Color3.fromRGB(200, 200, 206)
		c.Parent = workspace.Terrain
		clouds = c
	end)
	workspace:SetAttribute("Weather", "clear")
end

local function applyWeather(name: string)
	local w = WEATHER[name]
	local info = TweenInfo.new(6, Enum.EasingStyle.Sine)
	TweenService:Create(atmosphere, info, { Density = w.density, Haze = w.haze, Color = w.color }):Play()
	TweenService:Create(Lighting, info, { Brightness = w.brightness }):Play()
	if clouds then
		TweenService:Create(clouds, info, { Cover = w.cover }):Play()
	end
	workspace:SetAttribute("Weather", name)
	Remotes.News:FireAllClients(D.Weather[name])

	for _, npc in NPCService.All() do
		if npc.icon or npc.static then
			continue
		end
		if name == "rain" and npc.mood == "happy" and math.random() < 0.4 then
			NPCService.SetMood(npc, "meh")
		elseif name == "sun" then
			if npc.mood == "meh" and math.random() < 0.5 then
				NPCService.SetMood(npc, "happy")
			elseif npc.mood == "grumpy" and math.random() < 0.25 then
				NPCService.SetMood(npc, "meh")
			end
		end
	end
end

local function weatherLoop()
	while true do
		task.wait(math.random(140, 220))
		applyWeather(pick({ "rain", "rain", "haar", "sun" }))
		task.wait(math.random(60, 90))
		applyWeather("clear")
	end
end

---------------------------------------------------------------------------
-- News ticker
---------------------------------------------------------------------------
local function newsLoop()
	local order = {}
	for i = 1, #D.News do
		order[i] = i
	end
	local idx = #order + 1
	while true do
		if idx > #order then
			for i = #order, 2, -1 do
				local j = math.random(1, i)
				order[i], order[j] = order[j], order[i]
			end
			idx = 1
		end
		Remotes.News:FireAllClients(D.News[order[idx]])
		idx += 1
		task.wait(math.random(35, 50))
	end
end

---------------------------------------------------------------------------
-- Ambient muttering
---------------------------------------------------------------------------
local AMBIENT = {
	local_ = D.AmbientLocal,
	tourist = D.AmbientTourist,
	festival = D.AmbientTourist,
	student = D.AmbientStudent,
	batman = D.Batman.ambient,
	muscle = D.MuscleMan.ambient,
	posh = D.Posh.ambient,
	piper = D.Piper.ambient,
	statue = D.Statue.ambient,
	busker = D.Busker.ambient,
	ned = D.Ned.ambient,
}

local function nearAPlayer(pos: Vector3, range: number)
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp and (hrp.Position - pos).Magnitude < range then
			return true
		end
	end
	return false
end

local function ambientLoop()
	while true do
		task.wait(7 + math.random() * 3)
		local candidates = {}
		for _, npc in NPCService.All() do
			if AMBIENT[npc.kind] and not npc.dead and nearAPlayer(npc.root.Position, 40) then
				table.insert(candidates, npc)
			end
		end
		if #candidates > 0 then
			local npc = candidates[math.random(1, #candidates)]
			if os.clock() > npc.busyUntil and not npc.head:FindFirstChild("Bubble") then
				NPCService.AmbientBubble(npc, pick(AMBIENT[npc.kind]), 4)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Bike theft (random event and mission)
---------------------------------------------------------------------------
local theft = nil

local function buildBike(pos: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "DeliveryBike"
	local function p(size, cf, color, shape)
		local part = Instance.new("Part")
		if shape then
			part.Shape = shape
		end
		part.Size = size
		part.CFrame = CFrame.new(pos) * cf
		part.Color = color
		part.Anchored = true
		part.CanCollide = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = m
		return part
	end
	local black = Color3.fromRGB(20, 20, 20)
	p(Vector3.new(0.3, 2.4, 2.4), CFrame.new(0, 1.2, -1.7), black, Enum.PartType.Cylinder)
	p(Vector3.new(0.3, 2.4, 2.4), CFrame.new(0, 1.2, 1.7), black, Enum.PartType.Cylinder)
	p(Vector3.new(0.25, 0.25, 3.4), CFrame.new(0, 2.1, 0), Color3.fromRGB(40, 180, 170))
	p(Vector3.new(0.25, 1.4, 0.25), CFrame.new(0, 2.6, -1.5), Color3.fromRGB(40, 180, 170))
	p(Vector3.new(1.6, 0.2, 0.2), CFrame.new(0, 3.3, -1.5), black)
	p(Vector3.new(0.6, 0.25, 1), CFrame.new(0, 2.8, 0.9), black)
	local boxPart = p(Vector3.new(2, 2, 2), CFrame.new(0, 3.6, 1.8), Color3.fromRGB(40, 180, 170))
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Left
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "SCRAN"
	t.TextScaled = true
	t.Font = Enum.Font.LuckiestGuy
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = sg
	sg.Parent = boxPart
	local sg2 = sg:Clone()
	sg2.Face = Enum.NormalId.Right
	sg2.Parent = boxPart
	m.Parent = workspace
	return m
end

local function endTheft(success: boolean, player: Player?)
	local t = theft
	if not t then
		return
	end
	theft = nil
	local ned = t.ned
	if success then
		NPCService.Bubble(ned, pick(D.Ned.caught), 4)
		ned.mode = "hold"
		ned.humanoid:MoveTo(ned.root.Position)
		if t.onResult then
			t.onResult(true, player)
		elseif player then
			local xp = PlayerData.AddXP(player, 40)
			PlayerData.AddCash(player, 40)
			Remotes.Notify:FireClient(player, { kind = "banner", title = "BIKE RECOVERED!", sub = string.format("The delivery rider gives you a free (cold) burger. +£40  +%d XP", xp), color = Color3.fromRGB(80, 220, 140) })
		end
		task.delay(3, function()
			NPCService.Despawn(ned)
		end)
		task.delay(15, function()
			t.bike:Destroy()
		end)
	else
		NPCService.Bubble(ned, "Cheers for the bike, pal!", 3)
		if t.onResult then
			t.onResult(false, player)
		end
		Remotes.News:FireAllClients("CRIME: " .. D.Ned.escaped)
		task.delay(2, function()
			NPCService.Despawn(ned)
			t.bike:Destroy()
		end)
	end
end

local function confront(player: Player)
	local t = theft
	if not t or t.state ~= "waiting" then
		return
	end
	if t.owner and t.owner ~= player then
		Remotes.Notify:FireClient(player, { kind = "toast", text = "Someone else is on this one. Leave the ned to them.", color = Color3.fromRGB(255, 220, 120) })
		return
	end
	t.state = "chase"
	t.chaser = player
	local ned = t.ned
	ned.prompt.Enabled = false
	NPCService.Bubble(ned, pick(D.Ned.confront), 3)
	Remotes.Notify:FireClient(player, { kind = "toast", text = "They're legging it! CHASE THEM!", color = Color3.fromRGB(255, 120, 80) })
	ned.humanoid.WalkSpeed = 15
	ned.fleeFrom = player
	ned.mode = "flee"
	ned.busyUntil = 0
	task.spawn(function()
		local t0 = os.clock()
		while theft == t do
			task.wait(0.15)
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not hrp or not player.Parent then
				endTheft(false, nil)
				return
			end
			if (hrp.Position - ned.root.Position).Magnitude < 6 then
				endTheft(true, player)
				return
			end
			if os.clock() - t0 > 35 then
				endTheft(false, player)
				return
			end
		end
	end)
end

-- Starts a bike theft. With an owner, only they can intervene and onResult reports back.
function EventService.StartBikeTheft(owner: Player?, onResult: ((boolean, Player?) -> ())?): Vector3?
	if theft then
		if owner and not theft.owner and theft.state == "waiting" then
			theft.owner = owner
			theft.onResult = onResult
			return theft.pos
		end
		if owner then
			return nil
		end
		return theft.pos
	end
	local spot = L.BikeSpots[math.random(1, #L.BikeSpots)]
	local bike = buildBike(spot)
	local ned = NPCService.Spawn("ned", spot + Vector3.new(2.5, 0, 0), {
		zone = "cowgate", mode = "hold", mood = "grumpy", icon = "🚲", title = "Suspicious Ned",
		promptText = "Confront", noRecycle = true, facing = Vector3.new(-1, 0, 0),
	})
	if not ned then
		bike:Destroy()
		return nil
	end
	ned.onPrompt = function(player)
		confront(player)
	end
	local t = { ned = ned, bike = bike, owner = owner, onResult = onResult, pos = spot, state = "waiting" }
	theft = t
	task.spawn(function()
		local t0 = os.clock()
		while theft == t and t.state == "waiting" do
			if not ned.head:FindFirstChild("Bubble") then
				NPCService.Bubble(ned, pick({ "*rattles bike lock*", "Come oan, come oan...", "Whit's the code, eh?", "It's ma cousin's, honest." }), 3)
			end
			task.wait(9)
			if os.clock() - t0 > 180 then
				endTheft(false, nil)
				return
			end
		end
	end)
	return spot
end

function EventService.CancelTheftFor(player: Player)
	if theft and theft.owner == player then
		theft.owner = nil
		theft.onResult = nil
	end
end

---------------------------------------------------------------------------
-- Special characters
---------------------------------------------------------------------------
local active = { batman = nil, muscle = nil, posh = nil }

local function alive(npc)
	return npc ~= nil and not npc.dead
end

local Spawners = {}

function Spawners.batman()
	if alive(active.batman) then
		return false
	end
	active.batman = NPCService.Spawn("batman", L.BatmanSpot, {
		static = true, facing = Vector3.new(0, 0, 1), name = D.Batman.name, title = "Royal Mile Batman", icon = "🦇",
		lifetime = 200, mood = "happy",
	})
	return true
end

function Spawners.muscle()
	if alive(active.muscle) then
		return false
	end
	active.muscle = NPCService.Spawn("muscle", L.RandomInZone("mile") - Vector3.new(0, 3, 0), {
		zone = "mile", mode = "patrol", speed = 21, name = D.MuscleMan.name, title = "The Tank Top Titan", icon = "💪",
		lifetime = 180, mood = "happy",
	})
	return true
end

function Spawners.posh()
	if alive(active.posh) then
		return false
	end
	local pos = L.RandomInZone("mile") - Vector3.new(0, 3, 0)
	local leader = NPCService.Spawn("posh", pos, { zone = "mile", lifetime = 200, mood = "happy", speed = 8, name = pick(D.Names.posh) })
	if not leader then
		return false
	end
	active.posh = leader
	for i = 1, 2 do
		local f = NPCService.Spawn("posh", pos + Vector3.new(i * 2, 0, i), { zone = "mile", lifetime = 200, mood = "happy", speed = 9, mode = "follow", name = pick(D.Names.posh) })
		if f then
			f.follow = leader
		end
	end
	return true
end

function Spawners.gull()
	local victims = {}
	for _, npc in NPCService.All() do
		if npc.kind == "tourist" and npc.zone == "mile" and not npc.dead then
			table.insert(victims, npc)
		end
	end
	if #victims == 0 then
		return false
	end
	local npc = victims[math.random(1, #victims)]
	Remotes.Effect:FireAllClients({ type = "gull", to = npc.head })
	task.delay(0.9, function()
		if not npc.dead then
			NPCService.SetMood(npc, "grumpy")
			NPCService.Bubble(npc, pick(D.Gull), 4)
		end
	end)
	return true
end

function Spawners.ned()
	if theft then
		return false
	end
	return EventService.StartBikeTheft(nil, nil) ~= nil
end

local ANNOUNCE = { batman = "batman", muscle = "muscle", posh = "posh", gull = "gull", ned = "ned" }

local function specialsLoop()
	task.wait(20)
	local order = { "batman", "gull", "muscle", "posh", "ned", "gull" }
	local i = 1
	while true do
		local kind = order[i]
		i = i % #order + 1
		local ok, spawned = pcall(Spawners[kind])
		if ok and spawned then
			Remotes.News:FireAllClients(D.SpecialAnnounce[ANNOUNCE[kind]])
		end
		task.wait(math.random(45, 70))
	end
end

function EventService.Init()
	task.spawn(newsLoop)
	task.spawn(weatherLoop)
	task.spawn(ambientLoop)
	task.spawn(specialsLoop)
end

return EventService
