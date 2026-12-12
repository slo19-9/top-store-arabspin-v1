--[[
    ╔══════════════════════════════════════════════════════════════════════╗
    ║   TOP STORE  ·  v1        aim / silent / esp / radar / players        ║
    ║   discord.gg/WP7fPH85rt      F1 = menu      حقوق محفوظة               ║
    ╚══════════════════════════════════════════════════════════════════════╝
    fixes: mouse-keybinds · menu no longer closes on click · real mouse aim
           · silent aim returns proper hit position · UnitRay hook · radar
]]

if getgenv().TopStoreV1 and getgenv().TopStoreV1.Unload then
    pcall(getgenv().TopStoreV1.Unload)
end

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local Tween      = game:GetService("TweenService")
local Http       = game:GetService("HttpService")
local Workspace  = game:GetService("Workspace")

local LP = Players.LocalPlayer
local Mouse = LP:GetMouse()
local Camera = Workspace.CurrentCamera

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if Workspace.CurrentCamera then Camera = Workspace.CurrentCamera end
end)

--=====================================================================
-- KEY DESCRIPTORS (keyboard + mouse buttons)
--=====================================================================
local function K(code) return { code = code } end
local function M(btn) return { mouse = btn } end

local function keyName(k)
    if k.mouse then
        if k.mouse == Enum.UserInputType.MouseButton1 then return "LMB" end
        if k.mouse == Enum.UserInputType.MouseButton2 then return "RMB" end
        return "MMB"
    end
    return k.code and k.code.Name or "?"
end

local function keyMatch(input, k)
    if k.mouse then return input.UserInputType == k.mouse end
    return k.code ~= nil and input.KeyCode == k.code
end

--=====================================================================
-- CONFIG
--=====================================================================
local Config = {
    aim = {
        enabled = false, key = M(Enum.UserInputType.MouseButton2), mode = "Hold",
        method = "Mouse", fov = 150, smooth = 5, part = "Head", prediction = 0.14,
        maxDist = 900, teamCheck = true, wallCheck = true, crosshair = true,
        sticky = 0.18, priority = "Crosshair",
    },
    silent = {
        enabled = false, key = K(Enum.KeyCode.X), always = false, mode = "Full",
        fov = 180, prediction = 0.14, maxDist = 900, teamCheck = true, wallCheck = true,
        hooks = true,
    },
    esp = {
        enabled = false, box = true, name = true, health = true, distance = true,
        tracer = true, chams = true, radar = false, maxDist = 900, teamCheck = true,
        smooth = 6, textSize = 11, tracerFrom = "Bottom", chamsAlpha = 0.72,
    },
    visual = {
        watermark = true, notifications = true, fovCircle = true,
        accent = Color3.fromRGB(146, 92, 255),
    },
    perf = { espHz = 45 },
}

local Theme = {
    bg = Color3.fromRGB(8, 8, 12), panel = Color3.fromRGB(14, 14, 20),
    panel2 = Color3.fromRGB(20, 20, 28), panel3 = Color3.fromRGB(26, 26, 36),
    stroke = Color3.fromRGB(36, 36, 48), text = Color3.fromRGB(238, 238, 246),
    dim = Color3.fromRGB(126, 128, 148), accent = Config.visual.accent,
    green = Color3.fromRGB(84, 214, 141), red = Color3.fromRGB(255, 88, 98),
}

local DISCORD = "https://discord.gg/WP7fPH85rt"
local CONFIG_FILE = "topstore_v1.json"

--=====================================================================
-- STATE
--=====================================================================
local Connections = {}
local function bind(sig, fn)
    local c = sig:Connect(fn)
    table.insert(Connections, c)
    return c
end

local MenuOpen, AimKeyDown, AimToggled = false, false, false
local SilentKeyDown, SilentToggled = false, false
local AwaitingKey = nil
local Bypass = false
local SilentCF, SilentHit, SilentRay, SilentPart, SilentUnitRay
local Ignore = {}
local HooksReady = false
local MT, OldIndex, OldNamecall
local StickyTarget, StickyUntil = nil, 0

local function realCF()
    Bypass = true
    local ok, cf = pcall(function() return Camera.CFrame end)
    Bypass = false
    return (ok and cf) or Camera.CFrame
end

-- reference point: crosshair center when mouse locked, cursor otherwise
local function refPoint()
    if UIS.MouseBehavior == Enum.MouseBehavior.LockCenter and not MenuOpen then
        local vp = Camera.ViewportSize
        return Vector2.new(vp.X / 2, vp.Y / 2)
    end
    local ok, p = pcall(function() return UIS:GetMouseLocation() end)
    if ok and p then return p end
    local vp = Camera.ViewportSize
    return Vector2.new(vp.X / 2, vp.Y / 2)
end

local Accented = {}
local function accent(inst, prop) table.insert(Accented, { inst, prop }) end
local function applyAccent(col)
    Theme.accent = col
    Config.visual.accent = col
    for _, e in ipairs(Accented) do pcall(function() e[1][e[2]] = col end) end
    for n, d in pairs(TabRefs) do d.icon.TextColor3 = n == CurrentTab and col or Theme.dim end
end

--=====================================================================
-- GUI ROOT
--=====================================================================
local function guiParent()
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    return LP:WaitForChild("PlayerGui")
end

local Root = Instance.new("ScreenGui")
Root.Name = "TopStore_v1"
Root.ResetOnSpawn = false
Root.IgnoreGuiInset = true
Root.DisplayOrder = 99999
Root.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Root.Parent = guiParent()

--=====================================================================
-- HELPERS
--=====================================================================
local function mk(class, props, parent)
    local i = Instance.new(class)
    for k, v in pairs(props) do i[k] = v end
    if parent then i.Parent = parent end
    return i
end
local function corner(i, r) mk("UICorner", { CornerRadius = UDim.new(0, r or 8) }, i); return i end
local function stroke(i, c, t, tr)
    return mk("UIStroke", { Color = c or Theme.stroke, Thickness = t or 1, Transparency = tr or 0 }, i)
end
local function pad(i, p)
    return mk("UIPadding", {
        PaddingLeft = UDim.new(0, p), PaddingRight = UDim.new(0, p),
        PaddingTop = UDim.new(0, p), PaddingBottom = UDim.new(0, p),
    }, i)
end
local function vlist(i, gap)
    return mk("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, gap or 6),
    }, i)
end

--=====================================================================
-- NOTIFICATIONS
--=====================================================================
local NotifHolder = mk("Frame", {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14),
    Size = UDim2.fromOffset(272, 320), BackgroundTransparency = 1, ZIndex = 90,
}, Root)
vlist(NotifHolder, 6)

local function notify(title, text, dur)
    if not Config.visual.notifications then return end
    local card = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Theme.panel2,
        BackgroundTransparency = 1, ZIndex = 91,
    }, NotifHolder)
    corner(card, 8)
    stroke(card, Theme.accent, 1, 0.55)
    pad(card, 8)
    local bar = mk("Frame", {
        Size = UDim2.new(0, 3, 1, -12), Position = UDim2.new(0, 0, 0, 6),
        BackgroundColor3 = Theme.accent, BorderSizePixel = 0,
    }, card)
    corner(bar, 2)
    mk("TextLabel", {
        Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -14, 0, 15),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12,
        TextColor3 = Theme.text, TextXAlignment = Enum.TextXAlignment.Left, Text = title,
    }, card)
    mk("TextLabel", {
        Position = UDim2.new(0, 10, 0, 17), Size = UDim2.new(1, -14, 0, 20),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11,
        TextColor3 = Theme.dim, TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true, Text = text,
    }, card)
    Tween:Create(card, TweenInfo.new(0.18), { BackgroundTransparency = 0.06 }):Play()
    task.delay(dur or 3, function()
        local t = Tween:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 1 })
        t:Play()
        t.Completed:Wait()
        card:Destroy()
    end)
end

--=====================================================================
-- WINDOW
--=====================================================================
local Main = mk("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(660, 430), BackgroundColor3 = Theme.bg,
    BorderSizePixel = 0, ClipsDescendants = true, Visible = false, ZIndex = 20,
}, Root)
corner(Main, 13)
stroke(Main, Theme.stroke, 1, 0)
mk("UIGradient", {
    Color = ColorSequence.new(Color3.fromRGB(17, 17, 24), Color3.fromRGB(7, 7, 11)),
    Rotation = 90,
}, Main)

local Header = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = Theme.panel,
    BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = 21,
}, Main)
mk("Frame", {
    Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Theme.stroke, BorderSizePixel = 0,
}, Header)

mk("TextLabel", {
    Position = UDim2.new(0, 16, 0, 13), Size = UDim2.new(0, 120, 0, 20),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 15,
    TextColor3 = Theme.text, TextXAlignment = Enum.TextXAlignment.Left, Text = "TOP STORE",
}, Header)
local vTag = mk("TextLabel", {
    Position = UDim2.new(0, 106, 0, 15), Size = UDim2.fromOffset(26, 16),
    BackgroundColor3 = Theme.accent, BackgroundTransparency = 0.8,
    Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.text, Text = "v1",
}, Header)
corner(vTag, 4)

local StatusLbl = mk("TextLabel", {
    Position = UDim2.new(0, 140, 0, 15), Size = UDim2.new(0, 300, 0, 18),
    BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11,
    TextColor3 = Theme.dim, TextXAlignment = Enum.TextXAlignment.Left, Text = "idle",
}, Header)

local function miniBtn(txt, x, cb)
    local b = mk("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0),
        Size = UDim2.fromOffset(26, 26), BackgroundColor3 = Theme.panel2,
        AutoButtonColor = false, Font = Enum.Font.GothamBold, TextSize = 12,
        TextColor3 = Theme.dim, Text = txt,
    }, Header)
    corner(b, 6)
    b.MouseEnter:Connect(function() b.TextColor3 = Theme.text end)
    b.MouseLeave:Connect(function() b.TextColor3 = Theme.dim end)
    b.MouseButton1Click:Connect(cb)
    return b
end
miniBtn("✕", -12, function() setMenu(false) end)
miniBtn("−", -44, function() setMenu(false) end)

local Sidebar = mk("Frame", {
    Size = UDim2.new(0, 158, 1, -80), Position = UDim2.new(0, 0, 0, 48),
    BackgroundColor3 = Theme.panel, BackgroundTransparency = 0.5, BorderSizePixel = 0,
}, Main)
mk("Frame", {
    Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0),
    BackgroundColor3 = Theme.stroke, BorderSizePixel = 0,
}, Sidebar)

local TabHolder = mk("Frame", {
    Size = UDim2.new(1, -20, 1, -46), Position = UDim2.new(0, 10, 0, 10),
    BackgroundTransparency = 1,
}, Sidebar)
vlist(TabHolder, 4)

local Foot = mk("Frame", {
    AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
    Size = UDim2.new(0, 158, 0, 34), BackgroundTransparency = 1,
}, Sidebar)
local DiscRow = mk("TextButton", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.new(1, -18, 0, 24), BackgroundTransparency = 1,
    AutoButtonColor = false, Text = "",
}, Foot)
local DiscIcon = mk("Frame", {
    Position = UDim2.new(0, 0, 0.5, -8), Size = UDim2.fromOffset(16, 16),
    BackgroundColor3 = Color3.fromRGB(88, 101, 242), BorderSizePixel = 0,
}, DiscRow)
corner(DiscIcon, 4)
mk("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://5348707020", ScaleType = Enum.ScaleType.Fit }, DiscIcon)
mk("TextLabel", {
    Position = UDim2.new(0, 22, 0, 0), Size = UDim2.new(1, -22, 1, 0),
    BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 11,
    TextColor3 = Theme.text, TextXAlignment = Enum.TextXAlignment.Left, Text = "top store",
}, DiscRow)
DiscRow.MouseButton1Click:Connect(function()
    pcall(function() setclipboard(DISCORD) end)
    notify("Discord", DISCORD, 4)
end)

local Content = mk("Frame", {
    Position = UDim2.new(0, 158, 0, 48), Size = UDim2.new(1, -158, 1, -48),
    BackgroundTransparency = 1,
}, Main)

local Pages, TabRefs = {}, {}
local CurrentTab = "Aimbot"

local function page(name)
    local sc = mk("ScrollingFrame", {
        Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, CanvasSize = UDim2.new(), Visible = false,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.stroke,
    }, Content)
    pad(sc, 12)
    vlist(sc, 6)
    Pages[name] = sc
    return sc
end

local function tab(name, icon)
    local b = mk("TextButton", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Theme.accent,
        BackgroundTransparency = 1, AutoButtonColor = false, Text = "",
    }, TabHolder)
    corner(b, 7)
    local bar = mk("Frame", {
        Position = UDim2.new(0, 0, 0, 7), Size = UDim2.new(0, 2, 0, 18),
        BackgroundColor3 = Theme.accent, BorderSizePixel = 0, Visible = false,
    }, b)
    corner(bar, 2)
    accent(bar, "BackgroundColor3")
    local ic = mk("TextLabel", {
        Position = UDim2.new(0, 12, 0, 0), Size = UDim2.fromOffset(16, 32),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = Theme.dim, Text = icon,
    }, b)
    accent(ic, "TextColor3")
    local lb = mk("TextLabel", {
        Position = UDim2.new(0, 32, 0, 0), Size = UDim2.new(1, -40, 1, 0),
        BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 11,
        TextColor3 = Theme.dim, TextXAlignment = Enum.TextXAlignment.Left, Text = name,
    }, b)
    b.MouseEnter:Connect(function()
        if CurrentTab ~= name then Tween:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.9 }):Play() end
    end)
    b.MouseLeave:Connect(function()
        if CurrentTab ~= name then Tween:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play() end
    end)
    b.MouseButton1Click:Connect(function() selectTab(name) end)
    TabRefs[name] = { btn = b, bar = bar, icon = ic, label = lb }
    return b
end

function selectTab(name)
    CurrentTab = name
    for n, d in pairs(TabRefs) do
        local on = n == name
        d.bar.Visible = on
        d.label.TextColor3 = on and Theme.text or Theme.dim
        d.icon.TextColor3 = on and Theme.accent or Theme.dim
        Tween:Create(d.btn, TweenInfo.new(0.12), { BackgroundTransparency = on and 0.88 or 1 }):Play()
        Pages[n].Visible = on
    end
end

--=====================================================================
-- WIDGETS
--=====================================================================
local function section(parent, text)
    local h = mk("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1 }, parent)
    mk("TextLabel", {
        Size = UDim2.new(0, 220, 1, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.dim,
        TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(text),
    }, h)
    mk("Frame", {
        Position = UDim2.new(0, 130, 0.5, 0), Size = UDim2.new(1, -130, 0, 1),
        BackgroundColor3 = Theme.stroke, BorderSizePixel = 0,
    }, h)
end

local function row(parent, h)
    local r = mk("Frame", {
        Size = UDim2.new(1, 0, 0, h or 30), BackgroundColor3 = Theme.panel2,
        BackgroundTransparency = 0.4, BorderSizePixel = 0,
    }, parent)
    corner(r, 7)
    return r
end

local function rowLabel(r, text, sub)
    mk("TextLabel", {
        Position = UDim2.new(0, 10, 0, sub and 3 or 0),
        Size = UDim2.new(1, -76, 0, sub and 14 or 30),
        BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 11,
        TextColor3 = Theme.text, TextXAlignment = Enum.TextXAlignment.Left, Text = text,
    }, r)
    if sub then
        mk("TextLabel", {
            Position = UDim2.new(0, 10, 0, 15), Size = UDim2.new(1, -76, 0, 12),
            BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9,
            TextColor3 = Theme.dim, TextXAlignment = Enum.TextXAlignment.Left, Text = sub,
        }, r)
    end
end

local function toggle(parent, text, default, cb, sub)
    local r = row(parent, sub and 32 or 30)
    rowLabel(r, text, sub)
    local on = default and true or false
    local track = mk("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(30, 15), BorderSizePixel = 0,
        BackgroundColor3 = on and Theme.accent or Theme.stroke,
    }, r)
    corner(track, 8)
    local knob = mk("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(11, 11),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
        Position = on and UDim2.new(1, -13, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
    }, track)
    corner(knob, 6)
    local click = mk("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, r)
    local api = {}
    function api.Set(v)
        on = v and true or false
        Tween:Create(track, TweenInfo.new(0.14), { BackgroundColor3 = on and Theme.accent or Theme.stroke }):Play()
        Tween:Create(knob, TweenInfo.new(0.14), {
            Position = on and UDim2.new(1, -13, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
        }):Play()
    end
    function api.Get() return on end
    click.MouseButton1Click:Connect(function()
        on = not on
        api.Set(on)
        if cb then task.spawn(cb, on) end
    end)
    return api
end

local function slider(parent, text, min, max, default, cb, fmt, sub)
    local h = mk("Frame", {
        Size = UDim2.new(1, 0, 0, sub and 44 or 40), BackgroundColor3 = Theme.panel2,
        BackgroundTransparency = 0.4, BorderSizePixel = 0,
    }, parent)
    corner(h, 7)
    mk("TextLabel", {
        Position = UDim2.new(0, 10, 0, 4), Size = UDim2.new(1, -80, 0, 14),
        BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 11,
        TextColor3 = Theme.text, TextXAlignment = Enum.TextXAlignment.Left, Text = text,
    }, h)
    if sub then
        mk("TextLabel", {
            Position = UDim2.new(0, 10, 0, 16), Size = UDim2.new(1, -80, 0, 11),
            BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9,
            TextColor3 = Theme.dim, TextXAlignment = Enum.TextXAlignment.Left, Text = sub,
        }, h)
    end
    local vLbl = mk("TextLabel", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 4),
        Size = UDim2.new(0, 62, 0, 14), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Theme.accent,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, h)
    accent(vLbl, "TextColor3")
    local track = mk("Frame", {
        Position = UDim2.new(0, 10, 0, sub and 32 or 26), Size = UDim2.new(1, -20, 0, 4),
        BackgroundColor3 = Theme.stroke, BorderSizePixel = 0,
    }, h)
    corner(track, 3)
    local fill = mk("Frame", { Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0, BackgroundColor3 = Theme.accent }, track)
    corner(fill, 3)
    accent(fill, "BackgroundColor3")
    local knob = mk("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(11, 11), BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0, ZIndex = 3,
    }, track)
    corner(knob, 6)

    local value = default
    local f = fmt or function(v) return tostring(math.floor(v)) end
    local api = {}
    local function render()
        local p = math.clamp((value - min) / (max - min), 0, 1)
        fill.Size = UDim2.new(p, 0, 1, 0)
        knob.Position = UDim2.new(p, 0, 0.5, 0)
        vLbl.Text = f(value)
    end
    function api.Set(v, silent)
        value = math.clamp(v, min, max)
        render()
        if cb and not silent then task.spawn(cb, value) end
    end
    function api.Get() return value end

    local grab = mk("TextButton", {
        Position = UDim2.new(0, 0, 0, sub and 24 or 18), Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1, Text = "",
    }, h)
    local dragging = false
    local function fromX(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        api.Set(min + (max - min) * rel)
    end
    grab.MouseButton1Down:Connect(function()
        dragging = true
        fromX(UIS:GetMouseLocation().X)
    end)
    bind(UIS.InputChanged, function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then fromX(i.Position.X) end
    end)
    bind(UIS.InputEnded, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    render()
    return api
end

local function dropdown(parent, text, options, default, cb, sub)
    local r = row(parent, sub and 32 or 30)
    rowLabel(r, text, sub)
    local cur = default or options[1]
    local disp = mk("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.new(0, 110, 0, 20), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.accent,
        TextXAlignment = Enum.TextXAlignment.Right, Text = cur,
    }, r)
    accent(disp, "TextColor3")
    local click = mk("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, r)

    local pop
    click.MouseButton1Click:Connect(function()
        if pop then pop:Destroy(); pop = nil; return end
        local relY = r.AbsolutePosition.Y - Main.AbsolutePosition.Y
        local down = (relY + 210) < Main.AbsoluteSize.Y
        pop = mk("Frame", {
            Position = UDim2.fromOffset(r.AbsolutePosition.X - Main.AbsolutePosition.X + 4,
                relY + (down and 32 or -(#options * 24 + 8))),
            Size = UDim2.fromOffset(180, #options * 24 + 8),
            BackgroundColor3 = Theme.panel, BorderSizePixel = 0, ZIndex = 30,
        }, Main)
        corner(pop, 7)
        stroke(pop, Theme.stroke, 1, 0)
        pad(pop, 4)
        vlist(pop, 2)
        for _, o in ipairs(options) do
            local ob = mk("TextButton", {
                Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = Theme.panel3,
                BackgroundTransparency = 0.4, AutoButtonColor = false,
                Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.text,
                Text = o, ZIndex = 31,
            }, pop)
            corner(ob, 5)
            ob.MouseButton1Click:Connect(function()
                cur = o
                disp.Text = o
                if pop then pop:Destroy(); pop = nil end
                if cb then task.spawn(cb, o) end
            end)
        end
    end)

    local api = {}
    function api.Set(v) cur = v; disp.Text = v; if cb then task.spawn(cb, v) end end
    function api.Get() return cur end
    return api
end

-- keybind that accepts keyboard AND mouse buttons
local function keybind(parent, text, default, cb, sub)
    local r = row(parent, sub and 32 or 30)
    rowLabel(r, text, sub)
    local b = mk("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(70, 20), BackgroundColor3 = Theme.panel,
        AutoButtonColor = false, Font = Enum.Font.GothamBold, TextSize = 10,
        TextColor3 = Theme.accent, Text = keyName(default),
    }, r)
    corner(b, 5)
    stroke(b, Theme.stroke, 1, 0)
    local key = default
    b.MouseButton1Click:Connect(function()
        b.Text = "…"
        AwaitingKey = function(k)
            key = k
            b.Text = keyName(k)
            if cb then task.spawn(cb, k) end
        end
    end)
    local api = {}
    function api.Set(k) key = k; b.Text = keyName(k); if cb then task.spawn(cb, k) end end
    function api.Get() return key end
    return api
end

local function button(parent, text, cb, hot)
    local b = mk("TextButton", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundColor3 = hot and Theme.accent or Theme.panel2,
        BackgroundTransparency = hot and 0.15 or 0.4, AutoButtonColor = false,
        Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Theme.text, Text = text,
    }, parent)
    corner(b, 7)
    if hot then accent(b, "BackgroundColor3") end
    b.MouseEnter:Connect(function() Tween:Create(b, TweenInfo.new(0.1), { BackgroundTransparency = 0.05 }):Play() end)
    b.MouseLeave:Connect(function()
        Tween:Create(b, TweenInfo.new(0.1), { BackgroundTransparency = hot and 0.15 or 0.4 }):Play()
    end)
    b.MouseButton1Click:Connect(function() if cb then task.spawn(cb) end end)
    return b
end

local function textRow(parent, text)
    return mk("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Theme.dim,
        TextXAlignment = Enum.TextXAlignment.Left, Text = text,
    }, parent)
end

--=====================================================================
-- TARGETING
--=====================================================================
local function getChar(p)
    local c = p.Character
    if not c then return nil end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return nil end
    return c, h
end

local function rayParams(excl)
    local rp = RaycastParams.new()
    local ok = pcall(function() rp.FilterType = Enum.RaycastFilterType.Exclude end)
    if not ok then rp.FilterType = Enum.RaycastFilterType.Blacklist end
    rp.FilterDescendantsInstances = excl
    rp.IgnoreWater = true
    return rp
end

local function los(origin, pos, char)
    local ok, hit = pcall(function()
        return Workspace:Raycast(origin, pos - origin, rayParams({ LP.Character, Camera }))
    end)
    if not ok or not hit then return true end
    return hit.Instance:IsDescendantOf(char)
end

local function partOf(char, mode)
    if mode == "HumanoidRootPart" then return char:FindFirstChild("HumanoidRootPart") end
    if mode == "Head" then return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart") end
    local best, bd, org = nil, nil, realCF().Position
    for _, p in ipairs(char:GetChildren()) do
        if p:IsA("BasePart") then
            local d = (p.Position - org).Magnitude
            if not bd or d < bd then best, bd = p, d end
        end
    end
    return best
end

local function findTarget(fov, teamCheck, wallCheck, maxDist, mode, pred, priority)
    local org = realCF().Position
    local ref = refPoint()
    local best, bs, bpos, bpart, bhp

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and not Ignore[p] then
            local char, hum = getChar(p)
            if char and not (teamCheck and LP.Team and p.Team == LP.Team) then
                local part = partOf(char, mode)
                if part then
                    local dist = (part.Position - org).Magnitude
                    if dist <= maxDist then
                        local pos = part.Position + part.AssemblyLinearVelocity * pred * (dist / 90)
                        local scr, on = Camera:WorldToViewportPoint(pos)
                        if on and scr.Z > 0 then
                            local d = (Vector2.new(scr.X, scr.Y) - ref).Magnitude
                            if d <= fov then
                                local score = (priority == "Health") and hum.Health
                                    or (priority == "Distance") and dist or d
                                if not bs or score < bs then
                                    if not wallCheck or los(org, pos, char) then
                                        best, bs, bpos, bpart, bhp = p, score, pos, part, hum.Health
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best, bpos, bpart
end

--=====================================================================
-- HOOKS
--=====================================================================
local function installHooks()
    if HooksReady then return true end
    if not (getrawmetatable and newcclosure and getnamecallmethod) then return false end
    MT = getrawmetatable(game)
    if not MT then return false end
    if not pcall(setreadonly, MT, false) then return false end

    OldIndex = MT.__index
    OldNamecall = MT.__namecall

    MT.__index = function(self, key)
        if not Bypass and Config.silent.enabled and Config.silent.hooks then
            if self == Camera then
                if key == "CFrame" and Config.silent.mode ~= "Mouse Hit Only" and SilentCF then
                    return SilentCF
                end
            elseif self == Mouse then
                if Config.silent.mode ~= "Ray Only" then
                    if key == "Hit" and SilentHit then return SilentHit end
                    if key == "Target" and SilentPart then return SilentPart end
                end
                if key == "UnitRay" and SilentUnitRay then return SilentUnitRay end
            end
        end
        return OldIndex(self, key)
    end

    MT.__namecall = newcclosure(function(self, ...)
        if not Bypass and Config.silent.enabled and Config.silent.hooks and self == Camera then
            local m = getnamecallmethod()
            if SilentRay and (m == "ScreenPointToRay" or m == "ViewportPointToRay") then
                return SilentRay
            end
        end
        return OldNamecall(self, ...)
    end)

    pcall(setreadonly, MT, true)
    HooksReady = true
    return true
end

local function removeHooks()
    if not HooksReady or not MT then return end
    pcall(setreadonly, MT, false)
    if OldIndex then MT.__index = OldIndex end
    if OldNamecall then MT.__namecall = OldNamecall end
    pcall(setreadonly, MT, true)
    HooksReady = false
end

--=====================================================================
-- ESP + RADAR
--=====================================================================
local EspHolder = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, Root)
local ESP = {}
local clearAllESP

local Radar = mk("Frame", {
    Position = UDim2.new(0, 16, 0, 42), Size = UDim2.fromOffset(128, 128),
    BackgroundColor3 = Theme.bg, BackgroundTransparency = 0.25, BorderSizePixel = 0,
    Visible = false, ZIndex = 6,
}, Root)
corner(Radar, 64)
local radarStroke = stroke(Radar, Theme.accent, 1, 0.5)
accent(radarStroke, "Color")
mk("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(3, 3), BackgroundColor3 = Theme.accent, BorderSizePixel = 0,
}, Radar)
local RadarDots = {}

local function ensureDot(p)
    if RadarDots[p] then return RadarDots[p] end
    local d = mk("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(5, 5),
        BackgroundColor3 = Theme.red, BorderSizePixel = 0, Visible = false,
    }, Radar)
    corner(d, 3)
    RadarDots[p] = d
    return d
end

local function ensureESP(p)
    if ESP[p] then return ESP[p] end
    local d = {}
    d.box = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }, EspHolder)
    corner(d.box, 2)
    d.stroke = stroke(d.box, Theme.accent, 1, 0.12)
    accent(d.stroke, "Color")

    d.name = mk("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = Config.esp.textSize,
        TextColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 5,
    }, EspHolder)
    mk("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.35 }, d.name)

    d.dist = mk("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = Theme.dim,
        Visible = false, ZIndex = 5,
    }, EspHolder)
    mk("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.5 }, d.dist)

    d.hpBack = mk("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Color3.fromRGB(18, 18, 24),
        BorderSizePixel = 0, Visible = false, ZIndex = 5,
    }, EspHolder)
    corner(d.hpBack, 2)
    d.hpFill = mk("Frame", {
        AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.green, BorderSizePixel = 0,
    }, d.hpBack)
    corner(d.hpFill, 2)

    d.tracer = mk("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = Theme.accent,
        BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false, ZIndex = 3,
    }, EspHolder)
    accent(d.tracer, "BackgroundColor3")

    ESP[p] = d
    return d
end

local function hideESP(d)
    d.box.Visible = false
    d.name.Visible = false
    d.dist.Visible = false
    d.hpBack.Visible = false
    d.tracer.Visible = false
    if d.highlight then d.highlight:Destroy(); d.highlight = nil end
end

local function dropESP(p)
    local d = ESP[p]
    if d then
        for _, i in ipairs({ d.box, d.name, d.dist, d.hpBack, d.tracer }) do
            if i then i:Destroy() end
        end
        if d.highlight then d.highlight:Destroy() end
        ESP[p] = nil
    end
    local dot = RadarDots[p]
    if dot then dot:Destroy(); RadarDots[p] = nil end
end

function clearAllESP()
    for p in pairs(ESP) do dropESP(p) end
    for p in pairs(RadarDots) do
        RadarDots[p]:Destroy()
        RadarDots[p] = nil
    end
end

local espAcc = 0
bind(RunService.Heartbeat, function(dt)
    espAcc += dt
    if espAcc < 1 / math.max(Config.perf.espHz, 1) then return end
    espAcc = 0
    if not Config.esp.enabled then return end

    local okAll, err = pcall(function()
        local cf = realCF()
        local org = cf.Position
        local vp = Camera.ViewportSize
        local right, fwd = cf.RightVector, cf.LookVector

        Radar.Visible = Config.esp.radar
        if Config.esp.radar then
            for p, dot in pairs(RadarDots) do
                if not p.Parent then dot:Destroy(); RadarDots[p] = nil end
            end
        end

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and not Ignore[p] then
                local char, hum = getChar(p)
                local d = ESP[p]
                local valid = char ~= nil
                if valid and Config.esp.teamCheck and LP.Team and p.Team == LP.Team then valid = false end

                local root = char and char:FindFirstChild("HumanoidRootPart")
                local dist = root and (root.Position - org).Magnitude or math.huge

                if valid and root and dist <= Config.esp.maxDist then
                    -- radar
                    if Config.esp.radar then
                        local dot = ensureDot(p)
                        local rel = root.Position - org
                        local rx, fy = rel:Dot(right), rel:Dot(fwd)
                        local scale = 56 / math.max(Config.esp.maxDist * 0.35, 1)
                        local px = math.clamp(rx * scale, -56, 56)
                        local py = math.clamp(-fy * scale, -56, 56)
                        dot.Position = UDim2.new(0.5, px, 0.5, py)
                        dot.Visible = true
                        dot.BackgroundColor3 = (LP.Team and p.Team == LP.Team) and Theme.green or Theme.red
                    end

                    local head = char:FindFirstChild("Head") or root
                    local tw = head.Position + Vector3.new(0, 0.55, 0)
                    local bw = root.Position - Vector3.new(0, root.Size.Y * 0.5 + 1.1, 0)
                    local t, tOn = Camera:WorldToViewportPoint(tw)
                    local b, bOn = Camera:WorldToViewportPoint(bw)

                    if tOn and bOn and t.Z > 0 and b.Z > 0
                        and t.X > -100 and t.X < vp.X + 100 and t.Y > -100 and t.Y < vp.Y + 100 then
                        d = ensureESP(p)
                        local hh = math.abs(b.Y - t.Y)
                        local ww = math.max(hh * 0.52, 12)
                        local tp = Vector2.new((t.X + b.X) / 2, (t.Y + b.Y) / 2)
                        local ts = Vector2.new(ww, hh)
                        local a = math.clamp(dt * (1 / math.max(Config.esp.smooth, 1)) * 16, 0, 1)
                        d.pos = d.pos and d.pos:Lerp(tp, a) or tp
                        d.size = d.size and d.size:Lerp(ts, a) or ts

                        local top = d.pos.Y - d.size.Y / 2
                        local bot = d.pos.Y + d.size.Y / 2

                        d.box.Visible = Config.esp.box
                        d.box.Size = UDim2.fromOffset(d.size.X, d.size.Y)
                        d.box.Position = UDim2.fromOffset(d.pos.X, d.pos.Y)

                        d.name.Visible = Config.esp.name
                        d.name.Position = UDim2.fromOffset(d.pos.X, top - 2)
                        d.name.Text = p.DisplayName
                        d.name.TextSize = Config.esp.textSize

                        d.dist.Visible = Config.esp.distance
                        d.dist.Position = UDim2.fromOffset(d.pos.X, bot + 2)
                        d.dist.Text = string.format("%dm", math.floor(dist))

                        d.hpBack.Visible = Config.esp.health
                        d.hpBack.Size = UDim2.fromOffset(3, d.size.Y)
                        d.hpBack.Position = UDim2.fromOffset(d.pos.X - d.size.X / 2 - 6, d.pos.Y)
                        local hp = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                        d.hpFill.Size = UDim2.fromScale(1, hp)
                        d.hpFill.BackgroundColor3 = Theme.red:Lerp(Theme.green, hp)

                        d.tracer.Visible = Config.esp.tracer
                        if Config.esp.tracer then
                            local o = (Config.esp.tracerFrom == "Center")
                                and Vector2.new(vp.X / 2, vp.Y / 2) or Vector2.new(vp.X / 2, vp.Y)
                            local delta = Vector2.new(d.pos.X, top) - o
                            d.tracer.Position = UDim2.fromOffset(o.X, o.Y)
                            d.tracer.Size = UDim2.fromOffset(delta.Magnitude, 1)
                            d.tracer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
                        end

                        if Config.esp.chams then
                            if not d.highlight or d.highlight.Parent ~= char then
                                if d.highlight then d.highlight:Destroy() end
                                d.highlight = mk("Highlight", {
                                    FillColor = Theme.accent,
                                    FillTransparency = Config.esp.chamsAlpha,
                                    OutlineColor = Theme.accent,
                                    OutlineTransparency = 0.2,
                                    DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                                }, char)
                            else
                                d.highlight.FillTransparency = Config.esp.chamsAlpha
                            end
                        elseif d.highlight then
                            d.highlight:Destroy(); d.highlight = nil
                        end
                    elseif d then
                        hideESP(d)
                    end
                else
                    if d then hideESP(d) end
                    local dot = RadarDots[p]
                    if dot then dot.Visible = false end
                end
            end
        end
    end)
    if not okAll then warn("[TOP STORE] esp: " .. tostring(err)) end
end)

bind(Players.PlayerRemoving, function(p) dropESP(p) end)

--=====================================================================
-- FOV / CROSSHAIR
--=====================================================================
local FovCircle = mk("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(280, 280), BackgroundTransparency = 1, Visible = false, ZIndex = 5,
}, Root)
corner(FovCircle, 999)
local FovStroke = stroke(FovCircle, Theme.accent, 1, 0.35)
accent(FovStroke, "Color")

local Cross = mk("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(9, 9), BackgroundTransparency = 1, Visible = false, ZIndex = 6,
}, Root)
for _, cfg in ipairs({
    { UDim2.new(0, 1, 0.5, -4), UDim2.fromOffset(1, 4) },
    { UDim2.new(0, 1, 0.5, 0), UDim2.fromOffset(1, 4) },
    { UDim2.new(0.5, -4, 0, 1), UDim2.fromOffset(4, 1) },
    { UDim2.new(0.5, 0, 0, 1), UDim2.fromOffset(4, 1) },
}) do
    local c = mk("Frame", { Position = cfg[1], Size = cfg[2], BackgroundColor3 = Theme.accent, BorderSizePixel = 0 }, Cross)
    accent(c, "BackgroundColor3")
end

--=====================================================================
-- SILENT STEP (runs BEFORE the camera so values are fresh for the frame)
--=====================================================================
local function silentStep()
    if not Config.silent.enabled then
        SilentCF, SilentHit, SilentRay, SilentPart, SilentUnitRay = nil, nil, nil, nil, nil
        return
    end
    local active = Config.silent.always or SilentKeyDown or SilentToggled
    if not active then
        SilentCF, SilentHit, SilentRay, SilentPart, SilentUnitRay = nil, nil, nil, nil, nil
        return
    end
    local ok = pcall(function()
        if not LP.Character or not LP.Character:FindFirstChildOfClass("Humanoid") then return end
        local part, pos = findTarget(Config.silent.fov, Config.silent.teamCheck,
            Config.silent.wallCheck, Config.silent.maxDist, "Head", Config.silent.prediction, "Crosshair")
        if not (part and pos) then
            SilentCF, SilentHit, SilentRay, SilentPart, SilentUnitRay = nil, nil, nil, nil, nil
            return
        end
        local org = realCF().Position
        SilentPart = part
        SilentCF = CFrame.lookAt(org, pos)
        -- mouse.Hit must carry the TARGET POSITION, not the camera position
        SilentHit = CFrame.lookAt(pos, org)
        SilentRay = Ray.new(org, (pos - org).Unit * 5000)
        SilentUnitRay = SilentRay
    end)
    if not ok then
        SilentCF, SilentHit, SilentRay, SilentPart, SilentUnitRay = nil, nil, nil, nil, nil
    end
end

RunService:BindToRenderStep("TopStore_Silent", Enum.RenderPriority.Camera.Value - 5, silentStep)

--=====================================================================
-- AIM STEP (after camera)
--=====================================================================
local function aimStep(dt)
    local ok = pcall(function()
        if not Camera then return end

        local ref = refPoint()
        local showFov = (Config.aim.enabled or Config.silent.enabled) and Config.visual.fovCircle
        FovCircle.Visible = showFov
        Cross.Visible = Config.aim.enabled and Config.aim.crosshair
        if showFov then
            local r = math.max(Config.aim.enabled and Config.aim.fov or 0, Config.silent.enabled and Config.silent.fov or 0)
            FovCircle.Size = UDim2.fromOffset(r * 2, r * 2)
            FovCircle.Position = UDim2.fromOffset(ref.X, ref.Y)
        end
        Cross.Position = UDim2.fromOffset(ref.X, ref.Y)

        local on = Config.aim.enabled and (Config.aim.mode == "Always"
            or (Config.aim.mode == "Hold" and AimKeyDown)
            or (Config.aim.mode == "Toggle" and AimToggled))
        if not on then StickyTarget = nil; return end
        if not LP.Character or not LP.Character:FindFirstChildOfClass("Humanoid") then return end

        -- sticky target keeps tracking the same player
        local targetPos, targetPart
        if StickyTarget and tick() < StickyUntil and StickyTarget.Parent then
            local char, hum = getChar(StickyTarget)
            if char and hum and (char.PrimaryPart or char:FindFirstChild("HumanoidRootPart")) then
                local p = partOf(char, Config.aim.part)
                if p then
                    local org = realCF().Position
                    local scr, vis = Camera:WorldToViewportPoint(p.Position)
                    if vis and scr.Z > 0 and (Vector2.new(scr.X, scr.Y) - ref).Magnitude <= Config.aim.fov * 1.4 then
                        targetPart = p
                        targetPos = p.Position + p.AssemblyLinearVelocity * Config.aim.prediction
                            * ((p.Position - org).Magnitude / 90)
                    end
                end
            end
        end

        if not targetPos then
            local t, pos, part = findTarget(Config.aim.fov, Config.aim.teamCheck,
                Config.aim.wallCheck, Config.aim.maxDist, Config.aim.part,
                Config.aim.prediction, Config.aim.priority)
            if t then
                StickyTarget = t
                StickyUntil = tick() + Config.aim.sticky
                targetPos, targetPart = pos, part
            end
        else
            StickyUntil = tick() + Config.aim.sticky
        end

        if not targetPos then return end

        local alpha = math.clamp(dt * (1 / math.max(Config.aim.smooth, 1)) * 12, 0, 1)

        if Config.aim.method == "Mouse" and mousemoverel then
            local scr, vis = Camera:WorldToViewportPoint(targetPos)
            if vis and scr.Z > 0 then
                local d = Vector2.new(scr.X, scr.Y) - ref
                mousemoverel(d.X * alpha, d.Y * alpha)
            end
        else
            local camCF = realCF()
            Camera.CFrame = camCF:Lerp(CFrame.lookAt(camCF.Position, targetPos), alpha)
        end
    end)
    if not ok then StickyTarget = nil end
end

RunService:BindToRenderStep("TopStore_Aim", Enum.RenderPriority.Camera.Value + 2, aimStep)

--=====================================================================
-- STATUS
--=====================================================================
bind(RunService.Heartbeat, function()
    if not MenuOpen then return end
    pcall(function()
        StatusLbl.Text = string.format("aim %s · silent %s · esp %s · %d players",
            Config.aim.enabled and "ON" or "off",
            Config.silent.enabled and "ON" or "off",
            Config.esp.enabled and "ON" or "off",
            math.max(#Players:GetPlayers() - 1, 0))
    end)
end)

--=====================================================================
-- PAGES
--=====================================================================
local AimPage = page("Aimbot")
tab("Aimbot", "A")
section(AimPage, "Main")
toggle(AimPage, "Aimbot Enabled", Config.aim.enabled, function(v)
    Config.aim.enabled = v
    notify("Aimbot", v and "Enabled" or "Disabled", 1.2)
end)
keybind(AimPage, "Aim Key", Config.aim.key, function(k) Config.aim.key = k end, "كلك يمين / يسار / أي زر")
dropdown(AimPage, "Aim Method", { "Mouse", "Camera" }, Config.aim.method, function(v) Config.aim.method = v end, "Mouse = يحرك الماوس الحقيقي")
dropdown(AimPage, "Trigger Mode", { "Hold", "Toggle", "Always" }, Config.aim.mode, function(v) Config.aim.mode = v end)
slider(AimPage, "FOV", 20, 700, Config.aim.fov, function(v) Config.aim.fov = v end)
slider(AimPage, "Smoothing", 1, 20, Config.aim.smooth, function(v) Config.aim.smooth = v end)
slider(AimPage, "Sticky Lock", 0, 60, Config.aim.sticky * 100, function(v) Config.aim.sticky = v / 100 end, function(v) return string.format("%.2fs", v / 100) end)
section(AimPage, "Target")
dropdown(AimPage, "Target Part", { "Head", "HumanoidRootPart", "Nearest" }, Config.aim.part, function(v) Config.aim.part = v end)
dropdown(AimPage, "Priority", { "Crosshair", "Distance", "Health" }, Config.aim.priority, function(v) Config.aim.priority = v end)
slider(AimPage, "Prediction", 0, 100, Config.aim.prediction * 100, function(v) Config.aim.prediction = v / 100 end, function(v) return string.format("%.0f%%", v) end)
slider(AimPage, "Max Distance", 50, 2500, Config.aim.maxDist, function(v) Config.aim.maxDist = v end)
toggle(AimPage, "Team Check", Config.aim.teamCheck, function(v) Config.aim.teamCheck = v end)
toggle(AimPage, "Wall Check", Config.aim.wallCheck, function(v) Config.aim.wallCheck = v end)
toggle(AimPage, "Crosshair", Config.aim.crosshair, function(v) Config.aim.crosshair = v end)

local SilPage = page("Silent")
tab("Silent", "S")
section(SilPage, "Silent Aim")
toggle(SilPage, "Silent Aim Enabled", Config.silent.enabled, function(v)
    Config.silent.enabled = v
    if v and not installHooks() then notify("Silent Aim", "الإكسيوتور ما يدعم الهوكات", 4) end
    notify("Silent Aim", v and "Enabled" or "Disabled", 1.2)
end, "الطلقات تروح للهدف بدون تحريك الكاميرا")
keybind(SilPage, "Silent Key", Config.silent.key, function(k) Config.silent.key = k end)
dropdown(SilPage, "Hook Mode", { "Full", "Ray Only", "Mouse Hit Only" }, Config.silent.mode, function(v) Config.silent.mode = v end)
toggle(SilPage, "Always Active", Config.silent.always, function(v) Config.silent.always = v end, "بدون مفتاح — كل الطلقات")
section(SilPage, "Target")
slider(SilPage, "Silent FOV", 20, 900, Config.silent.fov, function(v) Config.silent.fov = v end)
slider(SilPage, "Prediction", 0, 100, Config.silent.prediction * 100, function(v) Config.silent.prediction = v / 100 end, function(v) return string.format("%.0f%%", v) end)
slider(SilPage, "Max Distance", 50, 2500, Config.silent.maxDist, function(v) Config.silent.maxDist = v end)
toggle(SilPage, "Team Check", Config.silent.teamCheck, function(v) Config.silent.teamCheck = v end)
toggle(SilPage, "Wall Check", Config.silent.wallCheck, function(v) Config.silent.wallCheck = v end)
section(SilPage, "Hooks")
toggle(SilPage, "Use Hooks", Config.silent.hooks, function(v)
    Config.silent.hooks = v
    if v then installHooks() else removeHooks() end
end, "أطفيها لو صار تعليق")
button(SilPage, "Reinstall Hooks", function()
    removeHooks()
    if installHooks() then notify("Silent Aim", "Hooks reinstalled", 2) else notify("Silent Aim", "Hooks failed", 3) end
end)

local EspPage = page("ESP")
tab("ESP", "E")
section(EspPage, "Visuals")
toggle(EspPage, "ESP Enabled", Config.esp.enabled, function(v)
    Config.esp.enabled = v
    if not v then clearAllESP(); Radar.Visible = false end
    notify("ESP", v and "Enabled" or "Disabled", 1.2)
end)
toggle(EspPage, "Box", Config.esp.box, function(v) Config.esp.box = v end)
toggle(EspPage, "Name", Config.esp.name, function(v) Config.esp.name = v end)
toggle(EspPage, "Health Bar", Config.esp.health, function(v) Config.esp.health = v end)
toggle(EspPage, "Distance", Config.esp.distance, function(v) Config.esp.distance = v end)
toggle(EspPage, "Tracer", Config.esp.tracer, function(v) Config.esp.tracer = v end)
toggle(EspPage, "Chams", Config.esp.chams, function(v) Config.esp.chams = v end)
toggle(EspPage, "Radar", Config.esp.radar, function(v) Config.esp.radar = v end, "رادار دائري حولك")
section(EspPage, "Filter")
slider(EspPage, "Max Distance", 50, 4000, Config.esp.maxDist, function(v) Config.esp.maxDist = v end)
slider(EspPage, "Smoothing", 1, 15, Config.esp.smooth, function(v) Config.esp.smooth = v end)
slider(EspPage, "Text Size", 8, 18, Config.esp.textSize, function(v) Config.esp.textSize = v end)
dropdown(EspPage, "Tracer From", { "Bottom", "Center" }, Config.esp.tracerFrom, function(v) Config.esp.tracerFrom = v end)
toggle(EspPage, "Team Check", Config.esp.teamCheck, function(v) Config.esp.teamCheck = v end)

local PlrPage = page("Players")
tab("Players", "P")
section(PlrPage, "Targets")
textRow(PlrPage, "اضغط اسم اللاعب عشان تستثنيه")
local PlrList = mk("Frame", { Size = UDim2.new(1, 0, 0, 10), BackgroundTransparency = 1 }, PlrPage)
vlist(PlrList, 4)
local PlrRows = {}

local function refreshPlayers()
    for _, r in pairs(PlrRows) do r.frame:Destroy() end
    PlrRows = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local r = mk("TextButton", {
                Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Theme.panel2,
                BackgroundTransparency = 0.4, AutoButtonColor = false, Text = "",
            }, PlrList)
            corner(r, 6)
            local dot = mk("Frame", {
                Position = UDim2.new(0, 10, 0.5, -4), Size = UDim2.fromOffset(8, 8),
                BackgroundColor3 = Ignore[p] and Theme.red or Theme.green, BorderSizePixel = 0,
            }, r)
            corner(dot, 4)
            local nm = mk("TextLabel", {
                Position = UDim2.new(0, 26, 0, 0), Size = UDim2.new(1, -80, 1, 0),
                BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 11,
                TextColor3 = Ignore[p] and Theme.dim or Theme.text,
                TextXAlignment = Enum.TextXAlignment.Left, Text = p.DisplayName .. "  @" .. p.Name,
            }, r)
            local st = mk("TextLabel", {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.new(0, 46, 0, 16), BackgroundTransparency = 1,
                Font = Enum.Font.GothamBold, TextSize = 10,
                TextColor3 = Ignore[p] and Theme.red or Theme.dim,
                TextXAlignment = Enum.TextXAlignment.Right,
                Text = Ignore[p] and "ignored" or "target",
            }, r)
            r.MouseButton1Click:Connect(function()
                Ignore[p] = (not Ignore[p]) or nil
                st.Text = Ignore[p] and "ignored" or "target"
                st.TextColor3 = Ignore[p] and Theme.red or Theme.dim
                nm.TextColor3 = Ignore[p] and Theme.dim or Theme.text
                dot.BackgroundColor3 = Ignore[p] and Theme.red or Theme.green
            end)
            table.insert(PlrRows, { frame = r })
        end
    end
end
button(PlrPage, "Refresh List", refreshPlayers)
task.spawn(refreshPlayers)
bind(Players.PlayerAdded, function() task.wait(0.5); refreshPlayers() end)
bind(Players.PlayerRemoving, function() task.wait(0.2); refreshPlayers() end)

local VisPage = page("Visual")
tab("Visual", "V")
section(VisPage, "Interface")
toggle(VisPage, "Watermark", Config.visual.watermark, function(v)
    Config.visual.watermark = v
    Watermark.Visible = v
end)
toggle(VisPage, "Notifications", Config.visual.notifications, function(v) Config.visual.notifications = v end)
toggle(VisPage, "FOV Circle", Config.visual.fovCircle, function(v) Config.visual.fovCircle = v end)
section(VisPage, "Accent Color")
local swRow = mk("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 }, VisPage)
mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, swRow)
for _, c in ipairs({
    Color3.fromRGB(146, 92, 255), Color3.fromRGB(84, 160, 255), Color3.fromRGB(255, 88, 98),
    Color3.fromRGB(84, 214, 141), Color3.fromRGB(255, 196, 74), Color3.fromRGB(255, 120, 200),
    Color3.fromRGB(235, 235, 245),
}) do
    local s = mk("TextButton", { Size = UDim2.fromOffset(26, 26), BackgroundColor3 = c, AutoButtonColor = false, Text = "" }, swRow)
    corner(s, 6)
    s.MouseButton1Click:Connect(function() applyAccent(c) end)
end
local rgbR = slider(VisPage, "Red", 0, 255, 146, function() end)
local rgbG = slider(VisPage, "Green", 0, 255, 92, function() end)
local rgbB = slider(VisPage, "Blue", 0, 255, 255, function()
    applyAccent(Color3.fromRGB(rgbR.Get(), rgbG.Get(), rgbB.Get()))
end)
section(VisPage, "Performance")
slider(VisPage, "ESP Update Rate", 15, 120, Config.perf.espHz, function(v) Config.perf.espHz = v end, function(v) return v .. " Hz" end, "قللها لو اللعبة تعلّق")

local SetPage = page("Settings")
tab("Settings", "⚙")
section(SetPage, "Credits")
local cred = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = Theme.panel2,
    BackgroundTransparency = 0.4, BorderSizePixel = 0,
}, SetPage)
corner(cred, 8)
mk("TextLabel", {
    Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 0, 16),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13,
    TextColor3 = Theme.text, TextXAlignment = Enum.TextXAlignment.Left, Text = "TOP STORE  ·  v1",
}, cred)
mk("TextLabel", {
    Position = UDim2.new(0, 10, 0, 26), Size = UDim2.new(1, -20, 0, 14),
    BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11,
    TextColor3 = Theme.dim, TextXAlignment = Enum.TextXAlignment.Left, Text = "صنع بواسطة Top Store — حقوق محفوظة",
}, cred)
local cd = mk("TextButton", {
    Position = UDim2.new(0, 10, 0, 44), Size = UDim2.new(0, 120, 0, 16),
    BackgroundTransparency = 1, AutoButtonColor = false, Text = "",
}, cred)
local cdi = mk("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.fromRGB(88, 101, 242), BorderSizePixel = 0 }, cd)
corner(cdi, 3)
mk("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://5348707020", ScaleType = Enum.ScaleType.Fit }, cdi)
mk("TextLabel", {
    Position = UDim2.new(0, 19, 0, 0), Size = UDim2.new(1, -19, 1, 0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = Color3.fromRGB(150, 168, 255),
    TextXAlignment = Enum.TextXAlignment.Left, Text = "top store",
}, cd)
cd.MouseButton1Click:Connect(function()
    pcall(function() setclipboard(DISCORD) end)
    notify("Discord", DISCORD, 4)
end)
button(SetPage, "Copy Discord Link", function()
    pcall(function() setclipboard(DISCORD) end)
    notify("Discord", "تم نسخ الرابط", 3)
end, true)

section(SetPage, "Config")
button(SetPage, "Save Config", function()
    if not writefile then notify("Config", "الإكسيوتور ما يدعم writefile", 3) return end
    local ok = pcall(function() writefile(CONFIG_FILE, Http:JSONEncode(Config)) end)
    notify("Config", ok and "Saved" or "Save failed", 2)
end)
button(SetPage, "Load Config", function()
    if not (isfile and readfile and isfile(CONFIG_FILE)) then notify("Config", "ما فيه إعدادات محفوظة", 3) return end
    local ok, data = pcall(function() return Http:JSONDecode(readfile(CONFIG_FILE)) end)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if type(v) == "table" and Config[k] then
                for k2, v2 in pairs(v) do Config[k][k2] = v2 end
            elseif Config[k] ~= nil then
                Config[k] = v
            end
        end
        notify("Config", "تم التحميل — شغّل الميزات من جديد", 3)
    else
        notify("Config", "Load failed", 3)
    end
end)
button(SetPage, "Reset Session", function()
    Ignore = {}
    clearAllESP()
    notify("Config", "تم التصفير", 3)
end)

section(SetPage, "Session")
button(SetPage, "Unload Script", function()
    if getgenv().TopStoreV1 then getgenv().TopStoreV1.Unload() end
end, true)

--=====================================================================
-- WATERMARK
--=====================================================================
local Watermark = mk("TextLabel", {
    Position = UDim2.new(0, 14, 0, 14), Size = UDim2.fromOffset(220, 18),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11,
    TextColor3 = Theme.text, TextXAlignment = Enum.TextXAlignment.Left,
    Text = "TOP STORE  |  v1", Visible = Config.visual.watermark, ZIndex = 10,
}, Root)
mk("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.5 }, Watermark)

--=====================================================================
-- MENU TOGGLE + DRAG  (fixed: only toggles when the drag started on the button)
--=====================================================================
function setMenu(open)
    MenuOpen = open
    if open then
        Main.Visible = true
        Main.Size = UDim2.fromOffset(632, 412)
        Tween:Create(Main, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UDim2.fromOffset(660, 430),
        }):Play()
    else
        local t = Tween:Create(Main, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Size = UDim2.fromOffset(632, 412),
        })
        t:Play()
        task.delay(0.14, function() if not MenuOpen then Main.Visible = false end end)
    end
end

local DragBtn = mk("TextButton", {
    AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 24, 0.5, -26),
    Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Theme.panel,
    AutoButtonColor = false, Text = "", ZIndex = 40,
}, Root)
corner(DragBtn, 26)
stroke(DragBtn, Theme.accent, 1, 0.3)
mk("UIGradient", {
    Color = ColorSequence.new(Theme.accent, Color3.fromRGB(60, 34, 140)), Rotation = 45,
    Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) }),
}, DragBtn)
mk("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 17, TextColor3 = Theme.text, Text = "TS" }, DragBtn)
mk("TextLabel", {
    Position = UDim2.new(0, 0, 1, 3), Size = UDim2.new(1, 0, 0, 12), BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium, TextSize = 9, TextColor3 = Theme.dim, Text = "F1",
}, DragBtn)

do
    local dragging, moved, start, origin = false, false, nil, nil

    DragBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, moved, start, origin = true, false, i.Position, DragBtn.Position
        end
    end)

    bind(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - start
            if d.Magnitude > 5 then moved = true end
            DragBtn.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
        end
    end)

    bind(UIS.InputEnded, function(i)
        if not dragging then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
            if not moved then setMenu(not MenuOpen) end
        end
    end)
end

do
    local dragging, start, origin = false, nil, nil
    Header.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging, start, origin = true, i.Position, Main.Position
        end
    end)
    bind(UIS.InputChanged, function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            local d = i.Position - start
            Main.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
        end
    end)
    bind(UIS.InputEnded, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
end

--=====================================================================
-- KEYBINDS (keyboard + mouse buttons, Escape cancels a capture)
--=====================================================================
bind(UIS.InputBegan, function(i, typing)
    if typing then return end

    if AwaitingKey then
        if i.UserInputType == Enum.UserInputType.MouseButton1
            or i.UserInputType == Enum.UserInputType.MouseButton2
            or i.UserInputType == Enum.UserInputType.MouseButton3 then
            local cb = AwaitingKey
            AwaitingKey = nil
            cb(M(i.UserInputType))
            return
        elseif i.KeyCode == Enum.KeyCode.Escape then
            AwaitingKey = nil
            return
        elseif i.KeyCode ~= Enum.KeyCode.Unknown then
            local cb = AwaitingKey
            AwaitingKey = nil
            cb(K(i.KeyCode))
            return
        end
    end

    if i.KeyCode == Enum.KeyCode.F1 then
        setMenu(not MenuOpen)
    elseif keyMatch(i, Config.aim.key) then
        if Config.aim.mode == "Toggle" then
            AimToggled = not AimToggled
            notify("Aimbot", "Toggle " .. (AimToggled and "ON" or "OFF"), 1)
        else
            AimKeyDown = true
        end
    elseif keyMatch(i, Config.silent.key) then
        SilentKeyDown = true
        SilentToggled = not SilentToggled
    end
end)

bind(UIS.InputEnded, function(i)
    if keyMatch(i, Config.aim.key) then AimKeyDown = false end
    if keyMatch(i, Config.silent.key) then SilentKeyDown = false end
end)

--=====================================================================
-- UNLOAD
--=====================================================================
local function unload()
    pcall(function() RunService:UnbindFromRenderStep("TopStore_Silent") end)
    pcall(function() RunService:UnbindFromRenderStep("TopStore_Aim") end)
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    Connections = {}
    removeHooks()
    clearAllESP()
    pcall(function() Root:Destroy() end)
    getgenv().TopStoreV1 = nil
end

getgenv().TopStoreV1 = { Unload = unload, Config = Config }

selectTab("Aimbot")
notify("TOP STORE  v1", "F1 يفتح ويقفل المنيو", 5)
task.delay(0.5, function() notify("Discord", DISCORD, 5) end)
