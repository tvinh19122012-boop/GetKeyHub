-- SIKE HUB - entry 1 dong
local urls = {
    "https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/Sike_Hub.lua",
    "https://cdn.jsdelivr.net/gh/tvinh19122012-boop/GetKeyHub@main/Sike_Hub.lua",
    "https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/refs/heads/main/Sike_Hub.lua",
}
local src, err
for _, u in ipairs(urls) do
    local ok, r = pcall(function() return game:HttpGet(u) end)
    if ok and type(r) == "string" and #r > 2000 then
        src = r
        break
    end
    err = r
end
if not src then
    error("Sike Hub: khong tai duoc loader (" .. tostring(err) .. ")")
end
local fn, cerr = (loadstring or load)(src, "SikeEntry")
if not fn then
    error("Sike Hub: " .. tostring(cerr))
end
fn()
