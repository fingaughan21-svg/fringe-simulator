-- Edinburgh Fringe Simulator: server entry point.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

Players.CharacterAutoLoads = false

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local D = require(Shared.Dialogue)

local Server = script.Parent
local MapBuilder = require(Server.MapBuilder)
local PlayerData = require(Server.PlayerData)
local NPCService = require(Server.NPCService)
local EventService = require(Server.EventService)
local MissionService = require(Server.MissionService)
local LeafletService = require(Server.LeafletService)
local VenueService = require(Server.VenueService)

EventService.SetupLighting()
local refs = MapBuilder.Build()

PlayerData.Init()
NPCService.Init()
LeafletService.Init()
MissionService.Init()
VenueService.Init()
EventService.Init()

-- Now the city exists, let people in.
Players.CharacterAutoLoads = true
for _, plr in Players:GetPlayers() do
	if not plr.Character then
		task.spawn(function()
			plr:LoadCharacter()
		end)
	end
end

-- World prompts
local boardPrompt = refs.missionBoard and refs.missionBoard:FindFirstChildOfClass("ProximityPrompt")
if boardPrompt then
	boardPrompt.Triggered:Connect(function(player)
		MissionService.OpenBoard(player)
	end)
end
for _, crate in refs.crates do
	local pp = crate:FindFirstChildOfClass("ProximityPrompt")
	if pp then
		pp.Triggered:Connect(function(player)
			LeafletService.Restock(player)
		end)
	end
end
for id, door in refs.venueDoors do
	local pp = door:FindFirstChildOfClass("ProximityPrompt")
	if pp then
		pp.Triggered:Connect(function(player)
			VenueService.Open(player, id)
		end)
	end
end
if NPCService.Morag then
	NPCService.Morag.onPrompt = function(player, npc)
		NPCService.FacePosition(npc, npc.root.Position + Vector3.new(0, 0, -1))
		MissionService.OpenBoard(player)
	end
end

-- Client → server actions
local function str(v)
	return type(v) == "string" and #v < 64
end

local lastAction: { [Player]: number } = {}

Remotes.Action.OnServerInvoke = function(player: Player, action, a1, a2)
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < 0.15 then
		return { ok = false, msg = "Slow down!" }
	end
	lastAction[player] = now

	local ok, msg = false, "Unknown action"
	if action == "GetBoard" then
		return { ok = true, board = MissionService.GetBoard(player) }
	elseif action == "StartMission" and str(a1) then
		ok, msg = MissionService.Start(player, a1)
		return { ok = ok, msg = msg, board = MissionService.GetBoard(player) }
	elseif action == "Abandon" then
		ok, msg = MissionService.Abandon(player)
		return { ok = ok, msg = msg, board = MissionService.GetBoard(player) }
	elseif action == "Promote" then
		ok, msg = MissionService.Promote(player)
		return { ok = ok, msg = msg, board = MissionService.GetBoard(player) }
	elseif action == "GetVenue" and str(a1) then
		return { ok = true, panel = VenueService.GetPanel(player, a1) }
	elseif action == "LeaseVenue" and str(a1) then
		ok, msg = VenueService.Lease(player, a1)
		return { ok = ok, msg = msg, panel = VenueService.GetPanel(player, a1) }
	elseif action == "BookAct" and str(a1) and str(a2) then
		ok, msg = VenueService.Book(player, a1, a2)
		return { ok = ok, msg = msg, panel = VenueService.GetPanel(player, a1) }
	elseif action == "Upgrade" and str(a1) then
		ok, msg = VenueService.Upgrade(player, a1)
		return { ok = ok, msg = msg, panel = VenueService.GetPanel(player, a1) }
	elseif action == "DevBoost" and RunService:IsStudio() then
		PlayerData.AddXP(player, 400)
		PlayerData.AddCash(player, 2500)
		return { ok = true, msg = "DEV: +400 XP, +£2500 (Studio only)" }
	end
	return { ok = ok, msg = msg }
end

Players.PlayerRemoving:Connect(function(p)
	lastAction[p] = nil
end)

print("[Fringe] Edinburgh is open. " .. D.Pick(D.News))
