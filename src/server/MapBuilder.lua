-- Procedurally builds a condensed Edinburgh Old Town at server start:
-- Royal Mile (High Street), the Cowgate, Hunter Square + Blair Street,
-- South Bridge (arching over the Cowgate) with the Bridge Steps, Niddry Street,
-- St Giles', the Tron Kirk, the Mercat Cross, Fringe HQ and the venues.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local L = require(Shared:WaitForChild("Layout"))
local Config = require(Shared:WaitForChild("Config"))

local MapBuilder = {}
MapBuilder.Refs = { venueDoors = {}, marquees = {}, crates = {}, bikeLamps = {} }

local rng = Random.new(1947) -- the year the Fringe started; fixed seed = same city every time

local MAT = Enum.Material
local STONE = {
	-- Old Town sandstone: soft honey-browns, weathered and soot-darkened in places (not Aberdeen granite)
	Color3.fromRGB(150, 122, 96), Color3.fromRGB(138, 112, 88), Color3.fromRGB(162, 134, 104),
	Color3.fromRGB(126, 102, 82), Color3.fromRGB(172, 146, 114), Color3.fromRGB(118, 96, 78),
	Color3.fromRGB(144, 118, 92), Color3.fromRGB(110, 90, 74),
}
local SHOP_COLORS = {
	Color3.fromRGB(32, 66, 48), Color3.fromRGB(110, 30, 36), Color3.fromRGB(28, 38, 72), Color3.fromRGB(24, 24, 26),
	Color3.fromRGB(176, 130, 40), Color3.fromRGB(30, 90, 90), Color3.fromRGB(80, 40, 80), Color3.fromRGB(60, 30, 20),
}
local SLATE = Color3.fromRGB(64, 60, 62)
local GLASS = Color3.fromRGB(38, 46, 56)
local CREAM = Color3.fromRGB(236, 228, 210)

local MILE_SHOPS = {
	"TARTAN TAT", "WHISKY £££", "CASHMERE (ISH)", "FUDGE", "KILTS 4 HIRE", "GHOST TOURS", "MAGNETS & THAT", "SHORTBREAD",
	"WIZARD SHOP (UNOFFICIAL)", "HAGGIS TOASTIES", "TARTAN TAT 2", "TARTAN TAT 3: THE RECKONING", "BAGPIPE OUTLET",
	"TABLET", "ANOTHER WHISKY SHOP", "COFFEE £5.80", "CLOSED (FLAT ON AIRBNB)", "SCOTTISH GIFTS", "TOFFEE", "TEA TOWELS",
}
local COW_SHOPS = {
	"KEBABS", "CLUB DAMP", "THE STICKY SNUG", "24HR FRIED", "NITE CLUB", "HOSTEL £120/NIGHT", "KARAOKE", "CHIPPY",
	"BAR", "ANOTHER BAR", "THE SUNK PUB", "LATE LICENCE", "SHOTS £2",
}
local SIDE_SHOPS = { "PHONE CASES", "BOOKIES", "CHARITY SHOP", "NOODLES", "PRINT SHOP", "FLATS TO LET (NOT FOR YOU)", "LAUNDRETTE" }
local CLOSES = {
	"ADVOCATE'S CLOSE", "ANCHOR CLOSE", "FLESHMARKET CLOSE", "OLD FISHMARKET CLOSE", "BELL'S WYND", "WORLD'S END CLOSE",
	"STEVENLAW'S CLOSE", "BAKEHOUSE CLOSE", "TOO CLOSE", "BLACKFRIARS CLOSE",
}

local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

local root: Folder
local folders = {}

local function folder(name: string): Folder
	if folders[name] then
		return folders[name]
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = root
	folders[name] = f
	return f
end

type PartProps = {
	Size: Vector3,
	CFrame: CFrame?,
	Position: Vector3?,
	Color: Color3?,
	Material: Enum.Material?,
	Transparency: number?,
	CanCollide: boolean?,
	Shape: Enum.PartType?,
	Name: string?,
	Parent: Instance?,
	CastShadow: boolean?,
	Reflectance: number?,
}

local function part(p: PartProps): Part
	local inst = Instance.new("Part")
	inst.Anchored = true
	inst.TopSurface = Enum.SurfaceType.Smooth
	inst.BottomSurface = Enum.SurfaceType.Smooth
	if p.Shape then
		inst.Shape = p.Shape
	end
	inst.Size = p.Size
	inst.CFrame = p.CFrame or CFrame.new(p.Position or Vector3.zero)
	inst.Color = p.Color or Color3.fromRGB(120, 120, 120)
	inst.Material = p.Material or MAT.SmoothPlastic
	inst.Transparency = p.Transparency or 0
	inst.Reflectance = p.Reflectance or 0
	if p.CanCollide == false then
		inst.CanCollide = false
		inst.CanQuery = false
		inst.CanTouch = false
	end
	if p.CastShadow == false then
		inst.CastShadow = false
	end
	inst.Name = p.Name or "Part"
	inst.Parent = p.Parent or folder("Misc")
	return inst
end

-- Axis-aligned box from two corners
local function box(x0, y0, z0, x1, y1, z1, color, material, parent, name)
	local a = Vector3.new(math.min(x0, x1), math.min(y0, y1), math.min(z0, z1))
	local b = Vector3.new(math.max(x0, x1), math.max(y0, y1), math.max(z0, z1))
	return part({
		Size = b - a,
		Position = (a + b) / 2,
		Color = color,
		Material = material,
		Parent = parent,
		Name = name,
	})
end

local function addText(target: BasePart, face: Enum.NormalId, text: string, opts)
	opts = opts or {}
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = opts.pps or 30
	sg.LightInfluence = opts.light or 0.6
	sg.Name = opts.name or "Sign"
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = opts.font or Enum.Font.Garamond
	label.TextColor3 = opts.color or CREAM
	label.TextStrokeTransparency = opts.stroke or 1
	label.Parent = sg
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.PaddingTop = UDim.new(0.08, 0)
	pad.PaddingBottom = UDim.new(0.08, 0)
	pad.Parent = label
	sg.Parent = target
	return label
end

-- A slab whose top surface runs from a to b (used for sloped streets and steps)
local function ramp(a: Vector3, b: Vector3, width: number, thickness: number, color, material, parent, name)
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -thickness / 2, 0)
	return part({
		Size = Vector3.new(width, thickness, len + 1),
		CFrame = cf,
		Color = color,
		Material = material,
		Parent = parent,
		Name = name or "Ramp",
	})
end

---------------------------------------------------------------------------
-- Buildings
---------------------------------------------------------------------------
type BuildingOpts = {
	pos: Vector3, -- centre of the facade at ground level
	normal: Vector3, -- direction the facade faces (towards the street)
	width: number,
	depth: number,
	height: number,
	parent: Instance?,
	shop: string?,
	shopColor: Color3?,
	close: string?,
	gable: boolean?,
	color: Color3?,
	backWindows: boolean?,
	noRoof: boolean?,
	windowStart: number?,
}

local function windowGrid(at, w, h, startY, zSign, parent, litChance)
	local cols = math.max(1, math.floor((w - 3) / 6.5))
	local spacing = w / cols
	local y = startY
	while y + 8 <= h - 1 do
		for i = 1, cols do
			local x = -w / 2 + spacing * (i - 0.5)
			local lit = rng:NextNumber() < litChance
			part({
				Size = Vector3.new(3.6, 5.8, 0.2),
				CFrame = at(x, y + 4.4, zSign * 0.06),
				Color = CREAM,
				Parent = parent,
				Name = "Frame",
				CastShadow = false,
			})
			part({
				Size = Vector3.new(3, 5.2, 0.4),
				CFrame = at(x, y + 4.4, zSign * 0.2),
				Color = lit and Color3.fromRGB(255, 214, 140) or GLASS,
				Material = lit and MAT.Neon or MAT.Glass,
				Reflectance = lit and 0 or 0.15,
				Parent = parent,
				Name = "Window",
				CastShadow = false,
			})
		end
		-- string course
		part({
			Size = Vector3.new(w + 0.3, 0.5, 0.5),
			CFrame = at(0, y + 0.1, zSign * 0.2),
			Color = Color3.fromRGB(150, 140, 124),
			Material = MAT.Slate,
			Parent = parent,
			Name = "Course",
		})
		y += 9
	end
end

local function building(o: BuildingOpts)
	local parent = o.parent or folder("Buildings")
	local model = Instance.new("Model")
	model.Name = o.shop or "Tenement"
	model.Parent = parent

	local cf = CFrame.lookAt(o.pos, o.pos + o.normal)
	local function at(x, y, z)
		return cf * CFrame.new(x, y, z)
	end
	local w, h, d = o.width, o.height, o.depth
	local color = o.color or pick(STONE)

	part({
		Size = Vector3.new(w, h, d),
		CFrame = at(0, h / 2, d / 2),
		Color = color,
		Material = rng:NextNumber() < 0.6 and MAT.Sandstone or MAT.Slate,
		Parent = model,
		Name = "Body",
	})
	-- cornice
	part({
		Size = Vector3.new(w + 0.6, 1, 1.4),
		CFrame = at(0, h - 0.5, -0.3),
		Color = color:Lerp(Color3.new(1, 1, 1), 0.12),
		Material = MAT.Slate,
		Parent = model,
		Name = "Cornice",
	})

	local groundTop = 0
	if o.shop then
		groundTop = 10
		local sc = o.shopColor or pick(SHOP_COLORS)
		part({ Size = Vector3.new(w - 1, 9, 0.6), CFrame = at(0, 4.5, -0.3), Color = sc, Material = MAT.Wood, Parent = model, Name = "Shopfront" })
		part({
			Size = Vector3.new(math.max(2, w - 8), 5, 0.3),
			CFrame = at(-1.5, 4, -0.7),
			Color = Color3.fromRGB(70, 90, 100),
			Material = MAT.Glass,
			Transparency = 0.2,
			Reflectance = 0.2,
			Parent = model,
			Name = "Display",
		})
		part({ Size = Vector3.new(3, 6.6, 0.3), CFrame = at(w / 2 - 3, 3.3, -0.7), Color = sc:Lerp(Color3.new(0, 0, 0), 0.5), Parent = model, Name = "Door" })
		local fascia = part({
			Size = Vector3.new(w - 1.2, 2, 0.4),
			CFrame = at(0, 8.2, -0.8),
			Color = sc:Lerp(Color3.new(0, 0, 0), 0.25),
			Material = MAT.Wood,
			Parent = model,
			Name = "Fascia",
		})
		addText(fascia, Enum.NormalId.Front, o.shop, { color = Color3.fromRGB(240, 210, 130) })
	else
		groundTop = 9
		part({ Size = Vector3.new(3.2, 6.8, 0.3), CFrame = at(-w / 4, 3.4, -0.1), Color = Color3.fromRGB(40, 34, 30), Material = MAT.Wood, Parent = model, Name = "Door" })
	end
	if o.close then
		part({ Size = Vector3.new(4.5, 8, 0.3), CFrame = at(w / 2 - 3, 4, -0.95), Color = Color3.fromRGB(14, 12, 12), Parent = model, Name = "Close" })
		local plaque = part({ Size = Vector3.new(6, 1.2, 0.2), CFrame = at(w / 2 - 3, 8.8, -1), Color = Color3.fromRGB(20, 20, 20), Parent = model, Name = "ClosePlaque" })
		addText(plaque, Enum.NormalId.Front, o.close, { font = Enum.Font.SourceSansBold, color = Color3.fromRGB(255, 255, 255) })
	end

	local litChance = 0.12
	windowGrid(at, w, h, o.windowStart or groundTop, -1, model, litChance)
	if o.backWindows then
		local function atBack(x, y, z)
			return cf * CFrame.new(0, 0, d) * CFrame.Angles(0, math.pi, 0) * CFrame.new(x, y, z)
		end
		windowGrid(atBack, w, h, o.windowStart or 9, -1, model, litChance)
	end

	if o.noRoof then
		return model
	end

	if o.gable then
		-- Crow-stepped gable facing the street
		local steps = 4
		for i = 0, steps - 1 do
			local sw = w * (1 - i * 0.2)
			part({
				Size = Vector3.new(sw, 2.8, d - 0.2),
				CFrame = at(0, h + 1.4 + i * 2.8, d / 2),
				Color = color,
				Material = MAT.Slate,
				Parent = model,
				Name = "CrowStep",
			})
		end
		part({
			Size = Vector3.new(w * 0.2 + 0.6, 0.6, d),
			CFrame = at(0, h + steps * 2.8 + 0.3, d / 2),
			Color = SLATE,
			Material = MAT.Slate,
			Parent = model,
			Name = "Cap",
		})
	else
		-- Attic storey in slate with dormers and chimney stacks
		part({
			Size = Vector3.new(w - 0.4, 6, d - 4),
			CFrame = at(0, h + 3, d / 2),
			Color = SLATE,
			Material = MAT.Slate,
			Parent = model,
			Name = "Attic",
		})
		local dormers = math.max(1, math.floor(w / 10))
		for i = 1, dormers do
			local x = -w / 2 + (w / dormers) * (i - 0.5)
			part({ Size = Vector3.new(3.6, 4, 2), CFrame = at(x, h + 2.4, 2.2), Color = CREAM, Parent = model, Name = "Dormer" })
			part({ Size = Vector3.new(2.6, 2.8, 0.3), CFrame = at(x, h + 2.4, 1.1), Color = GLASS, Material = MAT.Glass, Parent = model, Name = "DormerGlass" })
		end
		for _, sx in { -1, 1 } do
			if rng:NextNumber() < 0.8 then
				part({
					Size = Vector3.new(3, 6, 2.2),
					CFrame = at(sx * (w / 2 - 2.5), h + 9, d / 2),
					Color = color,
					Material = MAT.Brick,
					Parent = model,
					Name = "Chimney",
				})
				for k = -1, 1 do
					part({
						Size = Vector3.new(1.2, 0.6, 0.6),
						Shape = Enum.PartType.Cylinder,
						CFrame = at(sx * (w / 2 - 2.5) + k * 0.8, h + 12.5, d / 2) * CFrame.Angles(0, 0, math.pi / 2),
						Color = Color3.fromRGB(176, 96, 64),
						Material = MAT.Brick,
						Parent = model,
						Name = "Pot",
					})
				end
			end
		end
	end
	return model
end

type RowSpec = {
	axis: string, -- "x" or "z": the axis the row runs along
	fixed: number,
	from: number,
	to: number,
	normal: Vector3,
	baseY: number,
	depth: number,
	hMin: number,
	hMax: number,
	shops: { string }?,
	shopChance: number?,
	closeChance: number?,
	reserved: { { number } }?,
	parent: Instance?,
	backWindows: boolean?,
	windowStart: number?,
}

local function row(s: RowSpec)
	local reserved = s.reserved or {}
	local cursor = s.from
	while cursor < s.to - 3 do
		local blockedEnd = nil
		for _, r in reserved do
			if cursor >= r[1] and cursor < r[2] then
				blockedEnd = r[2]
			end
		end
		if blockedEnd then
			cursor = blockedEnd
			continue
		end
		local limit = s.to
		for _, r in reserved do
			if r[1] >= cursor and r[1] < limit then
				limit = r[1]
			end
		end
		local nextEdge = cursor + rng:NextInteger(18, 30)
		if nextEdge > limit or limit - nextEdge < 10 then
			nextEdge = limit
		end
		local width = nextEdge - cursor
		if width >= 4 then
			local mid = (cursor + nextEdge) / 2
			local pos = if s.axis == "x" then Vector3.new(mid, s.baseY, s.fixed) else Vector3.new(s.fixed, s.baseY, mid)
			local hasShop = s.shops ~= nil and rng:NextNumber() < (s.shopChance or 0.75) and width >= 10
			building({
				pos = pos,
				normal = s.normal,
				width = width,
				depth = s.depth,
				height = rng:NextInteger(s.hMin, s.hMax),
				parent = s.parent,
				shop = if hasShop and s.shops then pick(s.shops) else nil,
				close = if width >= 14 and rng:NextNumber() < (s.closeChance or 0) then pick(CLOSES) else nil,
				gable = rng:NextNumber() < 0.3,
				backWindows = s.backWindows,
				windowStart = s.windowStart,
			})
		end
		cursor = nextEdge
	end
end

---------------------------------------------------------------------------
-- Street furniture
---------------------------------------------------------------------------
local BANNER_COLORS = { Color3.fromRGB(230, 30, 120), Color3.fromRGB(255, 200, 40), Color3.fromRGB(120, 50, 200), Color3.fromRGB(30, 190, 200) }

local function lamppost(pos: Vector3, banner: boolean?)
	local f = folder("Lamps")
	local poleColor = Color3.fromRGB(28, 34, 30)
	part({ Size = Vector3.new(1.6, 0.8, 1.6), Position = pos + Vector3.new(0, 0.4, 0), Color = poleColor, Material = MAT.Metal, Parent = f, Name = "LampBase" })
	part({
		Size = Vector3.new(13, 0.6, 0.6),
		Shape = Enum.PartType.Cylinder,
		CFrame = CFrame.new(pos + Vector3.new(0, 6.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = poleColor,
		Material = MAT.Metal,
		Parent = f,
		Name = "LampPole",
	})
	local lantern = part({
		Size = Vector3.new(1.6, 2, 1.6),
		Position = pos + Vector3.new(0, 13.6, 0),
		Color = Color3.fromRGB(255, 220, 150),
		Material = MAT.Neon,
		Parent = f,
		Name = "Lantern",
		CastShadow = false,
	})
	part({ Size = Vector3.new(2.2, 0.5, 2.2), Position = pos + Vector3.new(0, 14.8, 0), Color = poleColor, Material = MAT.Metal, Parent = f, Name = "LampCap" })
	local light = Instance.new("PointLight")
	light.Range = 18
	light.Brightness = 1.2
	light.Color = Color3.fromRGB(255, 200, 140)
	light.Shadows = false
	light.Parent = lantern
	if banner then
		local c = pick(BANNER_COLORS)
		local b = part({ Size = Vector3.new(0.2, 4.5, 2.2), Position = pos + Vector3.new(0, 9, 1.4), Color = c, Material = MAT.Fabric, Parent = f, Name = "Banner", CanCollide = false })
		addText(b, Enum.NormalId.Right, "FRINGE", { font = Enum.Font.LuckiestGuy, color = Color3.new(1, 1, 1), pps = 20 })
		addText(b, Enum.NormalId.Left, "FRINGE", { font = Enum.Font.LuckiestGuy, color = Color3.new(1, 1, 1), pps = 20 })
	end
	return lantern
end

local function overflowingBin(pos: Vector3)
	local f = folder("Bins")
	part({ Size = Vector3.new(2.6, 4, 2.6), Position = pos + Vector3.new(0, 2, 0), Color = Color3.fromRGB(30, 80, 40), Material = MAT.Plastic, Parent = f, Name = "Bin" })
	part({ Size = Vector3.new(2.8, 0.4, 2.8), CFrame = CFrame.new(pos + Vector3.new(0, 4.6, 0.4)) * CFrame.Angles(math.rad(-25), 0, 0), Color = Color3.fromRGB(24, 66, 34), Parent = f, Name = "Lid" })
	for i = 1, rng:NextInteger(3, 6) do
		local s = rng:NextNumber(1.6, 2.6)
		local bag = part({
			Size = Vector3.new(s, s * 0.8, s),
			CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-2.8, 2.8), s * 0.4, rng:NextNumber(-2.8, 2.8))) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
			Color = Color3.fromRGB(18, 18, 20),
			Material = MAT.Plastic,
			Parent = f,
			Name = "BinBag",
			CanCollide = false,
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = bag
		if i == 1 then
			local stack = bag:Clone()
			stack.CFrame = bag.CFrame + Vector3.new(0, s * 0.6, 0)
			stack.Parent = f
		end
	end
end

local LITTER_COLORS = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 120, 180), Color3.fromRGB(255, 230, 90), Color3.fromRGB(120, 220, 255), Color3.fromRGB(180, 255, 150) }
local function scatterLitter(zone, count, y)
	local f = folder("Litter")
	for _ = 1, count do
		part({
			Size = Vector3.new(1.1, 0.06, 1.5),
			CFrame = CFrame.new(rng:NextNumber(zone.x0, zone.x1), y + 0.05, rng:NextNumber(zone.z0, zone.z1)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
			Color = pick(LITTER_COLORS),
			Parent = f,
			Name = "OldLeaflet",
			CanCollide = false,
			CastShadow = false,
		})
	end
end

local function barrier(a: Vector3, b: Vector3, signText: string?)
	local f = folder("Barriers")
	local len = (b - a).Magnitude
	local n = math.max(1, math.floor(len / 7))
	for i = 0, n - 1 do
		local p0 = a:Lerp(b, i / n)
		local p1 = a:Lerp(b, (i + 1) / n)
		local mid = (p0 + p1) / 2
		local cf = CFrame.lookAt(mid, p1)
		part({ Size = Vector3.new(0.3, 3.4, (p1 - p0).Magnitude - 0.4), CFrame = cf * CFrame.new(0, 1.9, 0), Color = Color3.fromRGB(190, 195, 200), Material = MAT.DiamondPlate, Parent = f, Name = "Barrier", Transparency = 0.1 })
		part({ Size = Vector3.new(2.2, 0.3, 0.4), CFrame = cf * CFrame.new(0, 0.15, (p1 - p0).Magnitude / 2 - 0.4), Color = Color3.fromRGB(150, 150, 150), Material = MAT.Metal, Parent = f, Name = "Foot" })
	end
	if signText then
		local mid = (a + b) / 2
		local cf = CFrame.lookAt(mid, b) * CFrame.Angles(0, math.pi / 2, 0)
		local sign = part({ Size = Vector3.new(12, 4, 0.3), CFrame = cf * CFrame.new(0, 6, 0), Color = Color3.fromRGB(255, 200, 0), Parent = f, Name = "RoadSign" })
		addText(sign, Enum.NormalId.Front, signText, { font = Enum.Font.SourceSansBold, color = Color3.fromRGB(20, 20, 20) })
		addText(sign, Enum.NormalId.Back, signText, { font = Enum.Font.SourceSansBold, color = Color3.fromRGB(20, 20, 20) })
		part({ Size = Vector3.new(0.4, 4, 0.4), CFrame = cf * CFrame.new(-4, 2, 0), Color = Color3.fromRGB(60, 60, 60), Parent = f, Name = "SignPost" })
		part({ Size = Vector3.new(0.4, 4, 0.4), CFrame = cf * CFrame.new(4, 2, 0), Color = Color3.fromRGB(60, 60, 60), Parent = f, Name = "SignPost" })
	end
end

local function invisibleWall(x0, y0, z0, x1, y1, z1)
	local p = box(x0, y0, z0, x1, y1, z1, Color3.new(1, 1, 1), MAT.SmoothPlastic, folder("Bounds"), "Bound")
	p.Transparency = 1
	p.CastShadow = false
	return p
end

local function bunting(x: number, y: number, z0: number, z1: number)
	local f = folder("Bunting")
	local n = math.floor(math.abs(z1 - z0) / 2.2)
	for i = 0, n do
		local t = i / n
		local sag = math.sin(t * math.pi) * 3
		local pos = Vector3.new(x, y - sag, z0 + (z1 - z0) * t)
		local flag = part({
			Size = Vector3.new(0.1, 1.2, 1.2),
			CFrame = CFrame.new(pos) * CFrame.Angles(math.pi / 4, 0, 0),
			Color = pick(BANNER_COLORS),
			Material = MAT.Fabric,
			Parent = f,
			Name = "Flag",
			CanCollide = false,
			CastShadow = false,
		})
		flag.Size = Vector3.new(0.1, 1.1, 1.1)
	end
end

local function makePrompt(parentPart: BasePart, action: string, object: string, dist: number?)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object
	pp.KeyboardKeyCode = Enum.KeyCode.E
	pp.HoldDuration = 0
	pp.MaxActivationDistance = dist or 10
	pp.RequiresLineOfSight = false
	pp.Parent = parentPart
	return pp
end

---------------------------------------------------------------------------
-- Landmarks
---------------------------------------------------------------------------
local function octagon(center: Vector3, size: number, height: number, color, material, parent)
	part({ Size = Vector3.new(size, height, size * 0.414), Position = center, Color = color, Material = material, Parent = parent, Name = "Oct" })
	part({ Size = Vector3.new(size * 0.414, height, size), Position = center, Color = color, Material = material, Parent = parent, Name = "Oct" })
	part({ Size = Vector3.new(size, height, size * 0.414), CFrame = CFrame.new(center) * CFrame.Angles(0, math.pi / 4, 0), Color = color, Material = material, Parent = parent, Name = "Oct" })
	part({ Size = Vector3.new(size * 0.414, height, size), CFrame = CFrame.new(center) * CFrame.Angles(0, math.pi / 4, 0), Color = color, Material = material, Parent = parent, Name = "Oct" })
end

local function stGiles()
	local f = folder("StGiles")
	local stone = Color3.fromRGB(100, 80, 62)
	local y = L.MILE_Y
	-- Parliament Square paving
	box(L.PARLIAMENT_SQ.x0, y - 1, -18, L.PARLIAMENT_SQ.x1, y + 0.1, -52, Color3.fromRGB(136, 116, 96), MAT.Pavement, f, "ParliamentSquare")
	-- nave
	box(-300, y, -28, -244, y + 30, -50, stone, MAT.Slate, f, "Nave")
	box(-300, y + 30, -30, -244, y + 36, -48, SLATE, MAT.Slate, f, "NaveRoof")
	-- gothic windows on the street side
	for x = -294, -250, 8 do
		part({ Size = Vector3.new(3.4, 13, 0.4), Position = Vector3.new(x, y + 14, -27.9), Color = Color3.fromRGB(60, 70, 110), Material = MAT.Glass, Parent = f, Name = "GothicWindow" })
		part({ Size = Vector3.new(2.4, 2.4, 0.4), CFrame = CFrame.new(x, y + 20.5, -27.9) * CFrame.Angles(0, 0, math.pi / 4), Color = Color3.fromRGB(60, 70, 110), Material = MAT.Glass, Parent = f, Name = "GothicArch" })
		part({ Size = Vector3.new(1.2, 4, 1.6), Position = Vector3.new(x + 4, y + 32, -28.4), Color = stone, Material = MAT.Slate, Parent = f, Name = "Pinnacle" })
	end
	-- central tower and the famous crown spire
	local tx, tz = -262, -39
	box(tx - 7, y, tz - 7, tx + 7, y + 58, tz + 7, stone, MAT.Slate, f, "Tower")
	box(tx - 7.6, y + 58, tz - 7.6, tx + 7.6, y + 60, tz + 7.6, stone:Lerp(Color3.new(1, 1, 1), 0.1), MAT.Slate, f, "TowerParapet")
	local apex = Vector3.new(tx, y + 76, tz)
	for _, c in { Vector3.new(-6.5, 0, -6.5), Vector3.new(6.5, 0, -6.5), Vector3.new(-6.5, 0, 6.5), Vector3.new(6.5, 0, 6.5) } do
		local base = Vector3.new(tx, y + 60, tz) + c
		part({ Size = Vector3.new(1, 7, 1), Position = base + Vector3.new(0, 3.5, 0), Color = stone, Material = MAT.Slate, Parent = f, Name = "CornerPinnacle" })
		local mid = (base + apex) / 2 + Vector3.new(0, 3, 0)
		ramp(base, mid, 1.2, 1.2, stone, MAT.Slate, f, "CrownRib")
		ramp(mid, apex, 1.2, 1.2, stone, MAT.Slate, f, "CrownRib")
	end
	for _, c in { Vector3.new(0, 0, -6.5), Vector3.new(0, 0, 6.5), Vector3.new(-6.5, 0, 0), Vector3.new(6.5, 0, 0) } do
		local base = Vector3.new(tx, y + 60, tz) + c
		local mid = (base + apex) / 2 + Vector3.new(0, 3, 0)
		ramp(base, mid, 1, 1, stone, MAT.Slate, f, "CrownRib")
		ramp(mid, apex, 1, 1, stone, MAT.Slate, f, "CrownRib")
	end
	part({ Size = Vector3.new(1.2, 10, 1.2), Position = apex + Vector3.new(0, 5, 0), Color = stone, Material = MAT.Slate, Parent = f, Name = "Spirelet" })
	part({ Size = Vector3.new(0.4, 2, 1.2), Position = apex + Vector3.new(0, 10.5, 0), Color = Color3.fromRGB(200, 160, 50), Material = MAT.Metal, Parent = f, Name = "Weathervane" })

	-- Mercat Cross
	local mc = L.MercatCross
	octagon(mc + Vector3.new(0, 2, 0), 10, 4, Color3.fromRGB(140, 130, 116), MAT.Slate, f)
	octagon(mc + Vector3.new(0, 4.6, 0), 10.6, 1.2, Color3.fromRGB(160, 150, 130), MAT.Slate, f)
	part({ Size = Vector3.new(12, 1.4, 1.4), Shape = Enum.PartType.Cylinder, CFrame = CFrame.new(mc + Vector3.new(0, 11, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(150, 140, 124), Material = MAT.Slate, Parent = f, Name = "MercatColumn" })
	part({ Size = Vector3.new(1, 1.6, 2.2), Position = mc + Vector3.new(0, 17.8, 0), Color = Color3.fromRGB(235, 235, 230), Parent = f, Name = "Unicorn" })
	part({ Size = Vector3.new(0.2, 0.2, 1.2), CFrame = CFrame.new(mc + Vector3.new(0, 18.8, -1.4)) * CFrame.Angles(math.rad(35), 0, 0), Color = Color3.fromRGB(230, 200, 80), Parent = f, Name = "Horn" })
	-- heart of midlothian, for spitting on (locals do, tourists don't know why)
	local heart = part({ Size = Vector3.new(4, 0.12, 4), CFrame = CFrame.new(-250, y + 0.12, -22) * CFrame.Angles(0, math.pi / 4, 0), Color = Color3.fromRGB(150, 40, 40), Material = MAT.Cobblestone, Parent = f, Name = "HeartOfMidlothian", CanCollide = false })
	addText(heart, Enum.NormalId.Top, "♥", { font = Enum.Font.SourceSansBold, color = Color3.fromRGB(200, 60, 60) })
end

local function tronKirk()
	local f = folder("TronKirk")
	local stone = Color3.fromRGB(112, 88, 66)
	local y = L.MILE_Y
	local x0, x1 = L.TRON.x0, L.TRON.x1
	box(x0, y, -20, x1, y + 24, -50, stone, MAT.Slate, f, "Kirk")
	box(x0 + 1, y + 24, -21, x1 - 1, y + 28, -49, SLATE, MAT.Slate, f, "KirkRoof")
	local cx = (x0 + x1) / 2
	-- front with tall arched windows and a door
	for _, dx in { -10, 10 } do
		part({ Size = Vector3.new(3.4, 12, 0.4), Position = Vector3.new(cx + dx, y + 10, -19.9), Color = Color3.fromRGB(60, 70, 100), Material = MAT.Glass, Parent = f, Name = "TronWindow" })
	end
	part({ Size = Vector3.new(5, 8, 0.4), Position = Vector3.new(cx, y + 4, -19.9), Color = Color3.fromRGB(40, 30, 24), Material = MAT.Wood, Parent = f, Name = "TronDoor" })
	-- tower and spire
	box(cx - 5, y, -18.6, cx + 5, y + 44, -28.6, stone, MAT.Slate, f, "TronTower")
	local clock = part({ Size = Vector3.new(5, 5, 0.3), Position = Vector3.new(cx, y + 36, -18.4), Color = Color3.fromRGB(230, 230, 220), Parent = f, Name = "Clock" })
	addText(clock, Enum.NormalId.Back, "🕓", { font = Enum.Font.SourceSans, color = Color3.new(0, 0, 0) })
	local base = Vector3.new(cx, y + 44, -23.6)
	local size = 9
	local hh = 0
	for _ = 1, 6 do
		octagon(base + Vector3.new(0, hh + 2.5, 0), size, 5, stone, MAT.Slate, f)
		hh += 5
		size *= 0.78
	end
	part({ Size = Vector3.new(0.8, 14, 0.8), Position = base + Vector3.new(0, hh + 7, 0), Color = SLATE, Material = MAT.Slate, Parent = f, Name = "SpireNeedle" })
	local sign = part({ Size = Vector3.new(12, 2, 0.3), Position = Vector3.new(cx, y + 18, -19.8), Color = Color3.fromRGB(30, 30, 40), Parent = f, Name = "TronSign" })
	addText(sign, Enum.NormalId.Back, "THE TRON (NOW A MARKET, OBVIOUSLY)", { font = Enum.Font.Garamond })
end

local function fringeHQ()
	local f = folder("FringeHQ")
	local y = L.MILE_Y
	local x0, x1 = L.HQ.x0, L.HQ.x1
	local w = x1 - x0
	building({ pos = Vector3.new((x0 + x1) / 2, y, L.MILE_N), normal = Vector3.new(0, 0, -1), width = w, depth = 34, height = 46, parent = f, color = Color3.fromRGB(150, 118, 90), shop = "FRINGE HQ · BOX OFFICE", shopColor = Color3.fromRGB(200, 20, 90) })
	-- big vertical banners
	for _, dx in { -w / 2 + 4, w / 2 - 4 } do
		local b = part({ Size = Vector3.new(5, 24, 0.3), Position = Vector3.new((x0 + x1) / 2 + dx, y + 26, L.MILE_N - 0.7), Color = Color3.fromRGB(230, 20, 110), Material = MAT.Fabric, Parent = f, Name = "HQBanner" })
		addText(b, Enum.NormalId.Front, "F\nR\nI\nN\nG\nE", { font = Enum.Font.LuckiestGuy, color = Color3.new(1, 1, 1), pps = 12 })
	end
	local big = part({ Size = Vector3.new(30, 6, 0.4), Position = Vector3.new((x0 + x1) / 2, y + 14, L.MILE_N - 0.8), Color = Color3.fromRGB(255, 210, 40), Parent = f, Name = "HQSign" })
	addText(big, Enum.NormalId.Front, "FRINGE HQ", { font = Enum.Font.LuckiestGuy, color = Color3.fromRGB(30, 10, 40) })
	-- mission board
	local mb = L.MissionBoard
	part({ Size = Vector3.new(0.5, 6, 0.5), Position = mb + Vector3.new(-3, 3, 0), Color = Color3.fromRGB(40, 30, 20), Material = MAT.Wood, Parent = f, Name = "BoardLeg" })
	part({ Size = Vector3.new(0.5, 6, 0.5), Position = mb + Vector3.new(3, 3, 0), Color = Color3.fromRGB(40, 30, 20), Material = MAT.Wood, Parent = f, Name = "BoardLeg" })
	local board = part({ Size = Vector3.new(7, 4.5, 0.4), Position = mb + Vector3.new(0, 5, 0), Color = Color3.fromRGB(150, 100, 60), Material = MAT.Wood, Parent = f, Name = "MissionBoard" })
	addText(board, Enum.NormalId.Front, "MISSIONS &\nPROMOTIONS", { font = Enum.Font.LuckiestGuy, color = Color3.fromRGB(255, 240, 200), stroke = 0 })
	addText(board, Enum.NormalId.Back, "MISSIONS &\nPROMOTIONS", { font = Enum.Font.LuckiestGuy, color = Color3.fromRGB(255, 240, 200), stroke = 0 })
	for _ = 1, 6 do
		part({ Size = Vector3.new(1, 1.3, 0.1), CFrame = CFrame.new(mb + Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(3.5, 6.5), -0.25)) * CFrame.Angles(0, 0, rng:NextNumber(-0.3, 0.3)), Color = pick(LITTER_COLORS), Parent = f, Name = "Notice", CanCollide = false })
	end
	MapBuilder.Refs.missionBoard = board
	makePrompt(board, "Missions", "Fringe HQ", 12)
end

local function leafletCrate(pos: Vector3)
	local f = folder("Crates")
	local crate = part({ Size = Vector3.new(4, 3, 3), Position = pos + Vector3.new(0, 1.5, 0), Color = Color3.fromRGB(160, 120, 70), Material = MAT.WoodPlanks, Parent = f, Name = "LeafletCrate" })
	for i = 1, 5 do
		part({ Size = Vector3.new(1.4, 0.5, 2), CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-1.2, 1.2), 3.1 + i * 0.12, rng:NextNumber(-0.6, 0.6))) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0), Color = pick(LITTER_COLORS), Parent = f, Name = "LeafletStack" })
	end
	local label = part({ Size = Vector3.new(4, 1.2, 0.1), Position = pos + Vector3.new(0, 1.8, -1.56), Color = Color3.fromRGB(30, 20, 10), Parent = f, Name = "CrateLabel" })
	addText(label, Enum.NormalId.Front, "LEAFLETS (FREE)", { font = Enum.Font.SourceSansBold })
	makePrompt(crate, "Grab leaflets", "Leaflet Crate", 9)
	table.insert(MapBuilder.Refs.crates, crate)
end

local SIDE_INFO = {
	mile_north = { fixed = L.MILE_N, normal = Vector3.new(0, 0, -1), baseY = 40, depth = 34 },
	mile_south = { fixed = -18, normal = Vector3.new(0, 0, 1), baseY = 40, depth = 32 },
	cow_north = { fixed = -140, normal = Vector3.new(0, 0, -1), baseY = 0, depth = 30 },
	cow_south = { fixed = -160, normal = Vector3.new(0, 0, 1), baseY = 0, depth = 40 },
}

local function upsideDownSheep(top: Vector3)
	local f = folder("Venues")
	local purple = Color3.fromRGB(130, 40, 190)
	local body = top + Vector3.new(0, 7, 0)
	part({ Size = Vector3.new(18, 9, 10), Position = body, Color = purple, Material = MAT.Fabric, Parent = f, Name = "SheepBody" })
	for _, dx in { -6, 6 } do
		for _, dz in { -3, 3 } do
			part({ Size = Vector3.new(2, 8, 2), Position = body + Vector3.new(dx, 8, dz), Color = Color3.fromRGB(40, 20, 50), Parent = f, Name = "SheepLeg" })
		end
	end
	part({ Size = Vector3.new(6, 6, 6), Position = body + Vector3.new(11, -2, 0), Color = Color3.fromRGB(50, 25, 70), Parent = f, Name = "SheepHead" })
	part({ Size = Vector3.new(1, 1, 1), Position = body + Vector3.new(14, -2, -1.6), Color = Color3.new(1, 1, 1), Material = MAT.Neon, Parent = f, Name = "SheepEye" })
	part({ Size = Vector3.new(1, 1, 1), Position = body + Vector3.new(14, -2, 1.6), Color = Color3.new(1, 1, 1), Material = MAT.Neon, Parent = f, Name = "SheepEye" })
end

local function venue(id: string)
	local meta = Config.GetVenue(id)
	local spot = L.Venues[id]
	local side = SIDE_INFO[spot.side]
	local f = folder("Venues")
	local w = spot.x1 - spot.x0
	local cx = (spot.x0 + spot.x1) / 2
	local pos = Vector3.new(cx, side.baseY, side.fixed)
	local styles = {
		disassembly = { color = Color3.fromRGB(150, 140, 122), shopColor = Color3.fromRGB(30, 40, 80), h = 44 },
		wheezing_horse = { color = Color3.fromRGB(116, 92, 70), shopColor = Color3.fromRGB(20, 70, 40), h = 36 },
		banshee_corridor = { color = Color3.fromRGB(70, 64, 60), shopColor = Color3.fromRGB(120, 10, 20), h = 64 },
		damp_caves = { color = Color3.fromRGB(96, 76, 56), shopColor = Color3.fromRGB(50, 46, 40), h = 30 },
		overbelly = { color = Color3.fromRGB(106, 84, 66), shopColor = Color3.fromRGB(110, 30, 160), h = 28 },
		pleasantish = { color = Color3.fromRGB(120, 108, 90), shopColor = Color3.fromRGB(200, 90, 40), h = 26 },
	}
	local st = styles[id]
	building({ pos = pos, normal = side.normal, width = w, depth = side.depth, height = st.h, parent = f, color = st.color, shop = string.upper(meta.name), shopColor = st.shopColor })

	local cf = CFrame.lookAt(pos, pos + side.normal)
	-- glowing marquee above the shopfront (client fills in "NOW SHOWING")
	local marquee = part({ Size = Vector3.new(math.min(w - 4, 26), 3.2, 0.5), CFrame = cf * CFrame.new(0, 12.4, -1.1), Color = Color3.fromRGB(20, 12, 30), Parent = f, Name = "Marquee_" .. id })
	addText(marquee, Enum.NormalId.Front, "BOX OFFICE OPEN", { name = "Marquee", font = Enum.Font.LuckiestGuy, color = Color3.fromRGB(255, 220, 90), light = 0 })
	marquee:SetAttribute("VenueId", id)
	CollectionService:AddTag(marquee, "Marquee")
	MapBuilder.Refs.marquees[id] = marquee
	for i = -6, 6 do
		part({ Size = Vector3.new(0.5, 0.5, 0.3), CFrame = cf * CFrame.new(i * (math.min(w - 4, 26) / 13), 14.2, -1.2), Color = Color3.fromRGB(255, 230, 160), Material = MAT.Neon, Parent = f, Name = "Bulb", CastShadow = false })
	end
	-- the box office door (players interact here)
	local door = part({ Size = Vector3.new(5, 7, 1), CFrame = cf * CFrame.new(w / 2 - 3, 3.5, -0.4), Color = st.shopColor:Lerp(Color3.new(1, 1, 1), 0.2), Material = MAT.Neon, Parent = f, Name = "VenueDoor", Transparency = 0.4 })
	door.CanCollide = false
	door:SetAttribute("VenueId", id)
	CollectionService:AddTag(door, "VenueDoor")
	MapBuilder.Refs.venueDoors[id] = door
	makePrompt(door, "Box Office", meta.name, 10)
	-- tier stars plaque
	local plaque = part({ Size = Vector3.new(5, 1.2, 0.2), CFrame = cf * CFrame.new(w / 2 - 3, 7.8, -1), Color = Color3.fromRGB(20, 20, 20), Parent = f, Name = "TierPlaque" })
	addText(plaque, Enum.NormalId.Front, string.rep("★", meta.tier) .. " VENUE", { font = Enum.Font.SourceSansBold, color = Color3.fromRGB(255, 210, 60) })

	if id == "overbelly" then
		upsideDownSheep(pos + side.normal * -18 + Vector3.new(0, st.h + 6, 0))
	elseif id == "disassembly" then
		for i = 0, 3 do
			local x = -w / 2 + 8 + i * ((w - 16) / 3)
			part({ Size = Vector3.new(16, 2.2, 2.2), Shape = Enum.PartType.Cylinder, CFrame = cf * CFrame.new(x, 8, -3) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(225, 220, 205), Material = MAT.Marble, Parent = f, Name = "Column" })
		end
		part({ Size = Vector3.new(w - 8, 2, 5), CFrame = cf * CFrame.new(0, 17, -3), Color = Color3.fromRGB(225, 220, 205), Material = MAT.Marble, Parent = f, Name = "Entablature" })
	elseif id == "pleasantish" or id == "damp_caves" then
		for i = 0, 10 do
			local p = part({ Size = Vector3.new(0.6, 0.6, 0.6), CFrame = cf * CFrame.new(-w / 2 + 2 + i * ((w - 4) / 10), 16 + math.sin(i) * 0.6, -1.2), Color = Color3.fromRGB(255, 230, 170), Material = MAT.Neon, Parent = f, Name = "FairyLight", CastShadow = false, CanCollide = false })
			if i % 4 == 0 then
				local pl = Instance.new("PointLight")
				pl.Range = 10
				pl.Brightness = 0.8
				pl.Color = Color3.fromRGB(255, 190, 120)
				pl.Parent = p
			end
		end
	elseif id == "wheezing_horse" then
		local hs = part({ Size = Vector3.new(0.3, 3.4, 3.4), CFrame = cf * CFrame.new(-w / 2 + 2, 13, -2.4), Color = Color3.fromRGB(30, 60, 30), Material = MAT.Wood, Parent = f, Name = "PubSign" })
		addText(hs, Enum.NormalId.Left, "🐴💨", { font = Enum.Font.SourceSans })
		addText(hs, Enum.NormalId.Right, "🐴💨", { font = Enum.Font.SourceSans })
	end
end

local function streetSign(pos: Vector3, normal: Vector3, text: string)
	local sign = part({
		Size = Vector3.new(math.max(8, #text * 0.75), 1.8, 0.2),
		CFrame = CFrame.lookAt(pos, pos + normal),
		Color = Color3.fromRGB(250, 250, 248),
		Parent = folder("StreetSigns"),
		Name = "StreetSign",
	})
	addText(sign, Enum.NormalId.Front, text, { font = Enum.Font.SourceSansBold, color = Color3.fromRGB(10, 10, 10), light = 0.3 })
	return sign
end

local function signPost(pos: Vector3, normal: Vector3, text: string)
	part({ Size = Vector3.new(0.4, 8, 0.4), Position = pos + Vector3.new(0, 4, 0), Color = Color3.fromRGB(30, 30, 30), Material = MAT.Metal, Parent = folder("StreetSigns"), Name = "SignPost" })
	streetSign(pos + Vector3.new(0, 8.6, 0), normal, text)
end

---------------------------------------------------------------------------
-- Build everything
---------------------------------------------------------------------------
function MapBuilder.Build()
	root = Instance.new("Folder")
	root.Name = "OldTown"
	root.Parent = workspace

	local ground = folder("Ground")
	local MY = L.MILE_Y
	local MN = L.MILE_N
	local COBBLE = Color3.fromRGB(118, 104, 92)
	local PAVE = Color3.fromRGB(156, 142, 126)
	local ASPHALT = Color3.fromRGB(58, 54, 54)
	local HILL = Color3.fromRGB(112, 92, 76)

	-- The Royal Mile
	box(-460, 0, -18, 420, MY - 1, MN + 34, HILL, MAT.Slate, ground, "MileFoundation")
	box(-460, MY - 1, -12, 420, MY, MN - 6, COBBLE, MAT.Cobblestone, ground, "MileSetts")
	box(-460, MY - 1, MN - 6, 420, MY + 0.2, MN, PAVE, MAT.Pavement, ground, "MileNorthPavement")
	box(-460, MY - 1, -18, 420, MY + 0.2, -12, PAVE, MAT.Pavement, ground, "MileSouthPavement")

	-- Cowgate (and the low ground south of it)
	box(-460, -4, -280, 420, -1, -100, HILL, MAT.Slate, ground, "LowFoundation")
	box(-460, -1, -157, 420, 0, -143, ASPHALT, MAT.Asphalt, ground, "CowgateRoad")
	box(-460, -1, -143, 420, 0.2, -140, PAVE, MAT.Pavement, ground, "CowgateNorthPavement")
	box(-460, -1, -160, 420, 0.2, -157, PAVE, MAT.Pavement, ground, "CowgateSouthPavement")
	-- puddles (do not ask what's in them)
	for _ = 1, 14 do
		part({ Size = Vector3.new(rng:NextNumber(3, 7), 0.05, rng:NextNumber(2, 4)), Position = Vector3.new(rng:NextNumber(-320, 280), 0.03, rng:NextNumber(-156, -144)), Color = Color3.fromRGB(40, 50, 60), Material = MAT.Glass, Reflectance = 0.4, Transparency = 0.2, Parent = ground, Name = "Puddle", CanCollide = false })
	end

	-- The hill between the two streets (with gaps for Blair St and Niddry St)
	local function hill(x0, z0, x1, z1)
		box(x0, 0, z0, x1, MY, z1, HILL, MAT.Slate, ground, "Hill")
	end
	hill(-460, -18, L.BLAIR.x0 - 0.5, -139.5) -- west block
	hill(L.BLAIR.x0 - 0.5, -18, L.BLAIR.x1 + 0.5, L.HUNTER.z0) -- under Hunter Square
	hill(L.BLAIR.x1 + 0.5, -18, L.NIDDRY.x0 - 0.5, -139.5) -- bridge block
	hill(L.NIDDRY.x1 + 0.5, -18, 420, -139.5) -- east block
	-- Hunter Square paving
	box(L.HUNTER.x0, MY - 1, L.HUNTER.z1, L.HUNTER.x1, MY + 0.15, L.HUNTER.z0, Color3.fromRGB(156, 132, 106), MAT.Pavement, ground, "HunterSquare")

	-- Blair Street: steep setts from Hunter Square down to the Cowgate
	local bx = (L.BLAIR.x0 + L.BLAIR.x1) / 2
	ramp(Vector3.new(bx, MY, L.BLAIR.zTop), Vector3.new(bx, 0, L.BLAIR.zBottom), L.BLAIR.x1 - L.BLAIR.x0, 3, COBBLE, MAT.Cobblestone, ground, "BlairStreet")
	-- Niddry Street: steep and narrow, from the Mile down to the Cowgate
	local nx = (L.NIDDRY.x0 + L.NIDDRY.x1) / 2
	ramp(Vector3.new(nx, MY, L.NIDDRY.zTop), Vector3.new(nx, 0, L.NIDDRY.zBottom), L.NIDDRY.x1 - L.NIDDRY.x0, 3, COBBLE, MAT.Cobblestone, ground, "NiddryStreet")

	-- South Bridge: carries the road over the Cowgate on a great arch
	local B = L.BRIDGE
	box(B.x0, MY - 1, -18, B.x1, MY, B.zEnd, ASPHALT, MAT.Asphalt, ground, "SouthBridgeRoad")
	box(B.x0, 0, -160.5, B.x1, MY - 1, B.zEnd, HILL, MAT.Slate, ground, "BridgeSouthBank")
	box(B.x0, MY - 6, -139.5, B.x1, MY - 1, -160.5, Color3.fromRGB(116, 94, 72), MAT.Slate, ground, "BridgeDeck")
	for _, xFace in { B.x0 - 0.2, B.x1 + 0.2 } do
		-- arch ring over the Cowgate
		local segs = 12
		for i = 0, segs - 1 do
			local a0 = math.pi * i / segs
			local a1 = math.pi * (i + 1) / segs
			local p0 = Vector3.new(xFace, 24 + 10 * math.sin(a0), -150 + 10 * math.cos(a0))
			local p1 = Vector3.new(xFace, 24 + 10 * math.sin(a1), -150 + 10 * math.cos(a1))
			ramp(p0, p1, 1.4, 2.2, Color3.fromRGB(136, 112, 86), MAT.Slate, ground, "ArchRing")
		end
		box(xFace - 0.7, 0, -160.2, xFace + 0.7, 24, -158.6, Color3.fromRGB(126, 104, 80), MAT.Slate, ground, "ArchPier")
		box(xFace - 0.7, 0, -141.4, xFace + 0.7, 24, -139.8, Color3.fromRGB(126, 104, 80), MAT.Slate, ground, "ArchPier")
		box(xFace - 0.7, 24, -160.2, xFace + 0.7, 34, -156, Color3.fromRGB(126, 104, 80), MAT.Slate, ground, "Spandrel")
		box(xFace - 0.7, 24, -144, xFace + 0.7, 34, -139.8, Color3.fromRGB(126, 104, 80), MAT.Slate, ground, "Spandrel")
		-- parapet so you can lean over and look down at the Cowgate
		box(xFace - 0.7, MY, -139.5, xFace + 0.7, MY + 3.6, -162.5, Color3.fromRGB(136, 112, 86), MAT.Slate, ground, "Parapet")
	end
	lamppost(Vector3.new(46, 0, -150))

	-- The Bridge Steps: down from South Bridge to the Cowgate
	local S = L.STEPS
	local sz = (S.z0 + S.z1) / 2
	ramp(Vector3.new(S.xTop, MY, sz), Vector3.new(S.xBottom, 0.2, sz), S.z1 - S.z0, 2, Color3.fromRGB(126, 104, 82), MAT.Slate, ground, "BridgeStepsRamp")
	local nSteps = 40
	for i = 0, nSteps - 1 do
		local t = (i + 0.5) / nSteps
		local x = S.xTop + (S.xBottom - S.xTop) * t
		local y = MY * (1 - t)
		part({ Size = Vector3.new(2, 0.6, S.z1 - S.z0), Position = Vector3.new(x, y + 0.2, sz), Color = Color3.fromRGB(144, 122, 98), Material = MAT.Slate, Parent = ground, Name = "Step", CanCollide = false })
	end
	for i = 0, 7 do
		local xa = S.xTop + i * 10
		local hTop = MY * (1 - (i + 1) * 10 / (S.xBottom - S.xTop)) - 1
		if hTop > 0.5 then
			box(xa, 0, S.z0, xa + 10, hTop, S.z1, HILL, MAT.Slate, ground, "StepsSupport")
		end
	end
	-- parapet on the Cowgate side
	local parA = Vector3.new(S.xTop, MY + 2, S.z1 + 0.6)
	local parB = Vector3.new(S.xBottom - 8, 2 + MY * 8 / (S.xBottom - S.xTop), S.z1 + 0.6)
	ramp(parA, parB, 1, 4, Color3.fromRGB(136, 112, 86), MAT.Slate, ground, "StepsParapet")
	local stepSign = part({ Size = Vector3.new(10, 2, 0.3), Position = Vector3.new(S.xBottom - 2, 8, S.z1 + 0.2), Color = Color3.fromRGB(20, 40, 80), Parent = ground, Name = "StepsSign" })
	addText(stepSign, Enum.NormalId.Back, "↑ SOUTH BRIDGE (VIA 400 STEPS)", { font = Enum.Font.SourceSansBold })

	-- North Bridge stub (closed, naturally)
	local NB = MN - 18 -- shift for everything up North Bridge
	box(B.x0, MY - 1, MN, B.x1, MY, 64 + NB, ASPHALT, MAT.Asphalt, ground, "NorthBridgeStub")
	box(B.x0, 0, MN, B.x1, MY - 1, 64 + NB, HILL, MAT.Slate, ground, "NorthBridgeBase")
	barrier(Vector3.new(B.x0 + 1, MY, 56 + NB), Vector3.new(B.x1 - 1, MY, 56 + NB), "NORTH BRIDGE: REFURB (EST. 2031)")
	invisibleWall(B.x0, MY, 57 + NB, B.x1, MY + 30, 58 + NB)
	-- the big hotel with the clock tower at the far end of North Bridge (its clock famously runs 3 minutes fast)
	local hotel = building({ pos = Vector3.new(46, 0, 64 + NB), normal = Vector3.new(0, 0, -1), width = 60, depth = 40, height = 96, parent = folder("Landmarks"), color = Color3.fromRGB(132, 108, 88), windowStart = 44, noRoof = true })
	box(34, 96, 64 + NB, 58, 126, 86 + NB, Color3.fromRGB(132, 108, 88), MAT.Slate, hotel, "ClockTower")
	for i = 1, 4 do
		local w = 22 - i * 4
		box(46 - w / 2, 126 + (i - 1) * 4, 75 + NB - w / 2, 46 + w / 2, 130 + (i - 1) * 4, 75 + NB + w / 2, SLATE, MAT.Slate, hotel, "TowerCap")
	end
	local clockFace = part({ Size = Vector3.new(8, 8, 0.3), Position = Vector3.new(46, 114, 63.8 + NB), Color = CREAM, Parent = hotel, Name = "HotelClock" })
	addText(clockFace, Enum.NormalId.Front, "🕒\n(3 MINS FAST)", { font = Enum.Font.SourceSansBold, color = Color3.new(0, 0, 0) })

	---------------------------------------------------------------------
	-- Frontages
	---------------------------------------------------------------------
	local mileN = folder("MileNorth")
	local mileS = folder("MileSouth")
	local cowN = folder("CowgateNorth")
	local cowS = folder("CowgateSouth")
	local sides = folder("SideStreets")

	local vr = function(id)
		return { L.Venues[id].x0, L.Venues[id].x1 }
	end

	row({ axis = "x", fixed = MN, from = -400, to = 360, normal = Vector3.new(0, 0, -1), baseY = MY, depth = 34, hMin = 34, hMax = 62,
		shops = MILE_SHOPS, closeChance = 0.35, parent = mileN,
		reserved = { { L.HQ.x0, L.HQ.x1 }, vr("disassembly"), vr("wheezing_horse"), { B.x0, B.x1 } } })
	row({ axis = "x", fixed = -18, from = -400, to = 360, normal = Vector3.new(0, 0, 1), baseY = MY, depth = 32, hMin = 34, hMax = 62,
		shops = MILE_SHOPS, closeChance = 0.35, parent = mileS,
		reserved = { { L.PARLIAMENT_SQ.x0, L.PARLIAMENT_SQ.x1 }, { L.TRON.x0, L.TRON.x1 }, { L.HUNTER.x0, L.HUNTER.x1 }, { B.x0, B.x1 }, { L.NIDDRY.x0, L.NIDDRY.x1 } } })
	row({ axis = "x", fixed = -140, from = -400, to = 360, normal = Vector3.new(0, 0, -1), baseY = 0, depth = 30, hMin = 58, hMax = 92,
		shops = COW_SHOPS, shopChance = 0.6, parent = cowN,
		reserved = { { L.BLAIR.x0, B.x1 }, { L.NIDDRY.x0, L.NIDDRY.x1 }, vr("banshee_corridor") } })
	row({ axis = "x", fixed = -160, from = -400, to = 360, normal = Vector3.new(0, 0, 1), baseY = 0, depth = 40, hMin = 26, hMax = 50,
		shops = COW_SHOPS, shopChance = 0.6, parent = cowS,
		reserved = { { B.x0 - 20, S.xBottom }, vr("overbelly"), vr("damp_caves"), vr("pleasantish") } })

	-- Between Mile and Cowgate: walls of Blair St, South Bridge and Niddry St
	-- Blair Street west side
	row({ axis = "z", fixed = L.BLAIR.x0 - 0.3, from = -110, to = L.HUNTER.z0, normal = Vector3.new(1, 0, 0), baseY = 0, depth = 14, hMin = 74, hMax = 92, parent = sides, windowStart = 4 })
	-- block between Blair Street and South Bridge (windows both sides)
	row({ axis = "z", fixed = B.x0 - 0.3, from = -139.7, to = L.HUNTER.z0, normal = Vector3.new(1, 0, 0), baseY = MY, depth = B.x0 - L.BLAIR.x1 - 0.6, hMin = 38, hMax = 56,
		shops = SIDE_SHOPS, parent = sides, backWindows = true })
	-- South Bridge east side (north of the Cowgate)
	row({ axis = "z", fixed = B.x1 + 0.3, from = -108, to = -50, normal = Vector3.new(-1, 0, 0), baseY = MY, depth = 24, hMin = 30, hMax = 48, shops = SIDE_SHOPS, parent = sides })
	-- Niddry Street both sides
	row({ axis = "z", fixed = L.NIDDRY.x0 - 0.3, from = -108, to = -19, normal = Vector3.new(1, 0, 0), baseY = 0, depth = 22, hMin = 74, hMax = 92, parent = sides, windowStart = 4 })
	row({ axis = "z", fixed = L.NIDDRY.x1 + 0.3, from = -108, to = -19, normal = Vector3.new(-1, 0, 0), baseY = 0, depth = 30, hMin = 74, hMax = 92, parent = sides, windowStart = 4 })
	-- South Bridge, south of the Cowgate
	row({ axis = "z", fixed = B.x0 - 0.3, from = B.zEnd, to = -162, normal = Vector3.new(1, 0, 0), baseY = 0, depth = 30, hMin = 72, hMax = 90, shops = nil, parent = sides, windowStart = 44 })
	row({ axis = "z", fixed = B.x1 + 0.3, from = B.zEnd, to = S.z0 - 1, normal = Vector3.new(-1, 0, 0), baseY = 0, depth = 30, hMin = 72, hMax = 90, parent = sides, windowStart = 44 })
	-- low buildings facing the Bridge Steps
	row({ axis = "x", fixed = S.z0 - 0.5, from = B.x1 + 30.5, to = S.xBottom, normal = Vector3.new(0, 0, 1), baseY = 0, depth = 30, hMin = 22, hMax = 34, parent = sides })

	-- backland tenements filling the middle of the hill block (seen over the Tron and from Hunter Square)
	local back = folder("Backland")
	row({ axis = "x", fixed = -52.5, from = -400, to = L.BLAIR.x0 - 16.5, normal = Vector3.new(0, 0, 1), baseY = MY, depth = 55, hMin = 26, hMax = 46, parent = back })
	row({ axis = "x", fixed = -52.5, from = L.NIDDRY.x1 + 30.5, to = 360, normal = Vector3.new(0, 0, 1), baseY = MY, depth = 55, hMin = 26, hMax = 46, parent = back })

	-- distant hills for the skyline
	local far = folder("Skyline")
	-- The Castle on its rock, looming beyond the west end
	for _ = 1, 8 do
		local s = Vector3.new(rng:NextNumber(60, 120), rng:NextNumber(40, 90), rng:NextNumber(60, 120))
		part({ Size = s, CFrame = CFrame.new(-640 + rng:NextNumber(-60, 60), s.Y / 2 - 10, rng:NextNumber(-80, 80)) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 3), rng:NextNumber(-0.2, 0.2)), Color = Color3.fromRGB(58, 56, 54), Material = MAT.Rock, Parent = far, Name = "CastleRock" })
	end
	box(-700, 85, -60, -590, 120, 60, Color3.fromRGB(116, 94, 72), MAT.Slate, far, "CastleWalls")
	box(-680, 120, -30, -620, 140, 20, Color3.fromRGB(112, 90, 68), MAT.Slate, far, "CastlePalace")
	part({ Size = Vector3.new(30, 50, 50), Shape = Enum.PartType.Cylinder, CFrame = CFrame.new(-585, 100, 20) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(120, 98, 76), Material = MAT.Slate, Parent = far, Name = "HalfMoonBattery" })
	for i = -5, 5 do
		box(-591, 120, i * 10 - 2, -589, 124, i * 10 + 2, Color3.fromRGB(116, 94, 72), MAT.Slate, far, "Crenel")
	end
	part({ Size = Vector3.new(1, 30, 1), Position = Vector3.new(-650, 155, -5), Color = Color3.fromRGB(200, 200, 200), Parent = far, Name = "Flagpole" })
	local flag = part({ Size = Vector3.new(0.3, 8, 13), Position = Vector3.new(-650, 166, 2), Color = Color3.fromRGB(0, 94, 184), Material = MAT.Fabric, Parent = far, Name = "Saltire" })
	part({ Size = Vector3.new(0.4, 1.4, 15), CFrame = flag.CFrame * CFrame.Angles(math.atan2(8, 13), 0, 0), Color = Color3.new(1, 1, 1), Parent = far, Name = "SaltireX" })
	part({ Size = Vector3.new(0.4, 1.4, 15), CFrame = flag.CFrame * CFrame.Angles(-math.atan2(8, 13), 0, 0), Color = Color3.new(1, 1, 1), Parent = far, Name = "SaltireX" })
	-- Arthur's Seat off to the east
	for i, spec in { { 900, 140, -300, 500, 260, 400 }, { 1150, 210, -340, 300, 300, 300 }, { 1300, 120, -260, 400, 200, 360 } } do
		part({ Size = Vector3.new(spec[4], spec[5], spec[6]), CFrame = CFrame.new(spec[1], spec[2] - spec[5] / 2, spec[3]) * CFrame.Angles(0, 0.3 * i, math.rad(20 + i * 5)), Color = Color3.fromRGB(78, 96, 60), Material = MAT.Grass, Parent = far, Name = "ArthursSeat" })
	end

	---------------------------------------------------------------------
	-- Landmarks & venues
	---------------------------------------------------------------------
	stGiles()
	tronKirk()
	fringeHQ()
	for id in L.Venues do
		venue(id)
	end
	for _, p in L.LeafletCrates do
		leafletCrate(p)
	end

	-- Street stage on the Mile
	local stage = folder("Stage")
	box(190, MY, MN - 5.5, 214, MY + 1.5, MN - 0.2, Color3.fromRGB(30, 30, 34), MAT.WoodPlanks, stage, "StagePlatform")
	local backdrop = part({ Size = Vector3.new(24, 8, 0.4), Position = Vector3.new(202, MY + 6, MN - 0.3), Color = Color3.fromRGB(230, 20, 110), Material = MAT.Fabric, Parent = stage, Name = "Backdrop" })
	addText(backdrop, Enum.NormalId.Front, "STREET EVENTS\nfeat. A Man Playing Wonderwall", { font = Enum.Font.LuckiestGuy, color = Color3.new(1, 1, 1) })

	---------------------------------------------------------------------
	-- Street furniture
	---------------------------------------------------------------------
	local function blockedSouth(x)
		return (x > L.HUNTER.x0 - 2 and x < B.x1 + 2) or (x > L.NIDDRY.x0 - 2 and x < L.NIDDRY.x1 + 2) or (x > -300 and x < -220)
	end
	for x = -320, 280, 40 do
		if not (x > B.x0 - 2 and x < B.x1 + 2) and not (x > 188 and x < 216) then
			lamppost(Vector3.new(x, MY + 0.2, MN - 2.5), true)
		end
		if not blockedSouth(x) then
			lamppost(Vector3.new(x + 20, MY + 0.2, -15.5), true)
		end
	end
	for x = -320, 280, 50 do
		lamppost(Vector3.new(x, 0.2, -141.6))
		local bikeLamp = lamppost(Vector3.new(x + 25, 0.2, -158.4))
		table.insert(MapBuilder.Refs.bikeLamps, bikeLamp)
	end
	lamppost(Vector3.new(L.HUNTER.x0 + 3, MY + 0.15, L.HUNTER.z0 + 3))
	lamppost(Vector3.new(L.HUNTER.x1 - 3, MY + 0.15, L.HUNTER.z0 + 3))

	for _, x in { -300, -175, -40, 70, 150, 250 } do
		overflowingBin(Vector3.new(x, MY + 0.2, MN - 2))
	end
	for _, x in { -60, 20, 180 } do
		overflowingBin(Vector3.new(x, MY + 0.2, -16))
	end
	overflowingBin(Vector3.new(20, MY + 0.15, -58))
	for _, x in { -250, -100, 90, 200 } do
		overflowingBin(Vector3.new(x, 0.2, -158))
	end

	for x = -300, 260, 70 do
		bunting(x, MY + 22, -16, MN - 2)
	end
	bunting(-230, 24, -158, -142)
	bunting(160, 24, -158, -142)

	-- Street name signs, Edinburgh style
	local N, S2 = Vector3.new(0, 0, 1), Vector3.new(0, 0, -1)
	streetSign(Vector3.new(-150, MY + 12, MN - 0.45), S2, "HIGH STREET")
	streetSign(Vector3.new(150, MY + 12, -17.55), N, "HIGH STREET")
	streetSign(Vector3.new(105, MY + 12, -17.55), N, "NIDDRY STREET ↓")
	streetSign(Vector3.new(70, MY + 12, -17.55), N, "← SOUTH BRIDGE")
	signPost(Vector3.new(L.HUNTER.x1 - 4, MY, -20), N, "HUNTER SQUARE")
	signPost(Vector3.new(L.BLAIR.x0 - 1, MY, L.HUNTER.z0 + 1.5), N, "BLAIR STREET ↓")
	streetSign(Vector3.new(-10, 12, -140.45), S2, "BLAIR STREET ↑")
	streetSign(Vector3.new(106, 12, -140.45), S2, "NIDDRY STREET ↑")
	for _, x in { -220, -60, 240 } do
		streetSign(Vector3.new(x, 12, -140.45), S2, "COWGATE")
	end
	streetSign(Vector3.new(-120, 11, -159.55), N, "COWGATE")

	scatterLitter({ x0 = -330, x1 = 290, z0 = -17, z1 = MN - 1 }, 280, MY + 0.2)
	scatterLitter({ x0 = -330, x1 = 290, z0 = -159, z1 = -141 }, 90, 0.2)
	scatterLitter(L.HUNTER, 25, MY + 0.15)

	---------------------------------------------------------------------
	-- Edges of the world (closed roads, obviously)
	---------------------------------------------------------------------
	barrier(Vector3.new(L.X_MIN, MY + 0.2, -16), Vector3.new(L.X_MIN, MY + 0.2, MN - 2), "LAWNMARKET: CLOSED FOR TATTOO SEATING")
	barrier(Vector3.new(L.X_MAX, MY + 0.2, -16), Vector3.new(L.X_MAX, MY + 0.2, MN - 2), "CANONGATE: TOO FAR FOR TOURISTS")
	barrier(Vector3.new(L.X_MIN, 0.2, -158), Vector3.new(L.X_MIN, 0.2, -142), "GRASSMARKET: STAG DO IN PROGRESS")
	barrier(Vector3.new(L.X_MAX, 0.2, -158), Vector3.new(L.X_MAX, 0.2, -142), "HOLYROOD RD: IT'S JUST FLATS")
	barrier(Vector3.new(B.x0 + 1, MY, B.zEnd + 10), Vector3.new(B.x1 - 1, MY, B.zEnd + 10), "ROADWORKS (SINCE 2019)")
	invisibleWall(L.X_MIN - 2, MY, -18, L.X_MIN - 1, MY + 40, MN)
	invisibleWall(L.X_MAX + 1, MY, -18, L.X_MAX + 2, MY + 40, MN)
	invisibleWall(L.X_MIN - 2, 0, -160, L.X_MIN - 1, 40, -140)
	invisibleWall(L.X_MAX + 1, 0, -160, L.X_MAX + 2, 40, -140)
	invisibleWall(B.x0, MY, B.zEnd + 8, B.x1, MY + 40, B.zEnd + 9)

	-- SpawnLocation outside Fringe HQ
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.Position = L.Spawn - Vector3.new(0, 0.85, 0)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Name = "FringeSpawn"
	spawn.Parent = root
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end

	return MapBuilder.Refs
end

return MapBuilder
