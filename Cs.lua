--[ Mobile Optimization & Silent Aim Script for Delta Core ]--
-- Повністю адаптовано під iOS/iPadOS — Без використання Drawing бібліотеки

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local Player = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

--[ CONFIGURATION ]--
local Config = {
	TeamCheck = true, -- True = тільки вороги, False = всі підряд

	-- Visuals (ESP)
	ESPVisible = true,
	BoxColor = Color3.fromRGB(255, 0, 0), -- Червоний для ворогів
	HealthBarColors = {
		Low = Color3.fromRGB(255, 0, 0), -- Червоний (мало ХП)
		Mid = Color3.fromRGB(255, 255, 0), -- Жовтий
		High = Color3.fromRGB(0, 255, 0) -- Зелений (багато ХП)
	},
	FillColor = Color3.fromRGB(255, 0, 0), -- Колір силуету
	FillTransparency = 0.6,

	-- Silent Aim (Аімбот)
	SilentAimEnabled = true,
	TargetPart = "Head", -- Куди стріляти: "Head" (голова) або "Torso" (тулуб)
	HitChance = 100, -- Шанс влучання (від 1 до 100%)
	FOVRadius = 130, -- Радіус кола аіму (у пікселях)
	ShowFOV = true -- Показувати коло на екрані
}

--[ СТВОРЕННЯ КОЛА FOV ЧЕРЕЗ GUI ДЛЯ IPAD ]--
local MobileGui = Instance.new("ScreenGui")
MobileGui.Name = "Delta_FOV_Center"
MobileGui.Parent = CoreGui

local FOVFrame = Instance.new("Frame")
FOVFrame.Name = "FOV_Circle"
FOVFrame.Visible = Config.ShowFOV
FOVFrame.Size = UDim2.new(0, Config.FOVRadius * 2, 0, Config.FOVRadius * 2)
FOVFrame.AnchorPoint = Vector2.new(0.5, 0.5)
FOVFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
FOVFrame.BackgroundTransparency = 1
FOVFrame.Parent = MobileGui

local FOVUIStroke = Instance.new("UIStroke")
FOVUIStroke.Thickness = 1
FOVUIStroke.Color = Color3.fromRGB(255, 255, 255)
FOVUIStroke.Transparency = 0.5
FOVUIStroke.Parent = FOVFrame

local FOVUICorner = Instance.new("UICorner")
FOVUICorner.CornerRadius = UDim.new(1, 0) -- Робить квадрат ідеальним колом
FOVUICorner.Parent = FOVFrame

-- Оновлення позиції кола на екрані при зміні орієнтації Айпада
local ViewportConnection = RunService.RenderStepped:Connect(function()
	FOVFrame.Visible = Config.ShowFOV
	FOVFrame.Size = UDim2.new(0, Config.FOVRadius * 2, 0, Config.FOVRadius * 2)
end)

--[ ОЧИЩЕННЯ ТА ПАМ'ЯТЬ ]--
local ActiveConnections = {}
local ActiveHighlights = {}
local ActiveBillboards = {}

local function cleanUpPlayer(targetPlayer)
	if ActiveHighlights[targetPlayer] then
		ActiveHighlights[targetPlayer]:Destroy()
		ActiveHighlights[targetPlayer] = nil
	end
	if ActiveBillboards[targetPlayer] then
		ActiveBillboards[targetPlayer]:Destroy()
		ActiveBillboards[targetPlayer] = nil
	end
end

local function getEnemyTeam(targetPlayer)
	if not Config.TeamCheck then return true end
	return targetPlayer.Team ~= Player.Team
end

--[ ESP КВАТРАТИ ТА ХП-БАР ]--
local function createESP(targetPlayer)
	local espFolder = Instance.new("Folder")
	espFolder.Name = targetPlayer.Name .. "_ESP"
	espFolder.Parent = CoreGui

	-- Силует (Highlight)
	local highlight = Instance.new("Highlight")
	highlight.FillColor = Config.FillColor
	highlight.FillTransparency = Config.FillTransparency
	highlight.OutlineColor = Config.BoxColor
	highlight.OutlineTransparency = 0.2
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = espFolder
	ActiveHighlights[targetPlayer] = highlight

	-- Рамка (BillboardGui)
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.new(4, 0, 5.5, 0)
	billboard.StudsOffset = Vector3.new(0, 0, 0)
	billboard.AlwaysOnTop = true
	billboard.Active = false
	billboard.Parent = espFolder
	ActiveBillboards[targetPlayer] = billboard

	local box = Instance.new("Frame")
	box.Size = UDim2.new(1, 0, 1, 0)
	box.BackgroundTransparency = 1
	box.Parent = billboard

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Color = Config.BoxColor
	stroke.Parent = box

	-- ХП Бар (Задній фон)
	local hpBg = Instance.new("Frame")
	hpBg.Size = UDim2.new(0, 3, 1, 0)
	hpBg.Position = UDim2.new(0, -7, 0, 0)
	hpBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	hpBg.BorderSizePixel = 0
	hpBg.Parent = billboard

	-- ХП Бар (Заливка)
	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.new(1, 0, 1, 0)
	hpFill.Position = UDim2.new(0, 0, 0, 0)
	hpFill.BackgroundColor3 = Config.HealthBarColors.High
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBg

	-- Постійне оновлення інформації про ХП
	local connection = RunService.RenderStepped:Connect(function()
		if not targetPlayer.Character or not targetPlayer.Character:FindFirstChild("HumanoidRootPart") then
			highlight.Adornee = nil
			billboard.Adornee = nil
			return
		end

		if targetPlayer.Character == Player.Character or not getEnemyTeam(targetPlayer) then
			highlight.Adornee = nil
			billboard.Adornee = nil
			return
		end

		highlight.Adornee = targetPlayer.Character
		billboard.Adornee = targetPlayer.Character

		local humanoid = targetPlayer.Character:FindFirstChild("Humanoid")
		if humanoid then
			local hpPercent = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
			hpFill.Size = UDim2.new(1, 0, hpPercent, 0)
			hpFill.Position = UDim2.new(0, 0, 1 - hpPercent, 0)

			-- Градієнт кольорів
			if hpPercent > 0.5 then
				hpFill.BackgroundColor3 = Config.HealthBarColors.Mid:Lerp(Config.HealthBarColors.High, (hpPercent - 0.5) * 2)
			else
				hpFill.BackgroundColor3 = Config.HealthBarColors.Low:Lerp(Config.HealthBarColors.Mid, hpPercent * 2)
			end
		end
	end)

	table.insert(ActiveConnections, connection)
end

-- Старт для всіх
for _, p in pairs(Players:GetPlayers()) do
	if p ~= Player then createESP(p) end
end
Players.PlayerAdded:Connect(function(p)
	p.CharacterAdded:Connect(function()
		if p ~= Player then createESP(p) end
	end)
end)
Players.PlayerRemoving:Connect(cleanUpPlayer)

--[ SILENT AIM LOGIC ]--
local function getClosestTarget()
	local nearestTarget = nil
	local shortestDistance = Config.FOVRadius

	for _, targetPlayer in pairs(Players:GetPlayers()) do
		if targetPlayer ~= Player and getEnemyTeam(targetPlayer) and targetPlayer.Character then
			local rootPart = targetPlayer.Character:FindFirstChild(Config.TargetPart)
			if rootPart then
				local screenPos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)
				if onScreen then
					local mousePos = UserInputService:GetMouseLocation()
					local distance = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude

					if distance < shortestDistance then
						shortestDistance = distance
						nearestTarget = targetPlayer
					end
				end
			end
		end
	end
	return nearestTarget
end

-- Перехоплення пострілів гри та перенаправлення у ворога
local __namecall
__namecall = hookmetamethod(game, "__namecall", function(self, ...)
	local method = getnamecallmethod()
	local args = {...}

	if Config.SilentAimEnabled and math.random(1, 100) <= Config.HitChance then
		if (method == "FindPartOnRayWithIgnoreList" or method == "Raycast") and not checkcaller() then
			local target = getClosestTarget()
			if target and target.Character and target.Character:FindFirstChild(Config.TargetPart) then
				local targetPart = target.Character[Config.TargetPart]
				local rayOrigin = args[1].Origin

				local newDirection = (targetPart.Position - rayOrigin).Unit
				if method == "FindPartOnRayWithIgnoreList" then
					args[2] = Ray.new(rayOrigin, newDirection * args[2].Unit.Length)
					return __namecall(self, unpack(args))
				elseif method == "Raycast" then
					args[2] = newDirection * args[2].Magnitude
					return __namecall(self, unpack(args))
				end
			end
		end
	end
	return __namecall(self, ...)
end)
