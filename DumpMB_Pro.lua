--[[
    =======================================================================
     DUMPMB PRO  v2.0  —  Mobile-first Game / Script Dumper (pure Luau)
     Delta, Codex, Arceus X, Fluxus, Solara, Wave, Studio ...
    -----------------------------------------------------------------------
     ดีกว่าเวอร์ชันเดิมยังไง:
      • JSON แบบ streaming (เขียนเป็นก้อนด้วย appendfile) → RAM ไม่พุ่ง, ไม่ค้าง
      • UTF-8 ที่เสียจะถูกแก้ก่อนเขียน → ไฟล์ JSON ไม่พังอีก
      • Decompile มี timeout จริง + retry + cache ด้วย script hash
        (สคริปต์ซ้ำ ๆ เช่นในทุก Tool จะ decompile แค่ครั้งเดียว)
      • ข้าม Server Script (bytecode ไม่ถูกส่งมาที่ client) → เร็วขึ้นมาก
      • โหมด code-only ไม่อ่าน property ทุก instance (เดิมอ่านทิ้งทั้งแมพ)
      • Property cache ต่อ ClassName + ชนิดข้อมูลครบ (CFrame หมุนได้,
        NumberSequence, ColorSequence, Font, Rect, PhysicalProperties ...)
      • filesystemPath ถูกต้องแม้ชื่อมีจุดหรืออักขระต้องห้าม, กันชื่อชน
      • สแกน PlayerGui/PlayerScripts, nil instances, running scripts,
        loaded modules ได้ (ไม่ซ้ำกัน)
      • Export ไฟล์ .lua แยกเป็นโฟลเดอร์ได้ (ตัวเลือก)
      • Progress bar จริง (%), ปุ่ม Cancel, สถานะ API ของ executor
      • Yield ตามเวลา (frame budget) แทนนับจำนวน → FPS ลื่นกว่า
    =======================================================================
]]

local VERSION = "2.0"
local GUI_NAME = "DumpMB_Pro_GUI"

-- =====================================================================
-- SERVICES & ENVIRONMENT
-- =====================================================================

local cloneref = (typeof(cloneref) == "function") and cloneref or function(x) return x end
local function Svc(name) return cloneref(game:GetService(name)) end

local Players            = Svc("Players")
local CoreGui            = Svc("CoreGui")
local UserInputService   = Svc("UserInputService")
local TweenService       = Svc("TweenService")
local MarketplaceService = Svc("MarketplaceService")
local RunService         = Svc("RunService")
local CollectionService  = Svc("CollectionService")

local LocalPlayer = Players.LocalPlayer

local function fn(f) return typeof(f) == "function" and f or nil end

local Env = {
    writefile         = fn(writefile),
    appendfile        = fn(appendfile),
    makefolder        = fn(makefolder),
    isfolder          = fn(isfolder),
    decompile         = fn(decompile),
    getscripthash     = fn(getscripthash),
    getscriptbytecode = fn(getscriptbytecode) or fn(dumpstring),
    getnilinstances   = fn(getnilinstances),
    getrunningscripts = fn(getrunningscripts),
    getloadedmodules  = fn(getloadedmodules),
    gethui            = fn(gethui) or fn(get_hidden_gui),
    setclipboard      = fn(setclipboard) or fn(toclipboard),
    protectgui        = (typeof(syn) == "table" and fn(syn.protect_gui)) or fn(protect_gui),
}

local IS_STUDIO = RunService:IsStudio()

-- =====================================================================
-- CONFIG
-- =====================================================================

local Config = {
    -- Roots
    Workspace         = true,
    ReplicatedStorage = true,
    ReplicatedFirst   = true,
    StarterGui        = true,   -- + StarterPack
    StarterPlayer     = true,
    LightingSound     = false,  -- Lighting + SoundService
    LocalPlayerData   = false,  -- PlayerGui / PlayerScripts / Backpack
    NilInstances      = false,
    RunningScripts    = true,   -- getrunningscripts + getloadedmodules

    -- Filters
    ExcludeCharacters   = true,
    SkipRobloxDefaults  = true, -- PlayerModule, ChatScript, RbxCharacterSounds ...
    SkipServerScripts   = true, -- server bytecode is never sent to clients

    -- Decompile
    Decompile        = true,
    DecompileTimeout = 8,
    DecompileRetries = 1,

    -- Outputs
    ExportManifest  = true,
    ExportCode      = true,
    ExportTree      = false,
    ExportLuaFiles  = false,
    PrettyJSON      = true,

    -- Files
    RootFolder = "DumpMB",
    FileName   = "{PLACE}_{PLACEID}_{TIME}",

    -- Performance
    FrameBudget = 1 / 90,        -- seconds of work per frame before yielding
    FlushBytes  = 512 * 1024,    -- stream JSON to disk every ~512 KB
}

-- =====================================================================
-- PLACE INFO
-- =====================================================================

local function sanitizeName(s)
    s = tostring(s or ""):gsub("[%c\\/:%*%?\"<>|]", "_"):gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" or s == "." or s == ".." then s = "_" end
    if #s > 80 then s = s:sub(1, 80) end
    return s
end

local placeInfo = {
    name = "Place",
    creator = "Unknown",
    placeId = game.PlaceId,
    gameId = game.GameId,
    jobId = tostring(game.JobId),
    placeVersion = game.PlaceVersion,
}
task.spawn(function()
    pcall(function()
        local info = MarketplaceService:GetProductInfo(game.PlaceId)
        placeInfo.name = info.Name or placeInfo.name
        placeInfo.creator = (info.Creator and info.Creator.Name) or placeInfo.creator
    end)
end)

-- =====================================================================
-- YIELD / CANCEL CONTROL
-- =====================================================================

local CANCEL = {}           -- unique error token
local Cancelled = false
local lastYield = os.clock()

local function maybeYield()
    if os.clock() - lastYield > Config.FrameBudget then
        task.wait()
        lastYield = os.clock()
        if Cancelled then error(CANCEL, 0) end
    end
end

-- =====================================================================
-- STREAMING JSON WRITER
-- =====================================================================

local ARRAY_MT = { __jsonArray = true }
local function Array(t) return setmetatable(t or {}, ARRAY_MT) end

local ESC = { ['"'] = '\\"', ['\\'] = '\\\\', ['\b'] = '\\b', ['\f'] = '\\f',
              ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }
for i = 0, 31 do
    local c = string.char(i)
    if not ESC[c] then ESC[c] = string.format("\\u%04x", i) end
end
ESC[string.char(127)] = "\\u007f"

-- Replace invalid UTF-8 byte sequences with U+FFFD so the JSON stays valid.
local function fixUtf8(s)
    local ok, bad = utf8.len(s)
    if ok then return s end
    local parts, start = {}, 1
    while true do
        parts[#parts + 1] = s:sub(start, bad - 1)
        parts[#parts + 1] = "\239\191\189"
        start = bad + 1
        if start > #s then break end
        ok, bad = utf8.len(s, start)
        if ok then
            parts[#parts + 1] = s:sub(start)
            break
        end
    end
    return table.concat(parts)
end

local function quote(s)
    s = fixUtf8(s)
    return '"' .. (s:gsub('[%c"\\]', ESC)) .. '"'
end

local Writer = {}
Writer.__index = Writer

function Writer.new(path)
    return setmetatable({ path = path, parts = {}, n = 0, size = 0, total = 0, started = false, ok = true, err = nil }, Writer)
end

function Writer:_flush(final)
    if self.n == 0 and (self.started or not final) then return end
    -- Without appendfile we must keep everything in memory until the end.
    if not final and not Env.appendfile then return end
    local chunk = table.concat(self.parts, "", 1, self.n)
    table.clear(self.parts)
    self.n, self.total, self.size = 0, self.total + self.size, 0
    if not self.ok then return end
    local ok, err
    if Env.writefile then
        if not self.started then
            ok, err = pcall(Env.writefile, self.path, chunk)
        else
            ok, err = pcall(Env.appendfile, self.path, chunk)
        end
    elseif IS_STUDIO then
        ok = true
    else
        ok, err = false, "executor has no writefile()"
    end
    self.started = true
    if not ok then self.ok, self.err = false, tostring(err) end
end

function Writer:push(s)
    local n = self.n + 1
    self.parts[n] = s
    self.n = n
    self.size += #s
    if self.size >= Config.FlushBytes then self:_flush(false) end
end

function Writer:close()
    self:_flush(true)
    return self.ok, self.err, self.total
end

local INDENTS = setmetatable({}, { __index = function(t, d)
    local s = string.rep("  ", d); rawset(t, d, s); return s
end })

local function encode(v, w, pretty, depth)
    local tv = type(v)
    if tv == "string" then
        w:push(quote(v))
    elseif tv == "number" then
        if v ~= v or v == math.huge or v == -math.huge then
            w:push("null")
        elseif v == math.floor(v) and math.abs(v) < 1e15 then
            w:push(string.format("%d", v))
        else
            w:push(string.format("%.10g", v))
        end
    elseif tv == "boolean" then
        w:push(v and "true" or "false")
    elseif tv == "table" then
        maybeYield()
        local nl, ind, ind2, colon = "", "", "", ":"
        if pretty then nl, ind, ind2, colon = "\n", INDENTS[depth], INDENTS[depth + 1], ": " end

        local n = rawlen(v)
        if getmetatable(v) == ARRAY_MT or n > 0 then
            if n == 0 then w:push("[]") return end
            w:push("[" .. nl)
            for i = 1, n do
                if i > 1 then w:push("," .. nl) end
                w:push(ind2)
                encode(v[i], w, pretty, depth + 1)
            end
            w:push(nl .. ind .. "]")
        else
            local keys = {}
            for k in pairs(v) do
                if type(k) == "string" then keys[#keys + 1] = k end
            end
            if #keys == 0 then w:push("{}") return end
            table.sort(keys)
            w:push("{" .. nl)
            for i, k in ipairs(keys) do
                if i > 1 then w:push("," .. nl) end
                w:push(ind2 .. quote(k) .. colon)
                encode(v[k], w, pretty, depth + 1)
            end
            w:push(nl .. ind .. "}")
        end
    elseif tv == "nil" then
        w:push("null")
    else
        w:push(quote(tostring(v)))
    end
end

local function writeJSON(path, data)
    local w = Writer.new(path)
    encode(data, w, Config.PrettyJSON, 0)
    return w:close()
end

-- =====================================================================
-- VALUE SERIALIZER (typed, reconstructable)
-- =====================================================================

local function r(n) return math.round(n * 10000) / 10000 end

local function ser(val)
    local t = typeof(val)
    if t == "boolean" or t == "string" then return val end
    if t == "number" then return r(val) end
    if t == "EnumItem" then return tostring(val) end
    if t == "Vector3" then return { t = t, v = Array({ r(val.X), r(val.Y), r(val.Z) }) } end
    if t == "Vector2" then return { t = t, v = Array({ r(val.X), r(val.Y) }) } end
    if t == "Vector3int16" or t == "Vector2int16" then return { t = t, v = tostring(val) } end
    if t == "Color3" then return { t = t, hex = "#" .. val:ToHex() } end
    if t == "BrickColor" then return { t = t, v = val.Name } end
    if t == "UDim" then return { t = t, v = Array({ r(val.Scale), val.Offset }) } end
    if t == "UDim2" then
        return { t = t, v = Array({ r(val.X.Scale), val.X.Offset, r(val.Y.Scale), val.Y.Offset }) }
    end
    if t == "CFrame" then
        local rx, ry, rz = val:ToOrientation()
        return { t = t, pos = Array({ r(val.X), r(val.Y), r(val.Z) }),
                 rotDeg = Array({ r(math.deg(rx)), r(math.deg(ry)), r(math.deg(rz)) }) }
    end
    if t == "NumberRange" then return { t = t, v = Array({ r(val.Min), r(val.Max) }) } end
    if t == "Rect" then return { t = t, v = Array({ r(val.Min.X), r(val.Min.Y), r(val.Max.X), r(val.Max.Y) }) } end
    if t == "NumberSequence" then
        local kps = Array()
        for _, k in ipairs(val.Keypoints) do kps[#kps + 1] = Array({ r(k.Time), r(k.Value), r(k.Envelope) }) end
        return { t = t, v = kps }
    end
    if t == "ColorSequence" then
        local kps = Array()
        for _, k in ipairs(val.Keypoints) do kps[#kps + 1] = Array({ r(k.Time), "#" .. k.Value:ToHex() }) end
        return { t = t, v = kps }
    end
    if t == "Font" then
        return { t = t, family = val.Family, weight = tostring(val.Weight), style = tostring(val.Style) }
    end
    if t == "PhysicalProperties" then
        return { t = t, v = Array({ r(val.Density), r(val.Friction), r(val.Elasticity),
                                    r(val.FrictionWeight), r(val.ElasticityWeight) }) }
    end
    if t == "Instance" then return { t = "Ref", v = val:GetFullName() } end
    return { t = t, v = tostring(val) }
end

-- =====================================================================
-- PROPERTY EXTRACTION (cached per ClassName)
-- =====================================================================

local PROPERTY_LIST = {
    -- Parts / geometry
    "Anchored", "CanCollide", "CanTouch", "CanQuery", "Massless", "CastShadow",
    "Transparency", "Reflectance", "Material", "MaterialVariant", "Color", "Shape",
    "Size", "Position", "Orientation", "WorldPivot", "CustomPhysicalProperties",
    -- Meshes / textures
    "MeshId", "TextureID", "TextureId", "MeshType", "Scale", "Offset", "Texture", "Face",
    "StudsPerTileU", "StudsPerTileV",
    -- GUI
    "Text", "RichText", "TextColor3", "TextSize", "FontFace", "TextScaled", "TextWrapped",
    "TextXAlignment", "TextYAlignment", "BackgroundColor3", "BackgroundTransparency",
    "BorderSizePixel", "AnchorPoint", "Visible", "ZIndex", "LayoutOrder", "Rotation",
    "AutomaticSize", "Image", "ImageColor3", "ImageTransparency", "ScaleType", "SliceCenter",
    "CornerRadius", "Thickness", "DisplayOrder", "ResetOnSpawn", "Enabled",
    -- Audio / lighting / sky / atmosphere
    "SoundId", "Volume", "PlaybackSpeed", "Looped", "Playing", "RollOffMaxDistance",
    "Brightness", "Range", "Angle", "Shadows", "ClockTime", "GeographicLatitude",
    "Ambient", "OutdoorAmbient", "FogColor", "FogStart", "FogEnd", "ExposureCompensation",
    "Density", "Haze", "Glare", "Decay",
    "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp",
    -- Particles / beams
    "Rate", "Lifetime", "Speed", "SpreadAngle", "LightEmission", "Width0", "Width1",
    -- Joints / constraints
    "Part0", "Part1", "C0", "C1", "Attachment0", "Attachment1",
    -- Interaction
    "ActionText", "ObjectText", "HoldDuration", "MaxActivationDistance", "KeyboardKeyCode",
    "ToolTip", "RequiresHandle", "CanBeDropped", "AnimationId",
    -- Humanoid
    "Health", "MaxHealth", "WalkSpeed", "JumpPower", "JumpHeight", "HipHeight",
    "DisplayName", "RigType",
    -- Values / scripts
    "Value", "Disabled", "RunContext",
}

do -- dedupe
    local seen, out = {}, {}
    for _, p in ipairs(PROPERTY_LIST) do
        if not seen[p] then seen[p] = true; out[#out + 1] = p end
    end
    PROPERTY_LIST = out
end

local ClassPropCache = {}

local function readProps(inst)
    local cls = inst.ClassName
    local list = ClassPropCache[cls]
    local props, count = {}, 0
    if not list then
        list = {}
        for _, p in ipairs(PROPERTY_LIST) do
            local ok, v = pcall(function() return inst[p] end)
            -- property exists for this class (even if currently nil) → remember it
            if ok and typeof(v) ~= "RBXScriptSignal" and typeof(v) ~= "function" then
                list[#list + 1] = p
                if v ~= nil then props[p] = ser(v); count += 1 end
            end
        end
        ClassPropCache[cls] = list
    else
        for _, p in ipairs(list) do
            local ok, v = pcall(function() return inst[p] end)
            if ok and v ~= nil then props[p] = ser(v); count += 1 end
        end
    end
    return count > 0 and props or nil
end

local function readAttributes(inst)
    local ok, attrs = pcall(inst.GetAttributes, inst)
    if not ok or not attrs or next(attrs) == nil then return nil end
    local out = {}
    for k, v in pairs(attrs) do out[k] = ser(v) end
    return out
end

local function readTags(inst)
    local ok, tags = pcall(CollectionService.GetTags, CollectionService, inst)
    if ok and tags and #tags > 0 then table.sort(tags); return Array(tags) end
    return nil
end

-- =====================================================================
-- SCRIPT HELPERS
-- =====================================================================

local ROBLOX_DEFAULTS = {
    PlayerModule = true, PlayerScriptsLoader = true, RbxCharacterSounds = true,
    ChatScript = true, BubbleChat = true, ChatMain = true,
}

local function isScript(inst)
    return inst:IsA("LuaSourceContainer")
end

local function scriptKind(inst)
    local cls = inst.ClassName
    if cls == "LocalScript" then return "client", ".client.lua" end
    if cls == "ModuleScript" then return "module", ".lua" end
    if cls == "Script" then
        local ok, rc = pcall(function() return inst.RunContext end)
        if ok and rc == Enum.RunContext.Client then return "client", ".client.lua" end
        return "server", ".server.lua"
    end
    return "other", ".lua"
end

local function isRobloxDefault(inst)
    local cur = inst
    while cur and cur ~= game do
        if ROBLOX_DEFAULTS[cur.Name] and (cur:IsA("LuaSourceContainer")) then return true end
        cur = cur.Parent
    end
    return false
end

local function pathSegments(inst)
    local segs = {}
    local cur = inst
    while cur and cur ~= game do
        table.insert(segs, 1, sanitizeName(cur.Name))
        cur = cur.Parent
    end
    if cur == nil then table.insert(segs, 1, "_nil") end
    return segs
end

local function safeFullName(inst)
    local ok, n = pcall(inst.GetFullName, inst)
    return ok and n or ("?" .. tostring(inst))
end

local function countLines(s)
    local _, n = s:gsub("\n", "")
    return n + 1
end

-- Runs fn in its own thread and stops waiting after `timeout` seconds.
-- (A decompiler that blocks in C cannot be interrupted; async ones can.)
local function withTimeout(f, timeout)
    local done, ok, res = false, false, nil
    local th = task.spawn(function()
        ok, res = pcall(f)
        done = true
    end)
    local t0 = os.clock()
    while not done do
        if os.clock() - t0 > timeout then
            pcall(task.cancel, th)
            return false, "timeout"
        end
        if Cancelled then pcall(task.cancel, th); error(CANCEL, 0) end
        task.wait()
    end
    lastYield = os.clock()
    return ok, res
end

local SourceCache = {}

local function getSource(inst, kind)
    if kind == "server" and Config.SkipServerScripts then
        return "-- [server script] bytecode is not replicated to clients", "server", nil
    end
    if not Config.Decompile then
        return "-- [decompile disabled]", "skipped", nil
    end

    -- Identify the bytecode for caching
    local hash, cacheKey
    if Env.getscripthash then
        local ok, h = pcall(Env.getscripthash, inst)
        if ok and type(h) == "string" and #h > 0 then hash = h; cacheKey = h end
    end
    if not cacheKey and Env.getscriptbytecode then
        local ok, bc = pcall(Env.getscriptbytecode, inst)
        if ok and type(bc) == "string" then
            if #bc == 0 then return "-- [empty bytecode]", "empty", nil end
            cacheKey = bc
        end
    end
    if cacheKey and SourceCache[cacheKey] then
        return SourceCache[cacheKey], "cached", hash
    end

    -- Studio / some executors expose .Source directly
    local okS, src = pcall(function() return inst.Source end)
    if okS and type(src) == "string" and #src > 0 then
        if cacheKey then SourceCache[cacheKey] = src end
        return src, "source", hash
    end

    if Env.decompile then
        local lastErr = "failed"
        for _ = 0, Config.DecompileRetries do
            local ok, res = withTimeout(function() return Env.decompile(inst) end, Config.DecompileTimeout)
            if ok and type(res) == "string" and #res > 0 then
                if cacheKey then SourceCache[cacheKey] = res end
                return res, "decompiled", hash
            end
            lastErr = (res == "timeout") and "timeout" or "failed"
            if lastErr == "timeout" then break end -- don't wait twice
        end
        return string.format("-- [decompile %s] %s (%s)", lastErr, safeFullName(inst), inst.ClassName), lastErr, hash
    end

    return "-- [no decompiler available on this executor]", "unavailable", hash
end

-- =====================================================================
-- GUI
-- =====================================================================

local C = {
    Bg      = Color3.fromRGB(14, 16, 22),
    Card    = Color3.fromRGB(22, 26, 36),
    Input   = Color3.fromRGB(10, 12, 17),
    Border  = Color3.fromRGB(44, 52, 70),
    Accent  = Color3.fromRGB(96, 116, 255),
    Cyan    = Color3.fromRGB(0, 205, 255),
    Green   = Color3.fromRGB(46, 200, 130),
    Gold    = Color3.fromRGB(255, 186, 30),
    Red     = Color3.fromRGB(236, 76, 76),
    Title   = Color3.fromRGB(255, 255, 255),
    Body    = Color3.fromRGB(212, 220, 238),
    Muted   = Color3.fromRGB(128, 140, 166),
    Off     = Color3.fromRGB(36, 44, 62),
}

local function new(class, props, children)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    for _, c in ipairs(children or {}) do c.Parent = o end
    return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(c, th) return new("UIStroke", { Color = c, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end

local GuiParent
do
    local ok, h = pcall(function() return Env.gethui and Env.gethui() end)
    if ok and h then GuiParent = h
    elseif pcall(function() return CoreGui:GetChildren() end) then GuiParent = CoreGui
    else GuiParent = LocalPlayer:WaitForChild("PlayerGui") end
end

local old = GuiParent:FindFirstChild(GUI_NAME)
if old then old:Destroy() end

local Connections = {}
local function bind(sig, f) local c = sig:Connect(f); Connections[#Connections + 1] = c; return c end

local ScreenGui = new("ScreenGui", {
    Name = GUI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
if Env.protectgui then pcall(Env.protectgui, ScreenGui) end
ScreenGui.Parent = GuiParent

-- Drag helper with click-vs-drag detection (no accidental toggles)
local function draggable(obj, handle)
    handle = handle or obj
    local state = { moved = false }
    local dragging, startPos, startInput, activeInput
    bind(handle.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, state.moved = true, false
            startInput, startPos, activeInput = input.Position, obj.Position, input
        end
    end)
    bind(UserInputService.InputChanged, function(input)
        if not dragging then return end
        if input ~= activeInput and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local d = input.Position - startInput
        if d.Magnitude > 6 then state.moved = true end
        if state.moved then
            obj.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    bind(UserInputService.InputEnded, function(input)
        if input == activeInput or input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    return state
end

-- Floating pill
local Pill = new("TextButton", {
    Name = "Pill", Size = UDim2.fromOffset(50, 50), Position = UDim2.new(0, 14, 0.42, 0),
    BackgroundColor3 = C.Card, Text = "💾", TextSize = 22, Font = Enum.Font.GothamBold,
    TextColor3 = C.Title, AutoButtonColor = false, Parent = ScreenGui,
}, { corner(16), stroke(C.Cyan, 2) })
local PillDrag = draggable(Pill)

-- Window
local cam = workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
local W = math.clamp(math.floor(vp.X * 0.9), 320, 500)
local H = math.clamp(math.floor(vp.Y * 0.82), 270, 430)

local Window = new("Frame", {
    Name = "Window", Size = UDim2.fromOffset(W, H), Position = UDim2.new(0.5, -W // 2, 0.5, -H // 2),
    BackgroundColor3 = C.Bg, BorderSizePixel = 0, ClipsDescendants = true, Parent = ScreenGui,
}, { corner(12), stroke(C.Border, 1.5) })

local TitleBar = new("Frame", {
    Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.Card, BorderSizePixel = 0, Parent = Window,
})
draggable(Window, TitleBar)

new("TextLabel", {
    Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -90, 1, 0), BackgroundTransparency = 1,
    RichText = true, Text = 'DUMPMB <font color="#00CDFF">PRO</font> <font color="#808CA6" size="10">v' .. VERSION .. '</font>',
    TextColor3 = C.Title, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
    Parent = TitleBar,
})

local function titleBtn(txt, x, hover)
    local b = new("TextButton", {
        Position = UDim2.new(1, x, 0, 5), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = C.Off,
        Text = txt, TextColor3 = C.Body, Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = false, Parent = TitleBar,
    }, { corner(6) })
    bind(b.MouseEnter, function() b.BackgroundColor3 = hover end)
    bind(b.MouseLeave, function() b.BackgroundColor3 = C.Off end)
    return b
end
local MinBtn = titleBtn("–", -58, C.Accent)
local CloseBtn = titleBtn("×", -30, C.Red)

-- Footer (fixed)
local FOOT_H = 118
local Footer = new("Frame", {
    Size = UDim2.new(1, 0, 0, FOOT_H), Position = UDim2.new(0, 0, 1, -FOOT_H),
    BackgroundColor3 = C.Card, BorderSizePixel = 0, Parent = Window,
})

-- Scroll area
local Scroll = new("ScrollingFrame", {
    Position = UDim2.fromOffset(8, 38), Size = UDim2.new(1, -16, 1, -(38 + FOOT_H + 4)),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
    ScrollBarImageColor3 = C.Cyan, ScrollingDirection = Enum.ScrollingDirection.Y,
    AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = Window,
}, {
    new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 10), PaddingRight = UDim.new(0, 6) }),
    new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local order = 0
local Locked = false
local function nextOrder() order += 1; return order end

local function section(title)
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = title, LayoutOrder = nextOrder(),
        TextColor3 = C.Cyan, Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Scroll,
    })
end

local function card(title, desc)
    local f = new("Frame", {
        Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C.Card, BorderSizePixel = 0,
        LayoutOrder = nextOrder(), Parent = Scroll,
    }, { corner(7), stroke(C.Border, 1) })
    new("TextLabel", {
        Position = UDim2.fromOffset(9, 3), Size = UDim2.new(1, -80, 0, 17), BackgroundTransparency = 1,
        Text = title, TextColor3 = C.Title, Font = Enum.Font.GothamBold, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, Parent = f,
    })
    new("TextLabel", {
        Position = UDim2.fromOffset(9, 20), Size = UDim2.new(1, -80, 0, 14), BackgroundTransparency = 1,
        Text = desc, TextColor3 = C.Muted, Font = Enum.Font.Gotham, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
    })
    return f
end

local function toggle(title, desc, key)
    local f = card(title, desc)
    local sw = new("TextButton", {
        Position = UDim2.new(1, -48, 0.5, -11), Size = UDim2.fromOffset(40, 22),
        BackgroundColor3 = Config[key] and C.Accent or C.Off, Text = "", AutoButtonColor = false, Parent = f,
    }, { corner(11) })
    local knob = new("Frame", {
        Size = UDim2.fromOffset(18, 18), Position = Config[key] and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = sw,
    }, { corner(9) })
    bind(sw.MouseButton1Click, function()
        if Locked then return end
        Config[key] = not Config[key]
        local on = Config[key]
        TweenService:Create(knob, TweenInfo.new(0.15), { Position = on and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9) }):Play()
        TweenService:Create(sw, TweenInfo.new(0.15), { BackgroundColor3 = on and C.Accent or C.Off }):Play()
    end)
end

local function cycle(title, desc, key, options, fmt)
    local f = card(title, desc)
    local idx = table.find(options, Config[key]) or 1
    local b = new("TextButton", {
        Position = UDim2.new(1, -66, 0.5, -11), Size = UDim2.fromOffset(58, 22), BackgroundColor3 = C.Off,
        Text = fmt(options[idx]), TextColor3 = C.Title, Font = Enum.Font.GothamBold, TextSize = 11,
        AutoButtonColor = false, Parent = f,
    }, { corner(6), stroke(C.Accent, 1) })
    bind(b.MouseButton1Click, function()
        if Locked then return end
        idx = idx % #options + 1
        Config[key] = options[idx]
        b.Text = fmt(options[idx])
    end)
end

-- Executor capability line
do
    local function mark(ok) return ok and '<font color="#2EC882">✓</font>' or '<font color="#EC4C4C">✗</font>' end
    local f = new("Frame", {
        Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.Input, BorderSizePixel = 0, LayoutOrder = nextOrder(), Parent = Scroll,
    }, { corner(7) })
    new("TextLabel", {
        Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), BackgroundTransparency = 1, RichText = true,
        TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Code, TextSize = 10, TextColor3 = C.Body,
        Text = string.format("writefile %s  appendfile %s  makefolder %s  decompile %s\ngetscripthash %s  bytecode %s  nil %s  running %s",
            mark(Env.writefile), mark(Env.appendfile), mark(Env.makefolder), mark(Env.decompile),
            mark(Env.getscripthash), mark(Env.getscriptbytecode), mark(Env.getnilinstances),
            mark(Env.getrunningscripts or Env.getloadedmodules)),
        Parent = f,
    })
end

section("📂 แหล่งที่จะสแกน")
toggle("Workspace", "แมพ โมเดล Tool และสคริปต์ในโลก", "Workspace")
toggle("ReplicatedStorage", "โมดูล รีโมท ข้อมูลที่แชร์", "ReplicatedStorage")
toggle("ReplicatedFirst", "สคริปต์โหลดหน้าแรก", "ReplicatedFirst")
toggle("StarterGui + StarterPack", "เมนู HUD และ Tool เริ่มต้น", "StarterGui")
toggle("StarterPlayer", "StarterPlayerScripts / CharacterScripts", "StarterPlayer")
toggle("Lighting + SoundService", "บรรยากาศ ท้องฟ้า เสียง", "LightingSound")
toggle("LocalPlayer", "PlayerGui / PlayerScripts / Backpack (ของจริงที่รันอยู่)", "LocalPlayerData")
toggle("Running / Loaded Scripts", "getrunningscripts + getloadedmodules (เก็บตัวที่ซ่อน)", "RunningScripts")
toggle("Nil Instances", "getnilinstances() รวมลูกหลาน", "NilInstances")

section("🧹 ตัวกรอง")
toggle("ข้ามตัวละครผู้เล่นอื่น", "ไม่เอาโมเดลผู้เล่นคนอื่นใน Workspace", "ExcludeCharacters")
toggle("ข้ามสคริปต์มาตรฐาน Roblox", "PlayerModule, ChatScript, RbxCharacterSounds ...", "SkipRobloxDefaults")
toggle("ข้าม Server Script", "Client ไม่มี bytecode ของ Server → decompile ไม่ได้อยู่แล้ว", "SkipServerScripts")

section("🧠 Decompile")
toggle("Decompile สคริปต์", "ใช้ decompiler ของ executor (มี cache ตาม hash)", "Decompile")
cycle("Timeout ต่อสคริปต์", "เลิกรอเมื่อ decompiler ค้าง", "DecompileTimeout", { 3, 5, 8, 12, 20, 30 }, function(v) return v .. "s" end)
cycle("Retry เมื่อพลาด", "ลองใหม่เมื่อ decompile ล้มเหลว", "DecompileRetries", { 0, 1, 2 }, function(v) return v .. "x" end)

section("📦 ไฟล์ผลลัพธ์")
toggle("manifest.json", "รายการสคริปต์ + สถิติ (ไม่มีโค้ด)", "ExportManifest")
toggle("code.json", "ทุกสคริปต์ + path + โค้ดเต็ม", "ExportCode")
toggle("instance.json (Tree)", "ลำดับชั้นทั้งเกม + property (ไฟล์ใหญ่)", "ExportTree")
toggle("ไฟล์ .lua แยกโฟลเดอร์", "src/Workspace/.../Name.client.lua", "ExportLuaFiles")
toggle("Pretty JSON", "เปิด = อ่านง่าย | ปิด = เล็กลง ~40%", "PrettyJSON")
cycle("ความลื่น (FPS)", "งานต่อเฟรม: ต่ำ = ลื่น, สูง = เร็ว", "FrameBudget",
    { 1 / 240, 1 / 120, 1 / 90, 1 / 60, 1 / 30 },
    function(v) return math.floor(v * 1000 + 0.5) .. "ms" end)

-- Footer content
local ProgBg = new("Frame", {
    Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 0, 8), BackgroundColor3 = C.Input,
    BorderSizePixel = 0, Parent = Footer,
}, { corner(4) })
local ProgFill = new("Frame", {
    Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Cyan, BorderSizePixel = 0, Parent = ProgBg,
}, { corner(4) })

local StatusLbl = new("TextLabel", {
    Position = UDim2.fromOffset(8, 16), Size = UDim2.new(1, -16, 0, 15), BackgroundTransparency = 1,
    Text = "พร้อม — กด START เพื่อเริ่ม", TextColor3 = C.Body, Font = Enum.Font.Code, TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = Footer,
})
local StatsLbl = new("TextLabel", {
    Position = UDim2.fromOffset(8, 31), Size = UDim2.new(1, -16, 0, 14), BackgroundTransparency = 1,
    Text = "", TextColor3 = C.Muted, Font = Enum.Font.Code, TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = Footer,
})

local NameBox = new("TextBox", {
    Position = UDim2.fromOffset(8, 48), Size = UDim2.new(1, -16, 0, 24), BackgroundColor3 = C.Input,
    Text = Config.FileName, PlaceholderText = "{PLACE}_{PLACEID}_{TIME}", TextColor3 = C.Title,
    Font = Enum.Font.Gotham, TextSize = 11, ClearTextOnFocus = false, Parent = Footer,
}, { corner(5), stroke(C.Border, 1) })

local StartBtn = new("TextButton", {
    Position = UDim2.fromOffset(8, 78), Size = UDim2.new(0.68, -12, 0, 32), BackgroundColor3 = C.Accent,
    Text = "▶ START DUMP", TextColor3 = C.Title, Font = Enum.Font.GothamBold, TextSize = 13,
    AutoButtonColor = false, Parent = Footer,
}, { corner(8) })
local SideBtn = new("TextButton", {
    Position = UDim2.new(0.68, 0, 0, 78), Size = UDim2.new(0.32, -8, 0, 32), BackgroundColor3 = C.Off,
    Text = "📋 COPY PATH", TextColor3 = C.Body, Font = Enum.Font.GothamBold, TextSize = 11,
    AutoButtonColor = false, Parent = Footer,
}, { corner(8), stroke(C.Border, 1) })

local lastUi = 0
local function ui(force, frac, status, stats, color)
    local now = os.clock()
    if not force and now - lastUi < 0.08 then return end
    lastUi = now
    if frac then ProgFill.Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1) end
    if status then StatusLbl.Text = status end
    if stats then StatsLbl.Text = stats end
    if color then ProgFill.BackgroundColor3 = color end
end

-- =====================================================================
-- DUMP ENGINE
-- =====================================================================

local Running = false
local LastOutput = nil

local function fmtBytes(n)
    if n >= 1048576 then return string.format("%.2f MB", n / 1048576) end
    if n >= 1024 then return string.format("%.1f KB", n / 1024) end
    return n .. " B"
end

local function ensureFolder(path, made)
    if not Env.makefolder or made[path] then return end
    local acc = nil
    for seg in path:gmatch("[^/]+") do
        acc = acc and (acc .. "/" .. seg) or seg
        if not made[acc] then
            local exists = Env.isfolder and select(2, pcall(Env.isfolder, acc)) == true
            if not exists then pcall(Env.makefolder, acc) end
            made[acc] = true
        end
    end
end

local function buildRoots()
    local roots = {}
    local function add(name, inst) if inst then roots[#roots + 1] = { name = name, inst = inst } end end
    local function get(n) local ok, s = pcall(Svc, n); return ok and s or nil end
    if Config.Workspace then add("Workspace", workspace) end
    if Config.ReplicatedStorage then add("ReplicatedStorage", get("ReplicatedStorage")) end
    if Config.ReplicatedFirst then add("ReplicatedFirst", get("ReplicatedFirst")) end
    if Config.StarterGui then add("StarterGui", get("StarterGui")); add("StarterPack", get("StarterPack")) end
    if Config.StarterPlayer then add("StarterPlayer", get("StarterPlayer")) end
    if Config.LightingSound then add("Lighting", get("Lighting")); add("SoundService", get("SoundService")) end
    if Config.LocalPlayerData and LocalPlayer then
        add("PlayerGui", LocalPlayer:FindFirstChildOfClass("PlayerGui"))
        add("PlayerScripts", LocalPlayer:FindFirstChildOfClass("PlayerScripts"))
        add("Backpack", LocalPlayer:FindFirstChildOfClass("Backpack"))
    end
    return roots
end

local function runDump()
    local t0 = os.clock()
    local made = {}
    local stats = {
        instances = 0, scripts = 0, client = 0, server = 0, module = 0,
        decompiled = 0, cached = 0, failed = 0, timeout = 0, skipped = 0,
    }
    local function statLine()
        return string.format("inst %d • scripts %d (C%d S%d M%d) • ok %d cache %d fail %d",
            stats.instances, stats.scripts, stats.client, stats.server, stats.module,
            stats.decompiled, stats.cached, stats.failed + stats.timeout)
    end

    -- Output location
    local prefix = (NameBox.Text ~= "" and NameBox.Text or Config.FileName)
    prefix = prefix:gsub("{TIME}", os.date("%Y%m%d_%H%M%S"))
                   :gsub("{TIMESTAMP}", os.date("%Y%m%d_%H%M%S"))
                   :gsub("{PLACEID}", tostring(game.PlaceId))
                   :gsub("{PLACE}", (sanitizeName(placeInfo.name):gsub("%s", "_"):gsub("%%", "%%%%")))
                   :gsub("%.json$", "")
    prefix = sanitizeName(prefix)

    local useFolders = Env.makefolder ~= nil
    local baseDir = useFolders and (Config.RootFolder .. "/" .. prefix) or nil
    local function outPath(file)
        if useFolders then return baseDir .. "/" .. file end
        return prefix .. "_" .. file
    end
    if useFolders then ensureFolder(baseDir, made) end

    -- Characters to skip
    local skipChars = {}
    if Config.ExcludeCharacters then
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LocalPlayer and pl.Character then skipChars[pl.Character] = true end
        end
    end
    local function inSkippedChar(inst)
        for ch in pairs(skipChars) do
            if inst == ch or inst:IsDescendantOf(ch) then return true end
        end
        return false
    end

    -- ---------------- Phase 1: count ----------------
    local roots = buildRoots()
    local total = 0
    ui(true, 0, "กำลังนับ instance...", nil, C.Gold)
    for _, root in ipairs(roots) do
        local ok, d = pcall(root.inst.GetDescendants, root.inst)
        root.count = ok and #d or 0
        total += root.count
        maybeYield()
    end
    total = math.max(total, 1)

    -- ---------------- Phase 2: scan ----------------
    local scriptList = {}       -- { inst = , kind = , ext = }
    local seenScript = {}
    local treeRoot = Config.ExportTree and { name = "game", className = "DataModel", children = Array() } or nil
    local nodeOf = {}           -- script inst -> tree node (to link file paths)

    local function addScript(inst)
        if seenScript[inst] then return end
        seenScript[inst] = true
        if Config.SkipRobloxDefaults and isRobloxDefault(inst) then return end
        if inSkippedChar(inst) then return end
        local kind, ext = scriptKind(inst)
        scriptList[#scriptList + 1] = { inst = inst, kind = kind, ext = ext }
        stats.scripts += 1
        if kind == "client" then stats.client += 1
        elseif kind == "server" then stats.server += 1
        elseif kind == "module" then stats.module += 1 end
    end

    local function tick()
        stats.instances += 1
        maybeYield()
        ui(false, 0.4 * stats.instances / total, "สแกน... " .. stats.instances .. "/" .. total, statLine(), C.Cyan)
    end

    local function buildNode(inst)
        local node = { name = inst.Name, className = inst.ClassName }
        node.properties = readProps(inst)
        node.attributes = readAttributes(inst)
        node.tags = readTags(inst)
        if isScript(inst) then nodeOf[inst] = node end
        local ok, kids = pcall(inst.GetChildren, inst)
        if ok and #kids > 0 then
            local arr = Array()
            for _, ch in ipairs(kids) do
                if not skipChars[ch] then
                    tick()
                    if isScript(ch) then addScript(ch) end
                    arr[#arr + 1] = buildNode(ch)
                end
            end
            node.children = arr
        end
        return node
    end

    for _, root in ipairs(roots) do
        ui(true, nil, "สแกน " .. root.name .. "...", nil, C.Cyan)
        if treeRoot then
            treeRoot.children[#treeRoot.children + 1] = buildNode(root.inst)
        else
            local ok, desc = pcall(root.inst.GetDescendants, root.inst)
            if ok then
                for _, inst in ipairs(desc) do
                    tick()
                    if isScript(inst) then addScript(inst) end
                end
            end
        end
    end

    -- Nil instances
    if Config.NilInstances and Env.getnilinstances then
        ui(true, nil, "สแกน nil instances...", nil, C.Gold)
        local ok, nils = pcall(Env.getnilinstances)
        if ok and type(nils) == "table" then
            local nilFolder = treeRoot and { name = "NilInstances", className = "Folder", children = Array() }
            for _, inst in ipairs(nils) do
                if typeof(inst) == "Instance" and inst ~= game and inst.Parent == nil then
                    tick()
                    if isScript(inst) then addScript(inst) end
                    local okD, d = pcall(inst.GetDescendants, inst)
                    if okD then
                        for _, x in ipairs(d) do
                            if isScript(x) then addScript(x) end
                        end
                    end
                    if nilFolder then nilFolder.children[#nilFolder.children + 1] = buildNode(inst) end
                end
            end
            if nilFolder then treeRoot.children[#treeRoot.children + 1] = nilFolder end
        end
    end

    -- Running scripts / loaded modules (catches hidden ones)
    if Config.RunningScripts then
        ui(true, nil, "เก็บ running scripts / loaded modules...", nil, C.Gold)
        for _, getter in ipairs({ Env.getrunningscripts, Env.getloadedmodules }) do
            if getter then
                local ok, list = pcall(getter)
                if ok and type(list) == "table" then
                    for _, inst in ipairs(list) do
                        if typeof(inst) == "Instance" and isScript(inst) then addScript(inst) end
                        maybeYield()
                    end
                end
            end
        end
    end

    -- ---------------- Phase 3: decompile ----------------
    local records = Array()
    local usedPaths = {}
    local nScripts = math.max(#scriptList, 1)

    for i, s in ipairs(scriptList) do
        local inst = s.inst
        ui(false, 0.4 + 0.5 * (i - 1) / nScripts,
            string.format("Decompile %d/%d  %s", i, #scriptList, inst.Name), statLine(), C.Accent)

        local src, status, hash = getSource(inst, s.kind)
        if status == "decompiled" or status == "source" then stats.decompiled += 1
        elseif status == "cached" then stats.cached += 1
        elseif status == "timeout" then stats.timeout += 1
        elseif status == "failed" or status == "unavailable" then stats.failed += 1
        else stats.skipped += 1 end

        -- unique filesystem path
        local segs = pathSegments(inst)
        local fsPath = table.concat(segs, "/") .. s.ext
        if usedPaths[fsPath] then
            local n = usedPaths[fsPath] + 1
            usedPaths[fsPath] = n
            fsPath = table.concat(segs, "/") .. "~" .. n .. s.ext
        end
        usedPaths[fsPath] = usedPaths[fsPath] or 1

        local rec = {
            name = inst.Name,
            className = inst.ClassName,
            kind = s.kind,
            path = safeFullName(inst),
            filesystemPath = fsPath,
            status = status,
            hash = hash,
            lines = countLines(src),
            sizeBytes = #src,
            source = src,
        }
        records[#records + 1] = rec
        if nodeOf[inst] then nodeOf[inst].scriptFile = fsPath end
        maybeYield()
    end

    table.sort(records, function(a, b) return a.filesystemPath:lower() < b.filesystemPath:lower() end)

    -- ---------------- Phase 4: write ----------------
    local services = Array()
    for _, root in ipairs(roots) do services[#services + 1] = root.name end

    local meta = {
        tool = "DumpMB Pro",
        toolVersion = VERSION,
        format = "rbxlx-export",
        version = 2,
        exportTimestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
        services = services,
        source = {
            file = placeInfo.name, creator = placeInfo.creator, placeId = placeInfo.placeId,
            gameId = placeInfo.gameId, jobId = placeInfo.jobId, placeVersion = placeInfo.placeVersion,
        },
        stats = {
            totalInstances = stats.instances, totalScripts = stats.scripts,
            clientScripts = stats.client, serverScripts = stats.server, moduleScripts = stats.module,
            decompiled = stats.decompiled, cached = stats.cached, failed = stats.failed,
            timeout = stats.timeout, skipped = stats.skipped,
        },
    }

    local written, errors, bytes = Array(), Array(), 0
    local function save(file, data)
        ui(true, nil, "เขียน " .. file .. "...", nil, C.Gold)
        local ok, err, size = writeJSON(outPath(file), data)
        if ok then written[#written + 1] = file; bytes += size
        else errors[#errors + 1] = file .. ": " .. tostring(err) end
    end

    if Config.ExportManifest then
        ui(true, 0.9, nil, nil, C.Gold)
        local list = Array()
        for _, r in ipairs(records) do
            list[#list + 1] = {
                name = r.name, className = r.className, kind = r.kind, path = r.path,
                filesystemPath = r.filesystemPath, status = r.status, hash = r.hash,
                lines = r.lines, sizeBytes = r.sizeBytes,
            }
        end
        local m = table.clone(meta); m.scripts = list
        save("manifest.json", m)
    end

    if Config.ExportCode then
        ui(true, 0.93, nil, nil, C.Gold)
        local m = table.clone(meta); m.scripts = records
        save("code.json", m)
    end

    if Config.ExportTree and treeRoot then
        ui(true, 0.96, nil, nil, C.Gold)
        local m = table.clone(meta); m.tree = treeRoot
        save("instance.json", m)
    end

    if Config.ExportLuaFiles and Env.writefile then
        local srcBase = useFolders and (baseDir .. "/src") or (prefix .. "_src")
        local okCount = 0
        for i, r in ipairs(records) do
            ui(false, 0.96 + 0.04 * i / #records, "เขียน .lua " .. i .. "/" .. #records, nil, C.Gold)
            local full = srcBase .. "/" .. r.filesystemPath
            if useFolders then
                local dir = full:match("^(.*)/[^/]+$")
                if dir then ensureFolder(dir, made) end
            else
                full = srcBase .. "_" .. r.filesystemPath:gsub("/", ".")
            end
            local ok = pcall(Env.writefile, full, fixUtf8(r.source))
            if ok then okCount += 1; bytes += #r.source end
            maybeYield()
        end
        written[#written + 1] = okCount .. " .lua"
    end

    local dt = os.clock() - t0
    LastOutput = useFolders and baseDir or (prefix .. "_*.json")
    return {
        written = written, errors = errors, bytes = bytes, seconds = dt,
        stats = stats, statLine = statLine(), out = LastOutput,
    }
end

local function setIdle()
    Running, Locked = false, false
    StartBtn.Text = "▶ START DUMP"
    StartBtn.BackgroundColor3 = C.Accent
    SideBtn.Text = "📋 COPY PATH"
end

bind(StartBtn.MouseButton1Click, function()
    if Running then return end
    Running, Locked, Cancelled = true, true, false
    lastYield = os.clock()
    table.clear(SourceCache)
    StartBtn.Text = "⏳ กำลังทำงาน..."
    StartBtn.BackgroundColor3 = C.Off
    SideBtn.Text = "■ CANCEL"

    task.spawn(function()
        local ok, res = pcall(runDump)
        if not ok then
            if res == CANCEL then
                ui(true, 0, "ยกเลิกแล้ว", nil, C.Red)
            else
                ui(true, 1, "ERROR: " .. tostring(res), nil, C.Red)
                warn("[DumpMB Pro] " .. tostring(res))
            end
        elseif #res.errors > 0 and #res.written == 0 then
            ui(true, 1, "✕ เขียนไฟล์ไม่ได้: " .. res.errors[1], res.statLine, C.Red)
        else
            ui(true, 1, string.format("✓ เสร็จ %.1fs • %s • %s", res.seconds, fmtBytes(res.bytes), table.concat(res.written, ", ")),
                res.statLine, C.Green)
            print(string.format("[DumpMB Pro] %s -> %s (%s, %.1fs)", res.statLine, res.out, fmtBytes(res.bytes), res.seconds))
            for _, e in ipairs(res.errors) do warn("[DumpMB Pro] write error: " .. e) end
        end
        setIdle()
    end)
end)

bind(SideBtn.MouseButton1Click, function()
    if Running then
        Cancelled = true
        SideBtn.Text = "กำลังหยุด..."
        return
    end
    if LastOutput and Env.setclipboard then
        pcall(Env.setclipboard, "workspace/" .. LastOutput)
        SideBtn.Text = "✓ COPIED"
        task.delay(1.5, function() if not Running then SideBtn.Text = "📋 COPY PATH" end end)
    elseif LastOutput then
        StatusLbl.Text = "ไฟล์อยู่ที่: workspace/" .. LastOutput
    end
end)

-- =====================================================================
-- VISIBILITY
-- =====================================================================

local visible = true
local function setVisible(v) visible = v; Window.Visible = v end

bind(MinBtn.MouseButton1Click, function() setVisible(false) end)
bind(Pill.MouseButton1Click, function()
    if PillDrag.moved then PillDrag.moved = false return end
    setVisible(not visible)
end)
bind(CloseBtn.MouseButton1Click, function()
    Cancelled = true
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    ScreenGui:Destroy()
end)
bind(UserInputService.InputBegan, function(input, gp)
    if not gp and input.KeyCode == Enum.KeyCode.RightShift then setVisible(not visible) end
end)

print("[DumpMB Pro v" .. VERSION .. "] loaded — RightShift / ปุ่ม 💾 เพื่อเปิด-ปิด")
