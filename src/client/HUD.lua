-- In-game HUD: rank & XP, cash, leaflets, combo, The Daily Haar ticker, mission
-- tracker, the dialogue box, toasts and banners.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local UI = require(script.Parent.UIKit)
local Effects = require(script.Parent.Effects)
local C = UI.C

local HUD = {}
local player = Players.LocalPlayer
local gui: ScreenGui

local MOOD_COLOR = { happy = Color3.fromRGB(70, 200, 90), meh = Color3.fromRGB(240, 200, 50), grumpy = Color3.fromRGB(230, 60, 50) }
local MOOD_EMOJI = { happy = "😄", meh = "😐", grumpy = "😠" }
local KIND_LABEL = {
	tourist = "Tourist", festival = "Festival-goer", local_ = "LOCAL", student = "Student", posh = "Posh Student",
	batman = "Caped Crusader", muscle = "Hydration Enthusiast", ned = "Ned", piper = "Piper", statue = "Living Statue",
	busker = "Busker", morag = "Fringe HQ", lostcomic = "Comedian (lost)", staff = "Venue Staff",
}

---------------------------------------------------------------------------
-- Stats
---------------------------------------------------------------------------
local rankName, rankBar, rankXP, promoChip
local cashLabel, leafletLabel, comboLabel

local function buildStats()
	local card = UI.new("Frame", {
		Size = UDim2.fromOffset(270, 78),
		Position = UDim2.fromOffset(14, 10),
		BackgroundColor3 = C.ink,
		BackgroundTransparency = 0.08,
		Parent = gui,
	})
	UI.corner(card, 14)
	UI.stroke(card, C.pink, 3)
	rankName = UI.label({ Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(12, 6), Font = UI.TITLE, TextSize = 24, TextColor3 = C.yellow, TextXAlignment = Enum.TextXAlignment.Left, Text = "LEAFLETER", Parent = card })
	local barBg = UI.new("Frame", { Size = UDim2.new(1, -24, 0, 14), Position = UDim2.fromOffset(12, 38), BackgroundColor3 = C.ink2, Parent = card })
	UI.corner(barBg, 7)
	rankBar = UI.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.pink, Parent = barBg })
	UI.corner(rankBar, 7)
	rankXP = UI.label({ Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 55), TextSize = 14, TextColor3 = Color3.fromRGB(220, 210, 235), TextXAlignment = Enum.TextXAlignment.Left, Text = "0 XP", Parent = card })
	promoChip = UI.label({
		Size = UDim2.fromOffset(270, 30),
		Position = UDim2.fromOffset(14, 94),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.yellow,
		TextColor3 = C.ink,
		Font = UI.TITLE,
		TextSize = 16,
		Text = "PROMOTION READY! SEE MORAG AT FRINGE HQ",
		Visible = false,
		Parent = gui,
	})
	UI.corner(promoChip, 10)
	UI.stroke(promoChip, C.ink, 2)

	local right = UI.new("Frame", {
		Size = UDim2.fromOffset(200, 120),
		Position = UDim2.new(1, -14, 0, 10),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	UI.new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Parent = right })
	local function pill(icon, color, order)
		local f = UI.new("Frame", { Size = UDim2.fromOffset(170, 36), BackgroundColor3 = C.ink, BackgroundTransparency = 0.08, LayoutOrder = order, Parent = right })
		UI.corner(f, 18)
		UI.stroke(f, color, 3)
		UI.label({ Size = UDim2.fromOffset(36, 36), Text = icon, TextSize = 22, Parent = f })
		return UI.label({ Size = UDim2.new(1, -46, 1, 0), Position = UDim2.fromOffset(38, 0), Font = UI.TITLE, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color, Text = "0", Parent = f })
	end
	cashLabel = pill("💷", C.green, 1)
	leafletLabel = pill("📄", C.white, 2)
	comboLabel = pill("🔥", C.yellow, 3)
	comboLabel.Parent.Visible = false
end

local function refreshStats()
	local xp = player:GetAttribute("XP") or 0
	local rxp = player:GetAttribute("RankXP") or 0
	local nxp = player:GetAttribute("NextXP") or -1
	rankName.Text = string.upper(player:GetAttribute("RankName") or "Leafleter")
	if nxp and nxp > 0 then
		local a = math.clamp((xp - rxp) / math.max(1, nxp - rxp), 0, 1)
		UI.tween(rankBar, 0.3, { Size = UDim2.fromScale(a, 1) })
		rankXP.Text = string.format("%d / %d XP to next rank", xp, nxp)
	else
		rankBar.Size = UDim2.fromScale(1, 1)
		rankXP.Text = string.format("%d XP · top of the tree", xp)
	end
	promoChip.Visible = player:GetAttribute("PromotionReady") == true
	cashLabel.Text = UI.money(player:GetAttribute("Cash") or 0)
	local leaflets = player:GetAttribute("Leaflets") or 0
	leafletLabel.Text = tostring(leaflets) .. (if leaflets == 0 then "  (restock!)" else "")
	leafletLabel.TextColor3 = if leaflets == 0 then C.red else C.white
	local combo = player:GetAttribute("Combo") or 0
	comboLabel.Parent.Visible = combo >= 2
	comboLabel.Text = "COMBO x" .. combo
end

---------------------------------------------------------------------------
-- The Daily Haar ticker
---------------------------------------------------------------------------
local tickerText: TextLabel
local tickerQueue = {}
local tickerBusy = false

local function buildTicker()
	local bar = UI.new("Frame", {
		Size = UDim2.new(0.44, 0, 0, 30),
		Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = C.paper,
		Parent = gui,
	})
	UI.corner(bar, 8)
	UI.stroke(bar, C.ink, 3)
	local mast = UI.label({ Size = UDim2.fromOffset(150, 30), BackgroundTransparency = 0, BackgroundColor3 = C.ink, Text = "THE DAILY HAAR", Font = Enum.Font.Garamond, TextSize = 18, TextColor3 = C.paper, Parent = bar })
	UI.corner(mast, 8)
	local clip = UI.new("Frame", { Size = UDim2.new(1, -160, 1, 0), Position = UDim2.fromOffset(156, 0), BackgroundTransparency = 1, ClipsDescendants = true, Parent = bar })
	tickerText = UI.label({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromScale(1, 0), TextWrapped = false, TextColor3 = C.ink, TextSize = 17, Font = UI.BODY, Text = "", Parent = clip })
end

local function runTicker()
	if tickerBusy then
		return
	end
	tickerBusy = true
	task.spawn(function()
		while #tickerQueue > 0 do
			local msg = table.remove(tickerQueue, 1)
			tickerText.Text = msg
			tickerText.Position = UDim2.fromScale(1, 0)
			task.wait()
			local w = tickerText.AbsoluteSize.X
			local clipW = (tickerText.Parent :: Frame).AbsoluteSize.X
			local duration = (w + clipW) / 90
			UI.tween(tickerText, duration, { Position = UDim2.new(0, -w, 0, 0) }, Enum.EasingStyle.Linear).Completed:Wait()
		end
		tickerBusy = false
	end)
end

function HUD.News(text: string)
	table.insert(tickerQueue, text)
	if #tickerQueue > 4 then
		table.remove(tickerQueue, 1)
	end
	runTicker()
end

---------------------------------------------------------------------------
-- Toasts & banners
---------------------------------------------------------------------------
local toastHolder: Frame

function HUD.Toast(text: string, color: Color3?)
	local t = UI.label({
		Size = UDim2.fromOffset(460, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 0,
		BackgroundColor3 = C.ink,
		TextColor3 = color or C.white,
		TextSize = 18,
		Text = text,
		Parent = toastHolder,
	})
	UI.corner(t, 10)
	UI.stroke(t, color or C.pink, 2)
	UI.pad(t, 8)
	task.delay(4, function()
		UI.tween(t, 0.4, { TextTransparency = 1, BackgroundTransparency = 1 })
		task.wait(0.4)
		t:Destroy()
	end)
end

local bannerFrame: Frame?

function HUD.Banner(title: string, sub: string?, color: Color3?)
	if bannerFrame then
		bannerFrame:Destroy()
	end
	local f = UI.new("Frame", {
		Size = UDim2.fromOffset(620, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromScale(0.5, 0.28),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = color or C.yellow,
		Rotation = -2,
		Parent = gui,
	})
	bannerFrame = f
	UI.corner(f, 10)
	UI.stroke(f, C.ink, 4)
	UI.pad(f, 12)
	UI.new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = f })
	UI.label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = title, Font = UI.TITLE, TextSize = 30, TextColor3 = C.ink, LayoutOrder = 1, Parent = f })
	if sub then
		UI.label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = sub, TextSize = 18, TextColor3 = C.ink, LayoutOrder = 2, Parent = f })
	end
	local scale = UI.new("UIScale", { Scale = 0.3, Parent = f })
	UI.tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(5, function()
		if bannerFrame == f then
			UI.tween(scale, 0.25, { Scale = 0 }).Completed:Wait()
			f:Destroy()
			if bannerFrame == f then
				bannerFrame = nil
			end
		end
	end)
end

function HUD.Win(title: string, sub: string)
	local overlay = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.ink, BackgroundTransparency = 0.3, ZIndex = 30, Parent = gui })
	local card = UI.new("Frame", { Size = UDim2.fromOffset(640, 330), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.yellow, Rotation = -2, ZIndex = 31, Parent = overlay })
	UI.corner(card, 12)
	UI.stroke(card, C.ink, 5)
	UI.label({ Size = UDim2.new(1, -40, 0, 70), Position = UDim2.fromOffset(20, 20), Text = "★★★★★  " .. title .. "  ★★★★★", Font = UI.TITLE, TextSize = 40, TextColor3 = C.pink, ZIndex = 32, Parent = card })
	UI.label({ Size = UDim2.new(1, -40, 0, 130), Position = UDim2.fromOffset(20, 96), Text = sub, TextSize = 22, TextColor3 = C.ink, ZIndex = 32, Parent = card })
	local btn = UI.button({ Text = "KEEP PLAYING", Size = UDim2.fromOffset(240, 52), Position = UDim2.new(0.5, 0, 1, -24), AnchorPoint = Vector2.new(0.5, 1), Parent = card })
	btn.ZIndex = 33
	btn.MouseButton1Click:Connect(function()
		overlay:Destroy()
	end)
end

---------------------------------------------------------------------------
-- Dialogue box
---------------------------------------------------------------------------
local dlg: Frame
local dlgName: TextLabel
local dlgKind: TextLabel
local dlgText: TextLabel
local dlgFace: TextLabel
local dlgFaceBg: Frame
local dlgToken = 0

local function buildDialogue()
	dlg = UI.new("Frame", {
		Size = UDim2.fromOffset(600, 124),
		Position = UDim2.new(0.5, 0, 1, -18),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = C.paper,
		Rotation = -1,
		Visible = false,
		Parent = gui,
	})
	UI.corner(dlg, 8)
	UI.stroke(dlg, C.ink, 4)
	dlgFaceBg = UI.new("Frame", { Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(18, 20), BackgroundColor3 = C.green, Parent = dlg })
	UI.corner(dlgFaceBg, 42)
	UI.stroke(dlgFaceBg, C.ink, 3)
	dlgFace = UI.label({ Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1), TextScaled = true, Text = "😄", Parent = dlgFaceBg })
	dlgName = UI.label({ Size = UDim2.new(1, -140, 0, 28), Position = UDim2.fromOffset(118, 10), Font = UI.TITLE, TextSize = 24, TextColor3 = C.pink, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = dlg })
	dlgKind = UI.label({
		Size = UDim2.fromOffset(120, 22),
		Position = UDim2.new(1, -16, 0, 12),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.ink,
		TextColor3 = C.yellow,
		TextSize = 14,
		Font = UI.TITLE,
		Text = "",
		Parent = dlg,
	})
	UI.corner(dlgKind, 6)
	dlgText = UI.label({ Size = UDim2.new(1, -140, 0, 76), Position = UDim2.fromOffset(118, 40), TextSize = 20, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", Parent = dlg })
end

function HUD.Dialogue(data)
	dlgToken += 1
	local token = dlgToken
	local mood = data.mood or "meh"
	dlg.Visible = true
	dlgName.Text = data.speaker or "Someone"
	dlgKind.Text = KIND_LABEL[data.kind] or ""
	dlgKind.Visible = dlgKind.Text ~= ""
	dlgFace.Text = MOOD_EMOJI[mood] or "😐"
	dlgFaceBg.BackgroundColor3 = MOOD_COLOR[mood] or C.grey
	dlgText.Text = data.text or ""
	dlgText.MaxVisibleGraphemes = 0
	local scale = dlg:FindFirstChildOfClass("UIScale") or UI.new("UIScale", { Parent = dlg })
	scale.Scale = 0.9
	UI.tween(scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	task.spawn(function()
		local n = utf8.len(dlgText.Text) or #dlgText.Text
		for i = 1, n, 2 do
			if dlgToken ~= token then
				return
			end
			dlgText.MaxVisibleGraphemes = i
			RunService.Heartbeat:Wait()
		end
		dlgText.MaxVisibleGraphemes = -1
	end)
	-- personal speech bubble over their head (grumpy ones get a public bubble from the server)
	if data.head and mood ~= "grumpy" then
		Effects.LocalBubble(data.head, data.text)
	end
	task.delay(5, function()
		if dlgToken == token then
			dlg.Visible = false
		end
	end)
end

---------------------------------------------------------------------------
-- Mission tracker
---------------------------------------------------------------------------
local mission: Frame
local missionTitle: TextLabel
local missionBody: TextLabel

local function buildMission()
	mission = UI.new("Frame", {
		Size = UDim2.fromOffset(290, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.new(1, -14, 0, 140),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = C.paper,
		Visible = false,
		Parent = gui,
	})
	UI.corner(mission, 10)
	UI.stroke(mission, C.ink, 3)
	UI.pad(mission, 10)
	UI.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = mission })
	UI.label({ Size = UDim2.new(1, 0, 0, 18), Text = "CURRENT MISSION", Font = UI.TITLE, TextSize = 14, TextColor3 = C.pink, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = mission })
	missionTitle = UI.label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = "", Font = UI.TITLE, TextSize = 22, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = mission })
	missionBody = UI.label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = "", TextSize = 16, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3, Parent = mission })
end

function HUD.Mission(data)
	if not data then
		mission.Visible = false
		Effects.SetWaypoint(nil)
		return
	end
	mission.Visible = true
	missionTitle.Text = data.title
	missionBody.Text = data.progress or ""
	Effects.SetWaypoint(data.target, data.targetLabel)
end

---------------------------------------------------------------------------
-- Help strip & dev button
---------------------------------------------------------------------------
local function buildHelp()
	local help = UI.label({
		Size = UDim2.fromOffset(330, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.new(0, 14, 1, -14),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundTransparency = 0.15,
		BackgroundColor3 = C.ink,
		TextColor3 = C.white,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "[E] Leaflet / Talk     😄 yes   😐 maybe   😠 NO\nMissions & promotions: Morag at FRINGE HQ",
		Parent = gui,
	})
	UI.corner(help, 8)
	UI.pad(help, 8)

	if RunService:IsStudio() then
		local dev = UI.button({ Text = "DEV: +XP +£", Size = UDim2.fromOffset(150, 36), TextSize = 16, Position = UDim2.new(1, -14, 1, -14), AnchorPoint = Vector2.new(1, 1), Color = C.ink2, Parent = gui })
		dev.MouseButton1Click:Connect(function()
			local ok, res = pcall(function()
				return Remotes.Action:InvokeServer("DevBoost")
			end)
			if ok and res and res.msg then
				HUD.Toast(res.msg, C.teal)
			end
		end)
	end
end

---------------------------------------------------------------------------
function HUD.Init()
	gui = UI.new("ScreenGui", {
		Name = "FringeHUD",
		ResetOnSpawn = false,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	buildStats()
	buildTicker()
	buildMission()
	buildDialogue()
	buildHelp()
	toastHolder = UI.new("Frame", {
		Size = UDim2.fromOffset(460, 300),
		Position = UDim2.new(0.5, 0, 0, 50),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	UI.new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = toastHolder })

	for _, attr in { "Cash", "XP", "Rank", "RankName", "RankXP", "NextXP", "Leaflets", "Combo", "PromotionReady" } do
		player:GetAttributeChangedSignal(attr):Connect(refreshStats)
	end
	player:GetAttributeChangedSignal("PromotionPing"):Connect(function()
		HUD.Toast("PROMOTION READY! Head to Morag at the Fringe HQ mission board.", C.yellow)
	end)
	refreshStats()
	return gui
end

function HUD.Show()
	gui.Enabled = true
	refreshStats()
end

function HUD.Gui()
	return gui
end

return HUD
