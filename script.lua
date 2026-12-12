--[[
    ████████╗ ██████╗ ██████╗     ███████╗████████╗ ██████╗ ██████╗ ███████╗
    ╚══██╔══╝██╔═══██╗██╔══██╗    ██╔════╝╚══██╔══╝██╔═══██╗██╔══██╗██╔════╝
       ██║   ██║   ██║██████╔╝    ███████╗   ██║   ██║   ██║██████╔╝█████╗
       ██║   ██║   ██║██╔═══╝     ╚════██║   ██║   ██║   ██║██╔══██╗██╔══╝
       ██║   ╚██████╔╝██║         ███████║   ██║   ╚██████╔╝██║  ██║███████╗
       ╚═╝    ╚═════╝ ╚═╝         ╚══════╝   ╚═╝    ╚═════╝ ╚═╝  ╚═╝╚══════╝

    TOP STORE  ::  v1
    Aimbot / Silent Aim / ESP / Settings
    Discord: https://discord.gg/WP7fPH85rt
    Toggle menu: F1   |   or click the floating TS button
]]

if getgenv().TopStoreV1 and getgenv().TopStoreV1.Unload then
    pcall(getgenv().TopStoreV1.Unload)
end

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local Tween      = game:GetService("TweenService")
local Workspace  = game:GetService("Workspace")
local Lighting   = game:GetService("Lighting")

local LP    = Players.LocalPlayer
local Mouse = LP:GetMouse()
local Camera = Workspace.CurrentCamera

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if Workspace.CurrentCamera then Camera = Workspace.CurrentCamera end
end)

--=============================================================
-- CONFIG
--=============================================================
local Config = {
    aim = {
        enabled    = false,
        key        = Enum.KeyCode.C,
        mode       = "Hold",      -- Hold / Toggle / Always
        fov        = 140,
        smooth     = 6,
        part       = "Head",
        teamCheck  = true,
        wallCheck  = true,
        prediction = 0.12,
        maxDist    = 900,
    },
    silent = {
        enabled    = false,
        key        = Enum.KeyCode.X,
        mode       = "Full",      -- Full / Ray Only / Mouse Hit Only
        always     = false,
        fov        = 160,
        teamCheck  = true,
        wallCheck  = true,
        prediction = 0.12,
        maxDist    = 900,
    },
    esp = {
        enabled    = false,
        box        = true,
        name       = true,
        health     = true,
        distance   = true,
        tracer     = true,
        chams      = true,
        maxDist    = 700,
        teamCheck  = true,
        smooth     = 6,
    },
    ui = {
        watermark    = true,
        notifications = true,
        accent       = Color3.fromRGB(146, 92, 255),
    },
}

local Theme = {
    bg      = Color3.fromRGB(9, 9, 13),
    panel   = Color3.fromRGB(15, 15, 21),
    panel2  = Color3.fromRGB(21, 21, 29),
    stroke  = Color3.fromRGB(34, 34, 46),
    text    = Color3.fromRGB(237, 237, 246),
    dim     = Color3.fromRGB(128, 130, 150),
    accent  = Config.ui.accent,
    green   = Color3.fromRGB(88, 214, 141),
    red     = Color3.fromRGB(255, 86, 96),
}

local DISCORD_URL = "https://discord.gg/WP7fPH85rt"

--=============================================================
-- STATE
--=============================================================
local Connections = {}
local bind = function(sig, fn)
    local c = sig:Connect(fn)
    table.insert(Connections, c)
    return c
end

local MenuOpen      = false
local AimKeyDown    = false
local AimToggled    = false
local SilentKeyDown = false
local SilentToggled = false
local AwaitingKey   = nil

-- silent aim shared data
local SilentCF, SilentHit, SilentRay, SilentPart
local Bypass = false

local AccentRegistry = {}
local function registerAccent(inst, prop)
    table.insert(AccentRegistry, { inst = inst, prop = prop })
end

--=============================================================
-- SMALL UTILS
--=============================================================
local function mk(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props) do
        inst[k] = v
    end
    if parent then inst.Parent = parent end
    return inst
end

local function corner(inst, r)
    mk("UICorner", { CornerRadius = UDim.new(0, r or 8) }, inst)
    return inst
end

local function strokeOf(inst, color, thick, trans)
    return mk("UIStroke", {
        Color = color or Theme.stroke,
        Thickness = thick or 1,
        Transparency = trans or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, inst)
end

local function pad(inst, p)
    return mk("UIPadding", {
        PaddingLeft = UDim.new(0, p), PaddingRight = UDim.new(0, p),
        PaddingTop = UDim.new(0, p), PaddingBottom = UDim.new(0, p),
    }, inst)
end

local function listLayout(inst, gap)
    return mk("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, gap or 6),
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
    }, inst)
end

local function realCameraCFrame()
    Bypass = true
    local cf = Camera.CFrame
    Bypass = false
    return cf
end

--=============================================================
-- GUI ROOT
--=============================================================
local Root = mk("ScreenGui", {
    Name = "TopStore_v1",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 9999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, game:GetService("CoreGui"))

local NotifHolder = mk("Frame", {
    Name = "Notifications",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -14, 0, 14),
    Size = UDim2.fromOffset(260, 300),
    BackgroundTransparency = 1,
    ZIndex = 50,
}, Root)
listLayout(NotifHolder, 6)

local function notify(title, text, dur)
    if not Config.ui.notifications then return end
    local card = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundColor3 = Theme.panel2,
        BackgroundTransparency = 0.08,
        ZIndex = 51,
    }, NotifHolder)
    corner(card, 8)
    strokeOf(card, Theme.accent, 1, 0.55)
    pad(card, 8)

    local accent = mk("Frame", {
        Size = UDim2.new(0, 3, 1, -12),
        Position = UDim2.new(0, 0, 0, 6),
        BackgroundColor3 = Theme.accent,
        BorderSizePixel = 0,
    }, card)
    corner(accent, 2)

    mk("TextLabel", {
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -14, 0, 16),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = Theme.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = title,
    }, card)

    mk("TextLabel", {
        Position = UDim2.new(0, 10, 0, 18),
        Size = UDim2.new(1, -14, 0, 18),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextColor3 = Theme.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        Text = text,
    }, card)

    card.BackgroundTransparency = 1
    Tween:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 0.08 }):Play()

    task.delay(dur or 3, function()
        local t = Tween:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 1 })
        t:Play()
        t.Completed:Wait()
        card:Destroy()
    end)
end

--=============================================================
-- FLOATING TOGGLE BUTTON
--=============================================================
local FloatBtn = mk("TextButton", {
    Name = "ToggleButton",
    AnchorPoint = Vector2.new(0, 0),
    Position = UDim2.new(0, 24, 0.5, -26),
    Size = UDim2.fromOffset(52, 52),
    BackgroundColor3 = Theme.panel,
    AutoButtonColor = false,
    Text = "",
    ZIndex = 40,
}, Root)
corner(FloatBtn, 26)
strokeOf(FloatBtn, Theme.accent, 1, 0.35)
mk("UIGradient", {
    Color = ColorSequence.new(Theme.accent, Color3.fromRGB(70, 40, 160)),
    Rotation = 45,
    Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(1, 1) }),
}, FloatBtn)

mk("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 17,
    TextColor3 = Theme.text,
    Text = "TS",
}, FloatBtn)
mk("TextLabel", {
    Position = UDim2.new(0, 0, 1, 4),
    Size = UDim2.new(1, 0, 0, 12),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium,
    TextSize = 9,
    TextColor3 = Theme.dim,
    Text = "F1",
}, FloatBtn)

--=============================================================
-- MAIN WINDOW
--=============================================================
local Main = mk("Frame", {
    Name = "Window",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(628, 404),
    BackgroundColor3 = Theme.bg,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Visible = false,
    ZIndex = 20,
}, Root)
corner(Main, 12)
strokeOf(Main, Theme.stroke, 1, 0)
mk("UIGradient", {
    Color = ColorSequence.new(Color3.fromRGB(16, 16, 23), Color3.fromRGB(8, 8, 12)),
    Rotation = 90,
}, Main)

-- glow behind window
local Glow = mk("ImageLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(1, 120, 1, 120),
    BackgroundTransparency = 1,
    Image = "rbxassetid://1316045217",
    ImageTransparency = 0.72,
    ImageColor3 = Theme.accent,
    ZIndex = 19,
}, Main.Parent)
Glow.Parent = Root
Glow.Visible = false

-- header
local Header = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 46),
    BackgroundColor3 = Theme.panel,
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
    ZIndex = 21,
}, Main)

mk("Frame", {
    Position = UDim2.new(0, 0, 1, -1),
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Theme.stroke,
    BorderSizePixel = 0,
}, Header)

mk("TextLabel", {
    Position = UDim2.new(0, 16, 0, 12),
    Size = UDim2.new(0, 200, 0, 22),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    TextColor3 = Theme.text,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "TOP STORE",
}, Header)

local verTag = mk("TextLabel", {
    Position = UDim2.new(0, 106, 0, 14),
    Size = UDim2.fromOffset(26, 16),
    BackgroundColor3 = Theme.accent,
    BackgroundTransparency = 0.82,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = Theme.text,
    Text = "v1",
}, Header)
corner(verTag, 4)

mk("TextLabel", {
    Position = UDim2.new(0, 138, 0, 14),
    Size = UDim2.new(0, 220, 0, 18),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextColor3 = Theme.dim,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "universal  ·  aim / silent / esp",
}, Header)

local CloseBtn = mk("TextButton", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -12, 0.5, 0),
    Size = UDim2.fromOffset(26, 26),
    BackgroundColor3 = Theme.panel2,
    AutoButtonColor = false,
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    TextColor3 = Theme.dim,
    Text = "✕",
}, Header)
corner(CloseBtn, 6)

-- sidebar
local Sidebar = mk("Frame", {
    Size = UDim2.new(0, 150, 1, -78),
    Position = UDim2.new(0, 0, 0, 46),
    BackgroundColor3 = Theme.panel,
    BackgroundTransparency = 0.55,
    BorderSizePixel = 0,
}, Main)
mk("Frame", {
    Position = UDim2.new(1, -1, 0, 0),
    Size = UDim2.new(0, 1, 1, 0),
    BackgroundColor3 = Theme.stroke,
    BorderSizePixel = 0,
}, Sidebar)

local TabHolder = mk("Frame", {
    Size = UDim2.new(1, -20, 1, -60),
    Position = UDim2.new(0, 10, 0, 10),
    BackgroundTransparency = 1,
}, Sidebar)
listLayout(TabHolder, 4)

-- footer (discord)
local Footer = mk("Frame", {
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 0, 1, 0),
    Size = UDim2.new(0, 150, 0, 32),
    BackgroundTransparency = 1,
}, Sidebar)

local DiscRow = mk("TextButton", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.new(1, -18, 0, 24),
    BackgroundTransparency = 1,
    AutoButtonColor = false,
    Text = "",
}, Footer)

local DiscIconBG = mk("Frame", {
    Position = UDim2.new(0, 0, 0.5, -8),
    Size = UDim2.fromOffset(16, 16),
    BackgroundColor3 = Color3.fromRGB(88, 101, 242),
    BorderSizePixel = 0,
}, DiscRow)
corner(DiscIconBG, 4)
mk("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = Color3.new(1, 1, 1),
    Text = "D",
}, DiscIconBG)
mk("ImageLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Image = "rbxassetid://5348707020",
    ScaleType = Enum.ScaleType.Fit,
}, DiscIconBG)

mk("TextLabel", {
    Position = UDim2.new(0, 22, 0, 0),
    Size = UDim2.new(1, -22, 1, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium,
    TextSize = 11,
    TextColor3 = Theme.text,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "top store",
}, DiscRow)

DiscRow.MouseEnter:Connect(function() DiscRow.Text = "" end)
DiscRow.MouseButton1Click:Connect(function()
    pcall(function() setclipboard(DISCORD_URL) end)
    notify("Discord", "Link copied: " .. DISCORD_URL, 4)
end)

-- content area
local ContentHolder = mk("Frame", {
    Position = UDim2.new(0, 150, 0, 46),
    Size = UDim2.new(1, -150, 1, -46),
    BackgroundTransparency = 1,
}, Main)

local Pages = {}
local TabButtons = {}
local function makePage(name)
    local sc = mk("ScrollingFrame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.stroke,
        Visible = false,
    }, ContentHolder)
    pad(sc, 12)
    listLayout(sc, 6)
    Pages[name] = sc
    return sc
end

local function makeTab(name, icon)
    local btn = mk("TextButton", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = Theme.accent,
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Text = "",
        Name = name,
    }, TabHolder)
    corner(btn, 7)

    local bar = mk("Frame", {
        Position = UDim2.new(0, 0, 0, 7),
        Size = UDim2.new(0, 2, 0, 18),
        BackgroundColor3 = Theme.accent,
        BorderSizePixel = 0,
        Visible = false,
    }, btn)
    corner(bar, 2)

    mk("TextLabel", {
        Position = UDim2.new(0, 12, 0, 0),
        Size = UDim2.fromOffset(16, 32),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = Theme.accent,
        Text = icon,
    }, btn)

    local lbl = mk("TextLabel", {
        Position = UDim2.new(0, 32, 0, 0),
        Size = UDim2.new(1, -40, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = Theme.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = name,
    }, btn)

    btn.MouseEnter:Connect(function()
        if Pages[CurrentTab] ~= Pages[name] then
            Tween:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0.92 }):Play()
        end
    end)
    btn.MouseLeave:Connect(function()
        if Pages[CurrentTab] ~= Pages[name] then
            Tween:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
        end
    end)

    TabButtons[name] = { btn = btn, bar = bar, lbl = lbl }
    return btn
end

local CurrentTab = "Aimbot"
local function selectTab(name)
    CurrentTab = name
    for tabName, data in pairs(TabButtons) do
        local active = tabName == name
        data.bar.Visible = active
        Tween:Create(data.btn, TweenInfo.new(0.15), { BackgroundTransparency = active and 0.88 or 1 }):Play()
        data.lbl.TextColor3 = active and Theme.text or Theme.dim
        Pages[tabName].Visible = active
    end
end

--=============================================================
-- CONTROL WIDGETS
--=============================================================
local function section(parent, text)
    local holder = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 22),
        BackgroundTransparency = 1,
    }, parent)
    mk("TextLabel", {
        Size = UDim2.new(0, 200, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = Theme.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = string.upper(text),
    }, holder)
    mk("Frame", {
        Position = UDim2.new(0, 120, 0.5, 0),
        Size = UDim2.new(1, -120, 0, 1),
        BackgroundColor3 = Theme.stroke,
        BorderSizePixel = 0,
    }, holder)
end

local function rowFrame(parent)
    local r = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = Theme.panel2,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
    }, parent)
    corner(r, 7)
    return r
end

local function labelIn(parent, text)
    return mk("TextLabel", {
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -70, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = Theme.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = text,
    }, parent)
end

local function toggle(parent, text, default, callback)
    local r = rowFrame(parent)
    labelIn(r, text)

    local state = default and true or false
    local track = mk("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(30, 15),
        BackgroundColor3 = state and Theme.accent or Theme.stroke,
        BorderSizePixel = 0,
    }, r)
    corner(track, 8)
    local knob = mk("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = state and UDim2.new(1, -13, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
        Size = UDim2.fromOffset(11, 11),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, track)
    corner(knob, 6)

    local btn = mk("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
    }, r)

    local api = {}
    function api.Set(v)
        state = v and true or false
        Tween:Create(track, TweenInfo.new(0.15), {
            BackgroundColor3 = state and Theme.accent or Theme.stroke,
        }):Play()
        Tween:Create(knob, TweenInfo.new(0.15), {
            Position = state and UDim2.new(1, -13, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
        }):Play()
    end
    function api.Get() return state end

    btn.MouseButton1Click:Connect(function()
        state = not state
        api.Set(state)
        if callback then callback(state) end
    end)
    return api
end

local function slider(parent, text, min, max, default, callback, format)
    local holder = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = Theme.panel2,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
    }, parent)
    corner(holder, 7)

    local lbl = mk("TextLabel", {
        Position = UDim2.new(0, 10, 0, 4),
        Size = UDim2.new(1, -70, 0, 14),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = Theme.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = text,
    }, holder)

    local valLbl = mk("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -10, 0, 4),
        Size = UDim2.new(0, 60, 0, 14),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = Theme.accent,
        TextXAlignment = Enum.TextXAlignment.Right,
        Text = "",
    }, holder)

    local track = mk("Frame", {
        Position = UDim2.new(0, 10, 0, 26),
        Size = UDim2.new(1, -20, 0, 4),
        BackgroundColor3 = Theme.stroke,
        BorderSizePixel = 0,
    }, holder)
    corner(track, 3)

    local fill = mk("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = Theme.accent,
        BorderSizePixel = 0,
    }, track)
    corner(fill, 3)
    registerAccent(fill, "BackgroundColor3")

    local knob = mk("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(11, 11),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 3,
    }, track)
    corner(knob, 6)

    local value = default
    local fmt = format or function(v) return tostring(math.floor(v)) end

    local api = {}
    local function render()
        local pct = (value - min) / (max - min)
        pct = math.clamp(pct, 0, 1)
        fill.Size = UDim2.new(pct, 0, 1, 0)
        knob.Position = UDim2.new(pct, 0, 0.5, 0)
        valLbl.Text = fmt(value)
    end

    function api.Set(v)
        value = math.clamp(v, min, max)
        render()
        if callback then callback(value) end
    end
    function api.Get() return value end

    local dragging = false
    local function applyFromX(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        api.Set(min + (max - min) * rel)
    end

    local grab = mk("TextButton", {
        Position = UDim2.new(0, 0, 0, 16),
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        Text = "",
    }, holder)

    grab.MouseButton1Down:Connect(function()
        dragging = true
        applyFromX(Mouse.X)
    end)
    bind(UIS.InputChanged, function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            applyFromX(input.Position.X)
        end
    end)
    bind(UIS.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)

    render()
    api.Set(value)
    return api
end

local function dropdown(parent, text, options, default, callback)
    local r = rowFrame(parent)
    labelIn(r, text)

    local current = default or options[1]
    local display = mk("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.new(0, 100, 0, 20),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = Theme.accent,
        TextXAlignment = Enum.TextXAlignment.Right,
        Text = current,
    }, r)
    registerAccent(display, "TextColor3")

    local btn = mk("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
    }, r)

    local popup
    btn.MouseButton1Click:Connect(function()
        if popup then popup:Destroy(); popup = nil; return end

        popup = mk("Frame", {
            Position = UDim2.fromOffset(r.AbsolutePosition.X - Main.AbsolutePosition.X + 6,
                r.AbsolutePosition.Y - Main.AbsolutePosition.Y + 32),
            Size = UDim2.fromOffset(160, #options * 24 + 8),
            BackgroundColor3 = Theme.panel,
            BorderSizePixel = 0,
            ZIndex = 30,
        }, Main)
        corner(popup, 7)
        strokeOf(popup, Theme.stroke, 1, 0)
        pad(popup, 4)
        listLayout(popup, 2)

        for _, opt in ipairs(options) do
            local ob = mk("TextButton", {
                Size = UDim2.new(1, 0, 0, 20),
                BackgroundColor3 = Theme.panel2,
                BackgroundTransparency = 0.5,
                AutoButtonColor = false,
                Font = Enum.Font.GothamMedium,
                TextSize = 11,
                TextColor3 = Theme.text,
                Text = opt,
                ZIndex = 31,
            }, popup)
            corner(ob, 5)
            ob.MouseEnter:Connect(function()
                Tween:Create(ob, TweenInfo.new(0.1), { BackgroundTransparency = 0.15 }):Play()
            end)
            ob.MouseLeave:Connect(function()
                Tween:Create(ob, TweenInfo.new(0.1), { BackgroundTransparency = 0.5 }):Play()
            end)
            ob.MouseButton1Click:Connect(function()
                current = opt
                display.Text = opt
                if popup then popup:Destroy(); popup = nil end
                if callback then callback(opt) end
            end)
        end
    end)

    local api = {}
    function api.Set(v) current = v; display.Text = v; if callback then callback(v) end end
    function api.Get() return current end
    return api
end

local function keybind(parent, text, default, callback)
    local r = rowFrame(parent)
    labelIn(r, text)

    local btn = mk("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(64, 20),
        BackgroundColor3 = Theme.panel,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = Theme.accent,
        Text = default.Name,
    }, r)
    corner(btn, 5)
    strokeOf(btn, Theme.stroke, 1, 0)
    registerAccent(btn, "TextColor3")

    local key = default
    btn.MouseButton1Click:Connect(function()
        AwaitingKey = function(k)
            key = k
            btn.Text = k.Name
            btn.TextColor3 = Theme.text
            if callback then callback(k) end
            task.delay(0.15, function() btn.TextColor3 = Theme.accent end)
        end
        btn.Text = "..."
    end)

    local api = {}
    function api.Set(k) key = k; btn.Text = k.Name; if callback then callback(k) end end
    function api.Get() return key end
    return api
end

local function button(parent, text, callback, accent)
    local b = mk("TextButton", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundColor3 = accent and Theme.accent or Theme.panel2,
        BackgroundTransparency = accent and 0.15 or 0.4,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = Theme.text,
        Text = text,
    }, parent)
    corner(b, 7)
    if accent then registerAccent(b, "BackgroundColor3") end
    b.MouseEnter:Connect(function()
        Tween:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.05 }):Play()
    end)
    b.MouseLeave:Connect(function()
        Tween:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = accent and 0.15 or 0.4 }):Play()
    end)
    b.MouseButton1Click:Connect(function()
        if callback then callback() end
    end)
    return b
end

--=============================================================
-- PAGE: AIMBOT
--=============================================================
local AimPage = makePage("Aimbot")
makeTab("Aimbot", "A")

section(AimPage, "Main")
toggle(AimPage, "Aimbot Enabled", Config.aim.enabled, function(v)
    Config.aim.enabled = v
    notify("Aimbot", v and "Enabled" or "Disabled", 1.5)
end)
keybind(AimPage, "Aim Key", Config.aim.key, function(k) Config.aim.key = k end)
dropdown(AimPage, "Trigger Mode", { "Hold", "Toggle", "Always" }, Config.aim.mode, function(v)
    Config.aim.mode = v
end)
slider(AimPage, "FOV", 20, 600, Config.aim.fov, function(v) Config.aim.fov = v end)
slider(AimPage, "Smoothing", 1, 20, Config.aim.smooth, function(v) Config.aim.smooth = v end)

section(AimPage, "Target")
dropdown(AimPage, "Target Part", { "Head", "HumanoidRootPart", "Nearest" }, Config.aim.part, function(v)
    Config.aim.part = v
end)
toggle(AimPage, "Team Check", Config.aim.teamCheck, function(v) Config.aim.teamCheck = v end)
toggle(AimPage, "Wall Check", Config.aim.wallCheck, function(v) Config.aim.wallCheck = v end)
slider(AimPage, "Prediction", 0, 100, Config.aim.prediction * 100, function(v)
    Config.aim.prediction = v / 100
end, function(v) return string.format("%.0f%%", v) end)
slider(AimPage, "Max Distance", 50, 2000, Config.aim.maxDist, function(v) Config.aim.maxDist = v end)

--=============================================================
-- PAGE: SILENT AIM
--=============================================================
local SilentPage = makePage("Silent")
makeTab("Silent", "S")

section(SilentPage, "Silent Aim")
toggle(SilentPage, "Silent Aim Enabled", Config.silent.enabled, function(v)
    Config.silent.enabled = v
    notify("Silent Aim", v and "Enabled" or "Disabled", 1.5)
end)
keybind(SilentPage, "Silent Key", Config.silent.key, function(k) Config.silent.key = k end)
dropdown(SilentPage, "Hook Mode", { "Full", "Ray Only", "Mouse Hit Only" }, Config.silent.mode, function(v)
    Config.silent.mode = v
end)
toggle(SilentPage, "Always Active", Config.silent.always, function(v) Config.silent.always = v end)

section(SilentPage, "Target")
slider(SilentPage, "Silent FOV", 20, 800, Config.silent.fov, function(v) Config.silent.fov = v end)
toggle(SilentPage, "Team Check", Config.silent.teamCheck, function(v) Config.silent.teamCheck = v end)
toggle(SilentPage, "Wall Check", Config.silent.wallCheck, function(v) Config.silent.wallCheck = v end)
slider(SilentPage, "Prediction", 0, 100, Config.silent.prediction * 100, function(v)
    Config.silent.prediction = v / 100
end, function(v) return string.format("%.0f%%", v) end)
slider(SilentPage, "Max Distance", 50, 2000, Config.silent.maxDist, function(v) Config.silent.maxDist = v end)
button(SilentPage, "Reinstall Hooks", function()
    installHooks()
    notify("Silent Aim", "Hooks reinstalled", 2)
end)

--=============================================================
-- PAGE: ESP
--=============================================================
local ESPPage = makePage("ESP")
makeTab("ESP", "E")

section(ESPPage, "Visuals")
toggle(ESPPage, "ESP Enabled", Config.esp.enabled, function(v)
    Config.esp.enabled = v
    if not v then clearAllESP() end
    notify("ESP", v and "Enabled" or "Disabled", 1.5)
end)
toggle(ESPPage, "Box", Config.esp.box, function(v) Config.esp.box = v end)
toggle(ESPPage, "Name", Config.esp.name, function(v) Config.esp.name = v end)
toggle(ESPPage, "Health Bar", Config.esp.health, function(v) Config.esp.health = v end)
toggle(ESPPage, "Distance", Config.esp.distance, function(v) Config.esp.distance = v end)
toggle(ESPPage, "Tracer", Config.esp.tracer, function(v) Config.esp.tracer = v end)
toggle(ESPPage, "Chams", Config.esp.chams, function(v) Config.esp.chams = v end)

section(ESPPage, "Filter")
slider(ESPPage, "Max Distance", 50, 3000, Config.esp.maxDist, function(v) Config.esp.maxDist = v end)
toggle(ESPPage, "Team Check", Config.esp.teamCheck, function(v) Config.esp.teamCheck = v end)
slider(ESPPage, "Smoothing", 1, 15, Config.esp.smooth, function(v) Config.esp.smooth = v end)

--=============================================================
-- PAGE: SETTINGS / CREDITS
--=============================================================
local SetPage = makePage("Settings")
makeTab("Settings", "S")

section(SetPage, "Appearance")
local colorRow = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 30),
    BackgroundTransparency = 1,
}, SetPage)
mk("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, colorRow)

local palette = {
    Color3.fromRGB(146, 92, 255),
    Color3.fromRGB(70, 160, 255),
    Color3.fromRGB(255, 86, 96),
    Color3.fromRGB(88, 214, 141),
    Color3.fromRGB(255, 196, 74),
    Color3.fromRGB(255, 120, 200),
}
for _, col in ipairs(palette) do
    local sw = mk("TextButton", {
        Size = UDim2.fromOffset(26, 26),
        BackgroundColor3 = col,
        AutoButtonColor = false,
        Text = "",
    }, colorRow)
    corner(sw, 6)
    sw.MouseButton1Click:Connect(function()
        Theme.accent = col
        Config.ui.accent = col
        for _, entry in ipairs(AccentRegistry) do
            pcall(function() entry.inst[entry.prop] = col end)
        end
        strokeOf(FloatBtn, Theme.accent, 1, 0.35)
        local g = FloatBtn:FindFirstChildOfClass("UIGradient")
        if g then g.Color = ColorSequence.new(col, Color3.fromRGB(70, 40, 160)) end
        Glow.ImageColor3 = col
        for _, d in pairs(TabButtons) do d.lbl.TextColor3 = Theme.dim end
    end)
end

toggle(SetPage, "Watermark", Config.ui.watermark, function(v)
    Config.ui.watermark = v
    Watermark.Visible = v
end)
toggle(SetPage, "Notifications", Config.ui.notifications, function(v)
    Config.ui.notifications = v
end)

section(SetPage, "Credits")
local creditBox = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 62),
    BackgroundColor3 = Theme.panel2,
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
}, SetPage)
corner(creditBox, 8)

mk("TextLabel", {
    Position = UDim2.new(0, 10, 0, 8),
    Size = UDim2.new(1, -20, 0, 16),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    TextColor3 = Theme.text,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "TOP STORE  ·  v1",
}, creditBox)

mk("TextLabel", {
    Position = UDim2.new(0, 10, 0, 26),
    Size = UDim2.new(1, -20, 0, 16),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextColor3 = Theme.dim,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "صنع بواسطة Top Store  ·  حقوق محفوظة",
}, creditBox)

local credDisc = mk("TextButton", {
    Position = UDim2.new(0, 10, 0, 42),
    Size = UDim2.new(0, 110, 0, 16),
    BackgroundTransparency = 1,
    AutoButtonColor = false,
    Text = "",
}, creditBox)

local cIcon = mk("Frame", {
    Size = UDim2.fromOffset(14, 14),
    BackgroundColor3 = Color3.fromRGB(88, 101, 242),
    BorderSizePixel = 0,
}, credDisc)
corner(cIcon, 3)
mk("ImageLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Image = "rbxassetid://5348707020",
    ScaleType = Enum.ScaleType.Fit,
}, cIcon)

mk("TextLabel", {
    Position = UDim2.new(0, 19, 0, 0),
    Size = UDim2.new(1, -19, 1, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(140, 160, 255),
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "top store",
}, credDisc)

credDisc.MouseButton1Click:Connect(function()
    pcall(function() setclipboard(DISCORD_URL) end)
    notify("Discord", DISCORD_URL, 4)
end)

button(SetPage, "Join Discord", function()
    pcall(function() setclipboard(DISCORD_URL) end)
    notify("Discord", "Link copied — paste in your browser", 4)
end, true)

section(SetPage, "Session")
button(SetPage, "Unload Script", function()
    if getgenv().TopStoreV1 then getgenv().TopStoreV1.Unload() end
end)

--=============================================================
-- WATERMARK
--=============================================================
local Watermark = mk("TextLabel", {
    Position = UDim2.new(0, 14, 0, 14),
    Size = UDim2.fromOffset(200, 18),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextColor3 = Theme.text,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "TOP STORE  |  v1",
    ZIndex = 10,
}, Root)
mk("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.6 }, Watermark)

bind(RunService.RenderStepped, function()
    if Config.ui.watermark then
        Watermark.Text = string.format("TOP STORE  |  v1  |  aim:%s  silent:%s  esp:%s",
            Config.aim.enabled and "ON" or "off",
            Config.silent.enabled and "ON" or "off",
            Config.esp.enabled and "ON" or "off")
    end
end)

--=============================================================
-- FOV CIRCLE
--=============================================================
local FovCircle = mk("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(280, 280),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 5,
}, Root)
corner(FovCircle, 999)
local fovStroke = strokeOf(FovCircle, Theme.accent, 1, 0.35)

--=============================================================
-- PLAYER HELPERS
--=============================================================
local function getChar(plr)
    local c = plr.Character
    if not c then return nil end
    local hum = c:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end
    return c, hum
end

local function isSameTeam(plr)
    if not Config.aim.teamCheck then return false end
    local lp = LP.Team
    return lp ~= nil and plr.Team == lp
end

local function rayParams(exclude)
    local rp = RaycastParams.new()
    local ok = pcall(function() rp.FilterType = Enum.RaycastFilterType.Exclude end)
    if not ok then rp.FilterType = Enum.RaycastFilterType.Blacklist end
    rp.FilterDescendantsInstances = exclude
    rp.IgnoreWater = true
    return rp
end

local function hasLineOfSight(origin, targetPos, char)
    local params = rayParams({ LP.Character, Camera })
    local ok, hit = pcall(function()
        return Workspace:Raycast(origin, targetPos - origin, params)
    end)
    if not ok or not hit then return true end
    return hit.Instance:IsDescendantOf(char)
end

local function pickPart(char, mode)
    if mode == "HumanoidRootPart" then
        return char:FindFirstChild("HumanoidRootPart")
    end
    if mode == "Head" then
        return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    end
    local best, bestDist
    local origin = realCameraCFrame().Position
    for _, p in ipairs(char:GetChildren()) do
        if p:IsA("BasePart") then
            local d = (p.Position - origin).Magnitude
            if not bestDist or d < bestDist then
                best = p
                bestDist = d
            end
        end
    end
    return best
end

-- returns part, worldPosition
local function findTarget(fov, teamCheck, wallCheck, maxDist, partMode, prediction)
    local camCF = realCameraCFrame()
    local origin = camCF.Position
    local viewport = Camera.ViewportSize
    local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
    local best, bestScreen, bestPos, bestDist

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local char = getChar(plr)
            if char then
                local skipTeam = false
                if teamCheck and LP.Team and plr.Team == LP.Team then skipTeam = true end
                if not skipTeam then
                    local part = pickPart(char, partMode)
                    if part then
                        local dist = (part.Position - origin).Magnitude
                        if dist <= maxDist then
                            local pos = part.Position
                            local vel = part.AssemblyLinearVelocity
                            pos = pos + vel * prediction * (dist / 90)
                            local screen, onScreen = Camera:WorldToViewportPoint(pos)
                            if onScreen and screen.Z > 0 then
                                local sp = Vector2.new(screen.X, screen.Y)
                                local delta = (sp - center).Magnitude
                                if delta <= fov then
                                    if not bestScreen or delta < bestScreen then
                                        if not wallCheck or hasLineOfSight(origin, pos, char) then
                                            best, bestScreen, bestPos, bestDist = part, delta, pos, dist
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best, bestPos, bestDist
end

--=============================================================
-- METATABLE HOOKS (silent aim core)
--=============================================================
local MT = getrawmetatable and getrawmetatable(game)
local HooksReady = false
local OldIndex, OldNamecall

function installHooks()
    if HooksReady or not MT then return end
    pcall(setreadonly, MT, false)
    OldIndex = MT.__index
    OldNamecall = MT.__namecall

    MT.__index = function(self, key)
        if not Bypass and Config.silent.enabled then
            if self == Camera then
                if key == "CFrame" and Config.silent.mode ~= "Mouse Hit Only" and SilentCF then
                    return SilentCF
                end
            elseif self == Mouse then
                if Config.silent.mode ~= "Ray Only" then
                    if key == "Hit" and SilentHit then return SilentHit end
                    if key == "Target" and SilentPart then return SilentPart end
                end
            end
        end
        return OldIndex(self, key)
    end

    MT.__namecall = newcclosure(function(self, ...)
        if not Bypass and Config.silent.enabled and SilentRay and self == Camera then
            local method = getnamecallmethod()
            if method == "ScreenPointToRay" or method == "ViewportPointToRay" then
                return SilentRay
            end
        end
        return OldNamecall(self, ...)
    end)

    pcall(setreadonly, MT, true)
    HooksReady = true
end

installHooks()

--=============================================================
-- ESP
--=============================================================
local EspHolder = mk("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ZIndex = 4,
}, Root)

local ESP = {}
local function ensureESP(plr)
    if ESP[plr] then return ESP[plr] end
    local data = {}

    data.box = mk("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 4,
    }, EspHolder)
    corner(data.box, 2)
    data.stroke = strokeOf(data.box, Theme.accent, 1, 0.15)

    data.name = mk("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 1),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = Color3.new(1, 1, 1),
        Visible = false,
        ZIndex = 5,
        Text = "",
    }, EspHolder)
    mk("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.4 }, data.name)

    data.dist = mk("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        TextSize = 10,
        TextColor3 = Theme.dim,
        Visible = false,
        ZIndex = 5,
        Text = "",
    }, EspHolder)
    mk("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.5 }, data.dist)

    data.hpBack = mk("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = Color3.fromRGB(20, 20, 26),
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 5,
    }, EspHolder)
    corner(data.hpBack, 2)
    data.hpFill = mk("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Theme.green,
        BorderSizePixel = 0,
    }, data.hpBack)
    corner(data.hpFill, 2)

    data.tracer = mk("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = Theme.accent,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 3,
    }, EspHolder)
    data.tracer.BackgroundTransparency = 0.35

    data.pos = nil
    data.size = nil
    data.highlight = nil

    ESP[plr] = data
    return data
end

local function clearESP(plr)
    local d = ESP[plr]
    if not d then return end
    for _, inst in pairs({ d.box, d.name, d.dist, d.hpBack, data and nil or nil }) do
        if inst and inst.Destroy then inst:Destroy() end
    end
    if d.tracer then d.tracer:Destroy() end
    if d.highlight then d.highlight:Destroy() end
    ESP[plr] = nil
end

function clearAllESP()
    for plr in pairs(ESP) do
        clearESP(plr)
    end
end

bind(Players.PlayerRemoving, function(plr)
    local d = ESP[plr]
    if d then
        if d.highlight then d.highlight:Destroy() end
        if d.box then d.box:Destroy() end
        if d.name then d.name:Destroy() end
        if d.dist then d.dist:Destroy() end
        if d.hpBack then d.hpBack:Destroy() end
        if d.tracer then d.tracer:Destroy() end
        ESP[plr] = nil
    end
end)

--=============================================================
-- MAIN LOOP
--=============================================================
local lastSilentActive = false

bind(RunService.RenderStepped, function(dt)
    local camCF = realCameraCFrame()
    local origin = camCF.Position
    local viewport = Camera.ViewportSize

    -- FOV circle
    local showFov = Config.aim.enabled or Config.silent.enabled
    FovCircle.Visible = showFov
    if showFov then
        local radius = math.max(Config.aim.enabled and Config.aim.fov or 0, Config.silent.enabled and Config.silent.fov or 0)
        FovCircle.Size = UDim2.fromOffset(radius * 2, radius * 2)
        fovStroke.Color = Theme.accent
    end

    -- ---------- AIMBOT ----------
    local aimActive = Config.aim.enabled and (Config.aim.mode == "Always"
        or (Config.aim.mode == "Hold" and AimKeyDown)
        or (Config.aim.mode == "Toggle" and AimToggled))

    if aimActive and LP.Character and LP.Character:FindFirstChildOfClass("Humanoid") then
        local part, pos = findTarget(Config.aim.fov, Config.aim.teamCheck, Config.aim.wallCheck,
            Config.aim.maxDist, Config.aim.part, Config.aim.prediction)
        if part and pos then
            local desired = CFrame.lookAt(origin, pos)
            local alpha = math.clamp(dt * (1 / math.max(Config.aim.smooth, 1)) * 9, 0, 1)
            Camera.CFrame = camCF:Lerp(desired, alpha)
            camCF = Camera.CFrame
            origin = camCF.Position
        end
    end

    -- ---------- SILENT AIM ----------
    local silentActive = Config.silent.enabled and (Config.silent.always
        or SilentKeyDown or SilentToggled)

    if silentActive and LP.Character and LP.Character:FindFirstChildOfClass("Humanoid") then
        local part, pos = findTarget(Config.silent.fov, Config.silent.teamCheck, Config.silent.wallCheck,
            Config.silent.maxDist, "Head", Config.silent.prediction)
        if part and pos then
            SilentPart = part
            SilentCF = CFrame.lookAt(origin, pos)
            SilentHit = CFrame.lookAt(origin, pos)
            SilentRay = Ray.new(origin, (pos - origin).Unit * 5000)
        else
            SilentPart, SilentCF, SilentHit, SilentRay = nil, nil, nil, nil
        end
    elseif lastSilentActive then
        SilentPart, SilentCF, SilentHit, SilentRay = nil, nil, nil, nil
    end
    lastSilentActive = silentActive

    -- ---------- ESP ----------
    if Config.esp.enabled then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                local char, hum = getChar(plr)
                local data = ESP[plr]
                local valid = char ~= nil

                if valid and Config.esp.teamCheck and LP.Team and plr.Team == LP.Team then
                    valid = false
                end

                if valid then
                    local root = char:FindFirstChild("HumanoidRootPart")
                    local head = char:FindFirstChild("Head") or root
                    if root and head then
                        local dist = (root.Position - origin).Magnitude
                        if dist <= Config.esp.maxDist then
                            data = ensureESP(plr)

                            local topW = head.Position + Vector3.new(0, 0.55, 0)
                            local botW = root.Position - Vector3.new(0, root.Size.Y * 0.5 + 1.1, 0)
                            local top, topOn = Camera:WorldToViewportPoint(topW)
                            local bot, botOn = Camera:WorldToViewportPoint(botW)

                            if topOn and botOn and top.Z > 0 and bot.Z > 0 then
                                local height = math.abs(bot.Y - top.Y)
                                local width = math.max(height * 0.52, 12)
                                local midX = (top.X + bot.X) / 2
                                local midY = (top.Y + bot.Y) / 2
                                local targetPos = Vector2.new(midX, midY)
                                local targetSize = Vector2.new(width, height)

                                local a = math.clamp(dt * (1 / math.max(Config.esp.smooth, 1)) * 14, 0, 1)
                                data.pos = data.pos and data.pos:Lerp(targetPos, a) or targetPos
                                data.size = data.size and data.size:Lerp(targetSize, a) or targetSize

                                local boxTop = data.pos.Y - data.size.Y / 2
                                local boxBottom = data.pos.Y + data.size.Y / 2

                                data.box.Visible = Config.esp.box
                                data.box.Size = UDim2.fromOffset(data.size.X, data.size.Y)
                                data.box.Position = UDim2.fromOffset(data.pos.X, data.pos.Y)
                                data.stroke.Color = Theme.accent

                                data.name.Visible = Config.esp.name
                                data.name.Position = UDim2.fromOffset(data.pos.X, boxTop - 2)
                                data.name.Text = plr.DisplayName

                                data.dist.Visible = Config.esp.distance
                                data.dist.Position = UDim2.fromOffset(data.pos.X, boxBottom + 2)
                                data.dist.Text = string.format("%dm", math.floor(dist))

                                data.hpBack.Visible = Config.esp.health
                                data.hpBack.Size = UDim2.fromOffset(3, data.size.Y)
                                data.hpBack.Position = UDim2.fromOffset(data.pos.X - data.size.X / 2 - 6, data.pos.Y)
                                local hpPct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                                data.hpFill.Size = UDim2.fromScale(1, hpPct)
                                data.hpFill.BackgroundColor3 = Theme.green:Lerp(Theme.red, 1 - hpPct)

                                data.tracer.Visible = Config.esp.tracer
                                if Config.esp.tracer then
                                    local o = Vector2.new(viewport.X / 2, viewport.Y)
                                    local d2 = Vector2.new(data.pos.X, boxTop) - o
                                    local len = d2.Magnitude
                                    data.tracer.Position = UDim2.fromOffset(o.X, o.Y)
                                    data.tracer.Size = UDim2.fromOffset(len, 1)
                                    data.tracer.Rotation = math.deg(math.atan2(d2.Y, d2.X))
                                    data.tracer.BackgroundColor3 = Theme.accent
                                end

                                if Config.esp.chams then
                                    if not data.highlight or data.highlight.Parent ~= char then
                                        if data.highlight then data.highlight:Destroy() end
                                        data.highlight = mk("Highlight", {
                                            FillColor = Theme.accent,
                                            FillTransparency = 0.72,
                                            OutlineColor = Theme.accent,
                                            OutlineTransparency = 0.25,
                                            DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                                        }, char)
                                    else
                                        data.highlight.FillColor = Theme.accent
                                        data.highlight.OutlineColor = Theme.accent
                                    end
                                elseif data.highlight then
                                    data.highlight:Destroy()
                                    data.highlight = nil
                                end
                            else
                                if data then
                                    data.box.Visible = false
                                    data.name.Visible = false
                                    data.dist.Visible = false
                                    data.hpBack.Visible = false
                                    data.tracer.Visible = false
                                end
                            end
                        elseif data then
                            data.box.Visible = false
                            data.name.Visible = false
                            data.dist.Visible = false
                            data.hpBack.Visible = false
                            data.tracer.Visible = false
                            if data.highlight then data.highlight:Destroy(); data.highlight = nil end
                        end
                    end
                elseif data then
                    data.box.Visible = false
                    data.name.Visible = false
                    data.dist.Visible = false
                    data.hpBack.Visible = false
                    data.tracer.Visible = false
                    if data.highlight then data.highlight:Destroy(); data.highlight = nil end
                end
            end
        end
    end
end)

--=============================================================
-- MENU OPEN / CLOSE + DRAG
--=============================================================
local function setMenu(open)
    MenuOpen = open
    if open then
        Main.Visible = true
        Glow.Visible = true
        Main.Size = UDim2.fromOffset(600, 388)
        Main.BackgroundTransparency = 0
        Tween:Create(Main, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UDim2.fromOffset(628, 404),
        }):Play()
    else
        local t = Tween:Create(Main, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Size = UDim2.fromOffset(600, 388),
        })
        t:Play()
        t.Completed:Wait()
        Main.Visible = false
        Glow.Visible = false
    end
end

CloseBtn.MouseButton1Click:Connect(function() setMenu(false) end)

-- float button drag + click
do
    local dragging, dragStart, startPos, moved = false, nil, nil, false

    FloatBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = input.Position
            startPos = FloatBtn.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)

    bind(UIS.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            if delta.Magnitude > 4 then moved = true end
            FloatBtn.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)

    FloatBtn.MouseButton1Click:Connect(function()
        if not moved then setMenu(not MenuOpen) end
    end)
end

-- window drag
do
    local dragging, dragStart, startPos = false, nil, nil

    Header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = Main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)

    bind(UIS.InputChanged, function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - dragStart
            Main.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

--=============================================================
-- KEYBINDS
--=============================================================
bind(UIS.InputBegan, function(input, typing)
    if typing then return end
    if AwaitingKey then
        local k = input.KeyCode
        if k ~= Enum.KeyCode.Unknown then
            local cb = AwaitingKey
            AwaitingKey = nil
            cb(k)
        end
        return
    end

    if input.KeyCode == Enum.KeyCode.F1 then
        setMenu(not MenuOpen)
    elseif input.KeyCode == Config.aim.key then
        if Config.aim.mode == "Toggle" then
            AimToggled = not AimToggled
            notify("Aimbot", AimToggled and "Toggle: ON" or "Toggle: OFF", 1.2)
        else
            AimKeyDown = true
        end
    elseif input.KeyCode == Config.silent.key then
        SilentKeyDown = true
        SilentToggled = not SilentToggled
    end
end)

bind(UIS.InputEnded, function(input)
    if input.KeyCode == Config.aim.key then
        AimKeyDown = false
    elseif input.KeyCode == Config.silent.key then
        SilentKeyDown = false
    end
end)

--=============================================================
-- CLEANUP
--=============================================================
local function unload()
    for _, c in ipairs(Connections) do
        pcall(function() c:Disconnect() end)
    end
    Connections = {}

    if MT and HooksReady then
        pcall(setreadonly, MT, false)
        if OldIndex then MT.__index = OldIndex end
        if OldNamecall then MT.__namecall = OldNamecall end
        pcall(setreadonly, MT, true)
    end

    for plr, d in pairs(ESP) do
        for _, inst in pairs({ d.box, d.name, d.dist, d.hpBack, d.tracer, d.highlight }) do
            if inst and inst.Destroy then pcall(function() inst:Destroy() end) end
        end
    end

    Root:Destroy()
    getgenv().TopStoreV1 = nil
end

getgenv().TopStoreV1 = { Unload = unload, Config = Config }

--=============================================================
-- STARTUP
--=============================================================
selectTab("Aimbot")
notify("TOP STORE  v1", "Press F1 to open / close the menu", 5)
task.delay(0.4, function()
    notify("Discord", "discord.gg/WP7fPH85rt", 5)
end)

if not MT then
    task.delay(1, function()
        notify("Silent Aim", "Executor has no getrawmetatable — silent aim limited", 6)
    end)
end
