--========================================================
--                 SUPERVIPQUO v1.1.0
--                    By Quirante
--========================================================
-- Client-side Roblox utility GUI.
-- Some features may be limited by individual game/server rules.
--========================================================

local GAME_ID = 0 -- 0 = universal; otherwise enter a specific PlaceId

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local PlaceId, UniverseId = game.PlaceId, game.GameId
local IsUniversal = GAME_ID == 0
local IsCorrectGame = IsUniversal or GAME_ID == PlaceId
local GameMode = IsUniversal and "Universal" or "Game Specific"
local GameStatus = IsCorrectGame and (IsUniversal and "Universal" or "Matched") or "Different Game"

local Parent
pcall(function() if gethui then Parent = gethui() end end)
Parent = Parent or LocalPlayer:WaitForChild("PlayerGui")
local old = Parent:FindFirstChild("SuperVipQuo")
if old then old:Destroy() end

local Default = {MenuTransparency=0.05, LogoTransparency=0, Accent=Color3.fromRGB(255,20,45), Glow=true}
local Config = {MenuTransparency=Default.MenuTransparency, LogoTransparency=Default.LogoTransparency, Accent=Default.Accent, Glow=Default.Glow}
local State = {
    Noclip=false, Speed=false, Jump=false, InfiniteJump=false, SlowFall=false, Fly=false,
    BoxESP=false, HighlightESP=false, SkeletonESP=false, NameESP=false,
    WalkSpeed=32, JumpPower=75, FlySpeed=50, SelectedPlayer=nil, SavedCFrame=nil,
    TPPanel=false
}
local Connections, ESPObjects = {}, {}
local function Track(c) table.insert(Connections,c); return c end
local function New(class,parent,props)
    local o=Instance.new(class)
    for k,v in pairs(props or {}) do o[k]=v end
    o.Parent=parent
    return o
end
local function Corner(o,r) New("UICorner",o,{CornerRadius=UDim.new(0,r or 9)}) end
local function Stroke(o,c,t) return New("UIStroke",o,{Color=c or Config.Accent,Thickness=t or 1}) end
local function Label(parent,txt,size,pos,dim,font)
    return New("TextLabel",parent,{BackgroundTransparency=1,Position=pos,Size=dim,Text=txt,TextColor3=Color3.fromRGB(240,240,245),TextSize=size,Font=font or Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center})
end
local function Button(parent,txt,pos,dim)
    local b=New("TextButton",parent,{Position=pos,Size=dim,BackgroundColor3=Color3.fromRGB(25,25,32),Text=txt,TextColor3=Color3.fromRGB(240,240,245),TextSize=13,Font=Enum.Font.GothamMedium,AutoButtonColor=false})
    Corner(b,8); return b
end
local function Card(parent,pos,dim)
    local f=New("Frame",parent,{Position=pos,Size=dim,BackgroundColor3=Color3.fromRGB(23,23,30),BackgroundTransparency=0.05})
    Corner(f,11); Stroke(f,Color3.fromRGB(48,48,58),1); return f
end
local function GetCharacter(plr) return plr and plr.Character end
local function GetHumanoid(plr)
    local ch=GetCharacter(plr); return ch and ch:FindFirstChildOfClass("Humanoid")
end
local function GetRoot(plr)
    local ch=GetCharacter(plr); return ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Torso"))
end

-- UI shell
local Screen=New("ScreenGui",Parent,{Name="SuperVipQuo",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=9999,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local Logo=Button(Screen,"Q",UDim2.new(0,18,0.5,-22),UDim2.fromOffset(44,44))
Logo.Name="FloatingQ"; Logo.BackgroundColor3=Color3.fromRGB(10,10,15); Logo.TextSize=26; Logo.Font=Enum.Font.GothamBold; Corner(Logo,12)
local LogoStroke=Stroke(Logo,Config.Accent,2); local LogoGlow=Stroke(Logo,Config.Accent,5); LogoGlow.Transparency=0.65
local Main=New("Frame",Screen,{Name="MainMenu",Size=UDim2.fromOffset(600,360),Position=UDim2.new(0.5,-300,0.5,-180),BackgroundColor3=Color3.fromRGB(10,10,15),BackgroundTransparency=Config.MenuTransparency,Visible=false,ClipsDescendants=true})
Corner(Main,17); local MainStroke=Stroke(Main,Config.Accent,2); local MainGlow=Stroke(Main,Config.Accent,5); MainGlow.Transparency=0.75
local Header=New("Frame",Main,{Size=UDim2.new(1,0,0,56),BackgroundColor3=Color3.fromRGB(17,12,18),BackgroundTransparency=Config.MenuTransparency})
New("Frame",Header,{Position=UDim2.new(0,0,1,-1),Size=UDim2.new(1,0,0,1),BackgroundColor3=Config.Accent})
Label(Header,"Q",28,UDim2.fromOffset(16,5),UDim2.fromOffset(38,44),Enum.Font.GothamBold).TextColor3=Config.Accent
New("Frame",Header,{Position=UDim2.fromOffset(61,9),Size=UDim2.new(0,2,0,38),BackgroundColor3=Config.Accent})
Label(Header,"SuperVipQuo",20,UDim2.fromOffset(76,3),UDim2.fromOffset(230,28),Enum.Font.GothamBold)
Label(Header,"By Quirante",11,UDim2.fromOffset(78,29),UDim2.fromOffset(160,18)).TextColor3=Color3.fromRGB(170,170,180)
local Minimize=Button(Header,"−",UDim2.new(1,-78,0,11),UDim2.fromOffset(29,29))
local Close=Button(Header,"×",UDim2.new(1,-41,0,11),UDim2.fromOffset(29,29))
local Sidebar=New("Frame",Main,{Position=UDim2.fromOffset(0,56),Size=UDim2.new(0,128,1,-56),BackgroundColor3=Color3.fromRGB(13,13,19),BackgroundTransparency=Config.MenuTransparency})
New("Frame",Main,{Position=UDim2.fromOffset(128,56),Size=UDim2.new(0,1,1,-56),BackgroundColor3=Color3.fromRGB(55,35,42)})
Label(Sidebar,"SUPERVIPQUO",9,UDim2.new(0,9,1,-25),UDim2.new(1,-15,0,17)).TextColor3=Color3.fromRGB(145,145,155)
local Content=New("Frame",Main,{Position=UDim2.fromOffset(142,68),Size=UDim2.new(1,-155,1,-80),BackgroundTransparency=1})
local CurrentPage="Home"; local Navigation={}
local function ClearContent() for _,c in ipairs(Content:GetChildren()) do c:Destroy() end end
local function MakeDraggable(obj,handle)
    local dragging,start,origin=false,nil,nil
    handle.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            dragging=true; start=input.Position; origin=obj.Position
            input.Changed:Connect(function() if input.UserInputState==Enum.UserInputState.End then dragging=false end end)
        end
    end)
    Track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
            local d=input.Position-start; obj.Position=UDim2.new(origin.X.Scale,origin.X.Offset+d.X,origin.Y.Scale,origin.Y.Offset+d.Y)
        end
    end))
end
MakeDraggable(Logo,Logo); MakeDraggable(Main,Header)

-- Independent compact TP panel: only TP and Set TP buttons.
local TPPanel=New("Frame",Screen,{Name="TPPanel",Size=UDim2.fromOffset(112,96),Position=UDim2.new(0,72,0.5,24),BackgroundColor3=Color3.fromRGB(12,12,18),BackgroundTransparency=0.03,Visible=false})
Corner(TPPanel,10); Stroke(TPPanel,Config.Accent,1.5)
Label(TPPanel,"TP",13,UDim2.fromOffset(9,3),UDim2.new(1,-18,0,20),Enum.Font.GothamBold)
local TPButton=Button(TPPanel,"TP",UDim2.fromOffset(8,27),UDim2.new(1,-16,0,27)); local SetTPButton=Button(TPPanel,"Set TP",UDim2.fromOffset(8,61),UDim2.new(1,-16,0,27))
MakeDraggable(TPPanel,TPPanel)

local function SetToggleVisual(b,on)
    b.BackgroundColor3=on and Config.Accent or Color3.fromRGB(25,25,32)
    b.TextColor3=Color3.fromRGB(245,245,245)
end
local function AddToggle(parent,title,y,initial,callback)
    Label(parent,title,13,UDim2.fromOffset(12,y),UDim2.new(1,-105,0,28))
    local b=Button(parent,initial and "ON" or "OFF",UDim2.new(1,-75,0,y+1),UDim2.fromOffset(62,26))
    SetToggleVisual(b,initial)
    b.MouseButton1Click:Connect(function() initial=not initial; SetToggleVisual(b,initial); b.Text=initial and "ON" or "OFF"; callback(initial) end)
    return b
end
local function AddSlider(parent,title,y,minv,maxv,value,callback)
    Label(parent,title,11,UDim2.fromOffset(12,y),UDim2.fromOffset(78,24))
    local val=Label(parent,tostring(value),12,UDim2.new(1,-48,0,y),UDim2.fromOffset(40,24)); val.TextXAlignment=Enum.TextXAlignment.Right
    local track=New("TextButton",parent,{Position=UDim2.fromOffset(95,y+8),Size=UDim2.new(1,-155,0,7),BackgroundColor3=Color3.fromRGB(55,55,65),Text="",AutoButtonColor=false}); Corner(track,4)
    local fill=New("Frame",track,{Size=UDim2.new((value-minv)/(maxv-minv),0,1,0),BackgroundColor3=Config.Accent}); Corner(fill,4)
    local dragging=false
    local function update(x)
        local p=math.clamp((x-track.AbsolutePosition.X)/math.max(track.AbsoluteSize.X,1),0,1); local n=math.floor(minv+(maxv-minv)*p+0.5)
        fill.Size=UDim2.new(p,0,1,0); val.Text=tostring(n); callback(n)
    end
    track.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=true; update(i.Position.X) end end)
    Track(UserInputService.InputChanged:Connect(function(i) if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then update(i.Position.X) end end))
    Track(UserInputService.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end end))
end

-- Player movement features
local OriginalCollision = {}
local function SetNoclip(on) State.Noclip=on end
Track(RunService.Stepped:Connect(function()
    local ch=LocalPlayer.Character
    if State.Noclip and ch then
        for _,p in ipairs(ch:GetDescendants()) do
            if p:IsA("BasePart") then
                if OriginalCollision[p]==nil then OriginalCollision[p]=p.CanCollide end
                p.CanCollide=false
            end
        end
    elseif not State.Noclip then
        for p,canCollide in pairs(OriginalCollision) do
            if p and p.Parent then p.CanCollide=canCollide end
            OriginalCollision[p]=nil
        end
    end
end))
local function ApplyMovement()
    local h=GetHumanoid(LocalPlayer); if not h then return end
    h.WalkSpeed=State.Speed and State.WalkSpeed or 16
    h.UseJumpPower=true; h.JumpPower=State.Jump and State.JumpPower or 50
end
Track(LocalPlayer.CharacterAdded:Connect(function() task.wait(0.5); ApplyMovement() end))
Track(UserInputService.JumpRequest:Connect(function()
    local h=GetHumanoid(LocalPlayer)
    if State.Fly then FlyUpUntil=os.clock()+0.35 end
    if h and State.InfiniteJump then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end))

-- Slow fall and flight use client-side forces; joystick direction comes from Humanoid.MoveDirection.
local FlyVelocity, FlyGyro, SlowFallForce
local function ClearFlight()
    if FlyVelocity then FlyVelocity:Destroy(); FlyVelocity=nil end
    if FlyGyro then FlyGyro:Destroy(); FlyGyro=nil end
end
local DescendHeld=false
local FlyUpUntil=0
local function StartFlight()
    local root=GetRoot(LocalPlayer); local h=GetHumanoid(LocalPlayer); if not root or not h then return end
    ClearFlight(); h.PlatformStand=false
    FlyVelocity=Instance.new("BodyVelocity"); FlyVelocity.MaxForce=Vector3.new(1e6,1e6,1e6); FlyVelocity.P=15000; FlyVelocity.Velocity=Vector3.zero; FlyVelocity.Parent=root
    FlyGyro=Instance.new("BodyGyro"); FlyGyro.MaxTorque=Vector3.new(1e6,1e6,1e6); FlyGyro.P=10000; FlyGyro.CFrame=Camera.CFrame; FlyGyro.Parent=root
end
Track(RunService.RenderStepped:Connect(function()
    local h=GetHumanoid(LocalPlayer); local root=GetRoot(LocalPlayer)
    if State.Fly and h and root then
        if not FlyVelocity or FlyVelocity.Parent~=root then StartFlight() end
        if FlyVelocity then
            local move=h.MoveDirection
            local horizontal=move*State.FlySpeed
            local vertical=DescendHeld and -State.FlySpeed or ((os.clock()<FlyUpUntil or h.Jump) and State.FlySpeed or 0)
            FlyVelocity.Velocity=Vector3.new(horizontal.X,vertical,horizontal.Z)
        end
        if FlyGyro then FlyGyro.CFrame=Camera.CFrame end
    else ClearFlight() end
    if State.SlowFall and h and root and not State.Fly and h:GetState()==Enum.HumanoidStateType.Freefall then
        root.AssemblyLinearVelocity=Vector3.new(root.AssemblyLinearVelocity.X,math.max(root.AssemblyLinearVelocity.Y,-8),root.AssemblyLinearVelocity.Z)
    end
end))

-- Small downward control while flying; normal Roblox joystick still controls direction.
local DownButton=Button(Screen,"▼",UDim2.new(1,-72,1,-155),UDim2.fromOffset(48,42)); DownButton.Name="FlyDown"; DownButton.Visible=false; DownButton.BackgroundColor3=Color3.fromRGB(20,20,28); DownButton.TextSize=18
DownButton.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then DescendHeld=true end end)
DownButton.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then DescendHeld=false end end)

-- ESP visuals: Highlight + Billboard labels + 2D box-like adornment. Skeleton beams use body-part attachments.
local function RemoveESP(plr)
    local entry=ESPObjects[plr]; if not entry then return end
    for _,obj in ipairs(entry) do pcall(function() obj:Destroy() end) end
    ESPObjects[plr]=nil
end
local function MakeBeam(parent,a,b,color)
    if not (a and b and a:IsA("BasePart") and b:IsA("BasePart")) then return nil end
    local at0=Instance.new("Attachment"); at0.Parent=a
    local at1=Instance.new("Attachment"); at1.Parent=b
    local beam=Instance.new("Beam"); beam.Attachment0=at0; beam.Attachment1=at1; beam.Width0=0.035; beam.Width1=0.035; beam.Color=ColorSequence.new(color); beam.FaceCamera=true; beam.Parent=parent
    return {at0,at1,beam}
end
local function BuildESP(plr)
    RemoveESP(plr); if plr==LocalPlayer then return end
    local ch=plr.Character; local root=ch and ch:FindFirstChild("HumanoidRootPart"); local head=ch and ch:FindFirstChild("Head")
    if not ch or not root then return end
    local list={}; ESPObjects[plr]=list
    local color=Config.Accent
    if State.HighlightESP then local hi=Instance.new("Highlight"); hi.Name="SVQ_Highlight"; hi.Adornee=ch; hi.FillColor=color; hi.OutlineColor=color; hi.FillTransparency=0.72; hi.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop; hi.Parent=Screen; table.insert(list,hi) end
    if State.NameESP or State.BoxESP then
        local bb=Instance.new("BillboardGui"); bb.Name="SVQ_PlayerTag"; bb.Adornee=root; bb.Size=UDim2.fromOffset(State.BoxESP and 90 or 150,State.BoxESP and 105 or 30); bb.StudsOffset=Vector3.new(0,3.1,0); bb.AlwaysOnTop=true; bb.Parent=Screen; table.insert(list,bb)
        if State.NameESP then local name=Instance.new("TextLabel"); name.BackgroundTransparency=1; name.Size=UDim2.new(1,0,0,24); name.Text=plr.DisplayName.." ("..plr.Name..")"; name.TextColor3=color; name.TextStrokeTransparency=0.35; name.Font=Enum.Font.GothamBold; name.TextSize=11; name.Parent=bb end
        if State.BoxESP then local box=Instance.new("Frame"); box.BackgroundTransparency=1; box.Size=UDim2.new(1,-8,1,-8); box.Position=UDim2.fromOffset(4,4); box.Parent=bb; local s=Instance.new("UIStroke"); s.Color=color; s.Thickness=1.5; s.Parent=box end
    end
    if State.SkeletonESP then
        local pairsList={{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},{"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},{"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},{"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},{"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},{"Torso","Left Leg"},{"Torso","Right Leg"}}
        for _,pair in ipairs(pairsList) do local a=ch:FindFirstChild(pair[1]); local b=ch:FindFirstChild(pair[2]); if a and b then local made=MakeBeam(Screen,a,b,color); if made then for _,o in ipairs(made) do table.insert(list,o) end end end end
    end
end
local function RefreshESP()
    for _,plr in ipairs(Players:GetPlayers()) do if plr~=LocalPlayer then if State.BoxESP or State.HighlightESP or State.SkeletonESP or State.NameESP then BuildESP(plr) else RemoveESP(plr) end end end
end
Track(Players.PlayerAdded:Connect(function(plr) plr.CharacterAdded:Connect(function() task.wait(0.6); RefreshESP() end) end))
Track(Players.PlayerRemoving:Connect(RemoveESP))
for _,plr in ipairs(Players:GetPlayers()) do if plr~=LocalPlayer then plr.CharacterAdded:Connect(function() task.wait(0.6); RefreshESP() end) end end

-- TP mini-panel
SetTPButton.MouseButton1Click:Connect(function() local root=GetRoot(LocalPlayer); if root then State.SavedCFrame=root.CFrame; SetTPButton.Text="Saved!"; task.delay(0.8,function() if SetTPButton.Parent then SetTPButton.Text="Set TP" end end) end end)
TPButton.MouseButton1Click:Connect(function() local root=GetRoot(LocalPlayer); if root and State.SavedCFrame then root.CFrame=State.SavedCFrame+Vector3.new(0,3,0) end end)

local function ApplyAccent()
    MainStroke.Color=Config.Accent; MainGlow.Color=Config.Accent; LogoStroke.Color=Config.Accent; LogoGlow.Color=Config.Accent
    for _,o in ipairs(Header:GetChildren()) do if o:IsA("Frame") and o.Size.Y.Offset==1 then o.BackgroundColor3=Config.Accent end end
    for _,o in ipairs(TPPanel:GetChildren()) do if o:IsA("UIStroke") then o.Color=Config.Accent end end
    for _,nav in ipairs(Navigation) do if nav.Name==CurrentPage then nav.BackgroundColor3=Config.Accent end end
    RefreshESP()
end
local function ApplyTransparency()
    Main.BackgroundTransparency=Config.MenuTransparency; Header.BackgroundTransparency=Config.MenuTransparency; Sidebar.BackgroundTransparency=Config.MenuTransparency
    Logo.BackgroundTransparency=Config.LogoTransparency; Logo.TextTransparency=Config.LogoTransparency
    LogoStroke.Transparency=Config.Glow and 0 or 0.8; LogoGlow.Transparency=Config.Glow and 0.65 or 1; MainGlow.Transparency=Config.Glow and 0.75 or 1
end

local GameName="Detecting..."
task.spawn(function() local ok,info=pcall(function() return MarketplaceService:GetProductInfo(PlaceId,Enum.InfoType.Asset) end); if ok and info and info.Name then GameName=info.Name else GameName="Place "..tostring(PlaceId) end end)
local function HeaderText(parent,title,sub)
    Label(parent,title,21,UDim2.fromOffset(5,0),UDim2.new(1,-10,0,32),Enum.Font.GothamBold)
    if sub then local l=Label(parent,sub,11,UDim2.fromOffset(7,31),UDim2.new(1,-12,0,22)); l.TextColor3=Color3.fromRGB(160,160,170) end
end
local function ShowPage(name)
    CurrentPage=name; ClearContent()
    if name=="Home" then
        HeaderText(Content,"Welcome to SuperVipQuo","Compact Roblox utility interface")
        local c=Card(Content,UDim2.fromOffset(5,65),UDim2.new(1,-10,0,115))
        Label(c,"Game Detection",14,UDim2.fromOffset(13,7),UDim2.new(1,-26,0,22),Enum.Font.GothamBold)
        Label(c,"Game: "..GameName,11,UDim2.fromOffset(13,32),UDim2.new(1,-26,0,18))
        Label(c,"Place ID: "..tostring(PlaceId),11,UDim2.fromOffset(13,53),UDim2.new(1,-26,0,18))
        Label(c,"Universe ID: "..tostring(UniverseId),11,UDim2.fromOffset(13,74),UDim2.new(1,-26,0,18))
        Label(c,"Mode: "..GameMode.."  |  "..GameStatus,10,UDim2.fromOffset(13,93),UDim2.new(1,-26,0,17)).TextColor3=IsCorrectGame and Color3.fromRGB(100,230,140) or Color3.fromRGB(255,100,100)
    elseif name=="Player" then
        HeaderText(Content,"Player","Movement, flight and teleport controls")
        local left=Card(Content,UDim2.fromOffset(4,58),UDim2.new(0.49,-5,1,-62))
        local right=Card(Content,UDim2.new(0.51,2,0,58),UDim2.new(0.49,-5,1,-62))
        Label(left,"MOVEMENT",11,UDim2.fromOffset(10,7),UDim2.new(1,-20,0,20),Enum.Font.GothamBold).TextColor3=Config.Accent
        AddToggle(left,"Noclip",31,State.Noclip,SetNoclip)
        AddToggle(left,"WalkSpeed",61,State.Speed,function(v) State.Speed=v; ApplyMovement() end)
        AddSlider(left,"Speed",91,16,150,State.WalkSpeed,function(v) State.WalkSpeed=v; ApplyMovement() end)
        AddToggle(left,"Jump Power",123,State.Jump,function(v) State.Jump=v; ApplyMovement() end)
        AddSlider(left,"Jump",153,50,150,State.JumpPower,function(v) State.JumpPower=v; ApplyMovement() end)
        AddToggle(left,"Infinite Jump",185,State.InfiniteJump,function(v) State.InfiniteJump=v end)
        AddToggle(left,"Slow Fall",215,State.SlowFall,function(v) State.SlowFall=v end)
        Label(right,"FLIGHT & TELEPORT",11,UDim2.fromOffset(10,7),UDim2.new(1,-20,0,20),Enum.Font.GothamBold).TextColor3=Config.Accent
        AddToggle(right,"Mobile Fly",31,State.Fly,function(v) State.Fly=v; DownButton.Visible=v; if v then StartFlight() else ClearFlight() end end)
        AddSlider(right,"Fly Speed",61,10,150,State.FlySpeed,function(v) State.FlySpeed=v end)
        AddToggle(right,"Show TP Panel",93,State.TPPanel,function(v) State.TPPanel=v; TPPanel.Visible=v end)
        local count=Label(right,"Players in server: "..tostring(#Players:GetPlayers()),11,UDim2.fromOffset(10,128),UDim2.new(1,-20,0,20),Enum.Font.GothamBold)
        local selected=Label(right,"Selected: none",10,UDim2.fromOffset(10,151),UDim2.new(1,-20,0,18)); selected.TextColor3=Color3.fromRGB(170,170,180)
        local list=New("ScrollingFrame",right,{Position=UDim2.fromOffset(9,174),Size=UDim2.new(1,-18,0,76),BackgroundColor3=Color3.fromRGB(17,17,23),BorderSizePixel=0,ScrollBarThickness=3,CanvasSize=UDim2.new(0,0,0,0)})
        Corner(list,7); local layout=New("UIListLayout",list,{Padding=UDim.new(0,3),SortOrder=Enum.SortOrder.Name})
        local function RefreshPlayers()
            if not list.Parent then return end
            for _,x in ipairs(list:GetChildren()) do if x:IsA("TextButton") then x:Destroy() end end
            local others={}; for _,p in ipairs(Players:GetPlayers()) do if p~=LocalPlayer then table.insert(others,p) end end
            count.Text="Players in server: "..tostring(#Players:GetPlayers())
            for _,p in ipairs(others) do
                local b=Button(list,p.DisplayName.."  (@"..p.Name..")",UDim2.new(),UDim2.new(1,-5,0,25)); b.TextXAlignment=Enum.TextXAlignment.Left; b.TextSize=10
                b.MouseButton1Click:Connect(function() State.SelectedPlayer=p; selected.Text="Selected: "..p.Name; for _,q in ipairs(list:GetChildren()) do if q:IsA("TextButton") then q.BackgroundColor3=Color3.fromRGB(25,25,32) end end; b.BackgroundColor3=Config.Accent end)
            end
            task.defer(function() list.CanvasSize=UDim2.fromOffset(0,layout.AbsoluteContentSize.Y+4) end)
        end
        RefreshPlayers(); Track(Players.PlayerAdded:Connect(RefreshPlayers)); Track(Players.PlayerRemoving:Connect(function(p) if State.SelectedPlayer==p then State.SelectedPlayer=nil; selected.Text="Selected: none" end; RefreshPlayers() end))
        local tpPlayer=Button(right,"Teleport to Player",UDim2.new(0,9,1,-36),UDim2.new(1,-18,0,28)); tpPlayer.BackgroundColor3=Config.Accent
        tpPlayer.MouseButton1Click:Connect(function() local target=GetRoot(State.SelectedPlayer); local root=GetRoot(LocalPlayer); if target and root then root.CFrame=target.CFrame*CFrame.new(0,0,3) end end)
    elseif name=="Visual" then
        HeaderText(Content,"Visual","Player ESP options")
        local c=Card(Content,UDim2.fromOffset(5,60),UDim2.new(1,-10,1,-65))
        Label(c,"ESP OPTIONS",11,UDim2.fromOffset(12,8),UDim2.new(1,-24,0,20),Enum.Font.GothamBold).TextColor3=Config.Accent
        AddToggle(c,"Highlight ESP",32,State.HighlightESP,function(v) State.HighlightESP=v; RefreshESP() end)
        AddToggle(c,"Box ESP",64,State.BoxESP,function(v) State.BoxESP=v; RefreshESP() end)
        AddToggle(c,"Skeleton ESP",96,State.SkeletonESP,function(v) State.SkeletonESP=v; RefreshESP() end)
        AddToggle(c,"Name ESP",128,State.NameESP,function(v) State.NameESP=v; RefreshESP() end)
        local note=Label(c,"ESP is client-side and depends on locally streamed character parts.",10,UDim2.fromOffset(12,171),UDim2.new(1,-24,0,35)); note.TextColor3=Color3.fromRGB(160,160,170); note.TextWrapped=true
    elseif name=="Settings" then
        HeaderText(Content,"Settings","Customize your interface")
        local c=Card(Content,UDim2.fromOffset(5,58),UDim2.new(1,-10,1,-62))
        Label(c,"APPEARANCE",11,UDim2.fromOffset(12,7),UDim2.new(1,-24,0,20),Enum.Font.GothamBold).TextColor3=Config.Accent
        AddSlider(c,"Menu Transparency",31,0,100,math.floor(Config.MenuTransparency*100),function(v) Config.MenuTransparency=v/100; ApplyTransparency() end)
        AddSlider(c,"Logo Transparency",63,0,100,math.floor(Config.LogoTransparency*100),function(v) Config.LogoTransparency=v/100; ApplyTransparency() end)
        Label(c,"Accent color",11,UDim2.fromOffset(12,96),UDim2.fromOffset(100,22))
        local colors={Color3.fromRGB(255,20,45),Color3.fromRGB(0,140,255),Color3.fromRGB(155,50,255),Color3.fromRGB(0,210,130),Color3.fromRGB(255,150,0),Color3.fromRGB(255,220,0)}
        for i,col in ipairs(colors) do local sw=Button(c,"",UDim2.fromOffset(112+(i-1)*35,96),UDim2.fromOffset(25,24)); sw.BackgroundColor3=col; sw.MouseButton1Click:Connect(function() Config.Accent=col; ApplyAccent() end) end
        AddToggle(c,"Glow",128,Config.Glow,function(v) Config.Glow=v; ApplyTransparency() end)
        local reset=Button(c,"Reset UI",UDim2.fromOffset(12,166),UDim2.fromOffset(105,28)); reset.MouseButton1Click:Connect(function() Config.MenuTransparency=Default.MenuTransparency; Config.LogoTransparency=Default.LogoTransparency; Config.Accent=Default.Accent; Config.Glow=Default.Glow; ApplyAccent(); ApplyTransparency(); ShowPage("Settings") end)
    elseif name=="Info" then
        HeaderText(Content,"Information","About this interface")
        local c=Card(Content,UDim2.fromOffset(5,60),UDim2.new(1,-10,0,120))
        Label(c,"SuperVipQuo v1.1.0",16,UDim2.fromOffset(13,12),UDim2.new(1,-26,0,25),Enum.Font.GothamBold)
        Label(c,"Created by Quirante",12,UDim2.fromOffset(13,45),UDim2.new(1,-26,0,20))
        Label(c,"Client-side utility interface",11,UDim2.fromOffset(13,72),UDim2.new(1,-26,0,20)).TextColor3=Color3.fromRGB(160,160,170)
    else
        HeaderText(Content,name,"No options available in this section yet.")
    end
    ApplyAccent()
end

local pages={"Home","Player","Combat","Visual","Settings","Info"}
for i,name in ipairs(pages) do
    local nav=Button(Sidebar,name,UDim2.fromOffset(7,8+(i-1)*39),UDim2.new(1,-14,0,32)); nav.Name=name; nav.TextXAlignment=Enum.TextXAlignment.Left; nav.TextSize=12
    table.insert(Navigation,nav)
    nav.MouseButton1Click:Connect(function() for _,n in ipairs(Navigation) do n.BackgroundTransparency=1 end; nav.BackgroundTransparency=0.1; ShowPage(name) end)
end
local Open=false; local Busy=false; local OriginalSize=UDim2.fromOffset(600,360)
local function ToggleMenu()
    if Busy then return end; Busy=true; Open=not Open
    if Open then Main.Visible=true; Main.Size=UDim2.fromOffset(0,0); local t=TweenService:Create(Main,TweenInfo.new(0.22,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=OriginalSize}); t:Play(); t.Completed:Wait()
    else local t=TweenService:Create(Main,TweenInfo.new(0.16,Enum.EasingStyle.Quad),{Size=UDim2.fromOffset(0,0)}); t:Play(); t.Completed:Wait(); Main.Visible=false; Main.Size=OriginalSize end
    Busy=false
end
Logo.MouseButton1Click:Connect(ToggleMenu); Close.MouseButton1Click:Connect(ToggleMenu); Minimize.MouseButton1Click:Connect(ToggleMenu)

ShowPage("Home"); Navigation[1].BackgroundTransparency=0.1; ApplyAccent(); ApplyTransparency()
print("[SuperVipQuo] GUI loaded | PlaceId="..tostring(PlaceId).." | UniverseId="..tostring(UniverseId))

-- Cleanup when GUI is removed.
Screen.Destroying:Connect(function()
    ClearFlight()
    for plr in pairs(ESPObjects) do RemoveESP(plr) end
    for _,c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
end)
