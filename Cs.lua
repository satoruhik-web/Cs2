-- Fling Things and People (FTAP) - Silent Grab & Super Throw (Delta Executor)
-- NOTE: Server Grab RemoteEvent path/args are UNKNOWN for this build and gated in CONFIG.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

local Camera = Workspace.CurrentCamera

-- ============================================================================
-- CONFIG (Заполни GrabRemote после проверки через RemoteSpy)
-- ============================================================================
local CONFIG = {
    GuiName = "RebaseFTAPUI",
    FOVRadius = 220,            -- Радиус поиска цели от центра экрана (в пикселях)
    MaxGrabDistance = 60,       -- Макс. дистанция до цели (в стадах)
    ThrowPower = 450,           -- Сила далёкого броска (можно менять в меню)
    UpwardBoost = 80,           -- Подброс вверх, чтобы цель летела дальше

    -- UNKNOWN / UNVERIFIED:
    -- Впиши сюда реальный RemoteEvent и функцию вызова после проверки в RemoteSpy.
    -- Пример: ReplicatedStorage:FindFirstChild("GrabEvents"):FindFirstChild("SetNetworkOwner")
    GrabRemote = nil,
    InvokeGrab = function(remote, targetPart, targetCFrame)
        -- Заглушка: подставь реальные аргументы из RemoteSpy
        remote:FireServer(targetPart, targetCFrame)
    end,
}

-- ============================================================================
-- STATE
-- ============================================================================
local State = {
    SuperThrowEnabled = true,
    ThrowPower = CONFIG.ThrowPower,
    LastGrabbedPart = nil,
    Connections = {},
}

-- ============================================================================
-- TARGET FINDER (Silent Aim: ближайший к центру экрана игрок в пределах FOV)
-- ============================================================================
local function getBestTargetPart()
    Camera = Workspace.CurrentCamera
    if not Camera then return nil end

    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end

    local viewportCenter = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)
    local bestPart = nil
    local bestScreenDist = CONFIG.FOVRadius

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local root = player.Character:FindFirstChild("HumanoidRootPart")
            local hum = player.Character:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0 then
                local worldDist = (root.Position - myRoot.Position).Magnitude
                if worldDist <= CONFIG.MaxGrabDistance then
                    local screenPos, onScreen = Camera:WorldToViewportPoint(root.Position)
                    if onScreen and screenPos.Z > 0 then
                        local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - viewportCenter).Magnitude
                        if screenDist < bestScreenDist then
                            bestScreenDist = screenDist
                            bestPart = root
                        end
                    end
                end
            end
        end
    end

    return bestPart
end

-- ============================================================================
-- SUPER THROW (Далёкий бросок при отпускании объекта/игрока)
-- ============================================================================
local function applySuperThrow(part)
    if not State.SuperThrowEnabled then return end
    if not part or not part:IsA("BasePart") or not part.Parent then return end
    Camera = Workspace.CurrentCamera
    if not Camera then return end

    local lookDir = Camera.CFrame.LookVector
    local velocity = (lookDir * State.ThrowPower) + Vector3.new(0, State.UpwardBoost, 0)

    -- Применяем импульс напрямую и дублируем коротким BodyVelocity для стабильности
    pcall(function()
        part.AssemblyLinearVelocity = velocity
    end)

    local bv = Instance.new("BodyVelocity")
    bv.Name = "RebaseThrowBoost"
    bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
    bv.Velocity = velocity
    bv.Parent = part

    task.delay(0.18, function()
        if bv and bv.Parent then
            bv:Destroy()
        end
    end)
end

-- Отслеживание появления/удаления GrabParts (стандартный паттерн FTAP для захвата)
-- Если в текущем билде имя модели захвата отличается, проверь в Dex Explorer.
table.insert(State.Connections, Workspace.ChildAdded:Connect(function(child)
    if child.Name == "GrabParts" then
        local grabPart = child:WaitForChild("GrabPart", 2)
        if grabPart then
            local weld = grabPart:FindFirstChildOfClass("WeldConstraint")
            if weld and weld.Part1 then
                State.LastGrabbedPart = weld.Part1
            end
        end
    end
end))

table.insert(State.Connections, Workspace.ChildRemoved:Connect(function(child)
    if child.Name == "GrabParts" and State.LastGrabbedPart then
        local partToThrow = State.LastGrabbedPart
        State.LastGrabbedPart = nil
        applySuperThrow(partToThrow)
    end
end))

-- ============================================================================
-- SILENT GRAB TRIGGER
-- ============================================================================
local function triggerSilentGrab(statusLabel)
    local targetPart = getBestTargetPart()
    if not targetPart then
        if statusLabel then statusLabel.Text = "Статус: цель в FOV не найдена" end
        return
    end

    if not CONFIG.GrabRemote then
        if statusLabel then
            statusLabel.Text = "Цель: " .. targetPart.Parent.Name .. " (нужен GrabRemote)"
        end
        return
    end

    local ok, err = pcall(function()
        CONFIG.InvokeGrab(CONFIG.GrabRemote, targetPart, targetPart.CFrame)
    end)

    if statusLabel then
        statusLabel.Text = ok and ("Захват: " .. targetPart.Parent.Name) or ("Ошибка: " .. tostring(err))
    end
end

-- ============================================================================
-- UI (Delta Mobile + PC)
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
local old = guiParent:FindFirstChild(CONFIG.GuiName)
if old then old:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = CONFIG.GuiName
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = guiParent

local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 250, 0, 235)
Frame.Position = UDim2.new(0.5, -125, 0.25, 0)
Frame.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
Frame.BorderSizePixel = 0
Frame.Active = true
Frame.Parent = ScreenGui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 10)
Corner.Parent = Frame

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(60, 140, 255)
Stroke.Thickness = 1.5
Stroke.Parent = Frame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 34)
Header.BackgroundColor3 = Color3.fromRGB(24, 36, 62)
Header.BorderSizePixel = 0
Header.Parent = Frame

local HCorner = Instance.new("UICorner")
HCorner.CornerRadius = UDim.new(0, 10)
HCorner.Parent = Header

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -12, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "FTAP | Silent Grab & Throw"
Title.TextColor3 = Color3.fromRGB(225, 240, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local Body = Instance.new("Frame")
Body.Size = UDim2.new(1, -16, 1, -42)
Body.Position = UDim2.new(0, 8, 0, 38)
Body.BackgroundTransparency = 1
Body.Parent = Frame

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 6)
Layout.SortOrder = Enum.SortOrder.LayoutOrder
Layout.Parent = Body

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, 0, 0, 22)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "Статус: готов"
StatusLabel.TextColor3 = Color3.fromRGB(160, 200, 255)
StatusLabel.Font = Enum.Font.Gotham
StatusLabel.TextSize = 12
StatusLabel.LayoutOrder = 1
StatusLabel.Parent = Body

local function makeBtn(text, color, order, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 34)
    b.BackgroundColor3 = color
    b.Text = text
    b.TextColor3 = Color3.fromRGB(240, 248, 255)
    b.Font = Enum.Font.GothamSemibold
    b.TextSize = 13
    b.LayoutOrder = order
    b.Parent = Body
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 7)
    c.Parent = b
    b.MouseButton1Click:Connect(function() cb(b) end)
    return b
end

makeBtn("Взять цель (Silent Grab)", Color3.fromRGB(35, 115, 200), 2, function()
    triggerSilentGrab(StatusLabel)
end)

makeBtn("Далёкий бросок: ВКЛ", Color3.fromRGB(35, 115, 200), 3, function(b)
    State.SuperThrowEnabled = not State.SuperThrowEnabled
    b.Text = State.SuperThrowEnabled and "Далёкий бросок: ВКЛ" or "Далёкий бросок: ВЫКЛ"
    b.BackgroundColor3 = State.SuperThrowEnabled and Color3.fromRGB(35, 115, 200) or Color3.fromRGB(45, 55, 75)
end)

makeBtn("Сила броска: " .. tostring(State.ThrowPower) .. " (+150)", Color3.fromRGB(30, 60, 115), 4, function(b)
    State.ThrowPower = State.ThrowPower + 150
    if State.ThrowPower > 1200 then State.ThrowPower = 300 end
    b.Text = "Сила броска: " .. tostring(State.ThrowPower) .. " (+150)"
end)

makeBtn("Бросить текущий объект сейчас", Color3.fromRGB(115, 50, 65), 5, function()
    if State.LastGrabbedPart then
        applySuperThrow(State.LastGrabbedPart)
        StatusLabel.Text = "Статус: импульс применён"
    else
        StatusLabel.Text = "Статус: ничего не захвачено"
    end
end)

-- Перетаскивание окна (Mouse + Touch)
local dragging, dragStart, startPos = false, nil, nil
Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = Frame.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        Frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)
