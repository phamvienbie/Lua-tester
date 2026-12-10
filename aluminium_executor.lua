--[[
    Roblox Aluminium Executor - UI đen trắng có viền ánh sáng chạy quanh
    Tabs: Home | Editor | Tìm kiếm | Setting
    API script: ScriptBlox (https://scriptblox.com)
]]

-- ===================== CẤU HÌNH =====================
local Config = {
    Name        = "Roblox Aluminium Executor",
    -- Thời gian hết hạn key (unix time). Đặt nil = vĩnh viễn.
    -- Ví dụ: hết hạn sau 7 ngày kể từ lúc chạy script:
    KeyExpireAt = os.time() + 7 * 24 * 3600,
    ToggleKey   = Enum.KeyCode.RightShift,
    Accent      = Color3.fromRGB(255, 255, 255),
    Api         = "https://scriptblox.com/api/script/",
    GlowSpeed   = 4, -- 1 - 10
}

-- ===================== SERVICES =====================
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

-- ===================== TIỆN ÍCH =====================
local C = {
    bg    = Color3.fromRGB(12, 12, 14),
    panel = Color3.fromRGB(20, 20, 24),
    el    = Color3.fromRGB(28, 28, 34),
    btn   = Color3.fromRGB(38, 38, 46),
    btnH  = Color3.fromRGB(58, 58, 68),
    text  = Color3.fromRGB(240, 240, 240),
    sub   = Color3.fromRGB(150, 150, 160),
    base  = Color3.fromRGB(30, 30, 30),
    red   = Color3.fromRGB(255, 90, 90),
    green = Color3.fromRGB(110, 255, 140),
}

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

local function round(o, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r), Parent = o })
end

local function label(parent, text, props)
    local p = {
        BackgroundTransparency = 1, Text = text, TextColor3 = C.text,
        Font = Enum.Font.Gotham, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, Parent = parent,
    }
    for k, v in pairs(props or {}) do p[k] = v end
    return new("TextLabel", p)
end

local function tween(o, t, props)
    TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function button(parent, text, props, cb)
    local p = {
        Text = text, Font = Enum.Font.GothamMedium, TextSize = 13,
        TextColor3 = C.text, BackgroundColor3 = C.btn,
        AutoButtonColor = false, Parent = parent,
    }
    for k, v in pairs(props or {}) do p[k] = v end
    local b = new("TextButton", p)
    round(b, 7)
    b.MouseEnter:Connect(function() tween(b, 0.12, { BackgroundColor3 = C.btnH }) end)
    b.MouseLeave:Connect(function() tween(b, 0.12, { BackgroundColor3 = p.BackgroundColor3 }) end)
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
    local d = math.floor(s / 86400)
    local h = math.floor(s % 86400 / 3600)
    local m = math.floor(s % 3600 / 60)
    return string.format("%dd %02dh %02dm %02ds", d, h, m, s % 60)
end

-- ===================== GUI GỐC =====================
local parentGui = getParent()
for _, v in ipairs(parentGui:GetChildren()) do
    if v.Name == "AluminiumExecutor" then v:Destroy() end
end
local gui = new("ScreenGui", {
    Name = "AluminiumExecutor", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset = true, Parent = parentGui,
})

-- ===================== VIỀN ÁNH SÁNG CHẠY QUANH =====================
local glows = {}
local function seq(c)
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, C.base),
        ColorSequenceKeypoint.new(0.35, C.base),
        ColorSequenceKeypoint.new(0.5, c),
        ColorSequenceKeypoint.new(0.65, C.base),
        ColorSequenceKeypoint.new(1, C.base),
    })
end

local function glow(parent, thickness)
    local stroke = new("UIStroke", {
        Thickness = thickness, Color = Color3.new(1, 1, 1),
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent,
    })
    local g = new("UIGradient", { Color = seq(Config.Accent), Parent = stroke })
    table.insert(glows, g)
    return stroke
end

local angle = 0
local fps = 60
RunService.RenderStepped:Connect(function(dt)
    angle = (angle + dt * Config.GlowSpeed * 60) % 360
    for _, g in ipairs(glows) do g.Rotation = angle end
    fps = fps + (1 / math.max(dt, 1e-3) - fps) * 0.1
end)

-- ===================== KÉO THẢ =====================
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

-- ===================== CỬA SỔ CHÍNH =====================
local vp = workspace.CurrentCamera.ViewportSize
local W = math.min(540, vp.X - 20)
local H = math.min(340, vp.Y - 20)

local main = new("Frame", {
    Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.fromOffset(W, H), BackgroundColor3 = C.bg, Visible = false, Parent = gui,
})
round(main, 12)
glow(main, 2)

local top = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Parent = main })
label(top, Config.Name, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.6, 0, 1, 0), Font = Enum.Font.GothamBold, TextSize = 15 })
button(top, "X", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(26, 22),
}, function() main.Visible = false end)
draggable(top, main)

local sidebar = new("Frame", { Position = UDim2.fromOffset(8, 38), Size = UDim2.new(0, 108, 1, -46), BackgroundColor3 = C.panel, Parent = main })
round(sidebar, 8)
new("UIListLayout", { Padding = UDim.new(0, 6), Parent = sidebar })
new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = sidebar })

local content = new("Frame", { Position = UDim2.fromOffset(124, 38), Size = UDim2.new(1, -132, 1, -46), BackgroundColor3 = C.panel, Parent = main })
round(content, 8)

-- Toast
local toastToken = 0
local toastL = label(main, "", {
    AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(260, 26),
    BackgroundTransparency = 1, BackgroundColor3 = C.btn, TextTransparency = 1, ZIndex = 50,
    TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
})
round(toastL, 8)
local function toast(msg)
    toastToken += 1
    local t = toastToken
    toastL.Text = msg
    tween(toastL, 0.15, { BackgroundTransparency = 0.05, TextTransparency = 0 })
    task.delay(2.2, function()
        if t == toastToken then tween(toastL, 0.3, { BackgroundTransparency = 1, TextTransparency = 1 }) end
    end)
end

-- ===================== TABS =====================
local pages, tabBtns = {}, {}
local function showTab(name)
    for n, p in pairs(pages) do p.Visible = (n == name) end
    for n, b in pairs(tabBtns) do
        tween(b, 0.15, { BackgroundColor3 = (n == name) and Color3.fromRGB(235, 235, 235) or C.btn,
            TextColor3 = (n == name) and Color3.new(0, 0, 0) or C.text })
    end
end
local function addTab(name, text)
    local b = button(sidebar, text, { Size = UDim2.new(1, 0, 0, 32) }, function() showTab(name) end)
    tabBtns[name] = b
    local p = new("Frame", { Size = UDim2.new(1, -16, 1, -16), Position = UDim2.fromOffset(8, 8), BackgroundTransparency = 1, Visible = false, Parent = content })
    pages[name] = p
    return p
end

local pHome   = addTab("Home", "Home")
local pEditor = addTab("Editor", "Editor")
local pSearch = addTab("Search", "Tìm kiếm")
local pSet    = addTab("Setting", "Setting")

-- ===================== HIỆN SCRIPT CHẠY / LƯU =====================
local function run(src)
    if not loadstring then toast("Executor không hỗ trợ loadstring") return end
    local f, err = loadstring(src)
    if not f then toast("Lỗi cú pháp: " .. tostring(err)) return end
    local ok, e = pcall(f)
    toast(ok and "Đã chạy script" or ("Lỗi: " .. tostring(e)))
end

-- ===================== HOME =====================
local homeScroll = new("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = pHome,
})
new("UIListLayout", { Padding = UDim.new(0, 6), Parent = homeScroll })

local card = new("Frame", { Size = UDim2.new(1, -6, 0, 92), BackgroundColor3 = C.el, Parent = homeScroll })
round(card, 8)
local avatar = new("ImageLabel", {
    Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(72, 72),
    BackgroundColor3 = C.btn, Image = "", Parent = card,
})
round(avatar, 36)
new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5, Transparency = 0.3, Parent = avatar })
label(card, LP.DisplayName, { Position = UDim2.fromOffset(94, 12), Size = UDim2.new(1, -104, 0, 24), Font = Enum.Font.GothamBold, TextSize = 18, TextTruncate = Enum.TextTruncate.AtEnd })
label(card, "@" .. LP.Name, { Position = UDim2.fromOffset(94, 38), Size = UDim2.new(1, -104, 0, 16), TextColor3 = C.sub, TextSize = 12 })
label(card, "ID: " .. LP.UserId .. "  |  " .. LP.MembershipType.Name, { Position = UDim2.fromOffset(94, 58), Size = UDim2.new(1, -104, 0, 16), TextColor3 = C.sub, TextSize = 12 })

task.spawn(function()
    local ok, img = pcall(function()
        return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
    end)
    if ok then avatar.Image = img end
end)

local function infoRow(name)
    local f = new("Frame", { Size = UDim2.new(1, -6, 0, 28), BackgroundColor3 = C.el, Parent = homeScroll })
    round(f, 6)
    label(f, name, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.42, 0, 1, 0), TextColor3 = C.sub, TextSize = 12 })
    local v = label(f, "-", { Position = UDim2.new(0.42, 0, 0, 0), Size = UDim2.new(0.58, -10, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd })
    return function(t, col) v.Text = t; v.TextColor3 = col or C.text end
end

local rKey      = infoRow("Key còn lại")
local rKeyEnd   = infoRow("Key hết hạn lúc")
local rJoin     = infoRow("Thời gian join")
local rSession  = infoRow("Đã chơi")
local rGame     = infoRow("Game đang chơi")
local rPlace    = infoRow("Place ID")
local rServer   = infoRow("Server")
local rPerf     = infoRow("FPS | Ping")
local rAge      = infoRow("Tuổi tài khoản")
local rExec     = infoRow("Executor")

local gameName = game.Name
task.spawn(function()
    local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
    if ok and info and info.Name then gameName = info.Name end
end)

local execName = "Không rõ"
pcall(function() if identifyexecutor then execName = (identifyexecutor()) end end)

task.spawn(function()
    while gui.Parent do
        -- Key
        if Config.KeyExpireAt then
            local left = Config.KeyExpireAt - os.time()
            if left > 0 then
                rKey(fmtTime(left), C.green)
            else
                rKey("Đã hết hạn", C.red)
            end
            rKeyEnd(os.date("%H:%M:%S %d/%m/%Y", Config.KeyExpireAt))
        else
            rKey("Vĩnh viễn", C.green)
            rKeyEnd("Không giới hạn")
        end
        rJoin(os.date("%H:%M:%S %d/%m/%Y", joinTime))
        rSession(fmtTime(os.time() - joinTime))
        rGame(gameName)
        rPlace(tostring(game.PlaceId))
        rServer(#Players:GetPlayers() .. "/" .. Players.MaxPlayers)
        local ping = 0
        pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
        rPerf(math.floor(fps) .. " fps | " .. ping .. " ms")
        rAge(LP.AccountAge .. " ngày")
        rExec(execName)
        task.wait(1)
    end
end)

-- ===================== EDITOR =====================
local edScroll = new("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, -44), BackgroundColor3 = C.bg, BorderSizePixel = 0,
    ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.XY, Parent = pEditor,
})
round(edScroll, 8)
local editor = new("TextBox", {
    Size = UDim2.new(1, -8, 1, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(4, 0),
    BackgroundTransparency = 1, MultiLine = true, ClearTextOnFocus = false, TextWrapped = false,
    Text = 'print("Hello from Roblox Aluminium Executor")', PlaceholderText = "-- Viết hoặc dán script vào đây...",
    PlaceholderColor3 = C.sub, TextColor3 = C.text, Font = Enum.Font.Code, TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = edScroll,
})
new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 4), Parent = editor })

local edBtns = {
    { "Executor", function() run(editor.Text) end },
    { "Clear", function() editor.Text = ""; toast("Đã xóa") end },
    { "Clipboard", function() toast(copy(editor.Text) and "Đã copy vào Clipboard" or "Không hỗ trợ clipboard") end },
    { "Paste", function()
        if getclipboard then editor.Text = getclipboard(); toast("Đã dán") else toast("Không hỗ trợ getclipboard") end
    end },
}
for i, d in ipairs(edBtns) do
    button(pEditor, d[1], {
        Position = UDim2.new((i - 1) / 4, (i == 1) and 0 or 3, 1, -34),
        Size = UDim2.new(0.25, -4, 0, 34),
    }, d[2])
end

-- ===================== TÌM KIẾM (API SCRIPTBLOX) =====================
local sBox = new("TextBox", {
    Size = UDim2.new(1, -150, 0, 32), BackgroundColor3 = C.bg, Text = "", PlaceholderText = "Tìm kiếm script...",
    PlaceholderColor3 = C.sub, TextColor3 = C.text, Font = Enum.Font.Gotham, TextSize = 13,
    ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, Parent = pSearch,
})
round(sBox, 8)
new("UIPadding", { PaddingLeft = UDim.new(0, 10), Parent = sBox })
local sBtn   = button(pSearch, "Tìm", { Position = UDim2.new(1, -144, 0, 0), Size = UDim2.fromOffset(70, 32) })
local sReset = button(pSearch, "Mới nhất", { Position = UDim2.new(1, -70, 0, 0), Size = UDim2.fromOffset(70, 32) })
local sStatus = label(pSearch, "", { Position = UDim2.fromOffset(2, 36), Size = UDim2.new(1, 0, 0, 16), TextColor3 = C.sub, TextSize = 11 })

local list = new("ScrollingFrame", {
    Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54), BackgroundTransparency = 1,
    BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = pSearch,
})
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

local more = button(list, "Tải thêm", { Size = UDim2.new(1, -6, 0, 30), LayoutOrder = 1e6, Visible = false })

local state = { q = "", page = 1, loading = false, order = 0 }

local function addCard(s)
    state.order += 1
    local f = new("Frame", { Size = UDim2.new(1, -6, 0, 62), BackgroundColor3 = C.el, LayoutOrder = state.order, Parent = list })
    round(f, 8)
    label(f, tostring(s.title or "Không tên"), {
        Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -150, 0, 18),
        Font = Enum.Font.GothamBold, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local gname = (s.game and s.game.name) or "Universal"
    local meta = gname .. "  •  " .. tostring(s.views or 0) .. " views" .. (s.verified and "  •  ✔" or "")
    label(f, meta, {
        Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -150, 0, 14),
        TextColor3 = C.sub, TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd,
    })
    label(f, (s.scriptType == "paid") and "Paid" or "Free", {
        Position = UDim2.fromOffset(10, 42), Size = UDim2.new(1, -150, 0, 14), TextSize = 11,
        TextColor3 = (s.scriptType == "paid") and C.red or C.green,
    })
    local src = s.script or ""
    button(f, "Run", { Position = UDim2.new(1, -136, 0.5, -14), Size = UDim2.fromOffset(40, 28) }, function() run(src) end)
    button(f, "Edit", { Position = UDim2.new(1, -92, 0.5, -14), Size = UDim2.fromOffset(40, 28) }, function()
        editor.Text = src; showTab("Editor"); toast("Đã nạp vào Editor")
    end)
    button(f, "Copy", { Position = UDim2.new(1, -48, 0.5, -14), Size = UDim2.fromOffset(40, 28) }, function()
        toast(copy(src) and "Đã copy script" or "Không hỗ trợ clipboard")
    end)
end

local function loadScripts(reset)
    if state.loading then return end
    state.loading = true
    if reset then
        state.page, state.order = 1, 0
        for _, c in ipairs(list:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
    end
    more.Visible = false
    sStatus.Text = "Đang tải..."
    task.spawn(function()
        local url
        if state.q ~= "" then
            url = ("%ssearch?q=%s&page=%d&max=20"):format(Config.Api, HttpService:UrlEncode(state.q), state.page)
        else
            url = ("%sfetch?page=%d&max=20"):format(Config.Api, state.page)
        end
        local ok, res = pcall(function() return HttpService:JSONDecode(httpGet(url)) end)
        if ok and res and res.result and res.result.scripts then
            local scripts = res.result.scripts
            for _, s in ipairs(scripts) do addCard(s) end
            sStatus.Text = (state.q ~= "" and ('Kết quả cho "' .. state.q .. '"') or "Script mới nhất")
                .. " - trang " .. state.page .. " (" .. #scripts .. " script)"
            more.Visible = #scripts >= 20
        else
            sStatus.Text = "Không tải được dữ liệu từ API"
        end
        state.loading = false
    end)
end

more.Activated:Connect(function() state.page += 1; loadScripts(false) end)
local function doSearch() state.q = sBox.Text; loadScripts(true) end
sBtn.Activated:Connect(doSearch)
sBox.FocusLost:Connect(function(enter) if enter then doSearch() end end)
sReset.Activated:Connect(function() sBox.Text = ""; state.q = ""; loadScripts(true) end)

local searchLoaded = false
local oldShow = showTab
showTab = function(name)
    oldShow(name)
    if name == "Search" and not searchLoaded then searchLoaded = true; loadScripts(true) end
end
for n, b in pairs(tabBtns) do
    -- gắn lại sự kiện để dùng showTab mới (có tự tải danh sách)
    b.Activated:Connect(function() showTab(n) end)
end

-- ===================== SETTING =====================
local setScroll = new("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = pSet,
})
new("UIListLayout", { Padding = UDim.new(0, 6), Parent = setScroll })

local function slider(text, min, max, def, fmt, cb)
    local h = new("Frame", { Size = UDim2.new(1, -6, 0, 50), BackgroundColor3 = C.el, Parent = setScroll })
    round(h, 8)
    label(h, text, { Position = UDim2.fromOffset(10, 4), Size = UDim2.new(0.6, 0, 0, 20) })
    local val = label(h, fmt:format(def), { Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.new(0.5, -10, 0, 20), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.sub })
    local bar = new("Frame", { Position = UDim2.new(0, 10, 0, 30), Size = UDim2.new(1, -20, 0, 12), BackgroundColor3 = C.bg, Parent = h })
    round(bar, 6)
    local fill = new("Frame", { Size = UDim2.new((def - min) / (max - min), 0, 1, 0), BackgroundColor3 = Color3.fromRGB(235, 235, 235), Parent = bar })
    round(fill, 6)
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
            dragging = true; setX(i.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            setX(i.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

slider("Tốc độ ánh sáng viền", 1, 10, Config.GlowSpeed, "%.1f", function(v) Config.GlowSpeed = v end)
slider("Độ trong suốt UI", 0, 0.6, 0, "%.2f", function(v)
    main.BackgroundTransparency = v
    sidebar.BackgroundTransparency = v
    content.BackgroundTransparency = v
end)

-- Màu ánh sáng
local colorRow = new("Frame", { Size = UDim2.new(1, -6, 0, 46), BackgroundColor3 = C.el, Parent = setScroll })
round(colorRow, 8)
label(colorRow, "Màu ánh sáng", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.4, 0, 1, 0) })
local swatches = {
    Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 200, 255), Color3.fromRGB(190, 140, 255),
    Color3.fromRGB(255, 120, 120), Color3.fromRGB(120, 255, 170),
}
for i, col in ipairs(swatches) do
    local s = new("TextButton", {
        Text = "", BackgroundColor3 = col, AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10 - (#swatches - i) * 30, 0.5, 0),
        Size = UDim2.fromOffset(24, 24), Parent = colorRow,
    })
    round(s, 12)
    s.Activated:Connect(function()
        Config.Accent = col
        for _, g in ipairs(glows) do g.Color = seq(col) end
    end)
end

-- Phím bật/tắt
local keyRow = new("Frame", { Size = UDim2.new(1, -6, 0, 40), BackgroundColor3 = C.el, Parent = setScroll })
round(keyRow, 8)
label(keyRow, "Phím bật/tắt UI", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.5, 0, 1, 0) })
local keyBox = new("TextBox", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(110, 26),
    BackgroundColor3 = C.bg, Text = Config.ToggleKey.Name, TextColor3 = C.text, Font = Enum.Font.Gotham,
    TextSize = 12, ClearTextOnFocus = false, Parent = keyRow,
})
round(keyBox, 6)
keyBox.FocusLost:Connect(function()
    local ok, k = pcall(function() return Enum.KeyCode[keyBox.Text] end)
    if ok and k then Config.ToggleKey = k; toast("Phím mới: " .. k.Name)
    else keyBox.Text = Config.ToggleKey.Name; toast("Tên phím không hợp lệ") end
end)

local actRow = new("Frame", { Size = UDim2.new(1, -6, 0, 36), BackgroundTransparency = 1, Parent = setScroll })
button(actRow, "Rejoin", { Size = UDim2.new(0.5, -3, 1, 0) }, function()
    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
end)
button(actRow, "Hủy UI", { Position = UDim2.new(0.5, 3, 0, 0), Size = UDim2.new(0.5, -3, 1, 0), TextColor3 = C.red }, function()
    gui:Destroy()
end)

-- ===================== NÚT BẬT/TẮT (VUÔNG BO GÓC + VIỀN CHẠY) =====================
local toggle = new("TextButton", {
    Name = "Toggle", Text = "A", Font = Enum.Font.GothamBlack, TextSize = 24, TextColor3 = Color3.new(1, 1, 1),
    BackgroundColor3 = C.bg, AutoButtonColor = false,
    Position = UDim2.new(0, 16, 0.5, -24), Size = UDim2.fromOffset(48, 48), Parent = gui,
})
round(toggle, 12)
glow(toggle, 2.5)

local function setOpen(v)
    if v then
        main.Visible = true
        main.Size = UDim2.fromOffset(W * 0.9, H * 0.9)
        tween(main, 0.2, { Size = UDim2.fromOffset(W, H) })
    else
        main.Visible = false
    end
end
draggable(toggle, toggle, function() setOpen(not main.Visible) end)

UIS.InputBegan:Connect(function(i, gp)
    if not gp and i.KeyCode == Config.ToggleKey then setOpen(not main.Visible) end
end)

showTab("Home")
setOpen(true)
toast("Chào " .. LP.DisplayName .. "!")
