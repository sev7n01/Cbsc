--! lsp disable
-- CBECS: Counter-Blox Enhanced Combat System - Unchained Edition

-- Core Services
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera

-- Configuration Defaults
local Config = {
    AimbotEnabled = false,
    AimbotKey = Enum.KeyCode.RightControl, -- PC Activation Key
    AimbotFOV = 100,                     -- Field of View for Aimbot (pixels from screen center)
    AimbotSmoothness = 0.15,             -- How smoothly the aimbot moves (0 = instant, 1 = very slow)
    AimbotTargetPart = "Head",           -- Target part: "Head", "UpperTorso"

    ESPEnabled = false,
    ESPShowNames = true,
    ESPShowHealth = true,
    ESPShowDistance = true,
    ESPBoxEnabled = false,
    ESPLineEnabled = false,
    ESPOffscreenIndicators = true,

    UIScale = 1.0,                       -- Scale the UI for mobile/PC
}

-- UI Variables
local UI_SIZE = UDim2.new(0, 200, 0, 300) -- Base size for UI
local UI_FONT = Enum.Font.SourceSansBold
local UI_TEXT_COLOR = Color3.new(1, 1, 1) -- White
local UI_BG_COLOR_DARK = Color3.new(0.15, 0.15, 0.15) -- Dark Grey
local UI_BG_COLOR_LIGHT = Color3.new(0.25, 0.25, 0.25) -- Lighter Grey
local UI_ACCENT_COLOR = Color3.new(0.2, 0.7, 1) -- Blue

-- --- Utility Functions ---

function GetTeam(player)
    -- Counter-Blox specific team logic may vary, this is a generic approach
    -- In Counter-Blox, teams are usually "Red" and "Blue" or "Terrorists" and "Counter-Terrorists"
    -- You might need to adjust this based on actual team names or properties in game.
    local team = player.Team
    if team then
        return team.Name
    end
    return nil
end

function IsEnemy(player)
    if not player or player == LocalPlayer then return false end
    if player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0 then
        local localTeam = GetTeam(LocalPlayer)
        local playerTeam = GetTeam(player)
        return localTeam and playerTeam and (localTeam ~= playerTeam)
    end
    return false
end

function GetDistanceFromCharacter(targetChar)
    if not LocalPlayer.Character or not targetChar then return math.huge end
    local distance = (LocalPlayer.Character.PrimaryPart.Position - targetChar.PrimaryPart.Position).magnitude
    return math.floor(distance)
end

function WorldToScreen(position)
    local vec, onScreen = Camera:WorldToScreenPoint(position)
    return Vector2.new(vec.X, vec.Y), onScreen
end

function GetClosestEnemy()
    local closestEnemy = nil
    local minDistance = math.huge
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

    for _, player in ipairs(Players:GetPlayers()) do
        if IsEnemy(player) and player.Character and player.Character:FindFirstChild(Config.AimbotTargetPart) then
            local targetPart = player.Character:FindFirstChild(Config.AimbotTargetPart)
            if targetPart then
                local screenPos, onScreen = WorldToScreen(targetPart.Position)
                if onScreen then
                    local distanceToCenter = (screenPos - center).magnitude
                    if distanceToCenter <= Config.AimbotFOV and distanceToCenter < minDistance then
                        minDistance = distanceToCenter
                        closestEnemy = targetPart
                    end
                end
            end
        end
    end
    return closestEnemy
end

-- --- Aimbot Logic ---
local function AimbotLoop()
    if not Config.AimbotEnabled or not LocalPlayer.Character then return end

    local target = GetClosestEnemy()
    if target and (UserInputService:IsKeyDown(Config.AimbotKey) or UserInputService:IsMouseButtonDown(Enum.UserInputType.MouseButton2)) then -- Also works with Right Click
        local char = LocalPlayer.Character
        local head = char:FindFirstChild("Head") or char.PrimaryPart

        if head then
            local targetPosition = target.Position
            
            -- Compensate for recoil/bullet drop if needed (advanced, not implemented here)
            -- targetPosition = targetPosition + Vector3.new(0, recoil_compensation, 0) 

            local currentCFrame = Camera.CFrame
            local desiredCFrame = CFrame.new(head.Position, targetPosition)
            local newLookVector = desiredCFrame.LookVector
            
            -- Apply smoothness
            local smoothLookVector = currentCFrame.LookVector:Lerp(newLookVector, Config.AimbotSmoothness)
            
            -- Update camera CFrame - this usually only works if the camera type is "Scriptable"
            -- Or, if the executor allows setting the camera's CFrame directly for the client
            -- For typical Roblox games, aimbot often involves manipulating the tool's lookvector
            -- or directly setting the local player's mouse.Hit CFrame.
            
            -- Attempting to manipulate tool LookVector if character has a tool equipped
            local tool = char:FindFirstChildOfClass("Tool")
            if tool and tool:FindFirstChild("Handle") then
                local handle = tool.Handle
                local desiredHit = CFrame.new(head.Position, targetPosition)
                -- This is a simplified approach. Advanced aimbots would calculate mouse.Hit
                -- and update it directly to simulate accurate aiming.
                
                -- Directly setting camera CFrame (most common for external exploits)
                Camera.CFrame = CFrame.new(Camera.CFrame.p, Camera.CFrame.p + smoothLookVector)
            else
                -- If no tool, just move the camera for a visual aim
                Camera.CFrame = CFrame.new(Camera.CFrame.p, Camera.CFrame.p + smoothLookVector)
            end
        end
    end
end

-- --- ESP Logic ---
local espObjects = {} -- Stores BillboardGuis for ESP

local function CreateESPObject(player, char)
    local espHolder = Instance.new("Model")
    espHolder.Name = "ESP_" .. player.Name
    espHolder.Parent = Workspace

    local billboard = Instance.new("BillboardGui")
    billboard.AlwaysOnTop = true
    billboard.ExtentsOffset = Vector3.new(0, 2, 0) -- Adjust to be above head
    billboard.Size = UDim2.new(0, 150, 0, 70)
    billboard.StudsOffset = Vector3.new(0, 2, 0)
    billboard.Adornee = char.PrimaryPart -- Adorn to the player's primary part (e.g., HumanoidRootPart)
    billboard.Parent = espHolder

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 1, 0)
    frame.BackgroundTransparency = 0.5
    frame.BackgroundColor3 = Color3.new(1, 0, 0) -- Red for enemy
    frame.BorderSizePixel = 0
    frame.Parent = billboard

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 0.3, 0)
    nameLabel.Position = UDim2.new(0, 0, 0, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Font = UI_FONT
    nameLabel.TextColor3 = UI_TEXT_COLOR
    nameLabel.TextSize = 14
    nameLabel.TextXAlignment = Enum.TextXAlignment.Center
    nameLabel.TextYAlignment = Enum.TextYAlignment.Top
    nameLabel.Parent = frame

    local healthLabel = Instance.new("TextLabel")
    healthLabel.Size = UDim2.new(1, 0, 0.3, 0)
    healthLabel.Position = UDim2.new(0, 0, 0.3, 0)
    healthLabel.BackgroundTransparency = 1
    healthLabel.Font = UI_FONT
    healthLabel.TextColor3 = UI_TEXT_COLOR
    healthLabel.TextSize = 12
    healthLabel.TextXAlignment = Enum.TextXAlignment.Center
    healthLabel.Parent = frame

    local distanceLabel = Instance.new("TextLabel")
    distanceLabel.Size = UDim2.new(1, 0, 0.3, 0)
    distanceLabel.Position = UDim2.new(0, 0, 0.6, 0)
    distanceLabel.BackgroundTransparency = 1
    distanceLabel.Font = UI_FONT
    distanceLabel.TextColor3 = UI_TEXT_COLOR
    distanceLabel.TextSize = 12
    distanceLabel.TextXAlignment = Enum.TextXAlignment.Center
    distanceLabel.Parent = frame
    
    local espBox = Instance.new("BoxHandleAdornment")
    espBox.Adornee = char -- Adorn to the character model
    espBox.AlwaysOnTop = true
    espBox.Color3 = Color3.new(1,0,0) -- Red
    espBox.Transparency = 0.5
    espBox.ZIndex = 1
    espBox.Visible = Config.ESPBoxEnabled
    espBox.Parent = espHolder

    local espLine = Instance.new("LineHandleAdornment")
    espLine.Adornee = LocalPlayer.Character.PrimaryPart -- Line from local player
    espLine.AlwaysOnTop = true
    espLine.Color3 = Color3.new(1,0,0) -- Red
    espLine.Thickness = 2
    espLine.Visible = Config.ESPLineEnabled
    espLine.Parent = espHolder

    return {
        Holder = espHolder,
        Billboard = billboard,
        Frame = frame,
        NameLabel = nameLabel,
        HealthLabel = healthLabel,
        DistanceLabel = distanceLabel,
        Box = espBox,
        Line = espLine
    }
end

local function UpdateESPObjects()
    if not Config.ESPEnabled then
        for _, obj in pairs(espObjects) do
            obj.Holder:Destroy()
        end
        espObjects = {}
        return
    end

    local currentEnemies = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if IsEnemy(player) then
            currentEnemies[player.UserId] = true
            if not espObjects[player.UserId] then
                -- Create new ESP object
                local char = player.Character
                if char and char:FindFirstChild("Humanoid") and char.PrimaryPart then
                    espObjects[player.UserId] = CreateESPObject(player, char)
                end
            end
            
            -- Update existing ESP object
            local obj = espObjects[player.UserId]
            if obj then
                local char = player.Character
                local humanoid = char:FindFirstChild("Humanoid")
                local rootPart = char.PrimaryPart

                if humanoid and rootPart then
                    obj.Billboard.Adornee = rootPart
                    obj.Box.Adornee = char
                    obj.Line.CFrame = CFrame.new(LocalPlayer.Character.PrimaryPart.Position, rootPart.Position)
                    
                    obj.NameLabel.Visible = Config.ESPShowNames
                    obj.HealthLabel.Visible = Config.ESPShowHealth
                    obj.DistanceLabel.Visible = Config.ESPShowDistance
                    obj.Box.Visible = Config.ESPBoxEnabled
                    obj.Line.Visible = Config.ESPLineEnabled

                    obj.NameLabel.Text = player.Name
                    obj.HealthLabel.Text = "HP: " .. math.floor(humanoid.Health)
                    obj.DistanceLabel.Text = "Dist: " .. GetDistanceFromCharacter(char) .. "m"

                    -- Off-screen indicators (simple)
                    if Config.ESPOffscreenIndicators then
                        local screenPos, onScreen = WorldToScreen(rootPart.Position)
                        if not onScreen then
                            obj.Billboard.StudsOffset = Vector3.new(0,0,0) -- Keep it at original adorn position
                            obj.Billboard.ExtentsOffset = Vector3.new(0,2,0)
                            obj.Frame.BackgroundColor3 = Color3.new(1, 0.5, 0) -- Orange for offscreen
                        else
                            obj.Frame.BackgroundColor3 = Color3.new(1, 0, 0) -- Red for onscreen
                        end
                    else
                        obj.Frame.BackgroundColor3 = Color3.new(1, 0, 0) -- Red always
                    end
                else
                    -- Character not found, clean up
                    obj.Holder:Destroy()
                    espObjects[player.UserId] = nil
                end
            end
        end
    end

    -- Remove ESP objects for players who are no longer enemies or have left
    for userId, obj in pairs(espObjects) do
        if not currentEnemies[userId] then
            obj.Holder:Destroy()
            espObjects[userId] = nil
        end
    end
end

-- --- UI Creation ---
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CBECS_UI"
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local MainFrame = Instance.new("Frame")
MainFrame.Size = UI_SIZE
MainFrame.Position = UDim2.new(0.5, -UI_SIZE.X.Offset/2, 0.5, -UI_SIZE.Y.Offset/2) -- Center
MainFrame.BackgroundColor3 = UI_BG_COLOR_DARK
MainFrame.BorderSizePixel = 1
MainFrame.BorderColor3 = UI_ACCENT_COLOR
MainFrame.Active = true -- Make draggable
MainFrame.Draggable = true -- Make draggable
MainFrame.Parent = ScreenGui

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, 0, 0, 30)
TitleLabel.Position = UDim2.new(0, 0, 0, 0)
TitleLabel.BackgroundColor3 = UI_ACCENT_COLOR
TitleLabel.TextColor3 = UI_TEXT_COLOR
TitleLabel.Font = UI_FONT
TitleLabel.TextSize = 18
TitleLabel.Text = "CBECS v1.0"
TitleLabel.Parent = MainFrame

local ScrollingFrame = Instance.new("ScrollingFrame")
ScrollingFrame.Size = UDim2.new(1, 0, 1, -30) -- Fill remaining space below title
ScrollingFrame.Position = UDim2.new(0, 0, 0, 30)
ScrollingFrame.BackgroundTransparency = 1
ScrollingFrame.CanvasSize = UDim2.new(0, 0, 0, 0) -- Will be adjusted by UILayout
ScrollingFrame.ScrollBarImageColor3 = UI_ACCENT_COLOR
ScrollingFrame.Parent = MainFrame

local UIListLayout = Instance.new("UIListLayout")
UIListLayout.Padding = UDim.new(0, 5)
UIListLayout.FillDirection = Enum.FillDirection.Vertical
UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
UIListLayout.Parent = ScrollingFrame

local function CreateToggle(parent, text, initialValue, onToggledCallback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0.95, 0, 0, 30)
    frame.BackgroundColor3 = UI_BG_COLOR_LIGHT
    frame.BorderSizePixel = 0
    frame.Parent = parent

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.7, 0, 1, 0)
    label.Position = UDim2.new(0, 0, 0, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = UI_TEXT_COLOR
    label.Font = UI_FONT
    label.TextSize = 14
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Text = text
    label.Parent = frame

    local toggleButton = Instance.new("TextButton")
    toggleButton.Size = UDim2.new(0.25, 0, 0.8, 0)
    toggleButton.Position = UDim2.new(0.75, 0, 0.1, 0)
    toggleButton.BackgroundColor3 = initialValue and UI_ACCENT_COLOR or UI_BG_COLOR_DARK
    toggleButton.TextColor3 = UI_TEXT_COLOR
    toggleButton.Font = UI_FONT
    toggleButton.TextSize = 14
    toggleButton.Text = initialValue and "ON" or "OFF"
    toggleButton.Parent = frame

    toggleButton.MouseButton1Click:Connect(function()
        initialValue = not initialValue
        toggleButton.BackgroundColor3 = initialValue and UI_ACCENT_COLOR or UI_BG_COLOR_DARK
        toggleButton.Text = initialValue and "ON" or "OFF"
        onToggledCallback(initialValue)
    end)
    return frame
end

local function CreateSlider(parent, text, initialValue, minValue, maxValue, step, onValueChangedCallback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0.95, 0, 0, 50)
    frame.BackgroundColor3 = UI_BG_COLOR_LIGHT
    frame.BorderSizePixel = 0
    frame.Parent = parent

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0.4, 0)
    label.Position = UDim2.new(0, 0, 0, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = UI_TEXT_COLOR
    label.Font = UI_FONT
    label.TextSize = 14
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Text = text .. ": " .. tostring(initialValue)
    label.Parent = frame

    local slider = Instance.new("Slider") -- Using a custom slider as default Roblox doesn't have one
    -- For simplicity, we'll use a frame and a button for a visual slider.
    -- In a real exploit UI, this would be a custom UI element.
    local sliderBar = Instance.new("Frame")
    sliderBar.Size = UDim2.new(1, -20, 0, 10)
    sliderBar.Position = UDim2.new(0, 10, 0.5, 0)
    sliderBar.BackgroundColor3 = UI_BG_COLOR_DARK
    sliderBar.BorderSizePixel = 1
    sliderBar.BorderColor3 = UI_ACCENT_COLOR
    sliderBar.Parent = frame

    local sliderHandle = Instance.new("Frame")
    sliderHandle.Size = UDim2.new(0, 15, 1, 0)
    sliderHandle.BackgroundColor3 = UI_ACCENT_COLOR
    sliderHandle.BorderSizePixel = 0
    sliderHandle.Parent = sliderBar

    local currentSliderValue = (initialValue - minValue) / (maxValue - minValue)
    sliderHandle.Position = UDim2.new(currentSliderValue, 0, 0, 0)

    local isDragging = false
    sliderHandle.MouseButton1Down:Connect(function()
        isDragging = true
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            isDragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if isDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local mouseX = input.Position.X
            local absX, _ = WorldToScreen(sliderBar.AbsolutePosition + Vector2.new(sliderBar.AbsoluteSize.X / 2, sliderBar.AbsoluteSize.Y / 2))
            
            local barX = sliderBar.AbsolutePosition.X
            local barWidth = sliderBar.AbsoluteSize.X
            
            local normalizedX = math.min(1, math.max(0, (mouseX - barX) / barWidth))
            
            sliderHandle.Position = UDim2.new(normalizedX, 0, 0, 0)
            
            local value = minValue + normalizedX * (maxValue - minValue)
            value = math.round(value / step) * step -- Snap to step
            
            label.Text = text .. ": " .. string.format("%.2f", value)
            onValueChangedCallback(value)
        end
    end)
    
    return frame
end

-- --- UI Elements ---

-- Aimbot Toggles
CreateToggle(ScrollingFrame, "Aimbot", Config.AimbotEnabled, function(value) Config.AimbotEnabled = value end)
CreateSlider(ScrollingFrame, "Aimbot FOV", Config.AimbotFOV, 20, 500, 10, function(value) Config.AimbotFOV = value end)
CreateSlider(ScrollingFrame, "Aimbot Smoothness", Config.AimbotSmoothness, 0, 1, 0.05, function(value) Config.AimbotSmoothness = value end)

-- ESP Toggles
CreateToggle(ScrollingFrame, "ESP", Config.ESPEnabled, function(value) Config.ESPEnabled = value end)
CreateToggle(ScrollingFrame, "ESP Names", Config.ESPShowNames, function(value) Config.ESPShowNames = value end)
CreateToggle(ScrollingFrame, "ESP Health", Config.ESPShowHealth, function(value) Config.ESPShowHealth = value end)
CreateToggle(ScrollingFrame, "ESP Distance", Config.ESPShowDistance, function(value) Config.ESPShowDistance = value end)
CreateToggle(ScrollingFrame, "ESP Box", Config.ESPBoxEnabled, function(value) Config.ESPBoxEnabled = value end)
CreateToggle(ScrollingFrame, "ESP Line", Config.ESPLineEnabled, function(value) Config.ESPLineEnabled = value end)
CreateToggle(ScrollingFrame, "ESP Offscreen", Config.ESPOffscreenIndicators, function(value) Config.ESPOffscreenIndicators = value end)


-- --- Main Loops ---

RunService.RenderStepped:Connect(function()
    AimbotLoop()
    UpdateESPObjects()
end)

-- Adjust UI scale for mobile/PC (very basic detection)
local function AdjustUIScale()
    local isMobile = UserInputService.TouchEnabled
    if isMobile then
        Config.UIScale = 1.5 -- Larger UI for mobile
        MainFrame.Size = UI_SIZE * Config.UIScale
        MainFrame.Position = UDim2.new(0.5, -MainFrame.Size.X.Offset/2, 0.5, -MainFrame.Size.Y.Offset/2)
        print("CBECS: Detected mobile, adjusting UI scale.")
    else
        Config.UIScale = 1.0
        MainFrame.Size = UI_SIZE * Config.UIScale
        MainFrame.Position = UDim2.new(0.5, -MainFrame.Size.X.Offset/2, 0.5, -MainFrame.Size.Y.Offset/2)
        print("CBECS: Detected PC, maintaining default UI scale.")
    end
    -- Update font sizes if necessary, or just rely on relative sizing
end
AdjustUIScale()
UserInputService.InputChanged:Connect(function(input) -- Re-check if device changes
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        AdjustUIScale()
    end
end)


-- --- Initial Setup ---
print("CBECS: Enhanced Combat System Initialized!")
print("CBECS: Aimbot and ESP controls available via UI.")

-- Ensure clean-up if the script is stopped or re-executed
game:GetService("Debris"):AddItem(ScreenGui, 0)
for _, obj in pairs(espObjects) do
    game:GetService("Debris"):AddItem(obj.Holder, 0)
end
