-- Title screen: slow camera drift over the Old Town while you pick an option.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local L = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Layout"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local C = UI.C

local HomeScreen = {}

local TAGLINES = {
	"From leafleter to venue manager. Mind the locals.",
	"It's August. It's raining. It's showtime.",
	"Now with 400% more Scotland the Brave.",
	"Hand out leaflets. Avoid eye contact with anyone carrying a meal deal.",
	"The only game where the bins are fuller than the venues.",
}

local HOW_TO = {
	"🚶  Walk up to punters on the Royal Mile and press  E  to hand them a leaflet.",
	"😄  HAPPY = tourists & festival-goers. Leaflet them!",
	"😐  MEH = a coin toss. Could go either way.",
	"😠  GRUMPY = locals. They LIVE here. They're trying to get to Tesco. Leave them be.",
	"👀  On a leafleting shift, don't let a happy punter walk past you. That's a MISS.",
	"🔥  Chain good leaflets for a combo multiplier on cash and XP.",
	"📋  Get missions and promotions from Morag at the board outside FRINGE HQ.",
	"🎭  Climb from Leafleter to Venue Manager. Lease venues, book acts, rake in the box office.",
	"🦇  Keep an eye out for Royal Mile Batman, the Tank Top Titan, posh students, neds and the gulls.",
}

local GRIEVANCES = {
	"Dear Sir, I have lived on the High Street for 42 years and it now takes me 50 minutes to buy milk. – Name and address supplied",
	"Sir, a man dressed as a banana handed me a leaflet at 8:15am. On a Tuesday. – Morningside",
	"Sir, the bins on my street have not been emptied since the Tattoo started. A gull has moved into one. It pays no council tax. – Leith",
	"Sir, my flat is now an Airbnb for £4,000 a week. I am the tenant. I was not consulted. – Marchmont",
	"Sir, if I hear Scotland the Brave once more from Hunter Square I will take up the bagpipes myself, out of spite. – Old Town",
	"Sir, a tourist asked me where Harry Potter was written. I said 'all of them, every cafe' and they thanked me. – Bruntsfield",
	"Sir, the 35 bus was diverted so many times last August it ended up in Fife. – Fife (now)",
	"Sir, I was charged £8.40 for a pint served in a plastic cup by a student from Surrey. – Gorgie",
	"Sir, why do they always stop dead at the top of Niddry Street? WHY? – Cowgate",
}

local playerGui: PlayerGui
local gui: ScreenGui
local camConn: RBXScriptConnection?
local onPlay: (() -> ())?

local function setControls(enabled: boolean)
	pcall(function()
		local pm = require((Players.LocalPlayer :: any).PlayerScripts:WaitForChild("PlayerModule") :: ModuleScript)
		local controls = pm:GetControls()
		if enabled then
			controls:Enable()
		else
			controls:Disable()
		end
	end)
end

local function startCamera()
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local path = L.CameraPath
	local seg = 14
	local t0 = os.clock()
	camConn = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - t0) / seg
		local i = math.floor(t) % #path + 1
		local j = i % #path + 1
		local a = t - math.floor(t)
		local s = a * a * (3 - 2 * a)
		cam.CFrame = path[i]:Lerp(path[j], s)
	end)
end

local function stopCamera()
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	local char = Players.LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	end
end

local function infoPanel(title: string, lines: { string }, paperStyle: boolean)
	local overlay = UI.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		ZIndex = 20,
		Parent = gui,
	})
	local panel = UI.new("Frame", {
		Size = UDim2.new(0, 640, 0.78, 0),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = if paperStyle then C.paper else C.ink,
		ZIndex = 21,
		Parent = overlay,
	})
	UI.new("UISizeConstraint", { MaxSize = Vector2.new(math.huge, 620), Parent = panel })
	UI.corner(panel, 18)
	UI.stroke(panel, if paperStyle then C.ink else C.pink, 4)
	UI.label({
		Size = UDim2.new(1, -40, 0, 50),
		Position = UDim2.fromOffset(20, 14),
		Text = title,
		Font = UI.TITLE,
		TextSize = 34,
		TextColor3 = if paperStyle then C.ink else C.yellow,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
		Parent = panel,
	})
	local scroll = UI.new("ScrollingFrame", {
		Size = UDim2.new(1, -40, 1, -140),
		Position = UDim2.fromOffset(20, 70),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 22,
		Parent = panel,
	})
	UI.new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	for i, line in lines do
		UI.label({
			Size = UDim2.new(1, -12, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = line,
			TextSize = 19,
			Font = if paperStyle then Enum.Font.Garamond else UI.BODY,
			TextColor3 = if paperStyle then C.ink else C.white,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = i,
			ZIndex = 22,
			Parent = scroll,
		})
	end
	local close = UI.button({
		Text = "GOT IT",
		Size = UDim2.fromOffset(180, 46),
		Position = UDim2.new(0.5, 0, 1, -16),
		AnchorPoint = Vector2.new(0.5, 1),
		Color = C.pink,
		Parent = panel,
	})
	close.ZIndex = 23
	close.MouseButton1Click:Connect(function()
		overlay:Destroy()
	end)
end

function HomeScreen.Show(callback: () -> ())
	onPlay = callback
	playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	gui = UI.new("ScreenGui", {
		Name = "HomeScreen",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 50,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})
	setControls(false)
	startCamera()

	local shade = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.ink, BackgroundTransparency = 0.25, Parent = gui })
	UI.new("UIGradient", {
		Rotation = 0,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		Parent = shade,
	})

	local left = UI.new("Frame", {
		Size = UDim2.new(0, 560, 1, 0),
		Position = UDim2.fromOffset(60, 0),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	-- Fringe logo with "SIMULATOR" slapped underneath like a sticker
	local LOGO = 240
	local NAVY = Color3.fromRGB(15, 42, 72)
	local logo
	if Config.LOGO_IMAGE ~= "" then
		logo = UI.new("ImageLabel", {
			Size = UDim2.fromOffset(LOGO, LOGO),
			Position = UDim2.new(0, 10, 0.06, 0),
			BackgroundTransparency = 1,
			Image = Config.LOGO_IMAGE,
			ScaleType = Enum.ScaleType.Fit,
			Parent = left,
		})
	else
		-- fallback badge: navy circle, white lettering
		logo = UI.new("Frame", {
			Size = UDim2.fromOffset(LOGO, LOGO),
			Position = UDim2.new(0, 10, 0.06, 0),
			BackgroundColor3 = NAVY,
			Parent = left,
		})
		UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = logo })
		UI.label({
			Size = UDim2.new(0.8, 0, 0, 40),
			Position = UDim2.new(0.5, 0, 0.3, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = -6,
			Text = "Edinburgh",
			Font = Enum.Font.FredokaOne,
			TextSize = 34,
			TextColor3 = C.white,
			Parent = logo,
		})
		UI.label({
			Size = UDim2.new(0.9, 0, 0, 90),
			Position = UDim2.new(0.5, 0, 0.58, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = -6,
			Text = "fringe",
			Font = Enum.Font.FredokaOne,
			TextSize = 78,
			TextColor3 = C.white,
			Parent = logo,
		})
	end
	local sim = UI.label({
		Size = UDim2.fromOffset(330, 70),
		Position = UDim2.new(0, LOGO + 18, 0.06, LOGO - 96),
		Rotation = -4,
		Text = "SIMULATOR",
		Font = UI.TITLE,
		TextSize = 56,
		TextColor3 = C.yellow,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = left,
	})
	UI.textStroke(sim, C.ink, 4)
	UI.label({
		Size = UDim2.new(1, -30, 0, 40),
		Position = UDim2.new(0, 14, 0.06, LOGO + 10),
		Text = TAGLINES[math.random(1, #TAGLINES)],
		TextSize = 20,
		TextColor3 = C.white,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Parent = left,
	})
	local stamp = UI.label({ Size = UDim2.fromOffset(150, 46), Position = UDim2.new(0, LOGO + 150, 0.06, 20), Rotation = 12, Text = "★★★★★\n'Unmissable' – My Mum", TextSize = 14, TextColor3 = C.white, BackgroundTransparency = 0, BackgroundColor3 = C.pink, Parent = left })
	UI.corner(stamp, 8)
	UI.stroke(stamp, C.ink, 3)

	local buttons = UI.new("Frame", {
		Size = UDim2.fromOffset(320, 230),
		Position = UDim2.new(0, 10, 0.06, LOGO + 64),
		BackgroundTransparency = 1,
		Parent = left,
	})
	UI.new("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder, Parent = buttons })
	local play = UI.button({ Text = "PLAY", Size = UDim2.fromOffset(300, 62), TextSize = 32, Color = C.pink, LayoutOrder = 1, Parent = buttons })
	local how = UI.button({ Text = "HOW TO PLAY", Size = UDim2.fromOffset(300, 48), Color = C.teal, LayoutOrder = 2, Parent = buttons })
	local griev = UI.button({ Text = "LETTERS TO THE EDITOR", Size = UDim2.fromOffset(300, 48), TextSize = 20, Color = C.ink2, LayoutOrder = 3, Parent = buttons })

	UI.label({
		Size = UDim2.new(1, -40, 0, 24),
		Position = UDim2.new(0, 20, 1, -34),
		Text = "A game for anyone who's ever been asked 'is this where Harry Potter was written?'",
		TextSize = 16,
		TextColor3 = Color3.fromRGB(220, 210, 230),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = gui,
	})

	how.MouseButton1Click:Connect(function()
		infoPanel("HOW TO PLAY", HOW_TO, false)
	end)
	griev.MouseButton1Click:Connect(function()
		infoPanel("LETTERS TO THE EDITOR", GRIEVANCES, true)
	end)
	play.MouseButton1Click:Connect(function()
		play.Active = false
		local fade = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.ink, BackgroundTransparency = 1, ZIndex = 50, Parent = gui })
		UI.tween(fade, 0.4, { BackgroundTransparency = 0 }).Completed:Wait()
		stopCamera()
		setControls(true)
		for _, c in gui:GetChildren() do
			if c ~= fade then
				c:Destroy()
			end
		end
		if onPlay then
			onPlay()
		end
		UI.tween(fade, 0.6, { BackgroundTransparency = 1 }).Completed:Wait()
		gui:Destroy()
	end)
end

return HomeScreen
