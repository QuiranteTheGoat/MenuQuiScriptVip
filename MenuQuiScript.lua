--========================================================
--                  QUISCRIPT v1.0.0
--                    By Quirante
--========================================================
-- Universal GUI | Executor Edition
-- UI ONLY - No gameplay modifications
--========================================================

-- GAME CONFIGURATION
local GAME_ID = 0 -- 0 = Universal; otherwise enter a specific PlaceId

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")

local Player = Players.LocalPlayer
local CurrentPlaceId = game.PlaceId
local CurrentUniverseId = game.GameId

local IsUniversal = GAME_ID == 0
local IsCorrectGame = IsUniversal or GAME_ID == CurrentPlaceId
local GameMode = IsUniversal and "Universal" or "Game Specific"
local GameStatus = IsUniversal and "Universal"
    or (IsCorrectGame and "Matched" or "Different Game")

-- GUI PARENT
local Parent
pcall(function()
    if gethui then
        Parent = gethui()
    end
end)
Parent = Parent or Player:WaitForChild("PlayerGui")

local Old = Parent:FindFirstChild("QuiScript")
if Old then Old:Destroy() end

-- CONFIGURATION
local Default = {
    MenuTransparency = 0.05,
    LogoTransparency = 0,
    Accent = Color3.fromRGB(255, 20, 45),
    Glow = true
}

local Config = {
    MenuTransparency = Default.MenuTransparency,
    LogoTransparency = Default.LogoTransparency,
    Accent = Default.Accent,
    Glow = Default.Glow
}

-- HELPERS
local function New(class, parent, properties)
    local object = Instance.new(class)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function Corner(object, radius)
    return New("UICorner", object, {
        CornerRadius = UDim.new(0, radius or 10)
    })
end

local function Stroke(object, color, thickness)
    return New("UIStroke", object, {
        Color = color or Config.Accent,
        Thickness = thickness or 1
    })
end

local function Label(parent, value, size, position, dimensions, font)
    return New("TextLabel", parent, {
        BackgroundTransparency = 1,
        Position = position,
        Size = dimensions,
        Text = value,
        TextColor3 = Color3.fromRGB(240, 240, 245),
        TextSize = size,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center
    })
end

local function Button(parent, value, position, dimensions)
    return New("TextButton", parent, {
        Position = position,
        Size = dimensions,
        BackgroundColor3 = Color3.fromRGB(25, 25, 32),
        Text = value,
        TextColor3 = Color3.fromRGB(240, 240, 245),
        TextSize = 14,
        Font = Enum.Font.GothamMedium,
        AutoButtonColor = false
    })
end

local function Card(parent, position, dimensions)
    local frame = New("Frame", parent, {
        Position = position,
        Size = dimensions,
        BackgroundColor3 = Color3.fromRGB(23, 23, 30),
        BackgroundTransparency = 0.05
    })
    Corner(frame, 12)
    Stroke(frame, Color3.fromRGB(48, 48, 58), 1)
    return frame
end

-- GAME DETECTION
local GameInfo = {
    Name = "Detecting...",
    PlaceId = CurrentPlaceId,
    UniverseId = CurrentUniverseId,
    Mode = GameMode,
    Status = GameStatus
}

local function DetectGame()
    local success, result = pcall(function()
        return MarketplaceService:GetProductInfo(
            CurrentPlaceId,
            Enum.InfoType.Asset
        )
    end)

    if success and result and result.Name then
        GameInfo.Name = result.Name
    else
        GameInfo.Name = "Place " .. tostring(CurrentPlaceId)
    end
    return GameInfo
end

-- SCREEN GUI
local Screen = New("ScreenGui", Parent, {
    Name = "QuiScript",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 9999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
})

-- FLOATING Q LAUNCHER
local Logo = Button(
    Screen, "Q",
    UDim2.new(0, 35, 0.5, -30),
    UDim2.fromOffset(60, 60)
)
Logo.Name = "FloatingQ"
Logo.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
Logo.TextSize = 34
Logo.Font = Enum.Font.GothamBold
Logo.TextColor3 = Color3.new(1, 1, 1)
Corner(Logo, 16)

local LogoStroke = Stroke(Logo, Config.Accent, 2)
local LogoGlow = Stroke(Logo, Config.Accent, 5)
LogoGlow.Transparency = 0.65

-- MAIN WINDOW
local Main = New("Frame", Screen, {
    Name = "MainMenu",
    Size = UDim2.fromOffset(720, 430),
    Position = UDim2.new(0.5, -360, 0.5, -215),
    BackgroundColor3 = Color3.fromRGB(10, 10, 15),
    BackgroundTransparency = Config.MenuTransparency,
    Visible = false,
    ClipsDescendants = true
})
Corner(Main, 18)

local MainStroke = Stroke(Main, Config.Accent, 2)
local MainGlow = Stroke(Main, Config.Accent, 5)
MainGlow.Transparency = 0.75

-- HEADER
local Header = New("Frame", Main, {
    Size = UDim2.new(1, 0, 0, 75),
    BackgroundColor3 = Color3.fromRGB(17, 12, 18),
    BackgroundTransparency = Config.MenuTransparency
})

local HeaderLine = New("Frame", Header, {
    Position = UDim2.new(0, 0, 1, -1),
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Config.Accent
})

Label(
    Header, "Q", 38,
    UDim2.fromOffset(23, 12),
    UDim2.fromOffset(48, 50),
    Enum.Font.GothamBold
).TextColor3 = Config.Accent

New("Frame", Header, {
    Position = UDim2.fromOffset(77, 15),
    Size = UDim2.new(0, 2, 0, 45),
    BackgroundColor3 = Config.Accent
})

Label(
    Header, "QuiScript", 26,
    UDim2.fromOffset(95, 8),
    UDim2.fromOffset(210, 35),
    Enum.Font.GothamBold
)

Label(
    Header, "By Quirante", 13,
    UDim2.fromOffset(97, 42),
    UDim2.fromOffset(180, 22)
).TextColor3 = Color3.fromRGB(170, 170, 180)

local Minimize = Button(
    Header, "−",
    UDim2.new(1, -100, 0, 17),
    UDim2.fromOffset(38, 38)
)

local Close = Button(
    Header, "×",
    UDim2.new(1, -52, 0, 17),
    UDim2.fromOffset(38, 38)
)
Corner(Minimize, 10)
Corner(Close, 10)

-- SIDEBAR
local Sidebar = New("Frame", Main, {
    Position = UDim2.fromOffset(0, 75),
    Size = UDim2.new(0, 155, 1, -75),
    BackgroundColor3 = Color3.fromRGB(13, 13, 19),
    BackgroundTransparency = Config.MenuTransparency
})

New("Frame", Main, {
    Position = UDim2.fromOffset(155, 75),
    Size = UDim2.new(0, 1, 1, -75),
    BackgroundColor3 = Color3.fromRGB(55, 35, 42)
})

Label(
    Sidebar, "QuiScript v1.0.0", 12,
    UDim2.new(0, 15, 1, -35),
    UDim2.new(1, -20, 0, 22)
).TextColor3 = Color3.fromRGB(145, 145, 155)

-- CONTENT AREA
local Content = New("Frame", Main, {
    Position = UDim2.fromOffset(170, 90),
    Size = UDim2.new(1, -185, 1, -105),
    BackgroundTransparency = 1
})

local CurrentPage = "Home"
local Navigation = {}

local function ClearContent()
    for _, child in ipairs(Content:GetChildren()) do
        child:Destroy()
    end
end

-- DRAG SYSTEM
local function MakeDraggable(object, handle)
    local dragging = false
    local dragStart
    local startPosition

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = object.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and (
            input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        ) then
            local delta = input.Position - dragStart
            object.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end)
end

MakeDraggable(Logo, Logo)
MakeDraggable(Main, Header)

-- SLIDER SYSTEM
local ActiveSlider

local function CreateSlider(parent, title, y, initial, callback)
    Label(
        parent, title, 13,
        UDim2.fromOffset(15, y),
        UDim2.fromOffset(180, 25)
    )

    local Track = New("Frame", parent, {
        Position = UDim2.new(0, 190, 0, y + 8),
        Size = UDim2.new(1, -270, 0, 7),
        BackgroundColor3 = Color3.fromRGB(55, 55, 65)
    })
    Corner(Track, 5)

    local Fill = New("Frame", Track, {
        Name = "SliderFill",
        Size = UDim2.new(initial, 0, 1, 0),
        BackgroundColor3 = Config.Accent
    })
    Corner(Fill, 5)

    local Knob = New("Frame", Track, {
        Size = UDim2.fromOffset(16, 16),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(initial, 0, 0.5, 0),
        BackgroundColor3 = Color3.new(1, 1, 1)
    })
    Corner(Knob, 20)

    local Value = Label(
        parent,
        tostring(math.floor(initial * 100)) .. "%",
        13,
        UDim2.new(1, -65, 0, y),
        UDim2.fromOffset(55, 25)
    )

    local function Update(input)
        if not Track.Parent then return end

        local percent = math.clamp(
            (input.Position.X - Track.AbsolutePosition.X)
            / Track.AbsoluteSize.X,
            0, 1
        )

        Fill.Size = UDim2.new(percent, 0, 1, 0)
        Knob.Position = UDim2.new(percent, 0, 0.5, 0)
        Value.Text = tostring(math.floor(percent * 100)) .. "%"
        callback(percent)
    end

    Track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            ActiveSlider = Update
            Update(input)
        end
    end)
end

UserInputService.InputChanged:Connect(function(input)
    if ActiveSlider and (
        input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
    ) then
        ActiveSlider(input)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        ActiveSlider = nil
    end
end)

-- APPEARANCE APPLICATION
local function ApplyAccent()
    MainStroke.Color = Config.Accent
    MainGlow.Color = Config.Accent
    LogoStroke.Color = Config.Accent
    LogoGlow.Color = Config.Accent
    HeaderLine.BackgroundColor3 = Config.Accent

    for _, nav in ipairs(Navigation) do
        if nav.Name == CurrentPage then
            nav.BackgroundColor3 = Config.Accent
        end
    end

    for _, child in ipairs(Content:GetDescendants()) do
        if child:IsA("Frame") and child.Name == "SliderFill" then
            child.BackgroundColor3 = Config.Accent
        end
    end
end

local function ApplyTransparency()
    -- Menu transparency affects the menu only.
    Main.BackgroundTransparency = Config.MenuTransparency
    Header.BackgroundTransparency = Config.MenuTransparency
    Sidebar.BackgroundTransparency = Config.MenuTransparency

    -- Logo transparency affects the Q launcher only.
    Logo.BackgroundTransparency = Config.LogoTransparency
    Logo.TextTransparency = Config.LogoTransparency

    LogoStroke.Transparency = Config.Glow and 0 or 0.8
    LogoGlow.Transparency = Config.Glow and 0.65 or 1
    MainGlow.Transparency = Config.Glow and 0.75 or 1
end

-- GAME INFORMATION DISPLAY
local GameInfo = {
    Name = "Detecting...",
    PlaceId = CurrentPlaceId,
    UniverseId = CurrentUniverseId,
    Mode = GameMode,
    Status = GameStatus
}

local function DetectGame()
    local success, result = pcall(function()
        return MarketplaceService:GetProductInfo(
            CurrentPlaceId,
            Enum.InfoType.Asset
        )
    end)

    if success and result and result.Name then
        GameInfo.Name = result.Name
    else
        GameInfo.Name = "Place " .. tostring(CurrentPlaceId)
    end

    return GameInfo
end

local function GameDetectionCard(parent, y)
    local frame = Card(
        parent,
        UDim2.fromOffset(5, y),
        UDim2.new(1, -10, 0, 145)
    )

    Label(
        frame, "Game Detection", 16,
        UDim2.fromOffset(15, 8),
        UDim2.new(1, -30, 0, 25),
        Enum.Font.GothamBold
    )

    local GameName = Label(
        frame, "Game: " .. GameInfo.Name, 12,
        UDim2.fromOffset(15, 39),
        UDim2.new(1, -30, 0, 20)
    )

    Label(
        frame, "Place ID: " .. tostring(CurrentPlaceId), 12,
        UDim2.fromOffset(15, 64),
        UDim2.new(1, -30, 0, 20)
    )

    Label(
        frame, "Universe ID: " .. tostring(CurrentUniverseId), 12,
        UDim2.fromOffset(15, 88),
        UDim2.new(1, -30, 0, 20)
    )

    local Status = Label(
        frame,
        "Mode: " .. GameMode .. "  |  " .. GameStatus,
        12,
        UDim2.fromOffset(15, 113),
        UDim2.new(1, -30, 0, 20)
    )

    Status.TextColor3 = IsCorrectGame
        and Color3.fromRGB(100, 230, 140)
        or Color3.fromRGB(255, 100, 100)

    task.spawn(function()
        DetectGame()
        if GameName.Parent then
            GameName.Text = "Game: " .. GameInfo.Name
        end
    end)

    return frame
end

-- PAGE SYSTEM
local function ShowPage(name)
    CurrentPage = name
    ClearContent()

    if name == "Home" then
        Label(
            Content, "Welcome to QuiScript!", 25,
            UDim2.fromOffset(5, 5),
            UDim2.new(1, -10, 0, 40),
            Enum.Font.GothamBold
        )

        Label(
            Content,
            "A simple, powerful and customizable GUI.",
            14,
            UDim2.fromOffset(7, 48),
            UDim2.new(1, -10, 0, 25)
        ).TextColor3 = Color3.fromRGB(160, 160, 170)

        local Welcome = Card(
            Content,
            UDim2.fromOffset(5, 90),
            UDim2.new(1, -10, 0, 75)
        )

        Label(
            Welcome, "Welcome back!", 18,
            UDim2.fromOffset(15, 10),
            UDim2.new(1, -30, 0, 25),
            Enum.Font.GothamBold
        )

        Label(
            Welcome, "QuiScript interface is ready.",
            13,
            UDim2.fromOffset(15, 40),
            UDim2.new(1, -30, 0, 22)
        ).TextColor3 = Color3.fromRGB(165, 165, 175)

        GameDetectionCard(Content, 180)

    elseif name == "Settings" then
        Label(
            Content, "Settings", 24,
            UDim2.fromOffset(5, 0),
            UDim2.new(1, -10, 0, 35),
            Enum.Font.GothamBold
        )

        Label(
            Content,
            "Customize your QuiScript experience.",
            13,
            UDim2.fromOffset(7, 35),
            UDim2.new(1, -10, 0, 25)
        ).TextColor3 = Color3.fromRGB(160, 160, 170)

        local Appearance = Card(
            Content,
            UDim2.fromOffset(5, 75),
            UDim2.new(1, -10, 0, 275)
        )

        Label(
            Appearance, "Appearance", 17,
            UDim2.fromOffset(15, 10),
            UDim2.new(1, -30, 0, 28),
            Enum.Font.GothamBold
        )

        CreateSlider(
            Appearance, "Menu Transparency", 52,
            Config.MenuTransparency,
            function(value)
                Config.MenuTransparency = value
                ApplyTransparency()
            end
        )

        CreateSlider(
            Appearance, "Logo Transparency", 105,
            Config.LogoTransparency,
            function(value)
                Config.LogoTransparency = value
                ApplyTransparency()
            end
        )

        Label(
            Appearance, "Accent Color", 13,
            UDim2.fromOffset(15, 165),
            UDim2.fromOffset(150, 25)
        )

        local Colors = {
            Color3.fromRGB(255, 20, 45),
            Color3.fromRGB(0, 140, 255),
            Color3.fromRGB(155, 50, 255),
            Color3.fromRGB(0, 210, 130),
            Color3.fromRGB(255, 150, 0),
            Color3.fromRGB(255, 220, 0)
        }

        for i, color in ipairs(Colors) do
            local Swatch = Button(
                Appearance, "",
                UDim2.new(0, 170 + (i - 1) * 43, 0, 163),
                UDim2.fromOffset(30, 30)
            )

            Swatch.BackgroundColor3 = color
            Corner(Swatch, 15)

            Swatch.MouseButton1Click:Connect(function()
                Config.Accent = color
                ApplyAccent()
            end)
        end

        Label(
            Appearance, "Glow Effect", 13,
            UDim2.fromOffset(15, 220),
            UDim2.fromOffset(150, 30)
        )

        local GlowButton = Button(
            Appearance,
            Config.Glow and "ON" or "OFF",
            UDim2.new(1, -85, 0, 215),
            UDim2.fromOffset(65, 32)
        )
        Corner(GlowButton, 15)

        local function UpdateGlow()
            GlowButton.Text = Config.Glow and "ON" or "OFF"
            GlowButton.BackgroundColor3 = Config.Glow
                and Config.Accent
                or Color3.fromRGB(55, 55, 60)
            ApplyTransparency()
        end

        GlowButton.MouseButton1Click:Connect(function()
            Config.Glow = not Config.Glow
            UpdateGlow()
        end)
        UpdateGlow()

        local Reset = Button(
            Content, "Reset UI",
            UDim2.fromOffset(5, 365),
            UDim2.new(0.48, -5, 0, 42)
        )
        Corner(Reset, 10)

        Reset.MouseButton1Click:Connect(function()
            Config.MenuTransparency = Default.MenuTransparency
            Config.LogoTransparency = Default.LogoTransparency
            Config.Accent = Default.Accent
            Config.Glow = Default.Glow
            ApplyAccent()
            ApplyTransparency()
            ShowPage("Settings")
        end)

        local Theme = Button(
            Content, "Default Theme",
            UDim2.new(0.52, 0, 0, 365),
            UDim2.new(0.48, -5, 0, 42)
        )
        Corner(Theme, 10)

        Theme.MouseButton1Click:Connect(function()
            Config.Accent = Default.Accent
            ApplyAccent()
        end)

    elseif name == "Info" then
        Label(
            Content, "Information", 24,
            UDim2.fromOffset(5, 5),
            UDim2.new(1, -10, 0, 40),
            Enum.Font.GothamBold
        )

        local Info = Card(
            Content,
            UDim2.fromOffset(5, 65),
            UDim2.new(1, -10, 0, 130)
        )

        Label(
            Info, "QuiScript v1.0.0", 17,
            UDim2.fromOffset(15, 15),
            UDim2.new(1, -30, 0, 30),
            Enum.Font.GothamBold
        )

        Label(
            Info, "Created By Quirante", 13,
            UDim2.fromOffset(15, 55),
            UDim2.new(1, -30, 0, 25)
        )

        Label(
            Info, "Universal GUI Interface", 12,
            UDim2.fromOffset(15, 85),
            UDim2.new(1, -30, 0, 20)
        ).TextColor3 = Color3.fromRGB(160, 160, 170)

    else
        Label(
            Content, name, 24,
            UDim2.fromOffset(5, 5),
            UDim2.new(1, -10, 0, 40),
            Enum.Font.GothamBold
        )

        local Placeholder = Card(
            Content,
            UDim2.fromOffset(5, 65),
            UDim2.new(1, -10, 0, 100)
        )

        Label(
            Placeholder, "No features added yet.", 14,
            UDim2.fromOffset(15, 35),
            UDim2.new(1, -30, 0, 25)
        ).TextColor3 = Color3.fromRGB(160, 160, 170)
    end

    ApplyAccent()
end

-- NAVIGATION
local Pages = {
    "Home",
    "Player",
    "Combat",
    "Visual",
    "Settings",
    "Info"
}

for i, name in ipairs(Pages) do
    local Nav = Button(
        Sidebar, name,
        UDim2.fromOffset(10, 12 + (i - 1) * 49),
        UDim2.new(1, -20, 0, 41)
    )

    Nav.Name = name
    Nav.TextXAlignment = Enum.TextXAlignment.Left
    Nav.TextSize = 14
    Corner(Nav, 10)

    table.insert(Navigation, Nav)

    Nav.MouseButton1Click:Connect(function()
        for _, item in ipairs(Navigation) do
            item.BackgroundTransparency = 1
        end

        Nav.BackgroundTransparency = 0.1
        ShowPage(name)
    end)
end

-- OPEN / CLOSE ANIMATION
local Open = false
local Busy = false
local OriginalSize = UDim2.fromOffset(720, 430)

local function ToggleMenu()
    if Busy then return end

    Open = not Open
    Busy = true

    if Open then
        Main.Visible = true
        Main.Size = UDim2.fromOffset(0, 0)

        local tween = TweenService:Create(
            Main,
            TweenInfo.new(
                0.25,
                Enum.EasingStyle.Back,
                Enum.EasingDirection.Out
            ),
            {Size = OriginalSize}
        )

        tween:Play()
        tween.Completed:Wait()
    else
        local tween = TweenService:Create(
            Main,
            TweenInfo.new(0.18, Enum.EasingStyle.Quad),
            {Size = UDim2.fromOffset(0, 0)}
        )

        tween:Play()
        tween.Completed:Wait()

        Main.Visible = false
        Main.Size = OriginalSize
    end

    Busy = false
end

Logo.MouseButton1Click:Connect(ToggleMenu)
Close.MouseButton1Click:Connect(ToggleMenu)
Minimize.MouseButton1Click:Connect(ToggleMenu)

-- INITIALIZE
ShowPage("Home")
Navigation[1].BackgroundTransparency = 0.1
ApplyAccent()
ApplyTransparency()

task.spawn(DetectGame)

print("================================")
print("       QuiScript v1.0.0")
print("          By Quirante")
print("================================")
print("Place ID: " .. tostring(CurrentPlaceId))
print("Universe ID: " .. tostring(CurrentUniverseId))
print("Game Mode: " .. GameMode)
print("Game Status: " .. GameStatus)
print("================================")
print("QuiScript GUI initialized!")
print("================================")
