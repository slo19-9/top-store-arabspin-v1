--==================================================
-- TOP STORE | FLY V2 + NOCLIP
-- PC + MOBILE
-- Menu: F1
--==================================================

if _G.TopStoreFly and _G.TopStoreFly.Unload then
    pcall(_G.TopStoreFly.Unload)
end

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Speed = 70
local Flying = false
local WindowOpen = false

local Keys = {
    forward = false,
    back = false,
    left = false,
    right = false,
    up = false,
    down = false
}

local Connections = {}
local BodyVelocity
local BodyGyro
local FlyConnection
local Humanoid
local OldPlatformStand

-- Noclip state
local Noclip = false
local NoclipConnection

local function Bind(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(Connections, connection)
    return connection
end

-- GUI
local GUI = Instance.new("ScreenGui")
GUI.Name = "TopStoreFly"
GUI.ResetOnSpawn = false
GUI.DisplayOrder = 9999

local parentOK = pcall(function()
    GUI.Parent = CoreGui
end)

if not parentOK then
    GUI.Parent = Player:WaitForChild("PlayerGui")
end

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(310, 300)
Main.Position = UDim2.new(0.5, -155, 0.5, -150)
Main.BackgroundColor3 = Color3.fromRGB(20, 23, 31)
Main.BorderSizePixel = 0
Main.Visible = false
Main.Parent = GUI

Instance.new("UICorner", Main).CornerRadius =
    UDim.new(0, 14)

local Stroke = Instance.new("UIStroke", Main)
Stroke.Color = Color3.fromRGB(124, 92, 255)

local function MakeLabel(parent, text, size, position)
    local label = Instance.new("TextLabel")
    label.Size = size
    label.Position = position
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(235, 238, 245)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 14
    label.Parent = parent
    return label
end

local function MakeButton(parent, text, size, position)
    local button = Instance.new("TextButton")
    button.Size = size
    button.Position = position
    button.BackgroundColor3 = Color3.fromRGB(40, 45, 58)
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 12
    button.Text = text
    button.AutoButtonColor = true
    button.Parent = parent

    Instance.new("UICorner", button).CornerRadius =
        UDim.new(0, 8)

    return button
end

MakeLabel(
    Main,
    "TOP STORE | FLY",
    UDim2.new(1, 0, 0, 40),
    UDim2.fromOffset(0, 8)
)

local Status = MakeLabel(
    Main,
    "STATUS: IDLE",
    UDim2.new(1, 0, 0, 25),
    UDim2.fromOffset(0, 50)
)

local Toggle = MakeButton(
    Main,
    "ENABLE FLY",
    UDim2.new(1, -30, 0, 40),
    UDim2.fromOffset(15, 85)
)

local SpeedLabel = MakeLabel(
    Main,
    "SPEED: 70",
    UDim2.new(1, 0, 0, 25),
    UDim2.fromOffset(0, 140)
)

local SpeedDown = MakeButton(
    Main, "-", UDim2.fromOffset(45, 35),
    UDim2.fromOffset(75, 170)
)

local SpeedUp = MakeButton(
    Main, "+", UDim2.fromOffset(45, 35),
    UDim2.fromOffset(190, 170)
)

local NoclipButton = MakeButton(
    Main,
    "NOCLIP: OFF",
    UDim2.new(1, -30, 0, 40),
    UDim2.fromOffset(15, 220)
)

local MenuButton = MakeButton(
    GUI,
    "TS",
    UDim2.fromOffset(48, 48),
    UDim2.new(0, 20, 0.5, 0)
)

MenuButton.BackgroundColor3 =
    Color3.fromRGB(124, 92, 255)

-- Mobile controls
local MobilePad = Instance.new("Frame")
MobilePad.Size = UDim2.fromOffset(280, 100)
MobilePad.Position = UDim2.new(0.5, -140, 1, -125)
MobilePad.BackgroundTransparency = 1
MobilePad.Visible = false
MobilePad.Parent = GUI

local MobileButtons = {
    {"W", "forward", 0, 0},
    {"S", "back", 1, 0},
    {"A", "left", 2, 0},
    {"D", "right", 3, 0},
    {"UP", "up", 1, 1},
    {"DOWN", "down", 2, 1}
}

for _, data in ipairs(MobileButtons) do
    local button = MakeButton(
        MobilePad,
        data[1],
        UDim2.fromOffset(62, 38),
        UDim2.fromOffset(data[3] * 70, data[4] * 45)
    )

    Bind(button.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
            Keys[data[2]] = true
        end
    end)

    Bind(button.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
            Keys[data[2]] = false
        end
    end)
end

-- Speed
Bind(SpeedDown.MouseButton1Click, function()
    Speed = math.max(10, Speed - 10)
    SpeedLabel.Text = "SPEED: " .. Speed
end)

Bind(SpeedUp.MouseButton1Click, function()
    Speed = math.min(500, Speed + 10)
    SpeedLabel.Text = "SPEED: " .. Speed
end)

-- Noclip
local function ApplyNoclip()
    local character = Player.Character
    if not character then return end

    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
        end
    end
end

local function EnableNoclip()
    if NoclipConnection then
        NoclipConnection:Disconnect()
    end

    Noclip = true
    NoclipButton.Text = "NOCLIP: ON"
    NoclipButton.BackgroundColor3 = Color3.fromRGB(60, 170, 90)

    ApplyNoclip()

    NoclipConnection = RunService.Stepped:Connect(function()
        if not Noclip then return end
        ApplyNoclip()
    end)
end

local function DisableNoclip()
    Noclip = false

    if NoclipConnection then
        NoclipConnection:Disconnect()
        NoclipConnection = nil
    end

    NoclipButton.Text = "NOCLIP: OFF"
    NoclipButton.BackgroundColor3 = Color3.fromRGB(40, 45, 58)

    local character = Player.Character
    if character then
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = true
            end
        end
    end
end

Bind(NoclipButton.MouseButton1Click, function()
    if Noclip then
        DisableNoclip()
    else
        EnableNoclip()
    end
end)

-- Get character
local function GetCharacter()
    local Character = Player.Character
    if not Character then return end

    local Root = Character:FindFirstChild("HumanoidRootPart")
    local Hum = Character:FindFirstChildOfClass("Humanoid")

    if not Root or not Hum then return end

    return Character, Root, Hum
end

-- Stop fly
local function StopFly()
    Flying = false

    if FlyConnection then
        FlyConnection:Disconnect()
        FlyConnection = nil
    end

    if BodyVelocity then
        BodyVelocity:Destroy()
        BodyVelocity = nil
    end

    if BodyGyro then
        BodyGyro:Destroy()
        BodyGyro = nil
    end

    if Humanoid and Humanoid.Parent then
        Humanoid.PlatformStand = OldPlatformStand or false
        Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end

    Humanoid = nil

    for key in pairs(Keys) do
        Keys[key] = false
    end

    Status.Text = "STATUS: IDLE"
    Toggle.Text = "ENABLE FLY"
    MobilePad.Visible = false
end

-- Start fly
local function StartFly()
    if Flying then return end

    local Character, Root, Hum = GetCharacter()

    if not Root or not Hum then
        Status.Text = "CHARACTER NOT READY"
        return
    end

    Humanoid = Hum
    OldPlatformStand = Hum.PlatformStand

    Flying = true
    Hum.PlatformStand = true

    BodyVelocity = Instance.new("BodyVelocity")
    BodyVelocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    BodyVelocity.P = 1250
    BodyVelocity.Velocity = Vector3.zero
    BodyVelocity.Parent = Root

    BodyGyro = Instance.new("BodyGyro")
    BodyGyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    BodyGyro.P = 3000
    BodyGyro.D = 500
    BodyGyro.CFrame = Root.CFrame
    BodyGyro.Parent = Root

    Status.Text = "STATUS: FLYING"
    Toggle.Text = "DISABLE FLY"

    MobilePad.Visible = UIS.TouchEnabled

    FlyConnection = RunService.RenderStepped:Connect(function()
        if not Flying or not Root.Parent then
            StopFly()
            return
        end

        Camera = workspace.CurrentCamera
        if not Camera then return end

        local Move = Vector3.zero

        local Look = Camera.CFrame.LookVector
        local Right = Camera.CFrame.RightVector

        if Keys.forward then Move += Look end
        if Keys.back then Move -= Look end
        if Keys.right then Move += Right end
        if Keys.left then Move -= Right end
        if Keys.up then Move += Vector3.yAxis end
        if Keys.down then Move -= Vector3.yAxis end

        if Move.Magnitude > 0 then
            BodyVelocity.Velocity = Move.Unit * Speed
        else
            BodyVelocity.Velocity = Vector3.zero
        end

        BodyGyro.CFrame = CFrame.new(
            Root.Position,
            Root.Position + Look
        )
    end)
end

-- Toggle
Bind(Toggle.MouseButton1Click, function()
    if Flying then
        StopFly()
    else
        StartFly()
    end
end)

-- Menu
Bind(MenuButton.MouseButton1Click, function()
    WindowOpen = not WindowOpen
    Main.Visible = WindowOpen
end)

Bind(UIS.InputBegan, function(input, processed)
    if input.KeyCode == Enum.KeyCode.F1 then
        WindowOpen = not WindowOpen
        Main.Visible = WindowOpen
        return
    end

    if processed or not Flying then return end

    local Map = {
        [Enum.KeyCode.W] = "forward",
        [Enum.KeyCode.S] = "back",
        [Enum.KeyCode.A] = "left",
        [Enum.KeyCode.D] = "right",
        [Enum.KeyCode.Space] = "up",
        [Enum.KeyCode.LeftControl] = "down",
        [Enum.KeyCode.LeftShift] = "down"
    }

    local Key = Map[input.KeyCode]
    if Key then Keys[Key] = true end
end)

Bind(UIS.InputEnded, function(input)
    local Map = {
        [Enum.KeyCode.W] = "forward",
        [Enum.KeyCode.S] = "back",
        [Enum.KeyCode.A] = "left",
        [Enum.KeyCode.D] = "right",
        [Enum.KeyCode.Space] = "up",
        [Enum.KeyCode.LeftControl] = "down",
        [Enum.KeyCode.LeftShift] = "down"
    }

    local Key = Map[input.KeyCode]
    if Key then Keys[Key] = false end
end)

Bind(Player.CharacterAdded, function()
    if Flying then
        StopFly()
    end

    -- Re-apply noclip to the fresh character if it was left on
    if Noclip then
        task.wait(0.2)
        ApplyNoclip()
    end
end)

-- Cleanup
_G.TopStoreFly = {
    Unload = function()
        StopFly()
        DisableNoclip()

        for _, connection in ipairs(Connections) do
            pcall(function()
                connection:Disconnect()
            end)
        end

        table.clear(Connections)
        GUI:Destroy()
        _G.TopStoreFly = nil
    end
}

print("[TOP STORE] Fly + Noclip loaded successfully!")
