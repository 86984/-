-- 开源来自 WasKKalWe 蛙QwQ
local WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()

local Window = WindUI:CreateWindow({
  Title = "hg",
  Theme = "Dark",
})

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CurrentCamera = Workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local HitboxTab = Window:Tab({ Title = "碰撞箱扩大", Icon = "box" })
local GunTab = Window:Tab({ Title = "枪械设置", Icon = "crosshair" })
local EspTab = Window:Tab({ Title = "透视", Icon = "eye" })

local HitboxEnabled = false
local NoCollision = false
local PlayerData = {}
local HitboxSize = 21
local HitboxTransparency = 0.6
local TeamMode = "FFA"
local HitboxParts = { "UpperTorso", "Head", "HumanoidRootPart" }

local WarningLabel = Instance.new("TextLabel", LocalPlayer.PlayerGui)
WarningLabel.Size = UDim2.new(0, 200, 0, 50)
WarningLabel.TextSize = 16
WarningLabel.Position = UDim2.new(0.5, -150, 0, 0)
WarningLabel.Text = "警告：可能出现碰撞问题"
WarningLabel.TextColor3 = Color3.new(1, 0, 0)
WarningLabel.BackgroundTransparency = 1
WarningLabel.Visible = false

local function SavePartState(player, part)
    if not PlayerData[player] then PlayerData[player] = {} end
    if not PlayerData[player][part.Name] then
        PlayerData[player][part.Name] = {
            CanCollide = part.CanCollide,
            Transparency = part.Transparency,
            Size = part.Size,
        }
    end
end

local function RestorePartState(player)
    if PlayerData[player] then
        for partName, state in pairs(PlayerData[player]) do
            local part = player.Character and player.Character:FindFirstChild(partName)
            if part and part:IsA("BasePart") then
                part.CanCollide = state.CanCollide
                part.Transparency = state.Transparency
                part.Size = state.Size
            end
        end
    end
end

local function FindPartByName(player, name)
    if not player.Character then return nil end
    for _, child in ipairs(player.Character:GetChildren()) do
        if child:IsA("BasePart") and child.Name:lower():match(name:lower()) then
            return child
        end
    end
    return nil
end

local function ApplyHitbox(player)
    for _, partName in ipairs(HitboxParts) do
        local part = player.Character and (player.Character:FindFirstChild(partName) or FindPartByName(player, partName))
        if part and part:IsA("BasePart") then
            SavePartState(player, part)
            part.CanCollide = not NoCollision
            part.Transparency = HitboxTransparency
            part.Size = Vector3.new(HitboxSize, HitboxSize, HitboxSize)
        end
    end
end

local function IsEnemy(player)
    if TeamMode == "FFA" or TeamMode == "Everyone" then return true end
    return player.Team ~= LocalPlayer.Team
end

local function UpdateHitboxes()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            if IsEnemy(player) then ApplyHitbox(player) else RestorePartState(player) end
        end
    end
end

local function HitboxLoop()
    task.wait(0.1)
    if HitboxEnabled then UpdateHitboxes() end
end

local function OnPlayerAdded(player)
    player.CharacterAdded:Connect(HitboxLoop)
    player.CharacterRemoving:Connect(function()
        RestorePartState(player)
        PlayerData[player] = nil
    end)
end

local function CleanupPlayers()
    for player, _ in pairs(PlayerData) do
        if not player.Parent or not player.Character or not player.Character:IsDescendantOf(game) then
            RestorePartState(player)
            PlayerData[player] = nil
        end
    end
end

Players.PlayerAdded:Connect(OnPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do OnPlayerAdded(player) end

HitboxTab:Button({ Title = "点击此处启动Hitbox功能", Callback = function()
    coroutine.wrap(function()
        while true do
            if HitboxEnabled then
                UpdateHitboxes()
                CleanupPlayers()
            end
            task.wait(0.1)
        end
    end)()
end })

HitboxTab:Toggle({ Title = "开启Hitbox", Description = "开启/关闭Hitbox功能", Value = false, Callback = function(value)
    HitboxEnabled = value
    if not value then
        for _, player in ipairs(Players:GetPlayers()) do RestorePartState(player) end
        PlayerData = {}
    else
        UpdateHitboxes()
    end
end })

HitboxTab:Slider({ Title = "Hitbox大小", Value = 21, Min = 1, Max = 25, Callback = function(value)
    HitboxSize = value
    if HitboxEnabled then UpdateHitboxes() end
end })

HitboxTab:Slider({ Title = "Hitbox透明度", Value = 0.6, Min = 0, Max = 1, Callback = function(value)
    HitboxTransparency = value
    if HitboxEnabled then UpdateHitboxes() end
end })

HitboxTab:Dropdown({ Title = "队伍检测", Values = { "FFA", "队伍模式", "所有人" }, Multi = false, Default = "FFA", Callback = function(value)
    TeamMode = value
    if HitboxEnabled then UpdateHitboxes() end
end })

HitboxTab:Toggle({ Title = "无碰撞模式", Description = "关闭碰撞检测", Value = false, Callback = function(value)
    NoCollision = value
    if HitboxEnabled then UpdateHitboxes() end
end })

local EspEnabled = false
local ShowBox = false
local ShowHealth = false
local ShowName = false
local ShowDistance = false
local ShowLine = false
local TeamCheck = false

local function CreateEsp(player)
    local box = Drawing.new("Square")
    box.Visible = false
    box.Color = Color3.new(1, 1, 1)
    box.Thickness = 1
    box.Filled = false

    local healthText = Drawing.new("Text")
    healthText.Visible = false
    healthText.Color = Color3.new(0, 1, 0)
    healthText.Size = 16

    local nameText = Drawing.new("Text")
    nameText.Visible = false
    nameText.Color = Color3.new(1, 1, 1)
    nameText.Size = 16

    local distanceText = Drawing.new("Text")
    distanceText.Visible = false
    distanceText.Color = Color3.new(1, 1, 0)
    distanceText.Size = 16

    local line = Drawing.new("Line")
    line.Visible = false
    line.Color = Color3.new(1, 0, 0)
    line.Thickness = 1

    RunService.RenderStepped:Connect(function()
        if not EspEnabled or not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") or not player.Character:FindFirstChild("Humanoid") or player == LocalPlayer then
            box.Visible = false; healthText.Visible = false; nameText.Visible = false; distanceText.Visible = false; line.Visible = false
            return
        end
        if TeamCheck and player.Team == LocalPlayer.Team then
            box.Visible = false; healthText.Visible = false; nameText.Visible = false; distanceText.Visible = false; line.Visible = false
            return
        end

        local character = player.Character
        local rootPart = character:FindFirstChild("HumanoidRootPart")
        local humanoid = character:FindFirstChild("Humanoid")

        if rootPart and humanoid and humanoid.Health > 0 then
            local pos, onScreen = CurrentCamera:WorldToViewportPoint(rootPart.Position)
            local topPos = CurrentCamera:WorldToViewportPoint(rootPart.Position + Vector3.new(0, 3, 0))
            local bottomPos = CurrentCamera:WorldToViewportPoint(rootPart.Position - Vector3.new(0, 3, 0))

            if ShowBox and onScreen then
                box.Size = Vector2.new(1000 / pos.Z, topPos.Y - bottomPos.Y)
                box.Position = Vector2.new(pos.X - box.Size.X / 2, pos.Y - box.Size.Y / 2)
                box.Visible = true
            else box.Visible = false end

            if ShowHealth and onScreen then
                healthText.Position = Vector2.new(pos.X, pos.Y - box.Size.Y / 2 - 20)
                healthText.Text = "血量: " .. math.floor(humanoid.Health)
                healthText.Visible = true
            else healthText.Visible = false end

            if ShowName and onScreen then
                nameText.Position = Vector2.new(pos.X, pos.Y - box.Size.Y / 2 - 40)
                nameText.Text = "名字: " .. player.Name
                nameText.Visible = true
            else nameText.Visible = false end

            if ShowDistance and onScreen then
                local distance = (LocalPlayer.Character.HumanoidRootPart.Position - rootPart.Position).Magnitude
                distanceText.Position = Vector2.new(pos.X, pos.Y + box.Size.Y / 2 + 20)
                distanceText.Text = "距离: " .. math.floor(distance) .. " ㎝"
                distanceText.Visible = true
            else distanceText.Visible = false end

            if ShowLine then
                line.From = Vector2.new(CurrentCamera.ViewportSize.X / 2, CurrentCamera.ViewportSize.Y)
                line.To = Vector2.new(pos.X, pos.Y)
                line.Visible = onScreen
            else line.Visible = false end
        else
            box.Visible = false; healthText.Visible = false; nameText.Visible = false; distanceText.Visible = false; line.Visible = false
        end
    end)
end

for _, player in ipairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then CreateEsp(player) end
end
Players.PlayerAdded:Connect(function(player) if player ~= LocalPlayer then CreateEsp(player) end end)

EspTab:Toggle({ Title = "开启透视", Description = "开启/关闭透视功能", Value = false, Callback = function(value) EspEnabled = value end })
EspTab:Toggle({ Title = "显示方框", Description = "显示玩家方框", Value = false, Callback = function(value) ShowBox = value end })
EspTab:Toggle({ Title = "显示血量", Description = "显示玩家血量", Value = false, Callback = function(value) ShowHealth = value end })
EspTab:Toggle({ Title = "显示名字", Description = "显示玩家名字", Value = false, Callback = function(value) ShowName = value end })
EspTab:Toggle({ Title = "显示距离", Description = "显示与玩家的距离", Value = false, Callback = function(value) ShowDistance = value end })
EspTab:Toggle({ Title = "显示线条", Description = "显示指向玩家的线条", Value = false, Callback = fun
