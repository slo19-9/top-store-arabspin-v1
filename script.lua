--==============================================================
--  TOP STORE  |  FLY  v1.1
--  Menu: F1   ·   Credits: top store
--==============================================================

if _G.TopStoreFly and type(_G.TopStoreFly.Unload) == "function" then
	pcall(_G.TopStoreFly.Unload)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer

local ACCENT  = Color3.fromRGB(124, 92, 255)
local ACCENT2 = Color3.fromRGB(0, 214, 255)
local PANEL   = Color3.fromRGB(20, 23, 31)
local ROW     = Color3.fromRGB(26, 30, 40)
local OFF     = Color3.fromRGB(40, 45, 58)
local TEXT    = Color3.fromRGB(235, 238, 245)
local MUTED   = Color3.fromRGB(140, 148, 165)

local MIN_SPEED, MAX_SPEED, DEFAULT_SPEED = 10, 500, 70

local speed = DEFAULT_SPEED
local flying = false
local windowOpen = false
local mode = "cframe"
local velocity = Vector3.zero

local keys = { forward = false, back = false, left = false, right = false, up = false, down = false }

local connections = {}
local bv, renderConn
local window, scale, statusText, statusDot, setFlySwitch, flySwitchState, speedLabel, sliderFill, sliderKnob

local function bind(signal, fn)
	local c = signal:Connect(fn)
	table.insert(connections, c)
	return c
end

local function new(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do
		if k ~= "Parent" then obj[k] = v end
	end
	if parent then obj.Parent = parent end
	return obj
end

--==============================================================
-- GUI
--==============================================================

local gui = new("ScreenGui", {
	Name = "TopStoreFly",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 9999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
if not pcall(function() gui.Parent = game:GetService("CoreGui") end) then
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local toastHolder = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 22),
	Size = UDim2.new(0, 250, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
}, gui)
new("UIListLayout", { Padding = UDim.new(0, 6) }, toastHolder)

local function toast(text)
	local t = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = PANEL, BorderSizePixel = 0 }, toastHolder)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, t)
	local stroke = new("UIStroke", { Color = ACCENT, Thickness = 1 }, t)
	local lbl = new("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = TEXT, Text = text, TextTransparency = 1,
	}, t)
	local i = TweenInfo.new(0.2)
	TweenService:Create(t, i, { BackgroundTransparency = 0.05 }):Play()
	TweenService:Create(stroke, i, { Transparency = 0.45 }):Play()
	TweenService:Create(lbl, i, { TextTransparency = 0 }):Play()
	task.delay(1.6, function()
		local o = TweenInfo.new(0.3)
		TweenService:Create(t, o, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(stroke, o, { Transparency = 1 }):Play()
		TweenService:Create(lbl, o, { TextTransparency = 1 }):Play()
		task.wait(0.32)
		t:Destroy()
	end)
end

local button = new("TextButton", {
	Size = UDim2.fromOffset(46, 46),
	Position = UDim2.new(0, 22, 0.5, 60),
	BackgroundColor3 = ACCENT, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
}, gui)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, button)
new("UIGradient", { Color = ColorSequence.new(ACCENT, ACCENT2), Rotation = 45 }, button)
new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.75 }, button)
new("TextLabel", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.new(1, 1, 1), Text = "TS",
}, button)

window = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(320, 330),
	BackgroundColor3 = PANEL, BorderSizePixel = 0, Visible = false,
}, gui)
scale = new("UIScale", { Scale = 0.9 }, window)
new("UICorner", { CornerRadius = UDim.new(0, 14) }, window)
new("UIStroke", { Color = ACCENT, Transparency = 0.65, Thickness = 1 }, window)
new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(26, 30, 42), Color3.fromRGB(15, 17, 24)), Rotation = 90 }, window)

local header = new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1 }, window)
new("Frame", {
	Size = UDim2.new(1, -28, 0, 1), Position = UDim2.new(0, 14, 1, -1),
	BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.92, BorderSizePixel = 0,
}, header)

local logo = new("Frame", {
	Size = UDim2.fromOffset(30, 30), Position = UDim2.new(0, 14, 0, 11),
	BackgroundColor3 = ACCENT, BorderSizePixel = 0,
}, header)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, logo)
new("UIGradient", { Color = ColorSequence.new(ACCENT, ACCENT2), Rotation = 45 }, logo)
new("TextLabel", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), Text = "TS",
}, logo)

new("TextLabel", {
	Size = UDim2.new(1, -100, 0, 18), Position = UDim2.new(0, 52, 0, 10),
	BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = TEXT, Text = "TOP STORE",
}, header)
new("TextLabel", {
	Size = UDim2.new(1, -100, 0, 14), Position = UDim2.new(0, 52, 0, 27),
	BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = MUTED, Text = "Flight Module",
}, header)

local closeBtn = new("TextButton", {
	Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -36, 0, 13),
	BackgroundColor3 = OFF, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
}, header)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, closeBtn)
new("TextLabel", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = MUTED, Text = "×",
}, closeBtn)

local statusBox = new("Frame", {
	Size = UDim2.new(1, -28, 0, 30), Position = UDim2.new(0, 14, 0, 62),
	BackgroundColor3 = ROW, BorderSizePixel = 0,
}, window)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, statusBox)
statusDot = new("Frame", {
	Size = UDim2.fromOffset(7, 7), Position = UDim2.new(0, 12, 0.5, -3.5),
	BackgroundColor3 = MUTED, BorderSizePixel = 0,
}, statusBox)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, statusDot)
statusText = new("TextLabel", {
	Size = UDim2.new(1, -32, 1, 0), Position = UDim2.new(0, 26, 0, 0),
	BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = MUTED, Text = "IDLE",
}, statusBox)

local flyRow = new("Frame", {
	Size = UDim2.new(1, -28, 0, 44), Position = UDim2.new(0, 14, 0, 102),
	BackgroundColor3 = ROW, BorderSizePixel = 0,
}, window)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, flyRow)
new("TextLabel", {
	Size = UDim2.new(1, -80, 1, 0), Position = UDim2.new(0, 14, 0, 0),
	BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = TEXT, Text = "Enable Fly",
}, flyRow)

local speedRow = new("Frame", {
	Size = UDim2.new(1, -28, 0, 66), Position = UDim2.new(0, 14, 0, 156),
	BackgroundColor3 = ROW, BorderSizePixel = 0,
}, window)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, speedRow)
new("TextLabel", {
	Size = UDim2.new(1, -80, 0, 20), Position = UDim2.new(0, 14, 0, 8),
	BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = TEXT, Text = "Speed",
}, speedRow)
speedLabel = new("TextLabel", {
	Size = UDim2.fromOffset(56, 20), Position = UDim2.new(1, -70, 0, 8),
	BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Right,
	Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = ACCENT2, Text = tostring(DEFAULT_SPEED),
}, speedRow)

local slider = new("Frame", {
	Size = UDim2.new(1, -28, 0, 6), Position = UDim2.new(0, 14, 0, 40),
	BackgroundColor3 = Color3.fromRGB(16, 18, 25), BorderSizePixel = 0,
}, speedRow)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, slider)
sliderFill = new("Frame", {
	Size = UDim2.fromScale((DEFAULT_SPEED - MIN_SPEED) / (MAX_SPEED - MIN_SPEED), 1),
	BackgroundColor3 = ACCENT, BorderSizePixel = 0,
}, slider)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, sliderFill)
new("UIGradient", { Color = ColorSequence.new(ACCENT, ACCENT2) }, sliderFill)
sliderKnob = new("Frame", {
	Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(sliderFill.Size.X.Scale, 0, 0.5, 0),
	BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
}, slider)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, sliderKnob)
local sliderHit = new("TextButton", {
	Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0.5, -12),
	BackgroundTransparency = 1, Text = "",
}, slider)

local footer = new("Frame", {
	Size = UDim2.new(1, -28, 0, 34), Position = UDim2.new(0, 14, 0, 236),
	BackgroundColor3 = Color3.fromRGB(16, 18, 25), BorderSizePixel = 0,
}, window)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, footer)
new("TextLabel", {
	Size = UDim2.new(1, -70, 1, 0), Position = UDim2.new(0, 14, 0, 0),
	BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = MUTED, Text = "© top store",
}, footer)
local keyHint = new("TextLabel", {
	Size = UDim2.fromOffset(56, 18), Position = UDim2.new(1, -70, 0.5, -9),
	BackgroundColor3 = ROW, Font = Enum.Font.GothamBold, TextSize = 11,
	TextColor3 = TEXT, Text = "F1",
}, footer)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, keyHint)

--==============================================================
-- الواجهة
--==============================================================

local function setWindow(open)
	windowOpen = open
	if open then
		window.Visible = true
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	else
		local t = TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 0.9 })
		t:Play()
		t.Completed:Wait()
		if not windowOpen then window.Visible = false end
	end
end

local dragging, dragStart, startPos
bind(header.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = window.Position
	end
end)

local buttonDragging, buttonMoved, buttonStart, buttonPos
bind(button.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		buttonDragging = true
		buttonMoved = false
		buttonStart = input.Position
		buttonPos = button.Position
	end
end)

bind(UserInputService.InputChanged, function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
	if dragging and dragStart and startPos then
		local d = input.Position - dragStart
		window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
	if buttonDragging and buttonStart and buttonPos then
		local d = input.Position - buttonStart
		if d.Magnitude > 4 then buttonMoved = true end
		button.Position = UDim2.new(buttonPos.X.Scale, buttonPos.X.Offset + d.X, buttonPos.Y.Scale, buttonPos.Y.Offset + d.Y)
	end
end)

bind(UserInputService.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
		if buttonDragging then
			buttonDragging = false
			if not buttonMoved then setWindow(not windowOpen) end
		end
	end
end)

bind(closeBtn.MouseButton1Click, function() setWindow(false) end)

local function makeSwitch(parent, onChange)
	local track = new("Frame", {
		Size = UDim2.fromOffset(46, 24), Position = UDim2.new(1, -60, 0.5, -12),
		BackgroundColor3 = OFF, BorderSizePixel = 0,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local knob = new("Frame", {
		Size = UDim2.fromOffset(18, 18), Position = UDim2.new(0, 3, 0.5, -9),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
	}, track)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, track)
	local on = false
	local function set(value)
		on = value
		flySwitchState = value
		TweenService:Create(track, TweenInfo.new(0.16), { BackgroundColor3 = value and ACCENT or OFF }):Play()
		TweenService:Create(knob, TweenInfo.new(0.16), { Position = value and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9) }):Play()
		onChange(value)
	end
	bind(hit.MouseButton1Click, function() set(not on) end)
	return set
end

local sliderDragging = false
local function applySlider(x)
	local rel = math.clamp((x - slider.AbsolutePosition.X) / math.max(slider.AbsoluteSize.X, 1), 0, 1)
	speed = math.floor(MIN_SPEED + (MAX_SPEED - MIN_SPEED) * rel + 0.5)
	sliderFill.Size = UDim2.fromScale(rel, 1)
	sliderKnob.Position = UDim2.new(rel, 0, 0.5, 0)
	speedLabel.Text = tostring(speed)
end

bind(sliderHit.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		sliderDragging = true
		applySlider(input.Position.X)
	end
end)
bind(UserInputService.InputChanged, function(input)
	if sliderDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		applySlider(input.Position.X)
	end
end)
bind(UserInputService.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		sliderDragging = false
	end
end)

--==============================================================
-- الطيران
--==============================================================

local saved = { walk = 16, jump = 50, power = nil, anchored = false }

local function setStatus(text, active)
	statusText.Text = text
	statusText.TextColor3 = active and ACCENT2 or MUTED
	statusDot.BackgroundColor3 = active and ACCENT2 or MUTED
end

local function getParts()
	local char = LocalPlayer.Character
	if not char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return nil end
	return root, hum
end

local function setMode(m, root)
	mode = m
	if m == "physics" then
		if not bv and root then
			bv = new("BodyVelocity", {
				MaxForce = Vector3.new(9e9, 9e9, 9e9),
				Velocity = Vector3.zero,
				P = 1250,
			}, root)
		end
	else
		if bv then bv:Destroy(); bv = nil end
	end
end

local function stopFly()
	flying = false
	if renderConn then renderConn:Disconnect(); renderConn = nil end
	if bv then bv:Destroy(); bv = nil end
	velocity = Vector3.zero

	local root, hum = getParts()
	if hum then
		hum.PlatformStand = false
		hum.AutoRotate = true
		hum.WalkSpeed = saved.walk
		if saved.power then hum.JumpPower = saved.jump end
	end
	if root and saved.anchored then root.Anchored = true end

	for k in pairs(keys) do keys[k] = false end
	setStatus("IDLE", false)
end

local function startFly()
	local root, hum = getParts()
	if not root or not hum then return false end

	saved.walk = hum.WalkSpeed
	saved.jump = hum.JumpPower
	saved.power = hum.JumpPower
	saved.anchored = root.Anchored
	if root.Anchored then root.Anchored = false end

	flying = true
	mode = "cframe"
	velocity = Vector3.zero

	hum.PlatformStand = true
	hum.AutoRotate = false
	hum.WalkSpeed = 0
	hum.JumpPower = 0

	local startPos = root.Position
	local testTime, testMove = 0, 0

	renderConn = RunService.RenderStepped:Connect(function(dt)
		local char = LocalPlayer.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if not r or not flying then return end
		dt = math.min(dt, 0.1)

		local cam = workspace.CurrentCamera
		if not cam then return end
		local cf = cam.CFrame

		local move = Vector3.zero
		if keys.forward then move += cf.LookVector end
		if keys.back then move -= cf.LookVector end
		if keys.right then move += cf.RightVector end
		if keys.left then move -= cf.RightVector end
		if keys.up then move += Vector3.yAxis end
		if keys.down then move -= Vector3.yAxis end

		local target = move.Magnitude > 0 and move.Unit * speed or Vector3.zero
		velocity = velocity:Lerp(target, math.min(dt * 12, 1))

		if mode == "cframe" then
			local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			local pos = r.Position + velocity * dt
			local rot = flat.Magnitude > 0.01 and CFrame.lookAt(pos, pos + flat.Unit) or r.CFrame.Rotation
			r.CFrame = rot + pos
		else
			if bv then bv.Velocity = velocity end
		end

		-- كشف التعارض مع حركة اللعبة
		if move.Magnitude > 0 then
			testTime += dt
			testMove = math.max(testMove, (r.Position - startPos).Magnitude)
			if testTime > 0.9 and testMove < 3 and mode == "cframe" then
				setMode("physics", r)
				toast("Switched to physics mode")
			end
		end
	end)

	setStatus("FLYING", true)
	return true
end

setFlySwitch = makeSwitch(flyRow, function(value)
	if value then
		if not startFly() then
			toast("Character not ready")
			setFlySwitch(false)
			return
		end
		toast("Fly enabled")
	else
		stopFly()
		toast("Fly disabled")
	end
end)

--==============================================================
-- الإدخال (بدون حجب gameProcessed)
--==============================================================

local keyMap = {
	[Enum.KeyCode.W] = "forward",
	[Enum.KeyCode.S] = "back",
	[Enum.KeyCode.A] = "left",
	[Enum.KeyCode.D] = "right",
	[Enum.KeyCode.Up] = "forward",
	[Enum.KeyCode.Down] = "back",
	[Enum.KeyCode.Space] = "up",
	[Enum.KeyCode.LeftControl] = "down",
	[Enum.KeyCode.LeftShift] = "down",
	[Enum.KeyCode.Q] = "down",
	[Enum.KeyCode.E] = "up",
}

bind(UserInputService.InputBegan, function(input)
	if input.KeyCode == Enum.KeyCode.F1 then
		setWindow(not windowOpen)
		return
	end
	if not flying then return end
	if UserInputService:GetFocusedTextBox() then return end
	local k = keyMap[input.KeyCode]
	if k then keys[k] = true end
end)

bind(UserInputService.InputEnded, function(input)
	local k = keyMap[input.KeyCode]
	if k then keys[k] = false end
end)

-- احتياط ثاني: ربط بأولوية عالية حتى لو اللعبة تستهلك المفاتيح
ContextActionService:BindActionAtPriority("TSFlyMove", function(_, state, input)
	if not flying then return Enum.ContextActionResult.Pass end
	local k = keyMap[input.KeyCode]
	if not k then return Enum.ContextActionResult.Pass end
	keys[k] = (state == Enum.UserInputState.Begin)
	return Enum.ContextActionResult.Pass
end, false, Enum.ContextActionPriority.High.Value,
	Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
	Enum.KeyCode.Space, Enum.KeyCode.LeftControl, Enum.KeyCode.LeftShift, Enum.KeyCode.Q, Enum.KeyCode.E)

-- لوحة الجوال
if UserInputService.TouchEnabled then
	local pad = new("Frame", {
		Size = UDim2.new(1, -28, 0, 34), Position = UDim2.new(0, 14, 0, 278),
		BackgroundTransparency = 1,
	}, window)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
	}, pad)
	for _, data in ipairs({ { "◀", "left" }, { "▲", "up" }, { "▼", "down" }, { "▶", "right" } }) do
		local b = new("TextButton", {
			Size = UDim2.fromOffset(46, 30), BackgroundColor3 = ROW, BorderSizePixel = 0,
			Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TEXT, Text = data[1], AutoButtonColor = false,
		}, pad)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		bind(b.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.Touch then keys[data[2]] = true end
		end)
		bind(b.InputEnded, function(input)
			if input.UserInputType == Enum.UserInputType.Touch then keys[data[2]] = false end
		end)
	end
end

bind(LocalPlayer.CharacterAdded, function()
	if flying then
		stopFly()
		if setFlySwitch and flySwitchState then
			task.delay(0.6, function() setFlySwitch(false) end)
		end
	end
end)

_G.TopStoreFly = {
	Unload = function()
		pcall(stopFly)
		pcall(function() ContextActionService:UnbindAction("TSFlyMove") end)
		for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
		connections = {}
		if gui then gui:Destroy() end
		_G.TopStoreFly = nil
	end,
}
