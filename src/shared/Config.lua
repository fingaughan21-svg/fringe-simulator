-- Edinburgh Fringe Simulator: game balance and content tables.
-- Tweak numbers here; nothing else needs touching to rebalance.

local Config = {}

-- Multiplies all XP gains. Set to 3 or so for a quick demo run.
Config.XP_MULTIPLIER = 1
Config.STARTING_CASH = 20
Config.LEAFLET_BUNDLE = 40
Config.MAX_LEAFLETS = 80
Config.LEAFLET_RANGE = 9 -- studs: how close you must be to hand one over
Config.MISS_ENTER_RANGE = 10 -- a happy punter "notices" you inside this range...
Config.MISS_EXIT_RANGE = 17 -- ...and counts as missed if they leave this range without a leaflet
Config.SHOW_RUN_SECONDS = 120 -- how long a booked act runs
Config.INCOME_TICK = 5 -- seconds between venue payouts

-- Homescreen logo. Upload assets/fringe-logo.png in Studio (Asset Manager / Creator Hub → Decals)
-- and paste the image's id here, e.g. "rbxassetid://1234567890". Left empty, the homescreen
-- draws a look-alike circular badge out of UI frames instead.
Config.LOGO_IMAGE = "rbxassetid://112247999211326"

Config.Ranks = {
	{ name = "Leafleter", xp = 0, perk = "Hand out leaflets on the Royal Mile. Try not to get shouted at." },
	{ name = "Street Promoter", xp = 120, perk = "+50% pay per leaflet. Cowgate night shifts and bike-theft call-outs unlocked." },
	{ name = "Box Office Temp", xp = 350, perk = "Errand missions unlocked. You now own a lanyard." },
	{ name = "Show Producer", xp = 700, perk = "Lease the small venues and book acts. Spreadsheet energy." },
	{ name = "Venue Manager", xp = 1300, perk = "Lease the big venues and book the top acts. You are now the problem." },
}

-- Venue tiers can host acts of their tier or lower.
Config.Venues = {
	{ id = "wheezing_horse", name = "The Wheezing Horse (Back Room)", tier = 1, lease = 150, minRank = 4,
		blurb = "Free-ish Fringe. Capacity 22. Carpet is technically sticky." },
	{ id = "banshee_corridor", name = "Banshee Corridor", tier = 1, lease = 250, minRank = 4,
		blurb = "A corridor. With a stage. Next to the toilets." },
	{ id = "damp_caves", name = "The Damp Caves", tier = 2, lease = 900, minRank = 5,
		blurb = "Atmospheric vaults under South Bridge. Drips on the front row." },
	{ id = "pleasantish", name = "Pleasantish Courtyard", tier = 2, lease = 1200, minRank = 5,
		blurb = "Deckchairs, fairy lights and a £9 pint of something pink." },
	{ id = "overbelly", name = "The Overbelly", tier = 3, lease = 3000, minRank = 5,
		blurb = "Home of the giant upside-down purple sheep. Nobody knows why." },
	{ id = "disassembly", name = "The Disassembly Rooms", tier = 3, lease = 4000, minRank = 5,
		blurb = "Grand, chandeliered, and booked by people off the telly." },
}

Config.VenueTierMultiplier = { 1, 1.6, 2.6 }
Config.UpgradeCost = { 120, 600, 2000 } -- per tier
Config.UpgradeNames = { "Add More Bean Bags", "Install A Fan (Desk)", "Buy A Second Spotlight" }
Config.MAX_UPGRADE = 3

Config.Acts = {
	-- tier 1
	{ id = "divorce", tier = 1, name = "Stand-Up About Their Divorce (Year 4)", fee = 40, income = 12, stars = 2 },
	{ id = "accordion", tier = 1, name = "Sad Clown, Sadder Accordion", fee = 30, income = 10, stars = 2 },
	{ id = "hamlet_waitrose", tier = 1, name = "Immersive Hamlet Set In A Waitrose", fee = 60, income = 16, stars = 3 },
	{ id = "improv", tier = 1, name = "Improv Troupe: 'Yes, And Also Yes'", fee = 50, income = 14, stars = 3 },
	-- tier 2
	{ id = "tram_man", tier = 2, name = "Man Who Shouts About The Trams", fee = 200, income = 22, stars = 3 },
	{ id = "aussie", tier = 2, name = "Australian Comic, 11th 'Final Ever' Year", fee = 250, income = 26, stars = 4 },
	{ id = "gran_allotment", tier = 2, name = "One-Woman Show About Her Gran's Allotment", fee = 300, income = 30, stars = 4 },
	{ id = "cabaret", tier = 2, name = "Late-Night Cabaret (Too Many Feathers)", fee = 350, income = 34, stars = 4 },
	-- tier 3
	{ id = "telly_bloke", tier = 3, name = "Panel Show Bloke Off The Telly", fee = 1200, income = 90, stars = 4 },
	{ id = "bin_musical", tier = 3, name = "Bin Strike: The Musical", fee = 1600, income = 120, stars = 5 },
	{ id = "netflix", tier = 3, name = "Big Name Testing Their Netflix Special", fee = 2000, income = 140, stars = 5 },
}

-- Mission types: leaflet, ned, deliver, find, lease, fivestar
Config.Missions = {
	{ id = "first_shift", rank = 1, type = "leaflet", once = false, goal = 8, maxBad = 4,
		title = "First Shift",
		desc = "Hand out 8 leaflets on the Royal Mile. Happy faces = yes. Angry faces = they LIVE here. Don't let happy punters walk past you!",
		rewardXP = 40, rewardCash = 25 },
	{ id = "lunch_rush", rank = 1, type = "leaflet", once = false, goal = 15, maxBad = 4,
		title = "Lunchtime Rush",
		desc = "15 leaflets before the office workers come out and ruin everything. Max 4 angry locals.",
		rewardXP = 70, rewardCash = 45 },
	{ id = "bike_ned", rank = 2, type = "ned", once = true,
		title = "Haw, That's No Your Bike",
		desc = "Someone's trying to nick a delivery bike on the Cowgate. Go and confront them, then catch them when they leg it.",
		rewardXP = 90, rewardCash = 60 },
	{ id = "cowgate_night", rank = 2, type = "leaflet", zone = "cowgate", once = false, goal = 10, maxBad = 5,
		title = "Cowgate Night Shift",
		desc = "Leaflet 10 punters down on the Cowgate. Mind the puddles. Don't ask what's in the puddles.",
		rewardXP = 90, rewardCash = 70 },
	{ id = "gaffer_tape", rank = 3, type = "deliver", target = "damp_caves", once = true,
		title = "Emergency Gaffer Tape",
		desc = "The Damp Caves have run out of gaffer tape. The entire show is held together by gaffer tape. Run some down to them on the Cowgate.",
		rewardXP = 100, rewardCash = 80 },
	{ id = "lost_comic", rank = 3, type = "find", once = true,
		title = "The Lost Comedian",
		desc = "A comedian went for 'one quick pint' in the Cowgate three hours ago. Their show starts in ten minutes. Find them.",
		rewardXP = 120, rewardCash = 90 },
	{ id = "posters_overbelly", rank = 3, type = "deliver", target = "overbelly", once = true,
		title = "Poster Run",
		desc = "Take a box of posters to The Overbelly. Every lamppost on the Mile already has twelve posters on it. Make it thirteen.",
		rewardXP = 100, rewardCash = 80 },
	{ id = "first_venue", rank = 4, type = "lease", once = true,
		title = "Get Yourself A Room",
		desc = "Lease your first venue and book an act. Any venue. Any act. Even the accordion. Venues have a Box Office at the door.",
		rewardXP = 200, rewardCash = 150 },
	{ id = "five_star", rank = 5, type = "fivestar", once = true,
		title = "Five Stars From A Real Newspaper",
		desc = "Book a 5-star act into a Tier 3 venue and see the run through. Then you've made it. Then you can start complaining about the Fringe like a local.",
		rewardXP = 500, rewardCash = 1000 },
}

function Config.GetMission(id: string)
	for _, m in Config.Missions do
		if m.id == id then
			return m
		end
	end
	return nil
end

function Config.GetVenue(id: string)
	for _, v in Config.Venues do
		if v.id == id then
			return v
		end
	end
	return nil
end

function Config.GetAct(id: string)
	for _, a in Config.Acts do
		if a.id == id then
			return a
		end
	end
	return nil
end

-- Highest act tier a rank can book (rank 4 → tier 1, rank 5 → tier 3)
function Config.MaxActTierForRank(rank: number): number
	if rank >= 5 then
		return 3
	elseif rank >= 4 then
		return 1
	end
	return 0
end

return Config
