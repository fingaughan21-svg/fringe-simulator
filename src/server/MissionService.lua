-- Missions handed out from the Fringe HQ board, plus promotions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local D = require(Shared.Dialogue)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.PlayerData)
local NPCService = require(script.Parent.NPCService)
local EventService = require(script.Parent.EventService)
local MapBuilder = require(script.Parent.MapBuilder)

local MissionService = {}
local active: { [Player]: any } = {}

local function notify(player: Player, data)
	Remotes.Notify:FireClient(player, data)
end

local function sendUpdate(player: Player)
	local a = active[player]
	if not a then
		Remotes.MissionUpdate:FireClient(player, nil)
		return
	end
	local def = a.def
	local progress = ""
	if def.type == "leaflet" then
		progress = string.format("Leaflets: %d / %d\nAngry locals: %d / %d\nMissed punters: %d", a.good, def.goal, a.bad, def.maxBad, a.missed)
	elseif def.type == "ned" then
		progress = "Find the ned at the bike (🚲) on the Cowgate. Press E to confront them, then catch them!"
	elseif def.type == "deliver" then
		local v = Config.GetVenue(def.target)
		progress = "Deliver to " .. (if v then v.name else "the venue") .. "."
	elseif def.type == "find" then
		progress = "They were last seen somewhere on the Cowgate. Look for the 🍺."
	elseif def.type == "lease" then
		progress = "Lease a ★ venue (Wheezing Horse on the Mile, or Banshee Corridor on the Cowgate) and book an act."
	elseif def.type == "fivestar" then
		progress = "Lease The Overbelly or The Disassembly Rooms, book a ★★★★★ act and see the run through."
	end
	Remotes.MissionUpdate:FireClient(player, {
		id = def.id,
		title = def.title,
		progress = progress,
		target = a.target,
		targetLabel = a.targetLabel,
	})
end

local function cleanup(player: Player)
	local a = active[player]
	if not a then
		return
	end
	if a.npc then
		NPCService.Despawn(a.npc)
	end
	if a.def.type == "ned" then
		EventService.CancelTheftFor(player)
	end
	active[player] = nil
	sendUpdate(player)
end

function MissionService.Complete(player: Player)
	local a = active[player]
	if not a then
		return
	end
	local def = a.def
	local prof = PlayerData.Get(player)
	local bonusCash = 0
	local ratingText = ""
	if def.type == "leaflet" then
		local total = a.good + a.bad + a.missed
		local acc = if total > 0 then a.good / total else 1
		local stars = if acc >= 0.85 then 3 elseif acc >= 0.65 then 2 else 1
		bonusCash = (stars - 1) * 10
		ratingText = string.format("  %s  (%d%% accuracy)", string.rep("★", stars) .. string.rep("☆", 3 - stars), math.floor(acc * 100))
	end
	local xp = PlayerData.AddXP(player, def.rewardXP)
	PlayerData.AddCash(player, def.rewardCash + bonusCash)
	prof.Completed[def.id] = (prof.Completed[def.id] or 0) + 1
	cleanup(player)
	if def.type == "fivestar" then
		prof.Won = true
		PlayerData.Sync(player)
		notify(player, {
			kind = "win",
			title = "YOU'VE MADE IT",
			sub = "Five stars from a real newspaper. You run the hottest venue in town.\nYou are now legally allowed to complain about the Fringe like a local.",
		})
	else
		notify(player, {
			kind = "banner",
			title = "MISSION COMPLETE: " .. string.upper(def.title),
			sub = string.format("+£%d  +%d XP%s", def.rewardCash + bonusCash, xp, ratingText),
			color = Color3.fromRGB(90, 230, 140),
		})
	end
end

function MissionService.Fail(player: Player, reason: string)
	local a = active[player]
	if not a then
		return
	end
	cleanup(player)
	notify(player, { kind = "banner", title = "MISSION FAILED", sub = reason, color = Color3.fromRGB(255, 90, 80) })
end

function MissionService.GetBoard(player: Player)
	local prof = PlayerData.Get(player)
	if not prof then
		return nil
	end
	local list = {}
	local a = active[player]
	for _, m in Config.Missions do
		local status
		if a and a.def.id == m.id then
			status = "active"
		elseif m.once and prof.Completed[m.id] then
			status = "done"
		elseif prof.Rank < m.rank then
			status = "locked"
		else
			status = "available"
		end
		table.insert(list, {
			id = m.id,
			title = m.title,
			desc = m.desc,
			rewardXP = math.floor(m.rewardXP * Config.XP_MULTIPLIER + 0.5),
			rewardCash = m.rewardCash,
			status = status,
			rankName = Config.Ranks[m.rank].name,
			repeatable = not m.once,
			timesDone = prof.Completed[m.id] or 0,
		})
	end
	local nextRank = Config.Ranks[prof.Rank + 1]
	return {
		missions = list,
		rank = prof.Rank,
		rankName = Config.Ranks[prof.Rank].name,
		xp = math.floor(prof.XP),
		nextRankName = if nextRank then nextRank.name else nil,
		nextXP = if nextRank then nextRank.xp else nil,
		nextPerk = if nextRank then nextRank.perk else nil,
		canPromote = nextRank ~= nil and prof.XP >= nextRank.xp,
		active = if a then a.def.id else nil,
		greet = D.Pick(D.Morag.greet),
	}
end

function MissionService.OpenBoard(player: Player)
	local board = MissionService.GetBoard(player)
	if board then
		Remotes.OpenPanel:FireClient(player, "board", board)
	end
end

local COMIC_SPOTS = {
	Vector3.new(-280, 0, -141.5), Vector3.new(-150, 0, -158.5), Vector3.new(-30, 0, -141.5),
	Vector3.new(200, 0, -158.5), Vector3.new(260, 0, -141.5), Vector3.new(80, 0, -141.5),
}

function MissionService.Start(player: Player, id: string)
	local def = Config.GetMission(id)
	local prof = PlayerData.Get(player)
	if not def or not prof then
		return false, "That mission doesn't exist. Like affordable rent."
	end
	if active[player] then
		return false, "You're already on a mission. Finish it or abandon it first."
	end
	if prof.Rank < def.rank then
		return false, "You need to be a " .. Config.Ranks[def.rank].name .. " for that one."
	end
	if def.once and prof.Completed[def.id] then
		return false, "You've already done that one."
	end

	local a = { def = def, good = 0, bad = 0, missed = 0 }
	if def.type == "leaflet" then
		if prof.Leaflets < def.goal + 5 then
			PlayerData.AddLeaflets(player, def.goal + 5 - prof.Leaflets)
		end
		if def.zone == "cowgate" then
			a.target = Vector3.new(-40, 3, -150)
			a.targetLabel = "The Cowgate (via Blair St, Niddry St or the Bridge Steps)"
		end
	elseif def.type == "ned" then
		active[player] = a -- reserve before the callback can fire
		local pos = EventService.StartBikeTheft(player, function(success)
			if active[player] ~= a then
				return
			end
			if success then
				MissionService.Complete(player)
			else
				MissionService.Fail(player, D.Ned.escaped)
			end
		end)
		if not pos then
			active[player] = nil
			return false, "Another bike theft is already kicking off. Try again in a minute."
		end
		a.target = pos + Vector3.new(0, 4, 0)
		a.targetLabel = "Bike theft in progress"
	elseif def.type == "deliver" then
		local door = MapBuilder.Refs.venueDoors[def.target]
		if door then
			a.target = door.Position
			a.targetLabel = Config.GetVenue(def.target).name
		end
	elseif def.type == "find" then
		local spot = COMIC_SPOTS[math.random(1, #COMIC_SPOTS)]
		local facing = if spot.Z > -150 then Vector3.new(0, 0, -1) else Vector3.new(0, 0, 1)
		local comic = NPCService.Spawn("lostcomic", spot, {
			static = true, facing = facing, name = D.LostComic.name, title = "Lost Comedian", icon = "🍺", promptText = "Retrieve", mood = "meh",
		})
		a.npc = comic
		if comic then
			comic.onPrompt = function(p)
				if p ~= player then
					NPCService.Bubble(comic, "Who are you? I'm waiting for my producer. Or a kebab.", 3)
					return
				end
				Remotes.Dialogue:FireClient(player, { speaker = comic.name, text = D.Pick(D.LostComic.found), mood = "meh", head = comic.head, kind = "lostcomic" })
				MissionService.Complete(player)
			end
		end
		a.target = spot + Vector3.new(math.random(-35, 35), 6, 0)
		a.targetLabel = "Last seen around here (ish)"
	end
	active[player] = a
	sendUpdate(player)
	return true, "Mission started: " .. def.title
end

function MissionService.Abandon(player: Player)
	if not active[player] then
		return false, "You're not on a mission."
	end
	cleanup(player)
	return true, "Mission abandoned. Morag sighs audibly."
end

function MissionService.Promote(player: Player)
	if PlayerData.Promote(player) then
		local prof = PlayerData.Get(player)
		local rank = Config.Ranks[prof.Rank]
		notify(player, {
			kind = "banner",
			title = "PROMOTED: " .. string.upper(rank.name),
			sub = rank.perk .. "\n\"" .. D.Pick(D.Morag.promote) .. "\"",
			color = Color3.fromRGB(255, 210, 60),
		})
		return true, "Promoted to " .. rank.name
	end
	return false, "Not enough XP yet. Keep leafleting."
end

function MissionService.LeafletShift(player: Player)
	local a = active[player]
	if a and a.def.type == "leaflet" then
		return a.def
	end
	return nil
end

function MissionService.OnLeaflet(player: Player, result: string, npc)
	local a = active[player]
	if not a or a.def.type ~= "leaflet" then
		return
	end
	local def = a.def
	if def.zone and npc.zone ~= def.zone then
		return
	end
	if result == "good" then
		a.good += 1
	elseif result == "bad" then
		a.bad += 1
	elseif result == "missed" then
		a.missed += 1
	else
		return
	end
	if a.bad > def.maxBad then
		MissionService.Fail(player, "Too many angry locals. Someone's written to the Evening News about you.")
	elseif a.good >= def.goal then
		MissionService.Complete(player)
	else
		sendUpdate(player)
	end
end

function MissionService.OnVenueEvent(player: Player, kind: string, data)
	local a = active[player]
	if not a then
		return
	end
	local leaseDone = a.def.type == "lease" and kind == "booked"
	local starDone = a.def.type == "fivestar" and kind == "runComplete" and data.act.stars >= 5 and data.venue.tier >= 3
	if leaseDone or starDone then
		MissionService.Complete(player)
	end
end

local function deliverLoop()
	while true do
		task.wait(0.4)
		for player, a in active do
			if a.def.type == "deliver" and a.target then
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hrp and (hrp.Position - a.target).Magnitude < 10 then
					Remotes.Dialogue:FireClient(player, {
						speaker = "Stage Manager",
						text = if a.def.target == "damp_caves" then "Gaffer tape! You've saved the show. And the set. And possibly the roof." else "More posters. Brilliant. We'll put them over the other posters.",
						mood = "happy",
						kind = "staff",
					})
					MissionService.Complete(player)
				end
			end
		end
	end
end

function MissionService.Init()
	Players.PlayerRemoving:Connect(function(player)
		cleanup(player)
	end)
	task.spawn(deliverLoop)
end

return MissionService
