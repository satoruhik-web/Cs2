local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local Teams = game:GetService("Teams")
local LP = Players.LocalPlayer

if getgenv and getgenv().REBASE_HUB_CLEANUP then
  pcall(getgenv().REBASE_HUB_CLEANUP)
end

local Cfg = {
  MenuTitle = "REBASE Hub",
  ToggleKey = Enum.KeyCode.RightShift,
  SilentAimEnabled = false,
  SilentFov = 130,
  SilentFovColor = Color3.fromRGB(255, 255, 255),
  SilentFovThickness = 1.5,
  SilentIgnoreGuard = false,
  SilentIgnoreInmate = false,
  SilentIgnoreCriminal = false,
  SilentAimHead = true,
  TracersEnabled = false,
  TracerGuard = true,
  TracerInmate = true,
  TracerCriminal = true,
  TracerColor = Color3.fromRGB(0, 255, 140),
  RoleColors = {
    Inmate = Color3.fromRGB(255, 140, 0),
    Guard = Color3.fromRGB(45, 130, 255),
    Criminal = Color3.fromRGB(255, 45, 45),
  },
  TracerThickness = 1.5,
  TracerTransparency = 1,
  TracerOrigin = "Bottom",
  WeaponColorEnabled = false,
  WeaponColor = Color3.fromRGB(255, 45, 45),
  WeaponRainbow = false,
  WeaponRainbowSpeed = 0.25,
  ShotColorEnabled = false,
  ShotColor = Color3.fromRGB(255, 45, 45),
  ShotRainbow = false,
  ShotRainbowSpeed = 0.35,
  SamuraiHatEnabled = false,
  SamuraiHatColor = Color3.fromRGB(0, 230, 210),
  SamuraiHatRainbow = false,
  SamuraiHatRainbowSpeed = 0.3,
  SamuraiHatTransparency = 0.35,
  SpeedEnabled = false,
  SpeedLevel = 16,
  SpeedMultiplier = 3,
  JumpEnabled = false,
  JumpLevel = 25,
  JumpMultiplier = 3,
  SpinEnabled = false,
  SpinSpeed = 8,
  BhopEnabled = false,
  TpOffsetY = 3.5,
}

local Locations = {
  { id = "criminal_base", label = "База мафии", cf = nil, mode = "interior", tk = { "criminal", "mafia" }, nk = { "criminals spawn", "criminal base", "criminal_base", "crimbase", "warehouse" }, gk = { "ak-47", "ak47" } },
  { id = "guard_base", label = "База полиции", cf = nil, mode = "interior", tk = { "guard", "police" }, nk = { "prison_guard_outpost", "guard room", "guard_room", "guardroom", "police" } },
  { id = "cafeteria", label = "Столовая", cf = nil, mode = "interior", nk = { "prison_cafeteria", "cafeteria", "dining", "kitchen", "canteen" } },
  { id = "yard", label = "Прогулочная зона", cf = nil, mode = "surface", nk = { "prison_yard", "yard", "courtyard", "basketball", "bleachers" } },
  { id = "cellblock", label = "Блок камер", cf = nil, mode = "interior", tk = { "inmate", "prisoner" }, nk = { "prison_cellblock", "cellblock", "cell_block", "cells" } },
  { id = "nexus", label = "Центр", cf = nil, mode = "interior", nk = { "prison_nexus", "nexus", "lobby", "hallway" } },
  { id = "roof", label = "Крыша тюрьмы", cf = nil, mode = "roof", nk = { "prison_cellblock", "prison_cafeteria", "prison_building", "roof" } },
  { id = "guard_tower", label = "Вышка охраны", cf = nil, mode = "roof", nk = { "guard_tower", "guardtower", "watchtower", "tower" } },
}

local S = {
  conns = {}, humConns = {}, wpConns = {}, actConns = {},
  tracers = {}, defs = {}, wpParts = {}, wpMeshes = {}, wpDecals = {}, shotObjs = {},
  resolved = {}, tpBtns = {}, lastOrigin = nil, tpBusy = false,
  lastShot = 0, lastBhop = 0, firing = false, mouseDown = false,
  hat = nil, unloaded = false,
  wpUI = nil, shUI = nil, hatUI = nil, camConn = nil, curCam = nil,
  mouse = nil, camModule = nil,
  silentTarget = nil, silentPos = nil, hasTool = false,
  camPos = nil, muzzlePos = nil, rootPos = nil,
  silentHooked = false, inSilentHook = false,
  oldNamecall = nil, oldIndex = nil,
  silentCircle = nil, silentGui = nil, silentRing = nil, silentRingStroke = nil,
}

local HasDrawing = (typeof(Drawing) == "table" or typeof(Drawing) == "userdata") and typeof(Drawing.new) == "function"
local HasHook = typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function" and typeof(checkcaller) == "function"
local HasCallingScript = typeof(getcallingscript) == "function"
local WrapClosure = typeof(newcclosure) == "function" and newcclosure or function(fn) return fn end

local function Track(c)
  table.insert(S.conns, c)
  return c
end

local function ClearConns(list)
  for _, c in ipairs(list) do pcall(function() c:Disconnect() end) end
  table.clear(list)
end

do
  local ok, m = pcall(function() return LP:GetMouse() end)
  if ok and m then
    S.mouse = m
    Track(m.Button1Down:Connect(function()
      if LP.Character and LP.Character:FindFirstChildOfClass("Tool") then
        S.firing = true
        S.lastShot = os.clock()
      end
    end))
    Track(m.Button1Up:Connect(function()
      S.firing = false
    end))
  end
  local ps = LP:FindFirstChild("PlayerScripts")
  S.camModule = ps and ps:FindFirstChild("PlayerModule") or nil
end

local function GetGuiParent()
  if typeof(gethui) == "function" then
    local ok, res = pcall(gethui)
    if ok and res then return res end
  end
  if pcall(function() return CoreGui.Name end) then return CoreGui end
  return LP:WaitForChild("PlayerGui")
end

local function GetHum()
  local ch = LP.Character
  return ch and ch:FindFirstChildOfClass("Humanoid") or nil
end

local function GetRoot()
  local ch = LP.Character
  return ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso")) or nil
end

local function GetTool()
  local ch = LP.Character
  return ch and ch:FindFirstChildOfClass("Tool") or nil
end

local function IsSeated(h)
  return h and (h.Sit or h.SeatPart ~= nil or h:GetState() == Enum.HumanoidStateType.Seated) or false
end

local function ValidPos(p)
  return typeof(p) == "Vector3" and p.X == p.X and p.Y == p.Y and p.Z == p.Z
    and math.abs(p.X) <= 100000 and math.abs(p.Y) <= 100000 and math.abs(p.Z) <= 100000
end

local function GetPlayerRole(p)
  if not p or p.Neutral then return nil end
  local tm = p.Team
  if tm then
    local n = string.lower(tm.Name)
    if n == "neutral" then
      return nil
    elseif n:find("guard", 1, true) or n:find("police", 1, true) or n:find("cop", 1, true) then
      return "Guard"
    elseif n:find("inmate", 1, true) or n:find("prisoner", 1, true) then
      return "Inmate"
    elseif n:find("criminal", 1, true) or n:find("mafia", 1, true) then
      return "Criminal"
    end
  end
  local tc = p.TeamColor
  if tc then
    local cn = tc.Name
    if cn == "Bright blue" or cn == "Navy blue" or cn == "Deep blue" then
      return "Guard"
    elseif cn == "Bright orange" or cn == "Neon orange" then
      return "Inmate"
    elseif cn == "Crimson" or cn == "Bright red" or cn == "Really red" then
      return "Criminal"
    end
  end
  return nil
end

local function IsSilentRoleIgnored(p)
  local role = GetPlayerRole(p)
  if role == "Guard" then return Cfg.SilentIgnoreGuard end
  if role == "Inmate" then return Cfg.SilentIgnoreInmate end
  if role == "Criminal" then return Cfg.SilentIgnoreCriminal end
  return false
end

local function IsTracerRoleAllowed(p)
  if not p or p.Parent ~= Players or p.Neutral or not p.Team then
    return false
  end
  local role = GetPlayerRole(p)
  if role == "Guard" then return Cfg.TracerGuard end
  if role == "Inmate" then return Cfg.TracerInmate end
  if role == "Criminal" then return Cfg.TracerCriminal end
  return false
end

local function RemoveHat()
  if S.hat then pcall(function() S.hat:Destroy() end) S.hat = nil end
  local ch = LP.Character
  local old = ch and ch:FindFirstChild("REBASE_SamuraiHat")
  if old then pcall(function() old:Destroy() end) end
end

local function ApplyHatColor()
  if not S.hat or not S.hat.Parent then return end
  for _, o in ipairs(S.hat:GetDescendants()) do
    if o:IsA("BasePart") then o.Color = Cfg.SamuraiHatColor end
  end
end

local function CreateHat()
  RemoveHat()
  if S.unloaded or not Cfg.SamuraiHatEnabled then return end
  local ch = LP.Character
  local head = ch and ch:FindFirstChild("Head")
  if not head or not head:IsA("BasePart") then return end
  local m = Instance.new("Model")
  m.Name = "REBASE_SamuraiHat"
  m.Parent = ch
  local layers = {
    { 0.12, 3.5, 0.52 }, { 0.14, 2.8, 0.64 }, { 0.15, 2.1, 0.77 },
    { 0.15, 1.4, 0.90 }, { 0.14, 0.7, 1.03 }, { 0.12, 0.28, 1.14 },
  }
  for i, l in ipairs(layers) do
    local p = Instance.new("Part")
    p.Name = "Kasa_" .. i
    p.Shape = Enum.PartType.Cylinder
    p.Material = Enum.Material.Neon
    p.Color = Cfg.SamuraiHatColor
    p.Transparency = Cfg.SamuraiHatTransparency
    p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Anchored = false, false, false, false, false
    p.Massless = true
    p.Size = Vector3.new(l[1], l[2], l[2])
    p.CFrame = head.CFrame * CFrame.new(0, l[3], 0) * CFrame.Angles(0, 0, math.rad(90))
    p.Parent = m
    local w = Instance.new("WeldConstraint")
    w.Part0, w.Part1, w.Parent = head, p, p
  end
  S.hat = m
end

local function GetShotOrigin(p)
  local ch = p and p.Character
  if not ch then return nil end
  local t = ch:FindFirstChildOfClass("Tool")
  if t then
    local mz = t:FindFirstChild("Muzzle", true) or t:FindFirstChild("FirePart", true) or t:FindFirstChild("Handle")
    if mz and mz:IsA("BasePart") then return mz.Position end
  end
  local r = ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso")
  return r and r.Position or nil
end

local function EnsureSilentCircle()
  if S.silentCircle or S.silentRing then return end
  if HasDrawing then
    local ok, c = pcall(function()
      local obj = Drawing.new("Circle")
      obj.Visible = false
      obj.Color = Cfg.SilentFovColor
      obj.Thickness = Cfg.SilentFovThickness
      obj.NumSides = 64
      obj.Filled = false
      obj.Transparency = 1
      obj.Radius = Cfg.SilentFov
      return obj
    end)
    if ok and c then
      S.silentCircle = c
      return
    end
  end
  local g = Instance.new("ScreenGui")
  g.Name = "REBASE_SilentFOV"
  g.IgnoreGuiInset = true
  g.ResetOnSpawn = false
  g.DisplayOrder = 999
  g.Parent = GetGuiParent()
  local f = Instance.new("Frame")
  f.AnchorPoint = Vector2.new(0.5, 0.5)
  f.BackgroundTransparency = 1
  f.BorderSizePixel = 0
  f.Visible = false
  f.Parent = g
  local cor = Instance.new("UICorner")
  cor.CornerRadius = UDim.new(1, 0)
  cor.Parent = f
  local st = Instance.new("UIStroke")
  st.Color = Cfg.SilentFovColor
  st.Thickness = Cfg.SilentFovThickness
  st.Parent = f
  S.silentGui, S.silentRing, S.silentRingStroke = g, f, st
end

local function HideSilentCircle()
  if S.silentCircle then pcall(function() S.silentCircle.Visible = false end) end
  if S.silentRing then S.silentRing.Visible = false end
end

local function RemoveSilentCircle()
  if S.silentCircle then
    pcall(function() S.silentCircle.Visible = false S.silentCircle:Remove() end)
    S.silentCircle = nil
  end
  if S.silentGui then
    pcall(function() S.silentGui:Destroy() end)
    S.silentGui, S.silentRing, S.silentRingStroke = nil, nil, nil
  end
end

local function GetSilentTargetPart(ch)
  if Cfg.SilentAimHead then
    return ch:FindFirstChild("Head") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or ch:FindFirstChild("HumanoidRootPart")
  end
  return ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or ch:FindFirstChild("Head")
end

local function ClearSilentCache()
  S.silentTarget = nil
  S.silentPos = nil
  S.hasTool = false
  S.camPos = nil
  S.muzzlePos = nil
  S.rootPos = nil
end

local function UpdateSilentAim(cam)
  if S.unloaded or not Cfg.SilentAimEnabled or not cam then
    ClearSilentCache()
    HideSilentCircle()
    return
  end

  local okDown, down = pcall(function() return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) end)
  S.mouseDown = okDown and down or false

  EnsureSilentCircle()
  local vs = cam.ViewportSize
  local center = Vector2.new(vs.X * 0.5, vs.Y * 0.5)
  local rad = Cfg.SilentFov
  if S.silentCircle then
    S.silentCircle.Position = center
    S.silentCircle.Radius = rad
    S.silentCircle.Color = Cfg.SilentFovColor
    S.silentCircle.Thickness = Cfg.SilentFovThickness
    S.silentCircle.Visible = true
  elseif S.silentRing then
    S.silentRing.Position = UDim2.fromOffset(center.X, center.Y)
    S.silentRing.Size = UDim2.fromOffset(rad * 2, rad * 2)
    if S.silentRingStroke then
      S.silentRingStroke.Color = Cfg.SilentFovColor
      S.silentRingStroke.Thickness = Cfg.SilentFovThickness
    end
    S.silentRing.Visible = true
  end

  if not S.camModule then
    local ps = LP:FindFirstChild("PlayerScripts")
    S.camModule = ps and ps:FindFirstChild("PlayerModule") or nil
  end

  local tool = GetTool()
  local root = GetRoot()
  local camPos = cam.CFrame.Position
  S.hasTool = tool ~= nil
  S.camPos = camPos
  S.muzzlePos = GetShotOrigin(LP)
  S.rootPos = root and root.Position or nil

  if not S.hasTool then
    S.silentTarget = nil
    S.silentPos = nil
    return
  end

  local bestPart, bestPos, bestDist = nil, nil, rad
  for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LP and not IsSilentRoleIgnored(p) then
      local ch = p.Character
      local hum = ch and ch:FindFirstChildOfClass("Humanoid")
      if ch and hum and hum.Health > 0 then
        local part = GetSilentTargetPart(ch)
        if part and part:IsA("BasePart") and ValidPos(part.Position) then
          local pos = part.Position
          local sp, on = cam:WorldToViewportPoint(pos)
          if on and sp.Z > 0 then
            local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
            if d <= bestDist then
              bestDist = d
              bestPart = part
              bestPos = pos
            end
          end
        end
      end
    end
  end
  S.silentTarget = bestPart
  S.silentPos = bestPos
end

local function IsCameraOrControlCaller()
  if not HasCallingScript then return false end
  local ok, scr = pcall(getcallingscript)
  if not ok or not scr then return false end
  local n = scr.Name
  if n == "CameraModule" or n == "Poppercam" or n == "BaseCamera" or n == "ControlModule" or n == "ZoomController" or n == "Invisicam" then
    return true
  end
  local cm = S.camModule
  if cm then
    local cur = scr.Parent
    for _ = 1, 5 do
      if not cur then break end
      if cur == cm then return true end
      cur = cur.Parent
    end
  end
  return false
end

local function FastOriginNearLocal(origin)
  if S.muzzlePos and (origin - S.muzzlePos).Magnitude <= 18 then return true end
  if S.camPos and (origin - S.camPos).Magnitude <= 25 then return true end
  if S.rootPos and (origin - S.rootPos).Magnitude <= 18 then return true end
  return false
end

local function InstallSilentHooks()
  if not HasHook or S.silentHooked or S.unloaded then return S.silentHooked end
  local okNc = pcall(function()
    local oldNc
    oldNc = hookmetamethod(game, "__namecall", WrapClosure(function(self, ...)
      if checkcaller() or S.unloaded or not Cfg.SilentAimEnabled or S.inSilentHook then
        return oldNc(self, ...)
      end
      local targetPos = S.silentPos
      local targetPart = S.silentTarget
      if not S.hasTool or not targetPos or not targetPart or not targetPart.Parent then
        return oldNc(self, ...)
      end
      local firing = S.firing or S.mouseDown or (os.clock() - S.lastShot <= 0.35)
      if not firing then
        return oldNc(self, ...)
      end

      local method = getnamecallmethod()
      if self == workspace then
        if method == "Raycast" then
          local origin, dir, params = ...
          if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" and FastOriginNearLocal(origin) then
            local len = dir.Magnitude
            local isGround = len < 12 and len > 0.001 and (dir.Y / len) < -0.98
            if len >= 2 and not isGround then
              S.inSilentHook = true
              local blocked = IsCameraOrControlCaller()
              S.inSilentHook = false
              if not blocked then
                local toTarget = targetPos - origin
                if toTarget.Magnitude > 0.01 then
                  local newDir = toTarget.Unit * math.max(len, toTarget.Magnitude + 5)
                  if select("#", ...) >= 3 then
                    return oldNc(self, origin, newDir, params)
                  end
                  return oldNc(self, origin, newDir)
                end
              end
            end
          end
        elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist" then
          local ray = ...
          if typeof(ray) == "Ray" and FastOriginNearLocal(ray.Origin) then
            local dir = ray.Direction
            local len = dir.Magnitude
            local isGround = len < 12 and len > 0.001 and (dir.Y / len) < -0.98
            if len >= 2 and not isGround then
              S.inSilentHook = true
              local blocked = IsCameraOrControlCaller()
              S.inSilentHook = false
              if not blocked then
                local toTarget = targetPos - ray.Origin
                if toTarget.Magnitude > 0.01 then
                  local newRay = Ray.new(ray.Origin, toTarget.Unit * math.max(len, toTarget.Magnitude + 5))
                  local argc = select("#", ...)
                  if argc <= 1 then
                    return oldNc(self, newRay)
                  end
                  local rest = { select(2, ...) }
                  return oldNc(self, newRay, table.unpack(rest, 1, argc - 1))
                end
              end
            end
          end
        end
      elseif S.curCam and self == S.curCam and (method == "ViewportPointToRay" or method == "ScreenPointToRay") then
        local camPos = S.camPos
        if camPos then
          S.inSilentHook = true
          local blocked = IsCameraOrControlCaller()
          S.inSilentHook = false
          if not blocked then
            local toTarget = targetPos - camPos
            if toTarget.Magnitude > 0.01 then
              return Ray.new(camPos, toTarget.Unit)
            end
          end
        end
      end
      return oldNc(self, ...)
    end))
    S.oldNamecall = oldNc
  end)

  local okIdx = pcall(function()
    local oldIdx
    oldIdx = hookmetamethod(game, "__index", WrapClosure(function(self, key)
      if checkcaller() or S.unloaded or not Cfg.SilentAimEnabled or S.inSilentHook then
        return oldIdx(self, key)
      end
      if S.mouse and self == S.mouse and (key == "Hit" or key == "Target" or key == "UnitRay") then
        local targetPos = S.silentPos
        local targetPart = S.silentTarget
        local firing = S.firing or S.mouseDown or (os.clock() - S.lastShot <= 0.35)
        if firing and S.hasTool and targetPos and targetPart and targetPart.Parent then
          S.inSilentHook = true
          local blocked = IsCameraOrControlCaller()
          S.inSilentHook = false
          if not blocked then
            if key == "Hit" then
              return CFrame.new(targetPos)
            elseif key == "Target" then
              return targetPart
            elseif key == "UnitRay" and S.camPos then
              local d = targetPos - S.camPos
              if d.Magnitude > 0.01 then
                return Ray.new(S.camPos, d.Unit)
              end
            end
          end
        end
      end
      return oldIdx(self, key)
    end))
    S.oldIndex = oldIdx
  end)

  S.silentHooked = okNc or okIdx
  return S.silentHooked
end

local function UninstallSilentHooks()
  if not S.silentHooked then return end
  S.silentHooked = false
  if S.oldNamecall then
    pcall(hookmetamethod, game, "__namecall", S.oldNamecall)
    S.oldNamecall = nil
  end
  if S.oldIndex then
    pcall(hookmetamethod, game, "__index", S.oldIndex)
    S.oldIndex = nil
  end
end

local function CloserToOther(p1, p2, d)
  for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LP and p.Character and p.Character:FindFirstChildOfClass("Tool") then
      local o = GetShotOrigin(p)
      if o and math.min((p1 - o).Magnitude, (p2 - o).Magnitude) < d then return true end
    end
  end
  return false
end

local function IsMapDoor(o)
  local cur = o
  while cur and cur ~= workspace and cur ~= game do
    local n = string.lower(cur.Name)
    if n:find("door", 1, true) or n:find("gate", 1, true) or n:find("cell", 1, true) then return true end
    cur = cur.Parent
  end
  return false
end

local function PartEnds(part)
  local sz = part.Size
  local hv = (sz.X >= sz.Y and sz.X >= sz.Z) and Vector3.new(sz.X * 0.5, 0, 0)
    or (sz.Y >= sz.X and sz.Y >= sz.Z) and Vector3.new(0, sz.Y * 0.5, 0)
    or Vector3.new(0, 0, sz.Z * 0.5)
  return part.CFrame:PointToWorldSpace(hv), part.CFrame:PointToWorldSpace(-hv)
end

local function ColorShotObj(o, col, save)
  if not o or not o.Parent then return end
  if o:IsA("BasePart") then
    if save and not S.shotObjs[o] then S.shotObjs[o] = { Color = o.Color, BrickColor = o.BrickColor } end
    o.BrickColor, o.Color = BrickColor.new(col), col
    local vc = Vector3.new(col.R, col.G, col.B)
    for _, ch in ipairs(o:GetChildren()) do
      if ch:IsA("SpecialMesh") then pcall(function() ch.VertexColor = vc end) end
    end
  elseif o:IsA("Beam") or o:IsA("Trail") or o:IsA("ParticleEmitter") then
    if save and not S.shotObjs[o] then S.shotObjs[o] = { Color = o.Color } end
    o.Color = ColorSequence.new(col)
  elseif o:IsA("Light") then
    if save and not S.shotObjs[o] then S.shotObjs[o] = { Color = o.Color } end
    o.Color = col
  end
end

local function ColorToolShots(t)
  if not t or not t:IsA("Tool") then return end
  for _, o in ipairs(t:GetDescendants()) do
    if o:IsA("Beam") or o:IsA("Trail") or o:IsA("ParticleEmitter") or o:IsA("Light") then
      ColorShotObj(o, Cfg.ShotColor, true)
    end
  end
end

local function ApplyAllToolShots()
  if S.unloaded or not Cfg.ShotColorEnabled then return end
  for _, cont in ipairs({ LP.Character, LP:FindFirstChildOfClass("Backpack") }) do
    if cont then
      for _, ch in ipairs(cont:GetChildren()) do
        if ch:IsA("Tool") then ColorToolShots(ch) end
      end
    end
  end
end

local function RestoreShots()
  for o, d in pairs(S.shotObjs) do
    if o and o.Parent then
      pcall(function()
        if d.BrickColor and o:IsA("BasePart") then o.BrickColor = d.BrickColor end
        if d.Color ~= nil then o.Color = d.Color end
      end)
    end
  end
  table.clear(S.shotObjs)
end

local function LockShot(o)
  local busy = false
  local function Enforce()
    if busy or S.unloaded or not Cfg.ShotColorEnabled or not o.Parent then return end
    busy = true
    ColorShotObj(o, Cfg.ShotColor, false)
    busy = false
  end
  Enforce()
  task.defer(Enforce)
  if o:IsA("BasePart") then
    o:GetPropertyChangedSignal("Color"):Connect(Enforce)
    o:GetPropertyChangedSignal("BrickColor"):Connect(Enforce)
  else
    o:GetPropertyChangedSignal("Color"):Connect(Enforce)
  end
end

local function TryColorShot(o, orig)
  if S.unloaded or not Cfg.ShotColorEnabled or not o or not o.Parent then return false end
  if not GetTool() or not (S.firing or os.clock() - S.lastShot <= 0.75) then return false end
  orig = orig or GetShotOrigin(LP)
  if not orig or IsMapDoor(o) then return false end

  if o:IsA("BasePart") then
    local ln = string.lower(o.Name)
    local nm = ln:find("ray", 1, true) or ln:find("bullet", 1, true) or ln:find("tracer", 1, true)
      or ln:find("laser", 1, true) or ln:find("shot", 1, true) or ln:find("projectile", 1, true) or ln:find("flash", 1, true)
    local eq = GetTool()
    for _, p in ipairs(Players:GetPlayers()) do
      if p.Character and o:IsDescendantOf(p.Character) then
        if p == LP and eq and o:IsDescendantOf(eq) and nm then break end
        return false
      end
    end
    local sz = o.Size
    local hasMesh = o:FindFirstChildOfClass("BlockMesh") or o:FindFirstChildOfClass("SpecialMesh")
    local sm = (not o.CanCollide) and (math.min(sz.X, sz.Y, sz.Z) <= 0.5) and (math.max(sz.X, sz.Y, sz.Z) >= 0.5 or hasMesh ~= nil)
    if not nm and not sm then return false end
    local p1, p2 = PartEnds(o)
    local d = math.min((p1 - orig).Magnitude, (p2 - orig).Magnitude)
    if d > 7 or CloserToOther(p1, p2, d) then return false end
    LockShot(o)
    return true
  elseif o:IsA("Beam") then
    if not o.Attachment0 or not o.Attachment1 then return false end
    local p1, p2 = o.Attachment0.WorldPosition, o.Attachment1.WorldPosition
    local d = math.min((p1 - orig).Magnitude, (p2 - orig).Magnitude)
    if d > 7 or CloserToOther(p1, p2, d) then return false end
    LockShot(o)
    return true
  elseif o:IsA("Trail") and o.Parent and o.Parent:IsA("BasePart") then
    local pos = o.Parent.Position
    local d = (pos - orig).Magnitude
    if d > 7 or CloserToOther(pos, pos, d) then return false end
    LockShot(o)
    return true
  end
  return false
end

local function OnShotDesc(o)
  if S.unloaded or not Cfg.ShotColorEnabled then return end
  if not (o:IsA("BasePart") or o:IsA("Beam") or o:IsA("Trail")) then return end
  local orig = GetShotOrigin(LP)
  if TryColorShot(o, orig) then return end
  task.defer(function()
    if not TryColorShot(o, orig) then task.delay(0.03, function() TryColorShot(o, orig) end) end
  end)
end

Track(workspace.DescendantAdded:Connect(OnShotDesc))
local function BindCamWatcher()
  if S.camConn then pcall(function() S.camConn:Disconnect() end) S.camConn = nil end
  S.curCam = workspace.CurrentCamera
  if S.curCam then
    S.camConn = Track(S.curCam.DescendantAdded:Connect(OnShotDesc))
  end
end
BindCamWatcher()
Track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(BindCamWatcher))

Track(UIS.InputBegan:Connect(function(inp)
  if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and GetTool() then
    S.firing, S.lastShot = true, os.clock()
  end
end))
Track(UIS.InputEnded:Connect(function(inp)
  if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
    S.firing = false
  end
end))

local function ColorTool(t)
  if not t or not t:IsA("Tool") then return end
  local col = Cfg.WeaponColor
  local bc, vc = BrickColor.new(col), Vector3.new(col.R, col.G, col.B)
  for _, o in ipairs(t:GetDescendants()) do
    if o:IsA("BasePart") then
      if not S.wpParts[o] then
        S.wpParts[o] = {
          Color = o.Color, BrickColor = o.BrickColor,
          UsePartColor = o:IsA("UnionOperation") and o.UsePartColor or nil,
          TextureID = o:IsA("MeshPart") and o.TextureID or nil,
        }
      end
      if o:IsA("UnionOperation") then pcall(function() o.UsePartColor = true end)
      elseif o:IsA("MeshPart") then pcall(function() o.TextureID = "" end) end
      o.BrickColor, o.Color = bc, col
    elseif o:IsA("SpecialMesh") then
      if not S.wpMeshes[o] then S.wpMeshes[o] = { TextureId = o.TextureId, VertexColor = o.VertexColor } end
      pcall(function() o.TextureId = "" o.VertexColor = vc end)
    elseif o:IsA("Decal") or o:IsA("Texture") then
      if not S.wpDecals[o] then S.wpDecals[o] = { Transparency = o.Transparency } end
      o.Transparency = 1
    end
  end
end

local function ApplyWeapons()
  if S.unloaded or not Cfg.WeaponColorEnabled then return end
  for _, cont in ipairs({ LP.Character, LP:FindFirstChildOfClass("Backpack") }) do
    if cont then
      for _, ch in ipairs(cont:GetChildren()) do
        if ch:IsA("Tool") then ColorTool(ch) end
      end
    end
  end
end

local function RestoreWeapons()
  for p, d in pairs(S.wpParts) do
    if p and p.Parent then
      pcall(function()
        p.BrickColor, p.Color = d.BrickColor, d.Color
        if d.UsePartColor ~= nil and p:IsA("UnionOperation") then p.UsePartColor = d.UsePartColor end
        if d.TextureID ~= nil and p:IsA("MeshPart") then p.TextureID = d.TextureID end
      end)
    end
  end
  for m, d in pairs(S.wpMeshes) do
    if m and m.Parent then pcall(function() m.TextureId, m.VertexColor = d.TextureId, d.VertexColor end) end
  end
  for dec, d in pairs(S.wpDecals) do
    if dec and dec.Parent then pcall(function() dec.Transparency = d.Transparency end) end
  end
  table.clear(S.wpParts) table.clear(S.wpMeshes) table.clear(S.wpDecals)
end

local function BindWeaponWatchers()
  ClearConns(S.wpConns) ClearConns(S.actConns)
  local function Hook(t)
    table.insert(S.actConns, t.Activated:Connect(function() S.lastShot = os.clock() end))
  end
  local function OnAdd(ch)
    if not S.unloaded and ch:IsA("Tool") then
      Hook(ch)
      task.delay(0.05, function()
        if S.unloaded then return end
        if Cfg.WeaponColorEnabled then ColorTool(ch) end
        if Cfg.ShotColorEnabled then ColorToolShots(ch) end
      end)
    end
  end
  for _, cont in ipairs({ LP.Character, LP:FindFirstChildOfClass("Backpack") }) do
    if cont then
      for _, ch in ipairs(cont:GetChildren()) do if ch:IsA("Tool") then Hook(ch) end end
      table.insert(S.wpConns, cont.ChildAdded:Connect(OnAdd))
    end
  end
end
BindWeaponWatchers()

local function TargetSpeed() return Cfg.SpeedLevel * Cfg.SpeedMultiplier end
local function TargetJump() return Cfg.JumpLevel * Cfg.JumpMultiplier end
local function TargetJumpH() local p = TargetJump() return (p * p) / (2 * math.max(workspace.Gravity, 1)) end

local function CapDefs(h)
  if not h or S.defs[h] then return end
  S.defs[h] = { WS = h.WalkSpeed, JP = h.JumpPower, JH = h.JumpHeight, UJP = h.UseJumpPower, AR = h.AutoRotate }
end

local function RestSpeed(h) if h then local d = S.defs[h] h.WalkSpeed = d and d.WS or 16 end end
local function RestJump(h)
  if not h then return end
  local d = S.defs[h]
  if d then h.UseJumpPower, h.JumpPower, h.JumpHeight = d.UJP, d.JP, d.JH else h.JumpPower, h.JumpHeight = 50, 7.2 end
end
local function RestRot(h) if h then local d = S.defs[h] h.AutoRotate = (d and d.AR ~= nil) and d.AR or true end end

local function ApplyStats()
  if S.unloaded then return end
  local h = GetHum()
  if not h or h.Health <= 0 then return end
  if Cfg.SpeedEnabled or Cfg.JumpEnabled or Cfg.SpinEnabled then CapDefs(h) end
  if Cfg.SpeedEnabled then
    local s = TargetSpeed()
    if h.WalkSpeed ~= s then h.WalkSpeed = s end
  end
  if Cfg.JumpEnabled then
    local j = TargetJump()
    if not h.UseJumpPower then h.UseJumpPower = true end
    if h.JumpPower ~= j then h.JumpPower = j end
    if not h.UseJumpPower then
      local jh = TargetJumpH()
      if math.abs(h.JumpHeight - jh) > 0.1 then h.JumpHeight = jh end
    end
  end
  if Cfg.SpinEnabled then
    if IsSeated(h) then RestRot(h) elseif h.AutoRotate then h.AutoRotate = false end
  end
end

local function BindHumGuards(h)
  ClearConns(S.humConns)
  if not h then return end
  CapDefs(h)
  table.insert(S.humConns, h:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
    if not S.unloaded and Cfg.SpeedEnabled and h.WalkSpeed ~= TargetSpeed() then h.WalkSpeed = TargetSpeed() end
  end))
  table.insert(S.humConns, h:GetPropertyChangedSignal("JumpPower"):Connect(function()
    if not S.unloaded and Cfg.JumpEnabled and h.JumpPower ~= TargetJump() then h.JumpPower = TargetJump() end
  end))
  table.insert(S.humConns, h:GetPropertyChangedSignal("JumpHeight"):Connect(function()
    if not S.unloaded and Cfg.JumpEnabled and not h.UseJumpPower and math.abs(h.JumpHeight - TargetJumpH()) > 0.1 then
      h.JumpHeight = TargetJumpH()
    end
  end))
end
if GetHum() then BindHumGuards(GetHum()) end

Track(LP.CharacterAdded:Connect(function(ch)
  local h = ch:WaitForChild("Humanoid", 5)
  if h and not S.unloaded then S.defs[h] = nil BindHumGuards(h) ApplyStats() end
  if not S.unloaded then
    BindWeaponWatchers()
    task.delay(0.1, function()
      if S.unloaded then return end
      if Cfg.WeaponColorEnabled then ApplyWeapons() end
      if Cfg.ShotColorEnabled then ApplyAllToolShots() end
      if Cfg.SamuraiHatEnabled then CreateHat() end
    end)
  end
end))

local function InAnyChar(o)
  for _, p in ipairs(Players:GetPlayers()) do
    if p.Character and o:IsDescendantOf(p.Character) then return true end
  end
  return false
end

local function MatchKw(txt, kws)
  if not kws then return nil end
  local l, best = string.lower(txt), 0
  for _, kw in ipairs(kws) do
    if l == kw then best = math.max(best, 100 + #kw)
    elseif l:find(kw, 1, true) then best = math.max(best, 50 + #kw) end
  end
  return best > 0 and best or nil
end

local function GetBounds(c)
  if c:IsA("BasePart") then return c.CFrame, c.Size end
  if c:IsA("Model") then
    local ok, cf, sz = pcall(function() return c:GetBoundingBox() end)
    if ok and cf and sz and sz.Magnitude > 0.01 then return cf, sz end
  end
  local x1, y1, z1, x2, y2, z2, hit = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge, false
  for _, o in ipairs(c:GetDescendants()) do
    if o:IsA("BasePart") then
      local p, h = o.Position, o.Size * 0.5
      x1, y1, z1 = math.min(x1, p.X - h.X), math.min(y1, p.Y - h.Y), math.min(z1, p.Z - h.Z)
      x2, y2, z2 = math.max(x2, p.X + h.X), math.max(y2, p.Y + h.Y), math.max(z2, p.Z + h.Z)
      hit = true
    end
  end
  if not hit then return nil, nil end
  return CFrame.new((x1 + x2) * 0.5, (y1 + y2) * 0.5, (z1 + z2) * 0.5), Vector3.new(x2 - x1, y2 - y1, z2 - z1)
end

local function RayFloor(orig, drop)
  local ok, res = pcall(function()
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    local ign = {}
    for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ign, p.Character) end end
    rp.FilterDescendantsInstances = ign
    return workspace:Raycast(orig, Vector3.new(0, -drop, 0), rp)
  end)
  return (ok and res and ValidPos(res.Position)) and res.Position or nil
end

local function StandingCF(inst, mode)
  local oy = Cfg.TpOffsetY
  if inst:IsA("SpawnLocation") or inst:IsA("BasePart") then
    local p = inst.Position
    return ValidPos(p) and CFrame.new(p.X, p.Y + inst.Size.Y * 0.5 + oy, p.Z) or nil
  end
  local cf, sz = GetBounds(inst)
  if not cf or not sz or not ValidPos(cf.Position) then return nil end
  local c, minY, maxY = cf.Position, cf.Position.Y - sz.Y * 0.5, cf.Position.Y + sz.Y * 0.5
  if mode == "roof" then return CFrame.new(c.X, maxY + oy, c.Z) end
  if mode == "surface" then
    local hit = RayFloor(Vector3.new(c.X, maxY + 4, c.Z), sz.Y + 16)
    return hit and CFrame.new(hit.X, hit.Y + oy, hit.Z) or CFrame.new(c.X, minY + oy, c.Z)
  end
  local bestF, bestA = nil, 0
  for _, d in ipairs(inst:GetDescendants()) do
    if d:IsA("SpawnLocation") and ValidPos(d.Position) then
      return CFrame.new(d.Position.X, d.Position.Y + d.Size.Y * 0.5 + oy, d.Position.Z)
    elseif d:IsA("BasePart") and d.CanCollide and d.Size.Y <= 4 then
      local ln = string.lower(d.Name)
      if ln:find("floor", 1, true) or ln:find("ground", 1, true) or ln:find("base", 1, true) then
        local a = d.Size.X * d.Size.Z
        if a > bestA then bestA, bestF = a, d end
      end
    end
  end
  if bestF and ValidPos(bestF.Position) then
    return CFrame.new(bestF.Position.X, bestF.Position.Y + bestF.Size.Y * 0.5 + oy, bestF.Position.Z)
  end
  local py = minY + math.clamp(sz.Y * 0.5, 4, 14)
  local hit = RayFloor(Vector3.new(c.X, py, c.Z), py - minY + 12)
  return hit and CFrame.new(hit.X, hit.Y + oy, hit.Z) or CFrame.new(c.X, minY + oy, c.Z)
end

local function ScanLocations()
  table.clear(S.resolved)
  local spawns, cands = {}, {}
  for _, o in ipairs(workspace:GetDescendants()) do
    if not InAnyChar(o) and o.Name ~= "REBASE_SamuraiHat" then
      if o:IsA("SpawnLocation") then table.insert(spawns, o) table.insert(cands, o)
      elseif o:IsA("Model") or o:IsA("Folder") or o:IsA("BasePart") then table.insert(cands, o) end
    end
  end
  for _, loc in ipairs(Locations) do
    local cf = loc.cf
    if not cf and loc.tk then
      local tc = {}
      for _, tm in ipairs(Teams:GetTeams()) do
        if MatchKw(tm.Name, loc.tk) then tc[tm.TeamColor.Name] = true end
      end
      for _, sp in ipairs(spawns) do
        if (not sp.Neutral and tc[sp.TeamColor.Name]) or MatchKw(sp.Name, loc.tk) then
          cf = StandingCF(sp, "surface")
          if cf then break end
        end
      end
    end
    if not cf and loc.nk then
      local bi, bs = nil, 0
      for _, o in ipairs(cands) do
        local sc = MatchKw(o.Name, loc.nk)
        if sc then
          if o:IsA("Model") or o:IsA("Folder") then sc += 20
          elseif o:IsA("BasePart") and o.Size.Magnitude < 2 then sc -= 25 end
          if sc > bs then bs, bi = sc, o end
        end
      end
      if bi then cf = StandingCF(bi, loc.mode) end
    end
    if not cf and loc.gk then
      local bi, bs = nil, 0
      for _, o in ipairs(cands) do
        if o:IsA("BasePart") or o:IsA("Model") then
          local sc = MatchKw(o.Name, loc.gk)
          if sc and sc > bs then bs, bi = sc, o end
        end
      end
      if bi then cf = StandingCF(bi, "surface") end
    end
    if cf then S.resolved[loc.id] = cf end
    local btn = S.tpBtns[loc.id]
    if btn and btn.Parent then
      btn.TextColor3 = cf and Color3.fromRGB(235, 238, 245) or Color3.fromRGB(130, 135, 150)
    end
  end
end

local function ZeroVel(r)
  pcall(function() r.AssemblyLinearVelocity, r.AssemblyAngularVelocity = Vector3.zero, Vector3.zero end)
  pcall(function() r.Velocity, r.RotVelocity = Vector3.zero, Vector3.zero end)
end

local function TeleportCF(cf)
  if S.unloaded or S.tpBusy then return end
  if typeof(cf) ~= "CFrame" or not ValidPos(cf.Position) then return end
  local ch, h, r = LP.Character, GetHum(), GetRoot()
  if not ch or not h or not r or h.Health <= 0 then return end
  S.tpBusy, S.lastOrigin = true, r.CFrame
  if IsSeated(h) then
    h.Sit = false
    pcall(function() h:ChangeState(Enum.HumanoidStateType.GettingUp) end)
    task.wait(0.08)
  end
  if not S.unloaded and ch.Parent and h.Health > 0 then
    ZeroVel(r)
    if not pcall(function() ch:PivotTo(cf) end) then pcall(function() r.CFrame = cf end) end
    task.defer(function() if r and r.Parent then ZeroVel(r) end end)
  end
  S.tpBusy = false
end

local function RoleColor(p)
  local role = GetPlayerRole(p)
  if role and Cfg.RoleColors[role] then
    return Cfg.RoleColors[role]
  end
  return Cfg.TracerColor
end

local function DelTracer(p)
  local l = S.tracers[p]
  if l then pcall(function() l.Visible = false l:Remove() end) S.tracers[p] = nil end
end

local function AddTracer(p)
  if not HasDrawing or p == LP or S.tracers[p] then return end
  local l = Drawing.new("Line")
  l.Visible, l.Color, l.Thickness, l.Transparency = false, RoleColor(p), Cfg.TracerThickness, Cfg.TracerTransparency
  S.tracers[p] = l
end

local function HideTracers()
  for _, l in pairs(S.tracers) do l.Visible = false end
end

for _, p in ipairs(Players:GetPlayers()) do AddTracer(p) end
Track(Players.PlayerAdded:Connect(AddTracer))
Track(Players.PlayerRemoving:Connect(DelTracer))

Track(RunService.Heartbeat:Connect(function()
  ApplyStats()
  if S.unloaded or not Cfg.BhopEnabled then return end
  local h = GetHum()
  if not h or h.Health <= 0 or h.Sit then return end
  local st = h:GetState()
  local gr = h.FloorMaterial ~= Enum.Material.Air or st == Enum.HumanoidStateType.Running or st == Enum.HumanoidStateType.RunningNoPhysics or st == Enum.HumanoidStateType.Landed
  if gr and os.clock() - S.lastBhop >= 0.08 then
    S.lastBhop = os.clock()
    h.Jump = true
    h:ChangeState(Enum.HumanoidStateType.Jumping)
  end
end))

Track(RunService.RenderStepped:Connect(function(dt)
  if S.unloaded then return end
  ApplyStats()
  if Cfg.SpinEnabled then
    local h, r = GetHum(), GetRoot()
    if h and r and h.Health > 0 and not IsSeated(h) then
      r.CFrame = r.CFrame * CFrame.Angles(0, Cfg.SpinSpeed * dt, 0)
    end
  end
  local now = os.clock()
  if Cfg.WeaponColorEnabled and Cfg.WeaponRainbow then
    Cfg.WeaponColor = Color3.fromHSV((now * Cfg.WeaponRainbowSpeed) % 1, 1, 1)
    if S.wpUI then S.wpUI.SetPreview(Cfg.WeaponColor) end
    ApplyWeapons()
  end
  if Cfg.ShotColorEnabled and Cfg.ShotRainbow then
    Cfg.ShotColor = Color3.fromHSV((now * Cfg.ShotRainbowSpeed) % 1, 1, 1)
    if S.shUI then S.shUI.SetPreview(Cfg.ShotColor) end
    ApplyAllToolShots()
  end
  if Cfg.SamuraiHatEnabled and Cfg.SamuraiHatRainbow then
    Cfg.SamuraiHatColor = Color3.fromHSV((now * Cfg.SamuraiHatRainbowSpeed) % 1, 1, 1)
    if S.hatUI then S.hatUI.SetPreview(Cfg.SamuraiHatColor) end
    ApplyHatColor()
  end
  local cam = workspace.CurrentCamera
  S.curCam = cam
  UpdateSilentAim(cam)
  if not HasDrawing then return end
  if not Cfg.TracersEnabled then HideTracers() return end
  if not cam then HideTracers() return end
  local vs = cam.ViewportSize
  local org = Cfg.TracerOrigin == "Center" and Vector2.new(vs.X * 0.5, vs.Y * 0.5)
    or Cfg.TracerOrigin == "Top" and Vector2.new(vs.X * 0.5, 0) or Vector2.new(vs.X * 0.5, vs.Y)
  for p, l in pairs(S.tracers) do
    if not p or p.Parent ~= Players then
      DelTracer(p)
    elseif IsTracerRoleAllowed(p) then
      local ch = p.Character
      local r = ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso"))
      local h = ch and ch:FindFirstChildOfClass("Humanoid")
      if r and r:IsA("BasePart") and ValidPos(r.Position) and h and h.Health > 0 then
        local sp, on = cam:WorldToViewportPoint(r.Position)
        if on and sp.Z > 0 then
          l.From = org
          l.To = Vector2.new(sp.X, sp.Y)
          l.Color = RoleColor(p)
          l.Thickness = Cfg.TracerThickness
          l.Transparency = Cfg.TracerTransparency
          l.Visible = true
        else
          l.Visible = false
        end
      else
        l.Visible = false
      end
    else
      l.Visible = false
    end
  end
end))

local function New(cls, props, parent, rad, radScale)
  local o = Instance.new(cls)
  for k, v in pairs(props) do o[k] = v end
  if rad or radScale then
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(radScale or 0, rad or 0)
    c.Parent = o
  end
  if parent then o.Parent = parent end
  return o
end

local function MakeDrag(frame, handle, onClick)
  local activeInp, ds, sp, moved = nil, nil, nil, false
  Track(handle.InputBegan:Connect(function(i)
    if activeInp then return end
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
      activeInp = i
      ds = i.Position
      sp = frame.Position
      moved = false
    end
  end))
  Track(UIS.InputChanged:Connect(function(i)
    if not activeInp then return end
    if (activeInp.UserInputType == Enum.UserInputType.Touch and i == activeInp)
      or (activeInp.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement) then
      local d = i.Position - ds
      if math.abs(d.X) > 6 or math.abs(d.Y) > 6 then
        moved = true
      end
      if moved then
        frame.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
      end
    end
  end))
  Track(UIS.InputEnded:Connect(function(i)
    if i == activeInp then
      local wasMoved = moved
      activeInp = nil
      moved = false
      if not wasMoved and onClick then
        onClick()
      end
    end
  end))
end

local ScreenGui = New("ScreenGui", { Name = "REBASE_DeltaX_Hub", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, GetGuiParent())

local Main = New("Frame", { Size = UDim2.new(0, 430, 0, 300), Position = UDim2.new(0.5, -215, 0.5, -150), BackgroundColor3 = Color3.fromRGB(20, 22, 28), BorderSizePixel = 0 }, ScreenGui, 10)
New("UIStroke", { Color = Color3.fromRGB(48, 52, 66), Thickness = 1.5 }, Main)

local function ToggleMenu()
  Main.Visible = not Main.Visible
end

local TogglePill = New("TextButton", {
  Size = UDim2.new(0, 56, 0, 56),
  Position = UDim2.new(0, 16, 0, 120),
  BackgroundColor3 = Color3.fromRGB(0, 0, 0),
  TextColor3 = Color3.fromRGB(255, 255, 255),
  Font = Enum.Font.GothamBold,
  TextSize = 12,
  Text = "МЕНЮ",
  AutoButtonColor = false,
  BorderSizePixel = 0,
}, ScreenGui, 0, 1)
MakeDrag(TogglePill, TogglePill, ToggleMenu)

local Top = New("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Color3.fromRGB(26, 28, 36), BorderSizePixel = 0 }, Main, 10)
New("TextLabel", { Size = UDim2.new(1, -28, 1, 0), Position = UDim2.new(0, 14, 0, 0), BackgroundTransparency = 1, Text = Cfg.MenuTitle, TextColor3 = Color3.fromRGB(240, 242, 248), Font = Enum.Font.GothamBold, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left }, Top)
MakeDrag(Main, Top)

local Side = New("Frame", { Size = UDim2.new(0, 120, 1, -46), Position = UDim2.new(0, 8, 0, 42), BackgroundColor3 = Color3.fromRGB(24, 26, 34), BorderSizePixel = 0 }, Main, 8)
New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, Side)
New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, Side)

local Content = New("Frame", { Size = UDim2.new(1, -142, 1, -46), Position = UDim2.new(0, 134, 0, 42), BackgroundColor3 = Color3.fromRGB(24, 26, 34), BorderSizePixel = 0 }, Main, 8)

local Tabs = {}
local function SelectTab(name)
  for k, d in pairs(Tabs) do
    local sel = (k == name)
    d.Page.Visible = sel
    d.Btn.BackgroundColor3 = sel and Color3.fromRGB(0, 185, 105) or Color3.fromRGB(34, 37, 48)
    d.Btn.TextColor3 = sel and Color3.fromRGB(15, 18, 22) or Color3.fromRGB(220, 224, 232)
  end
end

local function AddTab(name, ord)
  local btn = New("TextButton", { Size = UDim2.new(1, 0, 0, 32), LayoutOrder = ord, BackgroundColor3 = Color3.fromRGB(34, 37, 48), Text = name, TextColor3 = Color3.fromRGB(220, 224, 232), Font = Enum.Font.GothamSemibold, TextSize = 13 }, Side, 6)
  local page = New("ScrollingFrame", { Size = UDim2.new(1, -16, 1, -16), Position = UDim2.new(0, 8, 0, 8), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false }, Content)
  New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, page)
  New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 8) }, page)
  Tabs[name] = { Btn = btn, Page = page }
  Track(btn.MouseButton1Click:Connect(function() SelectTab(name) end))
  return page
end

local function StyleToggle(btn, on)
  btn.BackgroundColor3 = on and Color3.fromRGB(0, 185, 105) or Color3.fromRGB(52, 56, 70)
  btn.TextColor3 = on and Color3.fromRGB(15, 18, 22) or Color3.fromRGB(210, 214, 224)
  btn.Text = on and "ON" or "OFF"
end

local function AddToggle(par, txt, def, cb)
  local st = def
  local row = New("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromRGB(32, 35, 45), BorderSizePixel = 0 }, par, 6)
  New("TextLabel", { Size = UDim2.new(1, -76, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1, Text = txt, TextColor3 = Color3.fromRGB(235, 238, 245), Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }, row)
  local b = New("TextButton", { Size = UDim2.new(0, 52, 0, 24), Position = UDim2.new(1, -62, 0.5, -12), Font = Enum.Font.GothamBold, TextSize = 12 }, row, 6)
  StyleToggle(b, st)
  Track(b.MouseButton1Click:Connect(function() st = not st StyleToggle(b, st) cb(st) end))
  return row
end

local function StyleCheckbox(box, st, on)
  box.BackgroundColor3 = on and Color3.fromRGB(0, 185, 105) or Color3.fromRGB(45, 48, 60)
  box.TextColor3 = Color3.fromRGB(15, 18, 22)
  box.Text = on and "✓" or ""
  if st then
    st.Color = on and Color3.fromRGB(0, 185, 105) or Color3.fromRGB(70, 75, 92)
  end
end

local function AddRoleIgnoreGroup(par, title, items)
  local card = New("Frame", { Size = UDim2.new(1, 0, 0, 34 + #items * 30), BackgroundColor3 = Color3.fromRGB(32, 35, 45), BorderSizePixel = 0 }, par, 6)
  New("TextLabel", { Size = UDim2.new(1, -24, 0, 24), Position = UDim2.new(0, 12, 0, 4), BackgroundTransparency = 1, Text = title, TextColor3 = Color3.fromRGB(235, 238, 245), Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }, card)
  for idx, item in ipairs(items) do
    local st = item.def
    local y = 28 + (idx - 1) * 30
    local rowBtn = New("TextButton", { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0, 8, 0, y), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, card)
    local box = New("TextLabel", { Size = UDim2.new(0, 20, 0, 20), Position = UDim2.new(0, 4, 0.5, -10), BackgroundColor3 = Color3.fromRGB(45, 48, 60), Font = Enum.Font.GothamBold, TextSize = 14, Text = "" }, rowBtn, 5)
    local stroke = New("UIStroke", { Thickness = 1.2, Color = Color3.fromRGB(70, 75, 92) }, box)
    New("TextLabel", { Size = UDim2.new(1, -34, 1, 0), Position = UDim2.new(0, 32, 0, 0), BackgroundTransparency = 1, Text = item.label, TextColor3 = item.color or Color3.fromRGB(225, 228, 236), Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }, rowBtn)
    StyleCheckbox(box, stroke, st)
    Track(rowBtn.MouseButton1Click:Connect(function()
      st = not st
      StyleCheckbox(box, stroke, st)
      item.cb(st)
    end))
  end
  return card
end

local function AddSlider(par, txt, mn, mx, defVal, defOn, onT, onV)
  local en, val, sl = defOn, math.clamp(math.floor(defVal + 0.5), mn, mx), false
  local card = New("Frame", { Size = UDim2.new(1, 0, 0, 68), BackgroundColor3 = Color3.fromRGB(32, 35, 45), BorderSizePixel = 0 }, par, 6)
  New("TextLabel", { Size = UDim2.new(1, -120, 0, 28), Position = UDim2.new(0, 12, 0, 4), BackgroundTransparency = 1, Text = txt, TextColor3 = Color3.fromRGB(235, 238, 245), Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }, card)
  local vl = New("TextLabel", { Size = UDim2.new(0, 42, 0, 28), Position = UDim2.new(1, -110, 0, 4), BackgroundTransparency = 1, Text = tostring(val), TextColor3 = Color3.fromRGB(0, 255, 140), Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right }, card)
  local tb = New("TextButton", { Size = UDim2.new(0, 52, 0, 22), Position = UDim2.new(1, -62, 0, 7), Font = Enum.Font.GothamBold, TextSize = 12 }, card, 6)
  local tr = New("Frame", { Size = UDim2.new(1, -24, 0, 10), Position = UDim2.new(0, 12, 0, 44), BackgroundColor3 = Color3.fromRGB(48, 52, 66), BorderSizePixel = 0 }, card, 8)
  local fl = New("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(0, 185, 105), BorderSizePixel = 0 }, tr, 8)
  local kn = New("Frame", { Size = UDim2.new(0, 16, 0, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = Color3.fromRGB(240, 244, 248), BorderSizePixel = 0 }, tr, 8)
  local hit = New("TextButton", { Size = UDim2.new(1, 8, 0, 24), Position = UDim2.new(0, -4, 0.5, -12), BackgroundTransparency = 1, Text = "" }, tr)
  local function SetEn(s) if en ~= s then en = s StyleToggle(tb, en) onT(en) end end
  local function SetVal(v, usr)
    val = math.clamp(math.floor(v + 0.5), mn, mx)
    local a = (val - mn) / (mx - mn)
    fl.Size, kn.Position, vl.Text = UDim2.new(a, 0, 1, 0), UDim2.new(a, 0, 0.5, 0), tostring(val)
    if usr and not en then SetEn(true) end
    onV(val)
  end
  local function UpdX(x)
    if tr.AbsoluteSize.X > 0 then SetVal(mn + math.clamp((x - tr.AbsolutePosition.X) / tr.AbsoluteSize.X, 0, 1) * (mx - mn), true) end
  end
  StyleToggle(tb, en) SetVal(val, false)
  Track(tb.MouseButton1Click:Connect(function() SetEn(not en) end))
  Track(hit.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then sl = true UpdX(i.Position.X) end end))
  Track(UIS.InputChanged:Connect(function(i) if sl and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then UpdX(i.Position.X) end end))
  Track(UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then sl = false end end))
end

local PalColors = {
  Color3.fromRGB(255, 45, 45), Color3.fromRGB(255, 140, 0), Color3.fromRGB(255, 225, 0),
  Color3.fromRGB(60, 230, 80), Color3.fromRGB(0, 230, 210), Color3.fromRGB(45, 130, 255),
  Color3.fromRGB(150, 70, 255), Color3.fromRGB(255, 70, 180), Color3.fromRGB(255, 255, 255),
  Color3.fromRGB(160, 165, 175), Color3.fromRGB(25, 25, 30),
}

local function AddPalette(par, txt, defCol, defOn, defRgb, onT, onCol, onRgb)
  local en, sel, rgb = defOn, defCol, defRgb
  local card = New("Frame", { Size = UDim2.new(1, 0, 0, 104), BackgroundColor3 = Color3.fromRGB(32, 35, 45), BorderSizePixel = 0 }, par, 6)
  New("TextLabel", { Size = UDim2.new(1, -110, 0, 28), Position = UDim2.new(0, 12, 0, 5), BackgroundTransparency = 1, Text = txt, TextColor3 = Color3.fromRGB(235, 238, 245), Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }, card)
  local prev = New("Frame", { Size = UDim2.new(0, 22, 0, 22), Position = UDim2.new(1, -92, 0, 8), BackgroundColor3 = sel, BorderSizePixel = 0 }, card, 5)
  New("UIStroke", { Color = Color3.fromRGB(220, 224, 232), Thickness = 1 }, prev)
  local tb = New("TextButton", { Size = UDim2.new(0, 52, 0, 22), Position = UDim2.new(1, -62, 0, 8), Font = Enum.Font.GothamBold, TextSize = 12 }, card, 6)
  local cont = New("Frame", { Size = UDim2.new(1, -24, 0, 56), Position = UDim2.new(0, 12, 0, 40), BackgroundTransparency = 1 }, card)
  New("UIGridLayout", { CellSize = UDim2.new(0, 34, 0, 24), CellPadding = UDim2.new(0, 6, 0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, cont)

  local sw, rgbSt = {}, nil
  local function SetEn(s) if en ~= s then en = s StyleToggle(tb, en) onT(en) end end
  local function RefreshSw()
    if not rgb then prev.BackgroundColor3 = sel end
    for _, it in ipairs(sw) do
      local act = (not rgb) and (it.col == sel)
      it.st.Thickness = act and 2 or 1
      it.st.Color = act and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(55, 60, 75)
    end
    if rgbSt then
      rgbSt.Thickness = rgb and 2 or 1
      rgbSt.Color = rgb and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(55, 60, 75)
    end
  end

  for i, col in ipairs(PalColors) do
    local b = New("TextButton", { LayoutOrder = i, BackgroundColor3 = col, Text = "", AutoButtonColor = false }, cont, 5)
    local st = New("UIStroke", { Thickness = 1, Color = Color3.fromRGB(55, 60, 75) }, b)
    table.insert(sw, { col = col, st = st })
    Track(b.MouseButton1Click:Connect(function() rgb, sel = false, col RefreshSw() SetEn(true) onCol(col) end))
  end

  local rb = New("TextButton", { LayoutOrder = 12, BackgroundColor3 = Color3.fromRGB(255, 255, 255), Text = "RGB", TextColor3 = Color3.fromRGB(15, 18, 22), Font = Enum.Font.GothamBold, TextSize = 10, AutoButtonColor = false }, cont, 5)
  New("UIGradient", { Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 60)), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 180, 0)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(60, 235, 110)), ColorSequenceKeypoint.new(0.75, Color3.fromRGB(60, 150, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 70, 255)),
  }) }, rb)
  rgbSt = New("UIStroke", { Thickness = 1, Color = Color3.fromRGB(55, 60, 75) }, rb)
  Track(rb.MouseButton1Click:Connect(function() rgb = true RefreshSw() SetEn(true) onRgb() end))
  StyleToggle(tb, en) RefreshSw()
  Track(tb.MouseButton1Click:Connect(function() SetEn(not en) end))
  return { SetPreview = function(c) prev.BackgroundColor3 = c end }
end

local function AddNotice(par, txt)
  New("TextLabel", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = txt, TextColor3 = Color3.fromRGB(145, 150, 165), Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true }, par)
end

local CombatPage = AddTab("Комбат", 1)
local CharPage = AddTab("Персонаж", 2)
local VisPage = AddTab("Визуал", 3)
local TpPage = AddTab("Телепорт", 4)

local silentIgnoreCard
AddSlider(CombatPage, "Сайлент аим", 40, 350, Cfg.SilentFov, Cfg.SilentAimEnabled,
  function(e)
    Cfg.SilentAimEnabled = e
    if silentIgnoreCard then
      silentIgnoreCard.Visible = e
    end
    if e then
      InstallSilentHooks()
    else
      ClearSilentCache()
      HideSilentCircle()
    end
  end,
  function(v) Cfg.SilentFov = v end)

silentIgnoreCard = AddRoleIgnoreGroup(CombatPage, "Не реагировать:", {
  { label = "Полицейские", color = Cfg.RoleColors.Guard, def = Cfg.SilentIgnoreGuard, cb = function(e) Cfg.SilentIgnoreGuard = e end },
  { label = "Заключённые", color = Cfg.RoleColors.Inmate, def = Cfg.SilentIgnoreInmate, cb = function(e) Cfg.SilentIgnoreInmate = e end },
  { label = "Мафия", color = Cfg.RoleColors.Criminal, def = Cfg.SilentIgnoreCriminal, cb = function(e) Cfg.SilentIgnoreCriminal = e end },
})
silentIgnoreCard.Visible = Cfg.SilentAimEnabled

AddToggle(CombatPage, "Целиться в голову", Cfg.SilentAimHead, function(e) Cfg.SilentAimHead = e end)

if not HasHook then
  AddNotice(CombatPage, "Инжектор не поддерживает hookmetamethod — перехват пуль недоступен.")
end

AddSlider(CharPage, "Скорость", 1, 100, Cfg.SpeedLevel, Cfg.SpeedEnabled,
  function(e) Cfg.SpeedEnabled = e local h = GetHum() if e then CapDefs(h) ApplyStats() else RestSpeed(h) end end,
  function(v) Cfg.SpeedLevel = v if Cfg.SpeedEnabled then ApplyStats() end end)

AddSlider(CharPage, "Прыжок", 1, 100, Cfg.JumpLevel, Cfg.JumpEnabled,
  function(e) Cfg.JumpEnabled = e local h = GetHum() if e then CapDefs(h) ApplyStats() else RestJump(h) end end,
  function(v) Cfg.JumpLevel = v if Cfg.JumpEnabled then ApplyStats() end end)

AddToggle(CharPage, "Крутилка", Cfg.SpinEnabled, function(e)
  Cfg.SpinEnabled = e
  local h = GetHum()
  if e then CapDefs(h) ApplyStats() else RestRot(h) end
end)

AddToggle(CharPage, "Бхоп", Cfg.BhopEnabled, function(e) Cfg.BhopEnabled = e end)

if HasDrawing then
  local tracerRolesCard
  AddToggle(VisPage, "Линии", Cfg.TracersEnabled, function(e)
    Cfg.TracersEnabled = e
    if tracerRolesCard then
      tracerRolesCard.Visible = e
    end
    if not e then HideTracers() end
  end)
  tracerRolesCard = AddRoleIgnoreGroup(VisPage, "К кому проводить линии:", {
    { label = "Полицейские", color = Cfg.RoleColors.Guard, def = Cfg.TracerGuard, cb = function(e) Cfg.TracerGuard = e end },
    { label = "Заключённые", color = Cfg.RoleColors.Inmate, def = Cfg.TracerInmate, cb = function(e) Cfg.TracerInmate = e end },
    { label = "Мафия", color = Cfg.RoleColors.Criminal, def = Cfg.TracerCriminal, cb = function(e) Cfg.TracerCriminal = e end },
  })
  tracerRolesCard.Visible = Cfg.TracersEnabled
else
  AddNotice(VisPage, "Инжектор не поддерживает Drawing API.")
end

S.wpUI = AddPalette(VisPage, "Цвет оружия", Cfg.WeaponColor, Cfg.WeaponColorEnabled, Cfg.WeaponRainbow,
  function(e) Cfg.WeaponColorEnabled = e if e then ApplyWeapons() else RestoreWeapons() end end,
  function(c) Cfg.WeaponRainbow, Cfg.WeaponColor = false, c if Cfg.WeaponColorEnabled then ApplyWeapons() end end,
  function() Cfg.WeaponRainbow = true end)

S.shUI = AddPalette(VisPage, "Цвет выстрелов", Cfg.ShotColor, Cfg.ShotColorEnabled, Cfg.ShotRainbow,
  function(e) Cfg.ShotColorEnabled = e if e then ApplyAllToolShots() else RestoreShots() end end,
  function(c) Cfg.ShotRainbow, Cfg.ShotColor = false, c if Cfg.ShotColorEnabled then ApplyAllToolShots() end end,
  function() Cfg.ShotRainbow = true end)

S.hatUI = AddPalette(VisPage, "Шляпа самурая", Cfg.SamuraiHatColor, Cfg.SamuraiHatEnabled, Cfg.SamuraiHatRainbow,
  function(e) Cfg.SamuraiHatEnabled = e if e then CreateHat() else RemoveHat() end end,
  function(c) Cfg.SamuraiHatRainbow, Cfg.SamuraiHatColor = false, c if Cfg.SamuraiHatEnabled then if not S.hat or not S.hat.Parent then CreateHat() else ApplyHatColor() end end end,
  function() Cfg.SamuraiHatRainbow = true if Cfg.SamuraiHatEnabled and (not S.hat or not S.hat.Parent) then CreateHat() end end)

local backBtn = New("TextButton", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Color3.fromRGB(42, 46, 58), Text = "Назад", TextColor3 = Color3.fromRGB(235, 238, 245), Font = Enum.Font.GothamBold, TextSize = 12 }, TpPage, 6)
Track(backBtn.MouseButton1Click:Connect(function()
  if S.lastOrigin then TeleportCF(S.lastOrigin) end
end))

for _, loc in ipairs(Locations) do
  local tpB = New("TextButton", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Color3.fromRGB(32, 35, 45), Text = loc.label, TextColor3 = Color3.fromRGB(235, 238, 245), Font = Enum.Font.GothamMedium, TextSize = 12 }, TpPage, 6)
  S.tpBtns[loc.id] = tpB
  Track(tpB.MouseButton1Click:Connect(function()
    local cf = S.resolved[loc.id]
    if not cf then pcall(ScanLocations) cf = S.resolved[loc.id] end
    if cf then TeleportCF(cf) end
  end))
end

SelectTab("Визуал")

Track(UIS.InputBegan:Connect(function(i, gp) if not gp and i.KeyCode == Cfg.ToggleKey then ToggleMenu() end end))

local function Cleanup()
  if S.unloaded then return end
  S.unloaded = true
  Cfg.SilentAimEnabled = false
  Cfg.TracersEnabled, Cfg.WeaponColorEnabled, Cfg.WeaponRainbow = false, false, false
  Cfg.ShotColorEnabled, Cfg.ShotRainbow, Cfg.SamuraiHatEnabled, Cfg.SamuraiHatRainbow = false, false, false, false
  Cfg.SpeedEnabled, Cfg.JumpEnabled, Cfg.SpinEnabled, Cfg.BhopEnabled = false, false, false, false
  ClearSilentCache()
  UninstallSilentHooks()
  RemoveSilentCircle()
  ClearConns(S.humConns) ClearConns(S.wpConns) ClearConns(S.actConns) ClearConns(S.conns)
  local h = GetHum()
  RestSpeed(h) RestJump(h) RestRot(h) RestoreWeapons() RestoreShots() RemoveHat()
  for p in pairs(S.tracers) do DelTracer(p) end
  table.clear(S.resolved) table.clear(S.tpBtns)
  S.lastOrigin, S.tpBusy = nil, false
  pcall(function() ScreenGui:Destroy() end)
end

if getgenv then getgenv().REBASE_HUB_CLEANUP = Cleanup end
task.defer(function() pcall(ScanLocations) end)
