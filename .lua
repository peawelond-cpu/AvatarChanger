local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local AvatarEditorService = game:GetService("AvatarEditorService")
local InsertService = game:GetService("InsertService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local ENV = (type(getgenv) == "function" and getgenv()) or _G

for _, env in ipairs({ENV, _G}) do
    local oldCleanup = rawget(env, "R6AvatarChangerCleanup")
    if typeof(oldCleanup) == "function" then pcall(oldCleanup) end
end

local GuiParent = CoreGui
pcall(function()
    if typeof(gethui) == "function" then GuiParent = gethui() end
end)

local GUI_NAME = "R6AvatarChangerUI"
local NOTIFY_NAME = "R6AvatarChangerNotify"
for _, name in ipairs({GUI_NAME, NOTIFY_NAME, "R6AvatarChangerExecutorV4", "R6AvatarChangerNotifications"}) do
    local old = GuiParent:FindFirstChild(name)
    if old then pcall(function() old:Destroy() end) end
end
pcall(function()
    local blur = Lighting:FindFirstChild("R6AvatarChangerBlur")
    if blur then blur:Destroy() end
end)
-- ================= KEY SYSTEM =================
local KEY_VALUE = "PEAWELOND"
local KEY_LINK = "https://linkvertise.com/9449782/rs8YaMTyYNle"
local KEY_DURATION = 6 * 60 * 60 -- 6 часов
local KEY_FOLDER = "R6AvatarChanger"
local KEY_FILE = KEY_FOLDER .. "/Key.dat"
local KEY_GUI_NAME = "R6AvatarChangerKey"

do
    local oldKeyGui = GuiParent:FindFirstChild(KEY_GUI_NAME)
    if oldKeyGui then pcall(function() oldKeyGui:Destroy() end) end
end

local function KeyFilesOk()
    return typeof(readfile) == "function" and typeof(writefile) == "function"
        and typeof(isfile) == "function" and typeof(isfolder) == "function"
        and typeof(makefolder) == "function"
end

local function LoadSavedKey()
    local key, savedAt
    if KeyFilesOk() then
        pcall(function()
            if isfile(KEY_FILE) then
                key, savedAt = readfile(KEY_FILE):match("^([^\n]*)\n(%d+)")
            end
        end)
    end
    if not key then
        local mem = rawget(ENV, "R6AvatarChangerKey")
        if type(mem) == "table" then key, savedAt = mem.key, mem.savedAt end
    end
    return key, tonumber(savedAt)
end

local function SaveKey(key)
    local now = os.time()
    ENV.R6AvatarChangerKey = {key = key, savedAt = now}
    if KeyFilesOk() then
        pcall(function()
            if not isfolder(KEY_FOLDER) then makefolder(KEY_FOLDER) end
            writefile(KEY_FILE, key .. "\n" .. tostring(now))
        end)
    end
    return now
end

local function ClearSavedKey()
    ENV.R6AvatarChangerKey = nil
    if KeyFilesOk() and typeof(delfile) == "function" then
        pcall(function() if isfile(KEY_FILE) then delfile(KEY_FILE) end end)
    end
end

local function IsKeyValid(key, savedAt)
    if key ~= KEY_VALUE or not savedAt then return false end
    local now = os.time()
    if savedAt > now + 300 then return false end -- защита от перевода часов назад
    return now - savedAt < KEY_DURATION
end

local function RunKeyGate()
    local savedKey, savedAt = LoadSavedKey()
    if IsKeyValid(savedKey, savedAt) then return true, savedAt end
    if savedKey then ClearSavedKey() end

    local function new(class, props, parent)
        local o = Instance.new(class)
        for k, v in pairs(props) do o[k] = v end
        o.Parent = parent
        return o
    end
    local function round(o, r) new("UICorner", {CornerRadius = UDim.new(0, r)}, o) end

    local kg = new("ScreenGui", {
        Name = KEY_GUI_NAME,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 10001,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, GuiParent)

    local frame = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(380, 232),
        BackgroundColor3 = Color3.fromRGB(12, 15, 24),
        BorderSizePixel = 0,
    }, kg)
    round(frame, 16)
    new("UIStroke", {Color = Color3.fromRGB(90, 102, 132), Transparency = 0.45}, frame)
    do
        local cam = workspace.CurrentCamera
        if cam then
            local vp = cam.ViewportSize
            new("UIScale", {Scale = math.clamp(math.min((vp.X - 24) / 380, (vp.Y - 24) / 232), 0.6, 1)}, frame)
        end
    end

    new("TextLabel", {
        Position = UDim2.fromOffset(20, 14),
        Size = UDim2.new(1, -70, 0, 24),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.fromRGB(238, 241, 248),
        Text = "Avatar Changer · Key",
    }, frame)

    local closeKey = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 12),
        Size = UDim2.fromOffset(28, 28),
        BackgroundColor3 = Color3.fromRGB(32, 39, 60),
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Font = Enum.Font.GothamBold,
        TextSize = 16,
        TextColor3 = Color3.fromRGB(238, 241, 248),
        Text = "×",
    }, frame)
    round(closeKey, 8)

    new("TextLabel", {
        Position = UDim2.fromOffset(20, 42),
        Size = UDim2.new(1, -40, 0, 32),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextColor3 = Color3.fromRGB(150, 158, 178),
        Text = "Press Get Key, complete the link and paste the key below. The key is valid for 6 hours.",
    }, frame)

    local box = new("TextBox", {
        Position = UDim2.fromOffset(20, 84),
        Size = UDim2.new(1, -40, 0, 38),
        BackgroundColor3 = Color3.fromRGB(16, 20, 32),
        BorderSizePixel = 0,
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = Color3.fromRGB(238, 241, 248),
        PlaceholderText = "Enter key...",
        PlaceholderColor3 = Color3.fromRGB(150, 158, 178),
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = "",
    }, frame)
    round(box, 10)
    new("UIPadding", {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, box)

    local getBtn = new("TextButton", {
        Position = UDim2.fromOffset(20, 134),
        Size = UDim2.new(0.5, -26, 0, 36),
        BackgroundColor3 = Color3.fromRGB(32, 39, 60),
        BorderSizePixel = 0,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextColor3 = Color3.fromRGB(238, 241, 248),
        Text = "Get Key",
    }, frame)
    round(getBtn, 9)

    local checkBtn = new("TextButton", {
        Position = UDim2.new(0.5, 6, 0, 134),
        Size = UDim2.new(0.5, -26, 0, 36),
        BackgroundColor3 = Color3.fromRGB(98, 160, 226),
        BorderSizePixel = 0,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextColor3 = Color3.new(1, 1, 1),
        Text = "Check Key",
    }, frame)
    round(checkBtn, 9)

    local status = new("TextLabel", {
        Position = UDim2.fromOffset(20, 182),
        Size = UDim2.new(1, -40, 0, 34),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextColor3 = Color3.fromRGB(150, 158, 178),
        Text = "",
    }, frame)

    local result, newSavedAt = nil, nil

    getBtn.Activated:Connect(function()
        local clip = (typeof(setclipboard) == "function" and setclipboard)
            or (typeof(toclipboard) == "function" and toclipboard)
        local copied = clip and pcall(clip, KEY_LINK)
        if copied then
            status.TextColor3 = Color3.fromRGB(74, 194, 119)
            status.Text = "Link copied! Open it in your browser to get the key."
        else
            box.Text = KEY_LINK
            status.TextColor3 = Color3.fromRGB(226, 176, 71)
            status.Text = "Copy the link from the field above and open it in your browser."
        end
    end)

    local function check()
        if result ~= nil then return end
        local entered = tostring(box.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if string.upper(entered) == KEY_VALUE then
            newSavedAt = SaveKey(KEY_VALUE)
            status.TextColor3 = Color3.fromRGB(74, 194, 119)
            status.Text = "Key accepted! Loading..."
            task.wait(0.4)
            result = true
        else
            status.TextColor3 = Color3.fromRGB(215, 82, 89)
            status.Text = "Invalid key. Press Get Key to get a new one."
        end
    end

    checkBtn.Activated:Connect(check)
    box.FocusLost:Connect(function(enter) if enter then check() end end)
    closeKey.Activated:Connect(function() result = false end)

    while result == nil do task.wait(0.1) end
    pcall(function() kg:Destroy() end)
    return result, newSavedAt
end

local KeyOk, KeySavedAt = RunKeyGate()
if not KeyOk then return end
KeyExpiresAt = KeySavedAt + KEY_DURATION
-- ============== END KEY SYSTEM ==============
closed = false
busy = false
connections = {}

function Track(c)
    table.insert(connections, c)
    return c
end

function SafeDestroy(o)
    if o then pcall(function() o:Destroy() end) end
end

function trim(s)
    return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

function ParseBool(v, default)
    v = tostring(v or ""):lower()
    if v == "true" or v == "1" or v == "yes" then return true end
    if v == "false" or v == "0" or v == "no" then return false end
    return default
end

local function fnExists(f) return typeof(f) == "function" end
FilesOk = fnExists(readfile) and fnExists(writefile) and fnExists(isfile) and fnExists(isfolder) and fnExists(makefolder)
FavFilesOk = FilesOk and fnExists(listfiles) and fnExists(delfile)

FAV_ROOT = "R6AvatarChanger"
FAV_FOLDER = FAV_ROOT .. "/Favourites"
BG_FOLDER = FAV_ROOT .. "/Background"
SETTINGS_FILE = FAV_ROOT .. "/Settings.ini"

function EnsureFolder(path)
    pcall(function()
        if not isfolder(path) then makefolder(path) end
    end)
end

if FilesOk then
    EnsureFolder(FAV_ROOT)
    EnsureFolder(FAV_FOLDER)
    EnsureFolder(BG_FOLDER)
end

Settings = {
    Theme = "Midnight",
    Glass = 2,
    GuiKey = "RightShift",
    AutoHide = true,
    AutoReapply = true,
    Notifications = true,
    BackgroundURL = "",
    BackgroundMode = "Cover",
    AutoSkinEnabled = false,
    AutoSkinQuery = "",
    AutoSkinHeadless = false,
    AutoSkinKorblox = false,
    UiX = -1,
    UiY = -1,
    MobileX = -1,
    MobileY = -1,
    AutoUpdateFavs = true,
}
SETTING_ORDER = {"Theme", "Glass", "GuiKey", "AutoHide", "AutoReapply", "Notifications", "BackgroundURL", "BackgroundMode",
    "AutoSkinEnabled", "AutoSkinQuery", "AutoSkinHeadless", "AutoSkinKorblox", "UiX", "UiY", "MobileX", "MobileY", "AutoUpdateFavs"}
LEGACY_SETTING_KEYS = {AutoHideEnabled = "AutoHide"}

function LoadSettings()
    if not FilesOk then return end
    local okExists, exists = pcall(isfile, SETTINGS_FILE)
    if not okExists or not exists then return end
    local ok, data = pcall(readfile, SETTINGS_FILE)
    if not ok or type(data) ~= "string" then return end
    local backgroundDisabled = false
    for line in data:gmatch("[^\r\n]+") do
        local key, value = line:match("^%s*([%w_]+)%s*=(.*)$")
        if key == "BackgroundEnabled" and ParseBool(value, true) == false then
            backgroundDisabled = true
        end
        key = key and (LEGACY_SETTING_KEYS[key] or key)
        local current = key and Settings[key]
        if current ~= nil then
            if type(current) == "boolean" then
                Settings[key] = ParseBool(value, current)
            elseif type(current) == "number" then
                Settings[key] = tonumber(value) or current
            else
                Settings[key] = trim(value)
            end
        end
    end
    if backgroundDisabled then Settings.BackgroundURL = "" end
    Settings.Glass = math.clamp(math.floor(Settings.Glass), 1, 3)
end

function SaveSettings()
    if not FilesOk then return false end
    local lines = {}
    for _, key in ipairs(SETTING_ORDER) do
        local v = Settings[key]
        if type(v) == "boolean" then v = v and "true" or "false" end
        table.insert(lines, key .. "=" .. tostring(v))
    end
    return pcall(writefile, SETTINGS_FILE, table.concat(lines, "\n"))
end

LoadSettings()

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

ThemePresets = {
    Midnight = {bg = rgb(12, 15, 24), surface = rgb(22, 27, 42), surface2 = rgb(30, 37, 58), input = rgb(16, 20, 32), button = rgb(32, 39, 60), hover = rgb(46, 55, 82), stroke = rgb(90, 102, 132), text = rgb(238, 241, 248), dim = rgb(150, 158, 178), accent = rgb(98, 160, 226)},
    Ocean = {bg = rgb(7, 17, 27), surface = rgb(13, 34, 49), surface2 = rgb(18, 46, 64), input = rgb(9, 24, 36), button = rgb(18, 44, 62), hover = rgb(28, 62, 86), stroke = rgb(60, 104, 128), text = rgb(235, 248, 255), dim = rgb(138, 178, 198), accent = rgb(74, 185, 232)},
    Violet = {bg = rgb(15, 11, 24), surface = rgb(32, 22, 46), surface2 = rgb(44, 31, 62), input = rgb(22, 15, 33), button = rgb(44, 31, 62), hover = rgb(62, 44, 86), stroke = rgb(110, 88, 138), text = rgb(248, 242, 255), dim = rgb(181, 162, 198), accent = rgb(159, 118, 242)},
    Rose = {bg = rgb(22, 11, 17), surface = rgb(46, 23, 33), surface2 = rgb(60, 30, 43), input = rgb(30, 15, 22), button = rgb(60, 30, 43), hover = rgb(82, 42, 58), stroke = rgb(132, 86, 100), text = rgb(255, 244, 248), dim = rgb(199, 164, 176), accent = rgb(236, 105, 146)},
    Emerald = {bg = rgb(8, 19, 16), surface = rgb(16, 38, 31), surface2 = rgb(22, 52, 42), input = rgb(11, 27, 22), button = rgb(22, 52, 42), hover = rgb(32, 72, 58), stroke = rgb(68, 118, 98), text = rgb(239, 251, 246), dim = rgb(142, 181, 166), accent = rgb(80, 204, 154)},
    Mono = {bg = rgb(12, 12, 12), surface = rgb(28, 28, 28), surface2 = rgb(38, 38, 38), input = rgb(18, 18, 18), button = rgb(40, 40, 40), hover = rgb(56, 56, 56), stroke = rgb(100, 100, 100), text = rgb(245, 245, 245), dim = rgb(165, 165, 165), accent = rgb(215, 215, 215), onAccent = rgb(20, 20, 20)},
}
THEME_ORDER = {"Midnight", "Ocean", "Violet", "Rose", "Emerald", "Mono"}
for _, preset in pairs(ThemePresets) do
    preset.success = preset.success or rgb(74, 194, 119)
    preset.warning = preset.warning or rgb(226, 176, 71)
    preset.danger = preset.danger or rgb(215, 82, 89)
    preset.fav = preset.fav or rgb(236, 190, 80)
    preset.white = Color3.new(1, 1, 1)
    preset.onAccent = preset.onAccent or Color3.new(1, 1, 1)
end
if not ThemePresets[Settings.Theme] then Settings.Theme = "Midnight" end

Theme = {}
for k, v in pairs(ThemePresets[Settings.Theme]) do Theme[k] = v end

GLASS_OFFSET = {-0.22, 0, 0.16}
GLASS_NAMES = {"Solid", "Glass", "Clear"}

function GlassAlpha(base)
    return math.clamp(base + (GLASS_OFFSET[Settings.Glass] or 0), 0, 0.95)
end

ThemeRegistry = {}
ThemeHooks = {}
Refreshers = {}
HoverRole = setmetatable({}, {__mode = "k"})

function PaintEntry(e)
    pcall(function()
        e.obj[e.prop] = Theme[e.role]
        if e.base then e.obj.BackgroundTransparency = GlassAlpha(e.base) end
    end)
end

function Paint(obj, prop, role, base)
    if not obj then return obj end
    local entry = {obj = obj, prop = prop, role = role, base = base}
    table.insert(ThemeRegistry, entry)
    PaintEntry(entry)
    return obj
end

function Bg(obj, role, base) return Paint(obj, "BackgroundColor3", role, base) end
function Fg(obj, role) return Paint(obj, "TextColor3", role) end

function AddThemeHook(fn) table.insert(ThemeHooks, fn) end

function RunRefreshers()
    for _, fn in ipairs(Refreshers) do pcall(fn) end
end

function PruneThemeRegistry()
    local alive = {}
    for _, e in ipairs(ThemeRegistry) do
        if e.obj and e.obj.Parent then table.insert(alive, e) end
    end
    ThemeRegistry = alive
end

function ApplyTheme(name)
    if not ThemePresets[name] then name = "Midnight" end
    Settings.Theme = name
    for k, v in pairs(ThemePresets[name]) do Theme[k] = v end
    PruneThemeRegistry()
    for _, e in ipairs(ThemeRegistry) do PaintEntry(e) end
    for _, fn in ipairs(ThemeHooks) do pcall(fn) end
    RunRefreshers()
end

function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end

function corner(o, px)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, px or 8)
    c.Parent = o
    return c
end

function newStroke(o, transparency)
    local s = Instance.new("UIStroke")
    s.Thickness = 1
    s.Transparency = transparency or 0.55
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = o
    Paint(s, "Color", "stroke")
    return s
end

function Label(parent, props, role)
    props.BackgroundTransparency = 1
    props.BorderSizePixel = 0
    props.Font = props.Font or Enum.Font.Gotham
    props.TextSize = props.TextSize or 12
    props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
    local l = make("TextLabel", props, parent)
    Fg(l, role or "text")
    return l
end

function HoverColor(role)
    if role == "button" then return Theme.hover end
    return Theme[role]:Lerp(Color3.new(1, 1, 1), 0.12)
end

function Button(parent, pos, size, text, role, textSize)
    role = role or "button"
    local b = make("TextButton", {
        Position = pos or UDim2.new(),
        Size = size,
        Text = text,
        Font = Enum.Font.GothamBold,
        TextSize = textSize or 12,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
    corner(b, 9)
    Bg(b, role, role == "button" and 0.3 or 0.06)
    Fg(b, role == "button" and "text" or (role == "accent" and "onAccent" or "white"))
    if role == "button" then newStroke(b, 0.7) end
    HoverRole[b] = role
    Track(b.MouseEnter:Connect(function()
        local r = HoverRole[b]
        if r then b.BackgroundColor3 = HoverColor(r) end
    end))
    Track(b.MouseLeave:Connect(function()
        local r = HoverRole[b]
        if r then b.BackgroundColor3 = Theme[r] end
    end))
    return b
end

notifyCooldown = {}
function Notify(title, text, duration, key)
    if not Settings.Notifications or closed then return end
    key = key or (tostring(title) .. ":" .. tostring(text))
    local now = os.clock()
    if notifyCooldown[key] and now - notifyCooldown[key] < 1.5 then return end
    notifyCooldown[key] = now

    local root = GuiParent:FindFirstChild(NOTIFY_NAME)
    if not root then
        root = make("ScreenGui", {
            Name = NOTIFY_NAME,
            ResetOnSpawn = false,
            IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            DisplayOrder = 10000,
        }, GuiParent)
        local holder = make("Frame", {
            Name = "Holder",
            AnchorPoint = Vector2.new(1, 1),
            Position = UDim2.new(1, -16, 1, -16),
            Size = UDim2.fromOffset(300, 340),
            BackgroundTransparency = 1,
        }, root)
        make("UIListLayout", {
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 8),
        }, holder)
    end
    local holder = root:FindFirstChild("Holder")
    if not holder then return end

    local card = make("Frame", {
        Size = UDim2.new(1, 0, 0, 62),
        BackgroundColor3 = Theme.surface,
        BackgroundTransparency = GlassAlpha(0.2),
        BorderSizePixel = 0,
        LayoutOrder = math.floor(now * 1000),
    }, holder)
    corner(card, 12)
    local s = Instance.new("UIStroke")
    s.Color = Theme.stroke
    s.Transparency = 0.55
    s.Parent = card
    local bar = make("Frame", {
        Position = UDim2.fromOffset(0, 10),
        Size = UDim2.new(0, 3, 1, -20),
        BackgroundColor3 = Theme.accent,
        BorderSizePixel = 0,
    }, card)
    corner(bar, 2)
    make("TextLabel", {
        Position = UDim2.fromOffset(14, 8),
        Size = UDim2.new(1, -24, 0, 18),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextColor3 = Theme.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = tostring(title or "Avatar Changer"),
    }, card)
    make("TextLabel", {
        Position = UDim2.fromOffset(14, 27),
        Size = UDim2.new(1, -24, 0, 30),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextColor3 = Theme.dim,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Text = tostring(text or ""),
    }, card)

    task.delay(duration or 3, function()
        if not card.Parent then return end
        pcall(function()
            TweenService:Create(card, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
            for _, d in ipairs(card:GetDescendants()) do
                if d:IsA("TextLabel") then
                    TweenService:Create(d, TweenInfo.new(0.2), {TextTransparency = 1}):Play()
                elseif d:IsA("Frame") then
                    TweenService:Create(d, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
                end
            end
        end)
        task.wait(0.22)
        SafeDestroy(card)
    end)
end

FAKE_KORBLOX_MESH_ID = "101851696"
FAKE_KORBLOX_TEXTURE_ID = "101851254"
KORBLOX_RIGHT_LEG_ID = 139607718
FakeHeadlessEnabled = false
FakeKorbloxEnabled = false
AutoKorbloxForSkin = false

selectedUserId, selectedName, selectedThumb = nil, nil, ""
activeSkinUserId, activeSkinName, activeSkinDescription, activeSkinRigType = nil, nil, nil, nil
AnimationBaselineByCharacter = setmetatable({}, {__mode = "k"})
activeHairTemplates = {}
ActiveAppearanceGuardDescription = nil
ActiveTargetBodyColors = {}
AppearanceToken = 0
ActiveTemporaryAvatarModel = nil

function DescriptionHasKorblox(d)
    if not d then return false end
    local ok, v = pcall(function() return d.RightLeg end)
    return ok and tonumber(v) == KORBLOX_RIGHT_LEG_ID
end

function GetCharacter()
    local c = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local h = c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid", 5)
    return c, h
end

function IsR6(h) return h and h.RigType == Enum.HumanoidRigType.R6 end
function IsR15(h) return h and h.RigType == Enum.HumanoidRigType.R15 end
function IsSupportedRig(h) return IsR6(h) or IsR15(h) end
function GetRigName(h)
    if IsR6(h) then return "R6" end
    if IsR15(h) then return "R15" end
    return "Unknown"
end

RIG_BODY_PARTS = {
    [Enum.HumanoidRigType.R6] = {"Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"},
    [Enum.HumanoidRigType.R15] = {
        "Head", "UpperTorso", "LowerTorso",
        "LeftUpperArm", "LeftLowerArm", "LeftHand",
        "RightUpperArm", "RightLowerArm", "RightHand",
        "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
        "RightUpperLeg", "RightLowerLeg", "RightFoot",
    },
}

function GetRigBodyParts(humanoid)
    if not humanoid then return {} end
    return RIG_BODY_PARTS[humanoid.RigType] or {}
end

function ResolveUserId(q)
    q = trim(q)
    if q == "" then return nil, "Enter a username or UserId." end
    local n = tonumber(q)
    if n and n >= 1 then return math.floor(n) end
    local ok, id = pcall(function() return Players:GetUserIdFromNameAsync(q) end)
    if ok and id then return id end
    return nil, "Username not found."
end

DescriptionCache = {}
ThumbnailCache = {}
NameCache = {}

function CacheKey(uid)
    uid = tonumber(uid)
    return uid and tostring(uid) or nil
end

function GetTargetAvatarRigType(uid)
    uid = tonumber(uid)
    if not uid or uid < 1 then return nil end
    local ok, info = pcall(function() return Players:GetCharacterAppearanceInfoAsync(uid) end)
    if not ok or type(info) ~= "table" then return nil end
    local rig = string.upper(tostring(info.playerAvatarType or ""))
    if rig == "R6" or rig == "R15" then return rig end
    return nil
end

ANIM_PATHS = {
    run = {"run", "RunAnim"},
    walk = {"walk", "WalkAnim"},
    jump = {"jump", "JumpAnim"},
    fall = {"fall", "FallAnim"},
    swim = {"swim", "Swim"},
    swimidle = {"swimidle", "SwimIdle"},
    climb = {"climb", "ClimbAnim"},
    idle1 = {"idle", "Animation1"},
    idle2 = {"idle", "Animation2"},
}

function FindAnimateObject(root, names)
    local obj = root
    for _, name in ipairs(names) do
        obj = obj and obj:FindFirstChild(name)
        if not obj then return nil end
    end
    return obj
end

function CaptureCharacterAnimationBaseline(character)
    if not character then return nil end
    if AnimationBaselineByCharacter[character] then return AnimationBaselineByCharacter[character] end
    local animate = character:FindFirstChild("Animate")
    if not animate then return nil end
    local baseline = {}
    for key, path in pairs(ANIM_PATHS) do
        local obj = FindAnimateObject(animate, path)
        if obj then
            local ok, id = pcall(function() return obj.AnimationId end)
            if ok and type(id) == "string" then baseline[key] = id end
        end
    end
    AnimationBaselineByCharacter[character] = baseline
    return baseline
end

function RestoreAnimationBaseline(character, baseline)
    if not character or not baseline then return end
    local animate = character:FindFirstChild("Animate")
    if not animate then return end
    for key, path in pairs(ANIM_PATHS) do
        local id = baseline[key]
        local obj = id and FindAnimateObject(animate, path)
        if obj then pcall(function() obj.AnimationId = id end) end
    end
    pcall(function()
        local wasDisabled = animate.Disabled
        animate.Disabled = true
        task.wait()
        animate.Disabled = wasDisabled
    end)
end

function GetDescription(uid, forceRefresh)
    uid = tonumber(uid)
    if not uid then return nil end
    local key = CacheKey(uid)
    if not forceRefresh and DescriptionCache[key] then
        local ok, clone = pcall(function() return DescriptionCache[key]:Clone() end)
        if ok and clone then return clone end
    end
    local ok, d = pcall(function() return Players:GetHumanoidDescriptionFromUserIdAsync(uid) end)
    if not ok or not d then
        ok, d = pcall(function() return Players:GetHumanoidDescriptionFromUserId(uid) end)
    end
    if not ok or not d then return nil end
    SafeDestroy(DescriptionCache[key])
    DescriptionCache[key] = d:Clone()
    return d
end

function GetCachedName(uid)
    uid = tonumber(uid)
    if not uid then return nil end
    local key = CacheKey(uid)
    if NameCache[key] then return NameCache[key] end
    local ok, name = pcall(function() return Players:GetNameFromUserIdAsync(uid) end)
    if ok and name then
        NameCache[key] = name
        return name
    end
    return "UserId " .. tostring(uid)
end

function GetThumbnail(uid)
    uid = tonumber(uid)
    if not uid then return "" end
    local key = CacheKey(uid)
    if ThumbnailCache[key] then return ThumbnailCache[key] end
    local result = ""
    for _, kind in ipairs({Enum.ThumbnailType.AvatarBust, Enum.ThumbnailType.HeadShot}) do
        local ok, img = pcall(function()
            return Players:GetUserThumbnailAsync(uid, kind, Enum.ThumbnailSize.Size150x150)
        end)
        if ok and type(img) == "string" and img ~= "" then
            result = img
            break
        end
    end
    ThumbnailCache[key] = result
    return result
end

SCALE_PROP = {
    BodyTypeScale = "BodyTypeScale",
    BodyHeightScale = "HeightScale",
    BodyWidthScale = "WidthScale",
    BodyDepthScale = "DepthScale",
    BodyProportionScale = "ProportionScale",
    HeadScale = "HeadScale",
}

function ApplyBodyScales(humanoid, description)
    if not humanoid or not description then return end
    for scaleName, descProp in pairs(SCALE_PROP) do
        pcall(function()
            local sv = humanoid:FindFirstChild(scaleName)
            local val = description[descProp]
            if sv and val ~= nil then sv.Value = val end
        end)
    end
end

function CopyTargetCharacterMeshes(char, srcModel)
    if not char or not srcModel then return end
    for _, child in ipairs(char:GetChildren()) do
        if child:IsA("CharacterMesh") then SafeDestroy(child) end
    end
    for _, child in ipairs(srcModel:GetChildren()) do
        if child:IsA("CharacterMesh") then child:Clone().Parent = char end
    end
end

ATTACH_TO_PART = {
    HatAttachment = "Head", HairAttachment = "Head",
    FaceFrontAttachment = "Head", FaceBackAttachment = "Head", FaceCenterAttachment = "Head",
    NeckAttachment = "Torso",
    BodyFrontAttachment = "Torso", BodyBackAttachment = "Torso",
    BodyLeftAttachment = "Torso", BodyRightAttachment = "Torso",
    WaistFrontAttachment = "Torso", WaistBackAttachment = "Torso",
    WaistCenterAttachment = "Torso", WaistLeftAttachment = "Torso", WaistRightAttachment = "Torso",
    RightShoulderAttachment = "Right Arm", LeftShoulderAttachment = "Left Arm",
    RightGripAttachment = "Right Arm", LeftGripAttachment = "Left Arm",
    RightHandAttachment = "Right Arm", LeftHandAttachment = "Left Arm",
    RightHandGripAttachment = "Right Arm", LeftHandGripAttachment = "Left Arm",
    RightFootAttachment = "Right Leg", LeftFootAttachment = "Left Leg",
    RightKneeAttachment = "Right Leg", LeftKneeAttachment = "Left Leg",
}

SHOULDER_ATTACHMENT_CFRAMES = {
    RightShoulderAttachment = CFrame.new(0, 1, 0),
    LeftShoulderAttachment = CFrame.new(0, 1, 0),
}

R6_ATTACHMENT_PRIORITY = {
    "RightShoulderAttachment", "LeftShoulderAttachment",
    "HatAttachment", "HairAttachment",
    "FaceFrontAttachment", "FaceBackAttachment", "FaceCenterAttachment",
    "BodyFrontAttachment", "BodyBackAttachment", "BodyLeftAttachment", "BodyRightAttachment",
    "WaistFrontAttachment", "WaistBackAttachment", "WaistCenterAttachment", "WaistLeftAttachment", "WaistRightAttachment",
    "RightGripAttachment", "LeftGripAttachment", "RightHandAttachment", "LeftHandAttachment",
    "RightHandGripAttachment", "LeftHandGripAttachment",
    "RightFootAttachment", "LeftFootAttachment", "RightKneeAttachment", "LeftKneeAttachment",
}

function FindNamedAttachment(parent, name)
    if not parent or not name then return nil end
    local a = parent:FindFirstChild(name)
    if a and a:IsA("Attachment") then return a end
    return nil
end

function FindAttachmentRecursive(root, name)
    if not root or not name then return nil end
    for _, obj in ipairs(root:GetDescendants()) do
        if obj:IsA("Attachment") and obj.Name == name then return obj end
    end
    return nil
end

function RemoveAccessoryJoints(handle)
    if not handle then return end
    for _, obj in ipairs(handle:GetChildren()) do
        if obj:IsA("Weld") or obj:IsA("WeldConstraint") or obj:IsA("Motor6D")
            or obj:IsA("AccessoryWeld") or obj:IsA("Snap") then
            SafeDestroy(obj)
        end
    end
end

function PrepareHandle(handle)
    pcall(function()
        handle.Anchored = false
        handle.CanCollide = false
        handle.CanTouch = false
        handle.CanQuery = false
        handle.Massless = true
    end)
    RemoveAccessoryJoints(handle)
end

function WeldParts(part0, handle, c0, c1, name)
    local w = Instance.new("Weld")
    w.Name = name or "AccessoryWeld"
    w.Part0 = part0
    w.Part1 = handle
    w.C0 = c0
    w.C1 = c1 or CFrame.identity
    w.Parent = handle
    return w
end

function IsShoulderAccessory(obj)
    if not obj or not (obj:IsA("Accessory") or obj:IsA("Hat")) then return false end
    local ok, t = pcall(function() return obj:IsA("Accessory") and obj.AccessoryType end)
    if ok and t == Enum.AccessoryType.Shoulder then return true end
    local handle = obj:FindFirstChild("Handle")
    if not handle then return false end
    return FindNamedAttachment(handle, "RightShoulderAttachment") ~= nil
        or FindNamedAttachment(handle, "LeftShoulderAttachment") ~= nil
        or FindNamedAttachment(handle, "RightCollarAttachment") ~= nil
        or FindNamedAttachment(handle, "LeftCollarAttachment") ~= nil
end

function ResolveShoulderSide(srcAcc, srcModel)
    if not srcAcc or not srcModel then return nil end
    local handle = srcAcc:FindFirstChild("Handle")
    local torso = srcModel:FindFirstChild("Torso")
    if not handle or not torso or not torso:IsA("BasePart") then return nil end

    if FindNamedAttachment(handle, "RightShoulderAttachment") then return "Right" end
    if FindNamedAttachment(handle, "LeftShoulderAttachment") then return "Left" end

    local generic = FindNamedAttachment(handle, "ShoulderAttachment")
    if generic then
        local localPos = torso.CFrame:PointToObjectSpace(generic.WorldPosition)
        if localPos.X > 0.05 then return "Right" end
        if localPos.X < -0.05 then return "Left" end
    end

    local localHandle = torso.CFrame:PointToObjectSpace(handle.Position)
    if localHandle.X > 0.05 then return "Right" end
    if localHandle.X < -0.05 then return "Left" end

    local n = string.lower(tostring(srcAcc.Name or ""))
    if n:find("right", 1, true) or n:find(" r", 1, true) or n:sub(1, 1) == "r" then return "Right" end
    if n:find("left", 1, true) or n:find(" l", 1, true) or n:sub(1, 1) == "l" then return "Left" end
    return nil
end

function GetR6ShoulderTarget(char, side, sourceAttachmentName)
    if not char or not side then return nil, nil end
    local useCollar = sourceAttachmentName == "RightCollarAttachment" or sourceAttachmentName == "LeftCollarAttachment"
    local attachmentName, part
    if useCollar then
        attachmentName = side == "Right" and "RightCollarAttachment" or "LeftCollarAttachment"
        part = char:FindFirstChild("Torso")
    else
        attachmentName = side == "Right" and "RightShoulderAttachment" or "LeftShoulderAttachment"
        part = char:FindFirstChild(side == "Right" and "Right Arm" or "Left Arm")
    end
    if not part or not part:IsA("BasePart") then return nil, nil end

    local target = FindNamedAttachment(part, attachmentName)
    if not target then
        target = Instance.new("Attachment")
        target.Name = attachmentName
        if useCollar then
            target.CFrame = side == "Right" and CFrame.new(1, 1, 0) or CFrame.new(-1, 1, 0)
        else
            target.CFrame = CFrame.new(0, 1, 0)
        end
        target.Parent = part
    end
    return target, part
end

function GetR6ShoulderSourceAttachment(srcAcc, side)
    local handle = srcAcc and srcAcc:FindFirstChild("Handle")
    if not handle then return nil end
    if side == "Right" then
        return FindNamedAttachment(handle, "RightShoulderAttachment")
            or FindNamedAttachment(handle, "RightCollarAttachment")
            or FindNamedAttachment(handle, "ShoulderAttachment")
    end
    return FindNamedAttachment(handle, "LeftShoulderAttachment")
        or FindNamedAttachment(handle, "LeftCollarAttachment")
        or FindNamedAttachment(handle, "ShoulderAttachment")
end

function GetSourceAccessory(srcModel, name)
    if not srcModel or not name then return nil end
    for _, obj in ipairs(srcModel:GetChildren()) do
        if (obj:IsA("Accessory") or obj:IsA("Hat")) and obj.Name == name then return obj end
    end
    return nil
end

function WeldShoulderR6(acc, char, srcModel, sourceAccessory)
    if not acc or not char or not srcModel then return false end
    local handle = acc:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then return false end

    local srcAcc = sourceAccessory or GetSourceAccessory(srcModel, acc.Name)
    local side = ResolveShoulderSide(srcAcc, srcModel)
    if not side then return false end

    local sourceAttachment = GetR6ShoulderSourceAttachment(srcAcc, side)
    local targetAttachment, targetPart = GetR6ShoulderTarget(char, side, sourceAttachment and sourceAttachment.Name)
    if not targetAttachment then return false end

    acc.Parent = char
    PrepareHandle(handle)

    if sourceAttachment then
        handle.CFrame = targetAttachment.WorldCFrame * sourceAttachment.CFrame:Inverse()
        WeldParts(targetPart, handle, targetAttachment.CFrame, sourceAttachment.CFrame, "R6ShoulderWeld_" .. side)
        return true
    end

    local armName = side == "Right" and "Right Arm" or "Left Arm"
    local sourceArm = srcModel:FindFirstChild(armName)
    local srcHandle = srcAcc and srcAcc:FindFirstChild("Handle")
    local arm = char:FindFirstChild(armName)
    if not sourceArm or not srcHandle or not arm or not arm:IsA("BasePart") then return false end

    local relative = sourceArm.CFrame:ToObjectSpace(srcHandle.CFrame)
    handle.CFrame = arm.CFrame * relative
    WeldParts(arm, handle, relative, CFrame.identity, "R6ShoulderWeld_" .. side)
    return true
end

function EnsureR6Attachment(char, name)
    if not char or not name then return nil end
    local partName = ATTACH_TO_PART[name]
    local part = partName and char:FindFirstChild(partName) or nil
    if not part or not part:IsA("BasePart") then return nil end
    local existing = FindNamedAttachment(part, name)
    if existing then return existing end
    local cf = SHOULDER_ATTACHMENT_CFRAMES[name]
    if not cf then return nil end
    local att = Instance.new("Attachment")
    att.Name = name
    att.CFrame = cf
    att.Parent = part
    return att
end

function AttachAccessoryExactR6(acc, char, srcModel, sourceAccessory)
    if not acc or not char then return false end
    local handle = acc:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then
        acc.Parent = char
        return false
    end

    if IsShoulderAccessory(acc) then
        return WeldShoulderR6(acc, char, srcModel, sourceAccessory)
    end

    local handleAttachment, attachmentName
    for _, name in ipairs(R6_ATTACHMENT_PRIORITY) do
        local found = FindNamedAttachment(handle, name)
        if found then
            handleAttachment, attachmentName = found, name
            break
        end
    end
    if not handleAttachment then
        for _, child in ipairs(handle:GetChildren()) do
            if child:IsA("Attachment") then
                handleAttachment, attachmentName = child, child.Name
                break
            end
        end
    end
    if not handleAttachment then
        acc.Parent = char
        return false
    end

    local partName = ATTACH_TO_PART[attachmentName]
    local targetPart = partName and char:FindFirstChild(partName) or nil
    local targetAttachment = EnsureR6Attachment(char, attachmentName)
    if not targetAttachment and targetPart then
        targetAttachment = FindNamedAttachment(targetPart, attachmentName)
    end
    if not targetAttachment and targetPart and srcModel then
        local srcAttachment = FindAttachmentRecursive(srcModel, attachmentName)
        if srcAttachment then
            targetAttachment = Instance.new("Attachment")
            targetAttachment.Name = attachmentName
            targetAttachment.CFrame = srcAttachment.CFrame
            targetAttachment.Parent = targetPart
        end
    end
    if not targetAttachment then return false end

    acc.Parent = char
    PrepareHandle(handle)
    handle.CFrame = targetAttachment.WorldCFrame * handleAttachment.CFrame:Inverse()
    WeldParts(targetAttachment.Parent, handle, targetAttachment.CFrame, handleAttachment.CFrame, "AccessoryWeld")
    return true
end

function FindR15CharacterAttachment(char, name)
    if not char or not name then return nil, nil end
    for _, part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") then
            local att = FindNamedAttachment(part, name)
            if att then return att, part end
        end
    end
    return nil, nil
end

function FindR6CharacterAttachment(char, name)
    if not char or not name then return nil, nil end
    local partName = ATTACH_TO_PART[name]
    if partName then
        local part = char:FindFirstChild(partName)
        local att = part and FindNamedAttachment(part, name)
        if att then return att, part end
    end
    return FindR15CharacterAttachment(char, name)
end

function ManualAccessoryWeld(acc, char)
    if not acc or not char then return false end
    local handle = acc:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then
        acc.Parent = char
        return false
    end
    local handleAttachment
    for _, obj in ipairs(handle:GetDescendants()) do
        if obj:IsA("Attachment") then
            handleAttachment = obj
            break
        end
    end
    acc.Parent = char
    PrepareHandle(handle)

    if handleAttachment then
        local targetAttachment, targetPart = FindR6CharacterAttachment(char, handleAttachment.Name)
        if targetAttachment and targetPart then
            handle.CFrame = targetAttachment.WorldCFrame * handleAttachment.CFrame:Inverse()
            WeldParts(targetPart, handle, targetAttachment.CFrame, handleAttachment.CFrame, "AccessoryWeld")
            return true
        end
    end

    local torso = char:FindFirstChild("Torso")
    if torso and torso:IsA("BasePart") then
        handle.CFrame = torso.CFrame
        WeldParts(torso, handle, CFrame.identity, CFrame.identity, "AccessoryWeld")
        return true
    end
    return false
end

R15_GRIP_ATTACHMENT_NAMES = {
    RightGripAttachment = true,
    LeftGripAttachment = true,
    RightHandGripAttachment = true,
    LeftHandGripAttachment = true,
}

function SyncBodyAttachments(char, srcModel)
    if not char or not srcModel then return end
    for _, srcPart in ipairs(srcModel:GetChildren()) do
        if srcPart:IsA("BasePart") then
            local targetPart = char:FindFirstChild(srcPart.Name)
            if targetPart and targetPart:IsA("BasePart") then
                for _, srcAttachment in ipairs(srcPart:GetChildren()) do
                    if srcAttachment:IsA("Attachment") and not R15_GRIP_ATTACHMENT_NAMES[srcAttachment.Name] then
                        local existing = targetPart:FindFirstChild(srcAttachment.Name)
                        if existing and existing:IsA("Attachment") then
                            pcall(function() existing.CFrame = srcAttachment.CFrame end)
                        else
                            srcAttachment:Clone().Parent = targetPart
                        end
                    end
                end
            end
        end
    end
end

function GetAccessoryTypeName(acc)
    if not acc then return "" end
    local ok, t = pcall(function() return acc.AccessoryType end)
    if ok and t then
        if typeof(t) == "EnumItem" then return tostring(t.Name) end
        local s = tostring(t)
        return s:match("([%w_]+)$") or s
    end
    return ""
end

function IsLayeredR15Accessory(acc)
    local handle = acc and acc:FindFirstChild("Handle")
    return handle ~= nil and handle:FindFirstChildOfClass("WrapLayer") ~= nil
end

R15_HEAD_ACCESSORY_TYPES = {Hat = true, Hair = true, Face = true, Eyebrow = true, Eyelash = true}
R15_HEAD_ATTACHMENT_NAMES = {
    HatAttachment = true, HairAttachment = true,
    FaceFrontAttachment = true, FaceCenterAttachment = true, FaceBackAttachment = true,
}

function HandleHasHeadAttachment(handle)
    if not handle then return false end
    for _, obj in ipairs(handle:GetDescendants()) do
        if obj:IsA("Attachment") and R15_HEAD_ATTACHMENT_NAMES[obj.Name] then return true end
    end
    return false
end

function IsR15HeadAccessory(acc)
    if not acc or not acc:IsA("Accessory") then return false end
    if R15_HEAD_ACCESSORY_TYPES[GetAccessoryTypeName(acc)] then return true end
    return HandleHasHeadAttachment(acc:FindFirstChild("Handle"))
end

function GetJointOtherPart(handle, joint)
    if not handle or not joint then return nil end
    if joint.Part0 == handle then return joint.Part1 end
    if joint.Part1 == handle then return joint.Part0 end
    return nil
end

function IsJoint(obj)
    return obj:IsA("AccessoryWeld") or obj:IsA("Weld") or obj:IsA("WeldConstraint") or obj:IsA("Motor6D")
end

function HasJointTo(acc, targetPart)
    local handle = acc and acc:FindFirstChild("Handle")
    if not handle then return false end
    for _, obj in ipairs(handle:GetChildren()) do
        if IsJoint(obj) and GetJointOtherPart(handle, obj) == targetPart then return true end
    end
    return false
end

function ResolveR15HeadSourcePart(srcAcc, srcModel)
    if not srcAcc or not srcModel then return nil end
    local head = srcModel:FindFirstChild("Head")
    if not head or not head:IsA("BasePart") then return nil end
    if R15_HEAD_ACCESSORY_TYPES[GetAccessoryTypeName(srcAcc)] then return head end

    local srcHandle = srcAcc:FindFirstChild("Handle")
    if not srcHandle then return nil end
    if HandleHasHeadAttachment(srcHandle) then return head end

    for _, joint in ipairs(srcHandle:GetDescendants()) do
        if IsJoint(joint) then
            local other = GetJointOtherPart(srcHandle, joint)
            if other and other:IsA("BasePart") and other:IsDescendantOf(srcModel) and other.Name == "Head" then
                return head
            end
        end
    end

    local n = string.lower(tostring(srcAcc.Name or ""))
    for _, word in ipairs({"horn", "antler", "ear", "halo", "crown", "head", "tiara"}) do
        if n:find(word, 1, true) then return head end
    end
    return nil
end

R15_TYPE_TO_PART = {
    Hat = "Head", Hair = "Head", Face = "Head", Eyebrow = "Head", Eyelash = "Head",
    Neck = "UpperTorso", Shoulder = "UpperTorso",
    Front = "UpperTorso", Back = "UpperTorso", Waist = "LowerTorso",
    TShirt = "UpperTorso", Shirt = "UpperTorso", Sweater = "UpperTorso", Jacket = "UpperTorso",
    Pants = "LowerTorso", Shorts = "LowerTorso", DressSkirt = "LowerTorso",
    LeftShoe = "LeftFoot", RightShoe = "RightFoot",
}

function ResolveR15SourcePart(srcAcc, srcModel)
    if not srcAcc or not srcModel then return nil end
    local handle = srcAcc:FindFirstChild("Handle")
    if not handle then return nil end

    for _, joint in ipairs(handle:GetDescendants()) do
        if IsJoint(joint) then
            local other = GetJointOtherPart(handle, joint)
            if other and other:IsA("BasePart") and other:IsDescendantOf(srcModel) then return other end
        end
    end

    for _, handleAttachment in ipairs(handle:GetDescendants()) do
        if handleAttachment:IsA("Attachment") then
            for _, part in ipairs(srcModel:GetChildren()) do
                if part:IsA("BasePart") and FindNamedAttachment(part, handleAttachment.Name) then return part end
            end
        end
    end

    local mapped = R15_TYPE_TO_PART[GetAccessoryTypeName(srcAcc)]
    local part = mapped and srcModel:FindFirstChild(mapped)
    if part and part:IsA("BasePart") then return part end
    return nil
end

function WeldFromSource(acc, char, srcModel, sourceAccessory, resolver)
    if not acc or not char or not srcModel or not sourceAccessory then return false end
    local handle = acc:FindFirstChild("Handle")
    local srcHandle = sourceAccessory:FindFirstChild("Handle")
    if not (handle and srcHandle and handle:IsA("BasePart") and srcHandle:IsA("BasePart")) then return false end

    local srcPart = (resolver or ResolveR15SourcePart)(sourceAccessory, srcModel)
    if not srcPart then return false end
    local targetPart = char:FindFirstChild(srcPart.Name)
    if not targetPart or not targetPart:IsA("BasePart") then return false end

    local ok, relative = pcall(function() return srcPart.CFrame:ToObjectSpace(srcHandle.CFrame) end)
    if not ok or not relative then return false end

    acc.Parent = char
    PrepareHandle(handle)
    pcall(function() handle.CFrame = targetPart.CFrame * relative end)
    WeldParts(targetPart, handle, relative, CFrame.identity, "R15SourceWeld")
    return true
end

R15_ACCESSORY_ATTACHMENT_PRIORITY = {
    Hat = {"HatAttachment"},
    Hair = {"HairAttachment"},
    Face = {"FaceFrontAttachment", "FaceCenterAttachment"},
    Eyebrow = {"FaceFrontAttachment", "FaceCenterAttachment"},
    Eyelash = {"FaceFrontAttachment", "FaceCenterAttachment"},
    Neck = {"NeckAttachment"},
    Shoulder = {"RightShoulderAttachment", "LeftShoulderAttachment", "NeckAttachment"},
    Front = {"BodyFrontAttachment"},
    Back = {"BodyBackAttachment"},
    Waist = {"WaistFrontAttachment", "WaistCenterAttachment", "WaistBackAttachment"},
    TShirt = {"BodyFrontAttachment"},
    Shirt = {"BodyFrontAttachment"},
    Sweater = {"BodyFrontAttachment"},
    Jacket = {"BodyFrontAttachment"},
    Pants = {"WaistCenterAttachment", "BodyFrontAttachment"},
    Shorts = {"WaistCenterAttachment"},
    DressSkirt = {"WaistCenterAttachment"},
    LeftShoe = {"LeftFootAttachment"},
    RightShoe = {"RightFootAttachment"},
}

function ExactR15AccessoryTarget(acc, char)
    local handle = acc and acc:FindFirstChild("Handle")
    if not handle or IsLayeredR15Accessory(acc) then return nil, nil, nil end

    for _, child in ipairs(handle:GetDescendants()) do
        if child:IsA("Attachment") then
            local target, targetPart = FindR15CharacterAttachment(char, child.Name)
            if target then return child, target, targetPart end
        end
    end

    local candidates = R15_ACCESSORY_ATTACHMENT_PRIORITY[GetAccessoryTypeName(acc)]
    if candidates then
        for _, name in ipairs(candidates) do
            local source = FindAttachmentRecursive(handle, name)
            if source then
                local target, targetPart = FindR15CharacterAttachment(char, name)
                if target then return source, target, targetPart end
            end
        end
    end
    return nil, nil, nil
end

function ManualR15AccessoryWeld(acc, char)
    local handle = acc and acc:FindFirstChild("Handle")
    if not handle then return false end
    local handleAttach, targetAttach, targetPart = ExactR15AccessoryTarget(acc, char)
    if not handleAttach then return false end

    acc.Parent = char
    PrepareHandle(handle)
    pcall(function()
        handle.CFrame = targetPart.CFrame * targetAttach.CFrame * handleAttach.CFrame:Inverse()
    end)
    local weld = Instance.new("WeldConstraint")
    weld.Name = "R15AccessoryWeld"
    weld.Part0 = targetPart
    weld.Part1 = handle
    weld.Parent = handle
    return true
end

function AddR15Accessory(acc, char, humanoid, srcModel, sourceAccessory)
    if not acc or not char or not humanoid then return false end
    local handle = acc:FindFirstChild("Handle")
    if not handle then
        acc.Parent = char
        return false
    end

    local layered = IsLayeredR15Accessory(acc)
    for _ = 1, 2 do
        local ok = pcall(function() humanoid:AddAccessory(acc) end)
        if ok and acc.Parent == char then break end
        task.wait()
    end
    if acc.Parent ~= char then pcall(function() acc.Parent = char end) end
    if layered then return acc.Parent == char end

    if IsR15HeadAccessory(acc) and srcModel and sourceAccessory then
        local head = char:FindFirstChild("Head")
        if head and handle:IsA("BasePart") then
            if HasJointTo(acc, head) then return true end
            if WeldFromSource(acc, char, srcModel, sourceAccessory, ResolveR15HeadSourcePart) then return true end
        end
    end

    local handleAttach, _, targetPart = ExactR15AccessoryTarget(acc, char)
    if handleAttach then
        if HasJointTo(acc, targetPart) then return true end
        if ManualR15AccessoryWeld(acc, char) then return true end
    end

    if srcModel and sourceAccessory and WeldFromSource(acc, char, srcModel, sourceAccessory) then
        return true
    end
    return acc.Parent == char
end

function IsNestedAccessory(obj, root)
    local ancestor = obj.Parent
    while ancestor and ancestor ~= root do
        if ancestor:IsA("Accessory") or ancestor:IsA("Hat") then return true end
        ancestor = ancestor.Parent
    end
    return false
end

function SourceAccessoryMap(srcModel)
    local map = {}
    for _, obj in ipairs(srcModel:GetDescendants()) do
        if obj:IsA("Accessory") and not IsNestedAccessory(obj, srcModel) then
            local key = tostring(obj.Name or "")
            if map[key] == nil then map[key] = obj end
        end
    end
    return map
end

function RepairR15Accessories(char)
    if not char then return end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid or not IsR15(humanoid) then return end
    for _, acc in ipairs(char:GetChildren()) do
        if acc:IsA("Accessory") and not IsLayeredR15Accessory(acc) then
            local handleAttach, _, targetPart = ExactR15AccessoryTarget(acc, char)
            if handleAttach and not HasJointTo(acc, targetPart) then
                local ok = pcall(function() humanoid:AddAccessory(acc) end)
                if not ok or not HasJointTo(acc, targetPart) then
                    ManualR15AccessoryWeld(acc, char)
                end
            end
        end
    end
end

function RepairR15AccessoriesFromSource(char, srcModel)
    if not char or not srcModel then return end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid or not IsR15(humanoid) then return end
    local sources = SourceAccessoryMap(srcModel)
    for _, acc in ipairs(char:GetChildren()) do
        if acc:IsA("Accessory") and not IsLayeredR15Accessory(acc) then
            local sourceAccessory = sources[tostring(acc.Name or "")]
            if sourceAccessory then
                local srcPart = ResolveR15SourcePart(sourceAccessory, srcModel)
                local targetPart = srcPart and char:FindFirstChild(srcPart.Name) or nil
                if targetPart and targetPart:IsA("BasePart") then
                    if not HasJointTo(acc, targetPart) then
                        WeldFromSource(acc, char, srcModel, sourceAccessory)
                    end
                elseif IsR15HeadAccessory(acc) then
                    WeldFromSource(acc, char, srcModel, sourceAccessory, ResolveR15HeadSourcePart)
                end
            end
        end
    end
end

function RepairR15HeadAccessories(char, srcModel)
    if not char or not srcModel then return end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid or not IsR15(humanoid) then return end
    local targetHead = char:FindFirstChild("Head")
    if not targetHead or not targetHead:IsA("BasePart") then return end
    local sources = SourceAccessoryMap(srcModel)

    for _, acc in ipairs(char:GetChildren()) do
        if IsR15HeadAccessory(acc) and not IsLayeredR15Accessory(acc) then
            local sourceAccessory = sources[tostring(acc.Name or "")]
            if sourceAccessory then
                if not HasJointTo(acc, targetHead) then
                    WeldFromSource(acc, char, srcModel, sourceAccessory, ResolveR15HeadSourcePart)
                else
                    local handle = acc:FindFirstChild("Handle")
                    local sourceHandle = sourceAccessory:FindFirstChild("Handle")
                    local sourcePart = ResolveR15SourcePart(sourceAccessory, srcModel)
                    if handle and sourceHandle and sourcePart and sourcePart.Name == "Head" then
                        local ok, relative = pcall(function() return sourcePart.CFrame:ToObjectSpace(sourceHandle.CFrame) end)
                        if ok and relative and (handle.Position - (targetHead.CFrame * relative).Position).Magnitude > 0.04 then
                            WeldFromSource(acc, char, srcModel, sourceAccessory, ResolveR15HeadSourcePart)
                        end
                    end
                end
            end
        end
    end
end

function CleanAppearance(char)
    if not char then return end
    local safe = {}
    for _, obj in ipairs(char:GetDescendants()) do
        if obj:IsA("BaseScript") then
            safe[obj] = true
            if obj.Parent then safe[obj.Parent] = true end
        end
    end
    for _, child in ipairs(char:GetChildren()) do
        if not safe[child] and (child:IsA("Accessory") or child:IsA("Hat")
            or child:IsA("BodyColors") or child:IsA("CharacterMesh")
            or child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic")) then
            SafeDestroy(child)
        end
    end
end

function IsHairAccessory(obj)
    if not obj or not (obj:IsA("Accessory") or obj:IsA("Hat")) then return false end
    local ok, isHair = pcall(function()
        return obj:IsA("Accessory") and obj.AccessoryType == Enum.AccessoryType.Hair
    end)
    if ok and isHair then return true end
    if obj:FindFirstChild("HairAttachment", true) then return true end
    local handle = obj:FindFirstChild("Handle")
    if handle and handle:FindFirstChild("Hair", true) then return true end
    return string.lower(tostring(obj.Name or "")):find("hair", 1, true) ~= nil
end

function RemoveCurrentHair(char)
    if not char then return end
    for _, obj in ipairs(char:GetDescendants()) do
        if (obj:IsA("Accessory") or obj:IsA("Hat")) and IsHairAccessory(obj) then
            SafeDestroy(obj)
        end
    end
end

function GetAccessoryFingerprint(acc)
    if not acc or not (acc:IsA("Accessory") or acc:IsA("Hat")) then return nil end
    local handle = acc:FindFirstChild("Handle")
    if not handle then return tostring(acc.Name or "") end
    local meshId, textureId = "", ""
    pcall(function()
        if handle:IsA("MeshPart") then meshId = tostring(handle.MeshId or "") end
    end)
    local special = handle:FindFirstChildOfClass("SpecialMesh")
    if special then
        pcall(function() meshId = tostring(special.MeshId or meshId) end)
        pcall(function() textureId = tostring(special.TextureId or "") end)
    end
    local decal = handle:FindFirstChildOfClass("Decal")
    if decal and textureId == "" then
        pcall(function() textureId = tostring(decal.Texture or "") end)
    end
    return table.concat({tostring(acc.Name or ""), meshId, textureId}, "|")
end

function IsMarkedTargetAccessory(obj)
    if not obj then return false end
    local ok, value = pcall(function() return obj:GetAttribute("R6AvatarChangerTargetAccessory") end)
    return ok and value == true
end

function MarkTargetAccessory(obj)
    if obj then pcall(function() obj:SetAttribute("R6AvatarChangerTargetAccessory", true) end) end
    return obj
end

function SnapshotOriginalAccessories(char)
    local snapshot = {instances = {}, fingerprints = {}, hairNames = {}}
    if not char then return snapshot end
    for _, child in ipairs(char:GetDescendants()) do
        if child:IsA("Accessory") or child:IsA("Hat") then
            snapshot.instances[child] = true
            local fp = GetAccessoryFingerprint(child)
            if fp then snapshot.fingerprints[fp] = true end
            if IsHairAccessory(child) then snapshot.hairNames[child.Name] = true end
        end
    end
    return snapshot
end

function RemoveOriginalAccessories(char, snapshot, keepInstances)
    if not char or not snapshot then return end
    for _, child in ipairs(char:GetDescendants()) do
        if (child:IsA("Accessory") or child:IsA("Hat")) and not IsMarkedTargetAccessory(child) then
            local remove = snapshot.instances[child]
            if not remove then
                local fp = GetAccessoryFingerprint(child)
                remove = fp and snapshot.fingerprints[fp] or false
            end
            if not remove and IsHairAccessory(child) then
                remove = snapshot.hairNames[child.Name] == true
            end
            if remove and not (keepInstances and keepInstances[child]) then
                SafeDestroy(child)
            end
        end
    end
end

function ClearActiveHairTemplates()
    for _, template in ipairs(activeHairTemplates) do SafeDestroy(template) end
    activeHairTemplates = {}
end

function CaptureHairTemplates(list)
    ClearActiveHairTemplates()
    for _, acc in ipairs(list) do
        if acc and (acc:IsA("Accessory") or acc:IsA("Hat")) and IsHairAccessory(acc) then
            local ok, clone = pcall(function() return acc:Clone() end)
            if ok and clone then
                MarkTargetAccessory(clone)
                clone.Parent = nil
                table.insert(activeHairTemplates, clone)
            end
        end
    end
end

function RestoreTargetHair(char)
    if not char or #activeHairTemplates == 0 then return false end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    local present = {}
    for _, obj in ipairs(char:GetChildren()) do
        if (obj:IsA("Accessory") or obj:IsA("Hat")) and IsHairAccessory(obj) then
            if IsMarkedTargetAccessory(obj) then
                local key = GetAccessoryFingerprint(obj)
                if key then present[key] = true end
                present["name:" .. string.lower(tostring(obj.Name or ""))] = true
            else
                SafeDestroy(obj)
            end
        end
    end

    for _, template in ipairs(activeHairTemplates) do
        if template and template.Parent == nil then
            local key = GetAccessoryFingerprint(template)
            local nameKey = "name:" .. string.lower(tostring(template.Name or ""))
            if not present[key] and not present[nameKey] then
                local clone = MarkTargetAccessory(template:Clone())
                local attached = false
                if humanoid then
                    pcall(function() humanoid:AddAccessory(clone) end)
                    attached = clone.Parent == char
                end
                if humanoid and IsR15(humanoid) then
                    attached = ManualR15AccessoryWeld(clone, char) or attached
                else
                    attached = ManualAccessoryWeld(clone, char) or attached
                end
                if attached then
                    present[nameKey] = true
                    local realKey = GetAccessoryFingerprint(clone)
                    if realKey then present[realKey] = true end
                else
                    SafeDestroy(clone)
                end
            end
        end
    end
    return true
end

function GetDescriptionColor3(description, propertyName)
    if not description then return nil end
    local ok, value = pcall(function() return description[propertyName] end)
    if not ok or value == nil then return nil end
    local ok2, color = pcall(function()
        if typeof(value) == "BrickColor" then return value.Color end
        if typeof(value) == "Color3" then return value end
        return BrickColor.new(value).Color
    end)
    return ok2 and color or nil
end

BODY_COLOR_FIELDS = {
    {key = "Head", bc = "HeadColor3", part = "Head", desc = "HeadColor"},
    {key = "Torso", bc = "TorsoColor3", part = "Torso", desc = "TorsoColor"},
    {key = "LeftArm", bc = "LeftArmColor3", part = "Left Arm", desc = "LeftArmColor"},
    {key = "RightArm", bc = "RightArmColor3", part = "Right Arm", desc = "RightArmColor"},
    {key = "LeftLeg", bc = "LeftLegColor3", part = "Left Leg", desc = "LeftLegColor"},
    {key = "RightLeg", bc = "RightLegColor3", part = "Right Leg", desc = "RightLegColor"},
}

BODY_COLOR_PARTS = {
    Head = {"Head"},
    Torso = {"Torso", "UpperTorso", "LowerTorso"},
    LeftArm = {"Left Arm", "LeftUpperArm", "LeftLowerArm", "LeftHand"},
    RightArm = {"Right Arm", "RightUpperArm", "RightLowerArm", "RightHand"},
    LeftLeg = {"Left Leg", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot"},
    RightLeg = {"Right Leg", "RightUpperLeg", "RightLowerLeg", "RightFoot"},
}

function ReadBodyColors(model, description)
    local colors = {}
    local bc = model and model:FindFirstChildOfClass("BodyColors")
    for _, f in ipairs(BODY_COLOR_FIELDS) do
        if bc then
            local ok, v = pcall(function() return bc[f.bc] end)
            if ok and typeof(v) == "Color3" then colors[f.key] = v end
        end
        if not colors[f.key] and model then
            local part = model:FindFirstChild(f.part)
            if part and part:IsA("BasePart") then colors[f.key] = part.Color end
        end
        if not colors[f.key] and description then
            colors[f.key] = GetDescriptionColor3(description, f.desc)
        end
    end
    return colors
end

function CaptureTargetBodyColors(model, description)
    ActiveTargetBodyColors = ReadBodyColors(model, description)
end

function ApplyTargetBodyColors(char, description)
    if not char then return false end
    local colors = {}
    for k, v in pairs(ActiveTargetBodyColors) do colors[k] = v end
    if description then
        for k, v in pairs(ReadBodyColors(nil, description)) do
            if not colors[k] then colors[k] = v end
        end
    end

    local bc = char:FindFirstChildOfClass("BodyColors")
    if not bc then
        bc = Instance.new("BodyColors")
        bc.Name = "R6AvatarChangerTargetBodyColors"
        bc.Parent = char
    end
    for _, f in ipairs(BODY_COLOR_FIELDS) do
        local c = colors[f.key]
        if c then
            pcall(function() bc[f.bc] = c end)
            for _, partName in ipairs(BODY_COLOR_PARTS[f.key]) do
                local part = char:FindFirstChild(partName)
                if part and part:IsA("BasePart") then pcall(function() part.Color = c end) end
            end
        end
    end
    return true
end

function StartAppearanceGuard(char, description)
    if not char or not description then return end
    AppearanceToken = AppearanceToken + 1
    local token = AppearanceToken
    SafeDestroy(ActiveAppearanceGuardDescription)
    ActiveAppearanceGuardDescription = nil

    local ok, copy = pcall(function() return description:Clone() end)
    if not ok or not copy then return end
    ActiveAppearanceGuardDescription = copy

    task.spawn(function()
        while token == AppearanceToken and not closed and char.Parent do
            ApplyTargetBodyColors(char, copy)
            RestoreTargetHair(char)
            task.wait(0.35)
        end
        if token == AppearanceToken then
            SafeDestroy(copy)
            if ActiveAppearanceGuardDescription == copy then ActiveAppearanceGuardDescription = nil end
        end
    end)
end

function CancelAppearanceEnforcement()
    AppearanceToken = AppearanceToken + 1
    SafeDestroy(ActiveAppearanceGuardDescription)
    ActiveAppearanceGuardDescription = nil
end

function EnforceTargetAccessories(char, originalSnapshot, targetAccessories)
    if not char then return end
    local keep = {}
    local targetHair = {}
    for _, acc in ipairs(targetAccessories or {}) do
        MarkTargetAccessory(acc)
        if acc.Parent == char then keep[acc] = true end
        if IsHairAccessory(acc) then
            local fp = GetAccessoryFingerprint(acc)
            if fp then targetHair[fp] = true end
            targetHair["name:" .. string.lower(tostring(acc.Name or ""))] = true
        end
    end

    RemoveOriginalAccessories(char, originalSnapshot, keep)

    for _, obj in ipairs(char:GetDescendants()) do
        if (obj:IsA("Accessory") or obj:IsA("Hat")) and IsHairAccessory(obj)
            and not IsMarkedTargetAccessory(obj) and not keep[obj] then
            local fp = GetAccessoryFingerprint(obj)
            if not (fp and targetHair[fp]) and not targetHair["name:" .. string.lower(tostring(obj.Name or ""))] then
                SafeDestroy(obj)
            end
        end
    end
    RestoreTargetHair(char)
end

R15_BODY_PART_ENUM = {
    Head = Enum.BodyPartR15.Head,
    UpperTorso = Enum.BodyPartR15.UpperTorso,
    LowerTorso = Enum.BodyPartR15.LowerTorso,
    LeftUpperArm = Enum.BodyPartR15.LeftUpperArm,
    LeftLowerArm = Enum.BodyPartR15.LeftLowerArm,
    LeftHand = Enum.BodyPartR15.LeftHand,
    RightUpperArm = Enum.BodyPartR15.RightUpperArm,
    RightLowerArm = Enum.BodyPartR15.RightLowerArm,
    RightHand = Enum.BodyPartR15.RightHand,
    LeftUpperLeg = Enum.BodyPartR15.LeftUpperLeg,
    LeftLowerLeg = Enum.BodyPartR15.LeftLowerLeg,
    LeftFoot = Enum.BodyPartR15.LeftFoot,
    RightUpperLeg = Enum.BodyPartR15.RightUpperLeg,
    RightLowerLeg = Enum.BodyPartR15.RightLowerLeg,
    RightFoot = Enum.BodyPartR15.RightFoot,
}

R15_REPLACE_ORDER = {
    "LowerTorso", "UpperTorso",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
    "LeftUpperArm", "LeftLowerArm",
    "RightUpperArm", "RightLowerArm",
    "LeftHand", "RightHand", "Head",
}

R15_KEEP_LIVE = {LeftHand = true, RightHand = true}

function ReplaceR15BodyFromSourceModel(hum, char, srcModel)
    if not hum or not char or not srcModel or not IsR15(hum) then return false, 0 end
    local handled = 0
    for _, partName in ipairs(R15_REPLACE_ORDER) do
        local bodyPartEnum = R15_BODY_PART_ENUM[partName]
        local srcPart = srcModel:FindFirstChild(partName)
        if bodyPartEnum and srcPart and srcPart:IsA("BasePart") then
            handled = handled + 1
            if not R15_KEEP_LIVE[partName] then
                local clone = srcPart:Clone()
                local ok, result = pcall(function() return hum:ReplaceBodyPartR15(bodyPartEnum, clone) end)
                if not ok or result == false or not char:FindFirstChild(partName) then
                    SafeDestroy(clone)
                end
            end
        end
    end
    task.wait()
    return handled == #R15_REPLACE_ORDER, handled
end

function CreateHumanoidModelFromDescriptionCompat(description, rigType)
    if not description or not rigType then
        return nil, "HumanoidDescription or rig type is missing."
    end

    local verification
    pcall(function()
        verification = Enum.AssetTypeVerification.Default
    end)

    local methodNames = {
        "CreateHumanoidModelFromDescriptionAsync",
        "CreateHumanoidModelFromDescription",
    }
    local errors = {}

    for _, methodName in ipairs(methodNames) do
        local gotMethod, method = pcall(function()
            return Players[methodName]
        end)

        if gotMethod and type(method) == "function" then
            local callOk, model = false, nil
            if verification ~= nil then
                callOk, model = pcall(method, Players, description, rigType, verification)
            end
            if not callOk or not model then
                local retryOk, retryModel = pcall(method, Players, description, rigType)
                if retryOk and retryModel then
                    callOk, model = true, retryModel
                elseif not callOk then
                    model = retryModel
                end
            end

            if callOk and model then
                return model
            end
            table.insert(errors, methodName .. ": " .. tostring(model))
        else
            table.insert(errors, methodName .. " is unavailable")
        end
    end

    return nil, table.concat(errors, " | ")
end

function TryVisualSwap(description)
    local char, humanoid = GetCharacter()
    if not char or not humanoid then return false, "Character not found." end
    if not IsSupportedRig(humanoid) then return false, "Unsupported rig: " .. GetRigName(humanoid) end

    local rigType = humanoid.RigType
    local srcModel, createError = CreateHumanoidModelFromDescriptionCompat(description, rigType)
    if not srcModel then
        return false, "Model creation blocked for " .. GetRigName(humanoid) .. ": " .. tostring(createError)
    end
    ActiveTemporaryAvatarModel = srcModel
    srcModel.Parent = workspace
    pcall(function() srcModel:PivotTo(CFrame.new(0, -9999, 0)) end)

    CaptureTargetBodyColors(srcModel, description)
    CaptureHairTemplates(srcModel:GetChildren())

    local originalAccessories = SnapshotOriginalAccessories(char)
    RemoveCurrentHair(char)
    RemoveOriginalAccessories(char, originalAccessories)
    CleanAppearance(char)

    if rigType == Enum.HumanoidRigType.R6 then
        CopyTargetCharacterMeshes(char, srcModel)
        for _, partName in ipairs(GetRigBodyParts(humanoid)) do
            local realPart = char:FindFirstChild(partName)
            local srcPart = srcModel:FindFirstChild(partName)
            if realPart and srcPart and realPart:IsA("BasePart") and srcPart:IsA("BasePart") then
                for _, child in ipairs(realPart:GetChildren()) do
                    if child:IsA("SpecialMesh") or child:IsA("Decal") or child:IsA("Texture") then SafeDestroy(child) end
                end
                for _, child in ipairs(srcPart:GetChildren()) do
                    if child:IsA("SpecialMesh") or child:IsA("Decal") or child:IsA("Texture") then child:Clone().Parent = realPart end
                end
                pcall(function() realPart.Material = srcPart.Material end)
                pcall(function() realPart.Color = srcPart.Color end)
            end
        end
    else
        local bodyOk, count = ReplaceR15BodyFromSourceModel(humanoid, char, srcModel)
        if not bodyOk then
            SafeDestroy(srcModel)
            if ActiveTemporaryAvatarModel == srcModel then ActiveTemporaryAvatarModel = nil end
            return false, "R15 body replacement incomplete (" .. tostring(count) .. "/15 body parts)."
        end
    end

    local srcBC = srcModel:FindFirstChildOfClass("BodyColors")
    if srcBC and not char:FindFirstChildOfClass("BodyColors") then
        srcBC:Clone().Parent = char
    end
    ApplyTargetBodyColors(char, description)
    ApplyBodyScales(humanoid, description)

    local srcHum = srcModel:FindFirstChildOfClass("Humanoid")
    if srcHum then
        for scaleName in pairs(SCALE_PROP) do
            local srcSV = srcHum:FindFirstChild(scaleName)
            local realSV = humanoid:FindFirstChild(scaleName)
            if srcSV and realSV then pcall(function() realSV.Value = srcSV.Value end) end
        end
    end

    SyncBodyAttachments(char, srcModel)

    for _, oldHair in ipairs(char:GetChildren()) do
        if IsHairAccessory(oldHair) and not IsMarkedTargetAccessory(oldHair) then SafeDestroy(oldHair) end
    end

    local entries = {}
    for _, child in ipairs(srcModel:GetDescendants()) do
        if (child:IsA("Accessory") or child:IsA("Hat")) and not IsNestedAccessory(child, srcModel) then
            local clone = child:Clone()
            if clone then
                MarkTargetAccessory(clone)
                table.insert(entries, {source = child, clone = clone})
            end
        end
    end

    for _, entry in ipairs(entries) do
        local source, clone = entry.source, entry.clone
        if rigType == Enum.HumanoidRigType.R6 then
            local attached = AttachAccessoryExactR6(clone, char, srcModel, source)
            if attached and IsShoulderAccessory(clone) then
                for _, delay in ipairs({0, 0.08}) do
                    task.delay(delay, function()
                        if clone.Parent == char then pcall(WeldShoulderR6, clone, char, srcModel, source) end
                    end)
                end
            elseif not attached then
                SafeDestroy(clone)
            end
        else
            AddR15Accessory(clone, char, humanoid, srcModel, source)
        end
    end

    if rigType == Enum.HumanoidRigType.R15 then
        RepairR15Accessories(char)
        RepairR15AccessoriesFromSource(char, srcModel)
        RepairR15HeadAccessories(char, srcModel)
    end

    local attachedClones = {}
    for _, entry in ipairs(entries) do
        if entry.clone.Parent == char then table.insert(attachedClones, entry.clone) end
    end
    if #activeHairTemplates == 0 then CaptureHairTemplates(attachedClones) end

    for _, cls in ipairs({"Shirt", "Pants", "ShirtGraphic"}) do
        local old = char:FindFirstChildOfClass(cls)
        if old then SafeDestroy(old) end
        local src = srcModel:FindFirstChildOfClass(cls)
        if src then src:Clone().Parent = char end
    end

    EnforceTargetAccessories(char, originalAccessories, attachedClones)
    if rigType == Enum.HumanoidRigType.R15 then
        RepairR15AccessoriesFromSource(char, srcModel)
        RepairR15HeadAccessories(char, srcModel)
    end
    ApplyTargetBodyColors(char, description)

    task.delay(0.2, function()
        SafeDestroy(srcModel)
        if ActiveTemporaryAvatarModel == srcModel then
            ActiveTemporaryAvatarModel = nil
        end
    end)
    return true, "Applied via " .. GetRigName(humanoid) .. " pipeline."
end

-- A traceback helper is deliberately defensive because some executors expose
-- only part of the standard Lua debug library.
function AvatarApplyTraceback(err)
    local message = tostring(err)
    local dbg = debug
    if dbg and type(dbg.traceback) == "function" then
        local ok, trace = pcall(dbg.traceback, message, 2)
        if ok and trace then return tostring(trace) end
    end
    return message
end

-- Catch errors thrown anywhere in the custom appearance pipeline and release
-- its temporary model instead of returning the unhelpful "loadstring1" error.
function TryVisualSwapGuarded(description)
    local ok, result, detail = xpcall(function()
        return TryVisualSwap(description)
    end, AvatarApplyTraceback)

    if not ok then
        if ActiveTemporaryAvatarModel then
            SafeDestroy(ActiveTemporaryAvatarModel)
            ActiveTemporaryAvatarModel = nil
        end
        return false, "Custom avatar pipeline crashed:\n" .. tostring(result):sub(1, 1400)
    end

    return result, detail
end

-- Compatibility fallback for executors/clients where one of the model-building
-- APIs used by the custom pipeline is unavailable. Roblox applies the same
-- HumanoidDescription through the Humanoid's supported API instead.
function ApplyHumanoidDescriptionCompat(humanoid, description)
    if not humanoid or not description then
        return false, "Humanoid or HumanoidDescription is missing."
    end

    local verification
    pcall(function()
        verification = Enum.AssetTypeVerification.Default
    end)

    local methods = {
        {name = "ApplyDescriptionResetAsync", async = true},
        {name = "ApplyDescriptionAsync", async = true},
        {name = "ApplyDescriptionReset", async = false},
        {name = "ApplyDescription", async = false},
    }
    local errors = {}

    for _, entry in ipairs(methods) do
        local gotMethod, method = pcall(function()
            return humanoid[entry.name]
        end)

        if gotMethod and type(method) == "function" then
            local callOk, callError = false, nil

            if entry.async and verification ~= nil then
                callOk, callError = pcall(method, humanoid, description, verification)
            end
            if not callOk then
                callOk, callError = pcall(method, humanoid, description)
            end

            if callOk then
                return true, "Applied via " .. entry.name .. "."
            end
            table.insert(errors, entry.name .. ": " .. tostring(callError))
        else
            table.insert(errors, entry.name .. " is unavailable")
        end
    end

    return false, table.concat(errors, " | ")
end

function ApplyAvatar(description)
    if not description then
        return false, "HumanoidDescription is missing."
    end

    local char, humanoid = GetCharacter()
    if not char or not humanoid or not IsSupportedRig(humanoid) then
        return false, "Unsupported character rig."
    end

    -- Stop any previous appearance enforcement before applying a new avatar.
    if type(CancelAppearanceEnforcement) == "function" then
        pcall(CancelAppearanceEnforcement)
    end

    -- Prefer Roblox's native HumanoidDescription pipeline. This avoids the
    -- executor-sensitive custom model/weld pipeline that caused nil calls
    -- during URL-based execution.
    local nativeCall, nativeOk, nativeMessage = pcall(function()
        return ApplyHumanoidDescriptionCompat(humanoid, description)
    end)

    if nativeCall and nativeOk then
        pcall(function()
            ActiveTargetBodyColors = ReadBodyColors(nil, description)
            ApplyTargetBodyColors(char, description)
            ApplyBodyScales(humanoid, description)

            local hairAccessories = {}
            for _, child in ipairs(char:GetChildren()) do
                if child:IsA("Accessory") or child:IsA("Hat") then
                    table.insert(hairAccessories, child)
                end
            end
            CaptureHairTemplates(hairAccessories)
        end)

        pcall(function()
            if type(StartAppearanceGuard) == "function" then
                StartAppearanceGuard(char, description)
            end
        end)

        return true, "Applied using Roblox native HumanoidDescription API."
    end

    -- Keep the custom visual pipeline as a fallback for environments where
    -- Roblox's native description methods are unavailable or blocked.
    local nativeError = nativeCall and tostring(nativeMessage) or tostring(nativeOk)
    local visualCall, visualOk, visualMessage = xpcall(function()
        return TryVisualSwapGuarded(description)
    end, AvatarApplyTraceback)

    if visualCall and visualOk then
        pcall(function()
            if type(StartAppearanceGuard) == "function" then
                StartAppearanceGuard(char, description)
            end
        end)
        return true, tostring(visualMessage or "Avatar applied.")
    end

    local visualError = visualCall and tostring(visualMessage) or tostring(visualOk)
    return false, "Roblox native apply failed: " .. nativeError
        .. "\nCustom visual fallback failed: " .. visualError
end

function RemoveFakeKorbloxR6(char)
    local leg = char and char:FindFirstChild("Right Leg")
    if not leg then return end
    for _, child in ipairs(leg:GetChildren()) do
        if child.Name == "FakeKorbloxMesh" then SafeDestroy(child) end
    end
    leg.Transparency = 0
end

function RemoveFakeKorbloxR15(char)
    if not char then return end
    for _, child in ipairs(char:GetChildren()) do
        if child:IsA("BasePart") and child.Name:sub(1, 26) == "R6AvatarChangerKorbloxR15_" then SafeDestroy(child) end
    end
    for _, name in ipairs({"RightUpperLeg", "RightLowerLeg", "RightFoot"}) do
        local part = char:FindFirstChild(name)
        if part and part:IsA("BasePart") then pcall(function() part.Transparency = 0 end) end
    end
end

function RemoveFakeKorblox()
    local char = LocalPlayer.Character
    local h = char and char:FindFirstChildOfClass("Humanoid")
    if not IsSupportedRig(h) then return end
    if IsR15(h) then RemoveFakeKorbloxR15(char) else RemoveFakeKorbloxR6(char) end
end

function CreateFakeKorbloxR6(char)
    local leg = char:FindFirstChild("Right Leg")
    if not leg then return false, "No Right Leg." end
    RemoveFakeKorbloxR6(char)
    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType = Enum.MeshType.FileMesh
    mesh.MeshId = "rbxassetid://" .. FAKE_KORBLOX_MESH_ID
    mesh.TextureId = "rbxassetid://" .. FAKE_KORBLOX_TEXTURE_ID
    mesh.Name = "FakeKorbloxMesh"
    mesh.Parent = leg
    leg.Transparency = 0.1
    leg.BrickColor = BrickColor.new("Really black")
    leg.Material = Enum.Material.Plastic
    return true, "Fake Korblox applied to R6."
end

function CreateFakeKorbloxR15(char)
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if not humanoid or not IsR15(humanoid) then return false, "R15 Humanoid not found." end

    local sourceDescription
    pcall(function() sourceDescription = humanoid:GetAppliedDescription() end)
    if not sourceDescription and activeSkinDescription then sourceDescription = activeSkinDescription:Clone() end
    if not sourceDescription then sourceDescription = GetDescription(LocalPlayer.UserId) end
    if not sourceDescription then return false, "Could not get the current R15 description." end

    local d = sourceDescription:Clone()
    pcall(function() d.RightLeg = KORBLOX_RIGHT_LEG_ID end)
    local src = CreateHumanoidModelFromDescriptionCompat(d, Enum.HumanoidRigType.R15)
    SafeDestroy(d)
    SafeDestroy(sourceDescription)
    if not src then return false, "R15 Korblox model could not be created." end

    RemoveFakeKorbloxR15(char)
    pcall(function() src:PivotTo(CFrame.new(0, -9999, 0)) end)
    src.Parent = workspace

    local copied = 0
    for _, name in ipairs({"RightUpperLeg", "RightLowerLeg", "RightFoot"}) do
        local target = char:FindFirstChild(name)
        local source = src:FindFirstChild(name)
        if target and source and target:IsA("BasePart") and source:IsA("BasePart") then
            local overlay = source:Clone()
            overlay.Name = "R6AvatarChangerKorbloxR15_" .. name
            overlay.Anchored = false
            overlay.CanCollide = false
            overlay.CanTouch = false
            overlay.CanQuery = false
            overlay.Massless = true
            overlay.CFrame = target.CFrame
            for _, desc in ipairs(overlay:GetDescendants()) do
                if desc:IsA("Attachment") or IsJoint(desc) then SafeDestroy(desc) end
            end
            overlay.Parent = char
            local weld = Instance.new("WeldConstraint")
            weld.Part0 = target
            weld.Part1 = overlay
            weld.Parent = overlay
            target.Transparency = 1
            copied = copied + 1
        end
    end
    SafeDestroy(src)
    if copied == 0 then
        RemoveFakeKorbloxR15(char)
        return false, "R15 Korblox leg parts were not available."
    end
    return true, "Fake Korblox applied to R15."
end

function CreateFakeKorblox()
    local char = LocalPlayer.Character
    if not char then return false, "No character." end
    local h = char:FindFirstChildOfClass("Humanoid")
    if not IsSupportedRig(h) then return false, "Unsupported rig: " .. GetRigName(h) end
    if IsR15(h) then return CreateFakeKorbloxR15(char) end
    return CreateFakeKorbloxR6(char)
end

function SetHeadTransparency(value)
    local char = LocalPlayer.Character
    local head = char and char:FindFirstChild("Head")
    if not head then return false end
    pcall(function() head.Transparency = value end)
    for _, child in ipairs(head:GetDescendants()) do
        if child:IsA("Decal") or child:IsA("Texture") or child:IsA("BasePart") then
            pcall(function() child.Transparency = value end)
        end
    end
    return true
end

function RemoveFakeHeadless() SetHeadTransparency(0) end

function CreateFakeHeadless()
    local char = LocalPlayer.Character
    if not char then return false, "No character." end
    local h = char:FindFirstChildOfClass("Humanoid")
    if not IsSupportedRig(h) then return false, "Unsupported rig: " .. GetRigName(h) end
    if not SetHeadTransparency(1) then return false, "No head." end
    return true, "Fake Headless enabled."
end

function ApplyExtras()
    pcall(function()
        if FakeHeadlessEnabled then CreateFakeHeadless() else RemoveFakeHeadless() end
        if AutoKorbloxForSkin or FakeKorbloxEnabled then CreateFakeKorblox() else RemoveFakeKorblox() end
    end)
end

function ApplySkinWithExtras(description, rig)
    if not description then return false, "No description." end
    AutoKorbloxForSkin = DescriptionHasKorblox(description)

    local okCall, ok, message = xpcall(function()
        return ApplyAvatar(description)
    end, AvatarApplyTraceback)
    if not okCall then
        return false, "Avatar apply error:\n" .. tostring(ok):sub(1, 1400)
    end
    if not ok then return false, message end

    if rig == "R6" then
        local char = LocalPlayer.Character
        local baseline = char and CaptureCharacterAnimationBaseline(char)
        if baseline then RestoreAnimationBaseline(char, baseline) end
    end

    task.defer(function()
        if closed then return end
        ApplyExtras()
        if RefreshDashboard then RefreshDashboard() end
    end)
    return true, message
end

function ApplySkin(description, uid, name, rig)
    local ok, message = ApplySkinWithExtras(description, rig)
    if ok then
        activeSkinUserId = uid
        activeSkinName = name
        activeSkinRigType = rig
        SafeDestroy(activeSkinDescription)
        activeSkinDescription = description:Clone()
    end
    return ok, message
end

function ParseRobloxCatalogAssetId(textValue)
    local text = trim(textValue)
    if text == "" then return nil end
    local id = text:match("roblox%.com/catalog/(%d+)")
        or text:match("rbxassetid://(%d+)")
        or text:match("^asset:(%d+)$")
    return id and tonumber(id) or nil
end

function GetCatalogItemDetails(assetId)
    local ok, result = pcall(function()
        return AvatarEditorService:GetBatchItemDetailsAsync({assetId}, Enum.AvatarItemType.Asset)
    end)
    if ok and type(result) == "table" and type(result[1]) == "table" then return result[1] end
    return nil
end

function CatalogAssetTypeName(details)
    if not details then return "" end
    local raw = tostring(details.AssetType or details.assetType or "")
    local tail = raw:match("([%w_]+)$") or raw
    return (string.lower(tail):gsub("[^%a%d]", ""))
end

function FindAccessoryInContainer(root)
    if not root then return nil end
    if root:IsA("Accessory") or root:IsA("Hat") then return root end
    for _, obj in ipairs(root:GetDescendants()) do
        if obj:IsA("Accessory") or obj:IsA("Hat") then return obj end
    end
    return nil
end

function LoadCatalogAccessoryInstance(assetId)
    local ok, objects = pcall(function() return game:GetObjects("rbxassetid://" .. tostring(assetId)) end)
    if ok and type(objects) == "table" then
        for _, root in ipairs(objects) do
            local accessory = FindAccessoryInContainer(root)
            local clone = accessory and accessory:Clone()
            SafeDestroy(root)
            if clone then return clone end
        end
    end
    local ok2, model = pcall(function() return InsertService:LoadAsset(assetId) end)
    if ok2 and model then
        local accessory = FindAccessoryInContainer(model)
        local clone = accessory and accessory:Clone()
        SafeDestroy(model)
        if clone then return clone end
    end
    return nil, "Executor cannot load this catalog asset in the current experience."
end

function EquipCatalogAccessory(assetId)
    local char, humanoid = GetCharacter()
    if not char or not humanoid then return false, "Character not found." end

    local accessory, err = LoadCatalogAccessoryInstance(assetId)
    if not accessory then return false, err end
    MarkTargetAccessory(accessory)

    if IsR15(humanoid) then
        local layered = IsLayeredR15Accessory(accessory)
        pcall(function() humanoid:AddAccessory(accessory) end)
        if accessory.Parent == char then
            return true, layered and "Layered catalog accessory equipped on R15." or "Catalog accessory equipped."
        end
        SafeDestroy(accessory)
        return false, "Roblox rejected the catalog accessory on this character."
    end

    local attached = false
    pcall(function() attached = AttachAccessoryExactR6(accessory, char, char, accessory) end)
    if attached and accessory.Parent == char then return true, "Catalog accessory equipped on R6." end

    local handle = accessory:FindFirstChild("Handle")
    local torso = char:FindFirstChild("Torso")
    if handle and torso and handle:IsA("BasePart") and torso:IsA("BasePart") then
        PrepareHandle(handle)
        local front = FindNamedAttachment(handle, "BodyFrontAttachment")
        local target = FindNamedAttachment(torso, "BodyFrontAttachment")
        if not target then
            target = Instance.new("Attachment")
            target.Name = "BodyFrontAttachment"
            target.CFrame = CFrame.new(0, 0, -0.5)
            target.Parent = torso
        end
        handle.CFrame = front and (target.WorldCFrame * front.CFrame:Inverse()) or torso.CFrame
        WeldParts(torso, handle, torso.CFrame:ToObjectSpace(handle.CFrame), CFrame.identity, "CatalogAccessoryWeld")
        accessory.Parent = char
        return true, "Catalog accessory equipped on R6 (visual fallback)."
    end

    SafeDestroy(accessory)
    return false, "Could not attach this catalog item to the current rig."
end

function ApplyCatalogItem(assetId)
    assetId = tonumber(assetId)
    if not assetId or assetId < 1 then return false, "Invalid catalog asset ID." end
    local details = GetCatalogItemDetails(assetId)
    local displayName = details and (details.Name or details.name) or ("Asset " .. tostring(assetId))

    if CatalogAssetTypeName(details) == "shirt" then
        local _, humanoid = GetCharacter()
        if not humanoid then return false, "Character not found." end
        local desc
        pcall(function() desc = humanoid:GetAppliedDescription() end)
        if not desc then return false, "Could not read current appearance." end
        desc.Shirt = assetId
        local ok, msg = ApplyAvatar(desc)
        SafeDestroy(desc)
        if ok then return true, tostring(displayName) .. " applied." end
        return false, msg
    end

    local ok, msg = EquipCatalogAccessory(assetId)
    return ok, ok and (tostring(displayName) .. ": " .. tostring(msg)) or msg
end

DESC_NUMBERS = {
    "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg",
    "Face", "Shirt", "Pants", "GraphicTShirt",
    "ClimbAnimation", "FallAnimation", "IdleAnimation", "JumpAnimation",
    "MoodAnimation", "RunAnimation", "SwimAnimation", "WalkAnimation",
    "BodyTypeScale", "DepthScale", "HeadScale", "HeightScale", "ProportionScale", "WidthScale",
}
DESC_COLORS = {"HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor"}
DESC_STRINGS = {"HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory",
    "ShouldersAccessory", "FrontAccessory", "BackAccessory", "WaistAccessory"}

function V3ToTable(v)
    if typeof(v) == "Vector3" then return {v.X, v.Y, v.Z} end
    return nil
end

function TableToV3(t)
    if type(t) ~= "table" then return nil end
    return Vector3.new(tonumber(t[1]) or 0, tonumber(t[2]) or 0, tonumber(t[3]) or 0)
end

function SerializeDescription(desc)
    local data = {n = {}, c = {}, s = {}, acc = {}}
    for _, k in ipairs(DESC_NUMBERS) do
        local ok, v = pcall(function() return desc[k] end)
        if ok and type(v) == "number" then data.n[k] = v end
    end
    for _, k in ipairs(DESC_COLORS) do
        local ok, v = pcall(function() return desc[k] end)
        if ok and typeof(v) == "Color3" then
            data.c[k] = {math.floor(v.R * 255 + 0.5), math.floor(v.G * 255 + 0.5), math.floor(v.B * 255 + 0.5)}
        end
    end
    for _, k in ipairs(DESC_STRINGS) do
        local ok, v = pcall(function() return desc[k] end)
        if ok and type(v) == "string" and v ~= "" then data.s[k] = v end
    end
    local ok, list = pcall(function() return desc:GetAccessories(true) end)
    if ok and type(list) == "table" then
        for _, spec in ipairs(list) do
            local t = spec.AccessoryType
            table.insert(data.acc, {
                id = tonumber(spec.AssetId),
                type = typeof(t) == "EnumItem" and t.Name or tostring(t),
                layered = spec.IsLayered == true,
                order = tonumber(spec.Order),
                puff = tonumber(spec.Puffiness),
                pos = V3ToTable(spec.Position),
                rot = V3ToTable(spec.Rotation),
                scale = V3ToTable(spec.Scale),
            })
        end
    end
    return data
end

function BuildAccessorySpecs(list, withTransforms)
    local specs = {}
    for _, a in ipairs(list or {}) do
        local okType, accType = pcall(function() return Enum.AccessoryType[a.type] end)
        if tonumber(a.id) and okType and accType then
            local spec = {
                AssetId = tonumber(a.id),
                AccessoryType = accType,
                IsLayered = a.layered == true,
                Order = tonumber(a.order) or 0,
            }
            if tonumber(a.puff) then spec.Puffiness = tonumber(a.puff) end
            if withTransforms then
                spec.Position = TableToV3(a.pos)
                spec.Rotation = TableToV3(a.rot)
                spec.Scale = TableToV3(a.scale)
            end
            table.insert(specs, spec)
        end
    end
    return specs
end

function DeserializeDescription(data)
    if type(data) ~= "table" then return nil end
    local d = Instance.new("HumanoidDescription")
    local numbers = type(data.n) == "table" and data.n or {}
    for _, k in ipairs(DESC_NUMBERS) do
        if type(numbers[k]) == "number" then pcall(function() d[k] = numbers[k] end) end
    end
    local colors = type(data.c) == "table" and data.c or {}
    for _, k in ipairs(DESC_COLORS) do
        local v = colors[k]
        if type(v) == "table" then
            pcall(function() d[k] = Color3.fromRGB(tonumber(v[1]) or 0, tonumber(v[2]) or 0, tonumber(v[3]) or 0) end)
        end
    end

    local applied = false
    if type(data.acc) == "table" and #data.acc > 0 then
        applied = pcall(function() d:SetAccessories(BuildAccessorySpecs(data.acc, true), true) end)
        if not applied then
            applied = pcall(function() d:SetAccessories(BuildAccessorySpecs(data.acc, false), true) end)
        end
    end
    if not applied then
        local strings = type(data.s) == "table" and data.s or {}
        for _, k in ipairs(DESC_STRINGS) do
            if type(strings[k]) == "string" then pcall(function() d[k] = strings[k] end) end
        end
    end
    return d
end

function DescriptionSignature(data)
    if type(data) ~= "table" then return "" end
    local parts = {}
    local numbers = data.n or {}
    for _, k in ipairs(DESC_NUMBERS) do
        table.insert(parts, k .. "=" .. string.format("%.3f", tonumber(numbers[k]) or 0))
    end
    local colors = data.c or {}
    for _, k in ipairs(DESC_COLORS) do
        local v = colors[k] or {}
        table.insert(parts, k .. "=" .. tostring(v[1]) .. "," .. tostring(v[2]) .. "," .. tostring(v[3]))
    end
    local ids = {}
    for _, a in ipairs(data.acc or {}) do
        table.insert(ids, tostring(a.id) .. ":" .. tostring(a.type) .. ":" .. tostring(a.layered))
    end
    if #ids == 0 then
        for _, k in ipairs(DESC_STRINGS) do table.insert(ids, k .. "=" .. tostring((data.s or {})[k] or "")) end
    end
    table.sort(ids)
    table.insert(parts, table.concat(ids, ";"))
    return table.concat(parts, "|")
end

Favourites = rawget(ENV, "R6FavouritesStore") or {}
ENV.R6FavouritesStore = Favourites

function FavHas(uid) return Favourites[tostring(uid)] ~= nil end

function FavFilePath(name, uid)
    local clean = trim((tostring(name or ""):gsub("[^%w_%- ]", "_")))
    if clean == "" then clean = "User_" .. tostring(uid) end
    return FAV_FOLDER .. "/" .. clean .. ".fav"
end

function ParseFavContent(content)
    if type(content) ~= "string" then return nil end
    local ok, data = pcall(function() return HttpService:JSONDecode(content) end)
    if ok and type(data) == "table" and tonumber(data.userId) then return data end
    local uid = tonumber((content:gsub("[^0-9]", "")))
    if uid then return {userId = uid} end
    return nil
end

function DeleteFavouriteFiles(uid)
    if not FavFilesOk then return end
    pcall(function()
        for _, fp in ipairs(listfiles(FAV_FOLDER)) do
            fp = tostring(fp)
            if fp:sub(-4) == ".fav" then
                local ok, content = pcall(readfile, fp)
                local data = ok and ParseFavContent(content)
                if data and tonumber(data.userId) == tonumber(uid) then pcall(delfile, fp) end
            end
        end
    end)
end

function WriteFavourite(entry)
    if not FavFilesOk or not entry then return end
    DeleteFavouriteFiles(entry.userId)
    local path = FavFilePath(entry.name, entry.userId)
    local payload = {
        userId = entry.userId,
        name = entry.name,
        rig = entry.rig,
        savedAt = entry.savedAt,
        desc = entry.desc,
    }
    local ok = pcall(function() writefile(path, HttpService:JSONEncode(payload)) end)
    if ok then entry.filePath = path end
end

function FreezeFavourite(entry, description, rig)
    entry.desc = SerializeDescription(description)
    entry.rig = rig
    entry.savedAt = os.time()
    WriteFavourite(entry)
end

function FavRemove(uid)
    DeleteFavouriteFiles(uid)
    Favourites[tostring(uid)] = nil
end

function LoadFavourites()
    if not FavFilesOk then return end
    local ok, files = pcall(listfiles, FAV_FOLDER)
    if not ok or type(files) ~= "table" then return end
    for _, fp in ipairs(files) do
        fp = tostring(fp)
        if fp:sub(-4) == ".fav" then
            local okR, content = pcall(readfile, fp)
            local data = okR and ParseFavContent(content)
            local uid = data and tonumber(data.userId)
            if uid and uid >= 1 then
                local fileName = fp:gsub("\\", "/"):match("([^/]+)%.fav$")
                Favourites[tostring(uid)] = {
                    userId = uid,
                    name = data.name or fileName or tostring(uid),
                    rig = data.rig,
                    desc = type(data.desc) == "table" and data.desc or nil,
                    savedAt = tonumber(data.savedAt),
                    filePath = fp,
                    thumb = ThumbnailCache[CacheKey(uid)] or "",
                }
            end
        end
    end
end

function SortedFavourites()
    local list = {}
    for _, entry in pairs(Favourites) do table.insert(list, entry) end
    table.sort(list, function(a, b) return string.lower(tostring(a.name)) < string.lower(tostring(b.name)) end)
    return list
end

function GetRequestFunction()
    if syn and typeof(syn.request) == "function" then return syn.request end
    if http and typeof(http.request) == "function" then return http.request end
    if typeof(http_request) == "function" then return http_request end
    if typeof(request) == "function" then return request end
    return nil
end

function GetCustomAssetFunction()
    if typeof(getcustomasset) == "function" then return getcustomasset end
    if typeof(getsynasset) == "function" then return getsynasset end
    return nil
end

function SimpleHash(text)
    local h = 5381
    text = tostring(text or "")
    for i = 1, #text do h = (h * 33 + string.byte(text, i)) % 4294967296 end
    return string.format("%08x", h)
end

VIDEO_EXTENSIONS = {mp4 = true, webm = true, mov = true, m4v = true}

function MediaExtension(path)
    local ext = tostring(path):lower():match("%.([%a%d]+)%?") or tostring(path):lower():match("%.([%a%d]+)$")
    return ext or ""
end

function MediaKind(path)
    return VIDEO_EXTENSIONS[MediaExtension(path)] and "Video" or "Image"
end

function NormalizeBackgroundSource(src)
    src = trim(src):gsub("^file://", "")
    if src == "" then return "" end
    local id = src:match("rbxassetid://(%d+)") or src:match("^(%d+)$")
    if not id and src:find("roblox.com", 1, true) then id = src:match("[?&]id=(%d+)") end
    if id then return "rbxassetid://" .. id end
    return src
end

function DetectMediaExtension(body, contentType, url)
    contentType = string.lower(tostring(contentType or ""))
    if body:sub(1, 6) == "GIF89a" or body:sub(1, 6) == "GIF87a" or contentType:find("gif", 1, true) then return "gif" end
    if body:sub(1, 8) == "\137PNG\r\n\026\n" or contentType:find("png", 1, true) then return "png" end
    if body:sub(1, 2) == "\255\216" or contentType:find("jpeg", 1, true) then return "jpg" end
    if (body:sub(1, 4) == "RIFF" and body:sub(9, 12) == "WEBP") or contentType:find("webp", 1, true) then return "webp" end
    if body:sub(5, 8) == "ftyp" or contentType:find("mp4", 1, true) then return "mp4" end
    if contentType:find("webm", 1, true) then return "webm" end
    local ext = MediaExtension(url)
    if ext == "" or #ext > 5 then ext = "bin" end
    return ext
end

function DownloadMedia(url)
    if not FilesOk then return nil, "Executor file storage is unavailable." end
    EnsureFolder(BG_FOLDER)
    local body, contentType = nil, ""
    local req = GetRequestFunction()
    if req then
        local ok, res = pcall(function()
            return req({Url = url, Method = "GET", Headers = {["User-Agent"] = "Mozilla/5.0"}})
        end)
        if ok and type(res) == "table" then
            local code = tonumber(res.StatusCode or res.statusCode or 0) or 0
            if (res.Success == true or (code >= 200 and code < 400)) and type(res.Body) == "string" and #res.Body > 0 then
                body = res.Body
                for k, v in pairs(res.Headers or res.headers or {}) do
                    if string.lower(tostring(k)) == "content-type" then contentType = tostring(v) end
                end
            end
        end
    end
    if not body then
        local ok, res = pcall(function() return game:HttpGet(url) end)
        if ok and type(res) == "string" and #res > 0 then body = res end
    end
    if not body then return nil, "Could not download the media." end

    local path = BG_FOLDER .. "/media_" .. SimpleHash(url) .. "." .. DetectMediaExtension(body, contentType, url)
    local ok = pcall(writefile, path, body)
    if not ok then return nil, "Downloaded media could not be saved." end
    return path
end

function ResolveBackground(source)
    source = NormalizeBackgroundSource(source)
    if source == "" then return nil, nil, "Empty source." end
    if source:match("^rbxassetid://") then return source, "Image" end

    local custom = GetCustomAssetFunction()
    local path
    local okFile, isLocal = pcall(function() return FilesOk and isfile(source) end)
    if okFile and isLocal then
        path = source
    elseif source:match("^https?://") then
        if not custom then return nil, nil, "This executor can't load web media (getcustomasset is missing)." end
        local err
        path, err = DownloadMedia(source)
        if not path then return nil, nil, err end
    else
        return nil, nil, "Unsupported source. Use a Roblox asset id, a direct media URL or a local file."
    end

    if not custom then return nil, nil, "getcustomasset is not available in this executor." end
    local ok, id = pcall(custom, path)
    if ok and type(id) == "string" and id ~= "" then return id, MediaKind(path) end
    return nil, nil, "The media file could not be converted into a Roblox asset."
end

BACKGROUND_MODES = {"Cover", "Fit", "Stretch", "Tile"}
backgroundReady = false
backgroundKind = "Image"

function ApplyBackgroundMode(mode)
    local valid = false
    for _, m in ipairs(BACKGROUND_MODES) do if m == mode then valid = true end end
    if not valid then mode = "Cover" end
    Settings.BackgroundMode = mode
    local scaleType = ({Cover = Enum.ScaleType.Crop, Fit = Enum.ScaleType.Fit, Stretch = Enum.ScaleType.Stretch, Tile = Enum.ScaleType.Tile})[mode]
    for _, obj in ipairs({bgImage, bgVideo}) do
        if obj then
            pcall(function() obj.ScaleType = scaleType end)
            if mode == "Tile" then pcall(function() obj.TileSize = UDim2.fromOffset(256, 256) end) end
        end
    end
end

function RefreshBackgroundVisibility()
    if not bgImage then return end
    local visible = main and main.Visible and backgroundReady and Settings.BackgroundURL ~= ""
    bgImage.Visible = visible and backgroundKind == "Image"
    bgVideo.Visible = visible and backgroundKind == "Video"
    bgTint.Visible = visible
    pcall(function()
        if visible and backgroundKind == "Video" then bgVideo:Play() else bgVideo:Pause() end
    end)
end

function SetBackground(source)
    local id, kind, err = ResolveBackground(source)
    if not id then return false, err end
    backgroundKind = kind
    backgroundReady = true
    if kind == "Video" then
        bgImage.Image = ""
        local ok = pcall(function()
            bgVideo.Video = id
            bgVideo.Looped = true
            bgVideo.Volume = 0
            bgVideo.TimePosition = 0
        end)
        if not ok then
            backgroundReady = false
            return false, "The file could not be opened as a video."
        end
    else
        pcall(function() bgVideo:Pause() end)
        bgVideo.Video = ""
        bgImage.Image = id
    end
    Settings.BackgroundURL = NormalizeBackgroundSource(source)
    ApplyBackgroundMode(Settings.BackgroundMode)
    RefreshBackgroundVisibility()
    return true, (kind == "Video" and "Video" or "Image") .. " background applied."
end

function ClearBackground()
    backgroundReady = false
    Settings.BackgroundURL = ""
    if bgImage then bgImage.Image = "" end
    if bgVideo then
        pcall(function() bgVideo:Pause() end)
        bgVideo.Video = ""
    end
    RefreshBackgroundVisibility()
    SaveSettings()
end

gui = make("ScreenGui", {
    Name = GUI_NAME,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 9999,
}, GuiParent)

WIN_W, WIN_H = 760, 480
AUTO_HIDE_DELAY = 20

main = make("Frame", {
    Name = "Window",
    Size = UDim2.fromOffset(WIN_W, WIN_H),
    Position = UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2),
    BorderSizePixel = 0,
    Active = true,
    ClipsDescendants = true,
    Visible = false,
}, gui)
corner(main, 16)
Bg(main, "bg", 0.3)
newStroke(main, 0.45)
mainScale = Instance.new("UIScale")
mainScale.Parent = main

function UpdateWindowScale()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local view = camera.ViewportSize
    mainScale.Scale = math.clamp(math.min((view.X - 24) / WIN_W, (view.Y - 24) / WIN_H), 0.45, 1)
end
UpdateWindowScale()

bgImage = make("ImageLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ImageTransparency = 0.25,
    ScaleType = Enum.ScaleType.Crop,
    Visible = false,
    ZIndex = 0,
}, main)
corner(bgImage, 16)
bgVideo = make("VideoFrame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Looped = true,
    Volume = 0,
    Visible = false,
    ZIndex = 0,
}, main)
corner(bgVideo, 16)
bgTint = make("Frame", {
    Size = UDim2.fromScale(1, 1),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 0,
}, main)
corner(bgTint, 16)
Bg(bgTint, "bg", 0.5)

header = make("TextButton", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 52),
    BackgroundTransparency = 1,
    Text = "",
    AutoButtonColor = false,
    ZIndex = 2,
}, main)

Label(header, {
    Position = UDim2.fromOffset(20, 0),
    Size = UDim2.fromOffset(170, 52),
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    Text = "Avatar Changer",
})

tabBar = make("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(330, 34),
    BorderSizePixel = 0,
}, header)
corner(tabBar, 10)
Bg(tabBar, "input", 0.35)
make("UIPadding", {PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3)}, tabBar)
make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, tabBar)

statusPill = make("Frame", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -56, 0.5, 0),
    Size = UDim2.fromOffset(104, 28),
    BorderSizePixel = 0,
}, header)
corner(statusPill, 14)
Bg(statusPill, "input", 0.35)
statusDot = make("Frame", {
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 12, 0.5, 0),
    Size = UDim2.fromOffset(8, 8),
    BorderSizePixel = 0,
    BackgroundColor3 = Theme.success,
}, statusPill)
corner(statusDot, 4)
statusPillText = Label(statusPill, {
    Position = UDim2.fromOffset(26, 0),
    Size = UDim2.new(1, -32, 1, 0),
    Font = Enum.Font.GothamSemibold,
    TextSize = 12,
    Text = "Ready",
})

closeBtn = Button(header, UDim2.new(1, -14, 0.5, 0), UDim2.fromOffset(32, 32), "×", "button", 18)
closeBtn.AnchorPoint = Vector2.new(1, 0.5)

headerLine = make("Frame", {
    Position = UDim2.fromOffset(16, 52),
    Size = UDim2.new(1, -32, 0, 1),
    BorderSizePixel = 0,
    ZIndex = 2,
}, main)
Bg(headerLine, "stroke", 0.65)

pages = make("Frame", {
    Position = UDim2.fromOffset(16, 64),
    Size = UDim2.new(1, -32, 1, -80),
    BackgroundTransparency = 1,
    ZIndex = 2,
}, main)

tabs = {}
tabOrder = {"Dashboard", "Favourites", "Settings"}
activeTab = "Dashboard"

for i, name in ipairs(tabOrder) do
    local page = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false}, pages)
    local button = make("TextButton", {
        Size = UDim2.fromOffset(105, 28),
        Text = name,
        Font = Enum.Font.GothamSemibold,
        TextSize = 12,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        LayoutOrder = i,
    }, tabBar)
    corner(button, 8)
    tabs[name] = {page = page, button = button}
end

function RefreshTabs()
    for name, tab in pairs(tabs) do
        local active = name == activeTab
        tab.page.Visible = active
        tab.button.BackgroundColor3 = active and Theme.accent or Theme.input
        tab.button.BackgroundTransparency = active and GlassAlpha(0.05) or 1
        tab.button.TextColor3 = active and Theme.onAccent or Theme.dim
    end
end
table.insert(Refreshers, RefreshTabs)

function SelectTab(name)
    if not tabs[name] then return end
    activeTab = name
    RefreshTabs()
end

for name, tab in pairs(tabs) do
    Track(tab.button.Activated:Connect(function() SelectTab(name) end))
end

dashPage = tabs.Dashboard.page
favPage = tabs.Favourites.page
settingsPage = tabs.Settings.page

function Card(parent, pos, size, base)
    local f = make("Frame", {Position = pos, Size = size, BorderSizePixel = 0}, parent)
    corner(f, 14)
    Bg(f, "surface", base or 0.4)
    newStroke(f, 0.7)
    return f
end

Toggles = {}
function MakeToggle(parent, pos, size, text, getValue, setValue)
    local b = make("TextButton", {
        Position = pos or UDim2.new(),
        Size = size,
        Text = "",
        AutoButtonColor = false,
        BorderSizePixel = 0,
    }, parent)
    corner(b, 10)
    Bg(b, "button", 0.3)
    newStroke(b, 0.72)
    local label = Label(b, {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -60, 1, 0),
        Font = Enum.Font.GothamSemibold,
        TextSize = 12,
        Text = text,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local track = make("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(32, 18),
        BorderSizePixel = 0,
    }, b)
    corner(track, 9)
    local knob = make("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, track)
    corner(knob, 7)

    local function refresh()
        local on = getValue() == true
        track.BackgroundColor3 = on and Theme.accent or Theme.stroke
        knob.Position = on and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
    end
    HoverRole[b] = "button"
    Track(b.MouseEnter:Connect(function() b.BackgroundColor3 = Theme.hover end))
    Track(b.MouseLeave:Connect(function() b.BackgroundColor3 = Theme.button end))
    Track(b.Activated:Connect(function()
        setValue(not getValue())
        refresh()
    end))
    table.insert(Refreshers, refresh)
    refresh()
    return b, label
end

function ChoiceGroup(container, options, getValue, setValue)
    local buttons = {}
    local function refresh()
        local current = getValue()
        for _, item in ipairs(buttons) do
            local active = item.value == current
            item.button.BackgroundColor3 = active and Theme.accent or Theme.button
            item.button.BackgroundTransparency = GlassAlpha(active and 0.05 or 0.3)
            item.button.TextColor3 = active and Theme.onAccent or Theme.dim
        end
    end
    for i, opt in ipairs(options) do
        local value = type(opt) == "table" and opt.value or opt
        local text = type(opt) == "table" and opt.text or tostring(opt)
        local b = make("TextButton", {
            Text = text,
            Font = Enum.Font.GothamSemibold,
            TextSize = 12,
            AutoButtonColor = false,
            BorderSizePixel = 0,
            LayoutOrder = i,
        }, container)
        corner(b, 8)
        Track(b.Activated:Connect(function()
            setValue(value)
            refresh()
        end))
        table.insert(buttons, {button = b, value = value})
    end
    table.insert(Refreshers, refresh)
    refresh()
    return refresh
end

function InputBox(parent, pos, size, placeholder)
    local box = make("TextBox", {
        Position = pos,
        Size = size,
        BorderSizePixel = 0,
        ClearTextOnFocus = false,
        PlaceholderText = placeholder,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = "",
    }, parent)
    corner(box, 10)
    Bg(box, "input", 0.3)
    Fg(box, "text")
    Paint(box, "PlaceholderColor3", "dim")
    newStroke(box, 0.65)
    make("UIPadding", {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, box)
    return box
end

currentCard = Card(dashPage, UDim2.fromOffset(0, 0), UDim2.fromOffset(236, 400))

avatarFrame = make("Frame", {
    Position = UDim2.fromOffset(18, 18),
    Size = UDim2.fromOffset(200, 200),
    BorderSizePixel = 0,
}, currentCard)
corner(avatarFrame, 12)
Bg(avatarFrame, "input", 0.35)
avatarImage = make("ImageLabel", {
    Position = UDim2.fromOffset(6, 6),
    Size = UDim2.new(1, -12, 1, -12),
    BackgroundTransparency = 1,
    ScaleType = Enum.ScaleType.Crop,
    Image = "",
}, avatarFrame)
corner(avatarImage, 10)

statusTitle = Label(currentCard, {
    Position = UDim2.fromOffset(18, 230),
    Size = UDim2.fromOffset(200, 22),
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    Text = "Ready",
    TextTruncate = Enum.TextTruncate.AtEnd,
})
statusText = Label(currentCard, {
    Position = UDim2.fromOffset(18, 254),
    Size = UDim2.fromOffset(200, 44),
    TextSize = 12,
    TextWrapped = true,
    TextYAlignment = Enum.TextYAlignment.Top,
    Text = "Enter a username, UserId or catalog URL and press Apply.",
}, "dim")
selectedLabel = Label(currentCard, {
    Position = UDim2.fromOffset(18, 302),
    Size = UDim2.fromOffset(200, 18),
    Font = Enum.Font.GothamSemibold,
    TextSize = 12,
    Text = "No avatar selected",
    TextTruncate = Enum.TextTruncate.AtEnd,
})
activeLabel = Label(currentCard, {
    Position = UDim2.fromOffset(18, 322),
    Size = UDim2.fromOffset(200, 16),
    TextSize = 11,
    Text = "Wearing: your avatar",
    TextTruncate = Enum.TextTruncate.AtEnd,
}, "dim")
resetBtn = Button(currentCard, UDim2.fromOffset(18, 348), UDim2.fromOffset(200, 34), "Reset to my avatar", "button")

Label(dashPage, {
    Position = UDim2.fromOffset(252, 0),
    Size = UDim2.fromOffset(476, 18),
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    Text = "Load avatar",
})
input = InputBox(dashPage, UDim2.fromOffset(252, 24), UDim2.fromOffset(346, 38), "Username, UserId or catalog URL")
applyBtn = Button(dashPage, UDim2.fromOffset(606, 24), UDim2.fromOffset(122, 38), "Apply", "accent", 13)
Label(dashPage, {
    Position = UDim2.fromOffset(252, 66),
    Size = UDim2.fromOffset(476, 16),
    TextSize = 11,
    Text = "Saved favourites always load their saved version.",
}, "dim")
favToggleBtn = Button(dashPage, UDim2.fromOffset(252, 90), UDim2.fromOffset(232, 34), "★  Add to Favourites", "button")
openFavBtn = Button(dashPage, UDim2.fromOffset(496, 90), UDim2.fromOffset(232, 34), "Open Favourites", "button")

Label(dashPage, {
    Position = UDim2.fromOffset(252, 140),
    Size = UDim2.fromOffset(476, 18),
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    Text = "Options",
})

function SetFakeHeadless(value)
    if busy then return end
    FakeHeadlessEnabled = value
    if value then
        local okCall, ok, msg = pcall(CreateFakeHeadless)
        if not okCall or ok == false then
            FakeHeadlessEnabled = false
            SetStatus("Headless", tostring(msg or ok or "Could not enable Fake Headless."), "error")
            return
        end
        SetStatus("Headless", "Fake Headless enabled.", "success")
    else
        pcall(RemoveFakeHeadless)
        SetStatus("Headless", "Fake Headless disabled.", "success")
    end
end

function SetFakeKorblox(value)
    if busy then return end
    FakeKorbloxEnabled = value
    if value then
        local okCall, ok, msg = pcall(CreateFakeKorblox)
        if not okCall or ok == false then
            FakeKorbloxEnabled = false
            SetStatus("Korblox", tostring(msg or ok or "Could not apply Fake Korblox."), "error")
            return
        end
        SetStatus("Korblox", "Fake Korblox enabled.", "success")
    else
        AutoKorbloxForSkin = false
        pcall(RemoveFakeKorblox)
        SetStatus("Korblox", "Fake Korblox disabled.", "success")
    end
end

MakeToggle(dashPage, UDim2.fromOffset(252, 164), UDim2.fromOffset(234, 38), "Re-apply after respawn",
    function() return Settings.AutoReapply end,
    function(v) Settings.AutoReapply = v SaveSettings() end)
MakeToggle(dashPage, UDim2.fromOffset(494, 164), UDim2.fromOffset(234, 38), "Notifications",
    function() return Settings.Notifications end,
    function(v) Settings.Notifications = v SaveSettings() end)
MakeToggle(dashPage, UDim2.fromOffset(252, 210), UDim2.fromOffset(234, 38), "Fake Headless",
    function() return FakeHeadlessEnabled end, SetFakeHeadless)
MakeToggle(dashPage, UDim2.fromOffset(494, 210), UDim2.fromOffset(234, 38), "Fake Korblox",
    function() return FakeKorbloxEnabled end, SetFakeKorblox)

Label(dashPage, {
    Position = UDim2.fromOffset(252, 262),
    Size = UDim2.fromOffset(476, 18),
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    Text = "Quick favourites",
})
quickScroll = make("ScrollingFrame", {
    Position = UDim2.fromOffset(252, 286),
    Size = UDim2.fromOffset(476, 80),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollingDirection = Enum.ScrollingDirection.X,
    AutomaticCanvasSize = Enum.AutomaticSize.X,
    CanvasSize = UDim2.new(),
}, dashPage)
make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, quickScroll)
quickEmpty = Label(quickScroll, {
    Size = UDim2.fromOffset(476, 60),
    TextSize = 12,
    Text = "No favourites yet. Apply a skin and press ★ Add to Favourites.",
}, "dim")

Label(dashPage, {
    Position = UDim2.fromOffset(252, 378),
    Size = UDim2.fromOffset(476, 18),
    TextSize = 11,
    Text = "Changes are local — other players may still see your original avatar.",
}, "dim")

Label(favPage, {
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.fromOffset(356, 22),
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    Text = "Favourites",
})
favCountLabel = Label(favPage, {
    Position = UDim2.fromOffset(0, 22),
    Size = UDim2.fromOffset(356, 16),
    TextSize = 11,
    Text = "",
}, "dim")
favScroll = make("ScrollingFrame", {
    Position = UDim2.fromOffset(0, 44),
    Size = UDim2.fromOffset(356, 356),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(),
}, favPage)
make("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, favScroll)
favEmpty = Label(favScroll, {
    Size = UDim2.new(1, -8, 0, 60),
    TextSize = 12,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Center,
    Text = "No favourite skins yet. Apply a skin and press ★ Add to Favourites on the Dashboard.",
}, "dim")

previewPanel = Card(favPage, UDim2.fromOffset(372, 0), UDim2.fromOffset(356, 400))
Label(previewPanel, {
    Position = UDim2.fromOffset(14, 10),
    Size = UDim2.new(1, -130, 0, 20),
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    Text = "Preview",
})
previewSubtitle = Label(previewPanel, {
    Position = UDim2.fromOffset(14, 30),
    Size = UDim2.new(1, -28, 0, 16),
    TextSize = 11,
    Text = "Select a favourite to preview it",
    TextTruncate = Enum.TextTruncate.AtEnd,
}, "dim")
previewBadge = make("TextLabel", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -14, 0, 10),
    Size = UDim2.fromOffset(104, 22),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    Text = "",
    Visible = false,
}, previewPanel)
corner(previewBadge, 11)

previewViewport = make("ViewportFrame", {
    Position = UDim2.fromOffset(12, 52),
    Size = UDim2.new(1, -24, 1, -150),
    BorderSizePixel = 0,
    Active = true,
    Ambient = Color3.fromRGB(175, 180, 195),
    LightColor = Color3.fromRGB(255, 255, 255),
    LightDirection = Vector3.new(-1, -2, -1),
}, previewPanel)
corner(previewViewport, 12)
Bg(previewViewport, "input", 0.4)
previewWorld = make("WorldModel", {}, previewViewport)
previewCamera = Instance.new("Camera")
previewCamera.FieldOfView = 50
previewCamera.Parent = previewViewport
previewViewport.CurrentCamera = previewCamera

previewSpinner = make("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, -16),
    Size = UDim2.fromOffset(28, 28),
    BackgroundTransparency = 1,
    Visible = false,
}, previewViewport)
do
    local ring = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, previewSpinner)
    corner(ring, 14)
    local s = newStroke(ring, 0.2)
    s.Thickness = 3
    local dotBlock = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, 0),
        Size = UDim2.fromOffset(8, 8),
        BorderSizePixel = 0,
    }, previewSpinner)
    corner(dotBlock, 4)
    Bg(dotBlock, "accent")
end
previewInfo = Label(previewViewport, {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 16),
    Size = UDim2.new(1, -32, 0, 34),
    TextSize = 12,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Center,
    Text = "Select a favourite to preview it",
}, "dim")
previewRetry = Button(previewViewport, UDim2.new(0.5, -45, 0.5, 40), UDim2.fromOffset(90, 28), "Retry", "button")
previewRetry.Visible = false

Label(previewPanel, {
    Position = UDim2.new(0, 14, 1, -94),
    Size = UDim2.new(1, -28, 0, 14),
    TextSize = 10,
    Text = "Drag to rotate · Scroll / pinch to zoom",
}, "dim")
previewResetBtn = Button(previewPanel, UDim2.new(0, 12, 1, -74), UDim2.fromOffset(96, 28), "Reset view", "button", 11)
previewRotateBtn = Button(previewPanel, UDim2.new(0, 114, 1, -74), UDim2.fromOffset(96, 28), "Rotate: ON", "button", 11)
previewCompareBtn = Button(previewPanel, UDim2.new(0, 216, 1, -74), UDim2.fromOffset(128, 28), "Showing: New", "button", 11)
previewCompareBtn.Visible = false
previewBtnA = Button(previewPanel, UDim2.new(0, 12, 1, -40), UDim2.new(0.5, -15, 0, 30), "Check update", "button")
previewBtnB = Button(previewPanel, UDim2.new(0.5, 3, 1, -40), UDim2.new(0.5, -15, 0, 30), "Apply", "accent")
previewBtnA.Visible = false
previewBtnB.Visible = false

previewModel = nil
previewToken = 0
previewYaw, previewPitch, previewDistance = 200, 8, 7
previewCenter = Vector3.new(0, 2.5, 0)
previewAutoRotate = true
previewDragging = false
previewLastPointer = nil
previewEntry = nil
previewShowingNew = false
pendingUpdate = nil
checkingUpdate = false
previewRetryAction = nil
PREVIEW_MIN_DISTANCE, PREVIEW_MAX_DISTANCE = 2.2, 28

function PreviewUpdateCamera()
    local orbit = CFrame.new(previewCenter)
        * CFrame.Angles(0, math.rad(previewYaw), 0)
        * CFrame.Angles(math.rad(previewPitch), 0, 0)
        * CFrame.new(0, 0, previewDistance)
    previewCamera.CFrame = CFrame.lookAt(orbit.Position, previewCenter)
end

function PreviewFrameModel(model)
    local ok, cf, size = pcall(function() return model:GetBoundingBox() end)
    if ok and cf and size then
        previewCenter = cf.Position
        previewDistance = math.clamp(math.max(size.Y, size.X) * 1.15 + 1.6, PREVIEW_MIN_DISTANCE, PREVIEW_MAX_DISTANCE)
    else
        previewCenter = Vector3.new(0, 2.5, 0)
        previewDistance = 7
    end
    previewYaw, previewPitch = 200, 8
    PreviewUpdateCamera()
end

function PreviewClearModel()
    previewToken = previewToken + 1
    SafeDestroy(previewModel)
    previewModel = nil
end

function PreviewSetState(state, text)
    previewSpinner.Visible = state == "loading"
    previewInfo.Visible = state ~= "ready"
    previewInfo.Text = text or ""
    previewInfo.TextColor3 = state == "error" and Theme.danger or Theme.dim
    previewRetry.Visible = state == "error"
end

function PreviewRenderData(data, rig)
    PreviewClearModel()
    local token = previewToken
    PreviewSetState("loading", "Loading 3D model...")
    task.spawn(function()
        local ok, err = pcall(function()
            local desc = DeserializeDescription(data)
            if not desc then error("Saved data is damaged.") end
            local rigType = (rig == "R15") and Enum.HumanoidRigType.R15 or Enum.HumanoidRigType.R6
            local model = CreateHumanoidModelFromDescriptionCompat(desc, rigType)
            SafeDestroy(desc)
            if not model then error("Model creation blocked.") end
            if token ~= previewToken or closed or not previewWorld.Parent then
                SafeDestroy(model)
                return
            end
            for _, obj in ipairs(model:GetDescendants()) do
                if obj:IsA("BaseScript") then SafeDestroy(obj) end
            end
            local hum = model:FindFirstChildOfClass("Humanoid")
            if hum then pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end) end
            pcall(function() model:PivotTo(CFrame.new()) end)
            model.Parent = previewWorld
            previewModel = model
            PreviewFrameModel(model)
            PreviewSetState("ready")
        end)
        if not ok and token == previewToken and not closed then
            warn("[AvatarChanger] preview: " .. tostring(err))
            previewRetryAction = nil
            PreviewSetState("error", "The 3D model could not be loaded. Check your connection and retry.")
        end
    end)
end

function HasPendingForPreview()
    return pendingUpdate ~= nil and previewEntry ~= nil and pendingUpdate.uid == previewEntry.userId
end

function RefreshPreviewControls()
    local hasEntry = previewEntry ~= nil
    local hasPending = HasPendingForPreview()
    local autoMode = Settings.AutoUpdateFavs and not hasPending
    previewBtnA.Visible = hasEntry and not autoMode
    previewBtnB.Visible = hasEntry
    if autoMode then
        previewBtnB.Position = UDim2.new(0, 12, 1, -40)
        previewBtnB.Size = UDim2.new(1, -24, 0, 30)
    else
        previewBtnB.Position = UDim2.new(0.5, 3, 1, -40)
        previewBtnB.Size = UDim2.new(0.5, -15, 0, 30)
    end
    previewCompareBtn.Visible = hasPending
    previewRotateBtn.Text = previewAutoRotate and "Rotate: ON" or "Rotate: OFF"

    if hasPending then
        previewBtnA.Text = "Cancel"
        previewBtnB.Text = "Save update"
        previewCompareBtn.Text = previewShowingNew and "Showing: New" or "Showing: Saved"
    else
        previewBtnA.Text = checkingUpdate and "Checking..." or "Check update"
        previewBtnB.Text = "Apply"
    end

    if not hasEntry then
        previewBadge.Visible = false
        previewSubtitle.Text = "Select a favourite to preview it"
        return
    end
    previewSubtitle.Text = tostring(previewEntry.name) .. "  ·  " .. tostring(previewEntry.userId)
    previewBadge.Visible = true
    if hasPending and previewShowingNew then
        previewBadge.Text = "New version"
        previewBadge.BackgroundColor3 = Theme.accent
        previewBadge.TextColor3 = Theme.onAccent
    else
        previewBadge.Text = "Saved version"
        previewBadge.BackgroundColor3 = Theme.surface2
        previewBadge.TextColor3 = Theme.text
    end
end
table.insert(Refreshers, RefreshPreviewControls)

function PreviewRefresh()
    RefreshPreviewControls()
    local entry = previewEntry
    if not entry then
        PreviewClearModel()
        PreviewSetState("idle", "Select a favourite to preview it")
        return
    end
    local showNew = HasPendingForPreview() and previewShowingNew
    local data = showNew and pendingUpdate.desc or entry.desc
    local rig = showNew and pendingUpdate.rig or entry.rig
    if not data then
        PreviewClearModel()
        PreviewSetState("loading", "Saving a snapshot of this skin...")
        return
    end
    PreviewRenderData(data, rig)
end

function PreviewSelect(entry)
    if pendingUpdate and (not entry or pendingUpdate.uid ~= entry.userId) then pendingUpdate = nil end
    previewEntry = entry
    previewShowingNew = HasPendingForPreview()
    PreviewRefresh()
    QueueFavRefresh()
end

function CheckForUpdate(entry)
    if not entry or checkingUpdate then return end
    if previewEntry ~= entry then PreviewSelect(entry) end
    checkingUpdate = true
    RefreshPreviewControls()
    PreviewClearModel()
    PreviewSetState("loading", "Checking for a newer version...")

    task.spawn(function()
        local desc = GetDescription(entry.userId, true)
        local rig = GetTargetAvatarRigType(entry.userId) or entry.rig
        checkingUpdate = false
        if closed then SafeDestroy(desc) return end
        if previewEntry ~= entry then
            SafeDestroy(desc)
            RefreshPreviewControls()
            return
        end
        if not desc then
            RefreshPreviewControls()
            PreviewSetState("error", "Could not load the current version. Check your connection and retry.")
            previewRetryAction = function() CheckForUpdate(entry) end
            return
        end
        local data = SerializeDescription(desc)
        SafeDestroy(desc)

        if entry.desc and DescriptionSignature(data) == DescriptionSignature(entry.desc) and rig == entry.rig then
            pendingUpdate = nil
            previewShowingNew = false
            Notify("Favourites", tostring(entry.name) .. " is already up to date.", 3, "uptodate-" .. tostring(entry.userId))
            PreviewRefresh()
            return
        end

        pendingUpdate = {uid = entry.userId, desc = data, rig = rig}
        previewShowingNew = true
        PreviewRefresh()
        QueueFavRefresh()
        Notify("Favourites", "New version found. Check the preview and press Save update.", 4, "update-" .. tostring(entry.userId))
    end)
end

function SaveUpdate()
    local entry = previewEntry
    if not HasPendingForPreview() then return end
    entry.desc = pendingUpdate.desc
    entry.rig = pendingUpdate.rig
    entry.savedAt = os.time()
    WriteFavourite(entry)
    pendingUpdate = nil
    previewShowingNew = false
    PreviewRefresh()
    QueueFavRefresh()
    task.spawn(function()
        ThumbnailCache[CacheKey(entry.userId)] = nil
        entry.thumb = GetThumbnail(entry.userId)
        QueueFavRefresh()
    end)
    Notify("Favourites", tostring(entry.name) .. " updated. Press Apply to wear the new version.", 4)
end

function CancelUpdate()
    pendingUpdate = nil
    previewShowingNew = false
    PreviewRefresh()
    QueueFavRefresh()
end

-- ================= AUTO-UPDATE FAVOURITES =================
AUTO_UPDATE_INTERVAL = 300 -- секунд между автопроверками (5 минут)
autoUpdateRunning = false

function AutoUpdateFavourites()
    if autoUpdateRunning or closed or not Settings.AutoUpdateFavs then return end
    autoUpdateRunning = true
    local updated = {}
    for _, entry in ipairs(SortedFavourites()) do
        if closed or not Settings.AutoUpdateFavs then break end
        if entry.desc and Favourites[tostring(entry.userId)] == entry then
            local desc = GetDescription(entry.userId, true)
            if desc then
                local rig = GetTargetAvatarRigType(entry.userId) or entry.rig
                local data = SerializeDescription(desc)
                SafeDestroy(desc)
                local stillSaved = Favourites[tostring(entry.userId)] == entry
                if stillSaved and (DescriptionSignature(data) ~= DescriptionSignature(entry.desc) or rig ~= entry.rig) then
                    entry.desc = data
                    entry.rig = rig
                    entry.savedAt = os.time()
                    WriteFavourite(entry)
                    ThumbnailCache[CacheKey(entry.userId)] = nil
                    local thumb = GetThumbnail(entry.userId)
                    if thumb ~= "" then entry.thumb = thumb end
                    table.insert(updated, tostring(entry.name))
                    if previewEntry == entry then PreviewRefresh() end
                end
            end
            task.wait(0.3)
        end
    end
    autoUpdateRunning = false
    if #updated > 0 and not closed then
        QueueFavRefresh()
        Notify("Favourites", "Auto-updated: " .. table.concat(updated, ", "), 4, "auto-update")
    end
end

function SetAutoUpdateFavs(v)
    Settings.AutoUpdateFavs = v
    SaveSettings()
    if v then
        pendingUpdate = nil
        previewShowingNew = false
        PreviewRefresh()
        task.spawn(AutoUpdateFavourites)
    end
    RefreshPreviewControls()
    QueueFavRefresh()
end
-- ============== END AUTO-UPDATE FAVOURITES ==============

Track(previewRetry.Activated:Connect(function()
    local action = previewRetryAction
    previewRetryAction = nil
    if action then action() else PreviewRefresh() end
end))
Track(previewResetBtn.Activated:Connect(function()
    if previewModel then
        PreviewFrameModel(previewModel)
    else
        previewYaw, previewPitch, previewDistance = 200, 8, 7
        previewCenter = Vector3.new(0, 2.5, 0)
        PreviewUpdateCamera()
    end
end))
Track(previewRotateBtn.Activated:Connect(function()
    previewAutoRotate = not previewAutoRotate
    RefreshPreviewControls()
end))
Track(previewCompareBtn.Activated:Connect(function()
    if not HasPendingForPreview() then return end
    previewShowingNew = not previewShowingNew
    PreviewRefresh()
end))
Track(previewBtnA.Activated:Connect(function()
    if HasPendingForPreview() then CancelUpdate() else CheckForUpdate(previewEntry) end
end))
Track(previewBtnB.Activated:Connect(function()
    if HasPendingForPreview() then SaveUpdate() else ApplyFavourite(previewEntry) end
end))

local function IsPointerInput(obj)
    return obj.UserInputType == Enum.UserInputType.MouseButton1
        or obj.UserInputType == Enum.UserInputType.MouseButton2
        or obj.UserInputType == Enum.UserInputType.Touch
end

Track(previewViewport.InputBegan:Connect(function(obj)
    if IsPointerInput(obj) then
        previewDragging = true
        previewLastPointer = Vector2.new(obj.Position.X, obj.Position.Y)
    end
end))
Track(previewViewport.InputChanged:Connect(function(obj)
    if obj.UserInputType == Enum.UserInputType.MouseWheel then
        previewDistance = math.clamp(previewDistance - obj.Position.Z * 1.1, PREVIEW_MIN_DISTANCE, PREVIEW_MAX_DISTANCE)
        PreviewUpdateCamera()
    end
end))
Track(UserInputService.InputChanged:Connect(function(obj)
    if not previewDragging or closed then return end
    if obj.UserInputType ~= Enum.UserInputType.MouseMovement and obj.UserInputType ~= Enum.UserInputType.Touch then return end
    local pointer = Vector2.new(obj.Position.X, obj.Position.Y)
    if previewLastPointer then
        local delta = pointer - previewLastPointer
        previewYaw = previewYaw - delta.X * 0.55
        previewPitch = math.clamp(previewPitch + delta.Y * 0.4, -70, 70)
        PreviewUpdateCamera()
    end
    previewLastPointer = pointer
end))
Track(UserInputService.InputEnded:Connect(function(obj)
    if IsPointerInput(obj) then
        previewDragging = false
        previewLastPointer = nil
    end
end))
Track(UserInputService.TouchPinch:Connect(function(_, _, velocity, state)
    if closed or not (main.Visible and favPage.Visible) then return end
    if state == Enum.UserInputState.Change then
        previewDistance = math.clamp(previewDistance - velocity * 0.5, PREVIEW_MIN_DISTANCE, PREVIEW_MAX_DISTANCE)
        PreviewUpdateCamera()
    end
end))
Track(RunService.RenderStepped:Connect(function(dt)
    if closed or not (main.Visible and favPage.Visible) then return end
    if previewSpinner.Visible then
        previewSpinner.Rotation = (previewSpinner.Rotation + dt * 220) % 360
    end
    if previewAutoRotate and previewModel and not previewDragging then
        previewYaw = (previewYaw + dt * 24) % 360
        PreviewUpdateCamera()
    end
end))
PreviewUpdateCamera()

function FormatSavedDate(ts)
    if not ts then return "Saving snapshot..." end
    local ok, s = pcall(os.date, "%d.%m.%Y %H:%M", ts)
    return ok and ("Saved " .. s) or "Saved"
end

function BuildFavCard(entry, order)
    local uid = tonumber(entry.userId)
    local selected = previewEntry ~= nil and tonumber(previewEntry.userId) == uid
    local card = make("Frame", {
        Size = UDim2.new(1, -8, 0, 62),
        BorderSizePixel = 0,
        LayoutOrder = order,
    }, favScroll)
    corner(card, 12)
    Bg(card, selected and "surface2" or "surface", 0.4)
    local st = newStroke(card, selected and 0.15 or 0.72)
    if selected then
        st.Color = Theme.accent
        st.Transparency = 0.15
    end

    local thumb = make("ImageLabel", {
        Position = UDim2.fromOffset(8, 8),
        Size = UDim2.fromOffset(46, 46),
        BorderSizePixel = 0,
        Image = entry.thumb or "",
        ScaleType = Enum.ScaleType.Crop,
    }, card)
    corner(thumb, 10)
    Bg(thumb, "input", 0.3)

    Label(card, {
        Position = UDim2.fromOffset(64, 7),
        Size = UDim2.new(1, -232, 0, 18),
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        Text = tostring(entry.name),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    Label(card, {
        Position = UDim2.fromOffset(64, 25),
        Size = UDim2.new(1, -232, 0, 14),
        TextSize = 10,
        Text = FormatSavedDate(entry.savedAt),
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, "dim")

    local stateText = ""
    if pendingUpdate and pendingUpdate.uid == entry.userId then
        stateText = "Update ready"
    elseif tonumber(activeSkinUserId) == uid then
        stateText = "★ Wearing"
    elseif selected then
        stateText = "Selected"
    end
    Label(card, {
        Position = UDim2.fromOffset(64, 41),
        Size = UDim2.new(1, -232, 0, 14),
        Font = Enum.Font.GothamSemibold,
        TextSize = 10,
        Text = stateText,
    }, stateText == "Update ready" and "accent" or "fav")

    local selectZone = make("TextButton", {
        Size = UDim2.new(1, -170, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, card)
    Track(selectZone.Activated:Connect(function() PreviewSelect(entry) end))

    local applyB, updateB
    if Settings.AutoUpdateFavs then
        applyB = Button(card, UDim2.new(1, -106, 0.5, -15), UDim2.fromOffset(60, 30), "Apply", "accent", 11)
    else
        applyB = Button(card, UDim2.new(1, -168, 0.5, -15), UDim2.fromOffset(56, 30), "Apply", "accent", 11)
        updateB = Button(card, UDim2.new(1, -106, 0.5, -15), UDim2.fromOffset(60, 30), "Update", "button", 11)
    end
    local removeB = Button(card, UDim2.new(1, -40, 0.5, -15), UDim2.fromOffset(30, 30), "×", "button", 16)
    Fg(removeB, "danger")

    Track(applyB.Activated:Connect(function() ApplyFavourite(entry) end))
    if updateB then
        Track(updateB.Activated:Connect(function() CheckForUpdate(entry) end))
    end
    Track(removeB.Activated:Connect(function()
        FavRemove(entry.userId)
        if previewEntry == entry then PreviewSelect(nil) end
        RefreshFavouritesUI()
        RefreshDashboard()
        Notify("Favourites", "Removed " .. tostring(entry.name) .. ".", 2)
    end))
end

function BuildQuickItem(entry, order)
    local b = make("TextButton", {
        Size = UDim2.fromOffset(60, 76),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = order,
    }, quickScroll)
    local img = make("ImageLabel", {
        Position = UDim2.fromOffset(4, 0),
        Size = UDim2.fromOffset(52, 52),
        BorderSizePixel = 0,
        Image = entry.thumb or "",
        ScaleType = Enum.ScaleType.Crop,
    }, b)
    corner(img, 12)
    Bg(img, "surface", 0.35)
    local st = newStroke(img, 0.6)
    if tonumber(activeSkinUserId) == tonumber(entry.userId) then
        st.Color = Theme.fav
        st.Transparency = 0
        st.Thickness = 2
    end
    Label(b, {
        Position = UDim2.fromOffset(0, 56),
        Size = UDim2.fromOffset(60, 16),
        TextSize = 10,
        Text = tostring(entry.name),
        TextXAlignment = Enum.TextXAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, "dim")
    Track(b.Activated:Connect(function() ApplyFavourite(entry) end))
end

function RefreshFavouritesUI()
    if closed then return end
    for _, child in ipairs(favScroll:GetChildren()) do
        if child:IsA("Frame") then SafeDestroy(child) end
    end
    for _, child in ipairs(quickScroll:GetChildren()) do
        if child:IsA("TextButton") then SafeDestroy(child) end
    end
    local list = SortedFavourites()
    for i, entry in ipairs(list) do
        BuildFavCard(entry, i)
        BuildQuickItem(entry, i)
    end
    favEmpty.Visible = #list == 0
    quickEmpty.Visible = #list == 0
    favCountLabel.Text = #list == 0 and "" or (tostring(#list) .. " saved skin" .. (#list == 1 and "" or "s")
        .. (Settings.AutoUpdateFavs and " · auto-update ON" or " · updates only when you press Update"))
    PruneThemeRegistry()
end

favRefreshQueued = false
function QueueFavRefresh()
    if favRefreshQueued then return end
    favRefreshQueued = true
    task.delay(0.1, function()
        favRefreshQueued = false
        if not closed then RefreshFavouritesUI() end
    end)
end
AddThemeHook(QueueFavRefresh)

settingsScroll = make("ScrollingFrame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(),
}, settingsPage)
make("UIListLayout", {Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder}, settingsScroll)

layoutCounter = 0
function NextOrder()
    layoutCounter = layoutCounter + 1
    return layoutCounter
end

function Section(title, hint)
    local s = make("Frame", {
        Size = UDim2.new(1, -8, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BorderSizePixel = 0,
        LayoutOrder = NextOrder(),
    }, settingsScroll)
    corner(s, 14)
    Bg(s, "surface", 0.4)
    newStroke(s, 0.72)
    make("UIPadding", {PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 14)}, s)
    make("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, s)
    Label(s, {Size = UDim2.new(1, 0, 0, 18), Font = Enum.Font.GothamBold, TextSize = 14, Text = title, LayoutOrder = NextOrder()})
    if hint then
        Label(s, {Size = UDim2.new(1, 0, 0, 14), TextSize = 11, Text = hint, LayoutOrder = NextOrder(), TextTruncate = Enum.TextTruncate.AtEnd}, "dim")
    end
    return s
end

function Row(section, height)
    return make("Frame", {Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1, LayoutOrder = NextOrder()}, section)
end

function GridRow(section, height, cells)
    local r = Row(section, height)
    make("UIGridLayout", {
        CellSize = UDim2.new(1 / cells, -6, 0, height),
        CellPadding = UDim2.fromOffset(8, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, r)
    return r
end

generalSection = Section("General", "Auto hide: the window starts hidden and hides after " .. AUTO_HIDE_DELAY .. " s without use.")
local function fullToggle(text, get, set)
    local r = Row(generalSection, 38)
    MakeToggle(r, nil, UDim2.fromScale(1, 1), text, get, set)
end
fullToggle("Auto hide", function() return Settings.AutoHide end, function(v)
    Settings.AutoHide = v
    lastActivity = os.clock()
    SaveSettings()
end)
fullToggle("Re-apply after respawn", function() return Settings.AutoReapply end, function(v)
    Settings.AutoReapply = v
    SaveSettings()
end)
fullToggle("Notifications", function() return Settings.Notifications end, function(v)
    Settings.Notifications = v
    SaveSettings()
end)
fullToggle("Auto-update favourites", function() return Settings.AutoUpdateFavs end, SetAutoUpdateFavs)
local keyRow = Row(generalSection, 34)
Label(keyRow, {Size = UDim2.new(1, -150, 1, 0), Font = Enum.Font.GothamSemibold, TextSize = 12, Text = "Open / close key"})
bindButton = Button(keyRow, UDim2.new(1, -140, 0, 0), UDim2.fromOffset(140, 34), "RightShift", "button")

appearanceSection = Section("Appearance", "Window transparency and colour theme.")
glassRow = GridRow(appearanceSection, 32, 3)
ChoiceGroup(glassRow, {{value = 1, text = "Solid"}, {value = 2, text = "Glass"}, {value = 3, text = "Clear"}},
    function() return Settings.Glass end,
    function(v)
        Settings.Glass = v
        ApplyTheme(Settings.Theme)
        SaveSettings()
    end)
themeRow = Row(appearanceSection, 72)
make("UIGridLayout", {CellSize = UDim2.new(1 / 3, -6, 0, 32), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder}, themeRow)
ChoiceGroup(themeRow, THEME_ORDER,
    function() return Settings.Theme end,
    function(v)
        ApplyTheme(v)
        SaveSettings()
    end)

autoSection = Section("Auto-load skin", "Username or UserId. Applied automatically when the script starts.")
local autoRow = Row(autoSection, 36)
autoSkinInput = InputBox(autoRow, UDim2.fromOffset(0, 0), UDim2.new(1, -96, 1, 0), "Username / UserId")
autoSkinInput.Text = Settings.AutoSkinQuery
autoSkinSave = Button(autoRow, UDim2.new(1, -86, 0, 0), UDim2.new(0, 86, 1, 0), "Save", "accent")
local autoToggles = GridRow(autoSection, 36, 3)
MakeToggle(autoToggles, nil, UDim2.new(), "Auto launch", function() return Settings.AutoSkinEnabled end, function(v)
    Settings.AutoSkinEnabled = v
    SaveAutoSkin()
end)
MakeToggle(autoToggles, nil, UDim2.new(), "Headless", function() return Settings.AutoSkinHeadless end, function(v)
    Settings.AutoSkinHeadless = v
    SaveAutoSkin()
end)
MakeToggle(autoToggles, nil, UDim2.new(), "Korblox", function() return Settings.AutoSkinKorblox end, function(v)
    Settings.AutoSkinKorblox = v
    SaveAutoSkin()
end)
autoSkinStatus = Label(autoSection, {Size = UDim2.new(1, 0, 0, 16), TextSize = 11, Text = "", LayoutOrder = NextOrder()}, "dim")

function RefreshAutoSkinStatus()
    if not FilesOk then
        autoSkinStatus.Text = "Executor file storage is unavailable — settings won't persist."
    elseif Settings.AutoSkinQuery == "" then
        autoSkinStatus.Text = "No startup skin saved."
    else
        autoSkinStatus.Text = "Saved: " .. Settings.AutoSkinQuery .. (Settings.AutoSkinEnabled and " · loads on launch" or " · auto launch is off")
    end
end

function SaveAutoSkin()
    Settings.AutoSkinQuery = trim(autoSkinInput.Text)
    SaveSettings()
    RefreshAutoSkinStatus()
end
RefreshAutoSkinStatus()

backgroundSection = Section("Window background", "Roblox asset id, direct image / GIF / video URL, or a local file path.")
local bgRow = Row(backgroundSection, 36)
bgInput = InputBox(bgRow, UDim2.fromOffset(0, 0), UDim2.new(1, -172, 1, 0), "Asset id / URL / file path")
bgApplyBtn = Button(bgRow, UDim2.new(1, -164, 0, 0), UDim2.new(0, 78, 1, 0), "Apply", "accent")
bgClearBtn = Button(bgRow, UDim2.new(1, -78, 0, 0), UDim2.new(0, 78, 1, 0), "Clear", "button")
bgModeRow = GridRow(backgroundSection, 30, 4)
ChoiceGroup(bgModeRow, BACKGROUND_MODES,
    function() return Settings.BackgroundMode end,
    function(v)
        ApplyBackgroundMode(v)
        SaveSettings()
    end)
bgStatus = Label(backgroundSection, {Size = UDim2.new(1, 0, 0, 16), TextSize = 11, Text = Settings.BackgroundURL ~= "" and "Saved background: loading..." or "No background set.", LayoutOrder = NextOrder(), TextTruncate = Enum.TextTruncate.AtEnd}, "dim")

scriptSection = Section("Script", "Removes the window, events and keybind. Your current look stays until respawn.")
local unloadRow = Row(scriptSection, 36)
unloadBtn = Button(unloadRow, UDim2.fromOffset(0, 0), UDim2.fromOffset(160, 36), "Unload script", "danger")

function SetStatus(title, message, kind)
    statusTitle.Text = tostring(title)
    statusText.Text = tostring(message or "")
    local color = Theme.success
    if kind == "error" then color = Theme.danger
    elseif kind == "warning" then color = Theme.warning
    elseif kind == "working" then color = Theme.accent end
    statusDot.BackgroundColor3 = color
    statusPillText.Text = (kind == "error" and "Error") or (kind == "working" and "Working") or (kind == "warning" and "Warning") or "Ready"
end

function SetBusy(v)
    busy = v
    applyBtn.Text = v and "Working..." or "Apply"
    applyBtn.TextTransparency = v and 0.35 or 0
    resetBtn.TextTransparency = v and 0.5 or 0
end

function RefreshDashboard()
    if closed then return end
    avatarImage.Image = selectedThumb or ""
    if selectedUserId then
        selectedLabel.Text = tostring(selectedName or selectedUserId) .. "  ·  " .. tostring(selectedUserId)
    else
        selectedLabel.Text = "No avatar selected"
    end
    activeLabel.Text = "Wearing: " .. (activeSkinName and tostring(activeSkinName) or "your avatar")
    if selectedUserId and FavHas(selectedUserId) then
        favToggleBtn.Text = "★  In Favourites (remove)"
        Fg(favToggleBtn, "fav")
    else
        favToggleBtn.Text = "★  Add to Favourites"
        Fg(favToggleBtn, "text")
    end
    RunRefreshers()
end

function SelectAvatar(uid, name)
    selectedUserId = uid
    selectedName = name
    selectedThumb = ThumbnailCache[CacheKey(uid)] or ""
    RefreshDashboard()
    if selectedThumb == "" then
        task.spawn(function()
            local thumb = GetThumbnail(uid)
            if selectedUserId == uid then
                selectedThumb = thumb
                RefreshDashboard()
            end
        end)
    end
end

opGeneration = 0

function IsOpCurrent(token)
    return token == opGeneration and not closed
end

function FinishOp()
    opGeneration = opGeneration + 1
    SetBusy(false)
end

function RunAvatarJob(title, text, timeout, job)
    if busy or closed then return false end
    opGeneration = opGeneration + 1
    local token = opGeneration
    SetBusy(true)
    SetStatus(title, text, "working")

    task.delay(timeout, function()
        if IsOpCurrent(token) and busy then
            SetStatus("Timeout", "The operation took too long. Try again.", "error")
            FinishOp()
        end
    end)

    task.spawn(function()
        local okRun, r1, r2 = pcall(job, token)
        if not IsOpCurrent(token) then return end
        local ok, msg
        if okRun then
            ok, msg = r1, r2
        else
            ok, msg = false, "Error: " .. tostring(r1)
        end
        if ok then
            SetStatus("Applied", msg or "Done.", "success")
            Notify("Avatar Changer", msg or "Done.", 2)
        elseif msg ~= "Cancelled." then
            SetStatus("Failed", msg or "Something went wrong.", "error")
            Notify("Avatar Changer", msg or "Something went wrong.", 3)
        end
        FinishOp()
        RefreshDashboard()
        QueueFavRefresh()
    end)
    return true
end

function Apply()
    local query = trim(input.Text)
    local assetId = ParseRobloxCatalogAssetId(query)
    if assetId then
        return RunAvatarJob("Applying", "Applying catalog item " .. tostring(assetId) .. "...", 30, function()
            return ApplyCatalogItem(assetId)
        end)
    end

    if query == "" then
        if not selectedUserId then
            SetStatus("Invalid", "Enter a username or UserId.", "error")
            return false
        end
        query = tostring(selectedUserId)
    end

    return RunAvatarJob("Applying", "Looking up " .. query .. "...", 30, function(token)
        local id, err = ResolveUserId(query)
        if not id then return false, err end
        local fav = Favourites[tostring(id)]
        local name = fav and fav.name or GetCachedName(id)
        if not IsOpCurrent(token) then return false, "Cancelled." end
        SelectAvatar(id, name)
        SetStatus("Applying", "Applying " .. tostring(name) .. "...", "working")

        local desc, rig
        if fav and fav.desc then
            desc, rig = DeserializeDescription(fav.desc), fav.rig
        else
            desc, rig = GetDescription(id), GetTargetAvatarRigType(id)
        end
        if not desc then return false, "Could not load the avatar description." end
        if not IsOpCurrent(token) then
            SafeDestroy(desc)
            return false, "Cancelled."
        end

        local ok, msg = ApplySkin(desc, id, name, rig)
        SafeDestroy(desc)
        if ok then
            msg = tostring(name) .. " applied" .. ((fav and fav.desc) and " (saved version)." or ".")
        end
        return ok, msg
    end)
end

function ApplyFavourite(entry)
    if not entry then return end
    if not entry.desc then
        Notify("Favourites", "This favourite is still being saved. Try again in a moment.", 3)
        return
    end
    input.Text = tostring(entry.userId)
    RunAvatarJob("Applying", "Applying " .. tostring(entry.name) .. "...", 30, function(token)
        SelectAvatar(entry.userId, entry.name)
        local desc = DeserializeDescription(entry.desc)
        if not desc then return false, "Saved skin data is damaged. Use Update to re-save it." end
        if not IsOpCurrent(token) then
            SafeDestroy(desc)
            return false, "Cancelled."
        end
        local ok, msg = ApplySkin(desc, entry.userId, entry.name, entry.rig)
        SafeDestroy(desc)
        if ok then msg = tostring(entry.name) .. " applied (saved version)." end
        return ok, msg
    end)
end

function Reset()
    RunAvatarJob("Resetting", "Loading your original avatar...", 15, function(token)
        local desc = GetDescription(LocalPlayer.UserId, true)
        if not desc then return false, "Could not load your original avatar." end
        if not IsOpCurrent(token) then
            SafeDestroy(desc)
            return false, "Cancelled."
        end
        local ok, msg = ApplySkinWithExtras(desc, nil)
        SafeDestroy(desc)
        if ok then
            activeSkinUserId, activeSkinName, activeSkinRigType = nil, nil, nil
            SafeDestroy(activeSkinDescription)
            activeSkinDescription = nil
            selectedUserId, selectedName, selectedThumb = nil, nil, ""
            AutoKorbloxForSkin = false
            ClearActiveHairTemplates()
            ActiveTargetBodyColors = {}
            CancelAppearanceEnforcement()
            msg = "Original avatar restored."
        end
        return ok, msg
    end)
end

function ToggleSelectedFavourite()
    local uid = selectedUserId
    if not uid then
        Notify("Favourites", "Apply or select an avatar first.", 2)
        return
    end
    if FavHas(uid) then
        local entry = Favourites[tostring(uid)]
        FavRemove(uid)
        if previewEntry == entry then PreviewSelect(nil) end
        RefreshDashboard()
        RefreshFavouritesUI()
        Notify("Favourites", "Removed.", 2)
        return
    end

    local name = selectedName or tostring(uid)
    local thumb = selectedThumb or ""
    task.spawn(function()
        local desc, rig
        if tonumber(activeSkinUserId) == uid and activeSkinDescription then
            desc, rig = activeSkinDescription:Clone(), activeSkinRigType
        else
            desc, rig = GetDescription(uid), GetTargetAvatarRigType(uid)
        end
        if not desc then
            Notify("Favourites", "Could not load this avatar.", 3)
            return
        end
        local entry = {userId = uid, name = name, thumb = thumb}
        FreezeFavourite(entry, desc, rig)
        SafeDestroy(desc)
        Favourites[tostring(uid)] = entry
        RefreshDashboard()
        RefreshFavouritesUI()
        Notify("Favourites", "Saved ★ This version stays until you press Update.", 3)
    end)
end

Track(applyBtn.Activated:Connect(Apply))
Track(resetBtn.Activated:Connect(Reset))
Track(input.FocusLost:Connect(function(enter) if enter then Apply() end end))
Track(favToggleBtn.Activated:Connect(ToggleSelectedFavourite))
Track(openFavBtn.Activated:Connect(function() SelectTab("Favourites") end))

Track(autoSkinSave.Activated:Connect(function()
    SaveAutoSkin()
    Notify("Auto-load skin", "Startup skin saved.", 2)
end))
Track(autoSkinInput.FocusLost:Connect(function(enter) if enter then SaveAutoSkin() end end))

function ApplyBackgroundFromInput()
    local src = trim(bgInput.Text)
    if src == "" then
        bgStatus.Text = "Enter an asset id, URL or file path."
        return
    end
    bgStatus.Text = "Loading..."
    task.spawn(function()
        local ok, msg = SetBackground(src)
        if ok then
            SaveSettings()
            bgInput.Text = ""
        end
        bgStatus.Text = tostring(msg)
    end)
end

Track(bgApplyBtn.Activated:Connect(ApplyBackgroundFromInput))
Track(bgInput.FocusLost:Connect(function(enter) if enter then ApplyBackgroundFromInput() end end))
Track(bgClearBtn.Activated:Connect(function()
    ClearBackground()
    bgStatus.Text = "Background cleared."
end))

function FullCleanup()
    if closed then return end
    closed = true
    CancelAppearanceEnforcement()
    pcall(function() ContextActionService:UnbindAction(GUI_TOGGLE_ACTION) end)
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    table.clear(connections)
    SafeDestroy(gui)
    SafeDestroy(GuiParent:FindFirstChild(NOTIFY_NAME))
    for _, env in ipairs({ENV, _G}) do
        if rawget(env, "R6AvatarChangerCleanup") == FullCleanup then env.R6AvatarChangerCleanup = nil end
    end
end
ENV.R6AvatarChangerCleanup = FullCleanup
_G.R6AvatarChangerCleanup = FullCleanup

Track(unloadBtn.Activated:Connect(FullCleanup))

GUI_TOGGLE_ACTION = "R6AvatarChangerToggle"
guiToggleKey = Enum.KeyCode.RightShift
pcall(function()
    local key = Enum.KeyCode[Settings.GuiKey]
    if key and key ~= Enum.KeyCode.Unknown then guiToggleKey = key end
end)
bindButton.Text = guiToggleKey.Name
waitingForKeybind = false
lastActivity = os.clock()
windowDragging = false
hideHintShown = false

function SetWindowVisible(visible)
    if closed then return end
    main.Visible = visible
    if visible then lastActivity = os.clock() end
    RefreshBackgroundVisibility()
    if mobileToggle then mobileToggle.Text = visible and "×" or "AC" end
end

function HideWindowWithHint(reason)
    SetWindowVisible(false)
    if mobileToggle then return end
    if reason == "auto" or not hideHintShown then
        hideHintShown = true
        Notify("Avatar Changer", "Hidden. Press " .. guiToggleKey.Name .. " to open.", 3, "hidden-hint")
    end
end

function BindGuiToggleKey()
    pcall(function()
        ContextActionService:UnbindAction(GUI_TOGGLE_ACTION)
        ContextActionService:BindActionAtPriority(GUI_TOGGLE_ACTION, function(_, state)
            if state == Enum.UserInputState.Begin and not waitingForKeybind then
                SetWindowVisible(not main.Visible)
                return Enum.ContextActionResult.Sink
            end
            return Enum.ContextActionResult.Pass
        end, false, 3000, guiToggleKey)
    end)
end

Track(bindButton.Activated:Connect(function()
    if waitingForKeybind then return end
    waitingForKeybind = true
    bindButton.Text = "Press a key..."
end))

Track(UserInputService.InputBegan:Connect(function(obj)
    if closed then return end
    if waitingForKeybind and obj.UserInputType == Enum.UserInputType.Keyboard and obj.KeyCode ~= Enum.KeyCode.Unknown then
        waitingForKeybind = false
        if obj.KeyCode ~= Enum.KeyCode.Escape then
            guiToggleKey = obj.KeyCode
            Settings.GuiKey = guiToggleKey.Name
            SaveSettings()
            BindGuiToggleKey()
        end
        bindButton.Text = guiToggleKey.Name
        return
    end
    if obj.UserInputType == Enum.UserInputType.Touch and main.Visible then
        local inset = GuiService:GetGuiInset()
        local p = Vector2.new(obj.Position.X, obj.Position.Y) + inset
        if IsPointInWindow(p) then lastActivity = os.clock() end
    end
end))

function IsPointInWindow(p)
    local pos, size = main.AbsolutePosition, main.AbsoluteSize
    return p.X >= pos.X and p.X <= pos.X + size.X and p.Y >= pos.Y and p.Y <= pos.Y + size.Y
end

function IsWindowInUse()
    if busy or waitingForKeybind or windowDragging or previewDragging then return true end
    local focused = false
    pcall(function() focused = UserInputService:GetFocusedTextBox() ~= nil end)
    if focused then return true end
    if UserInputService.MouseEnabled then
        local ok, mouse = pcall(function() return UserInputService:GetMouseLocation() end)
        if ok and mouse and IsPointInWindow(mouse) then return true end
    end
    return false
end

task.spawn(function()
    while not closed do
        task.wait(0.5)
        if main.Visible then
            if not Settings.AutoHide or IsWindowInUse() then
                lastActivity = os.clock()
            elseif os.clock() - lastActivity >= AUTO_HIDE_DELAY then
                HideWindowWithHint("auto")
            end
        end
    end
end)

function GetViewport()
    local camera = workspace.CurrentCamera
    return camera and camera.ViewportSize or Vector2.new(1920, 1080)
end

function SetWindowAbsolutePosition(pos)
    local scale = mainScale.Scale
    local size = Vector2.new(WIN_W * scale, WIN_H * scale)
    local viewport = GetViewport()
    local x = math.clamp(pos.X, 8, math.max(8, viewport.X - size.X - 8))
    local y = math.clamp(pos.Y, 8, math.max(8, viewport.Y - size.Y - 8))
    main.Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
end

function CenterWindow()
    local scale = mainScale.Scale
    local viewport = GetViewport()
    SetWindowAbsolutePosition(Vector2.new((viewport.X - WIN_W * scale) / 2, (viewport.Y - WIN_H * scale) / 2))
end

function SaveWindowPosition()
    Settings.UiX = math.floor(main.AbsolutePosition.X + 0.5)
    Settings.UiY = math.floor(main.AbsolutePosition.Y + 0.5)
    SaveSettings()
end

function RestoreWindowPosition()
    local viewport = GetViewport()
    if Settings.UiX >= 0 and Settings.UiY >= 0 and Settings.UiX < viewport.X - 40 and Settings.UiY < viewport.Y - 40 then
        SetWindowAbsolutePosition(Vector2.new(Settings.UiX, Settings.UiY))
    else
        CenterWindow()
    end
end

dragStart, dragStartPos, dragInput = nil, nil, nil
Track(header.InputBegan:Connect(function(obj)
    if obj.UserInputType ~= Enum.UserInputType.MouseButton1 and obj.UserInputType ~= Enum.UserInputType.Touch then return end
    windowDragging = true
    dragStart = Vector2.new(obj.Position.X, obj.Position.Y)
    dragStartPos = main.AbsolutePosition
    dragInput = obj.UserInputType == Enum.UserInputType.Touch and obj or nil
end))
Track(UserInputService.InputChanged:Connect(function(obj)
    if not windowDragging or closed then return end
    local valid = dragInput and obj == dragInput or (not dragInput and obj.UserInputType == Enum.UserInputType.MouseMovement)
    if not valid then return end
    local delta = Vector2.new(obj.Position.X, obj.Position.Y) - dragStart
    SetWindowAbsolutePosition(dragStartPos + delta)
end))
Track(UserInputService.InputEnded:Connect(function(obj)
    if not windowDragging then return end
    if obj.UserInputType ~= Enum.UserInputType.MouseButton1 and obj.UserInputType ~= Enum.UserInputType.Touch then return end
    windowDragging = false
    dragInput = nil
    SaveWindowPosition()
end))

Track(closeBtn.Activated:Connect(function() HideWindowWithHint("close") end))

if workspace.CurrentCamera then
    Track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        UpdateWindowScale()
        task.defer(function() SetWindowAbsolutePosition(main.AbsolutePosition) end)
    end))
end

-- ================= MOBILE BUTTON =================
function IsMobileDevice()
    local ok, platform = pcall(function() return UserInputService:GetPlatform() end)
    if ok and (platform == Enum.Platform.IOS or platform == Enum.Platform.Android) then
        return true
    end
    return UserInputService.TouchEnabled
        and not UserInputService.KeyboardEnabled
        and not UserInputService.MouseEnabled
end

mobileToggle = nil
if IsMobileDevice() then
    local BTN_SIZE = 52
    mobileToggle = make("TextButton", {
        Name = "MobileToggle",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(BTN_SIZE, BTN_SIZE),
        Text = "AC",
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        ZIndex = 20,
    }, gui)
    corner(mobileToggle, BTN_SIZE / 2)
    Bg(mobileToggle, "surface", 0.2)
    Fg(mobileToggle, "text")
    local mobileStroke = newStroke(mobileToggle, 0.25)
    mobileStroke.Thickness = 2
    Paint(mobileStroke, "Color", "accent")

    local function PlaceMobileToggle(pos)
        local vp = GetViewport()
        local half = BTN_SIZE / 2 + 6
        local x = math.clamp(pos.X, half, math.max(half, vp.X - half))
        local y = math.clamp(pos.Y, half, math.max(half, vp.Y - half))
        mobileToggle.Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
    end

    if Settings.MobileX >= 0 and Settings.MobileY >= 0 then
        PlaceMobileToggle(Vector2.new(Settings.MobileX, Settings.MobileY))
    else
        PlaceMobileToggle(Vector2.new(GetViewport().X - 44, 110))
    end

    local mDragging, mMoved = false, false
    local mStartPoint, mStartPos, mInput = nil, nil, nil

    Track(mobileToggle.InputBegan:Connect(function(obj)
        if obj.UserInputType ~= Enum.UserInputType.Touch and obj.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        mDragging, mMoved = true, false
        mInput = obj
        mStartPoint = Vector2.new(obj.Position.X, obj.Position.Y)
        mStartPos = Vector2.new(mobileToggle.Position.X.Offset, mobileToggle.Position.Y.Offset)
    end))

    Track(UserInputService.InputChanged:Connect(function(obj)
        if not mDragging or closed then return end
        if obj ~= mInput and obj.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local delta = Vector2.new(obj.Position.X, obj.Position.Y) - mStartPoint
        if not mMoved and delta.Magnitude > 8 then mMoved = true end
        if mMoved then PlaceMobileToggle(mStartPos + delta) end
    end))

    Track(UserInputService.InputEnded:Connect(function(obj)
        if not mDragging then return end
        if obj ~= mInput and obj.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        mDragging = false
        mInput = nil
        if mMoved then
            Settings.MobileX = mobileToggle.Position.X.Offset
            Settings.MobileY = mobileToggle.Position.Y.Offset
            SaveSettings()
        else
            SetWindowVisible(not main.Visible)
        end
    end))

    if workspace.CurrentCamera then
        Track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            PlaceMobileToggle(Vector2.new(mobileToggle.Position.X.Offset, mobileToggle.Position.Y.Offset))
        end))
    end
end
-- ============== END MOBILE BUTTON ==============

function WatchCharacterAppearance(character)
    if not character then return end
    Track(character.ChildAdded:Connect(function(child)
        if closed or busy or character ~= LocalPlayer.Character or not activeSkinUserId then return end
        if child:IsA("BodyColors") or child:IsA("Accessory") or child:IsA("Hat") then
            local eventToken = AppearanceToken
            task.defer(function()
                if closed or eventToken ~= AppearanceToken then return end
                if character ~= LocalPlayer.Character or not character.Parent or not activeSkinDescription then return end
                ApplyTargetBodyColors(character, activeSkinDescription)
                RestoreTargetHair(character)
            end)
        end
    end))
end

Track(LocalPlayer.CharacterAdded:Connect(function(character)
    if closed then return end
    task.defer(CaptureCharacterAnimationBaseline, character)
    WatchCharacterAppearance(character)
    task.spawn(function()
        local humanoid = character:WaitForChild("Humanoid", 8)
        if not humanoid then return end
        task.wait(0.4)
        if closed or busy or not Settings.AutoReapply or not activeSkinDescription then return end
        if LocalPlayer.Character ~= character then return end

        local desc = activeSkinDescription:Clone()
        local ok = ApplyAvatar(desc)
        SafeDestroy(desc)
        if ok and LocalPlayer.Character == character then
            task.defer(function()
                if not character.Parent then return end
                if IsR15(humanoid) then RepairR15Accessories(character) end
                ApplyExtras()
                RefreshDashboard()
                SetStatus("Re-applied", "Skin restored after respawn.", "success")
            end)
        end
    end)
end))
pcall(WatchCharacterAppearance, LocalPlayer.Character)
pcall(CaptureCharacterAnimationBaseline, LocalPlayer.Character)

ApplyTheme(Settings.Theme)
SelectTab("Dashboard")
ApplyBackgroundMode(Settings.BackgroundMode)
RestoreWindowPosition()
BindGuiToggleKey()
RefreshDashboard()
PreviewRefresh()

if Settings.AutoHide then
    SetWindowVisible(false)
    if mobileToggle then
        Notify("Avatar Changer", "Loaded. Tap AC to open.", 4, "startup-hidden")
    else
        Notify("Avatar Changer", "Loaded. Press " .. guiToggleKey.Name .. " to open.", 4, "startup-hidden")
    end
else
    SetWindowVisible(true)
end

do
    local left = math.max(0, KeyExpiresAt - os.time())
    Notify("Key", string.format("Key valid for %dh %02dm", math.floor(left / 3600), math.floor((left % 3600) / 60)), 4, "key-left")
end

if Settings.BackgroundURL ~= "" then
    task.spawn(function()
        local ok, msg = SetBackground(Settings.BackgroundURL)
        bgStatus.Text = ok and "Saved background restored." or ("Saved background failed: " .. tostring(msg))
    end)
end

task.spawn(function()
    LoadFavourites()
    RefreshFavouritesUI()
    RefreshDashboard()
    for _, entry in pairs(Favourites) do
        task.spawn(function()
            if not entry.desc then
                local desc = GetDescription(entry.userId, true)
                if desc and not closed then
                    FreezeFavourite(entry, desc, GetTargetAvatarRigType(entry.userId))
                    SafeDestroy(desc)
                    if previewEntry == entry then PreviewRefresh() end
                end
            end
            local thumb = GetThumbnail(entry.userId)
            if thumb ~= "" then entry.thumb = thumb end
            QueueFavRefresh()
        end)
    end
end)

task.spawn(function()
    task.wait(8)
    while not closed do
        if Settings.AutoUpdateFavs then pcall(AutoUpdateFavourites) end
        local waited = 0
        while waited < AUTO_UPDATE_INTERVAL and not closed do
            task.wait(1)
            waited = waited + 1
        end
    end
end)

if Settings.AutoSkinEnabled and Settings.AutoSkinQuery ~= "" then
    task.spawn(function()
        local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
        if not character:WaitForChild("Humanoid", 15) then
            SetStatus("Auto-load failed", "Character was not ready. Press Apply to retry.", "error")
            Notify("Auto-load skin", "Character was not ready.", 3)
            return
        end
        task.wait(0.5)
        local deadline = os.clock() + 10
        while busy and os.clock() < deadline and not closed do task.wait(0.25) end
        if closed then return end
        if busy then
            SetStatus("Auto-load skipped", "Another avatar operation is still running.", "warning")
            return
        end
        FakeHeadlessEnabled = Settings.AutoSkinHeadless
        FakeKorbloxEnabled = Settings.AutoSkinKorblox
        input.Text = Settings.AutoSkinQuery
        RefreshDashboard()
        Apply()
    end)
end
