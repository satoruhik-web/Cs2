-- ============================================================================
-- Fling Things and People (FTAP) - Silent Grab (FOV Circle), Anti-Grab & Super Throw
-- Executor: Delta (Mobile + PC), pure client-side Luau, zero external dependencies.
-- ============================================================================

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
-- CONFIG (Все билд-зависимые RemoteEvent вынесены сюда; nil = не задано)
-- ============================================================================
local CONFIG = {
    GuiName = "RebaseFTAPFullUI",

    -- Настройки Silent Aim / FOV круга
    FOVRadius = 110,            -- Радиус круга в пикселях от центра экрана
    MaxGrabDistance = 65,       -- Макс. дистанция до игрока (в стадах)
    ShowFOVCircle = true,       -- Показывать круг посредине экрана
    CircleColorIdle = Color3.fromRGB(70, 165, 255),
    CircleColorLocked = Color3.fromRGB(0, 255, 140),

    -- Настройки далёкого броска
    ThrowPower = 450,
    UpwardBoost = 85,

    -- Настройки клавиши на ПК для быстрого захвата
    PCGrabKey = Enum.KeyCode.G,

    -- UNKNOWN / UNVERIFIED (заполни после проверки через RemoteSpy):
    -- Путь к RemoteEvent захвата, например:
    -- ReplicatedStorage:WaitForChild("GrabEvents"):WaitForChild("SetNetworkOwner")
    GrabRemote = nil,
    InvokeGrab = function(remote, targetPart, targetCFrame)
        -- Подставь реальный порядок аргументов из RemoteSpy
        remote:FireServer(targetPart, targetCFrame)
    end,

    -- UNKNOWN / UNVERIFIED (опционально для серверного Анти-взятия):
    -- Путь к RemoteEvent освобождения (Struggle), если используется в текущем билде
    StruggleRemote = nil,
    InvokeStruggle = function(remote)
        remote:FireServer()
    end,
}

-- ============================================================================
-- STATE
-- ============================================================================
local State = {
    SilentAimEnabled = true,
    AntiGrabEnabled = true,
    SuperThrowEnabled = true,
    ShowFOVCircle = CONFIG.ShowFOVCircle,
    FOVRadius = CONFIG.FOVRadius,
    ThrowPower = CONFIG.ThrowPower,

    CurrentTargetPart = nil,
    CurrentTargetPlayer = nil,
    LastGrabbedPart = nil,
    LastStruggleTick = 0,

    Connections = {},
}

-- ============================================================================
-- HELPER: GUI PARENT (Delta gethui -> CoreGui -> PlayerGui)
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
local existingGui = guiParent:FindFirstChild(CONFIG.GuiName)
if existingGui then
    existingGui:Destroy()
end

-- ============================================================================
-- TARGET FINDER (Ближайший игрок к центру экрана внутри круга FOV)
-- ============================================================================
local function findClosestPlayerInFOV()
    Camera = Workspace.CurrentCamera
    if not Camera then return nil, nil end

    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil, nil end

    local viewportSize = Camera.ViewportSize
    local screenCenter = Vector2.new(viewportSize.X * 0.5, viewportSize.Y * 0.5)

    local bestPart = nil
    local bestPlayer = nil
    local bestDist = State.FOVRadius

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local root = player.Character:FindFirstChild("HumanoidRootPart")
            local hum = player.Character:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0 then
                local worldDist = (root.Position - myRoot.Position).Magnitude
                if worldDist <= CONFIG.MaxGrabDistance then
                    local screenPos, onScreen = Camera:WorldToViewportPoint(root.Position)
                    if onScreen and screenPos.Z > 0 then
                        local distFromCenter = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
                        if distFromCenter <= bestDist then
                            bestDist = distFromCenter
                            bestPart = root
                            bestPlayer = player
                        end
                    end
                end
            end
        end
    end

    return bestPart, bestPlayer
end

-- ============================================================================
-- ANTI-GRAB ENGINE (Анти-взятие меня)
-- ============================================================================
local function cleanForeignGrabObjects(character)
    if not character then return end

    local hum = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")

    -- Проверяем флаг IsHeld, если игра использует его на LocalPlayer
    local isHeldFlag = LocalPlayer:FindFirstChild("IsHeld")
    local isBeingHeld = (isHeldFlag and isHeldFlag:IsA("BoolValue") and isHeldFlag.Value == true)

    -- Удаляем чужие физические связки/силы, которые обычно вешаются при захвате
    for _, desc in ipairs(character:GetDescendants()) do
        if desc.Name ~= "RebaseThrowBoost" then
            if desc:IsA("BodyPosition")
                or desc:IsA("BodyGyro")
                or desc:IsA("AlignPosition")
                or desc:IsA("AlignOrientation")
                or desc:IsA("LineForce")
                or desc:IsA("VectorForce")
            then
                pcall(function() desc:Destroy() end)
                isBeingHeld = true
            elseif desc:IsA("WeldConstraint") then
                -- Не трогаем внутренние сварки аксессуаров/персонажа; удаляем внешние
                local p0InChar = desc.Part0 and desc.Part0:IsDescendantOf(character)
                local p1InChar = desc.Part1 and desc.Part1:IsDescendantOf(character)
                if (p0InChar and not p1InChar) or (p1InChar and not p0InChar) then
                    pcall(function() desc:Destroy() end)
                    isBeingHeld = true
                end
            end
        end
    end

    -- Если персонаж переведён в PlatformStand / Ragdoll во время захвата — возвращаем контроль
    if hum and (hum.PlatformStand or isBeingHeld) then
        hum.PlatformStand = false
        hum.Sit = false
        if hum:GetState() == Enum.HumanoidStateType.Physics then
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end

    -- Гасим аномальный импульс, чтобы не улететь в пустоту при попытке флинга
    if root and isBeingHeld then
        pcall(function()
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end)
    end

    -- Если задан серверный StruggleRemote — шлём освобождение с защитой от спама
    if isBeingHeld and CONFIG.StruggleRemote then
        local now = os.clock()
        if (now - State.LastStruggleTick) >= 0.15 then
            State.LastStruggleTick = now
            pcall(function()
                CONFIG.InvokeStruggle(CONFIG.StruggleRemote)
            end)
        end
    end
end

-- ============================================================================
-- SUPER THROW ENGINE (Далёкий бросок)
-- ============================================================================
local function applySuperThrow(part)
    if not State.SuperThrowEnabled then return end
    if not part or not part:IsA("BasePart") or not part.Parent then return end

    Camera = Workspace.CurrentCamera
    if not Camera then return end

    local lookDir = Camera.CFrame.LookVector
    local velocity = (lookDir * State.ThrowPower) + Vector3.new(0, State.UpwardBoost, 0)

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

-- Отслеживание захвата объектов/игроков через GrabParts в Workspace
table.insert(State.Connections, Workspace.ChildAdded:Connect(function(child)
    if child.Name == "GrabParts" then
        local grabPart = child:WaitForChild("GrabPart", 2)
        if grabPart then
            local weld = grabPart:FindFirstChildOfClass("WeldConstraint")
            if weld and weld.Part1 then
                -- Не сохраняем самого себя как цель для броска
                if not (LocalPlayer.Character and weld.Part1:IsDescendantOf(LocalPlayer.Character)) then
                    State.LastGrabbedPart = weld.Part1
                end
            end
        end
    end
end))

table.insert(State.Connections, Workspace.ChildRemoved:Connect(function(child)
    if child.Name == "GrabParts" and State.LastGrabbedPart then
        local targetToThrow = State.LastGrabbedPart
        State.LastGrabbedPart = nil
        applySuperThrow(targetToThrow)
    end
end))

-- ============================================================================
-- UI CONSTRUCTION (FOV Circle + Floating Grab Button + Main Menu)
-- ============================================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = CONFIG.GuiName
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

-- 1. КРУГ FOV ПОСРЕДИНЕ ЭКРАНА
local FOVCircle = Instance.new("Frame")
FOVCircle.Name = "FOVCircle"
FOVCircle.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
FOVCircle.Size = UDim2.new(0, State.FOVRadius * 2, 0, State.FOVRadius * 2)
FOVCircle.BackgroundTransparency = 1
FOVCircle.Visible = State.ShowFOVCircle
FOVCircle.Parent = ScreenGui

local FOVCorner = Instance.new("UICorner")
FOVCorner.CornerRadius = UDim.new(1, 0)
FOVCorner.Parent = FOVCircle

local FOVStroke = Instance.new("UIStroke")
FOVStroke.Color = CONFIG.CircleColorIdle
FOVStroke.Thickness = 2
FOVStroke.Transparency = 0.2
FOVStroke.Parent = FOVCircle

local TargetHint = Instance.new("TextLabel")
TargetHint.Name = "TargetHint"
TargetHint.AnchorPoint = Vector2.new(0.5, 0)
TargetHint.Position = UDim2.new(0.5, 0, 1, 6)
TargetHint.Size = UDim2.new(0, 220, 0, 20)
TargetHint.BackgroundTransparency = 1
TargetHint.Text = ""
TargetHint.TextColor3 = CONFIG.CircleColorLocked
TargetHint.TextStrokeTransparency = 0.4
TargetHint.Font = Enum.Font.GothamBold
TargetHint.TextSize = 13
TargetHint.Parent = FOVCircle

-- 2. ОТДЕЛЬНАЯ КНОПКА «ВЗЯТЬ» (удобно нажимать на телефоне)
local FloatingGrabBtn = Instance.new("TextButton")
FloatingGrabBtn.Name = "FloatingGrabBtn"
FloatingGrabBtn.Size = UDim2.new(0, 110, 0, 48)
FloatingGrabBtn.Position = UDim2.new(0.78, 0, 0.55, 0)
FloatingGrabBtn.BackgroundColor3 = Color3.fromRGB(30, 115, 210)
FloatingGrabBtn.Text = "ВЗЯТЬ"
FloatingGrabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
FloatingGrabBtn.Font = Enum.Font.GothamBlack
FloatingGrabBtn.TextSize = 15
FloatingGrabBtn.Active = true
FloatingGrabBtn.Parent = ScreenGui

local FloatCorner = Instance.new("UICorner")
FloatCorner.CornerRadius = UDim.new(0, 12)
FloatCorner.Parent = FloatingGrabBtn

local FloatStroke = Instance.new("UIStroke")
FloatStroke.Color = Color3.fromRGB(140, 205, 255)
FloatStroke.Thickness = 1.5
FloatStroke.Parent = FloatingGrabBtn

-- 3. ОСНОВНОЕ МЕНЮ
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 265, 0, 345)
MainFrame.Position = UDim2.new(0.04, 0, 0.22, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(16, 22, 36)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(60, 140, 255)
MainStroke.Thickness = 1.5
MainStroke.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 34)
Header.BackgroundColor3 = Color3.fromRGB(24, 36, 62)
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local HeaderCorner = Instance.new("UICorner")
HeaderCorner.CornerRadius = UDim.new(0, 10)
HeaderCorner.Parent = Header

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -44, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "FTAP | Silent Grab & Anti-Grab"
Title.TextColor3 = Color3.fromRGB(225, 240, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local CollapseBtn = Instance.new("TextButton")
CollapseBtn.Size = UDim2.new(0, 28, 0, 22)
CollapseBtn.Position = UDim2.new(1, -34, 0.5, -11)
CollapseBtn.BackgroundColor3 = Color3.fromRGB(40, 75, 140)
CollapseBtn.Text = "-"
CollapseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CollapseBtn.Font = Enum.Font.GothamBold
CollapseBtn.TextSize = 15
CollapseBtn.Parent = Header

local CollapseCorner = Instance.new("UICorner")
CollapseCorner.CornerRadius = UDim.new(0, 6)
CollapseCorner.Parent = CollapseBtn

local Body = Instance.new("Frame")
Body.Size = UDim2.new(1, -16, 1, -42)
Body.Position = UDim2.new(0, 8, 0, 38)
Body.BackgroundTransparency = 1
Body.Parent = MainFrame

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

local function makeButton(text, color, order, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 32)
    btn.BackgroundColor3 = color
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(240, 248, 255)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 13
    btn.LayoutOrder = order
    btn.Parent = Body

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 7)
    c.Parent = btn

    btn.MouseButton1Click:Connect(function()
        callback(btn)
    end)
    return btn
end

-- ============================================================================
-- SILENT GRAB ACTION
-- ============================================================================
local function performSilentGrab()
    if not State.SilentAimEnabled then
        StatusLabel.Text = "Статус: Silent Aim выключен"
        return
    end

    local targetPart, targetPlayer = findClosestPlayerInFOV()
    if not targetPart or not targetPlayer then
        StatusLabel.Text = "Статус: в круге нет игроков"
        return
    end

    if not CONFIG.GrabRemote then
        StatusLabel.Text = "Цель: " .. targetPlayer.Name .. " (нужен GrabRemote)"
        return
    end

    local ok, err = pcall(function()
        CONFIG.InvokeGrab(CONFIG.GrabRemote, targetPart, targetPart.CFrame)
    end)

    if ok then
        State.LastGrabbedPart = targetPart
        StatusLabel.Text = "Захват: " .. targetPlayer.Name
    else
        StatusLabel.Text = "Ошибка захвата: " .. tostring(err)
    end
end

FloatingGrabBtn.MouseButton1Click:Connect(performSilentGrab)

-- ============================================================================
-- MENU BUTTONS
-- ============================================================================
makeButton("Взять ближайшего в круге (G)", Color3.fromRGB(35, 120, 210), 2, function()
    performSilentGrab()
end)

makeButton("Анти-взятие меня: ВКЛ", Color3.fromRGB(35, 130, 95), 3, function(btn)
    State.AntiGrabEnabled = not State.AntiGrabEnabled
    btn.Text = State.AntiGrabEnabled and "Анти-взятие меня: ВКЛ" or "Анти-взятие меня: ВЫКЛ"
    btn.BackgroundColor3 = State.AntiGrabEnabled and Color3.fromRGB(35, 130, 95) or Color3.fromRGB(50, 58, 75)
end)

makeButton("Silent Aim + Круг FOV: ВКЛ", Color3.fromRGB(35, 115, 200), 4, function(btn)
    State.SilentAimEnabled = not State.SilentAimEnabled
    State.ShowFOVCircle = State.SilentAimEnabled
    FOVCircle.Visible = State.ShowFOVCircle
    btn.Text = State.SilentAimEnabled and "Silent Aim + Круг FOV: ВКЛ" or "Silent Aim + Круг FOV: ВЫКЛ"
    btn.BackgroundColor3 = State.SilentAimEnabled and Color3.fromRGB(35, 115, 200) or Color3.fromRGB(50, 58, 75)
end)

makeButton("Размер круга FOV: " .. tostring(State.FOVRadius) .. " (+30)", Color3.fromRGB(30, 60, 115), 5, function(btn)
    State.FOVRadius = State.FOVRadius + 30
    if State.FOVRadius > 260 then
        State.FOVRadius = 60
    end
    FOVCircle.Size = UDim2.new(0, State.FOVRadius * 2, 0, State.FOVRadius * 2)
    btn.Text = "Размер круга FOV: " .. tostring(State.FOVRadius) .. " (+30)"
end)

makeButton("Далёкий бросок: ВКЛ", Color3.fromRGB(35, 115, 200), 6, function(btn)
    State.SuperThrowEnabled = not State.SuperThrowEnabled
    btn.Text = State.SuperThrowEnabled and "Далёкий бросок: ВКЛ" or "Далёкий бросок: ВЫКЛ"
    btn.BackgroundColor3 = State.SuperThrowEnabled and Color3.fromRGB(35, 115, 200) or Color3.fromRGB(50, 58, 75)
end)

makeButton("Сила броска: " .. tostring(State.ThrowPower) .. " (+150)", Color3.fromRGB(30, 60, 115), 7, function(btn)
    State.ThrowPower = State.ThrowPower + 150
    if State.ThrowPower > 1200 then
        State.ThrowPower = 300
    end
    btn.Text = "Сила броска: " .. tostring(State.ThrowPower) .. " (+150)"
end)

makeButton("Бросить текущий объект сейчас", Color3.fromRGB(120, 50, 65), 8, function()
    if State.LastGrabbedPart then
        applySuperThrow(State.LastGrabbedPart)
        StatusLabel.Text = "Статус: импульс броска применён"
    else
        StatusLabel.Text = "Статус: ничего не захвачено"
    end
end)

-- Свернуть / развернуть меню
local collapsed = false
CollapseBtn.MouseButton1Click:Connect(function()
    collapsed = not collapsed
    Body.Visible = not collapsed
    MainFrame.Size = collapsed and UDim2.new(0, 265, 0, 34) or UDim2.new(0, 265, 0, 345)
    CollapseBtn.Text = collapsed and "+" or "-"
end)

-- Горячая клавиша на ПК
table.insert(State.Connections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == CONFIG.PCGrabKey then
        performSilentGrab()
    end
end))

-- ============================================================================
-- DRAG HELPER (Mouse + Touch для меню и для плавающей кнопки)
-- ============================================================================
local function makeDraggable(dragHandle, targetFrame)
    local dragging = false
    local dragStart, startPos

    dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = targetFrame.Position
        end
    end)

    table.insert(State.Connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            targetFrame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end))

    table.insert(State.Connections, UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end

makeDraggable(Header, MainFrame)
makeDraggable(FloatingGrabBtn, FloatingGrabBtn)

-- ============================================================================
-- MAIN LOOP (Обновление круга FOV + работа Анти-взятия каждый кадр)
-- ============================================================================
table.insert(State.Connections, RunService.Heartbeat:Connect(function()
    if State.AntiGrabEnabled and LocalPlayer.Character then
        cleanForeignGrabObjects(LocalPlayer.Character)
    end

    if State.SilentAimEnabled and State.ShowFOVCircle then
        local targetPart, targetPlayer = findClosestPlayerInFOV()
        State.CurrentTargetPart = targetPart
        State.CurrentTargetPlayer = targetPlayer

        if targetPlayer then
            FOVStroke.Color = CONFIG.CircleColorLocked
            TargetHint.Text = "Цель: " .. targetPlayer.Name
        else
            FOVStroke.Color = CONFIG.CircleColorIdle
            TargetHint.Text = ""
        end
    else
        TargetHint.Text = ""
    end
end))
