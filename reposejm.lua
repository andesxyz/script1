--[[
    ════════════════════════════════════════════════
              repose.jerkmate - v4.0
         Powered by Rayfield UI Library
    ════════════════════════════════════════════════
    ✅ Modern Rayfield UI
    ✅ ESP + Aimbot Combined
    ✅ Professional Design
    ════════════════════════════════════════════════
]]

-- Load Rayfield UI Library
local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

-- ⚙️ Settings
_G.Settings = {
    ESP = {
        Enabled = false,
        BoxEnabled = true,
        TracerEnabled = true,
        NameEnabled = true,
        DistanceEnabled = true,
        HealthBarEnabled = true,
        TeamCheck = false,
        MaxDistance = 2000,
        BoxColor = Color3.fromRGB(255, 0, 0),
        TracerColor = Color3.fromRGB(255, 255, 255),
    },
    Aimbot = {
        Enabled = false,
        TeamCheck = true,
        VisibleCheck = true,
        TargetPart = "Head",
        FOV = 120,
        Smoothness = 0.2,
        ShowFOV = true,
    }
}

-- 📦 Storage
local ESPObjects = {}
local Connections = {}
local FOVCircle

-- ═══════════════════════════════════════════════
--              DRAWING FUNCTIONS
-- ═══════════════════════════════════════════════

local function NewDrawing(type, properties)
    local success, drawing = pcall(function()
        local d = Drawing.new(type)
        for prop, value in pairs(properties or {}) do
            d[prop] = value
        end
        return d
    end)
    return success and drawing or nil
end

-- ═══════════════════════════════════════════════
--                  ESP FUNCTIONS
-- ═══════════════════════════════════════════════

local function RemoveESP(player)
    if ESPObjects[player] then
        for _, obj in pairs(ESPObjects[player]) do
            pcall(function() obj:Remove() end)
        end
        ESPObjects[player] = nil
    end
end

local function CreateESP(player)
    if player == LocalPlayer then return end
    RemoveESP(player)
    
    ESPObjects[player] = {
        BoxOutline = NewDrawing("Square", {
            Thickness = 3,
            Color = Color3.new(0, 0, 0),
            Filled = false,
            Visible = false
        }),
        Box = NewDrawing("Square", {
            Thickness = 2,
            Color = _G.Settings.ESP.BoxColor,
            Filled = false,
            Visible = false
        }),
        Tracer = NewDrawing("Line", {
            Thickness = 1,
            Color = _G.Settings.ESP.TracerColor,
            Visible = false
        }),
        Name = NewDrawing("Text", {
            Text = player.Name,
            Size = 18,
            Center = true,
            Outline = true,
            Color = Color3.fromRGB(255, 255, 255),
            Visible = false
        }),
        Distance = NewDrawing("Text", {
            Text = "",
            Size = 14,
            Center = true,
            Outline = true,
            Color = Color3.fromRGB(200, 200, 200),
            Visible = false
        }),
        HealthBarBG = NewDrawing("Square", {
            Thickness = 1,
            Color = Color3.new(0, 0, 0),
            Filled = true,
            Visible = false
        }),
        HealthBar = NewDrawing("Square", {
            Thickness = 1,
            Color = Color3.fromRGB(0, 255, 0),
            Filled = true,
            Visible = false
        }),
    }
end

local function GetBoundingBox(character)
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    
    local size = character:GetExtentsSize()
    local cf = hrp.CFrame
    
    local corners = {
        cf * CFrame.new(-size.X/2, size.Y/2, 0),
        cf * CFrame.new(size.X/2, size.Y/2, 0),
        cf * CFrame.new(-size.X/2, -size.Y/2, 0),
        cf * CFrame.new(size.X/2, -size.Y/2, 0),
    }
    
    local min = Vector2.new(math.huge, math.huge)
    local max = Vector2.new(-math.huge, -math.huge)
    
    for _, corner in ipairs(corners) do
        local screen, onScreen = Camera:WorldToViewportPoint(corner.Position)
        if not onScreen then return nil end
        min = Vector2.new(math.min(min.X, screen.X), math.min(min.Y, screen.Y))
        max = Vector2.new(math.max(max.X, screen.X), math.max(max.Y, screen.Y))
    end
    
    return { Position = min, Size = max - min }
end

local function UpdateESP(player)
    if not ESPObjects[player] or not _G.Settings.ESP.Enabled then
        if ESPObjects[player] then
            for _, obj in pairs(ESPObjects[player]) do
                obj.Visible = false
            end
        end
        return
    end
    
    local char = player.Character
    local humanoid = char and char:FindFirstChild("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    
    if not char or not humanoid or not hrp or humanoid.Health <= 0 then
        for _, obj in pairs(ESPObjects[player]) do
            obj.Visible = false
        end
        return
    end
    
    if _G.Settings.ESP.TeamCheck and player.Team == LocalPlayer.Team then
        for _, obj in pairs(ESPObjects[player]) do
            obj.Visible = false
        end
        return
    end
    
    local distance = (LocalPlayer.Character.HumanoidRootPart.Position - hrp.Position).Magnitude
    if distance > _G.Settings.ESP.MaxDistance then
        for _, obj in pairs(ESPObjects[player]) do
            obj.Visible = false
        end
        return
    end
    
    local screenPos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
    if not onScreen then
        for _, obj in pairs(ESPObjects[player]) do
            obj.Visible = false
        end
        return
    end
    
    local bounds = GetBoundingBox(char)
    
    if _G.Settings.ESP.BoxEnabled and bounds then
        ESPObjects[player].BoxOutline.Size = bounds.Size
        ESPObjects[player].BoxOutline.Position = bounds.Position
        ESPObjects[player].BoxOutline.Visible = true
        
        ESPObjects[player].Box.Size = bounds.Size
        ESPObjects[player].Box.Position = bounds.Position
        ESPObjects[player].Box.Color = _G.Settings.ESP.BoxColor
        ESPObjects[player].Box.Visible = true
    else
        ESPObjects[player].BoxOutline.Visible = false
        ESPObjects[player].Box.Visible = false
    end
    
    if _G.Settings.ESP.TracerEnabled then
        local tracerStart = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
        ESPObjects[player].Tracer.From = tracerStart
        ESPObjects[player].Tracer.To = Vector2.new(screenPos.X, screenPos.Y)
        ESPObjects[player].Tracer.Color = _G.Settings.ESP.TracerColor
        ESPObjects[player].Tracer.Visible = true
    else
        ESPObjects[player].Tracer.Visible = false
    end
    
    if _G.Settings.ESP.NameEnabled then
        ESPObjects[player].Name.Position = Vector2.new(screenPos.X, screenPos.Y - 50)
        ESPObjects[player].Name.Text = player.Name
        ESPObjects[player].Name.Visible = true
    else
        ESPObjects[player].Name.Visible = false
    end
    
    if _G.Settings.ESP.DistanceEnabled then
        ESPObjects[player].Distance.Position = Vector2.new(screenPos.X, screenPos.Y - 35)
        ESPObjects[player].Distance.Text = string.format("[%.0fm]", distance)
        ESPObjects[player].Distance.Visible = true
    else
        ESPObjects[player].Distance.Visible = false
    end
    
    if _G.Settings.ESP.HealthBarEnabled and bounds then
        local healthPercent = humanoid.Health / humanoid.MaxHealth
        local barWidth = 4
        local barHeight = bounds.Size.Y
        
        ESPObjects[player].HealthBarBG.Size = Vector2.new(barWidth + 2, barHeight + 2)
        ESPObjects[player].HealthBarBG.Position = Vector2.new(bounds.Position.X - barWidth - 5, bounds.Position.Y - 1)
        ESPObjects[player].HealthBarBG.Visible = true
        
        local healthColor = Color3.new(1 - healthPercent, healthPercent, 0)
        ESPObjects[player].HealthBar.Size = Vector2.new(barWidth, barHeight * healthPercent)
        ESPObjects[player].HealthBar.Position = Vector2.new(bounds.Position.X - barWidth - 4, bounds.Position.Y + (barHeight * (1 - healthPercent)))
        ESPObjects[player].HealthBar.Color = healthColor
        ESPObjects[player].HealthBar.Visible = true
    else
        ESPObjects[player].HealthBarBG.Visible = false
        ESPObjects[player].HealthBar.Visible = false
    end
end

-- ═══════════════════════════════════════════════
--                AIMBOT FUNCTIONS
-- ═══════════════════════════════════════════════

FOVCircle = NewDrawing("Circle", {
    Thickness = 2,
    NumSides = 100,
    Radius = _G.Settings.Aimbot.FOV,
    Color = Color3.fromRGB(255, 255, 255),
    Visible = false,
    Filled = false,
    Transparency = 1
})

local function GetClosestPlayerToMouse()
    local ClosestPlayer = nil
    local ShortestDistance = math.huge
    
    for _, player in pairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if _G.Settings.Aimbot.TeamCheck and player.Team == LocalPlayer.Team then continue end
        
        local character = player.Character
        if not character then continue end
        
        local humanoid = character:FindFirstChild("Humanoid")
        local targetPart = character:FindFirstChild(_G.Settings.Aimbot.TargetPart)
        
        if not humanoid or humanoid.Health <= 0 or not targetPart then continue end
        
        local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
        if not onScreen then continue end
        
        local mousePos = Vector2.new(Mouse.X, Mouse.Y)
        local targetPos = Vector2.new(screenPos.X, screenPos.Y)
        local distance = (mousePos - targetPos).Magnitude
        
        if distance <= _G.Settings.Aimbot.FOV and distance < ShortestDistance then
            if _G.Settings.Aimbot.VisibleCheck then
                local ray = Ray.new(Camera.CFrame.Position, (targetPart.Position - Camera.CFrame.Position).Unit * 1000)
                local part, position = workspace:FindPartOnRayWithIgnoreList(ray, {LocalPlayer.Character, Camera})
                
                if part and part:IsDescendantOf(character) then
                    ClosestPlayer = player
                    ShortestDistance = distance
                end
            else
                ClosestPlayer = player
                ShortestDistance = distance
            end
        end
    end
    
    return ClosestPlayer
end

local function SmoothAim(targetPosition)
    local currentCFrame = Camera.CFrame
    local targetCFrame = CFrame.new(currentCFrame.Position, targetPosition)
    local smoothedCFrame = currentCFrame:Lerp(targetCFrame, _G.Settings.Aimbot.Smoothness)
    Camera.CFrame = smoothedCFrame
end

-- ═══════════════════════════════════════════════
--                  RAYFIELD GUI
-- ═══════════════════════════════════════════════

local Window = Rayfield:CreateWindow({
    Name = "repose.jerkmate",
    LoadingTitle = "Loading Script...",
    LoadingSubtitle = "by repose.jerkmate",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "repose_jerkmate",
        FileName = "config"
    },
    Discord = {
        Enabled = false,
    },
    KeySystem = false,
})

-- ═══ ESP TAB ═══
local ESPTab = Window:CreateTab("🔍 ESP", 4483362458)

local ESPSection = ESPTab:CreateSection("ESP Controls")

local ESPToggle = ESPTab:CreateToggle({
    Name = "Enable ESP",
    CurrentValue = false,
    Flag = "ESPEnabled",
    Callback = function(Value)
        _G.Settings.ESP.Enabled = Value
        Rayfield:Notify({
            Title = "ESP",
            Content = "ESP " .. (Value and "Enabled" or "Disabled"),
            Duration = 2,
            Image = 4483362458,
        })
    end,
})

ESPTab:CreateToggle({
    Name = "Box ESP",
    CurrentValue = true,
    Flag = "BoxESP",
    Callback = function(Value)
        _G.Settings.ESP.BoxEnabled = Value
    end,
})

ESPTab:CreateToggle({
    Name = "Tracers",
    CurrentValue = true,
    Flag = "Tracers",
    Callback = function(Value)
        _G.Settings.ESP.TracerEnabled = Value
    end,
})

ESPTab:CreateToggle({
    Name = "Name Tags",
    CurrentValue = true,
    Flag = "NameTags",
    Callback = function(Value)
        _G.Settings.ESP.NameEnabled = Value
    end,
})

ESPTab:CreateToggle({
    Name = "Distance Display",
    CurrentValue = true,
    Flag = "Distance",
    Callback = function(Value)
        _G.Settings.ESP.DistanceEnabled = Value
    end,
})

ESPTab:CreateToggle({
    Name = "Health Bar",
    CurrentValue = true,
    Flag = "HealthBar",
    Callback = function(Value)
        _G.Settings.ESP.HealthBarEnabled = Value
    end,
})

ESPTab:CreateToggle({
    Name = "Team Check",
    CurrentValue = false,
    Flag = "TeamCheck",
    Callback = function(Value)
        _G.Settings.ESP.TeamCheck = Value
    end,
})

local ESPConfigSection = ESPTab:CreateSection("ESP Configuration")

ESPTab:CreateSlider({
    Name = "Max Distance",
    Range = {500, 5000},
    Increment = 100,
    CurrentValue = 2000,
    Flag = "MaxDistance",
    Callback = function(Value)
        _G.Settings.ESP.MaxDistance = Value
    end,
})

-- ═══ AIMBOT TAB ═══
local AimbotTab = Window:CreateTab("🎯 Aimbot", 4483362458)

local AimbotSection = AimbotTab:CreateSection("Aimbot Controls")

AimbotTab:CreateToggle({
    Name = "Enable Aimbot",
    CurrentValue = false,
    Flag = "AimbotEnabled",
    Callback = function(Value)
        _G.Settings.Aimbot.Enabled = Value
        FOVCircle.Visible = Value and _G.Settings.Aimbot.ShowFOV
        Rayfield:Notify({
            Title = "Aimbot",
            Content = "Aimbot " .. (Value and "Enabled" or "Disabled"),
            Duration = 2,
            Image = 4483362458,
        })
    end,
})

AimbotTab:CreateToggle({
    Name = "Team Check",
    CurrentValue = true,
    Flag = "AimbotTeamCheck",
    Callback = function(Value)
        _G.Settings.Aimbot.TeamCheck = Value
    end,
})

AimbotTab:CreateToggle({
    Name = "Visible Check",
    CurrentValue = true,
    Flag = "VisibleCheck",
    Callback = function(Value)
        _G.Settings.Aimbot.VisibleCheck = Value
    end,
})

AimbotTab:CreateToggle({
    Name = "Show FOV Circle",
    CurrentValue = true,
    Flag = "ShowFOV",
    Callback = function(Value)
        _G.Settings.Aimbot.ShowFOV = Value
        FOVCircle.Visible = Value and _G.Settings.Aimbot.Enabled
    end,
})

local AimbotConfigSection = AimbotTab:CreateSection("Aimbot Configuration")

AimbotTab:CreateSlider({
    Name = "FOV Size",
    Range = {50, 360},
    Increment = 5,
    CurrentValue = 120,
    Flag = "FOVSize",
    Callback = function(Value)
        _G.Settings.Aimbot.FOV = Value
    end,
})

AimbotTab:CreateSlider({
    Name = "Smoothness",
    Range = {10, 100},
    Increment = 5,
    CurrentValue = 20,
    Flag = "Smoothness",
    Callback = function(Value)
        _G.Settings.Aimbot.Smoothness = Value / 100
    end,
})

AimbotTab:CreateDropdown({
    Name = "Target Part",
    Options = {"Head", "HumanoidRootPart", "UpperTorso"},
    CurrentOption = "Head",
    Flag = "TargetPart",
    Callback = function(Option)
        _G.Settings.Aimbot.TargetPart = Option
        Rayfield:Notify({
            Title = "Target Part",
            Content = "Now targeting: " .. Option,
            Duration = 2,
        })
    end,
})

-- ═══ SETTINGS TAB ═══
local SettingsTab = Window:CreateTab("⚙️ Settings", 4483362458)

local InfoSection = SettingsTab:CreateSection("Information")

SettingsTab:CreateLabel("Script: repose.jerkmate v4.0")
SettingsTab:CreateLabel("Players Tracked: " .. (#Players:GetPlayers() - 1))
SettingsTab:CreateLabel("UI Library: Rayfield")

local ControlSection = SettingsTab:CreateSection("Controls")

SettingsTab:CreateLabel("RIGHT MOUSE: Hold to aim")
SettingsTab:CreateLabel("LEFT CTRL + L: Toggle UI")
SettingsTab:CreateLabel("Config saves automatically")

local UnloadSection = SettingsTab:CreateSection("Unload")

SettingsTab:CreateButton({
    Name = "Unload Script",
    Callback = function()
        -- Cleanup
        for player, _ in pairs(ESPObjects) do
            RemoveESP(player)
        end
        
        for _, connection in pairs(Connections) do
            connection:Disconnect()
        end
        
        if FOVCircle then
            FOVCircle:Remove()
        end
        
        _G.Settings = nil
        
        Rayfield:Notify({
            Title = "Unloaded",
            Content = "Script removed successfully ✅",
            Duration = 3,
        })
        
        task.wait(1)
        Rayfield:Destroy()
    end,
})

-- ═══════════════════════════════════════════════
--                INITIALIZATION
-- ═══════════════════════════════════════════════

local function Initialize()
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            CreateESP(player)
        end
    end
end

Connections.PlayerAdded = Players.PlayerAdded:Connect(function(player)
    task.wait(1)
    CreateESP(player)
end)

Connections.PlayerRemoving = Players.PlayerRemoving:Connect(function(player)
    RemoveESP(player)
end)

for _, player in pairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        Connections[player.Name .. "_CharAdded"] = player.CharacterAdded:Connect(function()
            task.wait(0.5)
            CreateESP(player)
        end)
    end
end

Connections.RenderStep = RunService.RenderStepped:Connect(function()
    for player, _ in pairs(ESPObjects) do
        if Players:FindFirstChild(player.Name) then
            UpdateESP(player)
        else
            RemoveESP(player)
        end
    end
    
    if FOVCircle then
        FOVCircle.Position = Vector2.new(Mouse.X, Mouse.Y + 36)
        FOVCircle.Radius = _G.Settings.Aimbot.FOV
        FOVCircle.Visible = _G.Settings.Aimbot.ShowFOV and _G.Settings.Aimbot.Enabled
    end
    
    if _G.Settings.Aimbot.Enabled and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        local target = GetClosestPlayerToMouse()
        if target and target.Character then
            local targetPart = target.Character:FindFirstChild(_G.Settings.Aimbot.TargetPart)
            if targetPart then
                SmoothAim(targetPart.Position)
            end
        end
    end
end)

Initialize()

Rayfield:Notify({
    Title = "repose.jerkmate",
    Content = "Loaded successfully! 🎯",
    Duration = 5,
    Image = 4483362458,
})

print("════════════════════════════════════════")
print("✅ repose.jerkmate v4.0 (Rayfield UI)")
print("👥 Tracking", #Players:GetPlayers() - 1, "players")
print("🎮 LEFT CTRL + L = Toggle UI")
print("🎯 RIGHT MOUSE = Aimbot")
print("════════════════════════════════════════")
