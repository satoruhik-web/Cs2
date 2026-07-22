local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

-- Налаштування
local ENEMY_COLOR = Color3.fromRGB(255, 0, 0) -- Червоний для ворогів
local TEAM_COLOR = Color3.fromRGB(0, 255, 0)  -- Зелений для своїх (можна вимкнути)

local function applyESP(player)
    -- Не малюємо на собі
    if player == LocalPlayer then return end

    local function onCharacterAdded(char)
        local highlight = Instance.new("Highlight")
        highlight.Name = "ShooterESP"
        highlight.FillTransparency = 0.5
        highlight.OutlineTransparency = 0
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop -- Видно крізь стіни
        highlight.Adornee = char
        highlight.Parent = char

        -- Перевірка команд (Team Check)
        if player.Team == LocalPlayer.Team then
            -- Це союзник
            highlight.FillColor = TEAM_COLOR
            highlight.OutlineColor = TEAM_COLOR
            highlight.Enabled = false -- Змініть на true, якщо хочете бачити своїх
        else
            -- Це ворог
            highlight.FillColor = ENEMY_COLOR
            highlight.OutlineColor = ENEMY_COLOR
            highlight.Enabled = true
        end
    end

    -- Якщо гравець уже на карті
    if player.Character then
        onCharacterAdded(player.Character)
    end
    -- Якщо гравець відродився заново
    player.CharacterAdded:Connect(onCharacterAdded)
    
    -- Якщо змінилася команда (наприклад, перейшов за іншу сторону)
    player:GetPropertyChangedSignal("Team"):Connect(function()
        if player.Character then
            onCharacterAdded(player.Character)
        end
    end)
end

-- Запуск для всіх гравців
for _, player in ipairs(Players:GetPlayers()) do
    applyESP(player)
end
Players.PlayerAdded:Connect(applyESP)
