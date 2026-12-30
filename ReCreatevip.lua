-- ============================================================================
--  ReCreate by Quirante  (ReCreatevip.lua)
--  Standalone Client LocalScript — Purple & White Compact Edition
--  Set ALLOWED_GAME_ID = 0 for Universal (works in every Roblox game),
--  or replace 0 with your specific PlaceId / GameId to restrict.
-- ============================================================================

local ALLOWED_GAME_ID = 0 -- <-- Change 0 to your Game ID / Place ID here!
if ALLOWED_GAME_ID ~= 0 and game.GameId ~= ALLOWED_GAME_ID and game.PlaceId ~= ALLOWED_GAME_ID then
    return
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    warn("[ReCreate] Must run as a client LocalScript.")
    return
end
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Clean up any prior instance on re-execute
if type(_G.__ReCreateCleanup) == "function" then
    pcall(_G.__ReCreateCleanup)
end
local oldGui = PlayerGui:FindFirstChild("ReCreateUI")
if oldGui then oldGui:Destroy() end
local oldHl = workspace:FindFirstChild("ReCreateHighlights")
if oldHl then oldHl:Destroy() end

-- Connection & lifecycle tracking
local connections = {}
local unloaded = false
local function track(conn)
    if conn then table.insert(connections, conn) end
    return conn
end

-- Runtime State (ALL toggles start OFF by default!)
local state = {
    -- Main
    infiniteJump = false,
    speedOn = false,
    speed = 25, -- Default speed = 25
    fly = false,
    noclip = false,
    slowFall = false,
    swim = false,
    float = false,
    freeCam = false,
    night = false,
    day = false,
    forceThirdPerson = false,
    forceFirstPerson = false,
    antiFling = false,
    flingOn = false,
    clickTpTool = false,
    detectTool = false,
    grabTool = false,

    -- Mini-GUI visibility
    espMenu = false,
    espHighlights = false,
    espSkeleton = false,
    espName = false,
    espDistance = false,
    mapOn = false,
    mapListOpen = false,
    gotoMenu = false,
    tpMenu = false,
    grabMenu = false,

    -- Camera Lock
    camLock = false,
    camClosest = true,
    camRandom = false,
    showFov = true,
    fovRadius = 75,
    camSmoothness = 0.25,
    camMaxDist = 150,
    camTargetName = "None",
    camTargetPlayer = nil,

    -- Teleport Waypoint
    savedTpCFrame = nil,

    -- Grab Tool Physics
    grabActive = false,
    grabLocked = false,
    grabOrbit = false,
    grabSteady = false,
    grabLow = false,
    grabRotateSpin = false,
    grabHeight = 3.2,
    grabDist = 11,
    grabYaw = 0,
    grabPitch = 0,

    -- Troll
    selectedTrollPlayer = nil,
    activeTrollMode = nil,
    trollRunning = false,

    -- Mobile Fly buttons
    mobileUp = false,
    mobileDown = false,
    mobileBoost = false,
}

-- Purple & White Theme (matches Photo 2)
local BG_DARK   = Color3.fromRGB(9, 7, 15)
local BG_CELL   = Color3.fromRGB(18, 14, 28)
local BG_INPUT  = Color3.fromRGB(13, 10, 22)
local PURPLE    = Color3.fromRGB(155, 48, 255)
local PURPLE_HI = Color3.fromRGB(180, 95, 255)
local PURPLE_LO = Color3.fromRGB(104, 34, 185)
local BORDER    = Color3.fromRGB(115, 50, 195)
local WHITE     = Color3.fromRGB(252, 250, 255)
local MUTED     = Color3.fromRGB(185, 172, 212)
local GREEN_OK  = Color3.fromRGB(45, 230, 110)
local RED_WARN  = Color3.fromRGB(255, 68, 92)
local YELLOW    = Color3.fromRGB(255, 220, 50)

-- Grouped UI & Runtime Tables (keeps top-level local count tiny!)
local ui = {
    gui = nil, main = nil, content = nil, header = nil, ghostBadge = nil,
    tabButtons = {}, tabIndicators = {}, pages = {},
    mainToggles = {}, trollButtons = {},
    espPanel = nil, tpPanel = nil, gotoPanel = nil, gotoList = nil,
    grabPanel = nil, grabBtns = {},
    detectPanel = nil, detectLabels = {}, detectDistBar = nil, detectDistLabel = nil,
    mapWrap = nil, mapCircle = nil, mapFooter = nil, mapListPanel = nil, mapListScroll = nil,
    fovCircle = nil, mobileFlyPad = nil,
    trollPlayerScroll = nil, trollCountLabel = nil, trollActionBtn = nil,
    lockTargetLabel = nil, infoStatsLabel = nil, speedBox = nil,
}

local gadgets = {
    clickTpTool = nil, clickTpConn = nil,
    detectTool = nil, detectConns = {},
    grabTool = nil, grabConns = {},
    grabbedBlocks = {}, -- array of { part, box, lockedPos }
    walkSpeedOrig = 16,
    origLighting = nil,
    origCamPerspective = nil,
    freeCamPos = nil,
    freeCamYaw = 0,
    freeCamPitch = 0,
    lastFlingSafePos = nil,
    trollPhase = 0,
    mapDots = {},
    espPlayers = {},
    espSkeletons = {},
    restoreAll = nil,
    refreshPlayerLists = nil,
    applySpeed = nil,
    stopFreeCam = nil,
    syncGrabButtons = nil,
}

local highlightFolder = Instance.new("Folder")
highlightFolder.Name = "ReCreateHighlights"
highlightFolder.Parent = workspace

-- ============================================================================
--  Core Helper Functions
-- ============================================================================
local function make(className, props, parent)
    local inst = Instance.new(className)
    for k, v in pairs(props or {}) do
        inst[k] = v
    end
    inst.Parent = parent
    return inst
end

local function corner(parent, r)
    return make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, parent)
end

local function stroke(parent, color, thick, trans)
    return make("UIStroke", {
        Color = color or PURPLE,
        Thickness = thick or 1.4,
        Transparency = trans or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function label(parent, text, size, pos, textSize, color, bold)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Size = size,
        Position = pos,
        Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,
        Text = text,
        TextColor3 = color or WHITE,
        TextSize = textSize or 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
end

local function getCamera() return workspace.CurrentCamera end
local function getChar() return LocalPlayer.Character end
local function getHum()
    local c = LocalPlayer.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function getRoot()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function isPlayerChar(inst)
    if not inst then return false end
    local m = inst:FindFirstAncestorOfClass("Model")
    return m ~= nil and Players:GetPlayerFromCharacter(m) ~= nil
end

-- Pure Luau Vector Ghost Icon (cute rounded white ghost matching Photo 2!)
local function drawGhost(parent, size)
    local sz = size or 22
    local box = make("Frame", {
        Name = "GhostIcon",
        Size = UDim2.fromOffset(sz, sz),
        BackgroundTransparency = 1,
    }, parent)
    -- Rounded white ghost body
    local body = make("Frame", {
        Size = UDim2.fromOffset(math.floor(sz * 0.72), math.floor(sz * 0.72)),
        Position = UDim2.new(0.5, 0, 0.44, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
    }, box)
    corner(body, math.floor(sz * 0.36))
    -- Lower skirt
    local skirt = make("Frame", {
        Size = UDim2.fromOffset(math.floor(sz * 0.72), math.floor(sz * 0.24)),
        Position = UDim2.new(0.5, 0, 0.70, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
    }, box)
    -- 3 scalloped ghost feet
    for i, xOff in ipairs({ 0.24, 0.50, 0.76 }) do
        make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.22), math.floor(sz * 0.22)),
            Position = UDim2.fromScale(xOff, 0.80),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = WHITE,
            BorderSizePixel = 0,
        }, box)
    end
    -- Two cute dark eyes
    for _, ex in ipairs({ 0.37, 0.63 }) do
        local eye = make("Frame", {
            Size = UDim2.fromOffset(math.max(2, math.floor(sz * 0.12)), math.max(2, math.floor(sz * 0.15))),
            Position = UDim2.fromScale(ex, 0.42),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = BG_DARK,
            BorderSizePixel = 0,
        }, box)
        corner(eye, 99)
    end
    return box
end

-- Simple Crisp Person Icon for Player List rows (matches Photo 2!)
local function drawUserGlyph(parent, size)
    local sz = size or 16
    local box = make("Frame", { Size = UDim2.fromOffset(sz, sz), BackgroundTransparency = 1 }, parent)
    local head = make("Frame", {
        Size = UDim2.fromOffset(math.floor(sz * 0.38), math.floor(sz * 0.38)),
        Position = UDim2.new(0.5, 0, 0.30, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
    }, box)
    corner(head, 99)
    local torso = make("Frame", {
        Size = UDim2.fromOffset(math.floor(sz * 0.72), math.floor(sz * 0.36)),
        Position = UDim2.new(0.5, 0, 0.78, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
    }, box)
    corner(torso, 99)
    return box
end

-- Click-vs-Drag helper (PC & Mobile friendly)
local function makeDraggable(handle, targetFrame, onMoved)
    local dragging, dragStart, startPos, moved = false, nil, nil, false
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = input.Position
            startPos = targetFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            if d.Magnitude > 6 and not moved then
                moved = true
                if onMoved then onMoved(true) end
            end
            targetFrame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end
    end))
end

-- Standard Tile Button (NO ON/OFF text — tap turns glowing purple ON, tap again turns dark OFF!)
local function makeTileBtn(parent, text, size, pos, callback, textSize)
    local active = false
    local btn = make("TextButton", {
        Size = size,
        Position = pos,
        BackgroundColor3 = BG_CELL,
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = WHITE,
        TextSize = textSize or 11,
        Font = Enum.Font.GothamSemibold,
        TextWrapped = true,
        AutoButtonColor = false,
    }, parent)
    corner(btn, 7)
    local st = stroke(btn, BORDER, 1.2, 0.12)

    local ctrl = {}
    function ctrl.set(val, silent)
        active = val == true
        btn.BackgroundColor3 = active and PURPLE or BG_CELL
        st.Color = active and PURPLE_HI or BORDER
        st.Thickness = active and 1.6 or 1.2
        if not silent and callback then callback(active) end
    end
    function ctrl.get() return active end
    function ctrl.toggle(silent) ctrl.set(not active, silent) end

    btn.MouseButton1Click:Connect(function()
        ctrl.toggle(false)
    end)
    return btn, ctrl
end

-- Compact Purple Pill Toggle (NO ON/OFF text — matches ESP panel in Photo 2!)
local function makeMiniPill(parent, callback, initial)
    local isOn = initial == true
    local btn = make("TextButton", {
        Size = UDim2.fromOffset(34, 17),
        Position = UDim2.new(1, -38, 0.5, -8.5),
        BackgroundColor3 = isOn and PURPLE or Color3.fromRGB(46, 36, 68),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, parent)
    corner(btn, 9)
    local knob = make("Frame", {
        Size = UDim2.fromOffset(13, 13),
        Position = isOn and UDim2.new(1, -15, 0.5, -6.5) or UDim2.fromOffset(2, 2),
        BackgroundColor3 = isOn and PURPLE_HI or Color3.fromRGB(140, 118, 175),
        BorderSizePixel = 0,
    }, btn)
    corner(knob, 99)

    local ctrl = {}
    function ctrl.set(val, silent)
        isOn = val == true
        btn.BackgroundColor3 = isOn and PURPLE or Color3.fromRGB(46, 36, 68)
        knob.BackgroundColor3 = isOn and PURPLE_HI or Color3.fromRGB(140, 118, 175)
        knob.Position = isOn and UDim2.new(1, -15, 0.5, -6.5) or UDim2.fromOffset(2, 2)
        if not silent and callback then callback(isOn) end
    end
    function ctrl.get() return isOn end
    btn.MouseButton1Click:Connect(function()
        ctrl.set(not isOn, false)
    end)
    return ctrl
end

-- Small Draggable Mini-GUI Factory (all floating panels share the exact Purple & White look!)
local function createMiniPanel(name, titleText, width, height, pos, parent)
    local panel = make("Frame", {
        Name = name,
        Size = UDim2.fromOffset(width, height),
        Position = pos,
        BackgroundColor3 = BG_DARK,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 12,
    }, parent)
    corner(panel, 11)
    stroke(panel, PURPLE, 1.8, 0)

    local head = make("Frame", {
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        ZIndex = 13,
    }, panel)
    makeDraggable(head, panel)
    label(head, titleText, UDim2.new(1, -30, 1, 0), UDim2.fromOffset(8, 0), 12, WHITE, true).ZIndex = 14

    local closeBtn = make("TextButton", {
        Size = UDim2.fromOffset(20, 20),
        Position = UDim2.new(1, -23, 0, 2),
        BackgroundTransparency = 1,
        Text = "×",
        TextColor3 = WHITE,
        TextSize = 15,
        Font = Enum.Font.GothamBold,
        ZIndex = 14,
    }, head)
    return panel, head, closeBtn
end

-- ============================================================================
--  ScreenGui Root & FOV Circle Overlay
-- ============================================================================
ui.gui = make("ScreenGui", {
    Name = "ReCreateUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, PlayerGui)

ui.fovCircle = make("Frame", {
    Name = "FovCircle",
    Size = UDim2.fromOffset(state.fovRadius * 2, state.fovRadius * 2),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 3,
}, ui.gui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, ui.fovCircle)
stroke(ui.fovCircle, PURPLE_HI, 1.5, 0.12)

-- ============================================================================
--  Character Movement, Fly (Superhero, NOT Frozen!), Float, Slow Fall, Swim, FreeCam
-- ============================================================================
local updatingSpeed = false
gadgets.applySpeed = function()
    local hum = getHum()
    if not hum then return end
    updatingSpeed = true
    local target = state.speedOn and math.clamp(state.speed, 1, 500) or 16
    if hum.WalkSpeed ~= target then hum.WalkSpeed = target end
    updatingSpeed = false
end

-- Infinite Jump
track(UserInputService.JumpRequest:Connect(function()
    if not state.infiniteJump then return end
    local hum = getHum()
    if hum and hum.Health > 0 and hum:GetState() ~= Enum.HumanoidStateType.Dead then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end))

-- Noclip step + Superhero Fly + Float + Slow Fall + Swim + Anti-Fling + Fling (Free Movement!)
track(RunService.Stepped:Connect(function()
    local char = getChar()
    local hum = getHum()
    local root = getRoot()

    -- Noclip
    if state.noclip and char then
        for _, obj in ipairs(char:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" and obj.CanCollide then
                obj.CanCollide = false
            end
        end
    end

    -- Anti-Fling (other players' colliders non-solid locally + stop seat/spin)
    if state.antiFling and not state.flingOn then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                for _, obj in ipairs(p.Character:GetDescendants()) do
                    if obj:IsA("BasePart") and obj.CanCollide then
                        obj.CanCollide = false
                    end
                end
            end
        end
        if hum and root and not state.fly then
            if hum.Sit then hum.Sit = false end
            if hum.PlatformStand then hum.PlatformStand = false end
            if root.AssemblyAngularVelocity.Magnitude > 35 then
                root.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end
end))

track(RunService.Heartbeat:Connect(function(dt)
    local char = getChar()
    local hum = getHum()
    local root = getRoot()
    local cam = getCamera()
    if not hum or not root or hum.Health <= 0 then return end

    -- Fling with FULL FREE MOVEMENT (pure rotational spin, zero self linear fling!)
    if state.flingOn then
        local pos = root.Position
        local look = root.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude > 0.01 then
            root.CFrame = CFrame.lookAt(pos, pos + flat.Unit)
        end
        local moveHoriz = Vector3.new(hum.MoveDirection.X * hum.WalkSpeed, root.AssemblyLinearVelocity.Y, hum.MoveDirection.Z * hum.WalkSpeed)
        root.AssemblyLinearVelocity = moveHoriz
        root.AssemblyAngularVelocity = Vector3.new(0, 99999, 0)
    end

    -- Superhero Fly (smooth 3D flight — character stays animated & NEVER freezes!)
    if state.fly and cam then
        hum.PlatformStand = false
        hum.AutoRotate = false
        local camCF = cam.CFrame
        local dir = Vector3.zero
        local look = camCF.LookVector
        local right = camCF.RightVector
        local up = Vector3.new(0, 1, 0)

        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += look end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= look end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += right end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= right end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) or state.mobileUp then dir += up end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.Q) or state.mobileDown then dir -= up end

        -- Mobile thumbstick movement seamlessly blends with camera look direction
        if hum.MoveDirection.Magnitude > 0.05 then
            local flatLook = Vector3.new(look.X, 0, look.Z)
            local flatRight = Vector3.new(right.X, 0, right.Z)
            if flatLook.Magnitude > 0.01 then flatLook = flatLook.Unit end
            if flatRight.Magnitude > 0.01 then flatRight = flatRight.Unit end
            local fwdDot = hum.MoveDirection:Dot(flatLook)
            local sideDot = hum.MoveDirection:Dot(flatRight)
            dir += (look * fwdDot) + (right * sideDot)
        end

        local spd = math.clamp(state.speed, 20, 500) * (state.mobileBoost and 1.75 or 1.25)
        if dir.Magnitude > 0.05 then
            root.AssemblyLinearVelocity = dir.Unit * spd
            local flyTarget = CFrame.lookAt(root.Position, root.Position + dir.Unit) * CFrame.Angles(math.rad(-18), 0, 0)
            root.CFrame = root.CFrame:Lerp(flyTarget, math.min(1, dt * 10))
        else
            root.AssemblyLinearVelocity = Vector3.new(0, workspace.Gravity * dt, 0)
            local idleTarget = CFrame.lookAt(root.Position, root.Position + Vector3.new(look.X, 0, look.Z))
            root.CFrame = root.CFrame:Lerp(idleTarget, math.min(1, dt * 8))
        end
        root.AssemblyAngularVelocity = Vector3.zero
        return
    elseif not state.trollRunning then
        if not hum.AutoRotate then hum.AutoRotate = true end
    end

    -- Float (Hover & move freely in midair with full walk/run animation — NOT frozen!)
    if state.float then
        hum.PlatformStand = false
        local targetHoverY = root.Position.Y + 4.5
        local vy = math.clamp((targetHoverY - root.Position.Y) * 4, -12, 18)
        local move = hum.MoveDirection * math.max(state.speed, hum.WalkSpeed)
        root.AssemblyLinearVelocity = Vector3.new(move.X, vy + workspace.Gravity * dt, move.Z)
    -- Swim (Free 3D swimming in air using camera pitch + WASD/thumbstick!)
    elseif state.swim and cam then
        hum.PlatformStand = false
        local look = cam.CFrame.LookVector
        local right = cam.CFrame.RightVector
        local swimDir = Vector3.zero
        if hum.MoveDirection.Magnitude > 0.05 then
            local flatLook = Vector3.new(look.X, 0, look.Z)
            local flatRight = Vector3.new(right.X, 0, right.Z)
            if flatLook.Magnitude > 0.01 then flatLook = flatLook.Unit end
            if flatRight.Magnitude > 0.01 then flatRight = flatRight.Unit end
            swimDir += look * hum.MoveDirection:Dot(flatLook) + right * hum.MoveDirection:Dot(flatRight)
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) or state.mobileUp then swimDir += Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or state.mobileDown then swimDir -= Vector3.new(0, 1, 0) end
        if swimDir.Magnitude > 0.05 then
            root.AssemblyLinearVelocity = swimDir.Unit * math.max(state.speed, 28)
            root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, root.Position + swimDir.Unit) * CFrame.Angles(math.rad(-35), 0, 0), math.min(1, dt * 8))
        else
            root.AssemblyLinearVelocity = Vector3.new(0, workspace.Gravity * dt, 0)
        end
    -- Slow Fall (Feather-gentle descent!)
    elseif state.slowFall and not state.fly then
        local vel = root.AssemblyLinearVelocity
        if vel.Y < -10 then
            root.AssemblyLinearVelocity = Vector3.new(vel.X, -10, vel.Z)
        end
    end
end))

-- Lighting Helpers (Night & Day)
local function saveOrigLighting()
    if not gadgets.origLighting then
        gadgets.origLighting = {
            clockTime = Lighting.ClockTime,
            brightness = Lighting.Brightness,
            ambient = Lighting.Ambient,
            outdoorAmbient = Lighting.OutdoorAmbient,
            fogEnd = Lighting.FogEnd,
        }
    end
end

local function applyTimeOfDay(mode)
    saveOrigLighting()
    if mode == "Night" then
        Lighting.ClockTime = 0
        Lighting.Brightness = 1.2
        Lighting.Ambient = Color3.fromRGB(35, 32, 58)
        Lighting.OutdoorAmbient = Color3.fromRGB(30, 28, 52)
    elseif mode == "Day" then
        Lighting.ClockTime = 13.5
        Lighting.Brightness = 2.6
        Lighting.Ambient = Color3.fromRGB(165, 165, 175)
        Lighting.OutdoorAmbient = Color3.fromRGB(175, 175, 185)
    elseif gadgets.origLighting then
        Lighting.ClockTime = gadgets.origLighting.clockTime
        Lighting.Brightness = gadgets.origLighting.brightness
        Lighting.Ambient = gadgets.origLighting.ambient
        Lighting.OutdoorAmbient = gadgets.origLighting.outdoorAmbient
    end
end

-- Camera Perspective Override (Force 3rd / Force 1st)
local function applyPerspective(mode)
    if not gadgets.origCamPerspective then
        gadgets.origCamPerspective = {
            mode = LocalPlayer.CameraMode,
            minZoom = LocalPlayer.CameraMinZoomDistance,
            maxZoom = LocalPlayer.CameraMaxZoomDistance,
        }
    end
    state.forceThirdPerson = (mode == "Third")
    state.forceFirstPerson = (mode == "First")
    if mode == "Third" then
        LocalPlayer.CameraMode = Enum.CameraMode.Classic
        LocalPlayer.CameraMinZoomDistance = 10
        LocalPlayer.CameraMaxZoomDistance = math.max(24, gadgets.origCamPerspective.maxZoom)
    elseif mode == "First" then
        LocalPlayer.CameraMinZoomDistance = 0.5
        LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
    elseif gadgets.origCamPerspective then
        LocalPlayer.CameraMode = gadgets.origCamPerspective.mode
        LocalPlayer.CameraMinZoomDistance = gadgets.origCamPerspective.minZoom
        LocalPlayer.CameraMaxZoomDistance = gadgets.origCamPerspective.maxZoom
    end
end

-- Free Cam Engine
gadgets.stopFreeCam = function()
    state.freeCam = false
    local cam = getCamera()
    if cam then
        cam.CameraType = Enum.CameraType.Custom
        local hum = getHum()
        if hum then cam.CameraSubject = hum end
    end
    gadgets.applySpeed()
end

track(RunService.RenderStepped:Connect(function(dt)
    if not state.freeCam then return end
    local cam = getCamera()
    if not cam then return end
    if cam.CameraType ~= Enum.CameraType.Scriptable then
        cam.CameraType = Enum.CameraType.Scriptable
    end
    if not gadgets.freeCamPos then
        gadgets.freeCamPos = cam.CFrame.Position
        local rx, ry = cam.CFrame:ToEulerAnglesYXZ()
        gadgets.freeCamPitch = rx
        gadgets.freeCamYaw = ry
    end

    -- Right-click drag or touch drag rotates Free Cam
    if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        local delta = UserInputService:GetMouseDelta()
        gadgets.freeCamYaw -= delta.X * 0.0045
        gadgets.freeCamPitch = math.clamp(gadgets.freeCamPitch - delta.Y * 0.0045, -1.45, 1.45)
    end

    local rotCF = CFrame.Angles(gadgets.freeCamPitch, gadgets.freeCamYaw, 0)
    local move = Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += rotCF.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= rotCF.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += rotCF.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= rotCF.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.E) or UserInputService:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
    if UserInputService:IsKeyDown(Enum.KeyCode.Q) then move -= Vector3.new(0, 1, 0) end

    local spd = (UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and 120 or 55)
    if move.Magnitude > 0.01 then
        gadgets.freeCamPos += move.Unit * spd * dt
    end
    cam.CFrame = CFrame.new(gadgets.freeCamPos) * rotCF
end))

-- ============================================================================
--  Common Roblox Entity Detection Engine (Players, NPCs [Safe/Unsafe], Anomalies, Roles)
-- ============================================================================
local ROLE_WEAPONS = {
    Murderer = { "knife", "murderer", "blade", "dagger", "machete", "scythe" },
    Sheriff  = { "gun", "revolver", "pistol", "sheriff", "deagle", "magnum" },
    Imposter = { "imposter", "impostor", "sabotage", "killer", "traitor" },
}
local UNSAFE_NPC_KEYS = {
    "anomaly", "monster", "entity", "killer", "boss", "zombie", "enemy", "hostile",
    "chaser", "stalker", "demon", "beast", "hunter", "mimic", "seek", "figure",
    "rush", "ambush", "screech", "nextbot", "slender", "wendigo", "skinwalker",
    "ghost", "shadow", "creepy", "scary", "murder", "imposter", "creature", "mutant",
}
local ANOMALY_KEYS = {
    "anomaly", "monster", "entity", "creature", "beast", "demon", "stalker",
    "mimic", "nextbot", "seek", "figure", "rush", "ambush", "wendigo", "skinwalker", "slender",
}

local function hasMatchingTool(player, keywords)
    local function scan(container)
        if not container then return false end
        for _, item in ipairs(container:GetChildren()) do
            if item:IsA("Tool") then
                local nm = item.Name:lower()
                for _, kw in ipairs(keywords) do
                    if nm:find(kw, 1, true) then return true end
                end
            end
        end
        return false
    end
    if player.Character and scan(player.Character) then return true end
    return scan(player:FindFirstChildOfClass("Backpack"))
end

local function getPlayerRole(player)
    local attrRole = player:GetAttribute("Role") or player:GetAttribute("TeamRole") or player:GetAttribute("Class")
    if type(attrRole) == "string" and attrRole ~= "" then
        local low = attrRole:lower()
        if low:find("murder") then return "Murderer" end
        if low:find("sheriff") then return "Sheriff" end
        if low:find("impost") or low:find("killer") or low:find("traitor") then return "Imposter" end
    end
    local ls = player:FindFirstChild("leaderstats")
    if ls then
        for _, child in ipairs(ls:GetChildren()) do
            if child:IsA("StringValue") then
                local low = child.Value:lower()
                if low:find("murder") then return "Murderer" end
                if low:find("sheriff") then return "Sheriff" end
                if low:find("impost") then return "Imposter" end
            end
        end
    end
    if player.Team then
        local tn = player.Team.Name:lower()
        if tn:find("murder") then return "Murderer" end
        if tn:find("sheriff") then return "Sheriff" end
        if tn:find("impost") then return "Imposter" end
    end
    if hasMatchingTool(player, ROLE_WEAPONS.Murderer) then return "Murderer" end
    if hasMatchingTool(player, ROLE_WEAPONS.Sheriff) then return "Sheriff" end
    if hasMatchingTool(player, ROLE_WEAPONS.Imposter) then return "Imposter" end
    return nil
end

local function isUnsafeNameOrAttr(inst)
    if inst:GetAttribute("Hostile") == true or inst:GetAttribute("Unsafe") == true or inst:GetAttribute("Safe") == false then
        return true
    end
    if inst:GetAttribute("Safe") == true or inst:GetAttribute("Friendly") == true then
        return false
    end
    local nm = inst.Name:lower()
    for _, kw in ipairs(UNSAFE_NPC_KEYS) do
        if nm:find(kw, 1, true) then return true end
    end
    return false
end

local function isAnomalyModel(inst)
    for _, tag in ipairs({ "Anomaly", "Monster", "Entity", "Nextbot" }) do
        if CollectionService:HasTag(inst, tag) then return true end
    end
    local nm = inst.Name:lower()
    for _, kw in ipairs(ANOMALY_KEYS) do
        if nm:find(kw, 1, true) then return true end
    end
    return false
end

-- Scans workspace & players using standard Roblox conventions for Detection Tool & Map
local function scanGameEntities()
    local myRoot = getRoot()
    local myPos = myRoot and myRoot.Position or Vector3.zero
    local result = {
        players = {},       -- { player, pos, dist, role }
        npcs = {},          -- { model, pos, dist, safe }
        anomalies = {},     -- { model, pos, dist, safe }
        counts = { Player = 0, NPC = 0, Anomaly = 0, Imposter = 0, Murderer = 0, Sheriff = 0 },
        nearestDist = nil,  -- studs
    }

    local function noteDist(d)
        if not result.nearestDist or d < result.nearestDist then
            result.nearestDist = d
        end
    end

    -- 1. Players
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local pr = p.Character:FindFirstChild("HumanoidRootPart")
            local ph = p.Character:FindFirstChildOfClass("Humanoid")
            if pr and ph and ph.Health > 0 then
                local d = (pr.Position - myPos).Magnitude
                local role = getPlayerRole(p)
                table.insert(result.players, { player = p, name = p.DisplayName, pos = pr.Position, dist = d, role = role })
                result.counts.Player += 1
                if role and result.counts[role] ~= nil then
                    result.counts[role] += 1
                end
                noteDist(d)
            end
        end
    end

    -- 2. Workspace NPCs & Anomalies / Monsters (capped cleanly for smooth FPS)
    local seenModels = {}
    local scanned = 0
    for _, inst in ipairs(workspace:GetDescendants()) do
        scanned += 1
        if scanned > 900 then break end
        if inst:IsA("Model") and not seenModels[inst] and not isPlayerChar(inst) and inst ~= getChar() then
            local hum = inst:FindFirstChildOfClass("Humanoid")
            local hrp = inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart or inst:FindFirstChild("Head")
            if isAnomalyModel(inst) and hrp then
                seenModels[inst] = true
                local d = (hrp.Position - myPos).Magnitude
                table.insert(result.anomalies, { model = inst, name = inst.Name, pos = hrp.Position, dist = d, safe = not isUnsafeNameOrAttr(inst) })
                result.counts.Anomaly += 1
                noteDist(d)
            elseif hum and hum.Health > 0 and hrp then
                seenModels[inst] = true
                local d = (hrp.Position - myPos).Magnitude
                local safe = not isUnsafeNameOrAttr(inst)
                table.insert(result.npcs, { model = inst, name = inst.Name, pos = hrp.Position, dist = d, safe = safe })
                result.counts.NPC += 1
                noteDist(d)
            end
        elseif inst:IsA("BasePart") and not seenModels[inst] and not isPlayerChar(inst) and inst.Parent and inst.Parent ~= workspace then
            if isAnomalyModel(inst) and not inst:IsA("Terrain") and inst.Size.Magnitude > 2 then
                seenModels[inst] = true
                local d = (inst.Position - myPos).Magnitude
                table.insert(result.anomalies, { model = inst, name = inst.Name, pos = inst.Position, dist = d, safe = not isUnsafeNameOrAttr(inst) })
                result.counts.Anomaly += 1
                noteDist(d)
            end
        end
    end

    return result
end

-- Format distance cleanly from 1m up to 1km (e.g., "1m", "48m", "0.42km", "1.0km")
local function formatDist1mTo1km(studs)
    if not studs then return "--" end
    local meters = math.clamp(math.floor(studs * 0.28 + 0.5), 1, 1000)
    if meters >= 1000 then
        return "1km"
    elseif meters >= 100 then
        return string.format("%.2fkm", meters / 1000)
    end
    return tostring(meters) .. "m"
end

-- ============================================================================
--  Tools: Click TP Tool, Detect Tool, Grab Tool
-- ============================================================================
local function getBackpack() return LocalPlayer:FindFirstChildOfClass("Backpack") end

-- 1. Click TP Tool
local function removeClickTpTool()
    if gadgets.clickTpConn then pcall(function() gadgets.clickTpConn:Disconnect() end) gadgets.clickTpConn = nil end
    if gadgets.clickTpTool then gadgets.clickTpTool:Destroy() gadgets.clickTpTool = nil end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c and c:FindFirstChild("Click TP Tool") then c:FindFirstChild("Click TP Tool"):Destroy() end
    end
end

local function giveClickTpTool()
    removeClickTpTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", { Name = "Click TP Tool", RequiresHandle = false, ToolTip = "Tap/click anywhere to teleport" }, bp)
    make("Part", {
        Name = "Handle", Size = Vector3.new(0.3, 0.9, 0.3),
        Material = Enum.Material.Neon, Color = PURPLE, CanCollide = false, Massless = true,
    }, tool)
    gadgets.clickTpTool = tool
    gadgets.clickTpConn = tool.Activated:Connect(function()
        local root, cam = getRoot(), getCamera()
        if not root or not cam then return end
        local mp = UserInputService:GetMouseLocation()
        local ray = cam:ViewportPointToRay(mp.X, mp.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ig = {}
        if getChar() then table.insert(ig, getChar()) end
        params.FilterDescendantsInstances = ig
        local res = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
        local targetPos = res and res.Position or (ray.Origin + ray.Direction * 60)
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = CFrame.new(targetPos + Vector3.new(0, 3.2, 0))
    end)
end

-- 2. Detect Tool (opens small Detection panel while held!)
local function removeDetectTool()
    for _, c in ipairs(gadgets.detectConns) do pcall(function() c:Disconnect() end) end
    table.clear(gadgets.detectConns)
    if gadgets.detectTool then gadgets.detectTool:Destroy() gadgets.detectTool = nil end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c and c:FindFirstChild("Detect Tool") then c:FindFirstChild("Detect Tool"):Destroy() end
    end
    if ui.detectPanel then ui.detectPanel.Visible = false end
end

local function refreshDetectionPanel()
    if not ui.detectPanel or not ui.detectPanel.Visible then return end
    local scan = scanGameEntities()
    local c = scan.counts
    if ui.detectLabels.Player then
        ui.detectLabels.Player.Text = "Player: " .. tostring(c.Player)
    end
    if ui.detectLabels.NPC then
        ui.detectLabels.NPC.Text = "NPC: " .. tostring(c.NPC)
        ui.detectLabels.NPC.TextColor3 = c.NPC > 0 and WHITE or MUTED
    end
    if ui.detectLabels.NPCBadge then
        if c.NPC > 0 then
            local anyUnsafe = false
            for _, n in ipairs(scan.npcs) do if not n.safe then anyUnsafe = true break end end
            ui.detectLabels.NPCBadge.Text = anyUnsafe and "Unsafe" or "Safe"
            ui.detectLabels.NPCBadge.TextColor3 = anyUnsafe and RED_WARN or GREEN_OK
        else
            ui.detectLabels.NPCBadge.Text = ""
        end
    end
    if ui.detectLabels.Anomaly then
        ui.detectLabels.Anomaly.Text = "Anomaly: " .. tostring(c.Anomaly)
        ui.detectLabels.Anomaly.TextColor3 = c.Anomaly > 0 and RED_WARN or MUTED
    end
    if ui.detectLabels.AnomalyBadge then
        if c.Anomaly > 0 then
            local anySafe = false
            for _, a in ipairs(scan.anomalies) do if a.safe then anySafe = true break end end
            ui.detectLabels.AnomalyBadge.Text = anySafe and "Safe" or "Unsafe"
            ui.detectLabels.AnomalyBadge.TextColor3 = anySafe and GREEN_OK or RED_WARN
        else
            ui.detectLabels.AnomalyBadge.Text = ""
        end
    end
    if ui.detectLabels.Imposter then ui.detectLabels.Imposter.Text = "Imposter: " .. tostring(c.Imposter) end
    if ui.detectLabels.Murderer then ui.detectLabels.Murderer.Text = "Murderer: " .. tostring(c.Murderer) end
    if ui.detectLabels.Sheriff  then ui.detectLabels.Sheriff.Text  = "Sheriff: " .. tostring(c.Sheriff) end

    if ui.detectDistLabel and ui.detectDistBar then
        local dText = formatDist1mTo1km(scan.nearestDist)
        ui.detectDistLabel.Text = "Dist: " .. dText
        local ratio = scan.nearestDist and math.clamp(1 - (scan.nearestDist / 1200), 0.08, 1) or 0
        ui.detectDistBar.Size = UDim2.new(ratio, 0, 1, 0)
    end
end

local function giveDetectTool()
    removeDetectTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", { Name = "Detect Tool", RequiresHandle = false, ToolTip = "Hold to open Detection panel" }, bp)
    make("Part", {
        Name = "Handle", Size = Vector3.new(0.35, 0.7, 0.35),
        Material = Enum.Material.Neon, Color = PURPLE_HI, CanCollide = false, Massless = true,
    }, tool)
    gadgets.detectTool = tool

    table.insert(gadgets.detectConns, tool.Equipped:Connect(function()
        if ui.detectPanel then
            ui.detectPanel.Visible = true
            refreshDetectionPanel()
        end
    end))
    table.insert(gadgets.detectConns, tool.Unequipped:Connect(function()
        if ui.detectPanel then ui.detectPanel.Visible = false end
    end))
    table.insert(gadgets.detectConns, task.spawn(function()
        while not unloaded and gadgets.detectTool and gadgets.detectTool.Parent do
            refreshDetectionPanel()
            task.wait(0.35)
        end
    end))
end

-- 3. Grab Tool (ONLY single/disconnected/destroyed/unanchored blocks — Grab, Lock, Rotate, Move Up/Down, Orbit, Steady, Low, Fly!)
local function releaseAllGrabbed()
    for _, entry in ipairs(gadgets.grabbedBlocks) do
        if entry.box and entry.box.Parent then entry.box:Destroy() end
    end
    table.clear(gadgets.grabbedBlocks)
end

local function removeGrabTool()
    state.grabActive = false
    state.grabLocked = false
    state.grabOrbit = false
    state.grabSteady = false
    state.grabLow = false
    state.grabRotateSpin = false
    releaseAllGrabbed()
    for _, c in ipairs(gadgets.grabConns) do pcall(function() c:Disconnect() end) end
    table.clear(gadgets.grabConns)
    if gadgets.grabTool then gadgets.grabTool:Destroy() gadgets.grabTool = nil end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c and c:FindFirstChild("Grab Tool") then c:FindFirstChild("Grab Tool"):Destroy() end
    end
end

local function isLooseDestroyedBlock(inst)
    if not inst or not inst:IsA("BasePart") or inst:IsA("Terrain") then return false end
    if isPlayerChar(inst) or inst:IsA("Seat") or inst:IsA("VehicleSeat") then return false end
    if inst.Name == "ReCreateGrabPad" then return false end
    -- Only disconnected / destroyed / loose unanchored blocks (just like Natural Disaster Survival / Fling Things & People!)
    if inst.Anchored then return false end
    local s = inst.Size
    if s.X > 32 or s.Y > 32 or s.Z > 32 then return false end
    return true
end

local function isAlreadyGrabbed(part)
    for i, e in ipairs(gadgets.grabbedBlocks) do
        if e.part == part then return i end
    end
    return nil
end

local function grabLooseBlock(part)
    if not isLooseDestroyedBlock(part) then return false end
    if isAlreadyGrabbed(part) then return true end
    if #gadgets.grabbedBlocks >= 8 then return false end
    local box = make("SelectionBox", {
        Adornee = part,
        Color3 = PURPLE_HI,
        LineThickness = 0.08,
    }, highlightFolder)
    table.insert(gadgets.grabbedBlocks, { part = part, box = box, lockedPos = part.Position })
    return true
end

local function grabNearestOrAimedBlock()
    local cam, root = getCamera(), getRoot()
    if not cam or not root then return false end
    local mp = UserInputService:GetMouseLocation()
    local ray = cam:ViewportPointToRay(mp.X, mp.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ig = {}
    if getChar() then table.insert(ig, getChar()) end
    params.FilterDescendantsInstances = ig
    local res = workspace:Raycast(ray.Origin, ray.Direction * 95, params)
    if res and res.Instance and isLooseDestroyedBlock(res.Instance) then
        return grabLooseBlock(res.Instance)
    end
    -- Cone assist for single loose/destroyed block nearby
    local best, bestScore = nil, math.huge
    local closest, closestDist = nil, 35
    for _, inst in ipairs(workspace:GetDescendants()) do
        if isLooseDestroyedBlock(inst) and inst.Transparency < 1 then
            local d = (inst.Position - root.Position).Magnitude
            if d > 0.5 and d <= 85 then
                local toP = (inst.Position - ray.Origin).Unit
                local dot = ray.Direction.Unit:Dot(toP)
                local score = (1 - dot) * 80 + d * 0.25
                if dot > 0.65 and score < bestScore then
                    bestScore = score
                    best = inst
                end
                if d < closestDist then
                    closestDist = d
                    closest = inst
                end
            end
        end
    end
    local target = best or closest
    if target then return grabLooseBlock(target) end
    return false
end

local function launchGrabbedBlocksFly()
    local cam = getCamera()
    if not cam or #gadgets.grabbedBlocks == 0 then return end
    state.grabActive = false
    state.grabLocked = false
    state.grabOrbit = false
    for _, e in ipairs(gadgets.grabbedBlocks) do
        if e.box and e.box.Parent then e.box:Destroy() end
        if e.part and e.part.Parent then
            e.part.AssemblyLinearVelocity = cam.CFrame.LookVector * 145 + Vector3.new(0, 26, 0)
        end
    end
    table.clear(gadgets.grabbedBlocks)
    if gadgets.syncGrabButtons then gadgets.syncGrabButtons() end
end

local function giveGrabTool()
    removeGrabTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", { Name = "Grab Tool", RequiresHandle = false, ToolTip = "Tap loose/destroyed blocks to grab" }, bp)
    make("Part", {
        Name = "Handle", Size = Vector3.new(0.4, 0.4, 0.4),
        Material = Enum.Material.Neon, Color = PURPLE, CanCollide = false, Massless = true,
    }, tool)
    gadgets.grabTool = tool
    table.insert(gadgets.grabConns, tool.Activated:Connect(function()
        if state.grabActive then
            grabNearestOrAimedBlock()
        end
    end))
end

-- Grab Tool Physics Loop (Grab, Lock, Orbit, Steady, Low, Rotate, Move Up/Down!)
track(RunService.Heartbeat:Connect(function(dt)
    if not state.grabTool and #gadgets.grabbedBlocks == 0 then return end
    local root = getRoot()
    local count = #gadgets.grabbedBlocks
    if count == 0 then return end

    if state.grabRotateSpin then
        state.grabYaw += dt * 2.4
    end

    for i = count, 1, -1 do
        local e = gadgets.grabbedBlocks[i]
        local blk = e.part
        if not blk or not blk.Parent or blk.Anchored then
            if e.box and e.box.Parent then e.box:Destroy() end
            table.remove(gadgets.grabbedBlocks, i)
        else
            local targetPos
            if state.grabLocked and e.lockedPos then
                targetPos = e.lockedPos
            elseif root then
                local holdH = state.grabLow and 1.4 or state.grabHeight
                if state.grabOrbit then
                    local ang = os.clock() * 2.2 + (i - 1) * (math.pi * 2 / math.max(1, count))
                    targetPos = root.Position + Vector3.new(math.cos(ang) * state.grabDist, holdH, math.sin(ang) * state.grabDist)
                else
                    local look = root.CFrame.LookVector
                    targetPos = root.Position + root.CFrame.LookVector * state.grabDist + Vector3.new(0, holdH, 0)
                    if count > 1 then
                        local ang = (i - 1) * (math.pi * 2 / count)
                        targetPos += root.CFrame.RightVector * (math.cos(ang) * 2.2) + Vector3.new(0, 0, math.sin(ang) * 2.2)
                    end
                end
            end

            if targetPos then
                blk.AssemblyLinearVelocity = (targetPos - blk.Position) * 11
            end

            if state.grabSteady then
                local flatCF = CFrame.new(blk.Position) * CFrame.Angles(0, state.grabYaw, 0)
                blk.CFrame = blk.CFrame:Lerp(flatCF, math.min(1, dt * 8))
                blk.AssemblyAngularVelocity = Vector3.zero
            elseif state.grabRotateSpin or state.grabYaw ~= 0 then
                blk.AssemblyAngularVelocity = Vector3.new(state.grabPitch * 2, 3.2, 0)
            else
                blk.AssemblyAngularVelocity = blk.AssemblyAngularVelocity * 0.85
            end
        end
    end
end))

-- ============================================================================
--  ESP System (Highlights, Skeleton, Name, Distance — ALL Off by Default!)
-- ============================================================================
local R15_BONES = {
    { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6_BONES = {
    { "Head", CFrame.new(0, 0, 0), "Torso", CFrame.new(0, 1, 0) },
    { "Torso", CFrame.new(0, 1, 0), "Torso", CFrame.new(0, -1, 0) },
    { "Torso", CFrame.new(-1, 0.8, 0), "Left Arm", CFrame.new(0, 0.8, 0) },
    { "Left Arm", CFrame.new(0, 0.8, 0), "Left Arm", CFrame.new(0, -0.8, 0) },
    { "Torso", CFrame.new(1, 0.8, 0), "Right Arm", CFrame.new(0, 0.8, 0) },
    { "Right Arm", CFrame.new(0, 0.8, 0), "Right Arm", CFrame.new(0, -0.8, 0) },
    { "Torso", CFrame.new(-0.5, -1, 0), "Left Leg", CFrame.new(0, 0.8, 0) },
    { "Left Leg", CFrame.new(0, 0.8, 0), "Left Leg", CFrame.new(0, -0.8, 0) },
    { "Torso", CFrame.new(0.5, -1, 0), "Right Leg", CFrame.new(0, 0.8, 0) },
    { "Right Leg", CFrame.new(0, 0.8, 0), "Right Leg", CFrame.new(0, -0.8, 0) },
}

local function makeLine2D(parent, col, thick)
    local f = make("Frame", {
        Size = UDim2.fromOffset(0, thick),
        BackgroundColor3 = col or PURPLE_HI,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 4,
    }, parent)
    return f
end

local function posLine2D(frame, p1, p2, thick)
    local d = (p2 - p1).Magnitude
    frame.Size = UDim2.fromOffset(d, thick or 1.5)
    frame.Position = UDim2.fromOffset(p1.X, p1.Y)
    frame.Rotation = math.deg(math.atan2(p2.Y - p1.Y, p2.X - p1.X))
    frame.Visible = true
end

local function getOrCreateEsp(plr)
    local e = gadgets.espPlayers[plr]
    if e then return e end
    local hl = make("Highlight", {
        Adornee = nil, Enabled = false,
        FillColor = PURPLE, FillTransparency = 0.6,
        OutlineColor = WHITE, OutlineTransparency = 0.1,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    }, highlightFolder)
    local lbl = make("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(200, 20),
        AnchorPoint = Vector2.new(0.5, 1),
        Font = Enum.Font.GothamBold,
        Text = "",
        TextColor3 = WHITE,
        TextSize = 12,
        TextStrokeTransparency = 0.15,
        TextStrokeColor3 = BG_DARK,
        Visible = false,
        ZIndex = 5,
    }, ui.gui)
    e = { highlight = hl, label = lbl, bones = {} }
    gadgets.espPlayers[plr] = e
    return e
end

local function removeEsp(plr)
    local e = gadgets.espPlayers[plr]
    if not e then return end
    if e.highlight then e.highlight:Destroy() end
    if e.label then e.label:Destroy() end
    for _, b in ipairs(e.bones) do if b and b.Parent then b:Destroy() end end
    gadgets.espPlayers[plr] = nil
end

track(RunService.RenderStepped:Connect(function()
    local cam = getCamera()
    local myRoot = getRoot()
    if not cam then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local e = getOrCreateEsp(plr)
            local char = plr.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if char and hrp and hum and hum.Health > 0 then
                -- Highlights
                if state.espHighlights then
                    e.highlight.Adornee = char
                    e.highlight.Enabled = true
                else
                    e.highlight.Enabled = false
                end

                -- Name & Distance tag above head
                if state.espName or state.espDistance then
                    local head = char:FindFirstChild("Head") or hrp
                    local sp = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 2.4, 0))
                    if sp.Z > 0 then
                        local txt = ""
                        if state.espName then txt = plr.DisplayName end
                        if state.espDistance then
                            local d = myRoot and math.floor((hrp.Position - myRoot.Position).Magnitude) or 0
                            txt = (txt ~= "" and (txt .. " ") or "") .. "[" .. tostring(d) .. "m]"
                        end
                        e.label.Text = txt
                        e.label.Position = UDim2.fromOffset(sp.X, sp.Y)
                        e.label.Visible = true
                    else
                        e.label.Visible = false
                    end
                else
                    e.label.Visible = false
                end

                -- Skeleton (R15 / R6)
                if state.espSkeleton then
                    local isR15 = char:FindFirstChild("UpperTorso") ~= nil
                    local bones = isR15 and R15_BONES or R6_BONES
                    while #e.bones < #bones do
                        table.insert(e.bones, makeLine2D(ui.gui, PURPLE_HI, 1.8))
                    end
                    for idx, bone in ipairs(bones) do
                        local seg = e.bones[idx]
                        local spA, spB
                        if isR15 then
                            local pA, pB = char:FindFirstChild(bone[1]), char:FindFirstChild(bone[2])
                            if pA and pB then
                                spA = cam:WorldToViewportPoint(pA.Position)
                                spB = cam:WorldToViewportPoint(pB.Position)
                            end
                        else
                            local pA, pB = char:FindFirstChild(bone[1]), char:FindFirstChild(bone[3])
                            if pA and pB then
                                spA = cam:WorldToViewportPoint((pA.CFrame * bone[2]).Position)
                                spB = cam:WorldToViewportPoint((pB.CFrame * bone[4]).Position)
                            end
                        end
                        if spA and spB and spA.Z > 0 and spB.Z > 0 then
                            posLine2D(seg, Vector2.new(spA.X, spA.Y), Vector2.new(spB.X, spB.Y), 1.8)
                        else
                            seg.Visible = false
                        end
                    end
                    for idx = #bones + 1, #e.bones do e.bones[idx].Visible = false end
                else
                    for _, seg in ipairs(e.bones) do seg.Visible = false end
                end
            else
                e.highlight.Enabled = false
                e.label.Visible = false
                for _, seg in ipairs(e.bones) do seg.Visible = false end
            end
        end
    end
end))

track(Players.PlayerRemoving:Connect(removeEsp))

-- ============================================================================
--  Camera FOV Lock (FOV Circle + Smoothness + Closest Distance / Random)
-- ============================================================================
local randomLockChoice = nil
local randomLockTimer = 0

track(RunService.RenderStepped:Connect(function(dt)
    if not (state.camLock and state.showFov) then
        if ui.fovCircle then ui.fovCircle.Visible = false end
    else
        ui.fovCircle.Visible = true
    end

    if not state.camLock then return end
    local cam = getCamera()
    if not cam then return end

    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    ui.fovCircle.Position = UDim2.fromOffset(center.X, center.Y)
    ui.fovCircle.Size = UDim2.fromOffset(state.fovRadius * 2, state.fovRadius * 2)

    local myRoot = getRoot()
    local myPos = myRoot and myRoot.Position or cam.CFrame.Position

    local chosenPlayer, chosenPos, chosenName = nil, nil, "None"

    if state.camRandom then
        randomLockTimer -= dt
        if randomLockTimer <= 0 or not randomLockChoice or not randomLockChoice.Parent then
            local pool = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                    local hum = p.Character:FindFirstChildOfClass("Humanoid")
                    if hrp and hum and hum.Health > 0 then
                        local d = (hrp.Position - myPos).Magnitude
                        if d <= state.camMaxDist then table.insert(pool, p) end
                    end
                end
            end
            randomLockChoice = (#pool > 0) and pool[math.random(1, #pool)] or nil
            randomLockTimer = 2.5
        end
        if randomLockChoice and randomLockChoice.Character then
            local hrp = randomLockChoice.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                chosenPlayer = randomLockChoice
                chosenPos = hrp.Position
                chosenName = randomLockChoice.DisplayName
            end
        end
    else
        local bestDist = math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                local part = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if part and hum and hum.Health > 0 then
                    local studs = (part.Position - myPos).Magnitude
                    if studs <= state.camMaxDist then
                        local sp = cam:WorldToViewportPoint(part.Position)
                        if sp.Z > 0 then
                            local px = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if px <= state.fovRadius and studs < bestDist then
                                bestDist = studs
                                chosenPlayer = p
                                chosenPos = part.Position
                                chosenName = p.DisplayName .. " (" .. tostring(math.floor(studs)) .. "m)"
                            end
                        end
                    end
                end
            end
        end
    end

    state.camTargetPlayer = chosenPlayer
    state.camTargetName = chosenName
    if ui.lockTargetLabel then ui.lockTargetLabel.Text = "Target: " .. chosenName end

    if chosenPos and (chosenPos - cam.CFrame.Position).Magnitude > 0.05 then
        local desired = CFrame.lookAt(cam.CFrame.Position, chosenPos)
        local alpha = math.clamp(state.camSmoothness * (dt * 60), 0.04, 1)
        cam.CFrame = cam.CFrame:Lerp(desired, alpha)
    end
end))

-- ============================================================================
--  Troll Engine (20 Crazy Safe Troll Modes)
-- ============================================================================
track(RunService.Heartbeat:Connect(function(dt)
    if not state.trollRunning or not state.activeTrollMode then return end
    local target = state.selectedTrollPlayer
    local myRoot, myHum = getRoot(), getHum()
    local tChar = target and target.Character
    local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    if not myRoot or not myHum or myHum.Health <= 0 then return end
    if not tRoot or not tHum or tHum.Health <= 0 then return end

    state.trollPhase += dt * 6
    local t = state.trollPhase
    local mode = state.activeTrollMode
    local tCF = tRoot.CFrame
    local tPos = tRoot.Position
    local look = tCF.LookVector
    local right = tCF.RightVector
    local up = tCF.UpVector

    myHum.Sit = false
    myHum.PlatformStand = false
    myRoot.AssemblyLinearVelocity = Vector3.zero
    myRoot.AssemblyAngularVelocity = Vector3.zero

    if mode == "Sit Head" then
        myRoot.CFrame = CFrame.lookAt(tPos + Vector3.new(0, 3.0, 0), tPos + Vector3.new(0, 3.0, 0) + look)
        myHum.Sit = true
    elseif mode == "Sit Back" then
        -- Sit on their back facing AWAY like a backpack!
        myRoot.CFrame = CFrame.lookAt(tPos - look * 1.15 + Vector3.new(0, 0.55, 0), tPos - look * 6 + Vector3.new(0, 0.55, 0))
        myHum.Sit = true
    elseif mode == "Stick Side" then
        myRoot.CFrame = CFrame.new(tPos + right * 1.65, tPos + right * 1.65 + look) * CFrame.Angles(0, 0, math.rad(90))
    elseif mode == "Stick Back" then
        myRoot.CFrame = CFrame.lookAt(tPos - look * 1.85, tPos + look * 4)
    elseif mode == "Stick Face" then
        -- Stick horizontally flat on their face like a small stick!
        myRoot.CFrame = CFrame.lookAt(tPos + look * 1.55 + Vector3.new(0, 1.1, 0), tPos + look * 6 + Vector3.new(0, 1.1, 0)) * CFrame.Angles(math.rad(-90), 0, 0)
    elseif mode == "Stick Tree" then
        -- Stick perpendicular outward like a tree branch!
        myRoot.CFrame = CFrame.lookAt(tPos + look * 1.6 + Vector3.new(0, 0.8, 0), tPos + look * 6 + Vector3.new(0, 0.8, 0)) * CFrame.Angles(math.rad(90), 0, 0)
    elseif mode == "Stick Arrow" then
        -- Stick horizontally straight through behind their back like an arrow!
        myRoot.CFrame = CFrame.lookAt(tPos - look * 2.0 + Vector3.new(0, 0.4, 0), tPos + look * 6 + Vector3.new(0, 0.4, 0)) * CFrame.Angles(math.rad(90), 0, 0)
    elseif mode == "Stick Under" then
        myRoot.CFrame = CFrame.lookAt(tPos - Vector3.new(0, 2.9, 0), tPos - Vector3.new(0, 2.9, 0) + look)
    elseif mode == "Bounce" then
        local bounceY = math.abs(math.sin(t * 2.2)) * 5.2
        myRoot.CFrame = CFrame.lookAt(tPos + Vector3.new(0, 2.6 + bounceY, 0), tPos + Vector3.new(0, 2.6 + bounceY, 0) + look)
    elseif mode == "Bounce Back" then
        local bounceY = math.abs(math.sin(t * 2.4)) * 4.4
        myRoot.CFrame = CFrame.lookAt(tPos - look * 1.4 + Vector3.new(0, 0.6 + bounceY, 0), tPos - look * 6 + Vector3.new(0, 0.6 + bounceY, 0))
    elseif mode == "Creepy Walk" then
        local ang = t * 0.7
        local pos = tPos + Vector3.new(math.cos(ang) * 4.2, 0, math.sin(ang) * 4.2)
        myRoot.CFrame = CFrame.lookAt(pos, tPos + Vector3.new(0, 1.2, 0))
    elseif mode == "Tilt Head" then
        myRoot.CFrame = CFrame.lookAt(tPos + Vector3.new(0, 3.0, 0), tPos + Vector3.new(0, 3.0, 0) + right) * CFrame.Angles(0, 0, math.rad(28))
    elseif mode == "Spin" then
        local ang = t * 2.8
        local pos = tPos + Vector3.new(math.cos(ang) * 3.2, 0.6, math.sin(ang) * 3.2)
        myRoot.CFrame = CFrame.lookAt(pos, tPos)
    elseif mode == "Backwards" then
        local pos = tPos + look * 3.5
        myRoot.CFrame = CFrame.lookAt(pos, pos + look) -- facing away, walking backwards right in front!
    elseif mode == "Invisible Walk" then
        local pos = tPos - look * 3.0 + right * math.sin(t) * 1.5
        myRoot.CFrame = CFrame.lookAt(pos, tPos)
    elseif mode == "Chair" then
        local pos = tPos + right * 2.8
        myRoot.CFrame = CFrame.lookAt(pos, tPos)
        myHum.Sit = true
    elseif mode == "Orbit" then
        local ang = t * 1.8
        local pos = tPos + Vector3.new(math.cos(ang) * 5.2, 1.2, math.sin(ang) * 5.2)
        myRoot.CFrame = CFrame.lookAt(pos, tPos)
    elseif mode == "Follow" then
        local pos = tPos - look * 4.2
        myRoot.CFrame = CFrame.lookAt(pos, tPos)
    elseif mode == "Helicopter" then
        myRoot.CFrame = CFrame.new(tPos + Vector3.new(0, 5.2, 0)) * CFrame.Angles(math.rad(82), t * 5, 0)
    elseif mode == "Elevator" then
        local h = 1.5 + (math.sin(t * 1.4) + 1) * 3.8
        local pos = tPos + right * 3.4 + Vector3.new(0, h, 0)
        myRoot.CFrame = CFrame.lookAt(pos, tPos)
    end
end))

-- ============================================================================
--  Circular Radar Map Renderer (Green=Players, Yellow=NPCs, Red=Anomalies/Monsters)
-- ============================================================================
track(RunService.Heartbeat:Connect(function()
    if not state.mapOn or not ui.mapCircle or not ui.mapCircle.Visible then return end
    local myRoot = getRoot()
    if not myRoot then return end
    local scan = scanGameEntities()

    -- Clear old blips
    for _, d in ipairs(gadgets.mapDots) do
        if d and d.Parent then d:Destroy() end
    end
    table.clear(gadgets.mapDots)

    local radiusPx = 52
    local rangeStuds = 180
    local origin = myRoot.Position
    local yaw = math.atan2(myRoot.CFrame.LookVector.X, myRoot.CFrame.LookVector.Z)
    local cosY, sinY = math.cos(yaw), math.sin(yaw)

    local function addBlip(worldPos, color, sizePx)
        local rel = worldPos - origin
        -- Rotate relative XZ so "up" on radar is player's forward look direction
        local rx = rel.X * cosY - rel.Z * sinY
        local rz = rel.X * sinY + rel.Z * cosY
        local nx = math.clamp(rx / rangeStuds, -1, 1)
        local nz = math.clamp(-rz / rangeStuds, -1, 1)
        local mag = math.sqrt(nx * nx + nz * nz)
        if mag > 0.92 then
            nx = (nx / mag) * 0.92
            nz = (nz / mag) * 0.92
        end
        local dot = make("Frame", {
            Size = UDim2.fromOffset(sizePx, sizePx),
            Position = UDim2.new(0.5, nx * radiusPx - sizePx * 0.5, 0.5, nz * radiusPx - sizePx * 0.5),
            BackgroundColor3 = color,
            BorderSizePixel = 0,
            ZIndex = 16,
        }, ui.mapCircle)
        corner(dot, 99)
        table.insert(gadgets.mapDots, dot)
    end

    -- Center Self Dot (White)
    local selfDot = make("Frame", {
        Size = UDim2.fromOffset(6, 6),
        Position = UDim2.new(0.5, -3, 0.5, -3),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        ZIndex = 17,
    }, ui.mapCircle)
    corner(selfDot, 99)
    table.insert(gadgets.mapDots, selfDot)

    -- XXSmall Green=Players, Yellow=NPCs, Red=Anomalies/Monsters
    for _, p in ipairs(scan.players) do addBlip(p.pos, GREEN_OK, 5) end
    for _, n in ipairs(scan.npcs) do addBlip(n.pos, YELLOW, 5) end
    for _, a in ipairs(scan.anomalies) do addBlip(a.pos, RED_WARN, 5) end

    if ui.mapFooter then
        ui.mapFooter.Text = "P:" .. scan.counts.Player .. " N:" .. scan.counts.NPC .. " A:" .. scan.counts.Anomaly .. " (Tap)"
    end
end))

-- ============================================================================
--  MAIN LANDSCAPE WINDOW (476 x 262 — Exact Purple & White Design from Photo 2!)
-- ============================================================================
ui.main = make("Frame", {
    Name = "MainWindow",
    Size = UDim2.fromOffset(476, 262),
    Position = UDim2.new(0.5, -238, 0.5, -131),
    BackgroundColor3 = BG_DARK,
    BackgroundTransparency = 0.04,
    BorderSizePixel = 0,
    Visible = false, -- Starts closed until user taps the xxsmall Ghost icon on the side!
    ZIndex = 8,
}, ui.gui)
corner(ui.main, 13)
stroke(ui.main, PURPLE, 2.2, 0)

-- Responsive UIScale so the compact landscape menu fits any PC or Mobile screen cleanly
local uiScale = make("UIScale", { Scale = 1 }, ui.main)
local function updateMenuScale()
    local cam = getCamera()
    if not cam then return end
    local v = cam.ViewportSize
    if v.X > 0 and v.Y > 0 then
        uiScale.Scale = math.clamp(math.min(v.X / 580, v.Y / 380), 0.68, 1)
    end
end
updateMenuScale()
local lastCam = getCamera()
track(RunService.Heartbeat:Connect(function()
    local cam = getCamera()
    if cam ~= lastCam then lastCam = cam updateMenuScale() end
end))

-- Header Bar (36px) with Perched Top-Left Ghost Badge + ReCreate + Info / Main / Lock / Troll + X
ui.header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 36),
    BackgroundTransparency = 1,
    ZIndex = 9,
}, ui.main)
makeDraggable(ui.header, ui.main)

-- Bottom thin purple divider below header
make("Frame", {
    Size = UDim2.new(1, -10, 0, 1),
    Position = UDim2.fromOffset(5, 36),
    BackgroundColor3 = BORDER,
    BorderSizePixel = 0,
    ZIndex = 9,
}, ui.main)

-- Perched Ghost Badge on Top-Left Corner (matches Photo 2!)
ui.ghostBadge = make("Frame", {
    Name = "GhostBadge",
    Size = UDim2.fromOffset(32, 32),
    Position = UDim2.fromOffset(-10, -8),
    BackgroundColor3 = BG_DARK,
    BorderSizePixel = 0,
    ZIndex = 10,
}, ui.main)
corner(ui.ghostBadge, 8)
stroke(ui.ghostBadge, PURPLE, 2, 0)
local gbIcon = drawGhost(ui.ghostBadge, 24)
gbIcon.Position = UDim2.fromOffset(4, 4)

label(ui.header, "ReCreate", UDim2.fromOffset(96, 34), UDim2.fromOffset(28, 1), 17, WHITE, true)

local closeMainBtn = make("TextButton", {
    Size = UDim2.fromOffset(28, 28),
    Position = UDim2.new(1, -32, 0, 4),
    BackgroundTransparency = 1,
    Text = "×",
    TextColor3 = WHITE,
    TextSize = 20,
    Font = Enum.Font.GothamBold,
    ZIndex = 10,
}, ui.header)

ui.content = make("Frame", {
    Name = "Content",
    Size = UDim2.new(1, -14, 1, -42),
    Position = UDim2.fromOffset(7, 39),
    BackgroundTransparency = 1,
    ZIndex = 9,
}, ui.main)

-- 4 Top Tabs inside Header: Info | Main | Lock | Troll (matches Photo 2!)
local tabList = { "Info", "Main", "Lock", "Troll" }
local function showTab(name)
    for tName, page in pairs(ui.pages) do
        page.Visible = (tName == name)
    end
    for tName, btn in pairs(ui.tabButtons) do
        local active = (tName == name)
        btn.TextColor3 = active and WHITE or MUTED
        btn.Font = active and Enum.Font.GothamBold or Enum.Font.GothamMedium
        if ui.tabIndicators[tName] then
            ui.tabIndicators[tName].Visible = active
        end
    end
end

for idx, tName in ipairs(tabList) do
    local tx = 136 + (idx - 1) * 68
    local tb = make("TextButton", {
        Size = UDim2.fromOffset(62, 34),
        Position = UDim2.fromOffset(tx, 1),
        BackgroundTransparency = 1,
        Text = tName,
        TextColor3 = MUTED,
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        ZIndex = 10,
    }, ui.header)
    local ind = make("Frame", {
        Size = UDim2.fromOffset(46, 3),
        Position = UDim2.new(0.5, -23, 1, -4),
        BackgroundColor3 = PURPLE_HI,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 11,
    }, tb)
    corner(ind, 2)
    ui.tabButtons[tName] = tb
    ui.tabIndicators[tName] = ind

    local page = make("Frame", {
        Name = tName .. "Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 9,
    }, ui.content)
    ui.pages[tName] = page

    tb.MouseButton1Click:Connect(function()
        showTab(tName)
    end)
end

-- ============================================================================
--  TAB 1: MAIN (Compact 4-Column Button Grid — NO ON/OFF Text, Tap to Toggle!)
-- ============================================================================
do
    local page = ui.pages.Main
    local cols, rows = 4, 6
    local pad = 5
    local cellW = (462 - pad * (cols - 1)) / cols
    local cellH = (218 - pad * (rows - 1)) / rows

    local function cellPos(col, row)
        return UDim2.fromOffset((col - 1) * (cellW + pad), (row - 1) * (cellH + pad))
    end

    local function addMainToggle(key, title, col, row, cb)
        local _, ctrl = makeTileBtn(page, title, UDim2.fromOffset(cellW, cellH), cellPos(col, row), cb, 11)
        ui.mainToggles[key] = ctrl
        return ctrl
    end

    -- Row 1: Infinite Jump | Speed (default 25 + inline adjustable box!) | Fly | Noclip
    addMainToggle("infiniteJump", "Infinite Jump", 1, 1, function(on) state.infiniteJump = on end)

    -- Speed cell with compact inline adjustable number box (default = 25!)
    local spdCell = make("Frame", {
        Size = UDim2.fromOffset(cellW, cellH),
        Position = cellPos(2, 1),
        BackgroundColor3 = BG_CELL,
        BorderSizePixel = 0,
        ZIndex = 10,
    }, page)
    corner(spdCell, 7)
    local spdStroke = stroke(spdCell, BORDER, 1.2, 0.12)
    local spdBtn = make("TextButton", {
        Size = UDim2.new(0.54, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "Speed",
        TextColor3 = WHITE,
        TextSize = 11,
        Font = Enum.Font.GothamSemibold,
        ZIndex = 11,
    }, spdCell)
    ui.speedBox = make("TextBox", {
        Size = UDim2.new(0.42, -3, 0, cellH - 8),
        Position = UDim2.new(0.56, 0, 0, 4),
        BackgroundColor3 = BG_INPUT,
        TextColor3 = PURPLE_HI,
        Text = "25",
        ClearTextOnFocus = false,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        ZIndex = 11,
    }, spdCell)
    corner(ui.speedBox, 5)
    stroke(ui.speedBox, BORDER, 1, 0.1)

    local spdOn = false
    local function setSpeedToggle(val)
        spdOn = val == true
        state.speedOn = spdOn
        spdCell.BackgroundColor3 = spdOn and PURPLE or BG_CELL
        spdStroke.Color = spdOn and PURPLE_HI or BORDER
        gadgets.applySpeed()
    end
    ui.mainToggles.speedOn = { set = setSpeedToggle, get = function() return spdOn end }
    spdBtn.MouseButton1Click:Connect(function() setSpeedToggle(not spdOn) end)
    ui.speedBox.FocusLost:Connect(function()
        local n = tonumber(ui.speedBox.Text)
        state.speed = n and math.clamp(n, 1, 500) or 25
        ui.speedBox.Text = tostring(state.speed)
        if state.speedOn then gadgets.applySpeed() end
    end)

    addMainToggle("fly", "Fly", 3, 1, function(on)
        state.fly = on
        if ui.mobileFlyPad then ui.mobileFlyPad.Visible = on end
    end)
    addMainToggle("noclip", "Noclip", 4, 1, function(on) state.noclip = on end)

    -- Row 2: Slow Fall | Swim | Float | Free Cam
    addMainToggle("slowFall", "Slow Fall", 1, 2, function(on) state.slowFall = on end)
    addMainToggle("swim", "Swim", 2, 2, function(on) state.swim = on end)
    addMainToggle("float", "Float", 3, 2, function(on) state.float = on end)
    addMainToggle("freeCam", "Free Cam", 4, 2, function(on)
        if on then
            state.freeCam = true
            gadgets.freeCamPos = nil
            local hum = getHum()
            if hum then gadgets.walkSpeedOrig = hum.WalkSpeed hum.WalkSpeed = 0 end
        else
            gadgets.stopFreeCam()
        end
    end)

    -- Row 3: Night | Day | Force 3rd | Force 1st
    addMainToggle("night", "Night", 1, 3, function(on)
        if on then
            if ui.mainToggles.day then ui.mainToggles.day.set(false, true) state.day = false end
            applyTimeOfDay("Night")
        else
            applyTimeOfDay(nil)
        end
    end)
    addMainToggle("day", "Day", 2, 3, function(on)
        if on then
            if ui.mainToggles.night then ui.mainToggles.night.set(false, true) state.night = false end
            applyTimeOfDay("Day")
        else
            applyTimeOfDay(nil)
        end
    end)
    addMainToggle("force3rd", "Force 3rd", 3, 3, function(on)
        if on then
            if ui.mainToggles.force1st then ui.mainToggles.force1st.set(false, true) state.forceFirstPerson = false end
            applyPerspective("Third")
        elseif not state.forceFirstPerson then
            applyPerspective("Default")
        end
    end)
    addMainToggle("force1st", "Force 1st", 4, 3, function(on)
        if on then
            if ui.mainToggles.force3rd then ui.mainToggles.force3rd.set(false, true) state.forceThirdPerson = false end
            applyPerspective("First")
        elseif not state.forceThirdPerson then
            applyPerspective("Default")
        end
    end)

    -- Row 4: Anti Fling | Fling | Click TP | Detect Tool
    addMainToggle("antiFling", "Anti Fling", 1, 4, function(on) state.antiFling = on end)
    addMainToggle("flingOn", "Fling", 2, 4, function(on) state.flingOn = on end)
    addMainToggle("clickTpTool", "Click TP", 3, 4, function(on)
        state.clickTpTool = on
        if on then giveClickTpTool() else removeClickTpTool() end
    end)
    addMainToggle("detectTool", "Detect Tool", 4, 4, function(on)
        state.detectTool = on
        if on then giveDetectTool() else removeDetectTool() end
    end)

    -- Row 5: Grab Tool | ESP | Map | Go To
    addMainToggle("grabTool", "Grab Tool", 1, 5, function(on)
        state.grabTool = on
        state.grabMenu = on
        if ui.grabPanel then ui.grabPanel.Visible = on end
        if on then giveGrabTool() else removeGrabTool() end
    end)
    addMainToggle("espMenu", "ESP", 2, 5, function(on)
        state.espMenu = on
        if ui.espPanel then ui.espPanel.Visible = on end
    end)
    addMainToggle("mapOn", "Map", 3, 5, function(on)
        state.mapOn = on
        if ui.mapWrap then ui.mapWrap.Visible = on end
        if not on then
            state.mapListOpen = false
            if ui.mapListPanel then ui.mapListPanel.Visible = false end
        end
    end)
    addMainToggle("gotoMenu", "Go To", 4, 5, function(on)
        state.gotoMenu = on
        if ui.gotoPanel then ui.gotoPanel.Visible = on end
        if on and gadgets.refreshPlayerLists then gadgets.refreshPlayerLists() end
    end)

    -- Row 6: TP | Rejoin | Server Hop | Respawn
    addMainToggle("tpMenu", "TP", 1, 6, function(on)
        state.tpMenu = on
        if ui.tpPanel then ui.tpPanel.Visible = on end
    end)

    makeTileBtn(page, "Rejoin", UDim2.fromOffset(cellW, cellH), cellPos(2, 6), function()
        pcall(function()
            if #game.JobId > 0 then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
            else
                TeleportService:Teleport(game.PlaceId, LocalPlayer)
            end
        end)
    end, 11)

    makeTileBtn(page, "Server Hop", UDim2.fromOffset(cellW, cellH), cellPos(3, 6), function()
        task.spawn(function()
            pcall(function()
                local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
                local data = game:GetService("HttpService"):JSONDecode(game:HttpGet(url))
                if data and type(data.data) == "table" then
                    for _, srv in ipairs(data.data) do
                        if srv.id and srv.id ~= game.JobId and type(srv.playing) == "number" and type(srv.maxPlayers) == "number" and srv.playing < srv.maxPlayers then
                            TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
                            return
                        end
                    end
                end
            end)
        end)
    end, 11)

    makeTileBtn(page, "Respawn", UDim2.fromOffset(cellW, cellH), cellPos(4, 6), function()
        local hum = getHum()
        if hum and hum.Health > 0 then hum.Health = 0 else pcall(function() LocalPlayer:LoadCharacter() end) end
    end, 11)
end

-- ============================================================================
--  TAB 2: INFO (ReCreate by Quirante + Universal Game ID Readout)
-- ============================================================================
do
    local page = ui.pages.Info
    local card = make("Frame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = BG_CELL,
        BorderSizePixel = 0,
        ZIndex = 10,
    }, page)
    corner(card, 10)
    stroke(card, BORDER, 1.3, 0.1)

    label(card, "ReCreate by Quirante", UDim2.new(1, -20, 0, 26), UDim2.fromOffset(12, 8), 18, PURPLE_HI, true).ZIndex = 11
    ui.infoStatsLabel = label(card, "", UDim2.new(1, -24, 0, 120), UDim2.fromOffset(12, 38), 12, WHITE, false)
    ui.infoStatsLabel.TextWrapped = true
    ui.infoStatsLabel.TextYAlignment = Enum.TextYAlignment.Top
    ui.infoStatsLabel.ZIndex = 11

    local function refreshInfo()
        if not ui.infoStatsLabel then return end
        local lockMode = ALLOWED_GAME_ID == 0 and "Universal (Game ID = 0)" or ("Locked to Game ID: " .. tostring(ALLOWED_GAME_ID))
        ui.infoStatsLabel.Text = "Script: ReCreate by Quirante\n"
            .. "Access: " .. lockMode .. "\n"
            .. "Place ID: " .. tostring(game.PlaceId) .. "\n"
            .. "Players in Server: " .. tostring(#Players:GetPlayers()) .. "\n"
            .. "Default Speed: 25  |  Tabs: Main, Info, Lock, Troll\n"
            .. "Tip: Drag Ghost icon to move • Tap Ghost to open/close."
    end
    refreshInfo()
    track(Players.PlayerAdded:Connect(refreshInfo))
    track(Players.PlayerRemoving:Connect(refreshInfo))
end

-- ============================================================================
--  TAB 3: LOCK (Camera Lock + FOV Circle + Smoothness + Closest Distance / Random)
-- ============================================================================
do
    local page = ui.pages.Lock

    -- Top 4 compact toggle buttons (NO ON/OFF text!)
    local bw = 111
    local _, cLock = makeTileBtn(page, "Camera Lock", UDim2.fromOffset(bw, 30), UDim2.fromOffset(0, 0), function(on)
        state.camLock = on
    end, 11)
    local _, cClosest = makeTileBtn(page, "Closest Dist", UDim2.fromOffset(bw, 30), UDim2.fromOffset(117, 0), function(on)
        state.camClosest = on
        if on then state.camRandom = false end
    end, 11)
    cClosest.set(true, true)

    local _, cRandom = makeTileBtn(page, "Random Lock", UDim2.fromOffset(bw, 30), UDim2.fromOffset(234, 0), function(on)
        state.camRandom = on
        if on then state.camClosest = false cClosest.set(false, true) end
    end, 11)

    local _, cFovShow = makeTileBtn(page, "FOV Circle", UDim2.fromOffset(bw, 30), UDim2.fromOffset(351, 0), function(on)
        state.showFov = on
    end, 11)
    cFovShow.set(true, true)
    ui.mainToggles.camLock = cLock

    -- Compact Input Controls (FOV Size, Smoothness, Max Distance)
    local function addLockInput(lblText, defaultStr, y, cb)
        local r = make("Frame", {
            Size = UDim2.new(1, 0, 0, 32),
            Position = UDim2.fromOffset(0, y),
            BackgroundColor3 = BG_CELL,
            BorderSizePixel = 0,
            ZIndex = 10,
        }, page)
        corner(r, 8)
        stroke(r, BORDER, 1.2, 0.12)
        label(r, lblText, UDim2.new(0.62, 0, 1, 0), UDim2.fromOffset(12, 0), 12, WHITE, true).ZIndex = 11
        local box = make("TextBox", {
            Size = UDim2.fromOffset(96, 24),
            Position = UDim2.new(1, -104, 0.5, -12),
            BackgroundColor3 = BG_INPUT,
            TextColor3 = PURPLE_HI,
            Text = defaultStr,
            ClearTextOnFocus = false,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            ZIndex = 11,
        }, r)
        corner(box, 6)
        stroke(box, BORDER, 1, 0.1)
        box.FocusLost:Connect(function() cb(box) end)
        return box
    end

    addLockInput("FOV Circle Size (15 - 500)", tostring(state.fovRadius), 38, function(box)
        local n = tonumber(box.Text)
        state.fovRadius = n and math.clamp(n, 15, 500) or 75
        box.Text = tostring(state.fovRadius)
        ui.fovCircle.Size = UDim2.fromOffset(state.fovRadius * 2, state.fovRadius * 2)
    end)

    addLockInput("Camera Smoothness (0.05 - 1)", tostring(state.camSmoothness), 76, function(box)
        local n = tonumber(box.Text)
        state.camSmoothness = n and math.clamp(n, 0.05, 1) or 0.25
        box.Text = tostring(state.camSmoothness)
    end)

    addLockInput("Closest Distance (10 - 2000)", tostring(state.camMaxDist), 114, function(box)
        local n = tonumber(box.Text)
        state.camMaxDist = n and math.clamp(n, 10, 2000) or 150
        box.Text = tostring(state.camMaxDist)
    end)

    -- Live Target Status Bar
    local stBar = make("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        Position = UDim2.fromOffset(0, 154),
        BackgroundColor3 = BG_CELL,
        BorderSizePixel = 0,
        ZIndex = 10,
    }, page)
    corner(stBar, 8)
    stroke(stBar, PURPLE, 1.3, 0.1)
    ui.lockTargetLabel = label(stBar, "Target: None", UDim2.new(1, -20, 1, 0), UDim2.fromOffset(10, 0), 12, PURPLE_HI, true)
    ui.lockTargetLabel.ZIndex = 11
end

-- ============================================================================
--  TAB 4: TROLL (Exact Photo 2 Layout — Left 20 Safe Crazy Trolls | Right Player List)
-- ============================================================================
do
    local page = ui.pages.Troll

    -- Left Side: 20 Safe Crazy Troll Modes in 3-Column x 7-Row Grid
    local leftFrame = make("Frame", {
        Size = UDim2.fromOffset(274, 218),
        Position = UDim2.fromOffset(0, 0),
        BackgroundTransparency = 1,
        ZIndex = 10,
    }, page)

    local trollModes = {
        "Sit Head",      "Sit Back",      "Stick Side",
        "Stick Back",    "Stick Face",    "Stick Tree",
        "Stick Arrow",   "Stick Under",   "Bounce",
        "Bounce Back",   "Creepy Walk",   "Tilt Head",
        "Spin",          "Backwards",     "Invisible Walk",
        "Chair",         "Orbit",         "Follow",
        "Helicopter",    "Elevator",
    }
    local cols, pad = 3, 4
    local cw = (274 - pad * (cols - 1)) / cols
    local ch = 27

    local function selectTrollMode(modeName)
        if state.activeTrollMode == modeName then
            -- Tapping the active troll again turns it off!
            state.activeTrollMode = nil
            state.trollRunning = false
        else
            state.activeTrollMode = modeName
            state.trollRunning = true
        end
        for nm, c in pairs(ui.trollButtons) do
            c.set(nm == state.activeTrollMode, true)
        end
        if ui.trollActionBtn then
            ui.trollActionBtn.BackgroundColor3 = state.trollRunning and PURPLE_HI or PURPLE
            ui.trollActionBtn.Text = state.trollRunning and ("Stop: " .. (state.activeTrollMode or "")) or "Troll Player"
        end
    end

    for idx, modeName in ipairs(trollModes) do
        local c = ((idx - 1) % cols) + 1
        local r = math.floor((idx - 1) / cols) + 1
        local _, ctrl = makeTileBtn(
            leftFrame,
            modeName,
            UDim2.fromOffset(cw, ch),
            UDim2.fromOffset((c - 1) * (cw + pad), (r - 1) * (ch + 4)),
            function() selectTrollMode(modeName) end,
            10
        )
        ui.trollButtons[modeName] = ctrl
    end

    -- Right Side: Players (N/Total) + Refresh > + Scrollable List + Bottom Purple "Troll Player" Button (Photo 2!)
    local rightFrame = make("Frame", {
        Size = UDim2.fromOffset(180, 218),
        Position = UDim2.fromOffset(282, 0),
        BackgroundColor3 = BG_CELL,
        BorderSizePixel = 0,
        ZIndex = 10,
    }, page)
    corner(rightFrame, 9)
    stroke(rightFrame, BORDER, 1.3, 0.1)

    ui.trollCountLabel = label(rightFrame, "Players (1/" .. tostring(#Players:GetPlayers()) .. ")", UDim2.fromOffset(132, 22), UDim2.fromOffset(8, 4), 11, WHITE, true)
    ui.trollCountLabel.ZIndex = 11

    local refreshBtn = make("TextButton", {
        Size = UDim2.fromOffset(26, 20),
        Position = UDim2.new(1, -30, 0, 4),
        BackgroundColor3 = BG_DARK,
        Text = ">",
        TextColor3 = WHITE,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        ZIndex = 11,
    }, rightFrame)
    corner(refreshBtn, 6)
    stroke(refreshBtn, BORDER, 1, 0.1)

    ui.trollPlayerScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -68),
        Position = UDim2.fromOffset(6, 28),
        BackgroundColor3 = BG_DARK,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = PURPLE_HI,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 11,
    }, rightFrame)
    corner(ui.trollPlayerScroll, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, ui.trollPlayerScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ui.trollPlayerScroll)

    ui.trollActionBtn = make("TextButton", {
        Size = UDim2.new(1, -12, 0, 30),
        Position = UDim2.new(0, 6, 1, -34),
        BackgroundColor3 = PURPLE,
        Text = "Troll Player",
        TextColor3 = WHITE,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        ZIndex = 11,
    }, rightFrame)
    corner(ui.trollActionBtn, 8)
    stroke(ui.trollActionBtn, PURPLE_HI, 1.4, 0)
    ui.trollActionBtn.MouseButton1Click:Connect(function()
        if state.trollRunning then
            state.trollRunning = false
            state.activeTrollMode = nil
            for _, c in pairs(ui.trollButtons) do c.set(false, true) end
            ui.trollActionBtn.BackgroundColor3 = PURPLE
            ui.trollActionBtn.Text = "Troll Player"
        else
            -- If user tapped Troll Player before picking a mode, default to Bounce on selected player!
            if not state.selectedTrollPlayer then
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer then state.selectedTrollPlayer = p break end
                end
            end
            if state.selectedTrollPlayer then
                selectTrollMode("Bounce")
            end
        end
    end)
    refreshBtn.MouseButton1Click:Connect(function()
        if gadgets.refreshPlayerLists then gadgets.refreshPlayerLists() end
    end)
end

-- ============================================================================
--  5 COMPACT DRAGGABLE MINI-GUIs (All Off by Default until Tapped!)
-- ============================================================================

-- 1. ESP Mini-GUI (Matches Photo 2 Left!)
do
    local panel, _, closeBtn = createMiniPanel("EspMini", "ESP", 150, 128, UDim2.new(0.5, -404, 0.5, -64), ui.gui)
    ui.espPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.espMenu = false
        panel.Visible = false
        if ui.mainToggles.espMenu then ui.mainToggles.espMenu.set(false, true) end
    end)

    local espItems = {
        { "Highlights", "espHighlights" },
        { "Skeleton",   "espSkeleton" },
        { "Name",       "espName" },
        { "Distance",   "espDistance" },
    }
    for idx, item in ipairs(espItems) do
        local row = make("Frame", {
            Size = UDim2.new(1, -12, 0, 22),
            Position = UDim2.fromOffset(6, 26 + (idx - 1) * 24),
            BackgroundTransparency = 1,
            ZIndex = 13,
        }, panel)
        label(row, item[1], UDim2.new(0.7, 0, 1, 0), UDim2.fromOffset(4, 0), 12, WHITE, false).ZIndex = 14
        makeMiniPill(row, function(on) state[item[2]] = on end, false)
    end
end

-- 2. TP Mini-GUI (Super Tiny Draggable with ONLY "SET" and "TP"!)
do
    local panel, _, closeBtn = createMiniPanel("TpMini", "TP", 128, 76, UDim2.new(0.5, 248, 0.5, -130), ui.gui)
    ui.tpPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.tpMenu = false
        panel.Visible = false
        if ui.mainToggles.tpMenu then ui.mainToggles.tpMenu.set(false, true) end
    end)

    local setStatus = label(panel, "Not Set", UDim2.new(1, -14, 0, 14), UDim2.fromOffset(7, 23), 10, MUTED, false)
    setStatus.TextXAlignment = Enum.TextXAlignment.Center
    setStatus.ZIndex = 13

    local btnRow = make("Frame", { Size = UDim2.new(1, -12, 0, 28), Position = UDim2.fromOffset(6, 41), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    makeTileBtn(btnRow, "SET", UDim2.new(0.5, -3, 1, 0), UDim2.fromOffset(0, 0), function(_, ctrl)
        local root = getRoot()
        if root then
            state.savedTpCFrame = root.CFrame
            setStatus.Text = "Pos Saved!"
            setStatus.TextColor3 = PURPLE_HI
            task.delay(0.3, function() ctrl.set(false, true) end)
        end
    end, 12)
    makeTileBtn(btnRow, "TP", UDim2.new(0.5, -3, 1, 0), UDim2.new(0.5, 3, 0, 0), function(_, ctrl)
        local root = getRoot()
        if root and state.savedTpCFrame then
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = state.savedTpCFrame + Vector3.new(0, 1.5, 0)
            setStatus.Text = "Teleported!"
            setStatus.TextColor3 = GREEN_OK
            task.delay(0.3, function() ctrl.set(false, true) end)
        else
            setStatus.Text = "Tap SET first"
        end
    end, 12)
end

-- 3. Go To Mini-GUI (Small Draggable Scrollable Player List — Tap to TP to Player!)
do
    local panel, _, closeBtn = createMiniPanel("GotoMini", "Go To", 164, 174, UDim2.new(0.5, -404, 0.5, 72), ui.gui)
    ui.gotoPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.gotoMenu = false
        panel.Visible = false
        if ui.mainToggles.gotoMenu then ui.mainToggles.gotoMenu.set(false, true) end
    end)

    ui.gotoList = make("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -30),
        Position = UDim2.fromOffset(6, 25),
        BackgroundColor3 = BG_CELL,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = PURPLE_HI,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 13,
    }, panel)
    corner(ui.gotoList, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, ui.gotoList)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ui.gotoList)
end

-- 4. Grab Mini-GUI (Matches Photo 2 Right — Grab, Lock, Rotate < >, Move ▲ ▼, Orbit, Steady, Low!)
do
    local panel, _, closeBtn = createMiniPanel("GrabMini", "Grab", 162, 152, UDim2.new(0.5, 248, 0.5, -46), ui.gui)
    ui.grabPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.grabMenu = false
        panel.Visible = false
        if ui.mainToggles.grabTool then ui.mainToggles.grabTool.set(false, true) end
        state.grabTool = false
        removeGrabTool()
    end)

    local gGrab, gLock, gOrbit, gSteady, gLow

    local function syncGrabUI()
        if gGrab   then gGrab.set(state.grabActive, true) end
        if gLock   then gLock.set(state.grabLocked, true) end
        if gOrbit  then gOrbit.set(state.grabOrbit, true) end
        if gSteady then gSteady.set(state.grabSteady, true) end
        if gLow    then gLow.set(state.grabLow, true) end
    end
    gadgets.syncGrabButtons = syncGrabUI

    -- Row 1: Grab | Lock
    local r1 = make("Frame", { Size = UDim2.new(1, -12, 0, 26), Position = UDim2.fromOffset(6, 26), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    _, gGrab = makeTileBtn(r1, "Grab", UDim2.new(0.5, -3, 1, 0), UDim2.fromOffset(0, 0), function(on)
        state.grabActive = on
        if on then
            state.grabLocked = false
            if #gadgets.grabbedBlocks == 0 then grabNearestOrAimedBlock() end
        else
            -- Double-action: if holding blocks and turning Grab off, release them
            releaseAllGrabbed()
        end
        syncGrabUI()
    end, 12)
    _, gLock = makeTileBtn(r1, "Lock", UDim2.new(0.5, -3, 1, 0), UDim2.new(0.5, 3, 0, 0), function(on)
        state.grabLocked = on
        if on then
            for _, e in ipairs(gadgets.grabbedBlocks) do
                if e.part and e.part.Parent then e.lockedPos = e.part.Position end
            end
        end
    end, 12)

    -- Row 2: Rotate | < | > (tapping Rotate toggles spin or launches Fly on Fly button; < / > rotate cleanly!)
    local r2 = make("Frame", { Size = UDim2.new(1, -12, 0, 26), Position = UDim2.fromOffset(6, 56), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    makeTileBtn(r2, "Rotate", UDim2.new(0.46, -2, 1, 0), UDim2.fromOffset(0, 0), function(on, ctrl)
        state.grabRotateSpin = on
        if #gadgets.grabbedBlocks > 0 and not on then
            state.grabYaw = (state.grabYaw or 0) + math.rad(45)
        end
    end, 11)
    makeTileBtn(r2, "<", UDim2.new(0.27, -2, 1, 0), UDim2.new(0.46, 2, 0, 0), function(_, ctrl)
        state.grabYaw -= math.rad(35)
        for _, e in ipairs(gadgets.grabbedBlocks) do
            if e.part and e.part.Parent then e.part.CFrame = e.part.CFrame * CFrame.Angles(0, math.rad(35), 0) end
        end
        task.delay(0.18, function() ctrl.set(false, true) end)
    end, 13)
    makeTileBtn(r2, ">", UDim2.new(0.27, -2, 1, 0), UDim2.new(0.73, 2, 0, 0), function(_, ctrl)
        state.grabYaw += math.rad(35)
        for _, e in ipairs(gadgets.grabbedBlocks) do
            if e.part and e.part.Parent then e.part.CFrame = e.part.CFrame * CFrame.Angles(0, math.rad(-35), 0) end
        end
        task.delay(0.18, function() ctrl.set(false, true) end)
    end, 13)

    -- Row 3: Move (tap to launch block flying!) | ▲ | ▼
    local r3 = make("Frame", { Size = UDim2.new(1, -12, 0, 26), Position = UDim2.fromOffset(6, 86), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    makeTileBtn(r3, "Fly", UDim2.new(0.46, -2, 1, 0), UDim2.fromOffset(0, 0), function(_, ctrl)
        launchGrabbedBlocksFly()
        task.delay(0.22, function() ctrl.set(false, true) end)
    end, 11)
    makeTileBtn(r3, "▲", UDim2.new(0.27, -2, 1, 0), UDim2.new(0.46, 2, 0, 0), function(_, ctrl)
        state.grabHeight = math.min(45, state.grabHeight + 3)
        if state.grabLocked then
            for _, e in ipairs(gadgets.grabbedBlocks) do
                if e.lockedPos then e.lockedPos += Vector3.new(0, 3, 0) end
            end
        end
        task.delay(0.18, function() ctrl.set(false, true) end)
    end, 11)
    makeTileBtn(r3, "▼", UDim2.new(0.27, -2, 1, 0), UDim2.new(0.73, 2, 0, 0), function(_, ctrl)
        state.grabHeight = math.max(1.2, state.grabHeight - 3)
        if state.grabLocked then
            for _, e in ipairs(gadgets.grabbedBlocks) do
                if e.lockedPos then e.lockedPos -= Vector3.new(0, 3, 0) end
            end
        end
        task.delay(0.18, function() ctrl.set(false, true) end)
    end, 11)

    -- Row 4: Orbit | Steady | Low
    local r4 = make("Frame", { Size = UDim2.new(1, -12, 0, 26), Position = UDim2.fromOffset(6, 118), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    _, gOrbit  = makeTileBtn(r4, "Orbit",  UDim2.new(0.33, -2, 1, 0), UDim2.fromOffset(0, 0), function(on) state.grabOrbit = on end, 10)
    _, gSteady = makeTileBtn(r4, "Steady", UDim2.new(0.34, -1, 1, 0), UDim2.new(0.33, 1, 0, 0), function(on) state.grabSteady = on end, 10)
    _, gLow    = makeTileBtn(r4, "Low",    UDim2.new(0.33, -2, 1, 0), UDim2.new(0.67, 2, 0, 0), function(on) state.grabLow = on end, 10)
end

-- 5. Detection Mini-GUI (Opens when holding Detect Tool — Player/NPC/Anomaly/Imposter/Murderer/Sheriff + Safe/Unsafe + XXSmall Green Distance Bar!)
do
    local panel, _, closeBtn = createMiniPanel("DetectMini", "Detection", 178, 152, UDim2.new(0, 14, 0.5, -76), ui.gui)
    ui.detectPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        panel.Visible = false
    end)

    local rows = {
        { "Player",  WHITE },
        { "NPC",     WHITE },
        { "Anomaly", RED_WARN },
        { "Imposter", PURPLE_HI },
        { "Murderer", RED_WARN },
        { "Sheriff", GREEN_OK },
    }
    for idx, r in ipairs(rows) do
        local y = 26 + (idx - 1) * 17
        local lbl = label(panel, r[1] .. ": 0", UDim2.new(0.68, 0, 0, 16), UDim2.fromOffset(8, y), 11, r[2], true)
        lbl.ZIndex = 13
        ui.detectLabels[r[1]] = lbl

        -- Safe / Unsafe badge ONLY for NPC and Anomaly!
        if r[1] == "NPC" or r[1] == "Anomaly" then
            local badge = label(panel, "", UDim2.new(0.32, -6, 0, 16), UDim2.new(0.68, 0, 0, y), 10, GREEN_OK, true)
            badge.TextXAlignment = Enum.TextXAlignment.Right
            badge.ZIndex = 13
            ui.detectLabels[r[1] .. "Badge"] = badge
        end
    end

    -- XXSmall Green Distance Bar below (1m to 1km!)
    local distWrap = make("Frame", {
        Size = UDim2.new(1, -14, 0, 22),
        Position = UDim2.fromOffset(7, 126),
        BackgroundColor3 = BG_CELL,
        BorderSizePixel = 0,
        ZIndex = 13,
    }, panel)
    corner(distWrap, 5)
    stroke(distWrap, GREEN_OK, 1, 0.35)
    local barBg = make("Frame", {
        Size = UDim2.new(1, -10, 0, 3),
        Position = UDim2.fromOffset(5, 17),
        BackgroundColor3 = Color3.fromRGB(20, 48, 30),
        BorderSizePixel = 0,
        ZIndex = 14,
    }, distWrap)
    ui.detectDistBar = make("Frame", {
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = GREEN_OK,
        BorderSizePixel = 0,
        ZIndex = 15,
    }, barBg)
    ui.detectDistLabel = label(distWrap, "Dist: --", UDim2.new(1, -10, 0, 14), UDim2.fromOffset(5, 1), 10, GREEN_OK, true)
    ui.detectDistLabel.ZIndex = 15
end

-- 6. Circular Radar Map + Scrollable Map Teleport Directory (Tap Map to Open List!)
do
    ui.mapWrap = make("Frame", {
        Name = "MapWrap",
        Size = UDim2.fromOffset(122, 142),
        Position = UDim2.new(1, -138, 0, 56),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 12,
    }, ui.gui)
    local mapDragged = false
    makeDraggable(ui.mapWrap, ui.mapWrap, function(moved) mapDragged = moved end)

    ui.mapCircle = make("TextButton", {
        Name = "MapRadar",
        Size = UDim2.fromOffset(114, 114),
        Position = UDim2.fromOffset(4, 0),
        BackgroundColor3 = BG_DARK,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 13,
    }, ui.mapWrap)
    makeDraggable(ui.mapCircle, ui.mapWrap, function(moved) mapDragged = moved end)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, ui.mapCircle)
    stroke(ui.mapCircle, PURPLE, 2, 0)

    -- Subtle radar crosshairs inside circle
    make("Frame", { Size = UDim2.new(1, -12, 0, 1), Position = UDim2.fromOffset(6, 56), BackgroundColor3 = BORDER, BackgroundTransparency = 0.65, BorderSizePixel = 0, ZIndex = 14 }, ui.mapCircle)
    make("Frame", { Size = UDim2.new(0, 1, 1, -12), Position = UDim2.fromOffset(56, 6), BackgroundColor3 = BORDER, BackgroundTransparency = 0.65, BorderSizePixel = 0, ZIndex = 14 }, ui.mapCircle)

    ui.mapFooter = label(ui.mapWrap, "P:0 N:0 A:0 (Tap)", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 118), 10, WHITE, true)
    ui.mapFooter.BackgroundColor3 = BG_DARK
    ui.mapFooter.BackgroundTransparency = 0.1
    ui.mapFooter.TextXAlignment = Enum.TextXAlignment.Center
    ui.mapFooter.ZIndex = 13
    corner(ui.mapFooter, 6)
    stroke(ui.mapFooter, PURPLE, 1.2, 0.1)

    -- Scrollable Map Entity Directory (Opens when tapping the circular Map — lists Players, NPCs, Anomalies, tap to TP!)
    local mList, _, mClose = createMiniPanel("MapListMini", "Map Teleport", 174, 186, UDim2.new(1, -320, 0, 56), ui.gui)
    ui.mapListPanel = mList
    mClose.MouseButton1Click:Connect(function()
        state.mapListOpen = false
        mList.Visible = false
    end)

    ui.mapListScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -30),
        Position = UDim2.fromOffset(6, 25),
        BackgroundColor3 = BG_CELL,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = PURPLE_HI,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 13,
    }, mList)
    corner(ui.mapListScroll, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, ui.mapListScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ui.mapListScroll)

    local function rebuildMapTeleportList()
        if not ui.mapListScroll then return end
        for _, c in ipairs(ui.mapListScroll:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local scan = scanGameEntities()
        local function addEntry(tag, name, pos, color)
            local b = makeTileBtn(ui.mapListScroll, "[" .. tag .. "] " .. name, UDim2.new(1, 0, 0, 26), UDim2.new(), function(_, ctrl)
                local root = getRoot()
                if root and pos then
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
                    task.delay(0.25, function() ctrl.set(false, true) end)
                end
            end, 10)
            b.TextColor3 = color or WHITE
            b.TextXAlignment = Enum.TextXAlignment.Left
        end
        for _, p in ipairs(scan.players) do addEntry("P", p.name, p.pos, GREEN_OK) end
        for _, n in ipairs(scan.npcs) do addEntry(n.safe and "NPC Safe" or "NPC Unsafe", n.name, n.pos, YELLOW) end
        for _, a in ipairs(scan.anomalies) do addEntry("Anomaly", a.name, a.pos, RED_WARN) end
    end

    ui.mapCircle.MouseButton1Click:Connect(function()
        if mapDragged then
            mapDragged = false
            return
        end
        state.mapListOpen = not state.mapListOpen
        mList.Visible = state.mapListOpen
        if state.mapListOpen then rebuildMapTeleportList() end
    end)
    ui.refreshMapList = rebuildMapTeleportList
end

-- 7. Compact Mobile Fly Pad (Auto-appears when Fly is ON — Up / Down / Boost)
do
    local pad = make("Frame", {
        Name = "MobileFlyPad",
        Size = UDim2.fromOffset(118, 34),
        Position = UDim2.new(0.5, -59, 1, -68),
        BackgroundColor3 = BG_DARK,
        BackgroundTransparency = 0.06,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 15,
    }, ui.gui)
    corner(pad, 9)
    stroke(pad, PURPLE, 1.6, 0)
    makeDraggable(pad, pad)
    ui.mobileFlyPad = pad

    local upB = makeTileBtn(pad, "▲", UDim2.fromOffset(34, 26), UDim2.fromOffset(4, 4), nil, 12)
    local dnB = makeTileBtn(pad, "▼", UDim2.fromOffset(34, 26), UDim2.fromOffset(42, 4), nil, 12)
    local bstB = makeTileBtn(pad, "⚡", UDim2.fromOffset(34, 26), UDim2.fromOffset(80, 4), nil, 12)
    upB.MouseButton1Down:Connect(function() state.mobileUp = true end)
    upB.MouseButton1Up:Connect(function() state.mobileUp = false end)
    upB.MouseLeave:Connect(function() state.mobileUp = false end)
    dnB.MouseButton1Down:Connect(function() state.mobileDown = true end)
    dnB.MouseButton1Up:Connect(function() state.mobileDown = false end)
    dnB.MouseLeave:Connect(function() state.mobileDown = false end)
    bstB.MouseButton1Down:Connect(function() state.mobileBoost = true end)
    bstB.MouseButton1Up:Connect(function() state.mobileBoost = false end)
    bstB.MouseLeave:Connect(function() state.mobileBoost = false end)
end

-- ============================================================================
--  Unified Player Lists Refresher (Troll Player List + Go To List)
-- ============================================================================
gadgets.refreshPlayerLists = function(leaving)
    -- 1. Troll Right-Side Player List (Photo 2 exact style!)
    if ui.trollPlayerScroll and ui.trollPlayerScroll.Parent then
        for _, c in ipairs(ui.trollPlayerScroll:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p ~= leaving then table.insert(list, p) end
        end
        if state.selectedTrollPlayer == leaving then
            state.selectedTrollPlayer = nil
            state.trollRunning = false
            state.activeTrollMode = nil
        end
        if not state.selectedTrollPlayer and #list > 0 then
            state.selectedTrollPlayer = list[1]
        end
        if ui.trollCountLabel then
            ui.trollCountLabel.Text = "Players (" .. (state.selectedTrollPlayer and "1" or "0") .. "/" .. tostring(#Players:GetPlayers()) .. ")"
        end
        for i, p in ipairs(list) do
            local sel = (state.selectedTrollPlayer == p)
            local rowBtn = make("TextButton", {
                Size = UDim2.new(1, 0, 0, 26),
                BackgroundColor3 = sel and PURPLE or BG_CELL,
                BorderSizePixel = 0,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = i,
                ZIndex = 12,
            }, ui.trollPlayerScroll)
            corner(rowBtn, 6)
            local ic = drawUserGlyph(rowBtn, 15)
            ic.Position = UDim2.fromOffset(5, 5)
            label(rowBtn, p.DisplayName, UDim2.new(1, -26, 1, 0), UDim2.fromOffset(24, 0), 11, WHITE, sel).ZIndex = 13
            rowBtn.MouseButton1Click:Connect(function()
                state.selectedTrollPlayer = p
                if gadgets.refreshPlayerLists then gadgets.refreshPlayerLists() end
            end)
        end
    end

    -- 2. Go To Mini-GUI Player List
    if ui.gotoList and ui.gotoList.Parent then
        for _, c in ipairs(ui.gotoList:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local idx = 0
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p ~= leaving then
                idx += 1
                local b = makeTileBtn(ui.gotoList, p.DisplayName, UDim2.new(1, 0, 0, 25), UDim2.new(), function(_, ctrl)
                    local root = getRoot()
                    local tRoot = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                    if root and tRoot then
                        root.AssemblyLinearVelocity = Vector3.zero
                        root.CFrame = tRoot.CFrame + Vector3.new(0, 2.2, 1.5)
                        task.delay(0.25, function() ctrl.set(false, true) end)
                    end
                end, 11)
                b.LayoutOrder = idx
            end
        end
    end

    -- 3. Refresh Map Teleport Directory if open
    if state.mapListOpen and ui.refreshMapList then
        ui.refreshMapList()
    end
end
gadgets.refreshPlayerLists()
track(Players.PlayerAdded:Connect(function() task.defer(gadgets.refreshPlayerLists) end))
track(Players.PlayerRemoving:Connect(function(p) gadgets.refreshPlayerLists(p) end))

-- ============================================================================
--  XXSmall Draggable Ghost Side Button (Tap to Open / Close Menu — Photo 2!)
-- ============================================================================
local sideGhost = make("TextButton", {
    Name = "GhostSideButton",
    Size = UDim2.fromOffset(36, 36),
    Position = UDim2.new(1, -50, 1, -52),
    BackgroundColor3 = BG_DARK,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    ZIndex = 20,
}, ui.gui)
corner(sideGhost, 9)
stroke(sideGhost, PURPLE, 2, 0)
local sgIcon = drawGhost(sideGhost, 26)
sgIcon.Position = UDim2.fromOffset(5, 5)

local ghostDragged = false
makeDraggable(sideGhost, sideGhost, function(moved)
    ghostDragged = moved
end)
sideGhost.MouseButton1Click:Connect(function()
    if ghostDragged then
        ghostDragged = false
        return
    end
    ui.main.Visible = not ui.main.Visible
end)

closeMainBtn.MouseButton1Click:Connect(function()
    ui.main.Visible = false
end)

-- Open on Main tab by default whenever user taps Ghost to open!
showTab("Main")

-- ============================================================================
--  Character Respawn Hook (Restores Speed, Default 25, & Re-gives Active Tools)
-- ============================================================================
local function setupCharacter(char)
    if not char then return end
    local hum = char:WaitForChild("Humanoid", 5)
    if not hum or unloaded then return end
    hum.AutoRotate = true
    hum.PlatformStand = false
    gadgets.applySpeed()
    hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if state.speedOn and not updatingSpeed and hum.WalkSpeed ~= state.speed then
            gadgets.applySpeed()
        end
    end)
    LocalPlayer:WaitForChild("Backpack", 5)
    if not unloaded then
        task.defer(function()
            if state.clickTpTool then giveClickTpTool() end
            if state.detectTool then giveDetectTool() end
            if state.grabTool then giveGrabTool() end
        end)
    end
end
if LocalPlayer.Character then task.spawn(setupCharacter, LocalPlayer.Character) end
track(LocalPlayer.CharacterAdded:Connect(setupCharacter))

-- ============================================================================
--  Clean Unload / Cleanup
-- ============================================================================
local function cleanupScript()
    if unloaded then return end
    unloaded = true

    state.infiniteJump = false
    state.speedOn = false
    state.fly = false
    state.noclip = false
    state.slowFall = false
    state.swim = false
    state.float = false
    state.freeCam = false
    state.antiFling = false
    state.flingOn = false
    state.camLock = false
    state.showFov = false
    state.mapOn = false
    state.grabTool = false
    state.detectTool = false
    state.clickTpTool = false
    state.trollRunning = false
    state.activeTrollMode = nil
    state.grabActive = false
    state.grabLocked = false
    state.grabOrbit = false
    state.grabSteady = false
    state.grabLow = false

    removeClickTpTool()
    removeDetectTool()
    removeGrabTool()
    gadgets.stopFreeCam()
    applyTimeOfDay(nil)
    applyPerspective("Default")

    local hum = getHum()
    if hum then
        pcall(function() hum.AutoRotate = true end)
        pcall(function() hum.PlatformStand = false end)
        pcall(function() hum.Sit = false end)
        pcall(function() hum.WalkSpeed = 16 end)
    end

    for _, e in pairs(gadgets.espPlayers) do
        if e.highlight then e.highlight:Destroy() end
        if e.label then e.label:Destroy() end
        for _, b in ipairs(e.bones) do if b and b.Parent then b:Destroy() end end
    end
    table.clear(gadgets.espPlayers)

    for _, conn in ipairs(connections) do
        pcall(function()
            if type(conn) == "thread" then task.cancel(conn)
            elseif conn and conn.Disconnect then conn:Disconnect() end
        end)
    end
    table.clear(connections)

    _G.__ReCreateCleanup = nil
    if highlightFolder and highlightFolder.Parent then highlightFolder:Destroy() end
    if ui.gui and ui.gui.Parent then ui.gui:Destroy() end
end

_G.__ReCreateCleanup = cleanupScript
print("ReCreate by Quirante (ReCreatevip.lua) loaded | ALLOWED_GAME_ID = " .. tostring(ALLOWED_GAME_ID))
