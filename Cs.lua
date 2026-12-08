-- Roblox Visuals & Sky/Particles Script (Delta Executor compatible)
-- Architecture: Pure client-side Luau, zero external dependencies, mobile/PC draggable UI.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

-- ============================================================================
-- CONFIG (Custom Skybox Asset IDs: leave nil to use procedural Atmosphere)
-- ============================================================================
local CONFIG = {
    MenuTitle = "Visuals | Delta",
    GuiName = "RebaseVisualsUI",
    -- Заполни проверенными rbxassetid:// если нужны именно текстуры неба
    CustomSkybox = {
        SkyboxBk = nil,
        SkyboxDn = nil,
        SkyboxFt = nil,
        SkyboxLf = nil,
        SkyboxRt = nil,
        SkyboxUp = nil,
    },
}

-- ============================================================================
-- PRESETS
-- ============================================================================
local PRESETS = {
    {
        Name = "Deep Blue (Красивый синий)",
        ClockTime = 21.5,
        Brightness = 1.6,
        Ambient = Color3.fromRGB(28, 60, 125),
        OutdoorAmbient = Color3.fromRGB(35, 85, 175),
        FogColor = Color3.fromRGB(18, 45, 105),
        FogEnd = 800,
        Atmosphere = {
            Density = 0.34,
            Offset = 0.2,
            Color = Color3.fromRGB(55, 130, 255),
            Decay = Color3.fromRGB(15, 35, 95),
            Glare = 0.45,
            Haze = 2.2,
        },
        Bloom = { Intensity = 0.85, Size = 28, Threshold = 1.1 },
        ColorCorrection = {
            Brightness = 0.03,
            Contrast = 0.12,
            Saturation = 0.22,
            TintColor = Color3.fromRGB(205, 228, 255),
        },
        ParticleColor = ColorSequence.new(Color3.fromRGB(70, 170, 255), Color3.fromRGB(190, 235, 255)),
    },
    {
        Name = "Cyber Blue (Неон)",
        ClockTime = 0,
        Brightness = 1.2,
        Ambient = Color3.fromRGB(15, 45, 110),
        OutdoorAmbient = Color3.fromRGB(20, 75, 165),
        FogColor = Color3.fromRGB(10, 25, 70),
        FogEnd = 650,
        Atmosphere = {
            Density = 0.40,
            Offset = 0.1,
            Color = Color3.fromRGB(0, 180, 255),
            Decay = Color3.fromRGB(8, 20, 65),
            Glare = 0.7,
            Haze = 2.6,
        },
        Bloom = { Intensity = 1.15, Size = 32, Threshold = 0.95 },
        ColorCorrection = {
            Brightness = 0.02,
            Contrast = 0.18,
            Saturation = 0.30,
            TintColor = Color3.fromRGB(185, 225, 255),
        },
        ParticleColor = ColorSequence.new(Color3.fromRGB(0, 225, 255), Color3.fromRGB(90, 130, 255)),
    },
    {
        Name = "Purple Galaxy (Фиолетовый)",
        ClockTime = 22.5,
        Brightness = 1.3,
        Ambient = Color3.fromRGB(65, 35, 120),
        OutdoorAmbient = Color3.fromRGB(90, 50, 160),
        FogColor = Color3.fromRGB(40, 20, 85),
        FogEnd = 750,
        Atmosphere = {
            Density = 0.36,
            Offset = 0.25,
            Color = Color3.fromRGB(145, 85, 255),
            Decay = Color3.fromRGB(40, 15, 85),
            Glare = 0.5,
            Haze = 2.3,
        },
        Bloom = { Intensity = 0.95, Size = 26, Threshold = 1.0 },
        ColorCorrection = {
            Brightness = 0.02,
            Contrast = 0.14,
            Saturation = 0.25,
            TintColor = Color3.fromRGB(230, 205, 255),
        },
        ParticleColor = ColorSequence.new(Color3.fromRGB(170, 90, 255), Color3.fromRGB(255, 160, 255)),
    },
    {
        Name = "Ice Day (Светло-голубой)",
        ClockTime = 14.5,
        Brightness = 2.4,
        Ambient = Color3.fromRGB(120, 165, 215),
        OutdoorAmbient = Color3.fromRGB(140, 190, 240),
        FogColor = Color3.fromRGB(170, 215, 255),
        FogEnd = 1200,
        Atmosphere = {
            Density = 0.26,
            Offset = 0.3,
            Color = Color3.fromRGB(165, 215, 255),
            Decay = Color3.fromRGB(95, 155, 225),
            Glare = 0.35,
            Haze = 1.4,
        },
        Bloom = { Intensity = 0.55, Size = 22, Threshold = 1.25 },
        ColorCorrection = {
            Brightness = 0.04,
            Contrast = 0.08,
            Saturation = 0.15,
            TintColor = Color3.fromRGB(225, 242, 255),
        },
        ParticleColor = ColorSequence.new(Color3.fromRGB(210, 240, 255), Color3.fromRGB(120, 200, 255)),
    },
}

-- ============================================================================
-- STATE & ORIGINAL LIGHTING BACKUP
-- ============================================================================
local State = {
    CurrentPreset = PRESETS[1],
    ParticlesEnabled = false,
    GlowEnabled = true,
    ActiveParticles = nil,
    Connections = {},
}

local OriginalLighting = {
    ClockTime = Lighting.ClockTime,
    Brightness = Lighting.Brightness,
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    FogColor = Lighting.FogColor,
    FogEnd = Lighting.FogEnd,
}

-- ============================================================================
-- LIGHTING & VISUALS ENGINE
-- ============================================================================
local ManagedTag = "RebaseVisualsManaged"

local function clearManagedLighting()
    for _, child in ipairs(Lighting:GetChildren()) do
        if child:GetAttribute(ManagedTag) then
            child:Destroy()
        end
    end
end

local function applyCustomSkyboxIfConfigured()
    local cfg = CONFIG.CustomSkybox
    if not (cfg.SkyboxBk and cfg.SkyboxDn and cfg.SkyboxFt and cfg.SkyboxLf and cfg.SkyboxRt and cfg.SkyboxUp) then
        return
    end
    local sky = Instance.new("Sky")
    sky.Name = "RebaseCustomSky"
    sky:SetAttribute(ManagedTag, true)
    sky.SkyboxBk = cfg.SkyboxBk
    sky.SkyboxDn = cfg.SkyboxDn
    sky.SkyboxFt = cfg.SkyboxFt
    sky.SkyboxLf = cfg.SkyboxLf
    sky.SkyboxRt = cfg.SkyboxRt
    sky.SkyboxUp = cfg.SkyboxUp
    sky.Parent = Lighting
end

local function applyPreset(preset)
    if not preset then return end
    State.CurrentPreset = preset
    clearManagedLighting()

    Lighting.ClockTime = preset.ClockTime
    Lighting.Brightness = preset.Brightness
    Lighting.Ambient = preset.Ambient
    Lighting.OutdoorAmbient = preset.OutdoorAmbient
    Lighting.FogColor = preset.FogColor
    Lighting.FogEnd = preset.FogEnd

    local atmo = Instance.new("Atmosphere")
    atmo.Name = "RebaseAtmosphere"
    atmo:SetAttribute(ManagedTag, true)
    atmo.Density = preset.Atmosphere.Density
    atmo.Offset = preset.Atmosphere.Offset
    atmo.Color = preset.Atmosphere.Color
    atmo.Decay = preset.Atmosphere.Decay
    atmo.Glare = preset.Atmosphere.Glare
    atmo.Haze = preset.Atmosphere.Haze
    atmo.Parent = Lighting

    if State.GlowEnabled then
        local bloom = Instance.new("BloomEffect")
        bloom.Name = "RebaseBloom"
        bloom:SetAttribute(ManagedTag, true)
        bloom.Intensity = preset.Bloom.Intensity
        bloom.Size = preset.Bloom.Size
        bloom.Threshold = preset.Bloom.Threshold
        bloom.Parent = Lighting
    end

    local cc = Instance.new("ColorCorrectionEffect")
    cc.Name = "RebaseColorCorrection"
    cc:SetAttribute(ManagedTag, true)
    cc.Brightness = preset.ColorCorrection.Brightness
    cc.Contrast = preset.ColorCorrection.Contrast
    cc.Saturation = preset.ColorCorrection.Saturation
    cc.TintColor = preset.ColorCorrection.TintColor
    cc.Parent = Lighting

    applyCustomSkyboxIfConfigured()

    if State.ActiveParticles and State.ActiveParticles.Parent then
        State.ActiveParticles.Color = preset.ParticleColor
    end
end

local function resetLighting()
    clearManagedLighting()
    Lighting.ClockTime = OriginalLighting.ClockTime
    Lighting.Brightness = OriginalLighting.Brightness
    Lighting.Ambient = OriginalLighting.Ambient
    Lighting.OutdoorAmbient = OriginalLighting.OutdoorAmbient
    Lighting.FogColor = OriginalLighting.FogColor
    Lighting.FogEnd = OriginalLighting.FogEnd
end

-- ============================================================================
-- PARTICLES ENGINE
-- ============================================================================
local function removeParticles()
    if State.ActiveParticles then
        State.ActiveParticles:Destroy()
        State.ActiveParticles = nil
    end
end

local function attachParticlesToCharacter(character)
    removeParticles()
    if not State.ParticlesEnabled or not character then return end

    local root = character:WaitForChild("HumanoidRootPart", 5)
    if not root then return end

    local emitter = Instance.new("ParticleEmitter")
    emitter.Name = "RebaseAuraParticles"
    emitter.Color = State.CurrentPreset.ParticleColor
    emitter.LightEmission = 0.85
    emitter.LightInfluence = 0.2
    emitter.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.25),
        NumberSequenceKeypoint.new(0.5, 0.45),
        NumberSequenceKeypoint.new(1, 0),
    })
    emitter.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.2),
        NumberSequenceKeypoint.new(0.8, 0.5),
        NumberSequenceKeypoint.new(1, 1),
    })
    emitter.Lifetime = NumberRange.new(1.2, 2.2)
    emitter.Rate = 28
    emitter.Speed = NumberRange.new(1.5, 4.0)
    emitter.SpreadAngle = Vector2.new(180, 180)
    emitter.Acceleration = Vector3.new(0, 1.5, 0)
    emitter.Parent = root

    State.ActiveParticles = emitter
end

table.insert(State.Connections, LocalPlayer.CharacterAdded:Connect(function(char)
    if State.ParticlesEnabled then
        attachParticlesToCharacter(char)
    end
end))

-- ============================================================================
-- UI PARENT RESOLUTION (Delta gethui -> CoreGui -> PlayerGui)
-- ============================================================================
local function getGuiParent()
    if type(gethui) == "function" then
        local ok, ui = pcall(gethui)
        if ok and ui then return ui end
    end
    local okCore, coreGui = pcall(function() return game:GetService("CoreGui") end)
    if okCore and coreGui then return coreGui end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local guiParent = getGuiParent()
local existing = guiParent:FindFirstChild(CONFIG.GuiName)
if existing then existing:Destroy() end

-- ============================================================================
-- UI CONSTRUCTION
-- ============================================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = CONFIG.GuiName
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 260, 0, 325)
MainFrame.Position = UDim2.new(0.5, -130, 0.2, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(16, 22, 36)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(55, 130, 255)
MainStroke.Thickness = 1.5
MainStroke.Parent = MainFrame

-- Header
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 36)
Header.BackgroundColor3 = Color3.fromRGB(22, 34, 58)
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local HeaderCorner = Instance.new("UICorner")
HeaderCorner.CornerRadius = UDim.new(0, 10)
HeaderCorner.Parent = Header

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -44, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = CONFIG.MenuTitle
Title.TextColor3 = Color3.fromRGB(220, 238, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(0, 30, 0, 24)
ToggleBtn.Position = UDim2.new(1, -36, 0.5, -12)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(40, 75, 140)
ToggleBtn.Text = "-"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 16
ToggleBtn.Parent = Header

local ToggleCorner = Instance.new("UICorner")
ToggleCorner.CornerRadius = UDim.new(0, 6)
ToggleCorner.Parent = ToggleBtn

-- Content container
local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, -16, 1, -44)
Content.Position = UDim2.new(0, 8, 0, 40)
Content.BackgroundTransparency = 1
Content.Parent = MainFrame

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 6)
Layout.SortOrder = Enum.SortOrder.LayoutOrder
Layout.Parent = Content

local function makeButton(text, color, order, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 32)
    btn.BackgroundColor3 = color
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(235, 245, 255)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 13
    btn.LayoutOrder = order
    btn.AutoButtonColor = true
    btn.Parent = Content

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 7)
    c.Parent = btn

    btn.MouseButton1Click:Connect(function()
        callback(btn)
    end)
    return btn
end

-- Preset buttons
for idx, preset in ipairs(PRESETS) do
    makeButton(preset.Name, Color3.fromRGB(30, 58, 110), idx, function()
        applyPreset(preset)
    end)
end

-- Particles toggle
makeButton("Частицы вокруг игрока: OFF", Color3.fromRGB(28, 44, 74), 10, function(btn)
    State.ParticlesEnabled = not State.ParticlesEnabled
    if State.ParticlesEnabled then
        btn.Text = "Частицы вокруг игрока: ON"
        btn.BackgroundColor3 = Color3.fromRGB(35, 110, 185)
        attachParticlesToCharacter(LocalPlayer.Character)
    else
        btn.Text = "Частицы вокруг игрока: OFF"
        btn.BackgroundColor3 = Color3.fromRGB(28, 44, 74)
        removeParticles()
    end
end)

-- Glow / Bloom toggle
makeButton("Свечение (Bloom): ON", Color3.fromRGB(35, 110, 185), 11, function(btn)
    State.GlowEnabled = not State.GlowEnabled
    if State.GlowEnabled then
        btn.Text = "Свечение (Bloom): ON"
        btn.BackgroundColor3 = Color3.fromRGB(35, 110, 185)
    else
        btn.Text = "Свечение (Bloom): OFF"
        btn.BackgroundColor3 = Color3.fromRGB(28, 44, 74)
    end
    applyPreset(State.CurrentPreset)
end)

-- Reset button
makeButton("Сбросить визуал (Default)", Color3.fromRGB(95, 38, 48), 12, function()
    resetLighting()
    removeParticles()
end)

-- Collapse / Expand
local collapsed = false
ToggleBtn.MouseButton1Click:Connect(function()
    collapsed = not collapsed
    Content.Visible = not collapsed
    MainFrame.Size = collapsed and UDim2.new(0, 260, 0, 36) or UDim2.new(0, 260, 0, 325)
    ToggleBtn.Text = collapsed and "+" or "-"
end)

-- Dragging (Mouse + Touch for Delta Mobile)
local dragging = false
local dragStart, startPos

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = MainFrame.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

-- Apply default Deep Blue preset immediately on execute
applyPreset(PRESETS[1])
