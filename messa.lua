local P,RS,UIS,TS,CG,Tm,Http=game:GetService("Players"),game:GetService("RunService"),game:GetService("UserInputService"),game:GetService("TweenService"),game:GetService("CoreGui"),game:GetService("Teams"),game:GetService("HttpService")
local LP=P.LocalPlayer
while not LP do task.wait() LP=P.LocalPlayer end
if getgenv and getgenv().REBASE_HUB_CLEANUP then pcall(getgenv().REBASE_HUB_CLEANUP) end

local Cfg={
  SilentAim=false,SilentFov=130,SilentHideFov=false,SilentIgnoreGuard=false,SilentIgnoreInmate=false,SilentIgnoreCriminal=false,SilentAimHead=false,
  Tracers=false,TracerGuard=false,TracerInmate=false,TracerCriminal=false,
  Roles={Inmate=Color3.fromRGB(255,140,0),Guard=Color3.fromRGB(45,130,255),Criminal=Color3.fromRGB(255,45,45)},
  WeaponColOn=false,WeaponCol=Color3.fromRGB(255,45,45),WeaponRGB=false,
  ShotColOn=false,ShotCol=Color3.fromRGB(255,45,45),ShotRGB=false,
  HatOn=false,HatCol=Color3.fromRGB(0,230,210),HatRGB=false,
  HideBody=false,HideHead=false,HideTorso=false,HideLArm=false,HideRArm=false,HideLLeg=false,HideRLeg=false,
  SpeedOn=false,Speed=16,JumpOn=false,Jump=25,FlyOn=false,Fly=25,SpinOn=false,BhopOn=false,NoClipOn=false,
}
local Locs={
  {id="criminal_base",l="База мафии",m="interior",tk={"criminal","mafia"},nk={"criminals spawn","criminal base","criminal_base","crimbase","warehouse"},gk={"ak-47","ak47"}},
  {id="guard_base",l="База полиции",m="interior",tk={"guard","police"},nk={"prison_guard_outpost","guard room","guard_room","guardroom","police"}},
  {id="cafeteria",l="Столовая",m="interior",nk={"prison_cafeteria","cafeteria","dining","kitchen","canteen"}},
  {id="yard",l="Прогулочная зона",m="surface",nk={"prison_yard","yard","courtyard","basketball","bleachers"}},
  {id="cellblock",l="Блок камер",m="interior",tk={"inmate","prisoner"},nk={"prison_cellblock","cellblock","cell_block","cells"}},
  {id="nexus",l="Центр",m="interior",nk={"prison_nexus","nexus","lobby","hallway"}},
  {id="roof",l="Крыша тюрьмы",m="roof",nk={"prison_cellblock","prison_cafeteria","prison_building","roof"}},
  {id="guard_tower",l="Вышка охраны",m="roof",nk={"guard_tower","guardtower","watchtower","tower"}},
}
local BMap={
  HideHead={"Head"},HideTorso={"Torso","UpperTorso","LowerTorso"},
  HideLArm={"Left Arm","LeftUpperArm","LeftLowerArm","LeftHand"},HideRArm={"Right Arm","RightUpperArm","RightLowerArm","RightHand"},
  HideLLeg={"Left Leg","LeftUpperLeg","LeftLowerLeg","LeftFoot"},HideRLeg={"Right Leg","RightUpperLeg","RightLowerLeg","RightFoot"},
}
local S={
  conns={},hConns={},wConns={},sConns={},shConns={},sync={},tracers={},defs={},ncP={},ncW={},cParts={},bObjs={},wP={},wM={},wD={},shO={},
  res={},tpB={},plB={},cfB={},lastShot=0,lastBhop=0,lastRGB=0,lastNC=0,firing=false,mDown=false,unloaded=false,sHooked=false,inHook=false,tpBusy=false,
}
local HasDraw=(typeof(Drawing)=="table" or typeof(Drawing)=="userdata") and typeof(Drawing.new)=="function"
local HasHook=typeof(hookmetamethod)=="function" and typeof(getnamecallmethod)=="function" and typeof(checkcaller)=="function"
local HasCS=typeof(getcallingscript)=="function"
local HasFS=typeof(writefile)=="function" and typeof(readfile)=="function" and typeof(listfiles)=="function" and typeof(isfile)=="function"
local Wrap=typeof(newcclosure)=="function" and newcclosure or function(f) return f end
local CfgDir="AuriScript_Configs"
local ncRP,ncOP=RaycastParams.new(),OverlapParams.new()
ncRP.FilterType,ncOP.FilterType=Enum.RaycastFilterType.Exclude,Enum.RaycastFilterType.Exclude
local F={}

function F.Track(c) table.insert(S.conns,c) return c end
function F.Clr(l) for _,c in ipairs(l) do pcall(function() c:Disconnect() end) end table.clear(l) end
do local ok,m=pcall(function() return LP:GetMouse() end) if ok then S.mouse=m end local ps=LP:FindFirstChild("PlayerScripts") S.camMod=ps and ps:FindFirstChild("PlayerModule") end

function F.GuiPar()
  if typeof(gethui)=="function" then local ok,r=pcall(gethui) if ok and r then return r end end
  if pcall(function() return CG.Name end) then return CG end
  return LP:WaitForChild("PlayerGui")
end
function F.Hum(c) c=c or LP.Character return c and c:FindFirstChildOfClass("Humanoid") end
function F.Root(c) c=c or LP.Character return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso")) end
function F.Tool() local c=LP.Character return c and c:FindFirstChildOfClass("Tool") end
function F.EachTool(fn) for _,ct in ipairs({LP.Character,LP:FindFirstChildOfClass("Backpack")}) do if ct then for _,ch in ipairs(ct:GetChildren()) do if ch:IsA("Tool") then fn(ch) end end end end end
function F.Seated(h) return h and (h.Sit or h.SeatPart~=nil or h:GetState()==Enum.HumanoidStateType.Seated) or false end
function F.VPos(p) return typeof(p)=="Vector3" and p==p and p.Magnitude<1e5 end
function F.InChar(o) local m=o:FindFirstAncestorOfClass("Model") return m~=nil and P:GetPlayerFromCharacter(m)~=nil end

function F.Role(p)
  if not p or p.Neutral then return nil end
  local tm=p.Team
  if tm then
    local n=tm.Name:lower()
    if n=="neutral" then return nil end
    if n:find("guard",1,true) or n:find("police",1,true) or n:find("cop",1,true) then return "Guard" end
    if n:find("inmate",1,true) or n:find("prisoner",1,true) then return "Inmate" end
    if n:find("criminal",1,true) or n:find("mafia",1,true) then return "Criminal" end
  end
  local tc=p.TeamColor and p.TeamColor.Name
  if tc=="Bright blue" or tc=="Navy blue" or tc=="Deep blue" then return "Guard" end
  if tc=="Bright orange" or tc=="Neon orange" then return "Inmate" end
  if tc=="Crimson" or tc=="Bright red" or tc=="Really red" then return "Criminal" end
end
function F.SIgn(p) local r=F.Role(p) return (r=="Guard" and Cfg.SilentIgnoreGuard) or (r=="Inmate" and Cfg.SilentIgnoreInmate) or (r=="Criminal" and Cfg.SilentIgnoreCriminal) or false end
function F.TCol(p)
  if not p or p.Parent~=P then return nil end
  local r=F.Role(p)
  if (r=="Guard" and Cfg.TracerGuard) or (r=="Inmate" and Cfg.TracerInmate) or (r=="Criminal" and Cfg.TracerCriminal) then return Cfg.Roles[r] end
  return nil
end

function F.RemHat()
  if S.hat then pcall(function() S.hat:Destroy() end) S.hat=nil end
  local old=LP.Character and LP.Character:FindFirstChild("REBASE_SamuraiHat")
  if old then pcall(function() old:Destroy() end) end
end
function F.HatCol() if S.hat and S.hat.Parent then for _,o in ipairs(S.hat:GetChildren()) do if o:IsA("BasePart") then o.Color=Cfg.HatCol end end end end
function F.MkHat()
  F.RemHat() if S.unloaded or not Cfg.HatOn then return end
  local ch=LP.Character local hd=ch and ch:FindFirstChild("Head") if not hd or not hd:IsA("BasePart") then return end
  local m=Instance.new("Model") m.Name="REBASE_SamuraiHat" m.Parent=ch
  for i,l in ipairs({{0.12,3.5,0.52},{0.14,2.8,0.64},{0.15,2.1,0.77},{0.15,1.4,0.9},{0.14,0.7,1.03},{0.12,0.28,1.14}}) do
    local p=Instance.new("Part") p.Name="K"..i p.Shape=Enum.PartType.Cylinder p.Material=Enum.Material.SmoothPlastic p.Color=Cfg.HatCol p.Transparency=0.35
    p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow,p.Anchored,p.Massless=false,false,false,false,false,true
    p.Size=Vector3.new(l[1],l[2],l[2]) p.CFrame=hd.CFrame*CFrame.new(0,l[3],0)*CFrame.Angles(0,0,math.rad(90)) p.Parent=m
    local w=Instance.new("WeldConstraint") w.Part0,w.Part1,w.Parent=hd,p,p
  end
  S.hat=m
end

function F.HideO(o) if S.bObjs[o]==nil then S.bObjs[o]=o.Transparency end o.Transparency=1 end
function F.RestBody() for o,tr in pairs(S.bObjs) do if o and o.Parent then pcall(function() o.Transparency=tr end) end end table.clear(S.bObjs) end
function F.RefBody()
  F.RestBody() if S.unloaded or not Cfg.HideBody then return end
  local ch=LP.Character if not ch then return end
  for k,ns in pairs(BMap) do if Cfg[k] then for _,nm in ipairs(ns) do local pt=ch:FindFirstChild(nm) if pt and pt:IsA("BasePart") then F.HideO(pt) for _,o in ipairs(pt:GetDescendants()) do if o:IsA("Decal") or o:IsA("Texture") or o:IsA("BasePart") then F.HideO(o) end end end end end end
  if Cfg.HideHead then
    for _,acc in ipairs(ch:GetChildren()) do
      if acc:IsA("Accessory") then
        local hd=acc:FindFirstChild("Handle") local ok=false
        if hd then for _,c in ipairs(hd:GetChildren()) do if (c:IsA("Attachment") and (c.Name:find("Head",1,true) or c.Name:find("Hat",1,true) or c.Name:find("Hair",1,true) or c.Name:find("Face",1,true))) or ((c:IsA("Weld") or c:IsA("WeldConstraint")) and ((c.Part0 and c.Part0.Name=="Head") or (c.Part1 and c.Part1.Name=="Head"))) then ok=true break end end end
        if ok then for _,o in ipairs(acc:GetDescendants()) do if o:IsA("BasePart") or o:IsA("Decal") or o:IsA("Texture") then F.HideO(o) end end end
      end
    end
  end
end

function F.Muzzle(t)
  if not t then return nil end
  local m=t:FindFirstChild("Muzzle") or t:FindFirstChild("FirePart") or t:FindFirstChild("Handle")
  if m and m:IsA("BasePart") then return m end
  m=t:FindFirstChild("Muzzle",true) or t:FindFirstChild("FirePart",true)
  return (m and m:IsA("BasePart")) and m or nil
end
function F.ShotOrig(p)
  local ch=p and p.Character if not ch then return nil end
  if p==LP then
    local t=ch:FindFirstChildOfClass("Tool")
    if t~=S.cTool then S.cTool,S.cMuz=t,F.Muzzle(t) end
    if S.cMuz and S.cMuz.Parent then return S.cMuz.Position end
  else
    local t=ch:FindFirstChildOfClass("Tool")
    local mz=F.Muzzle(t) if mz then return mz.Position end
  end
  local r=ch:FindFirstChild("Head") or F.Root(ch) return r and r.Position
end
function F.EnsCirc()
  if S.sCirc or S.sRing then return end
  if HasDraw then
    local ok,c=pcall(function() local o=Drawing.new("Circle") o.Visible,o.Color,o.Thickness,o.NumSides,o.Filled,o.Transparency,o.Radius=false,Color3.new(1,1,1),1.5,32,false,1,Cfg.SilentFov return o end)
    if ok and c then S.sCirc=c return end
  end
  local g=Instance.new("ScreenGui") g.Name="REBASE_SilentFOV" g.IgnoreGuiInset=true g.ResetOnSpawn=false g.DisplayOrder=999 g.Parent=F.GuiPar()
  local f=Instance.new("Frame") f.AnchorPoint=Vector2.new(0.5,0.5) f.BackgroundTransparency=1 f.BorderSizePixel=0 f.Visible=false f.Parent=g
  Instance.new("UICorner",f).CornerRadius=UDim.new(1,0)
  local st=Instance.new("UIStroke",f) st.Color=Color3.new(1,1,1) st.Thickness=1.5
  S.sGui,S.sRing=g,f
end
function F.HideCirc() if S.sCirc then pcall(function() S.sCirc.Visible=false end) end if S.sRing then S.sRing.Visible=false end end
function F.RemCirc() if S.sCirc then pcall(function() S.sCirc.Visible=false S.sCirc:Remove() end) S.sCirc=nil end if S.sGui then pcall(function() S.sGui:Destroy() end) S.sGui,S.sRing=nil,nil end end
function F.ClrSilent() S.sT,S.sP,S.hasT,S.cPos,S.mPos,S.rPos=nil,nil,false,nil,nil,nil end

function F.UpdSilent(cam)
  if S.unloaded or not Cfg.SilentAim or not cam then F.ClrSilent() F.HideCirc() return end
  local okD,dn=pcall(function() return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) end) S.mDown=okD and dn or false
  local ctr,rad=cam.ViewportSize*0.5,Cfg.SilentFov
  if Cfg.SilentHideFov then
    F.HideCirc()
  else
    F.EnsCirc()
    if S.sCirc then S.sCirc.Position,S.sCirc.Radius,S.sCirc.Visible=ctr,rad,true
    elseif S.sRing then S.sRing.Position,S.sRing.Size,S.sRing.Visible=UDim2.fromOffset(ctr.X,ctr.Y),UDim2.fromOffset(rad*2,rad*2),true end
  end
  local r=F.Root() S.hasT,S.cPos,S.mPos,S.rPos=F.Tool()~=nil,cam.CFrame.Position,F.ShotOrig(LP),r and r.Position
  if not S.hasT then S.sT,S.sP=nil,nil return end
  local bp,bpos,bd=nil,nil,rad
  for _,p in ipairs(P:GetPlayers()) do
    if p~=LP and not F.SIgn(p) then
      local ch=p.Character local h=F.Hum(ch)
      if ch and h and h.Health>0 then
        local pt=Cfg.SilentAimHead and (ch:FindFirstChild("Head") or F.Root(ch)) or (F.Root(ch) or ch:FindFirstChild("Head"))
        if pt and pt:IsA("BasePart") and F.VPos(pt.Position) then
          local sp,on=cam:WorldToViewportPoint(pt.Position)
          if on and sp.Z>0 then local d=(Vector2.new(sp.X,sp.Y)-ctr).Magnitude if d<=bd then bd,bp,bpos=d,pt,pt.Position end end
        end
      end
    end
  end
  S.sT,S.sP=bp,bpos
end

local CamScr={CameraModule=1,Poppercam=1,BaseCamera=1,ControlModule=1,ZoomController=1,Invisicam=1}
function F.IsCam()
  if not HasCS then return false end
  local ok,scr=pcall(getcallingscript) if not ok or not scr then return false end
  if CamScr[scr.Name] then return true end
  local cm=S.camMod if cm then local c=scr.Parent for _=1,5 do if not c then break end if c==cm then return true end c=c.Parent end end
  return false
end
function F.SAct()
  if not S.hasT or not S.sP or not S.sT or not S.sT.Parent then return nil end
  if not (S.firing or S.mDown or os.clock()-S.lastShot<=0.35) then return nil end
  return S.sP,S.sT
end
function F.SDir(o,d,tp)
  if not ((S.mPos and (o-S.mPos).Magnitude<=18) or (S.cPos and (o-S.cPos).Magnitude<=25) or (S.rPos and (o-S.rPos).Magnitude<=18)) then return nil end
  local l=d.Magnitude if l<2 or (l<12 and l>0.001 and (d.Y/l)<-0.98) then return nil end
  S.inHook=true local blk=F.IsCam() S.inHook=false if blk then return nil end
  local to=tp-o return to.Magnitude>0.01 and (to.Unit*math.max(l,to.Magnitude+5)) or nil
end
function F.HookSilent()
  if not HasHook or S.sHooked or S.unloaded then return S.sHooked end
  local o1=pcall(function()
    local old old=hookmetamethod(game,"__namecall",Wrap(function(self,...)
      if checkcaller() or S.unloaded or not Cfg.SilentAim or S.inHook then return old(self,...) end
      local tp=F.SAct() if not tp then return old(self,...) end
      local m=getnamecallmethod()
      if self==workspace then
        if m=="Raycast" then
          local o,d,pr=... if typeof(o)=="Vector3" and typeof(d)=="Vector3" then local nd=F.SDir(o,d,tp) if nd then return select("#",...)>=3 and old(self,o,nd,pr) or old(self,o,nd) end end
        elseif m=="FindPartOnRay" or m=="FindPartOnRayWithIgnoreList" or m=="FindPartOnRayWithWhitelist" then
          local ray=... if typeof(ray)=="Ray" then local nd=F.SDir(ray.Origin,ray.Direction,tp) if nd then local nr=Ray.new(ray.Origin,nd) local ac=select("#",...) if ac<=1 then return old(self,nr) end local rs={select(2,...)} return old(self,nr,table.unpack(rs,1,ac-1)) end end
        end
      elseif S.curCam and self==S.curCam and (m=="ViewportPointToRay" or m=="ScreenPointToRay") and S.cPos then
        S.inHook=true local blk=F.IsCam() S.inHook=false
        if not blk then local to=tp-S.cPos if to.Magnitude>0.01 then return Ray.new(S.cPos,to.Unit) end end
      end
      return old(self,...)
    end)) S.oldNC=old
  end)
  local o2=pcall(function()
    local old old=hookmetamethod(game,"__index",Wrap(function(self,k)
      if checkcaller() or S.unloaded or not Cfg.SilentAim or S.inHook then return old(self,k) end
      if S.mouse and self==S.mouse and (k=="Hit" or k=="Target" or k=="UnitRay") then
        local tp,tpt=F.SAct()
        if tp then
          S.inHook=true local blk=F.IsCam() S.inHook=false
          if not blk then
            if k=="Hit" then return CFrame.new(tp) end
            if k=="Target" then return tpt end
            if k=="UnitRay" and S.cPos then local d=tp-S.cPos if d.Magnitude>0.01 then return Ray.new(S.cPos,d.Unit) end end
          end
        end
      end
      return old(self,k)
    end)) S.oldIdx=old
  end)
  S.sHooked=o1 or o2 return S.sHooked
end
function F.UnhookSilent()
  if not S.sHooked then return end S.sHooked=false
  if S.oldNC then pcall(hookmetamethod,game,"__namecall",S.oldNC) S.oldNC=nil end
  if S.oldIdx then pcall(hookmetamethod,game,"__index",S.oldIdx) S.oldIdx=nil end
end

function F.ColShot(o,col,sv)
  if not o or not o.Parent then return end
  if o:IsA("BasePart") then
    if sv and not S.shO[o] then S.shO[o]={C=o.Color,B=o.BrickColor} end
    o.BrickColor,o.Color=BrickColor.new(col),col
    local vc=Vector3.new(col.R,col.G,col.B)
    for _,ch in ipairs(o:GetChildren()) do if ch:IsA("SpecialMesh") then pcall(function() ch.VertexColor=vc end) end end
  elseif o:IsA("Beam") or o:IsA("Trail") or o:IsA("ParticleEmitter") then
    if sv and not S.shO[o] then S.shO[o]={C=o.Color} end o.Color=ColorSequence.new(col)
  elseif o:IsA("Light") then
    if sv and not S.shO[o] then S.shO[o]={C=o.Color} end o.Color=col
  end
end
function F.ColToolShots(t) for _,o in ipairs(t:GetDescendants()) do if o:IsA("Beam") or o:IsA("Trail") or o:IsA("ParticleEmitter") or o:IsA("Light") then F.ColShot(o,Cfg.ShotCol,true) end end end
function F.UpdShotCol()
  local col=Cfg.ShotCol
  for o in pairs(S.shO) do if o and o.Parent then F.ColShot(o,col,false) else S.shO[o]=nil end end
end
function F.LockShot(o)
  if #S.sConns>60 then for i=#S.sConns,1,-1 do if not S.sConns[i].Connected then table.remove(S.sConns,i) end end end
  local b=false
  local function E() if b or S.unloaded or not Cfg.ShotColOn or not o.Parent then return end b=true F.ColShot(o,Cfg.ShotCol,false) b=false end
  E() task.defer(E) table.insert(S.sConns,o:GetPropertyChangedSignal("Color"):Connect(E))
  if o:IsA("BasePart") then table.insert(S.sConns,o:GetPropertyChangedSignal("BrickColor"):Connect(E)) end
end
function F.TryShot(o,orig)
  if S.unloaded or not Cfg.ShotColOn or not o or not o.Parent then return false end
  local eq=F.Tool() if not eq or not (S.firing or os.clock()-S.lastShot<=0.75) then return false end
  orig=orig or F.ShotOrig(LP) if not orig then return false end
  local cur=o while cur and cur~=workspace and cur~=game do local n=cur.Name:lower() if n:find("door",1,true) or n:find("gate",1,true) or n:find("cell",1,true) then return false end cur=cur.Parent end
  local function Cls(p1,p2,d) for _,p in ipairs(P:GetPlayers()) do if p~=LP and p.Character and p.Character:FindFirstChildOfClass("Tool") then local q=F.ShotOrig(p) if q and math.min((p1-q).Magnitude,(p2-q).Magnitude)<d then return true end end end return false end
  if o:IsA("BasePart") then
    local ln=o.Name:lower()
    local nm=ln:find("ray",1,true) or ln:find("bullet",1,true) or ln:find("tracer",1,true) or ln:find("laser",1,true) or ln:find("shot",1,true) or ln:find("projectile",1,true) or ln:find("flash",1,true)
    if F.InChar(o) then if not (o:IsDescendantOf(eq) and nm) then return false end end
    local sz=o.Size local sm=(not o.CanCollide) and math.min(sz.X,sz.Y,sz.Z)<=0.5 and (math.max(sz.X,sz.Y,sz.Z)>=0.5 or o:FindFirstChildOfClass("BlockMesh") or o:FindFirstChildOfClass("SpecialMesh"))
    if not nm and not sm then return false end
    local hv=(sz.X>=sz.Y and sz.X>=sz.Z) and Vector3.new(sz.X*0.5,0,0) or (sz.Y>=sz.X and sz.Y>=sz.Z) and Vector3.new(0,sz.Y*0.5,0) or Vector3.new(0,0,sz.Z*0.5)
    local p1,p2=o.CFrame:PointToWorldSpace(hv),o.CFrame:PointToWorldSpace(-hv) local d=math.min((p1-orig).Magnitude,(p2-orig).Magnitude)
    if d>7 or Cls(p1,p2,d) then return false end F.LockShot(o) return true
  elseif o:IsA("Beam") and o.Attachment0 and o.Attachment1 then
    local p1,p2=o.Attachment0.WorldPosition,o.Attachment1.WorldPosition local d=math.min((p1-orig).Magnitude,(p2-orig).Magnitude)
    if d>7 or Cls(p1,p2,d) then return false end F.LockShot(o) return true
  elseif o:IsA("Trail") and o.Parent and o.Parent:IsA("BasePart") then
    local pos=o.Parent.Position local d=(pos-orig).Magnitude
    if d>7 or Cls(pos,pos,d) then return false end F.LockShot(o) return true
  end
  return false
end
function F.OnShot(o)
  if S.unloaded or not Cfg.ShotColOn or not (o:IsA("BasePart") or o:IsA("Beam") or o:IsA("Trail")) then return end
  local orig=F.ShotOrig(LP) if F.TryShot(o,orig) then return end
  task.defer(function() if not F.TryShot(o,orig) then task.delay(0.03,function() F.TryShot(o,orig) end) end end)
end
function F.BindShots()
  F.Clr(S.shConns)
  if S.unloaded or not Cfg.ShotColOn then return end
  table.insert(S.shConns,workspace.DescendantAdded:Connect(F.OnShot))
  if S.curCam then table.insert(S.shConns,S.curCam.DescendantAdded:Connect(F.OnShot)) end
end
function F.AppShots() if not S.unloaded and Cfg.ShotColOn then F.BindShots() F.EachTool(F.ColToolShots) end end
function F.RestShots()
  F.Clr(S.shConns) F.Clr(S.sConns)
  for o,d in pairs(S.shO) do if o and o.Parent then pcall(function() if d.B and o:IsA("BasePart") then o.BrickColor=d.B end if d.C~=nil then o.Color=d.C end end) end end
  table.clear(S.shO)
end
S.curCam=workspace.CurrentCamera
F.Track(UIS.InputBegan:Connect(function(i) if (i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch) and F.Tool() then S.firing,S.lastShot=true,os.clock() end end))
F.Track(UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then S.firing=false end end))

function F.ColTool(t)
  local col=Cfg.WeaponCol local bc,vc=BrickColor.new(col),Vector3.new(col.R,col.G,col.B)
  for _,o in ipairs(t:GetDescendants()) do
    if o:IsA("BasePart") then
      if not S.wP[o] then S.wP[o]={C=o.Color,B=o.BrickColor,U=o:IsA("UnionOperation") and o.UsePartColor or nil,T=o:IsA("MeshPart") and o.TextureID or nil} end
      if o:IsA("UnionOperation") then pcall(function() o.UsePartColor=true end) elseif o:IsA("MeshPart") then pcall(function() o.TextureID="" end) end
      o.BrickColor,o.Color=bc,col
    elseif o:IsA("SpecialMesh") then
      if not S.wM[o] then S.wM[o]={T=o.TextureId,V=o.VertexColor} end pcall(function() o.TextureId="" o.VertexColor=vc end)
    elseif o:IsA("Decal") or o:IsA("Texture") then
      if not S.wD[o] then S.wD[o]=o.Transparency end o.Transparency=1
    end
  end
end
function F.AppWp() if not S.unloaded and Cfg.WeaponColOn then F.EachTool(F.ColTool) end end
function F.UpdWpCol()
  local col=Cfg.WeaponCol local bc,vc=BrickColor.new(col),Vector3.new(col.R,col.G,col.B)
  for p in pairs(S.wP) do if p and p.Parent then p.BrickColor,p.Color=bc,col else S.wP[p]=nil end end
  for m in pairs(S.wM) do if m and m.Parent then m.VertexColor=vc else S.wM[m]=nil end end
end
function F.RestWp()
  for p,d in pairs(S.wP) do if p and p.Parent then pcall(function() p.BrickColor,p.Color=d.B,d.C if d.U~=nil and p:IsA("UnionOperation") then p.UsePartColor=d.U end if d.T~=nil and p:IsA("MeshPart") then p.TextureID=d.T end end) end end
  for m,d in pairs(S.wM) do if m and m.Parent then pcall(function() m.TextureId,m.VertexColor=d.T,d.V end) end end
  for dc,tr in pairs(S.wD) do if dc and dc.Parent then pcall(function() dc.Transparency=tr end) end end
  table.clear(S.wP) table.clear(S.wM) table.clear(S.wD)
end
function F.BindWp()
  F.Clr(S.wConns) S.cTool,S.cMuz=nil,nil
  local function Hk(t) table.insert(S.wConns,t.Activated:Connect(function() S.lastShot=os.clock() end)) end
  F.EachTool(Hk)
  for _,ct in ipairs({LP.Character,LP:FindFirstChildOfClass("Backpack")}) do
    if ct then table.insert(S.wConns,ct.ChildAdded:Connect(function(ch) if not S.unloaded and ch:IsA("Tool") then Hk(ch) task.delay(0.05,function() if not S.unloaded then if Cfg.WeaponColOn then F.ColTool(ch) end if Cfg.ShotColOn then F.ColToolShots(ch) end end end) end end)) end
  end
end
F.BindWp()

function F.CacheChar(ch)
  table.clear(S.cParts) if not ch then return end
  for _,o in ipairs(ch:GetDescendants()) do if o:IsA("BasePart") then table.insert(S.cParts,o) end end
end
if LP.Character then F.CacheChar(LP.Character) end

function F.Cap(h) if h and not S.defs[h] then S.defs[h]={WS=h.WalkSpeed,JP=h.JumpPower,JH=h.JumpHeight,UJP=h.UseJumpPower,AR=h.AutoRotate} end end
function F.RSpd(h) if h then local d=S.defs[h] h.WalkSpeed=d and d.WS or 16 end end
function F.RJmp(h) if h then local d=S.defs[h] if d then h.UseJumpPower,h.JumpPower,h.JumpHeight=d.UJP,d.JP,d.JH else h.JumpPower,h.JumpHeight=50,7.2 end end end
function F.RRot(h) if h then local d=S.defs[h] h.AutoRotate=(d and d.AR~=nil) and d.AR or true end end
function F.StopFly()
  if S.fBV then pcall(function() S.fBV:Destroy() end) S.fBV=nil end
  if S.fBG then pcall(function() S.fBG:Destroy() end) S.fBG=nil end
  local h=F.Hum() if h and h.PlatformStand then pcall(function() h.PlatformStand=false end) end
end
function F.UpdFly(cam)
  if S.unloaded or not Cfg.FlyOn then return end
  local h,r=F.Hum(),F.Root() if not h or not r or h.Health<=0 or not cam or F.Seated(h) then F.StopFly() return end
  if not S.fBV or S.fBV.Parent~=r then if S.fBV then pcall(function() S.fBV:Destroy() end) end local b=Instance.new("BodyVelocity") b.MaxForce=Vector3.new(1e5,1e5,1e5) b.Velocity=Vector3.zero b.Parent=r S.fBV=b end
  if not S.fBG or S.fBG.Parent~=r then if S.fBG then pcall(function() S.fBG:Destroy() end) end local b=Instance.new("BodyGyro") b.MaxTorque=Vector3.new(1e5,1e5,1e5) b.P=9e4 b.D=1e3 b.CFrame=r.CFrame b.Parent=r S.fBG=b end
  if not h.PlatformStand then h.PlatformStand=true end
  local cf=cam.CFrame local lk,rt=cf.LookVector,cf.RightVector
  local fl=Vector3.new(lk.X,0,lk.Z) fl=fl.Magnitude>0.001 and fl.Unit or Vector3.new(0,0,-1)
  local fr=Vector3.new(rt.X,0,rt.Z) fr=fr.Magnitude>0.001 and fr.Unit or Vector3.new(1,0,0)
  local md=h.MoveDirection local dir=md.Magnitude>0.01 and (lk*md:Dot(fl)+rt*md:Dot(fr)) or Vector3.zero
  local okU,uK=pcall(function() return UIS:IsKeyDown(Enum.KeyCode.Space) end)
  local okD,dK=pcall(function() return UIS:IsKeyDown(Enum.KeyCode.LeftControl) end)
  if (okU and uK) or h.Jump then dir=dir+Vector3.yAxis end
  if okD and dK then dir=dir-Vector3.yAxis end
  S.fBV.Velocity=dir.Magnitude>0.01 and (dir.Unit*(Cfg.Fly*2)) or Vector3.zero S.fBG.CFrame=cf
end
function F.AppNC(force)
  if S.unloaded or not Cfg.NoClipOn then return end
  local ch,r=LP.Character,F.Root() if not ch or not r then return end
  for i=#S.cParts,1,-1 do local o=S.cParts[i] if o and o.Parent then if o.CanCollide then if S.ncP[o]==nil then S.ncP[o]=true end o.CanCollide=false end else table.remove(S.cParts,i) end end
  local nw=os.clock() if not force and nw-S.lastNC<0.05 then return end S.lastNC=nw
  ncRP.FilterDescendantsInstances,ncOP.FilterDescendantsInstances={ch},{ch}
  local okF,rf=pcall(workspace.Raycast,workspace,r.Position,Vector3.new(0,-6,0),ncRP)
  local fl=(okF and rf) and rf.Instance or nil local cut=r.Position.Y-1.5 local seen={}
  local ok,pts=pcall(workspace.GetPartBoundsInBox,workspace,r.CFrame,Vector3.new(5.5,4.5,5.5),ncOP)
  if ok and pts then for _,p in ipairs(pts) do if p:IsA("BasePart") and p~=fl and not F.InChar(p) and (p.Position.Y+p.Size.Y*0.5)>cut then seen[p]=true if p.CanCollide then S.ncW[p]=true p.CanCollide=false end end end end
  for p in pairs(S.ncW) do if not seen[p] then if p and p.Parent then pcall(function() p.CanCollide=true end) end S.ncW[p]=nil end end
end
function F.RestNC()
  for p,o in pairs(S.ncP) do if p and p.Parent then pcall(function() p.CanCollide=o end) end end table.clear(S.ncP)
  for p in pairs(S.ncW) do if p and p.Parent then pcall(function() p.CanCollide=true end) end end table.clear(S.ncW)
end
function F.Stats()
  if S.unloaded then return end local h=F.Hum() if not h or h.Health<=0 then return end
  if Cfg.SpeedOn or Cfg.JumpOn or Cfg.SpinOn then F.Cap(h) end
  if Cfg.SpeedOn and h.WalkSpeed~=Cfg.Speed*3 then h.WalkSpeed=Cfg.Speed*3 end
  if Cfg.JumpOn then if not h.UseJumpPower then h.UseJumpPower=true end if h.JumpPower~=Cfg.Jump*3 then h.JumpPower=Cfg.Jump*3 end end
  if Cfg.SpinOn then if F.Seated(h) then F.RRot(h) elseif h.AutoRotate then h.AutoRotate=false end end
end
function F.BindH(h)
  F.Clr(S.hConns) if not h then return end F.Cap(h)
  table.insert(S.hConns,h:GetPropertyChangedSignal("WalkSpeed"):Connect(function() if not S.unloaded and Cfg.SpeedOn and h.WalkSpeed~=Cfg.Speed*3 then h.WalkSpeed=Cfg.Speed*3 end end))
  table.insert(S.hConns,h:GetPropertyChangedSignal("JumpPower"):Connect(function() if not S.unloaded and Cfg.JumpOn and h.JumpPower~=Cfg.Jump*3 then h.JumpPower=Cfg.Jump*3 end end))
end
if F.Hum() then F.BindH(F.Hum()) end
F.Track(LP.CharacterAdded:Connect(function(ch)
  F.RestNC() F.StopFly() table.clear(S.bObjs) table.clear(S.defs) F.CacheChar(ch)
  local h=ch:WaitForChild("Humanoid",5) if S.unloaded then return end
  if h then F.BindH(h) F.Stats() end F.BindWp()
  task.delay(0.1,function()
    if S.unloaded then return end F.CacheChar(ch)
    if Cfg.NoClipOn then F.AppNC(true) end if Cfg.HideBody then F.RefBody() end
    if Cfg.WeaponColOn then F.AppWp() end if Cfg.ShotColOn then F.AppShots() end if Cfg.HatOn then F.MkHat() end
  end)
end))

function F.MKw(t,ks) if not ks then return nil end local l,b=t:lower(),0 for _,k in ipairs(ks) do if l==k then b=math.max(b,100+#k) elseif l:find(k,1,true) then b=math.max(b,50+#k) end end return b>0 and b or nil end
function F.RFlr(o,dr)
  local ok,res=pcall(function() local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Exclude local ig={} for _,p in ipairs(P:GetPlayers()) do if p.Character then table.insert(ig,p.Character) end end rp.FilterDescendantsInstances=ig return workspace:Raycast(o,Vector3.new(0,-dr,0),rp) end)
  return (ok and res and F.VPos(res.Position)) and res.Position or nil
end
function F.StCF(inst,m)
  local oy=3.5
  if inst:IsA("SpawnLocation") or inst:IsA("BasePart") then local p=inst.Position return F.VPos(p) and CFrame.new(p.X,p.Y+inst.Size.Y*0.5+oy,p.Z) or nil end
  local cf,sz
  if inst:IsA("Model") then local ok,a,b=pcall(function() return inst:GetBoundingBox() end) if ok and a and b and b.Magnitude>0.01 then cf,sz=a,b end end
  if not cf then
    local x1,y1,z1,x2,y2,z2,ht=math.huge,math.huge,math.huge,-math.huge,-math.huge,-math.huge,false
    for _,o in ipairs(inst:GetDescendants()) do if o:IsA("BasePart") then local p,h=o.Position,o.Size*0.5 x1,y1,z1=math.min(x1,p.X-h.X),math.min(y1,p.Y-h.Y),math.min(z1,p.Z-h.Z) x2,y2,z2=math.max(x2,p.X+h.X),math.max(y2,p.Y+h.Y),math.max(z2,p.Z+h.Z) ht=true end end
    if ht then cf,sz=CFrame.new((x1+x2)*0.5,(y1+y2)*0.5,(z1+z2)*0.5),Vector3.new(x2-x1,y2-y1,z2-z1) end
  end
  if not cf or not sz or not F.VPos(cf.Position) then return nil end
  local c,mnY,mxY=cf.Position,cf.Position.Y-sz.Y*0.5,cf.Position.Y+sz.Y*0.5
  if m=="roof" then return CFrame.new(c.X,mxY+oy,c.Z) end
  if m=="surface" then local h=F.RFlr(Vector3.new(c.X,mxY+4,c.Z),sz.Y+16) return h and CFrame.new(h.X,h.Y+oy,h.Z) or CFrame.new(c.X,mnY+oy,c.Z) end
  local bf,ba=nil,0
  for _,d in ipairs(inst:GetDescendants()) do
    if d:IsA("SpawnLocation") and F.VPos(d.Position) then return CFrame.new(d.Position.X,d.Position.Y+d.Size.Y*0.5+oy,d.Position.Z)
    elseif d:IsA("BasePart") and d.CanCollide and d.Size.Y<=4 then local ln=d.Name:lower() if ln:find("floor",1,true) or ln:find("ground",1,true) or ln:find("base",1,true) then local a=d.Size.X*d.Size.Z if a>ba then ba,bf=a,d end end end
  end
  if bf and F.VPos(bf.Position) then return CFrame.new(bf.Position.X,bf.Position.Y+bf.Size.Y*0.5+oy,bf.Position.Z) end
  local py=mnY+math.clamp(sz.Y*0.5,4,14) local h=F.RFlr(Vector3.new(c.X,py,c.Z),py-mnY+12)
  return h and CFrame.new(h.X,h.Y+oy,h.Z) or CFrame.new(c.X,mnY+oy,c.Z)
end
function F.Scan()
  table.clear(S.res) local spw,cnd={},{}
  for _,o in ipairs(workspace:GetDescendants()) do if not F.InChar(o) and o.Name~="REBASE_SamuraiHat" then if o:IsA("SpawnLocation") then table.insert(spw,o) table.insert(cnd,o) elseif o:IsA("Model") or o:IsA("Folder") or o:IsA("BasePart") then table.insert(cnd,o) end end end
  for _,loc in ipairs(Locs) do
    local cf=nil
    if loc.tk then local tc={} for _,tm in ipairs(Tm:GetTeams()) do if F.MKw(tm.Name,loc.tk) then tc[tm.TeamColor.Name]=true end end for _,sp in ipairs(spw) do if (not sp.Neutral and tc[sp.TeamColor.Name]) or F.MKw(sp.Name,loc.tk) then cf=F.StCF(sp,"surface") if cf then break end end end end
    if not cf and loc.nk then local bi,bs=nil,0 for _,o in ipairs(cnd) do local sc=F.MKw(o.Name,loc.nk) if sc then if o:IsA("Model") or o:IsA("Folder") then sc=sc+20 elseif o:IsA("BasePart") and o.Size.Magnitude<2 then sc=sc-25 end if sc>bs then bs,bi=sc,o end end end if bi then cf=F.StCF(bi,loc.m) end end
    if not cf and loc.gk then local bi,bs=nil,0 for _,o in ipairs(cnd) do if o:IsA("BasePart") or o:IsA("Model") then local sc=F.MKw(o.Name,loc.gk) if sc and sc>bs then bs,bi=sc,o end end end if bi then cf=F.StCF(bi,"surface") end end
    if cf then S.res[loc.id]=cf end
    local btn=S.tpB[loc.id] if btn and btn.Parent then btn.TextColor3=cf and Color3.fromRGB(240,240,245) or Color3.fromRGB(125,115,120) end
  end
end
function F.ZVel(r) pcall(function() r.AssemblyLinearVelocity,r.AssemblyAngularVelocity=Vector3.zero,Vector3.zero end) pcall(function() r.Velocity,r.RotVelocity=Vector3.zero,Vector3.zero end) end
function F.TP(cf)
  if S.unloaded or S.tpBusy or typeof(cf)~="CFrame" or not F.VPos(cf.Position) then return end
  local ch,h,r=LP.Character,F.Hum(),F.Root() if not ch or not h or not r or h.Health<=0 then return end
  S.tpBusy,S.lastOrig=true,r.CFrame
  if F.Seated(h) then h.Sit=false pcall(function() h:ChangeState(Enum.HumanoidStateType.GettingUp) end) task.wait(0.08) end
  if not S.unloaded and ch.Parent and h.Health>0 then
    F.ZVel(r) if not pcall(function() ch:PivotTo(cf) end) then pcall(function() r.CFrame=cf end) end
    task.defer(function() if r and r.Parent then F.ZVel(r) end end)
  end
  S.tpBusy=false
end

function F.DelT(p) local l=S.tracers[p] if l then pcall(function() l.Visible=false l:Remove() end) S.tracers[p]=nil end end
function F.AddT(p) if not HasDraw or p==LP or S.tracers[p] then return end local ok,l=pcall(Drawing.new,"Line") if ok and l then l.Visible,l.Thickness,l.Transparency=false,1.5,1 S.tracers[p]=l end end
function F.HideT() for _,l in pairs(S.tracers) do l.Visible=false end end
for _,p in ipairs(P:GetPlayers()) do F.AddT(p) end

function F.Mem() if getgenv then getgenv().REBASE_CONFIGS=getgenv().REBASE_CONFIGS or {} return getgenv().REBASE_CONFIGS end return {} end
function F.MkDir() if HasFS and typeof(isfolder)=="function" and typeof(makefolder)=="function" then local ok,ex=pcall(isfolder,CfgDir) if ok and not ex then pcall(makefolder,CfgDir) end end end
function F.SaveCfg(nm)
  local n=(nm or ""):gsub("[/\\:*?\"<>|]",""):gsub("^%s+",""):gsub("%s+$",""):sub(1,32)
  if n=="" then return false end
  local out={} for k,v in pairs(Cfg) do if k~="Roles" then local t=typeof(v) if t=="boolean" or t=="number" then out[k]=v elseif t=="Color3" then out[k]={__c3=1,r=v.R,g=v.G,b=v.B} end end end
  local ok,enc=pcall(function() return Http:JSONEncode(out) end) if not ok then return false end
  if HasFS then F.MkDir() if not pcall(writefile,CfgDir.."/"..n..".json",enc) then return false end else F.Mem()[n]=enc end
  return true,n
end
function F.ListCfgs()
  local res={}
  if HasFS then F.MkDir() local ok,fs=pcall(listfiles,CfgDir) if ok and type(fs)=="table" then for _,f in ipairs(fs) do local nm=tostring(f):match("([^/\\]+)%.json$") if nm then table.insert(res,nm) end end end
  else for k in pairs(F.Mem()) do table.insert(res,k) end end
  table.sort(res) return res
end
function F.DelCfg(nm)
  if not nm or nm=="" then return false end
  if HasFS then local p=CfgDir.."/"..nm..".json" local ok,ex=pcall(isfile,p) if ok and ex and typeof(delfile)=="function" then return pcall(delfile,p) end return false end
  F.Mem()[nm]=nil return true
end
function F.LoadCfg(nm)
  if not nm or nm=="" then return false end
  local raw
  if HasFS then
    local p=CfgDir.."/"..nm..".json" local ok1,ex=pcall(isfile,p) if not ok1 or not ex then return false end
    local ok2,d=pcall(readfile,p) if not ok2 then return false end raw=d
  else raw=F.Mem()[nm] if not raw then return false end end
  local ok,data=pcall(function() return Http:JSONDecode(raw) end) if not ok or type(data)~="table" then return false end
  for k,v in pairs(data) do
    local cur=Cfg[k]
    if cur~=nil and k~="Roles" then
      local ct=typeof(cur)
      if (ct=="boolean" and type(v)=="boolean") or (ct=="number" and type(v)=="number") then Cfg[k]=v
      elseif ct=="Color3" and type(v)=="table" and v.__c3 and type(v.r)=="number" and type(v.g)=="number" and type(v.b)=="number" then Cfg[k]=Color3.new(v.r,v.g,v.b) end
    end
  end
  for _,fn in ipairs(S.sync) do pcall(fn) end
  if Cfg.SilentAim then F.HookSilent() else F.ClrSilent() F.HideCirc() end
  local h=F.Hum()
  if h then if Cfg.SpeedOn or Cfg.JumpOn or Cfg.SpinOn then F.Cap(h) end if Cfg.SpeedOn then F.Stats() else F.RSpd(h) end if Cfg.JumpOn then F.Stats() else F.RJmp(h) end if Cfg.SpinOn then F.Stats() else F.RRot(h) end end
  if not Cfg.FlyOn then F.StopFly() end if Cfg.NoClipOn then F.AppNC(true) else F.RestNC() end
  if not Cfg.Tracers then F.HideT() end F.RefBody()
  if Cfg.WeaponColOn then F.AppWp() else F.RestWp() end if Cfg.ShotColOn then F.AppShots() else F.RestShots() end
  if Cfg.HatOn then F.MkHat() else F.RemHat() end
  return true
end

F.Track(RS.Stepped:Connect(function() if Cfg.NoClipOn then F.AppNC(false) end end))
F.Track(RS.Heartbeat:Connect(function()
  if S.unloaded then return end
  if Cfg.SpeedOn or Cfg.JumpOn or Cfg.SpinOn then F.Stats() end
  if not Cfg.BhopOn or Cfg.FlyOn then return end
  local h=F.Hum() if not h or h.Health<=0 or h.Sit then return end
  local st=h:GetState()
  if (h.FloorMaterial~=Enum.Material.Air or st==Enum.HumanoidStateType.Running or st==Enum.HumanoidStateType.RunningNoPhysics or st==Enum.HumanoidStateType.Landed) and os.clock()-S.lastBhop>=0.08 then
    S.lastBhop=os.clock() h.Jump=true h:ChangeState(Enum.HumanoidStateType.Jumping)
  end
end))
F.Track(RS.RenderStepped:Connect(function(dt)
  if S.unloaded then return end
  if Cfg.SpinOn and not Cfg.FlyOn then local h,r=F.Hum(),F.Root() if h and r and h.Health>0 and not F.Seated(h) then r.CFrame=r.CFrame*CFrame.Angles(0,8*dt,0) end end
  if (Cfg.WeaponColOn and Cfg.WeaponRGB) or (Cfg.ShotColOn and Cfg.ShotRGB) or (Cfg.HatOn and Cfg.HatRGB) then
    local nw=os.clock()
    if nw-S.lastRGB>=0.05 then
      S.lastRGB=nw
      if Cfg.WeaponColOn and Cfg.WeaponRGB then Cfg.WeaponCol=Color3.fromHSV((nw*0.25)%1,1,1) if S.wpUI then S.wpUI(Cfg.WeaponCol) end if next(S.wP)==nil then F.AppWp() else F.UpdWpCol() end end
      if Cfg.ShotColOn and Cfg.ShotRGB then Cfg.ShotCol=Color3.fromHSV((nw*0.35)%1,1,1) if S.shUI then S.shUI(Cfg.ShotCol) end F.UpdShotCol() end
      if Cfg.HatOn and Cfg.HatRGB then Cfg.HatCol=Color3.fromHSV((nw*0.3)%1,1,1) if S.hatUI then S.hatUI(Cfg.HatCol) end F.HatCol() end
    end
  end
  local cam=workspace.CurrentCamera S.curCam=cam
  if Cfg.FlyOn then F.UpdFly(cam) end
  if Cfg.SilentAim then F.UpdSilent(cam) end
  if not HasDraw or not Cfg.Tracers then return end
  if not cam then F.HideT() return end
  local vs=cam.ViewportSize local org=Vector2.new(vs.X*0.5,vs.Y)
  for p,l in pairs(S.tracers) do
    if not p or p.Parent~=P then F.DelT(p)
    else
      local col=F.TCol(p)
      if col then
        local r,h=F.Root(p.Character),F.Hum(p.Character)
        if r and r:IsA("BasePart") and F.VPos(r.Position) and h and h.Health>0 then
          local sp,on=cam:WorldToViewportPoint(r.Position)
          if on and sp.Z>0 then l.From,l.To,l.Color,l.Visible=org,Vector2.new(sp.X,sp.Y),col,true else l.Visible=false end
        else l.Visible=false end
      else l.Visible=false end
    end
  end
end))

local C={bg=Color3.fromRGB(12,12,14),pan=Color3.fromRGB(16,16,19),card=Color3.fromRGB(22,20,24),acc=Color3.fromRGB(200,25,35),txt=Color3.fromRGB(240,240,245),mut=Color3.fromRGB(215,215,222),off=Color3.fromRGB(38,34,38),wht=Color3.new(1,1,1)}
local SwTI=TweenInfo.new(0.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local Pal={Color3.fromRGB(255,45,45),Color3.fromRGB(255,140,0),Color3.fromRGB(255,225,0),Color3.fromRGB(60,230,80),Color3.fromRGB(0,230,210),Color3.fromRGB(45,130,255),Color3.fromRGB(150,70,255),Color3.fromRGB(255,70,180),C.wht,Color3.fromRGB(160,165,175),Color3.fromRGB(25,25,30)}

function F.New(cls,pr,par,rad,rs) local o=Instance.new(cls) for k,v in pairs(pr) do o[k]=v end if rad or rs then Instance.new("UICorner",o).CornerRadius=UDim.new(rs or 0,rad or 0) end if par then o.Parent=par end return o end
function F.Drag(fr,hd,clk)
  local ai,ds,sp,mv
  F.Track(hd.InputBegan:Connect(function(i) if not ai and i.UserInputState==Enum.UserInputState.Begin and (i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch) then ai,ds,sp,mv=i,i.Position,fr.Position,false end end))
  F.Track(UIS.InputChanged:Connect(function(i) if ai and ((ai.UserInputType==Enum.UserInputType.Touch and i==ai) or (ai.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then local d=i.Position-ds if math.abs(d.X)>6 or math.abs(d.Y)>6 then mv=true end if mv then fr.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y) end end end))
  F.Track(UIS.InputEnded:Connect(function(i) if i==ai then local w=mv ai,mv=nil,false if not w and clk then clk() end end end))
end
function F.Sw(par,pos,def,w,h,clk)
  w,h=w or 42,h or 22 local ks=h-6
  local btn=F.New(clk and "TextButton" or "Frame",{Size=UDim2.new(0,w,0,h),Position=pos,BackgroundColor3=C.off,BorderSizePixel=0},par,0,1)
  if clk then btn.Text="" btn.AutoButtonColor=false end
  local kn=F.New("Frame",{Size=UDim2.new(0,ks,0,ks),AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,3,0.5,0),BackgroundColor3=Color3.fromRGB(185,185,195),BorderSizePixel=0},btn,0,1)
  local function Set(on,an)
    local bg,kc,kp=on and C.acc or C.off,on and C.wht or Color3.fromRGB(185,185,195),on and UDim2.new(1,-(ks+3),0.5,0) or UDim2.new(0,3,0.5,0)
    if an then TS:Create(btn,SwTI,{BackgroundColor3=bg}):Play() TS:Create(kn,SwTI,{Position=kp,BackgroundColor3=kc}):Play()
    else btn.BackgroundColor3,kn.Position,kn.BackgroundColor3=bg,kp,kc end
  end
  Set(def,false) if clk then F.Track(btn.MouseButton1Click:Connect(clk)) end return Set
end

local SG=F.New("ScreenGui",{Name="REBASE_DeltaX_Hub",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},F.GuiPar())
local Main=F.New("Frame",{Size=UDim2.new(0,430,0,300),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,0),BackgroundColor3=C.bg,BorderSizePixel=0},SG,10)
local MScale=F.New("UIScale",{Scale=1},Main)
local function FitUI()
  local cam=workspace.CurrentCamera if not cam then return end
  local vs=cam.ViewportSize if vs.X<=0 or vs.Y<=0 then return end
  MScale.Scale=math.clamp(math.min((vs.X*0.92)/430,(vs.Y*0.85)/300),0.65,1.15)
end
local function BindCam()
  if S.vpConn then pcall(function() S.vpConn:Disconnect() end) S.vpConn=nil end
  S.curCam=workspace.CurrentCamera
  if S.curCam then S.vpConn=S.curCam:GetPropertyChangedSignal("ViewportSize"):Connect(FitUI) FitUI() end
  if Cfg.ShotColOn then F.BindShots() end
end
BindCam() F.Track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(BindCam))

local Pill=F.New("TextButton",{Size=UDim2.new(0,56,0,56),Position=UDim2.new(0,16,0,120),BackgroundColor3=Color3.fromRGB(10,10,12),TextColor3=Color3.fromRGB(195,25,30),Font=Enum.Font.GothamBold,TextSize=12,Text="МЕНЮ",AutoButtonColor=false,BorderSizePixel=0},SG,0,1)
F.Drag(Pill,Pill,function() Main.Visible=not Main.Visible end)
local Top=F.New("Frame",{Size=UDim2.new(1,0,0,36),BackgroundColor3=Color3.fromRGB(20,12,14),BorderSizePixel=0},Main,10)
F.New("TextLabel",{Size=UDim2.new(1,-28,1,0),Position=UDim2.new(0,14,0,0),BackgroundTransparency=1,Text="Auri Script",TextColor3=Color3.fromRGB(255,55,65),Font=Enum.Font.GothamBold,TextSize=15,TextXAlignment=Enum.TextXAlignment.Left},Top)
F.Drag(Main,Top)
local Side=F.New("Frame",{Size=UDim2.new(0,120,1,-46),Position=UDim2.new(0,8,0,42),BackgroundColor3=C.pan,BorderSizePixel=0},Main,8)
F.New("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},Side)
F.New("UIPadding",{PaddingTop=UDim.new(0,8),PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)},Side)
local Content=F.New("Frame",{Size=UDim2.new(1,-142,1,-46),Position=UDim2.new(0,134,0,42),BackgroundColor3=C.pan,BorderSizePixel=0},Main,8)

local Tabs={}
function F.SelTab(nm) for k,d in pairs(Tabs) do local s=(k==nm) d.P.Visible=s d.B.BackgroundColor3=s and C.acc or Color3.fromRGB(26,24,28) d.B.TextColor3=s and C.wht or C.mut end end
function F.Tab(nm,ord)
  local b=F.New("TextButton",{Size=UDim2.new(1,0,0,32),LayoutOrder=ord,BackgroundColor3=Color3.fromRGB(26,24,28),Text=nm,TextColor3=C.mut,Font=Enum.Font.GothamSemibold,TextSize=13},Side,6)
  local pg=F.New("ScrollingFrame",{Size=UDim2.new(1,-16,1,-16),Position=UDim2.new(0,8,0,8),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=C.acc,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,Visible=false},Content)
  F.New("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},pg)
  F.New("UIPadding",{PaddingTop=UDim.new(0,2),PaddingBottom=UDim.new(0,2),PaddingLeft=UDim.new(0,4),PaddingRight=UDim.new(0,8)},pg)
  Tabs[nm]={B=b,P=pg} F.Track(b.MouseButton1Click:Connect(function() F.SelTab(nm) end)) return pg
end
function F.Tgl(par,txt,def,cb,gf)
  local st=def local row=F.New("Frame",{Size=UDim2.new(1,0,0,38),BackgroundColor3=C.card,BorderSizePixel=0},par,6)
  F.New("TextLabel",{Size=UDim2.new(1,-68,1,0),Position=UDim2.new(0,12,0,0),BackgroundTransparency=1,Text=txt,TextColor3=C.txt,Font=Enum.Font.GothamMedium,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},row)
  local set set=F.Sw(row,UDim2.new(1,-54,0.5,-11),st,42,22,function() st=not st set(st,true) cb(st) end)
  if gf then table.insert(S.sync,function() st=gf() set(st,false) end) end return row
end
function F.Grp(par,ttl,its)
  local cd=F.New("Frame",{Size=UDim2.new(1,0,0,34+#its*30),BackgroundColor3=C.card,BorderSizePixel=0},par,6)
  F.New("TextLabel",{Size=UDim2.new(1,-24,0,24),Position=UDim2.new(0,12,0,4),BackgroundTransparency=1,Text=ttl,TextColor3=C.txt,Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},cd)
  for i,it in ipairs(its) do
    local st=it.d local rb=F.New("TextButton",{Size=UDim2.new(1,-16,0,26),Position=UDim2.new(0,8,0,28+(i-1)*30),BackgroundTransparency=1,Text="",AutoButtonColor=false},cd)
    F.New("TextLabel",{Size=UDim2.new(1,-50,1,0),Position=UDim2.new(0,4,0,0),BackgroundTransparency=1,Text=it.l,TextColor3=it.c or Color3.fromRGB(230,230,236),Font=Enum.Font.GothamMedium,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},rb)
    local set=F.Sw(rb,UDim2.new(1,-40,0.5,-9),st,36,18)
    F.Track(rb.MouseButton1Click:Connect(function() st=not st set(st,true) it.cb(st) end))
    if it.g then table.insert(S.sync,function() st=it.g() set(st,false) end) end
  end
  return cd
end
function F.Sld(par,txt,mn,mx,dv,don,onT,onV,gf)
  local en,val,ai=don,math.clamp(math.floor(dv+0.5),mn,mx),nil
  local cd=F.New("Frame",{Size=UDim2.new(1,0,0,68),BackgroundColor3=C.card,BorderSizePixel=0},par,6)
  F.New("TextLabel",{Size=UDim2.new(1,-110,0,28),Position=UDim2.new(0,12,0,4),BackgroundTransparency=1,Text=txt,TextColor3=C.txt,Font=Enum.Font.GothamMedium,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},cd)
  local vl=F.New("TextLabel",{Size=UDim2.new(0,40,0,28),Position=UDim2.new(1,-102,0,4),BackgroundTransparency=1,Text=tostring(val),TextColor3=Color3.fromRGB(255,65,75),Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Right},cd)
  local set set=F.Sw(cd,UDim2.new(1,-54,0,7),en,42,22,function() en=not en set(en,true) onT(en) end)
  local tr=F.New("Frame",{Size=UDim2.new(1,-24,0,10),Position=UDim2.new(0,12,0,44),BackgroundColor3=Color3.fromRGB(38,32,36),BorderSizePixel=0},cd,8)
  local fl=F.New("Frame",{Size=UDim2.new(0,0,1,0),BackgroundColor3=C.acc,BorderSizePixel=0},tr,8)
  local kn=F.New("Frame",{Size=UDim2.new(0,16,0,16),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0,0,0.5,0),BackgroundColor3=Color3.fromRGB(245,245,248),BorderSizePixel=0},tr,8)
  local hit=F.New("TextButton",{Size=UDim2.new(1,8,0,26),Position=UDim2.new(0,-4,0.5,-13),BackgroundTransparency=1,Text=""},tr)
  local function SV(v,sil) val=math.clamp(math.floor(v+0.5),mn,mx) local a=(val-mn)/(mx-mn) fl.Size,kn.Position,vl.Text=UDim2.new(a,0,1,0),UDim2.new(a,0,0.5,0),tostring(val) if not sil then onV(val) end end
  local function UX(x) if tr.AbsoluteSize.X>0 then SV(mn+math.clamp((x-tr.AbsolutePosition.X)/tr.AbsoluteSize.X,0,1)*(mx-mn)) end end
  SV(val,true)
  F.Track(hit.InputBegan:Connect(function(i) if not ai and (i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch) then ai=i UX(i.Position.X) end end))
  F.Track(UIS.InputChanged:Connect(function(i) if ai and ((ai.UserInputType==Enum.UserInputType.Touch and i==ai) or (ai.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then UX(i.Position.X) end end))
  F.Track(UIS.InputEnded:Connect(function(i) if i==ai then ai=nil end end))
  if gf then table.insert(S.sync,function() local e,v=gf() en=e set(en,false) SV(v,true) end) end
end
function F.Pal(par,txt,dc,don,dr,onT,onC,onR,gf)
  local en,sel,rgb=don,dc,dr
  local cd=F.New("Frame",{Size=UDim2.new(1,0,0,104),BackgroundColor3=C.card,BorderSizePixel=0},par,6)
  F.New("TextLabel",{Size=UDim2.new(1,-104,0,28),Position=UDim2.new(0,12,0,5),BackgroundTransparency=1,Text=txt,TextColor3=C.txt,Font=Enum.Font.GothamMedium,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},cd)
  local pv=F.New("Frame",{Size=UDim2.new(0,22,0,22),Position=UDim2.new(1,-84,0,8),BackgroundColor3=sel,BorderSizePixel=0},cd,5)
  local set set=F.Sw(cd,UDim2.new(1,-54,0,8),en,42,22,function() en=not en set(en,true) onT(en) end)
  local ct=F.New("Frame",{Size=UDim2.new(1,-24,0,56),Position=UDim2.new(0,12,0,40),BackgroundTransparency=1},cd)
  F.New("UIGridLayout",{CellSize=UDim2.new(0,34,0,24),CellPadding=UDim2.new(0,6,0,6),SortOrder=Enum.SortOrder.LayoutOrder},ct)
  local sws,rSt={},nil
  local function Ref()
    if not rgb then pv.BackgroundColor3=sel end
    for _,it in ipairs(sws) do local a=(not rgb) and (it.c==sel) it.s.Thickness=a and 2 or 0 it.s.Color=C.wht end
    if rSt then rSt.Thickness=rgb and 2 or 0 rSt.Color=C.wht end
  end
  for i,col in ipairs(Pal) do
    local b=F.New("TextButton",{LayoutOrder=i,BackgroundColor3=col,Text="",AutoButtonColor=false},ct,5)
    local st=F.New("UIStroke",{Thickness=0,Color=C.wht},b)
    table.insert(sws,{c=col,s=st}) F.Track(b.MouseButton1Click:Connect(function() rgb,sel=false,col Ref() onC(col) end))
  end
  local rb=F.New("TextButton",{LayoutOrder=12,BackgroundColor3=C.wht,Text="RGB",TextColor3=Color3.fromRGB(15,18,22),Font=Enum.Font.GothamBold,TextSize=10,AutoButtonColor=false},ct,5)
  F.New("UIGradient",{Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,60,60)),ColorSequenceKeypoint.new(0.25,Color3.fromRGB(255,180,0)),ColorSequenceKeypoint.new(0.5,Color3.fromRGB(60,235,110)),ColorSequenceKeypoint.new(0.75,Color3.fromRGB(60,150,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(190,70,255))})},rb)
  rSt=F.New("UIStroke",{Thickness=0,Color=C.wht},rb)
  F.Track(rb.MouseButton1Click:Connect(function() rgb=true Ref() onR() end)) Ref()
  if gf then table.insert(S.sync,function() en,sel,rgb=gf() set(en,false) Ref() end) end
  return function(c) pv.BackgroundColor3=c end
end
function F.Note(par,txt) F.New("TextLabel",{Size=UDim2.new(1,0,0,32),BackgroundTransparency=1,Text=txt,TextColor3=Color3.fromRGB(165,140,145),Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true},par) end

local CombatP,CharP,VisP,TpP,CfgP=F.Tab("Комбат",1),F.Tab("Персонаж",2),F.Tab("Визуал",3),F.Tab("Телепорт",4),F.Tab("Конфиги",5)

do
  local hf,ig
  F.Sld(CombatP,"Сайлент аим",40,350,Cfg.SilentFov,Cfg.SilentAim,function(e) Cfg.SilentAim=e hf.Visible=e ig.Visible=e if e then F.HookSilent() else F.ClrSilent() F.HideCirc() end end,function(v) Cfg.SilentFov=v end,function() hf.Visible=Cfg.SilentAim ig.Visible=Cfg.SilentAim return Cfg.SilentAim,Cfg.SilentFov end)
  hf=F.Tgl(CombatP,"Скрыть FOV",Cfg.SilentHideFov,function(e) Cfg.SilentHideFov=e if e then F.HideCirc() end end,function() return Cfg.SilentHideFov end)
  hf.Visible=false
  ig=F.Grp(CombatP,"Не реагировать:",{{l="Полицейские",c=Cfg.Roles.Guard,d=Cfg.SilentIgnoreGuard,cb=function(e) Cfg.SilentIgnoreGuard=e end,g=function() return Cfg.SilentIgnoreGuard end},{l="Заключённые",c=Cfg.Roles.Inmate,d=Cfg.SilentIgnoreInmate,cb=function(e) Cfg.SilentIgnoreInmate=e end,g=function() return Cfg.SilentIgnoreInmate end},{l="Мафия",c=Cfg.Roles.Criminal,d=Cfg.SilentIgnoreCriminal,cb=function(e) Cfg.SilentIgnoreCriminal=e end,g=function() return Cfg.SilentIgnoreCriminal end}})
  ig.Visible=false
  F.Tgl(CombatP,"Целиться в голову",Cfg.SilentAimHead,function(e) Cfg.SilentAimHead=e end,function() return Cfg.SilentAimHead end)
  if not HasHook then F.Note(CombatP,"Инжектор не поддерживает hookmetamethod.") end
end

F.Sld(CharP,"Скорость",1,100,Cfg.Speed,Cfg.SpeedOn,function(e) Cfg.SpeedOn=e local h=F.Hum() if e then F.Cap(h) F.Stats() else F.RSpd(h) end end,function(v) Cfg.Speed=v if Cfg.SpeedOn then F.Stats() end end,function() return Cfg.SpeedOn,Cfg.Speed end)
F.Sld(CharP,"Прыжок",1,100,Cfg.Jump,Cfg.JumpOn,function(e) Cfg.JumpOn=e local h=F.Hum() if e then F.Cap(h) F.Stats() else F.RJmp(h) end end,function(v) Cfg.Jump=v if Cfg.JumpOn then F.Stats() end end,function() return Cfg.JumpOn,Cfg.Jump end)
F.Sld(CharP,"Полёт",1,100,Cfg.Fly,Cfg.FlyOn,function(e) Cfg.FlyOn=e if not e then F.StopFly() end end,function(v) Cfg.Fly=v end,function() return Cfg.FlyOn,Cfg.Fly end)
F.Tgl(CharP,"Крутилка",Cfg.SpinOn,function(e) Cfg.SpinOn=e local h=F.Hum() if e then F.Cap(h) F.Stats() else F.RRot(h) end end,function() return Cfg.SpinOn end)
F.Tgl(CharP,"Бхоп",Cfg.BhopOn,function(e) Cfg.BhopOn=e end,function() return Cfg.BhopOn end)
F.Tgl(CharP,"Ходить сквозь стены",Cfg.NoClipOn,function(e) Cfg.NoClipOn=e if e then F.AppNC(true) else F.RestNC() end end,function() return Cfg.NoClipOn end)

do
  if HasDraw then
    local tc
    F.Tgl(VisP,"Линии",Cfg.Tracers,function(e) Cfg.Tracers=e tc.Visible=e if not e then F.HideT() end end,function() tc.Visible=Cfg.Tracers return Cfg.Tracers end)
    tc=F.Grp(VisP,"К кому проводить линии:",{{l="Полицейские",c=Cfg.Roles.Guard,d=Cfg.TracerGuard,cb=function(e) Cfg.TracerGuard=e end,g=function() return Cfg.TracerGuard end},{l="Заключённые",c=Cfg.Roles.Inmate,d=Cfg.TracerInmate,cb=function(e) Cfg.TracerInmate=e end,g=function() return Cfg.TracerInmate end},{l="Мафия",c=Cfg.Roles.Criminal,d=Cfg.TracerCriminal,cb=function(e) Cfg.TracerCriminal=e end,g=function() return Cfg.TracerCriminal end}})
    tc.Visible=false
  else F.Note(VisP,"Инжектор не поддерживает Drawing API.") end
  local bc
  F.Tgl(VisP,"Скрыть части тела",Cfg.HideBody,function(e) Cfg.HideBody=e bc.Visible=e F.RefBody() end,function() bc.Visible=Cfg.HideBody return Cfg.HideBody end)
  bc=F.Grp(VisP,"Что убрать:",{{l="Голова",d=Cfg.HideHead,cb=function(e) Cfg.HideHead=e F.RefBody() end,g=function() return Cfg.HideHead end},{l="Туловище",d=Cfg.HideTorso,cb=function(e) Cfg.HideTorso=e F.RefBody() end,g=function() return Cfg.HideTorso end},{l="Левая рука",d=Cfg.HideLArm,cb=function(e) Cfg.HideLArm=e F.RefBody() end,g=function() return Cfg.HideLArm end},{l="Правая рука",d=Cfg.HideRArm,cb=function(e) Cfg.HideRArm=e F.RefBody() end,g=function() return Cfg.HideRArm end},{l="Левая нога",d=Cfg.HideLLeg,cb=function(e) Cfg.HideLLeg=e F.RefBody() end,g=function() return Cfg.HideLLeg end},{l="Правая нога",d=Cfg.HideRLeg,cb=function(e) Cfg.HideRLeg=e F.RefBody() end,g=function() return Cfg.HideRLeg end}})
  bc.Visible=false
  S.wpUI=F.Pal(VisP,"Цвет оружия",Cfg.WeaponCol,Cfg.WeaponColOn,Cfg.WeaponRGB,function(e) Cfg.WeaponColOn=e if e then F.AppWp() else F.RestWp() end end,function(c) Cfg.WeaponRGB,Cfg.WeaponCol=false,c if Cfg.WeaponColOn then F.AppWp() end end,function() Cfg.WeaponRGB=true end,function() return Cfg.WeaponColOn,Cfg.WeaponCol,Cfg.WeaponRGB end)
  S.shUI=F.Pal(VisP,"Цвет выстрелов",Cfg.ShotCol,Cfg.ShotColOn,Cfg.ShotRGB,function(e) Cfg.ShotColOn=e if e then F.AppShots() else F.RestShots() end end,function(c) Cfg.ShotRGB,Cfg.ShotCol=false,c if Cfg.ShotColOn then F.AppShots() end end,function() Cfg.ShotRGB=true end,function() return Cfg.ShotColOn,Cfg.ShotCol,Cfg.ShotRGB end)
  S.hatUI=F.Pal(VisP,"Шляпа самурая",Cfg.HatCol,Cfg.HatOn,Cfg.HatRGB,function(e) Cfg.HatOn=e if e then F.MkHat() else F.RemHat() end end,function(c) Cfg.HatRGB,Cfg.HatCol=false,c if Cfg.HatOn then if not S.hat or not S.hat.Parent then F.MkHat() else F.HatCol() end end end,function() Cfg.HatRGB=true if Cfg.HatOn and (not S.hat or not S.hat.Parent) then F.MkHat() end end,function() return Cfg.HatOn,Cfg.HatCol,Cfg.HatRGB end)
end

do
  local pc,pl,gb
  local function StP()
    for p,b in pairs(S.plB) do if b and b.Parent then local s=(p==S.selP) b.BackgroundColor3=s and C.acc or Color3.fromRGB(28,26,30) b.TextColor3=s and C.wht or Color3.fromRGB(230,230,236) end end
    if gb and gb.Parent then local ok=S.selP~=nil and S.selP.Parent==P gb.BackgroundColor3=ok and C.acc or Color3.fromRGB(36,34,38) gb.TextColor3=ok and C.wht or Color3.fromRGB(150,150,160) end
  end
  local function RefP()
    if S.unloaded or not pl or not pl.Parent then return end
    for _,b in pairs(S.plB) do if b then pcall(function() b:Destroy() end) end end table.clear(S.plB)
    if S.selP and S.selP.Parent~=P then S.selP=nil end
    for _,p in ipairs(P:GetPlayers()) do if p~=LP then local b=F.New("TextButton",{Size=UDim2.new(1,0,0,26),BackgroundColor3=Color3.fromRGB(28,26,30),Text=p.Name,TextColor3=Color3.fromRGB(230,230,236),Font=Enum.Font.GothamMedium,TextSize=12},pl,5) S.plB[p]=b F.Track(b.MouseButton1Click:Connect(function() S.selP=p StP() end)) end end
    StP()
  end
  F.Tgl(TpP,"Телепорт к игроку",false,function(e) pc.Visible=e if e then RefP() end end)
  pc=F.New("Frame",{Size=UDim2.new(1,0,0,164),BackgroundColor3=C.card,BorderSizePixel=0,Visible=false},TpP,6)
  pl=F.New("ScrollingFrame",{Size=UDim2.new(1,-16,0,114),Position=UDim2.new(0,8,0,8),BackgroundColor3=Color3.fromRGB(14,14,17),BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=C.acc,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y},pc,6)
  F.New("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.Name},pl)
  F.New("UIPadding",{PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,4),PaddingLeft=UDim.new(0,4),PaddingRight=UDim.new(0,6)},pl)
  gb=F.New("TextButton",{Size=UDim2.new(1,-16,0,30),Position=UDim2.new(0,8,1,-38),BackgroundColor3=Color3.fromRGB(36,34,38),Text="Телепорт",TextColor3=Color3.fromRGB(150,150,160),Font=Enum.Font.GothamBold,TextSize=12},pc,6)
  F.Track(gb.MouseButton1Click:Connect(function() local p=S.selP if not p or p.Parent~=P then return end local r=F.Root(p.Character) if r and r:IsA("BasePart") and F.VPos(r.Position) then F.TP(CFrame.new(r.Position+Vector3.new(0,3,0))) end end))
  F.Track(P.PlayerAdded:Connect(function(p) F.AddT(p) RefP() end))
  F.Track(P.PlayerRemoving:Connect(function(p) F.DelT(p) if S.selP==p then S.selP=nil end RefP() end))
  local bk=F.New("TextButton",{Size=UDim2.new(1,0,0,32),BackgroundColor3=Color3.fromRGB(32,22,25),Text="Назад",TextColor3=C.txt,Font=Enum.Font.GothamBold,TextSize=12},TpP,6)
  F.Track(bk.MouseButton1Click:Connect(function() if S.lastOrig then F.TP(S.lastOrig) end end))
  for _,loc in ipairs(Locs) do
    local b=F.New("TextButton",{Size=UDim2.new(1,0,0,32),BackgroundColor3=C.card,Text=loc.l,TextColor3=C.txt,Font=Enum.Font.GothamMedium,TextSize=12},TpP,6)
    S.tpB[loc.id]=b F.Track(b.MouseButton1Click:Connect(function() local cf=S.res[loc.id] if not cf then pcall(F.Scan) cf=S.res[loc.id] end if cf then F.TP(cf) end end))
  end
end

do
  local sc=F.New("Frame",{Size=UDim2.new(1,0,0,78),BackgroundColor3=C.card,BorderSizePixel=0},CfgP,6)
  local inp=F.New("TextBox",{Size=UDim2.new(1,-16,0,28),Position=UDim2.new(0,8,0,8),BackgroundColor3=Color3.fromRGB(14,14,17),Text="",PlaceholderText="Название",PlaceholderColor3=Color3.fromRGB(120,115,125),TextColor3=C.txt,Font=Enum.Font.GothamMedium,TextSize=12,ClearTextOnFocus=false,BorderSizePixel=0},sc,5)
  local svB=F.New("TextButton",{Size=UDim2.new(1,-16,0,28),Position=UDim2.new(0,8,0,42),BackgroundColor3=C.acc,Text="Сохранить",TextColor3=C.wht,Font=Enum.Font.GothamBold,TextSize=12,BorderSizePixel=0},sc,5)
  local lc=F.New("Frame",{Size=UDim2.new(1,0,0,158),BackgroundColor3=C.card,BorderSizePixel=0},CfgP,6)
  local cl=F.New("ScrollingFrame",{Size=UDim2.new(1,-16,0,108),Position=UDim2.new(0,8,0,8),BackgroundColor3=Color3.fromRGB(14,14,17),BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=C.acc,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y},lc,6)
  F.New("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.Name},cl)
  F.New("UIPadding",{PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,4),PaddingLeft=UDim.new(0,4),PaddingRight=UDim.new(0,6)},cl)
  local ldB=F.New("TextButton",{Size=UDim2.new(0.5,-11,0,28),Position=UDim2.new(0,8,1,-36),BackgroundColor3=Color3.fromRGB(36,34,38),Text="Загрузить",TextColor3=Color3.fromRGB(150,150,160),Font=Enum.Font.GothamBold,TextSize=12,BorderSizePixel=0},lc,5)
  local dlB=F.New("TextButton",{Size=UDim2.new(0.5,-11,0,28),Position=UDim2.new(0.5,3,1,-36),BackgroundColor3=Color3.fromRGB(36,34,38),Text="Удалить",TextColor3=Color3.fromRGB(150,150,160),Font=Enum.Font.GothamBold,TextSize=12,BorderSizePixel=0},lc,5)
  local function StC()
    for nm,b in pairs(S.cfB) do if b and b.Parent then local s=(nm==S.selC) b.BackgroundColor3=s and C.acc or Color3.fromRGB(28,26,30) b.TextColor3=s and C.wht or Color3.fromRGB(230,230,236) end end
    local h=S.selC~=nil and S.cfB[S.selC]~=nil
    ldB.BackgroundColor3=h and C.acc or Color3.fromRGB(36,34,38) ldB.TextColor3=h and C.wht or Color3.fromRGB(150,150,160)
    dlB.BackgroundColor3=h and Color3.fromRGB(60,24,28) or Color3.fromRGB(36,34,38) dlB.TextColor3=h and C.wht or Color3.fromRGB(150,150,160)
  end
  local function RefC()
    for _,b in pairs(S.cfB) do if b then pcall(function() b:Destroy() end) end end table.clear(S.cfB)
    local fnd=false
    for _,nm in ipairs(F.ListCfgs()) do
      if nm==S.selC then fnd=true end
      local b=F.New("TextButton",{Size=UDim2.new(1,0,0,26),BackgroundColor3=Color3.fromRGB(28,26,30),Text=nm,TextColor3=Color3.fromRGB(230,230,236),Font=Enum.Font.GothamMedium,TextSize=12,AutoButtonColor=false},cl,5)
      S.cfB[nm]=b F.Track(b.MouseButton1Click:Connect(function() if S.selC==nm then S.selC=nil else S.selC=nm end StC() end))
    end
    if not fnd then S.selC=nil end StC()
  end
  F.Track(svB.MouseButton1Click:Connect(function() local ok,r=F.SaveCfg(inp.Text) if ok then S.selC=r inp.Text="" RefC() end end))
  F.Track(ldB.MouseButton1Click:Connect(function() F.LoadCfg(S.selC) end))
  F.Track(dlB.MouseButton1Click:Connect(function() if not S.selC then return end local n=S.selC if F.DelCfg(n) then S.selC=nil RefC() end end))
  pcall(RefC)
  if not HasFS then F.Note(CfgP,"Нет доступа к файлам — конфиги до перезапуска.") end
end

F.SelTab("Визуал")
F.Track(UIS.InputBegan:Connect(function(i,gp) if not gp and i.KeyCode==Enum.KeyCode.RightShift then Main.Visible=not Main.Visible end end))

local function Cleanup()
  if S.unloaded then return end S.unloaded=true
  for k,v in pairs(Cfg) do if type(v)=="boolean" then Cfg[k]=false end end
  F.ClrSilent() F.UnhookSilent() F.RemCirc()
  if S.vpConn then pcall(function() S.vpConn:Disconnect() end) S.vpConn=nil end
  F.Clr(S.shConns) F.Clr(S.hConns) F.Clr(S.wConns) F.Clr(S.conns)
  local h=F.Hum() F.RSpd(h) F.RJmp(h) F.RRot(h) F.StopFly() F.RestNC() F.RestBody() F.RestWp() F.RestShots() F.RemHat()
  for p in pairs(S.tracers) do F.DelT(p) end
  table.clear(S.res) table.clear(S.tpB) table.clear(S.plB) table.clear(S.cfB) table.clear(S.sync) table.clear(S.defs) table.clear(S.cParts)
  pcall(function() SG:Destroy() end)
end
if getgenv then getgenv().REBASE_HUB_CLEANUP=Cleanup end
task.defer(function() pcall(F.Scan) end)