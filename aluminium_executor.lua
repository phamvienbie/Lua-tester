--[[
    Roblox Aluminium Executor  v2.0  (Mobile UI)
    Đen trắng + viền ánh sáng chạy quanh
    Tabs: Home | Editor (nhiều mục script, nút +) | Tìm kiếm (ScriptBlox) | Setting
]]

-- ======================================================================
-- CẤU HÌNH
-- ======================================================================
local Config = {
    Name        = "Roblox Aluminium Executor",
    Version     = "v2.0",
    KeyExpireAt = os.time() + 7 * 24 * 3600, -- unix time, nil = vĩnh viễn
    KeyTotal    = 7 * 24 * 3600,             -- tổng thời hạn key (để vẽ thanh tiến trình)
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

local SAVE_KEYS = { "GlowSpeed", "Transparency", "UIScale", "FontSize", "Highlight", "LineNumbers", "AutoSave" }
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
    bg    = Color3.fromRGB(10, 10, 13),
    panel = Color3.fromRGB(17, 17, 21),
    el    = Color3.fromRGB(25, 25, 31),
    btn   = Color3.fromRGB(36, 36, 44),
    btnH  = Color3.fromRGB(56, 56, 66),
    text  = Color3.fromRGB(240, 240, 244),
    sub   = Color3.fromRGB(135, 135, 148),
    base  = Color3.fromRGB(28, 28, 32),
    red   = Color3.fromRGB(255, 100, 100),
    green = Color3.fromRGB(110, 240, 150),
    amber = Color3.fromRGB(255, 200, 100),
}
local F = Enum.Font
local XA = Enum.TextXAlignment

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
        Color = col or Color3.new(1, 1, 1), Thickness = th or 1, Transparency = tr or 0.92,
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
    local p = {
        BackgroundTransparency = 1, Text = text, TextColor3 = C.text, Font = F.Gotham,
        TextSize = 13, TextXAlignment = XA.Left, Parent = parent,
    }
    for k, v in pairs(props or {}) do p[k] = v end
    return new("TextLabel", p)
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
    pad(p, 8, 0, 8, 0)
    return p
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

-- Viền ánh sáng đen trắng chạy quanh
local function glow(parent, thickness)
    local st = new("UIStroke", {
        Thickness = thickness, Color = Color3.new(1, 1, 1),
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent,
    })
    local g = new("UIGradient", { Color = seq(Config.Accent), Parent = st })
    table.insert(glows, g)
    return st
end

local angle, fps = 0, 60
RunService.RenderStepped:Connect(function(dt)
    angle = (angle + dt * Config.GlowSpeed * 60) % 360
    for _, g in ipairs(glows) do g.Rotation = angle end
    fps = fps + (1 / math.max(dt, 1e-3) - fps) * 0.1
end)

local function button(parent, text, props, cb, primary)
    local base = primary and Config.Accent or C.btn
    local p = {
        Text = text, Font = F.GothamBold, TextSize = 12,
        TextColor3 = primary and Color3.fromRGB(10, 10, 10) or C.text,
        BackgroundColor3 = base, AutoButtonColor = false, Parent = parent,
    }
    for k, v in pairs(props or {}) do p[k] = v end
    local b = new("TextButton", p)
    round(b, 9)
    if not primary then stroke(b) end
    local sc = new("UIScale", { Parent = b })
    b.MouseEnter:Connect(function()
        tween(b, 0.12, { BackgroundColor3 = primary and base:Lerp(Color3.new(0, 0, 0), 0.15) or C.btnH })
    end)
    b.MouseLeave:Connect(function()
        tween(b, 0.12, { BackgroundColor3 = base }); tween(sc, 0.1, { Scale = 1 })
    end)
    b.MouseButton1Down:Connect(function() tween(sc, 0.08, { Scale = 0.95 }) end)
    b.MouseButton1Up:Connect(function() tween(sc, 0.1, { Scale = 1 }) end)
    if primary then bindAccent(function(c) base = c; b.BackgroundColor3 = c end) end
    if cb then b.Activated:Connect(cb) end
    return b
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
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startIn
            if d.Magnitude > 6 then moved = true end
            if moved then
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end)
end

local function run(src)
    if not loadstring then return false, "Executor không hỗ trợ loadstring" end
    local f, err = loadstring(src)
    if not f then return false, "Lỗi cú pháp: " .. tostring(err) end
    local ok, e = pcall(f)
    if not ok then return false, "Lỗi: " .. tostring(e) end
    return true
end

-- ======================================================================
-- GUI GỐC + KHUNG CHÍNH
-- ======================================================================
local parentGui = getParent()
for _, v in ipairs(parentGui:GetChildren()) do
    if v.Name == "AluminiumExecutor" then v:Destroy() end
end
local gui = new("ScreenGui", {
    Name = "AluminiumExecutor", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = parentGui,
})

local vp = workspace.CurrentCamera.ViewportSize
local W = math.min(610, vp.X - 16)
local H = math.min(380, vp.Y - 16)

local root = new("Frame", {
    Name = "Root", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Visible = false, Parent = gui,
})
local rootScale = new("UIScale", { Scale = Config.UIScale, Parent = root })

-- bóng + hào quang
local shadow = new("ImageLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 4), Size = UDim2.new(1, 56, 1, 56),
    BackgroundTransparency = 1, Image = "rbxassetid://6014261993", ImageColor3 = Config.Accent,
    ImageTransparency = 0.82, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(49, 49, 450, 450), Parent = root,
})
bindAccent(function(c) shadow.ImageColor3 = c end)

local main = new("Frame", {
    Name = "Main", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.bg, ClipsDescendants = true, Parent = root,
})
round(main, 16)
gradient(main, Color3.fromRGB(20, 20, 26), Color3.fromRGB(8, 8, 10), 115)
glow(main, 2.2)

-- thanh trên
local top = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Parent = main })
local logo = new("Frame", { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(235, 235, 235), Parent = top })
round(logo, 8)
gradient(logo, Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 120, 130), 135)
label(logo, "A", { Size = UDim2.new(1, 0, 1, 0), TextXAlignment = XA.Center, Font = F.GothamBlack, TextSize = 17, TextColor3 = Color3.new(0, 0, 0) })
label(top, Config.Name, { Position = UDim2.fromOffset(46, 5), Size = UDim2.new(1, -200, 0, 20), Font = F.GothamBold, TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd })
local subTitle = label(top, Config.Version .. "  •  Mobile Edition", { Position = UDim2.fromOffset(46, 24), Size = UDim2.new(1, -200, 0, 14), TextSize = 10, TextColor3 = C.sub })

local perfChip = pill(top, "-- fps", C.el, C.sub)
perfChip.AnchorPoint = Vector2.new(1, 0.5)
perfChip.Position = UDim2.new(1, -78, 0.5, 0)

local btnMin = button(top, "–", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -42, 0.5, 0), Size = UDim2.fromOffset(28, 28), TextSize = 16 })
local btnClose = button(top, "×", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(28, 28), TextSize = 18, TextColor3 = C.red })
draggable(top, root)

local sidebar = new("Frame", { Position = UDim2.fromOffset(8, 46), Size = UDim2.new(0, 56, 1, -54), BackgroundColor3 = C.panel, Parent = main })
round(sidebar, 12)
stroke(sidebar)
new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = sidebar })
pad(sidebar, 4, 6, 4, 6)

local content = new("Frame", { Position = UDim2.fromOffset(72, 46), Size = UDim2.new(1, -80, 1, -54), BackgroundTransparency = 1, Parent = main })

-- Toast
local toastF = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 50),
    Size = UDim2.fromOffset(math.min(300, W - 40), 36), BackgroundColor3 = Color3.fromRGB(30, 30, 38), Parent = main, ZIndex = 60,
})
round(toastF, 10)
stroke(toastF, Color3.new(1, 1, 1), 1, 0.85)
local toastBar = new("Frame", { Size = UDim2.new(0, 4, 1, -12), Position = UDim2.fromOffset(8, 6), BackgroundColor3 = C.green, Parent = toastF })
round(toastBar, 2)
local toastTxt = label(toastF, "", { Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -28, 1, 0), TextSize = 12, Font = F.GothamMedium, TextTruncate = Enum.TextTruncate.AtEnd })
local toastToken = 0
local function toast(msg, kind)
    toastToken = toastToken + 1
    local t = toastToken
    toastTxt.Text = msg
    toastBar.BackgroundColor3 = (kind == "err" and C.red) or (kind == "ok" and C.green) or Config.Accent
    tween(toastF, 0.3, { Position = UDim2.new(0.5, 0, 1, -12) }, Enum.EasingStyle.Back)
    task.delay(2.4, function()
        if t == toastToken then tween(toastF, 0.25, { Position = UDim2.new(0.5, 0, 1, 50) }) end
    end)
end

-- Hộp thoại (nhập tên / xác nhận)
local overlay = new("TextButton", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4,
    Text = "", AutoButtonColor = false, Visible = false, ZIndex = 100, Parent = main,
})
local dBox = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.fromOffset(math.min(320, W - 40), 164), BackgroundColor3 = C.panel, Parent = overlay,
})
round(dBox, 14)
stroke(dBox, Color3.new(1, 1, 1), 1, 0.8)
local dTitle = label(dBox, "", { Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 20), Font = F.GothamBold, TextSize = 15 })
local dMsg = label(dBox, "", { Position = UDim2.fromOffset(16, 36), Size = UDim2.new(1, -32, 0, 34), TextColor3 = C.sub, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextSize = 12 })
local dInput = new("TextBox", {
    Position = UDim2.fromOffset(16, 72), Size = UDim2.new(1, -32, 0, 34), BackgroundColor3 = C.bg, Text = "",
    TextColor3 = C.text, PlaceholderColor3 = C.sub, Font = F.Gotham, TextSize = 13, ClearTextOnFocus = false,
    TextXAlignment = XA.Left, Parent = dBox,
})
round(dInput, 8); stroke(dInput); pad(dInput, 10, 0, 10, 0)
local dOkCb
local dCancel = button(dBox, "Hủy", { Position = UDim2.new(0, 16, 1, -46), Size = UDim2.new(0.5, -22, 0, 34) }, function() overlay.Visible = false end)
local dOk = button(dBox, "OK", { Position = UDim2.new(0.5, 6, 1, -46), Size = UDim2.new(0.5, -22, 0, 34) }, function()
    overlay.Visible = false
    if dOkCb then dOkCb(dInput.Text) end
end, true)
local function dialog(o)
    dTitle.Text = o.title or ""
    dMsg.Text = o.msg or ""
    dMsg.Visible = o.msg ~= nil
    dInput.Visible = o.input ~= nil
    dInput.Text = o.input or ""
    dInput.PlaceholderText = o.placeholder or ""
    dOk.Text = o.okText or "OK"
    dOkCb = o.onOk
    overlay.Visible = true
    dBox.Size = UDim2.fromOffset(math.min(320, W - 40) * 0.92, 150)
    tween(dBox, 0.2, { Size = UDim2.fromOffset(math.min(320, W - 40), 164) }, Enum.EasingStyle.Back)
end

-- ======================================================================
-- TABS CHÍNH
-- ======================================================================
local pages, tabCtl, currentTab = {}, {}, nil
local onShow = {}
local function showTab(name)
    if currentTab == name then return end
    currentTab = name
    for n, p in pairs(pages) do
        if n == name then
            p.Visible = true
            p.GroupTransparency = 1
            p.Position = UDim2.fromOffset(14, 0)
            tween(p, 0.25, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
        else
            p.Visible = false
        end
    end
    for n, c in pairs(tabCtl) do c(n == name) end
    if onShow[name] then onShow[name]() end
end
local function addTab(name, icon, text)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = C.btn, BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false, Parent = sidebar,
    })
    round(b, 10)
    label(b, icon, { Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 24), TextXAlignment = XA.Center, TextSize = 18 })
    local tx = label(b, text, { Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, 0, 0, 14), TextXAlignment = XA.Center, TextSize = 10, Font = F.GothamMedium, TextColor3 = C.sub })
    local bar = new("Frame", { Position = UDim2.new(0, -4, 0.25, 0), Size = UDim2.new(0, 3, 0.5, 0), BackgroundColor3 = Config.Accent, Visible = false, Parent = b })
    round(bar, 2)
    bindAccent(function(c) bar.BackgroundColor3 = c end)
    tabCtl[name] = function(active)
        tween(b, 0.15, { BackgroundTransparency = active and 0 or 1 })
        tx.TextColor3 = active and C.text or C.sub
        bar.Visible = active
    end
    b.Activated:Connect(function() showTab(name) end)
    local page = new("CanvasGroup", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, Parent = content })
    pages[name] = page
    return page
end

local pHome   = addTab("Home", "🏠", "Home")
local pEditor = addTab("Editor", "📝", "Editor")
local pSearch = addTab("Search", "🔍", "Tìm kiếm")
local pSet    = addTab("Setting", "⚙️", "Setting")

-- ======================================================================
-- HOME
-- ======================================================================
local homeScroll = new("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
    ScrollBarImageColor3 = C.btnH, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = pHome,
})
new("UIListLayout", { Padding = UDim.new(0, 8), Parent = homeScroll })

-- Hero: avatar + tên
local hero = new("Frame", { Size = UDim2.new(1, -6, 0, 98), BackgroundColor3 = C.el, Parent = homeScroll })
round(hero, 14); stroke(hero)
gradient(hero, Color3.fromRGB(40, 40, 50), Color3.fromRGB(16, 16, 20), 25)
local avatar = new("ImageLabel", { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(70, 70), BackgroundColor3 = C.btn, Image = "", Parent = hero })
round(avatar, 35)
glow(avatar, 2.5)
label(hero, LP.DisplayName, { Position = UDim2.fromOffset(98, 14), Size = UDim2.new(1, -108, 0, 24), Font = F.GothamBold, TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd })
label(hero, "@" .. LP.Name, { Position = UDim2.fromOffset(98, 38), Size = UDim2.new(1, -108, 0, 16), TextColor3 = C.sub, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd })
local chips = new("Frame", { Position = UDim2.fromOffset(98, 62), Size = UDim2.new(1, -108, 0, 22), BackgroundTransparency = 1, Parent = hero })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = chips })
pill(chips, (LP.MembershipType == Enum.MembershipType.Premium) and "★ Premium" or "Free", C.btn)
pill(chips, "ID " .. LP.UserId, C.btn, C.sub)
local keyChip = pill(chips, "Key", C.btn, C.green)
task.spawn(function()
    local ok, img = pcall(function()
        return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
    end)
    if ok then avatar.Image = img end
end)

-- Key card
local keyCard = new("Frame", { Size = UDim2.new(1, -6, 0, 86), BackgroundColor3 = C.el, Parent = homeScroll })
round(keyCard, 14); stroke(keyCard)
label(keyCard, "🔑  KEY CÒN LẠI", { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(0.6, 0, 0, 14), TextSize = 10, TextColor3 = C.sub, Font = F.GothamBold })
local keyBig = label(keyCard, "--", { Position = UDim2.fromOffset(14, 26), Size = UDim2.new(1, -28, 0, 26), Font = F.GothamBlack, TextSize = 21 })
local keyEnd = label(keyCard, "", { Position = UDim2.new(0.4, 0, 0, 10), Size = UDim2.new(0.6, -14, 0, 14), TextSize = 10, TextColor3 = C.sub, TextXAlignment = XA.Right })
local barBg = new("Frame", { Position = UDim2.new(0, 14, 1, -22), Size = UDim2.new(1, -28, 0, 8), BackgroundColor3 = C.bg, Parent = keyCard })
round(barBg, 4)
local barFill = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.green, Parent = barBg })
round(barFill, 4)

-- Game card
local gameCard = new("Frame", { Size = UDim2.new(1, -6, 0, 74), BackgroundColor3 = C.el, Parent = homeScroll })
round(gameCard, 14); stroke(gameCard)
local gameIcon = new("ImageLabel", {
    Position = UDim2.fromOffset(12, 11), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = C.btn,
    Image = "rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=150&h=150", Parent = gameCard,
})
round(gameIcon, 12)
label(gameCard, "🎮  ĐANG CHƠI", { Position = UDim2.fromOffset(76, 10), Size = UDim2.new(1, -90, 0, 14), TextSize = 10, TextColor3 = C.sub, Font = F.GothamBold })
local gameName = label(gameCard, game.Name, { Position = UDim2.fromOffset(76, 26), Size = UDim2.new(1, -90, 0, 20), Font = F.GothamBold, TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd })
local gameSub = label(gameCard, "Place " .. game.PlaceId, { Position = UDim2.fromOffset(76, 48), Size = UDim2.new(1, -90, 0, 14), TextSize = 11, TextColor3 = C.sub })
task.spawn(function()
    local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
    if ok and info and info.Name then gameName.Text = info.Name end
end)

-- Lưới thông tin
local grid = new("Frame", { Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = homeScroll })
new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 58), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
local function statCard(icon, title)
    local f = new("Frame", { BackgroundColor3 = C.el, Parent = grid })
    round(f, 12); stroke(f)
    local ib = new("Frame", { Position = UDim2.fromOffset(10, 12), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = C.btn, Parent = f })
    round(ib, 9)
    label(ib, icon, { Size = UDim2.new(1, 0, 1, 0), TextXAlignment = XA.Center, TextSize = 16 })
    label(f, title, { Position = UDim2.fromOffset(52, 10), Size = UDim2.new(1, -58, 0, 12), TextSize = 10, TextColor3 = C.sub })
    local v = label(f, "-", { Position = UDim2.fromOffset(52, 26), Size = UDim2.new(1, -58, 0, 20), TextSize = 13, Font = F.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd })
    return function(t, col) v.Text = t; v.TextColor3 = col or C.text end
end
local sJoin    = statCard("🕒", "Thời gian join")
local sSession = statCard("⏱", "Đã chơi")
local sServer  = statCard("👥", "Người chơi")
local sPerf    = statCard("📶", "FPS | Ping")
local sAge     = statCard("📅", "Tuổi tài khoản")
local sExec    = statCard("💻", "Executor")

local execName = "Không rõ"
pcall(function() if identifyexecutor then execName = (identifyexecutor()) end end)

task.spawn(function()
    while gui.Parent do
        -- key
        if Config.KeyExpireAt then
            local left = Config.KeyExpireAt - os.time()
            if left > 0 then
                local ratio = math.clamp(left / math.max(Config.KeyTotal, 1), 0, 1)
                local col = ratio > 0.3 and C.green or (ratio > 0.1 and C.amber or C.red)
                keyBig.Text = fmtTime(left); keyBig.TextColor3 = col
                barFill.BackgroundColor3 = col
                tween(barFill, 0.5, { Size = UDim2.new(ratio, 0, 1, 0) })
                keyChip.Text = "Key ✔"; keyChip.TextColor3 = C.green
            else
                keyBig.Text = "Đã hết hạn"; keyBig.TextColor3 = C.red
                tween(barFill, 0.5, { Size = UDim2.new(0, 0, 1, 0) })
                keyChip.Text = "Key ✖"; keyChip.TextColor3 = C.red
            end
            keyEnd.Text = "Hết hạn: " .. os.date("%H:%M %d/%m/%Y", Config.KeyExpireAt)
        else
            keyBig.Text = "Vĩnh viễn"; keyBig.TextColor3 = C.green
            keyEnd.Text = "Không giới hạn"
            barFill.Size = UDim2.new(1, 0, 1, 0)
            keyChip.Text = "Key ✔"
        end
        local ping = 0
        pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
        sJoin(os.date("%H:%M:%S  %d/%m", joinTime))
        sSession(fmtTime(os.time() - joinTime):gsub("^0d ", ""))
        sServer(#Players:GetPlayers() .. " / " .. Players.MaxPlayers)
        sPerf(math.floor(fps) .. " | " .. ping .. "ms")
        sAge(LP.AccountAge .. " ngày")
        sExec(execName)
        gameSub.Text = "Place " .. game.PlaceId .. "  •  " .. string.sub(game.JobId, 1, 8)
        perfChip.Text = math.floor(fps) .. " fps  " .. ping .. "ms"
        task.wait(1)
    end
end)

-- ======================================================================
-- EDITOR (nhiều mục script)
-- ======================================================================
-- tô màu cú pháp Lua
local function hexc(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
local HC = {
    kw  = hexc(Color3.fromRGB(200, 160, 255)), str = hexc(Color3.fromRGB(150, 232, 170)),
    num = hexc(Color3.fromRGB(255, 190, 120)), com = hexc(Color3.fromRGB(105, 110, 124)),
    bi  = hexc(Color3.fromRGB(130, 200, 255)), fn  = hexc(Color3.fromRGB(255, 232, 160)),
}
local KW, BI = {}, {}
for w in ("and break do else elseif end false for function if in local nil not or repeat return then true until while continue"):gmatch("%a+") do KW[w] = true end
for w in ("print warn error game workspace script task wait spawn delay pcall xpcall require getgenv getrenv getfenv setfenv Instance Vector2 Vector3 CFrame Color3 UDim UDim2 Enum math string table pairs ipairs next select tostring tonumber typeof type loadstring setmetatable getmetatable rawget rawset os tick time Players"):gmatch("%a+") do BI[w] = true end
local function esc(s) s = s:gsub("&", "&amp;"); s = s:gsub("<", "&lt;"); s = s:gsub(">", "&gt;"); return s end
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

-- khung tab script
local tabBar = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Parent = pEditor })
local tabScroll = new("ScrollingFrame", {
    Size = UDim2.new(1, -42, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
    CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = tabBar,
})
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = tabScroll })
local addBtn = button(tabBar, "+", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(34, 30), TextSize = 20 }, nil, true)

-- vùng soạn thảo
local edWrap = new("Frame", { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -98), BackgroundColor3 = C.bg, ClipsDescendants = true, Parent = pEditor })
round(edWrap, 12); stroke(edWrap, Color3.new(1, 1, 1), 1, 0.88)
local lnFrame = new("Frame", { Size = UDim2.new(0, 34, 1, 0), BackgroundColor3 = Color3.fromRGB(14, 14, 18), BorderSizePixel = 0, ClipsDescendants = true, Parent = edWrap })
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
    TextColor3 = C.text, PlaceholderText = "-- Viết hoặc dán script vào đây...", PlaceholderColor3 = C.sub,
    TextXAlignment = XA.Left, TextYAlignment = Enum.TextYAlignment.Top, TextTransparency = 1, Parent = edScroll,
})
new("UISizeConstraint", { MinSize = Vector2.new(300, 200), Parent = editor })
edScroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
    lnLabel.Position = UDim2.fromOffset(0, 6 - edScroll.CanvasPosition.Y)
end)

local statusLbl = label(pEditor, "", { Position = UDim2.new(0, 2, 1, -54), Size = UDim2.new(1, -4, 0, 14), TextSize = 10, TextColor3 = C.sub })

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
    statusLbl.Text = (tb and tb.name or "") .. "  •  " .. nl .. " dòng  •  " .. #t .. " ký tự" .. (Config.AutoSave and "  •  tự động lưu" or "")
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
editor:GetPropertyChangedSignal("Text"):Connect(function()
    if loadingText then return end
    local tb = curTab()
    if tb then tb.text = editor.Text end
    refreshEditor()
    saveScripts()
end)

local function newTab(name, text)
    Tabs.counter = Tabs.counter + 1
    local t = { id = Tabs.counter, name = name or ("Script " .. Tabs.counter), text = text or "" }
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
        table.insert(Tabs.list, { id = Tabs.counter, name = "Script " .. Tabs.counter, text = "" })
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
            BackgroundColor3 = active and Color3.fromRGB(52, 52, 62) or C.el, Text = "", AutoButtonColor = false, Parent = tabScroll,
        })
        round(b, 9)
        stroke(b, Color3.new(1, 1, 1), 1, active and 0.75 or 0.93)
        new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), Parent = b })
        pad(b, 10, 0, 4, 0)
        local nm = #t.name > 14 and (t.name:sub(1, 13) .. "…") or t.name
        local lbl = new("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), BackgroundTransparency = 1, Text = nm,
            TextColor3 = active and C.text or C.sub, Font = active and F.GothamBold or F.GothamMedium, TextSize = 12, Parent = b,
        })
        local x = new("TextButton", {
            Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, Text = "×", TextColor3 = C.sub,
            Font = F.GothamBold, TextSize = 15, Parent = b,
        })
        if active then
            local ul = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(0.6, 0, 0, 2), BackgroundColor3 = Config.Accent, Parent = b })
            round(ul, 1)
        end
        b.Activated:Connect(function() if t.id ~= Tabs.active then switchTab(t.id) end end)
        x.Activated:Connect(function()
            local cur = findTab(t.id)
            if cur and (t.id == Tabs.active and editor.Text or cur.text or "") ~= "" then
                dialog({ title = "Đóng mục script", msg = 'Xóa "' .. t.name .. '"? Nội dung sẽ mất.', okText = "Xóa", onOk = function() closeTab(t.id) end })
            else
                closeTab(t.id)
            end
        end)
    end
end

addBtn.Activated:Connect(function() newTab() ; toast("Đã tạo mục script mới", "ok") end)

-- thanh công cụ
local tool = new("ScrollingFrame", {
    Position = UDim2.new(0, 0, 1, -36), Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
    ScrollingDirection = Enum.ScrollingDirection.X, Parent = pEditor,
})
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = tool })
local function tbtn(text, w, cb, primary)
    return button(tool, text, { Size = UDim2.fromOffset(w, 34) }, cb, primary)
end
tbtn("▶  Executor", 110, function()
    local ok, err = run(editor.Text)
    if ok then toast("Đã chạy script", "ok") else toast(err, "err") end
end, true)
tbtn("Clear", 64, function() editor.Text = ""; toast("Đã xóa nội dung") end)
tbtn("Clipboard", 84, function()
    if copy(editor.Text) then toast("Đã copy vào Clipboard", "ok") else toast("Executor không hỗ trợ clipboard", "err") end
end)
tbtn("Paste", 64, function()
    if getclipboard then editor.Text = getclipboard(); toast("Đã dán từ Clipboard", "ok") else toast("Không hỗ trợ getclipboard", "err") end
end)
tbtn("✎ Đổi tên", 90, function()
    local t = curTab()
    dialog({ title = "Đổi tên mục script", input = t.name, placeholder = "Tên script...", onOk = function(v)
        v = v:gsub("^%s+", ""):gsub("%s+$", "")
        if v ~= "" then t.name = v; renderTabs(); refreshEditor(); saveScripts() end
    end })
end)
tbtn("💾 Lưu file", 90, function()
    if not canFS then toast("Executor không hỗ trợ writefile", "err") return end
    local t = curTab()
    local safe = t.name:gsub("[^%w_%-%. ]", "_")
    pcall(writefile, FOLDER .. "/" .. safe .. ".lua", editor.Text)
    toast("Đã lưu: " .. FOLDER .. "/" .. safe .. ".lua", "ok")
end)

-- ======================================================================
-- TÌM KIẾM (API ScriptBlox)
-- ======================================================================
local searchBar = new("Frame", { Size = UDim2.new(1, -6, 0, 38), BackgroundColor3 = C.el, Parent = pSearch })
round(searchBar, 12); stroke(searchBar)
label(searchBar, "🔍", { Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(22, 38), TextSize = 15 })
local sBox = new("TextBox", {
    Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -112, 1, 0), BackgroundTransparency = 1, Text = "",
    PlaceholderText = "Tìm script (tên game, hack...)", PlaceholderColor3 = C.sub, TextColor3 = C.text, Font = F.Gotham,
    TextSize = 13, ClearTextOnFocus = false, TextXAlignment = XA.Left, Parent = searchBar,
})
local sBtn = button(searchBar, "Tìm", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = UDim2.fromOffset(62, 28) }, nil, true)

local chipRow = new("ScrollingFrame", {
    Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, -6, 0, 28), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = pSearch,
})
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = chipRow })
local function chip(text, cb)
    local b = new("TextButton", {
        AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 26), BackgroundColor3 = C.el, Text = text,
        TextColor3 = C.sub, Font = F.GothamMedium, TextSize = 11, AutoButtonColor = false, Parent = chipRow,
    })
    round(b, 13); stroke(b); pad(b, 12, 0, 12, 0)
    local function set(a)
        tween(b, 0.15, { BackgroundColor3 = a and Config.Accent or C.el })
        b.TextColor3 = a and Color3.fromRGB(10, 10, 10) or C.sub
    end
    b.Activated:Connect(function() cb(set) end)
    return set
end

local sStatus = label(pSearch, "", { Position = UDim2.fromOffset(2, 76), Size = UDim2.new(1, -6, 0, 14), TextSize = 10, TextColor3 = C.sub })
local list = new("ScrollingFrame", {
    Position = UDim2.fromOffset(0, 94), Size = UDim2.new(1, 0, 1, -94), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 3, ScrollBarImageColor3 = C.btnH, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = pSearch,
})
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
local more = button(list, "Tải thêm script", { Size = UDim2.new(1, -6, 0, 34), LayoutOrder = 1000000, Visible = false })

local state = { q = "", page = 1, loading = false, order = 0, src = "latest", fFree = false, fVer = false }
local function applyFilter()
    for _, c in ipairs(list:GetChildren()) do
        if c:IsA("Frame") then
            c.Visible = (not state.fFree or c:GetAttribute("free")) and (not state.fVer or c:GetAttribute("verified"))
        end
    end
end
local function fmtViews(v)
    v = tonumber(v) or 0
    if v >= 1000000 then return string.format("%.1fM", v / 1000000) end
    if v >= 1000 then return string.format("%.1fk", v / 1000) end
    return tostring(v)
end

local function addCard(s)
    state.order = state.order + 1
    local free = s.scriptType ~= "paid"
    local f = new("Frame", { Size = UDim2.new(1, -6, 0, 70), BackgroundColor3 = C.el, LayoutOrder = state.order, Parent = list })
    round(f, 12); stroke(f)
    f:SetAttribute("free", free)
    f:SetAttribute("verified", s.verified and true or false)
    local gname = (s.game and s.game.name) or "Universal"
    local ic = new("Frame", { Position = UDim2.fromOffset(10, 11), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = C.btn, Parent = f })
    round(ic, 12)
    gradient(ic, Color3.fromRGB(70, 70, 82), Color3.fromRGB(28, 28, 34), 135)
    label(ic, string.upper(gname:sub(1, 1)), { Size = UDim2.new(1, 0, 1, 0), TextXAlignment = XA.Center, Font = F.GothamBlack, TextSize = 22 })
    label(f, tostring(s.title or "Không tên"), { Position = UDim2.fromOffset(68, 8), Size = UDim2.new(1, -196, 0, 18), Font = F.GothamBold, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd })
    label(f, gname .. "  •  👁 " .. fmtViews(s.views), { Position = UDim2.fromOffset(68, 27), Size = UDim2.new(1, -196, 0, 14), TextSize = 11, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd })
    local tags = (free and ('<font color="' .. hexc(C.green) .. '">FREE</font>') or ('<font color="' .. hexc(C.red) .. '">PAID</font>'))
    if s.verified then tags = tags .. '   <font color="#8CC8FF">✔ VERIFIED</font>' end
    if s.key then tags = tags .. '   <font color="#FFC878">🔑 KEY</font>' end
    label(f, tags, { Position = UDim2.fromOffset(68, 46), Size = UDim2.new(1, -196, 0, 14), TextSize = 10, Font = F.GothamBold, RichText = true })
    local src = s.script or ""
    local title = tostring(s.title or "Script")
    button(f, "Run", { Position = UDim2.new(1, -124, 0.5, -15), Size = UDim2.fromOffset(36, 30) }, function()
        local ok, err = run(src)
        if ok then toast("Đã chạy: " .. title, "ok") else toast(err, "err") end
    end, true)
    button(f, "Edit", { Position = UDim2.new(1, -84, 0.5, -15), Size = UDim2.fromOffset(36, 30) }, function()
        newTab(title, src); showTab("Editor"); toast("Đã mở trong mục script mới", "ok")
    end)
    button(f, "Copy", { Position = UDim2.new(1, -44, 0.5, -15), Size = UDim2.fromOffset(36, 30) }, function()
        if copy(src) then toast("Đã copy script", "ok") else toast("Không hỗ trợ clipboard", "err") end
    end)
    f.Visible = (not state.fFree or free) and (not state.fVer or (s.verified and true or false))
end

local function loadScripts(reset)
    if state.loading then return end
    state.loading = true
    if reset then
        state.page, state.order = 1, 0
        for _, c in ipairs(list:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    end
    more.Visible = false
    sStatus.Text = "⏳ Đang tải từ ScriptBlox..."
    task.spawn(function()
        local url
        if state.q ~= "" then
            url = ("%ssearch?q=%s&page=%d&max=20"):format(Config.Api, HttpService:UrlEncode(state.q), state.page)
        elseif state.src == "trending" then
            url = Config.Api .. "trending"
        else
            url = ("%sfetch?page=%d&max=20"):format(Config.Api, state.page)
        end
        local ok, res = pcall(function() return HttpService:JSONDecode(httpGet(url)) end)
        local arr = ok and res and res.result and (res.result.scripts or res.result)
        if type(arr) == "table" and #arr >= 0 and (res.result.scripts or #arr > 0) then
            for _, s in ipairs(arr) do addCard(s) end
            local head = (state.q ~= "" and ('Kết quả "' .. state.q .. '"')) or (state.src == "trending" and "🔥 Trending") or "🆕 Mới nhất"
            sStatus.Text = head .. "  •  trang " .. state.page .. "  •  " .. #arr .. " script"
            more.Visible = (state.q ~= "" or state.src == "latest") and #arr >= 20
        else
            sStatus.Text = "⚠ Không tải được dữ liệu từ API"
        end
        state.loading = false
    end)
end
more.Activated:Connect(function() state.page = state.page + 1; loadScripts(false) end)

local setLatest, setTrend, setFree, setVer
local function doSearch() state.q = sBox.Text; loadScripts(true) end
sBtn.Activated:Connect(doSearch)
sBox.FocusLost:Connect(function(enter) if enter then doSearch() end end)
setLatest = chip("🆕 Mới nhất", function(set)
    state.src = "latest"; state.q = ""; sBox.Text = ""
    setLatest(true); setTrend(false); loadScripts(true)
end)
setTrend = chip("🔥 Trending", function()
    state.src = "trending"; state.q = ""; sBox.Text = ""
    setLatest(false); setTrend(true); loadScripts(true)
end)
setFree = chip("Free", function()
    state.fFree = not state.fFree; setFree(state.fFree); applyFilter()
end)
setVer = chip("✔ Verified", function()
    state.fVer = not state.fVer; setVer(state.fVer); applyFilter()
end)
setLatest(true)
local searchLoaded = false
onShow.Search = function()
    if not searchLoaded then searchLoaded = true; loadScripts(true) end
end

-- ======================================================================
-- SETTING
-- ======================================================================
local setScroll = new("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
    ScrollBarImageColor3 = C.btnH, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = pSet,
})
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = setScroll })
local order = 0
local function nextOrder() order = order + 1; return order end

local function section(text)
    label(setScroll, text, { Size = UDim2.new(1, -6, 0, 18), TextSize = 10, Font = F.GothamBold, TextColor3 = C.sub, LayoutOrder = nextOrder() })
end
local function rowFrame(h)
    local r = new("Frame", { Size = UDim2.new(1, -6, 0, h), BackgroundColor3 = C.el, LayoutOrder = nextOrder(), Parent = setScroll })
    round(r, 12); stroke(r)
    return r
end
local function toggleRow(title, desc, def, cb)
    local r = rowFrame(48)
    label(r, title, { Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -80, 0, 18), Font = F.GothamMedium })
    label(r, desc, { Position = UDim2.fromOffset(14, 25), Size = UDim2.new(1, -80, 0, 14), TextSize = 10, TextColor3 = C.sub })
    local sw = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(44, 24), Text = "", AutoButtonColor = false, BackgroundColor3 = C.btn, Parent = r })
    round(sw, 12)
    local knob = new("Frame", { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.new(1, 1, 1), Parent = sw })
    round(knob, 9)
    local on = def
    local function paint()
        tween(sw, 0.18, { BackgroundColor3 = on and Config.Accent or C.btn })
        tween(knob, 0.18, { Position = on and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3), BackgroundColor3 = on and Color3.fromRGB(10, 10, 10) or Color3.new(1, 1, 1) })
    end
    paint()
    bindAccent(function() paint() end)
    sw.Activated:Connect(function() on = not on; paint(); cb(on) end)
end
local function sliderRow(title, min, max, def, fmt, cb)
    local r = rowFrame(56)
    label(r, title, { Position = UDim2.fromOffset(14, 7), Size = UDim2.new(0.6, 0, 0, 18), Font = F.GothamMedium })
    local val = label(r, fmt:format(def), { Position = UDim2.new(0.5, 0, 0, 7), Size = UDim2.new(0.5, -14, 0, 18), TextXAlignment = XA.Right, TextColor3 = C.sub })
    local bar = new("Frame", { Position = UDim2.new(0, 14, 0, 34), Size = UDim2.new(1, -28, 0, 10), BackgroundColor3 = C.bg, Parent = r })
    round(bar, 5)
    local fill = new("Frame", { Size = UDim2.new((def - min) / (max - min), 0, 1, 0), BackgroundColor3 = Config.Accent, Parent = bar })
    round(fill, 5)
    bindAccent(function(c) fill.BackgroundColor3 = c end)
    local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Color3.new(1, 1, 1), Parent = fill })
    round(knob, 9)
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
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then setX(i.Position.X) end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            if dragging then dragging = false; setScroll.ScrollingEnabled = true; saveSettings() end
        end
    end)
end

-- áp dụng cài đặt
local function applyFont()
    hl.TextSize = Config.FontSize; editor.TextSize = Config.FontSize; lnLabel.TextSize = Config.FontSize
end
local function applyLineNumbers()
    lnFrame.Visible = Config.LineNumbers
    edScroll.Position = UDim2.fromOffset(Config.LineNumbers and 38 or 0, 0)
    edScroll.Size = UDim2.new(1, Config.LineNumbers and -38 or 0, 1, 0)
end
local function applyTransparency()
    main.BackgroundTransparency = Config.Transparency
    sidebar.BackgroundTransparency = Config.Transparency
end

section("GIAO DIỆN")
-- màu ánh sáng
do
    local r = rowFrame(48)
    label(r, "Màu ánh sáng viền", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.4, 0, 1, 0), Font = F.GothamMedium })
    local cols = {
        Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 200, 255), Color3.fromRGB(190, 140, 255),
        Color3.fromRGB(255, 120, 150), Color3.fromRGB(120, 255, 170), Color3.fromRGB(255, 200, 100),
    }
    for i, col in ipairs(cols) do
        local s = new("TextButton", {
            Text = "", BackgroundColor3 = col, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -12 - (#cols - i) * 30, 0.5, 0), Size = UDim2.fromOffset(24, 24), Parent = r,
        })
        round(s, 12)
        stroke(s, Color3.new(1, 1, 1), 1.5, 0.6)
        s.Activated:Connect(function() setAccent(col); toast("Đã đổi màu ánh sáng") end)
    end
end
sliderRow("Tốc độ ánh sáng chạy", 1, 10, Config.GlowSpeed, "%.1f", function(v) Config.GlowSpeed = v end)
sliderRow("Độ trong suốt UI", 0, 0.6, Config.Transparency, "%.2f", function(v) Config.Transparency = v; applyTransparency() end)
sliderRow("Kích thước UI", 0.7, 1.2, Config.UIScale, "%.2fx", function(v) Config.UIScale = v; rootScale.Scale = v end)

section("EDITOR")
sliderRow("Cỡ chữ Editor", 10, 20, Config.FontSize, "%.0f", function(v) Config.FontSize = math.floor(v + 0.5); applyFont() end)
toggleRow("Tô màu cú pháp", "Highlight Lua (tắt nếu bị lag)", Config.Highlight, function(v) Config.Highlight = v; refreshEditor(); saveSettings() end)
toggleRow("Hiện số dòng", "Cột số dòng bên trái", Config.LineNumbers, function(v) Config.LineNumbers = v; applyLineNumbers(); saveSettings() end)
toggleRow("Tự động lưu script", "Lưu các mục script vào file", Config.AutoSave, function(v)
    Config.AutoSave = v; saveSettings(); if v then saveScripts() end; refreshEditor()
end)

section("ĐIỀU KHIỂN")
do
    local r = rowFrame(48)
    label(r, "Phím bật/tắt UI", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.5, 0, 1, 0), Font = F.GothamMedium })
    local kb = new("TextBox", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(110, 30),
        BackgroundColor3 = C.bg, Text = Config.ToggleKey.Name, TextColor3 = C.text, Font = F.GothamMedium, TextSize = 12,
        ClearTextOnFocus = false, Parent = r,
    })
    round(kb, 8); stroke(kb)
    kb.FocusLost:Connect(function()
        local ok, k = pcall(function() return Enum.KeyCode[kb.Text] end)
        if ok and k then Config.ToggleKey = k; saveSettings(); toast("Phím mới: " .. k.Name, "ok")
        else kb.Text = Config.ToggleKey.Name; toast("Tên phím không hợp lệ", "err") end
    end)
end

section("HỆ THỐNG")
do
    local r = new("Frame", { Size = UDim2.new(1, -6, 0, 38), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = setScroll })
    button(r, "Rejoin", { Size = UDim2.new(0.33, -4, 1, 0) }, function()
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
    end)
    button(r, "Copy JobId", { Position = UDim2.new(0.33, 2, 0, 0), Size = UDim2.new(0.33, -4, 1, 0) }, function()
        toast(copy(game.JobId) and "Đã copy JobId" or "Không hỗ trợ clipboard", copy and "ok" or "err")
    end)
    button(r, "Hủy UI", { Position = UDim2.new(0.66, 4, 0, 0), Size = UDim2.new(0.34, -4, 1, 0), TextColor3 = C.red }, function()
        dialog({ title = "Hủy UI", msg = "Đóng hoàn toàn " .. Config.Name .. "?", okText = "Hủy UI", onOk = function() gui:Destroy() end })
    end)
end
label(setScroll, Config.Name .. " " .. Config.Version .. "  •  Dữ liệu: " .. (canFS and FOLDER or "không lưu file"), {
    Size = UDim2.new(1, -6, 0, 20), TextSize = 10, TextColor3 = C.sub, TextXAlignment = XA.Center, LayoutOrder = nextOrder(),
})

-- ======================================================================
-- NÚT BẬT/TẮT (vuông bo góc + viền sáng chạy quanh)
-- ======================================================================
local toggle = new("TextButton", {
    Name = "Toggle", Text = "A", Font = F.GothamBlack, TextSize = 24, TextColor3 = Color3.new(1, 1, 1),
    BackgroundColor3 = C.bg, AutoButtonColor = false,
    Position = UDim2.new(0, 14, 0.5, -26), Size = UDim2.fromOffset(52, 52), Parent = gui,
})
round(toggle, 14)
gradient(toggle, Color3.fromRGB(30, 30, 38), Color3.fromRGB(8, 8, 10), 90)
glow(toggle, 2.6)
local tglShadow = new("ImageLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 2), Size = UDim2.new(1, 24, 1, 24), BackgroundTransparency = 1,
    Image = "rbxassetid://6014261993", ImageColor3 = Config.Accent, ImageTransparency = 0.8, ScaleType = Enum.ScaleType.Slice,
    SliceCenter = Rect.new(49, 49, 450, 450), ZIndex = 0, Parent = toggle,
})
bindAccent(function(c) tglShadow.ImageColor3 = c end)

local function setOpen(v)
    if v then
        root.Visible = true
        main.Size = UDim2.new(0.92, 0, 0.92, 0)
        main.Position = UDim2.new(0.04, 0, 0.04, 0)
        tween(main, 0.28, { Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
    else
        root.Visible = false
    end
end
draggable(toggle, toggle, function() setOpen(not root.Visible) end)
btnMin.Activated:Connect(function() setOpen(false) end)
btnClose.Activated:Connect(function()
    dialog({ title = "Đóng " .. Config.Name, msg = "Đóng UI hoàn toàn? (script đã được tự động lưu)", okText = "Đóng", onOk = function()
        if Config.AutoSave then writeJson("scripts.json", Tabs) end
        gui:Destroy()
    end })
end)
UIS.InputBegan:Connect(function(i, gp)
    if not gp and i.KeyCode == Config.ToggleKey then setOpen(not root.Visible) end
end)

-- ======================================================================
-- KHỞI ĐỘNG
-- ======================================================================
applyFont(); applyLineNumbers(); applyTransparency()
loadingText = true
editor.Text = curTab().text or ""
loadingText = false
refreshEditor(); renderTabs()
showTab("Home")

toggle.Visible = false
local splash = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.fromOffset(250, 130),
    BackgroundColor3 = C.bg, Parent = gui,
})
round(splash, 16)
gradient(splash, Color3.fromRGB(22, 22, 28), Color3.fromRGB(8, 8, 10), 110)
glow(splash, 2.4)
local sLogo = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = Color3.new(1, 1, 1), Parent = splash })
round(sLogo, 12)
gradient(sLogo, Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 120, 130), 135)
label(sLogo, "A", { Size = UDim2.new(1, 0, 1, 0), TextXAlignment = XA.Center, Font = F.GothamBlack, TextSize = 28, TextColor3 = Color3.new(0, 0, 0) })
label(splash, Config.Name, { Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 20), TextXAlignment = XA.Center, Font = F.GothamBold, TextSize = 14 })
local sBar = new("Frame", { Position = UDim2.new(0, 30, 1, -26), Size = UDim2.new(1, -60, 0, 6), BackgroundColor3 = C.el, Parent = splash })
round(sBar, 3)
local sFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Config.Accent, Parent = sBar })
round(sFill, 3)
tween(sFill, 1.1, { Size = UDim2.new(1, 0, 1, 0) })
task.delay(1.25, function()
    tween(splash, 0.2, { Size = UDim2.fromOffset(200, 104) })
    task.wait(0.2)
    splash:Destroy()
    toggle.Visible = true
    setOpen(true)
    toast("Chào " .. LP.DisplayName .. "!", "ok")
end)
