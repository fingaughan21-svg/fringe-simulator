-- The core loop: walk up to punters and hand them a leaflet.
-- Happy faces take them. Grumpy locals do not. Letting a happy punter walk
-- past you during a shift counts as a miss.

local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local D = require(Shared.Dialogue)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.PlayerData)
local NPCService = require(script.Parent.NPCService)
local MissionService = require(script.Parent.MissionService)

local LeafletService = {}

local REPEAT_COOLDOWN = 90
local pick = D.Pick
local LITTER = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 120, 180), Color3.fromRGB(255, 230, 90), Color3.fromRGB(120, 220, 255) }

local function say(player: Player, npc, text: string, mood: string?)
	Remotes.Dialogue:FireClient(player, {
		speaker = npc.name,
		text = text,
		mood = mood or npc.mood,
		head = npc.head,
		kind = npc.kind,
	})
end

local function floatText(player: Player, npc, text: string, color: Color3)
	Remotes.Effect:FireClient(player, { type = "float", at = npc.head, text = text, color = color })
end

local function dropLitter(npc)
	local p = Instance.new("Part")
	p.Size = Vector3.new(1.1, 0.06, 1.5)
	p.Color = LITTER[math.random(1, #LITTER)]
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	local pos = npc.root.Position
	p.CFrame = CFrame.new(pos.X + math.random(-2, 2), pos.Y - 2.9, pos.Z + math.random(-2, 2)) * CFrame.Angles(0, math.random() * 6, 0)
	p.Name = "BinnedLeaflet"
	p.Parent = workspace
	Debris:AddItem(p, 45)
end

local function reward(player: Player, npc, scale: number, label: string?)
	local prof = PlayerData.Get(player)
	local combo = (player:GetAttribute("Combo") or 0) + 1
	player:SetAttribute("Combo", combo)
	local mult = 1 + math.min(combo - 1, 10) * 0.1
	local base = if prof.Rank >= 2 then 3 else 2
	local cash = math.max(1, math.floor(base * mult * scale + 0.5))
	local xp = PlayerData.AddXP(player, 5 * mult * scale)
	PlayerData.AddCash(player, cash)
	prof.Stats.Good += 1
	floatText(player, npc, string.format("%s+£%d  +%d XP%s", label or "", cash, xp, if combo > 1 then "  x" .. combo else ""), Color3.fromRGB(110, 255, 140))
	MissionService.OnLeaflet(player, "good", npc)
end

local function bad(player: Player, npc, line: string)
	local prof = PlayerData.Get(player)
	player:SetAttribute("Combo", 0)
	prof.Stats.Bad += 1
	NPCService.Bubble(npc, line, 4)
	floatText(player, npc, "COMBO LOST", Color3.fromRGB(255, 90, 80))
	dropLitter(npc)
	MissionService.OnLeaflet(player, "bad", npc)
end

-- Special characters have their own reactions
local Specials = {}

function Specials.batman(player, npc)
	say(player, npc, pick(D.Batman.leaflet), "happy")
	NPCService.PlayEmote(npc, "point")
	reward(player, npc, 2, "🦇 ")
end

function Specials.muscle(player, npc)
	say(player, npc, pick(D.MuscleMan.leaflet), "happy")
	reward(player, npc, 1.5, "💧 ")
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 26
		Remotes.Notify:FireClient(player, { kind = "toast", text = "HYDRATED! Speed boost for 15 seconds.", color = Color3.fromRGB(120, 200, 255) })
		task.delay(15, function()
			if hum.Parent then
				hum.WalkSpeed = 16
			end
		end)
	end
end

function Specials.posh(player, npc)
	say(player, npc, pick(D.Posh.leaflet), "happy")
	-- they give you one of theirs back, so you're no better off
	PlayerData.AddLeaflets(player, 1)
	floatText(player, npc, "They leafleted YOU", Color3.fromRGB(255, 220, 120))
	MissionService.OnLeaflet(player, "neutral", npc)
end

function Specials.ned(player, npc)
	say(player, npc, pick(D.Ned.leaflet), "grumpy")
	bad(player, npc, "Whit's this? BIN.")
end

function Specials.piper(player, npc)
	say(player, npc, pick(D.Piper.leaflet), "meh")
	MissionService.OnLeaflet(player, "neutral", npc)
end

function Specials.statue(player, npc)
	say(player, npc, pick(D.Statue.leaflet), "meh")
	PlayerData.AddXP(player, 2)
	floatText(player, npc, "+2 XP (for trying)", Color3.fromRGB(200, 200, 255))
	MissionService.OnLeaflet(player, "neutral", npc)
end

function Specials.busker(player, npc)
	say(player, npc, pick(D.Busker.leaflet), "meh")
	MissionService.OnLeaflet(player, "neutral", npc)
end

function LeafletService.Handle(player: Player, npc)
	if npc.dead then
		return
	end
	local prof = PlayerData.Get(player)
	if not prof then
		return
	end
	local now = os.clock()
	local last = npc.leafletedBy[player.UserId]
	if last and now - last < REPEAT_COOLDOWN then
		say(player, npc, pick(D.Already), "meh")
		return
	end
	if prof.Leaflets <= 0 then
		Remotes.Notify:FireClient(player, { kind = "toast", text = "Out of leaflets! Grab more from a leaflet crate (Fringe HQ or the Cowgate).", color = Color3.fromRGB(255, 200, 80) })
		return
	end

	PlayerData.AddLeaflets(player, -1)
	npc.leafletedBy[player.UserId] = now
	if player.Character then
		Remotes.Effect:FireAllClients({ type = "throw", from = player.Character, to = npc.head })
	end
	npc.busyUntil = now + 2.2
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp then
		NPCService.FacePosition(npc, hrp.Position)
	end

	local special = Specials[npc.kind]
	if special then
		special(player, npc)
		return
	end

	if npc.mood == "happy" then
		say(player, npc, pick(D.GoodAccept), "happy")
		reward(player, npc, 1)
	elseif npc.mood == "meh" then
		if math.random() < 0.5 then
			say(player, npc, pick(D.MehAccept), "meh")
			reward(player, npc, 0.5)
		else
			say(player, npc, pick(D.MehReject), "meh")
			floatText(player, npc, "Nah.", Color3.fromRGB(240, 220, 120))
			MissionService.OnLeaflet(player, "neutral", npc)
		end
	else
		local line = pick(D.BadReject)
		say(player, npc, line, "grumpy")
		bad(player, npc, line)
	end
end

-- Watch for happy punters walking past players who are on a leafleting shift
local watching: { [Player]: { [any]: boolean } } = {}

local function missLoop()
	while true do
		task.wait(0.25)
		for _, player in Players:GetPlayers() do
			local shift = MissionService.LeafletShift(player)
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not shift or not hrp then
				watching[player] = nil
				continue
			end
			local seen = watching[player] or {}
			watching[player] = seen
			local ppos = hrp.Position
			for _, npc in NPCService.All() do
				if npc.mood ~= "happy" or npc.static or npc.icon or npc.kind == "posh" then
					continue
				end
				if shift.zone and npc.zone ~= shift.zone then
					continue
				end
				local d = (npc.root.Position - ppos).Magnitude
				local last = npc.leafletedBy[player.UserId]
				local served = last ~= nil and os.clock() - last < REPEAT_COOLDOWN
				if served then
					seen[npc] = nil
				elseif d < Config.MISS_ENTER_RANGE then
					seen[npc] = true
				elseif seen[npc] and d > Config.MISS_EXIT_RANGE then
					seen[npc] = nil
					local prof = PlayerData.Get(player)
					if prof then
						prof.Stats.Missed += 1
					end
					player:SetAttribute("Combo", 0)
					say(player, npc, pick(D.Missed), "happy")
					floatText(player, npc, "MISSED!", Color3.fromRGB(255, 120, 60))
					MissionService.OnLeaflet(player, "missed", npc)
				end
			end
			for npc in seen do
				if npc.dead then
					seen[npc] = nil
				end
			end
		end
	end
end

function LeafletService.Restock(player: Player)
	local prof = PlayerData.Get(player)
	if not prof then
		return
	end
	if prof.Leaflets >= Config.MAX_LEAFLETS then
		Remotes.Notify:FireClient(player, { kind = "toast", text = "Your bag's full. You physically cannot carry more leaflets.", color = Color3.fromRGB(255, 220, 120) })
		return
	end
	PlayerData.AddLeaflets(player, Config.LEAFLET_BUNDLE)
	Remotes.Notify:FireClient(player, { kind = "toast", text = "Grabbed a fresh stack of leaflets. They smell of toner and desperation.", color = Color3.fromRGB(140, 220, 255) })
end

function LeafletService.Init()
	NPCService.promptHandler = LeafletService.Handle
	Players.PlayerRemoving:Connect(function(p)
		watching[p] = nil
	end)
	task.spawn(missLoop)
end

return LeafletService
