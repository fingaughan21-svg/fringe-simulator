-- Client-side visuals: flying leaflets, floating reward text, seagulls, rain,
-- the mission waypoint, and the venue marquees.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local CollectionService = game:GetService("CollectionService")

local UI = require(script.Parent.UIKit)

local Effects = {}
local player = Players.LocalPlayer

local LEAFLET_COLORS = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 120, 180), Color3.fromRGB(255, 230, 90), Color3.fromRGB(120, 220, 255) }

local function localFolder()
	local f = workspace:FindFirstChild("ClientFX")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ClientFX"
		f.Parent = workspace
	end
	return f
end

local function sound(id: string, volume: number, parent: Instance?)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.Parent = parent or workspace.CurrentCamera
	s:Play()
	Debris:AddItem(s, 3)
end

function Effects.Throw(from: Model, to: BasePart)
	local hrp = from and from:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp or not to or not to.Parent then
		return
	end
	local p = Instance.new("Part")
	p.Size = Vector3.new(0.9, 0.05, 1.2)
	p.Color = LEAFLET_COLORS[math.random(1, #LEAFLET_COLORS)]
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.CFrame = hrp.CFrame * CFrame.new(0.8, 0.8, -1)
	p.Parent = localFolder()
	local start = p.Position
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local a = math.min(1, (os.clock() - t0) / 0.28)
		if not to.Parent then
			conn:Disconnect()
			p:Destroy()
			return
		end
		local target = to.Position - Vector3.new(0, 0.8, 0)
		local pos = start:Lerp(target, a) + Vector3.new(0, math.sin(a * math.pi) * 1.5, 0)
		p.CFrame = CFrame.new(pos) * CFrame.Angles(a * 8, a * 12, 0)
		if a >= 1 then
			conn:Disconnect()
			p:Destroy()
		end
	end)
	if from == player.Character then
		sound("rbxasset://sounds/swoosh.wav", 0.5)
	end
end

function Effects.Float(at: BasePart, text: string, color: Color3)
	if not at or not at.Parent then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(260, 40)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = at
	local label = UI.label({
		Size = UDim2.fromScale(1, 1),
		Text = text,
		Font = UI.TITLE,
		TextSize = 26,
		TextColor3 = color,
		Parent = bb,
	})
	UI.textStroke(label, UI.C.ink, 2.5)
	bb.Parent = localFolder()
	TweenService:Create(bb, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { StudsOffsetWorldSpace = Vector3.new(0, 7, 0) }):Play()
	task.delay(0.7, function()
		TweenService:Create(label, TweenInfo.new(0.7), { TextTransparency = 1 }):Play()
	end)
	Debris:AddItem(bb, 1.5)
	sound("rbxasset://sounds/electronicpingshort.wav", 0.25)
end

-- A local-only speech bubble (used for personal dialogue so it's not spammed to everyone)
function Effects.LocalBubble(head: BasePart, text: string)
	if not head or not head.Parent then
		return
	end
	local old = head:FindFirstChild("LocalBubble")
	if old then
		old:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "LocalBubble"
	bb.Size = UDim2.fromOffset(250, 70)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 4.8, 0)
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	bb.AlwaysOnTop = true
	bb.Adornee = head
	local label = UI.label({
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
		BackgroundColor3 = UI.C.paper,
		TextColor3 = UI.C.ink,
		Text = text,
		TextScaled = true,
		Parent = bb,
	})
	UI.corner(label, 12)
	UI.stroke(label, UI.C.ink, 2)
	UI.pad(label, 6)
	UI.new("UITextSizeConstraint", { MaxTextSize = 18, Parent = label })
	bb.Parent = head
	Debris:AddItem(bb, 4)
end

---------------------------------------------------------------------------
-- Seagulls
---------------------------------------------------------------------------
local function makeGull(): Model
	local m = Instance.new("Model")
	m.Name = "Gull"
	local function p(name, size, cf, color)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Color = color
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
		part.CFrame = cf
		part.Parent = m
		return part
	end
	local body = p("Body", Vector3.new(0.9, 0.8, 2.2), CFrame.new(), Color3.fromRGB(245, 245, 245))
	p("Head", Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 0.3, -1.2), Color3.fromRGB(250, 250, 250))
	p("Beak", Vector3.new(0.2, 0.2, 0.6), CFrame.new(0, 0.25, -1.75), Color3.fromRGB(250, 200, 40))
	p("WingL", Vector3.new(2.6, 0.12, 1), CFrame.new(-1.6, 0.2, 0), Color3.fromRGB(170, 175, 185))
	p("WingR", Vector3.new(2.6, 0.12, 1), CFrame.new(1.6, 0.2, 0), Color3.fromRGB(170, 175, 185))
	p("Tail", Vector3.new(0.7, 0.1, 0.6), CFrame.new(0, 0.1, 1.3), Color3.fromRGB(40, 40, 40))
	m.PrimaryPart = body
	return m
end

local gulls = {}

local function placeGull(g, cf: CFrame, flap: number)
	local m = g.model
	local wingL = m:FindFirstChild("WingL") :: BasePart
	local wingR = m:FindFirstChild("WingR") :: BasePart
	local a = math.sin(flap) * 0.6
	for _, part in m:GetChildren() do
		local off = g.offsets[part]
		if part == wingL then
			part.CFrame = cf * CFrame.new(-0.4, 0.2, 0) * CFrame.Angles(0, 0, a) * CFrame.new(-1.3, 0, 0)
		elseif part == wingR then
			part.CFrame = cf * CFrame.new(0.4, 0.2, 0) * CFrame.Angles(0, 0, -a) * CFrame.new(1.3, 0, 0)
		elseif off then
			part.CFrame = cf * off
		end
	end
end

local function spawnAmbientGulls()
	for i = 1, 6 do
		local model = makeGull()
		local offsets = {}
		for _, part in model:GetChildren() do
			offsets[part] = part.CFrame
		end
		model.Parent = localFolder()
		table.insert(gulls, {
			model = model,
			offsets = offsets,
			center = Vector3.new(math.random(-280, 240), math.random(78, 100), if i <= 4 then math.random(-10, 10) else -150),
			radius = math.random(25, 60),
			speed = (math.random() * 0.25 + 0.15) * (if math.random() < 0.5 then -1 else 1),
			phase = math.random() * 6,
		})
	end
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, g in gulls do
			local ang = g.phase + t * g.speed
			local pos = g.center + Vector3.new(math.cos(ang) * g.radius, math.sin(t * 0.7 + g.phase) * 3, math.sin(ang) * g.radius)
			local ahead = g.center + Vector3.new(math.cos(ang + 0.05 * math.sign(g.speed)) * g.radius, 0, math.sin(ang + 0.05 * math.sign(g.speed)) * g.radius)
			local cf = CFrame.lookAt(pos, Vector3.new(ahead.X, pos.Y, ahead.Z)) * CFrame.Angles(0, 0, -0.3 * math.sign(g.speed))
			placeGull(g, cf, t * 9 + g.phase)
		end
	end)
end

function Effects.GullSwoop(target: BasePart)
	if not target or not target.Parent then
		return
	end
	local model = makeGull()
	local offsets = {}
	for _, part in model:GetChildren() do
		offsets[part] = part.CFrame
	end
	model.Parent = localFolder()
	local g = { model = model, offsets = offsets }
	local start = target.Position + Vector3.new(50, 40, 10)
	local away = target.Position + Vector3.new(-60, 50, -20)
	local chips = Instance.new("Part")
	chips.Size = Vector3.new(0.8, 0.6, 0.5)
	chips.Color = Color3.fromRGB(220, 40, 40)
	chips.Anchored = true
	chips.CanCollide = false
	chips.Parent = model
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local pos, look
		if t < 0.9 then
			local a = t / 0.9
			pos = start:Lerp(target.Position + Vector3.new(0, 0.5, 0), a * a)
			look = target.Position
			chips.CFrame = target.CFrame * CFrame.new(0.8, -1, -0.8)
		elseif t < 2.4 then
			local a = (t - 0.9) / 1.5
			pos = (target.Position + Vector3.new(0, 0.5, 0)):Lerp(away, a)
			look = away
			chips.CFrame = CFrame.new(pos - Vector3.new(0, 0.7, 0))
		else
			conn:Disconnect()
			model:Destroy()
			return
		end
		if (look - pos).Magnitude > 0.1 then
			placeGull(g, CFrame.lookAt(pos, look), t * 14)
		end
	end)
end

---------------------------------------------------------------------------
-- Rain (it's August, after all)
---------------------------------------------------------------------------
local rainPart: Part?

local function setRain(on: boolean)
	if on and not rainPart then
		local p = Instance.new("Part")
		p.Name = "Rain"
		p.Size = Vector3.new(140, 1, 140)
		p.Transparency = 1
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Parent = localFolder()
		local e = Instance.new("ParticleEmitter")
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Rate = 700
		e.Lifetime = NumberRange.new(1, 1.4)
		e.Speed = NumberRange.new(70, 90)
		e.Size = NumberSequence.new(0.12)
		e.Squash = NumberSequence.new(3)
		e.Transparency = NumberSequence.new(0.45)
		e.Color = ColorSequence.new(Color3.fromRGB(200, 210, 225))
		e.LightInfluence = 1
		e.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
		e.Parent = p
		rainPart = p
		RunService:BindToRenderStep("FringeRain", Enum.RenderPriority.Last.Value, function()
			if rainPart then
				rainPart.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 45, 0))
			end
		end)
	elseif not on and rainPart then
		RunService:UnbindFromRenderStep("FringeRain")
		rainPart:Destroy()
		rainPart = nil
	end
end

---------------------------------------------------------------------------
-- Mission waypoint
---------------------------------------------------------------------------
local waypoint: Part?
local waypointConn: RBXScriptConnection?

function Effects.SetWaypoint(pos: Vector3?, label: string?)
	if waypointConn then
		waypointConn:Disconnect()
		waypointConn = nil
	end
	if waypoint then
		waypoint:Destroy()
		waypoint = nil
	end
	if not pos then
		return
	end
	local p = Instance.new("Part")
	p.Name = "Waypoint"
	p.Size = Vector3.new(1, 1, 1)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Position = pos + Vector3.new(0, 4, 0)
	p.Parent = localFolder()
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(240, 70)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = p
	bb.Parent = p
	local arrow = UI.label({ Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 40), Text = "▼", Font = UI.TITLE, TextSize = 30, TextColor3 = UI.C.yellow, Parent = bb })
	UI.textStroke(arrow, UI.C.ink, 2)
	local text = UI.label({ Size = UDim2.new(1, 0, 0, 40), Text = label or "", Font = UI.TITLE, TextSize = 18, TextColor3 = UI.C.white, Parent = bb })
	UI.textStroke(text, UI.C.ink, 2)
	waypoint = p
	waypointConn = RunService.RenderStepped:Connect(function()
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			local d = (hrp.Position - p.Position).Magnitude
			text.Text = string.format("%s\n%dm", label or "", math.floor(d / 3.57))
			arrow.Position = UDim2.fromOffset(0, 40 + math.sin(os.clock() * 5) * 4)
		end
	end)
end

---------------------------------------------------------------------------
-- Venue marquees (each player sees their own shows on the signs)
---------------------------------------------------------------------------
function Effects.UpdateMarquees(data)
	for _, marquee in CollectionService:GetTagged("Marquee") do
		local id = marquee:GetAttribute("VenueId")
		local sg = marquee:FindFirstChild("Marquee")
		local label = sg and sg:FindFirstChild("Text") :: TextLabel?
		if label then
			local info = data[id]
			if info and info.act then
				label.Text = "NOW SHOWING: " .. string.upper(info.act)
				label.TextColor3 = Color3.fromRGB(120, 255, 160)
			elseif info then
				label.Text = "YOUR VENUE · BOOK AN ACT!"
				label.TextColor3 = Color3.fromRGB(255, 140, 200)
			else
				label.Text = "BOX OFFICE OPEN"
				label.TextColor3 = Color3.fromRGB(255, 220, 90)
			end
		end
	end
end

function Effects.Init()
	spawnAmbientGulls()
	setRain(workspace:GetAttribute("Weather") == "rain")
	workspace:GetAttributeChangedSignal("Weather"):Connect(function()
		setRain(workspace:GetAttribute("Weather") == "rain")
	end)
end

return Effects
