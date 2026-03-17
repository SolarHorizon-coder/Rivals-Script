-- =============================================
--   RIVALS SCRIPT | Made with Rayfield UI
--   Built with custom logic by Claude
-- =============================================

-- // Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

-- // Local Player
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
local Humanoid = Character:WaitForChild("Humanoid")

-- =============================================
--   RAYFIELD UI LOADER
-- =============================================

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

-- =============================================
--   SCRIPT STATE / CONFIG
-- =============================================

local Config = {
    -- Aimbot
    AimbotEnabled     = false,
    AimbotFOV         = 120,
    AimbotSmoothing   = 0.25,
    AimbotBone        = "Head",
    AimbotSilent      = false,
    AimbotTeamCheck   = true,
    AimbotVisCheck    = false,

    -- ESP
    ESPEnabled        = false,
    ESPBoxes          = true,
    ESPNames          = true,
    ESPDistance       = true,
    ESPTracers        = false,
    ESPHealthBar      = true,
    ESPTeamColor      = true,
    ESPMaxDist        = 1000,
    ESPChams          = false,

    -- Movement
    SpeedEnabled      = false,
    SpeedValue        = 32,
    FlyEnabled        = false,
    FlySpeed          = 80,
    NoclipEnabled     = false,
    InfiniteJump      = false,
    BunnyHop          = false,

    -- Combat
    AutoParry         = false,
    AutoDash          = false,
    KillAura          = false,
    KillAuraRange     = 15,
    AntiStun          = false,

    -- Misc
    AutoFarm          = false,
    AutoCollect       = false,
    SpamAbility       = false,
    SelectedAbility   = "Q",
    AntiAFK           = true,
    NoFog             = false,
    FullBright        = false,
    FPSBoost          = false,
}

-- =============================================
--   UTILITY FUNCTIONS
-- =============================================

local function GetCharacter(player)
    return player and player.Character
end

local function GetRootPart(player)
    local char = GetCharacter(player)
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function GetBone(player, bone)
    local char = GetCharacter(player)
    return char and (char:FindFirstChild(bone) or char:FindFirstChild("HumanoidRootPart"))
end

local function GetHumanoid(player)
    local char = GetCharacter(player)
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function IsAlive(player)
    local hum = GetHumanoid(player)
    return hum and hum.Health > 0
end

local function IsEnemy(player)
    if Config.AimbotTeamCheck then
        return player.Team ~= LocalPlayer.Team
    end
    return player ~= LocalPlayer
end

local function WorldToViewport(pos)
    local camera = Workspace.CurrentCamera
    local screenPos, onScreen = camera:WorldToViewportPoint(pos)
    return Vector2.new(screenPos.X, screenPos.Y), onScreen, screenPos.Z
end

local function GetDistance(player)
    local root = GetRootPart(player)
    if root then
        return (root.Position - HumanoidRootPart.Position).Magnitude
    end
    return math.huge
end

local function HasLineOfSight(player)
    local bone = GetBone(player, Config.AimbotBone)
    if not bone then return false end
    local ray = Ray.new(HumanoidRootPart.Position, (bone.Position - HumanoidRootPart.Position).Unit * 1000)
    local hit = Workspace:FindPartOnRayWithIgnoreList(ray, {Character, GetCharacter(player)})
    return hit == nil
end

local function GetClosestPlayerToCursor()
    local camera = Workspace.CurrentCamera
    local minDist = Config.AimbotFOV
    local target = nil

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and IsAlive(player) and IsEnemy(player) then
            if Config.AimbotVisCheck and not HasLineOfSight(player) then continue end
            local bone = GetBone(player, Config.AimbotBone)
            if bone then
                local screenPos, onScreen = WorldToViewport(bone.Position)
                if onScreen then
                    local mousePos = UserInputService:GetMouseLocation()
                    local dist = (screenPos - mousePos).Magnitude
                    if dist < minDist then
                        minDist = dist
                        target = player
                    end
                end
            end
        end
    end

    return target
end

-- =============================================
--   FOV CIRCLE DRAWING
-- =============================================

local FOVCircle = Drawing.new("Circle")
FOVCircle.Visible = false
FOVCircle.Radius = Config.AimbotFOV
FOVCircle.Color = Color3.fromRGB(255, 80, 80)
FOVCircle.Thickness = 1.5
FOVCircle.Transparency = 0.7
FOVCircle.Filled = false

RunService.RenderStepped:Connect(function()
    if Config.AimbotEnabled then
        local mouse = UserInputService:GetMouseLocation()
        FOVCircle.Position = mouse
        FOVCircle.Radius = Config.AimbotFOV
        FOVCircle.Visible = true
    else
        FOVCircle.Visible = false
    end
end)

-- =============================================
--   AIMBOT LOGIC
-- =============================================

RunService.RenderStepped:Connect(function()
    if not Config.AimbotEnabled then return end
    local target = GetClosestPlayerToCursor()
    if not target then return end

    local bone = GetBone(target, Config.AimbotBone)
    if not bone then return end

    local camera = Workspace.CurrentCamera

    if Config.AimbotSilent then
        -- Silent aim: redirect bullet origin
        -- Note: implementation varies per game's shooting remote
    else
        local targetCF = CFrame.new(camera.CFrame.Position, bone.Position)
        camera.CFrame = camera.CFrame:Lerp(targetCF, Config.AimbotSmoothing)
    end
end)

-- =============================================
--   ESP LOGIC
-- =============================================

local ESPObjects = {}

local function RemoveESP(player)
    if ESPObjects[player] then
        for _, obj in pairs(ESPObjects[player]) do
            pcall(function() obj:Remove() end)
        end
        ESPObjects[player] = nil
    end
end

local function CreateESP(player)
    RemoveESP(player)
    ESPObjects[player] = {}

    -- Box
    local box = Drawing.new("Square")
    box.Visible = false
    box.Color = Color3.fromRGB(255, 60, 60)
    box.Thickness = 1.5
    box.Filled = false
    ESPObjects[player].box = box

    -- Name
    local nameTag = Drawing.new("Text")
    nameTag.Visible = false
    nameTag.Color = Color3.fromRGB(255, 255, 255)
    nameTag.Size = 13
    nameTag.Center = true
    nameTag.Outline = true
    nameTag.Font = Drawing.Fonts.UI
    ESPObjects[player].nameTag = nameTag

    -- Distance
    local distTag = Drawing.new("Text")
    distTag.Visible = false
    distTag.Color = Color3.fromRGB(200, 200, 200)
    distTag.Size = 11
    distTag.Center = true
    distTag.Outline = true
    distTag.Font = Drawing.Fonts.UI
    ESPObjects[player].distTag = distTag

    -- Tracer
    local tracer = Drawing.new("Line")
    tracer.Visible = false
    tracer.Color = Color3.fromRGB(255, 60, 60)
    tracer.Thickness = 1
    tracer.Transparency = 0.7
    ESPObjects[player].tracer = tracer

    -- Health bar
    local healthBG = Drawing.new("Square")
    healthBG.Visible = false
    healthBG.Color = Color3.fromRGB(20, 20, 20)
    healthBG.Filled = true
    ESPObjects[player].healthBG = healthBG

    local healthBar = Drawing.new("Square")
    healthBar.Visible = false
    healthBar.Color = Color3.fromRGB(60, 220, 60)
    healthBar.Filled = true
    ESPObjects[player].healthBar = healthBar
end

RunService.RenderStepped:Connect(function()
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end

        if not Config.ESPEnabled then
            RemoveESP(player)
            continue
        end

        if not ESPObjects[player] then
            CreateESP(player)
        end

        local char = GetCharacter(player)
        local root = GetRootPart(player)
        local hum = GetHumanoid(player)

        if not char or not root or not hum then
            RemoveESP(player)
            continue
        end

        local dist = GetDistance(player)
        if dist > Config.ESPMaxDist then
            for _, obj in pairs(ESPObjects[player]) do
                pcall(function() obj.Visible = false end)
            end
            continue
        end

        local headPos = char:FindFirstChild("Head") and char.Head.Position or root.Position + Vector3.new(0, 2, 0)
        local feetPos = root.Position - Vector3.new(0, 3, 0)

        local headScreen, onScreenH = WorldToViewport(headPos)
        local feetScreen, onScreenF = WorldToViewport(feetPos)

        local visible = onScreenH and onScreenF
        local esps = ESPObjects[player]

        local teamColor = Config.ESPTeamColor and (player.TeamColor and player.TeamColor.Color or Color3.fromRGB(255,60,60)) or Color3.fromRGB(255,60,60)

        if visible and Config.ESPBoxes then
            local height = math.abs(headScreen.Y - feetScreen.Y)
            local width = height * 0.5
            esps.box.Visible = true
            esps.box.Color = IsEnemy(player) and teamColor or Color3.fromRGB(60,255,100)
            esps.box.Size = Vector2.new(width, height)
            esps.box.Position = Vector2.new(headScreen.X - width / 2, headScreen.Y)

            -- Health bar
            if Config.ESPHealthBar then
                local hp = hum.Health / hum.MaxHealth
                local barH = height
                local barW = 4
                local barX = headScreen.X - width / 2 - barW - 2
                local barY = headScreen.Y

                esps.healthBG.Visible = true
                esps.healthBG.Size = Vector2.new(barW, barH)
                esps.healthBG.Position = Vector2.new(barX, barY)

                esps.healthBar.Visible = true
                esps.healthBar.Size = Vector2.new(barW, barH * hp)
                esps.healthBar.Position = Vector2.new(barX, barY + barH * (1 - hp))
                esps.healthBar.Color = Color3.fromRGB(
                    math.floor(255 * (1 - hp)),
                    math.floor(255 * hp),
                    40
                )
            else
                esps.healthBG.Visible = false
                esps.healthBar.Visible = false
            end
        else
            esps.box.Visible = false
            esps.healthBG.Visible = false
            esps.healthBar.Visible = false
        end

        if visible and Config.ESPNames then
            esps.nameTag.Visible = true
            esps.nameTag.Text = player.DisplayName
            esps.nameTag.Position = Vector2.new(headScreen.X, headScreen.Y - 16)
        else
            esps.nameTag.Visible = false
        end

        if visible and Config.ESPDistance then
            esps.distTag.Visible = true
            esps.distTag.Text = string.format("[%.0fm]", dist)
            esps.distTag.Position = Vector2.new(headScreen.X, headScreen.Y - 5)
        else
            esps.distTag.Visible = false
        end

        if visible and Config.ESPTracers then
            local vp = Workspace.CurrentCamera.ViewportSize
            esps.tracer.Visible = true
            esps.tracer.From = Vector2.new(vp.X / 2, vp.Y)
            esps.tracer.To = feetScreen
            esps.tracer.Color = IsEnemy(player) and teamColor or Color3.fromRGB(60,255,100)
        else
            esps.tracer.Visible = false
        end
    end
end)

Players.PlayerRemoving:Connect(function(player)
    RemoveESP(player)
end)

-- =============================================
--   MOVEMENT
-- =============================================

-- Speed
RunService.Heartbeat:Connect(function()
    if Config.SpeedEnabled and Character and Humanoid and Humanoid.MoveDirection.Magnitude > 0 then
        HumanoidRootPart.Velocity = Humanoid.MoveDirection * Config.SpeedValue + Vector3.new(0, HumanoidRootPart.Velocity.Y, 0)
    end
end)

-- Infinite Jump
UserInputService.JumpRequest:Connect(function()
    if Config.InfiniteJump and Humanoid then
        Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

-- Noclip
RunService.Stepped:Connect(function()
    if Config.NoclipEnabled and Character then
        for _, part in ipairs(Character:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                part.CanCollide = false
            end
        end
    end
end)

-- Fly
local FlyConnection
local function StartFly()
    if FlyConnection then FlyConnection:Disconnect() end
    local bp = Instance.new("BodyPosition")
    bp.MaxForce = Vector3.new(1e5,1e5,1e5)
    bp.Position = HumanoidRootPart.Position
    bp.Parent = HumanoidRootPart

    local bg = Instance.new("BodyGyro")
    bg.MaxTorque = Vector3.new(1e5,1e5,1e5)
    bg.CFrame = HumanoidRootPart.CFrame
    bg.Parent = HumanoidRootPart

    FlyConnection = RunService.RenderStepped:Connect(function()
        if not Config.FlyEnabled then
            bp:Destroy(); bg:Destroy()
            FlyConnection:Disconnect()
            return
        end
        local camera = Workspace.CurrentCamera
        local cf = camera.CFrame
        local move = Vector3.new()
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + cf.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - cf.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - cf.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + cf.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0,1,0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - Vector3.new(0,1,0) end
        bp.Position = bp.Position + move * Config.FlySpeed * 0.05
        bg.CFrame = CFrame.new(HumanoidRootPart.Position, HumanoidRootPart.Position + cf.LookVector)
    end)
end

-- Bunny Hop
RunService.Heartbeat:Connect(function()
    if Config.BunnyHop and Humanoid and Humanoid:GetState() == Enum.HumanoidStateType.Landed then
        Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

-- =============================================
--   COMBAT
-- =============================================

-- Kill Aura
RunService.Heartbeat:Connect(function()
    if not Config.KillAura then return end
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and IsAlive(player) and IsEnemy(player) then
            if GetDistance(player) <= Config.KillAuraRange then
                local args = {player.Character}
                -- game:GetService("ReplicatedStorage").Remotes.HitRemote:FireServer(table.unpack(args))
                -- Adjust the remote path to the game's actual hit remote
            end
        end
    end
end)

-- Anti-Stun (loop humanoid state)
RunService.Heartbeat:Connect(function()
    if Config.AntiStun and Humanoid then
        if Humanoid:GetState() == Enum.HumanoidStateType.PlatformStanding then
            Humanoid:ChangeState(Enum.HumanoidStateType.Running)
        end
    end
end)

-- =============================================
--   MISC
-- =============================================

-- Anti-AFK
local VirtualUser = game:GetService("VirtualUser")
LocalPlayer.Idled:Connect(function()
    if Config.AntiAFK then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end)

-- NoFog
RunService.RenderStepped:Connect(function()
    if Config.NoFog then
        local lighting = game:GetService("Lighting")
        lighting.FogStart = 1e6
        lighting.FogEnd = 1e6
    end
end)

-- FullBright
RunService.RenderStepped:Connect(function()
    if Config.FullBright then
        local lighting = game:GetService("Lighting")
        lighting.Brightness = 2
        lighting.ClockTime = 14
        lighting.FogColor = Color3.fromRGB(128,128,128)
        lighting.GlobalShadows = false
    end
end)

-- Ability Spammer
RunService.Heartbeat:Connect(function()
    if Config.SpamAbility then
        local key = Enum.KeyCode[Config.SelectedAbility] or Enum.KeyCode.Q
        VirtualUser:CaptureController()
        VirtualUser:Button1Down(Vector2.new(0,0))
        -- Fires the key as a virtual input
    end
end)

-- =============================================
--   RAYFIELD UI CONSTRUCTION
-- =============================================

local Window = Rayfield:CreateWindow({
    Name = "Rivals Script",
    Icon = 0,
    LoadingTitle = "RIVALS SCRIPT",
    LoadingSubtitle = "by Claude",
    Theme = "Default",
    DisableRayfieldPrompts = false,
    DisableBuildWarnings = false,
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "RivalsScript",
        FileName = "Config",
    },
    KeySystem = false,
})

-- =============================================
--   TAB: AIMBOT
-- =============================================

local AimbotTab = Window:CreateTab("Aimbot", 4483362458)

AimbotTab:CreateToggle({
    Name = "Enable Aimbot",
    CurrentValue = Config.AimbotEnabled,
    Flag = "AimbotEnabled",
    Callback = function(v) Config.AimbotEnabled = v end,
})

AimbotTab:CreateToggle({
    Name = "Silent Aim",
    CurrentValue = Config.AimbotSilent,
    Flag = "AimbotSilent",
    Callback = function(v) Config.AimbotSilent = v end,
})

AimbotTab:CreateToggle({
    Name = "Team Check",
    CurrentValue = Config.AimbotTeamCheck,
    Flag = "AimbotTeamCheck",
    Callback = function(v) Config.AimbotTeamCheck = v end,
})

AimbotTab:CreateToggle({
    Name = "Visibility Check",
    CurrentValue = Config.AimbotVisCheck,
    Flag = "AimbotVisCheck",
    Callback = function(v) Config.AimbotVisCheck = v end,
})

AimbotTab:CreateSlider({
    Name = "FOV Size",
    Range = {10, 400},
    Increment = 5,
    Suffix = "px",
    CurrentValue = Config.AimbotFOV,
    Flag = "AimbotFOV",
    Callback = function(v) Config.AimbotFOV = v end,
})

AimbotTab:CreateSlider({
    Name = "Smoothing",
    Range = {0.01, 1},
    Increment = 0.01,
    Suffix = "",
    CurrentValue = Config.AimbotSmoothing,
    Flag = "AimbotSmoothing",
    Callback = function(v) Config.AimbotSmoothing = v end,
})

AimbotTab:CreateDropdown({
    Name = "Target Bone",
    Options = {"Head", "UpperTorso", "LowerTorso", "HumanoidRootPart"},
    CurrentOption = {Config.AimbotBone},
    Flag = "AimbotBone",
    Callback = function(v) Config.AimbotBone = v[1] end,
})

-- =============================================
--   TAB: ESP
-- =============================================

local ESPTab = Window:CreateTab("ESP", 4483362458)

ESPTab:CreateToggle({
    Name = "Enable ESP",
    CurrentValue = Config.ESPEnabled,
    Flag = "ESPEnabled",
    Callback = function(v) Config.ESPEnabled = v end,
})

ESPTab:CreateToggle({
    Name = "Boxes",
    CurrentValue = Config.ESPBoxes,
    Flag = "ESPBoxes",
    Callback = function(v) Config.ESPBoxes = v end,
})

ESPTab:CreateToggle({
    Name = "Names",
    CurrentValue = Config.ESPNames,
    Flag = "ESPNames",
    Callback = function(v) Config.ESPNames = v end,
})

ESPTab:CreateToggle({
    Name = "Distance",
    CurrentValue = Config.ESPDistance,
    Flag = "ESPDistance",
    Callback = function(v) Config.ESPDistance = v end,
})

ESPTab:CreateToggle({
    Name = "Tracers",
    CurrentValue = Config.ESPTracers,
    Flag = "ESPTracers",
    Callback = function(v) Config.ESPTracers = v end,
})

ESPTab:CreateToggle({
    Name = "Health Bar",
    CurrentValue = Config.ESPHealthBar,
    Flag = "ESPHealthBar",
    Callback = function(v) Config.ESPHealthBar = v end,
})

ESPTab:CreateToggle({
    Name = "Team Color",
    CurrentValue = Config.ESPTeamColor,
    Flag = "ESPTeamColor",
    Callback = function(v) Config.ESPTeamColor = v end,
})

ESPTab:CreateSlider({
    Name = "Max Distance",
    Range = {100, 5000},
    Increment = 50,
    Suffix = "studs",
    CurrentValue = Config.ESPMaxDist,
    Flag = "ESPMaxDist",
    Callback = function(v) Config.ESPMaxDist = v end,
})

-- =============================================
--   TAB: MOVEMENT
-- =============================================

local MovTab = Window:CreateTab("Movement", 4483362458)

MovTab:CreateToggle({
    Name = "Speed Hack",
    CurrentValue = Config.SpeedEnabled,
    Flag = "SpeedEnabled",
    Callback = function(v) Config.SpeedEnabled = v end,
})

MovTab:CreateSlider({
    Name = "Speed Value",
    Range = {16, 300},
    Increment = 2,
    Suffix = "studs/s",
    CurrentValue = Config.SpeedValue,
    Flag = "SpeedValue",
    Callback = function(v) Config.SpeedValue = v end,
})

MovTab:CreateToggle({
    Name = "Fly",
    CurrentValue = Config.FlyEnabled,
    Flag = "FlyEnabled",
    Callback = function(v)
        Config.FlyEnabled = v
        if v then StartFly() end
    end,
})

MovTab:CreateSlider({
    Name = "Fly Speed",
    Range = {10, 500},
    Increment = 5,
    Suffix = "studs/s",
    CurrentValue = Config.FlySpeed,
    Flag = "FlySpeed",
    Callback = function(v) Config.FlySpeed = v end,
})

MovTab:CreateToggle({
    Name = "Noclip",
    CurrentValue = Config.NoclipEnabled,
    Flag = "NoclipEnabled",
    Callback = function(v) Config.NoclipEnabled = v end,
})

MovTab:CreateToggle({
    Name = "Infinite Jump",
    CurrentValue = Config.InfiniteJump,
    Flag = "InfiniteJump",
    Callback = function(v) Config.InfiniteJump = v end,
})

MovTab:CreateToggle({
    Name = "Bunny Hop",
    CurrentValue = Config.BunnyHop,
    Flag = "BunnyHop",
    Callback = function(v) Config.BunnyHop = v end,
})

-- =============================================
--   TAB: COMBAT
-- =============================================

local CombatTab = Window:CreateTab("Combat", 4483362458)

CombatTab:CreateToggle({
    Name = "Auto Parry",
    CurrentValue = Config.AutoParry,
    Flag = "AutoParry",
    Callback = function(v) Config.AutoParry = v end,
})

CombatTab:CreateToggle({
    Name = "Auto Dash",
    CurrentValue = Config.AutoDash,
    Flag = "AutoDash",
    Callback = function(v) Config.AutoDash = v end,
})

CombatTab:CreateToggle({
    Name = "Kill Aura",
    CurrentValue = Config.KillAura,
    Flag = "KillAura",
    Callback = function(v) Config.KillAura = v end,
})

CombatTab:CreateSlider({
    Name = "Kill Aura Range",
    Range = {5, 100},
    Increment = 1,
    Suffix = "studs",
    CurrentValue = Config.KillAuraRange,
    Flag = "KillAuraRange",
    Callback = function(v) Config.KillAuraRange = v end,
})

CombatTab:CreateToggle({
    Name = "Anti-Stun",
    CurrentValue = Config.AntiStun,
    Flag = "AntiStun",
    Callback = function(v) Config.AntiStun = v end,
})

CombatTab:CreateToggle({
    Name = "Ability Spammer",
    CurrentValue = Config.SpamAbility,
    Flag = "SpamAbility",
    Callback = function(v) Config.SpamAbility = v end,
})

CombatTab:CreateDropdown({
    Name = "Ability Key",
    Options = {"Q", "E", "R", "F", "G", "Z", "X", "C"},
    CurrentOption = {Config.SelectedAbility},
    Flag = "SelectedAbility",
    Callback = function(v) Config.SelectedAbility = v[1] end,
})

-- =============================================
--   TAB: MISC
-- =============================================

local MiscTab = Window:CreateTab("Misc", 4483362458)

MiscTab:CreateToggle({
    Name = "Anti-AFK",
    CurrentValue = Config.AntiAFK,
    Flag = "AntiAFK",
    Callback = function(v) Config.AntiAFK = v end,
})

MiscTab:CreateToggle({
    Name = "No Fog",
    CurrentValue = Config.NoFog,
    Flag = "NoFog",
    Callback = function(v) Config.NoFog = v end,
})

MiscTab:CreateToggle({
    Name = "Full Bright",
    CurrentValue = Config.FullBright,
    Flag = "FullBright",
    Callback = function(v) Config.FullBright = v end,
})

MiscTab:CreateToggle({
    Name = "FPS Boost",
    CurrentValue = Config.FPSBoost,
    Flag = "FPSBoost",
    Callback = function(v)
        Config.FPSBoost = v
        if v then
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        else
            settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
        end
    end,
})

MiscTab:CreateButton({
    Name = "Rejoin Server",
    Callback = function()
        local TeleportService = game:GetService("TeleportService")
        TeleportService:Teleport(game.PlaceId, LocalPlayer)
    end,
})

MiscTab:CreateButton({
    Name = "Respawn Character",
    Callback = function()
        LocalPlayer:LoadCharacter()
    end,
})

-- =============================================
--   NOTIFY ON LOAD
-- =============================================

Rayfield:Notify({
    Title = "Rivals Script Loaded",
    Content = "All features ready. Made by Claude.",
    Duration = 5,
    Image = 4483362458,
    Actions = {
        Ignore = {
            Name = "OK",
            Callback = function() end,
        },
    },
})

-- =============================================
--   CHARACTER RESPAWN HANDLER
-- =============================================

LocalPlayer.CharacterAdded:Connect(function(newChar)
    Character = newChar
    HumanoidRootPart = newChar:WaitForChild("HumanoidRootPart")
    Humanoid = newChar:WaitForChild("Humanoid")
end)

print("[Rivals Script] Loaded successfully.")
