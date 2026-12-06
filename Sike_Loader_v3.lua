--[[ ============================================================
     SIKE HUB - LOADER v3
     - Chay duoc tren DeltaX / moi executor Android
     - Hub khong giai ma tren may -> khong dong bang
     - Key verify qua server, key luu lai may
     ============================================================ ]]

local CFG = {
    API_BASE = "https://getkeyhub.onrender.com",
    PAYLOAD  = "https://sikehub-k7m2.web.zaka.live/hub_a8f3c9.txt",
    PAYLOAD_VER = "1",  -- tang so nay moi lan hub duoc cap nhat
    GETKEY   = "https://sikekey-k7m2.web.zaka.live/",
    KEY_FILE = "sikehub_key.txt",
}

local Players   = game:GetService("Players")
local LP        = Players.LocalPlayer
local HttpService = game:GetService("HttpService")

local GENV = (getgenv and getgenv()) or _G

local function svc(name)
    local ok, s = pcall(function() return game:GetService(name) end)
    if ok then return s end
    return nil
end

-- ================= HTTP (nhieu duong, chiu executor yeu) =================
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
    local bust = sep .. "t=" .. tostring(os.time()) .. tostring(math.random(100, 999))
    return rawGet(url .. bust)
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

-- ================= UI PHU =================
local function notify(text, dur)
    local sg = svc("StarterGui")
    if not sg then return end
    pcall(function()
        sg:SetCore("SendNotification", {
            Title = "Sike Hub", Text = tostring(text), Duration = dur or 4,
        })
    end)
end

local function readSaved()
    local ok, s = pcall(readfile, CFG.KEY_FILE)
    if ok and type(s) == "string" then return (s:gsub("%s", "")) end
end

local function saveKey(k) pcall(writefile, CFG.KEY_FILE, k) end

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
            probe.Name = "SikeProbe_" .. tostring(os.time())
            probe.Parent = cg
            probe:Destroy()
        end)
        if ok then return cg end
    end
    local pg = LP and LP:WaitForChild("PlayerGui", 5)
    return pg
end

-- ================= KEY UI =================
local function buildUI(msg)
    local parent = uiParent()
    local old
    pcall(function()
        old = parent:FindFirstChild("SikeKeyGate")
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
            notify("Da copy link lay key: " .. CFG.GETKEY, 5)
            status.TextColor3 = Color3.fromRGB(140, 220, 140)
            status.Text = "Da copy link lay key vao clipboard."
        end)
    end)

    return gui, box, status, btn
end

-- ================= VERIFY =================
local function verifyKey(key)
    local url = CFG.API_BASE .. "/api/verify?key=" .. enc(key) .. "&hwid=" .. enc(getHWID())
    local body
    for i = 1, 3 do
        body = httpGet(url)
        if body and body ~= "" then break end
        if i < 3 then
            notify("Server dang khoi dong, cho chut...", 4)
            task.wait(3)
        end
    end
    if not body then return false, "Khong ket noi duoc server key." end

    local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
    if not ok or type(data) ~= "table" then return false, "Server tra ve du lieu la." end
    if data.status ~= "success" then return false, tostring(data.message or "Loi server.") end
    if data.valid then return true end

    local r = tostring(data.reason or "")
    if r == "not_found" then return false, "Key khong ton tai."
    elseif r == "expired" then return false, "Key da het han."
    elseif r == "wrong_hwid" then return false, "Key nay khoa may khac roi."
    elseif r == "device_limit" then return false, "Key da du so may."
    elseif r == "missing_hwid" then return false, "Khong lay duoc HWID may."
    end
    return false, "Key khong hop le (" .. r .. ")"
end

-- ================= LOAD HUB =================
local function loadHub(key, hud)
    notify("Dang kiem tra key...", 5)
    local okKey, errKey = verifyKey(key)
    if not okKey then return false, errKey end

    notify("Dang tai hub...", 5)
    local pUrl = CFG.PAYLOAD .. "?v=" .. tostring(CFG.PAYLOAD_VER)
    local raw = httpGet(pUrl)
    if (not raw) or #raw < 100000 then
        task.wait(2)
        raw = httpGet(pUrl)
    end
    if (not raw) or #raw < 100000 then
        return false, "Khong tai duoc hub. Thu lai sau."
    end

    local src = raw:gsub("\1", "")
    if #src < 100000 then return false, "Hub bi loi khi tai. Thu lai sau." end

    if hud then pcall(function() hud:Destroy() end) end
    notify("Dang chay Sike Hub...", 4)
    task.wait()

    local fn, cerr = loadstring(src, "SikeHub")
    if not fn then return false, "Loi compile: " .. tostring(cerr) end

    clearOldHub()
    local ok, e = pcall(fn)
    GENV.__SIKE_LOADING = false
    if not ok then
        warn("[Sike Hub] " .. tostring(e))
        return false, "Loi khi chay hub: " .. tostring(e)
    end
    return true
end

-- ================= MAIN =================
if GENV.__SIKE_LOADING then
    notify("Dang nap Sike Hub, cho chut...", 3)
    return
end
GENV.__SIKE_LOADING = true

local function bail(msg)
    GENV.__SIKE_LOADING = false
    return msg
end

local saved = readSaved()
if saved and saved ~= "" then
    local okRun, msg = loadHub(saved, nil)
    if okRun then
        GENV.__SIKE_LOADING = false
        return
    end
    bail(msg)
    if msg and (msg:find("tai duoc") or msg:find("ket noi")) then
        notify(msg, 6)
        return
    end
    pcall(delfile, CFG.KEY_FILE)
end

GENV.__SIKE_LOADING = false

local gui, box, status, btn = buildUI("")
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
        local okRun, msg = loadHub(k, gui)
        if okRun then
            saveKey(k)
            return
        end
        GENV.__SIKE_LOADING = false
        btn.Text = "KIEM TRA KEY"
        status.TextColor3 = Color3.fromRGB(255, 120, 120)
        status.Text = msg or "Key khong hop le."
    end)
end)
