-- 开源来自 WasKKalWe 蛙QwQ (优化防卡顿版)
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

local HitboxTab = Window:Tab({ Title = "碰撞箱", Icon = "box" })
local GunTab = Window:Tab({ Title = "自瞄", Icon = "crosshair" })
local EspTab = Window:Tab({ Title = "透视", Icon = "eye" })

-- ================= 碰撞箱功能 =================
local HitboxEnabled = false
local NoCollision = false
local PlayerData = {}
local HitboxSize = 21
local HitboxTransparency = 0.6
local HitboxParts = { "UpperTorso", "Head", "HumanoidRootPart" }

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

local function ApplyHitbox(player)
    for _, partName in ipairs(HitboxParts) do
        local part = player.Character and player.Character:FindFirstChild(partName)
        if part and part:IsA("BasePart") then
            SavePartState(player, part)
            part.CanCollide = not NoCollision
            part.Transparency = HitboxTransparency
            part.Size = Vector3.new(HitboxSize, HitboxSize, HitboxSize)
        end
    end
end

HitboxTab:Toggle({ Title = "开启Hitbox", Value = false, Callback = function(value)
    HitboxEnabled = value
    if not value then
        for _, player in ipairs(Players:GetPlayers()) do RestorePartState(player) end
        PlayerData = {}
    end
end })

HitboxTab:Slider({ Title = "Hitbox大小", Value = 21, Min = 1, Max = 25, Callback = function(value) HitboxSize = value end })
HitboxTab:Slider({ Title = "Hitbox透明度", Value = 0.6, Min = 0, Max = 1, Callback = function(value) HitboxTransparency = value end })
HitboxTab:Toggle({ Title = "无碰撞模式", Value = false, Callback = function(value) NoCollision = value end })

-- ================= 自瞄功能 =================
local AutoAttack = false
local function GetClosestPlayer()
    local closest = nil
    local minDistance = math.huge
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            local distance = (LocalPlayer.Character.HumanoidRootPart.Position - player.Character.HumanoidRootPart.Position).Magnitude
            if distance < minDistance and player.Character.Humanoid.Health > 0 then
                minDistance = distance
                closest = player
            end
        end
    end
    return closest
end

GunTab:Toggle({ Title = "自动锁敌", Value = false, Callback = function(value) AutoAttack = value end })

-- ================= 透视功能 (优化版) =================
local EspEnabled = false
local ShowBox = true
local ShowName = true
local ShowHealth = true
local EspObjects = {} -- 存放所有玩家的画图对象

local function CreateEsp(player)
    if player == LocalPlayer then return end
    local Box = Drawing.new("Square")
    Box.Visible = false
    Box.Color = Color3.fromRGB(255, 255, 255)
    Box.Thickness = 1
    Box.Filled = false

    local Name = Drawing.new("Text")
    Name.Visible = false
    Name.Color = Color3.fromRGB(255, 255, 255)
    Name.Size = 16
    Name.Center = true
    Name.Outline = true

    local Health = Drawing.new("Text")
    Health.Visible = false
    Health.Color = Color3.fromRGB(0, 255, 0)
    Health.Size = 14
    Health.Center = true
    Health.Outline = true

    EspObjects[player] = {Box = Box, Name = Name, Health = Health}
end

local function RemoveEsp(player)
    if EspObjects[player] then
        for _, obj in pairs(EspObjects[player]) do
            obj:Remove()
        end
        EspObjects[player] = nil
    end
end

-- 监听玩家加入/退出
for _, p in ipairs(Players:GetPlayers()) do CreateEsp(p) end
Players.PlayerAdded:Connect(CreateEsp)
Players.PlayerRemoving:Connect(RemoveEsp)

-- 唯一渲染主循环，防止卡顿
RunService.RenderStepped:Connect(function()
    -- 处理碰撞箱
    if HitboxEnabled then
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
                ApplyHitbox(player)
            end
        end
    end

    -- 处理自瞄
    if AutoAttack then
        local target = GetClosestPlayer()
        if target and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            local aimPosition = target.Character.HumanoidRootPart.Position + Vector3.new(0, 3, 0)
            LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(LocalPlayer.Character.HumanoidRootPart.Position, aimPosition)
        end
    end

    -- 处理透视
    if EspEnabled then
        for player, objs in pairs(EspObjects) do
            local char = player.Character
            if char and char:FindFirstChild("HumanoidRootPart") and char:FindFirstChild("Humanoid") and char.Humanoid.Health > 0 then
                local hrp = char.HumanoidRootPart
                local pos, onScreen = CurrentCamera:WorldToViewportPoint(hrp.Position)
                
                if onScreen then
                    local topPos = CurrentCamera:WorldToViewportPoint(hrp.Position + Vector3.new(0, 3, 0))
                    local bottomPos = CurrentCamera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))
                    local height = topPos.Y - bottomPos.Y
                    local width = height / 2
                    
                    if ShowBox then
                        objs.Box.Size = Vector2.new(width, height)
                        objs.Box.Position = Vector2.new(pos.X - width / 2, pos.Y - height / 2)
                        objs.Box.Visible = true
                    else objs.Box.Visible = false end

                    if ShowName then
                        objs.Name.Position = Vector2.new(pos.X, pos.Y - height / 2 - 15)
                        objs.Name.Text = player.Name
                        objs.Name.Visible = true
                    else objs.Name.Visible = false end

                    if ShowHealth then
                        objs.Health.Position = Vector2.new(pos.X, pos.Y + height / 2 + 5)
                        objs.Health.Text = "HP: " .. math.floor(char.Humanoid.Health)
                        objs.Health.Color = Color3.fromRGB(255 * (1 - char.Humanoid.Health/char.Humanoid.MaxHealth), 255 * (char.Humanoid.Health/char.Humanoid.MaxHealth), 0)
                        objs.Health.Visible = true
                    else objs.Health.Visible = false end
                else
                    objs.Box.Visible = false
                    objs.Name.Visible = false
                    objs.Health.Visible = false
                end
            else
                objs.Box.Visible = false
                objs.Name.Visible = false
                objs.Health.Visible = false
            end
        end
    else
        -- 如果关闭透视，隐藏所有元素
        for _, objs in pairs(EspObjects) do
            objs.Box.Visible = false
            objs.Name.Visible = false
            objs.Health.Visible = false
        end
    end
end)

EspTab:Toggle({ Title = "开启透视", Value = false, Callback = function(value) EspEnabled = value end })
EspTab:Toggle({ Title = "显示方框", Value = true, Callback = function(value) ShowBox = value end })
EspTab:Toggle({ Title = "显示名字", Value = true, Callback = function(value) ShowName = value end })
EspTab:Toggle({ Title = "显示血量", Value = true, Callback = function(value) ShowHealth = value end })
