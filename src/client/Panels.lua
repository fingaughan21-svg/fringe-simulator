-- Modal panels: the Fringe HQ mission board and each venue's box office.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local UI = require(script.Parent.UIKit)
local C = UI.C

local Panels = {}
local gui: ScreenGui
local current: Frame?
local currentKind: string?
local currentVenueId: string?
local toast: (string, Color3?) -> ()

local function invoke(...)
	local ok, res = pcall(Remotes.Action.InvokeServer, Remotes.Action, ...)
	if not ok or type(res) ~= "table" then
		return { ok = false, msg = "The server's having a wee moment. Try again." }
	end
	return res
end

function Panels.Close()
	if current then
		current:Destroy()
		current = nil
		currentKind = nil
		currentVenueId = nil
	end
end

local function shell(title: string, subtitle: string?, accent: Color3, quiet: boolean?)
	Panels.Close()
	local overlay = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, ZIndex = 10, Parent = gui })
	overlay.Active = true
	current = overlay
	local panel = UI.new("Frame", {
		Size = UDim2.new(0, 700, 0.8, 0),
		Position = UDim2.fromScale(0.5, 0.52),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.ink,
		ZIndex = 11,
		Parent = overlay,
	})
	UI.new("UISizeConstraint", { MaxSize = Vector2.new(math.huge, 640), Parent = panel })
	UI.corner(panel, 16)
	UI.stroke(panel, accent, 4)
	if not quiet then
		local scale = UI.new("UIScale", { Scale = 0.85, Parent = panel })
		UI.tween(scale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	UI.label({ Size = UDim2.new(1, -90, 0, 40), Position = UDim2.fromOffset(20, 12), Text = title, Font = UI.TITLE, TextSize = 32, TextColor3 = C.yellow, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, ZIndex = 12, Parent = panel })
	if subtitle then
		UI.label({ Size = UDim2.new(1, -40, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(20, 52), Text = subtitle, TextSize = 16, TextColor3 = Color3.fromRGB(215, 205, 230), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12, Parent = panel })
	end
	local close = UI.button({ Text = "X", Size = UDim2.fromOffset(44, 44), Position = UDim2.new(1, -12, 0, 12), AnchorPoint = Vector2.new(1, 0), Color = C.red, Parent = panel })
	close.ZIndex = 13
	close.MouseButton1Click:Connect(Panels.Close)

	local body = UI.new("ScrollingFrame", {
		Size = UDim2.new(1, -32, 1, -110),
		Position = UDim2.fromOffset(16, 96),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = accent,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 12,
		Parent = panel,
	})
	UI.new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
	UI.new("UIPadding", { PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8), Parent = body })
	return panel, body
end

local function card(parent: Instance, order: number, color: Color3?)
	local f = UI.new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = color or C.paper,
		LayoutOrder = order,
		ZIndex = 12,
		Parent = parent,
	})
	UI.corner(f, 10)
	UI.stroke(f, C.ink, 2)
	UI.pad(f, 10)
	return f
end

local function z(inst: GuiObject, level: number)
	inst.ZIndex = level
	for _, d in inst:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = level
		end
	end
	return inst
end

---------------------------------------------------------------------------
-- Mission board
---------------------------------------------------------------------------
local STATUS_TEXT = { available = "START", active = "ABANDON", done = "DONE ✓", locked = "LOCKED" }

function Panels.Board(board)
	if not board then
		return
	end
	local subtitle = string.format("Morag: \"%s\"\nYou are a %s · %d XP", board.greet or "Right, what are you wanting?", board.rankName, board.xp)
	if board.nextRankName then
		subtitle ..= string.format(" · Next: %s at %d XP", board.nextRankName, board.nextXP)
	end
	local _, body = shell("FRINGE HQ · MISSION BOARD", subtitle, C.pink)
	currentKind = "board"
	local order = 0

	if board.canPromote then
		order += 1
		local promo = card(body, order, C.yellow)
		UI.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = promo })
		UI.label({ Size = UDim2.new(1, 0, 0, 30), Text = "PROMOTION AVAILABLE: " .. string.upper(board.nextRankName), Font = UI.TITLE, TextSize = 24, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = promo })
		UI.label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = board.nextPerk or "", TextSize = 16, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = promo })
		local btn = UI.button({ Text = "GET PROMOTED", Size = UDim2.fromOffset(220, 44), Color = C.pink, LayoutOrder = 3, Parent = promo })
		btn.MouseButton1Click:Connect(function()
			local res = invoke("Promote")
			if not res.ok then
				toast(res.msg, C.red)
			end
			Panels.Board(res.board)
		end)
		z(promo, 13)
	end

	for _, m in board.missions do
		order += 1
		local locked = m.status == "locked"
		local c = card(body, order, if locked then Color3.fromRGB(190, 182, 196) elseif m.status == "active" then Color3.fromRGB(210, 255, 220) else C.paper)
		UI.label({ Size = UDim2.new(1, -170, 0, 28), Text = m.title, Font = UI.TITLE, TextSize = 22, TextColor3 = if locked then C.grey else C.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = c })
		local meta = string.format("Reward: +£%d  +%d XP%s", m.rewardCash, m.rewardXP, if m.repeatable then "  ·  repeatable (done " .. m.timesDone .. "x)" else "")
		if locked then
			meta = "Unlocks at: " .. m.rankName
		end
		UI.label({ Size = UDim2.new(1, -170, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(0, 30), Text = (if locked then "???" else m.desc) .. "\n" .. meta, TextSize = 15, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = c })
		local btnColor = if m.status == "available" then C.pink elseif m.status == "active" then C.red else C.grey
		local btn = UI.button({ Text = STATUS_TEXT[m.status], Size = UDim2.fromOffset(150, 44), Position = UDim2.new(1, 0, 0, 0), AnchorPoint = Vector2.new(1, 0), Color = btnColor, TextSize = 20, Parent = c })
		local enabled = m.status == "available" or m.status == "active"
		if m.status == "available" and board.active then
			enabled = false
		end
		UI.setButtonEnabled(btn, enabled)
		btn.MouseButton1Click:Connect(function()
			if not btn.Active then
				return
			end
			local res
			if m.status == "active" then
				res = invoke("Abandon")
			else
				res = invoke("StartMission", m.id)
			end
			toast(res.msg or "", if res.ok then C.green else C.red)
			if res.ok and m.status == "available" then
				Panels.Close()
			elseif res.board then
				Panels.Board(res.board)
			end
		end)
		z(c, 13)
	end
end

---------------------------------------------------------------------------
-- Venue box office
---------------------------------------------------------------------------
local function venueAction(id: string, ...)
	local res = invoke(...)
	if res.msg then
		toast(res.msg, if res.ok then C.green else C.red)
	end
	if res.panel and currentKind == "venue" and currentVenueId == id then
		Panels.Venue(res.panel, true)
	end
end

local venueHasRun = false

function Panels.Venue(v, quiet: boolean?)
	if not v then
		return
	end
	local subtitle = string.format("%s VENUE · %s", string.rep("★", v.tier), v.blurb)
	local _, body = shell(string.upper(v.name), subtitle, C.teal, quiet)
	currentKind = "venue"
	currentVenueId = v.id
	venueHasRun = v.run ~= nil
	local order = 0

	order += 1
	local status = card(body, order, C.yellow)
	if not v.owned then
		local canRank = v.rank >= v.minRank
		UI.label({
			Size = UDim2.new(1, -230, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = string.format("Lease this venue for the festival: %s\nRequires: %s%s", UI.money(v.lease), v.minRankName, if canRank then "" else "  (you're not there yet)"),
			TextSize = 18,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = status,
		})
		local btn = UI.button({ Text = "LEASE " .. UI.money(v.lease), Size = UDim2.fromOffset(210, 48), Position = UDim2.new(1, 0, 0, 0), AnchorPoint = Vector2.new(1, 0), Color = C.pink, TextSize = 20, Parent = status })
		UI.setButtonEnabled(btn, canRank and v.cash >= v.lease)
		btn.MouseButton1Click:Connect(function()
			if btn.Active then
				venueAction(v.id, "LeaseVenue", v.id)
			end
		end)
	else
		local lines
		if v.run then
			lines = string.format("NOW SHOWING: %s  %s\n%d seconds left in the run · Taken so far: %s", v.run.actName, string.rep("★", v.run.stars), v.run.secondsLeft, UI.money(v.run.earned))
		else
			lines = "Your venue is DARK. Nobody's on. Book an act below to start earning."
		end
		UI.label({ Size = UDim2.new(1, -230, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = lines, TextSize = 17, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = status })
		local upText = if v.upgrade >= v.maxUpgrade then "FULLY UPGRADED" else string.format("%s\n%s", string.upper(v.upgradeName), UI.money(v.upgradeCost))
		local up = UI.button({ Text = upText, Size = UDim2.fromOffset(210, 56), Position = UDim2.new(1, 0, 0, 0), AnchorPoint = Vector2.new(1, 0), Color = C.teal, TextSize = 15, Parent = status })
		UI.setButtonEnabled(up, v.upgrade < v.maxUpgrade and v.cash >= v.upgradeCost)
		up.MouseButton1Click:Connect(function()
			if up.Active then
				venueAction(v.id, "Upgrade", v.id)
			end
		end)
	end
	z(status, 13)

	order += 1
	UI.label({ Size = UDim2.new(1, 0, 0, 30), Text = "ACTS AVAILABLE", Font = UI.TITLE, TextSize = 22, TextColor3 = C.yellow, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order, ZIndex = 13, Parent = body })

	for _, act in v.acts do
		order += 1
		local c = card(body, order, if act.locked then Color3.fromRGB(190, 182, 196) else C.paper)
		UI.label({ Size = UDim2.new(1, -170, 0, 26), Text = act.name, Font = UI.TITLE, TextSize = 19, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Parent = c })
		UI.label({
			Size = UDim2.new(1, -170, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Position = UDim2.fromOffset(0, 28),
			Text = string.format("%s  ·  Fee %s  ·  Takes %s every %ds (≈%s per run)%s", string.rep("★", act.stars), UI.money(act.fee), UI.money(act.perTick), v.tickSeconds, UI.money(act.total), if act.locked then "\n" .. act.locked else ""),
			TextSize = 15,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = c,
		})
		local btn = UI.button({ Text = "BOOK", Size = UDim2.fromOffset(150, 44), Position = UDim2.new(1, 0, 0, 0), AnchorPoint = Vector2.new(1, 0), Color = C.pink, Parent = c })
		UI.setButtonEnabled(btn, v.owned and not v.run and not act.locked and v.cash >= act.fee)
		btn.MouseButton1Click:Connect(function()
			if btn.Active then
				venueAction(v.id, "BookAct", v.id, act.id)
			end
		end)
		z(c, 13)
	end
end

function Panels.IsVenueOpen(id: string)
	return currentKind == "venue" and currentVenueId == id
end

function Panels.Init(screenGui: ScreenGui, toastFn: (string, Color3?) -> ())
	gui = screenGui
	toast = toastFn
	-- live refresh of an open venue panel while a show is running
	task.spawn(function()
		while true do
			task.wait(2)
			if currentKind == "venue" and currentVenueId and venueHasRun then
				local id = currentVenueId
				local res = invoke("GetVenue", id)
				if res.panel and currentKind == "venue" and currentVenueId == id and current then
					-- only rebuild if something material changed (keeps scroll position otherwise)
					local scroll = current:FindFirstChildWhichIsA("Frame") and current:FindFirstChildWhichIsA("Frame"):FindFirstChildWhichIsA("ScrollingFrame")
					local pos = scroll and scroll.CanvasPosition
					Panels.Venue(res.panel, true)
					local newScroll = current and current:FindFirstChildWhichIsA("Frame") and current:FindFirstChildWhichIsA("Frame"):FindFirstChildWhichIsA("ScrollingFrame")
					if newScroll and pos then
						newScroll.CanvasPosition = pos
					end
				end
			end
		end
	end)
end

return Panels
