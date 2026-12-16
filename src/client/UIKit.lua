-- Tiny UI helper kit. Fringe palette: deep purple ink, hot pink, festival yellow, leaflet paper.

local TweenService = game:GetService("TweenService")

local UI = {}

UI.C = {
	ink = Color3.fromRGB(28, 16, 40),
	ink2 = Color3.fromRGB(46, 28, 66),
	pink = Color3.fromRGB(255, 48, 130),
	yellow = Color3.fromRGB(255, 210, 63),
	paper = Color3.fromRGB(255, 250, 236),
	white = Color3.new(1, 1, 1),
	teal = Color3.fromRGB(40, 200, 190),
	green = Color3.fromRGB(80, 210, 110),
	red = Color3.fromRGB(235, 70, 60),
	grey = Color3.fromRGB(140, 130, 150),
}
UI.TITLE = Enum.Font.LuckiestGuy
UI.BODY = Enum.Font.FredokaOne

function UI.new(class: string, props: { [string]: any }?): any
	local inst = Instance.new(class)
	local parent = nil
	if props then
		for k, v in props do
			if k == "Parent" then
				parent = v
			else
				(inst :: any)[k] = v
			end
		end
	end
	if inst:IsA("GuiObject") and (not props or props.BorderSizePixel == nil) then
		(inst :: any).BorderSizePixel = 0
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function UI.corner(parent: Instance, radius: number?)
	return UI.new("UICorner", { CornerRadius = UDim.new(0, radius or 12), Parent = parent })
end

function UI.stroke(parent: Instance, color: Color3?, thickness: number?)
	return UI.new("UIStroke", { Color = color or UI.C.ink, Thickness = thickness or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent })
end

function UI.textStroke(parent: Instance, color: Color3?, thickness: number?)
	return UI.new("UIStroke", { Color = color or UI.C.ink, Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = parent })
end

function UI.pad(parent: Instance, px: number)
	return UI.new("UIPadding", {
		PaddingLeft = UDim.new(0, px),
		PaddingRight = UDim.new(0, px),
		PaddingTop = UDim.new(0, px),
		PaddingBottom = UDim.new(0, px),
		Parent = parent,
	})
end

function UI.tween(obj: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

function UI.label(props)
	local p = {
		BackgroundTransparency = 1,
		Font = UI.BODY,
		TextColor3 = UI.C.white,
		TextSize = 18,
		TextWrapped = true,
	}
	for k, v in props do
		p[k] = v
	end
	return UI.new("TextLabel", p)
end

-- Chunky comic-style button with a little press bounce
function UI.button(props)
	local color = props.Color or UI.C.pink
	local btn = UI.new("TextButton", {
		Size = props.Size or UDim2.fromOffset(200, 48),
		Position = props.Position,
		AnchorPoint = props.AnchorPoint,
		BackgroundColor3 = color,
		Text = props.Text or "",
		Font = UI.TITLE,
		TextSize = props.TextSize or 22,
		TextColor3 = props.TextColor or UI.C.white,
		AutoButtonColor = false,
		LayoutOrder = props.LayoutOrder,
		Parent = props.Parent,
	})
	UI.corner(btn, props.Radius or 12)
	UI.stroke(btn, UI.C.ink, 3)
	local scale = UI.new("UIScale", { Parent = btn })
	btn.MouseEnter:Connect(function()
		UI.tween(scale, 0.12, { Scale = 1.05 })
		UI.tween(btn, 0.12, { BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.15) })
	end)
	btn.MouseLeave:Connect(function()
		UI.tween(scale, 0.12, { Scale = 1 })
		UI.tween(btn, 0.12, { BackgroundColor3 = color })
	end)
	btn.MouseButton1Down:Connect(function()
		UI.tween(scale, 0.06, { Scale = 0.95 })
	end)
	btn.MouseButton1Up:Connect(function()
		UI.tween(scale, 0.1, { Scale = 1.05 })
	end)
	return btn
end

function UI.setButtonEnabled(btn: TextButton, enabled: boolean, disabledText: string?)
	btn.Active = enabled
	btn.AutoButtonColor = false
	btn.BackgroundTransparency = if enabled then 0 else 0.55
	btn.TextTransparency = if enabled then 0 else 0.35
	if not enabled and disabledText then
		btn.Text = disabledText
	end
end

function UI.money(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return "£" .. out
end

return UI
