-- Edinburgh Fringe Simulator: client entry point.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local Client = script.Parent
local UI = require(Client:WaitForChild("UIKit"))
local HUD = require(Client:WaitForChild("HUD"))
local Panels = require(Client:WaitForChild("Panels"))
local Effects = require(Client:WaitForChild("Effects"))
local HomeScreen = require(Client:WaitForChild("HomeScreen"))

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local hudGui = HUD.Init()
Panels.Init(hudGui, HUD.Toast)
Effects.Init()

local playing = false
local pendingBanners = {}

HomeScreen.Show(function()
	playing = true
	HUD.Show()
	HUD.Toast("Welcome to Edinburgh! Talk to Morag at FRINGE HQ (the board on the pavement) to start your first shift.", UI.C.yellow)
	for _, b in pendingBanners do
		HUD.Banner(b.title, b.sub, b.color)
	end
	pendingBanners = {}
end)

Remotes.Notify.OnClientEvent:Connect(function(data)
	if data.kind == "toast" then
		HUD.Toast(data.text, data.color)
	elseif data.kind == "banner" then
		if playing then
			HUD.Banner(data.title, data.sub, data.color)
		else
			table.insert(pendingBanners, data)
		end
	elseif data.kind == "win" then
		HUD.Win(data.title, data.sub)
	end
end)

Remotes.Dialogue.OnClientEvent:Connect(function(data)
	if playing then
		HUD.Dialogue(data)
	end
end)

Remotes.News.OnClientEvent:Connect(function(text)
	HUD.News(text)
end)

Remotes.MissionUpdate.OnClientEvent:Connect(function(data)
	HUD.Mission(data)
end)

Remotes.VenueSync.OnClientEvent:Connect(function(data)
	Effects.UpdateMarquees(data)
end)

Remotes.OpenPanel.OnClientEvent:Connect(function(kind, data)
	if not playing then
		return
	end
	if kind == "board" then
		Panels.Board(data)
	elseif kind == "venue" then
		Panels.Venue(data)
	end
end)

Remotes.Effect.OnClientEvent:Connect(function(data)
	if data.type == "throw" then
		Effects.Throw(data.from, data.to)
	elseif data.type == "float" then
		Effects.Float(data.at, data.text, data.color)
	elseif data.type == "gull" then
		Effects.GullSwoop(data.to)
	end
end)
