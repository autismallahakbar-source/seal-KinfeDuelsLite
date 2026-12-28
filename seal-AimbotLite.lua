local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
    Name = "Seal Aimbot (Better use this for knife duels)",
    LoadingTitle = "Seal Aimbot",
    LoadingSubtitle = "by Seal",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "SealScript",
        FileName = "Config"
    },
    KeySystem = false,
})

local MainTab = Window:CreateTab("Aimbot", nil)
local ESPTab = Window:CreateTab("ESP", nil)
local ChecksTab = Window:CreateTab("Checks", nil)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Settings = {
    FOVRadius = 130,
    MaxDistance = 500,
    Smoothness = 0.5,
    AimbotEnabled = false,
    ESPEnabled = true,
    ESPColor = Color3.fromRGB(255, 50, 50),
    ESPTransparency = 1,
    ESPThickness = 5,
    TeamCheck = false,
    WallCheck = false,
    StealthMode = false,
}

local WhiteList = {}

local function isWhiteListed(player)
    return WhiteList[player.Name] == true
end

local function addToWhiteList(name)
    name = string.lower(name)
    WhiteList[name] = true
    for _, p in ipairs(Players:GetPlayers()) do
        if string.lower(p.Name) == name then
            WhiteList[p.Name] = true
            break
        end
    end
end

local function removeFromWhiteList(name)
    name = string.lower(name)
    WhiteList[name] = nil
    for _, p in ipairs(Players:GetPlayers()) do
        if string.lower(p.Name) == name then
            WhiteList[p.Name] = nil
            break
        end
    end
end

local function isTeammate(player)
    if player == LocalPlayer then return true end

    if LocalPlayer.Team and player.Team and LocalPlayer.Team == player.Team then
        return true
    end

    if LocalPlayer.TeamColor and player.TeamColor then
        if LocalPlayer.TeamColor ~= BrickColor.new("White")
           and LocalPlayer.TeamColor ~= BrickColor.new("Medium stone grey")
           and LocalPlayer.TeamColor == player.TeamColor then
            return true
        end
    end

    local attrNames = {"Team", "Side", "Ally", "TeamId", "team", "side"}
    for _, attr in ipairs(attrNames) do
        local myVal = LocalPlayer:GetAttribute(attr)
        local theirVal = player:GetAttribute(attr)
        if myVal ~= nil and theirVal ~= nil and myVal == theirVal then
            return true
        end
    end

    if _G.Teams and type(_G.Teams) == "table" then
        local myTeam = _G.Teams[LocalPlayer.UserId] or _G.Teams[LocalPlayer.Name]
        local theirTeam = _G.Teams[player.UserId] or _G.Teams[player.Name]
        if myTeam and theirTeam and myTeam == theirTeam then
            return true
        end
    end

    return false
end

local FOVCircle = Drawing.new("Circle")
FOVCircle.Visible = false
FOVCircle.Radius = Settings.FOVRadius
FOVCircle.Thickness = 2
FOVCircle.Color = Color3.fromRGB(0, 255, 255)
FOVCircle.Filled = false
FOVCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

local ESPBoxes = {}

local function createESP(player)
    if player == LocalPlayer then return end
    if ESPBoxes[player] then return end

    local box = Drawing.new("Square")
    box.Visible = true
    box.Color = Settings.ESPColor
    box.Thickness = Settings.ESPThickness
    box.Filled = false
    box.Transparency = Settings.ESPTransparency
    ESPBoxes[player] = box
end

local function updateESP()
    for player, box in pairs(ESPBoxes) do
        local char = player.Character
        if not char or not char.PrimaryPart then
            box.Visible = false
            continue
        end

        if isWhiteListed(player) then
            box.Visible = false
            continue
        end

        if Settings.TeamCheck and isTeammate(player) then
            box.Visible = false
            continue
        end

        local myChar = LocalPlayer.Character
        if myChar and myChar.PrimaryPart then
            local worldDist = (myChar.PrimaryPart.Position - char.PrimaryPart.Position).Magnitude
            if worldDist > Settings.MaxDistance then
                box.Visible = false
                continue
            end
        end

        local root = char.PrimaryPart
        local pos = root.Position
        local size = root.Size

        local head = char:FindFirstChild("Head")
        local topPos = head and head.Position or pos + Vector3.new(0, 2, 0)
        local bottomPos = pos - Vector3.new(0, size.Y / 2, 0)
        local topPoint, topOnScreen = Camera:WorldToViewportPoint(topPos + Vector3.new(0, 1, 0))
        local bottomPoint, bottomOnScreen = Camera:WorldToViewportPoint(bottomPos)

        if not topOnScreen or not bottomOnScreen then
            box.Visible = false
            continue
        end

        local height = topPoint.Y - bottomPoint.Y
        local width = height * 0.5

        box.Size = Vector2.new(width, height)
        box.Position = Vector2.new(topPoint.X - width/2, topPoint.Y - height)
        box.Visible = true
    end
end

local function cleanUpESP(player)
    if ESPBoxes[player] then
        ESPBoxes[player]:Remove()
        ESPBoxes[player] = nil
    end
end

local function refreshAllESP()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then createESP(player) end
    end
end

local function disableAllESP()
    for _, box in pairs(ESPBoxes) do
        box.Visible = false
    end
end

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        if Settings.ESPEnabled and not Settings.StealthMode then createESP(player) end
    end)
    if player.Character and Settings.ESPEnabled and not Settings.StealthMode then createESP(player) end
end)

Players.PlayerRemoving:Connect(cleanUpESP)

for _, player in ipairs(Players:GetPlayers()) do
    if player ~= LocalPlayer and Settings.ESPEnabled and not Settings.StealthMode then
        createESP(player)
    end
end

local function hasLineOfSight(targetPart)
    local char = LocalPlayer.Character
    if not char then return false end
    local myHead = char:FindFirstChild("Head")
    if not myHead then return false end

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = {char, targetPart.Parent}

    local direction = targetPart.Position - myHead.Position
    local result = Workspace:Raycast(myHead.Position, direction, rayParams)

    return result == nil
end

local function getClosestEnemyHead()
    local closest = nil
    local shortestDist = Settings.FOVRadius
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

    local myChar = LocalPlayer.Character
    if not myChar then return nil end
    local myRoot = myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end

    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        local char = player.Character
        if not char then continue end

        if isWhiteListed(player) then continue end
        if Settings.TeamCheck and isTeammate(player) then continue end

        local head = char:FindFirstChild("Head")
        if not head then continue end

        local worldDist = (myRoot.Position - head.Position).Magnitude
        if worldDist > Settings.MaxDistance then continue end

        if Settings.WallCheck then
            if not hasLineOfSight(head) then continue end
        end

        local pos, onScreen = Camera:WorldToViewportPoint(head.Position)
        if not onScreen then continue end

        local dist = (Vector2.new(pos.X, pos.Y) - center).Magnitude
        if dist < shortestDist then
            shortestDist = dist
            closest = head
        end
    end
    return closest
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end

    if input.KeyCode == Enum.KeyCode.E then
        Settings.AimbotEnabled = not Settings.AimbotEnabled
        Rayfield:Notify({
            Title = "Aimbot",
            Content = Settings.AimbotEnabled and "Enabled" or "Disabled",
            Duration = 2,
        })
    end

    if input.KeyCode == Enum.KeyCode.G then
        Settings.ESPEnabled = not Settings.ESPEnabled
        if Settings.ESPEnabled then
            refreshAllESP()
        else
            disableAllESP()
        end
        Rayfield:Notify({
            Title = "ESP",
            Content = Settings.ESPEnabled and "Enabled" or "Disabled",
            Duration = 2,
        })
    end

    if input.KeyCode == Enum.KeyCode.Equals then
        Settings.StealthMode = not Settings.StealthMode
        if Settings.StealthMode then
            disableAllESP()
            FOVCircle.Visible = false
        else
            if Settings.ESPEnabled then refreshAllESP() end
        end
        Rayfield:Notify({
            Title = "Stealth Mode",
            Content = Settings.StealthMode and "ON (visuals hidden)" or "OFF",
            Duration = 2,
        })
    end
end)

RunService.RenderStepped:Connect(function()
    if Settings.ESPEnabled and not Settings.StealthMode then
        updateESP()
    else
        for _, box in pairs(ESPBoxes) do
            box.Visible = false
        end
    end

    if not Settings.AimbotEnabled then
        FOVCircle.Visible = false
        return
    end

    if not Settings.StealthMode then
        FOVCircle.Visible = true
        FOVCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    else
        FOVCircle.Visible = false
    end

    local targetHead = getClosestEnemyHead()
    if targetHead then
        local lookAt = targetHead.Position
        local currentCF = Camera.CFrame
        local targetCF = CFrame.new(currentCF.Position, lookAt)
        Camera.CFrame = currentCF:Lerp(targetCF, Settings.Smoothness)
    end
end)

Camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
    FOVCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
end)

MainTab:CreateToggle({
    Name = "Aimbot [E]",
    CurrentValue = false,
    Flag = "aimbot_enabled",
    Callback = function(Value)
        Settings.AimbotEnabled = Value
        if not Value then FOVCircle.Visible = false end
    end
})

MainTab:CreateSlider({
    Name = "Aim Radius (studs)",
    Range = {10, 5000},
    Increment = 10,
    Suffix = " studs",
    CurrentValue = 500,
    Flag = "max_distance",
    Callback = function(Value)
        Settings.MaxDistance = Value
    end
})

MainTab:CreateSlider({
    Name = "FOV Radius (screen px)",
    Range = {50, 300},
    Increment = 5,
    Suffix = "px",
    CurrentValue = 130,
    Flag = "fov_radius",
    Callback = function(Value)
        Settings.FOVRadius = Value
        FOVCircle.Radius = Value
    end
})

MainTab:CreateSlider({
    Name = "Smoothness",
    Range = {0.3, 1.0},
    Increment = 0.05,
    Suffix = "",
    CurrentValue = 0.5,
    Flag = "smoothness",
    Callback = function(Value)
        Settings.Smoothness = Value
    end,
})

ESPTab:CreateToggle({
    Name = "ESP [G]",
    CurrentValue = true,
    Flag = "esp_enabled",
    Callback = function(Value)
        Settings.ESPEnabled = Value
        if Value and not Settings.StealthMode then
            refreshAllESP()
        else
            disableAllESP()
        end
    end,
})

ChecksTab:CreateToggle({
    Name = "Team Check",
    CurrentValue = false,
    Flag = "team_check",
    Callback = function(Value)
        Settings.TeamCheck = Value
    end,
})

ChecksTab:CreateToggle({
    Name = "Wall Check",
    CurrentValue = false,
    Flag = "wall_check",
    Callback = function(Value)
        Settings.WallCheck = Value
    end,
})

ChecksTab:CreateInput({
    Name = "White List (add nickname)",
    PlaceholderText = "Enter nickname",
    RemoveTextAfterFocusLost = true,
    Flag = "whitelist_input",
    Callback = function(Text)
        if Text and Text ~= "" then
            addToWhiteList(Text)
            Rayfield:Notify({
                Title = "White List",
                Content = "Added: " .. Text,
                Duration = 2,
            })
        end
    end,
})

Rayfield:Notify({
    Title = "Seal Aimbot Loaded",
    Content = "E = Aimbot | G = ESP | = = Stealth",
    Duration = 4,
})

print("🦭")