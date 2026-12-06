-- SIKE HUB - ban "y nhu goc", khong key, khong doi ten, khong hook
-- Dung de TEST: neu ban nay cung vang game thi loi nam o hub goc (nang may),
-- khong phai o loader cua Sike.
local url = (game.PlaceId == 107778070777162)
    and "https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/Sike_StealAnEgg.lua"
    or  "https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/Sike_BloxFruits.lua"

loadstring(game:HttpGet(url))()
