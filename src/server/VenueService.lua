-- The tycoon side: lease venues, book acts, collect box office takings, get reviewed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local D = require(Shared.Dialogue)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.PlayerData)
local MissionService = require(script.Parent.MissionService)
local MapBuilder = require(script.Parent.MapBuilder)

local VenueService = {}
local runs: { [Player]: { [string]: any } } = {}

local function incomePerTick(act, venue, upgrade: number)
	return math.floor(act.income * Config.VenueTierMultiplier[venue.tier] * (1 + 0.25 * upgrade) + 0.5)
end

local function nearVenue(player: Player, id: string)
	local door = MapBuilder.Refs.venueDoors[id]
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return door ~= nil and hrp ~= nil and (hrp.Position - door.Position).Magnitude < 35
end

local function sync(player: Player)
	local prof = PlayerData.Get(player)
	if not prof then
		return
	end
	local data = {}
	local now = os.clock()
	for id, info in prof.Venues do
		local run = runs[player] and runs[player][id]
		local act = run and Config.GetAct(run.actId)
		data[id] = {
			owned = true,
			upgrade = info.upgrade or 0,
			act = if act then act.name else nil,
			secondsLeft = if run then math.max(0, math.floor(run.endsAt - now)) else nil,
			earned = if run then run.earned else nil,
		}
	end
	Remotes.VenueSync:FireClient(player, data)
end

function VenueService.GetPanel(player: Player, id: string)
	local venue = Config.GetVenue(id)
	local prof = PlayerData.Get(player)
	if not venue or not prof then
		return nil
	end
	local owned = prof.Venues[id]
	local upgrade = if owned then owned.upgrade or 0 else 0
	local run = runs[player] and runs[player][id]
	local maxTier = math.min(venue.tier, Config.MaxActTierForRank(prof.Rank))
	local acts = {}
	for _, act in Config.Acts do
		if act.tier <= venue.tier then
			local locked = nil
			if act.tier > maxTier then
				locked = "Needs " .. Config.Ranks[5].name
			end
			table.insert(acts, {
				id = act.id,
				name = act.name,
				fee = act.fee,
				stars = act.stars,
				tier = act.tier,
				perTick = incomePerTick(act, venue, upgrade),
				total = incomePerTick(act, venue, upgrade) * math.floor(Config.SHOW_RUN_SECONDS / Config.INCOME_TICK),
				locked = locked,
			})
		end
	end
	local runInfo = nil
	if run then
		local act = Config.GetAct(run.actId)
		runInfo = {
			actName = act.name,
			stars = act.stars,
			secondsLeft = math.max(0, math.floor(run.endsAt - os.clock())),
			earned = run.earned,
		}
	end
	return {
		id = id,
		name = venue.name,
		tier = venue.tier,
		blurb = venue.blurb,
		lease = venue.lease,
		minRank = venue.minRank,
		minRankName = Config.Ranks[venue.minRank].name,
		rank = prof.Rank,
		cash = math.floor(prof.Cash),
		owned = owned ~= nil,
		upgrade = upgrade,
		maxUpgrade = Config.MAX_UPGRADE,
		upgradeCost = Config.UpgradeCost[venue.tier] * (upgrade + 1),
		upgradeName = Config.UpgradeNames[math.min(upgrade + 1, Config.MAX_UPGRADE)],
		run = runInfo,
		acts = acts,
		tickSeconds = Config.INCOME_TICK,
		runSeconds = Config.SHOW_RUN_SECONDS,
	}
end

function VenueService.Open(player: Player, id: string)
	local panel = VenueService.GetPanel(player, id)
	if panel then
		Remotes.OpenPanel:FireClient(player, "venue", panel)
	end
end

function VenueService.Lease(player: Player, id: string)
	local venue = Config.GetVenue(id)
	local prof = PlayerData.Get(player)
	if not venue or not prof then
		return false, "No such venue."
	end
	if not nearVenue(player, id) then
		return false, "You need to be at the venue's box office."
	end
	if prof.Venues[id] then
		return false, "You already run this place."
	end
	if prof.Rank < venue.minRank then
		return false, "You need to be a " .. Config.Ranks[venue.minRank].name .. " to lease this venue."
	end
	if not PlayerData.TrySpend(player, venue.lease) then
		return false, "Not enough cash. Venue owners want the money up front. Always."
	end
	prof.Venues[id] = { upgrade = 0 }
	sync(player)
	Remotes.Notify:FireClient(player, { kind = "banner", title = "VENUE LEASED", sub = venue.name .. " is yours for the month. Now book an act!", color = Color3.fromRGB(255, 120, 200) })
	MissionService.OnVenueEvent(player, "leased", { venue = venue })
	return true, "Leased " .. venue.name
end

function VenueService.Book(player: Player, id: string, actId: string)
	local venue = Config.GetVenue(id)
	local act = Config.GetAct(actId)
	local prof = PlayerData.Get(player)
	if not venue or not act or not prof then
		return false, "Something's gone wrong. Probably the printer."
	end
	if not nearVenue(player, id) then
		return false, "You need to be at the venue's box office."
	end
	if not prof.Venues[id] then
		return false, "Lease the venue first."
	end
	runs[player] = runs[player] or {}
	if runs[player][id] then
		return false, "There's already a show on. Let it finish."
	end
	if act.tier > venue.tier then
		return false, "That act is too big for this venue. Their rider alone wouldn't fit."
	end
	if act.tier > Config.MaxActTierForRank(prof.Rank) then
		return false, "Their agent won't return your calls until you're a " .. Config.Ranks[5].name .. "."
	end
	if not PlayerData.TrySpend(player, act.fee) then
		return false, "You can't afford their fee."
	end
	runs[player][id] = { actId = actId, endsAt = os.clock() + Config.SHOW_RUN_SECONDS, earned = 0 }
	sync(player)
	MissionService.OnVenueEvent(player, "booked", { venue = venue, act = act })
	return true, "Booked: " .. act.name
end

function VenueService.Upgrade(player: Player, id: string)
	local venue = Config.GetVenue(id)
	local prof = PlayerData.Get(player)
	if not venue or not prof or not prof.Venues[id] then
		return false, "You don't run this venue."
	end
	if not nearVenue(player, id) then
		return false, "You need to be at the venue's box office."
	end
	local info = prof.Venues[id]
	local lvl = info.upgrade or 0
	if lvl >= Config.MAX_UPGRADE then
		return false, "It's as good as it's getting. It's a Fringe venue."
	end
	local cost = Config.UpgradeCost[venue.tier] * (lvl + 1)
	if not PlayerData.TrySpend(player, cost) then
		return false, "Not enough cash for that upgrade."
	end
	info.upgrade = lvl + 1
	sync(player)
	return true, Config.UpgradeNames[lvl + 1] .. ": done! Takings +25%."
end

local function incomeLoop()
	while true do
		task.wait(Config.INCOME_TICK)
		local now = os.clock()
		for player, list in runs do
			local prof = PlayerData.Get(player)
			if not prof then
				continue
			end
			for id, run in list do
				local venue = Config.GetVenue(id)
				local act = Config.GetAct(run.actId)
				local upgrade = prof.Venues[id] and prof.Venues[id].upgrade or 0
				if now < run.endsAt then
					local amount = incomePerTick(act, venue, upgrade)
					run.earned += amount
					PlayerData.AddCash(player, amount)
				else
					list[id] = nil
					local quote = if act.stars >= 5 then "'Five stars. Possibly six.' – A Real Newspaper" else D.Pick(D.Reviews)
					local xp = PlayerData.AddXP(player, act.stars * 15)
					Remotes.Notify:FireClient(player, {
						kind = "banner",
						title = "RUN COMPLETE: " .. string.upper(act.name),
						sub = string.format("%s  %s\nTook £%d at %s.  +%d XP", string.rep("★", act.stars), quote, run.earned, venue.name, xp),
						color = Color3.fromRGB(255, 200, 80),
					})
					MissionService.OnVenueEvent(player, "runComplete", { venue = venue, act = act })
				end
			end
			sync(player)
		end
	end
end

function VenueService.Init()
	Players.PlayerAdded:Connect(function(player)
		task.wait(2)
		sync(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		runs[player] = nil
	end)
	task.spawn(incomeLoop)
end

return VenueService
