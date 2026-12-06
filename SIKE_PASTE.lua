--==================================================================
--  SIKE HUB - BAN DAN TRUC TIEP (file nho, dan khong bi dong)
--   * KHONG copy ca than hub vao day (555KB khong dan duoc).
--   * Key nam ngay trong file. Dan het file -> Execute -> vao hub.
--   * Chay 1 lan HttpGet (~0.3s) giong script goc cua BlueX.
--==================================================================

local SIKE_KEYS = {
    ["SIKE-THANHVINH-KEYVINHVIEN"] = true,
}
local SIKE_AUTO = "SIKE-THANHVINH-KEYVINHVIEN"   -- key tu dien san, khong hoi gi
local SIKE_FILE = "sike_key.txt"

local SIKE_HUB_URLS = {
    "https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/Sike_Hub_Full.lua",
    "https://cdn.jsdelivr.net/gh/tvinh19122012-boop/GetKeyHub@main/Sike_Hub_Full.lua",
    "https://raw.githack.com/tvinh19122012-boop/GetKeyHub/main/Sike_Hub_Full.lua",
    "https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/refs/heads/main/Sike_Hub_Full.lua",
}

local function norm(k)
    k = tostring(k or ""):gsub("%s", ""):upper()
    return (k:gsub("[^%w%-_]", ""))
end

local function autoKey()
    if SIKE_KEYS[norm(SIKE_AUTO)] then return SIKE_AUTO end
    local ok, s = pcall(readfile, SIKE_FILE)
    if ok and type(s) == "string" and SIKE_KEYS[norm(s)] then return s end
    return nil
end

-- 1) key co san trong file -> vao thang, khong gui server, khong cho
if not autoKey() then
    -- key la: hoi 1 lan, co o nhap, khong chan lung
    local key
    local sg = Instance.new("ScreenGui")
    sg.Name = "SikeKey"
    pcall(function() sg.Parent = game:GetService("CoreGui") end)
    if not sg.Parent then pcall(function() sg.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") end) end

    local fr = Instance.new("Frame")
    fr.Size = UDim2.new(0, 300, 0, 130)
    fr.Position = UDim2.new(0.5, -150, 0.5, -65)
    fr.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    fr.BorderSizePixel = 0
    fr.Parent = sg

    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, -20, 0, 24)
    t.Position = UDim2.new(0, 10, 0, 8)
    t.BackgroundTransparency = 1
    t.TextColor3 = Color3.fromRGB(255, 255, 255)
    t.Font = Enum.Font.GothamBold
    t.TextSize = 14
    t.Text = "SIKE HUB - nhap key"
    t.Parent = fr

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -20, 0, 32)
    box.Position = UDim2.new(0, 10, 0, 38)
    box.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.PlaceholderText = "SIKE-XXXX-XXXX-XXXX"
    box.Text = ""
    box.Font = Enum.Font.Gotham
    box.TextSize = 13
    box.Parent = fr

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 34)
    btn.Position = UDim2.new(0, 10, 0, 80)
    btn.BackgroundColor3 = Color3.fromRGB(60, 140, 90)
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 14
    btn.Text = "VAO HUB"
    btn.Parent = fr

    box.FocusLost:Connect(function()
        local k = norm(box.Text)
        if SIKE_KEYS[k] then
            key = k
            pcall(function() writefile(SIKE_FILE, k) end)
            pcall(function() sg:Destroy() end)
        else
            btn.Text = "KEY SAI"
        end
    end)

    btn.MouseButton1Click:Connect(function()
        local k = norm(box.Text)
        if SIKE_KEYS[k] then
            key = k
            pcall(function() writefile(SIKE_FILE, k) end)
            pcall(function() sg:Destroy() end)
        else
            btn.Text = "KEY SAI"
        end
    end)

    while not key do task.wait(0.1) end
end

-- 2) tai than hub (4 duong, duong nao chet thi nhay duong khac)
local src
local http
pcall(function()
    if syn and syn.request then
        http = function(u) return syn.request({ Url = u, Method = "GET" }).Body end
    elseif http_request then
        http = function(u) return http_request({ Url = u, Method = "GET" }).Body end
    elseif request then
        http = function(u) return request({ Url = u, Method = "GET" }).Body end
    end
end)

for _, u in ipairs(SIKE_HUB_URLS) do
    if not src then
        local ok, r = pcall(function()
            if http then return http(u .. "?v=7") end
            return game:HttpGet(u .. "?v=7", true)
        end)
        if not ok or type(r) ~= "string" then
            ok, r = pcall(function() return game:HttpGet(u .. "?v=7") end)
        end
        if ok and type(r) == "string" and #r > 10000 then src = r end
    end
end

if not src then
    error("SIKE: khong tai duoc hub, thu lai sau (mang/GitHub lag).")
end

local f, err = loadstring(src)
if not f then error("SIKE: loi compile: " .. tostring(err)) end
return f()
