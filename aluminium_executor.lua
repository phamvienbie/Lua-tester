--[[
    Roblox Aluminium Executor  v3.1  (Mobile UI)
    - Full English UI with in-app language switch (English / Tiếng Việt) in Settings
    - Brand-new compact loading screen (same size as the main window)
    - SVG icons (drawn from SVG path data, no assets needed)
    - Animations: window open/close, tab transitions, ripple, hover, toast, dialog
    Tabs: Home | Editor (multiple script tabs, + button) | Console (live Roblox log) | Search (ScriptBlox) | Settings
]]

-- ======================================================================
-- CẤU HÌNH
-- ======================================================================
local Config = {
    Name        = "Roblox Aluminium Executor",
    Version     = "v3.1",
    KeyExpireAt = os.time() + 7 * 24 * 3600, -- unix time, nil = vĩnh viễn
    KeyTotal    = 7 * 24 * 3600,
    ToggleKey   = Enum.KeyCode.RightShift,
    Accent      = Color3.fromRGB(255, 255, 255),
    Api         = "https://scriptblox.com/api/script/",
    -- các mục dưới đây được lưu vào file
    GlowSpeed    = 4,
    Transparency = 0,
    UIScale      = 1,
    FontSize     = 14,
    Highlight    = true,
    LineNumbers  = true,
    AutoSave     = true,
    Language     = "en",
    Toasts       = true,
}

-- ======================================================================
-- SERVICES
-- ======================================================================
local Players            = game:GetService("Players")
local UIS                = game:GetService("UserInputService")
local RunService         = game:GetService("RunService")
local TweenService       = game:GetService("TweenService")
local HttpService        = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Stats              = game:GetService("Stats")
local TeleportService    = game:GetService("TeleportService")
local TextService        = game:GetService("TextService")
local Debris             = game:GetService("Debris")

local LP = Players.LocalPlayer
local joinTime = os.time()

-- ======================================================================
-- LƯU TRỮ (file)
-- ======================================================================
local FOLDER = "AluminiumExecutor"
local canFS = (writefile and readfile and isfile and makefolder and isfolder) and true or false
if canFS then pcall(function() if not isfolder(FOLDER) then makefolder(FOLDER) end end) end

local function readJson(name)
    if not canFS then return nil end
    local ok, res = pcall(function()
        local p = FOLDER .. "/" .. name
        if isfile(p) then return HttpService:JSONDecode(readfile(p)) end
    end)
    return ok and res or nil
end
local function writeJson(name, data)
    if canFS then pcall(writefile, FOLDER .. "/" .. name, HttpService:JSONEncode(data)) end
end

local SAVE_KEYS = { "GlowSpeed", "Transparency", "UIScale", "FontSize", "Highlight", "LineNumbers", "AutoSave", "Language", "Toasts" }
do
    local s = readJson("settings.json")
    if s then
        for _, k in ipairs(SAVE_KEYS) do
            if s[k] ~= nil then Config[k] = s[k] end
        end
        if type(s.Accent) == "table" then Config.Accent = Color3.new(s.Accent[1], s.Accent[2], s.Accent[3]) end
        if type(s.ToggleKey) == "string" then pcall(function() Config.ToggleKey = Enum.KeyCode[s.ToggleKey] end) end
    end
end
local settingsToken = 0
local function saveSettings()
    settingsToken = settingsToken + 1
    local t = settingsToken
    task.delay(0.6, function()
        if t ~= settingsToken then return end
        local d = {}
        for _, k in ipairs(SAVE_KEYS) do d[k] = Config[k] end
        d.Accent = { Config.Accent.R, Config.Accent.G, Config.Accent.B }
        d.ToggleKey = Config.ToggleKey.Name
        writeJson("settings.json", d)
    end)
end

-- ======================================================================
-- LANGUAGE (i18n): keys -> text, switchable at runtime in Settings
-- ======================================================================
local STR = {
    en = {
        ["ld.init"] = "Initializing interface", ["ld.home"] = "Loading home", ["ld.editor"] = "Preparing editor",
        ["ld.search"] = "Connecting script library", ["ld.settings"] = "Applying settings", ["ld.done"] = "Finishing up", ["ld.ready"] = "Ready",
        ["tab.home"] = "Home", ["tab.editor"] = "Editor", ["tab.console"] = "Console", ["tab.search"] = "Search", ["tab.settings"] = "Settings",
        ["home.keyleft"] = "KEY REMAINING", ["home.keyok"] = "Key valid", ["home.keyexp"] = "Key expired", ["home.expired"] = "Expired",
        ["home.expires"] = "Expires: %s", ["home.lifetime"] = "Lifetime", ["home.unlimited"] = "Unlimited",
        ["home.editor"] = "Editor", ["home.find"] = "Find scripts", ["home.rejoin"] = "Rejoin", ["home.playing"] = "NOW PLAYING",
        ["stat.join"] = "Joined at", ["stat.played"] = "Playtime", ["stat.players"] = "Players", ["stat.age"] = "Account age",
        ["unknown"] = "Unknown", ["days"] = "%d days",
        ["ed.placeholder"] = "-- Write or paste your script here...", ["ed.status"] = "%s  •  %d lines  •  %d chars", ["ed.autosave"] = "  •  auto-save",
        ["tool.execute"] = "Execute", ["tool.clear"] = "Clear", ["tool.copy"] = "Copy", ["tool.paste"] = "Paste", ["tool.rename"] = "Rename", ["tool.save"] = "Save file",
        ["ed.newtab"] = "New script tab created", ["ed.cleared"] = "Content cleared", ["ed.copied"] = "Copied to clipboard",
        ["ed.noclip"] = "Clipboard is not supported by this executor", ["ed.pasted"] = "Pasted from clipboard", ["ed.nogetclip"] = "getclipboard is not supported",
        ["ed.nowrite"] = "writefile is not supported by this executor", ["ed.saved"] = "Saved: %s", ["ed.ran"] = "Script executed",
        ["dlg.closetab"] = "Close script tab", ["dlg.closetabmsg"] = 'Delete "%s"? Its content will be lost.', ["dlg.delete"] = "Delete",
        ["dlg.rename"] = "Rename script tab", ["dlg.name"] = "Script name...", ["ok"] = "OK", ["cancel"] = "Cancel",
        ["err.noloadstring"] = "This executor does not support loadstring", ["err.syntax"] = "Syntax error: %s", ["err.runtime"] = "Error: %s",
        ["se.placeholder"] = "Search scripts (game name, hack...)", ["se.btn"] = "Search",
        ["chip.latest"] = "Latest", ["chip.trending"] = "Trending", ["chip.free"] = "Free", ["chip.verified"] = "Verified",
        ["chip.top"] = "Most viewed", ["chip.nokey"] = "No key", ["chip.universal"] = "Universal", ["se.empty"] = "No scripts match your filters", ["se.head.top"] = "Most viewed",
        ["se.loading"] = "Loading from ScriptBlox...", ["se.results"] = 'Results for "%s"', ["se.head.trending"] = "Trending", ["se.head.latest"] = "Latest",
        ["se.info"] = "%s  •  page %d  •  %d scripts", ["se.fail"] = "Could not load data from the API", ["se.views"] = "%s views",
        ["se.untitled"] = "Untitled", ["se.more"] = "Load more scripts", ["se.running"] = "Running: %s", ["se.opened"] = "Opened in a new script tab", ["se.copied"] = "Script copied",
        ["sec.general"] = "GENERAL", ["sec.appearance"] = "APPEARANCE", ["sec.editor"] = "EDITOR", ["sec.controls"] = "CONTROLS", ["sec.system"] = "SYSTEM",
        ["set.language"] = "Language", ["set.languagedesc"] = "Interface language", ["lang.changed"] = "Language changed",
        ["set.glowcolor"] = "Border glow color", ["set.glowchanged"] = "Glow color changed", ["set.glowspeed"] = "Glow speed",
        ["set.opacity"] = "UI transparency", ["set.scale"] = "UI size", ["set.fontsize"] = "Editor font size",
        ["set.highlight"] = "Syntax highlighting", ["set.highlightdesc"] = "Lua highlighting (turn off if laggy)",
        ["set.linenums"] = "Show line numbers", ["set.linenumsdesc"] = "Line number column on the left",
        ["set.autosave"] = "Auto-save scripts", ["set.autosavedesc"] = "Save script tabs to a file",
        ["set.togglekey"] = "Toggle UI key", ["set.newkey"] = "New key: %s", ["set.badkey"] = "Invalid key name",
        ["btn.rejoin"] = "Rejoin", ["btn.jobid"] = "JobId", ["btn.unload"] = "Unload UI", ["set.jobidcopied"] = "JobId copied",
        ["dlg.unload"] = "Unload UI", ["dlg.unloadmsg"] = "Completely close %s?", ["dlg.close"] = "Close %s",
        ["dlg.closemsg"] = "Close the UI completely? (scripts are auto-saved)", ["btn.close"] = "Close",
        ["home.myscripts"] = "MY SCRIPTS", ["home.more"] = "+%d more in Editor", ["stat.uptime"] = "Server uptime", ["stat.memory"] = "Memory", ["stat.scripts"] = "Saved scripts",
        ["set.notif"] = "Notifications", ["set.notifdesc"] = "Show popup messages (errors always show)", ["btn.clearcache"] = "Clear image cache", ["set.cachecleared"] = "Cache cleared (%d files)", ["set.nocache"] = "Not supported by this executor",
        ["nt.ok"] = "Success", ["nt.err"] = "Error", ["nt.info"] = "Notice", ["nt.warn"] = "Warning", ["nt.exec"] = "Script executed", ["nt.execfail"] = "Execution failed", ["nt.saved"] = "Saved", ["nt.copied"] = "Copied",
        ["con.title"] = "Console", ["con.f.all"] = "All", ["con.f.out"] = "Output", ["con.f.warn"] = "Warn", ["con.f.err"] = "Error",
        ["con.placeholder"] = "Run Lua... e.g. print(1+1)", ["con.empty"] = "No output yet. Roblox logs and script output show up here live.",
        ["con.running"] = "> Running: %s", ["con.script"] = "script", ["con.done"] = "> Finished", ["con.copied"] = "Console log copied",
        ["tool.console"] = "Console", ["ed.pos"] = "Ln %d, Col %d",
        ["con.search"] = "Filter logs...", ["con.pause"] = "Pause", ["con.resume"] = "Resume", ["con.linecopied"] = "Line copied", ["se.fetching"] = "Fetching script...", ["se.noscript"] = "This script has no source available", ["con.bg"] = "> Running in background",
        ["set.footer"] = "%s %s  •  Data: %s", ["set.nofs"] = "no file storage", ["welcome"] = "Welcome, %s!",
    },
    vi = {
        ["ld.init"] = "Đang khởi tạo giao diện", ["ld.home"] = "Đang tải trang chủ", ["ld.editor"] = "Đang chuẩn bị trình soạn thảo",
        ["ld.search"] = "Đang kết nối thư viện script", ["ld.settings"] = "Đang áp dụng cài đặt", ["ld.done"] = "Hoàn tất", ["ld.ready"] = "Sẵn sàng",
        ["tab.home"] = "Home", ["tab.editor"] = "Editor", ["tab.console"] = "Console", ["tab.search"] = "Tìm kiếm", ["tab.settings"] = "Cài đặt",
        ["home.keyleft"] = "KEY CÒN LẠI", ["home.keyok"] = "Key hợp lệ", ["home.keyexp"] = "Key hết hạn", ["home.expired"] = "Đã hết hạn",
        ["home.expires"] = "Hết hạn: %s", ["home.lifetime"] = "Vĩnh viễn", ["home.unlimited"] = "Không giới hạn",
        ["home.editor"] = "Editor", ["home.find"] = "Tìm script", ["home.rejoin"] = "Rejoin", ["home.playing"] = "ĐANG CHƠI",
        ["stat.join"] = "Thời gian join", ["stat.played"] = "Đã chơi", ["stat.players"] = "Người chơi", ["stat.age"] = "Tuổi tài khoản",
        ["unknown"] = "Không rõ", ["days"] = "%d ngày",
        ["ed.placeholder"] = "-- Viết hoặc dán script vào đây...", ["ed.status"] = "%s  •  %d dòng  •  %d ký tự", ["ed.autosave"] = "  •  tự động lưu",
        ["tool.execute"] = "Chạy", ["tool.clear"] = "Xóa", ["tool.copy"] = "Copy", ["tool.paste"] = "Dán", ["tool.rename"] = "Đổi tên", ["tool.save"] = "Lưu file",
        ["ed.newtab"] = "Đã tạo mục script mới", ["ed.cleared"] = "Đã xóa nội dung", ["ed.copied"] = "Đã copy vào Clipboard",
        ["ed.noclip"] = "Executor không hỗ trợ clipboard", ["ed.pasted"] = "Đã dán từ Clipboard", ["ed.nogetclip"] = "Không hỗ trợ getclipboard",
        ["ed.nowrite"] = "Executor không hỗ trợ writefile", ["ed.saved"] = "Đã lưu: %s", ["ed.ran"] = "Đã chạy script",
        ["dlg.closetab"] = "Đóng mục script", ["dlg.closetabmsg"] = 'Xóa "%s"? Nội dung sẽ mất.', ["dlg.delete"] = "Xóa",
        ["dlg.rename"] = "Đổi tên mục script", ["dlg.name"] = "Tên script...", ["ok"] = "OK", ["cancel"] = "Hủy",
        ["err.noloadstring"] = "Executor không hỗ trợ loadstring", ["err.syntax"] = "Lỗi cú pháp: %s", ["err.runtime"] = "Lỗi: %s",
        ["se.placeholder"] = "Tìm script (tên game, hack...)", ["se.btn"] = "Tìm",
        ["chip.latest"] = "Mới nhất", ["chip.trending"] = "Trending", ["chip.free"] = "Free", ["chip.verified"] = "Verified",
        ["chip.top"] = "Xem nhiều", ["chip.nokey"] = "Không key", ["chip.universal"] = "Universal", ["se.empty"] = "Không có script phù hợp bộ lọc", ["se.head.top"] = "Xem nhiều nhất",
        ["se.loading"] = "Đang tải từ ScriptBlox...", ["se.results"] = 'Kết quả "%s"', ["se.head.trending"] = "Trending", ["se.head.latest"] = "Mới nhất",
        ["se.info"] = "%s  •  trang %d  •  %d script", ["se.fail"] = "Không tải được dữ liệu từ API", ["se.views"] = "%s lượt xem",
        ["se.untitled"] = "Không tên", ["se.more"] = "Tải thêm script", ["se.running"] = "Đã chạy: %s", ["se.opened"] = "Đã mở trong mục script mới", ["se.copied"] = "Đã copy script",
        ["sec.general"] = "CHUNG", ["sec.appearance"] = "GIAO DIỆN", ["sec.editor"] = "EDITOR", ["sec.controls"] = "ĐIỀU KHIỂN", ["sec.system"] = "HỆ THỐNG",
        ["set.language"] = "Ngôn ngữ", ["set.languagedesc"] = "Ngôn ngữ giao diện", ["lang.changed"] = "Đã đổi ngôn ngữ",
        ["set.glowcolor"] = "Màu ánh sáng viền", ["set.glowchanged"] = "Đã đổi màu ánh sáng", ["set.glowspeed"] = "Tốc độ ánh sáng chạy",
        ["set.opacity"] = "Độ trong suốt UI", ["set.scale"] = "Kích thước UI", ["set.fontsize"] = "Cỡ chữ Editor",
        ["set.highlight"] = "Tô màu cú pháp", ["set.highlightdesc"] = "Highlight Lua (tắt nếu bị lag)",
        ["set.linenums"] = "Hiện số dòng", ["set.linenumsdesc"] = "Cột số dòng bên trái",
        ["set.autosave"] = "Tự động lưu script", ["set.autosavedesc"] = "Lưu các mục script vào file",
        ["set.togglekey"] = "Phím bật/tắt UI", ["set.newkey"] = "Phím mới: %s", ["set.badkey"] = "Tên phím không hợp lệ",
        ["btn.rejoin"] = "Rejoin", ["btn.jobid"] = "JobId", ["btn.unload"] = "Hủy UI", ["set.jobidcopied"] = "Đã copy JobId",
        ["dlg.unload"] = "Hủy UI", ["dlg.unloadmsg"] = "Đóng hoàn toàn %s?", ["dlg.close"] = "Đóng %s",
        ["dlg.closemsg"] = "Đóng UI hoàn toàn? (script đã được tự động lưu)", ["btn.close"] = "Đóng",
        ["home.myscripts"] = "SCRIPT CỦA TÔI", ["home.more"] = "+%d mục khác trong Editor", ["stat.uptime"] = "Server đã chạy", ["stat.memory"] = "Bộ nhớ", ["stat.scripts"] = "Script đã lưu",
        ["set.notif"] = "Thông báo", ["set.notifdesc"] = "Hiện thông báo nhỏ (lỗi luôn hiện)", ["btn.clearcache"] = "Xóa cache ảnh", ["set.cachecleared"] = "Đã xóa cache (%d file)", ["set.nocache"] = "Executor không hỗ trợ",
        ["nt.ok"] = "Thành công", ["nt.err"] = "Lỗi", ["nt.info"] = "Thông báo", ["nt.warn"] = "Cảnh báo", ["nt.exec"] = "Đã chạy script", ["nt.execfail"] = "Chạy script thất bại", ["nt.saved"] = "Đã lưu", ["nt.copied"] = "Đã copy",
        ["con.title"] = "Console", ["con.f.all"] = "Tất cả", ["con.f.out"] = "Output", ["con.f.warn"] = "Warn", ["con.f.err"] = "Lỗi",
        ["con.placeholder"] = "Chạy Lua... vd: print(1+1)", ["con.empty"] = "Chưa có output. Log Roblox và kết quả script sẽ hiện ở đây theo thời gian thực.",
        ["con.running"] = "> Đang chạy: %s", ["con.script"] = "script", ["con.done"] = "> Hoàn tất", ["con.copied"] = "Đã copy log console",
        ["tool.console"] = "Console", ["ed.pos"] = "Dòng %d, Cột %d",
        ["con.search"] = "Lọc log...", ["con.pause"] = "Tạm dừng", ["con.resume"] = "Tiếp tục", ["con.linecopied"] = "Đã copy dòng log", ["se.fetching"] = "Đang tải mã script...", ["se.noscript"] = "Script này không có mã nguồn", ["con.bg"] = "> Đang chạy nền",
        ["set.footer"] = "%s %s  •  Dữ liệu: %s", ["set.nofs"] = "không lưu file", ["welcome"] = "Chào %s!",
    },
}
if not STR[Config.Language] then Config.Language = "en" end
local function T(key, ...)
    local s = (STR[Config.Language] and STR[Config.Language][key]) or STR.en[key] or key
    if select("#", ...) > 0 then return string.format(s, ...) end
    return s
end
-- refresh registry: reg(fn, obj) runs fn now and again on every language change
local i18n = {}
local uiK = {} -- uiK.rs = root UIScale (ripple), uiK.gui = ScreenGui
local function reg(fn, obj)
    i18n[#i18n + 1] = { fn, obj }
    fn()
end
local function setLanguage(code)
    if not STR[code] then return end
    Config.Language = code
    local i = 1
    while i <= #i18n do
        local e = i18n[i]
        if e[2] and uiK.gui and not e[2]:IsDescendantOf(uiK.gui) then
            table.remove(i18n, i)
        else
            pcall(e[1]); i = i + 1
        end
    end
    saveSettings()
end
local function ph(o, key) reg(function() o.PlaceholderText = T(key) end, o) end

-- Các mục script của Editor
local Tabs = { list = {}, active = 1, counter = 0 }
do
    local s = readJson("scripts.json")
    if s and type(s.list) == "table" and #s.list > 0 then
        Tabs = s
    else
        Tabs.counter = 1
        Tabs.list = { { id = 1, name = "Script 1", text = 'print("Hello from Roblox Aluminium Executor")' } }
        Tabs.active = 1
    end
end
local scriptsToken = 0
local function saveScripts()
    if not Config.AutoSave then return end
    scriptsToken = scriptsToken + 1
    local t = scriptsToken
    task.delay(0.8, function()
        if t == scriptsToken then writeJson("scripts.json", Tabs) end
    end)
end

-- ======================================================================
-- TIỆN ÍCH GIAO DIỆN
-- ======================================================================
local C = {
    bg    = Color3.fromRGB(9, 9, 12),
    panel = Color3.fromRGB(15, 15, 19),
    el    = Color3.fromRGB(22, 22, 28),
    btn   = Color3.fromRGB(33, 33, 41),
    btnH  = Color3.fromRGB(50, 50, 61),
    text  = Color3.fromRGB(242, 242, 246),
    sub   = Color3.fromRGB(132, 132, 146),
    base  = Color3.fromRGB(26, 26, 30),
    red   = Color3.fromRGB(255, 100, 100),
    green = Color3.fromRGB(110, 240, 150),
    amber = Color3.fromRGB(255, 200, 100),
    blue  = Color3.fromRGB(130, 200, 255),
    dark  = Color3.fromRGB(10, 10, 10),
}
local F = Enum.Font
local XA = Enum.TextXAlignment
local WHITE = Color3.new(1, 1, 1)

local function new(class, props, kids)
    local o = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else o[k] = v end
    end
    for _, c in ipairs(kids or {}) do c.Parent = o end
    if parent then o.Parent = parent end
    return o
end
local function round(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r), Parent = o }) end
local function stroke(o, col, th, tr)
    return new("UIStroke", {
        Color = col or WHITE, Thickness = th or 1, Transparency = tr or 0.92,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = o,
    })
end
local function gradient(o, a, b, rot)
    return new("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rot or 90, Parent = o })
end
local function pad(o, l, t, r, b)
    return new("UIPadding", {
        PaddingLeft = UDim.new(0, l or 0), PaddingTop = UDim.new(0, t or 0),
        PaddingRight = UDim.new(0, r or 0), PaddingBottom = UDim.new(0, b or 0), Parent = o,
    })
end
local function label(parent, text, props)
    local key
    if type(text) == "string" and text:sub(1, 1) == "~" then key = text:sub(2); text = T(key) end
    local p = {
        BackgroundTransparency = 1, Text = text, TextColor3 = C.text, Font = F.Gotham,
        TextSize = 13, TextXAlignment = XA.Left, Parent = parent,
    }
    for k, v in pairs(props or {}) do p[k] = v end
    local o = new("TextLabel", p)
    if key then reg(function() o.Text = T(key) end, o) end
    return o
end
local function tween(o, t, props, style)
    local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end
local function pill(parent, text, col, txtCol)
    local p = new("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 20),
        BackgroundColor3 = col or C.btn, Text = text, TextColor3 = txtCol or C.text,
        Font = F.GothamMedium, TextSize = 10, Parent = parent,
    })
    round(p, 10)
    pad(p, 9, 0, 9, 0)
    return p
end

-- kết nối toàn cục (tự ngắt khi hủy UI)
local conns = {}
local function gbind(sig, fn)
    local c = sig:Connect(fn)
    conns[#conns + 1] = c
    return c
end

-- Màu nhấn (accent) có thể đổi trong Setting
local glows, accentHooks = {}, {}
local function seq(c)
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, C.base),
        ColorSequenceKeypoint.new(0.32, C.base),
        ColorSequenceKeypoint.new(0.5, c),
        ColorSequenceKeypoint.new(0.68, C.base),
        ColorSequenceKeypoint.new(1, C.base),
    })
end
local function bindAccent(fn) table.insert(accentHooks, fn); fn(Config.Accent) end
local function setAccent(c)
    Config.Accent = c
    for _, g in ipairs(glows) do g.Color = seq(c) end
    for _, f in ipairs(accentHooks) do f(c) end
    saveSettings()
end

-- Viền ánh sáng chạy quanh
local function glow(parent, thickness)
    local st = new("UIStroke", {
        Thickness = thickness, Color = WHITE,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent,
    })
    local g = new("UIGradient", { Color = seq(Config.Accent), Parent = st })
    table.insert(glows, g)
    return st
end

local angle, fps = 0, 60
gbind(RunService.RenderStepped, function(dt)
    angle = (angle + dt * Config.GlowSpeed * 60) % 360
    for _, g in ipairs(glows) do g.Rotation = angle end
    fps = fps + (1 / math.max(dt, 1e-3) - fps) * 0.1
end)

-- ======================================================================
-- ICON SVG  (path SVG 24x24 -> vẽ bằng Frame/UIStroke, tô màu được)
-- Hỗ trợ lệnh: M L H V C Z (hoa/thường) + shape: circle, dot, rect
-- ======================================================================
local ICONS = {
    logo      = { "M12 2.5 L20.5 7.25 V16.75 L12 21.5 L3.5 16.75 V7.25 Z", "M8.4 16 L12 8 L15.6 16", "M9.9 13.3 H14.1" },
    home      = { "M3 10.5 L12 3 L21 10.5", "M5.5 9 V20 H18.5 V9", "M10 20 V14 H14 V20" },
    code      = { "M8 7 L3 12 L8 17", "M16 7 L21 12 L16 17", "M14 4 L10 20" },
    search    = { { "c", 11, 11, 7 }, "M16.2 16.2 L21 21" },
    sliders   = { "M4 7 H6.5", "M11.5 7 H20", { "c", 9, 7, 2.5 }, "M4 17 H12.5", "M17.5 17 H20", { "c", 15, 17, 2.5 } },
    key       = { { "c", 8, 15, 4 }, "M10.9 12.1 L20 3", "M17 6 L20 9", "M14.5 8.5 L17 11" },
    gamepad   = { { "r", 2, 7, 20, 11, 4 }, "M7 12.5 H11", "M9 10.5 V14.5", { "d", 15.5, 11.5, 1.1 }, { "d", 18, 13.5, 1.1 } },
    clock     = { { "c", 12, 12, 9 }, "M12 7 V12 L15.5 14" },
    hourglass = { "M6 3 H18", "M6 21 H18", "M7 3 V7 L12 12 L7 17 V21", "M17 3 V7 L12 12 L17 17 V21" },
    users     = { { "c", 9, 8, 3.5 }, "M2.5 20 C2.5 16 5.5 14 9 14 C12.5 14 15.5 16 15.5 20", "M16 4.8 C17.8 5.2 19 6.5 19 8.2 C19 9.9 17.8 11.2 16 11.6", "M18 14.2 C20.2 14.8 21.5 16.5 21.5 19" },
    activity  = { "M3 12 H7 L10 4 L14 20 L17 12 H21" },
    calendar  = { { "r", 3, 5, 18, 16, 3 }, "M3 10 H21", "M8 3 V7", "M16 3 V7" },
    cpu       = { { "r", 6, 6, 12, 12, 2 }, { "r", 9.5, 9.5, 5, 5, 1 }, "M9 2 V6", "M15 2 V6", "M9 18 V22", "M15 18 V22", "M2 9 H6", "M2 15 H6", "M18 9 H22", "M18 15 H22" },
    play      = { "M7 4 L19 12 L7 20 Z" },
    trash     = { "M4 7 H20", "M9 7 V4 H15 V7", "M6 7 L7 20 H17 L18 7", "M10 11 V16", "M14 11 V16" },
    copy      = { { "r", 9, 9, 12, 12, 2.5 }, "M15 9 V5.5 C15 4.1 14 3 12.5 3 H5.5 C4.1 3 3 4.1 3 5.5 V12.5 C3 13.9 4.1 15 5.5 15 H9" },
    clipboard = { { "r", 5, 4, 14, 17, 2.5 }, { "r", 9, 2, 6, 4, 1.5 } },
    edit      = { "M16.5 3.5 C17.9 2.1 20.1 2.1 21 3.5 C21.9 4.9 21.9 6 20.5 7.5 L8 20 L3 21 L4 16 Z", "M14 6 L18 10" },
    save      = { "M5 3 H16 L21 8 V19 C21 20.1 20.1 21 19 21 H5 C3.9 21 3 20.1 3 19 V5 C3 3.9 3.9 3 5 3 Z", "M7 3 V8 H15 V3", "M7 21 V14 H17 V21" },
    plus      = { "M12 5 V19", "M5 12 H19" },
    x         = { "M6 6 L18 18", "M18 6 L6 18" },
    minus     = { "M5 12 H19" },
    check     = { "M5 12.5 L10 17.5 L19 7" },
    alert     = { { "c", 12, 12, 9 }, "M12 7 V13", { "d", 12, 16.8, 1 } },
    info      = { { "c", 12, 12, 9 }, "M12 11 V17", { "d", 12, 7.6, 1 } },
    eye       = { "M2 12 C5 6.5 8.5 5 12 5 C15.5 5 19 6.5 22 12 C19 17.5 15.5 19 12 19 C8.5 19 5 17.5 2 12 Z", { "c", 12, 12, 3 } },
    flame     = { "M12 3 C13 7 18 9 18 14.5 C18 18 15.3 21 12 21 C8.7 21 6 18 6 14.5 C6 12.5 7 11 8 10 C8.5 11.5 9.2 12 10 12 C10 9 10.5 5.5 12 3 Z" },
    zap       = { "M13 2 L4 14 H12 L11 22 L20 10 H12 Z" },
    shield    = { "M12 3 L20 6 V12 C20 16.5 16.5 20 12 21.5 C7.5 20 4 16.5 4 12 V6 Z", "M8.5 12 L11 14.5 L15.5 9.5" },
    refresh   = { "M20 12 C20 7.6 16.4 4 12 4 C9.2 4 6.8 5.4 5.3 7.5", "M5 3.5 V8 H9.5", "M4 12 C4 16.4 7.6 20 12 20 C14.8 20 17.2 18.6 18.7 16.5", "M19 20.5 V16 H14.5" },
    power     = { "M12 3 V12", "M7 6.5 C4.8 8 3.5 10.3 3.5 13 C3.5 17.4 7.3 21 12 21 C16.7 21 20.5 17.4 20.5 13 C20.5 10.3 19.2 8 17 6.5" },
    sparkle   = { "M12 3 L14 10 L21 12 L14 14 L12 21 L10 14 L3 12 L10 10 Z" },
    ["type"]  = { "M5 7 V5 H19 V7", "M12 5 V19", "M9 19 H15" },
    keyboard  = { { "r", 2, 6, 20, 12, 2.5 }, "M6 10 H7", "M10 10 H11", "M14 10 H15", "M18 10 H19", "M7 14 H17" },
    user      = { { "c", 12, 8, 4 }, "M4 21 C4 16.5 7.5 14 12 14 C16.5 14 20 16.5 20 21" },
    globe     = { { "c", 12, 12, 9 }, "M3 12 H21", "M12 3 C15 6 16 9 16 12 C16 15 15 18 12 21", "M12 3 C9 6 8 9 8 12 C8 15 9 18 12 21" },
    down      = { "M12 5 V19", "M6 13 L12 19 L18 13" },
    up        = { "M12 19 V5", "M6 11 L12 5 L18 11" },
    undo      = { "M9 14 L4 9 L9 4", "M4 9 H15 C18.3 9 21 11.7 21 15 C21 18.3 18.3 21 15 21 H9" },
    redo      = { "M15 14 L20 9 L15 4", "M20 9 H9 C5.7 9 3 11.7 3 15 C3 18.3 5.7 21 9 21 H15" },
    send      = { "M3 11 L21 3 L13 21 L11 13 Z" },
    terminal  = { { "r", 3, 4, 18, 16, 3 }, "M7 9 L10 12 L7 15", "M12 15 H16" },
}

local function parsePath(d)
    local polys, line, pos, startPt = {}, nil, Vector2.new(0, 0), nil
    local function flush()
        if line and #line > 1 then polys[#polys + 1] = line end
        line = nil
    end
    for cmd, args in d:gmatch("([MmLlHhVvCcZz])([^MmLlHhVvCcZz]*)") do
        local n = {}
        for num in args:gmatch("-?%d*%.?%d+") do n[#n + 1] = tonumber(num) end
        local rel = (cmd == cmd:lower())
        local c = cmd:upper()
        if c == "Z" then
            if line and startPt then line[#line + 1] = startPt; pos = startPt end
            flush()
        elseif c == "M" then
            flush()
            for i = 1, #n - 1, 2 do
                local p = Vector2.new(n[i], n[i + 1])
                if rel then p = pos + p end
                if i == 1 then startPt = p; line = { p } else line[#line + 1] = p end
                pos = p
            end
        elseif c == "L" then
            if not line then line = { pos }; startPt = startPt or pos end
            for i = 1, #n - 1, 2 do
                local p = Vector2.new(n[i], n[i + 1])
                if rel then p = pos + p end
                line[#line + 1] = p; pos = p
            end
        elseif c == "H" then
            if not line then line = { pos }; startPt = startPt or pos end
            for i = 1, #n do
                local x = rel and (pos.X + n[i]) or n[i]
                pos = Vector2.new(x, pos.Y); line[#line + 1] = pos
            end
        elseif c == "V" then
            if not line then line = { pos }; startPt = startPt or pos end
            for i = 1, #n do
                local y = rel and (pos.Y + n[i]) or n[i]
                pos = Vector2.new(pos.X, y); line[#line + 1] = pos
            end
        elseif c == "C" then
            if not line then line = { pos }; startPt = startPt or pos end
            for i = 1, #n - 5, 6 do
                local p1 = Vector2.new(n[i], n[i + 1])
                local p2 = Vector2.new(n[i + 2], n[i + 3])
                local p3 = Vector2.new(n[i + 4], n[i + 5])
                if rel then p1 = pos + p1; p2 = pos + p2; p3 = pos + p3 end
                local p0 = pos
                for k = 1, 8 do
                    local t = k / 8
                    local u = 1 - t
                    line[#line + 1] = p0 * (u * u * u) + p1 * (3 * u * u * t) + p2 * (3 * u * t * t) + p3 * (t * t * t)
                end
                pos = p3
            end
        end
    end
    flush()
    return polys
end

-- vẽ icon: trả về (frame, setColor(color, tweenTime))
local function Icon(parent, name, size, color, props)
    size = size or 20
    color = color or C.text
    local G = 24
    local thG = math.max(1.9, 33.6 / size) -- độ dày nét (đơn vị lưới 24)
    local thPx = thG * size / G
    local box = new("Frame", { Name = "Icon_" .. name, BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size) })
    for k, v in pairs(props or {}) do box[k] = v end
    local parts = {}

    local function segment(a, b)
        local d = b - a
        local mid = (a + b) * 0.5
        local f = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(mid.X / G, mid.Y / G),
            Size = UDim2.fromScale((d.Magnitude + thG) / G, thG / G),
            Rotation = math.deg(math.atan2(d.Y, d.X)), BackgroundColor3 = color, BorderSizePixel = 0, Parent = box,
        })
        new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
        parts[#parts + 1] = { f, "BackgroundColor3" }
    end

    for _, shape in ipairs(ICONS[name] or {}) do
        if type(shape) == "string" then
            for _, poly in ipairs(parsePath(shape)) do
                for i = 1, #poly - 1 do segment(poly[i], poly[i + 1]) end
            end
        else
            local k = shape[1]
            if k == "c" then
                local cx, cy, r = shape[2], shape[3], shape[4]
                local f = new("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cx / G, cy / G),
                    Size = UDim2.fromScale((2 * r - thG) / G, (2 * r - thG) / G),
                    BackgroundTransparency = 1, BorderSizePixel = 0, Parent = box,
                })
                new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
                local st = new("UIStroke", { Color = color, Thickness = thPx, Parent = f })
                parts[#parts + 1] = { st, "Color" }
            elseif k == "d" then
                local cx, cy, r = shape[2], shape[3], shape[4]
                local f = new("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cx / G, cy / G),
                    Size = UDim2.fromScale(2 * r / G, 2 * r / G), BackgroundColor3 = color, BorderSizePixel = 0, Parent = box,
                })
                new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
                parts[#parts + 1] = { f, "BackgroundColor3" }
            elseif k == "r" then
                local x, y, w, h, rx = shape[2], shape[3], shape[4], shape[5], shape[6] or 0
                local iw, ih = w - thG, h - thG
                local f = new("Frame", {
                    Position = UDim2.fromScale((x + thG / 2) / G, (y + thG / 2) / G),
                    Size = UDim2.fromScale(iw / G, ih / G), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = box,
                })
                local ratio = math.clamp((rx - thG / 2) / math.min(iw, ih), 0, 0.5)
                new("UICorner", { CornerRadius = UDim.new(ratio, 0), Parent = f })
                local st = new("UIStroke", { Color = color, Thickness = thPx, Parent = f })
                parts[#parts + 1] = { st, "Color" }
            end
        end
    end
    if parent then box.Parent = parent end

    local function setColor(c, t)
        for _, p in ipairs(parts) do
            if t and t > 0 then tween(p[1], t, { [p[2]] = c }) else p[1][p[2]] = c end
        end
    end
    return box, setColor
end

-- ======================================================================
-- NÚT BẤM (hover + nhấn + ripple)
-- ======================================================================
local function attachFx(b, getBase, getHover, rippleCol)
    local sc = new("UIScale", { Parent = b })
    b.MouseEnter:Connect(function() tween(b, 0.14, { BackgroundColor3 = getHover() }) end)
    b.MouseLeave:Connect(function()
        tween(b, 0.14, { BackgroundColor3 = getBase() }); tween(sc, 0.12, { Scale = 1 })
    end)
    b.InputBegan:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        tween(sc, 0.08, { Scale = 0.95 })
        local k = (uiK.rs and uiK.rs.Scale) or 1
        local rel = (Vector2.new(i.Position.X, i.Position.Y) - b.AbsolutePosition) / k
        local r = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(rel.X, rel.Y), Size = UDim2.fromOffset(0, 0),
            BackgroundColor3 = rippleCol, BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 1, Parent = b,
        })
        new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = r })
        local d = math.max(b.AbsoluteSize.X, b.AbsoluteSize.Y) / k * 2.3
        tween(r, 0.5, { Size = UDim2.fromOffset(d, d), BackgroundTransparency = 1 })
        Debris:AddItem(r, 0.55)
    end)
    b.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            tween(sc, 0.12, { Scale = 1 })
        end
    end)
end

local function button(parent, text, props, cb, primary)
    local bkey = (type(text) == "string" and text:sub(1, 1) == "~") and text:sub(2) or nil
    if bkey then text = T(bkey) end
    local base = primary and Config.Accent or C.btn
    local p = {
        Text = text, Font = F.GothamBold, TextSize = 12, ClipsDescendants = true,
        TextColor3 = primary and C.dark or C.text,
        BackgroundColor3 = base, AutoButtonColor = false, Parent = parent,
    }
    for k, v in pairs(props or {}) do p[k] = v end
    local b = new("TextButton", p)
    round(b, 10)
    if not primary then stroke(b) end
    attachFx(b, function() return base end, function()
        return primary and base:Lerp(Color3.new(0, 0, 0), 0.15) or C.btnH
    end, primary and Color3.new(0, 0, 0) or WHITE)
    if primary then bindAccent(function(c) base = c; b.BackgroundColor3 = c end) end
    if cb then b.Activated:Connect(cb) end
    if bkey then reg(function() b.Text = T(bkey) end, b) end
    return b
end

-- icon button (empty text = square icon-only button; "~key" = translated text)
local function ibtn(parent, iconName, text, props, cb, primary)
    props = props or {}
    local fg = props.TextColor3 or (primary and C.dark or C.text)
    local isz = props.IconSize or 16
    props.TextColor3 = nil; props.IconSize = nil
    local autoW = (props.Size == nil)
    local base = primary and Config.Accent or C.btn
    local key = (type(text) == "string" and text:sub(1, 1) == "~") and text:sub(2) or nil
    local s0 = key and T(key) or text
    local function measure(str)
        local ok, v = pcall(function() return TextService:GetTextSize(str, 12, F.GothamBold, Vector2.new(400, 20)).X end)
        return math.ceil(ok and v or #str * 7)
    end
    local hasText = (s0 ~= nil and s0 ~= "")
    local tw = hasText and measure(s0) or 0
    local contentW = isz + (hasText and (6 + tw + 2) or 0)
    local p = {
        Text = "", AutoButtonColor = false, BackgroundColor3 = base, ClipsDescendants = true,
        Size = UDim2.fromOffset(hasText and (contentW + 28) or 32, 32), Parent = parent,
    }
    for k, v in pairs(props) do p[k] = v end
    local b = new("TextButton", p)
    round(b, 10)
    if not primary then stroke(b) end
    local grp = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.fromOffset(contentW, isz), BackgroundTransparency = 1, ZIndex = 2, Parent = b,
    })
    local _, setIc = Icon(grp, iconName, isz, fg)
    local lbl
    if hasText then
        lbl = label(grp, s0, {
            Position = UDim2.fromOffset(isz + 6, 0), Size = UDim2.new(0, tw + 2, 1, 0),
            Font = F.GothamBold, TextSize = 12, TextColor3 = fg,
        })
        if key then
            reg(function()
                local str = T(key)
                lbl.Text = str
                local w = measure(str)
                lbl.Size = UDim2.new(0, w + 2, 1, 0)
                local cw = isz + 6 + w + 2
                grp.Size = UDim2.fromOffset(cw, isz)
                if autoW then b.Size = UDim2.fromOffset(cw + 28, 32) end
            end, b)
        end
    end
    attachFx(b, function() return base end, function()
        return primary and base:Lerp(Color3.new(0, 0, 0), 0.15) or C.btnH
    end, primary and Color3.new(0, 0, 0) or WHITE)
    if primary then bindAccent(function(c) base = c; b.BackgroundColor3 = c end) end
    if cb then b.Activated:Connect(cb) end
    return b, setIc
end

local function getParent()
    local ok, r = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
    if ok and r then return r end
    return LP:WaitForChild("PlayerGui")
end
local function httpGet(url)
    local req = (syn and syn.request) or (http and http.request) or http_request or request
    if req then
        local ok, r = pcall(req, { Url = url, Method = "GET" })
        if ok and r and r.Body then return r.Body end
    end
    return game:HttpGet(url)
end
local function copy(text)
    local f = setclipboard or toclipboard or (syn and syn.write_clipboard)
    if f then f(text) return true end
    return false
end
local function fmtTime(s)
    s = math.max(0, math.floor(s))
    return string.format("%dd %02dh %02dm %02ds", math.floor(s / 86400), math.floor(s % 86400 / 3600), math.floor(s % 3600 / 60), s % 60)
end

local function draggable(handle, target, onTap)
    local dragging, moved, startIn, startPos = false, false, nil, nil
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            startIn, startPos = i.Position, target.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if not moved and onTap then onTap() end
                end
            end)
        end
    end)
    gbind(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startIn
            if d.Magnitude > 6 then moved = true end
            if moved then
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end)
end

local logHook = nil   -- được gán bởi Console của Editor
local runNotify = nil -- thông báo lỗi chạy muộn (gán sau khi có toast)
local function run(src, name)
    local function fail(msg)
        if logHook then logHook("error", msg) end
        return false, msg
    end
    if logHook then logHook("exec", T("con.running", name or T("con.script"))) end
    if type(src) ~= "string" or src:gsub("%s", "") == "" then return fail(T("se.noscript")) end
    if not loadstring then return fail(T("err.noloadstring")) end
    local f, err = loadstring(src)
    if not f then return fail(T("err.syntax", tostring(err))) end

    -- chạy ở thread riêng: script có vòng lặp vô hạn / yield không làm treo UI
    local state = { done = false, ok = true, err = nil, returned = false }
    task.spawn(function()
        local ok, e = pcall(f)
        state.done, state.ok, state.err = true, ok, e
        if not ok and state.returned then
            local msg = T("err.runtime", tostring(e))
            if logHook then logHook("error", msg) end
            if runNotify then runNotify(msg) end
        end
    end)
    local t0 = os.clock()
    while not state.done and os.clock() - t0 < 0.35 do task.wait() end
    state.returned = true
    if state.done then
        if not state.ok then return fail(T("err.runtime", tostring(state.err))) end
        if logHook then logHook("exec", T("con.done")) end
    elseif logHook then
        logHook("exec", T("con.bg"))
    end
    return true
end

-- ======================================================================
-- GUI GỐC
-- ======================================================================
local parentGui = getParent()
for _, v in ipairs(parentGui:GetChildren()) do
    if v.Name == "AluminiumExecutor" then v:Destroy() end
end
local gui = new("ScreenGui", {
    Name = "AluminiumExecutor", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 2147483647, Parent = parentGui,
})
uiK.gui = gui
pcall(function() gui.OnTopOfCoreBlur = true end)

-- Always-on-top: DisplayOrder is already the max value, so only a GUI added later with the
-- same order could cover us. When one appears, re-parent once so we become the last sibling again.
do
    local pending = false
    local function bringToFront()
        if pending or not gui.Parent then return end
        pending = true
        task.delay(0.15, function()
            pending = false
            if not gui.Parent then return end
            pcall(function() gui.DisplayOrder = 2147483647 end)
            local par = gui.Parent
            pcall(function() gui.Parent = nil; gui.Parent = par end)
        end)
    end
    conns[#conns + 1] = parentGui.ChildAdded:Connect(function(ch)
        if ch ~= gui and ch:IsA("LayerCollector") then
            local ok, d = pcall(function() return ch.DisplayOrder end)
            if ok and d >= gui.DisplayOrder then bringToFront() end
        end
    end)
    conns[#conns + 1] = gui:GetPropertyChangedSignal("DisplayOrder"):Connect(function()
        if gui.DisplayOrder ~= 2147483647 then gui.DisplayOrder = 2147483647 end
    end)
end
gui.Destroying:Connect(function()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
end)

-- ======================================================================
-- LOADING  (compact panel, same size & position as the main window)
-- ======================================================================
local vp = Vector2.new(0, 0)
do
    local t0 = os.clock()
    repeat
        local cam = workspace.CurrentCamera
        if cam and cam.ViewportSize.X > 200 and cam.ViewportSize.Y > 150 then vp = cam.ViewportSize break end
        task.wait()
    until os.clock() - t0 > 3
    if vp.X <= 200 or vp.Y <= 150 then
        local a = gui.AbsoluteSize
        vp = (a.X > 200 and a.Y > 150) and a or Vector2.new(800, 450)
    end
end
local W = math.max(260, math.min(640, vp.X - 16))
local H = math.max(200, math.min(390, vp.Y - 16))

local setProgress, finishLoader
do
    local loader = new("CanvasGroup", {
        Name = "Loader", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, BorderSizePixel = 0,
        ZIndex = 1000, GroupTransparency = 1, Parent = gui,
    })
    new("UIScale", { Scale = Config.UIScale, Parent = loader })
    round(loader, 18)
    -- nền riêng (UIGradient KHÔNG được đặt trên CanvasGroup vì sẽ nhuộm đen cả nội dung)
    local bgPanel = new("Frame", {
        Name = "Bg", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 0, Parent = loader,
    })
    round(bgPanel, 18)
    gradient(bgPanel, Color3.fromRGB(19, 19, 25), Color3.fromRGB(8, 8, 11), 115)
    glow(bgPanel, 2.2)

    -- soft halo + logo tile with running light border
    local halo = new("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -34), Size = UDim2.fromOffset(150, 150),
        BackgroundTransparency = 1, Image = "rbxassetid://6014261993", ImageColor3 = Config.Accent, ImageTransparency = 0.88,
        ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(49, 49, 450, 450), Parent = loader,
    })
    local tile = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -34), Size = UDim2.fromOffset(64, 64),
        BackgroundColor3 = WHITE, Parent = loader,
    })
    round(tile, 18)
    gradient(tile, Color3.fromRGB(36, 36, 46), Color3.fromRGB(11, 11, 15), 90)
    glow(tile, 2.2)
    local tileScale = new("UIScale", { Scale = 0.6, Parent = tile })
    Icon(tile, "logo", 34, WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0) })

    -- title: letters fade in one by one
    local word = "ALUMINIUM"
    local letters = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 14), Size = UDim2.fromOffset(240, 24),
        BackgroundTransparency = 1, Parent = loader,
    })
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = letters,
    })
    local letterLabels = {}
    for i = 1, #word do
        letterLabels[i] = new("TextLabel", {
            LayoutOrder = i, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), BackgroundTransparency = 1,
            Text = word:sub(i, i), TextColor3 = C.text, Font = F.GothamBlack, TextSize = 18, TextTransparency = 1, Parent = letters,
        })
    end
    local sub = label(loader, "EXECUTOR  •  " .. Config.Version, {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 42), Size = UDim2.fromOffset(240, 14),
        TextXAlignment = XA.Center, TextSize = 10, TextColor3 = C.sub, TextTransparency = 1,
    })

    -- footer: status (left), percent (right), slim progress line with a glowing head
    local curKey = "ld.init"
    local status = label(loader, T(curKey), { Position = UDim2.new(0, 20, 1, -42), Size = UDim2.new(0.7, 0, 0, 14), TextSize = 11, TextColor3 = C.sub })
    local pct = label(loader, "0%", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 1, -42), Size = UDim2.fromOffset(60, 14),
        TextXAlignment = XA.Right, TextSize = 11, Font = F.GothamBold,
    })
    local track = new("Frame", {
        Position = UDim2.new(0, 20, 1, -20), Size = UDim2.new(1, -40, 0, 3), BackgroundColor3 = Color3.fromRGB(30, 30, 38),
        BorderSizePixel = 0, Parent = loader,
    })
    round(track, 2)
    local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track })
    round(fill, 2)
    gradient(fill, Config.Accent, Color3.fromRGB(150, 150, 165), 0)
    local head = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(9, 9),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = fill,
    })
    new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = head })
    new("UIStroke", { Color = WHITE, Thickness = 3, Transparency = 0.7, Parent = head })

    -- intro
    local alive, pulses = true, {}
    tween(loader, 0.3, { GroupTransparency = 0 })
    tween(tileScale, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
    task.delay(0.3, function()
        for i, l in ipairs(letterLabels) do
            task.delay((i - 1) * 0.045, function() tween(l, 0.35, { TextTransparency = 0 }) end)
        end
        tween(sub, 0.5, { TextTransparency = 0 })
    end)
    task.delay(0.6, function()
        if not alive then return end
        local sine = Enum.EasingStyle.Sine
        pulses[1] = TweenService:Create(tileScale, TweenInfo.new(1.1, sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.07 })
        pulses[2] = TweenService:Create(halo, TweenInfo.new(1.4, sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = 0.72 })
        for _, p in ipairs(pulses) do p:Play() end
    end)

    reg(function() status.Text = T(curKey) end, status)
    setProgress = function(p, key)
        curKey = key
        status.Text = T(key)
        pct.Text = math.floor(p * 100 + 0.5) .. "%"
        tween(fill, 0.35, { Size = UDim2.new(p, 0, 1, 0) }, Enum.EasingStyle.Quint)
    end
    finishLoader = function()
        setProgress(1, "ld.ready")
        task.wait(0.45)
        alive = false
        for _, p in ipairs(pulses) do p:Cancel() end
        tween(tileScale, 0.4, { Scale = 1.25 })
        tween(loader, 0.4, { GroupTransparency = 1 })
        task.wait(0.4)
        if loader and loader.Parent then loader:Destroy() end
    end
end
local function step(p, text) setProgress(p, text); task.wait(0.16) end
step(0.08, "ld.init")

-- ======================================================================
-- KHUNG CHÍNH
-- ======================================================================
local root = new("Frame", {
    Name = "Root", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Visible = false, Parent = gui,
})
local rootScale = new("UIScale", { Scale = Config.UIScale, Parent = root })
uiK.rs = rootScale

local shadow = new("ImageLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 4), Size = UDim2.new(1, 56, 1, 56),
    BackgroundTransparency = 1, Image = "rbxassetid://6014261993", ImageColor3 = Config.Accent,
    ImageTransparency = 0.82, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(49, 49, 450, 450), Parent = root,
})
bindAccent(function(c) shadow.ImageColor3 = c end)

local main = new("Frame", {
    Name = "Main", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE, ClipsDescendants = true, Parent = root,
})
round(main, 18)
gradient(main, Color3.fromRGB(19, 19, 25), Color3.fromRGB(8, 8, 11), 115)
glow(main, 2.2)

-- lớp phủ để làm hiệu ứng mờ khi mở/đóng
local veil = new("Frame", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
    ZIndex = 150, Active = false, Parent = main,
})
round(veil, 18)

-- thanh trên
local top = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Parent = main })
do
    local tile = new("Frame", { Position = UDim2.fromOffset(12, 9), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = C.btn, Parent = top })
    round(tile, 9); stroke(tile, WHITE, 1, 0.85)
    Icon(tile, "logo", 20, WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0) })
    label(top, Config.Name, { Position = UDim2.fromOffset(52, 6), Size = UDim2.new(1, -230, 0, 18), Font = F.GothamBold, TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd })
    label(top, Config.Version .. "  •  Mobile Edition", { Position = UDim2.fromOffset(52, 24), Size = UDim2.new(1, -230, 0, 14), TextSize = 10, TextColor3 = C.sub })
end
local perfChip = pill(top, "-- fps", C.el, C.sub)
perfChip.AnchorPoint = Vector2.new(1, 0.5)
perfChip.Position = UDim2.new(1, -84, 0.5, 0)
local btnMin = ibtn(top, "minus", "", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -46, 0.5, 0), Size = UDim2.fromOffset(30, 30), IconSize = 14 })
local btnClose = ibtn(top, "x", "", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(30, 30), IconSize = 14, TextColor3 = C.red })
draggable(top, root)
new("Frame", { Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, Parent = main })

local sidebar = new("Frame", { Position = UDim2.fromOffset(8, 55), Size = UDim2.new(0, 58, 1, -63), BackgroundColor3 = C.panel, Parent = main })
round(sidebar, 14); stroke(sidebar)
local content = new("Frame", { Position = UDim2.fromOffset(74, 55), Size = UDim2.new(1, -82, 1, -63), BackgroundTransparency = 1, Parent = main })

-- ======================================================================
-- THÔNG BÁO (card trượt vào từ góc dưới bên phải màn hình)
-- ======================================================================
local toast
do
    local NW = math.max(230, math.min(310, vp.X - 24))
    local NH = 68
    local host = new("Frame", {
        Name = "Notifications", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14),
        Size = UDim2.new(0, NW, 1, -28), BackgroundTransparency = 1, ZIndex = 700, Parent = gui,
    })
    new("UIListLayout", {
        Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, Parent = host,
    })
    local KIND = {
        ok   = { "check", C.green, "nt.ok" },
        err  = { "alert", C.red,   "nt.err" },
        info = { "info",  C.blue,  "nt.info" },
        warn = { "alert", C.amber, "nt.warn" },
    }
    local seq, active, order = 0, {}, {}

    local function remove(n)
        if n.dead then return end
        n.dead = true
        n.life = n.life + 1
        if active[n.key] == n then active[n.key] = nil end
        for i, x in ipairs(order) do
            if x == n then table.remove(order, i) break end
        end
        if n.prog then n.prog:Cancel() end
        tween(n.card, 0.28, { Position = UDim2.new(1, 30, 0, 0) })
        task.delay(0.22, function()
            tween(n.wrap, 0.2, { Size = UDim2.new(1, 0, 0, 0) })
            task.delay(0.24, function() n.wrap:Destroy() end)
        end)
    end
    local function startLife(n, dur)
        n.life = n.life + 1
        local my = n.life
        if n.prog then n.prog:Cancel() end
        n.fill.Size = UDim2.new(1, 0, 1, 0)
        n.prog = TweenService:Create(n.fill, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 1, 0) })
        n.prog:Play()
        task.delay(dur, function()
            if n.life == my and not n.dead then remove(n) end
        end)
    end

    toast = function(msg, kind, title, dur)
        kind = KIND[kind] and kind or "info"
        if Config.Toasts == false and kind ~= "err" then return end
        local spec = KIND[kind]
        msg = tostring(msg or "")
        title = title or T(spec[3])
        dur = dur or (kind == "err" and 5 or 3.2)
        local key = kind .. "|" .. title .. "|" .. msg

        -- thông báo trùng: gộp lại + đếm số lần
        local ex = active[key]
        if ex and not ex.dead then
            ex.count = ex.count + 1
            ex.titleLbl.Text = title .. "  ×" .. ex.count
            startLife(ex, dur)
            ex.card.Position = UDim2.new(0, -8, 0, 0)
            tween(ex.card, 0.3, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
            return
        end

        while #order >= 4 do remove(order[1]) end

        seq = seq + 1
        local wrap = new("Frame", { Size = UDim2.new(1, 0, 0, NH), BackgroundTransparency = 1, LayoutOrder = seq, Parent = host })
        local card = new("Frame", {
            Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(1, 30, 0, 0), BackgroundColor3 = WHITE, Parent = wrap,
        })
        round(card, 14)
        gradient(card, Color3.fromRGB(31, 31, 40), Color3.fromRGB(16, 16, 21), 120)
        stroke(card, spec[2], 1, 0.66)
        local strip = new("Frame", { Position = UDim2.fromOffset(0, 16), Size = UDim2.fromOffset(3, NH - 32), BackgroundColor3 = spec[2], BorderSizePixel = 0, Parent = card })
        round(strip, 2)
        local tile = new("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = spec[2], BackgroundTransparency = 0.84, Parent = card })
        round(tile, 11)
        Icon(tile, spec[1], 18, spec[2], { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0) })
        local tl = label(card, "", { Position = UDim2.fromOffset(60, 11), Size = UDim2.new(1, -96, 0, 16), Font = F.GothamBold, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd })
        tl.Text = title
        local ml = label(card, "", {
            Position = UDim2.fromOffset(60, 29), Size = UDim2.new(1, -74, 0, 28), TextSize = 11, TextColor3 = C.sub,
            TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd,
        })
        ml.Text = msg
        local track = new("Frame", { Position = UDim2.new(0, 14, 1, -7), Size = UDim2.new(1, -28, 0, 2), BackgroundColor3 = WHITE, BackgroundTransparency = 0.92, BorderSizePixel = 0, Parent = card })
        round(track, 1)
        local fill = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = spec[2], BorderSizePixel = 0, Parent = track })
        round(fill, 1)

        local n = { key = key, wrap = wrap, card = card, fill = fill, titleLbl = tl, count = 1, life = 0, dead = false }
        local x = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, Text = "", Parent = card })
        local _, setX = Icon(x, "x", 11, C.sub, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0) })
        x.MouseEnter:Connect(function() setX(C.red, 0.1) end)
        x.MouseLeave:Connect(function() setX(C.sub, 0.1) end)
        x.Activated:Connect(function() remove(n) end)

        active[key] = n
        order[#order + 1] = n
        tween(card, 0.45, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
        startLife(n, dur)
    end
end

runNotify = function(msg) toast(msg, "err", T("nt.execfail")) end

-- Hộp thoại (nhập tên / xác nhận)
local overlay = new("TextButton", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
    Text = "", AutoButtonColor = false, Visible = false, ZIndex = 100, Parent = main,
})
local dW = math.min(320, W - 40)
local dBox = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.fromOffset(dW, 170), BackgroundColor3 = C.panel, Parent = overlay,
})
round(dBox, 16)
stroke(dBox, WHITE, 1, 0.8)
local dScale = new("UIScale", { Parent = dBox })
local dTitle = label(dBox, "", { Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -36, 0, 20), Font = F.GothamBold, TextSize = 15 })
local dMsg = label(dBox, "", { Position = UDim2.fromOffset(18, 38), Size = UDim2.new(1, -36, 0, 34), TextColor3 = C.sub, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextSize = 12 })
local dInput = new("TextBox", {
    Position = UDim2.fromOffset(18, 76), Size = UDim2.new(1, -36, 0, 34), BackgroundColor3 = C.bg, Text = "",
    TextColor3 = C.text, PlaceholderColor3 = C.sub, Font = F.Gotham, TextSize = 13, ClearTextOnFocus = false,
    TextXAlignment = XA.Left, Parent = dBox,
})
round(dInput, 9); stroke(dInput); pad(dInput, 10, 0, 10, 0)
local dOkCb
local function hideDialog()
    tween(overlay, 0.15, { BackgroundTransparency = 1 })
    tween(dScale, 0.15, { Scale = 0.9 })
    task.delay(0.15, function() overlay.Visible = false end)
end
button(dBox, "~cancel", { Position = UDim2.new(0, 18, 1, -50), Size = UDim2.new(0.5, -24, 0, 36) }, hideDialog)
local dOk = button(dBox, "OK", { Position = UDim2.new(0.5, 6, 1, -50), Size = UDim2.new(0.5, -24, 0, 36) }, function()
    hideDialog()
    if dOkCb then dOkCb(dInput.Text) end
end, true)
local function dialog(o)
    dTitle.Text = o.title or ""
    dMsg.Text = o.msg or ""
    dMsg.Visible = o.msg ~= nil
    dInput.Visible = o.input ~= nil
    dInput.Text = o.input or ""
    dInput.PlaceholderText = o.placeholder or ""
    dOk.Text = o.okText or T("ok")
    dOkCb = o.onOk
    dBox.Size = UDim2.fromOffset(dW, o.input and 170 or 132)
    overlay.Visible = true
    overlay.BackgroundTransparency = 1
    dScale.Scale = 0.88
    tween(overlay, 0.2, { BackgroundTransparency = 0.45 })
    tween(dScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- ======================================================================
-- TABS CHÍNH (sidebar có indicator trượt)
-- ======================================================================
local pages, tabCtl, currentTab, tabPos = {}, {}, nil, {}
local onShow = {}
local TAB_GAP, TAB_PAD = 4, 6
local TAB_H = math.clamp(math.floor((H - 63 - TAB_PAD * 2 - TAB_GAP * 4) / 5), 44, 54) -- 5 tab vừa khung
local tabCount = 0

local indicator = new("Frame", {
    Position = UDim2.new(0, 4, 0, TAB_PAD), Size = UDim2.new(1, -8, 0, TAB_H), BackgroundColor3 = C.btn, ZIndex = 1, Parent = sidebar,
})
round(indicator, 12); stroke(indicator, WHITE, 1, 0.88)
do
    local accentBar = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(3, 22), BackgroundColor3 = Config.Accent, BorderSizePixel = 0, Parent = indicator })
    round(accentBar, 2)
    bindAccent(function(c) accentBar.BackgroundColor3 = c end)
end

local function showTab(name)
    if currentTab == name then return end
    currentTab = name
    for n, p in pairs(pages) do
        if n == name then
            p.Visible = true
            p.GroupTransparency = 1
            p.Position = UDim2.fromOffset(0, 12)
            tween(p, 0.3, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
        else
            p.Visible = false
        end
    end
    tween(indicator, 0.3, { Position = UDim2.new(0, 4, 0, TAB_PAD + (tabPos[name] - 1) * (TAB_H + TAB_GAP)) }, Enum.EasingStyle.Quint)
    for n, c in pairs(tabCtl) do c(n == name) end
    if onShow[name] then onShow[name]() end
end

local function addTab(name, iconName, text)
    tabCount = tabCount + 1
    tabPos[name] = tabCount
    local b = new("TextButton", {
        Position = UDim2.new(0, 4, 0, TAB_PAD + (tabCount - 1) * (TAB_H + TAB_GAP)), Size = UDim2.new(1, -8, 0, TAB_H),
        BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2, Parent = sidebar,
    })
    local ic, setIc = Icon(b, iconName, 22, C.sub, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 9 + math.floor((TAB_H - 54) / 2)) })
    local tx = label(b, text, { Position = UDim2.fromOffset(0, 34 + (TAB_H - 54)), Size = UDim2.new(1, 0, 0, 14), TextXAlignment = XA.Center, TextSize = 10, Font = F.GothamMedium, TextColor3 = C.sub })
    local active = false
    tabCtl[name] = function(a)
        active = a
        setIc(a and Config.Accent or C.sub, 0.2)
        tween(tx, 0.2, { TextColor3 = a and C.text or C.sub })
    end
    bindAccent(function(c) if active then setIc(c, 0.2) end end)
    b.MouseEnter:Connect(function() if not active then setIc(C.text, 0.12) end end)
    b.MouseLeave:Connect(function() if not active then setIc(C.sub, 0.12) end end)
    b.Activated:Connect(function() showTab(name) end)
    local page = new("CanvasGroup", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, Parent = content })
    pages[name] = page
    return page
end

local pHome   = addTab("Home", "home", "~tab.home")
local pEditor = addTab("Editor", "code", "~tab.editor")
local pConsole = addTab("Console", "terminal", "~tab.console")
local pSearch = addTab("Search", "search", "~tab.search")
local pSet    = addTab("Setting", "sliders", "~tab.settings")

local Ed = {} -- API của Editor dùng chung

-- ======================================================================
-- HOME
-- ======================================================================
step(0.3, "ld.home")
do
    local homeScroll = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.btnH, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = pHome,
    })
    new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = homeScroll })
    pad(homeScroll, 0, 2, 0, 8)

    -- Hồ sơ + key
    local prof = new("Frame", { Size = UDim2.new(1, -8, 0, 168), BackgroundColor3 = WHITE, LayoutOrder = 1, Parent = homeScroll })
    round(prof, 16); stroke(prof)
    gradient(prof, Color3.fromRGB(36, 36, 46), Color3.fromRGB(17, 17, 22), 25)
    local avatar = new("ImageLabel", { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = C.btn, Image = "", Parent = prof })
    round(avatar, 32)
    glow(avatar, 2.2)
    label(prof, LP.DisplayName, { Position = UDim2.fromOffset(92, 16), Size = UDim2.new(1, -104, 0, 22), Font = F.GothamBold, TextSize = 18, TextTruncate = Enum.TextTruncate.AtEnd })
    label(prof, "@" .. LP.Name, { Position = UDim2.fromOffset(92, 40), Size = UDim2.new(1, -104, 0, 14), TextColor3 = C.sub, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd })
    local chips = new("Frame", { Position = UDim2.fromOffset(92, 58), Size = UDim2.new(1, -104, 0, 20), BackgroundTransparency = 1, Parent = prof })
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = chips })
    pill(chips, (LP.MembershipType == Enum.MembershipType.Premium) and "Premium" or "Free", C.btn)
    pill(chips, "ID " .. LP.UserId, C.btn, C.sub)
    local keyChip = pill(chips, "Key", C.btn, C.green)
    task.spawn(function()
        local ok, img = pcall(function()
            return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
        end)
        if ok then avatar.Image = img end
    end)

    new("Frame", { Position = UDim2.fromOffset(14, 92), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.92, BorderSizePixel = 0, Parent = prof })
    Icon(prof, "key", 14, C.sub, { Position = UDim2.fromOffset(14, 102) })
    label(prof, "~home.keyleft", { Position = UDim2.fromOffset(34, 102), Size = UDim2.new(0.5, 0, 0, 14), TextSize = 10, TextColor3 = C.sub, Font = F.GothamBold })
    local keyEnd = label(prof, "", { Position = UDim2.new(0.4, 0, 0, 102), Size = UDim2.new(0.6, -14, 0, 14), TextSize = 10, TextColor3 = C.sub, TextXAlignment = XA.Right })
    local keyBig = label(prof, "--", { Position = UDim2.fromOffset(14, 118), Size = UDim2.new(1, -28, 0, 28), Font = F.GothamBlack, TextSize = 22 })
    local barBg = new("Frame", { Position = UDim2.new(0, 14, 0, 152), Size = UDim2.new(1, -28, 0, 6), BackgroundColor3 = C.bg, Parent = prof })
    round(barBg, 3)
    local barFill = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.green, Parent = barBg })
    round(barFill, 3)

    -- Lối tắt
    local quick = new("Frame", { Size = UDim2.new(1, -8, 0, 36), BackgroundTransparency = 1, LayoutOrder = 2, Parent = homeScroll })
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = quick })
    local qs = UDim2.new(1 / 3, -6, 1, 0)
    ibtn(quick, "code", "~home.editor", { Size = qs }, function() showTab("Editor") end, true)
    ibtn(quick, "search", "~home.find", { Size = qs }, function() showTab("Search") end)
    ibtn(quick, "refresh", "~home.rejoin", { Size = qs }, function()
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
    end)

    -- Game
    local gameCard = new("Frame", { Size = UDim2.new(1, -8, 0, 76), BackgroundColor3 = C.el, LayoutOrder = 3, Parent = homeScroll })
    round(gameCard, 16); stroke(gameCard)
    local gameIcon = new("ImageLabel", {
        Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = C.btn,
        Image = "rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=150&h=150", Parent = gameCard,
    })
    round(gameIcon, 12)
    Icon(gameCard, "gamepad", 14, C.sub, { Position = UDim2.fromOffset(76, 11) })
    label(gameCard, "~home.playing", { Position = UDim2.fromOffset(95, 11), Size = UDim2.new(1, -108, 0, 14), TextSize = 10, TextColor3 = C.sub, Font = F.GothamBold })
    local gameName = label(gameCard, game.Name, { Position = UDim2.fromOffset(76, 28), Size = UDim2.new(1, -90, 0, 20), Font = F.GothamBold, TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd })
    local gameSub = label(gameCard, "Place " .. game.PlaceId, { Position = UDim2.fromOffset(76, 50), Size = UDim2.new(1, -90, 0, 14), TextSize = 11, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd })
    task.spawn(function()
        local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
        if ok and info and info.Name then gameName.Text = info.Name end
    end)

    -- Lưới thống kê
    local cols = (W >= 500) and 3 or 2
    local grid = new("Frame", { Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 4, Parent = homeScroll })
    new("UIGridLayout", { CellSize = UDim2.new(1 / cols, -8, 0, 60), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
    local function statCard(iconName, title)
        local f = new("Frame", { BackgroundColor3 = C.el, Parent = grid })
        round(f, 14); stroke(f)
        local ib = new("Frame", { Position = UDim2.fromOffset(10, 13), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = C.btn, Parent = f })
        round(ib, 10)
        Icon(ib, iconName, 18, C.text, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0) })
        label(f, title, { Position = UDim2.fromOffset(52, 11), Size = UDim2.new(1, -58, 0, 12), TextSize = 10, TextColor3 = C.sub })
        local v = label(f, "-", { Position = UDim2.fromOffset(52, 28), Size = UDim2.new(1, -58, 0, 20), TextSize = 13, Font = F.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd })
        return function(t, col) v.Text = t; v.TextColor3 = col or C.text end
    end
    local sJoin    = statCard("clock", "~stat.join")
    local sSession = statCard("hourglass", "~stat.played")
    local sServer  = statCard("users", "~stat.players")
    local sPerf    = statCard("activity", "FPS | Ping")
    local sAge     = statCard("calendar", "~stat.age")
    local sExec    = statCard("cpu", "Executor")
    local sUp      = statCard("zap", "~stat.uptime")
    local sMem     = statCard("activity", "~stat.memory")
    local sScr     = (cols == 3) and statCard("code", "~stat.scripts") or nil

    -- Script của tôi (các mục trong Editor) -> chạy / mở nhanh
    local refreshMine
    local mine = new("Frame", { Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.el, LayoutOrder = 5, Parent = homeScroll })
    round(mine, 16); stroke(mine)
    pad(mine, 12, 10, 12, 10)
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = mine })
    do
        local hd = new("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = 0, Parent = mine })
        Icon(hd, "code", 14, C.sub, { Position = UDim2.fromOffset(0, 2) })
        label(hd, "~home.myscripts", { Position = UDim2.fromOffset(20, 2), Size = UDim2.new(1, -20, 0, 14), TextSize = 10, TextColor3 = C.sub, Font = F.GothamBold })
    end
    local mySig = ""
    local MAX_MINE = 4
    refreshMine = function()
        local parts = {}
        for _, tb in ipairs(Tabs.list) do parts[#parts + 1] = tb.id .. ":" .. tostring(tb.name) end
        local sig = table.concat(parts, "|")
        if sig == mySig then return end
        mySig = sig
        for _, c in ipairs(mine:GetChildren()) do
            if c.Name == "Row" or c.Name == "More" then c:Destroy() end
        end
        for i, tb in ipairs(Tabs.list) do
            if i > MAX_MINE then break end
            local row = new("Frame", { Name = "Row", Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C.btn, LayoutOrder = i, Parent = mine })
            round(row, 10)
            label(row, tostring(tb.name), { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -92, 1, 0), Font = F.GothamMedium, TextTruncate = Enum.TextTruncate.AtEnd })
            ibtn(row, "play", "", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -42, 0.5, 0), Size = UDim2.fromOffset(30, 30), IconSize = 14 }, function()
                local ok, err = run(tb.text or "", tostring(tb.name))
                if ok then toast(tostring(tb.name), "ok", T("nt.exec")) else toast(err, "err", T("nt.execfail")) end
            end, true)
            ibtn(row, "edit", "", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(30, 30), IconSize = 14 }, function()
                Ed.switchTab(tb.id); showTab("Editor")
            end)
        end
        if #Tabs.list > MAX_MINE then
            local more = label(mine, "", { Name = "More", Size = UDim2.new(1, 0, 0, 14), LayoutOrder = MAX_MINE + 1, TextSize = 10, TextColor3 = C.sub, TextXAlignment = XA.Center })
            reg(function() more.Text = T("home.more", #Tabs.list - MAX_MINE) end, more)
        end
    end
    refreshMine()

    local execName = nil
    pcall(function() if identifyexecutor then execName = (identifyexecutor()) end end)

    task.spawn(function()
        while gui.Parent do
            pcall(function()
                if Config.KeyExpireAt then
                    local left = Config.KeyExpireAt - os.time()
                    if left > 0 then
                        local ratio = math.clamp(left / math.max(Config.KeyTotal, 1), 0, 1)
                        local col = ratio > 0.3 and C.green or (ratio > 0.1 and C.amber or C.red)
                        keyBig.Text = fmtTime(left); keyBig.TextColor3 = col
                        barFill.BackgroundColor3 = col
                        tween(barFill, 0.5, { Size = UDim2.new(ratio, 0, 1, 0) })
                        keyChip.Text = T("home.keyok"); keyChip.TextColor3 = C.green
                    else
                        keyBig.Text = T("home.expired"); keyBig.TextColor3 = C.red
                        tween(barFill, 0.5, { Size = UDim2.new(0, 0, 1, 0) })
                        keyChip.Text = T("home.keyexp"); keyChip.TextColor3 = C.red
                    end
                    keyEnd.Text = T("home.expires", os.date("%H:%M %d/%m/%Y", Config.KeyExpireAt))
                else
                    keyBig.Text = T("home.lifetime"); keyBig.TextColor3 = C.green
                    keyEnd.Text = T("home.unlimited")
                    barFill.Size = UDim2.new(1, 0, 1, 0)
                    keyChip.Text = T("home.keyok")
                end
                local ping = 0
                pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
                sJoin(os.date("%H:%M:%S  %d/%m", joinTime))
                local sess = fmtTime(os.time() - joinTime):gsub("^0d ", "")
                sSession(sess)
                sServer(#Players:GetPlayers() .. " / " .. Players.MaxPlayers)
                sPerf(math.floor(fps) .. " | " .. ping .. "ms")
                sAge(T("days", LP.AccountAge))
                sExec(execName or T("unknown"))
                local up = fmtTime(workspace.DistributedGameTime):gsub("^0d ", "")
                sUp(up)
                sMem(string.format("%.0f MB", Stats:GetTotalMemoryUsageMb()))
                if sScr then sScr(tostring(#Tabs.list)) end
                refreshMine()
                gameSub.Text = "Place " .. game.PlaceId .. "  •  " .. string.sub(game.JobId, 1, 8)
                perfChip.Text = math.floor(fps) .. " fps  " .. ping .. "ms"
            end)
            task.wait(1)
        end
    end)
end

-- ======================================================================
-- EDITOR (nhiều mục script)
-- ======================================================================
step(0.5, "ld.editor")
do
    -- tô màu cú pháp Lua
    local function hexc(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
    local HC = {
        kw  = hexc(Color3.fromRGB(200, 160, 255)), str = hexc(Color3.fromRGB(150, 232, 170)),
        num = hexc(Color3.fromRGB(255, 190, 120)), com = hexc(Color3.fromRGB(105, 110, 124)),
        bi  = hexc(Color3.fromRGB(130, 200, 255)), fn  = hexc(Color3.fromRGB(255, 232, 160)),
    }
    Ed.hexc = hexc
    local KW, BI = {}, {}
    for w in ("and break do else elseif end false for function if in local nil not or repeat return then true until while continue"):gmatch("%a+") do KW[w] = true end
    for w in ("print warn error game workspace script task wait spawn delay pcall xpcall require getgenv getrenv getfenv setfenv Instance Vector2 Vector3 CFrame Color3 UDim UDim2 Enum math string table pairs ipairs next select tostring tonumber typeof type loadstring setmetatable getmetatable rawget rawset os tick time Players"):gmatch("%a+") do BI[w] = true end
    local function esc(s) s = s:gsub("&", "&amp;"); s = s:gsub("<", "&lt;"); s = s:gsub(">", "&gt;"); return s end
    Ed.esc = esc
    local function highlight(src)
        local out, n, i = {}, #src, 1
        local function add(col, s)
            if col then out[#out + 1] = '<font color="' .. col .. '">' .. esc(s) .. "</font>" else out[#out + 1] = esc(s) end
        end
        while i <= n do
            local c = src:sub(i, i)
            if c == "-" and src:sub(i, i + 1) == "--" then
                local lvl = src:match("^%-%-%[(=*)%[", i)
                local e
                if lvl then local _, f = src:find("]" .. lvl .. "]", i, true); e = f or n
                else local nl = src:find("\n", i, true); e = nl and (nl - 1) or n end
                add(HC.com, src:sub(i, e)); i = e + 1
            elseif c == '"' or c == "'" then
                local j = i + 1
                while j <= n do
                    local d = src:sub(j, j)
                    if d == "\\" then j = j + 2 elseif d == c or d == "\n" then break else j = j + 1 end
                end
                add(HC.str, src:sub(i, j)); i = j + 1
            elseif c == "[" and src:match("^%[=*%[", i) then
                local lvl = src:match("^%[(=*)%[", i)
                local _, f = src:find("]" .. lvl .. "]", i, true)
                local e = f or n
                add(HC.str, src:sub(i, e)); i = e + 1
            elseif c:match("%d") then
                local num = src:match("^0[xX]%x+", i) or src:match("^%d+%.?%d*", i)
                add(HC.num, num); i = i + #num
            elseif c:match("[%a_]") then
                local id = src:match("^[%a_][%w_]*", i)
                local col = KW[id] and HC.kw or (BI[id] and HC.bi) or (src:sub(i + #id, i + #id) == "(" and HC.fn) or nil
                add(col, id); i = i + #id
            else
                local runStr = src:match("^[^%w_\"'%-%[]+", i)
                if runStr then add(nil, runStr); i = i + #runStr else add(nil, c); i = i + 1 end
            end
        end
        return table.concat(out)
    end

    -- thanh tab script
    local tabBar = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Parent = pEditor })
    local tabScroll = new("ScrollingFrame", {
        Size = UDim2.new(1, -44, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = tabBar,
    })
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = tabScroll })
    local addBtn = ibtn(tabBar, "plus", "", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(36, 30), IconSize = 16 }, nil, true)

    -- vùng soạn thảo
    local edWrap = new("Frame", { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -94), BackgroundColor3 = C.bg, ClipsDescendants = true, Parent = pEditor })
    round(edWrap, 14); stroke(edWrap, WHITE, 1, 0.88)
    local lnFrame = new("Frame", { Size = UDim2.new(0, 34, 1, 0), BackgroundColor3 = Color3.fromRGB(13, 13, 17), BorderSizePixel = 0, ClipsDescendants = true, Parent = edWrap })
    local lnLabel = label(lnFrame, "1", {
        Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Font = F.Code, TextSize = Config.FontSize, TextColor3 = C.sub, TextXAlignment = XA.Right, TextYAlignment = Enum.TextYAlignment.Top,
    })
    local edScroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -38, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.btnH, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.XY,
        ScrollingDirection = Enum.ScrollingDirection.XY, Parent = edWrap,
    })
    local hl = new("TextLabel", {
        Position = UDim2.fromOffset(6, 6), Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1,
        RichText = true, Text = "", Font = F.Code, TextSize = Config.FontSize, TextColor3 = C.text, TextWrapped = false,
        TextXAlignment = XA.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = edScroll,
    })
    local editor = new("TextBox", {
        Position = UDim2.fromOffset(6, 6), Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1,
        MultiLine = true, ClearTextOnFocus = false, TextWrapped = false, Text = "", Font = F.Code, TextSize = Config.FontSize,
        TextColor3 = C.text, PlaceholderText = T("ed.placeholder"), PlaceholderColor3 = C.sub,
        TextXAlignment = XA.Left, TextYAlignment = Enum.TextYAlignment.Top, TextTransparency = 1, Parent = edScroll,
    })
    new("UISizeConstraint", { MinSize = Vector2.new(300, 200), Parent = editor })
    ph(editor, "ed.placeholder")
    edScroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
        lnLabel.Position = UDim2.fromOffset(0, 6 - edScroll.CanvasPosition.Y)
    end)
    local statusLbl = label(pEditor, "", { Position = UDim2.new(0, 2, 1, -50), Size = UDim2.new(1, -112, 0, 12), TextSize = 10, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd })
    local posLbl = label(pEditor, "", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 1, -50), Size = UDim2.fromOffset(106, 12), TextSize = 10, TextColor3 = C.sub, TextXAlignment = XA.Right })

    local function findTab(id)
        for i, t in ipairs(Tabs.list) do if t.id == id then return t, i end end
    end
    local function curTab() return findTab(Tabs.active) or Tabs.list[1] end

    local loadingText = false
    local function refreshEditor()
        local t = editor.Text
        local useHL = Config.Highlight and #t <= 30000
        hl.Visible = useHL
        editor.TextTransparency = useHL and 1 or 0
        if useHL then hl.Text = highlight(t) end
        local _, nl = t:gsub("\n", "")
        nl = math.min(nl + 1, 6000)
        local nums = table.create(nl)
        for i = 1, nl do nums[i] = i end
        lnLabel.Text = table.concat(nums, "\n")
        local tb = curTab()
        statusLbl.Text = T("ed.status", tb and tb.name or "", nl, #t) .. (Config.AutoSave and T("ed.autosave") or "")
    end

    local renderTabs
    local function switchTab(id)
        local old = curTab()
        if old then old.text = editor.Text end
        Tabs.active = id
        local tb = curTab()
        loadingText = true
        editor.Text = tb.text or ""
        loadingText = false
        edScroll.CanvasPosition = Vector2.new(0, 0)
        refreshEditor()
        renderTabs()
        saveScripts()
    end
    -- lịch sử Undo / Redo (theo từng mục script)
    local hist, snapToken = {}, 0
    local function ensureH(tb)
        if not hist[tb.id] then hist[tb.id] = { s = { tb.text or "" }, i = 1 } end
        return hist[tb.id]
    end
    local function pushSnap(tb)
        local h = ensureH(tb)
        local txt = editor.Text
        if txt == h.s[h.i] then return end
        for j = #h.s, h.i + 1, -1 do h.s[j] = nil end
        h.s[#h.s + 1] = txt
        if #h.s > 80 then table.remove(h.s, 1) end
        h.i = #h.s
    end
    local function applyText(txt)
        loadingText = true
        editor.Text = txt
        loadingText = false
        local tb = curTab()
        if tb then tb.text = txt end
        refreshEditor(); saveScripts()
    end
    local function undo()
        local tb = curTab(); if not tb then return end
        snapToken = snapToken + 1
        pushSnap(tb)
        local h = ensureH(tb)
        if h.i > 1 then h.i = h.i - 1; applyText(h.s[h.i]) end
    end
    local function redo()
        local tb = curTab(); if not tb then return end
        snapToken = snapToken + 1
        local h = ensureH(tb)
        if h.i < #h.s then h.i = h.i + 1; applyText(h.s[h.i]) end
    end
    editor:GetPropertyChangedSignal("Text"):Connect(function()
        if loadingText then return end
        local tb = curTab()
        if tb then
            ensureH(tb)
            tb.text = editor.Text
            snapToken = snapToken + 1
            local my, id = snapToken, tb.id
            task.delay(0.6, function()
                if my ~= snapToken then return end
                local cur = curTab()
                if cur and cur.id == id then pushSnap(cur) end
            end)
        end
        refreshEditor()
        saveScripts()
    end)
    -- vị trí con trỏ (dòng / cột)
    local function updatePos()
        local cp = editor.CursorPosition
        if cp < 1 then posLbl.Text = "" return end
        local before = editor.Text:sub(1, cp - 1)
        local _, nl = before:gsub("\n", "")
        local lastNl = before:match(".*()\n")
        posLbl.Text = T("ed.pos", nl + 1, #before - (lastNl or 0) + 1)
    end
    editor:GetPropertyChangedSignal("CursorPosition"):Connect(updatePos)
    reg(updatePos, posLbl)

    -- tên mặc định: số nhỏ nhất chưa dùng (xóa "Script 2" -> tạo mới sẽ lại là "Script 2")
    local function nextName()
        local used = {}
        for _, tb in ipairs(Tabs.list) do
            local n = tostring(tb.name or ""):match("^Script (%d+)$")
            if n then used[tonumber(n)] = true end
        end
        local n = 1
        while used[n] do n = n + 1 end
        return "Script " .. n
    end
    local function newTab(name, text)
        Tabs.counter = Tabs.counter + 1
        local t = { id = Tabs.counter, name = name or nextName(), text = text or "" }
        table.insert(Tabs.list, t)
        switchTab(t.id)
        task.defer(function() tabScroll.CanvasPosition = Vector2.new(99999, 0) end)
        return t
    end
    local function closeTab(id)
        local _, idx = findTab(id)
        if not idx then return end
        table.remove(Tabs.list, idx)
        if #Tabs.list == 0 then
            Tabs.counter = Tabs.counter + 1
            table.insert(Tabs.list, { id = Tabs.counter, name = nextName(), text = "" })
        end
        local nxt = Tabs.list[math.min(idx, #Tabs.list)]
        Tabs.active = nxt.id
        loadingText = true
        editor.Text = nxt.text or ""
        loadingText = false
        refreshEditor(); renderTabs(); saveScripts()
    end

    function renderTabs()
        for _, c in ipairs(tabScroll:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        for i, t in ipairs(Tabs.list) do
            local active = (t.id == Tabs.active)
            local b = new("TextButton", {
                AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 30), LayoutOrder = i,
                BackgroundColor3 = active and Color3.fromRGB(48, 48, 58) or C.el, Text = "", AutoButtonColor = false, Parent = tabScroll,
            })
            round(b, 10)
            stroke(b, WHITE, 1, active and 0.75 or 0.93)
            new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = b })
            pad(b, 10, 0, 4, 0)
            if active then
                local dot = new("Frame", { LayoutOrder = 0, Size = UDim2.fromOffset(6, 6), BackgroundColor3 = Config.Accent, BorderSizePixel = 0, Parent = b })
                new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = dot })
            end
            local nm = #t.name > 14 and (t.name:sub(1, 13) .. "…") or t.name
            new("TextLabel", {
                LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), BackgroundTransparency = 1, Text = nm,
                TextColor3 = active and C.text or C.sub, Font = active and F.GothamBold or F.GothamMedium, TextSize = 12, Parent = b,
            })
            local x = new("TextButton", { LayoutOrder = 2, Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, Text = "", Parent = b })
            local _, setX = Icon(x, "x", 12, C.sub, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0) })
            x.MouseEnter:Connect(function() setX(C.red, 0.1) end)
            x.MouseLeave:Connect(function() setX(C.sub, 0.1) end)
            b.Activated:Connect(function() if t.id ~= Tabs.active then switchTab(t.id) end end)
            x.Activated:Connect(function()
                local cur = findTab(t.id)
                if cur and (t.id == Tabs.active and editor.Text or cur.text or "") ~= "" then
                    dialog({ title = T("dlg.closetab"), msg = T("dlg.closetabmsg", t.name), okText = T("dlg.delete"), onOk = function() closeTab(t.id) end })
                else
                    closeTab(t.id)
                end
            end)
        end
    end

    addBtn.Activated:Connect(function() newTab(); toast(T("ed.newtab"), "ok") end)

    -- thanh công cụ
    local tool = new("ScrollingFrame", {
        Position = UDim2.new(0, 0, 1, -34), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
        ScrollingDirection = Enum.ScrollingDirection.X, Parent = pEditor,
    })
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = tool })
    local function tbtn(icon, text, cb, primary)
        return ibtn(tool, icon, text, { Size = nil }, cb, primary)
    end
    tbtn("play", "~tool.execute", function()
        local t = curTab()
        local ok, err = run(editor.Text, t and t.name)
        if ok then toast(t and t.name or T("ed.ran"), "ok", T("nt.exec")) else toast(err, "err", T("nt.execfail")) end
    end, true)
    tbtn("undo", "", undo)
    tbtn("redo", "", redo)
    tbtn("trash", "~tool.clear", function() editor.Text = ""; toast(T("ed.cleared")) end)
    tbtn("copy", "~tool.copy", function()
        if copy(editor.Text) then toast(T("ed.copied"), "ok", T("nt.copied")) else toast(T("ed.noclip"), "err") end
    end)
    tbtn("clipboard", "~tool.paste", function()
        if getclipboard then editor.Text = getclipboard(); toast(T("ed.pasted"), "ok") else toast(T("ed.nogetclip"), "err") end
    end)
    tbtn("edit", "~tool.rename", function()
        local t = curTab()
        dialog({ title = T("dlg.rename"), input = t.name, placeholder = T("dlg.name"), onOk = function(v)
            v = v:gsub("^%s+", ""):gsub("%s+$", "")
            if v ~= "" then t.name = v; renderTabs(); refreshEditor(); saveScripts() end
        end })
    end)
    tbtn("save", "~tool.save", function()
        if not canFS then toast(T("ed.nowrite"), "err") return end
        local t = curTab()
        local safe = t.name:gsub("[^%w_%-%. ]", "_")
        pcall(writefile, FOLDER .. "/" .. safe .. ".lua", editor.Text)
        toast(T("ed.saved", FOLDER .. "/" .. safe .. ".lua"), "ok", T("nt.saved"))
    end)

    -- API chia sẻ
    updatePos()
    Ed.newTab = newTab
    Ed.switchTab = switchTab
    Ed.refresh = refreshEditor
    function Ed.init()
        loadingText = true
        editor.Text = curTab().text or ""
        loadingText = false
        refreshEditor(); renderTabs()
    end
    function Ed.applyFont()
        hl.TextSize = Config.FontSize; editor.TextSize = Config.FontSize; lnLabel.TextSize = Config.FontSize
    end
    function Ed.applyLineNumbers()
        lnFrame.Visible = Config.LineNumbers
        edScroll.Position = UDim2.fromOffset(Config.LineNumbers and 38 or 0, 0)
        edScroll.Size = UDim2.new(1, Config.LineNumbers and -38 or 0, 1, 0)
    end
end

-- ======================================================================
-- CONSOLE (tab riêng): Output + Input + log Roblox (không cần mở F9)
-- ======================================================================
do
    local hexc, esc = Ed.hexc, Ed.esc
    local LogService = game:GetService("LogService")

    local panel = new("Frame", { Name = "Console", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(11, 11, 15), Parent = pConsole })
    round(panel, 14); stroke(panel, WHITE, 1, 0.88)

    local hdr = new("ScrollingFrame", {
        Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 30), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
        ScrollingDirection = Enum.ScrollingDirection.X, Parent = panel,
    })
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = hdr })

    local logScroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(8, 76), Size = UDim2.new(1, -16, 1, -76 - 42), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.btnH, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, Parent = panel,
    })
    new("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder, Parent = logScroll })
    local sBar = new("Frame", { Position = UDim2.fromOffset(8, 42), Size = UDim2.new(1, -16, 0, 28), BackgroundColor3 = C.bg, Parent = panel })
    round(sBar, 9); stroke(sBar, WHITE, 1, 0.9)
    Icon(sBar, "search", 14, C.sub, { Position = UDim2.fromOffset(8, 7) })
    local qBox = new("TextBox", {
        Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -56, 1, 0), BackgroundTransparency = 1, Text = "",
        PlaceholderText = T("con.search"), PlaceholderColor3 = C.sub, TextColor3 = C.text, Font = F.Code, TextSize = 12,
        ClearTextOnFocus = false, TextXAlignment = XA.Left, Parent = sBar,
    })
    ph(qBox, "con.search")
    local qClear = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false, Visible = false, Parent = sBar,
    })
    Icon(qClear, "x", 12, C.sub, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0) })
    local emptyLbl = label(panel, "~con.empty", {
        Position = UDim2.fromOffset(20, 76), Size = UDim2.new(1, -40, 1, -76 - 42), TextSize = 11, TextColor3 = C.sub,
        TextWrapped = true, TextXAlignment = XA.Center,
    })

    -- ----- dữ liệu log -----
    local logs, seqN, pending, vis = {}, 0, {}, {}
    local MAXLOG, MAXVIS = 500, 250
    local filter, stick, countsDirty = "all", true, false
    local query, paused = "", false
    local counts = { warn = 0, error = 0 }
    local COL = {
        print = C.text, info = C.blue, warn = C.amber, error = C.red,
        exec = Color3.fromRGB(190, 160, 255), result = C.green,
    }
    local function passes(e)
        local k = e.k
        if query ~= "" and not e.t:lower():find(query, 1, true) then return false end
        if filter == "all" then return true end
        if filter == "warn" then return k == "warn" end
        if filter == "error" then return k == "error" end
        return k ~= "warn" and k ~= "error"
    end
    local function fmtLine(e)
        local col = (e.k == "in") and Config.Accent or COL[e.k] or C.text
        return '<font color="#5C6070">' .. os.date("%H:%M:%S", e.ts) .. '</font>  <font color="' .. hexc(col) .. '">' .. esc(e.t) .. "</font>"
            .. ((e.c or 1) > 1 and ('  <font color="#8A8FA3">x' .. e.c .. "</font>") or "")
    end
    local function makeLine(e)
        local l = new("TextButton", {
            LayoutOrder = e.n, Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
            AutoButtonColor = false, RichText = true, TextWrapped = true, Font = F.Code, TextSize = 12, TextColor3 = C.text,
            TextXAlignment = XA.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = fmtLine(e), Parent = logScroll,
        })
        l.Activated:Connect(function()
            if copy(e.t) then toast(T("con.linecopied"), "ok", T("nt.copied")) else toast(T("ed.noclip"), "err") end
        end)
        e.lbl = l
        vis[#vis + 1] = l
        if #vis > MAXVIS then table.remove(vis, 1):Destroy() end
    end
    local function rerender()
        for _, l in ipairs(vis) do l:Destroy() end
        for _, e in ipairs(logs) do e.lbl = nil end
        vis, pending = {}, {}
        local list = {}
        for _, e in ipairs(logs) do if passes(e) then list[#list + 1] = e end end
        for i = math.max(1, #list - MAXVIS + 1), #list do makeLine(list[i]) end
        emptyLbl.Visible = (#vis == 0)
    end
    local function push(k, text, ts)
        text = tostring(text)
        if #text > 1500 then text = text:sub(1, 1500) .. "…" end
        local last = logs[#logs]
        if last and last.t == text and last.k == k and (k == "print" or k == "warn" or k == "error" or k == "info") then
            last.c = (last.c or 1) + 1
            last.ts = ts or os.time()
            if k == "warn" or k == "error" then counts[k] = counts[k] + 1; countsDirty = true end
            if last.lbl then last.lbl.Text = fmtLine(last) end
            return
        end
        seqN = seqN + 1
        local e = { k = k, t = text, ts = ts or os.time(), n = seqN, c = 1 }
        logs[#logs + 1] = e
        if #logs > MAXLOG then table.remove(logs, 1) end
        if k == "warn" or k == "error" then counts[k] = counts[k] + 1; countsDirty = true end
        if not paused and passes(e) then
            pending[#pending + 1] = e
            if #pending > 600 then for _ = 1, 300 do table.remove(pending, 1) end end
        end
    end
    logHook = function(k, t) push(k, t) end
    Ed.log = push

    -- ----- bộ lọc -----
    local pills = {}
    local setFilter
    local function pillText(key, n)
        return T(key) .. ((n and n > 0) and ("  " .. (n > 99 and "99+" or tostring(n))) or "")
    end
    local function refreshPills()
        for id, p in pairs(pills) do
            local on = (id == filter)
            p.b.Text = pillText(p.key, p.cnt and counts[p.cnt] or nil)
            p.b.BackgroundColor3 = on and Config.Accent or C.btn
            p.b.TextColor3 = on and C.dark or C.sub
        end
    end
    local function mkPill(id, key, cnt, order)
        local b = new("TextButton", {
            AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 26), LayoutOrder = order, AutoButtonColor = false,
            Text = "", Font = F.GothamBold, TextSize = 11, BackgroundColor3 = C.btn, Parent = hdr,
        })
        round(b, 13); pad(b, 11, 0, 11, 0)
        b.Activated:Connect(function() setFilter(id) end)
        pills[id] = { b = b, key = key, cnt = cnt }
    end
    setFilter = function(id)
        filter = id
        refreshPills()
        rerender()
    end
    mkPill("all", "con.f.all", nil, 1)
    mkPill("print", "con.f.out", nil, 2)
    mkPill("warn", "con.f.warn", "warn", 3)
    mkPill("error", "con.f.err", "error", 4)
    reg(refreshPills, panel)
    bindAccent(refreshPills)

    local function hbtn(icon, order, cb)
        return ibtn(hdr, icon, "", { Size = UDim2.fromOffset(28, 28), IconSize = 14, LayoutOrder = order }, cb)
    end
    hbtn("trash", 5, function()
        logs, pending = {}, {}
        counts.warn, counts.error = 0, 0
        refreshPills(); rerender()
    end)
    hbtn("copy", 6, function()
        local out = {}
        for _, e in ipairs(logs) do
            if passes(e) then out[#out + 1] = "[" .. os.date("%H:%M:%S", e.ts) .. "] " .. e.t .. ((e.c or 1) > 1 and ("  x" .. e.c) or "") end
        end
        if copy(table.concat(out, "\n")) then toast(T("con.copied"), "ok", T("nt.copied")) else toast(T("ed.noclip"), "err") end
    end)
    local function scrollBottom()
        logScroll.CanvasPosition = Vector2.new(0, math.max(0, logScroll.AbsoluteCanvasSize.Y - logScroll.AbsoluteWindowSize.Y))
    end
    local asIc
    local function paintAS() if asIc then asIc(stick and Config.Accent or C.sub, 0.15) end end
    local _
    _, asIc = hbtn("down", 7, function()
        stick = not stick
        paintAS()
        if stick then scrollBottom() end
    end)
    bindAccent(paintAS)

    local pauseB = new("TextButton", {
        AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 26), LayoutOrder = 8, AutoButtonColor = false,
        Text = "", Font = F.GothamBold, TextSize = 11, BackgroundColor3 = C.btn, Parent = hdr,
    })
    round(pauseB, 13); pad(pauseB, 11, 0, 11, 0)
    local function paintPause()
        pauseB.Text = T(paused and "con.resume" or "con.pause")
        pauseB.BackgroundColor3 = paused and C.amber or C.btn
        pauseB.TextColor3 = paused and C.dark or C.sub
    end
    pauseB.Activated:Connect(function()
        paused = not paused
        paintPause()
        if not paused then rerender() end
    end)
    reg(paintPause, pauseB)
    paintPause()

    qBox:GetPropertyChangedSignal("Text"):Connect(function()
        query = qBox.Text:lower()
        qClear.Visible = (query ~= "")
        rerender()
    end)
    qClear.Activated:Connect(function() qBox.Text = "" end)

    logScroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function() if stick then scrollBottom() end end)

    -- ----- nhận log Roblox (thay F9) -----
    local MT = Enum.MessageType
    local function mapType(mt)
        if mt == MT.MessageWarning then return "warn" end
        if mt == MT.MessageError then return "error" end
        if mt == MT.MessageInfo then return "info" end
        return "print"
    end
    pcall(function()
        local h = LogService:GetLogHistory()
        for i = math.max(1, #h - 79), #h do push(mapType(h[i].messageType), h[i].message, h[i].timestamp) end
    end)
    gbind(LogService.MessageOut, function(msg, mt) push(mapType(mt), msg) end)
    gbind(RunService.Heartbeat, function()
        if #pending == 0 and not countsDirty then return end
        if not pConsole.Visible then pending = {} return end
        for _ = 1, math.min(#pending, 30) do makeLine(table.remove(pending, 1)) end
        emptyLbl.Visible = (#vis == 0)
        if countsDirty then countsDirty = false; refreshPills() end
    end)

    -- ----- ô nhập lệnh -----
    local inBar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 32), BackgroundColor3 = C.bg, Parent = panel })
    round(inBar, 10); stroke(inBar, WHITE, 1, 0.9)
    label(inBar, ">", { Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(12, 32), Font = F.GothamBold, TextSize = 14, TextColor3 = Config.Accent })
    local inBox = new("TextBox", {
        Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -24 - 96, 1, 0), BackgroundTransparency = 1, Text = "",
        PlaceholderText = T("con.placeholder"), PlaceholderColor3 = C.sub, TextColor3 = C.text, Font = F.Code, TextSize = 12,
        ClearTextOnFocus = false, TextXAlignment = XA.Left, Parent = inBar,
    })
    ph(inBox, "con.placeholder")
    local ibHist, ibIdx = {}, 0
    local function runInput(src)
        push("in", "> " .. src)
        if not loadstring then push("error", T("err.noloadstring")) return end
        local f = loadstring("return " .. src)
        local isExpr = f ~= nil
        if not f then
            local err
            f, err = loadstring(src)
            if not f then push("error", T("err.syntax", tostring(err))) return end
        end
        task.spawn(function()
            local res = table.pack(pcall(f))
            if not res[1] then
                push("error", tostring(res[2]))
            elseif isExpr and res.n > 1 then
                local o = {}
                for i = 2, res.n do o[#o + 1] = tostring(res[i]) end
                push("result", "= " .. table.concat(o, "   "))
            end
        end)
    end
    local function submit()
        local src = inBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
        if src == "" then return end
        inBox.Text = ""
        ibHist[#ibHist + 1] = src
        if #ibHist > 50 then table.remove(ibHist, 1) end
        ibIdx = 0
        runInput(src)
        task.defer(function() inBox:CaptureFocus() end)
    end
    local function histStep(d)
        if #ibHist == 0 then return end
        ibIdx = math.clamp(ibIdx + d, 0, #ibHist)
        inBox.Text = (ibIdx == 0) and "" or ibHist[#ibHist - ibIdx + 1]
    end
    ibtn(inBar, "up", "", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -64, 0.5, 0), Size = UDim2.fromOffset(26, 26), IconSize = 13 }, function() histStep(1) end)
    ibtn(inBar, "down", "", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -34, 0.5, 0), Size = UDim2.fromOffset(26, 26), IconSize = 13 }, function() histStep(-1) end)
    ibtn(inBar, "send", "", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(28, 26), IconSize = 13 }, submit, true)
    inBox.FocusLost:Connect(function(enter) if enter then submit() end end)

    onShow.Console = function()
        refreshPills(); rerender()
    end
    paintAS()
    refreshPills()
end

-- ======================================================================
-- TÌM KIẾM (API ScriptBlox)
-- ======================================================================
step(0.7, "ld.search")
do
    local searchBar = new("Frame", { Size = UDim2.new(1, -8, 0, 40), BackgroundColor3 = C.el, Parent = pSearch })
    round(searchBar, 14); stroke(searchBar)
    Icon(searchBar, "search", 16, C.sub, { Position = UDim2.fromOffset(12, 12) })
    local sBox = new("TextBox", {
        Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -112, 1, 0), BackgroundTransparency = 1, Text = "",
        PlaceholderText = T("se.placeholder"), PlaceholderColor3 = C.sub, TextColor3 = C.text, Font = F.Gotham,
        TextSize = 13, ClearTextOnFocus = false, TextXAlignment = XA.Left, Parent = searchBar,
    })
    ph(sBox, "se.placeholder")
    local sBtn = button(searchBar, "~se.btn", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(62, 30) }, nil, true)

    local chipRow = new("ScrollingFrame", {
        Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, -8, 0, 30), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = pSearch,
    })
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = chipRow })
    local function chip(iconName, key, cb)
        local function measure(str)
            local ok, v = pcall(function() return TextService:GetTextSize(str, 11, F.GothamMedium, Vector2.new(300, 20)).X end)
            return math.ceil(ok and v or #str * 6.5)
        end
        local b = new("TextButton", {
            Size = UDim2.fromOffset(measure(T(key)) + 43, 28), BackgroundColor3 = C.el, Text = "", AutoButtonColor = false, Parent = chipRow,
        })
        round(b, 14); stroke(b)
        local _, setIc = Icon(b, iconName, 13, C.sub, { Position = UDim2.fromOffset(12, 8) })
        local tx = label(b, T(key), { Position = UDim2.fromOffset(31, 0), Size = UDim2.new(1, -36, 1, 0), TextColor3 = C.sub, Font = F.GothamMedium, TextSize = 11 })
        reg(function()
            local str = T(key)
            tx.Text = str
            b.Size = UDim2.fromOffset(measure(str) + 43, 28)
        end, b)
        local function set(a)
            tween(b, 0.18, { BackgroundColor3 = a and Config.Accent or C.el })
            tween(tx, 0.18, { TextColor3 = a and C.dark or C.sub })
            setIc(a and C.dark or C.sub, 0.18)
        end
        b.Activated:Connect(function() cb(set) end)
        return set
    end

    local sStatus = label(pSearch, "", { Position = UDim2.fromOffset(2, 82), Size = UDim2.new(1, -8, 0, 14), TextSize = 10, TextColor3 = C.sub })
    local statusFn = function() return "" end
    local function setStatus(fn) statusFn = fn; sStatus.Text = fn() end
    reg(function() sStatus.Text = statusFn() end, sStatus)
    local resList = new("ScrollingFrame", {
        Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 1, -100), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.btnH, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = pSearch,
    })
    new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = resList })
    local more = button(resList, "~se.more", { Size = UDim2.new(1, -8, 0, 36), LayoutOrder = 1000000, Visible = false })

    local state = { q = "", page = 1, loading = false, redo = false, order = 0, src = "latest", fFree = false, fVer = false, fNoKey = false, fUni = false }

    local function matches(c)
        return (not state.fFree or c:GetAttribute("free")) and (not state.fVer or c:GetAttribute("verified"))
            and (not state.fNoKey or c:GetAttribute("nokey")) and (not state.fUni or c:GetAttribute("universal"))
    end
    local function checkEmpty()
        if state.loading then return end
        for _, c in ipairs(resList:GetChildren()) do
            if c:IsA("Frame") and c.Visible then return end
        end
        setStatus(function() return T("se.empty") end)
    end
    local function applyFilter()
        for _, c in ipairs(resList:GetChildren()) do
            if c:IsA("Frame") then c.Visible = matches(c) and true or false end
        end
        checkEmpty()
    end
    local function fmtViews(v)
        v = tonumber(v) or 0
        if v >= 1000000 then return string.format("%.1fM", v / 1000000) end
        if v >= 1000 then return string.format("%.1fk", v / 1000) end
        return tostring(v)
    end

    -- ---------- ẢNH MINH HỌA (tải từ API -> lưu cache -> getcustomasset) ----------
    local getAsset = getcustomasset or getsynasset
    local IMG_DIR = FOLDER .. "/img"
    local imgCache, imgActive = {}, 0
    local function absUrl(pth)
        if type(pth) ~= "string" or pth == "" then return nil end
        if pth:sub(1, 4) == "http" then return pth end
        if pth:sub(1, 2) == "//" then return "https:" .. pth end
        return "https://scriptblox.com" .. (pth:sub(1, 1) == "/" and "" or "/") .. pth
    end
    local function hashStr(str)
        local h = 5381
        for i = 1, #str do h = (h * 33 + str:byte(i)) % 4294967296 end
        return string.format("%08x", h)
    end
    local function sniff(body)
        if body:sub(1, 4) == "\137PNG" then return "png" end
        if body:sub(1, 2) == "\255\216" then return "jpg" end
        return nil -- webp/gif... Roblox không hiển thị được
    end
    local function fetchImageRaw(url)
        local path
        for _, ext in ipairs({ "png", "jpg" }) do
            local p = IMG_DIR .. "/" .. hashStr(url) .. "." .. ext
            if isfile(p) then path = p break end
        end
        if not path then
            if not isfolder(IMG_DIR) then makefolder(IMG_DIR) end
            local body = httpGet(url)
            if type(body) ~= "string" or #body < 100 then return nil end
            local ext = sniff(body)
            if not ext then return nil end
            path = IMG_DIR .. "/" .. hashStr(url) .. "." .. ext
            writefile(path, body)
        end
        return getAsset(path)
    end
    local function fetchImage(url)
        if not url or not getAsset or not canFS then return nil end
        local c = imgCache[url]
        if c ~= nil then return c or nil end
        local ok, r = pcall(fetchImageRaw, url)
        imgCache[url] = (ok and r) or false
        return imgCache[url] or nil
    end
    local function placeIconUrl(id)
        id = tonumber(id)
        if not id then return nil end
        local ok, res = pcall(function()
            return HttpService:JSONDecode(httpGet(("https://thumbnails.roblox.com/v1/places/gameicons?placeIds=%d&returnPolicy=PlaceHolder&size=256x256&format=Png&isCircular=false"):format(math.floor(id))))
        end)
        local d = ok and res and res.data and res.data[1]
        return (d and d.state == "Completed" and d.imageUrl) or nil
    end
    local function loadCardImage(s, holder, pic, letter)
        task.spawn(function()
            while imgActive >= 3 do
                task.wait(0.15)
                if not holder.Parent then return end
            end
            imgActive = imgActive + 1
            local urls = {}
            local u1 = absUrl(s.image); if u1 then urls[#urls + 1] = u1 end
            local u2 = absUrl(s.game and s.game.imageUrl); if u2 then urls[#urls + 1] = u2 end
            local asset
            for _, u in ipairs(urls) do
                asset = fetchImage(u)
                if asset then break end
            end
            if not asset and s.game and s.game.gameId then
                asset = fetchImage(placeIconUrl(s.game.gameId))
            end
            imgActive = imgActive - 1
            if asset and holder.Parent then
                pic.Image = asset
                tween(pic, 0.3, { ImageTransparency = 0 })
                tween(letter, 0.3, { TextTransparency = 1 })
            end
        end)
    end

    function Ed.clearImgCache() for k in pairs(imgCache) do imgCache[k] = nil end end

    -- ---------- CARD ----------
    local function addCard(s)
        state.order = state.order + 1
        local free = s.scriptType ~= "paid"
        local f = new("Frame", { Size = UDim2.new(1, -8, 0, 112), BackgroundColor3 = C.el, LayoutOrder = state.order, Parent = resList })
        round(f, 14); stroke(f)
        f:SetAttribute("free", free)
        f:SetAttribute("verified", s.verified and true or false)
        f:SetAttribute("nokey", not s.key)
        local gname = (s.game and s.game.name) or "Universal"
        f:SetAttribute("universal", (s.isUniversal or not (s.game and s.game.name)) and true or false)

        -- ảnh minh họa (placeholder chữ cái -> ảnh mờ dần hiện ra)
        local holder = new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(92, 92), BackgroundColor3 = WHITE, ClipsDescendants = true, Parent = f })
        round(holder, 12)
        gradient(holder, Color3.fromRGB(72, 72, 86), Color3.fromRGB(28, 28, 34), 135)
        local letter = label(holder, string.upper(gname:sub(1, 1)), { Size = UDim2.new(1, 0, 1, 0), TextXAlignment = XA.Center, Font = F.GothamBlack, TextSize = 34 })
        local pic = new("ImageLabel", {
            Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop,
            Image = "", ImageTransparency = 1, ZIndex = 2, Parent = holder,
        })
        loadCardImage(s, holder, pic, letter)

        local tx = 114
        label(f, tostring(s.title or T("se.untitled")), { Position = UDim2.fromOffset(tx, 10), Size = UDim2.new(1, -(tx + 12), 0, 18), Font = F.GothamBold, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd })
        local vl = label(f, gname .. "  •  " .. T("se.views", fmtViews(s.views)), { Position = UDim2.fromOffset(tx, 29), Size = UDim2.new(1, -(tx + 12), 0, 14), TextSize = 11, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd })
        reg(function() vl.Text = gname .. "  •  " .. T("se.views", fmtViews(s.views)) end, vl)
        local tags = (free and ('<font color="' .. Ed.hexc(C.green) .. '">FREE</font>') or ('<font color="' .. Ed.hexc(C.red) .. '">PAID</font>'))
        if s.verified then tags = tags .. '   <font color="#8CC8FF">VERIFIED</font>' end
        if s.key then tags = tags .. '   <font color="#FFC878">KEY</font>' end
        label(f, tags, { Position = UDim2.fromOffset(tx, 46), Size = UDim2.new(1, -(tx + 12), 0, 14), TextSize = 10, Font = F.GothamBold, RichText = true })

        local src = type(s.script) == "string" and s.script or ""
        local title = tostring(s.title or "Script")
        local busy = false
        -- một số kết quả API không kèm mã nguồn -> tải riêng theo slug
        local function getSrc()
            if src:gsub("%s", "") ~= "" then return src end
            if not s.slug then return nil end
            toast(T("se.fetching"), "info")
            local ok, res = pcall(function() return HttpService:JSONDecode(httpGet(Config.Api .. tostring(s.slug))) end)
            if ok and type(res) == "table" then
                local c = res.script or res.result
                if type(c) == "table" then c = c.script or (type(c.result) == "table" and c.result.script) end
                if type(c) == "table" then c = c.script end
                if type(c) == "string" and c:gsub("%s", "") ~= "" then src = c return src end
            end
            return nil
        end
        local row = new("Frame", { Position = UDim2.fromOffset(tx, 70), Size = UDim2.new(1, -(tx + 12), 0, 32), BackgroundTransparency = 1, Parent = f })
        new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
        ibtn(row, "play", "~tool.execute", { LayoutOrder = 1, IconSize = 14 }, function()
            if busy then return end
            busy = true
            local code = getSrc()
            if not code then
                toast(T("se.noscript"), "err", T("nt.execfail"))
            else
                local ok, err = run(code, title)
                if ok then toast(title, "ok", T("nt.exec")) else toast(err, "err", T("nt.execfail")) end
            end
            busy = false
        end, true)
        ibtn(row, "edit", "", { LayoutOrder = 2, IconSize = 15 }, function()
            local code = getSrc()
            if not code then toast(T("se.noscript"), "err") return end
            Ed.newTab(title, code); showTab("Editor"); toast(T("se.opened"), "ok")
        end)
        ibtn(row, "copy", "", { LayoutOrder = 3, IconSize = 15 }, function()
            local code = getSrc()
            if not code then toast(T("se.noscript"), "err") return end
            if copy(code) then toast(T("se.copied"), "ok", T("nt.copied")) else toast(T("ed.noclip"), "err") end
        end)
        f.Visible = matches(f) and true or false
    end

    -- ---------- TẢI DỮ LIỆU ----------
    local function extraParams()
        local t = {}
        if state.fFree then t[#t + 1] = "mode=free" end
        if state.fVer then t[#t + 1] = "verified=1" end
        if state.fNoKey then t[#t + 1] = "key=0" end
        if state.fUni then t[#t + 1] = "universal=1" end
        if state.src == "top" then t[#t + 1] = "sortBy=views&order=desc" end
        return #t > 0 and ("&" .. table.concat(t, "&")) or ""
    end

    local function loadScripts(reset)
        if state.loading then
            if reset then state.redo = true end
            return
        end
        state.loading = true
        if reset then
            state.page, state.order = 1, 0
            for _, c in ipairs(resList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
        end
        more.Visible = false
        setStatus(function() return T("se.loading") end)
        task.spawn(function()
            local url
            if state.q ~= "" then
                url = ("%ssearch?q=%s&page=%d&max=20%s"):format(Config.Api, HttpService:UrlEncode(state.q), state.page, extraParams())
            elseif state.src == "trending" then
                url = Config.Api .. "trending"
            else
                url = ("%sfetch?page=%d&max=20%s"):format(Config.Api, state.page, extraParams())
            end
            local ok, res = pcall(function() return HttpService:JSONDecode(httpGet(url)) end)
            local arr = ok and res and res.result and (res.result.scripts or res.result)
            if type(arr) == "table" and (res.result.scripts or #arr > 0) then
                if state.src == "top" then
                    table.sort(arr, function(x, y) return (tonumber(x.views) or 0) > (tonumber(y.views) or 0) end)
                end
                for _, sc in ipairs(arr) do addCard(sc) end
                local q, srcName, pageNo, cnt = state.q, state.src, state.page, #arr
                setStatus(function()
                    local head = (q ~= "" and T("se.results", q)) or (srcName == "trending" and T("se.head.trending")) or (srcName == "top" and T("se.head.top")) or T("se.head.latest")
                    return T("se.info", head, pageNo, cnt)
                end)
                more.Visible = (state.q ~= "" or state.src ~= "trending") and #arr >= 20
            else
                setStatus(function() return T("se.fail") end)
            end
            state.loading = false
            if state.redo then
                state.redo = false
                loadScripts(true)
            else
                checkEmpty()
            end
        end)
    end
    more.Activated:Connect(function() state.page = state.page + 1; loadScripts(false) end)

    local setLatest, setTrend, setTop, setFree, setVer, setNoKey, setUni
    local function setSrc(src)
        state.src = src
        setLatest(src == "latest"); setTrend(src == "trending"); setTop(src == "top")
    end
    local function doSearch() state.q = sBox.Text; loadScripts(true) end
    sBtn.Activated:Connect(doSearch)
    sBox.FocusLost:Connect(function(enter) if enter then doSearch() end end)
    setLatest = chip("zap", "chip.latest", function()
        state.q = ""; sBox.Text = ""; setSrc("latest"); loadScripts(true)
    end)
    setTrend = chip("flame", "chip.trending", function()
        state.q = ""; sBox.Text = ""; setSrc("trending"); loadScripts(true)
    end)
    setTop = chip("eye", "chip.top", function()
        state.q = sBox.Text; setSrc("top"); loadScripts(true)
    end)
    setFree = chip("check", "chip.free", function()
        state.fFree = not state.fFree; setFree(state.fFree); applyFilter(); loadScripts(true)
    end)
    setVer = chip("shield", "chip.verified", function()
        state.fVer = not state.fVer; setVer(state.fVer); applyFilter(); loadScripts(true)
    end)
    setNoKey = chip("key", "chip.nokey", function()
        state.fNoKey = not state.fNoKey; setNoKey(state.fNoKey); applyFilter(); loadScripts(true)
    end)
    setUni = chip("globe", "chip.universal", function()
        state.fUni = not state.fUni; setUni(state.fUni); applyFilter(); loadScripts(true)
    end)
    setLatest(true)
    local searchLoaded = false
    onShow.Search = function()
        if not searchLoaded then searchLoaded = true; loadScripts(true) end
    end
end

-- ======================================================================
-- SETTING
-- ======================================================================
step(0.88, "ld.settings")
do
    local setScroll = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.btnH, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = pSet,
    })
    new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = setScroll })
    pad(setScroll, 0, 2, 0, 8)
    local order = 0
    local function nextOrder() order = order + 1; return order end

    local function section(text, iconName)
        local h = new("Frame", { Size = UDim2.new(1, -8, 0, 22), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = setScroll })
        Icon(h, iconName, 14, C.sub, { Position = UDim2.fromOffset(2, 4) })
        label(h, text, { Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, -22, 1, 0), TextSize = 10, Font = F.GothamBold, TextColor3 = C.sub })
    end
    local function rowFrame(h)
        local r = new("Frame", { Size = UDim2.new(1, -8, 0, h), BackgroundColor3 = C.el, LayoutOrder = nextOrder(), Parent = setScroll })
        round(r, 14); stroke(r)
        return r
    end
    local function toggleRow(title, desc, def, cb)
        local r = rowFrame(52)
        label(r, title, { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -84, 0, 18), Font = F.GothamMedium })
        label(r, desc, { Position = UDim2.fromOffset(14, 27), Size = UDim2.new(1, -84, 0, 14), TextSize = 10, TextColor3 = C.sub })
        local sw = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(46, 26), Text = "", AutoButtonColor = false, BackgroundColor3 = C.btn, Parent = r })
        round(sw, 13)
        local knob = new("Frame", { Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = WHITE, Parent = sw })
        round(knob, 10)
        local on = def
        local function paint()
            tween(sw, 0.2, { BackgroundColor3 = on and Config.Accent or C.btn })
            tween(knob, 0.25, { Position = on and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3), BackgroundColor3 = on and C.dark or WHITE }, Enum.EasingStyle.Back)
        end
        paint()
        bindAccent(function() paint() end)
        sw.Activated:Connect(function() on = not on; paint(); cb(on) end)
    end
    local function sliderRow(title, min, max, def, fmt, cb)
        local r = rowFrame(58)
        label(r, title, { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(0.6, 0, 0, 18), Font = F.GothamMedium })
        local val = label(r, fmt:format(def), { Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.5, -14, 0, 18), TextXAlignment = XA.Right, TextColor3 = C.sub })
        local bar = new("Frame", { Position = UDim2.new(0, 14, 0, 36), Size = UDim2.new(1, -28, 0, 10), BackgroundColor3 = C.bg, Parent = r })
        round(bar, 5)
        local fill = new("Frame", { Size = UDim2.new((def - min) / (max - min), 0, 1, 0), BackgroundColor3 = Config.Accent, Parent = bar })
        round(fill, 5)
        bindAccent(function(c) fill.BackgroundColor3 = c end)
        local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = WHITE, Parent = fill })
        round(knob, 9)
        stroke(knob, Color3.new(0, 0, 0), 1, 0.6)
        local dragging = false
        local function setX(x)
            local a = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            fill.Size = UDim2.new(a, 0, 1, 0)
            local v = min + (max - min) * a
            val.Text = fmt:format(v)
            cb(v)
        end
        bar.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging = true; setScroll.ScrollingEnabled = false; setX(i.Position.X)
                tween(knob, 0.15, { Size = UDim2.fromOffset(24, 24) }, Enum.EasingStyle.Back)
            end
        end)
        gbind(UIS.InputChanged, function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then setX(i.Position.X) end
        end)
        gbind(UIS.InputEnded, function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                if dragging then
                    dragging = false; setScroll.ScrollingEnabled = true; saveSettings()
                    tween(knob, 0.15, { Size = UDim2.fromOffset(18, 18) })
                end
            end
        end)
    end

    local function applyTransparency()
        main.BackgroundTransparency = Config.Transparency
        sidebar.BackgroundTransparency = Config.Transparency
    end

    section("~sec.general", "globe")
    do
        local r = rowFrame(56)
        label(r, "~set.language", { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -230, 0, 18), Font = F.GothamMedium })
        label(r, "~set.languagedesc", { Position = UDim2.fromOffset(14, 27), Size = UDim2.new(1, -230, 0, 14), TextSize = 10, TextColor3 = C.sub })
        local seg = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(200, 34), BackgroundColor3 = C.bg, Parent = r })
        round(seg, 10); stroke(seg)
        local ind = new("Frame", { Position = UDim2.new(0, 3, 0, 3), Size = UDim2.new(0.5, -4, 1, -6), BackgroundColor3 = Config.Accent, Parent = seg })
        round(ind, 8)
        bindAccent(function(c) ind.BackgroundColor3 = c end)
        local opts = { { "en", "English" }, { "vi", "Tiếng Việt" } }
        local btns = {}
        local function paint(anim)
            for i, o in ipairs(opts) do
                local on = (Config.Language == o[1])
                tween(btns[i], anim and 0.2 or 0, { TextColor3 = on and C.dark or C.sub })
                if on then
                    tween(ind, anim and 0.28 or 0, { Position = UDim2.new((i - 1) * 0.5, i == 1 and 3 or 1, 0, 3) }, Enum.EasingStyle.Quint)
                end
            end
        end
        for i, o in ipairs(opts) do
            local bt = new("TextButton", {
                Position = UDim2.new((i - 1) * 0.5, 0, 0, 0), Size = UDim2.new(0.5, 0, 1, 0), BackgroundTransparency = 1,
                Text = o[2], Font = F.GothamBold, TextSize = 12, TextColor3 = C.sub, ZIndex = 2, AutoButtonColor = false, Parent = seg,
            })
            btns[i] = bt
            bt.Activated:Connect(function()
                if Config.Language == o[1] then return end
                setLanguage(o[1])
                paint(true)
                toast(T("lang.changed"), "ok")
            end)
        end
        paint(false)
    end

    toggleRow("~set.notif", "~set.notifdesc", Config.Toasts ~= false, function(v) Config.Toasts = v; saveSettings() end)

    section("~sec.appearance", "sparkle")
    do
        local r = rowFrame(118)
        label(r, "~set.glowcolor", { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 18), Font = F.GothamMedium })
        local cols = {
            Color3.fromRGB(240, 248, 255), -- trắng neon
            Color3.fromRGB(222, 32, 56),   -- đỏ đạm xe hơi
            Color3.fromRGB(0, 206, 158),   -- xanh ngọc bích
            Color3.fromRGB(255, 196, 40),  -- vàng gold
            Color3.fromRGB(136, 78, 248),  -- tím bóng đêm
            Color3.fromRGB(64, 210, 255),  -- xanh băng
            Color3.fromRGB(255, 92, 170),  -- hồng sakura
            Color3.fromRGB(255, 132, 52),  -- cam hoàng hôn
            Color3.fromRGB(170, 255, 70),  -- xanh chuối neon
            Color3.fromRGB(84, 120, 255),  -- xanh hoàng gia
        }
        local grid = new("Frame", { Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, 68), BackgroundTransparency = 1, Parent = r })
        new("UIGridLayout", { CellSize = UDim2.fromOffset(30, 30), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
        local sw = {}
        for i, col in ipairs(cols) do
            local cell = new("TextButton", { Text = "", BackgroundTransparency = 1, AutoButtonColor = false, LayoutOrder = i, Parent = grid })
            local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = col, Parent = cell })
            round(dot, 12)
            local st = stroke(dot, WHITE, 2, 0.75)
            local sc = new("UIScale", { Parent = dot })
            sw[#sw + 1] = { st = st, col = col, sc = sc }
            cell.Activated:Connect(function() setAccent(col); toast(T("set.glowchanged"), "ok") end)
            cell.MouseEnter:Connect(function() tween(sc, 0.12, { Scale = 1.15 }) end)
            cell.MouseLeave:Connect(function() tween(sc, 0.12, { Scale = 1 }) end)
        end
        bindAccent(function(c)
            for _, e in ipairs(sw) do e.st.Transparency = (e.col == c) and 0 or 0.75 end
        end)
    end
    sliderRow("~set.glowspeed", 1, 10, Config.GlowSpeed, "%.1f", function(v) Config.GlowSpeed = v end)
    sliderRow("~set.opacity", 0, 0.6, Config.Transparency, "%.2f", function(v) Config.Transparency = v; applyTransparency() end)
    sliderRow("~set.scale", 0.7, 1.2, Config.UIScale, "%.2fx", function(v) Config.UIScale = v; rootScale.Scale = v end)

    section("~sec.editor", "type")
    sliderRow("~set.fontsize", 10, 20, Config.FontSize, "%.0f", function(v) Config.FontSize = math.floor(v + 0.5); Ed.applyFont() end)
    toggleRow("~set.highlight", "~set.highlightdesc", Config.Highlight, function(v) Config.Highlight = v; Ed.refresh(); saveSettings() end)
    toggleRow("~set.linenums", "~set.linenumsdesc", Config.LineNumbers, function(v) Config.LineNumbers = v; Ed.applyLineNumbers(); saveSettings() end)
    toggleRow("~set.autosave", "~set.autosavedesc", Config.AutoSave, function(v)
        Config.AutoSave = v; saveSettings(); if v then saveScripts() end; Ed.refresh()
    end)

    section("~sec.controls", "keyboard")
    do
        local r = rowFrame(52)
        label(r, "~set.togglekey", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.5, 0, 1, 0), Font = F.GothamMedium })
        local kb = new("TextBox", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(110, 32),
            BackgroundColor3 = C.bg, Text = Config.ToggleKey.Name, TextColor3 = C.text, Font = F.GothamMedium, TextSize = 12,
            ClearTextOnFocus = false, Parent = r,
        })
        round(kb, 9); stroke(kb)
        kb.FocusLost:Connect(function()
            local ok, k = pcall(function() return Enum.KeyCode[kb.Text] end)
            if ok and k then Config.ToggleKey = k; saveSettings(); toast(T("set.newkey", k.Name), "ok")
            else kb.Text = Config.ToggleKey.Name; toast(T("set.badkey"), "err") end
        end)
    end

    section("~sec.system", "terminal")
    do
        local r = new("Frame", { Size = UDim2.new(1, -8, 0, 36), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = setScroll })
        new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = r })
        local bs = UDim2.new(1 / 3, -6, 1, 0)
        ibtn(r, "refresh", "~btn.rejoin", { Size = bs }, function()
            pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
        end)
        ibtn(r, "copy", "~btn.jobid", { Size = bs }, function()
            if copy(game.JobId) then toast(T("set.jobidcopied"), "ok") else toast(T("ed.noclip"), "err") end
        end)
        ibtn(r, "power", "~btn.unload", { Size = bs, TextColor3 = C.red }, function()
            dialog({ title = T("dlg.unload"), msg = T("dlg.unloadmsg", Config.Name), okText = T("btn.unload"), onOk = function() gui:Destroy() end })
        end)
    end
    do
        local r = new("Frame", { Size = UDim2.new(1, -8, 0, 36), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = setScroll })
        ibtn(r, "trash", "~btn.clearcache", { Size = UDim2.new(1, 0, 1, 0) }, function()
            if not (canFS and listfiles and delfile) then toast(T("set.nocache"), "err") return end
            local n = 0
            pcall(function()
                if isfolder(FOLDER .. "/img") then
                    for _, f in ipairs(listfiles(FOLDER .. "/img")) do
                        if pcall(delfile, f) then n = n + 1 end
                    end
                end
            end)
            if Ed.clearImgCache then Ed.clearImgCache() end
            toast(T("set.cachecleared", n), "ok")
        end)
    end
    local footer = label(setScroll, "", {
        Size = UDim2.new(1, -8, 0, 20), TextSize = 10, TextColor3 = C.sub, TextXAlignment = XA.Center, LayoutOrder = nextOrder(),
    })

    reg(function() footer.Text = T("set.footer", Config.Name, Config.Version, canFS and FOLDER or T("set.nofs")) end, footer)
    reg(function() if Ed.refresh then Ed.refresh() end end)
    Ed.applyTransparency = applyTransparency
end

-- ======================================================================
-- NÚT BẬT/TẮT (vuông bo góc + viền sáng chạy quanh)
-- ======================================================================
local toggle = new("TextButton", {
    Name = "Toggle", Text = "", BackgroundColor3 = WHITE, AutoButtonColor = false, Visible = false,
    Position = UDim2.new(0, 14, 0.5, -27), Size = UDim2.fromOffset(54, 54), Parent = gui,
})
round(toggle, 16)
gradient(toggle, Color3.fromRGB(30, 30, 38), Color3.fromRGB(8, 8, 10), 90)
glow(toggle, 2.6)
Icon(toggle, "logo", 28, WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0) })
local tglScale = new("UIScale", { Scale = 0, Parent = toggle })
local tglShadow = new("ImageLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 2), Size = UDim2.new(1, 24, 1, 24), BackgroundTransparency = 1,
    Image = "rbxassetid://6014261993", ImageColor3 = Config.Accent, ImageTransparency = 0.8, ScaleType = Enum.ScaleType.Slice,
    SliceCenter = Rect.new(49, 49, 450, 450), ZIndex = 0, Parent = toggle,
})
bindAccent(function(c) tglShadow.ImageColor3 = c end)
TweenService:Create(tglShadow, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = 0.6 }):Play()
toggle.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        tween(tglScale, 0.1, { Scale = 0.9 })
    end
end)
toggle.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        tween(tglScale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
    end
end)

local opened, openToken = false, 0
local function setOpen(v)
    opened = v
    openToken = openToken + 1
    local t = openToken
    if v then
        root.Visible = true
        rootScale.Scale = Config.UIScale * 0.9
        veil.BackgroundTransparency = 0.5
        shadow.ImageTransparency = 1
        tween(rootScale, 0.35, { Scale = Config.UIScale }, Enum.EasingStyle.Back)
        tween(veil, 0.3, { BackgroundTransparency = 1 })
        tween(shadow, 0.4, { ImageTransparency = 0.82 })
    else
        tween(rootScale, 0.2, { Scale = Config.UIScale * 0.92 })
        tween(veil, 0.2, { BackgroundTransparency = 0.5 })
        tween(shadow, 0.2, { ImageTransparency = 1 })
        task.delay(0.2, function()
            if t == openToken then root.Visible = false end
        end)
    end
end
draggable(toggle, toggle, function() setOpen(not opened) end)
btnMin.Activated:Connect(function() setOpen(false) end)
btnClose.Activated:Connect(function()
    dialog({ title = T("dlg.close", Config.Name), msg = T("dlg.closemsg"), okText = T("btn.close"), onOk = function()
        if Config.AutoSave then writeJson("scripts.json", Tabs) end
        gui:Destroy()
    end })
end)
gbind(UIS.InputBegan, function(i, gp)
    if not gp and i.KeyCode == Config.ToggleKey then setOpen(not opened) end
end)

-- ======================================================================
-- KHỞI ĐỘNG
-- ======================================================================
Ed.applyFont(); Ed.applyLineNumbers(); Ed.applyTransparency()
Ed.init()
step(0.97, "ld.done")
finishLoader()

toggle.Visible = true
tween(tglScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
showTab("Home")
setOpen(true)
toast(T("welcome", LP.DisplayName), "ok")
