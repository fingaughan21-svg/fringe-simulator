-- Player profiles: cash, XP, rank, leaflets, stats, leased venues.
-- Replicated to the client through Player attributes (Cash, XP, Rank, Leaflets, Combo...).

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local PlayerData = {}

local profiles: { [Player]: any } = {}
local canSave: { [Player]: boolean } = {}

local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("EdinburghFringeSim_v1")
end)

local function defaultProfile()
	return {
		Cash = Config.STARTING_CASH,
		XP = 0,
		Rank = 1,
		Leaflets = Config.LEAFLET_BUNDLE,
		Stats = { Good = 0, Bad = 0, Missed = 0 },
		Completed = {},
		Venues = {}, -- [venueId] = { upgrade = 0 }
		Won = false,
	}
end

local function merge(base, saved)
	if type(saved) ~= "table" then
		return base
	end
	for k, v in saved do
		if type(base[k]) == "table" and type(v) == "table" then
			base[k] = merge(base[k], v)
		else
			base[k] = v
		end
	end
	return base
end

function PlayerData.Get(player: Player)
	return profiles[player]
end

function PlayerData.Sync(player: Player)
	local p = profiles[player]
	if not p then
		return
	end
	local rank = Config.Ranks[p.Rank]
	local nextRank = Config.Ranks[p.Rank + 1]
	player:SetAttribute("Cash", math.floor(p.Cash))
	player:SetAttribute("XP", math.floor(p.XP))
	player:SetAttribute("Rank", p.Rank)
	player:SetAttribute("RankName", rank.name)
	player:SetAttribute("RankXP", rank.xp)
	player:SetAttribute("NextXP", if nextRank then nextRank.xp else -1)
	player:SetAttribute("Leaflets", p.Leaflets)
	player:SetAttribute("PromotionReady", nextRank ~= nil and p.XP >= nextRank.xp)
	player:SetAttribute("Won", p.Won)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		(ls:FindFirstChild("Cash") :: IntValue).Value = math.floor(p.Cash);
		(ls:FindFirstChild("Rank") :: StringValue).Value = rank.name
	end
end

function PlayerData.AddCash(player: Player, amount: number)
	local p = profiles[player]
	if not p then
		return
	end
	p.Cash = math.max(0, p.Cash + amount)
	PlayerData.Sync(player)
end

function PlayerData.TrySpend(player: Player, amount: number): boolean
	local p = profiles[player]
	if not p or p.Cash < amount then
		return false
	end
	p.Cash -= amount
	PlayerData.Sync(player)
	return true
end

function PlayerData.AddXP(player: Player, amount: number)
	local p = profiles[player]
	if not p then
		return 0
	end
	local wasReady = player:GetAttribute("PromotionReady")
	local gained = math.floor(amount * Config.XP_MULTIPLIER + 0.5)
	p.XP += gained
	PlayerData.Sync(player)
	if not wasReady and player:GetAttribute("PromotionReady") then
		player:SetAttribute("PromotionPing", os.clock()) -- client shows "head to Fringe HQ"
	end
	return gained
end

function PlayerData.AddLeaflets(player: Player, amount: number)
	local p = profiles[player]
	if not p then
		return
	end
	p.Leaflets = math.clamp(p.Leaflets + amount, 0, Config.MAX_LEAFLETS)
	PlayerData.Sync(player)
end

function PlayerData.Promote(player: Player): boolean
	local p = profiles[player]
	if not p then
		return false
	end
	local nextRank = Config.Ranks[p.Rank + 1]
	if not nextRank or p.XP < nextRank.xp then
		return false
	end
	p.Rank += 1
	PlayerData.Sync(player)
	return true
end

local function save(player: Player)
	local p = profiles[player]
	if not p or not store or not canSave[player] then
		return
	end
	pcall(function()
		store:SetAsync("u_" .. player.UserId, p)
	end)
end

local function onPlayerAdded(player: Player)
	local profile = defaultProfile()
	local loaded = false
	if store then
		local ok, data = pcall(function()
			return store:GetAsync("u_" .. player.UserId)
		end)
		if ok then
			profile = merge(profile, data)
			loaded = true
		end
	end
	-- Only save if we loaded cleanly, so a DataStore hiccup can't wipe progress.
	canSave[player] = loaded
	profiles[player] = profile

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Parent = ls
	local rank = Instance.new("StringValue")
	rank.Name = "Rank"
	rank.Parent = ls
	ls.Parent = player

	player:SetAttribute("Combo", 0)
	PlayerData.Sync(player)
end

function PlayerData.Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, plr in Players:GetPlayers() do
		task.spawn(onPlayerAdded, plr)
	end
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player] = nil
		canSave[player] = nil
	end)
	game:BindToClose(function()
		for _, plr in Players:GetPlayers() do
			save(plr)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(120)
			for _, plr in Players:GetPlayers() do
				save(plr)
			end
		end
	end)
end

return PlayerData
