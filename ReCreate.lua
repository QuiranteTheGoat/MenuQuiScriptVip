--[[
================================================================================
  ReCreate by Quirante  |  Universal & Custom-Game Roblox Luau GUI Script
================================================================================
  HOW TO CHANGE GAME ID:
  Edit GAME_ID below. Keep it as 0 for UNIVERSAL mode (works in any game),
  or replace 0 with a specific Roblox PlaceId (e.g. 142823291 for MM2).

  OVERVIEW:
  - Compact landscape Purple & White GUI ("ReCreate") + xxsmall draggable Ghost
  - 4 Horizontal Tabs: Main | Lock | Troll | Info
  - Every toggle starts OFF (no ON/OFF text — tap once to enable, tap again to disable)
  - Every GUI panel & the side Ghost icon are freely draggable
================================================================================
]]

--==============================================================================
--  CONFIGURATION (Easy Game ID Edit)
--==============================================================================
local GAME_ID = 0 -- <-- Change 0 to your target Roblox PlaceId (0 = Universal)

-- Optional custom detection keywords when using a specific GAME_ID
local GAME_PROFILES = {
	-- Example: [142823291] = { MurdererTools = {"knife"}, SheriffTools = {"gun", "revolver"} },
	-- Example: [15549603973] = { AnomalyNames = {"seek", "figure", "rush", "ambush", "screech"} },
}

--==============================================================================
--  MAIN ENTRYPOINT (Scoped cleanly to stay well below Luau's 200-local limit)
--==============================================================================
local function initReCreate()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local TweenService = game:GetService("TweenService")
	local Lighting = game:GetService("Lighting")
	local TeleportService = game:GetService("TeleportService")
	local HttpService = game:GetService("HttpService")
	local CollectionService = game:GetService("CollectionService")

	local LocalPlayer = Players.LocalPlayer
	local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
	local Camera = workspace.CurrentCamera
	local Mouse = LocalPlayer:GetMouse()

	-- Clean up any previous instance of ReCreate
	local function getGuiParent()
		local ok, target = pcall(function()
			if gethui then
				return gethui()
			end
			return game:GetService("CoreGui")
		end)
		if ok and target then
			return target
		end
		return PlayerGui
	end

	local GUI_PARENT = getGuiParent()

	local function cleanupOldInstance()
		for _, container in ipairs({ GUI_PARENT, PlayerGui }) do
			pcall(function()
				local old = container:FindFirstChild("ReCreateGUI")
				if old then
					old:Destroy()
				end
			end)
		end
		local oldCleanup = rawget(_G, "ReCreate_Cleanup")
		if type(oldCleanup) == "function" then
			pcall(oldCleanup)
		end
	end

	cleanupOldInstance()

	local ACTIVE_PROFILE = GAME_PROFILES[GAME_ID] or GAME_PROFILES[game.PlaceId] or {}

	if GAME_ID ~= 0 and game.PlaceId ~= GAME_ID then
		warn(string.format(
			"[ReCreate] GAME_ID is set to %d (current PlaceId: %d). Running Universal compatibility mode.",
			GAME_ID,
			game.PlaceId
		))
	end

	--==========================================================================
	--  THEME (PURPLE & WHITE)
	--==========================================================================
	local Theme = {
		BgDark       = Color3.fromRGB(26, 15, 46),
		BgPanel      = Color3.fromRGB(36, 20, 64),
		Header       = Color3.fromRGB(91, 33, 182),
		HeaderDark   = Color3.fromRGB(67, 24, 138),
		Accent       = Color3.fromRGB(139, 92, 246),
		AccentBright = Color3.fromRGB(167, 139, 250),
		White        = Color3.fromRGB(255, 255, 255),
		CardOff      = Color3.fromRGB(248, 245, 255),
		CardOn       = Color3.fromRGB(124, 58, 237),
		TextDark     = Color3.fromRGB(59, 20, 114),
		TextWhite    = Color3.fromRGB(255, 255, 255),
		TextSoft     = Color3.fromRGB(226, 214, 255),
		StrokeOff    = Color3.fromRGB(196, 181, 253),
		StrokeOn     = Color3.fromRGB(255, 255, 255),
		GreenDark    = Color3.fromRGB(14, 65, 38),
		GreenBright  = Color3.fromRGB(34, 197, 94),
		YellowDot    = Color3.fromRGB(250, 204, 21),
		RedDot       = Color3.fromRGB(239, 68, 68),
	}

	local TWEEN_FAST = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	--==========================================================================
	--  STATE (ALL FUNCTIONS DEFAULT TO OFF)
	--==========================================================================
	local State = {
		InfiniteJump    = false,
		SpeedEnabled    = false,
		SpeedValue      = 25, -- Default Speed = 25
		Noclip          = false,
		Fly             = false,
		MobileFly       = false,
		Float           = false,
		FloatTargetY    = nil,
		Swim            = false,
		SlowFall        = false,
		Fling           = false,
		AntiFling       = false,
		FreeCam         = false,
		ForceThird      = false,
		ForceFirst      = false,
		Night           = false,
		Day             = false,

		ESPHighlights   = false,
		ESPSkeleton     = false,
		ESPName         = false,
		ESPDistance     = false,

		TPMenu          = false,
		SavedTP         = nil,
		ClickTP         = false,
		GoToMenu        = false,
		DetectTool      = false,
		DetectEquipped  = false,
		MapEnabled      = false,
		MapListOpen     = false,

		CamLock         = false,
		FOVCircle       = false,
		ClosestDistance = false,
		RandomTarget    = false,
		RandomTargetPlr = nil,
		FOVRadius       = 150,
		LockSmoothness  = 0.25,
		LockMaxDist     = 120,

		SelectedTarget  = nil,
		ActiveTroll     = nil,

		GrabTool        = false,
		GrabActive      = false,
		GrabLocked      = false,
		GrabOrbit       = false,
		GrabSteady      = false,
		GrabRotate      = false,
		GrabLay         = false,
		GrabFly         = false,
		GrabUpHeld      = false,
		GrabDownHeld    = false,

		OrigClockTime   = Lighting.ClockTime,
		OrigMinZoom     = LocalPlayer.CameraMinZoomDistance,
		OrigMaxZoom     = LocalPlayer.CameraMaxZoomDistance,
		OrigWalkSpeed   = 16,

		Connections     = {},
		Drawings        = {},
		ESPData         = {},
		GrabbedParts    = {},
		MobileMoveVec   = Vector2.zero,
		MobileVert      = 0,
	}

	-- Shared UI & callback registries (prevents any forward-reference issues)
	local UI = {}
	local ToggleRefs = {}
	local Callbacks = {}

	local function getCharParts()
		local char = LocalPlayer.Character
		if not char then return nil, nil, nil, nil end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
		local head = char:FindFirstChild("Head")
		if hum and hum.Health <= 0 then
			return nil, nil, nil, nil
		end
		return char, hum, root, head
	end

	local function trackConn(conn)
		table.insert(State.Connections, conn)
		return conn
	end

	--==========================================================================
	--  UI PRIMITIVE HELPERS
	--==========================================================================
	local function addCorner(inst, radius)
		local c = Instance.new("UICorner")
		c.CornerRadius = typeof(radius) == "UDim" and radius or UDim.new(0, radius or 6)
		c.Parent = inst
		return c
	end

	local function addStroke(inst, color, thickness, transparency)
		local s = Instance.new("UIStroke")
		s.Color = color or Theme.StrokeOff
		s.Thickness = thickness or 1.2
		s.Transparency = transparency or 0
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = inst
		return s
	end

	local function addPadding(inst, top, bottom, left, right)
		local p = Instance.new("UIPadding")
		p.PaddingTop = UDim.new(0, top or 4)
		p.PaddingBottom = UDim.new(0, bottom or 4)
		p.PaddingLeft = UDim.new(0, left or 4)
		p.PaddingRight = UDim.new(0, right or 4)
		p.Parent = inst
		return p
	end

	local function makeDraggable(handle, target, onClick)
		local dragging = false
		local dragInput = nil
		local startPos = nil
		local startFramePos = nil
		local movedDist = 0

		handle.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragInput = input
				startPos = input.Position
				startFramePos = target.Position
				movedDist = 0
			end
		end)

		UserInputService.InputChanged:Connect(function(input)
			if dragging and input == dragInput then
				local delta = input.Position - startPos
				movedDist = math.max(movedDist, (Vector2.new(delta.X, delta.Y)).Magnitude)
				if movedDist >= 4 then
					target.Position = UDim2.new(
						startFramePos.X.Scale,
						startFramePos.X.Offset + delta.X,
						startFramePos.Y.Scale,
						startFramePos.Y.Offset + delta.Y
					)
				end
			end
		end)

		UserInputService.InputEnded:Connect(function(input)
			if dragging and input == dragInput then
				dragging = false
				dragInput = nil
				if movedDist < 6 and onClick then
					onClick()
				end
			end
		end)
	end

	local function styleToggleButton(btn, isOn)
		local stroke = btn:FindFirstChildOfClass("UIStroke")
		TweenService:Create(btn, TWEEN_FAST, {
			BackgroundColor3 = isOn and Theme.CardOn or Theme.CardOff,
			TextColor3 = isOn and Theme.TextWhite or Theme.TextDark,
		}):Play()
		if stroke then
			TweenService:Create(stroke, TWEEN_FAST, {
				Color = isOn and Theme.StrokeOn or Theme.StrokeOff,
				Thickness = isOn and 1.5 or 1,
			}):Play()
		end
	end

	local function createSmallPanel(name, titleText, size, pos, parent)
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.Size = size
		frame.Position = pos
		frame.BackgroundColor3 = Theme.BgDark
		frame.BackgroundTransparency = 0.06
		frame.BorderSizePixel = 0
		frame.Active = true
		frame.Visible = false
		frame.Parent = parent
		addCorner(frame, 8)
		addStroke(frame, Theme.Accent, 1.4, 0.15)

		local header = Instance.new("Frame")
		header.Name = "Header"
		header.Size = UDim2.new(1, 0, 0, 20)
		header.BackgroundColor3 = Theme.Header
		header.BorderSizePixel = 0
		header.Parent = frame
		addCorner(header, 8)

		local cover = Instance.new("Frame")
		cover.Size = UDim2.new(1, 0, 0, 8)
		cover.Position = UDim2.new(0, 0, 1, -8)
		cover.BackgroundColor3 = Theme.Header
		cover.BorderSizePixel = 0
		cover.Parent = header

		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.Size = UDim2.new(1, -8, 1, 0)
		title.Position = UDim2.new(0, 6, 0, 0)
		title.BackgroundTransparency = 1
		title.Text = titleText
		title.TextColor3 = Theme.TextWhite
		title.Font = Enum.Font.GothamBold
		title.TextSize = 10
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Parent = header

		return frame, header
	end

	local function createSlider(parent, labelText, minVal, maxVal, defaultVal, step, decimals, onChange)
		local holder = Instance.new("Frame")
		holder.Size = UDim2.new(1, 0, 0, 26)
		holder.BackgroundColor3 = Theme.BgPanel
		holder.BorderSizePixel = 0
		holder.Parent = parent
		addCorner(holder, 6)
		addStroke(holder, Theme.Accent, 1, 0.55)

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -12, 0, 12)
		label.Position = UDim2.new(0, 6, 0, 2)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextSize = 9
		label.TextColor3 = Theme.TextSoft
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = holder

		local barBg = Instance.new("TextButton")
		barBg.Text = ""
		barBg.AutoButtonColor = false
		barBg.Size = UDim2.new(1, -12, 0, 7)
		barBg.Position = UDim2.new(0, 6, 0, 16)
		barBg.BackgroundColor3 = Theme.CardOff
		barBg.BorderSizePixel = 0
		barBg.Parent = holder
		addCorner(barBg, 4)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.BackgroundColor3 = Theme.Accent
		fill.BorderSizePixel = 0
		fill.Parent = barBg
		addCorner(fill, 4)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(11, 11)
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.Position = UDim2.new(1, 0, 0.5, 0)
		knob.BackgroundColor3 = Theme.White
		knob.BorderSizePixel = 0
		knob.Parent = fill
		addCorner(knob, 1)
		addStroke(knob, Theme.Header, 1.5, 0)

		local dragging = false

		local function formatVal(v)
			if decimals and decimals > 0 then
				return string.format("%." .. tostring(decimals) .. "f", v)
			end
			return tostring(math.floor(v + 0.5))
		end

		local function setVal(v, fire)
			local clamped = math.clamp(v, minVal, maxVal)
			if step and step > 0 then
				clamped = math.floor((clamped / step) + 0.5) * step
			end
			clamped = math.clamp(clamped, minVal, maxVal)
			local alpha = (clamped - minVal) / math.max(maxVal - minVal, 1e-6)
			fill.Size = UDim2.new(alpha, 0, 1, 0)
			label.Text = labelText .. ": " .. formatVal(clamped)
			if fire and onChange then
				onChange(clamped)
			end
		end

		setVal(defaultVal, false)

		local function updateFromX(x)
			local absPos = barBg.AbsolutePosition.X
			local absSize = math.max(barBg.AbsoluteSize.X, 1)
			local alpha = math.clamp((x - absPos) / absSize, 0, 1)
			setVal(minVal + alpha * (maxVal - minVal), true)
		end

		barBg.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				updateFromX(input.Position.X)
			end
		end)

		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				updateFromX(input.Position.X)
			end
		end)

		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)

		return holder, setVal
	end

	--==========================================================================
	--  SCREEN GUI ROOT & XXSMALL GHOST BUTTON
	--==========================================================================
	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "ReCreateGUI"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ScreenGui.IgnoreGuiInset = true
	pcall(function()
		ScreenGui.Parent = GUI_PARENT
	end)
	if not ScreenGui.Parent then
		ScreenGui.Parent = PlayerGui
	end
	UI.ScreenGui = ScreenGui

	local MainMenuOpen = false

	local GhostButton = Instance.new("TextButton")
	GhostButton.Name = "ReCreateGhost"
	GhostButton.Text = ""
	GhostButton.AutoButtonColor = false
	GhostButton.Size = UDim2.fromOffset(36, 36)
	GhostButton.Position = UDim2.new(0, 14, 0.5, -18)
	GhostButton.BackgroundColor3 = Theme.Header
	GhostButton.BorderSizePixel = 0
	GhostButton.Parent = ScreenGui
	addCorner(GhostButton, 1)
	local GhostStroke = addStroke(GhostButton, Theme.White, 2, 0.1)

	local GhostIcon = Instance.new("Frame")
	GhostIcon.Name = "GhostIcon"
	GhostIcon.Size = UDim2.fromOffset(20, 22)
	GhostIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	GhostIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
	GhostIcon.BackgroundTransparency = 1
	GhostIcon.Parent = GhostButton

	local GBody = Instance.new("Frame")
	GBody.Size = UDim2.fromOffset(18, 17)
	GBody.Position = UDim2.new(0.5, -9, 0, 0)
	GBody.BackgroundColor3 = Theme.White
	GBody.BorderSizePixel = 0
	GBody.Parent = GhostIcon
	addCorner(GBody, UDim.new(0.5, 0))

	local GLower = Instance.new("Frame")
	GLower.Size = UDim2.fromOffset(18, 8)
	GLower.Position = UDim2.new(0.5, -9, 0, 9)
	GLower.BackgroundColor3 = Theme.White
	GLower.BorderSizePixel = 0
	GLower.Parent = GhostIcon

	for i = 0, 2 do
		local scallop = Instance.new("Frame")
		scallop.Size = UDim2.fromOffset(6, 6)
		scallop.Position = UDim2.new(0, i * 6, 1, -6)
		scallop.BackgroundColor3 = Theme.White
		scallop.BorderSizePixel = 0
		scallop.Parent = GhostIcon
		addCorner(scallop, UDim.new(1, 0))
	end

	local EyeL = Instance.new("Frame")
	EyeL.Size = UDim2.fromOffset(3, 4)
	EyeL.Position = UDim2.fromOffset(5, 6)
	EyeL.BackgroundColor3 = Theme.HeaderDark
	EyeL.BorderSizePixel = 0
	EyeL.Parent = GhostIcon
	addCorner(EyeL, 1)

	local EyeR = Instance.new("Frame")
	EyeR.Size = UDim2.fromOffset(3, 4)
	EyeR.Position = UDim2.fromOffset(12, 6)
	EyeR.BackgroundColor3 = Theme.HeaderDark
	EyeR.BorderSizePixel = 0
	EyeR.Parent = GhostIcon
	addCorner(EyeR, 1)

	local Mouth = Instance.new("Frame")
	Mouth.Size = UDim2.fromOffset(4, 2)
	Mouth.Position = UDim2.fromOffset(8, 11)
	Mouth.BackgroundColor3 = Theme.Accent
	Mouth.BorderSizePixel = 0
	Mouth.Parent = GhostIcon
	addCorner(Mouth, 1)

	--==========================================================================
	--  MAIN COMPACT LANDSCAPE MENU ("ReCreate", 364 x 220)
	--==========================================================================
	local MainFrame = Instance.new("Frame")
	MainFrame.Name = "MainFrame"
	MainFrame.Size = UDim2.fromOffset(364, 220)
	MainFrame.Position = UDim2.new(0.5, -182, 0.5, -110)
	MainFrame.BackgroundColor3 = Theme.BgDark
	MainFrame.BackgroundTransparency = 0.05
	MainFrame.BorderSizePixel = 0
	MainFrame.Visible = false
	MainFrame.ClipsDescendants = true
	MainFrame.Parent = ScreenGui
	addCorner(MainFrame, 10)
	addStroke(MainFrame, Theme.Accent, 1.6, 0.1)
	UI.MainFrame = MainFrame

	local TopBar = Instance.new("Frame")
	TopBar.Name = "TopBar"
	TopBar.Size = UDim2.new(1, 0, 0, 28)
	TopBar.BackgroundColor3 = Theme.Header
	TopBar.BorderSizePixel = 0
	TopBar.Parent = MainFrame
	addCorner(TopBar, 10)

	local TopCover = Instance.new("Frame")
	TopCover.Size = UDim2.new(1, 0, 0, 10)
	TopCover.Position = UDim2.new(0, 0, 1, -10)
	TopCover.BackgroundColor3 = Theme.Header
	TopCover.BorderSizePixel = 0
	TopCover.Parent = TopBar

	local BrandLabel = Instance.new("TextLabel")
	BrandLabel.Size = UDim2.fromOffset(72, 28)
	BrandLabel.Position = UDim2.fromOffset(8, 0)
	BrandLabel.BackgroundTransparency = 1
	BrandLabel.Text = "ReCreate"
	BrandLabel.Font = Enum.Font.GothamBlack
	BrandLabel.TextSize = 12
	BrandLabel.TextColor3 = Theme.TextWhite
	BrandLabel.TextXAlignment = Enum.TextXAlignment.Left
	BrandLabel.Parent = TopBar

	local TabHolder = Instance.new("Frame")
	TabHolder.Size = UDim2.new(1, -82, 1, -4)
	TabHolder.Position = UDim2.fromOffset(78, 2)
	TabHolder.BackgroundTransparency = 1
	TabHolder.Parent = TopBar

	local TabLayout = Instance.new("UIListLayout")
	TabLayout.FillDirection = Enum.FillDirection.Horizontal
	TabLayout.Padding = UDim.new(0, 4)
	TabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	TabLayout.Parent = TabHolder

	local PagesFolder = Instance.new("Frame")
	PagesFolder.Name = "Pages"
	PagesFolder.Size = UDim2.new(1, 0, 1, -28)
	PagesFolder.Position = UDim2.fromOffset(0, 28)
	PagesFolder.BackgroundTransparency = 1
	PagesFolder.Parent = MainFrame

	local Tabs = {}
	local Pages = {}
	local ActiveTabName = nil

	local function selectTab(name)
		ActiveTabName = name
		for tabName, btn in pairs(Tabs) do
			local isSel = (tabName == name)
			TweenService:Create(btn, TWEEN_FAST, {
				BackgroundColor3 = isSel and Theme.White or Theme.HeaderDark,
				TextColor3 = isSel and Theme.TextDark or Theme.TextSoft,
			}):Play()
		end
		for pageName, page in pairs(Pages) do
			page.Visible = (pageName == name)
		end
	end

	for _, tabName in ipairs({ "Main", "Lock", "Troll", "Info" }) do
		local btn = Instance.new("TextButton")
		btn.Name = tabName .. "Tab"
		btn.Size = UDim2.fromOffset(67, 20)
		btn.BackgroundColor3 = Theme.HeaderDark
		btn.Text = tabName
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 10
		btn.TextColor3 = Theme.TextSoft
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Parent = TabHolder
		addCorner(btn, 5)
		btn.MouseButton1Click:Connect(function()
			selectTab(tabName)
		end)
		Tabs[tabName] = btn
	end

	local function createPage(name)
		local page = Instance.new("Frame")
		page.Name = name .. "Page"
		page.Size = UDim2.new(1, 0, 1, 0)
		page.BackgroundTransparency = 1
		page.Visible = false
		page.Parent = PagesFolder
		Pages[name] = page
		return page
	end

	local function createTogglePill(parent, text, size, callback)
		local btn = Instance.new("TextButton")
		btn.Size = size
		btn.BackgroundColor3 = Theme.CardOff
		btn.TextColor3 = Theme.TextDark
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 10
		btn.Text = text
		btn.TextTruncate = Enum.TextTruncate.AtEnd
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Parent = parent
		addCorner(btn, 6)
		addStroke(btn, Theme.StrokeOff, 1, 0)

		local isOn = false
		local api = {}

		function api:Set(val, silent)
			isOn = val and true or false
			styleToggleButton(btn, isOn)
			if not silent and callback then
				task.spawn(callback, isOn)
			end
		end

		function api:Get()
			return isOn
		end

		btn.MouseButton1Click:Connect(function()
			api:Set(not isOn, false)
		end)

		api.Button = btn
		return api
	end

	local function createActionPill(parent, text, size, callback)
		local btn = Instance.new("TextButton")
		btn.Size = size
		btn.BackgroundColor3 = Theme.Accent
		btn.TextColor3 = Theme.TextWhite
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 10
		btn.Text = text
		btn.TextTruncate = Enum.TextTruncate.AtEnd
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Parent = parent
		addCorner(btn, 6)
		addStroke(btn, Theme.White, 1, 0.25)

		btn.MouseButton1Click:Connect(function()
			TweenService:Create(btn, TWEEN_FAST, { BackgroundColor3 = Theme.Header }):Play()
			task.delay(0.14, function()
				if btn and btn.Parent then
					TweenService:Create(btn, TWEEN_FAST, { BackgroundColor3 = Theme.Accent }):Play()
				end
			end)
			if callback then
				task.spawn(callback, btn)
			end
		end)
		return btn
	end

	--==========================================================================
	--  DETECTION ENGINE (COMMON ROBLOX CONVENTIONS + NPC/ANOMALY SAFE/UNSAFE)
	--==========================================================================
	local ANOMALY_KEYWORDS = ACTIVE_PROFILE.AnomalyNames or {
		"anomaly", "monster", "entity", "nextbot", "killer", "seeker", "stalker",
		"demon", "smiler", "rush", "ambush", "screech", "figure", "seek",
		"a-60", "a60", "mimic", "creature", "beast", "mutant", "slasher",
		"skinwalker", "wendigo", "siren", "scp", "horror", "phantom", "crawler",
	}

	local HOSTILE_KEYWORDS = {
		"hostile", "unsafe", "killer", "enemy", "attack", "chase", "aggro", "damage", "monster", "anomaly",
	}

	local SAFE_KEYWORDS = {
		"safe", "friendly", "shop", "merchant", "vendor", "civilian", "passive", "dummy", "trainer", "quest", "ally",
	}

	local MURDERER_TOOLS = ACTIVE_PROFILE.MurdererTools or { "knife", "dagger", "blade", "machete", "scythe" }
	local SHERIFF_TOOLS  = ACTIVE_PROFILE.SheriffTools or { "gun", "revolver", "pistol", "sheriff", "blaster", "shotgun" }
	local IMPOSTER_WORDS = { "imposter", "impostor", "sabotage", "vent", "shapeshifter" }

	local function containsAny(str, list)
		local low = string.lower(str or "")
		for _, kw in ipairs(list) do
			if string.find(low, kw, 1, true) then
				return true
			end
		end
		return false
	end

	local function isAnomalyModel(model)
		if not model or not model:IsA("Model") then return false end
		for _, tag in ipairs({ "Anomaly", "Monster", "Entity", "Nextbot", "Killer", "Hostile", "Threat" }) do
			if CollectionService:HasTag(model, tag) then
				return true
			end
		end
		for _, attr in ipairs({ "Anomaly", "IsAnomaly", "Monster", "Entity", "Hostile" }) do
			if model:GetAttribute(attr) == true then
				return true
			end
		end
		local roleAttr = model:GetAttribute("Role") or model:GetAttribute("Type") or model:GetAttribute("Entity")
		if type(roleAttr) == "string" and containsAny(roleAttr, ANOMALY_KEYWORDS) then
			return true
		end
		if containsAny(model.Name, SAFE_KEYWORDS) then
			return false
		end
		return containsAny(model.Name, ANOMALY_KEYWORDS)
	end

	local function isNPCSafe(model, root, myPos)
		if CollectionService:HasTag(model, "Safe") or CollectionService:HasTag(model, "Friendly") or model:GetAttribute("Safe") == true then
			return true
		end
		if CollectionService:HasTag(model, "Unsafe") or CollectionService:HasTag(model, "Hostile") or model:GetAttribute("Unsafe") == true then
			return false
		end
		if containsAny(model.Name, SAFE_KEYWORDS) then
			return true
		end
		if containsAny(model.Name, HOSTILE_KEYWORDS) then
			return false
		end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("Tool") and containsAny(d.Name, MURDERER_TOOLS) then
				return false
			end
			if d:IsA("LuaSourceContainer") and containsAny(d.Name, { "damage", "kill", "attack", "chase", "hostile", "aggro", "hurt" }) then
				return false
			end
		end
		if root and myPos then
			local dist = (root.Position - myPos).Magnitude
			local speed = root.AssemblyLinearVelocity.Magnitude
			if dist < 32 and speed > 8 then
				local toPlayer = myPos - root.Position
				if toPlayer.Magnitude > 0.1 and toPlayer.Unit:Dot(root.AssemblyLinearVelocity.Unit) > 0.55 then
					return false
				end
			end
		end
		return true
	end

	local function isAnomalySafe(model, root, myPos)
		if CollectionService:HasTag(model, "Safe") or CollectionService:HasTag(model, "Friendly") or model:GetAttribute("Safe") == true then
			return true
		end
		if root and myPos then
			local dist = (root.Position - myPos).Magnitude
			if dist > 85 and not containsAny(model.Name, { "killer", "demon", "anomaly", "scp" }) then
				return true
			end
		end
		return false
	end

	local function classifyPlayerRole(plr)
		local char = plr.Character
		local backpack = plr:FindFirstChildOfClass("Backpack")

		local function scanContainer(container, wordList)
			if not container then return false end
			for _, item in ipairs(container:GetChildren()) do
				if item:IsA("Tool") and containsAny(item.Name, wordList) then
					return true
				end
			end
			return false
		end

		for _, tag in ipairs({ "Imposter", "Impostor" }) do
			if CollectionService:HasTag(plr, tag) or (char and CollectionService:HasTag(char, tag)) then
				return "Imposter"
			end
		end
		if CollectionService:HasTag(plr, "Murderer") or (char and CollectionService:HasTag(char, "Murderer")) then
			return "Murderer"
		end
		if CollectionService:HasTag(plr, "Sheriff") or (char and CollectionService:HasTag(char, "Sheriff")) then
			return "Sheriff"
		end

		local roleAttr = plr:GetAttribute("Role") or plr:GetAttribute("TeamRole") or (char and char:GetAttribute("Role"))
		if type(roleAttr) == "string" then
			if containsAny(roleAttr, IMPOSTER_WORDS) then return "Imposter" end
			if containsAny(roleAttr, { "murderer", "murder", "killer" }) then return "Murderer" end
			if containsAny(roleAttr, { "sheriff", "cop", "hero" }) then return "Sheriff" end
		end

		if plr.Team then
			local tname = plr.Team.Name
			if containsAny(tname, IMPOSTER_WORDS) then return "Imposter" end
			if containsAny(tname, { "murderer", "murder" }) then return "Murderer" end
			if containsAny(tname, { "sheriff" }) then return "Sheriff" end
		end

		if scanContainer(char, IMPOSTER_WORDS) or scanContainer(backpack, IMPOSTER_WORDS) then
			return "Imposter"
		end
		if scanContainer(char, MURDERER_TOOLS) or scanContainer(backpack, MURDERER_TOOLS) then
			return "Murderer"
		end
		if scanContainer(char, SHERIFF_TOOLS) or scanContainer(backpack, SHERIFF_TOOLS) then
			return "Sheriff"
		end

		return "Player"
	end

	local DetectedEntities = {
		Players = {},
		NPCs = {},
		Anomalies = {},
		Counts = { Player = 0, NPC = 0, Anomaly = 0, Imposter = 0, Murderer = 0, Sheriff = 0 },
		NPCSafeCount = 0,
		NPCUnsafeCount = 0,
		AnomSafeCount = 0,
		AnomUnsafeCount = 0,
		NearestMeters = nil,
	}

	local lastScanTime = 0
	local function scanWorldEntities(force)
		local now = os.clock()
		if not force and (now - lastScanTime) < 0.2 then
			return DetectedEntities
		end
		lastScanTime = now

		local _, _, myRoot = getCharParts()
		local myPos = myRoot and myRoot.Position or Camera.CFrame.Position

		local res = {
			Players = {},
			NPCs = {},
			Anomalies = {},
			Counts = { Player = 0, NPC = 0, Anomaly = 0, Imposter = 0, Murderer = 0, Sheriff = 0 },
			NPCSafeCount = 0,
			NPCUnsafeCount = 0,
			AnomSafeCount = 0,
			AnomUnsafeCount = 0,
			NearestMeters = nil,
		}

		local nearestStuds = math.huge
		local function considerDistance(pos)
			if not pos then return end
			local studs = (pos - myPos).Magnitude
			if studs < nearestStuds then
				nearestStuds = studs
			end
		end

		local playerChars = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character then
				playerChars[plr.Character] = true
				local role = classifyPlayerRole(plr)
				res.Counts[role] = (res.Counts[role] or 0) + 1
				if plr ~= LocalPlayer then
					res.Counts.Player += 1
					local root = plr.Character:FindFirstChild("HumanoidRootPart") or plr.Character:FindFirstChild("Head")
					if root then
						table.insert(res.Players, {
							name = plr.Name,
							displayName = plr.DisplayName,
							root = root,
							role = role,
							player = plr,
						})
						considerDistance(root.Position)
					end
				end
			end
		end

		local seenModels = {}
		for _, inst in ipairs(workspace:GetDescendants()) do
			if inst:IsA("Humanoid") then
				local model = inst.Parent
				if model and model:IsA("Model") and not playerChars[model] and not seenModels[model] and inst.Health > 0 then
					seenModels[model] = true
					local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Head") or model:FindFirstChild("Torso")
					if root then
						if isAnomalyModel(model) then
							local safe = isAnomalySafe(model, root, myPos)
							if safe then res.AnomSafeCount += 1 else res.AnomUnsafeCount += 1 end
							res.Counts.Anomaly += 1
							table.insert(res.Anomalies, {
								name = model.Name,
								root = root,
								model = model,
								safe = safe,
							})
							considerDistance(root.Position)
						else
							local safe = isNPCSafe(model, root, myPos)
							if safe then res.NPCSafeCount += 1 else res.NPCUnsafeCount += 1 end
							res.Counts.NPC += 1
							table.insert(res.NPCs, {
								name = model.Name,
								root = root,
								model = model,
								safe = safe,
							})
							considerDistance(root.Position)
						end
					end
				end
			end
		end

		if nearestStuds < math.huge then
			local meters = math.floor(nearestStuds * 0.28 + 0.5)
			res.NearestMeters = math.clamp(meters, 1, 1000)
		end

		DetectedEntities = res
		return res
	end

	--==========================================================================
	--  CORE FEATURE ENGINES (MOVEMENT, ESP, CAMERA LOCK, TOOLS, TROLL, GRAB)
	--==========================================================================
	do
		-- Infinite Jump
		trackConn(UserInputService.JumpRequest:Connect(function()
			if State.InfiniteJump then
				local _, hum = getCharParts()
				if hum then
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
				end
			end
		end))

		-- Night / Day
		Callbacks.applyNight = function(enabled)
			State.Night = enabled
			if enabled then
				if State.Day and ToggleRefs.Day then
					ToggleRefs.Day:Set(false, true)
					State.Day = false
				end
				Lighting.ClockTime = 0
			elseif not State.Day then
				Lighting.ClockTime = State.OrigClockTime
			end
		end

		Callbacks.applyDay = function(enabled)
			State.Day = enabled
			if enabled then
				if State.Night and ToggleRefs.Night then
					ToggleRefs.Night:Set(false, true)
					State.Night = false
				end
				Lighting.ClockTime = 14
			elseif not State.Night then
				Lighting.ClockTime = State.OrigClockTime
			end
		end

		-- Force 3rd / Force 1st Person
		Callbacks.applyForceThird = function(enabled)
			State.ForceThird = enabled
			if enabled then
				if State.ForceFirst and ToggleRefs.ForceFirst then
					ToggleRefs.ForceFirst:Set(false, true)
					State.ForceFirst = false
				end
				LocalPlayer.CameraMode = Enum.CameraMode.Classic
				LocalPlayer.CameraMinZoomDistance = 10
				LocalPlayer.CameraMaxZoomDistance = 12
			else
				LocalPlayer.CameraMode = Enum.CameraMode.Classic
				LocalPlayer.CameraMinZoomDistance = State.OrigMinZoom
				LocalPlayer.CameraMaxZoomDistance = State.OrigMaxZoom
			end
		end

		Callbacks.applyForceFirst = function(enabled)
			State.ForceFirst = enabled
			if enabled then
				if State.ForceThird and ToggleRefs.ForceThird then
					ToggleRefs.ForceThird:Set(false, true)
					State.ForceThird = false
				end
				LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
			else
				LocalPlayer.CameraMode = Enum.CameraMode.Classic
				LocalPlayer.CameraMinZoomDistance = State.OrigMinZoom
				LocalPlayer.CameraMaxZoomDistance = State.OrigMaxZoom
			end
		end

		-- Free Cam
		local freeCamConn = nil
		local fcPos = Vector3.zero
		local fcYaw, fcPitch = 0, 0
		local fcRightDown = false
		local fcTouchStart = nil

		Callbacks.setFreeCam = function(enabled)
			State.FreeCam = enabled
			if freeCamConn then
				freeCamConn:Disconnect()
				freeCamConn = nil
			end
			if enabled then
				fcPos = Camera.CFrame.Position
				local rx, ry = Camera.CFrame:ToEulerAnglesYXZ()
				fcPitch, fcYaw = rx, ry
				Camera.CameraType = Enum.CameraType.Scriptable
				freeCamConn = RunService.RenderStepped:Connect(function(dt)
					if not State.FreeCam then return end
					local rot = CFrame.Angles(0, fcYaw, 0) * CFrame.Angles(fcPitch, 0, 0)
					local move = Vector3.zero
					if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += rot.LookVector end
					if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= rot.LookVector end
					if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= rot.RightVector end
					if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += rot.RightVector end
					if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) then move += Vector3.yAxis end
					if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then move -= Vector3.yAxis end
					if move.Magnitude > 0 then
						fcPos += move.Unit * (math.max(State.SpeedValue * 1.4, 40) * dt)
					end
					Camera.CFrame = CFrame.new(fcPos) * rot
				end)
			else
				local _, hum = getCharParts()
				Camera.CameraType = Enum.CameraType.Custom
				if hum then Camera.CameraSubject = hum end
			end
		end

		trackConn(UserInputService.InputBegan:Connect(function(input, gp)
			if not State.FreeCam or gp then return end
			if input.UserInputType == Enum.UserInputType.MouseButton2 then
				fcRightDown = true
			elseif input.UserInputType == Enum.UserInputType.Touch then
				fcTouchStart = input.Position
			end
		end))
		trackConn(UserInputService.InputChanged:Connect(function(input)
			if not State.FreeCam then return end
			if fcRightDown and input.UserInputType == Enum.UserInputType.MouseMovement then
				fcYaw -= input.Delta.X * 0.005
				fcPitch = math.clamp(fcPitch - input.Delta.Y * 0.005, -1.45, 1.45)
			elseif fcTouchStart and input.UserInputType == Enum.UserInputType.Touch then
				local d = input.Position - fcTouchStart
				fcTouchStart = input.Position
				fcYaw -= d.X * 0.006
				fcPitch = math.clamp(fcPitch - d.Y * 0.006, -1.45, 1.45)
			end
		end))
		trackConn(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton2 then
				fcRightDown = false
			elseif input.UserInputType == Enum.UserInputType.Touch then
				fcTouchStart = nil
			end
		end))

		-- BodyMover controllers (Fly, Mobile Fly, Float, Swim, Slow Fall, Fling, Anti-Fling)
		local flyBV, flyBG = nil, nil
		local swimBV, swimBG = nil, nil
		local floatBV, slowFallBV, flingBAV = nil, nil, nil
		local savedCharCollide = {}
		UI._resetMovers = function()
			for _, m in ipairs({ flyBV, flyBG, swimBV, swimBG, floatBV, slowFallBV, flingBAV }) do
				if m and m.Parent then m:Destroy() end
			end
			flyBV, flyBG, swimBV, swimBG, floatBV, slowFallBV, flingBAV = nil, nil, nil, nil, nil, nil, nil
			table.clear(savedCharCollide)
		end

		local function destroyMover(m)
			if m and m.Parent then m:Destroy() end
		end

		local function setCharCollideAll(canCollide)
			local char = LocalPlayer.Character
			if not char then return end
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") then
					if not canCollide then
						if savedCharCollide[d] == nil then
							savedCharCollide[d] = d.CanCollide
						end
						d.CanCollide = false
					else
						d.CanCollide = (savedCharCollide[d] ~= nil) and savedCharCollide[d] or true
					end
				end
			end
			if canCollide then
				table.clear(savedCharCollide)
			end
		end
		UI._restoreCollide = function()
			setCharCollideAll(true)
		end

		Callbacks.disableNoclip = function()
			setCharCollideAll(true)
		end

		Callbacks.stepMovement = function()
			local _, hum, root = getCharParts()
			local trollBusy = (State.ActiveTroll ~= nil)

			-- Superhero Fly & Mobile Fly (character stays animated & unfrozen!)
			local flyActive = (State.Fly or State.MobileFly) and not trollBusy
			if flyActive and root and hum then
				if not flyBV or not flyBV.Parent then
					flyBV = Instance.new("BodyVelocity")
					flyBV.Name = "ReCreateFlyBV"
					flyBV.MaxForce = Vector3.new(9e5, 9e5, 9e5)
					flyBV.P = 1400
					flyBV.Parent = root
				end
				if not flyBG or not flyBG.Parent then
					flyBG = Instance.new("BodyGyro")
					flyBG.Name = "ReCreateFlyBG"
					flyBG.MaxTorque = Vector3.new(9e4, 9e4, 9e4)
					flyBG.P = 3000
					flyBG.D = 250
					flyBG.Parent = root
				end
				hum.PlatformStand = false

				local camCF = Camera.CFrame
				local camLook, camRight = camCF.LookVector, camCF.RightVector
				local fwd, side, vert = 0, 0, State.MobileVert
				if UserInputService:IsKeyDown(Enum.KeyCode.W) then fwd += 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.S) then fwd -= 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.D) then side += 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.A) then side -= 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vert += 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vert -= 1 end
				fwd += State.MobileMoveVec.Y
				side += State.MobileMoveVec.X

				local moveDir = Vector3.zero
				if fwd ~= 0 or side ~= 0 then
					local flatL = Vector3.new(camLook.X, 0, camLook.Z)
					local flatR = Vector3.new(camRight.X, 0, camRight.Z)
					flatL = flatL.Magnitude > 0.01 and flatL.Unit or Vector3.new(0, 0, -1)
					flatR = flatR.Magnitude > 0.01 and flatR.Unit or Vector3.new(1, 0, 0)
					moveDir += flatL * fwd + flatR * side + Vector3.new(0, camLook.Y * fwd * 0.65, 0)
				end
				if vert ~= 0 then
					moveDir += Vector3.new(0, vert, 0)
				end

				local flySpeed = math.max(State.SpeedValue * 1.8, 55)
				local yaw = math.atan2(-camLook.X, -camLook.Z)
				if moveDir.Magnitude > 0.01 then
					flyBV.Velocity = moveDir.Unit * flySpeed
					local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
					if flat.Magnitude > 0.01 then
						yaw = math.atan2(-flat.X, -flat.Z)
					end
					local lean = math.clamp(moveDir.Magnitude, 0.25, 1) * math.rad(62)
					flyBG.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(-lean, 0, 0)
				else
					flyBV.Velocity = Vector3.new(0, 0.15, 0)
					flyBG.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
				end
			else
				destroyMover(flyBV) flyBV = nil
				destroyMover(flyBG) flyBG = nil
				if hum and not trollBusy then hum.PlatformStand = false end
			end

			-- Swim (smooth horizontal swimming in air, unfrozen)
			if State.Swim and not trollBusy and root and hum then
				if not swimBV or not swimBV.Parent then
					swimBV = Instance.new("BodyVelocity")
					swimBV.Name = "ReCreateSwimBV"
					swimBV.MaxForce = Vector3.new(9e5, 9e5, 9e5)
					swimBV.P = 1300
					swimBV.Parent = root
				end
				if not swimBG or not swimBG.Parent then
					swimBG = Instance.new("BodyGyro")
					swimBG.Name = "ReCreateSwimBG"
					swimBG.MaxTorque = Vector3.new(9e4, 9e4, 9e4)
					swimBG.P = 2600
					swimBG.Parent = root
				end
				hum.PlatformStand = false
				local camCF = Camera.CFrame
				local fwd, side = 0, 0
				if UserInputService:IsKeyDown(Enum.KeyCode.W) then fwd += 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.S) then fwd -= 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.D) then side += 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.A) then side -= 1 end
				fwd += State.MobileMoveVec.Y
				side += State.MobileMoveVec.X
				local move = (fwd ~= 0 or side ~= 0) and (camCF.LookVector * fwd + camCF.RightVector * side).Unit or Vector3.zero
				local yaw = math.atan2(-camCF.LookVector.X, -camCF.LookVector.Z)
				swimBV.Velocity = move.Magnitude > 0.01 and (move * math.max(State.SpeedValue * 1.4, 42)) or Vector3.zero
				swimBG.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(-math.rad(80), 0, 0)
			else
				destroyMover(swimBV) swimBV = nil
				destroyMover(swimBG) swimBG = nil
			end

			-- Float (free horizontal walking/running at locked altitude, unfrozen!)
			if State.Float and not trollBusy and root then
				if not State.FloatTargetY then
					State.FloatTargetY = root.Position.Y + 3
				end
				if not floatBV or not floatBV.Parent then
					floatBV = Instance.new("BodyVelocity")
					floatBV.Name = "ReCreateFloatBV"
					floatBV.MaxForce = Vector3.new(0, math.huge, 0)
					floatBV.P = 1200
					floatBV.Parent = root
				end
				if UserInputService:IsKeyDown(Enum.KeyCode.Space) or State.MobileVert > 0 then
					State.FloatTargetY += 0.35
				elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or State.MobileVert < 0 then
					State.FloatTargetY -= 0.35
				end
				floatBV.Velocity = Vector3.new(0, math.clamp((State.FloatTargetY - root.Position.Y) * 8, -45, 45), 0)
			else
				destroyMover(floatBV) floatBV = nil
				if not State.Float then State.FloatTargetY = nil end
			end

			-- Slow Fall
			if State.SlowFall and not trollBusy and root then
				if not slowFallBV or not slowFallBV.Parent then
					slowFallBV = Instance.new("BodyVelocity")
					slowFallBV.Name = "ReCreateSlowFallBV"
					slowFallBV.MaxForce = Vector3.new(0, math.huge, 0)
					slowFallBV.P = 1200
					slowFallBV.Parent = root
				end
				slowFallBV.Velocity = (root.AssemblyLinearVelocity.Y < -8) and Vector3.new(0, -8, 0) or Vector3.zero
			else
				destroyMover(slowFallBV) slowFallBV = nil
			end

			-- Fling (walk/move freely while spinning with high angular velocity!)
			if State.Fling and not trollBusy and root and hum then
				if not flingBAV or not flingBAV.Parent then
					flingBAV = Instance.new("BodyAngularVelocity")
					flingBAV.Name = "ReCreateFlingBAV"
					flingBAV.MaxTorque = Vector3.new(9e5, 9e5, 9e5)
					flingBAV.P = 9e4
					flingBAV.AngularVelocity = Vector3.new(0, 22000, 0)
					flingBAV.Parent = root
				end
				hum.PlatformStand = false
				root.AssemblyLinearVelocity = Vector3.new(
					root.AssemblyLinearVelocity.X,
					math.clamp(root.AssemblyLinearVelocity.Y, -50, 50),
					root.AssemblyLinearVelocity.Z
				)
			else
				destroyMover(flingBAV) flingBAV = nil
			end
		end

		Callbacks.stepAntiFling = function()
			if not State.AntiFling then return end
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and plr.Character then
					for _, part in ipairs(plr.Character:GetDescendants()) do
						if part:IsA("BasePart") and part.CanCollide then
							part.CanCollide = false
						end
					end
				end
			end
			local _, _, root = getCharParts()
			if root then
				if root.AssemblyAngularVelocity.Magnitude > 40 then
					root.AssemblyAngularVelocity = Vector3.zero
				end
				local lin = root.AssemblyLinearVelocity
				if lin.Magnitude > 350 then
					root.AssemblyLinearVelocity = lin.Unit * 45
				end
			end
		end

		Callbacks.stepNoclip = function()
			if State.Noclip then
				setCharCollideAll(false)
			end
		end

		-- Camera Lock & FOV Circle
		local fovDrawCircle = nil
		local fovFallbackFrame = nil

		pcall(function()
			if Drawing and Drawing.new then
				local c = Drawing.new("Circle")
				c.Visible = false
				c.Thickness = 2
				c.NumSides = 64
				c.Radius = State.FOVRadius
				c.Color = Theme.AccentBright
				c.Filled = false
				c.Transparency = 0.9
				fovDrawCircle = c
				table.insert(State.Drawings, c)
			end
		end)
		if not fovDrawCircle then
			local f = Instance.new("Frame")
			f.Name = "ReCreateFOVCircle"
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(0.5, 0.5)
			f.Size = UDim2.fromOffset(State.FOVRadius * 2, State.FOVRadius * 2)
			f.BackgroundTransparency = 1
			f.Visible = false
			f.Parent = ScreenGui
			addCorner(f, 1)
			addStroke(f, Theme.AccentBright, 2, 0.1)
			fovFallbackFrame = f
		end

		Callbacks.updateFOV = function()
			if fovDrawCircle then
				fovDrawCircle.Visible = State.FOVCircle
				fovDrawCircle.Radius = State.FOVRadius
				fovDrawCircle.Position = Camera.ViewportSize * 0.5
			end
			if fovFallbackFrame then
				fovFallbackFrame.Visible = State.FOVCircle
				fovFallbackFrame.Size = UDim2.fromOffset(State.FOVRadius * 2, State.FOVRadius * 2)
			end
		end

		local function getCamLockTarget()
			local center = Camera.ViewportSize * 0.5
			local _, _, myRoot = getCharParts()
			local myPos = myRoot and myRoot.Position or Camera.CFrame.Position

			local candidates = {}
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and plr.Character then
					local hum = plr.Character:FindFirstChildOfClass("Humanoid")
					local aimPart = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChild("HumanoidRootPart")
					if aimPart and (not hum or hum.Health > 0) then
						local dist3D = (aimPart.Position - myPos).Magnitude
						local sp, onScreen = Camera:WorldToViewportPoint(aimPart.Position)
						local screenDist = onScreen and (Vector2.new(sp.X, sp.Y) - center).Magnitude or math.huge
						table.insert(candidates, { player = plr, part = aimPart, dist3D = dist3D, screenDist = screenDist })
					end
				end
			end
			if #candidates == 0 then return nil end

			if State.RandomTarget then
				if State.RandomTargetPlr then
					for _, c in ipairs(candidates) do
						if c.player == State.RandomTargetPlr and c.dist3D <= State.LockMaxDist then
							return c.part
						end
					end
				end
				local pool = {}
				for _, c in ipairs(candidates) do
					if c.dist3D <= State.LockMaxDist then table.insert(pool, c) end
				end
				if #pool == 0 then pool = candidates end
				local picked = pool[math.random(1, #pool)]
				State.RandomTargetPlr = picked and picked.player or nil
				return picked and picked.part or nil
			end

			if State.ClosestDistance or not State.FOVCircle then
				local best, bestDist = nil, State.LockMaxDist
				for _, c in ipairs(candidates) do
					if c.dist3D < bestDist then
						bestDist = c.dist3D
						best = c
					end
				end
				return best and best.part or nil
			else
				local best, bestScreen = nil, State.FOVRadius
				for _, c in ipairs(candidates) do
					if c.dist3D <= State.LockMaxDist and c.screenDist < bestScreen then
						bestScreen = c.screenDist
						best = c
					end
				end
				return best and best.part or nil
			end
		end

		Callbacks.stepCamLock = function()
			Callbacks.updateFOV()
			if not State.CamLock then return end
			local targetPart = getCamLockTarget()
			if not targetPart then return end
			local goalCF = CFrame.lookAt(Camera.CFrame.Position, targetPart.Position)
			Camera.CFrame = Camera.CFrame:Lerp(goalCF, math.clamp(State.LockSmoothness, 0.02, 1))
		end

		-- ESP (Highlights, Skeleton, Name, Distance)
		local R15_BONES = {
			{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
			{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
			{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
			{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
			{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
		}
		local R6_BONES = {
			{ "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" }, { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
		}

		local function removeESP(key)
			local data = State.ESPData[key]
			if not data then return end
			if data.highlight and data.highlight.Parent then data.highlight:Destroy() end
			if data.billboard and data.billboard.Parent then data.billboard:Destroy() end
			for _, l in ipairs(data.lines) do pcall(function() l:Remove() end) end
			for _, b in ipairs(data.beams) do
				if b.beam and b.beam.Parent then b.beam:Destroy() end
				if b.a0 and b.a0.Parent then b.a0:Destroy() end
				if b.a1 and b.a1.Parent then b.a1:Destroy() end
			end
			State.ESPData[key] = nil
		end
		UI._removeESP = removeESP

		local function getESPData(key, char)
			local data = State.ESPData[key]
			if data and data.char ~= char then
				removeESP(key)
				data = nil
			end
			if not data then
				data = { char = char, lines = {}, beams = {} }
				State.ESPData[key] = data
			end
			return data
		end

		local function entityColor(model, plr)
			local role = model:GetAttribute("Role")
			if role == "Murderer" then return Theme.RedDot end
			if role == "Sheriff" then return Color3.fromRGB(59, 130, 246) end
			if plr then return Theme.AccentBright end
			if isAnomalyModel(model) then return Theme.RedDot end
			return Theme.YellowDot
		end

		Callbacks.stepESP = function()
			local anyESP = State.ESPHighlights or State.ESPSkeleton or State.ESPName or State.ESPDistance
			if not anyESP then
				for k in pairs(State.ESPData) do removeESP(k) end
				return
			end

			local _, _, myRoot = getCharParts()
			local myPos = myRoot and myRoot.Position or Camera.CFrame.Position
			local activeKeys = {}

			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
					local key = "P_" .. tostring(plr.UserId)
					activeKeys[key] = true
					local char = plr.Character
					local data = getESPData(key, char)
					local col = entityColor(char, plr)

					-- Highlights
					if State.ESPHighlights then
						local hl = data.highlight
						if not hl or not hl.Parent then
							hl = Instance.new("Highlight")
							hl.Name = "ReCreateHighlight"
							hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							hl.FillTransparency = 0.6
							hl.OutlineTransparency = 0
							hl.Parent = char
							data.highlight = hl
						end
						hl.FillColor = col
						hl.OutlineColor = Theme.White
					elseif data.highlight then
						data.highlight:Destroy()
						data.highlight = nil
					end

					-- Name & Distance Billboard
					local head = char:FindFirstChild("Head")
					if State.ESPName or State.ESPDistance then
						local bb = data.billboard
						if not bb or not bb.Parent then
							bb = Instance.new("BillboardGui")
							bb.Name = "ReCreateTag"
							bb.Size = UDim2.fromOffset(130, 26)
							bb.StudsOffset = Vector3.new(0, 2.7, 0)
							bb.AlwaysOnTop = true
							bb.MaxDistance = 600

							local nl = Instance.new("TextLabel")
							nl.Name = "NameLbl"
							nl.Size = UDim2.new(1, 0, 0, 13)
							nl.BackgroundTransparency = 1
							nl.Font = Enum.Font.GothamBold
							nl.TextSize = 10
							nl.TextStrokeTransparency = 0.3
							nl.TextColor3 = Theme.White
							nl.Parent = bb

							local dl = Instance.new("TextLabel")
							dl.Name = "DistLbl"
							dl.Size = UDim2.new(1, 0, 0, 12)
							dl.Position = UDim2.fromOffset(0, 13)
							dl.BackgroundTransparency = 1
							dl.Font = Enum.Font.GothamBold
							dl.TextSize = 9
							dl.TextStrokeTransparency = 0.3
							dl.TextColor3 = Theme.AccentBright
							dl.Parent = bb

							bb.Parent = char
							data.billboard = bb
						end
						if head then bb.Adornee = head end
						local nl = bb:FindFirstChild("NameLbl")
						local dl = bb:FindFirstChild("DistLbl")
						if nl then
							nl.Visible = State.ESPName
							nl.Text = (plr.DisplayName ~= plr.Name) and (plr.DisplayName .. " (@" .. plr.Name .. ")") or plr.Name
						end
						if dl then
							dl.Visible = State.ESPDistance
							local rp = char:FindFirstChild("HumanoidRootPart")
							local m = rp and math.max(1, math.floor((rp.Position - myPos).Magnitude * 0.28 + 0.5)) or 0
							dl.Text = string.format("[%dm]", m)
						end
					elseif data.billboard then
						data.billboard:Destroy()
						data.billboard = nil
					end

					-- Skeleton (Drawing lines with seamless 3D Beam fallback)
					if State.ESPSkeleton then
						local bones = char:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES
						if not data.useBeams and #data.lines == 0 and Drawing then
							local temp = {}
							pcall(function()
								for _ = 1, #bones do
									local l = Drawing.new("Line")
									l.Visible = false
									l.Thickness = 1.6
									l.Color = col
									l.Transparency = 0.9
									table.insert(temp, l)
									table.insert(State.Drawings, l)
								end
							end)
							if #temp == #bones then
								data.lines = temp
							else
								data.useBeams = true
							end
						end

						if not data.useBeams and #data.lines == #bones then
							for i, pair in ipairs(bones) do
								local p1, p2, l = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2]), data.lines[i]
								if p1 and p2 and l then
									local s1, v1 = Camera:WorldToViewportPoint(p1.Position)
									local s2, v2 = Camera:WorldToViewportPoint(p2.Position)
									if v1 and v2 then
										l.Visible = true
										l.From = Vector2.new(s1.X, s1.Y)
										l.To = Vector2.new(s2.X, s2.Y)
										l.Color = col
									else
										l.Visible = false
									end
								elseif l then
									l.Visible = false
								end
							end
						else
							if #data.beams == 0 then
								for _, pair in ipairs(bones) do
									local p1, p2 = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2])
									if p1 and p2 then
										local a0 = Instance.new("Attachment")
										a0.Parent = p1
										local a1 = Instance.new("Attachment")
										a1.Parent = p2
										local bm = Instance.new("Beam")
										bm.Attachment0 = a0
										bm.Attachment1 = a1
										bm.Width0 = 0.08
										bm.Width1 = 0.08
										bm.Color = ColorSequence.new(col)
										bm.FaceCamera = true
										bm.Parent = p1
										table.insert(data.beams, { beam = bm, a0 = a0, a1 = a1 })
									end
								end
							end
							for _, b in ipairs(data.beams) do
								if b.beam then b.beam.Color = ColorSequence.new(col) end
							end
						end
					else
						for _, l in ipairs(data.lines) do l.Visible = false end
						for _, b in ipairs(data.beams) do
							if b.beam and b.beam.Parent then b.beam:Destroy() end
							if b.a0 and b.a0.Parent then b.a0:Destroy() end
							if b.a1 and b.a1.Parent then b.a1:Destroy() end
						end
						table.clear(data.beams)
					end
				end
			end

			for k in pairs(State.ESPData) do
				if not activeKeys[k] then removeESP(k) end
			end
		end

		-- Teleport utilities
		local function teleportToCFrame(cf)
			local _, _, root = getCharParts()
			if not root or not cf then return end
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = cf
		end
		UI._teleportToPart = function(part)
			if not part or not part.Parent then return end
			teleportToCFrame(part.CFrame * CFrame.new(0, 0, 3.2))
		end

		-- Click TP Tool
		local clickTPTool = nil
		local clickTPConns = {}
		local function cleanupClickTP()
			for _, c in ipairs(clickTPConns) do c:Disconnect() end
			table.clear(clickTPConns)
			if clickTPTool then clickTPTool:Destroy() clickTPTool = nil end
		end
		UI._cleanupClickTP = cleanupClickTP

		Callbacks.giveClickTPTool = function()
			cleanupClickTP()
			if not State.ClickTP then return end
			local tool = Instance.new("Tool")
			tool.Name = "Click TP"
			tool.RequiresHandle = false
			tool.ToolTip = "Tap anywhere in the world to teleport"
			clickTPTool = tool

			local function doClickTP()
				local char, _, root = getCharParts()
				if not char or not root then return end
				local ray = Camera:ViewportPointToRay(Mouse.X, Mouse.Y)
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { char, ScreenGui }
				local hit = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
				if hit and hit.Position then
					teleportToCFrame(CFrame.new(hit.Position + Vector3.new(0, 3.2, 0)))
				end
			end

			tool.Equipped:Connect(function()
				table.insert(clickTPConns, tool.Activated:Connect(doClickTP))
			end)
			tool.Parent = LocalPlayer:WaitForChild("Backpack")
		end

		Callbacks.setClickTP = function(v)
			State.ClickTP = v
			Callbacks.giveClickTPTool()
		end

		-- Detect Tool
		local detectToolInst = nil
		local detectConns = {}
		local function cleanupDetectTool()
			for _, c in ipairs(detectConns) do c:Disconnect() end
			table.clear(detectConns)
			if detectToolInst then detectToolInst:Destroy() detectToolInst = nil end
			State.DetectEquipped = false
			if UI.DetectionContainer then UI.DetectionContainer.Visible = false end
		end
		UI._cleanupDetectTool = cleanupDetectTool

		Callbacks.giveDetectTool = function()
			cleanupDetectTool()
			if not State.DetectTool then return end
			local tool = Instance.new("Tool")
			tool.Name = "Detect Tool"
			tool.RequiresHandle = false
			tool.ToolTip = "Hold to display Detection panel & 1m-1km green distance bar"
			detectToolInst = tool
			tool.Equipped:Connect(function()
				State.DetectEquipped = true
				if UI.DetectionContainer then UI.DetectionContainer.Visible = true end
				scanWorldEntities(true)
			end)
			tool.Unequipped:Connect(function()
				State.DetectEquipped = false
				if UI.DetectionContainer then UI.DetectionContainer.Visible = false end
			end)
			tool.Parent = LocalPlayer:WaitForChild("Backpack")
		end

		Callbacks.setDetectTool = function(v)
			State.DetectTool = v
			Callbacks.giveDetectTool()
		end

		-- Grab Tool (single / destroyed / unconnected blocks + two xxsmall draggable GUIs)
		local grabToolInst = nil
		local function releaseGrabEntry(entry)
			if entry.bp and entry.bp.Parent then entry.bp:Destroy() end
			if entry.bg and entry.bg.Parent then entry.bg:Destroy() end
		end
		local function clearAllGrabbed()
			for _, entry in ipairs(State.GrabbedParts) do releaseGrabEntry(entry) end
			table.clear(State.GrabbedParts)
		end
		UI._clearAllGrabbed = clearAllGrabbed

		local function isGrabbablePart(part)
			if not part or not part:IsA("BasePart") or part.Anchored then return false end
			local myChar = LocalPlayer.Character
			if myChar and part:IsDescendantOf(myChar) then return false end
			local connected = part:GetConnectedParts(true)
			local isSingleOrLoose = (#connected <= 2)
			local model = part:FindFirstAncestorOfClass("Model")
			local isDestroyedRig = false
			if model then
				local hum = model:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health <= 0 then
					isDestroyedRig = true
				elseif #connected <= 2 and part.Name ~= "HumanoidRootPart" then
					isDestroyedRig = true
				end
			end
			return isSingleOrLoose or isDestroyedRig
		end

		local function addGrabbedPart(part)
			for i = #State.GrabbedParts, 1, -1 do
				if State.GrabbedParts[i].part == part then
					releaseGrabEntry(State.GrabbedParts[i])
					table.remove(State.GrabbedParts, i)
					return
				end
			end
			pcall(function() part:SetNetworkOwner(LocalPlayer) end)
			local bp = Instance.new("BodyPosition")
			bp.Name = "ReCreateGrabBP"
			bp.MaxForce = Vector3.new(1e6, 1e6, 1e6)
			bp.P = 12000
			bp.D = 1000
			bp.Position = part.Position + Vector3.new(0, 3, 0)
			bp.Parent = part

			local bg = Instance.new("BodyGyro")
			bg.Name = "ReCreateGrabBG"
			bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
			bg.P = 8000
			bg.D = 800
			bg.CFrame = part.CFrame
			bg.Parent = part

			table.insert(State.GrabbedParts, {
				part = part,
				bp = bp,
				bg = bg,
				holdHeight = part.Position.Y + 3,
				lockPos = part.Position + Vector3.new(0, 3, 0),
				orbitAngle = #State.GrabbedParts * ((math.pi * 2) / math.max(#State.GrabbedParts + 1, 1)),
			})
		end

		local function cleanupGrabTool()
			clearAllGrabbed()
			if grabToolInst then grabToolInst:Destroy() grabToolInst = nil end
			State.GrabActive = false
			State.GrabLocked = false
			State.GrabOrbit = false
			State.GrabSteady = false
			State.GrabRotate = false
			State.GrabLay = false
			State.GrabFly = false
			State.GrabUpHeld = false
			State.GrabDownHeld = false
		end
		UI._cleanupGrabTool = cleanupGrabTool

		Callbacks.giveGrabTool = function()
			clearAllGrabbed()
			if grabToolInst then grabToolInst:Destroy() grabToolInst = nil end
			if UI.GrabGui1 then UI.GrabGui1.Visible = State.GrabTool end
			if UI.GrabGui2 then UI.GrabGui2.Visible = State.GrabTool end
			if ToggleRefs.GrabPanelBtns then
				for _, b in pairs(ToggleRefs.GrabPanelBtns) do b:Set(false, true) end
			end
			if not State.GrabTool then return end
			local tool = Instance.new("Tool")
			tool.Name = "Grab Tool"
			tool.RequiresHandle = false
			tool.ToolTip = "Tap loose/destroyed blocks to grab & control with telekinesis"
			grabToolInst = tool
			tool.Activated:Connect(function()
				if not State.GrabActive then return end
				local myChar = LocalPlayer.Character
				local ray = Camera:ViewportPointToRay(Mouse.X, Mouse.Y)
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				if myChar then params.FilterDescendantsInstances = { myChar } end
				local hit = workspace:Raycast(ray.Origin, ray.Direction * 350, params)
				if hit and hit.Instance and isGrabbablePart(hit.Instance) then
					addGrabbedPart(hit.Instance)
				end
			end)
			tool.Parent = LocalPlayer:WaitForChild("Backpack")
		end

		Callbacks.setGrabTool = function(v)
			State.GrabTool = v
			Callbacks.giveGrabTool()
		end

		Callbacks.stepGrabBlocks = function(dt)
			if not State.GrabTool or #State.GrabbedParts == 0 then return end
			local _, _, myRoot = getCharParts()
			local myPos = myRoot and myRoot.Position or Camera.CFrame.Position
			local camCF = Camera.CFrame

			for i = #State.GrabbedParts, 1, -1 do
				local entry = State.GrabbedParts[i]
				local part = entry.part
				if not part or not part.Parent or part.Anchored then
					releaseGrabEntry(entry)
					table.remove(State.GrabbedParts, i)
				else
					if State.GrabUpHeld then
						entry.holdHeight += 24 * dt
						entry.lockPos += Vector3.new(0, 24 * dt, 0)
					elseif State.GrabDownHeld then
						entry.holdHeight = math.max(myPos.Y - 4, entry.holdHeight - 24 * dt)
						entry.lockPos -= Vector3.new(0, 24 * dt, 0)
					end

					local goalPos
					if State.GrabFly then
						goalPos = camCF.Position + camCF.LookVector * 38 + Vector3.new(0, (i - 1) * 1.2, 0)
					elseif State.GrabOrbit then
						entry.orbitAngle += (State.GrabSteady and 1.2 or 2.6) * dt
						local r = 6.5 + (i * 1.1)
						goalPos = Vector3.new(
							myPos.X + math.cos(entry.orbitAngle) * r,
							State.GrabLay and (myPos.Y - 1.5) or (myPos.Y + 2.5 + math.sin(entry.orbitAngle * 2) * 0.8),
							myPos.Z + math.sin(entry.orbitAngle) * r
						)
					elseif State.GrabLocked or State.GrabSteady then
						goalPos = entry.lockPos
					else
						local flatLook = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
						flatLook = flatLook.Magnitude > 0.01 and flatLook.Unit or Vector3.new(0, 0, -1)
						goalPos = Vector3.new(myPos.X + flatLook.X * 8.5, entry.holdHeight, myPos.Z + flatLook.Z * 8.5)
						entry.lockPos = goalPos
					end

					if State.GrabLay and not State.GrabFly and not State.GrabOrbit then
						goalPos = Vector3.new(goalPos.X, math.min(goalPos.Y, myPos.Y - 1.5), goalPos.Z)
					end

					entry.bp.Position = goalPos

					if State.GrabSteady then
						entry.bg.CFrame = CFrame.new(goalPos)
						part.AssemblyAngularVelocity = Vector3.zero
					elseif State.GrabRotate then
						local spin = (os.clock() * 3.2) + (i * 0.8)
						entry.bg.CFrame = CFrame.new(goalPos) * CFrame.Angles(spin * 0.5, spin, 0)
					elseif State.GrabLay then
						entry.bg.CFrame = CFrame.new(goalPos) * CFrame.Angles(0, 0, math.rad(90))
					elseif State.GrabFly then
						entry.bg.CFrame = CFrame.lookAt(goalPos, goalPos + camCF.LookVector)
					else
						entry.bg.CFrame = CFrame.new(goalPos)
					end
				end
			end
		end

		-- Server Hop & Rejoin
		Callbacks.doRejoin = function()
			if #game.JobId > 0 then
				TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
			else
				TeleportService:Teleport(game.PlaceId, LocalPlayer)
			end
		end

		Callbacks.doServerHop = function()
			task.spawn(function()
				for _ = 1, 5 do
					local ok, servers = pcall(function()
						local url = string.format(
							"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100",
							game.PlaceId
						)
						return HttpService:JSONDecode(game:HttpGet(url))
					end)
					if ok and servers and servers.data then
						for _, srv in ipairs(servers.data) do
							if type(srv) == "table" and srv.id and srv.id ~= game.JobId and srv.playing and srv.maxPlayers and srv.playing < srv.maxPlayers then
								TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
								return
							end
						end
					end
					task.wait(0.6)
				end
			end)
		end

		-- Troll Stepper (20 Safe Modes — NO ragdoll, NO invisible ghost, NO body distortion)
		Callbacks.stopActiveTroll = function()
			State.ActiveTroll = nil
			if ToggleRefs.TrollModeBtns then
				for _, api in pairs(ToggleRefs.TrollModeBtns) do
					api:Set(false, true)
				end
			end
			local _, hum, root = getCharParts()
			if hum then
				hum.Sit = false
				hum.PlatformStand = false
				hum.AutoRotate = true
			end
			if root then
				local w = root:FindFirstChild("ReCreateTrollWeld")
				if w then w:Destroy() end
			end
			setCharCollideAll(true)
		end

		Callbacks.stepTroll = function()
			local mode = State.ActiveTroll
			if not mode then return end
			local targetPlr = State.SelectedTarget
			if not targetPlr or not targetPlr.Parent or not targetPlr.Character then return end
			local tChar = targetPlr.Character
			local tRoot = tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Torso")
			local tHead = tChar:FindFirstChild("Head") or tRoot
			local myChar, hum, myRoot = getCharParts()
			if not tRoot or not tHead or not myChar or not myRoot or not hum then return end

			local t = os.clock()
			setCharCollideAll(false)

			local function placeAt(cf, sitMode)
				hum.Sit = sitMode and true or false
				hum.PlatformStand = false
				myRoot.AssemblyLinearVelocity = Vector3.zero
				myRoot.AssemblyAngularVelocity = Vector3.zero
				myRoot.CFrame = cf
			end

			if mode == "SitHead" then
				placeAt(tHead.CFrame * CFrame.new(0, 2.0, 0), true)
			elseif mode == "Backpack" then
				-- Sit on their back facing into the back of the player's back like a backpack
				placeAt(tRoot.CFrame * CFrame.new(0, 0.25, 1.25) * CFrame.Angles(0, math.pi, 0), true)
			elseif mode == "UnderFeet" then
				placeAt(tRoot.CFrame * CFrame.new(0, -3.1, 0), false)
			elseif mode == "StickSide" then
				placeAt(tRoot.CFrame * CFrame.new(1.55, 0, 0) * CFrame.Angles(0, 0, math.rad(90)), false)
			elseif mode == "StickBack" then
				placeAt(tRoot.CFrame * CFrame.new(0, 0.1, 1.1) * CFrame.Angles(math.rad(90), 0, 0), false)
			elseif mode == "BackArrow" then
				-- Stick on their back below the upper body like an arrow
				placeAt(tRoot.CFrame * CFrame.new(0, -0.65, 1.35) * CFrame.Angles(math.rad(-58), 0, 0), false)
			elseif mode == "FaceStick" then
				-- Stick on their face while laying like a small stick
				placeAt(tHead.CFrame * CFrame.new(0, 0, -0.85) * CFrame.Angles(0, 0, math.rad(90)), false)
			elseif mode == "TreeArrow" then
				-- Stick upright/angled like a tree or arrow
				placeAt(tRoot.CFrame * CFrame.new(0, 1.4, -2.4) * CFrame.Angles(math.rad(15), 0, 0), false)
			elseif mode == "BackBounce" then
				placeAt(tRoot.CFrame * CFrame.new(0, 0.6 + math.abs(math.sin(t * 9)) * 2.2, 1.6), false)
			elseif mode == "HeadBounce" then
				placeAt(tHead.CFrame * CFrame.new(0, 1.9 + math.abs(math.sin(t * 10)) * 2.8, 0), false)
			elseif mode == "OrbitTarget" then
				local a = t * 2.8
				placeAt(CFrame.lookAt(tRoot.Position + Vector3.new(math.cos(a) * 4.5, 0.8, math.sin(a) * 4.5), tRoot.Position), false)
			elseif mode == "TurboOrbit" then
				local a = t * 9.5
				placeAt(CFrame.lookAt(tRoot.Position + Vector3.new(math.cos(a) * 4.0, math.sin(a * 2) * 1.2, math.sin(a) * 4.0), tRoot.Position), false)
			elseif mode == "HeliHead" then
				placeAt(tHead.CFrame * CFrame.new(0, 2.1, 0) * CFrame.Angles(0, t * 12, 0), false)
			elseif mode == "BlockFront" then
				local fwd = Vector3.new(tRoot.CFrame.LookVector.X, 0, tRoot.CFrame.LookVector.Z)
				fwd = fwd.Magnitude > 0.01 and fwd.Unit or Vector3.new(0, 0, -1)
				placeAt(CFrame.lookAt(tRoot.Position + fwd * 2.6, tRoot.Position), false)
			elseif mode == "UpsideHead" then
				placeAt(tHead.CFrame * CFrame.new(0, 3.0, 0) * CFrame.Angles(0, 0, math.pi), false)
			elseif mode == "CreepyStare" then
				placeAt(CFrame.lookAt(tRoot.Position + tRoot.CFrame.LookVector * 6.5, tHead.Position), false)
			elseif mode == "CreepyStalk" then
				local a = t * 0.9
				placeAt(CFrame.lookAt(tRoot.Position + Vector3.new(math.cos(a) * 8, 0, math.sin(a) * 8), tHead.Position), false)
			elseif mode == "CreepyPeek" then
				local peek = math.sin(t * 2.2) * 2.2
				local pos = tRoot.Position - tRoot.CFrame.LookVector * 5 + tRoot.CFrame.RightVector * (3.2 + peek)
				placeAt(CFrame.lookAt(pos, tHead.Position) * CFrame.Angles(0, 0, math.rad(peek * 12)), false)
			elseif mode == "ShadowMimic" then
				local pos = tRoot.Position - tRoot.CFrame.LookVector * 3.2
				local _, ty = tRoot.CFrame:ToEulerAnglesYXZ()
				placeAt(CFrame.new(pos) * CFrame.Angles(0, ty, 0), false)
			elseif mode == "JitterDance" then
				local side = math.sin(t * 16) * 1.6
				local hop = math.abs(math.sin(t * 12)) * 1.8
				local pos = tRoot.Position + tRoot.CFrame.RightVector * (2.6 + side) + Vector3.new(0, hop, 0)
				placeAt(CFrame.lookAt(pos, tRoot.Position) * CFrame.Angles(0, 0, math.sin(t * 16) * 0.35), false)
			end
		end
	end

	--==========================================================================
	--  SUB-GUI 1: TP MINI GUI (ONLY "SET" AND "TP", SMALL & DRAGGABLE)
	--==========================================================================
	do
		local gui, hdr = createSmallPanel("TPGui", "TP", UDim2.fromOffset(118, 62), UDim2.new(0.5, 190, 0.5, -80), ScreenGui)
		makeDraggable(hdr, gui)
		UI.TPGui = gui

		local body = Instance.new("Frame")
		body.Size = UDim2.new(1, 0, 1, -20)
		body.Position = UDim2.fromOffset(0, 20)
		body.BackgroundTransparency = 1
		body.Parent = gui

		local setBtn = Instance.new("TextButton")
		setBtn.Size = UDim2.fromOffset(48, 28)
		setBtn.Position = UDim2.fromOffset(8, 7)
		setBtn.BackgroundColor3 = Theme.CardOff
		setBtn.Text = "SET"
		setBtn.Font = Enum.Font.GothamBold
		setBtn.TextSize = 11
		setBtn.TextColor3 = Theme.TextDark
		setBtn.BorderSizePixel = 0
		setBtn.AutoButtonColor = false
		setBtn.Parent = body
		addCorner(setBtn, 6)
		addStroke(setBtn, Theme.StrokeOff, 1, 0)

		local tpBtn = Instance.new("TextButton")
		tpBtn.Size = UDim2.fromOffset(48, 28)
		tpBtn.Position = UDim2.fromOffset(62, 7)
		tpBtn.BackgroundColor3 = Theme.CardOn
		tpBtn.Text = "TP"
		tpBtn.Font = Enum.Font.GothamBold
		tpBtn.TextSize = 11
		tpBtn.TextColor3 = Theme.TextWhite
		tpBtn.BorderSizePixel = 0
		tpBtn.AutoButtonColor = false
		tpBtn.Parent = body
		addCorner(tpBtn, 6)
		addStroke(tpBtn, Theme.White, 1, 0.2)

		setBtn.MouseButton1Click:Connect(function()
			local _, _, root = getCharParts()
			if root then
				State.SavedTP = root.CFrame
				TweenService:Create(setBtn, TWEEN_FAST, { BackgroundColor3 = Theme.CardOn, TextColor3 = Theme.TextWhite }):Play()
				task.delay(0.22, function()
					if setBtn and setBtn.Parent then
						TweenService:Create(setBtn, TWEEN_FAST, { BackgroundColor3 = Theme.CardOff, TextColor3 = Theme.TextDark }):Play()
					end
				end)
			end
		end)

		tpBtn.MouseButton1Click:Connect(function()
			local _, _, root = getCharParts()
			if root and State.SavedTP then
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
				root.CFrame = State.SavedTP
			end
		end)
	end

	--==========================================================================
	--  SUB-GUI 2: GO TO PLAYER LIST (SMALL & DRAGGABLE)
	--==========================================================================
	do
		local gui, hdr = createSmallPanel("GoToGui", "Go To", UDim2.fromOffset(154, 166), UDim2.new(0.5, 190, 0.5, -10), ScreenGui)
		makeDraggable(hdr, gui)
		UI.GoToGui = gui

		local refreshBtn = Instance.new("TextButton")
		refreshBtn.Size = UDim2.fromOffset(18, 14)
		refreshBtn.Position = UDim2.new(1, -22, 0, 3)
		refreshBtn.BackgroundColor3 = Theme.White
		refreshBtn.Text = "↻"
		refreshBtn.Font = Enum.Font.GothamBold
		refreshBtn.TextSize = 10
		refreshBtn.TextColor3 = Theme.Header
		refreshBtn.BorderSizePixel = 0
		refreshBtn.Parent = hdr
		addCorner(refreshBtn, 4)

		local scroll = Instance.new("ScrollingFrame")
		scroll.Size = UDim2.new(1, -10, 1, -26)
		scroll.Position = UDim2.fromOffset(5, 23)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 4
		scroll.ScrollBarImageColor3 = Theme.Accent
		scroll.AutomaticCanvasSize = Enum.AutomaticCanvasSize.Y
		scroll.CanvasSize = UDim2.fromOffset(0, 0)
		scroll.Parent = gui

		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 3)
		layout.Parent = scroll

		Callbacks.refreshGoToList = function()
			for _, c in ipairs(scroll:GetChildren()) do
				if c:IsA("TextButton") then c:Destroy() end
			end
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer then
					local b = Instance.new("TextButton")
					b.Size = UDim2.new(1, -6, 0, 22)
					b.BackgroundColor3 = Theme.CardOff
					b.TextColor3 = Theme.TextDark
					b.Font = Enum.Font.GothamBold
					b.TextSize = 10
					b.Text = plr.Name
					b.TextTruncate = Enum.TextTruncate.AtEnd
					b.BorderSizePixel = 0
					b.AutoButtonColor = false
					b.Parent = scroll
					addCorner(b, 5)
					addStroke(b, Theme.StrokeOff, 1, 0)
					b.MouseButton1Click:Connect(function()
						if plr.Character then
							local tRoot = plr.Character:FindFirstChild("HumanoidRootPart") or plr.Character:FindFirstChild("Head")
							if tRoot then UI._teleportToPart(tRoot) end
						end
					end)
				end
			end
		end
		refreshBtn.MouseButton1Click:Connect(Callbacks.refreshGoToList)
	end

	--==========================================================================
	--  SUB-GUI 3: DETECTION PANEL + XXSMALL GREEN DISTANCE BAR (1m TO 1km)
	--==========================================================================
	do
		local container = Instance.new("Frame")
		container.Name = "DetectionContainer"
		container.Size = UDim2.fromOffset(158, 134)
		container.Position = UDim2.new(0, 62, 0.5, -68)
		container.BackgroundTransparency = 1
		container.Visible = false
		container.Parent = ScreenGui
		UI.DetectionContainer = container

		local gui, hdr = createSmallPanel("Detection", "Detection", UDim2.fromOffset(158, 114), UDim2.fromOffset(0, 0), container)
		gui.Visible = true
		makeDraggable(hdr, container)

		local body = Instance.new("Frame")
		body.Size = UDim2.new(1, -10, 1, -24)
		body.Position = UDim2.fromOffset(5, 21)
		body.BackgroundTransparency = 1
		body.Parent = gui

		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 2)
		layout.Parent = body

		local function makeRow(text, color)
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, 0, 0, 13)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 9
			lbl.TextColor3 = color or Theme.TextWhite
			lbl.Text = text
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Parent = body
			return lbl
		end

		local rows = {
			Player   = makeRow("Player: 0", Theme.TextWhite),
			NPC      = makeRow("NPC: 0", Theme.YellowDot),
			Anomaly  = makeRow("Anomaly: 0", Theme.RedDot),
			Imposter = makeRow("Imposter: 0", Theme.AccentBright),
			Murderer = makeRow("Murderer: 0", Color3.fromRGB(252, 165, 165)),
			Sheriff  = makeRow("Sheriff: 0", Color3.fromRGB(147, 197, 253)),
		}

		-- XXSmall Green Distance Bar right below Detection (1m to 1km!)
		local greenBar = Instance.new("Frame")
		greenBar.Name = "GreenDistance"
		greenBar.Size = UDim2.fromOffset(158, 17)
		greenBar.Position = UDim2.fromOffset(0, 117)
		greenBar.BackgroundColor3 = Theme.GreenDark
		greenBar.BorderSizePixel = 0
		greenBar.ClipsDescendants = true
		greenBar.Parent = container
		addCorner(greenBar, 6)
		addStroke(greenBar, Theme.GreenBright, 1.2, 0.1)

		local greenFill = Instance.new("Frame")
		greenFill.Size = UDim2.new(0.1, 0, 1, 0)
		greenFill.BackgroundColor3 = Theme.GreenBright
		greenFill.BackgroundTransparency = 0.42
		greenFill.BorderSizePixel = 0
		greenFill.Parent = greenBar
		addCorner(greenFill, 6)

		local greenLbl = Instance.new("TextLabel")
		greenLbl.Size = UDim2.new(1, -8, 1, 0)
		greenLbl.Position = UDim2.fromOffset(4, 0)
		greenLbl.BackgroundTransparency = 1
		greenLbl.Font = Enum.Font.GothamBlack
		greenLbl.TextSize = 9
		greenLbl.TextColor3 = Theme.White
		greenLbl.Text = "Dist: 1m - 1km"
		greenLbl.Parent = greenBar

		local function formatDist(m)
			if not m then return "--" end
			if m >= 1000 then return "1km" end
			return tostring(math.clamp(m, 1, 999)) .. "m"
		end

		local function formatSafeTag(safeCnt, unsafeCnt)
			if safeCnt > 0 and unsafeCnt > 0 then
				return string.format(" (%d Safe, %d Unsafe)", safeCnt, unsafeCnt)
			elseif unsafeCnt > 0 then
				return " (Unsafe)"
			else
				return " (Safe)"
			end
		end

		Callbacks.updateDetectionPanel = function()
			if not State.DetectEquipped then return end
			local res = scanWorldEntities(false)
			local c = res.Counts

			rows.Player.Text   = "Player: " .. tostring(c.Player)
			rows.NPC.Text      = "NPC: " .. tostring(c.NPC) .. (c.NPC > 0 and formatSafeTag(res.NPCSafeCount, res.NPCUnsafeCount) or "")
			rows.Anomaly.Text  = "Anomaly: " .. tostring(c.Anomaly) .. (c.Anomaly > 0 and formatSafeTag(res.AnomSafeCount, res.AnomUnsafeCount) or "")
			rows.Imposter.Text = "Imposter: " .. tostring(c.Imposter)
			rows.Murderer.Text = "Murderer: " .. tostring(c.Murderer)
			rows.Sheriff.Text  = "Sheriff: " .. tostring(c.Sheriff)

			if res.NearestMeters then
				local m = res.NearestMeters
				greenFill.Size = UDim2.new(math.clamp(1 - ((m - 1) / 999), 0.08, 1), 0, 1, 0)
				greenLbl.Text = "Dist: " .. formatDist(m)
			else
				greenFill.Size = UDim2.new(0.05, 0, 1, 0)
				greenLbl.Text = "Dist: --"
			end
		end
	end

	--==========================================================================
	--  SUB-GUI 4: CIRCULAR RADAR MAP + PLAYERS BELOW + TAPPABLE TP LIST
	--==========================================================================
	do
		local holder = Instance.new("Frame")
		holder.Name = "MapHolder"
		holder.Size = UDim2.fromOffset(114, 152)
		holder.Position = UDim2.new(1, -130, 0, 44)
		holder.BackgroundTransparency = 1
		holder.Visible = false
		holder.Parent = ScreenGui
		UI.MapHolder = holder

		local circle = Instance.new("TextButton")
		circle.Name = "MapCircle"
		circle.Text = ""
		circle.AutoButtonColor = false
		circle.Size = UDim2.fromOffset(96, 96)
		circle.Position = UDim2.fromOffset(9, 0)
		circle.BackgroundColor3 = Theme.BgDark
		circle.BackgroundTransparency = 0.12
		circle.BorderSizePixel = 0
		circle.ClipsDescendants = true
		circle.Parent = holder
		addCorner(circle, 1)
		addStroke(circle, Theme.AccentBright, 2, 0.1)

		local ch = Instance.new("Frame")
		ch.Size = UDim2.new(1, 0, 0, 1)
		ch.Position = UDim2.fromOffset(0, 47)
		ch.BackgroundColor3 = Theme.Accent
		ch.BackgroundTransparency = 0.7
		ch.BorderSizePixel = 0
		ch.Parent = circle

		local cv = Instance.new("Frame")
		cv.Size = UDim2.new(0, 1, 1, 0)
		cv.Position = UDim2.fromOffset(47, 0)
		cv.BackgroundColor3 = Theme.Accent
		cv.BackgroundTransparency = 0.7
		cv.BorderSizePixel = 0
		cv.Parent = circle

		local ring = Instance.new("Frame")
		ring.Size = UDim2.fromOffset(48, 48)
		ring.Position = UDim2.fromOffset(24, 24)
		ring.BackgroundTransparency = 1
		ring.Parent = circle
		addCorner(ring, 1)
		addStroke(ring, Theme.Accent, 1, 0.75)

		local selfDot = Instance.new("Frame")
		selfDot.Size = UDim2.fromOffset(6, 6)
		selfDot.AnchorPoint = Vector2.new(0.5, 0.5)
		selfDot.Position = UDim2.fromOffset(48, 48)
		selfDot.BackgroundColor3 = Theme.White
		selfDot.BorderSizePixel = 0
		selfDot.ZIndex = 5
		selfDot.Parent = circle
		addCorner(selfDot, 1)
		addStroke(selfDot, Theme.Header, 1, 0)

		local dotsFolder = Instance.new("Frame")
		dotsFolder.Size = UDim2.fromScale(1, 1)
		dotsFolder.BackgroundTransparency = 1
		dotsFolder.ZIndex = 4
		dotsFolder.Parent = circle

		-- Directly below the circular map: compact Players strip showing green player chips!
		local playersBelow = Instance.new("Frame")
		playersBelow.Name = "PlayersBelowMap"
		playersBelow.Size = UDim2.fromOffset(114, 50)
		playersBelow.Position = UDim2.fromOffset(0, 101)
		playersBelow.BackgroundColor3 = Theme.Header
		playersBelow.BorderSizePixel = 0
		playersBelow.Parent = holder
		addCorner(playersBelow, 6)
		addStroke(playersBelow, Theme.White, 1, 0.3)

		local pbTitle = Instance.new("TextLabel")
		pbTitle.Size = UDim2.new(1, -6, 0, 13)
		pbTitle.Position = UDim2.fromOffset(4, 1)
		pbTitle.BackgroundTransparency = 1
		pbTitle.Font = Enum.Font.GothamBold
		pbTitle.TextSize = 8
		pbTitle.TextColor3 = Theme.TextSoft
		pbTitle.Text = "Players: 0"
		pbTitle.TextXAlignment = Enum.TextXAlignment.Left
		pbTitle.Parent = playersBelow

		local pbList = Instance.new("ScrollingFrame")
		pbList.Size = UDim2.new(1, -6, 1, -15)
		pbList.Position = UDim2.fromOffset(3, 14)
		pbList.BackgroundTransparency = 1
		pbList.BorderSizePixel = 0
		pbList.ScrollBarThickness = 2
		pbList.ScrollBarImageColor3 = Theme.White
		pbList.AutomaticCanvasSize = Enum.AutomaticCanvasSize.Y
		pbList.CanvasSize = UDim2.fromOffset(0, 0)
		pbList.Parent = playersBelow

		local pbLayout = Instance.new("UIListLayout")
		pbLayout.Padding = UDim.new(0, 2)
		pbLayout.Parent = pbList

		makeDraggable(circle, holder)

		-- Expandable Map Entity List (Players, NPCs, Anomalies/Monsters -> tap to TP!)
		local mapListGui, mapListHdr = createSmallPanel(
			"MapListGui",
			"Map List (Tap TP)",
			UDim2.fromOffset(158, 168),
			UDim2.new(1, -296, 0, 44),
			ScreenGui
		)
		makeDraggable(mapListHdr, mapListGui)
		UI.MapListGui = mapListGui

		local mapListScroll = Instance.new("ScrollingFrame")
		mapListScroll.Size = UDim2.new(1, -10, 1, -26)
		mapListScroll.Position = UDim2.fromOffset(5, 23)
		mapListScroll.BackgroundTransparency = 1
		mapListScroll.BorderSizePixel = 0
		mapListScroll.ScrollBarThickness = 4
		mapListScroll.ScrollBarImageColor3 = Theme.Accent
		mapListScroll.AutomaticCanvasSize = Enum.AutomaticCanvasSize.Y
		mapListScroll.CanvasSize = UDim2.fromOffset(0, 0)
		mapListScroll.Parent = mapListGui

		local mapListLayout = Instance.new("UIListLayout")
		mapListLayout.Padding = UDim.new(0, 3)
		mapListLayout.Parent = mapListScroll

		Callbacks.refreshMapList = function()
			for _, c in ipairs(mapListScroll:GetChildren()) do
				if c:IsA("TextButton") then c:Destroy() end
			end
			local res = scanWorldEntities(true)

			local function addRow(label, dotColor, rootPart)
				local btn = Instance.new("TextButton")
				btn.Size = UDim2.new(1, -6, 0, 22)
				btn.BackgroundColor3 = Theme.CardOff
				btn.TextColor3 = Theme.TextDark
				btn.Font = Enum.Font.GothamBold
				btn.TextSize = 9
				btn.Text = "  " .. label
				btn.TextXAlignment = Enum.TextXAlignment.Left
				btn.TextTruncate = Enum.TextTruncate.AtEnd
				btn.BorderSizePixel = 0
				btn.AutoButtonColor = false
				btn.Parent = mapListScroll
				addCorner(btn, 5)
				addStroke(btn, Theme.StrokeOff, 1, 0)

				local dot = Instance.new("Frame")
				dot.Size = UDim2.fromOffset(7, 7)
				dot.Position = UDim2.new(0, 5, 0.5, -3)
				dot.BackgroundColor3 = dotColor
				dot.BorderSizePixel = 0
				dot.Parent = btn
				addCorner(dot, 1)

				btn.MouseButton1Click:Connect(function()
					if rootPart and rootPart.Parent then
						UI._teleportToPart(rootPart)
					end
				end)
			end

			for _, item in ipairs(res.Players) do
				addRow("Player: " .. item.name, Theme.GreenBright, item.root)
			end
			for _, item in ipairs(res.NPCs) do
				addRow("NPC: " .. item.name, Theme.YellowDot, item.root)
			end
			for _, item in ipairs(res.Anomalies) do
				addRow("Anomaly: " .. item.name, Theme.RedDot, item.root)
			end
		end

		local function toggleMapList()
			State.MapListOpen = not State.MapListOpen
			mapListGui.Visible = State.MapListOpen
			if State.MapListOpen then
				Callbacks.refreshMapList()
			end
		end
		circle.MouseButton1Click:Connect(toggleMapList)

		local dotPool = {}
		local function getDot(idx)
			if not dotPool[idx] then
				local d = Instance.new("Frame")
				d.AnchorPoint = Vector2.new(0.5, 0.5)
				d.BorderSizePixel = 0
				d.Visible = false
				d.Parent = dotsFolder
				addCorner(d, 1)
				dotPool[idx] = d
			end
			return dotPool[idx]
		end

		local lastPlayersSig = ""
		local lastMapListUpdate = 0

		Callbacks.updateMapRadar = function()
			if not State.MapEnabled then return end
			local res = scanWorldEntities(false)
			local _, _, myRoot = getCharParts()
			local myPos = myRoot and myRoot.Position or Camera.CFrame.Position

			local look = Camera.CFrame.LookVector
			local yaw = math.atan2(-look.X, -look.Z)
			local rotMat = CFrame.Angles(0, -yaw, 0)
			local radarRange = 240
			local dotIdx = 0

			local function plot(pos, color, sizePx)
				dotIdx += 1
				local dot = getDot(dotIdx)
				local rel = rotMat:VectorToWorldSpace(pos - myPos)
				local dx = (rel.X / radarRange) * 44
				local dy = (rel.Z / radarRange) * 44
				local mag = math.sqrt(dx * dx + dy * dy)
				if mag > 43 then
					dx = (dx / mag) * 43
					dy = (dy / mag) * 43
				end
				dot.Size = UDim2.fromOffset(sizePx, sizePx)
				dot.BackgroundColor3 = color
				dot.Position = UDim2.fromOffset(48 + dx, 48 + dy)
				dot.Visible = true
			end

			-- XXSmall green dots for Players, Yellow for NPCs, Red for Anomalies/Monsters
			for _, p in ipairs(res.Players) do plot(p.root.Position, Theme.GreenBright, 4) end
			for _, n in ipairs(res.NPCs) do plot(n.root.Position, Theme.YellowDot, 5) end
			for _, a in ipairs(res.Anomalies) do plot(a.root.Position, Theme.RedDot, 6) end
			for i = dotIdx + 1, #dotPool do dotPool[i].Visible = false end

			-- Rebuild compact Players list below the circular map when players change
			local sig = tostring(#res.Players) .. ":"
			for _, p in ipairs(res.Players) do sig = sig .. p.name .. "," end
			if sig ~= lastPlayersSig then
				lastPlayersSig = sig
				pbTitle.Text = string.format("Players: %d (Tap Map)", #res.Players)
				for _, c in ipairs(pbList:GetChildren()) do
					if c:IsA("TextButton") then c:Destroy() end
				end
				for _, p in ipairs(res.Players) do
					local chip = Instance.new("TextButton")
					chip.Size = UDim2.new(1, -4, 0, 15)
					chip.BackgroundColor3 = Theme.CardOff
					chip.TextColor3 = Theme.TextDark
					chip.Font = Enum.Font.GothamBold
					chip.TextSize = 8
					chip.Text = "  " .. p.name
					chip.TextXAlignment = Enum.TextXAlignment.Left
					chip.TextTruncate = Enum.TextTruncate.AtEnd
					chip.BorderSizePixel = 0
					chip.Parent = pbList
					addCorner(chip, 4)
					local gd = Instance.new("Frame")
					gd.Size = UDim2.fromOffset(4, 4)
					gd.Position = UDim2.new(0, 3, 0.5, -2)
					gd.BackgroundColor3 = Theme.GreenBright
					gd.BorderSizePixel = 0
					gd.Parent = chip
					addCorner(gd, 1)
					local targetRoot = p.root
					chip.MouseButton1Click:Connect(function()
						if targetRoot and targetRoot.Parent then UI._teleportToPart(targetRoot) end
					end)
				end
			end

			if State.MapListOpen and (os.clock() - lastMapListUpdate) > 1.5 then
				lastMapListUpdate = os.clock()
				Callbacks.refreshMapList()
			end
		end
	end

	--==========================================================================
	--  SUB-GUI 5: GRAB TOOL — TWO XXSMALL DRAGGABLE GUIS
	--==========================================================================
	do
		ToggleRefs.GrabPanelBtns = {}

		-- XXSmall GUI 1: Grab | Lock | Up | Down
		local gui1, hdr1 = createSmallPanel("GrabGui1", "Grab", UDim2.fromOffset(98, 76), UDim2.new(0, 62, 0.5, 76), ScreenGui)
		makeDraggable(hdr1, gui1)
		UI.GrabGui1 = gui1

		local body1 = Instance.new("Frame")
		body1.Size = UDim2.new(1, -8, 1, -24)
		body1.Position = UDim2.fromOffset(4, 22)
		body1.BackgroundTransparency = 1
		body1.Parent = gui1
		local g1 = Instance.new("UIGridLayout")
		g1.CellSize = UDim2.fromOffset(43, 22)
		g1.CellPadding = UDim2.fromOffset(4, 4)
		g1.Parent = body1

		ToggleRefs.GrabPanelBtns.Grab = createTogglePill(body1, "Grab", UDim2.fromOffset(43, 22), function(v) State.GrabActive = v end)
		ToggleRefs.GrabPanelBtns.Lock = createTogglePill(body1, "Lock", UDim2.fromOffset(43, 22), function(v) State.GrabLocked = v end)

		local upBtn = createTogglePill(body1, "Up", UDim2.fromOffset(43, 22), function() end)
		local dnBtn = createTogglePill(body1, "Down", UDim2.fromOffset(43, 22), function() end)

		upBtn.Button.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				State.GrabUpHeld = true
				styleToggleButton(upBtn.Button, true)
			end
		end)
		upBtn.Button.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				State.GrabUpHeld = false
				styleToggleButton(upBtn.Button, false)
			end
		end)
		dnBtn.Button.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				State.GrabDownHeld = true
				styleToggleButton(dnBtn.Button, true)
			end
		end)
		dnBtn.Button.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				State.GrabDownHeld = false
				styleToggleButton(dnBtn.Button, false)
			end
		end)

		-- XXSmall GUI 2: Orbit | Steady | Rotate | Low | Fly | Drop
		local gui2, hdr2 = createSmallPanel("GrabGui2", "Lock Ctrl", UDim2.fromOffset(126, 76), UDim2.new(0, 166, 0.5, 76), ScreenGui)
		makeDraggable(hdr2, gui2)
		UI.GrabGui2 = gui2

		local body2 = Instance.new("Frame")
		body2.Size = UDim2.new(1, -8, 1, -24)
		body2.Position = UDim2.fromOffset(4, 22)
		body2.BackgroundTransparency = 1
		body2.Parent = gui2
		local g2 = Instance.new("UIGridLayout")
		g2.CellSize = UDim2.fromOffset(37, 22)
		g2.CellPadding = UDim2.fromOffset(3, 4)
		g2.Parent = body2

		ToggleRefs.GrabPanelBtns.Orbit  = createTogglePill(body2, "Orbit",  UDim2.fromOffset(37, 22), function(v) State.GrabOrbit = v end)
		ToggleRefs.GrabPanelBtns.Steady = createTogglePill(body2, "Steady", UDim2.fromOffset(37, 22), function(v) State.GrabSteady = v end)
		ToggleRefs.GrabPanelBtns.Rotate = createTogglePill(body2, "Rotate", UDim2.fromOffset(37, 22), function(v) State.GrabRotate = v end)
		ToggleRefs.GrabPanelBtns.Lay    = createTogglePill(body2, "Low",    UDim2.fromOffset(37, 22), function(v) State.GrabLay = v end)
		ToggleRefs.GrabPanelBtns.Fly    = createTogglePill(body2, "Fly",    UDim2.fromOffset(37, 22), function(v) State.GrabFly = v end)
		createActionPill(body2, "Drop", UDim2.fromOffset(37, 22), UI._clearAllGrabbed)
	end

	--==========================================================================
	--  SUB-GUI 6: MOBILE FLY COMPACT TOUCH PAD
	--==========================================================================
	do
		local gui = Instance.new("Frame")
		gui.Name = "MobileFlyGui"
		gui.Size = UDim2.fromOffset(138, 86)
		gui.Position = UDim2.new(0.5, -69, 1, -110)
		gui.BackgroundColor3 = Theme.BgDark
		gui.BackgroundTransparency = 0.14
		gui.BorderSizePixel = 0
		gui.Visible = false
		gui.Parent = ScreenGui
		addCorner(gui, 10)
		addStroke(gui, Theme.AccentBright, 1.4, 0.2)
		UI.MobileFlyGui = gui

		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(1, 0, 0, 16)
		bar.BackgroundColor3 = Theme.Header
		bar.BorderSizePixel = 0
		bar.Parent = gui
		addCorner(bar, 10)
		makeDraggable(bar, gui)

		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = "Mobile Fly"
		t.Font = Enum.Font.GothamBold
		t.TextSize = 9
		t.TextColor3 = Theme.White
		t.Parent = bar

		local joyBase = Instance.new("Frame")
		joyBase.Size = UDim2.fromOffset(58, 58)
		joyBase.Position = UDim2.fromOffset(10, 22)
		joyBase.BackgroundColor3 = Theme.BgPanel
		joyBase.BorderSizePixel = 0
		joyBase.Parent = gui
		addCorner(joyBase, 1)
		addStroke(joyBase, Theme.Accent, 1.2, 0.3)

		local joyThumb = Instance.new("Frame")
		joyThumb.Size = UDim2.fromOffset(22, 22)
		joyThumb.AnchorPoint = Vector2.new(0.5, 0.5)
		joyThumb.Position = UDim2.fromOffset(29, 29)
		joyThumb.BackgroundColor3 = Theme.White
		joyThumb.BorderSizePixel = 0
		joyThumb.Parent = joyBase
		addCorner(joyThumb, 1)
		addStroke(joyThumb, Theme.Header, 1.5, 0)

		local joyActive, joyInput = false, nil
		joyBase.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				joyActive = true
				joyInput = input
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if joyActive and input == joyInput then
				local center = joyBase.AbsolutePosition + joyBase.AbsoluteSize * 0.5
				local delta = Vector2.new(input.Position.X - center.X, input.Position.Y - center.Y)
				if delta.Magnitude > 22 then delta = delta.Unit * 22 end
				joyThumb.Position = UDim2.fromOffset(29 + delta.X, 29 + delta.Y)
				State.MobileMoveVec = Vector2.new(delta.X / 22, -delta.Y / 22)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if joyActive and input == joyInput then
				joyActive, joyInput = false, nil
				joyThumb.Position = UDim2.fromOffset(29, 29)
				State.MobileMoveVec = Vector2.zero
			end
		end)

		local mobUp = Instance.new("TextButton")
		mobUp.Size = UDim2.fromOffset(52, 25)
		mobUp.Position = UDim2.fromOffset(78, 22)
		mobUp.BackgroundColor3 = Theme.CardOff
		mobUp.Text = "UP"
		mobUp.Font = Enum.Font.GothamBold
		mobUp.TextSize = 10
		mobUp.TextColor3 = Theme.TextDark
		mobUp.BorderSizePixel = 0
		mobUp.Parent = gui
		addCorner(mobUp, 6)

		local mobDn = Instance.new("TextButton")
		mobDn.Size = UDim2.fromOffset(52, 25)
		mobDn.Position = UDim2.fromOffset(78, 54)
		mobDn.BackgroundColor3 = Theme.CardOff
		mobDn.Text = "DN"
		mobDn.Font = Enum.Font.GothamBold
		mobDn.TextSize = 10
		mobDn.TextColor3 = Theme.TextDark
		mobDn.BorderSizePixel = 0
		mobDn.Parent = gui
		addCorner(mobDn, 6)

		mobUp.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				State.MobileVert = 1
				styleToggleButton(mobUp, true)
			end
		end)
		mobUp.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				if State.MobileVert == 1 then State.MobileVert = 0 end
				styleToggleButton(mobUp, false)
			end
		end)
		mobDn.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				State.MobileVert = -1
				styleToggleButton(mobDn, true)
			end
		end)
		mobDn.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				if State.MobileVert == -1 then State.MobileVert = 0 end
				styleToggleButton(mobDn, false)
			end
		end)
	end

	--==========================================================================
	--  BUILD MAIN TAB
	--==========================================================================
	do
		local page = createPage("Main")

		local scroll = Instance.new("ScrollingFrame")
		scroll.Size = UDim2.new(1, -10, 1, -8)
		scroll.Position = UDim2.fromOffset(5, 4)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 4
		scroll.ScrollBarImageColor3 = Theme.Accent
		scroll.AutomaticCanvasSize = Enum.AutomaticCanvasSize.Y
		scroll.CanvasSize = UDim2.fromOffset(0, 315)
		scroll.Parent = page

		-- Adjustable Speed Slider (Default = 25)
		local speedHolder = createSlider(scroll, "Speed", 16, 200, 25, 1, 0, function(v)
			State.SpeedValue = v
		end)
		speedHolder.Size = UDim2.new(1, -4, 0, 26)
		speedHolder.Position = UDim2.fromOffset(2, 0)

		local grid = Instance.new("Frame")
		grid.Size = UDim2.new(1, -4, 0, 0)
		grid.Position = UDim2.fromOffset(2, 30)
		grid.BackgroundTransparency = 1
		grid.Parent = scroll

		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(110, 24)
		gl.CellPadding = UDim2.fromOffset(4, 4)
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = grid

		local defs = {
			{ key = "InfiniteJump",  label = "Infinite Jump",  order = 1,  cb = function(v) State.InfiniteJump = v end },
			{ key = "Speed",         label = "Speed",          order = 2,  cb = function(v)
				State.SpeedEnabled = v
				local _, hum = getCharParts()
				if hum and not v then hum.WalkSpeed = State.OrigWalkSpeed end
			end },
			{ key = "Noclip",        label = "Noclip",         order = 3,  cb = function(v)
				State.Noclip = v
				if not v then Callbacks.disableNoclip() end
			end },
			{ key = "Fly",           label = "Fly",            order = 4,  cb = function(v) State.Fly = v end },
			{ key = "MobileFly",     label = "Mobile Fly",     order = 5,  cb = function(v)
				State.MobileFly = v
				if UI.MobileFlyGui then UI.MobileFlyGui.Visible = v end
				if not v and not State.Fly then
					State.MobileMoveVec = Vector2.zero
					State.MobileVert = 0
				end
			end },
			{ key = "Float",         label = "Float",          order = 6,  cb = function(v)
				State.Float = v
				State.FloatTargetY = nil
			end },
			{ key = "Swim",          label = "Swim",           order = 7,  cb = function(v) State.Swim = v end },
			{ key = "SlowFall",      label = "Slow Fall",      order = 8,  cb = function(v) State.SlowFall = v end },
			{ key = "Fling",         label = "Fling",          order = 9,  cb = function(v) State.Fling = v end },
			{ key = "AntiFling",     label = "Anti Fling",     order = 10, cb = function(v) State.AntiFling = v end },
			{ key = "FreeCam",       label = "Free Cam",       order = 11, cb = Callbacks.setFreeCam },
			{ key = "ForceThird",    label = "Force 3rd",      order = 12, cb = Callbacks.applyForceThird },
			{ key = "ForceFirst",    label = "Force 1st",      order = 13, cb = Callbacks.applyForceFirst },
			{ key = "Night",         label = "Night",          order = 14, cb = Callbacks.applyNight },
			{ key = "Day",           label = "Day",            order = 15, cb = Callbacks.applyDay },
			{ key = "ESPHighlights", label = "ESP Highlights", order = 16, cb = function(v) State.ESPHighlights = v end },
			{ key = "ESPSkeleton",   label = "ESP Skeleton",   order = 17, cb = function(v) State.ESPSkeleton = v end },
			{ key = "ESPName",       label = "ESP Name",       order = 18, cb = function(v) State.ESPName = v end },
			{ key = "ESPDistance",   label = "ESP Distance",   order = 19, cb = function(v) State.ESPDistance = v end },
			{ key = "TP",            label = "TP",             order = 20, cb = function(v)
				State.TPMenu = v
				if UI.TPGui then UI.TPGui.Visible = v end
			end },
			{ key = "ClickTP",       label = "Click TP Tool",  order = 21, cb = Callbacks.setClickTP },
			{ key = "GoTo",          label = "Go To",          order = 22, cb = function(v)
				State.GoToMenu = v
				if UI.GoToGui then
					UI.GoToGui.Visible = v
					if v then Callbacks.refreshGoToList() end
				end
			end },
			{ key = "DetectTool",    label = "Detect Tool",    order = 23, cb = Callbacks.setDetectTool },
			{ key = "Map",           label = "Map",            order = 24, cb = function(v)
				State.MapEnabled = v
				if UI.MapHolder then UI.MapHolder.Visible = v end
				if not v then
					State.MapListOpen = false
					if UI.MapListGui then UI.MapListGui.Visible = false end
				else
					Callbacks.refreshMapList()
				end
			end },
			{ key = "Rejoin",        label = "Rejoin",         order = 25, action = Callbacks.doRejoin },
			{ key = "ServerHop",     label = "Server Hop",     order = 26, action = Callbacks.doServerHop },
		}

		for _, def in ipairs(defs) do
			if def.action then
				local b = createActionPill(grid, def.label, UDim2.fromOffset(110, 24), def.action)
				b.LayoutOrder = def.order
			else
				local api = createTogglePill(grid, def.label, UDim2.fromOffset(110, 24), def.cb)
				api.Button.LayoutOrder = def.order
				ToggleRefs[def.key] = api
			end
		end
	end

	--==========================================================================
	--  BUILD LOCK TAB
	--==========================================================================
	do
		local page = createPage("Lock")
		addPadding(page, 6, 6, 6, 6)

		local topRow = Instance.new("Frame")
		topRow.Size = UDim2.new(1, 0, 0, 28)
		topRow.BackgroundTransparency = 1
		topRow.Parent = page

		local tl = Instance.new("UIGridLayout")
		tl.CellSize = UDim2.fromOffset(84, 26)
		tl.CellPadding = UDim2.fromOffset(4, 4)
		tl.Parent = topRow

		ToggleRefs.CamLock = createTogglePill(topRow, "Cam Lock", UDim2.fromOffset(84, 26), function(v) State.CamLock = v end)
		ToggleRefs.FOVCircle = createTogglePill(topRow, "FOV Circle", UDim2.fromOffset(84, 26), function(v)
			State.FOVCircle = v
			Callbacks.updateFOV()
		end)
		ToggleRefs.ClosestDistance = createTogglePill(topRow, "Closest Dist", UDim2.fromOffset(84, 26), function(v) State.ClosestDistance = v end)
		ToggleRefs.RandomTarget = createTogglePill(topRow, "Random", UDim2.fromOffset(84, 26), function(v)
			State.RandomTarget = v
			State.RandomTargetPlr = nil
		end)

		local sliders = Instance.new("Frame")
		sliders.Size = UDim2.new(1, 0, 1, -36)
		sliders.Position = UDim2.fromOffset(0, 34)
		sliders.BackgroundTransparency = 1
		sliders.Parent = page

		local sl = Instance.new("UIListLayout")
		sl.Padding = UDim.new(0, 6)
		sl.Parent = sliders

		createSlider(sliders, "FOV Circle", 30, 600, 150, 5, 0, function(v)
			State.FOVRadius = v
			Callbacks.updateFOV()
		end)
		createSlider(sliders, "Smoothness", 0.05, 1.00, 0.25, 0.05, 2, function(v)
			State.LockSmoothness = v
		end)
		createSlider(sliders, "Closest Distance", 10, 500, 120, 5, 0, function(v)
			State.LockMaxDist = v
		end)
	end

	--==========================================================================
	--  BUILD TROLL TAB (SCROLL RIGHT PLAYERS + 20 INTEGRATED TROLL MODES + GRAB)
	--==========================================================================
	do
		local page = createPage("Troll")
		addPadding(page, 4, 4, 5, 5)

		-- Horizontal Scrolling Player Selector (Scroll Right!)
		local targetBar = Instance.new("Frame")
		targetBar.Size = UDim2.new(1, 0, 0, 28)
		targetBar.BackgroundColor3 = Theme.BgPanel
		targetBar.BorderSizePixel = 0
		targetBar.Parent = page
		addCorner(targetBar, 6)
		addStroke(targetBar, Theme.Accent, 1, 0.4)

		local refreshBtn = Instance.new("TextButton")
		refreshBtn.Size = UDim2.fromOffset(24, 22)
		refreshBtn.Position = UDim2.fromOffset(3, 3)
		refreshBtn.BackgroundColor3 = Theme.Accent
		refreshBtn.Text = "↻"
		refreshBtn.Font = Enum.Font.GothamBold
		refreshBtn.TextSize = 12
		refreshBtn.TextColor3 = Theme.White
		refreshBtn.BorderSizePixel = 0
		refreshBtn.Parent = targetBar
		addCorner(refreshBtn, 5)

		local hScroll = Instance.new("ScrollingFrame")
		hScroll.Name = "PlayerScrollRight"
		hScroll.Size = UDim2.new(1, -32, 1, -4)
		hScroll.Position = UDim2.fromOffset(30, 2)
		hScroll.BackgroundTransparency = 1
		hScroll.BorderSizePixel = 0
		hScroll.ScrollBarThickness = 3
		hScroll.ScrollBarImageColor3 = Theme.AccentBright
		hScroll.ScrollingDirection = Enum.ScrollingDirection.X
		hScroll.AutomaticCanvasSize = Enum.AutomaticCanvasSize.X
		hScroll.CanvasSize = UDim2.fromOffset(0, 0)
		hScroll.Parent = targetBar

		local hLayout = Instance.new("UIListLayout")
		hLayout.FillDirection = Enum.FillDirection.Horizontal
		hLayout.Padding = UDim.new(0, 4)
		hLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		hLayout.Parent = hScroll

		local playerChips = {}
		local function refreshTrollPlayers()
			for _, b in ipairs(playerChips) do b:Destroy() end
			table.clear(playerChips)

			local others = {}
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer then table.insert(others, plr) end
			end

			if #others == 0 then
				local empty = Instance.new("TextLabel")
				empty.Size = UDim2.fromOffset(180, 20)
				empty.BackgroundTransparency = 1
				empty.Text = "No other players in server"
				empty.Font = Enum.Font.Gotham
				empty.TextSize = 10
				empty.TextColor3 = Theme.TextSoft
				empty.Parent = hScroll
				table.insert(playerChips, empty)
				return
			end

			if State.SelectedTarget and not State.SelectedTarget.Parent then
				State.SelectedTarget = nil
			end

			for _, plr in ipairs(others) do
				local isSel = (State.SelectedTarget == plr)
				local chip = Instance.new("TextButton")
				chip.Size = UDim2.fromOffset(math.clamp(#plr.Name * 6.5 + 22, 62, 118), 20)
				chip.BackgroundColor3 = isSel and Theme.CardOn or Theme.CardOff
				chip.TextColor3 = isSel and Theme.TextWhite or Theme.TextDark
				chip.Font = Enum.Font.GothamBold
				chip.TextSize = 9
				chip.Text = plr.Name
				chip.TextTruncate = Enum.TextTruncate.AtEnd
				chip.BorderSizePixel = 0
				chip.AutoButtonColor = false
				chip.Parent = hScroll
				addCorner(chip, 5)
				addStroke(chip, isSel and Theme.White or Theme.StrokeOff, 1, 0)

				chip.MouseButton1Click:Connect(function()
					State.SelectedTarget = (State.SelectedTarget == plr) and nil or plr
					refreshTrollPlayers()
				end)
				table.insert(playerChips, chip)
			end
		end
		Callbacks.refreshTrollPlayers = refreshTrollPlayers
		refreshBtn.MouseButton1Click:Connect(refreshTrollPlayers)
		refreshTrollPlayers()

		-- Integrated Troll Options Grid (Grab Tool + Stop Troll + 20 Troll Modes)
		local gridScroll = Instance.new("ScrollingFrame")
		gridScroll.Size = UDim2.new(1, 0, 1, -34)
		gridScroll.Position = UDim2.fromOffset(0, 32)
		gridScroll.BackgroundTransparency = 1
		gridScroll.BorderSizePixel = 0
		gridScroll.ScrollBarThickness = 4
		gridScroll.ScrollBarImageColor3 = Theme.Accent
		gridScroll.AutomaticCanvasSize = Enum.AutomaticCanvasSize.Y
		gridScroll.CanvasSize = UDim2.fromOffset(0, 225)
		gridScroll.Parent = page

		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(111, 24)
		gl.CellPadding = UDim2.fromOffset(4, 4)
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = gridScroll

		ToggleRefs.TrollModeBtns = {}

		local grabApi = createTogglePill(gridScroll, "Grab Tool", UDim2.fromOffset(111, 24), Callbacks.setGrabTool)
		grabApi.Button.LayoutOrder = 1
		ToggleRefs.GrabTool = grabApi

		local stopBtn = createActionPill(gridScroll, "Stop Troll", UDim2.fromOffset(111, 24), Callbacks.stopActiveTroll)
		stopBtn.BackgroundColor3 = Theme.HeaderDark
		stopBtn.LayoutOrder = 2

		local modes = {
			{ key = "SitHead",     label = "Sit Head" },
			{ key = "Backpack",    label = "Backpack" },
			{ key = "UnderFeet",   label = "Under Feet" },
			{ key = "StickSide",   label = "Stick Side" },
			{ key = "StickBack",   label = "Stick Back" },
			{ key = "BackArrow",   label = "Back Arrow" },
			{ key = "FaceStick",   label = "Face Stick" },
			{ key = "TreeArrow",   label = "Tree / Arrow" },
			{ key = "BackBounce",  label = "Back Bounce" },
			{ key = "HeadBounce",  label = "Head Bounce" },
			{ key = "OrbitTarget", label = "Orbit Target" },
			{ key = "TurboOrbit",  label = "Turbo Orbit" },
			{ key = "HeliHead",    label = "Heli Head" },
			{ key = "BlockFront",  label = "Block Front" },
			{ key = "UpsideHead",  label = "Upside Head" },
			{ key = "CreepyStare", label = "Creepy Stare" },
			{ key = "CreepyStalk", label = "Creepy Stalk" },
			{ key = "CreepyPeek",  label = "Creepy Peek" },
			{ key = "ShadowMimic", label = "Shadow Mimic" },
			{ key = "JitterDance", label = "Jitter Dance" },
		}

		for idx, info in ipairs(modes) do
			local api = createTogglePill(gridScroll, info.label, UDim2.fromOffset(111, 24), function(v)
				if not v then
					if State.ActiveTroll == info.key then
						Callbacks.stopActiveTroll()
					end
					return
				end
				for k, other in pairs(ToggleRefs.TrollModeBtns) do
					if k ~= info.key then other:Set(false, true) end
				end
				State.ActiveTroll = info.key
			end)
			api.Button.LayoutOrder = idx + 2
			ToggleRefs.TrollModeBtns[info.key] = api
		end
	end

	--==========================================================================
	--  BUILD INFO TAB ("ReCreate by Quirante")
	--==========================================================================
	do
		local page = createPage("Info")
		addPadding(page, 8, 8, 8, 8)

		local card = Instance.new("Frame")
		card.Size = UDim2.fromScale(1, 1)
		card.BackgroundColor3 = Theme.BgPanel
		card.BorderSizePixel = 0
		card.Parent = page
		addCorner(card, 8)
		addStroke(card, Theme.Accent, 1.2, 0.3)
		addPadding(card, 10, 8, 12, 12)

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, 0, 0, 24)
		title.BackgroundTransparency = 1
		title.Text = "ReCreate by Quirante"
		title.Font = Enum.Font.GothamBlack
		title.TextSize = 16
		title.TextColor3 = Theme.TextWhite
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Parent = card

		local modeStr = (GAME_ID == 0) and "Universal Mode (GAME_ID = 0)" or ("Custom Game ID: " .. tostring(GAME_ID))
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, 0, 0, 16)
		sub.Position = UDim2.fromOffset(0, 28)
		sub.BackgroundTransparency = 1
		sub.Text = modeStr .. "  |  PlaceId: " .. tostring(game.PlaceId)
		sub.Font = Enum.Font.GothamBold
		sub.TextSize = 10
		sub.TextColor3 = Theme.AccentBright
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Parent = card

		local tips = Instance.new("TextLabel")
		tips.Size = UDim2.new(1, 0, 0, 96)
		tips.Position = UDim2.fromOffset(0, 50)
		tips.BackgroundTransparency = 1
		tips.Text = table.concat({
			"• Tap the side Ghost icon to open or close ReCreate.",
			"• Drag the Ghost, Main Menu, TP, Go To, Detection, Map & Grab GUIs freely.",
			"• Every function starts OFF. Tap once to turn on, tap again to turn off.",
			"• Speed defaults to 25 (adjustable). Change GAME_ID at top of script.",
		}, "\n")
		tips.Font = Enum.Font.Gotham
		tips.TextSize = 10
		tips.TextColor3 = Theme.TextSoft
		tips.TextWrapped = true
		tips.TextXAlignment = Enum.TextXAlignment.Left
		tips.TextYAlignment = Enum.TextYAlignment.Top
		tips.Parent = card
	end

	--==========================================================================
	--  GHOST BUTTON TOGGLE (TAP = OPEN/CLOSE, DRAG = MOVE)
	--==========================================================================
	local function toggleMainMenu()
		MainMenuOpen = not MainMenuOpen
		MainFrame.Visible = MainMenuOpen
		TweenService:Create(GhostButton, TWEEN_FAST, {
			BackgroundColor3 = MainMenuOpen and Theme.White or Theme.Header,
		}):Play()
		TweenService:Create(GhostStroke, TWEEN_FAST, {
			Color = MainMenuOpen and Theme.Accent or Theme.White,
		}):Play()
		for _, child in ipairs(GhostIcon:GetChildren()) do
			if child:IsA("Frame") and child ~= EyeL and child ~= EyeR and child ~= Mouth then
				child.BackgroundColor3 = MainMenuOpen and Theme.Header or Theme.White
			end
		end
		if MainMenuOpen and ActiveTabName == nil then
			selectTab("Main")
		end
	end

	makeDraggable(GhostButton, GhostButton, toggleMainMenu)

	trackConn(UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == Enum.KeyCode.RightShift then
			toggleMainMenu()
		end
	end))

	--==========================================================================
	--  RUNTIME LOOPS, PLAYER SYNC & RESPAWN HANDLING
	--==========================================================================
	table.insert(State.Connections, RunService.RenderStepped:Connect(function(dt)
		GhostIcon.Position = UDim2.new(0.5, 0, 0.5, math.sin(os.clock() * 3.5) * 1.4)

		if State.SpeedEnabled then
			local _, hum = getCharParts()
			if hum then hum.WalkSpeed = State.SpeedValue end
		end

		Callbacks.stepMovement()
		Callbacks.stepCamLock()
		Callbacks.stepESP()
		Callbacks.stepTroll()
		Callbacks.stepGrabBlocks(dt)
		Callbacks.updateMapRadar()
	end))

	table.insert(State.Connections, RunService.Stepped:Connect(function()
		Callbacks.stepNoclip()
		Callbacks.stepAntiFling()
		if State.DetectEquipped then
			Callbacks.updateDetectionPanel()
		end
	end))

	trackConn(Players.PlayerAdded:Connect(function()
		if Callbacks.refreshTrollPlayers then Callbacks.refreshTrollPlayers() end
		if State.GoToMenu and Callbacks.refreshGoToList then Callbacks.refreshGoToList() end
	end))

	trackConn(Players.PlayerRemoving:Connect(function(plr)
		if State.SelectedTarget == plr then State.SelectedTarget = nil end
		if State.RandomTargetPlr == plr then State.RandomTargetPlr = nil end
		if UI._removeESP then UI._removeESP("P_" .. tostring(plr.UserId)) end
		task.defer(function()
			if Callbacks.refreshTrollPlayers then Callbacks.refreshTrollPlayers() end
			if State.GoToMenu and Callbacks.refreshGoToList then Callbacks.refreshGoToList() end
		end)
	end))

	trackConn(LocalPlayer.CharacterAdded:Connect(function()
		if UI._resetMovers then UI._resetMovers() end
		Callbacks.stopActiveTroll()
		task.wait(0.4)
		if State.ClickTP then Callbacks.giveClickTPTool() end
		if State.DetectTool then Callbacks.giveDetectTool() end
		if State.GrabTool then Callbacks.giveGrabTool() end
		if State.SpeedEnabled then
			local _, hum = getCharParts()
			if hum then hum.WalkSpeed = State.SpeedValue end
		end
	end))

	rawset(_G, "ReCreate_Cleanup", function()
		for _, c in ipairs(State.Connections) do pcall(function() c:Disconnect() end) end
		table.clear(State.Connections)
		for _, d in ipairs(State.Drawings) do pcall(function() d:Remove() end) end
		table.clear(State.Drawings)
		for k in pairs(State.ESPData) do
			if UI._removeESP then UI._removeESP(k) end
		end
		if UI._resetMovers then UI._resetMovers() end
		if UI._restoreCollide then UI._restoreCollide() end
		if UI._cleanupClickTP then UI._cleanupClickTP() end
		if UI._cleanupDetectTool then UI._cleanupDetectTool() end
		if UI._cleanupGrabTool then UI._cleanupGrabTool() end
		Lighting.ClockTime = State.OrigClockTime
		LocalPlayer.CameraMode = Enum.CameraMode.Classic
		LocalPlayer.CameraMinZoomDistance = State.OrigMinZoom
		LocalPlayer.CameraMaxZoomDistance = State.OrigMaxZoom
	end)

	selectTab("Main")
end

initReCreate()
