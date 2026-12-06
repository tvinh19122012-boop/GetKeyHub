-- SIKE HUB - entry 1 file: key nam trong file, khong giai ma, khong cho server
-- (tu dong thu 3 nguon neu 1 nguon loi)
local urls = {
"https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/SIKE_HUB_KEY.lua",
"https://cdn.jsdelivr.net/gh/tvinh19122012-boop/GetKeyHub@main/SIKE_HUB_KEY.lua",
"https://raw.githack.com/tvinh19122012-boop/GetKeyHub/main/SIKE_HUB_KEY.lua",
}
local code
for _,u in ipairs(urls) do
local ok, r = pcall(function() return game:HttpGet(u) end)
if ok and type(r) == "string" and #r > 1000 then code = r break end
end
if not code then error("SIKE: khong tai duoc hub, thu lai sau") end
return loadstring(code)()
