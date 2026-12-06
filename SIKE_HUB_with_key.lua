--[[ ============================================================
     SIKE HUB - LOADER v5  (GIU KEY + KHONG DUNG HINH)
     ------------------------------------------------------------
     Van bat nhap key, van verify qua server, nhung:
       - Cache key + cache source hub tren may
       - Mo len doc file local -> load ngay, ~0s
       - Verify lai + cap nhat hub chay NGAM sau khi da vao menu
       - Mang cham / server ngu -> van vao duoc (dung cache)
     ============================================================ ]]

local CFG = {
    API_BASE   = "https://getkeyhub.onrender.com",
    GETKEY     = "https://sikekey-k7m2.web.zaka.live/",
    HUB_URL    = "https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/Sike_Hub_Full.lua",
    KEY_FILE   = "sike_key.txt",
    HUB_FILE   = "sike_hub_cache.lua",
    HUB_TS     = "sike_hub_ts.txt",
    VERIFY_TTL = 21600,    -- 6 gio tin key local, qua 6h moi hoi server lai
    HUB_TTL    = 10800,    -- 3 gio cap nhat hub 1 lan (chay ngam)
    MIN_HUB    = 200000,
}

local Players     = game:GetService("Players")
local LP          = Players.LocalPlayer
local HttpService = game:GetService("HttpService")
local GENV        = (getgenv and getgenv()) or _G

local function svc(name)
    local ok, s = pcall(function() return game:GetService(name) end)
    if ok then return s end
    return nil
end

local function nowTs()
    local ok, t = pcall(function() return os.time() end)
    if ok and type(t) == "number" then return t end
    return 0
end

-- ================= HTTP =================
local function enc(s)
    local t = {}
    s = tostring(s)
    for i = 1, #s do t[i] = string.format("%%%02X", string.byte(s, i)) end
    return table.concat(t)
end

local function rawGet(url)
    local ok, res = pcall(function() return game:HttpGet(url) end)
    if ok and type(res) == "string" and #res > 0 then return res end

    local fns = {}
    pcall(function() if syn and syn.request then fns[#fns + 1] = syn.request end end)
    pcall(function() if http and http.request then fns[#fns + 1] = http.request end end)
    pcall(function() if request then fns[#fns + 1] = request end end)
    pcall(function() if http_request then fns[#fns + 1] = http_request end end)
    for _, fn in ipairs(fns) do
        local ok2, r = pcall(fn, { Url = url, Method = "GET" })
        if ok2 and type(r) == "table" and type(r.Body) == "string" and #r.Body > 0 then
            return r.Body
        end
    end
    local ok3, res3 = pcall(function() return game:HttpGet(url, true) end)
    if ok3 and type(res3) == "string" and #res3 > 0 then return res3 end
    return nil
end

local function httpGet(url)
    local r = rawGet(url)
    if r then return r end
    local sep = url:find("?", 1, true) and "&" or "?"
    return rawGet(url .. sep .. "t=" .. tostring(nowTs()))
end

-- ================= FILE =================
-- Neu executor khong cho ghi file thi giu tam trong RAM (van nhanh trong phien)
local MEM = {}

local function fread(name)
    local ok, s = pcall(function() return readfile(name) end)
    if ok and type(s) == "string" then return s end
    return MEM[name]
end

local function fwrite(name, data)
    MEM[name] = data
    pcall(function() writefile(name, data) end)
    return true
end

local function fdel(name)
    MEM[name] = nil
    pcall(function() delfile(name) end)
end

-- ================= HWID =================
local function getHWID()
    local h
    pcall(function()
        local a = svc("RbxAnalyticsService")
        if a then h = a:GetClientId() end
    end)
    if type(h) ~= "string" or h == "" then
        pcall(function() if gethwid then h = tostring(gethwid()) end end)
    end
    if type(h) ~= "string" or h == "" then
        pcall(function() if syn and syn.get_hwid then h = tostring(syn.get_hwid()) end end)
    end
    if type(h) ~= "string" or h == "" then
        h = tostring(LP.UserId) .. "|" .. tostring(LP.Name)
    end
    return (tostring(h):gsub("[^%w%-_%.%|]", ""))
end

-- ================= CACHE KEY =================
local function readKeyCache()
    local s = fread(CFG.KEY_FILE)
    if not s then return nil end
    local k, t = s:match("^([^|\n]*)||(%d+)")
    if not k then k, t = s:match("^([^\n|]*)|(%d+)") end
    if not k or k == "" then return nil end
    return { key = (k:gsub("%s", "")), ts = tonumber(t) or 0 }
end

local function writeKeyCache(key)
    fwrite(CFG.KEY_FILE, tostring(key) .. "|" .. tostring(nowTs()))
end

-- ================= CACHE HUB =================
local function hubTs()
    local s = fread(CFG.HUB_TS)
    return tonumber(s or "") or 0
end

local function readHubCache()
    local c = fread(CFG.HUB_FILE)
    if c and #c >= CFG.MIN_HUB then return c end
    return nil
end

local function downloadHub(quiet)
    if not quiet then
        pcall(function() return end)
    end
    local src = httpGet(CFG.HUB_URL)
    if src and #src >= CFG.MIN_HUB then
        fwrite(CFG.HUB_FILE, src)
        fwrite(CFG.HUB_TS, tostring(nowTs()))
        return src
    end
    return nil
end

-- lay source hub: uu tien cache local
local function getHubSource()
    local c = readHubCache()
    if c then return c, true end
    return downloadHub(), false
end

-- ================= UI =================
local function notify(text, dur)
    local sg = svc("StarterGui")
    if not sg then return end
    pcall(function()
        sg:SetCore("SendNotification", {
            Title = "Sike Hub", Text = tostring(text), Duration = dur or 4,
        })
    end)
end

local function clearOldHub()
    local names = { "Sike Hub [NEW]", "Sike Hub", "SikeHub" }
    local parents = {}
    local cg = svc("CoreGui")
    if cg then parents[#parents + 1] = cg end
    local pg = LP and LP:FindFirstChild("PlayerGui")
    if pg then parents[#parents + 1] = pg end
    for _, p in ipairs(parents) do
        for _, n in ipairs(names) do
            pcall(function()
                local g = p:FindFirstChild(n)
                if g and g:IsA("ScreenGui") then g:Destroy() end
            end)
        end
    end
end

local function uiParent()
    local cg = svc("CoreGui")
    if cg then
        local ok = pcall(function()
            local probe = Instance.new("ScreenGui")
            probe.Name = "SikeProbe_" .. tostring(nowTs())
            probe.Parent = cg
            probe:Destroy()
        end)
        if ok then return cg end
    end
    local pg = LP and LP:WaitForChild("PlayerGui", 5)
    return pg
end

local function buildUI(msg)
    local parent = uiParent()
    pcall(function()
        local old = parent:FindFirstChild("SikeKeyGate")
        if old then old:Destroy() end
    end)

    local gui = Instance.new("ScreenGui")
    gui.Name = "SikeKeyGate"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    pcall(function() gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)
    gui.Parent = parent

    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 330, 0, 178)
    main.Position = UDim2.new(0.5, -165, 0.5, -89)
    main.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    main.BorderSizePixel = 0
    main.Active = true
    pcall(function() main.Draggable = true end)
    main.Parent = gui
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
    local st = Instance.new("UIStroke", main)
    st.Color = Color3.fromRGB(60, 60, 70)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -20, 0, 34)
    title.Position = UDim2.new(0, 10, 0, 6)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 17
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = "SIKE HUB - NHAP KEY"
    title.Parent = main

    local hint = Instance.new("TextLabel")
    hint.Size = UDim2.new(1, -20, 0, 18)
    hint.Position = UDim2.new(0, 10, 0, 40)
    hint.BackgroundTransparency = 1
    hint.Font = Enum.Font.Gotham
    hint.TextSize = 12
    hint.TextColor3 = Color3.fromRGB(170, 170, 180)
    hint.TextXAlignment = Enum.TextXAlignment.Left
    hint.Text = "Lay key tai: " .. CFG.GETKEY
    hint.Parent = main

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -20, 0, 36)
    box.Position = UDim2.new(0, 10, 0, 66)
    box.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
    box.BorderSizePixel = 0
    box.Font = Enum.Font.Gotham
    box.TextSize = 14
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.PlaceholderText = "SIKE-XXXX-XXXX"
    box.Text = ""
    box.ClearTextOnFocus = false
    box.Parent = main
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 150, 0, 34)
    btn.Position = UDim2.new(0, 10, 0, 112)
    btn.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 14
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Text = "KIEM TRA KEY"
    btn.Parent = main
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

    local link = Instance.new("TextButton")
    link.Size = UDim2.new(0, 140, 0, 34)
    link.Position = UDim2.new(1, -150, 0, 112)
    link.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    link.BorderSizePixel = 0
    link.Font = Enum.Font.GothamBold
    link.TextSize = 13
    link.TextColor3 = Color3.fromRGB(230, 230, 235)
    link.Text = "LAY KEY"
    link.Parent = main
    Instance.new("UICorner", link).CornerRadius = UDim.new(0, 8)

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -20, 0, 20)
    status.Position = UDim2.new(0, 10, 0, 152)
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.Gotham
    status.TextSize = 12
    status.TextColor3 = Color3.fromRGB(255, 120, 120)
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Text = msg or ""
    status.Parent = main

    pcall(function()
        link.MouseButton1Click:Connect(function()
            pcall(function() setclipboard(CFG.GETKEY) end)
            status.TextColor3 = Color3.fromRGB(140, 220, 140)
            status.Text = "Da copy link lay key vao clipboard."
        end)
    end)

    return gui, box, status, btn
end

-- ================= VERIFY =================
local function verifyKey(key)
    local url = CFG.API_BASE .. "/api/verify?key=" .. enc(key) .. "&hwid=" .. enc(getHWID())
    local body = httpGet(url)
    if not body then return false, "Khong ket noi duoc server key.", "neterr" end

    local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
    if not ok or type(data) ~= "table" then return false, "Server tra ve du lieu la.", "bad" end
    if data.status ~= "success" then
        return false, tostring(data.message or "Loi server."), "bad"
    end
    if data.valid then return true, nil, nil end

    local r = tostring(data.reason or "")
    if r == "not_found" then return false, "Key khong ton tai.", r end
    if r == "expired" then return false, "Key da het han.", r end
    if r == "wrong_hwid" then return false, "Key nay khoa may khac roi.", r end
    if r == "device_limit" then return false, "Key da du so may.", r end
    if r == "missing_hwid" then return false, "Khong lay duoc HWID may.", r end
    if r == "missing" then return false, "Nhap key truoc da.", r end
    return false, "Key khong hop le (" .. r .. ")", r
end

-- ================= CHAY HUB =================
local function runHub(src)
    local loader = loadstring or load
    local fn, err = loader(src, "SikeHub")
    if not fn then return false, "Loi compile: " .. tostring(err) end
    clearOldHub()
    local ok, e = pcall(fn)
    if not ok then
        pcall(function() warn("[Sike Hub] " .. tostring(e)) end)
        return false, "Loi khi chay hub: " .. tostring(e)
    end
    return true
end

-- ================= CHAY NGAM =================
local function bgVerify(key)
    pcall(function()
        task.spawn(function()
            task.wait(3)
            local ok, msg, reason = verifyKey(key)
            if ok then
                writeKeyCache(key)
            elseif reason ~= "neterr" and reason ~= "bad" then
                fdel(CFG.KEY_FILE)
                notify("Key het han / bi thu hoi. Lay key moi tai " .. CFG.GETKEY, 10)
            end
        end)
    end)
end

local function bgRefreshHub()
    pcall(function()
        task.spawn(function()
            task.wait(5)
            if nowTs() - hubTs() < CFG.HUB_TTL then return end
            downloadHub(true)
        end)
    end)
end

-- ================= MAIN =================
if GENV.__SIKE_LOADING then
    notify("Dang nap Sike Hub, cho chut...", 3)
    return
end
GENV.__SIKE_LOADING = true

local lastMsg = ""

local function finish(src, key, useBg)
    local ok, err = runHub(src)
    GENV.__SIKE_LOADING = false
    if ok then
        if useBg then bgVerify(key); bgRefreshHub() end
        return true
    end
    lastMsg = err or ""
    return false
end

local cache = readKeyCache()
if cache and cache.key ~= "" then
    local age = nowTs() - cache.ts
    local fresh = (age >= 0 and age < CFG.VERIFY_TTL)

    if fresh then
        local src = getHubSource()
        if src and finish(src, cache.key, true) then return end
    else
        notify("Dang kiem tra key...", 3)
        local ok, msg, reason = verifyKey(cache.key)
        if ok then
            writeKeyCache(cache.key)
            local src = getHubSource()
            if src and finish(src, cache.key, true) then return end
            lastMsg = "Khong tai duoc hub. Thu lai sau."
        elseif reason == "neterr" then
            local src = getHubSource()
            if src and finish(src, cache.key, true) then return end
        else
            fdel(CFG.KEY_FILE)
            lastMsg = msg or "Key khong hop le."
        end
    end
end

GENV.__SIKE_LOADING = false

local gui, box, status, btn = buildUI(lastMsg)
btn.MouseButton1Click:Connect(function()
    local k = (box.Text or ""):gsub("%s", ""):upper()
    if k == "" then
        status.Text = "Nhap key truoc da."
        return
    end
    btn.Text = "..."
    status.TextColor3 = Color3.fromRGB(255, 220, 120)
    status.Text = "Dang kiem tra..."
    task.spawn(function()
        local okKey, msgKey = verifyKey(k)
        if not okKey then
            GENV.__SIKE_LOADING = false
            btn.Text = "KIEM TRA KEY"
            status.TextColor3 = Color3.fromRGB(255, 120, 120)
            status.Text = msgKey or "Key khong hop le."
            return
        end
        writeKeyCache(k)
        status.Text = "Key hop le, dang nap hub..."
        local src = getHubSource()
        if not src then
            btn.Text = "KIEM TRA KEY"
            status.TextColor3 = Color3.fromRGB(255, 120, 120)
            status.Text = "Khong tai duoc hub. Thu lai sau."
            return
        end
        pcall(function() gui:Destroy() end)
        if not finish(src, k, true) then
            GENV.__SIKE_LOADING = false
            local g2, _, s2, b2 = buildUI(lastMsg)
            b2.MouseButton1Click:Connect(function() end)
            pcall(function() s2.Text = lastMsg end)
        end
    end)
end)
