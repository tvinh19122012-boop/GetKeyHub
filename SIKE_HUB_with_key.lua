--[[
==================================================================
  SIKE HUB  -  LOADER KHOÁ KEY  (ban 2026-12)
  --------------------------------------------------------------
  Cach dung: dan 1 dong nay vao executor:

    loadstring(game:HttpGet("https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/SIKE_HUB_with_key.lua"))()

  File nay lam 2 viec:
    1. Hoi key + kiem tra han
    2. Key dung thi nap hub that (Sike_Hub_Full.lua tren cung repo)

  Doi key / them key: sua file keys.txt tren GitHub (moi dong 1 key)
==================================================================
]]

local CFG = {
    HUB_URL  = "https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/Sike_Hub_Full.lua",
    KEYS_URL = "https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/keys.txt",
    GETKEY   = "https://sikekey-k7m2.web.zaka.live/",
    KEY_FILE = "sikehub_key.txt",
    API_BASE = "https://getkeyhub.onrender.com",  -- server key (de trong = doc keys.txt)
}

------------------------------------------------------------------
-- helpers
------------------------------------------------------------------
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local CoreGui = (pcall(function() return game:GetService("CoreGui") end) and game:GetService("CoreGui")) or nil
local Player = Players.LocalPlayer

local function enc(s)
    return (tostring(s):gsub("[^%w%-%._~]", function(c)
        return string.format("%%%02X", string.byte(c))
    end))
end

local function httpGet(url)
    local ok, res = pcall(function() return game:HttpGet(url, true) end)
    if ok and type(res) == "string" then return res end
    return nil
end

local function hwid()
    local ok, id = pcall(function()
        if gethwid then return gethwid() end
        if syn and syn.get_hwid then return syn.get_hwid() end
        if getgenv and getgenv().SIKE_HWID then return getgenv().SIKE_HWID end
        return game:GetService("RbxAnalyticsService"):GetClientId()
    end)
    if ok and id and #tostring(id) > 0 then return tostring(id) end
    return "u" .. tostring(Player and Player.UserId or 0)
end

local HWID = hwid()

local function readFile(f)
    local ok, v = pcall(function() return readfile(f) end)
    if ok and type(v) == "string" then return v end
    return nil
end

local function writeFile(f, v)
    pcall(function() writefile(f, v) end)
end

local function notify(txt, dur)
    pcall(function()
        local sg = game:GetService("StarterGui")
        sg:SetCore("SendNotification", { Title = "Sike Hub", Text = txt, Duration = dur or 4 })
    end)
end

local function today()
    local t = os.date("*t")
    return t.year * 10000 + t.month * 100 + t.day
end

local function expToNum(s)
    s = tostring(s or ""):gsub("%s", "")
    if s == "" then return nil end
    local y, m, d = s:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
    if not y then return nil end
    return tonumber(y) * 10000 + tonumber(m) * 100 + tonumber(d)
end

------------------------------------------------------------------
-- kiem tra key
------------------------------------------------------------------
local function verifyLocal(key)
    local body = httpGet(CFG.KEYS_URL)
    if not body then return false, "Khong tai duoc danh sach key. Thu lai sau." end
    key = tostring(key):upper():gsub("%s", "")
    for line in body:gmatch("[^\r\n]+") do
        line = line:gsub("^%s+", ""):gsub("%s+$", "")
        if line ~= "" and line:sub(1, 1) ~= "#" then
            local k, e, note = line:match("^([^|]+)|?([^|]*)|?(.*)$")
            if k and k:upper():gsub("%s", "") == key then
                local n = expToNum(e)
                if n and n < today() then
                    return false, "Key da het han (" .. e .. ")."
                end
                return true, (e ~= "" and ("Han dung: " .. e) or "Khong gioi han han dung")
            end
        end
    end
    return false, "Key khong dung hoac da bi xoa."
end

local function verifyApi(key)
    local url = CFG.API_BASE .. "/api/verify?key=" .. enc(key) .. "&hwid=" .. enc(HWID)
    local body = httpGet(url)
    if not body then return false, "Server key khong phan hoi." end
    if body:find('"valid"%s*:%s*true') or body:find('"ok"%s*:%s*true') then
        return true, "Key hop le"
    end
    local msg = body:match('"message"%s*:%s*"([^"]*)"') or body:match('"error"%s*:%s*"([^"]*)"')
    return false, msg or "Key khong hop le."
end

local function verify(key)
    key = tostring(key or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if #key < 4 then return false, "Key qua ngan." end
    if CFG.API_BASE ~= "" then return verifyApi(key) end
    return verifyLocal(key)
end

------------------------------------------------------------------
-- nap hub
------------------------------------------------------------------
local function loadHub()
    local src = httpGet(CFG.HUB_URL)
    if not src or #src < 1000 then
        notify("Khong tai duoc hub. Kiem tra mang roi thu lai.", 6)
        return nil
    end
    local fn, err = loadstring(src, "SikeHub")
    if not fn then
        notify("Loi nap hub: " .. tostring(err), 8)
        return nil
    end
    local ok, e = pcall(fn)
    if not ok then notify("Loi chay hub: " .. tostring(e), 8) end
    return ok
end

------------------------------------------------------------------
-- UI
------------------------------------------------------------------
local A = {
    bg     = Color3.fromRGB(13, 16, 23),
    panel  = Color3.fromRGB(17, 21, 30),
    stroke = Color3.fromRGB(42, 52, 74),
    accent = Color3.fromRGB(88, 196, 255),
    ok     = Color3.fromRGB(90, 220, 150),
    bad    = Color3.fromRGB(255, 96, 110),
    text   = Color3.fromRGB(240, 244, 252),
    dim    = Color3.fromRGB(150, 162, 184),
}

local function buildUI(prefill)
    local parent = CoreGui or Player:WaitForChild("PlayerGui")
    local old = parent:FindFirstChild("SikeKeyGate")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "SikeKeyGate"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.IgnoreGuiInset = true
    gui.Parent = parent

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(380, 250)
    frame.Position = UDim2.new(0.5, -190, 0.5, -125)
    frame.BackgroundColor3 = A.bg
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Parent = gui

    local ui = Instance.new("UICorner"); ui.CornerRadius = UDim.new(0, 16); ui.Parent = frame
    local st = Instance.new("UIStroke"); st.Color = A.stroke; st.Thickness = 1.5; st.Parent = frame

    local glow = Instance.new("Frame")
    glow.Size = UDim2.new(1, 0, 0, 78)
    glow.BackgroundColor3 = A.accent
    glow.BackgroundTransparency = 0.9
    glow.BorderSizePixel = 0
    glow.Parent = frame
    local g = Instance.new("UICorner"); g.CornerRadius = UDim.new(0, 16); g.Parent = glow

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Position = UDim2.fromOffset(20, 16)
    title.Size = UDim2.new(1, -100, 0, 26)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 20
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = A.text
    title.Text = "SIKE HUB"
    title.Parent = frame

    local sub = Instance.new("TextLabel")
    sub.BackgroundTransparency = 1
    sub.Position = UDim2.fromOffset(20, 42)
    sub.Size = UDim2.new(1, -40, 0, 18)
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 12
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.TextColor3 = A.dim
    sub.Text = "Nhap key de mo khoa  ·  bam LAY KEY de lay key mien phi"
    sub.Parent = frame

    local close = Instance.new("TextButton")
    close.Size = UDim2.fromOffset(28, 28)
    close.Position = UDim2.new(1, -40, 0, 14)
    close.BackgroundColor3 = A.panel
    close.Text = "×"
    close.Font = Enum.Font.GothamBold
    close.TextSize = 16
    close.TextColor3 = A.dim
    close.AutoButtonColor = false
    close.Parent = frame
    local c1 = Instance.new("UICorner"); c1.CornerRadius = UDim.new(0, 8); c1.Parent = close
    close.MouseButton1Click:Connect(function() gui:Destroy() end)

    local box = Instance.new("TextBox")
    box.Position = UDim2.fromOffset(20, 84)
    box.Size = UDim2.new(1, -40, 0, 42)
    box.BackgroundColor3 = A.panel
    box.BorderSizePixel = 0
    box.PlaceholderText = "SIKE-XXXX-XXXX-XXXX"
    box.Text = prefill or ""
    box.ClearTextOnFocus = false
    box.Font = Enum.Font.Gotham
    box.TextSize = 14
    box.TextColor3 = A.text
    box.PlaceholderColor3 = A.dim
    box.Parent = frame
    local b1 = Instance.new("UICorner"); b1.CornerRadius = UDim.new(0, 10); b1.Parent = box
    local b2 = Instance.new("UIStroke"); b2.Color = A.stroke; b2.Parent = box

    local status = Instance.new("TextLabel")
    status.BackgroundTransparency = 1
    status.Position = UDim2.fromOffset(22, 132)
    status.Size = UDim2.new(1, -44, 0, 18)
    status.Font = Enum.Font.Gotham
    status.TextSize = 12
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.TextColor3 = A.dim
    status.Text = ""
    status.Parent = frame

    local function mkBtn(text, xoff, col, txtcol)
        local b = Instance.new("TextButton")
        b.Position = UDim2.new(0, xoff, 1, -68)
        b.Size = UDim2.new(0.5, -30, 0, 44)
        b.BackgroundColor3 = col
        b.AutoButtonColor = false
        b.Font = Enum.Font.GothamBold
        b.TextSize = 14
        b.TextColor3 = txtcol or Color3.fromRGB(10, 14, 20)
        b.Text = text
        b.Parent = frame
        local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 10); cc.Parent = b
        return b
    end

    local btnCheck = mkBtn("XÁC NHẬN", 20, A.accent)
    local btnGet = mkBtn("LẤY KEY", 190, A.panel, A.text)
    local gs = Instance.new("UIStroke"); gs.Color = A.stroke; gs.Parent = btnGet

    local busy = false
    local function run(key)
        if busy then return end
        busy = true
        status.TextColor3 = A.dim
        status.Text = "Dang kiem tra..."
        task.spawn(function()
            local ok, msg = verify(key)
            if ok then
                status.TextColor3 = A.ok
                status.Text = msg or "Key hop le"
                writeFile(CFG.KEY_FILE, key)
                task.wait(0.6)
                gui:Destroy()
                notify("Key hop le - dang nap Sike Hub...", 5)
                loadHub()
            else
                status.TextColor3 = A.bad
                status.Text = msg or "Key khong hop le"
            end
            busy = false
        end)
    end

    btnCheck.MouseButton1Click:Connect(function() run(box.Text) end)
    box.FocusLost:Connect(function(enter) if enter then run(box.Text) end end)
    btnGet.MouseButton1Click:Connect(function()
        pcall(function()
            if setclipboard then setclipboard(CFG.GETKEY) end
        end)
        status.TextColor3 = A.accent
        status.Text = "Da copy link lay key - mo trinh duyet va dan."
        notify("Da copy link lay key: " .. CFG.GETKEY, 6)
    end)

    return gui
end

------------------------------------------------------------------
-- main
------------------------------------------------------------------
local saved = readFile(CFG.KEY_FILE)
if saved and #saved > 3 then
    local ok, msg = verify(saved)
    if ok then
        notify("Key con han - dang nap Sike Hub...", 4)
        if loadHub() then return end
    end
end

buildUI(saved)
