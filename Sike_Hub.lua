--[[ ============================================================
     SIKE HUB - ENTRY (ban v7 - an toan, khong hook metamethod)
     ------------------------------------------------------------
     - Co key: nhap 1 lan, cache 6h, lan sau vao thang
     - Khong hookmetamethod / khong setreadonly / khong dong vao
       metatable cua game  => khong con ly do bi vang game
     - Doi ten hien thi: chi quet Text tren giao dien vai lan dau
       (chi doc + ghi chuoi, khong chan luong nao cua game)
     ============================================================ ]]

local CFG = {
    API_BASE   = "https://getkeyhub.onrender.com",
    GETKEY     = "https://sikekey-k7m2.web.zaka.live/",
    KEY_FILE   = "sike_key.txt",
    CORE_FILE  = "sike_core_cache.lua",
    VERIFY_TTL = 21600,     -- 6 gio tin key tren may
    MIN_CORE   = 200000,
    PLACE_EGG  = 107778070777162,
}

local HOST = "https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/"
local BACK = "https://raw.githubusercontent.com/teddyhubdev/diepvy/refs/heads/main/"

local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local HttpService = game:GetService("HttpService")

local GENV = (getgenv and getgenv()) or _G
local LOCAL_STATE = {}
local function gget(k)
    local ok, v = pcall(function() return GENV[k] end)
    if ok and v ~= nil then return v end
    return LOCAL_STATE[k]
end
local function gset(k, v)
    pcall(function() GENV[k] = v end)
    LOCAL_STATE[k] = v
end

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
    return rawGet(url)
end

-- ================= FILE (executor khong cho ghi thi giu trong RAM) =================
local MEM = {}

local function fread(name)
    local ok, s = pcall(function() return readfile(name) end)
    if ok and type(s) == "string" and #s > 0 then return s end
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

-- ================= KEY CACHE =================
local function readKeyCache()
    local s = fread(CFG.KEY_FILE)
    if type(s) ~= "string" or s == "" then return nil end
    local k, t = s:match("^([^|\n]*)|(%d+)")
    if not k or k == "" then return nil end
    return { key = (k:gsub("%s", "")), ts = tonumber(t) or 0 }
end

local function writeKeyCache(key)
    fwrite(CFG.KEY_FILE, tostring(key) .. "|" .. tostring(nowTs()))
end

-- ================= DOI TEN (an toan: chi quet Text) =================
local function rebrand(s)
    if type(s) ~= "string" or #s == 0 then return s end
    if not (string.find(s, "Teddy", 1, true) or string.find(s, "TEDDY", 1, true)
        or string.find(s, "teddy", 1, true) or string.find(s, "Banana Cat", 1, true)) then
        return s
    end
    s = string.gsub(s, "BANANA CAT HUB", "SIKE HUB")
    s = string.gsub(s, "Banana Cat Hub", "Sike Hub")
    s = string.gsub(s, "TEDDY HUB", "SIKE HUB")
    s = string.gsub(s, "Teddy Hub", "Sike Hub")
    s = string.gsub(s, "TEDDYHUB", "SIKE HUB")
    s = string.gsub(s, "TeddyHub", "Sike Hub")
    s = string.gsub(s, "teddyhub", "sikehub")
    s = string.gsub(s, "TEDDY", "SIKE")
    s = string.gsub(s, "Teddy", "Sike")
    s = string.gsub(s, "teddy", "sike")
    return s
end

local REBRAND_ON = true
pcall(function()
    if GENV.SikeNoRebrand == true then REBRAND_ON = false end
end)

local function sweepOnce()
    if not REBRAND_ON then return end
    local roots = {}
    local cg = svc("CoreGui")
    if cg then roots[#roots + 1] = cg end
    local pg = LP and LP:FindFirstChild("PlayerGui")
    if pg then roots[#roots + 1] = pg end

    local budget = 12000
    for _, root in ipairs(roots) do
        pcall(function()
            for _, d in ipairs(root:GetDescendants()) do
                budget = budget - 1
                if budget <= 0 then return end
                if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                    local ok, txt = pcall(function() return d.Text end)
                    if ok and type(txt) == "string" and txt ~= "" then
                        local nt = rebrand(txt)
                        if nt ~= txt then
                            pcall(function() d.Text = nt end)
                        end
                    end
                end
            end
        end)
    end
end

local function startSweep()
    pcall(function()
        task.spawn(function()
            for _, d in ipairs({ 0.5, 1.5, 3, 6, 10, 16, 25, 40 }) do
                task.wait(d)
                sweepOnce()
            end
        end)
    end)
end

-- ================= UI KEY =================
local function notify(text, dur)
    local sg = svc("StarterGui")
    if not sg then return end
    pcall(function()
        sg:SetCore("SendNotification", {
            Title = "Sike Hub",
            Text = tostring(rebrand(text)),
            Duration = dur or 4,
        })
    end)
end

local function uiParent()
    local cg = svc("CoreGui")
    if cg then
        local ok = pcall(function()
            local probe = Instance.new("ScreenGui")
            probe.Name = "SikeProbe"
            probe.Parent = cg
            probe:Destroy()
        end)
        if ok then return cg end
    end
    local pg = LP and LP:WaitForChild("PlayerGui", 5)
    return pg
end

local function spawnTask(fn)
    pcall(function()
        if type(task) == "table" and type(task.spawn) == "function" then
            task.spawn(fn)
        else
            coroutine.wrap(fn)()
        end
    end)
end

local function buildUI(msg)
    local parent = uiParent()
    if not parent then return nil, nil, nil, nil end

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
    local cMain = Instance.new("UICorner")
    cMain.CornerRadius = UDim.new(0, 10)
    cMain.Parent = main
    local st = Instance.new("UIStroke")
    st.Color = Color3.fromRGB(60, 60, 70)
    st.Parent = main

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
    local cBox = Instance.new("UICorner")
    cBox.CornerRadius = UDim.new(0, 8)
    cBox.Parent = box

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
    local cBtn = Instance.new("UICorner")
    cBtn.CornerRadius = UDim.new(0, 8)
    cBtn.Parent = btn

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
    local cLink = Instance.new("UICorner")
    cLink.CornerRadius = UDim.new(0, 8)
    cLink.Parent = link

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

-- ================= VERIFY KEY =================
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

-- ================= LAY CORE =================
local function coreUrls()
    local isEgg = false
    pcall(function() isEgg = (game.PlaceId == CFG.PLACE_EGG) end)
    if isEgg then
        return {
            HOST .. "Sike_StealAnEgg.lua",
            BACK .. "StealAnEgg.lua",
            "https://cdn.jsdelivr.net/gh/tvinh19122012-boop/GetKeyHub@main/Sike_StealAnEgg.lua",
        }
    end
    return {
        HOST .. "Sike_BloxFruits.lua",
        BACK .. "BloxFruits.lua",
        "https://cdn.jsdelivr.net/gh/tvinh19122012-boop/GetKeyHub@main/Sike_BloxFruits.lua",
    }
end

local function readCoreCache()
    local c = fread(CFG.CORE_FILE)
    if type(c) == "string" and #c >= CFG.MIN_CORE then return c end
    return nil
end

local function downloadCore()
    for _, u in ipairs(coreUrls()) do
        local ok, r = pcall(function() return httpGet(u) end)
        if ok and type(r) == "string" and #r >= CFG.MIN_CORE then
            pcall(function() fwrite(CFG.CORE_FILE, r) end)
            return r
        end
    end
    return nil
end

local function getCore()
    local c = readCoreCache()
    if c then return c end
    return downloadCore()
end

-- ================= CHAY HUB =================
local function runHub(src)
    if gget("__SIKE_CORE_RUN") then
        return false, "Hub da nap roi. Rejoin game neu muon nap lai."
    end

    local loader = loadstring or load
    local fn, err = loader(src, "SikeCore")
    if not fn then
        return false, "Loi compile: " .. tostring(err)
    end

    gset("__SIKE_CORE_RUN", true)
    local ok, e = pcall(fn)
    if not ok then
        gset("__SIKE_CORE_RUN", false)
        pcall(function() warn("[Sike Hub] " .. tostring(e)) end)
        return false, "Loi khi chay: " .. tostring(e)
    end
    return true
end

local function bgVerify(key)
    spawnTask(function()
        task.wait(5)
        local ok, _, reason = verifyKey(key)
        if ok then
            writeKeyCache(key)
        elseif reason ~= "neterr" and reason ~= "bad" then
            fdel(CFG.KEY_FILE)
            notify("Key het han / bi thu hoi. Lay key moi tai " .. CFG.GETKEY, 10)
        end
    end)
end

-- ================= MAIN =================
if gget("__SIKE_LOADING") then
    notify("Dang nap Sike Hub, cho chut...", 3)
    return
end
gset("__SIKE_LOADING", true)

local lastMsg = ""

local function boot(src, key)
    local ok, err = runHub(src)
    if ok then
        gset("__SIKE_LOADING", false)
        startSweep()
        bgVerify(key)
        sweepOnce()
        return true
    end
    lastMsg = err or ""
    gset("__SIKE_LOADING", false)
    return false
end

local cache = readKeyCache()
if cache and cache.key ~= "" then
    local age = nowTs() - cache.ts
    local fresh = (age >= 0 and age < CFG.VERIFY_TTL)

    if fresh then
        local src = getCore()
        if src and boot(src, cache.key) then return end
    else
        notify("Dang kiem tra key...", 3)
        local ok, msg, reason = verifyKey(cache.key)
        if ok then
            writeKeyCache(cache.key)
            local src = getCore()
            if src and boot(src, cache.key) then return end
            lastMsg = "Khong tai duoc hub. Thu lai sau."
        elseif reason == "neterr" then
            local src = getCore()
            if src and boot(src, cache.key) then return end
            lastMsg = "Mang yeu, khong tai duoc hub."
        else
            fdel(CFG.KEY_FILE)
            lastMsg = msg or "Key khong hop le."
        end
    end
end

gset("__SIKE_LOADING", false)

local gui, box, status, btn = buildUI(lastMsg)

local function tryKey()
    if not box or not btn then return end
    local k = (box.Text or ""):gsub("%s", ""):upper()
    if k == "" then
        status.TextColor3 = Color3.fromRGB(255, 120, 120)
        status.Text = "Nhap key truoc da."
        return
    end
    btn.Text = "..."
    status.TextColor3 = Color3.fromRGB(255, 220, 120)
    status.Text = "Dang kiem tra..."

    spawnTask(function()
        local okKey, msgKey = verifyKey(k)
        if not okKey then
            gset("__SIKE_LOADING", false)
            btn.Text = "KIEM TRA KEY"
            status.TextColor3 = Color3.fromRGB(255, 120, 120)
            status.Text = msgKey or "Key khong hop le."
            return
        end

        writeKeyCache(k)
        status.Text = "Key hop le, dang nap Sike Hub..."

        local src = getCore()
        if not src then
            btn.Text = "KIEM TRA KEY"
            status.TextColor3 = Color3.fromRGB(255, 120, 120)
            status.Text = "Khong tai duoc hub. Thu lai sau."
            return
        end

        pcall(function() if gui then gui:Destroy() end end)
        if not boot(src, k) then
            local g2, _, s2, b2 = buildUI(lastMsg)
            if b2 then
                pcall(function() s2.Text = lastMsg end)
                b2.MouseButton1Click:Connect(tryKey)
            end
        end
    end)
end

if btn then
    btn.MouseButton1Click:Connect(tryKey)
end
