-- Shared map geometry. The map is a condensed Old Town:
--   Royal Mile (High Street) runs west→east along X at Y = 40.
--   The Cowgate runs parallel, 150 studs south and 40 studs lower, at Y = 0.
--   Connections (west→east): Hunter Square + Blair Street, South Bridge (with the
--   Bridge Steps down to the Cowgate), and Niddry Street.

local L = {}

L.MILE_Y = 40
L.MILE_N = 30 -- north building line; the Mile spans Z -18..30 (wider and more open than the closes and the Cowgate)
L.X_MIN = -340
L.X_MAX = 300

L.COW_Y = 0
L.COW_Z0 = -160 -- Cowgate spans Z -160..-140
L.COW_Z1 = -140

L.HUNTER = { x0 = -10, x1 = 28, z0 = -62, z1 = -18 }
L.BLAIR = { x0 = -2, x1 = 14, zTop = -62, zBottom = -140 }
L.BRIDGE = { x0 = 30, x1 = 62, zEnd = -260 }
L.NIDDRY = { x0 = 112, x1 = 126, zTop = -18, zBottom = -140 }
L.STEPS = { xTop = 62, xBottom = 142, z0 = -174, z1 = -162 }
L.PARLIAMENT_SQ = { x0 = -300, x1 = -220 } -- St Giles sits back from the street here
L.TRON = { x0 = -46, x1 = -10 }
L.HQ = { x0 = -112, x1 = -56 }

-- Rectangles NPCs wander inside
L.Zones = {
	mile = { x0 = -320, x1 = 280, z0 = -12, z1 = 24, y = 40 },
	cowgate = { x0 = -320, x1 = 280, z0 = -157, z1 = -143, y = 0 },
	hunter = { x0 = -6, x1 = 24, z0 = -56, z1 = -24, y = 40 },
}

-- Venues: which street frontage, X range
L.Venues = {
	disassembly = { side = "mile_north", x0 = -275, x1 = -225 },
	wheezing_horse = { side = "mile_north", x0 = 150, x1 = 180 },
	banshee_corridor = { side = "cow_north", x0 = 130, x1 = 160 },
	damp_caves = { side = "cow_south", x0 = 150, x1 = 196 },
	overbelly = { side = "cow_south", x0 = -130, x1 = -66 },
	pleasantish = { side = "cow_south", x0 = 214, x1 = 276 },
}

L.Spawn = Vector3.new(-84, 41, 16)
L.MissionBoard = Vector3.new(-92, 40, 27)
L.LeafletCrates = {
	Vector3.new(-70, 40, 27),
	Vector3.new(100, 0, -142.2),
}
L.MercatCross = Vector3.new(-226, 40, -26)
L.BatmanSpot = Vector3.new(-214, 40, -10)
L.PiperSpot = Vector3.new(8, 40, -36)
L.StatueSpot = Vector3.new(-160, 40, 25)
L.BuskerSpot = Vector3.new(202, 41.5, 27)
L.BikeSpots = {
	Vector3.new(-40, 0, -143),
	Vector3.new(-200, 0, -157),
	Vector3.new(230, 0, -143),
}

-- Homescreen camera flight
L.CameraPath = {
	CFrame.lookAt(Vector3.new(-330, 75, 6), Vector3.new(0, 45, 6)),
	CFrame.lookAt(Vector3.new(-120, 60, 2), Vector3.new(60, 45, -14)),
	CFrame.lookAt(Vector3.new(20, 70, -60), Vector3.new(46, 20, -160)),
	CFrame.lookAt(Vector3.new(90, 30, -150), Vector3.new(-120, 15, -150)),
}

function L.RandomInZone(zoneName: string): Vector3
	local z = L.Zones[zoneName]
	return Vector3.new(z.x0 + math.random() * (z.x1 - z.x0), z.y + 3, z.z0 + math.random() * (z.z1 - z.z0))
end

function L.ZoneOf(pos: Vector3): string?
	for name, z in L.Zones do
		if pos.X >= z.x0 - 6 and pos.X <= z.x1 + 6 and pos.Z >= z.z0 - 6 and pos.Z <= z.z1 + 6 and math.abs(pos.Y - (z.y + 3)) < 12 then
			return name
		end
	end
	return nil
end

return L
