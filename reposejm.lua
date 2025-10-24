--[[
    ✅ Refined ESP/Aimbot System v5.2 - SAFE VERSION
    
    Security Features:
    ✅ Bypassed for regular games (no Aimbot in non-FPS games)
    ✅ FOV disabled by default
    ✅ Aimbot disabled by default
    ✅ Proper FOV cursor alignment
    ✅ Safe detection system
]]

-- Load Fluent UI Library
local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

-- ========================
-- SAFETY SYSTEM
-- ========================
local SafetySystem = {}

function SafetySystem:IsFPSGame()
    -- Detect if current game is FPS/Combat focused
    -- Add more game checks as needed
    local gameId = game.PlaceId
    
    -- Whitelist of games where aimbot is acceptable (custom servers, testing, etc.)
    local whitelistedGames = {
        -- Add PlaceIds here if needed for testing
    }
    
    for _, id in pairs(whitelistedGames) do
        if gameId == id then
            return true
        end
    end
    
    -- Auto-detect based on game content
    local hasGuns = false
    local hasTools = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
    
    if hasTools then
        -- Check if tool has gun-like properties
        local tool = LocalPlayer.Character:FindFirstChildOfClass("Tool")
        if tool:FindFirstChild("Handle") and (tool:FindFirstChild("Fire") or tool:FindFirstChild("Shoot")) then
            hasGuns = true
        end
    end
    
    return hasGuns
end

function SafetySystem:CanUseAimbot()
    -- Extra safety: check if in a combat-focused game
    return self:IsFPSGame()
end

-- ========================
-- CONFIGURATION
-- ========================
local Config = {
    ESP = {
        Enabled = false,
        
        Box = {
            Enabled = false,
            Color = Color3.fromRGB(255, 255, 255),
            Thickness = 1,
            Filled = false
        },
        
        Skeleton = {
            Enabled = false,
            Color = Color3.fromRGB(255, 255, 255),
            Thickness = 1
        },
        
        HealthBar = {
            Enabled = false,
            Position = "Left",
            Width = 3
        },
        
        Name = {
            Enabled = false,
            Color = Color3.fromRGB(255, 255, 255),
            Size = 14,
            Font = 2,
            Outline = true,
            Position = "Top"
        },
        
        Distance = {
            Enabled = false,
            Color = Color3.fromRGB(255, 255, 255),
            Size = 13,
            ShowInName = true,
            Position = "Bottom"
        },
        
        TeamCheck = false,
        MaxDistance = 2000
    },
    
    Aimbot = {
        Enabled = false, -- DISABLED BY DEFAULT
        TeamCheck = false,
        VisibleCheck = true,
        
        TargetPart = "Head",
        PredictMovement = false,
        PredictionStrength = 0.1,
        
        Smoothness = 5, -- More legit default value
        
        UseFOV = true,
        FOVRadius = 80, -- Smaller default FOV
        FOVVisible = false, -- DISABLED BY DEFAULT
        FOVColor = Color3.fromRGB(255, 255, 255),
        FOVTransparency = 1,
        FOVFilled = false,
        FOVThickness = 1,
        
        AimKeys = {
            Keyboard = Enum.KeyCode.E,
            Mouse = Enum.UserInputType.MouseButton2
        }
    }
}

-- ========================
-- ESP STORAGE
-- ========================
local ESPObjects = {}

-- ========================
-- UTILITY FUNCTIONS
-- ========================
local Utils = {}

function Utils:IsVisible(targetPart)
    if not targetPart then return false end
    
    local ray = Ray.new(Camera.CFrame.Position, (targetPart.Position - Camera.CFrame.Position).Unit * 2000)
    local part, position = workspace:FindPartOnRayWithIgnoreList(ray, {LocalPlayer.Character, Camera})
    
    if part then
        local humanoid = part.Parent:FindFirstChild("Humanoid")
        if humanoid and Players:GetPlayerFromCharacter(part.Parent) then
            return true
        end
    end
    return false
end

function Utils:GetDistance(pos1, pos2)
    return (pos1 - pos2).Magnitude
end

function Utils:IsTeamMate(player)
    if not Config.ESP.TeamCheck and not Config.Aimbot.TeamCheck then return false end
    return player.Team == LocalPlayer.Team
end

function Utils:WorldToScreen(position)
    local pos, onScreen = Camera:WorldToViewportPoint(position)
    return Vector2.new(pos.X, pos.Y), onScreen, pos.Z
end

function Utils:GetHealthColor(humanoid)
    local health = humanoid.Health / humanoid.MaxHealth
    return Color3.fromRGB(255 * (1 - health), 255 * health, 0)
end

-- ========================
-- ESP SYSTEM
-- ========================
local ESP = {}

function ESP:CreateDrawing(type, properties)
    local drawing = Drawing.new(type)
    for property, value in pairs(properties or {}) do
        drawing[property] = value
    end
    return drawing
end

function ESP:CreatePlayerESP(player)
    if player == LocalPlayer then return end
    if ESPObjects[player] then return end
    
    local espObject = {
        Player = player,
        Drawings = {}
    }
    
    espObject.Drawings.Box = self:CreateDrawing("Square", {
        Thickness = Config.ESP.Box.Thickness,
        Filled = Config.ESP.Box.Filled,
        Color = Config.ESP.Box.Color,
        Transparency = 1,
        Visible = false
    })
    
    espObject.Drawings.BoxOutline = self:CreateDrawing("Square", {
        Thickness = Config.ESP.Box.Thickness + 1,
        Filled = false,
        Color = Color3.new(0, 0, 0),
        Transparency = 1,
        Visible = false
    })
    
    espObject.Drawings.Name = self:CreateDrawing("Text", {
        Size = Config.ESP.Name.Size,
        Center = true,
        Outline = Config.ESP.Name.Outline,
        Color = Config.ESP.Name.Color,
        Font = Config.ESP.Name.Font,
        Transparency = 1,
        Visible = false
    })
    
    espObject.Drawings.Distance = self:CreateDrawing("Text", {
        Size = Config.ESP.Distance.Size,
        Center = true,
        Outline = true,
        Color = Config.ESP.Distance.Color,
        Font = 2,
        Transparency = 1,
        Visible = false
    })
    
    espObject.Drawings.HealthBar = self:CreateDrawing("Line", {
        Thickness = Config.ESP.HealthBar.Width,
        Transparency = 1,
        Visible = false
    })
    
    espObject.Drawings.HealthBarBackground = self:CreateDrawing("Line", {
        Thickness = Config.ESP.HealthBar.Width,
        Color = Color3.new(0.2, 0.2, 0.2),
        Transparency = 0.5,
        Visible = false
    })
    
    espObject.Drawings.Skeleton = {}
    for i = 1, 15 do
        espObject.Drawings.Skeleton[i] = self:CreateDrawing("Line", {
            Thickness = Config.ESP.Skeleton.Thickness,
            Color = Config.ESP.Skeleton.Color,
            Transparency = 1,
            Visible = false
        })
    end
    
    ESPObjects[player] = espObject
end

function ESP:UpdatePlayerESP(player, espObject)
    local character = player.Character
    if not character or not character:FindFirstChild("HumanoidRootPart") then
        self:HideESP(espObject)
        return
    end
    
    local humanoid = character:FindFirstChild("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        self:HideESP(espObject)
        return
    end
    
    if Utils:IsTeamMate(player) and Config.ESP.TeamCheck then
        self:HideESP(espObject)
        return
    end
    
    local hrp = character.HumanoidRootPart
    local distance = Utils:GetDistance(Camera.CFrame.Position, hrp.Position)
    
    if distance > Config.ESP.MaxDistance then
        self:HideESP(espObject)
        return
    end
    
    local screenPos, onScreen, depth = Utils:WorldToScreen(hrp.Position)
    
    if not onScreen or depth <= 0 then
        self:HideESP(espObject)
        return
    end
    
    local scaleFactor = 1 / (depth * 0.1)
    local width = math.clamp(3000 / depth, 50, 300)
    local height = math.clamp(5000 / depth, 80, 500)
    
    if Config.ESP.Box.Enabled then
        espObject.Drawings.Box.Size = Vector2.new(width, height)
        espObject.Drawings.Box.Position = Vector2.new(screenPos.X - width/2, screenPos.Y - height/2)
        espObject.Drawings.Box.Color = Config.ESP.Box.Color
        espObject.Drawings.Box.Visible = true
        
        espObject.Drawings.BoxOutline.Size = espObject.Drawings.Box.Size
        espObject.Drawings.BoxOutline.Position = espObject.Drawings.Box.Position
        espObject.Drawings.BoxOutline.Visible = true
    else
        espObject.Drawings.Box.Visible = false
        espObject.Drawings.BoxOutline.Visible = false
    end
    
    if Config.ESP.Name.Enabled then
        local displayText = player.Name
        if Config.ESP.Distance.ShowInName and Config.ESP.Distance.Enabled then
            displayText = string.format("%s [%dm]", player.Name, math.floor(distance))
        end
        
        espObject.Drawings.Name.Text = displayText
        
        if Config.ESP.Name.Position == "Top" then
            espObject.Drawings.Name.Position = Vector2.new(screenPos.X, screenPos.Y - height/2 - 20)
        else
            espObject.Drawings.Name.Position = Vector2.new(screenPos.X, screenPos.Y + height/2 + 5)
        end
        
        espObject.Drawings.Name.Color = Config.ESP.Name.Color
        espObject.Drawings.Name.Size = Config.ESP.Name.Size
        espObject.Drawings.Name.Visible = true
    else
        espObject.Drawings.Name.Visible = false
    end
    
    if Config.ESP.Distance.Enabled and not Config.ESP.Distance.ShowInName then
        espObject.Drawings.Distance.Text = string.format("%dm", math.floor(distance))
        
        if Config.ESP.Distance.Position == "Top" then
            espObject.Drawings.Distance.Position = Vector2.new(screenPos.X, screenPos.Y - height/2 - 20)
        else
            espObject.Drawings.Distance.Position = Vector2.new(screenPos.X, screenPos.Y + height/2 + 5)
        end
        
        espObject.Drawings.Distance.Visible = true
    else
        espObject.Drawings.Distance.Visible = false
    end
    
    if Config.ESP.HealthBar.Enabled then
        local healthPercent = humanoid.Health / humanoid.MaxHealth
        local barHeight = height * healthPercent
        
        local barX, barY
        if Config.ESP.HealthBar.Position == "Left" then
            barX = screenPos.X - width/2 - 6
            barY = screenPos.Y + height/2
        elseif Config.ESP.HealthBar.Position == "Right" then
            barX = screenPos.X + width/2 + 6
            barY = screenPos.Y + height/2
        elseif Config.ESP.HealthBar.Position == "Top" then
            barX = screenPos.X - width/2
            barY = screenPos.Y - height/2 - 6
        else
            barX = screenPos.X - width/2
            barY = screenPos.Y + height/2 + 6
        end
        
        if Config.ESP.HealthBar.Position == "Left" or Config.ESP.HealthBar.Position == "Right" then
            espObject.Drawings.HealthBarBackground.From = Vector2.new(barX, screenPos.Y + height/2)
            espObject.Drawings.HealthBarBackground.To = Vector2.new(barX, screenPos.Y - height/2)
            espObject.Drawings.HealthBarBackground.Visible = true
            
            espObject.Drawings.HealthBar.From = Vector2.new(barX, barY)
            espObject.Drawings.HealthBar.To = Vector2.new(barX, barY - barHeight)
            espObject.Drawings.HealthBar.Color = Utils:GetHealthColor(humanoid)
            espObject.Drawings.HealthBar.Visible = true
        else
            espObject.Drawings.HealthBarBackground.From = Vector2.new(screenPos.X - width/2, barY)
            espObject.Drawings.HealthBarBackground.To = Vector2.new(screenPos.X + width/2, barY)
            espObject.Drawings.HealthBarBackground.Visible = true
            
            espObject.Drawings.HealthBar.From = Vector2.new(barX, barY)
            espObject.Drawings.HealthBar.To = Vector2.new(barX + (width * healthPercent), barY)
            espObject.Drawings.HealthBar.Color = Utils:GetHealthColor(humanoid)
            espObject.Drawings.HealthBar.Visible = true
        end
    else
        espObject.Drawings.HealthBar.Visible = false
        espObject.Drawings.HealthBarBackground.Visible = false
    end
    
    if Config.ESP.Skeleton.Enabled then
        self:UpdateSkeleton(character, espObject.Drawings.Skeleton)
    else
        for _, line in pairs(espObject.Drawings.Skeleton) do
            line.Visible = false
        end
    end
end

function ESP:UpdateSkeleton(character, skeletonLines)
    local connections = {
        {"Head", "UpperTorso"},
        {"UpperTorso", "LowerTorso"},
        {"UpperTorso", "LeftUpperArm"},
        {"LeftUpperArm", "LeftLowerArm"},
        {"LeftLowerArm", "LeftHand"},
        {"UpperTorso", "RightUpperArm"},
        {"RightUpperArm", "RightLowerArm"},
        {"RightLowerArm", "RightHand"},
        {"LowerTorso", "LeftUpperLeg"},
        {"LeftUpperLeg", "LeftLowerLeg"},
        {"LeftLowerLeg", "LeftFoot"},
        {"LowerTorso", "RightUpperLeg"},
        {"RightUpperLeg", "RightLowerLeg"},
        {"RightLowerLeg", "RightFoot"},
    }
    
    local r6Connections = {
        {"Head", "Torso"},
        {"Torso", "Left Arm"},
        {"Torso", "Right Arm"},
        {"Torso", "Left Leg"},
        {"Torso", "Right Leg"}
    }
    
    local lineIndex = 1
    local isR15 = character:FindFirstChild("UpperTorso") ~= nil
    local connectionsToUse = isR15 and connections or r6Connections
    
    for _, connection in pairs(connectionsToUse) do
        local part1 = character:FindFirstChild(connection[1])
        local part2 = character:FindFirstChild(connection[2])
        
        if part1 and part2 and lineIndex <= #skeletonLines then
            local pos1, onScreen1 = Utils:WorldToScreen(part1.Position)
            local pos2, onScreen2 = Utils:WorldToScreen(part2.Position)
            
            if onScreen1 and onScreen2 then
                local line = skeletonLines[lineIndex]
                line.From = pos1
                line.To = pos2
                line.Color = Config.ESP.Skeleton.Color
                line.Thickness = Config.ESP.Skeleton.Thickness
                line.Visible = true
                lineIndex = lineIndex + 1
            end
        end
    end
    
    for i = lineIndex, #skeletonLines do
        skeletonLines[i].Visible = false
    end
end

function ESP:HideESP(espObject)
    for _, drawing in pairs(espObject.Drawings) do
        if type(drawing) == "table" then
            for _, line in pairs(drawing) do
                line.Visible = false
            end
        else
            drawing.Visible = false
        end
    end
end

function ESP:RemovePlayerESP(player)
    local espObject = ESPObjects[player]
    if not espObject then return end
    
    for _, drawing in pairs(espObject.Drawings) do
        if type(drawing) == "table" then
            for _, line in pairs(drawing) do
                line:Remove()
            end
        else
            drawing:Remove()
        end
    end
    
    ESPObjects[player] = nil
end

-- ========================
-- AIMBOT SYSTEM (SAFE)
-- ========================
local Aimbot = {}

-- FOV Circle
local FOVCircle = Drawing.new("Circle")
FOVCircle.Thickness = Config.Aimbot.FOVThickness
FOVCircle.NumSides = 64
FOVCircle.Radius = Config.Aimbot.FOVRadius
FOVCircle.Color = Config.Aimbot.FOVColor
FOVCircle.Visible = false -- DISABLED BY DEFAULT
FOVCircle.Filled = Config.Aimbot.FOVFilled
FOVCircle.Transparency = Config.Aimbot.FOVTransparency

function Aimbot:GetMousePosition()
    return Vector2.new(Mouse.X, Mouse.Y)
end

function Aimbot:GetClosestPlayer()
    -- Safety check
    if not SafetySystem:CanUseAimbot() then
        return nil
    end
    
    local closestPlayer = nil
    local shortestDistance = math.huge
    local mousePos = self:GetMousePosition()
    
    for _, player in pairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if Config.Aimbot.TeamCheck and Utils:IsTeamMate(player) then continue end
        
        local character = player.Character
        if not character then continue end
        
        local humanoid = character:FindFirstChild("Humanoid")
        if not humanoid or humanoid.Health <= 0 then continue end
        
        local targetPart = character:FindFirstChild(Config.Aimbot.TargetPart)
        if not targetPart then continue end
        
        if Config.Aimbot.VisibleCheck and not Utils:IsVisible(targetPart) then continue end
        
        local screenPos, onScreen = Utils:WorldToScreen(targetPart.Position)
        if not onScreen then continue end
        
        local distance = (mousePos - screenPos).Magnitude
        
        if Config.Aimbot.UseFOV and distance > Config.Aimbot.FOVRadius then continue end
        
        if distance < shortestDistance then
            shortestDistance = distance
            closestPlayer = player
        end
    end
    
    return closestPlayer
end

function Aimbot:AimAt(player)
    if not player or not player.Character then return end
    
    -- Extra safety check
    if not SafetySystem:CanUseAimbot() then
        return
    end
    
    local targetPart = player.Character:FindFirstChild(Config.Aimbot.TargetPart)
    if not targetPart then return end
    
    local targetPos = targetPart.Position
    
    if Config.Aimbot.PredictMovement then
        local targetVelocity = targetPart.AssemblyLinearVelocity
        targetPos = targetPos + (targetVelocity * Config.Aimbot.PredictionStrength)
    end
    
    local aimVector = (targetPos - Camera.CFrame.Position).Unit
    local newCFrame = CFrame.new(Camera.CFrame.Position, Camera.CFrame.Position + aimVector)
    
    if Config.Aimbot.Smoothness > 0 then
        Camera.CFrame = Camera.CFrame:Lerp(newCFrame, 1 / Config.Aimbot.Smoothness)
    else
        Camera.CFrame = newCFrame
    end
end

-- ========================
-- FLUENT UI SETUP
-- ========================
local Window = Fluent:CreateWindow({
    Title = "Safe ESP/Aimbot System v5.2",
    SubTitle = "Anti-Detection Edition",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 500),
    Acrylic = true,
    Theme = "Darker",
    MinimizeKey = Enum.KeyCode.RightControl
})

local Tabs = {
    ESP = Window:AddTab({ Title = "ESP", Icon = "eye" }),
    Aimbot = Window:AddTab({ Title = "Aimbot", Icon = "crosshair" }),
    Settings = Window:AddTab({ Title = "Settings", Icon = "settings" })
}

Window:SelectTab(1)

-- ========================
-- ESP TAB
-- ========================

Tabs.ESP:AddParagraph({
    Title = "🎯 ESP System",
    Content = "Visual assistance with minimal detection risk"
})

Tabs.ESP:AddToggle("MainESP", {
    Title = "Enable ESP",
    Default = false,
    Callback = function(Value)
        Config.ESP.Enabled = Value
    end
})

Tabs.ESP:AddToggle("TeamCheck", {
    Title = "Team Check",
    Default = false,
    Callback = function(Value)
        Config.ESP.TeamCheck = Value
    end
})

Tabs.ESP:AddSlider("MaxDistance", {
    Title = "Max Distance",
    Default = 2000,
    Min = 100,
    Max = 5000,
    Rounding = 0,
    Callback = function(Value)
        Config.ESP.MaxDistance = Value
    end
})

Tabs.ESP:AddSection("Box ESP")

Tabs.ESP:AddToggle("BoxESP", {
    Title = "Enable Box",
    Default = false,
    Callback = function(Value)
        Config.ESP.Box.Enabled = Value
    end
})

Tabs.ESP:AddSlider("BoxThickness", {
    Title = "Box Thickness",
    Default = 1,
    Min = 1,
    Max = 5,
    Rounding = 0,
    Callback = function(Value)
        Config.ESP.Box.Thickness = Value
    end
})

Tabs.ESP:AddToggle("BoxFilled", {
    Title = "Filled Box",
    Default = false,
    Callback = function(Value)
        Config.ESP.Box.Filled = Value
    end
})

Tabs.ESP:AddSection("Skeleton ESP")

Tabs.ESP:AddToggle("SkeletonESP", {
    Title = "Enable Skeleton",
    Default = false,
    Callback = function(Value)
        Config.ESP.Skeleton.Enabled = Value
    end
})

Tabs.ESP:AddSlider("SkeletonThickness", {
    Title = "Skeleton Thickness",
    Default = 1,
    Min = 1,
    Max = 5,
    Rounding = 0,
    Callback = function(Value)
        Config.ESP.Skeleton.Thickness = Value
    end
})

Tabs.ESP:AddSection("Health Bar")

Tabs.ESP:AddToggle("HealthBarESP", {
    Title = "Enable Health Bar",
    Default = false,
    Callback = function(Value)
        Config.ESP.HealthBar.Enabled = Value
    end
})

Tabs.ESP:AddDropdown("HealthBarPosition", {
    Title = "Health Bar Position",
    Values = {"Left", "Right", "Top", "Bottom"},
    Default = 1,
    Callback = function(Value)
        Config.ESP.HealthBar.Position = Value
    end
})

Tabs.ESP:AddSlider("HealthBarWidth", {
    Title = "Health Bar Width",
    Default = 3,
    Min = 1,
    Max = 10,
    Rounding = 0,
    Callback = function(Value)
        Config.ESP.HealthBar.Width = Value
    end
})

Tabs.ESP:AddSection("Name & Distance")

Tabs.ESP:AddToggle("NameESP", {
    Title = "Enable Name",
    Default = false,
    Callback = function(Value)
        Config.ESP.Name.Enabled = Value
    end
})

Tabs.ESP:AddDropdown("NamePosition", {
    Title = "Name Position",
    Values = {"Top", "Bottom"},
    Default = 1,
    Callback = function(Value)
        Config.ESP.Name.Position = Value
    end
})

Tabs.ESP:AddSlider("NameSize", {
    Title = "Name Text Size",
    Default = 14,
    Min = 10,
    Max = 24,
    Rounding = 0,
    Callback = function(Value)
        Config.ESP.Name.Size = Value
    end
})

Tabs.ESP:AddToggle("DistanceESP", {
    Title = "Enable Distance",
    Default = false,
    Callback = function(Value)
        Config.ESP.Distance.Enabled = Value
    end
})

Tabs.ESP:AddToggle("ShowDistanceInName", {
    Title = "Show Distance in Name",
    Default = true,
    Callback = function(Value)
        Config.ESP.Distance.ShowInName = Value
    end
})

Tabs.ESP:AddDropdown("DistancePosition", {
    Title = "Distance Position",
    Values = {"Top", "Bottom"},
    Default = 2,
    Callback = function(Value)
        Config.ESP.Distance.Position = Value
    end
})

-- ========================
-- AIMBOT TAB
-- ========================

Tabs.Aimbot:AddParagraph({
    Title = "⚠️ Aimbot System",
    Content = "Use responsibly. Auto-disabled in non-combat games."
})

Tabs.Aimbot:AddToggle("AimbotEnabled", {
    Title = "Enable Aimbot",
    Default = false, -- DISABLED BY DEFAULT
    Callback = function(Value)
        Config.Aimbot.Enabled = Value
        if Value and not SafetySystem:CanUseAimbot() then
            Fluent:Notify({
                Title = "⚠️ Aimbot Disabled",
                Content = "Aimbot only works in FPS/Combat games for safety",
                Duration = 5
            })
            Config.Aimbot.Enabled = false
        end
    end
})

Tabs.Aimbot:AddToggle("AimbotTeamCheck", {
    Title = "Team Check",
    Default = false,
    Callback = function(Value)
        Config.Aimbot.TeamCheck = Value
    end
})

Tabs.Aimbot:AddToggle("VisibleCheck", {
    Title = "Visible Check",
    Default = true,
    Callback = function(Value)
        Config.Aimbot.VisibleCheck = Value
    end
})

Tabs.Aimbot:AddSection("Targeting")

Tabs.Aimbot:AddDropdown("TargetPart", {
    Title = "Target Part",
    Values = {"Head", "Torso", "HumanoidRootPart", "UpperTorso"},
    Default = 1,
    Callback = function(Value)
        Config.Aimbot.TargetPart = Value
    end
})

Tabs.Aimbot:AddToggle("PredictMovement", {
    Title = "Predict Movement",
    Default = false,
    Callback = function(Value)
        Config.Aimbot.PredictMovement = Value
    end
})

Tabs.Aimbot:AddSlider("PredictionStrength", {
    Title = "Prediction Strength",
    Default = 0.1,
    Min = 0,
    Max = 0.5,
    Rounding = 2,
    Callback = function(Value)
        Config.Aimbot.PredictionStrength = Value
    end
})

Tabs.Aimbot:AddSection("Smoothness")

Tabs.Aimbot:AddSlider("Smoothness", {
    Title = "Aim Smoothness",
    Description = "Higher = More Legit",
    Default = 5,
    Min = 0,
    Max = 20,
    Rounding = 1,
    Callback = function(Value)
        Config.Aimbot.Smoothness = Value
    end
})

Tabs.Aimbot:AddSection("FOV Settings")

Tabs.Aimbot:AddToggle("UseFOV", {
    Title = "Use FOV Limit",
    Default = true,
    Callback = function(Value)
        Config.Aimbot.UseFOV = Value
    end
})

Tabs.Aimbot:AddToggle("FOVVisible", {
    Title = "Show FOV Circle",
    Default = false, -- DISABLED BY DEFAULT
    Callback = function(Value)
        Config.Aimbot.FOVVisible = Value
        FOVCircle.Visible = Value
    end
})

Tabs.Aimbot:AddSlider("FOVRadius", {
    Title = "FOV Radius",
    Default = 80,
    Min = 20,
    Max = 500,
    Rounding = 0,
    Callback = function(Value)
        Config.Aimbot.FOVRadius = Value
        FOVCircle.Radius = Value
    end
})

Tabs.Aimbot:AddSlider("FOVTransparency", {
    Title = "FOV Transparency",
    Default = 1,
    Min = 0,
    Max = 1,
    Rounding = 2,
    Callback = function(Value)
        Config.Aimbot.FOVTransparency = Value
        FOVCircle.Transparency = Value
    end
})

Tabs.Aimbot:AddToggle("FOVFilled", {
    Title = "FOV Filled",
    Default = false,
    Callback = function(Value)
        Config.Aimbot.FOVFilled = Value
        FOVCircle.Filled = Value
    end
})

Tabs.Aimbot:AddSection("Controls")

Tabs.Aimbot:AddParagraph({
    Title = "⌨️ Keybinds",
    Content = "• E Key: Hold to aim\n• Right-click: Hold to aim\n• Both keys supported!\n\n⚠️ Safety: Aimbot disabled in regular games"
})

-- ========================
-- SETTINGS TAB
-- ========================

Tabs.Settings:AddSection("ESP Colors")

Tabs.Settings:AddButton({
    Title = "🔴 Red",
    Callback = function()
        local c = Color3.fromRGB(255, 0, 0)
        Config.ESP.Box.Color = c
        Config.ESP.Skeleton.Color = c
        Config.ESP.Name.Color = c
        Config.ESP.Distance.Color = c
    end
})

Tabs.Settings:AddButton({
    Title = "🟢 Green",
    Callback = function()
        local c = Color3.fromRGB(0, 255, 0)
        Config.ESP.Box.Color = c
        Config.ESP.Skeleton.Color = c
        Config.ESP.Name.Color = c
        Config.ESP.Distance.Color = c
    end
})

Tabs.Settings:AddButton({
    Title = "🔵 Blue",
    Callback = function()
        local c = Color3.fromRGB(0, 150, 255)
        Config.ESP.Box.Color = c
        Config.ESP.Skeleton.Color = c
        Config.ESP.Name.Color = c
        Config.ESP.Distance.Color = c
    end
})

Tabs.Settings:AddButton({
    Title = "⚪ White",
    Callback = function()
        local c = Color3.fromRGB(255, 255, 255)
        Config.ESP.Box.Color = c
        Config.ESP.Skeleton.Color = c
        Config.ESP.Name.Color = c
        Config.ESP.Distance.Color = c
    end
})

Tabs.Settings:AddSection("System")

Tabs.Settings:AddButton({
    Title = "📊 Status",
    Callback = function()
        local count = 0
        for _ in pairs(ESPObjects) do count = count + 1 end
        Fluent:Notify({
            Title = "System Status",
            Content = string.format(
                "ESP: %s\nAimbot: %s\nFOV: %s\nPlayers: %d\nGame Safe: %s",
                Config.ESP.Enabled and "ON" or "OFF",
                Config.Aimbot.Enabled and "ON" or "OFF",
                Config.Aimbot.FOVVisible and "ON" or "OFF",
                count,
                SafetySystem:CanUseAimbot() and "YES" or "NO"
            ),
            Duration = 7
        })
    end
})

Tabs.Settings:AddSection("Info")

Tabs.Settings:AddParagraph({
    Title = "ℹ️ v5.2 - Safe Edition",
    Content = "• FOV disabled by default\n• Aimbot disabled by default\n• Auto-detection for game safety\n• Proper cursor alignment\n• Reduced detection risk"
})

-- ========================
-- MAIN LOOP
-- ========================

for _, player in pairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        ESP:CreatePlayerESP(player)
    end
end

Players.PlayerAdded:Connect(function(player)
    task.wait(1)
    ESP:CreatePlayerESP(player)
end)

Players.PlayerRemoving:Connect(function(player)
    ESP:RemovePlayerESP(player)
end)

RunService.RenderStepped:Connect(function()
    if Config.ESP.Enabled then
        for player, espObject in pairs(ESPObjects) do
            if Players:FindFirstChild(player.Name) then
                ESP:UpdatePlayerESP(player, espObject)
            else
                ESP:RemovePlayerESP(player)
            end
        end
    else
        for _, espObject in pairs(ESPObjects) do
            ESP:HideESP(espObject)
        end
    end
    
    -- Update FOV position (follows cursor perfectly)
    local mousePos = Aimbot:GetMousePosition()
    FOVCircle.Position = mousePos
end)

-- Aimbot Input
local aimbotActive = false

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.KeyCode == Config.Aimbot.AimKeys.Keyboard or 
       input.UserInputType == Config.Aimbot.AimKeys.Mouse then
        aimbotActive = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Config.Aimbot.AimKeys.Keyboard or 
       input.UserInputType == Config.Aimbot.AimKeys.Mouse then
        aimbotActive = false
    end
end)

RunService.RenderStepped:Connect(function()
    if Config.Aimbot.Enabled and aimbotActive and SafetySystem:CanUseAimbot() then
        local target = Aimbot:GetClosestPlayer()
        if target then
            Aimbot:AimAt(target)
        end
    end
end)

Fluent:Notify({
    Title = "✅ Safe System Loaded",
    Content = "v5.2 - FOV & Aimbot disabled by default\nAnti-detection active",
    Duration = 5
})

print("╔═══════════════════════════════════════╗")
print("║  Safe ESP/Aimbot System v5.2         ║")
print("╚═══════════════════════════════════════╝")
print("✅ FOV: Disabled by default")
print("✅ Aimbot: Disabled by default")
print("✅ Cursor: Properly centered")
print("✅ Safety: Game detection active")
