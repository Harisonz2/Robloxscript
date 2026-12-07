-- =========================================================================
--   PHUMIPAD TOOLBOX [v3.20.1 PRO EDITION] - UNIVERSAL NEO-GLASS
--   Automation Tab, Custom Script Menus, Theme Tint, Glyph Fixes
-- =========================================================================

-- ================== AUTO CLEANUP PREVIOUS INSTANCE ==================
if _G.PhumipadCleanup then
	pcall(_G.PhumipadCleanup)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local MarketplaceService = game:GetService("MarketplaceService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local TeleportService = game:GetService("TeleportService")
local Stats = game:GetService("Stats")
local VirtualUser = game:GetService("VirtualUser")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

pcall(function()
	UserInputService.MouseIconEnabled = true
end)

-- ตรวจสอบ Container ที่ปลอดภัยที่สุดเพื่อป้องกัน Permission Error
local targetContainer = playerGui
pcall(function()
	if gethui then
		targetContainer = gethui()
	elseif CoreGui then
		local test = Instance.new("Folder")
		test.Parent = CoreGui
		test:Destroy()
		targetContainer = CoreGui
	end
end)

local function safeParentGui(gui)
	local success = pcall(function()
		gui.Parent = targetContainer
	end)
	if not success or not gui.Parent then
		gui.Parent = playerGui
	end
end

-- ฟังก์ชันช่วยระบบลากหน้าต่าง (Universal Smooth Draggable Helper)
-- v3.5: กันหน้าต่างหลุดขอบจอ (คำนวณจาก Position ตรงๆ จึงแม่นแม้ระหว่างลาก)
local function clampGuiToScreen(frame, margin)
	local gui = frame:FindFirstAncestorOfClass("ScreenGui")
	if not gui or frame.Parent ~= gui then return false end
	local W, H = gui.AbsoluteSize.X, gui.AbsoluteSize.Y
	if W < 50 or H < 50 then return false end
	margin = margin or 4
	local w, h = frame.AbsoluteSize.X, frame.AbsoluteSize.Y
	local pos, ap = frame.Position, frame.AnchorPoint
	local x = pos.X.Scale * W + pos.X.Offset - ap.X * w
	local y = pos.Y.Scale * H + pos.Y.Offset - ap.Y * h
	local nx = math.clamp(x, margin, math.max(margin, W - w - margin))
	local ny = math.clamp(y, margin, math.max(margin, H - h - margin))
	if math.abs(nx - x) > 0.5 or math.abs(ny - y) > 0.5 then
		frame.Position = UDim2.new(pos.X.Scale, pos.X.Offset + (nx - x), pos.Y.Scale, pos.Y.Offset + (ny - y))
		return true
	end
	return false
end

local function makeDraggable(dragHandle, targetFrame)
	local dragging, dragStart, startPos = false, nil, nil
	-- v3.5: ขนาดเปลี่ยน (พับ/กาง/ย่อขยาย) หรือจอหมุน -> ดึงกลับเข้าจออัตโนมัติ
	targetFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(clampGuiToScreen, targetFrame)
	end)
	task.defer(function()
		local g = targetFrame:FindFirstAncestorOfClass("ScreenGui")
		if g then
			g:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				task.defer(clampGuiToScreen, targetFrame)
			end)
			clampGuiToScreen(targetFrame)
		end
	end)
	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = targetFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	dragHandle.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			targetFrame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
			clampGuiToScreen(targetFrame) -- v3.5: ลากออกนอกจอไม่ได้
		end
	end)
end

-- ================== STATE ==================
local state = {
	ui = nil,
	frame = nil,
	isFolded = false,
	savedExpandedHeight = 360,

	-- Movement (Original + Upgraded)
	speedEnabled = false,
	speedValue = 16,
	baseWalkSpeed = 16,

	tpWalkEnabled = false,
	tpWalkSpeed = 1,

	jumpEnabled = false,
	jumpValue = 50,
	baseJumpPower = 50,
	baseJumpHeight = 7.2,

	gravityEnabled = false,
	gravityValue = 196.2,
	baseGravity = Workspace.Gravity,

	-- Utilities & Visual (Original + Upgraded)
	instantInteract = false,
	infiniteJump = false,
	godMode = false,
	noclip = false,
	antiRagdoll = false,
	spinBotEnabled = false,
	spinSpeed = 20,
	clickTpEnabled = false,
	builtInAntiAfk = true,
	fullBright = false,
	timeLockEnabled = false,
	timeLockValue = 14,
	baseClockTime = Lighting.ClockTime,
	fovEnabled = false,
	fovValue = 70,
	baseFov = 70,
	esp = false,
	espTeamMode = true,
	botEsp = false,
	fpsBooster = false,
	fpsBoostLevel = 0,
	tracersEnabled = false,
	screenTime = false,
	fpsHudEnabled = false,
	baseMaxHealth = 100,

	-- v2.7 New Systems
	flyEnabled = false,
	flySpeed = 2,
	freecamEnabled = false,
	freecamSpeed = 1,
	autoRejoin = false,
	joinLeaveNotify = false,
	afkWarnNotify = true,
	wpTween = false,
	wpTweenSpeed = 120,
	saverFpsCap = 15,
	saverStop3D = true,
	uiScale = 1,
	menuKey = "RightControl",
	-- v2.8: จำสถานะหน้าต่างเมนู
	uiActiveTab = "move",
	uiMenuVisible = true,
	uiFolded = false,
	uiPos = {},
	uiDockPos = {},
	uiWidth = 330,
	-- v2.9: ธีม UI
	themeAccent = {0, 200, 255},
	themeBase = "Dark",
	uiTransparency = 0.06,
	uiPattern = "Dots",
	themeAnimBorder = true,
	themePerTab = false,
	themeTint = 0.0,
	-- v3.2: จำสถานะหมวดพับ/กาง ในแท็บ Visual
	uiSections = {},
	-- v3.4: ค้นหา/ปักหมุด/ฟีเจอร์ใหม่
	pinned = {},
	wpEsp = false,
	autoDeathReturn = false,
	xray = false,
	xrayValue = 70,
	crosshair = false,
	crossSize = 10,
	crossStyle = "+",
	crossColor = "Accent",
	streamerMode = false,
	streamerName = "Player",
	earnHud = false,
	earnGoal = 0,
	earnStat = "",
	earnGoalNotify = true,
	-- v3.6
	airWalk = false,
	wallClimb = false,
	climbSpeed = 20,
	antiVoid = false,
	antiVoidDist = 120,
	unlockZoom = false,
	zoomMax = 1000,
	minimap = false,
	minimapRange = 150,
	removeFog = false,
	hideGameUI = false,
	lowHpEscape = false,
	lowHpPct = 30,
	safeSpot = {},
	exitTimerMin = 60,
	exitTimerOn = false,
	exitOnGoal = false,
	inspector = false,
	_notifLog = {},
	-- v3.8
	autoReexec = false,
	reexecSource = "",
	fpsUnlock = false,
	fpsCap = 144,
	pingWarn = false,
	pingLimit = 300,
	fpsWarn = false,
	fpsLimit = 20,
	pingAutoHop = false,
	friendNotify = true,
	earnLog = true,
	compactMode = false,
	lang = "TH",
	-- v3.9
	trail = false,
	trailMax = 400,
	ruler = false,
	rulerMode = "ab",
	macroSpeed = 1,
	routeOrder = {},
	routeSkip = {},
	routeMode = "loop",
	macroMode = "walk", -- v3.9.1: walk = เดินจริง, float = ลอยตามเฟรม
	-- v3.10
	quickBar = {},
	quickBarShow = true,
	presets = {},
	rules = {},
	rulesOn = false,
	-- v3.11: Player ESP แบบละเอียด
	espDetail = "normal",
	espDetailRange = 150,
	espMaxDist = 5000,
	espBg = true,
	-- v3.12: ตัวตรวจแอดมิน
	adminMinRank = 200,
	adminExtraGroup = 0,
	-- v3.13: Auto Farm Builder
	farmFlows = {},
	farmSelected = 1,
	farmOn = false,
	-- v3.14
	farmRecording = false,
	farmRecMode = "เดิน",
	pathfind = true,
	pathShow = true,
	tapWalk = false,
	routeTravel = "tp",
	autoStartOn = false,
	autoStartDelay = 8,
	autoStartPreset = "",
	autoStartFarm = "",
	placeName = "",
	lastPlayed = 0,
	-- v3.15
	heatRecord = false,
	heatShow = false,
	heatMinimap = false,
	heatCell = 12,
	heatData = {},
	discMode = "วาร์ป",
	discordOn = false,
	discordUrl = "",
	discordEvery = 30,
	discordAdmin = true,
	discordDeath = true,
	discordFarm = true,
	discordGoal = true,
	discordKick = true,
	hudCfg = {},
	-- v3.16
	guiAutoOn = false,
	guiAutoFilter = "",
	guiAutoEvery = 2,
	sniperOn = false,
	sniperFilter = "",
	sniperAction = "วาร์ปไปเก็บ",
	sniperReturn = true,
	sniperDiscord = true,
	sniperLog = {},
	ssActive = false,
	ssMaxPlayers = 0,
	ssMaxPing = 0,
	ssObject = "",
	ssNoStaff = true,
	ssMaxTries = 30,
	ssTries = 0,
	ssVisited = {},
	shopOn = false,
	shopRules = {},
	-- v3.17
	plans = {},
	planSel = 1,
	planOn = false,
	planActive = false,
	planIdx = 1,
	planRound = 1,
	planWinOn = false,
	planWinStart = "02:00",
	planWinEnd = "06:00",
	planWinExit = false,
	invPriority = "",
	invAutoEquip = false,
	invWarnAt = 0,
	-- v3.18
	mapLayers = {},
	navBeam = true,
	navAutoStop = true,
	sniperNav = false,
	-- v3.19
	secHeadOn = true,
	secHeadColor = "accent",
	secHeadAlpha = 35,
	-- v3.20
	uiTabPos = "rail",
	uiRowStyle = "group",
	-- v3.1: Universal / Automation
	autoInteract = false,
	autoInteractRange = 20,
	autoInteractFilter = "",
	autoInteractDelay = 0.35,
	autoCollect = false,
	autoCollectRange = 30,
	autoCollectFilter = "",
	autoCollectMagnet = false,
	autoCollectDelay = 0.4,
	autoEquip = false,
	autoUseTool = false,
	autoUseRate = 3,
	routeRunning = false,
	routeDelay = 2,
	macroFrames = {},
	macroRecording = false,
	macroPlaying = false,
	macroLoop = true,
	adminDetect = false,
	adminAutoHop = false,
	antiKick = false,
	objEsp = false,
	objEspFilter = "",
	clickDelete = false,
	deletedParts = {},
	chatLog = {},
	chatLogging = true,
	customTools = {},
	_objEspConn = nil,
	_objEspFolder = nil,
	_objEspCache = {},
	_delConn = nil,
	themeRainbow = false,
	themeKnobGlow = true,
	_fpsCullRunning = false,
	_tracerConn = nil,
	_tracerGui = nil,
	_tracerCache = {},
	_flyConn = nil,
	_flyBV = nil,
	_flyBG = nil,
	_freecamConn = nil,
	_freecamInputConn = nil,
	_tapTpGui = nil,
	_tapTpArmed = false,
	waypointSlots = {},

	-- Runtime connections
	_noclipConn = nil,
	_antiRDConns = {},
	_fbConn = nil,
	_timeConn = nil,
	_espConn = nil,
	_botEspConn = nil,
	_botDescConn = nil,
	_tpWalkConn = nil,
	_fpsConn = nil,
	_spinConn = nil,
	_spectateConn = nil,

	-- Backups & Dynamic Waypoints Storage
	fbBackup = nil,
	potatoBackup = nil,
	waypointCount = 0,
	savedPositions = {},
	savedNames = {"Spot 1", "Spot 2", "Spot 3", "Spot 4"},
	espFolder = nil,
	espCache = {},
	botEspFolder = nil,
	botEspCache = {}
}

local globalConns = {}
local character = player.Character or player.CharacterAdded:Wait()
local humanoid  = character:WaitForChild("Humanoid")
local hrp       = character:WaitForChild("HumanoidRootPart")
local scriptAlive = true
local UI -- v3.1: ประกาศไว้ก่อน เพื่อให้ส่วนที่อยู่ด้านบนเรียกใช้ได้

-- ================== CONFIG SAVE / LOAD SYSTEM (v2.7) ==================
-- บันทึกค่าลงไฟล์แยกตามเกม (PlaceId) ผ่าน writefile/readfile ของ executor
local CONFIG_FOLDER = "PhumipadPro"
local CONFIG_FILE = CONFIG_FOLDER .. "/config_" .. tostring(game.PlaceId) .. ".json"
local canFileIO = (type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function")

local SAVE_KEYS = {
	"speedEnabled", "speedValue", "tpWalkEnabled", "tpWalkSpeed", "jumpEnabled", "jumpValue",
	"gravityEnabled", "gravityValue", "instantInteract", "infiniteJump", "godMode", "noclip",
	"antiRagdoll", "spinBotEnabled", "spinSpeed", "clickTpEnabled", "builtInAntiAfk", "fullBright",
	"timeLockEnabled", "timeLockValue", "fovEnabled", "fovValue", "esp", "espTeamMode", "botEsp",
	"fpsBooster", "fpsHudEnabled", "flyEnabled", "flySpeed", "freecamSpeed", "autoRejoin",
	"joinLeaveNotify", "afkWarnNotify", "wpTween", "wpTweenSpeed", "saverFpsCap", "saverStop3D",
	"uiScale", "menuKey", "fpsBoostLevel", "tracersEnabled",
	"uiActiveTab", "uiMenuVisible", "uiFolded", "uiPos", "uiDockPos", "uiWidth",
	"themeAccent", "themeBase", "uiTransparency", "uiPattern", "themeAnimBorder", "themePerTab", "themeTint", "themeRainbow", "themeKnobGlow",
	"autoInteractRange", "autoInteractFilter", "autoCollectRange", "autoCollectFilter", "autoCollectMagnet",
	"autoUseRate", "routeDelay", "macroLoop", "adminDetect", "adminAutoHop", "objEspFilter",
	"chatLogging", "customTools", "uiSections",
	"pinned", "wpEsp", "autoDeathReturn", "xray", "xrayValue", "crosshair", "crossSize", "crossStyle", "crossColor",
	"streamerMode", "streamerName", "earnHud", "earnGoal", "earnStat", "earnGoalNotify",
	"airWalk", "wallClimb", "climbSpeed", "antiVoid", "antiVoidDist", "unlockZoom", "zoomMax",
	"minimap", "minimapRange", "removeFog", "hideGameUI", "lowHpEscape", "lowHpPct", "safeSpot", "exitTimerMin",
	"autoReexec", "reexecSource", "fpsUnlock", "fpsCap", "pingWarn", "pingLimit", "fpsWarn", "fpsLimit",
	"pingAutoHop", "friendNotify", "earnLog", "compactMode", "lang",
	"trail", "trailMax", "rulerMode", "macroSpeed", "routeOrder", "routeSkip", "routeMode", "macroMode",
	"quickBar", "quickBarShow", "presets", "rules", "rulesOn",
	"espDetail", "espDetailRange", "espMaxDist", "espBg", "adminMinRank", "adminExtraGroup",
	"farmFlows", "farmSelected",
	"farmRecMode", "pathfind", "pathShow", "routeTravel", "autoStartOn", "autoStartDelay", "autoStartPreset", "autoStartFarm", "placeName", "lastPlayed",
	"heatRecord", "heatShow", "heatMinimap", "heatCell", "heatData", "discMode", "discordOn", "discordUrl", "discordEvery",
	"discordAdmin", "discordDeath", "discordFarm", "discordGoal", "discordKick", "hudCfg",
	"guiAutoFilter", "guiAutoEvery", "sniperFilter", "sniperAction", "sniperReturn", "sniperDiscord", "sniperLog",
	"ssActive", "ssMaxPlayers", "ssMaxPing", "ssObject", "ssNoStaff", "ssMaxTries", "ssTries", "ssVisited", "shopRules",
	"plans", "planSel", "planActive", "planIdx", "planRound", "planWinOn", "planWinStart", "planWinEnd", "planWinExit",
	"invPriority", "invAutoEquip", "invWarnAt", "mapLayers", "navBeam", "navAutoStop", "sniperNav",
	"secHeadOn", "secHeadColor", "secHeadAlpha", "uiTabPos", "uiRowStyle"
}

local loadedWaypoints = nil -- {{name=..., cf={12 numbers} or nil}, ...}

local function serializeWaypoints()
	local list = {}
	local indices = {}
	for idx, _ in pairs(state.waypointSlots) do table.insert(indices, idx) end
	table.sort(indices)
	for _, idx in ipairs(indices) do
		local cf = state.savedPositions[idx]
		local entry = {name = state.savedNames[idx] or ("Spot " .. idx)}
		if typeof(cf) == "CFrame" then
			entry.cf = {cf:GetComponents()}
		end
		table.insert(list, entry)
	end
	return list
end

local function buildConfigTable()
	-- v2.8: ดึงสถานะหน้าต่างล่าสุด (ตำแหน่ง/แท็บ/พับ/ซ่อน) ก่อนบันทึก
	if state._collectUi then pcall(state._collectUi) end
	local data = {version = "2.7", values = {}, waypoints = serializeWaypoints()}
	for _, k in ipairs(SAVE_KEYS) do
		data.values[k] = state[k]
	end
	return data
end

local lastSavedJson = nil
local autoSavePaused = false
local function saveConfig(silent)
	if not canFileIO then return false end
	local ok = pcall(function()
		if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(CONFIG_FOLDER) then
			makefolder(CONFIG_FOLDER)
		end
		local json = HttpService:JSONEncode(buildConfigTable())
		if json ~= lastSavedJson then
			writefile(CONFIG_FILE, json)
			lastSavedJson = json
		end
	end)
	return ok
end

local function loadConfig()
	if not canFileIO then return false end
	local ok = pcall(function()
		if not isfile(CONFIG_FILE) then error("no file") end
		local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
		if type(data) ~= "table" then error("bad data") end
		for _, k in ipairs(SAVE_KEYS) do
			local v = data.values and data.values[k]
			if v ~= nil and type(v) == type(state[k]) then
				state[k] = v
			end
		end
		if type(data.waypoints) == "table" then
			loadedWaypoints = data.waypoints
		end
	end)
	return ok
end

local function deleteConfig()
	if not canFileIO then return false end
	return pcall(function()
		if isfile(CONFIG_FILE) and type(delfile) == "function" then delfile(CONFIG_FILE) end
		lastSavedJson = nil
	end)
end

-- v3.1: ธีมเริ่มต้นสำหรับทุกเกม (เก็บแยกจาก config ของแต่ละเกม)
local DEFAULT_THEME_FILE = CONFIG_FOLDER .. "/default_theme.json"
local THEME_KEYS = {"themeAccent", "themeBase", "uiTransparency", "uiPattern", "themeTint", "themeAnimBorder", "themePerTab", "themeRainbow", "themeKnobGlow", "uiScale", "menuKey"}

local function saveDefaultThemeFile()
	if not canFileIO then return false end
	return pcall(function()
		if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(CONFIG_FOLDER) then makefolder(CONFIG_FOLDER) end
		local t = {}
		for _, k in ipairs(THEME_KEYS) do t[k] = state[k] end
		writefile(DEFAULT_THEME_FILE, HttpService:JSONEncode(t))
	end)
end

local function loadDefaultThemeInto()
	if not canFileIO then return false end
	return pcall(function()
		if not isfile(DEFAULT_THEME_FILE) then error("no default") end
		local t = HttpService:JSONDecode(readfile(DEFAULT_THEME_FILE))
		if type(t) ~= "table" then error("bad") end
		for _, k in ipairs(THEME_KEYS) do
			if t[k] ~= nil and type(t[k]) == type(state[k]) then state[k] = t[k] end
		end
	end)
end

local configLoaded = loadConfig()
-- ถ้าเกมนี้ยังไม่มี config ให้ใช้ธีมเริ่มต้นที่ตั้งไว้ (ถ้ามี)
if not configLoaded then loadDefaultThemeInto() end
-- v2.8: รองรับ config เก่า (fpsBooster แบบเปิด/ปิด) -> ระดับ 1
if state.fpsBooster and (tonumber(state.fpsBoostLevel) or 0) == 0 then state.fpsBoostLevel = 1 end
state.fpsBoostLevel = math.clamp(math.floor(tonumber(state.fpsBoostLevel) or 0), 0, 3)
state.fpsBooster = state.fpsBoostLevel > 0
-- ไม่โหลดสถานะ Freecam ค้างไว้ (ปลอดภัยกว่า)
state.freecamEnabled = false

-- ================== MODERN TOAST NOTIFICATION SYSTEM ==================
local notifGui = Instance.new("ScreenGui")
notifGui.Name = "Phumipad_Toast_Notifications"
notifGui.ResetOnSpawn = false
notifGui.DisplayOrder = 999990
safeParentGui(notifGui)

local notifContainer = Instance.new("Frame")
notifContainer.Size = UDim2.new(0, 250, 1, -30)
notifContainer.Position = UDim2.new(1, -262, 0, 15)
notifContainer.BackgroundTransparency = 1
notifContainer.Parent = notifGui

local notifLayout = Instance.new("UIListLayout")
notifLayout.SortOrder = Enum.SortOrder.LayoutOrder
notifLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
notifLayout.Padding = UDim.new(0, 8)
notifLayout.Parent = notifContainer

local function sendNotification(titleText, msgText, accentColor)
	if UI and UI.muteNotif then return end -- v3.4: เงียบระหว่างกดปิดหมด
	-- v3.6: เก็บประวัติแจ้งเตือน (100 รายการล่าสุด)
	if type(state._notifLog) == "table" then
		table.insert(state._notifLog, 1, {t = os.date("%H:%M:%S"), title = tostring(titleText), msg = tostring(msgText or "")})
		if #state._notifLog > 100 then table.remove(state._notifLog) end
	end
	accentColor = accentColor or Color3.fromRGB(0, 210, 255)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, 0, 0, 52)
	card.BackgroundColor3 = Color3.fromRGB(14, 17, 26)
	card.BackgroundTransparency = 1
	card.BorderSizePixel = 0
	card.ClipsDescendants = true
	card.Parent = notifContainer
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local cStroke = Instance.new("UIStroke")
	cStroke.Color = accentColor
	cStroke.Thickness = 1.2
	cStroke.Transparency = 1
	cStroke.Parent = card

	local sideBar = Instance.new("Frame")
	sideBar.Size = UDim2.new(0, 4, 1, 0)
	sideBar.BackgroundColor3 = accentColor
	sideBar.BorderSizePixel = 0
	sideBar.Parent = card

	local tLbl = Instance.new("TextLabel")
	tLbl.Size = UDim2.new(1, -20, 0, 18)
	tLbl.Position = UDim2.new(0, 12, 0, 6)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = titleText
	tLbl.TextColor3 = Color3.fromRGB(245, 250, 255)
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 11
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.TextTransparency = 1
	tLbl.Parent = card

	local mLbl = Instance.new("TextLabel")
	mLbl.Size = UDim2.new(1, -20, 0, 18)
	mLbl.Position = UDim2.new(0, 12, 0, 24)
	mLbl.BackgroundTransparency = 1
	mLbl.Text = msgText
	mLbl.TextColor3 = Color3.fromRGB(165, 180, 205)
	mLbl.Font = Enum.Font.GothamMedium
	mLbl.TextSize = 10
	mLbl.TextXAlignment = Enum.TextXAlignment.Left
	mLbl.TextTruncate = Enum.TextTruncate.AtEnd
	mLbl.TextTransparency = 1
	mLbl.Parent = card

	local progBar = Instance.new("Frame")
	progBar.Size = UDim2.new(1, 0, 0, 2)
	progBar.Position = UDim2.new(0, 0, 1, -2)
	progBar.BackgroundColor3 = accentColor
	progBar.BorderSizePixel = 0
	progBar.Parent = card

	TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {BackgroundTransparency = 0.08}):Play()
	TweenService:Create(cStroke, TweenInfo.new(0.25), {Transparency = 0.2}):Play()
	TweenService:Create(tLbl, TweenInfo.new(0.25), {TextTransparency = 0}):Play()
	TweenService:Create(mLbl, TweenInfo.new(0.25), {TextTransparency = 0}):Play()
	TweenService:Create(progBar, TweenInfo.new(2.6, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 0, 2)}):Play()

	task.delay(2.6, function()
		if card and card.Parent then
			TweenService:Create(card, TweenInfo.new(0.25), {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0)}):Play()
			TweenService:Create(cStroke, TweenInfo.new(0.2), {Transparency = 1}):Play()
			TweenService:Create(tLbl, TweenInfo.new(0.2), {TextTransparency = 1}):Play()
			TweenService:Create(mLbl, TweenInfo.new(0.2), {TextTransparency = 1}):Play()
			task.wait(0.26)
			pcall(function() card:Destroy() end)
		end
	end)
end

-- ================== UTILITY FUNCTIONS ==================
local function copyGameName()
	local gameName = "Unknown Game"
	local success, result = pcall(function()
		return MarketplaceService:GetProductInfo(game.PlaceId)
	end)
	if success and result and result.Name then
		gameName = result.Name
	else
		gameName = "Place " .. tostring(game.PlaceId)
	end

	local copied = false
	if setclipboard then
		setclipboard(gameName)
		copied = true
	elseif toclipboard then
		toclipboard(gameName)
		copied = true
	elseif syn and syn.write_clipboard then
		syn.write_clipboard(gameName)
		copied = true
	end
	return copied, gameName
end

-- ================== STATS PARSER & TRACKER ==================
local initialLeaderstats = {}

local function parseStatNumber(val)
	if type(val) == "number" then return val end
	if type(val) ~= "string" then return nil end
	local clean = string.gsub(val, "[,%$]", "")
	local numStr, suffix = string.match(clean, "([%d%.]+)%s*([kKmMbBtT]?)")
	local num = tonumber(numStr)
	if not num then return nil end
	suffix = string.lower(suffix or "")
	if suffix == "k" then
		num = num * 1e3
	elseif suffix == "m" then
		num = num * 1e6
	elseif suffix == "b" then
		num = num * 1e9
	elseif suffix == "t" then
		num = num * 1e12
	end
	return num
end

local function formatStatDiff(n)
	if not n then return "0" end
	local absN = math.abs(n)
	if absN >= 1e9 then
		return string.format("%.2fB", n / 1e9)
	elseif absN >= 1e6 then
		return string.format("%.2fM", n / 1e6)
	elseif absN >= 1e3 then
		return string.format("%.2fK", n / 1e3)
	else
		return tostring(math.floor(n))
	end
end

local function recordInitialStats()
	initialLeaderstats = {}
	local lstats = player:FindFirstChild("leaderstats")
	if not lstats then return end
	for _, v in ipairs(lstats:GetChildren()) do
		if v:IsA("IntValue") or v:IsA("NumberValue") or v:IsA("StringValue") then
			local num = parseStatNumber(v.Value)
			if num then
				initialLeaderstats[v.Name] = num
			end
		end
	end
end

local function getLeaderstatsString(elapsedSec)
	local lstats = player:FindFirstChild("leaderstats")
	if not lstats then return "No active stats" end
	local parts = {}
	local count = 0
	for _, v in ipairs(lstats:GetChildren()) do
		if v:IsA("IntValue") or v:IsA("NumberValue") or v:IsA("StringValue") then
			local currentStr = tostring(v.Value)
			local currentNum = parseStatNumber(v.Value)
			local initNum = initialLeaderstats[v.Name]
			local diffText = ""
			if currentNum and initNum then
				local diff = currentNum - initNum
				if diff > 0 then
					diffText = string.format(" (+%s)", formatStatDiff(diff))
					-- v2.7: แสดงอัตราได้ต่อชั่วโมง (หลังผ่านไป 1 นาทีขึ้นไป)
					if elapsedSec and elapsedSec >= 60 then
						diffText = string.format(" (+%s • %s/h)", formatStatDiff(diff), formatStatDiff(diff / elapsedSec * 3600))
					end
				elseif diff < 0 then
					diffText = string.format(" (-%s)", formatStatDiff(math.abs(diff)))
				else
					diffText = " (+0)"
				end
			end
			table.insert(parts, string.format("%s: %s%s", v.Name, currentStr, diffText))
			count = count + 1
			if count >= 3 then break end
		end
	end
	if #parts > 0 then
		return table.concat(parts, "  |  ")
	end
	return "No active stats"
end

local function getBatteryPercentage()
	local level = 1
	pcall(function()
		local bat = UserInputService:GetBatteryLevel()
		if bat and bat > 0 then
			level = bat
		end
	end)
	return level
end

-- ================== BATTERY SAVER OVERLAY ==================
local screenTimeGui = nil

local function applyScreenTime(on)
	state.screenTime = on
	if screenTimeGui then
		screenTimeGui:Destroy()
		screenTimeGui = nil
	end
	if not on then
		-- v2.7: คืนค่าการเรนเดอร์ 3D และ FPS cap
		pcall(function() RunService:Set3dRenderingEnabled(true) end)
		if type(setfpscap) == "function" then pcall(setfpscap, (state.fpsUnlock and UI and UI.fpsCapValue) and UI.fpsCapValue() or 60) end
		return
	end

	recordInitialStats()
	-- v2.7: ประหยัดแบตจริงจัง - ปิดเรนเดอร์ 3D และจำกัด FPS ระหว่างเปิด Overlay
	if state.saverStop3D then
		pcall(function() RunService:Set3dRenderingEnabled(false) end)
	end
	if type(setfpscap) == "function" and (tonumber(state.saverFpsCap) or 0) > 0 then
		pcall(setfpscap, tonumber(state.saverFpsCap))
	end

	local accent = (UI and UI.accent and UI.accent()) or Color3.fromRGB(0, 210, 255)
	local accent2 = (UI and UI.accent2 and UI.accent2()) or Color3.fromRGB(120, 90, 255)

	local sgST = Instance.new("ScreenGui")
	sgST.Name = "Phumipad_BatterySaver_Overlay"
	sgST.ResetOnSpawn = false
	sgST.IgnoreGuiInset = true
	sgST.DisplayOrder = 999999
	safeParentGui(sgST)
	screenTimeGui = sgST

	local bg = Instance.new("Frame")
	bg.Size = UDim2.new(1, 0, 1, 0)
	bg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	bg.BorderSizePixel = 0
	bg.Active = true
	bg.Parent = sgST
	-- ไล่เฉดมืดบางๆ ให้ดูมีมิติ (ไม่กินแบตเพราะเป็น static)
	local bgGrad = Instance.new("UIGradient")
	bgGrad.Rotation = 115
	bgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, accent:Lerp(Color3.fromRGB(0, 0, 0), 0.9)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 0, 0)),
		ColorSequenceKeypoint.new(1, accent2:Lerp(Color3.fromRGB(0, 0, 0), 0.92))
	})
	bgGrad.Parent = bg

	-- แถบบน: โลโก้ + แบตเตอรี่
	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.new(1, -60, 0, 44)
	topBar.Position = UDim2.new(0, 30, 0, 28)
	topBar.BackgroundTransparency = 1
	topBar.Parent = bg

	local brand = Instance.new("TextLabel")
	brand.Size = UDim2.new(0, 220, 1, 0)
	brand.BackgroundTransparency = 1
	brand.Text = "PHUMIPAD  •  Battery Saver"
	brand.TextColor3 = Color3.fromRGB(150, 160, 185)
	brand.Font = Enum.Font.GothamBold
	brand.TextSize = 13
	brand.TextXAlignment = Enum.TextXAlignment.Left
	brand.Parent = topBar

	local batContainer = Instance.new("Frame")
	batContainer.Size = UDim2.new(0, 150, 1, 0)
	batContainer.AnchorPoint = Vector2.new(1, 0)
	batContainer.Position = UDim2.new(1, 0, 0, 0)
	batContainer.BackgroundTransparency = 1
	batContainer.Parent = topBar

	local batLabel = Instance.new("TextLabel")
	batLabel.Size = UDim2.new(1, -52, 1, 0)
	batLabel.BackgroundTransparency = 1
	batLabel.Text = "100%"
	batLabel.TextColor3 = Color3.fromRGB(240, 245, 255)
	batLabel.Font = Enum.Font.GothamBold
	batLabel.TextSize = 18
	batLabel.TextXAlignment = Enum.TextXAlignment.Right
	batLabel.Parent = batContainer

	local batOutline = Instance.new("Frame")
	batOutline.Size = UDim2.new(0, 38, 0, 18)
	batOutline.AnchorPoint = Vector2.new(1, 0.5)
	batOutline.Position = UDim2.new(1, -8, 0.5, 0)
	batOutline.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	batOutline.BackgroundTransparency = 1
	batOutline.Parent = batContainer
	local boStroke = Instance.new("UIStroke")
	boStroke.Color = Color3.fromRGB(150, 160, 185)
	boStroke.Thickness = 1.5
	boStroke.Parent = batOutline
	Instance.new("UICorner", batOutline).CornerRadius = UDim.new(0, 4)

	local batNub = Instance.new("Frame")
	batNub.Size = UDim2.new(0, 3, 0, 8)
	batNub.Position = UDim2.new(1, 0, 0.5, -4)
	batNub.BackgroundColor3 = Color3.fromRGB(150, 160, 185)
	batNub.BorderSizePixel = 0
	batNub.Parent = batOutline

	local batFill = Instance.new("Frame")
	batFill.Size = UDim2.new(1, -4, 1, -4)
	batFill.Position = UDim2.new(0, 2, 0, 2)
	batFill.BackgroundColor3 = Color3.fromRGB(0, 255, 125)
	batFill.BorderSizePixel = 0
	batFill.Parent = batOutline
	Instance.new("UICorner", batFill).CornerRadius = UDim.new(0, 2)

	-- กล่องกลางจอ
	local centerBox = Instance.new("Frame")
	centerBox.Size = UDim2.new(0, 560, 0, 400)
	centerBox.AnchorPoint = Vector2.new(0.5, 0.5)
	centerBox.Position = UDim2.new(0.5, 0, 0.46, 0)
	centerBox.BackgroundTransparency = 1
	centerBox.Parent = bg

	local clockLabel = Instance.new("TextLabel")
	clockLabel.Size = UDim2.new(1, 0, 0, 96)
	clockLabel.Position = UDim2.new(0, 0, 0, 0)
	clockLabel.BackgroundTransparency = 1
	clockLabel.Text = os.date("%H:%M:%S")
	clockLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	clockLabel.Font = Enum.Font.GothamBlack
	clockLabel.TextSize = 86
	clockLabel.Parent = centerBox
	local clockGrad = Instance.new("UIGradient")
	clockGrad.Rotation = 25
	clockGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), accent:Lerp(Color3.fromRGB(255, 255, 255), 0.35))
	clockGrad.Parent = clockLabel

	local dateLabel = Instance.new("TextLabel")
	dateLabel.Size = UDim2.new(1, 0, 0, 22)
	dateLabel.Position = UDim2.new(0, 0, 0, 96)
	dateLabel.BackgroundTransparency = 1
	dateLabel.Text = os.date("%A, %d %B")
	dateLabel.TextColor3 = Color3.fromRGB(150, 160, 185)
	dateLabel.Font = Enum.Font.GothamMedium
	dateLabel.TextSize = 15
	dateLabel.Parent = centerBox

	local elapsedPill = Instance.new("Frame")
	elapsedPill.Size = UDim2.new(0, 260, 0, 36)
	elapsedPill.AnchorPoint = Vector2.new(0.5, 0)
	elapsedPill.Position = UDim2.new(0.5, 0, 0, 132)
	elapsedPill.BackgroundColor3 = accent
	elapsedPill.BackgroundTransparency = 0.85
	elapsedPill.Parent = centerBox
	Instance.new("UICorner", elapsedPill).CornerRadius = UDim.new(1, 0)
	local epStroke = Instance.new("UIStroke")
	epStroke.Color = accent
	epStroke.Transparency = 0.4
	epStroke.Parent = elapsedPill
	local elapsedLabel = Instance.new("TextLabel")
	elapsedLabel.Size = UDim2.new(1, 0, 1, 0)
	elapsedLabel.BackgroundTransparency = 1
	elapsedLabel.Text = "Saving Battery • 00:00"
	elapsedLabel.TextColor3 = accent
	elapsedLabel.Font = Enum.Font.GothamBold
	elapsedLabel.TextSize = 15
	elapsedLabel.Parent = elapsedPill

	local statsCard = Instance.new("Frame")
	statsCard.Size = UDim2.new(0, 480, 0, 56)
	statsCard.AnchorPoint = Vector2.new(0.5, 0)
	statsCard.Position = UDim2.new(0.5, 0, 0, 186)
	statsCard.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
	statsCard.BackgroundTransparency = 0.15
	statsCard.Parent = centerBox
	Instance.new("UICorner", statsCard).CornerRadius = UDim.new(0, 12)
	local scStroke2 = Instance.new("UIStroke")
	scStroke2.Color = Color3.fromRGB(45, 52, 72)
	scStroke2.Thickness = 1
	scStroke2.Parent = statsCard
	local statsIcon = Instance.new("TextLabel")
	statsIcon.Size = UDim2.new(0, 30, 1, 0)
	statsIcon.Position = UDim2.new(0, 10, 0, 0)
	statsIcon.BackgroundTransparency = 1
	statsIcon.Text = "📊"
	statsIcon.TextSize = 18
	statsIcon.Parent = statsCard
	local statsLabel = Instance.new("TextLabel")
	statsLabel.Size = UDim2.new(1, -52, 1, 0)
	statsLabel.Position = UDim2.new(0, 44, 0, 0)
	statsLabel.BackgroundTransparency = 1
	statsLabel.Text = "Loading stats..."
	statsLabel.TextColor3 = Color3.fromRGB(255, 225, 90)
	statsLabel.Font = Enum.Font.GothamBold
	statsLabel.TextSize = 15
	statsLabel.TextXAlignment = Enum.TextXAlignment.Left
	statsLabel.TextTruncate = Enum.TextTruncate.AtEnd
	statsLabel.Parent = statsCard

	-- Slide to unlock
	local slideTrack = Instance.new("Frame")
	slideTrack.Size = UDim2.new(0, 360, 0, 62)
	slideTrack.AnchorPoint = Vector2.new(0.5, 0)
	slideTrack.Position = UDim2.new(0.5, 0, 0, 272)
	slideTrack.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	slideTrack.BackgroundTransparency = 0.1
	slideTrack.Parent = centerBox
	Instance.new("UICorner", slideTrack).CornerRadius = UDim.new(1, 0)
	local stStroke = Instance.new("UIStroke")
	stStroke.Color = accent
	stStroke.Transparency = 0.5
	stStroke.Thickness = 1.5
	stStroke.Parent = slideTrack

	local slideText = Instance.new("TextLabel")
	slideText.Size = UDim2.new(1, -80, 1, 0)
	slideText.Position = UDim2.new(0, 70, 0, 0)
	slideText.BackgroundTransparency = 1
	slideText.Text = "เลื่อนเพื่อปลดล็อก"
	slideText.TextColor3 = Color3.fromRGB(150, 160, 185)
	slideText.Font = Enum.Font.GothamMedium
	slideText.TextSize = 16
	slideText.Parent = slideTrack
	local shimmer = Instance.new("UIGradient")
	shimmer.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 120, 140)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(240, 245, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 120, 140))
	})
	shimmer.Parent = slideText

	local slideKnob = Instance.new("TextButton")
	slideKnob.Size = UDim2.new(0, 54, 0, 54)
	slideKnob.Position = UDim2.new(0, 4, 0.5, 0)
	slideKnob.AnchorPoint = Vector2.new(0, 0.5)
	slideKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	slideKnob.Text = ">"
	slideKnob.TextColor3 = Color3.fromRGB(20, 22, 30)
	slideKnob.Font = Enum.Font.GothamBlack
	slideKnob.TextSize = 22
	slideKnob.AutoButtonColor = false
	slideKnob.Parent = slideTrack
	Instance.new("UICorner", slideKnob).CornerRadius = UDim.new(1, 0)
	local knobGrad = Instance.new("UIGradient")
	knobGrad.Rotation = 90
	knobGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), accent:Lerp(Color3.fromRGB(255, 255, 255), 0.4))
	knobGrad.Parent = slideKnob

	local dragging = false
	slideKnob.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
		end
	end)
	local dragConn = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local trackStart = slideTrack.AbsolutePosition.X
			local trackWidth = slideTrack.AbsoluteSize.X
			local knobWidth = slideKnob.AbsoluteSize.X
			local relativeX = input.Position.X - trackStart - (knobWidth / 2)
			local clampedX = math.clamp(relativeX, 4, trackWidth - knobWidth - 4)
			slideKnob.Position = UDim2.new(0, clampedX, 0.5, 0)
			slideText.TextTransparency = clampedX / (trackWidth - knobWidth)
			if clampedX >= trackWidth - knobWidth - 8 then
				dragging = false
				applyScreenTime(false)
			end
		end
	end)
	local endConn = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging then
				dragging = false
				TweenService:Create(slideKnob, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0, 4, 0.5, 0)}):Play()
				TweenService:Create(slideText, TweenInfo.new(0.3), {TextTransparency = 0}):Play()
			end
		end
	end)
	sgST.Destroying:Connect(function()
		if dragConn then dragConn:Disconnect() end
		if endConn then endConn:Disconnect() end
	end)

	local startTime = os.time()
	task.spawn(function()
		while state.screenTime and screenTimeGui == sgST do
			local now = os.time()
			local diff = now - startTime
			local hrs = math.floor(diff / 3600)
			local mins = math.floor((diff % 3600) / 60)
			local secs = diff % 60
			clockLabel.Text = os.date("%H:%M:%S")
			if hrs > 0 then
				elapsedLabel.Text = string.format("Saving Battery • %02d:%02d:%02d", hrs, mins, secs)
			else
				elapsedLabel.Text = string.format("Saving Battery • %02d:%02d", mins, secs)
			end
			statsLabel.Text = getLeaderstatsString(diff)
			local bl = getBatteryPercentage()
			batLabel.Text = tostring(math.floor(bl * 100)) .. "%"
			batFill.Size = UDim2.new(bl, -4, 1, -4)
			if bl <= 0.2 then
				batFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
			elseif bl <= 0.4 then
				batFill.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
			else
				batFill.BackgroundColor3 = Color3.fromRGB(0, 255, 125)
			end
			task.wait(1)
		end
	end)
end

-- ================== CORE LOGIC & FUNCTIONS ==================
local function applyJumpPower(on)
	if not humanoid then return end
	if on then
		if humanoid.UseJumpPower then
			humanoid.JumpPower = tonumber(state.jumpValue) or 50
		else
			humanoid.JumpHeight = tonumber(state.jumpValue) or 7.2
		end
	else
		if humanoid.UseJumpPower then
			humanoid.JumpPower = state.baseJumpPower
		else
			humanoid.JumpHeight = state.baseJumpHeight
		end
	end
end

local function applyGravity(on)
	if on then
		Workspace.Gravity = tonumber(state.gravityValue) or 196.2
	else
		Workspace.Gravity = state.baseGravity or 196.2
	end
end

local function applySpinBot(on)
	if state._spinConn then
		state._spinConn:Disconnect()
		state._spinConn = nil
	end
	if on then
		state._spinConn = RunService.RenderStepped:Connect(function()
			if state.spinBotEnabled and hrp then
				local speed = tonumber(state.spinSpeed) or 20
				hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(speed), 0)
			end
		end)
	end
end

local function applyFOV(on)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	if on then
		cam.FieldOfView = tonumber(state.fovValue) or 70
	else
		cam.FieldOfView = state.baseFov
	end
end

local function applyTimeLock(on)
	if state._timeConn then
		state._timeConn:Disconnect()
		state._timeConn = nil
	end
	if on then
		Lighting.ClockTime = tonumber(state.timeLockValue) or 14
		state._timeConn = Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
			if state.timeLockEnabled then
				Lighting.ClockTime = tonumber(state.timeLockValue) or 14
			end
		end)
	else
		Lighting.ClockTime = state.baseClockTime or 14
	end
end

local function applyGodMode(on)
	if not humanoid then return end
	if on then
		if not state.baseMaxHealth or state.baseMaxHealth == 0 then
			state.baseMaxHealth = humanoid.MaxHealth
		end
		humanoid.MaxHealth = math.huge
		humanoid.Health    = math.huge
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
		humanoid.BreakJointsOnDeath = false
	else
		local base = (state.baseMaxHealth and state.baseMaxHealth > 0) and state.baseMaxHealth or 100
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
		humanoid.BreakJointsOnDeath = true
		humanoid.MaxHealth = base
		humanoid.Health    = base
	end
end

local function applyNoclip(on)
	if state._noclipConn then
		state._noclipConn:Disconnect()
		state._noclipConn = nil
	end
	if on then
		state._noclipConn = RunService.Stepped:Connect(function()
			local char = player.Character
			if not char then return end
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") then
					part.CanCollide = false
				end
			end
		end)
	else
		local char = player.Character
		if char then
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					part.CanCollide = true
				end
			end
		end
	end
end

local function applyTPWalk(on)
	if state._tpWalkConn then
		state._tpWalkConn:Disconnect()
		state._tpWalkConn = nil
	end
	if on then
		state._tpWalkConn = RunService.Heartbeat:Connect(function(delta)
			if state.tpWalkEnabled and humanoid and hrp and humanoid.Health > 0 and not (UI and UI._macroDriving) then
				if humanoid.MoveDirection.Magnitude > 0 then
					local mult = tonumber(state.tpWalkSpeed) or 1
					hrp.CFrame = hrp.CFrame + (humanoid.MoveDirection * (mult * 15 * delta))
				end
			end
		end)
	end
end

-- =========================================================================
-- ============ FPS BOOSTER 3 LEVELS (v2.8) ================================
--  Lv1 FPS Booster     : Quality 1, ปิดเงา/Post FX, วัสดุเรียบ, ซ่อน Decal/Texture, ปิด Particle
--  Lv2 Super Booster   : + ปิดน้ำ/หญ้า/เมฆ/Atmosphere, ปิดไฟ (Light), ลบ Texture ของ Mesh, SurfaceAppearance
--  Lv3 Extreme Booster : + ลบท้องฟ้า, ซ่อนชุด/เครื่องประดับผู้เล่น, ลดแสงเงาทั้งหมด, ซ่อนวัตถุไกลเกิน 300 studs
-- =========================================================================
local function applyFPSBooster(level)
	if level == true then level = 1 elseif not level then level = 0 end
	level = math.clamp(tonumber(level) or 0, 0, 3)

	-- 1) ล้างระดับเดิมทั้งหมดก่อน (คืนค่าเดิมจาก backup)
	if state._fpsConn then state._fpsConn:Disconnect(); state._fpsConn = nil end
	state._fpsCullRunning = false
	local bk = state.potatoBackup
	if bk then
		pcall(function()
			if bk.quality then settings().Rendering.QualityLevel = bk.quality end
		end)
		for inst, props in pairs(bk.props) do
			if inst and inst.Parent then
				for prop, val in pairs(props) do
					pcall(function() inst[prop] = val end)
				end
			end
		end
		for inst, oldParent in pairs(bk.reparented) do
			pcall(function()
				if oldParent and oldParent.Parent then inst.Parent = oldParent end
			end)
		end
		for _, part in ipairs(bk.cullParts) do
			pcall(function() part.LocalTransparencyModifier = 0 end)
		end
		state.potatoBackup = nil
	end

	state.fpsBoostLevel = level
	state.fpsBooster = level > 0
	if level == 0 then return end

	-- 2) สร้าง backup ใหม่
	bk = {props = {}, reparented = {}, cullParts = {}, cullSet = {}, quality = nil}
	state.potatoBackup = bk
	pcall(function() bk.quality = settings().Rendering.QualityLevel end)

	local function set(inst, prop, value)
		pcall(function()
			local p = bk.props[inst]
			if not p then p = {}; bk.props[inst] = p end
			if p[prop] == nil then p[prop] = inst[prop] end
			inst[prop] = value
		end)
	end

	local function stash(inst)
		pcall(function()
			if bk.reparented[inst] == nil then
				bk.reparented[inst] = inst.Parent
				inst.Parent = nil
			end
		end)
	end

	pcall(function() settings().Rendering.QualityLevel = 1 end)
	set(Lighting, "GlobalShadows", false)
	set(Lighting, "FogEnd", 9e9)
	set(Lighting, "ShadowSoftness", 0)
	for _, fx in ipairs(Lighting:GetChildren()) do
		if fx:IsA("PostEffect") then
			set(fx, "Enabled", false)
		elseif level >= 2 and fx:IsA("Atmosphere") then
			set(fx, "Density", 0)
			set(fx, "Haze", 0)
			set(fx, "Glare", 0)
		elseif level >= 2 and fx:IsA("Clouds") then
			set(fx, "Enabled", false)
		elseif level >= 3 and fx:IsA("Sky") then
			stash(fx)
		end
	end

	if level >= 2 then
		set(Lighting, "EnvironmentDiffuseScale", 0)
		set(Lighting, "EnvironmentSpecularScale", 0)
		local terrain = Workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			set(terrain, "WaterWaveSize", 0)
			set(terrain, "WaterWaveSpeed", 0)
			set(terrain, "WaterReflectance", 0)
			set(terrain, "WaterTransparency", 0)
			pcall(function() sethiddenproperty(terrain, "Decoration", false) end)
			for _, c in ipairs(terrain:GetChildren()) do
				if c:IsA("Clouds") then set(c, "Enabled", false) end
			end
		end
	end
	if level >= 3 then
		set(Lighting, "Brightness", 1)
		set(Lighting, "OutdoorAmbient", Color3.fromRGB(150, 150, 150))
		set(Lighting, "Ambient", Color3.fromRGB(150, 150, 150))
		set(Lighting, "FogEnd", 400)
		set(Lighting, "FogStart", 200)
	end

	local function isInCharacter(obj)
		local model = obj:FindFirstAncestorOfClass("Model")
		while model do
			if model:FindFirstChildOfClass("Humanoid") then return model end
			model = model:FindFirstAncestorOfClass("Model")
		end
		return nil
	end

	local function potatoify(obj)
		pcall(function()
			if obj:IsA("BasePart") then
				local charModel = isInCharacter(obj)
				if not charModel then
					set(obj, "Material", Enum.Material.SmoothPlastic)
					set(obj, "Reflectance", 0)
					if obj:IsA("MeshPart") and level >= 2 then
						set(obj, "TextureID", "")
					end
					if level >= 3 and not bk.cullSet[obj] then
						bk.cullSet[obj] = true
						table.insert(bk.cullParts, obj)
					end
				elseif level >= 3 then
					-- ซ่อนเครื่องประดับผู้เล่นคนอื่น (ไม่ใช่ตัวเรา)
					local acc = obj:FindFirstAncestorOfClass("Accessory")
					if acc and charModel ~= player.Character then
						set(obj, "Transparency", 1)
					end
				end
				set(obj, "CastShadow", false)
			elseif obj:IsA("Decal") or obj:IsA("Texture") then
				set(obj, "Transparency", 1)
			elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke")
				or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Beam") then
				set(obj, "Enabled", false)
			elseif level >= 2 and (obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight")) then
				set(obj, "Enabled", false)
			elseif level >= 2 and obj:IsA("SpecialMesh") then
				set(obj, "TextureId", "")
			elseif level >= 2 and obj:IsA("SurfaceAppearance") then
				stash(obj)
			elseif level >= 3 and (obj:IsA("Shirt") or obj:IsA("Pants")) then
				set(obj, obj:IsA("Shirt") and "ShirtTemplate" or "PantsTemplate", "")
			elseif level >= 3 and obj:IsA("ShirtGraphic") then
				set(obj, "Graphic", "")
			end
		end)
	end

	local all = Workspace:GetDescendants()
	for i, item in ipairs(all) do
		potatoify(item)
		if i % 4000 == 0 then
			task.wait() -- กันเกมค้างในแมพใหญ่
			if state.potatoBackup ~= bk then return end -- ถูกเปลี่ยนระดับระหว่างสแกน
		end
	end
	state._fpsConn = Workspace.DescendantAdded:Connect(function(obj)
		task.defer(potatoify, obj)
	end)

	-- 3) Extreme: ซ่อนวัตถุที่อยู่ไกลเกิน 300 studs (ประมวลผลทีละชุด ไม่กระตุก)
	if level >= 3 then
		state._fpsCullRunning = true
		local myBk = bk
		task.spawn(function()
			local CULL_DIST = 300
			while state._fpsCullRunning and state.potatoBackup == myBk and scriptAlive do
				local cam = Workspace.CurrentCamera
				local origin = cam and cam.CFrame.Position
				if origin then
					local list = myBk.cullParts
					for i = #list, 1, -1 do
						local part = list[i]
						if not part.Parent then
							myBk.cullSet[part] = nil
							table.remove(list, i)
						else
							local far = (part.Position - origin).Magnitude > CULL_DIST
							part.LocalTransparencyModifier = far and 1 or 0
						end
						if i % 3000 == 0 then task.wait() end
					end
				end
				task.wait(0.75)
			end
		end)
	end
end

local function clearAntiRDConns()
	for _, c in ipairs(state._antiRDConns) do pcall(function() c:Disconnect() end) end
	state._antiRDConns = {}
end

local function handleBadState(hum, newState)
	if not hum or hum.Health <= 0 then return end
	if newState == Enum.HumanoidStateType.Ragdoll
		or newState == Enum.HumanoidStateType.FallingDown
		or newState == Enum.HumanoidStateType.PlatformStanding
		or newState == Enum.HumanoidStateType.Seated then
		hum.Sit = false
		hum.PlatformStand = false
		hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		local root = hum.Parent and hum.Parent:FindFirstChild("HumanoidRootPart")
		if root then root.Anchored = false end
	end
end

local function applyAntiRagdoll(on)
	clearAntiRDConns()
	if not on then return end
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	handleBadState(hum, hum:GetState())
	table.insert(state._antiRDConns, hum.StateChanged:Connect(function(_, newState)
		handleBadState(hum, newState)
	end))
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("Seat") then
			table.insert(state._antiRDConns, d:GetPropertyChangedSignal("Occupant"):Connect(function()
				if d.Occupant == hum then
					task.wait(0.05)
					hum.Sit = false
					hum:ChangeState(Enum.HumanoidStateType.GettingUp)
				end
			end))
		end
	end
	table.insert(state._antiRDConns, hum.Died:Connect(function() clearAntiRDConns() end))
end

local function _setFullBrightColors()
	Lighting.Ambient = Color3.new(1,1,1)
	Lighting.ColorShift_Bottom = Color3.new(1,1,1)
	Lighting.ColorShift_Top = Color3.new(1,1,1)
	Lighting.Brightness = 2
	Lighting.OutdoorAmbient = Color3.new(1,1,1)
end

local function applyFullBright(on)
	if not state.fbBackup then
		state.fbBackup = {
			Ambient = Lighting.Ambient,
			ColorShift_Bottom = Lighting.ColorShift_Bottom,
			ColorShift_Top = Lighting.ColorShift_Top,
			Brightness = Lighting.Brightness,
			OutdoorAmbient = Lighting.OutdoorAmbient
		}
	end
	if state._fbConn then state._fbConn:Disconnect(); state._fbConn = nil end
	if on then
		_setFullBrightColors()
		state._fbConn = Lighting.Changed:Connect(function()
			if state.fullBright then _setFullBrightColors() end
		end)
	else
		local b = state.fbBackup
		if b then
			Lighting.Ambient = b.Ambient
			Lighting.ColorShift_Bottom = b.ColorShift_Bottom
			Lighting.ColorShift_Top = b.ColorShift_Top
			Lighting.Brightness = b.Brightness
			Lighting.OutdoorAmbient = b.OutdoorAmbient
		end
	end
end

-- ================== ULTRA-RELIABLE ESP ENGINE (WITH HP%) ==================
local espRayParams = RaycastParams.new()
espRayParams.FilterType = Enum.RaycastFilterType.Exclude
espRayParams.IgnoreWater = true

local function isPlayerOccluded(targetChar, targetPart)
	local cam = Workspace.CurrentCamera
	if not cam or not targetPart then return false end
	local myChar = player.Character
	espRayParams.FilterDescendantsInstances = {myChar, targetChar}
	local origin = cam.CFrame.Position
	local direction = targetPart.Position - origin
	local result = Workspace:Raycast(origin, direction, espRayParams)
	return result ~= nil
end

local function getTeamOrPlayerColor(plr)
	local myTeam = player.Team
	local targetTeam = plr.Team
	if myTeam and targetTeam and myTeam == targetTeam then
		return Color3.fromRGB(0, 185, 255)
	end
	if state.espTeamMode then
		if targetTeam and targetTeam.TeamColor then
			return targetTeam.TeamColor.Color
		else
			local seedString = (targetTeam and targetTeam.Name) or plr.Name
			local hash = 0
			for i = 1, #seedString do
				hash = (hash * 33 + string.byte(seedString, i)) % 360
			end
			return Color3.fromHSV(hash / 360, 0.85, 1)
		end
	else
		return Color3.fromRGB(255, 45, 45)
	end
end

local function getCharacterParts(char)
	if not char then return nil, nil end
	local root = char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("UpperTorso")
		or char.PrimaryPart
	local head = char:FindFirstChild("Head") or root
	if not root then
		root = char:FindFirstChildWhichIsA("BasePart")
	end
	if not head then
		head = root
	end
	return root, head
end

local function cleanESPForPlayer(plr)
	local data = state.espCache[plr]
	if data then
		if data.Highlight then pcall(function() data.Highlight:Destroy() end) end
		if data.Billboard then pcall(function() data.Billboard:Destroy() end) end
		state.espCache[plr] = nil
	end
end

local function removeESP()
	if state._espConn then
		state._espConn:Disconnect()
		state._espConn = nil
	end
	for plr, _ in pairs(state.espCache) do
		cleanESPForPlayer(plr)
	end
	state.espCache = {}
	if state.espFolder then
		pcall(function() state.espFolder:Destroy() end)
		state.espFolder = nil
	end
end

-- v3.11: Player ESP แบบละเอียด
--  ระดับ basic = ชื่อ + หลอดเลือด + ระยะ
--  ระดับ normal = + @ชื่อผู้ใช้ • ทีม • ของที่ถือ • สถานะ/ความเร็ว • ความสูงต่างจากเรา
--  ระดับ full = + อายุบัญชี • ป้ายเตือน (เพื่อน/ทีมงาน/บัญชีใหม่/เร็วผิดปกติ) • หันมาทางเรา • Leaderstats
--  ข้อความอัปเดต 5 ครั้ง/วิ (ป้ายยังตามตัวทุกเฟรม) • ไกลเกิน "ระยะแสดงรายละเอียด" จะเหลือแบบ basic
local applyESP
do
local function espT(th, en) return (state.lang == "EN") and en or th end
local function hex(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255)) end
local function espEsc(s) return (string.gsub(tostring(s), "[<>&]", {["<"] = "&lt;", [">"] = "&gt;", ["&"] = "&amp;"})) end

local ESP_STATE = {
	[Enum.HumanoidStateType.Jumping] = {"กระโดด", "Jumping"},
	[Enum.HumanoidStateType.Freefall] = {"ลอย/ตก", "Falling"},
	[Enum.HumanoidStateType.Swimming] = {"ว่ายน้ำ", "Swimming"},
	[Enum.HumanoidStateType.Seated] = {"นั่ง", "Seated"},
	[Enum.HumanoidStateType.Climbing] = {"ปีน", "Climbing"},
	[Enum.HumanoidStateType.FallingDown] = {"ล้ม", "Knocked"},
	[Enum.HumanoidStateType.Ragdoll] = {"ล้ม", "Ragdoll"},
	[Enum.HumanoidStateType.PlatformStanding] = {"ยืนบนแท่น", "Platform"},
	[Enum.HumanoidStateType.Physics] = {"ฟิสิกส์", "Physics"}
}

local function espFriendStaff(plr, data)
	if data.checked then return end
	data.checked = true
	task.spawn(function()
		local ok, f = pcall(function() return player:IsFriendsWith(plr.UserId) end)
		data.friend = ok and f or false
	end)
	task.spawn(function()
		if UI.isLikelyStaff then
			local ok, s = pcall(UI.isLikelyStaff, plr)
			data.staff = ok and s or false
		end
	end)
end

local function buildEspBillboard(plr)
	local bb = Instance.new("BillboardGui")
	bb.Name = plr.Name .. "_BB"
	bb.Size = UDim2.new(0, 230, 0, 150)
	bb.SizeOffset = Vector2.new(0, 0.5) -- ขอบล่างของป้ายอยู่เหนือหัวพอดี ไม่บังหน้า
	bb.StudsOffset = Vector3.new(0, 1.8, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 100000
	bb.Parent = state.espFolder

	local box = Instance.new("Frame")
	box.Name = "Box"
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Position = UDim2.new(0.5, 0, 1, 0)
	box.Size = UDim2.new(0, 0, 0, 0)
	box.AutomaticSize = Enum.AutomaticSize.XY
	box.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
	box.BackgroundTransparency = 0.45
	box.BorderSizePixel = 0
	box.Parent = bb
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.2
	stroke.Transparency = 0.3
	stroke.Parent = box
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 3)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.PaddingLeft = UDim.new(0, 7)
	pad.PaddingRight = UDim.new(0, 7)
	pad.Parent = box
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.HorizontalAlignment = Enum.HorizontalAlignment.Center
	ll.Padding = UDim.new(0, 2)
	ll.Parent = box

	local function lbl(order, size, bold)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(0, 0, 0, 0)
		l.AutomaticSize = Enum.AutomaticSize.XY
		l.BackgroundTransparency = 1
		l.RichText = true
		l.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
		l.TextSize = size
		l.TextColor3 = Color3.fromRGB(255, 255, 255)
		l.TextStrokeTransparency = 0.35
		l.LayoutOrder = order
		l.Parent = box
		return l
	end
	local nameL = lbl(1, 14, true)
	local subL = lbl(2, 11, false)

	local bar = Instance.new("Frame")
	bar.LayoutOrder = 3
	bar.Size = UDim2.new(0, 130, 0, 6)
	bar.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
	bar.BorderSizePixel = 0
	bar.Parent = box
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BorderSizePixel = 0
	fill.Parent = bar
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local infoL = lbl(4, 11, false)
	local extraL = lbl(5, 10.5, false)
	extraL.TextColor3 = Color3.fromRGB(205, 215, 235)

	-- ป้ายเดิมของระบบเก่า (ให้ cleanESPForPlayer ทำงานได้เหมือนเดิม)
	return bb, {Box = box, Stroke = stroke, Name = nameL, Sub = subL, Bar = bar, Fill = fill, Info = infoL, Extra = extraL}
end

local function updateEspText(plr, data, char, hum, root, myRoot, col)
	local ui = data.UI
	local level = state.espDetail or "normal"
	local dist = myRoot and (myRoot.Position - root.Position).Magnitude or 0
	if myRoot and dist > (tonumber(state.espDetailRange) or 150) then level = "basic" end

	ui.Box.BackgroundTransparency = state.espBg == false and 1 or 0.45
	ui.Stroke.Transparency = state.espBg == false and 1 or 0.3
	ui.Stroke.Color = col

	-- หลอดเลือด
	local god = hum.MaxHealth == math.huge or hum.Health == math.huge
	local hp = god and 1 or math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
	local hpCol = Color3.fromRGB(255, 60, 70):Lerp(Color3.fromRGB(60, 230, 110), hp)
	ui.Fill.Size = UDim2.new(hp, 0, 1, 0)
	ui.Fill.BackgroundColor3 = god and Color3.fromRGB(255, 210, 60) or hpCol

	-- ป้ายเตือน
	local tags = {}
	if level == "full" then
		espFriendStaff(plr, data)
		if data.friend then table.insert(tags, "<font color=\"#00E68C\">" .. espT("เพื่อน", "Friend") .. "</font>") end
		if data.staff then table.insert(tags, "<font color=\"#FF5A6E\">" .. espT("ทีมงาน?", "Staff?") .. "</font>") end
		if plr.MembershipType == Enum.MembershipType.Premium then table.insert(tags, "<font color=\"#FFD23C\">P</font>") end
		local age = tonumber(plr.AccountAge) or 0
		if age < 30 then table.insert(tags, "<font color=\"#FF8C3C\">" .. espT("บัญชีใหม่", "New acc") .. "</font>") end
		if hum.WalkSpeed > 30 then table.insert(tags, "<font color=\"#FFB43C\">" .. espT("เร็วผิดปกติ", "Fast") .. "</font>") end
	end
	ui.Name.Text = string.format("<font color=\"%s\">%s</font>%s", hex(col), espEsc(plr.DisplayName or plr.Name),
		#tags > 0 and ("  " .. table.concat(tags, " ")) or "")

	-- บรรทัดย่อย: @ชื่อ • ทีม
	if level ~= "basic" then
		local team = plr.Team and espEsc(plr.Team.Name) or espT("ไม่มีทีม", "No team")
		ui.Sub.Text = string.format("@%s  •  %s", espEsc(plr.Name), team)
		ui.Sub.Visible = true
	else
		ui.Sub.Visible = false
	end

	-- บรรทัดข้อมูลหลัก
	local hpText = god and "∞" or string.format("%d/%d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth + 0.5))
	local parts = {}
	if myRoot then table.insert(parts, string.format("%d studs", math.floor(dist))) end
	table.insert(parts, string.format("<font color=\"%s\">%s HP</font>", hex(god and Color3.fromRGB(255, 210, 60) or hpCol), hpText))
	if level ~= "basic" and myRoot then
		local dy = root.Position.Y - myRoot.Position.Y
		if math.abs(dy) >= 3 then
			table.insert(parts, string.format("%s%d", dy > 0 and "↑" or "↓", math.floor(math.abs(dy))))
		end
	end
	ui.Info.Text = table.concat(parts, "  •  ")

	-- บรรทัดเสริม
	if level == "basic" then
		ui.Extra.Visible = false
		return
	end
	local ex = {}
	local tool = char:FindFirstChildOfClass("Tool")
	table.insert(ex, "🗡 " .. (tool and espEsc(tool.Name) or espT("มือเปล่า", "Empty hand")))
	local st = ESP_STATE[hum:GetState()]
	local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
	if st then
		table.insert(ex, espT(st[1], st[2]))
	elseif speed > 1 then
		table.insert(ex, string.format("%s %d", espT("เดิน", "Moving"), math.floor(speed)))
	else
		table.insert(ex, espT("ยืนนิ่ง", "Idle"))
	end
	local lines = {table.concat(ex, "  •  ")}

	if level == "full" then
		local more = {}
		local age = tonumber(plr.AccountAge) or 0
		table.insert(more, string.format("%s %s", espT("อายุบัญชี", "Age"),
			age >= 365 and string.format("%.1f %s", age / 365, espT("ปี", "y")) or string.format("%d %s", age, espT("วัน", "d"))))
		if myRoot then
			local toMe = myRoot.Position - root.Position
			local flat = Vector3.new(toMe.X, 0, toMe.Z)
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if flat.Magnitude > 1 and look.Magnitude > 0.1 and look.Unit:Dot(flat.Unit) > 0.85 then
				table.insert(more, "<font color=\"#FFB43C\">" .. espT("หันมาทางเรา", "Facing you") .. "</font>")
			end
		end
		local ls = plr:FindFirstChild("leaderstats")
		if ls then
			local n = 0
			for _, v in ipairs(ls:GetChildren()) do
				if v:IsA("ValueBase") then
					n = n + 1
					table.insert(more, espEsc(v.Name) .. " " .. espEsc(tostring(v.Value)))
					if n >= 2 then break end
				end
			end
		end
		table.insert(lines, table.concat(more, "  •  "))
	end
	ui.Extra.Text = table.concat(lines, "\n")
	ui.Extra.Visible = true
end

applyESP = function(on)
	removeESP()
	if not on then return end

	state.espFolder = Instance.new("Folder")
	state.espFolder.Name = "Phumipad_ESP_Storage"
	safeParentGui(state.espFolder)

	state._espConn = RunService.RenderStepped:Connect(function()
		if not state.esp then return end
		local myChar = player.Character
		local myRoot = myChar and (myChar:FindFirstChild("HumanoidRootPart") or myChar.PrimaryPart)
		local activePlayers = {}
		local now = os.clock()
		local maxDist = tonumber(state.espMaxDist) or 100000

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				activePlayers[plr] = true
				local char = plr.Character or Workspace:FindFirstChild(plr.Name)
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local root, head = getCharacterParts(char)
				local isAlive = char and char.Parent and hum and (hum.Health > 0) and root and head
				local tooFar = isAlive and myRoot and (myRoot.Position - root.Position).Magnitude > maxDist

				if isAlive and not tooFar then
					local data = state.espCache[plr]
					if not data or not data.Highlight or not data.Highlight.Parent or not data.Billboard or not data.Billboard.Parent then
						if data then cleanESPForPlayer(plr) end
						local hl = Instance.new("Highlight")
						hl.Name = plr.Name .. "_HL"
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.FillTransparency = 0.35
						hl.OutlineTransparency = 0
						hl.Parent = state.espFolder
						local bb, ui = buildEspBillboard(plr)
						data = {Highlight = hl, Billboard = bb, UI = ui, nextText = 0, nextRay = 0}
						state.espCache[plr] = data
					end

					data.Highlight.Adornee = char
					data.Billboard.Adornee = head
					data.Billboard.Enabled = true

					local col = getTeamOrPlayerColor(plr)
					data.Highlight.FillColor = col
					data.Highlight.OutlineColor = col
					-- เช็คว่าโดนบังไหม 10 ครั้ง/วิ (เดิมทุกเฟรม)
					if now >= (data.nextRay or 0) then
						data.nextRay = now + 0.1
						data.Highlight.Enabled = isPlayerOccluded(char, head or root)
					end
					-- ข้อความ 5 ครั้ง/วิ
					if now >= (data.nextText or 0) then
						data.nextText = now + 0.2
						pcall(updateEspText, plr, data, char, hum, root, myRoot, col)
					end
				else
					local data = state.espCache[plr]
					if data then
						if data.Highlight then data.Highlight.Enabled = false end
						if data.Billboard then data.Billboard.Enabled = false end
					end
				end
			end
		end

		for cachedPlr, _ in pairs(state.espCache) do
			if not activePlayers[cachedPlr] then
				cleanESPForPlayer(cachedPlr)
			end
		end
	end)
end
end

-- ================== PLAYER TRACERS (v2.8) ==================
-- ลากเส้นจากตัวละครเราไปยังผู้เล่นอื่นแบบเรียลไทม์ (ใช้ GUI Frame จึงรองรับทุก executor)
local function applyTracers(on)
	if state._tracerConn then state._tracerConn:Disconnect(); state._tracerConn = nil end
	if state._tracerGui then pcall(function() state._tracerGui:Destroy() end); state._tracerGui = nil end
	state._tracerCache = {}
	if not on then return end

	local tg = Instance.new("ScreenGui")
	tg.Name = "Phumipad_Tracers"
	tg.ResetOnSpawn = false
	tg.IgnoreGuiInset = true
	tg.DisplayOrder = 5
	safeParentGui(tg)
	state._tracerGui = tg

	local function getLine(plr)
		local ln = state._tracerCache[plr]
		if ln and ln.Parent then return ln end
		ln = Instance.new("Frame")
		ln.Name = plr.Name .. "_Tracer"
		ln.AnchorPoint = Vector2.new(0.5, 0.5)
		ln.BorderSizePixel = 0
		ln.BackgroundTransparency = 0.15
		ln.Parent = tg
		state._tracerCache[plr] = ln
		return ln
	end

	state._tracerConn = RunService.RenderStepped:Connect(function()
		if not state.tracersEnabled then return end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize
		local center = Vector2.new(vp.X / 2, vp.Y / 2)

		-- จุดเริ่ม: ตัวละครเรา (ถ้าอยู่นอกจอใช้ขอบล่างกลางจอ)
		local myChar = player.Character
		local myRoot = myChar and (myChar:FindFirstChild("HumanoidRootPart") or myChar.PrimaryPart)
		local origin = Vector2.new(vp.X / 2, vp.Y - 4)
		if myRoot then
			local p, onScreen = cam:WorldToViewportPoint(myRoot.Position)
			if onScreen and p.Z > 0 then origin = Vector2.new(p.X, p.Y) end
		end

		local seen = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				local char = plr.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local root = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
				if root and hum and hum.Health > 0 then
					seen[plr] = true
					local ln = getLine(plr)
					local p = cam:WorldToViewportPoint(root.Position)
					local target = Vector2.new(p.X, p.Y)
					if p.Z < 0 then
						-- อยู่ด้านหลังกล้อง: กลับทิศแล้วดันไปที่ขอบจอ
						local dir = center - target
						if dir.Magnitude < 1 then dir = Vector2.new(0, 1) end
						target = center + dir.Unit * math.max(vp.X, vp.Y)
					end
					local delta = target - origin
					local len = delta.Magnitude
					local mid = (origin + target) / 2
					ln.Position = UDim2.new(0, mid.X, 0, mid.Y)
					ln.Size = UDim2.new(0, len, 0, 1.6)
					ln.Rotation = math.deg(math.atan2(delta.Y, delta.X))
					ln.BackgroundColor3 = getTeamOrPlayerColor(plr)
					ln.Visible = true
				end
			end
		end
		for plr, ln in pairs(state._tracerCache) do
			if not seen[plr] then
				if plr.Parent then
					ln.Visible = false
				else
					pcall(function() ln:Destroy() end)
					state._tracerCache[plr] = nil
				end
			end
		end
	end)
end

-- ================== BOT ESP SYSTEM ==================
local botColors = {
	Color3.fromRGB(255, 0, 0), Color3.fromRGB(0, 255, 0), Color3.fromRGB(0, 170, 255),
	Color3.fromRGB(255, 255, 0), Color3.fromRGB(255, 0, 255), Color3.fromRGB(0, 255, 255),
	Color3.fromRGB(255, 128, 0), Color3.fromRGB(128, 0, 255), Color3.fromRGB(255, 80, 150),
	Color3.fromRGB(80, 255, 120), Color3.fromRGB(180, 255, 0), Color3.fromRGB(255, 180, 0),
	Color3.fromRGB(100, 180, 255), Color3.fromRGB(200, 100, 255), Color3.fromRGB(255, 100, 100),
}
local usedBotColors = {}

local function getUniqueBotColor()
	local available = {}
	for i = 1, #botColors do
		if not usedBotColors[i] then table.insert(available, i) end
	end
	if #available == 0 then
		usedBotColors = {}
		for i = 1, #botColors do table.insert(available, i) end
	end
	local index = available[math.random(1, #available)]
	usedBotColors[index] = true
	return botColors[index]
end

local function isPlayerCharacter(model)
	-- v2.7: ใช้ GetPlayerFromCharacter แทนการวนลูปผู้เล่นทุกคน (เร็วกว่ามาก)
	return Players:GetPlayerFromCharacter(model) ~= nil
end

local function isBot(model)
	if not model or not model:IsA("Model") then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	if isPlayerCharacter(model) then return false end
	if not model:FindFirstChild("HumanoidRootPart") and not model:FindFirstChild("Head") and not model:FindFirstChildWhichIsA("BasePart") then
		return false
	end
	return true
end

local function cleanBotESP(bot)
	local data = state.botEspCache[bot]
	if data then
		if data.Highlight then pcall(function() data.Highlight:Destroy() end) end
		if data.Billboard then pcall(function() data.Billboard:Destroy() end) end
		if data.AncestryConn then pcall(function() data.AncestryConn:Disconnect() end) end
		state.botEspCache[bot] = nil
	end
end

local function removeBotESP()
	if state._botEspConn then state._botEspConn:Disconnect(); state._botEspConn = nil end
	if state._botDescConn then state._botDescConn:Disconnect(); state._botDescConn = nil end
	for bot, _ in pairs(state.botEspCache) do cleanBotESP(bot) end
	state.botEspCache = {}
	if state.botEspFolder then pcall(function() state.botEspFolder:Destroy() end); state.botEspFolder = nil end
	usedBotColors = {}
end

local function applyBotESP(on)
	removeBotESP()
	if not on then return end

	state.botEspFolder = Instance.new("Folder")
	state.botEspFolder.Name = "Phumipad_BotESP_Storage"
	safeParentGui(state.botEspFolder)

	local function registerBot(bot)
		if not isBot(bot) then return end
		if state.botEspCache[bot] then return end
		local root, head = getCharacterParts(bot)
		if not root or not head then return end

		local col = getUniqueBotColor()
		local hl = Instance.new("Highlight")
		hl.Name = bot.Name .. "_BotHL"
		hl.Adornee = bot
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.FillColor = col
		hl.OutlineColor = col
		hl.FillTransparency = 0.45
		hl.OutlineTransparency = 0
		hl.Parent = state.botEspFolder

		local bb = Instance.new("BillboardGui")
		bb.Name = bot.Name .. "_BotBB"
		bb.Adornee = head
		bb.Size = UDim2.new(0, 260, 0, 52)
		bb.StudsOffset = Vector3.new(0, 4.4, 0)
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.MaxDistance = 10000
		bb.Parent = state.botEspFolder

		local label = Instance.new("TextLabel")
		label.Name = "BotESPLabel"
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.fromRGB(255, 255, 255)
		label.TextStrokeColor3 = col
		label.TextStrokeTransparency = 0
		label.Font = Enum.Font.GothamBold
		label.TextSize = 15
		label.Text = bot.Name
		label.Parent = bb

		local data = {
			Highlight = hl, Billboard = bb, Label = label,
			Root = root, Head = head, Color = col
		}
		state.botEspCache[bot] = data

		-- v2.7: เก็บ connection ไว้เพื่อ Disconnect ตอนล้าง (กัน memory leak)
		data.AncestryConn = bot.AncestryChanged:Connect(function(_, parent)
			if not parent then cleanBotESP(bot) end
		end)
	end

	-- v2.7: สแกนเฉพาะ Humanoid แล้วเช็ค Model แม่ (เบากว่าการเช็คทุก Descendant)
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("Humanoid") and obj.Parent then
			registerBot(obj.Parent)
		end
	end

	state._botDescConn = Workspace.DescendantAdded:Connect(function(obj)
		if not obj:IsA("Humanoid") then return end
		task.delay(0.15, function()
			if state.botEsp and obj.Parent then registerBot(obj.Parent) end
		end)
	end)

	state._botEspConn = RunService.RenderStepped:Connect(function()
		if not state.botEsp then return end
		local myChar = player.Character
		local myRoot = myChar and (myChar:FindFirstChild("HumanoidRootPart") or myChar.PrimaryPart)

		for bot, data in pairs(state.botEspCache) do
			if not bot or not bot.Parent then
				cleanBotESP(bot)
			else
				local hum = bot:FindFirstChildOfClass("Humanoid")
				local isAlive = hum and (hum.Health > 0)
				if isAlive and data.Root and data.Head then
					data.Highlight.Enabled = true
					data.Billboard.Enabled = true
					local hpPercent = math.clamp(math.floor((hum.Health / math.max(hum.MaxHealth, 1)) * 100), 0, 100)
					if myRoot then
						local dist = math.floor((myRoot.Position - data.Root.Position).Magnitude)
						data.Label.Text = string.format("%s\n[%d studs | %d%% HP]", bot.Name, dist, hpPercent)
					else
						data.Label.Text = string.format("%s [%d%% HP]", bot.Name, hpPercent)
					end
				else
					data.Highlight.Enabled = false
					data.Billboard.Enabled = false
				end
			end
		end
	end)
end

-- ================== FPS / PING MONITOR WIDGET ==================
local fpsHudGui = nil

local function toggleFpsHud(on)
	state.fpsHudEnabled = on
	if fpsHudGui then
		fpsHudGui:Destroy()
		fpsHudGui = nil
	end
	if not on then return end

	local sgHud = Instance.new("ScreenGui")
	sgHud.Name = "Phumipad_FPS_Ping_Monitor"
	sgHud.ResetOnSpawn = false
	safeParentGui(sgHud)
	fpsHudGui = sgHud

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 165, 0, 36)
	frame.Position = UDim2.new(0.5, -82, 0, 10)
	frame.BackgroundColor3 = Color3.fromRGB(14, 17, 26)
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Parent = sgHud
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

	local fStroke = Instance.new("UIStroke")
	fStroke.Color = Color3.fromRGB(0, 210, 255)
	fStroke.Thickness = 1.2
	fStroke.Parent = frame

	makeDraggable(frame, frame)

	local hudText = Instance.new("TextLabel")
	hudText.Size = UDim2.new(1, 0, 1, 0)
	hudText.BackgroundTransparency = 1
	hudText.Text = "FPS: -- | Ping: -- ms"
	hudText.TextColor3 = Color3.fromRGB(240, 245, 255)
	hudText.Font = Enum.Font.GothamBold
	hudText.TextSize = 11
	hudText.Parent = frame

	task.spawn(function()
		local lastTime = os.clock()
		local frameCount = 0
		while state.fpsHudEnabled and fpsHudGui == sgHud do
			frameCount = frameCount + 1
			local currentTime = os.clock()
			if currentTime - lastTime >= 1 then
				local fps = frameCount
				frameCount = 0
				lastTime = currentTime
				local ping = 0
				pcall(function()
					ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
				end)
				hudText.Text = string.format("⚡ FPS: %d  |  📶 %d ms", fps, ping)
			end
			RunService.RenderStepped:Wait()
		end
	end)
end

-- ================== BUILT-IN FLY (v2.7 - แทน Fly GUI ภายนอก) ==================
local function getFlatAxes(camCF)
	local look = camCF.LookVector
	local right = camCF.RightVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	local flatRight = Vector3.new(right.X, 0, right.Z)
	if flatLook.Magnitude < 1e-3 then flatLook = Vector3.new(0, 0, -1) end
	if flatRight.Magnitude < 1e-3 then flatRight = Vector3.new(1, 0, 0) end
	return flatLook.Unit, flatRight.Unit
end

local function getVerticalInput()
	if UserInputService:GetFocusedTextBox() then return 0 end
	local up = 0
	if UserInputService:IsKeyDown(Enum.KeyCode.E) or UserInputService:IsKeyDown(Enum.KeyCode.Space) then up = up + 1 end
	if UserInputService:IsKeyDown(Enum.KeyCode.Q) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then up = up - 1 end
	return up
end

local function applyFly(on)
	if state._flyConn then state._flyConn:Disconnect(); state._flyConn = nil end
	if state._flyBV then pcall(function() state._flyBV:Destroy() end); state._flyBV = nil end
	if state._flyBG then pcall(function() state._flyBG:Destroy() end); state._flyBG = nil end
	if not on then
		if humanoid then pcall(function() humanoid.PlatformStand = false end) end
		return
	end
	if not hrp or not humanoid then return end

	local bv = Instance.new("BodyVelocity")
	bv.Name = "PhumipadFlyBV"
	bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
	bv.Velocity = Vector3.new(0, 0, 0)
	bv.Parent = hrp
	state._flyBV = bv

	local bg = Instance.new("BodyGyro")
	bg.Name = "PhumipadFlyBG"
	bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
	bg.P = 9e4
	bg.CFrame = hrp.CFrame
	bg.Parent = hrp
	state._flyBG = bg

	state._flyConn = RunService.RenderStepped:Connect(function()
		if not state.flyEnabled or not hrp or not hrp.Parent or not humanoid then return end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		humanoid.PlatformStand = true
		local camCF = cam.CFrame
		local flatLook, flatRight = getFlatAxes(camCF)
		local md = humanoid.MoveDirection
		local dir = Vector3.new(0, 0, 0)
		if md.Magnitude > 0 then
			-- เดินหน้าตามทิศกล้อง (รวมก้ม/เงย) จึงบินขึ้นลงบนมือถือได้ด้วยการหมุนกล้อง
			dir = camCF.LookVector * md:Dot(flatLook) + flatRight * md:Dot(flatRight)
		end
		local up = getVerticalInput()
		if humanoid.Jump then up = up + 1 end -- ปุ่มกระโดดบนมือถือ = บินขึ้น
		dir = dir + Vector3.new(0, up, 0)
		if dir.Magnitude > 1 then dir = dir.Unit end
		bv.Velocity = dir * ((tonumber(state.flySpeed) or 2) * 25)
		bg.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flatLook)
	end)
end

-- ================== FREECAM (v2.7) ==================
local fcCF, fcYaw, fcPitch = nil, 0, 0

local function applyFreecam(on)
	if state._freecamConn then state._freecamConn:Disconnect(); state._freecamConn = nil end
	if state._freecamInputConn then state._freecamInputConn:Disconnect(); state._freecamInputConn = nil end
	local cam = Workspace.CurrentCamera
	if not on then
		if hrp then pcall(function() hrp.Anchored = false end) end
		pcall(function() UserInputService.MouseBehavior = Enum.MouseBehavior.Default end)
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			if humanoid then cam.CameraSubject = humanoid end
		end
		return
	end
	if not cam then return end
	if state._spectateConn then state._spectateConn:Disconnect(); state._spectateConn = nil end

	fcCF = cam.CFrame
	local rx, ry = fcCF:ToEulerAnglesYXZ()
	fcPitch, fcYaw = rx, ry
	cam.CameraType = Enum.CameraType.Scriptable
	if hrp then hrp.Anchored = true end

	state._freecamInputConn = UserInputService.InputChanged:Connect(function(input, gpe)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
				fcYaw = fcYaw - input.Delta.X * 0.004
				fcPitch = math.clamp(fcPitch - input.Delta.Y * 0.004, -1.45, 1.45)
			end
		elseif input.UserInputType == Enum.UserInputType.Touch and not gpe then
			-- ลากนิ้วครึ่งขวาของจอเพื่อหมุนกล้อง (ครึ่งซ้ายเป็นจอยเดิน)
			if input.Position.X > cam.ViewportSize.X * 0.4 then
				fcYaw = fcYaw - input.Delta.X * 0.006
				fcPitch = math.clamp(fcPitch - input.Delta.Y * 0.006, -1.45, 1.45)
			end
		end
	end)

	state._freecamConn = RunService.RenderStepped:Connect(function(dt)
		if not state.freecamEnabled then return end
		local c = Workspace.CurrentCamera
		if not c then return end
		c.CameraType = Enum.CameraType.Scriptable
		if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		else
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
		local rot = CFrame.fromEulerAnglesYXZ(fcPitch, fcYaw, 0)
		local flatLook, flatRight = getFlatAxes(rot)
		local md = humanoid and humanoid.MoveDirection or Vector3.new(0, 0, 0)
		local move = rot.LookVector * md:Dot(flatLook) + rot.RightVector * md:Dot(flatRight)
		move = move + Vector3.new(0, getVerticalInput(), 0)
		local speed = (tonumber(state.freecamSpeed) or 1) * 40
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then speed = speed * 3 end
		fcCF = CFrame.new(fcCF.Position + move * speed * dt) * rot
		c.CFrame = fcCF
	end)
end

-- ================== CLICK / TAP TELEPORT (v2.7 รองรับมือถือ) ==================
local tpRayParams = RaycastParams.new()
tpRayParams.FilterType = Enum.RaycastFilterType.Exclude

local function teleportToScreenPoint(x, y, isViewportPoint)
	local cam = Workspace.CurrentCamera
	if not cam or not hrp then return false end
	local ray = isViewportPoint and cam:ViewportPointToRay(x, y) or cam:ScreenPointToRay(x, y)
	tpRayParams.FilterDescendantsInstances = {player.Character}
	local res = Workspace:Raycast(ray.Origin, ray.Direction * 5000, tpRayParams)
	if res then
		local look = hrp.CFrame.LookVector
		local pos = res.Position + Vector3.new(0, 3.2, 0)
		hrp.CFrame = CFrame.lookAt(pos, pos + Vector3.new(look.X, 0, look.Z))
		return true
	end
	return false
end

local function updateTapTpButton()
	if state._tapTpGui then pcall(function() state._tapTpGui:Destroy() end); state._tapTpGui = nil end
	state._tapTpArmed = false
	if not (state.clickTpEnabled and UserInputService.TouchEnabled) then return end

	local g = Instance.new("ScreenGui")
	g.Name = "Phumipad_TapTP"
	g.ResetOnSpawn = false
	safeParentGui(g)
	state._tapTpGui = g

	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 84, 0, 34)
	b.Position = UDim2.new(1, -100, 0.5, -60)
	b.BackgroundColor3 = Color3.fromRGB(14, 22, 38)
	b.BorderSizePixel = 0
	b.Text = "📍 TAP TP"
	b.TextColor3 = Color3.fromRGB(240, 250, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.AutoButtonColor = false
	b.Parent = g
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(0, 210, 255)
	s.Thickness = 1.6
	s.Parent = b

	b.MouseButton1Click:Connect(function()
		state._tapTpArmed = not state._tapTpArmed
		b.Text = state._tapTpArmed and "แตะจุดที่จะไป" or "📍 TAP TP"
		b.BackgroundColor3 = state._tapTpArmed and Color3.fromRGB(0, 150, 95) or Color3.fromRGB(14, 22, 38)
	end)
	state._tapTpButton = b
end

table.insert(globalConns, player.CharacterAdded:Connect(function(char)
	character = char
	humanoid  = char:WaitForChild("Humanoid")
	hrp       = char:WaitForChild("HumanoidRootPart")

	state.baseWalkSpeed = humanoid.WalkSpeed
	state.baseMaxHealth = humanoid.MaxHealth
	state.baseJumpPower = humanoid.JumpPower
	state.baseJumpHeight = humanoid.JumpHeight

	if state.speedEnabled   then humanoid.WalkSpeed = tonumber(state.speedValue) or 16 end
	if state.jumpEnabled    then applyJumpPower(true) end
	if state.gravityEnabled then applyGravity(true) end
	if state.tpWalkEnabled  then applyTPWalk(true) end
	if state.godMode        then applyGodMode(true) end
	if state.noclip         then applyNoclip(true) end
	if state.antiRagdoll    then applyAntiRagdoll(true) end
	if state.fullBright     then applyFullBright(true) end
	if state.fovEnabled     then applyFOV(true) end
	if state.flyEnabled     then applyFly(true) end
	if state.spinBotEnabled then applySpinBot(true) end
	if state.freecamEnabled then
		state.freecamEnabled = false
		applyFreecam(false)
	end
end))

-- =========================================================================
-- ============ v2.9 NEO-GLASS UI ENGINE (THEME • PATTERN • FX) ============
--  ทุกองค์ประกอบผูกกับ "บทบาทสี" (role) จึงเปลี่ยนสี/ความใส/ลวดลายได้แบบสด
-- =========================================================================
UI = {reg = {}, onApply = {}, patternToken = 0, hideToken = 0}
UI.saveDefaultTheme = saveDefaultThemeFile

UI.BASES = {
	Dark     = {bg = {11, 14, 22}, surface = {19, 23, 35}, surface2 = {29, 35, 52}, stroke = {44, 52, 76}},
	Midnight = {bg = {6, 10, 26},  surface = {13, 19, 42}, surface2 = {22, 31, 64}, stroke = {40, 54, 100}},
	AMOLED   = {bg = {0, 0, 0},    surface = {11, 11, 14}, surface2 = {22, 22, 27}, stroke = {44, 44, 52}},
	Violet   = {bg = {15, 9, 26},  surface = {25, 16, 40}, surface2 = {38, 25, 60}, stroke = {66, 46, 102}},
	Forest   = {bg = {6, 15, 13},  surface = {12, 26, 23}, surface2 = {20, 40, 35}, stroke = {38, 68, 60}},
}
UI.BASE_ORDER = {"Dark", "Midnight", "AMOLED", "Violet", "Forest"}
UI.ACCENTS = {
	{0, 200, 255}, {0, 150, 255}, {40, 110, 255}, {125, 95, 255}, {165, 80, 255}, {210, 70, 255},
	{255, 70, 170}, {255, 90, 120}, {255, 65, 85}, {255, 120, 40}, {255, 150, 35}, {255, 190, 30},
	{255, 210, 60}, {200, 230, 40}, {120, 225, 60}, {0, 225, 140}, {0, 220, 190}, {0, 210, 230},
	{120, 200, 255}, {255, 160, 200}, {180, 170, 255}, {230, 236, 248}
}

function UI.rgb(t) return Color3.fromRGB(t[1], t[2], t[3]) end
function UI.base() return UI.BASES[state.themeBase] or UI.BASES.Dark end
function UI.accent()
	local a = state.themeAccent
	if type(a) == "table" and #a == 3 then return Color3.fromRGB(a[1], a[2], a[3]) end
	return Color3.fromRGB(0, 200, 255)
end
function UI.accent2()
	local h, s, v = UI.accent():ToHSV()
	if s < 0.15 then return Color3.fromRGB(140, 150, 175) end
	return Color3.fromHSV((h + 0.12) % 1, math.clamp(s, 0.55, 1), math.max(v, 0.85))
end
function UI.color(role)
	if role == "accent" then return UI.accent() end
	if role == "accent2" then return UI.accent2() end
	if role == "accentSoft" then return UI.accent():Lerp(UI.rgb(UI.base().surface), 0.7) end
	if role == "text" then return Color3.fromRGB(240, 244, 252) end
	if role == "sub" then return Color3.fromRGB(150, 162, 188) end
	local b = UI.base()
	local c = UI.rgb(b[role] or b.surface)
	local tint = tonumber(state.themeTint) or 0
	if tint > 0 and (role == "bg" or role == "surface" or role == "surface2" or role == "stroke") then
		c = c:Lerp(UI.accent(), tint * (role == "stroke" and 0.55 or 0.3))
	end
	return c
end
function UI.trans(kind)
	local t = math.clamp(tonumber(state.uiTransparency) or 0, 0, 0.85)
	if kind == "bg" then return t end
	if kind == "glass" then return math.clamp(t * 0.8, 0, 0.82) end
	if kind == "soft" then return math.clamp(0.45 + t * 0.45, 0, 0.92) end
	return 0
end
function UI.gradSeq()
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, UI.accent()),
		ColorSequenceKeypoint.new(0.5, UI.accent2()),
		ColorSequenceKeypoint.new(1, UI.accent())
	})
end
function UI.applyOne(e)
	local inst, prop, role = e[1], e[2], e[3]
	pcall(function()
		if role == "grad" then
			inst.Color = UI.gradSeq()
		elseif string.sub(role, 1, 2) == "T:" then
			inst[prop] = UI.trans(string.sub(role, 3))
		else
			inst[prop] = UI.color(role)
		end
	end)
end
-- ผูกคุณสมบัติกับบทบาทสี (เรียกหลังตั้ง Parent แล้ว)
function UI.bind(inst, prop, role)
	local e = {inst, prop, role, inst.Parent ~= nil}
	table.insert(UI.reg, e)
	pcall(function() inst:SetAttribute("PPT_" .. prop, true) end)
	UI.applyOne(e)
	return inst
end
function UI.apply(skipPattern)
	local keep = {}
	for _, e in ipairs(UI.reg) do
		local inst = e[1]
		if inst and inst.Parent then
			e[4] = true
			UI.applyOne(e)
			table.insert(keep, e)
		elseif inst and not e[4] then
			table.insert(keep, e)
		end
	end
	UI.reg = keep
	local keepFns = {}
	for _, h in ipairs(UI.onApply) do
		if type(h) == "function" then
			pcall(h)
			table.insert(keepFns, h)
		elseif type(h) == "table" and h.owner then
			if h.owner.Parent then
				h.seen = true
				pcall(h.fn)
				table.insert(keepFns, h)
			elseif not h.seen then
				table.insert(keepFns, h)
			end
		end
	end
	UI.onApply = keepFns
	if not skipPattern and UI.buildPattern then UI.buildPattern() end
end

-- จัดสีให้ส่วนที่สร้างด้วยสีตายตัว (หน้าแท็บต่างๆ) อัตโนมัติ
function UI.classify(c)
	local h, s, v = c:ToHSV()
	if v < 0.3 and s < 0.68 then
		if v < 0.095 then return "bg" elseif v < 0.165 then return "surface" else return "surface2" end
	end
	if h > 0.5 and h < 0.57 and s > 0.75 and v > 0.85 then return "accent" end
	return nil
end
function UI.autoBindOne(obj)
	if obj:GetAttribute("PPNoTheme") then return end
	if UI.patternLayer and (obj == UI.patternLayer or obj:IsDescendantOf(UI.patternLayer)) then return end
	if obj:IsA("GuiObject") and not obj:GetAttribute("PPT_BackgroundColor3") and obj.BackgroundTransparency < 1 then
		local role = UI.classify(obj.BackgroundColor3)
		if role then
			UI.bind(obj, "BackgroundColor3", role)
			if role ~= "accent" and not obj:GetAttribute("PPT_BackgroundTransparency") and obj.BackgroundTransparency < 0.05 then
				UI.bind(obj, "BackgroundTransparency", "T:glass")
			end
		end
	end
	if (obj:IsA("TextLabel") or obj:IsA("TextBox") or obj:IsA("TextButton")) and not obj:GetAttribute("PPT_TextColor3") then
		if UI.classify(obj.TextColor3) == "accent" then UI.bind(obj, "TextColor3", "accent") end
	end
	if obj:IsA("UIStroke") and not obj:GetAttribute("PPT_Color") then
		local role = UI.classify(obj.Color)
		if role == "accent" then
			UI.bind(obj, "Color", "accent")
		elseif role then
			UI.bind(obj, "Color", "stroke")
		end
	end
end
function UI.autoBind(root)
	pcall(UI.autoBindOne, root)
	for _, d in ipairs(root:GetDescendants()) do pcall(UI.autoBindOne, d) end
end

-- เอฟเฟกต์ระลอกน้ำเมื่อแตะ
function UI.ripple(holder, input)
	pcall(function()
		local s = math.max(UI.mainScale and UI.mainScale.Scale or 1, 0.1)
		local rel = (Vector2.new(input.Position.X, input.Position.Y) - holder.AbsolutePosition) / s
		local size = math.max(holder.AbsoluteSize.X, holder.AbsoluteSize.Y) / s * 2.2
		local c = Instance.new("Frame")
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Position = UDim2.new(0, rel.X, 0, rel.Y)
		c.Size = UDim2.new(0, 0, 0, 0)
		c.BackgroundColor3 = UI.accent()
		c.BackgroundTransparency = 0.72
		c.BorderSizePixel = 0
		c.ZIndex = holder.ZIndex + 1
		c:SetAttribute("PPNoTheme", true)
		c.Parent = holder
		Instance.new("UICorner", c).CornerRadius = UDim.new(1, 0)
		TweenService:Create(c, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{Size = UDim2.new(0, size, 0, size), BackgroundTransparency = 1}):Play()
		task.delay(0.5, function() pcall(function() c:Destroy() end) end)
	end)
end

function UI.corner(inst, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = (r == "full") and UDim.new(1, 0) or UDim.new(0, r or 10)
	c.Parent = inst
	return c
end
function UI.stroke(inst, role, thick, trans)
	local s = Instance.new("UIStroke")
	s.Thickness = thick or 1
	s.Transparency = trans or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	UI.bind(s, "Color", role or "stroke")
	return s
end

-- =========================================================================
-- ============ NEO-GLASS MAIN PANEL =======================================
-- =========================================================================
local sg = Instance.new("ScreenGui")
sg.Name = "PhumipadToolboxMinimalGui"
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
safeParentGui(sg)

local f = Instance.new("Frame")
f.Name = "MainFrame"
f.Size = UDim2.new(0, 330, 0, 380)
f.Position = UDim2.new(0.04, 0, 0.45, -190)
f.BorderSizePixel = 0
f.Active = true
f.ClipsDescendants = true
f.Parent = sg
UI.bind(f, "BackgroundColor3", "bg")
UI.bind(f, "BackgroundTransparency", "T:bg")
UI.corner(f, 18)

local mainUIScale = Instance.new("UIScale")
mainUIScale.Scale = math.clamp(tonumber(state.uiScale) or 1, 0.6, 1.6)
mainUIScale.Parent = f
UI.mainScale = mainUIScale

-- ขอบเรืองแสงไล่สี (หมุนได้)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 255, 255)
stroke.Thickness = 1.6
stroke.Transparency = 0.1
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = f
UI.borderGrad = Instance.new("UIGradient")
UI.borderGrad.Parent = stroke
UI.bind(UI.borderGrad, "Color", "grad")

-- ไล่เฉดพื้นหลังเบาๆ ให้มีมิติ
do
	local sheen = Instance.new("Frame")
	sheen.Name = "Sheen"
	sheen.Size = UDim2.new(1, 0, 0, 160)
	sheen.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	sheen.BorderSizePixel = 0
	sheen.ZIndex = 0
	sheen.Parent = f
	UI.corner(sheen, 18)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.82),
		NumberSequenceKeypoint.new(1, 1)
	})
	g.Parent = sheen
	UI.bind(g, "Color", "grad")
end

-- ================== BACKGROUND PATTERN ENGINE (v3.0 - 20 แบบ, เคลื่อนไหวได้ 15 แบบ) ==================
-- แต่ละ pattern สร้างชิ้นส่วนในเลเยอร์ แล้วคืนฟังก์ชัน update(t, dt) สำหรับขยับทุกเฟรม (ถ้ามี)
UI.PATTERNS = {
	"None", "Grid", "Dots", "Diagonal",
	"Aurora", "Nebula", "Stars", "Snow", "Bubbles", "Fireflies",
	"Matrix", "Waves", "Rings", "Scanline", "Grid Flow", "Meteor",
	"Equalizer", "Orbit", "Sakura", "Rainbow"
}
UI.ANIMATED_PATTERNS = {
	Aurora = true, Nebula = true, Stars = true, Snow = true, Bubbles = true, Fireflies = true,
	Matrix = true, Waves = true, Rings = true, Scanline = true, ["Grid Flow"] = true, Meteor = true,
	Equalizer = true, Orbit = true, Sakura = true, Rainbow = true
}

function UI.pDot(layer, size, color, transp)
	local d = Instance.new("Frame")
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Size = UDim2.new(0, size, 0, size)
	d.BackgroundColor3 = color
	d.BackgroundTransparency = transp
	d.BorderSizePixel = 0
	d.Parent = layer
	UI.corner(d, "full")
	return d
end
function UI.pLine(layer, size, pos, color, transp)
	local l = Instance.new("Frame")
	l.Size = size
	l.Position = pos
	l.BackgroundColor3 = color
	l.BackgroundTransparency = transp
	l.BorderSizePixel = 0
	l.Parent = layer
	return l
end
function UI.pSoftGrad(inst, mid)
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, mid or 0.6),
		NumberSequenceKeypoint.new(1, 1)
	})
	g.Parent = inst
	return g
end
function UI.pBlobs(layer, cols, size, trans)
	local blobs = {}
	for i, col in ipairs(cols) do
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = size
		b.BackgroundColor3 = col
		b.BorderSizePixel = 0
		b.Parent = layer
		UI.corner(b, "full")
		blobs[i] = {b, UI.pSoftGrad(b, trans)}
	end
	return blobs
end

UI.PATTERN_FX = {
	Grid = function(layer, acc)
		for i = 0, 34 do UI.pLine(layer, UDim2.new(0, 1, 1, 0), UDim2.new(0, i * 22, 0, 0), acc, 0.9) end
		for j = 0, 42 do UI.pLine(layer, UDim2.new(1, 0, 0, 1), UDim2.new(0, 0, 0, j * 22), acc, 0.9) end
	end,
	Dots = function(layer, acc)
		local rows = {}
		for r = 1, 70 do rows[r] = ((r % 2 == 0) and "   " or "") .. string.rep("•     ", 30) end
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(0, 1000, 0, 1400)
		t.Position = UDim2.new(0, -6, 0, -4)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.Code
		t.TextSize = 9
		t.LineHeight = 1.9
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.TextColor3 = acc
		t.TextTransparency = 0.72
		t.Text = table.concat(rows, "\n")
		t.Parent = layer
	end,
	Diagonal = function(layer, acc)
		for i = -30, 40 do
			local l = UI.pLine(layer, UDim2.new(0, 1, 0, 2200), UDim2.new(0, i * 18, 0.5, 0), acc, 0.9)
			l.AnchorPoint = Vector2.new(0.5, 0.5)
			l.Rotation = 35
		end
	end,
	Aurora = function(layer, acc, acc2)
		local blobs = UI.pBlobs(layer, {acc, acc2}, UDim2.new(1.3, 0, 0.75, 0), 0.72)
		return function(t)
			blobs[1][1].Position = UDim2.new(0.3 + math.sin(t * 0.5) * 0.2, 0, 0.25 + math.cos(t * 0.4) * 0.15, 0)
			blobs[2][1].Position = UDim2.new(0.7 + math.cos(t * 0.45) * 0.2, 0, 0.75 + math.sin(t * 0.35) * 0.15, 0)
			blobs[1][2].Rotation = (t * 20) % 360
			blobs[2][2].Rotation = (-t * 16) % 360
		end
	end,
	Nebula = function(layer, acc, acc2)
		local h = acc:ToHSV()
		local c3 = Color3.fromHSV((h + 0.5) % 1, 0.6, 1)
		local blobs = UI.pBlobs(layer, {acc, acc2, c3}, UDim2.new(1.1, 0, 0.6, 0), 0.78)
		return function(t)
			for i, b in ipairs(blobs) do
				local k = i * 2.1
				b[1].Position = UDim2.new(0.5 + math.sin(t * 0.22 + k) * 0.35, 0, 0.5 + math.cos(t * 0.18 + k) * 0.35, 0)
				b[1].Rotation = (t * 8 * (i % 2 == 0 and -1 or 1)) % 360
				b[2].Rotation = (t * 25 + k * 40) % 360
			end
		end
	end,
	Stars = function(layer, acc, _, rnd)
		for _ = 1, 46 do
			local d = UI.pDot(layer, rnd:NextInteger(2, 4), (rnd:NextNumber() > 0.5) and acc or Color3.fromRGB(255, 255, 255), rnd:NextNumber(0.3, 0.7))
			d.Position = UDim2.new(rnd:NextNumber(), 0, rnd:NextNumber(), 0)
			TweenService:Create(d, TweenInfo.new(rnd:NextNumber(0.8, 2.4), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{BackgroundTransparency = 0.95}):Play()
		end
	end,
	Snow = function(layer, _, _, rnd)
		local flakes = {}
		for i = 1, 40 do
			local d = UI.pDot(layer, rnd:NextInteger(2, 5), Color3.fromRGB(255, 255, 255), rnd:NextNumber(0.2, 0.6))
			flakes[i] = {d = d, x = rnd:NextNumber(), y = rnd:NextNumber(), sp = rnd:NextNumber(0.04, 0.12), ph = rnd:NextNumber(0, 6)}
		end
		return function(t, dt)
			for _, fl in ipairs(flakes) do
				fl.y = fl.y + fl.sp * dt
				if fl.y > 1.05 then fl.y = -0.05; fl.x = rnd:NextNumber() end
				fl.d.Position = UDim2.new(fl.x + math.sin(t * 1.2 + fl.ph) * 0.03, 0, fl.y, 0)
			end
		end
	end,
	Bubbles = function(layer, acc, acc2, rnd)
		local bubs = {}
		for i = 1, 18 do
			local sz = rnd:NextInteger(8, 26)
			local b = UI.pDot(layer, sz, (i % 2 == 0) and acc or acc2, 0.88)
			local s = Instance.new("UIStroke")
			s.Color = (i % 2 == 0) and acc or acc2
			s.Transparency = 0.35
			s.Thickness = 1.2
			s.Parent = b
			bubs[i] = {b = b, x = rnd:NextNumber(), y = rnd:NextNumber(0, 1.2), sp = rnd:NextNumber(0.05, 0.14), ph = rnd:NextNumber(0, 6)}
		end
		return function(t, dt)
			for _, bb in ipairs(bubs) do
				bb.y = bb.y - bb.sp * dt
				if bb.y < -0.08 then bb.y = 1.08; bb.x = rnd:NextNumber() end
				bb.b.Position = UDim2.new(bb.x + math.sin(t * 1.5 + bb.ph) * 0.025, 0, bb.y, 0)
			end
		end
	end,
	Fireflies = function(layer, acc, acc2, rnd)
		local flies = {}
		for i = 1, 24 do
			local d = UI.pDot(layer, rnd:NextInteger(3, 6), (i % 3 == 0) and acc2 or acc, 0.3)
			flies[i] = {d = d, x = rnd:NextNumber(), y = rnd:NextNumber(), a = rnd:NextNumber(0, 6.28), ph = rnd:NextNumber(0, 6)}
		end
		return function(t, dt)
			for _, fl in ipairs(flies) do
				fl.a = fl.a + (math.noise(fl.ph, t * 0.4) * 3) * dt
				fl.x = (fl.x + math.cos(fl.a) * 0.05 * dt) % 1
				fl.y = (fl.y + math.sin(fl.a) * 0.05 * dt) % 1
				fl.d.Position = UDim2.new(fl.x, 0, fl.y, 0)
				fl.d.BackgroundTransparency = 0.25 + (math.sin(t * 2.5 + fl.ph) + 1) * 0.33
			end
		end
	end,
	Matrix = function(layer, acc, _, rnd)
		local function col()
			local out = {}
			for i = 1, 22 do
				local k = rnd:NextInteger(1, 16)
				out[i] = string.sub("01010110<>/*#$+=", k, k)
			end
			return table.concat(out, "\n")
		end
		local cols = {}
		for i = 1, 16 do
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.new(0, 12, 0, 380)
			tl.AnchorPoint = Vector2.new(0.5, 0)
			tl.BackgroundTransparency = 1
			tl.Font = Enum.Font.Code
			tl.TextSize = 12
			tl.TextColor3 = acc
			tl.TextTransparency = rnd:NextNumber(0.45, 0.75)
			tl.TextYAlignment = Enum.TextYAlignment.Top
			tl.Text = col()
			tl.Parent = layer
			local g = Instance.new("UIGradient")
			g.Rotation = 90
			g.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
			g.Parent = tl
			cols[i] = {tl = tl, x = (i - 0.5) / 16, y = rnd:NextNumber(-1.2, 1), sp = rnd:NextNumber(0.15, 0.4)}
		end
		return function(_, dt)
			for _, c in ipairs(cols) do
				c.y = c.y + c.sp * dt
				if c.y > 1.05 then c.y = -1.1; c.tl.Text = col() end
				c.tl.Position = UDim2.new(c.x, 0, c.y, 0)
			end
		end
	end,
	Waves = function(layer, acc, acc2)
		local lines = {}
		for i = 1, 8 do
			local l = UI.pLine(layer, UDim2.new(1.3, 0, 0, 2), UDim2.new(-0.15, 0, i / 9, 0), (i % 2 == 0) and acc or acc2, 0.35)
			l.AnchorPoint = Vector2.new(0, 0.5)
			local g = UI.pSoftGrad(l, 0)
			lines[i] = {l = l, g = g, base = i / 9}
		end
		return function(t)
			for i, w in ipairs(lines) do
				w.l.Position = UDim2.new(-0.15, 0, w.base + math.sin(t * 1.1 + i * 0.7) * 0.03, 0)
				w.l.Rotation = math.sin(t * 0.7 + i) * 3
				w.g.Offset = Vector2.new(math.sin(t * 0.6 + i) * 0.3, 0)
			end
		end
	end,
	Rings = function(layer, acc, acc2)
		local rings = {}
		for i = 1, 5 do
			local r = Instance.new("Frame")
			r.AnchorPoint = Vector2.new(0.5, 0.5)
			r.Position = UDim2.new(0.5, 0, 0.45, 0)
			r.BackgroundTransparency = 1
			r.Parent = layer
			UI.corner(r, "full")
			local ar = Instance.new("UIAspectRatioConstraint")
			ar.AspectRatio = 1
			ar.DominantAxis = Enum.DominantAxis.Width
			ar.Parent = r
			local s = Instance.new("UIStroke")
			s.Color = (i % 2 == 0) and acc2 or acc
			s.Thickness = 1.6
			s.Parent = r
			rings[i] = {r = r, s = s}
		end
		return function(t)
			for i, rg in ipairs(rings) do
				local p = (t * 0.22 + i / #rings) % 1
				rg.r.Size = UDim2.new(p * 1.7, 0, p * 1.7, 0)
				rg.s.Transparency = 0.25 + p * 0.75
			end
		end
	end,
	Scanline = function(layer, acc)
		for j = 0, 90 do UI.pLine(layer, UDim2.new(1, 0, 0, 1), UDim2.new(0, 0, 0, j * 9), acc, 0.94) end
		local band = UI.pLine(layer, UDim2.new(1, 0, 0, 60), UDim2.new(0, 0, 0, 0), acc, 0.55)
		band.AnchorPoint = Vector2.new(0, 0.5)
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.85, 0.4), NumberSequenceKeypoint.new(1, 1)
		})
		g.Parent = band
		return function(t)
			band.Position = UDim2.new(0, 0, (t * 0.22) % 1.3 - 0.15, 0)
		end
	end,
	["Grid Flow"] = function(layer, acc)
		local holder = Instance.new("Frame")
		holder.Size = UDim2.new(1, 44, 1, 44)
		holder.BackgroundTransparency = 1
		holder.Parent = layer
		for i = 0, 36 do UI.pLine(holder, UDim2.new(0, 1, 1, 0), UDim2.new(0, i * 22, 0, 0), acc, 0.88) end
		for j = 0, 44 do UI.pLine(holder, UDim2.new(1, 0, 0, 1), UDim2.new(0, 0, 0, j * 22), acc, 0.88) end
		local glow = UI.pDot(layer, 220, acc, 0.85)
		UI.pSoftGrad(glow, 0.7)
		return function(t)
			local o = (t * 14) % 22
			holder.Position = UDim2.new(0, -o, 0, -o)
			glow.Position = UDim2.new(0.5 + math.sin(t * 0.5) * 0.35, 0, 0.5 + math.cos(t * 0.4) * 0.35, 0)
		end
	end,
	Meteor = function(layer, acc, _, rnd)
		local ms = {}
		for i = 1, 7 do
			local m = UI.pLine(layer, UDim2.new(0, rnd:NextInteger(50, 110), 0, 2), UDim2.new(0, 0, 0, 0), (i % 2 == 0) and acc or Color3.fromRGB(255, 255, 255), 0)
			m.AnchorPoint = Vector2.new(1, 0.5)
			m.Rotation = 35
			UI.corner(m, "full")
			local g = Instance.new("UIGradient")
			g.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1)})
			g.Parent = m
			ms[i] = {m = m, x = rnd:NextNumber(-0.5, 1), y = rnd:NextNumber(-0.6, 0.6), sp = rnd:NextNumber(0.35, 0.7)}
		end
		local dir = Vector2.new(math.cos(math.rad(35)), math.sin(math.rad(35)))
		for _ = 1, 25 do
			local d = UI.pDot(layer, 2, Color3.fromRGB(255, 255, 255), rnd:NextNumber(0.4, 0.8))
			d.Position = UDim2.new(rnd:NextNumber(), 0, rnd:NextNumber(), 0)
		end
		return function(_, dt)
			for _, m in ipairs(ms) do
				m.x = m.x + dir.X * m.sp * dt
				m.y = m.y + dir.Y * m.sp * dt * 0.6
				if m.x > 1.3 or m.y > 1.3 then
					m.x = rnd:NextNumber(-0.6, 0.6); m.y = rnd:NextNumber(-0.7, -0.1); m.sp = rnd:NextNumber(0.35, 0.7)
				end
				m.m.Position = UDim2.new(m.x, 0, m.y, 0)
			end
		end
	end,
	Equalizer = function(layer, acc, acc2)
		local bars = {}
		local n = 18
		for i = 1, n do
			local b = UI.pLine(layer, UDim2.new(1 / n, -4, 0.1, 0), UDim2.new((i - 1) / n, 2, 1, 0), Color3.fromRGB(255, 255, 255), 0.55)
			b.AnchorPoint = Vector2.new(0, 1)
			UI.corner(b, 4)
			local g = Instance.new("UIGradient")
			g.Rotation = -90
			g.Color = ColorSequence.new(acc, acc2)
			g.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1)})
			g.Parent = b
			bars[i] = b
		end
		return function(t)
			for i, b in ipairs(bars) do
				local h = 0.06 + math.abs(math.noise(t * 1.6, i * 0.35)) * 0.55 + (math.sin(t * 3 + i * 0.5) + 1) * 0.04
				b.Size = UDim2.new(1 / n, -4, h, 0)
			end
		end
	end,
	Orbit = function(layer, acc, acc2)
		local orbits = {}
		for i = 1, 3 do
			local r = Instance.new("Frame")
			r.AnchorPoint = Vector2.new(0.5, 0.5)
			r.Position = UDim2.new(0.5, 0, 0.42, 0)
			r.Size = UDim2.new(0, 70 * i, 0, 70 * i)
			r.BackgroundTransparency = 1
			r.Parent = layer
			UI.corner(r, "full")
			local s = Instance.new("UIStroke")
			s.Color = acc
			s.Transparency = 0.8
			s.Parent = r
			local dot = UI.pDot(layer, 7 - i, (i % 2 == 0) and acc2 or acc, 0.1)
			orbits[i] = {dot = dot, rad = 35 * i, sp = 1.4 / i, ph = i * 2}
		end
		local core = UI.pDot(layer, 14, acc, 0.3)
		core.Position = UDim2.new(0.5, 0, 0.42, 0)
		return function(t)
			for _, o in ipairs(orbits) do
				local a = t * o.sp + o.ph
				o.dot.Position = UDim2.new(0.5, math.cos(a) * o.rad, 0.42, math.sin(a) * o.rad)
			end
			core.BackgroundTransparency = 0.3 + (math.sin(t * 2) + 1) * 0.2
		end
	end,
	Sakura = function(layer, _, _, rnd)
		local petals = {}
		for i = 1, 16 do
			local p = Instance.new("TextLabel")
			p.AnchorPoint = Vector2.new(0.5, 0.5)
			p.Size = UDim2.new(0, 22, 0, 22)
			p.BackgroundTransparency = 1
			p.Text = (i % 4 == 0) and "🌸" or "❀"
			p.TextColor3 = Color3.fromRGB(255, 170, 205)
			p.TextTransparency = 0.25
			p.TextSize = rnd:NextInteger(12, 20)
			p.Parent = layer
			petals[i] = {p = p, x = rnd:NextNumber(), y = rnd:NextNumber(), sp = rnd:NextNumber(0.05, 0.12), ph = rnd:NextNumber(0, 6), rs = rnd:NextNumber(-90, 90)}
		end
		return function(t, dt)
			for _, pt in ipairs(petals) do
				pt.y = pt.y + pt.sp * dt
				pt.x = pt.x + 0.02 * dt
				if pt.y > 1.08 then pt.y = -0.08; pt.x = rnd:NextNumber() end
				pt.p.Position = UDim2.new((pt.x + math.sin(t + pt.ph) * 0.04) % 1, 0, pt.y, 0)
				pt.p.Rotation = (t * pt.rs) % 360
			end
		end
	end,
	Rainbow = function(layer)
		local w = UI.pLine(layer, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), Color3.fromRGB(255, 255, 255), 0)
		local kps = {}
		for i = 0, 6 do table.insert(kps, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6) % 1, 0.75, 1))) end
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(kps)
		g.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.86), NumberSequenceKeypoint.new(1, 0.86)})
		g.Rotation = 30
		g.Parent = w
		return function(t)
			g.Rotation = (30 + t * 15) % 360
			g.Offset = Vector2.new(math.sin(t * 0.4) * 0.3, 0)
		end
	end,
}

function UI.buildPattern()
	if UI.patternLayer then pcall(function() UI.patternLayer:Destroy() end) end
	UI.patternToken = UI.patternToken + 1
	local token = UI.patternToken
	local layer = Instance.new("Frame")
	layer.Name = "PatternLayer"
	layer.Size = UDim2.new(1, -14, 1, -14)
	layer.Position = UDim2.new(0, 7, 0, 7)
	layer.BackgroundTransparency = 1
	layer.ClipsDescendants = true
	layer.ZIndex = 0
	layer:SetAttribute("PPNoTheme", true)
	layer.Parent = f
	UI.patternLayer = layer

	local fx = UI.PATTERN_FX[state.uiPattern]
	if not fx then return end
	local ok, update = pcall(fx, layer, UI.accent(), UI.accent2(), Random.new(7))
	if not ok then
		warn("[Phumipad Pattern]: " .. tostring(update))
		return
	end
	if type(update) == "function" then
		task.spawn(function()
			local t0 = os.clock()
			local last = t0
			while scriptAlive and token == UI.patternToken and layer.Parent do
				local now = os.clock()
				local dt = math.min(now - last, 0.1)
				last = now
				if f.Visible and not state.isFolded then
					pcall(update, now - t0, dt)
				end
				task.wait(0.033)
			end
		end)
	end
end

-- ================== FLOATING DOCK BUTTON (ธีมตามสีที่เลือก) ==================
local openBtn = Instance.new("TextButton")
openBtn.Name = "HighTechFloatingDock"
openBtn.Size = UDim2.new(0, 158, 0, 46)
openBtn.Position = UDim2.new(0, 18, 0, 55)
openBtn.BackgroundColor3 = Color3.fromRGB(10, 13, 22)
openBtn.BorderSizePixel = 0
openBtn.Text = ""
openBtn.Visible = false
openBtn.Active = true
openBtn.AutoButtonColor = false
openBtn.ZIndex = 250
openBtn.Parent = sg
UI.corner(openBtn, "full")
UI.bind(openBtn, "BackgroundColor3", "bg")

do
	local glow = Instance.new("UIStroke")
	glow.Thickness = 2
	glow.Color = Color3.fromRGB(255, 255, 255)
	glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	glow.Parent = openBtn
	local glowGrad = Instance.new("UIGradient")
	glowGrad.Parent = glow
	UI.bind(glowGrad, "Color", "grad")

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	fill.BorderSizePixel = 0
	fill.ZIndex = 250
	fill.Parent = openBtn
	UI.corner(fill, "full")
	local fillGrad = Instance.new("UIGradient")
	fillGrad.Rotation = 90
	fillGrad.Parent = fill
	local function paintFill()
		fillGrad.Color = ColorSequence.new(UI.color("surface2"), UI.color("bg"))
	end
	paintFill()
	table.insert(UI.onApply, paintFill)

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 34, 0, 34)
	badge.Position = UDim2.new(0, 6, 0.5, -17)
	badge.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	badge.BorderSizePixel = 0
	badge.ZIndex = 251
	badge.Parent = openBtn
	UI.corner(badge, "full")
	local badgeGrad = Instance.new("UIGradient")
	badgeGrad.Rotation = 45
	badgeGrad.Parent = badge
	UI.bind(badgeGrad, "Color", "grad")

	local badgeTxt = Instance.new("TextLabel")
	badgeTxt.Size = UDim2.new(1, 0, 1, 0)
	badgeTxt.BackgroundTransparency = 1
	badgeTxt.Text = "P"
	badgeTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
	badgeTxt.TextStrokeTransparency = 0.6
	badgeTxt.Font = Enum.Font.GothamBlack
	badgeTxt.TextSize = 18
	badgeTxt.ZIndex = 252
	badgeTxt.Parent = badge

	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, 10, 0, 10)
	dot.Position = UDim2.new(1, -9, 1, -9)
	dot.BackgroundColor3 = Color3.fromRGB(0, 255, 140)
	dot.BorderSizePixel = 0
	dot.ZIndex = 253
	dot.Parent = badge
	UI.corner(dot, "full")
	local dotStroke = Instance.new("UIStroke")
	dotStroke.Thickness = 2
	dotStroke.Parent = dot
	UI.bind(dotStroke, "Color", "bg")
	TweenService:Create(dot, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{BackgroundTransparency = 0.65}):Play()

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -54, 0, 18)
	nameLbl.Position = UDim2.new(0, 48, 0, 6)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = "PHUMIPAD"
	nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLbl.Font = Enum.Font.GothamBlack
	nameLbl.TextSize = 14
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.ZIndex = 252
	nameLbl.Parent = openBtn

	local subLbl = Instance.new("TextLabel")
	subLbl.Size = UDim2.new(1, -54, 0, 14)
	subLbl.Position = UDim2.new(0, 48, 0, 24)
	subLbl.BackgroundTransparency = 1
	subLbl.Text = "แตะเพื่อเปิดเมนู"
	subLbl.Font = Enum.Font.GothamMedium
	subLbl.TextSize = 11
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.ZIndex = 252
	subLbl.Parent = openBtn
	UI.bind(subLbl, "TextColor3", "accent")

	local pressScale = Instance.new("UIScale")
	pressScale.Parent = openBtn
	openBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			TweenService:Create(pressScale, TweenInfo.new(0.08), {Scale = 0.93}):Play()
		end
	end)
	openBtn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			TweenService:Create(pressScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		end
	end)

	-- หมุนขอบเรืองแสงของปุ่มลอย + ขอบหน้าต่างหลัก
	task.spawn(function()
		while scriptAlive and openBtn.Parent do
			if openBtn.Visible then
				glowGrad.Rotation = (glowGrad.Rotation + 3) % 360
			end
			if f.Visible and state.themeAnimBorder then
				UI.borderGrad.Rotation = (UI.borderGrad.Rotation + 2) % 360
			end
			-- v3.1: สีรุ้งวิ่ง (เปลี่ยนสีหลักเรื่อยๆ)
			if state.themeRainbow and f.Visible then
				UI._rainbowH = ((UI._rainbowH or 0) + 0.0025) % 1
				UI._rainbowAcc = (UI._rainbowAcc or 0) + 1
				if UI._rainbowAcc >= 4 then
					UI._rainbowAcc = 0
					local c = Color3.fromHSV(UI._rainbowH, 0.78, 1)
					state.themeAccent = {math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)}
					pcall(UI.apply, true)
				end
			end
			if UI.windowGrads and #UI.windowGrads > 0 then
				local alive = {}
				for _, g in ipairs(UI.windowGrads) do
					if g.Parent and g.Parent.Parent then
						if state.themeAnimBorder then g.Rotation = (g.Rotation + 2) % 360 end
						table.insert(alive, g)
					end
				end
				UI.windowGrads = alive
			end
			task.wait(0.03)
		end
	end)
end

-- เปิด/ปิดหน้าต่างพร้อมแอนิเมชันเด้ง
function UI.showPanel()
	UI.hideToken = UI.hideToken + 1
	local s = math.clamp(tonumber(state.uiScale) or 1, 0.6, 1.6)
	openBtn.Visible = false
	f.Visible = true
	mainUIScale.Scale = s * 0.8
	f.Position = f.Position
	TweenService:Create(mainUIScale, TweenInfo.new(0.42, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Scale = s}):Play()
end
function UI.hidePanel()
	UI.hideToken = UI.hideToken + 1
	local token = UI.hideToken
	local s = math.clamp(tonumber(state.uiScale) or 1, 0.6, 1.6)
	TweenService:Create(mainUIScale, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {Scale = s * 0.8}):Play()
	task.delay(0.2, function()
		if token ~= UI.hideToken then return end
		f.Visible = false
		mainUIScale.Scale = s
		openBtn.Visible = true
	end)
end
function UI.togglePanel()
	if f.Visible then UI.hidePanel() else UI.showPanel() end
end

-- v3.5: ปุ่มลอยดูดติดขอบจอ (เหมือน AssistiveTouch)
function UI.snapDock(animate)
	local W, H = sg.AbsoluteSize.X, sg.AbsoluteSize.Y
	if W < 50 or H < 50 then return end
	local w, h = openBtn.AbsoluteSize.X, openBtn.AbsoluteSize.Y
	local pos = openBtn.Position
	local x = pos.X.Scale * W + pos.X.Offset
	local y = pos.Y.Scale * H + pos.Y.Offset
	local m = 8
	local nx = (x + w / 2 < W / 2) and m or (W - w - m)
	local ny = math.clamp(y, m, math.max(m, H - h - m))
	local target = UDim2.new(0, nx, 0, ny)
	if animate then
		TweenService:Create(openBtn, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = target}):Play()
	else
		openBtn.Position = target
	end
end
table.insert(globalConns, sg:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	task.defer(UI.snapDock, false)
end))
table.insert(globalConns, openBtn:GetPropertyChangedSignal("Visible"):Connect(function()
	if openBtn.Visible then task.defer(UI.snapDock, false) end
end))

do
	local dragging, dragStart, startPos, hasMoved = false, nil, nil, false
	local DRAG_THRESHOLD = 6
	openBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			hasMoved = false
			dragStart = input.Position
			startPos = openBtn.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	openBtn.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			if delta.Magnitude > DRAG_THRESHOLD then
				hasMoved = true
			end
			if hasMoved then
				openBtn.Position = UDim2.new(
					startPos.X.Scale, startPos.X.Offset + delta.X,
					startPos.Y.Scale, startPos.Y.Offset + delta.Y
				)
				clampGuiToScreen(openBtn, 6)
			end
		end
	end)
	openBtn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if not hasMoved then
				UI.showPanel()
			else
				UI.snapDock(true) -- v3.5: ดูดติดขอบซ้าย/ขวาที่ใกล้ที่สุด
			end
			dragging = false
			hasMoved = false
		end
	end)
end

-- ================== HEADER ==================
local bar = Instance.new("Frame")
bar.Name = "TopBar"
bar.Size = UDim2.new(1, 0, 0, 54)
bar.BackgroundTransparency = 1
bar.BorderSizePixel = 0
bar.Active = true
bar.Parent = f

local title, subTitle
do
	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 32, 0, 32)
	badge.Position = UDim2.new(0, 12, 0.5, -16)
	badge.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	badge.BorderSizePixel = 0
	badge.Parent = bar
	UI.corner(badge, 10)
	local bg = Instance.new("UIGradient")
	bg.Rotation = 45
	bg.Parent = badge
	UI.bind(bg, "Color", "grad")
	local bt = Instance.new("TextLabel")
	bt.Size = UDim2.new(1, 0, 1, 0)
	bt.BackgroundTransparency = 1
	bt.Text = "P"
	bt.TextColor3 = Color3.fromRGB(255, 255, 255)
	bt.TextStrokeTransparency = 0.6
	bt.Font = Enum.Font.GothamBlack
	bt.TextSize = 17
	bt.Parent = badge

	title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -160, 0, 18)
	title.Position = UDim2.new(0, 52, 0, 10)
	title.BackgroundTransparency = 1
	title.Text = "PHUMIPAD PRO"
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 14
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = bar
	-- ตัวอักษรไล่สีเงาวิ่ง (shimmer)
	local tg = Instance.new("UIGradient")
	tg.Parent = title
	local function paintTitle()
		local a = UI.accent()
		tg.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.5, a),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255))
		})
	end
	paintTitle()
	table.insert(UI.onApply, paintTitle)
	task.spawn(function()
		while scriptAlive and title.Parent do
			if f.Visible then
				tg.Offset = Vector2.new(-1, 0)
				TweenService:Create(tg, TweenInfo.new(1.4, Enum.EasingStyle.Sine), {Offset = Vector2.new(1, 0)}):Play()
			end
			task.wait(3.2)
		end
	end)

	subTitle = Instance.new("TextLabel")
	subTitle.Size = UDim2.new(1, -160, 0, 12)
	subTitle.Position = UDim2.new(0, 52, 0, 29)
	subTitle.BackgroundTransparency = 1
	subTitle.Text = "v3.20.1 Universal • " .. tostring(state.menuKey)
	subTitle.Font = Enum.Font.GothamMedium
	subTitle.TextSize = 10
	subTitle.TextXAlignment = Enum.TextXAlignment.Left
	subTitle.Parent = bar
	UI.bind(subTitle, "TextColor3", "sub")

	-- เส้นเรืองแสงวิ่งใต้ Header
	local line = Instance.new("Frame")
	line.Size = UDim2.new(1, -24, 0, 1)
	line.Position = UDim2.new(0, 12, 1, -1)
	line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	line.BorderSizePixel = 0
	line.Parent = bar
	local lg = Instance.new("UIGradient")
	lg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.1),
		NumberSequenceKeypoint.new(1, 1)
	})
	lg.Parent = line
	UI.bind(lg, "Color", "grad")
	TweenService:Create(lg, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{Offset = Vector2.new(0.35, 0)}):Play()
	lg.Offset = Vector2.new(-0.35, 0)
end

local function makeHeaderButton(name, text, xOffset, isDanger)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = UDim2.new(0, 28, 0, 28)
	b.Position = UDim2.new(1, xOffset, 0.5, -14)
	b.BorderSizePixel = 0
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.AutoButtonColor = false
	b.Parent = bar
	UI.corner(b, "full")
	if isDanger then
		b.BackgroundColor3 = Color3.fromRGB(235, 65, 85)
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
	else
		UI.bind(b, "BackgroundColor3", "surface2")
		UI.bind(b, "TextColor3", "text")
		UI.stroke(b, "stroke", 1, 0.2)
	end
	local sc = Instance.new("UIScale")
	sc.Parent = b
	b.MouseEnter:Connect(function() TweenService:Create(sc, TweenInfo.new(0.15), {Scale = 1.12}):Play() end)
	b.MouseLeave:Connect(function() TweenService:Create(sc, TweenInfo.new(0.15), {Scale = 1}):Play() end)
	b.MouseButton1Down:Connect(function() TweenService:Create(sc, TweenInfo.new(0.08), {Scale = 0.85}):Play() end)
	b.MouseButton1Up:Connect(function() TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back), {Scale = 1}):Play() end)
	return b
end

local dockHideBtn = makeHeaderButton("DockHideButton", "⚡", -104, false)
local miniBtn = makeHeaderButton("CollapseButton", "-", -70, false)
local closeBtn = makeHeaderButton("CloseButton", "X", -36, true)

-- ================== SEGMENTED TAB BAR ==================
local tabBar = Instance.new("ScrollingFrame")
tabBar.Name = "TopTabBar"
tabBar.Size = UDim2.new(1, -20, 0, 38)
tabBar.Position = UDim2.new(0, 10, 0, 60)
tabBar.BorderSizePixel = 0
tabBar.ScrollBarThickness = 0
tabBar.ScrollingDirection = Enum.ScrollingDirection.X
tabBar.CanvasSize = UDim2.new(0, 0, 0, 0)
tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
tabBar.ClipsDescendants = true
tabBar.Parent = f
UI.bind(tabBar, "BackgroundColor3", "surface")
UI.bind(tabBar, "BackgroundTransparency", "T:glass")
UI.corner(tabBar, 12)
UI.stroke(tabBar, "stroke", 1, 0.35)

do
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Padding = UDim.new(0, 4)
	tabLayout.Parent = tabBar
	local tabPadding = Instance.new("UIPadding")
	tabPadding.PaddingLeft = UDim.new(0, 4)
	tabPadding.PaddingRight = UDim.new(0, 4)
	tabPadding.Parent = tabBar
end

-- ================== CONTENT SCROLL ==================
local CONTENT_TOP = 104
local scroll = Instance.new("ScrollingFrame")
scroll.Name = "Content"
scroll.Size = UDim2.new(1, 0, 1, -CONTENT_TOP)
scroll.Position = UDim2.new(0, 0, 0, CONTENT_TOP)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 3
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = f
UI.bind(scroll, "ScrollBarImageColor3", "accent")

local scrollPadding = Instance.new("UIPadding")
do
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = scroll
	scrollPadding.PaddingTop = UDim.new(0, 2)
	scrollPadding.PaddingBottom = UDim.new(0, 18)
	scrollPadding.PaddingLeft = UDim.new(0, 10)
	scrollPadding.PaddingRight = UDim.new(0, 10)
	scrollPadding.Parent = scroll
end

-- ================== HERO STATUS CARD ==================
local statusCard = Instance.new("Frame")
statusCard.Size = UDim2.new(1, 0, 0, 74)
statusCard.BorderSizePixel = 0
statusCard.LayoutOrder = 0
statusCard.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
statusCard.Parent = scroll
UI.bind(statusCard, "BackgroundTransparency", "T:glass")
UI.corner(statusCard, 14)
UI.stroke(statusCard, "stroke", 1, 0.3)

local gameNameLabel, copyHeaderBtn, timeLabel, kickWarningLabel
do
	local cg = Instance.new("UIGradient")
	cg.Rotation = 20
	cg.Parent = statusCard
	local function paintCard()
		cg.Color = ColorSequence.new(UI.color("accentSoft"), UI.color("surface"))
	end
	paintCard()
	table.insert(UI.onApply, paintCard)

	gameNameLabel = Instance.new("TextLabel")
	gameNameLabel.Size = UDim2.new(1, -78, 0, 20)
	gameNameLabel.Position = UDim2.new(0, 12, 0, 8)
	gameNameLabel.BackgroundTransparency = 1
	gameNameLabel.Text = "Loading Game Info..."
	gameNameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	gameNameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	gameNameLabel.TextStrokeTransparency = 0.45
	gameNameLabel.Font = Enum.Font.GothamBold
	gameNameLabel.TextSize = 14
	gameNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	gameNameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	gameNameLabel.Parent = statusCard

	copyHeaderBtn = Instance.new("TextButton")
	copyHeaderBtn.Name = "CopyHeaderButton"
	copyHeaderBtn.Size = UDim2.new(0, 56, 0, 22)
	copyHeaderBtn.Position = UDim2.new(1, -66, 0, 8)
	copyHeaderBtn.BorderSizePixel = 0
	copyHeaderBtn.Font = Enum.Font.GothamBold
	copyHeaderBtn.TextSize = 10
	copyHeaderBtn.Text = "COPY"
	copyHeaderBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	copyHeaderBtn.AutoButtonColor = false
	copyHeaderBtn.Parent = statusCard
	UI.corner(copyHeaderBtn, "full")
	UI.bind(copyHeaderBtn, "BackgroundColor3", "accent")

	local function chip(xScale, xOff, w, wOff)
		local c = Instance.new("Frame")
		c.Size = UDim2.new(w, wOff, 0, 24)
		c.Position = UDim2.new(xScale, xOff, 0, 40)
		c.BorderSizePixel = 0
		c.Parent = statusCard
		UI.bind(c, "BackgroundColor3", "bg")
		UI.bind(c, "BackgroundTransparency", "T:soft")
		UI.corner(c, "full")
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, -12, 1, 0)
		l.Position = UDim2.new(0, 6, 0, 0)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBold
		l.TextSize = 10
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.Parent = c
		return l
	end
	-- v3.10: เอาป้าย "DC in" ออก (มี Built-in Anti-AFK แล้ว) -> ป้ายเวลาเต็มแถว
	timeLabel = chip(0, 10, 1, -20)
	timeLabel.Text = "Play: 00:00 | Idle: 00:00"
	timeLabel.TextColor3 = Color3.fromRGB(210, 220, 240)
end

do
	local copyBusy = false
	copyHeaderBtn.MouseButton1Click:Connect(function()
		if copyBusy then return end
		copyBusy = true
		local success, gName = copyGameName()
		if success then
			copyHeaderBtn.Text = "DONE"
			sendNotification("Copied Game Name", gName, Color3.fromRGB(0, 200, 125))
		else
			copyHeaderBtn.Text = "FAIL"
		end
		task.wait(1.5)
		copyHeaderBtn.Text = "COPY"
		copyBusy = false
	end)
end

-- ================== STATUS LOOP (เวลาเล่น / AFK) ==================
do
local sessionStart = os.time()
local lastInput = os.time()
local cachedGameName = "Unknown Game"

task.spawn(function()
	local s, r = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
	if s and r and r.Name then
		cachedGameName = r.Name
	else
		cachedGameName = "Place ID: " .. tostring(game.PlaceId)
	end
	gameNameLabel.Text = "🎮 " .. cachedGameName
end)

table.insert(globalConns, UserInputService.InputBegan:Connect(function() lastInput = os.time() end))
table.insert(globalConns, UserInputService.InputChanged:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
		lastInput = os.time()
	end
end))

local afkWarned5, afkWarned1 = false, false
task.spawn(function()
	while scriptAlive do
		task.wait(1)
		if not statusCard or not statusCard.Parent then break end
		local now = os.time()
		local played = now - sessionStart
		if humanoid and humanoid.MoveDirection.Magnitude > 0 then
			lastInput = now
		end
		local idle = now - lastInput
		local kickTime = math.max(0, 1200 - idle)
		local pM = math.floor(played / 60)
		local pS = played % 60
		local iM = math.floor(idle / 60)
		local iS = idle % 60
		timeLabel.Text = string.format("Play: %02d:%02d | Idle: %02d:%02d", pM, pS, iM, iS)
		-- v2.7: แจ้งเตือนก่อนโดนเตะ AFK (เฉพาะตอนปิด Built-in Anti-AFK)
		if state.afkWarnNotify and not state.builtInAntiAfk then
			if kickTime <= 300 and not afkWarned5 then
				afkWarned5 = true
				sendNotification("⚠ AFK Warning", "จะโดนเตะใน 5 นาที - ขยับตัวหรือเปิด Anti-AFK", Color3.fromRGB(255, 160, 0))
			end
			if kickTime <= 60 and not afkWarned1 then
				afkWarned1 = true
				sendNotification("⚠ AFK Warning", "จะโดนเตะใน 1 นาที!", Color3.fromRGB(255, 60, 60))
			end
		end
		if kickTime > 300 then afkWarned5, afkWarned1 = false, false end
	end
end)
end

-- ================== RESIZE GRIP ==================
local resizeGrip = Instance.new("TextButton")
resizeGrip.Name = "ResizeGrip"
resizeGrip.Size = UDim2.new(0, 20, 0, 20)
resizeGrip.Position = UDim2.new(1, -20, 1, -20)
resizeGrip.BackgroundTransparency = 1
resizeGrip.Text = "◢"
resizeGrip.Font = Enum.Font.GothamBold
resizeGrip.TextSize = 12
resizeGrip.AutoButtonColor = false
resizeGrip.ZIndex = 60
resizeGrip.Parent = f
UI.bind(resizeGrip, "TextColor3", "accent")

makeDraggable(bar, f)

do
	local resizing = false
	local resizeStart = nil
	local startSize = nil
	resizeGrip.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if state.isFolded then return end
			resizing = true
			resizeStart = input.Position
			startSize = Vector2.new(f.Size.X.Offset, f.Size.Y.Offset)
			resizeGrip.TextColor3 = Color3.fromRGB(255, 255, 255)
		end
	end)
	table.insert(globalConns, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if resizing then
				resizing = false
				resizeGrip.TextColor3 = UI.accent()
			end
		end
	end))
	table.insert(globalConns, UserInputService.InputChanged:Connect(function(input)
		if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = (input.Position - resizeStart) / math.max(mainUIScale.Scale, 0.1)
			local targetW = math.clamp(startSize.X + delta.X, 260, 620)
			local targetH = math.clamp(startSize.Y + delta.Y, 200, 800)
			state.savedExpandedHeight = targetH
			f.Size = UDim2.new(0, targetW, 0, targetH)
		end
	end))
end

local currentOrder = 1
local function getOrder() currentOrder = currentOrder + 1; return currentOrder end

-- ================== TAB NAVIGATION SYSTEM ==================
local tabItems = {}
local activeTabId = nil

local tabColors = {
	move   = Color3.fromRGB(0, 230, 130),
	util   = Color3.fromRGB(0, 195, 255),
	visual = Color3.fromRGB(210, 70, 255),
	points = Color3.fromRGB(255, 175, 25),
	tools  = Color3.fromRGB(255, 60, 95),
	auto   = Color3.fromRGB(120, 230, 90),
	earn   = Color3.fromRGB(255, 200, 40),
	server = Color3.fromRGB(60, 140, 255),
	settings = Color3.fromRGB(190, 200, 220),
	logs   = Color3.fromRGB(0, 240, 200)
}

function UI.tabAccent(id)
	if state.themePerTab and tabColors[id] then return tabColors[id] end
	return UI.accent()
end

local function adjustPanelHeight(animate)
	if state.isFolded then return end
	task.defer(function()
		local activeData = tabItems[activeTabId]
		local pageHeight = activeData and activeData.contentLayout.AbsoluteContentSize.Y or 0
		if UI.searching and UI.searchLayout then
			pageHeight = UI.searchLayout.AbsoluteContentSize.Y
		end
		local totalHeight = (UI.contentTop or CONTENT_TOP) + scrollPadding.PaddingTop.Offset + statusCard.Size.Y.Offset + 8 + (UI.searchBarH or 0)
			+ pageHeight + scrollPadding.PaddingBottom.Offset + 4
		local cam = Workspace.CurrentCamera
		local maxAllowedHeight = (cam and (cam.ViewportSize.Y * 0.85) or 600) / math.max(mainUIScale.Scale, 0.1)
		local finalHeight = math.clamp(totalHeight, math.min(UI.minPanelH or 200, maxAllowedHeight), maxAllowedHeight)
		state.savedExpandedHeight = finalHeight
		if animate then
			TweenService:Create(f, TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, f.Size.X.Offset, 0, finalHeight)
			}):Play()
		else
			f.Size = UDim2.new(0, f.Size.X.Offset, 0, finalHeight)
		end
	end)
end

local function paintTabs(instant)
	for tabId, data in pairs(tabItems) do
		local isCurrent = (tabId == activeTabId)
		local accent = UI.tabAccent(tabId)
		local ti = TweenInfo.new(instant and 0 or 0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		if isCurrent then
			TweenService:Create(data.button, ti, {
				BackgroundColor3 = accent:Lerp(UI.color("surface"), 0.68),
				BackgroundTransparency = 0,
				TextColor3 = Color3.fromRGB(255, 255, 255)
			}):Play()
			TweenService:Create(data.underline, ti, {Size = UI.tabUnderOn or UDim2.new(1, -14, 0, 2), BackgroundColor3 = accent}):Play()
			TweenService:Create(data.tstroke, ti, {Transparency = 0.2, Color = accent}):Play()
		else
			TweenService:Create(data.button, ti, {
				BackgroundTransparency = 1,
				TextColor3 = UI.color("sub")
			}):Play()
			TweenService:Create(data.underline, ti, {Size = UI.tabUnderOff or UDim2.new(0, 0, 0, 2)}):Play()
			TweenService:Create(data.tstroke, ti, {Transparency = 1}):Play()
		end
	end
	if state.themePerTab and activeTabId then
		UI.borderGrad.Color = ColorSequence.new(UI.tabAccent(activeTabId), UI.accent2())
	end
end
table.insert(UI.onApply, function() paintTabs(true) end)

local function switchTab(id)
	if UI.searching and UI.clearSearch then UI.clearSearch() end -- v3.4
	local changed = activeTabId ~= id
	activeTabId = id
	for tabId, data in pairs(tabItems) do
		local isCurrent = (tabId == id)
		data.page.Visible = isCurrent
		if isCurrent and changed then
			-- แอนิเมชันเลื่อนเข้า
			data.pagePad.PaddingTop = UDim.new(0, 16)
			TweenService:Create(data.pagePad, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
				{PaddingTop = UDim.new(0, 0)}):Play()
		end
	end
	paintTabs(false)
	-- เลื่อนแถบแท็บให้เห็นแท็บที่เลือก
	local data = tabItems[id]
	if data then
		task.defer(function()
			local btn = data.button
			if UI.tabRailMode then -- v3.20: แถบแท็บแนวตั้ง
				local relY = btn.AbsolutePosition.Y - tabBar.AbsolutePosition.Y + tabBar.CanvasPosition.Y
				local s = math.max(UI.mainScale and UI.mainScale.Scale or 1, 0.1)
				local ty = math.max(0, (relY - tabBar.AbsoluteSize.Y / 2 + btn.AbsoluteSize.Y / 2) / s)
				TweenService:Create(tabBar, TweenInfo.new(0.25, Enum.EasingStyle.Quart), {CanvasPosition = Vector2.new(0, ty)}):Play()
				return
			end
			local rel = btn.AbsolutePosition.X - tabBar.AbsolutePosition.X + tabBar.CanvasPosition.X
			local target = math.max(0, rel - tabBar.AbsoluteSize.X / 2 + btn.AbsoluteSize.X / 2)
			TweenService:Create(tabBar, TweenInfo.new(0.25, Enum.EasingStyle.Quart), {CanvasPosition = Vector2.new(target, 0)}):Play()
		end)
	end
	adjustPanelHeight(true)
end

local function registerTab(id, name, emoji, isDefault)
	local tabBtn = Instance.new("TextButton")
	tabBtn.Name = id .. "TabButton"
	tabBtn.Size = UDim2.new(0, 0, 1, -8)
	tabBtn.AutomaticSize = Enum.AutomaticSize.X
	tabBtn.BackgroundColor3 = Color3.fromRGB(30, 36, 52)
	tabBtn.BackgroundTransparency = 1
	tabBtn.BorderSizePixel = 0
	tabBtn.Text = (emoji and (emoji .. " ") or "") .. name:upper()
	tabBtn.TextColor3 = Color3.fromRGB(150, 162, 188)
	tabBtn.Font = Enum.Font.GothamBold
	tabBtn.TextSize = 12
	tabBtn.AutoButtonColor = false
	tabBtn.LayoutOrder = getOrder()
	tabBtn.Parent = tabBar
	UI.corner(tabBtn, 9)

	local tStroke = Instance.new("UIStroke")
	tStroke.Thickness = 1
	tStroke.Transparency = 1
	tStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	tStroke.Parent = tabBtn

	local tPadding = Instance.new("UIPadding")
	tPadding.PaddingLeft = UDim.new(0, 10)
	tPadding.PaddingRight = UDim.new(0, 10)
	tPadding.Parent = tabBtn

	local underline = Instance.new("Frame")
	underline.AnchorPoint = Vector2.new(0.5, 1)
	underline.Position = UDim2.new(0.5, 0, 1, 0)
	underline.Size = UDim2.new(0, 0, 0, 2)
	underline.BorderSizePixel = 0
	underline.Parent = tabBtn
	UI.corner(underline, "full")

	local tabScale = Instance.new("UIScale")
	tabScale.Parent = tabBtn

	local page = Instance.new("Frame")
	page.Name = id .. "Page"
	page.Size = UDim2.new(1, 0, 0, 0)
	page.AutomaticSize = Enum.AutomaticSize.Y
	page.BackgroundTransparency = 1
	page.LayoutOrder = getOrder()
	page.Visible = false
	page.Parent = scroll

	local pageLayout = Instance.new("UIListLayout")
	pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pageLayout.Padding = UDim.new(0, 7)
	pageLayout:SetAttribute("PPPad", 7)
	pageLayout.Parent = page

	local pagePad = Instance.new("UIPadding")
	pagePad.Parent = page

	pageLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if activeTabId == id then
			adjustPanelHeight(false)
		end
	end)

	tabItems[id] = {
		button = tabBtn,
		stroke = tStroke,
		tstroke = tStroke,
		underline = underline,
		page = page,
		pagePad = pagePad,
		contentLayout = pageLayout
	}

	tabBtn.MouseButton1Click:Connect(function()
		tabScale.Scale = 0.9
		TweenService:Create(tabScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		switchTab(id)
	end)

	if isDefault then
		activeTabId = id
	end
	return page
end

-- ================== NEO COMPONENT BUILDERS ==================
-- การ์ดพื้นฐาน (พื้นกระจก + ขอบ + hover)
function UI.card(parent, height)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, height)
	row:SetAttribute("PPBaseH", height) -- v3.8: โหมดกะทัดรัด
	row.BorderSizePixel = 0
	row.ClipsDescendants = true
	row.LayoutOrder = getOrder()
	row.Parent = parent
	UI.bind(row, "BackgroundColor3", "surface")
	UI.bind(row, "BackgroundTransparency", "T:glass")
	UI.corner(row, 12)
	local rStroke = Instance.new("UIStroke")
	rStroke.Thickness = 1
	rStroke.Transparency = 0.35
	rStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rStroke.Parent = row
	rStroke.Color = UI.color("stroke")
	return row, rStroke
end

-- ปุ่มสวิตช์แบบเม็ดยา (ใช้ร่วมกันทั้ง toggle row และ input row)
function UI.makeSwitch(row, rStroke, xOffset)
	local pill = Instance.new("TextButton")
	pill.Size = UDim2.new(0, 46, 0, 24)
	pill.Position = UDim2.new(1, xOffset, 0.5, -12)
	pill.BorderSizePixel = 0
	pill.Text = ""
	pill.AutoButtonColor = false
	pill.ZIndex = 3
	pill.Parent = row
	UI.corner(pill, "full")
	local pg = Instance.new("UIGradient")
	pg.Parent = pill

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 18, 0, 18)
	knob.Position = UDim2.new(0, 3, 0.5, -9)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.ZIndex = 4
	knob.Parent = pill
	UI.corner(knob, "full")
	local ks = Instance.new("UIStroke")
	ks.Color = Color3.fromRGB(0, 0, 0)
	ks.Transparency = 0.75
	ks.Thickness = 1
	ks.Parent = knob
	-- v3.1: ไฟเรืองรอบหัวสวิตช์ตอนเปิด
	local knobGlow = Instance.new("UIStroke")
	knobGlow.Thickness = 0
	knobGlow.Transparency = 1
	knobGlow.Parent = knob

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(0, 0, 0.5, 0)
	bar.Position = UDim2.new(0, 0, 0.25, 0)
	bar.BorderSizePixel = 0
	bar.Parent = row
	UI.corner(bar, "full")

	local cur = false
	local function render(v, instant)
		cur = v and true or false
		local ti = TweenInfo.new(instant and 0 or 0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		local tiK = TweenInfo.new(instant and 0 or 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		pg.Enabled = cur
		pg.Color = ColorSequence.new(UI.accent(), UI.accent2())
		TweenService:Create(pill, ti, {BackgroundColor3 = cur and Color3.fromRGB(255, 255, 255) or UI.color("surface2")}):Play()
		TweenService:Create(knob, tiK, {Position = cur and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)}):Play()
		TweenService:Create(rStroke, ti, {Color = cur and UI.accent() or UI.color("stroke"), Transparency = cur and 0.15 or 0.35}):Play()
		bar.BackgroundColor3 = UI.accent()
		TweenService:Create(bar, ti, {Size = cur and UDim2.new(0, 3, 0.5, 0) or UDim2.new(0, 0, 0.5, 0)}):Play()
		local glowOn = cur and state.themeKnobGlow
		knobGlow.Color = UI.accent()
		TweenService:Create(knobGlow, ti, {Thickness = glowOn and 4 or 0, Transparency = glowOn and 0.35 or 1}):Play()
	end
	table.insert(UI.onApply, {owner = row, fn = function() render(cur, true) end})
	return pill, render
end

function UI.hookRowFx(row, clickBtn, onClick)
	clickBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			UI.ripple(row, input)
		end
	end)
	clickBtn.MouseEnter:Connect(function()
		TweenService:Create(row, TweenInfo.new(0.15), {BackgroundColor3 = UI.color("surface2")}):Play()
	end)
	clickBtn.MouseLeave:Connect(function()
		TweenService:Create(row, TweenInfo.new(0.15), {BackgroundColor3 = UI.color("surface")}):Play()
	end)
	clickBtn.MouseButton1Click:Connect(onClick)
end

local function addSectionLabel(parent, text)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 22)
	l.BackgroundTransparency = 1
	l.Text = text
	l.Font = Enum.Font.GothamBold
	l.TextSize = 11.5
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.LayoutOrder = getOrder()
	l.Parent = parent
	UI.bind(l, "TextColor3", "sub")
	return l
end

local function addRefinedToolButton(parent, name, iconSymbol, accentColor, onClick)
	local row, rStroke = UI.card(parent, 48)
	table.insert(UI.onApply, {owner = row, fn = function() rStroke.Color = UI.color("stroke") end})

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 32, 0, 32)
	badge.Position = UDim2.new(0, 8, 0.5, -16)
	badge.BackgroundColor3 = accentColor
	badge.BackgroundTransparency = 0.78
	badge.BorderSizePixel = 0
	badge.Parent = row
	UI.corner(badge, 9)
	local badgeStroke = Instance.new("UIStroke")
	badgeStroke.Color = accentColor
	badgeStroke.Thickness = 1
	badgeStroke.Transparency = 0.4
	badgeStroke.Parent = badge

	local badgeText = Instance.new("TextLabel")
	badgeText.Size = UDim2.new(1, 0, 1, 0)
	badgeText.BackgroundTransparency = 1
	badgeText.Text = iconSymbol or "•"
	badgeText.TextColor3 = accentColor
	badgeText.Font = Enum.Font.GothamBold
	badgeText.TextSize = 15
	badgeText.Parent = badge

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -74, 1, 0)
	lbl.Position = UDim2.new(0, 50, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = name
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 13.5
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = row
	UI.bind(lbl, "TextColor3", "text")

	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.new(0, 20, 1, 0)
	arrow.Position = UDim2.new(1, -26, 0, 0)
	arrow.BackgroundTransparency = 1
	arrow.Text = ">"
	arrow.Font = Enum.Font.GothamBold
	arrow.TextSize = 18
	arrow.Parent = row
	UI.bind(arrow, "TextColor3", "sub")

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 1, 0)
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.ZIndex = 5
	btn.Parent = row
	UI.attachInfo(row, lbl, name, 34)

	btn.MouseEnter:Connect(function()
		TweenService:Create(rStroke, TweenInfo.new(0.18), {Color = accentColor, Transparency = 0.1}):Play()
		TweenService:Create(arrow, TweenInfo.new(0.18), {TextColor3 = accentColor, Position = UDim2.new(1, -20, 0, 0)}):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(rStroke, TweenInfo.new(0.18), {Color = UI.color("stroke"), Transparency = 0.35}):Play()
		TweenService:Create(arrow, TweenInfo.new(0.18), {TextColor3 = UI.color("sub"), Position = UDim2.new(1, -26, 0, 0)}):Play()
	end)
	local function launch()
		local bs = badge:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", badge)
		bs.Scale = 0.75
		TweenService:Create(bs, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		sendNotification("Tool Launched", name, accentColor)
		local ok, err = pcall(onClick)
		if not ok then warn("[Phumipad Tool Error]: " .. tostring(err)) end
	end
	-- v3.4: ลงทะเบียนเมนู (ค้นหา/ปักหมุด)
	local entry = UI.registerRow(row, btn, name, "tool")
	entry.activate = launch
	UI.hookRowFx(row, btn, function()
		if UI.consumeLP(entry) then return end
		launch()
	end)

	return row
end

-- แถวสวิตช์เปิด/ปิด (แตะได้ทั้งแถว)
local function addToggleRow(parent, name, defaultOn, onClick)
	local row, rStroke = UI.card(parent, 46)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -74, 1, 0)
	lbl.Position = UDim2.new(0, 14, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = name
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 13.5
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = row
	UI.bind(lbl, "TextColor3", "text")

	local pill, render = UI.makeSwitch(row, rStroke, -56)

	local clickBtn = Instance.new("TextButton")
	clickBtn.Size = UDim2.new(1, 0, 1, 0)
	clickBtn.BackgroundTransparency = 1
	clickBtn.Text = ""
	clickBtn.ZIndex = 2
	clickBtn.Parent = row

	-- v3.4: ลงทะเบียนเมนู (ค้นหา/ปักหมุด/Panic) + ห่อ render เพื่อจำสถานะเปิด/ปิด
	local entry = UI.registerRow(row, clickBtn, name, "toggle")
	local function renderW(v, instant)
		local was = entry.on
		entry.on = v and true or false
		render(v, instant)
		if entry.mirror then pcall(entry.mirror, entry.on) end
		-- v3.7: เพิ่งเปิด -> ปิดเมนูที่ทำงานชนกันให้อัตโนมัติ
		if entry.on and not was and not instant and UI.resolveConflicts then UI.resolveConflicts(name) end
	end
	entry.activate = function() onClick(pill, renderW) end
	renderW(defaultOn, true)
	UI.attachInfo(row, lbl, name, 64)
	UI.hookRowFx(row, clickBtn, function()
		if UI.consumeLP(entry) then return end
		onClick(pill, renderW)
	end)
	pill.MouseButton1Click:Connect(function() onClick(pill, renderW) end)
	return renderW
end

-- แถวกรอกค่า + สวิตช์
local function addInputToggleRow(parent, name, defaultVal, defaultOn, onToggle, onValChange)
	local row, rStroke = UI.card(parent, 48)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -136, 1, 0)
	lbl.Position = UDim2.new(0, 14, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = name
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 13.5
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = row
	UI.bind(lbl, "TextColor3", "text")

	local box = Instance.new("TextBox")
	box.Size = UDim2.new(0, 56, 0, 26)
	box.Position = UDim2.new(1, -118, 0.5, -13)
	box.BorderSizePixel = 0
	box.Text = tostring(defaultVal)
	box.Font = Enum.Font.GothamBold
	box.TextSize = 13
	box.ClearTextOnFocus = false
	box.ZIndex = 3
	box.Parent = row
	UI.bind(box, "BackgroundColor3", "bg")
	UI.bind(box, "BackgroundTransparency", "T:soft")
	UI.bind(box, "TextColor3", "accent")
	UI.corner(box, "full")
	local bStroke = UI.stroke(box, "stroke", 1, 0.3)
	box.Focused:Connect(function()
		TweenService:Create(bStroke, TweenInfo.new(0.15), {Color = UI.accent(), Transparency = 0}):Play()
	end)

	local pill, render = UI.makeSwitch(row, rStroke, -56)

	local clickBtn = Instance.new("TextButton")
	clickBtn.Size = UDim2.new(1, -124, 1, 0)
	clickBtn.BackgroundTransparency = 1
	clickBtn.Text = ""
	clickBtn.ZIndex = 2
	clickBtn.Parent = row

	-- v3.4: ลงทะเบียนเมนู (ค้นหา/ปักหมุด/Panic)
	local entry = UI.registerRow(row, clickBtn, name, "input")
	local function renderW(v, instant)
		local was = entry.on
		entry.on = v and true or false
		render(v, instant)
		if entry.mirror then pcall(entry.mirror, entry.on) end
		-- v3.7: เพิ่งเปิด -> ปิดเมนูที่ทำงานชนกันให้อัตโนมัติ
		if entry.on and not was and not instant and UI.resolveConflicts then UI.resolveConflicts(name) end
	end
	entry.activate = function() onToggle(pill, renderW) end
	renderW(defaultOn, true)
	UI.attachInfo(row, lbl, name, 124)

	box.FocusLost:Connect(function()
		TweenService:Create(bStroke, TweenInfo.new(0.15), {Color = UI.color("stroke"), Transparency = 0.3}):Play()
		local n = tonumber(box.Text)
		if n and n >= 0 then
			onValChange(n)
		else
			box.Text = tostring(defaultVal)
		end
	end)

	UI.hookRowFx(row, clickBtn, function()
		if UI.consumeLP(entry) then return end
		onToggle(pill, renderW)
	end)
	pill.MouseButton1Click:Connect(function() onToggle(pill, renderW) end)

	return {
		box = box,
		btn = pill,
		render = renderW,
		row = row,
		setVal = function(v)
			box.Text = tostring(v)
			onValChange(v)
		end
	}
end

-- ปุ่มค่าลัด (chips) เด้งได้ - จำนวนปุ่มเท่าไหร่ก็แบ่งความกว้างอัตโนมัติ
local function addPresetChips(parent, values, onSelect)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 30)
	row:SetAttribute("PPBaseH", 30)
	row.BackgroundTransparency = 1
	row.LayoutOrder = getOrder()
	row.Parent = parent

	local pLayout = Instance.new("UIListLayout")
	pLayout.FillDirection = Enum.FillDirection.Horizontal
	pLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	pLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pLayout.Padding = UDim.new(0, 5)
	pLayout.Parent = row

	local n = math.max(#values, 1)
	for i, val in ipairs(values) do
		local chip = Instance.new("TextButton")
		chip.Size = UDim2.new(1 / n, -5, 1, 0)
		chip.BorderSizePixel = 0
		chip.Text = tostring(val)
		chip.Font = Enum.Font.GothamBold
		chip.TextSize = (type(val) == "string") and 10.5 or 12
		chip.TextTruncate = Enum.TextTruncate.AtEnd
		chip.AutoButtonColor = false
		chip.LayoutOrder = i
		chip.Parent = row
		UI.bind(chip, "BackgroundColor3", "surface")
		UI.bind(chip, "BackgroundTransparency", "T:glass")
		UI.bind(chip, "TextColor3", "sub")
		UI.corner(chip, "full")
		local cStroke = UI.stroke(chip, "stroke", 1, 0.4)
		local cScale = Instance.new("UIScale")
		cScale.Parent = chip

		chip.MouseEnter:Connect(function()
			TweenService:Create(cStroke, TweenInfo.new(0.15), {Color = UI.accent(), Transparency = 0}):Play()
		end)
		chip.MouseLeave:Connect(function()
			TweenService:Create(cStroke, TweenInfo.new(0.15), {Color = UI.color("stroke"), Transparency = 0.4}):Play()
		end)
		chip.MouseButton1Click:Connect(function()
			cScale.Scale = 0.82
			TweenService:Create(cScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
			chip.BackgroundColor3 = UI.accent()
			chip.TextColor3 = Color3.fromRGB(255, 255, 255)
			TweenService:Create(chip, TweenInfo.new(0.45), {BackgroundColor3 = UI.color("surface"), TextColor3 = UI.color("sub")}):Play()
			onSelect(val)
		end)
	end

	return row
end

-- =========================================================================
-- ============ v3.2: หมวดหมู่แบบพับ/กางได้ (Collapsible Section) ==========
--  UI.section(parent, key, icon, title, countFn) -> คืน Frame ด้านใน ใช้เป็น parent ของเมนู
--  countFn (ไม่บังคับ) คืนจำนวนเมนูที่เปิดอยู่ เพื่อแสดงป้าย "n ON" บนหัวหมวด
-- =========================================================================
UI.sections = {}

function UI.refreshSections()
	for _, sec in ipairs(UI.sections) do
		if sec.countFn and sec.cnt.Parent then
			local ok, v = pcall(sec.countFn)
			local txt = ""
			if ok and type(v) == "number" and v > 0 then
				txt = tostring(v) .. " ON"
			elseif ok and type(v) == "string" then
				txt = v
			end
			sec.cnt.Visible = txt ~= ""
			if txt ~= "" then sec.cnt.Text = txt end
		end
	end
end

function UI.setAllSections(page, open)
	for _, sec in ipairs(UI.sections) do
		if sec.page == page and sec.setOpen then sec.setOpen(open) end
	end
end

-- แถวปุ่ม "กางทั้งหมด / พับทั้งหมด" ด้านบนของแท็บ
function UI.sectionControls(page)
	addPresetChips(page, {"กางทั้งหมด", "พับทั้งหมด"}, function(v)
		UI.setAllSections(page, v == "กางทั้งหมด")
	end)
end

-- defaultOpen = สถานะตอนยังไม่เคยบันทึก (ครั้งแรกที่รัน)
-- v3.19: สีหัวหมวด (พื้นสีจางๆ + แถบซ้าย) แยกหัวหมวดออกจากเมนูเปิด/ปิด
UI.SEC_HEAD_COLORS = {
	{"ฟ้า", Color3.fromRGB(0, 200, 255)}, {"น้ำเงิน", Color3.fromRGB(60, 120, 255)}, {"ม่วง", Color3.fromRGB(150, 90, 255)},
	{"ชมพู", Color3.fromRGB(255, 80, 190)}, {"แดง", Color3.fromRGB(255, 70, 90)}, {"ส้ม", Color3.fromRGB(255, 140, 40)},
	{"ทอง", Color3.fromRGB(255, 200, 40)}, {"เขียว", Color3.fromRGB(0, 220, 120)}, {"ขาว", Color3.fromRGB(220, 228, 240)}
}
function UI.secHeadColor(sec)
	local k = tostring(state.secHeadColor or "accent")
	if k == "tab" then
		local id = sec.page and string.sub(sec.page.Name, 1, -5)
		return (id and tabColors[id]) or UI.accent()
	end
	for _, c in ipairs(UI.SEC_HEAD_COLORS) do
		if c[1] == k then return c[2] end
	end
	return UI.accent()
end
function UI.paintSecHead(sec)
	if not sec or not sec.tint or not sec.tint.Parent then return end
	local on = state.secHeadOn ~= false
	local style = state.uiRowStyle or "list" -- v3.20
	sec.tint.Visible = on and style ~= "group"
	sec.strip.Visible = on and style == "list"
	if not on then return end
	local c = UI.secHeadColor(sec)
	local a = math.clamp(tonumber(state.secHeadAlpha) or 35, 5, 100) / 100
	if style == "tile" then a = math.min(1, a * 1.7) end
	sec.tint.BackgroundColor3 = c
	sec.tint.BackgroundTransparency = 1 - a * 0.7
	sec.strip.BackgroundColor3 = c
end
function UI.paintAllSecHeads()
	for _, sec in ipairs(UI.sections or {}) do pcall(UI.paintSecHead, sec) end
end

function UI.section(parent, key, icon, title, countFn, defaultOpen)
	if type(state.uiSections) ~= "table" then state.uiSections = {} end
	local open = state.uiSections[key]
	if type(open) ~= "boolean" then open = defaultOpen and true or false end

	local holder = Instance.new("Frame")
	holder.Name = "Section_" .. key
	holder.Size = UDim2.new(1, 0, 0, 0)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.BackgroundTransparency = 1
	holder.LayoutOrder = getOrder()
	holder.Parent = parent
	local hl = Instance.new("UIListLayout")
	hl.SortOrder = Enum.SortOrder.LayoutOrder
	hl.Parent = holder

	-- หัวหมวด
	local head, hStroke = UI.card(holder, 42)
	head.LayoutOrder = 1
	-- v3.19: พื้นสี + แถบซ้ายของหัวหมวด (สร้างก่อนตัวหนังสือ จะได้อยู่ด้านหลัง)
	local tint = Instance.new("Frame")
	tint.Name = "PPSecTint"
	tint.Size = UDim2.new(1, 0, 1, 0)
	tint.BorderSizePixel = 0
	tint.BackgroundTransparency = 1
	tint:SetAttribute("PPNoTheme", true)
	tint.Parent = head
	UI.corner(tint, 12)
	local strip = Instance.new("Frame")
	strip.Name = "PPSecStrip"
	strip.Size = UDim2.new(0, 4, 1, -14)
	strip.Position = UDim2.new(0, 2, 0, 7)
	strip.BorderSizePixel = 0
	strip:SetAttribute("PPNoTheme", true)
	strip.Parent = head
	UI.corner(strip, "full")

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 28, 0, 28)
	badge.Position = UDim2.new(0, 8, 0.5, -14)
	badge.BorderSizePixel = 0
	badge.Parent = head
	UI.corner(badge, 8)
	UI.bind(badge, "BackgroundColor3", "accentSoft")
	local ic = Instance.new("TextLabel")
	ic.Size = UDim2.new(1, 0, 1, 0)
	ic.BackgroundTransparency = 1
	ic.Text = icon or "•"
	ic.Font = Enum.Font.GothamBold
	ic.TextSize = 14
	ic.TextColor3 = Color3.fromRGB(255, 255, 255)
	ic.Parent = badge

	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.new(1, -130, 1, 0)
	tl.Position = UDim2.new(0, 44, 0, 0)
	tl.BackgroundTransparency = 1
	tl.Text = title
	tl.Font = Enum.Font.GothamBold
	tl.TextSize = 13.5
	tl.TextXAlignment = Enum.TextXAlignment.Left
	tl.TextTruncate = Enum.TextTruncate.AtEnd
	tl.Parent = head
	UI.bind(tl, "TextColor3", "text")

	local cnt = Instance.new("TextLabel")
	cnt.Size = UDim2.new(0, 0, 0, 20)
	cnt.AutomaticSize = Enum.AutomaticSize.X
	cnt.AnchorPoint = Vector2.new(1, 0.5)
	cnt.Position = UDim2.new(1, -40, 0.5, 0)
	cnt.BorderSizePixel = 0
	cnt.Text = ""
	cnt.Font = Enum.Font.GothamBlack
	cnt.TextSize = 10
	cnt.TextColor3 = Color3.fromRGB(255, 255, 255)
	cnt.Visible = false
	cnt:SetAttribute("PPBadge", true)
	cnt.Parent = head
	UI.corner(cnt, "full")
	UI.bind(cnt, "BackgroundColor3", "accent")
	local cntPad = Instance.new("UIPadding")
	cntPad.PaddingLeft = UDim.new(0, 8)
	cntPad.PaddingRight = UDim.new(0, 8)
	cntPad.Parent = cnt

	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.new(0, 20, 0, 20)
	arrow.Position = UDim2.new(1, -32, 0.5, -10)
	arrow.BackgroundTransparency = 1
	arrow.Text = ">"
	arrow.Font = Enum.Font.GothamBold
	arrow.TextSize = 17
	arrow.Rotation = open and 90 or 0
	arrow.Parent = head
	UI.bind(arrow, "TextColor3", "sub")

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 1, 0)
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.ZIndex = 5
	btn.Parent = head

	-- เนื้อหาในหมวด (ตัดส่วนเกินระหว่างแอนิเมชัน)
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Size = UDim2.new(1, 0, 0, 0)
	body.BackgroundTransparency = 1
	body.ClipsDescendants = true
	body.LayoutOrder = 2
	body.Parent = holder

	local guide = Instance.new("Frame")
	guide.Size = UDim2.new(0, 2, 1, -14)
	guide.Position = UDim2.new(0, 3, 0, 8)
	guide.BorderSizePixel = 0
	guide.BackgroundTransparency = 0.6
	guide:SetAttribute("PPNoTheme", true)
	guide.Parent = body
	UI.corner(guide, "full")
	UI.bind(guide, "BackgroundColor3", "accent")

	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.Size = UDim2.new(1, 0, 0, 0)
	inner.AutomaticSize = Enum.AutomaticSize.Y
	inner.BackgroundTransparency = 1
	inner.Parent = body
	local il = Instance.new("UIListLayout")
	il.SortOrder = Enum.SortOrder.LayoutOrder
	il.Padding = UDim.new(0, 7)
	il:SetAttribute("PPPad", 7)
	il.Parent = inner
	local ip = Instance.new("UIPadding")
	ip.PaddingTop = UDim.new(0, 7)
	ip.PaddingBottom = UDim.new(0, 4)
	ip.PaddingLeft = UDim.new(0, 11)
	ip.Parent = inner

	local function paintHead(instant)
		local ti = TweenInfo.new(instant and 0 or 0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		TweenService:Create(arrow, ti, {Rotation = open and 90 or 0, TextColor3 = open and UI.accent() or UI.color("sub")}):Play()
		TweenService:Create(hStroke, ti, {Color = open and UI.accent() or UI.color("stroke"), Transparency = open and 0.25 or 0.35}):Play()
	end

	-- สถานะเริ่มต้น
	if open then
		body.AutomaticSize = Enum.AutomaticSize.Y
	else
		inner.Visible = false
	end
	paintHead(true)
	table.insert(UI.onApply, {owner = head, fn = function() paintHead(true) end})

	local tw = nil
	local function setOpen(v)
		v = v and true or false
		if v == open then return end
		open = v
		state.uiSections[key] = v
		if tw then tw:Cancel(); tw = nil end
		paintHead(false)
		local s = math.max(UI.mainScale and UI.mainScale.Scale or 1, 0.1)
		local ti = TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		if v then
			inner.Visible = true
			local curH = body.AbsoluteSize.Y / s
			body.AutomaticSize = Enum.AutomaticSize.None
			body.Size = UDim2.new(1, 0, 0, curH)
			local target = inner.AbsoluteSize.Y / s
			if target < 2 then
				-- ยังคำนวณขนาดไม่ได้ (เพิ่งแสดง) -> กางทันที
				body.AutomaticSize = Enum.AutomaticSize.Y
				body.Size = UDim2.new(1, 0, 0, 0)
				return
			end
			local myTw = TweenService:Create(body, ti, {Size = UDim2.new(1, 0, 0, target)})
			tw = myTw
			myTw.Completed:Connect(function(st)
				if st == Enum.PlaybackState.Completed and open and tw == myTw then
					-- ปล่อยให้ขยายตามเนื้อหาเอง (เช่นมีแถวเพิ่ม/ลด)
					body.AutomaticSize = Enum.AutomaticSize.Y
					body.Size = UDim2.new(1, 0, 0, 0)
				end
			end)
			myTw:Play()
		else
			local curH = body.AbsoluteSize.Y / s
			body.AutomaticSize = Enum.AutomaticSize.None
			body.Size = UDim2.new(1, 0, 0, curH)
			local myTw = TweenService:Create(body, ti, {Size = UDim2.new(1, 0, 0, 0)})
			tw = myTw
			myTw.Completed:Connect(function(st)
				if st == Enum.PlaybackState.Completed and not open and tw == myTw then
					inner.Visible = false
				end
			end)
			myTw:Play()
		end
	end

	UI.hookRowFx(head, btn, function()
		setOpen(not open)
		UI.refreshSections()
	end)

	local secEntry = {page = parent, key = key, title = title, cnt = cnt, countFn = countFn, setOpen = setOpen, head = head, tint = tint, strip = strip, titleLbl = tl}
	pcall(UI.paintSecHead, secEntry)
	table.insert(UI.sections, secEntry)
	UI.sectionByKey = UI.sectionByKey or {}
	UI.sectionByKey[key] = secEntry
	return inner
end

-- อัปเดตป้าย "n ON" บนหัวหมวดทุก 0.5 วินาที (เฉพาะตอนหน้าต่างเปิดอยู่)
task.spawn(function()
	while scriptAlive do
		task.wait(0.5)
		if f.Visible and not state.isFolded then pcall(UI.refreshSections) end
	end
end)

-- =========================================================================
-- ============ v3.4: ทะเบียนเมนู • ค้นหา • ปักหมุด • ปุ่มปิดทุกอย่าง =======
--  ทุกแถวสวิตช์/แถวกรอกค่า/ปุ่มเครื่องมือ จะลงทะเบียนไว้ที่ UI.rows อัตโนมัติ
--  ทำให้ช่องค้นหา เมนูโปรด และปุ่ม Panic ใช้ได้กับทุกเมนูโดยไม่ต้องแก้ทีละแท็บ
-- =========================================================================
UI.rows = {}
if type(state.pinned) ~= "table" then state.pinned = {} end

-- ลงทะเบียนแถว + ตรวจ "กดค้าง ~0.6 วิ" เพื่อปักหมุด/เลิกปักหมุด
function UI.registerRow(row, clickBtn, name, kind)
	local e = {row = row, name = name, kind = kind, on = false}
	table.insert(UI.rows, e)
	-- ล้างรายการของหน้าต่างที่ปิดไปแล้ว (กันรายการโตไม่หยุด)
	UI._rowAdds = (UI._rowAdds or 0) + 1
	if UI._rowAdds % 40 == 0 then
		local keep = {}
		for _, x in ipairs(UI.rows) do
			if x.row and x.row.Parent then table.insert(keep, x) end
		end
		UI.rows = keep
	end
	local downAt, downPos = nil, nil
	clickBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local my = os.clock()
			downAt, downPos = my, input.Position
			task.delay(0.6, function()
				if downAt == my then
					downAt = nil
					e.lpFired = os.clock()
					UI.togglePin(name)
				end
			end)
		end
	end)
	clickBtn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			downAt = nil
		end
	end)
	clickBtn.InputChanged:Connect(function(input)
		-- ลากนิ้วเลื่อนหน้าจอ = ไม่นับเป็นการกดค้าง
		if downAt and downPos and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
			if (input.Position - downPos).Magnitude > 12 then downAt = nil end
		end
	end)
	return e
end

-- ถ้าเพิ่งกดค้างเพื่อปักหมุด ให้ข้ามการกดครั้งนั้น (ไม่สลับเปิด/ปิดเมนู)
function UI.consumeLP(e)
	if e.lpFired and os.clock() - e.lpFired < 1 then
		e.lpFired = nil
		return true
	end
	return false
end

function UI.isLive(e)
	return e.row and e.row.Parent ~= nil and e.row:IsDescendantOf(scroll)
end

-- หาว่าแถวอยู่แท็บไหน หมวดไหน
function UI.rowPath(row)
	local tabId, secKey = nil, nil
	local node = row.Parent
	while node and node ~= scroll do
		if not secKey and string.sub(node.Name, 1, 8) == "Section_" then
			secKey = string.sub(node.Name, 9)
		end
		if node.Parent == scroll and string.sub(node.Name, -4) == "Page" then
			tabId = string.sub(node.Name, 1, -5)
		end
		node = node.Parent
	end
	return tabId, secKey
end

function UI.rowPathText(row)
	local tabId, secKey = UI.rowPath(row)
	local t = (tabId and tabItems[tabId]) and tabItems[tabId].button.Text or "?"
	local sec = secKey and UI.sectionByKey[secKey]
	if sec then return t .. "  ›  " .. ((state.lang == "EN" and UI.trText and UI.trText(sec.title)) or sec.title) end
	return t
end

function UI.flashRow(row)
	local st = row:FindFirstChildOfClass("UIStroke")
	if not st then return end
	local c0, t0, th0 = st.Color, st.Transparency, st.Thickness
	for _ = 1, 2 do
		TweenService:Create(st, TweenInfo.new(0.2), {Color = UI.accent(), Transparency = 0, Thickness = 2.5}):Play()
		task.wait(0.3)
		TweenService:Create(st, TweenInfo.new(0.25), {Thickness = th0}):Play()
		task.wait(0.25)
	end
	TweenService:Create(st, TweenInfo.new(0.3), {Color = c0, Transparency = t0}):Play()
end

-- กระโดดไปยังเมนู: สลับแท็บ -> กางหมวด -> เลื่อนจอไปหา -> กระพริบขอบ
function UI.jumpTo(e)
	local tabId, secKey = UI.rowPath(e.row)
	UI.clearSearch()
	if tabId and tabItems[tabId] then switchTab(tabId) end
	local sec = secKey and UI.sectionByKey[secKey]
	if sec then sec.setOpen(true) end
	task.delay(0.45, function()
		if not e.row.Parent then return end
		local s = math.max(UI.mainScale.Scale, 0.1)
		for _ = 1, 3 do
			local err = (e.row.AbsolutePosition.Y - scroll.AbsolutePosition.Y) - 60 * s
			if math.abs(err) < 4 then break end
			scroll.CanvasPosition = Vector2.new(0, math.max(0, scroll.CanvasPosition.Y + err / s))
			task.wait()
		end
		UI.flashRow(e.row)
	end)
end

-- ---------------- เมนูโปรด (ปักหมุด) ----------------
function UI.isPinned(name)
	for i, n in ipairs(state.pinned) do
		if n == name then return i end
	end
	return nil
end

function UI.findEntry(name)
	for _, e in ipairs(UI.rows) do
		if e.name == name and UI.isLive(e) then return e end
	end
	return nil
end

function UI.togglePin(name)
	local i = UI.isPinned(name)
	if i then
		table.remove(state.pinned, i)
		sendNotification("เลิกปักหมุด", name, Color3.fromRGB(150, 165, 190))
	else
		if #state.pinned >= 12 then
			sendNotification("เมนูโปรดเต็ม", "ปักหมุดได้สูงสุด 12 เมนู", Color3.fromRGB(255, 160, 0))
			return
		end
		table.insert(state.pinned, name)
		sendNotification("⭐ ปักหมุดแล้ว", name .. "  →  แท็บ Move", Color3.fromRGB(255, 200, 40))
	end
	if UI.rebuildFavs then pcall(UI.rebuildFavs) end
	if UI.searching and UI.rerunSearch then UI.rerunSearch() end
	UI.refreshSections()
end

local function clearChildren(holder)
	for _, c in ipairs(holder:GetChildren()) do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
	end
end
UI.clearChildren = clearChildren

local function hintLabel(parent, text)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 0)
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextWrapped = true
	l.Font = Enum.Font.GothamMedium
	l.TextSize = 11.5
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.LayoutOrder = getOrder()
	l.Parent = parent
	UI.bind(l, "TextColor3", "sub")
	return l
end
UI.hintLabel = hintLabel

function UI.makeFavCard(parent, e)
	local row, rs = UI.card(parent, 44)
	local isTool = e.kind == "tool"

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, isTool and -84 or -114, 1, 0)
	lbl.Position = UDim2.new(0, 12, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = e.name
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = row
	UI.bind(lbl, "TextColor3", "text")

	local unpin = Instance.new("TextButton")
	unpin.Size = UDim2.new(0, 24, 0, 24)
	unpin.Position = UDim2.new(1, isTool and -58 or -88, 0.5, -12)
	unpin.BackgroundTransparency = 1
	unpin.Text = "×"
	unpin.Font = Enum.Font.GothamBold
	unpin.TextSize = 18
	unpin.ZIndex = 6
	unpin.Parent = row
	UI.bind(unpin, "TextColor3", "sub")
	unpin.MouseButton1Click:Connect(function() UI.togglePin(e.name) end)

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 1, 0)
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.ZIndex = 2
	btn.Parent = row

	if isTool then
		local arrow = Instance.new("TextLabel")
		arrow.Size = UDim2.new(0, 20, 1, 0)
		arrow.Position = UDim2.new(1, -28, 0, 0)
		arrow.BackgroundTransparency = 1
		arrow.Text = ">"
		arrow.Font = Enum.Font.GothamBold
		arrow.TextSize = 18
		arrow.Parent = row
		UI.bind(arrow, "TextColor3", "accent")
	else
		local pill, render = UI.makeSwitch(row, rs, -56)
		render(e.on, true)
		e.mirror = function(v) render(v) end
		pill.MouseButton1Click:Connect(function() pcall(e.activate) end)
	end
	UI.hookRowFx(row, btn, function() pcall(e.activate) end)
	return row
end

function UI.rebuildFavs()
	local sec = UI.favSec
	if not sec or not sec.Parent then return end
	clearChildren(sec)
	for _, e in ipairs(UI.rows) do e.mirror = nil end
	local shown = 0
	for _, name in ipairs(state.pinned) do
		local e = UI.findEntry(name)
		if e then
			shown = shown + 1
			UI.makeFavCard(sec, e)
		end
	end
	if shown == 0 then
		hintLabel(sec, "ยังไม่มีเมนูโปรด  •  กดค้างที่เมนูไหนก็ได้ประมาณ 0.6 วิ หรือกด ☆ ในผลค้นหา เมนูนั้นจะมาอยู่ตรงนี้")
	end
end

-- ---------------- ปุ่มปิดทุกอย่าง (Panic) ----------------
-- เมนูที่เป็น "การตั้งค่า" หรือ "ระบบป้องกัน" จะไม่ถูกปิด
UI.PANIC_SKIP = {
	"ESP Team Colors", "Built-in Anti-AFK", "Auto Rejoin", "Notify Player Join", "AFK Kick Warning",
	"Saver:", "Smooth Tween", "Magnet", "(Loop)", "แจ้งเตือนเมื่อมีแอดมิน", "ย้ายเซิร์ฟอัตโนมัติ",
	"Anti-Kick", "Streamer Mode", "Auto กลับจุดตาย", "แจ้งเตือนเมื่อถึงเป้า", "Income HUD",
	"Anti-Void", "Low HP Escape", "ตั้งเวลาออกเกม", "ออกเกมเมื่อถึงเป้า",
	"ปลดล็อก FPS", "เตือน Ping", "เตือน FPS", "ย้ายเซิร์ฟอัตโนมัติเมื่อ Ping", "รันสคริปต์ซ้ำ", "แจ้งเตือนเพื่อน", "บันทึกรายได้",
	"แสดง Quick Bar", "เปิดใช้กฎอัตโนมัติ", "พื้นหลังป้าย ESP",
	"ใช้ Pathfinding", "แสดงเส้นทางบนพื้น", "เริ่มอัตโนมัติเมื่อเข้าเกม",
	"Heatmap", "จุดร้อน", "Discord", "HUD", "Sniper:", "Server Sniper",
	"แผนงาน:", "เข็มทิศ:", "แยกสีหัวหมวด"
}
function UI.panicSkipped(e)
	local tabId = UI.rowPath(e.row)
	if tabId == "settings" then return true end
	for _, key in ipairs(UI.PANIC_SKIP) do
		if string.find(e.name, key, 1, true) then return true end
	end
	return false
end

function UI.panic(hideMenu)
	UI.muteNotif = true
	local n = 0
	for _, e in ipairs(UI.rows) do
		if e.on and e.kind ~= "tool" and UI.isLive(e) and not UI.panicSkipped(e) then
			if pcall(e.activate) then n = n + 1 end
		end
	end
	if state.macroRecording or state.macroPlaying then
		state.macroRecording = false
		state.macroPlaying = false
		n = n + 1
	end
	UI.muteNotif = false
	sendNotification("⛔ ปิดทุกฟีเจอร์แล้ว", n > 0 and (tostring(n) .. " เมนูถูกปิด") or "ไม่มีเมนูที่เปิดอยู่", Color3.fromRGB(255, 70, 90))
	UI.refreshSections()
	if hideMenu then UI.hidePanel() end
end

-- ---------------- แถบค้นหา + ปุ่ม Panic (อยู่บนสุดของทุกแท็บ) ----------------
do
	local barRow = Instance.new("Frame")
	barRow.Name = "SearchBar"
	barRow.Size = UDim2.new(1, 0, 0, 36)
	barRow.BackgroundTransparency = 1
	barRow.LayoutOrder = -2
	barRow.Parent = scroll
	UI.searchBarH = 36 + 8

	local wrap = Instance.new("Frame")
	wrap.Size = UDim2.new(1, -146, 1, 0)
	wrap.BorderSizePixel = 0
	wrap.Parent = barRow
	UI.bind(wrap, "BackgroundColor3", "surface")
	UI.bind(wrap, "BackgroundTransparency", "T:glass")
	UI.corner(wrap, "full")
	local wStroke = UI.stroke(wrap, "stroke", 1, 0.3)

	local ic = Instance.new("TextLabel")
	ic.Size = UDim2.new(0, 24, 1, 0)
	ic.Position = UDim2.new(0, 10, 0, 0)
	ic.BackgroundTransparency = 1
	ic.Text = "🔍"
	ic.TextSize = 13
	ic.Font = Enum.Font.GothamBold
	ic.Parent = wrap
	UI.bind(ic, "TextColor3", "sub")

	local box = Instance.new("TextBox")
	box.Size = UDim2.new(1, -64, 1, 0)
	box.Position = UDim2.new(0, 36, 0, 0)
	box.BackgroundTransparency = 1
	box.Text = ""
	box.PlaceholderText = "ค้นหาเมนู... เช่น fly, esp"
	box.Font = Enum.Font.GothamMedium
	box.TextSize = 13
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.ClearTextOnFocus = false
	box.Parent = wrap
	UI.bind(box, "TextColor3", "text")
	UI.bind(box, "PlaceholderColor3", "sub")

	local clearB = Instance.new("TextButton")
	clearB.Size = UDim2.new(0, 24, 0, 24)
	clearB.Position = UDim2.new(1, -28, 0.5, -12)
	clearB.BackgroundTransparency = 1
	clearB.Text = "×"
	clearB.Font = Enum.Font.GothamBold
	clearB.TextSize = 18
	clearB.Visible = false
	clearB.Parent = wrap
	UI.bind(clearB, "TextColor3", "sub")

	box.Focused:Connect(function()
		TweenService:Create(wStroke, TweenInfo.new(0.15), {Color = UI.accent(), Transparency = 0}):Play()
	end)
	box.FocusLost:Connect(function()
		TweenService:Create(wStroke, TweenInfo.new(0.15), {Color = UI.color("stroke"), Transparency = 0.3}):Play()
	end)

	-- ปุ่ม Panic (แตะ 2 ครั้งภายใน 2 วิ กันกดพลาด)
	local panicB = Instance.new("TextButton")
	panicB.Size = UDim2.new(0, 84, 1, 0)
	panicB.Position = UDim2.new(1, -84, 0, 0)
	panicB.BorderSizePixel = 0
	panicB.BackgroundColor3 = Color3.fromRGB(235, 55, 80)
	panicB.Text = "⛔ ปิดหมด"
	panicB.TextColor3 = Color3.fromRGB(255, 255, 255)
	panicB.Font = Enum.Font.GothamBold
	panicB.TextSize = 11.5
	panicB.AutoButtonColor = false
	panicB:SetAttribute("PPNoTheme", true)
	panicB.Parent = barRow
	UI.corner(panicB, "full")
	local pScale = Instance.new("UIScale")
	pScale.Parent = panicB
	local armedAt = 0
	panicB.MouseButton1Click:Connect(function()
		pScale.Scale = 0.85
		TweenService:Create(pScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		if os.clock() - armedAt < 2 then
			armedAt = 0
			panicB.Text = "⛔ ปิดหมด"
			UI.panic(false)
		else
			armedAt = os.clock()
			panicB.Text = "แตะอีกครั้ง"
			local my = armedAt
			task.delay(2, function()
				if armedAt == my then panicB.Text = "⛔ ปิดหมด" end
			end)
		end
	end)

	-- v3.9: ปุ่ม "เปิดอยู่ตอนนี้" (นับเมนูที่เปิดอยู่ แตะเพื่อดูทั้งหมด)
	local activeB = Instance.new("TextButton")
	activeB.Size = UDim2.new(0, 48, 1, 0)
	activeB.Position = UDim2.new(1, -138, 0, 0)
	activeB.BorderSizePixel = 0
	activeB.Text = "● 0"
	activeB.Font = Enum.Font.GothamBold
	activeB.TextSize = 12
	activeB.AutoButtonColor = false
	activeB.Parent = barRow
	UI.corner(activeB, "full")
	UI.bind(activeB, "BackgroundColor3", "surface")
	UI.bind(activeB, "TextColor3", "accent")
	UI.stroke(activeB, "accent", 1, 0.3)
	activeB.MouseButton1Click:Connect(function()
		if UI.openActiveNow then UI.openActiveNow() end
	end)
	task.spawn(function()
		while scriptAlive do
			task.wait(0.5)
			if f.Visible and UI.activeCount then
				local ok, n = pcall(UI.activeCount)
				if ok then activeB.Text = "● " .. tostring(n) end
			end
		end
	end)

	-- ผลการค้นหา (แสดงแทนหน้าแท็บระหว่างค้นหา)
	local results = Instance.new("Frame")
	results.Name = "SearchResults"
	results.Size = UDim2.new(1, 0, 0, 0)
	results.AutomaticSize = Enum.AutomaticSize.Y
	results.BackgroundTransparency = 1
	results.LayoutOrder = -1
	results.Visible = false
	results.Parent = scroll
	local rl = Instance.new("UIListLayout")
	rl.SortOrder = Enum.SortOrder.LayoutOrder
	rl.Padding = UDim.new(0, 6)
	rl.Parent = results
	UI.searchLayout = rl
	rl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if UI.searching then adjustPanelHeight(false) end
	end)

	local function makeResultCard(e, path)
		local row = UI.card(results, 48)
		row:SetAttribute("PPNoCompact", true)
		local isTool = e.kind == "tool"

		local nl = Instance.new("TextLabel")
		nl.Size = UDim2.new(1, -124, 0, 20)
		nl.Position = UDim2.new(0, 12, 0, 6)
		nl.BackgroundTransparency = 1
		nl.Text = e.name
		nl.Font = Enum.Font.GothamBold
		nl.TextSize = 13
		nl.TextXAlignment = Enum.TextXAlignment.Left
		nl.TextTruncate = Enum.TextTruncate.AtEnd
		nl.Parent = row
		UI.bind(nl, "TextColor3", "text")

		local pl = Instance.new("TextLabel")
		pl.Size = UDim2.new(1, -124, 0, 16)
		pl.Position = UDim2.new(0, 12, 0, 26)
		pl.BackgroundTransparency = 1
		pl.Text = path
		pl.Font = Enum.Font.GothamMedium
		pl.TextSize = 10.5
		pl.TextXAlignment = Enum.TextXAlignment.Left
		pl.TextTruncate = Enum.TextTruncate.AtEnd
		pl.Parent = row
		UI.bind(pl, "TextColor3", "sub")

		local star = Instance.new("TextButton")
		star.Size = UDim2.new(0, 28, 0, 28)
		star.Position = UDim2.new(1, -106, 0.5, -14)
		star.BackgroundTransparency = 1
		star.Font = Enum.Font.GothamBold
		star.TextSize = 17
		star.ZIndex = 6
		star.Parent = row
		local function paintStar()
			local pinned = UI.isPinned(e.name) ~= nil
			star.Text = pinned and "★" or "☆"
			star.TextColor3 = pinned and Color3.fromRGB(255, 200, 40) or UI.color("sub")
		end
		paintStar()
		star.MouseButton1Click:Connect(function()
			UI.togglePin(e.name)
			paintStar()
		end)

		local chip = Instance.new("TextButton")
		chip.Size = UDim2.new(0, 60, 0, 26)
		chip.Position = UDim2.new(1, -70, 0.5, -13)
		chip.BorderSizePixel = 0
		chip.Font = Enum.Font.GothamBold
		chip.TextSize = 11
		chip.AutoButtonColor = false
		chip.ZIndex = 6
		chip:SetAttribute("PPNoTheme", true)
		chip.Parent = row
		UI.corner(chip, "full")
		local function paintChip()
			if isTool then
				chip.Text = "เปิด"
				chip.BackgroundColor3 = UI.accent()
				chip.TextColor3 = Color3.fromRGB(255, 255, 255)
			else
				chip.Text = e.on and "ON" or "OFF"
				chip.BackgroundColor3 = e.on and UI.accent() or UI.color("surface2")
				chip.TextColor3 = e.on and Color3.fromRGB(255, 255, 255) or UI.color("sub")
			end
		end
		paintChip()
		chip.MouseButton1Click:Connect(function()
			pcall(e.activate)
			task.defer(paintChip)
		end)

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 1, 0)
		btn.BackgroundTransparency = 1
		btn.Text = ""
		btn.ZIndex = 2
		btn.Parent = row
		UI.hookRowFx(row, btn, function() UI.jumpTo(e) end)
	end

	local function runSearch(q)
		clearChildren(results)
		local count = 0
		for _, e in ipairs(UI.rows) do
			if count >= 30 then break end
			if UI.isLive(e) then
				local path = UI.rowPathText(e.row)
				if string.find(string.lower(e.name .. " " .. ((UI.trText and UI.trText(e.name)) or "") .. " " .. path), q, 1, true) then
					count = count + 1
					makeResultCard(e, path)
				end
			end
		end
		if count == 0 then
			hintLabel(results, "ไม่พบเมนูที่ตรงกับ \"" .. q .. "\"  ลองพิมพ์คำอื่น เช่น esp, tp, fps")
		end
	end

	local function currentQuery()
		local t = box.Text
		t = string.gsub(t, "^%s+", "")
		t = string.gsub(t, "%s+$", "")
		return string.lower(t)
	end

	function UI.endSearch()
		if not UI.searching then return end
		UI.searching = false
		results.Visible = false
		clearChildren(results)
		local d = tabItems[activeTabId]
		if d then d.page.Visible = true end
		adjustPanelHeight(true)
	end

	function UI.rerunSearch()
		local q = currentQuery()
		if q == "" then UI.endSearch() return end
		UI.searching = true
		for _, d in pairs(tabItems) do d.page.Visible = false end
		results.Visible = true
		runSearch(q)
		adjustPanelHeight(false)
	end

	local token = 0
	function UI.clearSearch()
		token = token + 1
		if box.Text ~= "" then box.Text = "" end
		clearB.Visible = false
		UI.endSearch()
	end

	box:GetPropertyChangedSignal("Text"):Connect(function()
		clearB.Visible = box.Text ~= ""
		token = token + 1
		local my = token
		task.delay(0.15, function()
			if my ~= token then return end
			UI.rerunSearch()
			if UI.searching then scroll.CanvasPosition = Vector2.new(0, 0) end
		end)
	end)
	clearB.MouseButton1Click:Connect(function() UI.clearSearch() end)
end

-- =========================================================================
-- ============ v3.4: X-RAY • CROSSHAIR • STREAMER MODE ===================
-- =========================================================================
-- ---------- X-Ray: ทำให้ผนัง/สิ่งของโปร่งใส (เฉพาะเครื่องเรา ไม่แตะตัวละคร/NPC) ----------
UI._xrayParts = setmetatable({}, {__mode = "k"})
function UI.applyXray(on)
	if UI._xrayConn then UI._xrayConn:Disconnect(); UI._xrayConn = nil end
	UI._xrayToken = (UI._xrayToken or 0) + 1
	for p in pairs(UI._xrayParts) do
		pcall(function() p.LocalTransparencyModifier = 0 end)
	end
	UI._xrayParts = setmetatable({}, {__mode = "k"})
	if not on then return end

	local my = UI._xrayToken
	local alpha = math.clamp((tonumber(state.xrayValue) or 70) / 100, 0, 0.95)
	local function isCharPart(p)
		local m = p:FindFirstAncestorOfClass("Model")
		while m do
			if m:FindFirstChildOfClass("Humanoid") then return true end
			m = m:FindFirstAncestorOfClass("Model")
		end
		return false
	end
	local function doPart(p)
		if p:IsA("BasePart") and not p:IsA("Terrain") and not isCharPart(p) then
			p.LocalTransparencyModifier = alpha
			UI._xrayParts[p] = true
		end
	end
	task.spawn(function()
		local list = Workspace:GetDescendants()
		for i, o in ipairs(list) do
			if UI._xrayToken ~= my then return end
			pcall(doPart, o)
			if i % 2500 == 0 then task.wait() end
		end
	end)
	UI._xrayConn = Workspace.DescendantAdded:Connect(function(o)
		if UI._xrayToken == my then task.defer(function() pcall(doPart, o) end) end
	end)
end

-- ---------- Crosshair: เป้ากลางจอ ----------
UI.CROSS_COLORS = {
	["ขาว"] = Color3.fromRGB(255, 255, 255),
	["แดง"] = Color3.fromRGB(255, 60, 70),
	["เขียว"] = Color3.fromRGB(60, 255, 120)
}
function UI.crossColor()
	return UI.CROSS_COLORS[state.crossColor] or UI.accent()
end

function UI.applyCrosshair(on)
	if UI._crossGui then pcall(function() UI._crossGui:Destroy() end); UI._crossGui = nil end
	if not on then return end

	local gui = Instance.new("ScreenGui")
	gui.Name = "Phumipad_Crosshair"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 60
	safeParentGui(gui)
	UI._crossGui = gui

	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.new(0.5, 0, 0.5, 0)
	holder.Size = UDim2.new(0, 0, 0, 0)
	holder.BackgroundTransparency = 1
	holder.Parent = gui

	local sz = math.clamp(tonumber(state.crossSize) or 10, 2, 60)
	local col = UI.crossColor()
	local parts = {}
	local function piece(w, h, x, y, rot)
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = UDim2.new(0, w, 0, h)
		b.Position = UDim2.new(0, x, 0, y)
		b.Rotation = rot or 0
		b.BorderSizePixel = 0
		b.BackgroundColor3 = col
		b.Parent = holder
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(0, 0, 0)
		st.Transparency = 0.35
		st.Thickness = 1
		st.Parent = b
		table.insert(parts, b)
		return b
	end

	local style = state.crossStyle
	if style == "X" then
		piece(2, sz * 2, 0, 0, 45)
		piece(2, sz * 2, 0, 0, -45)
	elseif style == "จุด" then
		local d = math.max(4, math.floor(sz / 2))
		UI.corner(piece(d, d, 0, 0), "full")
	elseif style == "วงกลม" then
		local ring = Instance.new("Frame")
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Size = UDim2.new(0, sz * 2, 0, sz * 2)
		ring.BackgroundTransparency = 1
		ring.Parent = holder
		UI.corner(ring, "full")
		local rs = Instance.new("UIStroke")
		rs.Thickness = 2
		rs.Color = col
		rs.Parent = ring
		ring:SetAttribute("ring", true)
		table.insert(parts, ring)
		UI.corner(piece(3, 3, 0, 0), "full")
	else -- "+"
		local gap = 3
		piece(2, sz, 0, -(gap + sz / 2))
		piece(2, sz, 0, gap + sz / 2)
		piece(sz, 2, -(gap + sz / 2), 0)
		piece(sz, 2, gap + sz / 2, 0)
	end

	table.insert(UI.onApply, {owner = holder, fn = function()
		local c = UI.crossColor()
		for _, p in ipairs(parts) do
			if p:GetAttribute("ring") then
				local st = p:FindFirstChildOfClass("UIStroke")
				if st then st.Color = c end
			else
				p.BackgroundColor3 = c
			end
		end
	end})
end

-- ---------- Streamer Mode: ซ่อนชื่อเราบนหัวและใน UI ของเกม (เฉพาะจอเรา) ----------
UI._stTexts = setmetatable({}, {__mode = "k"})
UI._stBB = setmetatable({}, {__mode = "k"})
local function escapePattern(s) return (string.gsub(s, "%p", "%%%0")) end

function UI.applyStreamer(on)
	UI._stToken = (UI._stToken or 0) + 1
	local my = UI._stToken
	-- คืนค่าเดิมทั้งหมดก่อน
	for lbl, orig in pairs(UI._stTexts) do
		pcall(function() if lbl.Parent then lbl.Text = orig end end)
	end
	UI._stTexts = setmetatable({}, {__mode = "k"})
	for bb in pairs(UI._stBB) do pcall(function() bb.Enabled = true end) end
	UI._stBB = setmetatable({}, {__mode = "k"})
	if UI._stHum then
		pcall(function() if UI._stHum.Parent then UI._stHum.DisplayDistanceType = UI._stHumOrig end end)
		UI._stHum = nil
	end
	if UI._stListHidden then
		pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true) end)
		UI._stListHidden = false
	end
	if not on then return end

	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		UI._stListHidden = true
	end)

	local names = {player.Name}
	if player.DisplayName ~= player.Name then table.insert(names, player.DisplayName) end
	-- ชื่อยาวก่อน กันแทนที่ซ้อนกัน
	table.sort(names, function(a, b) return #a > #b end)

	local function scrub()
		local fake = tostring(state.streamerName or "Player")
		if fake == "" then fake = "Player" end
		local repl = string.gsub(fake, "%%", "%%%%")
		local char = player.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum and UI._stHum ~= hum then
				UI._stHum = hum
				UI._stHumOrig = hum.DisplayDistanceType
			end
			if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BillboardGui") and d.Enabled then
					d.Enabled = false
					UI._stBB[d] = true
				end
			end
		end
		for _, d in ipairs(playerGui:GetDescendants()) do
			if d:IsA("BillboardGui") and d.Enabled and char and d.Adornee and d.Adornee:IsDescendantOf(char) then
				d.Enabled = false
				UI._stBB[d] = true
			elseif (d:IsA("TextLabel") or d:IsA("TextButton")) and not d:IsDescendantOf(sg) then
				local t = d.Text
				for _, nm in ipairs(names) do
					if nm ~= "" and string.find(t, nm, 1, true) then
						if UI._stTexts[d] == nil then UI._stTexts[d] = t end
						t = string.gsub(t, escapePattern(nm), repl)
					end
				end
				if t ~= d.Text then d.Text = t end
			end
		end
	end

	task.spawn(function()
		while scriptAlive and UI._stToken == my and state.streamerMode do
			pcall(scrub)
			task.wait(1)
		end
	end)
end

-- =========================================================================
-- ============ v3.6: Inspector • Anti-Void • Air Walk • Wall Climb • Zoom ==
-- ============        Minimap • No Fog • Hide UI • Exit Timer • Low HP     ==
-- =========================================================================
do
local function getRoot()
	local c = player.Character
	if not c then return nil, nil, nil end
	return c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid"), c
end
UI.getRoot = getRoot

local function isTyping()
	return UserInputService:GetFocusedTextBox() ~= nil
end

function UI.copy(text)
	text = tostring(text)
	local ok = false
	if type(setclipboard) == "function" then ok = pcall(setclipboard, text)
	elseif type(toclipboard) == "function" then ok = pcall(toclipboard, text)
	elseif syn and syn.write_clipboard then ok = pcall(syn.write_clipboard, text) end
	if ok then
		sendNotification("คัดลอกแล้ว", string.sub(text, 1, 70), UI.accent())
	else
		sendNotification("คัดลอกไม่ได้", "executor นี้ไม่รองรับ setclipboard", Color3.fromRGB(255, 80, 80))
	end
	return ok
end

local function fmtV3(v)
	return string.format("%.1f, %.1f, %.1f", v.X, v.Y, v.Z)
end

-- ---------------- Anti-Void: ตกแมพแล้ววาร์ปกลับจุดล่าสุดที่ยืนได้ ----------------
UI._av = {}
function UI.applyAntiVoid(on)
	local A = UI._av
	if A.conn then A.conn:Disconnect(); A.conn = nil end
	A.lastSafe, A.char = nil, nil
	if not on then return end
	A.lastSave, A.cool = 0, 0
	A.conn = RunService.Heartbeat:Connect(function()
		local root, hum, char = getRoot()
		if not root or not hum or hum.Health <= 0 then return end
		if A.char ~= char then A.char = char; A.lastSafe = nil end
		local now = os.clock()
		if hum.FloorMaterial ~= Enum.Material.Air and now - A.lastSave > 0.4 then
			A.lastSave = now
			A.lastSafe = root.CFrame
		end
		-- ไม่ทำงานตอนบิน/Freecam (ผู้เล่นตั้งใจลอย/ลงเอง)
		if now < A.cool or state.flyEnabled or state.freecamEnabled then return end
		local pos = root.Position
		local dist = math.max(tonumber(state.antiVoidDist) or 120, 20)
		local nearVoid = pos.Y < Workspace.FallenPartsDestroyHeight + 60
		local fellFar = A.lastSafe ~= nil and (A.lastSafe.Position.Y - pos.Y) > dist and root.AssemblyLinearVelocity.Y < -5
		if nearVoid or fellFar then
			local target = A.lastSafe
			if not target then
				local sp = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
				target = sp and (sp.CFrame + Vector3.new(0, 4, 0)) or nil
			end
			if target then
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
				root.CFrame = target + Vector3.new(0, 3, 0)
				A.cool = now + 1.5
				sendNotification("🛟 Anti-Void", "ตกแมพ วาร์ปกลับจุดล่าสุดที่ยืนได้แล้ว", Color3.fromRGB(0, 210, 255))
			end
		end
	end)
end

-- ---------------- Air Walk: พื้นล่องหนใต้เท้า เดินบนอากาศ/น้ำ ----------------
UI._aw = {}
function UI.applyAirWalk(on)
	local A = UI._aw
	if A.conn then A.conn:Disconnect(); A.conn = nil end
	if A.part then pcall(function() A.part:Destroy() end); A.part = nil end
	if A.gui then pcall(function() A.gui:Destroy() end); A.gui = nil end
	A.level, A.dir = nil, 0
	if not on then return end

	local function feetY(root, hum)
		return root.Position.Y - root.Size.Y / 2 - (hum and hum.HipHeight or 2)
	end

	local part = Instance.new("Part")
	part.Name = "PP_AirWalk"
	part.Size = Vector3.new(7, 0.6, 7)
	part.Anchored = true
	part.CanCollide = true
	part.CanQuery = true -- v3.7: ให้ตัวละครรู้ว่ายืนบนพื้น (เดิน/กระโดดได้ปกติ, Anti-Void จำจุดได้)
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Color = UI.accent()
	part.Transparency = 0.85
	part.Parent = Workspace
	A.part = part

	-- ปุ่ม ▲ ▼ ขึ้น/ลงระดับ (กดค้าง) ใช้ได้ทั้งมือถือและ PC (PC กด E/Q ได้ด้วย)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Phumipad_AirWalk"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 12
	safeParentGui(gui)
	A.gui = gui
	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(0, 56, 0, 122)
	holder.Position = UDim2.new(1, -72, 0.5, -90)
	holder.BackgroundTransparency = 1
	holder.Parent = gui
	local function mkBtn(text, y, dir)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0, 56, 0, 56)
		b.Position = UDim2.new(0, 0, 0, y)
		b.BackgroundColor3 = Color3.fromRGB(12, 18, 30)
		b.BackgroundTransparency = 0.2
		b.Text = text
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
		b.Font = Enum.Font.GothamBlack
		b.TextSize = 22
		b.AutoButtonColor = false
		b.Parent = holder
		Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
		local st = Instance.new("UIStroke")
		st.Color = UI.accent()
		st.Thickness = 1.6
		st.Parent = b
		b.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				A.dir = dir
				b.BackgroundColor3 = UI.accent()
			end
		end)
		b.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if A.dir == dir then A.dir = 0 end
				b.BackgroundColor3 = Color3.fromRGB(12, 18, 30)
			end
		end)
	end
	mkBtn("▲", 0, 1)
	mkBtn("▼", 66, -1)

	A.conn = RunService.Heartbeat:Connect(function(dt)
		local root, hum = getRoot()
		if not root then return end
		local fy = feetY(root, hum)
		if A.level == nil then A.level = fy end
		local dir = A.dir or 0
		if dir == 0 and not isTyping() and not state.flyEnabled then
			if UserInputService:IsKeyDown(Enum.KeyCode.E) then dir = 1
			elseif UserInputService:IsKeyDown(Enum.KeyCode.Q) then dir = -1 end
		end
		if dir ~= 0 then A.level = A.level + dir * 14 * math.min(dt, 0.1) end
		-- ตัวละครลงไปต่ำกว่าพื้น (วาร์ป/เกิดใหม่) -> ย้ายพื้นตามลงไป
		if fy < A.level - 6 then A.level = fy end
		part.CFrame = CFrame.new(root.Position.X, A.level - part.Size.Y / 2, root.Position.Z)
	end)
end

-- ---------------- Wall Climb: เดินชนกำแพงแล้วปีนขึ้น ----------------
UI._wc = {}
function UI.applyWallClimb(on)
	local W = UI._wc
	if W.conn then W.conn:Disconnect(); W.conn = nil end
	if not on then return end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	W.conn = RunService.Heartbeat:Connect(function()
		local root, hum, char = getRoot()
		if not root or not hum or hum.Health <= 0 or state.flyEnabled then return end
		local md = hum.MoveDirection
		local flat = Vector3.new(md.X, 0, md.Z)
		if flat.Magnitude < 0.1 then return end
		params.FilterDescendantsInstances = {char, UI._aw.part}
		local dir = flat.Unit * 2.4
		local res = Workspace:Raycast(root.Position, dir, params)
			or Workspace:Raycast(root.Position - Vector3.new(0, 1.8, 0), dir, params)
		if res and math.abs(res.Normal.Y) < 0.5 then
			local inst = res.Instance
			if inst and (inst:IsA("Terrain") or inst.CanCollide) then
				local v = root.AssemblyLinearVelocity
				local sp = math.clamp(tonumber(state.climbSpeed) or 20, 4, 100)
				root.AssemblyLinearVelocity = Vector3.new(v.X, sp, v.Z)
			end
		end
	end)
end

-- ---------------- Unlock Zoom: ซูมกล้องออกได้ไกล + ปลดล็อกมุมมองบุคคลที่ 1 ----------------
function UI.applyZoom(on)
	UI._zoomToken = (UI._zoomToken or 0) + 1
	local my = UI._zoomToken
	if not on then
		local o = UI._zoomOrig
		if o then
			pcall(function()
				player.CameraMaxZoomDistance = o.max
				player.CameraMinZoomDistance = o.min
				player.CameraMode = o.mode
			end)
		end
		UI._zoomOrig = nil
		return
	end
	if not UI._zoomOrig then
		UI._zoomOrig = {max = player.CameraMaxZoomDistance, min = player.CameraMinZoomDistance, mode = player.CameraMode}
	end
	task.spawn(function()
		while scriptAlive and UI._zoomToken == my do
			pcall(function()
				local mx = math.clamp(tonumber(state.zoomMax) or 1000, 20, 100000)
				if player.CameraMaxZoomDistance ~= mx then player.CameraMaxZoomDistance = mx end
				if player.CameraMinZoomDistance > 0.5 then player.CameraMinZoomDistance = 0.5 end
				if player.CameraMode == Enum.CameraMode.LockFirstPerson then player.CameraMode = Enum.CameraMode.Classic end
			end)
			task.wait(1)
		end
	end)
end

-- ---------------- Remove Fog / Effects ----------------
function UI.applyNoFog(on)
	UI._fogToken = (UI._fogToken or 0) + 1
	local my = UI._fogToken
	local B = UI._fogBak
	if not on then
		if B then
			pcall(function()
				Lighting.FogEnd = B.fogEnd
				Lighting.FogStart = B.fogStart
			end)
			for atm, v in pairs(B.atm) do
				pcall(function()
					if atm.Parent then atm.Density, atm.Haze, atm.Glare = v[1], v[2], v[3] end
				end)
			end
			for fx, en in pairs(B.fx) do
				pcall(function() if fx.Parent then fx.Enabled = en end end)
			end
		end
		UI._fogBak = nil
		return
	end
	if not B then
		B = {fogEnd = Lighting.FogEnd, fogStart = Lighting.FogStart,
			atm = setmetatable({}, {__mode = "k"}), fx = setmetatable({}, {__mode = "k"})}
		UI._fogBak = B
	end
	local function sweep(container)
		for _, d in ipairs(container:GetChildren()) do
			if d:IsA("Atmosphere") then
				if not B.atm[d] then B.atm[d] = {d.Density, d.Haze, d.Glare} end
				d.Density, d.Haze, d.Glare = 0, 0, 0
			elseif d:IsA("BlurEffect") or d:IsA("DepthOfFieldEffect") then
				if B.fx[d] == nil then B.fx[d] = d.Enabled end
				d.Enabled = false
			end
		end
	end
	task.spawn(function()
		while scriptAlive and UI._fogToken == my do
			pcall(function()
				Lighting.FogEnd = 1e6
				Lighting.FogStart = 1e6
				sweep(Lighting)
				if Workspace.CurrentCamera then sweep(Workspace.CurrentCamera) end
			end)
			task.wait(1)
		end
	end)
end

-- ---------------- Hide Game UI: ซ่อน UI ของเกม (ไม่ซ่อนจอยมือถือ/เมนูเรา) ----------------
UI.HIDE_KEEP = {TouchGui = true, ControlGui = true, StalkerUI = true, SpectateUI = true,
	UniversalSpeedAdjustGui = true, TeleportUI = true, Freecam = true}
UI._hidBak = setmetatable({}, {__mode = "k"})
function UI.applyHideUI(on)
	UI._hideToken = (UI._hideToken or 0) + 1
	local my = UI._hideToken
	for g in pairs(UI._hidBak) do pcall(function() g.Enabled = true end) end
	UI._hidBak = setmetatable({}, {__mode = "k"})
	if UI._coreHidden then
		pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
		UI._coreHidden = false
		-- Streamer Mode ยังเปิดอยู่ -> ซ่อน Player List ต่อ
		if state.streamerMode then
			pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end)
		end
	end
	if not on then return end
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
		UI._coreHidden = true
	end)
	task.spawn(function()
		while scriptAlive and UI._hideToken == my do
			for _, g in ipairs(playerGui:GetChildren()) do
				if g:IsA("ScreenGui") and g ~= sg and g.Enabled and not UI.HIDE_KEEP[g.Name]
					and string.sub(g.Name, 1, 8) ~= "Phumipad" then
					g.Enabled = false
					UI._hidBak[g] = true
				end
			end
			task.wait(0.5)
		end
	end)
end

-- ---------------- Minimap / เรดาร์ (หมุนตามกล้อง • ด้านบน = ทิศที่มอง) ----------------
UI._mm = {hums = setmetatable({}, {__mode = "k"})}
function UI.applyMinimap(on)
	local M = UI._mm
	M.token = (M.token or 0) + 1
	local my = M.token
	if M.gui then pcall(function() M.gui:Destroy() end); M.gui = nil end
	if M.addConn then M.addConn:Disconnect(); M.addConn = nil end
	if not on then return end

	local SIZE = 170
	local gui = Instance.new("ScreenGui")
	gui.Name = "Phumipad_Minimap"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 14
	safeParentGui(gui)
	M.gui = gui

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, SIZE, 0, SIZE)
	frame.Position = UDim2.new(1, -SIZE - 14, 0, 70)
	frame.BackgroundColor3 = Color3.fromRGB(8, 12, 22)
	frame.BackgroundTransparency = 0.25
	frame.Active = true
	frame.Parent = gui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(1, 0)
	local st = Instance.new("UIStroke")
	st.Color = UI.accent()
	st.Thickness = 1.6
	st.Transparency = 0.2
	st.Parent = frame
	for _, rot in ipairs({0, 90}) do
		local ln = Instance.new("Frame")
		ln.AnchorPoint = Vector2.new(0.5, 0.5)
		ln.Position = UDim2.new(0.5, 0, 0.5, 0)
		ln.Size = UDim2.new(0, SIZE - 20, 0, 1)
		ln.Rotation = rot
		ln.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		ln.BackgroundTransparency = 0.88
		ln.BorderSizePixel = 0
		ln.Parent = frame
	end
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.new(0.5, 0, 0.5, 0)
	ring.Size = UDim2.new(0.5, 0, 0.5, 0)
	ring.BackgroundTransparency = 1
	ring.Parent = frame
	Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
	local rs = Instance.new("UIStroke")
	rs.Color = Color3.fromRGB(255, 255, 255)
	rs.Transparency = 0.85
	rs.Parent = ring
	local me = Instance.new("TextLabel")
	me.AnchorPoint = Vector2.new(0.5, 0.5)
	me.Position = UDim2.new(0.5, 0, 0.5, 0)
	me.Size = UDim2.new(0, 16, 0, 16)
	me.BackgroundTransparency = 1
	me.Text = "▲"
	me.TextColor3 = UI.accent()
	me.Font = Enum.Font.GothamBlack
	me.TextSize = 14
	me.ZIndex = 5
	me.Parent = frame
	local rangeLbl = Instance.new("TextLabel")
	rangeLbl.AnchorPoint = Vector2.new(0.5, 1)
	rangeLbl.Position = UDim2.new(0.5, 0, 1, -6)
	rangeLbl.Size = UDim2.new(0, 90, 0, 14)
	rangeLbl.BackgroundTransparency = 1
	rangeLbl.TextColor3 = Color3.fromRGB(200, 210, 230)
	rangeLbl.Font = Enum.Font.GothamMedium
	rangeLbl.TextSize = 10
	rangeLbl.Parent = frame
	makeDraggable(frame, frame)

	-- เก็บ Humanoid ของ NPC ไว้ล่วงหน้า (ไม่สแกนทั้งแมพทุกเฟรม)
	task.spawn(function()
		local list = Workspace:GetDescendants()
		for i, d in ipairs(list) do
			if M.token ~= my then return end
			if d:IsA("Humanoid") then M.hums[d] = true end
			if i % 3000 == 0 then task.wait() end
		end
	end)
	M.addConn = Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Humanoid") then M.hums[d] = true end
	end)

	local dots = {}
	local function dot(i)
		local d = dots[i]
		if not d then
			d = Instance.new("Frame")
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.Size = UDim2.new(0, 7, 0, 7)
			d.BorderSizePixel = 0
			d.ZIndex = 4
			d.Parent = frame
			Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
			dots[i] = d
		end
		return d
	end

	task.spawn(function()
		while scriptAlive and M.token == my and frame.Parent do
			local root = getRoot()
			local cam = Workspace.CurrentCamera
			local used = 0
			local range = math.max(tonumber(state.minimapRange) or 150, 20)
			rangeLbl.Text = tostring(math.floor(range)) .. " studs"
			if root and cam then
				local look = cam.CFrame.LookVector
				local flat = Vector3.new(look.X, 0, look.Z)
				if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
				flat = flat.Unit
				local fx, fz = flat.X, flat.Z
				local radius = SIZE / 2 - 8
				local function plot(pos, color, clampEdge)
					local rx, rz = pos.X - root.Position.X, pos.Z - root.Position.Z
					local sx = (-rx * fz + rz * fx) / range * radius
					local sy = -(rx * fx + rz * fz) / range * radius
					local mag = math.sqrt(sx * sx + sy * sy)
					local alpha = 0
					if mag > radius then
						if not clampEdge then return end
						sx, sy = sx / mag * radius, sy / mag * radius
						alpha = 0.5
					end
					used = used + 1
					local d = dot(used)
					d.Visible = true
					d.BackgroundColor3 = color
					d.BackgroundTransparency = alpha
					d.Position = UDim2.new(0.5, sx, 0.5, sy)
				end
				local playerChars = {}
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= player and p.Character then
						playerChars[p.Character] = true
						local r = p.Character:FindFirstChild("HumanoidRootPart")
						local h = p.Character:FindFirstChildOfClass("Humanoid")
						if r and h and h.Health > 0 then
							local col = (p.Team and p.TeamColor) and p.TeamColor.Color or Color3.fromRGB(255, 80, 95)
							plot(r.Position, col, true)
						end
					end
				end
				for h in pairs(M.hums) do
					if used > 120 then break end
					local m = h.Parent
					if not h:IsDescendantOf(Workspace) then
						M.hums[h] = nil
					elseif m and not playerChars[m] and m ~= player.Character and h.Health > 0 then
						local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
						if r then plot(r.Position, Color3.fromRGB(255, 205, 60), false) end
					end
				end
				-- v3.15: จุดร้อน Heatmap
				if UI.mmExtraMarks then
					local okM, marks = pcall(UI.mmExtraMarks)
					if okM and type(marks) == "table" then
						for _, mk in ipairs(marks) do
							if used > 150 then break end
							plot(mk.pos, mk.color, false)
						end
					end
				end
			end
			for i = used + 1, #dots do dots[i].Visible = false end
			me.TextColor3 = UI.accent()
			st.Color = UI.accent()
			task.wait(0.1)
		end
	end)
end

-- ---------------- Object Inspector: แตะวัตถุแล้วดูข้อมูล/คัดลอก/ส่งไปตัวกรอง ----------------
UI._insp = {}
local function addToFilter(boxKey, stateKey, name)
	local cur = tostring(state[stateKey] or "")
	for word in string.gmatch(string.lower(cur), "[^,]+") do
		if string.match(word, "^%s*(.-)%s*$") == string.lower(name) then
			return false
		end
	end
	state[stateKey] = (cur == "" and name) or (cur .. ", " .. name)
	local box = UI.filterBoxes and UI.filterBoxes[boxKey]
	if box and box.Parent then box.Text = state[stateKey] end
	return true
end

function UI.inspect(inst)
	local I = UI._insp
	if not inst or not inst.Parent then return end
	I.target = inst

	if I.hl then pcall(function() I.hl:Destroy() end) end
	local hl = Instance.new("Highlight")
	hl.Adornee = inst
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.FillColor = UI.accent()
	hl.FillTransparency = 0.65
	hl.OutlineColor = Color3.fromRGB(255, 255, 255)
	safeParentGui(hl)
	I.hl = hl

	if not I.win or not I.win.gui.Parent then
		local w = UI.window("Phumipad_Inspector", "Object Inspector", "🔎", 330)
		I.win = w
		local info = Instance.new("TextLabel")
		info.Size = UDim2.new(1, 0, 0, 0)
		info.AutomaticSize = Enum.AutomaticSize.Y
		info.BackgroundTransparency = 1
		info.TextWrapped = true
		info.RichText = true
		info.TextXAlignment = Enum.TextXAlignment.Left
		info.TextYAlignment = Enum.TextYAlignment.Top
		info.Font = Enum.Font.GothamMedium
		info.TextSize = 12
		info.LayoutOrder = getOrder()
		info.Parent = w.content
		UI.bind(info, "TextColor3", "text")
		I.info = info
		local function tgt() return I.target end
		UI.buttonPair(w.content, "คัดลอกชื่อ", "ghost", function()
			if tgt() then UI.copy(tgt().Name) end
		end, "คัดลอก Path", "ghost", function()
			if tgt() then UI.copy(tgt():GetFullName()) end
		end)
		UI.buttonPair(w.content, "คัดลอกตำแหน่ง", "ghost", function()
			local t = tgt()
			local p = t and (t:IsA("BasePart") and t.Position or (t:IsA("Model") and t:GetPivot().Position))
			if p then UI.copy(string.format("Vector3.new(%.2f, %.2f, %.2f)", p.X, p.Y, p.Z)) end
		end, "วาร์ปไปหา", "ghost", function()
			local t = tgt()
			local root = getRoot()
			local p = t and (t:IsA("BasePart") and t.Position or (t:IsA("Model") and t:GetPivot().Position))
			if root and p then
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.new(p + Vector3.new(0, 4, 0))
			end
		end)
		UI.buttonPair(w.content, "⬆ เลือกตัวแม่ (Parent)", "ghost", function()
			local t = tgt()
			if t and t.Parent and t.Parent ~= Workspace and t.Parent ~= game then UI.inspect(t.Parent) end
		end, "ส่งไป Object ESP", "primary", function()
			local t = tgt()
			if not t then return end
			if addToFilter("ชื่อของที่จะหา", "objEspFilter", t.Name) then
				if state.objEsp then UI.applyObjectESP(true) end
				sendNotification("Object ESP", "เพิ่ม \"" .. t.Name .. "\" แล้ว • เปิดสวิตช์ Object ESP ในแท็บ Visual", UI.accent())
			else
				sendNotification("Object ESP", "มีชื่อนี้อยู่แล้ว", Color3.fromRGB(255, 160, 0))
			end
		end)
		UI.buttonPair(w.content, "ส่งไป Auto Collect", "ghost", function()
			local t = tgt()
			if t and addToFilter("กรองชื่อของ (เว้นว่าง = Tool ทุกชิ้น)", "autoCollectFilter", t.Name) then
				sendNotification("Auto Collect", "เพิ่ม \"" .. t.Name .. "\" ในตัวกรองแล้ว", UI.accent())
			end
		end, "ส่งไป Auto Interact", "ghost", function()
			local t = tgt()
			if not t then return end
			local pp = t:FindFirstChildWhichIsA("ProximityPrompt", true)
				or (t.Parent and t.Parent:FindFirstChildWhichIsA("ProximityPrompt", true))
			local word = pp and ((pp.ActionText ~= "" and pp.ActionText) or pp.ObjectText) or nil
			if not word or word == "" then
				sendNotification("Auto Interact", "วัตถุนี้ไม่มีปุ่มโต้ตอบ (ProximityPrompt)", Color3.fromRGB(255, 160, 0))
				return
			end
			if addToFilter("กรองชื่อปุ่ม (เว้นว่าง = ทุกปุ่ม)", "autoInteractFilter", word) then
				sendNotification("Auto Interact", "เพิ่ม \"" .. word .. "\" ในตัวกรองแล้ว", UI.accent())
			end
		end)
	end

	-- ข้อมูลวัตถุ
	local lines = {}
	local function add(k, v) table.insert(lines, "<b>" .. k .. ":</b> " .. tostring(v)) end
	local function esc(s) return (string.gsub(tostring(s), "[<>&]", {["<"] = "&lt;", [">"] = "&gt;", ["&"] = "&amp;"})) end
	add("ชื่อ", esc(inst.Name))
	add("ประเภท", inst.ClassName)
	add("Path", esc(inst:GetFullName()))
	local pos
	if inst:IsA("BasePart") then
		pos = inst.Position
		add("ขนาด", fmtV3(inst.Size))
		add("Anchored / CanCollide", tostring(inst.Anchored) .. " / " .. tostring(inst.CanCollide))
		add("ความใส", string.format("%.2f", inst.Transparency))
	elseif inst:IsA("Model") then
		pos = inst:GetPivot().Position
	end
	if pos then
		add("ตำแหน่ง", fmtV3(pos))
		local root = getRoot()
		if root then add("ระยะ", string.format("%d studs", math.floor((root.Position - pos).Magnitude))) end
	end
	local model = inst:FindFirstAncestorOfClass("Model")
	if model then add("อยู่ใน Model", esc(model.Name)) end
	add("ลูก (Children)", #inst:GetChildren())
	local prompts = {}
	local searchIn = (inst.Parent and inst.Parent ~= Workspace) and inst.Parent or inst
	for _, d in ipairs(searchIn:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			table.insert(prompts, esc((d.ActionText ~= "" and d.ActionText or "?") .. (d.ObjectText ~= "" and (" • " .. d.ObjectText) or "")))
			if #prompts >= 3 then break end
		end
	end
	if #prompts > 0 then add("ปุ่มโต้ตอบ", table.concat(prompts, ", ")) end
	local cd = inst:FindFirstChildWhichIsA("ClickDetector", true) or (inst.Parent and inst.Parent:FindFirstChildWhichIsA("ClickDetector"))
	if cd then add("ClickDetector", "มี") end
	local attrs = {}
	for k, v in pairs(inst:GetAttributes()) do
		table.insert(attrs, esc(k .. "=" .. tostring(v)))
		if #attrs >= 4 then break end
	end
	if #attrs > 0 then add("Attributes", table.concat(attrs, ", ")) end
	I.info.Text = table.concat(lines, "\n")
end

function UI.applyInspector(on)
	local I = UI._insp
	if I.began then I.began:Disconnect(); I.began = nil end
	if I.ended then I.ended:Disconnect(); I.ended = nil end
	if I.hl then pcall(function() I.hl:Destroy() end); I.hl = nil end
	if not on then
		if I.win then pcall(I.win.close); I.win = nil end
		return
	end
	sendNotification("Object Inspector", UserInputService.TouchEnabled and "แตะวัตถุเพื่อดูข้อมูล" or "คลิกวัตถุเพื่อดูข้อมูล", UI.accent())
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local downs = {}
	-- นับเป็น "แตะ" เฉพาะกดแล้วปล่อยเร็ว และไม่ลากหมุนกล้อง
	I.began = UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			downs[input] = {t = os.clock(), p = input.Position}
		end
	end)
	I.ended = UserInputService.InputEnded:Connect(function(input)
		local d = downs[input]
		downs[input] = nil
		if not d then return end
		if os.clock() - d.t > 0.35 or (input.Position - d.p).Magnitude > 12 then return end
		local isMouse = input.UserInputType == Enum.UserInputType.MouseButton1
		if isMouse and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt)) then
			return -- ปล่อยให้ Click TP / Click Delete ทำงาน
		end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local ray
		if isMouse then
			local m = UserInputService:GetMouseLocation()
			ray = cam:ViewportPointToRay(m.X, m.Y)
		else
			ray = cam:ScreenPointToRay(input.Position.X, input.Position.Y)
		end
		params.FilterDescendantsInstances = {player.Character, UI._aw.part}
		local res = Workspace:Raycast(ray.Origin, ray.Direction * 3000, params)
		if res and res.Instance and not res.Instance:IsA("Terrain") then
			UI.inspect(res.Instance)
		end
	end)
end

-- ---------------- Low HP Escape: เลือดต่ำ -> วาร์ปไปจุดปลอดภัย ----------------
function UI.safeSpotCF()
	local t = state.safeSpot
	if type(t) == "table" and #t == 12 then
		local ok, cf = pcall(function() return CFrame.new(table.unpack(t)) end)
		if ok then return cf end
	end
	return nil
end

function UI.applyLowHp(on)
	UI._hpToken = (UI._hpToken or 0) + 1
	local my = UI._hpToken
	if not on then return end
	task.spawn(function()
		local armed, lastHum = true, nil
		while scriptAlive and UI._hpToken == my do
			local root, hum = getRoot()
			if hum ~= lastHum then lastHum = hum; armed = true end
			if root and hum and hum.Health > 0 and hum.MaxHealth > 0 then
				local pct = hum.Health / hum.MaxHealth * 100
				local limit = math.clamp(tonumber(state.lowHpPct) or 30, 1, 95)
				if armed and pct <= limit then
					armed = false
					local cf = UI.safeSpotCF()
					if cf then
						root.AssemblyLinearVelocity = Vector3.zero
						root.CFrame = cf
						sendNotification("🩸 Low HP Escape", string.format("เลือดเหลือ %d%% วาร์ปไปจุดปลอดภัยแล้ว", math.floor(pct)), Color3.fromRGB(255, 70, 90))
					else
						sendNotification("🩸 Low HP Escape", "เลือดต่ำ แต่ยังไม่ได้ตั้งจุดปลอดภัย", Color3.fromRGB(255, 160, 0))
					end
				elseif pct >= limit + 10 then
					armed = true
				end
			end
			task.wait(0.1)
		end
	end)
end

-- ---------------- ตั้งเวลาออกเกม ----------------
UI._exit = {}
function UI.exitGame(reason)
	if UI._exitingOnPurpose then return end
	UI._exitingOnPurpose = true -- กัน Auto Rejoin ดึงกลับเข้าเกม
	pcall(saveConfig, true)
	autoSavePaused = true
	sendNotification("👋 กำลังออกเกม", reason, Color3.fromRGB(255, 120, 60))
	task.delay(1.5, function()
		pcall(function() player:Kick("Phumipad: " .. tostring(reason)) end)
	end)
end

function UI.applyExitTimer(on)
	local X = UI._exit
	X.token = (X.token or 0) + 1
	local my = X.token
	X.deadline = nil
	if not on then return end
	local mins = math.clamp(tonumber(state.exitTimerMin) or 60, 1, 1440)
	X.deadline = os.clock() + mins * 60
	sendNotification("⏳ ตั้งเวลาออกเกม", string.format("จะออกเกมในอีก %d นาที", mins), UI.accent())
	task.spawn(function()
		local warned = false
		while scriptAlive and X.token == my do
			local remain = X.deadline - os.clock()
			if remain <= 60 and not warned then
				warned = true
				sendNotification("⏳ อีก 1 นาทีจะออกเกม", "ปิดสวิตช์ 'ตั้งเวลาออกเกม' ถ้าจะเล่นต่อ", Color3.fromRGB(255, 160, 0))
			end
			if remain <= 0 then
				UI.exitGame(string.format("ครบเวลา %d นาทีที่ตั้งไว้", mins))
				break
			end
			task.wait(1)
		end
	end)
end

-- ---------------- ประวัติแจ้งเตือน ----------------
function UI.openNotifLog()
	for _, root in ipairs({targetContainer, playerGui}) do
		pcall(function()
			local old = root and root:FindFirstChild("Phumipad_NotifLog")
			if old then old:Destroy() end
		end)
	end
	local w = UI.window("Phumipad_NotifLog", "ประวัติแจ้งเตือน", "🔔", 330)
	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, 0, 0, 300)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 3
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.LayoutOrder = getOrder()
	list.Parent = w.content
	UI.bind(list, "ScrollBarImageColor3", "accent")
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, 4)
	ll.Parent = list
	local lp = Instance.new("UIPadding")
	lp.PaddingRight = UDim.new(0, 6)
	lp.Parent = list
	local function fill()
		UI.clearChildren(list)
		if #state._notifLog == 0 then
			UI.hintLabel(list, "ยังไม่มีการแจ้งเตือน")
			return
		end
		for i, n in ipairs(state._notifLog) do
			local l = Instance.new("TextLabel")
			l.Size = UDim2.new(1, 0, 0, 0)
			l.AutomaticSize = Enum.AutomaticSize.Y
			l.BackgroundTransparency = 1
			l.TextWrapped = true
			l.RichText = true
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.Font = Enum.Font.GothamMedium
			l.TextSize = 11.5
			l.LayoutOrder = i
			local function esc(s) return (string.gsub(tostring(s), "[<>&]", {["<"] = "&lt;", [">"] = "&gt;", ["&"] = "&amp;"})) end
			l.Text = string.format("<font color=\"#8FA0C0\">%s</font>  <b>%s</b>  %s", n.t, esc(n.title), esc(n.msg))
			l.Parent = list
			UI.bind(l, "TextColor3", "text")
		end
	end
	fill()
	UI.buttonPair(w.content, "🔄 รีเฟรช", "ghost", fill, "🗑 ล้างทั้งหมด", "danger", function()
		state._notifLog = {}
		fill()
	end)
end
end

-- =========================================================================
-- ============ v3.7: ระบบกันเมนูทำงานชนกัน (สลับเปิด-ปิดอัตโนมัติ) =========
--  เปิดเมนูหนึ่ง -> เมนูที่ชนกันจะถูกปิดให้อัตโนมัติ พร้อมแจ้งเตือนเหตุผล
--  ชื่อที่ขึ้นต้นด้วย # = ระบบที่ไม่ใช่สวิตช์ (Macro / Spectate)
-- =========================================================================
do
local NAME = {
	fly = "Fly (Built-in)",
	air = "Air Walk (เดินบนอากาศ/น้ำ)",
	god = "God Mode",
	lowhp = "Low HP Escape (เลือด %)",
	xray = "X-Ray (โปร่งใส %)",
	extreme = "Extreme FPS Booster",
	delete = "Click Delete (Alt+คลิก / แตะ บนมือถือ)",
	inspect = "Object Inspector (แตะวัตถุดูข้อมูล)",
	spin = "SpinBot",
	noclip = "Noclip",
	climb = "Wall Climb (ความเร็วปีน)",
	walk = "Walk Speed",
	tpwalk = "TP Walk",
	route = "Run Route (พักจุดละ ? วิ)",
	collect = "Auto Collect (ระยะ studs)",
	freecam = "Freecam"
}
local function collectWalks() return not state.autoCollectMagnet end

UI.CONFLICTS = {
	{NAME.fly, NAME.air, "บินลงไม่ได้เพราะพื้น Air Walk ดันตัวไว้"},
	{NAME.god, NAME.lowhp, "God Mode ทำให้เลือดไม่ลด Low HP Escape จะไม่ทำงาน"},
	{NAME.xray, NAME.extreme, "ทั้งคู่ปรับความโปร่งใสของวัตถุ ภาพจะกระพริบ"},
	{NAME.delete, NAME.inspect, "แตะครั้งเดียวจะทั้งลบและตรวจวัตถุ"},
	{NAME.spin, NAME.fly, "Fly ล็อกทิศตัว แต่ SpinBot หมุนตัว ตัวจะสั่น"},
	{NAME.noclip, NAME.climb, "เดินทะลุกำแพงแล้วโดนดันขึ้นกลางกำแพง"},
	{NAME.walk, NAME.tpwalk, "ความเร็วบวกกันจนเร็วเกิน เสี่ยงโดนระบบกันโกง"},
	{NAME.route, NAME.collect, "แย่งกันพาตัวละครไปคนละทาง", cond = collectWalks},
	{NAME.route, "#macro", "แย่งกันพาตัวละครไปคนละทาง"},
	{NAME.collect, "#macro", "แย่งกันพาตัวละครไปคนละทาง", cond = collectWalks},
	{NAME.freecam, "#spectate", "แย่งกันคุมกล้อง"},
	{"ไม้บรรทัดวัดระยะ (แตะจุดที่จะวัด)", NAME.inspect, "ใช้การแตะเหมือนกัน แตะครั้งเดียวจะทำงานทั้งคู่"},
	{"ไม้บรรทัดวัดระยะ (แตะจุดที่จะวัด)", NAME.delete, "ใช้การแตะเหมือนกัน แตะครั้งเดียวจะทำงานทั้งคู่"},
	-- v3.13: Auto Farm คุมตัวละครเอง
	{"รัน Auto Farm (ลูปที่เลือก)", NAME.route, "แย่งกันพาตัวละครไปคนละทาง"},
	{"รัน Auto Farm (ลูปที่เลือก)", NAME.collect, "แย่งกันพาตัวละครไปคนละทาง", cond = collectWalks},
	{"รัน Auto Farm (ลูปที่เลือก)", "#macro", "แย่งกันพาตัวละครไปคนละทาง"},
	-- v3.14
	{"อัดฟาร์ม (เล่นเองแล้วแปลงเป็นลูป)", "รัน Auto Farm (ลูปที่เลือก)", "จะอัดการทำงานของ Auto Farm แทนที่จะอัดสิ่งที่คุณทำ"},
	{"แตะพื้นเพื่อเดินไป (หาทางเอง)", "รัน Auto Farm (ลูปที่เลือก)", "แย่งกันพาตัวละครไปคนละทาง"},
	{"แตะพื้นเพื่อเดินไป (หาทางเอง)", NAME.route, "แย่งกันพาตัวละครไปคนละทาง"},
	{"แตะพื้นเพื่อเดินไป (หาทางเอง)", "#macro", "แย่งกันพาตัวละครไปคนละทาง"},
	{"แตะพื้นเพื่อเดินไป (หาทางเอง)", NAME.delete, "ใช้การแตะเหมือนกัน แตะครั้งเดียวจะทำงานทั้งคู่"},
	{"แตะพื้นเพื่อเดินไป (หาทางเอง)", NAME.inspect, "ใช้การแตะเหมือนกัน แตะครั้งเดียวจะทำงานทั้งคู่"},
	{"แตะพื้นเพื่อเดินไป (หาทางเอง)", "ไม้บรรทัดวัดระยะ (แตะจุดที่จะวัด)", "ใช้การแตะเหมือนกัน แตะครั้งเดียวจะทำงานทั้งคู่"},
	-- v3.17
	{"รันแผนงาน (แผนที่เลือก)", "#macro", "แย่งกันพาตัวละครไปคนละทาง"},
	{"รันแผนงาน (แผนที่เลือก)", "แตะพื้นเพื่อเดินไป (หาทางเอง)", "แย่งกันพาตัวละครไปคนละทาง"},
	{"ถือของดีสุดอัตโนมัติ (ตามลำดับ)", "อัดฟาร์ม (เล่นเองแล้วแปลงเป็นลูป)", "จะสลับเครื่องมือเองระหว่างอัด ทำให้ลูปที่อัดได้ผิด"}
}

UI.SPECIAL = {
	["#macro"] = {label = "เล่น Macro",
		isOn = function() return state.macroPlaying end,
		stop = function() state.macroPlaying = false end},
	["#spectate"] = {label = "Spectate",
		isOn = function() return state._spectateConn ~= nil end,
		stop = function() if UI.resetCameraToSelf then UI.resetCameraToSelf() end end}
}

local function label(name)
	local sp = UI.SPECIAL[name]
	return sp and sp.label or name
end

local function isOn(name)
	local sp = UI.SPECIAL[name]
	if sp then return sp.isOn() and true or false end
	local e = UI.findEntry(name)
	return (e and e.on) and true or false
end

local function turnOff(name)
	local sp = UI.SPECIAL[name]
	if sp then pcall(sp.stop) return end
	local e = UI.findEntry(name)
	if e and e.on and e.activate then pcall(e.activate) end
end

-- เรียกตอน "name" เพิ่งถูกเปิด
function UI.resolveConflicts(name)
	if UI._resolving then return end
	UI._resolving = true
	pcall(function()
		for _, c in ipairs(UI.CONFLICTS) do
			local other = (c[1] == name and c[2]) or (c[2] == name and c[1]) or nil
			if other and (not c.cond or c.cond()) and isOn(other) then
				turnOff(other)
				sendNotification("🔀 สลับเมนูให้แล้ว", "ปิด " .. label(other) .. " • " .. c[3], Color3.fromRGB(255, 175, 25))
			end
		end
	end)
	UI._resolving = false
end

-- Config เก่าที่บันทึกคู่ที่ชนกันไว้ว่าเปิดทั้งคู่ -> ปิดตัวหลังก่อนเริ่มทำงาน
function UI.resolveStartup()
	UI._resolving = true
	local fixed = {}
	pcall(function()
		for _, c in ipairs(UI.CONFLICTS) do
			if not UI.SPECIAL[c[1]] and not UI.SPECIAL[c[2]] and (not c.cond or c.cond()) then
				if isOn(c[1]) and isOn(c[2]) then
					turnOff(c[2])
					table.insert(fixed, c[2])
				end
			end
		end
	end)
	UI._resolving = false
	if #fixed > 0 then
		sendNotification("🔀 ปิดเมนูที่ชนกัน", table.concat(fixed, ", "), Color3.fromRGB(255, 175, 25))
	end
end
end

-- =========================================================================
-- ============ v3.8: รันซ้ำหลังย้ายเซิร์ฟ • Reset • FPS Unlock • Ping/FPS ==
-- ============        เตือนเพื่อนเข้า • โหมดกะทัดรัด • ภาษา TH/EN        ==
-- =========================================================================
do
-- ---------------- รันสคริปต์ซ้ำอัตโนมัติหลังย้ายเซิร์ฟ ----------------
function UI.queueFn()
	if type(queue_on_teleport) == "function" then return queue_on_teleport end
	if syn and type(syn.queue_on_teleport) == "function" then return syn.queue_on_teleport end
	if fluxus and type(fluxus.queue_on_teleport) == "function" then return fluxus.queue_on_teleport end
	return nil
end

-- รับได้ 3 แบบ: ลิงก์ (http...) / ชื่อไฟล์ใน workspace ของ executor (.lua/.txt) / โค้ดเต็ม
function UI.buildReexecCode()
	local src = string.match(tostring(state.reexecSource or ""), "^%s*(.-)%s*$")
	if src == "" then return nil end
	local body
	if string.match(src, "^https?://") then
		body = string.format("loadstring(game:HttpGet(%q))()", src)
	elseif (string.match(src, "%.lua$") or string.match(src, "%.txt$")) and not string.find(src, "[%(%)\"']") then
		body = string.format("loadstring(readfile(%q))()", src)
	else
		body = src
	end
	return "repeat task.wait() until game:IsLoaded()\ntask.wait(2)\n" .. body
end

table.insert(globalConns, player.OnTeleport:Connect(function(st)
	if st ~= Enum.TeleportState.Started or not state.autoReexec or UI._reexecQueued then return end
	local q, code = UI.queueFn(), UI.buildReexecCode()
	if q and code then
		-- คิวไว้ครั้งเดียวต่อรอบ (กันสคริปต์รันซ้อนหลายรอบตอน teleport ลองใหม่)
		if pcall(q, code) then UI._reexecQueued = true end
	end
end))

-- ---------------- Reset ตัวละคร ----------------
function UI.resetCharacter()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Dead) end)
	pcall(function() hum.Health = 0 end)
	task.delay(1.5, function()
		if player.Character == char and hum.Parent and hum.Health > 0 then
			pcall(function() char:BreakJoints() end)
		end
	end)
	return true
end

-- ---------------- ปลดล็อก FPS ----------------
function UI.fpsCapValue()
	return math.clamp(math.floor(tonumber(state.fpsCap) or 144), 30, 999)
end
function UI.applyFpsUnlock(on)
	if type(setfpscap) ~= "function" then
		if on then sendNotification("ปลดล็อก FPS", "executor นี้ไม่รองรับ setfpscap", Color3.fromRGB(255, 80, 80)) end
		return false
	end
	-- ระหว่างเปิด Battery Saver ปล่อยให้ Saver คุม FPS ไปก่อน
	if state.screenTime then return true end
	pcall(setfpscap, on and UI.fpsCapValue() or 60)
	return true
end

-- ---------------- เตือน Ping / FPS ตก ----------------
UI._health = {ping = nil, fps = nil}
local function readPing()
	local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	if ok and type(v) == "number" and v > 0 then return math.floor(v) end
	ok, v = pcall(function() return player:GetNetworkPing() * 2000 end)
	if ok and type(v) == "number" then return math.floor(v) end
	return nil
end
function UI.applyHealthWatch()
	local H = UI._health
	H.token = (H.token or 0) + 1
	local my = H.token
	if H.frameConn then H.frameConn:Disconnect(); H.frameConn = nil end
	H.ping, H.fps = nil, nil
	if not (state.pingWarn or state.fpsWarn) then return end
	local frames = 0
	H.frameConn = RunService.RenderStepped:Connect(function() frames = frames + 1 end)
	task.spawn(function()
		local pingBad, fpsBad, pingCool, fpsCool, hopped = 0, 0, 0, 0, false
		while scriptAlive and H.token == my do
			task.wait(1)
			local fps = frames
			frames = 0
			local ping = readPing()
			H.ping, H.fps = ping, fps
			local now = os.clock()
			local pLimit = math.max(tonumber(state.pingLimit) or 300, 50)
			local fLimit = math.max(tonumber(state.fpsLimit) or 20, 5)
			if state.pingWarn and ping and ping > pLimit then pingBad = pingBad + 1 else pingBad = 0 end
			-- FPS ถูกจำกัดตอน Battery Saver อยู่แล้ว ไม่นับ
			if state.fpsWarn and not state.screenTime and fps < fLimit then fpsBad = fpsBad + 1 else fpsBad = 0 end
			if pingBad >= 10 and now > pingCool then
				pingCool = now + 60
				sendNotification("📶 Ping สูง", string.format("%d ms ต่อเนื่อง 10 วิ (ตั้งไว้ %d)", ping, pLimit), Color3.fromRGB(255, 120, 60))
			end
			if fpsBad >= 10 and now > fpsCool then
				fpsCool = now + 60
				sendNotification("🐢 FPS ต่ำ", string.format("%d FPS ต่อเนื่อง 10 วิ (ตั้งไว้ %d)", fps, fLimit), Color3.fromRGB(255, 160, 0))
			end
			if state.pingAutoHop and pingBad >= 30 and not hopped and UI.serverHop then
				hopped = true
				sendNotification("📶 Ping สูงนาน 30 วิ", "กำลังย้ายเซิร์ฟให้อัตโนมัติ", Color3.fromRGB(255, 80, 80))
				UI.serverHop("random")
			end
		end
	end)
end

-- ---------------- แจ้งเตือนเพื่อนเข้าเซิร์ฟ ----------------
function UI.isFriend(p)
	local ok, r = pcall(function() return player:IsFriendsWith(p.UserId) end)
	return ok and r
end
table.insert(globalConns, Players.PlayerAdded:Connect(function(p)
	if not state.friendNotify then return end
	task.spawn(function()
		if UI.isFriend(p) then
			sendNotification("💚 เพื่อนเข้าเซิร์ฟ", string.format("%s (@%s)", p.DisplayName, p.Name), Color3.fromRGB(0, 230, 140))
		end
	end)
end))
table.insert(globalConns, Players.PlayerRemoving:Connect(function(p)
	if not state.friendNotify then return end
	task.spawn(function()
		if UI.isFriend(p) then
			sendNotification("👋 เพื่อนออกจากเซิร์ฟ", string.format("%s (@%s)", p.DisplayName, p.Name), Color3.fromRGB(150, 165, 190))
		end
	end)
end))
function UI.listFriendsHere()
	task.spawn(function()
		local names = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player and UI.isFriend(p) then table.insert(names, p.DisplayName) end
		end
		sendNotification("💚 เพื่อนในเซิร์ฟนี้", #names > 0 and table.concat(names, ", ") or "ยังไม่มีเพื่อนในเซิร์ฟนี้", Color3.fromRGB(0, 230, 140))
	end)
end

-- ---------------- โหมดกะทัดรัด (แถวเตี้ยลง เห็นเมนูได้มากขึ้น) ----------------
local function compactOne(o, on)
	local base = o:GetAttribute("PPBaseH")
	if base and o:IsA("GuiObject") and not o:GetAttribute("PPNoCompact") then
		local h = on and math.max(26, math.floor(base * 0.8 + 0.5)) or base
		o.Size = UDim2.new(o.Size.X.Scale, o.Size.X.Offset, 0, h)
	end
	local pad = o:GetAttribute("PPPad")
	if pad and o:IsA("UIListLayout") then
		o.Padding = UDim.new(0, on and math.max(3, pad - 3) or pad)
	end
end
function UI.applyCompact(on)
	for _, o in ipairs(sg:GetDescendants()) do pcall(compactOne, o, on) end
end
table.insert(globalConns, sg.DescendantAdded:Connect(function(o)
	if state.compactMode then task.defer(function() pcall(compactOne, o, true) end) end
end))

-- ---------------- ภาษา TH / EN ----------------
--  แปลแบบเทียบข้อความทั้งบรรทัด (UI.I18N) + ขึ้นต้นด้วย (UI.I18N_PREFIX)
--  เก็บข้อความเดิมไว้ใน Attribute จึงสลับกลับไทยได้ทันที
function UI.trText(t)
	if type(t) ~= "string" or t == "" then return nil end
	local en = UI.I18N and UI.I18N[t]
	if en then return en end
	for _, p in ipairs(UI.I18N_PREFIX or {}) do
		if string.sub(t, 1, #p[1]) == p[1] then return p[2] .. string.sub(t, #p[1] + 1) end
	end
	return nil
end

local BADGE_WORDS = {{"จุด", "pts"}, {"เมนู", "menus"}, {"/ชม.", "/h"}, {"ถึงแล้ว", "done"}, {"ตั้งไว้", "set"}}
local function trBadge(t)
	local out = t
	for _, w in ipairs(BADGE_WORDS) do out = string.gsub(out, w[1], w[2]) end
	return out ~= t and out or nil
end

local function sweepObj(o, en)
	if not (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) then return end
	local prop = o:IsA("TextBox") and "PlaceholderText" or "Text"
	local cur = o[prop]
	if en then
		if cur ~= o:GetAttribute("PPT") then
			local t = UI.trText(cur) or (o:GetAttribute("PPBadge") and trBadge(cur))
			if t then
				o:SetAttribute("PPO", cur)
				o:SetAttribute("PPT", t)
				o[prop] = t
			end
		end
	else
		local orig = o:GetAttribute("PPO")
		if orig and cur == o:GetAttribute("PPT") then o[prop] = orig end
		if orig then
			o:SetAttribute("PPO", nil)
			o:SetAttribute("PPT", nil)
		end
	end
end

local TOOL_GUIS = {StalkerUI = true, SpectateUI = true, TeleportUI = true, UniversalSpeedAdjustGui = true}
local function langRoots()
	local roots = {sg}
	for _, root in ipairs({targetContainer, playerGui}) do
		pcall(function()
			for _, g in ipairs(root:GetChildren()) do
				if g:IsA("ScreenGui") and g ~= sg and g.Name ~= "Phumipad_Toast_Notifications"
					and (string.sub(g.Name, 1, 8) == "Phumipad" or TOOL_GUIS[g.Name]) then
					table.insert(roots, g)
				end
			end
		end)
	end
	return roots
end

function UI.applyLang(fromSwitch)
	local en = state.lang == "EN"
	for _, root in ipairs(langRoots()) do
		for _, o in ipairs(root:GetDescendants()) do pcall(sweepObj, o, en) end
	end
	if fromSwitch and UI.searching and UI.rerunSearch then UI.rerunSearch() end
end
-- ข้อความที่โค้ดเปลี่ยนทีหลัง (สถานะ/ตัวนับ) จะถูกแปลซ้ำทุก 1.5 วิ
task.spawn(function()
	while scriptAlive do
		task.wait(1.5)
		if state.lang == "EN" and f.Visible then pcall(UI.applyLang) end
	end
end)
table.insert(globalConns, sg.DescendantAdded:Connect(function(o)
	if state.lang == "EN" then task.defer(function() pcall(sweepObj, o, true) end) end
end))
end

-- ---------- v3.8: พจนานุกรมแปล TH -> EN (ชื่อเมนู/หมวด/ปุ่ม/ป้าย) ----------
UI.I18N = {
	-- ทั่วไป / ค้นหา / เมนูโปรด
	["กางทั้งหมด"] = "Expand all",
	["พับทั้งหมด"] = "Collapse all",
	["ค้นหาเมนู... เช่น fly, esp"] = "Search menus... e.g. fly, esp",
	["⛔ ปิดหมด"] = "⛔ All off",
	["แตะอีกครั้ง"] = "Tap again",
	["เปิด"] = "Open",
	["เข้าใจแล้ว"] = "Got it",
	["ยังไม่มีเมนูโปรด  •  กดค้างที่เมนูไหนก็ได้ประมาณ 0.6 วิ หรือกด ☆ ในผลค้นหา เมนูนั้นจะมาอยู่ตรงนี้"] = "No favorites yet  •  Long-press any menu (~0.6 s) or tap ☆ in search results to pin it here",
	["เมนูโปรด (ปักหมุด)"] = "Favorites (pinned)",
	["เลื่อนเพื่อปลดล็อก"] = "Slide to unlock",
	["แตะเพื่อเปิดเมนู"] = "Tap to open menu",
	["ยกเลิก"] = "Cancel",
	["บันทึก"] = "Save",
	["รีเฟรช"] = "Refresh",
	["🔄 รีเฟรช"] = "🔄 Refresh",
	["🗑 ล้างทั้งหมด"] = "🗑 Clear all",
	["คัดลอกทั้งหมด"] = "Copy all",
	["ล้างบันทึก"] = "Clear log",

	-- MOVE
	["ความเร็วการเดิน"] = "Walk speed",
	["กระโดด / แรงโน้มถ่วง"] = "Jump / Gravity",
	["บิน (Fly)"] = "Fly",
	["Air Walk / ปีนกำแพง / กันตก"] = "Air Walk / Climb / Anti-Void",
	["Air Walk (เดินบนอากาศ/น้ำ)"] = "Air Walk (walk on air/water)",
	["Wall Climb (ความเร็วปีน)"] = "Wall Climb (climb speed)",
	["Anti-Void (ระยะตก studs)"] = "Anti-Void (fall distance)",

	-- UTIL
	["ตัวละคร"] = "Character",
	["โต้ตอบ / วาร์ป / ลบของ"] = "Interact / Teleport / Delete",
	["Click Delete (Alt+คลิก / แตะ บนมือถือ)"] = "Click Delete (Alt+Click / Tap on mobile)",
	["กู้คืนวัตถุที่ลบไปทั้งหมด"] = "Restore all deleted objects",
	["AFK / แจ้งเตือน"] = "AFK / Alerts",
	["Object Inspector (แตะวัตถุดูข้อมูล)"] = "Object Inspector (tap to inspect)",
	["ความปลอดภัย / ตั้งเวลาออก"] = "Safety / Exit timer",
	["จุดปลอดภัย: ยังไม่ได้ตั้ง"] = "Safe spot: not set",
	["ตั้งจุดปลอดภัย = ตำแหน่งตอนนี้"] = "Set safe spot = current position",
	["Low HP Escape (เลือด %)"] = "Low HP Escape (HP %)",
	["ตั้งเวลาออกเกม (นาที)"] = "Exit timer (minutes)",
	["⏳ ตั้งเวลาออกเกม: ปิดอยู่"] = "⏳ Exit timer: off",
	["ออกเกมเมื่อถึงเป้าหมายรายได้ (Earn)"] = "Leave game when Earn goal is reached",
	["ประวัติแจ้งเตือน"] = "Notification history",
	["ยังไม่มีการแจ้งเตือน"] = "No notifications yet",
	["รีเซ็ตตัวละคร (เกิดใหม่)"] = "Reset character (respawn)",
	["แจ้งเตือนเพื่อนเข้าเซิร์ฟ"] = "Notify when friends join",
	["ดูเพื่อนที่อยู่ในเซิร์ฟนี้"] = "Show friends in this server",

	-- VISUAL
	["ESP ผู้เล่น / NPC"] = "Player / NPC ESP",
	["Player Tracers (เส้นชี้ผู้เล่น)"] = "Player Tracers",
	["หาของในแมพ (Object ESP)"] = "Find objects (Object ESP)",
	["Object ESP (หาของตามชื่อ)"] = "Object ESP (find by name)",
	["ชื่อของที่จะหา"] = "Object names",
	["เช่น Chest, Coin, Door"] = "e.g. Chest, Coin, Door",
	["FPS / ประสิทธิภาพ"] = "FPS / Performance",
	["ปลดล็อก FPS (สูงสุด)"] = "Unlock FPS (max)",
	["แสง / เวลาในเกม"] = "Lighting / Time",
	["กล้อง (FOV / Freecam)"] = "Camera (FOV / Freecam)",
	["Unlock Zoom (ระยะซูมสูงสุด)"] = "Unlock Zoom (max distance)",
	["Remove Fog / Blur (ลบหมอก)"] = "Remove Fog / Blur",
	["X-Ray / เป้ากลางจอ"] = "X-Ray / Crosshair",
	["X-Ray (โปร่งใส %)"] = "X-Ray (transparency %)",
	["Crosshair (ขนาด)"] = "Crosshair (size)",
	["จุด"] = "Dot",
	["วงกลม"] = "Circle",
	["ขาว"] = "White",
	["แดง"] = "Red",
	["เขียว"] = "Green",
	["Streamer Mode (ซ่อนตัวตน)"] = "Streamer Mode (privacy)",
	["Streamer Mode (ซ่อนชื่อเรา)"] = "Streamer Mode (hide my name)",
	["ชื่อที่แสดงแทน"] = "Display name instead",
	["เช่น Player"] = "e.g. Player",
	["Hide Game UI (ซ่อน UI ของเกม)"] = "Hide Game UI",
	["Minimap / เรดาร์"] = "Minimap / Radar",
	["Minimap (ระยะ studs)"] = "Minimap (range studs)",
	["จุดสี = ผู้เล่น (สีตามทีม, จางที่ขอบ = อยู่ไกลเกินระยะ) • จุดเหลือง = NPC • ด้านบนของแผนที่ = ทิศที่กล้องมอง • ลากย้ายได้"] = "Colored dots = players (team color, faded at edge = out of range) • Yellow = NPC • Top = camera direction • Draggable",
	["ประหยัดแบต (Battery Saver)"] = "Battery Saver",

	-- POINT
	["ตั้งค่าการวาร์ป"] = "Teleport settings",
	["จุดวาร์ป (Waypoints)"] = "Waypoints",
	["Waypoint ESP (แสดงจุดในโลก)"] = "Waypoint ESP (show in world)",
	["กลับจุดตาย"] = "Return to death spot",
	["จุดตายล่าสุด: ยังไม่มี"] = "Last death: none",
	["วาร์ปกลับจุดตายล่าสุด"] = "Teleport to last death spot",
	["Auto กลับจุดตายหลังเกิดใหม่"] = "Auto return after respawn",

	-- TOOLS
	["เครื่องมือเกี่ยวกับผู้เล่น"] = "Player tools",
	["เครื่องมือทั่วไป"] = "General tools",
	["สคริปต์ภายนอก (โหลดจากเว็บ)"] = "External scripts (web)",
	["เมนูสคริปต์ของคุณเอง"] = "Your own script menus",
	["+   เพิ่มเมนูสคริปต์ของคุณเอง"] = "+   Add your own script menu",
	["เพิ่มเมนูของคุณ"] = "Add your menu",
	["แก้ไขเมนู"] = "Edit menu",
	["ตั้งชื่อ เลือกไอคอน แล้วใส่ลิงก์สคริปต์"] = "Name it, pick an icon, then paste the script link",
	["ชื่อเมนู"] = "Menu name",
	["เช่น Infinite Yield"] = "e.g. Infinite Yield",
	["ลิงก์สคริปต์ หรือโค้ด loadstring"] = "Script link or loadstring code",
	["วางจากคลิปบอร์ด"] = "Paste from clipboard",
	["ลบเมนูนี้"] = "Delete this menu",
	["⚠ กดอีกครั้งเพื่อยืนยันการลบ"] = "⚠ Tap again to confirm delete",
	["นั่งรถก่อน แล้วกด F หรือปุ่มด้านล่าง"] = "Sit in a vehicle, then press F or the button below",
	["แรงผลัก (Impulse)"] = "Impulse",
	["เริ่มเร่งความเร็ว  (F)"] = "Boost  (F)",
	["พร้อมใช้งาน • 0 คลิก"] = "Ready • 0 clicks",
	["คลิกต่อวินาที (CPS)"] = "Clicks per second (CPS)",
	["🎯  ตั้งจุดคลิก  (ตอนนี้: กลางจอ)"] = "🎯  Set click point  (now: center)",
	["🔥 Turbo Mode (คลิกทุกเฟรม)"] = "🔥 Turbo Mode (every frame)",
	["เป้าหมาย: ยังไม่ได้เลือก"] = "Target: none",
	["เลือกผู้เล่นแล้วกด Teleport"] = "Pick a player, then press Teleport",
	["⚡  TELEPORT ไปหาผู้เล่น"] = "⚡  TELEPORT to player",
	["กำลังดู: ตัวเอง"] = "Viewing: myself",
	["กำลังดู: ตัวเอง (เป้าหมายออกไปแล้ว)"] = "Viewing: myself (target left)",
	["<  ก่อนหน้า"] = "<  Previous",
	["ถัดไป  >"] = "Next  >",
	["ยังไม่มีผู้เล่นคนอื่นในเซิร์ฟ"] = "No other players in this server",
	["ไม่พบผู้เล่นที่ค้นหา"] = "No matching players",

	-- AUTO
	["Auto Interact (กดปุ่มรอบตัว)"] = "Auto Interact (nearby prompts)",
	["Auto Interact (ระยะ studs)"] = "Auto Interact (range studs)",
	["กรองชื่อปุ่ม (เว้นว่าง = ทุกปุ่ม)"] = "Prompt filter (empty = all)",
	["เช่น Collect, Claim, Buy"] = "e.g. Collect, Claim, Buy",
	["Auto Collect (เก็บของรอบตัว)"] = "Auto Collect (nearby items)",
	["Auto Collect (ระยะ studs)"] = "Auto Collect (range studs)",
	["กรองชื่อของ (เว้นว่าง = Tool ทุกชิ้น)"] = "Item filter (empty = all Tools)",
	["เช่น Coin, Gem, Egg"] = "e.g. Coin, Gem, Egg",
	["ดูดของมาหาตัว (Magnet) แทนการเดินไปเก็บ"] = "Magnet items to me instead of walking",
	["Auto Tool (ถือ/ใช้เครื่องมือ)"] = "Auto Tool (equip / use)",
	["Auto Equip (หยิบเครื่องมือชิ้นแรกมาถือ)"] = "Auto Equip (first tool)",
	["Auto Use Tool (ครั้ง/วินาที)"] = "Auto Use Tool (uses/sec)",
	["Waypoint Route (วนตามจุด)"] = "Waypoint Route (loop points)",
	["Run Route (พักจุดละ ? วิ)"] = "Run Route (wait sec per point)",
	["Macro (อัดการเดินแล้วเล่นซ้ำ)"] = "Macro (record & replay)",
	["ยังไม่มีมาโคร"] = "No macro yet",
	["เริ่มอัดมาโคร"] = "Start recording",
	["หยุดอัด"] = "Stop recording",
	["เล่นซ้ำ (Play)"] = "Play",
	["ล้างมาโคร"] = "Clear macro",
	["เล่นซ้ำแบบวนลูป (Loop)"] = "Loop playback",
	["Safety (แอดมิน / กันเตะ)"] = "Safety (admins / anti-kick)",
	["แจ้งเตือนเมื่อมีแอดมิน/ทีมงานเข้าเซิร์ฟ"] = "Alert when admins/staff join",
	["ย้ายเซิร์ฟอัตโนมัติเมื่อเจอแอดมิน"] = "Auto server hop when admin found",
	["Anti-Kick (กัน Kick ฝั่งเครื่องเรา)"] = "Anti-Kick (client side)",

	-- EARN
	["สรุปรายได้ (Live)"] = "Income summary (Live)",
	["⏱ เริ่มนับ 00:00"] = "⏱ Tracking 00:00",
	["↺  รีเซ็ตตัวนับ (เริ่มนับใหม่)"] = "↺  Reset counter",
	["เป้าหมาย"] = "Goal",
	["เป้าหมาย (จำนวน)"] = "Goal (amount)",
	["ใส่เป้าหมายเพื่อดูเวลาที่จะถึง"] = "Set a goal to see the ETA",
	["แจ้งเตือนเมื่อถึงเป้าหมาย"] = "Notify when goal is reached",
	["HUD ลอยบนจอ"] = "Floating HUD",
	["Income HUD (ลอยบนจอ)"] = "Income HUD (floating)",
	["ลากกล่อง HUD ไปวางตรงไหนก็ได้ แสดง 2 ค่าแรก พร้อมรายได้ต่อชั่วโมง"] = "Drag the HUD anywhere. Shows the first 2 stats with income per hour",
	["ไม่พบค่าตัวเลขของเกมนี้ (ไม่มี leaderstats)  •  ระบบจะลองหาใหม่ทุก 10 วินาที"] = "No numeric stats found (no leaderstats)  •  Retrying every 10 s",
	["💰 ไม่พบค่าตัวเลขของเกมนี้"] = "💰 No numeric stats in this game",
	["กราฟรายได้ต่อนาที (60 นาทีล่าสุด)"] = "Income per minute (last 60 min)",
	["กราฟจะเริ่มแสดงหลังผ่านไป 1 นาที"] = "The chart appears after 1 minute",
	["บันทึก / ประวัติรายได้"] = "Income log / history",
	["บันทึกรายได้ลงไฟล์ (ทุก 1 นาที)"] = "Save income to file (every minute)",
	["ดูประวัติรายได้"] = "View income history",
	["คัดลอกเป็น CSV"] = "Copy as CSV",
	["ยังไม่มีประวัติ (ต้องเล่นอย่างน้อย 1 นาที)"] = "No history yet (play at least 1 minute)",

	-- SERVER
	["ข้อมูลเซิร์ฟ / คัดลอก"] = "Server info / Copy",
	["ย้าย / รีจอยน์เซิร์ฟ"] = "Hop / Rejoin",
	["Copy Join Script (ชวนเพื่อนเข้าเซิร์ฟนี้)"] = "Copy Join Script (invite friends)",
	["Server Browser (เลือกเซิร์ฟเอง)"] = "Server Browser (pick a server)",
	["คนน้อย"] = "Fewest",
	["คนเยอะ"] = "Most",
	["Ping ต่ำ"] = "Low ping",
	["สุ่ม"] = "Random",
	["🔄  โหลดรายชื่อใหม่"] = "🔄  Reload list",
	["เข้า"] = "Join",
	["ไม่พบเซิร์ฟอื่นที่ว่าง (หรือ executor ไม่รองรับ HttpGet)"] = "No other open servers (or HttpGet unsupported)",
	["รันซ้ำหลังย้ายเซิร์ฟ"] = "Re-run after teleport",
	["รันสคริปต์ซ้ำหลังย้ายเซิร์ฟ"] = "Re-run script after server change",
	["วิธีโหลดสคริปต์"] = "How to load the script",
	["ลิงก์ / โค้ด loadstring / ชื่อไฟล์"] = "Link / loadstring code / file name",
	["เตือน Ping / FPS ตก"] = "Ping / FPS alerts",
	["เตือน Ping สูง (ms)"] = "Warn on high ping (ms)",
	["เตือน FPS ต่ำ"] = "Warn on low FPS",
	["ย้ายเซิร์ฟอัตโนมัติเมื่อ Ping สูงนาน 30 วิ"] = "Auto hop when ping stays high 30 s",
	["เปิดสวิตช์เตือนเพื่อเริ่มวัด Ping / FPS"] = "Turn on an alert to start measuring",

	-- SETTINGS
	["สีหลัก / ความใส / Tint"] = "Accent / Opacity / Tint",
	["ธีมพื้น / ลวดลายพื้นหลัง"] = "Base theme / Pattern",
	["เอฟเฟกต์ / รีเซ็ตธีม"] = "Effects / Reset theme",
	["ขนาด UI / ปุ่มลัดเมนู"] = "UI size / Menu key",
	["ความเข้ากันได้ของ Executor"] = "Executor compatibility",
	["Config (บันทึก / รีเซ็ต)"] = "Config (save / reset)",
	["ขอบเรืองแสงหมุน (Animated Border)"] = "Animated Border",
	["สีเปลี่ยนตามแท็บ (Per-tab Color)"] = "Per-tab Color",
	["สีรุ้งวิ่ง (Rainbow Accent)"] = "Rainbow Accent",
	["ไฟเรืองที่หัวสวิตช์ (Knob Glow)"] = "Knob Glow",
	["⭐ ตั้งธีมนี้เป็นค่าเริ่มต้น (ทุกเกม)"] = "⭐ Set this theme as default (all games)",
	["↺ คืนค่าธีมเริ่มต้น (Reset Theme)"] = "↺ Reset Theme",
	["📍 รีเซ็ตตำแหน่งหน้าต่าง (เด้งกลับที่เดิม)"] = "📍 Reset window positions",
	["CONFIG  •  บันทึกอัตโนมัติทุก 3 วิ (เฉพาะเกมนี้)"] = "CONFIG  •  Auto-saves every 3 s (this game)",
	["🗑 Reset Config (ลบไฟล์ของเกมนี้)"] = "🗑 Reset Config (delete this game's file)",
	["โหมดกะทัดรัด (แถวเตี้ยลง)"] = "Compact mode (shorter rows)",
	["ภาษา / Language"] = "Language / ภาษา",

	-- LOG / อื่นๆ
	["อัปเดตล่าสุด"] = "Latest update",
	["ประวัติเวอร์ชันก่อนหน้า"] = "Previous versions",
	["แตะจุดที่จะไป"] = "Tap a spot",
	["ไม่มีเมนูที่เปิดอยู่"] = "No menus are on",
	["คัดลอกชื่อ"] = "Copy name",
	["คัดลอก Path"] = "Copy path",
	["คัดลอกตำแหน่ง"] = "Copy position",
	["วาร์ปไปหา"] = "Teleport to it",
	["⬆ เลือกตัวแม่ (Parent)"] = "⬆ Select Parent",
	["ส่งไป Object ESP"] = "Send to Object ESP",
	["ส่งไป Auto Collect"] = "Send to Auto Collect",
	["ส่งไป Auto Interact"] = "Send to Auto Interact"
}

-- ข้อความที่มีตัวเลข/ค่าต่อท้าย -> แปลเฉพาะส่วนหน้า
UI.I18N_PREFIX = {
	{"จุดปลอดภัย: ", "Safe spot: "},
	{"⏳ จะออกเกมในอีก ", "⏳ Leaving in "},
	{"⏱ เริ่มนับมาแล้ว ", "⏱ Tracking "},
	{"ค่าที่ใช้นับเป้า: ", "Goal stat: "},
	{"⌨ ปุ่มเปิด/ปิดเมนู: ", "⌨ Menu key: "},
	{"เลือกไอคอน  •  ", "Pick icon  •  "},
	{"ตอนนี้: ", "Now: "},
	{"กำลังส่อง: ", "Spectating: "},
	{"👁  กำลังส่อง: ", "👁  Spectating: "},
	{"เป้าหมาย: ", "Target: "},
	{"🎯  ตั้งจุดคลิก  (ตอนนี้: ", "🎯  Set click point  (now: "}
}

-- =========================================================================
-- ============ v3.9: Undo TP • Trail • ไม้บรรทัด • แดชบอร์ดเปิดอยู่ ========
-- ============        การ์ดข้อมูลผู้เล่น • จัดลำดับ Route                ==
-- =========================================================================
do
local function esc(s)
	return (string.gsub(tostring(s), "[<>&]", {["<"] = "&lt;", [">"] = "&gt;", ["&"] = "&amp;"}))
end
UI.esc = esc

local function tapWatcher(onTap)
	-- นับเฉพาะ "แตะ/คลิกสั้นๆ" (ไม่นับลากหมุนกล้อง) แล้วยิง Raycast จากจุดนั้น
	local downs = {}
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local c1 = UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			downs[input] = {t = os.clock(), p = input.Position}
		end
	end)
	local c2 = UserInputService.InputEnded:Connect(function(input)
		local d = downs[input]
		downs[input] = nil
		if not d or os.clock() - d.t > 0.35 or (input.Position - d.p).Magnitude > 12 then return end
		local isMouse = input.UserInputType == Enum.UserInputType.MouseButton1
		if isMouse and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt)) then return end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local ray
		if isMouse then
			local m = UserInputService:GetMouseLocation()
			ray = cam:ViewportPointToRay(m.X, m.Y)
		else
			ray = cam:ScreenPointToRay(input.Position.X, input.Position.Y)
		end
		params.FilterDescendantsInstances = {player.Character, UI._aw and UI._aw.part}
		local res = Workspace:Raycast(ray.Origin, ray.Direction * 5000, params)
		if res then onTap(res) end
	end)
	return {c1, c2}
end
UI.tapWatcher = tapWatcher

local function newAtt(pos)
	local a = Instance.new("Attachment")
	a.Parent = Workspace.Terrain
	a.WorldPosition = pos
	return a
end
local function newBeam(a0, a1, color, width)
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Color = ColorSequence.new(color)
	b.Width0, b.Width1 = width, width
	b.FaceCamera = true
	b.LightEmission = 0.6
	b.Segments = 1
	b.Transparency = NumberSequence.new(0.15)
	b.Parent = Workspace.Terrain
	return b
end

-- ---------------- Undo TP: ย้อนกลับจุดก่อนวาร์ป ----------------
UI._undo = {stack = {}}
function UI.pushUndo(cf)
	local U = UI._undo
	if typeof(cf) ~= "CFrame" then return end
	if cf.Position.Y < Workspace.FallenPartsDestroyHeight + 80 then return end -- ไม่จดจุดที่กำลังตกแมพ
	local top = U.stack[#U.stack]
	if top and (top.Position - cf.Position).Magnitude < 3 then return end
	table.insert(U.stack, cf)
	while #U.stack > 10 do table.remove(U.stack, 1) end
end
-- ตรวจการวาร์ปทุกแบบ (ของสคริปต์และของเกม): ตำแหน่งกระโดดเกิน 25 studs ในเฟรมเดียว
table.insert(globalConns, RunService.Heartbeat:Connect(function()
	local U = UI._undo
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not root then U.last = nil return end
	if U.char ~= c then U.char, U.last = c, nil end
	local cf = root.CFrame
	if U.last and os.clock() > (U.skipUntil or 0) and not state.routeRunning and not state.macroPlaying and not state.farmOn
		and (cf.Position - U.last.Position).Magnitude > 25 then
		UI.pushUndo(U.last)
	end
	U.last = cf
end))
function UI.undoTP()
	local U = UI._undo
	local cf = table.remove(U.stack)
	if not cf then
		sendNotification("Undo TP", "ยังไม่มีจุดก่อนวาร์ปให้ย้อนกลับ", Color3.fromRGB(255, 160, 0))
		return
	end
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not root then return end
	U.skipUntil = os.clock() + 0.5
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = cf
	sendNotification("↩ ย้อนกลับแล้ว", string.format("เหลือให้ย้อนอีก %d จุด", #U.stack), UI.accent())
end

-- ---------------- Trail: เส้นทางที่เดินผ่าน ----------------
UI._trail = {pts = {}}
function UI.clearTrail()
	local T = UI._trail
	for _, p in ipairs(T.pts) do
		pcall(function() if p.beam then p.beam:Destroy() end end)
		pcall(function() p.att:Destroy() end)
	end
	T.pts = {}
end
function UI.applyTrail(on)
	local T = UI._trail
	T.token = (T.token or 0) + 1
	local my = T.token
	UI.clearTrail()
	if not on then return end
	task.spawn(function()
		while scriptAlive and T.token == my do
			local c = player.Character
			local root = c and c:FindFirstChild("HumanoidRootPart")
			local hum = c and c:FindFirstChildOfClass("Humanoid")
			if root then
				local pos = root.Position - Vector3.new(0, root.Size.Y / 2 + (hum and hum.HipHeight or 2) - 0.2, 0)
				local last = T.pts[#T.pts]
				if not last or (pos - last.pos).Magnitude >= 2 then
					local att = newAtt(pos)
					local beam = nil
					-- กระโดดไกลเกิน 40 studs = วาร์ป -> เริ่มเส้นใหม่ ไม่ลากเส้นข้าม
					if last and (pos - last.pos).Magnitude < 40 then
						beam = newBeam(last.att, att, UI.accent(), 0.3)
					end
					table.insert(T.pts, {pos = pos, att = att, beam = beam})
					local maxPts = math.clamp(math.floor(tonumber(state.trailMax) or 400), 20, 2000)
					while #T.pts > maxPts do
						local old = table.remove(T.pts, 1)
						pcall(function() if old.beam then old.beam:Destroy() end end)
						pcall(function() old.att:Destroy() end)
						local nxt = T.pts[1]
						if nxt and nxt.beam then pcall(function() nxt.beam:Destroy() end); nxt.beam = nil end
					end
				end
			end
			task.wait(0.2)
		end
	end)
end

-- ---------------- ไม้บรรทัดวัดระยะ ----------------
UI._ruler = {}
local function clearRuler()
	local R = UI._ruler
	for _, k in ipairs({"aGui", "bGui", "midGui", "beam", "aAtt", "bAtt", "midAtt"}) do
		if R[k] then pcall(function() R[k]:Destroy() end); R[k] = nil end
	end
	R.aPos, R.bPos = nil, nil
end
UI.clearRuler = clearRuler

local function marker(att, text, color)
	local bb = Instance.new("BillboardGui")
	bb.Adornee = att
	bb.Size = UDim2.new(0, 26, 0, 26)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	safeParentGui(bb)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 1, 0)
	l.BackgroundColor3 = color
	l.Text = text
	l.TextColor3 = Color3.fromRGB(255, 255, 255)
	l.Font = Enum.Font.GothamBlack
	l.TextSize = 13
	l.Parent = bb
	Instance.new("UICorner", l).CornerRadius = UDim.new(1, 0)
	return bb
end

local function rulerText(a, b)
	local d = (b - a).Magnitude
	local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
	local dy = b.Y - a.Y
	return string.format("%.1f studs (~%.1f ม.)\nแนวราบ %.1f • สูง %s%.1f", d, d * 0.28, flat, dy >= 0 and "+" or "", dy)
end

local function setMid(R)
	local a, b = R.aPos, R.bPos
	if not a or not b then return end
	if not R.midAtt then
		R.midAtt = newAtt((a + b) / 2)
		R.midGui = Instance.new("BillboardGui")
		R.midGui.Adornee = R.midAtt
		R.midGui.Size = UDim2.new(0, 190, 0, 46)
		R.midGui.StudsOffset = Vector3.new(0, 1.5, 0)
		R.midGui.AlwaysOnTop = true
		R.midGui.LightInfluence = 0
		safeParentGui(R.midGui)
		local l = Instance.new("TextLabel")
		l.Name = "L"
		l.Size = UDim2.new(1, 0, 1, 0)
		l.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
		l.BackgroundTransparency = 0.2
		l.TextColor3 = Color3.fromRGB(255, 230, 120)
		l.Font = Enum.Font.GothamBold
		l.TextSize = 12
		l.Parent = R.midGui
		Instance.new("UICorner", l).CornerRadius = UDim.new(0, 8)
	end
	R.midAtt.WorldPosition = (a + b) / 2
	R.midGui.L.Text = rulerText(a, b)
end

function UI.applyRuler(on)
	local R = UI._ruler
	if R.conns then for _, c in ipairs(R.conns) do c:Disconnect() end; R.conns = nil end
	if R.live then R.live:Disconnect(); R.live = nil end
	clearRuler()
	if not on then return end
	local fromMe = state.rulerMode == "me"
	sendNotification("ไม้บรรทัด", fromMe and "แตะจุดที่ต้องการ จะวัดระยะจากตัวเราแบบสด" or "แตะ 2 จุดเพื่อวัดระยะ • แตะครั้งที่ 3 = เริ่มใหม่", UI.accent())
	R.conns = tapWatcher(function(res)
		local pos = res.Position
		if state.rulerMode == "me" then
			clearRuler()
			R.bAtt = newAtt(pos)
			R.bGui = marker(R.bAtt, "B", Color3.fromRGB(255, 120, 60))
			R.bPos = pos
			local root = UI.getRoot()
			R.aPos = root and root.Position or pos
			R.aAtt = newAtt(R.aPos)
			R.beam = newBeam(R.aAtt, R.bAtt, Color3.fromRGB(255, 220, 80), 0.18)
			setMid(R)
		elseif not R.aPos or R.bPos then
			clearRuler()
			R.aAtt = newAtt(pos)
			R.aGui = marker(R.aAtt, "A", UI.accent())
			R.aPos = pos
		else
			R.bAtt = newAtt(pos)
			R.bGui = marker(R.bAtt, "B", Color3.fromRGB(255, 120, 60))
			R.bPos = pos
			R.beam = newBeam(R.aAtt, R.bAtt, Color3.fromRGB(255, 220, 80), 0.18)
			setMid(R)
		end
	end)
	-- โหมด "จากตัวเรา": อัปเดตปลายเส้นตามตัวละครทุกเฟรม
	R.live = RunService.Heartbeat:Connect(function()
		if state.rulerMode ~= "me" or not R.aAtt or not R.bPos then return end
		local root = UI.getRoot()
		if root then
			R.aPos = root.Position
			R.aAtt.WorldPosition = R.aPos
			setMid(R)
		end
	end)
end

-- ---------------- แดชบอร์ด "เปิดอยู่ตอนนี้" ----------------
function UI.activeEntries()
	local list = {}
	for _, e in ipairs(UI.rows) do
		if e.on and e.kind ~= "tool" and UI.isLive(e) then
			local tabId = UI.rowPath(e.row)
			if tabId ~= "settings" then table.insert(list, e) end
		end
	end
	return list
end
function UI.activeCount()
	local n = #UI.activeEntries()
	if state.macroPlaying then n = n + 1 end
	if state._spectateConn then n = n + 1 end
	return n
end

function UI.openActiveNow()
	for _, root in ipairs({targetContainer, playerGui}) do
		pcall(function()
			local old = root and root:FindFirstChild("Phumipad_ActiveNow")
			if old then old:Destroy() end
		end)
	end
	local w = UI.window("Phumipad_ActiveNow", "เปิดอยู่ตอนนี้", "📋", 330)
	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, 0, 0, 300)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 3
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.LayoutOrder = getOrder()
	list.Parent = w.content
	UI.bind(list, "ScrollBarImageColor3", "accent")
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, 5)
	ll.Parent = list
	local lp = Instance.new("UIPadding")
	lp.PaddingRight = UDim.new(0, 6)
	lp.Parent = list

	local function smallBtn(parent, text, x, color, fn)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0, 44, 0, 26)
		b.Position = UDim2.new(1, x, 0.5, -13)
		b.BorderSizePixel = 0
		b.Text = text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
		b.BackgroundColor3 = color
		b.AutoButtonColor = false
		b.ZIndex = 6
		b:SetAttribute("PPNoTheme", true)
		b.Parent = parent
		UI.corner(b, "full")
		b.MouseButton1Click:Connect(fn)
		return b
	end

	local lastSig = nil
	local function fill(force)
		local entries = UI.activeEntries()
		local names = {}
		for _, e in ipairs(entries) do table.insert(names, e.name) end
		local sig = table.concat(names, "|") .. (state.macroPlaying and "|#m" or "") .. (state._spectateConn and "|#s" or "")
		if sig == lastSig and not force then return end
		lastSig = sig
		UI.clearChildren(list)
		local order = 0
		local function card(title, sub, onOff, onGo, protected)
			order = order + 1
			local row = UI.card(list, 46)
			row.LayoutOrder = order
			row:SetAttribute("PPNoCompact", true)
			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(1, onGo and -118 or -70, 0, 20)
			t.Position = UDim2.new(0, 10, 0, 5)
			t.BackgroundTransparency = 1
			t.Text = title
			t.Font = Enum.Font.GothamBold
			t.TextSize = 12.5
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.TextTruncate = Enum.TextTruncate.AtEnd
			t.Parent = row
			UI.bind(t, "TextColor3", "text")
			local s = Instance.new("TextLabel")
			s.Size = UDim2.new(1, onGo and -118 or -70, 0, 16)
			s.Position = UDim2.new(0, 10, 0, 24)
			s.BackgroundTransparency = 1
			s.Text = sub .. (protected and "  •  ปุ่มปิดหมดไม่ปิด" or "")
			s.Font = Enum.Font.GothamMedium
			s.TextSize = 10.5
			s.TextXAlignment = Enum.TextXAlignment.Left
			s.TextTruncate = Enum.TextTruncate.AtEnd
			s.Parent = row
			UI.bind(s, "TextColor3", "sub")
			smallBtn(row, "ปิด", -52, Color3.fromRGB(235, 55, 80), function()
				pcall(onOff)
				task.defer(function() fill(true) end)
			end)
			if onGo then smallBtn(row, "ไปที่", -100, UI.accent(), onGo) end
		end
		for _, e in ipairs(entries) do
			card(e.name, UI.rowPathText(e.row), e.activate, function()
				w.close()
				UI.jumpTo(e)
			end, UI.panicSkipped(e))
		end
		if state.macroPlaying then
			card("เล่น Macro", "AUTO  ›  Macro", function() state.macroPlaying = false end, nil, false)
		end
		if state._spectateConn then
			card("Spectate (ส่องกล้องผู้เล่น)", "TOOLS", function() if UI.resetCameraToSelf then UI.resetCameraToSelf() end end, nil, false)
		end
		if order == 0 then UI.hintLabel(list, "ไม่มีเมนูที่เปิดอยู่") end
	end
	fill(true)
	UI.buttonPair(w.content, "🔄 รีเฟรช", "ghost", function() fill(true) end, "⛔ ปิดหมด", "danger", function()
		UI.panic(false)
		task.defer(function() fill(true) end)
	end)
	task.spawn(function()
		while scriptAlive and w.gui.Parent do
			task.wait(1)
			pcall(fill, false)
		end
	end)
end

-- ---------------- การ์ดข้อมูลผู้เล่น (ละเอียด) ----------------
UI._joinTimes = {}
table.insert(globalConns, Players.PlayerAdded:Connect(function(p) UI._joinTimes[p.UserId] = os.time() end))

local DIRS = {"เหนือ", "ตะวันออกเฉียงเหนือ", "ตะวันออก", "ตะวันออกเฉียงใต้", "ใต้", "ตะวันตกเฉียงใต้", "ตะวันตก", "ตะวันตกเฉียงเหนือ"}
local function compass(from, to)
	local d = to - from
	local ang = math.deg(math.atan2(d.X, -d.Z)) % 360 -- 0 = ทิศ -Z (เหนือของ Roblox)
	return DIRS[math.floor((ang + 22.5) / 45) % 8 + 1]
end
local function relSide(to)
	-- ซ้าย/ขวา/หน้า/หลัง เทียบกับกล้องเรา
	local cam = Workspace.CurrentCamera
	local root = UI.getRoot()
	if not cam or not root then return "" end
	local look = cam.CFrame.LookVector
	local dir = (to - root.Position)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.1 then return "ตรงตำแหน่งเรา" end
	flat = flat.Unit
	local lf = Vector3.new(look.X, 0, look.Z)
	if lf.Magnitude < 0.01 then return "" end
	lf = lf.Unit
	local dot = lf:Dot(flat)
	local cross = lf.X * flat.Z - lf.Z * flat.X
	if dot > 0.7 then return "อยู่ด้านหน้า" elseif dot < -0.7 then return "อยู่ด้านหลัง"
	elseif cross > 0 then return "อยู่ทางขวา" else return "อยู่ทางซ้าย" end
end
local function ageText(days)
	days = math.max(0, math.floor(tonumber(days) or 0))
	local y = math.floor(days / 365)
	local m = math.floor((days % 365) / 30)
	local d = (days % 365) % 30
	local parts = {}
	if y > 0 then table.insert(parts, y .. " ปี") end
	if m > 0 then table.insert(parts, m .. " เดือน") end
	if d > 0 or #parts == 0 then table.insert(parts, d .. " วัน") end
	return table.concat(parts, " ")
end
local function fmtAgo(sec)
	sec = math.max(0, math.floor(sec))
	if sec < 60 then return sec .. " วิ" end
	if sec < 3600 then return math.floor(sec / 60) .. " นาที" end
	return string.format("%d ชม. %d นาที", math.floor(sec / 3600), math.floor(sec % 3600 / 60))
end

function UI.openPlayerInfo()
	for _, root in ipairs({targetContainer, playerGui}) do
		pcall(function()
			local old = root and root:FindFirstChild("Phumipad_PlayerInfo")
			if old then old:Destroy() end
		end)
	end
	local w = UI.window("Phumipad_PlayerInfo", "ข้อมูลผู้เล่น", "🪪", 340)
	local cur = nil
	local cache = {}
	local hl = nil

	local plist = UI.playerList(w.content, w.gui, 140, function(p)
		cur = p
		if not cache[p.UserId] then
			local c = {}
			cache[p.UserId] = c
			task.spawn(function() c.friend = UI.isFriend(p) end)
			task.spawn(function() if UI.isLikelyStaff then c.staff = UI.isLikelyStaff(p) end end)
			task.spawn(function()
				local ok, img = pcall(function()
					return Players:GetUserThumbnailAsync(p.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
				end)
				if ok then c.img = img end
			end)
		end
	end)
	local _ = plist

	-- หัวการ์ด: รูป + ชื่อ
	local head = UI.card(w.content, 74)
	head:SetAttribute("PPNoCompact", true)
	local avatar = Instance.new("ImageLabel")
	avatar.Size = UDim2.new(0, 58, 0, 58)
	avatar.Position = UDim2.new(0, 8, 0.5, -29)
	avatar.BackgroundColor3 = Color3.fromRGB(30, 36, 52)
	avatar.Image = ""
	avatar.Parent = head
	Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)
	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -84, 1, -10)
	nameLbl.Position = UDim2.new(0, 76, 0, 5)
	nameLbl.BackgroundTransparency = 1
	nameLbl.RichText = true
	nameLbl.TextWrapped = true
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextYAlignment = Enum.TextYAlignment.Center
	nameLbl.Font = Enum.Font.GothamMedium
	nameLbl.TextSize = 12
	nameLbl.Text = "เลือกผู้เล่นจากรายชื่อด้านบน"
	nameLbl.Parent = head
	UI.bind(nameLbl, "TextColor3", "text")

	local info = Instance.new("TextLabel")
	info.Size = UDim2.new(1, 0, 0, 0)
	info.AutomaticSize = Enum.AutomaticSize.Y
	info.BackgroundTransparency = 1
	info.RichText = true
	info.TextWrapped = true
	info.TextXAlignment = Enum.TextXAlignment.Left
	info.TextYAlignment = Enum.TextYAlignment.Top
	info.Font = Enum.Font.GothamMedium
	info.TextSize = 11.5
	info.Text = ""
	info.LayoutOrder = getOrder()
	info.Parent = w.content
	UI.bind(info, "TextColor3", "text")

	local function need()
		if cur and cur.Parent then return cur end
		sendNotification("ข้อมูลผู้เล่น", "เลือกผู้เล่นก่อน (หรือผู้เล่นออกไปแล้ว)", Color3.fromRGB(255, 160, 0))
		return nil
	end
	UI.buttonPair(w.content, "คัดลอกลิงก์โปรไฟล์", "primary", function()
		local p = need()
		if p then UI.copy("https://www.roblox.com/users/" .. p.UserId .. "/profile") end
	end, "คัดลอก UserId", "ghost", function()
		local p = need()
		if p then UI.copy(tostring(p.UserId)) end
	end)
	UI.buttonPair(w.content, "คัดลอกชื่อ (@)", "ghost", function()
		local p = need()
		if p then UI.copy(p.Name) end
	end, "วาร์ปไปหา", "ghost", function()
		local p = need()
		local r = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local me = UI.getRoot()
		if r and me then
			me.AssemblyLinearVelocity = Vector3.zero
			me.CFrame = r.CFrame * CFrame.new(0, 0, 4)
		end
	end)
	UI.buttonPair(w.content, "ไฮไลต์คนนี้", "ghost", function()
		local p = need()
		if hl then pcall(function() hl:Destroy() end); hl = nil return end
		if p and p.Character then
			hl = Instance.new("Highlight")
			hl.Adornee = p.Character
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.FillColor = UI.accent()
			hl.FillTransparency = 0.6
			hl.OutlineColor = Color3.fromRGB(255, 255, 255)
			safeParentGui(hl)
		end
	end, "ส่องกล้อง / เลิกส่อง", "ghost", function()
		local p = need()
		if state._spectateConn then
			if UI.resetCameraToSelf then UI.resetCameraToSelf() end
			return
		end
		if not p then return end
		if UI.resolveConflicts then UI.resolveConflicts("#spectate") end
		state._spectateConn = RunService.RenderStepped:Connect(function()
			local h = p.Parent and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			local cam = Workspace.CurrentCamera
			if not h then
				if UI.resetCameraToSelf then UI.resetCameraToSelf() end
				return
			end
			if cam then cam.CameraSubject = h end
		end)
	end)

	local function line(k, v) return "<b>" .. k .. ":</b> " .. v end
	local function render()
		local p = cur
		if not p then return end
		if not p.Parent then
			info.Text = "<font color=\"#FF5A6E\">ผู้เล่นคนนี้ออกจากเซิร์ฟไปแล้ว</font>"
			return
		end
		local c = cache[p.UserId] or {}
		if c.img and avatar.Image ~= c.img then avatar.Image = c.img end
		local tags = {}
		if p.MembershipType == Enum.MembershipType.Premium then table.insert(tags, "<font color=\"#FFD23C\">Premium</font>") end
		if c.friend then table.insert(tags, "<font color=\"#00E68C\">เพื่อนของคุณ</font>") end
		if c.staff then table.insert(tags, "<font color=\"#FF5A6E\">อาจเป็นทีมงาน</font>") end
		local age = tonumber(p.AccountAge) or 0
		if age < 7 then table.insert(tags, "<font color=\"#FF8C3C\">บัญชีใหม่มาก</font>")
		elseif age < 30 then table.insert(tags, "<font color=\"#FFB43C\">บัญชีใหม่</font>")
		elseif age >= 365 * 5 then table.insert(tags, "<font color=\"#8FA0C0\">บัญชีเก่า</font>") end
		nameLbl.Text = string.format("<b>%s</b>\n@%s\n%s", esc(p.DisplayName), esc(p.Name), table.concat(tags, " • "))

		local L = {}
		table.insert(L, "<b>— บัญชี —</b>")
		table.insert(L, line("UserId", tostring(p.UserId)))
		table.insert(L, line("อายุบัญชี", string.format("%s (%d วัน)", ageText(age), age)))
		table.insert(L, line("สร้างบัญชีประมาณ", os.date("%d/%m/%Y", os.time() - age * 86400)))
		table.insert(L, line("สมาชิก", p.MembershipType == Enum.MembershipType.Premium and "Premium" or "ทั่วไป"))
		table.insert(L, line("เป็นเพื่อนกับคุณ", c.friend == nil and "กำลังเช็ค..." or (c.friend and "ใช่" or "ไม่ใช่")))
		local okLoc, loc = pcall(function() return p.LocaleId end)
		if okLoc and loc and loc ~= "" then table.insert(L, line("ภาษาที่ตั้งไว้", esc(loc))) end
		if (tonumber(p.FollowUserId) or 0) > 0 then
			local f = Players:GetPlayerByUserId(p.FollowUserId)
			table.insert(L, line("ตามเข้าเซิร์ฟมาจาก", f and esc(f.DisplayName) or ("UserId " .. p.FollowUserId)))
		end
		local jt = UI._joinTimes[p.UserId]
		table.insert(L, line("อยู่ในเซิร์ฟนี้", jt and (fmtAgo(os.time() - jt) .. " แล้ว") or "ตั้งแต่ก่อนเปิดสคริปต์"))

		table.insert(L, "\n<b>— ทีม —</b>")
		if p.Team then
			local col = p.TeamColor.Color
			table.insert(L, line("ทีม", string.format("<font color=\"#%02X%02X%02X\">■</font> %s", math.floor(col.R * 255), math.floor(col.G * 255), math.floor(col.B * 255), esc(p.Team.Name))))
			local count = 0
			for _, q in ipairs(Players:GetPlayers()) do if q.Team == p.Team then count = count + 1 end end
			table.insert(L, line("คนในทีมนี้", count .. " คน"))
			table.insert(L, line("ทีมเดียวกับคุณ", (player.Team == p.Team) and "ใช่" or "ไม่ใช่"))
		else
			table.insert(L, line("ทีม", p.Neutral and "ไม่มีทีม (Neutral)" or "-"))
		end

		table.insert(L, "\n<b>— ตัวละคร —</b>")
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if hum and r then
			local me = UI.getRoot()
			if me then
				local dist = (r.Position - me.Position).Magnitude
				table.insert(L, line("ระยะห่าง", string.format("%.1f studs (~%.0f ม.)", dist, dist * 0.28)))
				table.insert(L, line("ทิศทาง", string.format("%s • %s", compass(me.Position, r.Position), relSide(r.Position))))
				local dy = r.Position.Y - me.Position.Y
				table.insert(L, line("ความสูงเทียบกับเรา", string.format("%s%.1f studs", dy >= 0 and "+" or "", dy)))
			end
			table.insert(L, line("ตำแหน่ง", string.format("%.0f, %.0f, %.0f", r.Position.X, r.Position.Y, r.Position.Z)))
			local hp = hum.MaxHealth > 0 and (hum.Health / hum.MaxHealth * 100) or 0
			table.insert(L, line("เลือด", hum.MaxHealth == math.huge and "ไม่จำกัด (God)" or string.format("%.0f / %.0f (%.0f%%)", hum.Health, hum.MaxHealth, hp)))
			table.insert(L, line("ความเร็วเดิน", string.format("%.0f", hum.WalkSpeed) .. ((hum.WalkSpeed > 30) and "  <font color=\"#FFB43C\">(สูงกว่าปกติ)</font>" or "")))
			table.insert(L, line("แรงกระโดด", hum.UseJumpPower and string.format("%.0f (JumpPower)", hum.JumpPower) or string.format("%.1f (JumpHeight)", hum.JumpHeight)))
			local okS, st = pcall(function() return hum:GetState().Name end)
			table.insert(L, line("สถานะ", (okS and st or "?") .. (hum.Sit and " • กำลังนั่ง" or "")))
			local tool = char:FindFirstChildOfClass("Tool")
			table.insert(L, line("ถืออยู่", tool and esc(tool.Name) or "ไม่ได้ถืออะไร"))
			local vel = r.AssemblyLinearVelocity.Magnitude
			table.insert(L, line("ความเร็วตอนนี้", string.format("%.1f studs/วิ", vel)))
		else
			table.insert(L, "ยังไม่มีตัวละคร (กำลังเกิด หรือตายอยู่)")
		end

		local ls = p:FindFirstChild("leaderstats")
		if ls and #ls:GetChildren() > 0 then
			table.insert(L, "\n<b>— Leaderstats —</b>")
			for _, v in ipairs(ls:GetChildren()) do
				if v:IsA("ValueBase") then table.insert(L, line(esc(v.Name), esc(tostring(v.Value)))) end
			end
		end
		table.insert(L, "\n<font color=\"#8FA0C0\">ลิงก์: roblox.com/users/" .. p.UserId .. "/profile</font>")
		info.Text = table.concat(L, "\n")
	end

	task.spawn(function()
		while scriptAlive and w.gui.Parent do
			pcall(render)
			task.wait(0.5)
		end
		if hl then pcall(function() hl:Destroy() end) end
	end)
end

-- ---------------- จัดลำดับ Route ----------------
function UI.routeList()
	local exist = {}
	for i, cf in pairs(state.savedPositions) do
		if typeof(cf) == "CFrame" then exist[i] = true end
	end
	local skip = {}
	for _, i in ipairs(type(state.routeSkip) == "table" and state.routeSkip or {}) do skip[tonumber(i) or -1] = true end
	local out, used = {}, {}
	for _, i in ipairs(type(state.routeOrder) == "table" and state.routeOrder or {}) do
		i = tonumber(i)
		if i and exist[i] and not used[i] then
			used[i] = true
			table.insert(out, i)
		end
	end
	local rest = {}
	for i in pairs(exist) do if not used[i] then table.insert(rest, i) end end
	table.sort(rest)
	for _, i in ipairs(rest) do table.insert(out, i) end
	local all = {}
	for _, i in ipairs(out) do table.insert(all, i) end
	local active = {}
	for _, i in ipairs(out) do if not skip[i] then table.insert(active, i) end end
	return active, all, skip
end

function UI.openRouteEditor()
	for _, root in ipairs({targetContainer, playerGui}) do
		pcall(function()
			local old = root and root:FindFirstChild("Phumipad_RouteEditor")
			if old then old:Destroy() end
		end)
	end
	local w = UI.window("Phumipad_RouteEditor", "จัดลำดับ Route", "🗺", 330)
	local list = Instance.new("Frame")
	list.Size = UDim2.new(1, 0, 0, 0)
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.BackgroundTransparency = 1
	list.LayoutOrder = getOrder()
	list.Parent = w.content
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, 5)
	ll.Parent = list

	local function save(all, skip)
		state.routeOrder = all
		local s = {}
		for i in pairs(skip) do if i > 0 then table.insert(s, i) end end
		state.routeSkip = s
	end

	local rebuild
	local function btn(parent, text, x, fn)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0, 30, 0, 28)
		b.Position = UDim2.new(1, x, 0.5, -14)
		b.BorderSizePixel = 0
		b.Text = text
		b.Font = Enum.Font.GothamBlack
		b.TextSize = 13
		b.AutoButtonColor = false
		b.ZIndex = 6
		b.Parent = parent
		UI.corner(b, 8)
		UI.bind(b, "BackgroundColor3", "surface2")
		UI.bind(b, "TextColor3", "text")
		b.MouseButton1Click:Connect(fn)
		return b
	end

	rebuild = function()
		UI.clearChildren(list)
		local _, all, skip = UI.routeList()
		if #all == 0 then
			UI.hintLabel(list, "ยังไม่มีจุดวาร์ป  •  บันทึกจุดในแท็บ 📍 Point ก่อน")
			return
		end
		local n = 0
		for pos, i in ipairs(all) do
			local on = not skip[i]
			if on then n = n + 1 end
			local row = UI.card(list, 42)
			row.LayoutOrder = pos
			row:SetAttribute("PPNoCompact", true)
			local check = Instance.new("TextButton")
			check.Size = UDim2.new(0, 26, 0, 26)
			check.Position = UDim2.new(0, 8, 0.5, -13)
			check.BorderSizePixel = 0
			check.Text = on and "✓" or ""
			check.Font = Enum.Font.GothamBlack
			check.TextSize = 14
			check.TextColor3 = Color3.fromRGB(255, 255, 255)
			check.BackgroundColor3 = on and UI.accent() or Color3.fromRGB(40, 46, 64)
			check.AutoButtonColor = false
			check.ZIndex = 6
			check:SetAttribute("PPNoTheme", true)
			check.Parent = row
			UI.corner(check, 7)
			check.MouseButton1Click:Connect(function()
				if skip[i] then skip[i] = nil else skip[i] = true end
				save(all, skip)
				rebuild()
			end)
			local lb = Instance.new("TextLabel")
			lb.Size = UDim2.new(1, -120, 1, 0)
			lb.Position = UDim2.new(0, 42, 0, 0)
			lb.BackgroundTransparency = 1
			lb.Text = string.format("%s%s", on and (n .. ". ") or "ข้าม • ", tostring(state.savedNames[i] or ("Spot " .. i)))
			lb.Font = Enum.Font.GothamMedium
			lb.TextSize = 12.5
			lb.TextXAlignment = Enum.TextXAlignment.Left
			lb.TextTruncate = Enum.TextTruncate.AtEnd
			lb.Parent = row
			UI.bind(lb, "TextColor3", on and "text" or "sub")
			btn(row, "▲", -72, function()
				if pos > 1 then
					all[pos], all[pos - 1] = all[pos - 1], all[pos]
					save(all, skip)
					rebuild()
				end
			end)
			btn(row, "▼", -38, function()
				if pos < #all then
					all[pos], all[pos + 1] = all[pos + 1], all[pos]
					save(all, skip)
					rebuild()
				end
			end)
		end
	end
	rebuild()
	UI.buttonPair(w.content, "🔄 รีเฟรช", "ghost", rebuild, "↺ รีเซ็ตลำดับ", "ghost", function()
		state.routeOrder, state.routeSkip = {}, {}
		rebuild()
	end)
end
end

-- ---------- v3.9: คำแปล EN ของเมนูใหม่ ----------
for k, v in pairs({
	["เครื่องมือตำแหน่ง"] = "Position tools",
	["ย้อนกลับจุดก่อนวาร์ป (Undo TP)"] = "Undo teleport",
	["Trail เส้นทางที่เดินผ่าน (จำนวนจุด)"] = "Trail (max points)",
	["ล้างเส้นทาง Trail"] = "Clear trail",
	["ไม้บรรทัดวัดระยะ (แตะจุดที่จะวัด)"] = "Ruler (tap points to measure)",
	["จุดถึงจุด"] = "Point to point",
	["จากตัวเรา"] = "From me",
	["ข้อมูลผู้เล่น (Player Info)"] = "Player Info",
	["เลือกผู้เล่นจากรายชื่อด้านบน"] = "Pick a player from the list above",
	["คัดลอกลิงก์โปรไฟล์"] = "Copy profile link",
	["คัดลอก UserId"] = "Copy UserId",
	["คัดลอกชื่อ (@)"] = "Copy username",
	["ไฮไลต์คนนี้"] = "Highlight",
	["ส่องกล้อง / เลิกส่อง"] = "Spectate / stop",
	["จัดลำดับ Route (เลือกจุด / เรียงลำดับ)"] = "Route order (pick / sort points)",
	["วนรอบ"] = "Loop",
	["ไป-กลับ"] = "Ping-pong",
	["สุ่มลำดับ"] = "Shuffle",
	["↺ รีเซ็ตลำดับ"] = "↺ Reset order",
	["ยังไม่มีจุดวาร์ป  •  บันทึกจุดในแท็บ 📍 Point ก่อน"] = "No waypoints yet  •  Save points in the 📍 Point tab first",
	["ปิด"] = "Off",
	["ไปที่"] = "Go",
	["ไม่มีเมนูที่เปิดอยู่"] = "No menus are on"
}) do UI.I18N[k] = v end
for _, p in ipairs({
	{"↩ จุดก่อนวาร์ปที่จำไว้: ", "↩ Saved undo points: "},
	{"โหมดวัด: ", "Ruler mode: "},
	{"โหมดการวน: ", "Route mode: "},
	{"ความเร็วเล่นซ้ำ: ", "Playback speed: "},
	{"โหมดเล่นซ้ำ: เดินจริง (เนียน)", "Playback mode: Real walking (natural)"},
	{"โหมดเล่นซ้ำ: ลอยตามเฟรม (แม่นยำ)", "Playback mode: Follow frames (exact)"}
}) do table.insert(UI.I18N_PREFIX, p) end
UI.I18N["เดินจริง"] = "Real walk"
UI.I18N["ลอยตามเฟรม"] = "Follow frames"

-- =========================================================================
-- ============ v3.10: Quick Bar • ชุดเมนูสำเร็จรูป • กฎอัตโนมัติ ==========
-- =========================================================================
do
local function closeOld(name)
	for _, root in ipairs({targetContainer, playerGui}) do
		pcall(function()
			local old = root and root:FindFirstChild(name)
			if old then old:Destroy() end
		end)
	end
end

local function mkScroll(parent, h)
	local sc = Instance.new("ScrollingFrame")
	sc.Size = UDim2.new(1, 0, 0, h)
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.ScrollBarThickness = 3
	sc.CanvasSize = UDim2.new(0, 0, 0, 0)
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.LayoutOrder = getOrder()
	sc.Parent = parent
	UI.bind(sc, "ScrollBarImageColor3", "accent")
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, 5)
	ll.Parent = sc
	local lp = Instance.new("UIPadding")
	lp.PaddingRight = UDim.new(0, 6)
	lp.Parent = sc
	return sc
end

local function pillBtn(parent, text, x, w, color, fn)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, 26)
	b.Position = UDim2.new(1, x, 0.5, -13)
	b.BorderSizePixel = 0
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.BackgroundColor3 = color
	b.AutoButtonColor = false
	b.ZIndex = 6
	b:SetAttribute("PPNoTheme", true)
	b.Parent = parent
	UI.corner(b, "full")
	b.MouseButton1Click:Connect(fn)
	return b
end

local function textRow(parent, title, sub, height)
	local row = UI.card(parent, height or 46)
	row:SetAttribute("PPNoCompact", true)
	local t = Instance.new("TextLabel")
	t.Name = "Title"
	t.Size = UDim2.new(1, -130, 0, 20)
	t.Position = UDim2.new(0, 10, 0, sub and 5 or 0)
	t.BackgroundTransparency = 1
	t.Text = title
	t.Font = Enum.Font.GothamBold
	t.TextSize = 12.5
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextTruncate = Enum.TextTruncate.AtEnd
	if not sub then t.Size = UDim2.new(1, -130, 1, 0) end
	t.Parent = row
	UI.bind(t, "TextColor3", "text")
	if sub then
		local s = Instance.new("TextLabel")
		s.Name = "Sub"
		s.Size = UDim2.new(1, -130, 0, 16)
		s.Position = UDim2.new(0, 10, 0, 24)
		s.BackgroundTransparency = 1
		s.Text = sub
		s.Font = Enum.Font.GothamMedium
		s.TextSize = 10.5
		s.TextXAlignment = Enum.TextXAlignment.Left
		s.TextTruncate = Enum.TextTruncate.AtEnd
		s.Parent = row
		UI.bind(s, "TextColor3", "sub")
	end
	return row
end

-- หาเมนูจากชื่อบางส่วน (ตรงทั้งชื่อก่อน แล้วค่อยหาแบบมีคำนี้อยู่ในชื่อ)
function UI.findEntryLoose(text)
	text = string.lower(string.match(tostring(text or ""), "^%s*(.-)%s*$"))
	if text == "" then return nil end
	for _, e in ipairs(UI.rows) do
		if UI.isLive(e) and string.lower(e.name) == text then return e end
	end
	for _, e in ipairs(UI.rows) do
		if UI.isLive(e) and string.find(string.lower(e.name), text, 1, true) then return e end
	end
	return nil
end

-- =====================================================================
-- ชุดเมนูสำเร็จรูป (Presets)
-- =====================================================================
UI.BUILTIN_PRESETS = {
	{name = "โหมดฟาร์ม", icon = "🌾", items = {"Built-in Anti-AFK", "Auto Collect (ระยะ studs)", "Run Route (พักจุดละ ? วิ)", "Income HUD (ลอยบนจอ)"}},
	{name = "โหมดสำรวจ", icon = "🧭", items = {"Fly (Built-in)", "Minimap (ระยะ studs)", "Object ESP (หาของตามชื่อ)", "Waypoint ESP (แสดงจุดในโลก)"}},
	{name = "โหมด AFK ปลอดภัย", icon = "🛟", items = {"Built-in Anti-AFK", "Anti-Void (ระยะตก studs)", "Low HP Escape (เลือด %)", "Auto Rejoin (on Disconnect)", "แจ้งเตือนเมื่อมีแอดมิน/ทีมงานเข้าเซิร์ฟ"}},
	{name = "โหมดลื่นสุด", icon = "⚡", items = {"Super FPS Booster", "Remove Fog / Blur (ลบหมอก)"}}
}

function UI.allPresets()
	local list = {}
	for _, p in ipairs(UI.BUILTIN_PRESETS) do table.insert(list, {name = p.name, icon = p.icon, items = p.items, builtin = true}) end
	if type(state.presets) == "table" then
		for _, p in ipairs(state.presets) do
			if type(p) == "table" and type(p.items) == "table" then
				table.insert(list, {name = tostring(p.name), icon = "⭐", items = p.items, builtin = false})
			end
		end
	end
	return list
end

function UI.findPreset(name)
	name = string.lower(tostring(name or ""))
	for _, p in ipairs(UI.allPresets()) do
		if string.lower(p.name) == name then return p end
	end
	for _, p in ipairs(UI.allPresets()) do
		if name ~= "" and string.find(string.lower(p.name), name, 1, true) then return p end
	end
	return nil
end

-- on = true เปิดทุกเมนูในชุด / false ปิดทุกเมนูในชุด
function UI.applyPreset(p, on, quiet)
	if not p then return end
	local done, missing = 0, {}
	UI.muteNotif = true
	for _, name in ipairs(p.items) do
		local e = UI.findEntry(name)
		if e and e.activate and e.kind ~= "tool" then
			if (on and not e.on) or (not on and e.on) then
				if pcall(e.activate) then done = done + 1 end
			end
		elseif not e then
			table.insert(missing, name)
		end
	end
	UI.muteNotif = false
	UI.refreshSections()
	if not quiet then
		local msg = string.format("%s %d เมนู", on and "เปิด" or "ปิด", done)
		if #missing > 0 then msg = msg .. " • หาไม่เจอ " .. #missing .. " เมนู" end
		sendNotification((on and "🧩 เปิดชุด: " or "🧩 ปิดชุด: ") .. p.name, msg, UI.accent())
	end
end

function UI.saveCurrentAsPreset(name)
	name = string.match(tostring(name or ""), "^%s*(.-)%s*$")
	if name == "" then name = "ชุดของฉัน " .. ((type(state.presets) == "table" and #state.presets or 0) + 1) end
	local items = {}
	for _, e in ipairs(UI.activeEntries()) do table.insert(items, e.name) end
	if #items == 0 then
		sendNotification("ชุดเมนู", "ยังไม่มีเมนูที่เปิดอยู่ให้บันทึก", Color3.fromRGB(255, 160, 0))
		return false
	end
	if type(state.presets) ~= "table" then state.presets = {} end
	for i, p in ipairs(state.presets) do
		if type(p) == "table" and p.name == name then table.remove(state.presets, i) break end
	end
	table.insert(state.presets, {name = name, items = items})
	sendNotification("🧩 บันทึกชุดเมนูแล้ว", string.format("%s (%d เมนู)", name, #items), UI.accent())
	if UI.rebuildPresetList then pcall(UI.rebuildPresetList) end
	return true
end

function UI.openPresetManager()
	closeOld("Phumipad_Presets")
	local w = UI.window("Phumipad_Presets", "ชุดเมนูสำเร็จรูป", "🧩", 340)
	local newName = ""
	UI.filterRow(w.content, "ชื่อชุดใหม่", "", "เช่น ฟาร์มบอส", function(v) newName = v end)
	local list
	local function fill()
		UI.clearChildren(list)
		for i, p in ipairs(UI.allPresets()) do
			local row = textRow(list, p.icon .. "  " .. p.name .. (p.builtin and "  (มีให้)" or ""), table.concat(p.items, ", "))
			row.LayoutOrder = i
			pillBtn(row, "เปิด", -118, 52, UI.accent(), function() UI.applyPreset(p, true) end)
			pillBtn(row, "ปิด", -62, 52, Color3.fromRGB(90, 100, 125), function() UI.applyPreset(p, false) end)
			if not p.builtin then
				local del = Instance.new("TextButton")
				del.Size = UDim2.new(0, 20, 0, 20)
				del.Position = UDim2.new(1, -140, 0.5, -10)
				del.BackgroundTransparency = 1
				del.Text = "×"
				del.Font = Enum.Font.GothamBold
				del.TextSize = 18
				del.ZIndex = 6
				del.Parent = row
				UI.bind(del, "TextColor3", "sub")
				del.MouseButton1Click:Connect(function()
					for k, q in ipairs(state.presets) do
						if q.name == p.name then table.remove(state.presets, k) break end
					end
					fill()
					if UI.rebuildPresetList then pcall(UI.rebuildPresetList) end
				end)
			end
		end
	end
	UI.button(w.content, "💾  บันทึกเมนูที่เปิดอยู่ตอนนี้เป็นชุดใหม่", "primary", function()
		if UI.saveCurrentAsPreset(newName) then fill() end
	end)
	list = mkScroll(w.content, 260)
	fill()
end

-- =====================================================================
-- Quick Bar: ปุ่มลอยบนจอ แตะเปิด/ปิดเมนูได้ทันที
-- =====================================================================
UI._qb = {}
local function shortName(name)
	local s = string.match(name, "^([^%(]+)") or name
	s = string.match(s, "^%s*(.-)%s*$")
	return s
end

function UI.rebuildQuickBar()
	local Q = UI._qb
	Q.token = (Q.token or 0) + 1
	local my = Q.token
	if Q.gui then pcall(function() Q.gui:Destroy() end); Q.gui = nil end
	if type(state.quickBar) ~= "table" then state.quickBar = {} end
	if not state.quickBarShow or #state.quickBar == 0 then return end

	local gui = Instance.new("ScreenGui")
	gui.Name = "Phumipad_QuickBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 13
	safeParentGui(gui)
	Q.gui = gui

	local n = #state.quickBar
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 62, 0, 22 + n * 58)
	frame.Position = (typeof(Q.pos) == "UDim2") and Q.pos or UDim2.new(0, 10, 0.5, -(22 + n * 58) / 2)
	frame.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	frame.BackgroundTransparency = 0.35
	frame.Active = true
	frame.Parent = gui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 16)
	local fs = Instance.new("UIStroke")
	fs.Color = UI.accent()
	fs.Transparency = 0.4
	fs.Parent = frame
	frame:GetPropertyChangedSignal("Position"):Connect(function() Q.pos = frame.Position end)

	local grip = Instance.new("TextLabel")
	grip.Size = UDim2.new(1, 0, 0, 18)
	grip.BackgroundTransparency = 1
	grip.Text = "⋮⋮"
	grip.Rotation = 90
	grip.TextColor3 = Color3.fromRGB(150, 165, 190)
	grip.Font = Enum.Font.GothamBold
	grip.TextSize = 12
	grip.Active = true
	grip.Parent = frame
	makeDraggable(grip, frame)

	local buttons = {}
	for i, name in ipairs(state.quickBar) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0, 50, 0, 50)
		b.Position = UDim2.new(0.5, -25, 0, 20 + (i - 1) * 58)
		b.BackgroundColor3 = Color3.fromRGB(24, 30, 44)
		b.Text = shortName(name)
		b.TextWrapped = true
		b.TextColor3 = Color3.fromRGB(230, 236, 250)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 10
		b.AutoButtonColor = false
		b.Parent = frame
		Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 4)
		pad.PaddingRight = UDim.new(0, 4)
		pad.Parent = b
		local st = Instance.new("UIStroke")
		st.Thickness = 2
		st.Color = Color3.fromRGB(70, 80, 105)
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = b
		local sc = Instance.new("UIScale")
		sc.Parent = b
		b.MouseButton1Click:Connect(function()
			sc.Scale = 0.85
			TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
			local e = UI.findEntry(name)
			if not e then
				sendNotification("Quick Bar", "หาเมนู \"" .. name .. "\" ไม่เจอ", Color3.fromRGB(255, 160, 0))
				return
			end
			pcall(e.activate)
		end)
		buttons[i] = {b = b, st = st, name = name}
	end

	task.spawn(function()
		while scriptAlive and Q.token == my and gui.Parent do
			local acc = UI.accent()
			fs.Color = acc
			for _, x in ipairs(buttons) do
				local e = UI.findEntry(x.name)
				local on = e and e.on and e.kind ~= "tool"
				x.st.Color = on and acc or ((e and e.kind == "tool") and Color3.fromRGB(255, 200, 40) or Color3.fromRGB(70, 80, 105))
				x.b.BackgroundColor3 = on and Color3.fromRGB(math.floor(acc.R * 90), math.floor(acc.G * 90), math.floor(acc.B * 90)) or Color3.fromRGB(24, 30, 44)
				x.b.TextTransparency = e and 0 or 0.5
				-- ภาษา EN: ใช้ชื่อแปล
				local label = (state.lang == "EN" and UI.trText and UI.trText(x.name)) or x.name
				local sn = shortName(label)
				if x.b.Text ~= sn then x.b.Text = sn end
			end
			task.wait(0.3)
		end
	end)
end

function UI.openQuickBarManager()
	closeOld("Phumipad_QuickBarEditor")
	local w = UI.window("Phumipad_QuickBarEditor", "จัดการ Quick Bar", "⚡", 340)
	local q = ""
	local selLbl = addSectionLabel(w.content, "")
	local selList, list
	local function inBar(name)
		for i, n in ipairs(state.quickBar) do if n == name then return i end end
		return nil
	end
	local fill
	local function fillSel()
		UI.clearChildren(selList)
		selLbl.Text = string.format("ปุ่มบน Quick Bar: %d / 6  (เรียงจากบนลงล่าง)", #state.quickBar)
		for i, name in ipairs(state.quickBar) do
			local row = textRow(selList, i .. ". " .. name, nil, 40)
			row.LayoutOrder = i
			pillBtn(row, "▲", -108, 32, Color3.fromRGB(60, 70, 95), function()
				if i > 1 then
					state.quickBar[i], state.quickBar[i - 1] = state.quickBar[i - 1], state.quickBar[i]
					fillSel(); UI.rebuildQuickBar()
				end
			end)
			pillBtn(row, "▼", -72, 32, Color3.fromRGB(60, 70, 95), function()
				if i < #state.quickBar then
					state.quickBar[i], state.quickBar[i + 1] = state.quickBar[i + 1], state.quickBar[i]
					fillSel(); UI.rebuildQuickBar()
				end
			end)
			pillBtn(row, "เอาออก", -36, 32, Color3.fromRGB(235, 55, 80), function()
				table.remove(state.quickBar, i)
				fillSel(); fill(); UI.rebuildQuickBar()
			end)
		end
		if #state.quickBar == 0 then UI.hintLabel(selList, "ยังไม่มีปุ่ม • เลือกเมนูจากรายการด้านล่าง") end
	end
	selList = mkScroll(w.content, 150)
	UI.filterRow(w.content, "ค้นหาเมนูที่จะเพิ่ม", "", "เช่น fly, esp, noclip", function(v)
		q = string.lower(v)
		fill()
	end)
	list = mkScroll(w.content, 200)
	fill = function()
		UI.clearChildren(list)
		local shown, seen = 0, {}
		for _, e in ipairs(UI.rows) do
			if shown >= 40 then break end
			if UI.isLive(e) and not seen[e.name] and UI.rowPath(e.row) ~= "settings" then
				seen[e.name] = true
				local hay = string.lower(e.name .. " " .. ((UI.trText and UI.trText(e.name)) or ""))
				if q == "" or string.find(hay, q, 1, true) then
					shown = shown + 1
					local row = textRow(list, e.name, UI.rowPathText(e.row))
					row.LayoutOrder = shown
					local added = inBar(e.name) ~= nil
					pillBtn(row, added and "✓ แล้ว" or "+ เพิ่ม", -66, 58, added and Color3.fromRGB(60, 70, 95) or UI.accent(), function()
						if inBar(e.name) then return end
						if #state.quickBar >= 6 then
							sendNotification("Quick Bar", "ใส่ได้สูงสุด 6 ปุ่ม", Color3.fromRGB(255, 160, 0))
							return
						end
						table.insert(state.quickBar, e.name)
						state.quickBarShow = true
						fillSel(); fill(); UI.rebuildQuickBar()
						if UI.quickBarRender then pcall(UI.quickBarRender, true) end
					end)
				end
			end
		end
		if shown == 0 then UI.hintLabel(list, "ไม่พบเมนู") end
	end
	fillSel()
	fill()
end

-- =====================================================================
-- กฎอัตโนมัติ "ถ้า … แล้ว …"
-- =====================================================================
UI.RULE_CONDS = {
	{key = "admin", label = "แอดมิน/ทีมงานเข้าเซิร์ฟ"},
	{key = "lowhp", label = "เลือดต่ำกว่า (%)", needVal = true, def = 30},
	{key = "goal", label = "รายได้ถึงเป้า (Earn)"},
	{key = "ping", label = "Ping สูงกว่า (ms)", needVal = true, def = 300},
	{key = "fps", label = "FPS ต่ำกว่า", needVal = true, def = 20},
	{key = "near", label = "ผู้เล่นอื่นเข้าใกล้ (studs)", needVal = true, def = 30},
	{key = "players", label = "ผู้เล่นในเซิร์ฟมากกว่า (คน)", needVal = true, def = 10},
	{key = "death", label = "ตัวละครตาย"},
	{key = "time", label = "ผ่านไป (นาที) หลังเปิดกฎ", needVal = true, def = 30}
}
UI.RULE_ACTS = {
	{key = "panic", label = "ปิดหมด"},
	{key = "panic_hide", label = "ปิดหมด + ซ่อนเมนู"},
	{key = "on", label = "เปิดเมนู", needTarget = "menu"},
	{key = "off", label = "ปิดเมนู", needTarget = "menu"},
	{key = "preset", label = "เปิดชุดเมนู", needTarget = "preset"},
	{key = "stop_auto", label = "หยุด Route / Macro / Collect / Farm"},
	{key = "safe", label = "วาร์ปไปจุดปลอดภัย"},
	{key = "hop", label = "ย้ายเซิร์ฟ"},
	{key = "leave", label = "ออกเกม"},
	{key = "notify", label = "แจ้งเตือนอย่างเดียว"}
}
local function findDef(list, key)
	for _, d in ipairs(list) do if d.key == key then return d end end
	return nil
end

function UI.ruleText(r)
	local c, a = findDef(UI.RULE_CONDS, r.cond), findDef(UI.RULE_ACTS, r.act)
	local ct = c and c.label or tostring(r.cond)
	if c and c.needVal then ct = string.gsub(ct, "%s*%(.-%)", "") .. " " .. tostring(r.val) end
	local at = a and a.label or tostring(r.act)
	if a and a.needTarget and r.target and r.target ~= "" then at = at .. " \"" .. tostring(r.target) .. "\"" end
	return "ถ้า " .. ct .. "  →  " .. at
end

-- ข้อมูลประกอบเงื่อนไข
UI._rules = {staff = {}, fps = 60, deadAt = 0, startAt = os.clock()}
local function checkStaff(p)
	if p == player or UI._rules.staff[p.UserId] ~= nil then return end
	UI._rules.staff[p.UserId] = false
	task.spawn(function()
		local ok, isStaff = pcall(UI.isLikelyStaff, p)
		UI._rules.staff[p.UserId] = (ok and isStaff) and true or false
	end)
end
for _, p in ipairs(Players:GetPlayers()) do checkStaff(p) end
table.insert(globalConns, Players.PlayerAdded:Connect(checkStaff))
do
	local frames = 0
	table.insert(globalConns, RunService.RenderStepped:Connect(function() frames = frames + 1 end))
	task.spawn(function()
		while scriptAlive do
			task.wait(1)
			UI._rules.fps = frames
			frames = 0
		end
	end)
end
local function hookDeathRule(char)
	task.spawn(function()
		local hum = char:WaitForChild("Humanoid", 15)
		if hum then hum.Died:Connect(function() UI._rules.deadAt = os.clock() end) end
	end)
end
if player.Character then hookDeathRule(player.Character) end
table.insert(globalConns, player.CharacterAdded:Connect(hookDeathRule))

local function readPingRule()
	local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	return (ok and type(v) == "number") and v or nil
end

local function condTrue(r)
	local v = tonumber(r.val) or 0
	if r.cond == "admin" then
		for _, p in ipairs(Players:GetPlayers()) do
			if UI._rules.staff[p.UserId] then return true end
		end
		return false
	elseif r.cond == "lowhp" then
		local _, hum = UI.getRoot()
		if hum and hum.Health > 0 and hum.MaxHealth > 0 and hum.MaxHealth ~= math.huge then
			return hum.Health / hum.MaxHealth * 100 < v
		end
		return false
	elseif r.cond == "goal" then
		return UI.earn ~= nil and UI.earn.goalHit == true
	elseif r.cond == "ping" then
		local p = readPingRule()
		return p ~= nil and p > v
	elseif r.cond == "fps" then
		return not state.screenTime and UI._rules.fps < v
	elseif r.cond == "near" then
		local me = UI.getRoot()
		if not me then return false end
		for _, p in ipairs(Players:GetPlayers()) do
			local hr = p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if hr and (hr.Position - me.Position).Magnitude <= v then return true end
		end
		return false
	elseif r.cond == "players" then
		return #Players:GetPlayers() > v
	elseif r.cond == "death" then
		return os.clock() - UI._rules.deadAt < 3
	elseif r.cond == "time" then
		return os.clock() - UI._rules.startAt >= v * 60
	end
	return false
end

local function runAction(r)
	local a = r.act
	if a == "panic" then
		UI.panic(false)
	elseif a == "panic_hide" then
		UI.panic(true)
	elseif a == "on" or a == "off" then
		local e = UI.findEntryLoose(r.target)
		if e and e.kind ~= "tool" and ((a == "on") ~= e.on) then pcall(e.activate)
		elseif e and e.kind == "tool" and a == "on" then pcall(e.activate) end
	elseif a == "preset" then
		UI.applyPreset(UI.findPreset(r.target), true, true)
	elseif a == "stop_auto" then
		for _, name in ipairs({"Run Route (พักจุดละ ? วิ)", "Auto Collect (ระยะ studs)", "รัน Auto Farm (ลูปที่เลือก)"}) do
			local e = UI.findEntry(name)
			if e and e.on then pcall(e.activate) end
		end
		state.macroPlaying = false
	elseif a == "safe" then
		local cf = UI.safeSpotCF and UI.safeSpotCF()
		local root = UI.getRoot()
		if cf and root then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = cf
		end
	elseif a == "hop" then
		if UI.serverHop then UI.serverHop("random") end
	elseif a == "leave" then
		if UI.exitGame then UI.exitGame("กฎอัตโนมัติ: " .. UI.ruleText(r)) end
	end
end

-- ทำงานแบบ "ขอบขาขึ้น": ทำครั้งเดียวตอนเงื่อนไขเพิ่งเป็นจริง แล้วรอจนเงื่อนไขหายก่อนถึงจะพร้อมอีกครั้ง
task.spawn(function()
	local armed = {}
	while scriptAlive do
		task.wait(1)
		if state.rulesOn and type(state.rules) == "table" then
			for i, r in ipairs(state.rules) do
				if type(r) == "table" and r.enabled ~= false then
					local key = tostring(i) .. ":" .. tostring(r.cond) .. ":" .. tostring(r.act)
					local ok, isTrue = pcall(condTrue, r)
					if ok and isTrue then
						if armed[key] ~= false then
							armed[key] = false
							sendNotification("⚡ กฎอัตโนมัติทำงาน", UI.ruleText(r), Color3.fromRGB(255, 175, 25))
							pcall(runAction, r)
						end
					elseif ok then
						armed[key] = true
					end
				end
			end
		end
	end
end)

function UI.openRulesManager()
	closeOld("Phumipad_Rules")
	local w = UI.window("Phumipad_Rules", "กฎอัตโนมัติ", "⚡", 350)
	if type(state.rules) ~= "table" then state.rules = {} end
	local draft = {cond = "admin", act = "panic", val = nil, target = ""}
	local preview = addSectionLabel(w.content, "")
	local function paint()
		local c = findDef(UI.RULE_CONDS, draft.cond)
		if c and c.needVal and draft.val == nil then draft.val = c.def end
		preview.Text = "ร่างกฎ: " .. UI.ruleText(draft)
	end

	addSectionLabel(w.content, "1) ถ้า... (เลือกเงื่อนไข)")
	local condLabels = {}
	for _, c in ipairs(UI.RULE_CONDS) do table.insert(condLabels, c.label) end
	for k = 1, #condLabels, 3 do
		local chunk = {}
		for j = k, math.min(k + 2, #condLabels) do table.insert(chunk, condLabels[j]) end
		addPresetChips(w.content, chunk, function(v)
			for _, c in ipairs(UI.RULE_CONDS) do
				if c.label == v then draft.cond = c.key; draft.val = c.needVal and c.def or nil end
			end
			paint()
		end)
	end
	UI.inputRow(w.content, "ค่าของเงื่อนไข (ถ้ามี)", 30, function(v)
		draft.val = v
		paint()
	end)

	addSectionLabel(w.content, "2) แล้ว... (เลือกสิ่งที่จะทำ)")
	local actLabels = {}
	for _, a in ipairs(UI.RULE_ACTS) do table.insert(actLabels, a.label) end
	for k = 1, #actLabels, 3 do
		local chunk = {}
		for j = k, math.min(k + 2, #actLabels) do table.insert(chunk, actLabels[j]) end
		addPresetChips(w.content, chunk, function(v)
			for _, a in ipairs(UI.RULE_ACTS) do
				if a.label == v then draft.act = a.key end
			end
			paint()
		end)
	end
	UI.filterRow(w.content, "ชื่อเมนู / ชุดเมนู", "", "เช่น Auto Collect หรือ โหมดฟาร์ม", function(v)
		draft.target = v
		paint()
	end)

	local list
	local function fill()
		UI.clearChildren(list)
		for i, r in ipairs(state.rules) do
			local row = textRow(list, UI.ruleText(r), r.enabled == false and "ปิดอยู่" or "เปิดอยู่")
			row.LayoutOrder = i
			pillBtn(row, r.enabled == false and "เปิด" or "พัก", -118, 52, r.enabled == false and UI.accent() or Color3.fromRGB(90, 100, 125), function()
				r.enabled = (r.enabled == false)
				fill()
				if UI.rebuildRuleSummary then pcall(UI.rebuildRuleSummary) end
			end)
			pillBtn(row, "ลบ", -62, 52, Color3.fromRGB(235, 55, 80), function()
				table.remove(state.rules, i)
				fill()
				if UI.rebuildRuleSummary then pcall(UI.rebuildRuleSummary) end
			end)
		end
		if #state.rules == 0 then UI.hintLabel(list, "ยังไม่มีกฎ • เลือกเงื่อนไขและสิ่งที่จะทำด้านบน แล้วกดเพิ่มกฎ") end
	end

	UI.button(w.content, "+  เพิ่มกฎนี้", "primary", function()
		local a = findDef(UI.RULE_ACTS, draft.act)
		local target = string.match(tostring(draft.target or ""), "^%s*(.-)%s*$")
		if a and a.needTarget == "menu" then
			local e = UI.findEntryLoose(target)
			if not e then
				sendNotification("กฎอัตโนมัติ", "หาเมนูที่ชื่อมีคำว่า \"" .. target .. "\" ไม่เจอ", Color3.fromRGB(255, 160, 0))
				return
			end
			target = e.name
		elseif a and a.needTarget == "preset" then
			local p = UI.findPreset(target)
			if not p then
				sendNotification("กฎอัตโนมัติ", "หาชุดเมนูชื่อ \"" .. target .. "\" ไม่เจอ", Color3.fromRGB(255, 160, 0))
				return
			end
			target = p.name
		end
		if #state.rules >= 20 then
			sendNotification("กฎอัตโนมัติ", "ตั้งได้สูงสุด 20 กฎ", Color3.fromRGB(255, 160, 0))
			return
		end
		local c = findDef(UI.RULE_CONDS, draft.cond)
		table.insert(state.rules, {cond = draft.cond, val = (c and c.needVal) and (tonumber(draft.val) or c.def) or nil,
			act = draft.act, target = (a and a.needTarget) and target or nil, enabled = true})
		if not state.rulesOn then
			sendNotification("กฎอัตโนมัติ", "เพิ่มแล้ว • อย่าลืมเปิดสวิตช์ 'เปิดใช้กฎอัตโนมัติ'", Color3.fromRGB(255, 160, 0))
		end
		UI._rules.startAt = os.clock()
		fill()
		if UI.rebuildRuleSummary then pcall(UI.rebuildRuleSummary) end
	end)
	addSectionLabel(w.content, "กฎที่ตั้งไว้")
	list = mkScroll(w.content, 200)
	paint()
	fill()
end
end

-- ---------- v3.10: คำแปล EN ----------
for k, v in pairs({
	["Quick Bar (ปุ่มลอยบนจอ)"] = "Quick Bar (floating buttons)",
	["แสดง Quick Bar บนจอ"] = "Show Quick Bar",
	["จัดการ Quick Bar (เลือก / เรียงปุ่ม)"] = "Manage Quick Bar",
	["ใส่ได้ 6 ปุ่ม แตะเปิด/ปิดได้ทันทีไม่ต้องเปิดเมนู • ขอบสีหลัก = เปิดอยู่ • ขอบเหลือง = ปุ่มเครื่องมือ • ลากที่แถบ ⋮⋮ ด้านบนเพื่อย้าย"] = "Up to 6 buttons, toggle without opening the menu • Accent ring = on • Yellow ring = tool • Drag the ⋮⋮ bar to move",
	["ชุดเมนูสำเร็จรูป (Presets)"] = "Menu presets",
	["จัดการชุดเมนู / บันทึกชุดใหม่"] = "Manage presets / save new",
	["💾  บันทึกเมนูที่เปิดอยู่ตอนนี้เป็นชุดใหม่"] = "💾  Save current menus as a preset",
	["ชื่อชุดใหม่"] = "New preset name",
	["เช่น ฟาร์มบอส"] = "e.g. Boss farm",
	["กฎอัตโนมัติ (ถ้า… แล้ว…)"] = "Auto rules (if… then…)",
	["เปิดใช้กฎอัตโนมัติ"] = "Enable auto rules",
	["ตั้งค่ากฎอัตโนมัติ (เพิ่ม / แก้ / ลบ)"] = "Set up auto rules",
	["ยังไม่มีกฎ"] = "No rules yet",
	["1) ถ้า... (เลือกเงื่อนไข)"] = "1) If... (pick a condition)",
	["2) แล้ว... (เลือกสิ่งที่จะทำ)"] = "2) Then... (pick an action)",
	["ค่าของเงื่อนไข (ถ้ามี)"] = "Condition value (if any)",
	["ชื่อเมนู / ชุดเมนู"] = "Menu / preset name",
	["+  เพิ่มกฎนี้"] = "+  Add this rule",
	["กฎที่ตั้งไว้"] = "Your rules",
	["ค้นหาเมนูที่จะเพิ่ม"] = "Search menus to add",
	["เปิด"] = "On",
	["พัก"] = "Pause",
	["ลบ"] = "Delete",
	["เอาออก"] = "Remove",
	["+ เพิ่ม"] = "+ Add",
	["✓ แล้ว"] = "✓ Added"
}) do UI.I18N[k] = v end
table.insert(UI.I18N_PREFIX, {"ร่างกฎ: ", "Draft: "})
table.insert(UI.I18N_PREFIX, {"ปุ่มบน Quick Bar: ", "Quick Bar buttons: "})

-- =========================================================================
-- ============ v3.18: ตัวช่วยกลาง (ใช้ร่วมทุกฟีเจอร์ตั้งแต่ v3.13) ==========
-- =========================================================================
do
local H = {}
function H.closeOld(name)
	for _, root in ipairs({targetContainer, playerGui}) do
		pcall(function()
			local old = root and root:FindFirstChild(name)
			if old then old:Destroy() end
		end)
	end
end
function H.flat(v) return Vector3.new(v.X, 0, v.Z) end
function H.instPos(inst)
	if not inst then return nil end
	if inst:IsA("BasePart") then return inst.Position end
	if inst:IsA("Attachment") then return inst.WorldPosition end
	if inst:IsA("Model") then
		local ok, cf = pcall(function() return inst:GetPivot() end)
		return ok and cf.Position or nil
	end
	if inst:IsA("Tool") then
		local h = inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart")
		return h and h.Position or nil
	end
	return nil
end
function H.inCharacter(inst)
	local m = inst:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then return true end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return false
end
-- "Tree, Rock" -> {"tree", "rock"}
function H.words(filter)
	local list = {}
	for w in string.gmatch(string.lower(tostring(filter or "")), "[^,]+") do
		w = string.match(w, "^%s*(.-)%s*$")
		if w ~= "" then table.insert(list, w) end
	end
	return list
end
function H.matchAny(text, list)
	text = string.lower(tostring(text or ""))
	for _, w in ipairs(list) do
		if string.find(text, w, 1, true) then return true end
	end
	return false
end
function H.deepcopy(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in pairs(t) do o[k] = H.deepcopy(v) end
	return o
end
function H.tpTo(pos)
	local root = UI.getRoot()
	if not root or not pos then return false end
	if UI._undo then UI._undo.skipUntil = os.clock() + 2 end
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	return true
end
local function list(parent)
	local l = Instance.new("UIListLayout")
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, 6)
	l.Parent = parent
end
function H.scrollBox(parent, h)
	local sc = Instance.new("ScrollingFrame")
	sc.Size = UDim2.new(1, 0, 0, h)
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.ScrollBarThickness = 3
	sc.CanvasSize = UDim2.new(0, 0, 0, 0)
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.LayoutOrder = getOrder()
	sc.Parent = parent
	UI.bind(sc, "ScrollBarImageColor3", "accent")
	list(sc)
	local lp = Instance.new("UIPadding")
	lp.PaddingRight = UDim.new(0, 6)
	lp.Parent = sc
	return sc
end
function H.holder(parent)
	local h = Instance.new("Frame")
	h.Size = UDim2.new(1, 0, 0, 0)
	h.AutomaticSize = Enum.AutomaticSize.Y
	h.BackgroundTransparency = 1
	h.LayoutOrder = getOrder()
	h.Parent = parent
	list(h)
	return h
end
function H.miniBtn(row, text, x, w, color, fn, h)
	h = h or 26
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, h)
	b.Position = UDim2.new(1, x, 0.5, -h / 2)
	b.BorderSizePixel = 0
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.BackgroundColor3 = color
	b.AutoButtonColor = false
	b.ZIndex = 6
	b:SetAttribute("PPNoTheme", true)
	b.Parent = row
	UI.corner(b, 8)
	b.MouseButton1Click:Connect(function() fn(b) end)
	return b
end
local function label(row, text, y, h, size, font, role, rightW)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -(rightW or 0) - 18, 0, h)
	t.Position = UDim2.new(0, 10, 0, y)
	t.BackgroundTransparency = 1
	t.Text = text
	t.Font = font
	t.TextSize = size
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Parent = row
	UI.bind(t, "TextColor3", role)
	return t
end
-- แถวการ์ด: หัวข้อ + บรรทัดรอง (ถ้ามี) • rightW = พื้นที่ปุ่มทางขวา
function H.textRow(parent, title, sub, rightW, height)
	local row, stroke = UI.card(parent, height or (sub and 48 or 40))
	row:SetAttribute("PPNoCompact", true)
	local t = label(row, title, sub and 5 or 10, 20, 12.5, Enum.Font.GothamBold, "text", rightW)
	local s = sub and label(row, sub, 26, 16, 10.5, Enum.Font.GothamMedium, "sub", rightW) or nil
	return row, stroke, t, s
end
-- แถวรายการแบบ เลือก/แก้/ลบ (ใช้กับ ลูปฟาร์ม / กฎร้านค้า / แผนงาน)
-- buttons = {{"ข้อความ", สี, function(btn) end}, ...} เรียงจากซ้ายไปขวา
function H.listRow(parent, order, title, sub, selected, buttons)
	local bw, gap, total = 44, 4, 0
	for _ in ipairs(buttons) do total = total + bw + gap end
	local row, stroke = H.textRow(parent, title, sub, total, 52)
	row.LayoutOrder = order
	if selected then stroke.Color = UI.accent(); stroke.Transparency = 0; stroke.Thickness = 1.5 end
	for i, spec in ipairs(buttons) do
		local b = H.miniBtn(row, spec[1], -(total - (i - 1) * (bw + gap)) - 2, bw, spec[2], spec[3], 28)
		b.TextSize = 11.5
		b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	end
	return row, stroke
end
-- ชิปเลือก ทีละ 3 อันต่อแถว
function H.chipsIn(parent, items, fn)
	for k = 1, #items, 3 do
		local chunk = {}
		for j = k, math.min(k + 2, #items) do table.insert(chunk, items[j]) end
		addPresetChips(parent, chunk, fn)
	end
end
-- ปุ่มลบแบบแตะ 2 ครั้ง (กันพลาด)
function H.confirmTap(btn, normalText, fn)
	if btn:GetAttribute("PPArm") and os.clock() - btn:GetAttribute("PPArm") < 2.5 then
		btn:SetAttribute("PPArm", nil)
		fn()
		return
	end
	btn:SetAttribute("PPArm", os.clock())
	btn.Text = "แน่ใจ?"
	task.delay(2.5, function() if btn.Parent then btn.Text = normalText end end)
end
UI.H = H
end

-- =========================================================================
-- ============ v3.13: AUTO FARM BUILDER • EXPLORER ========================
-- =========================================================================
do
local H = UI.H
local closeOld, scrollBox, holder, miniBtn, rowCard, words, flat, instPos, isCharacterPart, deepcopy =
	H.closeOld, H.scrollBox, H.holder, H.miniBtn, H.textRow, H.words, H.flat, H.instPos, H.inCharacter, H.deepcopy
local function matchAny(text, list) return #list == 0 or H.matchAny(text, list) end -- ว่าง = ตรงทุกอย่าง

-- =====================================================================
-- AUTO FARM BUILDER
-- =====================================================================
UI.FARM_STEPS = {
	{key = "goto_wp", icon = "📍", label = "ไปจุดวาร์ป", fields = {
		{k = "wp", t = "wp"},
		{k = "mode", t = "choice", opts = {"วาร์ป", "เดิน"}, def = "วาร์ป", label = "วิธีไป"}}},
	{key = "goto_pos", icon = "📌", label = "ไปตำแหน่ง", fields = {
		{k = "pos", t = "here"},
		{k = "mode", t = "choice", opts = {"เดิน", "วาร์ป"}, def = "เดิน", label = "วิธีไป"}}},
	{key = "goto_obj", icon = "🎯", label = "ไปหาวัตถุ", fields = {
		{k = "name", t = "text", label = "ชื่อวัตถุ (คั่นด้วย , ได้)", ph = "เช่น Tree, Rock"},
		{k = "mode", t = "choice", opts = {"วาร์ป", "เดิน"}, def = "วาร์ป", label = "วิธีไป"}}},
	{key = "interact", icon = "🤝", label = "กดปุ่มโต้ตอบ", fields = {
		{k = "name", t = "text", label = "ชื่อปุ่ม/วัตถุ (ว่าง = ปุ่มใกล้สุด)", ph = "เช่น Collect, Sell"},
		{k = "count", t = "num", label = "จำนวนครั้ง", def = 1},
		{k = "range", t = "num", label = "ระยะค้นหา (studs)", def = 25}}},
	{key = "click", icon = "🖱", label = "คลิกวัตถุ", fields = {
		{k = "name", t = "text", label = "ชื่อวัตถุ (ว่าง = ใกล้สุด)", ph = "เช่น Button"},
		{k = "count", t = "num", label = "จำนวนครั้ง", def = 1},
		{k = "range", t = "num", label = "ระยะค้นหา (studs)", def = 32}}},
	{key = "gui_click", icon = "🖲", label = "กดปุ่มบนจอ", fields = {
		{k = "text", t = "text", label = "ข้อความบนปุ่ม (คั่น , = กดตามลำดับ)", ph = "เช่น Sell All, Confirm"},
		{k = "count", t = "num", label = "จำนวนรอบ", def = 1}}},
	{key = "equip", icon = "✋", label = "ถือเครื่องมือ", fields = {
		{k = "name", t = "text", label = "ชื่อเครื่องมือ (ว่าง = ชิ้นแรก)", ph = "เช่น Pickaxe"}}},
	{key = "use_tool", icon = "⛏", label = "ใช้เครื่องมือ", fields = {
		{k = "count", t = "num", label = "จำนวนครั้ง", def = 5},
		{k = "interval", t = "num", label = "เว้นช่วง (วิ)", def = 0.3}}},
	{key = "collect", icon = "🧲", label = "เก็บของ", fields = {
		{k = "name", t = "text", label = "ชื่อของ (ว่าง = Tool ทุกชิ้น)", ph = "เช่น Coin, Gem"},
		{k = "range", t = "num", label = "ระยะ (studs)", def = 40},
		{k = "sec", t = "num", label = "เก็บนาน (วิ)", def = 3}}},
	{key = "wait", icon = "⏱", label = "รอ", fields = {
		{k = "sec", t = "num", label = "วินาที", def = 2}}},
	{key = "if_jump", icon = "🔀", label = "ถ้า…ข้ามไป", fields = {
		{k = "cond", t = "choice", opts = {"ค่า stat ≥", "ค่า stat <", "มีไอเทม", "ไม่มีไอเทม", "เลือดต่ำกว่า %", "ถึงเป้ารายได้", "ของในกระเป๋า ≥"}, def = "ค่า stat ≥", label = "เงื่อนไข"},
		{k = "what", t = "text", label = "ชื่อ stat หรือไอเทม", ph = "เช่น Money, Backpack"},
		{k = "val", t = "num", label = "ค่า (สำหรับ stat / เลือด)", def = 100},
		{k = "to", t = "num", label = "ถ้าจริง ข้ามไปขั้นที่", def = 1}}},
	{key = "jump", icon = "↪", label = "ไปขั้นที่", fields = {
		{k = "to", t = "num", label = "ขั้นที่", def = 1}}},
	{key = "notify", icon = "🔔", label = "แจ้งเตือน", fields = {
		{k = "text", t = "text", label = "ข้อความ", ph = "เช่น ขายของเสร็จแล้ว"}}},
	{key = "stop", icon = "⏹", label = "หยุดลูป", fields = {}}
}
local function stepDef(key)
	for _, d in ipairs(UI.FARM_STEPS) do if d.key == key then return d end end
	return nil
end

function UI.farmStepText(st)
	local d = stepDef(st.key)
	if not d then return "?" end
	local k = st.key
	local s = d.icon .. " " .. d.label
	if k == "goto_wp" then
		s = string.format("%s \"%s\" (%s)", s, tostring(st.wpName or ("Spot " .. tostring(st.wp))), tostring(st.mode or "วาร์ป"))
	elseif k == "goto_pos" then
		s = string.format("%s (%.0f, %.0f, %.0f) (%s)", s, tonumber(st.x) or 0, tonumber(st.y) or 0, tonumber(st.z) or 0, tostring(st.mode or "เดิน"))
	elseif k == "goto_obj" then
		s = string.format("%s \"%s\" (%s)", s, tostring(st.name or ""), tostring(st.mode or "วาร์ป"))
	elseif k == "interact" or k == "click" then
		s = string.format("%s \"%s\" ×%s", s, (st.name and st.name ~= "") and st.name or "ใกล้สุด", tostring(st.count or 1))
	elseif k == "gui_click" then
		s = string.format("%s \"%s\" ×%s", s, tostring(st.text or ""), tostring(st.count or 1))
	elseif k == "equip" then
		s = string.format("%s \"%s\"", s, (st.name and st.name ~= "") and st.name or "ชิ้นแรก")
	elseif k == "use_tool" then
		s = string.format("%s ×%s (ทุก %s วิ)", s, tostring(st.count or 5), tostring(st.interval or 0.3))
	elseif k == "collect" then
		s = string.format("%s \"%s\" %s วิ", s, (st.name and st.name ~= "") and st.name or "Tool", tostring(st.sec or 3))
	elseif k == "wait" then
		s = string.format("%s %s วิ", s, tostring(st.sec or 2))
	elseif k == "if_jump" then
		local c = tostring(st.cond or "")
		local tgt = (c == "มีไอเทม" or c == "ไม่มีไอเทม") and (" \"" .. tostring(st.what or "") .. "\"")
			or ((c == "ถึงเป้ารายได้") and "" or (" " .. tostring(st.what or "") .. " " .. tostring(st.val or "")))
		if c == "เลือดต่ำกว่า %" or c == "ของในกระเป๋า ≥" then tgt = " " .. tostring(st.val or "") end
		s = string.format("🔀 ถ้า %s%s → ขั้น %s", c, tgt, tostring(st.to or 1))
	elseif k == "jump" then
		s = string.format("↪ ไปขั้นที่ %s", tostring(st.to or 1))
	elseif k == "notify" then
		s = string.format("🔔 \"%s\"", tostring(st.text or ""))
	end
	return s
end

-- ---------------- ตัวรันลูป ----------------
UI._farm = {}
local FARM_TOGGLE = "รัน Auto Farm (ลูปที่เลือก)"
UI.FARM_TOGGLE = FARM_TOGGLE

local function farmWait(sec, alive)
	local t0 = os.clock()
	while alive() and os.clock() - t0 < sec do task.wait(math.min(0.1, sec)) end
end

local function moveToPos(pos, mode, alive)
	local root, hum = UI.getRoot()
	if not root or not pos then return false end
	if mode == "เดิน" and hum and UI.pathWalkTo then
		-- v3.14: เดินอ้อมสิ่งกีดขวาง ถ้าไปไม่ถึงค่อยวาร์ป
		if UI.pathWalkTo(pos, alive) then return true end
		if not alive() then return false end
	elseif mode == "เดิน" and hum then
		local t0, stuck = os.clock(), 0
		while alive() and os.clock() - t0 < 25 do
			root, hum = UI.getRoot()
			if not root or not hum then return false end
			if (flat(root.Position) - flat(pos)).Magnitude < 3.5 then return true end
			hum:MoveTo(pos)
			if flat(root.AssemblyLinearVelocity).Magnitude < 0.8 then
				stuck = stuck + 0.2
				if stuck > 0.6 then hum.Jump = true end
				if stuck > 3 then break end -- ติดนาน -> วาร์ปแทน
			else
				stuck = 0
			end
			task.wait(0.2)
		end
		if not alive() then return false end
	end
	root = UI.getRoot()
	if not root then return false end
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	return true
end

local function nearestObject(filter)
	local root = UI.getRoot()
	if not root then return nil end
	local ws = words(filter)
	if #ws == 0 then return nil end
	local best, bestD = nil, math.huge
	for _, d in ipairs(Workspace:GetDescendants()) do
		if (d:IsA("BasePart") or d:IsA("Model")) and matchAny(d.Name, ws) and not isCharacterPart(d) then
			local p = instPos(d)
			if p then
				local dist = (p - root.Position).Magnitude
				if dist < bestD then best, bestD = d, dist end
			end
		end
	end
	return best
end

function UI.firePrompt(pr)
	if type(fireproximityprompt) == "function" then
		return pcall(fireproximityprompt, pr)
	end
	return pcall(function()
		pr:InputHoldBegin()
		task.wait(math.max(pr.HoldDuration, 0.05))
		pr:InputHoldEnd()
	end)
end

local function findPrompts(filter, range)
	local root = UI.getRoot()
	if not root then return {} end
	local ws = words(filter)
	local list = {}
	for _, pr in ipairs(Workspace:GetDescendants()) do
		if pr:IsA("ProximityPrompt") and pr.Enabled then
			local p = instPos(pr.Parent)
			if p then
				local d = (p - root.Position).Magnitude
				local model = pr:FindFirstAncestorOfClass("Model")
				local hay = pr.ActionText .. " " .. pr.ObjectText .. " " .. pr.Parent.Name .. " " .. (model and model.Name or "")
				if d <= range and matchAny(hay, ws) then table.insert(list, {pr = pr, d = d}) end
			end
		end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	return list
end

local function findTool(filter)
	local ws = words(filter)
	local char = player.Character
	local bp = player:FindFirstChildOfClass("Backpack")
	for _, src in ipairs({char, bp}) do
		if src then
			for _, t in ipairs(src:GetChildren()) do
				if t:IsA("Tool") and matchAny(t.Name, ws) then return t end
			end
		end
	end
	return nil
end

local function readStat(name)
	local ws = words(name)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		for _, v in ipairs(ls:GetChildren()) do
			if v:IsA("ValueBase") and matchAny(v.Name, ws) then return parseStatNumber(v.Value) end
		end
	end
	if UI.earn and UI.earn.sources then
		for _, src in ipairs(UI.earn.sources) do
			if matchAny(src.name, ws) and src.obj and src.obj.Parent then return parseStatNumber(src.obj.Value) end
		end
	end
	return nil
end

-- คืนค่า: nil = ไปขั้นถัดไป, ตัวเลข = ข้ามไปขั้นนั้น, "stop" = หยุดลูป
local function runStep(st, alive)
	local k = st.key
	if k == "goto_wp" then
		local cf = state.savedPositions[tonumber(st.wp) or -1]
		if typeof(cf) ~= "CFrame" and st.wpName then
			for i, nm in pairs(state.savedNames) do
				if nm == st.wpName and typeof(state.savedPositions[i]) == "CFrame" then cf = state.savedPositions[i] break end
			end
		end
		if typeof(cf) ~= "CFrame" then
			sendNotification("Auto Farm", "หาจุดวาร์ป \"" .. tostring(st.wpName) .. "\" ไม่เจอ ข้ามขั้นนี้", Color3.fromRGB(255, 160, 0))
			return nil
		end
		moveToPos(cf.Position, st.mode, alive)
	elseif k == "goto_pos" then
		local x, y, z = tonumber(st.x), tonumber(st.y), tonumber(st.z)
		if not (x and y and z) then return nil end
		moveToPos(Vector3.new(x, y - 2.5, z), st.mode, alive)
	elseif k == "goto_obj" then
		local obj = nearestObject(st.name)
		if not obj then
			sendNotification("Auto Farm", "ไม่พบวัตถุ \"" .. tostring(st.name) .. "\" ข้ามขั้นนี้", Color3.fromRGB(255, 160, 0))
			return nil
		end
		moveToPos(instPos(obj), st.mode, alive)
	elseif k == "interact" then
		local range = math.max(tonumber(st.range) or 25, 3)
		local n = math.clamp(math.floor(tonumber(st.count) or 1), 1, 200)
		for _ = 1, n do
			if not alive() then break end
			local list = findPrompts(st.name, range)
			if #list == 0 then
				sendNotification("Auto Farm", "ไม่พบปุ่มโต้ตอบ \"" .. tostring(st.name or "") .. "\" ในระยะ " .. range, Color3.fromRGB(255, 160, 0))
				break
			end
			UI.firePrompt(list[1].pr)
			farmWait(math.max(0.25, (list[1].pr.HoldDuration or 0) + 0.15), alive)
		end
	elseif k == "click" then
		if type(fireclickdetector) ~= "function" then
			sendNotification("Auto Farm", "executor ไม่รองรับ fireclickdetector ข้ามขั้นนี้", Color3.fromRGB(255, 80, 80))
			return nil
		end
		local root = UI.getRoot()
		local range = math.max(tonumber(st.range) or 32, 3)
		local ws = words(st.name)
		local best, bestD = nil, math.huge
		for _, cd in ipairs(Workspace:GetDescendants()) do
			if cd:IsA("ClickDetector") and root then
				local p = instPos(cd.Parent)
				if p then
					local d = (p - root.Position).Magnitude
					if d <= range and d < bestD and matchAny(cd.Parent.Name, ws) then best, bestD = cd, d end
				end
			end
		end
		if not best then
			sendNotification("Auto Farm", "ไม่พบวัตถุให้คลิก \"" .. tostring(st.name or "") .. "\"", Color3.fromRGB(255, 160, 0))
			return nil
		end
		for _ = 1, math.clamp(math.floor(tonumber(st.count) or 1), 1, 200) do
			if not alive() then break end
			pcall(fireclickdetector, best)
			farmWait(0.25, alive)
		end
	elseif k == "gui_click" then
		for _ = 1, math.clamp(math.floor(tonumber(st.count) or 1), 1, 100) do
			if not alive() then break end
			for txt in string.gmatch(tostring(st.text or ""), "[^,]+") do
				txt = string.match(txt, "^%s*(.-)%s*$")
				if txt ~= "" and alive() then
					local okC = UI.guiClickText and UI.guiClickText(txt, 4)
					if not okC then
						sendNotification("Auto Farm", "ไม่เจอปุ่ม \"" .. txt .. "\" บนจอ", Color3.fromRGB(255, 160, 0))
					end
					farmWait(0.5, alive)
				end
			end
		end
	elseif k == "equip" then
		local _, hum = UI.getRoot()
		local tool = findTool(st.name)
		if tool and hum then
			pcall(function() hum:EquipTool(tool) end)
			farmWait(0.2, alive)
		else
			sendNotification("Auto Farm", "ไม่พบเครื่องมือ \"" .. tostring(st.name or "") .. "\"", Color3.fromRGB(255, 160, 0))
		end
	elseif k == "use_tool" then
		local char = player.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if not tool then
			local _, hum = UI.getRoot()
			tool = findTool("")
			if tool and hum then pcall(function() hum:EquipTool(tool) end); farmWait(0.2, alive) end
		end
		if not tool then
			sendNotification("Auto Farm", "ไม่มีเครื่องมือให้ใช้", Color3.fromRGB(255, 160, 0))
			return nil
		end
		for _ = 1, math.clamp(math.floor(tonumber(st.count) or 5), 1, 1000) do
			if not alive() then break end
			pcall(function() tool:Activate() end)
			farmWait(math.max(tonumber(st.interval) or 0.3, 0.05), alive)
		end
	elseif k == "collect" then
		local range = math.max(tonumber(st.range) or 40, 3)
		local ws = words(st.name)
		local t0 = os.clock()
		while alive() and os.clock() - t0 < math.max(tonumber(st.sec) or 3, 0.3) do
			local root = UI.getRoot()
			if root then
				for _, obj in ipairs(Workspace:GetDescendants()) do
					local target = nil
					if obj:IsA("Tool") and #ws == 0 then
						target = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart")
					elseif #ws > 0 and (obj:IsA("Tool") or obj:IsA("BasePart")) and matchAny(obj.Name, ws) then
						target = obj:IsA("Tool") and (obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart")) or obj
					end
					if target and target:IsA("BasePart") and not isCharacterPart(target) then
						local d = (target.Position - root.Position).Magnitude
						if d <= range and d > 0.5 then
							if type(firetouchinterest) == "function" then
								pcall(function()
									firetouchinterest(target, root, 0)
									firetouchinterest(target, root, 1)
								end)
							else
								root.CFrame = CFrame.new(target.Position + Vector3.new(0, 3, 0))
								task.wait(0.1)
							end
						end
					end
				end
			end
			farmWait(0.3, alive)
		end
	elseif k == "wait" then
		farmWait(math.max(tonumber(st.sec) or 2, 0), alive)
	elseif k == "if_jump" then
		local c, ok = tostring(st.cond or ""), false
		local v = tonumber(st.val) or 0
		if c == "ค่า stat ≥" or c == "ค่า stat <" then
			local cur = readStat(st.what)
			if cur then ok = (c == "ค่า stat ≥") and (cur >= v) or (c == "ค่า stat <" and cur < v) end
		elseif c == "มีไอเทม" then
			ok = findTool(st.what) ~= nil and tostring(st.what or "") ~= ""
		elseif c == "ไม่มีไอเทม" then
			ok = findTool(st.what) == nil
		elseif c == "เลือดต่ำกว่า %" then
			local _, hum = UI.getRoot()
			ok = hum ~= nil and hum.MaxHealth > 0 and hum.MaxHealth ~= math.huge and (hum.Health / hum.MaxHealth * 100 < v)
		elseif c == "ของในกระเป๋า ≥" then
			ok = UI.bagCount ~= nil and UI.bagCount() >= v
		elseif c == "ถึงเป้ารายได้" then
			ok = UI.earn ~= nil and UI.earn.goalHit == true
		end
		if ok then return math.floor(tonumber(st.to) or 1) end
	elseif k == "jump" then
		return math.floor(tonumber(st.to) or 1)
	elseif k == "notify" then
		sendNotification("🏭 Auto Farm", tostring(st.text or ""), UI.accent())
	elseif k == "stop" then
		return "stop"
	end
	return nil
end

function UI.farmStop()
	UI._farm.token = (UI._farm.token or 0) + 1
	UI._farm.flow = nil
end

function UI.farmStart(flow)
	local F = UI._farm
	F.token = (F.token or 0) + 1
	local my = F.token
	F.flow, F.step, F.loop = flow, 1, 1
	local function alive() return state.farmOn and F.token == my and scriptAlive end
	task.spawn(function()
		local finishedMsg = nil
		while alive() do
			local steps = flow.steps or {}
			if #steps == 0 then
				finishedMsg = "ลูปนี้ยังไม่มีขั้นตอน"
				break
			end
			local i, count = 1, 0
			while alive() and i <= #steps do
				F.step = i
				-- รอตัวละครเกิดใหม่ (ตายระหว่างฟาร์มแล้วทำต่อ)
				while alive() do
					local root, hum = UI.getRoot()
					if root and hum and hum.Health > 0 then break end
					task.wait(0.5)
				end
				if not alive() then break end
				-- v3.16: รอ Loot Sniper / Auto Shop ยืมตัวละครอยู่
				while alive() and (UI._farmHold or 0) > 0 do task.wait(0.3) end
				if not alive() then break end
				local ok, res = pcall(runStep, steps[i], alive)
				if not ok then
					sendNotification("Auto Farm", "ขั้นที่ " .. i .. " ผิดพลาด: " .. tostring(res), Color3.fromRGB(255, 80, 80))
					res = nil
				end
				if res == "stop" then
					finishedMsg = "เจอขั้น 'หยุดลูป'"
					break
				end
				i = (type(res) == "number") and math.clamp(res, 1, #steps) or (i + 1)
				count = count + 1
				task.wait(0.05) -- กันลูปที่ไม่มีการรอ ทำงานรัวจนเครื่องค้าง
			end
			if finishedMsg then break end
			if not alive() then break end
			F.loop = F.loop + 1
			local loops = math.floor(tonumber(flow.loops) or 0)
			if loops > 0 and F.loop > loops then
				finishedMsg = string.format("ครบ %d รอบแล้ว", loops)
				break
			end
		end
		if F.token == my then
			F.flow = nil
			if finishedMsg then sendNotification("🏭 Auto Farm จบ", finishedMsg, UI.accent()) end
			if state.farmOn then
				local e = UI.findEntry(FARM_TOGGLE)
				if e and e.on then pcall(e.activate) end
			end
		end
	end)
end

function UI.farmStatusText()
	local F = UI._farm
	local flows = type(state.farmFlows) == "table" and state.farmFlows or {}
	if F.flow and state.farmOn then
		local steps = F.flow.steps or {}
		local st = steps[F.step or 1]
		return string.format("▶ %s • ขั้น %d/%d • รอบ %d\n%s", tostring(F.flow.name), F.step or 1, #steps, F.loop or 1,
			st and UI.farmStepText(st) or "")
	end
	local sel = flows[tonumber(state.farmSelected) or 1]
	return sel and ("หยุดอยู่ • ลูปที่เลือก: " .. tostring(sel.name)) or "ยังไม่มีลูป • กด 'สร้างลูปใหม่'"
end

-- ---------------- หน้าต่างสร้าง/แก้ไขลูป ----------------

function UI.openFarmEditor(index)
	closeOld("Phumipad_FarmEditor")
	if type(state.farmFlows) ~= "table" then state.farmFlows = {} end
	local src = index and state.farmFlows[index]
	local flow = src and deepcopy(src) or {name = "ลูปใหม่ " .. (#state.farmFlows + 1), loops = 0, steps = {}}
	flow.steps = flow.steps or {}

	local w = UI.window("Phumipad_FarmEditor", index and "แก้ไขลูปฟาร์ม" or "สร้างลูปฟาร์มใหม่", "🏭", 350)
	local cam = Workspace.CurrentCamera
	local maxH = cam and math.clamp(cam.ViewportSize.Y - 190, 260, 560) or 420
	local body = scrollBox(w.content, maxH)

	local nameBox = UI.filterRow(body, "ชื่อลูป", flow.name, "เช่น ฟาร์มไม้ แล้วขาย", function(v) flow.name = v end)
	local loopBox = UI.filterRow(body, "จำนวนรอบ (0 = ไม่จำกัด)", tostring(flow.loops or 0), "0", function(v)
		flow.loops = math.max(0, math.floor(tonumber(v) or 0))
	end)

	local stepsLbl = addSectionLabel(body, "")
	local list = holder(body)
	local editing = nil -- ลำดับขั้นที่กำลังแก้ (nil = เพิ่มใหม่)
	local curType = "goto_wp"
	local draft = {}
	local fieldBoxes = {}
	local addBtn, setAddStyle

	local rebuildList, rebuildParams
	rebuildList = function()
		UI.clearChildren(list)
		stepsLbl.Text = string.format("ขั้นตอนทั้งหมด (%d) • ทำจากบนลงล่าง แล้ววนใหม่", #flow.steps)
		if #flow.steps == 0 then
			UI.hintLabel(list, "ยังไม่มีขั้นตอน • เลือกประเภทด้านล่าง กรอกค่า แล้วกด '+ เพิ่มขั้นนี้'")
		end
		for i, st in ipairs(flow.steps) do
			local row = rowCard(list, i .. ". " .. UI.farmStepText(st), nil, 124)
			row.LayoutOrder = i
			if editing == i then
				local s = row:FindFirstChildOfClass("UIStroke")
				if s then s.Color = UI.accent(); s.Transparency = 0 end
			end
			miniBtn(row, "▲", -126, 28, Color3.fromRGB(60, 70, 95), function()
				if i > 1 then
					flow.steps[i], flow.steps[i - 1] = flow.steps[i - 1], flow.steps[i]
					editing = nil
					rebuildList()
				end
			end)
			miniBtn(row, "▼", -94, 28, Color3.fromRGB(60, 70, 95), function()
				if i < #flow.steps then
					flow.steps[i], flow.steps[i + 1] = flow.steps[i + 1], flow.steps[i]
					editing = nil
					rebuildList()
				end
			end)
			miniBtn(row, "แก้", -62, 30, UI.accent(), function()
				editing = i
				curType = st.key
				draft = deepcopy(st)
				rebuildParams()
				rebuildList()
				if setAddStyle then setAddStyle("primary", "💾  บันทึกการแก้ไขขั้นที่ " .. i) end
			end)
			miniBtn(row, "✕", -30, 26, Color3.fromRGB(235, 55, 80), function()
				table.remove(flow.steps, i)
				editing = nil
				if setAddStyle then setAddStyle("primary", "+  เพิ่มขั้นนี้") end
				rebuildList()
			end)
		end
	end

	addSectionLabel(body, "เลือกประเภทขั้นตอน")
	local typeLabels = {}
	for _, d in ipairs(UI.FARM_STEPS) do table.insert(typeLabels, d.icon .. " " .. d.label) end
	for k = 1, #typeLabels, 3 do
		local chunk = {}
		for j = k, math.min(k + 2, #typeLabels) do table.insert(chunk, typeLabels[j]) end
		addPresetChips(body, chunk, function(v)
			for _, d in ipairs(UI.FARM_STEPS) do
				if d.icon .. " " .. d.label == v then curType = d.key end
			end
			editing = nil
			draft = {}
			if setAddStyle then setAddStyle("primary", "+  เพิ่มขั้นนี้") end
			rebuildParams()
			rebuildList()
		end)
	end
	local typeLbl = addSectionLabel(body, "")
	local params = holder(body)

	rebuildParams = function()
		UI.clearChildren(params)
		fieldBoxes = {}
		local d = stepDef(curType)
		if not d then return end
		typeLbl.Text = "ตั้งค่า: " .. d.icon .. " " .. d.label .. (editing and ("  (กำลังแก้ขั้นที่ " .. editing .. ")") or "")
		draft.key = curType
		for _, f in ipairs(d.fields) do
			if f.t == "wp" then
				local names, idxs = {}, {}
				local keys = {}
				for i in pairs(state.savedPositions) do table.insert(keys, i) end
				table.sort(keys)
				for _, i in ipairs(keys) do
					if typeof(state.savedPositions[i]) == "CFrame" then
						table.insert(names, tostring(state.savedNames[i] or ("Spot " .. i)))
						table.insert(idxs, i)
					end
				end
				local wpLbl = addSectionLabel(params, "จุดวาร์ป: " .. tostring(draft.wpName or "ยังไม่ได้เลือก"))
				if #names == 0 then
					UI.hintLabel(params, "ยังไม่มีจุดวาร์ป • บันทึกจุดในแท็บ 📍 Point ก่อน")
				end
				for k = 1, #names, 3 do
					local chunk = {}
					for j = k, math.min(k + 2, #names) do table.insert(chunk, names[j]) end
					addPresetChips(params, chunk, function(v)
						for j, nm in ipairs(names) do
							if nm == v then draft.wp, draft.wpName = idxs[j], nm end
						end
						wpLbl.Text = "จุดวาร์ป: " .. v
					end)
				end
			elseif f.t == "here" then
				local function posText()
					return draft.x and string.format("ตำแหน่ง: %.0f, %.0f, %.0f", draft.x, draft.y, draft.z) or "ตำแหน่ง: ยังไม่ได้เลือก"
				end
				local posLbl = addSectionLabel(params, posText())
				UI.button(params, "📌  ใช้ตำแหน่งที่ยืนอยู่ตอนนี้", "ghost", function()
					local root = UI.getRoot()
					if root then
						local p = root.Position
						draft.x, draft.y, draft.z = math.floor(p.X * 10) / 10, math.floor(p.Y * 10) / 10, math.floor(p.Z * 10) / 10
						posLbl.Text = posText()
					end
				end)
			elseif f.t == "choice" then
				if draft[f.k] == nil then draft[f.k] = f.def end
				local lbl = addSectionLabel(params, (f.label or f.k) .. ": " .. tostring(draft[f.k]))
				for k = 1, #f.opts, 3 do
					local chunk = {}
					for j = k, math.min(k + 2, #f.opts) do table.insert(chunk, f.opts[j]) end
					addPresetChips(params, chunk, function(v)
						draft[f.k] = v
						lbl.Text = (f.label or f.k) .. ": " .. v
					end)
				end
			else
				if draft[f.k] == nil and f.def ~= nil then draft[f.k] = f.def end
				local box = UI.filterRow(params, f.label or f.k, draft[f.k] ~= nil and tostring(draft[f.k]) or "", f.ph or "", function(v)
					draft[f.k] = (f.t == "num") and (tonumber(v) or f.def) or v
				end)
				fieldBoxes[f.k] = {box = box, t = f.t, def = f.def}
			end
		end
	end

	addBtn, setAddStyle = UI.button(body, "+  เพิ่มขั้นนี้", "primary", function()
		-- อ่านค่าจากช่องกรอกตรงๆ (เผื่อยังไม่ได้กดออกจากช่อง)
		for k, fb in pairs(fieldBoxes) do
			if fb.box and fb.box.Parent then
				draft[k] = (fb.t == "num") and (tonumber(fb.box.Text) or fb.def) or fb.box.Text
			end
		end
		draft.key = curType
		if curType == "goto_wp" and not draft.wp then
			sendNotification("Auto Farm", "เลือกจุดวาร์ปก่อน", Color3.fromRGB(255, 160, 0))
			return
		end
		if curType == "goto_pos" and not draft.x then
			sendNotification("Auto Farm", "กด 'ใช้ตำแหน่งที่ยืนอยู่ตอนนี้' ก่อน", Color3.fromRGB(255, 160, 0))
			return
		end
		if curType == "goto_obj" and (not draft.name or draft.name == "") then
			sendNotification("Auto Farm", "ใส่ชื่อวัตถุก่อน", Color3.fromRGB(255, 160, 0))
			return
		end
		if #flow.steps >= 60 and not editing then
			sendNotification("Auto Farm", "ลูปหนึ่งมีได้สูงสุด 60 ขั้น", Color3.fromRGB(255, 160, 0))
			return
		end
		if editing and flow.steps[editing] then
			flow.steps[editing] = deepcopy(draft)
		else
			table.insert(flow.steps, deepcopy(draft))
		end
		editing = nil
		local keepType = curType
		draft = {}
		curType = keepType
		if setAddStyle then setAddStyle("primary", "+  เพิ่มขั้นนี้") end
		rebuildParams()
		rebuildList()
	end)

	UI.buttonPair(w.content, "💾  บันทึกลูป", "primary", function()
		if nameBox and nameBox.Parent then flow.name = nameBox.Text ~= "" and nameBox.Text or flow.name end
		if loopBox and loopBox.Parent then flow.loops = math.max(0, math.floor(tonumber(loopBox.Text) or 0)) end
		if index and state.farmFlows[index] then
			state.farmFlows[index] = flow
		else
			table.insert(state.farmFlows, flow)
			state.farmSelected = #state.farmFlows
		end
		sendNotification("🏭 บันทึกลูปแล้ว", string.format("%s (%d ขั้น)", tostring(flow.name), #flow.steps), UI.accent())
		if UI.rebuildFarmList then pcall(UI.rebuildFarmList) end
		w.close()
	end, "ยกเลิก", "ghost", function() w.close() end)

	rebuildParams()
	rebuildList()
end

-- สร้างลูปอัตโนมัติจากจุดวาร์ปทั้งหมด: ไปจุด -> กดปุ่มใกล้สุด -> รอ 1 วิ
function UI.farmFromWaypoints()
	local keys = {}
	for i, cf in pairs(state.savedPositions) do
		if typeof(cf) == "CFrame" then table.insert(keys, i) end
	end
	table.sort(keys)
	if #keys == 0 then
		sendNotification("Auto Farm", "ยังไม่มีจุดวาร์ป • บันทึกจุดในแท็บ Point ก่อน", Color3.fromRGB(255, 160, 0))
		return
	end
	local steps = {}
	for _, i in ipairs(keys) do
		table.insert(steps, {key = "goto_wp", wp = i, wpName = tostring(state.savedNames[i] or ("Spot " .. i)), mode = "วาร์ป"})
		table.insert(steps, {key = "interact", name = "", count = 1, range = 25})
		table.insert(steps, {key = "wait", sec = 1})
	end
	if type(state.farmFlows) ~= "table" then state.farmFlows = {} end
	table.insert(state.farmFlows, {name = "จากจุดวาร์ป " .. (#state.farmFlows + 1), loops = 0, steps = steps})
	state.farmSelected = #state.farmFlows
	sendNotification("🏭 สร้างลูปแล้ว", string.format("%d ขั้น จาก %d จุดวาร์ป • กดแก้เพื่อปรับชื่อปุ่ม/เวลารอ", #steps, #keys), UI.accent())
	if UI.rebuildFarmList then pcall(UI.rebuildFarmList) end
end

-- =====================================================================
-- EXPLORER (ดูโครงสร้างเกมแบบ Dex)
-- =====================================================================
local SERVICES = {"Workspace", "Players", "Lighting", "ReplicatedStorage", "ReplicatedFirst", "StarterGui", "StarterPack", "StarterPlayer", "Teams", "SoundService"}
local CLASS_TAG = {
	Model = "MDL", Folder = "DIR", Part = "PRT", MeshPart = "MSH", UnionOperation = "UNI", WedgePart = "WDG",
	Script = "SCR", LocalScript = "LSC", ModuleScript = "MOD", RemoteEvent = "REV", RemoteFunction = "RFN",
	BindableEvent = "BEV", ProximityPrompt = "PRM", ClickDetector = "CLK", Tool = "TOL", Humanoid = "HUM",
	Sound = "SND", Attachment = "ATT", ScreenGui = "GUI", Frame = "FRM", TextLabel = "TXT", Decal = "DCL",
	Texture = "TEX", SpawnLocation = "SPN", Player = "PLR", Team = "TEM", Configuration = "CFG"
}
local function tagOf(inst)
	local t = CLASS_TAG[inst.ClassName]
	if t then return t end
	if inst:IsA("ValueBase") then return "VAL" end
	if inst:IsA("BasePart") then return "PRT" end
	if inst:IsA("GuiObject") then return "GUI" end
	if inst:IsA("Light") then return "LGT" end
	return string.upper(string.sub(inst.ClassName, 1, 3))
end

function UI.instPath(inst)
	if not inst then return "nil" end
	if inst == game then return "game" end
	local parts = {}
	local node = inst
	while node and node ~= game do
		local parent = node.Parent
		local nm = node.Name
		if parent == game then
			table.insert(parts, 1, string.format("game:GetService(%q)", node.ClassName))
			node = nil
			break
		end
		if string.match(nm, "^[%a_][%w_]*$") then
			table.insert(parts, 1, "." .. nm)
		else
			table.insert(parts, 1, string.format("[%q]", nm))
		end
		node = parent
	end
	local s = table.concat(parts)
	if string.sub(s, 1, 1) == "." then s = "game" .. s end
	return s
end

local function propLines(inst)
	local L = {}
	local function add(k, v) table.insert(L, "<b>" .. k .. ":</b> " .. UI.esc(tostring(v))) end
	local function try(k, fn)
		local ok, v = pcall(fn)
		if ok and v ~= nil then add(k, v) end
	end
	add("ชื่อ", inst.Name)
	add("ประเภท", inst.ClassName)
	try("ลูก", function() return #inst:GetChildren() end)
	if inst:IsA("BasePart") then
		try("ตำแหน่ง", function() local p = inst.Position return string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z) end)
		try("ขนาด", function() local s = inst.Size return string.format("%.1f, %.1f, %.1f", s.X, s.Y, s.Z) end)
		try("Anchored / CanCollide", function() return tostring(inst.Anchored) .. " / " .. tostring(inst.CanCollide) end)
		try("ความใส", function() return string.format("%.2f", inst.Transparency) end)
		try("วัสดุ", function() return inst.Material.Name end)
		try("สี", function() local c = inst.Color return string.format("%d, %d, %d", c.R * 255, c.G * 255, c.B * 255) end)
	elseif inst:IsA("Model") then
		try("PrimaryPart", function() return inst.PrimaryPart and inst.PrimaryPart.Name or "-" end)
		try("ตำแหน่ง (Pivot)", function() local p = inst:GetPivot().Position return string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z) end)
	end
	if inst:IsA("ValueBase") then try("Value", function() return inst.Value end) end
	if inst:IsA("ProximityPrompt") then
		try("ActionText", function() return inst.ActionText end)
		try("ObjectText", function() return inst.ObjectText end)
		try("HoldDuration", function() return inst.HoldDuration end)
		try("ระยะกด", function() return inst.MaxActivationDistance end)
		try("Enabled", function() return inst.Enabled end)
	end
	if inst:IsA("ClickDetector") then try("ระยะคลิก", function() return inst.MaxActivationDistance end) end
	if inst:IsA("Tool") then try("ToolTip", function() return inst.ToolTip end) end
	if inst:IsA("Humanoid") then
		try("เลือด", function() return string.format("%.0f / %.0f", inst.Health, inst.MaxHealth) end)
		try("WalkSpeed", function() return inst.WalkSpeed end)
	end
	if inst:IsA("Sound") then
		try("SoundId", function() return inst.SoundId end)
		try("กำลังเล่น", function() return inst.IsPlaying end)
	end
	if inst:IsA("LuaSourceContainer") then
		try("หมายเหตุ", function() return "สคริปต์ (ดูโค้ดไม่ได้จาก Explorer)" end)
	end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") then try("Text", function() return string.sub(inst.Text, 1, 80) end) end
	local attrs = {}
	pcall(function()
		for k, v in pairs(inst:GetAttributes()) do
			table.insert(attrs, k .. "=" .. tostring(v))
			if #attrs >= 6 then break end
		end
	end)
	if #attrs > 0 then add("Attributes", table.concat(attrs, ", ")) end
	table.insert(L, "<font color=\"#8FA0C0\">" .. UI.esc(UI.instPath(inst)) .. "</font>")
	return table.concat(L, "\n")
end

function UI.openExplorer(startAt)
	closeOld("Phumipad_Explorer")
	local w = UI.window("Phumipad_Explorer", "Explorer", "🗂", 360)
	local cur = startAt -- nil = รายการ Service หลัก
	local selected = nil
	local hl = nil
	local query = ""
	local cam = Workspace.CurrentCamera
	local maxH = cam and math.clamp(cam.ViewportSize.Y - 150, 240, 600) or 420
	local body = scrollBox(w.content, maxH)

	local pathLbl = addSectionLabel(body, "")
	UI.buttonPair(body, "⬆ ขึ้นไป", "ghost", function()
		if cur and cur.Parent and cur.Parent ~= game then
			cur = cur.Parent
		else
			cur = nil
		end
		selected = nil
		query = ""
		UI.refreshExplorer()
	end, "⟳ รีเฟรช", "ghost", function() UI.refreshExplorer() end)
	local searchBox = UI.filterRow(body, "ค้นหาในโฟลเดอร์นี้ (ทุกชั้น)", "", "พิมพ์ชื่อแล้วกดออกจากช่อง", function(v)
		query = string.lower(string.match(v, "^%s*(.-)%s*$") or "")
		UI.refreshExplorer()
	end)
	local _ = searchBox
	local list = scrollBox(body, 190)
	local props = Instance.new("TextLabel")
	props.Size = UDim2.new(1, 0, 0, 0)
	props.AutomaticSize = Enum.AutomaticSize.Y
	props.BackgroundTransparency = 1
	props.RichText = true
	props.TextWrapped = true
	props.TextXAlignment = Enum.TextXAlignment.Left
	props.TextYAlignment = Enum.TextYAlignment.Top
	props.Font = Enum.Font.GothamMedium
	props.TextSize = 11
	props.Text = "แตะรายการเพื่อดูข้อมูล • แตะ › เพื่อเปิดดูข้างใน"
	props.LayoutOrder = getOrder()
	props.Parent = body
	UI.bind(props, "TextColor3", "text")

	local function need()
		if selected and (selected.Parent or selected == Workspace) then return selected end
		sendNotification("Explorer", "เลือกรายการก่อน", Color3.fromRGB(255, 160, 0))
		return nil
	end
	UI.buttonPair(body, "คัดลอก Path (โค้ด)", "ghost", function()
		local s = need()
		if s then UI.copy(UI.instPath(s)) end
	end, "คัดลอกชื่อ", "ghost", function()
		local s = need()
		if s then UI.copy(s.Name) end
	end)
	UI.buttonPair(body, "ไฮไลต์ / ปิด", "ghost", function()
		if hl then pcall(function() hl:Destroy() end); hl = nil return end
		local s = need()
		if s and (s:IsA("BasePart") or s:IsA("Model")) then
			hl = Instance.new("Highlight")
			hl.Adornee = s
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.FillColor = UI.accent()
			hl.FillTransparency = 0.6
			safeParentGui(hl)
		elseif s then
			sendNotification("Explorer", "ไฮไลต์ได้เฉพาะ Part / Model", Color3.fromRGB(255, 160, 0))
		end
	end, "วาร์ปไปหา", "ghost", function()
		local s = need()
		local p = s and instPos(s)
		local root = UI.getRoot()
		if p and root then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = CFrame.new(p + Vector3.new(0, 4, 0))
		elseif s then
			sendNotification("Explorer", "รายการนี้ไม่มีตำแหน่งในโลก", Color3.fromRGB(255, 160, 0))
		end
	end)
	UI.buttonPair(body, "เปิดใน Inspector", "primary", function()
		local s = need()
		if s and UI.inspect then UI.inspect(s) end
	end, "ใช้ชื่อนี้ใน Auto Farm", "ghost", function()
		local s = need()
		if s then
			UI.copy(s.Name)
			sendNotification("Explorer", "คัดลอกชื่อแล้ว • วางในช่องชื่อวัตถุ/ปุ่มของขั้นตอน Auto Farm ได้เลย", UI.accent())
		end
	end)

	local function addRow(inst, order)
		local okN, n = pcall(function() return #inst:GetChildren() end)
		n = okN and n or 0
		local row = rowCard(list, "[" .. tagOf(inst) .. "]  " .. inst.Name, inst.ClassName .. (n > 0 and (" • " .. n .. " ชิ้นข้างใน") or ""), 44)
		row.LayoutOrder = order
		if selected == inst then
			local s = row:FindFirstChildOfClass("UIStroke")
			if s then s.Color = UI.accent(); s.Transparency = 0 end
		end
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -50, 1, 0)
		btn.BackgroundTransparency = 1
		btn.Text = ""
		btn.ZIndex = 4
		btn.Parent = row
		btn.MouseButton1Click:Connect(function()
			selected = inst
			props.Text = propLines(inst)
			UI.refreshExplorer(true)
		end)
		if n > 0 then
			miniBtn(row, "›", -42, 34, UI.accent(), function()
				cur = inst
				selected = inst
				query = ""
				props.Text = propLines(inst)
				UI.refreshExplorer()
			end)
		end
	end

	function UI.refreshExplorer(keepScroll)
		if not list.Parent then return end
		local pos = list.CanvasPosition
		UI.clearChildren(list)
		pathLbl.TextTruncate = Enum.TextTruncate.AtEnd
		pathLbl.Text = cur and ("📂 " .. UI.instPath(cur)) or "📂 game (Service หลัก)"
		local items = {}
		if not cur then
			for _, nm in ipairs(SERVICES) do
				local ok, sv = pcall(function() return game:GetService(nm) end)
				if ok and sv then table.insert(items, sv) end
			end
		elseif query ~= "" then
			local ok, desc = pcall(function() return cur:GetDescendants() end)
			for _, d in ipairs(ok and desc or {}) do
				if string.find(string.lower(d.Name), query, 1, true) then
					table.insert(items, d)
					if #items >= 200 then break end
				end
			end
		else
			local ok, ch = pcall(function() return cur:GetChildren() end)
			items = ok and ch or {}
			table.sort(items, function(a, b)
				if a.ClassName ~= b.ClassName then return a.ClassName < b.ClassName end
				return a.Name < b.Name
			end)
		end
		local shown = 0
		for i, inst in ipairs(items) do
			if i > 300 then
				UI.hintLabel(list, string.format("แสดง 300 จาก %d รายการ • ใช้ช่องค้นหาเพื่อหาเจาะจง", #items))
				break
			end
			addRow(inst, i)
			shown = shown + 1
		end
		if shown == 0 then UI.hintLabel(list, query ~= "" and "ไม่พบชื่อที่ค้นหา" or "ว่างเปล่า") end
		if keepScroll then list.CanvasPosition = pos end
	end

	UI.refreshExplorer()
	task.spawn(function()
		while w.gui.Parent do task.wait(0.5) end
		if hl then pcall(function() hl:Destroy() end) end
	end)
end
end

-- =========================================================================
-- ============ v3.14: PATHFINDING • FARM RECORDER • GAME PROFILES =========
-- =========================================================================
do
local H = UI.H
local flat, closeOld, deepcopy = H.flat, H.closeOld, H.deepcopy
local PathfindingService = game:GetService("PathfindingService")
local ProximityPromptService = game:GetService("ProximityPromptService")

-- =====================================================================
-- 1) PATHFINDING: เดินอ้อมสิ่งกีดขวางจริง
-- =====================================================================
UI._path = {token = 0}
UI.FARM_REC_TOGGLE = "อัดฟาร์ม (เล่นเองแล้วแปลงเป็นลูป)"
UI.TAP_WALK_TOGGLE = "แตะพื้นเพื่อเดินไป (หาทางเอง)"
function UI.clearPathDots()
	local P = UI._path
	if P.folder then pcall(function() P.folder:Destroy() end) end
	P.folder = nil
end
function UI.showPathDots(wps, fromIdx)
	UI.clearPathDots()
	if state.pathShow == false then return end
	local f = Instance.new("Folder")
	f.Name = "PhumipadPath"
	local n = 0
	for i = fromIdx or 1, #wps do
		n = n + 1
		if n > 90 then break end
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = (i == #wps) and Vector3.new(1.4, 1.4, 1.4) or Vector3.new(0.55, 0.55, 0.55)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = (wps[i].Action == Enum.PathWaypointAction.Jump) and Color3.fromRGB(255, 175, 25) or UI.accent()
		p.Transparency = 0.25
		p.Position = wps[i].Position + Vector3.new(0, 0.4, 0)
		p.Parent = f
	end
	f.Parent = Workspace
	UI._path.folder = f
end

-- เดินตรงแบบเดิม (ใช้เมื่อปิด Pathfinding หรือหาทางไม่ได้)
local function directWalk(pos, alive, maxT)
	local t0, stuck = os.clock(), 0
	while alive() and os.clock() - t0 < (maxT or 25) do
		local root, hum = UI.getRoot()
		if not root or not hum then return false end
		if (flat(root.Position) - flat(pos)).Magnitude < 3.5 then return true end
		hum:MoveTo(pos)
		if flat(root.AssemblyLinearVelocity).Magnitude < 0.8 then
			stuck = stuck + 0.2
			if stuck > 0.6 then hum.Jump = true end
			if stuck > 3 then return false end
		else
			stuck = 0
		end
		task.wait(0.2)
	end
	return false
end
UI.directWalk = directWalk

-- คืนค่า true เมื่อเดินถึง • alive() = ฟังก์ชันเช็คว่ายังให้เดินต่อไหม
function UI.pathWalkTo(pos, alive, opts)
	opts = opts or {}
	local P = UI._path
	P.token = P.token + 1
	local my = P.token
	local function ok() return scriptAlive and P.token == my and (not alive or alive()) end
	local root, hum = UI.getRoot()
	if not root or not hum or not pos then return false end
	P.walking = true
	P.target = pos
	local reached = false
	if state.pathfind == false then
		reached = directWalk(pos, ok, opts.maxT)
	else
		local tries = 0
		while ok() and tries < 4 and not reached do
			tries = tries + 1
			root, hum = UI.getRoot()
			if not root or not hum then break end
			if (flat(root.Position) - flat(pos)).Magnitude < 3.5 and math.abs(root.Position.Y - pos.Y) < 6 then
				reached = true
				break
			end
			local path = PathfindingService:CreatePath({
				AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = 4
			})
			local okC = pcall(function() path:ComputeAsync(root.Position, pos) end)
			if not okC or path.Status ~= Enum.PathStatus.Success then
				-- หาทางไม่ได้ (เช่น ปลายทางลอยกลางอากาศ) -> เดินตรงแทน
				reached = directWalk(pos, ok, 8)
				break
			end
			local wps = path:GetWaypoints()
			UI.showPathDots(wps, 1)
			local cur, blocked = 2, false
			local bConn = path.Blocked:Connect(function(idx) if idx >= cur then blocked = true end end)
			while ok() and cur <= #wps and not blocked do
				root, hum = UI.getRoot()
				if not root or not hum or hum.Health <= 0 then blocked = true break end
				local wp = wps[cur]
				if wp.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
				hum:MoveTo(wp.Position)
				local t0, lastD, still = os.clock(), math.huge, 0
				while ok() do
					root = UI.getRoot()
					if not root then break end
					local d = (flat(root.Position) - flat(wp.Position)).Magnitude
					if d < 2.2 and math.abs(root.Position.Y - wp.Position.Y) < 5.5 then break end
					if d < lastD - 0.15 then still = 0 else still = still + 0.1 end
					lastD = math.min(lastD, d)
					if still > 0.7 then hum.Jump = true end
					if still > 2.2 or os.clock() - t0 > 6 then blocked = true break end
					hum:MoveTo(wp.Position)
					task.wait(0.1)
				end
				cur = cur + 1
				if P.folder and #P.folder:GetChildren() > 0 then
					local first = P.folder:GetChildren()[1]
					if first and first ~= P.folder:GetChildren()[#P.folder:GetChildren()] then first:Destroy() end
				end
			end
			bConn:Disconnect()
			if ok() and not blocked and cur > #wps then reached = true end
		end
	end
	if P.token == my then
		P.walking = false
		UI.clearPathDots()
	end
	if not reached and opts.fallbackTp and ok() then
		root = UI.getRoot()
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
			reached = true
		end
	end
	return reached
end

function UI.stopPathWalk()
	UI._path.token = UI._path.token + 1
	UI._path.walking = false
	UI.clearPathDots()
	local _, hum = UI.getRoot()
	local root = UI.getRoot()
	if hum and root then pcall(function() hum:MoveTo(root.Position) end) end
end

-- แตะพื้นเพื่อเดินไป
UI._tapWalk = {}
function UI.applyTapWalk(on)
	local T = UI._tapWalk
	for _, c in ipairs(T.conns or {}) do pcall(function() c:Disconnect() end) end
	T.conns = nil
	if not on then UI.stopPathWalk() return end
	T.conns = UI.tapWatcher(function(res)
		local pos = res.Position
		task.spawn(function()
			local myTok = UI._path.token + 1
			local okWalk = UI.pathWalkTo(pos, function() return state.tapWalk end)
			if not okWalk and state.tapWalk and UI._path.token == myTok then
				sendNotification("เดินไปจุดที่แตะ", "หาทางไปไม่ได้ ลองแตะจุดอื่น", Color3.fromRGB(255, 160, 0))
			end
		end)
	end)
end

-- =====================================================================
-- 2) FARM RECORDER: เล่นเอง แล้วแปลงเป็นลูป Auto Farm
-- =====================================================================
UI._frec = {}
local GENERIC = {part = true, handle = true, attachment = true, model = true, meshpart = true, union = true, hitbox = true, prompt = true, proximityprompt = true, base = true, main = true, root = true}
local function promptName(pr)
	local parent = pr.Parent
	local nm = parent and parent.Name or ""
	if GENERIC[string.lower(nm)] or nm == "" then
		local m = pr:FindFirstAncestorOfClass("Model")
		if m and m.Parent ~= Workspace and not GENERIC[string.lower(m.Name)] then return m.Name end
		if pr.ObjectText ~= "" then return pr.ObjectText end
		if pr.ActionText ~= "" then return pr.ActionText end
	end
	return nm
end

function UI.frecCount()
	local R = UI._frec
	return R.steps and #R.steps or 0
end

local function frecAdd(R, step, atPos)
	local root = UI.getRoot()
	local moved = false
	if root and (not R.lastPos or (root.Position - R.lastPos).Magnitude > 10) then
		local p = root.Position
		table.insert(R.steps, {key = "goto_pos", x = math.floor(p.X * 10) / 10, y = math.floor(p.Y * 10) / 10, z = math.floor(p.Z * 10) / 10,
			mode = state.farmRecMode or "เดิน"})
		R.lastPos = p
		moved = true
	end
	local gap = os.clock() - (R.lastT or os.clock())
	if not moved and gap > 1.5 and #R.steps > 0 then
		table.insert(R.steps, {key = "wait", sec = math.min(math.floor(gap * 10 + 0.5) / 10, 60)})
	end
	local last = R.steps[#R.steps]
	if step.key == "interact" and last and last.key == "interact" and last.name == step.name then
		last.count = (last.count or 1) + 1
	elseif step.key == "click" and last and last.key == "click" and last.name == step.name then
		last.count = (last.count or 1) + 1
	elseif step.key == "use_tool" and last and last.key == "use_tool" then
		last.count = (last.count or 1) + 1
		last.interval = math.clamp(math.floor(((last.interval or 0.3) * 0.6 + math.min(gap, 3) * 0.4) * 100) / 100, 0.1, 3)
	elseif step.key == "equip" and last and last.key == "equip" and last.name == step.name then
		-- ถือชิ้นเดิมซ้ำ ไม่ต้องจด
	else
		if #R.steps >= 60 then
			if not R.fullWarned then
				R.fullWarned = true
				sendNotification("อัดฟาร์ม", "ครบ 60 ขั้นแล้ว (สูงสุดต่อ 1 ลูป) • กดหยุดอัดได้เลย", Color3.fromRGB(255, 160, 0))
			end
			return
		end
		table.insert(R.steps, step)
	end
	R.lastT = os.clock()
end

local function frecWatchTool(R, tool)
	if R.toolConns[tool] then return end
	R.toolConns[tool] = tool.Activated:Connect(function()
		if state.farmRecording then frecAdd(R, {key = "use_tool", count = 1, interval = 0.3}) end
	end)
end

function UI.startFarmRecord()
	local R = UI._frec
	UI.stopFarmRecord(true)
	R.steps, R.conns, R.toolConns, R.fullWarned = {}, {}, {}, false
	local root = UI.getRoot()
	R.lastPos, R.lastT = nil, os.clock()
	R.startPos = root and root.Position
	table.insert(R.conns, ProximityPromptService.PromptTriggered:Connect(function(pr, plr)
		if plr ~= player or not state.farmRecording then return end
		frecAdd(R, {key = "interact", name = promptName(pr), count = 1, range = 25})
	end))
	local function hookChar(char)
		if not char then return end
		table.insert(R.conns, char.ChildAdded:Connect(function(ch)
			if ch:IsA("Tool") and state.farmRecording then
				frecAdd(R, {key = "equip", name = ch.Name})
				frecWatchTool(R, ch)
			end
		end))
		for _, ch in ipairs(char:GetChildren()) do
			if ch:IsA("Tool") then frecWatchTool(R, ch) end
		end
	end
	hookChar(player.Character)
	table.insert(R.conns, player.CharacterAdded:Connect(hookChar))
	-- ClickDetector (ต่อเฉพาะตอนอัด จำกัดจำนวนกันเครื่องหน่วง)
	local hooked = 0
	local function hookCD(cd)
		if hooked >= 1500 or not cd:IsA("ClickDetector") then return end
		hooked = hooked + 1
		table.insert(R.conns, cd.MouseClick:Connect(function(plr)
			if plr == player and state.farmRecording and cd.Parent then
				frecAdd(R, {key = "click", name = cd.Parent.Name, count = 1, range = 32})
			end
		end))
	end
	for _, d in ipairs(Workspace:GetDescendants()) do hookCD(d) end
	table.insert(R.conns, Workspace.DescendantAdded:Connect(hookCD))
end

function UI.stopFarmRecord(silent)
	local R = UI._frec
	for _, c in ipairs(R.conns or {}) do pcall(function() c:Disconnect() end) end
	for _, c in pairs(R.toolConns or {}) do pcall(function() c:Disconnect() end) end
	R.conns, R.toolConns = {}, {}
	if silent then return end
	local steps = R.steps or {}
	R.steps = {}
	-- ตัดขั้นรอท้ายสุดที่ไม่มีประโยชน์
	while #steps > 0 and (steps[#steps].key == "wait" or steps[#steps].key == "goto_pos") do table.remove(steps) end
	-- ให้ลูปกลับไปจุดเริ่มต้นก่อนเริ่มรอบใหม่
	if #steps > 0 and R.startPos and steps[1].key ~= "goto_pos" then
		local p = R.startPos
		table.insert(steps, 1, {key = "goto_pos", x = math.floor(p.X * 10) / 10, y = math.floor(p.Y * 10) / 10, z = math.floor(p.Z * 10) / 10,
			mode = state.farmRecMode or "เดิน"})
	end
	local actions = 0
	for _, st in ipairs(steps) do
		if st.key ~= "goto_pos" and st.key ~= "wait" then actions = actions + 1 end
	end
	if actions == 0 then
		sendNotification("อัดฟาร์ม", "ไม่ได้จดอะไรเลย • ระหว่างอัดต้องกดปุ่มโต้ตอบ (E) คลิกวัตถุ หรือถือ/ใช้เครื่องมือ", Color3.fromRGB(255, 160, 0))
		return
	end
	if type(state.farmFlows) ~= "table" then state.farmFlows = {} end
	table.insert(state.farmFlows, {name = "อัดไว้ " .. os.date("%H:%M"), loops = 0, steps = steps})
	state.farmSelected = #state.farmFlows
	sendNotification("🎬 อัดฟาร์มเสร็จ", string.format("ได้ %d ขั้น • ตรวจ/แก้ในหน้าต่างที่เปิดขึ้น แล้วกดบันทึก", #steps), UI.accent())
	if UI.rebuildFarmList then pcall(UI.rebuildFarmList) end
	-- ตอนกดปิดหมด (Panic) ไม่เด้งหน้าต่างขึ้นมา
	if UI.openFarmEditor and not UI.muteNotif then pcall(UI.openFarmEditor, #state.farmFlows) end
end

-- =====================================================================
-- 3) GAME PROFILES: เริ่มอัตโนมัติเมื่อเข้าเกม + คลังเกม (นำเข้าข้ามเกม)
-- =====================================================================
function UI.runAutoStart()
	if not state.autoStartOn then return end
	task.spawn(function()
		task.wait(math.clamp(tonumber(state.autoStartDelay) or 8, 1, 120))
		if not scriptAlive or not state.autoStartOn then return end
		while scriptAlive and state.ssActive do task.wait(1) end -- v3.16: รอ Server Sniper หาเซิร์ฟเสร็จก่อน
		if not scriptAlive then return end
		local t0 = os.clock()
		while scriptAlive and os.clock() - t0 < 30 do
			local root, hum = UI.getRoot()
			if root and hum and hum.Health > 0 then break end
			task.wait(0.5)
		end
		local did = {}
		local pname = tostring(state.autoStartPreset or "")
		if pname ~= "" then
			local p = UI.findPreset and UI.findPreset(pname)
			if p then
				pcall(UI.applyPreset, p, true, true)
				table.insert(did, "ชุดเมนู \"" .. p.name .. "\"")
			else
				sendNotification("เริ่มอัตโนมัติ", "ไม่พบชุดเมนู \"" .. pname .. "\"", Color3.fromRGB(255, 160, 0))
			end
		end
		local fname = tostring(state.autoStartFarm or "")
		if fname ~= "" then
			local idx = nil
			for i, f in ipairs(type(state.farmFlows) == "table" and state.farmFlows or {}) do
				if f.name == fname then idx = i break end
			end
			if idx then
				state.farmSelected = idx
				if UI.rebuildFarmList then pcall(UI.rebuildFarmList) end
				local e = UI.findEntry(UI.FARM_TOGGLE)
				if e and not e.on then pcall(e.activate) end
				table.insert(did, "ลูป \"" .. fname .. "\"")
			else
				sendNotification("เริ่มอัตโนมัติ", "ไม่พบลูปฟาร์ม \"" .. fname .. "\"", Color3.fromRGB(255, 160, 0))
			end
		end
		if #did > 0 then
			sendNotification("🎮 เริ่มอัตโนมัติแล้ว", table.concat(did, " + "), UI.accent())
		end
	end)
end

-- จำชื่อเกม + เวลาเล่นล่าสุด (ไว้แสดงในคลังเกมของเกมอื่น)
task.spawn(function()
	state.lastPlayed = os.time()
	local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
	if ok and type(info) == "table" and type(info.Name) == "string" then state.placeName = info.Name end
	while scriptAlive do
		task.wait(60)
		state.lastPlayed = os.time()
	end
end)

local function readOtherConfigs()
	local list = {}
	if not canFileIO or type(listfiles) ~= "function" then return list, "executor ไม่รองรับ listfiles" end
	local okL, files = pcall(listfiles, CONFIG_FOLDER)
	if not okL or type(files) ~= "table" then return list, "อ่านโฟลเดอร์ไม่ได้" end
	for _, path in ipairs(files) do
		local id = string.match(tostring(path), "config_(%d+)%.json$")
		if id and tonumber(id) ~= game.PlaceId then
			local okR, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
			if okR and type(data) == "table" then
				local v = type(data.values) == "table" and data.values or {}
				local wpN = 0
				for _, wp in ipairs(type(data.waypoints) == "table" and data.waypoints or {}) do
					if type(wp) == "table" and type(wp.cf) == "table" then wpN = wpN + 1 end
				end
				table.insert(list, {
					id = tonumber(id), path = path, data = data, values = v,
					name = (type(v.placeName) == "string" and v.placeName ~= "") and v.placeName or ("Place " .. id),
					last = tonumber(v.lastPlayed) or 0,
					nWp = wpN,
					nFarm = type(v.farmFlows) == "table" and #v.farmFlows or 0,
					nPreset = type(v.presets) == "table" and #v.presets or 0,
					nRule = type(v.rules) == "table" and #v.rules or 0
				})
			end
		end
	end
	table.sort(list, function(a, b) return a.last > b.last end)
	return list
end

local function cfFromEntry(entry)
	if type(entry) ~= "table" or type(entry.cf) ~= "table" or #entry.cf ~= 12 then return nil end
	local ok, cf = pcall(function() return CFrame.new((table.unpack or unpack)(entry.cf)) end)
	return ok and cf or nil
end

local function importFrom(src, what)
	local v, data = src.values, src.data
	local n = 0
	if what == "farm" then
		if type(state.farmFlows) ~= "table" then state.farmFlows = {} end
		local wps = type(data.waypoints) == "table" and data.waypoints or {}
		for _, f in ipairs(type(v.farmFlows) == "table" and v.farmFlows or {}) do
			local nf = deepcopy(f)
			nf.name = tostring(nf.name or "ลูป") .. " (จาก " .. src.name .. ")"
			-- จุดวาร์ปของอีกเกมใช้เลขช่องไม่ตรงกัน -> แปลงเป็น "ไปตำแหน่ง" ด้วยพิกัดจริง
			for _, st in ipairs(nf.steps or {}) do
				if st.key == "goto_wp" then
					local cf = cfFromEntry(wps[tonumber(st.wp) or -1])
					if cf then
						st.key, st.x, st.y, st.z = "goto_pos", cf.Position.X, cf.Position.Y, cf.Position.Z
						st.wp, st.wpName = nil, nil
					end
				end
			end
			table.insert(state.farmFlows, nf)
			n = n + 1
		end
		if UI.rebuildFarmList then pcall(UI.rebuildFarmList) end
	elseif what == "wp" then
		for _, entry in ipairs(type(data.waypoints) == "table" and data.waypoints or {}) do
			local cf = cfFromEntry(entry)
			if cf and UI.addWaypoint then
				UI.addWaypoint(tostring(entry.name or "Spot"), cf)
				n = n + 1
			end
		end
	elseif what == "preset" then
		if type(state.presets) ~= "table" then state.presets = {} end
		local have = {}
		for _, p in ipairs(state.presets) do have[string.lower(tostring(p.name))] = true end
		for _, p in ipairs(type(v.presets) == "table" and v.presets or {}) do
			if type(p) == "table" and not have[string.lower(tostring(p.name))] then
				table.insert(state.presets, deepcopy(p))
				n = n + 1
			end
		end
		if UI.rebuildPresetList then pcall(UI.rebuildPresetList) end
	elseif what == "rule" then
		if type(state.rules) ~= "table" then state.rules = {} end
		for _, r in ipairs(type(v.rules) == "table" and v.rules or {}) do
			if #state.rules >= 20 then break end
			table.insert(state.rules, deepcopy(r))
			n = n + 1
		end
		if UI.rebuildRuleSummary then pcall(UI.rebuildRuleSummary) end
	end
	return n
end

function UI.openGameLibrary()
	closeOld("Phumipad_GameLibrary")
	local w = UI.window("Phumipad_GameLibrary", "คลังเกม (นำเข้าข้ามเกม)", "📚", 350)
	local list, err = readOtherConfigs()
	local selected = nil
	local info = addSectionLabel(w.content, "")
	info.TextWrapped = true
	info.AutomaticSize = Enum.AutomaticSize.Y
	local sc = Instance.new("ScrollingFrame")
	local cam = Workspace.CurrentCamera
	sc.Size = UDim2.new(1, 0, 0, cam and math.clamp(cam.ViewportSize.Y - 420, 120, 300) or 200)
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.ScrollBarThickness = 3
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.CanvasSize = UDim2.new(0, 0, 0, 0)
	sc.LayoutOrder = getOrder()
	sc.Parent = w.content
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, 6)
	ll.Parent = sc
	local rows = {}
	local function paintRows()
		for src, st in pairs(rows) do
			st.Color = (src == selected) and UI.accent() or UI.color("stroke")
			st.Transparency = (src == selected) and 0 or 0.35
		end
		if selected then
			info.Text = string.format("เลือก: %s • จุดวาร์ป %d • ลูปฟาร์ม %d • ชุดเมนู %d • กฎ %d", selected.name, selected.nWp, selected.nFarm, selected.nPreset, selected.nRule)
		else
			info.Text = (#list == 0) and (err and ("⚠ " .. err) or "ยังไม่มีข้อมูลของเกมอื่น • เข้าเกมอื่นแล้วรันสคริปต์ จะมีรายการขึ้นที่นี่") or "แตะเกมที่ต้องการนำเข้า แล้วเลือกสิ่งที่จะนำเข้าด้านล่าง"
		end
	end
	for i, src in ipairs(list) do
		local row, stroke = UI.card(sc, 46)
		row.LayoutOrder = i
		row:SetAttribute("PPNoCompact", true)
		rows[src] = stroke
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, -16, 0, 20)
		t.Position = UDim2.new(0, 10, 0, 4)
		t.BackgroundTransparency = 1
		t.Text = src.name
		t.Font = Enum.Font.GothamBold
		t.TextSize = 12.5
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextTruncate = Enum.TextTruncate.AtEnd
		t.Parent = row
		UI.bind(t, "TextColor3", "text")
		local s = Instance.new("TextLabel")
		s.Size = UDim2.new(1, -16, 0, 16)
		s.Position = UDim2.new(0, 10, 0, 24)
		s.BackgroundTransparency = 1
		s.Text = string.format("📍%d  🏭%d  🧩%d  ⚡%d  •  %s", src.nWp, src.nFarm, src.nPreset, src.nRule,
			src.last > 0 and ("เล่นล่าสุด " .. os.date("%d/%m %H:%M", src.last)) or ("PlaceId " .. src.id))
		s.Font = Enum.Font.GothamMedium
		s.TextSize = 10.5
		s.TextXAlignment = Enum.TextXAlignment.Left
		s.TextTruncate = Enum.TextTruncate.AtEnd
		s.Parent = row
		UI.bind(s, "TextColor3", "sub")
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, 0, 1, 0)
		b.BackgroundTransparency = 1
		b.Text = ""
		b.ZIndex = 4
		b.Parent = row
		b.MouseButton1Click:Connect(function()
			selected = src
			paintRows()
		end)
	end
	local function doImport(what, label)
		if not selected then
			sendNotification("คลังเกม", "แตะเลือกเกมก่อน", Color3.fromRGB(255, 160, 0))
			return
		end
		local n = importFrom(selected, what)
		sendNotification("📚 นำเข้าแล้ว", string.format("%s %d รายการ จาก %s", label, n, selected.name), n > 0 and UI.accent() or Color3.fromRGB(255, 160, 0))
	end
	UI.buttonPair(w.content, "นำเข้าลูปฟาร์ม", "primary", function() doImport("farm", "ลูปฟาร์ม") end,
		"นำเข้าจุดวาร์ป", "ghost", function() doImport("wp", "จุดวาร์ป") end)
	UI.buttonPair(w.content, "นำเข้าชุดเมนู", "ghost", function() doImport("preset", "ชุดเมนู") end,
		"นำเข้ากฎ", "ghost", function() doImport("rule", "กฎ") end)
	local delArm = 0
	local delBtn, setDel
	delBtn, setDel = UI.button(w.content, "🗑  ลบข้อมูลของเกมที่เลือก", "ghost", function()
		if not selected then
			sendNotification("คลังเกม", "แตะเลือกเกมก่อน", Color3.fromRGB(255, 160, 0))
			return
		end
		if os.clock() - delArm > 2.5 then
			delArm = os.clock()
			setDel("danger", "แตะอีกครั้งเพื่อลบ " .. selected.name)
			task.delay(2.5, function() if delBtn.Parent then setDel("ghost", "🗑  ลบข้อมูลของเกมที่เลือก") end end)
			return
		end
		if type(delfile) == "function" and pcall(delfile, selected.path) then
			sendNotification("คลังเกม", "ลบข้อมูลของ " .. selected.name .. " แล้ว", UI.accent())
			w.close()
			UI.openGameLibrary()
		else
			sendNotification("คลังเกม", "ลบไม่ได้ (executor ไม่รองรับ delfile)", Color3.fromRGB(255, 80, 80))
		end
	end)
	UI.hintLabel(w.content, "นำเข้า = เพิ่มต่อท้ายของเดิม ไม่ลบของเกมนี้ • ลูปฟาร์มที่ใช้จุดวาร์ปของเกมนั้น จะแปลงเป็น 'ไปตำแหน่ง' ด้วยพิกัดจริงให้อัตโนมัติ")
	paintRows()
end
end

-- =========================================================================
-- ============ v3.15: SMART FARM • HEATMAP • DISCORD • HUD BUILDER ========
-- =========================================================================
do
local H = UI.H
local closeOld, instPos, inCharacter, scrollBox = H.closeOld, H.instPos, H.inCharacter, H.scrollBox
local function fmtTime(sec)
	sec = math.max(0, math.floor(sec))
	local h, m, s = math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60
	if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
	return string.format("%02d:%02d", m, s)
end
local function fmtNum(n)
	if not n then return "—" end
	return (n < 0 and "-" or "") .. formatStatDiff(math.abs(n))
end
local function signed(n)
	if not n then return "—" end
	return (n >= 0 and "+" or "-") .. formatStatDiff(math.abs(n))
end
local function readPingMs()
	local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	if ok and type(v) == "number" and v > 0 then return math.floor(v) end
	ok, v = pcall(function() return player:GetNetworkPing() * 2000 end)
	if ok and type(v) == "number" then return math.floor(v) end
	return nil
end
UI.sessionStart = UI.sessionStart or os.clock()

-- FPS กลาง (นับเฉพาะตอนมีคนใช้)
UI._fpsMeter = {users = 0, fps = 0}
function UI.fpsMeter(on)
	local F = UI._fpsMeter
	F.users = math.max(0, F.users + (on and 1 or -1))
	if F.users > 0 and not F.conn then
		local frames, t0 = 0, os.clock()
		F.conn = RunService.RenderStepped:Connect(function()
			frames = frames + 1
			local now = os.clock()
			if now - t0 >= 1 then
				F.fps = math.floor(frames / (now - t0) + 0.5)
				frames, t0 = 0, now
			end
		end)
	elseif F.users == 0 and F.conn then
		F.conn:Disconnect()
		F.conn = nil
	end
end

-- =====================================================================
-- ตัวจับ "เงินขึ้น" กลาง (ใช้ร่วม Heatmap / ฟาร์มอัจฉริยะ / Discord)
-- =====================================================================
function UI.mainStatValue()
	local E = UI.earn
	local src = E and E.mainSource and E.mainSource()
	if not src or not src.obj or not src.obj.Parent then return nil, nil end
	return parseStatNumber(src.obj.Value), src.name
end
UI._gain = {listeners = {}}
task.spawn(function()
	local G = UI._gain
	while scriptAlive do
		task.wait(0.5)
		local v, name = UI.mainStatValue()
		if v then
			if G.last ~= nil and G.name == name and v ~= G.last then
				local d = v - G.last
				for _, fn in pairs(G.listeners) do pcall(fn, d, name) end
			end
			G.last, G.name = v, name
		end
	end
end)

-- =====================================================================
-- 2) HEATMAP รายได้
-- =====================================================================
UI._heat = {index = {}}
local function cellSize() return math.clamp(tonumber(state.heatCell) or 12, 4, 60) end
local function heatKey(x, z)
	local c = cellSize()
	return math.floor(x / c) .. "," .. math.floor(z / c)
end
function UI.heatRebuildIndex()
	local H = UI._heat
	H.index = {}
	if type(state.heatData) ~= "table" then state.heatData = {} end
	for _, c in ipairs(state.heatData) do
		c.k = c.k or heatKey(c.x, c.z)
		H.index[c.k] = c
	end
end
function UI.heatAdd(pos, gain)
	local H = UI._heat
	if not H.built then H.built = true; UI.heatRebuildIndex() end
	if type(state.heatData) ~= "table" then state.heatData = {} end
	local k = heatKey(pos.X, pos.Z)
	local c = H.index[k]
	if not c then
		if #state.heatData >= 400 then
			table.sort(state.heatData, function(a, b) return (a.g or 0) > (b.g or 0) end)
			local rm = table.remove(state.heatData)
			if rm then H.index[rm.k or ""] = nil end
		end
		c = {x = pos.X, y = pos.Y, z = pos.Z, g = 0, n = 0, k = k}
		table.insert(state.heatData, c)
		H.index[k] = c
	end
	c.n = c.n + 1
	c.g = c.g + gain
	c.x = math.floor((c.x + (pos.X - c.x) / c.n) * 10) / 10
	c.y = math.floor((c.y + (pos.Y - c.y) / c.n) * 10) / 10
	c.z = math.floor((c.z + (pos.Z - c.z) / c.n) * 10) / 10
	H.dirty = true
end
function UI.heatTop(n)
	local list = {}
	for _, c in ipairs(type(state.heatData) == "table" and state.heatData or {}) do
		if (c.g or 0) > 0 then table.insert(list, c) end
	end
	table.sort(list, function(a, b) return a.g > b.g end)
	local out = {}
	for i = 1, math.min(n or #list, #list) do out[i] = list[i] end
	return out
end
local function heatColor(r)
	r = math.clamp(r, 0, 1)
	if r < 0.5 then
		return Color3.fromRGB(0, 230, 120):Lerp(Color3.fromRGB(255, 215, 0), r * 2)
	end
	return Color3.fromRGB(255, 215, 0):Lerp(Color3.fromRGB(255, 50, 60), (r - 0.5) * 2)
end
UI._gain.listeners.heat = function(d)
	if not state.heatRecord or d <= 0 then return end
	local root = UI.getRoot()
	if root then UI.heatAdd(root.Position, d) end
end

function UI.drawHeat()
	local H = UI._heat
	if H.folder then pcall(function() H.folder:Destroy() end) end
	H.folder = nil
	if not state.heatShow then return end
	local top = UI.heatTop(40)
	if #top == 0 then return end
	local maxG = top[1].g
	local f = Instance.new("Folder")
	f.Name = "PhumipadHeat"
	local size = cellSize() * 0.85
	for i, c in ipairs(top) do
		local r = maxG > 0 and (c.g / maxG) or 0
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(0.25, size, size)
		p.CFrame = CFrame.new(c.x, c.y - 2.8, c.z) * CFrame.Angles(0, 0, math.rad(90))
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = heatColor(r)
		p.Transparency = 0.75 - r * 0.35
		p.Parent = f
		if i <= 5 then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.new(0, 120, 0, 26)
			bb.StudsOffset = Vector3.new(0, 3, 0)
			bb.AlwaysOnTop = true
			bb.MaxDistance = 600
			bb.Parent = p
			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(1, 0, 1, 0)
			t.BackgroundTransparency = 1
			t.Text = string.format("🔥 #%d  %s", i, signed(c.g))
			t.Font = Enum.Font.GothamBlack
			t.TextSize = 13
			t.TextColor3 = heatColor(r)
			t.TextStrokeTransparency = 0.3
			t.Parent = bb
		end
	end
	f.Parent = Workspace
	H.folder = f
end
function UI.applyHeatShow(on)
	local H = UI._heat
	H.token = (H.token or 0) + 1
	local my = H.token
	UI.drawHeat()
	if not on then return end
	task.spawn(function()
		while scriptAlive and H.token == my and state.heatShow do
			task.wait(4)
			if H.dirty then
				H.dirty = false
				UI.drawHeat()
			end
		end
	end)
end
-- จุดบน Mini map
function UI.mmExtraMarks()
	if not state.heatMinimap then return nil end
	local top = UI.heatTop(25)
	local maxG = top[1] and top[1].g or 1
	local out = {}
	for _, c in ipairs(top) do
		table.insert(out, {pos = Vector3.new(c.x, c.y, c.z), color = heatColor(c.g / maxG)})
	end
	return out
end
function UI.heatSummary()
	local top = UI.heatTop(nil)
	if #top == 0 then return "ยังไม่มีข้อมูล • เปิด 'จด Heatmap' แล้วฟาร์มตามปกติ" end
	local total = 0
	for _, c in ipairs(top) do total = total + c.g end
	return string.format("%d จุดที่มีรายได้ • รวม %s • จุดร้อนสุด %s (%d ครั้ง)", #top, signed(total), signed(top[1].g), top[1].n)
end
function UI.heatMakeRoute(n)
	local top = UI.heatTop(n or 5)
	if #top == 0 then
		sendNotification("Heatmap", "ยังไม่มีจุดร้อน", Color3.fromRGB(255, 160, 0))
		return
	end
	for i, c in ipairs(top) do
		if UI.addWaypoint then UI.addWaypoint(string.format("🔥%d %s", i, signed(c.g)), CFrame.new(c.x, c.y, c.z)) end
	end
	sendNotification("🔥 สร้างจุดวาร์ปแล้ว", #top .. " จุดร้อนสุดเพิ่มในแท็บ Point แล้ว • เปิด Run Route ได้เลย", UI.accent())
end
function UI.heatMakeFarm(n)
	local top = UI.heatTop(n or 5)
	if #top == 0 then
		sendNotification("Heatmap", "ยังไม่มีจุดร้อน", Color3.fromRGB(255, 160, 0))
		return
	end
	local steps = {}
	for _, c in ipairs(top) do
		table.insert(steps, {key = "goto_pos", x = c.x, y = c.y, z = c.z, mode = "เดิน"})
		table.insert(steps, {key = "interact", name = "", count = 1, range = 20})
		table.insert(steps, {key = "wait", sec = math.clamp(tonumber(state.routeDelay) or 3, 1, 30)})
	end
	if type(state.farmFlows) ~= "table" then state.farmFlows = {} end
	table.insert(state.farmFlows, {name = "จุดร้อน " .. os.date("%H:%M"), loops = 0, steps = steps})
	state.farmSelected = #state.farmFlows
	if UI.rebuildFarmList then pcall(UI.rebuildFarmList) end
	if UI.openFarmEditor then pcall(UI.openFarmEditor, #state.farmFlows) end
end

-- =====================================================================
-- 1) ฟาร์มอัจฉริยะ (Auto Discover)
-- =====================================================================
UI._disc = {groups = {}, token = 0}
local RISKY = {"buy", "ซื้อ", "purchase", "teleport", "travel", "portal", "วาร์ป", "leave", "exit", "ออกจาก", "rebirth",
	"reset", "รีเซ็ต", "delete", "ลบ", "join", "queue", "เข้าร่วม", "robux", "gamepass", "trade", "เทรด", "gift", "donate",
	"upgrade", "อัปเกรด", "อัพเกรด", "unlock", "ปลดล็อก", "spin", "สุ่ม", "hatch", "craft", "lobby", "server"}
local GENERIC = {part = true, handle = true, attachment = true, model = true, meshpart = true, union = true, hitbox = true,
	prompt = true, proximityprompt = true, base = true, main = true, root = true, primarypart = true}
local function isRisky(text)
	text = string.lower(text)
	for _, w in ipairs(RISKY) do
		if string.find(text, w, 1, true) then return true end
	end
	return false
end
local function promptObjName(pr)
	local parent = pr.Parent
	local nm = parent and parent.Name or ""
	if GENERIC[string.lower(nm)] or nm == "" then
		local m = pr:FindFirstAncestorOfClass("Model")
		if m and m.Parent ~= Workspace and not GENERIC[string.lower(m.Name)] then return m.Name end
	end
	return nm
end

function UI.discScan(onDone)
	local D = UI._disc
	D.token = D.token + 1
	local my = D.token
	D.scanning = true
	task.spawn(function()
		local root = UI.getRoot()
		local map, list = {}, {}
		local all = Workspace:GetDescendants()
		for i, d in ipairs(all) do
			if D.token ~= my then return end
			local kind, name, text, pos = nil, nil, "", nil
			if d:IsA("ProximityPrompt") then
				if d.Enabled and d.Parent and not inCharacter(d) then
					kind, name = "P", promptObjName(d)
					text = d.ActionText .. " " .. d.ObjectText
					pos = instPos(d.Parent)
				end
			elseif d:IsA("ClickDetector") then
				if d.Parent and not inCharacter(d) then
					kind, name, pos = "C", d.Parent.Name, instPos(d.Parent)
				end
			elseif d:IsA("Tool") then
				local h = d:FindFirstChild("Handle") or d:FindFirstChildWhichIsA("BasePart")
				if h and not inCharacter(d) then kind, name, pos = "T", d.Name, h.Position end
			end
			if kind and name and name ~= "" and pos then
				local key = kind .. "|" .. name
				local g = map[key]
				if not g then
					g = {key = key, kind = kind, name = name, text = text, count = 0, nearest = math.huge, insts = {}}
					map[key] = g
					table.insert(list, g)
				end
				g.count = g.count + 1
				if #g.insts < 40 then table.insert(g.insts, d) end
				if root then g.nearest = math.min(g.nearest, (pos - root.Position).Magnitude) end
			end
			if i % 4000 == 0 then task.wait() end
		end
		table.sort(list, function(a, b) return a.count > b.count end)
		while #list > 60 do table.remove(list) end
		for _, g in ipairs(list) do
			g.risky = isRisky(g.name .. " " .. g.text)
			g.include = not g.risky
		end
		D.groups = list
		D.scanning = false
		if onDone then pcall(onDone) end
	end)
end

local function groupTarget(g)
	local root = UI.getRoot()
	if not root then return nil end
	local best, bestD = nil, math.huge
	for _, inst in ipairs(g.insts) do
		if inst.Parent and inst:IsDescendantOf(Workspace) then
			local p
			if g.kind == "T" then
				local h = inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart")
				p = h and h.Position
			else
				p = instPos(inst.Parent)
			end
			if p then
				local d = (p - root.Position).Magnitude
				if d < bestD then best, bestD = {inst = inst, pos = p}, d end
			end
		end
	end
	return best
end

local function fireGroup(g, inst, root)
	if g.kind == "P" then
		if UI.firePrompt then UI.firePrompt(inst) end
	elseif g.kind == "C" then
		if type(fireclickdetector) == "function" then pcall(fireclickdetector, inst) end
	elseif g.kind == "T" then
		local h = inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart")
		if h and type(firetouchinterest) == "function" then
			pcall(function()
				firetouchinterest(h, root, 0)
				firetouchinterest(h, root, 1)
			end)
		end
	end
end

function UI.discTest(onProgress)
	local D = UI._disc
	if D.testing then return end
	if state.farmOn or state.routeRunning or state.macroPlaying then
		sendNotification("ฟาร์มอัจฉริยะ", "ปิด Auto Farm / Route / Macro ก่อนทดสอบ", Color3.fromRGB(255, 160, 0))
		return
	end
	if not UI.mainStatValue() then
		sendNotification("ฟาร์มอัจฉริยะ", "เกมนี้ไม่มีค่าเงิน/stat ให้วัด (ดูในแท็บ Earn) • ยังสแกนได้แต่วัดผลไม่ได้", Color3.fromRGB(255, 80, 80))
		return
	end
	local root = UI.getRoot()
	if not root then return end
	local cand = {}
	for _, g in ipairs(D.groups) do
		if g.include and #cand < 15 then table.insert(cand, g) end
	end
	if #cand == 0 then
		sendNotification("ฟาร์มอัจฉริยะ", "ไม่มีรายการให้ทดสอบ • กดสแกนก่อน หรือแตะรายการเพื่อเลือก", Color3.fromRGB(255, 160, 0))
		return
	end
	D.testing = true
	D.token = D.token + 1
	local my = D.token
	local function alive() return scriptAlive and D.testing and D.token == my end
	local startCF = root.CFrame
	task.spawn(function()
		for gi, g in ipairs(cand) do
			if not alive() then break end
			D.progress = string.format("ทดสอบ %d/%d: %s", gi, #cand, g.name)
			if onProgress then pcall(onProgress) end
			g.gain, g.time, g.tries, g.bad = 0, 0, 0, false
			for _ = 1, 2 do
				if not alive() then break end
				local tg = groupTarget(g)
				root = UI.getRoot()
				if not tg or not root then break end
				local tStart = os.clock()
				if UI._undo then UI._undo.skipUntil = os.clock() + 3 end
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.new(tg.pos + Vector3.new(0, 3, 2))
				task.wait(0.5)
				local before = UI.mainStatValue() or 0
				fireGroup(g, tg.inst, root)
				local t0, changedAt = os.clock(), nil
				while alive() and os.clock() - t0 < 3 do
					local v = UI.mainStatValue()
					if v and v ~= before and not changedAt then changedAt = os.clock() end
					if changedAt and os.clock() - changedAt > 0.6 then break end
					task.wait(0.2)
				end
				local d = (UI.mainStatValue() or before) - before
				g.gain = g.gain + d
				g.time = g.time + (os.clock() - tStart) + 1
				g.tries = g.tries + 1
				if d < 0 then g.bad = true break end
			end
			g.tested = true
			g.rate = (g.time > 0) and (g.gain / g.time) or 0
			if onProgress then pcall(onProgress) end
		end
		root = UI.getRoot()
		if root then
			if UI._undo then UI._undo.skipUntil = os.clock() + 3 end
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = startCF
		end
		local good = 0
		for _, g in ipairs(cand) do if g.tested and (g.gain or 0) > 0 then good = good + 1 end end
		D.testing = false
		D.progress = string.format("ทดสอบเสร็จ • ทำเงินได้ %d จาก %d รายการ", good, #cand)
		sendNotification("🧠 ฟาร์มอัจฉริยะ", D.progress, UI.accent())
		if onProgress then pcall(onProgress) end
	end)
end

function UI.discBuildLoop()
	local D = UI._disc
	local best = {}
	for _, g in ipairs(D.groups) do
		if g.tested and (g.gain or 0) > 0 and not g.bad then table.insert(best, g) end
	end
	table.sort(best, function(a, b) return (a.rate or 0) > (b.rate or 0) end)
	if #best == 0 then
		sendNotification("ฟาร์มอัจฉริยะ", "ยังไม่มีรายการที่ทำเงินได้ • กดทดสอบก่อน", Color3.fromRGB(255, 160, 0))
		return
	end
	local steps = {}
	local mode = state.discMode or "วาร์ป"
	for i = 1, math.min(3, #best) do
		local g = best[i]
		if g.kind == "T" then
			table.insert(steps, {key = "collect", name = g.name, range = 60, sec = 3})
		else
			table.insert(steps, {key = "goto_obj", name = g.name, mode = mode})
			if g.kind == "P" then
				table.insert(steps, {key = "interact", name = g.name, count = 1, range = 20})
			else
				table.insert(steps, {key = "click", name = g.name, count = 1, range = 32})
			end
			table.insert(steps, {key = "wait", sec = 1})
		end
	end
	if type(state.farmFlows) ~= "table" then state.farmFlows = {} end
	table.insert(state.farmFlows, {name = "ฟาร์มอัจฉริยะ " .. os.date("%H:%M"), loops = 0, steps = steps})
	state.farmSelected = #state.farmFlows
	sendNotification("🧠 สร้างลูปแล้ว", string.format("ใช้ %d อย่างที่ทำเงินดีสุด • ตรวจแล้วกดบันทึก", math.min(3, #best)), UI.accent())
	if UI.rebuildFarmList then pcall(UI.rebuildFarmList) end
	if UI.openFarmEditor then pcall(UI.openFarmEditor, #state.farmFlows) end
end

function UI.openDiscover()
	closeOld("Phumipad_Discover")
	local D = UI._disc
	local w = UI.window("Phumipad_Discover", "ฟาร์มอัจฉริยะ", "🧠", 350)
	local status = addSectionLabel(w.content, "")
	status.TextWrapped = true
	status.AutomaticSize = Enum.AutomaticSize.Y
	local refresh
	UI.buttonPair(w.content, "🔍 สแกนแมพ", "primary", function()
		if D.testing then return end
		status.Text = "กำลังสแกน..."
		UI.discScan(function() if refresh then refresh() end end)
	end, "🧪 ทดสอบหาเงิน", "ghost", function()
		if D.testing then
			D.testing = false
			D.progress = "หยุดทดสอบแล้ว"
			if refresh then refresh() end
			return
		end
		UI.discTest(function() if refresh then refresh() end end)
		if refresh then refresh() end
	end)
	local modeLbl = addSectionLabel(w.content, "ลูปที่สร้าง ให้ไปแต่ละที่แบบ: " .. tostring(state.discMode or "วาร์ป"))
	addPresetChips(w.content, {"วาร์ป", "เดิน"}, function(v)
		state.discMode = v
		modeLbl.Text = "ลูปที่สร้าง ให้ไปแต่ละที่แบบ: " .. v
	end)
	local cam = Workspace.CurrentCamera
	local list = scrollBox(w.content, cam and math.clamp(cam.ViewportSize.Y - 430, 120, 320) or 220)
	UI.button(w.content, "🏭  สร้างลูปจากผลที่ดีที่สุด", "primary", function() UI.discBuildLoop() end)
	UI.hintLabel(w.content, "แตะรายการเพื่อเลือก/ไม่เลือกทดสอบ • ⚠ = ชื่อเสี่ยง (ซื้อ/วาร์ป/รีเซ็ต ฯลฯ) ไม่ทดสอบให้ถ้าไม่เลือกเอง • ระหว่างทดสอบตัวละครจะวาร์ปไปลองกดทีละอย่าง แล้วกลับจุดเดิม • ถ้าเกมมีรายได้อัตโนมัติ ผลอาจคลาดเคลื่อน")

	refresh = function()
		if not list.Parent then return end
		local pos = list.CanvasPosition
		UI.clearChildren(list)
		if D.scanning then
			status.Text = "กำลังสแกน..."
		elseif D.testing then
			status.Text = "🧪 " .. tostring(D.progress or "") .. "  (กด 'ทดสอบหาเงิน' อีกครั้งเพื่อหยุด)"
		elseif #D.groups == 0 then
			status.Text = "กด 'สแกนแมพ' เพื่อหาสิ่งที่กดได้ทั้งหมดในแมพ"
		else
			status.Text = (D.progress and (D.progress .. " • ") or "") .. string.format("พบ %d กลุ่ม", #D.groups)
		end
		local icon = {P = "🤝", C = "🖱", T = "🧲"}
		for i, g in ipairs(D.groups) do
			local row, stroke = UI.card(list, 46)
			row.LayoutOrder = i
			row:SetAttribute("PPNoCompact", true)
			if g.include then stroke.Color = UI.accent(); stroke.Transparency = 0.1 end
			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(1, -16, 0, 20)
			t.Position = UDim2.new(0, 10, 0, 4)
			t.BackgroundTransparency = 1
			t.Text = (g.include and "✓ " or "✕ ") .. icon[g.kind] .. " " .. g.name .. (g.risky and "  ⚠" or "")
			t.Font = Enum.Font.GothamBold
			t.TextSize = 12.5
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.TextTruncate = Enum.TextTruncate.AtEnd
			t.Parent = row
			UI.bind(t, "TextColor3", "text")
			local s = Instance.new("TextLabel")
			s.Size = UDim2.new(1, -16, 0, 16)
			s.Position = UDim2.new(0, 10, 0, 24)
			s.BackgroundTransparency = 1
			local res = ""
			if g.tested then
				if g.bad then res = " • ❌ เสียเงิน " .. signed(g.gain)
				elseif (g.gain or 0) > 0 then res = string.format(" • ✅ %s (%s/วิ)", signed(g.gain), fmtNum(math.floor((g.rate or 0) * 10) / 10))
				else res = " • ไม่มีผล" end
			end
			s.Text = string.format("×%d • ใกล้สุด %s m%s%s", g.count, g.nearest < math.huge and tostring(math.floor(g.nearest)) or "?",
				(g.text ~= "" and g.text ~= " ") and (" • " .. g.text) or "", res)
			s.Font = Enum.Font.GothamMedium
			s.TextSize = 10.5
			s.TextXAlignment = Enum.TextXAlignment.Left
			s.TextTruncate = Enum.TextTruncate.AtEnd
			s.Parent = row
			UI.bind(s, "TextColor3", "sub")
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, 0, 1, 0)
			b.BackgroundTransparency = 1
			b.Text = ""
			b.ZIndex = 4
			b.Parent = row
			b.MouseButton1Click:Connect(function()
				if D.testing then return end
				g.include = not g.include
				refresh()
			end)
		end
		list.CanvasPosition = pos
	end
	refresh()
	if #D.groups == 0 and not D.scanning then
		status.Text = "กำลังสแกน..."
		UI.discScan(function() if refresh then refresh() end end)
	end
end

-- =====================================================================
-- 3) DISCORD WEBHOOK
-- =====================================================================
UI._dc = {queue = {}, bars = {}}
local function httpReq()
	if syn and type(syn) == "table" and syn.request then return syn.request end
	if type(request) == "function" then return request end
	if type(http_request) == "function" then return http_request end
	if fluxus and type(fluxus) == "table" and fluxus.request then return fluxus.request end
	return nil
end
local function validHook(url)
	url = tostring(url or "")
	return string.match(url, "^https://discord%.com/api/webhooks/%d+/[%w%-_]+") ~= nil
		or string.match(url, "^https://discordapp%.com/api/webhooks/%d+/[%w%-_]+") ~= nil
		or string.match(url, "^https://ptb%.discord%.com/api/webhooks/%d+/[%w%-_]+") ~= nil
		or string.match(url, "^https://canary%.discord%.com/api/webhooks/%d+/[%w%-_]+") ~= nil
end
UI.dcValid = validHook
function UI.dcMask(url)
	url = tostring(url or "")
	if url == "" then return "" end
	return "…webhooks/•••" .. string.sub(url, -4)
end
local function c3int(c)
	return math.floor(c.R * 255) * 65536 + math.floor(c.G * 255) * 256 + math.floor(c.B * 255)
end
local function who()
	if state.streamerMode then return "(ซ่อนชื่อ)" end
	return string.format("%s (@%s)", player.DisplayName, player.Name)
end
local function gameName()
	return ((state.placeName or "") ~= "") and state.placeName or ("PlaceId " .. game.PlaceId)
end

local function rawSend(payload)
	local req = httpReq()
	if not req then return false, "executor ไม่รองรับการส่ง HTTP" end
	local ok, res = pcall(req, {
		Url = state.discordUrl, Method = "POST",
		Headers = {["Content-Type"] = "application/json"},
		Body = HttpService:JSONEncode(payload)
	})
	if not ok then return false, tostring(res) end
	local code = type(res) == "table" and (res.StatusCode or res.status_code) or 0
	if code == 0 or (code >= 200 and code < 300) then return true end
	return false, "Discord ตอบกลับ " .. tostring(code)
end

function UI.dcSend(title, desc, color, fields, opts)
	opts = opts or {}
	if not opts.force and not state.discordOn then return false end
	if not validHook(state.discordUrl) then return false end
	local payload = {
		username = "Phumipad Pro",
		embeds = {{
			title = title,
			description = desc,
			color = c3int(color or UI.accent()),
			fields = fields,
			footer = {text = who() .. " • " .. gameName()},
			timestamp = DateTime.now():ToIsoDate()
		}}
	}
	if opts.now then return rawSend(payload) end
	local Q = UI._dc.queue
	if #Q < 20 then table.insert(Q, payload) end
	return true
end
task.spawn(function()
	local Q = UI._dc.queue
	while scriptAlive do
		if #Q > 0 then
			local p = table.remove(Q, 1)
			local ok, err = rawSend(p)
			if not ok and not UI._dc.warned then
				UI._dc.warned = true
				sendNotification("Discord", "ส่งไม่สำเร็จ: " .. tostring(err), Color3.fromRGB(255, 80, 80))
			end
			task.wait(2.5)
		else
			task.wait(0.5)
		end
	end
end)

function UI.dcReportFields()
	local E = UI.earn
	local fields = {}
	local src = E and E.mainSource and E.mainSource()
	if src and E.rates then
		local cur, gain, perH, recent = E.rates(src)
		table.insert(fields, {name = "💰 " .. src.name, value = fmtNum(cur), inline = true})
		table.insert(fields, {name = "📈 ได้มาแล้ว", value = signed(gain), inline = true})
		table.insert(fields, {name = "⏱ ต่อชั่วโมง", value = (recent or perH) and (fmtNum(recent or perH) .. "/ชม.") or "—", inline = true})
	end
	local bars = UI._dc.bars
	if #bars > 0 then
		local maxV = 0
		for _, v in ipairs(bars) do maxV = math.max(maxV, v) end
		local lines = {}
		for i, v in ipairs(bars) do
			local n = maxV > 0 and math.floor(v / maxV * 12 + 0.5) or 0
			table.insert(lines, string.format("%s %s %s", i == #bars and "ล่าสุด" or ("-" .. (#bars - i)), string.rep("█", n) .. string.rep("░", 12 - n), signed(v)))
		end
		table.insert(fields, {name = "📊 รายได้แต่ละช่วง", value = "```" .. table.concat(lines, "\n") .. "```", inline = false})
	end
	local farm = "หยุด"
	if state.farmOn and UI._farm and UI._farm.flow then
		farm = string.format("▶ %s (รอบ %d)", tostring(UI._farm.flow.name), UI._farm.loop or 1)
	end
	table.insert(fields, {name = "🏭 Auto Farm", value = farm, inline = true})
	table.insert(fields, {name = "🌐 เซิร์ฟ", value = string.format("%d/%d คน • Ping %s ms", #Players:GetPlayers(), Players.MaxPlayers, tostring(readPingMs() or "?")), inline = true})
	table.insert(fields, {name = "🕐 เล่นมาแล้ว", value = fmtTime(os.clock() - UI.sessionStart), inline = true})
	return fields
end
function UI.dcReport(force)
	return UI.dcSend("📋 รายงานสถานะ", nil, UI.accent(), UI.dcReportFields(), {force = force})
end

-- เหตุการณ์ต่างๆ
task.spawn(function()
	local lastNotif = nil
	local lastFarm, lastGoal = state.farmOn, false
	local nextReport = os.clock() + 60
	local lastBarVal = nil
	while scriptAlive do
		task.wait(1)
		local E = UI.earn
		-- เก็บรายได้แต่ละช่วงไว้ทำกราฟ
		local v = UI.mainStatValue()
		local now = os.clock()
		if state.discordOn and now >= nextReport then
			local every = math.clamp(tonumber(state.discordEvery) or 30, 5, 720) * 60
			if lastBarVal and v then
				table.insert(UI._dc.bars, v - lastBarVal)
				while #UI._dc.bars > 6 do table.remove(UI._dc.bars, 1) end
			end
			if lastBarVal then UI.dcReport() end
			lastBarVal = v
			nextReport = now + every
		elseif not state.discordOn then
			lastBarVal, nextReport = v, now + 60
		end
		-- แจ้งเตือนแอดมิน (อ่านจากประวัติแจ้งเตือน)
		local top = type(state._notifLog) == "table" and state._notifLog[1] or nil
		if top and top ~= lastNotif then
			if lastNotif ~= nil and state.discordOn and state.discordAdmin ~= false and string.find(top.title, "แอดมิน", 1, true) then
				UI.dcSend("⚠ " .. top.title, top.msg, Color3.fromRGB(255, 80, 80))
			end
			lastNotif = top
		end
		-- ฟาร์มหยุด
		if lastFarm and not state.farmOn and state.discordOn and state.discordFarm ~= false then
			UI.dcSend("⏹ Auto Farm หยุดแล้ว", nil, Color3.fromRGB(255, 160, 0), UI.dcReportFields())
		end
		lastFarm = state.farmOn
		-- ถึงเป้า
		local goal = E and E.goalHit == true
		if goal and not lastGoal and state.discordOn and state.discordGoal ~= false then
			UI.dcSend("🎯 ถึงเป้ารายได้แล้ว!", nil, Color3.fromRGB(0, 230, 140), UI.dcReportFields())
		end
		lastGoal = goal
	end
end)
local function hookDeath(char)
	local hum = char and char:WaitForChild("Humanoid", 10)
	if not hum then return end
	hum.Died:Connect(function()
		if state.discordOn and state.discordDeath ~= false then
			UI.dcSend("💀 ตัวละครตาย", nil, Color3.fromRGB(150, 150, 170))
		end
	end)
end
if player.Character then task.spawn(hookDeath, player.Character) end
UI._dcCharConn = player.CharacterAdded:Connect(hookDeath)
UI._dcErrConn = GuiService.ErrorMessageChanged:Connect(function(msg)
	if scriptAlive and state.discordOn and state.discordKick ~= false and tostring(msg or "") ~= "" then
		UI.dcSend("🔌 หลุดจากเซิร์ฟ / โดนเตะ", tostring(msg), Color3.fromRGB(255, 60, 60), UI.dcReportFields(), {now = true})
	end
end)

-- =====================================================================
-- 6) HUD BUILDER: วิดเจ็ตลากวางได้
-- =====================================================================
UI.HUD_WIDGETS = {
	{key = "income", label = "💰 รายได้"},
	{key = "farm", label = "🏭 สถานะฟาร์ม"},
	{key = "net", label = "📶 Ping / FPS"},
	{key = "clock", label = "🕐 เวลา + เวลาเล่น"},
	{key = "goal", label = "🎯 เป้ารายได้"},
	{key = "near", label = "👥 คนใกล้ตัว"},
	{key = "pos", label = "📍 พิกัด"},
	{key = "server", label = "🌐 เซิร์ฟ"}
}
function UI.hudCfg()
	if type(state.hudCfg) ~= "table" then state.hudCfg = {} end
	local c = state.hudCfg
	if type(c.w) ~= "table" then c.w = {} end
	c.alpha = math.clamp(tonumber(c.alpha) or 35, 1, 100)
	c.scale = math.clamp(tonumber(c.scale) or 100, 50, 200)
	return c
end
local function widgetText(key)
	local E = UI.earn
	if key == "income" then
		local src = E and E.mainSource and E.mainSource()
		if not src then return "<b>💰 รายได้</b>\nไม่พบค่าเงินในเกมนี้" end
		local cur, gain, perH, recent = E.rates(src)
		local r = recent or perH
		return string.format("<b>💰 %s  %s</b>\n%s • %s", UI.esc(src.name), fmtNum(cur), signed(gain), r and (fmtNum(r) .. "/ชม.") or "กำลังคำนวณ...")
	elseif key == "farm" then
		local t = UI.farmStatusText and UI.farmStatusText() or "—"
		return "<b>🏭 ฟาร์ม</b>\n" .. UI.esc((string.split(t, "\n"))[1] or t)
	elseif key == "net" then
		local ping = readPingMs()
		local fps = UI._fpsMeter.fps
		local pc = (ping and ping > 250) and "#FF5A6E" or "#00E68C"
		local fc = (fps < 30) and "#FF5A6E" or "#00E68C"
		return string.format("<b>📶 Ping</b> <font color=\"%s\">%s ms</font>   <b>FPS</b> <font color=\"%s\">%d</font>", pc, tostring(ping or "?"), fc, fps)
	elseif key == "clock" then
		return string.format("<b>🕐 %s</b>\nเล่นมา %s", os.date("%H:%M:%S"), fmtTime(os.clock() - UI.sessionStart))
	elseif key == "goal" then
		local goal = tonumber(state.earnGoal) or 0
		local src = E and E.mainSource and E.mainSource()
		if goal <= 0 or not src then return "<b>🎯 เป้ารายได้</b>\nยังไม่ตั้งเป้า (แท็บ Earn)" end
		local _, gain = E.rates(src)
		local r = math.clamp((gain or 0) / goal, 0, 1)
		local n = math.floor(r * 12 + 0.5)
		return string.format("<b>🎯 เป้า %s</b>  %d%%\n<font color=\"#00E68C\">%s</font><font color=\"#5A6478\">%s</font>", fmtNum(goal), math.floor(r * 100),
			string.rep("▰", n), string.rep("▱", 12 - n))
	elseif key == "near" then
		local root = UI.getRoot()
		local list = {}
		if root then
			for _, p in ipairs(Players:GetPlayers()) do
				local r = p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if r then table.insert(list, {n = p.DisplayName, d = (r.Position - root.Position).Magnitude}) end
			end
		end
		table.sort(list, function(a, b) return a.d < b.d end)
		local lines = {"<b>👥 คนใกล้ตัว</b>"}
		for i = 1, math.min(3, #list) do
			table.insert(lines, string.format("%s  <font color=\"#8FA0C0\">%dm</font>", UI.esc(list[i].n), math.floor(list[i].d)))
		end
		if #list == 0 then table.insert(lines, "ไม่มีใคร") end
		return table.concat(lines, "\n")
	elseif key == "pos" then
		local root = UI.getRoot()
		if not root then return "<b>📍</b> —" end
		local p = root.Position
		return string.format("<b>📍</b> %.0f, %.0f, %.0f", p.X, p.Y, p.Z)
	elseif key == "server" then
		return string.format("<b>🌐 %d/%d คน</b>\nเซิร์ฟเปิดมา %s", #Players:GetPlayers(), Players.MaxPlayers, fmtTime(Workspace.DistributedGameTime))
	end
	return ""
end

UI._hud = {}
function UI.applyHud()
	local H = UI._hud
	H.token = (H.token or 0) + 1
	local my = H.token
	if H.gui then pcall(function() H.gui:Destroy() end) end
	H.gui = nil
	if H.fpsOn then UI.fpsMeter(false); H.fpsOn = false end
	local cfg = UI.hudCfg()
	if not cfg.on then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = "Phumipad_HUD"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 13
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	safeParentGui(gui)
	H.gui = gui
	local frames = {}
	local n = 0
	for _, def in ipairs(UI.HUD_WIDGETS) do
		local wc = cfg.w[def.key]
		if type(wc) == "table" and wc.on then
			n = n + 1
			local f = Instance.new("Frame")
			f.Name = def.key
			f.AutomaticSize = Enum.AutomaticSize.XY
			f.Size = UDim2.new(0, 0, 0, 0)
			f.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
			f.BackgroundTransparency = 1 - (cfg.alpha / 100) * 0.9
			f.Active = true
			if tonumber(wc.x) and tonumber(wc.y) then
				f.Position = UDim2.new(0, wc.x, 0, wc.y)
			else
				f.Position = UDim2.new(0, 12, 0, 110 + (n - 1) * 56)
			end
			f.Parent = gui
			Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
			local st = Instance.new("UIStroke")
			st.Color = UI.accent()
			st.Transparency = 0.45
			st.Thickness = 1
			st.Parent = f
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 9), UDim.new(0, 9)
			pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 5), UDim.new(0, 5)
			pad.Parent = f
			local sc = Instance.new("UIScale")
			sc.Scale = cfg.scale / 100
			sc.Parent = f
			local t = Instance.new("TextLabel")
			t.AutomaticSize = Enum.AutomaticSize.XY
			t.Size = UDim2.new(0, 0, 0, 0)
			t.BackgroundTransparency = 1
			t.RichText = true
			t.Font = Enum.Font.GothamMedium
			t.TextSize = 12
			t.TextColor3 = Color3.fromRGB(235, 242, 255)
			t.TextStrokeTransparency = 0.6
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.Text = def.label
			t.Parent = f
			makeDraggable(f, f)
			frames[def.key] = {f = f, t = t, st = st}
			if def.key == "net" and not H.fpsOn then
				UI.fpsMeter(true)
				H.fpsOn = true
			end
		end
	end
	if n == 0 then
		sendNotification("HUD", "ยังไม่ได้เลือกวิดเจ็ต • เปิดวิดเจ็ตที่ต้องการในหมวด HUD", Color3.fromRGB(255, 160, 0))
	end
	task.spawn(function()
		local tick = 0
		while scriptAlive and H.token == my and gui.Parent do
			for key, o in pairs(frames) do
				local ok, txt = pcall(widgetText, key)
				if ok then o.t.Text = txt end
				o.st.Color = UI.accent()
			end
			tick = tick + 1
			if tick % 4 == 0 then
				-- จำตำแหน่งหลังลาก
				for key, o in pairs(frames) do
					local wc = cfg.w[key]
					if wc then wc.x, wc.y = o.f.Position.X.Offset, o.f.Position.Y.Offset end
				end
			end
			task.wait(0.5)
		end
	end)
end
function UI.hudResetPos()
	local cfg = UI.hudCfg()
	for _, wc in pairs(cfg.w) do
		if type(wc) == "table" then wc.x, wc.y = nil, nil end
	end
	UI.applyHud()
end
end

-- =========================================================================
-- ============ v3.16: GUI CLICKER • LOOT SNIPER • SERVER SNIPER • SHOP ====
-- =========================================================================
do
local H = UI.H
local closeOld, instPos, inCharacter, words, matchAny, scrollBox, miniBtn, textRow, tpTo =
	H.closeOld, H.instPos, H.inCharacter, H.words, H.matchAny, H.scrollBox, H.miniBtn, H.textRow, H.tpTo
local function fetchServers() return UI.fetchServers and UI.fetchServers() or {} end
local function goTo(pos, mode, alive)
	if mode == "เดิน" and UI.pathWalkTo then
		return UI.pathWalkTo(pos, alive, {fallbackTp = true, maxT = 30})
	end
	return tpTo(pos)
end
-- หยุด Auto Farm ชั่วคราวระหว่างระบบอื่นยืมตัวละคร
UI._farmHold = 0
local function hold(on)
	UI._farmHold = math.max(0, (UI._farmHold or 0) + (on and 1 or -1))
end

-- =====================================================================
-- 1) GUI CLICKER: กดปุ่มบนหน้าจอเกม
-- =====================================================================
local OWN_GUI = {StalkerUI = true, SpectateUI = true, TeleportUI = true, UniversalSpeedAdjustGui = true}
local function isOwnGui(obj)
	local sg = obj:FindFirstAncestorWhichIsA("LayerCollector")
	while sg do
		if string.sub(sg.Name, 1, 8) == "Phumipad" or OWN_GUI[sg.Name] then return true end
		sg = sg.Parent and sg.Parent:FindFirstAncestorWhichIsA("LayerCollector")
	end
	return false
end
local function guiVisible(obj)
	if obj.AbsoluteSize.X < 2 or obj.AbsoluteSize.Y < 2 then return false end
	local o = obj
	while o and o ~= playerGui and o ~= game do
		if o:IsA("GuiObject") and not o.Visible then return false end
		if o:IsA("LayerCollector") and not o.Enabled then return false end
		o = o.Parent
	end
	return true
end
local function cleanText(s)
	s = string.gsub(tostring(s or ""), "<[^>]->", "")
	return string.match(s, "^%s*(.-)%s*$") or ""
end
function UI.guiBtnText(b)
	local parts = {}
	if b:IsA("TextButton") and cleanText(b.Text) ~= "" then table.insert(parts, cleanText(b.Text)) end
	for _, d in ipairs(b:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and cleanText(d.Text) ~= "" then
			table.insert(parts, cleanText(d.Text))
			if #parts >= 3 then break end
		end
	end
	return table.concat(parts, " • ")
end
function UI.guiButtons(filter, limit)
	local ws = words(filter)
	local out = {}
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("GuiButton") and not isOwnGui(d) and guiVisible(d) then
			local txt = UI.guiBtnText(d)
			if #ws == 0 or matchAny(txt .. " " .. d.Name, ws) then
				table.insert(out, {btn = d, text = txt ~= "" and txt or ("[" .. d.Name .. "]")})
				if #out >= (limit or 150) then break end
			end
		end
	end
	return out
end
function UI.guiClick(btn)
	if not btn or not btn.Parent then return false end
	local fired = false
	if type(getconnections) == "function" then
		for _, sig in ipairs({btn.MouseButton1Click, btn.Activated, btn.MouseButton1Down, btn.MouseButton1Up}) do
			local ok, conns = pcall(getconnections, sig)
			if ok and type(conns) == "table" then
				for _, c in ipairs(conns) do
					if pcall(function() c:Fire() end) then
						fired = true
					elseif type(c.Function) == "function" and pcall(c.Function) then
						fired = true
					end
				end
			end
		end
	end
	if not fired and type(firesignal) == "function" then
		fired = pcall(firesignal, btn.MouseButton1Click) or fired
		pcall(firesignal, btn.Activated)
	end
	if not fired then
		-- สำรอง: จำลองแตะกลางปุ่มจริง
		local sg = btn:FindFirstAncestorOfClass("ScreenGui")
		local inset = (sg and sg.IgnoreGuiInset) and Vector2.zero or GuiService:GetGuiInset()
		local p = btn.AbsolutePosition + btn.AbsoluteSize / 2 + inset
		fired = pcall(function()
			VirtualInputManager:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 0)
			task.wait(0.03)
			VirtualInputManager:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 0)
		end)
	end
	return fired
end
-- รอให้ปุ่มที่มีข้อความนี้โผล่ (สูงสุด timeout วิ) แล้วกด
function UI.guiClickText(filter, timeout)
	local t0 = os.clock()
	repeat
		local list = UI.guiButtons(filter, 1)
		if list[1] then
			return UI.guiClick(list[1].btn), list[1].text
		end
		task.wait(0.25)
	until os.clock() - t0 > (timeout or 3)
	return false, nil
end
-- กดอัตโนมัติวนไปเรื่อยๆ
task.spawn(function()
	local lastClick = setmetatable({}, {__mode = "k"})
	while scriptAlive do
		if state.guiAutoOn and (state.guiAutoFilter or "") ~= "" then
			local every = math.clamp(tonumber(state.guiAutoEvery) or 2, 0.3, 600)
			for _, it in ipairs(UI.guiButtons(state.guiAutoFilter, 5)) do
				if os.clock() - (lastClick[it.btn] or 0) >= every then
					lastClick[it.btn] = os.clock()
					UI.guiClick(it.btn)
					UI._guiAutoCount = (UI._guiAutoCount or 0) + 1
				end
			end
			task.wait(math.min(every, 1))
		else
			task.wait(0.5)
		end
	end
end)

function UI.openGuiList()
	closeOld("Phumipad_GuiList")
	local w = UI.window("Phumipad_GuiList", "ปุ่มบนจอเกมตอนนี้", "🖲", 350)
	local info = addSectionLabel(w.content, "")
	local cam = Workspace.CurrentCamera
	local list = scrollBox(w.content, cam and math.clamp(cam.ViewportSize.Y - 260, 160, 420) or 300)
	local function rebuild()
		if not list.Parent then return end
		UI.clearChildren(list)
		local items = UI.guiButtons("", 120)
		info.Text = string.format("เจอ %d ปุ่มที่มองเห็นอยู่ • กด = ลองกดเลย • + = ใช้ข้อความนี้", #items)
		for i, it in ipairs(items) do
			local sg = it.btn:FindFirstAncestorOfClass("ScreenGui")
			local row = textRow(list, it.text, (sg and sg.Name or "?") .. " › " .. it.btn.Name, 72)
			row.LayoutOrder = i
			miniBtn(row, "กด", -70, 34, UI.accent(), function()
				local ok = UI.guiClick(it.btn)
				sendNotification("GUI Clicker", (ok and "กดแล้ว: " or "กดไม่ได้: ") .. it.text, ok and UI.accent() or Color3.fromRGB(255, 80, 80))
			end)
			miniBtn(row, "+", -32, 26, Color3.fromRGB(60, 70, 95), function()
				local word = string.match(it.text, "^([^•]+)") or it.text
				word = string.match(word, "^%s*(.-)%s*$")
				if string.sub(word, 1, 1) == "[" then word = it.btn.Name end
				local cur = tostring(state.guiAutoFilter or "")
				state.guiAutoFilter = (cur == "") and word or (cur .. ", " .. word)
				local box = UI.filterBoxes and UI.filterBoxes["ข้อความบนปุ่ม (คั่นด้วย ,)"]
				if box and box.Parent then box.Text = state.guiAutoFilter end
				UI.copy(word)
				sendNotification("GUI Clicker", "เพิ่ม \"" .. word .. "\" แล้ว (คัดลอกไว้ด้วย ใช้ในขั้น Auto Farm / Auto Shop ได้)", UI.accent())
			end)
		end
		if #items == 0 then UI.hintLabel(list, "ไม่เจอปุ่มบนจอ • เปิดหน้าร้าน/หน้าต่างของเกมก่อน แล้วกดรีเฟรช") end
	end
	UI.button(w.content, "⟳  รีเฟรช", "ghost", rebuild)
	rebuild()
end

-- =====================================================================
-- 2) LOOT SNIPER: ดักของเกิดใหม่
-- =====================================================================
UI.SNIPER_TOGGLE = "Loot Sniper (ดักของเกิดใหม่)"
UI._snipe = {queue = {}, seen = setmetatable({}, {__mode = "k"}), lastNotif = {}}
local function snipeLog(name, pos)
	if type(state.sniperLog) ~= "table" then state.sniperLog = {} end
	table.insert(state.sniperLog, 1, {n = name, t = os.time(), x = math.floor(pos.X), y = math.floor(pos.Y), z = math.floor(pos.Z)})
	while #state.sniperLog > 80 do table.remove(state.sniperLog) end
end
local function grab(obj)
	local S = UI._snipe
	local pos = instPos(obj)
	local root = UI.getRoot()
	if not pos or not root then return end
	hold(true)
	local back = root.CFrame
	local alive = function() return state.sniperOn and obj.Parent ~= nil and scriptAlive end
	goTo(pos, (state.sniperAction == "เดินไปเก็บ") and "เดิน" or "วาร์ป", alive)
	local t0 = os.clock()
	while os.clock() - t0 < 1.6 and obj.Parent do
		root = UI.getRoot()
		if not root then break end
		local parts = {}
		if obj:IsA("BasePart") then table.insert(parts, obj) end
		for _, d in ipairs(obj:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d.Enabled and UI.firePrompt then
				UI.firePrompt(d)
			elseif d:IsA("ClickDetector") and type(fireclickdetector) == "function" then
				pcall(fireclickdetector, d)
			elseif d:IsA("BasePart") and #parts < 10 then
				table.insert(parts, d)
			end
		end
		if type(firetouchinterest) == "function" then
			for _, p in ipairs(parts) do
				pcall(function()
					firetouchinterest(p, root, 0)
					firetouchinterest(p, root, 1)
				end)
			end
		end
		task.wait(0.4)
	end
	S.grabbed = (S.grabbed or 0) + (obj.Parent and 0 or 1)
	if state.sniperReturn ~= false then
		task.wait(0.2)
		root = UI.getRoot()
		if root then
			if UI._undo then UI._undo.skipUntil = os.clock() + 2 end
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = back
		end
	end
	hold(false)
end
local function onFound(obj, isNew)
	local S = UI._snipe
	if not obj.Parent or inCharacter(obj) or S.seen[obj] then return end
	local a = obj.Parent
	while a and a ~= Workspace do
		if S.seen[a] then return end
		a = a.Parent
	end
	S.seen[obj] = true
	local pos = instPos(obj)
	if not pos then return end
	S.found = (S.found or 0) + 1
	if isNew then snipeLog(obj.Name, pos) end
	local root = UI.getRoot()
	local dist = root and math.floor((pos - root.Position).Magnitude) or 0
	if os.clock() - (S.lastNotif[obj.Name] or 0) > 3 then
		S.lastNotif[obj.Name] = os.clock()
		sendNotification("🎯 Loot Sniper", string.format("%s \"%s\" ห่าง %dm", isNew and "เกิดใหม่:" or "เจอ:", obj.Name, dist), Color3.fromRGB(255, 175, 25))
		if UI.dcSend and state.sniperDiscord ~= false then
			UI.dcSend("🎯 Loot Sniper: " .. obj.Name, string.format("%s ห่าง %d studs", isNew and "เกิดใหม่" or "เจอในแมพ", dist), Color3.fromRGB(255, 175, 25))
		end
	end
	if state.sniperNav and UI.navTo then UI.navTo("🎯 " .. obj.Name, obj) end -- v3.18
	if state.sniperAction ~= "แจ้งเตือน" then
		if #S.queue < 30 then table.insert(S.queue, obj) end
	end
end
function UI.applySniper(on)
	local S = UI._snipe
	if S.conn then S.conn:Disconnect(); S.conn = nil end
	S.queue = {}
	if not on then return end
	S.conn = Workspace.DescendantAdded:Connect(function(d)
		if not state.sniperOn then return end
		if not (d:IsA("BasePart") or d:IsA("Model") or d:IsA("Tool")) then return end
		if not matchAny(d.Name, words(state.sniperFilter)) then return end
		task.delay(0.3, function() if state.sniperOn then onFound(d, true) end end)
	end)
end
function UI.sniperScanNow()
	local ws = words(state.sniperFilter)
	if #ws == 0 then
		sendNotification("Loot Sniper", "ใส่ชื่อของที่จะดักก่อน", Color3.fromRGB(255, 160, 0))
		return
	end
	local n = 0
	for _, d in ipairs(Workspace:GetDescendants()) do
		if (d:IsA("BasePart") or d:IsA("Model") or d:IsA("Tool")) and matchAny(d.Name, ws) and not inCharacter(d) then
			local a, dup = d.Parent, false
			while a and a ~= Workspace do
				if matchAny(a.Name, ws) then dup = true break end
				a = a.Parent
			end
			if not dup then
				n = n + 1
				UI._snipe.seen[d] = nil
				if state.sniperOn then onFound(d, false) end
			end
		end
	end
	sendNotification("Loot Sniper", string.format("มีอยู่ในแมพตอนนี้ %d ชิ้น%s", n, state.sniperOn and "" or " (เปิดสวิตช์เพื่อไปเก็บ)"), UI.accent())
end
-- คิวไปเก็บทีละชิ้น
task.spawn(function()
	while scriptAlive do
		local S = UI._snipe
		local obj = table.remove(S.queue, 1)
		if obj and state.sniperOn and obj.Parent then
			pcall(grab, obj)
			task.wait(0.3)
		else
			task.wait(0.3)
		end
	end
end)
function UI.openSniperLog()
	closeOld("Phumipad_SniperLog")
	local w = UI.window("Phumipad_SniperLog", "สถิติของเกิด", "🎯", 340)
	local log = type(state.sniperLog) == "table" and state.sniperLog or {}
	local groups, order = {}, {}
	for _, e in ipairs(log) do
		local g = groups[e.n]
		if not g then
			g = {name = e.n, times = {}, cells = {}, best = nil}
			groups[e.n] = g
			table.insert(order, g)
		end
		table.insert(g.times, e.t)
		local k = math.floor(e.x / 20) .. "," .. math.floor(e.z / 20)
		local c = g.cells[k]
		if not c then c = {n = 0, x = e.x, y = e.y, z = e.z}; g.cells[k] = c end
		c.n = c.n + 1
		if not g.best or c.n > g.best.n then g.best = c end
	end
	table.sort(order, function(a, b) return #a.times > #b.times end)
	local cam = Workspace.CurrentCamera
	local list = scrollBox(w.content, cam and math.clamp(cam.ViewportSize.Y - 260, 140, 380) or 260)
	for i, g in ipairs(order) do
		local gap = ""
		if #g.times >= 2 then
			local span = g.times[1] - g.times[#g.times]
			gap = string.format(" • เกิดทุก ~%d นาที", math.max(1, math.floor(span / (#g.times - 1) / 60 + 0.5)))
		end
		local row = textRow(list, g.name .. "  ×" .. #g.times, "ล่าสุด " .. os.date("%H:%M", g.times[1]) .. gap .. (g.best and string.format(" • จุดบ่อยสุด ×%d", g.best.n) or ""), 64)
		row.LayoutOrder = i
		miniBtn(row, "ไปจุดนั้น", -62, 58, UI.accent(), function()
			if g.best then tpTo(Vector3.new(g.best.x, g.best.y, g.best.z)) end
		end)
	end
	if #order == 0 then UI.hintLabel(list, "ยังไม่มีประวัติ • เปิด Loot Sniper ทิ้งไว้ จะจดทุกครั้งที่ของเกิดใหม่") end
	UI.button(w.content, "🗑  ล้างประวัติ", "ghost", function()
		state.sniperLog = {}
		w.close()
		sendNotification("Loot Sniper", "ล้างประวัติแล้ว", UI.accent())
	end)
end

-- =====================================================================
-- 3) SERVER SNIPER: ย้ายเซิร์ฟจนเจอเซิร์ฟที่ต้องการ
-- =====================================================================
function UI.ssConditionsText()
	local t = {}
	if (tonumber(state.ssMaxPlayers) or 0) > 0 then table.insert(t, "คน ≤ " .. state.ssMaxPlayers) end
	if (tonumber(state.ssMaxPing) or 0) > 0 then table.insert(t, "Ping ≤ " .. state.ssMaxPing) end
	if state.ssNoStaff then table.insert(t, "ไม่มีทีมงาน") end
	if (state.ssObject or "") ~= "" then table.insert(t, "มี \"" .. state.ssObject .. "\"") end
	return #t > 0 and table.concat(t, " • ") or "ยังไม่ได้ตั้งเงื่อนไข"
end
-- เช็คเซิร์ฟที่อยู่ตอนนี้
function UI.ssCheckHere()
	local fails = {}
	local maxP = tonumber(state.ssMaxPlayers) or 0
	if maxP > 0 and #Players:GetPlayers() > maxP then table.insert(fails, "คนเยอะ " .. #Players:GetPlayers()) end
	if state.ssNoStaff and UI.isLikelyStaff then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player and UI.isLikelyStaff(p) then table.insert(fails, "มีทีมงาน " .. p.Name) break end
		end
	end
	local obj = tostring(state.ssObject or "")
	if obj ~= "" then
		local ws, found = words(obj), false
		for _ = 1, 4 do
			for _, d in ipairs(Workspace:GetDescendants()) do
				if matchAny(d.Name, ws) and not inCharacter(d) then found = true break end
			end
			if found then break end
			task.wait(2) -- เผื่อแมพยังโหลดไม่ครบ
		end
		if not found then table.insert(fails, "ไม่มี \"" .. obj .. "\"") end
	end
	return #fails == 0, table.concat(fails, ", ")
end
function UI.ssHop()
	if not state.ssActive then return end
	local maxTries = math.clamp(tonumber(state.ssMaxTries) or 30, 1, 200)
	if (tonumber(state.ssTries) or 0) >= maxTries then
		state.ssActive = false
		saveConfig(true)
		sendNotification("Server Sniper", "ลองครบ " .. maxTries .. " เซิร์ฟแล้ว ยังไม่เจอ • หยุดค้นหา", Color3.fromRGB(255, 80, 80))
		if UI.dcSend then UI.dcSend("🌐 Server Sniper หยุด", "ลองครบ " .. maxTries .. " เซิร์ฟแล้วยังไม่เจอ", Color3.fromRGB(255, 80, 80)) end
		return
	end
	local servers = fetchServers()
	local visited = {}
	if type(state.ssVisited) ~= "table" then state.ssVisited = {} end
	for _, id in ipairs(state.ssVisited) do visited[id] = true end
	local maxP = tonumber(state.ssMaxPlayers) or 0
	local maxPing = tonumber(state.ssMaxPing) or 0
	local cand = {}
	for _, sv in ipairs(servers) do
		if not visited[sv.id]
			and (maxP <= 0 or sv.playing <= maxP)
			and (maxPing <= 0 or not tonumber(sv.ping) or tonumber(sv.ping) <= maxPing) then
			table.insert(cand, sv)
		end
	end
	if #cand == 0 then
		sendNotification("Server Sniper", "ตอนนี้ไม่มีเซิร์ฟที่ตรงเงื่อนไข จะลองใหม่ใน 20 วิ", Color3.fromRGB(255, 160, 0))
		task.delay(20, function() if state.ssActive and scriptAlive then UI.ssHop() end end)
		return
	end
	table.sort(cand, function(a, b) return a.playing < b.playing end)
	local pick = cand[math.random(1, math.min(5, #cand))]
	table.insert(state.ssVisited, 1, game.JobId)
	table.insert(state.ssVisited, 1, pick.id)
	while #state.ssVisited > 40 do table.remove(state.ssVisited) end
	state.ssTries = (tonumber(state.ssTries) or 0) + 1
	saveConfig(true)
	sendNotification("🌐 Server Sniper", string.format("ครั้งที่ %d • ย้ายไปเซิร์ฟ %d/%d คน", state.ssTries, pick.playing, pick.maxPlayers), UI.accent())
	task.wait(1)
	local ok = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.id, player) end)
	if not ok then task.delay(5, function() if state.ssActive and scriptAlive then UI.ssHop() end end) end
end
UI._ssFailConn = TeleportService.TeleportInitFailed:Connect(function(p)
	if p == player and state.ssActive and scriptAlive then
		task.delay(5, function() if state.ssActive and scriptAlive then UI.ssHop() end end)
	end
end)
local function ssFound()
	state.ssActive = false
	saveConfig(true)
	local msg = string.format("ลอง %d เซิร์ฟ • %d คนในเซิร์ฟ • %s", tonumber(state.ssTries) or 0, #Players:GetPlayers(), UI.ssConditionsText())
	sendNotification("🎯 เจอเซิร์ฟที่ต้องการแล้ว!", msg, Color3.fromRGB(0, 230, 140))
	if UI.dcSend then UI.dcSend("🎯 Server Sniper: เจอเซิร์ฟแล้ว", msg, Color3.fromRGB(0, 230, 140)) end
end
function UI.ssStart()
	if not state.autoReexec or not (UI.buildReexecCode and UI.buildReexecCode()) or not (UI.queueFn and UI.queueFn()) then
		sendNotification("Server Sniper", "ต้องเปิด 'รันสคริปต์ซ้ำหลังย้ายเซิร์ฟ' + ใส่วิธีโหลดสคริปต์ก่อน (แท็บ Server) ไม่งั้นย้ายแล้วจะไม่ค้นหาต่อ", Color3.fromRGB(255, 80, 80))
		return
	end
	state.ssActive = true
	state.ssTries = 0
	state.ssVisited = {}
	saveConfig(true)
	sendNotification("🌐 Server Sniper", "เริ่มค้นหา: " .. UI.ssConditionsText(), UI.accent())
	task.spawn(function()
		local ok, why = UI.ssCheckHere()
		if not state.ssActive then return end
		if ok then ssFound() else
			sendNotification("Server Sniper", "เซิร์ฟนี้ไม่ผ่าน: " .. why, Color3.fromRGB(255, 160, 0))
			UI.ssHop()
		end
	end)
end
function UI.ssStop()
	state.ssActive = false
	saveConfig(true)
	sendNotification("Server Sniper", "หยุดค้นหาแล้ว", UI.accent())
end
-- เรียกตอนสคริปต์เริ่ม (หลังย้ายมาเซิร์ฟใหม่)
function UI.ssResume()
	if not state.ssActive then return end
	task.spawn(function()
		task.wait(6)
		if not state.ssActive or not scriptAlive then return end
		local ok, why = UI.ssCheckHere()
		if not state.ssActive then return end
		if ok then ssFound() else
			sendNotification("Server Sniper", "ไม่ผ่าน (" .. why .. ") • ย้ายต่อ...", Color3.fromRGB(255, 160, 0))
			UI.ssHop()
		end
	end)
end

-- =====================================================================
-- 5) AUTO SHOP: ซื้อ/ขายตามกฎ
-- =====================================================================
UI.SHOP_TOGGLE = "Auto Shop (ซื้อ/ขายตามกฎ)"
UI.SHOP_CONDS = {"เงิน ≥", "ของในกระเป๋า ≥", "ทุก ? นาที"}
UI._shop = {last = {}}
function UI.bagCount()
	local n = 0
	local bp = player:FindFirstChildOfClass("Backpack")
	if bp then
		for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then n = n + 1 end end
	end
	local char = player.Character
	if char then
		for _, t in ipairs(char:GetChildren()) do if t:IsA("Tool") then n = n + 1 end end
	end
	return n
end
local function shopCond(r, idx)
	local v = tonumber(r.val) or 0
	if r.cond == "เงิน ≥" then
		local m = UI.mainStatValue and UI.mainStatValue()
		return m ~= nil and m >= v
	elseif r.cond == "ของในกระเป๋า ≥" then
		return UI.bagCount() >= v
	elseif r.cond == "ทุก ? นาที" then
		return os.clock() - (UI._shop.last[idx] or UI.sessionStart or 0) >= math.max(v, 0.5) * 60
	end
	return false
end
function UI.shopRun(r)
	local root = UI.getRoot()
	if not root then return false end
	hold(true)
	UI._shop.busy = true
	local back = root.CFrame
	local alive = function() return scriptAlive end
	local cf = nil
	if r.wp then
		cf = state.savedPositions[tonumber(r.wp) or -1]
		if typeof(cf) ~= "CFrame" and r.wpName then
			for i, nm in pairs(state.savedNames) do
				if nm == r.wpName and typeof(state.savedPositions[i]) == "CFrame" then cf = state.savedPositions[i] break end
			end
		end
	end
	if typeof(cf) == "CFrame" then
		goTo(cf.Position, r.move or "วาร์ป", alive)
		task.wait(0.6)
	end
	if (r.prompt or "") ~= "" then
		root = UI.getRoot()
		local ws, best, bestD = words(r.prompt), nil, 25
		if root then
			for _, pr in ipairs(Workspace:GetDescendants()) do
				if pr:IsA("ProximityPrompt") and pr.Enabled then
					local p = instPos(pr.Parent)
					local m = pr:FindFirstAncestorOfClass("Model")
					local hay = pr.ActionText .. " " .. pr.ObjectText .. " " .. pr.Parent.Name .. " " .. (m and m.Name or "")
					if p and matchAny(hay, ws) then
						local d = (p - root.Position).Magnitude
						if d < bestD then best, bestD = pr, d end
					end
				end
			end
		end
		if best and UI.firePrompt then
			UI.firePrompt(best)
			task.wait(1)
		else
			sendNotification("Auto Shop", "ไม่เจอปุ่มโต้ตอบ \"" .. r.prompt .. "\" ใกล้ๆ", Color3.fromRGB(255, 160, 0))
		end
	end
	local clicked = 0
	for txt in string.gmatch(tostring(r.buttons or ""), "[^,]+") do
		txt = string.match(txt, "^%s*(.-)%s*$")
		if txt ~= "" then
			local ok = UI.guiClickText(txt, 4)
			if ok then clicked = clicked + 1 else
				sendNotification("Auto Shop", "ไม่เจอปุ่ม \"" .. txt .. "\" บนจอ", Color3.fromRGB(255, 160, 0))
			end
			task.wait(0.6)
		end
	end
	if r.back ~= false then
		root = UI.getRoot()
		if root then
			if UI._undo then UI._undo.skipUntil = os.clock() + 2 end
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = back
		end
	end
	UI._shop.busy = false
	hold(false)
	return true, clicked
end
task.spawn(function()
	while scriptAlive do
		task.wait(2)
		if state.shopOn and type(state.shopRules) == "table" and not UI._shop.busy then
			for i, r in ipairs(state.shopRules) do
				if not state.shopOn then break end
				local cd = math.max(tonumber(r.cd) or 30, 5)
				if os.clock() - (UI._shop.last[i] or -1e9) >= cd and shopCond(r, i) then
					UI._shop.last[i] = os.clock()
					sendNotification("🛒 Auto Shop", "ทำกฎ \"" .. tostring(r.name) .. "\"", UI.accent())
					pcall(UI.shopRun, r)
				end
			end
		end
	end
end)

function UI.openShopEditor(index)
	closeOld("Phumipad_ShopEditor")
	if type(state.shopRules) ~= "table" then state.shopRules = {} end
	local src = state.shopRules[index or -1]
	local r = {}
	for k, v in pairs(src or {name = "กฎร้านค้า " .. (#state.shopRules + 1), cond = "ของในกระเป๋า ≥", val = 10, move = "วาร์ป", prompt = "", buttons = "", back = true, cd = 30}) do r[k] = v end
	local w = UI.window("Phumipad_ShopEditor", index and "แก้กฎร้านค้า" or "เพิ่มกฎร้านค้า", "🛒", 350)
	local cam = Workspace.CurrentCamera
	local body = scrollBox(w.content, cam and math.clamp(cam.ViewportSize.Y - 190, 260, 560) or 420)
	local boxes = {}
	boxes.name = UI.filterRow(body, "ชื่อกฎ", r.name, "เช่น ขายของ", function(v) r.name = v end)
	local condLbl = addSectionLabel(body, "เมื่อไหร่: " .. r.cond)
	addPresetChips(body, UI.SHOP_CONDS, function(v) r.cond = v; condLbl.Text = "เมื่อไหร่: " .. v end)
	boxes.val = UI.filterRow(body, "ค่า (เงิน / จำนวนของ / นาที)", tostring(r.val or 0), "เช่น 10000", function(v) r.val = tonumber(v) or r.val end)
	local wpLbl = addSectionLabel(body, "ไปที่จุดวาร์ป: " .. tostring(r.wpName or "ไม่ต้องไป (ร้านอยู่ใกล้/เปิดจากเมนู)"))
	local names, idxs = {"ไม่ต้องไป"}, {false}
	local keys = {}
	for i, cf in pairs(state.savedPositions) do if typeof(cf) == "CFrame" then table.insert(keys, i) end end
	table.sort(keys)
	for _, i in ipairs(keys) do
		table.insert(names, tostring(state.savedNames[i] or ("Spot " .. i)))
		table.insert(idxs, i)
	end
	for k = 1, math.min(#names, 12), 3 do
		local chunk = {}
		for j = k, math.min(k + 2, #names) do table.insert(chunk, names[j]) end
		addPresetChips(body, chunk, function(v)
			for j, nm in ipairs(names) do
				if nm == v then
					if idxs[j] then r.wp, r.wpName = idxs[j], nm else r.wp, r.wpName = nil, nil end
				end
			end
			wpLbl.Text = "ไปที่จุดวาร์ป: " .. v
		end)
	end
	local moveLbl = addSectionLabel(body, "วิธีไป: " .. tostring(r.move or "วาร์ป"))
	addPresetChips(body, {"วาร์ป", "เดิน"}, function(v) r.move = v; moveLbl.Text = "วิธีไป: " .. v end)
	boxes.prompt = UI.filterRow(body, "กดปุ่มโต้ตอบ (E) ชื่อ", r.prompt or "", "ว่าง = ไม่กด เช่น Shop, Sell", function(v) r.prompt = v end)
	boxes.buttons = UI.filterRow(body, "แล้วกดปุ่มบนจอตามลำดับ", r.buttons or "", "เช่น Sell All, Confirm", function(v) r.buttons = v end)
	local backLbl = addSectionLabel(body, "เสร็จแล้ว: " .. ((r.back ~= false) and "กลับที่เดิม" or "อยู่ที่ร้าน"))
	addPresetChips(body, {"กลับที่เดิม", "อยู่ที่ร้าน"}, function(v) r.back = (v == "กลับที่เดิม"); backLbl.Text = "เสร็จแล้ว: " .. v end)
	boxes.cd = UI.filterRow(body, "พักก่อนทำซ้ำ (วินาที)", tostring(r.cd or 30), "30", function(v) r.cd = math.max(5, tonumber(v) or 30) end)
	UI.button(body, "🖲  ดูปุ่มบนจอเกมตอนนี้ (หาชื่อปุ่ม)", "ghost", function() UI.openGuiList() end)
	UI.hintLabel(body, "ตัวอย่างขายของ: เมื่อ 'ของในกระเป๋า ≥ 10' → ไปจุด 'ร้านค้า' → กด E 'Sell' → กดปุ่ม 'Sell All, Confirm' → กลับที่เดิม • ตัวอย่างอัปเกรด: 'เงิน ≥ 10000' → กดปุ่ม 'Upgrade' • Auto Farm จะหยุดรอระหว่างทำกฎ")
	UI.buttonPair(w.content, "💾  บันทึกกฎ", "primary", function()
		r.name = boxes.name.Text ~= "" and boxes.name.Text or r.name
		r.val = tonumber(boxes.val.Text) or r.val
		r.prompt = boxes.prompt.Text
		r.buttons = boxes.buttons.Text
		r.cd = math.max(5, tonumber(boxes.cd.Text) or r.cd or 30)
		if (r.prompt or "") == "" and (r.buttons or "") == "" then
			sendNotification("Auto Shop", "ใส่ปุ่มโต้ตอบหรือปุ่มบนจออย่างน้อย 1 อย่าง", Color3.fromRGB(255, 160, 0))
			return
		end
		if index and state.shopRules[index] then state.shopRules[index] = r else table.insert(state.shopRules, r) end
		if UI.rebuildShopList then pcall(UI.rebuildShopList) end
		sendNotification("🛒 บันทึกกฎแล้ว", tostring(r.name), UI.accent())
		w.close()
	end, "ยกเลิก", "ghost", function() w.close() end)
end
end

-- =========================================================================
-- ============ v3.17: SCHEDULER • AUTO PLACES • INVENTORY ================
-- =========================================================================
do
local H = UI.H
local closeOld, instPos, scrollBox, holder, miniBtn, textRow, chipsIn, deepcopy, tpTo =
	H.closeOld, H.instPos, H.scrollBox, H.holder, H.miniBtn, H.textRow, H.chipsIn, H.deepcopy, H.tpTo
local function wpNames()
	local keys, out = {}, {}
	for i, cf in pairs(state.savedPositions) do if typeof(cf) == "CFrame" then table.insert(keys, i) end end
	table.sort(keys)
	for _, i in ipairs(keys) do table.insert(out, tostring(state.savedNames[i] or ("Spot " .. i))) end
	return out
end
local function wpByName(name)
	for i, nm in pairs(state.savedNames) do
		if nm == name and typeof(state.savedPositions[i]) == "CFrame" then return state.savedPositions[i] end
	end
	local idx = tonumber(string.match(tostring(name), "^Spot (%d+)$"))
	return idx and state.savedPositions[idx] or nil
end

-- =====================================================================
-- 1) แผนงานอัตโนมัติ (Scheduler)
-- =====================================================================
UI.PLAN_TOGGLE = "รันแผนงาน (แผนที่เลือก)"
local function farmNames()
	local t = {}
	for _, f in ipairs(type(state.farmFlows) == "table" and state.farmFlows or {}) do table.insert(t, tostring(f.name)) end
	return t
end
local function shopNames()
	local t = {}
	for _, r in ipairs(type(state.shopRules) == "table" and state.shopRules or {}) do table.insert(t, tostring(r.name)) end
	return t
end
local function presetNames()
	local t = {}
	for _, p in ipairs(UI.allPresets and UI.allPresets() or {}) do table.insert(t, tostring(p.name)) end
	return t
end
UI.PLAN_BLOCKS = {
	{key = "farm", icon = "🏭", label = "ฟาร์ม", fields = {
		{k = "name", t = "pick", src = farmNames, label = "ลูปฟาร์ม"},
		{k = "min", t = "num", label = "นานกี่นาที (0 = จนลูปจบเอง)", def = 20}}},
	{key = "route", icon = "🔁", label = "Run Route", fields = {
		{k = "min", t = "num", label = "นานกี่นาที", def = 10}}},
	{key = "shop", icon = "🛒", label = "ทำกฎร้านค้า", fields = {
		{k = "name", t = "pick", src = shopNames, label = "กฎร้านค้า"}}},
	{key = "gui", icon = "🖲", label = "กดปุ่มบนจอ", fields = {
		{k = "text", t = "text", label = "ข้อความบนปุ่ม (คั่น , = ตามลำดับ)", ph = "เช่น Claim, Close"}}},
	{key = "tp", icon = "📍", label = "ไปจุดวาร์ป", fields = {
		{k = "name", t = "pick", src = wpNames, label = "จุดวาร์ป"},
		{k = "mode", t = "choice", opts = {"วาร์ป", "เดิน"}, def = "วาร์ป", label = "วิธีไป"}}},
	{key = "preset", icon = "🧩", label = "เปิดชุดเมนู", fields = {
		{k = "name", t = "pick", src = presetNames, label = "ชุดเมนู"}}},
	{key = "wait", icon = "⏱", label = "พัก", fields = {
		{k = "min", t = "num", label = "นานกี่นาที", def = 5}}},
	{key = "report", icon = "📲", label = "ส่งรายงาน Discord", fields = {}},
	{key = "hop", icon = "🌐", label = "ย้ายเซิร์ฟ", fields = {}},
	{key = "exit", icon = "🚪", label = "ออกเกม", fields = {}}
}
local function blockDef(key)
	for _, d in ipairs(UI.PLAN_BLOCKS) do if d.key == key then return d end end
	return nil
end
function UI.planBlockText(b)
	local d = blockDef(b.key)
	if not d then return "?" end
	local s = d.icon .. " " .. d.label
	if b.key == "farm" then
		s = s .. string.format(" \"%s\" %s", tostring(b.name or "?"), (tonumber(b.min) or 0) > 0 and (b.min .. " นาที") or "จนจบ")
	elseif b.key == "route" or b.key == "wait" then
		s = s .. " " .. tostring(b.min or 0) .. " นาที"
	elseif b.key == "shop" or b.key == "preset" then
		s = s .. " \"" .. tostring(b.name or "?") .. "\""
	elseif b.key == "gui" then
		s = s .. " \"" .. tostring(b.text or "") .. "\""
	elseif b.key == "tp" then
		s = s .. string.format(" \"%s\" (%s)", tostring(b.name or "?"), tostring(b.mode or "วาร์ป"))
	end
	return s
end

local function hm(str)
	local h, m = string.match(tostring(str or ""), "^%s*(%d+)[:%.](%d+)%s*$")
	h, m = tonumber(h), tonumber(m)
	if not h or not m or h > 23 or m > 59 then return nil end
	return h * 60 + m
end
function UI.planInWindow()
	if not state.planWinOn then return true end
	local a, b = hm(state.planWinStart), hm(state.planWinEnd)
	if not a or not b or a == b then return true end
	local t = os.date("*t")
	local now = t.hour * 60 + t.min
	if a < b then return now >= a and now < b end
	return now >= a or now < b -- ข้ามเที่ยงคืน
end

UI._plan = {token = 0}
local function entryOn(name, want)
	local e = UI.findEntry(name)
	if e and (e.on == true) ~= want then pcall(e.activate) end
	return e
end
-- รอ n นาที (หยุดก่อนถ้าแผนถูกปิด หรือหมดช่วงเวลา หรือ stopFn คืน true)
local function waitMin(min, alive, stopFn)
	local t0 = os.clock()
	while alive() and os.clock() - t0 < min * 60 do
		if not UI.planInWindow() then return "window" end
		if stopFn and stopFn() then return "done" end
		UI._plan.left = min * 60 - (os.clock() - t0)
		task.wait(1)
	end
	UI._plan.left = nil
	return alive() and "ok" or "stop"
end

local function runBlock(b, alive, i)
	local k = b.key
	if k == "farm" then
		local idx
		for j, f in ipairs(type(state.farmFlows) == "table" and state.farmFlows or {}) do
			if f.name == b.name then idx = j break end
		end
		if not idx then
			sendNotification("แผนงาน", "ไม่พบลูปฟาร์ม \"" .. tostring(b.name) .. "\" ข้าม", Color3.fromRGB(255, 160, 0))
			return
		end
		if state.farmOn then entryOn(UI.FARM_TOGGLE, false) task.wait(0.3) end
		state.farmSelected = idx
		if UI.rebuildFarmList then pcall(UI.rebuildFarmList) end
		entryOn(UI.FARM_TOGGLE, true)
		local min = tonumber(b.min) or 0
		local r = waitMin(min > 0 and min or 720, alive, function() return not state.farmOn end)
		if state.farmOn then entryOn(UI.FARM_TOGGLE, false) end
		return r
	elseif k == "route" then
		entryOn("Run Route (พักจุดละ ? วิ)", true)
		local r = waitMin(math.max(tonumber(b.min) or 10, 0.1), alive, function() return not state.routeRunning end)
		entryOn("Run Route (พักจุดละ ? วิ)", false)
		return r
	elseif k == "shop" then
		for _, r in ipairs(type(state.shopRules) == "table" and state.shopRules or {}) do
			if r.name == b.name then
				if UI.shopRun then pcall(UI.shopRun, r) end
				return
			end
		end
		sendNotification("แผนงาน", "ไม่พบกฎร้านค้า \"" .. tostring(b.name) .. "\" ข้าม", Color3.fromRGB(255, 160, 0))
	elseif k == "gui" then
		for txt in string.gmatch(tostring(b.text or ""), "[^,]+") do
			txt = string.match(txt, "^%s*(.-)%s*$")
			if txt ~= "" and alive() and UI.guiClickText then
				UI.guiClickText(txt, 4)
				task.wait(0.6)
			end
		end
	elseif k == "tp" then
		local cf = wpByName(b.name)
		if typeof(cf) ~= "CFrame" then
			sendNotification("แผนงาน", "ไม่พบจุดวาร์ป \"" .. tostring(b.name) .. "\" ข้าม", Color3.fromRGB(255, 160, 0))
			return
		end
		if b.mode == "เดิน" and UI.pathWalkTo then
			UI.pathWalkTo(cf.Position, alive, {fallbackTp = true, maxT = 40})
		else
			tpTo(cf.Position)
		end
	elseif k == "preset" then
		local p = UI.findPreset and UI.findPreset(tostring(b.name or ""))
		if p then pcall(UI.applyPreset, p, true, true) else
			sendNotification("แผนงาน", "ไม่พบชุดเมนู \"" .. tostring(b.name) .. "\"", Color3.fromRGB(255, 160, 0))
		end
	elseif k == "wait" then
		return waitMin(math.max(tonumber(b.min) or 1, 0.05), alive)
	elseif k == "report" then
		if UI.dcValid and UI.dcValid(state.discordUrl) then
			UI.dcSend("📅 แผนงาน: รายงาน", nil, UI.accent(), UI.dcReportFields(), {force = true})
		else
			sendNotification("แผนงาน", "ยังไม่ได้ตั้ง Discord Webhook ข้ามขั้นนี้", Color3.fromRGB(255, 160, 0))
		end
	elseif k == "hop" then
		if not state.autoReexec or not (UI.buildReexecCode and UI.buildReexecCode()) then
			sendNotification("แผนงาน", "ย้ายเซิร์ฟไม่ได้: ต้องเปิด 'รันสคริปต์ซ้ำหลังย้ายเซิร์ฟ' ก่อน (ไม่งั้นแผนจะไม่ทำต่อ) • ข้าม", Color3.fromRGB(255, 80, 80))
			return
		end
		if state.farmOn then entryOn(UI.FARM_TOGGLE, false) end
		state.planActive = true
		state.planIdx = i + 1
		state.planRound = UI._plan.round or 1
		saveConfig(true)
		if UI.serverHop then UI.serverHop("random") end
		return waitMin(1, alive) -- ถ้ายังไม่ได้ย้ายใน 1 นาที ทำขั้นต่อไป
	elseif k == "exit" then
		state.planActive = false
		saveConfig(true)
		if UI.dcSend and state.discordOn then
			UI.dcSend("🚪 แผนงาน: ออกเกม", nil, UI.accent(), UI.dcReportFields(), {now = true})
		end
		task.wait(1)
		if UI.exitGame then UI.exitGame("แผนงานสั่งออกเกม") end
		return "stop"
	end
end

function UI.planStart(fromIdx)
	local P = UI._plan
	P.token = P.token + 1
	local my = P.token
	local plans = type(state.plans) == "table" and state.plans or {}
	local plan = plans[tonumber(state.planSel) or 1]
	local function alive() return state.planOn and P.token == my and scriptAlive end
	P.plan, P.idx, P.round = plan, fromIdx or 1, tonumber(state.planRound) or 1
	if not fromIdx then P.round = 1 end
	task.spawn(function()
		local endMsg = nil
		local wasOutside = false
		while alive() do
			if not plan or #plan.blocks == 0 then endMsg = "แผนนี้ยังไม่มีขั้นตอน" break end
			if not UI.planInWindow() then
				-- นอกช่วงเวลา: หยุดฟาร์ม/Route แล้วรอ
				if not wasOutside then
					wasOutside = true
					if state.farmOn then entryOn(UI.FARM_TOGGLE, false) end
					if state.routeRunning then entryOn("Run Route (พักจุดละ ? วิ)", false) end
					if P.ranOnce and state.planWinExit then
						state.planActive = false
						saveConfig(true)
						if UI.dcSend and state.discordOn then
							UI.dcSend("⏰ หมดเวลาแผนงาน • ออกเกม", nil, UI.accent(), UI.dcReportFields(), {now = true})
						end
						task.wait(1)
						if UI.exitGame then UI.exitGame("หมดช่วงเวลาแผนงาน") end
						return
					end
					sendNotification("📅 แผนงาน", "นอกช่วงเวลา " .. tostring(state.planWinStart) .. "-" .. tostring(state.planWinEnd) .. " • รอ...", UI.accent())
				end
				P.waiting = true
				task.wait(5)
			else
				wasOutside = false
				P.waiting = false
				P.ranOnce = true
				local i = P.idx
				if i > #plan.blocks then
					if plan.loop == false then endMsg = "ทำครบทุกขั้นแล้ว" break end
					i, P.idx = 1, 1
					P.round = P.round + 1
				end
				state.planIdx = i
				local ok, res = pcall(runBlock, plan.blocks[i], alive, i)
				if not ok then
					sendNotification("แผนงาน", "ขั้นที่ " .. i .. " ผิดพลาด: " .. tostring(res), Color3.fromRGB(255, 80, 80))
				end
				if res == "stop" then break end
				if res ~= "window" then P.idx = i + 1 end
				task.wait(0.2)
			end
		end
		if P.token == my then
			P.plan = nil
			if endMsg then sendNotification("📅 แผนงานจบ", endMsg, UI.accent()) end
			if state.planOn then
				state.planActive = false
				local e = UI.findEntry(UI.PLAN_TOGGLE)
				if e and e.on then pcall(e.activate) end
			end
		end
	end)
end
function UI.planStop()
	UI._plan.token = UI._plan.token + 1
	UI._plan.plan = nil
	if state.farmOn then entryOn(UI.FARM_TOGGLE, false) end
	if state.routeRunning then entryOn("Run Route (พักจุดละ ? วิ)", false) end
end
function UI.planStatusText()
	local P = UI._plan
	local plans = type(state.plans) == "table" and state.plans or {}
	local win = state.planWinOn and string.format(" • เวลา %s-%s", tostring(state.planWinStart), tostring(state.planWinEnd)) or ""
	if P.plan and state.planOn then
		if P.waiting then return "⏸ รอถึงช่วงเวลา" .. win end
		local b = P.plan.blocks[P.idx]
		local left = P.left and string.format(" (เหลือ %d:%02d)", math.floor(P.left / 60), math.floor(P.left % 60)) or ""
		return string.format("▶ %s • ขั้น %d/%d • รอบ %d%s\n%s", tostring(P.plan.name), math.min(P.idx, #P.plan.blocks), #P.plan.blocks, P.round or 1, left,
			b and UI.planBlockText(b) or "") .. win
	end
	local sel = plans[tonumber(state.planSel) or 1]
	return (sel and ("หยุดอยู่ • แผนที่เลือก: " .. tostring(sel.name)) or "ยังไม่มีแผน • กด 'สร้างแผนใหม่'") .. win
end
-- ทำต่อหลังย้ายเซิร์ฟ
function UI.planResume()
	if not state.planActive then return end
	task.spawn(function()
		task.wait(8)
		while scriptAlive and state.ssActive do task.wait(1) end
		if not scriptAlive or not state.planActive then return end
		local plans = type(state.plans) == "table" and state.plans or {}
		if not plans[tonumber(state.planSel) or 1] then state.planActive = false return end
		UI._plan.resumeIdx = tonumber(state.planIdx) or 1
		local e = UI.findEntry(UI.PLAN_TOGGLE)
		if e and not e.on then pcall(e.activate) end
		sendNotification("📅 แผนงาน", "ทำต่อหลังย้ายเซิร์ฟ • ขั้นที่ " .. tostring(state.planIdx), UI.accent())
	end)
end

function UI.openPlanEditor(index)
	closeOld("Phumipad_PlanEditor")
	if type(state.plans) ~= "table" then state.plans = {} end
	local src = index and state.plans[index]
	local plan = src and deepcopy(src) or {name = "แผนใหม่ " .. (#state.plans + 1), loop = true, blocks = {}}
	plan.blocks = plan.blocks or {}
	local w = UI.window("Phumipad_PlanEditor", index and "แก้แผนงาน" or "สร้างแผนงานใหม่", "📅", 350)
	local cam = Workspace.CurrentCamera
	local body = scrollBox(w.content, cam and math.clamp(cam.ViewportSize.Y - 190, 260, 560) or 420)
	local nameBox = UI.filterRow(body, "ชื่อแผน", plan.name, "เช่น ฟาร์มกลางคืน", function(v) plan.name = v end)
	local loopLbl = addSectionLabel(body, "ทำครบแล้ว: " .. ((plan.loop ~= false) and "วนใหม่" or "หยุด"))
	addPresetChips(body, {"วนใหม่", "หยุด"}, function(v)
		plan.loop = (v == "วนใหม่")
		loopLbl.Text = "ทำครบแล้ว: " .. v
	end)
	local listLbl = addSectionLabel(body, "")
	local list = holder(body)
	local editing, curType, draft, boxes = nil, "farm", {}, {}
	local setAdd
	local rebuildList, rebuildParams
	rebuildList = function()
		UI.clearChildren(list)
		listLbl.Text = string.format("ขั้นตอน (%d) • ทำจากบนลงล่าง", #plan.blocks)
		if #plan.blocks == 0 then UI.hintLabel(list, "ยังไม่มีขั้นตอน • เลือกประเภทด้านล่างแล้วกด '+ เพิ่มขั้นนี้'") end
		for i, b in ipairs(plan.blocks) do
			local row, stroke = textRow(list, i .. ". " .. UI.planBlockText(b), nil, 124)
			row.LayoutOrder = i
			if editing == i then stroke.Color = UI.accent(); stroke.Transparency = 0 end
			miniBtn(row, "▲", -126, 28, Color3.fromRGB(60, 70, 95), function()
				if i > 1 then plan.blocks[i], plan.blocks[i - 1] = plan.blocks[i - 1], plan.blocks[i]; editing = nil; rebuildList() end
			end)
			miniBtn(row, "▼", -94, 28, Color3.fromRGB(60, 70, 95), function()
				if i < #plan.blocks then plan.blocks[i], plan.blocks[i + 1] = plan.blocks[i + 1], plan.blocks[i]; editing = nil; rebuildList() end
			end)
			miniBtn(row, "แก้", -62, 30, UI.accent(), function()
				editing, curType, draft = i, b.key, deepcopy(b)
				rebuildParams()
				rebuildList()
				if setAdd then setAdd("primary", "💾  บันทึกการแก้ไขขั้นที่ " .. i) end
			end)
			miniBtn(row, "✕", -30, 26, Color3.fromRGB(235, 55, 80), function()
				table.remove(plan.blocks, i)
				editing = nil
				if setAdd then setAdd("primary", "+  เพิ่มขั้นนี้") end
				rebuildList()
			end)
		end
	end
	addSectionLabel(body, "เลือกประเภทขั้นตอน")
	local labels = {}
	for _, d in ipairs(UI.PLAN_BLOCKS) do table.insert(labels, d.icon .. " " .. d.label) end
	chipsIn(body, labels, function(v)
		for _, d in ipairs(UI.PLAN_BLOCKS) do
			if d.icon .. " " .. d.label == v then curType = d.key end
		end
		editing, draft = nil, {}
		if setAdd then setAdd("primary", "+  เพิ่มขั้นนี้") end
		rebuildParams()
		rebuildList()
	end)
	local typeLbl = addSectionLabel(body, "")
	local params = holder(body)
	rebuildParams = function()
		UI.clearChildren(params)
		boxes = {}
		local d = blockDef(curType)
		if not d then return end
		typeLbl.Text = "ตั้งค่า: " .. d.icon .. " " .. d.label .. (editing and ("  (แก้ขั้นที่ " .. editing .. ")") or "")
		draft.key = curType
		if #d.fields == 0 then UI.hintLabel(params, "ขั้นนี้ไม่ต้องตั้งค่า") end
		for _, f in ipairs(d.fields) do
			if f.t == "pick" then
				local opts = f.src()
				local lbl = addSectionLabel(params, f.label .. ": " .. tostring(draft[f.k] or "ยังไม่ได้เลือก"))
				if #opts == 0 then UI.hintLabel(params, "ยังไม่มี" .. f.label .. " • สร้างก่อนในเมนูของมัน") end
				chipsIn(params, opts, function(v)
					draft[f.k] = v
					lbl.Text = f.label .. ": " .. v
				end)
			elseif f.t == "choice" then
				if draft[f.k] == nil then draft[f.k] = f.def end
				local lbl = addSectionLabel(params, f.label .. ": " .. tostring(draft[f.k]))
				chipsIn(params, f.opts, function(v)
					draft[f.k] = v
					lbl.Text = f.label .. ": " .. v
				end)
			else
				if draft[f.k] == nil and f.def ~= nil then draft[f.k] = f.def end
				boxes[f.k] = {box = UI.filterRow(params, f.label, draft[f.k] ~= nil and tostring(draft[f.k]) or "", f.ph or "", function(v)
					draft[f.k] = (f.t == "num") and (tonumber(v) or f.def) or v
				end), t = f.t, def = f.def}
			end
		end
	end
	local _
	_, setAdd = UI.button(body, "+  เพิ่มขั้นนี้", "primary", function()
		for k, fb in pairs(boxes) do
			if fb.box and fb.box.Parent then draft[k] = (fb.t == "num") and (tonumber(fb.box.Text) or fb.def) or fb.box.Text end
		end
		draft.key = curType
		local d = blockDef(curType)
		for _, f in ipairs(d and d.fields or {}) do
			if f.t == "pick" and not draft[f.k] then
				sendNotification("แผนงาน", "เลือก" .. f.label .. "ก่อน", Color3.fromRGB(255, 160, 0))
				return
			end
		end
		if #plan.blocks >= 40 and not editing then
			sendNotification("แผนงาน", "แผนหนึ่งมีได้สูงสุด 40 ขั้น", Color3.fromRGB(255, 160, 0))
			return
		end
		if editing and plan.blocks[editing] then plan.blocks[editing] = deepcopy(draft) else table.insert(plan.blocks, deepcopy(draft)) end
		editing, draft = nil, {}
		if setAdd then setAdd("primary", "+  เพิ่มขั้นนี้") end
		rebuildParams()
		rebuildList()
	end)
	UI.hintLabel(body, "ตัวอย่าง: 🧩 เปิดชุดเมนู 'ฟาร์ม' → 🏭 ฟาร์ม 'ฟาร์มไม้' 20 นาที → 🛒 กฎ 'ขายของ' → 📲 ส่งรายงาน → 🌐 ย้ายเซิร์ฟ → วนใหม่")
	UI.buttonPair(w.content, "💾  บันทึกแผน", "primary", function()
		if nameBox and nameBox.Parent and nameBox.Text ~= "" then plan.name = nameBox.Text end
		if index and state.plans[index] then state.plans[index] = plan else
			table.insert(state.plans, plan)
			state.planSel = #state.plans
		end
		if UI.rebuildPlanList then pcall(UI.rebuildPlanList) end
		sendNotification("📅 บันทึกแผนแล้ว", string.format("%s (%d ขั้น)", tostring(plan.name), #plan.blocks), UI.accent())
		w.close()
	end, "ยกเลิก", "ghost", function() w.close() end)
	rebuildParams()
	rebuildList()
end

-- =====================================================================
-- 2) หาจุดสำคัญในแมพอัตโนมัติ
-- =====================================================================
UI.PLACE_CATS = {
	{key = "shop", icon = "🛒", label = "ร้านค้า", words = {"shop", "store", "merchant", "market", "vendor", "ร้าน", "buy"}},
	{key = "sell", icon = "💰", label = "จุดขาย", words = {"sell", "ขาย", "pawn", "trade in"}},
	{key = "npc", icon = "🧑", label = "NPC", words = {"npc", "quest", "guide", "dealer", "trader", "elder", "เควส"}},
	{key = "spawn", icon = "🏁", label = "จุดเกิด", words = {"spawn", "checkpoint", "จุดเกิด"}},
	{key = "portal", icon = "🌀", label = "พอร์ทัล/วาร์ป", words = {"portal", "teleport", "warp", "gate", "travel", "วาร์ป"}},
	{key = "bank", icon = "🏧", label = "ATM/ธนาคาร", words = {"atm", "bank", "ธนาคาร"}},
	{key = "upgrade", icon = "⬆", label = "อัปเกรด/รีเบิร์ธ", words = {"upgrade", "rebirth", "อัปเกรด", "อัพเกรด", "enchant", "forge", "craft"}},
	{key = "loot", icon = "🎁", label = "หีบ/ไข่/กล่อง", words = {"chest", "crate", "egg", "box", "gift", "reward", "หีบ", "daily"}}
}
UI._places = {list = {}, cat = "shop"}
local function catOf(text)
	text = string.lower(text)
	for _, c in ipairs(UI.PLACE_CATS) do
		for _, w in ipairs(c.words) do
			if string.find(text, w, 1, true) then return c end
		end
	end
	return nil
end
function UI.scanPlaces(onDone)
	local P = UI._places
	P.scanning = true
	task.spawn(function()
		local found = {}
		local function add(cat, name, pos, src)
			if not cat or not pos then return end
			for _, f in ipairs(found) do
				if f.cat == cat.key and (f.pos - pos).Magnitude < 15 then return end
			end
			local n = 0
			for _, f in ipairs(found) do if f.cat == cat.key then n = n + 1 end end
			if n >= 25 then return end
			table.insert(found, {cat = cat.key, icon = cat.icon, name = name, pos = pos, src = src})
		end
		local all = Workspace:GetDescendants()
		for i, d in ipairs(all) do
			if d:IsA("SpawnLocation") then
				add(UI.PLACE_CATS[4], d.Name, d.Position, "SpawnLocation")
			elseif d:IsA("ProximityPrompt") and d.Parent then
				local m = d:FindFirstAncestorOfClass("Model")
				local nm = (m and m.Parent ~= Workspace) and m.Name or d.Parent.Name
				local cat = catOf(d.ActionText .. " " .. d.ObjectText .. " " .. nm)
				if cat then add(cat, (d.ObjectText ~= "" and d.ObjectText) or nm, instPos(d.Parent), "ปุ่ม: " .. d.ActionText) end
			elseif d:IsA("Humanoid") then
				local m = d.Parent
				if m and m:IsA("Model") and not Players:GetPlayerFromCharacter(m) then
					local cat = catOf(m.Name) or UI.PLACE_CATS[3]
					add(cat, m.Name, instPos(m), "NPC")
				end
			elseif d:IsA("Model") or d:IsA("BasePart") then
				local cat = catOf(d.Name)
				if cat and not (d:IsA("BasePart") and d.Parent and d.Parent:IsA("Model") and catOf(d.Parent.Name)) then
					local isChar = d:FindFirstAncestorOfClass("Model") and Players:GetPlayerFromCharacter(d:FindFirstAncestorOfClass("Model"))
					if not isChar then add(cat, d.Name, instPos(d), d.ClassName) end
				end
			end
			if i % 4000 == 0 then task.wait() end
		end
		local root = UI.getRoot()
		for _, f in ipairs(found) do f.dist = root and (f.pos - root.Position).Magnitude or 0 end
		table.sort(found, function(a, b) return a.dist < b.dist end)
		P.list = found
		P.scanning = false
		if onDone then pcall(onDone) end
	end)
end
local function hasWaypointNear(pos)
	for _, cf in pairs(state.savedPositions) do
		if typeof(cf) == "CFrame" and (cf.Position - pos).Magnitude < 8 then return true end
	end
	return false
end
local function saveAsWaypoint(f)
	if hasWaypointNear(f.pos) then return false end
	if UI.addWaypoint then
		UI.addWaypoint(f.icon .. " " .. f.name, CFrame.new(f.pos + Vector3.new(0, 3, 0)))
		return true
	end
	return false
end
function UI.openPlaces()
	closeOld("Phumipad_Places")
	local P = UI._places
	local w = UI.window("Phumipad_Places", "จุดสำคัญในแมพ", "🗺", 350)
	local info = addSectionLabel(w.content, "กำลังสแกน...")
	info.TextWrapped = true
	info.AutomaticSize = Enum.AutomaticSize.Y
	local catLabels = {"ทั้งหมด"}
	for _, c in ipairs(UI.PLACE_CATS) do table.insert(catLabels, c.icon .. " " .. c.label) end
	local refresh
	chipsIn(w.content, catLabels, function(v)
		P.cat = "all"
		for _, c in ipairs(UI.PLACE_CATS) do if c.icon .. " " .. c.label == v then P.cat = c.key end end
		if refresh then refresh() end
	end)
	local cam = Workspace.CurrentCamera
	local list = scrollBox(w.content, cam and math.clamp(cam.ViewportSize.Y - 420, 120, 320) or 220)
	local function shown()
		local out = {}
		for _, f in ipairs(P.list) do
			if P.cat == "all" or f.cat == P.cat then table.insert(out, f) end
		end
		return out
	end
	refresh = function()
		if not list.Parent then return end
		UI.clearChildren(list)
		local items = shown()
		local counts = {}
		for _, f in ipairs(P.list) do counts[f.cat] = (counts[f.cat] or 0) + 1 end
		local parts = {}
		for _, c in ipairs(UI.PLACE_CATS) do
			if counts[c.key] then table.insert(parts, c.icon .. counts[c.key]) end
		end
		info.Text = P.scanning and "กำลังสแกน..." or (#P.list == 0 and "ไม่เจอจุดสำคัญจากชื่อวัตถุ • เกมนี้อาจตั้งชื่อแปลก ลองใช้ 🗂 Explorer"
			or ("เจอ " .. #P.list .. " จุด • " .. table.concat(parts, "  ")))
		for i, f in ipairs(items) do
			if i > 120 then break end
			local row = textRow(list, f.icon .. " " .. f.name, string.format("%dm • %s%s", math.floor(f.dist or 0), f.src, hasWaypointNear(f.pos) and " • ✓ มีจุดวาร์ปแล้ว" or ""), 70)
			row.LayoutOrder = i
			miniBtn(row, "ไป", -68, 32, UI.accent(), function() tpTo(f.pos) end)
			miniBtn(row, "+", -32, 26, Color3.fromRGB(60, 70, 95), function()
				if saveAsWaypoint(f) then
					sendNotification("จุดสำคัญ", "บันทึก \"" .. f.name .. "\" เป็นจุดวาร์ปแล้ว", UI.accent())
					refresh()
				else
					sendNotification("จุดสำคัญ", "มีจุดวาร์ปตรงนี้อยู่แล้ว", Color3.fromRGB(255, 160, 0))
				end
			end)
		end
	end
	UI.buttonPair(w.content, "⟳ สแกนใหม่", "ghost", function()
		info.Text = "กำลังสแกน..."
		UI.scanPlaces(refresh)
	end, "💾 บันทึกทั้งหมดที่แสดง", "primary", function()
		local n = 0
		for i, f in ipairs(shown()) do
			if i > 20 then break end
			if saveAsWaypoint(f) then n = n + 1 end
		end
		sendNotification("🗺 จุดสำคัญ", string.format("เพิ่มจุดวาร์ปใหม่ %d จุด (ข้ามที่มีอยู่แล้ว) • สูงสุด 20 ต่อครั้ง", n), UI.accent())
		refresh()
	end)
	UI.hintLabel(w.content, "หาจากชื่อวัตถุ ข้อความปุ่ม E และ NPC (โมเดลที่มี Humanoid แต่ไม่ใช่ผู้เล่น) • จุดที่ห่างกันไม่ถึง 15 studs นับเป็นจุดเดียว • ใช้จุดที่บันทึกต่อใน Route / Auto Farm / Auto Shop / แผนงานได้ทันที")
	if #P.list == 0 then UI.scanPlaces(refresh) else refresh() end
end

-- =====================================================================
-- 5) จัดการกระเป๋า
-- =====================================================================
UI.INV_TOGGLE = "ถือของดีสุดอัตโนมัติ (ตามลำดับ)"
UI._inv = {gained = {}, seen = setmetatable({}, {__mode = "k"}), ignoreUntil = 0}
function UI.invTools()
	local items = {}
	local equipped = nil
	local char = player.Character
	if char then
		for _, t in ipairs(char:GetChildren()) do
			if t:IsA("Tool") then table.insert(items, {tool = t, eq = true}); equipped = t end
		end
	end
	local bp = player:FindFirstChildOfClass("Backpack")
	if bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") then table.insert(items, {tool = t, eq = false}) end
		end
	end
	return items, equipped
end
local function priorityList()
	local list = {}
	for w in string.gmatch(string.lower(tostring(state.invPriority or "")), "[^,]+") do
		w = string.match(w, "^%s*(.-)%s*$")
		if w ~= "" then table.insert(list, w) end
	end
	return list
end
local function rankOf(tool, plist)
	local n = string.lower(tool.Name)
	for i, w in ipairs(plist) do
		if string.find(n, w, 1, true) then return i end
	end
	return math.huge
end
-- นับของที่ได้มาใหม่ในรอบนี้
local function watchBackpack(bp)
	if not bp then return end
	for _, t in ipairs(bp:GetChildren()) do UI._inv.seen[t] = true end
	table.insert(UI._inv.conns, bp.ChildAdded:Connect(function(t)
		if not t:IsA("Tool") or UI._inv.seen[t] then return end
		UI._inv.seen[t] = true
		if os.clock() < UI._inv.ignoreUntil then return end
		UI._inv.gained[t.Name] = (UI._inv.gained[t.Name] or 0) + 1
	end))
end
UI._inv.conns = {}
watchBackpack(player:FindFirstChildOfClass("Backpack"))
table.insert(UI._inv.conns, player.CharacterAdded:Connect(function(char)
	UI._inv.ignoreUntil = os.clock() + 4 -- ของที่เกมแจกคืนตอนเกิดใหม่ ไม่นับ
	task.wait(0.5)
	watchBackpack(player:FindFirstChildOfClass("Backpack"))
	for _, t in ipairs(char:GetChildren()) do if t:IsA("Tool") then UI._inv.seen[t] = true end end
end))
-- ถือของดีสุด + เตือนกระเป๋าเต็ม
task.spawn(function()
	local warned = false
	while scriptAlive do
		task.wait(1)
		local items, equipped = UI.invTools()
		if state.invAutoEquip and not state.farmOn and not (UI._farmHold and UI._farmHold > 0) then
			local plist = priorityList()
			if #plist > 0 then
				local best, bestR = nil, math.huge
				for _, it in ipairs(items) do
					local r = rankOf(it.tool, plist)
					if r < bestR then best, bestR = it.tool, r end
				end
				local curR = equipped and rankOf(equipped, plist) or math.huge
				if best and bestR < curR then
					local _, hum = UI.getRoot()
					if hum and hum.Health > 0 then pcall(function() hum:EquipTool(best) end) end
				end
			end
		end
		local limit = tonumber(state.invWarnAt) or 0
		if limit > 0 then
			if #items >= limit and not warned then
				warned = true
				sendNotification("🎒 กระเป๋าใกล้เต็ม", string.format("มีของ %d ชิ้น (เตือนที่ %d)", #items, limit), Color3.fromRGB(255, 160, 0))
				if UI.dcSend and state.discordOn then
					UI.dcSend("🎒 กระเป๋าใกล้เต็ม", string.format("มีของ %d ชิ้น", #items), Color3.fromRGB(255, 160, 0))
				end
			elseif #items < limit then
				warned = false
			end
		end
	end
end)
function UI.openInventory()
	closeOld("Phumipad_Inventory")
	local w = UI.window("Phumipad_Inventory", "กระเป๋า", "🎒", 340)
	local info = addSectionLabel(w.content, "")
	info.TextWrapped = true
	info.AutomaticSize = Enum.AutomaticSize.Y
	local cam = Workspace.CurrentCamera
	local list = scrollBox(w.content, cam and math.clamp(cam.ViewportSize.Y - 300, 140, 380) or 260)
	local function refresh()
		if not list.Parent then return end
		local keep = list.CanvasPosition
		UI.clearChildren(list)
		local items = UI.invTools()
		local groups, order = {}, {}
		for _, it in ipairs(items) do
			local g = groups[it.tool.Name]
			if not g then
				g = {name = it.tool.Name, n = 0, eq = false, tool = it.tool, tip = it.tool.ToolTip}
				groups[it.tool.Name] = g
				table.insert(order, g)
			end
			g.n = g.n + 1
			if it.eq then g.eq = true end
		end
		local plist = priorityList()
		table.sort(order, function(a, b)
			local ra, rb = rankOf(a.tool, plist), rankOf(b.tool, plist)
			if ra ~= rb then return ra < rb end
			return a.name < b.name
		end)
		local gainedTotal, gp = 0, {}
		for nm, c in pairs(UI._inv.gained) do
			gainedTotal = gainedTotal + c
			table.insert(gp, nm .. " +" .. c)
		end
		info.Text = string.format("ทั้งหมด %d ชิ้น • %d ชนิด%s", #items, #order,
			gainedTotal > 0 and ("\nได้มารอบนี้: " .. table.concat(gp, ", ")) or "")
		for i, g in ipairs(order) do
			local r = rankOf(g.tool, plist)
			local row = textRow(list, (g.eq and "✋ " or "") .. g.name .. (g.n > 1 and ("  ×" .. g.n) or ""),
				(r < math.huge and ("อันดับ " .. r .. " • ") or "") .. ((g.tip or "") ~= "" and g.tip or "Tool"), 104)
			row.LayoutOrder = i
			miniBtn(row, g.eq and "เก็บ" or "ถือ", -102, 40, UI.accent(), function()
				local _, hum = UI.getRoot()
				if not hum then return end
				if g.eq then pcall(function() hum:UnequipTools() end) else
					local tool = nil
					for _, it in ipairs(UI.invTools()) do if it.tool.Name == g.name then tool = it.tool break end end
					if tool then pcall(function() hum:EquipTool(tool) end) end
				end
				task.wait(0.15)
				refresh()
			end)
			miniBtn(row, "+ลำดับ", -58, 54, Color3.fromRGB(60, 70, 95), function()
				local cur = tostring(state.invPriority or "")
				for _, wd in ipairs(priorityList()) do
					if wd == string.lower(g.name) then
						sendNotification("กระเป๋า", "อยู่ในลำดับแล้ว", Color3.fromRGB(255, 160, 0))
						return
					end
				end
				state.invPriority = (cur == "") and g.name or (cur .. ", " .. g.name)
				local box = UI.filterBoxes and UI.filterBoxes["ลำดับของที่อยากถือ (ดีสุดก่อน)"]
				if box and box.Parent then box.Text = state.invPriority end
				sendNotification("กระเป๋า", "เพิ่ม \"" .. g.name .. "\" ต่อท้ายลำดับแล้ว", UI.accent())
				refresh()
			end)
		end
		if #order == 0 then UI.hintLabel(list, "กระเป๋าว่าง") end
		list.CanvasPosition = keep
	end
	UI.buttonPair(w.content, "⟳ รีเฟรช", "ghost", refresh, "ล้างตัวนับที่ได้มา", "ghost", function()
		UI._inv.gained = {}
		refresh()
	end)
	refresh()
	task.spawn(function()
		while w.gui.Parent do
			task.wait(2)
			refresh()
		end
	end)
end
end

-- =========================================================================
-- ============ v3.18: แผนที่เต็มจอ • เข็มทิศนำทาง ============================
-- =========================================================================
do
local H = UI.H
local flat, instPos, tpTo, closeOld = H.flat, H.instPos, H.tpTo, H.closeOld

-- =====================================================================
-- 2) เข็มทิศนำทาง
-- =====================================================================
UI._nav = {}
local function navPos()
	local N = UI._nav
	if N.inst then
		if not N.inst.Parent then return nil end
		return instPos(N.inst)
	end
	return N.pos
end
function UI.navStop(silent)
	local N = UI._nav
	N.token = (N.token or 0) + 1
	N.pos, N.inst, N.name = nil, nil, nil
	if N.gui then pcall(function() N.gui:Destroy() end) end
	if N.beam then pcall(function() N.beam:Destroy() end) end
	N.gui, N.beam = nil, nil
	if not silent then sendNotification("🧭 นำทาง", "หยุดนำทางแล้ว", UI.accent()) end
end
-- target = Vector3 หรือ Instance (ตามวัตถุที่ขยับได้)
function UI.navTo(name, target)
	UI.navStop(true)
	local N = UI._nav
	N.token = (N.token or 0) + 1
	local my = N.token
	N.name = tostring(name or "เป้าหมาย")
	if typeof(target) == "Instance" then N.inst = target else N.pos = target end
	if not navPos() then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = "Phumipad_Compass"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 14
	gui.IgnoreGuiInset = true
	safeParentGui(gui)
	N.gui = gui
	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0, 58)
	box.Size = UDim2.new(0, 200, 0, 64)
	box.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	box.BackgroundTransparency = 0.25
	box.Active = true
	box.Parent = gui
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 14)
	local st = Instance.new("UIStroke")
	st.Color = UI.accent()
	st.Transparency = 0.3
	st.Parent = box
	local arrow = Instance.new("TextLabel")
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.new(0, 34, 0.5, 0)
	arrow.Size = UDim2.new(0, 44, 0, 44)
	arrow.BackgroundTransparency = 1
	arrow.Text = "▲"
	arrow.Font = Enum.Font.GothamBlack
	arrow.TextSize = 34
	arrow.TextColor3 = UI.accent()
	arrow.Parent = box
	local nameL = Instance.new("TextLabel")
	nameL.Position = UDim2.new(0, 62, 0, 9)
	nameL.Size = UDim2.new(1, -92, 0, 20)
	nameL.BackgroundTransparency = 1
	nameL.Text = N.name
	nameL.Font = Enum.Font.GothamBold
	nameL.TextSize = 13
	nameL.TextColor3 = Color3.fromRGB(235, 242, 255)
	nameL.TextXAlignment = Enum.TextXAlignment.Left
	nameL.TextTruncate = Enum.TextTruncate.AtEnd
	nameL.Parent = box
	local distL = nameL:Clone()
	distL.Position = UDim2.new(0, 62, 0, 32)
	distL.Font = Enum.Font.GothamMedium
	distL.TextSize = 12
	distL.TextColor3 = Color3.fromRGB(150, 165, 195)
	distL.Text = ""
	distL.Parent = box
	local x = Instance.new("TextButton")
	x.AnchorPoint = Vector2.new(1, 0)
	x.Position = UDim2.new(1, -6, 0, 6)
	x.Size = UDim2.new(0, 22, 0, 22)
	x.BackgroundTransparency = 1
	x.Text = "✕"
	x.Font = Enum.Font.GothamBold
	x.TextSize = 14
	x.TextColor3 = Color3.fromRGB(150, 165, 195)
	x.Parent = box
	x.MouseButton1Click:Connect(function() UI.navStop() end)
	makeDraggable(box, box)
	-- เสาแสงที่เป้าหมาย (มองเห็นจากไกลๆ)
	if state.navBeam ~= false then
		local p = Instance.new("Part")
		p.Name = "PhumipadNavBeam"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = UI.accent()
		p.Transparency = 0.55
		p.Size = Vector3.new(0.6, 120, 0.6)
		p.Parent = Workspace
		N.beam = p
	end
	task.spawn(function()
		while scriptAlive and N.token == my and gui.Parent do
			local pos = navPos()
			local root = UI.getRoot()
			local cam = Workspace.CurrentCamera
			if not pos then
				sendNotification("🧭 นำทาง", "เป้าหมาย \"" .. N.name .. "\" หายไปแล้ว", Color3.fromRGB(255, 160, 0))
				UI.navStop(true)
				break
			end
			if N.beam then N.beam.CFrame = CFrame.new(pos + Vector3.new(0, 58, 0)) end
			if root and cam then
				local d = pos - root.Position
				local dist = d.Magnitude
				local look = flat(cam.CFrame.LookVector)
				local dir = flat(d)
				if look.Magnitude > 0.01 and dir.Magnitude > 0.01 then
					look, dir = look.Unit, dir.Unit
					local ang = math.deg(math.atan2(look.X * dir.Z - look.Z * dir.X, look.X * dir.X + look.Z * dir.Z))
					arrow.Rotation = ang
				end
				local dy = math.floor(d.Y)
				distL.Text = string.format("%d studs%s", math.floor(dist), math.abs(dy) > 8 and (dy > 0 and string.format(" • สูงขึ้น %d", dy) or string.format(" • ต่ำลง %d", -dy)) or "")
				local near = dist < 8
				arrow.TextColor3 = near and Color3.fromRGB(0, 230, 140) or UI.accent()
				st.Color = arrow.TextColor3
				if near and not N.arrived then
					N.arrived = true
					sendNotification("🧭 ถึงแล้ว", N.name, Color3.fromRGB(0, 230, 140))
					if state.navAutoStop ~= false then
						task.delay(1.5, function() if N.token == my then UI.navStop(true) end end)
					end
				elseif not near and dist > 14 then
					N.arrived = false
				end
			end
			task.wait(0.05)
		end
	end)
	sendNotification("🧭 นำทางไป", N.name, UI.accent())
end

-- =====================================================================
-- 1) แผนที่เต็มจอ
-- =====================================================================
UI._bigmap = {}
local LAYERS = {
	{key = "outline", label = "🧱 โครงแมพ"},
	{key = "wp", label = "📍 จุดวาร์ป"},
	{key = "players", label = "👥 ผู้เล่น"},
	{key = "heat", label = "🔥 จุดร้อน"},
	{key = "places", label = "🗺 จุดสำคัญ"},
	{key = "loot", label = "🎯 ของที่เจอ"}
}
local function layerOn(k)
	if type(state.mapLayers) ~= "table" then state.mapLayers = {} end
	return state.mapLayers[k] ~= false
end
-- เก็บ Part ใหญ่ๆ ไว้วาดเป็นโครงแมพ
local function collectOutline()
	local parts = {}
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart") and d.Anchored and d.Transparency < 0.9 and not d:IsA("Terrain") then
			local area = d.Size.X * d.Size.Z
			if area >= 40 and d.Size.Y < 400 and not H.inCharacter(d) and d.Name ~= "PhumipadNavBeam" then
				table.insert(parts, {p = d, a = area})
			end
		end
	end
	table.sort(parts, function(a, b) return a.a > b.a end)
	local out = {}
	for i = 1, math.min(450, #parts) do out[i] = parts[i].p end
	return out
end

function UI.openBigMap()
	closeOld("Phumipad_BigMap")
	local M = UI._bigmap
	M.token = (M.token or 0) + 1
	local my = M.token
	local root0 = UI.getRoot()
	M.cx = M.cx or (root0 and root0.Position.X or 0)
	M.cz = M.cz or (root0 and root0.Position.Z or 0)
	M.scale = M.scale or 1
	M.follow = (M.follow ~= false)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Phumipad_BigMap"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.IgnoreGuiInset = true
	safeParentGui(gui)
	local win = Instance.new("Frame")
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	win.Position = UDim2.new(0.5, 0, 0.5, 0)
	win.Size = UDim2.new(0.94, 0, 0.9, 0)
	win.BackgroundColor3 = Color3.fromRGB(12, 16, 26)
	win.BackgroundTransparency = 0.05
	win.Active = true
	win.Parent = gui
	Instance.new("UICorner", win).CornerRadius = UDim.new(0, 14)
	local ws = Instance.new("UIStroke")
	ws.Color = UI.accent()
	ws.Transparency = 0.4
	ws.Parent = win
	-- แถบบน
	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, 0, 0, 40)
	bar.BackgroundTransparency = 1
	bar.Parent = win
	local title = Instance.new("TextLabel")
	title.Position = UDim2.new(0, 12, 0, 0)
	title.Size = UDim2.new(0.4, 0, 1, 0)
	title.BackgroundTransparency = 1
	title.Text = "🗺 แผนที่"
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 15
	title.TextColor3 = Color3.fromRGB(235, 242, 255)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Parent = bar
	local function barBtn(text, x, w, fn)
		local b = Instance.new("TextButton")
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, x, 0.5, 0)
		b.Size = UDim2.new(0, w, 0, 28)
		b.BackgroundColor3 = Color3.fromRGB(32, 40, 58)
		b.Text = text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 13
		b.TextColor3 = Color3.fromRGB(235, 242, 255)
		b.AutoButtonColor = true
		b.Parent = bar
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
		b.MouseButton1Click:Connect(fn)
		return b
	end
	local followBtn
	barBtn("✕", -8, 32, function()
		M.token = M.token + 1
		gui:Destroy()
	end)
	barBtn("+", -46, 32, function() M.scale = math.clamp(M.scale * 1.5, 0.02, 12); M.dirty = true end)
	barBtn("−", -84, 32, function() M.scale = math.clamp(M.scale / 1.5, 0.02, 12); M.dirty = true end)
	followBtn = barBtn("", -122, 74, function()
		M.follow = not M.follow
		M.dirty = true
	end)
	-- ชิปเลเยอร์
	local chips = Instance.new("Frame")
	chips.Position = UDim2.new(0, 8, 0, 40)
	chips.Size = UDim2.new(1, -16, 0, 26)
	chips.BackgroundTransparency = 1
	chips.Parent = win
	local cl = Instance.new("UIListLayout")
	cl.FillDirection = Enum.FillDirection.Horizontal
	cl.Padding = UDim.new(0, 5)
	cl.Parent = chips
	local chipBtns = {}
	local function paintChips()
		for k, b in pairs(chipBtns) do
			local on = layerOn(k)
			b.BackgroundColor3 = on and UI.accent() or Color3.fromRGB(32, 40, 58)
			b.TextTransparency = on and 0 or 0.4
		end
	end
	for _, L in ipairs(LAYERS) do
		local b = Instance.new("TextButton")
		b.AutomaticSize = Enum.AutomaticSize.X
		b.Size = UDim2.new(0, 0, 1, 0)
		b.Text = "  " .. L.label .. "  "
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
		b.AutoButtonColor = false
		b.Parent = chips
		Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
		chipBtns[L.key] = b
		b.MouseButton1Click:Connect(function()
			state.mapLayers[L.key] = not layerOn(L.key)
			paintChips()
			M.dirty = true
		end)
	end
	layerOn("wp")
	paintChips()
	-- พื้นที่แผนที่
	local area = Instance.new("Frame")
	area.Position = UDim2.new(0, 8, 0, 72)
	area.Size = UDim2.new(1, -16, 1, -80)
	area.BackgroundColor3 = Color3.fromRGB(18, 23, 36)
	area.ClipsDescendants = true
	area.Active = true
	area.Parent = win
	Instance.new("UICorner", area).CornerRadius = UDim.new(0, 10)
	local outlineLayer = Instance.new("Frame")
	outlineLayer.Size = UDim2.new(1, 0, 1, 0)
	outlineLayer.BackgroundTransparency = 1
	outlineLayer.Parent = area
	local markLayer = outlineLayer:Clone()
	markLayer.Parent = area
	local scaleL = Instance.new("TextLabel")
	scaleL.AnchorPoint = Vector2.new(0, 1)
	scaleL.Position = UDim2.new(0, 8, 1, -6)
	scaleL.Size = UDim2.new(0, 220, 0, 16)
	scaleL.BackgroundTransparency = 1
	scaleL.Font = Enum.Font.GothamMedium
	scaleL.TextSize = 11
	scaleL.TextColor3 = Color3.fromRGB(150, 165, 195)
	scaleL.TextXAlignment = Enum.TextXAlignment.Left
	scaleL.ZIndex = 5
	scaleL.Parent = area
	local north = scaleL:Clone()
	north.AnchorPoint = Vector2.new(1, 0)
	north.Position = UDim2.new(1, -8, 0, 6)
	north.Size = UDim2.new(0, 60, 0, 16)
	north.TextXAlignment = Enum.TextXAlignment.Right
	north.Text = "▲ เหนือ"
	north.Parent = area

	local function W2S(x, z)
		local s = area.AbsoluteSize
		return (x - M.cx) * M.scale + s.X / 2, (z - M.cz) * M.scale + s.Y / 2
	end
	local function S2W(px, py)
		local s = area.AbsoluteSize
		return (px - s.X / 2) / M.scale + M.cx, (py - s.Y / 2) / M.scale + M.cz
	end

	-- โครงแมพ
	local outlineParts = collectOutline()
	local outlineFrames = {}
	local function drawOutline()
		for i, p in ipairs(outlineParts) do
			local f = outlineFrames[i]
			if not f then
				f = Instance.new("Frame")
				f.AnchorPoint = Vector2.new(0.5, 0.5)
				f.BorderSizePixel = 0
				f.Parent = outlineLayer
				outlineFrames[i] = f
			end
			if p.Parent and layerOn("outline") then
				local x, y = W2S(p.Position.X, p.Position.Z)
				local _, ry = p.CFrame:ToOrientation()
				f.Position = UDim2.new(0, x, 0, y)
				f.Size = UDim2.new(0, math.max(1, p.Size.X * M.scale), 0, math.max(1, p.Size.Z * M.scale))
				f.Rotation = -math.deg(ry)
				local c = p.Color
				f.BackgroundColor3 = Color3.new(c.R * 0.45 + 0.08, c.G * 0.45 + 0.1, c.B * 0.45 + 0.14)
				f.BackgroundTransparency = 0.35
				f.Visible = true
			else
				f.Visible = false
			end
		end
	end

	-- จุดต่างๆ (ใช้ซ้ำ ไม่สร้างใหม่ทุกรอบ)
	local pool, used = {}, 0
	local function mark(x, z, color, size, text, kind, data)
		used = used + 1
		local m = pool[used]
		if not m then
			m = Instance.new("Frame")
			m.AnchorPoint = Vector2.new(0.5, 0.5)
			m.BorderSizePixel = 0
			m.ZIndex = 3
			m.Parent = markLayer
			Instance.new("UICorner", m).CornerRadius = UDim.new(1, 0)
			local st = Instance.new("UIStroke")
			st.Color = Color3.fromRGB(10, 14, 24)
			st.Thickness = 1.5
			st.Parent = m
			local t = Instance.new("TextLabel")
			t.Name = "L"
			t.AnchorPoint = Vector2.new(0.5, 0)
			t.Position = UDim2.new(0.5, 0, 1, 2)
			t.Size = UDim2.new(0, 140, 0, 14)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.GothamBold
			t.TextSize = 10
			t.TextColor3 = Color3.fromRGB(235, 242, 255)
			t.TextStrokeTransparency = 0.3
			t.ZIndex = 4
			t.Parent = m
			local a = Instance.new("TextLabel")
			a.Name = "A"
			a.AnchorPoint = Vector2.new(0.5, 0.5)
			a.Position = UDim2.new(0.5, 0, 0.5, 0)
			a.Size = UDim2.new(0, 22, 0, 22)
			a.BackgroundTransparency = 1
			a.Text = "▲"
			a.Font = Enum.Font.GothamBlack
			a.TextSize = 16
			a.TextColor3 = Color3.fromRGB(255, 255, 255)
			a.ZIndex = 5
			a.Parent = m
			pool[used] = m
		end
		local px, py = W2S(x, z)
		m.Position = UDim2.new(0, px, 0, py)
		m.Size = UDim2.new(0, size, 0, size)
		m.BackgroundColor3 = color
		m.BackgroundTransparency = (kind == "me") and 1 or 0
		m.UIStroke.Enabled = kind ~= "me"
		m.L.Text = text or ""
		m.L.Visible = text ~= nil and (M.scale >= 0.35 or kind == "me" or kind == "wp")
		m.A.Visible = kind == "me"
		m.Visible = true
		m:SetAttribute("kind", kind)
		M.hits[used] = {x = x, z = z, px = px, py = py, text = text, kind = kind, data = data}
		return m
	end

	local function drawMarks()
		used = 0
		M.hits = {}
		local root = UI.getRoot()
		if layerOn("heat") and UI.heatTop then
			local top = UI.heatTop(30)
			local maxG = top[1] and top[1].g or 1
			for i, c in ipairs(top) do
				local r = c.g / maxG
				mark(c.x, c.z, Color3.fromRGB(255, 215, 0):Lerp(Color3.fromRGB(255, 50, 60), r), 8 + r * 10, i <= 5 and ("🔥" .. i) or nil, "heat", c)
			end
		end
		if layerOn("places") and UI._places and UI._places.list then
			for i, f in ipairs(UI._places.list) do
				if i > 80 then break end
				mark(f.pos.X, f.pos.Z, Color3.fromRGB(0, 200, 140), 9, f.icon .. " " .. f.name, "place", f)
			end
		end
		if layerOn("loot") and type(state.sniperLog) == "table" then
			local now = os.time()
			for i, e in ipairs(state.sniperLog) do
				if i > 40 then break end
				if now - (e.t or 0) < 1800 then
					mark(e.x, e.z, Color3.fromRGB(255, 175, 25), 9, "🎯 " .. tostring(e.n), "loot", e)
				end
			end
		end
		if layerOn("wp") then
			for i, cf in pairs(state.savedPositions) do
				if typeof(cf) == "CFrame" then
					mark(cf.Position.X, cf.Position.Z, Color3.fromRGB(60, 140, 255), 11, "📍 " .. tostring(state.savedNames[i] or ("Spot " .. i)), "wp", cf)
				end
			end
		end
		if layerOn("players") then
			for _, p in ipairs(Players:GetPlayers()) do
				local r = p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if r then
					mark(r.Position.X, r.Position.Z, p.Team and p.TeamColor.Color or Color3.fromRGB(255, 90, 105), 9, p.DisplayName, "player", p)
				end
			end
		end
		local nav = UI._nav and (UI._nav.inst and UI._nav.inst.Parent and instPos(UI._nav.inst) or UI._nav.pos)
		if nav then mark(nav.X, nav.Z, Color3.fromRGB(0, 230, 140), 14, "🧭 " .. tostring(UI._nav.name), "nav", nav) end
		if root then
			local me = mark(root.Position.X, root.Position.Z, Color3.new(1, 1, 1), 22, "ฉัน", "me")
			local lv = root.CFrame.LookVector
			me.A.Rotation = math.deg(math.atan2(lv.X, -lv.Z))
			me.A.TextColor3 = UI.accent()
		end
		for i = used + 1, #pool do pool[i].Visible = false end
	end

	-- ลากเลื่อน / แตะเลือก / ล้อเมาส์ซูม
	local popup
	local function closePopup() if popup then popup:Destroy() popup = nil end end
	local function openPopup(px, py, wx, wz, label, target)
		closePopup()
		local root = UI.getRoot()
		local wy = root and root.Position.Y or 0
		if typeof(target) == "Vector3" then wy = target.Y end
		if typeof(target) ~= "Vector3" and typeof(target) ~= "Instance" then
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = {player.Character}
			local hit = Workspace:Raycast(Vector3.new(wx, 2000, wz), Vector3.new(0, -4000, 0), rp)
			if hit then wy = hit.Position.Y + 0.5 end
		end
		local pos = Vector3.new(wx, wy, wz)
		popup = Instance.new("Frame")
		popup.Size = UDim2.new(0, 150, 0, 120)
		local s = area.AbsoluteSize
		popup.Position = UDim2.new(0, math.clamp(px + 10, 4, s.X - 154), 0, math.clamp(py - 20, 4, s.Y - 124))
		popup.BackgroundColor3 = Color3.fromRGB(24, 30, 46)
		popup.ZIndex = 10
		popup.Parent = area
		Instance.new("UICorner", popup).CornerRadius = UDim.new(0, 10)
		local ps = Instance.new("UIStroke")
		ps.Color = UI.accent()
		ps.Parent = popup
		local t = Instance.new("TextLabel")
		t.Position = UDim2.new(0, 8, 0, 4)
		t.Size = UDim2.new(1, -16, 0, 18)
		t.BackgroundTransparency = 1
		t.Text = label or string.format("%.0f, %.0f", wx, wz)
		t.Font = Enum.Font.GothamBold
		t.TextSize = 11
		t.TextColor3 = Color3.fromRGB(235, 242, 255)
		t.TextTruncate = Enum.TextTruncate.AtEnd
		t.ZIndex = 11
		t.Parent = popup
		local function pbtn(text, i, fn)
			local b = Instance.new("TextButton")
			b.Position = UDim2.new(0, 8, 0, 24 + (i - 1) * 31)
			b.Size = UDim2.new(1, -16, 0, 27)
			b.BackgroundColor3 = (i == 1) and UI.accent() or Color3.fromRGB(40, 50, 72)
			b.Text = text
			b.Font = Enum.Font.GothamBold
			b.TextSize = 12
			b.TextColor3 = Color3.fromRGB(255, 255, 255)
			b.ZIndex = 11
			b.Parent = popup
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
			b.MouseButton1Click:Connect(function()
				closePopup()
				fn()
			end)
		end
		pbtn("⚡ วาร์ปไป", 1, function() tpTo(typeof(target) == "Instance" and instPos(target) or pos) end)
		pbtn("🚶 เดินไป (หาทาง)", 2, function()
			task.spawn(function()
				if UI.pathWalkTo then UI.pathWalkTo(typeof(target) == "Instance" and instPos(target) or pos, nil, {maxT = 60}) end
			end)
		end)
		pbtn("🧭 นำทาง (เข็มทิศ)", 3, function()
			UI.navTo(label or "จุดบนแผนที่", typeof(target) == "Instance" and target or pos)
		end)
	end
	local drag
	area.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			drag = {start = input.Position, cx = M.cx, cz = M.cz, t = os.clock(), moved = false, input = input}
		end
	end)
	local conns = {}
	table.insert(conns, UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel and gui.Parent then
			local mp = UserInputService:GetMouseLocation()
			local ap, as = area.AbsolutePosition, area.AbsoluteSize
			if mp.X >= ap.X and mp.X <= ap.X + as.X and mp.Y >= ap.Y and mp.Y <= ap.Y + as.Y then
				M.scale = math.clamp(M.scale * (input.Position.Z > 0 and 1.25 or 0.8), 0.02, 12)
				M.dirty = true
			end
		elseif drag and (input.UserInputType == Enum.UserInputType.MouseMovement or input == drag.input) then
			local d = input.Position - drag.start
			if d.Magnitude > 8 then
				drag.moved = true
				M.follow = false
				M.cx = drag.cx - d.X / M.scale
				M.cz = drag.cz - d.Y / M.scale
				M.dirty = true
			end
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if not drag then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input ~= drag.input then return end
		local d = drag
		drag = nil
		if d.moved or os.clock() - d.t > 0.5 then return end
		local ap = area.AbsolutePosition
		local px, py = d.start.X - ap.X, d.start.Y - ap.Y
		if popup then closePopup() return end
		-- แตะใกล้จุดไหน เลือกจุดนั้น
		local best, bestD = nil, 16
		for _, h in pairs(M.hits or {}) do
			if h.kind ~= "me" then
				local dd = math.sqrt((h.px - px) ^ 2 + (h.py - py) ^ 2)
				if dd < bestD then best, bestD = h, dd end
			end
		end
		if best then
			local target = nil
			if best.kind == "player" then
				target = best.data.Character and best.data.Character:FindFirstChild("HumanoidRootPart")
			elseif best.kind == "wp" then target = best.data.Position
			elseif best.kind == "place" then target = best.data.pos
			elseif best.kind == "heat" then target = Vector3.new(best.data.x, best.data.y, best.data.z)
			elseif best.kind == "loot" then target = Vector3.new(best.data.x, best.data.y, best.data.z)
			elseif best.kind == "nav" then target = best.data end
			openPopup(best.px, best.py, best.x, best.z, best.text, target)
		else
			local wx, wz = S2W(px, py)
			openPopup(px, py, wx, wz, nil, nil)
		end
	end))

	M.dirty = true
	task.spawn(function()
		local tick = 0
		while scriptAlive and M.token == my and gui.Parent do
			local root = UI.getRoot()
			if M.follow and root then
				if math.abs(root.Position.X - M.cx) > 0.5 or math.abs(root.Position.Z - M.cz) > 0.5 then
					M.cx, M.cz = root.Position.X, root.Position.Z
					M.dirty = true
				end
			end
			if M.dirty then
				M.dirty = false
				drawOutline()
				if popup then closePopup() end
			end
			tick = tick + 1
			drawMarks()
			followBtn.Text = M.follow and "◎ ตามฉัน" or "○ ตามฉัน"
			followBtn.BackgroundColor3 = M.follow and UI.accent() or Color3.fromRGB(32, 40, 58)
			local studs = 100 / M.scale
			scaleL.Text = string.format("100 px ≈ %d studs • ลากเพื่อเลื่อน • แตะเพื่อเลือก", math.floor(studs + 0.5))
			title.Text = "🗺 แผนที่ • " .. tostring(((state.placeName or "") ~= "") and state.placeName or "PlaceId " .. game.PlaceId)
			task.wait(0.2)
		end
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	end)
	-- เริ่มต้นให้เห็นรอบตัว ~300 studs
	task.defer(function()
		if area.AbsoluteSize.X > 0 and not M.zoomSet then
			M.zoomSet = true
			M.scale = math.clamp(area.AbsoluteSize.X / 300, 0.05, 12)
			M.dirty = true
		end
	end)
end
end

-- =========================================================================
-- ============ v3.0: ระบบปุ่ม ⓘ อธิบายเมนู (วิธีใช้ + หลักการทำงาน) =========
-- =========================================================================
UI.INFO = {
	-- MOVE
	["Walk Speed"] = {use = "พิมพ์ความเร็วในช่อง หรือกดปุ่มตัวเลขลัดด้านล่าง แล้วเปิดสวิตช์ (ค่าปกติของเกม = 16)",
		how = "ตั้งค่า Humanoid.WalkSpeed ของตัวเราทุกเฟรม ถ้าเกมพยายามรีเซ็ตกลับ ระบบจะตั้งค่าซ้ำให้ทันที และเกิดใหม่ก็ยังทำงานต่อ",
		note = "บางเกมมีระบบตรวจความเร็วฝั่งเซิร์ฟเวอร์ อาจดึงตัวกลับหรือเตะออกได้"},
	["TP Walk"] = {use = "เปิดสวิตช์แล้วเดินตามปกติ ค่ายิ่งมากยิ่งเร็ว (เริ่มที่ 1-3 จะเนียนกว่า)",
		how = "ทุกเฟรมจะขยับตำแหน่งตัวละคร (CFrame) ไปตามทิศที่เดินเพิ่มอีกนิด จึงเร็วขึ้นโดยไม่แตะค่า WalkSpeed",
		note = "หลบระบบตรวจ WalkSpeed ได้ในหลายเกม แต่ถ้าตั้งสูงเกินไปจะดูวาร์ปกระตุก"},
	["Jump Power"] = {use = "ใส่ค่าแรงกระโดดแล้วเปิดสวิตช์ (ค่าปกติ = 50)",
		how = "ตั้ง JumpPower หรือ JumpHeight ของ Humanoid ตามที่เกมใช้อยู่ ปิดแล้วคืนค่าเดิมให้อัตโนมัติ"},
	["Gravity Control"] = {use = "ใส่ค่าแรงโน้มถ่วงแล้วเปิดสวิตช์ ค่าน้อย = ลอยนาน กระโดดสูง (ค่าปกติ 196.2)",
		how = "เปลี่ยน Workspace.Gravity ฝั่งเครื่องเรา มีผลกับตัวเราและวัตถุที่เราควบคุมฟิสิกส์อยู่"},
	["Fly (Built-in)"] = {use = "เปิดสวิตช์แล้วบิน • PC: WASD บังคับ, E/Space ขึ้น, Q/Ctrl ลง • มือถือ: ใช้จอยเดิน กดปุ่มกระโดดเพื่อบินขึ้น และก้ม/เงยกล้องเพื่อบินลง/ขึ้น ค่าในช่อง = ความเร็ว",
		how = "ใส่ BodyVelocity + BodyGyro ไว้ที่ HumanoidRootPart แล้วอัปเดตทิศทางตามกล้องทุกเฟรม ทำงานในตัวสคริปต์ ไม่ต้องโหลดจากเว็บ"},
	-- UTIL
	["Instant Interact"] = {use = "เปิดสวิตช์แล้วกดปุ่มโต้ตอบ (ProximityPrompt) ตามปกติ ไม่ต้องกดค้าง",
		how = "เมื่อเริ่มกดค้างจะเรียก fireproximityprompt ให้ทำงานทันที",
		note = "ต้องใช้ executor ที่รองรับ fireproximityprompt"},
	["Infinite Jump"] = {use = "เปิดสวิตช์ แล้วกดกระโดดกลางอากาศได้เรื่อยๆ",
		how = "ทุกครั้งที่กดกระโดด จะสั่ง Humanoid เข้าสถานะ Jumping ทันที แม้ยังไม่แตะพื้น"},
	["God Mode"] = {use = "เปิดสวิตช์เพื่อพยายามไม่ให้ตาย",
		how = "ตั้งเลือดสูงสุดเป็นอนันต์และปิดสถานะ Dead ของ Humanoid ฝั่งเครื่องเรา",
		note = "เลือดส่วนใหญ่ถูกคำนวณฝั่งเซิร์ฟเวอร์ ในหลายเกมจึงอาจใช้ไม่ได้ผล"},
	["Noclip"] = {use = "เปิดสวิตช์แล้วเดินทะลุกำแพงได้",
		how = "ทุกเฟรมปิด CanCollide ของชิ้นส่วนตัวละครทั้งหมด ปิดสวิตช์แล้วคืนการชนให้"},
	["Anti Ragdoll"] = {use = "เปิดไว้กันตัวละครล้ม/สลบ/ถูกบังคับนั่ง",
		how = "ดักการเปลี่ยนสถานะ Humanoid ถ้าเข้า Ragdoll, FallingDown, PlatformStand หรือ Seated จะสั่งลุกขึ้นทันที"},
	["Click TP (Ctrl+Click / Tap TP)"] = {use = "PC: กด Ctrl ค้างแล้วคลิกซ้ายตรงจุดที่ต้องการ • มือถือ: กดปุ่ม 📍 TAP TP ที่ขึ้นขวาจอ แล้วแตะจุดที่ต้องการวาร์ป",
		how = "ยิง Raycast จากกล้องไปยังจุดที่คลิก/แตะ ถ้าเจอพื้นผิวจะย้ายตัวไปยืนเหนือจุดนั้น โดยคงทิศที่หันอยู่"},
	["Built-in Anti-AFK"] = {use = "เปิดค้างไว้ตอนยืน AFK นานๆ (เปิดเป็นค่าเริ่มต้น)",
		how = "เมื่อ Roblox ส่งสัญญาณว่าเราไม่ขยับ (Idled) ระบบจะจำลองการคลิกเมาส์ จึงไม่โดนเตะหลัง 20 นาที"},
	["Auto Rejoin (on Disconnect)"] = {use = "เปิดไว้ ถ้าหลุดหรือโดนเตะ ระบบจะพาเข้าเกมเดิมใหม่ให้",
		how = "ดักข้อความ error ของ Roblox (GuiService) แล้วสั่ง Teleport กลับ PlaceId เดิม ลองซ้ำได้สูงสุด 5 ครั้ง",
		note = "ถ้าเซิร์ฟเวอร์ปิดหรือโดนแบน จะเข้าเซิร์ฟใหม่แทน"},
	["Notify Player Join / Leave"] = {use = "เปิดไว้เพื่อให้แจ้งเตือนมุมขวาเมื่อมีคนเข้าหรือออกเซิร์ฟ",
		how = "ฟังเหตุการณ์ PlayerAdded / PlayerRemoving แล้วแสดง Toast พร้อมชื่อผู้เล่น"},
	["AFK Kick Warning"] = {use = "เปิดไว้ จะเตือนก่อนโดนเตะเพราะ AFK ที่ 5 นาทีและ 1 นาที",
		how = "นับเวลาที่ไม่ได้ขยับ/แตะจอ เทียบกับเวลา 20 นาทีของ Roblox",
		note = "เตือนเฉพาะตอนปิด Built-in Anti-AFK"},
	["SpinBot"] = {use = "ใส่ความเร็วการหมุน (องศาต่อเฟรม) แล้วเปิดสวิตช์",
		how = "หมุน HumanoidRootPart รอบแกนตั้งทุกเฟรม"},
	-- VISUAL
	["Player ESP (with HP%)"] = {use = "เปิดสวิตช์เพื่อเห็นผู้เล่นทะลุกำแพง พร้อมชื่อ ระยะทาง และ % เลือด",
		how = "สร้าง Highlight และป้ายชื่อ (BillboardGui) ที่ตัวผู้เล่นทุกคน อัปเดตทุกเฟรม กรอบสีจะขึ้นเมื่อมีวัตถุบัง (เช็คด้วย Raycast)"},
	["ESP Team Colors"] = {use = "เปิด = ESP ใช้สีตามทีม • ปิด = ศัตรูเป็นสีแดงทั้งหมด",
		how = "ใช้ TeamColor ของแต่ละทีม ถ้าเกมไม่มีทีมจะสุ่มสีจากชื่อผู้เล่น เพื่อนร่วมทีมเป็นสีฟ้าเสมอ"},
	["Player Tracers (เส้นชี้ผู้เล่น)"] = {use = "เปิดสวิตช์เพื่อเห็นเส้นจากตัวเราไปหาผู้เล่นทุกคน",
		how = "แปลงตำแหน่ง 3D ของผู้เล่นเป็นตำแหน่งบนจอทุกเฟรม แล้ววาดเส้นด้วย GUI Frame ที่หมุนตามมุม ถ้าผู้เล่นอยู่ข้างหลัง เส้นจะชี้ไปขอบจอฝั่งนั้น"},
	["Bot ESP (with HP%)"] = {use = "เปิดเพื่อเห็น NPC/บอท/มอนสเตอร์ทะลุกำแพง พร้อม % เลือด",
		how = "สแกนหา Model ที่มี Humanoid แต่ไม่ใช่ผู้เล่น แล้วใส่ Highlight สีไม่ซ้ำกันให้แต่ละตัว"},
	["FPS / Ping Monitor"] = {use = "เปิดเพื่อแสดงกล่อง FPS และ Ping ด้านบนจอ ลากย้ายได้",
		how = "นับจำนวนเฟรมต่อวินาที และอ่านค่า Data Ping จาก Stats ของ Roblox ทุก 1 วินาที"},
	["FPS Booster"] = {use = "เปิดเมื่อเกมกระตุก (ภาพจะเรียบขึ้นแต่ยังดูออก)",
		how = "ตั้ง Quality ต่ำสุด ปิดเงา/Post FX วัสดุทุกชิ้นเป็นพลาสติกเรียบ ซ่อน Decal/Texture และปิด Particle",
		note = "เปิดได้ทีละระดับ ปิดแล้วคืนกราฟิกเดิมครบ"},
	["Super FPS Booster"] = {use = "ใช้เมื่อ FPS Booster ธรรมดายังไม่พอ",
		how = "ทำทุกอย่างของระดับ 1 + ปิดคลื่นน้ำ หญ้า เมฆ Atmosphere แสงไฟทุกดวง และลบ Texture ของ Mesh / SurfaceAppearance"},
	["Extreme FPS Booster"] = {use = "ใช้กับเครื่องสเปกต่ำมาก หรือต้องการประหยัดแบตสุดๆ",
		how = "ทำทุกอย่างของ Super + ลบท้องฟ้า ซ่อนชุด/เครื่องประดับผู้เล่นอื่น และซ่อนวัตถุที่อยู่ไกลกว่า 300 studs (อัปเดตทุก 0.75 วิ)",
		note = "ภาพจะดูเละที่สุด แต่เบาเครื่องที่สุด"},
	["Full Bright"] = {use = "เปิดเพื่อให้แมพสว่างตลอด เห็นชัดในที่มืด",
		how = "ตั้งแสง Ambient เป็นสีขาวเต็ม และล็อกไว้ไม่ให้เกมปรับกลับ"},
	["Time of Day (0-24)"] = {use = "ใส่ชั่วโมง (เช่น 12 = เที่ยง, 0 = เที่ยงคืน) หรือกดปุ่มลัด แล้วเปิดสวิตช์",
		how = "ล็อกค่า Lighting.ClockTime ฝั่งเครื่องเรา ถ้าเกมเปลี่ยนเวลาจะตั้งกลับให้ทันที"},
	["Camera FOV"] = {use = "ใส่มุมมองกล้อง (ปกติ 70) ค่ามาก = มองเห็นกว้างขึ้น แล้วเปิดสวิตช์",
		how = "ตั้ง FieldOfView ของกล้องปัจจุบัน"},
	["Freecam"] = {use = "เปิดเพื่อบินกล้องอิสระ ตัวละครจะหยุดอยู่กับที่ • PC: คลิกขวาค้างหมุนกล้อง, WASD/E/Q เคลื่อนที่, Shift เร่ง • มือถือ: ลากนิ้วครึ่งขวาจอหมุน, จอยซ้ายเคลื่อนที่",
		how = "เปลี่ยนกล้องเป็นโหมด Scriptable และยึด HumanoidRootPart ไว้ (Anchored) ระหว่างใช้งาน",
		note = "เกิดใหม่แล้ว Freecam จะปิดเองเพื่อความปลอดภัย"},
	["Saver: Stop 3D + FPS Cap"] = {use = "ตั้งค่าสำหรับปุ่ม Battery Saver: ช่องตัวเลข = FPS ที่จำกัด, สวิตช์ = ปิดการเรนเดอร์ 3D",
		how = "ตอนเปิด Battery Saver Overlay จะสั่ง setfpscap และ Set3dRenderingEnabled(false) แล้วคืนค่าเมื่อปลดล็อก"},
	-- POINT
	["Smooth Tween TP (speed)"] = {use = "เปิดสวิตช์เพื่อให้การวาร์ป Waypoint เป็นแบบเลื่อนนุ่มๆ ค่าในช่อง = ความเร็ว (studs/วินาที)",
		how = "ใช้ TweenService เลื่อน CFrame ของตัวละครไปยังจุดหมาย แทนการวาร์ปทันที",
		note = "เลื่อนช้าดูเนียนกว่า บางเกมตรวจจับการวาร์ปทันทีได้"},
	-- TOOLS
	["Aiming (Aimbot)"] = {use = "แตะเพื่อโหลดสคริปต์ Aimbot ภายนอก",
		how = "ดาวน์โหลดโค้ดจากเว็บของผู้สร้างแล้วรันทันที",
		note = "โค้ดอยู่นอกการควบคุมของ Phumipad ผู้สร้างแก้ไขได้ตลอด ใช้ด้วยความระวัง"},
	["Auto Clicker"] = {use = "แตะเพื่อเปิดหน้าต่าง Auto Clicker ตั้ง CPS เลือกจุดคลิก แล้วกด START",
		how = "จำลองการคลิกเมาส์ด้วย VirtualInputManager ตามความเร็วที่ตั้ง โหมด Turbo จะคลิกทุกเฟรม"},
	["Fly GUI (V3)"] = {use = "แตะเพื่อโหลดหน้าต่าง Fly GUI V3",
		how = "ดาวน์โหลดสคริปต์ Fly GUI V3 จาก GitHub แล้วรัน",
		note = "เป็นโค้ดภายนอก ถ้าอยากได้ตัวที่ปลอดภัยกว่าให้ใช้ Fly (Built-in) ในแท็บ Move"},
	["Player Teleport"] = {use = "แตะเพื่อเปิดรายชื่อผู้เล่น ค้นหา/เลือกคน แล้วกด Teleport",
		how = "ย้ายตัวเราไปด้านหลังผู้เล่นเป้าหมาย 3 studs ครั้งเดียว"},
	["Spectate Player"] = {use = "แตะเพื่อเปิดหน้าต่างส่องผู้เล่น เลือกชื่อหรือกดปุ่มสลับคน กด STOP เพื่อกลับมาดูตัวเอง",
		how = "เปลี่ยน CameraSubject ของกล้องไปที่ตัวผู้เล่นเป้าหมาย ตัวเราไม่ได้ขยับไปไหน"},
	["Stalker"] = {use = "แตะเพื่อเปิดหน้าต่าง เลือกผู้เล่นแล้วกด START เพื่อเกาะติดด้านหลัง กด STOP เพื่อหยุด",
		how = "ย้ายตัวเราไปด้านหลังผู้เล่นเป้าหมาย 3 studs ทุกเฟรมจนกว่าจะหยุด"},
	["Vehicle Speed Adjust"] = {use = "นั่งรถก่อน แล้วเปิดหน้าต่างนี้ ตั้งแรงผลัก กด F หรือปุ่มเริ่มเพื่อเร่ง",
		how = "ใส่แรงผลัก (ApplyImpulse) ไปทางด้านหน้าของเบาะที่นั่งอยู่ทุกเฟรม ค่ามาก = เร่งแรง"},
	-- SERVER
	["Copy Job ID"] = {use = "แตะเพื่อคัดลอกรหัสเซิร์ฟเวอร์ที่อยู่ตอนนี้",
		how = "คัดลอก game.JobId ไปยังคลิปบอร์ด"},
	["Copy Join Script (ชวนเพื่อนเข้าเซิร์ฟนี้)"] = {use = "แตะแล้วส่งข้อความที่คัดลอกให้เพื่อน ให้เพื่อนรันใน executor",
		how = "สร้างโค้ด TeleportToPlaceInstance พร้อม PlaceId และ JobId ของเซิร์ฟนี้ เพื่อนจะเข้าเซิร์ฟเดียวกับเรา"},
	["Rejoin Server"] = {use = "แตะเพื่อออกแล้วเข้าเซิร์ฟเดิมใหม่ (แก้อาการแลค/บั๊ก)",
		how = "Teleport กลับ JobId เดิม ถ้าอยู่คนเดียวจะเข้าเซิร์ฟใหม่แทน"},
	["Server Hop (Random)"] = {use = "แตะเพื่อย้ายไปเซิร์ฟอื่นแบบสุ่ม",
		how = "ดึงรายชื่อเซิร์ฟสาธารณะจาก API ของ Roblox (สูงสุด 300 เซิร์ฟ) เลือกเซิร์ฟที่ยังไม่เต็มแบบสุ่ม แล้ว Teleport"},
	["Join Smallest Server"] = {use = "แตะเพื่อย้ายไปเซิร์ฟที่คนน้อยที่สุด เหมาะกับการฟาร์มเงียบๆ",
		how = "ดึงรายชื่อเซิร์ฟแล้วเรียงตามจำนวนคน เลือกเซิร์ฟที่คนน้อยที่สุดที่ไม่ใช่เซิร์ฟปัจจุบัน"},
	-- AUTOMATION (v3.1)
	["Auto Interact (ระยะ studs)"] = {use = "ใส่ระยะ (studs) แล้วเปิดสวิตช์ ถ้าอยากกดเฉพาะบางปุ่มให้พิมพ์คำในช่องกรองด้านล่าง เช่น Collect, Claim",
		how = "วนหา ProximityPrompt ทุกอันใน Workspace ที่อยู่ในระยะ แล้วสั่ง fireproximityprompt ให้ทำงานทุกๆ 0.35 วินาที",
		note = "ต้องใช้ executor ที่รองรับ fireproximityprompt"},
	["กรองชื่อปุ่ม (เว้นว่าง = ทุกปุ่ม)"] = {use = "พิมพ์คำที่ต้องการ คั่นด้วยจุลภาค เช่น Collect, Claim, Buy เว้นว่างไว้ = กดทุกปุ่ม",
		how = "เทียบคำที่พิมพ์กับชื่อปุ่ม ActionText และชื่อวัตถุ แบบไม่สนตัวพิมพ์เล็กใหญ่"},
	["Auto Collect (ระยะ studs)"] = {use = "ใส่ระยะแล้วเปิดสวิตช์ จะเก็บ Tool ที่ตกอยู่บนพื้นอัตโนมัติ ถ้าของไม่ใช่ Tool ให้พิมพ์ชื่อในช่องกรอง",
		how = "ยิง firetouchinterest ไปที่ของทุกชิ้นในระยะ เหมือนเราเดินไปชนเอง ถ้าเปิดโหมด Magnet จะย้ายของมาที่ตัวเราก่อน",
		note = "เกมที่ตรวจตำแหน่งของฝั่งเซิร์ฟเวอร์อาจไม่นับให้"},
	["ดูดของมาหาตัว (Magnet) แทนการเดินไปเก็บ"] = {use = "เปิดเมื่อการแตะเฉยๆ ไม่ติด จะย้ายของมาที่ตัวเราเลย",
		how = "ตั้ง CFrame ของชิ้นนั้นให้มาอยู่ตำแหน่งเดียวกับตัวเรา แล้วค่อยสั่งแตะ",
		note = "เห็นชัดกว่าปกติ เสี่ยงโดนตรวจจับมากกว่าโหมดธรรมดา"},
	["Auto Equip (หยิบเครื่องมือชิ้นแรกมาถือ)"] = {use = "เปิดไว้ ถ้ามือว่างจะหยิบเครื่องมือชิ้นแรกจากกระเป๋ามาถือให้",
		how = "เช็คทุก 0.6 วินาทีว่าตัวละครถือ Tool อยู่หรือยัง ถ้ายังจะสั่ง Humanoid:EquipTool"},
	["Auto Use Tool (ครั้ง/วินาที)"] = {use = "ถือเครื่องมือไว้แล้วเปิดสวิตช์ ใส่จำนวนครั้งต่อวินาทีที่ต้องการ",
		how = "เรียก Tool:Activate() ซ้ำตามอัตราที่ตั้ง เหมือนกดคลิกใช้เครื่องมือเอง"},
	["Run Route (พักจุดละ ? วิ)"] = {use = "บันทึกจุดในแท็บ Point ก่อน แล้วเปิดสวิตช์นี้ ตัวละครจะวนวาร์ปตามจุดเรียงตามลำดับ",
		how = "วนลูปรายการ Waypoint ที่บันทึกไว้ ย้าย CFrame ไปทีละจุด แล้วรอตามเวลาที่ตั้งก่อนไปจุดถัดไป"},
	["เล่นซ้ำแบบวนลูป (Loop)"] = {use = "เปิดไว้ มาโครจะเล่นซ้ำไม่หยุดจนกว่าจะกดหยุดเอง",
		how = "เมื่อเล่นจบเฟรมสุดท้ายจะวนกลับไปเฟรมแรกใหม่"},
	["แจ้งเตือนเมื่อมีแอดมิน/ทีมงานเข้าเซิร์ฟ"] = {use = "เปิดไว้ จะเตือนเมื่อมีทีมงานเข้าเซิร์ฟ (เช็คทุกคนตอนเปิด และทุกคนที่เข้ามาใหม่)",
		how = "ดูแรงก์และชื่อตำแหน่งในกลุ่มเจ้าของเกม: แรงก์ 255, แรงก์ถึงเกณฑ์ (ค่าเริ่มต้น 200) หรือตำแหน่งชื่อ Admin/Moderator/Staff/Developer • เกมที่เจ้าของเป็นคน จะจับเฉพาะเจ้าของเกม",
		note = "สมาชิกทั่วไปของกลุ่มและชื่อผู้เล่นไม่นับแล้ว • ใช้ 'ตรวจแรงก์ทุกคนในเซิร์ฟ' เพื่อดูว่าเกมนี้ทีมงานอยู่แรงก์ไหน"},
	["ย้ายเซิร์ฟอัตโนมัติเมื่อเจอแอดมิน"] = {use = "เปิดคู่กับระบบด้านบน ถ้าเจอทีมงานจะ Server Hop หนีให้ทันที",
		how = "เมื่อพบทีมงาน จะรอ 3 วินาที (ถ้าคนนั้นยังอยู่) แล้ว Server Hop แบบสุ่ม • ย้ายได้ไม่เกิน 1 ครั้งต่อ 2 นาที กันเด้งไปเรื่อยๆ"},
	["Anti-Kick (กัน Kick ฝั่งเครื่องเรา)"] = {use = "เปิดไว้เพื่อพยายามบล็อกคำสั่งเตะออกจากเกม",
		how = "ดักเมธอด Kick ผ่าน hookmetamethod ถ้าเป็นคำสั่งจากเกม (ไม่ใช่จากสคริปต์เรา) จะไม่ให้ทำงาน",
		note = "ใช้ได้เฉพาะ executor ที่มี hookmetamethod และกันได้เฉพาะ Kick ฝั่งเครื่องเราเท่านั้น ไม่กันการปิดเซิร์ฟหรือแบน"},
	["Object ESP (หาของตามชื่อ)"] = {use = "พิมพ์ชื่อของในช่องด้านล่าง เช่น Chest, Coin แล้วเปิดสวิตช์ จะขึ้นไฮไลต์ทะลุกำแพงพร้อมระยะทาง",
		how = "สแกน Workspace ทุก 2 วินาทีหาวัตถุที่ชื่อตรงกับคำค้น แล้วใส่ Highlight และป้ายชื่อให้ (จำกัดไม่เกิน 120 ชิ้นเพื่อไม่ให้กระตุก)"},
	["ชื่อของที่จะหา"] = {use = "พิมพ์คำค้น คั่นหลายคำด้วยจุลภาค เช่น Chest, Crate, Box",
		how = "เทียบคำที่พิมพ์กับชื่อวัตถุใน Workspace แบบไม่สนตัวพิมพ์เล็กใหญ่"},
	["Click Delete (Alt+คลิก / แตะ บนมือถือ)"] = {use = "PC: กด Alt ค้างแล้วคลิกวัตถุที่ต้องการลบ • มือถือ: แตะวัตถุได้เลย ใช้ลบกำแพงหรือสิ่งที่บังทางได้",
		how = "ยิง Raycast จากจุดที่คลิก แล้วย้ายวัตถุนั้นออกจากเกมฝั่งเครื่องเรา (เก็บไว้กู้คืนได้)",
		note = "ลบเฉพาะบนจอเราเท่านั้น ผู้เล่นคนอื่นยังเห็นปกติ และระบบจะไม่ลบตัวผู้เล่น"},
	["กู้คืนวัตถุที่ลบไปทั้งหมด"] = {use = "แตะเพื่อเอาวัตถุที่ลบด้วย Click Delete กลับมาทั้งหมด",
		how = "นำวัตถุที่เก็บไว้กลับไปใส่ที่ Parent เดิม"},
	["Chat Logger"] = {use = "แตะเพื่อเปิดหน้าต่างดูแชตย้อนหลัง มีปุ่มคัดลอกทั้งหมด",
		how = "ดักเหตุการณ์ Chatted ของผู้เล่นทุกคน เก็บไว้สูงสุด 400 ข้อความ จึงยังเห็นข้อความที่ถูกลบไปแล้ว"},
	-- SETTINGS
	["🎨 ระดับการผสมสีลงพาแนล (Tint)"] = {use = "ลากเพื่อผสมสีหลักลงไปในพื้นหลังและขอบของพาแนล ค่ามาก = พาแนลติดสีมาก",
		how = "ผสมสีหลักเข้ากับสีพื้นของธีมตามเปอร์เซ็นต์ที่ตั้ง แล้วทาใหม่ทั้ง UI"},
	["สีรุ้งวิ่ง (Rainbow Accent)"] = {use = "เปิดแล้วสีหลักจะไล่เปลี่ยนสีไปเรื่อยๆ เอง",
		how = "ค่อยๆ เลื่อนค่า Hue ของสีหลักแล้วทาสี UI ใหม่ประมาณ 8 ครั้งต่อวินาที",
		note = "กินเครื่องมากกว่าปกติเล็กน้อย ถ้าเกมกระตุกให้ปิด"},
	["ไฟเรืองที่หัวสวิตช์ (Knob Glow)"] = {use = "เปิด/ปิดไฟเรืองรอบหัวสวิตช์เวลาเปิดเมนูนั้นๆ",
		how = "เพิ่ม UIStroke เรืองแสงสีหลักรอบหัวสวิตช์เมื่ออยู่สถานะเปิด"},
	["🌈 Custom Hue (ลากเลือกสีเอง)"] = {use = "ลากปุ่มกลมบนแถบสีรุ้งเพื่อเลือกสีหลักแบบอิสระ",
		how = "แปลงตำแหน่งบนแถบเป็นค่า Hue (0-360°) แล้วเปลี่ยนสีทุกส่วนของ UI ทันที ลวดลายพื้นหลังจะอัปเดตเมื่อปล่อยนิ้ว"},
	["💧 ความเข้มพื้นหลัง (Opacity)"] = {use = "ลากซ้าย = หน้าต่างใสมองทะลุเห็นเกม • ลากขวา = ทึบเข้ม",
		how = "ปรับ BackgroundTransparency ของพื้นหน้าต่างและการ์ดทุกใบพร้อมกัน"},
	["ขอบเรืองแสงหมุน (Animated Border)"] = {use = "เปิด/ปิดแอนิเมชันขอบเรืองแสงที่หมุนรอบหน้าต่าง",
		how = "หมุน UIGradient บนขอบหน้าต่างทุกเฟรม ปิดไว้จะประหยัดเครื่องลงเล็กน้อย"},
	["สีเปลี่ยนตามแท็บ (Per-tab Color)"] = {use = "เปิด = แต่ละแท็บมีสีประจำของตัวเอง • ปิด = ใช้สีหลักสีเดียวทั้งหน้าต่าง",
		how = "เมื่อเปลี่ยนแท็บ จะเปลี่ยนสีไฮไลต์แท็บและขอบหน้าต่างเป็นสีประจำแท็บนั้น"},
}

-- ปุ่มวงกลม "i" วางต่อท้ายชื่อเมนู
function UI.attachInfo(row, lbl, name, rightReserve)
	if not UI.INFO[name] then return end
	local info = Instance.new("TextButton")
	info.Name = "InfoButton"
	info.Size = UDim2.new(0, 20, 0, 20)
	info.AnchorPoint = Vector2.new(0, 0.5)
	info.BorderSizePixel = 0
	info.Text = "i"
	info.Font = Enum.Font.GothamBlack
	info.TextSize = 12
	info.AutoButtonColor = false
	info.ZIndex = 7
	info.Parent = row
	UI.corner(info, "full")
	UI.bind(info, "BackgroundColor3", "accentSoft")
	UI.bind(info, "TextColor3", "accent")
	UI.stroke(info, "accent", 1, 0.35)
	local sc = Instance.new("UIScale")
	sc.Parent = info

	local baseX = lbl.Position.X.Offset
	local function place()
		local maxW = math.max(row.AbsoluteSize.X / math.max(UI.mainScale.Scale, 0.1) - baseX - rightReserve - 30, 20)
		local ys, yo = lbl.Size.Y.Scale, lbl.Size.Y.Offset
		lbl.Size = UDim2.new(0, maxW, ys, yo)
		local tw = math.min(lbl.TextBounds.X, maxW)
		info.Position = UDim2.new(0, baseX + tw + 7, lbl.Position.Y.Scale + ys * 0.5, lbl.Position.Y.Offset + yo * 0.5)
	end
	place()
	lbl:GetPropertyChangedSignal("TextBounds"):Connect(place)
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)

	info.MouseButton1Click:Connect(function()
		sc.Scale = 0.7
		TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		UI.showInfo(name)
	end)
end

-- หน้าต่างอธิบาย (ซ้อนบนหน้าต่างหลัก แตะพื้นที่มืดหรือปุ่ม "เข้าใจแล้ว" เพื่อปิด)
function UI.showInfo(name)
	local data = UI.INFO[name]
	if not data then return end
	if UI.infoOverlay then pcall(function() UI.infoOverlay:Destroy() end) end

	local overlay = Instance.new("TextButton")
	overlay.Name = "InfoOverlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 1
	overlay.Text = ""
	overlay.AutoButtonColor = false
	overlay.ZIndex = 300
	overlay:SetAttribute("PPNoTheme", true)
	overlay.Parent = f
	UI.infoOverlay = overlay
	UI.corner(overlay, 18)
	TweenService:Create(overlay, TweenInfo.new(0.2), {BackgroundTransparency = 0.4}):Play()

	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.new(0.5, 0, 0.5, 0)
	card.Size = UDim2.new(1, -28, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BorderSizePixel = 0
	card.Active = true
	card.ZIndex = 301
	card.Parent = overlay
	UI.bind(card, "BackgroundColor3", "surface")
	UI.corner(card, 16)
	local cst = Instance.new("UIStroke")
	cst.Color = Color3.fromRGB(255, 255, 255)
	cst.Thickness = 1.6
	cst.Parent = card
	local cg = Instance.new("UIGradient")
	cg.Parent = cst
	UI.bind(cg, "Color", "grad")
	local pop = Instance.new("UIScale")
	pop.Scale = 0.85
	pop.Parent = card
	TweenService:Create(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()

	local lay = Instance.new("UIListLayout")
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Padding = UDim.new(0, 8)
	lay.Parent = card
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 14)
	pad.PaddingBottom = UDim.new(0, 14)
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = card

	local order = 0
	local function text(t, size, font, role, wrapped)
		order = order + 1
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.BackgroundTransparency = 1
		l.Text = t
		l.Font = font
		l.TextSize = size
		l.TextWrapped = wrapped ~= false
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.LayoutOrder = order
		l.ZIndex = 302
		l.Parent = card
		UI.bind(l, "TextColor3", role)
		return l
	end

	text("ⓘ  " .. name, 15, Enum.Font.GothamBlack, "text")
	text("📖  วิธีใช้งาน", 12.5, Enum.Font.GothamBold, "accent")
	text(data.use or "-", 13, Enum.Font.GothamMedium, "text")
	text("⚙️  ทำงานยังไง", 12.5, Enum.Font.GothamBold, "accent")
	text(data.how or "-", 13, Enum.Font.GothamMedium, "sub")
	if data.note then
		local n = text("⚠️  " .. data.note, 12, Enum.Font.GothamMedium, "text")
		n.TextColor3 = Color3.fromRGB(255, 195, 90)
	end

	order = order + 1
	local ok = Instance.new("TextButton")
	ok.Size = UDim2.new(1, 0, 0, 38)
	ok.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	ok.BorderSizePixel = 0
	ok.Text = "เข้าใจแล้ว"
	ok.TextColor3 = Color3.fromRGB(255, 255, 255)
	ok.TextStrokeTransparency = 0.7
	ok.Font = Enum.Font.GothamBold
	ok.TextSize = 13.5
	ok.AutoButtonColor = false
	ok.LayoutOrder = order
	ok.ZIndex = 302
	ok.Parent = card
	UI.corner(ok, 12)
	local og = Instance.new("UIGradient")
	og.Parent = ok
	UI.bind(og, "Color", "grad")

	local closing = false
	local function close()
		if closing then return end
		closing = true
		TweenService:Create(pop, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.85}):Play()
		TweenService:Create(overlay, TweenInfo.new(0.15), {BackgroundTransparency = 1}):Play()
		task.delay(0.16, function() pcall(function() overlay:Destroy() end) end)
	end
	ok.MouseButton1Click:Connect(close)
	overlay.MouseButton1Click:Connect(close)
end

-- =========================================================================
-- ============ v3.0: NEO WINDOW KIT (หน้าต่างย่อยของเครื่องมือ) ============
-- =========================================================================
UI.windowGrads = {}

function UI.window(guiName, titleText, icon, width)
	local gui = Instance.new("ScreenGui")
	gui.Name = guiName
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 20
	safeParentGui(gui)

	local win = Instance.new("Frame")
	win.Name = "Main"
	win.Size = UDim2.new(0, width, 0, 0)
	win.AutomaticSize = Enum.AutomaticSize.Y
	win.Position = UDim2.new(0.5, -width / 2, 0.22, 0)
	win.BorderSizePixel = 0
	win.Active = true
	win.Parent = gui
	UI.bind(win, "BackgroundColor3", "bg")
	UI.bind(win, "BackgroundTransparency", "T:bg")
	UI.corner(win, 16)

	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(255, 255, 255)
	st.Thickness = 1.6
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = win
	local sg2 = Instance.new("UIGradient")
	sg2.Parent = st
	UI.bind(sg2, "Color", "grad")
	table.insert(UI.windowGrads, sg2)

	local wScale = Instance.new("UIScale")
	local baseScale = math.clamp(tonumber(state.uiScale) or 1, 0.6, 1.6)
	wScale.Scale = baseScale * 0.85
	wScale.Parent = win
	TweenService:Create(wScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = baseScale}):Play()

	local wl = Instance.new("UIListLayout")
	wl.SortOrder = Enum.SortOrder.LayoutOrder
	wl.Parent = win

	-- หัวหน้าต่าง
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 50)
	header.BackgroundTransparency = 1
	header.Active = true
	header.LayoutOrder = 1
	header.Parent = win
	local hb = Instance.new("Frame")
	hb.Size = UDim2.new(0, 32, 0, 32)
	hb.Position = UDim2.new(0, 12, 0.5, -16)
	hb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	hb.BorderSizePixel = 0
	hb.Parent = header
	UI.corner(hb, 10)
	local hbg = Instance.new("UIGradient")
	hbg.Rotation = 45
	hbg.Parent = hb
	UI.bind(hbg, "Color", "grad")
	local hi = Instance.new("TextLabel")
	hi.Size = UDim2.new(1, 0, 1, 0)
	hi.BackgroundTransparency = 1
	hi.Text = icon
	hi.TextSize = 16
	hi.Font = Enum.Font.GothamBold
	hi.TextColor3 = Color3.fromRGB(255, 255, 255)
	hi.Parent = hb
	local ht = Instance.new("TextLabel")
	ht.Size = UDim2.new(1, -130, 1, 0)
	ht.Position = UDim2.new(0, 52, 0, 0)
	ht.BackgroundTransparency = 1
	ht.Text = titleText
	ht.Font = Enum.Font.GothamBlack
	ht.TextSize = 14.5
	ht.TextXAlignment = Enum.TextXAlignment.Left
	ht.TextTruncate = Enum.TextTruncate.AtEnd
	ht.Parent = header
	UI.bind(ht, "TextColor3", "text")

	local function hBtn(text, xOff, danger)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0, 28, 0, 28)
		b.Position = UDim2.new(1, xOff, 0.5, -14)
		b.BorderSizePixel = 0
		b.Text = text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 12
		b.AutoButtonColor = false
		b.Parent = header
		UI.corner(b, "full")
		if danger then
			b.BackgroundColor3 = Color3.fromRGB(235, 65, 85)
			b.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			UI.bind(b, "BackgroundColor3", "surface2")
			UI.bind(b, "TextColor3", "text")
		end
		local sc = Instance.new("UIScale")
		sc.Parent = b
		b.MouseButton1Down:Connect(function() TweenService:Create(sc, TweenInfo.new(0.08), {Scale = 0.85}):Play() end)
		b.MouseButton1Up:Connect(function() TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back), {Scale = 1}):Play() end)
		b.MouseLeave:Connect(function() TweenService:Create(sc, TweenInfo.new(0.15), {Scale = 1}):Play() end)
		return b
	end
	local minB = hBtn("-", -72, false)
	local closeB = hBtn("X", -38, true)

	local line = Instance.new("Frame")
	line.Size = UDim2.new(1, -24, 0, 1)
	line.Position = UDim2.new(0, 12, 1, -1)
	line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	line.BorderSizePixel = 0
	line.Parent = header
	local lg = UI.pSoftGrad(line, 0.1)
	UI.bind(lg, "Color", "grad")

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.Size = UDim2.new(1, 0, 0, 0)
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.BackgroundTransparency = 1
	content.LayoutOrder = 2
	content.Parent = win
	local cl = Instance.new("UIListLayout")
	cl.SortOrder = Enum.SortOrder.LayoutOrder
	cl.Padding = UDim.new(0, 8)
	cl.Parent = content
	local cp = Instance.new("UIPadding")
	cp.PaddingTop = UDim.new(0, 10)
	cp.PaddingBottom = UDim.new(0, 14)
	cp.PaddingLeft = UDim.new(0, 12)
	cp.PaddingRight = UDim.new(0, 12)
	cp.Parent = content

	makeDraggable(header, win)

	local minimized = false
	minB.MouseButton1Click:Connect(function()
		minimized = not minimized
		content.Visible = not minimized
		minB.Text = minimized and "+" or "-"
	end)

	local w = {gui = gui, win = win, content = content, header = header}
	function w.close()
		TweenService:Create(wScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = baseScale * 0.85}):Play()
		task.delay(0.14, function() pcall(function() gui:Destroy() end) end)
	end
	closeB.MouseButton1Click:Connect(w.close)
	return w
end

-- ปุ่มใหญ่ 3 สไตล์: primary (ไล่สี) / danger (แดง) / ghost (กระจก)
function UI.button(parent, text, style, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 42)
	b.BorderSizePixel = 0
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13.5
	b.AutoButtonColor = false
	b.ClipsDescendants = true
	b.LayoutOrder = getOrder()
	b.Parent = parent
	UI.corner(b, 12)
	local g = Instance.new("UIGradient")
	g.Parent = b
	local st = Instance.new("UIStroke")
	st.Thickness = 1
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = b
	local sc = Instance.new("UIScale")
	sc.Parent = b

	local curStyle = style
	local function paint()
		if curStyle == "primary" then
			b.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			b.BackgroundTransparency = 0
			g.Enabled = true
			g.Color = UI.gradSeq()
			b.TextColor3 = Color3.fromRGB(255, 255, 255)
			b.TextStrokeTransparency = 0.7
			st.Transparency = 1
		elseif curStyle == "danger" then
			b.BackgroundColor3 = Color3.fromRGB(235, 65, 85)
			b.BackgroundTransparency = 0
			g.Enabled = false
			b.TextColor3 = Color3.fromRGB(255, 255, 255)
			b.TextStrokeTransparency = 1
			st.Transparency = 1
		else
			b.BackgroundColor3 = UI.color("surface")
			b.BackgroundTransparency = UI.trans("glass")
			g.Enabled = false
			b.TextColor3 = UI.color("text")
			b.TextStrokeTransparency = 1
			st.Color = UI.color("stroke")
			st.Transparency = 0.3
		end
	end
	paint()
	b:SetAttribute("PPNoTheme", true)
	table.insert(UI.onApply, {owner = b, fn = paint})

	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			UI.ripple(b, input)
			TweenService:Create(sc, TweenInfo.new(0.08), {Scale = 0.95}):Play()
		end
	end)
	b.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		end
	end)
	if onClick then b.MouseButton1Click:Connect(onClick) end
	local function setStyle(newStyle, newText)
		curStyle = newStyle
		if newText then b.Text = newText end
		paint()
	end
	return b, setStyle
end

-- แถวปุ่มคู่ซ้าย-ขวา
function UI.buttonPair(parent, leftText, leftStyle, leftFn, rightText, rightStyle, rightFn)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 42)
	row.BackgroundTransparency = 1
	row.LayoutOrder = getOrder()
	row.Parent = parent
	local l1, s1 = UI.button(row, leftText, leftStyle, leftFn)
	l1.Size = UDim2.new(0.5, -4, 1, 0)
	l1.Position = UDim2.new(0, 0, 0, 0)
	local r1, s2 = UI.button(row, rightText, rightStyle, rightFn)
	r1.Size = UDim2.new(0.5, -4, 1, 0)
	r1.Position = UDim2.new(0.5, 4, 0, 0)
	return l1, r1, s1, s2
end

-- แบนเนอร์สถานะ (ไอคอน + ข้อความ)
function UI.banner(parent, icon, text)
	local row = UI.card(parent, 44)
	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, 8, 0, 8)
	dot.Position = UDim2.new(0, 14, 0.5, -4)
	dot.BorderSizePixel = 0
	dot.Parent = row
	UI.corner(dot, "full")
	UI.bind(dot, "BackgroundColor3", "accent")
	TweenService:Create(dot, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.7}):Play()
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -40, 1, 0)
	l.Position = UDim2.new(0, 30, 0, 0)
	l.BackgroundTransparency = 1
	l.Text = (icon and (icon .. "  ") or "") .. text
	l.Font = Enum.Font.GothamBold
	l.TextSize = 13
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = row
	UI.bind(l, "TextColor3", "text")
	return l, row, dot
end

-- แถวกรอกตัวเลข
function UI.inputRow(parent, labelText, default, onChange)
	local row = UI.card(parent, 46)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -110, 1, 0)
	l.Position = UDim2.new(0, 14, 0, 0)
	l.BackgroundTransparency = 1
	l.Text = labelText
	l.Font = Enum.Font.GothamMedium
	l.TextSize = 13
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = row
	UI.bind(l, "TextColor3", "text")
	local box = Instance.new("TextBox")
	box.Size = UDim2.new(0, 84, 0, 28)
	box.Position = UDim2.new(1, -96, 0.5, -14)
	box.BorderSizePixel = 0
	box.Text = tostring(default)
	box.Font = Enum.Font.GothamBold
	box.TextSize = 13.5
	box.ClearTextOnFocus = false
	box.Parent = row
	UI.bind(box, "BackgroundColor3", "bg")
	UI.bind(box, "BackgroundTransparency", "T:soft")
	UI.bind(box, "TextColor3", "accent")
	UI.corner(box, "full")
	UI.stroke(box, "stroke", 1, 0.3)
	local last = tostring(default)
	box.FocusLost:Connect(function()
		local v = tonumber(box.Text)
		if v and v > 0 then
			last = box.Text
			onChange(v)
		else
			box.Text = last
		end
	end)
	return box
end

-- รายชื่อผู้เล่นพร้อมรูปโปรไฟล์ + ช่องค้นหา + ระยะทาง
function UI.playerList(parent, gui, listHeight, onSelect)
	local searchRow = UI.card(parent, 40)
	local sb = Instance.new("TextBox")
	sb.Size = UDim2.new(1, -24, 1, 0)
	sb.Position = UDim2.new(0, 12, 0, 0)
	sb.BackgroundTransparency = 1
	sb.PlaceholderText = "🔍  ค้นหาชื่อ หรือ @username..."
	sb.Text = ""
	sb.Font = Enum.Font.GothamMedium
	sb.TextSize = 13
	sb.TextXAlignment = Enum.TextXAlignment.Left
	sb.ClearTextOnFocus = false
	sb.Parent = searchRow
	UI.bind(sb, "TextColor3", "text")
	UI.bind(sb, "PlaceholderColor3", "sub")

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, 0, 0, listHeight)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 3
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.LayoutOrder = getOrder()
	list.Parent = parent
	UI.bind(list, "ScrollBarImageColor3", "accent")
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, 6)
	ll.Parent = list
	local lp = Instance.new("UIPadding")
	lp.PaddingRight = UDim.new(0, 6)
	lp.PaddingTop = UDim.new(0, 1)
	lp.PaddingBottom = UDim.new(0, 1)
	lp.Parent = list

	local selected = nil
	local rows = {}
	local emptyLabel = nil
	local api = {}

	local function paint()
		for p, r in pairs(rows) do
			local sel = (p == selected)
			TweenService:Create(r.row, TweenInfo.new(0.18), {BackgroundColor3 = sel and UI.color("accentSoft") or UI.color("surface")}):Play()
			TweenService:Create(r.stroke, TweenInfo.new(0.18), {Color = sel and UI.accent() or UI.color("stroke"), Transparency = sel and 0 or 0.35}):Play()
			r.check.Visible = sel
		end
	end

	function api.refresh()
		for _, r in pairs(rows) do pcall(function() r.row:Destroy() end) end
		rows = {}
		if emptyLabel then pcall(function() emptyLabel:Destroy() end); emptyLabel = nil end
		local q = string.lower(sb.Text or "")
		local count = 0
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then
				local combined = string.lower((p.DisplayName or p.Name) .. " " .. p.Name)
				if q == "" or string.find(combined, q, 1, true) then
					count = count + 1
					local row, rStroke = UI.card(list, 54)
					local av = Instance.new("ImageLabel")
					av.Size = UDim2.new(0, 38, 0, 38)
					av.Position = UDim2.new(0, 8, 0.5, -19)
					av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(p.UserId) .. "&w=48&h=48"
					av.BorderSizePixel = 0
					av.Parent = row
					UI.bind(av, "BackgroundColor3", "surface2")
					UI.corner(av, "full")
					UI.stroke(av, "accent", 1.5, 0.3)
					local n = Instance.new("TextLabel")
					n.Size = UDim2.new(1, -120, 0, 18)
					n.Position = UDim2.new(0, 54, 0, 9)
					n.BackgroundTransparency = 1
					n.Text = p.DisplayName or p.Name
					n.Font = Enum.Font.GothamBold
					n.TextSize = 13.5
					n.TextXAlignment = Enum.TextXAlignment.Left
					n.TextTruncate = Enum.TextTruncate.AtEnd
					n.Parent = row
					UI.bind(n, "TextColor3", "text")
					local u = Instance.new("TextLabel")
					u.Size = UDim2.new(1, -120, 0, 14)
					u.Position = UDim2.new(0, 54, 0, 28)
					u.BackgroundTransparency = 1
					u.Text = "@" .. p.Name
					u.Font = Enum.Font.GothamMedium
					u.TextSize = 11.5
					u.TextXAlignment = Enum.TextXAlignment.Left
					u.TextTruncate = Enum.TextTruncate.AtEnd
					u.Parent = row
					UI.bind(u, "TextColor3", "sub")
					local d = Instance.new("TextLabel")
					d.Size = UDim2.new(0, 60, 0, 16)
					d.Position = UDim2.new(1, -68, 0.5, -8)
					d.BackgroundTransparency = 1
					d.Text = "-"
					d.Font = Enum.Font.GothamBold
					d.TextSize = 11.5
					d.TextXAlignment = Enum.TextXAlignment.Right
					d.Parent = row
					UI.bind(d, "TextColor3", "accent")
					local check = Instance.new("TextLabel")
					check.Size = UDim2.new(0, 18, 0, 18)
					check.Position = UDim2.new(0, 36, 0, 30)
					check.BackgroundColor3 = Color3.fromRGB(0, 210, 120)
					check.Text = ""
					check.TextColor3 = Color3.fromRGB(255, 255, 255)
					check.Font = Enum.Font.GothamBlack
					check.TextSize = 11
					check.Visible = false
					check.ZIndex = 3
					check:SetAttribute("PPNoTheme", true)
					check.Parent = row
					UI.corner(check, "full")
					local btn = Instance.new("TextButton")
					btn.Size = UDim2.new(1, 0, 1, 0)
					btn.BackgroundTransparency = 1
					btn.Text = ""
					btn.ZIndex = 4
					btn.Parent = row
					UI.hookRowFx(row, btn, function()
						selected = p
						paint()
						if onSelect then onSelect(p) end
					end)
					rows[p] = {row = row, stroke = rStroke, dist = d, check = check}
				end
			end
		end
		if count == 0 then
			local e = Instance.new("TextLabel")
			e.Size = UDim2.new(1, 0, 0, 40)
			e.BackgroundTransparency = 1
			e.Text = (q == "") and "ยังไม่มีผู้เล่นคนอื่นในเซิร์ฟ" or "ไม่พบผู้เล่นที่ค้นหา"
			e.Font = Enum.Font.GothamMedium
			e.TextSize = 12.5
			e.Parent = list
			UI.bind(e, "TextColor3", "sub")
			emptyLabel = e
		end
		paint()
	end

	function api.getSelected() return selected end
	function api.setSelected(p)
		selected = p
		paint()
	end

	sb:GetPropertyChangedSignal("Text"):Connect(api.refresh)
	local c1 = Players.PlayerAdded:Connect(function() task.defer(api.refresh) end)
	local c2 = Players.PlayerRemoving:Connect(function(p)
		if p == selected then
			selected = nil
			if onSelect then pcall(onSelect, nil) end
		end
		task.defer(api.refresh)
	end)
	gui.Destroying:Connect(function()
		pcall(function() c1:Disconnect() end)
		pcall(function() c2:Disconnect() end)
	end)
	-- อัปเดตระยะทางทุก 1 วินาที
	task.spawn(function()
		while scriptAlive and gui.Parent do
			local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			for p, r in pairs(rows) do
				do
					local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if myRoot and tr then
						r.dist.Text = formatStatDiff(math.floor((myRoot.Position - tr.Position).Magnitude)) .. " m"
					else
						r.dist.Text = "-"
					end
				end
			end
			task.wait(1)
		end
	end)
	api.refresh()
	return api
end

-- v3.1: แถวช่องกรอกข้อความ (ใช้เป็นตัวกรองชื่อ)
function UI.filterRow(parent, labelText, defaultText, placeholder, onChange)
	local row = UI.card(parent, 44)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(0.44, -14, 1, 0)
	l.Position = UDim2.new(0, 14, 0, 0)
	l.BackgroundTransparency = 1
	l.Text = labelText
	l.Font = Enum.Font.GothamMedium
	l.TextSize = 12
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Parent = row
	UI.bind(l, "TextColor3", "text")

	local box = Instance.new("TextBox")
	box.Size = UDim2.new(0.56, -22, 0, 28)
	box.Position = UDim2.new(0.44, 4, 0.5, -14)
	box.BorderSizePixel = 0
	box.Text = tostring(defaultText or "")
	box.PlaceholderText = placeholder or ""
	box.Font = Enum.Font.GothamBold
	box.TextSize = 12
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.ClearTextOnFocus = false
	box.TextTruncate = Enum.TextTruncate.AtEnd
	box.Parent = row
	UI.bind(box, "BackgroundColor3", "bg")
	UI.bind(box, "BackgroundTransparency", "T:soft")
	UI.bind(box, "TextColor3", "accent")
	UI.bind(box, "PlaceholderColor3", "sub")
	UI.corner(box, "full")
	local bs = UI.stroke(box, "stroke", 1, 0.3)
	box.Focused:Connect(function()
		TweenService:Create(bs, TweenInfo.new(0.15), {Color = UI.accent(), Transparency = 0}):Play()
	end)
	box.FocusLost:Connect(function()
		TweenService:Create(bs, TweenInfo.new(0.15), {Color = UI.color("stroke"), Transparency = 0.3}):Play()
		onChange(box.Text)
	end)
	UI.filterBoxes = UI.filterBoxes or {}
	UI.filterBoxes[labelText] = box -- v3.6: ให้ Inspector ส่งชื่อมาใส่ได้
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = box
	return box
end

-- v3.1: ตรวจแอดมิน/ทีมงานในเซิร์ฟ
UI.adminWarned = {}
-- v3.12: ตรวจจากแรงก์/ตำแหน่งในกลุ่มเกม (เดิมนับทุกคนที่อยู่ในกลุ่ม -> ผู้เล่นทั่วไปโดนจับหมด)
--  นับเป็นทีมงานเมื่อ: เป็นเจ้าของเกม • แรงก์ 255 (เจ้าของกลุ่ม) • แรงก์ >= ค่าที่ตั้ง (ค่าเริ่มต้น 200)
--                      • หรือชื่อตำแหน่งในกลุ่มเป็นคำของทีมงาน (Admin, Moderator, Staff, Developer ...)
--  ไม่ดูชื่อผู้เล่นแล้ว (ใครก็ตั้งชื่อว่า Admin ได้)
UI._staffCache = {}
UI.STAFF_ROLE_WORDS = {"admin", "administrator", "mod", "moderator", "staff", "owner", "developer", "dev",
	"creator", "manager", "founder", "co-owner", "cofounder", "แอดมิน", "ผู้ดูแล", "ทีมงาน", "ผู้พัฒนา"}
function UI.roleIsStaff(role)
	role = string.lower(tostring(role or ""))
	if role == "" or role == "guest" or role == "member" then return false end
	for _, w in ipairs(UI.STAFF_ROLE_WORDS) do
		if string.match(w, "^[%a%-]+$") then
			-- ต้องเป็นคำเต็ม: "Mod" ใช่ แต่ "Model" / "Devoted" ไม่ใช่
			local pat = "%f[%a]" .. string.gsub(w, "%-", "%%-") .. "%f[%A]"
			if string.find(role, pat) then return true end
		elseif string.find(role, w, 1, true) then
			return true
		end
	end
	return false
end

function UI.staffGroups()
	local list = {}
	if game.CreatorType == Enum.CreatorType.Group then table.insert(list, game.CreatorId) end
	local extra = tonumber(state.adminExtraGroup) or 0
	if extra > 0 and extra ~= game.CreatorId then table.insert(list, extra) end
	return list
end

-- คืนค่า: เป็นทีมงานไหม, เหตุผล, ข้อมูลแรงก์ (ใช้แสดงในหน้าต่างตรวจ)
function UI.isLikelyStaff(p, fresh)
	if not p then return false end
	local c = UI._staffCache[p.UserId]
	if c and not fresh and os.clock() - c.t < 300 then return c.v, c.why, c end
	local v, why = false, nil
	local info = {groups = {}}
	if game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId then
		v, why = true, "เจ้าของเกม"
	end
	local minRank = math.clamp(math.floor(tonumber(state.adminMinRank) or 200), 2, 255)
	for _, gid in ipairs(UI.staffGroups()) do
		local okR, rank = pcall(function() return p:GetRankInGroup(gid) end)
		local okN, role = pcall(function() return p:GetRoleInGroup(gid) end)
		rank = okR and (tonumber(rank) or 0) or 0
		role = okN and tostring(role or "") or ""
		table.insert(info.groups, {id = gid, rank = rank, role = role})
		if not v and rank > 0 then
			if rank >= 255 then
				v, why = true, "เจ้าของกลุ่ม (แรงก์ 255)"
			elseif rank >= minRank then
				v, why = true, string.format("แรงก์ %d \"%s\" (เกณฑ์ %d)", rank, role, minRank)
			elseif UI.roleIsStaff(role) then
				v, why = true, string.format("ตำแหน่ง \"%s\" (แรงก์ %d)", role, rank)
			end
		end
	end
	info.v, info.why, info.t = v, why, os.clock()
	UI._staffCache[p.UserId] = info
	return v, why, info
end

function UI.scanAdmins()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and not UI.adminWarned[p.UserId] then
			local isStaff, why = UI.isLikelyStaff(p)
			if isStaff then
				UI.adminWarned[p.UserId] = true
				sendNotification("⚠ พบแอดมิน/ทีมงาน", string.format("%s (%s)", p.DisplayName or p.Name, why), Color3.fromRGB(255, 80, 80))
				if state.adminAutoHop and UI.serverHop then
					-- กันเด้งรัว: ย้ายได้ไม่เกิน 1 ครั้ง / 2 นาที และเช็คซ้ำว่าคนนั้นยังอยู่
					if os.clock() - (UI._lastAdminHop or -1000) < 120 then
						sendNotification("ย้ายเซิร์ฟอัตโนมัติ", "เพิ่งย้ายไปเมื่อไม่นานนี้ รอสักพักก่อนย้ายอีก", Color3.fromRGB(255, 160, 0))
					else
						UI._lastAdminHop = os.clock()
						task.delay(3, function()
							if p.Parent then pcall(UI.serverHop, "random") end
						end)
					end
				end
			end
		end
	end
end

-- หน้าต่างตรวจแรงก์ทุกคนในเซิร์ฟ (ใช้ตั้งเกณฑ์ให้เหมาะกับเกม)
function UI.openStaffCheck()
	for _, root in ipairs({targetContainer, playerGui}) do
		pcall(function()
			local old = root and root:FindFirstChild("Phumipad_StaffCheck")
			if old then old:Destroy() end
		end)
	end
	local w = UI.window("Phumipad_StaffCheck", "ตรวจแรงก์ในกลุ่มเกม", "🛡", 340)
	local head = addSectionLabel(w.content, "กำลังตรวจ...")
	local sc = Instance.new("ScrollingFrame")
	sc.Size = UDim2.new(1, 0, 0, 300)
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.ScrollBarThickness = 3
	sc.CanvasSize = UDim2.new(0, 0, 0, 0)
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.LayoutOrder = getOrder()
	sc.Parent = w.content
	UI.bind(sc, "ScrollBarImageColor3", "accent")
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, 4)
	ll.Parent = sc
	local function run()
		UI.clearChildren(sc)
		local groups = UI.staffGroups()
		if #groups == 0 and game.CreatorType ~= Enum.CreatorType.User then
			head.Text = "เกมนี้ไม่มีกลุ่มเจ้าของ"
		else
			head.Text = string.format("%s • เกณฑ์แรงก์ %d", game.CreatorType == Enum.CreatorType.Group
				and ("กลุ่มเกม ID " .. game.CreatorId) or ("เจ้าของเกม UserId " .. game.CreatorId),
				math.floor(tonumber(state.adminMinRank) or 200))
		end
		task.spawn(function()
			local rows = {}
			for _, p in ipairs(Players:GetPlayers()) do
				local v, why, info = UI.isLikelyStaff(p, true)
				local g = info and info.groups[1]
				table.insert(rows, {p = p, v = v, why = why, rank = g and g.rank or 0, role = g and g.role or "-"})
			end
			table.sort(rows, function(x, y) return x.rank > y.rank end)
			if not sc.Parent then return end
			for i, r in ipairs(rows) do
				local l = Instance.new("TextLabel")
				l.Size = UDim2.new(1, -6, 0, 0)
				l.AutomaticSize = Enum.AutomaticSize.Y
				l.BackgroundTransparency = 1
				l.RichText = true
				l.TextWrapped = true
				l.TextXAlignment = Enum.TextXAlignment.Left
				l.Font = Enum.Font.GothamMedium
				l.TextSize = 11.5
				l.LayoutOrder = i
				local name = string.gsub(r.p.DisplayName .. " (@" .. r.p.Name .. ")", "[<>&]", "")
				local role = string.gsub(tostring(r.role), "[<>&]", "")
				l.Text = string.format("%s <b>%s</b>%s\n<font color=\"#8FA0C0\">แรงก์ %d • %s</font>%s",
					r.v and "<font color=\"#FF5A6E\">⚠</font>" or "<font color=\"#00E68C\">✓</font>",
					name, r.p == player and " (คุณ)" or "", r.rank, role ~= "" and role or "-",
					r.v and ("  <font color=\"#FF5A6E\">" .. string.gsub(tostring(r.why), "[<>&]", "") .. "</font>") or "")
				l.Parent = sc
				UI.bind(l, "TextColor3", "text")
			end
		end)
	end
	UI.button(w.content, "🔄  ตรวจใหม่", "ghost", run)
	run()
end

-- v3.1: Anti-Kick ฝั่งเครื่องเรา (ใช้ได้เฉพาะ executor ที่รองรับ hookmetamethod)
UI.antiKickReady = false
function UI.enableAntiKick()
	if UI.antiKickReady then return true end
	local ok = pcall(function()
		local hook = hookmetamethod
		local check = checkcaller
		if type(hook) ~= "function" or type(check) ~= "function" then error("unsupported") end
		local old
		old = hook(game, "__namecall", function(selfObj, ...)
			local method = getnamecallmethod and getnamecallmethod() or ""
			if not check() and string.lower(tostring(method)) == "kick" and selfObj == player then
				sendNotification("Anti-Kick", "บล็อกการ Kick ไว้แล้ว", Color3.fromRGB(0, 210, 130))
				return nil
			end
			return old(selfObj, ...)
		end)
	end)
	UI.antiKickReady = ok
	if not ok then
		state.antiKick = false
		sendNotification("Anti-Kick", "executor นี้ไม่รองรับ (ต้องมี hookmetamethod)", Color3.fromRGB(255, 80, 80))
	end
	return ok
end

-- ================== INITIALIZE TABS & PAGES ==================
-- ---------- v3.4: คำอธิบายปุ่ม ⓘ ของเมนูใหม่ ----------
UI.INFO["X-Ray (โปร่งใส %)"] = {use = "เปิดสวิตช์เพื่อมองทะลุผนัง/สิ่งของ ค่าในช่อง = ความโปร่งใส 0-95% (ยิ่งมากยิ่งใส)",
	how = "ตั้ง LocalTransparencyModifier ของทุกชิ้นส่วนในแมพ (ยกเว้นตัวละครผู้เล่นและ NPC) มีผลแค่บนจอเรา ปิดแล้วคืนค่าเดิมทั้งหมด",
	note = "แมพใหญ่มากอาจกระตุกแวบหนึ่งตอนเปิดครั้งแรก"}
UI.INFO["Crosshair (ขนาด)"] = {use = "เปิดสวิตช์เพื่อแสดงเป้ากลางจอ ค่าในช่อง = ขนาด เลือกรูปแบบ (+, X, จุด, วงกลม) และสีได้จากปุ่มด้านล่าง",
	how = "วาด GUI เล็กๆ ไว้กลางจอพอดี (ไม่สนแถบด้านบนของ Roblox) สี Accent จะเปลี่ยนตามธีมอัตโนมัติ"}
UI.INFO["Streamer Mode (ซ่อนชื่อเรา)"] = {use = "เปิดก่อนอัดคลิป/สตรีม/แคปจอ ชื่อเราบนหัวและใน UI ของเกมจะถูกแทนด้วยชื่อที่ตั้งไว้ด้านล่าง",
	how = "ซ่อนป้ายชื่อเหนือหัวตัวเรา ซ่อนรายชื่อผู้เล่น (Player List) และไล่แทนชื่อเราในข้อความ UI ของเกมทุก 1 วินาที เฉพาะบนจอเรา",
	note = "คนอื่นยังเห็นชื่อจริงตามปกติ • ปุ่มปิดหมด (Panic) จะไม่ปิดเมนูนี้"}
UI.INFO["Waypoint ESP (แสดงจุดในโลก)"] = {use = "เปิดแล้วจะเห็นป้าย 📍 ชื่อจุดวาร์ปที่บันทึกไว้ พร้อมระยะห่าง มองเห็นทะลุผนัง",
	how = "สร้างจุดยึด (Attachment) ฝั่งเครื่องเราตรงตำแหน่งที่บันทึก แล้วติดป้าย BillboardGui ไว้ อัปเดตระยะทุก 0.2 วิ"}
UI.INFO["วาร์ปกลับจุดตายล่าสุด"] = {use = "แตะเพื่อวาร์ปกลับไปยังตำแหน่งที่ตัวละครตายครั้งล่าสุด",
	how = "จำ CFrame ของตัวละครตอนตาย แล้ววาร์ปแบบเดียวกับจุดวาร์ป (ถ้าเปิด Smooth Tween จะเลื่อนนุ่มๆ)"}
UI.INFO["Auto กลับจุดตายหลังเกิดใหม่"] = {use = "เปิดไว้ เมื่อตายแล้วเกิดใหม่ จะวาร์ปกลับจุดตายให้เองอัตโนมัติ",
	how = "หลังเกิดใหม่ รอ 1.2 วิให้เกมวางตัวละครเสร็จ แล้ววาร์ปกลับ (เฉพาะกรณีตายภายใน 2 นาที)",
	note = "บางเกมมีจุดเกิดบังคับหรือกันวาร์ป อาจดึงตัวกลับ"}
UI.INFO["Income HUD (ลอยบนจอ)"] = {use = "เปิดเพื่อแสดงกล่องเล็กบนจอ บอกรายได้และอัตราต่อชั่วโมงของ 2 ค่าแรก ลากย้ายได้",
	how = "อ่านค่าเดียวกับหมวดสรุปรายได้ อัปเดตทุก 1 วินาที"}
UI.INFO["Server Browser (เลือกเซิร์ฟเอง)"] = {use = "แตะเพื่อเปิดรายชื่อเซิร์ฟ เรียงตามคนน้อย/คนเยอะ/Ping ต่ำ แล้วกด 'เข้า' เซิร์ฟที่ต้องการ",
	how = "ดึงรายชื่อเซิร์ฟสาธารณะของเกมนี้ (สูงสุด 300 เซิร์ฟ) แสดงจำนวนคน Ping และ FPS ของเซิร์ฟ",
	note = "ต้องใช้ executor ที่รองรับ game:HttpGet"}

-- ---------- v3.6: คำอธิบายปุ่ม ⓘ ----------
UI.INFO["Air Walk (เดินบนอากาศ/น้ำ)"] = {use = "เปิดแล้วเดินออกจากขอบได้เลย จะเดินบนอากาศที่ระดับเดิม • ปุ่ม ▲▼ ด้านขวาจอ (หรือ E/Q บน PC) กดค้างเพื่อขึ้น/ลงระดับ",
	how = "สร้างพื้นโปร่งใสใต้เท้าที่ตามตัวเราทุกเฟรม (ฝั่งเครื่องเรา) ถ้าวาร์ปหรือเกิดใหม่ที่ต่ำกว่า พื้นจะย้ายลงตามอัตโนมัติ",
	note = "ใช้คู่กับ Fly ไม่ได้ (Fly ใช้ E/Q เหมือนกัน)"}
UI.INFO["Wall Climb (ความเร็วปีน)"] = {use = "เปิดแล้วเดินเข้าหากำแพง ตัวละครจะไต่ขึ้นเอง ค่าในช่อง = ความเร็วปีน",
	how = "ยิงเส้นตรวจ (Raycast) ไปทางที่เดิน ถ้าเจอผนังตั้ง จะดันความเร็วแนวตั้งขึ้นจนพ้นขอบ"}
UI.INFO["Anti-Void (ระยะตก studs)"] = {use = "เปิดทิ้งไว้ ถ้าตกแมพหรือตกลงไปลึกกว่าค่าในช่อง จะวาร์ปกลับจุดล่าสุดที่ยืนอยู่ให้เอง",
	how = "จำตำแหน่งที่ยืนบนพื้นทุก 0.4 วิ ถ้าร่วงลงลึกเกินกำหนด หรือใกล้ระดับที่เกมลบตัวละคร จะวาร์ปกลับทันที",
	note = "ไม่ทำงานตอนเปิด Fly/Freecam • ถ้าเกมมีหน้าผาสูงที่ตั้งใจให้กระโดด ให้ตั้งค่าระยะสูงขึ้น"}
UI.INFO["Object Inspector (แตะวัตถุดูข้อมูล)"] = {use = "เปิดแล้วแตะ/คลิกวัตถุในเกม จะขึ้นหน้าต่างบอกชื่อ ประเภท Path ตำแหน่ง ปุ่มโต้ตอบ และมีปุ่มคัดลอก/ส่งชื่อไป Object ESP, Auto Collect, Auto Interact",
	how = "ยิง Raycast จากจุดที่แตะ แล้วอ่านข้อมูลวัตถุที่โดน ไฮไลต์วัตถุนั้นไว้ให้เห็น กด 'เลือกตัวแม่' เพื่อขึ้นไปดู Model ที่ครอบอยู่",
	note = "การลากหมุนกล้องจะไม่นับเป็นการแตะ • PC กด Ctrl/Alt ค้างตอนคลิก = Click TP / Click Delete ตามเดิม"}
UI.INFO["Low HP Escape (เลือด %)"] = {use = "กด 'ตั้งจุดปลอดภัย' ก่อน แล้วเปิดสวิตช์ เมื่อเลือดต่ำกว่า % ที่ตั้ง จะวาร์ปไปจุดปลอดภัยทันที",
	how = "เช็คเลือดทุก 0.1 วิ วาร์ปครั้งเดียวต่อการเลือดลด แล้วรอจนเลือดฟื้นเกินค่าที่ตั้ง +10% ถึงจะพร้อมทำงานอีกครั้ง"}
UI.INFO["ตั้งเวลาออกเกม (นาที)"] = {use = "ใส่จำนวนนาทีแล้วเปิดสวิตช์ ครบเวลาจะออกเกมเอง (เตือนล่วงหน้า 1 นาที) เหมาะกับฟาร์มทิ้งไว้ก่อนนอน",
	how = "นับถอยหลังแล้วบันทึก Config ก่อนออก ระบบ Auto Rejoin จะไม่ดึงกลับเข้าเกมเมื่อเป็นการออกจากตัวตั้งเวลา",
	note = "ไม่จำสถานะเปิดไว้ เปิดสคริปต์ใหม่ต้องเปิดเองทุกครั้ง (กันออกเกมโดยไม่ตั้งใจ)"}
UI.INFO["ออกเกมเมื่อถึงเป้าหมายรายได้ (Earn)"] = {use = "ตั้งเป้าหมายในแท็บ 💰 Earn ก่อน แล้วเปิดสวิตช์นี้ เมื่อรายได้ถึงเป้าจะออกเกมให้เอง",
	how = "ใช้ค่าเดียวกับหมวดเป้าหมายของแท็บ Earn"}
UI.INFO["ประวัติแจ้งเตือน"] = {use = "แตะเพื่อดูการแจ้งเตือนย้อนหลัง 100 รายการล่าสุด พร้อมเวลา",
	how = "เก็บทุกข้อความที่เด้งขึ้นมุมจอไว้ในหน่วยความจำ (ล้างเมื่อปิดสคริปต์)"}
UI.INFO["Unlock Zoom (ระยะซูมสูงสุด)"] = {use = "เปิดแล้วซูมกล้องออกได้ไกลถึงค่าในช่อง และปลดล็อกเกมที่บังคับมุมมองบุคคลที่ 1",
	how = "ตั้ง CameraMaxZoomDistance ของเราซ้ำทุก 1 วิ (กันเกมตั้งกลับ) ปิดแล้วคืนค่าเดิมของเกม"}
UI.INFO["Remove Fog / Blur (ลบหมอก)"] = {use = "เปิดเพื่อลบหมอก ทำให้มองได้ไกล และปิดเอฟเฟกต์เบลอ",
	how = "ดันระยะหมอกของ Lighting ไปไกลสุด ตั้ง Atmosphere ให้ใส และปิด Blur/DepthOfField ซ้ำทุก 1 วิ ปิดแล้วคืนค่าเดิม"}
UI.INFO["Minimap (ระยะ studs)"] = {use = "เปิดเพื่อแสดงเรดาร์วงกลมมุมขวาบน ค่าในช่อง = รัศมีที่มองเห็น ลากย้ายตำแหน่งได้",
	how = "อัปเดต 10 ครั้ง/วินาที หมุนตามกล้อง ผู้เล่นใช้สีทีม NPC เป็นสีเหลือง"}
UI.INFO["Hide Game UI (ซ่อน UI ของเกม)"] = {use = "เปิดเพื่อซ่อนหน้าจอ UI ทั้งหมดของเกม เหมาะกับแคปภาพ/อัดคลิป เมนู Phumipad ยังอยู่",
	how = "ปิด ScreenGui ของเกมและ UI หลักของ Roblox (แชท/กระเป๋า/รายชื่อ) ไม่ซ่อนจอยและปุ่มกระโดดบนมือถือ ปิดแล้วคืนทุกอย่าง"}

-- ---------- v3.8: คำอธิบายปุ่ม ⓘ ----------
UI.INFO["รันสคริปต์ซ้ำหลังย้ายเซิร์ฟ"] = {use = "ใส่วิธีโหลดสคริปต์ในช่องด้านล่างก่อน แล้วเปิดสวิตช์ เวลา Server Hop / Rejoin / Auto Rejoin / Server Browser สคริปต์จะรันเองในเซิร์ฟใหม่ พร้อม Config เดิม",
	how = "ตอนเริ่มย้ายเซิร์ฟจะฝากโค้ดโหลดไว้กับ executor (queue_on_teleport) ครั้งเดียวต่อการย้าย กันรันซ้อน",
	note = "ต้องใช้ executor ที่มี queue_on_teleport • การออกเกมจากตัวตั้งเวลาไม่นับ (ไม่ได้ย้ายเซิร์ฟ)"}
UI.INFO["รีเซ็ตตัวละคร (เกิดใหม่)"] = {use = "แตะ 2 ครั้งภายใน 3 วิ ตัวละครจะตายแล้วเกิดใหม่ ใช้ได้แม้เกมซ่อนปุ่ม Reset",
	how = "สั่ง Humanoid เข้าสถานะตาย + ตั้งเลือดเป็น 0 ถ้ายังไม่ตายใน 1.5 วิ จะแยกข้อต่อตัวละคร",
	note = "ถ้าเปิด 'Auto กลับจุดตาย' ไว้ จะวาร์ปกลับที่เดิมหลังเกิดใหม่"}
UI.INFO["ปลดล็อก FPS (สูงสุด)"] = {use = "ใส่ FPS สูงสุดที่ต้องการ (เช่น 120 / 144 / 240 / 999 = แทบไม่จำกัด) แล้วเปิดสวิตช์",
	how = "สั่ง setfpscap ของ executor ปิดแล้วกลับเป็น 60 • ระหว่างเปิด Battery Saver จะใช้ค่าของ Saver ก่อน แล้วกลับมาค่านี้เมื่อปลดล็อก",
	note = "FPS จริงขึ้นกับเครื่องและจอ เครื่องร้อน/แบตหมดเร็วขึ้น"}
UI.INFO["เตือน Ping สูง (ms)"] = {use = "เปิดแล้วถ้า Ping สูงกว่าค่าที่ตั้งต่อเนื่อง 10 วิ จะแจ้งเตือน (ซ้ำได้ทุก 1 นาที)",
	how = "วัด Ping จาก Stats ของ Roblox ทุก 1 วินาที ค่าปัจจุบันดูได้ที่หัวหมวดนี้"}
UI.INFO["เตือน FPS ต่ำ"] = {use = "เปิดแล้วถ้า FPS ต่ำกว่าค่าที่ตั้งต่อเนื่อง 10 วิ จะแจ้งเตือน",
	how = "นับเฟรมจริงทุก 1 วินาที ไม่นับช่วงเปิด Battery Saver (เพราะจำกัด FPS ไว้เอง)"}
UI.INFO["ย้ายเซิร์ฟอัตโนมัติเมื่อ Ping สูงนาน 30 วิ"] = {use = "ใช้คู่กับ 'เตือน Ping สูง' ถ้า Ping สูงเกินค่าที่ตั้งนาน 30 วิ จะย้ายเซิร์ฟให้เอง",
	how = "เรียกระบบ Server Hop แบบสุ่มครั้งเดียวต่อการเปิดสวิตช์",
	note = "เปิด 'รันสคริปต์ซ้ำหลังย้ายเซิร์ฟ' ด้วย สคริปต์จะกลับมาทำงานเองในเซิร์ฟใหม่"}
UI.INFO["แจ้งเตือนเพื่อนเข้าเซิร์ฟ"] = {use = "เปิดไว้ เมื่อเพื่อน Roblox เข้าหรือออกจากเซิร์ฟนี้ จะมีแจ้งเตือนแยกสีเขียว",
	how = "เช็คด้วย IsFriendsWith ทุกครั้งที่มีผู้เล่นเข้า/ออก ตอนเปิดสวิตช์จะบอกว่ามีเพื่อนในเซิร์ฟตอนนี้กี่คน"}
UI.INFO["บันทึกรายได้ลงไฟล์ (ทุก 1 นาที)"] = {use = "เปิดไว้ รายได้ของรอบเล่นนี้จะถูกบันทึกทุก 1 นาที ดูย้อนหลังได้ที่ปุ่ม 'ดูประวัติรายได้'",
	how = "เขียนไฟล์ JSON แยกตามเกมในโฟลเดอร์ PhumipadPro เก็บ 30 รอบล่าสุด คัดลอกออกเป็น CSV ได้"}
UI.INFO["โหมดกะทัดรัด (แถวเตี้ยลง)"] = {use = "เปิดเพื่อให้แถวเมนูเตี้ยลงประมาณ 20% และระยะห่างน้อยลง เห็นเมนูได้มากขึ้นบนจอมือถือ",
	how = "ปรับความสูงของการ์ดทุกใบและระยะห่างของรายการ ปิดแล้วกลับขนาดเดิม"}

-- ---------- v3.9: คำอธิบายปุ่ม ⓘ ----------
UI.INFO["ย้อนกลับจุดก่อนวาร์ป (Undo TP)"] = {use = "แตะเพื่อกลับไปยังจุดก่อนวาร์ปครั้งล่าสุด แตะซ้ำเพื่อย้อนต่อ (จำได้ 10 จุด)",
	how = "ตรวจทุกครั้งที่ตัวละครกระโดดตำแหน่งเกิน 25 studs ในเฟรมเดียว (วาร์ปจากเมนูไหนหรือจากเกมก็จดหมด) และจดก่อนเริ่ม Smooth Tween",
	note = "ไม่จดระหว่าง Run Route / เล่น Macro และไม่จดจุดที่กำลังตกแมพ"}
UI.INFO["Trail เส้นทางที่เดินผ่าน (จำนวนจุด)"] = {use = "เปิดแล้วจะมีเส้นเรืองแสงตามทางที่เดินมา ค่าในช่อง = ความยาวเส้น (จำนวนจุด) เกินแล้วจุดเก่าจะหายไปเอง",
	how = "วางจุดทุก 2 studs ที่เดินผ่าน แล้วเชื่อมด้วยเส้น Beam ฝั่งเครื่องเรา ถ้าวาร์ปไกลจะเริ่มเส้นใหม่ ไม่ลากเส้นข้าม"}
UI.INFO["ไม้บรรทัดวัดระยะ (แตะจุดที่จะวัด)"] = {use = "โหมดจุดถึงจุด: แตะจุด A แล้วจุด B จะขึ้นระยะ • โหมดจากตัวเรา: แตะจุดเดียว ระยะจะอัปเดตสดตามที่เราเดิน",
	how = "บอกระยะตรง, ระยะแนวราบ และความสูงต่างกัน หน่วย studs (1 stud ≈ 0.28 เมตร)",
	note = "ใช้การแตะเหมือน Inspector / Click Delete จึงสลับปิดกันอัตโนมัติ"}
UI.INFO["ข้อมูลผู้เล่น (Player Info)"] = {use = "เลือกผู้เล่นจากรายชื่อ จะเห็นรูป อายุบัญชี วันสร้างบัญชี Premium ทีม ระยะ ทิศทาง เลือด ความเร็ว ของที่ถือ Leaderstats ฯลฯ อัปเดตสดทุก 0.5 วิ",
	how = "อ่านข้อมูลสาธารณะของผู้เล่นใน Roblox และตัวละครในเซิร์ฟ มีปุ่มคัดลอกลิงก์โปรไฟล์ / UserId / ชื่อ วาร์ปไปหา ไฮไลต์ และส่องกล้อง",
	note = "วันสร้างบัญชีคำนวณจากอายุบัญชี (วัน) จึงเป็นค่าประมาณ"}
UI.INFO["จัดลำดับ Route (เลือกจุด / เรียงลำดับ)"] = {use = "เปิดหน้าต่างเลือกว่าจะวนจุดไหน (ติ๊กถูก = ใช้) และเรียงลำดับด้วยปุ่ม ▲▼ เลือกโหมดวนรอบ / ไป-กลับ / สุ่มลำดับ ด้านล่าง",
	how = "บันทึกลำดับและจุดที่ข้ามลง Config จุดที่เพิ่มใหม่จะต่อท้ายลำดับให้อัตโนมัติ"}

-- ---------- v3.10: คำอธิบายปุ่ม ⓘ ----------
UI.INFO["แสดง Quick Bar บนจอ"] = {use = "เปิดเพื่อแสดงแถบปุ่มลอยข้างจอ แตะปุ่มเพื่อเปิด/ปิดเมนูนั้นได้ทันทีโดยไม่ต้องเปิดหน้าต่าง",
	how = "ปุ่มเปลี่ยนสีตามสถานะทุก 0.3 วิ ลากแถบ ⋮⋮ ด้านบนเพื่อย้าย (ไม่ตกขอบจอ) เลือกปุ่มได้ที่ 'จัดการ Quick Bar'"}
UI.INFO["จัดการ Quick Bar (เลือก / เรียงปุ่ม)"] = {use = "ค้นหาเมนูแล้วกด + เพิ่ม (สูงสุด 6 ปุ่ม) เรียงลำดับด้วย ▲▼ หรือเอาออก",
	how = "ใส่ได้ทั้งสวิตช์และปุ่มเครื่องมือ (เช่น Server Hop, Undo TP) บันทึกลง Config"}
UI.INFO["จัดการชุดเมนู / บันทึกชุดใหม่"] = {use = "เปิดเมนูที่ต้องการให้ครบก่อน แล้วตั้งชื่อและกด 'บันทึกเมนูที่เปิดอยู่ตอนนี้เป็นชุดใหม่' ครั้งหน้ากดเปิดชุดเดียวได้ทุกเมนู",
	how = "ปุ่มเปิด = เปิดทุกเมนูในชุด (เมนูที่ชนกันจะสลับให้อัตโนมัติ) • ปุ่มปิด = ปิดทุกเมนูในชุด • มีชุดสำเร็จรูป 4 ชุดให้ใช้ทันที"}
UI.INFO["เปิดใช้กฎอัตโนมัติ"] = {use = "สวิตช์หลักของกฎทั้งหมด ตั้งกฎได้ที่ปุ่ม 'ตั้งค่ากฎอัตโนมัติ'",
	how = "เช็คเงื่อนไขทุก 1 วินาที เมื่อเงื่อนไขเพิ่งเป็นจริงจะทำ 1 ครั้งพร้อมแจ้งเตือน แล้วรอจนเงื่อนไขหายไปก่อนถึงจะทำงานได้อีก",
	note = "ปุ่มปิดหมด (Panic) ไม่ปิดสวิตช์นี้"}
UI.INFO["ตั้งค่ากฎอัตโนมัติ (เพิ่ม / แก้ / ลบ)"] = {use = "เลือก 1) เงื่อนไข ใส่ค่า (ถ้ามี) 2) สิ่งที่จะทำ ใส่ชื่อเมนู/ชุดเมนู (ถ้าต้องใช้) แล้วกด 'เพิ่มกฎนี้' ตั้งได้ 20 กฎ",
	how = "เงื่อนไข: แอดมินเข้า, เลือดต่ำ, ถึงเป้ารายได้, Ping สูง, FPS ต่ำ, ผู้เล่นเข้าใกล้, คนในเซิร์ฟเยอะ, ตาย, ครบเวลา • สิ่งที่ทำ: ปิดหมด, เปิด/ปิดเมนู, เปิดชุดเมนู, หยุดระบบ Auto, วาร์ปจุดปลอดภัย, ย้ายเซิร์ฟ, ออกเกม, แจ้งเตือน",
	note = "ชื่อเมนูพิมพ์บางส่วนได้ เช่น 'collect' จะหา Auto Collect ให้เอง"}

-- ---------- v3.11: คำอธิบาย + คำแปล ESP ----------
UI.INFO["Player ESP (with HP%)"] = {use = "เปิดเพื่อเห็นผู้เล่นทุกคนทะลุผนัง พร้อมป้ายข้อมูลเหนือหัว เลือกระดับรายละเอียดได้ด้านล่าง (พื้นฐาน / ปกติ / ละเอียดสุด)",
	how = "ป้ายมีชื่อ (สีตามทีม), หลอดเลือดเปลี่ยนสีเขียว→แดง, เลือดจริง, ระยะ, ความสูงต่างจากเรา (↑↓), @ชื่อผู้ใช้, ทีม, ของที่ถือ, สถานะ (เดิน/กระโดด/นั่ง/ว่ายน้ำ...), อายุบัญชี, ป้ายเตือน, หันมาทางเรา, Leaderstats • ข้อความอัปเดต 5 ครั้ง/วิ จึงไม่หนักเครื่อง",
	note = "คนที่อยู่ไกลเกิน 'ระยะแสดงรายละเอียด' จะเหลือป้ายแบบพื้นฐาน กันจอรก • เกิน 'ระยะ ESP สูงสุด' จะไม่แสดง"}
UI.INFO["พื้นหลังป้าย ESP (อ่านง่ายขึ้น)"] = {use = "เปิด = ป้ายมีพื้นหลังสีเข้มโปร่งแสงและขอบสีทีม อ่านง่ายบนฉากสว่าง • ปิด = ตัวหนังสือลอยอย่างเดียว"}
for k, v in pairs({
	["รายละเอียดป้าย ESP: พื้นฐาน"] = "ESP detail: Basic",
	["รายละเอียดป้าย ESP: ปกติ"] = "ESP detail: Normal",
	["รายละเอียดป้าย ESP: ละเอียดสุด"] = "ESP detail: Full",
	["พื้นฐาน"] = "Basic",
	["ปกติ"] = "Normal",
	["ละเอียดสุด"] = "Full",
	["ระยะแสดงรายละเอียด (studs)"] = "Detail range (studs)",
	["ระยะ ESP สูงสุด (studs)"] = "Max ESP distance (studs)",
	["พื้นหลังป้าย ESP (อ่านง่ายขึ้น)"] = "ESP label background",
	["พื้นฐาน = ชื่อ, หลอดเลือด, ระยะ • ปกติ = + @ชื่อ, ทีม, ของที่ถือ, สถานะ, ความสูง • ละเอียดสุด = + อายุบัญชี, ป้ายเตือน (เพื่อน/ทีมงาน/บัญชีใหม่/เร็วผิดปกติ), หันมาทางเรา, Leaderstats"] = "Basic = name, HP bar, distance • Normal = + @username, team, held tool, state, height • Full = + account age, tags (friend/staff/new/fast), facing you, leaderstats"
}) do UI.I18N[k] = v end

-- ---------- v3.12: คำแปลตัวตรวจแอดมิน ----------
for k, v in pairs({
	["แรงก์ขั้นต่ำที่นับเป็นทีมงาน (1-255)"] = "Min staff rank (1-255)",
	["กลุ่มทีมงานเพิ่มเติม (Group ID)"] = "Extra staff group (Group ID)",
	["เว้นว่าง = ไม่ใช้"] = "Leave empty = none",
	["ตรวจแรงก์ทุกคนในเซิร์ฟ (ปรับเกณฑ์)"] = "Check everyone's group rank",
	["🔄  ตรวจใหม่"] = "🔄  Check again"
}) do UI.I18N[k] = v end

-- ---------- v3.13: คำอธิบาย + คำแปล Auto Farm / Explorer ----------
UI.INFO["รัน Auto Farm (ลูปที่เลือก)"] = {use = "เลือกลูปในรายการ (●) แล้วเปิดสวิตช์ ตัวละครจะทำทีละขั้นจากบนลงล่าง แล้ววนใหม่จนครบจำนวนรอบ (0 = ไม่จำกัด)",
	how = "ทำงานทีละขั้น ถ้าขั้นไหนหาเป้าหมายไม่เจอจะแจ้งเตือนแล้วข้ามไป • ตายระหว่างฟาร์มจะรอเกิดใหม่แล้วทำขั้นเดิมต่อ • 'ถ้า...ข้ามไปขั้น' ใช้แตกทาง เช่น ของเต็มแล้วไปขาย",
	note = "ชนกับ Route / Macro / Auto Collect (เปิดอันหนึ่ง อีกอันจะปิดให้) • ปุ่มปิดหมดหยุดฟาร์มด้วย • ไม่มีขั้น 'รอ' เลย ลูปจะเร็วมาก ควรใส่ขั้นรอสั้นๆ"}
UI.INFO["Explorer (ดูโครงสร้างเกมแบบ Dex)"] = {use = "เปิดดูทุกอย่างในเกมแบบโฟลเดอร์ แตะรายการเพื่อดูข้อมูล แตะ › เพื่อเข้าไปข้างใน ⬆ เพื่อถอยกลับ ช่องค้นหาจะหาชื่อทุกชั้นในโฟลเดอร์ปัจจุบัน",
	how = "อ่านจากเครื่องเรา (เห็นเฉพาะที่เกมส่งมาให้ client) • คัดลอก Path เป็นโค้ด Lua ได้ • ไฮไลต์ / วาร์ปไปหา / ส่งไป Object Inspector",
	note = "แสดงสูงสุด 300 รายการต่อหน้า ค้นหาสูงสุด 200 ผล • ดูโค้ดในสคริปต์ไม่ได้"}
for k, v in pairs({
	["รัน Auto Farm (ลูปที่เลือก)"] = "Run Auto Farm (selected loop)",
	["Explorer (ดูโครงสร้างเกมแบบ Dex)"] = "Explorer (Dex-style game tree)",
	["Auto Farm Builder (สร้างลูปฟาร์มเอง)"] = "Auto Farm Builder (no-code loops)",
	["+ สร้างลูปใหม่"] = "+ New loop",
	["📍 สร้างจากจุดวาร์ป"] = "📍 From waypoints",
	["💾  บันทึกลูป"] = "💾  Save loop",
	["ยกเลิก"] = "Cancel",
	["+  เพิ่มขั้นนี้"] = "+  Add this step",
	["ชื่อลูป"] = "Loop name",
	["จำนวนรอบ (0 = ไม่จำกัด)"] = "Loops (0 = forever)",
	["เลือกประเภทขั้นตอน"] = "Choose step type",
	["⬆ ขึ้นไป"] = "⬆ Up",
	["⟳ รีเฟรช"] = "⟳ Refresh",
	["ค้นหาในโฟลเดอร์นี้ (ทุกชั้น)"] = "Search in this folder",
	["คัดลอก Path (โค้ด)"] = "Copy path (code)",
	["คัดลอกชื่อ"] = "Copy name",
	["ไฮไลต์ / ปิด"] = "Highlight / off",
	["วาร์ปไปหา"] = "Teleport to",
	["เปิดใน Inspector"] = "Open in Inspector",
	["ใช้ชื่อนี้ใน Auto Farm"] = "Use name in Auto Farm"
}) do UI.I18N[k] = v end

-- ---------- v3.14: คำอธิบาย + คำแปล ----------
UI.INFO["อัดฟาร์ม (เล่นเองแล้วแปลงเป็นลูป)"] = {use = "เปิดแล้วเล่นตามปกติ: เดินไปกดปุ่ม (E) คลิกวัตถุ ถือและใช้เครื่องมือ พอปิดสวิตช์ จะได้ลูป Auto Farm ใหม่พร้อมเปิดหน้าต่างให้ตรวจ/แก้",
	how = "จดตำแหน่งที่ยืนตอนทำแต่ละอย่าง (ถ้าย้ายเกิน 10 studs) + ชื่อปุ่ม/วัตถุ/เครื่องมือ + ช่วงที่ยืนรอเกิน 1.5 วิ • กดซ้ำๆ ที่เดิมจะรวมเป็นขั้นเดียวแบบ ×จำนวนครั้ง • เพิ่มขั้นกลับจุดเริ่มต้นให้ลูปวนได้",
	note = "จดการเก็บของด้วยการเดินชนไม่ได้ ให้เพิ่มขั้น 'เก็บของ' เองในหน้าต่างแก้ไข • สูงสุด 60 ขั้น"}
UI.INFO["ใช้ Pathfinding ตอนเดิน (Farm / Route / แตะเดิน)"] = {use = "เปิดไว้ (ค่าเริ่มต้น) ทุกระบบที่สั่งให้เดินจะหาทางอ้อมกำแพง ขึ้นบันได และกระโดดข้ามสิ่งกีดขวางเอง",
	how = "ใช้ PathfindingService ของ Roblox คำนวณเส้นทาง แล้วเดินทีละจุด ถ้าติดหรือทางถูกบังจะคำนวณใหม่ (สูงสุด 4 ครั้ง)",
	note = "ปิด = เดินเป็นเส้นตรงแบบเดิม • บางเกมที่แมพซับซ้อนมากอาจหาทางไม่ได้ จะเดินตรงแทน"}
UI.INFO["แตะพื้นเพื่อเดินไป (หาทางเอง)"] = {use = "แตะ (มือถือ) หรือคลิก (PC) ที่พื้น ตัวละครจะเดินไปเองแบบหาทาง แตะจุดใหม่ระหว่างทางเพื่อเปลี่ยนเป้าหมาย",
	how = "ใช้การแตะสั้นๆ (ลากหมุนกล้องไม่นับ) ยิง Raycast หาจุดที่แตะ แล้วเรียกระบบ Pathfinding",
	note = "ชนกับ Click Delete / Inspector / ไม้บรรทัด / Auto Farm / Route / Macro (เปิดอันหนึ่ง อีกอันปิดให้)"}
UI.INFO["เริ่มอัตโนมัติเมื่อเข้าเกมนี้"] = {use = "เลือกชุดเมนูและ/หรือลูปฟาร์มด้านล่าง ทุกครั้งที่รันสคริปต์ในเกมนี้จะเปิดให้เองหลังรอตามเวลาที่ตั้ง",
	how = "รอตัวละครเกิดก่อน แล้วเปิดชุดเมนู จากนั้นเลือกลูปและเปิด Auto Farm • ตั้งค่าแยกเกมอยู่แล้ว เกมอื่นไม่โดนด้วย",
	note = "ใช้คู่กับ 'รันสคริปต์ซ้ำหลังย้ายเซิร์ฟ' = ย้ายเซิร์ฟแล้วทำงานต่อเองทันที"}
UI.INFO["คลังเกม (นำเข้าจากเกมอื่น)"] = {use = "แสดงทุกเกมที่เคยรันสคริปต์ แตะเลือกเกม แล้วกดนำเข้าลูปฟาร์ม / จุดวาร์ป / ชุดเมนู / กฎ มาใช้ในเกมนี้",
	how = "อ่านไฟล์ config ของเกมอื่นในโฟลเดอร์ PhumipadPro • นำเข้าเป็นการเพิ่มต่อท้าย ไม่ลบของเดิม • ลูปที่ใช้จุดวาร์ปจะแปลงเป็นพิกัดจริงให้",
	note = "ต้องใช้ executor ที่มี listfiles • ลบข้อมูลเกมที่ไม่เล่นแล้วได้ (แตะ 2 ครั้ง)"}
for k, v in pairs({
	["อัดฟาร์ม (เล่นเองแล้วแปลงเป็นลูป)"] = "Record farm (play, then convert)",
	["เดินอ้อมสิ่งกีดขวาง (Pathfinding)"] = "Smart walking (Pathfinding)",
	["ใช้ Pathfinding ตอนเดิน (Farm / Route / แตะเดิน)"] = "Use pathfinding when walking",
	["แสดงเส้นทางบนพื้น"] = "Show path on ground",
	["แตะพื้นเพื่อเดินไป (หาทางเอง)"] = "Tap to walk (auto path)",
	["⟳ อัปเดตรายการจุด"] = "⟳ Refresh spots",
	["⏹ หยุดเดิน"] = "⏹ Stop walking",
	["โปรไฟล์เกม (เริ่มอัตโนมัติ + คลังเกม)"] = "Game profile (auto start + library)",
	["เริ่มอัตโนมัติเมื่อเข้าเกมนี้"] = "Auto start in this game",
	["รอก่อนเริ่ม (วินาที)"] = "Start delay (sec)",
	["คลังเกม (นำเข้าจากเกมอื่น)"] = "Game library (import)",
	["นำเข้าลูปฟาร์ม"] = "Import farm loops",
	["นำเข้าจุดวาร์ป"] = "Import waypoints",
	["นำเข้าชุดเมนู"] = "Import presets",
	["นำเข้ากฎ"] = "Import rules",
	["🗑  ลบข้อมูลของเกมที่เลือก"] = "🗑  Delete selected game data",
	["📌  ใช้ตำแหน่งที่ยืนอยู่ตอนนี้"] = "📌  Use my current position",
	["เดิน (หาทาง)"] = "Walk (path)"
}) do UI.I18N[k] = v end

-- ---------- v3.15: คำอธิบาย + คำแปล ----------
UI.INFO["เปิดฟาร์มอัจฉริยะ (สแกน • ทดสอบ • สร้างลูป)"] = {use = "กดสแกน ระบบจะหาทุกอย่างที่กด/คลิก/เก็บได้ในแมพ แล้วกดทดสอบ ตัวละครจะวาร์ปไปลองทีละอย่าง (สูงสุด 15 อย่าง ๆ ละ 2 ครั้ง) วัดว่าเงินขึ้นเท่าไร สุดท้ายกด 'สร้างลูป' ได้ลูปจาก 3 อย่างที่คุ้มสุด",
	how = "วัดจากค่าเงินหลักในแท็บ Earn ก่อน-หลังกด 3 วินาที • อันที่ทำให้เงินลดจะถูกทำเครื่องหมาย ❌ และไม่ใช้ • ชื่อที่ดูเสี่ยง (ซื้อ วาร์ป รีเซ็ต อัปเกรด ฯลฯ) จะไม่ถูกทดสอบเว้นแต่เลือกเอง",
	note = "ต้องปิด Auto Farm / Route / Macro ก่อน • เกมที่มีรายได้ไหลเข้าเองตลอด ผลจะคลาดเคลื่อน • กดทดสอบซ้ำเพื่อหยุด"}
UI.INFO["จด Heatmap รายได้"] = {use = "เปิดทิ้งไว้แล้วเล่น/ฟาร์มตามปกติ ระบบจะจดว่าเงินขึ้นตอนยืนอยู่ตรงไหน สะสมเป็นแผนที่ความร้อน",
	how = "เช็คค่าเงินหลักทุก 0.5 วิ ถ้าเพิ่มขึ้นจะบวกเข้าช่องตารางที่ยืนอยู่ (ค่าเริ่มต้นช่องละ 12 studs) เก็บสูงสุด 400 ช่อง บันทึกแยกเกม"}
UI.INFO["แสดง Heatmap บนพื้น"] = {use = "วาดวงกลมบนพื้น 40 จุดที่ทำเงินได้ สีเขียว→เหลือง→แดง ตามรายได้ 5 อันดับแรกมีป้าย 🔥 มองทะลุกำแพง",
	how = "อัปเดตทุก 4 วิ เมื่อมีข้อมูลใหม่ • ใช้ปุ่ม 'สร้าง Route' / 'สร้างลูปฟาร์ม' เพื่อพาไปจุดร้อนอัตโนมัติ"}
UI.INFO["ส่งแจ้งเตือนเข้า Discord"] = {use = "ใส่ Webhook URL ของห้อง Discord คุณก่อน แล้วเปิดสวิตช์ จะได้รายงานรายได้ตามเวลาที่ตั้ง และแจ้งเตือนเหตุการณ์ที่เลือกไว้",
	how = "รายงานมี: ค่าเงิน ได้มาแล้ว ต่อชั่วโมง กราฟรายได้แต่ละช่วง (6 ช่วงล่าสุด) สถานะฟาร์ม คนในเซิร์ฟ Ping เวลาเล่น • ส่งทีละข้อความเว้น 2.5 วิ กันโดน Discord บล็อก",
	note = "ต้องใช้ executor ที่ส่ง HTTP ได้ (request / http_request) • ลิงก์เก็บในไฟล์ config ในเครื่องเท่านั้น"}
UI.INFO["แสดง HUD (ลากวางได้)"] = {use = "เปิดแล้วเลือกวิดเจ็ตด้านล่าง (รายได้ ฟาร์ม Ping/FPS เวลา เป้า คนใกล้ตัว พิกัด เซิร์ฟ) ลากไปวางที่ไหนก็ได้ ตำแหน่งจะถูกจำ",
	how = "อัปเดตทุก 0.5 วิ ปรับความทึบและขนาดได้ • ไม่ถูกปิดตอนกดปิดหมด"}
for k, v in pairs({
	["ฟาร์มอัจฉริยะ (หาวิธีทำเงินให้เอง)"] = "Smart farm (auto discover)",
	["เปิดฟาร์มอัจฉริยะ (สแกน • ทดสอบ • สร้างลูป)"] = "Open smart farm (scan • test • build)",
	["🔍 สแกนแมพ"] = "🔍 Scan map",
	["🧪 ทดสอบหาเงิน"] = "🧪 Test for money",
	["🏭  สร้างลูปจากผลที่ดีที่สุด"] = "🏭  Build loop from best",
	["Heatmap รายได้ (ทำเงินตรงไหนดีสุด)"] = "Income heatmap",
	["จด Heatmap รายได้"] = "Record income heatmap",
	["แสดง Heatmap บนพื้น"] = "Show heatmap on ground",
	["แสดงจุดร้อนบน Mini map"] = "Show hotspots on minimap",
	["🔥 สร้าง Route (5 จุด)"] = "🔥 Make route (5 spots)",
	["🏭 สร้างลูปฟาร์ม"] = "🏭 Make farm loop",
	["ขนาดช่อง Heatmap (studs)"] = "Heatmap cell size (studs)",
	["🗑  ล้าง Heatmap ของเกมนี้"] = "🗑  Clear heatmap",
	["แจ้งเตือนเข้า Discord (Webhook)"] = "Discord alerts (webhook)",
	["ส่งแจ้งเตือนเข้า Discord"] = "Send alerts to Discord",
	["ส่งรายงานทุก (นาที)"] = "Report every (min)",
	["ส่งทดสอบ"] = "Send test",
	["ส่งรายงานตอนนี้"] = "Send report now",
	["Discord: แอดมินเข้าเซิร์ฟ"] = "Discord: staff joined",
	["Discord: ตัวละครตาย"] = "Discord: died",
	["Discord: Auto Farm หยุด"] = "Discord: farm stopped",
	["Discord: ถึงเป้ารายได้"] = "Discord: goal reached",
	["Discord: หลุดเซิร์ฟ / โดนเตะ"] = "Discord: disconnected",
	["HUD Builder (วิดเจ็ตลากวางได้)"] = "HUD Builder (draggable widgets)",
	["แสดง HUD (ลากวางได้)"] = "Show HUD (draggable)",
	["ความทึบพื้นหลัง HUD (%)"] = "HUD background opacity (%)",
	["ขนาด HUD (%)"] = "HUD size (%)",
	["↺  รีเซ็ตตำแหน่ง HUD"] = "↺  Reset HUD positions"
}) do UI.I18N[k] = v end

-- ---------- v3.16: คำอธิบาย + คำแปล ----------
UI.INFO["GUI Clicker อัตโนมัติ (กดทุก ? วิ)"] = {use = "ใส่ข้อความบนปุ่มของเกม (เช่น Claim, Skip) แล้วเปิด จะกดปุ่มที่มองเห็นและข้อความตรงให้ทุกกี่วินาทีที่ตั้ง",
	how = "ค้นปุ่มทุกปุ่มใน GUI ของเกมที่มองเห็นอยู่ เทียบข้อความบนปุ่ม+ข้อความข้างใน+ชื่อปุ่ม แล้วกดด้วยสัญญาณของปุ่มโดยตรง (ถ้า executor รองรับ) ไม่งั้นจำลองแตะกลางปุ่ม",
	note = "ไม่กดปุ่มของ Phumipad เอง • กดได้สูงสุด 5 ปุ่มต่อรอบ"}
UI.INFO["Loot Sniper (ดักของเกิดใหม่)"] = {use = "ใส่ชื่อของ (เช่น Chest, Rare) แล้วเปิด ทุกครั้งที่ของชื่อนี้เกิดใหม่ในแมพจะแจ้งเตือน และไปเก็บให้ตามที่เลือก",
	how = "ดักจากการเพิ่มวัตถุใหม่ใน Workspace (ไม่สแกนวน กินเครื่องน้อย) • เก็บด้วยการกด E / คลิก / แตะตัว • ทำทีละชิ้นตามคิว แล้วกลับที่เดิม",
	note = "จดประวัติทุกครั้งที่เกิด ดูได้ใน 'สถิติของเกิด' • Auto Farm หยุดรอระหว่างไปเก็บ"}
UI.INFO["Auto Shop (ซื้อ/ขายตามกฎ)"] = {use = "เพิ่มกฎ เช่น ของในกระเป๋า ≥ 10 → ไปจุด 'ร้าน' → กด E 'Sell' → กดปุ่ม 'Sell All' แล้วเปิดสวิตช์",
	how = "เช็คทุก 2 วิ เมื่อเงื่อนไขจริงและพ้นเวลาพัก จะทำกฎนั้น (ไปจุด → กด E → กดปุ่มบนจอตามลำดับ → กลับ) • Auto Farm หยุดรอระหว่างทำ",
	note = "ใช้ 'ดูปุ่มบนจอเกมตอนนี้' หาชื่อปุ่มของร้าน • ปุ่ม 'ลอง' ทดสอบกฎได้ทันที"}
for k, v in pairs({
	["GUI Clicker (กดปุ่มบนจอเกม)"] = "GUI Clicker (press game buttons)",
	["ข้อความบนปุ่ม (คั่นด้วย ,)"] = "Button text (comma separated)",
	["GUI Clicker อัตโนมัติ (กดทุก ? วิ)"] = "Auto GUI Clicker (every ? s)",
	["🔍 ดูปุ่มบนจอตอนนี้"] = "🔍 List on-screen buttons",
	["กดครั้งเดียว"] = "Press once",
	["Loot Sniper (ดักของเกิดใหม่)"] = "Loot Sniper (new spawns)",
	["ชื่อของที่จะดัก (คั่นด้วย ,)"] = "Item names to snipe",
	["Sniper: เก็บแล้วกลับที่เดิม"] = "Sniper: return after grab",
	["Sniper: ส่งเข้า Discord ด้วย"] = "Sniper: send to Discord",
	["🔍 หาที่มีอยู่ตอนนี้"] = "🔍 Find existing",
	["📊 สถิติของเกิด"] = "📊 Spawn stats",
	["Auto Shop (ซื้อ/ขายตามกฎ)"] = "Auto Shop (rule-based)",
	["+  เพิ่มกฎร้านค้า"] = "+  Add shop rule",
	["💾  บันทึกกฎ"] = "💾  Save rule",
	["Server Sniper (หาเซิร์ฟที่ต้องการ)"] = "Server Sniper",
	["คนในเซิร์ฟไม่เกิน (0 = ไม่สน)"] = "Max players (0 = any)",
	["Ping ไม่เกิน ms (0 = ไม่สน)"] = "Max ping ms (0 = any)",
	["ต้องมีวัตถุชื่อ (ว่าง = ไม่สน)"] = "Must have object",
	["Server Sniper: ต้องไม่มีทีมงาน"] = "Server Sniper: no staff",
	["ลองสูงสุด (เซิร์ฟ)"] = "Max tries (servers)",
	["▶ เริ่มค้นหา"] = "▶ Start search",
	["⏹ หยุด"] = "⏹ Stop",
	["⟳  รีเฟรช"] = "⟳  Refresh"
}) do UI.I18N[k] = v end

-- ---------- v3.17: คำอธิบาย + คำแปล ----------
UI.INFO["รันแผนงาน (แผนที่เลือก)"] = {use = "สร้างแผน (ปุ่ม + สร้างแผนใหม่) แล้วเลือกแผน (●) และเปิดสวิตช์ ระบบจะทำทีละขั้น เช่น ฟาร์ม 20 นาที → ขายของ → ส่งรายงาน → ย้ายเซิร์ฟ แล้ววนใหม่",
	how = "แต่ละขั้นสั่งระบบที่มีอยู่ (Auto Farm, Route, Auto Shop, GUI Clicker, ชุดเมนู, Discord, Server Hop) • ถ้าเปิด 'ทำเฉพาะช่วงเวลา' จะหยุดฟาร์มตอนนอกเวลาแล้วรอ • ย้ายเซิร์ฟแล้วทำต่อจากขั้นถัดไป",
	note = "ขั้นย้ายเซิร์ฟต้องเปิด 'รันสคริปต์ซ้ำหลังย้ายเซิร์ฟ' • ปิดสวิตช์ = หยุดแผนและหยุดฟาร์ม/Route ที่แผนเปิดไว้"}
UI.INFO["จุดสำคัญในแมพ (ร้าน • NPC • จุดเกิด • พอร์ทัล)"] = {use = "เปิดแล้วจะสแกนหา ร้านค้า จุดขาย NPC จุดเกิด พอร์ทัล ATM จุดอัปเกรด หีบ/ไข่ ทั้งแมพ แตะ 'ไป' เพื่อวาร์ป หรือ '+' / 'บันทึกทั้งหมด' เพื่อสร้างจุดวาร์ปพร้อมชื่อ",
	how = "หาจากชื่อวัตถุ ข้อความบนปุ่ม E และโมเดล NPC (มี Humanoid แต่ไม่ใช่ผู้เล่น) จุดใกล้กันไม่ถึง 15 studs รวมเป็นจุดเดียว",
	note = "เกมที่ตั้งชื่อวัตถุแปลกๆ อาจหาไม่เจอ ให้ใช้ Explorer ช่วย"}
UI.INFO["ถือของดีสุดอัตโนมัติ (ตามลำดับ)"] = {use = "ใส่ลำดับของในช่องด้านบน (ดีสุดก่อน คั่นด้วย ,) แล้วเปิด ถ้ามีของที่อันดับดีกว่าชิ้นที่ถืออยู่ จะสลับให้เอง",
	how = "เช็คทุก 1 วิ ค้นจากชื่อบางส่วนได้ เช่น 'diamond' • หยุดทำงานระหว่าง Auto Farm / Loot Sniper / Auto Shop"}
for k, v in pairs({
	["แผนงานอัตโนมัติ (Scheduler)"] = "Scheduler (auto plans)",
	["รันแผนงาน (แผนที่เลือก)"] = "Run plan (selected)",
	["+  สร้างแผนใหม่"] = "+  New plan",
	["แผนงาน: ทำเฉพาะช่วงเวลา"] = "Plan: only in time window",
	["เริ่มเวลา (HH:MM)"] = "Start time (HH:MM)",
	["ถึงเวลา (HH:MM)"] = "End time (HH:MM)",
	["แผนงาน: หมดเวลาแล้วออกเกม"] = "Plan: exit game when window ends",
	["ชื่อแผน"] = "Plan name",
	["💾  บันทึกแผน"] = "💾  Save plan",
	["จัดการกระเป๋า"] = "Inventory manager",
	["เปิดกระเป๋า (ดูของ • ถือ • จัดลำดับ)"] = "Open inventory",
	["ลำดับของที่อยากถือ (ดีสุดก่อน)"] = "Tool priority (best first)",
	["ถือของดีสุดอัตโนมัติ (ตามลำดับ)"] = "Auto-equip best tool",
	["เตือนเมื่อของในกระเป๋าถึง (0 = ปิด)"] = "Warn at item count (0 = off)",
	["จุดสำคัญในแมพ (ร้าน • NPC • จุดเกิด • พอร์ทัล)"] = "Key places (shops • NPC • spawns • portals)",
	["⟳ สแกนใหม่"] = "⟳ Rescan",
	["💾 บันทึกทั้งหมดที่แสดง"] = "💾 Save all shown"
}) do UI.I18N[k] = v end

-- ---------- v3.18: คำอธิบาย + คำแปล ----------
UI.INFO["แผนที่เต็มจอ (แตะเพื่อวาร์ป / เดิน / นำทาง)"] = {use = "เปิดแผนที่มุมบน (ทิศเหนืออยู่ด้านบน) ลากเพื่อเลื่อน กด +/− เพื่อซูม แตะจุดหรือพื้นที่ว่าง แล้วเลือก วาร์ป / เดินไป / นำทาง",
	how = "โครงแมพวาดจาก Part ใหญ่ที่สุด 450 ชิ้นตามสีจริง • ชิปด้านบนเปิด/ปิดแต่ละชั้น: โครงแมพ จุดวาร์ป ผู้เล่น จุดร้อน จุดสำคัญ ของที่ Sniper เจอ (30 นาทีล่าสุด)",
	note = "'ตามฉัน' = แผนที่เลื่อนตามตัวละคร (ลากแผนที่จะปิดให้เอง) • จุดสำคัญต้องเปิดหน้าต่าง 'จุดสำคัญในแมพ' สแกนก่อน"}
UI.INFO["แผนที่เต็มจอ"] = UI.INFO["แผนที่เต็มจอ (แตะเพื่อวาร์ป / เดิน / นำทาง)"]
for k, v in pairs({
	["แผนที่เต็มจอ (แตะเพื่อวาร์ป / เดิน / นำทาง)"] = "Full map (tap to TP / walk / navigate)",
	["แผนที่เต็มจอ"] = "Full map",
	["⟳ อัปเดตรายการจุด"] = "⟳ Refresh spots",
	["⏹ หยุดนำทาง"] = "⏹ Stop navigation",
	["เข็มทิศ: เสาแสงที่เป้าหมาย"] = "Compass: light beam at target",
	["เข็มทิศ: ถึงแล้วหยุดเอง"] = "Compass: stop on arrival",
	["Sniper: ชี้เข็มทิศไปของที่เจอ"] = "Sniper: point compass to find"
}) do UI.I18N[k] = v end

-- ---------- v3.19: คำอธิบาย + คำแปล ----------
UI.INFO["แยกสีหัวหมวด"] = {use = "เปิดไว้ หัวหมวด (แถวที่กดพับ/กาง) จะมีพื้นสีจางๆ และแถบสีด้านซ้าย มองปุ๊บรู้ว่าอันไหนหมวด อันไหนเมนูเปิด/ปิด",
	how = "เลือกสีได้: ตามสีหลักของธีม / สีต่างกันตามแท็บ / สีที่เลือกเอง 9 สี • ปรับความเข้มได้ 5-100%"}
for k, v in pairs({
	["สีหัวหมวด (แยกหมวดให้ชัด)"] = "Section header color",
	["แยกสีหัวหมวด"] = "Color section headers",
	["ตามสีหลัก"] = "Accent",
	["ตามแท็บ"] = "Per tab",
	["ความเข้มสีหัวหมวด (%)"] = "Header color strength (%)",
	["ผู้เล่นในเซิร์ฟ (ดู / ติดตาม / แจ้งเตือน)"] = "Players in server",
	["Anti-AFK / กันหลุด"] = "Anti-AFK / stay connected",
	["แผนที่ / เรดาร์ / นำทาง"] = "Map / radar / navigation",
	["โต้ตอบ / ลบของ"] = "Interact / delete"
}) do UI.I18N[k] = v end

-- ---------- v3.20: คำแปล ----------
for k, v in pairs({
	["รูปแบบการแสดงผลเมนู"] = "Menu layout",
	["แบบสำเร็จรูป"] = "Presets",
	["ตำแหน่งแท็บ"] = "Tab position",
	["รูปแบบเมนูในหมวด"] = "Menu style",
	["แถบข้าง"] = "Side rail", ["ไอคอนข้าง"] = "Icon rail", ["แถบบน"] = "Top bar", ["ตาราง"] = "Grid",
	["กลุ่ม"] = "Grouped", ["การ์ดตาราง"] = "Tiles", ["รายการ"] = "List",
	["Rail + การ์ด"] = "Rail + Tiles", ["ไอคอนล้วน"] = "Icons only", ["แบบเดิม"] = "Classic"
}) do UI.I18N[k] = v end

-- [TAB 1] MOVEMENT 🏃 (Default)  (v3.3: แบ่งหมวดพับ/กางได้)
do -- MOVE TAB (แยก scope ลดจำนวน local ไม่ให้เกินลิมิต 200 ของ Luau)
local movePage = registerTab("move", "Move", "🏃", true)
UI.sectionControls(movePage)

-- ---------- v3.4 หมวด: เมนูโปรด (ปักหมุด) ----------
UI.favSec = UI.section(movePage, "move_fav", "⭐", "เมนูโปรด (ปักหมุด)", function()
	local n = #state.pinned
	return n > 0 and (tostring(n) .. " เมนู") or nil
end, true)

-- ---------- v3.10 หมวด: Quick Bar (ปุ่มลอยบนจอ) ----------
local qbSec = UI.section(movePage, "move_qb", "⚡", "Quick Bar (ปุ่มลอยบนจอ)", function()
	local n = type(state.quickBar) == "table" and #state.quickBar or 0
	return n > 0 and (tostring(n) .. " ปุ่ม") or nil
end)
UI.quickBarRender = addToggleRow(qbSec, "แสดง Quick Bar บนจอ", state.quickBarShow, function(_, render)
	state.quickBarShow = not state.quickBarShow
	render(state.quickBarShow)
	UI.rebuildQuickBar()
	if state.quickBarShow and #state.quickBar == 0 then
		sendNotification("Quick Bar", "ยังไม่มีปุ่ม • กด 'จัดการ Quick Bar' เพื่อเลือกเมนู", Color3.fromRGB(255, 160, 0))
	end
end)
addRefinedToolButton(qbSec, "จัดการ Quick Bar (เลือก / เรียงปุ่ม)", "⚡", Color3.fromRGB(255, 200, 40), function()
	UI.openQuickBarManager()
end)
UI.hintLabel(qbSec, "ใส่ได้ 6 ปุ่ม แตะเปิด/ปิดได้ทันทีไม่ต้องเปิดเมนู • ขอบสีหลัก = เปิดอยู่ • ขอบเหลือง = ปุ่มเครื่องมือ • ลากที่แถบ ⋮⋮ ด้านบนเพื่อย้าย")

-- ---------- หมวด: ความเร็ว ----------
local speedSec = UI.section(movePage, "move_speed", "🏃", "ความเร็วการเดิน", function()
	return (state.speedEnabled and 1 or 0) + (state.tpWalkEnabled and 1 or 0)
end, true)

local walkControl = addInputToggleRow(speedSec, "Walk Speed", state.speedValue, state.speedEnabled, function(_, render)
	state.speedEnabled = not state.speedEnabled
	render(state.speedEnabled)
	if humanoid then
		humanoid.WalkSpeed = state.speedEnabled and (tonumber(state.speedValue) or 16) or state.baseWalkSpeed
	end
end, function(val)
	state.speedValue = val
	if state.speedEnabled and humanoid then humanoid.WalkSpeed = val end
end)
addPresetChips(speedSec, {20, 40, 60, 80, 100}, function(val) walkControl.setVal(val) end)

local tpControl = addInputToggleRow(speedSec, "TP Walk", state.tpWalkSpeed, state.tpWalkEnabled, function(_, render)
	state.tpWalkEnabled = not state.tpWalkEnabled
	render(state.tpWalkEnabled)
	applyTPWalk(state.tpWalkEnabled)
end, function(val)
	state.tpWalkSpeed = val
end)
addPresetChips(speedSec, {1, 2, 3, 4, 5}, function(val) tpControl.setVal(val) end)

-- ---------- หมวด: กระโดด / แรงโน้มถ่วง ----------
local jumpSec = UI.section(movePage, "move_jump", "🦘", "กระโดด / แรงโน้มถ่วง", function()
	return (state.jumpEnabled and 1 or 0) + (state.gravityEnabled and 1 or 0)
end)

local jumpControl = addInputToggleRow(jumpSec, "Jump Power", state.jumpValue, state.jumpEnabled, function(_, render)
	state.jumpEnabled = not state.jumpEnabled
	render(state.jumpEnabled)
	applyJumpPower(state.jumpEnabled)
end, function(val)
	state.jumpValue = val
	if state.jumpEnabled then applyJumpPower(true) end
end)
addPresetChips(jumpSec, {20, 40, 60, 80, 100}, function(val) jumpControl.setVal(val) end)

local gravControl = addInputToggleRow(jumpSec, "Gravity Control", state.gravityValue, state.gravityEnabled, function(_, render)
	state.gravityEnabled = not state.gravityEnabled
	render(state.gravityEnabled)
	applyGravity(state.gravityEnabled)
end, function(val)
	state.gravityValue = val
	if state.gravityEnabled then applyGravity(true) end
end)
addPresetChips(jumpSec, {30, 60, 100, 150, 196}, function(val) gravControl.setVal(val) end)

-- ---------- หมวด: บิน ----------
-- v2.7 NEW: Built-in Fly (PC: WASD + E/Space ขึ้น, Q/Ctrl ลง | มือถือ: จอย + ปุ่มกระโดดขึ้น, ก้มกล้องเพื่อลง)
local flySec = UI.section(movePage, "move_fly", "🕊", "บิน (Fly)", function()
	return state.flyEnabled and 1 or 0
end)
local flyControl = addInputToggleRow(flySec, "Fly (Built-in)", state.flySpeed, state.flyEnabled, function(_, render)
	state.flyEnabled = not state.flyEnabled
	render(state.flyEnabled)
	applyFly(state.flyEnabled)
end, function(val)
	state.flySpeed = val
end)
addPresetChips(flySec, {1, 2, 4, 6, 10}, function(val) flyControl.setVal(val) end)

-- ---------- v3.6 หมวด: Air Walk / ปีนกำแพง / กันตกแมพ ----------
local extraSec = UI.section(movePage, "move_extra", "🧗", "Air Walk / ปีนกำแพง / กันตก", function()
	return (state.airWalk and 1 or 0) + (state.wallClimb and 1 or 0) + (state.antiVoid and 1 or 0)
end)
addToggleRow(extraSec, "Air Walk (เดินบนอากาศ/น้ำ)", state.airWalk, function(_, render)
	state.airWalk = not state.airWalk
	render(state.airWalk)
	UI.applyAirWalk(state.airWalk)
	if state.airWalk then
		sendNotification("Air Walk", "ปุ่ม ▲▼ ด้านขวาจอ (PC: E/Q) ใช้ปรับระดับขึ้น/ลง", UI.accent())
	end
end)
local climbControl = addInputToggleRow(extraSec, "Wall Climb (ความเร็วปีน)", state.climbSpeed, state.wallClimb, function(_, render)
	state.wallClimb = not state.wallClimb
	render(state.wallClimb)
	UI.applyWallClimb(state.wallClimb)
end, function(val)
	state.climbSpeed = math.clamp(val, 4, 100)
end)
addPresetChips(extraSec, {10, 20, 35, 50}, function(val) climbControl.setVal(val) end)
local voidControl = addInputToggleRow(extraSec, "Anti-Void (ระยะตก studs)", state.antiVoidDist, state.antiVoid, function(_, render)
	state.antiVoid = not state.antiVoid
	render(state.antiVoid)
	UI.applyAntiVoid(state.antiVoid)
end, function(val)
	state.antiVoidDist = math.clamp(val, 20, 5000)
end)
addPresetChips(extraSec, {60, 120, 250, 500}, function(val) voidControl.setVal(val) end)
end

-- [TAB 2] UTILITIES ⚙️  (v3.3: แบ่งหมวดพับ/กางได้)
do -- UTIL TAB
local utilPage = registerTab("util", "Util", "⚙️", false)
UI.sectionControls(utilPage)

-- ---------- หมวด: ตัวละคร ----------
local charSec = UI.section(utilPage, "util_char", "🧍", "ตัวละคร", function()
	return (state.infiniteJump and 1 or 0) + (state.godMode and 1 or 0) + (state.noclip and 1 or 0)
		+ (state.antiRagdoll and 1 or 0) + (state.spinBotEnabled and 1 or 0)
end)

addToggleRow(charSec, "Infinite Jump", state.infiniteJump, function(_, render)
	state.infiniteJump = not state.infiniteJump
	render(state.infiniteJump)
end)

addToggleRow(charSec, "God Mode", state.godMode, function(_, render)
	state.godMode = not state.godMode
	render(state.godMode)
	applyGodMode(state.godMode)
end)

addToggleRow(charSec, "Noclip", state.noclip, function(_, render)
	state.noclip = not state.noclip
	render(state.noclip)
	applyNoclip(state.noclip)
end)

addToggleRow(charSec, "Anti Ragdoll", state.antiRagdoll, function(_, render)
	state.antiRagdoll = not state.antiRagdoll
	render(state.antiRagdoll)
	applyAntiRagdoll(state.antiRagdoll)
end)

addInputToggleRow(charSec, "SpinBot", state.spinSpeed, state.spinBotEnabled, function(_, render)
	state.spinBotEnabled = not state.spinBotEnabled
	render(state.spinBotEnabled)
	applySpinBot(state.spinBotEnabled)
end, function(val)
	state.spinSpeed = val
end)

-- ---------- หมวด: โต้ตอบ / วาร์ป / ลบของ ----------
local worldSec = UI.section(utilPage, "util_world", "🖱", "โต้ตอบ / วาร์ป / ลบของ", function()
	return (state.instantInteract and 1 or 0) + (state.clickTpEnabled and 1 or 0) + (state.clickDelete and 1 or 0)
end)

addToggleRow(worldSec, "Instant Interact", state.instantInteract, function(_, render)
	state.instantInteract = not state.instantInteract
	render(state.instantInteract)
end)

addToggleRow(worldSec, "Click TP (Ctrl+Click / Tap TP)", state.clickTpEnabled, function(_, render)
	state.clickTpEnabled = not state.clickTpEnabled
	render(state.clickTpEnabled)
	updateTapTpButton()
	if state.clickTpEnabled then
		if UserInputService.TouchEnabled then
			sendNotification("Tap TP Enabled", "กดปุ่ม 📍 TAP TP แล้วแตะจุดที่ต้องการวาร์ป", Color3.fromRGB(0, 210, 255))
		else
			sendNotification("Click TP Enabled", "Hold Ctrl + Left Click to teleport", Color3.fromRGB(0, 210, 255))
		end
	end
end)

-- v3.1: Click to Delete
addToggleRow(worldSec, "Click Delete (Alt+คลิก / แตะ บนมือถือ)", state.clickDelete, function(_, render)
	state.clickDelete = not state.clickDelete
	render(state.clickDelete)
	UI.applyClickDelete(state.clickDelete)
	if state.clickDelete then
		sendNotification("Click Delete", UserInputService.TouchEnabled and "แตะวัตถุเพื่อลบ (ฝั่งเครื่องเราเท่านั้น)" or "กด Alt ค้างแล้วคลิกวัตถุเพื่อลบ", UI.accent())
	end
end)
addRefinedToolButton(worldSec, "กู้คืนวัตถุที่ลบไปทั้งหมด", "♻", Color3.fromRGB(0, 210, 140), function()
	local n = UI.restoreDeleted()
	sendNotification("Restore", string.format("กู้คืนแล้ว %d ชิ้น", n), UI.accent())
end)

-- ---------- หมวด: AFK / เซิร์ฟเวอร์ ----------
local afkSec = UI.section(utilPage, "util_afk", "💤", "AFK / แจ้งเตือน", function()
	return (state.builtInAntiAfk and 1 or 0) + (state.autoRejoin and 1 or 0)
		+ (state.joinLeaveNotify and 1 or 0) + (state.afkWarnNotify and 1 or 0)
end)

addToggleRow(afkSec, "Built-in Anti-AFK", state.builtInAntiAfk, function(_, render)
	state.builtInAntiAfk = not state.builtInAntiAfk
	render(state.builtInAntiAfk)
end)

-- v2.7 NEW: Auto Rejoin เมื่อหลุด/โดนเตะ
addToggleRow(afkSec, "Auto Rejoin (on Disconnect)", state.autoRejoin, function(_, render)
	state.autoRejoin = not state.autoRejoin
	render(state.autoRejoin)
end)

-- v2.7 NEW: แจ้งเตือนผู้เล่นเข้า/ออก
addToggleRow(afkSec, "Notify Player Join / Leave", state.joinLeaveNotify, function(_, render)
	state.joinLeaveNotify = not state.joinLeaveNotify
	render(state.joinLeaveNotify)
end)

-- v2.7 NEW: แจ้งเตือนก่อนโดนเตะ AFK
addToggleRow(afkSec, "AFK Kick Warning", state.afkWarnNotify, function(_, render)
	state.afkWarnNotify = not state.afkWarnNotify
	render(state.afkWarnNotify)
end)

-- ---------- v3.8: Reset ตัวละคร (หมวดตัวละคร) • เตือนเพื่อนเข้าเซิร์ฟ (หมวด AFK) ----------
do
	local armedAt = 0
	addRefinedToolButton(charSec, "รีเซ็ตตัวละคร (เกิดใหม่)", "♻", Color3.fromRGB(255, 90, 105), function()
		if os.clock() - armedAt > 3 then
			armedAt = os.clock()
			sendNotification("รีเซ็ตตัวละคร", "แตะอีกครั้งภายใน 3 วิเพื่อยืนยัน", Color3.fromRGB(255, 160, 0))
			return
		end
		armedAt = 0
		if not UI.resetCharacter() then
			sendNotification("รีเซ็ตตัวละคร", "ยังไม่มีตัวละคร", Color3.fromRGB(255, 80, 80))
		end
	end)
end
addToggleRow(afkSec, "แจ้งเตือนเพื่อนเข้าเซิร์ฟ", state.friendNotify, function(_, render)
	state.friendNotify = not state.friendNotify
	render(state.friendNotify)
	if state.friendNotify then UI.listFriendsHere() end
end)
addRefinedToolButton(afkSec, "ดูเพื่อนที่อยู่ในเซิร์ฟนี้", "💚", Color3.fromRGB(0, 230, 140), function()
	UI.listFriendsHere()
end)

-- ---------- v3.6: Object Inspector (อยู่ในหมวดโต้ตอบ) ----------
addToggleRow(worldSec, "Object Inspector (แตะวัตถุดูข้อมูล)", false, function(_, render)
	state.inspector = not state.inspector
	render(state.inspector)
	UI.applyInspector(state.inspector)
end)

-- ---------- v3.6: ประวัติแจ้งเตือน (อยู่ในหมวด AFK / แจ้งเตือน) ----------
addRefinedToolButton(afkSec, "ประวัติแจ้งเตือน", "🔔", Color3.fromRGB(0, 195, 255), function()
	UI.openNotifLog()
end)

-- ---------- v3.6 หมวด: ความปลอดภัย / ตั้งเวลาออกเกม ----------
local safeSec = UI.section(utilPage, "util_safe", "🛟", "ความปลอดภัย / ตั้งเวลาออก", function()
	local n = (state.lowHpEscape and 1 or 0) + (state.exitOnGoal and 1 or 0)
	local X = UI._exit
	if X and X.deadline then
		local r = math.max(0, X.deadline - os.clock())
		return string.format("⏳ %d:%02d", math.floor(r / 60), math.floor(r % 60))
	end
	return n
end)

local hpControl = addInputToggleRow(safeSec, "Low HP Escape (เลือด %)", state.lowHpPct, state.lowHpEscape, function(_, render)
	state.lowHpEscape = not state.lowHpEscape
	render(state.lowHpEscape)
	UI.applyLowHp(state.lowHpEscape)
	if state.lowHpEscape and not UI.safeSpotCF() then
		sendNotification("Low HP Escape", "อย่าลืมกด 'ตั้งจุดปลอดภัย' ด้านล่าง", Color3.fromRGB(255, 160, 0))
	end
end, function(val)
	state.lowHpPct = math.clamp(val, 1, 95)
end)
addPresetChips(safeSec, {15, 25, 35, 50}, function(val) hpControl.setVal(val) end)
local safeLbl = addSectionLabel(safeSec, "จุดปลอดภัย: ยังไม่ได้ตั้ง")
local function paintSafe()
	local cf = UI.safeSpotCF()
	safeLbl.Text = cf and string.format("จุดปลอดภัย: %d, %d, %d", math.floor(cf.X), math.floor(cf.Y), math.floor(cf.Z))
		or "จุดปลอดภัย: ยังไม่ได้ตั้ง"
end
paintSafe()
addRefinedToolButton(safeSec, "ตั้งจุดปลอดภัย = ตำแหน่งตอนนี้", "🛡", Color3.fromRGB(0, 210, 130), function()
	local root = UI.getRoot()
	if not root then return end
	state.safeSpot = {root.CFrame:GetComponents()}
	paintSafe()
end)

local exitControl = addInputToggleRow(safeSec, "ตั้งเวลาออกเกม (นาที)", state.exitTimerMin, false, function(_, render)
	state.exitTimerOn = not state.exitTimerOn
	render(state.exitTimerOn)
	UI.applyExitTimer(state.exitTimerOn)
end, function(val)
	state.exitTimerMin = math.clamp(math.floor(val), 1, 1440)
	if state.exitTimerOn then UI.applyExitTimer(true) end
end)
addPresetChips(safeSec, {15, 30, 60, 120, 240}, function(val) exitControl.setVal(val) end)
local exitLbl = addSectionLabel(safeSec, "⏳ ตั้งเวลาออกเกม: ปิดอยู่")
addToggleRow(safeSec, "ออกเกมเมื่อถึงเป้าหมายรายได้ (Earn)", false, function(_, render)
	state.exitOnGoal = not state.exitOnGoal
	render(state.exitOnGoal)
	if state.exitOnGoal and (tonumber(state.earnGoal) or 0) <= 0 then
		sendNotification("ออกเมื่อถึงเป้า", "ตั้งเป้าหมายในแท็บ 💰 Earn ก่อน", Color3.fromRGB(255, 160, 0))
	end
end)
task.spawn(function()
	while scriptAlive do
		task.wait(1)
		local X = UI._exit
		if exitLbl.Parent then
			if X and X.deadline then
				local r = math.max(0, X.deadline - os.clock())
				exitLbl.Text = string.format("⏳ จะออกเกมในอีก %d:%02d:%02d", math.floor(r / 3600), math.floor(r % 3600 / 60), math.floor(r % 60))
			else
				exitLbl.Text = "⏳ ตั้งเวลาออกเกม: ปิดอยู่"
			end
		end
	end
end)
end

-- [TAB 3] VISUAL 👁️  (v3.2: แบ่งหมวดแบบพับ/กางได้ ประหยัดพื้นที่จอ)
do -- VISUAL TAB (แยก scope ลดจำนวน local ไม่ให้เกินลิมิต 200 ของ Luau)
local visualPage = registerTab("visual", "Visual", "👁️", false)

-- ปุ่มลัด กางทั้งหมด / พับทั้งหมด
UI.sectionControls(visualPage)

-- ---------- หมวด 1: ESP ผู้เล่น / NPC ----------
local espSec = UI.section(visualPage, "esp", "👥", "ESP ผู้เล่น / NPC", function()
	return (state.esp and 1 or 0) + (state.tracersEnabled and 1 or 0) + (state.botEsp and 1 or 0)
end)

addToggleRow(espSec, "Player ESP (with HP%)", state.esp, function(_, render)
	state.esp = not state.esp
	render(state.esp)
	applyESP(state.esp)
end)

addToggleRow(espSec, "ESP Team Colors", state.espTeamMode, function(_, render)
	state.espTeamMode = not state.espTeamMode
	render(state.espTeamMode)
end)

-- v2.8: Tracer เส้นจากตัวเราไปหาผู้เล่นอื่นแบบเรียลไทม์ (สีตามทีม)
addToggleRow(espSec, "Player Tracers (เส้นชี้ผู้เล่น)", state.tracersEnabled, function(_, render)
	state.tracersEnabled = not state.tracersEnabled
	render(state.tracersEnabled)
	applyTracers(state.tracersEnabled)
end)

addToggleRow(espSec, "Bot ESP (with HP%)", state.botEsp, function(_, render)
	state.botEsp = not state.botEsp
	render(state.botEsp)
	applyBotESP(state.botEsp)
end)

-- ---------- v3.11: ตั้งค่ารายละเอียด Player ESP ----------
do
	local DETAIL_NAME = {basic = "พื้นฐาน", normal = "ปกติ", full = "ละเอียดสุด"}
	local detailLbl = addSectionLabel(espSec, "รายละเอียดป้าย ESP: " .. (DETAIL_NAME[state.espDetail] or "ปกติ"))
	addPresetChips(espSec, {"พื้นฐาน", "ปกติ", "ละเอียดสุด"}, function(v)
		state.espDetail = (v == "พื้นฐาน") and "basic" or ((v == "ละเอียดสุด") and "full" or "normal")
		detailLbl.Text = "รายละเอียดป้าย ESP: " .. v
	end)
	UI.hintLabel(espSec, "พื้นฐาน = ชื่อ, หลอดเลือด, ระยะ • ปกติ = + @ชื่อ, ทีม, ของที่ถือ, สถานะ, ความสูง • ละเอียดสุด = + อายุบัญชี, ป้ายเตือน (เพื่อน/ทีมงาน/บัญชีใหม่/เร็วผิดปกติ), หันมาทางเรา, Leaderstats")
	UI.inputRow(espSec, "ระยะแสดงรายละเอียด (studs)", state.espDetailRange, function(v)
		state.espDetailRange = math.clamp(math.floor(v), 10, 100000)
	end)
	UI.inputRow(espSec, "ระยะ ESP สูงสุด (studs)", state.espMaxDist, function(v)
		state.espMaxDist = math.clamp(math.floor(v), 20, 100000)
	end)
	addToggleRow(espSec, "พื้นหลังป้าย ESP (อ่านง่ายขึ้น)", state.espBg ~= false, function(_, render)
		state.espBg = (state.espBg == false)
		render(state.espBg)
	end)
end

-- ---------- หมวด 2: หาของ (Object ESP) ----------
local objSec = UI.section(visualPage, "obj", "🔎", "หาของในแมพ (Object ESP)", function()
	return state.objEsp and 1 or 0
end)

addToggleRow(objSec, "Object ESP (หาของตามชื่อ)", state.objEsp, function(_, render)
	state.objEsp = not state.objEsp
	render(state.objEsp)
	UI.applyObjectESP(state.objEsp)
	render(state.objEsp)
end)
UI.filterRow(objSec, "ชื่อของที่จะหา", state.objEspFilter, "เช่น Chest, Coin, Door", function(v)
	state.objEspFilter = v
	if state.objEsp then UI.applyObjectESP(true) end
end)
-- v3.15.1: ทางลัด Object Inspector (สวิตช์เดียวกับในแท็บ Util สถานะตรงกันเสมอ)
do
	local INSP = "Object Inspector (แตะวัตถุดูข้อมูล)"
	local row, rs = UI.card(objSec, 44)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -80, 1, 0)
	lbl.Position = UDim2.new(0, 14, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = INSP
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = row
	UI.bind(lbl, "TextColor3", "text")
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -70, 1, 0)
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.ZIndex = 2
	btn.Parent = row
	local pill, render = UI.makeSwitch(row, rs, -56)
	local shown = nil
	local function sync()
		local e = UI.findEntry(INSP)
		local on = e and e.on or false
		if on ~= shown then
			shown = on
			render(on, true)
		end
	end
	local function toggle()
		local e = UI.findEntry(INSP)
		if e then pcall(e.activate) end
		sync()
	end
	pill.MouseButton1Click:Connect(toggle)
	btn.MouseButton1Click:Connect(toggle)
	sync()
	task.spawn(function()
		while scriptAlive and row.Parent do
			task.wait(0.3)
			sync()
		end
	end)
	UI.hintLabel(objSec, "ใช้คู่กัน: เปิด Inspector แล้วแตะของในเกม → กด 'ส่งไป Object ESP' ชื่อจะถูกเติมในช่องด้านบนให้เลย")
end

-- ---------- หมวด 3: FPS / ประสิทธิภาพ ----------
local perfSec = UI.section(visualPage, "perf", "⚡", "FPS / ประสิทธิภาพ", function()
	return (state.fpsHudEnabled and 1 or 0) + (((tonumber(state.fpsBoostLevel) or 0) > 0) and 1 or 0)
end)

addToggleRow(perfSec, "FPS / Ping Monitor", state.fpsHudEnabled, function(_, render)
	state.fpsHudEnabled = not state.fpsHudEnabled
	render(state.fpsHudEnabled)
	toggleFpsHud(state.fpsHudEnabled)
end)

-- v2.8: FPS Booster 3 ระดับ (เลือกได้ทีละระดับ - เปิดอันใหม่จะปิดอันเดิมให้อัตโนมัติ)
do
	local boostRenders = {}
	local boostNames = {"FPS Booster", "Super FPS Booster", "Extreme FPS Booster"}
	local boostColors = {Color3.fromRGB(0, 210, 255), Color3.fromRGB(255, 170, 0), Color3.fromRGB(255, 60, 80)}
	local boostDesc = {
		"ภาพเรียบ ปิดเงา/เอฟเฟกต์/อนุภาค",
		"+ ปิดน้ำ หญ้า เมฆ ไฟ และ Texture ทั้งหมด",
		"+ ลบท้องฟ้า ซ่อนชุดผู้เล่น ซ่อนวัตถุไกล 300+"
	}
	for lv = 1, 3 do
		boostRenders[lv] = addToggleRow(perfSec, boostNames[lv], state.fpsBoostLevel == lv, function()
			local newLevel = (state.fpsBoostLevel == lv) and 0 or lv
			for i = 1, 3 do boostRenders[i](i == newLevel) end
			task.spawn(function()
				applyFPSBooster(newLevel)
				if newLevel > 0 then
					sendNotification(boostNames[newLevel] .. " ON", boostDesc[newLevel], boostColors[newLevel])
				else
					sendNotification("FPS Booster OFF", "คืนค่ากราฟิกเดิมแล้ว", Color3.fromRGB(150, 165, 190))
				end
			end)
		end)
	end
end

-- ---------- หมวด 4: แสง / เวลา ----------
local lightSec = UI.section(visualPage, "light", "☀", "แสง / เวลาในเกม", function()
	return (state.fullBright and 1 or 0) + (state.timeLockEnabled and 1 or 0)
end)

addToggleRow(lightSec, "Full Bright", state.fullBright, function(_, render)
	state.fullBright = not state.fullBright
	render(state.fullBright)
	applyFullBright(state.fullBright)
end)

local timeControl = addInputToggleRow(lightSec, "Time of Day (0-24)", state.timeLockValue, state.timeLockEnabled, function(_, render)
	state.timeLockEnabled = not state.timeLockEnabled
	render(state.timeLockEnabled)
	applyTimeLock(state.timeLockEnabled)
end, function(val)
	state.timeLockValue = math.clamp(val, 0, 24)
	if state.timeLockEnabled then applyTimeLock(true) end
end)
addPresetChips(lightSec, {0, 6, 12, 18, 21}, function(val) timeControl.setVal(val) end)

-- ---------- หมวด 5: กล้อง ----------
local camSec = UI.section(visualPage, "cam", "🎥", "กล้อง (FOV / Freecam)", function()
	return (state.fovEnabled and 1 or 0) + (state.freecamEnabled and 1 or 0)
end)

local fovControl = addInputToggleRow(camSec, "Camera FOV", state.fovValue, state.fovEnabled, function(_, render)
	state.fovEnabled = not state.fovEnabled
	render(state.fovEnabled)
	applyFOV(state.fovEnabled)
end, function(val)
	state.fovValue = val
	if state.fovEnabled then applyFOV(true) end
end)
addPresetChips(camSec, {70, 80, 90, 100, 120}, function(val) fovControl.setVal(val) end)

-- v2.7 NEW: Freecam (PC: คลิกขวาค้างหมุนกล้อง, WASD/E/Q, Shift เร่ง | มือถือ: ลากครึ่งขวาจอ + จอยซ้าย)
local freecamControl = addInputToggleRow(camSec, "Freecam", state.freecamSpeed, state.freecamEnabled, function(_, render)
	state.freecamEnabled = not state.freecamEnabled
	render(state.freecamEnabled)
	applyFreecam(state.freecamEnabled)
end, function(val)
	state.freecamSpeed = val
end)
table.insert(globalConns, player.CharacterAdded:Connect(function()
	task.defer(function() freecamControl.render(false) end)
end))

-- ---------- v3.4 หมวด: X-Ray / เป้ากลางจอ ----------
local xraySec = UI.section(visualPage, "vis_xray", "🧿", "X-Ray / เป้ากลางจอ", function()
	return (state.xray and 1 or 0) + (state.crosshair and 1 or 0)
end)

local xrayControl = addInputToggleRow(xraySec, "X-Ray (โปร่งใส %)", state.xrayValue, state.xray, function(_, render)
	state.xray = not state.xray
	render(state.xray)
	UI.applyXray(state.xray)
end, function(val)
	state.xrayValue = math.clamp(math.floor(val), 0, 95)
	if state.xray then UI.applyXray(true) end
end)
addPresetChips(xraySec, {30, 50, 70, 85, 95}, function(val) xrayControl.setVal(val) end)

local crossControl = addInputToggleRow(xraySec, "Crosshair (ขนาด)", state.crossSize, state.crosshair, function(_, render)
	state.crosshair = not state.crosshair
	render(state.crosshair)
	UI.applyCrosshair(state.crosshair)
end, function(val)
	state.crossSize = math.clamp(math.floor(val), 2, 60)
	if state.crosshair then UI.applyCrosshair(true) end
end)
addPresetChips(xraySec, {"+", "X", "จุด", "วงกลม"}, function(v)
	state.crossStyle = v
	if state.crosshair then UI.applyCrosshair(true) end
end)
addPresetChips(xraySec, {"Accent", "ขาว", "แดง", "เขียว"}, function(v)
	state.crossColor = v
	if state.crosshair then UI.applyCrosshair(true) end
end)
local _ = crossControl

-- ---------- v3.4 หมวด: Streamer Mode ----------
local streamSec = UI.section(visualPage, "vis_stream", "🕶", "Streamer Mode (ซ่อนตัวตน)", function()
	return state.streamerMode and 1 or 0
end)
addToggleRow(streamSec, "Streamer Mode (ซ่อนชื่อเรา)", state.streamerMode, function(_, render)
	state.streamerMode = not state.streamerMode
	render(state.streamerMode)
	UI.applyStreamer(state.streamerMode)
end)
UI.filterRow(streamSec, "ชื่อที่แสดงแทน", state.streamerName, "เช่น Player", function(v)
	state.streamerName = (v ~= "" and v) or "Player"
	if state.streamerMode then UI.applyStreamer(true) end
end)

-- ---------- v3.8: ปลดล็อก FPS (หมวด FPS / ประสิทธิภาพ) ----------
local fpsCapControl = addInputToggleRow(perfSec, "ปลดล็อก FPS (สูงสุด)", state.fpsCap, state.fpsUnlock, function(_, render)
	state.fpsUnlock = not state.fpsUnlock
	if state.fpsUnlock and not UI.applyFpsUnlock(true) then
		state.fpsUnlock = false
	elseif not state.fpsUnlock then
		UI.applyFpsUnlock(false)
	end
	render(state.fpsUnlock)
end, function(val)
	state.fpsCap = math.clamp(math.floor(val), 30, 999)
	if state.fpsUnlock then UI.applyFpsUnlock(true) end
end)
addPresetChips(perfSec, {60, 120, 144, 240, 999}, function(val) fpsCapControl.setVal(val) end)

-- ---------- v3.6: Unlock Zoom (หมวดกล้อง) • Remove Fog (หมวดแสง) ----------
local zoomControl = addInputToggleRow(camSec, "Unlock Zoom (ระยะซูมสูงสุด)", state.zoomMax, state.unlockZoom, function(_, render)
	state.unlockZoom = not state.unlockZoom
	render(state.unlockZoom)
	UI.applyZoom(state.unlockZoom)
end, function(val)
	state.zoomMax = math.clamp(math.floor(val), 20, 100000)
end)
addPresetChips(camSec, {200, 500, 1000, 5000}, function(val) zoomControl.setVal(val) end)

addToggleRow(lightSec, "Remove Fog / Blur (ลบหมอก)", state.removeFog, function(_, render)
	state.removeFog = not state.removeFog
	render(state.removeFog)
	UI.applyNoFog(state.removeFog)
end)

-- ---------- v3.6 หมวด: Minimap / เรดาร์ ----------
local mapSec = UI.section(visualPage, "vis_map", "🗺", "Minimap / เรดาร์", function()
	return state.minimap and 1 or 0
end)
local mapControl = addInputToggleRow(mapSec, "Minimap (ระยะ studs)", state.minimapRange, state.minimap, function(_, render)
	state.minimap = not state.minimap
	render(state.minimap)
	UI.applyMinimap(state.minimap)
end, function(val)
	state.minimapRange = math.clamp(math.floor(val), 20, 3000)
end)
addPresetChips(mapSec, {75, 150, 300, 600}, function(val) mapControl.setVal(val) end)
UI.hintLabel(mapSec, "จุดสี = ผู้เล่น (สีตามทีม, จางที่ขอบ = อยู่ไกลเกินระยะ) • จุดเหลือง = NPC • ด้านบนของแผนที่ = ทิศที่กล้องมอง • ลากย้ายได้")
-- ---------- v3.18: แผนที่เต็มจอ + เข็มทิศนำทาง (อยู่ในหมวด Minimap) ----------
addRefinedToolButton(mapSec, "แผนที่เต็มจอ (แตะเพื่อวาร์ป / เดิน / นำทาง)", "🗺", Color3.fromRGB(60, 140, 255), function()
	UI.openBigMap()
end)
do
	local navLbl = addSectionLabel(mapSec, "🧭 นำทางไปจุดวาร์ป:")
	local chipHolder = UI.H.holder(mapSec)
	local function rebuild()
		UI.clearChildren(chipHolder)
		local names = {}
		for i, cf in pairs(state.savedPositions) do
			if typeof(cf) == "CFrame" then table.insert(names, {i = i, n = tostring(state.savedNames[i] or ("Spot " .. i))}) end
		end
		table.sort(names, function(a, b) return a.i < b.i end)
		local labels = {}
		for k = 1, math.min(#names, 12) do labels[k] = names[k].n end
		if #labels == 0 then UI.hintLabel(chipHolder, "ยังไม่มีจุดวาร์ป") end
		UI.H.chipsIn(chipHolder, labels, function(v)
			for _, it in ipairs(names) do
				if it.n == v then
					local cf = state.savedPositions[it.i]
					if typeof(cf) == "CFrame" then
						UI.navTo(v, cf.Position)
						navLbl.Text = "🧭 กำลังนำทางไป: " .. v
					end
				end
			end
		end)
	end
	rebuild()
	UI.buttonPair(mapSec, "⟳ อัปเดตรายการจุด", "ghost", function()
		rebuild()
		navLbl.Text = "🧭 นำทางไปจุดวาร์ป:"
	end, "⏹ หยุดนำทาง", "danger", function()
		UI.navStop()
		navLbl.Text = "🧭 นำทางไปจุดวาร์ป:"
	end)
end
addToggleRow(mapSec, "เข็มทิศ: เสาแสงที่เป้าหมาย", state.navBeam ~= false, function(_, render)
	state.navBeam = not (state.navBeam ~= false)
	render(state.navBeam)
end)
addToggleRow(mapSec, "เข็มทิศ: ถึงแล้วหยุดเอง", state.navAutoStop ~= false, function(_, render)
	state.navAutoStop = not (state.navAutoStop ~= false)
	render(state.navAutoStop)
end)
UI.hintLabel(mapSec, "แผนที่เต็มจอ: เห็นโครงแมพ จุดวาร์ป ผู้เล่น จุดร้อน จุดสำคัญ ของที่ Sniper เจอ • ลากเลื่อน ปุ่ม +/− (หรือล้อเมาส์) ซูม • แตะจุดหรือพื้นที่ว่างเพื่อ วาร์ป / เดินไป / นำทาง • เข็มทิศ: ลูกศรด้านบนจอชี้ไปเป้าหมายตามมุมกล้อง พร้อมบอกระยะและความสูง ลากย้ายได้")

-- ---------- v3.6: Hide Game UI (หมวด Streamer) ----------
addToggleRow(streamSec, "Hide Game UI (ซ่อน UI ของเกม)", state.hideGameUI, function(_, render)
	state.hideGameUI = not state.hideGameUI
	render(state.hideGameUI)
	UI.applyHideUI(state.hideGameUI)
end)

-- ---------- หมวด 6: ประหยัดแบต ----------
local saverSec = UI.section(visualPage, "saver", "🔋", "ประหยัดแบต (Battery Saver)", nil)

-- v2.7 NEW: ตั้งค่า Battery Saver
addInputToggleRow(saverSec, "Saver: Stop 3D + FPS Cap", state.saverFpsCap, state.saverStop3D, function(_, render)
	state.saverStop3D = not state.saverStop3D
	render(state.saverStop3D)
end, function(val)
	state.saverFpsCap = math.clamp(math.floor(val), 0, 240)
end)

-- Glossy Blue Battery Saver Button with Lightning
local stSpecialRow = Instance.new("Frame")
stSpecialRow.Size = UDim2.new(1, 0, 0, 40)
stSpecialRow.BackgroundTransparency = 1
stSpecialRow.LayoutOrder = getOrder()
stSpecialRow.Parent = saverSec

local stBtnWrapper = Instance.new("Frame")
stBtnWrapper.Size = UDim2.new(1, -6, 1, -4)
stBtnWrapper.Position = UDim2.new(0, 3, 0, 2)
stBtnWrapper.BackgroundColor3 = Color3.fromRGB(6, 25, 48)
stBtnWrapper.BorderSizePixel = 0
stBtnWrapper.Parent = stSpecialRow
Instance.new("UICorner", stBtnWrapper).CornerRadius = UDim.new(1, 0)

local wrapperStroke = Instance.new("UIStroke")
wrapperStroke.Color = Color3.fromRGB(0, 175, 255)
wrapperStroke.Thickness = 1.8
wrapperStroke.Parent = stBtnWrapper

local stBtn = Instance.new("TextButton")
stBtn.Size = UDim2.new(1, 0, 1, 0)
stBtn.BackgroundTransparency = 1
stBtn.Text = ""
stBtn.Parent = stBtnWrapper

local innerGlow = Instance.new("Frame")
innerGlow.Size = UDim2.new(1, 0, 1, 0)
innerGlow.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
innerGlow.BackgroundTransparency = 0
innerGlow.ZIndex = 0
innerGlow.Parent = stBtnWrapper
Instance.new("UICorner", innerGlow).CornerRadius = UDim.new(1, 0)

local innerShadow = Instance.new("UIGradient")
innerShadow.Rotation = 90
innerShadow.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 130, 235)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 70, 150)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 20, 60))
})
innerShadow.Parent = innerGlow

local stText = Instance.new("TextLabel")
stText.Size = UDim2.new(1, 0, 1, 0)
stText.BackgroundTransparency = 1
stText.Text = "⚡ BATTERY SAVER OVERLAY"
stText.TextColor3 = Color3.fromRGB(240, 250, 255)
stText.Font = Enum.Font.GothamBold
stText.TextSize = 11.5
stText.ZIndex = 2
stText.Parent = stBtnWrapper

stBtn.MouseButton1Click:Connect(function()
	applyScreenTime(true)
end)

-- ---------- v3.15 หมวด: HUD Builder ----------
do
	local hudSec = UI.section(visualPage, "visual_hud", "🧩", "HUD Builder (วิดเจ็ตลากวางได้)", function()
		local c = UI.hudCfg()
		if not c.on then return nil end
		local n = 0
		for _, wc in pairs(c.w) do if type(wc) == "table" and wc.on then n = n + 1 end end
		return n .. " วิดเจ็ต"
	end)
	addToggleRow(hudSec, "แสดง HUD (ลากวางได้)", UI.hudCfg().on == true, function(_, render)
		local c = UI.hudCfg()
		c.on = not c.on
		render(c.on)
		UI.applyHud()
	end)
	for _, def in ipairs(UI.HUD_WIDGETS) do
		local c = UI.hudCfg()
		local on = type(c.w[def.key]) == "table" and c.w[def.key].on == true
		addToggleRow(hudSec, "HUD: " .. def.label, on, function(_, render)
			local cfg = UI.hudCfg()
			cfg.w[def.key] = type(cfg.w[def.key]) == "table" and cfg.w[def.key] or {}
			cfg.w[def.key].on = not cfg.w[def.key].on
			render(cfg.w[def.key].on)
			if cfg.on then UI.applyHud() end
		end)
	end
	UI.inputRow(hudSec, "ความทึบพื้นหลัง HUD (%)", UI.hudCfg().alpha, function(v)
		UI.hudCfg().alpha = math.clamp(math.floor(v), 1, 100)
		if UI.hudCfg().on then UI.applyHud() end
	end)
	UI.inputRow(hudSec, "ขนาด HUD (%)", UI.hudCfg().scale, function(v)
		UI.hudCfg().scale = math.clamp(math.floor(v), 50, 200)
		if UI.hudCfg().on then UI.applyHud() end
	end)
	UI.button(hudSec, "↺  รีเซ็ตตำแหน่ง HUD", "ghost", function() UI.hudResetPos() end)
	UI.hintLabel(hudSec, "เลือกวิดเจ็ตที่ต้องการ แล้วลากไปวางตรงไหนก็ได้บนจอ (จำตำแหน่งให้) • อัปเดตทุกครึ่งวินาที • ไม่บังปุ่มเกมถ้าวางมุมจอ")
end
UI.refreshSections()
end

do -- WAYPOINTS TAB (v2.7 FIX: แยก scope ลดจำนวน local ไม่ให้เกินลิมิต 200 ของ Luau)
-- [TAB 4] WAYPOINTS 📍 (UPGRADED WITH DYNAMIC '+' ADD BUTTON)
local waypointsPage = registerTab("points", "Point", "📍", false)
-- v3.3: แบ่งหมวดพับ/กางได้
local wpSetSec = UI.section(waypointsPage, "wp_set", "⚙", "ตั้งค่าการวาร์ป", function()
	return state.wpTween and 1 or 0
end)
local wpListSec = UI.section(waypointsPage, "wp_list", "📍", "จุดวาร์ป (Waypoints)", function()
	local n = 0
	for _ in pairs(state.savedPositions) do n = n + 1 end
	return n > 0 and (tostring(n) .. " จุด") or nil
end, true)

local waypointsListContainer = Instance.new("Frame")
waypointsListContainer.Name = "WaypointsListContainer"
waypointsListContainer.Size = UDim2.new(1, 0, 0, 0)
waypointsListContainer.AutomaticSize = Enum.AutomaticSize.Y
waypointsListContainer.BackgroundTransparency = 1
waypointsListContainer.LayoutOrder = 1
waypointsListContainer.Parent = wpListSec

local wpListLayout = Instance.new("UIListLayout")
wpListLayout.SortOrder = Enum.SortOrder.LayoutOrder
wpListLayout.Padding = UDim.new(0, 6)
wpListLayout.Parent = waypointsListContainer

wpListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	if activeTabId == "points" then
		adjustPanelHeight(true)
	end
end)

-- v2.7: ระบบวาร์ปแบบ Tween (เลื่อนนุ่ม) หรือวาร์ปทันที + เก็บทิศที่หันด้วย CFrame
local wpUpdaters = {}

local function goToWaypointCF(cf)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or typeof(cf) ~= "CFrame" then return false end
	if UI.pushUndo then UI.pushUndo(root.CFrame) end -- v3.9: จำจุดก่อนวาร์ป (รวมแบบ Smooth Tween)
	if state.wpTween then
		local dist = (root.Position - cf.Position).Magnitude
		local dur = math.clamp(dist / math.max(tonumber(state.wpTweenSpeed) or 120, 1), 0.1, 15)
		local tw = TweenService:Create(root, TweenInfo.new(dur, Enum.EasingStyle.Linear), {CFrame = cf})
		tw:Play()
	else
		root.CFrame = cf
	end
	return true
end

-- ---------- v3.4: Waypoint ESP (แสดงจุดวาร์ปที่บันทึกไว้เป็นป้ายในโลก + ระยะ) ----------
UI._wpEsp = {cache = {}}
function UI.applyWpEsp(on)
	local W = UI._wpEsp
	if W.conn then W.conn:Disconnect(); W.conn = nil end
	for _, d in pairs(W.cache) do
		pcall(function() d.att:Destroy() end)
	end
	W.cache = {}
	if W.folder then pcall(function() W.folder:Destroy() end); W.folder = nil end
	if not on then return end

	local folder = Instance.new("Folder")
	folder.Name = "Phumipad_WaypointESP"
	safeParentGui(folder)
	W.folder = folder
	local last = 0
	W.conn = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - last < 0.2 then return end
		last = now
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		-- ลบป้ายของจุดที่ถูกลบ/ย้าย
		for idx, d in pairs(W.cache) do
			if state.savedPositions[idx] ~= d.cf then
				pcall(function() d.att:Destroy() end)
				W.cache[idx] = nil
			end
		end
		for idx, cf in pairs(state.savedPositions) do
			if typeof(cf) == "CFrame" then
				local d = W.cache[idx]
				if not d then
					local att = Instance.new("Attachment")
					att.Name = "PP_WP_" .. tostring(idx)
					att.Parent = Workspace.Terrain
					att.WorldPosition = cf.Position
					local bb = Instance.new("BillboardGui")
					bb.Adornee = att
					bb.Size = UDim2.new(0, 170, 0, 40)
					bb.StudsOffset = Vector3.new(0, 3, 0)
					bb.AlwaysOnTop = true
					bb.LightInfluence = 0
					bb.MaxDistance = 100000
					bb.Parent = folder
					local nl = Instance.new("TextLabel")
					nl.Size = UDim2.new(1, 0, 0.55, 0)
					nl.BackgroundTransparency = 1
					nl.TextColor3 = Color3.fromRGB(255, 200, 60)
					nl.TextStrokeTransparency = 0
					nl.Font = Enum.Font.GothamBold
					nl.TextSize = 13
					nl.Parent = bb
					local dl = Instance.new("TextLabel")
					dl.Size = UDim2.new(1, 0, 0.45, 0)
					dl.Position = UDim2.new(0, 0, 0.55, 0)
					dl.BackgroundTransparency = 1
					dl.TextColor3 = Color3.fromRGB(255, 255, 255)
					dl.TextStrokeTransparency = 0.2
					dl.Font = Enum.Font.GothamMedium
					dl.TextSize = 11
					dl.Parent = bb
					d = {att = att, bb = bb, nl = nl, dl = dl, cf = cf}
					W.cache[idx] = d
				end
				d.nl.Text = "📍 " .. tostring(state.savedNames[idx] or ("Spot " .. idx))
				d.dl.Text = root and string.format("%d m", math.floor((root.Position - cf.Position).Magnitude)) or ""
			end
		end
	end)
end

addToggleRow(wpSetSec, "Waypoint ESP (แสดงจุดในโลก)", state.wpEsp, function(_, render)
	state.wpEsp = not state.wpEsp
	render(state.wpEsp)
	UI.applyWpEsp(state.wpEsp)
end)

-- ---------- v3.4: กลับจุดตาย ----------
local deathSec = UI.section(waypointsPage, "wp_death", "💀", "กลับจุดตาย", function()
	return state.autoDeathReturn and 1 or 0
end)
local deathLbl = addSectionLabel(deathSec, "จุดตายล่าสุด: ยังไม่มี")

local function hookDeath(char)
	task.spawn(function()
		local hum = char:WaitForChild("Humanoid", 15)
		if not hum then return end
		hum.Died:Connect(function()
			local r = char:FindFirstChild("HumanoidRootPart")
			if r then
				state.lastDeathCF = r.CFrame
				state.lastDeathAt = os.clock()
			end
		end)
	end)
end
if player.Character then hookDeath(player.Character) end
table.insert(globalConns, player.CharacterAdded:Connect(function(char)
	hookDeath(char)
	if state.autoDeathReturn and state.lastDeathCF and state.lastDeathAt and os.clock() - state.lastDeathAt < 120 then
		local cf = state.lastDeathCF
		task.spawn(function()
			char:WaitForChild("HumanoidRootPart", 10)
			task.wait(1.2) -- รอเกมวางตัวละครเสร็จก่อน
			if goToWaypointCF(cf) then
				sendNotification("กลับจุดตาย", "วาร์ปกลับจุดที่ตายแล้ว", Color3.fromRGB(255, 175, 25))
			end
		end)
	end
end))

addRefinedToolButton(deathSec, "วาร์ปกลับจุดตายล่าสุด", "💀", Color3.fromRGB(255, 120, 60), function()
	if not state.lastDeathCF then
		sendNotification("กลับจุดตาย", "ยังไม่มีจุดตายในรอบนี้", Color3.fromRGB(255, 160, 0))
		return
	end
	goToWaypointCF(state.lastDeathCF)
end)
addToggleRow(deathSec, "Auto กลับจุดตายหลังเกิดใหม่", state.autoDeathReturn, function(_, render)
	state.autoDeathReturn = not state.autoDeathReturn
	render(state.autoDeathReturn)
end)

task.spawn(function()
	while scriptAlive do
		task.wait(1)
		if activeTabId == "points" and state.lastDeathAt and deathLbl.Parent then
			local ago = math.floor(os.clock() - state.lastDeathAt)
			local p = state.lastDeathCF.Position
			deathLbl.Text = string.format("จุดตายล่าสุด: %d, %d, %d  •  %s ที่แล้ว", math.floor(p.X), math.floor(p.Y), math.floor(p.Z),
				ago < 60 and (ago .. " วิ") or (math.floor(ago / 60) .. " นาที"))
		end
	end
end)

-- ---------- v3.9 หมวด: เครื่องมือตำแหน่ง (Undo TP / Trail / ไม้บรรทัด) ----------
local posToolSec = UI.section(waypointsPage, "wp_tools", "🧭", "เครื่องมือตำแหน่ง", function()
	local n = #UI._undo.stack
	local on = (state.trail and 1 or 0) + (state.ruler and 1 or 0)
	if on > 0 then return on end
	return n > 0 and ("↩ " .. n) or nil
end)
local undoLbl = addSectionLabel(posToolSec, "↩ จุดก่อนวาร์ปที่จำไว้: 0 / 10")
addRefinedToolButton(posToolSec, "ย้อนกลับจุดก่อนวาร์ป (Undo TP)", "↩", Color3.fromRGB(0, 210, 255), function()
	UI.undoTP()
end)
local trailControl = addInputToggleRow(posToolSec, "Trail เส้นทางที่เดินผ่าน (จำนวนจุด)", state.trailMax, state.trail, function(_, render)
	state.trail = not state.trail
	render(state.trail)
	UI.applyTrail(state.trail)
end, function(val)
	state.trailMax = math.clamp(math.floor(val), 20, 2000)
end)
addPresetChips(posToolSec, {150, 400, 800, 1500}, function(val) trailControl.setVal(val) end)
addRefinedToolButton(posToolSec, "ล้างเส้นทาง Trail", "🧹", Color3.fromRGB(150, 165, 190), function()
	UI.clearTrail()
end)
addToggleRow(posToolSec, "ไม้บรรทัดวัดระยะ (แตะจุดที่จะวัด)", false, function(_, render)
	state.ruler = not state.ruler
	render(state.ruler)
	UI.applyRuler(state.ruler)
end)
local rulerModeLbl = addSectionLabel(posToolSec, "โหมดวัด: " .. (state.rulerMode == "me" and "จากตัวเรา" or "จุดถึงจุด"))
addPresetChips(posToolSec, {"จุดถึงจุด", "จากตัวเรา"}, function(v)
	state.rulerMode = (v == "จากตัวเรา") and "me" or "ab"
	rulerModeLbl.Text = "โหมดวัด: " .. v
	if state.ruler then UI.applyRuler(true) end
end)
task.spawn(function()
	while scriptAlive do
		task.wait(0.5)
		if undoLbl.Parent and activeTabId == "points" then
			undoLbl.Text = string.format("↩ จุดก่อนวาร์ปที่จำไว้: %d / 10", #UI._undo.stack)
		end
	end
end)

local function createWaypointSlot(slotIndex, isRemovable)
	state.savedNames[slotIndex] = state.savedNames[slotIndex] or ("Spot " .. slotIndex)
	state.waypointSlots[slotIndex] = true

	local row = Instance.new("Frame")
	row.Name = "WaypointSlot_" .. slotIndex
	row.Size = UDim2.new(1, 0, 0, 30)
	row.BackgroundColor3 = Color3.fromRGB(18, 22, 34)
	row.BorderSizePixel = 0
	row.LayoutOrder = slotIndex
	row.Parent = waypointsListContainer
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

	local rStroke = Instance.new("UIStroke")
	rStroke.Color = Color3.fromRGB(36, 44, 64)
	rStroke.Thickness = 1
	rStroke.Parent = row

	local nameBox = Instance.new("TextBox")
	nameBox.Size = isRemovable and UDim2.new(0.34, -6, 1, -6) or UDim2.new(0.38, -6, 1, -6)
	nameBox.Position = UDim2.new(0, 4, 0, 3)
	nameBox.BackgroundColor3 = Color3.fromRGB(26, 32, 48)
	nameBox.BorderSizePixel = 0
	nameBox.Text = state.savedNames[slotIndex]
	nameBox.TextColor3 = Color3.fromRGB(230, 240, 255)
	nameBox.Font = Enum.Font.GothamMedium
	nameBox.TextSize = 10.5
	nameBox.TextTruncate = Enum.TextTruncate.AtEnd
	nameBox.ClearTextOnFocus = false
	nameBox.Parent = row
	Instance.new("UICorner", nameBox).CornerRadius = UDim.new(0, 5)

	nameBox.FocusLost:Connect(function()
		if nameBox.Text == "" or string.gsub(nameBox.Text, "%s+", "") == "" then
			nameBox.Text = "Spot " .. slotIndex
		end
		state.savedNames[slotIndex] = nameBox.Text
	end)

	local actionBtn = Instance.new("TextButton")
	actionBtn.Size = isRemovable and UDim2.new(0.36, -4, 1, -6) or UDim2.new(0.42, -4, 1, -6)
	actionBtn.Position = isRemovable and UDim2.new(0.34, 2, 0, 3) or UDim2.new(0.38, 2, 0, 3)
	actionBtn.BackgroundColor3 = Color3.fromRGB(26, 32, 48)
	actionBtn.BorderSizePixel = 0
	actionBtn.Text = "Set " .. slotIndex
	actionBtn.TextColor3 = Color3.fromRGB(225, 235, 255)
	actionBtn.Font = Enum.Font.GothamBold
	actionBtn.TextSize = 10
	actionBtn.TextTruncate = Enum.TextTruncate.AtEnd
	actionBtn.Parent = row
	Instance.new("UICorner", actionBtn).CornerRadius = UDim.new(0, 5)

	local clearBtn = Instance.new("TextButton")
	clearBtn.Size = isRemovable and UDim2.new(0.18, -4, 1, -6) or UDim2.new(0.2, -4, 1, -6)
	clearBtn.Position = isRemovable and UDim2.new(0.70, 0, 0, 3) or UDim2.new(0.8, 0, 0, 3)
	clearBtn.BackgroundColor3 = Color3.fromRGB(185, 45, 55)
	clearBtn.BorderSizePixel = 0
	clearBtn.Text = "Clear"
	clearBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	clearBtn.Font = Enum.Font.GothamBold
	clearBtn.TextSize = 10
	clearBtn.Parent = row
	Instance.new("UICorner", clearBtn).CornerRadius = UDim.new(0, 5)

	if isRemovable then
		local delBtn = Instance.new("TextButton")
		delBtn.Size = UDim2.new(0.12, -4, 1, -6)
		delBtn.Position = UDim2.new(0.88, 0, 0, 3)
		delBtn.BackgroundColor3 = Color3.fromRGB(40, 24, 32)
		delBtn.BorderSizePixel = 0
		delBtn.Text = "X"
		delBtn.TextColor3 = Color3.fromRGB(255, 90, 105)
		delBtn.Font = Enum.Font.GothamBold
		delBtn.TextSize = 10
		delBtn.Parent = row
		Instance.new("UICorner", delBtn).CornerRadius = UDim.new(0, 5)

		delBtn.MouseButton1Click:Connect(function()
			state.savedPositions[slotIndex] = nil
			state.savedNames[slotIndex] = nil
			state.waypointSlots[slotIndex] = nil
			wpUpdaters[slotIndex] = nil
			row:Destroy()
			adjustPanelHeight(true)
		end)
	end

	-- v2.7: ปุ่ม Go แสดงระยะห่างจากจุดนั้นแบบเรียลไทม์
	local function updateVisual()
		local cf = state.savedPositions[slotIndex]
		if cf then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				actionBtn.Text = string.format("Go • %sm", formatStatDiff(math.floor((root.Position - cf.Position).Magnitude)))
			else
				actionBtn.Text = "Go " .. slotIndex
			end
			actionBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 125)
		else
			actionBtn.Text = "Set " .. slotIndex
			actionBtn.BackgroundColor3 = Color3.fromRGB(26, 32, 48)
		end
	end
	wpUpdaters[slotIndex] = updateVisual
	updateVisual()

	actionBtn.MouseButton1Click:Connect(function()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		if state.savedPositions[slotIndex] then
			if goToWaypointCF(state.savedPositions[slotIndex]) then
				sendNotification("Teleported", "Warped to " .. (state.savedNames[slotIndex] or ("Spot " .. slotIndex)), Color3.fromRGB(255, 175, 25))
			end
		else
			state.savedPositions[slotIndex] = root.CFrame
			updateVisual()
			sendNotification("Waypoint Saved", "Saved " .. (state.savedNames[slotIndex] or ("Spot " .. slotIndex)), Color3.fromRGB(0, 210, 130))
		end
	end)

	clearBtn.MouseButton1Click:Connect(function()
		state.savedPositions[slotIndex] = nil
		updateVisual()
	end)
end

-- v2.7: โหลด Waypoint จาก Config (ถ้ามี) ไม่งั้นสร้าง 4 จุดเริ่มต้น
local initialSlots = 4
if type(loadedWaypoints) == "table" and #loadedWaypoints > 0 then
	initialSlots = math.max(4, #loadedWaypoints)
	for i, entry in ipairs(loadedWaypoints) do
		if type(entry) == "table" then
			if type(entry.name) == "string" and entry.name ~= "" then
				state.savedNames[i] = entry.name
			end
			if type(entry.cf) == "table" and #entry.cf == 12 then
				local ok, cf = pcall(function() return CFrame.new((table.unpack or unpack)(entry.cf)) end)
				if ok then state.savedPositions[i] = cf end
			end
		end
	end
end
for i = 1, initialSlots do
	state.waypointCount = i
	createWaypointSlot(i, i > 4)
end

-- อัปเดตระยะห่างทุก 0.5 วินาที เฉพาะตอนเปิดแท็บ Point
task.spawn(function()
	while scriptAlive do
		task.wait(0.5)
		if activeTabId == "points" and f.Visible and not state.isFolded then
			for _, fn in pairs(wpUpdaters) do pcall(fn) end
		end
	end
end)

-- v2.7: ตัวเลือก Tween วาร์ปแบบนุ่ม (ค่า = ความเร็ว studs/วินาที)
local wpTweenControl = addInputToggleRow(wpSetSec, "Smooth Tween TP (speed)", state.wpTweenSpeed, state.wpTween, function(_, render)
	state.wpTween = not state.wpTween
	render(state.wpTween)
end, function(val)
	state.wpTweenSpeed = math.max(val, 1)
end)
wpTweenControl.row.LayoutOrder = 0

-- ปุ่ม '+' สำหรับเพิ่มจุด Waypoint ใหม่ได้ไม่จำกัด
local addWaypointBtn = Instance.new("TextButton")
addWaypointBtn.Name = "AddWaypointButton"
addWaypointBtn.Size = UDim2.new(1, 0, 0, 32)
addWaypointBtn.BackgroundColor3 = Color3.fromRGB(22, 28, 44)
addWaypointBtn.BorderSizePixel = 0
addWaypointBtn.Text = "+  Add New Waypoint"
addWaypointBtn.TextColor3 = Color3.fromRGB(255, 190, 45)
addWaypointBtn.Font = Enum.Font.GothamBold
addWaypointBtn.TextSize = 11
addWaypointBtn.AutoButtonColor = false
addWaypointBtn.LayoutOrder = 9999
addWaypointBtn.Parent = wpListSec
Instance.new("UICorner", addWaypointBtn).CornerRadius = UDim.new(0, 7)

local addWpStroke = Instance.new("UIStroke")
addWpStroke.Color = Color3.fromRGB(255, 175, 25)
addWpStroke.Thickness = 1.2
addWpStroke.Transparency = 0.35
addWpStroke.Parent = addWaypointBtn

addWaypointBtn.MouseEnter:Connect(function()
	TweenService:Create(addWaypointBtn, TweenInfo.new(0.18), {BackgroundColor3 = Color3.fromRGB(32, 40, 62)}):Play()
	TweenService:Create(addWpStroke, TweenInfo.new(0.18), {Transparency = 0}):Play()
end)

addWaypointBtn.MouseLeave:Connect(function()
	TweenService:Create(addWaypointBtn, TweenInfo.new(0.18), {BackgroundColor3 = Color3.fromRGB(22, 28, 44)}):Play()
	TweenService:Create(addWpStroke, TweenInfo.new(0.18), {Transparency = 0.35}):Play()
end)

addWaypointBtn.MouseButton1Click:Connect(function()
	state.waypointCount = state.waypointCount + 1
	createWaypointSlot(state.waypointCount, true)
	sendNotification("Waypoint Added", "Created Spot " .. tostring(state.waypointCount), Color3.fromRGB(255, 175, 25))
	adjustPanelHeight(true)
end)
-- v3.14: เพิ่มจุดวาร์ปจากโค้ด (ใช้ตอนนำเข้าจากคลังเกม)
function UI.addWaypoint(name, cf)
	state.waypointCount = state.waypointCount + 1
	local i = state.waypointCount
	state.savedNames[i] = name
	state.savedPositions[i] = cf
	createWaypointSlot(i, true)
	adjustPanelHeight(true)
	if UI.rebuildPathWpChips then pcall(UI.rebuildPathWpChips) end
	return i
end
end

-- =========================================================================

-- =========================================================================
-- ============ v3.1: OBJECT ESP / CLICK-DELETE / CHAT LOG =================
-- =========================================================================
-- ---------- OBJECT ESP ----------
local function removeObjectESP()
	if state._objEspConn then state._objEspConn:Disconnect(); state._objEspConn = nil end
	if state._objEspFolder then pcall(function() state._objEspFolder:Destroy() end); state._objEspFolder = nil end
	state._objEspCache = {}
end

local function applyObjectESP(on)
	removeObjectESP()
	if not on then return end
	if not state.objEspFilter or state.objEspFilter == "" then
		state.objEsp = false
		sendNotification("Object ESP", "ใส่ชื่อของที่ต้องการหาก่อน เช่น Chest", Color3.fromRGB(255, 160, 0))
		return
	end

	local folder = Instance.new("Folder")
	folder.Name = "Phumipad_ObjectESP"
	safeParentGui(folder)
	state._objEspFolder = folder
	state._objEspCache = {}

	local lastScan = 0
	state._objEspConn = RunService.Heartbeat:Connect(function()
		if not state.objEsp then return end
		local now = os.clock()
		local myChar = player.Character
		local root = myChar and (myChar:FindFirstChild("HumanoidRootPart") or myChar.PrimaryPart)

		-- สแกนหาวัตถุใหม่ทุก 2 วินาที (ไม่สแกนทุกเฟรม เพื่อไม่ให้กระตุก)
		if now - lastScan > 2 then
			lastScan = now
			local found = 0
			for _, obj in ipairs(Workspace:GetDescendants()) do
				if found > 120 then break end
				if (obj:IsA("BasePart") or obj:IsA("Model")) and UI.nameMatches(obj.Name, state.objEspFilter) then
					local part = obj:IsA("BasePart") and obj or (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart"))
					if part and not state._objEspCache[obj] and not Players:GetPlayerFromCharacter(obj) then
						found = found + 1
						local bb = Instance.new("BillboardGui")
						bb.Name = obj.Name .. "_OBJ"
						bb.Adornee = part
						bb.Size = UDim2.new(0, 190, 0, 34)
						bb.StudsOffset = Vector3.new(0, 2.4, 0)
						bb.AlwaysOnTop = true
						bb.LightInfluence = 0
						bb.MaxDistance = 5000
						bb.Parent = folder
						local lb = Instance.new("TextLabel")
						lb.Size = UDim2.new(1, 0, 1, 0)
						lb.BackgroundTransparency = 1
						lb.TextColor3 = Color3.fromRGB(255, 255, 255)
						lb.TextStrokeTransparency = 0
						lb.TextStrokeColor3 = UI.accent()
						lb.Font = Enum.Font.GothamBold
						lb.TextSize = 13
						lb.Text = obj.Name
						lb.Parent = bb
						local hl = Instance.new("Highlight")
						hl.Adornee = obj
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.FillColor = UI.accent()
						hl.OutlineColor = Color3.fromRGB(255, 255, 255)
						hl.FillTransparency = 0.6
						hl.Parent = folder
						state._objEspCache[obj] = {bb = bb, lb = lb, hl = hl, part = part}
					end
				end
			end
		end

		for obj, data in pairs(state._objEspCache) do
			if not obj.Parent or not data.part or not data.part.Parent then
				pcall(function() data.bb:Destroy() end)
				pcall(function() data.hl:Destroy() end)
				state._objEspCache[obj] = nil
			elseif root then
				local d = math.floor((data.part.Position - root.Position).Magnitude)
				data.lb.Text = string.format("%s  [%d m]", obj.Name, d)
				data.lb.TextStrokeColor3 = UI.accent()
				data.hl.FillColor = UI.accent()
			end
		end
	end)
end
UI.applyObjectESP = applyObjectESP
UI.removeObjectESP = removeObjectESP

-- ---------- CLICK TO DELETE ----------
local function applyClickDelete(on)
	if state._delConn then state._delConn:Disconnect(); state._delConn = nil end
	if state._delConn2 then state._delConn2:Disconnect(); state._delConn2 = nil end
	if not on then return end
	local downs = {}
	-- v3.7: นับเฉพาะ "แตะ/คลิกสั้นๆ" (ลากหมุนกล้องไม่ลบของ) • มือถือใช้ตำแหน่งแตะที่ถูกต้อง
	state._delConn = UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe or not state.clickDelete then return end
		local isTouch = input.UserInputType == Enum.UserInputType.Touch
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and not isTouch then return end
		if not isTouch and not UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) and not UserInputService:IsKeyDown(Enum.KeyCode.RightAlt) then
			return
		end
		downs[input] = {t = os.clock(), p = input.Position}
	end)
	state._delConn2 = UserInputService.InputEnded:Connect(function(input)
		local d = downs[input]
		downs[input] = nil
		if not d or not state.clickDelete then return end
		if os.clock() - d.t > 0.35 or (input.Position - d.p).Magnitude > 12 then return end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local ray
		if input.UserInputType == Enum.UserInputType.Touch then
			ray = cam:ScreenPointToRay(input.Position.X, input.Position.Y)
		else
			local m = UserInputService:GetMouseLocation()
			ray = cam:ViewportPointToRay(m.X, m.Y)
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {player.Character, UI._aw and UI._aw.part}
		local res = Workspace:Raycast(ray.Origin, ray.Direction * 5000, params)
		if res and res.Instance and not res.Instance:IsA("Terrain") then
			local target = res.Instance
			if Players:GetPlayerFromCharacter(target.Parent) then
				sendNotification("Click Delete", "ไม่ลบตัวผู้เล่น", Color3.fromRGB(255, 160, 0))
				return
			end
			table.insert(state.deletedParts, {inst = target, parent = target.Parent})
			target.Parent = nil
			sendNotification("Deleted", target.Name .. "  (กู้คืนได้ในแท็บ Util)", UI.accent())
		end
	end)
end

local function restoreDeleted()
	local n = 0
	for i = #state.deletedParts, 1, -1 do
		local d = state.deletedParts[i]
		if d.inst and d.parent then
			pcall(function() d.inst.Parent = d.parent end)
			n = n + 1
		end
		table.remove(state.deletedParts, i)
	end
	return n
end
UI.applyClickDelete = applyClickDelete
UI.restoreDeleted = restoreDeleted

-- ---------- CHAT LOGGER ----------
local function launchChatLogger()
	local existing = (targetContainer and targetContainer:FindFirstChild("Phumipad_ChatLog")) or playerGui:FindFirstChild("Phumipad_ChatLog")
	if existing then existing.Enabled = not existing.Enabled; return end

	local w = UI.window("Phumipad_ChatLog", "Chat Logger", "💬", 330)
	local count = UI.banner(w.content, nil, string.format("เก็บข้อความไว้ %d รายการ", #state.chatLog))

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, 0, 0, 260)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 3
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.LayoutOrder = getOrder()
	list.Parent = w.content
	UI.bind(list, "ScrollBarImageColor3", "accent")
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, 5)
	ll.Parent = list

	local function redraw()
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
		end
		count.Text = string.format("เก็บข้อความไว้ %d รายการ", #state.chatLog)
		local start = math.max(1, #state.chatLog - 80)
		for i = start, #state.chatLog do
			local entry = state.chatLog[i]
			local row = UI.card(list, 0)
			row.Size = UDim2.new(1, -6, 0, 0)
			row.AutomaticSize = Enum.AutomaticSize.Y
			local who = Instance.new("TextLabel")
			who.Size = UDim2.new(1, -20, 0, 16)
			who.Position = UDim2.new(0, 10, 0, 6)
			who.BackgroundTransparency = 1
			who.Text = string.format("[%s]  %s", entry.time, entry.who)
			who.Font = Enum.Font.GothamBold
			who.TextSize = 11.5
			who.TextXAlignment = Enum.TextXAlignment.Left
			who.Parent = row
			UI.bind(who, "TextColor3", "accent")
			local msg = Instance.new("TextLabel")
			msg.Size = UDim2.new(1, -20, 0, 0)
			msg.AutomaticSize = Enum.AutomaticSize.Y
			msg.Position = UDim2.new(0, 10, 0, 23)
			msg.BackgroundTransparency = 1
			msg.Text = entry.msg
			msg.Font = Enum.Font.GothamMedium
			msg.TextSize = 12.5
			msg.TextWrapped = true
			msg.TextXAlignment = Enum.TextXAlignment.Left
			msg.Parent = row
			UI.bind(msg, "TextColor3", "text")
			local pad = Instance.new("UIPadding")
			pad.PaddingBottom = UDim.new(0, 8)
			pad.Parent = row
		end
		task.defer(function()
			list.CanvasPosition = Vector2.new(0, list.AbsoluteCanvasSize.Y)
		end)
	end

	UI.buttonPair(w.content, "รีเฟรช", "ghost", redraw, "ล้างบันทึก", "danger", function()
		state.chatLog = {}
		redraw()
	end)
	UI.button(w.content, "คัดลอกทั้งหมด", "primary", function()
		local parts = {}
		for _, e in ipairs(state.chatLog) do
			table.insert(parts, string.format("[%s] %s: %s", e.time, e.who, e.msg))
		end
		local text = table.concat(parts, "\n")
		if setclipboard then
			setclipboard(text)
			sendNotification("Chat Log", "คัดลอกแชตทั้งหมดแล้ว", UI.accent())
		elseif toclipboard then
			toclipboard(text)
			sendNotification("Chat Log", "คัดลอกแชตทั้งหมดแล้ว", UI.accent())
		end
	end)
	redraw()
end
UI.launchChatLogger = launchChatLogger

-- ============ TOOL WINDOWS (v3.0 Neo Window Kit - เปลี่ยนตามธีม) ==========
-- =========================================================================
local function findToolGui(name)
	local found = (targetContainer and targetContainer:FindFirstChild(name)) or playerGui:FindFirstChild(name)
	if not found then pcall(function() found = CoreGui:FindFirstChild(name) end) end
	return found
end

-- 1. VEHICLE SPEED ADJUST
local function launchVehicleSpeedAdjustScript()
	local existing = findToolGui("UniversalSpeedAdjustGui")
	if existing then existing:Destroy(); return end

	local w = UI.window("UniversalSpeedAdjustGui", "Vehicle Speed Adjust", "🏎️", 290)
	local intens = 350
	local isEnabled = false

	local status = UI.banner(w.content, nil, "นั่งรถก่อน แล้วกด F หรือปุ่มด้านล่าง")
	local box = UI.inputRow(w.content, "แรงผลัก (Impulse)", intens, function(v) intens = v end)
	addPresetChips(w.content, {50, 150, 350, 600, 1000}, function(v)
		intens = v
		box.Text = tostring(v)
	end)

	local toggleBtn, setStyle
	local function toggleState()
		isEnabled = not isEnabled
		if isEnabled then
			setStyle("danger", "หยุดเร่ง  (F)")
			status.Text = "🟢  กำลังเร่งความเร็ว • แรง " .. tostring(intens)
		else
			setStyle("primary", "เริ่มเร่งความเร็ว  (F)")
			status.Text = "นั่งรถก่อน แล้วกด F หรือปุ่มด้านล่าง"
		end
	end
	toggleBtn, setStyle = UI.button(w.content, "เริ่มเร่งความเร็ว  (F)", "primary", toggleState)

	local keyConn = UserInputService.InputBegan:Connect(function(input, gpe)
		if not gpe and input.KeyCode == Enum.KeyCode.F then toggleState() end
	end)
	local stepConnection = RunService.Stepped:Connect(function()
		if isEnabled then
			local subject = Workspace.CurrentCamera and Workspace.CurrentCamera.CameraSubject
			if subject and subject:IsA("Humanoid") then
				if subject.SeatPart then
					subject.SeatPart:ApplyImpulse(subject.SeatPart.CFrame.LookVector * Vector3.new(intens, intens, intens))
				end
			elseif subject and subject:IsA("BasePart") then
				subject:ApplyImpulse(subject.CFrame.LookVector * Vector3.new(intens, intens, intens))
			end
		end
	end)
	w.gui.Destroying:Connect(function()
		isEnabled = false
		pcall(function() stepConnection:Disconnect() end)
		pcall(function() keyConn:Disconnect() end)
	end)
end

-- 2. AUTO CLICKER
local function launchAutoClickerScript()
	local existing = findToolGui("Phumipad_AutoClicker_UI")
	if existing then existing:Destroy(); return end

	local w = UI.window("Phumipad_AutoClicker_UI", "Auto Clicker", "⚡", 290)
	w.gui.IgnoreGuiInset = true

	local marker = Instance.new("Frame")
	marker.Name = "ClickIndicatorMarker"
	marker.Size = UDim2.new(0, 18, 0, 18)
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.BackgroundColor3 = UI.accent()
	marker.BackgroundTransparency = 0.2
	marker.BorderSizePixel = 0
	marker.Visible = false
	marker.ZIndex = 100
	marker.Parent = w.gui
	UI.corner(marker, "full")
	local ms = Instance.new("UIStroke")
	ms.Color = Color3.fromRGB(255, 255, 255)
	ms.Thickness = 2
	ms.Parent = marker
	TweenService:Create(marker, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.7}):Play()

	local isClicking, turboMode, cpsValue, clickPosition, settingPosConn = false, false, 10, nil, nil
	local clickCount = 0

	local status = UI.banner(w.content, nil, "พร้อมใช้งาน • 0 คลิก")
	local cpsBox = UI.inputRow(w.content, "คลิกต่อวินาที (CPS)", cpsValue, function(v) cpsValue = v end)
	addPresetChips(w.content, {5, 10, 20, 50, 100}, function(v)
		cpsValue = v
		cpsBox.Text = tostring(v)
	end)

	local function releaseMouse()
		local pos = clickPosition or UserInputService:GetMouseLocation()
		pcall(function() VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0) end)
	end
	local function triggerClick(pos)
		local cam = Workspace.CurrentCamera
		local x = pos and pos.X or (cam.ViewportSize.X / 2)
		local y = pos and pos.Y or (cam.ViewportSize.Y / 2)
		pcall(function()
			VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
			task.wait(0.001)
			VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
		end)
		clickCount = clickCount + 1
	end

	local posBtn, setPosStyle
	posBtn, setPosStyle = UI.button(w.content, "🎯  ตั้งจุดคลิก  (ตอนนี้: กลางจอ)", "ghost", function()
		if settingPosConn then return end
		setPosStyle("primary", "👆  แตะจุดบนจอที่ต้องการ...")
		task.wait(0.15)
		settingPosConn = UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				local mousePos = UserInputService:GetMouseLocation()
				local posX = (input.UserInputType == Enum.UserInputType.MouseButton1) and mousePos.X or input.Position.X
				local posY = (input.UserInputType == Enum.UserInputType.MouseButton1) and mousePos.Y or input.Position.Y
				clickPosition = Vector2.new(posX, posY)
				marker.Position = UDim2.new(0, posX, 0, posY)
				marker.Visible = true
				setPosStyle("ghost", string.format("🎯  จุดคลิก: (%d, %d)  • แตะเพื่อเปลี่ยน", posX, posY))
				settingPosConn:Disconnect()
				settingPosConn = nil
			end
		end)
	end)

	addToggleRow(w.content, "🔥 Turbo Mode (คลิกทุกเฟรม)", false, function(_, render)
		turboMode = not turboMode
		render(turboMode)
	end)

	local startBtn, setStartStyle
	local function stopClicking()
		isClicking = false
		releaseMouse()
		setStartStyle("primary", "START AUTO CLICK")
	end
	startBtn, setStartStyle = UI.button(w.content, "START AUTO CLICK", "primary", function()
		if not isClicking then
			isClicking = true
			clickCount = 0
			setStartStyle("danger", "STOP AUTO CLICK")
			task.spawn(function()
				while isClicking and w.gui.Parent do
					triggerClick(clickPosition)
					if turboMode then RunService.RenderStepped:Wait() else task.wait(1 / math.clamp(cpsValue, 0.001, 1000)) end
				end
				releaseMouse()
			end)
			task.spawn(function()
				while isClicking and w.gui.Parent do
					status.Text = string.format("🟢  กำลังคลิก • %s คลิก", formatStatDiff(clickCount))
					task.wait(0.25)
				end
				if w.gui.Parent then
					status.Text = string.format("หยุดแล้ว • รวม %s คลิก", formatStatDiff(clickCount))
				end
			end)
		else
			stopClicking()
		end
	end)

	w.gui.Destroying:Connect(function()
		isClicking = false
		if settingPosConn then pcall(function() settingPosConn:Disconnect() end) end
	end)
end

-- 3. STALKER
local function launchStalkerScript()
	local existing = findToolGui("StalkerUI")
	if existing then existing.Enabled = not existing.Enabled; return end

	local w = UI.window("StalkerUI", "Stalker", "🎯", 300)
	local selectedUser = nil
	local status = UI.banner(w.content, nil, "เป้าหมาย: ยังไม่ได้เลือก")
	UI.playerList(w.content, w.gui, 190, function(p)
		selectedUser = p and p.Name or nil
		if not _G.active then
			status.Text = p and ("เป้าหมาย: " .. (p.DisplayName or p.Name)) or "เป้าหมาย: ยังไม่ได้เลือก"
		end
	end)

	local function stopStalk()
		_G.active = false
		_G.user = ""
		if _G.StalkConnection then pcall(function() _G.StalkConnection:Disconnect() end); _G.StalkConnection = nil end
	end

	UI.buttonPair(w.content, "START", "primary", function()
		if not selectedUser then
			sendNotification("Stalker", "เลือกผู้เล่นจากรายชื่อก่อน", Color3.fromRGB(255, 175, 25))
			return
		end
		if _G.StalkConnection then pcall(function() _G.StalkConnection:Disconnect() end); _G.StalkConnection = nil end
		_G.active = true
		_G.user = selectedUser
		status.Text = "🟢  กำลังตาม: " .. selectedUser
		_G.StalkConnection = RunService.RenderStepped:Connect(function()
			if not _G.active then return end
			local tPlr = Players:FindFirstChild(_G.user)
			local tChar = tPlr and tPlr.Character
			local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
			local myChar = player.Character
			local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
			if tRoot and myRoot then
				myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 3)
			end
		end)
	end, "STOP", "danger", function()
		stopStalk()
		status.Text = selectedUser and ("หยุดแล้ว • เป้าหมาย: " .. selectedUser) or "เป้าหมาย: ยังไม่ได้เลือก"
	end)

	w.gui.Destroying:Connect(stopStalk)
end

-- 4. PLAYER TELEPORT
local function launchPlayerTeleportScript()
	local existing = findToolGui("TeleportUI")
	if existing then existing.Enabled = not existing.Enabled; return end

	local w = UI.window("TeleportUI", "Player Teleport", "📍", 300)
	local targetPlr = nil
	local status = UI.banner(w.content, nil, "เลือกผู้เล่นแล้วกด Teleport")
	UI.playerList(w.content, w.gui, 210, function(p)
		targetPlr = p
		status.Text = p and ("ปลายทาง: " .. (p.DisplayName or p.Name)) or "เลือกผู้เล่นแล้วกด Teleport"
	end)
	UI.button(w.content, "⚡  TELEPORT ไปหาผู้เล่น", "primary", function()
		if not targetPlr then
			sendNotification("Teleport", "เลือกผู้เล่นจากรายชื่อก่อน", Color3.fromRGB(255, 175, 25))
			return
		end
		local tRoot = targetPlr.Character and targetPlr.Character:FindFirstChild("HumanoidRootPart")
		local myChar = player.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if tRoot and myRoot then
			myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 3)
			sendNotification("Teleported", "วาร์ปไปหา " .. (targetPlr.DisplayName or targetPlr.Name), UI.accent())
		else
			sendNotification("Teleport", "ผู้เล่นยังไม่เกิด / ไม่มีตัวละคร", Color3.fromRGB(255, 90, 105))
		end
	end)
end

-- 5. SPECTATE PLAYER
local function resetCameraToSelf()
	if state._spectateConn then
		state._spectateConn:Disconnect()
		state._spectateConn = nil
	end
	local cam = Workspace.CurrentCamera
	local myChar = player.Character
	local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
	if cam and myHum then
		cam.CameraSubject = myHum
		cam.CameraType = Enum.CameraType.Custom
	end
end

UI.resetCameraToSelf = resetCameraToSelf -- v3.7: ให้ระบบสลับเมนูหยุด Spectate ได้

local function launchSpectateScript()
	local existing = findToolGui("SpectateUI")
	if existing then existing.Enabled = not existing.Enabled; return end

	local w = UI.window("SpectateUI", "Spectate Player", "🎥", 300)
	local selectedTargetPlr = nil
	local isSpectating = false
	local status = UI.banner(w.content, nil, "กำลังดู: ตัวเอง")
	local plist

	local function startSpectatingTarget(targetPlr)
		if not targetPlr then return end
		if UI.resolveConflicts then UI.resolveConflicts("#spectate") end -- v3.7: ปิด Freecam ก่อน
		selectedTargetPlr = targetPlr
		isSpectating = true
		if state._spectateConn then state._spectateConn:Disconnect(); state._spectateConn = nil end
		status.Text = "👁  กำลังส่อง: " .. (targetPlr.DisplayName or targetPlr.Name)
		state._spectateConn = RunService.RenderStepped:Connect(function()
			if not isSpectating or not selectedTargetPlr or not selectedTargetPlr.Parent then
				isSpectating = false
				resetCameraToSelf()
				status.Text = "กำลังดู: ตัวเอง (เป้าหมายออกไปแล้ว)"
				return
			end
			local tHum = selectedTargetPlr.Character and selectedTargetPlr.Character:FindFirstChildOfClass("Humanoid")
			local cam = Workspace.CurrentCamera
			if cam and tHum then cam.CameraSubject = tHum end
		end)
	end

	local function stopSpectate()
		isSpectating = false
		resetCameraToSelf()
		status.Text = "กำลังดู: ตัวเอง"
	end

	plist = UI.playerList(w.content, w.gui, 180, function(p)
		if p then
			startSpectatingTarget(p)
		elseif isSpectating then
			stopSpectate()
		end
	end)

	local function cycle(dir)
		local others = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then table.insert(others, p) end
		end
		if #others == 0 then
			sendNotification("Spectate", "ไม่มีผู้เล่นคนอื่นในเซิร์ฟ", Color3.fromRGB(255, 175, 25))
			return
		end
		local idx = 0
		for i, p in ipairs(others) do
			if p == selectedTargetPlr then idx = i end
		end
		idx = ((idx - 1 + dir) % #others) + 1
		plist.setSelected(others[idx])
		startSpectatingTarget(others[idx])
	end

	UI.buttonPair(w.content, "<  ก่อนหน้า", "ghost", function() cycle(-1) end, "ถัดไป  >", "ghost", function() cycle(1) end)
	UI.buttonPair(w.content, "👁  SPECTATE", "primary", function()
		if selectedTargetPlr then
			startSpectatingTarget(selectedTargetPlr)
		else
			sendNotification("Spectate", "เลือกผู้เล่นจากรายชื่อก่อน", Color3.fromRGB(255, 175, 25))
		end
	end, "🔄  STOP / ME", "danger", stopSpectate)

	w.gui.Destroying:Connect(function()
		isSpectating = false
		resetCameraToSelf()
	end)
end

-- ================== [TAB 5] MORE TOOLS 🧰 (SORTED A - Z) ==================
local toolsPage = registerTab("tools", "Tools", "🧰", false)
-- v3.3: แบ่งหมวดพับ/กางได้ (เก็บในตารางเดียว ลดจำนวน local)
UI.sectionControls(toolsPage)
local toolSecs = {}
toolSecs.player = UI.section(toolsPage, "tools_player", "👥", "เครื่องมือเกี่ยวกับผู้เล่น", nil)
toolSecs.general = UI.section(toolsPage, "tools_general", "🛠", "เครื่องมือทั่วไป", nil)
toolSecs.ext = UI.section(toolsPage, "tools_ext", "🌐", "สคริปต์ภายนอก (โหลดจากเว็บ)", nil)
toolSecs.custom = UI.section(toolsPage, "tools_custom", "⭐", "เมนูสคริปต์ของคุณเอง", function()
	local n = type(state.customTools) == "table" and #state.customTools or 0
	return n > 0 and (tostring(n) .. " เมนู") or nil
end, true)

-- 1. Aiming (Aimbot)
addRefinedToolButton(toolSecs.ext, "Aiming (Aimbot)", "👁", Color3.fromRGB(170, 85, 255), function()
	pcall(function()
		getgenv().SCRIPT_KEY = "KEYLESS"
		loadstring(game:HttpGet("https://api.jnkie.com/api/v1/luascripts/public/82b850540226f85fb5fa2ed6406f8649dabbffd0907865e1c8c62d203faa7959/download"))()
	end)
end)

-- (v2.7: ลบ Anti AFK ภายนอกออก - ใช้ Built-in Anti-AFK ในแท็บ Util แทน)

-- 3. Auto Clicker
addRefinedToolButton(toolSecs.general, "Auto Clicker", "⚡", Color3.fromRGB(255, 150, 0), function()
	launchAutoClickerScript()
end)

-- 4. Fly GUI (V3) - นำกลับมาตามคำขอ (ยังมี Fly Built-in ในแท็บ Move ให้เลือกใช้ด้วย)
addRefinedToolButton(toolSecs.ext, "Fly GUI (V3)", "🚀", Color3.fromRGB(0, 195, 255), function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/XNEOFF/FlyGuiV3/main/FlyGuiV3.txt"))()
	end)
end)

-- 5. Player Teleport
addRefinedToolButton(toolSecs.player, "Player Teleport", "📍", Color3.fromRGB(100, 140, 255), function()
	launchPlayerTeleportScript()
end)

-- (v2.7: ย้าย Rejoin / Server Hop ไปแท็บ Server และเขียนใหม่แบบ Built-in)

-- 8. NEW: Spectate Player (With Search & Scroll List)
addRefinedToolButton(toolSecs.player, "Spectate Player", "🎥", Color3.fromRGB(0, 225, 255), function()
	launchSpectateScript()
end)

-- 9. Stalker
addRefinedToolButton(toolSecs.player, "Stalker", "🎯", Color3.fromRGB(255, 65, 80), function()
	launchStalkerScript()
end)
addRefinedToolButton(toolSecs.general, "Explorer (ดูโครงสร้างเกมแบบ Dex)", "🗂", Color3.fromRGB(120, 170, 255), function()
	UI.openExplorer()
end)
addRefinedToolButton(toolSecs.general, "แผนที่เต็มจอ", "🗺", Color3.fromRGB(60, 140, 255), function()
	UI.openBigMap()
end)
addRefinedToolButton(toolSecs.general, "จุดสำคัญในแมพ (ร้าน • NPC • จุดเกิด • พอร์ทัล)", "🗺", Color3.fromRGB(0, 200, 140), function()
	UI.openPlaces()
end)
-- ---------- v3.9: การ์ดข้อมูลผู้เล่น ----------
addRefinedToolButton(toolSecs.player, "ข้อมูลผู้เล่น (Player Info)", "🪪", Color3.fromRGB(255, 200, 40), function()
	UI.openPlayerInfo()
end)

-- 10. Vehicle Speed Adjust
addRefinedToolButton(toolSecs.general, "Vehicle Speed Adjust", "🏎️", Color3.fromRGB(0, 230, 140), function()
	launchVehicleSpeedAdjustScript()
end)

-- 11. Chat Logger (v3.1)
addRefinedToolButton(toolSecs.general, "Chat Logger", "💬", Color3.fromRGB(0, 200, 220), function()
	UI.launchChatLogger()
end)

-- =========================================================================
-- ============ v3.1: CUSTOM SCRIPT BUTTONS (ผู้ใช้เพิ่มเมนูเอง) ===========
-- =========================================================================
do
	local ICONS = {"🚀", "⚡", "🎯", "🔥", "💎", "⭐", "🛠", "🎮", "👁", "🧲", "🗝", "💰",
		"🐾", "🍀", "🧊", "🌙", "☀", "🎲", "🏆", "🔔", "📦", "🧪", "🩸", "🕹"}

	local customHolder = Instance.new("Frame")
	customHolder.Name = "CustomToolsHolder"
	customHolder.Size = UDim2.new(1, 0, 0, 0)
	customHolder.AutomaticSize = Enum.AutomaticSize.Y
	customHolder.BackgroundTransparency = 1
	customHolder.LayoutOrder = getOrder()
	customHolder.Parent = toolSecs.custom
	local chLayout = Instance.new("UIListLayout")
	chLayout.SortOrder = Enum.SortOrder.LayoutOrder
	chLayout.Padding = UDim.new(0, 7)
	chLayout.Parent = customHolder

	local rebuildCustom

	local function runCustom(entry)
		local code = entry.code or ""
		if code == "" then
			sendNotification("Custom Script", "ยังไม่ได้ใส่ลิงก์หรือโค้ด", Color3.fromRGB(255, 160, 0))
			return
		end
		task.spawn(function()
			local ok, err = pcall(function()
				local trimmed = string.match(code, "^%s*(.-)%s*$")
				if string.match(trimmed, "^https?://") then
					-- เป็นลิงก์: ดึงมารันให้อัตโนมัติ
					loadstring(game:HttpGet(trimmed))()
				else
					loadstring(trimmed)()
				end
			end)
			if not ok then
				sendNotification("Custom Script Error", tostring(err), Color3.fromRGB(255, 70, 90))
				warn("[Phumipad Custom]: " .. tostring(err))
			end
		end)
	end

	-- หน้าต่างตั้งค่า (เพิ่ม / แก้ไข)
	local function openEditor(index)
		local entry = index and state.customTools[index] or {name = "", icon = "🚀", code = ""}
		local isNew = index == nil
		local w = UI.window("Phumipad_CustomEditor", isNew and "เพิ่มเมนูของคุณ" or "แก้ไขเมนู", "➕", 330)

		local draftIcon = entry.icon or "🚀"
		local draftName = entry.name or ""
		local draftCode = entry.code or ""

		UI.banner(w.content, nil, "ตั้งชื่อ เลือกไอคอน แล้วใส่ลิงก์สคริปต์")

		local nameBox = UI.filterRow(w.content, "ชื่อเมนู", draftName, "เช่น Infinite Yield", function(v)
			draftName = v
		end)

		local iconLabel = addSectionLabel(w.content, "เลือกไอคอน  •  " .. draftIcon)
		local iconGrid = Instance.new("Frame")
		iconGrid.Size = UDim2.new(1, 0, 0, 0)
		iconGrid.AutomaticSize = Enum.AutomaticSize.Y
		iconGrid.BackgroundTransparency = 1
		iconGrid.LayoutOrder = getOrder()
		iconGrid.Parent = w.content
		local ig = Instance.new("UIGridLayout")
		ig.CellSize = UDim2.new(0, 38, 0, 38)
		ig.CellPadding = UDim2.new(0, 6, 0, 6)
		ig.SortOrder = Enum.SortOrder.LayoutOrder
		ig.Parent = iconGrid

		local iconCells = {}
		local function paintIcons()
			for ic, cell in pairs(iconCells) do
				local sel = (ic == draftIcon)
				cell.btn.BackgroundColor3 = sel and UI.color("accentSoft") or UI.color("surface")
				cell.st.Color = sel and UI.accent() or UI.color("stroke")
				cell.st.Transparency = sel and 0 or 0.45
			end
			iconLabel.Text = "เลือกไอคอน  •  " .. draftIcon
		end
		for i, ic in ipairs(ICONS) do
			local b = Instance.new("TextButton")
			b.Text = ic
			b.TextSize = 18
			b.Font = Enum.Font.GothamBold
			b.BorderSizePixel = 0
			b.AutoButtonColor = false
			b.LayoutOrder = i
			b:SetAttribute("PPNoTheme", true)
			b.Parent = iconGrid
			UI.corner(b, 10)
			local st = Instance.new("UIStroke")
			st.Thickness = 1
			st.Parent = b
			local sc = Instance.new("UIScale")
			sc.Parent = b
			iconCells[ic] = {btn = b, st = st}
			b.MouseButton1Click:Connect(function()
				sc.Scale = 0.8
				TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
				draftIcon = ic
				paintIcons()
			end)
		end
		paintIcons()

		addSectionLabel(w.content, "ลิงก์สคริปต์ หรือโค้ด loadstring")
		local codeCard = UI.card(w.content, 92)
		local codeBox = Instance.new("TextBox")
		codeBox.Size = UDim2.new(1, -20, 1, -16)
		codeBox.Position = UDim2.new(0, 10, 0, 8)
		codeBox.BackgroundTransparency = 1
		codeBox.Text = draftCode
		codeBox.PlaceholderText = "วางลิงก์ raw ได้เลย เช่น https://raw.githubusercontent.com/.../script.lua"
		codeBox.Font = Enum.Font.Code
		codeBox.TextSize = 12
		codeBox.TextXAlignment = Enum.TextXAlignment.Left
		codeBox.TextYAlignment = Enum.TextYAlignment.Top
		codeBox.TextWrapped = true
		codeBox.MultiLine = true
		codeBox.ClearTextOnFocus = false
		codeBox.Parent = codeCard
		UI.bind(codeBox, "TextColor3", "text")
		UI.bind(codeBox, "PlaceholderColor3", "sub")
		codeBox.FocusLost:Connect(function() draftCode = codeBox.Text end)

		UI.button(w.content, "วางจากคลิปบอร์ด", "ghost", function()
			local ok, txt = pcall(function()
				if getclipboard then return getclipboard() end
				if syn and syn.get_clipboard then return syn.get_clipboard() end
				return nil
			end)
			if ok and type(txt) == "string" and txt ~= "" then
				codeBox.Text = txt
				draftCode = txt
				sendNotification("Custom Script", "วางจากคลิปบอร์ดแล้ว", UI.accent())
			else
				sendNotification("Custom Script", "executor นี้อ่านคลิปบอร์ดไม่ได้ ให้วางเองในช่อง", Color3.fromRGB(255, 160, 0))
			end
		end)

		UI.buttonPair(w.content, "บันทึก", "primary", function()
			draftName = nameBox.Text
			draftCode = codeBox.Text
			if string.match(draftName or "", "^%s*$") then
				sendNotification("Custom Script", "ตั้งชื่อเมนูก่อน", Color3.fromRGB(255, 160, 0))
				return
			end
			local data = {name = draftName, icon = draftIcon, code = draftCode}
			if isNew then
				table.insert(state.customTools, data)
			else
				state.customTools[index] = data
			end
			rebuildCustom()
			saveConfig(true)
			w.close()
			sendNotification("Custom Script", "บันทึกเมนู \"" .. draftName .. "\" แล้ว", UI.accent())
		end, isNew and "ยกเลิก" or "ลบเมนูนี้", isNew and "ghost" or "danger", function()
			if not isNew then
				table.remove(state.customTools, index)
				rebuildCustom()
				saveConfig(true)
			end
			w.close()
		end)
	end

	rebuildCustom = function()
		for _, c in ipairs(customHolder:GetChildren()) do
			if not c:IsA("UIListLayout") then c:Destroy() end
		end
		for i, entry in ipairs(state.customTools) do
			local row = addRefinedToolButton(customHolder, entry.name, entry.icon or "🚀", UI.accent(), function()
				runCustom(entry)
			end)
			-- ปุ่มแก้ไข (เฟือง) มุมขวา
			local gear = Instance.new("TextButton")
			gear.Size = UDim2.new(0, 26, 0, 26)
			gear.Position = UDim2.new(1, -56, 0.5, -13)
			gear.BackgroundTransparency = 1
			gear.Text = "⚙"
			gear.Font = Enum.Font.GothamBold
			gear.TextSize = 15
			gear.AutoButtonColor = false
			gear.ZIndex = 8
			gear.Parent = row
			UI.bind(gear, "TextColor3", "sub")
			gear.MouseButton1Click:Connect(function() openEditor(i) end)
		end
		adjustPanelHeight(true)
	end

	local addBtn = UI.button(toolSecs.custom, "+   เพิ่มเมนูสคริปต์ของคุณเอง", "primary", function()
		openEditor(nil)
	end)
	addBtn.LayoutOrder = getOrder()
	rebuildCustom()
end

do -- SERVER + SETTINGS TABS (v2.7 FIX: แยก scope ลดจำนวน local ไม่ให้เกินลิมิต 200 ของ Luau)
-- =========================================================================
-- =========================================================================
-- ============ [TAB] AUTOMATION 🤖 (v3.1 Universal Tools) =================
-- =========================================================================
local autoPage = registerTab("auto", "Auto", "🤖", false)
UI.sectionControls(autoPage)

do
	local function nameMatches(objName, filterText)
		if not filterText or filterText == "" then return true end
		local lowered = string.lower(objName)
		for word in string.gmatch(string.lower(filterText), "[^,]+") do
			word = string.match(word, "^%s*(.-)%s*$")
			if word ~= "" and string.find(lowered, word, 1, true) then return true end
		end
		return false
	end
	UI.nameMatches = nameMatches

	local function myRoot()
		local c = player.Character
		return c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart)
	end

	-- ---------- AUTO INTERACT ----------
	local aInteractSec = UI.section(autoPage, "auto_interact", "🤝", "Auto Interact (กดปุ่มรอบตัว)", function() return state.autoInteract and 1 or 0 end)
	local interactFilterBox
	local interactCtl = addInputToggleRow(aInteractSec, "Auto Interact (ระยะ studs)", state.autoInteractRange, state.autoInteract, function(_, render)
		state.autoInteract = not state.autoInteract
		render(state.autoInteract)
		if state.autoInteract then
			sendNotification("Auto Interact", "กำลังกดปุ่มโต้ตอบรอบตัวอัตโนมัติ", UI.accent())
		end
	end, function(v) state.autoInteractRange = math.clamp(v, 1, 500) end)
	addPresetChips(aInteractSec, {10, 20, 40, 80, 150}, function(v) interactCtl.setVal(v) end)
	interactFilterBox = UI.filterRow(aInteractSec, "กรองชื่อปุ่ม (เว้นว่าง = ทุกปุ่ม)", state.autoInteractFilter, "เช่น Collect, Claim, Buy", function(v)
		state.autoInteractFilter = v
	end)

	task.spawn(function()
		while scriptAlive do
			if state.autoInteract then
				local root = myRoot()
				if root then
					local range = tonumber(state.autoInteractRange) or 20
					for _, pr in ipairs(Workspace:GetDescendants()) do
						if not state.autoInteract then break end
						if pr:IsA("ProximityPrompt") and pr.Enabled then
							local part = pr.Parent
							if part and part:IsA("BasePart") and (part.Position - root.Position).Magnitude <= range then
								if nameMatches(pr.ObjectText .. " " .. pr.ActionText .. " " .. part.Name, state.autoInteractFilter) then
									pcall(function() fireproximityprompt(pr) end)
								end
							end
						end
					end
				end
			end
			task.wait(math.max(tonumber(state.autoInteractDelay) or 0.35, 0.1))
		end
	end)

	-- ---------- AUTO COLLECT (MAGNET) ----------
	local aCollectSec = UI.section(autoPage, "auto_collect", "🧲", "Auto Collect (เก็บของรอบตัว)", function() return state.autoCollect and 1 or 0 end)
	local collectCtl = addInputToggleRow(aCollectSec, "Auto Collect (ระยะ studs)", state.autoCollectRange, state.autoCollect, function(_, render)
		state.autoCollect = not state.autoCollect
		render(state.autoCollect)
		if state.autoCollect then
			sendNotification("Auto Collect", "กำลังเก็บของรอบตัวอัตโนมัติ", UI.accent())
		end
	end, function(v) state.autoCollectRange = math.clamp(v, 1, 500) end)
	addPresetChips(aCollectSec, {15, 30, 60, 100, 200}, function(v) collectCtl.setVal(v) end)
	UI.filterRow(aCollectSec, "กรองชื่อของ (เว้นว่าง = Tool ทุกชิ้น)", state.autoCollectFilter, "เช่น Coin, Gem, Egg", function(v)
		state.autoCollectFilter = v
	end)
	addToggleRow(aCollectSec, "ดูดของมาหาตัว (Magnet) แทนการเดินไปเก็บ", state.autoCollectMagnet, function(_, render)
		state.autoCollectMagnet = not state.autoCollectMagnet
		render(state.autoCollectMagnet)
	end)

	task.spawn(function()
		while scriptAlive do
			if state.autoCollect then
				local root = myRoot()
				if root then
					local range = tonumber(state.autoCollectRange) or 30
					local filter = state.autoCollectFilter
					local count = 0
					for _, obj in ipairs(Workspace:GetDescendants()) do
						if not state.autoCollect or count > 60 then break end
						local target = nil
						if obj:IsA("Tool") and obj:FindFirstChildWhichIsA("BasePart") then
							target = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart")
						elseif filter ~= "" and obj:IsA("BasePart") and obj.CanTouch then
							if nameMatches(obj.Name, filter) then target = obj end
						end
						if target and nameMatches(obj.Name, filter) then
							local d = (target.Position - root.Position).Magnitude
							if d <= range and d > 0.5 then
								count = count + 1
								if state.autoCollectMagnet then
									pcall(function()
										target.CFrame = root.CFrame
										if obj:IsA("Tool") then
											firetouchinterest(target, root, 0)
											firetouchinterest(target, root, 1)
										end
									end)
								else
									pcall(function()
										firetouchinterest(target, root, 0)
										firetouchinterest(target, root, 1)
									end)
								end
							end
						end
					end
				end
			end
			task.wait(math.max(tonumber(state.autoCollectDelay) or 0.4, 0.15))
		end
	end)

	-- ---------- AUTO EQUIP / USE TOOL ----------
	local aToolSec = UI.section(autoPage, "auto_tool", "⛏", "Auto Tool (ถือ/ใช้เครื่องมือ)", function() return (state.autoEquip and 1 or 0) + (state.autoUseTool and 1 or 0) end)
	addToggleRow(aToolSec, "Auto Equip (หยิบเครื่องมือชิ้นแรกมาถือ)", state.autoEquip, function(_, render)
		state.autoEquip = not state.autoEquip
		render(state.autoEquip)
	end)
	local useCtl = addInputToggleRow(aToolSec, "Auto Use Tool (ครั้ง/วินาที)", state.autoUseRate, state.autoUseTool, function(_, render)
		state.autoUseTool = not state.autoUseTool
		render(state.autoUseTool)
	end, function(v) state.autoUseRate = math.clamp(v, 0.2, 60) end)
	addPresetChips(aToolSec, {1, 3, 5, 10, 20}, function(v) useCtl.setVal(v) end)

	task.spawn(function()
		while scriptAlive do
			if state.autoEquip then
				local char = player.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum and char and not char:FindFirstChildOfClass("Tool") then
					local bp = player:FindFirstChildOfClass("Backpack")
					local tool = bp and bp:FindFirstChildOfClass("Tool")
					if tool then pcall(function() hum:EquipTool(tool) end) end
				end
			end
			task.wait(0.6)
		end
	end)
	task.spawn(function()
		while scriptAlive do
			if state.autoUseTool then
				local char = player.Character
				local tool = char and char:FindFirstChildOfClass("Tool")
				if tool then pcall(function() tool:Activate() end) end
				task.wait(1 / math.clamp(tonumber(state.autoUseRate) or 3, 0.2, 60))
			else
				task.wait(0.3)
			end
		end
	end)

	-- ---------- WAYPOINT ROUTE ----------
	local aRouteSec = UI.section(autoPage, "auto_route", "🗺", "Waypoint Route (วนตามจุด)", function() return state.routeRunning and 1 or 0 end)
	local routeCtl = addInputToggleRow(aRouteSec, "Run Route (พักจุดละ ? วิ)", state.routeDelay, state.routeRunning, function(_, render)
		state.routeRunning = not state.routeRunning
		render(state.routeRunning)
		if state.routeRunning then
			sendNotification("Waypoint Route", "เริ่มวนตามจุด Waypoint", UI.accent())
		end
	end, function(v) state.routeDelay = math.clamp(v, 0.2, 600) end)
	addPresetChips(aRouteSec, {1, 2, 5, 10, 30}, function(v) routeCtl.setVal(v) end)
	-- ---------- v3.9: จัดลำดับ Route + โหมดการวน ----------
	addRefinedToolButton(aRouteSec, "จัดลำดับ Route (เลือกจุด / เรียงลำดับ)", "🗂", Color3.fromRGB(255, 175, 25), function()
		UI.openRouteEditor()
	end)
	local MODE_NAME = {loop = "วนรอบ", pingpong = "ไป-กลับ", random = "สุ่มลำดับ"}
	local routeModeLbl = addSectionLabel(aRouteSec, "โหมดการวน: " .. (MODE_NAME[state.routeMode] or "วนรอบ"))
	addPresetChips(aRouteSec, {"วนรอบ", "ไป-กลับ", "สุ่มลำดับ"}, function(v)
		state.routeMode = (v == "ไป-กลับ") and "pingpong" or ((v == "สุ่มลำดับ") and "random" or "loop")
		routeModeLbl.Text = "โหมดการวน: " .. v
	end)
	-- v3.14: วิธีไปแต่ละจุดของ Route
	local routeTravelLbl = addSectionLabel(aRouteSec, "ไปแต่ละจุดแบบ: " .. ((state.routeTravel == "walk") and "เดิน (หาทาง)" or "วาร์ป"))
	addPresetChips(aRouteSec, {"วาร์ป", "เดิน (หาทาง)"}, function(v)
		state.routeTravel = (v == "วาร์ป") and "tp" or "walk"
		routeTravelLbl.Text = "ไปแต่ละจุดแบบ: " .. v
	end)

	task.spawn(function()
		while scriptAlive do
			if state.routeRunning then
				-- v3.9: ใช้ลำดับ/จุดที่เลือกจาก "จัดลำดับ Route" + โหมดการวน
				local idx = UI.routeList()
				if #idx == 0 then
					sendNotification("Waypoint Route", "ยังไม่มีจุดให้วน (บันทึกจุดในแท็บ Point หรือเลือกจุดในจัดลำดับ Route)", Color3.fromRGB(255, 160, 0))
					state.routeRunning = false
				else
					local seq = {}
					for _, i in ipairs(idx) do table.insert(seq, i) end
					if state.routeMode == "random" then
						for k = #seq, 2, -1 do
							local j = math.random(1, k)
							seq[k], seq[j] = seq[j], seq[k]
						end
					elseif state.routeMode == "pingpong" then
						for k = #idx - 1, 2, -1 do table.insert(seq, idx[k]) end
					end
					for _, i in ipairs(seq) do
						if not state.routeRunning then break end
						local cf = state.savedPositions[i]
						local root = myRoot()
						if cf and root then
							if state.routeTravel == "walk" and UI.pathWalkTo then
								UI.pathWalkTo(cf.Position, function() return state.routeRunning end, {fallbackTp = true})
							else
								root.CFrame = cf
							end
						end
						task.wait(math.clamp(tonumber(state.routeDelay) or 2, 0.2, 600))
					end
				end
			end
			task.wait(0.3)
		end
	end)

	-- ---------- MACRO RECORDER ----------
	local aMacroSec = UI.section(autoPage, "auto_macro", "🎬", "Macro (อัดการเดินแล้วเล่นซ้ำ)", function() if state.macroRecording then return "REC" elseif state.macroPlaying then return "PLAY" end return nil end)
	local macroStatus = UI.banner(aMacroSec, nil, "ยังไม่มีมาโคร")
	local recConn = nil

	local function updateMacroStatus()
		local n = #state.macroFrames
		if state.macroRecording then
			macroStatus.Text = string.format("🔴  กำลังอัด... %d เฟรม", n)
		elseif state.macroPlaying then
			macroStatus.Text = string.format("กำลังเล่นซ้ำ (%d เฟรม • %gx)", n, tonumber(state.macroSpeed) or 1)
		elseif n > 0 then
			macroStatus.Text = string.format("มีมาโคร %d เฟรม (~%.1f วิ)", n, n * 0.1)
		else
			macroStatus.Text = "ยังไม่มีมาโคร"
		end
	end

	local function stopRecord()
		state.macroRecording = false
		if recConn then pcall(function() recConn:Disconnect() end); recConn = nil end
		updateMacroStatus()
	end

	local recBtn, setRecStyle
	recBtn, setRecStyle = UI.button(aMacroSec, "เริ่มอัดมาโคร", "primary", function()
		if state.macroRecording then
			stopRecord()
			setRecStyle("primary", "เริ่มอัดมาโคร")
			sendNotification("Macro", string.format("อัดเสร็จ %d เฟรม", #state.macroFrames), UI.accent())
		else
			state.macroPlaying = false
			state.macroFrames = {}
			state.macroRecording = true
			setRecStyle("danger", "หยุดอัด")
			task.spawn(function()
				-- v3.9.1: จำจังหวะกระโดดด้วย (ช่องที่ 5 = 1 ถ้ากระโดดในช่วงเฟรมนั้น)
				local watchedHum, jumpConn, pendingJump = nil, nil, false
				while state.macroRecording and scriptAlive do
					local root = myRoot()
					if root then
						local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
						if hum ~= watchedHum then
							if jumpConn then jumpConn:Disconnect(); jumpConn = nil end
							watchedHum = hum
							if hum then
								jumpConn = hum.StateChanged:Connect(function(_, new)
									if new == Enum.HumanoidStateType.Jumping then pendingJump = true end
								end)
							end
						end
						local x, y, z = root.Position.X, root.Position.Y, root.Position.Z
						local _, ry = root.CFrame:ToEulerAnglesYXZ()
						table.insert(state.macroFrames, {x, y, z, ry, pendingJump and 1 or 0})
						pendingJump = false
						if #state.macroFrames >= 6000 then
							stopRecord()
							setRecStyle("primary", "เริ่มอัดมาโคร")
							sendNotification("Macro", "อัดครบ 10 นาที หยุดอัตโนมัติ", Color3.fromRGB(255, 160, 0))
						end
					end
					updateMacroStatus()
					task.wait(0.1)
				end
				if jumpConn then jumpConn:Disconnect() end
			end)
		end
	end)

	UI.buttonPair(aMacroSec, "เล่นซ้ำ (Play)", "primary", function()
		if state.macroPlaying then
			state.macroPlaying = false
			updateMacroStatus()
			return
		end
		if #state.macroFrames < 2 then
			sendNotification("Macro", "ยังไม่มีมาโคร กดอัดก่อน", Color3.fromRGB(255, 160, 0))
			return
		end
		stopRecord()
		if UI.resolveConflicts then UI.resolveConflicts("#macro") end -- v3.7: หยุด Route / Auto Collect ก่อน
		state.macroPlaying = true
		updateMacroStatus()
		-- v3.9.1: โหมดเดินจริง (ขาก้าวตามปกติ) -> ตัวละครเดินตาม "ตัวนำทาง" ที่วิ่งตามเส้นทางที่อัด
		if state.macroMode ~= "float" then
			task.spawn(function()
				local frames = state.macroFrames
				local n = #frames
				local function posOf(fr) return Vector3.new(fr[1], fr[2], fr[3]) end
				local function ghost(t)
					local p = math.max(t, 0) / 0.1
					local i = math.floor(p) + 1
					if i >= n then return posOf(frames[n]), frames[n][4] or 0, n end
					local a, b = frames[i], frames[i + 1]
					return posOf(a):Lerp(posOf(b), p - (i - 1)), a[4] or 0, i
				end
				local function flat(v) return Vector3.new(v.X, 0, v.Z) end
				-- ปิดปุ่มบังคับของผู้เล่นชั่วคราว กันจอย/คีย์บอร์ดแย่งกันสั่งเดิน
				local controls = nil
				pcall(function()
					local pm = player:FindFirstChild("PlayerScripts") and player.PlayerScripts:FindFirstChild("PlayerModule")
					if pm then
						controls = require(pm):GetControls()
						controls:Disable()
					end
				end)
				UI._macroDriving = true
				local t, lastJump, stuckT = 0, 0, 0
				local curHum, origSpeed = nil, nil
				local function snapTo(root, pos, yaw)
					root.AssemblyLinearVelocity = Vector3.zero
					root.CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
				end
				while state.macroPlaying and scriptAlive and n >= 2 do
					local dt = RunService.Heartbeat:Wait()
					local sp = math.clamp(tonumber(state.macroSpeed) or 1, 0.1, 5)
					t = t + dt * sp
					local root = myRoot()
					local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
					if root and hum and hum.Health > 0 then
						if hum ~= curHum then curHum, origSpeed = hum, hum.WalkSpeed end
						local gPos, gYaw, idx = ghost(t)
						if idx >= n then
							if state.macroLoop then
								t, lastJump = 0, 0
								gPos, gYaw, idx = ghost(0)
							else
								if (root.Position - gPos).Magnitude > 4 then snapTo(root, gPos, gYaw) end
								state.macroPlaying = false
								break
							end
						end
						local aheadPos = ghost(t + 0.25 * sp)
						local segSpeed = (flat(ghost(t + 0.1 * sp)) - flat(gPos)).Magnitude / 0.1
						local err = (flat(root.Position) - flat(gPos)).Magnitude
						if (root.Position - gPos).Magnitude > 12 or segSpeed > 150 then
							-- ห่างเกินไป / ตอนอัดมีการวาร์ป -> วางตัวที่ตำแหน่งตัวนำทาง
							snapTo(root, gPos, gYaw)
							stuckT = 0
						else
							-- กระโดดตามจังหวะที่อัดไว้ + กระโดดช่วยถ้าตัวนำทางสูงกว่าเรามาก (ขึ้นขั้น/ขอบ)
							for k = lastJump + 1, idx do
								if frames[k] and frames[k][5] == 1 then hum.Jump = true end
							end
							lastJump = idx
							if gPos.Y - root.Position.Y > 3 and hum.FloorMaterial ~= Enum.Material.Air then hum.Jump = true end
							if segSpeed < 0.5 and err < 0.6 then
								-- ช่วงยืนนิ่ง: หยุดเดินและหันตามทิศที่อัดไว้
								hum.WalkSpeed = origSpeed or 16
								hum:MoveTo(root.Position)
								root.CFrame = root.CFrame:Lerp(CFrame.new(root.Position) * CFrame.Angles(0, gYaw, 0), 0.2)
							else
								hum.WalkSpeed = math.clamp(segSpeed + err * 3, 4, 250)
								hum:MoveTo(Vector3.new(aheadPos.X, root.Position.Y, aheadPos.Z))
							end
							-- ติดสิ่งกีดขวางเกิน 1.2 วิ -> วางตัวที่ตำแหน่งตัวนำทาง
							if err > 3 and flat(root.AssemblyLinearVelocity).Magnitude < 1 then
								stuckT = stuckT + dt
								if stuckT > 1.2 then
									snapTo(root, gPos, gYaw)
									stuckT = 0
								end
							else
								stuckT = 0
							end
						end
					end
				end
				-- คืนค่าเดิมทั้งหมด
				UI._macroDriving = false
				pcall(function()
					local root = myRoot()
					local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
					if hum then
						hum.WalkSpeed = state.speedEnabled and (tonumber(state.speedValue) or 16) or (origSpeed or hum.WalkSpeed)
						hum:MoveTo(root.Position)
					end
				end)
				if controls then pcall(function() controls:Enable() end) end
				updateMacroStatus()
			end)
			return
		end
		-- โหมดลอยตามเฟรม (แม่นยำ แต่ขาไม่ก้าว) • v3.9: เกลี่ยระหว่างเฟรม และปรับความเร็วได้ระหว่างเล่น
		task.spawn(function()
			local frames = state.macroFrames
			local function cfOf(fr) return CFrame.new(fr[1], fr[2], fr[3]) * CFrame.Angles(0, fr[4] or 0, 0) end
			local t = 0
			while state.macroPlaying and scriptAlive and #frames >= 2 do
				local dt = RunService.Heartbeat:Wait()
				t = t + dt * math.clamp(tonumber(state.macroSpeed) or 1, 0.1, 5)
				local pos = t / 0.1
				local i = math.floor(pos) + 1
				if i >= #frames then
					if state.macroLoop then
						t, pos, i = 0, 0, 1
					else
						local root = myRoot()
						if root then root.CFrame = cfOf(frames[#frames]) end
						state.macroPlaying = false
						break
					end
				end
				local root = myRoot()
				if root and frames[i] and frames[i + 1] then
					root.CFrame = cfOf(frames[i]):Lerp(cfOf(frames[i + 1]), math.clamp(pos - (i - 1), 0, 1))
				end
			end
			updateMacroStatus()
		end)
	end, "ล้างมาโคร", "ghost", function()
		state.macroPlaying = false
		state.macroFrames = {}
		stopRecord()
		updateMacroStatus()
	end)
	-- ---------- v3.9: ความเร็วเล่นซ้ำ Macro ----------
	local macroSpeedLbl = addSectionLabel(aMacroSec, string.format("ความเร็วเล่นซ้ำ: %gx (ปรับได้ระหว่างเล่น)", tonumber(state.macroSpeed) or 1))
	addPresetChips(aMacroSec, {"0.5x", "1x", "1.5x", "2x", "3x"}, function(v)
		state.macroSpeed = tonumber((string.gsub(v, "x", ""))) or 1
		macroSpeedLbl.Text = string.format("ความเร็วเล่นซ้ำ: %gx (ปรับได้ระหว่างเล่น)", state.macroSpeed)
	end)
	local macroModeLbl = addSectionLabel(aMacroSec, "โหมดเล่นซ้ำ: " .. (state.macroMode == "float" and "ลอยตามเฟรม (แม่นยำ)" or "เดินจริง (เนียน)"))
	addPresetChips(aMacroSec, {"เดินจริง", "ลอยตามเฟรม"}, function(v)
		state.macroMode = (v == "ลอยตามเฟรม") and "float" or "walk"
		macroModeLbl.Text = "โหมดเล่นซ้ำ: " .. (state.macroMode == "float" and "ลอยตามเฟรม (แม่นยำ)" or "เดินจริง (เนียน)")
		if state.macroPlaying then
			sendNotification("Macro", "โหมดใหม่จะใช้ตอนกดเล่นครั้งถัดไป", UI.accent())
		end
	end)
	addToggleRow(aMacroSec, "เล่นซ้ำแบบวนลูป (Loop)", state.macroLoop, function(_, render)
		state.macroLoop = not state.macroLoop
		render(state.macroLoop)
	end)
	updateMacroStatus()

	-- ---------- ADMIN DETECTOR ----------
	local aSafeSec = UI.section(autoPage, "auto_safety", "🛡", "Safety (แอดมิน / กันเตะ)", function() return (state.adminDetect and 1 or 0) + (state.adminAutoHop and 1 or 0) + (state.antiKick and 1 or 0) end)
	addToggleRow(aSafeSec, "แจ้งเตือนเมื่อมีแอดมิน/ทีมงานเข้าเซิร์ฟ", state.adminDetect, function(_, render)
		state.adminDetect = not state.adminDetect
		render(state.adminDetect)
		if state.adminDetect then UI.scanAdmins() end
	end)
	addToggleRow(aSafeSec, "ย้ายเซิร์ฟอัตโนมัติเมื่อเจอแอดมิน", state.adminAutoHop, function(_, render)
		state.adminAutoHop = not state.adminAutoHop
		render(state.adminAutoHop)
	end)
	addToggleRow(aSafeSec, "Anti-Kick (กัน Kick ฝั่งเครื่องเรา)", state.antiKick, function(_, render)
		state.antiKick = not state.antiKick
		render(state.antiKick)
		if state.antiKick then UI.enableAntiKick() end
	end)
	-- v3.12: ตั้งเกณฑ์ตรวจแอดมิน
	UI.inputRow(aSafeSec, "แรงก์ขั้นต่ำที่นับเป็นทีมงาน (1-255)", state.adminMinRank, function(v)
		state.adminMinRank = math.clamp(math.floor(v), 2, 255)
		UI._staffCache, UI.adminWarned = {}, {}
	end)
	UI.filterRow(aSafeSec, "กลุ่มทีมงานเพิ่มเติม (Group ID)", (tonumber(state.adminExtraGroup) or 0) > 0 and tostring(state.adminExtraGroup) or "", "เว้นว่าง = ไม่ใช้", function(v)
		state.adminExtraGroup = math.max(0, math.floor(tonumber(string.match(tostring(v), "%d+")) or 0))
		UI._staffCache, UI.adminWarned = {}, {}
	end)
	addRefinedToolButton(aSafeSec, "ตรวจแรงก์ทุกคนในเซิร์ฟ (ปรับเกณฑ์)", "🛡", Color3.fromRGB(255, 90, 105), function()
		UI.openStaffCheck()
	end)
	UI.hintLabel(aSafeSec, "นับเป็นทีมงานเฉพาะ: เจ้าของเกม, แรงก์ 255, แรงก์ถึงเกณฑ์ หรือมีตำแหน่งอย่าง Admin / Moderator / Staff / Developer ในกลุ่มเกม • สมาชิกทั่วไปของกลุ่มไม่นับแล้ว • ถ้ายังจับผิด ให้กดตรวจแรงก์แล้วตั้งเกณฑ์ให้สูงกว่าแรงก์ของผู้เล่นทั่วไป")
	-- ---------- v3.10 หมวด: ชุดเมนูสำเร็จรูป ----------
	local presetSec = UI.section(autoPage, "auto_presets", "🧩", "ชุดเมนูสำเร็จรูป (Presets)", function()
		return (type(state.presets) == "table" and #state.presets > 0) and (tostring(#state.presets) .. " ชุดของคุณ") or nil
	end, true)
	local presetHolder = Instance.new("Frame")
	presetHolder.Size = UDim2.new(1, 0, 0, 0)
	presetHolder.AutomaticSize = Enum.AutomaticSize.Y
	presetHolder.BackgroundTransparency = 1
	presetHolder.LayoutOrder = getOrder()
	presetHolder.Parent = presetSec
	do
		local l = Instance.new("UIListLayout")
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, 6)
		l.Parent = presetHolder
	end
	function UI.rebuildPresetList()
		UI.clearChildren(presetHolder)
		for i, p in ipairs(UI.allPresets()) do
			local row = UI.card(presetHolder, 52)
			row.LayoutOrder = i
			row:SetAttribute("PPNoCompact", true)
			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(1, -128, 0, 20)
			t.Position = UDim2.new(0, 12, 0, 7)
			t.BackgroundTransparency = 1
			t.Text = p.icon .. "  " .. p.name
			t.Font = Enum.Font.GothamBold
			t.TextSize = 13
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.TextTruncate = Enum.TextTruncate.AtEnd
			t.Parent = row
			UI.bind(t, "TextColor3", "text")
			local s = Instance.new("TextLabel")
			s.Size = UDim2.new(1, -128, 0, 16)
			s.Position = UDim2.new(0, 12, 0, 28)
			s.BackgroundTransparency = 1
			s.Text = #p.items .. " เมนู • " .. table.concat(p.items, ", ")
			s.Font = Enum.Font.GothamMedium
			s.TextSize = 10.5
			s.TextXAlignment = Enum.TextXAlignment.Left
			s.TextTruncate = Enum.TextTruncate.AtEnd
			s.Parent = row
			UI.bind(s, "TextColor3", "sub")
			for k, spec in ipairs({{"เปิด", -118, true}, {"ปิด", -62, false}}) do
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(0, 52, 0, 28)
				b.Position = UDim2.new(1, spec[2], 0.5, -14)
				b.BorderSizePixel = 0
				b.Text = spec[1]
				b.Font = Enum.Font.GothamBold
				b.TextSize = 12
				b.TextColor3 = Color3.fromRGB(255, 255, 255)
				b.BackgroundColor3 = (k == 1) and UI.accent() or Color3.fromRGB(90, 100, 125)
				b.AutoButtonColor = false
				b.ZIndex = 6
				b:SetAttribute("PPNoTheme", true)
				b.Parent = row
				UI.corner(b, "full")
				b.MouseButton1Click:Connect(function() UI.applyPreset(p, spec[3]) end)
			end
		end
	end
	UI.rebuildPresetList()
	addRefinedToolButton(presetSec, "จัดการชุดเมนู / บันทึกชุดใหม่", "🧩", Color3.fromRGB(160, 120, 255), function()
		UI.openPresetManager()
	end)

	-- ---------- v3.10 หมวด: กฎอัตโนมัติ ----------
	local rulesSec = UI.section(autoPage, "auto_rules", "⚡", "กฎอัตโนมัติ (ถ้า… แล้ว…)", function()
		local n = type(state.rules) == "table" and #state.rules or 0
		if n == 0 then return nil end
		return state.rulesOn and (tostring(n) .. " กฎ ON") or (tostring(n) .. " กฎ พัก")
	end)
	addToggleRow(rulesSec, "เปิดใช้กฎอัตโนมัติ", state.rulesOn, function(_, render)
		state.rulesOn = not state.rulesOn
		render(state.rulesOn)
		UI._rules.startAt = os.clock()
	end)
	local ruleSummary = addSectionLabel(rulesSec, "")
	function UI.rebuildRuleSummary()
		local n = type(state.rules) == "table" and #state.rules or 0
		if n == 0 then
			ruleSummary.Text = "ยังไม่มีกฎ"
		else
			local first = UI.ruleText(state.rules[1])
			ruleSummary.Text = string.format("%d กฎ • %s%s", n, first, n > 1 and " ..." or "")
		end
	end
	UI.rebuildRuleSummary()
	addRefinedToolButton(rulesSec, "ตั้งค่ากฎอัตโนมัติ (เพิ่ม / แก้ / ลบ)", "⚡", Color3.fromRGB(255, 175, 25), function()
		UI.openRulesManager()
	end)
	UI.hintLabel(rulesSec, "ตัวอย่าง: ถ้าแอดมินเข้า → ปิดหมด + ซ่อนเมนู • ถ้ารายได้ถึงเป้า → หยุด Route • ถ้าเลือดต่ำกว่า 30% → วาร์ปไปจุดปลอดภัย • แต่ละกฎทำงานครั้งเดียวต่อเหตุการณ์")

	-- ---------- v3.13 หมวด: Auto Farm Builder ----------
	if type(state.farmFlows) ~= "table" then state.farmFlows = {} end
	local farmSec = UI.section(autoPage, "auto_farm", "🏭", "Auto Farm Builder (สร้างลูปฟาร์มเอง)", function()
		local n = #state.farmFlows
		if state.farmOn then return "▶ กำลังรัน" end
		return n > 0 and (tostring(n) .. " ลูป") or nil
	end, true)
	addToggleRow(farmSec, UI.FARM_TOGGLE, false, function(_, render)
		if not state.farmOn then
			local flow = state.farmFlows[tonumber(state.farmSelected) or 1]
			if not flow then
				sendNotification("Auto Farm", "ยังไม่มีลูป • กด 'สร้างลูปใหม่' ก่อน", Color3.fromRGB(255, 160, 0))
				render(false)
				return
			end
			if not flow.steps or #flow.steps == 0 then
				sendNotification("Auto Farm", "ลูป \"" .. tostring(flow.name) .. "\" ยังไม่มีขั้นตอน • กด 'แก้' เพื่อเพิ่ม", Color3.fromRGB(255, 160, 0))
				render(false)
				return
			end
			state.farmOn = true
			render(true)
			UI.farmStart(flow)
			sendNotification("🏭 Auto Farm", "เริ่ม \"" .. tostring(flow.name) .. "\" • " .. #flow.steps .. " ขั้น", UI.accent())
		else
			state.farmOn = false
			render(false)
			UI.farmStop()
		end
		if UI.refreshSections then pcall(UI.refreshSections) end
	end)
	local farmStatus = Instance.new("TextLabel")
	farmStatus.Size = UDim2.new(1, 0, 0, 0)
	farmStatus.AutomaticSize = Enum.AutomaticSize.Y
	farmStatus.BackgroundTransparency = 1
	farmStatus.TextWrapped = true
	farmStatus.TextXAlignment = Enum.TextXAlignment.Left
	farmStatus.Font = Enum.Font.GothamMedium
	farmStatus.TextSize = 11
	farmStatus.LayoutOrder = getOrder()
	farmStatus.Parent = farmSec
	UI.bind(farmStatus, "TextColor3", "sub")
	task.spawn(function()
		while scriptAlive and farmStatus.Parent do
			if farmStatus.AbsoluteSize.Y > 0 then
				farmStatus.Text = UI.farmStatusText()
			end
			task.wait(0.4)
		end
	end)

	local farmHolder = Instance.new("Frame")
	farmHolder.Size = UDim2.new(1, 0, 0, 0)
	farmHolder.AutomaticSize = Enum.AutomaticSize.Y
	farmHolder.BackgroundTransparency = 1
	farmHolder.LayoutOrder = getOrder()
	farmHolder.Parent = farmSec
	do
		local l = Instance.new("UIListLayout")
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, 6)
		l.Parent = farmHolder
	end
	function UI.rebuildFarmList()
		UI.clearChildren(farmHolder)
		local sel = tonumber(state.farmSelected) or 1
		for i, f in ipairs(state.farmFlows) do
			local loops = math.floor(tonumber(f.loops) or 0)
			local function pick()
				if state.farmOn and i ~= sel then
					sendNotification("Auto Farm", "ปิด Auto Farm ก่อนเปลี่ยนลูป", Color3.fromRGB(255, 160, 0))
					return
				end
				state.farmSelected = i
				UI.rebuildFarmList()
			end
			UI.H.listRow(farmHolder, i, (i == sel and "● " or "○ ") .. tostring(f.name),
				#(f.steps or {}) .. " ขั้น • " .. (loops > 0 and (loops .. " รอบ") or "วนไม่จำกัด"), i == sel, {
				{"เลือก", UI.accent(), pick},
				{"แก้", Color3.fromRGB(90, 100, 125), function() UI.openFarmEditor(i) end},
				{"ลบ", Color3.fromRGB(235, 55, 80), function(b)
					if state.farmOn and i == sel then
						sendNotification("Auto Farm", "ปิด Auto Farm ก่อนลบลูปที่กำลังรัน", Color3.fromRGB(255, 160, 0))
						return
					end
					UI.H.confirmTap(b, "ลบ", function()
						table.remove(state.farmFlows, i)
						if sel > #state.farmFlows then state.farmSelected = math.max(#state.farmFlows, 1) end
						UI.rebuildFarmList()
					end)
				end}
			})
		end
		if #state.farmFlows == 0 then
			UI.hintLabel(farmHolder, "ยังไม่มีลูป • กดปุ่มด้านล่างเพื่อสร้าง")
		end
		if UI.rebuildAutoStart then pcall(UI.rebuildAutoStart) end
	end
	UI.rebuildFarmList()
	UI.buttonPair(farmSec, "+ สร้างลูปใหม่", "primary", function()
		UI.openFarmEditor(nil)
	end, "📍 สร้างจากจุดวาร์ป", "ghost", function()
		UI.farmFromWaypoints()
	end)
	UI.hintLabel(farmSec, "ต่อบล็อกแบบไม่ต้องเขียนโค้ด เช่น ไปจุดวาร์ป 'ต้นไม้' → ถือขวาน → ใช้ 10 ครั้ง → ถ้ามีไม้ ≥ 50 ข้ามไปขั้นขาย → วนใหม่ • ตายระหว่างฟาร์มจะรอเกิดแล้วทำต่อ • ใช้ 🗂 Explorer ในแท็บ Tools หาชื่อวัตถุ/ปุ่มได้")
	-- ---------- v3.14: อัดฟาร์ม ----------
	addSectionLabel(farmSec, "🎬 อัดฟาร์ม: กดเริ่ม เล่นเองตามปกติ แล้วกดหยุด จะได้ลูปใหม่")
	addToggleRow(farmSec, UI.FARM_REC_TOGGLE, false, function(_, render)
		if not state.farmRecording then
			if state.farmOn then
				sendNotification("อัดฟาร์ม", "ปิด Auto Farm ก่อนเริ่มอัด", Color3.fromRGB(255, 160, 0))
				render(false)
				return
			end
			state.farmRecording = true
			render(true)
			UI.startFarmRecord()
			sendNotification("🔴 เริ่มอัดฟาร์ม", "เดินไปกดปุ่ม (E) / คลิกวัตถุ / ถือและใช้เครื่องมือ ตามปกติ", Color3.fromRGB(255, 80, 80))
		else
			state.farmRecording = false
			render(false)
			UI.stopFarmRecord()
		end
		if UI.refreshSections then pcall(UI.refreshSections) end
	end)
	local recModeLbl = addSectionLabel(farmSec, "ตอนเล่นซ้ำ ให้ไปแต่ละจุดแบบ: " .. tostring(state.farmRecMode or "เดิน"))
	addPresetChips(farmSec, {"เดิน", "วาร์ป"}, function(v)
		state.farmRecMode = v
		recModeLbl.Text = "ตอนเล่นซ้ำ ให้ไปแต่ละจุดแบบ: " .. v
	end)
	task.spawn(function()
		while scriptAlive and recModeLbl.Parent do
			if state.farmRecording then
				recModeLbl.Text = string.format("🔴 กำลังอัด... จดแล้ว %d ขั้น", UI.frecCount())
			elseif string.sub(recModeLbl.Text, 1, 4) == "🔴" then
				recModeLbl.Text = "ตอนเล่นซ้ำ ให้ไปแต่ละจุดแบบ: " .. tostring(state.farmRecMode or "เดิน")
			end
			task.wait(0.5)
		end
	end)

	-- ---------- v3.14 หมวด: Pathfinding ----------
	local pathSec = UI.section(autoPage, "auto_path", "🧭", "เดินอ้อมสิ่งกีดขวาง (Pathfinding)", function()
		if UI._path and UI._path.walking then return "กำลังเดิน" end
		return state.pathfind ~= false and "ON" or nil
	end)
	addToggleRow(pathSec, "ใช้ Pathfinding ตอนเดิน (Farm / Route / แตะเดิน)", state.pathfind ~= false, function(_, render)
		state.pathfind = not (state.pathfind ~= false)
		render(state.pathfind)
	end)
	addToggleRow(pathSec, "แสดงเส้นทางบนพื้น", state.pathShow ~= false, function(_, render)
		state.pathShow = not (state.pathShow ~= false)
		render(state.pathShow)
		if not state.pathShow then UI.clearPathDots() end
	end)
	addToggleRow(pathSec, UI.TAP_WALK_TOGGLE, false, function(_, render)
		state.tapWalk = not state.tapWalk
		render(state.tapWalk)
		UI.applyTapWalk(state.tapWalk)
		if state.tapWalk then
			sendNotification("แตะเพื่อเดิน", UserInputService.TouchEnabled and "แตะพื้นจุดที่อยากไป ตัวละครจะหาทางเดินไปเอง" or "คลิกพื้นจุดที่อยากไป ตัวละครจะหาทางเดินไปเอง", UI.accent())
		end
	end)
	do
		local names, idxs = {}, {}
		local wpLbl = addSectionLabel(pathSec, "เดินไปจุดวาร์ป (หาทางเอง):")
		local chipHolder = Instance.new("Frame")
		chipHolder.Size = UDim2.new(1, 0, 0, 0)
		chipHolder.AutomaticSize = Enum.AutomaticSize.Y
		chipHolder.BackgroundTransparency = 1
		chipHolder.LayoutOrder = getOrder()
		chipHolder.Parent = pathSec
		local l = Instance.new("UIListLayout")
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, 5)
		l.Parent = chipHolder
		local function rebuild()
			UI.clearChildren(chipHolder)
			names, idxs = {}, {}
			local keys = {}
			for i, cf in pairs(state.savedPositions) do
				if typeof(cf) == "CFrame" then table.insert(keys, i) end
			end
			table.sort(keys)
			for _, i in ipairs(keys) do
				table.insert(names, tostring(state.savedNames[i] or ("Spot " .. i)))
				table.insert(idxs, i)
			end
			if #names == 0 then UI.hintLabel(chipHolder, "ยังไม่มีจุดวาร์ปที่บันทึกไว้") end
			for k = 1, math.min(#names, 12), 3 do
				local chunk = {}
				for j = k, math.min(k + 2, #names) do table.insert(chunk, names[j]) end
				addPresetChips(chipHolder, chunk, function(v)
					for j, nm in ipairs(names) do
						if nm == v then
							local cf = state.savedPositions[idxs[j]]
							if typeof(cf) == "CFrame" then
								wpLbl.Text = "กำลังเดินไป: " .. v
								task.spawn(function()
									local ok = UI.pathWalkTo(cf.Position, nil, {maxT = 40})
									wpLbl.Text = ok and ("ถึงแล้ว: " .. v) or "เดินไปจุดวาร์ป (หาทางเอง):"
								end)
							end
						end
					end
				end)
			end
		end
		UI.rebuildPathWpChips = rebuild
		rebuild()
	end
	UI.buttonPair(pathSec, "⟳ อัปเดตรายการจุด", "ghost", function()
		if UI.rebuildPathWpChips then UI.rebuildPathWpChips() end
	end, "⏹ หยุดเดิน", "danger", function()
		UI.stopPathWalk()
	end)
	UI.hintLabel(pathSec, "ใช้ระบบหาเส้นทางของ Roblox เดินอ้อมกำแพง ขึ้นบันได กระโดดข้ามสิ่งกีดขวาง • จุดเหลือง = จุดที่ต้องกระโดด • ถ้าหาทางไม่ได้จะเดินตรง และ Auto Farm จะวาร์ปแทนเมื่อเดินไม่ถึง")

	-- ---------- v3.14 หมวด: โปรไฟล์เกม ----------
	local profSec = UI.section(autoPage, "auto_profile", "🎮", "โปรไฟล์เกม (เริ่มอัตโนมัติ + คลังเกม)", function()
		return state.autoStartOn and "AUTO" or nil
	end)
	local placeLbl = addSectionLabel(profSec, "เกมนี้: PlaceId " .. tostring(game.PlaceId))
	task.spawn(function()
		for _ = 1, 20 do
			if (state.placeName or "") ~= "" then break end
			task.wait(1)
		end
		if placeLbl.Parent then
			placeLbl.Text = "เกมนี้: " .. (((state.placeName or "") ~= "") and state.placeName or ("PlaceId " .. game.PlaceId)) .. " • ค่าทั้งหมดบันทึกแยกเกมนี้อยู่แล้ว"
		end
	end)
	addToggleRow(profSec, "เริ่มอัตโนมัติเมื่อเข้าเกมนี้", state.autoStartOn, function(_, render)
		state.autoStartOn = not state.autoStartOn
		render(state.autoStartOn)
	end)
	UI.inputRow(profSec, "รอก่อนเริ่ม (วินาที)", state.autoStartDelay, function(v)
		state.autoStartDelay = math.clamp(math.floor(v), 1, 120)
	end)
	local asPresetLbl = addSectionLabel(profSec, "")
	local asFarmLbl = addSectionLabel(profSec, "")
	local asHolder = Instance.new("Frame")
	asHolder.Size = UDim2.new(1, 0, 0, 0)
	asHolder.AutomaticSize = Enum.AutomaticSize.Y
	asHolder.BackgroundTransparency = 1
	asHolder.LayoutOrder = getOrder()
	asHolder.Parent = profSec
	do
		local l = Instance.new("UIListLayout")
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, 5)
		l.Parent = asHolder
	end
	function UI.rebuildAutoStart()
		if not asHolder.Parent then return end
		UI.clearChildren(asHolder)
		asPresetLbl.Text = "ชุดเมนูที่จะเปิด: " .. ((state.autoStartPreset or "") ~= "" and state.autoStartPreset or "ไม่เปิด")
		asFarmLbl.Text = "ลูปฟาร์มที่จะรัน: " .. ((state.autoStartFarm or "") ~= "" and state.autoStartFarm or "ไม่รัน")
		addSectionLabel(asHolder, "เลือกชุดเมนู:")
		local pn = {"ไม่เปิด"}
		for _, p in ipairs(UI.allPresets and UI.allPresets() or {}) do table.insert(pn, p.name) end
		for k = 1, math.min(#pn, 9), 3 do
			local chunk = {}
			for j = k, math.min(k + 2, #pn) do table.insert(chunk, pn[j]) end
			addPresetChips(asHolder, chunk, function(v)
				state.autoStartPreset = (v == "ไม่เปิด") and "" or v
				UI.rebuildAutoStart()
			end)
		end
		addSectionLabel(asHolder, "เลือกลูปฟาร์ม:")
		local fn = {"ไม่รัน"}
		for _, f in ipairs(type(state.farmFlows) == "table" and state.farmFlows or {}) do table.insert(fn, tostring(f.name)) end
		for k = 1, math.min(#fn, 9), 3 do
			local chunk = {}
			for j = k, math.min(k + 2, #fn) do table.insert(chunk, fn[j]) end
			addPresetChips(asHolder, chunk, function(v)
				state.autoStartFarm = (v == "ไม่รัน") and "" or v
				UI.rebuildAutoStart()
			end)
		end
	end
	UI.rebuildAutoStart()
	addRefinedToolButton(profSec, "คลังเกม (นำเข้าจากเกมอื่น)", "📚", Color3.fromRGB(0, 200, 220), function()
		UI.openGameLibrary()
	end)
	UI.hintLabel(profSec, "เปิด 'เริ่มอัตโนมัติ' + 'รันสคริปต์ซ้ำหลังย้ายเซิร์ฟ' (แท็บ Server) = ย้ายเซิร์ฟแล้วเปิดเมนู/ฟาร์มต่อเองทันที • คลังเกม: ดึงลูปฟาร์ม จุดวาร์ป ชุดเมนู กฎ จากเกมอื่นที่เคยเล่นมาใช้ เหมาะกับเกมที่มีหลายแมพ")

	-- ---------- v3.15 หมวด: ฟาร์มอัจฉริยะ ----------
	local discSec = UI.section(autoPage, "auto_discover", "🧠", "ฟาร์มอัจฉริยะ (หาวิธีทำเงินให้เอง)", function()
		return (UI._disc and UI._disc.testing) and "ทดสอบอยู่" or nil
	end)
	addRefinedToolButton(discSec, "เปิดฟาร์มอัจฉริยะ (สแกน • ทดสอบ • สร้างลูป)", "🧠", Color3.fromRGB(160, 120, 255), function()
		UI.openDiscover()
	end)
	UI.hintLabel(discSec, "1) สแกน: หาปุ่มโต้ตอบ วัตถุคลิกได้ และของบนพื้นทั้งแมพ จัดกลุ่มตามชื่อ  2) ทดสอบ: วาร์ปไปลองกดทีละอย่าง แล้ววัดว่าเงินขึ้นเท่าไร  3) สร้างลูป Auto Farm จาก 3 อย่างที่ทำเงินต่อวินาทีดีที่สุด")

	-- ---------- v3.16 หมวด: GUI Clicker ----------
	local guiSec = UI.section(autoPage, "auto_guiclick", "🖲", "GUI Clicker (กดปุ่มบนจอเกม)", function()
		return state.guiAutoOn and "ON" or nil
	end)
	UI.filterRow(guiSec, "ข้อความบนปุ่ม (คั่นด้วย ,)", state.guiAutoFilter, "เช่น Claim, Skip, รับรางวัล", function(v)
		state.guiAutoFilter = v
	end)
	addInputToggleRow(guiSec, "GUI Clicker อัตโนมัติ (กดทุก ? วิ)", state.guiAutoEvery, false, function(_, render)
		if not state.guiAutoOn and (state.guiAutoFilter or "") == "" then
			sendNotification("GUI Clicker", "ใส่ข้อความบนปุ่มก่อน", Color3.fromRGB(255, 160, 0))
			render(false)
			return
		end
		state.guiAutoOn = not state.guiAutoOn
		render(state.guiAutoOn)
	end, function(v) state.guiAutoEvery = math.clamp(v, 0.3, 600) end)
	UI.buttonPair(guiSec, "🔍 ดูปุ่มบนจอตอนนี้", "primary", function() UI.openGuiList() end,
		"กดครั้งเดียว", "ghost", function()
			if (state.guiAutoFilter or "") == "" then
				sendNotification("GUI Clicker", "ใส่ข้อความบนปุ่มก่อน", Color3.fromRGB(255, 160, 0))
				return
			end
			task.spawn(function()
				local ok, txt = UI.guiClickText(state.guiAutoFilter, 1)
				sendNotification("GUI Clicker", ok and ("กดแล้ว: " .. tostring(txt)) or "ไม่เจอปุ่มที่ตรงบนจอ", ok and UI.accent() or Color3.fromRGB(255, 160, 0))
			end)
		end)
	UI.hintLabel(guiSec, "ใช้ข้ามบทสนทนา รับรางวัล กดขายทั้งหมด ฯลฯ • กด 'ดูปุ่มบนจอ' เพื่อดูชื่อปุ่มทั้งหมดแล้วแตะ + เพิ่มได้เลย • ใน Auto Farm มีขั้น '🖲 กดปุ่มบนจอ' ด้วย")

	-- ---------- v3.16 หมวด: Loot Sniper ----------
	local snipeSec = UI.section(autoPage, "auto_sniper", "🎯", "Loot Sniper (ดักของเกิดใหม่)", function()
		if not state.sniperOn then return nil end
		return (UI._snipe.found or 0) .. " เจอ"
	end)
	UI.filterRow(snipeSec, "ชื่อของที่จะดัก (คั่นด้วย ,)", state.sniperFilter, "เช่น Chest, Rare, Boss", function(v)
		state.sniperFilter = v
	end)
	addToggleRow(snipeSec, UI.SNIPER_TOGGLE, false, function(_, render)
		if not state.sniperOn and (state.sniperFilter or "") == "" then
			sendNotification("Loot Sniper", "ใส่ชื่อของที่จะดักก่อน", Color3.fromRGB(255, 160, 0))
			render(false)
			return
		end
		state.sniperOn = not state.sniperOn
		render(state.sniperOn)
		UI.applySniper(state.sniperOn)
	end)
	local snActLbl = addSectionLabel(snipeSec, "เจอแล้วให้: " .. tostring(state.sniperAction))
	addPresetChips(snipeSec, {"แจ้งเตือน", "วาร์ปไปเก็บ", "เดินไปเก็บ"}, function(v)
		state.sniperAction = v
		snActLbl.Text = "เจอแล้วให้: " .. v
	end)
	addToggleRow(snipeSec, "Sniper: เก็บแล้วกลับที่เดิม", state.sniperReturn ~= false, function(_, render)
		state.sniperReturn = not (state.sniperReturn ~= false)
		render(state.sniperReturn)
	end)
	addToggleRow(snipeSec, "Sniper: ส่งเข้า Discord ด้วย", state.sniperDiscord ~= false, function(_, render)
		state.sniperDiscord = not (state.sniperDiscord ~= false)
		render(state.sniperDiscord)
	end)
	addToggleRow(snipeSec, "Sniper: ชี้เข็มทิศไปของที่เจอ", state.sniperNav == true, function(_, render)
		state.sniperNav = not state.sniperNav
		render(state.sniperNav)
	end)
	UI.buttonPair(snipeSec, "🔍 หาที่มีอยู่ตอนนี้", "ghost", function() UI.sniperScanNow() end,
		"📊 สถิติของเกิด", "ghost", function() UI.openSniperLog() end)
	UI.hintLabel(snipeSec, "ดักเฉพาะของที่ 'เกิดใหม่' หลังเปิดสวิตช์ (กด 'หาที่มีอยู่ตอนนี้' เพื่อเก็บของที่อยู่ก่อนแล้ว) • ไปเก็บทีละชิ้นตามคิว Auto Farm จะหยุดรอระหว่างนั้น • สถิติบอกว่าแต่ละอย่างเกิดถี่แค่ไหนและเกิดตรงไหนบ่อย")

	-- ---------- v3.16 หมวด: Auto Shop ----------
	local shopSec = UI.section(autoPage, "auto_shop", "🛒", "Auto Shop (ซื้อ/ขายตามกฎ)", function()
		local n = type(state.shopRules) == "table" and #state.shopRules or 0
		if n == 0 then return nil end
		return state.shopOn and (n .. " กฎ ON") or (n .. " กฎ")
	end)
	addToggleRow(shopSec, UI.SHOP_TOGGLE, false, function(_, render)
		if not state.shopOn and (type(state.shopRules) ~= "table" or #state.shopRules == 0) then
			sendNotification("Auto Shop", "ยังไม่มีกฎ • กด '+ เพิ่มกฎร้านค้า' ก่อน", Color3.fromRGB(255, 160, 0))
			render(false)
			return
		end
		state.shopOn = not state.shopOn
		render(state.shopOn)
	end)
	local shopHolder = Instance.new("Frame")
	shopHolder.Size = UDim2.new(1, 0, 0, 0)
	shopHolder.AutomaticSize = Enum.AutomaticSize.Y
	shopHolder.BackgroundTransparency = 1
	shopHolder.LayoutOrder = getOrder()
	shopHolder.Parent = shopSec
	do
		local l = Instance.new("UIListLayout")
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, 6)
		l.Parent = shopHolder
	end
	function UI.rebuildShopList()
		UI.clearChildren(shopHolder)
		if type(state.shopRules) ~= "table" then state.shopRules = {} end
		for i, r in ipairs(state.shopRules) do
			UI.H.listRow(shopHolder, i, "🛒 " .. tostring(r.name),
				string.format("%s %s → %s%s", tostring(r.cond), tostring(r.val), r.wpName and (r.wpName .. " → ") or "",
					((r.prompt or "") ~= "" and ("E:" .. r.prompt .. " ") or "") .. (r.buttons or "")), false, {
				{"ลอง", UI.accent(), function()
					if not UI._shop.busy then task.spawn(function() pcall(UI.shopRun, r) end) end
				end},
				{"แก้", Color3.fromRGB(90, 100, 125), function() UI.openShopEditor(i) end},
				{"ลบ", Color3.fromRGB(235, 55, 80), function(b)
					UI.H.confirmTap(b, "ลบ", function()
						table.remove(state.shopRules, i)
						UI._shop.last = {}
						UI.rebuildShopList()
					end)
				end}
			})
		end
		if #state.shopRules == 0 then UI.hintLabel(shopHolder, "ยังไม่มีกฎ") end
	end
	UI.rebuildShopList()
	UI.button(shopSec, "+  เพิ่มกฎร้านค้า", "primary", function() UI.openShopEditor(nil) end)
	UI.hintLabel(shopSec, "แต่ละกฎ: เมื่อ (เงินถึง / ของในกระเป๋าถึง / ครบเวลา) → ไปจุดวาร์ป → กด E ที่ร้าน → กดปุ่มบนจอตามลำดับ → กลับที่เดิม • ปุ่ม 'ลอง' ทดสอบได้ทันที")

	-- ---------- v3.17 หมวด: แผนงานอัตโนมัติ ----------
	if type(state.plans) ~= "table" then state.plans = {} end
	local planSec = UI.section(autoPage, "auto_plan", "📅", "แผนงานอัตโนมัติ (Scheduler)", function()
		if state.planOn then return "▶ รันอยู่" end
		local n = #state.plans
		return n > 0 and (n .. " แผน") or nil
	end)
	addToggleRow(planSec, UI.PLAN_TOGGLE, false, function(_, render)
		if not state.planOn then
			local plan = state.plans[tonumber(state.planSel) or 1]
			if not plan or #(plan.blocks or {}) == 0 then
				sendNotification("แผนงาน", "ยังไม่มีแผน หรือแผนยังไม่มีขั้นตอน", Color3.fromRGB(255, 160, 0))
				render(false)
				return
			end
			state.planOn = true
			state.planActive = true
			render(true)
			local idx = UI._plan.resumeIdx
			UI._plan.resumeIdx = nil
			UI.planStart(idx)
			if not idx then sendNotification("📅 แผนงาน", "เริ่ม \"" .. tostring(plan.name) .. "\"", UI.accent()) end
		else
			state.planOn = false
			state.planActive = false
			render(false)
			UI.planStop()
		end
	end)
	local planStatus = Instance.new("TextLabel")
	planStatus.Size = UDim2.new(1, 0, 0, 0)
	planStatus.AutomaticSize = Enum.AutomaticSize.Y
	planStatus.BackgroundTransparency = 1
	planStatus.TextWrapped = true
	planStatus.TextXAlignment = Enum.TextXAlignment.Left
	planStatus.Font = Enum.Font.GothamMedium
	planStatus.TextSize = 11
	planStatus.LayoutOrder = getOrder()
	planStatus.Parent = planSec
	UI.bind(planStatus, "TextColor3", "sub")
	task.spawn(function()
		while scriptAlive and planStatus.Parent do
			if planStatus.AbsoluteSize.Y > 0 then planStatus.Text = UI.planStatusText() end
			task.wait(0.5)
		end
	end)
	local planHolder = Instance.new("Frame")
	planHolder.Size = UDim2.new(1, 0, 0, 0)
	planHolder.AutomaticSize = Enum.AutomaticSize.Y
	planHolder.BackgroundTransparency = 1
	planHolder.LayoutOrder = getOrder()
	planHolder.Parent = planSec
	do
		local l = Instance.new("UIListLayout")
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, 6)
		l.Parent = planHolder
	end
	function UI.rebuildPlanList()
		UI.clearChildren(planHolder)
		local sel = tonumber(state.planSel) or 1
		for i, p in ipairs(state.plans) do
			UI.H.listRow(planHolder, i, (i == sel and "● " or "○ ") .. tostring(p.name),
				#(p.blocks or {}) .. " ขั้น • " .. ((p.loop ~= false) and "วนไม่จำกัด" or "ทำรอบเดียว"), i == sel, {
				{"เลือก", UI.accent(), function()
					if state.planOn then
						sendNotification("แผนงาน", "ปิดแผนงานก่อนเปลี่ยนแผน", Color3.fromRGB(255, 160, 0))
						return
					end
					state.planSel = i
					UI.rebuildPlanList()
				end},
				{"แก้", Color3.fromRGB(90, 100, 125), function() UI.openPlanEditor(i) end},
				{"ลบ", Color3.fromRGB(235, 55, 80), function(b)
					if state.planOn and i == sel then
						sendNotification("แผนงาน", "ปิดแผนงานก่อนลบแผนที่กำลังรัน", Color3.fromRGB(255, 160, 0))
						return
					end
					UI.H.confirmTap(b, "ลบ", function()
						table.remove(state.plans, i)
						if sel > #state.plans then state.planSel = math.max(#state.plans, 1) end
						UI.rebuildPlanList()
					end)
				end}
			})
		end
		if #state.plans == 0 then UI.hintLabel(planHolder, "ยังไม่มีแผน") end
	end
	UI.rebuildPlanList()
	UI.button(planSec, "+  สร้างแผนใหม่", "primary", function() UI.openPlanEditor(nil) end)
	addToggleRow(planSec, "แผนงาน: ทำเฉพาะช่วงเวลา", state.planWinOn, function(_, render)
		state.planWinOn = not state.planWinOn
		render(state.planWinOn)
	end)
	UI.filterRow(planSec, "เริ่มเวลา (HH:MM)", state.planWinStart, "02:00", function(v) state.planWinStart = v end)
	UI.filterRow(planSec, "ถึงเวลา (HH:MM)", state.planWinEnd, "06:00", function(v) state.planWinEnd = v end)
	addToggleRow(planSec, "แผนงาน: หมดเวลาแล้วออกเกม", state.planWinExit, function(_, render)
		state.planWinExit = not state.planWinExit
		render(state.planWinExit)
	end)
	UI.hintLabel(planSec, "ต่อทุกระบบเป็นสายเดียว: ฟาร์ม X นาที → ทำกฎร้านค้า → ส่งรายงาน → ย้ายเซิร์ฟ → วนใหม่ • ช่วงเวลาใช้เวลาเครื่องคุณ ข้ามเที่ยงคืนได้ (เช่น 23:00-05:00) • ขั้น 'ย้ายเซิร์ฟ' ต้องเปิด 'รันสคริปต์ซ้ำหลังย้ายเซิร์ฟ' แผนจะทำต่อจากขั้นถัดไปในเซิร์ฟใหม่")

	-- ---------- v3.17 หมวด: จัดการกระเป๋า ----------
	local invSec = UI.section(autoPage, "auto_inventory", "🎒", "จัดการกระเป๋า", function()
		return state.invAutoEquip and "ถือออโต้" or nil
	end)
	addRefinedToolButton(invSec, "เปิดกระเป๋า (ดูของ • ถือ • จัดลำดับ)", "🎒", Color3.fromRGB(255, 175, 25), function()
		UI.openInventory()
	end)
	UI.filterRow(invSec, "ลำดับของที่อยากถือ (ดีสุดก่อน)", state.invPriority, "เช่น Diamond Pickaxe, Iron Pickaxe", function(v)
		state.invPriority = v
	end)
	addToggleRow(invSec, UI.INV_TOGGLE, state.invAutoEquip, function(_, render)
		state.invAutoEquip = not state.invAutoEquip
		render(state.invAutoEquip)
	end)
	UI.filterRow(invSec, "เตือนเมื่อของในกระเป๋าถึง (0 = ปิด)", tostring(tonumber(state.invWarnAt) or 0), "เช่น 20", function(v)
		state.invWarnAt = math.max(0, math.floor(tonumber(v) or 0))
	end)
	UI.hintLabel(invSec, "ถือของดีสุด: ถ้ามีของที่อยู่อันดับสูงกว่าชิ้นที่ถือ จะสลับให้เอง (หยุดทำงานระหว่าง Auto Farm เพราะลูปฟาร์มเลือกเครื่องมือเอง) • เตือนกระเป๋าเต็มส่งเข้า Discord ได้ • หน้าต่างกระเป๋าบอกของที่ได้มาในรอบนี้ด้วย")
end

-- =========================================================================
-- ================== [TAB] EARN 💰 (v3.4 NEW: ตัวนับรายได้รายชั่วโมง) =======
--  อ่านค่าจาก leaderstats (หรือค่าตัวเลขในตัวผู้เล่น ถ้าเกมไม่มี leaderstats)
--  แสดงได้เท่าไร • เฉลี่ยต่อชั่วโมง • อัตรา 5 นาทีล่าสุด • เป้าหมาย + เวลาที่จะถึง
-- =========================================================================
do -- EARN TAB
local earnPage = registerTab("earn", "Earn", "💰", false)
UI.sectionControls(earnPage)

local E = {base = {}, samples = {}, start = os.clock(), sources = nil, sig = "", cards = {}, goalHit = false}
UI.earn = E

local SKIP_CHILD = {PlayerGui = true, Backpack = true, PlayerScripts = true, StarterGear = true}
local function statSources()
	local list = {}
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		for _, v in ipairs(ls:GetChildren()) do
			if (v:IsA("IntValue") or v:IsA("NumberValue") or v:IsA("StringValue")) and parseStatNumber(v.Value) then
				table.insert(list, {name = v.Name, obj = v})
			end
		end
	end
	if #list == 0 then
		-- ไม่มี leaderstats: หาค่าตัวเลขที่เกมเก็บไว้ในตัวผู้เล่น (เช่น Data/Money)
		for _, child in ipairs(player:GetChildren()) do
			if not SKIP_CHILD[child.Name] and child ~= ls then
				for _, v in ipairs(child:GetDescendants()) do
					if #list >= 8 then break end
					if v:IsA("IntValue") or v:IsA("NumberValue") then
						table.insert(list, {name = child.Name .. "/" .. v.Name, obj = v})
					end
				end
			end
			if #list >= 8 then break end
		end
	end
	return list
end

local function readVal(src)
	if not src.obj or not src.obj.Parent then return nil end
	return parseStatNumber(src.obj.Value)
end

local function fmtTime(sec)
	sec = math.max(0, math.floor(sec))
	local h = math.floor(sec / 3600)
	local m = math.floor((sec % 3600) / 60)
	local s = sec % 60
	if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
	return string.format("%02d:%02d", m, s)
end

local function signed(n)
	if not n then return "—" end
	return (n >= 0 and "+" or "-") .. formatStatDiff(math.abs(n))
end

function E.reset()
	E.base, E.samples, E.start, E.goalHit = {}, {}, os.clock(), false
	E.sessionId, E.bars, E.barSrc = os.time(), {}, nil -- v3.8: เริ่มรอบใหม่ในประวัติ/กราฟ
	for _, src in ipairs(E.sources or {}) do E.base[src.name] = readVal(src) end
end

-- คืนค่า: ค่าปัจจุบัน, ได้มาแล้ว, เฉลี่ย/ชม., อัตรา 5 นาทีล่าสุด/ชม.
function E.rates(src)
	local cur = readVal(src)
	if not cur then return nil end
	if E.base[src.name] == nil then E.base[src.name] = cur end
	local gain = cur - E.base[src.name]
	local now = os.clock()
	local el = now - E.start
	local perH = (el >= 30) and (gain / el * 3600) or nil
	local recent = nil
	for _, s in ipairs(E.samples) do
		if now - s.t <= 300 then
			local old = s.v[src.name]
			if old and now - s.t >= 30 then recent = (cur - old) / (now - s.t) * 3600 end
			break
		end
	end
	return cur, gain, perH, recent
end

function E.mainSource()
	for _, src in ipairs(E.sources or {}) do
		if src.name == state.earnStat then return src end
	end
	return (E.sources or {})[1]
end

-- ---------- หมวด: สรุปรายได้ ----------
local liveSec = UI.section(earnPage, "earn_live", "📈", "สรุปรายได้ (Live)", function()
	local src = E.mainSource()
	if not src then return nil end
	local _, _, perH, recent = E.rates(src)
	local r = recent or perH
	return r and (formatStatDiff(r) .. "/ชม.") or nil
end, true)
local sessionLbl = addSectionLabel(liveSec, "⏱ เริ่มนับ 00:00")
local cardHolder = Instance.new("Frame")
cardHolder.Size = UDim2.new(1, 0, 0, 0)
cardHolder.AutomaticSize = Enum.AutomaticSize.Y
cardHolder.BackgroundTransparency = 1
cardHolder.LayoutOrder = getOrder()
cardHolder.Parent = liveSec
do
	local l = Instance.new("UIListLayout")
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, 6)
	l.Parent = cardHolder
end
UI.button(liveSec, "↺  รีเซ็ตตัวนับ (เริ่มนับใหม่)", "ghost", function()
	E.reset()
	sendNotification("Earn", "เริ่มนับรายได้ใหม่แล้ว", Color3.fromRGB(255, 200, 40))
end)

-- ---------- หมวด: เป้าหมาย ----------
local goalSec = UI.section(earnPage, "earn_goal", "🎯", "เป้าหมาย", function()
	if (tonumber(state.earnGoal) or 0) <= 0 then return nil end
	return E.goalHit and "ถึงแล้ว" or "ตั้งไว้"
end)
local statChipHolder = Instance.new("Frame")
statChipHolder.Size = UDim2.new(1, 0, 0, 0)
statChipHolder.AutomaticSize = Enum.AutomaticSize.Y
statChipHolder.BackgroundTransparency = 1
statChipHolder.LayoutOrder = getOrder()
statChipHolder.Parent = goalSec
do
	local l = Instance.new("UIListLayout")
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, 5)
	l.Parent = statChipHolder
end
local goalStatLbl = addSectionLabel(goalSec, "ค่าที่ใช้นับเป้า: —")
UI.inputRow(goalSec, "เป้าหมาย (จำนวน)", (tonumber(state.earnGoal) or 0) > 0 and state.earnGoal or 0, function(v)
	state.earnGoal = v
	E.goalHit = false
end)
local etaLbl = addSectionLabel(goalSec, "ใส่เป้าหมายเพื่อดูเวลาที่จะถึง")
addToggleRow(goalSec, "แจ้งเตือนเมื่อถึงเป้าหมาย", state.earnGoalNotify, function(_, render)
	state.earnGoalNotify = not state.earnGoalNotify
	render(state.earnGoalNotify)
end)

-- ---------- หมวด: HUD ลอยบนจอ ----------
local hudSec = UI.section(earnPage, "earn_hud", "🖥", "HUD ลอยบนจอ", function()
	return state.earnHud and 1 or 0
end)

function E.setHud(on)
	if E.hudGui then pcall(function() E.hudGui:Destroy() end); E.hudGui = nil; E.hudLbl = nil end
	if not on then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = "Phumipad_IncomeHUD"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 15
	safeParentGui(gui)
	local fr = Instance.new("Frame")
	fr.Size = UDim2.new(0, 230, 0, 0)
	fr.AutomaticSize = Enum.AutomaticSize.Y
	fr.Position = UDim2.new(1, -250, 0, 70)
	fr.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	fr.BackgroundTransparency = 0.15
	fr.BorderSizePixel = 0
	fr.Active = true
	fr.Parent = gui
	Instance.new("UICorner", fr).CornerRadius = UDim.new(0, 10)
	local st = Instance.new("UIStroke")
	st.Color = UI.accent()
	st.Transparency = 0.3
	st.Parent = fr
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = fr
	local lb = Instance.new("TextLabel")
	lb.Size = UDim2.new(1, 0, 0, 0)
	lb.AutomaticSize = Enum.AutomaticSize.Y
	lb.BackgroundTransparency = 1
	lb.Text = "💰 กำลังโหลด..."
	lb.TextColor3 = Color3.fromRGB(235, 245, 255)
	lb.Font = Enum.Font.GothamBold
	lb.TextSize = 12
	lb.TextWrapped = true
	lb.TextXAlignment = Enum.TextXAlignment.Left
	lb.Parent = fr
	makeDraggable(fr, fr)
	E.hudGui, E.hudLbl = gui, lb
end

addToggleRow(hudSec, "Income HUD (ลอยบนจอ)", state.earnHud, function(_, render)
	state.earnHud = not state.earnHud
	render(state.earnHud)
	E.setHud(state.earnHud)
end)
UI.hintLabel(hudSec, "ลากกล่อง HUD ไปวางตรงไหนก็ได้ แสดง 2 ค่าแรก พร้อมรายได้ต่อชั่วโมง")

-- ---------- สร้าง/อัปเดตการ์ด ----------
local function rebuildCards()
	UI.clearChildren(cardHolder)
	E.cards = {}
	if #E.sources == 0 then
		UI.hintLabel(cardHolder, "ไม่พบค่าตัวเลขของเกมนี้ (ไม่มี leaderstats)  •  ระบบจะลองหาใหม่ทุก 10 วินาที")
		return
	end
	for i, src in ipairs(E.sources) do
		if i > 6 then break end
		local card = UI.card(cardHolder, 58)
		card:SetAttribute("PPNoCompact", true)
		local nm = Instance.new("TextLabel")
		nm.Size = UDim2.new(0.5, -12, 0, 22)
		nm.Position = UDim2.new(0, 12, 0, 6)
		nm.BackgroundTransparency = 1
		nm.Text = src.name
		nm.Font = Enum.Font.GothamBold
		nm.TextSize = 12.5
		nm.TextXAlignment = Enum.TextXAlignment.Left
		nm.TextTruncate = Enum.TextTruncate.AtEnd
		nm.Parent = card
		UI.bind(nm, "TextColor3", "accent")
		local val = Instance.new("TextLabel")
		val.Size = UDim2.new(0.5, -12, 0, 22)
		val.Position = UDim2.new(0.5, 0, 0, 6)
		val.BackgroundTransparency = 1
		val.Text = "—"
		val.Font = Enum.Font.GothamBlack
		val.TextSize = 15
		val.TextXAlignment = Enum.TextXAlignment.Right
		val.Parent = card
		UI.bind(val, "TextColor3", "text")
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, -24, 0, 18)
		sub.Position = UDim2.new(0, 12, 0, 32)
		sub.BackgroundTransparency = 1
		sub.Text = ""
		sub.Font = Enum.Font.GothamMedium
		sub.TextSize = 11
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.TextTruncate = Enum.TextTruncate.AtEnd
		sub.Parent = card
		UI.bind(sub, "TextColor3", "sub")
		E.cards[src.name] = {val = val, sub = sub}
	end
end

local function rebuildChips()
	UI.clearChildren(statChipHolder)
	local names = {}
	for i, src in ipairs(E.sources) do
		if i > 4 then break end
		table.insert(names, src.name)
	end
	if #names > 1 then
		addPresetChips(statChipHolder, names, function(v)
			state.earnStat = v
			E.goalHit = false
		end)
	end
end

function E.update()
	local now = os.clock()
	sessionLbl.Text = "⏱ เริ่มนับมาแล้ว " .. fmtTime(now - E.start)
	local hudLines = {}
	for i, src in ipairs(E.sources) do
		local cur, gain, perH, recent = E.rates(src)
		local c = E.cards[src.name]
		if c and cur then
			c.val.Text = formatStatDiff(cur)
			c.sub.Text = string.format("ได้ %s  •  เฉลี่ย %s/ชม.  •  5 นาที %s/ชม.",
				signed(gain), perH and formatStatDiff(perH) or "—", recent and formatStatDiff(recent) or "—")
		end
		if i <= 2 and cur then
			table.insert(hudLines, string.format("💰 %s  %s  (%s/ชม.)", src.name, signed(gain),
				(recent or perH) and formatStatDiff(recent or perH) or "—"))
		end
	end
	if E.hudLbl then
		E.hudLbl.Text = (#hudLines > 0) and (table.concat(hudLines, "\n") .. "\n⏱ " .. fmtTime(now - E.start)) or "💰 ไม่พบค่าตัวเลขของเกมนี้"
	end

	-- เป้าหมาย
	local src = E.mainSource()
	goalStatLbl.Text = "ค่าที่ใช้นับเป้า: " .. (src and src.name or "—")
	local goal = tonumber(state.earnGoal) or 0
	if src and goal > 0 then
		local cur, _, perH, recent = E.rates(src)
		local rate = recent or perH
		if cur and cur >= goal then
			etaLbl.Text = "✅ ถึงเป้าหมายแล้ว! (" .. formatStatDiff(cur) .. " / " .. formatStatDiff(goal) .. ")"
			if not E.goalHit then
				E.goalHit = true
				if state.exitOnGoal and UI.exitGame then UI.exitGame("ถึงเป้าหมายรายได้แล้ว") end
				if state.earnGoalNotify then
					sendNotification("🎯 ถึงเป้าหมายแล้ว!", string.format("%s ถึง %s แล้ว", src.name, formatStatDiff(goal)), Color3.fromRGB(0, 230, 140))
				end
			end
		elseif cur and rate and rate > 0 then
			local eta = (goal - cur) / rate * 3600
			etaLbl.Text = string.format("อีก %s  •  ประมาณ %s", formatStatDiff(goal - cur), fmtTime(eta))
		elseif cur then
			etaLbl.Text = string.format("อีก %s  •  รอเก็บข้อมูลอัตรา...", formatStatDiff(goal - cur))
		end
	elseif goal <= 0 then
		etaLbl.Text = "ใส่เป้าหมายเพื่อดูเวลาที่จะถึง"
	end
end

-- ---------- v3.8: กราฟรายได้ต่อนาที ----------
E.bars, E.barT, E.barVal, E.barSrc = {}, os.clock(), nil, nil
local graphCard = UI.card(liveSec, 128)
graphCard:SetAttribute("PPNoCompact", true)
do
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -20, 0, 18)
	t.Position = UDim2.new(0, 10, 0, 6)
	t.BackgroundTransparency = 1
	t.Text = "กราฟรายได้ต่อนาที (60 นาทีล่าสุด)"
	t.Font = Enum.Font.GothamBold
	t.TextSize = 11.5
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = graphCard
	UI.bind(t, "TextColor3", "sub")
end
local graphArea = Instance.new("Frame")
graphArea.Size = UDim2.new(1, -20, 0, 74)
graphArea.Position = UDim2.new(0, 10, 0, 28)
graphArea.BackgroundTransparency = 1
graphArea.ClipsDescendants = true
graphArea.Parent = graphCard
local graphBase = Instance.new("Frame")
graphBase.Size = UDim2.new(1, 0, 0, 1)
graphBase.Position = UDim2.new(0, 0, 1, -1)
graphBase.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
graphBase.BackgroundTransparency = 0.8
graphBase.BorderSizePixel = 0
graphBase.Parent = graphArea
local graphInfo = Instance.new("TextLabel")
graphInfo.Size = UDim2.new(1, -20, 0, 16)
graphInfo.Position = UDim2.new(0, 10, 1, -22)
graphInfo.BackgroundTransparency = 1
graphInfo.Text = "กราฟจะเริ่มแสดงหลังผ่านไป 1 นาที"
graphInfo.Font = Enum.Font.GothamMedium
graphInfo.TextSize = 10.5
graphInfo.TextXAlignment = Enum.TextXAlignment.Left
graphInfo.Parent = graphCard
UI.bind(graphInfo, "TextColor3", "sub")

local barPool = {}
function E.drawGraph()
	local n = #E.bars
	if n == 0 then return end
	local mx, sum = 0, 0
	for _, v in ipairs(E.bars) do
		mx = math.max(mx, v)
		sum = sum + v
	end
	for i = 1, 60 do
		local b = barPool[i]
		if not b then
			b = Instance.new("Frame")
			b.AnchorPoint = Vector2.new(0, 1)
			b.BorderSizePixel = 0
			b.Parent = graphArea
			barPool[i] = b
		end
		local v = E.bars[i]
		if v then
			local h = (mx > 0) and math.max(v / mx, 0) or 0
			b.Visible = true
			b.Size = UDim2.new(1 / 60, -1, math.max(h, 0.02), 0)
			b.Position = UDim2.new((i - 1) / 60, 0, 1, 0)
			b.BackgroundColor3 = UI.accent()
			b.BackgroundTransparency = (i == n) and 0 or 0.35
		else
			b.Visible = false
		end
	end
	local src = E.mainSource()
	graphInfo.Text = string.format("%s  •  สูงสุด %s/นาที  •  เฉลี่ย %s/นาที  •  %d นาที",
		src and src.name or "-", formatStatDiff(mx), formatStatDiff(sum / n), n)
end

-- เก็บแท่งกราฟทุก 1 นาที (ค่าที่ได้ใน 1 นาทีนั้นของค่าที่ใช้นับเป้า)
function E.tickGraph()
	local src = E.mainSource()
	if not src then return end
	local cur = readVal(src)
	if not cur then return end
	if E.barSrc ~= src.name then
		E.barSrc, E.barVal, E.barT, E.bars = src.name, cur, os.clock(), {}
		return
	end
	if os.clock() - E.barT >= 60 then
		table.insert(E.bars, math.max(cur - (E.barVal or cur), 0))
		while #E.bars > 60 do table.remove(E.bars, 1) end
		E.barVal, E.barT = cur, os.clock()
		pcall(E.drawGraph)
	end
end

-- ---------- v3.8: บันทึกรายได้ลงไฟล์ + ประวัติ ----------
E.sessionId = os.time()
local LOG_FILE = CONFIG_FOLDER .. "/earn_" .. tostring(game.PlaceId) .. ".json"
function E.readLog()
	local list = {}
	if canFileIO then
		pcall(function()
			if isfile(LOG_FILE) then list = HttpService:JSONDecode(readfile(LOG_FILE)) end
		end)
	end
	return type(list) == "table" and list or {}
end
function E.saveLog()
	if not canFileIO or not state.earnLog then return end
	local el = os.clock() - E.start
	if el < 60 then return end
	local stats = {}
	for _, src in ipairs(E.sources or {}) do
		local cur, gain, perH = E.rates(src)
		if cur then table.insert(stats, {name = src.name, gain = gain, perH = perH or 0, final = cur}) end
	end
	local entry = {id = E.sessionId, date = os.date("%d/%m/%Y %H:%M", E.sessionId), dur = math.floor(el), stats = stats}
	local list = E.readLog()
	local replaced = false
	for i, x in ipairs(list) do
		if type(x) == "table" and x.id == E.sessionId then
			list[i] = entry
			replaced = true
			break
		end
	end
	if not replaced then table.insert(list, 1, entry) end
	while #list > 30 do table.remove(list) end
	pcall(function()
		if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(CONFIG_FOLDER) then
			makefolder(CONFIG_FOLDER)
		end
		writefile(LOG_FILE, HttpService:JSONEncode(list))
	end)
end

local function fmtDur(sec)
	sec = math.floor(tonumber(sec) or 0)
	return string.format("%d:%02d:%02d", math.floor(sec / 3600), math.floor(sec % 3600 / 60), sec % 60)
end

function E.openHistory()
	pcall(E.saveLog)
	for _, root in ipairs({targetContainer, playerGui}) do
		pcall(function()
			local old = root and root:FindFirstChild("Phumipad_EarnHistory")
			if old then old:Destroy() end
		end)
	end
	local w = UI.window("Phumipad_EarnHistory", "ประวัติรายได้", "🗂", 340)
	local list = E.readLog()
	local sc = Instance.new("ScrollingFrame")
	sc.Size = UDim2.new(1, 0, 0, 280)
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.ScrollBarThickness = 3
	sc.CanvasSize = UDim2.new(0, 0, 0, 0)
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.LayoutOrder = getOrder()
	sc.Parent = w.content
	UI.bind(sc, "ScrollBarImageColor3", "accent")
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, 6)
	ll.Parent = sc
	local lp = Instance.new("UIPadding")
	lp.PaddingRight = UDim.new(0, 6)
	lp.Parent = sc
	if #list == 0 then
		UI.hintLabel(sc, canFileIO and "ยังไม่มีประวัติ (ต้องเล่นอย่างน้อย 1 นาที)" or "executor นี้ไม่รองรับการเขียนไฟล์")
	end
	local csv = {"date,duration_sec,stat,gain,per_hour,final"}
	for i, x in ipairs(list) do
		if type(x) == "table" then
			local parts = {}
			for _, st in ipairs(x.stats or {}) do
				table.insert(parts, string.format("%s %s (%s/ชม.)", tostring(st.name),
					(st.gain or 0) >= 0 and ("+" .. formatStatDiff(st.gain or 0)) or ("-" .. formatStatDiff(-(st.gain or 0))),
					formatStatDiff(st.perH or 0)))
				table.insert(csv, string.format("%s,%d,%s,%s,%s,%s", tostring(x.date), tonumber(x.dur) or 0,
					tostring(st.name), tostring(st.gain), tostring(math.floor(tonumber(st.perH) or 0)), tostring(st.final)))
			end
			local l = Instance.new("TextLabel")
			l.Size = UDim2.new(1, 0, 0, 0)
			l.AutomaticSize = Enum.AutomaticSize.Y
			l.BackgroundTransparency = 1
			l.TextWrapped = true
			l.RichText = true
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.Font = Enum.Font.GothamMedium
			l.TextSize = 11.5
			l.LayoutOrder = i
			l.Text = string.format("<b>%s</b>  •  %s%s\n%s", tostring(x.date), fmtDur(x.dur),
				(x.id == E.sessionId) and "  <font color=\"#00E68C\">(รอบนี้)</font>" or "",
				#parts > 0 and table.concat(parts, "  |  ") or "-")
			l.Parent = sc
			UI.bind(l, "TextColor3", "text")
		end
	end
	UI.button(w.content, "คัดลอกเป็น CSV", "ghost", function()
		UI.copy(table.concat(csv, "\n"))
	end)
end

local logSec = UI.section(earnPage, "earn_log", "🗂", "บันทึก / ประวัติรายได้", function()
	return state.earnLog and 1 or 0
end)
addToggleRow(logSec, "บันทึกรายได้ลงไฟล์ (ทุก 1 นาที)", state.earnLog, function(_, render)
	state.earnLog = not state.earnLog
	render(state.earnLog)
	if state.earnLog then pcall(E.saveLog) end
end)
addRefinedToolButton(logSec, "ดูประวัติรายได้", "🗂", Color3.fromRGB(255, 200, 40), function()
	E.openHistory()
end)
UI.hintLabel(logSec, canFileIO
	and ("เก็บ 30 รอบล่าสุดของเกมนี้ที่ไฟล์ " .. LOG_FILE .. "  •  กดรีเซ็ตตัวนับ = เริ่มรอบใหม่")
	or "executor นี้ไม่รองรับการเขียนไฟล์ (writefile) จึงบันทึกไม่ได้")

-- ลูปหลัก: หาแหล่งข้อมูลทุก 10 วิ • เก็บตัวอย่างทุก 5 วิ • อัปเดตจอทุก 1 วิ
task.spawn(function()
	task.wait(1)
	local lastSrc, lastSample = -100, 0
	while scriptAlive do
		local now = os.clock()
		if now - lastSrc >= 10 then
			lastSrc = now
			E.sources = statSources()
			local names = {}
			for _, s in ipairs(E.sources) do
				table.insert(names, s.name)
				if E.base[s.name] == nil then E.base[s.name] = readVal(s) end
			end
			local sig = table.concat(names, "|")
			if sig ~= E.sig then
				E.sig = sig
				pcall(rebuildCards)
				pcall(rebuildChips)
			end
		end
		if now - lastSample >= 5 then
			lastSample = now
			local v = {}
			for _, s in ipairs(E.sources) do v[s.name] = readVal(s) end
			table.insert(E.samples, {t = now, v = v})
			while E.samples[1] and now - E.samples[1].t > 360 do table.remove(E.samples, 1) end
		end
		pcall(E.update)
		pcall(E.tickGraph)
		if now - (E.lastLogSave or 0) >= 60 then
			E.lastLogSave = now
			pcall(E.saveLog)
		end
		task.wait(1)
	end
end)
-- ---------- v3.15 หมวด: Heatmap รายได้ ----------
local heatSec = UI.section(earnPage, "earn_heat", "🔥", "Heatmap รายได้ (ทำเงินตรงไหนดีสุด)", function()
	if state.heatRecord then return "จดอยู่" end
	return nil
end)
addToggleRow(heatSec, "จด Heatmap รายได้", state.heatRecord, function(_, render)
	state.heatRecord = not state.heatRecord
	render(state.heatRecord)
end)
addToggleRow(heatSec, "แสดง Heatmap บนพื้น", state.heatShow, function(_, render)
	state.heatShow = not state.heatShow
	render(state.heatShow)
	UI.applyHeatShow(state.heatShow)
end)
addToggleRow(heatSec, "แสดงจุดร้อนบน Mini map", state.heatMinimap, function(_, render)
	state.heatMinimap = not state.heatMinimap
	render(state.heatMinimap)
	if state.heatMinimap and not state.minimap then
		sendNotification("Heatmap", "เปิด Mini map (แท็บ Visual) เพื่อดูจุดร้อน", UI.accent())
	end
end)
local heatLbl = addSectionLabel(heatSec, "")
heatLbl.TextWrapped = true
heatLbl.AutomaticSize = Enum.AutomaticSize.Y
task.spawn(function()
	while scriptAlive and heatLbl.Parent do
		if heatLbl.AbsoluteSize.Y > 0 then heatLbl.Text = UI.heatSummary() end
		task.wait(2)
	end
end)
UI.buttonPair(heatSec, "🔥 สร้าง Route (5 จุด)", "primary", function() UI.heatMakeRoute(5) end,
	"🏭 สร้างลูปฟาร์ม", "ghost", function() UI.heatMakeFarm(5) end)
UI.inputRow(heatSec, "ขนาดช่อง Heatmap (studs)", state.heatCell, function(v)
	state.heatCell = math.clamp(math.floor(v), 4, 60)
	for _, c in ipairs(type(state.heatData) == "table" and state.heatData or {}) do c.k = nil end
	UI.heatRebuildIndex()
	UI._heat.dirty = true
end)
do
	local arm = 0
	local b, setB
	b, setB = UI.button(heatSec, "🗑  ล้าง Heatmap ของเกมนี้", "ghost", function()
		if os.clock() - arm > 2.5 then
			arm = os.clock()
			setB("danger", "แตะอีกครั้งเพื่อล้าง")
			task.delay(2.5, function() if b.Parent then setB("ghost", "🗑  ล้าง Heatmap ของเกมนี้") end end)
			return
		end
		state.heatData = {}
		UI.heatRebuildIndex()
		UI.drawHeat()
		setB("ghost", "🗑  ล้าง Heatmap ของเกมนี้")
		sendNotification("Heatmap", "ล้างแล้ว", UI.accent())
	end)
end
UI.hintLabel(heatSec, "ทุกครั้งที่เงิน (ค่าหลักในแท็บนี้) เพิ่ม จะจดตำแหน่งที่ยืนอยู่ • พื้นสีเขียว→เหลือง→แดง = ทำเงินน้อย→มาก • 5 จุดแรกมีป้าย 🔥 • บันทึกแยกเกม เก็บสะสมข้ามวันได้")

-- ---------- v3.15 หมวด: Discord ----------
local dcSec = UI.section(earnPage, "earn_discord", "📲", "แจ้งเตือนเข้า Discord (Webhook)", function()
	return state.discordOn and "ON" or nil
end)
local hookBox
hookBox = UI.filterRow(dcSec, "Webhook URL", UI.dcMask(state.discordUrl), "วางลิงก์ Webhook ที่นี่", function(v)
	v = string.match(tostring(v or ""), "^%s*(.-)%s*$")
	if string.find(v, "•••", 1, true) then return end
	if v == "" then
		state.discordUrl = ""
		state.discordOn = false
		sendNotification("Discord", "ลบ Webhook แล้ว", UI.accent())
		return
	end
	if UI.dcValid(v) then
		state.discordUrl = v
		if hookBox then hookBox.Text = UI.dcMask(v) end
		sendNotification("Discord", "บันทึก Webhook แล้ว • กด 'ส่งทดสอบ' เพื่อเช็ค", UI.accent())
	else
		sendNotification("Discord", "ลิงก์ไม่ถูกต้อง ต้องขึ้นต้นด้วย https://discord.com/api/webhooks/...", Color3.fromRGB(255, 80, 80))
		if hookBox then hookBox.Text = UI.dcMask(state.discordUrl) end
	end
end)
addToggleRow(dcSec, "ส่งแจ้งเตือนเข้า Discord", state.discordOn, function(_, render)
	if not state.discordOn and not UI.dcValid(state.discordUrl) then
		sendNotification("Discord", "ใส่ Webhook URL ก่อน", Color3.fromRGB(255, 160, 0))
		render(false)
		return
	end
	state.discordOn = not state.discordOn
	render(state.discordOn)
end)
UI.inputRow(dcSec, "ส่งรายงานทุก (นาที)", state.discordEvery, function(v)
	state.discordEvery = math.clamp(math.floor(v), 5, 720)
end)
for _, spec in ipairs({
	{"Discord: แอดมินเข้าเซิร์ฟ", "discordAdmin"},
	{"Discord: ตัวละครตาย", "discordDeath"},
	{"Discord: Auto Farm หยุด", "discordFarm"},
	{"Discord: ถึงเป้ารายได้", "discordGoal"},
	{"Discord: หลุดเซิร์ฟ / โดนเตะ", "discordKick"}
}) do
	addToggleRow(dcSec, spec[1], state[spec[2]] ~= false, function(_, render)
		state[spec[2]] = not (state[spec[2]] ~= false)
		render(state[spec[2]])
	end)
end
UI.buttonPair(dcSec, "ส่งทดสอบ", "ghost", function()
	if not UI.dcValid(state.discordUrl) then
		sendNotification("Discord", "ใส่ Webhook URL ก่อน", Color3.fromRGB(255, 160, 0))
		return
	end
	task.spawn(function()
		local ok, err = UI.dcSend("✅ เชื่อมต่อสำเร็จ", "Phumipad Pro จะส่งแจ้งเตือนมาที่ห้องนี้", UI.accent(), nil, {force = true, now = true})
		sendNotification("Discord", ok and "ส่งทดสอบแล้ว เช็คในห้อง Discord" or ("ส่งไม่สำเร็จ: " .. tostring(err)), ok and UI.accent() or Color3.fromRGB(255, 80, 80))
	end)
end, "ส่งรายงานตอนนี้", "primary", function()
	if not UI.dcValid(state.discordUrl) then
		sendNotification("Discord", "ใส่ Webhook URL ก่อน", Color3.fromRGB(255, 160, 0))
		return
	end
	UI.dcReport(true)
	sendNotification("Discord", "ส่งรายงานแล้ว", UI.accent())
end)
UI.hintLabel(dcSec, "วิธีเอา Webhook: ในเซิร์ฟ Discord ของคุณ → ตั้งค่าห้อง → การเชื่อมต่อ (Integrations) → Webhooks → สร้างใหม่ → คัดลอก URL มาวาง • ลิงก์จะถูกซ่อนบนจอ • ห้ามแชร์ลิงก์ให้คนอื่น (ใครมีลิงก์ส่งข้อความเข้าห้องได้) • เปิด Streamer Mode จะซ่อนชื่อผู้เล่นในรายงานด้วย")
end

-- ================== [TAB 6] SERVER 🌐 (v2.7 NEW) =========================
-- =========================================================================
local serverPage = registerTab("server", "Server", "🌐", false)
-- v3.3: แบ่งหมวดพับ/กางได้
local srvInfoSec = UI.section(serverPage, "server_info", "ℹ", "ข้อมูลเซิร์ฟ / คัดลอก", nil, true)
local srvHopSec = UI.section(serverPage, "server_hop", "🔄", "ย้าย / รีจอยน์เซิร์ฟ", nil)

local function setClipboardSafe(text)
	if setclipboard then setclipboard(text) return true end
	if toclipboard then toclipboard(text) return true end
	if syn and syn.write_clipboard then syn.write_clipboard(text) return true end
	return false
end

local function formatDuration(sec)
	sec = math.floor(sec)
	local h = math.floor(sec / 3600)
	local m = math.floor((sec % 3600) / 60)
	local s = sec % 60
	if h > 0 then return string.format("%dh %02dm", h, m) end
	return string.format("%02d:%02d", m, s)
end

local function rejoinServer()
	if #Players:GetPlayers() <= 1 then
		TeleportService:Teleport(game.PlaceId, player)
	else
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
	end
end

local function fetchServers()
	local list, cursor = {}, nil
	for _ = 1, 3 do
		local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100%s",
			game.PlaceId, cursor and ("&cursor=" .. cursor) or "")
		local ok, body = pcall(function() return game:HttpGet(url) end)
		if not ok or type(body) ~= "string" then break end
		local ok2, data = pcall(function() return HttpService:JSONDecode(body) end)
		if not ok2 or type(data) ~= "table" or type(data.data) ~= "table" then break end
		for _, sv in ipairs(data.data) do
			local playing, maxP = tonumber(sv.playing), tonumber(sv.maxPlayers)
			if sv.id ~= game.JobId and playing and maxP and playing < maxP then
				table.insert(list, sv)
			end
		end
		cursor = data.nextPageCursor
		if not cursor then break end
	end
	return list
end

UI.fetchServers = fetchServers -- v3.18: ใช้ร่วมกับ Server Sniper
local hopBusy = false
local function serverHop(mode)
	if hopBusy then return end
	hopBusy = true
	task.spawn(function()
		sendNotification("Server Hop", "กำลังค้นหาเซิร์ฟเวอร์...", Color3.fromRGB(60, 140, 255))
		local servers = fetchServers()
		if #servers == 0 then
			sendNotification("Server Hop", "ไม่พบเซิร์ฟเวอร์อื่นที่ว่าง", Color3.fromRGB(255, 80, 80))
			hopBusy = false
			return
		end
		local pick
		if mode == "smallest" then
			table.sort(servers, function(a, b) return a.playing < b.playing end)
			pick = servers[1]
		else
			pick = servers[math.random(1, #servers)]
		end
		sendNotification("Server Hop", string.format("กำลังย้ายไปเซิร์ฟ %d/%d คน", pick.playing, pick.maxPlayers), Color3.fromRGB(0, 210, 130))
		local ok = pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.id, player)
		end)
		if not ok then
			sendNotification("Server Hop", "ย้ายเซิร์ฟไม่สำเร็จ ลองอีกครั้ง", Color3.fromRGB(255, 80, 80))
		end
		task.wait(5)
		hopBusy = false
	end)
end
UI.serverHop = serverHop

-- Server Info Card
local infoCard = Instance.new("Frame")
infoCard.Size = UDim2.new(1, 0, 0, 74)
infoCard.BackgroundColor3 = Color3.fromRGB(18, 23, 35)
infoCard.BorderSizePixel = 0
infoCard.LayoutOrder = getOrder()
infoCard.Parent = srvInfoSec
Instance.new("UICorner", infoCard).CornerRadius = UDim.new(0, 8)
local icStroke = Instance.new("UIStroke")
icStroke.Color = Color3.fromRGB(40, 60, 100)
icStroke.Thickness = 1
icStroke.Parent = infoCard

local infoLabel = Instance.new("TextLabel")
infoLabel.Size = UDim2.new(1, -20, 1, -10)
infoLabel.Position = UDim2.new(0, 10, 0, 5)
infoLabel.BackgroundTransparency = 1
infoLabel.Text = "Loading..."
infoLabel.TextColor3 = Color3.fromRGB(200, 215, 240)
infoLabel.Font = Enum.Font.GothamMedium
infoLabel.TextSize = 10.5
infoLabel.TextXAlignment = Enum.TextXAlignment.Left
infoLabel.TextYAlignment = Enum.TextYAlignment.Top
infoLabel.TextWrapped = true
infoLabel.Parent = infoCard

task.spawn(function()
	while scriptAlive and infoLabel.Parent do
		if activeTabId == "server" then
			local ping = 0
			pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
			local jid = game.JobId ~= "" and game.JobId or "Studio / Unknown"
			infoLabel.Text = string.format("👥 Players: %d / %d\n⏱ Server Age: %s\n📶 Ping: %d ms\n🆔 %s",
				#Players:GetPlayers(), Players.MaxPlayers, formatDuration(Workspace.DistributedGameTime), ping,
				string.sub(jid, 1, 18) .. (#jid > 18 and "..." or ""))
		end
		task.wait(1)
	end
end)

addRefinedToolButton(srvInfoSec, "Copy Job ID", "🆔", Color3.fromRGB(60, 140, 255), function()
	if setClipboardSafe(game.JobId) then
		sendNotification("Copied", "คัดลอก Job ID แล้ว", Color3.fromRGB(0, 200, 125))
	end
end)

addRefinedToolButton(srvInfoSec, "Copy Join Script (ชวนเพื่อนเข้าเซิร์ฟนี้)", "📋", Color3.fromRGB(0, 200, 220), function()
	local code = string.format('game:GetService("TeleportService"):TeleportToPlaceInstance(%d, "%s", game:GetService("Players").LocalPlayer)', game.PlaceId, game.JobId)
	if setClipboardSafe(code) then
		sendNotification("Copied", "คัดลอกสคริปต์เข้าเซิร์ฟนี้แล้ว", Color3.fromRGB(0, 200, 125))
	end
end)

addRefinedToolButton(srvHopSec, "Rejoin Server", "🔄", Color3.fromRGB(0, 210, 220), function()
	rejoinServer()
end)

addRefinedToolButton(srvHopSec, "Server Hop (Random)", "🌐", Color3.fromRGB(60, 130, 255), function()
	serverHop("random")
end)

addRefinedToolButton(srvHopSec, "Join Smallest Server", "🔻", Color3.fromRGB(150, 110, 255), function()
	serverHop("smallest")
end)

-- ---------- v3.4: Server Browser (เลือกเซิร์ฟเองจากรายการ) ----------
local function openServerBrowser()
	for _, root in ipairs({targetContainer, playerGui}) do
		pcall(function()
			local old = root and root:FindFirstChild("Phumipad_ServerBrowser")
			if old then old:Destroy() end
		end)
	end
	local w = UI.window("Phumipad_ServerBrowser", "Server Browser", "🌐", 330)
	local servers = {}
	local sortMode = "คนน้อย"
	local loading = false

	local status = addSectionLabel(w.content, "กำลังโหลดรายชื่อเซิร์ฟ...")
	local list
	local function render()
		if not list or not list.Parent then return end
		UI.clearChildren(list)
		local arr = {}
		for _, sv in ipairs(servers) do table.insert(arr, sv) end
		if sortMode == "คนน้อย" then
			table.sort(arr, function(a, b) return a.playing < b.playing end)
		elseif sortMode == "คนเยอะ" then
			table.sort(arr, function(a, b) return a.playing > b.playing end)
		elseif sortMode == "Ping ต่ำ" then
			table.sort(arr, function(a, b) return (tonumber(a.ping) or 9999) < (tonumber(b.ping) or 9999) end)
		else
			for i = #arr, 2, -1 do
				local j = math.random(1, i)
				arr[i], arr[j] = arr[j], arr[i]
			end
		end
		for i, sv in ipairs(arr) do
			if i > 60 then break end
			local row = UI.card(list, 40)
			local info = Instance.new("TextLabel")
			info.Size = UDim2.new(1, -82, 1, 0)
			info.Position = UDim2.new(0, 10, 0, 0)
			info.BackgroundTransparency = 1
			info.Text = string.format("👥 %d/%d    📶 %s ms    🎞 %s",
				sv.playing, sv.maxPlayers,
				sv.ping and tostring(math.floor(tonumber(sv.ping) or 0)) or "?",
				sv.fps and tostring(math.floor(tonumber(sv.fps) or 0)) or "?")
			info.Font = Enum.Font.GothamMedium
			info.TextSize = 12
			info.TextXAlignment = Enum.TextXAlignment.Left
			info.Parent = row
			UI.bind(info, "TextColor3", "text")
			local join = Instance.new("TextButton")
			join.Size = UDim2.new(0, 62, 0, 26)
			join.Position = UDim2.new(1, -70, 0.5, -13)
			join.BorderSizePixel = 0
			join.Text = "เข้า"
			join.Font = Enum.Font.GothamBold
			join.TextSize = 12
			join.TextColor3 = Color3.fromRGB(255, 255, 255)
			join.BackgroundColor3 = UI.accent()
			join:SetAttribute("PPNoTheme", true)
			join.Parent = row
			UI.corner(join, "full")
			join.MouseButton1Click:Connect(function()
				join.Text = "..."
				sendNotification("Server Browser", string.format("กำลังย้ายไปเซิร์ฟ %d/%d คน", sv.playing, sv.maxPlayers), Color3.fromRGB(0, 210, 130))
				local ok = pcall(function()
					TeleportService:TeleportToPlaceInstance(game.PlaceId, sv.id, player)
				end)
				if not ok then
					join.Text = "เข้า"
					sendNotification("Server Browser", "ย้ายเซิร์ฟไม่สำเร็จ (เซิร์ฟอาจเต็มแล้ว)", Color3.fromRGB(255, 80, 80))
				end
			end)
		end
		status.Text = string.format("พบ %d เซิร์ฟที่ยังว่าง  •  เรียงแบบ: %s", #servers, sortMode)
	end

	local function load()
		if loading then return end
		loading = true
		status.Text = "กำลังโหลดรายชื่อเซิร์ฟ..."
		task.spawn(function()
			servers = fetchServers()
			loading = false
			if #servers == 0 then
				status.Text = "ไม่พบเซิร์ฟอื่นที่ว่าง (หรือ executor ไม่รองรับ HttpGet)"
				if list then UI.clearChildren(list) end
			else
				render()
			end
		end)
	end

	addPresetChips(w.content, {"คนน้อย", "คนเยอะ", "Ping ต่ำ", "สุ่ม"}, function(v)
		sortMode = v
		render()
	end)

	list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, 0, 0, 290)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 3
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.LayoutOrder = getOrder()
	list.Parent = w.content
	UI.bind(list, "ScrollBarImageColor3", "accent")
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, 5)
	ll.Parent = list
	local lp = Instance.new("UIPadding")
	lp.PaddingRight = UDim.new(0, 6)
	lp.Parent = list

	UI.button(w.content, "🔄  โหลดรายชื่อใหม่", "ghost", load)
	load()
end
UI.openServerBrowser = openServerBrowser

addRefinedToolButton(srvHopSec, "Server Browser (เลือกเซิร์ฟเอง)", "📋", Color3.fromRGB(60, 140, 255), function()
	openServerBrowser()
end)
-- ---------- v3.8 หมวด: รันซ้ำหลังย้ายเซิร์ฟ ----------
local reexecSec = UI.section(serverPage, "server_reexec", "🔁", "รันซ้ำหลังย้ายเซิร์ฟ", function()
	return state.autoReexec and 1 or 0
end)
addToggleRow(reexecSec, "รันสคริปต์ซ้ำหลังย้ายเซิร์ฟ", state.autoReexec, function(_, render)
	state.autoReexec = not state.autoReexec
	if state.autoReexec then
		if not UI.queueFn() then
			state.autoReexec = false
			sendNotification("รันซ้ำหลังย้ายเซิร์ฟ", "executor นี้ไม่รองรับ queue_on_teleport", Color3.fromRGB(255, 80, 80))
		elseif not UI.buildReexecCode() then
			sendNotification("รันซ้ำหลังย้ายเซิร์ฟ", "ใส่วิธีโหลดสคริปต์ในช่องด้านล่างก่อน", Color3.fromRGB(255, 160, 0))
		else
			sendNotification("รันซ้ำหลังย้ายเซิร์ฟ", "เปิดแล้ว • Hop / Rejoin / Auto Rejoin จะรันสคริปต์ให้เอง", UI.accent())
		end
	end
	render(state.autoReexec)
end)
UI.filterRow(reexecSec, "วิธีโหลดสคริปต์", state.reexecSource, "ลิงก์ / โค้ด loadstring / ชื่อไฟล์", function(v)
	state.reexecSource = v
end)
UI.hintLabel(reexecSec, "ใส่ได้ 3 แบบ: ลิงก์ raw ของสคริปต์ (https://...), ชื่อไฟล์ในโฟลเดอร์ workspace ของ executor (เช่น phumipad.lua) หรือโค้ดเต็ม เช่น loadstring(game:HttpGet(\"...\"))()  •  executor: "
	.. (UI.queueFn() and "รองรับ ✓" or "ไม่รองรับ ✗ (ไม่มี queue_on_teleport)"))

-- ---------- v3.16 หมวด: Server Sniper ----------
local ssSec = UI.section(serverPage, "server_sniper", "🎯", "Server Sniper (หาเซิร์ฟที่ต้องการ)", function()
	return state.ssActive and "ค้นหาอยู่" or nil
end)
local ssLbl = addSectionLabel(ssSec, "")
ssLbl.TextWrapped = true
ssLbl.AutomaticSize = Enum.AutomaticSize.Y
local function ssRefresh()
	ssLbl.Text = (state.ssActive and string.format("🔎 กำลังค้นหา (ครั้งที่ %d) • ", tonumber(state.ssTries) or 0) or "เงื่อนไข: ") .. UI.ssConditionsText()
end
UI.filterRow(ssSec, "คนในเซิร์ฟไม่เกิน (0 = ไม่สน)", tostring(tonumber(state.ssMaxPlayers) or 0), "0", function(v)
	state.ssMaxPlayers = math.max(0, math.floor(tonumber(v) or 0))
	ssRefresh()
end)
UI.filterRow(ssSec, "Ping ไม่เกิน ms (0 = ไม่สน)", tostring(tonumber(state.ssMaxPing) or 0), "0", function(v)
	state.ssMaxPing = math.max(0, math.floor(tonumber(v) or 0))
	ssRefresh()
end)
UI.filterRow(ssSec, "ต้องมีวัตถุชื่อ (ว่าง = ไม่สน)", state.ssObject, "เช่น Boss, Meteor", function(v)
	state.ssObject = v
	ssRefresh()
end)
addToggleRow(ssSec, "Server Sniper: ต้องไม่มีทีมงาน", state.ssNoStaff, function(_, render)
	state.ssNoStaff = not state.ssNoStaff
	render(state.ssNoStaff)
	ssRefresh()
end)
UI.inputRow(ssSec, "ลองสูงสุด (เซิร์ฟ)", state.ssMaxTries, function(v)
	state.ssMaxTries = math.clamp(math.floor(v), 1, 200)
end)
UI.buttonPair(ssSec, "▶ เริ่มค้นหา", "primary", function()
	UI.ssStart()
	ssRefresh()
end, "⏹ หยุด", "danger", function()
	UI.ssStop()
	ssRefresh()
end)
ssRefresh()
UI.hintLabel(ssSec, "ช่อง 'คนไม่เกิน' กับ 'Ping' คัดจากรายชื่อเซิร์ฟก่อนย้าย • 'ไม่มีทีมงาน' กับ 'ต้องมีวัตถุ' เช็คหลังเข้าเซิร์ฟ ถ้าไม่ผ่านจะย้ายต่อเอง • ต้องเปิด 'รันสคริปต์ซ้ำหลังย้ายเซิร์ฟ' ด้านบนก่อน • เจอแล้วจะแจ้งเตือน (+Discord) และ 'เริ่มอัตโนมัติ' ของโปรไฟล์เกมจะทำงานต่อ")

-- ---------- v3.8 หมวด: เตือน Ping / FPS ตก ----------
local healthSec = UI.section(serverPage, "server_health", "📶", "เตือน Ping / FPS ตก", function()
	return (state.pingWarn and 1 or 0) + (state.fpsWarn and 1 or 0)
end)
local healthLbl = addSectionLabel(healthSec, "เปิดสวิตช์เตือนเพื่อเริ่มวัด Ping / FPS")
local pingControl = addInputToggleRow(healthSec, "เตือน Ping สูง (ms)", state.pingLimit, state.pingWarn, function(_, render)
	state.pingWarn = not state.pingWarn
	render(state.pingWarn)
	UI.applyHealthWatch()
end, function(val)
	state.pingLimit = math.clamp(math.floor(val), 50, 5000)
end)
addPresetChips(healthSec, {150, 250, 400, 800}, function(val) pingControl.setVal(val) end)
local fpsWarnControl = addInputToggleRow(healthSec, "เตือน FPS ต่ำ", state.fpsLimit, state.fpsWarn, function(_, render)
	state.fpsWarn = not state.fpsWarn
	render(state.fpsWarn)
	UI.applyHealthWatch()
end, function(val)
	state.fpsLimit = math.clamp(math.floor(val), 5, 120)
end)
addPresetChips(healthSec, {10, 20, 30, 45}, function(val) fpsWarnControl.setVal(val) end)
addToggleRow(healthSec, "ย้ายเซิร์ฟอัตโนมัติเมื่อ Ping สูงนาน 30 วิ", state.pingAutoHop, function(_, render)
	state.pingAutoHop = not state.pingAutoHop
	render(state.pingAutoHop)
	if state.pingAutoHop and not state.pingWarn then
		sendNotification("ย้ายเซิร์ฟเมื่อ Ping สูง", "ต้องเปิด 'เตือน Ping สูง' ด้วยถึงจะทำงาน", Color3.fromRGB(255, 160, 0))
	end
end)
task.spawn(function()
	while scriptAlive do
		task.wait(1)
		local H = UI._health
		if healthLbl.Parent and activeTabId == "server" then
			if H.ping or H.fps then
				healthLbl.Text = string.format("ตอนนี้: Ping %s ms  •  FPS %s", H.ping and tostring(H.ping) or "?", H.fps and tostring(H.fps) or "?")
			else
				healthLbl.Text = "เปิดสวิตช์เตือนเพื่อเริ่มวัด Ping / FPS"
			end
		end
	end
end)

-- =========================================================================
-- ================== [TAB 7] SETTINGS 🛠 (v2.7 + Theme Studio v2.9) =====
-- =========================================================================
local settingsPage = registerTab("settings", "Set", "🛠", false)
-- v3.3: แบ่งหมวดพับ/กางได้ (เก็บในตารางเดียว ลดจำนวน local)
UI.sectionControls(settingsPage)
local setSecs = {}
setSecs.color = UI.section(settingsPage, "set_color", "🎨", "สีหลัก / ความใส / Tint", nil, true)
setSecs.theme = UI.section(settingsPage, "set_theme", "🌓", "ธีมพื้น / ลวดลายพื้นหลัง", nil)
setSecs.fx = UI.section(settingsPage, "set_fx", "✨", "เอฟเฟกต์ / รีเซ็ตธีม", function()
	return (state.themeAnimBorder and 1 or 0) + (state.themePerTab and 1 or 0) + (state.themeRainbow and 1 or 0) + (state.themeKnobGlow and 1 or 0)
end)
setSecs.ui = UI.section(settingsPage, "set_ui", "📐", "ขนาด UI / ปุ่มลัดเมนู", nil)
setSecs.exec = UI.section(settingsPage, "set_exec", "🧪", "ความเข้ากันได้ของ Executor", function() return UI._execSummary end)
setSecs.config = UI.section(settingsPage, "set_config", "💾", "Config (บันทึก / รีเซ็ต)", nil)

local function addActionButton(parent, text, color, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 40)
	b.BorderSizePixel = 0
	b.Text = text
	b.TextColor3 = color
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.AutoButtonColor = false
	b.ClipsDescendants = true
	b.LayoutOrder = getOrder()
	b.Parent = parent
	UI.bind(b, "BackgroundColor3", "surface")
	UI.bind(b, "BackgroundTransparency", "T:glass")
	UI.corner(b, 12)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = 1
	s.Transparency = 0.45
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = b
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			UI.ripple(b, input)
		end
	end)
	b.MouseButton1Click:Connect(function() onClick(b) end)
	return b
end

-- ================== 🎨 THEME STUDIO (v2.9) ==================
local function addSlider(parent, titleText, minV, maxV, getV, setV, fmt, rainbow, onRelease)
	local row, rStroke = UI.card(parent, 60)
	table.insert(UI.onApply, {owner = row, fn = function() rStroke.Color = UI.color("stroke") end})

	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.new(1, -96, 0, 18)
	tl.Position = UDim2.new(0, 14, 0, 7)
	tl.BackgroundTransparency = 1
	tl.Text = titleText
	tl.Font = Enum.Font.GothamMedium
	tl.TextSize = 13
	tl.TextXAlignment = Enum.TextXAlignment.Left
	tl.Parent = row
	UI.bind(tl, "TextColor3", "text")

	local vl = Instance.new("TextLabel")
	vl.Size = UDim2.new(0, 70, 0, 18)
	vl.Position = UDim2.new(1, -84, 0, 7)
	vl.BackgroundTransparency = 1
	vl.Font = Enum.Font.GothamBold
	vl.TextSize = 13
	vl.TextXAlignment = Enum.TextXAlignment.Right
	vl.Parent = row
	UI.bind(vl, "TextColor3", "accent")

	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, -32, 0, 8)
	track.Position = UDim2.new(0, 16, 0, 40)
	track.BorderSizePixel = 0
	track.Parent = row
	UI.corner(track, "full")
	if rainbow then
		track.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		local kps = {}
		for i = 0, 6 do
			table.insert(kps, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6) % 1, 0.82, 1)))
		end
		local rg = Instance.new("UIGradient")
		rg.Color = ColorSequence.new(kps)
		rg.Parent = track
	else
		UI.bind(track, "BackgroundColor3", "surface2")
	end

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	fill.BackgroundTransparency = rainbow and 1 or 0
	fill.BorderSizePixel = 0
	fill.Parent = track
	UI.corner(fill, "full")
	local fg = Instance.new("UIGradient")
	fg.Parent = fill
	UI.bind(fg, "Color", "grad")

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 18, 0, 18)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.new(0, 0, 0.5, 0)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.ZIndex = 3
	knob.Parent = track
	UI.corner(knob, "full")
	UI.stroke(knob, "accent", 2, 0)
	local kScale = Instance.new("UIScale")
	kScale.Parent = knob

	local hit = Instance.new("TextButton")
	hit.Size = UDim2.new(1, 0, 0, 30)
	hit.Position = UDim2.new(0, 0, 0, 29)
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.ZIndex = 5
	hit.Parent = row

	local dragging = false
	local function refresh()
		local v = getV()
		local a = math.clamp((v - minV) / (maxV - minV), 0, 1)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, 0, 0.5, 0)
		vl.Text = fmt(v)
		if rainbow then knob.BackgroundColor3 = UI.accent() end
	end
	local function updateFromX(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		setV(minV + a * (maxV - minV))
		refresh()
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			scroll.ScrollingEnabled = false
			TweenService:Create(kScale, TweenInfo.new(0.15, Enum.EasingStyle.Back), {Scale = 1.3}):Play()
			updateFromX(input.Position.X)
		end
	end)
	table.insert(globalConns, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			updateFromX(input.Position.X)
		end
	end))
	table.insert(globalConns, UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			scroll.ScrollingEnabled = true
			TweenService:Create(kScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), {Scale = 1}):Play()
			if onRelease then pcall(onRelease) end
		end
	end))
	refresh()
	table.insert(UI.onApply, {owner = row, fn = refresh})
	UI.attachInfo(row, tl, titleText, 96)
	return refresh
end

do
	local swRow = Instance.new("ScrollingFrame")
	swRow.Size = UDim2.new(1, 0, 0, 40)
	swRow.BackgroundTransparency = 1
	swRow.BorderSizePixel = 0
	swRow.ScrollingDirection = Enum.ScrollingDirection.X
	swRow.ScrollBarThickness = 3
	swRow.CanvasSize = UDim2.new(0, 0, 0, 0)
	swRow.AutomaticCanvasSize = Enum.AutomaticSize.X
	swRow.LayoutOrder = getOrder()
	swRow.Parent = setSecs.color
	UI.bind(swRow, "ScrollBarImageColor3", "accent")
	local swLayout = Instance.new("UIListLayout")
	swLayout.FillDirection = Enum.FillDirection.Horizontal
	swLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	swLayout.SortOrder = Enum.SortOrder.LayoutOrder
	swLayout.Padding = UDim.new(0, 8)
	swLayout.Parent = swRow
	local swPad = Instance.new("UIPadding")
	swPad.PaddingLeft = UDim.new(0, 4)
	swPad.PaddingRight = UDim.new(0, 4)
	swPad.Parent = swRow

	local swatches = {}
	local function refreshSw()
		local a = state.themeAccent
		for _, sw in ipairs(swatches) do
			local c = sw.col
			local sel = type(a) == "table" and a[1] == c[1] and a[2] == c[2] and a[3] == c[3]
			sw.stroke.Transparency = sel and 0 or 1
			TweenService:Create(sw.scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), {Scale = sel and 1.15 or 1}):Play()
		end
	end
	for i, col in ipairs(UI.ACCENTS) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0, 30, 0, 30)
		b.BackgroundColor3 = UI.rgb(col)
		b.BorderSizePixel = 0
		b.Text = ""
		b.AutoButtonColor = false
		b.LayoutOrder = i
		b:SetAttribute("PPNoTheme", true)
		b.Parent = swRow
		UI.corner(b, "full")
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(255, 255, 255)
		st.Thickness = 2
		st.Transparency = 1
		st.Parent = b
		local sc = Instance.new("UIScale")
		sc.Parent = b
		table.insert(swatches, {col = col, stroke = st, scale = sc})
		b.MouseButton1Click:Connect(function()
			state.themeAccent = {col[1], col[2], col[3]}
			UI.apply()
		end)
	end
	table.insert(UI.onApply, refreshSw)
	refreshSw()
end

addSlider(setSecs.color, "🌈 Custom Hue (ลากเลือกสีเอง)", 0, 1, function()
	local h = UI.accent():ToHSV()
	return h
end, function(h)
	local c = Color3.fromHSV(math.clamp(h, 0, 0.999), 0.8, 1)
	state.themeAccent = {math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)}
	UI.apply(true)
end, function(h) return string.format("%d°", math.floor(h * 360)) end, true, function()
	UI.buildPattern()
end)

addSlider(setSecs.color, "💧 ความเข้มพื้นหลัง (Opacity)", 15, 100, function()
	return math.floor((1 - (tonumber(state.uiTransparency) or 0)) * 100 + 0.5)
end, function(v)
	state.uiTransparency = math.clamp(1 - v / 100, 0, 0.85)
	UI.apply(true)
end, function(v) return string.format("%d%%", math.floor(v + 0.5)) end, false)

addSlider(setSecs.color, "🎨 ระดับการผสมสีลงพาแนล (Tint)", 0, 100, function()
	return math.floor((tonumber(state.themeTint) or 0) * 100 + 0.5)
end, function(v)
	state.themeTint = math.clamp(v / 100, 0, 1)
	UI.apply(true)
end, function(v) return string.format("%d%%", math.floor(v + 0.5)) end, false)

local baseLabel = addSectionLabel(setSecs.theme, "🌓  BASE THEME  •  " .. tostring(state.themeBase))
addPresetChips(setSecs.theme, UI.BASE_ORDER, function(v)
	state.themeBase = v
	baseLabel.Text = "🌓  BASE THEME  •  " .. v
	UI.apply()
end)

local patternLabel = addSectionLabel(setSecs.theme, "🔳  PATTERN  •  " .. tostring(state.uiPattern) .. "   (สีฟ้า = เคลื่อนไหว)")
do
	local grid = Instance.new("Frame")
	grid.Size = UDim2.new(1, 0, 0, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.BackgroundTransparency = 1
	grid.LayoutOrder = getOrder()
	grid.Parent = setSecs.theme
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.new(1 / 3, -5, 0, 36)
	gl.CellPadding = UDim2.new(0, 6, 0, 6)
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Parent = grid

	local cells = {}
	local function paintCells()
		for name, c in pairs(cells) do
			local sel = (state.uiPattern == name)
			c.btn.BackgroundColor3 = sel and UI.color("accentSoft") or UI.color("surface")
			c.btn.BackgroundTransparency = sel and 0 or UI.trans("glass")
			c.btn.TextColor3 = sel and Color3.fromRGB(255, 255, 255) or (UI.ANIMATED_PATTERNS[name] and UI.accent() or UI.color("sub"))
			c.stroke.Color = sel and UI.accent() or UI.color("stroke")
			c.stroke.Transparency = sel and 0 or 0.4
		end
	end
	for i, name in ipairs(UI.PATTERNS) do
		local b = Instance.new("TextButton")
		b.BorderSizePixel = 0
		b.Text = name
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11.5
		b.TextTruncate = Enum.TextTruncate.AtEnd
		b.AutoButtonColor = false
		b.LayoutOrder = i
		b:SetAttribute("PPNoTheme", true)
		b.Parent = grid
		UI.corner(b, 10)
		local st = Instance.new("UIStroke")
		st.Thickness = 1
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = b
		local sc = Instance.new("UIScale")
		sc.Parent = b
		cells[name] = {btn = b, stroke = st}
		b.MouseButton1Click:Connect(function()
			sc.Scale = 0.85
			TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
			state.uiPattern = name
			patternLabel.Text = "🔳  PATTERN  •  " .. name .. "   (สีฟ้า = เคลื่อนไหว)"
			paintCells()
			UI.buildPattern()
		end)
	end
	paintCells()
	table.insert(UI.onApply, paintCells)
end

addToggleRow(setSecs.fx, "ขอบเรืองแสงหมุน (Animated Border)", state.themeAnimBorder, function(_, render)
	state.themeAnimBorder = not state.themeAnimBorder
	render(state.themeAnimBorder)
	if not state.themeAnimBorder then UI.borderGrad.Rotation = 0 end
end)
addToggleRow(setSecs.fx, "สีเปลี่ยนตามแท็บ (Per-tab Color)", state.themePerTab, function(_, render)
	state.themePerTab = not state.themePerTab
	render(state.themePerTab)
	UI.apply(true)
end)
addToggleRow(setSecs.fx, "สีรุ้งวิ่ง (Rainbow Accent)", state.themeRainbow, function(_, render)
	state.themeRainbow = not state.themeRainbow
	render(state.themeRainbow)
	if not state.themeRainbow then UI.apply() end
end)
addToggleRow(setSecs.fx, "ไฟเรืองที่หัวสวิตช์ (Knob Glow)", state.themeKnobGlow, function(_, render)
	state.themeKnobGlow = not state.themeKnobGlow
	render(state.themeKnobGlow)
end)

addActionButton(setSecs.fx, "⭐ ตั้งธีมนี้เป็นค่าเริ่มต้น (ทุกเกม)", Color3.fromRGB(255, 215, 70), function(b)
	if UI.saveDefaultTheme() then
		sendNotification("Default Theme", "ตั้งธีมนี้เป็นค่าเริ่มต้นของทุกเกมแล้ว", UI.accent())
	else
		sendNotification("Default Theme", "executor ไม่รองรับการบันทึกไฟล์", Color3.fromRGB(255, 80, 80))
	end
end)
addActionButton(setSecs.fx, "↺ คืนค่าธีมเริ่มต้น (Reset Theme)", Color3.fromRGB(255, 175, 60), function()
	state.themeAccent = {0, 200, 255}
	state.themeBase = "Dark"
	state.uiTransparency = 0.06
	state.uiPattern = "Dots"
	state.themeTint = 0
	state.themePerTab = false
	state.themeRainbow = false
	baseLabel.Text = "🌓  BASE THEME  •  Dark"
	patternLabel.Text = "🔳  PATTERN  •  Dots   (สีฟ้า = เคลื่อนไหว)"
	UI.apply()
	sendNotification("Theme Reset", "คืนค่าธีมเริ่มต้นแล้ว", UI.accent())
end)

-- UI Scale
local scaleLabel = addSectionLabel(setSecs.ui, string.format("UI SCALE  •  ตอนนี้ %.2fx", mainUIScale.Scale))
addPresetChips(setSecs.ui, {0.8, 0.9, 1, 1.1, 1.25}, function(val)
	state.uiScale = val
	mainUIScale.Scale = val
	scaleLabel.Text = string.format("UI SCALE  •  ตอนนี้ %.2fx", val)
	adjustPanelHeight(true)
end)

-- v3.1: ตรวจความเข้ากันได้ของ Executor
do
	local checks = {
		{"writefile / readfile", "บันทึกค่าและธีม", function() return type(writefile) == "function" and type(readfile) == "function" end},
		{"game:HttpGet", "Server Hop / สคริปต์ภายนอก", function() local ok = pcall(function() return game.HttpGet end) return ok end},
		{"fireproximityprompt", "Instant / Auto Interact", function() return type(fireproximityprompt) == "function" end},
		{"firetouchinterest", "Auto Collect", function() return type(firetouchinterest) == "function" end},
		{"setfpscap", "จำกัด FPS ตอนประหยัดแบต", function() return type(setfpscap) == "function" end},
		{"hookmetamethod", "Anti-Kick", function() return type(hookmetamethod) == "function" end},
		{"setclipboard", "ปุ่มคัดลอกต่างๆ", function() return type(setclipboard) == "function" or type(toclipboard) == "function" end},
		{"gethui", "ซ่อน UI จากเกม", function() return type(gethui) == "function" end},
	}
	local okCount = 0
	for _, c in ipairs(checks) do
		local pass = false
		pcall(function() pass = c[3]() and true or false end)
		if pass then okCount = okCount + 1 end
		local row = UI.card(setSecs.exec, 40)
		local dot = Instance.new("Frame")
		dot.Size = UDim2.new(0, 10, 0, 10)
		dot.Position = UDim2.new(0, 14, 0.5, -5)
		dot.BackgroundColor3 = pass and Color3.fromRGB(0, 220, 130) or Color3.fromRGB(255, 80, 95)
		dot.BorderSizePixel = 0
		dot:SetAttribute("PPNoTheme", true)
		dot.Parent = row
		UI.corner(dot, "full")
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, -46, 0, 16)
		l.Position = UDim2.new(0, 32, 0, 5)
		l.BackgroundTransparency = 1
		l.Text = c[1]
		l.Font = Enum.Font.GothamBold
		l.TextSize = 12
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = row
		UI.bind(l, "TextColor3", pass and "text" or "sub")
		local d = Instance.new("TextLabel")
		d.Size = UDim2.new(1, -46, 0, 14)
		d.Position = UDim2.new(0, 32, 0, 21)
		d.BackgroundTransparency = 1
		d.Text = (pass and "ใช้ได้ • " or "ไม่รองรับ • ") .. c[2]
		d.Font = Enum.Font.GothamMedium
		d.TextSize = 10.5
		d.TextXAlignment = Enum.TextXAlignment.Left
		d.TextTruncate = Enum.TextTruncate.AtEnd
		d.Parent = row
		UI.bind(d, "TextColor3", "sub")
	end
	UI._execSummary = string.format("%d/%d", okCount, #checks)
	local sum = addSectionLabel(setSecs.exec, string.format("รองรับ %d / %d อย่าง", okCount, #checks))
	sum.TextSize = 12
end

-- Menu Hotkey
addSectionLabel(setSecs.ui, "MENU HOTKEY (PC)")
state._capturingKey = false
local keyBtn
keyBtn = addActionButton(setSecs.ui, "⌨ ปุ่มเปิด/ปิดเมนู: " .. tostring(state.menuKey), Color3.fromRGB(0, 210, 255), function()
	if state._capturingKey then return end
	state._capturingKey = true
	keyBtn.Text = "กดปุ่มบนคีย์บอร์ดที่ต้องการ... (Esc = ยกเลิก)"
	local conn
	conn = UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		conn:Disconnect()
		if input.KeyCode ~= Enum.KeyCode.Escape then
			state.menuKey = input.KeyCode.Name
		end
		keyBtn.Text = "⌨ ปุ่มเปิด/ปิดเมนู: " .. tostring(state.menuKey)
		subTitle.Text = "v3.20.1 Universal • " .. tostring(state.menuKey)
		task.defer(function() state._capturingKey = false end)
	end)
end)

-- v3.5: รีเซ็ตตำแหน่งหน้าต่างทั้งหมด (กัน UI ตกจอ)
function UI.resetPositions()
	TweenService:Create(f, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		{Position = UDim2.new(0.04, 0, 0.45, -190)}):Play()
	openBtn.Position = UDim2.new(0, 18, 0, 55)
	UI.snapDock(false)
	if UI.earn and UI.earn.hudGui then
		local fr = UI.earn.hudGui:FindFirstChildOfClass("Frame")
		if fr then fr.Position = UDim2.new(1, -250, 0, 70) end
	end
	-- หน้าต่างเครื่องมือที่เปิดอยู่ (สร้างด้วย UI.window) -> กลับมากลางจอด้านบน
	for _, root in ipairs({targetContainer, playerGui}) do
		pcall(function()
			for _, g in ipairs(root:GetChildren()) do
				if g:IsA("ScreenGui") and g ~= sg then
					local win = g:FindFirstChild("Main")
					if win and win:IsA("Frame") then
						win.Position = UDim2.new(0.5, -win.Size.X.Offset / 2, 0.22, 0)
					end
				end
			end
		end)
	end
	if not f.Visible then UI.showPanel() end
	task.delay(0.4, function() pcall(clampGuiToScreen, f) end)
	sendNotification("รีเซ็ตตำแหน่งแล้ว", "หน้าต่างทั้งหมดกลับมาที่เดิม", UI.accent())
end
addActionButton(setSecs.ui, "📍 รีเซ็ตตำแหน่งหน้าต่าง (เด้งกลับที่เดิม)", Color3.fromRGB(255, 175, 25), function()
	UI.resetPositions()
end)
-- ---------- v3.8: โหมดกะทัดรัด + ภาษา ----------
addToggleRow(setSecs.ui, "โหมดกะทัดรัด (แถวเตี้ยลง)", state.compactMode, function(_, render)
	state.compactMode = not state.compactMode
	render(state.compactMode)
	UI.applyCompact(state.compactMode)
end)
addSectionLabel(setSecs.ui, "ภาษา / Language")
addPresetChips(setSecs.ui, {"ไทย", "English"}, function(v)
	state.lang = (v == "English") and "EN" or "TH"
	UI.applyLang(true)
	sendNotification(state.lang == "EN" and "Language" or "ภาษา", state.lang == "EN" and "English (menus & labels)" or "ภาษาไทย", UI.accent())
end)

-- Config
addSectionLabel(setSecs.config, canFileIO and ("CONFIG  •  บันทึกอัตโนมัติทุก 3 วิ (เฉพาะเกมนี้)")
	or "CONFIG  •  Executor นี้ไม่รองรับ writefile")

addActionButton(setSecs.config, "💾 Save Config Now", Color3.fromRGB(0, 220, 140), function()
	autoSavePaused = false
	if saveConfig() then
		sendNotification("Config Saved", CONFIG_FILE, Color3.fromRGB(0, 210, 130))
	else
		sendNotification("Config", "บันทึกไม่สำเร็จ (executor ไม่รองรับ?)", Color3.fromRGB(255, 80, 80))
	end
end)

addActionButton(setSecs.config, "🗑 Reset Config (ลบไฟล์ของเกมนี้)", Color3.fromRGB(255, 90, 105), function(b)
	if b:GetAttribute("Confirm") then
		b:SetAttribute("Confirm", nil)
		autoSavePaused = true
		if deleteConfig() then
			sendNotification("Config Reset", "ลบแล้ว - รันสคริปต์ใหม่เพื่อเริ่มค่าเริ่มต้น", Color3.fromRGB(255, 175, 25))
		end
		b.Text = "🗑 Reset Config (ลบไฟล์ของเกมนี้)"
	else
		b:SetAttribute("Confirm", true)
		b.Text = "⚠ กดอีกครั้งเพื่อยืนยันการลบ"
		task.delay(3, function()
			if b.Parent and b:GetAttribute("Confirm") then
				b:SetAttribute("Confirm", nil)
				b.Text = "🗑 Reset Config (ลบไฟล์ของเกมนี้)"
			end
		end)
	end
end)
end

-- =========================================================================
-- ================== [TAB 8] PATCH UPDATE LOG 📜 ==========================
-- =========================================================================
do -- LOG TAB (v3.3: แบ่งหมวดพับ/กางได้ + แยก scope)
local logPage = registerTab("logs", "Log", "📜", false)
local logLatestSec = UI.section(logPage, "log_latest", "📢", "อัปเดตล่าสุด", nil, true)
local logOldSec = UI.section(logPage, "log_old", "🗂", "ประวัติเวอร์ชันก่อนหน้า", nil)
local logTarget = logLatestSec

local function addPatchLogCard(versionStr, dateStr, badgeType, badgeColor, bulletItems)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, 0, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Color3.fromRGB(17, 21, 33)
	card.BorderSizePixel = 0
	card.LayoutOrder = getOrder()
	card.Parent = logTarget
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local cStroke = Instance.new("UIStroke")
	cStroke.Color = badgeColor
	cStroke.Thickness = 1
	cStroke.Transparency = 0.45
	cStroke.Parent = card

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = card

	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 4)
	list.Parent = card

	local headerRow = Instance.new("Frame")
	headerRow.Size = UDim2.new(1, 0, 0, 20)
	headerRow.BackgroundTransparency = 1
	headerRow.LayoutOrder = 1
	headerRow.Parent = card

	local verLbl = Instance.new("TextLabel")
	verLbl.Size = UDim2.new(1, -65, 1, 0)
	verLbl.BackgroundTransparency = 1
	verLbl.Text = versionStr .. "  •  " .. dateStr
	verLbl.TextColor3 = Color3.fromRGB(245, 250, 255)
	verLbl.Font = Enum.Font.GothamBold
	verLbl.TextSize = 11
	verLbl.TextXAlignment = Enum.TextXAlignment.Left
	verLbl.Parent = headerRow

	local badge = Instance.new("TextLabel")
	badge.Size = UDim2.new(0, 52, 0, 16)
	badge.Position = UDim2.new(1, -52, 0.5, -8)
	badge.BackgroundColor3 = badgeColor:Lerp(Color3.fromRGB(12, 14, 20), 0.7)
	badge.BorderSizePixel = 0
	badge.Text = badgeType
	badge.TextColor3 = badgeColor
	badge.Font = Enum.Font.GothamBlack
	badge.TextSize = 8.5
	badge.Parent = headerRow
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 4)

	local bStroke = Instance.new("UIStroke")
	bStroke.Color = badgeColor
	bStroke.Thickness = 1
	bStroke.Transparency = 0.3
	bStroke.Parent = badge

	for idx, itemText in ipairs(bulletItems) do
		local itemLbl = Instance.new("TextLabel")
		itemLbl.Size = UDim2.new(1, 0, 0, 0)
		itemLbl.AutomaticSize = Enum.AutomaticSize.Y
		itemLbl.BackgroundTransparency = 1
		itemLbl.Text = "• " .. itemText
		itemLbl.TextColor3 = Color3.fromRGB(185, 200, 225)
		itemLbl.Font = Enum.Font.GothamMedium
		itemLbl.TextSize = 10
		itemLbl.TextWrapped = true
		itemLbl.TextXAlignment = Enum.TextXAlignment.Left
		itemLbl.LayoutOrder = idx + 1
		itemLbl.Parent = card
	end
end

addPatchLogCard("v3.20 PRO", "Latest Update", "NEW", Color3.fromRGB(150, 90, 255), {
	"[NEW] เลือกรูปแบบการแสดงผลเมนูได้ใน Set: แบบสำเร็จรูป Side Rail • Tile Grid • Rail + การ์ด • ไอคอนล้วน • แบบเดิม",
	"[NEW] ตำแหน่งแท็บ 4 แบบ: แถบข้าง / ไอคอนข้าง / แถบบน / ตาราง",
	"[NEW] รูปแบบเมนู 3 แบบ: กลุ่ม (รวมเป็นกล่องเดียว หัวหมวดตัวหนังสือสี) / การ์ดตาราง (2 ช่องต่อแถว) / รายการ (เดิม)",
	"[DEFAULT] ค่าเริ่มต้นเป็น Side Rail ตามแบบ B • สลับกลับแบบเดิมได้ทันทีใน Set → รูปแบบการแสดงผลเมนู",
	"[FIX v3.20.1] แบบกลุ่ม: แถวปุ่มชิป (เช่น เลือกธีม/รูปแบบ) ถูกดันตกขอบขวา • แบบตาราง: ปุ่มแท็บไม่เรียงเป็นตาราง เหลือแค่ MOVE • ดึงหน้าต่างกลับเข้าจอหลังเปลี่ยนรูปแบบ"
})
logTarget = logOldSec

addPatchLogCard("v3.19 PRO", "Previous Update", "UPDATE", Color3.fromRGB(255, 140, 40), {
	"[UPDATE] จัดหมวดหมู่ใหม่: Move • Point • Visual • Auto • Farm (ใหม่) • Safe (ใหม่) • Earn • Server • Tools • Set • Log (ยุบแท็บ Util กระจายไปตามหน้าที่)",
	"[UPDATE] Farm = ระบบฟาร์มทั้งหมด (Auto Farm, ฟาร์มอัจฉริยะ, Route, Macro, Shop, แผนงาน, กฎ, ชุดเมนู, โปรไฟล์) • Safe = ความปลอดภัยทั้งหมด (แอดมิน, Anti-AFK, Low HP, ตั้งเวลาออก, Streamer)",
	"[UPDATE] Point รวม แผนที่ เข็มทิศ Pathfinding Click TP จุดสำคัญ • Server มีหมวด 'ผู้เล่นในเซิร์ฟ' • Set รวม Quick Bar + ประสิทธิภาพ + ประหยัดแบต",
	"[NEW] หัวหน้าต่างบอกจำนวนเมนูทั้งหมด + จำนวนในแท็บที่เปิดอยู่",
	"[NEW] สีหัวหมวด (พื้นสี + แถบซ้าย) แยกหมวดออกจากเมนูชัดเจน ปรับสี/ความเข้มได้ใน Set"
})

addPatchLogCard("v3.18 PRO", "Older Update", "NEW", Color3.fromRGB(60, 140, 255), {
	"[NEW] 🗺 แผนที่เต็มจอ: โครงแมพ + จุดวาร์ป + ผู้เล่น + จุดร้อน + จุดสำคัญ + ของที่ Sniper เจอ ลาก/ซูมได้ แตะเพื่อวาร์ป เดินไป หรือนำทาง",
	"[NEW] 🧭 เข็มทิศนำทาง: ลูกศรชี้เป้าหมายตามมุมกล้อง บอกระยะ/ความสูง + เสาแสงที่เป้าหมาย • Loot Sniper ชี้เข็มทิศไปของที่เจอได้",
	"[CLEAN] รวมฟังก์ชันที่ซ้ำกันในฟีเจอร์ v3.13-v3.17 เป็นตัวช่วยกลางชุดเดียว (UI.H) + รายการ ลูปฟาร์ม/กฎร้านค้า/แผนงาน ใช้แถวแบบเดียวกัน • Server Sniper ใช้ตัวดึงรายชื่อเซิร์ฟตัวเดียวกับ Server Hop"
})

addPatchLogCard("v3.17 PRO", "Older Update", "NEW", Color3.fromRGB(0, 200, 140), {
	"[NEW] 📅 แผนงานอัตโนมัติ (แท็บ Auto): ต่อ ฟาร์ม / Route / ร้านค้า / กดปุ่ม / วาร์ป / ชุดเมนู / รายงาน / ย้ายเซิร์ฟ / ออกเกม เป็นแผนเดียว + ช่วงเวลา (ข้ามเที่ยงคืนได้) + ทำต่อหลังย้ายเซิร์ฟ",
	"[NEW] 🗺 จุดสำคัญในแมพ (แท็บ Tools): สแกนหาร้าน จุดขาย NPC จุดเกิด พอร์ทัล ATM อัปเกรด หีบ แล้ววาร์ป/บันทึกเป็นจุดวาร์ปในคลิกเดียว",
	"[NEW] 🎒 จัดการกระเป๋า (แท็บ Auto): ดูของทั้งหมด ถือ/เก็บ ลำดับของที่อยากถือ + ถือของดีสุดอัตโนมัติ + เตือนกระเป๋าใกล้เต็ม + นับของที่ได้มาในรอบนี้"
})

addPatchLogCard("v3.16 PRO", "Older Update", "NEW", Color3.fromRGB(255, 175, 25), {
	"[NEW] 🖲 GUI Clicker: กดปุ่มบนจอเกมจากข้อความ (ข้ามบทสนทนา รับรางวัล ขายทั้งหมด) + ขั้น 'กดปุ่มบนจอ' ใน Auto Farm",
	"[NEW] 🎯 Loot Sniper: ดักของเกิดใหม่ แจ้งเตือน/วาร์ป/เดินไปเก็บ + สถิติว่าเกิดถี่แค่ไหนและตรงไหน",
	"[NEW] 🌐 Server Sniper (แท็บ Server): ย้ายเซิร์ฟวนจนเจอ คนน้อย / Ping ต่ำ / ไม่มีทีมงาน / มีวัตถุที่ต้องการ",
	"[NEW] 🛒 Auto Shop: กฎซื้อ/ขายอัตโนมัติ (เงินถึง / ของเต็ม / ครบเวลา) + Auto Farm หยุดรอระหว่างทำ",
	"[NEW] Auto Farm: เงื่อนไข 'ของในกระเป๋า ≥'"
})

addPatchLogCard("v3.15 PRO", "Older Update", "NEW", Color3.fromRGB(160, 120, 255), {
	"[NEW] 🧠 ฟาร์มอัจฉริยะ (แท็บ Auto): สแกนทุกอย่างที่กดได้ในแมพ ทดสอบว่าอะไรทำเงิน แล้วสร้างลูป Auto Farm ที่คุ้มสุดให้เอง",
	"[NEW] 🔥 Heatmap รายได้ (แท็บ Earn): จดจุดที่ทำเงิน แสดงสีบนพื้นและบน Mini map สร้าง Route / ลูปฟาร์มจากจุดร้อนได้",
	"[NEW] 📲 แจ้งเตือนเข้า Discord: รายงานรายได้พร้อมกราฟ + แอดมินเข้า ตาย ฟาร์มหยุด ถึงเป้า หลุดเซิร์ฟ",
	"[NEW] 🧩 HUD Builder (แท็บ Visual): วิดเจ็ต 8 แบบ ลากวางได้ ปรับขนาด/ความทึบ จำตำแหน่ง",
	"[v3.15.1] เพิ่มสวิตช์ Object Inspector ต่อจาก Object ESP ในหมวดหาของในแมพ (ซิงก์กับสวิตช์เดิมในแท็บ Util)"
})

addPatchLogCard("v3.14 PRO", "Older Update", "NEW", Color3.fromRGB(0, 200, 220), {
	"[NEW] 🧭 Pathfinding: เดินอ้อมกำแพง ขึ้นบันได กระโดดข้ามสิ่งกีดขวาง ใช้กับ Auto Farm, Route (เลือก 'เดิน (หาทาง)') และ 'แตะพื้นเพื่อเดินไป' พร้อมแสดงเส้นทางบนพื้น",
	"[NEW] 🎬 อัดฟาร์ม: เล่นเองตามปกติแล้วแปลงเป็นลูป Auto Farm อัตโนมัติ (จดตำแหน่ง ปุ่มโต้ตอบ การคลิก เครื่องมือ และเวลารอ)",
	"[NEW] Auto Farm มีขั้น '📌 ไปตำแหน่ง' (ใช้ตำแหน่งที่ยืนอยู่ ไม่ต้องบันทึกจุดวาร์ป)",
	"[NEW] 🎮 โปรไฟล์เกม: เปิดชุดเมนู/รันลูปฟาร์มอัตโนมัติเมื่อเข้าเกม + คลังเกม นำเข้าลูป จุดวาร์ป ชุดเมนู กฎ จากเกมอื่น"
})

addPatchLogCard("v3.13 PRO", "Older Update", "NEW", Color3.fromRGB(255, 175, 25), {
	"[NEW] 🏭 Auto Farm Builder (แท็บ Auto): ต่อบล็อกสร้างลูปฟาร์มเองไม่ต้องเขียนโค้ด 12 แบบ (ไปจุดวาร์ป, ไปหาวัตถุ, กดปุ่มโต้ตอบ, คลิก, ถือ/ใช้เครื่องมือ, เก็บของ, รอ, ถ้า...ข้ามไป, แจ้งเตือน, หยุด)",
	"[NEW] บันทึกได้หลายลูป เรียงขั้นด้วย ▲▼ แก้/ลบทีละขั้น ตั้งจำนวนรอบ และสร้างลูปจากจุดวาร์ปทั้งหมดในปุ่มเดียว",
	"[NEW] 🗂 Explorer (แท็บ Tools): ดูโครงสร้างเกมแบบ Dex ค้นหา คัดลอก Path วาร์ป ไฮไลต์ ส่งไป Inspector",
	"[FIX] หน้าต่างตรวจแรงก์แอดมินปิดตามตอนปิดสคริปต์แล้ว"
})

addPatchLogCard("v3.12 PRO", "Older Update", "FIX", Color3.fromRGB(255, 90, 105), {
	"[FIX] ตัวตรวจแอดมินไม่นับสมาชิกทั่วไปของกลุ่มเกมแล้ว ดูจากแรงก์และชื่อตำแหน่งในกลุ่มแทน",
	"[FIX] ไม่เดาจากชื่อผู้เล่นแล้ว (คนตั้งชื่อว่า Admin / Owner ไม่โดนจับ)",
	"[FIX] ย้ายเซิร์ฟเมื่อเจอแอดมิน: รอ 3 วิแล้วเช็คซ้ำ และย้ายได้ไม่เกิน 1 ครั้ง / 2 นาที ไม่เด้งรัวแล้ว",
	"[NEW] ตั้งแรงก์ขั้นต่ำ, เพิ่มกลุ่มทีมงานเอง (Group ID) และหน้าต่าง 'ตรวจแรงก์ทุกคนในเซิร์ฟ'"
})

addPatchLogCard("v3.11 PRO", "Older Update", "NEW", Color3.fromRGB(255, 61, 187), {
	"[NEW] Player ESP แบบละเอียด: หลอดเลือดสีเขียว→แดง, เลือดจริง, ระยะ, ความสูงต่างจากเรา, @ชื่อ, ทีม, ของที่ถือ, สถานะ",
	"[NEW] ระดับละเอียดสุด: อายุบัญชี, ป้ายเพื่อน/ทีมงาน/บัญชีใหม่/เร็วผิดปกติ, หันมาทางเรา, Leaderstats",
	"[NEW] ตั้งระยะแสดงรายละเอียด (ไกลกว่านี้เหลือแบบย่อ) และระยะ ESP สูงสุด + เปิด/ปิดพื้นหลังป้าย",
	"[PERF] ข้อความ ESP อัปเดต 5 ครั้ง/วิ และเช็คการบัง 10 ครั้ง/วิ (เดิมทุกเฟรม) ลื่นขึ้นเมื่อคนเยอะ"
})

addPatchLogCard("v3.10 PRO", "Older Update", "NEW", Color3.fromRGB(255, 175, 25), {
	"[NEW] Move → Quick Bar: ปุ่มลอยบนจอสูงสุด 6 ปุ่ม แตะเปิด/ปิดเมนูได้ทันที ลากย้ายได้ ไม่ตกขอบจอ",
	"[NEW] Auto → ชุดเมนูสำเร็จรูป: โหมดฟาร์ม / สำรวจ / AFK ปลอดภัย / ลื่นสุด + บันทึกชุดของคุณเองจากเมนูที่เปิดอยู่",
	"[NEW] Auto → กฎอัตโนมัติ 'ถ้า… แล้ว…' 9 เงื่อนไข × 10 การกระทำ ตั้งได้ 20 กฎ",
	"[CHANGE] เอาป้าย 'DC in' ออกจากการ์ดสถานะ (มี Built-in Anti-AFK แล้ว) ป้ายเวลาเล่นกว้างเต็มแถว"
})

addPatchLogCard("v3.9.1 PRO", "Older Update", "FIX", Color3.fromRGB(120, 230, 90), {
	"[FIX] Macro เล่นซ้ำแบบ 'เดินจริง': ตัวละครก้าวขาเดินตามปกติ ไม่ยืนตรงไหลเหมือนผีแล้ว",
	"[NEW] Macro อัดจังหวะกระโดดด้วย ตอนเล่นจะกระโดดตามจังหวะเดิม + กระโดดช่วยเมื่อต้องขึ้นที่สูง",
	"[NEW] เลือกโหมดเล่นซ้ำได้: เดินจริง (เนียน) / ลอยตามเฟรม (แม่นยำ แบบเดิม)",
	"[FIX] ระหว่างเล่น Macro แบบเดินจริง Walk Speed / TP Walk จะพักชั่วคราว และคืนค่าเมื่อจบ"
})

addPatchLogCard("v3.9 PRO", "Older Update", "NEW", Color3.fromRGB(0, 210, 255), {
	"[NEW] ปุ่ม ● ข้างช่องค้นหา: แดชบอร์ด 'เปิดอยู่ตอนนี้' ดู/ปิด/ไปที่เมนูที่เปิดอยู่ทั้งหมดในหน้าเดียว",
	"[NEW] Point → เครื่องมือตำแหน่ง: Undo TP ย้อนจุดก่อนวาร์ป 10 ครั้ง, Trail เส้นทางที่เดินผ่าน, ไม้บรรทัดวัดระยะ (จุดถึงจุด / จากตัวเราแบบสด)",
	"[NEW] Tools: การ์ดข้อมูลผู้เล่นละเอียด (อายุบัญชี วันสร้าง ทีม ระยะ ทิศ เลือด ของที่ถือ Leaderstats) + คัดลอกลิงก์โปรไฟล์",
	"[NEW] Auto: Macro ปรับความเร็ว 0.5x-3x ระหว่างเล่นได้ และเล่นนุ่มขึ้น • Route เลือกจุด/เรียงลำดับเอง + โหมดวนรอบ/ไป-กลับ/สุ่ม"
})

addPatchLogCard("v3.8 PRO", "Older Update", "NEW", Color3.fromRGB(120, 230, 90), {
	"[NEW] Server: รันสคริปต์ซ้ำอัตโนมัติหลังย้ายเซิร์ฟ (มีสวิตช์เปิด/ปิด ใส่ลิงก์/ไฟล์/โค้ดได้) + เตือน Ping สูง / FPS ต่ำ + ย้ายเซิร์ฟเมื่อ Ping สูงนาน",
	"[NEW] Util: ปุ่มรีเซ็ตตัวละคร (แตะ 2 ครั้ง) + แจ้งเตือนเพื่อนเข้า/ออกเซิร์ฟ",
	"[NEW] Visual: ปลดล็อก FPS (ทำงานร่วมกับ Battery Saver ได้)",
	"[NEW] Earn: กราฟรายได้ต่อนาที 60 นาทีล่าสุด + บันทึกรายได้ลงไฟล์ 30 รอบ ดูย้อนหลัง/คัดลอก CSV ได้",
	"[NEW] Set: โหมดกะทัดรัด และสลับภาษา ไทย / English (ชื่อเมนู หมวด ปุ่ม ป้าย)"
})

addPatchLogCard("v3.7 PRO", "Older Update", "FIX", Color3.fromRGB(255, 175, 25), {
	"[NEW] ระบบสลับเมนู: เปิดเมนูที่ทำงานชนกัน อีกตัวจะถูกปิดให้อัตโนมัติพร้อมบอกเหตุผล (11 คู่)",
	"[NEW] คู่ที่สลับกัน: Fly↔Air Walk, God Mode↔Low HP, X-Ray↔Extreme Booster, Click Delete↔Inspector, SpinBot↔Fly, Noclip↔Wall Climb, Walk Speed↔TP Walk, Route↔Auto Collect↔Macro, Freecam↔Spectate",
	"[FIX] Click Delete บนมือถือ: ลากหมุนกล้องไม่ลบของแล้ว และลบตรงจุดที่แตะจริง (เดิมเลื่อนขึ้นไปเล็กน้อย)",
	"[FIX] Air Walk: ตัวละครยืน/เดิน/กระโดดบนพื้นล่องหนได้ปกติ และ Anti-Void จำจุดบนพื้นนี้ได้",
	"[FIX] Config เก่าที่บันทึกคู่ชนกันไว้ว่าเปิดทั้งคู่ จะปิดตัวหลังให้ตอนเปิดสคริปต์"
})

addPatchLogCard("v3.6 PRO", "Older Update", "NEW", Color3.fromRGB(0, 210, 255), {
	"[NEW] Move: Air Walk (ปุ่ม ▲▼ ปรับระดับ), Wall Climb, Anti-Void กันตกแมพ",
	"[NEW] Util: Object Inspector แตะวัตถุดูข้อมูล + ส่งชื่อไป Object ESP / Auto Collect / Auto Interact",
	"[NEW] Util: Low HP Escape, ตั้งเวลาออกเกม, ออกเกมเมื่อถึงเป้า Earn (ไม่ชนกับ Auto Rejoin), ประวัติแจ้งเตือน",
	"[NEW] Visual: Unlock Zoom, Remove Fog / Blur, Minimap เรดาร์หมุนตามกล้อง, Hide Game UI (ไม่ซ่อนจอยมือถือ)"
})

addPatchLogCard("v3.5 PRO", "Older Update", "FIX", Color3.fromRGB(255, 120, 60), {
	"[FIX] หน้าต่างหลัก (ทั้งตอนพับและกาง) และหน้าต่างเครื่องมือทุกอัน ลากออกนอกจอไม่ได้แล้ว",
	"[FIX] ตำแหน่งที่จำไว้ถ้าหลุดจอ จะถูกดึงกลับทันทีตอนเปิดสคริปต์ และเช็คใหม่ทุกครั้งที่หมุนจอ/พับ/กาง",
	"[NEW] ปุ่มลอย Show Menu ดูดติดขอบซ้าย/ขวาที่ใกล้ที่สุดเมื่อปล่อยนิ้ว",
	"[NEW] Set → ขนาด UI: ปุ่ม 📍 รีเซ็ตตำแหน่งหน้าต่าง • PC กด Home ได้ทันที"
})

addPatchLogCard("v3.4 PRO", "Older Update", "UPDATE", Color3.fromRGB(255, 200, 40), {
	"[NEW] ช่องค้นหาเมนูด้านบน พิมพ์แล้วเจอเมนูจากทุกแท็บ กดเพื่อกระโดดไปหา หรือกด ON/OFF ได้จากผลค้นหาเลย",
	"[NEW] เมนูโปรด: กดค้างที่เมนูไหนก็ได้ ~0.6 วิ หรือกด ☆ ในผลค้นหา เมนูจะมาอยู่ในหมวด ⭐ บนสุดของแท็บ Move",
	"[NEW] ปุ่ม ⛔ ปิดหมด (แตะ 2 ครั้ง) ปิดทุกฟีเจอร์ในครั้งเดียว • PC กด End = ปิดหมด + ซ่อนเมนู",
	"[NEW] แท็บ 💰 Earn: นับรายได้, เฉลี่ยต่อชั่วโมง, อัตรา 5 นาทีล่าสุด, ตั้งเป้าหมาย + เวลาที่จะถึง, HUD ลอยบนจอ",
	"[NEW] Point: Waypoint ESP แสดงจุดในโลก + หมวด 💀 กลับจุดตาย (กดเอง/อัตโนมัติ)",
	"[NEW] Server: Server Browser เลือกเซิร์ฟเองจากรายการ เรียงตามคน/Ping ได้",
	"[NEW] Visual: X-Ray ปรับความใสได้, Crosshair 4 แบบ 4 สี, Streamer Mode ซ่อนชื่อเรา"
})

addPatchLogCard("v3.3 PRO", "Older Update", "UPDATE", Color3.fromRGB(0, 230, 160), {
	"[UI] ทุกแท็บแบ่งหมวดแบบพับ/กางได้: Move, Util, Visual, Point, Tools, Auto, Server, Set และ Log",
	"[UI] หัวหมวดมีป้ายบอกสถานะ เช่น 2 ON, 3 จุด, 2 เมนู, REC/PLAY ของมาโคร, 8/8 ของ Executor",
	"[UI] ปุ่ม 'กางทั้งหมด / พับทั้งหมด' ในแท็บที่มีหลายหมวด และจำสถานะพับ/กางแยกทุกหมวด"
})

addPatchLogCard("v3.2 PRO", "Older Update", "UPDATE", Color3.fromRGB(210, 70, 255), {
	"[UI] แท็บ 👁️ Visual แบ่งเป็น 6 หมวดแบบพับ/กางได้: ESP ผู้เล่น/NPC, หาของ, FPS/ประสิทธิภาพ, แสง/เวลา, กล้อง, ประหยัดแบต",
	"[UI] หัวหมวดแสดงจำนวนเมนูที่เปิดอยู่ (เช่น 2 ON) เห็นได้ทันทีแม้หมวดพับอยู่",
	"[UI] ปุ่ม 'กางทั้งหมด / พับทั้งหมด' ด้านบนแท็บ และจำว่าหมวดไหนกาง/พับไว้ (บันทึกลง Config)"
})

addPatchLogCard("v3.1 PRO", "Older Update", "UPDATE", Color3.fromRGB(0, 240, 200), {
	"[NEW] แท็บ 🤖 Auto: Auto Interact, Auto Collect (Magnet), Auto Equip/Use Tool, Waypoint Route, Macro Recorder",
	"[NEW] ปุ่ม '+ เพิ่มเมนูสคริปต์ของคุณเอง' ในแท็บ Tools - ตั้งชื่อ เลือกไอคอน ใส่ลิงก์ loadstring เองได้ ไม่ต้องแก้สคริปต์",
	"[NEW] Object ESP หาของตามชื่อ, Click Delete ลบสิ่งกีดขวาง (กู้คืนได้), Chat Logger, Admin Detector, Anti-Kick",
	"[NEW] ตรวจความเข้ากันได้ของ executor ในแท็บ Set บอกว่าฟีเจอร์ไหนใช้ได้หรือไม่ได้",
	"[NEW] ธีม: แถบสีเลื่อนได้ 22 สี, สไลเดอร์ผสมสีลงพาแนล (Tint), สีรุ้งวิ่ง, ไฟเรืองหัวสวิตช์, ปุ่มตั้งเป็นค่าเริ่มต้นทุกเกม",
	"[UI] ออกแบบหน้า Battery Saver ใหม่ และทำให้การพับ/กางหน้าต่างลื่นขึ้น",
	"[FIX] แก้สัญลักษณ์ที่ขึ้นเป็นสี่เหลี่ยม (ปุ่ม X, ปุ่ม COPY, ปุ่มลบ Waypoint, ไอคอนใน Pattern) และชื่อเกมอ่านชัดขึ้น"
})

addPatchLogCard("v3.0 PRO", "Older Update", "UPDATE", Color3.fromRGB(0, 195, 255), {
	"[UI] หน้าต่างเครื่องมือทั้ง 5 ออกแบบใหม่ + เปลี่ยนตามธีม: Auto Clicker, Spectate, Stalker, Player Teleport, Vehicle Speed",
	"[UI] รายชื่อผู้เล่นมีรูปโปรไฟล์ ระยะทาง ช่องค้นหา และเครื่องหมายเลือก / Spectate มีปุ่ม ◀ ▶ สลับคน / Auto Clicker นับจำนวนคลิก",
	"[NEW] ลวดลายพื้นหลังเพิ่มเป็น 20 แบบ (เคลื่อนไหว 16 แบบ) เช่น Matrix, Snow, Bubbles, Sakura, Equalizer, Meteor, Orbit",
	"[NEW] ปุ่ม ⓘ ข้างชื่อเมนู แตะเพื่อดูวิธีใช้งานและหลักการทำงานของแต่ละเมนู",
	"[UI] ตัวอักษรชื่อเมนูใหญ่ขึ้น อ่านง่ายขึ้น และหน้าต่างกว้างขึ้นเป็น 330"
})

addPatchLogCard("v2.9 PRO", "Older Update", "UPDATE", Color3.fromRGB(110, 140, 200), {
	"[UI] ออกแบบ Panel ใหม่ทั้งหมดสไตล์ Neo-Glass: การ์ดโค้งมน, ขอบเรืองแสงไล่สีหมุนได้, หัวข้อตัวอักษรเงาวิ่ง",
	"[UI] แท็บแบบ Segmented พร้อมขีดใต้เรืองแสง เลื่อนตามแท็บที่เลือก และหน้าเลื่อนเข้าแบบนุ่ม",
	"[FX] เอฟเฟกต์ระลอกน้ำเมื่อแตะ, สวิตช์ไล่สีพร้อมแถบไฟด้านซ้ายเมื่อเปิด, ปุ่มลัดเด้งได้, หน้าต่างเปิด/ปิดแบบเด้ง",
	"[NEW] Theme Studio ในแท็บ SET: สีหลัก 8 สี + แถบเลือกสีเอง, ความเข้ม-จางพื้นหลัง, Base Theme 5 แบบ",
	"[NEW] Background Pattern 6 แบบ: None / Grid / Dots / Diagonal / Aurora (เคลื่อนไหว) / Stars (กระพริบ)",
	"[UX] แตะได้ทั้งแถวเพื่อเปิด/ปิด (ไม่ต้องเล็งที่สวิตช์) และทุกการตั้งค่าธีมถูกบันทึกอัตโนมัติ"
})

addPatchLogCard("v2.8 PRO", "Older Update", "UPDATE", Color3.fromRGB(110, 140, 200), {
	"[UI] ออกแบบปุ่มลอยใหม่: โลโก้ P ไล่สี, ขอบเรืองแสงหมุนได้, ชื่อสีขาวชัดเจน (เดิมข้อความโดน UIGradient ย้อมจนมองไม่เห็น)",
	"[NEW] FPS Booster 3 ระดับ: FPS Booster / Super / Extreme เลือกได้ทีละระดับ คืนค่าเดิมได้ครบ",
	"[NEW] Player Tracers ในแท็บ Visual: เส้นจากตัวเราไปผู้เล่นอื่นแบบเรียลไทม์ สีตามทีม",
	"[NEW] จดจำแท็บล่าสุด, ตำแหน่งหน้าต่าง/ปุ่มลอย, ความกว้าง, สถานะพับ/ซ่อน และบันทึกอัตโนมัติทุก 3 วินาที"
})

addPatchLogCard("v2.7 PRO", "Older Update", "UPDATE", Color3.fromRGB(110, 140, 200), {
	"[NEW] Config Save/Load: บันทึกค่าทุกอย่าง + Waypoint ลงไฟล์แยกตามเกม และบันทึกอัตโนมัติทุก 10 วินาที",
	"[NEW] แท็บ 🌐 Server: ข้อมูลเซิร์ฟ, Copy Job ID / Join Script, Rejoin, Server Hop และ Join Smallest Server (Built-in)",
	"[NEW] แท็บ 🛠 Set: ปรับขนาด UI, ตั้งปุ่มลัดเปิดเมนูเอง, Save / Reset Config",
	"[NEW] Fly (Built-in) ในแท็บ Move และ Freecam ในแท็บ Visual รองรับทั้ง PC และมือถือ",
	"[NEW] Waypoint เก็บทิศที่หัน, แสดงระยะห่าง, ตัวเลือก Smooth Tween TP",
	"[NEW] Auto Rejoin, แจ้งเตือนผู้เล่นเข้า/ออก, แจ้งเตือนก่อนโดนเตะ AFK, ปุ่ม 📍 TAP TP สำหรับมือถือ",
	"[NEW] Battery Saver ปิดเรนเดอร์ 3D + จำกัด FPS และแสดงอัตราได้ Stats ต่อชั่วโมง",
	"[FIX] Vehicle Speed: ช่องกรอกแสดง 10 แต่ค่าจริงคือ 350 / Memory leak ของ Resize, Player Teleport, Spectate, Bot ESP",
	"[OPT] Bot ESP สแกนเฉพาะ Humanoid ลดอาการกระตุกในแมพใหญ่",
	"[SAFE] ลบ Anti AFK / Server Hop ที่โหลดโค้ดจากเว็บภายนอก แทนด้วยระบบในตัว (Fly GUI V3 ยังอยู่ในแท็บ Tools)",
	"[FIX] แก้สคริปต์รันไม่ติดบน Delta: จำนวน local เกินลิมิต 200 ของ Luau (แยก scope ด้วย do...end)"
})

addPatchLogCard("v2.6 PRO", "Older Update", "UPDATE", Color3.fromRGB(110, 140, 200), {
	"[NEW] เพิ่มปุ่ม '+ Add New Waypoint' ในหมวด Point สำหรับเพิ่มจุดวาร์ปได้ไม่จำกัดพร้อมปุ่มลบแยกแต่ละจุด",
	"[NEW] เพิ่มเครื่องมือ 🎥 Spectate Player ในหมวด Tools พร้อมช่อง Search ค้นหาชื่อผู้เล่นและรายการเลื่อนดู",
	"[UI] ย้ายสวิตช์ FPS / Ping Monitor จากหมวด Tools ไปยังหมวด Visual เพื่อความสะดวกในการใช้งาน"
})

addPatchLogCard("v2.5 PRO", "Older Update", "MAJOR", Color3.fromRGB(110, 140, 200), {
	"[UI] อัปเกรดดีไซน์ใหม่เป็น Cyber-Glassmorphism พร้อมกรอบสีเปลี่ยนตามหมวดหมู่แท็บ",
	"[UI] เปลี่ยนปุ่ม ON/OFF แบบเดิมเป็น Animated Pill Switches เลื่อนซ้าย-ขวาอย่างนุ่มนวล",
	"[UI] เพิ่มปุ่มลอย '⚡ Show Menu' ดีไซน์แคปซูลเรืองแสง และแยกปุ่มพับหน้าต่าง '-' ออกจากปุ่มซ่อนเมนู",
	"[NEW] เพิ่มระบบ Toast Notification มุมขวาล่าง แจ้งเตือนสถานะการทำงานแบบเรียลไทม์",
	"[NEW] เพิ่มระบบ Gravity Control (ปรับแรงโน้มถ่วง), Click TP (Ctrl+Click) และ Time of Day Changer",
	"[OPT] อัปเกรดระบบ Player ESP และ Bot ESP ให้แสดงเปอร์เซ็นต์เลือด [HP%] บนหัวเป้าหมาย"
})

addPatchLogCard("v2.0", "Core Build", "CORE", Color3.fromRGB(160, 175, 200), {
	"[NEW] ระบบ Battery Saver Overlay พร้อมตัวจับเวลาและคำนวณส่วนต่าง Leaderstats อัตโนมัติ",
	"[NEW] เพิ่มระบบ Bot ESP แยกสีอัตโนมัติ และ Raycast Occlusion เช็ควัตถุบังสายตา"
})

end

-- สลับไปยังแท็บแรกเริ่ม
switchTab("move")
task.spawn(function()
	task.wait(0.08)
	adjustPanelHeight(false)
	sendNotification("Phumipad Pro v3.20.1", "เลือกรูปแบบเมนูได้: Side Rail • Tile Grid • ไอคอนล้วน • แบบเดิม", Color3.fromRGB(0, 225, 255))
	if configLoaded then
		sendNotification("Config Loaded", "โหลดค่าที่บันทึกไว้ของเกมนี้แล้ว", Color3.fromRGB(0, 210, 130))
	end
end)

-- =========================================================================
-- ============ v3.19: จัดหมวดหมู่ใหม่ • นับเมนู • สีหัวหมวด ===================
--  ย้ายหมวด/เมนูหลังสร้างหน้าต่างเสร็จ (ไม่ย้ายก้อนโค้ด) • แก้ผังได้ที่ตาราง LAYOUT
-- =========================================================================
do
	tabColors.farm = Color3.fromRGB(255, 140, 40)
	tabColors.safe = Color3.fromRGB(255, 80, 100)
	local farmPage = registerTab("farm", "Farm", "🏭", false)
	UI.sectionControls(farmPage)
	local safePage = registerTab("safe", "Safe", "🛡", false)
	UI.sectionControls(safePage)

	-- ลำดับแท็บ (util ถูกยุบ ของในนั้นย้ายไปแท็บอื่นหมดแล้ว)
	local TAB_ORDER = {"move", "points", "visual", "auto", "farm", "safe", "earn", "server", "tools", "settings", "logs"}
	-- หมวดของแต่ละแท็บ เรียงจากบนลงล่าง
	local LAYOUT = {
		move = {"move_fav", "move_speed", "move_jump", "move_fly", "move_extra", "util_char"},
		points = {"wp_set", "wp_list", "vis_map", "auto_path", "wp_tools", "wp_death"},
		visual = {"esp", "obj", "vis_xray", "light", "cam", "visual_hud"},
		auto = {"auto_interact", "auto_collect", "auto_tool", "auto_guiclick", "auto_sniper", "auto_inventory"},
		farm = {"auto_farm", "auto_discover", "auto_route", "auto_macro", "auto_shop", "auto_plan", "auto_rules", "auto_presets", "auto_profile"},
		safe = {"auto_safety", "util_afk", "util_safe", "vis_stream"},
		earn = {"earn_live", "earn_goal", "earn_hud", "earn_heat", "earn_discord", "earn_log"},
		server = {"server_info", "server_hop", "tools_player", "server_sniper", "server_reexec", "server_health"},
		tools = {"tools_general", "tools_custom", "tools_ext"},
		settings = {"move_qb", "set_color", "set_sechead", "set_theme", "set_fx", "set_ui", "perf", "saver", "set_exec", "set_config"}
	}
	-- เมนูเดี่ยวที่ย้ายไปอยู่หมวดอื่น
	local ROW_MOVES = {
		["Instant Interact"] = "auto_interact",
		["Click TP (Ctrl+Click / Tap TP)"] = "wp_tools",
		["Click Delete (Alt+คลิก / แตะ บนมือถือ)"] = "tools_general",
		["กู้คืนวัตถุที่ลบไปทั้งหมด"] = "tools_general",
		["Object Inspector (แตะวัตถุดูข้อมูล)"] = "tools_general",
		["ประวัติแจ้งเตือน"] = "tools_general",
		["Notify Player Join / Leave"] = "tools_player",
		["แจ้งเตือนเพื่อนเข้าเซิร์ฟ"] = "tools_player",
		["ดูเพื่อนที่อยู่ในเซิร์ฟนี้"] = "tools_player",
		["Chat Logger"] = "tools_player",
		["จุดสำคัญในแมพ (ร้าน • NPC • จุดเกิด • พอร์ทัล)"] = "vis_map"
	}
	local RENAME = {
		tools_player = "ผู้เล่นในเซิร์ฟ (ดู / ติดตาม / แจ้งเตือน)",
		util_afk = "Anti-AFK / กันหลุด",
		vis_map = "แผนที่ / เรดาร์ / นำทาง",
		util_world = "โต้ตอบ / ลบของ"
	}

	-- ---------- สีหัวหมวด (ตั้งค่าได้ใน Set) ----------
	local shSec = UI.section(tabItems.settings.page, "set_sechead", "🏷", "สีหัวหมวด (แยกหมวดให้ชัด)", nil)
	addToggleRow(shSec, "แยกสีหัวหมวด", state.secHeadOn ~= false, function(_, render)
		state.secHeadOn = not (state.secHeadOn ~= false)
		render(state.secHeadOn)
		UI.paintAllSecHeads()
	end)
	local shLbl = addSectionLabel(shSec, "")
	local function shText()
		local k = tostring(state.secHeadColor or "accent")
		shLbl.Text = "สีหัวหมวด: " .. ((k == "accent") and "ตามสีหลัก" or (k == "tab") and "สีต่างกันตามแท็บ" or k)
	end
	shText()
	addPresetChips(shSec, {"ตามสีหลัก", "ตามแท็บ"}, function(v)
		state.secHeadColor = (v == "ตามสีหลัก") and "accent" or "tab"
		shText()
		UI.paintAllSecHeads()
	end)
	local names = {}
	for _, c in ipairs(UI.SEC_HEAD_COLORS) do table.insert(names, c[1]) end
	UI.H.chipsIn(shSec, names, function(v)
		state.secHeadColor = v
		shText()
		UI.paintAllSecHeads()
	end)
	UI.inputRow(shSec, "ความเข้มสีหัวหมวด (%)", state.secHeadAlpha, function(v)
		state.secHeadAlpha = math.clamp(math.floor(v), 5, 100)
		UI.paintAllSecHeads()
	end)
	UI.hintLabel(shSec, "หัวหมวดจะมีพื้นสี + แถบสีด้านซ้าย ทำให้แยกออกจากเมนูเปิด/ปิดได้ทันที • 'ตามแท็บ' = แต่ละแท็บสีไม่ซ้ำกัน")

	-- ---------- ย้ายหมวด / เมนู ----------
	local function findHolder(key)
		for _, data in pairs(tabItems) do
			local h = data.page:FindFirstChild("Section_" .. key)
			if h then return h end
		end
		return nil
	end
	local function innerOf(key)
		local h = findHolder(key)
		local body = h and h:FindFirstChild("Body")
		return body and body:FindFirstChild("Inner")
	end
	for name, key in pairs(ROW_MOVES) do
		local e = UI.findEntry(name)
		local inner = innerOf(key)
		if e and inner then pcall(function() e.row.Parent = inner end) end
	end
	for key, title in pairs(RENAME) do
		local sec = UI.sectionByKey and UI.sectionByKey[key]
		local h = findHolder(key)
		if sec and h then
			for _, d in ipairs(h:GetDescendants()) do
				if d:IsA("TextLabel") and d.Text == sec.title then d.Text = title break end
			end
			sec.title = title
		end
	end
	for tabId, keys in pairs(LAYOUT) do
		local data = tabItems[tabId]
		if data then
			local page = data.page
			local firstOld = math.huge
			for i, key in ipairs(keys) do
				local h = findHolder(key)
				if h then
					if h.Parent == page then firstOld = math.min(firstOld, h.LayoutOrder) end
					h.Parent = page
					h.LayoutOrder = -100000 + i
					local sec = UI.sectionByKey and UI.sectionByKey[key]
					if sec then sec.page = page end
				end
			end
			-- แถว "กางทั้งหมด / พับทั้งหมด" และของที่อยู่บนสุดเดิม ให้อยู่บนสุดต่อไป
			for _, ch in ipairs(page:GetChildren()) do
				if ch:IsA("GuiObject") and string.sub(ch.Name, 1, 8) ~= "Section_" and ch.LayoutOrder <= firstOld then
					ch.LayoutOrder = -200000 + ch.LayoutOrder % 1000
				end
			end
		end
	end
	-- หมวดที่ว่างแล้ว -> ซ่อน
	local wi = innerOf("util_world")
	if wi then
		local left = 0
		for _, ch in ipairs(wi:GetChildren()) do if ch:IsA("GuiObject") then left = left + 1 end end
		if left == 0 then findHolder("util_world").Visible = false end
	end
	-- ลำดับแท็บ + ซ่อนแท็บ Util
	for i, id in ipairs(TAB_ORDER) do
		if tabItems[id] then tabItems[id].button.LayoutOrder = i end
	end
	if tabItems.util then
		local leftover = 0
		for _, ch in ipairs(tabItems.util.page:GetChildren()) do
			if ch:IsA("GuiObject") and string.sub(ch.Name, 1, 8) == "Section_" and ch.Visible then leftover = leftover + 1 end
		end
		if leftover == 0 then tabItems.util.button.Visible = false end
		if state.uiActiveTab == "util" then state.uiActiveTab = "move" end
	end
	UI.paintAllSecHeads()
	table.insert(UI.onApply, function() pcall(UI.paintAllSecHeads) end)

	-- ---------- นับเมนูบนหัวหน้าต่าง ----------
	function UI.menuCount(tabId)
		local seen, total, inTab = {}, 0, 0
		for _, e in ipairs(UI.rows) do
			if e.name and not seen[e.name] and UI.isLive(e) then
				local t = UI.rowPath(e.row)
				if t and tabItems[t] and tabItems[t].button.Visible then
					seen[e.name] = true
					total = total + 1
					if t == tabId then inTab = inTab + 1 end
				end
			end
		end
		return total, inTab
	end
	function UI.updateSubtitle()
		if not subTitle then return end
		local total, inTab = UI.menuCount(activeTabId)
		local en = state.lang == "EN"
		subTitle.Text = string.format(en and "v3.20.1 • %d menus (tab %d) • %s" or "v3.20.1 • %d เมนู (แท็บนี้ %d) • %s", total, inTab, tostring(state.menuKey))
	end
	task.spawn(function()
		local last = nil
		while scriptAlive do
			if f.Visible then
				local key = tostring(activeTabId) .. tostring(state.menuKey) .. tostring(state.lang) .. #UI.rows
				if key ~= last or math.random() < 0.1 then
					last = key
					pcall(UI.updateSubtitle)
				end
			end
			task.wait(1)
		end
	end)
end

-- =========================================================================
-- ============ v3.20: รูปแบบการแสดงผลเมนู (เลือกได้ใน Set) =================
--  ตำแหน่งแท็บ: แถบบน / แถบข้าง / ไอคอนข้าง / ตาราง
--  รูปแบบเมนู: รายการ (เดิม) / กลุ่ม (แบบ B) / การ์ดตาราง (แบบ C)
--  ทุกอย่างเปลี่ยนตอนรัน เก็บค่าเดิมไว้ สลับกลับได้ทันที
-- =========================================================================
do
	local ORIG = setmetatable({}, {__mode = "k"})
	local touched = setmetatable({}, {__mode = "k"})
	local syncConns = {}
	local function save(inst, props)
		local o = ORIG[inst]
		if not o then o = {}; ORIG[inst] = o end
		for _, p in ipairs(props) do
			if o[p] == nil then
				local ok, v = pcall(function() return inst[p] end)
				if ok then o[p] = (v == nil) and false or v end
			end
		end
		touched[inst] = true
	end
	local function set(inst, props)
		local names = {}
		for k in pairs(props) do table.insert(names, k) end
		save(inst, names)
		for k, v in pairs(props) do pcall(function() inst[k] = v end) end
	end

	-- คืนทุกอย่างเป็นแบบเดิม
	local function revertAll()
		for _, c in ipairs(syncConns) do pcall(function() c:Disconnect() end) end
		syncConns = {}
		for inst, o in pairs(ORIG) do
			for p, v in pairs(o) do pcall(function() inst[p] = v end) end
		end
		ORIG = setmetatable({}, {__mode = "k"})
		for _, d in ipairs(f:GetDescendants()) do
			if d.Name == "PPDivider" or d.Name == "PPGroupCorner" or d.Name == "PPGroupStroke" or d.Name == "PPTileLabel"
				or d.Name == "PPHeadLine" or d.Name == "PPGridLayout" then
				d:Destroy()
			end
		end
		-- สีจากธีมของสิ่งที่เคยแก้ -> ให้ธีมทาสีใหม่
		local any = next(touched) ~= nil
		if any then
			for _, e in ipairs(UI.reg) do
				if e[1] and touched[e[1]] then pcall(UI.applyOne, e) end
			end
		end
		touched = setmetatable({}, {__mode = "k"})
	end

	-- ---------- ตำแหน่งแท็บ ----------
	local TOP_W = f.Size.X.Offset
	local function applyTabPos(mode)
		local list = tabBar:FindFirstChildOfClass("UIListLayout")
		local pad = tabBar:FindFirstChildOfClass("UIPadding")
		UI.contentTop, UI.minPanelH, UI.tabRailMode = nil, nil, nil
		UI.tabUnderOn, UI.tabUnderOff = nil, nil
		if mode == "top" then return end
		local cam = Workspace.CurrentCamera
		local maxW = cam and (cam.ViewportSize.X * 0.94 / math.max(UI.mainScale.Scale, 0.1)) or 420
		if mode == "rail" or mode == "icon" then
			local railW = (mode == "rail") and 74 or 52
			set(f, {Size = UDim2.new(0, math.floor(math.min(TOP_W + railW - 6, maxW)), 0, f.Size.Y.Offset)})
			set(tabBar, {Position = UDim2.new(0, 8, 0, 60), Size = UDim2.new(0, railW, 1, -68),
				ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y})
			if list then set(list, {FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Top, Padding = UDim.new(0, 4)}) end
			if pad then set(pad, {PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5)}) end
			set(scroll, {Position = UDim2.new(0, railW + 10, 0, 60), Size = UDim2.new(1, -(railW + 10), 1, -60)})
			for id, data in pairs(tabItems) do
				local b = data.button
				local text = b:GetAttribute("PPTabText") or b.Text
				b:SetAttribute("PPTabText", text)
				local emoji, name = string.match(text, "^(%S+)%s+(.+)$")
				local tp = b:FindFirstChildOfClass("UIPadding")
				if tp then set(tp, {PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2)}) end
				if mode == "rail" then
					set(b, {AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, 0, 0, 52), TextWrapped = true, TextSize = 10.5,
						Text = emoji and (emoji .. "\n" .. name) or text})
				else
					set(b, {AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, 0, 0, 42), TextSize = 18, Text = emoji or text})
				end
				set(data.underline, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0)})
			end
			UI.contentTop = 60
			UI.minPanelH = 470
			UI.tabRailMode = true
			UI.tabUnderOn = UDim2.new(0, 3, 0.6, 0)
			UI.tabUnderOff = UDim2.new(0, 3, 0, 0)
		elseif mode == "grid" then
			local n = 0
			for _, data in pairs(tabItems) do if data.button.Visible then n = n + 1 end end
			local cols = 4
			local rows = math.ceil(n / cols)
			local h = rows * 36 + (rows - 1) * 4 + 8
			if list then
				save(list, {"Parent"})
				list.Parent = nil -- เอา layout แนวนอนออกก่อน ไม่งั้นชนกับตาราง
			end
			local g = Instance.new("UIGridLayout")
			g.Name = "PPGridLayout"
			g.CellSize = UDim2.new(1 / cols, -4, 0, 36)
			g.CellPadding = UDim2.new(0, 4, 0, 4)
			g.SortOrder = Enum.SortOrder.LayoutOrder
			g.HorizontalAlignment = Enum.HorizontalAlignment.Center
			g.Parent = tabBar
			if pad then set(pad, {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4)}) end
			set(tabBar, {Size = UDim2.new(1, -20, 0, h), ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.None})
			set(scroll, {Position = UDim2.new(0, 0, 0, 60 + h + 6), Size = UDim2.new(1, 0, 1, -(60 + h + 6))})
			for _, data in pairs(tabItems) do
				local tp = data.button:FindFirstChildOfClass("UIPadding")
				if tp then set(tp, {PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2)}) end
				set(data.button, {AutomaticSize = Enum.AutomaticSize.None, TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd})
			end
			UI.contentTop = 60 + h + 6
		end
	end

	-- ---------- หาส่วนประกอบของแถว ----------
	local function rowKinds()
		local map = {}
		for _, e in ipairs(UI.rows) do
			if e.row then map[e.row] = e.kind end
		end
		return map
	end
	local function mainLabel(row)
		local best = nil
		for _, ch in ipairs(row:GetChildren()) do
			if ch:IsA("TextLabel") and ch.Text ~= ">" and ch.Name ~= "PPTileLabel" then
				if not best or ch.Size.X.Scale > best.Size.X.Scale or ch.AbsoluteSize.X > best.AbsoluteSize.X then best = ch end
			end
		end
		return best
	end
	local function secParts(sec)
		local holder = sec.head and sec.head.Parent
		local body = holder and holder:FindFirstChild("Body")
		local inner = body and body:FindFirstChild("Inner")
		local guide = nil
		if body then
			for _, ch in ipairs(body:GetChildren()) do
				if ch:IsA("Frame") and ch ~= inner then guide = ch end
			end
		end
		return holder, body, inner, guide
	end

	-- การ์ดตาราง: แปลงแถวสวิตช์/ปุ่มเครื่องมือเป็นช่องครึ่งกว้าง
	local function makeTile(row, kind)
		local lbl = mainLabel(row)
		if not lbl then return end
		set(row, {Size = UDim2.new(0.5, -3, 0, 78)})
		set(lbl, {Visible = false})
		local info = row:FindFirstChild("InfoButton")
		if info then set(info, {Visible = false}) end
		local tl = Instance.new("TextLabel")
		tl.Name = "PPTileLabel"
		tl.BackgroundTransparency = 1
		tl.Text = lbl.Text
		tl.Font = lbl.Font
		tl.TextSize = 12.5
		tl.TextWrapped = true
		tl.TextXAlignment = Enum.TextXAlignment.Left
		tl.TextYAlignment = Enum.TextYAlignment.Top
		tl.TextColor3 = lbl.TextColor3
		tl.ZIndex = lbl.ZIndex
		tl:SetAttribute("PPNoTheme", true)
		table.insert(syncConns, lbl:GetPropertyChangedSignal("Text"):Connect(function() tl.Text = lbl.Text end))
		if kind == "tool" then
			tl.Position = UDim2.new(0, 46, 0, 8)
			tl.Size = UDim2.new(1, -52, 0, 44)
			for _, ch in ipairs(row:GetChildren()) do
				if ch:IsA("Frame") and ch.Size.X.Offset == 32 then set(ch, {Position = UDim2.new(0, 8, 0, 8)}) end
				if ch:IsA("TextLabel") and ch.Text == ">" then set(ch, {Position = UDim2.new(1, -26, 1, -28), Size = UDim2.new(0, 20, 0, 24)}) end
			end
		else
			tl.Position = UDim2.new(0, 10, 0, 8)
			tl.Size = UDim2.new(1, -18, 0, 40)
			for _, ch in ipairs(row:GetChildren()) do
				if ch:IsA("TextButton") and ch.Size.X.Offset == 46 then set(ch, {Position = UDim2.new(1, -54, 1, -32)}) end
			end
		end
		tl.Parent = row
	end

	local function styleSection(sec, style, kinds)
		local holder, body, inner, guide = secParts(sec)
		if not inner then return end
		local il = inner:FindFirstChildOfClass("UIListLayout")
		local ip = inner:FindFirstChildOfClass("UIPadding")
		local c = UI.secHeadColor and UI.secHeadColor(sec) or UI.accent()
		-- หัวหมวด
		if style == "group" then
			set(sec.head, {BackgroundTransparency = 1})
			local hs = sec.head:FindFirstChildOfClass("UIStroke")
			if hs then set(hs, {Enabled = false}) end
			if sec.titleLbl then set(sec.titleLbl, {TextColor3 = c}) end
			local line = Instance.new("Frame")
			line.Name = "PPHeadLine"
			line.BorderSizePixel = 0
			line.Size = UDim2.new(1, -52, 0, 1)
			line.Position = UDim2.new(0, 44, 1, -5)
			line.BackgroundColor3 = c
			line.BackgroundTransparency = 0.45
			line:SetAttribute("PPNoTheme", true)
			line.Parent = sec.head
		elseif style == "tile" and sec.titleLbl then
			set(sec.titleLbl, {TextColor3 = Color3.fromRGB(255, 255, 255)})
		end
		-- เนื้อหาในหมวด
		if style == "group" then
			if guide then set(guide, {Visible = false}) end
			if il then set(il, {Padding = UDim.new(0, 0)}) end
			if ip then set(ip, {PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3)}) end
			set(inner, {BackgroundColor3 = UI.color("surface"), BackgroundTransparency = 0.12})
			local gc = Instance.new("UICorner")
			gc.Name = "PPGroupCorner"
			gc.CornerRadius = UDim.new(0, 14)
			gc.Parent = inner
			local gs = Instance.new("UIStroke")
			gs.Name = "PPGroupStroke"
			gs.Color = UI.color("stroke")
			gs.Transparency = 0.3
			gs.Parent = inner
			for _, row in ipairs(inner:GetChildren()) do
				-- แถวที่มี layout ข้างใน (เช่น แถวชิปเลือกค่า) ห้ามใส่เส้นคั่น ไม่งั้นเส้นไปแย่งที่ชิปจนตกขอบ
				local hasLayout = row:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil
				if row:IsA("Frame") and row:GetAttribute("PPBaseH") and not hasLayout then
					set(row, {BackgroundTransparency = 1})
					local st = row:FindFirstChildOfClass("UIStroke")
					if st then set(st, {Enabled = false}) end
					local d = Instance.new("Frame")
					d.Name = "PPDivider"
					d.BorderSizePixel = 0
					d.Size = UDim2.new(1, -20, 0, 1)
					d.Position = UDim2.new(0, 10, 1, -1)
					d.BackgroundColor3 = UI.color("stroke")
					d.BackgroundTransparency = 0.35
					d:SetAttribute("PPNoTheme", true)
					d.Parent = row
				end
			end
		elseif style == "tile" then
			if not il or not pcall(function() local _ = il.Wraps end) then return end -- Roblox รุ่นเก่าไม่มี Wraps
			set(il, {FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 6)})
			for _, row in ipairs(inner:GetChildren()) do
				local k = kinds[row]
				if row:IsA("Frame") and (k == "toggle" or k == "tool") then makeTile(row, k) end
			end
		end
	end

	-- แถวใหม่ที่เพิ่มเข้ามาทีหลัง (เช่น เมนูโปรด) ให้แต่งตามรูปแบบด้วย
	local hooked = setmetatable({}, {__mode = "k"})
	local pending = false
	local function queueRestyle()
		if pending then return end
		pending = true
		task.delay(0.3, function()
			pending = false
			if (state.uiRowStyle or "list") ~= "list" then pcall(UI.applyMenuLayout, true) end
		end)
	end

	local busy = false
	function UI.applyMenuLayout(rowsOnly)
		if busy then return end
		busy = true
		local ok, err = pcall(function()
			revertAll()
			local tabPos = state.uiTabPos or "top"
			local style = state.uiRowStyle or "list"
			applyTabPos(tabPos)
			local kinds = rowKinds()
			for _, sec in ipairs(UI.sections or {}) do
				if sec.head and sec.head.Parent then
					pcall(UI.paintSecHead, sec)
					if style ~= "list" then styleSection(sec, style, kinds) end
					local _, _, inner = secParts(sec)
					if inner and not hooked[inner] then
						hooked[inner] = true
						inner.ChildAdded:Connect(function(ch)
							if not busy and ch:IsA("Frame") and ch:GetAttribute("PPBaseH") then queueRestyle() end
						end)
					end
				end
			end
			if state.compactMode then
				for _, sec in ipairs(UI.sections or {}) do
					local _, _, inner = secParts(sec)
					if inner and style == "group" then
						local il = inner:FindFirstChildOfClass("UIListLayout")
						if il then il.Padding = UDim.new(0, 0) end
					end
				end
			end
		end)
		busy = false
		if not ok then
			warn("[Phumipad Layout]: " .. tostring(err))
			state.uiTabPos, state.uiRowStyle = "top", "list"
			pcall(revertAll)
		end
		pcall(paintTabs, true)
		adjustPanelHeight(true)
		task.delay(0.35, function() pcall(clampGuiToScreen, f, 6) end) -- กันหน้าต่างหลุดขอบจอหลังเปลี่ยนขนาด
		if activeTabId and tabItems[activeTabId] then
			task.defer(function() pcall(switchTab, activeTabId) end)
		end
	end

	-- โหมดกะทัดรัดเปลี่ยนความสูงแถว -> แต่งรูปแบบใหม่ตามหลัง
	local origCompact = UI.applyCompact
	UI.applyCompact = function(...)
		origCompact(...)
		if (state.uiRowStyle or "list") ~= "list" then pcall(UI.applyMenuLayout, true) end
	end
	table.insert(UI.onApply, function()
		if not busy and ((state.uiRowStyle or "list") ~= "list" or (state.uiTabPos or "top") ~= "top") then
			task.defer(function() pcall(UI.applyMenuLayout, true) end)
		end
	end)

	-- ---------- หมวดตั้งค่า ----------
	UI.LAYOUT_PRESETS = {
		{"Side Rail", "rail", "group"},
		{"Tile Grid", "grid", "tile"},
		{"Rail + การ์ด", "rail", "tile"},
		{"ไอคอนล้วน", "icon", "group"},
		{"แบบเดิม", "top", "list"}
	}
	local POS_NAMES = {{"แถบข้าง", "rail"}, {"ไอคอนข้าง", "icon"}, {"แถบบน", "top"}, {"ตาราง", "grid"}}
	local STYLE_NAMES = {{"กลุ่ม", "group"}, {"การ์ดตาราง", "tile"}, {"รายการ", "list"}}
	local function nameOf(list, v)
		for _, p in ipairs(list) do if p[2] == v then return p[1] end end
		return v
	end
	local lySec = UI.section(tabItems.settings.page, "set_layout", "🧩", "รูปแบบการแสดงผลเมนู", function()
		return nameOf(POS_NAMES, state.uiTabPos or "top") .. " • " .. nameOf(STYLE_NAMES, state.uiRowStyle or "list")
	end, true)
	local cur = addSectionLabel(lySec, "")
	local function refreshLbl()
		cur.Text = "ตอนนี้: แท็บ" .. nameOf(POS_NAMES, state.uiTabPos or "top") .. " • เมนูแบบ" .. nameOf(STYLE_NAMES, state.uiRowStyle or "list")
	end
	refreshLbl()
	addSectionLabel(lySec, "แบบสำเร็จรูป")
	local pn = {}
	for _, p in ipairs(UI.LAYOUT_PRESETS) do table.insert(pn, p[1]) end
	UI.H.chipsIn(lySec, pn, function(v)
		for _, p in ipairs(UI.LAYOUT_PRESETS) do
			if p[1] == v then state.uiTabPos, state.uiRowStyle = p[2], p[3] end
		end
		refreshLbl()
		UI.applyMenuLayout()
	end)
	addSectionLabel(lySec, "ตำแหน่งแท็บ")
	local posL = {}
	for _, p in ipairs(POS_NAMES) do table.insert(posL, p[1]) end
	addPresetChips(lySec, posL, function(v)
		for _, p in ipairs(POS_NAMES) do if p[1] == v then state.uiTabPos = p[2] end end
		refreshLbl()
		UI.applyMenuLayout()
	end)
	addSectionLabel(lySec, "รูปแบบเมนูในหมวด")
	local stL = {}
	for _, p in ipairs(STYLE_NAMES) do table.insert(stL, p[1]) end
	addPresetChips(lySec, stL, function(v)
		for _, p in ipairs(STYLE_NAMES) do if p[1] == v then state.uiRowStyle = p[2] end end
		refreshLbl()
		UI.applyMenuLayout()
	end)
	UI.hintLabel(lySec, "แถบข้าง = แท็บเรียงด้านซ้ายเห็นครบทุกแท็บ • ไอคอนข้าง = แถบข้างแบบแคบ เหลือแต่ไอคอน • ตาราง = ปุ่มแท็บเรียงเป็นตาราง • กลุ่ม = เมนูในหมวดรวมเป็นกล่องเดียว หัวหมวดเป็นตัวหนังสือสี • การ์ดตาราง = สวิตช์และปุ่มเรียง 2 ช่องต่อแถว")
	-- ให้หมวดนี้อยู่บนสุดของแท็บ Set
	pcall(function()
		local h = tabItems.settings.page:FindFirstChild("Section_set_layout")
		if h then h.LayoutOrder = -100001 end
	end)

	UI.applyMenuLayout()
end

-- v2.7: เปิดระบบที่ถูกบันทึกไว้ว่า "เปิด" ใน Config ให้ทำงานจริง
do
	local function try(fn, ...)
		local ok, err = pcall(fn, ...)
		if not ok then warn("[Phumipad Config Apply]: " .. tostring(err)) end
	end
	try(UI.resolveStartup) -- v3.7: Config เก่าที่เปิดคู่ชนกันไว้ -> ปิดตัวหลัง
	if state.speedEnabled and humanoid then humanoid.WalkSpeed = tonumber(state.speedValue) or 16 end
	if state.tpWalkEnabled  then try(applyTPWalk, true) end
	if state.jumpEnabled    then try(applyJumpPower, true) end
	if state.gravityEnabled then try(applyGravity, true) end
	if state.flyEnabled     then try(applyFly, true) end
	if state.godMode        then try(applyGodMode, true) end
	if state.noclip         then try(applyNoclip, true) end
	if state.antiRagdoll    then try(applyAntiRagdoll, true) end
	if state.spinBotEnabled then try(applySpinBot, true) end
	if state.clickTpEnabled then try(updateTapTpButton) end
	if state.esp            then try(applyESP, true) end
	if state.botEsp         then try(applyBotESP, true) end
	if state.fpsHudEnabled  then try(toggleFpsHud, true) end
	if state.fpsBoostLevel > 0 then task.spawn(applyFPSBooster, state.fpsBoostLevel) end
	if state.tracersEnabled then try(applyTracers, true) end
	if state.objEsp then try(UI.applyObjectESP, true) end
	if state.clickDelete then try(UI.applyClickDelete, true) end
	if state.antiKick then try(UI.enableAntiKick) end
	if state.adminDetect then try(UI.scanAdmins) end
	if state.fullBright     then try(applyFullBright, true) end
	if state.timeLockEnabled then try(applyTimeLock, true) end
	if state.fovEnabled     then try(applyFOV, true) end
	-- v3.4
	if state.xray then try(UI.applyXray, true) end
	if state.crosshair then try(UI.applyCrosshair, true) end
	if state.streamerMode then try(UI.applyStreamer, true) end
	if state.wpEsp then try(UI.applyWpEsp, true) end
	if state.earnHud and UI.earn then try(UI.earn.setHud, true) end
	-- v3.6
	if state.airWalk then try(UI.applyAirWalk, true) end
	if state.wallClimb then try(UI.applyWallClimb, true) end
	if state.antiVoid then try(UI.applyAntiVoid, true) end
	if state.unlockZoom then try(UI.applyZoom, true) end
	if state.minimap then try(UI.applyMinimap, true) end
	if state.removeFog then try(UI.applyNoFog, true) end
	if state.hideGameUI then try(UI.applyHideUI, true) end
	if state.lowHpEscape then try(UI.applyLowHp, true) end
	-- v3.8
	if state.fpsUnlock then try(UI.applyFpsUnlock, true) end
	if state.pingWarn or state.fpsWarn then try(UI.applyHealthWatch) end
	if state.compactMode then try(UI.applyCompact, true) end
	if state.lang == "EN" then task.delay(0.4, function() pcall(UI.applyLang, true) end) end
	if state.trail then try(UI.applyTrail, true) end -- v3.9
	try(UI.rebuildQuickBar) -- v3.10
	try(UI.runAutoStart) -- v3.14
	try(UI.heatRebuildIndex) -- v3.15
	if state.heatShow then try(UI.applyHeatShow, true) end
	if UI.hudCfg().on then try(UI.applyHud) end
	try(UI.ssResume) -- v3.16
	try(UI.planResume) -- v3.17
	try(UI.rebuildPresetList)
	try(UI.rebuildRuleSummary)
	try(UI.rebuildFavs)
	try(UI.refreshSections)
end

-- v2.8: Auto-save ทุก 3 วินาที (เขียนไฟล์เฉพาะตอนค่ามีการเปลี่ยนแปลง)
task.spawn(function()
	while scriptAlive do
		task.wait(3)
		if scriptAlive and not autoSavePaused then saveConfig(true) end
	end
end)

-- ================== HOOKS & SYSTEM CONNECTIONS ==================
table.insert(globalConns, UserInputService.JumpRequest:Connect(function()
	if state.infiniteJump and humanoid and humanoid.Health > 0 then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end))

table.insert(globalConns, ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	if state.instantInteract then
		pcall(function() fireproximityprompt(prompt) end)
	end
end))

table.insert(globalConns, RunService.Heartbeat:Connect(function()
	if state.speedEnabled and humanoid and not UI._macroDriving then -- v3.9.1: พักระหว่าง Macro คุมความเร็ว
		humanoid.WalkSpeed = tonumber(state.speedValue) or 16
	end
end))

-- Built-in Anti-AFK Connection
table.insert(globalConns, player.Idled:Connect(function()
	if state.builtInAntiAfk then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
end))

-- Click Teleport (Ctrl + Left Click), Tap TP (มือถือ) & Menu Hotkey (ตั้งค่าได้ในแท็บ Set)
local function getMenuKeyCode()
	local ok, kc = pcall(function() return Enum.KeyCode[state.menuKey] end)
	return (ok and kc) or Enum.KeyCode.RightControl
end

table.insert(globalConns, UserInputService.InputBegan:Connect(function(input, gpe)
	if not gpe and not state._capturingKey and input.KeyCode == getMenuKeyCode() then
		UI.togglePanel()
	end
	-- v3.5: ปุ่ม Home = รีเซ็ตตำแหน่งหน้าต่างทั้งหมด
	if not gpe and not state._capturingKey and input.KeyCode == Enum.KeyCode.Home then
		UI.resetPositions()
	end
	-- v3.4: ปุ่ม End = ปิดทุกฟีเจอร์ + ซ่อนเมนู (Panic)
	if not gpe and not state._capturingKey and input.KeyCode == Enum.KeyCode.End then
		UI.panic(true)
	end
	if not gpe and state.clickTpEnabled and input.UserInputType == Enum.UserInputType.MouseButton1 then
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl) then
			local mPos = UserInputService:GetMouseLocation()
			teleportToScreenPoint(mPos.X, mPos.Y, true)
		end
	end
	-- v2.7: Tap TP บนมือถือ (กดปุ่ม 📍 TAP TP ก่อน แล้วแตะจุดที่ต้องการ)
	if not gpe and state.clickTpEnabled and state._tapTpArmed and input.UserInputType == Enum.UserInputType.Touch then
		state._tapTpArmed = false
		local ok = teleportToScreenPoint(input.Position.X, input.Position.Y, false)
		local b = state._tapTpButton
		if b and b.Parent then
			b.Text = "📍 TAP TP"
			b.BackgroundColor3 = Color3.fromRGB(14, 22, 38)
		end
		if not ok then
			sendNotification("Tap TP", "ไม่พบพื้นผิวตรงจุดที่แตะ", Color3.fromRGB(255, 160, 0))
		end
	end
end))

-- v2.7: แจ้งเตือนผู้เล่นเข้า/ออก + v3.1 ตรวจแอดมิน
table.insert(globalConns, Players.PlayerAdded:Connect(function(p)
	if state.joinLeaveNotify then
		sendNotification("Player Joined", string.format("%s (@%s)", p.DisplayName, p.Name), Color3.fromRGB(0, 210, 130))
	end
	if state.adminDetect then
		task.delay(1, function() pcall(UI.scanAdmins) end)
	end
end))

-- v3.1: Chat Logger - เก็บข้อความแชตทุกคน (รวมที่ถูกลบภายหลัง)
do
	local function logChat(who, msg)
		if not state.chatLogging then return end
		table.insert(state.chatLog, {time = os.date("%H:%M:%S"), who = who, msg = msg})
		if #state.chatLog > 400 then table.remove(state.chatLog, 1) end
	end
	local function hookPlayerChat(p)
		table.insert(globalConns, p.Chatted:Connect(function(msg)
			logChat(p.DisplayName or p.Name, msg)
		end))
	end
	for _, p in ipairs(Players:GetPlayers()) do pcall(hookPlayerChat, p) end
	table.insert(globalConns, Players.PlayerAdded:Connect(function(p) pcall(hookPlayerChat, p) end))
	-- รองรับ TextChatService ของเกมรุ่นใหม่
	pcall(function()
		local TCS = game:GetService("TextChatService")
		if TCS and TCS.OnIncomingMessage ~= nil then
			table.insert(globalConns, TCS.MessageReceived:Connect(function(m)
				local who = (m.TextSource and Players:GetPlayerByUserId(m.TextSource.UserId)) or nil
				if not who then logChat("System", m.Text or "") end
			end))
		end
	end)
end
table.insert(globalConns, Players.PlayerRemoving:Connect(function(p)
	if state.joinLeaveNotify and p ~= player then
		sendNotification("➖ Player Left", string.format("%s (@%s)", p.DisplayName, p.Name), Color3.fromRGB(255, 90, 105))
	end
end))

-- v2.7: Auto Rejoin เมื่อเจอหน้าต่าง Disconnect / Kick
local rejoinInProgress = false
table.insert(globalConns, GuiService.ErrorMessageChanged:Connect(function(msg)
	if not state.autoRejoin or rejoinInProgress or UI._exitingOnPurpose then return end
	if type(msg) ~= "string" or msg == "" then return end
	rejoinInProgress = true
	saveConfig(true)
	task.spawn(function()
		for attempt = 1, 5 do
			task.wait(3)
			pcall(function() TeleportService:Teleport(game.PlaceId, player) end)
			task.wait(7)
		end
		rejoinInProgress = false
	end)
end))

state.baseWalkSpeed = humanoid and humanoid.WalkSpeed or 16
state.baseMaxHealth = humanoid and humanoid.MaxHealth or 100
state.baseJumpPower = humanoid and humanoid.JumpPower or 50
state.baseJumpHeight = humanoid and humanoid.JumpHeight or 7.2

-- ================== COMPLETE GLOBAL CLEANUP FUNCTION ==================
local function fullCleanup()
	-- v2.7: บันทึก Config ครั้งสุดท้าย (ก่อนที่ระบบต่างๆ จะถูกปิดและค่าเปลี่ยน)
	if not autoSavePaused then pcall(saveConfig, true) end
	pcall(function()
		UserInputService.MouseIconEnabled = true
	end)

	resetCameraToSelf()

	if state.godMode        then applyGodMode(false) end
	if state.noclip         then applyNoclip(false) end
	if state.tpWalkEnabled  then applyTPWalk(false) end
	if state.fpsBoostLevel > 0 then applyFPSBooster(0) end
	if state.tracersEnabled then applyTracers(false) end
	if state.objEsp then UI.removeObjectESP() end
	if state._delConn then pcall(function() state._delConn:Disconnect() end) end
	if state._delConn2 then pcall(function() state._delConn2:Disconnect() end) end
	pcall(UI.restoreDeleted) -- คืนวัตถุที่ลบด้วย Click Delete ก่อนปิดสคริปต์
	state.autoInteract = false
	state.autoCollect = false
	state.autoEquip = false
	state.autoUseTool = false
	state.routeRunning = false
	state.macroRecording = false
	state.macroPlaying = false
	if state.fullBright     then applyFullBright(false) end
	if state.timeLockEnabled then applyTimeLock(false) end
	if state.antiRagdoll    then applyAntiRagdoll(false) end
	if state.esp            then applyESP(false) end
	if state.botEsp         then applyBotESP(false) end
	if state.screenTime     then applyScreenTime(false) end
	if state.jumpEnabled    then applyJumpPower(false) end
	if state.gravityEnabled then applyGravity(false) end
	if state.spinBotEnabled then applySpinBot(false) end
	if state.fovEnabled     then applyFOV(false) end
	if state.fpsHudEnabled  then toggleFpsHud(false) end
	if state.flyEnabled     then applyFly(false) end
	if state.freecamEnabled then state.freecamEnabled = false; applyFreecam(false) end
	if state._tapTpGui then pcall(function() state._tapTpGui:Destroy() end); state._tapTpGui = nil end

	-- v3.4: ปิดฟีเจอร์ใหม่และคืนค่าเดิม
	pcall(UI.applyXray, false)
	pcall(UI.applyCrosshair, false)
	state.streamerMode = false
	pcall(UI.applyStreamer, false)
	pcall(UI.applyWpEsp, false)
	if UI.earn then pcall(UI.earn.setHud, false) end
	-- v3.6
	pcall(UI.applyAirWalk, false)
	pcall(UI.applyWallClimb, false)
	pcall(UI.applyAntiVoid, false)
	pcall(UI.applyZoom, false)
	pcall(UI.applyMinimap, false)
	pcall(UI.applyNoFog, false)
	pcall(UI.applyHideUI, false)
	pcall(UI.applyLowHp, false)
	pcall(UI.applyExitTimer, false)
	pcall(UI.applyInspector, false)
	pcall(UI.applyTrail, false) -- v3.9
	state.farmOn = false -- v3.13
	state.farmRecording, state.tapWalk = false, false -- v3.14
	pcall(function() UI.stopFarmRecord(true) end)
	pcall(function() UI.applyTapWalk(false) end)
	pcall(function() UI.stopPathWalk() end)
	pcall(function() -- v3.15
		UI._disc.testing = false
		UI._heat.token = (UI._heat.token or 0) + 1
		if UI._heat.folder then UI._heat.folder:Destroy() end
		UI._hud.token = (UI._hud.token or 0) + 1
		if UI._hud.gui then UI._hud.gui:Destroy() end
		if UI._dcCharConn then UI._dcCharConn:Disconnect() end
		if UI._dcErrConn then UI._dcErrConn:Disconnect() end
		if UI._fpsMeter.conn then UI._fpsMeter.conn:Disconnect() end
	end)
	pcall(function() -- v3.16
		state.guiAutoOn, state.sniperOn, state.shopOn = false, false, false
		UI.applySniper(false)
		if UI._ssFailConn then UI._ssFailConn:Disconnect() end
	end)
	pcall(function() -- v3.17
		state.planOn = false
		UI._plan.token = UI._plan.token + 1
		for _, c in ipairs(UI._inv.conns or {}) do c:Disconnect() end
	end)
	pcall(function() UI.navStop(true) end) -- v3.18
	pcall(function() UI._bigmap.token = (UI._bigmap.token or 0) + 1 end)
	pcall(function() UI.farmStop() end)
	if UI._qb then UI._qb.token = (UI._qb.token or 0) + 1 end -- v3.10
	state.macroPlaying = false -- v3.9.1: หยุด Macro (คืนปุ่มบังคับให้ผู้เล่น)
	UI._macroDriving = false
	pcall(function()
		local pm = player:FindFirstChild("PlayerScripts") and player.PlayerScripts:FindFirstChild("PlayerModule")
		if pm then require(pm):GetControls():Enable() end
	end)
	pcall(UI.applyRuler, false)
	-- v3.8
	if UI.earn and UI.earn.saveLog then pcall(UI.earn.saveLog) end
	if state.fpsUnlock then pcall(UI.applyFpsUnlock, false) end
	if UI._health then
		UI._health.token = (UI._health.token or 0) + 1
		if UI._health.frameConn then pcall(function() UI._health.frameConn:Disconnect() end) end
	end

	scriptAlive = false -- v2.7: หยุดลูปพื้นหลังทั้งหมด

	if humanoid and state.baseWalkSpeed then
		humanoid.WalkSpeed = state.baseWalkSpeed
	end

	for _, c in ipairs(globalConns) do
		pcall(function() c:Disconnect() end)
	end

	if _G.StalkConnection then pcall(function() _G.StalkConnection:Disconnect() end) end
	_G.active = false
	_G.user = ""

	local subUIs = {
		"Phumipad_ScreenTime_Overlay",
		"Phumipad_BatterySaver_Overlay",
		"StalkerUI",
		"SpectateUI",
		"Phumipad_AutoClicker_UI",
		"UniversalSpeedAdjustGui",
		"TeleportUI",
		"PhumipadToolboxMinimalGui",
		"Phumipad_ESP_Storage",
		"Phumipad_BotESP_Storage",
		"Phumipad_FPS_Ping_Monitor",
		"Phumipad_Toast_Notifications",
		"Phumipad_TapTP",
		"Phumipad_Tracers",
		"Phumipad_ObjectESP",
		"Phumipad_ChatLog",
		"Phumipad_CustomEditor",
		"Phumipad_Crosshair",
		"Phumipad_WaypointESP",
		"Phumipad_IncomeHUD",
		"Phumipad_ServerBrowser",
		"Phumipad_AirWalk",
		"Phumipad_Minimap",
		"Phumipad_Inspector",
		"Phumipad_NotifLog",
		"Phumipad_EarnHistory",
		"Phumipad_ActiveNow",
		"Phumipad_PlayerInfo",
		"Phumipad_RouteEditor",
		"Phumipad_QuickBar",
		"Phumipad_QuickBarEditor",
		"Phumipad_Presets",
		"Phumipad_Rules",
		"Phumipad_StaffCheck",
		"Phumipad_FarmEditor",
		"Phumipad_Explorer",
		"Phumipad_GameLibrary",
		"Phumipad_Discover",
		"Phumipad_HUD",
		"Phumipad_GuiList",
		"Phumipad_SniperLog",
		"Phumipad_ShopEditor",
		"Phumipad_PlanEditor",
		"Phumipad_Places",
		"Phumipad_Inventory",
		"Phumipad_BigMap",
		"Phumipad_Compass"
	}
	for _, uiName in ipairs(subUIs) do
		pcall(function()
			local u = (targetContainer and targetContainer:FindFirstChild(uiName))
				or playerGui:FindFirstChild(uiName)
				or (CoreGui and CoreGui:FindFirstChild(uiName))
			if u then u:Destroy() end
		end)
	end

	_G.PhumipadCleanup = nil
end

_G.PhumipadCleanup = fullCleanup

-- ปุ่ม X: ปิดและล้างค่าทั้งหมด
closeBtn.MouseButton1Click:Connect(function()
	fullCleanup()
end)

-- ปุ่ม '-': พับเก็บ/กางหน้าต่าง (Collapse/Fold Panel) - v3.1 ลื่นขึ้น
local foldTween = nil
local function toggleFold()
	state.isFolded = not state.isFolded
	if foldTween then foldTween:Cancel() end
	local ti = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	if state.isFolded then
		miniBtn.Text = "+"
		-- ค่อยๆ จางเนื้อหาออกก่อน แล้วย่อ (f มี ClipsDescendants จึงไม่กระตุก)
		TweenService:Create(tabBar, TweenInfo.new(0.12), {BackgroundTransparency = 1}):Play()
		resizeGrip.Visible = false
		foldTween = TweenService:Create(f, ti, {Size = UDim2.new(0, f.Size.X.Offset, 0, 56)})
		foldTween:Play()
		foldTween.Completed:Connect(function()
			if state.isFolded then
				tabBar.Visible = false
				scroll.Visible = false
			end
		end)
	else
		miniBtn.Text = "-"
		tabBar.Visible = true
		scroll.Visible = true
		resizeGrip.Visible = true
		local restoreH = state.savedExpandedHeight or 360
		foldTween = TweenService:Create(f, ti, {Size = UDim2.new(0, f.Size.X.Offset, 0, restoreH)})
		foldTween:Play()
		TweenService:Create(tabBar, TweenInfo.new(0.3), {BackgroundTransparency = UI.trans("glass")}):Play()
	end
end
miniBtn.MouseButton1Click:Connect(toggleFold)

-- ปุ่ม '⚡': ซ่อนหน้าต่างหลักแล้วย่อเป็นปุ่มลอย 'Show Menu'
dockHideBtn.MouseButton1Click:Connect(function()
	UI.hidePanel()
end)

-- =========================================================================
-- ============ v2.8: จดจำสถานะหน้าต่างเมนู (แท็บ/ตำแหน่ง/พับ/ซ่อน) ========
-- =========================================================================
state._collectUi = function()
	if not f or not f.Parent then return end
	state.uiActiveTab = activeTabId or "move"
	state.uiMenuVisible = f.Visible
	state.uiFolded = state.isFolded and true or false
	local p = f.Position
	state.uiPos = {p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset}
	local d = openBtn.Position
	state.uiDockPos = {d.X.Scale, d.X.Offset, d.Y.Scale, d.Y.Offset}
	state.uiWidth = f.Size.X.Offset
end

do
	local unpackFn = table.unpack or unpack
	local function validPos(t)
		if type(t) ~= "table" or #t ~= 4 then return false end
		for i = 1, 4 do if type(t[i]) ~= "number" then return false end end
		return true
	end
	if validPos(state.uiPos) then f.Position = UDim2.new(unpackFn(state.uiPos)) end
	if validPos(state.uiDockPos) then openBtn.Position = UDim2.new(unpackFn(state.uiDockPos)) end
	local w = tonumber(state.uiWidth)
	if w then
		-- v3.0: ตัวอักษรใหญ่ขึ้น จึงขยายความกว้างขั้นต่ำเป็น 330
		f.Size = UDim2.new(0, math.clamp(math.max(w, 330), 260, 620), 0, f.Size.Y.Offset)
	end
	if type(state.uiActiveTab) == "string" and tabItems[state.uiActiveTab] then
		switchTab(state.uiActiveTab)
	end
	if state.uiMenuVisible == false then
		f.Visible = false
		openBtn.Visible = true
	end
	if state.uiFolded then
		task.delay(0.35, function()
			if not state.isFolded then toggleFold() end
		end)
	end

	-- v3.5: ตำแหน่งที่จำไว้หลุดจอ -> ดึงกลับทันทีตอนเปิดสคริปต์ (และเช็คซ้ำหลังโหลดเสร็จ)
	for _, dt in ipairs({0, 0.6}) do
		task.delay(dt, function()
			pcall(clampGuiToScreen, f)
			pcall(UI.snapDock, false)
		end)
	end
end

-- =========================================================================
-- ============ v2.9: เปิดใช้ธีมกับทุกส่วนของหน้าต่าง =======================
-- =========================================================================
UI.autoBind(f)
table.insert(globalConns, f.DescendantAdded:Connect(function(obj)
	task.defer(function()
		if obj.Parent then pcall(UI.autoBindOne, obj) end
	end)
end))
UI.apply()

