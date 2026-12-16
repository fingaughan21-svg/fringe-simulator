-- All the words. Petty grievances sourced from twenty years of every Edinburgh
-- local's August group chat.

local D = {}

D.Names = {
	tourist = { "Brad from Ohio", "Linda & Gary (Surrey)", "Klaus (Berlin)", "Chloe (doing it for the 'gram)", "Dwayne from Texas",
		"Priya (first Fringe!)", "A Hen Do From Newcastle", "Mrs Henderson (from Harrogate)", "Sven (backpack)", "Hayley from Melbourne" },
	festival = { "Jess (lanyard, 14 shows today)", "Tom (reviewer for a blog)", "Ffion (performer, on a break)", "Marcus (has opinions)" },
	local_ = { "Senga from Leith", "Big Tam", "Moira from Morningside", "Davie (on his lunch)", "Agnes, 74", "Craig (late for work)",
		"Fiona (has lived here 40 years)", "Shug", "Mhairi (just wants a meal deal)", "Archie (bus driver, off duty, still angry)" },
	student = { "Callum (Edinburgh Uni)", "Isla (working three bar jobs)", "Ewan (sublet his room for £900)" },
	posh = { "Hugo", "Tabitha", "Rupert", "Araminta", "Ptolemy" },
	ned = { "Wee Kyle", "Mikey", "Jordan", "Shanno" },
}

-- Happy punters taking a leaflet
D.GoodAccept = {
	"Ooh, a show! Is it near the castle?",
	"FOUR stars from 'Euan's Blog'? Sold!",
	"Free? I love free. Is the bar free?",
	"Edin-burrow is just MAGICAL. Can I have two?",
	"Is it the one with the guy off the telly?",
	"I'll put it with the other sixty-three.",
	"Is Harry Potter in it? ...Is it near where Harry Potter was written?",
	"We've got nine shows today, why not ten!",
	"Oh my god a real Scottish person! Say 'loch'!",
	"Does it have a bar? Then we're in.",
	"Is it 'a bit like Fleabag'? I love things that are a bit like Fleabag.",
	"I'll definitely go. I will absolutely not go.",
	"A leaflet! How quaint! Back home everything's an app.",
	"We've come all the way from Ohio. We'll see ANYTHING.",
}

-- 50/50 punters who decided yes
D.MehAccept = {
	"...fine. Ta.",
	"*takes leaflet, immediately bins it*",
	"Aye, go on then. Just so you'll stop looking at me.",
	"*folds it into a tiny square and puts it in a pocket forever*",
	"Is it under an hour? ...Fine.",
}

-- 50/50 punters who decided no
D.MehReject = {
	"Nah, I'm good thanks.",
	"I've already got one. I've got eleven, actually.",
	"Sorry, I've got a show. Well, a nap.",
	"*does the 'no thanks' hand without breaking stride*",
	"Is it free? ...It's a bucket collection? Naw.",
}

-- Grumpy locals. The main event.
D.BadReject = {
	"I LIVE here. I'm just trying to get to Tesco.",
	"Every August. EVERY. August.",
	"Get that oot ma face, I'm on ma lunch.",
	"Forty years I've lived here. Never seen a show. No starting now.",
	"My rent's gone up 30% so you lot can do mime.",
	"It took me FORTY minutes to get from the Bridges to here. Forty.",
	"The 35's been diverted to Narnia because of you lot.",
	"Do I look like a tourist? Look at my face. LOOK at it.",
	"Another leaflet for the bin. Oh wait, the bins are FULL.",
	"Ma flat's on Airbnb for four grand a week and I'm stayin' at ma maw's in Dalkeith. Happy?",
	"Stop. STOPPING. In the MIDDLE. Of the PAVEMENT.",
	"I'll take one if you take this complaint to the council.",
	"If one more person says 'Edin-burg' I'm moving to Glasgow.",
	"Eight pound forty for a pint. EIGHT POUND FORTY.",
	"Roll on September, honestly.",
	"I just want to buy a meal deal in peace.",
	"Away and bile yer heid.",
	"Naw. NAW. Naw.",
	"Ye've leafleted me three times since the Tron, pal.",
	"I'm no 'just browsing', I'm walking to my WORK.",
	"Don't 'have a great day' me. I'll decide that.",
	"Is it a comedy? Because the only joke here is my council tax.",
	"I've had to walk through FOUR mimes to get here.",
}

D.Missed = {
	"Hey! I wanted one of those!",
	"Rude. I'm going to the Free Fringe instead.",
	"Didn't even look at me. Typical.",
	"I was READY to be leafleted!",
	"Oh. Okay. I'll just... see a mime then.",
}

D.Already = {
	"I've already got one of yours.",
	"That's the third time today, pal.",
	"Same leaflet. Same face. Same answer.",
	"You gave me that ten minutes ago!",
}

-- Ambient mutterings, shown as speech bubbles above NPCs
D.AmbientLocal = {
	"Tourists walking four abreast...",
	"Who stops dead at the top of Niddry Street?!",
	"Ah, that's the bin strike smell.",
	"Can't even get a seat in the bakery.",
	"Roll on September.",
	"Bagpipes. Again. Same tune. Again.",
	"That gull's had my chips.",
	"£9 for a sandwich?!",
	"I've been asked where Diagon Alley is six times.",
	"Every close is a 'ghost tour' now.",
	"They've closed North Bridge AGAIN.",
	"Mind when you could just walk down the High Street?",
	"Another 'immersive' show. Immerse THIS.",
	"Rent's due. Rent's always due.",
	"I'm going to Fife for the month. Fife!",
	"Is that a man on a unicycle juggling knives? At 9am?",
}

D.AmbientTourist = {
	"Which way's the castle?",
	"Is this the Royal Mile? It's quite long.",
	"Where's Diagon Alley?",
	"Let's do nine shows today!",
	"Ooh, a man in a kilt!",
	"Everyone here is so friendly!",
	"Babe, take a picture of me with the bin.",
	"It's so OLD. Like, older than the mall.",
	"Is it always this... damp?",
	"I read Harry Potter was written in EVERY cafe here.",
	"Haggis is actually a little animal, right?",
	"Wait, why is everyone so annoyed?",
}

D.AmbientStudent = {
	"Sublet my room for £900. Living on a mate's floor.",
	"Three bar shifts and a flyering job. Living the dream.",
	"I've seen 40 shows. All of them were about grief.",
}

D.StopDead = {
	"*stops dead in the middle of the pavement to look at phone*",
	"*stops dead to photograph a bin*",
	"*stops dead. Unclear why.*",
	"*stops dead to 'take it all in'*",
}

-- Special characters
D.Batman = {
	ambient = {
		"Uuuuuurrrrghh...",
		"Mmmrrrfff... ah'm Batman... *hic*",
		"Whit ye lookin' at? ...Ah'm Batman.",
		"Hhnnnngh. Gotham. GOTHAM. ...Leith.",
		"Ah'll gie ye a Bat-skelp, so ah will.",
		"Uuurgh... where's ma Bat-Buckfast...",
		"Ye want a photie? Two quid. Or ah'll greet.",
		"Gonnae no' stand there. Gonnae no'.",
		"*slumps against the Mercat Cross* ...Nananana...",
		"Mon then. MON THEN. ...Naw, ah'm tired.",
	},
	leaflet = {
		"Uuuuurrrghh... a leaflet... fur the Batman? ...Cheers pal.",
		"Ye leafletin' the Batman? Brave. Awfy brave. Uuurgh.",
		"Gie's it here. *stuffs it in utility belt beside a sausage roll*",
		"Ah'll come tae yer show. Ah'll be in the back. In the DARK. Hhhrrrnngh.",
		"Mmmrrff... is there a bar? ...Aye, ah'll be there.",
	},
	name = "Royal Mile Batman (unofficial)",
}

D.MuscleMan = {
	ambient = { "HYDRATE!", "Can't stop. Gains.", "Two litres down. Eight to go.", "Tank top's no for show, pal. It's for August.",
		"*marches past at 9 miles an hour*", "LEFT. RIGHT. HYDRATE." },
	leaflet = { "No time for shows. Only HYDRATION. Here, have a water.",
		"Leaflet? I'll use it as a coaster for ma WATER. Take a swig, you look peely-wally." },
	name = "The Tank Top Titan",
}

D.Posh = {
	ambient = { "Oh my GOD, Tabitha, a LEAFLETER. How quaint.", "Daddy paid for the venue, so, like, it's basically a success.",
		"Yah, we're at St Andrews but we're SO grounded.", "It's Chekhov but in a hot tub, it's SO subversive.",
		"We did a devised piece about the cost-of-living crisis. It was SO relatable.", "Do they have a Waitrose here?" },
	leaflet = { "Darling, no, take one of OURS. It's Beckett, set in a ski chalet.",
		"Oh sweetie, we're IN a show. Here, have our leaflet. It's on a bit of reclaimed driftwood.",
		"Ha! Cute. Have you considered going to drama school? Daddy knows people." },
}

D.Ned = {
	ambient = { "Whit you lookin' at?", "It's ma cousin's bike, mate. He said a could.", "Gonnae no look at me like that.",
		"*rattles bike lock suspiciously*", "Got a lighter? ...Naw, no fur that." },
	leaflet = { "Whit's this? A voucher fur the bakery? Naw? Bin.", "Is it free? Is there free scran? Naw? Get it tae." },
	confront = { "POLIS! Leg it!", "Mon then! ...Actually naw. BYE.", "It's no even ma bike! Wait-" },
	caught = { "Awright awright, keep yer hair on! Here's yer bike!", "Gie's peace! Take it! It's got a flat anyway!",
		"Fine! FINE! It's a rubbish bike anyway!" },
	escaped = "The ned got away. The bike is now in Livingston.",
}

D.Piper = {
	ambient = { "♪ Scotland the Brave ♪", "♪ Scotland the Brave (again) ♪", "♪ Highland Cathedral ♪ ...then ♪ Scotland the Brave ♪",
		"♪ (the 312th Scotland the Brave of the day) ♪" },
	leaflet = { "*plays Scotland the Brave louder*", "*accepts leaflet, puts it in sporran, keeps playing*" },
	name = "The Hunter Square Piper",
}

D.Statue = {
	ambient = { "...", "...", "...(blinks)...", "..." },
	leaflet = { "...", "...(whispers) a fiver and I'll wink.", "...(does not move. Is clearly judging you.)" },
	name = "Living Statue (Silver)",
}

D.Busker = {
	ambient = { "♪ Today is gonna be the day... ♪", "♪ ...that they're gonna throw it back to you ♪", "♪ Wonderwall (17th time) ♪",
		"Any requests? (It'll be Wonderwall)" },
	leaflet = { "Cheers, I'll use it to write the chords to Wonderwall on.", "Can't stop mate, I'm mid-Wonderwall." },
	name = "Bloke Playing Wonderwall",
}

D.LostComic = {
	name = "Lost Comedian",
	found = { "Is it nine already? I've had... several... pints. Is this my venue? It's a bin.",
		"Oh thank god. I've written a whole new hour. It's about this bin." },
}

D.Gull = {
	"*A seagull has stolen a full fish supper*", "*A seagull is eyeing up a sausage roll*", "MA CHIPS!", "That gull's got a pasty the size of its head!",
}

D.Morag = {
	name = "Morag (Fringe HQ)",
	greet = { "Right, what are you wanting?", "Oh it's you. Grab a lanyard, grab a mission.", "Don't touch the printer. It's been jammed since 2019." },
	promote = { "Congratulations, you've been promoted. Here's a new lanyard. It's the same lanyard.",
		"Promoted! The pay is the same but you can now sigh louder in meetings.",
		"Well done. You're management now. Learn to say 'let's circle back'." },
}

-- The news ticker: The Daily Haar
D.News = {
	"BREAKING: Tourist stops dead in middle of the Royal Mile to look at phone; 27 locals delayed",
	"Pint prices hit £8.40. Experts say 'just go to the pub round the corner'. Pub round the corner: £8.60",
	"Bin collections enter day 9 of delays. Seagulls hold victory parade down the Mile",
	"Two-bed flat in Marchmont listed for £9,000 a week. 'It's got a view of a bin,' says owner",
	"Lothian Buses confirms the 35 will be diverted 'via Fife, for a bit'",
	"Local man walks entire Royal Mile without taking a single leaflet. Hailed as a hero",
	"Comedian receives five stars from blog run by their mum",
	"Weather update: August. Expect rain, sun, haar and a brief moment of hail. Before lunch",
	"Tattoo fireworks at 10:30pm: every dog in the city lodges formal complaint",
	"Australian comedian announces 15th consecutive 'final ever Edinburgh show'",
	"Survey: 94% of shows this year described as 'a bit like Fleabag'",
	"Man in full kilt outfit spotted on the Mile; confirmed to be from Ohio",
	"Resident asked 'is this where Harry Potter was written?' for 40th time; snaps, says 'yes, every cafe, all of them'",
	"Council confirms Cowgate smell is 'part of its historic charm'",
	"Gull steals entire fish supper from tourist; tourist thanks gull for 'authentic Scottish experience'",
	"North Bridge refurbishment now expected to finish 'before the heat death of the universe'",
	"Students sublet rooms for £900 a week, move into mates' cupboards",
	"Local woman takes 50 minutes to cross the High Street to get milk",
	"Leaflet litter now visible from space, says NASA",
	"Show called 'Hamlet But In A Hot Tub' sells out. Hot tub leaks into venue below",
	"Bagpiper at Hunter Square plays 'Scotland the Brave' for record 400th time today",
	"Edinburgh residents begin annual migration to Fife, Portugal and 'anywhere but here'",
	"Ghost tour guide admits 'honestly most of these closes just smell'",
	"Reviewer gives show three stars 'because I was cold'",
}

D.Weather = {
	rain = "WEATHER: It's August, so it's raining. Punters are getting grumpier.",
	haar = "WEATHER: The haar has rolled in off the Forth. You can't see the Tron. You can barely see your own feet.",
	sun = "WEATHER: Brief sunshine! Locals have taken their tops off. Everyone's in a better mood. Enjoy it, it's going.",
	clear = "WEATHER: Back to the usual grey. Normal service resumed.",
}

D.SpecialAnnounce = {
	batman = "SIGHTING: Royal Mile Batman is slumped by the Mercat Cross. Approach with caution. Photos £2.",
	muscle = "SIGHTING: The Tank Top Titan is marching the Mile. Stay hydrated. Stay out of his way.",
	posh = "SIGHTING: A pack of posh students has been released onto the Mile. Do not make eye contact.",
	ned = "ALERT: Someone's trying to nick a bike on the Cowgate! Go and have a word.",
	gull = "ALERT: Seagull activity on the Mile. Guard your chips.",
}

D.Reviews = {
	"'Unmissable' – Euan's Blog",
	"'I laughed. Once.' – The Daily Haar",
	"'Better than the rain' – Edinburgh Bus Stop Weekly",
	"'A show!' – Someone's Mum",
	"'Genuinely good, annoyingly' – A Local",
	"'Like Fleabag, but in a cave' – FringeFanatic99",
	"'Five stars. Possibly six.' – A Real Newspaper",
}

function D.Pick<T>(list: { T }): T
	return list[math.random(1, #list)]
end

return D
