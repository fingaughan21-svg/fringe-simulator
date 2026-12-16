-- Spawns and drives every pedestrian: tourists, locals, festival-goers, students,
-- plus the specials (Royal Mile Batman, the Tank Top Titan, posh students, neds,
-- the piper, the living statue and the Wonderwall busker).

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local L = require(Shared.Layout)
local D = require(Shared.Dialogue)

local NPCService = {}
NPCService.promptHandler = nil :: ((Player, any) -> ())?

local npcs = {} -- [Model] = npc
local byPrompt = {} -- [ProximityPrompt] = npc
local npcFolder: Folder

local MOOD_EMOJI = { happy = "😄", meh = "😐", grumpy = "😠" }
local MOOD_COLOR = {
	happy = Color3.fromRGB(70, 200, 90),
	meh = Color3.fromRGB(240, 200, 50),
	grumpy = Color3.fromRGB(230, 60, 50),
}
NPCService.MOOD_EMOJI = MOOD_EMOJI

local MOOD_WEIGHTS = {
	tourist = { happy = 0.72, meh = 0.23, grumpy = 0.05 },
	festival = { happy = 0.6, meh = 0.35, grumpy = 0.05 },
	local_ = { happy = 0.05, meh = 0.25, grumpy = 0.7 },
	student = { happy = 0.3, meh = 0.5, grumpy = 0.2 },
}

local ANIMS = {
	walk = "rbxassetid://507777826",
	run = "rbxassetid://507767714",
	idle = "rbxassetid://507766666",
	wave = "rbxassetid://507770239",
	point = "rbxassetid://507770453",
	dance = "rbxassetid://507771019",
	cheer = "rbxassetid://507770677",
}

local SKIN = {
	Color3.fromRGB(255, 224, 196), Color3.fromRGB(241, 194, 160), Color3.fromRGB(224, 172, 132), Color3.fromRGB(198, 134, 94),
	Color3.fromRGB(141, 85, 54), Color3.fromRGB(95, 60, 40), Color3.fromRGB(255, 210, 200),
}
local HAIR = {
	Color3.fromRGB(40, 28, 20), Color3.fromRGB(90, 60, 30), Color3.fromRGB(200, 160, 90), Color3.fromRGB(170, 70, 30),
	Color3.fromRGB(20, 20, 20), Color3.fromRGB(180, 180, 180), Color3.fromRGB(230, 210, 150),
}
local BRIGHT = {
	Color3.fromRGB(255, 90, 160), Color3.fromRGB(60, 200, 230), Color3.fromRGB(150, 230, 60), Color3.fromRGB(255, 160, 40),
	Color3.fromRGB(255, 230, 60), Color3.fromRGB(230, 60, 60), Color3.fromRGB(120, 90, 230),
}
local DULL = {
	Color3.fromRGB(30, 34, 50), Color3.fromRGB(24, 24, 26), Color3.fromRGB(70, 70, 74), Color3.fromRGB(80, 60, 44),
	Color3.fromRGB(60, 70, 50), Color3.fromRGB(90, 30, 34),
}
local DENIM = { Color3.fromRGB(40, 50, 80), Color3.fromRGB(30, 30, 40), Color3.fromRGB(60, 74, 110) }
local KHAKI = { Color3.fromRGB(200, 180, 140), Color3.fromRGB(170, 150, 110), Color3.fromRGB(120, 110, 90) }

local function pick(list)
	return list[math.random(1, #list)]
end

local function rollMood(kind: string): string
	local w = MOOD_WEIGHTS[kind]
	if not w then
		return "happy"
	end
	local r = math.random()
	if r < w.happy then
		return "happy"
	elseif r < w.happy + w.meh then
		return "meh"
	end
	return "grumpy"
end

---------------------------------------------------------------------------
-- Rig construction
---------------------------------------------------------------------------
local function fallbackRig(colors): Model
	local m = Instance.new("Model")
	local function bp(name, size, offset, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.CFrame = CFrame.new(offset)
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	local rootPart = bp("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), Color3.new())
	rootPart.Transparency = 1
	local parts = {
		bp("UpperTorso", Vector3.new(2, 1.4, 1), Vector3.new(0, 3.5, 0), colors.torso),
		bp("LowerTorso", Vector3.new(2, 0.6, 1), Vector3.new(0, 2.5, 0), colors.torso),
		bp("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.8, 0), colors.skin),
		bp("LeftUpperArm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 3.2, 0), colors.arms),
		bp("RightUpperArm", Vector3.new(1, 2, 1), Vector3.new(1.5, 3.2, 0), colors.arms),
		bp("RightHand", Vector3.new(0.8, 0.5, 0.8), Vector3.new(1.5, 2, 0), colors.skin),
		bp("LeftUpperLeg", Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0), colors.legs),
		bp("RightUpperLeg", Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0), colors.legs),
	}
	for _, p in parts do
		local w = Instance.new("WeldConstraint")
		w.Part0 = rootPart
		w.Part1 = p
		w.Parent = p
		p.CanCollide = false
	end
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = 2
	hum.RequiresNeck = false
	hum.Parent = m
	m.PrimaryPart = rootPart
	return m
end

local function makeRig(colors, scale): Model
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = colors.skin
	desc.TorsoColor = colors.torso
	desc.LeftArmColor = colors.arms
	desc.RightArmColor = colors.arms
	desc.LeftLegColor = colors.legs
	desc.RightLegColor = colors.legs
	if scale then
		desc.WidthScale = scale.width or 1
		desc.HeightScale = scale.height or 1
		desc.DepthScale = scale.depth or 1
		desc.HeadScale = scale.head or 1
	end
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if ok and model then
		return model
	end
	return fallbackRig(colors)
end

local function attach(model: Model, partName: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?)
	local base = model:FindFirstChild(partName) :: BasePart?
	if not base then
		return nil
	end
	local p = Instance.new("Part")
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = base.CFrame * offset
	p.Name = "Costume"
	local w = Instance.new("WeldConstraint")
	w.Part0 = base
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end

local function headSize(model)
	local head = model:FindFirstChild("Head") :: BasePart?
	return if head then head.Size else Vector3.new(1.2, 1.2, 1.2)
end

local function hair(model, color, style)
	local hs = headSize(model)
	if style == "bald" then
		return
	elseif style == "long" then
		attach(model, "Head", Vector3.new(hs.X * 1.08, hs.Y * 1.0, hs.Z * 0.5), CFrame.new(0, -0.05, hs.Z * 0.3), color)
	end
	attach(model, "Head", Vector3.new(hs.X * 1.06, hs.Y * 0.32, hs.Z * 1.06), CFrame.new(0, hs.Y * 0.38, 0.02), color)
end

local function cap(model, color, brim)
	local hs = headSize(model)
	attach(model, "Head", Vector3.new(hs.X * 1.1, hs.Y * 0.35, hs.Z * 1.1), CFrame.new(0, hs.Y * 0.45, 0), color)
	if brim then
		attach(model, "Head", Vector3.new(hs.X * 0.9, 0.1, hs.Z * 0.6), CFrame.new(0, hs.Y * 0.3, -hs.Z * 0.7), color)
	end
end

-- Dress up each kind of pedestrian
local Outfits = {}

function Outfits.tourist()
	local shirt = pick(BRIGHT)
	local colors = { skin = pick(SKIN), torso = shirt, arms = shirt, legs = pick(KHAKI) }
	return colors, nil, function(m)
		hair(m, pick(HAIR), pick({ "short", "long", "bald" }))
		attach(m, "LowerTorso", Vector3.new(1.1, 0.5, 0.4), CFrame.new(0, 0, -0.6), pick(DULL)) -- bum bag
		if math.random() < 0.5 then
			cap(m, pick(BRIGHT), true)
		end
		if math.random() < 0.5 then
			attach(m, "UpperTorso", Vector3.new(0.6, 0.4, 0.3), CFrame.new(0.3, 0, -0.6), Color3.fromRGB(20, 20, 20)) -- camera
		end
		if math.random() < 0.25 then
			-- a kilt bought ten minutes ago from Tartan Tat
			attach(m, "LowerTorso", Vector3.new(2.1, 1.3, 1.3), CFrame.new(0, -0.6, 0), Color3.fromRGB(170, 30, 40), Enum.Material.Fabric)
		end
	end
end

function Outfits.festival()
	local top = pick(DULL)
	local colors = { skin = pick(SKIN), torso = top, arms = top, legs = pick(DENIM) }
	return colors, nil, function(m)
		hair(m, pick(HAIR), pick({ "short", "long" }))
		attach(m, "UpperTorso", Vector3.new(0.15, 1.2, 0.1), CFrame.new(0, 0.1, -0.55), Color3.fromRGB(230, 20, 110), Enum.Material.Neon) -- lanyard
		attach(m, "UpperTorso", Vector3.new(0.5, 0.6, 0.05), CFrame.new(0, -0.5, -0.58), Color3.new(1, 1, 1))
		attach(m, "UpperTorso", Vector3.new(0.2, 1.4, 1.2), CFrame.new(1.1, -0.8, 0), Color3.fromRGB(230, 220, 190), Enum.Material.Fabric) -- tote
	end
end

function Outfits.local_()
	local coat = pick(DULL)
	local colors = { skin = pick(SKIN), torso = coat, arms = coat, legs = pick(DENIM) }
	return colors, nil, function(m)
		local style = pick({ "short", "bald", "long" })
		hair(m, pick(HAIR), style)
		if math.random() < 0.35 then
			cap(m, Color3.fromRGB(80, 70, 60), true) -- bunnet
		end
		if math.random() < 0.5 then
			attach(m, "RightHand", Vector3.new(0.9, 1.2, 0.5), CFrame.new(0, -0.8, 0), Color3.fromRGB(240, 240, 240)) -- shopping bag
		end
	end
end

function Outfits.student()
	local hoodie = pick({ Color3.fromRGB(110, 40, 40), Color3.fromRGB(40, 60, 110), Color3.fromRGB(60, 60, 60), Color3.fromRGB(40, 90, 60) })
	local colors = { skin = pick(SKIN), torso = hoodie, arms = hoodie, legs = pick(DENIM) }
	return colors, nil, function(m)
		hair(m, pick(HAIR), pick({ "short", "long" }))
		attach(m, "UpperTorso", Vector3.new(1.4, 1.6, 0.7), CFrame.new(0, -0.1, 0.8), pick(DULL)) -- backpack
	end
end

function Outfits.posh()
	local colors = { skin = pick({ SKIN[1], SKIN[2], SKIN[7] }), torso = Color3.fromRGB(24, 32, 70), arms = Color3.fromRGB(24, 32, 70), legs = Color3.fromRGB(210, 190, 150) }
	return colors, nil, function(m)
		hair(m, Color3.fromRGB(230, 205, 140), pick({ "short", "long" }))
		attach(m, "UpperTorso", Vector3.new(2.1, 0.35, 1.2), CFrame.new(0, 0.6, 0), Color3.fromRGB(160, 30, 50), Enum.Material.Fabric) -- scarf
		attach(m, "UpperTorso", Vector3.new(0.3, 1.1, 0.1), CFrame.new(0.4, 0, -0.56), Color3.fromRGB(160, 30, 50), Enum.Material.Fabric)
	end
end

function Outfits.batman()
	local black = Color3.fromRGB(20, 20, 24)
	local colors = { skin = Color3.fromRGB(241, 194, 160), torso = black, arms = black, legs = black }
	return colors, nil, function(m)
		local hs = headSize(m)
		attach(m, "Head", Vector3.new(hs.X * 1.08, hs.Y * 0.62, hs.Z * 1.08), CFrame.new(0, hs.Y * 0.22, 0), black) -- cowl
		attach(m, "Head", Vector3.new(0.18, 0.55, 0.18), CFrame.new(-hs.X * 0.32, hs.Y * 0.75, 0), black)
		attach(m, "Head", Vector3.new(0.18, 0.55, 0.18), CFrame.new(hs.X * 0.32, hs.Y * 0.75, 0), black)
		attach(m, "UpperTorso", Vector3.new(2.6, 4.2, 0.15), CFrame.new(0, -1.3, 0.62), Color3.fromRGB(30, 30, 40), Enum.Material.Fabric) -- cape
		attach(m, "UpperTorso", Vector3.new(1, 0.5, 0.1), CFrame.new(0, 0.1, -0.55), Color3.fromRGB(250, 210, 40)) -- logo
		attach(m, "LowerTorso", Vector3.new(2.1, 0.3, 1.1), CFrame.new(0, 0.1, 0), Color3.fromRGB(250, 210, 40)) -- utility belt
	end
end

function Outfits.muscle()
	local skin = pick(SKIN)
	local colors = { skin = skin, torso = Color3.fromRGB(245, 245, 245), arms = skin, legs = Color3.fromRGB(30, 30, 30) }
	return colors, { width = 1.45, depth = 1.3, height = 1.05 }, function(m)
		hair(m, pick(HAIR), "bald")
		local bottle = attach(m, "RightHand", Vector3.new(2.4, 1.1, 1.1), CFrame.new(0, -0.6, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(120, 190, 255), Enum.Material.Glass, Enum.PartType.Cylinder)
		if bottle then
			bottle.Transparency = 0.3
		end
		attach(m, "RightHand", Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 0.7, 0), Color3.fromRGB(30, 90, 200))
	end
end

function Outfits.ned()
	local track = pick({ Color3.fromRGB(150, 150, 155), Color3.fromRGB(20, 26, 60), Color3.fromRGB(20, 20, 20) })
	local colors = { skin = pick({ SKIN[1], SKIN[2], SKIN[7] }), torso = track, arms = track, legs = track }
	return colors, { height = 0.92 }, function(m)
		cap(m, pick({ Color3.new(1, 1, 1), Color3.fromRGB(20, 20, 20) }), true)
		attach(m, "LeftUpperArm", Vector3.new(0.12, 1.2, 1.05), CFrame.new(-0.5, 0, 0), Color3.new(1, 1, 1))
		attach(m, "RightUpperArm", Vector3.new(0.12, 1.2, 1.05), CFrame.new(0.5, 0, 0), Color3.new(1, 1, 1))
	end
end

function Outfits.piper()
	local colors = { skin = pick(SKIN), torso = Color3.fromRGB(20, 50, 30), arms = Color3.fromRGB(20, 50, 30), legs = Color3.fromRGB(240, 240, 230) }
	return colors, nil, function(m)
		local hs = headSize(m)
		attach(m, "Head", Vector3.new(hs.X * 1.1, hs.Y * 0.4, hs.Z * 0.7), CFrame.new(0, hs.Y * 0.55, 0), Color3.fromRGB(20, 20, 40)) -- glengarry
		attach(m, "LowerTorso", Vector3.new(2.2, 1.6, 1.3), CFrame.new(0, -0.7, 0), Color3.fromRGB(170, 20, 30), Enum.Material.Fabric) -- kilt
		attach(m, "LowerTorso", Vector3.new(0.7, 0.8, 0.2), CFrame.new(0, -0.7, -0.75), Color3.new(1, 1, 1), Enum.Material.Fabric) -- sporran
		attach(m, "UpperTorso", Vector3.new(1.2, 1, 1), CFrame.new(-0.9, 0.2, -0.5), Color3.fromRGB(170, 20, 30), Enum.Material.Fabric) -- bag
		for i = -1, 1 do
			attach(m, "UpperTorso", Vector3.new(0.18, 2.6, 0.18), CFrame.new(-0.9 + i * 0.3, 1.6, 0.1) * CFrame.Angles(0, 0, math.rad(-15 + i * 8)), Color3.fromRGB(20, 20, 20))
		end
	end
end

function Outfits.statue()
	local silver = Color3.fromRGB(190, 195, 205)
	local colors = { skin = silver, torso = silver, arms = silver, legs = silver }
	return colors, nil, function(m)
		cap(m, silver, true)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
				d.Material = Enum.Material.Foil
			end
		end
	end
end

function Outfits.busker()
	local shirt = Color3.fromRGB(150, 40, 40)
	local colors = { skin = pick(SKIN), torso = shirt, arms = shirt, legs = pick(DENIM) }
	return colors, nil, function(m)
		hair(m, pick(HAIR), "long")
		attach(m, "UpperTorso", Vector3.new(1.4, 1.8, 0.4), CFrame.new(0.2, -0.6, -0.8) * CFrame.Angles(0, 0, math.rad(-30)), Color3.fromRGB(150, 90, 40), Enum.Material.Wood)
		attach(m, "UpperTorso", Vector3.new(0.25, 2.2, 0.2), CFrame.new(-0.9, 0.5, -0.8) * CFrame.Angles(0, 0, math.rad(-60)), Color3.fromRGB(60, 30, 10), Enum.Material.Wood)
	end
end

function Outfits.morag()
	local fleece = Color3.fromRGB(110, 30, 130)
	local colors = { skin = pick(SKIN), torso = fleece, arms = fleece, legs = Color3.fromRGB(30, 30, 40) }
	return colors, nil, function(m)
		hair(m, Color3.fromRGB(170, 70, 30), "long")
		attach(m, "UpperTorso", Vector3.new(0.15, 1.2, 0.1), CFrame.new(0, 0.1, -0.55), Color3.fromRGB(230, 20, 110), Enum.Material.Neon)
		attach(m, "UpperTorso", Vector3.new(0.5, 0.6, 0.05), CFrame.new(0, -0.5, -0.58), Color3.new(1, 1, 1))
	end
end

function Outfits.lostcomic()
	local shirt = Color3.fromRGB(200, 200, 190)
	local colors = { skin = pick(SKIN), torso = shirt, arms = shirt, legs = Color3.fromRGB(30, 30, 30) }
	return colors, nil, function(m)
		hair(m, pick(HAIR), "short")
		local pint = attach(m, "RightHand", Vector3.new(1, 0.7, 0.7), CFrame.new(0, -0.3, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(240, 180, 40), Enum.Material.Glass, Enum.PartType.Cylinder)
		if pint then
			pint.Transparency = 0.2
		end
	end
end

---------------------------------------------------------------------------
-- Gui bits
---------------------------------------------------------------------------
local function makeMoodGui(npc)
	local head = npc.head
	local bb = Instance.new("BillboardGui")
	bb.Name = "Mood"
	bb.Size = UDim2.fromOffset(38, 38)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	bb.ResetOnSpawn = false
	local bg = Instance.new("Frame")
	bg.Name = "Bg"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundTransparency = 0.1
	bg.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = bg
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Parent = bg
	local label = Instance.new("TextLabel")
	label.Name = "Emoji"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.86, 0.86)
	label.Position = UDim2.fromScale(0.07, 0.07)
	label.TextScaled = true
	label.Font = Enum.Font.SourceSansBold
	label.Parent = bg
	if npc.title then
		local tag = Instance.new("TextLabel")
		tag.Name = "Title"
		tag.BackgroundTransparency = 1
		tag.Size = UDim2.fromOffset(220, 20)
		tag.Position = UDim2.new(0.5, -110, 0, -22)
		tag.Text = npc.title
		tag.TextColor3 = Color3.fromRGB(255, 230, 120)
		tag.TextStrokeTransparency = 0.3
		tag.Font = Enum.Font.FredokaOne
		tag.TextSize = 16
		tag.Parent = bb
		bb.ClipsDescendants = false
	end
	bb.Adornee = head
	bb.Parent = head
	npc.moodGui = bb
end

local function refreshMoodGui(npc)
	if not npc.moodGui then
		return
	end
	local bg = npc.moodGui:FindFirstChild("Bg") :: Frame
	local label = bg:FindFirstChild("Emoji") :: TextLabel
	if npc.icon then
		label.Text = npc.icon
		bg.BackgroundColor3 = Color3.fromRGB(60, 30, 90)
	else
		label.Text = MOOD_EMOJI[npc.mood] or "❔"
		bg.BackgroundColor3 = MOOD_COLOR[npc.mood] or Color3.new(0.5, 0.5, 0.5)
	end
end

function NPCService.SetMood(npc, mood: string)
	npc.mood = mood
	npc.model:SetAttribute("Mood", mood)
	refreshMoodGui(npc)
end

local activeBubbles = 0
local MAX_AMBIENT_BUBBLES = 2 -- background chatter never stacks up on screen

function NPCService.ActiveBubbles(): number
	return activeBubbles
end

function NPCService.Bubble(npc, text: string, duration: number?)
	if not npc.head or not npc.head.Parent then
		return
	end
	local old = npc.head:FindFirstChild("Bubble")
	if old then
		old:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "Bubble"
	bb.Size = UDim2.fromOffset(230, 64)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0)
	bb.MaxDistance = 45
	bb.LightInfluence = 0
	local frame = Instance.new("TextLabel")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(255, 253, 245)
	frame.TextColor3 = Color3.fromRGB(25, 20, 30)
	frame.Font = Enum.Font.FredokaOne
	frame.TextWrapped = true
	frame.TextScaled = true
	frame.Text = text
	frame.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = frame
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = frame
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 18
	limit.Parent = frame
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = Color3.fromRGB(25, 20, 30)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = frame
	bb.Adornee = npc.head
	bb.Parent = npc.head
	activeBubbles += 1
	bb.Destroying:Once(function()
		activeBubbles -= 1
	end)
	Debris:AddItem(bb, duration or 4)
end

-- Ambient chatter: skipped when the street already has enough speech bubbles.
function NPCService.AmbientBubble(npc, text: string, duration: number?)
	if activeBubbles >= MAX_AMBIENT_BUBBLES then
		return
	end
	NPCService.Bubble(npc, text, duration)
end

---------------------------------------------------------------------------
-- Animation
---------------------------------------------------------------------------
local function setupAnimation(npc)
	local hum: Humanoid = npc.humanoid
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	local tracks = {}
	local function load(name)
		local a = Instance.new("Animation")
		a.AnimationId = ANIMS[name]
		local ok, track = pcall(function()
			return (animator :: Animator):LoadAnimation(a)
		end)
		if ok then
			tracks[name] = track
		end
		return if ok then track else nil
	end
	npc.tracks = tracks
	local idle = load("idle")
	local walk = load(if npc.kind == "muscle" or npc.kind == "ned" then "run" else "walk")
	if idle then
		idle.Looped = true
		idle.Priority = Enum.AnimationPriority.Idle
		idle:Play()
	end
	if walk then
		walk.Looped = true
		walk.Priority = Enum.AnimationPriority.Movement
		hum.Running:Connect(function(speed)
			if speed > 0.5 then
				if not walk.IsPlaying then
					walk:Play(0.2)
				end
				walk:AdjustSpeed(math.clamp(speed / 12, 0.6, 1.8))
			elseif walk.IsPlaying then
				walk:Stop(0.2)
			end
		end)
	end
	if npc.pose then
		local t = load(npc.pose)
		if t then
			t.Looped = true
			t.Priority = Enum.AnimationPriority.Action
			task.delay(math.random(), function()
				t:Play()
			end)
		end
	end
end

---------------------------------------------------------------------------
-- Spawning
---------------------------------------------------------------------------
local KIND_NAMES = { tourist = "tourist", festival = "festival", local_ = "local_", student = "student", posh = "posh", ned = "ned" }

type SpawnOpts = {
	zone: string?,
	static: boolean?,
	facing: Vector3?,
	mood: string?,
	name: string?,
	title: string?,
	icon: string?,
	pose: string?,
	speed: number?,
	lifetime: number?,
	mode: string?,
	promptText: string?,
	noRecycle: boolean?,
}

function NPCService.Spawn(kind: string, pos: Vector3, opts: SpawnOpts?)
	local o: SpawnOpts = opts or {}
	local outfit = Outfits[kind] or Outfits.tourist
	local colors, scale, dress = outfit()
	local model = makeRig(colors, scale)
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local rootPart = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local head = model:FindFirstChild("Head") :: BasePart
	if not hum or not rootPart or not head then
		model:Destroy()
		return nil
	end

	local facing = o.facing or Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
	if facing.Magnitude < 0.01 then
		facing = Vector3.new(0, 0, -1)
	end
	local standY = hum.HipHeight + rootPart.Size.Y / 2
	local startPos = Vector3.new(pos.X, pos.Y + standY + 0.1, pos.Z)
	model:PivotTo(CFrame.lookAt(startPos, startPos + Vector3.new(facing.X, 0, facing.Z)))

	local nameList = D.Names[KIND_NAMES[kind] or "tourist"]
	local npc = {
		model = model,
		humanoid = hum,
		root = rootPart,
		head = head,
		kind = kind,
		zone = o.zone or L.ZoneOf(pos) or "mile",
		mood = o.mood or rollMood(kind),
		name = o.name or (if nameList then pick(nameList) else kind),
		title = o.title,
		icon = o.icon,
		pose = o.pose,
		static = o.static or false,
		mode = o.mode or (if o.static then "static" else "wander"),
		leafletedBy = {},
		busyUntil = 0,
		spawnedAt = os.clock(),
		expiresAt = if o.lifetime then os.clock() + o.lifetime else nil,
		recycleAt = if o.noRecycle or o.static or o.lifetime then nil else os.clock() + math.random(150, 260),
		onPrompt = nil,
	}

	if dress then
		dress(model)
	end
	model.Name = npc.name
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.NameDisplayDistance = 0
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.WalkSpeed = o.speed or (if kind == "local_" then math.random(13, 15) elseif kind == "tourist" then math.random(7, 10) else math.random(9, 12))
	hum.BreakJointsOnDeath = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "NPC"
		end
	end
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Mood", npc.mood)
	model.Parent = npcFolder
	if npc.static then
		rootPart.Anchored = true
	else
		pcall(function()
			rootPart:SetNetworkOwner(nil)
		end)
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = o.promptText or "Leaflet"
	prompt.ObjectText = ""
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = rootPart
	npc.prompt = prompt
	byPrompt[prompt] = npc
	prompt.Triggered:Connect(function(player)
		if npc.onPrompt then
			npc.onPrompt(player, npc)
		elseif NPCService.promptHandler then
			NPCService.promptHandler(player, npc)
		end
	end)

	makeMoodGui(npc)
	refreshMoodGui(npc)
	npcs[model] = npc
	task.spawn(setupAnimation, npc)
	if not npc.static then
		task.spawn(NPCService._Run, npc)
	elseif o.lifetime then
		task.delay(o.lifetime, function()
			NPCService.Despawn(npc)
		end)
	end
	return npc
end

function NPCService.Despawn(npc)
	if not npc or npc.dead then
		return
	end
	npcs[npc.model] = nil
	if npc.prompt then
		byPrompt[npc.prompt] = nil
	end
	npc.dead = true
	npc.model:Destroy()
end

function NPCService.All()
	return npcs
end

function NPCService.FacePosition(npc, target: Vector3)
	local p = npc.root.Position
	local flat = Vector3.new(target.X, p.Y, target.Z)
	if (flat - p).Magnitude < 0.1 then
		return
	end
	if npc.static then
		npc.model:PivotTo(CFrame.lookAt(p, flat))
	else
		npc.humanoid:MoveTo(p)
		npc.root.CFrame = CFrame.lookAt(p, flat)
	end
end

function NPCService.PlayEmote(npc, name: string)
	local animator = npc.humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	local a = Instance.new("Animation")
	a.AnimationId = ANIMS[name]
	pcall(function()
		local t = animator:LoadAnimation(a)
		t.Priority = Enum.AnimationPriority.Action
		t:Play()
	end)
end

---------------------------------------------------------------------------
-- Movement brain
---------------------------------------------------------------------------
local function flatDist(a: Vector3, b: Vector3)
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local function nearestPlayerDist(pos: Vector3)
	local best = math.huge
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			best = math.min(best, (hrp.Position - pos).Magnitude)
		end
	end
	return best
end

local function walkTo(npc, target: Vector3, timeout: number)
	local t0 = os.clock()
	local lastIssue = 0
	local lastPos = npc.root.Position
	local stuckTime = 0
	while os.clock() - t0 < timeout do
		if npc.dead or not npc.model.Parent then
			return false
		end
		if os.clock() < npc.busyUntil then
			npc.humanoid:MoveTo(npc.root.Position)
			return false
		end
		if os.clock() - lastIssue > 5 then
			npc.humanoid:MoveTo(target)
			lastIssue = os.clock()
		end
		task.wait(0.3)
		local p = npc.root.Position
		if flatDist(p, target) < 3 then
			return true
		end
		if (p - lastPos).Magnitude < 0.3 then
			stuckTime += 0.3
			if stuckTime > 1.5 then
				npc.humanoid.Jump = true
			end
			if stuckTime > 3 then
				return false
			end
		else
			stuckTime = 0
		end
		lastPos = p
	end
	return false
end

local function pickWanderTarget(npc)
	local zone = L.Zones[npc.zone] or L.Zones.mile
	if npc.kind == "local_" and math.random() < 0.6 then
		-- locals march purposefully to the far end of the street
		local x = if npc.root.Position.X < (zone.x0 + zone.x1) / 2 then zone.x1 - math.random(0, 30) else zone.x0 + math.random(0, 30)
		return Vector3.new(x, zone.y + 3, zone.z0 + math.random() * (zone.z1 - zone.z0))
	end
	-- most people drift a modest distance
	local p = npc.root.Position
	local x = math.clamp(p.X + math.random(-70, 70), zone.x0, zone.x1)
	return Vector3.new(x, zone.y + 3, zone.z0 + math.random() * (zone.z1 - zone.z0))
end

function NPCService._Run(npc)
	task.wait(math.random() * 2)
	while not npc.dead and npc.model.Parent do
		if npc.expiresAt and os.clock() > npc.expiresAt then
			NPCService.Despawn(npc)
			return
		end
		if npc.recycleAt and os.clock() > npc.recycleAt and nearestPlayerDist(npc.root.Position) > 70 then
			local zone = npc.zone
			NPCService.Despawn(npc)
			NPCService.SpawnRandom(zone)
			return
		end
		if os.clock() < npc.busyUntil then
			task.wait(0.3)
			continue
		end
		local mode = npc.mode
		if mode == "static" or mode == "hold" then
			task.wait(0.5)
		elseif mode == "follow" and npc.follow then
			local leader = npc.follow
			if leader.dead then
				npc.mode = "wander"
			else
				npc.humanoid:MoveTo(leader.root.Position + leader.root.CFrame.RightVector * 3)
				task.wait(0.5)
			end
		elseif mode == "patrol" then
			local zone = L.Zones[npc.zone]
			npc.patrolDir = npc.patrolDir or 1
			local x = if npc.patrolDir > 0 then zone.x1 - 5 else zone.x0 + 5
			walkTo(npc, Vector3.new(x, zone.y + 3, math.random(-6, 6) + (zone.z0 + zone.z1) / 2), 60)
			npc.patrolDir = -npc.patrolDir
		elseif mode == "flee" and npc.fleeFrom then
			local zone = L.Zones[npc.zone]
			local char = npc.fleeFrom.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				local p = npc.root.Position
				local dir = if p.X >= hrp.Position.X then 1 else -1
				local tx = p.X + dir * 40
				if tx > zone.x1 or tx < zone.x0 then
					tx = math.clamp(tx, zone.x0, zone.x1)
				end
				npc.humanoid:MoveTo(Vector3.new(tx, zone.y + 3, zone.z0 + math.random() * (zone.z1 - zone.z0)))
			end
			task.wait(0.8)
		else
			local target = pickWanderTarget(npc)
			walkTo(npc, target, 20)
			if npc.kind == "tourist" and math.random() < 0.12 then
				-- the classic: stopping dead in the middle of the pavement
				NPCService.AmbientBubble(npc, pick(D.StopDead), 4)
				task.wait(math.random(3, 6))
			else
				task.wait(math.random() * 1.5)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Population
---------------------------------------------------------------------------
local POPULATION = {
	mile = { count = 26, mix = { tourist = 0.45, festival = 0.15, local_ = 0.3, student = 0.1 } },
	cowgate = { count = 10, mix = { local_ = 0.3, student = 0.25, festival = 0.25, tourist = 0.2 } },
	hunter = { count = 4, mix = { tourist = 0.5, local_ = 0.3, festival = 0.2 } },
}

local function rollKind(mix)
	local r = math.random()
	local acc = 0
	for kind, w in mix do
		acc += w
		if r <= acc then
			return kind
		end
	end
	return "tourist"
end

function NPCService.SpawnRandom(zone: string)
	local pop = POPULATION[zone]
	if not pop then
		return nil
	end
	return NPCService.Spawn(rollKind(pop.mix), L.RandomInZone(zone) - Vector3.new(0, 3, 0), { zone = zone })
end

function NPCService.CountKind(kind: string)
	local n = 0
	for _, npc in npcs do
		if npc.kind == kind then
			n += 1
		end
	end
	return n
end

function NPCService.Init()
	pcall(function()
		PhysicsService:RegisterCollisionGroup("NPC")
		PhysicsService:RegisterCollisionGroup("Players")
	end)
	PhysicsService:CollisionGroupSetCollidable("NPC", "NPC", false)
	PhysicsService:CollisionGroupSetCollidable("NPC", "Players", false)

	local function setCharGroup(char: Model)
		for _, d in char:GetDescendants() do
			if d:IsA("BasePart") then
				d.CollisionGroup = "Players"
			end
		end
		char.DescendantAdded:Connect(function(d)
			if d:IsA("BasePart") then
				d.CollisionGroup = "Players"
			end
		end)
	end
	local function hookPlayer(plr: Player)
		plr.CharacterAdded:Connect(setCharGroup)
		if plr.Character then
			setCharGroup(plr.Character)
		end
	end
	Players.PlayerAdded:Connect(hookPlayer)
	for _, plr in Players:GetPlayers() do
		hookPlayer(plr)
	end

	npcFolder = Instance.new("Folder")
	npcFolder.Name = "NPCs"
	npcFolder.Parent = workspace

	-- Permanent characters
	NPCService.Morag = NPCService.Spawn("morag", Vector3.new(-80, L.MILE_Y, L.MILE_N - 2.5), {
		static = true, facing = Vector3.new(0, 0, -1), name = D.Morag.name, title = "Morag · Fringe HQ", icon = "📋",
		promptText = "Talk", pose = "wave", mood = "meh",
	})
	NPCService.Spawn("piper", L.PiperSpot, {
		static = true, facing = Vector3.new(0, 0, 1), name = D.Piper.name, title = "The Piper", icon = "🎵", mood = "meh",
	})
	NPCService.Spawn("statue", L.StatueSpot, {
		static = true, facing = Vector3.new(0, 0, -1), name = D.Statue.name, title = "Living Statue", icon = "🗿", mood = "meh",
	})
	NPCService.Spawn("busker", L.BuskerSpot, {
		static = true, facing = Vector3.new(0, 0, -1), name = D.Busker.name, title = "Wonderwall Guy", icon = "🎸", pose = "dance", mood = "meh",
	})

	-- Crowds, spawned gradually so the server doesn't hitch
	task.spawn(function()
		for zone, pop in POPULATION do
			for _ = 1, pop.count do
				NPCService.SpawnRandom(zone)
				task.wait(0.05)
			end
		end
	end)
end

return NPCService
