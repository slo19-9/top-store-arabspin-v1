
-- TOP STORE FLY + NOCLIP
-- Original script with automatic Noclip integration

local url = "https://raw.githubusercontent.com/slo19-9/top-store-arabspin-v1/refs/heads/main/script.lua"

local success, source = pcall(function()
    return game:HttpGet(url)
end)

if not success or type(source) ~= "string" then
    warn("TOP STORE: Failed to download script")
    return
end

local function patch(old, new)
    local first, last = string.find(source, old, 1, true)

    if not first then
        error("TOP STORE: Could not find code section: " .. old)
    end

    source = string.sub(source, 1, first - 1)
        .. new
        .. string.sub(source, last + 1)
end

-- Add Noclip variables
patch(
    "local bv, gyro, renderConn",
    "local bv, gyro, renderConn\nlocal noclipConnection\nlocal originalCollision = {}"
)

-- Add Noclip disable and restore
patch(
    "local function stopFly()",
    [[local function disableNoclip()
    if noclipConnection then
        noclipConnection:Disconnect()
        noclipConnection = nil
    end

    for part, oldValue in pairs(originalCollision) do
        if part and part.Parent then
            part.CanCollide = oldValue
        end
    end

    table.clear(originalCollision)
end

local function stopFly()
    disableNoclip()]]
)

-- Enable Noclip when flight starts
patch(
    "flying = true\n\thum.PlatformStand = true",
    [[flying = true

    noclipConnection = RunService.Stepped:Connect(function()
        local character = LocalPlayer.Character
        if not character then return end

        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                if originalCollision[part] == nil then
                    originalCollision[part] = part.CanCollide
                end

                part.CanCollide = false
            end
        end
    end)

    hum.PlatformStand = true]]
)

-- Fix BodyGyro property
patch("C = hrp.CFrame", "CFrame = hrp.CFrame")

local compiled, result = pcall(loadstring, source)

if not compiled or not result then
    warn("TOP STORE: Script compilation failed:", result)
    return
end

local executed, err = pcall(result)

if not executed then
    warn("TOP STORE: Script execution failed:", err)
end
