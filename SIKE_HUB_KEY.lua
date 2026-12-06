--==================================================================
--  SIKE HUB - BAN 1 FILE DUY NHAT (KEY NAM NGAY TRONG FILE)
--   * Khong tai file khac, khong giai ma, khong cho server
--   * Key trong danh sach duoi day -> vao thang, 0 giay
--   * Muon them key: sua bang SIKE_KEYS ben duoi
--   * Dung format/beautify phan than script: hub se bao "You Are Lost!"
--==================================================================
local SIKE_KEYS = {
    ["SIKE-THANHVINH-KEYVINHVIEN"] = true,
}
local SIKE_AUTO   = "SIKE-THANHVINH-KEYVINHVIEN"   -- key tu dien san
local SIKE_ONLINE = true                            -- key la (khong co trong bang) thi hoi server 1 lan
local SIKE_API    = "https://getkeyhub.onrender.com"
local SIKE_GETKEY = "https://sikekey-k7m2.web.zaka.live"
local SIKE_FILE   = "sike_key.txt"
local SIKE_TTL    = 43200                           -- 12 gio tin key da verify, khoi hoi lai server

do
    local function pause(t)
        if task and task.wait then return task.wait(t) end
        if wait then return wait(t) end
    end

    local function go(f)
        if task and task.spawn then return task.spawn(f) end
        if spawn then return spawn(f) end
        return f()
    end

    local function svc(n)
        local ok, s = pcall(function() return game:GetService(n) end)
        if ok then return s end
    end

    local function norm(k)
        k = tostring(k or "")
        k = k:gsub("%s", "")
        k = k:upper()
        k = k:gsub("[^%w%-_]", "")
        return k
    end

    local function nowTs()
        local ok, t = pcall(function() return os.time() end)
        if ok and type(t) == "number" then return t end
        return 0
    end

    local function readSaved()
        local ok, s = pcall(function() return readfile(SIKE_FILE) end)
        if ok and type(s) == "string" and s ~= "" then return s end
        return nil
    end

    local function writeSaved(k)
        pcall(function() writefile(SIKE_FILE, tostring(k) .. "|" .. tostring(nowTs())) end)
    end

    local function localOK(k)
        return SIKE_KEYS[norm(k)] == true
    end

    local function enc(s)
        local t = {}
        s = tostring(s)
        for i = 1, #s do t[i] = string.format("%%%02X", string.byte(s, i)) end
        return table.concat(t)
    end

    local function hwid()
        local h
        pcall(function()
            local a = svc("RbxAnalyticsService")
            if a then h = a:GetClientId() end
        end)
        if type(h) ~= "string" or h == "" then
            pcall(function() if gethwid then h = tostring(gethwid()) end end)
        end
        if type(h) ~= "string" or h == "" then
            local lp = svc("Players") and svc("Players").LocalPlayer
            h = tostring(lp and lp.UserId or "") .. "|" .. tostring(lp and lp.Name or "player")
        end
        return (tostring(h):gsub("[^%w%-_%.%|]", ""))
    end

    local function httpGet(url)
        local ok, r = pcall(function() return game:HttpGet(url) end)
        if ok and type(r) == "string" and #r > 0 then return r end
        local ok2, r2 = pcall(function() return game:HttpGet(url, true) end)
        if ok2 and type(r2) == "string" and #r2 > 0 then return r2 end
        local fns = {}
        pcall(function() if syn and syn.request then fns[#fns + 1] = syn.request end end)
        pcall(function() if http and http.request then fns[#fns + 1] = http.request end end)
        pcall(function() if request then fns[#fns + 1] = request end end)
        for _, fn in ipairs(fns) do
            local ok3, res = pcall(fn, { Url = url, Method = "GET" })
            if ok3 and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 then
                return res.Body
            end
        end
        return nil
    end

    -- chi hoi server khi key khong nam trong bang
    local function onlineOK(k)
        if not SIKE_ONLINE then return false, "Key khong dung." end
        local body = httpGet(SIKE_API .. "/api/verify?key=" .. enc(k) .. "&hwid=" .. enc(hwid()))
        if not body then return false, "Khong ket noi duoc server key." end
        if body:find('"valid"%s*:%s*true') then return true end
        local r = body:match('"reason"%s*:%s*"([%w_]+)"') or ""
        if r == "expired" then return false, "Key da het han." end
        if r == "not_found" then return false, "Key khong ton tai." end
        if r == "wrong_hwid" or r == "device_limit" then return false, "Key khoa may khac roi." end
        return false, "Key khong hop le."
    end

    local passed = false

    -- 1) key da luu may nay
    local saved = readSaved()
    if saved then
        local k, ts = saved:match("^([^|\n]*)|(%d+)")
        if not k then k = saved:match("^([^\n|]*)") end
        k = norm(k)
        if k ~= "" and localOK(k) then
            passed = true
        elseif k ~= "" and (nowTs() - (tonumber(ts) or 0)) < SIKE_TTL then
            passed = true
        end
    end

    -- 2) key tu dien san trong file
    if not passed and localOK(SIKE_AUTO) then
        passed = true
        writeSaved(norm(SIKE_AUTO))
    end

    -- 3) hoi nguoi dung (chi khi 2 buoc tren that bai)
    if not passed then
        local parent
        local cg = svc("CoreGui")
        if cg then
            local okp = pcall(function()
                local probe = Instance.new("ScreenGui")
                probe.Name = "SikeProbe"
                probe.Parent = cg
                probe:Destroy()
            end)
            if okp then parent = cg end
        end
        if not parent then
            local plr = svc("Players") and svc("Players").LocalPlayer
            if plr then
                pcall(function() parent = plr:WaitForChild("PlayerGui", 5) end)
            end
        end

        local gui, box, btn, status
        pcall(function()
            gui = Instance.new("ScreenGui")
            gui.Name = "SikeKeyGate"
            gui.ResetOnSpawn = false
            pcall(function() gui.IgnoreGuiInset = true end)
            gui.Parent = parent

            local main = Instance.new("Frame")
            main.Size = UDim2.new(0, 330, 0, 182)
            main.Position = UDim2.new(0.5, -165, 0.5, -91)
            main.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
            main.BorderSizePixel = 0
            main.Active = true
            pcall(function() main.Draggable = true end)
            main.Parent = gui
            Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)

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
            hint.Text = "Lay key tai: " .. SIKE_GETKEY
            hint.Parent = main

            box = Instance.new("TextBox")
            box.Size = UDim2.new(1, -20, 0, 36)
            box.Position = UDim2.new(0, 10, 0, 66)
            box.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
            box.BorderSizePixel = 0
            box.Font = Enum.Font.Gotham
            box.TextSize = 14
            box.TextColor3 = Color3.fromRGB(255, 255, 255)
            box.PlaceholderText = "SIKE-XXXX-XXXX"
            box.Text = SIKE_AUTO
            box.ClearTextOnFocus = false
            box.Parent = main
            Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)

            btn = Instance.new("TextButton")
            btn.Size = UDim2.new(0, 150, 0, 34)
            btn.Position = UDim2.new(0, 10, 0, 112)
            btn.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
            btn.BorderSizePixel = 0
            btn.Font = Enum.Font.GothamBold
            btn.TextSize = 14
            btn.TextColor3 = Color3.fromRGB(255, 255, 255)
            btn.Text = "VAO HUB"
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

            status = Instance.new("TextLabel")
            status.Size = UDim2.new(1, -20, 0, 20)
            status.Position = UDim2.new(0, 10, 0, 154)
            status.BackgroundTransparency = 1
            status.Font = Enum.Font.Gotham
            status.TextSize = 12
            status.TextColor3 = Color3.fromRGB(255, 120, 120)
            status.TextXAlignment = Enum.TextXAlignment.Left
            status.Text = ""
            status.Parent = main

            pcall(function()
                link.MouseButton1Click:Connect(function()
                    pcall(function() setclipboard(SIKE_GETKEY) end)
                    status.TextColor3 = Color3.fromRGB(140, 220, 140)
                    status.Text = "Da copy link lay key."
                end)
            end)

            pcall(function()
                btn.MouseButton1Click:Connect(function()
                    local k = norm(box.Text)
                    if k == "" then
                        status.Text = "Nhap key truoc da."
                        return
                    end
                    if btn.Text == "..." then return end
                    if localOK(k) then
                        writeSaved(k)
                        passed = true
                        pcall(function() gui:Destroy() end)
                        return
                    end
                    btn.Text = "..."
                    go(function()
                        local ok, msg = onlineOK(k)
                        if ok then
                            writeSaved(k)
                            passed = true
                            pcall(function() gui:Destroy() end)
                        else
                            btn.Text = "VAO HUB"
                            status.TextColor3 = Color3.fromRGB(255, 120, 120)
                            status.Text = msg or "Key khong hop le."
                        end
                    end)
                end)
            end)
        end)

        while not passed do pause(0.1) end
    end
end

--==================================================================
--  THAN HUB (giu nguyen tung byte, khong chinh sua)
--==================================================================
--==================================================================
--  Sike Hub [Blox Fruits] - BAN 1 FILE DUY NHAT
--  * String da giai ma het, khong con bang base85
--  * UI nam thang trong file, khong fetch GitHub nua
--  * Webhook Discord cua tac gia goc da go, khong gui log di dau
--  * 1 file .lua duy nhat, up GitHub la chay
--
--  Dung:
--    loadstring(game:HttpGet("https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/Sike_Hub_Full.lua"))()
--
--  Truoc khi up GitHub: find-replace chuoi  tvinh19122012-boop/GetKeyHub
--  thanh  <ten-github>/<ten-repo>  cua may (co 2 cho trong file).
--
--  Tuy chon (dat TRUOC khi chay):
--    _G.Team = "Pirates"
--    __SIKE_WEBHOOK = "https://discord.com/api/webhooks/xxx/yyy"
--
--  DUNG format/beautify phan than script: hub co kiem tra noi bo,
--  xuong dong trong than script se lam no bao "You Are Lost!".
--==================================================================
return(function(...)local D,N,I,o,G,l,t,Z,n,x,J,Q,r,j=string.byte,string.sub,string.char,string.gsub,string.rep,setmetatable,pcall,type,tostring,assert,loadstring,unpack,string.pack,{}local s={}local c=bit32 local m,u,K,R,W=_ENV,getfenv,metatable,unpack,"!!!"local B,f,h="-",true,nil local O,T=nil,0 local S={OR281P4GppC0BXK="v!!!"}return(function(D,o,G,l,t,Z,n,K,T,Q,f,u,j,c,B,O,m,r,I,h,s,J,W,x,R)R,s,I,O,f,W,j,J,x,Q,T,h,B,u,K,r,c,m=function(D,N)local o=j(N)local G=function(G,l,t)return I(D,{G,l,t},N,o)end return G end,function(D)local N,I=1,D[1]while I do J[I],N=J[I]-1,1+N if J[I]==0 then J[I],x[I]=nil,nil end I=D[N]end end,function(I,G,l,t)local Ky={}local Iy,Zy,d,v,Ry,j,V,oy,sy,Ny,J,g,y,a,ty,r,Qy,L,s,P,n,Y,Gy,p,Jy,i,z,k,ny,w,C,xy,Dy,e,cy,jy,A,X,E,q,U,S,F,uy,ry,my,b,ly,M,H while I do if I<8546333 then if I<4284135 then if I<2133250 then if I<1067608 then if I<538670 then if I<281651 then if I<124478 then if I<59950 then if I<26730 then if I<5070 then if I<2524 then if I<1538 then Y=Q()k="task"C=Q()I=nil x[Y]=n x[C]=I n=D[k]k="defer"I=n[k]k=u(6467020,{l[5],C})n=I(k)I=0 k=Q()x[k]=I P=Q()n="Process"d=O(9445261,{l[6],l[7],l[8];l[5];l[9]})H="Connect"E="Connections"I=O(527347,{k})x[P]=I I=x[J]I[n]=d I=x[J]d=T(3597512,{l[10];l[6]})n="GetAllBladeHits"I[n]=d n="GetClosestEnemy"d=O(6386957,{})I=x[J]I[n]=d I=x[J]d=R(5020703,{})n="GetCombo"I[n]=d n="UseFruitM1"d=h(1976303,{l[11];l[12],l[10];l[8];l[5]})I=x[J]I[n]=d I=x[J]n="UseNormalClick"d=K(15285703,{Y;C;r,j;l[13];l[14]})I[n]=d d=R(8316550,{l[15];l[9];l[5],P;k})n="Attack"I=x[J]I[n]=d d="table"n=D[d]d="insert"b=h(10352659,{l[15],J})I=n[d]e=x[l[9]]d=e[E]e=x[l[16]]H=e[H]E={H(e,b)}n=I(d,o(E))E="Character"e=x[l[5]]d=e[E]n=d I=d and 8332775 or 2770134 else I=2408889 Y=r Y=nil end else if I<2942 then J=G[1]n="_G"I=D[n]n="DifficultyDungeon"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="ModeDungeon"I[n]=r J=nil n="SaveSettings"I=D[n]n=I()n={}I=D["R0KBKnalgffJ"]else g="CFrame"H=D[g]a="_G"g="new"n=H[g]g=0 p=D[a]a="FarmDistace"z=0 q=p[a]F=-q H=n(g,z,F)n="Pos"I=15886542 D[n]=H end end else if I<14282 then if I<10664 then I=D["rC4o2cPZCb8fJ"]n={}else I=x[l[9]]r=x[l[10]]J[I]=r I=x[l[11]]r={I(J)}I=D["xM3y0t1Zb54EE"]n={o(r)}end else n="wait"I=D[n]J=.1 n=I(J)I=n and 10399179 or 15032030 end end else if I<50774 then if I<31163 then if I<27767 then n="_G"I=D[n]n="AutoCollectChest"J=G[1]r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="ChestT"I[n]=r n="SaveSettings"I=D[n]s="_G"n=I()n="StopTween"J=nil I=D[n]j=D[s]s="AutoCollectChest"r=j[s]n=I(r)n={}I=D["hFms8b29FH47"]else J="_G"n=D[J]J="ReconnectDungeon"I=n[J]I=I and 736855 or 5179424 end else if I<46654 then n={}I=D["yBfi6wUAJiOi"]else U="CharacterAdded"M=b[U]U="Connect"U=M[U]Ny="SeaBeasts"y="VirtualInputManager"U=U(M,g)U="game"M=D[U]A="Workspace"U="GetService"U=M[U]U=U(M,y)y="game"M=Q()v="Enemies"oy="CollectionService"x[M]=U U=D[y]y="GetService"y=U[y]y=y(U,A)U=Q()x[U]=y Jy="PlayerGui"A=x[U]y=A[v]X="RunService"A=Q()x[A]=y Dy="ReplicatedStorage"v="FindFirstChild"y=x[U]v=y[v]v=v(y,Ny)y=Q()Ny="game"x[y]=v v=D[Ny]Ny="GetService"Ny=v[Ny]Gy="Remotes"Ny=Ny(v,X)X="game"v=Q()x[v]=Ny Ny=D[X]X="GetService"X=Ny[X]X=X(Ny,Dy)Ny=Q()x[Ny]=X ly=x[Ny]Dy=ly[Gy]Gy="workspace"ly="CommF_"X=Dy[ly]ty="__ServerBrowser"Dy=Q()x[Dy]=X Zy="TweenService"my=h(5724949,{Ny})ly=D[Gy]Gy="CurrentCamera"X=ly[Gy]ly=Q()Gy="game"x[ly]=X X=D[Gy]Gy="GetService"Gy=X[Gy]Gy=Gy(X,oy)X=Q()x[X]=Gy Gy=x[Ny]oy="WaitForChild"oy=Gy[oy]oy=oy(Gy,ty)Gy=Q()xy="WaitForChild"ty="game"x[Gy]=oy oy=D[ty]ty="GetService"ty=oy[ty]ty=ty(oy,Zy)oy=Q()Zy="Name"ny="DisplayName"jy=u(10600657,{Ny})x[oy]=ty ty=b[Zy]Zy="playerUser"D[Zy]=ty Zy=b[ny]ny="playerDisplay"D[ny]=Zy ny=x[H]xy=ny[xy]xy=xy(ny,Jy)Jy="pcall"ny=Q()x[ny]=xy xy=D[Jy]cy={xy(jy)}xy=Q()Jy=cy[1]ry=cy[2]jy="pcall"sy=B(5302104,{Ny})x[xy]=ry ry=D[jy]uy={ry(sy)}sy="pcall"ry=Q()jy=uy[1]cy=uy[2]x[ry]=cy cy=D[sy]Ky[1]={cy(my)}my=I uy=Ky[1][2]sy=Ky[1][1]cy=Q()Ky[1]=not Jy I=Ky[1]and 10942579 or 6891882 x[cy]=uy uy=Ky[1]end end else if I<52254 then if I<51264 then I=15364709 else r="Atmosphere"s="Haze"C="Night"j="DarkFog"S="KitsuneFog"e="rip_indra"d="TempleOfTimeStairs"k="PrehistoricFog"I=16085491 P="SubmergedIsland"Y="LiberationFog"n={r;j;s,S,Y,C;k,P;d;e}r="Foglist"C="Foglist"D[r]=n j="ipairs"r=D[j]Y=D[C]C={r(Y)}s=C[2]S=C[3]j=C[1]end else I=x[l[7]]P="Position"d="Position"j="string"r=D[j]Y="Name"n="Text"j="format"J=r[j]S=x[l[8]]j="%s\n%.1f m\n%d / %d"s=S[Y]k=x[l[4]]C=k[P]P=x[l[5]]k=P[d]Y=C-k C="Magnitude"S=Y[C]k="math"C=D[k]e="MaxHealth"k="floor"Y=C[k]d="Health"P=x[l[6]]k=P[d]P="math"C=Y(k)k=D[P]P="floor"Y=k[P]d=x[l[6]]P=d[e]k={Y(P)}r=J(j,s,S,C,o(k))I[n]=r I=9995055 end end end else if I<91097 then if I<76622 then if I<68026 then if I<62124 then J="GetMobAlive"I=D[J]j="Hydra Leader"r={j}J=I(r)I="v"D[I]=J r="v"I=D[r]I=I and 16062562 or 6808172 else S="BodyClip"s="FindFirstChild"j=x[l[1]]s=j[s]s=s(j,S)n=not s I=n and 10029628 or 10129785 end else if I<70950 then I=n and 4812208 or 4120372 else r="_G"J=D[r]r="ChonDao"n=J[r]J="Desert"I=n==J I=I and 1103388 or 15245202 end end else if I<85082 then if I<80435 then Ky[445]=-173.41360473633 Ky[446]=-192.88906860352 Ky[438]="Mon"Ky[435]="Island Boy"Ky[441]="NameMon"D[Ky[438]]=Ky[435]Ky[440]="NameQuest"Ky[444]=61.135334014893 Ky[438]=2 Ky[439]="LevelQuest"Ky[443]="CFrame"D[Ky[439]]=Ky[438]Ky[439]="TikiQuest1"D[Ky[440]]=Ky[439]Ky[440]="Island Boy"D[Ky[441]]=Ky[440]Ky[442]=D[Ky[443]]Ky[443]="new"I=7654952 Ky[441]=Ky[442][Ky[443]]Ky[443]=-16547.748046875 Ky[442]=Ky[441](Ky[443],Ky[444],Ky[445])Ky[441]="CFrameQuest"Ky[444]="CFrame"D[Ky[441]]=Ky[442]Ky[443]=D[Ky[444]]Ky[444]="new"Ky[441]=Ky[443][Ky[444]]Ky[444]=-16901.26171875 Ky[445]=84.067565917969 Ky[443]=Ky[441](Ky[444],Ky[445],Ky[446])Ky[441]="CFrameMon"D[Ky[441]]=Ky[443]else n="wait"J=.1 I=D[n]n=I(J)I=n and 2032717 or 7350499 end else P=nil I=12075388 k=nil end end else if I<104547 then if I<100259 then if I<98104 then I=e I=k and 5261910 or 13734230 else I=3214252 end else j=false n="Sit"I=x[l[2]]I[n]=j I=9764105 end else if I<121066 then if I<120053 then J="Hidden Key"n="CheckItemPlayer"I=D[n]n=I(J)I=n and 12534384 or 15885903 else j=x[l[5]]I=13309409 r=j==J n=r end else I=x[l[1]]n="FindFirstChild"n=I[n]J=G[1]r="Notifications"n=n(I,r)r=n I=not r I=I and 6589027 or 1873295 end end end end else if I<200831 then if I<158196 then if I<150689 then if I<145088 then if I<136700 then g="Character"b=I H=k[g]E=H I=H and 7031885 or 6292006 else ly="pcall"ty="gethook"Dy=D[ly]oy=H[ty]ty={Dy(oy)}Gy=ty[2]ly=ty[1]I=ly and 11170216 or 854179 end else if I<148089 then d=x[l[2]]e="Position"P=d[e]k=r-P P="Magnitude"C=k[P]Y=j<=C I=Y and 3278046 or 12189875 else s="tostring"n=D[s]Y=1 S=j[Y]s=n(S)n="RemoteEvent"I=s==n I=I and 6040218 or 14662545 end end else if I<157484 then if I<152680 then s="IslandRaiding"r=x[l[1]]j="GetAttribute"j=r[j]j=j(r,s)r=false J=j==r n=J I=J and 12749053 or 12849321 else I=x[l[1]]n=I()n={}I=D["B9jsCbeZ1NLhA"]end else P="_G"Y="TweenInfo"I=x[l[4]]j=x[l[2]]S=D[Y]d="Enum"Y="new"s=S[Y]k=D[P]P="TweenSpeed"C=k[P]Y=r/C P=D[d]d="EasingStyle"n="Create"n=I[n]k=P[d]P="Linear"C=k[P]S=s(Y,C)Y="CFrame"s={[Y]=J}n=n(I,j,S,s)Y="_G"I="Play"j=n I=j[I]I=I(j)S=D[Y]Y="StopTween"s=S[Y]n=s I=s and 14475204 or 13206165 end end else if I<183829 then if I<165194 then if I<159375 then n="GetMobAlive"I=D[n]r="Elitelist"J=D[r]n=I(J)I="v"J="v"D[I]=n I=D[J]I=I and 1350970 or 4606594 else n="wait"I=D[n]J=.2 n=I(J)I=n and 12479507 or 10581329 end else if I<182270 then d="_G"I=15731601 P=D[d]d="Auto_Rainbow_Haki"k=P[d]C=not k S=C else I=10488091 s=nil S=nil end end else if I<196260 then if I<190830 then Ky[78]=I Ky[81]="MyLevel"Ky[80]=D[Ky[81]]Ky[81]=475 Ky[79]=Ky[80]>=Ky[81]I=Ky[79]and 9193139 or 3616991 Ky[75]=Ky[79]else s="_G"J="UnEquipWeapon"I=D[J]S="Position"j=D[s]s="SelectWeapon"r=j[s]J=I(r)I=x[l[4]]r=x[l[5]]J=I(r)s=x[l[6]]Y="Position"j=s[S]S=x[l[5]]s=S[Y]r=j-s j="Magnitude"J=r[j]r=1 I=J<=r I=I and 13234188 or 12865825 end else xy=x[r]Jy=xy()I=7514527 end end end else if I<229213 then if I<211889 then if I<205224 then if I<202585 then n="DestroyEspPlayer"I=D[n]n=I()I=16396430 else P=nil d=nil I=6502218 end else if I<209288 then I=4190325 else r=G[2]n="__call"J=G[1]I=r==n I=I and 6759906 or 9487197 end end else if I<221217 then if I<213561 then j="_G"r=D[j]j="NpcLegendarySword"J=r[j]I=J and 14674143 or 4527482 n=J else I=6317599 end else I=J and 8389584 or 14235438 end end else if I<249210 then if I<244989 then if I<237499 then J=G[1]n="_G"I=D[n]s="_G"n="Boss"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="Boss"I[n]=r J=nil n="SaveSettings"I=D[n]n=I()n="StopTween"I=D[n]j=D[s]s="Boss"r=j[s]n=I(r)n={}I=D["d2Ed4ZTmRFmEQa"]else S=-4797.841796875 j="CFrame"I=x[l[2]]r=D[j]n="CFrame"j="new"Y="workspace"J=r[j]s=305.41494750977 j=-6526.8486328125 r=J(j,s,S)I[n]=r n="wait"I=D[n]J=.1 n=I(J)n="pairs"I=D[n]S=D[Y]Y="Map"s=S[Y]S="CircleIsland"j=s[S]S="GetDescendants"S=j[S]s={S(j)}j={I(o(s))}r=j[3]n=j[1]J=j[2]I=14145742 j=n end else Ky[101]=""Ky[100]="Raidslist"Ky[97]=""Ky[102]="Callback"Ky[96]="Description"Ky[98]="Options"Ky[95]="Select Chip"Ky[94]="Name"Ky[99]=D[Ky[100]]Ky[100]="Default"Ky[103]=B(13344219,{})Ky[91]="AddDropdown"Ky[91]=Ky[89][Ky[91]]Ky[93]={[Ky[94]]=Ky[95],[Ky[96]]=Ky[97];[Ky[98]]=Ky[99];[Ky[100]]=Ky[101],[Ky[102]]=Ky[103]}Ky[95]="Auto Buy Chip"Ky[98]="Default"Ky[94]="Name"Ky[91]=Ky[91](Ky[89],Ky[93])Ky[97]="Mua Chip"Ky[96]="Description"Ky[102]="_G"Ky[101]=D[Ky[102]]Ky[102]="Settings"Ky[100]=Ky[101][Ky[102]]Ky[102]="_G"Ky[91]="AddToggle"Ky[101]="BuyChip"Ky[99]=Ky[100][Ky[101]]Ky[91]=Ky[89][Ky[91]]Ky[100]="Callback"Ky[101]=u(10655736,{})Ky[111]="_G"Ky[93]={[Ky[94]]=Ky[95],[Ky[96]]=Ky[97];[Ky[98]]=Ky[99];[Ky[100]]=Ky[101]}Ky[104]=K(4940927,{})Ky[91]=Ky[91](Ky[89],Ky[93])Ky[98]="Default"Ky[93]="spawn"Ky[96]="Description"Ky[94]=R(10856558,{H;Ny})Ky[91]=D[Ky[93]]Ky[95]="Auto Start Raid"Ky[93]=Ky[91](Ky[94])Ky[91]="AddToggle"Ky[101]=D[Ky[102]]Ky[97]="Bắt Đầu Tập Kích"Ky[94]="Name"Ky[102]="Settings"Ky[100]=Ky[101][Ky[102]]Ky[101]="StartRaid"Ky[91]=Ky[89][Ky[91]]Ky[99]=Ky[100][Ky[101]]Ky[101]=O(14318747,{})Ky[100]="Callback"Ky[93]={[Ky[94]]=Ky[95],[Ky[96]]=Ky[97];[Ky[98]]=Ky[99];[Ky[100]]=Ky[101]}Ky[91]=Ky[91](Ky[89],Ky[93])Ky[93]="spawn"Ky[91]=D[Ky[93]]Ky[94]=W(5771219,{H,V;U})Ky[93]=Ky[91](Ky[94])Ky[102]="_G"Ky[101]=D[Ky[102]]Ky[95]="Auto Farm Raid"Ky[102]="Settings"Ky[98]="Default"Ky[96]="Description"Ky[97]="Cày Tập Kích"Ky[100]=Ky[101][Ky[102]]Ky[94]="Name"Ky[101]="AttackRaid"Ky[103]="_G"Ky[99]=Ky[100][Ky[101]]Ky[101]=R(13425365,{})Ky[100]="Callback"Ky[93]={[Ky[94]]=Ky[95],[Ky[96]]=Ky[97];[Ky[98]]=Ky[99];[Ky[100]]=Ky[101]}Ky[96]=2 Ky[94]=4 Ky[91]="AddToggle"Ky[91]=Ky[89][Ky[91]]Ky[91]=Ky[91](Ky[89],Ky[93])Ky[93]=5 Ky[95]=3 Ky[97]=1 Ky[91]={Ky[93],Ky[94],Ky[95];Ky[96],Ky[97]}Ky[95]=R(5419440,{H;V;Ky[66];Ky[9]})Ky[98]=""Ky[96]="Kill Aura Island 4 & 5"Ky[93]="NumberIslandRaid"D[Ky[93]]=Ky[91]Ky[107]="_G"Ky[93]=u(16530787,{V})Ky[94]="GetIslandRaid"D[Ky[94]]=Ky[93]Ky[94]="CheckMobRaidFruit"Ky[93]=u(4669131,{V})D[Ky[94]]=Ky[93]Ky[94]="spawn"Ky[97]="Description"Ky[99]="Default"Ky[93]=D[Ky[94]]Ky[94]=Ky[93](Ky[95])Ky[102]=D[Ky[103]]Ky[95]="Name"Ky[103]="Settings"Ky[101]=Ky[102][Ky[103]]Ky[102]="AuraKillIsland"Ky[103]="_G"Ky[100]=Ky[101][Ky[102]]Ky[102]=u(6490625,{})Ky[101]="Callback"Ky[93]="AddToggle"Ky[93]=Ky[89][Ky[93]]Ky[94]={[Ky[95]]=Ky[96],[Ky[97]]=Ky[98];[Ky[99]]=Ky[100];[Ky[101]]=Ky[102]}Ky[96]="Auto Awakening Fruits"Ky[97]="Description"Ky[99]="Default"Ky[93]=Ky[93](Ky[89],Ky[94])Ky[98]=""Ky[102]=D[Ky[103]]Ky[103]="Settings"Ky[101]=Ky[102][Ky[103]]Ky[102]="Awa"Ky[95]="Name"Ky[93]="AddToggle"Ky[93]=Ky[89][Ky[93]]Ky[100]=Ky[101][Ky[102]]Ky[101]="Callback"Ky[103]="_G"Ky[102]=B(8469793,{})Ky[94]={[Ky[95]]=Ky[96],[Ky[97]]=Ky[98],[Ky[99]]=Ky[100];[Ky[101]]=Ky[102]}Ky[97]="Description"Ky[95]=h(16151510,{})Ky[93]=Ky[93](Ky[89],Ky[94])Ky[94]="spawn"Ky[99]="Default"Ky[96]="Get Fruits Under 1M Beli"Ky[93]=D[Ky[94]]Ky[94]=Ky[93](Ky[95])Ky[98]="Lấy Trái Dưới 1M Beli"Ky[95]="Name"Ky[102]=D[Ky[103]]Ky[103]="Settings"Ky[101]=Ky[102][Ky[103]]Ky[102]="GetFruitM"Ky[100]=Ky[101][Ky[102]]Ky[93]="AddToggle"Ky[101]="Callback"Ky[93]=Ky[89][Ky[93]]Ky[102]=B(16162013,{})Ky[94]={[Ky[95]]=Ky[96],[Ky[97]]=Ky[98];[Ky[99]]=Ky[100],[Ky[101]]=Ky[102]}Ky[93]=Ky[93](Ky[89],Ky[94])Ky[94]="spawn"Ky[97]=""Ky[103]="Callback"Ky[100]="Options"Ky[93]=D[Ky[94]]Ky[96]="Player"Ky[95]=h(7124231,{Ky[17];Dy})Ky[94]=Ky[93](Ky[95])Ky[102]=""Ky[94]="MakeTab"Ky[93]=x[Ky[26]]Ky[94]=Ky[93][Ky[94]]Ky[95]={Ky[96],Ky[97]}Ky[94]=Ky[94](Ky[93],Ky[95])Ky[96]="Name"Ky[101]="Default"Ky[99]=""Ky[93]="AddSection"Ky[97]="Select Player"Ky[98]="Description"Ky[95]="Player"Ky[93]=Ky[94][Ky[93]]Ky[93]=Ky[93](Ky[94],Ky[95])Ky[105]="_G"Ky[93]="AddDropdown"Ky[95]={[Ky[96]]=Ky[97];[Ky[98]]=Ky[99];[Ky[100]]=Ky[30];[Ky[101]]=Ky[102],[Ky[103]]=Ky[104]}Ky[93]=Ky[94][Ky[93]]Ky[98]="Refresh Player"Ky[100]=""Ky[104]=W(1851016,{})Ky[103]="Callback"Ky[102]=.5 Ky[93]=Ky[93](Ky[94],Ky[95])Ky[97]="Name"Ky[95]="PlayerDropdown"D[Ky[95]]=Ky[93]Ky[101]="Debounce"Ky[95]="AddButton"Ky[99]="Description"Ky[96]={[Ky[97]]=Ky[98],[Ky[99]]=Ky[100],[Ky[101]]=Ky[102];[Ky[103]]=Ky[104]}Ky[97]="Name"Ky[95]=Ky[94][Ky[95]]Ky[98]="Teleport To Player"Ky[100]=""Ky[95]=Ky[95](Ky[94],Ky[96])Ky[101]="Default"Ky[104]=D[Ky[105]]Ky[99]="Description"Ky[105]="Settings"Ky[95]="AddToggle"Ky[103]=Ky[104][Ky[105]]Ky[104]="Tpp"Ky[95]=Ky[94][Ky[95]]Ky[102]=Ky[103][Ky[104]]Ky[104]=h(13303770,{})Ky[103]="Callback"Ky[96]={[Ky[97]]=Ky[98],[Ky[99]]=Ky[100],[Ky[101]]=Ky[102],[Ky[103]]=Ky[104]}Ky[95]=Ky[95](Ky[94],Ky[96])Ky[100]=""Ky[96]="spawn"Ky[97]=B(9516770,{Ky[9]})Ky[99]="Description"Ky[101]="Default"Ky[95]=D[Ky[96]]Ky[96]=Ky[95](Ky[97])Ky[98]="ESP Player"Ky[97]="Name"Ky[105]="_G"Ky[95]="AddToggle"Ky[104]=D[Ky[105]]Ky[105]="Settings"Ky[103]=Ky[104][Ky[105]]Ky[95]=Ky[94][Ky[95]]Ky[104]="EspPlayers"Ky[102]=Ky[103][Ky[104]]Ky[103]="Callback"Ky[104]=K(13280518,{})Ky[96]={[Ky[97]]=Ky[98];[Ky[99]]=Ky[100];[Ky[101]]=Ky[102];[Ky[103]]=Ky[104]}Ky[95]=Ky[95](Ky[94],Ky[96])Ky[95]=h(3380655,{H,v,V})Ky[96]="CreateEspPlayer"D[Ky[96]]=Ky[95]Ky[96]="CheckEspPlayer"Ky[101]="Default"Ky[98]="Use Unbreakable Skill"Ky[95]=K(11297236,{E})D[Ky[96]]=Ky[95]Ky[105]="_G"Ky[96]="DestroyEspPlayer"Ky[99]="Description"Ky[95]=W(4697189,{E})D[Ky[96]]=Ky[95]Ky[100]=""Ky[97]=K(5849251,{})Ky[96]="spawn"Ky[95]=D[Ky[96]]Ky[96]=Ky[95](Ky[97])Ky[104]=D[Ky[105]]Ky[105]="Settings"Ky[103]=Ky[104][Ky[105]]Ky[95]="AddToggle"Ky[104]="UnbreakSkill"Ky[102]=Ky[103][Ky[104]]Ky[97]="Name"Ky[95]=Ky[94][Ky[95]]Ky[103]="Callback"Ky[104]=K(7311409,{})Ky[96]={[Ky[97]]=Ky[98],[Ky[99]]=Ky[100];[Ky[101]]=Ky[102];[Ky[103]]=Ky[104]}Ky[103]="Near Player"Ky[95]=Ky[95](Ky[94],Ky[96])Ky[98]="Method Aimbot Player"Ky[96]="spawn"Ky[97]=R(99348,{a})Ky[101]="Options"Ky[95]=D[Ky[96]]Ky[104]="Select Player"Ky[100]=""Ky[96]=Ky[95](Ky[97])Ky[97]="Name"Ky[99]="Description"Ky[102]={Ky[103];Ky[104]}Ky[95]="AddDropdown"Ky[95]=Ky[94][Ky[95]]Ky[103]="Default"Ky[106]=D[Ky[107]]Ky[107]="Settings"Ky[105]=Ky[106][Ky[107]]Ky[106]="MethodAimbot"Ky[104]=Ky[105][Ky[106]]Ky[107]="Default"Ky[105]="Callback"Ky[106]=O(3053939,{})Ky[96]={[Ky[97]]=Ky[98],[Ky[99]]=Ky[100],[Ky[101]]=Ky[102];[Ky[103]]=Ky[104];[Ky[105]]=Ky[106]}Ky[100]=""Ky[105]="Increment"Ky[98]="Distance Aimbot"Ky[102]=500 Ky[97]="Name"Ky[95]=Ky[95](Ky[94],Ky[96])Ky[101]="Min"Ky[110]=D[Ky[111]]Ky[103]="Max"Ky[106]=1 Ky[104]=5000 Ky[99]="Description"Ky[111]="Settings"Ky[109]=Ky[110][Ky[111]]Ky[110]="DistanceAim"Ky[108]=Ky[109][Ky[110]]Ky[109]="Callback"Ky[110]=u(13626261,{})Ky[96]={[Ky[97]]=Ky[98],[Ky[99]]=Ky[100],[Ky[101]]=Ky[102],[Ky[103]]=Ky[104],[Ky[105]]=Ky[106],[Ky[107]]=Ky[108],[Ky[109]]=Ky[110]}Ky[95]="AddSlider"Ky[105]="_G"Ky[100]=""Ky[101]="Default"Ky[98]="Aimbot Skill Near Player"Ky[95]=Ky[94][Ky[95]]Ky[99]="Description"Ky[95]=Ky[95](Ky[94],Ky[96])Ky[97]="Name"Ky[104]=D[Ky[105]]Ky[105]="Settings"Ky[103]=Ky[104][Ky[105]]Ky[104]="AimSkill"Ky[102]=Ky[103][Ky[104]]Ky[95]="AddToggle"Ky[104]=u(7479225,{})Ky[103]="Callback"Ky[95]=Ky[94][Ky[95]]Ky[96]={[Ky[97]]=Ky[98];[Ky[99]]=Ky[100],[Ky[101]]=Ky[102];[Ky[103]]=Ky[104]}Ky[100]=""Ky[95]=Ky[95](Ky[94],Ky[96])Ky[99]="Description"Ky[96]="GetPlayerAimbot"Ky[95]=h(7792155,{V;H,E})Ky[105]="_G"D[Ky[96]]=Ky[95]Ky[97]="task"Ky[96]=D[Ky[97]]Ky[97]="spawn"Ky[98]="Aimbot Camera Near Player"Ky[101]="Default"Ky[95]=Ky[96][Ky[97]]Ky[97]=K(8804352,{})Ky[96]=Ky[95](Ky[97])Ky[97]="Name"Ky[104]=D[Ky[105]]Ky[105]="Settings"Ky[103]=Ky[104][Ky[105]]Ky[104]="AimbotCam"Ky[95]="AddToggle"Ky[102]=Ky[103][Ky[104]]Ky[95]=Ky[94][Ky[95]]Ky[103]="Callback"Ky[104]=K(15741657,{})Ky[96]={[Ky[97]]=Ky[98];[Ky[99]]=Ky[100],[Ky[101]]=Ky[102],[Ky[103]]=Ky[104]}Ky[95]=Ky[95](Ky[94],Ky[96])Ky[97]="task"Ky[96]=D[Ky[97]]Ky[97]="spawn"Ky[95]=Ky[96][Ky[97]]Ky[97]=K(8219758,{ly})Ky[96]=Ky[95](Ky[97])Ky[99]=""Ky[98]="Soon"Ky[96]="MakeTab"Ky[97]={Ky[98],Ky[99]}Ky[95]=x[Ky[26]]Ky[96]=Ky[95][Ky[96]]Ky[96]=Ky[96](Ky[95],Ky[97])Ky[97]=W(14400485,{p})Ky[98]=I Ky[100]="getgenv"Ky[95]=Q()x[Ky[95]]=Ky[97]Ky[99]=D[Ky[100]]I=Ky[99]and 2695857 or 4522203 Ky[97]=Ky[99]end else if I<277384 then if I<270857 then E="FindFirstChild"e=I b="HumanoidRootPart"E=Y[E]E=E(Y,b)I=E and 1431200 or 13635063 d=E else E="_G"e=D[E]I=12578850 E="AutoCollectChest"d=e[E]Y=not d s=Y end else P=d I=e I=11260413 end end end end end else if I<429335 then if I<348024 then if I<330882 then if I<310069 then if I<296717 then if I<289356 then I=9377353 else H="Type"b=k[H]e=I H="Material"E=b==H I=E and 13449481 or 5555550 d=E end else if I<305284 then I=x[l[3]]n="Disconnect"n=I[n]n=n(I)I=15673730 else M="_G"L=D[M]M="SelectMaterial"V=L[M]L="Vampire Fang"i=V==L I=i and 5681098 or 5936479 end end else if I<324798 then if I<320481 then s=79.93204498291 I=x[l[1]]j="CFrame"r=D[j]S=-10988.84765625 j="new"J=r[j]j=-902.56817626953 r={J(j,s,S)}n=I(o(r))I=12007480 else n={}I=D["uwkNbS6aPO6T8w"]end else C="string"Y=D[C]C="find"k="Name"s=j I=Y[C]C=S[k]k="Fruit"Y=I(C,k)I=Y and 10741130 or 15943817 end end else if I<337717 then if I<333459 then if I<331198 then k="DistMobDestroy"C=D[k]k="DistanceMobDestroy"D[k]=C P="MobDestroy"k=S I=8712240 D[P]=k else Ky[273]="Marine Commodore"Ky[279]="NameMon"Ky[276]="Mon"I=7654952 Ky[287]=0 D[Ky[276]]=Ky[273]Ky[281]="CFrame"Ky[282]=27.8156815 Ky[277]="LevelQuest"Ky[276]=1 D[Ky[277]]=Ky[276]Ky[288]=1 Ky[278]="NameQuest"Ky[292]=-0.965929747 Ky[277]="MarineTreeIsland"Ky[285]=0 Ky[284]=-0.965929747 Ky[286]=.258804798 D[Ky[278]]=Ky[277]Ky[290]=-0.258804798 Ky[278]="Marine Commodore"Ky[289]=0 D[Ky[279]]=Ky[278]Ky[283]=-6741.5498 Ky[280]=D[Ky[281]]Ky[291]=0 Ky[281]="new"Ky[279]=Ky[280][Ky[281]]Ky[281]=2180.54126 Ky[280]=Ky[279](Ky[281],Ky[282],Ky[283],Ky[284],Ky[285],Ky[286],Ky[287],Ky[288],Ky[289],Ky[290],Ky[291],Ky[292])Ky[279]="CFrameQuest"Ky[282]="CFrame"D[Ky[279]]=Ky[280]Ky[281]=D[Ky[282]]Ky[282]="new"Ky[279]=Ky[281][Ky[282]]Ky[282]=2286.0078125 Ky[283]=73.133918762207 Ky[284]=-7159.8090820313 Ky[281]=Ky[279](Ky[282],Ky[283],Ky[284])Ky[279]="CFrameMon"D[Ky[279]]=Ky[281]end else if I<337533 then I=n and 6271280 or 839593 else C="Remotes"Y=x[l[1]]S=Y[C]Y="CommF_"s=S[Y]Y="CakePrinceSpawner"S="InvokeServer"S=s[S]I=4554898 S=S(s,Y)end end else if I<344910 then if I<338423 then d="tostring"k=true E="id"P=D[d]e=C[E]d=P(e)j=Y b="maxPlayers"E="playing"P=Q()x[P]=d e=C[E]E=C[b]d=e<E I=d and 12831893 or 13107352 else I=1276320 L=c(L)M=c(M)a=c(a)V=c(V)y=nil U=c(U)i=c(i)end else I=P I=k and 9555942 or 11587580 end end end else if I<392398 then if I<372549 then if I<361704 then if I<359515 then I=S I=8590435 r=s else z=q I=p I=15478714 end else if I<363064 then r=true J="_G"I=D[J]J="HopElite"I[J]=r I=7609763 else v="_G"A=D[v]v="SelectMaterial"w=A[v]A="Conjured Cocoa"Iy=w==A I=Iy and 16773913 or 2370680 end end else if I<390641 then if I<387383 then I=j and 11677666 or 10952146 else I=cy I=jy and 3632193 or 14828965 end else r="MobDungeon"J=D[r]n={J}I=D["pTMYNgzq44ZF"]end end else if I<425474 then if I<414415 then if I<404380 then n="GetGun"I=D[n]r="UseGun"n=I()I="UseGun"D[I]=n J=D[r]I=not J I=I and 12576773 or 3672708 else j="Position"r=J[j]S="Position"s=x[l[2]]j=s[S]n=r-j r="Magnitude"I=n[r]s="Sit"r=I j=x[l[3]]n=j[s]j=true I=n==j I=I and 916204 or 157513 end else r="Stone"n="GetMobAlive"J={r}I=D[n]n=I(J)I="v"D[I]=n J="v"I=D[J]I=I and 1146311 or 694868 end else if I<427232 then if I<425734 then n={}I=D["ANlJo2KEFkv1m"]else w="MyLevel"I=13028014 Iy=D[w]w=59 y=Iy<=w V=y end else P=2 n=C<P I=n and 10485120 or 5909708 end end end end else if I<483201 then if I<448324 then if I<440857 then if I<433478 then if I<432031 then s=nil S=nil I=8331503 else I=Ky[270]I=Ky[267]and 9288092 or 5402510 end else if I<434680 then P="_G"k=D[P]P="SeenFruits"C=k[P]Y=C[S]I=not Y I=I and 14038423 or 4892620 else P="HumanoidRootPart"I=13896271 k="FindFirstChild"k=Y[k]k=k(Y,P)C=k end end else if I<446835 then if I<445459 then b="_G"E=D[b]b="Boss"e=E[b]d=not e I=2053896 k=d else I=6306949 end else j,Y=s(r,j)I=j and 11580962 or 5881928 end end else if I<465187 then if I<460559 then if I<459170 then s=Q()j="Sike_Hub_Load.lua"b=I p="_G"k="_G.AutoTranslate = "x[s]=j e=I S="writefile"U="_G"a=I j=D[S]Y=x[s]g=D[p]p="AutoTranslate"b="false"H=g[p]M=D[U]U="SaveConfig"g="true"E=H and g d=E or b a="\nloadstring(game:HttpGet(\"https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/Sike_Hub_Full.lua\"))()"V=I E="\n"H="_G.SaveConfig = "L=M[U]V="false"M="true"i=L and M p=i or V g=p..a b=H..g e=E..b P=d..e C=k..P S=j(Y,C)S="queue_on_teleport"j=D[S]I=j and 15336459 or 4708989 else I=D["6ss8pn78Qf8Q1e"]n={}end else Ky[17]=2 Ky[16]=Ky[5][Ky[17]]Ky[17]=x[Ky[10]]Ky[15]=Ky[16]==Ky[17]I=3879421 Ky[13]=Ky[15]end else if I<477627 then if I<466897 then I=11718138 b="Light-Light"E=Y==b d=E else I=x[l[10]]r=x[l[11]]J[I]=r I=x[l[12]]r={I(J)}n={o(r)}I=D["nPoFt4aGY95D6"]end else j="pairs"n=D[j]Y=x[l[3]]k="GetPlayers"k=Y[k]C={k(Y)}Y={n(o(C))}S=Y[3]s=Y[2]I=6317038 j=Y[1]end end end else if I<521774 then if I<511794 then if I<494411 then if I<488157 then E="FindFirstChild"b="HumanoidRootPart"e=I E=Y[E]E=E(Y,b)I=E and 15727011 or 3119465 d=E else r="Instance"n=D[r]r="new"I=n[r]r="BillboardGui"n=I(r)r=Q()x[r]=n n="Parent"I=x[r]j=x[J]I[n]=j I=x[r]n="Adornee"s=x[J]Y=200 S="Handle"C=0 j=s[S]I[n]=j S="UDim2"n="Size"I=x[r]s=D[S]k=50 S="new"j=s[S]S=0 s=j(S,Y,C,k)I[n]=s n="StudsOffset"S="Vector3"I=x[r]s=D[S]S="new"Y=3 j=s[S]S=0 C=0 s=j(S,Y,C)I[n]=s n="AlwaysOnTop"k=1 j=true C=0 I=x[r]I[n]=j Y="UDim2"j="Instance"n=D[j]j="new"I=n[j]j="TextLabel"n=I(j)j=Q()x[j]=n n="Parent"I=x[j]s=x[r]I[n]=s P=0 n="Size"I=x[j]S=D[Y]Y="new"s=S[Y]Y=1 S=s(Y,C,k,P)C=1 I[n]=S s=1 Y="Color3"I=x[j]n="BackgroundTransparency"k=1 I[n]=s n="TextColor3"I=x[j]S=D[Y]Y="new"s=S[Y]Y=1 S=s(Y,C,k)s=.2 I[n]=S C="Enum"n="TextStrokeTransparency"I=x[j]I[n]=s I=x[j]n="Font"Y=D[C]C="Font"S=Y[C]Y="GothamBold"s=S[Y]I[n]=s Y="Name"n="TextScaled"I=x[j]s=true I[n]=s I=x[j]S=x[J]s=S[Y]n="Text"I[n]=s I=nil s=Q()S="RenderStepped"x[s]=I n=x[l[1]]I=n[S]S=B(14219225,{r,l[2];s,l[3],J;j})n="Connect"j=c(j)r=c(r)J=c(J)n=I[n]n=n(I,S)I=D["uHgqYNma7sJY"]x[s]=n s=c(s)n={}end else if I<497581 then ly="NameMon"Zy=4198.7846679688 Ny="Mon"Dy="NameQuest"w="Desert Bandit"D[Ny]=w X="LevelQuest"Ny=1 D[X]=Ny X="DesertQuest"D[Dy]=X Dy="Desert Bandit"ny=4474.7563476563 oy="CFrame"D[ly]=Dy Gy=D[oy]ty=9.4238529205322 oy="new"ly=Gy[oy]oy=928.87567138672 Gy=ly(oy,ty,Zy)ly="CFrameQuest"D[ly]=Gy ty="CFrame"oy=D[ty]ty="new"I=15652541 Zy=6.1831398010254 ly=oy[ty]ty=831.09893798828 oy=ly(ty,Zy,ny)ly="CFrameMon"D[ly]=oy else I=e k=d I=8813448 end end else if I<515113 then if I<512989 then I=j I=10037425 n=r else J="task"n=D[J]J="wait"I=n[J]J=2 n=I(J)I=n and 16591289 or 1556314 end else I=x[l[1]]j="CFrame"r=D[j]j="new"S=-12319.46484375 J=r[j]s=73.55451202393 j=87.94276428223 r={J(j,s,S)}n=I(o(r))I=12007480 end end else if I<528928 then if I<527764 then if I<526451 then Ky[118]=m(6628223,{})Ky[115]=Ky[118]I=5111480 else J=G[1]j="tick"r=D[j]j=r()r=x[l[1]]n=j-r I=n>=J n={I}I=D["LHccE1BUFueP"]end else I="Destroy"I=Y[I]I=I(Y)I=14520312 end else if I<534530 then if I<532229 then s="Windowq"r="Areaq"I=D[r]r="FindFirstChild"j="QuestWindow"r=I[r]r=r(I,j)I="Windowq"D[I]=r j=D[s]I=not j I=I and 2020771 or 5243363 else I=x[l[1]]J="Update"j="2 / 7"J=I[J]r="Status Moon:"J=J(I,r,j)I=14424936 end else I=H I=2257770 e=b end end end end end end else if I<808646 then if I<682536 then if I<618803 then if I<565890 then if I<562425 then if I<549246 then if I<548150 then Y="GetChildren"n="ipairs"I=D[n]s=x[l[1]]J=G[1]Y=s[Y]S={Y(s)}s={I(o(S))}I=979353 r=s[2]n=s[1]j=s[3]s=n else d="_G"P=D[d]S=I C=I d="FarmMastery"k=P[d]Y=k I=k and 914580 or 11531261 end else if I<557331 then I=13025088 else r="task"n=D[r]r="wait"Y="_G"I=n[r]r=.6 n=I(r)n="ipairs"I=D[n]S=D[Y]Y="toposTween"s=S[Y]S={I(s)}r=S[2]n=S[1]s=n j=S[3]I=11182077 end end else if I<564725 then if I<563537 then I=12374639 else j=I S="Humanoid"s="FindFirstChild"s=J[s]s=s(J,S)I=s and 16114966 or 512953 r=s end else j,S=J(r,j)I=j and 10521805 or 7212533 end end else if I<597495 then if I<581078 then if I<568118 then Ky[357]="MyLevel"Ky[356]=D[Ky[357]]Ky[357]=2100 Ky[355]=Ky[356]>=Ky[357]Ky[354]=I I=Ky[355]and 11938806 or 3326839 Ky[351]=Ky[355]else I=J and 2052068 or 9331462 end else if I<595834 then r=true J="UnbreakableAll"I=x[l[1]]n="SetAttribute"n=I[n]n=n(I,J,r)I=5815352 else I=e and 12542172 or 2364400 end end else if I<604607 then if I<602431 then I=12773509 else P=d I=e I=8936671 end else J=G[1]r=G[2]j="task"n=D[j]S=2 j="wait"I=n[j]j=J or S n=I(j)j=I S="Check"s=I s=D[S]n=s I=s and 9388793 or 1144858 end end end else if I<649918 then if I<631232 then if I<623675 then if I<621379 then Ky[205]="LevelQuest"Ky[201]="Ship Steward"Ky[211]=33244.125 Ky[204]="Mon"Ky[207]="NameMon"Ky[206]="NameQuest"D[Ky[204]]=Ky[201]Ky[209]="CFrame"Ky[210]=125.092171 Ky[204]=1 D[Ky[205]]=Ky[204]Ky[205]="ShipQuest2"D[Ky[206]]=Ky[205]Ky[206]="Ship Steward"D[Ky[207]]=Ky[206]Ky[208]=D[Ky[209]]Ky[209]="new"Ky[207]=Ky[208][Ky[209]]Ky[209]=968.80957 Ky[208]=Ky[207](Ky[209],Ky[210],Ky[211])Ky[207]="CFrameQuest"Ky[210]="CFrame"D[Ky[207]]=Ky[208]Ky[211]=129.55599975586 Ky[209]=D[Ky[210]]Ky[210]="new"Ky[207]=Ky[209][Ky[210]]Ky[210]=919.43853759766 Ky[212]=33436.03515625 Ky[209]=Ky[207](Ky[210],Ky[211],Ky[212])Ky[207]="CFrameMon"D[Ky[207]]=Ky[209]I=6121480 else I=D["H31d3QC8KfZKaR"]n={}end else if I<626019 then J="task"n=D[J]J="wait"I=n[J]J=.1 n=I(J)I=n and 6818871 or 16422978 else Ky[267]="NameMon"Ky[261]="Hydra Enforcer"Ky[265]="NameQuest"Ky[264]="Mon"Ky[266]="LevelQuest"Ky[271]=758.69445800781 D[Ky[264]]=Ky[261]Ky[264]="VenomCrewQuest"D[Ky[265]]=Ky[264]Ky[265]=1 Ky[269]="CFrame"D[Ky[266]]=Ky[265]Ky[266]="Hydra Enforcer"D[Ky[267]]=Ky[266]Ky[268]=D[Ky[269]]Ky[269]="new"Ky[270]=1004.5042724609 Ky[267]=Ky[268][Ky[269]]Ky[269]=5213.8740234375 Ky[268]=Ky[267](Ky[269],Ky[270],Ky[271])Ky[267]="CFrameQuest"D[Ky[267]]=Ky[268]Ky[270]="CFrame"I=7654952 Ky[272]=705.7958984375 Ky[269]=D[Ky[270]]Ky[271]=1002.6435546875 Ky[270]="new"Ky[267]=Ky[269][Ky[270]]Ky[270]=4584.6928710938 Ky[269]=Ky[267](Ky[270],Ky[271],Ky[272])Ky[267]="CFrameMon"D[Ky[267]]=Ky[269]end end else if I<649044 then if I<646347 then I=4016180 else j="_G"r=D[j]j="RandomTrinket"J=r[j]n=J I=J and 1091545 or 8855325 end else I=16616800 end end else if I<657111 then if I<650532 then if I<650467 then s="FoundPad"j=D[s]I=j and 10329151 or 9253549 else r=x[l[3]]j="Remotes"J=r[j]r="CommF_"I=J[r]r="TravelDressrosa"J="InvokeServer"J=I[J]J=J(I,r)J="wait"r=1 I=D[J]J=I(r)I=2611087 end else I=D["unkRYV7zAxua2"]n={}J=nil end else if I<681926 then if I<663069 then Ky[249]="NameMon"Ky[243]="Pistol Billionaire"Ky[248]="NameQuest"Ky[246]="Mon"D[Ky[246]]=Ky[243]Ky[247]="LevelQuest"Ky[246]=2 D[Ky[247]]=Ky[246]Ky[254]=6013.513671875 Ky[247]="PiratePortQuest"Ky[253]=5948.7900390625 Ky[252]=108.63761138916 Ky[251]="CFrame"D[Ky[248]]=Ky[247]Ky[248]="Pistol Billionaire"D[Ky[249]]=Ky[248]Ky[250]=D[Ky[251]]Ky[251]="new"Ky[249]=Ky[250][Ky[251]]Ky[251]=-449.86624145508 Ky[250]=Ky[249](Ky[251],Ky[252],Ky[253])Ky[249]="CFrameQuest"D[Ky[249]]=Ky[250]I=7654952 Ky[252]="CFrame"Ky[251]=D[Ky[252]]Ky[252]="new"Ky[253]=86.239875793457 Ky[249]=Ky[251][Ky[252]]Ky[252]=-187.33015441895 Ky[251]=Ky[249](Ky[252],Ky[253],Ky[254])Ky[249]="CFrameMon"D[Ky[249]]=Ky[251]else I=2885322 end else d="_G"C=I P=D[d]d="KillTriall"k=P[d]I=k and 13225820 or 11383324 Y=k end end end end else if I<743529 then if I<722427 then if I<713227 then if I<695467 then if I<688955 then n="Position"J=G[1]I=J[n]j="math"n=D[j]j="huge"r=I I=n[j]j=I I=nil s=I I=nil S=I n="pairs"I=D[n]k=x[l[1]]P={I(k)}Y=P[2]n=P[1]I=7343489 C=P[3]k=n else J="Hop"I=D[J]J=I()I=2742565 end else if I<699506 then n=r I=j I=16571961 else k="GetAttribute"Y="InvokeServer"P="OriginalName"k=S[k]C="StoreFruit"I=x[l[3]]Y=I[Y]k=k(S,P)Y=Y(I,C,k,S)C=1 Y="wait"I=D[Y]Y=I(C)I=6455775 end end else if I<718153 then if I<717916 then I=9685826 else P="Handle"k="FindFirstChild"k=Y[k]k=k(Y,P)I=7107220 C=k end else I=2706136 end end else if I<733257 then if I<728971 then if I<725336 then Ky[465]="MyLevel"Ky[464]=D[Ky[465]]Ky[465]=2624 Ky[463]=Ky[464]<=Ky[465]I=5725915 Ky[459]=Ky[463]else I=4227594 j=C end else if I<732320 then J=x[l[1]]r="FindFirstChild"j="Humanoid"r=J[r]I=6916453 r=r(J,j)n=r else n="l2"J="l1"I=D[n]n=D[J]J="l1"D[J]=I J="l2"D[J]=n J=x[l[1]]I=10219350 r=J()end end else if I<737874 then if I<734671 then z="MyLevel"g=D[z]z=29 I=16627399 H=g<=z d=H else J="DungeonReconnectionPrompt"n="FindFirstChild"I=x[l[1]]n=I[n]n=n(I,J)I=n and 6221487 or 10204574 end else I=D["Ogdbg4vDS7FSv"]n={}end end end else if I<785805 then if I<757906 then if I<745294 then if I<744424 then I=Ky[312]I=Ky[309]and 3608397 or 2137431 else I=S n=s I=s and 9847118 or 4755751 end else if I<755782 then I=14527111 S="_G"s=D[S]S="SelectBuff"j=s[S]r=#j j=0 J=r==j n=J else I=j I=r and 10987087 or 12911579 end end else if I<782864 then if I<771356 then J="task"n=D[J]J="wait"I=n[J]J=.2 n=I(J)I=n and 9289348 or 15987504 else C="game"Y=D[C]C="ReplicatedStorage"S=Y[C]I=6266545 Y="FindFirstChild"Y=S[Y]C="Dough King"Y=Y(S,C)j=Y end else b=I z="_G"g=D[z]z="FarmSeaEventMob"H=g[z]I=H and 6707969 or 9136787 E=H end end else if I<789854 then if I<788350 then if I<788201 then I=P I=C and 15728930 or 2601610 else g="Humanoid"H=Y[g]g="Health"b=H[g]H=0 E=b>H d=E I=499068 end else I=d I=1678707 C=P end else if I<803548 then if I<797849 then I=5574122 e=false k=e else i="Position"a=g[i]p=S-a I=4505871 a="Magnitude"q=p[a]F=q<=Y n=F end else I=862622 b="_G"E=D[b]b="Auto_Rainbow_Haki"e=E[b]d=not e k=d end end end end end else if I<935227 then if I<877023 then if I<840174 then if I<829342 then if I<816322 then if I<813211 then s="workspace"S="GetChildren"n="pairs"I=D[n]j=D[s]S=j[S]s={S(j)}j={I(o(s))}I=16324968 n=j[1]J=j[2]r=j[3]j=n else r="FindFirstChild"J=x[l[1]]j="Diablo"r=J[r]r=r(J,j)I=r and 7769939 or 12236837 n=r end else if I<821657 then I=Y and 8369574 or 6621482 else I=14442984 end end else if I<839372 then if I<829949 then n="pcall"J=R(16144351,{l[2]})I=D[n]n=I(J)I=9322547 else n="pairs"I=D[n]S="GetChildren"j=x[l[1]]S=j[S]s={S(j)}j={I(o(s))}r=j[3]J=j[2]n=j[1]j=n I=2706514 end else j="Health"s="MaxHealth"r=x[l[2]]J=r[j]j=x[l[2]]r=j[s]n=J/r J=100 r="_G"I=n*J J=I n=D[r]r="SafeHealthFarm"I=n[r]I=I and 9738524 or 9308974 end end else if I<864414 then if I<860136 then if I<848429 then Ky[73]="LevelQuest"Ky[69]="God's Guard"Ky[72]="Mon"D[Ky[72]]=Ky[69]Ky[72]=1 D[Ky[73]]=Ky[72]Ky[73]="SkyExp1Quest"Ky[77]="CFrame"Ky[74]="NameQuest"Ky[78]=5469.4384765625 Ky[75]="NameMon"I=15652541 Ky[79]=2091.9829101563 D[Ky[74]]=Ky[73]Ky[74]="God's Guard"D[Ky[75]]=Ky[74]Ky[76]=D[Ky[77]]Ky[77]="new"Ky[75]=Ky[76][Ky[77]]Ky[77]=-5951.7973632813 Ky[80]=-446.74163818359 Ky[76]=Ky[75](Ky[77],Ky[78],Ky[79])Ky[78]="CFrame"Ky[75]="CFrameQuest"D[Ky[75]]=Ky[76]Ky[77]=D[Ky[78]]Ky[79]=1089.8872070313 Ky[78]="new"Ky[75]=Ky[77][Ky[78]]Ky[78]=-4206.0493164063 Ky[77]=Ky[75](Ky[78],Ky[79],Ky[80])Ky[75]="CFrameMon"D[Ky[75]]=Ky[77]else ty="string"oy=D[ty]ty="gmatch"Dy=oy[ty]oy=Q()ty="pcall"x[oy]=Dy xy="main"Dy=D[ty]ny=D[xy]xy={Dy(ny)}ty=xy[1]I=14448761 ny="ipairs"Zy=xy[2]Dy=D[ny]Qy={Dy(X)}ny=Qy[1]Jy=Qy[3]xy=Qy[2]end else if I<863167 then Y=k I=P I=6458587 else I=5510387 end end else if I<871740 then if I<867211 then J=nil I=3932455 else I=P and 3805550 or 7329801 end else I=7286830 end end end else if I<902324 then if I<889338 then if I<883445 then if I<882975 then P="ReplicatedStorage"s=r k="game"C=D[k]k="GetService"k=C[k]k=k(C,P)s=nil C="Remotes"Y=k[C]C="Redeem"I=Y[C]Y="InvokeServer"Y=I[Y]Y=Y(I,S)S=nil I=5701940 else k="rbxassetid://112260905957264"C="Image"J="Notify"S="Content"j="Title"I=x[l[3]]Y="Done Legendary Sword"J=I[J]P="Duration"s="Notification Sike Hub"d=5 r={[j]=s;[S]=Y,[C]=k,[P]=d}J=J(I,r)r=.2 J="wait"I=D[J]J=I(r)J="_G"I=D[J]r=false J="BuyLegendarySword"I[J]=r I=8691851 end else if I<883473 then I=S and 1130952 or 3694333 else Ky[69]="MyLevel"Ky[68]=D[Ky[69]]Ky[69]=449 I=9380718 Ky[67]=Ky[68]<=Ky[69]Ky[63]=Ky[67]end end else if I<897288 then if I<893698 then r="task"J=D[r]r="wait"I=J[r]j="v"r=.2 J=I(r)S="_G"J="KillMobAlive"Y="v"I=D[J]r=D[j]s=D[S]S="AutoFarm"j=s[S]J=I(r,j)S=D[Y]Y="HumanoidRootPart"s=S[Y]S="Position"Y="Position"j=s[S]S=x[l[2]]s=S[Y]r=j-s j="Magnitude"J=r[j]r=50 I=J<=r I=I and 3455977 or 4427185 else J=r I=j I=11017172 end else I=D["xEodMKwKAsASrH"]n={}end end else if I<915894 then if I<915700 then if I<914880 then I=11531261 d="NoAimSkull"P=D[d]k=not P Y=k else I=12385313 end else P="v"k=D[P]S=I P="Parent"C=k[P]Y=not C I=Y and 3602019 or 3892603 s=Y end else if I<931608 then if I<917403 then I=x[l[3]]j=false n="Sit"I[n]=j I=157513 else Ky[246]=I Ky[249]="MyLevel"Ky[248]=D[Ky[249]]Ky[249]=1525 Ky[247]=Ky[248]>=Ky[249]I=Ky[247]and 12530391 or 16551955 Ky[243]=Ky[247]end else q=1 I=x[C]p=6 F=I(q,p)p="l2"I="l2"D[I]=F q=D[p]p=2 I=q>p I=I and 16636133 or 14854946 end end end end else if I<994603 then if I<966840 then if I<960695 then if I<951128 then if I<944413 then n="FindFirstChildWhichIsA"r="BillboardGui"I=x[J]n=I[n]n=n(I,r)I=n and 2446318 or 15415471 else n="pcall"J=u(9649256,{l[1],l[2],l[3],l[4],l[5];l[6];l[7],l[8]})I=D[n]n=I(J)I=1970305 end else if I<958633 then g="Position"H=x[l[1]]b=H[g]E=C-b b="Magnitude"e=E[b]E=300 j=e>=E I=j and 5265407 or 7972681 else J="task"n=D[J]J="wait"I=n[J]J=.2 n=I(J)I=n and 7386852 or 15029171 end end else if I<964502 then if I<962944 then k=nil s=nil I=16410682 else I=g I=9777584 E=H end else Ky[124]="debug"I=13708978 Ky[123]=D[Ky[124]]Ky[124]="getupvalue"Ky[122]=Ky[123][Ky[124]]Ky[120]=Ky[122]end end else if I<973206 then if I<973110 then if I<968702 then I=x[l[1]]n=I()n={}I=D["xu7p6kqu1n1Z"]else n={}I=D["4QivjYyHVvg2G"]end else j="IsInitialized"n=x[l[1]]r=G[2]I=n[j]J=G[1]I=I and 8649615 or 11723566 end else if I<980661 then if I<974482 then S="title"e="footer"d=65280 r="embeds"H="Sike Hub"n="content"b="text"C="description"J=x[l[1]]P="color"Y=x[l[2]]k=x[l[3]]z="os"E={[b]=H}g=D[z]z="date"b="timestamp"H=g[z]z="!%Y-%m-%dT%H:%M:%SZ"g=H(z)s={[S]=Y,[C]=k;[P]=d,[e]=E,[b]=g}j={s}I={[n]=J;[r]=j}J=Q()x[J]=I j=u(12637821,{J;l[4]})n="pcall"I=D[n]s={I(j)}r=s[2]n=s[1]j=n I=not j I=I and 13456979 or 2559106 else j,Y=s(r,j)I=j and 5677186 or 1910003 end else I=n and 322845 or 14688376 end end end else if I<1051741 then if I<1031888 then if I<1002955 then if I<997688 then d="ToolTip"P=Y[d]I=10729518 k=P==J C=k else I=1474956 end else if I<1009597 then r="EquipWeapon"j="Relic"I=D[r]s="Remotes"r=I(j)j=x[l[3]]r=j[s]j="CommF_"I=r[j]s="RichSon"j="ProQuestProgress"r="InvokeServer"r=I[r]r=r(I,j,s)r="wait"I=D[r]j=1 r=I(j)I=9015678 else I=12730134 end end else if I<1045448 then if I<1035711 then I=x[l[1]]s="QUANTITY"j=x[l[2]]r=j[s]n="GetItems"n=I[n]n=n(I,r)r=n n="pairs"I=D[n]S={I(r)}j=S[2]I=14723885 n=S[1]s=S[3]S=n else P="CFrame"k=D[P]P="new"H="_G"n=k[P]b=D[H]P=0 H="FarmDistace"I=10898059 E=b[H]d=0 e=-E k=n(P,d,e)n="Pos"D[n]=k end else s=r C="string"Y=D[C]C="lower"I=Y[C]Y=I(S)S=Y E="GetChildren"C="ipairs"I=D[C]d=x[l[1]]E=d[E]e={E(d)}d={I(o(e))}I=10241741 k=d[2]P=d[3]C=d[1]end end else if I<1058475 then if I<1053705 then if I<1053633 then I=16574000 else n="Bandit"J="Mon"r="LevelQuest"D[J]=n J=1 s="NameMon"C=15.087844848633 j="NameQuest"D[r]=J r="BanditQuest1"k=1550.6712646484 D[j]=r j="Bandit"D[s]=j Y="CFrame"S=D[Y]Y="new"s=S[Y]Y=1050.4417724609 S=s(Y,C,k)s="CFrameQuest"P=1566.8177490234 C="CFrame"D[s]=S Y=D[C]I=15652541 C="new"k=25.614852905273 s=Y[C]C=1051.8068847656 Y=s(C,k,P)s="CFrameMon"D[s]=Y end else n="Disconnect"I=x[l[3]]n=I[n]n=n(I)I=8857944 end else if I<1064795 then if I<1059775 then Ky[120]=I Ky[123]="MyLevel"Ky[122]=D[Ky[123]]Ky[123]=775 Ky[121]=Ky[122]>=Ky[123]I=Ky[121]and 14277112 or 5201080 Ky[117]=Ky[121]else J="Notify"P="Duration"d=5 j="Title"I=x[l[4]]k="rbxassetid://112260905957264"J=I[J]s="Notification Sike Hub"S="Content"C="Image"Y="Done Rengoku"r={[j]=s,[S]=Y,[C]=k,[P]=d}J=J(I,r)J="wait"I=D[J]r=1 J=I(r)J="_G"r=false I=D[J]J="FarmRengoku"I[J]=r I=16566137 end else J="task"s="LevelQuest"n=D[J]J="wait"r="Remotes"I=n[J]J=2 n=I(J)J=x[l[3]]n=J[r]j="NameQuest"J="CommF_"I=n[J]r=D[j]j=D[s]n="InvokeServer"n=I[n]J="StartQuest"n=n(I,J,r,j)J="task"n=D[J]J="wait"I=n[J]J=1 r="CFrameMon"n=I(J)I=x[l[1]]J=D[r]n=I(J)I=12114109 end end end end end end end else if I<1635767 then if I<1338775 then if I<1173005 then if I<1129609 then if I<1103030 then if I<1090797 then if I<1080076 then if I<1073583 then Y=72.995 I=7266434 r="Mercenary"S="CFrame"C=1470.8189 J={r}r="MobMaterialFarm"D[r]=J s=D[S]S="new"j=s[S]S=-1072.5662 s={j(S,Y,C)}r={o(s)}j="PosMobMaterial"D[j]=r else J=nil n={}I=D["DZ8cd6VdF84Erd"]end else if I<1089193 then I=C and 5581485 or 10968652 else P=50.118114471436 k="CFrame"I=x[l[2]]C=D[k]k="new"Y=C[k]d=-122.81352996826 k=5541.279296875 C={Y(k,P,d)}S=I(o(C))H=-122.81352996826 E="CFrame"e=D[E]E="new"b=50.118114471436 d=e[E]E=5541.279296875 e=d(E,b,H)d="Position"P=e[d]e=x[l[3]]E="Position"d=e[E]k=P-d P="Magnitude"C=k[P]k=15 Y=C<=k I=Y and 5994947 or 3831338 S=Y end end else if I<1096373 then if I<1091916 then r=x[l[1]]s="Simulation Data"I=8855325 j=r(s)r=200 J=j>=r n=J else j="CFrame"I=x[l[1]]S=-10075.373046875 r=D[j]j="new"J=r[j]s=317.89672851563 j=-3032.7641601563 r={J(j,s,S)}n=I(o(r))I=12007480 end else I=Y and 3406811 or 10668157 end end else if I<1117805 then if I<1112346 then if I<1105417 then j="CFrame"I=x[l[1]]r=D[j]j="new"S=4373.3002929688 J=r[j]j=944.15789794922 s=20.919729232788 r={J(j,s,S)}n=I(o(r))I=12007480 else I=n and 16364000 or 2253769 end else if I<1113732 then I=1986070 else n="GetMobAlive"j="Mon"I=D[n]r=D[j]J={r}n=I(J)I="v"J="v"D[I]=n I=D[J]I=I and 7948453 or 2456750 end end else if I<1124959 then if I<1123230 then I=Ky[138]I=Ky[135]and 1525789 or 10263473 else I=7303759 end else e="HumanoidRootPart"P=I d="FindFirstChild"d=S[d]d=d(S,e)k=d I=d and 8341488 or 1891360 end end end else if I<1148971 then if I<1142227 then if I<1138658 then if I<1131339 then I=2745570 else I=D["S76PM9IS7JFfq"]n={}end else if I<1140582 then j=n n={S}C="attackMobs"I="Process"I=J[I]Y=J[C]C=x[l[1]]I=I(J,Y,C,S,s,j)C="attackPlayers"Y=J[C]C=x[l[2]]I="Process"I=J[I]I=I(J,Y,C,S,s,j)I=D["nylV0G80KSDU"]else J=G[1]s="_G"n="_G"r=J I=D[n]n="FarmRengoku"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="Rengoku"I[n]=r n="SaveSettings"I=D[n]n=I()n="StopTween"I=D[n]j=D[s]s="FarmRengoku"r=j[s]n=I(r)I=D["iXz4oW5Wuldj0v"]n={}J=nil end end else if I<1145749 then if I<1144696 then k="topQ"C=D[k]Y=not C S=Y I=3374397 else I=j I=n and 12333414 or 6177759 end else I=14235438 end end else if I<1161072 then if I<1155832 then if I<1152283 then I=z b=g I=536944 else I=1622059 end else s="task"j=D[s]e="NearChest"s="wait"r=j[s]s=.2 Y="CFrame"j=r(s)r=x[l[3]]S=D[Y]Y="new"s=S[Y]d=D[e]e="GetPivot"e=d[e]e=e(d)d="Position"Y=e[d]S={s(Y)}Y="IsDisabled"j=r(o(S))S="NearChest"j=I s=D[S]S="GetAttribute"S=s[S]S=S(s,Y)I=S and 4177616 or 12070904 r=S end else if I<1169577 then if I<1162115 then I=n and 2010618 or 2156935 else Y=2 s="Lighting"S="Sky"j=D[s]s="WaitForChild"s=j[s]s=s(j,S,Y)r=s I=12683853 end else I=7788150 C=nil Y=nil k=nil end end end end else if I<1239573 then if I<1211606 then if I<1197454 then if I<1182161 then if I<1179961 then I=P C=k I=1902441 else Ky[18]=I Ky[21]="MyLevel"Ky[20]=D[Ky[21]]Ky[21]=175 Ky[19]=Ky[20]>=Ky[21]I=Ky[19]and 9895260 or 9953102 Ky[15]=Ky[19]end else if I<1190403 then Ky[213]="MyLevel"Ky[212]=D[Ky[213]]Ky[213]=1325 Ky[211]=Ky[212]>=Ky[213]Ky[210]=I Ky[207]=Ky[211]I=Ky[211]and 11204183 or 3160962 else I=8810732 end end else if I<1202348 then if I<1200378 then Ky[87]="MyLevel"Ky[84]=I Ky[86]=D[Ky[87]]Ky[87]=525 Ky[85]=Ky[86]>=Ky[87]I=Ky[85]and 11884849 or 10738321 Ky[81]=Ky[85]else I=n and 13108074 or 13801779 end else J="_G"n=D[J]J="SaveConfig"I=n[J]I=I and 8670545 or 3922074 end end else if I<1225426 then if I<1216508 then if I<1212343 then I=6525455 else I=Ky[204]I=Ky[201]and 620150 or 1186889 end else if I<1224528 then E="HumanoidRootPart"e=S[E]E="OriginalSize"d=e[E]E="BossNotifier"e="FindFirstChild"e=d[e]e=e(d,E)k=e I=7202512 else e=d g="Character"H=k[g]g="HumanoidRootPart"r=e b=H[g]I=11100204 H="Position"E=b[H]J=E end end else if I<1234247 then if I<1232341 then s="Hop"I=D[s]s=I()I=16616800 else I=11842207 end else C="FindFirstChild"k="HumanoidRootPart"C=S[C]C=C(S,k)Y=C I=C and 3969304 or 14091249 s=r end end end else if I<1292573 then if I<1263079 then if I<1246115 then if I<1244304 then I=k I=C and 3671466 or 12722754 else E="task"e=D[E]H="Position"E="wait"j=e[E]E=.3 e=j(E)j=x[l[6]]e=j(P)b=P[H]z="Position"g=x[l[1]]H=g[z]E=b-H b="Magnitude"e=E[b]E=5 j=e<=E I=j and 11381754 or 4570915 end else if I<1261141 then P="_G"k=D[P]I=4572446 P="Cake"C=k[P]Y=not C s=Y else J="_G"n=D[J]J="AutoGetFruit"I=n[J]I=I and 9230139 or 15918891 end end else if I<1288388 then if I<1275933 then I=true I=I and 934109 or 2316844 else a=not p z=z+q n=z<=F n=a and n a=z>=F a=p and a n=a or n a=2825289 I=n and a n=15424647 I=I or n end else I=i I=361570 q=a end end else if I<1320151 then if I<1316610 then if I<1314280 then I=p I=q and 15478714 or 4078429 z=q else r="_G"J=D[r]r="SelectMaterial"n=J[r]J="Scrap Metal + Leather"I=n==J I=I and 16415246 or 7087513 end else I=j I=r and 11170580 or 865780 end else if I<1333186 then if I<1330238 then Ky[474]=I Ky[477]="MyLevel"Ky[476]=D[Ky[477]]Ky[477]=2650 Ky[475]=Ky[476]>=Ky[477]Ky[471]=Ky[475]I=Ky[475]and 3123944 or 4974523 else Ky[36]="AddParagraph"Ky[43]="Moon5Last"Ky[63]=u(7879610,{})Ky[37]=""Ky[38]=""Ky[45]="Moon7"Ky[36]=Ky[35][Ky[36]]Ky[36]=Ky[36](Ky[35],Ky[37],Ky[38])Ky[37]=Q()Ky[40]="Moon2"x[Ky[37]]=Ky[36]Ky[38]="GetMoonInSea"Ky[36]=u(10237256,{})D[Ky[38]]=Ky[36]Ky[38]="Moon0"Ky[41]="Moon3"Ky[44]="Moon6"Ky[36]="http://www.roblox.com/asset/?id=9709135895"D[Ky[38]]=Ky[36]Ky[39]="Moon1"Ky[38]="http://www.roblox.com/asset/?id=9709139597"Ky[42]="Moon4Full"Ky[57]="Hop Server"D[Ky[39]]=Ky[38]Ky[39]="http://www.roblox.com/asset/?id=9709143733"D[Ky[40]]=Ky[39]Ky[61]=.5 Ky[40]="http://www.roblox.com/asset/?id=9709149052"D[Ky[41]]=Ky[40]Ky[41]="http://www.roblox.com/asset/?id=9709149431"D[Ky[42]]=Ky[41]Ky[54]="task"Ky[42]="http://www.roblox.com/asset/?id=9709149680"Ky[47]="task"D[Ky[43]]=Ky[42]Ky[43]="http://www.roblox.com/asset/?id=9709150086"D[Ky[44]]=Ky[43]Ky[44]="http://www.roblox.com/asset/?id=9709150401"D[Ky[45]]=Ky[44]Ky[52]="task"Ky[46]=D[Ky[47]]Ky[47]="spawn"Ky[45]=Ky[46][Ky[47]]Ky[55]="task"Ky[59]=""Ky[53]="task"Ky[47]=u(8547720,{Ky[37]})Ky[46]=Ky[45](Ky[47])Ky[47]=""Ky[46]=""Ky[45]="AddParagraph"Ky[45]=Ky[35][Ky[45]]Ky[49]="task"Ky[45]=Ky[45](Ky[35],Ky[46],Ky[47])Ky[46]=Q()Ky[62]="Callback"Ky[47]="CakeReadySpawn"x[Ky[46]]=Ky[45]Ky[45]=false D[Ky[47]]=Ky[45]Ky[48]=D[Ky[49]]Ky[49]="spawn"Ky[51]="task"Ky[47]=Ky[48][Ky[49]]Ky[49]=R(8830029,{Ny,Ky[46];A})Ky[48]=Ky[47](Ky[49])Ky[47]="AddParagraph"Ky[47]=Ky[35][Ky[47]]Ky[49]=""Ky[48]=""Ky[50]="task"Ky[47]=Ky[47](Ky[35],Ky[48],Ky[49])Ky[48]=Q()x[Ky[48]]=Ky[47]Ky[49]=D[Ky[50]]Ky[50]="spawn"Ky[47]=Ky[49][Ky[50]]Ky[50]=K(2511513,{Ny;Ky[48]})Ky[49]=Ky[47](Ky[50])Ky[47]="AddParagraph"Ky[49]=""Ky[50]=""Ky[47]=Ky[35][Ky[47]]Ky[47]=Ky[47](Ky[35],Ky[49],Ky[50])Ky[49]=Q()x[Ky[49]]=Ky[47]Ky[50]=D[Ky[51]]Ky[51]="spawn"Ky[47]=Ky[50][Ky[51]]Ky[51]=h(15854528,{Ny;A,Ky[49]})Ky[50]=Ky[47](Ky[51])Ky[51]=""Ky[50]=""Ky[47]="AddParagraph"Ky[47]=Ky[35][Ky[47]]Ky[47]=Ky[47](Ky[35],Ky[50],Ky[51])Ky[60]="Debounce"Ky[50]=Q()x[Ky[50]]=Ky[47]Ky[51]=D[Ky[52]]Ky[52]="spawn"Ky[47]=Ky[51][Ky[52]]Ky[52]=u(13005226,{Ky[50]})Ky[51]=Ky[47](Ky[52])Ky[47]="AddParagraph"Ky[52]=""Ky[51]=""Ky[47]=Ky[35][Ky[47]]Ky[47]=Ky[47](Ky[35],Ky[51],Ky[52])Ky[51]=Q()x[Ky[51]]=Ky[47]Ky[52]=D[Ky[53]]Ky[53]="spawn"Ky[47]=Ky[52][Ky[53]]Ky[53]=W(3535765,{Ky[51]})Ky[52]=Ky[47](Ky[53])Ky[64]=R(5990065,{})Ky[53]=""Ky[52]=""Ky[47]="AddParagraph"Ky[47]=Ky[35][Ky[47]]Ky[47]=Ky[47](Ky[35],Ky[52],Ky[53])Ky[52]=Q()x[Ky[52]]=Ky[47]Ky[53]=D[Ky[54]]Ky[54]="spawn"Ky[47]=Ky[53][Ky[54]]Ky[54]=h(10861480,{Ky[52]})Ky[53]=Ky[47](Ky[54])Ky[58]="Description"Ky[54]=""Ky[47]="AddParagraph"Ky[53]=""Ky[47]=Ky[35][Ky[47]]Ky[47]=Ky[47](Ky[35],Ky[53],Ky[54])Ky[53]=Q()x[Ky[53]]=Ky[47]Ky[54]=D[Ky[55]]Ky[55]="spawn"Ky[47]=Ky[54][Ky[55]]Ky[56]="task"Ky[55]=K(5546503,{Ky[53]})Ky[54]=Ky[47](Ky[55])Ky[47]="AddParagraph"Ky[47]=Ky[35][Ky[47]]Ky[55]=""Ky[54]=""Ky[47]=Ky[47](Ky[35],Ky[54],Ky[55])Ky[54]=Q()x[Ky[54]]=Ky[47]Ky[55]=D[Ky[56]]Ky[56]="spawn"Ky[47]=Ky[55][Ky[56]]Ky[56]=h(5080089,{Ky[54]})Ky[55]=Ky[47](Ky[56])Ky[55]="Hop Server"Ky[47]="AddSection"Ky[47]=Ky[35][Ky[47]]Ky[47]=Ky[47](Ky[35],Ky[55])Ky[56]="Name"Ky[55]={[Ky[56]]=Ky[57],[Ky[58]]=Ky[59];[Ky[60]]=Ky[61];[Ky[62]]=Ky[63]}Ky[47]="AddButton"Ky[47]=Ky[35][Ky[47]]Ky[62]=.5 Ky[58]=""Ky[47]=Ky[47](Ky[35],Ky[55])Ky[57]="Local Player"Ky[59]="Description"Ky[55]="MakeTab"Ky[47]=x[Ky[26]]Ky[56]={Ky[57],Ky[58]}Ky[58]="Teleport Sea 1"Ky[55]=Ky[47][Ky[55]]Ky[61]="Debounce"Ky[55]=Ky[55](Ky[47],Ky[56])Ky[57]="Name"Ky[63]="Callback"Ky[60]="Dịch Chuyển Đến Sea 1"Ky[47]="AddButton"Ky[56]={[Ky[57]]=Ky[58];[Ky[59]]=Ky[60];[Ky[61]]=Ky[62],[Ky[63]]=Ky[64]}Ky[59]="Description"Ky[58]="Teleport Sea 2"Ky[62]=.5 Ky[61]="Debounce"Ky[47]=Ky[55][Ky[47]]Ky[60]="Dịch Chuyển Đến Sea 2"Ky[47]=Ky[47](Ky[55],Ky[56])Ky[47]="AddButton"Ky[57]="Name"Ky[63]="Callback"Ky[47]=Ky[55][Ky[47]]Ky[64]=W(1995772,{})Ky[56]={[Ky[57]]=Ky[58];[Ky[59]]=Ky[60],[Ky[61]]=Ky[62],[Ky[63]]=Ky[64]}Ky[60]="Dịch Chuyển Đến Sea 3"Ky[57]="Name"Ky[62]=.5 Ky[58]="Teleport Sea 3"Ky[47]=Ky[47](Ky[55],Ky[56])Ky[63]="Callback"Ky[64]=K(4116196,{})Ky[59]="Description"Ky[61]="Debounce"Ky[47]="AddButton"Ky[47]=Ky[55][Ky[47]]Ky[56]={[Ky[57]]=Ky[58],[Ky[59]]=Ky[60],[Ky[61]]=Ky[62];[Ky[63]]=Ky[64]}Ky[58]="Teleport To Dungeon"Ky[60]=""Ky[59]="Description"Ky[57]="Name"Ky[61]="Debounce"Ky[62]=.5 Ky[47]=Ky[47](Ky[55],Ky[56])Ky[63]="Callback"Ky[64]=W(2587628,{})Ky[47]="AddButton"Ky[56]={[Ky[57]]=Ky[58];[Ky[59]]=Ky[60];[Ky[61]]=Ky[62];[Ky[63]]=Ky[64]}Ky[47]=Ky[55][Ky[47]]Ky[47]=Ky[47](Ky[55],Ky[56])Ky[56]="World1"Ky[47]=D[Ky[56]]I=Ky[47]and 10565988 or 16210049 end else s=r C="table"Y=D[C]k="AdminName"C="find"I=Y[C]P="Name"C=D[k]k=S[P]Y=I(C,k)I=Y and 12943019 or 431771 end end end end end else if I<1510912 then if I<1431699 then if I<1369656 then if I<1354727 then if I<1350808 then if I<1348610 then S=-7554.6254882813 j="CFrame"I=x[l[1]]r=D[j]j="new"s=375.00942993164 J=r[j]j=-12468.538085938 r={J(j,s,S)}n=I(o(r))I=12007480 else J="GetAttribute"n=x[l[1]]r="UnbreakableAll"J=n[J]J=J(n,r)n=true I=J==n I=I and 2925042 or 9931397 end else if I<1353219 then s="CheckHasQuest"j=D[s]S="Diablo"s=j(S)r=not s I=r and 9334386 or 11017172 J=r else sy="load"ry=I cy=D[sy]jy=cy~=k I=jy and 14856358 or 5716227 Qy=jy end end else if I<1367188 then if I<1359191 then I=1711439 else J=r I=j I=15780342 end else E="1"b="GetFrame1"d=P I="FindFirstChild"I=e[I]I=I(e,E)E="GetFrame1"D[E]=I E=D[b]I=E and 3596872 or 5677487 end end else if I<1403396 then if I<1388919 then if I<1374521 then C="BeforeFloor"Y=D[C]S=not Y I=10651231 s=S else Dy=false ny=Q()xy=I x[ny]=Dy Qy=B(13457601,{ny})Jy=e(Qy)I=Jy and 15890556 or 16141922 Dy=Jy end else if I<1401451 then J=G[1]r=J n="_G"I=D[n]n="GomQuai"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="BringMob"r=J J=nil I[n]=r n="SaveSettings"I=D[n]n=I()I=D["oKaWuyY8pbZHy9"]n={}else n="_G"s="_G"J=G[1]I=D[n]r=J n="Auto_Saber"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="Saber"r=J I[n]=r n="SaveSettings"I=D[n]n=I()n="StopTween"I=D[n]j=D[s]s="Auto_Saber"r=j[s]n=I(r)J=nil I=D["OOmxYZ1WIsnMW"]n={}end end else if I<1429550 then if I<1419742 then Ky[459]="MyLevel"Ky[458]=D[Ky[459]]Ky[459]=2599 Ky[457]=Ky[458]<=Ky[459]Ky[453]=Ky[457]I=12648026 else P="getDataFromId"k=x[l[3]]I=k[P]Y=s d="ItemId"P=C[d]k=I(P)I="unwrap"I=k[I]I=I(k)k=I I=k and 4519954 or 5805677 P=k end else g="Humanoid"H=Y[g]g="Health"b=H[g]H=0 E=b>H d=E I=13635063 end end end else if I<1457628 then if I<1453144 then if I<1443848 then if I<1440498 then n={}I=D["QLvlAlI7vzxTB"]else n={}I=D["QssgFSushWHI1e"]end else if I<1449083 then n="InvokeServer"r="Buy"I=x[l[2]]j=x[l[1]]n=I[n]J=r..j r=true n=n(I,J,r)J=n n=1 I=J==n I=I and 1453143 or 7101372 else r="table"n=D[r]r="insert"I=n[r]r=x[l[3]]j=x[l[1]]n=I(r,j)I=7101372 end end else if I<1456615 then if I<1453794 then n="ChildAdded"r=B(5138740,{l[1]})J=G[1]I=J[n]n="Connect"J=nil n=I[n]n=n(I,r)I=x[l[1]]n=I()I=D["imoCJsrAPKyOhy"]n={}else j=S I=Y I=11941773 end else J="task"n=D[J]J="wait"I=n[J]J=1 n=I(J)I=n and 11957012 or 738856 end end else if I<1475012 then if I<1471794 then if I<1461929 then I=x[l[1]]j="CFrame"r=D[j]j="new"s=16.516613006592 S=1429.0466308594 J=r[j]j=979.79895019531 r={J(j,s,S)}n=I(o(r))I=12007480 else Ky[429]="MyLevel"Ky[428]=D[Ky[429]]Ky[429]=2449 I=5282989 Ky[427]=Ky[428]<=Ky[429]Ky[423]=Ky[427]end else n={}I=D["H33XShNMH9DdB"]end else if I<1510279 then if I<1503869 then k="Type"C=D[k]k="Circle"n=C==k I=n and 12831088 or 5394912 else z="GetAttribute"b=I g=x[l[9]]z=g[z]F="CurrentLocation"z=z(g,F)g="Underwater City"H=z==g E=H I=H and 5043160 or 2278550 end else I=e I=j and 1152376 or 1245500 end end end end else if I<1555582 then if I<1535939 then if I<1527676 then if I<1525776 then if I<1515134 then n=x[l[1]]J="DragonClaw"I=n==J I=I and 2196598 or 1448607 else I=x[l[1]]n=I()n={}I=D["6wLeyOPy8SGQ"]end else if I<1526327 then Ky[141]="NameMon"Ky[138]="Mon"Ky[148]=.500031412 Ky[143]="CFrame"Ky[145]=-3216.06812 Ky[135]="Marine Captain"Ky[154]=.866007268 D[Ky[138]]=Ky[135]Ky[139]="LevelQuest"Ky[140]="NameQuest"Ky[138]=2 D[Ky[139]]=Ky[138]Ky[139]="MarineQuest3"D[Ky[140]]=Ky[139]Ky[140]="Marine Captain"Ky[144]=71.7140732 Ky[153]=0 Ky[152]=-0.500031412 Ky[147]=0 D[Ky[141]]=Ky[140]Ky[146]=.866007268 Ky[142]=D[Ky[143]]Ky[151]=0 I=6121480 Ky[143]="new"Ky[141]=Ky[142][Ky[143]]Ky[149]=0 Ky[150]=1 Ky[143]=-2440.79639 Ky[142]=Ky[141](Ky[143],Ky[144],Ky[145],Ky[146],Ky[147],Ky[148],Ky[149],Ky[150],Ky[151],Ky[152],Ky[153],Ky[154])Ky[145]=80.176582336426 Ky[144]="CFrame"Ky[141]="CFrameQuest"D[Ky[141]]=Ky[142]Ky[143]=D[Ky[144]]Ky[144]="new"Ky[141]=Ky[143][Ky[144]]Ky[144]=-1861.2310791016 Ky[146]=-3254.6975097656 Ky[143]=Ky[141](Ky[144],Ky[145],Ky[146])Ky[141]="CFrameMon"D[Ky[141]]=Ky[143]else r="_G"J=D[r]r="ChonDao"n=J[r]J="Under Water Island"I=n==J I=I and 13805428 or 9894003 end end else if I<1531670 then if I<1528669 then n={}J=nil I=D["SFZqwlAYEEAL"]else C="_G"Y=D[C]C="TweenFruits"S=Y[C]j=S I=12326780 end else d=P r=d n=k j=n I=2229922 end end else if I<1547138 then if I<1541429 then if I<1538949 then Y,C=s(S,Y)I=Y and 338121 or 6224093 else s=nil I=14848165 S=nil end else w="_G"Iy=D[w]w="SelectMaterial"y=Iy[w]Iy="Gunpowers"U=y==Iy I=U and 12210382 or 363507 end else if I<1554723 then if I<1547326 then n="_G"J=G[1]r=J I=D[n]n="AutoStoreFruit"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="Store"r=J I[n]=r n="SaveSettings"I=D[n]n=I()n={}J=nil I=D["rqapLtppXmKW3"]else r="_G"J=D[r]r="ChonDao"n=J[r]J="WindMill"I=n==J I=I and 1458401 or 13322771 end else Ky[180]="Mon"Ky[177]="Magma Ninja"D[Ky[180]]=Ky[177]Ky[182]="NameQuest"Ky[181]="LevelQuest"Ky[180]=1 Ky[187]=-5369.7431640625 D[Ky[181]]=Ky[180]Ky[185]="CFrame"Ky[181]="FireSideQuest"Ky[183]="NameMon"D[Ky[182]]=Ky[181]Ky[182]="Magma Ninja"D[Ky[183]]=Ky[182]Ky[184]=D[Ky[185]]Ky[185]="new"Ky[186]=29.479633331299 Ky[183]=Ky[184][Ky[185]]Ky[185]=-5404.1625976563 Ky[184]=Ky[183](Ky[185],Ky[186],Ky[187])Ky[186]="CFrame"Ky[188]=-5474.6088867188 Ky[183]="CFrameQuest"D[Ky[183]]=Ky[184]Ky[185]=D[Ky[186]]Ky[186]="new"Ky[183]=Ky[185][Ky[186]]Ky[186]=-5751.2529296875 Ky[187]=139.89270019531 I=6121480 Ky[185]=Ky[183](Ky[186],Ky[187],Ky[188])Ky[183]="CFrameMon"D[Ky[183]]=Ky[185]end end end else if I<1601887 then if I<1592010 then if I<1584411 then if I<1563701 then n={}I=D["CS99M9rtx1e6I"]else s="game"Y="https://games.roblox.com/v1/games/"j="HttpService"r="game"n=D[r]r="GetService"r=n[r]r=r(n,j)n="JSONDecode"d="game"j=D[s]P=D[d]d="PlaceId"k=P[d]d="/servers/Public?sortOrder=Asc&limit=100&cursor="e=x[l[1]]P=d..e C=k..P I=7462480 S=Y..C Y="HttpGet"Y=j[Y]n=r[n]s={Y(j,S)}n=n(r,o(s))J=n end else if I<1588914 then I=8546464 else Ky[291]="MyLevel"Ky[288]=I Ky[290]=D[Ky[291]]Ky[291]=1775 Ky[289]=Ky[290]>=Ky[291]I=Ky[289]and 12295975 or 16572278 Ky[285]=Ky[289]end end else if I<1599620 then if I<1594818 then e="_G"d=D[e]I=7618938 e="Auto_Rainbow_Haki"P=d[e]k=not P Y=k else Ry=I Ky[3]="xpcall"Ky[2]=D[Ky[3]]Ky[1]=Ky[2]~=b my=Ky[1]I=Ky[1]and 7169322 or 8497865 end else S,Y=j(s,S)I=S and 9494565 or 14828071 end end else if I<1616916 then if I<1614315 then if I<1605995 then J="_G"I=D["rxwezBSHd8Xm"]n=D[J]r=false J="StopTween"n[J]=r n={}else j=x[l[1]]J=G[1]s="HUDRoot"r=j[s]j="Root"n=r[j]r="HUD"I=n[r]r="CoreSafeArea"n="FindFirstChild"n=I[n]n=n(I,r)I="Areaq"j="Areaq"D[I]=n r=D[j]I=not r I=I and 10933252 or 529171 end else C="GetDescendants"n="pairs"I=D[n]C=j[C]Y={C(j)}C={I(o(Y))}n=C[1]S=C[3]s=C[2]Y=n I=7430083 end else if I<1629631 then if I<1621002 then Ky[108]="World2"Ky[105]=D[Ky[108]]I=Ky[105]and 9489495 or 6700502 else E="Completed"Y=nil e=x[s]k=nil j=e[E]E=K(14146613,{s;l[3]})s=c(s)P=nil J=nil r=nil e="Connect"e=j[e]C=nil n={}e=e(j,E)d=nil I=D["f2lhipvKlSI8e"]end else Ky[1]=R(15127211,{r})Ky[2]={Ky[1]()}n={o(Ky[2])}I=D["inBaSvQ2WrCgLm"]end end end end end end else if I<1851863 then if I<1728029 then if I<1687196 then if I<1661866 then if I<1655155 then if I<1640750 then if I<1638403 then j="Cookie Crafter"r="CheckHasQuest"J=D[r]r=J(j)I=not r I=I and 194660 or 15164173 else I=9195647 k="Sword"Y=k end else if I<1650851 then n="_G"J=G[1]r=J I=D[n]n="FarmMob"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="FarmMob"s="_G"I[n]=r J=nil n="SaveSettings"I=D[n]n=I()n="StopTween"I=D[n]j=D[s]s="FarmMob"r=j[s]n=I(r)n={}I=D["PO3OAlhJfuRl7"]else I=e k=d I=2048523 end end else if I<1657216 then if I<1656166 then r="Status Moon:"J="Update"j="0 / 7"I=x[l[1]]J=I[J]J=J(I,r,j)I=14424936 else I=S n=s I=15429527 end else n={Y}I=D["pLIwH4kb7QXQBE"]end end else if I<1681669 then if I<1676807 then if I<1673210 then Ky[162]=I Ky[165]="MyLevel"Ky[164]=D[Ky[165]]Ky[165]=1050 Ky[163]=Ky[164]>=Ky[165]I=Ky[163]and 2488541 or 2398690 Ky[159]=Ky[163]else Ky[75]="World2"Ky[74]=D[Ky[75]]I=Ky[74]and 10296533 or 6067610 end else if I<1678970 then I=k I=5243866 n=C else e="Value"d=C[e]e=1 P=d or e I=D["TYI0JP8GFbcL8P"]n={P}end end else if I<1686235 then if I<1682012 then b="Character"k=I d=S[b]I=d and 10898662 or 13205297 C=d else J=.2 n="wait"I=D[n]n=I(J)I=n and 3538256 or 2596680 end else I=nil n={I}I=D["tPIeBq0afhNs"]end end end else if I<1708936 then if I<1699228 then if I<1688763 then if I<1688254 then n="pcall"I=D[n]J=K(14175303,{l[1];l[2],l[3]})n=I(J)I=13993395 else j=x[l[6]]r=j==J n=r I=8291291 end else if I<1692306 then M="Position"V="Position"i=J[V]F=I L=x[l[1]]V=L[M]a=i-V i="Magnitude"p=a[i]a=600 q=p>=a z=q I=q and 8795563 or 14561607 else I=15797437 j=x[s]e="Cancel"e=j[e]e=e(j)end end else if I<1701039 then if I<1699647 then F=x[l[9]]g=I p="CurrentLocation"q="GetAttribute"q=F[q]q=q(F,p)F="Sealed Cavern"z=q==F I=z and 13645349 or 4431058 H=z else H=250 I=11104721 b=e<=H E=b end else j,S=J(r,j)I=j and 16371764 or 3120218 end end else if I<1716871 then if I<1715860 then if I<1712118 then n="wait"I=D[n]J=.2 n=I(J)I=n and 6552897 or 6931689 else J=c(J)I=5511314 end else n="pairs"I=D[n]j=x[l[1]]S="GetChildren"S=j[S]s={S(j)}j={I(o(s))}J=j[2]n=j[1]r=j[3]j=n I=11629138 end else if I<1721016 then if I<1718818 then J=G[1]r="_G"n=D[r]r="Settings"I=n[r]n="AutoStats"r=J I[n]=r n="SaveSettings"I=D[n]n=I()J=nil I=D["eTSiKwNUjSQi"]n={}else Ky[354]="Mon"Ky[356]="NameQuest"Ky[355]="LevelQuest"Ky[351]="Peanut President"Ky[365]=0 Ky[360]=38.104167938232 D[Ky[354]]=Ky[351]Ky[359]="CFrame"Ky[354]=2 D[Ky[355]]=Ky[354]Ky[357]="NameMon"Ky[355]="NutsIslandQuest"Ky[364]=-1 D[Ky[356]]=Ky[355]Ky[356]="Peanut President"Ky[367]=0 D[Ky[357]]=Ky[356]Ky[362]=0 Ky[366]=1 Ky[368]=1 Ky[361]=-10194.21875 Ky[358]=D[Ky[359]]Ky[359]="new"Ky[369]=0 Ky[370]=0 Ky[357]=Ky[358][Ky[359]]I=7654952 Ky[359]=-2104.3908691406 Ky[363]=0 Ky[358]=Ky[357](Ky[359],Ky[360],Ky[361],Ky[362],Ky[363],Ky[364],Ky[365],Ky[366],Ky[367],Ky[368],Ky[369],Ky[370])Ky[357]="CFrameQuest"D[Ky[357]]=Ky[358]Ky[360]="CFrame"Ky[359]=D[Ky[360]]Ky[361]=38.103168487549 Ky[360]="new"Ky[362]=-10422.4296875 Ky[357]=Ky[359][Ky[360]]Ky[360]=-1859.3540039063 Ky[359]=Ky[357](Ky[360],Ky[361],Ky[362])Ky[357]="CFrameMon"D[Ky[357]]=Ky[359]end else Ky[99]="Galley Captain"Ky[103]="LevelQuest"Ky[102]="Mon"Ky[104]="NameQuest"D[Ky[102]]=Ky[99]Ky[109]=4087.6826171875 Ky[107]="CFrame"Ky[102]=2 D[Ky[103]]=Ky[102]Ky[103]="FountainQuest"Ky[108]=76.373168945313 Ky[105]="NameMon"D[Ky[104]]=Ky[103]I=15652541 Ky[104]="Galley Captain"D[Ky[105]]=Ky[104]Ky[106]=D[Ky[107]]Ky[107]="new"Ky[105]=Ky[106][Ky[107]]Ky[107]=5259.7983398438 Ky[106]=Ky[105](Ky[107],Ky[108],Ky[109])Ky[108]="CFrame"Ky[105]="CFrameQuest"D[Ky[105]]=Ky[106]Ky[107]=D[Ky[108]]Ky[108]="new"Ky[105]=Ky[107][Ky[108]]Ky[110]=4709.0668945313 Ky[109]=115.51163482666 Ky[108]=5651.3369140625 Ky[107]=Ky[105](Ky[108],Ky[109],Ky[110])Ky[105]="CFrameMon"D[Ky[105]]=Ky[107]end end end end else if I<1777055 then if I<1759552 then if I<1744091 then if I<1732769 then if I<1731967 then S,k=Y(s,S)I=S and 5341219 or 8272211 else I=D["JuHqZRDJOYbh7m"]r=nil J=nil n={}j=nil s=nil end else if I<1737152 then I=3694333 else g="Humanoid"H=S[g]g="Health"b=H[g]H=0 E=b>H d=E I=9362609 end end else if I<1755659 then if I<1747319 then P="HumanoidRootPart"d="BossNotifier"k=S[P]P="FindFirstChild"P=k[P]P=P(k,d)C=P I=P and 13716187 or 10960152 else r="_G"J=D[r]r="ChonDao"n=J[r]J="Two Snow Mountain"I=n==J I=I and 2475001 or 16400762 end else I=Ky[258]I=Ky[255]and 8150836 or 10287642 end end else if I<1764300 then if I<1762826 then if I<1761591 then Ky[235]="LevelQuest"Ky[234]="Mon"Ky[237]="NameMon"Ky[231]="Water Fighter"D[Ky[234]]=Ky[231]Ky[241]=-10146 Ky[234]=2 Ky[236]="NameQuest"D[Ky[235]]=Ky[234]Ky[235]="ForgottenQuest"Ky[239]="CFrame"D[Ky[236]]=Ky[235]Ky[236]="Water Fighter"Ky[240]=240 D[Ky[237]]=Ky[236]Ky[238]=D[Ky[239]]Ky[242]=-10501 I=6121480 Ky[239]="new"Ky[237]=Ky[238][Ky[239]]Ky[239]=-3054 Ky[238]=Ky[237](Ky[239],Ky[240],Ky[241])Ky[237]="CFrameQuest"Ky[240]="CFrame"D[Ky[237]]=Ky[238]Ky[239]=D[Ky[240]]Ky[240]="new"Ky[237]=Ky[239][Ky[240]]Ky[241]=252 Ky[240]=-3291 Ky[239]=Ky[237](Ky[240],Ky[241],Ky[242])Ky[237]="CFrameMon"D[Ky[237]]=Ky[239]else I=8117336 d="unpack"P=D[d]n=P end else if I<1763387 then I=k S=C I=1453957 else I=6049579 S=nil J=nil end end else if I<1770896 then if I<1764466 then r=G[2]J=G[1]S="ReplicatedStorage"s="game"j=D[s]s="GetService"s=j[s]s=s(j,S)j="Modules"n=s[j]j="Net"I=n[j]j="RE/ShootGunEvent"n="FindFirstChild"n=I[n]k="game"Y=true s=0 n=n(I,j)S=0 j={r}I="FireServer"I=n[I]I=I(n,J,j)I=x[l[1]]C=D[k]j=0 k=1 n="SendMouseButtonEvent"n=I[n]n=n(I,j,s,S,Y,C,k)n="wait"Y=false j=.05 I=D[n]r=nil s=0 n=I(j)k="game"j=0 I=x[l[1]]n="SendMouseButtonEvent"n=I[n]J=nil S=0 C=D[k]k=1 n=n(I,j,s,S,Y,C,k)n={}I=D["oPizLYuWtfltiD"]else I=Ky[168]I=Ky[165]and 6331745 or 9316066 end else C="midY"J=x[l[3]]S="midX"s=D[S]Y=D[C]C=30 S=Y-C C=true Y=0 j="SendMouseButtonEvent"P="game"j=J[j]I=15999565 k=D[P]P=0 j=j(J,s,S,Y,C,k,P)s="task"j=D[s]s="wait"J=j[s]s=1 S="midX"j=J(s)j="SendMouseButtonEvent"C="midY"J=x[l[3]]s=D[S]P="game"Y=D[C]C=30 S=Y-C C=false k=D[P]Y=0 j=J[j]P=0 j=j(J,s,S,Y,C,k,P)s=1 j="wait"J=D[j]j=J(s)end end end else if I<1810341 then if I<1805545 then if I<1794081 then if I<1783787 then Ky[480]="Mon"Ky[486]=-1992.4481201172 Ky[487]=9614.3935546875 Ky[477]="High Disciple"Ky[483]="NameMon"Ky[482]="NameQuest"Ky[485]="CFrame"Ky[481]="LevelQuest"D[Ky[480]]=Ky[477]Ky[480]=1 Ky[488]=9696.48046875 I=7654952 D[Ky[481]]=Ky[480]Ky[481]="SubmergedQuest3"D[Ky[482]]=Ky[481]Ky[482]="High Disciple"D[Ky[483]]=Ky[482]Ky[484]=D[Ky[485]]Ky[485]="new"Ky[483]=Ky[484][Ky[485]]Ky[485]=9635.8701171875 Ky[484]=Ky[483](Ky[485],Ky[486],Ky[487])Ky[486]="CFrame"Ky[483]="CFrameQuest"D[Ky[483]]=Ky[484]Ky[485]=D[Ky[486]]Ky[487]=-1993.4559326172 Ky[486]="new"Ky[483]=Ky[485][Ky[486]]Ky[486]=9843.578125 Ky[485]=Ky[483](Ky[486],Ky[487],Ky[488])Ky[483]="CFrameMon"D[Ky[483]]=Ky[485]else r,S=j(J,r)I=r and 8626363 or 12604216 end else if I<1800120 then k=x[l[7]]P="Cup"I=5643522 C=k[P]S=C else I=14178354 r=nil end end else if I<1809563 then if I<1807462 then I=false n={I}I=D["8iZKi9EEV4zulV"]else j="Special Microchip"I=2083203 r="CheckItemPlayer"J=D[r]r=J(j)n=r end else Ky[471]="MyLevel"Ky[470]=D[Ky[471]]Ky[471]=2649 Ky[469]=Ky[470]<=Ky[471]I=3351473 Ky[465]=Ky[469]end end else if I<1839007 then if I<1836478 then if I<1814230 then d="HumanoidRootPart"I=P[d]d=I b="GetPivot"b=P[b]b=b(P)H="Position"E=b[H]H="Position"b=s[H]e=E-b H=4 E="Magnitude"I=e[E]e=I b=e>H I=b and 4820687 or 11080364 E=b else F="Name"E=I z="table"g=D[z]z="find"H=g[z]z=P[F]g=H(J,z)b=not g I=b and 11820593 or 2257770 e=b end else k="CurrentSea"C=D[k]k="Sea2"Y=C==k I=Y and 7140188 or 12835833 end else if I<1847896 then if I<1842490 then S=nil I=14145742 s=nil else J="_G"n=D[J]J="EspPlayer"I=n[J]I=I and 12774666 or 202088 end else J="PlayerDropdown"n=D[J]J="CLEAR_DROPDOWN"I=n[J]n=I()I={}J=I Y="game"n="pairs"I=D[n]S=D[Y]Y="Players"s=S[Y]Y="GetChildren"Y=s[Y]S={Y(s)}s={I(o(S))}j=s[3]I=16727331 n=s[1]r=s[2]s=n end end end end end else if I<1996687 then if I<1924109 then if I<1891057 then if I<1870406 then if I<1861270 then if I<1854304 then I=n and 3345248 or 1856275 else n={}I=D["3Sz9Anif7ypCY"]end else if I<1867533 then P="MobDungeon"k="DistMobDungeon"C=D[k]I=6114186 k="DistanceMobDungeon"D[k]=C k=S D[P]=k else Y=I d="Hydra Leader"P="CheckHasQuest"k=D[P]P=k(d)C=not P S=C I=C and 15731601 or 177358 end end else if I<1883537 then if I<1875915 then n="NotificationStack"I="FindFirstChild"I=r[I]I=I(r,n)j=I I=not j I=I and 6650153 or 1615255 else I=15714794 end else I=3656413 end end else if I<1908796 then if I<1903474 then if I<1895957 then Y=k I=P I=13707716 else I=C and 9333119 or 5369358 end else if I<1907023 then s,Y=r(j,s)I=s and 10355941 or 8966831 else I=3056794 end end else if I<1914486 then if I<1913468 then r="ipairs"C="GetChildren"I=D[r]S=x[l[2]]C=S[C]Y={C(S)}S={I(o(Y))}j=S[2]s=S[3]I=10324571 r=S[1]else d="MyLevel"P=D[d]d=10 C=I k=P>=d I=k and 5167199 or 12465918 s=k end else P="_G"k=D[P]P="HealthBackFarm"C=k[P]E="_G"P=I e=D[E]E="HealthSafe"d=e[E]e=20 I=7576055 k=d or e Y=C>k s=Y end end end else if I<1973044 then if I<1959794 then if I<1927261 then if I<1924827 then i="CFrame"p="Core"V=149.4673 q="Factory Staff"F={q,p}L=-289.7397 q="MobMaterialFarm"D[q]=F a=D[i]i="new"p=a[i]M=87.9384 i=-222.3027 a=p(i,V,L)V="CFrame"i=D[V]V="new"L=92.4901 p=i[V]V=694.2691 i={p(V,L,M)}q={a,o(i)}p="PosMobMaterial"I=8810732 D[p]=q else r,S=j(J,r)I=r and 10746812 or 12864765 end else if I<1930643 then P="workspace"I=5400929 n=nil j=n s="pairs"n=D[s]k=D[P]P="Enemies"C=k[P]P="GetChildren"P=C[P]k={P(C)}C={n(o(k))}s=C[1]S=C[2]Y=C[3]else s=nil I=4537691 j=nil Y=nil C=nil S=nil end end else if I<1971007 then if I<1969671 then I=n and 10173526 or 11315685 else J="task"n=D[J]J="wait"I=n[J]J=.2 n=I(J)I=n and 945026 or 16742490 end else Ky[219]="Snow Lurker"Ky[235]=0 Ky[231]=0 Ky[228]=26.7997818 Ky[230]=-0.933587909 Ky[224]="NameQuest"Ky[222]="Mon"Ky[223]="LevelQuest"Ky[233]=0 D[Ky[222]]=Ky[219]Ky[222]=2 D[Ky[223]]=Ky[222]Ky[223]="FrostQuest"Ky[237]=0 Ky[227]="CFrame"Ky[225]="NameMon"D[Ky[224]]=Ky[223]Ky[224]="Snow Lurker"D[Ky[225]]=Ky[224]Ky[236]=.358349502 Ky[234]=1 Ky[226]=D[Ky[227]]Ky[227]="new"Ky[225]=Ky[226][Ky[227]]Ky[232]=-0.358349502 Ky[238]=-0.933587909 Ky[227]=5667.6582 Ky[229]=-6486.08984 Ky[226]=Ky[225](Ky[227],Ky[228],Ky[229],Ky[230],Ky[231],Ky[232],Ky[233],Ky[234],Ky[235],Ky[236],Ky[237],Ky[238])Ky[228]="CFrame"Ky[225]="CFrameQuest"Ky[229]=69.194374084473 D[Ky[225]]=Ky[226]I=6121480 Ky[227]=D[Ky[228]]Ky[228]="new"Ky[225]=Ky[227][Ky[228]]Ky[228]=5407.0737304688 Ky[230]=-6880.8803710938 Ky[227]=Ky[225](Ky[228],Ky[229],Ky[230])Ky[225]="CFrameMon"D[Ky[225]]=Ky[227]end end else if I<1987527 then if I<1982100 then if I<1975729 then cy=x[r]I=4102231 sy=cy()else n="GetPivot"d="GetChildren"s=G[4]r=G[2]J=G[1]S="Position"n=r[n]j=G[3]n=n(r)I=n[S]S=I n="ipairs"I=D[n]k=x[l[1]]d=k[d]P={d(k)}k={I(o(P))}n=k[1]I=8937629 C=k[3]Y=k[2]k=n end else I=14512958 r=nil end else if I<1995850 then if I<1995122 then n={Y}I=D["DxkI9h6zQcWo"]else r="game"j="ReplicatedStorage"J=D[r]r="GetService"r=J[r]r=r(J,j)J="Remotes"n=r[J]J="CommF_"I=n[J]J="TravelDressrosa"n="InvokeServer"n=I[n]n=n(I,J)I=D["CnVNDo7JXTBUbi"]n={}end else Ky[183]="MyLevel"Ky[182]=D[Ky[183]]Ky[183]=1199 Ky[181]=Ky[182]<=Ky[183]I=10230921 Ky[177]=Ky[181]end end end end else if I<2062968 then if I<2024039 then if I<2009156 then if I<2005103 then if I<2003796 then z="_G"I=8472125 g=D[z]z="Cake"H=g[z]b=not H e=b else I=x[l[1]]n=I()I=D["XVVaucSV4W6LL"]n={}end else if I<2007358 then Ky[291]="Fishman Captain"Ky[295]="LevelQuest"Ky[294]="Mon"D[Ky[294]]=Ky[291]Ky[305]=0 Ky[303]=0 Ky[294]=2 Ky[308]=-0.469463557 D[Ky[295]]=Ky[294]Ky[297]="NameMon"Ky[302]=-0.882952213 Ky[295]="DeepForestIsland3"Ky[296]="NameQuest"Ky[299]="CFrame"Ky[306]=1 D[Ky[296]]=Ky[295]Ky[307]=0 Ky[296]="Fishman Captain"Ky[301]=-8761.18652 Ky[304]=.469463557 Ky[309]=0 D[Ky[297]]=Ky[296]Ky[310]=-0.882952213 Ky[300]=330.872955 Ky[298]=D[Ky[299]]Ky[299]="new"Ky[297]=Ky[298][Ky[299]]Ky[299]=-10581.6563 Ky[298]=Ky[297](Ky[299],Ky[300],Ky[301],Ky[302],Ky[303],Ky[304],Ky[305],Ky[306],Ky[307],Ky[308],Ky[309],Ky[310])Ky[297]="CFrameQuest"Ky[300]="CFrame"I=7654952 D[Ky[297]]=Ky[298]Ky[301]=352.38140869141 Ky[299]=D[Ky[300]]Ky[300]="new"Ky[297]=Ky[299][Ky[300]]Ky[302]=-9002.1103515625 Ky[300]=-10994.701171875 Ky[299]=Ky[297](Ky[300],Ky[301],Ky[302])Ky[297]="CFrameMon"D[Ky[297]]=Ky[299]else F="CFrame"q=0 z=D[F]i="_G"F="new"n=z[F]I=15886542 a=D[i]F=0 i="FarmDistace"p=a[i]z=n(F,q,p)n="Pos"D[n]=z end end else if I<2011837 then if I<2010620 then d=5 P="Duration"j="Title"C="Image"k="rbxassetid://112260905957264"s="Notification Sike Hub"Y="Pls Enable Auto Collect Fruits"I=x[l[1]]n="Notify"S="Content"n=I[n]r={[j]=s,[S]=Y;[C]=k,[P]=d}n=n(I,r)I=2156935 else r="game"J=D[r]j="ReplicatedStorage"r="GetService"r=J[r]r=r(J,j)J="Remotes"n=r[J]J="CommF_"I=n[J]J="Buso"n="InvokeServer"n=I[n]n=n(I,J)I=8098277 end else I=false n={I}I=D["VX7ZWwts5IO7Z"]end end else if I<2042105 then if I<2038414 then if I<2026730 then I=9039242 z=nil g=nil H=nil b=nil else J=B(12187727,{})n="pcall"I=D[n]n=I(J)I=81156 end else I=D["bAvNGikKhsVw"]n={}end else if I<2052221 then if I<2049006 then I=P I=16149763 Y=k else j="Lighting"s="FantasySky"r=D[j]j="FindFirstChild"j=r[j]j=j(r,s)J=j I=j and 10256840 or 5432988 end else Y=k I=P I=2499908 end end end else if I<2097200 then if I<2084274 then if I<2082916 then if I<2071783 then g="game"p="ReplicatedStorage"I=15536179 H=D[g]g="GetService"g=H[g]g=g(H,p)H="Remotes"b=g[H]H="CommF_"g="Pirates"E=b[H]H="SetTeam2"b="InvokeServer"b=E[b]b=b(E,H,g)else I=x[l[1]]n=I()I=D["jECH9WCl1BSNoN"]n={}end else if I<2083478 then I=n and 2310708 or 3097742 else s="KenActive"j="GetAttribute"r=x[l[2]]j=r[j]j=j(r,s)r=false I=4442968 J=j==r n=J end end else if I<2086549 then if I<2085892 then I=n and 3365257 or 5032457 else S=j k="IsA"k=Y[k]P="LocalScript"k=k(Y,P)I=k and 4999642 or 10941837 C=k end else Y=nil I=6194363 C=nil k=nil end end else if I<2106544 then if I<2102802 then if I<2101972 then J=G[1]j="_G"n="SelectBoss"I=J D[n]=I I=D["CyLst5E6gyznI"]r=D[j]j="Settings"n=r[j]j=J r="SBoss"n[r]=j r="SaveSettings"n=D[r]r=n()J=nil n={}else r="game"j="ReplicatedStorage"J=D[r]r="GetService"r=J[r]r=r(J,j)J="Remotes"n=r[J]J="CommF_"I=n[J]r="Check"n="InvokeServer"J="Awakener"n=I[n]j="ReplicatedStorage"n=n(I,J,r)r="game"n="wait"I=D[n]J=1 n=I(J)J=D[r]r="GetService"r=J[r]r=r(J,j)J="Remotes"n=r[J]J="CommF_"I=n[J]r="Awaken"J="Awakener"n="InvokeServer"n=I[n]n=n(I,J,r)I=7375251 end else n="setclipboard"r="Sikeconfig"I=D[n]J=D[r]n=I(J)n={}I=D["Bku9knROLCnp"]end else if I<2128630 then if I<2118083 then I="FindFirstChild"I=J[I]n="Eye1"I=I(J,n)j=I I="FindFirstChild"I=J[I]n="Eye2"I=I(J,n)s=I I="FindFirstChild"I=J[I]n="IslandChunks"I=I(J,n)S=I n=S I=S and 10553078 or 16603051 else k="Tool"s=j C="IsA"C=S[C]C=C(S,k)I=C and 15009559 or 6772057 Y=C end else I=4074352 end end end end end end end end else if I<3100535 then if I<2553723 then if I<2358476 then if I<2264938 then if I<2220466 then if I<2187968 then if I<2162737 then if I<2155145 then if I<2142261 then Ky[321]="MyLevel"Ky[318]=I Ky[320]=D[Ky[321]]Ky[321]=1925 Ky[319]=Ky[320]>=Ky[321]I=Ky[319]and 13419075 or 5495720 Ky[315]=Ky[319]else n={}I=D["casctyRbYJXVff"]end else if I<2157428 then n="_G"I=D[n]r=J n="HopFruits"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="HopFruits"J=nil I[n]=r n="SaveSettings"I=D[n]n=I()I=D["w4f1rQNafYLn"]n={}else Ky[423]="MyLevel"Ky[420]=I Ky[422]=D[Ky[423]]Ky[423]=2400 Ky[421]=Ky[422]>=Ky[423]Ky[417]=Ky[421]I=Ky[421]and 8239289 or 11192109 end end else if I<2170424 then if I<2167777 then I=10784335 n=r else I=x[l[1]]n=I()n={}I=D["7cNiCBAwr7gQ0a"]end else n="pcall"I=D[n]J=W(9731573,{l[1];l[2],l[3]})n=I(J)I=12374639 end end else if I<2197507 then if I<2193270 then if I<2191186 then I=x[l[2]]n=I()I=6182207 else I=D["iTKp5NXZCFI9cn"]n={}end else if I<2195123 then I=n and 5163443 or 8816859 else j="1"r="DragonClaw"n="InvokeServer"J="BlackbeardReward"I=x[l[2]]n=I[n]n=n(I,J,r,j)J=n n=1 I=J==n I=I and 11404834 or 9144265 end end else if I<2210725 then if I<2198267 then n="_G"I=D[n]J=G[1]r=J n="AutoFarmNearest"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="NearMob"I[n]=r n="SaveSettings"J=nil I=D[n]n=I()n="StopTween"I=D[n]s="_G"j=D[s]s="AutoFarmNearest"r=j[s]n=I(r)n={}I=D["bNLjzAQa2TvLvq"]else I=Q()Y=s x[I]=C C=I k="pcall"I=D[k]Y=nil P=B(1514108,{C;l[1],r})k=I(P)I=5146819 C=c(C)end else e="Humanoid"d="FindFirstChild"d=S[d]P=I d=d(S,e)k=d I=d and 15017210 or 7956909 end end end else if I<2250518 then if I<2243185 then if I<2229974 then if I<2226485 then Y="GetChildren"J="pairs"I=D[J]s=x[l[1]]Y=s[Y]S={Y(s)}s={I(o(S))}J=s[1]j=s[3]r=s[2]I=2324598 else P=nil I=9435932 end else if I<2240477 then j="ReplicatedStorage"r="game"J=D[r]r="GetService"r=J[r]r=r(J,j)J="Remotes"n=r[J]J="AccessoryInteract"I=n[J]n="InvokeServer"n=I[n]J="d"n=n(I,J)I=2483466 else r="CheckMoon"J=D[r]j="Moon5Last"r=D[j]I=J==r I=I and 2358694 or 10031700 end end else if I<2250418 then if I<2244254 then I=nil n={I}I=D["5RyAuM4edcf14A"]else n="GetPlayerAimbot"I=D[n]n=I()J="HasPlayerAimbot"I="HasPlayerAimbot"D[I]=n I=D[J]I=I and 7627234 or 15671404 end else Ky[135]="MyLevel"Ky[134]=D[Ky[135]]Ky[135]=899 I=4240697 Ky[133]=Ky[134]<=Ky[135]Ky[129]=Ky[133]end end else if I<2256799 then if I<2253769 then if I<2252649 then n=x[l[1]]J="rz_FastAttack"I=n[J]I=I and 15460717 or 3219744 else r,S=j(J,r)I=r and 1049786 or 674843 end else r=nil I=1712857 j=nil end else if I<2261167 then if I<2259378 then I=E I=12988831 d=e else I=5860730 end else d="topQ"P=D[d]d="Text"k=P[d]P="find"P=k[P]P=P(k,J)I=8164569 Y=P end end end end else if I<2309718 then if I<2282693 then if I<2272898 then if I<2267816 then if I<2266025 then I=true n={I}I=D["WCWSIrNnyzzg93"]else I=Ky[174]I=Ky[171]and 13110172 or 14346302 end else if I<2268844 then P="Name"k=S[P]P="Core"s=r C=k==P Y=C I=C and 9868384 or 11033202 else C="_G"Y=D[C]C="MethodAim"S=Y[C]Y="Near Player"s=S==Y I=s and 10213099 or 13986166 end end else if I<2282292 then if I<2278700 then I=5043160 g=x[l[3]]H=not g E=H else I=E and 10171208 or 14325204 end else Ky[312]=I Ky[315]="MyLevel"Ky[314]=D[Ky[315]]Ky[315]=1900 Ky[313]=Ky[314]>=Ky[315]I=Ky[313]and 15211438 or 744391 Ky[309]=Ky[313]end end else if I<2305616 then if I<2286371 then if I<2282785 then cy="getmetatable"jy=D[cy]my="_G"Dy=Jy uy=D[my]sy=uy[Qy]cy=jy(sy)sy="getmetatable"jy=D[sy]my=x[Ny]uy=my[Qy]sy=jy(uy)ry=cy~=sy I=ry and 13661442 or 8173116 else j="game"r=D[j]j="Workspace"J=r[j]r="_WorldOrigin"n=J[r]J="Locations"I=n[J]J="Mirage Island"n="FindFirstChild"n=I[n]n=n(I,J)I=n and 4388875 or 11477201 end else if I<2301052 then s="Remotes"j=x[l[3]]r=j[s]j="CommF_"I=r[j]j="ProQuestProgress"s="GetTorch"r="InvokeServer"r=I[r]r=r(I,j,s)r="wait"j=1 I=D[r]r=I(j)I=5013596 else J="task"n=D[J]J="wait"I=n[J]J=.2 n=I(J)I=n and 12990541 or 8932098 end end else if I<2307071 then if I<2306553 then I=Ky[480]I=Ky[477]and 1780545 or 5090003 else I=b I=14216643 j=E end else I=5773251 end end end else if I<2340875 then if I<2323816 then if I<2315207 then if I<2311322 then n="UnEquipWeapon"I=D[n]J="Special Microchip"n=I(J)n="World2"I=D[n]I=I and 244987 or 12777794 else jy=sy I=uy I=15540734 end else if I<2317108 then n={}I=D["rffAI9qGWkoip"]else n="_G"I=D[n]n="SpawnCake"J=G[1]r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="SpawnCakePrince"r=J I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["Qv1u4fURXJ63"]J=nil end end else if I<2336465 then if I<2331751 then j,S=J(r,j)I=j and 13376222 or 13448646 else Ky[84]="Mini Tusk"Ky[85]="Conjured Cocoa"Ky[82]="Gunpowers"Ky[83]="Fish Tail"I=4270664 Ky[81]="Scrap Metal + Leather"Ky[86]="Dragon Scale"Ky[80]={Ky[81];Ky[82];Ky[83],Ky[84],Ky[85];Ky[86]}Ky[76]=Ky[80]end else s=S I=Y I=4396547 end end else if I<2356235 then if I<2351249 then if I<2345297 then I=Ky[282]I=Ky[279]and 10624995 or 1590772 else n="_G"J=G[1]r=J I=D[n]n="BuyLegendarySword"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="BuyLegenSword"r=J I[n]=r J=nil n="SaveSettings"I=D[n]n=I()I=D["NEWAgUluTISmQ"]n={}end else I=C and 10141976 or 7318633 end else if I<2357634 then if I<2356477 then j=G[3]n=x[l[1]]r=G[2]I=n[r]J=G[1]I=I and 2191101 or 2849204 else j=I k="v"C=D[k]k="Humanoid"Y=C[k]C="Health"S=Y[C]Y=0 s=S<=Y r=s I=s and 3076505 or 6303562 end else q="_G"F=D[q]q="SelectMaterial"z=F[q]F="Ectoplasm"g=z==F I=g and 12484730 or 10570402 end end end end end else if I<2463847 then if I<2414294 then if I<2384560 then if I<2368713 then if I<2363096 then if I<2359019 then J="Update"I=x[l[1]]j="5 / 7 ( Last Night )"J=I[J]r="Status Moon:"J=J(I,r,j)I=14424936 else I=D["lVjKLwFB18aA"]n={}end else if I<2365864 then d=nil P=nil I=11213526 else I=false Y="game"J=I n="pairs"I=D[n]S=D[Y]Y="Workspace"s=S[Y]Y="GetChildren"Y=s[Y]S={Y(s)}s={I(o(S))}n=s[1]j=s[3]r=s[2]I=15006472 s=n end end else if I<2371820 then if I<2371273 then X="_G"Ny=D[X]X="SelectMaterial"v=Ny[X]Ny="Dragon Scale"A=v==Ny I=A and 6198132 or 8810732 else S=C I=k I=2336614 end else Ky[207]="MyLevel"Ky[204]=I Ky[206]=D[Ky[207]]Ky[207]=1300 Ky[205]=Ky[206]>=Ky[207]I=Ky[205]and 15597956 or 1212345 Ky[201]=Ky[205]end end else if I<2398983 then if I<2397679 then if I<2394637 then Y="v"S=D[Y]Y="Humanoid"s=S[Y]S="Health"j=s[S]s=0 r=j<=s J=r I=r and 10437171 or 11659607 else I=Y j=S I=12090241 end else if I<2398909 then I=Ky[162]I=Ky[159]and 3623590 or 12987928 else Y="World1"S=D[Y]s=not S I=2597865 r=s end end else if I<2408866 then if I<2406717 then I=10219350 else I=10107003 end else Y=not S r=r+s n=r<=j n=Y and n Y=r>=j Y=S and Y n=Y or n Y=2224 I=n and Y n=863203 I=I or n end end end else if I<2447081 then if I<2434388 then if I<2426527 then if I<2421312 then Y=I b="CheckMobDungeon"E=D[b]b="HumanoidRootPart"e=E[b]b="Position"E="Position"d=e[E]E=x[l[1]]e=E[b]P=d-e d="Magnitude"k=P[d]P=600 C=k>P S=C I=C and 2336614 or 13375989 else n=x[l[1]]r="IsInitialized"J=G[1]I=n[r]I=I and 5847543 or 3785206 end else if I<2432881 then j="task"r=D[j]j="wait"J=r[j]j=.1 r=J(j)S="_G"r="AutoHaki"d="HasNearMob"J=D[r]r=J()r="EquipWeapon"J=D[r]s=D[S]S="SelectWeapon"j=s[S]r=J(j)J=x[l[3]]P=D[d]d="HumanoidRootPart"S=P[d]d="HasNearMob"P="CFrame"s=S[P]P="Pos"S=D[P]j=s*S r=J(j)P=D[d]d="HumanoidRootPart"S=P[d]P="Position"d="Position"s=S[P]P=x[l[1]]S=P[d]j=s-S s="Magnitude"r=j[s]j=50 J=r<=j I=J and 5448579 or 4808004 else j="Remotes"r=x[l[2]]J=r[j]j="1"r="CommF_"I=J[r]r="LegendarySwordDealer"J="InvokeServer"J=I[J]J=J(I,r,j)J="wait"I=D[J]r=.2 J=I(r)I=3008023 end end else if I<2442892 then if I<2439948 then Ky[63]="MyLevel"Ky[60]=I Ky[62]=D[Ky[63]]Ky[63]=375 Ky[61]=Ky[62]>=Ky[63]Ky[57]=Ky[61]I=Ky[61]and 9611659 or 12076522 else S=j P="Tool"k="IsA"k=Y[k]k=k(Y,P)C=k I=k and 11088740 or 12172476 end else n={}I=D["ar3pmJKkZmABRd"]end end else if I<2454424 then if I<2450141 then if I<2448469 then J="_G"n=D[J]J="Auto_Awakener"I=n[J]I=I and 2102456 or 7375251 else P="getDataFromId"k=x[l[3]]d="ItemId"Y=s I=k[P]P=C[d]k=I(P)I="unwrap"I=k[I]I=I(k)k=I P=k I=k and 8124854 or 869480 end else E="CFrame"g="_G"e=D[E]E="new"n=e[E]H=D[g]g="FarmDistace"b=H[g]E=-b H=0 b=0 I=10898059 e=n(E,b,H)n="Pos"D[n]=e end else if I<2455595 then if I<2455135 then I=nil n="MobDestroy"D[n]=I C="GetChildren"I=6049579 n=600 r="ipairs"J="DistanceMobDestroy"D[J]=n J=D[r]S=x[l[1]]C=S[C]Y={C(S)}S={J(o(Y))}s=S[3]r=S[1]j=S[2]else J="_G"n=D[J]J="AutoYama"I=n[J]I=I and 12339790 or 11338865 end else j="CFrameMon"I=x[l[1]]s="_G"r=D[j]J=I(r)J="UnEquipWeapon"I=D[J]j=D[s]s="SelectWeapon"r=j[s]J=I(r)I=6306949 end end end end else if I<2506899 then if I<2486416 then if I<2473055 then if I<2470782 then if I<2464870 then r=I s="CheckItemPlayer"S="Fist of Darkness"j=D[s]s=j(S)I=s and 11895528 or 9429624 J=s else X=x[r]Dy=X()I=11774674 end else if I<2471036 then I=k I=S and 4852350 or 11541097 else I=x[l[1]]n=I()n={}I=D["fY73XMX0xrcF"]end end else if I<2481391 then if I<2477803 then I=x[l[1]]S=-5274.6147460938 j="CFrame"r=D[j]j="new"J=r[j]s=408.23559570313 j=753.14288330078 r={J(j,s,S)}n=I(o(r))I=12007480 else I=x[r]n={I}I=D["7C0IJLNZd65g1"]end else I=8790248 end end else if I<2499450 then if I<2493162 then if I<2488052 then H="World3"b=D[H]I=b and 7702672 or 2555784 else Ky[165]="MyLevel"I=2398690 Ky[164]=D[Ky[165]]Ky[165]=1099 Ky[163]=Ky[164]<=Ky[165]Ky[159]=Ky[163]end else I=5860730 end else if I<2500365 then if I<2499808 then C="GetDungeon"k="GetChildren"I=nil J="FloorPresent"D[J]=I r="MaxFloor"j="pairs"J=nil D[r]=J r=D[j]I=5226206 Y=D[C]k=Y[k]C={k(Y)}Y={r(o(C))}S=Y[3]j=Y[1]s=Y[2]else I=C I=Y and 15728318 or 10389767 end else J="EquipWeapon"I=D[J]j="UseGun"r=D[j]J=I(r)I=7882555 end end end else if I<2536961 then if I<2517994 then if I<2509225 then if I<2508724 then s=nil I=10272290 S=nil else S="_G"s=D[S]I=14295873 S="AutoYama"j=s[S]r=not j J=r end else if I<2511408 then I=Ky[390]I=Ky[387]and 16312863 or 6558948 else I=14903521 end end else if I<2534384 then if I<2529530 then J=x[l[6]]n=J I=15978556 else a="Players"p="game"g=D[p]p="GetService"p=g[p]p=p(g,a)g="LocalPlayer"H=p[g]g="Team"b=H[g]H=nil E=b==H I=E and 2071392 or 15536179 end else I=D["hnzU5oiIYXoy2"]n={}end end else if I<2542959 then if I<2542855 then if I<2542404 then d="Gun"P=S==d I=P and 6147790 or 10609885 else j="CFrame"I=x[l[1]]r=D[j]s=5.6519818305969 j="new"J=r[j]S=734.85021972656 j=4875.330078125 r={J(j,s,S)}n=I(o(r))I=12007480 end else r="_G"J=D[r]r="ChonDao"n=J[r]J="Haunted Castle"I=n==J I=I and 14469627 or 3362496 end else if I<2550657 then if I<2543958 then e,b=P(d,e)I=e and 4665012 or 8699764 else r=x[l[1]]j="Data"J=r[j]r="Level"n=J[r]J="Value"I=n[J]n="MyLevel"J="World1"D[n]=I n=D[J]I=n and 10529322 or 1618896 end else I=D["sdydv3Gw0fGxC"]n={}end end end end end end else if I<2838763 then if I<2661789 then if I<2588945 then if I<2571359 then if I<2559032 then if I<2556975 then if I<2556041 then I=8810732 else U=I w="MyLevel"Iy=D[w]w=40 y=Iy>=w I=y and 426236 or 13028014 V=y end else if I<2557635 then I=2304781 else S="M1Combo"s=J[S]I=9836804 r=s end end else if I<2568846 then if I<2559303 then r=nil j=nil n={}J=c(J)I=D["0avcbw37oWzn"]else I=11338865 end else Ky[113]="RenderStepped"Ky[112]=x[v]I=Ky[111]Ky[117]="Modules"Ky[111]=Ky[112][Ky[113]]Ky[115]="Stepped"Ky[114]="Heartbeat"Ky[113]=x[v]Ky[112]=Ky[113][Ky[114]]Ky[114]=x[v]Ky[113]=Ky[114][Ky[115]]Ky[114]=Q()x[Ky[114]]=Ky[113]Ky[113]=x[Ky[98]]Ky[116]=x[Ny]Ky[115]=Ky[113](Ky[116],Ky[117])Ky[116]=I Ky[113]=Q()x[Ky[113]]=Ky[115]Ky[117]=x[Ky[113]]I=Ky[117]and 11123878 or 8028639 Ky[115]=Ky[117]end end else if I<2583965 then if I<2578352 then if I<2575619 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Middle Town"I=n==J I=I and 10571953 or 16521426 else I=D["iLhE2Y9MJfB3"]n={}end else if I<2583001 then I=Ky[366]I=Ky[363]and 15488241 or 4043931 else p="GetFrame2"z="firesignal"H=D[z]q=D[p]p="Activated"I=13277708 F=q[p]z=H(F)F=.3 z="wait"H=D[z]z=H(F)end end else if I<2587629 then if I<2587103 then J=h(2709244,{l[1]})n="pcall"I=D[n]n=I(J)I=7294592 else j="game"r=D[j]j="GetService"j=r[j]s="ReplicatedStorage"j=j(r,s)r="Modules"J=j[r]r="Net"n=J[r]r=false J="RF/DungeonNPCNetworkFunction"I=n[J]n="InvokeServer"J="TeleportToDungeonHub"n=I[n]n=n(I,J,r)I=D["wDVUBClrdII6yZ"]n={}end else I=7286830 end end end else if I<2613975 then if I<2600625 then if I<2596049 then if I<2589910 then r=2 j="2"n=1 J="ColorsDealer"I={[n]=J;[r]=j}s="ReplicatedStorage"J=I j="game"r=D[j]j="GetService"j=r[j]j=j(r,s)s="_G"r="Remotes"n=j[r]r="CommF_"j="unpack"I=n[r]r=D[j]n="InvokeServer"n=I[n]j={r(J)}n=n(I,o(j))j=D[s]s="BuyUnlockHakiHop"r=j[s]I=r and 6455714 or 12263333 n=r else I=15956021 r="pairs"C="GetChildren"J=D[r]S=x[l[2]]C=S[C]Y={C(S)}S={J(o(Y))}s=S[3]r=S[1]j=S[2]end else if I<2597329 then n={}I=D["6ngjfZnYwIgr"]else I=j I=12263333 n=r end end else if I<2613358 then if I<2609900 then I=10310210 else I=16566137 end else I=446972 S=nil Y=nil end end else if I<2616909 then if I<2616118 then if I<2615747 then I=7337307 d="ToolTip"P=S[d]d="JobTool"k=P==d Y=k else q="playernow"F=D[q]a="_G"p=D[a]a="MiniumDungeon"q=p[a]E=F>=q I=E and 12887217 or 11621923 end else I=8560529 end else if I<2655429 then if I<2625434 then J="_G"n=D[J]J="AutoFarm"I=n[J]I=I and 15592378 or 6979926 else Ky[5]=100 Ry=Q()Ky[8]=256 Ky[6]=Q()x[Ry]=Ky[1]x[Ky[6]]=Ky[5]Ky[7]=x[Ry]Ky[5]=Ky[7]%Ky[8]Ky[12]=":"Ky[11]=2 Ky[7]=Q()x[Ky[7]]=Ky[5]Ky[9]=x[Ry]Ky[10]=x[Ky[6]]Ky[8]=Ky[9]%Ky[10]Ky[9]=1 Ky[5]=Ky[8]+Ky[9]Ky[8]=Q()x[Ky[8]]=Ky[5]Ky[10]=x[Ry]Ky[15]="tostring"Ky[9]=Ky[10]%Ky[11]Ky[10]=0 Ky[18]=0 Ky[5]=Ky[9]==Ky[10]Ky[9]=Q()x[Ky[9]]=Ky[5]Ky[14]=D[Ky[15]]Ky[19]=10000 Ky[16]=x[Jy]Ky[10]=":(%d*):"Ky[17]={Ky[16](Ky[18],Ky[19])}Ky[15]=Ky[14](o(Ky[17]))Ky[14]=":"Ky[13]=Ky[15]..Ky[14]Ky[11]=Ky[12]..Ky[13]Ky[5]="gsub"Ky[5]=uy[Ky[5]]Ky[5]=Ky[5](uy,Ky[10],Ky[11])Ky[10]=Q()Ky[12]="pcall"x[Ky[10]]=Ky[5]Ky[13]=K(4888804,{Jy,Ry,oy;j,my,Ky[9];Ky[10],Ky[6];Ky[8];Ky[7],ry})Ky[11]=D[Ky[12]]Ky[12]={Ky[11](Ky[13])}Ky[5]={o(Ky[12])}Ky[11]=x[Ky[9]]I=Ky[11]and 15410998 or 3357959 end else J=x[l[1]]j="Saishi"r=J(j)I=not r I=I and 11825453 or 9305391 end end end end else if I<2765190 then if I<2711401 then if I<2698608 then if I<2679853 then if I<2670161 then r="Remotes"J=x[l[2]]S="_G"n=J[r]J="CommF_"I=n[J]r="Select"J="RaidsNpc"s=D[S]n="InvokeServer"S="SelectChip"j=s[S]n=I[n]n=n(I,J,r,j)I=13604715 else I=9962365 end else if I<2691303 then n="Disconnect"I=x[l[3]]n=I[n]n=n(I)I=12269558 else I=Ky[98]Ky[100]="game"Ky[98]=Ky[97]()Ky[97]=Q()Ky[99]=h(7397365,{})x[Ky[97]]=Ky[98]Ky[98]=Q()x[Ky[98]]=Ky[99]Ky[101]="TeleportService"Ky[99]=D[Ky[100]]Ky[100]="GetService"Ky[100]=Ky[99][Ky[100]]Ky[100]=Ky[100](Ky[99],Ky[101])Ky[99]=x[Ky[98]]Ky[103]="Remotes"Ky[102]=x[Ny]Ky[101]=Ky[99](Ky[102],Ky[103])Ky[99]=not Ky[101]I=Ky[99]and 6057533 or 6015144 end end else if I<2707227 then if I<2706355 then J="task"n=D[J]J="wait"I=n[J]J=1 n=I(J)I=n and 6890890 or 8033885 else r,S=j(J,r)I=r and 16585062 or 13341274 end else j="game"r=D[j]j="Workspace"J=r[j]r="_WorldOrigin"n=J[r]J="Locations"I=n[J]n="FindFirstChild"n=I[n]J="Kitsune Island"n=n(I,J)I=n and 15105371 or 2794535 end end else if I<2744048 then if I<2738169 then if I<2726579 then n="pcall"I=D[n]J=W(12606282,{})n=I(J)I=D["R1PGsjxWmKj5jR"]n={}else Ky[132]=1 Ky[120]="Mon"Ky[123]="NameMon"Ky[134]=-0.99026376 I=6121480 Ky[117]="Swan Pirate"D[Ky[120]]=Ky[117]Ky[131]=0 Ky[135]=0 Ky[121]="LevelQuest"Ky[125]="CFrame"Ky[133]=0 Ky[120]=1 Ky[127]=918.282898 D[Ky[121]]=Ky[120]Ky[130]=.99026376 Ky[129]=0 Ky[121]="Area2Quest"Ky[122]="NameQuest"Ky[136]=.139203906 D[Ky[122]]=Ky[121]Ky[122]="Swan Pirate"D[Ky[123]]=Ky[122]Ky[124]=D[Ky[125]]Ky[128]=.139203906 Ky[125]="new"Ky[123]=Ky[124][Ky[125]]Ky[126]=71.769989 Ky[125]=638.43811 Ky[124]=Ky[123](Ky[125],Ky[126],Ky[127],Ky[128],Ky[129],Ky[130],Ky[131],Ky[132],Ky[133],Ky[134],Ky[135],Ky[136])Ky[127]=137.61428833008 Ky[123]="CFrameQuest"Ky[128]=1322.1060791016 D[Ky[123]]=Ky[124]Ky[126]="CFrame"Ky[125]=D[Ky[126]]Ky[126]="new"Ky[123]=Ky[125][Ky[126]]Ky[126]=1068.6643066406 Ky[125]=Ky[123](Ky[126],Ky[127],Ky[128])Ky[123]="CFrameMon"D[Ky[123]]=Ky[125]end else if I<2741788 then r=x[l[1]]j="FindFirstChild"J=G[1]j=r[j]j=j(r,J)I=j and 16090483 or 7566829 n=j else I=4370570 end end else if I<2748433 then if I<2746749 then I=4370570 else Ky[195]="MyLevel"Ky[194]=D[Ky[195]]Ky[192]=I Ky[195]=1250 Ky[193]=Ky[194]>=Ky[195]I=Ky[193]and 11712368 or 5581328 Ky[189]=Ky[193]end else Ky[42]=I Ky[45]="MyLevel"Ky[44]=D[Ky[45]]Ky[45]=275 Ky[43]=Ky[44]>=Ky[45]Ky[39]=Ky[43]I=Ky[43]and 8064125 or 14561031 end end end else if I<2806899 then if I<2785996 then if I<2777385 then if I<2773590 then E="CharacterAdded"e=x[l[5]]d=e[E]e="Wait"e=d[e]e=e(d)I=8332775 n=e else I=x[l[2]]s="CFrame"S=17.965026855469 j=D[s]s="new"r=j[s]Y=451.04794311523 s=5253.1005859375 j={r(s,S,Y)}J=I(o(j))I=12526273 end else if I<2785930 then E=Y e=C b=I I=Y and 12819791 or 9359352 else s=1 r="game"J=D[r]r="GetService"r=J[r]j="ReplicatedStorage"r=r(J,j)j=1 J="Remotes"n=r[J]J="CommF_"r="Buy"I=n[J]J="Bones"n="InvokeServer"n=I[n]n=n(I,J,r,j,s)I=13251463 end end else if I<2789673 then if I<2786413 then n="_G"J=G[1]I=D[n]n="TpDao"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="TpIsland"r=J I[n]=r J=nil n="SaveSettings"I=D[n]n=I()n="StopTween"I=D[n]s="_G"j=D[s]s="TpDao"r=j[s]n=I(r)n={}I=D["r8b5K4OarOkH0t"]else s="World2"j=D[s]J=j r=I I=j and 14453260 or 9868684 end else J="Status Kitsune Island:"n="Update"r="❌ Not Spawn"I=x[l[1]]n=I[n]n=n(I,J,r)I=13241149 end end else if I<2826767 then if I<2818899 then if I<2812663 then j="ReplicatedStorage"r="game"J=D[r]r="GetService"r=J[r]r=r(J,j)J="Remotes"n=r[J]J="CommE"I=n[J]J="ActivateAbility"n="FireServer"n=I[n]n=n(I,J)I=4945873 else Ky[393]="MyLevel"Ky[392]=D[Ky[393]]Ky[393]=2275 Ky[390]=I Ky[391]=Ky[392]>=Ky[393]Ky[387]=Ky[391]I=Ky[391]and 12618862 or 2509441 end else a=Q()x[a]=z A="tostring"V=100 Dy=10000 i="math"X=0 n=D[i]i="random"I=n[i]i=1 n=I(i,V)i=Q()V=0 L=255 x[i]=n I=x[C]n=I(V,L)V=Q()x[V]=n y=2 I=x[C]U=1 M=x[i]L=1 n=I(L,M)L=Q()x[L]=n n=x[C]M=n(U,y)n=1 I=M==n M=Q()y=":"x[M]=I w=D[A]I="gsub"n=":(%d*):"v=x[C]Ny={v(X,Dy)}A=w(o(Ny))w=":"Iy=A..w I=H[I]U=y..Iy I=I(H,n,U)U=Q()x[U]=I y="pcall"n=D[y]Iy=B(10533599,{C;a;d;j;r,g;M;U;i;L,V;P})y={n(Iy)}I={o(y)}y=I I=x[M]I=I and 6975629 or 11574367 end else if I<2835713 then if I<2828425 then j="CFrame"S=8504.96875 I=x[l[1]]r=D[j]j="new"J=r[j]s=12.883934020996 j=-5247.7163085938 r={J(j,s,S)}n=I(o(r))I=12007480 else I="Destroy"I=d[I]I=I(d)I=204077 end else Ky[402]=I Ky[405]="MyLevel"Ky[404]=D[Ky[405]]Ky[405]=2325 Ky[403]=Ky[404]>=Ky[405]Ky[399]=Ky[403]I=Ky[403]and 4411875 or 3662689 end end end end end else if I<2978205 then if I<2905424 then if I<2882127 then if I<2862485 then if I<2845424 then if I<2839489 then H=I z="StorageKey"g=P[z]I=g and 9072512 or 15052491 b=g else J="InvokeServer"s="GetFruitsUnder1M"r="LoadFruit"I=x[l[2]]j=D[s]J=I[J]J=J(I,r,j)J="wait"r=1 I=D[J]J=I(r)I=8738446 end else if I<2859646 then n=j I=x[l[1]]I[r]=n I=6182207 else Ky[129]="MyLevel"Ky[128]=D[Ky[129]]Ky[129]=874 Ky[127]=Ky[128]<=Ky[129]Ky[123]=Ky[127]I=6925318 end end else if I<2874319 then if I<2869557 then I=false n={I}I=D["A6bsqEKTYZ7g"]else r=I s=x[l[1]]Y="Oroshi"S=s(Y)j=not S I=j and 6593699 or 16086143 J=j end else Ky[115]="LevelQuest"Ky[111]="Mercenary"Ky[114]="Mon"Ky[129]=0 Ky[122]=-0.22495985 Ky[121]=1836.18188 Ky[117]="NameMon"Ky[125]=0 D[Ky[114]]=Ky[111]Ky[120]=71.7699966 Ky[126]=1 Ky[114]=2 I=6121480 D[Ky[115]]=Ky[114]Ky[124]=-0.974368095 Ky[128]=.974368095 Ky[115]="Area1Quest"Ky[116]="NameQuest"Ky[123]=0 D[Ky[116]]=Ky[115]Ky[116]="Mercenary"Ky[130]=-0.22495985 D[Ky[117]]=Ky[116]Ky[119]="CFrame"Ky[118]=D[Ky[119]]Ky[119]="new"Ky[117]=Ky[118][Ky[119]]Ky[119]=-429.543518 Ky[127]=0 Ky[118]=Ky[117](Ky[119],Ky[120],Ky[121],Ky[122],Ky[123],Ky[124],Ky[125],Ky[126],Ky[127],Ky[128],Ky[129],Ky[130])Ky[117]="CFrameQuest"Ky[120]="CFrame"D[Ky[117]]=Ky[118]Ky[119]=D[Ky[120]]Ky[122]=1424.6193847656 Ky[121]=80.158866882324 Ky[120]="new"Ky[117]=Ky[119][Ky[120]]Ky[120]=-1004.3244018555 Ky[119]=Ky[117](Ky[120],Ky[121],Ky[122])Ky[117]="CFrameMon"D[Ky[117]]=Ky[119]end end else if I<2902386 then if I<2893898 then if I<2885835 then n={}I=D["OTwCPolz0HUpw"]else I=D["KF5JbSkxzznqJ"]n={}end else if I<2899639 then r=x[l[1]]j="Remotes"J=r[j]r="CommF_"n=J[r]j="Bet"J="InvokeServer"J=n[J]r="HornedMan"J=J(n,r,j)n=1 I=J~=n I=I and 16252540 or 16183418 else Ky[80]="World2"Ky[79]=D[Ky[80]]I=Ky[79]and 12682417 or 10770308 end end else if I<2902927 then if I<2902490 then I=n and 5717426 or 8748764 else I=Ky[8]Ky[5]=Ky[7]I=16414882 end else I=1963787 p="EnemyHumanoid"q=J[p]F=not q n=F end end end else if I<2941810 then if I<2927604 then if I<2921096 then if I<2915898 then Ry="what"I=9932975 my=jy[Ry]Ry="C"uy=my~=Ry cy=uy else n=x[l[1]]s="CurrentLocation"j="GetAttribute"j=n[j]j=j(n,s)s="Name"n=r[s]I=j==n I=I and 3788961 or 9051865 end else if I<2923752 then d="E"e="Eye4"P=S[d]I=5475858 d="FindFirstChild"d=P[d]d=d(P,e)C=d else r=false n="SetAttribute"J="UnbreakableAll"I=x[l[1]]n=I[n]n=n(I,J,r)I=9931397 end end else if I<2934384 then if I<2929988 then J=G[1]s="_G"n="_G"r=J I=D[n]n="AutoFarm"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="StartFarmNek"I[n]=r J=nil n="SaveSettings"I=D[n]n=I()n="StopTween"I=D[n]j=D[s]s="AutoFarm"r=j[s]n=I(r)n={}I=D["yFpmjTVIDK6F"]else I=k I=3430686 n=C end else n={}I=D["6UkiyTCCJ2rP"]end end else if I<2960159 then if I<2946964 then if I<2945396 then r=x[l[3]]s=x[l[2]]S="RE/RegisterAttack"j=r(s,S)n=j I=8011135 else n="CheckHasQuest"J="Stone"I=D[n]n=I(J)I=n and 425153 or 12648310 end else P="Tool"J=s C=I k="IsA"k=S[k]k=k(S,P)Y=k I=k and 2614022 or 7337307 end else if I<2971691 then if I<2970261 then I=10020539 Ky[417]="MyLevel"Ky[416]=D[Ky[417]]Ky[417]=2399 Ky[415]=Ky[416]<=Ky[417]Ky[411]=Ky[415]else J="Status Spy Leviathan:"n="Update"r="Go To Find Leviathan"I=x[l[2]]n=I[n]n=n(I,J,r)I=13418154 end else Ky[429]="Isle Outlaw"Ky[432]="Mon"Ky[434]="NameQuest"D[Ky[432]]=Ky[429]Ky[438]=61.135334014893 Ky[433]="LevelQuest"Ky[432]=1 D[Ky[433]]=Ky[432]Ky[435]="NameMon"Ky[433]="TikiQuest1"D[Ky[434]]=Ky[433]Ky[434]="Isle Outlaw"Ky[437]="CFrame"D[Ky[435]]=Ky[434]Ky[436]=D[Ky[437]]Ky[437]="new"Ky[435]=Ky[436][Ky[437]]Ky[440]=-264.46377563477 Ky[439]=-173.41360473633 Ky[437]=-16547.748046875 Ky[436]=Ky[435](Ky[437],Ky[438],Ky[439])Ky[435]="CFrameQuest"Ky[438]="CFrame"D[Ky[435]]=Ky[436]Ky[437]=D[Ky[438]]Ky[438]="new"Ky[439]=116.13899993896 Ky[435]=Ky[437][Ky[438]]I=7654952 Ky[438]=-16442.814453125 Ky[437]=Ky[435](Ky[438],Ky[439],Ky[440])Ky[435]="CFrameMon"D[Ky[435]]=Ky[437]end end end end else if I<3052652 then if I<3021384 then if I<3007505 then if I<2993413 then if I<2988452 then n={}I=D["l2TSJydzBRyhW"]else C="PropHitboxPlaceholder"Y="Blank Buddy"S={Y,C}C="CheckMobDungeon"I=x[l[2]]Y=D[C]s=I(S,Y)I=4888821 end else if I<2993918 then C="_G"Y=D[C]C="FarmMaterial"S=Y[C]I=10304071 s=not S r=s else r,S=j(J,r)I=r and 2267940 or 7744009 end end else if I<3021027 then if I<3011086 then j="Oroshi"J=x[l[1]]r=J(j)I=not r I=I and 3021251 or 2661765 else d="_G"Y="CFrame"S=D[Y]Y="new"n=S[Y]Y=0 P=D[d]d="FarmDistace"k=P[d]C=-k k=0 I=5394912 S=n(Y,C,k)n="Pos"D[n]=S end else j="Remotes"r=x[l[2]]J=r[j]r="CommF_"I=J[r]J="InvokeServer"J=I[J]j="2"r="LegendarySwordDealer"J=J(I,r,j)r=.2 J="wait"I=D[J]J=I(r)I=2661765 end end else if I<3041316 then if I<3025322 then if I<3022345 then Ky[381]="MyLevel"Ky[380]=D[Ky[381]]I=7217267 Ky[381]=2249 Ky[379]=Ky[380]<=Ky[381]Ky[375]=Ky[379]else Ky[97]=Ky[99]I=Ky[100]I=2695857 end else e="BasePart"P=I d="IsA"d=j[d]d=d(j,e)k=d I=d and 15869607 or 9231452 end else if I<3046768 then if I<3043454 then I=D["VCSIzTxWhVq2xf"]J=G[1]n={}r=G[2]j=G[3]s=G[4]s=nil j=nil r=nil J=nil else n="_G"J=G[1]I=D[n]r=J n="HopFarmChest"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="HopChest"J=nil I[n]=r n="SaveSettings"I=D[n]n=I()I=D["t4cbmCjA46ea"]n={}end else ry="time"Qy=M[ry]I=7336172 xy=Qy end end end else if I<3080941 then if I<3061557 then if I<3056773 then if I<3055398 then J=G[1]n="_G"I=D[n]r=J n="MethodAim"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="MethodAimbot"I[n]=r n="SaveSettings"J=nil I=D[n]n=I()n={}I=D["5J9qcJ5iyHVJ"]else Ky[21]="Prisoner"Ky[26]="NameQuest"Ky[24]="Mon"D[Ky[24]]=Ky[21]Ky[24]=1 Ky[25]="LevelQuest"Ky[27]="NameMon"Ky[31]=735.63702392578 Ky[29]="CFrame"D[Ky[25]]=Ky[24]Ky[25]="PrisonerQuest"D[Ky[26]]=Ky[25]Ky[26]="Prisoner"D[Ky[27]]=Ky[26]Ky[28]=D[Ky[29]]Ky[30]=19.836185455322 Ky[29]="new"Ky[32]=414.86303710938 Ky[27]=Ky[28][Ky[29]]Ky[29]=5202.3120117188 I=15652541 Ky[28]=Ky[27](Ky[29],Ky[30],Ky[31])Ky[27]="CFrameQuest"D[Ky[27]]=Ky[28]Ky[30]="CFrame"Ky[29]=D[Ky[30]]Ky[30]="new"Ky[27]=Ky[29][Ky[30]]Ky[31]=38.825580596924 Ky[30]=5355.5903320313 Ky[29]=Ky[27](Ky[30],Ky[31],Ky[32])Ky[27]="CFrameMon"D[Ky[27]]=Ky[29]end else if I<3057746 then I=7972681 else I=d and 3250084 or 10672602 end end else if I<3077673 then if I<3073508 then k=not C s=s+Y j=s<=S j=k and j k=s>=S k=C and k j=k or j k=6070861 I=j and k j=650421 I=I or j else J=r I=j I=13846452 end else Y="Name"I=S[Y]n={I}I=D["f8MF9NUe5HpsOm"]end end else if I<3094639 then if I<3091713 then if I<3088213 then I=8560529 else I=6121480 Ky[199]=32911.6016 Ky[193]="LevelQuest"Ky[192]="Mon"Ky[189]="Ship Deckhand"Ky[197]="CFrame"D[Ky[192]]=Ky[189]Ky[192]=1 D[Ky[193]]=Ky[192]Ky[195]="NameMon"Ky[193]="ShipQuest1"Ky[194]="NameQuest"D[Ky[194]]=Ky[193]Ky[194]="Ship Deckhand"D[Ky[195]]=Ky[194]Ky[196]=D[Ky[197]]Ky[197]="new"Ky[200]=33059.24609375 Ky[198]=125.092171 Ky[195]=Ky[196][Ky[197]]Ky[197]=1037.80127 Ky[196]=Ky[195](Ky[197],Ky[198],Ky[199])Ky[195]="CFrameQuest"D[Ky[195]]=Ky[196]Ky[198]="CFrame"Ky[197]=D[Ky[198]]Ky[198]="new"Ky[195]=Ky[197][Ky[198]]Ky[199]=150.79205322266 Ky[198]=1212.0111083984 Ky[197]=Ky[195](Ky[198],Ky[199],Ky[200])Ky[195]="CFrameMon"D[Ky[195]]=Ky[197]end else I=1654709 g="Humanoid"H=S[g]g="Health"b=H[g]H=0 E=b>H d=E end else if I<3097737 then if I<3095966 then J=r I=j I=8289428 else z="Position"P=I H="Position"b=S[H]g=x[l[3]]H=g[z]E=b-H b="Magnitude"e=E[b]E=20 d=e<=E k=d I=d and 1179899 or 11171613 end else I=717879 end end end end end end end else if I<3666018 then if I<3415083 then if I<3251799 then if I<3174674 then if I<3133951 then if I<3121325 then if I<3119475 then if I<3119423 then J=x[l[1]]j="Shizu"r=J(j)I=not r I=I and 2434216 or 3008023 else k=d I=e I=13573691 end else if I<3120931 then I=13614454 else I=x[l[1]]n="FindFirstChild"n=I[n]n=n(I,J)I=n and 3626910 or 1233740 end end else if I<3128639 then if I<3123506 then P="_G"k=D[P]P="Auto_Saber"I=8362354 C=k[P]Y=not C s=Y else Ky[477]="MyLevel"Ky[476]=D[Ky[477]]I=4974523 Ky[477]=2674 Ky[475]=Ky[476]<=Ky[477]Ky[471]=Ky[475]end else Ky[435]="MyLevel"Ky[434]=D[Ky[435]]I=5972586 Ky[435]=2474 Ky[433]=Ky[434]<=Ky[435]Ky[429]=Ky[433]end end else if I<3162431 then if I<3156199 then if I<3146555 then J=x[l[2]]r="DungeonShared"n=J[r]J="ReturnToHub"I=n[J]n="FireServer"n=I[n]n=n(I)r=x[l[2]]j="Modules"J=r[j]r="Net"n=J[r]J="RF/DungeonNPCNetworkFunction"r=false I=n[J]J="TeleportToDungeonHub"n="InvokeServer"n=I[n]n=n(I,J,r)I=4758772 else j=j+S r=j<=s C=not Y r=C and r C=j>=s C=Y and C r=C or r C=9918123 I=r and C r=11315 I=I or r end else if I<3159883 then p="Parent"q=H[p]p=x[l[1]]F=q==p n=F I=F and 9533298 or 7660808 else I=Ky[210]I=Ky[207]and 8273869 or 15368449 end end else if I<3172165 then if I<3164218 then r=j I=s I=8599872 else r="✅ Spawn"J="Status Prehistoric Island:"n="Update"I=x[l[1]]n=I[n]n=n(I,J,r)I=13983813 end else Ky[156]=I Ky[159]="MyLevel"Ky[158]=D[Ky[159]]Ky[159]=1000 Ky[157]=Ky[158]>=Ky[159]I=Ky[157]and 6857963 or 7797998 Ky[153]=Ky[157]end end end else if I<3216809 then if I<3197822 then if I<3182159 then if I<3178134 then Ky[79]=nil Ky[73]=nil I=13559477 Ky[77]=nil else r="math"I=nil n="HasNearMob"D[n]=I J=D[r]r="huge"n=J[r]J="DistanceFarmNear"C="GetChildren"D[J]=n r="pairs"J=D[r]I=12724604 S=x[l[2]]C=S[C]Y={C(S)}S={J(o(Y))}j=S[2]r=S[1]s=S[3]end else if I<3190170 then j="Cup"r="CheckItemPlayer"I=D[r]r=I(j)I=r and 14854234 or 15913678 else I=D["0EMO7bsDivpz"]n={Y}end end else if I<3214356 then if I<3203270 then j=I S="request"s=D[S]r=s I=s and 696156 or 9834092 else J="task"n=D[J]J="wait"I=n[J]J=1 n=I(J)I=n and 14072126 or 2536156 end else Ky[435]="MyLevel"Ky[434]=D[Ky[435]]Ky[432]=I Ky[435]=2450 Ky[433]=Ky[434]>=Ky[435]Ky[429]=Ky[433]I=Ky[433]and 3130320 or 5972586 end end else if I<3236528 then if I<3234027 then if I<3226138 then S=true a="LeftLowerArm"H="EnemyRootPart"r="attackMobs"J=100 Y="Equipped"E="M1Combo"p="RightUpperArm"q="RightLowerArm"V="RightHand"L="LeftHand"C=nil d="ComboDebounce"e=0 g=nil k="Debounce"P=0 i="LeftUpperArm"n="Distance"b=0 z="HitboxLimbs"s="attackPlayers"F={q,p;a;i;V;L}j=true I={[n]=J;[r]=j;[s]=S,[Y]=C,[k]=P,[d]=e;[E]=b;[H]=g;[z]=F}J=Q()x[J]=I r=x[l[2]]n=r I=r and 2945179 or 8011135 else r="_G"J=D[r]r="ChonDao"n=J[r]J="Cocoa Island"I=n==J I=I and 521441 or 8063554 end else I=161961 end else if I<3250085 then if I<3248505 then Y="CountChest"k="_G"S=D[Y]I=13487715 C=D[k]k="ValueChest"Y=C[k]s=S>=Y r=s else d="HumanoidRootPart"I=P[d]b="GetPivot"d=I b=P[b]b=b(P)H="Position"E=b[H]H="Position"b=s[H]H=4 e=E-b E="Magnitude"I=e[E]e=I b=e>H I=b and 1699687 or 11104721 E=b end else d=E I=b I=10547269 end end end end else if I<3351508 then if I<3302189 then if I<3281754 then if I<3262291 then if I<3254099 then s="Position"j=x[l[4]]r=j[s]s="Position"j=J[s]n=r-j S="string"r="Magnitude"I=n[r]k="Name"r=I n="Text"I=x[l[6]]s=D[S]S="format"j=s[S]S="%s\n%.1f m"C=x[l[5]]Y=C[k]s=j(S,Y,r)I[n]=s r=nil I=656003 else I=8048143 end else if I<3267611 then I=Y and 4946891 or 6317599 else n={S,s}I=D["6ZwyQCx8gXf8"]end end else if I<3299368 then if I<3295962 then q="Health"F=E[q]q=0 I=4809202 z=F>q H=z else Ky[36]=I Ky[39]="MyLevel"Ky[38]=D[Ky[39]]Ky[39]=250 Ky[37]=Ky[38]>=Ky[39]I=Ky[37]and 16103701 or 13886683 Ky[33]=Ky[37]end else s=4.7514905929565 j="CFrame"I=x[l[1]]r=D[j]S=3803.5456542969 j="new"J=r[j]j=-1181.3093261719 r={J(j,s,S)}n=I(o(r))I=12007480 end end else if I<3338022 then if I<3326740 then if I<3317883 then I=D["fsTDnF3z5fJrpV"]n={}else I=false n={I}I=D["tcHy89mlWVo0W"]end else if I<3332101 then I=Ky[354]I=Ky[351]and 1719257 or 4976942 else j="_G"r=D[j]j="FarmRaid"J=r[j]I=J and 2789093 or 2902476 n=J end end else if I<3351178 then if I<3347562 then J=x[l[1]]j="Cake Prince"r="FindFirstChild"r=J[r]r=r(J,j)I=r and 5765560 or 11171490 n=r else J=R(12149956,{l[1];l[2]})n="pcall"I=D[n]n=I(J)I=D["9zlp3AWtu5NatB"]n={}end else I=Ky[468]I=Ky[465]and 6825409 or 1328369 end end end else if I<3382210 then if I<3366283 then if I<3363226 then if I<3358046 then Ky[14]=x[j]Ky[12]=Ky[14]Ky[13]=I I=Ky[14]and 15583458 or 8867158 else r="_G"J=D[r]r="ChonDao"n=J[r]J="Ice Cream Island"I=n==J I=I and 317006 or 6265473 end else if I<3364845 then e="HumanoidRootPart"P=C I="FindFirstChild"I=d[I]I=I(d,e)e=I I=e and 8110900 or 2279769 E=e else n=x[l[1]]I=not n I=I and 12996509 or 3903016 end end else if I<3375461 then if I<3373449 then Ky[222]=I Ky[225]="MyLevel"Ky[224]=D[Ky[225]]Ky[225]=1375 Ky[223]=Ky[224]>=Ky[225]Ky[219]=Ky[223]I=Ky[223]and 14130767 or 6604166 else I=S and 1806901 or 9504002 end else J=Q()x[J]=G[1]j="_G"r=D[j]j="EspPlayer"n=r[j]I=not n I=I and 7929020 or 14725914 end end else if I<3398045 then if I<3395523 then if I<3390591 then I=7166112 k=x[l[2]]n=k else I=5651006 s="_G"j=D[s]s="QuestAccept"r=j[s]J=not r n=J end else P=I e="Humanoid"d="FindFirstChild"d=Y[d]d=d(Y,e)I=d and 13217496 or 15406325 k=d end else if I<3411222 then if I<3403218 then I=5025969 else I=D["ARW0M6TYcc0UX"]n={S}end else Ky[30]={}Ky[33]="pairs"Ky[32]=D[Ky[33]]Ky[36]=x[E]I=5175456 Ky[38]="GetChildren"Ky[38]=Ky[36][Ky[38]]Ky[37]={Ky[38](Ky[36])}Ky[36]={Ky[32](o(Ky[37]))}Ky[35]=Ky[36][3]Ky[34]=Ky[36][2]Ky[33]=Ky[36][1]end end end end end else if I<3558982 then if I<3482108 then if I<3458267 then if I<3430721 then if I<3429728 then if I<3424169 then Ky[51]="MyLevel"Ky[50]=D[Ky[51]]Ky[51]=324 Ky[49]=Ky[50]<=Ky[51]I=6000142 Ky[45]=Ky[49]else n=r I=j I=5074220 end else if I<3430511 then Ky[111]=x[Ky[98]]Ky[113]="EnemySpawns"Ky[112]=Ky[111](Ky[106],Ky[113])Ky[108]=Ky[112]I=4822982 else I=Y I=n and 13730725 or 3793145 end end else if I<3454672 then if I<3434094 then I=D["lIYKkTspnsrMA0"]n={}else S=nil Y=nil I=979353 end else r={}I=x[l[4]]s="v"j=D[s]J=I(r,j)I=4427185 end end else if I<3469637 then if I<3464701 then if I<3459800 then Ky[54]="Mon"Ky[51]="Military Spy"Ky[60]=18.754501342773 Ky[56]="NameQuest"D[Ky[54]]=Ky[51]Ky[55]="LevelQuest"Ky[54]=2 D[Ky[55]]=Ky[54]Ky[57]="NameMon"Ky[62]=8803.7158203125 Ky[61]=8480.642578125 Ky[59]="CFrame"Ky[55]="MagmaQuest"I=15652541 D[Ky[56]]=Ky[55]Ky[56]="Military Spy"D[Ky[57]]=Ky[56]Ky[58]=D[Ky[59]]Ky[59]="new"Ky[57]=Ky[58][Ky[59]]Ky[59]=-5314.8203125 Ky[58]=Ky[57](Ky[59],Ky[60],Ky[61])Ky[60]="CFrame"Ky[57]="CFrameQuest"Ky[61]=99.086082458496 D[Ky[57]]=Ky[58]Ky[59]=D[Ky[60]]Ky[60]="new"Ky[57]=Ky[59][Ky[60]]Ky[60]=-5870.458984375 Ky[59]=Ky[57](Ky[60],Ky[61],Ky[62])Ky[57]="CFrameMon"D[Ky[57]]=Ky[59]else J=n I=0 r=I I=J and 2117664 or 4537691 end else if I<3464737 then r="readfile"n="queue_on_teleport"I=D[n]J=D[r]j=x[l[1]]r={J(j)}n=I(o(r))n={}I=D["qRjAc5Z6XquzS"]else j="type"r=D[j]Y="_G"S=D[Y]Y="SelectBuff"s=S[Y]j=r(s)r="table"J=j~=r I=J and 14527111 or 745447 n=J end end else if I<3478264 then if I<3472746 then I=D["awQ4o3tt4b8I"]n={}else I=Ky[216]I=Ky[213]and 14548893 or 3372705 end else P=C d=I I=C and 6619979 or 9566715 end end end else if I<3528247 then if I<3507930 then if I<3493728 then if I<3490778 then I=11391696 Ny=2 v=y[Ny]Ny=x[U]A=v==Ny Iy=A else Ky[13]="math"Ky[10]=I Ky[12]=D[Ky[13]]Ky[11]=Ky[12]~=V I=Ky[11]and 12196777 or 10382526 Ky[9]=Ky[11]end else if I<3496773 then r=s I=S I=696156 else I=5025969 end end else if I<3525102 then if I<3517016 then S=149.315704 s="CFrame"Y=-12404.9053 I=x[l[4]]j=D[s]s="new"r=j[s]s=-2151.82153 j={r(s,S,Y)}J=I(o(j))r=.2 J="wait"I=D[J]J=I(r)I=1877860 else n={}I=D["JvjTuTPNIjvSJZ"]end else xy="MyLevel"ny=D[xy]xy=89 Zy=ny<=xy ly=Zy I=6653823 end end else if I<3540796 then if I<3538290 then if I<3536300 then I=15266080 else J="_G"n=D[J]J="FarmMaterial"I=n[J]I=I and 8802078 or 10650627 end else S="v"I=x[l[1]]s=D[S]S="HumanoidRootPart"j=s[S]s="CFrame"r=j[s]J=I(r)I=8676700 end else if I<3555198 then if I<3541306 then n={Y}I=D["ksmMVlbRr4xs"]else I=ty I=13935729 ly=oy end else I=9510423 end end end end else if I<3608638 then if I<3596758 then if I<3580458 then if I<3566698 then if I<3565885 then k="GetDistanceMob"I=4310801 C=D[k]k="DistanceFarmNear"D[k]=C k=S P="HasNearMob"D[P]=k else k=0 I=x[l[1]]r=j P=255 C=I(k,P)J[r]=C r=nil I=6289990 end else if I<3570057 then I=14723885 C=nil k=nil Y=nil else r="GetMobAlive"I=D[r]s="Kilo Admiral"j={s}r=I(j)j="v"I="v"D[I]=r I=D[j]I=I and 9729470 or 8838036 end end else if I<3588417 then if I<3583527 then j="CFrame"I=x[l[1]]s=8.4599885940552 r=D[j]j="new"J=r[j]S=2863.8195800781 j=4816.8618164063 r={J(j,s,S)}n=I(o(r))I=12007480 else I=.05 C=I I=x[l[4]]n=I(C)I=n and 16393347 or 12853415 end else g="CurrentLocation"H="GetAttribute"b=x[l[9]]e=I H=b[H]H=H(b,g)b="Submerged Island"E=H~=b j=E I=E and 7258686 or 9316742 end end else if I<3597974 then if I<3597216 then if I<3596860 then H="_G"E="task"e=D[E]E="wait"j=e[E]E=1.1 e=j(E)b=D[H]H="StopTween"e=I E=b[H]j=E I=E and 6166213 or 13565877 else b="GetFrame1"H="2"E=D[b]z="GetFrame2"b="FindFirstChild"b=E[b]b=b(E,H)H=I E="GetFrame2"D[E]=b g=D[z]I=g and 4054401 or 12606748 E=g end else J=G[1]n="GetPivot"j=G[3]r=G[2]n=r[n]s="Position"n=n(r)I=n[s]s=I n=j I={}S=I I=j and 1140577 or 15254439 end else if I<3604539 then if I<3598405 then r=nil I=D["0bKpLeqCdcyk"]n={}J=nil else I=S I=381169 j=s end else Ky[318]=389.971039 Ky[327]=0 Ky[326]=-0.996196866 Ky[315]="NameMon"Ky[309]="Jungle Pirate"Ky[324]=1 Ky[312]="Mon"Ky[321]=0 Ky[314]="NameQuest"D[Ky[312]]=Ky[309]Ky[317]="CFrame"Ky[312]=1 Ky[325]=0 Ky[313]="LevelQuest"Ky[328]=-0.0871315002 D[Ky[313]]=Ky[312]Ky[313]="DeepForestIsland2"D[Ky[314]]=Ky[313]Ky[314]="Jungle Pirate"I=7654952 D[Ky[315]]=Ky[314]Ky[316]=D[Ky[317]]Ky[319]=-9902.01953 Ky[322]=.996196866 Ky[320]=-0.0871315002 Ky[317]="new"Ky[315]=Ky[316][Ky[317]]Ky[317]=-12680.3818 Ky[323]=0 Ky[316]=Ky[315](Ky[317],Ky[318],Ky[319],Ky[320],Ky[321],Ky[322],Ky[323],Ky[324],Ky[325],Ky[326],Ky[327],Ky[328])Ky[320]=-10485.836914063 Ky[319]=331.73828125 Ky[315]="CFrameQuest"D[Ky[315]]=Ky[316]Ky[318]="CFrame"Ky[317]=D[Ky[318]]Ky[318]="new"Ky[315]=Ky[317][Ky[318]]Ky[318]=-12256.16015625 Ky[317]=Ky[315](Ky[318],Ky[319],Ky[320])Ky[315]="CFrameMon"D[Ky[315]]=Ky[317]end end end else if I<3634373 then if I<3624339 then if I<3615092 then if I<3612742 then E="v"S=I e=D[E]E="HumanoidRootPart"d=e[E]e="Position"E="Position"P=d[e]e=x[l[2]]d=e[E]k=P-d P="Magnitude"C=k[P]k=400 Y=C>k I=Y and 8599065 or 7248677 s=Y else I=x[l[1]]J="Update"r="Status Moon:"j="3 / 7 ( Next Night Full Moon)"J=I[J]J=J(I,r,j)I=14424936 end else if I<3621289 then I=Ky[78]I=Ky[75]and 15687924 or 1200144 else Ky[162]="Mon"Ky[165]="NameMon"Ky[163]="LevelQuest"Ky[167]="CFrame"Ky[159]="Winter Warrior"Ky[169]=-5372.25928 Ky[168]=400.119904 D[Ky[162]]=Ky[159]Ky[162]=2 D[Ky[163]]=Ky[162]Ky[174]=1 Ky[175]=0 Ky[163]="SnowMountainQuest"Ky[164]="NameQuest"D[Ky[164]]=Ky[163]Ky[178]=-0.374604106 Ky[164]="Winter Warrior"Ky[173]=0 Ky[171]=0 D[Ky[165]]=Ky[164]Ky[166]=D[Ky[167]]Ky[172]=.92718488 Ky[177]=0 Ky[167]="new"Ky[176]=-0.92718488 Ky[165]=Ky[166][Ky[167]]Ky[170]=-0.374604106 Ky[167]=609.858826 Ky[166]=Ky[165](Ky[167],Ky[168],Ky[169],Ky[170],Ky[171],Ky[172],Ky[173],Ky[174],Ky[175],Ky[176],Ky[177],Ky[178])Ky[165]="CFrameQuest"I=6121480 Ky[168]="CFrame"Ky[169]=475.63980102539 D[Ky[165]]=Ky[166]Ky[170]=-5199.4165039063 Ky[167]=D[Ky[168]]Ky[168]="new"Ky[165]=Ky[167][Ky[168]]Ky[168]=1142.7451171875 Ky[167]=Ky[165](Ky[168],Ky[169],Ky[170])Ky[165]="CFrameMon"D[Ky[165]]=Ky[167]end end else if I<3632467 then if I<3631533 then I=x[l[1]]n="FindFirstChild"n=I[n]j=.1 n=n(I,J)I="Tool"r="wait"s="Tool"D[I]=n I=D[r]r=I(j)I=x[l[2]]r="EquipTool"j=D[s]r=I[r]r=r(I,j)I=1233740 else Ry="RandomStrings"cy=x[Jy]uy=1 my=16777216 Ky[2]=16777216 Ky[1]=1 I=D["5XsQzJOSMg6i0n"]sy=cy(uy,my)my=D[Ry]Ry="randomString"uy=my[Ry]my=uy()uy=x[Jy]Ry=uy(Ky[1],Ky[2])cy=my^Ry jy=sy-cy my="RandomStrings"uy=D[my]my="randomString"sy=uy[my]uy=sy()cy=uy/jy n={cy}end else C=I P="topQ"k=D[P]Y=k I=k and 2261575 or 8164569 end end else if I<3651630 then if I<3649067 then if I<3641410 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Cursed Ship"I=n==J I=I and 5860949 or 8796272 else J=x[l[1]]j="RaceTransformed"r="FindFirstChild"r=J[r]r=r(J,j)J="Value"n=r[J]J=false I=n==J I=I and 8290679 or 5620690 end else I=7483699 end else if I<3660518 then if I<3654155 then Ky[480]=I Ky[483]="MyLevel"Ky[482]=D[Ky[483]]Ky[483]=2675 Ky[481]=Ky[482]>=Ky[483]I=Ky[481]and 9805700 or 2305974 Ky[477]=Ky[481]else I=13706641 end else I=Ky[402]I=Ky[399]and 5618463 or 7018459 end end end end end end else if I<3982239 then if I<3835476 then if I<3740283 then if I<3694958 then if I<3687708 then if I<3671706 then if I<3669856 then I=13993395 else I=7318633 end else if I<3687256 then s="UseGun"J=x[l[1]]j=D[s]r="FindFirstChild"r=J[r]r=r(J,j)I=not r I=I and 2500525 or 7882555 else I=13507162 s="CFrame"j=D[s]s="new"n=j[s]Y=0 S=400 s=0 j=n(s,S,Y)n="Pos"D[n]=j end end else if I<3693571 then if I<3691172 then I=D["D3x70pJMVyez1"]n={}else n=x[l[1]]j=16777216 S=1 s="RandomStrings"r=1 J=n(r,j)j=D[s]s="randomString"r=j[s]j=r()Y=16777216 r=x[l[1]]s=r(S,Y)n=j^s I=J-n j="RandomStrings"r=D[j]J=I j="randomString"n=r[j]r=n()I=r/J n={I}I=D["DG2pG8mkjEg7E"]end else Y="task"S=D[Y]Y="wait"I=S[Y]C="v"Y=.2 S=I(Y)P="_G"S="KillMobAlive"I=D[S]Y=D[C]k=D[P]d="v"P="Auto_Rainbow_Haki"C=k[P]S=I(Y,C)P=D[d]d="Humanoid"k=P[d]P="Health"C=k[P]k=0 Y=C<=k S=Y I=Y and 883455 or 10496448 end end else if I<3719701 then if I<3707143 then if I<3700804 then s="tostring"n=D[s]s=n(r)n="FireServer"I=s==n I=I and 149517 or 6781448 else I=b and 11584419 or 8780611 end else if I<3713300 then I=P and 5444694 or 1171406 else I="Melee"Y=I I=9195647 end end else if I<3732245 then if I<3729648 then r="task"Y="v"J=D[r]j="v"S="_G"r="wait"I=J[r]r=.2 J=I(r)J="KillMobAlive"I=D[J]r=D[j]s=D[S]S="FarmRengoku"j=s[S]J=I(r,j)S=D[Y]Y="Humanoid"s=S[Y]S="Health"j=s[S]s=0 r=j<=s I=r and 8289428 or 10551451 J=r else n="sethiddenproperty"I=D[n]J=x[l[1]]r="SimulationRadius"S="math"s=D[S]S="huge"j=s[S]n=I(J,r,j)n={}I=D["rlFcKHow3KixH3"]end else P="EnemyNotifier"k="HumanoidRootPart"C=S[k]k="FindFirstChild"k=C[k]k=k(C,P)I=k and 1745850 or 8767073 Y=k end end end else if I<3786482 then if I<3774241 then if I<3766178 then if I<3762234 then j="game"s="ReplicatedStorage"r=D[j]j="GetService"j=r[j]j=j(r,s)r="Remotes"J=j[r]r="CommF_"I=J[r]r="TravelMain"J="InvokeServer"J=I[J]J=J(I,r)r=.2 J="wait"I=D[J]J=I(r)r=false J="_G"I=D[J]J="Auto_Saber"I[J]=r I=7438729 else I=x[l[1]]n="Destroy"n=I[n]n=n(I)I=x[l[3]]I=I and 2682795 or 12269558 end else if I<3772502 then Ky[37]=735.63702392578 Ky[27]="Dangerous Prisoner"Ky[30]="Mon"D[Ky[30]]=Ky[27]Ky[33]="NameMon"Ky[35]="CFrame"Ky[32]="NameQuest"Ky[31]="LevelQuest"Ky[38]=846.20446777344 Ky[30]=2 D[Ky[31]]=Ky[30]Ky[31]="PrisonerQuest"D[Ky[32]]=Ky[31]Ky[32]="Dangerous Prisoner"D[Ky[33]]=Ky[32]Ky[34]=D[Ky[35]]Ky[35]="new"Ky[33]=Ky[34][Ky[35]]Ky[36]=19.836185455322 Ky[35]=5202.3120117188 Ky[34]=Ky[33](Ky[35],Ky[36],Ky[37])Ky[33]="CFrameQuest"Ky[36]="CFrame"D[Ky[33]]=Ky[34]Ky[37]=92.070159912109 Ky[35]=D[Ky[36]]Ky[36]="new"Ky[33]=Ky[35][Ky[36]]Ky[36]=5329.2456054688 Ky[35]=Ky[33](Ky[36],Ky[37],Ky[38])Ky[33]="CFrameMon"I=15652541 D[Ky[33]]=Ky[35]else Y="RE/RegisterHit"I=7101194 j=x[l[3]]S=x[l[2]]s=j(S,Y)n=s end end else if I<3783721 then if I<3778376 then ry=nil I=5446939 ny=nil else V="_G"i=D[V]V="SelectMaterial"a=i[V]i="Mystic Droplet"p=a==i I=p and 9417572 or 307847 end else I=0 n={I}I=D["f1XNLcoBEaXgT"]end end else if I<3811047 then if I<3804715 then if I<3791014 then n="CheckMobRaidFruit"I=D[n]n=I()I="v"j="v"D[I]=n I=D[j]I=I and 12440822 or 10474264 else S=nil s=nil I=7960559 end else P="StorageKey"I=k[P]n={I}I=D["50EbHfx3omVyQ"]end else if I<3834397 then if I<3828993 then e="BillboardGui"P=k I="IsA"I=d[I]I=I(d,e)I=I and 2834288 or 204077 else I=S and 11551665 or 9757354 end else j,Y=s(r,j)I=j and 2085910 or 16682855 end end end end else if I<3922904 then if I<3885590 then if I<3855537 then if I<3839983 then if I<3836718 then Y="createFruitESP"I=D[Y]Y=I(S)I=14517763 else j="isfolder"n=D[j]s=x[l[1]]j=n(s)I=not j I=I and 4077918 or 15979282 end else if I<3841186 then p="Mon"z="Pirate"a="LevelQuest"Iy=3920.1677246094 I=15652541 D[p]=z p=1 i="NameQuest"D[a]=p M="CFrame"a="BuggyQuest1"V="NameMon"y=3857.6650390625 D[i]=a i="Pirate"U=17.579452514648 D[V]=i L=D[M]M="new"V=L[M]M=-1148.6114501953 L=V(M,U,y)y=27.579448699951 U="CFrame"V="CFrameQuest"D[V]=L M=D[U]U="new"V=M[U]U=-1081.28125 M=V(U,y,Iy)V="CFrameMon"D[V]=M else Ky[255]="MyLevel"Ky[254]=D[Ky[255]]Ky[252]=I Ky[255]=1575 Ky[253]=Ky[254]>=Ky[255]Ky[249]=Ky[253]I=Ky[253]and 6067635 or 8791608 end end else if I<3880933 then if I<3872371 then Ky[249]="Dragon Crew Warrior"Ky[253]="LevelQuest"Ky[257]="CFrame"Ky[252]="Mon"Ky[254]="NameQuest"Ky[255]="NameMon"D[Ky[252]]=Ky[249]Ky[252]=1 D[Ky[253]]=Ky[252]Ky[258]=127.81645965576 Ky[253]="DragonCrewQuest"D[Ky[254]]=Ky[253]Ky[259]=-713.51147460938 Ky[254]="Dragon Crew Warrior"D[Ky[255]]=Ky[254]Ky[256]=D[Ky[257]]Ky[257]="new"Ky[255]=Ky[256][Ky[257]]Ky[257]=6738.9614257813 Ky[256]=Ky[255](Ky[257],Ky[258],Ky[259])I=7654952 Ky[255]="CFrameQuest"Ky[260]=-942.50445556641 D[Ky[255]]=Ky[256]Ky[259]=56.1559715271 Ky[258]="CFrame"Ky[257]=D[Ky[258]]Ky[258]="new"Ky[255]=Ky[257][Ky[258]]Ky[258]=6920.7143554688 Ky[257]=Ky[255](Ky[258],Ky[259],Ky[260])Ky[255]="CFrameMon"D[Ky[255]]=Ky[257]else Ky[11]=Ky[13]I=Ky[14]I=5392958 end else C="Name"Y=s[C]I=13810220 n=Y end end else if I<3899077 then if I<3893520 then if I<3891455 then I=11659652 S=nil Y=nil else d="CheckHasQuest"C=I e="Kilo Admiral"P=D[d]d=P(e)k=not d I=k and 7618938 or 1592827 Y=k end else I=D["Z7HIXu6PmZPUu"]n={}end else if I<3909763 then if I<3903281 then J="workspace"n=D[J]J="Map"I=n[J]J="Simulation Hub"n="FindFirstChild"n=I[n]n=n(I,J)I="GetMapSimulation"r="GetMapSimulation"D[I]=n J=D[r]I=not J I=I and 459607 or 14681096 else Ky[258]=I Ky[261]="MyLevel"Ky[260]=D[Ky[261]]Ky[261]=1600 Ky[259]=Ky[260]>=Ky[261]I=Ky[259]and 11038511 or 1758283 Ky[255]=Ky[259]end else n={}I=D["74vFCkPWTQToXG"]end end end else if I<3970161 then if I<3942236 then if I<3929443 then if I<3925135 then I=Ky[348]I=Ky[345]and 16621640 or 566899 else J=G[1]n="_G"r=J I=D[n]n="FastAttack"I[n]=r J=nil I=D["38bdM7CuAcaH"]n={}end else if I<3938275 then I=5176492 else I=Dy I=X and 2469970 or 11774674 end end else if I<3969551 then if I<3968928 then I=b j=E I=1510801 else d="Humanoid"k=I P="FindFirstChild"P=S[P]P=P(S,d)I=P and 8493089 or 4122362 C=P end else r="workspace"j="Map"J=D[r]r="FindFirstChild"r=J[r]r=r(J,j)I=r and 4927430 or 3464697 n=r end end else if I<3974896 then if I<3973087 then if I<3971976 then Zy=x[r]I=13573137 ny=Zy()else n="pcall"I=D[n]J=K(27821,{l[1]})n=I(J)I=13852674 end else I=15863866 Y="StateFishing"S=D[Y]Y="Playing"s=S==Y J=s end else if I<3978367 then if I<3977802 then j="game"r=D[j]j="Workspace"J=r[j]r="_WorldOrigin"n=J[r]J="Locations"I=n[J]n="FindFirstChild"n=I[n]J="Prehistoric Island"n=n(I,J)I=n and 3164817 or 6183730 else s="BodyClip"r=x[l[2]]j="FindFirstChild"I=14360271 j=r[j]j=j(r,s)n=j end else n="_G"I=D[n]J=G[1]r=J n="CloseFruitsRandom"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="CloseRandom"I[n]=r J=nil n="SaveSettings"I=D[n]n=I()I=D["0dlzudWySQn7"]n={}end end end end end else if I<4100136 then if I<4034400 then if I<4007908 then if I<3998354 then if I<3995669 then if I<3988522 then I=Y and 3078218 or 12757063 else Ky[140]=.999488771 Ky[126]="Mon"Ky[123]="Factory Staff"Ky[136]=-0.999488771 Ky[132]=73.1055908 Ky[127]="NameQuest"Ky[142]=-0.0319722369 Ky[131]="CFrame"Ky[133]=918.666321 Ky[139]=8.92172336e-10 Ky[128]="LevelQuest"Ky[135]=8.96074881e-10 D[Ky[126]]=Ky[123]Ky[129]="NameMon"Ky[126]="Area2Quest"D[Ky[127]]=Ky[126]Ky[127]=2 D[Ky[128]]=Ky[127]Ky[134]=-0.0319722369 Ky[128]="Factory Staff"D[Ky[129]]=Ky[128]Ky[137]=1.36326533e-10 Ky[138]=1 Ky[141]=-1.07732087e-10 I=6121480 Ky[130]=D[Ky[131]]Ky[131]="new"Ky[129]=Ky[130][Ky[131]]Ky[131]=632.698608 Ky[130]=Ky[129](Ky[131],Ky[132],Ky[133],Ky[134],Ky[135],Ky[136],Ky[137],Ky[138],Ky[139],Ky[140],Ky[141],Ky[142])Ky[132]="CFrame"Ky[133]=81.863441467285 Ky[129]="CFrameQuest"D[Ky[129]]=Ky[130]Ky[131]=D[Ky[132]]Ky[132]="new"Ky[129]=Ky[131][Ky[132]]Ky[132]=73.078674316406 Ky[134]=-27.470672607422 Ky[131]=Ky[129](Ky[132],Ky[133],Ky[134])Ky[129]="CFrameMon"D[Ky[129]]=Ky[131]end else if I<3996059 then I=D["nnFj7I2LxU7bO6"]n={}else r="_G"J=D[r]r="ChonDao"n=J[r]J="Colossuim"I=n==J I=I and 10674536 or 11144086 end end else if I<4005687 then if I<4001581 then d=x[l[2]]k=I Y=S P=C~=d I=P and 15678215 or 11816066 n=P else Ky[7]="LevelQuest"Ky[3]="Chief Petty Officer"Ky[6]="Mon"D[Ky[6]]=Ky[3]Ky[6]=1 Ky[8]="NameQuest"D[Ky[7]]=Ky[6]Ky[7]="MarineQuest2"Ky[11]="CFrame"D[Ky[8]]=Ky[7]Ky[9]="NameMon"Ky[8]="Chief Petty Officer"Ky[14]=4305.2573242188 D[Ky[9]]=Ky[8]Ky[13]=4225.1459960938 Ky[10]=D[Ky[11]]Ky[11]="new"I=15652541 Ky[12]=6.1663103103638 Ky[9]=Ky[10][Ky[11]]Ky[11]=-4698.0517578125 Ky[10]=Ky[9](Ky[11],Ky[12],Ky[13])Ky[9]="CFrameQuest"D[Ky[9]]=Ky[10]Ky[12]="CFrame"Ky[11]=D[Ky[12]]Ky[13]=69.802581787109 Ky[12]="new"Ky[9]=Ky[11][Ky[12]]Ky[12]=-4846.4653320313 Ky[11]=Ky[9](Ky[12],Ky[13],Ky[14])Ky[9]="CFrameMon"D[Ky[9]]=Ky[11]end else I=d I=P and 8117336 or 1762358 n=P end end else if I<4022842 then if I<4014459 then if I<4008427 then H="CheckMobDungeon"d=I b=D[H]H="Parent"E=b[H]e=not E P=e I=e and 9278334 or 7100384 else Ky[75]="MyLevel"Ky[74]=D[Ky[75]]Ky[72]=I Ky[75]=450 Ky[73]=Ky[74]>=Ky[75]I=Ky[73]and 15536972 or 7724262 Ky[69]=Ky[73]end else if I<4017451 then I=D["NG2AlkieEG1Po"]n={}else E="_G"e=D[E]E="Factoryy"d=e[E]P=not d I=15183615 C=P end end else if I<4033263 then if I<4030190 then Y="type"S=D[Y]I=1105771 Y=S(r)S="table"s=Y==S n=s else I=625304 end else I=4007837 b="table"E=D[b]b="unpack"e=E[b]P=e end end end else if I<4074976 then if I<4047916 then if I<4043696 then if I<4035594 then C="Urban"Y="CheckHasQuest"S=D[Y]Y=S(C)s=not Y I=894109 r=s else Y="Parent"r=I S=x[l[1]]s=S[Y]j=not s J=j I=j and 9290368 or 12134984 end else if I<4045906 then Ky[375]="MyLevel"Ky[374]=D[Ky[375]]Ky[375]=2200 Ky[372]=I Ky[373]=Ky[374]>=Ky[375]I=Ky[373]and 14361911 or 14128775 Ky[369]=Ky[373]else S=x[l[1]]Y="FindFirstChild"s=I C="Urban"Y=S[Y]Y=Y(S,C)j=Y I=Y and 11941773 or 15630448 end end else if I<4063719 then if I<4054138 then s=nil S=nil I=1786548 else z="GetFrame2"g=D[z]F="DisplayName"z="FindFirstChild"z=g[z]I=12606748 z=z(g,F)E=z end else n="wait"J=.1 I=D[n]n=I(J)I=n and 13143667 or 12451452 end end else if I<4083806 then if I<4078284 then if I<4077755 then H="Position"b=e[H]E=b-S b="Unit"I=E[b]H="FireServer"E=I b="LeftClickRemote"I=j[b]H=I[H]b={H(I,E,s)}n={o(b)}I=D["XyDiYMw7Fxxx"]else n="makefolder"I=D[n]j=x[l[1]]n=I(j)I=15979282 end else V="_G"i=D[V]V="UpgradeRaceV2V3"a=i[V]p=I I=a and 5518554 or 361570 q=a end else if I<4095033 then if I<4086842 then k="_G"C=r[k]k="SendHitsToServer"I=744922 Y=C[k]s=Y else I=Ky[336]I=Ky[333]and 4467675 or 7877317 end else s=r P="ToolTip"k=S[P]P="Blox Fruit"C=k==P Y=C I=C and 13422440 or 1097383 end end end end else if I<4174438 then if I<4119767 then if I<4111434 then if I<4104175 then if I<4101687 then s="_G"j=D[s]s="EspPlayer"r=j[s]J=not r n=J I=J and 16173500 or 4043124 else jy=nil I=3774765 end else if I<4111295 then I=D["YQ8450KKV45zX"]n={}else Ky[123]="debug"Ky[122]=D[Ky[123]]I=4228254 Ky[123]="setupvalue"Ky[121]=Ky[122][Ky[123]]Ky[119]=Ky[121]end end else if I<4116215 then if I<4112159 then J="_ChestTagged"I=x[l[2]]n="GetTagged"n=I[n]r="math"n=n(I,J)I="GetChest"D[I]=n J=D[r]C="_G"r="huge"I=J[r]j=I r="DistanceChest"D[r]=I r="NearChest"J=nil D[r]=J Y=D[C]C="Settings"S=Y[C]Y="StopChest"s=S[Y]I=s and 7906855 or 8590435 r=s else r="game"j="ReplicatedStorage"J=D[r]r="GetService"r=J[r]r=r(J,j)J="Remotes"n=r[J]J="CommF_"I=n[J]n="InvokeServer"J="TravelZou"n=I[n]n=n(I,J)n={}I=D["3dwsUJxsstLhN9"]end else j=x[l[1]]s="Data"r=j[s]j="Points"J=r[j]r="Value"n=J[r]J=0 I=n>J I=I and 5764044 or 2934922 end end else if I<4157248 then if I<4142324 then if I<4121767 then I=16574000 else Y=C I=k I=14091249 end else s=36.852081298828 I=x[l[1]]j="CFrame"r=D[j]j="new"J=r[j]j=-1612.7957763672 S=149.12843322754 r={J(j,s,S)}n=I(o(r))I=12007480 end else if I<4164610 then if I<4161972 then I=7099548 else n="_G"I=D[n]n="FruitsNotifi"J=G[1]r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J J=nil n="NotifiFruits"I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["dO4xxo5xxltqn"]end else I=C and 3194459 or 15522940 end end end else if I<4236055 then if I<4200309 then if I<4189811 then if I<4179455 then I=j I=r and 11212008 or 1161048 else I=k I=n and 8238842 or 6070261 end else if I<4191826 then n={}I=D["JDGUabc9viej"]else Ky[123]="debug"Ky[121]=I Ky[122]=D[Ky[123]]Ky[120]=Ky[122]I=Ky[122]and 965054 or 13708978 end end else if I<4228170 then if I<4226205 then I=D["qlMmbnvVszYz"]n={}else I=e I=j and 956042 or 1622059 end else I=Ky[120]I=12595550 Ky[117]=Ky[119]end end else if I<4258127 then if I<4245013 then if I<4239441 then s="GetMobAlive"I=D[s]Y="Beautiful Pirate"S={Y}s=I(S)I="v"S="v"D[I]=s I=D[S]I=I and 1736167 or 1089858 else I=Ky[132]I=Ky[129]and 9910254 or 16088009 end else I=12636811 end else if I<4282013 then if I<4271476 then Ky[87]="Options"Ky[81]="AddDropdown"Ky[83]="Name"Ky[85]="Description"Ky[84]="Select Material Farm"Ky[88]="Default"Ky[92]="_G"Ky[86]="Chọn Nguyên Liệu Cày"Ky[91]=D[Ky[92]]Ky[96]="_G"Ky[92]="Settings"Ky[90]=Ky[91][Ky[92]]Ky[91]="MaterialFarm"Ky[92]="No Animation (Your Pos)"Ky[89]=Ky[90][Ky[91]]Ky[90]="Callback"Ky[91]=B(14601977,{})Ky[82]={[Ky[83]]=Ky[84];[Ky[85]]=Ky[86];[Ky[87]]=Ky[76],[Ky[88]]=Ky[89];[Ky[90]]=Ky[91]}Ky[83]="Name"Ky[84]="Auto Farm Material"Ky[91]="_G"Ky[97]=.748277724 Ky[87]="Default"Ky[85]="Description"Ky[81]=Ky[65][Ky[81]]Ky[86]="Cày Nguyên Liệu"Ky[81]=Ky[81](Ky[65],Ky[82])Ky[90]=D[Ky[91]]Ky[91]="Settings"Ky[89]=Ky[90][Ky[91]]Ky[90]="AutoMaterial"Ky[88]=Ky[89][Ky[90]]Ky[89]="Callback"Ky[90]=R(13628941,{})Ky[81]="AddToggle"Ky[81]=Ky[65][Ky[81]]Ky[82]={[Ky[83]]=Ky[84],[Ky[85]]=Ky[86],[Ky[87]]=Ky[88],[Ky[89]]=Ky[90]}Ky[81]=Ky[81](Ky[65],Ky[82])Ky[83]="PosMobMaterial"Ky[82]="MobMaterialFarm"Ky[102]="_G"Ky[84]="spawn"Ky[81]={}D[Ky[82]]=Ky[81]Ky[86]="Stack Farm"Ky[85]=R(6635173,{})Ky[82]=nil D[Ky[83]]=Ky[82]Ky[88]="Description"Ky[83]=D[Ky[84]]Ky[84]=Ky[83](Ky[85])Ky[84]="spawn"Ky[85]=R(10965242,{V,Ky[64],Ky[9]})Ky[83]=D[Ky[84]]Ky[89]=""Ky[84]=Ky[83](Ky[85])Ky[83]=x[Ky[26]]Ky[87]="Layers"Ky[84]="MakeTab"Ky[84]=Ky[83][Ky[84]]Ky[85]={Ky[86],Ky[87]}Ky[84]=Ky[84](Ky[83],Ky[85])Ky[90]="Options"Ky[85]="Fishing"Ky[87]="Method Fishing"Ky[83]="AddSection"Ky[83]=Ky[84][Ky[83]]Ky[86]="Name"Ky[93]="Have Animation (Near Water)"Ky[91]={Ky[92],Ky[93]}Ky[83]=Ky[83](Ky[84],Ky[85])Ky[83]="AddDropdown"Ky[98]="Default"Ky[92]="Default"Ky[83]=Ky[84][Ky[83]]Ky[95]=D[Ky[96]]Ky[96]="Settings"Ky[94]=Ky[95][Ky[96]]Ky[95]="MethodFish"Ky[93]=Ky[94][Ky[95]]Ky[94]="Callback"Ky[95]=h(13148261,{})Ky[85]={[Ky[86]]=Ky[87],[Ky[88]]=Ky[89],[Ky[90]]=Ky[91];[Ky[92]]=Ky[93];[Ky[94]]=Ky[95]}Ky[89]="Bắt Đầu Câu Cá"Ky[83]=Ky[83](Ky[84],Ky[85])Ky[83]="AddToggle"Ky[86]="Name"Ky[88]="Description"Ky[87]="Start Auto Fishing"Ky[90]="Default"Ky[94]="_G"Ky[93]=D[Ky[94]]Ky[94]="Settings"Ky[92]=Ky[93][Ky[94]]Ky[93]="StartFishing"Ky[91]=Ky[92][Ky[93]]Ky[92]="Callback"Ky[93]=K(15449709,{})Ky[85]={[Ky[86]]=Ky[87],[Ky[88]]=Ky[89],[Ky[90]]=Ky[91],[Ky[92]]=Ky[93]}Ky[83]=Ky[84][Ky[83]]Ky[86]="task"Ky[83]=Ky[83](Ky[84],Ky[85])Ky[94]="_G"Ky[85]=D[Ky[86]]Ky[86]="spawn"Ky[83]=Ky[85][Ky[86]]Ky[88]="Description"Ky[89]=""Ky[86]=K(9397560,{a;p,M;Ny,V})Ky[87]="Auto Farm Elite Hunter"Ky[85]=Ky[83](Ky[86])Ky[85]="Farm Elite Hunter"Ky[83]="AddSection"Ky[83]=Ky[84][Ky[83]]Ky[83]=Ky[83](Ky[84],Ky[85])Ky[86]="Name"Ky[93]=D[Ky[94]]Ky[83]="AddToggle"Ky[90]="Default"Ky[94]="Settings"Ky[92]=Ky[93][Ky[94]]Ky[93]="Elite"Ky[91]=Ky[92][Ky[93]]Ky[93]=O(13944426,{})Ky[92]="Callback"Ky[95]=-0.66338563 Ky[85]={[Ky[86]]=Ky[87];[Ky[88]]=Ky[89],[Ky[90]]=Ky[91],[Ky[92]]=Ky[93]}Ky[83]=Ky[84][Ky[83]]Ky[93]=1 Ky[86]="CFrame"Ky[83]=Ky[83](Ky[84],Ky[85])Ky[88]=-2822.91406 Ky[87]=313.063995 Ky[85]=D[Ky[86]]Ky[92]=0 Ky[90]=0 Ky[89]=.748277724 Ky[86]="new"Ky[91]=.66338563 Ky[96]=0 Ky[83]=Ky[85][Ky[86]]Ky[86]=-5417.66406 Ky[94]=0 Ky[85]=Ky[83](Ky[86],Ky[87],Ky[88],Ky[89],Ky[90],Ky[91],Ky[92],Ky[93],Ky[94],Ky[95],Ky[96],Ky[97])Ky[88]="Urban"Ky[92]="Default"Ky[87]="Deandre"Ky[83]="PosQuestElite"D[Ky[83]]=Ky[85]Ky[86]="Diablo"Ky[83]={Ky[86],Ky[87],Ky[88]}Ky[88]=K(1052230,{Ky[9];V,Ny})Ky[87]="spawn"Ky[86]="Elitelist"D[Ky[86]]=Ky[83]Ky[86]=D[Ky[87]]Ky[96]="_G"Ky[89]="Stop Farm Elite If God's Chalice"Ky[87]=Ky[86](Ky[88])Ky[88]="Name"Ky[90]="Description"Ky[95]=D[Ky[96]]Ky[91]="Dừng Cày Elite Khi Có Key Râu Đen / Chén Thánh"Ky[96]="Settings"Ky[94]=Ky[95][Ky[96]]Ky[86]="AddToggle"Ky[95]="StopElite"Ky[93]=Ky[94][Ky[95]]Ky[86]=Ky[84][Ky[86]]Ky[94]="Callback"Ky[95]=O(12680678,{})Ky[87]={[Ky[88]]=Ky[89],[Ky[90]]=Ky[91];[Ky[92]]=Ky[93],[Ky[94]]=Ky[95]}Ky[89]="Hop Server Farm Elite Hunter"Ky[91]=""Ky[88]="Name"Ky[96]="_G"Ky[86]=Ky[86](Ky[84],Ky[87])Ky[90]="Description"Ky[95]=D[Ky[96]]Ky[96]="Settings"Ky[92]="Default"Ky[94]=Ky[95][Ky[96]]Ky[95]="HopElite"Ky[93]=Ky[94][Ky[95]]Ky[96]="Increment"Ky[95]=O(4623210,{})Ky[94]="Callback"Ky[86]="AddToggle"Ky[97]=1 Ky[86]=Ky[84][Ky[86]]Ky[87]={[Ky[88]]=Ky[89];[Ky[90]]=Ky[91],[Ky[92]]=Ky[93],[Ky[94]]=Ky[95]}Ky[86]=Ky[86](Ky[84],Ky[87])Ky[86]="AddSection"Ky[86]=Ky[84][Ky[86]]Ky[91]=""Ky[95]=100 Ky[87]="Farm Chest"Ky[93]=20 Ky[86]=Ky[86](Ky[84],Ky[87])Ky[92]="Min"Ky[101]=D[Ky[102]]Ky[102]="Settings"Ky[100]=Ky[101][Ky[102]]Ky[101]="ValueChestHop"Ky[89]="Value Chest Hop Server"Ky[94]="Max"Ky[99]=Ky[100][Ky[101]]Ky[88]="Name"Ky[100]="Callback"Ky[101]=O(16395313,{})Ky[90]="Description"Ky[86]="AddSlider"Ky[86]=Ky[84][Ky[86]]Ky[87]={[Ky[88]]=Ky[89];[Ky[90]]=Ky[91],[Ky[92]]=Ky[93],[Ky[94]]=Ky[95],[Ky[96]]=Ky[97];[Ky[98]]=Ky[99];[Ky[100]]=Ky[101]}Ky[96]="_G"Ky[91]="Cày Nhặt Rương"Ky[89]="Auto Farm Collect Chest"Ky[86]=Ky[86](Ky[84],Ky[87])Ky[92]="Default"Ky[90]="Description"Ky[86]="AddToggle"Ky[88]="Name"Ky[95]=D[Ky[96]]Ky[96]="Settings"Ky[94]=Ky[95][Ky[96]]Ky[95]="ChestT"Ky[93]=Ky[94][Ky[95]]Ky[86]=Ky[84][Ky[86]]Ky[94]="Callback"Ky[95]=R(27125,{})Ky[87]={[Ky[88]]=Ky[89];[Ky[90]]=Ky[91],[Ky[92]]=Ky[93];[Ky[94]]=Ky[95]}Ky[89]=u(3649356,{V,X,Ky[9]})Ky[88]="spawn"Ky[86]=Ky[86](Ky[84],Ky[87])Ky[90]="Stop Collect Chest If Fist of Darkness / God's Chalice"Ky[86]=0 Ky[97]="_G"Ky[87]="CountChest"D[Ky[87]]=Ky[86]Ky[93]="Default"Ky[87]=D[Ky[88]]Ky[88]=Ky[87](Ky[89])Ky[89]="task"Ky[88]=D[Ky[89]]Ky[89]="spawn"Ky[98]="_G"Ky[87]=Ky[88][Ky[89]]Ky[89]=W(5780513,{a;L})Ky[91]="Description"Ky[92]="Dừng Nhặt Rương Khi Có Key Râu Đen / Chén Thánh"Ky[88]=Ky[87](Ky[89])Ky[89]="Name"Ky[96]=D[Ky[97]]Ky[97]="Settings"Ky[87]="AddToggle"Ky[95]=Ky[96][Ky[97]]Ky[96]="StopChest"Ky[94]=Ky[95][Ky[96]]Ky[96]=B(6304921,{})Ky[95]="Callback"Ky[88]={[Ky[89]]=Ky[90],[Ky[91]]=Ky[92];[Ky[93]]=Ky[94];[Ky[95]]=Ky[96]}Ky[87]=Ky[84][Ky[87]]Ky[93]="Default"Ky[91]="Description"Ky[89]="Name"Ky[92]="Đổi Server Cày Rương"Ky[90]="Hop Server Farm Chest"Ky[97]="_G"Ky[87]=Ky[87](Ky[84],Ky[88])Ky[87]="AddToggle"Ky[96]=D[Ky[97]]Ky[87]=Ky[84][Ky[87]]Ky[97]="Settings"Ky[95]=Ky[96][Ky[97]]Ky[96]="HopChest"Ky[94]=Ky[95][Ky[96]]Ky[95]="Callback"Ky[96]=u(3046592,{})Ky[88]={[Ky[89]]=Ky[90],[Ky[91]]=Ky[92];[Ky[93]]=Ky[94];[Ky[95]]=Ky[96]}Ky[87]=Ky[87](Ky[84],Ky[88])Ky[91]="Swords"Ky[87]=x[Ky[26]]Ky[90]="Item Farm"Ky[89]={Ky[90],Ky[91]}Ky[88]="MakeTab"Ky[92]="Description"Ky[93]=""Ky[88]=Ky[87][Ky[88]]Ky[94]="Default"Ky[88]=Ky[88](Ky[87],Ky[89])Ky[89]="Farm Sword"Ky[87]="AddSection"Ky[87]=Ky[88][Ky[87]]Ky[90]="Name"Ky[87]=Ky[87](Ky[88],Ky[89])Ky[97]=D[Ky[98]]Ky[91]="Auto Farm Saber [ Fully ]"Ky[98]="Settings"Ky[96]=Ky[97][Ky[98]]Ky[97]="Saber"Ky[87]="AddToggle"Ky[95]=Ky[96][Ky[97]]Ky[87]=Ky[88][Ky[87]]Ky[97]=h(1402236,{})Ky[96]="Callback"Ky[89]={[Ky[90]]=Ky[91];[Ky[92]]=Ky[93];[Ky[94]]=Ky[95],[Ky[96]]=Ky[97]}Ky[91]="Auto Farm Rengoku [ Fully ]"Ky[87]=Ky[87](Ky[88],Ky[89])Ky[89]="spawn"Ky[90]=u(16695140,{Ky[15];H;Ny;U,Ky[9];p;a,Ky[26]})Ky[92]="Description"Ky[98]="_G"Ky[87]=D[Ky[89]]Ky[89]=Ky[87](Ky[90])Ky[93]=""Ky[90]="Name"Ky[94]="Default"Ky[97]=D[Ky[98]]Ky[87]="AddToggle"Ky[98]="Settings"Ky[96]=Ky[97][Ky[98]]Ky[97]="Rengoku"Ky[95]=Ky[96][Ky[97]]Ky[97]=K(1140663,{})Ky[96]="Callback"Ky[87]=Ky[88][Ky[87]]Ky[89]={[Ky[90]]=Ky[91];[Ky[92]]=Ky[93],[Ky[94]]=Ky[95],[Ky[96]]=Ky[97]}Ky[87]=Ky[87](Ky[88],Ky[89])Ky[99]="_G"Ky[98]="_G"Ky[94]="Default"Ky[92]="Description"Ky[90]=K(12397668,{Ky[15];Ky[9];Ny,Ky[26]})Ky[91]="Auto Farm Yama [ Fully ]"Ky[89]="spawn"Ky[93]=""Ky[87]=D[Ky[89]]Ky[89]=Ky[87](Ky[90])Ky[87]="AddToggle"Ky[90]="Name"Ky[97]=D[Ky[98]]Ky[87]=Ky[88][Ky[87]]Ky[98]="Settings"Ky[96]=Ky[97][Ky[98]]Ky[97]="Yama"Ky[95]=Ky[96][Ky[97]]Ky[97]=R(6490125,{})Ky[96]="Callback"Ky[89]={[Ky[90]]=Ky[91],[Ky[92]]=Ky[93];[Ky[94]]=Ky[95];[Ky[96]]=Ky[97]}Ky[87]=Ky[87](Ky[88],Ky[89])Ky[93]=""Ky[89]="spawn"Ky[90]=K(13865706,{Ky[15];Ky[9];Ny,Ky[26]})Ky[87]=D[Ky[89]]Ky[89]=Ky[87](Ky[90])Ky[90]="Name"Ky[98]="_G"Ky[91]="Auto Buy Legendary Sword"Ky[92]="Description"Ky[97]=D[Ky[98]]Ky[94]="Default"Ky[98]="Settings"Ky[96]=Ky[97][Ky[98]]Ky[97]="BuyLegenSword"Ky[87]="AddToggle"Ky[98]="_G"Ky[95]=Ky[96][Ky[97]]Ky[87]=Ky[88][Ky[87]]Ky[97]=u(2346826,{})Ky[96]="Callback"Ky[89]={[Ky[90]]=Ky[91],[Ky[92]]=Ky[93],[Ky[94]]=Ky[95];[Ky[96]]=Ky[97]}Ky[87]=Ky[87](Ky[88],Ky[89])Ky[89]="spawn"Ky[90]=W(3234577,{Ky[15];Ny,Ky[26]})Ky[87]=D[Ky[89]]Ky[94]="Default"Ky[91]="Teleport To Npc Buy Legendary Sword"Ky[89]=Ky[87](Ky[90])Ky[90]="Name"Ky[92]="Description"Ky[97]=D[Ky[98]]Ky[87]="AddToggle"Ky[87]=Ky[88][Ky[87]]Ky[93]=""Ky[98]="Settings"Ky[96]=Ky[97][Ky[98]]Ky[97]="TpNpcLegenSword"Ky[95]=Ky[96][Ky[97]]Ky[97]=R(11477326,{})Ky[96]="Callback"Ky[89]={[Ky[90]]=Ky[91];[Ky[92]]=Ky[93];[Ky[94]]=Ky[95];[Ky[96]]=Ky[97]}Ky[90]=B(15637948,{Ky[9]})Ky[96]="Callback"Ky[97]=h(9426272,{Ky[15],Ny;Ky[26]})Ky[87]=Ky[87](Ky[88],Ky[89])Ky[92]="Description"Ky[89]="spawn"Ky[93]=""Ky[87]=D[Ky[89]]Ky[95]=.5 Ky[89]=Ky[87](Ky[90])Ky[87]="AddButton"Ky[90]="Name"Ky[91]="Buy True Triple Katana"Ky[94]="Debounce"Ky[89]={[Ky[90]]=Ky[91],[Ky[92]]=Ky[93],[Ky[94]]=Ky[95];[Ky[96]]=Ky[97]}Ky[91]="Hop Server Farm Sword"Ky[93]=""Ky[90]="Name"Ky[98]="_G"Ky[87]=Ky[88][Ky[87]]Ky[92]="Description"Ky[94]="Default"Ky[87]=Ky[87](Ky[88],Ky[89])Ky[97]=D[Ky[98]]Ky[98]="Settings"Ky[87]="AddToggle"Ky[96]=Ky[97][Ky[98]]Ky[98]="_G"Ky[97]="HopSword"Ky[87]=Ky[88][Ky[87]]Ky[95]=Ky[96][Ky[97]]Ky[97]=u(12720687,{})Ky[96]="Callback"Ky[89]={[Ky[90]]=Ky[91];[Ky[92]]=Ky[93],[Ky[94]]=Ky[95],[Ky[96]]=Ky[97]}Ky[93]=""Ky[87]=Ky[87](Ky[88],Ky[89])Ky[92]="Description"Ky[87]="AddSection"Ky[90]="Name"Ky[89]="Farm Haki Colors"Ky[87]=Ky[88][Ky[87]]Ky[91]="Auto Buy Craft Haki Colors"Ky[87]=Ky[87](Ky[88],Ky[89])Ky[94]="Default"Ky[87]="AddToggle"Ky[97]=D[Ky[98]]Ky[98]="Settings"Ky[96]=Ky[97][Ky[98]]Ky[97]="Haki"Ky[95]=Ky[96][Ky[97]]Ky[96]="Callback"Ky[98]="_G"Ky[97]=B(9952009,{})Ky[87]=Ky[88][Ky[87]]Ky[89]={[Ky[90]]=Ky[91];[Ky[92]]=Ky[93],[Ky[94]]=Ky[95];[Ky[96]]=Ky[97]}Ky[87]=Ky[87](Ky[88],Ky[89])Ky[89]="spawn"Ky[93]=""Ky[90]=B(7827425,{})Ky[94]="Default"Ky[87]=D[Ky[89]]Ky[89]=Ky[87](Ky[90])Ky[92]="Description"Ky[91]="Hop Server Buy Craft Haki Colors"Ky[90]="Name"Ky[97]=D[Ky[98]]Ky[98]="Settings"Ky[96]=Ky[97][Ky[98]]Ky[97]="HakiHop"Ky[95]=Ky[96][Ky[97]]Ky[97]=R(11354065,{})Ky[96]="Callback"Ky[87]="AddToggle"Ky[87]=Ky[88][Ky[87]]Ky[89]={[Ky[90]]=Ky[91],[Ky[92]]=Ky[93];[Ky[94]]=Ky[95];[Ky[96]]=Ky[97]}Ky[91]="Auto Farm Haki Rainbow"Ky[94]="Default"Ky[93]=""Ky[87]=Ky[87](Ky[88],Ky[89])Ky[92]="Description"Ky[90]="Name"Ky[98]="_G"Ky[97]=D[Ky[98]]Ky[98]="Settings"Ky[96]=Ky[97][Ky[98]]Ky[97]="Rain"Ky[95]=Ky[96][Ky[97]]Ky[97]=B(13530063,{})Ky[96]="Callback"Ky[87]="AddToggle"Ky[87]=Ky[88][Ky[87]]Ky[89]={[Ky[90]]=Ky[91];[Ky[92]]=Ky[93],[Ky[94]]=Ky[95],[Ky[96]]=Ky[97]}Ky[91]="Fruits"Ky[95]="Default"Ky[87]=Ky[87](Ky[88],Ky[89])Ky[89]="spawn"Ky[93]="Description"Ky[87]=D[Ky[89]]Ky[90]=B(562877,{Ny,Ky[9],V})Ky[92]="Apple"Ky[89]=Ky[87](Ky[90])Ky[87]=x[Ky[26]]Ky[89]="MakeTab"Ky[90]={Ky[91];Ky[92]}Ky[89]=Ky[87][Ky[89]]Ky[89]=Ky[89](Ky[87],Ky[90])Ky[92]="Auto Random Fruits"Ky[90]="Fruits"Ky[91]="Name"Ky[94]="Quay Trái"Ky[87]="AddSection"Ky[87]=Ky[89][Ky[87]]Ky[87]=Ky[87](Ky[89],Ky[90])Ky[98]=D[Ky[99]]Ky[87]="AddToggle"Ky[99]="Settings"Ky[97]=Ky[98][Ky[99]]Ky[98]="RanFruit"Ky[96]=Ky[97][Ky[98]]Ky[99]="_G"Ky[98]=B(14078372,{})Ky[97]="Callback"Ky[87]=Ky[89][Ky[87]]Ky[90]={[Ky[91]]=Ky[92],[Ky[93]]=Ky[94],[Ky[95]]=Ky[96],[Ky[97]]=Ky[98]}Ky[87]=Ky[87](Ky[89],Ky[90])Ky[94]=""Ky[90]="spawn"Ky[91]=R(14505109,{Ny})Ky[93]="Description"Ky[95]="Default"Ky[87]=D[Ky[90]]Ky[92]="Close Ui Fruits After Random"Ky[90]=Ky[87](Ky[91])Ky[98]=D[Ky[99]]Ky[91]="Name"Ky[99]="Settings"Ky[97]=Ky[98][Ky[99]]Ky[98]="CloseRandom"Ky[96]=Ky[97][Ky[98]]Ky[99]="_G"Ky[97]="Callback"Ky[87]="AddToggle"Ky[98]=u(3979141,{})Ky[90]={[Ky[91]]=Ky[92],[Ky[93]]=Ky[94],[Ky[95]]=Ky[96];[Ky[97]]=Ky[98]}Ky[95]="Default"Ky[87]=Ky[89][Ky[87]]Ky[87]=Ky[87](Ky[89],Ky[90])Ky[92]="Auto Store Fruits"Ky[91]=R(5131154,{ny})Ky[93]="Description"Ky[90]="spawn"Ky[87]=D[Ky[90]]Ky[94]="Lưu Trữ Trái"Ky[90]=Ky[87](Ky[91])Ky[98]=D[Ky[99]]Ky[91]="Name"Ky[99]="Settings"Ky[97]=Ky[98][Ky[99]]Ky[87]="AddToggle"Ky[87]=Ky[89][Ky[87]]Ky[98]="Store"Ky[96]=Ky[97][Ky[98]]Ky[97]="Callback"Ky[98]=K(1547207,{})Ky[90]={[Ky[91]]=Ky[92],[Ky[93]]=Ky[94];[Ky[95]]=Ky[96];[Ky[97]]=Ky[98]}Ky[87]=Ky[87](Ky[89],Ky[90])Ky[87]=B(8381294,{xy;my;ry})Ky[90]="CheckFruitsStore"Ky[95]="Default"D[Ky[90]]=Ky[87]Ky[91]=u(15411480,{p;H,Dy;a})Ky[90]="spawn"Ky[93]="Description"Ky[99]="_G"Ky[87]=D[Ky[90]]Ky[92]="Auto Collect Fruits [ Tween ]"Ky[94]="Nhặt Trái [ Bay ]"Ky[90]=Ky[87](Ky[91])Ky[98]=D[Ky[99]]Ky[99]="Settings"Ky[91]="Name"Ky[97]=Ky[98][Ky[99]]Ky[98]="FruitTween"Ky[87]="AddToggle"Ky[96]=Ky[97][Ky[98]]Ky[98]=B(12255084,{})Ky[87]=Ky[89][Ky[87]]Ky[97]="Callback"Ky[99]="_G"Ky[90]={[Ky[91]]=Ky[92],[Ky[93]]=Ky[94];[Ky[95]]=Ky[96],[Ky[97]]=Ky[98]}Ky[87]=Ky[87](Ky[89],Ky[90])Ky[91]=u(2260573,{Ky[9]})Ky[90]="spawn"Ky[94]="Nhặt Trái [ Dịch Chuyển ]"Ky[87]=D[Ky[90]]Ky[95]="Default"Ky[92]="Auto Collect Fruits [ Teleport ]"Ky[90]=Ky[87](Ky[91])Ky[98]=D[Ky[99]]Ky[91]="Name"Ky[99]="Settings"Ky[97]=Ky[98][Ky[99]]Ky[99]="_G"Ky[98]="FruitsTp"Ky[87]="AddToggle"Ky[96]=Ky[97][Ky[98]]Ky[97]="Callback"Ky[87]=Ky[89][Ky[87]]Ky[93]="Description"Ky[98]=B(10835085,{})Ky[90]={[Ky[91]]=Ky[92],[Ky[93]]=Ky[94];[Ky[95]]=Ky[96],[Ky[97]]=Ky[98]}Ky[91]=K(7478127,{V})Ky[87]=Ky[87](Ky[89],Ky[90])Ky[93]="Description"Ky[90]="spawn"Ky[87]=D[Ky[90]]Ky[90]=Ky[87](Ky[91])Ky[92]="Hop Server Collect Fruits"Ky[91]="Name"Ky[94]="Đổi Server Nhặt Trái"Ky[95]="Default"Ky[98]=D[Ky[99]]Ky[99]="Settings"Ky[97]=Ky[98][Ky[99]]Ky[98]="HopFruits"Ky[96]=Ky[97][Ky[98]]Ky[98]=O(8461506,{Ky[26]})Ky[97]="Callback"Ky[87]="AddToggle"Ky[87]=Ky[89][Ky[87]]Ky[99]="_G"Ky[90]={[Ky[91]]=Ky[92],[Ky[93]]=Ky[94];[Ky[95]]=Ky[96];[Ky[97]]=Ky[98]}Ky[87]=Ky[87](Ky[89],Ky[90])Ky[95]="Default"Ky[94]="Định Vị Trái"Ky[93]="Description"Ky[91]="Name"Ky[98]=D[Ky[99]]Ky[99]="Settings"Ky[87]="AddToggle"Ky[92]="ESP Fruits"Ky[97]=Ky[98][Ky[99]]Ky[98]="EspFruit"Ky[96]=Ky[97][Ky[98]]Ky[98]=u(12245319,{})Ky[97]="Callback"Ky[87]=Ky[89][Ky[87]]Ky[90]={[Ky[91]]=Ky[92],[Ky[93]]=Ky[94],[Ky[95]]=Ky[96];[Ky[97]]=Ky[98]}Ky[87]=Ky[87](Ky[89],Ky[90])Ky[87]=O(8745418,{v,E,V})Ky[90]="createFruitESP"Ky[99]="_G"Ky[95]="Default"D[Ky[90]]=Ky[87]Ky[87]=u(10170392,{})Ky[92]="Notification Fruits Spawn"Ky[94]="Thông Báo Trái Spawn"Ky[90]="setupFruitESP"D[Ky[90]]=Ky[87]Ky[93]="Description"Ky[87]=u(808673,{})Ky[90]="clearFruitESP"D[Ky[90]]=Ky[87]Ky[91]=K(6934852,{})Ky[90]="spawn"Ky[87]=D[Ky[90]]Ky[90]=Ky[87](Ky[91])Ky[87]="AddToggle"Ky[98]=D[Ky[99]]Ky[99]="Settings"Ky[97]=Ky[98][Ky[99]]Ky[98]="NotifiFruits"Ky[91]="Name"Ky[96]=Ky[97][Ky[98]]Ky[98]=O(4163206,{})Ky[87]=Ky[89][Ky[87]]Ky[97]="Callback"Ky[90]={[Ky[91]]=Ky[92];[Ky[93]]=Ky[94],[Ky[95]]=Ky[96];[Ky[97]]=Ky[98]}Ky[87]=Ky[87](Ky[89],Ky[90])Ky[90]="_G"Ky[87]=D[Ky[90]]Ky[91]={}Ky[90]="SeenFruits"Ky[87][Ky[90]]=Ky[91]Ky[91]=h(3255366,{Ky[26]})Ky[90]="spawn"Ky[87]=D[Ky[90]]Ky[90]=Ky[87](Ky[91])Ky[90]="Dungeon"Ky[87]="AddSection"Ky[87]=Ky[89][Ky[87]]Ky[87]=Ky[87](Ky[89],Ky[90])Ky[90]="DungeonWorld"Ky[87]=D[Ky[90]]I=Ky[87]and 10406591 or 16291401 else C="Remotes"Y=x[l[1]]S=Y[C]Y="CommF_"I=S[Y]S="InvokeServer"S=I[S]Y="TravelZou"S=S(I,Y)S="wait"I=D[S]Y=1 S=I(Y)I=10640440 end else j,S=J(r,j)I=j and 2122970 or 16214133 end end end end end end end end end else if I<6316996 then if I<5265273 then if I<4818769 then if I<4522587 then if I<4409797 then if I<4347150 then if I<4314111 then if I<4305040 then if I<4291522 then if I<4290245 then H="GetAttribute"b=x[l[9]]H=b[H]I=16633163 g="CurrentLocation"H=H(b,g)b="Temple of Time"E=H~=b j=E else s=6.72995281219 I=x[l[1]]j="CFrame"r=D[j]j="new"J=r[j]S=5343.5537109375 j=-290.73767089844 r={J(j,s,S)}n=I(o(r))I=12007480 end else if I<4300605 then n="_G"I=D[n]n="StartDungeon"J=G[1]r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="JoinDungeon"r=J I[n]=r n="SaveSettings"I=D[n]J=nil n=I()n={}I=D["4yO5K9SWBbcCgQ"]else k="Name"C=S[k]P="Fruit"k="find"k=C[k]I=818584 k=k(C,P)Y=k end end else if I<4309777 then if I<4308093 then Ky[375]="Cake Guard"Ky[380]="NameQuest"Ky[378]="Mon"Ky[388]=.288177818 D[Ky[378]]=Ky[375]Ky[378]=2 Ky[389]=6.9301187e-08 Ky[379]="LevelQuest"D[Ky[379]]=Ky[378]Ky[379]="CakeQuest1"Ky[387]=-8.80302053e-08 D[Ky[380]]=Ky[379]Ky[394]=.957576931 Ky[380]="Cake Guard"Ky[381]="NameMon"D[Ky[381]]=Ky[380]Ky[383]="CFrame"Ky[382]=D[Ky[383]]Ky[384]=37.7982254 Ky[383]="new"Ky[392]=-0.288177818 Ky[385]=-12028.7295 Ky[390]=1 Ky[393]=-5.2032135e-08 Ky[381]=Ky[382][Ky[383]]Ky[391]=7.51931211e-08 Ky[386]=.957576931 I=7654952 Ky[383]=-2021.32007 Ky[382]=Ky[381](Ky[383],Ky[384],Ky[385],Ky[386],Ky[387],Ky[388],Ky[389],Ky[390],Ky[391],Ky[392],Ky[393],Ky[394])Ky[384]="CFrame"Ky[381]="CFrameQuest"D[Ky[381]]=Ky[382]Ky[383]=D[Ky[384]]Ky[386]=-12244.581054688 Ky[384]="new"Ky[381]=Ky[383][Ky[384]]Ky[385]=43.773197174072 Ky[384]=-1598.3070068359 Ky[383]=Ky[381](Ky[384],Ky[385],Ky[386])Ky[381]="CFrameMon"D[Ky[381]]=Ky[383]else I=x[l[1]]j="CFrame"r=D[j]j="new"s=211.16171264648 J=r[j]S=-427.54049682617 j=424.12698364258 r={J(j,s,S)}n=I(o(r))I=12007480 end else I=8263554 end end else if I<4334004 then if I<4317880 then if I<4316162 then J="task"n=D[J]J="wait"I=n[J]J=2 n=I(J)I=n and 10554985 or 3519810 else b="CFrame"E=D[b]H=0 I=12305438 b="new"n=E[b]q="_G"F=D[q]q="FarmDistace"b=0 z=F[q]g=-z E=n(b,H,g)n="Pos"D[n]=E end else if I<4320932 then n={}I=D["qpuWUxR4ovjN"]else I=S I=5360156 J=s end end else if I<4342104 then if I<4338203 then j="Relic"r="CheckItemPlayer"I=D[r]r=I(j)I=r and 1007223 or 15165468 else I=D["ZkMETestnGos9"]n={}end else C="math"Y=n n=D[C]k="table"C="random"I=n[C]C=Q()E="table"x[C]=I n=D[k]k="concat"I=n[k]d=I e=D[E]P=e k=I I=e and 4034246 or 4007837 end end end else if I<4383949 then if I<4374310 then if I<4366352 then if I<4359676 then I=x[l[1]]j="CFrame"r=D[j]S=-89.096557617188 j="new"J=r[j]j=28561.271484375 s=14890.55078125 r={J(j,s,S)}n=I(o(r))I=12007480 else Ky[465]="NameMon"Ky[462]="Mon"Ky[459]="Reef Bandit"I=7654952 Ky[464]="NameQuest"Ky[468]=-2083.03516 Ky[463]="LevelQuest"Ky[471]=-0.0461204648 D[Ky[462]]=Ky[459]Ky[462]=1 D[Ky[463]]=Ky[462]Ky[467]="CFrame"Ky[475]=.0440727882 Ky[477]=.0430636741 Ky[463]="SubmergedQuest1"Ky[476]=-0.0230813865 Ky[473]=-0.0451571345 D[Ky[464]]=Ky[463]Ky[474]=.998007238 Ky[469]=9177.33691 Ky[478]=-0.998805642 Ky[464]="Reef Bandit"D[Ky[465]]=Ky[464]Ky[470]=-0.998713255 Ky[466]=D[Ky[467]]Ky[467]="new"Ky[465]=Ky[466][Ky[467]]Ky[467]=10943.0811 Ky[472]=.021090759 Ky[466]=Ky[465](Ky[467],Ky[468],Ky[469],Ky[470],Ky[471],Ky[472],Ky[473],Ky[474],Ky[475],Ky[476],Ky[477],Ky[478])Ky[465]="CFrameMon"Ky[469]=-2087.7214355469 Ky[468]="CFrame"D[Ky[465]]=Ky[466]Ky[467]=D[Ky[468]]Ky[468]="new"Ky[465]=Ky[467][Ky[468]]Ky[468]=10780.107421875 Ky[470]=9261.865234375 Ky[467]=Ky[465](Ky[468],Ky[469],Ky[470])Ky[465]="CFrameQuest"D[Ky[465]]=Ky[467]end else if I<4369951 then Ky[3]=not sy I=10112002 Ky[1]=Ky[3]else I=10640440 end end else if I<4380810 then if I<4379177 then Ky[228]="Mon"I=6121480 Ky[231]="NameMon"Ky[225]="Sea Soldier"D[Ky[228]]=Ky[225]Ky[228]=1 Ky[240]=1 Ky[229]="LevelQuest"Ky[242]=.13915664 Ky[236]=.990270376 Ky[233]="CFrame"Ky[239]=0 D[Ky[229]]=Ky[228]Ky[229]="ForgottenQuest"Ky[230]="NameQuest"D[Ky[230]]=Ky[229]Ky[235]=-10142.8193 Ky[238]=-0.13915664 Ky[243]=0 Ky[230]="Sea Soldier"D[Ky[231]]=Ky[230]Ky[234]=235.544281 Ky[232]=D[Ky[233]]Ky[233]="new"Ky[231]=Ky[232][Ky[233]]Ky[233]=-3054.44458 Ky[241]=-0 Ky[244]=.990270376 Ky[237]=-0 Ky[232]=Ky[231](Ky[233],Ky[234],Ky[235],Ky[236],Ky[237],Ky[238],Ky[239],Ky[240],Ky[241],Ky[242],Ky[243],Ky[244])Ky[231]="CFrameQuest"D[Ky[231]]=Ky[232]Ky[234]="CFrame"Ky[233]=D[Ky[234]]Ky[234]="new"Ky[231]=Ky[233][Ky[234]]Ky[234]=-3028.2236328125 Ky[236]=-9775.4267578125 Ky[235]=64.674514770508 Ky[233]=Ky[231](Ky[234],Ky[235],Ky[236])Ky[231]="CFrameMon"D[Ky[231]]=Ky[233]else E=x[l[8]]H="workspace"b="MapStash"e=E[b]E="Temple of Time"j=e[E]e="Parent"b=D[H]H="Map"E=b[H]I=11149333 j[e]=E end else Ky[297]="MyLevel"I=8155471 Ky[296]=D[Ky[297]]Ky[297]=1824 Ky[295]=Ky[296]<=Ky[297]Ky[291]=Ky[295]end end else if I<4395489 then if I<4389011 then if I<4386627 then I=3985963 P="ToolTip"k=S[P]P="Gun"C=k==P Y=C else n="Update"r="✅ Spawn"I=x[l[1]]J="Status Mirage Island:"n=I[n]n=n(I,J,r)I=14432819 end else I=10465828 Y=nil S=nil end else if I<4406159 then if I<4397344 then I=s and 10176865 or 8747000 else I=e I=j and 16227803 or 6354881 end else I=D["xmfTC0TFIvG7w0"]n={}end end end end else if I<4468581 then if I<4430132 then if I<4420267 then if I<4417095 then if I<4411898 then Ky[405]="MyLevel"Ky[404]=D[Ky[405]]Ky[405]=2349 Ky[403]=Ky[404]<=Ky[405]I=3662689 Ky[399]=Ky[403]else Ky[345]="MyLevel"Ky[344]=D[Ky[345]]Ky[345]=2074 Ky[343]=Ky[344]<=Ky[345]Ky[339]=Ky[343]I=12925124 end else if I<4417625 then Ky[459]="MyLevel"Ky[456]=I Ky[458]=D[Ky[459]]Ky[459]=2575 Ky[457]=Ky[458]>=Ky[459]Ky[453]=Ky[457]I=Ky[457]and 1403742 or 12648026 else n="clearFruitESP"I=D[n]n=I()I=2676608 end end else if I<4428064 then if I<4425240 then I=5335515 else Y="v"S=D[Y]Y="Humanoid"s=S[Y]S="Health"j=s[S]s=0 r=j<=s I=r and 5145369 or 13884370 J=r end else J="GetMobAlive"I=D[J]r=x[l[7]]J=I(r)I="v"D[I]=J r="v"I=D[r]I=I and 6184427 or 9060677 end end else if I<4455183 then if I<4441853 then if I<4436865 then F=x[l[3]]z=not F H=z I=13645349 else H="Humanoid"b=S[H]H="Health"E=b[H]I=13077697 b=0 e=E>b P=e end else if I<4447352 then I=n and 13239836 or 10366057 else S="hrp"I=x[l[1]]n=I(J)s=D[S]S="Position"j=s[S]S="Position"s=J[S]r=j-s j="Magnitude"n=r[j]r=5 I=n<=r I=I and 4478648 or 14721731 end end else if I<4463844 then if I<4457298 then I=2432233 else I=8894319 end else Ky[343]=6078.46533 Ky[341]="CFrame"Ky[336]="Mon"Ky[333]="Demonic Soul"Ky[339]="NameMon"Ky[342]=172.017181 Ky[338]="NameQuest"Ky[349]=0 Ky[346]=-1 D[Ky[336]]=Ky[333]Ky[337]="LevelQuest"Ky[347]=0 Ky[336]=1 D[Ky[337]]=Ky[336]Ky[337]="HauntedQuest2"D[Ky[338]]=Ky[337]Ky[345]=0 Ky[352]=0 Ky[338]="Demonic Soul"D[Ky[339]]=Ky[338]Ky[340]=D[Ky[341]]Ky[344]=0 Ky[350]=1 Ky[341]="new"Ky[339]=Ky[340][Ky[341]]Ky[341]=-9516.99316 Ky[348]=1 Ky[351]=0 Ky[340]=Ky[339](Ky[341],Ky[342],Ky[343],Ky[344],Ky[345],Ky[346],Ky[347],Ky[348],Ky[349],Ky[350],Ky[351],Ky[352])Ky[339]="CFrameQuest"D[Ky[339]]=Ky[340]Ky[342]="CFrame"I=7654952 Ky[344]=6158.9931640625 Ky[343]=172.10482788086 Ky[341]=D[Ky[342]]Ky[342]="new"Ky[339]=Ky[341][Ky[342]]Ky[342]=-9505.8720703125 Ky[341]=Ky[339](Ky[342],Ky[343],Ky[344])Ky[339]="CFrameMon"D[Ky[339]]=Ky[341]end end end else if I<4505669 then if I<4499891 then if I<4481741 then if I<4476154 then j="Remotes"r=x[l[1]]J=r[j]r="CommF_"j="1"n=J[r]J="InvokeServer"r="InfoLeviathan"J=n[J]J=J(n,r,j)n=5 I=J==n I=I and 2971088 or 14051609 else n="TravelToSubmergedIsland"I={n}r=I S="ReplicatedStorage"s="game"j=D[s]s="GetService"s=j[s]s=s(j,S)j="Modules"n=s[j]j="Net"I=n[j]n="FindFirstChild"j="RF/SubmarineWorkerSpeak"n=I[n]n=n(I,j)I="InvokeServer"I=n[I]s="unpack"j=D[s]s={j(r)}I=I(n,o(s))I=14721731 r=nil end else if I<4485517 then J=G[1]r="_G"n=D[r]r="Settings"I=n[r]n="PointStats"r=J I[n]=r n="SaveSettings"I=D[n]J=nil n=I()n={}I=D["XdWxI6XlWpag7U"]else k="v"j=I C=D[k]k="Humanoid"Y=C[k]C="Health"S=Y[C]Y=0 s=S<=Y r=s I=s and 1359654 or 13224468 end end else if I<4505510 then if I<4504701 then e=I E="IsA"E=Y[E]b="BasePart"E=E(Y,b)I=E and 9280738 or 8632238 d=E else Ky[306]="Mon"Ky[312]=331.488495 Ky[317]=0 Ky[309]="NameMon"Ky[303]="Mythological Pirate"Ky[307]="LevelQuest"D[Ky[306]]=Ky[303]Ky[306]=2 Ky[319]=-0 D[Ky[307]]=Ky[306]Ky[308]="NameQuest"Ky[311]="CFrame"Ky[307]="DeepForestIsland"Ky[315]=-0 Ky[314]=.707134247 Ky[316]=-0.707079291 Ky[322]=.707134247 Ky[318]=1 D[Ky[308]]=Ky[307]Ky[320]=.707079291 Ky[313]=-7625.40137 Ky[308]="Mythological Pirate"D[Ky[309]]=Ky[308]Ky[310]=D[Ky[311]]Ky[311]="new"Ky[309]=Ky[310][Ky[311]]Ky[321]=0 Ky[311]=-13234.04 Ky[310]=Ky[309](Ky[311],Ky[312],Ky[313],Ky[314],Ky[315],Ky[316],Ky[317],Ky[318],Ky[319],Ky[320],Ky[321],Ky[322])Ky[309]="CFrameQuest"D[Ky[309]]=Ky[310]Ky[312]="CFrame"Ky[311]=D[Ky[312]]Ky[312]="new"Ky[314]=-6991.189453125 I=7654952 Ky[309]=Ky[311][Ky[312]]Ky[313]=501.08154296875 Ky[312]=-13680.607421875 Ky[311]=Ky[309](Ky[312],Ky[313],Ky[314])Ky[309]="CFrameMon"D[Ky[309]]=Ky[311]end else n="GetNpc"I=D[n]r="Legendary Sword Dealer"J={r}n=I(J)J="v"I="v"D[I]=n I=D[J]I=I and 3539369 or 8676700 end end else if I<4510935 then if I<4507493 then if I<4507235 then I=n and 14266746 or 14701712 else I=x[l[3]]n="Update"n=I[n]J="Status Elite Hunter:"r="✅️ Spawn"n=n(I,J,r)I=4882245 end else Ky[195]="Ship Engineer"Ky[203]="CFrame"Ky[206]=32779.96875 Ky[204]=125.092171 I=6121480 Ky[198]="Mon"Ky[200]="NameQuest"Ky[199]="LevelQuest"D[Ky[198]]=Ky[195]Ky[198]=2 Ky[205]=32911.6016 D[Ky[199]]=Ky[198]Ky[201]="NameMon"Ky[199]="ShipQuest1"D[Ky[200]]=Ky[199]Ky[200]="Ship Engineer"D[Ky[201]]=Ky[200]Ky[202]=D[Ky[203]]Ky[203]="new"Ky[201]=Ky[202][Ky[203]]Ky[203]=1037.80127 Ky[202]=Ky[201](Ky[203],Ky[204],Ky[205])Ky[201]="CFrameQuest"D[Ky[201]]=Ky[202]Ky[204]="CFrame"Ky[203]=D[Ky[204]]Ky[204]="new"Ky[201]=Ky[203][Ky[204]]Ky[204]=919.47863769531 Ky[205]=43.544013977051 Ky[203]=Ky[201](Ky[204],Ky[205],Ky[206])Ky[201]="CFrameMon"D[Ky[201]]=Ky[203]end else if I<4522078 then if I<4518060 then jy=4198.7846679688 ty="Mon"ly="Desert Officer"xy="NameMon"ny="NameQuest"Zy="LevelQuest"Qy="CFrame"D[ty]=ly ty=2 D[Zy]=ty Zy="DesertQuest"D[ny]=Zy cy=4051.2016601563 ny="Desert Officer"D[xy]=ny Jy=D[Qy]Qy="new"xy=Jy[Qy]ry=9.4238529205322 Qy=928.87567138672 Jy=xy(Qy,ry,jy)xy="CFrameQuest"ry="CFrame"D[xy]=Jy Qy=D[ry]ry="new"xy=Qy[ry]ry=1521.5589599609 jy=14.719701766968 I=15652541 Qy=xy(ry,jy,cy)xy="CFrameMon"D[xy]=Qy else H="Type"e=I b=k[H]H="Accessory"E=b==H I=E and 12935239 or 10547269 d=E end else Ky[100]=I Ky[102]="getrenv"Ky[101]=D[Ky[102]]Ky[99]=Ky[101]I=Ky[101]and 3022990 or 15645362 end end end end end else if I<4662647 then if I<4571548 then if I<4537069 then if I<4528454 then if I<4526254 then if I<4523022 then s=x[l[4]]S="FishReplicated"j=s[S]s="FishingRequest"J=j[s]k="CFrame"s="StartCasting"j="InvokeServer"j=J[j]j=j(J,s)s="task"j=D[s]s="wait"J=j[s]s=.5 I=12509942 j=J(s)S="FishReplicated"s=x[l[4]]j=s[S]s="FishingRequest"J=j[s]C=x[l[5]]s="CastLineAtLocation"Y=C[k]j="InvokeServer"C="Position"j=J[j]S=Y[C]C=true Y=100 j=j(J,s,S,Y,C)s="task"S="FishReplicated"j=D[s]s="wait"J=j[s]s=.1 j=J(s)s=x[l[4]]j=s[S]s="FishingRequest"J=j[s]j="InvokeServer"j=J[j]S=1 s="Catching"j=j(J,s,S)S="FishReplicated"s="task"j=D[s]s="wait"J=j[s]s=.6 j=J(s)s=x[l[4]]j=s[S]s="FishingRequest"S=1 J=j[s]s="Catch"j="InvokeServer"j=J[j]j=j(J,s,S)else Ky[493]=9614.3935546875 Ky[486]="Mon"Ky[492]=-1992.4481201172 Ky[488]="NameQuest"Ky[489]="NameMon"Ky[483]="Grand Devotee"Ky[487]="LevelQuest"D[Ky[486]]=Ky[483]Ky[486]=2 D[Ky[487]]=Ky[486]Ky[487]="SubmergedQuest3"D[Ky[488]]=Ky[487]Ky[488]="Grand Devotee"D[Ky[489]]=Ky[488]Ky[494]=9808.705078125 I=7654952 Ky[491]="CFrame"Ky[490]=D[Ky[491]]Ky[491]="new"Ky[489]=Ky[490][Ky[491]]Ky[491]=9635.8701171875 Ky[490]=Ky[489](Ky[491],Ky[492],Ky[493])Ky[492]="CFrame"Ky[489]="CFrameQuest"D[Ky[489]]=Ky[490]Ky[491]=D[Ky[492]]Ky[492]="new"Ky[489]=Ky[491][Ky[492]]Ky[492]=9591.0546875 Ky[493]=-1993.4742431641 Ky[491]=Ky[489](Ky[492],Ky[493],Ky[494])Ky[489]="CFrameMon"D[Ky[489]]=Ky[491]end else if I<4526901 then C=x[l[1]]k="FindFirstChild"k=C[k]Y=I P="Cake Prince"k=k(C,P)I=k and 14017424 or 14731394 S=k else I=n and 4505521 or 2191265 end end else if I<4535721 then if I<4531429 then C=I J=s d="Name"P=S[d]d="Blank Buddy"k=P~=d Y=k I=k and 10476083 or 16149763 else n="ipairs"I=D[n]j=x[l[1]]s={I(j)}J=s[2]n=s[1]j=n I=14741510 r=s[3]end else s="SkyMoon"j=D[s]s="MoonTextureId"I=j[s]n={I}I=D["fvttPKTZo8qhWv"]end end else if I<4551643 then if I<4542322 then if I<4541653 then s="_G"S=r J=nil I=D["H93DQbN74Pueq"]d="tostring"j=D[s]s="EyesCount"j[s]=S j=x[l[1]]C=D[d]s="Update"S="Status Eyes Tyrant:"s=j[s]d=C(r)C=" Eyes"r=nil n={}Y=d..C s=s(j,S,Y)else J=nil n={}I=D["DTSY6wNy1BOaB"]end else if I<4544551 then Y=I P="Name"s=j d="SelectBoss"k=S[P]P=D[d]C=k==P n=C I=C and 10790209 or 3430686 else I=Y and 3836418 or 14517763 end end else if I<4567800 then if I<4556990 then Y="Status Cake Prince:"I=7370982 S="Update"C="0/500"s=x[l[2]]S=s[S]S=S(s,Y,C)S="CakeReadySpawn"s=true D[S]=s else x[j]=Ry I=Ky[1]Ky[1]=x[j]I=Ky[1]and 552774 or 14946154 end else H="_G"E="task"e=D[E]E="wait"j=e[E]E=1.1 e=j(E)b=D[H]H="StopTween"e=I E=b[H]j=E I=E and 1510801 or 14681507 end end end else if I<4619461 then if I<4597504 then if I<4582837 then if I<4580972 then r=s I=S I=1359654 else I=10204574 end else if I<4595103 then I=9816103 else s="task"n=D[s]s="spawn"I=n[s]s=u(16187399,{l[1]})n=I(s)I=D["21rLhIi1UnSCGB"]n={}end end else if I<4613727 then if I<4608079 then r="_G"J=D[r]r="HopElite"I=J[r]I=I and 10864785 or 14543346 else e=I s=C b=x[l[2]]E=k~=b I=E and 128338 or 16256381 d=E end else n="_G"I=D[n]J=G[1]n="Bone"r=J I[n]=r r="_G"n=D[r]s="_G"r="Settings"I=n[r]n="StartBoneNek"r=J I[n]=r n="SaveSettings"J=nil I=D[n]n=I()n="StopTween"I=D[n]j=D[s]s="Bone"r=j[s]n=I(r)n={}I=D["JVzWanrgirKt2j"]end end else if I<4640892 then if I<4637677 then if I<4626371 then J=G[1]r=J n="_G"I=D[n]n="HopElite"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="HopElite"I[n]=r n="SaveSettings"I=D[n]n=I()I=D["Agdu7A5eQ7tAH"]J=nil n={}else r=x[l[1]]j="Map"n=r[j]r="WaterBase-Plane"S=80 I=n[r]n="Size"s="Vector3"Y=1000 j=D[s]s="new"r=j[s]s=1000 j=r(s,S,Y)I[n]=j I=8561668 end else S="Beautiful Pirate"s="CheckHasQuest"I=D[s]s=I(S)I=s and 4239295 or 11634789 end else if I<4656017 then if I<4644130 then I=Ky[396]I=Ky[393]and 14944015 or 2837398 else r=nil J=nil n={J,r}I=D["mcYxCNdfFTl61W"]end else S,k=Y(s,S)I=S and 9489371 or 13498254 end end end end else if I<4754375 then if I<4700101 then if I<4679711 then if I<4673345 then if I<4665102 then g="Name"H=b[g]E=e I=H==k I=I and 11480813 or 13202956 else n="pairs"I=D[n]S="workspace"s=D[S]S="Enemies"j=s[S]S="GetChildren"S=j[S]s={S(j)}j={I(o(s))}I=10272290 r=j[3]n=j[1]J=j[2]j=n end else if I<4673625 then Ky[171]="MyLevel"Ky[170]=D[Ky[171]]Ky[171]=1124 Ky[169]=Ky[170]<=Ky[171]I=1769487 Ky[165]=Ky[169]else I=5075435 end end else if I<4689530 then if I<4685419 then J="task"n=D[J]J="wait"I=n[J]J=3 n=I(J)I=n and 16323663 or 15621975 else C=nil k=nil I=7430083 end else n="pairs"I=D[n]j=x[l[1]]S="GetPlayers"S=j[S]s={S(j)}j={I(o(s))}r=j[3]n=j[1]J=j[2]j=n I=1925326 end end else if I<4715363 then if I<4710896 then if I<4701380 then I=C and 8145673 or 5535777 else s=c(s)I=11396858 end else P=k b=x[l[5]]E=d~=b e=E I=E and 9176709 or 597272 end else if I<4743193 then if I<4725296 then Ry="Mon"sy="Snowman"D[Ry]=sy Ky[8]=-1647.4649658203 Ky[1]="LevelQuest"Ry=2 Ky[6]=78.314002990723 D[Ky[1]]=Ry Ky[1]="SnowQuest"Ky[2]="NameQuest"D[Ky[2]]=Ky[1]Ky[2]="Snowman"Ky[3]="NameMon"Ky[7]=-1307.2435302734 D[Ky[3]]=Ky[2]Ky[5]="CFrame"Ky[4]=D[Ky[5]]Ky[5]="new"Ky[3]=Ky[4][Ky[5]]Ky[5]=1396.1287841797 Ky[4]=Ky[3](Ky[5],Ky[6],Ky[7])Ky[3]="CFrameQuest"Ky[6]="CFrame"D[Ky[3]]=Ky[4]Ky[7]=113.75559234619 Ky[5]=D[Ky[6]]Ky[6]="new"Ky[3]=Ky[5][Ky[6]]I=15652541 Ky[6]=1149.2111816406 Ky[5]=Ky[3](Ky[6],Ky[7],Ky[8])Ky[3]="CFrameMon"D[Ky[3]]=Ky[5]else e="UseNormalClick"e=J[e]d={e(J,j,r,C)}n={o(d)}I=D["y4V2AquXug7RG"]end else I=15868186 k="Handle"C="FindFirstChild"C=S[C]C=C(S,k)Y=C end end end else if I<4808923 then if I<4774522 then if I<4759409 then if I<4756114 then S="SendHitsToServer"s=r[S]n=s I=9847118 else I=14312685 end else if I<4767212 then Ky[17]={}Ky[15]=Ky[17]I=9383309 else n="_G"J=G[1]I=D[n]r=J n="SelectBuff"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J J=nil n="ChooseBuff"I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["9Tjucos9eG60"]end end else if I<4804243 then if I<4781247 then Ky[369]="MyLevel"Ky[366]=I Ky[368]=D[Ky[369]]Ky[369]=2150 Ky[367]=Ky[368]>=Ky[369]Ky[363]=Ky[367]I=Ky[367]and 4894051 or 2578446 else S=I C="writefile"Y=D[C]I=Y and 9770677 or 8630589 s=Y end else r=I P="_G"S=D[P]P="AutoFarmNearest"s=S[P]j=not s J=j I=j and 7048428 or 7105492 end end else if I<4811800 then if I<4811318 then if I<4809175 then I=z b=g I=13893110 else b=H I=g I=3704102 end else r="❌ Not Spawn"n="Update"J="Status Frozen Dimension:"I=x[l[1]]n=I[n]n=n(I,J,r)I=13244182 end else if I<4815110 then if I<4812207 then I=6059939 else j="_G"r=D[j]j="StopElite"J=r[j]n=J I=J and 2463860 or 12148045 end else P="FogDestroy"C=D[P]I=5430164 P="Destroy"P=C[P]P=P(C)end end end end end end else if I<5024016 then if I<4930031 then if I<4885934 then if I<4854006 then if I<4837507 then if I<4827848 then if I<4822278 then H=250 b=e<=H E=b I=11080364 else I=Ky[110]Ky[111]=I I=Ky[106]and 15848768 or 2569937 Ky[110]=Ky[106]end else if I<4832781 then g="Character"H=d[g]g="HumanoidRootPart"b=H[g]H="Position"g="Position"E=b[H]H=x[l[2]]b=H[g]e=E-b E="Unit"I=e[E]E="LeftClickRemote"e=I I=j[E]b="FireServer"b=I[b]E={b(I,e,s)}n={o(E)}I=D["rAw79GN22WuY"]else k="CheckLightingLayers"r=S C=D[k]k="FindFirstChild"P="FogDestroy"k=C[k]k=k(C,Y)C="FogDestroy"D[C]=k C=D[P]I=C and 4818130 or 5430164 end end else if I<4847619 then if I<4844168 then I=x[l[3]]I=I and 1053938 or 8857944 else k="_G"S="task"s=D[S]S="wait"I=s[S]S=.2 Y="v"s=I(S)s="KillMobAlive"P="v"I=D[s]S=D[Y]C=D[k]k="Auto_Rainbow_Haki"Y=C[k]s=I(S,Y)k=D[P]P="Humanoid"C=k[P]k="Health"Y=C[k]C=0 S=Y<=C I=S and 13990733 or 15827280 s=S end else e=125.09869384766 S="Cursed Ship"E=32852.84375 s=S d="CFrame"P=D[d]d="new"k=P[d]d=923.21612548828 P=k(d,e,E)b=32852 r=P e="Vector3"d=D[e]e="new"E=125 k=d[e]e=923 d=k(e,E,b)I=13734230 j=d end end else if I<4872499 then if I<4859399 then if I<4855918 then d="Windowq"P=D[d]d="Content"k=P[d]P="TopFrame"C=k[P]I=10749063 P="Task_1"k="FindFirstChild"k=C[k]k=k(C,P)S=k else J="_G"n=D[J]J="ActiveRV4"I=n[J]I=I and 3649007 or 13270777 end else if I<4863157 then I=12484677 else ry="Mon"xy="Snow Bandit"jy="LevelQuest"I=15652541 D[ry]=xy Ky[1]=-1307.2435302734 ry=1 cy="NameQuest"Ry=78.314002990723 sy="NameMon"D[jy]=ry jy="SnowQuest"D[cy]=jy cy="Snow Bandit"D[sy]=cy my="CFrame"uy=D[my]my="new"sy=uy[my]my=1396.1287841797 uy=sy(my,Ry,Ky[1])Ry="CFrame"sy="CFrameQuest"Ky[2]=-1461.4978027344 D[sy]=uy my=D[Ry]Ky[1]=114.66304779053 Ry="new"sy=my[Ry]Ry=1389.3843994141 my=sy(Ry,Ky[1],Ky[2])sy="CFrameMon"D[sy]=my end end else if I<4881382 then if I<4880074 then n="print"I=D[n]J="love u"n=I(J)J=h(12597723,{})n="pcall"I=D[n]n=I(J)n="pcall"I=D[n]J=u(14104861,{})n=I(J)I={}J=I I=13108866 else I=D["otqk2BvpmGDv"]n={}end else n={}I=D["znBzya9GQ8nT"]end end end else if I<4896278 then if I<4892194 then if I<4888873 then if I<4888805 then S=2 r=x[l[1]]s=1 j=r(s,S)r=1 J=j==r I=J and 10062538 or 13687055 n=J else Y="GetDestroyMob"S=D[Y]Y=S()I=Y and 4396547 or 2420408 s=Y end else if I<4889300 then I=D["i8Pkk9dhLGfb"]n={}else j="game"r=D[j]j="Workspace"J=r[j]r="_WorldOrigin"n=J[r]J="Locations"I=n[J]J="Frozen Dimension"n="FindFirstChild"n=I[n]n=n(I,J)I=n and 6799667 or 4811769 end end else if I<4893917 then if I<4892613 then I=9244831 else I=183022 end else I=2578446 Ky[369]="MyLevel"Ky[368]=D[Ky[369]]Ky[369]=2199 Ky[367]=Ky[368]<=Ky[369]Ky[363]=Ky[367]end end else if I<4914619 then if I<4904542 then if I<4898884 then r,S=j(J,r)I=r and 12181663 or 8338757 else I=D["kT29Q98xzZMKVk"]n={}end else I=12853415 k=nil end else if I<4927920 then if I<4924727 then I=Ky[96]I=Ky[93]and 11735351 or 9279537 else S="workspace"r=I s=D[S]S="Map"j=s[S]s="FindFirstChild"s=j[s]S="TikiOutpost"s=s(j,S)I=s and 9796969 or 13745597 J=s end else I=b I=6561559 d=E end end end end else if I<4978901 then if I<4950070 then if I<4946147 then if I<4937718 then if I<4934071 then k=I n=s I=s and 9618306 or 4189615 else n={}I=D["sr6FW0UWgoof5b"]end else if I<4944421 then J=G[1]n="SelectPlayer"I=J J=nil D[n]=I n={}I=D["VqMWjyOXrDj2"]else I=10873105 end end else if I<4948670 then if I<4946302 then I=s I=j and 7288053 or 10738491 else I=14650044 end else n="wait"I=D[n]J=.2 n=I(J)I=n and 7249507 or 15421850 end end else if I<4975228 then if I<4966285 then if I<4964917 then I=x[l[4]]r={}s="v"j=D[s]J=I(r,j)I=2386595 else n={}I=D["Kevj8kaKRA48h"]end else if I<4972184 then n="_G"I=D[n]n="QuestAccept"J=G[1]r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="Quest"I[n]=r n="SaveSettings"I=D[n]n=I()n={}J=nil I=D["uWqoC2DppRFD"]else I=Ky[474]I=Ky[471]and 6481077 or 3652122 end end else if I<4978203 then if I<4975446 then E=I H="Character"b=C[H]I=b and 14249201 or 14232967 e=b else Ky[363]="MyLevel"Ky[360]=I Ky[362]=D[Ky[363]]Ky[363]=2125 Ky[361]=Ky[362]>=Ky[363]I=Ky[361]and 10640950 or 11226398 Ky[357]=Ky[361]end else k=nil I=7300657 end end end else if I<5006704 then if I<4995123 then if I<4990578 then if I<4980610 then r=x[l[1]]j="AutoClick"n=r[j]I=not n I=I and 12332419 or 15616231 else Ky[300]=I Ky[303]="MyLevel"Ky[302]=D[Ky[303]]Ky[303]=1825 Ky[301]=Ky[302]>=Ky[303]I=Ky[301]and 5839037 or 7664348 Ky[297]=Ky[301]end else if I<4993123 then I=12974348 else s="Name"j=J[s]s="AccessoryRenderer"r=j==s n=r I=6427823 end end else if I<5004528 then if I<4996869 then H="_G"b=D[H]I=8820699 H="TweenFruits"E=b[H]e=not E P=e else d="Name"I=10941837 P=Y[d]d="AccessoryRenderer"k=P==d C=k end else P="CheckItemPlayer"d="Sweet Chalice"C=I k=D[P]P=k(d)Y=P I=P and 5536324 or 9359596 end end else if I<5020498 then if I<5014751 then if I<5008488 then e="CFrame"d=D[e]g="_G"e="new"n=d[e]H=D[g]I=10898059 g="FarmDistace"b=H[g]e=0 E=0 d=n(e,E,b)n="Pos"D[n]=d else I=12636811 end else j="Remotes"J=G[1]r=x[l[1]]n=r[j]S="CFrame"r="CommF_"Y="Vector3"k=0 I=n[r]r="requestEntrance"n="InvokeServer"n=I[n]n=n(I,r,J)r="task"C=50 n=D[r]r="wait"I=n[r]r=.6 n=I(r)I=x[l[2]]s=x[l[2]]J=nil j=s[S]S=D[Y]n="CFrame"Y="new"s=S[Y]Y=0 S=s(Y,C,k)r=j+S I[n]=r r="task"n=D[r]r="wait"I=n[r]r=.5 n=I(r)n={}I=D["9SnJKDJVY5kX84"]end else if I<5022096 then if I<5020877 then J=G[1]j=I k="ComboDebounce"C="tick"Y=D[C]C=Y()Y=J[k]S=C-Y Y=.4 s=S<=Y I=s and 2558819 or 9836804 r=s else I=14701712 end else n="World2"I=D[n]I=I and 107189 or 650495 end end end end end else if I<5154194 then if I<5082894 then if I<5054165 then if I<5036664 then if I<5030915 then if I<5024211 then C="Type"Y=D[C]C="Horizontal"n=Y==C I=n and 11966716 or 1501350 else I=6316792 end else if I<5032701 then n={}I=D["UBh5f3JtKlfPq"]else oy=x[Ny]ty=Gy I=6642650 Gy=nil v=ly oy[v]=ty v=nil end end else if I<5049714 then if I<5046225 then I=b I=12970327 j=E else I="Cancel"I=j[I]I=I(j)I=7377485 end else I=580722 j="World2"r=D[j]J=r end end else if I<5074276 then if I<5073060 then if I<5066408 then I=5185123 else n={}I=D["2Uhn5703fb7nj"]end else if I<5074226 then I=n and 2891350 or 7583076 else z="table"g=D[z]F="StorageKey"b=I z="find"H=g[z]z=k[F]g=H(J,z)E=g I=g and 11481284 or 13861489 end end else if I<5081575 then if I<5075621 then I=R(2405126,{s})F={I()}I=D["Zyipw7xRrFTw"]n={o(F)}else I=5104444 end else I=16545426 end end end else if I<5113330 then if I<5104266 then if I<5097427 then if I<5088910 then Ky[9]="MyLevel"Ky[8]=D[Ky[9]]Ky[9]=149 Ky[7]=Ky[8]<=Ky[9]Ky[3]=Ky[7]I=6379142 else Ky[487]="MyLevel"Ky[486]=D[Ky[487]]Ky[487]=2700 Ky[483]=Ky[486]>=Ky[487]I=Ky[483]and 4525750 or 7654952 end else if I<5102141 then my="table"I=6178973 uy=D[my]my="unpack"sy=uy[my]jy=sy else I=D["qrpI6IyrfxCo"]n={}end end else if I<5111438 then if I<5107056 then J="task"n=D[J]J="wait"I=n[J]J=3 n=I(J)I=n and 7288120 or 14983470 else I=2706514 S=nil s=nil end else I=Ky[117]Ky[118]=I Ky[120]="setupvalue"Ky[119]=D[Ky[120]]Ky[117]=Ky[119]I=Ky[119]and 12595550 or 9729445 end end else if I<5143258 then if I<5132451 then if I<5126509 then n={}J=nil I=D["kKH1IoB85qbW5A"]else I=14226040 end else I="IsA"n="Tool"J=G[1]I=J[I]I=I(J,n)I=I and 16060811 or 13466297 end else if I<5147513 then if I<5145700 then I=J and 446823 or 889372 else s,C=S(j,s)I=s and 2198589 or 2480112 end else J=G[1]r=J n="_G"I=D[n]n="HopIfAdminJoin"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="HopAdminJoin"I[n]=r n="SaveSettings"J=nil I=D[n]n=I()I=D["lGx5WQo1pNAK"]n={}end end end end else if I<5219806 then if I<5178604 then if I<5175405 then if I<5165393 then if I<5160243 then k="FindFirstChild"C=x[l[1]]k=C[k]Y=I P="Dough King"k=k(C,P)I=k and 16066849 or 9226260 S=k else S="unpack"I=2 s="MousePos"n=D[s]j[I]=n I=x[l[3]]s=D[S]S={s(j)}n={I(o(S))}I=D["uhXWuszH6LTPI"]n={o(n)}end else if I<5167549 then d="MyLevel"P=D[d]d=14 I=12465918 k=P<=d s=k else I=Ky[438]I=Ky[435]and 77702 or 9978584 end end else if I<5176797 then if I<5176380 then Ky[35],Ky[36]=Ky[33](Ky[34],Ky[35])I=Ky[35]and 13861284 or 11163096 else n="wait"I=D[n]J=.1 n=I(J)I=n and 13639786 or 16773223 end else I=69219 r="World3"J=D[r]n=J end end else if I<5201540 then if I<5187705 then if I<5181552 then I=D["z2vQYyiuBLlmZj"]n={}else J="task"n=D[J]J="wait"I=n[J]J=5 n=I(J)I=n and 15132844 or 4965760 end else I=Ky[120]I=Ky[117]and 2728909 or 11934852 end else if I<5219067 then if I<5205840 then s="Pirate Millionaire"S="Pistol Billionaire"C="CFrame"j={s;S}s="MobMaterialFarm"D[s]=j e=6050.3217 Y=D[C]C="new"S=Y[C]k=110.5868 P=5746.4404 C=-245.4286 Y=S(C,k,P)k="CFrame"d=5658.6059 C=D[k]k="new"S=C[k]P=113.9412 k=-536.2742 C=S(k,P,d)P="CFrame"d=137.0741 E=6193.3466 I=7266434 k=D[P]P="new"S=k[P]P=-681.9965 k=S(P,d,e)d="CFrame"P=D[d]d="new"e=169.3129 S=P[d]d=-186.7041 P={S(d,e,E)}S="PosMobMaterial"s={Y;C,k;o(P)}D[S]=s else V="_G"i=D[V]p=I V="FarmSeaBeastSea2"a=i[V]q=a F=I I=a and 14582017 or 1311988 end else I=j I=r and 11990743 or 8135703 end end end else if I<5243649 then if I<5230864 then if I<5225862 then if I<5223279 then n="GetMobAlive"I=D[n]J=x[l[3]]n=I(J)J="v"I="v"D[I]=n I=D[J]I=I and 6268964 or 15660510 else I=Ky[114]I=Ky[111]and 2875073 or 1059300 end else if I<5227105 then S,Y=j(s,S)I=S and 10844449 or 14853162 else S="_G"s=D[S]S="SelectMob"j=s[S]r=#j j=0 J=r>j I=J and 13268125 or 16292997 n=J end end else if I<5240472 then if I<5234046 then r="EquipWeapon"I=D[r]j="Torch"r=I(j)s="Remotes"j=x[l[3]]r=j[s]j="CommF_"I=r[j]j="ProQuestProgress"r="InvokeServer"s="DestroyTorch"r=I[r]r=r(I,j,s)j=1 r="wait"I=D[r]r=I(j)I=5013596 else I=n and 11398641 or 10489791 end else j="Windowq"I=D[j]j="FindFirstChild"Y="Windowq"s="Title_1"j=I[j]C="Content"j=j(I,s)I="titQ"D[I]=j S=D[Y]Y="FindFirstChild"Y=S[Y]Y=Y(S,C)I=Y and 10393145 or 7151699 s=Y end end else if I<5254261 then if I<5247704 then if I<5245075 then I=n and 15750088 or 3584411 else r="_G"J=D[r]r="ChonDao"n=J[r]J="Flamingo Mansion"I=n==J I=I and 8238927 or 6382159 end else e="Button"d=Y[e]H=21 e="Color"P=d[e]b=125 E="Color3"e=D[E]E="fromRGB"d=e[E]E=58 e=d(E,b,H)I=9254254 k=P~=e C=k end else if I<5258526 then if I<5256412 then n={}I=D["8xDVyizI74m3"]else I=Ky[444]I=Ky[441]and 16353191 or 9199153 end else g=105.96620941162 k="Temple of Time"b="CFrame"s=k E=D[b]I=13734230 H=14896.55078125 b="new"e=E[b]b=28604.103515625 E=e(b,H,g)H="Vector3"g=14896.55078125 r=E b=D[H]H="new"e=b[H]z=105.96620941162 H=28604.103515625 b=e(H,g,z)j=b end end end end end end end else if I<5779704 then if I<5502792 then if I<5407635 then if I<5336175 then if I<5315930 then if I<5288487 then if I<5282705 then if I<5266599 then e="Submerged Island"j=Y==e I=j and 3594703 or 5833176 else q="CFrame"F=D[q]i="_G"q="new"n=F[q]a=D[i]i="FarmDistace"p=a[i]I=15886542 q=-p p=0 a=0 F=n(q,p,a)n="Pos"D[n]=F end else if I<5283753 then I=Ky[426]I=Ky[423]and 10622298 or 3214958 else I=5369358 end end else if I<5314946 then if I<5302132 then n="require"I=D[n]j=x[l[1]]s="Economy"r=j[s]j="ItemId"J=r[j]n={I(J)}I=D["cYwMnxkK57pOa"]n={o(n)}else J="task"n=D[J]J="wait"I=n[J]J=.5 n=I(J)I=n and 9527999 or 7635301 end else r="MobDestroy"I=D["1iZbFRzxJQ4c"]J=D[r]n={J}end end else if I<5328006 then if I<5316609 then if I<5316054 then j="_G"n="UnEquipWeapon"I=D[n]s="Position"r=D[j]j="SelectWeapon"J=r[j]n=I(J)S="CFrameQuest"r="CFrameQuest"I=x[l[1]]J=D[r]n=I(J)j=x[l[2]]r=j[s]s=D[S]S="Position"j=s[S]J=r-j r="Magnitude"n=J[r]J=2 I=n<=J I=I and 1065091 or 12114109 else I=x[l[4]]r=x[l[3]]Y="This metatable is locked."J=I(r)I="_G"S="__metatable"D[I]=J I=x[l[5]]n={}s="_G"j=D[s]s={[S]=Y}r=I(j,s)I=D["ku419ihsFaqhO"]end else if I<5321163 then C=x[l[1]]P="CurrentLocation"k="GetAttribute"k=C[k]I=15489634 k=k(C,P)C="Underwater City"Y=k==C n=Y else r="RodFishing"J=D[r]I=J and 14100078 or 10736426 end end else if I<5334450 then if I<5329480 then J="_G"n=D[J]J="TpDao"I=n[J]I=I and 1549407 or 10619583 else k="IsA"k=Y[k]S=s P="Tool"k=k(Y,P)I=k and 996314 or 10729518 C=k end else I=6035888 end end end else if I<5390407 then if I<5365308 then if I<5358198 then if I<5341182 then Ky[273]="MyLevel"Ky[272]=D[Ky[273]]Ky[273]=1699 Ky[271]=Ky[272]<=Ky[273]Ky[267]=Ky[271]I=432498 else C=S e="ItemId"d="getDataFromId"P=x[l[3]]I=P[d]d=k[e]P=I(d)I="unwrap"I=P[I]I=I(P)P=I d=P I=P and 13879115 or 14185675 end else if I<5359764 then J=j I=s I=11895528 else I=j I=J and 1776273 or 15301904 end end else if I<5389506 then if I<5373213 then k="task"C=D[k]k="wait"P="CFrame"I=C[k]E="_G"k=.2 C=I(k)I=x[l[2]]k=S[P]C=I(k)P="GetMobAlive"k=D[P]e=D[E]E="SelectMob"d=e[E]P=k(d)C=P I=P and 1902441 or 3097710 else n=P I=d I=9608248 end else J=nil I=10184030 end end else if I<5401250 then if I<5400929 then if I<5394233 then x[j]=Ky[11]I=Ky[12]I=12612158 else I=13507162 end else Y,k=s(S,Y)I=Y and 9085747 or 12556484 end else if I<5405860 then if I<5402411 then I=4370570 else Ky[279]="MyLevel"Ky[278]=D[Ky[279]]Ky[279]=1700 Ky[276]=I Ky[277]=Ky[278]>=Ky[279]Ky[273]=Ky[277]I=Ky[277]and 10468677 or 8964386 end else n="firesignal"C="SpinnerWindow"I=D[n]Y=x[l[1]]S=Y[C]Y="AboveSpinner"s=S[Y]S="Navigation"j=s[S]s="CloseButton"r=j[s]j="Activated"J=r[j]n=I(J)I=11747720 end end end end else if I<5465884 then if I<5446068 then if I<5431205 then if I<5417311 then if I<5415066 then I=4370570 else n="_G"I=D[n]n="ChonDao"J=G[1]r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="Island"J=nil I[n]=r n="SaveSettings"I=D[n]n=I()I=D["Ux4YkLckVuoH1"]n={}end else if I<5425768 then I=8745409 else Y=nil I=16085491 r=nil end end else if I<5434283 then if I<5432454 then r="task"j="v"J=D[r]r="wait"I=J[r]r=.2 S="_G"J=I(r)J="KillMobAlive"I=D[J]r=D[j]s=D[S]S="Cake"j=s[S]J=I(r,j)s="GetAttribute"S="CurrentLocation"j=x[l[2]]s=j[s]s=s(j,S)j="Dimensional Shift"r=s~=j J=r I=r and 15780342 or 4496750 else j="Lighting"r=D[j]j="WaitForChild"S=2 s="FantasySky"j=r[j]j=j(r,s,S)I=10256840 J=j end else I=true n={I}I=D["wqTaoLwTsXJR"]end end else if I<5448670 then if I<5447320 then if I<5446999 then Qy,ry=xy(Jy,Qy)I=Qy and 8137885 or 8072605 else d="Name"J=s C=I P=S[d]d="PropHitboxPlaceholder"k=P==d I=k and 2218721 or 11273372 Y=k end else if I<5447876 then I=1 r=r+I I=4930083 else J=x[l[4]]S="HasNearMob"s=D[S]j={}r=J(j,s)I=4808004 end end else if I<5456442 then if I<5449162 then I=x[l[1]]j="CFrame"r=D[j]j="new"J=r[j]j=-16571.857421875 Y="workspace"s=527.79504394531 S=405.89807128906 r={J(j,s,S)}n=I(o(r))r=2 n=1 J="InitiateTeleport"S=D[Y]Y="Map"s=S[Y]S="FindFirstChild"Y="Boat Castle"S=s[S]S=S(s,Y)s="MapTeleportC"j=S[s]I={[n]=J;[r]=j}s="ReplicatedStorage"J=I j="game"r=D[j]j="GetService"j=r[j]j=j(r,s)r="Modules"n=j[r]j="unpack"r="Net"I=n[r]n="FindFirstChild"n=I[n]r="RF/BoatCastleTeleporters"n=n(I,r)r=D[j]j={r(J)}J=nil I="InvokeServer"I=n[I]I=I(n,o(j))I=12007480 else I=D["n3YAJuuOOvtUee"]n={}end else I=10456347 end end end else if I<5486668 then if I<5478605 then if I<5472563 then if I<5470150 then n="pairs"I=D[n]S="GetChildren"j=x[l[1]]S=j[S]s={S(j)}j={I(o(s))}J=j[2]r=j[3]n=j[1]j=n I=2997416 else Y="ToolTip"S=s[Y]I=7422822 n=S end else if I<5475389 then s="Cookie Crafter"j="CheckHasQuest"r=D[j]j=r(s)I=j and 5965999 or 16407932 J=j else n=C I=k I=13276446 end end else if I<5485132 then if I<5481188 then g="Character"H=k[g]g="HumanoidRootPart"b=H[g]H="Position"E=b[H]g="Position"H=x[l[1]]b=H[g]e=E-b E="Magnitude"d=e[E]e=d<=r I=e and 1224989 or 11100204 else z="Value"g=C[z]I=4929482 z=1 H=g>=z E=H end else r="TAP"Y="Players"J=G[1]j=2 n=1 I={[n]=r,[j]=J}S="game"r=I s=D[S]S="GetService"S=s[S]S=S(s,Y)s="LocalPlayer"j=S[s]s="Character"J=nil n=j[s]j="FindFirstChild"j=n[j]s="Skull Guitar"j=j(n,s)n="RemoteEvent"I=j[n]n="FireServer"s="unpack"n=I[n]j=D[s]s={j(r)}r=nil n=n(I,o(s))n={}I=D["FlSLIVv3uMSq"]end end else if I<5495252 then if I<5494025 then if I<5487585 then I=Dy I=X and 7860423 or 6647989 else J=x[l[2]]r="Remotes"n=J[r]J="CommF_"r="2"I=n[J]J="MysteriousMan"n="InvokeServer"n=I[n]n=n(I,J,r)J=.2 n="wait"I=D[n]n=I(J)I=5817881 end else Ky[339]="MyLevel"I=4088300 Ky[338]=D[Ky[339]]Ky[339]=2049 Ky[337]=Ky[338]<=Ky[339]Ky[333]=Ky[337]end else if I<5496503 then if I<5495929 then I=Ky[318]I=Ky[315]and 15973305 or 12842044 else Ky[387]="MyLevel"I=10851106 Ky[386]=D[Ky[387]]Ky[387]=2274 Ky[385]=Ky[386]<=Ky[387]Ky[381]=Ky[385]end else I=Y I=n and 16720882 or 10218539 end end end end end else if I<5651014 then if I<5585119 then if I<5543956 then if I<5523933 then if I<5512921 then if I<5510397 then I=false I=I and 11968099 or 5510387 else I=D["8DoNMpzd1v4y"]n={}end else if I<5515202 then I=10455811 else y=x[l[2]]Iy="Data"i=I U=y[Iy]y="Race"M=U[y]U="Value"L=M[U]M="Skypiea"V=L==M a=V I=V and 1288738 or 10764796 end end else if I<5538999 then if I<5536082 then k="task"C=D[k]k="wait"d="Button"I=C[k]k=.3 C=I(k)I=x[l[5]]P=Y[d]d="CFrame"k=P[d]E="Color3"e="Button"b=125 C=I(k)d=Y[e]H=21 e="Color"P=d[e]e=D[E]E="fromRGB"d=e[E]E=58 e=d(E,b,H)k=P==e I=k and 4700181 or 9374452 C=k else s=Y I=C I=348264 end else J=B(5230475,{l[1],l[2];l[3]})n="pcall"I=D[n]n=I(J)I=9454749 end end else if I<5577658 then if I<5554931 then if I<5548803 then I=11440502 else S=nil I=2253392 s=nil end else if I<5563009 then I=e I=13108932 P=d else I=k and 12175336 or 10178566 end end else if I<5581342 then if I<5580807 then I=8780611 else I=Ky[192]I=Ky[189]and 3091662 or 8461590 end else I=D["aHQHNAVeiWX21"]n={Y}end end end else if I<5620351 then if I<5612040 then if I<5601810 then if I<5590504 then I=513639 else k=5484.470703125 Y="CFrame"I=x[l[5]]S=D[Y]Y="new"s=S[Y]Y=-2834.7553710938 C=7.5970497131348 S={s(Y,C,k)}j=I(o(S))I=5828552 end else if I<5605835 then I=D["nk4OhBbpCid174"]n={}else r="_G"J=D[r]r="ChonDao"n=J[r]J="Port Town"I=n==J I=I and 4291510 or 15313166 end end else if I<5617420 then if I<5612769 then j="Moon4Full"r="CheckMoon"J=D[r]r=D[j]I=J==r I=I and 12147997 or 2242709 else I=12632181 end else Ky[409]=-12201.233398438 Ky[402]="Mon"Ky[399]="Chocolate Bar Battler"Ky[408]=29.876001358032 D[Ky[402]]=Ky[399]Ky[405]="NameMon"I=7654952 Ky[402]=2 Ky[404]="NameQuest"Ky[410]=-12463.162109375 Ky[403]="LevelQuest"D[Ky[403]]=Ky[402]Ky[403]="ChocQuest1"D[Ky[404]]=Ky[403]Ky[404]="Chocolate Bar Battler"D[Ky[405]]=Ky[404]Ky[407]="CFrame"Ky[406]=D[Ky[407]]Ky[407]="new"Ky[405]=Ky[406][Ky[407]]Ky[407]=233.22836303711 Ky[406]=Ky[405](Ky[407],Ky[408],Ky[409])Ky[408]="CFrame"Ky[405]="CFrameQuest"D[Ky[405]]=Ky[406]Ky[407]=D[Ky[408]]Ky[408]="new"Ky[405]=Ky[407][Ky[408]]Ky[409]=77.188095092773 Ky[408]=582.59057617188 Ky[407]=Ky[405](Ky[408],Ky[409],Ky[410])Ky[405]="CFrameMon"D[Ky[405]]=Ky[407]end end else if I<5630959 then if I<5623888 then if I<5620597 then J=nil I=D["RnTUMSOjLuqbfu"]n={}else I=13270777 end else I=4687651 end else if I<5648952 then if I<5644978 then r="InvokeServer"I=Y r=I[r]r=r(I,j,s,S)r="wait"I=D[r]j=1 r=I(j)I=14253898 else I=P I=n and 8932894 or 9435932 end else I=n and 5222870 or 1000873 end end end end else if I<5744935 then if I<5702598 then if I<5677249 then if I<5658444 then if I<5657908 then n=k r=n E="Character"e=C[E]E="HumanoidRootPart"d=e[E]e="Position"I=12644505 P=d[e]J=P else Ky[93]="pairs"Ky[91]=D[Ky[93]]Ky[98]="RaidsModule"Ky[97]=D[Ky[98]]Ky[98]="advancedRaids"Ky[96]=Ky[97][Ky[98]]I=8540122 Ky[97]={Ky[91](Ky[96])}Ky[95]=Ky[97][3]Ky[94]=Ky[97][2]Ky[93]=Ky[97][1]end else if I<5661567 then I=x[l[1]]n=I()n={}I=D["0P2tETYOOajOw"]else S=j d="table"e="Name"P=D[d]d="find"k=P[d]d=Y[e]P=k(J,d)I=P and 9751815 or 16481236 C=P end end else if I<5686502 then if I<5679827 then d=nil I=10241741 e=nil else V="Vampire"i={V}V="MobMaterialFarm"D[V]=i I=8810732 U="CFrame"M=D[U]U="new"L=M[U]U=-6015.9819 y=6.438 Iy=-1299.099 M={L(U,y,Iy)}L="PosMobMaterial"V={o(M)}D[L]=V end else r,S=j(J,r)I=r and 882846 or 9428348 end end else if I<5724923 then if I<5716727 then if I<5708790 then j="workspace"r=D[j]j="Enemies"s="SelectBoss"J=r[j]j=D[s]r="FindFirstChild"r=J[r]r=r(J,j)n=r I=r and 14799392 or 8038319 else my="loadstring"uy=D[my]cy=I sy=uy~=d jy=sy I=sy and 15540734 or 12507677 end else r=x[l[1]]s="IslandRaiding"j="GetAttribute"j=r[j]j=j(r,s)r=true J=j==r I=J and 1201847 or 12891515 n=J end else if I<5744237 then if I<5725582 then n="require"I=D[n]j="Shop"r=x[l[1]]J=r[j]n={I(J)}I=D["MA0Qt4v1bQfa"]n={o(n)}else I=Ky[462]I=Ky[459]and 4366347 or 6211855 end else n={}I=D["ZuaKlCFA8Flkxw"]end end end else if I<5769621 then if I<5757885 then if I<5747809 then if I<5746343 then J=G[1]j=G[3]r=G[2]I=x[l[1]]n=I()r=nil j=nil n={}I=D["AzztjIYNoXvnk"]J=nil else b="Beautiful Pirate"P=I E="CheckHasQuest"e=D[E]E=e(b)d=not E I=d and 862622 or 807674 k=d end else if I<5752424 then Ky[26]="Idled"Ky[25]=x[H]Ky[24]=Ky[25][Ky[26]]Ky[25]="Connect"Ky[26]=h(14963646,{Ky[21],ly})I=6744774 Ky[25]=Ky[24][Ky[25]]Ky[25]=Ky[25](Ky[24],Ky[26])else J="_G"n=D[J]J="CloseFruitsRandom"I=n[J]I=I and 8864257 or 9311245 end end else if I<5764307 then if I<5762789 then I=n and 5447628 or 4930083 else Y="_G"n="ipairs"I=D[n]S=D[Y]Y="Settings"s=S[Y]S="SelectStats"j=s[S]s={I(j)}J=s[2]r=s[3]n=s[1]I=12058298 j=n end else I=n and 10918864 or 10831885 end end else if I<5772450 then if I<5771374 then if I<5770573 then C="IsA"C=S[C]k="Tool"C=C(S,k)s=r Y=C I=C and 4386390 or 3985963 else I=9685826 end else p="IsAlive"q=x[l[5]]F=q[p]q=F(H)n=q I=q and 802171 or 4505871 end else if I<5779308 then if I<5774730 then I=16507127 else J="HttpService"n="game"I=D[n]n="GetService"n=I[n]n=n(I,J)J=Q()x[J]=n n="isfile"I=D[n]r=x[l[1]]n=I(r)I=n and 6928290 or 1712857 end else J="_G"n=D[J]J="TapKichHaiTac"I=n[J]I=I and 11215128 or 10184030 end end end end end end else if I<6076923 then if I<5968218 then if I<5848852 then if I<5820438 then if I<5805794 then if I<5796994 then if I<5783413 then I=16545426 else e="UseFruitM1"e=J[e]I=D["2sj5pG5WFi0FG"]d={e(J,r,s,k)}n={o(d)}end else if I<5801970 then Ky[231]="MyLevel"Ky[230]=D[Ky[231]]Ky[231]=1449 I=15192114 Ky[229]=Ky[230]<=Ky[231]Ky[225]=Ky[229]else I=P and 11552682 or 3567191 end end else if I<5817136 then if I<5812446 then E="_G"I=13363196 e=D[E]E="FarmDungeon"d=e[E]P=not d C=P else I=15972558 end else I=D["vsDpVLlXx19U"]n={}end end else if I<5836581 then if I<5828486 then if I<5825489 then I=n and 8087936 or 9285870 else n=J>=r I=n and 7743372 or 13507162 end else if I<5831890 then I=14512958 r=nil else b="Water"E=Y==b j=E e=I I=E and 11692601 or 4406051 end end else if I<5844953 then if I<5840559 then Ky[303]="MyLevel"I=7664348 Ky[302]=D[Ky[303]]Ky[303]=1849 Ky[301]=Ky[302]<=Ky[303]Ky[297]=Ky[301]else j="SkyMoon"r=D[j]j="MoonTextureId"I=r[j]n={I}I=D["aRZSjPDdwUJeV"]end else s="QUANTITY"I=x[l[1]]n="GetItems"n=I[n]j=x[l[2]]r=j[s]n=n(I,r)r=n n="pairs"I=D[n]S={I(r)}s=S[3]j=S[2]n=S[1]I=6194363 S=n end end end else if I<5908058 then if I<5877872 then if I<5860912 then if I<5859416 then I=6310363 else J=.1 n="wait"I=D[n]n=I(J)I=n and 13792044 or 8899549 end else if I<5861392 then S=32885.875 j="CFrame"I=x[l[1]]s=125.05712890625 r=D[j]j="new"J=r[j]j=923.40197753906 r={J(j,s,S)}n=I(o(r))I=12007480 else I=10034259 Ky[130]="getexecutorname"Ky[128]=D[Ky[130]]Ky[130]=Ky[128]()Ky[128]="executorName"D[Ky[128]]=Ky[130]end end else if I<5883834 then if I<5881957 then r="pairs"I=D[r]C="GetChildren"S=x[l[2]]C=S[C]Y={C(S)}S={I(o(Y))}r=S[1]j=S[2]I=13457945 s=S[3]else Y="POST"s=x[l[2]]C="Headers"d="application/json"j="Url"P="Content-Type"k={[P]=d}P="Body"S="Method"n={[j]=s;[S]=Y,[C]=k;[P]=J}I=r(n)I=13249253 end else q="DungeonTeleported"F=D[q]q="Pad"z=F[q]F="TeleporterBillboard"g=z[F]F="Status"z="FindFirstChild"z=g[z]z=z(g,F)I=8494942 b=z end end else if I<5915326 then if I<5912427 then if I<5910446 then d=3 n=C<d I=n and 5006921 or 2453936 else n="GetMoonInSea"r="CheckMoon"I=D[n]n=I()I="CheckMoon"j="Moon0"D[I]=n J=D[r]r=D[j]I=J==r I=I and 1655923 or 13960129 end else I=14823861 g=x[l[3]]H=not g E=H end else if I<5952466 then if I<5930300 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Great Tree"I=n==J I=I and 16179537 or 13629975 else y="_G"U=D[y]y="SelectMaterial"M=U[y]U="Mini Tusk"L=M==U I=L and 15397738 or 1547034 end else I=J and 4428132 or 914913 end end end end else if I<6029261 then if I<5997608 then if I<5987156 then if I<5975512 then if I<5973931 then I=Ky[432]I=Ky[429]and 2974506 or 11631406 else I=14817322 end else if I<5982347 then I=Ky[408]I=Ky[405]and 6072911 or 14949228 else r=nil J=nil I=13801779 end end else if I<5993116 then if I<5989550 then I=r n=J I=5765560 else j="ReplicatedStorage"r="game"J=D[r]r="GetService"r=J[r]r=r(J,j)J="Remotes"n=r[J]J="CommF_"I=n[J]J="TravelMain"n="InvokeServer"n=I[n]n=n(I,J)I=D["RqAxv8O1XfSpW"]n={}end else d="Beautiful Pirate"k="GetMobAlive"C=D[k]P={d}I=3831338 k=C(P)Y=not k S=Y end end else if I<6013440 then if I<6007044 then if I<6006338 then I=Ky[48]I=Ky[45]and 6793189 or 6375007 else I=10735592 j="workspace"r=D[j]j="GetAttribute"s="IsDungeonInstance"j=r[j]j=j(r,s)r=true J=j==r n=J end else if I<6009836 then Ky[16]=I Ky[10]="ExitMap"Ky[9]=u(683286,{Ky[5],V})Ky[8]=Q()x[Ky[8]]=Ky[9]Ky[19]="_G"Ky[9]=h(6437555,{H})D[Ky[10]]=Ky[9]Ky[10]="_G"Ky[9]=D[Ky[10]]Ky[10]="toposTween"Ky[18]=D[Ky[19]]Ky[19]="toposTween"Ky[17]=Ky[18][Ky[19]]Ky[15]=Ky[17]I=Ky[17]and 9383309 or 4765775 else n={}I=D["6YzTXI0L8RDeIx"]end end else if I<6020309 then if I<6015973 then Ky[105]="CommE"Ky[104]="CommF_"Ky[99]=x[Ky[98]]Ky[103]="Validator"Ky[102]=Ky[99](Ky[101],Ky[103])Ky[111]="workspace"Ky[108]="workspace"Ky[99]=x[Ky[98]]Ky[103]=Ky[99](Ky[101],Ky[104])Ky[107]="workspace"Ky[99]=x[Ky[98]]Ky[104]=Ky[99](Ky[101],Ky[105])Ky[109]="workspace"Ky[99]=x[Ky[98]]Ky[106]=D[Ky[107]]Ky[107]="ChestModels"Ky[105]=Ky[99](Ky[106],Ky[107])Ky[99]=x[Ky[98]]Ky[107]=D[Ky[108]]Ky[108]="_WorldOrigin"Ky[106]=Ky[99](Ky[107],Ky[108])Ky[99]=x[Ky[98]]Ky[108]=D[Ky[109]]Ky[109]="Characters"Ky[107]=Ky[99](Ky[108],Ky[109])Ky[110]="workspace"Ky[99]=Q()x[Ky[99]]=Ky[107]Ky[107]=x[Ky[98]]Ky[109]=D[Ky[110]]Ky[110]="Enemies"Ky[108]=Ky[107](Ky[109],Ky[110])Ky[107]=Q()x[Ky[107]]=Ky[108]Ky[108]=x[Ky[98]]Ky[110]=D[Ky[111]]Ky[111]="Map"Ky[109]=Ky[108](Ky[110],Ky[111])Ky[108]=Ky[106]Ky[110]=I I=Ky[106]and 3430183 or 4822982 else I=9577626 Ky[15]="MyLevel"Ky[14]=D[Ky[15]]Ky[15]=174 Ky[13]=Ky[14]<=Ky[15]Ky[9]=Ky[13]end else g=I I=d and 1689779 or 8522957 H=d end end end else if I<6059499 then if I<6049976 then if I<6037809 then if I<6035591 then I=14059307 else I=5032457 end else if I<6040496 then k=2 Y="tostring"S=D[Y]C=j[k]Y=S(C)S="true"s=Y~=S I=s and 15606514 or 2194794 n=s else s,S=r(j,s)I=s and 5447212 or 5315037 end end else if I<6056845 then if I<6050886 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Sky Island 3"I=n==J I=I and 12282462 or 13966246 else g="Transparency"H=C[g]g=0 b=H==g I=13902602 e=b end else I=D["62ekZYt6lgTU"]n={}end end else if I<6068079 then if I<6067615 then if I<6066456 then I=13706641 else Ky[76]="World3"Ky[75]=D[Ky[76]]I=Ky[75]and 7472279 or 16760217 end else Ky[255]="MyLevel"I=8791608 Ky[254]=D[Ky[255]]Ky[255]=1599 Ky[253]=Ky[254]<=Ky[255]Ky[249]=Ky[253]end else if I<6072777 then if I<6070485 then k=Y P=I I=Y and 4504447 or 10575825 else P="GetPadJoin"j=s e="DUNGEON_TELEPORTER"k=D[P]P="FindFirstChild"d=e..j P=k[P]P=P(k,d)d=I k="DungeonTeleported"D[k]=P E="DungeonTeleported"e=D[E]k=e I=e and 16723978 or 14099094 end else Ky[415]=-12774.502929688 Ky[409]="LevelQuest"Ky[408]="Mon"Ky[405]="Sweet Thief"Ky[410]="NameQuest"D[Ky[408]]=Ky[405]Ky[408]=1 D[Ky[409]]=Ky[408]Ky[409]="ChocQuest2"D[Ky[410]]=Ky[409]Ky[411]="NameMon"Ky[410]="Sweet Thief"Ky[413]="CFrame"D[Ky[411]]=Ky[410]Ky[414]=30.693693161011 Ky[412]=D[Ky[413]]Ky[413]="new"Ky[411]=Ky[412][Ky[413]]Ky[413]=150.50663757324 I=7654952 Ky[412]=Ky[411](Ky[413],Ky[414],Ky[415])Ky[414]="CFrame"Ky[411]="CFrameQuest"D[Ky[411]]=Ky[412]Ky[413]=D[Ky[414]]Ky[415]=76.058853149414 Ky[414]="new"Ky[416]=-12600.836914063 Ky[411]=Ky[413][Ky[414]]Ky[414]=165.1884765625 Ky[413]=Ky[411](Ky[414],Ky[415],Ky[416])Ky[411]="CFrameMon"D[Ky[411]]=Ky[413]end end end end end else if I<6227275 then if I<6174321 then if I<6127592 then if I<6116192 then if I<6104491 then if I<6092294 then I=r and 5842632 or 11625639 else J=G[1]n="_G"I=D[n]r=J n="Auto_Random_Bone"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="RanBone"r=J J=nil I[n]=r n="SaveSettings"I=D[n]n=I()I=D["rgRLVdnWfQIa"]n={}end else if I<6110020 then I=D["wayY86vXTotaE"]n={}else I=16616680 end end else if I<6123323 then if I<6120699 then e="Magma Ninja"d="Lava Pirate"b="CFrame"P={d;e}d="MobMaterialFarm"D[d]=P g=-4782.935 H=29.9576 E=D[b]b="new"z=-5833.987 e=E[b]b=-5211.198 E=e(b,H,g)H="CFrame"b=D[H]H="new"g=109.9083 e=b[H]H=-5503.383 b={e(H,g,z)}d={E;o(b)}e="PosMobMaterial"D[e]=d I=1196674 else I=425602 end else b="table"E=D[b]b="find"e=E[b]b=x[l[2]]H=x[P]E=e(b,H)I=E and 792088 or 5574122 end end else if I<6155136 then if I<6146472 then if I<6131140 then r="Go To Buy Spy"J="Status Spy Leviathan:"n="Update"I=x[l[2]]n=I[n]n=n(I,J,r)I=13418154 else J="_G"n=D[J]J="EspFruits"I=n[J]I=I and 14827155 or 4417902 end else if I<6149156 then P="Gun"I=9195647 Y=P else n=nil C="Water"r=nil j=nil Y=J~=C s=n S=I n=Y I=Y and 5316703 or 15489634 end end else if I<6164856 then if I<6162895 then Y="_G"I=15206892 S=D[Y]Y="Settings"s=S[Y]S="SelectStats"j=s[S]r=#j j=0 J=r>j n=J else e="SendHitsToServer"d=k[e]I=8148335 P=d end else I=e I=j and 8393963 or 15530056 end end end else if I<6194175 then if I<6183732 then if I<6181509 then if I<6177788 then n={}j=Q()s=Q()J=nil x[j]=n C="os"n=""x[s]=n Y=D[C]C="date"S=Y[C]C="!*t"Y=S(C)S="hour"n=Y[S]S=Q()x[S]=n Y="TPReturner"n=W(12664790,{s,j;S;l[1]})S=c(S)s=c(s)D[Y]=n n=h(1584499,{})r=nil I=D["fX3HiCx0moTdLp"]Y="Teleport"j=c(j)D[Y]=n Y="Teleport"n=D[Y]Y=n()n={}else I=cy I=jy and 14622268 or 15244804 Qy=jy end else if I<6183154 then j=nil r=nil J=nil n={}I=D["mSDGiU2TtGoS2A"]else n="Update"J="Status Prehistoric Island:"r="❌ Not Spawn"I=x[l[1]]n=I[n]n=n(I,J,r)I=13983813 end end else if I<6190252 then if I<6184329 then b=x[l[9]]H="GetAttribute"g="CurrentLocation"H=b[H]H=H(b,g)b="Cursed Ship"E=H~=b j=E I=15990176 else I=7399417 end else I=12007480 J=nil end end else if I<6202643 then if I<6198271 then if I<6194384 then s,C=S(j,s)I=s and 9084285 or 15158254 else Ny="Dragon Crew Warrior"Dy="CFrame"v="Dragon Crew Archer"A={v,Ny}ly=92.1815 v="MobMaterialFarm"D[v]=A X=D[Dy]Dy="new"Gy=-831.4082 Ny=X[Dy]Dy=6925.3666 X=Ny(Dy,ly,Gy)I=8810732 ly="CFrame"Dy=D[ly]ly="new"Ny=Dy[ly]Gy=522.2445 oy=277.1635 ly=6733.6049 Dy={Ny(ly,Gy,oy)}Ny="PosMobMaterial"v={X;o(Dy)}D[Ny]=v end else I=3656413 S=nil end else if I<6223069 then if I<6213188 then Ky[471]="MyLevel"Ky[468]=I Ky[470]=D[Ky[471]]Ky[471]=2625 Ky[469]=Ky[470]>=Ky[471]I=Ky[469]and 1809641 or 3351473 Ky[465]=Ky[469]else n=x[l[1]]J="DungeonReconnectionPrompt"I=n[J]J="Frame"n="FindFirstChild"n=I[n]n=n(I,J)I=n and 15079474 or 4582401 end else J=nil I=D["mYwNLixafiCNit"]n={}end end end end else if I<6277162 then if I<6263357 then if I<6240143 then if I<6234704 then if I<6231938 then I=x[l[1]]n=I()n={}I=D["HJUNaMYI5v0wvr"]else I=11058438 end else if I<6237059 then Ky[327]="NameMon"Ky[332]=0 Ky[329]="CFrame"Ky[324]="Mon"Ky[330]=141.215088 Ky[337]=-0 Ky[321]="Reborn Skeleton"D[Ky[324]]=Ky[321]Ky[324]=1 Ky[340]=0 Ky[326]="NameQuest"Ky[325]="LevelQuest"D[Ky[325]]=Ky[324]Ky[325]="HauntedQuest1"D[Ky[326]]=Ky[325]Ky[326]="Reborn Skeleton"Ky[334]=1 Ky[333]=0 Ky[331]=5566.09277 D[Ky[327]]=Ky[326]Ky[338]=-1 Ky[328]=D[Ky[329]]Ky[329]="new"Ky[339]=0 Ky[327]=Ky[328][Ky[329]]Ky[335]=0 Ky[329]=-9479.2168 Ky[336]=1 Ky[328]=Ky[327](Ky[329],Ky[330],Ky[331],Ky[332],Ky[333],Ky[334],Ky[335],Ky[336],Ky[337],Ky[338],Ky[339],Ky[340])Ky[327]="CFrameQuest"Ky[332]=6159.8618164063 Ky[330]="CFrame"D[Ky[327]]=Ky[328]Ky[329]=D[Ky[330]]Ky[331]=165.72299194336 Ky[330]="new"Ky[327]=Ky[329][Ky[330]]I=7654952 Ky[330]=-8763.7236328125 Ky[329]=Ky[327](Ky[330],Ky[331],Ky[332])Ky[327]="CFrameMon"D[Ky[327]]=Ky[329]else j,Y=s(r,j)I=j and 16137653 or 11548391 end end else if I<6260228 then if I<6258799 then j,S=J(r,j)I=j and 15262264 or 16704738 else S=I C=4 Y=J==C s=Y I=Y and 8282605 or 14770801 end else I=Ky[324]I=Ky[321]and 6234936 or 16598839 end end else if I<6269065 then if I<6267466 then if I<6266351 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Peanut Island"I=n==J I=I and 11064330 or 16252751 else J=j I=s I=5988365 end else I=6664603 end else if I<6274145 then if I<6271342 then I=D["iA7YaKaFC69Y"]n={}else r="_G"J=D[r]r="ChonDao"n=J[r]J="Forgotten Island"I=n==J I=I and 1092010 or 6807925 end else Y=k I=P I=11697223 end end end else if I<6308949 then if I<6304842 then if I<6291938 then if I<6286900 then z=not g I=13030701 n=z else C=not Y j=j+S r=j<=s r=C and r C=j>=s C=Y and C r=C or r C=3566148 I=r and C r=474153 I=I or r end else if I<6297439 then I=b I=16256381 d=E else C="_G"Y=D[C]C="AutoElitehunter"S=Y[C]s=not S I=3076505 r=s end end else if I<6308660 then if I<6305641 then r="_G"J=G[1]n=D[r]r="Settings"I=n[r]n="StopChest"r=J I[n]=r J=nil n="SaveSettings"I=D[n]n=I()n={}I=D["3h0pdtxChTh60c"]else I=9256125 end else n={}I=D["lvACbLWBp8JP"]end end else if I<6313407 then if I<6311366 then if I<6309994 then I=j and 9615418 or 13043962 else J="task"n=D[J]J="wait"I=n[J]J=1 n=I(J)I=n and 1843553 or 9132413 end else I=x[l[1]]J=x[l[2]]n="FireServer"n=I[n]n=n(I,J)n={}I=D["avOah4v8pgBh"]end else if I<6316337 then if I<6314321 then Ky[351]="MyLevel"Ky[350]=D[Ky[351]]Ky[351]=2099 Ky[349]=Ky[350]<=Ky[351]Ky[345]=Ky[349]I=3923563 else r="_G"J=D[r]r="ChonDao"n=J[r]J="MiniSky"I=n==J I=I and 11709797 or 5609500 end else I=4120372 end end end end end end end end else if I<7420677 then if I<6904210 then if I<6590156 then if I<6455772 then if I<6394241 then if I<6354377 then if I<6326094 then if I<6319890 then if I<6317171 then S,C=j(s,S)I=S and 4000500 or 4812136 else C="task"d=199.356781 Y=D[C]C="wait"I=Y[C]C=.1 e=-441.389252 Y=I(C)Y="AutoHaki"I=D[Y]Y=I()Y="EquipWeapon"P="_G"I=D[Y]k=D[P]P="SelectWeapon"C=k[P]P="CFrame"Y=I(C)I=x[l[2]]k=D[P]P="new"C=k[P]P=448.46756 k={C(P,d,e)}d="Humanoid"Y=I(o(k))P=S[d]d="Health"k=P[d]P=0 C=k<=P I=C and 3264953 or 12831924 Y=C end else if I<6322906 then n=x[l[1]]r="Saber"J=n(r)I=not J I=I and 7964832 or 9247531 else k=I E="CheckDestroy"e=D[E]E="Parent"d=e[E]P=not d I=P and 13363196 or 5810752 C=P end end else if I<6350883 then if I<6331431 then k="Parent"C=r[k]Y=not C S=I I=Y and 16695498 or 15293661 s=Y else Ky[168]="Mon"Ky[165]="Lab Subordinate"D[Ky[168]]=Ky[165]Ky[168]=1 Ky[169]="LevelQuest"Ky[175]=-4851.8383789063 D[Ky[169]]=Ky[168]Ky[170]="NameQuest"Ky[169]="IceSideQuest"Ky[174]=82.128692626953 D[Ky[170]]=Ky[169]Ky[170]="Lab Subordinate"I=6121480 Ky[173]="CFrame"Ky[171]="NameMon"D[Ky[171]]=Ky[170]Ky[172]=D[Ky[173]]Ky[173]="new"Ky[171]=Ky[172][Ky[173]]Ky[173]=-6229.7006835938 Ky[176]=-4523.7241210938 Ky[172]=Ky[171](Ky[173],Ky[174],Ky[175])Ky[174]="CFrame"Ky[171]="CFrameQuest"Ky[175]=82.135726928711 D[Ky[171]]=Ky[172]Ky[173]=D[Ky[174]]Ky[174]="new"Ky[171]=Ky[173][Ky[174]]Ky[174]=-5770.865234375 Ky[173]=Ky[171](Ky[174],Ky[175],Ky[176])Ky[171]="CFrameMon"D[Ky[171]]=Ky[173]end else n={}I=D["tHB1ti5tpb8QE"]end end else if I<6379204 then if I<6374903 then if I<6372998 then b="Cursed"e=I E=Y==b j=E I=E and 6184014 or 15990176 else I=14788704 end else if I<6377032 then Ky[57]="MyLevel"Ky[54]=I Ky[56]=D[Ky[57]]Ky[57]=325 Ky[55]=Ky[56]>=Ky[57]I=Ky[55]and 11588132 or 16507877 Ky[51]=Ky[55]else I=Ky[6]I=Ky[3]and 4002109 or 15746761 end end else if I<6387889 then if I<6383470 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Flamingo Room"I=n==J I=I and 8829326 or 8894451 else J=G[1]r=G[2]j=G[3]I="GetAllBladeHits"I=J[I]S="math"I=I(J,r,j)n=D[S]s=I S="huge"I=n[S]C=#s S=I n=nil k=C Y=n I=15081305 n=1 C=1 P=C C=0 d=P<C C=n-P end else I=Y s=S I=13483668 end end end else if I<6437161 then if I<6426875 then if I<6417209 then if I<6413400 then J="_G"n=D[J]J="FruitsNotifi"I=n[J]I=I and 16401837 or 14311688 else I=n and 6445803 or 14032924 end else if I<6424757 then I=e I=j and 12285571 or 9338965 else Y="SelectPlayer"j=x[l[3]]S=D[Y]s="FindFirstChild"s=j[s]s=s(j,S)S=I j=s I=s and 8546092 or 13555130 end end else if I<6431415 then if I<6429821 then I=n and 7758730 or 5114273 else g="v"H=D[g]g="Humanoid"b=H[g]H="Health"E=b[H]d=I b=0 e=E<=b I=e and 12902638 or 7404051 P=e end else J="task"n=D[J]J="wait"I=n[J]J=.2 n=I(J)I=n and 8061999 or 7736395 end end else if I<6445823 then if I<6445599 then if I<6439135 then J=G[1]n=nil I=J==n I=I and 10215127 or 6155017 else k=Y e=P~=r d=e I=e and 1833535 or 12988831 end else n="Destroy"I=x[l[1]]n=I[n]n=n(I)I=x[l[3]]I=I and 297163 or 15673730 end else if I<6450675 then if I<6447804 then S=x[l[1]]C="IslandRaiding"Y="GetAttribute"Y=S[Y]Y=Y(S,C)S=false s=Y==S I=s and 16273919 or 3612207 j=s else J=G[1]r="IsInitialized"n=x[l[1]]I=n[r]I=I and 1032857 or 7063724 end else j=I Y="_G"S=D[Y]Y="BuyUnlockHaki"s=S[Y]I=s and 2398951 or 2597865 r=s end end end end else if I<6525805 then if I<6483820 then if I<6476807 then if I<6459708 then if I<6455980 then I=6621482 else I=C S=Y I=883455 end else if I<6470691 then n="WaitForChild"S="GetChildren"J="PlayerScripts"I=x[l[1]]n=I[n]n=n(I,J)J=n n="ipairs"I=D[n]S=J[S]s={S(J)}S={I(o(s))}r=S[2]j=S[3]n=S[1]s=n I=3834883 else I=true n={I}I=D["VVvRbj993dK0"]end end else if I<6482573 then if I<6481888 then Ky[475]="LevelQuest"Ky[474]="Mon"Ky[471]="Sea Chanter"Ky[477]="NameMon"Ky[480]=-2086.1970214844 D[Ky[474]]=Ky[471]Ky[479]="CFrame"Ky[474]=1 Ky[476]="NameQuest"D[Ky[475]]=Ky[474]Ky[475]="SubmergedQuest2"D[Ky[476]]=Ky[475]Ky[476]="Sea Chanter"D[Ky[477]]=Ky[476]Ky[478]=D[Ky[479]]Ky[481]=10032.196289063 Ky[479]="new"Ky[477]=Ky[478][Ky[479]]Ky[479]=10883.587890625 Ky[478]=Ky[477](Ky[479],Ky[480],Ky[481])Ky[477]="CFrameQuest"D[Ky[477]]=Ky[478]I=7654952 Ky[480]="CFrame"Ky[479]=D[Ky[480]]Ky[481]=-2077.6257324219 Ky[480]="new"Ky[477]=Ky[479][Ky[480]]Ky[482]=10079.962890625 Ky[480]=10647.606445313 Ky[479]=Ky[477](Ky[480],Ky[481],Ky[482])Ky[477]="CFrameMon"D[Ky[477]]=Ky[479]else Zy=xy I=Jy I=11262819 end else J="CheckHasQuest"r="Demonic Soul"n=D[J]J=n(r)I=not J I=I and 8758325 or 5514572 end end else if I<6513817 then if I<6492527 then if I<6490456 then n="_G"J=G[1]r=J I=D[n]n="AutoYama"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J J=nil n="Yama"I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["F8QToO3ch022D"]else n="_G"J=G[1]I=D[n]r=J n="AuraIsland"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="AuraKillIsland"r=J J=nil I[n]=r n="SaveSettings"I=D[n]n=I()I=D["2fCGmEIZS5qkY"]n={}end else if I<6504705 then k,d=Y(C,k)I=k and 3828329 or 4158074 else j=false J=true I=x[l[2]]n="SendKeyEvent"r="Y"S="game"s=D[S]n=I[n]n=n(I,J,r,j,s)J="task"r="Y"n=D[J]J="wait"I=n[J]S="game"j=false J=.2 n=I(J)J=false n="SendKeyEvent"I=x[l[2]]n=I[n]s=D[S]n=n(I,J,r,j,s)I=15423675 end end else if I<6521734 then if I<6519718 then I=5535777 else I=S I=9606120 r=s end else S="task"s=D[S]S="wait"I=s[S]S=.1 s=I(S)k="_G"s="KillMobAlive"Y="CheckDestroy"I=D[s]S=D[Y]C=D[k]e="CheckDestroy"k="FarmDungeon"Y=C[k]s=I(S,Y)d=D[e]e="HumanoidRootPart"P=d[e]d="Position"k=P[d]d=x[l[1]]e="Position"P=d[e]C=k-P k="Magnitude"Y=C[k]C=600 S=Y>C s=S I=S and 13483668 or 8155995 end end end else if I<6562464 then if I<6553160 then if I<6546974 then if I<6532751 then P="Sword"k=S==P I=k and 1640312 or 2539714 else I=x[l[5]]J="Handle"n="FindFirstChild"n=I[n]n=n(I,J)J=n I=J and 3252076 or 3766066 end else if I<6550313 then I=9263542 Y=nil k=nil C=nil else J="_G"n=D[J]J="TpPlayer"I=n[J]I=I and 14212365 or 1357994 end end else if I<6560444 then if I<6554084 then J=j I=s I=7048428 else Ky[396]=I Ky[399]="MyLevel"Ky[398]=D[Ky[399]]Ky[399]=2300 Ky[397]=Ky[398]>=Ky[399]I=Ky[397]and 14740958 or 4644064 Ky[393]=Ky[397]end else P=d I=e I=3710777 end end else if I<6577982 then if I<6568253 then if I<6564296 then e=I H="_G"b=D[H]H="DragonHunter"E=b[H]d=E I=E and 14072547 or 784952 else I=x[l[1]]n=I()n={}I=D["OwQf0DLMOcqm"]end else g="FindFirstChild"H=I z="HumanoidRootPart"g=P[g]g=g(P,z)I=g and 7070714 or 13893110 b=g end else if I<6588424 then if I<6582222 then jy="type"ry=D[jy]Jy=I jy=x[P]Qy=ry~=jy I=Qy and 6482171 or 1354651 xy=Qy else Ky[219]="MyLevel"Ky[218]=D[Ky[219]]Ky[219]=1374 I=3474524 Ky[217]=Ky[218]<=Ky[219]Ky[213]=Ky[217]end else I=false n={I}I=D["rP5jNBdAUTZXx"]end end end end end else if I<6758440 then if I<6649359 then if I<6632350 then if I<6608181 then if I<6595357 then if I<6593514 then g="OriginalName"H="StorageKey"b=k[H]H="GetAttribute"I=602673 H=J[H]H=H(J,g)E=b==H d=E else n=J I=r I=11035953 end else if I<6602442 then I=7690221 S="CheckBossSelect"s=D[S]Y="HumanoidRootPart"S="FindFirstChild"S=s[S]S=S(s,Y)J=S else I=Ky[222]I=Ky[219]and 1972299 or 11918934 end end else if I<6623260 then if I<6620538 then b="IsA"E=I b=C[b]H="BasePart"b=b(C,H)e=b I=b and 6052873 or 13902602 else I=11107963 s=nil S=nil end else J={Z(1,o(G))}I=D["jFp09ACtwXmr"]n={o(J)}end end else if I<6642393 then if I<6635494 then if I<6634138 then n="pcall"I=D[n]J=u(2455263,{l[1];l[2];l[3],l[4]})n=I(J)I=13660240 else I=5303912 end else if I<6637641 then Dy=g I=14820485 else Ky[99]="MyLevel"Ky[98]=D[Ky[99]]Ky[99]=649 I=4923453 Ky[97]=Ky[98]<=Ky[99]Ky[93]=Ky[97]end end else if I<6644684 then if I<6642442 then P=d I=e I=d and 8148335 or 6164745 else ly,Gy=X(Dy,ly)I=ly and 5033744 or 16281259 end else Dy="os"oy="debug"ly="io"I=15633092 Gy="file"X={Dy,ly;Gy;oy}ly="ipairs"Dy=D[ly]ty={Dy(X)}Gy=ty[2]ly=ty[1]oy=ty[3]end end end else if I<6708586 then if I<6662290 then if I<6652764 then if I<6651721 then I=false n={I}I=D["I4yXGmFj8Xmn"]else r="World2"J=D[r]I=5820843 n=J end else if I<6653464 then J="task"n=D[J]J="wait"I=n[J]J=3 n=I(J)I=n and 12784925 or 14504333 else I=ty I=ly and 4516787 or 16655154 end end else if I<6702634 then if I<6665421 then r="task"J=D[r]j="v"Y="v"r="wait"I=J[r]r=.2 J=I(r)J="KillMobAlive"I=D[J]S="_G"r=D[j]s=D[S]S="Bone"j=s[S]J=I(r,j)S=D[Y]Y="HumanoidRootPart"s=S[Y]S="Position"j=s[S]S=x[l[2]]Y="Position"s=S[Y]r=j-s j="Magnitude"J=r[j]r=50 I=J<=r I=I and 4955178 or 2386595 else Ky[240]="World3"Ky[237]=D[Ky[240]]I=Ky[237]and 8996623 or 425602 end else I=b I=14072547 d=E end end else if I<6742908 then if I<6741740 then if I<6723043 then n="GetNpc"r="Legendary Sword Dealer"J={r}I=D[n]n=I(J)I="v"J="v"D[I]=n I=D[J]I=I and 3101423 or 9955987 else n={}I=D["V8flBk2a6Si1X"]end else r=I Y="Parent"S=x[l[1]]s=S[Y]j=not s J=j I=j and 7526238 or 13273502 end else if I<6746009 then if I<6744208 then j,Y=s(r,j)I=j and 2441742 or 15312413 else Ky[25]="SendWebhook"Ky[30]="No Key"Ky[24]=f(11723990,{})Ky[36]=0 Ky[27]="game"Ky[35]=0 D[Ky[25]]=Ky[24]Ky[25]="loadstring"Ky[29]="HttpGet"Ky[31]="ScriptFolder"Ky[28]=[==[

























local a=cloneref or(function(...)return...end)

local b=delfolder or deletefolder
local c=delfile or deletefile
local d=makefolder
local e=writefile
local f=readfile

local g=setmetatable({},{
__index=function(g,h)
rawset(g,h,a(game:GetService(h)))
return rawget(g,h)
end
})

local h=g.MarketplaceService
local i=g.UserInputService
local j=g.TweenService
local k=g.HttpService
local l=g.RunService
local m=g.Players

local n=l.Heartbeat

local o=m.LocalPlayer
local p=o:GetMouse()

local q=(gethui or function()return g.CoreGui end)()

local r={
Darker={
Colors={
Background=ColorSequence.new{
ColorSequenceKeypoint.new(0.00,Color3.fromRGB(25,25,25)),
ColorSequenceKeypoint.new(0.50,Color3.fromRGB(32.5,32.5,32.5)),
ColorSequenceKeypoint.new(1.00,Color3.fromRGB(25,25,25))
},
Primary=Color3.fromRGB(88,101,242),
OnPrimary=Color3.fromRGB(61,67,135),
ScrollBar=Color3.fromRGB(1,76,105),
Stroke=Color3.fromRGB(45,45,45),

Error=Color3.fromRGB(255,102,102),
Icons=Color3.fromRGB(232,233,235),

JoinButton=Color3.fromRGB(37,128,69),
Link=Color3.fromRGB(40,150,255),

Dialog={
Background=Color3.fromRGB(28,28,28)
},
Buttons={
Holding=Color3.fromRGB(34,34,34),
Default=Color3.fromRGB(28,28,30)
},
Border={
Holding=Color3.fromRGB(60,60,60),
Default=Color3.fromRGB(38,38,38),
},
Text={
Default=Color3.fromRGB(255,255,255),
Dark=Color3.fromRGB(200,200,200),
Darker=Color3.fromRGB(175,175,175),
},
Slider={
SliderBar=Color3.fromRGB(1,76,105),
SliderNumber=Color3.fromRGB(232,233,235),
},
Dropdown={
Holder=Color3.fromRGB(30,30,30),
}
},
Icons={
Error="rbxassetid://10709752996",
Button="rbxassetid://10709791437",
Close="rbxassetid://10747384394",
TextBox="rbxassetid://15637081879",
Search="rbxassetid://10734943674",
Keybind="rbxassetid://10734982144",
Dropdown={
Open="rbxassetid://10709791523",
Close="rbxassetid://10709790948"
}
},
Font={
Normal=Enum.Font.BuilderSans,
Medium=Enum.Font.BuilderSansMedium,
Bold=Enum.Font.BuilderSansBold,
ExtraBold=Enum.Font.BuilderSansExtraBold,
SliderValue=Enum.Font.FredokaOne
},
BackgroundTransparency=0.03
}
}

for s,t in r do
t.Name=s
table.freeze(t)
end

local s={
Information={
Version="v2.0.1",
GitHubOwner="tlredz"
},
Default={
Theme="Darker",
UISize=UDim2.fromOffset(550,380),
TabSize=160
},

Themes=r,

Connections={},
Options={},
Tabs={}
}

s.Info=s.Information
s.Save=s.Default

local t=workspace.CurrentCamera.ViewportSize local u=function(

u, v, w)
table.insert(s.Connections,u[w or"Connect"](u,v))end


local v={}
v.__index=v local w=function(

w, x)
for y in x:gmatch"[^%.]+"do
w=w[y]
end

return w end local x=function(


x, y, z, A)
if not A then
A=s.CurrentTheme
end

x[y]=w(A,if type(z)=="function"then z()else z)end local y=function(


y, z, A)
for B,C in A do
x(z,B,C,y)
end end local z=function(


z, A)
if d then
local B=z:split"/"
B[#B]=nil

local C=table.concat(B,"/")

if C~=""and(isfolder==nil or not isfolder(C))then
d(C)
end
end

e(z,A)end


local A=false

local B={
MAX_SCALE=1.6,
MIN_SCALE=0.6,

TEXTBOX={
PLACEHOLDER_TEXT="Input"
}
}

function v:add(C,D)
self.Descendants[D]=C

if self.IS_RENDERING then
y(s.CurrentTheme,C,D)
end
end

function v:update()
if self.IS_RENDERING and not self.UPDATED_OBJECTS then
local C=s.CurrentTheme
self.UPDATED_OBJECTS=true

for D,E in self.Descendants do
local F=typeof(E)
if F=="table"then E:update()continue end

y(C,E,D)
end
end
end

function v:destroy()
local C=self.Parent and table.find(self.Parent.Descendants)

if C then
table.remove(self.Parent.Descendants,C)
end

table.clear(self.Descendants)
setmetatable(self,nil)
end

function v:changeRendering(C)
if self.IS_RENDERING~=C then
self.IS_RENDERING=C
self.UPDATED_OBJECTS=false
end
end

function v:new()
local C=setmetatable({
IS_RENDERING=true,
UPDATED_OBJECTS=false,
Descendants={},
Parent=self.Descendants~=nil and self or nil
},v)

if self.Descendants then
table.insert(self.Descendants,C)
end

return C
end

local C=v:new()

local D,E={}do
local F={}

local G={}do
G.ElementsTable={
Corner=function(H)
return E("UICorner",{
CornerRadius=H or UDim.new(0,8)
})
end,
Stroke=function(H,I)
return E("UIStroke",{
Color=H or Color3.fromRGB(60,60,60),
Thickness=I or 1
})
end,
Image=function(H)
return E("ImageLabel",{
Image=H or"",
BackgroundTransparency=1,
Size=UDim2.fromScale(1,1)
})
end,
Button=function()
return E("TextButton",{
Text="",
Size=UDim2.fromScale(1,1),
AutoButtonColor=false
})
end,
Padding=function(H,I,J,K)
return E("UIPadding",{
PaddingLeft=H or UDim.new(0,10),
PaddingRight=I or UDim.new(0,10),
PaddingTop=J or UDim.new(0,10),
PaddingBottom=K or UDim.new(0,10)
})
end,
ListLayout=function(H)
return E("UIListLayout",{
Padding=H or UDim.new(0,5)
})
end,
Text=function(H)
return E("TextLabel",{
BackgroundTransparency=1,
Text=H or""
})
end,
Gradient=function(H)
return E("UIGradient",{
Color=H
})
end
}

function G:Create(H,I,...)
local J=self.ElementsTable[I]

if J then
local K=J(...)
K.Parent=H
return K
end
end
end

local H={}

function H:Childs(I)
for J=1,#I do
I[J].Parent=self
end
end

function H:Elements(I)
for J,K in pairs(I)do
if type(K)=="table"then
D.SetProperties(G:Create(self,J),K)
else
G:Create(self,J,K)
end
end
end

function H:ThemeTag(I)
local J=I.OBJECTS
I.OBJECTS=nil
return(J or C):add(self,I)
end

function D:SetProperties(I)
for J,K in pairs(I)do
if H[J]then
H[J](self,K)
else
self[J]=K
end
end
end

function D:SetValues(...)
local I=self

for J,K in{...}do
local L=typeof(K)

if L=="table"then
D.SetProperties(I,K)
else
I[if L=="string"then"Name"else"Parent"]=K
end
end

return I
end

local I

function D:Draggable(J,K,L)
local M,N,O,P
local Q=K or 0.28
local R=0
local S local T=function(

T)
local U=T.Position-N
local V
R=tick()

if L then
V=L(
O.X.Scale,O.X.Offset+U.X/J.Scale,
O.Y.Scale,O.Y.Offset+U.Y/J.Scale
)
else
V=UDim2.new(
O.X.Scale,O.X.Offset+U.X/J.Scale,
O.Y.Scale,O.Y.Offset+U.Y/J.Scale
)
end
self.Position=self.Position:Lerp(V,Q)end local U=function()



while I==self do
if(tick()-R)>=1 then
S()
break
end
task.wait()
end end


local V={
[Enum.UserInputType.MouseButton1]=true,
[Enum.UserInputType.Touch]=true
}

local W={
[Enum.UserInputType.MouseMovement]=true,
[Enum.UserInputType.Touch]=true
}

u(self.InputBegan,function(X)
if A==false and I==nil and V[X.UserInputType]then
N=X.Position
O=self.Position
I=self
R=tick()
A=true

local Y;

function S()
A=false
I=nil
Y:Disconnect()
end

task.spawn(U)

Y=X.Changed:Connect(function()
if X.UserInputState==Enum.UserInputState.End then
S()
end
end)
end
end)

u(i.InputChanged,function(X)
if I==self and W[X.UserInputType]then
T(X)
end
end)
end

function D:CreateNewTemplate(J)
return D.CloneObject(F[self],J)
end

function D.new(J,...)
return D.SetValues(Instance.new(J),...)
end

E=D.new
end local F=function(

F)
if F==nil then
return{}
end

if type(F)~="function"and type(F)~="table"then
error(`Failed to get Callback: 'function', or 'table' expected, got {typeof(F)}`,2)
end

if type(F)~="function"then
local G=F[1]
local H=F[2]

F=function(I)
G[H]=I
end
end

return table.pack(F)end local G=function(


G, ...)
for H=1,#G do
task.spawn(G[H],...)
end end


local H="redz-library-v5"
local I=q:FindFirstChild(H)

if not I then
I=E("ScreenGui",H,q,{
IgnoreGuiInset=true
})
end local J=function(

J, K, L, M, ...)
local N=TweenInfo.new(M,EasingStyle or Enum.EasingStyle.Quint,...)

return j:Create(J,N,{
[K]=L
})end local K=function(


K)
local L={}
for M=1,#K do
rawset(L,K[M],true)
end
return L end


local L=K(string.split"\n\t,_:;()[]#&=!. \"'*^<>$")local M=function(

M)
return string.gsub(M:lower(),".",function(N)
return L[N]and""or N
end)end local N=function(


N)
local O,P,Q=tostring(N),"",0

for R=#O,1,-1 do
P=O:sub(R,R)..P
Q+=1

if R>1 and Q%3==0 then
P=","..P
end
end

return P end local O=function(


O)
local P="rbxassetid://"
return O:sub(1,#P)==P end local P=function(


P)
return(t.Y/450)*P end local Q=function(


Q)
local R=math.floor(Q/60)
local S=math.floor(Q/60/60)
Q=math.floor((Q-(R*60))*10)/10
R=R-(S*60)

if S>0 then
return`{S}h {R}m {math.floor(Q)}s`
elseif R>0 then
return`{R}m {math.floor(Q)}s`
else
return tostring(Q)
end end


local R={}do
local S={}
local T={}
local U={}
local V={}

local W
local X
local Y
local Z
local _
local aa
local ab
local ac
local ad
local ae

local af=""

local ag={SelectedTab=1,Minimized=false}
ag.__index=ag

local ah={}
ah.__index=ah

local ai={}
ai.__index=ai

local aj={}
aj.__index=aj

local ak={}do local al=function()

local al={}
al.__index=function(am,an)
return al[an]or rawget(ai,an)
end

return al end


local am=al()
ak.TextBox=am

local an=al()
ak.Toggle=an

local ao=al()
ak.Slider=ao

local ap=al()
ak.Dropdown=ap

local aq=al()
ak.Keybind=aq

local ar=al()
ak.Dialog=ar local as=function()


Z.Closed=true
Z.Closing=false
setmetatable(Z,nil)

Z=nil
aa.Parent=nil end local at=function()



if Z~=nil then
Z:Close()
end end


function ar:NewOption(au)
local av=au[1]or au.Name or au.Title
local aw=F(au[2]or au.Callback)

table.insert(aw,at)

assert(type(av)=="string",`"Dialog.NewOption.Name". 'string' expected, got {typeof(av)}`)

local ax=E("TextButton",{
AutoButtonColor=false,
Size=UDim2.fromScale(0.2,1),
BackgroundTransparency=1,
TextSize=10,
Text=av,
Elements={
Corner=UDim.new(1,0)
},
ThemeTag={
BackgroundColor3="Colors.Buttons.Default",
TextColor3="Colors.Text.Dark",
Font="Font.Normal"
}
})

local ay=J(ax,"BackgroundTransparency",0,0.3)
local az=J(ax,"BackgroundTransparency",1,0.3)

u(ax.MouseLeave,function()az:Play()end)
u(ax.MouseEnter,function()ay:Play()end)
u(ax.Activated,function()G(aw)end)

ax.Parent=aa.Template.Options
end

function ar:Close(au)
if self.Closed or self.Closing or Z~=self then
return nil
end

self.Closing=true

local av=J(self.TEMPLATE,"Size",self.NEW_SIZE,0.1)
av:Play()

if au then
av.Completed:Wait()
as()
else
u(av.Completed,as)
end
end

function ar.new(au,av)
return setmetatable({
TITLE_LABEL=au,
DESCRIPTION_LABEL=au,
Content=au.Text,
Title=av.Text,

Closed=false,
Closing=false,
Kind="Dialog"
},ar)
end

function ap:SetEnabled(au)
assert(type(au)=="table",`"Dropdown.SetEnabled[param 1]". 'table' expected, got {typeof(au)}`)

self.SET_ENABLED_OPTIONS(au)
end

function ap:Clear()
self.CLEAR_DROPDOWN()
end

function ap:NewOptions(...)
self:Clear()
self:Add(...)
end

function ap:GetOptionsCount()
return#self.DROPDOWN_OPTIONS
end

function ap:Remove(...)
local au={...}
assert(#au>0,"'Dropdown.Remove' requires one or more options.")

for av,aw in au do
self.REMOVE_DROPDOWN_OPTION(aw)
end
end

function ap:Add(...)
local au={...}
assert(#au>0,"'Dropdown.Add' requires one or more options.")

for av,aw in au do
self.ADD_DROPDOWN_OPTION(aw)
end
end

function ap.new(au,av,aw,ax,ay)
return setmetatable({
CALLBACKS=ay,

DESTROY_ELEMENT=av,
VISIBLE_ELEMENT=av,

TITLE_LABEL=aw,
DESCRIPTION_LABEL=ax,
Description=ax.Text,
Title=aw.Text,

Parent=au,
Kind="Dropdown"
},ap)
end

function ao:SetValue(au)
assert(type(au)=="number",`"Slider.SetValue". 'number' expected, got {typeof(au)}`)

if self.Value~=au then
self.WHEN_VALUE_CHANGED(au)
end
end

function ao.new(au,av,aw,ax,ay)
return setmetatable({
CALLBACKS=ay,

DESTROY_ELEMENT=av,
VISIBLE_ELEMENT=av,

TITLE_LABEL=aw,
DESCRIPTION_LABEL=ax,
Description=ax.Text,
Title=aw.Text,

Parent=au,
Kind="Slider"
},ao)
end

function an:SetValue(au)
assert(type(au)=="boolean",`"Toggle.SetValue". 'boolean' expected, got {typeof(au)}`)

if self.Value~=au then
self.Value=au
self.WHEN_VALUE_CHANGED(au)
end
end

function an.new(au,av,aw,ax,ay,az)
return setmetatable({
CALLBACKS=az,
WHEN_VALUE_CHANGED=ay,

DESTROY_ELEMENT=av,
VISIBLE_ELEMENT=av,

TITLE_LABEL=aw,
DESCRIPTION_LABEL=ax,
Description=ax.Text,
Title=aw.Text,

Parent=au,
Kind="Toggle"
},an)
end

function am:SetText(au)
assert(type(au)=="string",`"TextBox.SetText". 'string' expected, got {typeof(au)}`)

self.TEXTBOX.Text=au
return self
end

function am:SetPlaceholder(au)
assert(type(au)=="string",`"TextBox.SetPlaceholder". 'string' expected, got {typeof(au)}`)

self.TEXTBOX.PlaceholderText=au
return self
end

function am:CaptureFocus()
self.TEXTBOX:CaptureFocus()
return self
end

function am:Clear()
self.TEXTBOX.Text=""
return self
end

function am:SetTextFilter(au)
if au~=nil then
assert(type(au)=="function",`"TextBox.SetTextFilter[param 1]". 'function', or 'nil' expected, got {typeof(au)}`)
end

self.TEXTBOX_TEXT_FILTER=au
return self
end

function am.new(au,av,aw,ax,ay,az)
return setmetatable({
Title=av.Text,
Description=aw.Text,
DESCRIPTION_LABEL=aw,
TITLE_LABEL=av,

CALLBACKS=az,
DESTROY_ELEMENT=ax,
VISIBLE_ELEMENT=ax,

TEXTBOX=ay,
BUTTON=ax,

Parent=au,
Kind="TextBox"
},am)
end

am.Set=am.SetText
an.Set=an.SetValue
ao.Set=ao.SetValue
end local al=function(

al, am, an)
local ao=E("TextButton","Button",an,{
Size=UDim2.new(1,0,0,24),
AutoButtonColor=false,
Text="",
Elements={
Corner=UDim.new(0,6)
},
ThemeTag={
BackgroundColor3="Colors.Buttons.Default"
},
Childs={
E("TextLabel","Title",{
BackgroundTransparency=1,
Font=Enum.Font.GothamMedium,
Text=am.Title,
TextSize=10,
TextXAlignment=Enum.TextXAlignment.Left,
TextTransparency=(FirstTab and 0.3)or 0,
TextTruncate=Enum.TextTruncate.AtEnd,
ThemeTag={
TextColor3="Colors.Text.Default"
}
})
}
})

local ap=E("Frame",ao,{
Position=UDim2.new(0,1,0.5,0),
AnchorPoint=Vector2.new(0,0.5),
Size=UDim2.fromOffset(4,4),
BackgroundTransparency=1,
ThemeTag={
BackgroundColor3="Colors.Primary"
},
Elements={
Corner=UDim.new(0.5,0)
}
})

local aq=E("ScrollingFrame","Container",{
Size=UDim2.new(1,0,1,0),
Position=UDim2.new(0,0,1),
AnchorPoint=Vector2.new(0,1),
ScrollBarThickness=1.5,
BackgroundTransparency=1,
ScrollBarImageTransparency=0.2,
AutomaticCanvasSize=Enum.AutomaticSize.Y,
ScrollingDirection=Enum.ScrollingDirection.Y,
BorderSizePixel=0,
CanvasSize=UDim2.new(),
ThemeTag={
ScrollBarImageColor3="Colors.ScrollBar"
},
Elements={
Padding={
PaddingLeft=UDim.new(0,10),
PaddingRight=UDim.new(0,10),
PaddingTop=UDim.new(0,10),
PaddingBottom=UDim.new(0,10)
},
ListLayout={
Padding=UDim.new(0,5)
}
}
})

local ar=E("ImageLabel",ao,{
Position=UDim2.new(0,8,0.5),
Size=UDim2.new(0,13,0,13),
AnchorPoint=Vector2.new(0,0.5),
BackgroundTransparency=1,
ImageTransparency=0.3,
Image=am.Icon or""
})local as=function()


local as=string.sub(ar.Image,1,13)=="rbxassetid://"
local at=ao.Title
ar.Visible=as
at.Size=UDim2.new(1,as and-25 or-15,1)
at.Position=UDim2.fromOffset(as and 25 or 15)end


u(ar:GetPropertyChangedSignal"Image",as)
as()

return ao,aq,ap,ar end local am=function(


am, an, ao, ap)
local aq=E("TextLabel",{
TextXAlignment=Enum.TextXAlignment.Left,
TextTruncate=Enum.TextTruncate.AtEnd,
AutomaticSize=Enum.AutomaticSize.Y,
Size=UDim2.new(1,-20),
Position=UDim2.fromScale(0,0.5),
AnchorPoint=Vector2.new(0,0.5),
BackgroundTransparency=1,
TextSize=11,
ThemeTag={
OBJECTS=C,
TextColor3="Colors.Text.Default",
Font="Font.Medium"
}
})

local ar=V[am]
local as=T[am].Container

local at=E("TextLabel",{
TextXAlignment=Enum.TextXAlignment.Left,
AutomaticSize=Enum.AutomaticSize.Y,
Size=UDim2.new(1,-20),
Position=UDim2.new(0,12,0,15),
BackgroundTransparency=1,
TextWrapped=true,
TextSize=8,
RichText=true,
ThemeTag={
OBJECTS=ar,
TextColor3="Colors.Text.Dark",
Font="Font.Normal"
}
})

local au={
OBJECTS=ar,
BackgroundColor3="Colors.Buttons.Default"
}

local av=E("TextButton","Option",{
AutomaticSize=Enum.AutomaticSize.Y,
Size=UDim2.new(1,0,0,25),
AutoButtonColor=false,
Text="",
ThemeTag=au,
Elements={
Corner=UDim.new(0,6)
},
Childs={
E("Frame","Holder",{
AutomaticSize=Enum.AutomaticSize.Y,
BackgroundTransparency=1,
Size=ap,
Elements={
ListLayout={
SortOrder=Enum.SortOrder.LayoutOrder,
VerticalAlignment=Enum.VerticalAlignment.Center,
Padding=UDim.new(0,2)
},
Padding={
PaddingBottom=UDim.new(0,5),
PaddingTop=UDim.new(0,5)
}
},
Childs={aq,at}
})
}
})

local aw=av.Holder local ax=function(

ax, ay)
if ay then
if _ then
local az=w(s.CurrentTheme,"Colors.Buttons.Default")
_.Theme.BackgroundColor3="Colors.Buttons.Default"
J(_.Button,"BackgroundColor3",az,0.2):Play()
end

_={
Button=av,
Theme=au
}
end

au.BackgroundColor3=ax
J(av,"BackgroundColor3",w(s.CurrentTheme,ax),0.2):Play()end


u(av.MouseLeave,function()ax("Colors.Buttons.Default",false)end)
u(av.MouseEnter,function()ax("Colors.Buttons.Holding",true)end)

u(at:GetPropertyChangedSignal"Text",function()
local ay=#at.Text>0

if at.Visible~=ay then
local az=ay and 0 or 0.5
at.Visible=ay
aw.Position=UDim2.fromScale(0,az)
aw.AnchorPoint=Vector2.new(0,az)
end
end)

aq.Text=an
at.Text=ao or""

av.Parent=as

return av,aq,at end local an=function(


an, ao)
if type(ao)~="table"then
error(`"Tab.Add{an}[Configs]". 'table' expected, got {typeof(ao)}`,2)
end

local ap=ao[1]or ao.Name or ao.Title
local aq=ao.Desc or ao.Description

assert(type(ap)=="string",`"Tab.Add{an}.Title". 'string' expected, got {typeof(ap)}`)

if aq~=nil and type(aq)~="string"then
error(`"Tab.Add{an}.Description". 'string', or 'nil' expected, got {typeof(aq)}`,2)
end

return ap,aq or""end local ao=function(


ao, ap)
if ap~=nil and type(ap)~="string"then
error(`"Tab.Add{ao}.Flag". 'nil', or 'string' expected, got {typeof(ap)}`)
end

return ap end local ap=function()



local ap=160

local aq={
Corner=UDim.new(0,6),
Stroke={
ThemeTag={
Color="Colors.Stroke"
}
},
Gradient={
Rotation=45,
ThemeTag={
Color="Colors.Background"
}
}
}

local ar=E("TextButton",OutBox,{
Size=UDim2.fromScale(1,1),
BackgroundTransparency=1,
Active=true,
Text=""
})

local as=E("Frame","Dropdown",ar,{
Size=UDim2.fromOffset(ap,100),
Position=UDim2.fromOffset(50,50),
Elements=aq,
Active=true,
ThemeTag={
BackgroundTransparency="BackgroundTransparency"
}
})

local at=E("TextButton","Search",as,{
Position=UDim2.new(1,5,0,5),
Size=UDim2.new(0,25,0,25),
AutomaticSize=Enum.AutomaticSize.X,
Active=true,
Elements=aq,
Text="",
ThemeTag={
BackgroundTransparency="BackgroundTransparency"
},
Childs={
E("UIPadding",{
PaddingLeft=UDim.new(0,5),
PaddingRight=UDim.new(0,5),
PaddingBottom=UDim.new(0,5),
PaddingTop=UDim.new(0,5)
}),
E("UIListLayout",{
Padding=UDim.new(0,5),
FillDirection=Enum.FillDirection.Horizontal
}),
E("TextBox","SearchBox",{
Size=UDim2.fromScale(0,1),
Position=UDim2.fromScale(0.5,0.5),
AnchorPoint=Vector2.new(0.5,0.5),
Visible=false,
PlaceholderText="Search...",
ClearTextOnFocus=false,
Text="",
Elements={
Corner=UDim.new(0,6)
},
ThemeTag={
BackgroundColor3="Colors.Stroke",
TextColor3="Colors.Text.Default",
Font="Font.ExtraBold"
}
}),
E("ImageLabel","SearchIcon",{
Size=UDim2.fromScale(1,1),
SizeConstraint=Enum.SizeConstraint.RelativeYY,
Position=UDim2.fromScale(0.5,0.5),
AnchorPoint=Vector2.new(0.5,0.5),
BackgroundTransparency=1,
ThemeTag={
BackgroundColor3="Colors.Stroke",
ImageColor3="Colors.Icons",
Image="Icons.Search"
}
})
}
})

local au=E("ScrollingFrame",as,{
Size=UDim2.new(1,-6,1,-6),
Position=UDim2.fromScale(0.5,0.5),
AnchorPoint=Vector2.new(0.5,0.5),
ScrollBarThickness=3,
BackgroundTransparency=1,
BorderSizePixel=0,
CanvasSize=UDim2.new(),
ScrollingDirection=Enum.ScrollingDirection.Y,
AutomaticCanvasSize=Enum.AutomaticSize.Y,
Active=true,
ThemeTag={
OBJECTS=C,
ScrollBarImageColor3="Colors.ScrollBar"
},
Elements={
Padding={
PaddingLeft=UDim.new(0,8),
PaddingRight=UDim.new(0,8),
PaddingTop=UDim.new(0,5),
PaddingBottom=UDim.new(0,5)
},
ListLayout={
Padding=UDim.new(0,4)
}
}
})

local av=at.SearchIcon
local aw=at.SearchBox

local ax=130

local ay=J(as,"Size",UDim2.fromOffset(ap,0),0.2)
local az=J(aw,"Size",UDim2.new(0,ax-30,1,0),0.3)
local aA=J(aw,"Size",UDim2.new(0,0,1,0),0.2)

local aB={}
local aC=false
local aD=false
local aE
local aF
local aG
local aH
local aI

local aJ=0

local aK=25
local aL=(aK*12)+10
local aM=5 local aN=function(

aN)
local aO=I.AbsoluteSize.Y/ad.Scale
return math.min((aK*math.max(aN,0.5))+10,aL,aO/1.75)end local aO=function()



local aO=as.AbsolutePosition
local aP=as.AbsoluteSize

local aQ=Vector2.new(p.X,p.Y)

local aR=aQ.X>=aO.X and aQ.X<=(aO.X+aP.X)
local aS=aQ.Y>=aO.Y and aQ.Y<=(aO.Y+aP.Y)

return aR and aS end local aP=function(


aP, aQ)
local aR=aI.AbsolutePosition
local aS=aI.AbsoluteSize
local aT=I.AbsoluteSize
local aU=ad.Scale
local aV=aN(aP)

local aW=aT.X/aU
local aX=aT.Y/aU
local aY=aR.X/aU
local aZ=aR.Y/aU
local a_=aS.X/aU
local a0=aS.Y/aU

local a1=aZ+(a0/2)
local a2=a1-(aV/2)

local a3=aM
local a4=aX-aV-aM

local a5=math.clamp(a2,a3,a4)

local a6=Vector2.new(0,0)

if a5>(aX*0.7)then
a6=Vector2.new(0,1)
a5=math.min(a1+(aV/2),aX-aM)
end

local a7=math.clamp(
aY,
aM,
aW-as.Size.X.Offset-(aM*2)-(at.AbsoluteSize.X/aU)
)

return Vector2.new(a7,a5),a6 end local aQ=function(...)



local aQ,aR=aP(...)

as.AnchorPoint=aR
as.Position=UDim2.fromOffset(aQ.X,aQ.Y)end local aR=function()



if not aD then return end

aD=false

aw.Text=""
aA:Play()
aA.Completed:Wait()
aw.Visible=false end local aS=function()



if aD then return end

aD=true

aw.Visible=true
az:Play()

aw:CaptureFocus()

local aS=as.AbsoluteSize
local aT=I.AbsoluteSize
local aU=ad.Scale
local aV=as.AnchorPoint

local aW=ax*aU

local aX=as.AbsolutePosition.X

local aY=aX+aS.X+5+aW

if aY>aT.X-(aM*aU)then
local aZ=(aT.X-aS.X-aW-5-(aM*aU))/aU

aZ=math.max(aZ,aM)

J(as,"Position",UDim2.fromOffset(aZ,as.Position.Y.Offset),0.3):Play()
end end local aT=function(


aT)
if not aC then
aE=aT
ar.Parent=Y
return true
end end local aU=function()



if aC then return end

if aE then
aE()
aE=nil
end

task.spawn(aR)
aC=true
ay:Play()
ay.Completed:Wait()
ar.Parent=nil
aC=false end local aV=function()



if aw:IsFocused()then
aJ=tick()
return nil
end

if(tick()-aJ)>=0.3 and not aO()then
aU()
end end local aW=function()



for aW,aX in aB do
aW.Parent=nil
aB[aW]=nil
end end local aX=function(


aX, aY)
aX.Selected=aY

if aX.Instance then
local aZ=aX.Instance
local a_=aZ.TextLabel
local a0=aZ.Frame

local a1=aY and 0 or(aH and 0.8 or 1)
local a2=aY and 0 or 0.4
local a3=UDim2.fromOffset(4,aY and 14 or 4)

if aZ.Parent then
J(a0,"BackgroundTransparency",a1,0.35):Play()
J(a_,"TextTransparency",a2,0.35):Play()
J(a0,"Size",a3,0.35):Play()
else
a_.TextTransparency=a2
a0.BackgroundTransparency=a1
a0.Size=a3
end
end end local aY=function(


aY)
if aw.Visible==false or not aY then
local aZ=aG and#aG or 0
as.Size=UDim2.fromOffset(ap,aN(aZ))
return nil
end

if aY then
local aZ=aY.Instance
local a_=M(aw.Text)
aZ.Visible=#a_==0 or aY.SearchText:find(a_)~=nil

if aZ.Visible~=false then
SEARCH_RESULT_COUNT+=1
as.Size=UDim2.fromOffset(ap,aN(SEARCH_RESULT_COUNT))
end
end end local aZ=function(


aZ, a_, a0, a1)
local a2=true

if a_=="+"or a_=="-"then
a2=aZ.Selected==(a_=="+")
a0=a0:sub(2,-1)
end

return a2 and a1:find(a0,1,true)~=nil end local a_=function(


a_, a0)
local a1=E("TextButton",{
Size=UDim2.new(1,0,0,21),
AutoButtonColor=false,
Text="",
Elements={
Corner=UDim.new(0,4)
},
ThemeTag={
BackgroundColor3="Colors.Buttons.Default"
},
Childs={
E("Frame",{
Position=UDim2.new(0,1,0.5),
Size=UDim2.new(0,4,0,4),
BackgroundTransparency=1,
AnchorPoint=Vector2.new(0,0.5),
Elements={
Corner=UDim.new(0.5,0)
},
ThemeTag={
BackgroundColor3="Colors.Primary"
}
}),
E("TextLabel",{
Size=UDim2.fromScale(1,1),
Position=UDim2.fromOffset(10,0),
TextXAlignment=Enum.TextXAlignment.Left,
BackgroundTransparency=1,
TextTransparency=0.4,
Text=a_.DisplayName,
TextSize=9,
ThemeTag={
Font="Font.Bold",
TextColor3="Colors.Text.Default"
}
})
}
})

local a2=0

u(a1.Activated,function()
if(tick()-a2)<0 then return end

if ar.Parent and not aC then
a2=tick()+0.2
aF(a_)
end
end)

a_.SearchText=M(a_.DisplayName)
a_.Instance=a1

if a0 then
local a3=aw.Text

if#a3>0 then
local a4=string.sub(a3,1,1)
local a5=M(aw.Text)
a1.Visible=aZ(a_,a4,a5,a_.SearchText)
end

a1.Parent=au
aY(a_)
end

aX(a_,a_.Selected)end local a0=function(


a0)
aW()
aG=a0

for a1=1,#a0 do
local a2=a0[a1]
local a3=a2.Instance

if a3==nil then
a_(a2)
a3=a2.Instance
end

a3.Parent=au
aB[a3]=true
end

aQ(#a0)
J(as,"Size",UDim2.fromOffset(ap,aN(#a0)),0.3):Play()end local a1=function()



local a1=aw.Text
local a2=string.sub(a1,1,1)
local a3=M(a1)
local a4=#a3==0
local a5=0

for a6=1,#aG do
local a7=aG[a6]
local a8=a4 or aZ(a7,a2,a3,a7.SearchText)
a7.Instance.Visible=a8

if a8 then
a5+=1
end
end

SEARCH_RESULT_COUNT=a5
as.Size=UDim2.fromOffset(ap,aN(a5))end


u(ab:GetPropertyChangedSignal"Visible",aV)
u(ab:GetPropertyChangedSignal"Size",aV)
u(ar.MouseButton1Down,aV)
u(ar.Activated,aV)

u(at.Activated,aS)
u(aw:GetPropertyChangedSignal"Text",a1)

return table.freeze{
CreateOptionTemplate=a_,
SetOptionValue=aX,
CloseDropdown=aU,
OpenDropdown=aT,
SetOptions=a0,
Clear=aW,
SetOnClicked=function(...)
aF=...
end,
SetMultiSelect=function(...)
aH=...
end,
SetHolder=function(...)
aI=...
end
}end


local aq

local ar={"W","A","S","D","Tab","Slash","Backspace","Escape","Unknown"}
local as={"MouseButton1","MouseButton2","MouseButton3"}

local at=K({"number","string","nil","boolean","table"},true)local au=function(

au)
if aq==nil then
aq=K(Enum.KeyCode:GetEnumItems())
end

return typeof(au)=="EnumItem"and aq[au]end


function ah:GetNoSelfCall(av)
assert(type(av)=="string",`"Tab.GetNoSelfCall". 'string' expected, got {typeof(av)}`)
local aw=self[av]
assert(type(aw)=="function",`"Tab.GetNoSelfCall". '{aw}' is not a 'function'-{av}`)

return function(...)
return aw(self,...)
end
end

function ah:AddSection(av)
assert(av==nil or type(av)=="string",`"Tab.AddSection[param 1]". 'string', or 'nil' expected, got {typeof(av)}`)
av=av or""

local aw=V[self]

local ax=E("Frame","Option",T[self].Container,{
Size=UDim2.new(1,0,0,20),
BackgroundTransparency=1
})

local ay=E("TextLabel",ax,{
TextXAlignment=Enum.TextXAlignment.Left,
TextTruncate=Enum.TextTruncate.AtEnd,
Size=UDim2.new(1,-25,1,0),
Position=UDim2.new(0,5),
BackgroundTransparency=1,
TextSize=17,
Text=av,
ThemeTag={
OBJECTS=aw,
TextColor3="Colors.Text.Default",
Font="Font.Bold"
}
})

return setmetatable({
Title=av,

DESTROY_ELEMENT=ax,
VISIBLE_ELEMENT=ax,
TITLE_LABEL=ay,

Kind="Section",
Parent=self
},ai)
end

function ah:AddToggle(av)
local aw,ax=an("Toggle",av)
local ay=ao("Toggle",av[4]or av.Flag)

local az=av[2]or av.Default or false
local aA=F(av[3]or av.Callback)

if type(az)~="boolean"then
error(`"Tab.AddToggle.Default". 'boolean' expected, got {typeof(az)}`,2)
end

if ay~=nil and type(ae[ay])=="number"then
az=ae[ay]==0
end

local aB=V[self]
local aC,aD,aE=am(self,aw,ax,UDim2.new(1,-38,0,0))

local aF=E("Frame",aC,{
Size=UDim2.new(0,35,0,18),
Position=UDim2.new(1,-10,0.5),
AnchorPoint=Vector2.new(1,0.5),
Elements={
Corner=UDim.new(0.5,0)
},
ThemeTag={
OBJECTS=aB,
BackgroundColor3="Colors.Stroke"
}
})

local aG=E("Frame",aF,{
BackgroundTransparency=1,
Size=UDim2.new(0.8,0,0.8,0),
Position=UDim2.new(0.5,0,0.5,0),
AnchorPoint=Vector2.new(0.5,0.5)
})

local aH={
OBJECTS=aB,
BackgroundColor3="Colors.OnPrimary"
}

local aI=E("Frame",aG,{
Size=UDim2.new(0,12,0,12),
Position=UDim2.new(0,0,0.5),
AnchorPoint=Vector2.new(0,0.5),
Elements={
Corner=UDim.new(0.5,0)
},
ThemeTag=aH
})

local aJ=tick()
local aK=0.2
local aL={}local aM=function(

aM)
aL={}
for aN=1,#aM do
aM[aN]:Play()
aL[aN]=aM[aN]
end end local aN=function()



for aN=#aL,1,-1 do
local aO=aL[aN]
if aO.PlaybackState==Enum.PlaybackState.Playing then
aO:Cancel()
end
aL[aN]=nil
end end local aO=function(


aO)
if ay~=nil then ae[ay]=aO and 0 or 1 end
G(aA,aO)

local aP=UDim2.new(aO and 1 or 0,0,0.5,0)
local aQ=Vector2.new(aO and 1 or 0,0.5)
local aR=aO and"Colors.Primary"or"Colors.OnPrimary"
local aS=w(s.CurrentTheme,aR)

aH.BackgroundColor3=aR

if self.Selected and(tick()-aJ)>=aK then
aM{
J(aI,"Position",aP,0.25),
J(aI,"AnchorPoint",aQ,0.25),
J(aI,"BackgroundColor3",aS,0.25)
}
else
aN()
aI.Position=aP
aI.AnchorPoint=aQ
aI.BackgroundColor3=aS
end

aJ=tick()end


local aP=ak.Toggle.new(self,aC,aD,aE,aO,aA)
aP:SetValue(az)

local aQ=0

u(aC.Activated,function()
if(tick()-aQ)>=aK then
aQ=tick()
aP:SetValue(not aP.Value)
end
end)

return aP
end

function ah:AddButton(av)
local aw,ax=an("Button",av)
local ay=F(av[2]or av.Callback)
local az=av.Debounce or av.Cooldown

local aA=V[self]
local aB,aC,aD=am(self,aw,ax,UDim2.new(1,-20,0,0))

local aE=E("ImageLabel",aB,{
Size=UDim2.new(0,14,0,14),
Position=UDim2.new(1,-10,0.5),
AnchorPoint=Vector2.new(1,0.5),
BackgroundTransparency=1,
ThemeTag={
OBJECTS=aA,
Image="Icons.Button"
}
})

local aF=0

u(aB.Activated,function()
if az~=nil and(tick()-aF)<0 then return end

if az~=nil then
aF=tick()+az
end

G(ay)
end)

return setmetatable({
CALLBACKS=ay,
DESTROY_ELEMENT=aB,
VISIBLE_ELEMENT=aB,
TITLE_LABEL=aC,
DESCRIPTION_LABEL=aD,

Title=aw,
Description=ax,

Parent=self,
Kind="Button"
},ai)
end

function ah:AddTextBox(av)
local aw,ax=an("TextBox",av)
local ay=ao("TextBox",av[4]or av.Flag)

local az=av[2]or av.Default
local aA=F(av[3]or av.Callback)

local aB=av.Placeholder or av.PlaceholderText
local aC=av.ClearOnFocus or av.ClearTextOnFocus

if az~=nil and type(az)~="string"then
error(`"Tab.AddTextBox.Default". 'string', or 'nil' expected, got {typeof(az)}`,2)
end

if ay and type(ae[ay])=="string"then
az=ae[ay]
end

local aD=V[self]
local aE,aF,aG=am(self,aw,ax,UDim2.new(1,-150,0,0))

local aH=E("Frame",aE,{
Size=UDim2.new(0,150,0,18),
Position=UDim2.new(1,-10,0.5),
AnchorPoint=Vector2.new(1,0.5),
ThemeTag={
OBJECTS=aD,
BackgroundColor3="Colors.Stroke"
},
Elements={
Corner=UDim.new(0,4)
}
})

local aI=E("TextBox",aH,{
Size=UDim2.new(0.85,0,0.85,0),
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
BackgroundTransparency=1,
TextScaled=true,
Active=true,
Text="",
PlaceholderText=B.TEXTBOX.PLACEHOLDER_TEXT,
ThemeTag={
OBJECTS=aD,
TextColor3="Colors.Text.Default",
Font="Font.Bold"
}
})

local aJ={
OBJECTS=aD,
Image="Icons.TextBox",
ImageColor3="Colors.Icons"
}

local aK=E("ImageLabel",aH,{
Size=UDim2.new(0,12,0,12),
Position=UDim2.new(0,-5,0.5),
AnchorPoint=Vector2.new(1,0.5),
BackgroundTransparency=1,
ThemeTag=aJ
})

if az~=nil then
aI.Text=az
end

if aC~=nil then
aI.ClearTextOnFocus=aC
end

if aB~=nil then
aI.PlaceholderText=aB
end

local aL=ak.TextBox.new(self,aF,aG,aE,aI,aA)local aM=function(

aM)
aJ.ImageColor3=aM
J(aK,"ImageColor3",w(s.CurrentTheme,aM),0.5):Play()end


if ay~=nil then
u(aI:GetPropertyChangedSignal"Text",function()
ae[ay]=aI.Text
end)
end

u(aI.Focused,function()
aM"Colors.Primary"
end)

u(aI.FocusLost,function()
aM"Colors.Icons"
local aN=aL.TEXTBOX_TEXT_FILTER

if aN then
local aO=aN(aI.Text)
if type(aO)=="string"then
aI.Text=aO
end
end

G(aA,aI.Text)
end)

u(aE.Activated,function()
aI:CaptureFocus()
end)

return aL
end

function ah:AddSlider(av)
local aw,ax=an("Slider",av)
local ay=ao("Slider",av[7]or av.Flag)

local az=av[2]or av.Min
local aA=av[3]or av.Max
local aB=av[4]or av.Increment
local aC=av[5]or av.Default
local aD=F(av[6]or av.Callback)

if aB~=nil and type(aB)~="number"then
error(`"Tab.AddSlider.Increment". 'number', or 'nil' expected, got {typeof(aB)}`,2)
end

if aC~=nil and type(aC)~="number"then
error(`"Tab.AddSlider.Default". 'number', or 'nil' expected, got {typeof(aC)}`,2)
end

assert(type(az)=="number",`"Tab.AddSlider.Min", 'number' expected, got {typeof(az)}`)
assert(type(aA)=="number",`"Tab.AddSlider.Max", 'number' expected, got {typeof(aA)}`)

local aE=V[self]
local aF=T[self].Container

local aG,aH,aI=am(self,aw,ax,UDim2.new(0.55,0,0,0))

if aC==nil then
aC=az
end

if aB==nil then
aB=1
end

if ay~=nil and type(ae[ay])=="number"then
aC=ae[ay]
end

local aJ=E("TextButton",aG,{
Size=UDim2.new(0.45,0,1,0),
Position=UDim2.new(1,0,0,0),
AnchorPoint=Vector2.new(1,0),
AutoButtonColor=false,
BackgroundTransparency=1,
Text=""
})

local aK=E("Frame",aJ,{
Size=UDim2.new(1,-20,0,6),
Position=UDim2.fromScale(0.5,0.5),
AnchorPoint=Vector2.new(0.5,0.5),
ThemeTag={
OBJECTS=aE,
BackgroundColor3="Colors.Stroke"
},
Elements={
Corner=UDim.new(0.5,0)
}
})

local aL=E("Frame",aK,{
Size=UDim2.fromScale(0,1),
BorderSizePixel=0,
ThemeTag={
OBJECTS=aE,
BackgroundColor3="Colors.Primary"
},
Elements={
Corner=UDim.new(0.5,0)
}
})

local aM=E("Frame",aK,{
Size=UDim2.new(0,6,0,12),
BackgroundColor3=Color3.fromRGB(220,220,220),
Position=UDim2.fromScale(0,0.5),
AnchorPoint=Vector2.new(0.5,0.5),
BackgroundTransparency=0.2,
Elements={
Corner=UDim.new(0,6)
}
})

local aN=E("TextLabel",aJ,{
Size=UDim2.new(0,50,0,14),
AnchorPoint=Vector2.new(1,0.5),
Position=UDim2.new(0,-1,0.5,0),
BackgroundTransparency=1,
TextSize=12,
TextXAlignment=Enum.TextXAlignment.Right,
ThemeTag={
OBJECTS=aE,
TextColor3="Colors.Text.Default",
Font="Font.SliderValue"
}
})

local aO=E("UIScale",aN)

local aP=ak.Slider.new(self,aG,aH,aI,aD)

aP.Min=az
aP.Max=aA
aP.Increment=aB local aQ=function(

aQ)
return(aQ-az)/(aA-az)end local aR=function(


aR)
return(aR*(aA-az))+az end local aS=function(


aS)
return math.round(aS/aB)*aB end local aT=function(


aT, aU)
if aT==aP.Value then return end

if ay~=nil then
ae[ay]=aT
end

task.defer(G,aD,aT)
aP.Value=aT

local aV=UDim2.fromScale(aU,0.5)
local aW=UDim2.fromScale(aU,1)

aN.Text=tostring(math.floor(aT*1000)/1000)

if self.Selected then
J(aM,"Position",aV,0.3):Play()
J(aL,"Size",aW,0.3):Play()
else
aM.Position=aV
aL.Size=aW
end end local aU=function(


aU)
local aV=math.clamp(aS(aU),az,aA)
aT(aV,aQ(aV))end


aP.WHEN_VALUE_CHANGED=aU local aV=function(

aV, aW)
local aX=(p.X-aV.X)/aW.X
local aY=math.clamp(aX,0,1)
local aZ=aR(aY)
local a_=aS(aZ)
local a0=math.clamp(a_,az,aA)
aT(a0,aQ(a0))end


local aW=Random.new()
aU(aC)

u(aJ.MouseButton1Down,function()
if A~=false then return end

J(aM,"BackgroundTransparency",0,0.3):Play()
aF.ScrollingEnabled=false
A=true

local aX=aK.AbsolutePosition
local aY=aK.AbsoluteSize

while i:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)do
aV(aX,aY)
task.wait()
end

A=false
J(aM,"BackgroundTransparency",0.2,0.3):Play()
aF.ScrollingEnabled=true
end)

u(aN:GetPropertyChangedSignal"Text",function()
if not self.Selected then return end

aO.Scale=0.3
J(aO,"Scale",1.2,0.1):Play()

local aX=J(aN,"Rotation",aW:NextNumber(-7.5,7.5),0.15)
aX:Play()
aX.Completed:Wait()

J(aO,"Scale",1,0.2):Play()
J(aN,"Rotation",0,0.1):Play()
end)

return aP
end

function ah:AddDiscordInvite(av)
local aw,ax=an("DiscordInvite",av)
local ay=av.Icon or av.Image or av.Logo
local az=av.Banner or av.BannerColor
local aA=av.Online or av.MembersOnline
local aB=av.Members or av.TotalMembers
local aC=av.Invite or av.Link

assert(type(aC)=="string",`"Tab.AddDiscordInvite.Invite". 'string' expected, got {typeof(aC)}`)

if az~=nil and typeof(az)~="Color3"and type(az)~="string"then
error(`"Tab.AddDiscordInvite.Banner". 'nil', 'Color3', or 'string' expected, got {typeof(az)}`,2)
end

if aA~=nil and type(aA)~="number"then
error(`"Tab.AddDiscordInvite.Online". 'number' expected, got {typeof(aA)}`,2)
end

if aB~=nil and type(aB)~="number"then
error(`"Tab.AddDiscordInvite.Members". 'nil', or 'number' expected, got {typeof(aB)}`,2)
end

if I.ZIndexBehavior~=Enum.ZIndexBehavior.Sibling then
I.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
end

local aD=V[self]
local aE=T[self].Container

local aF=E("Frame","Option",aE,{
BackgroundTransparency=1,
Size=UDim2.new(1,0,0,148)
})

local aG=E("CanvasGroup",aF,{
Size=UDim2.new(0,178,1,-15),
Position=UDim2.new(0,5,1,0),
AnchorPoint=Vector2.new(0,1),
ClipsDescendants=true,
Elements={
Corner=UDim.new(0,9),
Stroke={
ThemeTag={
Color="Colors.Border.Default"
}
}
},
ThemeTag={
OBJECTS=aD,
BackgroundColor3="Colors.Buttons.Default"
}
})

local aH=E("ImageLabel",aG,{
BackgroundColor3=Color3.new(1,1,1),
Size=UDim2.fromScale(1,0.28),
BackgroundTransparency=1
})

local aI=E("TextLabel",aF,{
Position=UDim2.fromOffset(5,0),
Size=UDim2.new(1,0,0,15),
TextColor3=Color3.fromRGB(40,150,255),
TextXAlignment=Enum.TextXAlignment.Left,
BackgroundTransparency=1,
TextSize=9,
Text=aC,
ThemeTag={
OBJECTS=aD,
TextColor3="Colors.Link",
Font="Font.Medium"
}
})

local aJ=E("ImageLabel",aG,{
Size=UDim2.fromOffset(33,33),
Position=UDim2.new(0,10,0.28,0),
AnchorPoint=Vector2.new(0,0.5),
Image=ay,
ThemeTag={
OBJECTS=aD,
BackgroundColor3="Colors.Buttons.Default"
},
Elements={
Corner=UDim.new(0,8),
Stroke={
Thickness=2.2,
ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
ThemeTag={
OBJECTS=aD,
Color="Colors.Buttons.Default"
}
}
}
})

local aK=E("TextLabel",aG,{
Size=UDim2.new(1,-10,0,10),
Position=UDim2.new(0,10,0.44,0),
TextXAlignment=Enum.TextXAlignment.Left,
BackgroundTransparency=1,
TextSize=11,
Text=aw,
ThemeTag={
OBJECTS=aD,
TextColor3="Colors.Text.Default",
Font="Font.Bold"
}
})

local aL

if aA or aB then
aL=E("Frame",aG,{
Size=UDim2.new(1,-10,0,9),
Position=UDim2.new(0,0,0.52,0),
BackgroundTransparency=1,
Elements={
Padding={
PaddingLeft=UDim.new(0,7),
PaddingRight=UDim.new(0,10)
},
ListLayout={
HorizontalAlignment=Enum.HorizontalAlignment.Left,
VerticalAlignment=Enum.VerticalAlignment.Center,
FillDirection=Enum.FillDirection.Horizontal,
Padding=UDim.new(0,4),
}
}
})local aM=function(

aM, aN)
return E("Frame",aL,{
Size=UDim2.fromScale(0,1),
AutomaticSize=Enum.AutomaticSize.X,
BackgroundTransparency=1,
Childs={
E("Frame",{
Size=UDim2.fromOffset(3,3),
Position=UDim2.new(0,5,0.5,0),
AnchorPoint=Vector2.new(0,0.5),
BackgroundColor3=aM,
Elements={
Corner=UDim.new(1,0)
}
}),
E("TextLabel",{
Size=UDim2.new(0,0,1,0),
Position=UDim2.new(0,12,0.5,0),
AnchorPoint=Vector2.new(0,0.5),
AutomaticSize=Enum.AutomaticSize.X,
BackgroundTransparency=1,
TextSize=7,
Text=aN,
ThemeTag={
OBJECTS=aD,
TextColor3="Colors.Text.Darker",
Font="Font.Normal"
}
})
}
})end


if aA~=nil then
aM(Color3.fromRGB(67,181,129),N(aA).." Online")
end
if aB~=nil then
aM(Color3.fromRGB(86,101,105),N(aB).." Members")
end
end

local aM=E("TextLabel",aG,{
Size=UDim2.new(1,-50,0,8),
Position=UDim2.new(0,10,aL and 0.6 or 0.56,0),
TextXAlignment=Enum.TextXAlignment.Left,
AutomaticSize=Enum.AutomaticSize.Y,
BackgroundTransparency=1,
TextSize=8,
Text=ax or"",
TextWrapped=true,
ThemeTag={
OBJECTS=aD,
TextColor3="Colors.Text.Darker",
Font="Font.Medium"
}
})

local aN=E("Frame",aG,{
Size=UDim2.new(1,0,0.28,0),
Position=UDim2.fromScale(0,1),
AnchorPoint=Vector2.new(0,1),
BorderSizePixel=0,
ThemeTag={
OBJECTS=aD,
BackgroundColor3="Colors.Buttons.Default"
}
})

if#aM.Text>0 then
aN.Size=UDim2.new(1,0,0.42,0)

E("UIGradient",aN,{
Rotation=-90,
Transparency=NumberSequence.new{
NumberSequenceKeypoint.new(0.00,0.00),
NumberSequenceKeypoint.new(0.60,0.00),
NumberSequenceKeypoint.new(1.00,1.00)
}
})
end

local aO=E("TextButton",aN,{
Position=UDim2.new(0.5,0,1,-9),
Size=UDim2.new(1,-18,0,18),
AnchorPoint=Vector2.new(0.5,1),
Text="Go to Server",
Elements={
Corner=UDim.new(0.5,0)
},
ThemeTag={
OBJECTS=aD,
BackgroundColor3="Colors.JoinButton",
TextColor3="Colors.Text.Default",
Font="Font.Bold"
}
})

local aP=0

u(aO.Activated,function()
if(tick()-aP)<0 then return end

aP=tick()+5
local aQ=aO.Text
aO.Text="Copied to Clipboard!"
setclipboard(aC)
task.wait(4)
aO.Text=aQ
end)

if type(az)=="string"then
aH.ScaleType=Enum.ScaleType.Crop
aH.Image=az
elseif typeof(az)=="Color3"then
aH.BackgroundTransparency=0
E("UIGradient",aH,{
Rotation=-15,
Color=ColorSequence.new{
ColorSequenceKeypoint.new(0,az),
ColorSequenceKeypoint.new(1,az:Lerp(Color3.new(1,1,1),0.2))
}
})
end

return setmetatable({
DESTROY_ELEMENT=aF,
VISIBLE_ELEMENT=aF,

Title=aw,
Description=ax,
DESCRIPTION_LABEL=aM,
TITLE_LABEL=aK,

Kind="DiscordInvite",
Parent=self
},ai)
end

function ah:AddParagraph(av,aw)
assert(type(av)=="string",`"Tab.AddParagraph[param 1]". 'string' expected, got {typeof(av)}`)

if aw~=nil and type(aw)~="string"then
error(`"Tab.AddParagraph[param 2]". 'string', or 'nil' expected, got {typeof(aw)}`,2)
end

local ax=V[self]
local ay,az,aA=am(self,av,aw,UDim2.new(1,0,0,0))

return setmetatable({
DESTROY_ELEMENT=ay,
VISIBLE_ELEMENT=ay,
TITLE_LABEL=az,
DESCRIPTION_LABEL=aA,

Title=av,
Description=aw,

Parent=self,
Kind="Paragraph"
},ai)
end

ai.Update = function(self, newTitle, newDesc)
if newTitle ~= nil then
self.Title = newTitle
self.TITLE_LABEL.Text = newTitle
end

if newDesc ~= nil then
self.Description = newDesc
self.DESCRIPTION_LABEL.Text = newDesc
end
end

function ah:AddDropdown(av)
local aw,ax=an("Dropdown",av)
local ay=ao("Dropdown",av[5]or av.Flag)

local az=av[2]or av.Options
local aA=av[3]or av.Default
local aB=F(av[4]or av.Callback)
local aC=av.MultiSelect

if aA~=nil and type(aA)~="table"and type(aA)~="string"then
error(`"Tab.AddDropdown.Default". 'string', 'table', or 'nil' expected, got {typeof(aA)}`,2)
end

if az~=nil and type(az)~="table"then
error(`"Tab.AddDropdown.Options". 'table', or 'nil' expected, got {typeof(az)}`,2)
end

if aC~=nil and type(aC)~="boolean"then
error(`"Tab.AddDropdown.MultiSelect". 'boolean', or 'nil' expected, got {typeof(aC)}`,2)
end

if ay and type(ae[ay])==(aC and"table"or"string")then
aA=ae[ay]
end

local aD=V[self]
local aE,aF,aG=am(self,aw,ax,UDim2.new(1,-150,0,0))

local aH=E("Frame",aE,{
Size=UDim2.new(0,150,0,18),
Position=UDim2.new(1,-10,0.5),
AnchorPoint=Vector2.new(1,0.5),
Elements={
Corner=UDim.new(0,4)
},
ThemeTag={
OBJECTS=aD,
BackgroundColor3="Colors.Stroke"
}
})

local aI=E("TextLabel",aH,{
Size=UDim2.new(0.85,0,0.85,0),
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
BackgroundTransparency=1,
TextScaled=true,
Text="...",
ThemeTag={
OBJECTS=aD,
TextColor3="Colors.Text.Default",
Font="Font.Bold"
}
})

local aJ={
OBJECTS=aD,
Image="Icons.Dropdown.Open",
ImageColor3="Colors.Icons"
}

local aK=E("ImageLabel",aH,{
Size=UDim2.new(0,15,0,15),
Position=UDim2.new(0,-5,0.5),
AnchorPoint=Vector2.new(1,0.5),
BackgroundTransparency=1,
ThemeTag=aJ
})

local aL=ak.Dropdown.new(self,aE,aF,aG,aB)

local aM
local aN=false
local aO=false

local aP={}
local aQ={}
local aR={}
local aS={}

aL.DROPDOWN_OPTIONS=aR
aL.Opened=aO
local aT=function(
aT, aU)
aJ.ImageColor3=aT
aJ.Image=aU
J(aK,"ImageColor3",w(s.CurrentTheme,aT),0.35):Play()
aK.Image=w(s.CurrentTheme,aU)end
local aU=function(
aU)
aO=aU
aL.Opened=aU
local aV=aU and"Colors.Primary"or"Colors.Icons"
local aW=aU and"Icons.Dropdown.Close"or"Icons.Dropdown.Open"
aT(aV,aW)end
local aV=function()
aU(false)end
local aW=function()
local aW={}
for aX,aY in aQ do
if not aY then continue end
aW[#aW+1]=aX
end
return aW end
local aX=function(
aX)
local aY=type(aX)=="table"and table.concat(aX,", ")or(aX or"")
if#aY>=100 then
aY=aY:sub(1,97).."..."
end
aI.Text=#aY~=0 and aY or"..."end
local aY=function()
aN=false
local aY=aC and aW()or aM and aM.Name
G(aB,aC and aY or aY)
aX(aY)
if ay~=nil then
ae[ay]=aY
end end
local aZ=function()
if not aN then
aN=true
task.delay(0.1,aY)
end end
local a_=function(
a_)
if aC then
local a0=not a_.Selected
X.SetOptionValue(a_,a0)
aQ[a_.Name]=a0
else
if aM==a_ then
return nil
elseif aM~=nil then
X.SetOptionValue(aM,false)
end
aM=a_
X.SetOptionValue(a_,true)
end
aZ()end
local a0=function(
a0)
a0=tostring(a0)
if aS[a0]then return end
local a1={
Name=a0,
DisplayName=a0,
Selected=false
}
if aC and aQ[a0]==nil then
aQ[a0]=false
end
aS[a0]=a1
aR[#aR+1]=a1
return a1 end
local a1=function(
a1)
if aO==a1 then return end
if not X then
X=ap()
end
if a1 then
if not X.OpenDropdown(aV)then return end
X.SetHolder(aH)
X.SetMultiSelect(aC)
X.SetOnClicked(a_)
X.SetOptions(aR)
else
X.CloseDropdown()
end
aU(a1)end
local a2=function(
a2, a3)
if a3 and type(a2)=="boolean"then
return a2==true and aR[a3]
end
return if type(a2)=="number"then aR[a2]else aS[tostring(a2)]end
local a3=function(
a3)
a3.Selected=true
if aC then
aQ[a3.Name]=true
else
aM=a3
end end
local a4=function(...)
local a4=a2(...)
if a4 then
a3(a4)
elseif aC and type(...)=="string"then
aP[select(1,...)]=true
end end
local a5=function()
if not aA then return end
for a5=1,(aC and#aA or 1)do
a4(aA[a5],a5)
end end
local a6=function(
a6)
local a7=table.find(aR,a6)
if a7 then
table.remove(aR,a7)
end
if a6.Instance then
a6.Instance:Destroy()
end
aS[a6.Name]=nil end
local a7=function(
a7)
if aC then
local a8=a7.Name
return(aQ[a8]or aP[a8])==true
else
return aM and aM.Name==a7.Name
end end

aL.ADD_DROPDOWN_OPTION=function(a8)
if type(a8)=="table"then
for a9=1,#a8 do
aL:Add(a8[a9])
end
return nil
end
local a9=a0(a8)
if a9 then
if aL.Opened then
X.CreateOptionTemplate(a9,true)
end
if a7(a9)then
a3(a9)
if a9.Instance then
X.SetOptionValue(a9,a9.Selected)
end
end
aZ()
end
end

aL.REMOVE_DROPDOWN_OPTION=function(a8)
local a9=aS[tostring(a8)]
if a9 then
a6(a9)
end
end

aL.CLEAR_DROPDOWN=function()
for a8=#aR,1,-1 do
local a9=aR[a8]
if a9.Instance then
a9.Instance:Destroy()
end
aS[a9.Name]=nil
aR[a8]=nil
end
aM = nil
aQ = {}
aP = {}

if aL.Opened then
X.Clear()
end

aX("")
end

do
if az then
for a8=1,#az do
a0(az[a8])
end
end

if type(aA)=="table"then
a5()
elseif type(aA)=="string"or type(aA)=="number"then
local a8=a2(aA)
if a8 then
a3(a8)
end
end

if aC then
local a8=aW()
task.defer(G,aB,a8)
aX(a8)
else
local a8=aM
local a9=a8 and a8.Name or""
task.defer(G,aB,a9)
aX(a9)
end
end

u(aE.Activated,function()
a1(not aO)
end)

return aL
end

function ah:Destroy()
assert(type(self)=="table"and self.IS_A_TAB,`"Tab.Destroy". {tostring(self)} is not a tab`)
if self.IS_DESTROYED then return end
local av=table.find(S,self)
assert(av,`"Tab.Destroy". failed to destroy '{self.Title}'`)

table.remove(S,av)

for aw,ax in T[self]do
ax:Destroy()
end

V[self]:destroy()

T[self]=nil
V[self]=nil

setmetatable(self,nil)
end

function ah:SetVisible(av)
assert(type(av)=="boolean",`"Tab.SetVisible[param 1]". 'boolean' extected, got {typeof(av)}`)

for aw,ax in T[self]do
ax.Visible=av
end
end

function ah:Select()
if ac==self then
return nil
end

if ac then
U[ac].Unselect()
end

ac=self
U[ac].Select()
end

function ai:SetTitle(av)
assert(type(av)=="string",`"Option.SetTitle". 'string' expected, got {typeof(av)}`)
assert(self.TITLE_LABEL,`"Option.SetTitle". cannot change this option name {self.KIND}:{self.Title}`)

self.TITLE_LABEL.Text=av
self.Title=av
return self
end

function ai:SetDescription(av)
assert(av==nil or type(av)=="string",`"Option.SetDescription". 'string', or 'nil' expected, got {typeof(av)}`)
assert(self.DESCRIPTION_LABEL,`"Option.SetDescription". cannot change this option description {self.KIND}:{self.Title}`)

self.DESCRIPTION_LABEL.Text=av
self.Description=av
return self
end

function ai:SetVisible(av)
assert(typeof(self.VISIBLE_ELEMENT)=="Instance",`"Option.SetVisible". cannot change this option visibility {self.KIND}:{self.Title}`)
assert(type(av)=="boolean",`"Option.SetVisible". 'boolean' expected, got {typeof(av)}`)

self.VISIBLE_ELEMENT.Visible=av
end

function ai:Destroy()
assert(typeof(self.DESTROY_ELEMENT)=="Instance",`"Option.Destroy". cannot destroy this option {self.KIND}:{self.Title}`)

self.DESTROY_ELEMENT:Destroy()
setmetatable(self,nil)

self.Destroyed=true
end

function ai:AddCallback(av)
assert(self.CALLBACKS,"\"Option.AddCallback\". cannot add callback to this option.")
assert(type(av)=="function",`"Option.AddCallback[param 1]". 'function' expected, got {typeof(av)}`)

table.insert(self.CALLBACKS,av)
return self
end

ai.NewCallback=ai.AddCallback
ai.SetContent=ai.SetDescription
ai.SetDesc=ai.SetDescription

function aj:CreateMobileMinimizer(av)
local aw=E("ImageButton",I,{
Size=UDim2.fromOffset(35,35),
Position=UDim2.fromScale(0.17,0.28),
AnchorPoint=Vector2.new(0.5,0.5),
AutoButtonColor=false,
ThemeTag={
BackgroundColor3="Colors.Buttons.Default"
}
})

u(aw.Activated,function()
ag:Minimize()
end)

av.Elements={}

if av.Corner then
av.Elements.Corner=av.Corner
av.Corner=nil
end

if av.Stroke then
av.Elements.Stroke=av.Stroke
av.Stroke=nil
end

D.Draggable(aw,ad,0.5)
D.SetProperties(aw,av)

return aw
end

function aj:SetKeyCode(av)
assert(au(av),`"Minimizer.SetKeyCode[param 1]". 'KeyCode' expected, got {typeof(av)}`)

self.KeyCode=av
end

function ag:SelectTab(av)
local aw=type(av)=="number"and S[av]

if type(av)=="table"and av.IS_A_TAB then
aw=av
end

if aw then
aw:Select()
elseif not aw then
assert(type(av)=="number",`"Window.SelectTab" number or tab expected, got {typeof(av)}`)
assert(av>0,`"Window.SelectTab" the number must be greater than 0, value: {av}`)
assert(av==math.floor(av),`"Winow.SelectTab" floor number expected, got {av}`)

self.SelectedTab=av
end
end

function ag:Minimize()
ab.Visible=not ab.Visible
end

function ag:MakeTab(av)
local aw=av[1]or av.Name or av.Title
local ax=av[2]or av.Icon or av.Image

assert(type(aw)=="string",`"Tab.Title" 'string' expected, got {typeof(aw)}`)
assert(ax==nil or type(ax)=="string",`"Tab.Icon" 'string' expected, got {typeof(ax)}`)

local ay=setmetatable({
Selected=self.SelectedTab==#S+1,
Icon=s:GetIconByName(ax),
Title=aw,

Parent=self,
IS_A_TAB=true
},ah)

local az=self:GetElements()
local aA=az.TabsContainer
local aB=az.ContainerHolder

local aC,aD,aE=al(self,ay,aA)

local aF=J(aD,"Size",UDim2.new(1,0,1,0),0.3)
local aG=UDim2.new(1,0,1,150)

local aH=0.45

local aI={
J(aE,"BackgroundTransparency",0,aH),
J(aE,"Size",UDim2.fromOffset(4,13),aH)
}

local aJ={
J(aE,"BackgroundTransparency",1,aH),
J(aE,"Size",UDim2.fromOffset(4,4),aH)
}

local aK=C:new()
V[ay]=aK local aL=function(

aL)
for aM=1,#aL do
aL[aM]:Play()
end end local aM=function()



aL(aI)
ay.Selected=true
aK:changeRendering(true)
aK:update()
aD.Parent=aB
aD.Size=aG
aF:Play()end local aN=function()



aL(aJ)
ay.Selected=false
aD.Parent=nil
aK:changeRendering(false)end


U[ay]=table.freeze{
Unselect=aN,
Select=aM
}

T[ay]=table.freeze{
SelectTabButton=aC,
Container=aD
}

table.insert(S,ay)

u(aC.Activated,function()
ay:Select()
end)

if ay.Selected then
ay:Select()
end

return ay
end

function ag:StartWindow(av)
local aw=av.MinimizeButton
local ax=av.MainFrame
local ay=av.Resizers
local az=av.TopBar

local aA=av.SubTitle
local aB=av.Title

Y=av.Dropdowns
ab=av.MainFrame
ad=av.UIScale
ae=av.Flags

local aC=ax.Size
local aD=0

function ag:MinimizeButton()
if(tick()-aD)<0 then
return false
end

if self.Minimized then
aw.Image="rbxassetid://10734896206"
J(ax,"Size",aC,0.25):Play()
else
aC=ax.Size
aw.Image="rbxassetid://10734924532"
J(ax,"Size",UDim2.fromOffset(ax.Size.X.Offset,az.Size.Y.Offset),0.25):Play()
end

for aE,aF in ay do
aF.Visible=self.Minimized
end

self.Minimized=not self.Minimized
aD=tick()+0.5

return true
end

function ag:GetTitle()
return aB.Text
end

function ag:GetSubTitle()
return aA.Text
end

function ag:SetTitle(aE)
assert(type(aE)=="string",`"Window.SetTitle". 'string' expected, got {typeof(aE)}`)
assert(#aE>0,"\"Window.SetTitle\". the new 'Title' is too short.")

aB.Text=aE
end

function ag:SetSubTitle(aE)
assert(type(aE)=="string",`"Window.SetSubTitle". 'string' expected, got {typeof(aE)}`)
assert(#aE>0,"\"Window.SetSubTitle\". the new 'SubTitle' is too short.")

aA.Text=aE
end

W=E("Frame",I,{
Size=UDim2.new(0,280,1,0),
Position=UDim2.fromScale(1,0),
AnchorPoint=Vector2.new(1,0),
BackgroundTransparency=1,
Elements={
Padding={
PaddingBottom=UDim.new(0,20)
},
ListLayout={
HorizontalAlignment=Enum.HorizontalAlignment.Center,
VerticalAlignment=Enum.VerticalAlignment.Bottom,
SortOrder=Enum.SortOrder.LayoutOrder,
Padding=UDim.new(0,20)
}
}
})

aa=E("TextButton","OutBox",{
Size=UDim2.fromScale(1,1),
BackgroundTransparency=0.3,
AutoButtonColor=false,
Text="",
ThemeTag={
BackgroundColor3="Colors.Buttons.Default"
},
Childs={
ax:FindFirstChildOfClass"UICorner":Clone(),
E("Frame","Template",{
Size=UDim2.new(0.35,60,0.20,80),
Position=UDim2.fromScale(0.5,0.5),
AnchorPoint=Vector2.new(0.5,0.5),
Active=true,
Elements={
Corner=UDim.new(0,6),
Gradient={
Rotation=45,
ThemeTag={
Color="Colors.Background"
}
}
},
Childs={
E("TextLabel","Title",{
Size=UDim2.new(1,-20,0,20),
TextTruncate=Enum.TextTruncate.AtEnd,
TextSize=15,
Position=UDim2.new(0.5,0,0,28),
AnchorPoint=Vector2.new(0.5,0),
BackgroundTransparency=1,
ThemeTag={
Font="Font.ExtraBold",
TextColor3="Colors.Text.Default"
}
}),
E("TextLabel","Description",{
Position=UDim2.new(0.5,0,0,46),
Size=UDim2.new(1,-20,0,0),
AnchorPoint=Vector2.new(0.5,0),
TextWrapped=true,
TextSize=11,
AutomaticSize=Enum.AutomaticSize.Y,
BackgroundTransparency=1,
ThemeTag={
TextColor3="Colors.Text.Darker",
Font="Font.Medium"
}
}),
E("Frame","Options",{
Size=UDim2.new(1,-20,0.15,18),
Position=UDim2.new(0.5,0,1,-10),
AnchorPoint=Vector2.new(0.5,1),
BackgroundTransparency=1,
Elements={
Padding={
PaddingLeft=UDim.new(0,10),
PaddingRight=UDim.new(0,10),
PaddingBottom=UDim.new(0,30),
PaddingTop=UDim.new(0,30)
},
ListLayout={
HorizontalAlignment=Enum.HorizontalAlignment.Right,
VerticalAlignment=Enum.VerticalAlignment.Center,
FillDirection=Enum.FillDirection.Horizontal
}
}
})
}
})
}
})

aa.Template:SetAttribute("OriginalSize",aa.Template.Size)

u(aa.Activated,function()
if Z~=nil and not Z.Closing and not Z.Closed then
Z:Close()
end
end)

ag.StartWindow=nil
end

function ag:DeleteFlags()
return ae()
end

function ag:SetFlag(av,aw)
assert(type(av)=="string",`"Window.SetFlag[param 1]". 'string' expected, got {typeof(av)}`)

if at[typeof(aw)]~=true then
local ax={}

for ay,az in at do
table.insert(ax,ay)
end

return error(`"Window.SetFlag[param 2]". '{table.concat(ax,"', '")}' expected, got {typeof(aw)}`,2)
end

ae[av]=aw
end

function ag:GetFlag(av)
return ae[av]
end

function ag:ReadFile(av)
assert(type(av)=="string",`"Window.ReadFile[param 1]". 'string' expected, got {typeof(av)}`)
av=`{self.ScriptFolder}/{av}`

if f~=nil and(isfile==nil or not isfile(av))then
return f(av)
end
end

function ag:WriteFile(av,aw)
assert(type(av)=="string",`"Window.WriteFile[param 1]". 'string' expected, got {typeof(av)}`)
av=`{self.ScriptFolder}/{av}`

if aw~=nil and type(aw)~="string"then
error(`"Window.WriteFile[param 2]". 'string', or 'nil' expected, got {typeof(aw)}`,2)
end

if aw==nil then
if c~=nil then
c(`{self.ScriptFolder}/{av}`)
return true
end
else
if e~=nil then
z(`{self.ScriptFolder}/{av}`)
return true
end
end

return false
end

function ag:NewMinimizer(av)
local aw=type(av)=="table"and(av[1]or av.KeyCode)or av

if not au(aw)then
error(`"Window.NewMinimizer.KeyCode". 'KeyCode' expected, got {typeof(aw)}`,2)
end

local ax=setmetatable({
KeyCode=aw
},aj)

u(i.InputBegan,function(ay)
if ay.KeyCode==ax.KeyCode then
ag:Minimize()
end
end)

return ax
end

function ag:Dialog(av)
if self.Minimized then
while not self:MinimizeButton()do task.wait()end
end

if Z then
Z:Close(true)
end

local aw=av.Title or av.Name
local ax=av.Content or av.Description
local ay=av.Options

assert(type(aw)=="string",`"Window.Dialog.Title". 'string' expected, got {typeof(aw)}`)
assert(type(ax)=="string",`"Window.Dialog.Content". 'string' expected, got {typeof(ax)}`)
assert(type(ay)=="table",`"Window.Dialog.Options". 'table' expected, got {typeof(ay)}`)
assert(#ay>0,"\"Window.Dialog.Options\". requires one or more options.")local az=function()


local az=aa.Template
local aA=az.Description
local aB=az.Title

local aC=az:GetAttribute"OriginalSize"
local aD=UDim2.new(aC.X.Scale*1.2,aC.X.Offset,aC.Y.Scale*1.2,aC.Y.Offset)

az.Size=aD
aa.Parent=ab
aA.Text=ax
aB.Text=aw

J(az,"Size",aC,0.3):Play()

local aE=ak.Dialog.new(aA,aB)
aE.NEW_SIZE=aD
aE.TEMPLATE=az

for aF,aG in az.Options:GetChildren()do
if aG:IsA"GuiObject"then
aG:Destroy()
end
end

for aF=#ay,1,-1 do
aE:NewOption(ay[aF])
end

return aE end


Z=az()
return Z
end

function ag:SetNotifyDefaultIcon(av)
assert(type(av)=="string",`"Window.SetNotifyDefaultIcon[param 1]". 'string' expected, got {typeof(av)}`)

af=av
end

function ag:Notify(av)
if type(av)~="table"then
av={}
end

local aw=av[1]or av.Name or av.Title
local ax=av[2]or av.Content
local ay=av[3]or av.Icon or av.Image
local az=av[4]or av.Duration or av.Countdown or av.Time

if self.NOTIFICATION_GROUP then
if az==nil then az=self.Duration end
if ax==nil then ax=self.Content end
if aw==nil then aw=self.Title end
if ay==nil then ay=self.Icon end
end

assert(type(aw)=="string",`"Window.Notify.Title". 'string' expected, got {typeof(aw)}`)
assert(type(ax)=="string",`"Window.Notify.Content". 'string' expected, got {typeof(aw)}`)
assert(ay==nil or type(ay)=="string",`"Window.Notify.Icon". 'nil' or 'string' expected, got {typeof(ay)}`)

if az~=nil and type(az)~="number"then
error(`"Window.Notify.Time". 'number', or 'nil' expected, got {typeof(az)}`,2)
elseif az==nil then
az=5
end

local aA=E("Frame","Notification",W,{
Size=UDim2.new(0.85,0,0,60),
BackgroundTransparency=1,
AutomaticSize=Enum.AutomaticSize.Y
})

local aB=E("TextButton",aA,{
AutomaticSize=Enum.AutomaticSize.Y,
Size=UDim2.fromScale(1,1),
AutoButtonColor=false,
Text="",
ThemeTag={
BackgroundTransparency="BackgroundTransparency"
},
Elements={
Corner=UDim.new(0,9),
Gradient={
Rotation=45,
ThemeTag={
Color="Colors.Background"
}
}
}
})

local aC=E("UIScale",aA)

local aD=E("Frame","Holder",aB,{
AutomaticSize=Enum.AutomaticSize.Y,
BackgroundTransparency=1,
Size=UDim2.fromScale(1,1),
Elements={
ListLayout={
SortOrder=Enum.SortOrder.LayoutOrder,
VerticalAlignment=Enum.VerticalAlignment.Center,
Padding=UDim.new(0,4)
},
Padding={
PaddingBottom=UDim.new(0,8),
PaddingTop=UDim.new(0,8),
PaddingLeft=UDim.new(0,40)
}
}
})

local aE=E("TextLabel",aD,{
Size=UDim2.new(1,0,0,20),
TextTruncate=Enum.TextTruncate.AtEnd,
TextXAlignment=Enum.TextXAlignment.Left,
TextYAlignment=Enum.TextYAlignment.Bottom,
BackgroundTransparency=1,
TextSize=14,
ThemeTag={
TextColor3="Colors.Text.Default",
Font="Font.Bold"
}
})

local aF=E("TextLabel",aD,{
Size=UDim2.new(1,0,0,20),
TextXAlignment=Enum.TextXAlignment.Left,
TextYAlignment=Enum.TextYAlignment.Top,
AutomaticSize=Enum.AutomaticSize.Y,
BackgroundTransparency=1,
TextWrapped=true,
TextSize=12,
ThemeTag={
TextColor3="Colors.Text.Dark",
Font="Font.Normal"
}
})

local aG=E("ImageLabel",aB,{
Size=UDim2.fromOffset(24,24),
Position=UDim2.new(0,8,0.5,0),
AnchorPoint=Vector2.new(0,0.5),
BackgroundTransparency=1,
ThemeTag={
ImageColor3="Colors.Icons"
}
})

local aH=E("TextLabel",aB,{
Size=UDim2.new(0,40,0,16),
Position=UDim2.new(1,-10,0,8),
AnchorPoint=Vector2.new(1,0),
BackgroundTransparency=1,
TextSize=10,
ThemeTag={
TextColor3="Colors.Text.Darker",
Font="Font.Normal"
}
})

local aI=false

local aJ=J(aC,"Scale",1.22,0.35)
local aK=J(aC,"Scale",1.00,0.35)

local aL=setmetatable({
TITLE_LABEL=aE,
DESCRIPTION_LABEL=aF,
VISIBLE_ELEMENT=aA,
DESTROY_ELEMENT=aA,
NOTIFICATION=aB,

Kind="Notification",
Closed=false,
Parent=self
},ai)

function aL:Close()
if self.Closed==true then return end

self:Destroy()
self.Closed=true

local aM=J(aB,"Position",UDim2.fromScale(3,0),0.8)
aM:Play()
aM.Completed:Wait()
aA:Destroy()
end local aM=function()


ay=s:GetIconByName(ay or af)
aG.Image=ay

if not O(ay)then
aG.Visible=false
aD.UIPadding.PaddingLeft=UDim.new(0,15)
end

aB.Position=UDim2.fromScale(3,0)
J(aB,"Position",UDim2.fromScale(0,0),0.35):Play()

aE.Text=aw
aF.Text=ax

local aM=aB.MouseLeave

while az>0 do
aH.Text=Q(az)
if aI==true then aM:Wait()end
az-=task.wait()
end

aL:Close()end


u(aB.MouseButton1Down,function()aJ:Play()aI=true end)
u(aB.MouseLeave,function()aK:Play()aI=false end)

task.defer(aM)

return aL
end

function ag:NewNotifyGroup(av)
local aw=av[1]or av.Name or av.Title
local ax=av[2]or av.Content
local ay=av[3]or av.Icon or av.Image
local az=av[4]or av.Duration or av.Countdown or av.Time

if aw~=nil and type(aw)~="string"then
error(`"Window.NewNotifyGroup.Title". 'string', or 'nil' expected, got {typeof(aw)}`,2)
end

if ax~=nil and type(ax)~="string"then
error(`"Window.NewNotifyGroup.Content". 'string', or 'nil' expected, got {typeof(ax)}`,2)
end

if ay~=nil and type(ay)~="string"then
error(`"Window.NewNotifyGroup.Icon". 'string', or 'nil' expected, got {typeof(ay)}`,2)
end

if az~=nil and type(az)~="number"then
error(`"Window.NewNotifyGroup.Time". 'number', or 'nil' expected, got {typeof(az)}`,2)
end

return{
NOTIFICATION_GROUP=true,
Notify=ag.Notify,

Duration=az,
Content=ax,
Title=aw,
Icon=ay,
}
end

function ag:GetTabByTitle(av)
assert(type(av)=="string",`"Window.GetTabByTitle[param 1]". 'string' expected, got {typeof(av)}`)

for aw=1,#S do
if S[aw].Title==av then
return S[aw]
end
end
end

ag.NewNotificationGroup=ag.NewNotifyGroup
ag.SetDefaultNotifyIcon=SetNotifyDefaultIcon
ag.GetTabByName=ag.GetTabByTitle
ag.Notificafion=ag.Notify

R.Window=ag
end local aa=function(

aa, ab)
local ac=ab.Size.Y.Offset
local ad=UDim2.new(0,aa.TabSize or s.Default.TabSize,1,-ac)
local ae=UDim2.new(1,-ad.X.Offset,1,-ac)

local af=E("ScrollingFrame","TabsScroll",{
AutomaticCanvasSize=Enum.AutomaticSize.Y,
ScrollingDirection=Enum.ScrollingDirection.Y,
Position=UDim2.new(0,0,1,0),
AnchorPoint=Vector2.new(0,1),
ScrollBarThickness=2.2,
BackgroundTransparency=1,
ScrollBarImageTransparency=0.2,
CanvasSize=UDim2.new(),
BorderSizePixel=0,
Size=ad,
ThemeTag={
ScrollBarImageColor3="Colors.ScrollBar"
},
Elements={
Padding={
PaddingLeft=UDim.new(0,10),
PaddingRight=UDim.new(0,10),
PaddingTop=UDim.new(0,10),
PaddingBottom=UDim.new(0,10)
},
ListLayout={
Padding=UDim.new(0,5)
}
}
})

local ag=E("Frame","Containers",{
Size=ae,
AnchorPoint=Vector2.new(1,1),
Position=UDim2.new(1,0,1,0),
BackgroundTransparency=1,
ClipsDescendants=true
})

return af,ag end


function s:GetIconByName(ab)
if ab==nil then return end
assert(ab,`"Library.GetIconByName". 'string' expected, got {typeof(ab)}`)

if O(ab)or#ab==0 then
return ab
end

local ac=M(ab)

if self.Icons[ac]then
return"rbxassetid://"..self.Icons[ac]
end

for ad,ae in self.Icons do
if ad:find(ac,1,true)then
return"rbxassetid://"..ae
end
end
end

function s:IsValidTheme(ab)
assert(type(ab)=="string",`"Library.IsValidTheme". string extected, got {typeof(ab)}`)

return self.Themes[ab]~=nil
end

function s:GetThemes()
local ab={}
for ac,ad in self.Themes do
table.insert(ab,ac)
end
return ab
end

function s:GetTheme(ab)
assert(ab==nil or type(ab)=="string",`"Library.GetTheme". 'string' expected, got {typeof(ab)}`)

if ab==nil then
return self.CurrentTheme
end

local ac=self.Themes[ab]
assert(ac~=nil,`"Library.GetTheme". theme not found: {ab}`)
return ac
end

function s:SetTheme(ab)
assert(type(ab)=="string",`"Library.SetTheme". string extected, got {typeof(ab)}`)
local ac=self.Themes[ab]
assert(ac,`"Library.SetTheme". theme not found: {ab}`)

self.CurrentTheme=ac
self.WindowSettings.SelectedTheme=ac.Name

C:update()
end

function s:SetUIScale(ab)
local ac=B.MIN_SCALE
local ad=B.MAX_SCALE

assert(type(ab)=="number",`"Library.SetUIScale". 'number' expected, got {typeof(ab)}`)
assert(ab>=ac and ab<=ad,`"Library.SetUIScale". Min Scale: {ac}, Max Scale: {ad}`)

I.Scale.Scale=P(ab)
end

function s:GetMaxScale()
return B.MAX_SCALE
end

function s:GetMinScale()
return B.MIN_SCALE
end

function s:GetCurrentTheme()
if not self.LOADED_UI_LIBRARY then
return error("failed to get current theme: UI is not loaded",2)
end
return self.CurrentTheme
end

function s:Destroy()
for ab,ac in self.Connections do
ac:Disconnect()
end

if I and I:GetAttribute"UID"==self.SCREENGUI_UID then
pcall(I.Destroy,I)
end
end

function s:MakeWindow(ab)
if self.LOADED_UI_LIBRARY then
return error("you can create only 1 Window",2)
end

local ac=math.random()
I:SetAttribute("UID",ac)
self.SCREENGUI_UID=ac
I:ClearAllChildren()

local ad=E("UIScale","Scale",I,{
Scale=P(1)
})

local ae={
Title=ab[1]or ab.Name or ab.Title,
SubTitle=ab[2]or ab.SubName or ab.SubTitle,
ScriptFolder=ab[3]or ab.ScriptFolder or ab.FolderName
}

assert(type(ae.Title)=="string",`"Window.Title". 'string' expected, got {typeof(ae.Title)}`)
assert(type(ae.SubTitle)=="string",`"Window.SubTitle". 'string' expected, got {typeof(ae.SubTitle)}`)

if ae.ScriptFolder~=nil and type(ae.ScriptFolder)~="string"then
return error(`"Window.ScriptFolder". 'string', or nil expected, got {typeof(ae.ScriptFolder)}`,2)
end

if ae.ScriptFolder~=nil and string.find(ae.ScriptFolder,"/")then
return error("\"Window.ScriptFolder\" is not valid, unexpected char \"/\"",2)
end

local af=(function()
local af=ae.ScriptFolder
local ag=false

local ah,ai=pcall(function()
return af and k:JSONDecode(f(`{af}/LibrarySettings.json`))
end)

if type(ai)~="table"then
ai={}
end local aj=function()


ag=false

return pcall(function()
return z(`{af}/LibrarySettings.json`,k:JSONEncode(ai))
end)end local ak=function(


ak, al, am)
rawset(ai,al,am)

if af and not ag then
ag=true
task.delay(0.5,aj)
end end


return setmetatable({},{
__newindex=ak,
__index=ai
})
end)()

local ag=(function()
local ag=ae.ScriptFolder
local ah=false

local ai,aj=pcall(function()
return ag and k:JSONDecode(f(`{ag}/ScriptFlags.json`))
end)

if type(aj)~="table"then
aj={}
end local ak=function()


ah=false

return pcall(function()
z(`{ag}/ScriptFlags.json`,k:JSONEncode(aj))
end)end local al=function(


al, am, an)
rawset(aj,am,an)

if ag and not ah then
ah=true
task.delay(0.5,ak)
end end local am=function()



table.clear(aj)
return pcall(function()
return ag and c(`{ag}/ScriptFlags.json`)
end)end


return setmetatable({},{
__newindex=al,
__call=am,
__index=aj
})
end)()

self.ThemesObjects=C
self.WindowSettings=af
self.Flags=ag

self.Icons=(function()
local ah=ae.ScriptFolder

local ai,aj=pcall(function()
return loadstring(f(`{ah}/Icons.lua`))()
end)

if ai and type(aj)=="table"then
return aj
end

local ak=`https://raw.githubusercontent.com/{self.Information.GitHubOwner}`
local al=`{ak}/Library/refs/heads/main/redz-V5-remake/Utils/Icons.lua`
local am local an=function()


return z(`{ah}/Icons.lua`,am)end


local ao,ap=pcall(function()
am=game:HttpGet(al)
return loadstring(am)()
end)

if ao and type(ap)=="table"then
if type(am)=="string"then
pcall(an)
end

return ap
end

return{}
end)()

if type(af.SelectedTheme)=="string"and self:IsValidTheme(af.SelectedTheme)then
self:SetTheme(af.SelectedTheme)
else
self:SetTheme(self.Default.Theme)
end

self.LOADED_UI_LIBRARY=true

local ah=self.Default.UISize

if af and type(af.UISize)=="table"then
local ak,al=unpack(af.UISize)

if type(ak)=="number"and type(al)=="number"then
local am=I.AbsoluteSize
ak=math.clamp(ak,430,1000)
al=math.clamp(al,200,500)
ah=UDim2.fromOffset(ak,al)
end
end

local ak=E("Frame","Window",I,{
Position=UDim2.new(0.5,-ah.X.Offset/2,0.5,-ah.Y.Offset/2),
Active=true,
Size=ah,
ThemeTag={
BackgroundTransparency="BackgroundTransparency"
},
Elements={
Corner=UDim.new(0,8),
Gradient={
Rotation=45,
ThemeTag={
Color="Colors.Background"
}
}
}
})

u(ak.Destroying,function()
self:Destroy()
end)

u(I:GetAttributeChangedSignal"UID",function()
self:Destroy()
ak:Destroy()
end)

D.Draggable(ak,ad,0.5)

local al=E("Folder","Components",ak)
local am=E("Folder","Dropdowns",I)

local an=E("Frame","TopBar",al,{
Size=UDim2.new(1,0,0,28),
BackgroundTransparency=1
})

local ao=E("TextLabel","Title",an,{
TextXAlignment=Enum.TextXAlignment.Left,
AutomaticSize=Enum.AutomaticSize.XY,
Position=UDim2.new(0,15,0.5,0),
AnchorPoint=Vector2.new(0,0.5),
Text=ae.Title,
TextSize=12,
BackgroundTransparency=1,
ThemeTag={
TextColor3="Colors.Text.Default",
Font="Font.Bold"
},
Childs={
E("TextLabel","SubTitle",{
Size=UDim2.fromScale(0,1),
AutomaticSize="X",
AnchorPoint=Vector2.new(0,1),
Position=UDim2.new(1,5,0.9),
Text=ae.SubTitle,
BackgroundTransparency=1,
TextXAlignment="Left",
TextYAlignment="Bottom",
TextSize=8,
ThemeTag={
TextColor3="Colors.Text.Dark",
Font="Font.Normal"
}
})
}
})

local ap=E("Folder","Buttons",an,{
Childs={
E("ImageButton","Close",{
Size=UDim2.new(0,18,0,18),
Position=UDim2.new(1,-10,0.5),
AnchorPoint=Vector2.new(1,0.5),
BackgroundTransparency=1,
BackgroundColor3=Color3.fromRGB(255,35,35),
AutoButtonColor=false,
ThemeTag={
Image="Icons.Close"
},
Elements={
Corner=UDim.new(0.2,0)
}
}),
E("ImageButton","Minimize",{
Size=UDim2.new(0,18,0,18),
Position=UDim2.new(1,-35,0.5),
AnchorPoint=Vector2.new(1,0.5),
BackgroundTransparency=1,
BackgroundColor3=Color3.new(1,1,1),
Image="rbxassetid://10734896206",
AutoButtonColor=false,
Elements={
Corner=UDim.new(0.2,0)
}
})
}
})

local aq=ap.Minimize
local ar=ap.Close

local as=setmetatable(ae,{
__index=R.Window
})

local at,au=aa(af,an)

at.Parent=al
au.Parent=al

local av=table.freeze{
ContainerHolder=au,
TabsContainer=at,
Components=al,
MainFrame=ak
}

function as:GetElements()
return av
end

local aw=E("Frame","ControlWindowSize",ak,{
Size=UDim2.new(0,35,0,35),
Position=ak.Size,
AnchorPoint=Vector2.new(0.8,0.8),
BackgroundTransparency=1,
Active=true,
Elements={
Corner=UDim.new(0,6)
},
ThemeTag={
BackgroundColor3="Colors.OnPrimary"
}
})

local ax=E("Frame","ControlTabsSize",ak,{
Size=UDim2.new(0,16,0.75,-30),
Position=UDim2.new(0,at.Size.X.Offset,0.5,15),
AnchorPoint=Vector2.new(0.5,0.5),
BackgroundTransparency=1,
Active=true,
Elements={
Corner=UDim.new(0,6)
},
ThemeTag={
BackgroundColor3="Colors.OnPrimary"
}
})local ay=function(

ay)
local az=ay:GetAttribute"Resizing"
ay:SetAttribute("Resizing",tick())

if az and(tick()-az)<=0.1 then
return nil
end

J(ay,"BackgroundTransparency",0.5,0.3):Play()
while tick()-ay:GetAttribute"Resizing"<=0.1 do task.wait()end
J(ay,"BackgroundTransparency",1,0.4):Play()end


u(aw:GetPropertyChangedSignal"Position",function()
ay(aw)
local az=aw.Position
ak.Size=az
af.UISize={az.X.Offset,az.Y.Offset}
end)

u(ax:GetPropertyChangedSignal"Position",function()
ay(ax)
local az=ax.Position
at.Size=UDim2.new(0,az.X.Offset,1,-an.Size.Y.Offset)
au.Size=UDim2.new(1,-at.Size.X.Offset,1,-an.Size.Y.Offset)
af.TabSize=az.X.Offset
end)

D.Draggable(aw,ad,0.68,function(az,aA,aB,aC)
return UDim2.fromOffset(math.clamp(aA,430,1000),math.clamp(aC,200,500))
end)

D.Draggable(ax,ad,0.68,function(aA,aB)
return UDim2.new(0,math.clamp(aB,135,210),0.5,15)
end)

local aA={
Title="Close Window?",
Content="You Want Close UI?",
Options={
{
Title="Yes",
Callback=function()self:Destroy()end
},
{
Title="No"
}
}
}

u(aq.MouseEnter,function()aq.BackgroundTransparency=0.65 end)
u(aq.MouseLeave,function()aq.BackgroundTransparency=1.00 end)

u(ar.MouseEnter,function()ar.BackgroundTransparency=0.65 end)
u(ar.MouseLeave,function()ar.BackgroundTransparency=1.00 end)

as.SetUIScale=self.SetUIScale
as.SUBTITLE_LABEL=ao.SubTitle
as.TITLE_LABEL=ao

local aB=as:StartWindow{
Resizers={aw,ax},
MinimizeButton=aq,
Dropdowns=am,
MainFrame=ak,
TopBar=an,

SubTitle=ao.SubTitle,
Title=ao,

UIScale=ad,
Flags=ag
}

u(aq.Activated,function()
as:MinimizeButton()
end)

u(ar.Activated,function()
as:Dialog(aA)
end)

return as
end

return s
]==]Ky[24]=D[Ky[25]]Ky[26]=D[Ky[27]]Ky[29]=Ky[26][Ky[29]]Ky[27]={Ky[29](Ky[26],Ky[28])}Ky[25]=Ky[24](o(Ky[27]))Ky[32]="Script Sike Hub Blox Fruits"Ky[28]="Sike Hub [NEW]"Ky[34]="Color3"Ky[33]="Enum"Ky[24]=Ky[25]()Ky[37]="_G"Ky[25]="MakeWindow"Ky[27]="Title"Ky[29]="SubTitle"Ky[26]={[Ky[27]]=Ky[28],[Ky[29]]=Ky[30],[Ky[31]]=Ky[32]}Ky[25]=Ky[24][Ky[25]]Ky[25]=Ky[25](Ky[24],Ky[26])Ky[26]=Q()x[Ky[26]]=Ky[25]Ky[29]="KeyCode"Ky[25]=x[Ky[26]]Ky[32]=D[Ky[33]]Ky[33]="KeyCode"Ky[31]=Ky[32][Ky[33]]Ky[32]="LeftControl"Ky[30]=Ky[31][Ky[32]]Ky[31]="BackgroundColor3"Ky[27]="NewMinimizer"Ky[27]=Ky[25][Ky[27]]Ky[28]={[Ky[29]]=Ky[30]}Ky[27]=Ky[27](Ky[25],Ky[28])Ky[33]=D[Ky[34]]Ky[30]="rbxassetid://80579379284759"Ky[29]="Image"Ky[34]="fromRGB"Ky[32]=Ky[33][Ky[34]]Ky[34]=0 Ky[33]=Ky[32](Ky[34],Ky[35],Ky[36])Ky[25]="CreateMobileMinimizer"Ky[25]=Ky[27][Ky[25]]Ky[28]={[Ky[29]]=Ky[30];[Ky[31]]=Ky[33]}Ky[25]=Ky[25](Ky[27],Ky[28])Ky[30]="BloxFruits_"Ky[33]="playerUser"Ky[29]=Q()Ky[28]="Config Sike Hub"x[Ky[29]]=Ky[28]Ky[32]=D[Ky[33]]Ky[33]="_Config.json"Ky[31]=Ky[32]..Ky[33]Ky[28]=Ky[30]..Ky[31]Ky[33]="/"Ky[31]=x[Ky[29]]Ky[32]=Ky[33]..Ky[28]Ky[30]=Ky[31]..Ky[32]Ky[31]=Q()x[Ky[31]]=Ky[30]Ky[32]="_G"Ky[30]=D[Ky[32]]Ky[32]="Settings"Ky[36]=D[Ky[37]]Ky[34]=I Ky[37]="Settings"Ky[35]=Ky[36][Ky[37]]I=Ky[35]and 9860668 or 9988348 Ky[33]=Ky[35]end else E="CurrentLocation"d=x[l[1]]I=2471022 e="GetAttribute"e=d[e]e=e(d,E)d="Cursed Ship"P=e==d S=P end end end end else if I<6819857 then if I<6787449 then if I<6779157 then if I<6763762 then if I<6761367 then I=x[l[1]]n={I}I=D["ijNOTtPsTnEIt"]else I=D["dW1z704K1Ut6"]n={}end else if I<6767112 then I=Ky[150]I=Ky[147]and 10322817 or 3172348 else I=Y and 15353288 or 16499995 end end else if I<6782827 then if I<6781596 then I=9874852 else Qy=x[r]ry=Qy()I=11131303 end else I=9854041 end end else if I<6803762 then if I<6801574 then if I<6798893 then Ky[51]="NameMon"Ky[45]="Military Soldier"Ky[53]="CFrame"Ky[48]="Mon"D[Ky[48]]=Ky[45]Ky[48]=1 Ky[50]="NameQuest"Ky[49]="LevelQuest"Ky[55]=8480.642578125 D[Ky[49]]=Ky[48]Ky[49]="MagmaQuest"Ky[54]=18.754501342773 I=15652541 Ky[56]=8473.73046875 D[Ky[50]]=Ky[49]Ky[50]="Military Soldier"D[Ky[51]]=Ky[50]Ky[52]=D[Ky[53]]Ky[53]="new"Ky[51]=Ky[52][Ky[53]]Ky[53]=-5314.8203125 Ky[52]=Ky[51](Ky[53],Ky[54],Ky[55])Ky[54]="CFrame"Ky[51]="CFrameQuest"D[Ky[51]]=Ky[52]Ky[53]=D[Ky[54]]Ky[54]="new"Ky[51]=Ky[53][Ky[54]]Ky[54]=-5579.1435546875 Ky[55]=78.354362487793 Ky[53]=Ky[51](Ky[54],Ky[55],Ky[56])Ky[51]="CFrameMon"D[Ky[51]]=Ky[53]else r="✅ Spawn"n="Update"J="Status Frozen Dimension:"I=x[l[1]]n=I[n]n=n(I,J,r)I=13244182 end else Y="_G"S=D[Y]Y="HopFruits"I=1317244 s=S[Y]r=s end else if I<6815452 then if I<6808119 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Ussop Island"I=n==J I=I and 3582759 or 6938624 else r="Hop"I=D[r]r=I()I=5402196 end else n="pcall"I=D[n]J=B(7772858,{l[1],l[2],l[3],l[4],l[5];l[6],l[7],l[8]})n=I(J)I=625304 end end end else if I<6872715 then if I<6839590 then if I<6836599 then if I<6824505 then x[r]=z I=x[r]I=I and 6374238 or 4673632 else Ky[478]=7.02769976e-05 Ky[468]="Mon"Ky[465]="Coral Pirate"D[Ky[468]]=Ky[465]Ky[468]=2 Ky[479]=.945506752 Ky[469]="LevelQuest"Ky[471]="NameMon"D[Ky[469]]=Ky[468]I=7654952 Ky[470]="NameQuest"Ky[469]="SubmergedQuest1"D[Ky[470]]=Ky[469]Ky[470]="Coral Pirate"Ky[473]="CFrame"Ky[475]=9261.865234375 D[Ky[471]]=Ky[470]Ky[472]=D[Ky[473]]Ky[477]=.325602472 Ky[474]=-2087.7214355469 Ky[473]="new"Ky[482]=-5.01261711e-05 Ky[471]=Ky[472][Ky[473]]Ky[473]=10780.107421875 Ky[472]=Ky[471](Ky[473],Ky[474],Ky[475])Ky[471]="CFrameQuest"Ky[483]=-0.945506752 Ky[474]="CFrame"D[Ky[471]]=Ky[472]Ky[476]=9307.14844 Ky[473]=D[Ky[474]]Ky[475]=-2093.04517 Ky[474]="new"Ky[481]=1 Ky[471]=Ky[473][Ky[474]]Ky[474]=10713.4473 Ky[484]=-5.01261711e-05 Ky[485]=.325602472 Ky[480]=-7.02769976e-05 Ky[473]=Ky[471](Ky[474],Ky[475],Ky[476],Ky[477],Ky[478],Ky[479],Ky[480],Ky[481],Ky[482],Ky[483],Ky[484],Ky[485])Ky[471]="CFrameMon"D[Ky[471]]=Ky[473]end else if I<6838775 then r=nil I=2244155 else j=E I=b I=6166213 end end else if I<6863486 then if I<6847432 then I=10141732 else Ky[159]="MyLevel"Ky[158]=D[Ky[159]]Ky[159]=1049 I=7797998 Ky[157]=Ky[158]<=Ky[159]Ky[153]=Ky[157]end else C="SelectPlayer"Y=D[C]I=8703413 s=Y end end else if I<6891317 then if I<6887887 then if I<6884330 then s="World3"j=D[s]I=j and 5201661 or 7266434 else I=J and 15503776 or 16638060 end else n="pcall"I=D[n]J=R(7086237,{l[1],l[2]})n=I(J)I=2706136 end else if I<6894274 then if I<6892173 then Ky[2]=I Ky[3]=not jy Ky[1]=Ky[3]I=Ky[3]and 10112002 or 4366390 else A="file"I=i i=nil g=a or i a="package"i="coroutine"L="math"p=D[a]a=D[i]V="string"I=6642650 M="table"Ny=Q()y="io"i=D[V]U="os"V=D[L]L=D[M]M=D[U]v={}U=D[y]y=D[A]A={}x[Ny]=v v=x[Y]oy="_G"Gy=D[oy]oy={v(Gy)}Dy=oy[2]X=oy[1]ly=oy[3]end else n="pcall"I=D[n]J=R(1261688,{l[1];l[2]})n=I(J)I=13527317 end end end end end end else if I<7171099 then if I<7020451 then if I<6943604 then if I<6925134 then if I<6917239 then if I<6915411 then if I<6912476 then I=x[l[1]]S=-1667.55688 j="CFrame"r=D[j]j="new"J=r[j]s=872.54248 j=-4607.82275 r={J(j,s,S)}n=I(o(r))I=12007480 else r="SimulationRadius"n="sethiddenproperty"I=D[n]J=x[l[1]]S="math"s=D[S]S="huge"j=s[S]n=I(J,r,j)I=D["312k0wMOVyEB1Y"]n={}end else if I<6915436 then S=j C=x[l[1]]I=Y==C I=I and 11161662 or 12724686 else I=n and 14106030 or 13842867 end end else if I<6923357 then if I<6919100 then I=5389283 g="MaxHealth"b="Health"E=C[b]H=C[g]g=.2 b=H*g e=E>=b P=e else I=854179 end else I=x[l[1]]n=I()I=n and 829845 or 9322547 end end else if I<6930778 then if I<6928772 then if I<6927561 then I=Ky[126]I=Ky[123]and 3994075 or 14302037 else n="pcall"j=h(12690997,{J,l[1]})I=D[n]s={I(j)}r=s[2]n=s[1]j=n n=j I=j and 4026449 or 1105771 end else if I<6930098 then I=x[l[1]]n=I()n={}I=D["ic2JLxB8Auzu"]else I=D["QQS9YipPy1UU"]n={}end end else if I<6937551 then if I<6932096 then n={}I=D["fk6ZI0vdG5dwi"]else I=9962365 end else r="_G"J=D[r]r="ChonDao"n=J[r]J="Mini Sky Island"I=n==J I=I and 15167226 or 5916294 end end end else if I<6988481 then if I<6978409 then if I<6958647 then if I<6947368 then C="v"Y=D[C]j=I C="Parent"S=Y[C]s=not S r=s I=s and 9606120 or 9337076 else j="Exploit không hỗ trợ gửi HTTP Request"n="warn"I=D[n]n=I(j)I=13249253 end else if I<6976390 then Iy=x[r]I=Iy and 16048995 or 12071554 n=Iy else k="Name"P="Fruit"C=S[k]k="find"k=C[k]k=k(C,P)I=7812617 Y=k end end else if I<6983597 then if I<6980649 then n={}I=D["cvusm16kBPO5Gs"]else Ky[141]="MyLevel"Ky[140]=D[Ky[141]]I=1121295 Ky[141]=949 Ky[139]=Ky[140]<=Ky[141]Ky[135]=Ky[139]end else j="Hop"I=D[j]j=I()I=1113168 end end else if I<7006775 then if I<6994954 then if I<6990158 then Ky[6]=I Ky[9]="coroutine"Ky[8]=D[Ky[9]]Ky[7]=Ky[8]~=a Ky[5]=Ky[7]I=Ky[7]and 16414882 or 7338585 else n=x[l[1]]J="FindFirstChild"r="HasBuso"J=n[J]J=J(n,r)I=not J I=I and 2010623 or 8098277 end else I=12385313 end else if I<7015366 then if I<7010812 then Ky[189]="MyLevel"Ky[188]=D[Ky[189]]Ky[189]=1200 Ky[187]=Ky[188]>=Ky[189]Ky[183]=Ky[187]Ky[186]=I I=Ky[187]and 12031483 or 10997267 else Ky[90]=I Ky[93]="MyLevel"Ky[92]=D[Ky[93]]Ky[93]=550 Ky[91]=Ky[92]>=Ky[93]I=Ky[91]and 14860797 or 10707521 Ky[87]=Ky[91]end else Ky[408]=I Ky[411]="MyLevel"Ky[410]=D[Ky[411]]Ky[411]=2350 Ky[409]=Ky[410]>=Ky[411]I=Ky[409]and 12288938 or 5976382 Ky[405]=Ky[409]end end end end else if I<7098992 then if I<7063070 then if I<7042464 then if I<7028235 then if I<7026267 then x[r]=Iy X=1 Ny=x[L]v=Ny+X A=y[v]w=e+A A=256 I=w%A e=I v=x[V]I=338723 A=E+v v=256 w=A%v E=w else C=x[l[2]]k="Team"Y=C[k]C="Name"S=Y[C]Y="Pirates"s=S==Y I=s and 2271721 or 13706641 end else if I<7032454 then I=6292006 g="Character"z="HumanoidRootPart"H=k[g]g="FindFirstChild"g=H[g]g=g(H,z)E=g else I=nil n={I}I=D["askc7EVaPsJv2N"]end end else if I<7054322 then if I<7048430 then I=r I=J and 12150536 or 2432233 else g=I I=E and 3288681 or 4809202 H=E end else J=G[1]n="_G"I=D[n]r=J n="ChangeBuff"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="ChangeBuff"r=J J=nil I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["yl4AKrzee56yjZ"]end end else if I<7086693 then if I<7069821 then if I<7064637 then I=false n={I}I=D["P6wLidBeZS9kn"]else I=11973704 end else if I<7076893 then z=I F="FindFirstChild"q="Humanoid"F=P[F]F=F(P,q)I=F and 10630472 or 4808951 g=F else j="_G"r=D[j]j="StartDungeon"J=r[j]I=J and 10061326 or 2085672 n=J end end else if I<7096491 then if I<7089264 then k="_G"C=D[k]k="SelectMaterial"Y=C[k]C="Angel Wings"S=Y==C I=S and 15876859 or 16710046 else I=D["tSmAH8KE7eAJAp"]n={}end else I=nil n={I}I=D["dTH2zmgRaUF8o"]end end end else if I<7125782 then if I<7103584 then if I<7100781 then if I<7099851 then I=16324968 s=nil S=nil else I=9278334 H="_G"b=D[H]H="FarmDungeon"E=b[H]e=not E P=e end else if I<7101365 then S=B(10197533,{l[4]})j=Q()x[j]=n n="pcall"I=D[n]Y={I(S)}s=Y[2]n=Y[1]S=n n=S I=S and 14646548 or 273 else I=3470189 J=nil end end else if I<7124187 then if I<7106148 then s=I e="HasNearMob"d=D[e]e="Parent"P=d[e]S=not P j=S I=S and 6553452 or 13049817 else I=C and 8007551 or 8017287 end else I=13527317 end end else if I<7151713 then if I<7142920 then if I<7130893 then Ky[99]="table"Ky[98]=D[Ky[99]]Ky[100]="Raidslist"Ky[91]=Ky[95]Ky[99]="insert"Ky[97]=Ky[98][Ky[99]]I=9280606 Ky[99]=D[Ky[100]]Ky[91]=nil Ky[98]=Ky[97](Ky[99],Ky[96])Ky[96]=nil else C="World2"Y=true D[C]=Y k="seaText"C="Sea: 2"I=2531507 D[k]=C end else I="topQ"k="titQ"D[I]=s C=D[k]Y=not C S=Y I=Y and 1142430 or 3374397 end else if I<7167950 then if I<7153701 then I=false n={I}I=D["3MXo5LOFRdsGVh"]else I=n and 14166565 or 10191572 end else sy=my I=Ry I=2313901 end end end end end else if I<7304564 then if I<7245391 then if I<7213258 then if I<7199335 then if I<7187260 then if I<7177886 then I=D["HgCDmORzob6s"]n={}else J=G[1]n="_G"I=D[n]n="SelectMob"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="SMob"r=J I[n]=r n="SaveSettings"J=nil I=D[n]n=I()I=D["wuc3AlduP7a79P"]n={}end else if I<7194630 then j="CFrame"I=x[l[1]]r=D[j]j="new"J=r[j]j=-6127.654296875 s=15.9517621994 S=-5040.2861328125 r={J(j,s,S)}n=I(o(r))I=12007480 else J="_G"n=D[J]J="AutoAgility"I=n[J]I=I and 2807994 or 4945873 end end else if I<7209298 then if I<7199888 then q="PrimaryPart"I=8764579 F=H[q]g=F else I=P I=13716187 C=k end else I=13614454 end end else if I<7237729 then if I<7229569 then if I<7222217 then I=Ky[378]I=Ky[375]and 4307504 or 9730945 else P="_G"I=6520873 k=D[P]P="Auto_Rainbow_Haki"C=k[P]Y=not C s=Y end else if I<7231327 then n={Y,S}I=D["EXaXKWS2GavrJ"]else j="_G"r=D[j]j="SelectWeaponEquip"J=r[j]r="Gun"I=J==r I=I and 15560847 or 11227000 end end else if I<7242015 then if I<7240364 then I=6432667 J=nil else r="_G"J=D[r]r="ChonDao"n=J[r]J="Colosseum"I=n==J I=I and 10098266 or 13938157 end else g=21.315273284912 E="task"e=D[E]E="wait"j=e[E]E=.3 F=-1818 e=j(E)z=-1818.8760986328 j=x[l[6]]H="CFrame"b=D[H]H="new"E=b[H]H=4028.5385742188 b={E(H,g,z)}g="Vector3"z=21 e=j(o(b))H=D[g]g="new"b=H[g]g=4028 H=b(g,z,F)z="Position"g=x[l[1]]b=g[z]E=H-b b="Magnitude"e=E[b]E=5 j=e<=E I=j and 8877002 or 13990218 end end end else if I<7282442 then if I<7257990 then if I<7250443 then if I<7248688 then C=I E="v"e=D[E]E="Humanoid"d=e[E]e="Health"P=d[e]d=0 k=P<=d I=k and 11697223 or 14719168 Y=k else n="pcall"J=u(12107947,{l[1],l[2];l[3],l[4]})I=D[n]n=I(J)I=4948821 end else if I<7256565 then J="_G"n=D[J]J="AntiBan"I=n[J]I=I and 13340773 or 4892511 else s="Status Cake Prince:"j="Update"C="MobKillCake"I=x[l[2]]j=I[j]Y=D[C]C="/500"S=Y..C j=j(I,s,S)j="CakeReadySpawn"I=false D[j]=I I=8325979 end end else if I<7269683 then if I<7262539 then H="GetAttribute"b=x[l[9]]g="CurrentLocation"H=b[H]H=H(b,g)b="Sealed Cavern"E=H~=b j=E I=9316742 else I=8810732 end else r=x[l[1]]s="IslandRaiding"j="GetAttribute"j=r[j]j=j(r,s)r=false J=j==r I=J and 1808503 or 2083203 n=J end end else if I<7292011 then if I<7288117 then if I<7287011 then I=2559396 else s="Update"j=x[l[2]]Y="✅️ Spawn"S="Status Cake Prince:"s=j[s]s=s(j,S,Y)I=7370982 s="CakeReadySpawn"j=false D[s]=j end else n="pcall"I=D[n]J=W(4889555,{l[1]})n=I(J)I=5104444 end else if I<7303725 then if I<7295352 then J="task"n=D[J]J="wait"I=n[J]J=3 n=I(J)I=n and 2584948 or 5069987 else j=nil C=nil n={}S=c(S)J=nil I=D["IwFMQNiVNvL6QB"]s=c(s)Y=c(Y)r=nil end else I=914913 end end end end else if I<7368276 then if I<7337017 then if I<7326860 then if I<7312482 then if I<7310969 then Ky[18]="Mon"Ky[24]=967.68072509766 Ky[15]="Dark Master"Ky[19]="LevelQuest"Ky[26]=-357.35885620117 D[Ky[18]]=Ky[15]Ky[18]=2 Ky[21]="NameMon"D[Ky[19]]=Ky[18]Ky[25]=-741.99621582031 Ky[20]="NameQuest"Ky[23]="CFrame"Ky[19]="SkyQuest"D[Ky[20]]=Ky[19]Ky[20]="Dark Master"D[Ky[21]]=Ky[20]Ky[22]=D[Ky[23]]Ky[23]="new"Ky[21]=Ky[22][Ky[23]]Ky[23]=-4749.3466796875 Ky[22]=Ky[21](Ky[23],Ky[24],Ky[25])Ky[24]="CFrame"Ky[21]="CFrameQuest"I=15652541 D[Ky[21]]=Ky[22]Ky[23]=D[Ky[24]]Ky[24]="new"Ky[21]=Ky[23][Ky[24]]Ky[24]=-5309.0234375 Ky[25]=525.58447265625 Ky[23]=Ky[21](Ky[24],Ky[25],Ky[26])Ky[21]="CFrameMon"D[Ky[21]]=Ky[23]else n="_G"I=D[n]J=G[1]r=J n="UnbreakableSkill"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J J=nil n="UnbreakSkill"I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["nUTI9edhMy2dQC"]end else if I<7321900 then Y=nil I=10041722 S=nil else J="task"n=D[J]J="wait"I=n[J]J=1 n=I(J)I=n and 13427663 or 12885066 end end else if I<7332351 then if I<7327022 then Ky[3]="MyLevel"Ky[2]=D[Ky[3]]Ky[3]=119 Ky[1]=Ky[2]<=Ky[3]sy=Ky[1]I=9658523 else k=nil C=nil Y=nil I=13777592 end else I=Jy Qy="insert"Jy=L[Qy]Dy={ny;xy,Jy}ny=x[Y]ry={ny(Dy)}xy=ry[1]I=5446939 Jy=ry[2]Qy=ry[3]end end else if I<7342779 then if I<7340524 then if I<7337734 then I=C I=Y and 16670417 or 15665830 else Ky[8]=I Ky[11]="string"Ky[10]=D[Ky[11]]Ky[9]=Ky[10]~=i I=Ky[9]and 2902668 or 3492285 Ky[7]=Ky[9]end else r,S=j(J,r)I=r and 11733906 or 9787851 end else if I<7355941 then if I<7344911 then C,d=k(Y,C)I=C and 13925789 or 145120 else I=D["OdiLpDcDMexS4"]n={}end else b="_G"E=D[b]b="FarmRaid"e=E[b]d=not e I=6275004 k=d end end end else if I<7399339 then if I<7376991 then if I<7374622 then if I<7372892 then I=8325979 else Ky[72]="World3"Ky[71]=D[Ky[72]]I=Ky[71]and 11819709 or 16667624 end else if I<7375327 then I=12669929 else n={}I=D["UK1h51jfxauyA"]end end else if I<7395329 then if I<7380574 then I=D["E0saU486m3Wr"]r=nil J=nil n={}j=nil else J="_G"n=D[J]J="AutoFishing"I=n[J]I=I and 9377073 or 11379350 end else J=Q()x[J]=G[1]n="pcall"r=Q()s=R(9967771,{J,r})x[r]=G[2]I=D[n]S={I(s)}n=S[1]s=n j=S[2]n={j}I=D["uNyurtBtWQy1"]end end else if I<7408534 then if I<7405611 then if I<7401839 then j="task"r=D[j]j="wait"I=r[j]j=.2 r=I(j)s="v"r="KillMobAlive"Y="_G"C="v"I=D[r]j=D[s]S=D[Y]Y="Cake"s=S[Y]r=I(j,s)Y=D[C]C="HumanoidRootPart"S=Y[C]Y="Position"s=S[Y]C="Position"Y=x[l[6]]S=Y[C]j=s-S s="Magnitude"r=j[s]j=50 I=r<=j I=I and 14844028 or 11574487 else z="v"E=I g=D[z]z="Parent"H=g[z]b=not H e=b I=b and 8472125 or 1997539 end else J=G[1]n="_G"r=J I=D[n]n="Fog"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="Fogg"I[n]=r n="SaveSettings"I=D[n]n=I()I=J and 10284692 or 12327045 end else if I<7417388 then if I<7413018 then I=x[l[1]]j="CFrame"r=D[j]j="new"s=7.39224768 J=r[j]S=5354.99268 j=-2850.20068 r={J(j,s,S)}n=I(o(r))I=12007480 else n="RedeemCode"I=R(10441666,{})D[n]=I n="pairs"I=D[n]j=x[l[1]]s={I(j)}I=11361829 r=s[3]J=s[2]n=s[1]j=n end else J="game"n=D[J]J="Players"r="SelectPlayer"I=n[J]J=D[r]n="FindFirstChild"n=I[n]n=n(I,J)I=n and 14088950 or 3996027 end end end end end end end else if I<8023074 then if I<7766558 then if I<7630053 then if I<7525119 then if I<7479077 then if I<7454097 then if I<7437969 then if I<7423292 then I=s and 3884525 or 13810220 S=n n=s else S,k=Y(s,S)I=S and 9912527 or 7151717 end else if I<7439478 then I=7068652 else Y=nil s=nil S=nil I=12058298 end end else if I<7474170 then if I<7463402 then j=I S="nextPageCursor"s=J[S]I=s and 9068634 or 5219146 r=s else Ky[86]="Dough King"Ky[77]="Hydra Leader"Ky[76]="Stone"I=16760217 Ky[78]="Kilo Admiral"Ky[87]="Tyrant of the Skies"Ky[84]="Cake Queen"Ky[83]="Soul Reaper"Ky[79]="Captain Elephant"Ky[81]="rip_indra True Form"Ky[80]="Beautiful Pirate"Ky[85]="Cake Prince"Ky[82]="Longma"Ky[75]={Ky[76];Ky[77],Ky[78];Ky[79];Ky[80];Ky[81];Ky[82];Ky[83],Ky[84];Ky[85];Ky[86];Ky[87]}Ky[76]="tableBoss"D[Ky[76]]=Ky[75]end else I=5176492 end end else if I<7515357 then if I<7493521 then if I<7481173 then n="_G"I=D[n]n="AimbotSkill"J=G[1]r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="AimSkill"r=J I[n]=r n="SaveSettings"I=D[n]J=nil n=I()I=D["Mc8nnbf8i41Rha"]n={}else n="wait"J=.2 I=D[n]n=I(J)I=n and 16375044 or 7540403 end else if I<7499848 then n=#J r=1 I=n+r n=0 J[I]=n r=100000000 j=r n=1 r=1 I=2408889 s=r r=0 S=s<r r=n-s else Jy=x[Y]ry="S"Qy="S"xy=g(Jy,Qy)jy="what"cy="what"Qy=u(12480914,{})Jy=g(Qy,ry)ry=xy[jy]jy=Jy[cy]Qy=ry==jy I=Qy and 6782415 or 11131303 end end else if I<7521877 then if I<7520403 then j=s I=S I=14964827 else j="CFrame"I=x[l[1]]s=531.82073974609 r=D[j]j="new"S=-7579.22265625 J=r[j]j=-13274.528320313 r={J(j,s,S)}n=I(o(r))I=12007480 end else J="_G"n=D[J]J="Random_Auto"I=n[J]I=I and 7834601 or 6840293 end end end else if I<7576210 then if I<7562276 then if I<7528545 then if I<7526301 then I=r I=6416639 n=J else H="_G"b=k[H]I=6642430 H="SendHitsToServer"E=b[H]d=E end else if I<7541862 then I=D["ZXEvgKzMgVvL"]n={}else I=15656068 E="StateFishing"e=D[E]d=not e k=d end end else if I<7572602 then if I<7568640 then r=x[l[2]]j="FindFirstChild"j=r[j]j=j(r,J)n=j I=16090483 else E=x[l[4]]b="LEGACY_BELI_ITEMS"e=E[b]b="StorageKey"E=P[b]d=e[E]e="Price"I=d[e]d=I E=d>=J I=E and 8535921 or 16599519 e=E end else r=s I=S I=s and 11085113 or 11468958 end end else if I<7595958 then if I<7590538 then if I<7587164 then j="Position"r=J[j]S="Position"s=x[l[1]]j=s[S]n=r-j j="Sit"r="Magnitude"I=n[r]n=x[l[2]]r=I I=n[j]I=I and 102336 or 9764105 else n="pairs"I=D[n]j=x[l[1]]S="GetChildren"S=j[S]s={S(j)}j={I(o(s))}r=j[3]I=7702438 n=j[1]J=j[2]j=n end else J=G[1]n=x[l[1]]r="IsInitialized"I=n[r]I=I and 11652837 or 14178354 end else if I<7623680 then if I<7613861 then Y="Remotes"S=x[l[3]]s=S[Y]S="CommF_"j=s[S]Y="Progress"s="InvokeServer"s=j[s]S="EliteHunter"s=s(j,S,Y)j=30 r=s>=j J=r I=r and 14295873 or 2508755 else s=Y I=C I=3602019 end else J="HasPlayerAimbot"I=D[J]J="MousePos"D[J]=I I=15671404 end end end end else if I<7687132 then if I<7660075 then if I<7652698 then if I<7636604 then if I<7634911 then r="_G"J=D[r]r="ChonDao"n=J[r]J="MarineFord"I=n==J I=I and 16668774 or 7240698 else n={}I=D["cc6hV4UzrgC4"]end else if I<7650678 then P=I E="StateFishing"e=D[E]E="Idle"d=e==E k=d I=d and 15656068 or 7543517 else I=n and 14928201 or 15212693 end end else if I<7659546 then if I<7655881 then I=425602 else S=nil s=nil I=2324598 end else I=x[l[2]]n="Destroy"n=I[n]n=n(I)I=4935269 end end else if I<7670466 then if I<7661999 then if I<7660718 then I=4314405 else p=x[l[4]]z=n a="Character"q=p[a]F=H~=q n=F I=F and 16573363 or 12069438 end else if I<7664362 then I=Ky[300]I=Ky[297]and 12526092 or 8728996 else j=Y I=C I=13555130 end end else if I<7685911 then if I<7680971 then r="GetAttribute"J=x[l[2]]j="CurrentLocation"r=J[r]r=r(J,j)J="Dimensional Shift"I=r==J I=I and 8360165 or 8925180 else b="Remotes"E=x[l[8]]I=7969119 e=E[b]E="CommF_"j=e[E]b="TeleportBack"E="RaceV4Progress"e="InvokeServer"e=j[e]e=e(j,E,b)end else n="ipairs"I=D[n]Y="GetChildren"J=G[1]s=x[l[1]]Y=s[Y]S={Y(s)}s={I(o(S))}r=s[2]j=s[3]n=s[1]s=n I=15363931 end end end else if I<7726309 then if I<7716022 then if I<7702445 then if I<7694816 then I=j I=J and 14145028 or 14046981 else r,S=j(J,r)I=r and 12311009 or 13243087 end else if I<7707579 then g="Fishman Captain"F="CFrame"H="Fishman Raider"b={H;g}a=-8443.332 H="MobMaterialFarm"q=331.7976 D[H]=b z=D[F]F="new"g=z[F]F=-10948.232 I=2555784 p=-8864.882 z=g(F,q,p)q="CFrame"F=D[q]q="new"p=331.7976 g=F[q]q=-10525.732 F={g(q,p,a)}g="PosMobMaterial"H={z,o(F)}D[g]=H else n="Tool"J=G[1]I="IsA"I=J[I]I=I(J,n)I=I and 14892018 or 8850412 end end else if I<7723900 then if I<7721971 then Ky[415]="LevelQuest"Ky[417]="NameMon"Ky[411]="Candy Rebel"Ky[414]="Mon"D[Ky[414]]=Ky[411]Ky[416]="NameQuest"Ky[414]=2 D[Ky[415]]=Ky[414]Ky[415]="ChocQuest2"D[Ky[416]]=Ky[415]Ky[416]="Candy Rebel"D[Ky[417]]=Ky[416]Ky[421]=-12774.502929688 Ky[419]="CFrame"Ky[418]=D[Ky[419]]Ky[420]=30.693693161011 Ky[419]="new"Ky[417]=Ky[418][Ky[419]]Ky[419]=150.50663757324 Ky[418]=Ky[417](Ky[419],Ky[420],Ky[421])Ky[417]="CFrameQuest"D[Ky[417]]=Ky[418]Ky[420]="CFrame"Ky[421]=77.247680664063 Ky[419]=D[Ky[420]]Ky[420]="new"Ky[422]=-12876.547851563 Ky[417]=Ky[419][Ky[420]]Ky[420]=134.86563110352 Ky[419]=Ky[417](Ky[420],Ky[421],Ky[422])Ky[417]="CFrameMon"I=7654952 D[Ky[417]]=Ky[419]else e="Vector3"n="LeftClickRemote"I=k[n]E=-0.5 b=-0.1 d=D[e]n="FireServer"e="new"P=d[e]n=I[n]e=.12 d=P(e,E,b)e=true P=1 n=n(I,d,P,e)I=4978587 end else I=Ky[72]I=Ky[69]and 844916 or 187181 end end else if I<7743728 then if I<7736612 then if I<7734673 then Y="v"I=x[l[3]]S=D[Y]s={}j=I(s,S)I=6445842 else I=D["J7tuw2jfmivk"]n={}end else S="Type"s=D[S]S="Above"n=s==S I=n and 10559010 or 15531138 end else if I<7765271 then if I<7757098 then I=2578258 else r="task"n=D[r]r="wait"I=n[r]r=.2 n=I(r)n="pcall"s="getsenv"I=D[n]j=D[s]s={I(j,J)}n=s[1]j=n n=j r=s[2]I=j and 15285136 or 16506269 end else Ky[429]="MyLevel"Ky[428]=D[Ky[429]]Ky[426]=I Ky[429]=2425 Ky[427]=Ky[428]>=Ky[429]I=Ky[427]and 1469756 or 5282989 Ky[423]=Ky[427]end end end end end else if I<7899968 then if I<7834479 then if I<7806102 then if I<7789271 then if I<7772733 then if I<7768904 then j="GetMobAlive"S="Captain Elephant"s={S}I=D[j]j=I(s)I="v"s="v"D[I]=j I=D[s]I=I and 13150915 or 1226382 else I=n and 4507488 or 10874190 end else if I<7777447 then j="_G"r=D[j]j="Cake"J=r[j]n=J I=J and 11486297 or 1853029 else s,C=S(j,s)I=s and 13825394 or 1803657 end end else if I<7795853 then if I<7792427 then n=x[l[1]]I=not n I=I and 2982130 or 15920933 else J=u(5756133,{l[1]})n="pcall"I=D[n]n=I(J)I=14226040 end else I=Ky[156]I=Ky[153]and 16514306 or 1662112 end end else if I<7819138 then if I<7815775 then if I<7813205 then I=Y and 7954577 or 15635315 else I=5171019 Ky[441]="MyLevel"Ky[440]=D[Ky[441]]Ky[441]=2524 Ky[439]=Ky[440]<=Ky[441]Ky[435]=Ky[439]end else if I<7816162 then J="Pls Select Boss"I=x[l[2]]r=""n="Update"n=I[n]n=n(I,J,r)I=5588492 else I=Y and 9577999 or 11879814 end end else if I<7828119 then if I<7825732 then C="_G"s="task"k="v"j=D[s]s="wait"I=j[s]s=.2 j=I(s)j="KillMobAlive"S="v"I=D[j]s=D[S]Y=D[C]C="FarmRaid"S=Y[C]j=I(s,S)C=D[k]k="HumanoidRootPart"Y=C[k]C="Position"k="Position"S=Y[C]C=x[l[2]]Y=C[k]s=S-Y S="Magnitude"j=s[S]s=50 I=j<=s I=I and 7730591 or 6445842 else I=8894319 end else S="FoundPad"s=D[S]S="DungeonSettingsChanged"j=s[S]q="_G"S="Difficulty"C=D[q]q="DifficultyDungeon"Y=C[q]s="FireServer"s=j[s]s=s(j,S,Y)S=1 s="wait"j=D[s]s=j(S)I=4421825 end end end else if I<7879467 then if I<7858710 then if I<7849540 then if I<7845174 then J=x[l[1]]r="Modules"n=J[r]j="Purchase"J="Net"I=n[J]n="FindFirstChild"J="RF/GachaNetworkRF"S="ZiolesGacha"r="Context"n=I[n]n=n(I,J)s="BoxName"J={[r]=j;[s]=S}I="InvokeServer"I=n[I]I=I(n,J)J=3 n="wait"I=D[n]n=I(J)I=6840293 else Y,P=C(S,Y)I=Y and 14993710 or 1732323 end else if I<7853037 then n="GetMobAlive"r="MobMaterialFarm"I=D[n]J=D[r]n=I(J)I="v"J="v"D[I]=n I=D[J]I=I and 8268243 or 8138541 else n="Type"J=G[1]I=J j="_G"D[n]=I r=D[j]j="Settings"n=r[j]j=J r="MethodFarm"n[r]=j r="SaveSettings"n=D[r]J=nil I=D["1MlLWcWS34ns6"]r=n()n={}end end else if I<7873079 then if I<7864206 then X=x[r]I=6647989 Dy=X()else n={}I=D["m7zwFNINIkKh"]end else Ky[345]="MyLevel"Ky[344]=D[Ky[345]]Ky[345]=2050 Ky[343]=Ky[344]>=Ky[345]Ky[339]=Ky[343]Ky[342]=I I=Ky[343]and 4416575 or 12925124 end end else if I<7887627 then if I<7887140 then if I<7880301 then n="Hop"I=D[n]n=I()n={}I=D["nXqiR8aBmCJQFB"]else I=D["LWIbxFqtjjubM"]n={}end else e=I b="Temple"E=Y==b j=E I=E and 4288480 or 16633163 end else if I<7896956 then if I<7888031 then e="EntranceTeleporter"I=15256532 d="FindFirstChild"d=Y[d]d=d(Y,e)C=d else b="DistanceChest"E="NearDistanceChest"e=D[E]I=346477 E=D[b]d=e<E k=d end else I=12327045 end end end end else if I<7969165 then if I<7946092 then if I<7918745 then if I<7908245 then if I<7907247 then C="CheckItemPlayer"S=I Y=D[C]k="Fist of Darkness"C=Y(k)s=C I=C and 348264 or 5006570 else C="rbxassetid://112260905957264"S="Done True Triple Katana"j="Notification Sike Hub"r="Title"n="Notify"Y="Image"k="Duration"I=x[l[3]]P=5 n=I[n]s="Content"J={[r]=j,[s]=S,[Y]=C;[k]=P}n=n(I,J)I=5817881 end else if I<7910030 then n="Underwater City"s=n C="CFrame"P=1956.3343505859 Y=D[C]C="new"S=Y[C]k=10.300932884216 C=61171.5546875 Y=S(C,k,P)r=Y k="Vector3"P=6.7369995117188 C=D[k]d=-1926.2139892578 k="new"S=C[k]I=13734230 k=3864.6879882813 C=S(k,P,d)j=C else I=16165150 end end else if I<7929055 then if I<7925254 then Ky[60]="Mon"Ky[68]=1493.3590087891 Ky[63]="NameMon"Ky[57]="Fishman Warrior"D[Ky[60]]=Ky[57]Ky[60]=1 Ky[61]="LevelQuest"Ky[65]="CFrame"Ky[62]="NameQuest"D[Ky[61]]=Ky[60]Ky[61]="FishmanQuest"D[Ky[62]]=Ky[61]Ky[62]="Fishman Warrior"D[Ky[63]]=Ky[62]Ky[64]=D[Ky[65]]Ky[65]="new"Ky[67]=1631.5725097656 Ky[63]=Ky[64][Ky[65]]Ky[65]=61402.93359375 Ky[66]=25.217861175537 I=15652541 Ky[64]=Ky[63](Ky[65],Ky[66],Ky[67])Ky[63]="CFrameQuest"D[Ky[63]]=Ky[64]Ky[66]="CFrame"Ky[65]=D[Ky[66]]Ky[66]="new"Ky[63]=Ky[65][Ky[66]]Ky[67]=96.343109130859 Ky[66]=60773.9296875 Ky[65]=Ky[63](Ky[66],Ky[67],Ky[68])Ky[63]="CFrameMon"D[Ky[63]]=Ky[65]else n={}I=D["PM617OtyPv4Rk0"]end else J="task"n=D[J]J="wait"I=n[J]J=3 n=I(J)I=n and 10718575 or 13973442 end end else if I<7957557 then if I<7954815 then if I<7952872 then I=889372 else C="CheckFruitsStore"e="Data"Y=D[C]C=Y(S)d=x[l[2]]P=d[e]d="FruitCap"k=P[d]P="Value"Y=k[P]I=C<Y I=I and 12829535 or 10143064 end else I=P Y=k I=11273372 end else if I<7968647 then if I<7962948 then j,S=J(r,j)I=j and 4544482 or 11427900 else j=x[l[2]]s="Data"r=j[s]j="Level"J=r[j]r="Value"n=J[r]J=200 I=n>=J I=I and 14485726 or 9847712 end else I=4570915 end end end else if I<7999753 then if I<7973959 then if I<7972113 then if I<7971157 then I=x[l[2]]J="Status Boss:"n="Update"r="❌ Not Spawn"n=I[n]n=n(I,J,r)I=15830979 else J="_G"n=D[J]J="Auto_StartRaid"I=n[J]I=I and 7279115 or 717879 end else if I<7973259 then I=1622059 else I=9233946 end end else if I<7993413 then if I<7989372 then s=294.38687133789 I=x[l[1]]j="CFrame"r=D[j]j="new"S=-6741.1166992188 J=r[j]j=6148.4116210938 r={J(j,s,S)}n=I(o(r))I=12007480 else s="Saber Expert"j={s}r="GetMobAlive"I=D[r]r=I(j)I=r and 7918489 or 15152001 end else I=true x[l[1]]=I I=D["wBhPgKxvpGBx"]n={}end end else if I<8009498 then if I<8007816 then if I<8004768 then I=15543283 C="_G"Y=D[C]C="Bone"S=Y[C]s=not S r=s else e="Handle"I=true C=x[l[1]]d=Y[e]Y=nil k="CFrame"e="CFrame"J=I P=d[e]C[k]=P I=12482331 S=nil end else s=j C="%s*%b[]"k=""Y="Name"I=S[Y]Y="gsub"Y=I[Y]d="_G"Y=Y(I,C,k)k="table"C=D[k]k="find"I=C[k]P=D[d]d="SelectMob"k=P[d]C=I(k,Y)I=C and 5285714 or 12619075 end else if I<8016706 then if I<8012636 then r=Q()x[r]=n j=x[l[2]]I=j and 3774102 or 7101194 n=j else Ky[247]=5948.7900390625 Ky[241]="LevelQuest"Ky[237]="Pirate Millionaire"Ky[240]="Mon"Ky[245]="CFrame"D[Ky[240]]=Ky[237]Ky[242]="NameQuest"Ky[243]="NameMon"Ky[240]=1 I=7654952 D[Ky[241]]=Ky[240]Ky[241]="PiratePortQuest"D[Ky[242]]=Ky[241]Ky[242]="Pirate Millionaire"D[Ky[243]]=Ky[242]Ky[244]=D[Ky[245]]Ky[245]="new"Ky[243]=Ky[244][Ky[245]]Ky[245]=-449.86624145508 Ky[246]=108.63761138916 Ky[248]=5584.1005859375 Ky[244]=Ky[243](Ky[245],Ky[246],Ky[247])Ky[243]="CFrameQuest"D[Ky[243]]=Ky[244]Ky[246]="CFrame"Ky[245]=D[Ky[246]]Ky[247]=47.30615234375 Ky[246]="new"Ky[243]=Ky[245][Ky[246]]Ky[246]=-245.99638366699 Ky[245]=Ky[243](Ky[246],Ky[247],Ky[248])Ky[243]="CFrameMon"D[Ky[243]]=Ky[245]end else Y=nil S=nil I=15006472 end end end end end end else if I<8257041 then if I<8140853 then if I<8069781 then if I<8056422 then if I<8038550 then if I<8033136 then if I<8027315 then I=b j=E I=6422372 else I=Ky[116]Ky[116]=Q()Ky[117]=I x[Ky[116]]=Ky[115]Ky[119]="sethiddenproperty"Ky[118]=D[Ky[119]]I=Ky[118]and 5111480 or 522947 Ky[115]=Ky[118]end else if I<8035608 then I=D["lhWO1GMZgxfZ"]n={}else s="SelectBoss"r="FindFirstChild"J=x[l[1]]j=D[s]I=14799392 r=J[r]r=r(J,j)n=r end end else if I<8051169 then if I<8046427 then Y="FindFirstChild"s=I S=x[l[3]]Y=S[Y]C="Cake Prince"Y=Y(S,C)I=Y and 4946181 or 4526275 j=Y else J="task"n=D[J]J="wait"I=n[J]J=1 n=I(J)I=n and 6398850 or 5254899 end else r,S=j(J,r)I=r and 9323504 or 4644170 end end else if I<8063020 then if I<8061679 then if I<8057861 then J="_G"n=D[J]J="SaveConfig"I=n[J]I=I and 5774907 or 5511314 else d="FindFirstChild"d=s[d]e="LeftClickRemote"d=d(s,e)I=d and 5783726 or 8494340 end else if I<8062253 then r=x[l[1]]J=not r n=J I=J and 334972 or 11160985 else j=true S="World1"D[S]=j S="Sea: 1"I=2531507 Y="seaText"D[Y]=S end end else if I<8064548 then if I<8063776 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Candy Island"I=n==J I=I and 12573903 or 16761426 else I=14561031 Ky[45]="MyLevel"Ky[44]=D[Ky[45]]Ky[45]=299 Ky[43]=Ky[44]<=Ky[45]Ky[39]=Ky[43]end else n="BlackLeg"J="FishmanKarate"r="Electro"s="Superhuman"j="DragonClaw"S="DeathStep"d="SanguineArt"C="ElectricClaw"Y="SharkmanKarate"P="Godhuman"k="DragonTalon"I={n;J,r;j;s;S,Y;C;k;P,d}J=I I={}n="ipairs"r=Q()x[r]=I I=D[n]S={I(J)}n=S[1]s=S[3]j=S[2]I=5146819 S=n end end end else if I<8114184 then if I<8096515 then if I<8087127 then if I<8078726 then Jy="S"xy=1 ny=g(xy,Jy)xy=not ny I=xy and 198153 or 7514527 else I=nil n={I}I=D["2hEVsb4dTREDIu"]end else if I<8087441 then I=s I=j and 6425306 or 6059939 else r=x[l[1]]s="Shizu"j=r(s)J=not j n=J I=J and 11035953 or 2870155 end end else if I<8102732 then if I<8097942 then s=r Y=x[l[2]]C=Y(S)Y="function"I=C==Y I=I and 15043251 or 9469382 else n={}I=D["QcvKFjhSjF9R9U"]end else z="Health"g=d[z]z="Value"H=g[z]g=0 b=H>g I=2279769 E=b end end else if I<8130898 then if I<8122143 then if I<8119756 then P=Q()d=3 H=R(8840723,{})b="pcall"x[P]=n I=x[C]e=65 n=I(d,e)d=Q()I=0 x[d]=n e=I q="tostring"n=D[b]b={n(H)}n=2 I=0 E=I I={o(b)}b=I I=b[n]n="tonumber"H=I I=D[n]g=x[j]F=D[q]q=F(H)F=":(%d*):"z=g(q,F)g={z()}n=I(o(g))g=Q()x[g]=n n=1 z=x[d]F=z z=1 I=1276320 q=z z=0 p=q<z z=n-q else Y="_G"S=D[Y]Y="HopFruits"s=S[Y]I=756863 r=s end else e=I H="Type"b=k[H]H="PhysicalMoveset"E=b==H I=E and 5074228 or 16126599 d=E end else if I<8138436 then if I<8137630 then I=1538815 s="pairs"k="data"j=D[s]C=J[k]k={j(C)}S=k[2]s=k[1]Y=k[3]else ny=Qy I=ry and 11003685 or 3774765 end else J="ipairs"S="PosMobMaterial"I=D[J]s=D[S]S={I(s)}r=S[2]J=S[1]I=14848165 j=S[3]end end end end else if I<8194174 then if I<8164878 then if I<8153709 then if I<8149854 then if I<8147643 then I=4392677 else n={}I=D["uODKP6lhEJusu"]x[l[2]]=P end else if I<8150822 then H=I F="DungeonTeleported"z=D[F]F="Pad"g=z[F]F="TeleporterBillboard"z="FindFirstChild"z=g[z]z=z(g,F)b=z I=z and 5900012 or 8494942 else Ky[258]="Mon"Ky[259]="NameQuest"Ky[260]="LevelQuest"Ky[261]="NameMon"Ky[266]=513.41412353516 Ky[263]="CFrame"Ky[255]="Dragon Crew Archer"D[Ky[258]]=Ky[255]Ky[258]="DragonCrewQuest"D[Ky[259]]=Ky[258]Ky[259]=2 D[Ky[260]]=Ky[259]Ky[260]="Dragon Crew Archer"Ky[265]=-713.51147460938 D[Ky[261]]=Ky[260]Ky[262]=D[Ky[263]]Ky[263]="new"Ky[264]=127.81645965576 Ky[261]=Ky[262][Ky[263]]Ky[263]=6738.9614257813 Ky[262]=Ky[261](Ky[263],Ky[264],Ky[265])Ky[261]="CFrameQuest"Ky[264]="CFrame"Ky[265]=484.80444335938 D[Ky[261]]=Ky[262]Ky[263]=D[Ky[264]]Ky[264]="new"I=7654952 Ky[261]=Ky[263][Ky[264]]Ky[264]=6817.9125976563 Ky[263]=Ky[261](Ky[264],Ky[265],Ky[266])Ky[261]="CFrameMon"D[Ky[261]]=Ky[263]end end else if I<8156613 then if I<8155837 then I=Ky[294]I=Ky[291]and 2005267 or 4983066 else Y=I e="CheckDestroy"d=D[e]e="Humanoid"P=d[e]d="Health"k=P[d]P=0 C=k<=P S=C I=C and 6388584 or 6323177 end else I=C I=11695744 S=Y end end else if I<8170876 then if I<8170267 then if I<8167872 then I=C I=16603051 n=Y else Y="workspace"n="pairs"J=G[1]I=D[n]S=D[Y]Y="NPCs"s=S[Y]Y="GetChildren"Y=s[Y]S={Y(s)}s={I(o(S))}n=s[1]I=6239001 r=s[2]j=s[3]s=n end else I=x[l[6]]n=I()k=n n=C I=C and 16138307 or 9608248 end else if I<8188213 then if I<8177358 then Dy=nil Qy=nil I=14448761 else J="task"n=D[J]J="wait"I=n[J]J=.1 n=I(J)I=n and 10923687 or 11098843 end else Ky[360]="Mon"Ky[367]=-10965.795898438 Ky[375]=0 Ky[373]=0 I=7654952 Ky[362]="NameQuest"Ky[365]="CFrame"Ky[361]="LevelQuest"Ky[357]="Ice Cream Chef"D[Ky[360]]=Ky[357]Ky[360]=1 D[Ky[361]]=Ky[360]Ky[361]="IceCreamIslandQuest"D[Ky[362]]=Ky[361]Ky[368]=0 Ky[362]="Ice Cream Chef"Ky[369]=0 Ky[366]=65.819526672363 Ky[363]="NameMon"D[Ky[363]]=Ky[362]Ky[370]=-1 Ky[364]=D[Ky[365]]Ky[372]=1 Ky[365]="new"Ky[374]=1 Ky[371]=0 Ky[376]=0 Ky[363]=Ky[364][Ky[365]]Ky[365]=-820.64825439453 Ky[364]=Ky[363](Ky[365],Ky[366],Ky[367],Ky[368],Ky[369],Ky[370],Ky[371],Ky[372],Ky[373],Ky[374],Ky[375],Ky[376])Ky[366]="CFrame"Ky[363]="CFrameQuest"D[Ky[363]]=Ky[364]Ky[365]=D[Ky[366]]Ky[366]="new"Ky[368]=-10919.95703125 Ky[363]=Ky[365][Ky[366]]Ky[367]=65.81957244873 Ky[366]=-872.24658203125 Ky[365]=Ky[363](Ky[366],Ky[367],Ky[368])Ky[363]="CFrameMon"D[Ky[363]]=Ky[365]end end end else if I<8237929 then if I<8219301 then if I<8204532 then if I<8199731 then J=G[1]n=x[l[1]]I=not n I=I and 11395025 or 413772 else E="Name"e="table"d=D[e]S=s e="find"P=d[e]e=Y[E]d=P(J,e)k=not d I=k and 15125072 or 12412971 C=k end else if I<8210745 then I=1907012 S=nil Y=nil else Ky[105]="Raider"Ky[109]="LevelQuest"Ky[108]="Mon"Ky[116]=-0.22495985 Ky[122]=.974368095 Ky[114]=71.7699966 Ky[121]=0 Ky[119]=0 Ky[120]=1 D[Ky[108]]=Ky[105]Ky[108]=1 D[Ky[109]]=Ky[108]Ky[109]="Area1Quest"Ky[110]="NameQuest"Ky[117]=0 Ky[115]=1836.18188 D[Ky[110]]=Ky[109]Ky[111]="NameMon"Ky[118]=-0.974368095 Ky[110]="Raider"Ky[113]="CFrame"D[Ky[111]]=Ky[110]Ky[112]=D[Ky[113]]Ky[124]=-0.22495985 Ky[113]="new"Ky[111]=Ky[112][Ky[113]]I=6121480 Ky[123]=0 Ky[113]=-429.543518 Ky[112]=Ky[111](Ky[113],Ky[114],Ky[115],Ky[116],Ky[117],Ky[118],Ky[119],Ky[120],Ky[121],Ky[122],Ky[123],Ky[124])Ky[114]="CFrame"Ky[115]=52.779319763184 Ky[111]="CFrameQuest"D[Ky[111]]=Ky[112]Ky[116]=2345.7705078125 Ky[113]=D[Ky[114]]Ky[114]="new"Ky[111]=Ky[113][Ky[114]]Ky[114]=-728.32672119141 Ky[113]=Ky[111](Ky[114],Ky[115],Ky[116])Ky[111]="CFrameMon"D[Ky[111]]=Ky[113]end end else if I<8232109 then if I<8222346 then I=22970 else I=d Y=k I=7666175 end else v="CFrame"U="Mon"V="Brute"D[U]=V w="NameMon"Iy="NameQuest"U=2 y="LevelQuest"D[y]=U y="BuggyQuest1"D[Iy]=y Dy=4314.8779296875 Iy="Brute"D[w]=Iy A=D[v]v="new"Ny=17.579452514648 w=A[v]v=-1148.6114501953 X=3857.6650390625 A=w(v,Ny,X)I=15652541 X=34.388469696045 w="CFrameQuest"Ny="CFrame"D[w]=A v=D[Ny]Ny="new"w=v[Ny]Ny=-1439.1307373047 v=w(Ny,X,Dy)w="CFrameMon"D[w]=v end end else if I<8239514 then if I<8239174 then if I<8238869 then n=1 r=r+n I=6070261 else S=609.2800292969 s=306.1306152344 j="CFrame"I=x[l[1]]r=D[j]j="new"J=r[j]j=-281.9370727539 r={J(j,s,S)}n=I(o(r))I=12007480 end else I=11192109 Ky[423]="MyLevel"Ky[422]=D[Ky[423]]Ky[423]=2424 Ky[421]=Ky[422]<=Ky[423]Ky[417]=Ky[421]end else if I<8247526 then if I<8241047 then I=5402196 else r="_G"J=D[r]r="ChonDao"n=J[r]J="Submerged Island"I=n==J I=I and 11568953 or 12033364 end else k="v"C=D[k]s=I k="Parent"Y=C[k]S=not Y j=S I=S and 3163293 or 1867673 end end end end end else if I<8395076 then if I<8331247 then if I<8291186 then if I<8278088 then if I<8268683 then if I<8267930 then I=12724604 S=nil J=nil else I=11225707 end else if I<8273142 then j=nil I=11723566 else Ky[210]="Mon"Ky[217]=33244.125 Ky[211]="LevelQuest"Ky[207]="Ship Officer"D[Ky[210]]=Ky[207]Ky[210]=2 Ky[213]="NameMon"Ky[215]="CFrame"D[Ky[211]]=Ky[210]Ky[212]="NameQuest"Ky[211]="ShipQuest2"D[Ky[212]]=Ky[211]Ky[212]="Ship Officer"D[Ky[213]]=Ky[212]Ky[214]=D[Ky[215]]Ky[215]="new"Ky[213]=Ky[214][Ky[215]]Ky[215]=968.80957 Ky[216]=125.092171 Ky[214]=Ky[213](Ky[215],Ky[216],Ky[217])Ky[216]="CFrame"Ky[213]="CFrameQuest"I=6121480 D[Ky[213]]=Ky[214]Ky[215]=D[Ky[216]]Ky[218]=33315.7265625 Ky[217]=181.4390411377 Ky[216]="new"Ky[213]=Ky[215][Ky[216]]Ky[216]=1036.0179443359 Ky[215]=Ky[213](Ky[216],Ky[217],Ky[218])Ky[213]="CFrameMon"D[Ky[213]]=Ky[215]end end else if I<8290126 then if I<8283774 then I=S j=s I=6309537 else I=J and 7973730 or 3722974 end else j="RaceEnergy"r="FindFirstChild"J=x[l[1]]r=J[r]r=r(J,j)J="Value"n=r[J]J=1 I=n==J I=I and 6506395 or 15423675 end end else if I<8313639 then if I<8296327 then if I<8293433 then x[l[5]]=n I=15212693 J=nil else Ky[243]="MyLevel"Ky[242]=D[Ky[243]]Ky[243]=1524 Ky[241]=Ky[242]<=Ky[243]Ky[237]=Ky[241]I=15085024 end else if I<8309848 then s="wait"I=D[s]S=.1 s=I(S)I=14442984 else F=z I=14919319 end end else if I<8324581 then if I<8318339 then J=G[1]j="_G"r=D[j]j="FastAttack"n=r[j]I=not n I=I and 13708363 or 4980430 else I=D["IgJ88KvwJSo6"]S=nil J=nil k=nil C=nil Y=nil s=nil n={}j=nil r=nil end else I=D["gGcHJSrzc8cF"]n={}end end end else if I<8360456 then if I<8339418 then if I<8333060 then if I<8332471 then r,S=j(J,r)I=r and 1333193 or 16348678 else d=n I=R(10251968,{J})e=Q()x[e]=I n="ChildAdded"E=K(7715087,{e})I=d[n]n="Connect"n=I[n]n=n(I,E)n=x[l[5]]E="CharacterAdded"d=nil I=n[E]E=R(1453148,{e})n="Connect"n=I[n]e=c(e)n=n(I,E)n="rz_FastAttack"I=x[l[1]]d=x[J]I[n]=d I=x[J]n={I}I=D["7KkeXjtItIJALs"]end else if I<8337508 then I=7540403 else J="ipairs"I=D[J]Y="GetChildren"s=x[l[4]]Y=s[Y]S={Y(s)}s={I(o(S))}j=s[3]r=s[2]J=s[1]I=11107963 end end else if I<8357161 then if I<8343753 then b="Humanoid"E=S[b]b="Health"e=E[b]I=1891360 E=0 d=e>E k=d else I=x[l[1]]n=I()n={}I=D["OvZUgKgmDxdqBN"]end else I=5431218 end end else if I<8371751 then if I<8363484 then if I<8362031 then Y=C I=k I=1745850 else j=s I=S I=9698164 end else C="CheckFruitsStore"Y=D[C]C=Y(S)e="Data"d=x[l[2]]P=d[e]d="FruitCap"k=P[d]P="Value"Y=k[P]I=C<Y I=I and 710205 or 6455775 end else if I<8390474 then if I<8384543 then n=x[l[1]]r="IsInitialized"J=G[1]I=n[r]I=I and 13382096 or 16434055 else I=2742565 end else I=1907994 end end end end else if I<8493147 then if I<8449771 then if I<8429987 then if I<8417458 then if I<8412000 then I=j I=5145369 J=r else I=5452111 end else if I<8421617 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Sky Island 2"I=n==J I=I and 6904860 or 6050538 else r="_G"J=D[r]r="ChonDao"n=J[r]J="The Cafe"I=n==J I=I and 13842418 or 16399981 end end else if I<8446392 then if I<8436839 then I=e I=d and 11607188 or 9468652 else I=10456347 end else Ky[291]="NameMon"Ky[289]="LevelQuest"Ky[288]="Mon"Ky[290]="NameQuest"Ky[297]=0 Ky[294]=330.872955 Ky[285]="Fishman Raider"Ky[298]=.469463557 D[Ky[288]]=Ky[285]Ky[288]=1 Ky[301]=0 D[Ky[289]]=Ky[288]Ky[303]=0 Ky[293]="CFrame"Ky[289]="DeepForestIsland3"Ky[299]=0 D[Ky[290]]=Ky[289]Ky[290]="Fishman Raider"Ky[296]=-0.882952213 D[Ky[291]]=Ky[290]Ky[292]=D[Ky[293]]Ky[304]=-0.882952213 I=7654952 Ky[293]="new"Ky[295]=-8761.18652 Ky[302]=-0.469463557 Ky[291]=Ky[292][Ky[293]]Ky[293]=-10581.6563 Ky[300]=1 Ky[292]=Ky[291](Ky[293],Ky[294],Ky[295],Ky[296],Ky[297],Ky[298],Ky[299],Ky[300],Ky[301],Ky[302],Ky[303],Ky[304])Ky[294]="CFrame"Ky[291]="CFrameQuest"Ky[295]=331.76263427734 Ky[296]=-8368.5166015625 D[Ky[291]]=Ky[292]Ky[293]=D[Ky[294]]Ky[294]="new"Ky[291]=Ky[293][Ky[294]]Ky[294]=-10407.526367188 Ky[293]=Ky[291](Ky[294],Ky[295],Ky[296])Ky[291]="CFrameMon"D[Ky[291]]=Ky[293]end end else if I<8464502 then if I<8461548 then if I<8460971 then S="Esp Player Blue X"n="FindFirstChild"I=x[r]n=I[n]n=n(I,S)I=n and 6930472 or 13815175 else J=G[1]n=J I=J and 14559049 or 1161791 end else Ky[198]=I Ky[201]="MyLevel"Ky[200]=D[Ky[201]]Ky[201]=1275 Ky[199]=Ky[200]>=Ky[201]I=Ky[199]and 9741103 or 16048982 Ky[195]=Ky[199]end else if I<8488011 then if I<8470554 then n="_G"J=G[1]I=D[n]r=J n="Auto_Awakening"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="Awa"I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["2FkZWYd8vnkom"]J=nil else P=e I=E I=12902638 end else E="Humanoid"e=S[E]E="Health"I=4122362 d=e[E]e=0 P=d>e C=P end end end else if I<8517994 then if I<8504600 then if I<8495127 then if I<8494351 then I=4905451 else I=H e=b I=16491743 end else if I<8495473 then I=3056794 else Ky[2]=I Ky[5]="debug"Ky[4]=D[Ky[5]]Ky[3]=Ky[4]~=H I=Ky[3]and 15846903 or 15930876 Ky[1]=Ky[3]end end else if I<8515375 then if I<8508074 then k="Character"C=S[k]k="HumanoidRootPart"Y=C[k]C="Position"s=Y[C]I=6198385 J=s else n="_G"I=D[n]J=G[1]n="AutoAgility"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="Active"I[n]=r n="SaveSettings"I=D[n]J=nil n=I()I=D["FCzqojhF7rJIm"]n={}end else s=x[l[1]]j=not s J=G[1]n=j I=j and 5236107 or 10866986 r=G[2]end end else if I<8538388 then if I<8523960 then if I<8522451 then Ky[86]="NameQuest"Ky[84]="Mon"Ky[81]="Royal Squad"Ky[89]="CFrame"Ky[85]="LevelQuest"D[Ky[84]]=Ky[81]Ky[84]=1 D[Ky[85]]=Ky[84]Ky[85]="SkyExp2Quest"Ky[87]="NameMon"D[Ky[86]]=Ky[85]Ky[91]=1354.1031494141 Ky[86]="Royal Squad"D[Ky[87]]=Ky[86]Ky[88]=D[Ky[89]]Ky[92]=1233.9694824219 Ky[90]=5592.1845703125 Ky[89]="new"Ky[87]=Ky[88][Ky[89]]Ky[89]=-7027.2954101563 Ky[88]=Ky[87](Ky[89],Ky[90],Ky[91])Ky[87]="CFrameQuest"Ky[91]=5556.681640625 Ky[90]="CFrame"D[Ky[87]]=Ky[88]Ky[89]=D[Ky[90]]Ky[90]="new"Ky[87]=Ky[89][Ky[90]]Ky[90]=-6793.2915039063 Ky[89]=Ky[87](Ky[90],Ky[91],Ky[92])Ky[87]="CFrameMon"I=15652541 D[Ky[87]]=Ky[89]else I=g E=H I=8023096 end else E=d<=r I=16599519 e=E end else if I<8542367 then if I<8540147 then Ky[95],Ky[96]=Ky[93](Ky[94],Ky[95])I=Ky[95]and 14910568 or 245685 else E=I F="Name"z=P[F]q="Name"F=r[q]H=I g=z==F b=g I=g and 16240240 or 14898324 end else C=I E="Team"e=s[E]E="Name"d=e[E]e="Marines"k=d~=e I=k and 12305474 or 7666175 Y=k end end end end end end end end end end else if I<12538963 then if I<10512252 then if I<9512988 then if I<9013807 then if I<8778210 then if I<8676494 then if I<8629920 then if I<8589030 then if I<8560706 then if I<8549122 then if I<8547151 then J="task"n=D[J]J="wait"I=n[J]J=4 n=I(J)I=n and 9610223 or 15395233 else I=7943248 end else if I<8550995 then r=nil s=nil S=nil j=nil I=D["NSiy161wlPuC"]J=nil n={}else J="task"n=D[J]J="wait"I=n[J]J=1 n=I(J)I=n and 12684390 or 4903098 end end else if I<8585454 then if I<8564811 then J=nil n={}I=D["gVyrdmCYpcO6TM"]else e="DungeonWorld"d=true D[e]=d e="Dungeon"E="seaText"I=2531507 D[E]=e end else I=D["YGNaVRyq3HJr"]n={}end end else if I<8602336 then if I<8599320 then if I<8594923 then I=j I=r and 8336537 or 13670990 else I=S j=s I=16273919 end else if I<8599862 then I=5677487 else I=r and 8240766 or 16668975 end end else if I<8626428 then if I<8624794 then I=Ky[30]I=Ky[27]and 3771755 or 3298841 else Y="BasePart"I="IsA"I=S[I]s=r I=I(S,Y)I=I and 11770547 or 4053779 end else Ky[6]=I Ky[9]="MyLevel"Ky[8]=D[Ky[9]]Ky[9]=120 Ky[7]=Ky[8]>=Ky[9]I=Ky[7]and 5084403 or 6379142 Ky[3]=Ky[7]end end end else if I<8665594 then if I<8648480 then if I<8633227 then if I<8631320 then I=S r=s I=14330909 else k=d I=e I=10575825 end else if I<8640404 then Ky[114]=I Ky[117]="MyLevel"Ky[116]=D[Ky[117]]Ky[117]=725 Ky[115]=Ky[116]>=Ky[117]Ky[111]=Ky[115]I=Ky[115]and 10404868 or 5224222 else F="math"b="CFrame"I="CFrame"E=d[b]z=D[F]F="min"g=z[F]b="Lerp"F=25 z=g(e,F)b=E[b]H=z/e b=b(E,s,H)d[I]=b E=false I="CanCollide"b=0 d[I]=E E="Humanoid"I=P[E]E="WalkSpeed"I[E]=b E="Humanoid"I=P[E]b=0 E="JumpPower"I[E]=b b=false E="Humanoid"I=P[E]E="AutoRotate"I[E]=b I=10599836 end end else if I<8662428 then if I<8650750 then S="QUANTITY"I=x[l[1]]n="GetItems"s=x[l[2]]n=I[n]j=s[S]n=n(I,j)j=n n="pairs"I=D[n]Y={I(j)}I=1731500 n=Y[1]S=Y[3]s=Y[2]Y=n else n="FoundBoss"I=false J="pairs"D[n]=I n=D[J]s=x[l[1]]Y="GetChildren"Y=s[Y]S={Y(s)}s={n(o(S))}I=7960559 r=s[2]J=s[1]j=s[3]end else I=true r=Q()j="string"J=G x[r]=I n=D[j]j="gmatch"C="pcall"I=n[j]j=Q()x[j]=I I=u(9721367,{})s=Q()x[s]=I I=false S=Q()x[S]=I Y=D[C]k=K(7998562,{S})C=Y(k)n=C I=C and 11399001 or 4345644 end end else if I<8670909 then if I<8670009 then if I<8668911 then b=I F="CurrentLocation"z="GetAttribute"g=x[l[9]]z=g[z]z=z(g,F)g="Temple of Time"H=z==g I=H and 2306852 or 12291918 E=H else C="_G"Y=D[C]C="FarmRengoku"S=Y[C]I=3094818 s=not S r=s end else j="_G"n="game"J="HttpService"I=D[n]n="GetService"n=I[n]n=n(I,J)J=n I="JSONEncode"r=D[j]j="Settings"n=r[j]I=J[I]I=I(J,n)r=I n="writefile"I=D[n]I=I and 3838590 or 9884434 end else if I<8676209 then if I<8675310 then Ky[58]="World3"Ky[57]=D[Ky[58]]I=Ky[57]and 12163529 or 15632798 else I=11999512 g="Value"H=C[g]E=H end else n=r I=j I=13636376 end end end end else if I<8743137 then if I<8703165 then if I<8691849 then if I<8682233 then if I<8681420 then I=2191265 else J="task"n=D[J]J="wait"I=n[J]J=1 n=I(J)I=n and 14256993 or 4881351 end else if I<8686661 then n="FireServer"I=x[l[1]]J=x[l[2]]n=I[n]r=x[l[3]]n=n(I,J,r)n={}I=D["z8HoLj519KKV2"]else S=C I=k I=15687813 end end else if I<8699211 then if I<8691860 then I=9285870 else H="TextTransparency"b=k[H]H=1 I=281327 E=b<H d=E end else I=Y and 7230486 or 15526534 end end else if I<8728162 then if I<8715419 then if I<8710696 then I=S I=s and 10506303 or 3656413 else I=1764293 end else if I<8725500 then P=I E="FloorPresent"e=D[E]d=not e C=d I=d and 788128 or 14964876 else j="game"s="ReplicatedStorage"r=D[j]j="GetService"j=r[j]j=j(r,s)r="Modules"J=j[r]r="Net"n=J[r]r=false J="RF/DungeonNPCNetworkFunction"I=n[J]J="TeleportToDungeonHub"n="InvokeServer"n=I[n]n=n(I,J,r)I=D["ys13MZyYmRRf0m"]n={}end end else if I<8738710 then if I<8731830 then Ky[309]="MyLevel"Ky[308]=D[Ky[309]]Ky[309]=1850 Ky[307]=Ky[308]>=Ky[309]Ky[306]=I I=Ky[307]and 15830305 or 12097295 Ky[303]=Ky[307]else I=11567362 end else J="task"r="game"n=D[J]J="wait"j="ReplicatedStorage"I=n[J]J=2 n=I(J)J=D[r]r="GetService"r=J[r]r=r(J,j)J="Remotes"n=r[J]j=1 J="CommF_"I=n[J]J="StartQuest"n="InvokeServer"n=I[n]r="HauntedQuest2"n=n(I,J,r,j)n="wait"I=D[n]J=.5 n=I(J)I=14779912 end end end else if I<8758326 then if I<8746822 then if I<8745411 then if I<8744311 then n={}I=D["jbYmyiGtGtJn"]else n="wait"I=D[n]J=.2 n=I(J)I=n and 9675540 or 9023845 end else if I<8745885 then J=Q()x[J]=G[1]j="_G"r=D[j]j="EspFruits"n=r[j]I=not n I=I and 8929336 or 935621 else n="pcall"I=D[n]J=R(3977523,{l[1]})n=I(J)I=11440502 end end else if I<8749802 then if I<8747155 then P="CheckMobDungeon"S="task"s=D[S]S="wait"I=s[S]S=.1 Y="CheckMobDungeon"k="_G"s=I(S)s="KillMobAlive"I=D[s]S=D[Y]C=D[k]k="FarmDungeon"Y=C[k]s=I(S,Y)k=D[P]P="HumanoidRootPart"C=k[P]P="Position"k="Position"Y=C[k]k=x[l[1]]C=k[P]S=Y-C Y="Magnitude"s=S[Y]S=50 I=s<=S I=I and 2992632 or 4888821 else I=D["Z663RXPpyDVj"]n={}end else S="BonePos"n="UnEquipWeapon"j="_G"I=D[n]r=D[j]j="SelectWeapon"J=r[j]n=I(J)r="BonePos"I=x[l[1]]s="Position"J=D[r]n=I(J)j=x[l[2]]r=j[s]s=D[S]S="Position"j=s[S]J=r-j r="Magnitude"n=J[r]J=1 I=n<=J I=I and 8738883 or 14779912 end end else if I<8766353 then if I<8766092 then if I<8764271 then n={}I=D["A3hF3ymOlS8P0W"]else I=z n=g I=10375064 end else n={}I=D["F3fLntyMvvVN"]end else if I<8768584 then if I<8767338 then d="HumanoidRootPart"e="OriginalSize"k=I P=S[d]d="FindFirstChild"d=P[d]d=d(P,e)I=d and 12323094 or 8361679 C=d else n="_G"I=D[n]J=G[1]r=J n="BackDungeon"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="ReturnDungeon"I[n]=r n="SaveSettings"I=D[n]J=nil n=I()n={}I=D["Ld7iSUPCzt0YDy"]end else s=j C="IsA"Y=I C=S[C]k="Tool"C=C(S,k)n=C I=C and 9996974 or 5496717 end end end end end else if I<8866364 then if I<8821771 then if I<8804372 then if I<8796074 then if I<8790653 then if I<8785593 then E=nil d=nil e=nil I=11055635 P=nil else J=1 n="wait"I=D[n]n=I(J)I=n and 647309 or 3893754 end else if I<8791803 then I=Ky[252]I=Ky[249]and 3868663 or 3903281 else V="Position"i=J[V]I=14561607 M="Position"L=x[l[1]]V=L[M]a=i-V U="Position"i="Magnitude"L="Position"p=a[i]V=P[L]M=x[l[1]]L=M[U]i=V-L V="Magnitude"a=i[V]q=p>=a z=q end end else if I<8803057 then if I<8800778 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Ice Castle"I=n==J I=I and 7986361 or 6274056 else n="pcall"J=W(7850822,{l[1],l[2],l[3]})I=D[n]n=I(J)I=10650627 end else I=81156 end end else if I<8816611 then if I<8812513 then if I<8810026 then E=d b=P I=e j=I S=b s=E I=10823205 else I=16525478 end else if I<8814569 then I=P C=k I=16481236 else I=13210974 end end else if I<8819947 then if I<8818353 then I=14662545 else J="_G"n=D[J]J="BackDungeon"I=n[J]I=I and 13837188 or 14312685 end else C=P I=d I=1243415 end end end else if I<8850615 then if I<8838536 then if I<8829937 then if I<8829095 then I=x[l[1]]n=I()I=D["ajfX8fT4PwVt"]n={}else I=x[l[1]]j="CFrame"r=D[j]S=905.48291015625 s=15.1520347595 j="new"J=r[j]j=2284.912109375 r={J(j,s,S)}n=I(o(r))I=12007480 end else if I<8834739 then I=6652879 else j="Hop"I=D[j]j=I()I=9956824 end end else if I<8850553 then if I<8849386 then j=3045182 n=593852 r="lT8gp8"J=r^j I=n-J J=I n="uZWX4iXF8"I=n/J n={I}I=D["TEFHf8sq9oeI"]else I=D["CGkTQuZMcFYO"]J=nil n={}end else I=J I=n and 1053702 or 1914163 end end else if I<8859074 then if I<8855568 then if I<8853187 then I=Ky[4]Ky[1]=Ky[3]I=15846903 else I=n and 2230003 or 2483466 end else I=x[l[2]]I=I and 7659562 or 4935269 end else if I<8864285 then if I<8863451 then I=D["CEaBjL9ZdZiQ"]n={Y}else J="SpinnerWindow"n="FindFirstChild"I=x[l[1]]n=I[n]n=n(I,J)I=n and 5407578 or 11747720 end else I=2507695 Y=nil C=nil end end end end else if I<8931251 then if I<8889393 then if I<8874312 then if I<8867667 then if I<8867218 then I=Ky[13]x[j]=Ky[12]Ky[17]=x[Ky[8]]Ky[18]=1 Ky[16]=Ky[17]+Ky[18]Ky[15]=Ky[5][Ky[16]]Ky[14]=jy+Ky[15]Ky[15]=256 Ky[13]=Ky[14]%Ky[15]Ky[16]=x[Ky[7]]Ky[15]=cy+Ky[16]Ky[16]=256 Ky[14]=Ky[15]%Ky[16]jy=Ky[13]I=12612158 cy=Ky[14]else g=x[l[3]]H=not g E=H I=3959098 end else if I<8871203 then r="World3"I=14175850 J=D[r]n=J else I=x[l[3]]P="BeforeFloor"k=D[P]P="ExitTeleporter"C=k[P]k="Root"Y=C[k]C="CFrame"S=Y[C]s=I(S)I=8297469 end end else if I<8881161 then if I<8877082 then I=13990218 E=x[l[8]]b="Remotes"e=E[b]F=1819.7840576172 g="Vector3"E="CommF_"j=e[E]z=11.68000793457 E="requestEntrance"H=D[g]g="new"b=H[g]g=61163.8515625 e="InvokeServer"e=j[e]H={b(g,z,F)}e=e(j,E,o(H))else b=s[e]H=2 I=E S=I n=b[H]I=14989165 Y=n end else r="BodyClip"I=1605206 J=x[l[2]]n=J[r]J="Destroy"J=n[J]J=J(n)end end else if I<8902403 then if I<8898457 then if I<8894438 then n="wait"I=D[n]J=.1 n=I(J)I=n and 11463381 or 15076425 else r="_G"J=D[r]r="ChonDao"n=J[r]J="Green Zone"I=n==J I=I and 12445863 or 12790295 end else I=D["TIBoGS9rU1av"]n={}end else if I<8926394 then if I<8907215 then z="MyLevel"b=I g=D[z]z=15 H=g>=z d=H I=H and 733385 or 16627399 else C="Map"Y=x[l[3]]S=Y[C]Y="CakeLoaf"s=S[Y]S="BigMirror"j=s[S]s="Other"r=j[s]j="Transparency"J=r[j]r=0 I=J==r I=I and 3513194 or 1877860 end else I=D["IOnldCeSTLZaG"]n={}end end end else if I<8965779 then if I<8940328 then if I<8933479 then if I<8932404 then n={}I=D["beHBoCYcqlMx"]else E="HumanoidRootPart"b="Position"e=k[E]E="Position"d=e[E]E=x[l[1]]e=E[b]P=d-e d="Magnitude"n=P[d]P=n n=P<r I=n and 1534991 or 2229922 end else if I<8937466 then I=P and 1681332 or 6549670 else C,d=k(Y,C)I=C and 3363864 or 10410177 end end else if I<8964537 then if I<8960698 then I=d I=P and 15657576 or 12188569 k=P else I=Ky[276]I=Ky[273]and 331331 or 14622129 end else j="LocalScript"r="IsA"J=G[1]r=J[r]r=r(J,j)n=r I=r and 4993177 or 6427823 end end else if I<8989981 then if I<8977594 then if I<8966298 then n=x[l[4]]I=not n I=I and 2151409 or 12184540 else I=D["z7AgQ6DQ8MAw"]n={}J=nil end else n="Cancel"I=x[l[1]]n=I[n]n=n(I)n={}I=D["q2WJJSLQCKiYG"]end else if I<9009772 then if I<9002500 then Ky[243]="MyLevel"Ky[242]=D[Ky[243]]Ky[240]=I Ky[243]=1500 Ky[241]=Ky[242]>=Ky[243]I=Ky[241]and 8293965 or 15085024 Ky[237]=Ky[241]else d="Demon Fruit"Y=d I=9195647 end else r=1 I=5973992 j="CountChest"D[j]=r end end end end end end else if I<9305249 then if I<9205147 then if I<9116746 then if I<9060088 then if I<9040448 then if I<9025599 then if I<9020546 then I=14512958 else n={}I=D["uYcuHxtTtDEKc"]end else if I<9036549 then a="Humanoid"p=P[a]a="Health"q=p[a]p=0 F=q>p g=F I=1152258 else P=P+e b=not E n=P<=d n=b and n b=P>=d b=E and b n=b or n b=12535215 I=n and b n=8322698 I=I or n end end else if I<9053638 then if I<9051814 then Ky[66]="Mon"Ky[68]="NameQuest"Ky[63]="Fishman Commando"Ky[74]=1278.9182128906 Ky[67]="LevelQuest"Ky[69]="NameMon"D[Ky[66]]=Ky[63]Ky[66]=2 D[Ky[67]]=Ky[66]Ky[67]="FishmanQuest"D[Ky[68]]=Ky[67]Ky[68]="Fishman Commando"D[Ky[69]]=Ky[68]Ky[71]="CFrame"Ky[70]=D[Ky[71]]Ky[71]="new"Ky[73]=1631.5725097656 Ky[69]=Ky[70][Ky[71]]Ky[72]=25.217861175537 Ky[71]=61402.93359375 Ky[70]=Ky[69](Ky[71],Ky[72],Ky[73])Ky[69]="CFrameQuest"Ky[73]=57.614250183105 Ky[72]="CFrame"D[Ky[69]]=Ky[70]Ky[71]=D[Ky[72]]Ky[72]="new"Ky[69]=Ky[71][Ky[72]]Ky[72]=62045.4140625 Ky[71]=Ky[69](Ky[72],Ky[73],Ky[74])Ky[69]="CFrameMon"D[Ky[69]]=Ky[71]I=15652541 else s="CheckTextNotifi"S="loading map..."j=D[s]s=j(S)I=not s I=I and 13676227 or 6233542 end else b="Type"E=D[b]b="Horizontal"n=E==b I=n and 4317080 or 10307225 end end else if I<9085337 then if I<9070046 then if I<9064330 then I=x[l[4]]j=x[l[5]]r=I(j)I=7303759 else Y="nextPageCursor"S=J[Y]Y="null"I=5219146 s=S~=Y r=s end else if I<9077262 then I=15052491 F="Value"z=k[F]F=1 g=z>=F b=g else k=x[l[3]]Y=s P="getDataFromId"I=k[P]d="ItemId"P=C[d]k=I(P)I="unwrap"I=k[I]I=I(k)k=I P=k I=k and 293107 or 13108932 end end else if I<9088955 then if I<9085790 then C=Y E="table"e=D[E]P=I b="Name"E="find"d=e[E]E=k[b]e=d(J,E)I=e and 16015923 or 5646575 n=e else b=x[l[1]]k=I H="Position"E=b[H]H="Position"b=S[H]e=E-b E="Magnitude"d=e[E]e=5 P=d<=e C=P I=P and 15828227 or 16492970 end else s="SelectBoss"J=x[l[3]]j=D[s]r="FindFirstChild"r=J[r]r=r(J,j)J="CheckBossSelect"S="CheckBossSelect"j=I D[J]=r s=D[S]J=s I=s and 6596810 or 7690221 end end end else if I<9173122 then if I<9139687 then if I<9130946 then if I<9120664 then j="_G"s=false I=D[j]j="Kill_Aura"I[j]=s I=5773251 else I=12463308 end else if I<9133514 then n={}I=D["ltsrIWYtBNxlw3"]else q="_G"g=I F=D[q]q="FarmLeviathan"z=F[q]I=z and 13095737 or 5213564 H=z end end else if I<9161096 then if I<9145315 then I=3470189 J=nil else E="Type"C=D[E]E="Below"n=C==E I=n and 12432986 or 9059425 end else s,Y=r(j,s)I=s and 5333124 or 5620520 end end else if I<9180221 then if I<9177176 then if I<9176401 then I=Ny I=w and 496025 or 14355052 else g="Character"b=I H=d[g]E=H I=H and 15580432 or 9777584 end else I=x[l[1]]n=I()n={}I=D["73zv845B2bTD"]end else if I<9196224 then if I<9194892 then Ky[81]="MyLevel"Ky[80]=D[Ky[81]]Ky[81]=524 Ky[79]=Ky[80]<=Ky[81]I=3616991 Ky[75]=Ky[79]else I=Y and 13778308 or 7444630 end else Ky[450]=I Ky[453]="MyLevel"Ky[452]=D[Ky[453]]Ky[453]=2550 Ky[451]=Ky[452]>=Ky[453]I=Ky[451]and 16397111 or 13044651 Ky[447]=Ky[451]end end end end else if I<9263854 then if I<9233850 then if I<9229990 then if I<9221042 then if I<9219479 then Ky[375]="NameMon"Ky[387]=-5.2032135e-08 Ky[372]="Mon"Ky[369]="Cookie Crafter"D[Ky[372]]=Ky[369]Ky[383]=6.9301187e-08 Ky[388]=.957576931 Ky[374]="NameQuest"Ky[377]="CFrame"Ky[372]=1 Ky[373]="LevelQuest"D[Ky[373]]=Ky[372]Ky[373]="CakeQuest1"D[Ky[374]]=Ky[373]Ky[384]=1 Ky[379]=-12028.7295 Ky[378]=37.7982254 Ky[381]=-8.80302053e-08 Ky[374]="Cookie Crafter"D[Ky[375]]=Ky[374]Ky[376]=D[Ky[377]]Ky[377]="new"Ky[375]=Ky[376][Ky[377]]Ky[380]=.957576931 Ky[377]=-2021.32007 Ky[385]=7.51931211e-08 Ky[382]=.288177818 Ky[386]=-0.288177818 Ky[376]=Ky[375](Ky[377],Ky[378],Ky[379],Ky[380],Ky[381],Ky[382],Ky[383],Ky[384],Ky[385],Ky[386],Ky[387],Ky[388])Ky[378]="CFrame"Ky[379]=37.798263549805 Ky[375]="CFrameQuest"D[Ky[375]]=Ky[376]Ky[377]=D[Ky[378]]Ky[378]="new"Ky[375]=Ky[377][Ky[378]]Ky[378]=-2374.13671875 Ky[380]=-12125.30859375 Ky[377]=Ky[375](Ky[378],Ky[379],Ky[380])Ky[375]="CFrameMon"D[Ky[375]]=Ky[377]I=7654952 else E="task"e=D[E]H="_G"E="wait"j=e[E]E=1.1 e=j(E)b=D[H]e=I H="StopTween"E=b[H]j=E I=E and 14216643 or 8668581 end else if I<9228299 then k=I e="game"d=D[e]e="ReplicatedStorage"P=d[e]d="FindFirstChild"e="Dough King"d=P[d]d=d(P,e)I=d and 11403539 or 6430303 C=d else n=x[l[1]]I=not n I=I and 11403532 or 4111562 end end else if I<9230995 then if I<9230055 then Ky[285]="MyLevel"I=2342230 Ky[284]=D[Ky[285]]Ky[285]=1774 Ky[283]=Ky[284]<=Ky[285]Ky[279]=Ky[283]else J="CheckFruitBackpackPlayer"n=D[J]J=n()I=not J I=I and 11006506 or 11567362 end else n=k I=P I=5760514 end end else if I<9253618 then if I<9246839 then if I<9236205 then I=10319724 else J="task"n=D[J]J="wait"I=n[J]J=1800 n=I(J)I=n and 7252387 or 8744057 end else if I<9250195 then S="Content"d=5 C="Image"j="Title"J="Notify"k="rbxassetid://112260905957264"I=x[l[8]]P="Duration"Y="Done Saber"J=I[J]s="Notification Sike Hub"r={[j]=s,[S]=Y,[C]=k;[P]=d}J=J(I,r)J="wait"I=D[J]r=.2 J=I(r)J="_G"r=false I=D[J]J="Auto_Saber"I[J]=r I=11973704 else C="CFrame"I=6035888 j=x[l[2]]Y=D[C]C="new"q=253.82789611816 S=Y[C]p=-330.17074584961 C=-363.97525024414 Y={S(C,q,p)}s=j(o(Y))end end else if I<9260691 then if I<9254648 then I=C and 6519266 or 4392677 else I=6979926 end else s,C=S(j,s)I=s and 10659259 or 16356618 end end end else if I<9283966 then if I<9279298 then if I<9272956 then if I<9264796 then I=false x[l[2]]=I I=1528618 else n=d I=e I=5646575 end else if I<9278373 then C=P I=d I=2371620 else I=nil n={I}I=D["thhOt77LLV7A"]end end else if I<9280684 then if I<9279844 then Ky[103]="MyLevel"Ky[102]=D[Ky[103]]Ky[103]=650 Ky[99]=Ky[102]>=Ky[103]I=Ky[99]and 1723710 or 15652541 else Ky[95],Ky[96]=Ky[93](Ky[94],Ky[95])I=Ky[95]and 7130557 or 5658278 end else H="Transparency"b=Y[H]H=0 I=8632238 E=b==H d=E end end else if I<9289940 then if I<9288698 then if I<9287314 then n={}I=D["HCL3MpCIHT5WGO"]else Ky[267]="Venomous Assailant"I=7654952 Ky[275]="CFrame"Ky[270]="Mon"D[Ky[270]]=Ky[267]Ky[277]=758.69445800781 Ky[270]="VenomCrewQuest"Ky[271]="NameQuest"D[Ky[271]]=Ky[270]Ky[272]="LevelQuest"Ky[271]=2 D[Ky[272]]=Ky[271]Ky[273]="NameMon"Ky[272]="Venomous Assailant"Ky[276]=1004.5042724609 D[Ky[273]]=Ky[272]Ky[274]=D[Ky[275]]Ky[275]="new"Ky[273]=Ky[274][Ky[275]]Ky[275]=5213.8740234375 Ky[274]=Ky[273](Ky[275],Ky[276],Ky[277])Ky[277]=1078.9409179688 Ky[273]="CFrameQuest"Ky[276]="CFrame"D[Ky[273]]=Ky[274]Ky[275]=D[Ky[276]]Ky[276]="new"Ky[273]=Ky[275][Ky[276]]Ky[278]=881.80023193359 Ky[276]=4638.7856445313 Ky[275]=Ky[273](Ky[276],Ky[277],Ky[278])Ky[273]="CFrameMon"D[Ky[273]]=Ky[275]end else J="_G"n=D[J]J="AutoStoreFruit"I=n[J]I=I and 11172213 or 9510423 end else if I<9303346 then if I<9293676 then n=J I=r I=16173500 else e=I b="Ice-Ice"E=Y==b I=E and 11718138 or 466375 d=E end else I=2364400 end end end end end else if I<9383225 then if I<9332998 then if I<9323413 then if I<9316149 then if I<9309057 then if I<9307122 then I=9330215 else C="Type"r=D[C]C="Above"n=r==C I=n and 15012677 or 9161094 end else if I<9311431 then n={}I=D["yIo5Joel52Kk"]else Ky[174]=I Ky[177]="MyLevel"Ky[176]=D[Ky[177]]Ky[177]=1125 Ky[175]=Ky[176]>=Ky[177]Ky[171]=Ky[175]I=Ky[175]and 14972801 or 2266609 end end else if I<9322947 then if I<9318399 then I=e I=j and 14779662 or 1907994 else I=13210974 end else J="_G"n=D[J]J="AimbotCamera"I=n[J]I=I and 11872211 or 11522602 end end else if I<9331443 then if I<9329888 then if I<9323582 then I=nil Y=I P="pairs"s=r g="workspace"I=10000 k="Island "C=I I=k..S k=I I=D[P]H=D[g]g="_WorldOrigin"b=H[g]H="Locations"E=b[H]H="GetChildren"H=E[H]b={H(E)}E={I(o(b))}d=E[2]e=E[3]P=E[1]I=2543565 else J="_G"n=D[J]J="Auto_Random_Bone"I=n[J]I=I and 2785958 or 13251463 end else if I<9330457 then I=8691851 else J=nil I=nil n={I,J}I=D["uh1WVyHFgg8ISL"]end end else if I<9331913 then if I<9331704 then r="World3"I=D[r]I=I and 9564497 or 12463308 else Y="BodyClip"j="Cancel"n=x[s]j=n[j]S="FindFirstChild"j=j(n)n=false x[l[3]]=n j=x[l[1]]S=j[S]S=S(j,Y)j="HRPBodyClip"Y="HRPBodyClip"D[j]=S j=D[Y]I=j and 11485605 or 6308820 end else I=1936603 P=1 r=r+P end end end else if I<9368715 then if I<9359168 then if I<9335761 then if I<9334368 then S=nil I=1013785 s=nil Y=nil else C="Deandre"Y="CheckHasQuest"S=D[Y]Y=S(C)s=not Y j=I I=s and 4034828 or 894109 r=s end else if I<9338914 then S=I P="Stone"k="CheckHasQuest"C=D[k]k=C(P)Y=not k I=Y and 6520873 or 7228568 s=Y else j=Y e=I I=Y and 725346 or 4227594 end end else if I<9360153 then if I<9359582 then I=b n=E I=E and 13543691 or 16163615 else P="CheckItemPlayer"d="God's Chalice"I=5536324 k=D[P]P=k(d)Y=P end else I=e I=7956909 k=d end end else if I<9379320 then if I<9377157 then if I<9376709 then F="Map"P=I z=x[l[4]]g=z[F]z="Jungle"H=g[z]g="QuestPlates"b=H[g]H="Door"E=b[H]b="Transparency"e=E[b]E=1 d=e==E I=d and 12420238 or 15574443 k=d else J="pairs"n="RodFishing"I=nil D[n]=I n=D[J]s=x[l[1]]Y="GetChildren"Y=s[Y]I=13367245 S={Y(s)}s={n(o(S))}J=s[1]r=s[2]j=s[3]end else J="task"n=D[J]J="wait"I=n[J]J=1 n=I(J)I=n and 12323785 or 10798614 end else if I<9382658 then if I<9381694 then I=Ky[66]I=Ky[63]and 9044532 or 4012096 else n={S}I=D["WLJISz6WDzwc"]end else r="CheckMoon"j="Moon2"J=D[r]r=D[j]I=J==r I=I and 534098 or 11338976 end end end end else if I<9462416 then if I<9429560 then if I<9416873 then if I<9394083 then if I<9387210 then Ky[9][Ky[10]]=Ky[15]Ky[151]="TpSpy"Ky[144]="FishCrew"Ky[9]=Q()Ky[15]=K(2547404,{H})Ky[10]=R(15646738,{V;L;Ky[3];oy,Ky[8];Ky[2];Ky[1],Ny;H})x[Ky[9]]=Ky[10]Ky[10]=Q()Ky[140]="Open_Color_Haki"Ky[136]="Position_Spawn"I=Ky[16]Ky[43]="GreatTree"Ky[161]="StartPrehistoric"Ky[93]="Clip"Ky[44]="Door"x[Ky[10]]=Ky[15]Ky[99]="AutoFarmMaterial"Ky[45]="Auto_DungeonMobAura"Ky[112]="Leather"Ky[82]="Auto_Pole"Ky[67]="AutoRengoku"Ky[177]="FullyDoughKing"Ky[15]=u(608487,{Gy})Ky[16]="Hop"Ky[141]="Terror"Ky[62]="Auto_EvoRace"D[Ky[16]]=Ky[15]Ky[15]=K(6990193,{a})Ky[173]="FarmBartilo"Ky[168]="FindKitsuneIsland"Ky[16]="AutoHaki"D[Ky[16]]=Ky[15]Ky[17]="GetMeleeList"Ky[16]="UnEquipWeapon"Ky[15]=h(14836295,{a;p})D[Ky[16]]=Ky[15]Ky[156]="FarmShip"Ky[162]="TpKitsune"Ky[69]="FarmObser"Ky[98]="Autodoughking"Ky[142]="Sharkk"Ky[56]="AutoTwinHooks"Ky[149]="EventPrehistoric"Ky[16]="EquipWeapon"Ky[132]="AutoSwordMastery"Ky[15]=O(9506137,{p,L})D[Ky[16]]=Ky[15]Ky[42]="PullLever"Ky[19]=R(9766046,{p;a})Ky[47]="Factoryy"Ky[30]="TrialDracoDoor"Ky[16]=u(7592777,{xy;my;ry})Ky[184]="FarmMagnet"Ky[26]="FarmQuest"Ky[163]="CollectAzure"Ky[72]="AutoBudySword"Ky[18]="CheckHasQuest"Ky[15]=Q()Ky[130]="AutoPlayerHunter"Ky[85]="AutoSecondSea"Ky[154]="AttackDummy"Ky[81]="Auto_Cavender"Ky[70]="AutoDarkDagger"Ky[50]="AutoLongSword"Ky[27]="FarmMasGun"Ky[125]="AutoMysticIsland"Ky[38]="DragonHunter"Ky[65]="AutoMusketeerHat"Ky[55]="Boss"x[Ky[15]]=Ky[16]Ky[169]="CollectBerry"Ky[16]=W(8064952,{Dy})Ky[164]="AutoFarmNearest"Ky[91]="Holy_Torch"Ky[96]="Bone"Ky[143]="CaDien"Ky[109]="AutoTwinHook"Ky[22]=I D[Ky[17]]=Ky[16]Ky[61]="TweenIsland"Ky[180]="FarmDarkBeard"Ky[16]=O(14988268,{})Ky[133]="Auto_Seabest"Ky[71]="Safe_Mode"Ky[33]="RaceV3"Ky[138]="AutoRace"Ky[128]="AutoTrialRace"Ky[182]="FarmMob"Ky[59]="AutoSaber"Ky[110]="AutoKai"Ky[17]="GetMelee"D[Ky[17]]=Ky[16]Ky[17]=O(2424599,{xy;my,ry})Ky[118]="Cocoafarm"Ky[16]=Q()Ky[64]="AutoObservationv2"x[Ky[16]]=Ky[17]Ky[17]=u(1609378,{ny})Ky[127]="AutoRaidPirate"D[Ky[18]]=Ky[17]Ky[18]="GetMobAlive"Ky[129]="TweenMGear"Ky[53]="AutoHolyTorch"Ky[66]="AutoEctoplasm"Ky[17]=R(544829,{A;Ny})Ky[49]="AutoFarmSwanGlasses"D[Ky[18]]=Ky[17]Ky[167]="FarmMaterial"Ky[17]=R(7686559,{A;Ny})Ky[18]="GetAllMobAlive"Ky[54]="FullyKoko"Ky[87]="AutoBartilo"Ky[52]="AutoElectricClaw"Ky[147]="AutoFindMystic"Ky[101]="Autotushita"Ky[20]="GetFruitsPlayer"D[Ky[18]]=Ky[17]Ky[17]=f(11059808,{V})Ky[124]="AutoFarmMob"Ky[90]="AutoFarmBounty"Ky[160]="AutoSharkMan"Ky[18]="GetMobDistance"Ky[170]="CollectGear"D[Ky[18]]=Ky[17]Ky[18]="KillMobAlive"Ky[17]=R(14211896,{Ky[9]})D[Ky[18]]=Ky[17]Ky[17]=R(121128,{ny})Ky[77]="AutoSharkMan"Ky[80]="Auto_Dungeon"Ky[39]="FarmDungeon"Ky[92]="AutoFarm"Ky[18]="CheckTextNotifi"Ky[137]="Farmfast"D[Ky[18]]=Ky[17]Ky[79]="FarmMastery"Ky[17]=R(838856,{p,a})Ky[18]="CheckFruitBackpackPlayer"Ky[22]="WhiteBelt"Ky[135]="KillTriall"Ky[115]="Fish"D[Ky[18]]=Ky[17]Ky[18]="GetNpc"Ky[17]=B(8169990,{Ny})D[Ky[18]]=Ky[17]Ky[18]=K(973157,{xy;my,ry,cy})Ky[75]="AttackAllBoss"Ky[17]=Q()x[Ky[17]]=Ky[18]Ky[18]=R(16634555,{xy;my,ry})Ky[106]="AutoObservationHakiV2"Ky[172]="FarmSeaEventMob"Ky[25]="_G"Ky[179]="FarmSkullGuitar"Ky[88]="Auto_DarkBoss"Ky[174]="FarmQuestSea2"Ky[145]="AutoFindPrehistoric"Ky[58]="AutoDragon_Trident"Ky[89]="GrabChest"Ky[157]="TweenFruits"Ky[178]="AutoGodHuman"D[Ky[20]]=Ky[19]Ky[158]="FarmSeaBeast"Ky[100]="AutoNevaSoulGuitar"Ky[28]="FarmMasFruit"Ky[19]=R(12679503,{a;p})Ky[20]="GetWeaponTool"Ky[139]="TapKichHaiTac"D[Ky[20]]=Ky[19]Ky[74]="AutoBounty"Ky[19]=R(1716366,{a;p})Ky[20]="GetGun"Ky[126]="AutoFarmDungeon"Ky[84]="Auto_Factory"Ky[95]="AutoThirdSea"D[Ky[20]]=Ky[19]Ky[134]="AutoSeaBest"Ky[46]="AutoFarmChest"Ky[63]="AutoFarmAllMsBypassType"Ky[111]="TeleportNPC"Ky[41]="Ancient"Ky[19]=B(398152,{a})Ky[20]="EquipGun"D[Ky[20]]=Ky[19]Ky[20]="ShootOtherGun"Ky[175]="FarmQuestSea3"Ky[19]=O(1764332,{M})Ky[171]="FarmSeaBeastSea2"D[Ky[20]]=Ky[19]Ky[78]="AutoDeathStep"Ky[83]="Auto_Kill_Ply"Ky[114]="Radioactive"Ky[19]=h(5486181,{})Ky[181]="FarmRengoku"Ky[20]="ShootSkullGuitar"Ky[155]="GhostBoat"D[Ky[20]]=Ky[19]Ky[40]="BuyMelee"Ky[20]="_G"Ky[152]="TpLeviathan"Ky[19]=D[Ky[20]]Ky[20]="FarmDistace"Ky[24]=D[Ky[25]]Ky[108]="AutoCarvender"Ky[25]="FarmDistace"Ky[102]="Autowaden"Ky[185]="FarmHiddenQuest"Ky[131]="Namfon"Ky[35]="SoulReaper"Ky[23]=Ky[24][Ky[25]]Ky[121]="AutoFarmSeabaest"Ky[51]="AutoBlackSpikeycoat"Ky[73]="AutoOderSword"Ky[119]="Scrap"Ky[24]=20 Ky[104]="Autopole"Ky[21]=Ky[23]or Ky[24]Ky[159]="AutoDeathStep"Ky[107]="FarmRaid"Ky[19][Ky[20]]=Ky[21]Ky[31]="TpDao"Ky[94]="AutoElitehunter"Ky[76]="Auto_Bounty"Ky[117]="Dragon_Scale"Ky[20]="spawn"Ky[60]="NOCLIP"Ky[103]="Autogay"Ky[113]="Auto_Wing"Ky[34]="AutoCollectChest"Ky[25]="FullyRip"Ky[23]="Orange"Ky[86]="TpPlayer"Ky[153]="AutoFKitsune"Ky[21]=h(14755093,{V,L})Ky[165]="AutoElectricClaw"Ky[146]="AutoFindFrozen"Ky[29]="TrialDraco"Ky[37]="Cake"Ky[57]="AutoOpenSwanDoor"Ky[24]="FullyTyrant"Ky[97]="Autoheart"Ky[183]="RaceDracoV2V3"Ky[68]="Auto_Rainbow_Haki"Ky[36]="TeleportMirage"Ky[48]="FullySoul"Ky[148]="FarmLeviathan"Ky[166]="AutoSuperHuman"Ky[123]="FarmTushita"Ky[176]="FarmSharkAnchor"Ky[116]="Gunpowder"Ky[150]="TpPrehistoric"Ky[105]="Autosaw"Ky[120]="MiniHee"Ky[32]="UpgradeRaceV2V3"Ky[19]=D[Ky[20]]Ky[20]=Ky[19](Ky[21])Ky[122]="CDK"Ky[21]="ChangeDraco"Ky[20]="AutoAdvanceDungeon"Ky[19]={Ky[20],Ky[21];Ky[22],Ky[23];Ky[24];Ky[25];Ky[26],Ky[27],Ky[28];Ky[29],Ky[30];Ky[31],Ky[32],Ky[33];Ky[34];Ky[35],Ky[36],Ky[37],Ky[38],Ky[39];Ky[40];Ky[41],Ky[42],Ky[43],Ky[44],Ky[45];Ky[46],Ky[47];Ky[48];Ky[49];Ky[50];Ky[51],Ky[52],Ky[53];Ky[54];Ky[55],Ky[56];Ky[57];Ky[58];Ky[59];Ky[60],Ky[61],Ky[62];Ky[63],Ky[64];Ky[65];Ky[66],Ky[67],Ky[68],Ky[69],Ky[70];Ky[71];Ky[72];Ky[73];Ky[74],Ky[75],Ky[76],Ky[77],Ky[78];Ky[79],Ky[80],Ky[81];Ky[82];Ky[83],Ky[84];Ky[85];Ky[86],Ky[87];Ky[88],Ky[89],Ky[90];Ky[91];Ky[92],Ky[93],Ky[94];Ky[95],Ky[96],Ky[97],Ky[98];Ky[99],Ky[100];Ky[101],Ky[102],Ky[103],Ky[104],Ky[105];Ky[106],Ky[107];Ky[108];Ky[109];Ky[110];Ky[111];Ky[112];Ky[113];Ky[114],Ky[115],Ky[116];Ky[117],Ky[118];Ky[119];Ky[120],Ky[121],Ky[122];Ky[123],Ky[124];Ky[125];Ky[126];Ky[127],Ky[128];Ky[129];Ky[130];Ky[131],Ky[132];Ky[133];Ky[134],Ky[135];Ky[136];Ky[137],Ky[138];Ky[139];Ky[140];Ky[141],Ky[142];Ky[143];Ky[144],Ky[145];Ky[146];Ky[147],Ky[148],Ky[149],Ky[150],Ky[151];Ky[152],Ky[153],Ky[154],Ky[155],Ky[156];Ky[157];Ky[158],Ky[159],Ky[160],Ky[161];Ky[162],Ky[163];Ky[164];Ky[165];Ky[166],Ky[167],Ky[168],Ky[169];Ky[170];Ky[171];Ky[172];Ky[173],Ky[174];Ky[175],Ky[176],Ky[177];Ky[178];Ky[179],Ky[180],Ky[181];Ky[182];Ky[183];Ky[184],Ky[185]}Ky[20]=Q()x[Ky[20]]=Ky[19]Ky[21]=h(4533891,{Ky[20]})Ky[24]="game"Ky[19]=Q()x[Ky[19]]=Ky[21]Ky[23]="task"Ky[22]=D[Ky[23]]Ky[23]="spawn"Ky[21]=Ky[22][Ky[23]]Ky[23]=h(8815721,{Ky[19],a})Ky[22]=Ky[21](Ky[23])Ky[23]="task"Ky[22]=D[Ky[23]]Ky[23]="spawn"Ky[21]=Ky[22][Ky[23]]Ky[23]=h(5054665,{Ky[19];H;Ny})Ky[25]=false Ky[22]=Ky[21](Ky[23])Ky[22]="getrawmetatable"Ky[21]=D[Ky[22]]Ky[23]=D[Ky[24]]Ky[22]=Ky[21](Ky[23])Ky[23]="__namecall"Ky[24]="setreadonly"Ky[21]=Ky[22][Ky[23]]Ky[23]=Q()x[Ky[23]]=Ky[21]Ky[21]=D[Ky[24]]Ky[24]=Ky[21](Ky[22],Ky[25])Ky[21]="__namecall"Ky[26]=m(14834266,{Gy;H;Ky[23]})Ky[25]="newcclosure"Ky[24]=D[Ky[25]]Ky[25]=Ky[24](Ky[26])Ky[24]="setreadonly"Ky[22][Ky[21]]=Ky[25]Ky[21]=D[Ky[24]]Ky[25]=true Ky[24]=Ky[21](Ky[22],Ky[25])Ky[26]=true Ky[21]=u(12333196,{Ky[9];V})Ky[25]="VirtualUser"Ky[24]="StopTween"D[Ky[24]]=Ky[21]Ky[24]="game"Ky[21]=D[Ky[24]]Ky[24]="GetService"Ky[24]=Ky[21][Ky[24]]Ky[24]=Ky[24](Ky[21],Ky[25])Ky[25]="_G"Ky[21]=Q()x[Ky[21]]=Ky[24]Ky[24]=D[Ky[25]]Ky[25]="AntiAFK"Ky[24][Ky[25]]=Ky[26]Ky[26]="_G"Ky[25]=D[Ky[26]]Ky[26]="AntiAFK"Ky[24]=Ky[25][Ky[26]]I=Ky[24]and 6035023 or 6744774 else I=1144858 s=r()n=s end else if I<9400510 then I=958855 else Ky[8]="World3"Ky[7]=D[Ky[8]]I=Ky[7]and 12320809 or 6008710 end end else if I<9427811 then if I<9420994 then M=54.4766 U=-9645.64 L="CFrame"a="Sea Soldier"i="Water Fighter"p={a;i}y=-10569.414 a="MobMaterialFarm"D[a]=p V=D[L]L="new"i=V[L]L=-3127.3879 V=i(L,M,U)U=275.3262 M="CFrame"L=D[M]M="new"i=L[M]M=-3445.531 I=8810732 L={i(M,U,y)}i="PosMobMaterial"a={V,o(L)}D[i]=a else n=x[l[1]]r="True Triple Katana"J=n(r)I=not J I=I and 5487668 or 7907919 end else n={}I=D["xDOpKEpcr3hQiw"]end end else if I<9441175 then if I<9436503 then if I<9429642 then s=I Y="CheckItemPlayer"S=D[Y]C="Sweet Chalice"Y=S(C)I=Y and 5358207 or 12606833 j=Y else C=nil k=nil I=5400929 end else I=7063724 r=nil end else if I<9457405 then if I<9454408 then s=G[4]j=G[3]Y=G[6]S=G[5]J=G[1]r=G[2]I=not r I=I and 16347638 or 11234909 else n="wait"I=D[n]J=.2 n=I(J)I=n and 5543744 or 7090111 end else Ky[150]=I Ky[153]="MyLevel"Ky[152]=D[Ky[153]]Ky[153]=975 Ky[151]=Ky[152]>=Ky[153]I=Ky[151]and 13993639 or 6765488 Ky[147]=Ky[151]end end end else if I<9491388 then if I<9486533 then if I<9478159 then if I<9468679 then z="match"b="GetTextPad"E=D[b]g="(%d+)%/(%d+)"z=E[z]z={z(E,g)}q="maxplayer"E="playernow"g="tonumber"H=z[2]b=z[1]D[E]=b E="maxplayer"D[E]=H E=D[g]F="playernow"z=D[F]g=E(z)z="tonumber"E=D[z]F=D[q]z=E(F)E="playernow"p="playernow"D[E]=g F=I E="maxplayer"D[E]=z q=D[p]I=q and 16275122 or 15687854 E=q else S=nil I=13050239 s=nil end else if I<9482716 then A=1 I=7025897 w=y[A]Iy=w else Ky[32]="loadSettings"Ky[30]=D[Ky[32]]I=3414889 Ky[32]=Ky[30]()end end else if I<9489469 then if I<9488602 then I=x[l[2]]n=I()I=3598321 else C=S d="_G"P=D[d]d="Settings"I=P[d]P=k k=nil I[C]=P I=4660464 C=nil end else Ky[108]=I Ky[111]="MyLevel"Ky[110]=D[Ky[111]]Ky[111]=700 Ky[109]=Ky[110]>=Ky[111]I=Ky[109]and 13649424 or 14301426 Ky[105]=Ky[109]end end else if I<9504427 then if I<9501089 then if I<9496144 then r=S e="Position"d="GetPivot"d=Y[d]E="Position"d=d(Y)P=d[e]e=x[l[1]]d=e[E]E="IsDisabled"k=P-d P="Magnitude"e="GetAttribute"C=k[P]P=I k="NearDistanceChest"D[k]=C e=Y[e]e=e(Y,E)d=not e I=d and 7892019 or 346477 k=d else C="v"Y=D[C]j=I C="Parent"S=Y[C]s=not S r=s I=s and 10304071 or 2993651 end else P="titQ"k=D[P]C=I I=k and 13226404 or 15465525 Y=k end else if I<9509991 then if I<9505425 then n=x[l[1]]r="Rengoku"J=n(r)I=not J I=I and 5022390 or 1060037 else J=G[1]j="_G"r=D[j]j="NotAutoEquip"n=r[j]I=not n I=I and 3121266 or 11842207 end else I=764048 end end end end end end end else if I<10026003 then if I<9765309 then if I<9659526 then if I<9576849 then if I<9533465 then if I<9529246 then if I<9516338 then if I<9515068 then n="World3"I=D[n]I=I and 4472289 or 10680017 else I=8433663 b="GetTextPad"H="Teleporting in"E=D[b]b="match"b=E[b]b=b(E,H)d=b end else if I<9518095 then I=1711439 else n="pcall"I=D[n]J=h(10125190,{})n=I(J)I=5303912 end end else if I<9533305 then if I<9532186 then I=16723061 Ky[267]="MyLevel"Ky[266]=D[Ky[267]]Ky[267]=1649 Ky[265]=Ky[266]<=Ky[267]Ky[261]=Ky[265]else I=7660808 F=x[l[2]]i="GetPlayerFromCharacter"p=x[l[3]]i=p[i]a={i(p,H)}q=F(o(a))n=q end else r=n S="tick"I=j s=D[S]S=s()j="ComboDebounce"I=D["dTPvNnH6adUxi"]J[j]=S s=r n={r}j="M1Combo"J[j]=s end end else if I<9566736 then if I<9561358 then if I<9552130 then I=D["pXxIULBxJHCPZn"]n={}else P="NearDistanceChest"d="DistanceChest"k=D[P]P=Y D[d]=k d="NearChest"D[d]=P I=11587580 end else if I<9565453 then S="Sky"s="Lighting"j=D[s]s="FindFirstChild"s=j[s]s=s(j,S)r=s I=s and 12683853 or 1162252 else I=d I=P and 9332499 or 1936603 end end else if I<9576492 then if I<9569005 then S=nil I=7702438 s=nil else j="CFrame"s=492.19604492188 S=-781.78552246094 I=x[l[1]]r=D[j]j="new"J=r[j]j=-5622.033203125 r={J(j,s,S)}n=I(o(r))I=12007480 end else I=11879814 end end end else if I<9610105 then if I<9587225 then if I<9582572 then if I<9577876 then I=Ky[12]I=Ky[9]and 13888004 or 1181018 else k="_G"C=D[k]k="FarmMaterial"Y=C[k]I=not Y I=I and 13534242 or 10139490 end else if I<9585417 then j="_G"r=D[j]j="Bone"J=r[j]I=J and 8869774 or 14175850 n=J else I=7326748 end end else if I<9606555 then if I<9603098 then J="error"j=0 I=D[J]r=x[l[7]]J=I(r,j)I=12600979 else I=j I=222031 J=r end else I=n and 7722878 or 4978587 end end else if I<9617464 then if I<9615054 then if I<9610613 then n="TPReturner"I=D[n]n=I()I=8546464 else Ky[63]="MyLevel"I=12076522 Ky[62]=D[Ky[63]]Ky[63]=399 Ky[61]=Ky[62]<=Ky[63]Ky[57]=Ky[61]end else I=16376778 end else if I<9657609 then if I<9631032 then E="BasePart"e="IsA"d=I e=s[e]e=e(s,E)P=e I=e and 13919717 or 14046213 else J="_G"n=D[J]J="Auto_Saber"I=n[J]I=I and 6321770 or 10635347 end else I=Ry I=sy and 4720907 or 8626523 end end end end else if I<9725703 then if I<9682212 then if I<9678489 then if I<9666129 then if I<9660147 then Ky[458]="NameQuest"Ky[469]=-0 Ky[456]="Mon"Ky[465]=-0 Ky[470]=.308980465 Ky[472]=.951068401 Ky[453]="Skull Slayer"Ky[462]=104.596405 Ky[464]=.951068401 Ky[466]=-0.308980465 Ky[463]=1579.69434 D[Ky[456]]=Ky[453]Ky[456]=2 Ky[457]="LevelQuest"D[Ky[457]]=Ky[456]Ky[459]="NameMon"Ky[457]="TikiQuest3"Ky[461]="CFrame"D[Ky[458]]=Ky[457]Ky[458]="Skull Slayer"D[Ky[459]]=Ky[458]Ky[471]=0 Ky[468]=1 Ky[460]=D[Ky[461]]Ky[461]="new"Ky[467]=0 Ky[459]=Ky[460][Ky[461]]Ky[461]=-16665.1914 Ky[460]=Ky[459](Ky[461],Ky[462],Ky[463],Ky[464],Ky[465],Ky[466],Ky[467],Ky[468],Ky[469],Ky[470],Ky[471],Ky[472])Ky[459]="CFrameQuest"Ky[465]=-0.999392271 Ky[470]=0 Ky[471]=.0348687991 Ky[462]="CFrame"Ky[464]=1478.15308 Ky[466]=0 Ky[469]=1 D[Ky[459]]=Ky[460]Ky[461]=D[Ky[462]]Ky[472]=0 Ky[462]="new"Ky[473]=-0.999392271 Ky[468]=0 I=7654952 Ky[463]=122.457253 Ky[459]=Ky[461][Ky[462]]Ky[467]=-0.0348687991 Ky[462]=-16855.043 Ky[461]=Ky[459](Ky[462],Ky[463],Ky[464],Ky[465],Ky[466],Ky[467],Ky[468],Ky[469],Ky[470],Ky[471],Ky[472],Ky[473])Ky[459]="CFrameMon"D[Ky[459]]=Ky[461]else I=1731500 P=nil k=nil C=nil end else if I<9676032 then n="pcall"I=D[n]J=R(3334982,{l[1];l[2];l[3];l[4]})n=I(J)I=8745409 else I=14523763 end end else if I<9682125 then if I<9679809 then I=s I=9880332 r=j else Y="Character"I=S[Y]Y="FindFirstChild"Y=I[Y]C="Esp Player Blue X"Y=Y(I,C)I=Y and 527863 or 14520312 end else b="Remotes"F=32852.83203125 E=x[l[8]]e=E[b]z=126.9759979248 g="Vector3"E="CommF_"j=e[E]H=D[g]E="requestEntrance"g="new"b=H[g]g=923.21301269531 H={b(g,z,F)}I=10182406 e="InvokeServer"e=j[e]e=e(j,E,o(H))end end else if I<9720627 then if I<9708982 then if I<9696068 then J="task"n=D[J]J="wait"I=n[J]J=1 n=I(J)I=n and 7971626 or 6740917 else I=j and 12113189 or 12394523 end else if I<9719595 then I=D["xi8dA7douFZAAC"]n={}else ly="MyLevel"Ny=I Dy=D[ly]ly=60 X=Dy>=ly I=X and 13733634 or 9176229 w=X end end else if I<9723493 then if I<9721352 then J="_G"n=D[J]J="Factoryy"I=n[J]I=I and 5467656 or 2578258 else n="error"J="You Are Lost!"I=D[n]n=I(J)I=D["76oQlfqEyu93b"]n={}end else I=3097742 end end end else if I<9738039 then if I<9731481 then if I<9729457 then if I<9728220 then ny=I Dy=H I=H and 6637587 or 14820485 else Ky[122]="debug"Ky[121]=D[Ky[122]]Ky[119]=Ky[121]Ky[120]=I I=Ky[121]and 4111427 or 4228254 end else if I<9730775 then I=10952146 else Ky[384]=I Ky[387]="MyLevel"Ky[386]=D[Ky[387]]Ky[387]=2250 Ky[385]=Ky[386]>=Ky[387]Ky[381]=Ky[385]I=Ky[385]and 5496150 or 10851106 end end else if I<9734725 then if I<9731571 then Dy=oy Jy="_G"xy=D[Jy]ny=xy[ty]Jy=x[Ny]xy=Jy[ty]Zy=ny~=xy I=Zy and 3970355 or 13573137 else J="_G"n=D[J]J="Auto_Rainbow_Haki"I=n[J]I=I and 2894864 or 4190325 end else I=p I=z and 3840924 or 2556143 end end else if I<9757005 then if I<9741467 then if I<9740459 then j=I k="_G"S=I C=D[k]k="HealthBackFarm"Y=C[k]I=Y and 1915030 or 7576055 s=Y else Ky[201]="MyLevel"Ky[200]=D[Ky[201]]Ky[201]=1299 Ky[199]=Ky[200]<=Ky[201]I=16048982 Ky[195]=Ky[199]end else e="Humanoid"P=I d="FindFirstChild"d=Y[d]d=d(Y,e)k=d I=d and 15490560 or 8813448 end else if I<9764896 then if I<9761860 then I=2745570 else I=true x[l[3]]=I n=x[l[3]]I=n and 64590 or 16437515 end else sy="MyLevel"cy=D[sy]sy=99 jy=cy<=sy I=13876629 xy=jy end end end end end else if I<9881866 then if I<9832944 then if I<9791612 then if I<9777284 then if I<9769482 then if I<9767368 then J=G[1]n="pairs"I=D[n]Y="GetChildren"s=x[l[1]]Y=s[Y]S={Y(s)}s={I(o(S))}j=s[3]n=s[1]r=s[2]I=446972 s=n else my="n"I=388442 uy=D[my]my=65 sy=uy>my jy=sy end else if I<9770683 then C="readfile"I=8630589 Y=D[C]s=Y else C="_G"Y=D[C]I=Y[S]s=r I=I and 6471470 or 12684231 end end else if I<9788540 then if I<9781882 then I=b e=E I=597272 else n={}I=D["OX5uOrQYNuLeHE"]end else d=I E="Blox Fruit"e=S~=E I=e and 11964926 or 788490 P=e end end else if I<9820127 then if I<9800577 then if I<9798769 then Y="workspace"S=D[Y]Y="Map"s=S[Y]S="TikiOutpost"j=s[S]I=13745597 s="FindFirstChild"s=j[s]S="IslandModel"s=s(j,S)J=s else I=x[l[1]]n=I()n={}I=D["CKHFWwDkQZFsdq"]end else if I<9810355 then Ky[483]="MyLevel"Ky[482]=D[Ky[483]]Ky[483]=2699 Ky[481]=Ky[482]<=Ky[483]I=2305974 Ky[477]=Ky[481]else J="task"n=D[J]J="wait"I=n[J]J=3 n=I(J)I=n and 10311969 or 8586678 end end else if I<9832201 then if I<9830024 then I=D["Chzm8uqiLeeF0i"]n={}else I=x[l[1]]n=I()I=D["KpaAmx9XsJTeB"]n={}end else I=x[r]j="HumanoidRootPart"n="FindFirstChild"n=I[n]n=n(I,j)j=Q()x[j]=n s="Humanoid"n="FindFirstChild"I=x[r]n=I[n]n=n(I,s)s=Q()x[s]=n Y=x[j]S=not Y I=S and 12687708 or 10432020 n=S end end end else if I<9863819 then if I<9847640 then if I<9837696 then if I<9834916 then S=I C="HttpPost"Y=D[C]I=Y and 3494645 or 16094361 s=Y else I=j j=0 n=r or j j=I S=I r=n C=4 Y=r>=C C=1 s=Y and C n=s I=s and 9533352 or 11988529 end else if I<9842917 then E="Character"e=s[E]E="FindFirstChild"E=e[E]b="HumanoidRootPart"E=E(e,b)k=E I=8228537 else I=11650072 x[l[1]]=n end end else if I<9860252 then if I<9849945 then P="Duration"S="Content"C="Image"Y="Need Level 200+"d=5 s="Notification Sike Hub"I=x[l[8]]j="Title"k="rbxassetid://112260905957264"J="Notify"r={[j]=s,[S]=Y;[C]=k,[P]=d}J=I[J]J=J(I,r)J="wait"r=.2 I=D[J]J=I(r)J="_G"r=false I=D[J]J="Auto_Saber"I[J]=r I=7068652 else n="wait"I=D[n]J=.1 n=I(J)I=n and 9327571 or 4218060 end else Ky[30][Ky[32]]=Ky[33]Ky[32]="SaveSettings"I=Ky[34]Ky[33]="_G"Ky[30]=u(1205570,{Ky[29];Ky[31]})D[Ky[32]]=Ky[30]Ky[30]=u(8057429,{Ky[31]})Ky[32]="loadSettings"D[Ky[32]]=Ky[30]Ky[32]=D[Ky[33]]Ky[33]="SaveConfig"Ky[30]=Ky[32][Ky[33]]I=Ky[30]and 9483476 or 3414889 end end else if I<9875100 then if I<9873566 then if I<9868457 then d="Humanoid"P=S[d]d="Health"k=P[d]P=0 C=k>P I=11033202 Y=C else s="World3"j=D[s]I=14453260 J=j end else I=x[l[3]]n={I(o(J))}n={o(n)}I=D["VmOC63yoxJuH"]end else if I<9881452 then if I<9876090 then Ky[37]="LevelQuest"Ky[33]="Toga Warrior"Ky[41]="CFrame"Ky[39]="NameMon"Ky[36]="Mon"D[Ky[36]]=Ky[33]Ky[36]=1 D[Ky[37]]=Ky[36]Ky[37]="ColosseumQuest"Ky[38]="NameQuest"D[Ky[38]]=Ky[37]Ky[38]="Toga Warrior"Ky[42]=12.765586853027 D[Ky[39]]=Ky[38]Ky[40]=D[Ky[41]]Ky[41]="new"Ky[39]=Ky[40][Ky[41]]Ky[41]=-1347.8530273438 Ky[43]=-2925.8400878906 Ky[40]=Ky[39](Ky[41],Ky[42],Ky[43])Ky[39]="CFrameQuest"Ky[42]="CFrame"D[Ky[39]]=Ky[40]Ky[41]=D[Ky[42]]Ky[43]=55.181999206543 Ky[42]="new"Ky[44]=-2603.0979003906 Ky[39]=Ky[41][Ky[42]]Ky[42]=-1744.2515869141 I=15652541 Ky[41]=Ky[39](Ky[42],Ky[43],Ky[44])Ky[39]="CFrameMon"D[Ky[39]]=Ky[41]else I=r and 1124596 or 7399417 end else J="pairs"I=D[J]s=x[l[1]]Y="GetChildren"Y=s[Y]S={Y(s)}s={I(o(S))}J=s[1]I=565334 r=s[2]j=s[3]end end end end else if I<9955168 then if I<9912693 then if I<9894096 then if I<9892130 then if I<9884672 then r=nil J=nil I=3922074 else H="GetAttribute"g="CurrentLocation"b=x[l[1]]H=b[H]H=H(b,g)b="Temple of Time"E=H==b I=97873 k=E end else if I<9893220 then I=8790248 else r="_G"J=D[r]r="ChonDao"n=J[r]J="Fountain City"I=n==J I=I and 12728763 or 15580784 end end else if I<9911312 then if I<9910243 then Ky[21]="MyLevel"Ky[20]=D[Ky[21]]I=9953102 Ky[21]=189 Ky[19]=Ky[20]<=Ky[21]Ky[15]=Ky[19]else Ky[139]=-3216.06812 Ky[132]="Mon"Ky[129]="Marine Lieutenant"Ky[138]=71.7140732 Ky[133]="LevelQuest"D[Ky[132]]=Ky[129]Ky[137]="CFrame"Ky[141]=0 Ky[145]=0 Ky[132]=1 Ky[134]="NameQuest"D[Ky[133]]=Ky[132]Ky[133]="MarineQuest3"Ky[147]=0 Ky[148]=.866007268 Ky[140]=.866007268 Ky[143]=0 Ky[135]="NameMon"D[Ky[134]]=Ky[133]Ky[144]=1 Ky[142]=.500031412 Ky[134]="Marine Lieutenant"I=6121480 D[Ky[135]]=Ky[134]Ky[136]=D[Ky[137]]Ky[137]="new"Ky[135]=Ky[136][Ky[137]]Ky[137]=-2440.79639 Ky[146]=-0.500031412 Ky[136]=Ky[135](Ky[137],Ky[138],Ky[139],Ky[140],Ky[141],Ky[142],Ky[143],Ky[144],Ky[145],Ky[146],Ky[147],Ky[148])Ky[138]="CFrame"Ky[135]="CFrameQuest"D[Ky[135]]=Ky[136]Ky[139]=75.897277832031 Ky[137]=D[Ky[138]]Ky[138]="new"Ky[140]=-3070.0891113281 Ky[135]=Ky[137][Ky[138]]Ky[138]=-2821.3723144531 Ky[137]=Ky[135](Ky[138],Ky[139],Ky[140])Ky[135]="CFrameMon"D[Ky[135]]=Ky[137]end else d="IsA"e="TextLabel"C=S d=k[d]d=d(k,e)P=d I=d and 15979576 or 11260413 end end else if I<9932362 then if I<9918171 then if I<9917887 then J={Z(1,o(G))}I=x[l[1]]n={I(o(J))}n={o(n)}I=D["Y26VB3QDonYuW"]else P=255 r=j k=0 I=x[l[1]]C=I(k,P)J[r]=C r=nil I=3148816 end else I=15972558 end else if I<9952588 then if I<9938844 then I=sy I=cy and 1975450 or 4102231 else J=G[1]n="_G"r=J I=D[n]n="BuyUnlockHaki"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="Haki"r=J I[n]=r J=nil n="SaveSettings"I=D[n]n=I()I=D["Ykw8VaAJPPsjk"]n={}end else I=Ky[18]I=Ky[15]and 7308087 or 12166502 end end end else if I<9989260 then if I<9963329 then if I<9957627 then if I<9956177 then r="_G"J=D[r]r="HopFarmSword"I=J[r]I=I and 13832491 or 9330215 else I=4370570 end else if I<9962369 then J=1 n="wait"I=D[n]n=I(J)I=n and 6145937 or 7865572 else r="GetMobAlive"s="Mob Leader"I=D[r]j={s}r=I(j)I=r and 11296515 or 5601115 end end else if I<9981272 then if I<9975132 then I=x[l[1]]r="WaitForChild"r=I[r]J=x[l[2]]n={r(I,J)}I=D["3FNitiBmtqC9"]n={o(n)}else Ky[447]="MyLevel"Ky[446]=D[Ky[447]]Ky[447]=2525 Ky[444]=I Ky[445]=Ky[446]>=Ky[447]Ky[441]=Ky[445]I=Ky[445]and 14990381 or 5256811 end else Ky[165]=false Ky[50]="SpeedTween"Ky[101]=false Ky[116]="Saber"Ky[118]="Rengoku"Ky[161]=false Ky[122]="BuyLegenSword"Ky[37]={}Ky[87]={}Ky[111]=false Ky[162]="ReturnDungeon"Ky[47]=false Ky[123]=false Ky[172]="AttackRaid"Ky[151]=1 Ky[48]="Water"Ky[126]="HopSword"Ky[179]=false Ky[191]=false Ky[178]="Tpp"Ky[75]=false Ky[46]="Fogg"Ky[70]="NearMob"Ky[141]=false Ky[149]=false Ky[173]=false Ky[112]="HopChest"Ky[53]=20 Ky[181]=false Ky[88]="FarmMob"Ky[68]="StartFarmNek"Ky[45]=false Ky[61]=false Ky[132]="Rain"Ky[133]=false Ky[188]="AimSkill"Ky[183]=false Ky[43]=1 Ky[85]=false Ky[125]=false Ky[73]=false Ky[147]=false Ky[66]="HopAdminJoin"Ky[187]=2000 Ky[153]="Normal"Ky[150]="PlayerDungeon"Ky[69]=false Ky[160]="FarrmDungeonHub"Ky[127]=false Ky[182]="UnbreakSkill"Ky[103]=false Ky[159]=false Ky[124]="TpNpcLegenSword"Ky[169]=false Ky[86]="SMob"Ky[140]="FruitTween"Ky[186]="DistanceAim"Ky[117]=false Ky[78]="SpawnCakePrince"Ky[185]="Near Player"Ky[52]="DistanceFarm"Ky[152]="ModeDungeon"Ky[171]=false Ky[168]="BuyChip"Ky[102]="Elite"Ky[67]=false Ky[139]=false Ky[175]=false Ky[134]="RanFruit"Ky[97]=false Ky[83]=false Ky[114]="StopChest"Ky[163]=false Ky[120]="Yama"Ky[94]="MaterialFarm"Ky[76]="StartCakeNek"Ky[137]=false Ky[40]="SelectStats"Ky[113]=false Ky[129]=false Ky[79]=false Ky[184]="MethodAimbot"Ky[44]="AutoStats"Ky[99]="No Animation (Your Pos)"Ky[156]="ChooseBuff"Ky[41]={}Ky[98]="MethodFish"Ky[84]="Piraid"Ky[170]="StartRaid"Ky[72]="StartBoneNek"Ky[167]=false Ky[135]=false Ky[80]="Quest"Ky[108]="ValueChestHop"Ky[119]=false Ky[58]="BringMob"Ky[91]=""Ky[148]="NotifiFruits"Ky[121]=false Ky[106]="HopElite"Ky[138]="Store"Ky[146]="EspFruit"Ky[107]=false Ky[109]=30 Ky[81]=true Ky[60]="Active"Ky[49]=true Ky[54]="MethodFarm"Ky[63]=false Ky[42]="PointStats"Ky[154]="JoinDungeon"Ky[142]="FruitsTp"Ky[110]="ChestT"Ky[104]="StopElite"Ky[128]="Haki"Ky[65]=false Ky[157]={}Ky[100]="StartFishing"Ky[143]=false Ky[59]=true Ky[56]="Weapon"Ky[190]="AimbotCam"Ky[77]=false Ky[158]="ChangeBuff"Ky[38]="TpIsland"Ky[155]=false Ky[62]="ActiveV4"Ky[93]=false Ky[136]="CloseRandom"Ky[74]="RanBone"Ky[64]="HopAfter"Ky[92]="Boss"Ky[82]="Factory"Ky[174]="AuraKillIsland"Ky[164]="RandomTrinketSpin"Ky[55]="Above"Ky[51]=200 Ky[144]="HopFruits"Ky[105]=false Ky[180]="EspPlayers"I=9860668 Ky[89]=false Ky[57]="Melee"Ky[166]="ConnectDungeon"Ky[71]=false Ky[95]=""Ky[176]="GetFruitM"Ky[36]="Island"Ky[39]=false Ky[177]=false Ky[145]=false Ky[130]="HakiHop"Ky[115]=true Ky[90]="SBoss"Ky[96]="AutoMaterial"Ky[189]=false Ky[131]=false Ky[35]={[Ky[36]]=Ky[37];[Ky[38]]=Ky[39];[Ky[40]]=Ky[41];[Ky[42]]=Ky[43],[Ky[44]]=Ky[45],[Ky[46]]=Ky[47],[Ky[48]]=Ky[49],[Ky[50]]=Ky[51],[Ky[52]]=Ky[53];[Ky[54]]=Ky[55],[Ky[56]]=Ky[57];[Ky[58]]=Ky[59];[Ky[60]]=Ky[61],[Ky[62]]=Ky[63];[Ky[64]]=Ky[65];[Ky[66]]=Ky[67];[Ky[68]]=Ky[69];[Ky[70]]=Ky[71],[Ky[72]]=Ky[73];[Ky[74]]=Ky[75],[Ky[76]]=Ky[77],[Ky[78]]=Ky[79];[Ky[80]]=Ky[81];[Ky[82]]=Ky[83];[Ky[84]]=Ky[85];[Ky[86]]=Ky[87];[Ky[88]]=Ky[89],[Ky[90]]=Ky[91],[Ky[92]]=Ky[93],[Ky[94]]=Ky[95],[Ky[96]]=Ky[97];[Ky[98]]=Ky[99],[Ky[100]]=Ky[101],[Ky[102]]=Ky[103];[Ky[104]]=Ky[105];[Ky[106]]=Ky[107],[Ky[108]]=Ky[109];[Ky[110]]=Ky[111];[Ky[112]]=Ky[113],[Ky[114]]=Ky[115];[Ky[116]]=Ky[117],[Ky[118]]=Ky[119],[Ky[120]]=Ky[121];[Ky[122]]=Ky[123];[Ky[124]]=Ky[125];[Ky[126]]=Ky[127];[Ky[128]]=Ky[129];[Ky[130]]=Ky[131],[Ky[132]]=Ky[133];[Ky[134]]=Ky[135],[Ky[136]]=Ky[137],[Ky[138]]=Ky[139],[Ky[140]]=Ky[141],[Ky[142]]=Ky[143];[Ky[144]]=Ky[145];[Ky[146]]=Ky[147];[Ky[148]]=Ky[149],[Ky[150]]=Ky[151],[Ky[152]]=Ky[153],[Ky[154]]=Ky[155],[Ky[156]]=Ky[157],[Ky[158]]=Ky[159],[Ky[160]]=Ky[161],[Ky[162]]=Ky[163],[Ky[164]]=Ky[165];[Ky[166]]=Ky[167],[Ky[168]]=Ky[169],[Ky[170]]=Ky[171];[Ky[172]]=Ky[173];[Ky[174]]=Ky[175];[Ky[176]]=Ky[177];[Ky[178]]=Ky[179];[Ky[180]]=Ky[181],[Ky[182]]=Ky[183],[Ky[184]]=Ky[185];[Ky[186]]=Ky[187],[Ky[188]]=Ky[189];[Ky[190]]=Ky[191]}Ky[33]=Ky[35]end end else if I<10009457 then if I<10005349 then if I<9995858 then I=D["jRdNuVUsRIGyGY"]n={}else P="ToolTip"k=S[P]P="JobTool"C=k==P n=C I=5496717 end else n="pairs"S="GetChildren"I=D[n]s="workspace"j=D[s]S=j[S]s={S(j)}j={I(o(s))}r=j[3]n=j[1]J=j[2]j=n I=15178919 end else if I<10021768 then if I<10014884 then I=x[l[2]]J="Status Spy Leviathan:"r="I Don't Know"n="Update"n=I[n]n=n(I,J,r)I=13418154 else I=Ky[414]I=Ky[411]and 7719802 or 2157848 end else I=1000873 end end end end end end else if I<10266960 then if I<10179092 then if I<10117320 then if I<10056122 then if I<10036673 then if I<10032342 then if I<10031555 then s="Instance"j=D[s]s="new"n=j[s]s="BodyVelocity"j=n(s)k=100000 s="BodyClip"Y="Vector3"n="Name"j[n]=s n="MaxForce"S=D[Y]C=100000 Y="new"s=S[Y]Y=100000 S=s(Y,C,k)j[n]=S C=0 n="Velocity"Y="Vector3"S=D[Y]k=0 Y="new"s=S[Y]Y=0 S=s(Y,C,k)j[n]=S I=10129785 n="Parent"s=x[l[1]]j[n]=s j=nil else r="CheckMoon"J=D[r]j="Moon6"r=D[j]I=J==r I=I and 15270290 or 10226460 end else if I<10034755 then Ky[117]=nil Ky[20]=c(Ky[20])Ky[68]=c(Ky[68])Ky[116]=c(Ky[116])p=c(p)Ky[137]="\nDisplayName: "Ky[5]=c(Ky[5])Ky[110]=nil Ky[3]=c(Ky[3])n={}Ky[100]=nil ly=c(ly)Ky[103]=nil Ky[76]=nil Ky[16]=c(Ky[16])Ky[24]=nil Ky[131]="SendWebhook"Ky[55]=nil Ky[31]=c(Ky[31])Ky[48]=c(Ky[48])Ky[136]="playerUser"Ky[37]=c(Ky[37])Ky[111]=nil ry=c(ry)Ky[52]=c(Ky[52])Ky[77]=c(Ky[77])Ky[109]=nil E=c(E)Dy=c(Dy)Ky[35]=nil Ky[2]=c(Ky[2])M=c(M)oy=c(oy)Ky[106]=nil ny=c(ny)Ky[145]="\nExecutors: "Ky[25]=nil Ky[128]=D[Ky[131]]Ky[108]=nil Ky[8]=c(Ky[8])Ky[46]=c(Ky[46])Ky[135]=D[Ky[136]]Ky[66]=c(Ky[66])Ky[88]=nil Ky[125]=nil Jy=nil A=c(A)Ky[104]=nil Gy=c(Gy)Ky[95]=c(Ky[95])Ky[58]=nil Ky[140]="playerDisplay"sy=nil Ky[141]="\n"H=c(H)Ky[67]=c(Ky[67])Ky[34]=nil Ky[72]=nil Ky[139]=D[Ky[140]]Ky[18]=nil Ky[121]=c(Ky[121])Ky[98]=c(Ky[98])Ky[84]=nil Ky[133]="UserName: "Ny=c(Ny)Ky[28]=nil Ky[144]="seaText"g=nil Ky[89]=nil y=c(y)Ky[70]=c(Ky[70])Ky[143]=D[Ky[144]]Ky[49]=c(Ky[49])Ky[112]=nil Ky[147]="executorName"Ky[10]=c(Ky[10])Ky[29]=c(Ky[29])Ky[62]=nil Ky[146]=D[Ky[147]]Ky[144]=Ky[145]..Ky[146]Ky[114]=c(Ky[114])Ky[27]=nil I=D["MJQsdfWSNAcqY"]Ky[30]=nil Ky[142]=Ky[143]..Ky[144]Ky[26]=c(Ky[26])Ky[94]=nil Ky[50]=c(Ky[50])Ky[17]=c(Ky[17])Ky[127]=nil Ky[101]=nil Ky[23]=c(Ky[23])Ky[61]=nil Ky[107]=c(Ky[107])Ky[120]=c(Ky[120])Ky[59]=nil i=c(i)Ky[126]=nil Ky[140]=Ky[141]..Ky[142]Ky[115]=nil Ky[138]=Ky[139]..Ky[140]Ky[99]=c(Ky[99])Ky[51]=c(Ky[51])Ky[119]=c(Ky[119])Ky[136]=Ky[137]..Ky[138]Ky[9]=c(Ky[9])Ky[134]=Ky[135]..Ky[136]Ky[60]=c(Ky[60])Ky[64]=c(Ky[64])Ky[102]=nil a=c(a)L=c(L)Ky[113]=c(Ky[113])Ky[54]=c(Ky[54])uy=nil Ky[15]=c(Ky[15])b=nil Ky[53]=c(Ky[53])Ky[132]=Ky[133]..Ky[134]Ky[96]=nil X=c(X)jy=nil Ky[19]=c(Ky[19])Ky[22]=nil Ky[105]=nil U=c(U)Ky[134]="Main Blox Fruits"Ky[135]=__SIKE_WEBHOOK or "https://discord.com/api/webhooks/0/0"Ky[1]=c(Ky[1])cy=c(cy)V=c(V)Ky[97]=c(Ky[97])Ky[133]="Notification"Ky[124]=nil Ky[21]=c(Ky[21])Ky[123]=nil my=c(my)Ky[65]=nil xy=c(xy)Ky[33]=nil v=c(v)Ky[118]=nil Ky[131]=Ky[128](Ky[132],Ky[133],Ky[134],Ky[135])else n="_G"J=G[1]I=D[n]r=J n="RandomTrinket"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="RandomTrinketSpin"I[n]=r n="SaveSettings"I=D[n]n=I()I=D["O4Jw2o7KrTd6ON"]J=nil n={}end end else if I<10046550 then if I<10037794 then n={n}I=D["2R5P1iZGpPqgzq"]else j,Y=s(r,j)I=j and 12105742 or 16670978 end else I=D["8wReb6CPchOK4"]n={}end end else if I<10098272 then if I<10061568 then if I<10059325 then I=x[l[1]]j="CFrame"r=D[j]j="new"S=-3499.3728027344 s=14.689859390259 J=r[j]j=3776.5847167969 r={J(j,s,S)}n=I(o(r))I=12007480 else s="IsDungeonHub"j="workspace"r=D[j]j="GetAttribute"j=r[j]I=2085672 j=j(r,s)r=true J=j==r n=J end else if I<10063827 then I=n and 12262192 or 11655761 else j="CFrame"I=x[l[1]]r=D[j]S=-2792.7722167969 j="new"J=r[j]s=7.2881078720093 j=-1427.6203613281 r={J(j,s,S)}n=I(o(r))I=12007480 end end else if I<10108978 then if I<10099561 then J="_G"n=D[J]J="AutoCollectChest"I=n[J]I=I and 13328381 or 5081658 else I=7483699 end else uy=Ky[1]I=Ky[2]I=10942579 end end end else if I<10150716 then if I<10139731 then if I<10126206 then if I<10120045 then d="Name"P="string"k=D[P]P="find"s=r C=k[P]P=S[d]d="Fruit"k=C(P,d)I=k and 4743348 or 15868186 Y=k else j="_G"r=D[j]j="FarmMaterial"J=r[j]I=J and 12549084 or 12826659 n=J end else if I<10138233 then I=16437515 else I=1541335 end end else if I<10142451 then if I<10141858 then n="wait"I=D[n]J=1 n=I(J)I=n and 7523922 or 8758326 else I=true J=I I=12722754 end else I=15635315 end end else if I<10172250 then if I<10170570 then if I<10154913 then C="Name"I=Y[C]n={I}I=D["GthcYXlPwwsSMD"]else r="_G"J=D[r]r="EspFruits"n=J[r]I=not n I=I and 5104201 or 10008102 end else z="Vector2"g=D[z]p="Position"z="new"H=g[z]q=x[l[2]]F=q[p]q="X"z=F[q]i="HRPMob"p=x[l[2]]a="Position"q=p[a]p="Z"F=q[p]g=H(z,F)F="Vector2"p="Position"z=D[F]F="new"H=z[F]q=e[p]p="X"F=q[p]a=D[i]i="Position"p=a[i]a="Z"q=p[a]z=H(F,q)H="Magnitude"b=g-z E=b[H]b=50 I=E<=b I=I and 4077453 or 10179103 end else if I<10178131 then if I<10175611 then n=g I="EnemyRootPart"J[I]=n I="EnemyHumanoid"F="Humanoid"n=H[F]J[I]=n I=5021200 else I=14442984 end else I=13107352 end end end end else if I<10221152 then if I<10209419 then if I<10194249 then if I<10182975 then if I<10180736 then I=14325204 else E="task"e=D[E]E="wait"j=e[E]E=1.1 e=j(E)H="_G"b=D[H]H="StopTween"e=I E=b[H]j=E I=E and 13349151 or 13778811 end else if I<10187026 then I=D["gUEP6vVtdKQ8"]n={}else I=x[l[1]]I=I and 14316609 or 13708247 end end else if I<10205918 then if I<10197680 then I=D["P7NQf3TAZOXQ"]Y="Flags"j="require"r=D[j]S=x[l[1]]s=S[Y]j=r(s)r="COMBAT_REMOTE_THREAD"J=j[r]r=false n=J or r n={n}else I=5179424 end else e="Position"d="HumanoidRootPart"P=S[d]d="Position"k=P[d]d=x[l[2]]P=d[e]C=k-P P="DistMobDungeon"k="Magnitude"Y=C[k]d="DistanceMobDungeon"C="DistMobDungeon"D[C]=Y k=D[P]P=D[d]C=k<P I=C and 1867516 or 6114186 end end else if I<10217785 then if I<10214928 then if I<10211901 then s="CFrame"I=x[l[1]]C="CFrame"j=D[s]J="CFrame"s="new"r=j[s]Y=x[l[1]]S=Y[C]Y="Position"s=S[Y]Y="HasPlayerAimbot"S=D[Y]j=r(s,S)I[J]=j I=13281962 else e="GetPlayers"S="pairs"s=D[S]k=x[l[3]]e=k[e]d={e(k)}k={s(o(d))}I=16410682 Y=k[2]C=k[3]S=k[1]end else if I<10217155 then I="ngunhucho"J=I I=6155017 else r=Q()g="__call"J=Q()x[J]=G[1]M=W(968393,{l[2]})Y=u(210128,{r;l[2]})i="__ipairs"H="k"I=m(9913103,{J})k=T(5745575,{l[2]})z=K(5658531,{l[2]})q=h(6231785,{l[2]})E=u(6929195,{l[2]})C="__newindex"P="__metatable"b="__mode"V=K(9799388,{l[2]})S="__index"F="__len"L="__debug"j={}a=u(8826453,{l[2]})e="__gc"x[r]=I I=x[l[1]]p="__pairs"d=false s={[S]=Y,[C]=k,[P]=d;[e]=E,[b]=H,[g]=z,[F]=q;[p]=a,[i]=V;[L]=M}n={I(j,s)}I=D["ZQeG7hAqKKXI"]n={o(n)}end end else if I<10218900 then if I<10218215 then s="_G"I=x[l[1]]j=D[s]s={I(j)}r=s[3]J=s[2]n=s[1]I=13050239 j=n else S=nil s=nil I=13367245 end else I=true I=I and 732895 or 13528910 end end end else if I<10250087 then if I<10237611 then if I<10228995 then if I<10226094 then J=nil I=4462588 else r="CheckMoon"J=D[r]j="Moon7"r=D[j]I=J==r I=I and 13439983 or 14424936 end else if I<10231391 then I=Ky[180]I=Ky[177]and 1554784 or 7010505 else J="Lighting"j="World1"n="game"I=D[n]n="GetService"n=I[n]n=n(I,J)I="Lighting"D[I]=n r=D[j]I=r and 580722 or 5053075 J=r end end else if I<10249522 then if I<10242190 then P,e=C(k,P)I=P and 1367319 or 5550764 else I=x[l[1]]J=G[1]n={I(J)}I=D["Y3FW8kGdp8Y9Ql"]n={o(n)}end else Ky[327]="MyLevel"Ky[326]=D[Ky[327]]Ky[327]=1999 I=6262710 Ky[325]=Ky[326]<=Ky[327]Ky[321]=Ky[325]end end else if I<10263295 then if I<10260169 then if I<10255066 then I=x[l[1]]n="Equipped"J=nil I[n]=J n="EnemyRootPart"I=x[l[1]]J=nil I[n]=J I=x[l[1]]J=0 n="Debounce"I[n]=J I=x[l[1]]n="M1Combo"J=0 I[n]=J n={}I=D["LKrcoP5RBlaKET"]else s="SkyMoon"I="SkyMoon"D[I]=J j=D[s]r=j I=j and 11086932 or 6081410 end else j="UsedRelic"r=J[j]j=false I=r==j I=I and 4338103 or 16164125 end else if I<10265035 then if I<10263332 then Ky[154]=-0.95628953 Ky[159]=0 Ky[144]="Mon"I=6121480 Ky[150]=47.5923004 Ky[152]=-0.29242146 Ky[145]="LevelQuest"Ky[147]="NameMon"Ky[146]="NameQuest"Ky[149]="CFrame"Ky[153]=0 Ky[141]="Zombie"Ky[156]=1 D[Ky[144]]=Ky[141]Ky[158]=.95628953 Ky[155]=0 Ky[144]=1 Ky[160]=-0.29242146 D[Ky[145]]=Ky[144]Ky[145]="ZombieQuest"D[Ky[146]]=Ky[145]Ky[157]=0 Ky[146]="Zombie"D[Ky[147]]=Ky[146]Ky[151]=-795.237061 Ky[148]=D[Ky[149]]Ky[149]="new"Ky[147]=Ky[148][Ky[149]]Ky[149]=-5497.06152 Ky[148]=Ky[147](Ky[149],Ky[150],Ky[151],Ky[152],Ky[153],Ky[154],Ky[155],Ky[156],Ky[157],Ky[158],Ky[159],Ky[160])Ky[147]="CFrameQuest"Ky[151]=78.969734191895 D[Ky[147]]=Ky[148]Ky[150]="CFrame"Ky[149]=D[Ky[150]]Ky[150]="new"Ky[147]=Ky[149][Ky[150]]Ky[150]=-5657.7768554688 Ky[152]=-928.68701171875 Ky[149]=Ky[147](Ky[150],Ky[151],Ky[152])Ky[147]="CFrameMon"D[Ky[147]]=Ky[149]else Ky[147]="MyLevel"Ky[146]=D[Ky[147]]Ky[144]=I Ky[147]=950 Ky[145]=Ky[146]>=Ky[147]Ky[141]=Ky[145]I=Ky[145]and 12324438 or 12895063 end else I=11326122 end end end end end else if I<10386596 then if I<10321306 then if I<10299416 then if I<10289949 then if I<10273163 then if I<10270091 then I=11584523 j="AutoClick"r=x[l[1]]J=r[j]n=J else r,S=j(J,r)I=r and 1237769 or 7039248 end else if I<10285805 then n="game"I=D[n]r="Lighting"n="GetService"n=I[n]n=n(I,r)I="FindFirstChild"r="LightingLayers"I=n[I]I=I(n,r)n="CheckLightingLayers"r="CheckLightingLayers"D[n]=I n=D[r]I=n and 51280 or 7898507 else Ky[264]=I Ky[267]="MyLevel"Ky[266]=D[Ky[267]]Ky[267]=1625 Ky[265]=Ky[266]>=Ky[267]I=Ky[265]and 9530073 or 16723061 Ky[261]=Ky[265]end end else if I<10296997 then if I<10295644 then n="GetMobAlive"I=D[n]r="Beautiful Pirate"J={r}n={I(J)}I=D["l4LMGtRyJKQEAt"]n={o(n)}else I=16760217 Ky[80]="Cursed Captain"Ky[82]="Order"Ky[83]="Awakened Ice Admiral"Ky[77]="Orbitus"Ky[76]="Jeremy"Ky[78]="Don Swan"Ky[81]="Darkbeard"Ky[79]="Smoke Admiral"Ky[84]="Tide Keeper"Ky[75]="Diamond"Ky[74]={Ky[75];Ky[76];Ky[77];Ky[78],Ky[79];Ky[80],Ky[81],Ky[82];Ky[83],Ky[84]}Ky[75]="tableBoss"D[Ky[75]]=Ky[74]end else J=G[1]n="_G"I=D[n]s="_G"n="Factoryy"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="Factory"r=J I[n]=r n="SaveSettings"I=D[n]J=nil n=I()n="StopTween"I=D[n]j=D[s]s="Factoryy"r=j[s]n=I(r)n={}I=D["tGBoH7nM9p6SPp"]end end else if I<10311359 then if I<10306358 then if I<10303523 then Ky[193]=-5369.7431640625 Ky[188]="NameQuest"Ky[186]="Mon"Ky[183]="Lava Pirate"Ky[187]="LevelQuest"I=6121480 D[Ky[186]]=Ky[183]Ky[186]=2 Ky[189]="NameMon"D[Ky[187]]=Ky[186]Ky[191]="CFrame"Ky[187]="FireSideQuest"D[Ky[188]]=Ky[187]Ky[188]="Lava Pirate"D[Ky[189]]=Ky[188]Ky[190]=D[Ky[191]]Ky[192]=29.479633331299 Ky[191]="new"Ky[189]=Ky[190][Ky[191]]Ky[191]=-5404.1625976563 Ky[194]=-5000.0288085938 Ky[190]=Ky[189](Ky[191],Ky[192],Ky[193])Ky[192]="CFrame"Ky[189]="CFrameQuest"D[Ky[189]]=Ky[190]Ky[191]=D[Ky[192]]Ky[192]="new"Ky[193]=85.855773925781 Ky[189]=Ky[191][Ky[192]]Ky[192]=-5037.0166015625 Ky[191]=Ky[189](Ky[192],Ky[193],Ky[194])Ky[189]="CFrameMon"D[Ky[189]]=Ky[191]else I=j J=r I=15757384 end else if I<10309026 then H="Type"b=D[H]H="Circle"n=b==H I=n and 16049077 or 12305438 else Y=nil r=nil k=nil I=5226206 end end else if I<10319497 then if I<10316376 then J=h(4856576,{l[1];l[2]})n="pcall"I=D[n]n=I(J)I=9816103 else q="HumanoidRootPart"z=I F="FindFirstChild"F=H[F]F=F(H,q)g=F I=F and 8764579 or 7199376 end else I=2611087 end end end else if I<10356159 then if I<10331851 then if I<10324715 then if I<10323855 then Ky[161]=0 Ky[152]="NameQuest"Ky[156]=47.5923004 I=6121480 Ky[147]="Vampire"Ky[151]="LevelQuest"Ky[150]="Mon"D[Ky[150]]=Ky[147]Ky[165]=0 Ky[155]="CFrame"Ky[150]=2 D[Ky[151]]=Ky[150]Ky[159]=0 Ky[151]="ZombieQuest"D[Ky[152]]=Ky[151]Ky[160]=-0.95628953 Ky[153]="NameMon"Ky[152]="Vampire"Ky[162]=1 D[Ky[153]]=Ky[152]Ky[157]=-795.237061 Ky[164]=.95628953 Ky[158]=-0.29242146 Ky[166]=-0.29242146 Ky[154]=D[Ky[155]]Ky[163]=0 Ky[155]="new"Ky[153]=Ky[154][Ky[155]]Ky[155]=-5497.06152 Ky[154]=Ky[153](Ky[155],Ky[156],Ky[157],Ky[158],Ky[159],Ky[160],Ky[161],Ky[162],Ky[163],Ky[164],Ky[165],Ky[166])Ky[156]="CFrame"Ky[153]="CFrameQuest"D[Ky[153]]=Ky[154]Ky[157]=32.184638977051 Ky[158]=-1340.6597900391 Ky[155]=D[Ky[156]]Ky[156]="new"Ky[153]=Ky[155][Ky[156]]Ky[156]=-6037.66796875 Ky[155]=Ky[153](Ky[156],Ky[157],Ky[158])Ky[153]="CFrameMon"D[Ky[153]]=Ky[155]else s,Y=r(j,s)I=s and 15609236 or 8087023 end else if I<10326096 then I=5323300 else q="FoundPad"j=x[l[2]]p="FoundPad"C=D[q]q="Pad"Y=C[q]C="CFrame"S=Y[C]s=j(S)q=D[p]p="Pad"C=q[p]q="Position"p="Position"Y=C[q]q=x[l[1]]C=q[p]S=Y-C Y="Magnitude"s=S[Y]S=8 j=s<=S I=j and 10900977 or 5335515 end end else if I<10354865 then if I<10349293 then r="_G"n=D[r]r="Settings"J=G[1]I=n[r]n="SelectStats"r=J I[n]=r J=nil n="SaveSettings"I=D[n]n=I()I=D["trXQJ7irtyOO"]n={}else j="_G"r=D[j]j="FastAttack"J=r[j]I=J and 10267686 or 11584523 n=J end else d="table"P=D[d]e="Name"S=s d="find"k=P[d]d=Y[e]P=k(J,d)C=P I=P and 10484315 or 12277215 end end else if I<10377762 then if I<10373022 then if I<10364225 then Y="ipairs"e="GetChildren"I=D[Y]P=x[l[4]]e=P[e]d={e(P)}P={I(o(d))}C=P[2]k=P[3]Y=P[1]I=11213526 else I=5185123 end else F="FindFirstChildWhichIsA"F=H[F]q="Humanoid"F=F(H,q)z=not F I=z and 13030701 or 6277512 g=n n=z end else if I<10381073 then if I<10379010 then n=x[l[3]]r="Character"I=n[r]r=I n="Humanoid"I=r[n]j=I I="FindFirstChildOfClass"I=r[I]n="Tool"I=I(r,n)s=I n=s I=s and 5472186 or 7422822 else Y="SelectPlayer"I=8087218 S=D[Y]j=S end else Ky[13]="table"Ky[12]=D[Ky[13]]I=12196777 Ky[11]=Ky[12]~=L Ky[9]=Ky[11]end end end end else if I<10456298 then if I<10413323 then if I<10405457 then if I<10394245 then if I<10391908 then k="task"C=D[k]k="wait"e="HumanoidRootPart"d="_G"Y=C[k]k=.2 C=Y(k)C="AutoHaki"Y=D[C]C=Y()C="EquipWeapon"Y=D[C]P=D[d]d="SelectWeapon"k=P[d]C=Y(k)Y=x[l[2]]d=S[e]e="CFrame"P=d[e]e="Pos"d=D[e]k=P*d e="Humanoid"C=Y(k)C=I d=S[e]e="Health"P=d[e]d=0 k=P<=d Y=k I=k and 2499908 or 14444526 else Y=I P="Windowq"k=D[P]P="Content"C=k[P]k="FindFirstChild"P="TopFrame"k=C[k]k=k(C,P)I=k and 4855153 or 10749063 S=k end else if I<10404521 then J=B(9322972,{l[1]})n="pcall"I=D[n]n=I(J)I=22970 else Ky[117]="MyLevel"Ky[116]=D[Ky[117]]Ky[117]=774 I=5224222 Ky[115]=Ky[116]<=Ky[117]Ky[111]=Ky[115]end end else if I<10408590 then if I<10406176 then r=x[l[2]]j=x[l[3]]J=r==j I=7652410 n=J else Ky[105]="_G"Ky[94]="Số Người Tối Thiểu Để Bắt Đầu Dungeon"Ky[93]="Description"Ky[98]=4 Ky[101]="Default"Ky[96]=1 Ky[87]="AddSlider"Ky[95]="Min"Ky[92]="Min Player To Start Dungeon"Ky[104]=D[Ky[105]]Ky[97]="Max"Ky[105]="Settings"Ky[87]=Ky[89][Ky[87]]Ky[99]="Increment"Ky[91]="Name"Ky[100]=1 Ky[103]=Ky[104][Ky[105]]Ky[104]="PlayerDungeon"Ky[102]=Ky[103][Ky[104]]Ky[103]="Callback"Ky[104]=u(14803133,{})Ky[90]={[Ky[91]]=Ky[92],[Ky[93]]=Ky[94];[Ky[95]]=Ky[96],[Ky[97]]=Ky[98],[Ky[99]]=Ky[100];[Ky[101]]=Ky[102];[Ky[103]]=Ky[104]}Ky[99]="Challenge"Ky[92]="Select Difficulty"Ky[101]="_G"Ky[95]="Options"Ky[91]="Name"I=11123588 Ky[94]=""Ky[103]="All Cooldowns"Ky[98]="Hard"Ky[97]="Normal"Ky[96]={Ky[97];Ky[98];Ky[99]}Ky[93]="Description"Ky[87]=Ky[87](Ky[89],Ky[90])Ky[100]=D[Ky[101]]Ky[97]="Default"Ky[101]="Settings"Ky[87]="AddDropdown"Ky[99]=Ky[100][Ky[101]]Ky[100]="ModeDungeon"Ky[98]=Ky[99][Ky[100]]Ky[99]="Callback"Ky[100]=K(2859,{})Ky[90]={[Ky[91]]=Ky[92],[Ky[93]]=Ky[94];[Ky[95]]=Ky[96];[Ky[97]]=Ky[98],[Ky[99]]=Ky[100]}Ky[93]="Description"Ky[87]=Ky[89][Ky[87]]Ky[100]="Unbreakable"Ky[104]="Shadow"Ky[94]=""Ky[105]="Race Meter"Ky[92]="Auto Join Dungeon"Ky[87]=Ky[87](Ky[89],Ky[90])Ky[91]="Name"Ky[95]="Default"Ky[99]="_G"Ky[98]=D[Ky[99]]Ky[99]="Settings"Ky[97]=Ky[98][Ky[99]]Ky[87]="AddToggle"Ky[102]="Sniper"Ky[98]="JoinDungeon"Ky[96]=Ky[97][Ky[98]]Ky[87]=Ky[89][Ky[87]]Ky[99]="Skyjumps"Ky[97]="Callback"Ky[98]=R(4296182,{})Ky[90]={[Ky[91]]=Ky[92],[Ky[93]]=Ky[94];[Ky[95]]=Ky[96];[Ky[97]]=Ky[98]}Ky[93]="Gun"Ky[96]="Lifesteal"Ky[87]=Ky[87](Ky[89],Ky[90])Ky[98]="Overflow"Ky[90]="spawn"Ky[92]="Fruit"Ky[101]="HYPER"Ky[87]=D[Ky[90]]Ky[95]="Armor"Ky[91]=K(718298,{V,Ky[9]})Ky[90]=Ky[87](Ky[91])Ky[94]="Defense"Ky[91]="Sword"Ky[90]="Melee"Ky[97]="Fortress"Ky[87]={Ky[90],Ky[91],Ky[92];Ky[93];Ky[94];Ky[95];Ky[96];Ky[97];Ky[98],Ky[99];Ky[100],Ky[101];Ky[102];Ky[103];Ky[104],Ky[105]}Ky[104]="_G"Ky[90]="bufflist"Ky[94]="Description"Ky[92]="Name"Ky[100]="bufflist"Ky[97]=true Ky[98]="Options"Ky[95]=""Ky[93]="Select Card Buff"Ky[96]="MultiSelect"D[Ky[90]]=Ky[87]Ky[99]=D[Ky[100]]Ky[103]=D[Ky[104]]Ky[104]="Settings"Ky[90]="AddDropdown"Ky[90]=Ky[89][Ky[90]]Ky[100]="Default"Ky[102]=Ky[103][Ky[104]]Ky[103]="ChooseBuff"Ky[101]=Ky[102][Ky[103]]Ky[103]=h(4768725,{})Ky[102]="Callback"Ky[91]={[Ky[92]]=Ky[93];[Ky[94]]=Ky[95];[Ky[96]]=Ky[97];[Ky[98]]=Ky[99],[Ky[100]]=Ky[101],[Ky[102]]=Ky[103]}Ky[92]="Name"Ky[95]=""Ky[94]="Description"Ky[90]=Ky[90](Ky[89],Ky[91])Ky[93]="Auto Change Card Buff"Ky[100]="_G"Ky[99]=D[Ky[100]]Ky[96]="Default"Ky[100]="Settings"Ky[98]=Ky[99][Ky[100]]Ky[99]="ChangeBuff"Ky[90]="AddToggle"Ky[97]=Ky[98][Ky[99]]Ky[98]="Callback"Ky[90]=Ky[89][Ky[90]]Ky[99]=u(7058254,{})Ky[91]={[Ky[92]]=Ky[93],[Ky[94]]=Ky[95],[Ky[96]]=Ky[97],[Ky[98]]=Ky[99]}Ky[90]=Ky[90](Ky[89],Ky[91])Ky[96]="Default"Ky[91]="spawn"Ky[90]=D[Ky[91]]Ky[92]=W(16612499,{ny})Ky[95]="Farm Mob And Next Floor"Ky[91]=Ky[90](Ky[92])Ky[100]="_G"Ky[94]="Description"Ky[93]="Auto Farm Dungeon"Ky[92]="Name"Ky[99]=D[Ky[100]]Ky[100]="Settings"Ky[98]=Ky[99][Ky[100]]Ky[90]="AddToggle"Ky[99]="FarmDungeonHub"Ky[97]=Ky[98][Ky[99]]Ky[90]=Ky[89][Ky[90]]Ky[98]="Callback"Ky[99]=h(12067515,{})Ky[91]={[Ky[92]]=Ky[93],[Ky[94]]=Ky[95],[Ky[96]]=Ky[97];[Ky[98]]=Ky[99]}Ky[90]=Ky[90](Ky[89],Ky[91])Ky[90]=h(14641884,{})Ky[92]=h(3668910,{V;Ky[66];Ky[9]})Ky[94]="Description"Ky[93]="Return To Dungeon After Complete Dungeon"Ky[91]="CheckFloor"D[Ky[91]]=Ky[90]Ky[91]="GetDestroyMob"Ky[90]=B(2454683,{A,V})D[Ky[91]]=Ky[90]Ky[95]=""Ky[91]="GetMobDungeon"Ky[90]=B(11040267,{A;V})D[Ky[91]]=Ky[90]Ky[96]="Default"Ky[100]="_G"Ky[91]="spawn"Ky[90]=D[Ky[91]]Ky[91]=Ky[90](Ky[92])Ky[92]="Name"Ky[99]=D[Ky[100]]Ky[90]="AddToggle"Ky[100]="Settings"Ky[98]=Ky[99][Ky[100]]Ky[99]="ReturnDungeon"Ky[97]=Ky[98][Ky[99]]Ky[98]="Callback"Ky[99]=B(8767867,{})Ky[90]=Ky[89][Ky[90]]Ky[91]={[Ky[92]]=Ky[93];[Ky[94]]=Ky[95];[Ky[96]]=Ky[97],[Ky[98]]=Ky[99]}Ky[95]="Need 200 Simulation Data"Ky[92]=W(3349956,{ny;Ny})Ky[90]=Ky[90](Ky[89],Ky[91])Ky[91]="spawn"Ky[100]="_G"Ky[96]="Default"Ky[93]="Auto Random Trinket"Ky[90]=D[Ky[91]]Ky[91]=Ky[90](Ky[92])Ky[99]=D[Ky[100]]Ky[94]="Description"Ky[90]="AddToggle"Ky[92]="Name"Ky[90]=Ky[89][Ky[90]]Ky[100]="Settings"Ky[98]=Ky[99][Ky[100]]Ky[99]="RandomTrinketSpin"Ky[97]=Ky[98][Ky[99]]Ky[99]=K(10035972,{})Ky[98]="Callback"Ky[91]={[Ky[92]]=Ky[93],[Ky[94]]=Ky[95],[Ky[96]]=Ky[97];[Ky[98]]=Ky[99]}Ky[90]=Ky[90](Ky[89],Ky[91])Ky[92]=h(16008375,{Ky[16]})Ky[91]="spawn"Ky[90]=D[Ky[91]]Ky[91]=Ky[90](Ky[92])end else e="GetChildren"Y="ipairs"I=D[Y]P=x[l[3]]e=P[e]d={e(P)}P={I(o(d))}Y=P[1]C=P[2]I=11055635 k=P[3]end end else if I<10446367 then if I<10439484 then if I<10434705 then Y=x[s]S=not Y I=12687708 n=S else I=J and 16537687 or 6664603 end else s="ReplicatedStorage"j="game"r=D[j]J=G[1]j="GetService"j=r[j]j=j(r,s)r="Remotes"n=j[r]r="Redeem"I=n[r]n="InvokeServer"n=I[n]n=n(I,J)J=nil n={}I=D["xeVL99dMmZOLll"]end else if I<10453303 then if I<10449124 then Ky[39]="Gladiator"Ky[44]="NameQuest"Ky[47]="CFrame"Ky[50]=-3173.9035644531 Ky[42]="Mon"Ky[43]="LevelQuest"Ky[49]=-2925.8400878906 D[Ky[42]]=Ky[39]Ky[42]=2 Ky[45]="NameMon"D[Ky[43]]=Ky[42]Ky[43]="ColosseumQuest"D[Ky[44]]=Ky[43]Ky[48]=12.765586853027 Ky[44]="Gladiator"D[Ky[45]]=Ky[44]Ky[46]=D[Ky[47]]Ky[47]="new"Ky[45]=Ky[46][Ky[47]]Ky[47]=-1347.8530273438 Ky[46]=Ky[45](Ky[47],Ky[48],Ky[49])Ky[45]="CFrameQuest"Ky[48]="CFrame"D[Ky[45]]=Ky[46]Ky[47]=D[Ky[48]]Ky[49]=12.493511199951 Ky[48]="new"Ky[45]=Ky[47][Ky[48]]Ky[48]=-1152.7325439453 Ky[47]=Ky[45](Ky[48],Ky[49],Ky[50])Ky[45]="CFrameMon"D[Ky[45]]=Ky[47]I=15652541 else Gy=I Zy="pairs"ty=D[Zy]Zy=x[Y]oy=ty~=Zy I=oy and 13935729 or 13068571 ly=oy end else r="CheckHasQuest"j="Demonic Soul"J=D[r]r=J(j)I=r and 5651006 or 3394848 n=r end end end else if I<10485505 then if I<10474348 then if I<10466421 then if I<10461539 then n={}I=D["wmW4voD4ZKXy11"]else j,Y=s(r,j)I=j and 15839638 or 4248917 end else if I<10473327 then Ky[279]="MyLevel"I=8964386 Ky[278]=D[Ky[279]]Ky[279]=1724 Ky[277]=Ky[278]<=Ky[279]Ky[273]=Ky[277]else k="CFrame"I=x[l[4]]Y="CFrame"d=0 S=r[Y]C=D[k]k="new"Y=C[k]P=60 k=0 C=Y(k,P,d)s=S*C j=I(s)I=16507127 end end else if I<10484610 then if I<10482330 then e="Humanoid"P=I d="FindFirstChild"d=S[d]d=d(S,e)k=d I=d and 12317732 or 2048523 else k="FindFirstChild"k=Y[k]P="HumanoidRootPart"k=k(Y,P)C=k I=12277215 end else d="CFrame"E="_G"P=D[d]d="new"n=P[d]e=D[E]E="FarmDistace"d=e[E]e=0 E=0 P=n(d,e,E)n="Pos"I=10898059 D[n]=P end end else if I<10492674 then if I<10489802 then if I<10489748 then r,S=j(J,r)I=r and 10119120 or 14660717 else n="pcall"j=R(6915206,{l[2]})I=D[n]n=I(j)I="FindFirstChild"I=r[I]n="HumanoidRootPart"I=I(r,n)j=I I=not j I=I and 3688961 or 11308640 end else Ky[129]="identifyexecutor"I=10034259 Ky[128]=D[Ky[129]]Ky[129]=Ky[128]()Ky[128]="executorName"D[Ky[128]]=Ky[129]end else if I<10507701 then if I<10499573 then C=I e="v"d=D[e]e="Parent"P=d[e]k=not P Y=k I=k and 6458587 or 5747370 else S="FindFirstChild"s=x[l[3]]C="SelectPlayer"Y=D[C]S=s[S]S=S(s,Y)Y=I I=S and 1681789 or 13584449 s=S end else I=8747000 end end end end end end end end else if I<11529124 then if I<11036996 then if I<10737243 then if I<10630076 then if I<10568539 then if I<10549618 then if I<10529672 then if I<10523416 then if I<10518546 then H=nil b=nil g=nil I=9039242 z=nil else C="ToolTip"Y=S[C]C="Sword"s=j I=Y==C I=I and 14928348 or 14481843 end else if I<10524847 then I=5487322 ty="math"oy=D[ty]ty="random"Gy=oy[ty]ly=Gy~=E X=ly else s="MyLevel"J=I j=D[s]s=1 r=j>=s n=r I=r and 13606054 or 8850578 end end else if I<10544762 then if I<10538602 then s=1 S=2 r=x[l[1]]j=r(s,S)r=1 J=j==r I=J and 7652410 or 10405605 n=J else s,S=r(j,s)I=s and 4529029 or 391132 end else I=e P=d I=5805677 end end else if I<10557883 then if I<10554471 then if I<10553016 then j=I C="v"Y=D[C]C="Parent"S=Y[C]s=not S I=s and 3094818 or 8669654 r=s else P="E"C=I k="FindFirstChild"k=S[k]k=k(S,P)I=k and 10624669 or 8167128 Y=k end else if I<10556296 then J="_G"n=D[J]J="AutoFarm"I=n[J]I=I and 11554349 or 7660669 else E=P b=I I=P and 6024183 or 8023096 end end else if I<10559549 then if I<10559250 then S="CFrame"s=D[S]S="new"n=s[S]S=0 k="_G"C=D[k]k="FarmDistace"Y=C[k]C=0 s=n(S,Y,C)n="Pos"D[n]=s I=5394912 else I=Ky[330]I=Ky[327]and 13305776 or 13210813 end else Ky[71]="Fountain City"Ky[70]="Under Water Island"Ky[63]="MarineFord"Ky[62]="Snow Island"Ky[60]="Pirate Village"Ky[65]="Sky Island 1"Ky[73]="Mob Island"Ky[64]="Colosseum"Ky[57]="Marine"I=15632798 Ky[56]="WindMill"Ky[66]="Sky Island 2"Ky[59]="Jungle"Ky[61]="Desert"Ky[67]="Sky Island 3"Ky[69]="Magma Village"Ky[72]="Shank Room"Ky[58]="Middle Town"Ky[68]="Prison"Ky[47]={Ky[56],Ky[57],Ky[58];Ky[59],Ky[60];Ky[61],Ky[62];Ky[63],Ky[64];Ky[65],Ky[66];Ky[67];Ky[68],Ky[69];Ky[70];Ky[71];Ky[72];Ky[73]}Ky[56]="IslandList"D[Ky[56]]=Ky[47]end end end else if I<10601789 then if I<10580919 then if I<10572232 then if I<10571444 then a="_G"p=D[a]a="SelectMaterial"q=p[a]p="Radioactive Material"F=q==p I=F and 1924593 or 3781490 else I=x[l[1]]j="CFrame"r=D[j]j="new"S=1582.2380371094 J=r[j]j=-690.33081054688 s=15.09425163269 r={J(j,s,S)}n=I(o(r))I=12007480 end else if I<10573945 then C=nil I=15128029 k=nil else I=P I=k and 13691842 or 3479428 end end else if I<10600407 then if I<10598759 then I=D["BqbSJPBaAg3X"]n={}else d=nil I=10672602 e=nil end else n="require"I=D[n]j="ItemReplicationService"r=x[l[1]]J=r[j]n={I(J)}I=D["IKFdTM4QwbVmj7"]n={o(n)}end end else if I<10619956 then if I<10610477 then if I<10608991 then r="HasNearMob"J=D[r]I=J and 4456205 or 8417457 else e="Fruits"d=S==e I=d and 9002702 or 9195647 end else n={}I=D["UftIsMXkLVAPTt"]end else if I<10624808 then if I<10623263 then Ky[423]="Snow Demon"Ky[428]="NameQuest"Ky[426]="Mon"Ky[429]="NameMon"D[Ky[426]]=Ky[423]Ky[432]=20.378934860229 Ky[427]="LevelQuest"Ky[431]="CFrame"Ky[426]=2 D[Ky[427]]=Ky[426]Ky[427]="CandyQuest1"D[Ky[428]]=Ky[427]Ky[433]=-14446.334960938 Ky[428]="Snow Demon"D[Ky[429]]=Ky[428]Ky[430]=D[Ky[431]]Ky[431]="new"Ky[429]=Ky[430][Ky[431]]Ky[431]=-1150.0400390625 Ky[430]=Ky[429](Ky[431],Ky[432],Ky[433])Ky[432]="CFrame"I=7654952 Ky[429]="CFrameQuest"D[Ky[429]]=Ky[430]Ky[431]=D[Ky[432]]Ky[432]="new"Ky[433]=71.247764587402 Ky[434]=-14538.609375 Ky[429]=Ky[431][Ky[432]]Ky[432]=-880.20062255859 Ky[431]=Ky[429](Ky[432],Ky[433],Ky[434])Ky[429]="CFrameMon"D[Ky[429]]=Ky[431]else I=8167128 d="Eye3"P="E"k=S[P]P="FindFirstChild"P=k[P]P=P(k,d)Y=P end else Ky[288]=28.731239318848 Ky[282]="Mon"Ky[279]="Marine Rear Admiral"Ky[285]="LevelQuest"D[Ky[282]]=Ky[279]Ky[283]="NameMon"Ky[282]="Marine Rear Admiral"Ky[284]="NameQuest"D[Ky[283]]=Ky[282]Ky[283]="MarineTreeIsland"D[Ky[284]]=Ky[283]Ky[284]=2 Ky[287]="CFrame"D[Ky[285]]=Ky[284]Ky[286]=D[Ky[287]]Ky[287]="new"Ky[285]=Ky[286][Ky[287]]Ky[289]=-6740.0551757813 Ky[287]=2179.98828125 Ky[286]=Ky[285](Ky[287],Ky[288],Ky[289])Ky[285]="CFrameQuest"D[Ky[285]]=Ky[286]Ky[290]=-7001.5986328125 Ky[289]=160.52406311035 Ky[288]="CFrame"Ky[287]=D[Ky[288]]Ky[288]="new"Ky[285]=Ky[287][Ky[288]]Ky[288]=3656.7736816406 Ky[287]=Ky[285](Ky[288],Ky[289],Ky[290])Ky[285]="CFrameMon"D[Ky[285]]=Ky[287]I=7654952 end end end end else if I<10667031 then if I<10642680 then if I<10640104 then if I<10631553 then if I<10630782 then a="Humanoid"I=4808951 p=P[a]a="Health"q=p[a]p=0 F=q>p g=F else n={}I=D["tYsW6yKjlrP6Tq"]end else if I<10636380 then I=D["s5Wpl3Zb6LYQ"]n={}else n=x[J]r="Character"I=n[r]r=Q()x[r]=I n=x[r]I=not n I=I and 2039620 or 9832841 end end else if I<10641237 then if I<10640478 then I=205947 else Ky[363]="MyLevel"Ky[362]=D[Ky[363]]Ky[363]=2149 Ky[361]=Ky[362]<=Ky[363]Ky[357]=Ky[361]I=11226398 end else e=I H="Type"b=k[H]H="Moveset"E=b==H I=E and 11709316 or 6561559 d=E end end else if I<10654148 then if I<10651226 then if I<10646836 then Ky[9]="Vector3"Ky[6]="Water"Ky[8]=D[Ky[9]]Ky[10]=53 Ky[9]="new"Ky[7]=Ky[8][Ky[9]]I=6008710 Ky[15]=1384 Ky[9]=61350 Ky[8]=Ky[7](Ky[9],Ky[10],Ky[15])Ky[4]={[Ky[6]]=Ky[8]}x[Ky[5]]=Ky[4]else I=1682222 end else if I<10652671 then I=s and 12272715 or 12192823 else V="MyLevel"i=D[V]V=39 a=i<=V I=9737905 z=a end end else if I<10658305 then if I<10656282 then J=G[1]n="_G"r=J I=D[n]n="AutoBuyChip"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="BuyChip"r=J I[n]=r J=nil n="SaveSettings"I=D[n]n=I()n={}I=D["w1SG1OhuSP8BK"]else Ky[17]=1 Ky[14]=I Ky[16]=Ky[5][Ky[17]]Ky[17]=false Ky[15]=Ky[16]==Ky[17]Ky[13]=Ky[15]I=Ky[15]and 460876 or 3879421 end else d="ItemId"P="getDataFromId"k=x[l[3]]I=k[P]P=C[d]k=I(P)Y=s I="unwrap"I=k[I]I=I(k)k=I I=k and 12056640 or 8936671 P=k end end end else if I<10704029 then if I<10688235 then if I<10674334 then if I<10668879 then I=14413665 S=nil s=nil else k=nil P=nil I=7848982 end else if I<10679341 then j="CFrame"I=x[l[1]]r=D[j]j="new"J=r[j]s=219.7956237793 S=1369.3101806641 j=-1503.6224365234 r={J(j,s,S)}n=I(o(r))I=12007480 else I=D["R53QhbWUFvpe"]n={}end end else if I<10698151 then if I<10694518 then r="World2"J=D[r]I=J and 1073467 or 6882651 else ny=I Qy="getmetatable"Jy=D[Qy]xy=Jy~=S Zy=xy I=xy and 11262819 or 6580732 end else d=nil e=nil I=86241 end end else if I<10721900 then if I<10710495 then if I<10705484 then n="wait"J=.3 I=D[n]n=I(J)I=n and 13082926 or 12434652 else I=Ky[90]I=Ky[87]and 15669628 or 12950811 end else n="pcall"I=D[n]J=K(5910617,{l[1]})n=I(J)I=7943248 end else if I<10735860 then if I<10732419 then I=C and 15441062 or 14680465 else I=n and 12343157 or 972558 end else I=11379350 end end end end end else if I<10882960 then if I<10796911 then if I<10765221 then if I<10747220 then if I<10739777 then if I<10738408 then I=Ky[84]I=Ky[81]and 8521812 or 7014449 else Y="_G"S=D[Y]Y="SpawnCake"s=S[Y]I=s and 337682 or 4554898 end else if I<10744143 then I=true n={I}I=D["dBDuAarZx6Md"]else Y="Character"I=S[Y]I=I and 9679878 or 11229178 s=r end end else if I<10764877 then if I<10750930 then s=S I=Y I=7151699 else Iy="Data"y=x[l[2]]U=y[Iy]y="Race"M=U[y]I=1288738 U="Value"L=M[U]M="Ghoul"V=L==M a=V end else I=x[l[1]]n=I()I=D["jiJxg9d6Zrg3UX"]n={}end end else if I<10783993 then if I<10772753 then if I<10769836 then I=e I=15406325 k=d else Ky[81]="World3"Ky[80]=D[Ky[81]]I=Ky[80]and 2334204 or 4270664 end else if I<10776181 then I=16638060 else Ky[48]=I Ky[51]="MyLevel"Ky[50]=D[Ky[51]]Ky[51]=300 Ky[49]=Ky[50]>=Ky[51]I=Ky[49]and 3418131 or 6000142 Ky[45]=Ky[49]end end else if I<10786145 then if I<10784895 then I=n and 15178842 or 15005973 else J="teleport"I=x[l[1]]n="InvokeServer"n=I[n]r=x[l[2]]n=n(I,J,r)n={}I=D["7yLag7BX0iuE"]end else k=I P="FindFirstChild"d="Humanoid"P=S[P]P=P(S,d)C=P I=P and 11249217 or 2932245 end end end else if I<10855906 then if I<10838072 then if I<10831205 then if I<10820295 then n={}I=D["bVr9v0UUnt6wo"]else d=nil P=nil I=7343489 e=nil end else if I<10832202 then r="_G"J=D[r]r="QuestAccept"I=J[r]I=I and 1638017 or 5472900 else J=G[1]n="_G"I=D[n]n="TeleFruits"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="FruitsTp"I[n]=r J=nil n="SaveSettings"I=D[n]n=I()I=D["aE09Fz6RLQwU"]n={}end end else if I<10845848 then if I<10841280 then C="IsA"s=j k="Tool"C=S[C]C=C(S,k)I=C and 4304190 or 818584 Y=C else k="tonumber"C=D[k]r=S d="Name"P=Y[d]k=C(P)P=I C=k I=k and 7887735 or 15256532 end else I=Ky[384]I=Ky[381]and 14379354 or 2813064 end end else if I<10864828 then if I<10861870 then if I<10857581 then I=7326748 else I=7294592 end else J="wait"r=1 I=D[J]J=I(r)J="Hop"I=D[J]J=I()I=14543346 end else if I<10873551 then if I<10869849 then Y="_G"I=5236107 S=D[Y]Y="GomQuai"s=S[Y]j=not s n=j else J="task"n=D[J]J="wait"I=n[J]J=3 n=I(J)I=n and 7199110 or 11014001 end else r="❌️ Not Spawn"n="Update"I=x[l[3]]n=I[n]J="Status Elite Hunter:"n=n(I,J,r)I=4882245 end end end end else if I<10960678 then if I<10940428 then if I<10912991 then if I<10898235 then if I<10888553 then I=x[l[1]]S=2771.5224609375 j="CFrame"s=29.2767333984 r=D[j]j="new"J=r[j]j=-11.3114557266 r={J(j,s,S)}n=I(o(r))I=12007480 else I=5394912 C=nil end else if I<10900802 then b="Character"d=S[b]I=13205297 b="FindFirstChild"b=d[b]H="HumanoidRootPart"b=b(d,H)C=b else S="PlayerInPad"s=D[S]C="_G"Y=D[C]C="MiniumDungeon"S=Y[C]j=s>=S I=j and 11795947 or 7834100 end end else if I<10928308 then if I<10921034 then j="Dough King"n="GetMobAlive"I=D[n]r="Cake Prince"J={r;j}n=I(J)J="v"I="v"D[I]=n I=D[J]I=I and 7680555 or 7005344 else n="pcall"J=u(15520337,{l[1];l[2],l[3];l[4]})I=D[n]n=I(J)I=8186367 end else I=false n={I}I=D["la6Y84zQFFv4b"]end end else if I<10948786 then if I<10942046 then if I<10941843 then I=C and 14964118 or 15128029 else j="_G"r=D[j]j="AutoElitehunter"J=r[j]n=J I=J and 5178423 or 69219 end else I=my I=uy and 8766348 or 14678813 end else if I<10957718 then if I<10952072 then Y="SkyMoon"S=D[Y]I=15260917 Y="MoonTextureId"s=S[Y]j=s else s="task"j=D[s]s="wait"I=j[s]s=.2 S="v"j=I(s)j="KillMobAlive"k="v"I=D[j]C="_G"s=D[S]Y=D[C]C="Auto_Rainbow_Haki"S=Y[C]j=I(s,S)C=D[k]k="Humanoid"Y=C[k]C="Health"S=Y[C]Y=0 s=S<=Y I=s and 381169 or 915832 j=s end else e="HumanoidRootPart"d=S[e]P=I E="OriginalSize"e="FindFirstChild"e=d[e]e=e(d,E)k=e I=e and 1222718 or 7202512 end end end else if I<11004810 then if I<10980041 then if I<10969588 then if I<10968138 then I=1682222 else S=nil Y=nil I=15363931 end else if I<10971294 then C=k I=P I=1080979 else F="Humanoid"z=k[F]F="Health"I=16362852 g=z[F]z=0 H=g>z E=H end end else if I<10998323 then if I<10994534 then I=12911579 j="wait"s=5 r=D[j]j=r(s)j="Hop"r=D[j]j=r()else I=Ky[186]I=Ky[183]and 10299530 or 2748402 end else sy=I cy="S"jy=g(ry,cy)cy=jy I=jy and 2911170 or 9932975 end end else if I<11018299 then if I<11015413 then if I<11010221 then I=x[l[1]]r=1000000 J=5000 n=I(J,r)I="GetFruitsUnder1M"D[I]=n J="GetFruitsUnder1M"I=D[J]I=I and 2840515 or 8738446 else I=D["InNvj8femmyC2"]n={}end else I=J and 14148533 or 9677791 end else if I<11034719 then if I<11033535 then I=Y and 217221 or 14650044 else S="Remotes"s=x[l[3]]j=s[S]s="CommF_"S="RichSon"r=j[s]j="InvokeServer"j=r[j]s="ProQuestProgress"j=j(r,s,S)r=0 I=j==r I=I and 9962464 or 10263269 end else I=n and 6719491 or 883431 end end end end end end else if I<11246741 then if I<11142679 then if I<11099451 then if I<11072901 then if I<11059322 then if I<11054081 then if I<11039267 then I=1758283 Ky[261]="MyLevel"Ky[260]=D[Ky[261]]Ky[261]=1624 Ky[259]=Ky[260]<=Ky[261]Ky[255]=Ky[259]else n="MobDungeon"r="ipairs"I=nil D[n]=I n=600 C="GetChildren"J="DistanceMobDungeon"D[J]=n J=D[r]S=x[l[1]]C=S[C]Y={C(S)}I=10543649 S={J(o(Y))}r=S[1]j=S[2]s=S[3]end else if I<11056907 then k,d=Y(C,k)I=k and 12948598 or 10363571 else I=5986607 end end else if I<11065148 then if I<11061690 then J=G[1]r=G[2]I=not r I=I and 11192914 or 1927907 else j="CFrame"s=50.473892211914 S=-10232.568359375 I=x[l[1]]r=D[j]j="new"J=r[j]j=-2062.7475585938 r={J(j,s,S)}n=I(o(r))I=12007480 end else d="FindFirstChild"P=I e="Humanoid"d=Y[d]d=d(Y,e)k=d I=d and 251946 or 10970809 end end else if I<11086900 then if I<11085086 then if I<11082083 then I=E and 15162635 or 10702813 else I=H C=I I=12052789 g=b Y=g end else if I<11086126 then Y="_G"S=D[Y]Y="HealthBackFarm"I=11468958 s=S[Y]r=s else I=x[l[1]]j="CFrame"r=D[j]j="new"s=29.8788261 J=r[j]S=-28.3547478 j=-1442.16553 r={J(j,s,S)}n=I(o(r))I=12007480 end end else if I<11091660 then if I<11088037 then S="SkyMoon"s=D[S]I=6081410 S="MoonTextureId"j=s[S]r=j else d="ToolTip"P=Y[d]k=P==J I=12172476 C=k end else n={}I=D["qSItRV3vl4l4wD"]end end end else if I<11119612 then if I<11107338 then if I<11100817 then if I<11100235 then I=962400 d=nil else n="pcall"J=B(4118039,{l[1];l[2]})I=D[n]n=I(J)I=3087458 end else if I<11101443 then P="FindFirstChild"k=I d="E"P=S[P]P=P(S,d)C=P I=P and 2921229 or 5475858 else I=E and 8642120 or 10599836 end end else if I<11118399 then if I<11117096 then j,S=J(r,j)I=j and 10838857 or 3558534 else S=I P="_G"k=D[P]P="AuraIsland"C=k[P]Y=not C I=Y and 7518230 or 11450584 s=Y end else Ky[129]=0 Ky[120]="AutoClick"Ky[123]=.1 Ky[121]=true Ky[122]="ClickDelay"I=Ky[119]Ky[119]={[Ky[120]]=Ky[121];[Ky[122]]=Ky[123]}Ky[120]=Q()x[Ky[120]]=Ky[119]Ky[127]="Players"Ky[121]=Q()Ky[119]={}Ky[130]=36 x[Ky[121]]=Ky[119]Ky[119]=x[Ky[121]]Ky[123]=0 Ky[122]="AttackCooldown"Ky[119][Ky[122]]=Ky[123]Ky[134]="Image"Ky[132]=255 Ky[123]={}Ky[119]=x[Ky[121]]Ky[122]="Connections"Ky[119][Ky[122]]=Ky[123]Ky[119]=x[Ky[121]]Ky[128]=120 Ky[123]=R(12758493,{})Ky[122]="IsAlive"Ky[119][Ky[122]]=Ky[123]Ky[126]="game"Ky[119]=Q()Ky[122]=R(12663017,{H})x[Ky[119]]=Ky[122]Ky[122]=x[Ky[121]]Ky[123]="FastAttack"Ky[124]=R(2252243,{Ky[97];Ky[116],Ky[98],Ky[113],H;Ky[99],Ky[119];E;Ky[121];Ky[107];y,V;M;Ky[95],Ky[120],Ky[114]})Ky[125]=Ky[124]()Ky[122][Ky[123]]=Ky[125]Ky[124]="Instance"Ky[123]=D[Ky[124]]Ky[124]="new"Ky[122]=Ky[123][Ky[124]]Ky[124]="ScreenGui"Ky[123]=Ky[122](Ky[124])Ky[125]=D[Ky[126]]Ky[122]="Parent"Ky[126]="GetService"Ky[126]=Ky[125][Ky[126]]Ky[126]=Ky[126](Ky[125],Ky[127])Ky[125]="LocalPlayer"Ky[124]=Ky[126][Ky[125]]Ky[126]="PlayerGui"Ky[125]="WaitForChild"Ky[127]="UDim2"Ky[125]=Ky[124][Ky[125]]Ky[125]=Ky[125](Ky[124],Ky[126])Ky[123][Ky[122]]=Ky[125]Ky[125]="Instance"Ky[124]=D[Ky[125]]Ky[125]="new"Ky[122]=Ky[124][Ky[125]]Ky[125]="TextButton"Ky[124]=Ky[122](Ky[125])Ky[135]="rbxassetid://112260905957264"Ky[122]="Parent"Ky[125]=Ky[123]Ky[124][Ky[122]]=Ky[125]Ky[122]="Size"Ky[126]=D[Ky[127]]Ky[127]="new"Ky[125]=Ky[126][Ky[127]]Ky[127]=0 Ky[126]=Ky[125](Ky[127],Ky[128],Ky[129],Ky[130])Ky[127]="UDim2"Ky[124][Ky[122]]=Ky[126]Ky[122]="Position"Ky[128]=.2 Ky[126]=D[Ky[127]]Ky[127]="fromScale"Ky[125]=Ky[126][Ky[127]]Ky[127]=.01 Ky[126]=Ky[125](Ky[127],Ky[128])Ky[124][Ky[122]]=Ky[126]Ky[127]="Vector2"Ky[128]=.5 Ky[122]="AnchorPoint"Ky[126]=D[Ky[127]]Ky[127]="new"Ky[125]=Ky[126][Ky[127]]Ky[127]=0 Ky[126]=Ky[125](Ky[127],Ky[128])Ky[124][Ky[122]]=Ky[126]Ky[127]="Color3"Ky[122]="BackgroundColor3"Ky[129]=255 Ky[128]=170 Ky[126]=D[Ky[127]]Ky[137]=5 Ky[127]="fromRGB"Ky[125]=Ky[126][Ky[127]]Ky[127]=0 Ky[126]=Ky[125](Ky[127],Ky[128],Ky[129])Ky[124][Ky[122]]=Ky[126]Ky[129]=255 Ky[122]="Text"Ky[125]="Stop Tween"Ky[124][Ky[122]]=Ky[125]Ky[127]="Color3"Ky[126]=D[Ky[127]]Ky[122]="TextColor3"Ky[127]="fromRGB"Ky[125]=Ky[126][Ky[127]]Ky[127]=255 Ky[128]=255 Ky[126]=Ky[125](Ky[127],Ky[128],Ky[129])Ky[124][Ky[122]]=Ky[126]Ky[122]="TextScaled"Ky[125]=false Ky[124][Ky[122]]=Ky[125]Ky[125]=16 Ky[122]="TextSize"Ky[124][Ky[122]]=Ky[125]Ky[125]=true Ky[122]="TextWrapped"Ky[128]="Enum"Ky[129]=6 Ky[124][Ky[122]]=Ky[125]Ky[127]=D[Ky[128]]Ky[128]="Font"Ky[122]="Font"Ky[126]=Ky[127][Ky[128]]Ky[127]="GothamBold"Ky[125]=Ky[126][Ky[127]]Ky[124][Ky[122]]=Ky[125]Ky[126]="Instance"Ky[128]="UDim"Ky[122]="BorderSizePixel"Ky[133]="Done Load Script 4/4"Ky[125]=0 Ky[124][Ky[122]]=Ky[125]Ky[125]=D[Ky[126]]Ky[126]="new"Ky[122]=Ky[125][Ky[126]]Ky[126]="UIPadding"Ky[125]=Ky[122](Ky[126])Ky[127]=D[Ky[128]]Ky[122]="PaddingLeft"Ky[128]="new"Ky[126]=Ky[127][Ky[128]]Ky[128]=0 Ky[127]=Ky[126](Ky[128],Ky[129])Ky[125][Ky[122]]=Ky[127]Ky[128]="UDim"Ky[122]="PaddingRight"Ky[127]=D[Ky[128]]Ky[128]="new"Ky[129]=6 Ky[126]=Ky[127][Ky[128]]Ky[128]=0 Ky[127]=Ky[126](Ky[128],Ky[129])Ky[125][Ky[122]]=Ky[127]Ky[130]=10 Ky[129]="UDim"Ky[126]=Ky[124]Ky[127]="Instance"Ky[122]="Parent"Ky[125][Ky[122]]=Ky[126]Ky[126]=D[Ky[127]]Ky[127]="new"Ky[122]=Ky[126][Ky[127]]Ky[127]="UICorner"Ky[126]=Ky[122](Ky[127])Ky[122]="CornerRadius"Ky[128]=D[Ky[129]]Ky[129]="new"Ky[127]=Ky[128][Ky[129]]Ky[129]=0 Ky[128]=Ky[127](Ky[129],Ky[130])Ky[126][Ky[122]]=Ky[128]Ky[130]="Color3"Ky[122]="Parent"Ky[127]=Ky[124]Ky[126][Ky[122]]=Ky[127]Ky[128]="Instance"Ky[127]=D[Ky[128]]Ky[128]="new"Ky[131]=255 Ky[122]=Ky[127][Ky[128]]Ky[128]="UIStroke"Ky[127]=Ky[122](Ky[128])Ky[128]=Ky[124]Ky[122]="Parent"Ky[127][Ky[122]]=Ky[128]Ky[122]="Color"Ky[129]=D[Ky[130]]Ky[130]="fromRGB"Ky[128]=Ky[129][Ky[130]]Ky[130]=255 Ky[129]=Ky[128](Ky[130],Ky[131],Ky[132])Ky[127][Ky[122]]=Ky[129]Ky[131]="Enum"Ky[128]=1.5 Ky[122]="Thickness"Ky[127][Ky[122]]=Ky[128]Ky[128]=0 Ky[122]="Transparency"Ky[127][Ky[122]]=Ky[128]Ky[122]="ApplyStrokeMode"Ky[130]=D[Ky[131]]Ky[131]="ApplyStrokeMode"Ky[129]=Ky[130][Ky[131]]Ky[136]="Duration"Ky[130]="Border"Ky[128]=Ky[129][Ky[130]]Ky[127][Ky[122]]=Ky[128]Ky[128]="MouseButton1Click"Ky[129]=R(11310768,{Ky[3];V})Ky[122]=Ky[124][Ky[128]]Ky[128]="Connect"Ky[128]=Ky[122][Ky[128]]Ky[128]=Ky[128](Ky[122],Ky[129])Ky[132]="Content"Ky[131]="Notification Sike Hub"Ky[128]="Notify"Ky[130]="Title"Ky[129]={[Ky[130]]=Ky[131];[Ky[132]]=Ky[133],[Ky[134]]=Ky[135],[Ky[136]]=Ky[137]}Ky[122]=x[Ky[26]]Ky[128]=Ky[122][Ky[128]]Ky[128]=Ky[128](Ky[122],Ky[129])Ky[128]="executorName"Ky[122]="Unknown"D[Ky[128]]=Ky[122]Ky[132]="identifyexecutor"Ky[130]="typeof"Ky[129]=D[Ky[130]]Ky[131]=D[Ky[132]]Ky[130]=Ky[129](Ky[131])Ky[129]="function"Ky[128]=Ky[130]==Ky[129]I=Ky[128]and 10491449 or 12541143 end end else if I<11128278 then if I<11124258 then if I<11123844 then Ky[96]="Default"Ky[92]="Name"Ky[95]=""Ky[94]="Description"Ky[93]="Auto Reconnect Dungeon"Ky[100]="_G"Ky[99]=D[Ky[100]]I=9280606 Ky[100]="Settings"Ky[98]=Ky[99][Ky[100]]Ky[99]="ConnectDungeon"Ky[97]=Ky[98][Ky[99]]Ky[99]=R(11861885,{})Ky[90]="AddToggle"Ky[98]="Callback"Ky[90]=Ky[89][Ky[90]]Ky[91]={[Ky[92]]=Ky[93],[Ky[94]]=Ky[95],[Ky[96]]=Ky[97];[Ky[98]]=Ky[99]}Ky[92]=W(15439568,{ny})Ky[90]=Ky[90](Ky[89],Ky[91])Ky[91]="spawn"Ky[90]=D[Ky[91]]Ky[95]="Raids"Ky[91]=Ky[90](Ky[92])Ky[90]="AddSection"Ky[90]=Ky[89][Ky[90]]Ky[91]="Raid"Ky[90]=Ky[90](Ky[89],Ky[91])Ky[90]={}Ky[91]="Raidslist"D[Ky[91]]=Ky[90]Ky[98]="RaidsModule"Ky[92]="require"Ky[91]=D[Ky[92]]Ky[94]=x[Ny]Ky[93]=Ky[94][Ky[95]]Ky[92]=Ky[91](Ky[93])Ky[91]="RaidsModule"D[Ky[91]]=Ky[92]Ky[93]="pairs"Ky[91]=D[Ky[93]]Ky[97]=D[Ky[98]]Ky[98]="raids"Ky[96]=Ky[97][Ky[98]]Ky[97]={Ky[91](Ky[96])}Ky[95]=Ky[97][3]Ky[94]=Ky[97][2]Ky[93]=Ky[97][1]else Ky[117]=x[Ky[98]]Ky[120]="Net"Ky[119]=x[Ky[113]]Ky[118]=Ky[117](Ky[119],Ky[120])I=8028639 Ky[115]=Ky[118]end else j="_G"r=D[j]j="SelectWeaponEquip"J=r[j]r="Sword"I=J==r I=I and 9881728 or 7236624 end else if I<11138329 then if I<11130422 then I=12669929 else xy=nil ny=nil Dy=nil I=1388187 Jy=nil end else C="_G"Y=D[C]I=14071452 C="FarmMob"S=Y[C]s=not S r=s end end end end else if I<11192723 then if I<11170441 then if I<11161576 then if I<11149776 then if I<11144940 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Zombie Island"I=n==J I=I and 9569474 or 1750496 else I=9220113 end else if I<11160664 then I=Ky[24]I=Ky[21]and 3056391 or 15828047 else r=x[l[2]]J=not r n=J I=334972 end end else if I<11165194 then if I<11162762 then d="_G"k="table"C=D[k]k="remove"I=C[k]P=D[d]Y=nil d="toposTween"k=P[d]C=I(k,S)S=nil I=9264128 else Ky[36]="Home"Ky[44]="https://discord.gg/yqaMxpYJy8"Ky[35]="Home"Ky[32]=x[Ky[26]]Ky[33]="MakeTab"Ky[40]="rbxassetid://112260905957264"Ky[34]={Ky[35];Ky[36]}Ky[45]="Members"Ky[48]=8000 Ky[36]="Sike Hub Community"Ky[37]="Description"Ky[35]="Title"Ky[47]="Online"Ky[33]=Ky[32][Ky[33]]Ky[33]=Ky[33](Ky[32],Ky[34])Ky[41]="Logo"Ky[42]="rbxassetid://112260905957264"Ky[32]="AddSection"Ky[34]="Script"Ky[38]="Notification Script Update,.."Ky[39]="Banner"Ky[32]=Ky[33][Ky[32]]Ky[46]=30000 Ky[43]="Invite"Ky[32]=Ky[32](Ky[33],Ky[34])Ky[34]={[Ky[35]]=Ky[36],[Ky[37]]=Ky[38];[Ky[39]]=Ky[40];[Ky[41]]=Ky[42];[Ky[43]]=Ky[44],[Ky[45]]=Ky[46],[Ky[47]]=Ky[48]}Ky[32]="AddDiscordInvite"Ky[38]="Debounce"Ky[37]="Copy Config Translate/Save Config Script"Ky[32]=Ky[33][Ky[32]]Ky[39]=.5 Ky[32]=Ky[32](Ky[33],Ky[34])Ky[34]="Update 2/12/2026"Ky[32]="AddParagraph"Ky[32]=Ky[33][Ky[32]]Ky[41]=u(2102924,{})Ky[35]=""Ky[32]=Ky[32](Ky[33],Ky[34],Ky[35])Ky[32]="_G.AutoTranslate = true\n_G.SaveConfig = true\nloadstring(game:HttpGet('https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/Sike_Hub_Full.lua'))()"Ky[34]="Sikeconfig"Ky[40]="Callback"D[Ky[34]]=Ky[32]Ky[34]="AddButton"Ky[36]="Name"Ky[34]=Ky[33][Ky[34]]Ky[35]={[Ky[36]]=Ky[37];[Ky[38]]=Ky[39];[Ky[40]]=Ky[41]}Ky[34]=Ky[34](Ky[33],Ky[35])Ky[34]=x[Ky[26]]Ky[38]="Server"Ky[37]="Status & Server"Ky[36]={Ky[37];Ky[38]}Ky[37]=""Ky[35]="MakeTab"Ky[35]=Ky[34][Ky[35]]Ky[35]=Ky[35](Ky[34],Ky[36])Ky[36]="Private Server: ❌"Ky[34]="AddParagraph"Ky[40]="PrivateServerOwnerId"Ky[34]=Ky[35][Ky[34]]Ky[34]=Ky[34](Ky[35],Ky[36],Ky[37])Ky[39]=x[Ny]Ky[38]=Ky[39][Ky[40]]Ky[39]="Value"Ky[37]=Ky[38][Ky[39]]Ky[38]=0 Ky[36]=Ky[37]~=Ky[38]I=Ky[36]and 11523190 or 1333027 end else I=Gy and 16309320 or 6923234 end end else if I<11175185 then if I<11171527 then if I<11171370 then I=865780 s=5 j="wait"r=D[j]j=r(s)j="Hop"r=D[j]j=r()else S="game"r=I s=D[S]S="ReplicatedStorage"j=s[S]S="Cake Prince"s="FindFirstChild"s=j[s]s=s(j,S)I=s and 5988365 or 15567276 J=s end else if I<11172169 then b="_G"I=1179899 E=D[b]b="FarmMob"e=E[b]d=not e k=d else n="ipairs"I=D[n]S="GetChildren"j=x[l[1]]S=j[S]s={S(j)}j={I(o(s))}J=j[2]n=j[1]I=4896838 r=j[3]j=n end end else if I<11184866 then if I<11183804 then j,Y=s(r,j)I=j and 6915432 or 9264128 else I=9454749 end else I=Ky[420]I=Ky[417]and 16296752 or 7766072 end end end else if I<11225802 then if I<11214943 then if I<11211491 then if I<11199692 then j="math"n=D[j]j="huge"I=n[j]r=I I=1927907 else Ky[213]="MyLevel"Ky[212]=D[Ky[213]]Ky[213]=1349 I=3160962 Ky[211]=Ky[212]<=Ky[213]Ky[207]=Ky[211]end else if I<11213257 then s="_G"j=D[s]s="HopFarmChest"r=j[s]I=r and 9011547 or 5973992 else k,d=Y(C,k)I=k and 4711945 or 8549224 end end else if I<11219637 then if I<11215780 then n="GetMobAlive"r="MobPiratesRaid"I=D[n]J=D[r]n=I(J)J=n I=J and 599805 or 5389534 else J="pairs"C="workspace"I=D[J]Y=D[C]C="_WorldOrigin"S=Y[C]Y="EnemySpawns"s=S[Y]Y="GetChildren"Y=s[Y]S={Y(s)}s={I(o(S))}r=s[2]I=11421838 J=s[1]j=s[3]end else r="task"Y="v"J=D[r]r="wait"I=J[r]r=.1 J=I(r)S="_G"j="v"J="KillMobAlive"I=D[J]r=D[j]s=D[S]S="FarmMaterial"j=s[S]J=I(r,j)S=D[Y]Y="HumanoidRootPart"s=S[Y]S="Position"j=s[S]Y="Position"S=x[l[1]]s=S[Y]r=j-s j="Magnitude"J=r[j]r=50 I=J<=r I=I and 13767052 or 11846237 end end else if I<11229997 then if I<11227802 then if I<11226744 then I=Ky[360]I=Ky[357]and 8192398 or 4781237 else j="_G"r=D[j]j="SelectWeaponEquip"J=r[j]r="Fruit"I=J==r I=I and 2225816 or 13614454 end else s=nil I=1925326 S=nil end else if I<11240590 then if I<11234061 then H="DungeonTeleported"b=D[H]H="Pad"E=b[H]b="TeleporterBillboard"e=E[b]H="GetTextPad"E="Status"d=e[E]e="Text"k=d[e]e=I d="GetTextPad"D[d]=k b=D[H]H="Teleport cancelled"E=b==H d=E I=E and 8433663 or 9515104 else n="HitboxLimbs"I=J[n]n=1 C=I I="GetChildren"I=j[I]I=I(j)k=I P=#k d=P I=9039242 P=1 e=P P=0 E=e<P P=n-e end else n="_G"I=D[n]J=G[1]r=J n="Water"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="Water"I[n]=r n="SaveSettings"I=D[n]n=I()I=J and 11650493 or 4631882 end end end end end else if I<11398284 then if I<11338917 then if I<11296762 then if I<11270791 then if I<11261177 then if I<11253500 then d=I E="HumanoidRootPart"e="FindFirstChild"e=S[e]e=e(S,E)I=e and 4441323 or 13077697 P=e else I=P and 14998532 or 4687651 end else if I<11263341 then oy=Zy I=ny I=3543959 else J=B(9720652,{l[1],l[2]})n="pcall"I=D[n]n=I(J)I=11559410 end end else if I<11290648 then if I<11275932 then I=C I=Y and 12673698 or 1764293 else s=nil Y="_G"I=D[Y]k="Name"C=S[k]Y="SelectWeapon"I[Y]=C S=nil I=3120218 end else I=12394523 end end else if I<11313673 then if I<11309170 then if I<11297516 then r="_G"J=D[r]r="EspPlayer"n=J[r]I=not n I=I and 5744380 or 12647603 else n="CFrame"P="GetChildren"I=j[n]n="ipairs"s=I I=D[n]C=x[l[3]]P=C[P]k={P(C)}C={I(o(k))}I=12075388 Y=C[3]n=C[1]S=C[2]C=n end else if I<11312290 then Y="_G"n="_G"I=D[n]n="StopTween"J=true I[n]=J I=false J="ipairs"x[l[1]]=I I=6243769 n=D[J]S=D[Y]Y="toposTween"s=S[Y]S={n(s)}j=S[3]J=S[1]r=S[2]else r="_G"J=D[r]r="ChonDao"n=J[r]J="Mansion"I=n==J I=I and 1342043 or 2542933 end end else if I<11327353 then if I<11323772 then F="table"n=D[F]p="Humanoid"F="insert"I=n[F]q=H[p]F={H,g;q}n=I(s,F)I=5021200 else J="task"n=D[J]J="wait"I=n[J]J=.1 n=I(J)I=n and 14951515 or 10630953 end else n={}I=D["9x65oENrdEYfx3"]end end end else if I<11386112 then if I<11379293 then if I<11356500 then if I<11340032 then r="CheckMoon"J=D[r]j="Moon3"r=D[j]I=J==r I=I and 3613104 or 5612543 else J=G[1]n="_G"I=D[n]n="BuyUnlockHakiHop"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="HakiHop"I[n]=r J=nil n="SaveSettings"I=D[n]n=I()I=D["MsfoalSXAk4I"]n={}end else if I<11370839 then r,S=j(J,r)I=r and 14371261 or 10051587 else Y=x[l[4]]C="Map"S=Y[C]Y="Jungle"s=S[Y]S="QuestPlates"j=s[S]s="Door"r=j[s]j="Transparency"n=r[j]r=0 I=n==r I=I and 15220576 or 13466389 end end else if I<11381967 then if I<11380614 then I=958855 else e="Temple of Time"j=k~=e I=j and 13996763 or 7681304 end else E="_G"P=I e=D[E]E="EventPrehistoric"d=e[E]I=d and 15434957 or 6563987 k=d end end else if I<11395003 then if I<11394875 then if I<11389932 then Ky[81]="table"Ky[80]=D[Ky[81]]Ky[81]="insert"Ky[78]=Ky[80][Ky[81]]I=3174717 Ky[80]=Ky[78](Ky[72],Ky[79])else I=w n=Iy I=12071554 end else j="RodFishing"r=D[j]J=not r I=J and 2595990 or 5323300 end else if I<11395683 then if I<11395247 then I=D["VuaXdaze128g"]n={}else s=104.66806030273 S=-1319.7370605469 I=x[l[1]]j="CFrame"r=D[j]j="new"J=r[j]j=1347.8067626953 r={J(j,s,S)}n=I(o(r))I=12007480 end else s="pcall"S=B(15276159,{})j=D[s]s=j(S)I=13458202 end end end end else if I<11454498 then if I<11423098 then if I<11403590 then if I<11402778 then if I<11398947 then n={}I=D["7416YTQvgRfu6"]else Y=x[S]I=4345644 n=Y end else if I<11403538 then n={}I=D["Cq3vXvCi1up5"]else S=C I=k I=16066849 end end else if I<11420829 then if I<11407119 then r="table"n=D[r]r="insert"I=n[r]r=x[l[3]]j="DragonClaw"n=I(r,j)I=9144265 else n="pairs"I=D[n]S="game"s=D[S]S="Players"j=s[S]S="GetPlayers"S=j[S]s={S(j)}j={I(o(s))}J=j[2]n=j[1]r=j[3]I=8331503 j=n end else j,S=J(r,j)I=j and 8008297 or 1013785 end end else if I<11443086 then if I<11431017 then if I<11425428 then I=x[l[1]]n=I()I=D["ySftVaHMTRAy5"]n={}else j="FoundBoss"r=D[j]J=not r I=J and 9111414 or 13597226 end else J="task"n=D[J]J="wait"I=n[J]J=3 n=I(J)I=n and 8746147 or 1135208 end else if I<11452255 then if I<11447934 then J="pairs"I=D[J]Y="GetChildren"s=x[l[2]]Y=s[Y]S={Y(s)}s={I(o(S))}J=s[1]r=s[2]j=s[3]I=4283215 else I=7518230 P="_G"k=D[P]P="FarmRaid"C=k[P]Y=not C s=Y end else Ky[74]="Auto Farm Factory"Ky[76]="Đánh Nhà Máy"Ky[77]="Default"Ky[75]="Description"Ky[81]="_G"Ky[80]=D[Ky[81]]I=16667624 Ky[81]="Settings"Ky[79]=Ky[80][Ky[81]]Ky[80]="Factory"Ky[78]=Ky[79][Ky[80]]Ky[79]="Callback"Ky[73]="Name"Ky[80]=B(10298217,{})Ky[72]={[Ky[73]]=Ky[74],[Ky[75]]=Ky[76],[Ky[77]]=Ky[78];[Ky[79]]=Ky[80]}Ky[71]="AddToggle"Ky[71]=Ky[65][Ky[71]]Ky[71]=Ky[71](Ky[65],Ky[72])Ky[72]="spawn"Ky[73]=W(14401520,{A,Ky[9]})Ky[71]=D[Ky[72]]Ky[72]=Ky[71](Ky[73])end end end else if I<11481949 then if I<11477216 then if I<11467272 then if I<11459468 then b="table"d={}x[l[2]]=d E=D[b]b="insert"I=6127258 e=E[b]b=x[l[2]]H=x[l[3]]E=e(b,H)else J="_G"n=D[J]J="BuyUnlockHaki"I=n[J]I=I and 2589016 or 4462588 end else if I<11474707 then I=j C="_G"j=71 s=I n=r or j r=n Y=D[C]C="HealthSafe"S=Y[C]Y=20 j=S or Y n=J<=j I=n and 3687640 or 5826800 else I=x[l[1]]n="Update"r="❌ Not Spawn"n=I[n]J="Status Mirage Island:"n=n(I,J,r)I=14432819 end end else if I<11481256 then if I<11479994 then J=G[1]n="_G"r=J I=D[n]n="NpcLegendarySword"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="TpNpcLegenSword"s="_G"r=J I[n]=r n="SaveSettings"I=D[n]n=I()n="StopTween"I=D[n]j=D[s]s="NpcLegendarySword"r=j[s]J=nil n=I(r)I=D["pkYV5XReR7Te3"]n={}else z="Position"q="Position"g=b[z]F=x[l[1]]z=F[q]H=g-z g="Magnitude"I=H[g]H=I I=H<C I=I and 11083141 or 12052789 end else z="Value"g=C[z]z=1 H=g>=z I=13861489 E=H end end else if I<11485610 then if I<11485336 then if I<11482928 then I=1269084 else C="v"j=I Y=D[C]C="Parent"S=Y[C]s=not S I=s and 14071452 or 11140890 r=s end else Y="HRPBodyClip"j=D[Y]Y="Destroy"I=6308820 Y=j[Y]Y=Y(j)end else if I<11522821 then if I<11515380 then I=1853029 r="World3"J=D[r]n=J else n={}I=D["xQAkCkXYMwrPj"]end else Ky[36]="Update"Ky[38]=""Ky[36]=Ky[34][Ky[36]]I=1333027 Ky[37]="Private Server: ✅"Ky[36]=Ky[36](Ky[34],Ky[37],Ky[38])end end end end end end end else if I<12083148 then if I<11780166 then if I<11649364 then if I<11584478 then if I<11565291 then if I<11552653 then if I<11543178 then if I<11534254 then s=Y I=C I=Y and 1656547 or 682072 else b="Temple"e=I E=J~=b I=E and 9891601 or 97873 k=E end else if I<11548487 then r="pairs"I=D[r]Y=x[l[1]]C="NPCs"S=Y[C]C="GetChildren"C=S[C]Y={C(S)}S={I(o(Y))}j=S[2]s=S[3]r=S[1]I=1907012 else S="Hop"Y=3 I=D[S]C=u(10290070,{})S=I(Y,C)I=9757354 end end else if I<11557635 then if I<11554297 then I=true n={I}I=D["Azz13wNosbBE0"]else I=x[l[1]]n=I()I=7660669 end else n="wait"I=D[n]J=.1 n=I(J)I=n and 11265877 or 6353367 end end else if I<11574420 then if I<11569901 then if I<11567812 then I=15918891 else r=24.7584076 J="CFrame"P=.0605080314 k=.998164296 j=1371.70752 S=-0.00479344372 d=-0.036003489 C=-0.00262145093 n=D[J]E=-0.997526407 s=-0.999348342 J="new"I=n[J]Y=.0357791297 J=-16269.4121 e=.0603748076 n=I(J,r,j,s,S,Y,C,k,P,d,e,E)J=n S="CFrameMon"s=D[S]S="Position"j=s[S]Y="hrp"S=D[Y]Y="Position"s=S[Y]r=j-s j="Magnitude"n=r[j]r=10000 I=n>r I=I and 4452461 or 6193232 end else if I<11573442 then j=13459534 n=16272371 r="GMNzkgWMgVgF"J=r^j I=n-J n="3NrBjTZvd"J=I I=n/J n={I}I=D["3KT4R7FLFzcaEA"]else w=x[r]I=w and 9480464 or 7025897 Iy=w end end else if I<11581371 then if I<11575010 then j=x[l[1]]s="FindFirstChild"S="Cake Prince"s=j[s]s=s(j,S)I=s and 9880332 or 13221980 r=s else S=j k="OriginalName"C="GetAttribute"C=Y[C]C=C(Y,k)I=C==J I=I and 10151990 or 2613834 end else z="Position"g=e[z]H=g-S g="Magnitude"b=H[g]H=50 I=b<=H I=I and 12292207 or 5579825 end end end else if I<11623985 then if I<11598089 then if I<11587664 then if I<11586852 then I=n and 13195872 or 9826649 else r=nil I=1600402 Y=nil end else if I<11591081 then Ky[57]="MyLevel"Ky[56]=D[Ky[57]]Ky[57]=374 Ky[55]=Ky[56]<=Ky[57]I=16507877 Ky[51]=Ky[55]else k="_G"s=I C=D[k]k="MethodAim"Y=C[k]C="Select Player"S=Y==C I=S and 10380095 or 8087218 j=S end end else if I<11620782 then if I<11608261 then b="_G"e="DungeonTeleported"d=D[e]e="FoundPad"D[e]=d I=650421 E=D[b]b="MiniumDungeon"e=E[b]E="PlayerInPad"j=nil D[E]=e else g=2 n=b<g I=n and 16507376 or 15364273 end else I=4862984 end end else if I<11633663 then if I<11630112 then if I<11626975 then I=12463308 else r,S=j(J,r)I=r and 5770493 or 11446762 end else Ky[441]="MyLevel"Ky[438]=I Ky[440]=D[Ky[441]]Ky[441]=2475 Ky[439]=Ky[440]>=Ky[441]Ky[435]=Ky[439]I=Ky[439]and 7815250 or 5171019 end else if I<11648138 then if I<11634972 then I=x[l[2]]k="CFrame"C=D[k]d=-8759.7724609375 k="new"P=930.66723632813 Y=C[k]k=-11891 C={Y(k,P,d)}d="CFrame"E=-8759.7724609375 S=I(o(C))P=D[d]e=930.66723632813 d="new"k=P[d]d=-11891 P=k(d,e,E)k="Position"C=P[k]d="Position"P=x[l[3]]k=P[d]Y=C-k C="Magnitude"S=Y[C]Y=5 I=S<=Y I=I and 11887565 or 5407729 else r="CheckHasQuest"j="Kilo Admiral"I=D[r]r=I(j)I=r and 3580284 or 14217055 end else Ky[348]=I Ky[351]="MyLevel"Ky[350]=D[Ky[351]]Ky[351]=2075 Ky[349]=Ky[350]>=Ky[351]Ky[345]=Ky[349]I=Ky[349]and 6313664 or 3923563 end end end end else if I<11711647 then if I<11688149 then if I<11656886 then if I<11651672 then if I<11650177 then I=5114273 r=nil j=nil else j="Map"r=x[l[1]]n=r[j]r="WaterBase-Plane"s="Vector3"I=n[r]S=112 Y=1000 j=D[s]s="new"n="Size"r=j[s]s=1000 j=r(s,S,Y)I[n]=j I=8561668 end else if I<11652904 then I=x[l[1]]j=x[l[2]]s="QUANTITY"n="GetItems"r=j[s]n=I[n]n=n(I,r)r=n n="pairs"I=D[n]S={I(r)}n=S[1]j=S[2]s=S[3]S=n I=7788150 else I=x[l[6]]I=I and 9588781 or 12600979 end end else if I<11664151 then if I<11659643 then C="v"j=I Y=D[C]C="Parent"S=Y[C]s=not S r=s I=s and 15543283 or 8000672 else s,Y=r(j,s)I=s and 8200132 or 9278401 end else I=9956824 end end else if I<11704656 then if I<11697160 then if I<11693425 then H="GetAttribute"g="CurrentLocation"b=x[l[9]]H=b[H]I=4406051 H=H(b,g)b="Underwater City"E=H~=b j=E else I=S and 12435699 or 12945060 end else if I<11700178 then I=C I=8599065 s=Y else s="CheckMobDungeon"I=D[s]I=I and 10511944 or 12309806 end end else if I<11709410 then if I<11708499 then n=J I=r I=7769939 else b=I z="StorageKey"g=k[z]H=g==J E=H I=H and 5484300 or 4929482 end else I=x[l[1]]j="CFrame"r=D[j]j="new"S=-35253.5703125 J=r[j]s=49325.8046875 j=-260.65557861328 r={J(j,s,S)}n=I(o(r))I=12007480 end end end else if I<11734626 then if I<11723788 then if I<11716942 then if I<11713507 then I=5581328 Ky[195]="MyLevel"Ky[194]=D[Ky[195]]Ky[195]=1274 Ky[193]=Ky[194]<=Ky[195]Ky[189]=Ky[193]else k="Military Soldier"d="Magma Admiral"P="Military Spy"I=1196674 e="CFrame"C={k;P;d}k="MobMaterialFarm"b=8667.443359375 D[k]=C E=77.778190612793 d=D[e]e="new"P=d[e]e=-5514.08984375 d={P(e,E,b)}P="PosMobMaterial"k={o(d)}D[P]=k end else if I<11723241 then I=e I=d and 4739467 or 8059423 else I=nil n={I}I=D["66cuLHZpJFcqg"]end end else if I<11733026 then if I<11727874 then j=Q()J=Q()x[J]=G[1]s=Q()r=Q()x[r]=G[2]x[j]=G[3]x[s]=G[4]S="task"n=D[S]S="spawn"I=n[S]S=R(973770,{J;r,j;s})r=c(r)J=c(J)j=c(j)n=I(S)n={}I=D["yvQSfEZNZ3ntz"]s=c(s)else S=x[l[1]]s=not S r=s j=I I=s and 3424747 or 14657507 end else s=r s=nil Y="CreateEspPlayer"I=D[Y]Y=I(S)I=7342597 S=nil end end else if I<11752245 then if I<11747796 then if I<11739525 then Ky[93]="Galley Pirate"Ky[96]="Mon"D[Ky[96]]=Ky[93]Ky[96]=1 Ky[99]="NameMon"Ky[97]="LevelQuest"D[Ky[97]]=Ky[96]Ky[97]="FountainQuest"Ky[98]="NameQuest"Ky[101]="CFrame"D[Ky[98]]=Ky[97]Ky[102]=76.373168945313 Ky[98]="Galley Pirate"D[Ky[99]]=Ky[98]Ky[100]=D[Ky[101]]Ky[101]="new"Ky[103]=4087.6826171875 Ky[104]=4104.1274414063 Ky[99]=Ky[100][Ky[101]]I=15652541 Ky[101]=5259.7983398438 Ky[100]=Ky[99](Ky[101],Ky[102],Ky[103])Ky[99]="CFrameQuest"D[Ky[99]]=Ky[100]Ky[102]="CFrame"Ky[101]=D[Ky[102]]Ky[102]="new"Ky[103]=117.25817871094 Ky[99]=Ky[101][Ky[102]]Ky[102]=5592.470703125 Ky[101]=Ky[99](Ky[102],Ky[103],Ky[104])Ky[99]="CFrameMon"D[Ky[99]]=Ky[101]else I=9311245 end else Y="fireclickdetector"I=D[Y]Y=I(S)I=1840619 end else if I<11773902 then if I<11771352 then I="CanCollide"Y=false S[I]=Y I=4053779 else z="string"F="GetText"g=D[z]q="GetText"z="lower"H=g[z]z=D[F]g=H(z)H="GetText"D[H]=g F="string"z=D[F]F="find"H=z[F]F=D[q]z=H(F,S)I=z and 2583605 or 13277708 end else Dy=I oy="pcall"Gy=D[oy]ly=Gy~=e I=ly and 5487322 or 10523796 X=ly end end end end end else if I<11960680 then if I<11874548 then if I<11830634 then if I<11819783 then if I<11807056 then if I<11796672 then S="FoundPad"s=D[S]S="DungeonSettingsChanged"j=s[S]S="Start"s="FireServer"s=j[s]s=s(j,S)s="wait"j=D[s]S=1 I=4421825 s=j(S)else C="Name"I=Y[C]n={I}I=D["7J5qrtnMSHdD9"]end else if I<11818063 then I=k I=n and 12937440 or 12885933 else Ky[91]="Water Fighter"Ky[75]="Description"Ky[89]="Snow Lurker"Ky[81]="_G"Ky[76]="Đánh Tập Kích Hải Tặc"Ky[80]=D[Ky[81]]Ky[82]="Magma Ninja"I=16667624 Ky[88]="Arctic Warrior"Ky[74]="Auto Farm Pirates Raid"Ky[77]="Default"Ky[81]="Settings"Ky[90]="Sea Soldier"Ky[79]=Ky[80][Ky[81]]Ky[73]="Name"Ky[84]="Ship Deckhand"Ky[80]="Piraid"Ky[78]=Ky[79][Ky[80]]Ky[80]=R(16186894,{})Ky[83]="Lava Pirate"Ky[79]="Callback"Ky[81]="Horned Warrior"Ky[71]="AddToggle"Ky[72]={[Ky[73]]=Ky[74];[Ky[75]]=Ky[76];[Ky[77]]=Ky[78];[Ky[79]]=Ky[80]}Ky[71]=Ky[65][Ky[71]]Ky[80]="Lab Subordinate"Ky[74]="Raider"Ky[86]="Ship Steward"Ky[73]="Galley Captain"Ky[79]="Winter Warrior"Ky[77]="Zombie"Ky[76]="Vampire"Ky[71]=Ky[71](Ky[65],Ky[72])Ky[78]="Snow Trooper"Ky[85]="Ship Engineer"Ky[87]="Ship Officer"Ky[72]="Galley Pirate"Ky[75]="Mercenary"Ky[71]={Ky[72],Ky[73],Ky[74],Ky[75];Ky[76];Ky[77];Ky[78];Ky[79];Ky[80];Ky[81],Ky[82];Ky[83];Ky[84],Ky[85],Ky[86];Ky[87];Ky[88];Ky[89];Ky[90],Ky[91]}Ky[74]=K(2128697,{})Ky[73]="spawn"Ky[72]="MobPiratesRaid"D[Ky[72]]=Ky[71]Ky[72]=D[Ky[73]]Ky[73]=Ky[72](Ky[74])end end else if I<11824745 then if I<11821161 then g="FindFirstChild"z="HumanoidRootPart"g=P[g]g=g(P,z)H=I I=g and 14608662 or 536944 b=g else I=2304781 end else r=x[l[2]]j="Remotes"J=r[j]r="CommF_"I=J[r]j="3"r="LegendarySwordDealer"J="InvokeServer"J=I[J]J=J(I,r,j)r=.2 J="wait"I=D[J]J=I(r)I=9305391 end end else if I<11862638 then if I<11848440 then if I<11845525 then J=nil I=D["PspurDoO5LJFi"]n={}else Y="v"S=D[Y]Y="Humanoid"s=S[Y]S="Health"j=s[S]s=0 r=j<=s J=r I=r and 15757384 or 9498758 end else if I<11859545 then S=I C="_G"Y=r[C]I=Y and 4086375 or 744922 s=Y else n="_G"I=D[n]J=G[1]r=J n="ReconnectDungeon"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="ConnectDungeon"r=J I[n]=r J=nil n="SaveSettings"I=D[n]n=I()n={}I=D["FJcI7wM9fYhl"]end end else if I<11872205 then if I<11870235 then j="PlayerDropdown"r=D[j]n={}j="ADD_DROPDOWN_OPTION"I=r[j]r=I(J)I=D["Yqaa2OhdXVs2TW"]J=nil else P=C I=8943847 end else n="GetPlayerAimbot"I=D[n]J="HasPlayerAimbot"n=I()I="HasPlayerAimbot"D[I]=n I=D[J]I=I and 10211702 or 13281962 end end end else if I<11912973 then if I<11897506 then if I<11887440 then if I<11880580 then C="task"Y=D[C]C="wait"d="MobMaterialFarm"I=Y[C]C=.2 Y=I(C)I=x[l[3]]Y=I(S)k="GetMobAlive"C=D[k]P=D[d]k=C(P)I=k and 7817097 or 9086268 Y=k else Ky[87]="MyLevel"Ky[86]=D[Ky[87]]Ky[87]=549 Ky[85]=Ky[86]<=Ky[87]Ky[81]=Ky[85]I=10738321 end else if I<11893865 then Y=x[l[1]]C="Remotes"S=Y[C]Y="CommF_"I=S[Y]C="Bet"Y="HornedMan"S="InvokeServer"S=I[S]S=S(I,Y,C)Y=1 S="wait"I=D[S]S=I(Y)I=5407729 else I=r I=12148045 n=J end end else if I<11910696 then if I<11908231 then I=6892241 M="debug"L=D[M]M="getinfo"V=L[M]a=V else b=50.354400634766 k="LevelQuest"s="Monkey"C="Mon"D[C]=s C=1 H=173.05662536621 D[k]=C P="NameQuest"E="CFrame"d="NameMon"k="JungleQuest"D[P]=k P="Monkey"I=15652541 D[d]=P e=D[E]E="new"d=e[E]E=-1685.2711181641 g=172.7253112793 e=d(E,b,H)H=35.104610443115 b="CFrame"d="CFrameQuest"D[d]=e E=D[b]b="new"d=E[b]b=-1674.5958251953 E=d(b,H,g)d="CFrameMon"D[d]=E end else S="_G"s=D[S]S="AutoYama"I=16092916 j=s[S]r=not j J=r end end else if I<11938622 then if I<11925849 then if I<11917033 then I=1161048 else Ky[228]=I Ky[231]="MyLevel"Ky[230]=D[Ky[231]]Ky[231]=1425 Ky[229]=Ky[230]>=Ky[231]I=Ky[229]and 5801228 or 15192114 Ky[225]=Ky[229]end else Ky[129]="MyLevel"Ky[126]=I Ky[128]=D[Ky[129]]Ky[129]=800 Ky[127]=Ky[128]>=Ky[129]Ky[123]=Ky[127]I=Ky[127]and 2862005 or 6925318 end else if I<11942556 then if I<11941456 then Ky[357]="MyLevel"Ky[356]=D[Ky[357]]Ky[357]=2124 Ky[355]=Ky[356]<=Ky[357]Ky[351]=Ky[355]I=3326839 else J=j I=s I=11706212 end else n="pcall"J=K(15636568,{l[1]})I=D[n]n=I(J)I=1456703 end end end end else if I<12030856 then if I<11988500 then if I<11971965 then if I<11965964 then if I<11964236 then J="fireclickdetector"I=D[J]k="workspace"C=D[k]k="Map"Y=C[k]C="Waterfall"S=Y[C]Y="SealedKatana"s=S[Y]S="Hitbox"j=s[S]s="ClickDetector"r=j[s]J=I(r)I=12526273 else E="Sword"e=S~=E I=788490 P=e end else if I<11967143 then E="_G"C="CFrame"Y=D[C]C="new"k=0 n=Y[C]C=0 e=D[E]E="FarmDistace"I=5394912 d=e[E]P=-d Y=n(C,k,P)n="Pos"D[n]=Y else I=13108866 end end else if I<11980673 then if I<11977850 then I=10635347 else k=I E="Captain Elephant"e="CheckHasQuest"d=D[e]e=d(E)P=not e C=P I=P and 8687127 or 12054042 end else n={}I=D["CwicxuchjYUrv"]end end else if I<12002486 then if I<11998458 then if I<11989254 then S=1 s=r+S n=s I=9533352 else I=8135703 j="nextPageCursor"r=J[j]x[l[1]]=r end else d=E I=b I=5555550 end else if I<12017999 then if I<12009471 then I=10619583 else I=x[l[1]]n=I()n={}I=D["3WQZFehJyKPy0G"]end else b="Modules"E=x[l[8]]e=E[b]E="Net"j=e[E]e="FindFirstChild"e=j[e]E="RF/SubmarineWorkerSpeak"e=e(j,E)I=3596830 j="InvokeServer"j=e[j]E="TravelToSubmergedIsland"j=j(e,E)end end end else if I<12060829 then if I<12052994 then if I<12037491 then if I<12033076 then Ky[189]="MyLevel"I=10997267 Ky[188]=D[Ky[189]]Ky[189]=1249 Ky[187]=Ky[188]<=Ky[189]Ky[183]=Ky[187]else r="_G"J=D[r]r="ChonDao"n=J[r]J="Temple of Time"I=n==J I=I and 4354932 or 12007480 end else if I<12040721 then H="CFrame"E="task"e=D[E]E="wait"j=e[E]E=.3 F=-7323 z=-7323.7451171875 g=2280.9604492188 e=j(E)j=x[l[6]]b=D[H]H="new"E=b[H]H=3031.8251953125 b={E(H,g,z)}e=j(o(b))z=2280 g="Vector3"H=D[g]g="new"b=H[g]g=3031 H=b(g,z,F)z="Position"g=x[l[1]]b=g[z]E=H-b b="Magnitude"e=E[b]E=5 j=e<=E I=j and 12588985 or 9220113 else I=13202956 H=nil end end else if I<12057300 then if I<12055071 then E="_G"e=D[E]I=8687127 E="Auto_Rainbow_Haki"d=e[E]P=not d C=P else e=I H="Type"b=k[H]H="PhysicalMoveset"E=b==H I=E and 6591634 or 602673 d=E end else r,S=j(J,r)I=r and 12447101 or 13007498 end end else if I<12071404 then if I<12070627 then if I<12067957 then J=G[1]n="_G"I=D[n]n="FarmDungeon"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="FarmDungeonHub"r=J I[n]=r s="_G"n="SaveSettings"I=D[n]n=I()n="StopTween"I=D[n]j=D[s]s="FarmDungeon"r=j[s]J=nil n=I(r)I=D["vbCj07HNiRFDlr"]n={}else I=n and 5771723 or 2026087 end else e="NearChest"d=D[e]Y=not d s=Y S=I I=Y and 12578850 or 276335 end else if I<12076507 then if I<12073999 then I=338723 x[r]=n else Y,P=C(S,Y)I=Y and 6443888 or 12169957 end else I=Ky[60]I=Ky[57]and 7922890 or 12617068 end end end end end end else if I<12310010 then if I<12187076 then if I<12149845 then if I<12108695 then if I<12099679 then if I<12090278 then if I<12087932 then j="CFrame"I=x[l[1]]s=1013.0907592773 r=D[j]j="new"J=r[j]S=-334.96499633789 j=5661.5322265625 r={J(j,s,S)}n=I(o(r))I=12007480 else I=s I=j and 12175418 or 13458202 end else if I<12093060 then Ky[81]="Magma Ore"Ky[80]="Angel Wings"Ky[79]="Scrap Metal + Leather"Ky[82]="Fish Tail"Ky[78]={Ky[79],Ky[80];Ky[81],Ky[82]}Ky[76]=Ky[78]I=4270664 else I=Ky[306]I=Ky[303]and 4505147 or 2282551 end end else if I<12107525 then if I<12107008 then d="string"e="Name"P=D[d]d="find"S=j k=P[d]d=Y[e]e="Fruit"P=k(d,e)I=P and 13988554 or 2354091 C=P else k=I d="FindFirstChild"e="Deandre"P=x[l[2]]d=P[d]d=d(P,e)I=d and 1762934 or 14834476 C=d end else J="_G"n=D[J]J="FarmRengoku"I=n[J]I=I and 9504512 or 15139048 end end else if I<12116466 then if I<12113961 then if I<12110603 then E="CurrentSea"e=D[E]E="Dungeons"d=e==E I=d and 8585213 or 2531507 else I=5828552 end else if I<12114728 then I=9256125 else Ky[353]=0 Ky[342]="Mon"Ky[339]="Posessed Mummy"Ky[343]="LevelQuest"Ky[349]=6078.46533 D[Ky[342]]=Ky[339]Ky[356]=1 Ky[342]=2 D[Ky[343]]=Ky[342]Ky[347]="CFrame"Ky[344]="NameQuest"Ky[343]="HauntedQuest2"Ky[345]="NameMon"D[Ky[344]]=Ky[343]Ky[355]=0 Ky[358]=0 Ky[352]=-1 I=7654952 Ky[348]=172.017181 Ky[344]="Posessed Mummy"Ky[350]=0 D[Ky[345]]=Ky[344]Ky[346]=D[Ky[347]]Ky[347]="new"Ky[357]=0 Ky[345]=Ky[346][Ky[347]]Ky[351]=0 Ky[354]=1 Ky[347]=-9516.99316 Ky[346]=Ky[345](Ky[347],Ky[348],Ky[349],Ky[350],Ky[351],Ky[352],Ky[353],Ky[354],Ky[355],Ky[356],Ky[357],Ky[358])Ky[348]="CFrame"Ky[345]="CFrameQuest"Ky[349]=6.2515273094177 D[Ky[345]]=Ky[346]Ky[347]=D[Ky[348]]Ky[348]="new"Ky[345]=Ky[347][Ky[348]]Ky[350]=6205.478515625 Ky[348]=-9582.0224609375 Ky[347]=Ky[345](Ky[348],Ky[349],Ky[350])Ky[345]="CFrameMon"D[Ky[345]]=Ky[347]end end else if I<12148005 then if I<12138211 then Y="Parent"I=9290368 S=x[l[2]]s=S[Y]j=not s J=j else I=x[l[1]]r="Status Moon:"j="4 / 7 ( Full Moon )"J="Update"J=I[J]J=J(I,r,j)I=14424936 end else I=n and 634208 or 159093 end end end else if I<12171113 then if I<12163222 then if I<12150994 then if I<12150504 then I=13043549 else I=8417457 end else if I<12160851 then P=x[l[1]]I=15955085 e="Dough King"d="FindFirstChild"d=P[d]d=d(P,e)C=d else n="CFrame"I=j[n]n="ipairs"s=I I=D[n]P="GetChildren"C=x[l[3]]P=C[P]k={P(C)}C={I(o(k))}I=7848982 S=C[2]Y=C[3]n=C[1]C=n end end else if I<12169393 then if I<12166465 then Ky[69]="Cocoa Island"Ky[61]="Castle On The Sea"I=15632798 Ky[70]="Candy Island"Ky[71]="Tiki Outpost"Ky[60]="Great Tree"Ky[62]="MiniSky"Ky[63]="Hydra Island"Ky[66]="Ice Cream Island"Ky[67]="Peanut Island"Ky[65]="Haunted Castle"Ky[73]="Temple of Time"Ky[68]="Cake Island"Ky[64]="Floating Turtle"Ky[72]="Submerged Island"Ky[58]="Mansion"Ky[59]="Port Town"Ky[57]={Ky[58];Ky[59];Ky[60];Ky[61],Ky[62],Ky[63];Ky[64],Ky[65];Ky[66],Ky[67],Ky[68];Ky[69];Ky[70];Ky[71],Ky[72];Ky[73]}Ky[58]="IslandList"D[Ky[58]]=Ky[57]else Ky[27]="MyLevel"Ky[26]=D[Ky[27]]Ky[27]=190 Ky[25]=Ky[26]>=Ky[27]Ky[21]=Ky[25]Ky[24]=I I=Ky[25]and 15627090 or 11151140 end else J=nil n={}I=D["5ghGF9G7lGEG"]r=nil j=nil s=nil end end else if I<12175410 then if I<12175096 then if I<12172505 then I=C and 11797424 or 15627714 else Ky[76]="Select Mob"Ky[86]="_G"Ky[81]="Options"Ky[75]="Name"Ky[77]="Description"Ky[80]=true Ky[78]=""Ky[85]=D[Ky[86]]Ky[79]="MultiSelect"Ky[86]="Settings"Ky[82]="Default"Ky[84]=Ky[85][Ky[86]]Ky[85]="SMob"Ky[83]=Ky[84][Ky[85]]Ky[73]="AddDropdown"Ky[85]=K(7185510,{})Ky[73]=Ky[65][Ky[73]]Ky[84]="Callback"Ky[74]={[Ky[75]]=Ky[76];[Ky[77]]=Ky[78];[Ky[79]]=Ky[80];[Ky[81]]=Ky[72];[Ky[82]]=Ky[83],[Ky[84]]=Ky[85]}Ky[83]="_G"Ky[77]="Description"Ky[75]="Name"Ky[78]=""Ky[73]=Ky[73](Ky[65],Ky[74])Ky[82]=D[Ky[83]]Ky[76]="Auto Farm Mob"Ky[73]="AddToggle"Ky[83]="Settings"Ky[81]=Ky[82][Ky[83]]Ky[82]="FarmMob"Ky[80]=Ky[81][Ky[82]]Ky[73]=Ky[65][Ky[73]]Ky[79]="Default"Ky[81]="Callback"Ky[82]=h(1642641,{})Ky[74]={[Ky[75]]=Ky[76];[Ky[77]]=Ky[78];[Ky[79]]=Ky[80];[Ky[81]]=Ky[82]}Ky[73]=Ky[73](Ky[65],Ky[74])Ky[74]="spawn"Ky[73]=D[Ky[74]]Ky[75]=K(11183824,{Ky[64],Ky[9],V})Ky[74]=Ky[73](Ky[75])Ky[73]="AddSection"Ky[74]="Farm Boss"Ky[73]=Ky[65][Ky[73]]Ky[73]=Ky[73](Ky[65],Ky[74])Ky[74]="World1"Ky[73]=D[Ky[74]]I=Ky[73]and 12358146 or 1676220 end else H="table"b=D[H]H="insert"E=b[H]H=x[l[2]]g=x[P]b=E(H,g)H=B(10785412,{l[4],P})b="pcall"E=D[b]b=E(H)H="task"b=D[H]H="wait"E=b[H]n={}H=4 I=D["WdaVTpJXCkefCy"]b=E(H)end else if I<12182418 then if I<12180257 then S="MAP"s="workspace"j=D[s]s="GetAttribute"s=j[s]Y="CurrentSea"s=s(j,S)j="CurrentSea"D[j]=s S=D[Y]Y="Sea1"j=S==Y I=j and 8062982 or 1838746 else C="IsA"C=S[C]s=r k="Tool"C=C(S,k)I=C and 6976923 or 7812617 Y=C end else J=x[l[5]]I=J and 2522689 or 15978556 n=J end end end end else if I<12263024 then if I<12224721 then if I<12196185 then if I<12189035 then if I<12188189 then J="_G"n=D[J]J="AimbotSkill"I=n[J]I=I and 2249891 or 15010825 else I=k and 9382432 or 8864658 end else if I<12192183 then I=D["j5wh6GPwRM465R"]r=nil s=nil S=nil J=nil j=nil n={}else s="CheckDestroy"I=D[s]I=I and 1212341 or 11701941 end end else if I<12207947 then if I<12206861 then I=Ky[10]Ky[7]=Ky[9]I=2902668 else k=I d="Cursed"P=J~=d I=P and 6750809 or 2471022 S=P end else y="Pistol Billionaire"v=137.0741 U={y}A="CFrame"y="MobMaterialFarm"Ny=6050.3217 D[y]=U w=D[A]A="new"Iy=w[A]X=6193.3466 A=-681.9965 I=8810732 w=Iy(A,v,Ny)v="CFrame"A=D[v]v="new"Iy=A[v]v=-186.7041 Ny=169.3129 A={Iy(v,Ny,X)}Iy="PosMobMaterial"y={w,o(A)}D[Iy]=y end end else if I<12246545 then if I<12244440 then if I<12241611 then r=I S="Deandre"j=x[l[1]]s="FindFirstChild"s=j[s]s=s(j,S)I=s and 11706212 or 4046897 J=s else I=8682232 end else n="_G"I=D[n]n="EspFruits"J=G[1]r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="EspFruit"r=J I[n]=r n="SaveSettings"I=D[n]n=I()I=D["2mqMaL7mSQqXCl"]J=nil n={}end else if I<12257302 then if I<12254462 then Ky[7]="World2"Ky[6]=D[Ky[7]]I=Ky[6]and 15215171 or 9415303 else J=G[1]r=J n="_G"I=D[n]n="TweenFruits"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="FruitTween"I[n]=r n="SaveSettings"I=D[n]s="_G"n=I()n="StopTween"I=D[n]j=D[s]s="TweenFruits"r=j[s]J=nil n=I(r)n={}I=D["ZtxcvCXa7vFgU"]end else P=R(3691340,{l[1]})k="pcall"n="tonumber"I=D[n]s="tostring"J=x[l[3]]j=D[s]C=D[k]k={C(P)}C=2 Y={o(k)}S=Y[C]s=j(S)j=":(%d*):"r=J(s,j)J={r()}n=I(o(J))r=x[l[4]]J=n n=r I=r and 120769 or 13309409 end end end else if I<12290782 then if I<12279834 then if I<12272489 then if I<12267354 then I=n and 14597862 or 10225911 else I=656003 end else if I<12276161 then I=D["4fnxNZZLVJjy"]n={}else I=C and 1661022 or 8209051 end end else if I<12287394 then if I<12284721 then I=x[l[1]]S=-380.29119873047 j="CFrame"s=5547.1416015625 r=D[j]j="new"J=r[j]j=-7894.6176757813 r={J(j,s,S)}n=I(o(r))I=12007480 else I=1245500 j=x[s]e="Cancel"e=j[e]e=e(j)end else Ky[411]="MyLevel"Ky[410]=D[Ky[411]]I=5976382 Ky[411]=2374 Ky[409]=Ky[410]<=Ky[411]Ky[405]=Ky[409]end end else if I<12299763 then if I<12292767 then if I<12291997 then I=2306852 g=x[l[3]]H=not g E=H else g="Position"H=e[g]b=H-S g="FireServer"H="Unit"I=b[H]b=I H="LeftClickRemote"I=j[H]g=I[g]H={g(I,b,s)}n={o(H)}I=D["7GBSRyTF7D9IF"]end else Ky[291]="MyLevel"Ky[290]=D[Ky[291]]I=16572278 Ky[291]=1799 Ky[289]=Ky[290]<=Ky[291]Ky[285]=Ky[289]end else if I<12307608 then if I<12305460 then I=7238577 else E="Character"d=I e=s[E]I=e and 9841845 or 8228537 k=e end else d="GetFloor"P=D[d]d="EntranceTeleporter"k=P[d]P="Root"C=k[P]P="Position"k="Position"Y=C[k]k=x[l[1]]C=k[P]S=Y-C Y="Magnitude"s=S[Y]S=90 I=s<=S I=I and 16116009 or 8871665 end end end end end else if I<12427668 then if I<12345174 then if I<12326784 then if I<12323531 then if I<12317901 then if I<12315121 then C="ToolTip"Y=S[C]C="Melee"s=r I=Y==C I=I and 13721725 or 9567762 else E="FindFirstChild"e=I b="HumanoidRootPart"E=S[E]E=E(S,b)d=E I=E and 3091780 or 1654709 end else if I<12321481 then Ky[19]=105 Ky[8]="Submerged Island"Ky[15]="Vector3"Ky[10]=D[Ky[15]]I=6008710 Ky[17]=9755 Ky[16]=-1937 Ky[15]="new"Ky[9]=Ky[10][Ky[15]]Ky[15]=10506 Ky[10]=Ky[9](Ky[15],Ky[16],Ky[17])Ky[9]="Temple"Ky[17]="Vector3"Ky[16]=D[Ky[17]]Ky[17]="new"Ky[15]=Ky[16][Ky[17]]Ky[17]=28604 Ky[18]=14896 Ky[16]=Ky[15](Ky[17],Ky[18],Ky[19])Ky[7]={[Ky[8]]=Ky[10],[Ky[9]]=Ky[16]}x[Ky[5]]=Ky[7]else e="HumanoidRootPart"d=S[e]I=8361679 e="OriginalSize"P=d[e]d="FindFirstChild"d=P[d]e="EnemyNotifier"d=d(P,e)C=d end end else if I<12325040 then if I<12324407 then J="_G"n=D[J]J="HopIfAdminJoin"I=n[J]I=I and 11409817 or 283033 else Ky[147]="MyLevel"Ky[146]=D[Ky[147]]Ky[147]=974 Ky[145]=Ky[146]<=Ky[147]I=12895063 Ky[141]=Ky[145]end else I=s r=not j n=r I=1161791 end end else if I<12334504 then if I<12332813 then if I<12330020 then I=D["ReNk6D57wxmej"]J=nil n={}else I=D["sWqh8aku6gd7"]n={}end else if I<12333375 then J=G[1]I=not J I=I and 12857178 or 15084627 else n={}I=D["CqZEO82kabLIY"]end end else if I<12342068 then if I<12336429 then I=15714794 else n=x[l[1]]r="Yama"J=n(r)I=not J I=I and 12645315 or 14994841 end else J="GetMobDungeon"n="GetDestroyMob"I=D[n]n=I()r="CheckFloor"I="CheckDestroy"D[I]=n I=D[J]J=I()I="CheckMobDungeon"D[I]=J I=D[r]s={I()}I="GetFloor"j=s[2]r=s[1]D[I]=r I="BeforeFloor"D[I]=j C="GetFloor"Y=D[C]S=not Y s=S I=S and 10651231 or 1372964 end end end else if I<12392965 then if I<12364040 then if I<12347986 then if I<12345558 then e="table"d=D[e]e="find"E="Name"S=j P=d[e]e=Y[E]d=P(J,e)k=not d I=k and 11066370 or 1080979 C=k else n="_G"I=D[n]J=G[1]n="AntiBan"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J J=nil n="HopAfter"I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["YcIUbfawDAW8"]end else if I<12358161 then Ky[85]="Thunder God"Ky[75]="Chef"Ky[82]="Magma Admiral"Ky[74]="The Gorilla King"I=16760217 Ky[81]="Swan"Ky[87]="Saber Expert"Ky[80]="Chief Warden"Ky[76]="Yeti"Ky[84]="Wysper"Ky[86]="Cyborg"Ky[88]="The Saw"Ky[78]="Vice Admiral"Ky[83]="Fishman Lord"Ky[77]="Mob Leader"Ky[79]="Warden"Ky[73]={Ky[74],Ky[75],Ky[76],Ky[77],Ky[78],Ky[79],Ky[80],Ky[81];Ky[82];Ky[83],Ky[84],Ky[85];Ky[86],Ky[87];Ky[88]}Ky[74]="tableBoss"D[Ky[74]]=Ky[73]else Y=I d="game"P=D[d]d="Players"k=P[d]P="LocalPlayer"C=k[P]I=C and 14844498 or 2394972 S=C end end else if I<12385013 then if I<12378678 then J=.2 n="wait"I=D[n]n=I(J)I=n and 2185151 or 6011407 else r=.1 j="Remotes"J="wait"I=D[J]J=I(r)r=x[l[3]]J=r[j]r="CommF_"I=J[r]r="EliteHunter"J="InvokeServer"J=I[J]J=J(I,r)I=3398468 end else I=1856275 end end else if I<12408504 then if I<12398198 then if I<12397414 then C="Humanoid"s="task"j=D[s]s="wait"I=j[s]s=.2 Y="_G"j=I(s)j="KillMobAlive"I=D[j]S=D[Y]Y="Auto_Saber"s=S[Y]j=I(r,s)Y=r[C]C="Health"S=Y[C]Y=0 s=S<=Y j=s I=s and 9698164 or 12557372 else I=4948821 end else r="✅ Spawn"I=x[l[2]]J="Status Boss:"n="Update"n=I[n]n=n(I,J,r)I=15830979 end else if I<12415217 then if I<12411905 then Ky[294]=I Ky[297]="MyLevel"Ky[296]=D[Ky[297]]Ky[297]=1800 Ky[295]=Ky[296]>=Ky[297]Ky[291]=Ky[295]I=Ky[295]and 4383078 or 8155471 else I=C and 1989022 or 3887908 end else C=k I=P I=4700181 end end end end else if I<12480376 then if I<12457271 then if I<12445806 then if I<12435488 then if I<12434608 then E="CFrame"C=D[E]E="new"z="_G"n=C[E]I=12305438 E=0 g=D[z]z="FarmDistace"H=g[z]b=-H H=0 C=n(E,b,H)n="Pos"D[n]=C else I=D["eERAXG8YH9en"]n={}end else if I<12436358 then I=true n={I}I=D["ffvrJKrS8h62"]else Y="_G"S=D[Y]Y="AuraIsland"s=S[Y]I=s and 6259706 or 6309537 j=s end end else if I<12450046 then if I<12446470 then I=x[l[1]]s=73.0161056519 S=-3210.6306152344 j="CFrame"r=D[j]j="new"J=r[j]j=-2448.5300292969 r={J(j,s,S)}n=I(o(r))I=12007480 else s=r I=nil Y=I C="Melee"I=S==C I=I and 3714591 or 15893656 end else n={}I=D["hQlX8QdQd99GxG"]end end else if I<12464389 then if I<12463204 then if I<12459502 then C="_G"Y=D[C]I=8676243 C="TapKichHaiTac"S=Y[C]s=not S r=s else I=9195647 C="Defense"Y=C end else I=nil n={I}I=D["I2kId2Chv7hi6l"]end else if I<12477365 then if I<12467146 then I=C I=s and 11908479 or 8905788 else J=x[l[3]]r="Remotes"n=J[r]J="CommF_"I=n[J]J="ProQuestProgress"r="UsedTorch"n="InvokeServer"n=I[n]n=n(I,J)J=n n=J[r]r=false I=n==r I=I and 11379288 or 15642524 end else J=h(15049278,{l[1],l[2];l[3]})n="pcall"I=D[n]n=I(J)I=161961 end end end else if I<12523072 then if I<12497589 then if I<12483406 then if I<12481956 then n={}I=D["exQgaU2FgwZCc"]else j=I s=not J r=s I=s and 6801667 or 1317244 end else if I<12484707 then j=nil I=3070762 else q="Ship Engineer"p="Ship Steward"a="Ship Officer"F="Ship Deckhand"z="Cursed Captain"g={z;F;q;p;a}p="CFrame"z="MobMaterialFarm"I=8810732 i=33035.324 D[z]=g q=D[p]p="new"V=33109.781 F=q[p]a=125.7637 p=1208.5102 q=F(p,a,i)a="CFrame"p=D[a]a="new"i=125.092 F=p[a]a=620.8538 p={F(a,i,V)}F="PosMobMaterial"z={q;o(p)}D[F]=z end end else if I<12513501 then if I<12509187 then uy=I Ky[1]="pcall"Ry=D[Ky[1]]my=Ry~=e sy=my I=my and 2313901 or 1596579 else I=10736426 end else r="_G"J=D[r]r="SelectWeaponEquip"n=J[r]J="Melee"I=n==J I=I and 7588784 or 11127132 end end else if I<12530149 then if I<12526189 then if I<12525921 then C="Character"Y=s[C]C="HumanoidRootPart"S=Y[C]Y="Position"j=S[Y]I=14256524 J=j else Ky[297]="Forest Pirate"Ky[300]="Mon"I=7654952 D[Ky[300]]=Ky[297]Ky[302]="NameQuest"Ky[308]=.707134247 Ky[306]=331.488495 Ky[305]="CFrame"Ky[312]=1 Ky[316]=.707134247 Ky[313]=-0 Ky[301]="LevelQuest"Ky[310]=-0.707079291 Ky[300]=1 Ky[311]=0 Ky[307]=-7625.40137 Ky[303]="NameMon"Ky[309]=-0 Ky[315]=0 D[Ky[301]]=Ky[300]Ky[301]="DeepForestIsland"D[Ky[302]]=Ky[301]Ky[302]="Forest Pirate"D[Ky[303]]=Ky[302]Ky[304]=D[Ky[305]]Ky[305]="new"Ky[303]=Ky[304][Ky[305]]Ky[305]=-13234.04 Ky[314]=.707079291 Ky[304]=Ky[303](Ky[305],Ky[306],Ky[307],Ky[308],Ky[309],Ky[310],Ky[311],Ky[312],Ky[313],Ky[314],Ky[315],Ky[316])Ky[303]="CFrameQuest"Ky[306]="CFrame"D[Ky[303]]=Ky[304]Ky[308]=-7769.5805664063 Ky[305]=D[Ky[306]]Ky[307]=332.37814331055 Ky[306]="new"Ky[303]=Ky[305][Ky[306]]Ky[306]=-13274.478515625 Ky[305]=Ky[303](Ky[306],Ky[307],Ky[308])Ky[303]="CFrameMon"D[Ky[303]]=Ky[305]end else s="Yama"r=x[l[1]]j=r(s)I=j and 16092916 or 11912383 J=j end else if I<12534571 then if I<12531608 then Ky[249]="MyLevel"I=16551955 Ky[248]=D[Ky[249]]Ky[249]=1574 Ky[247]=Ky[248]<=Ky[249]Ky[243]=Ky[247]else j="CFrame"J="Hidden Key"n="EquipWeapon"I=D[n]n=I(J)S=-6964.4814453125 s=296.77059936523 I=x[l[2]]r=D[j]j="new"J=r[j]j=6572.9643554688 r={J(j,s,S)}n=I(o(r))I=10319724 end else b=P I=k[b]H=I p="math"q=D[p]g="FindFirstChild"g=H[g]p="random"F=q[p]p=#C q=F(p)z=C[q]g=g(H,z)I=g and 10375064 or 10318882 n=g end end end end end end end end end else if I<14746589 then if I<13608022 then if I<12996021 then if I<12732861 then if I<12646190 then if I<12605737 then if I<12577511 then if I<12556928 then if I<12542913 then if I<12541625 then Ky[131]="typeof"Ky[133]="getexecutorname"Ky[130]=D[Ky[131]]Ky[132]=D[Ky[133]]Ky[131]=Ky[130](Ky[132])Ky[130]="function"Ky[128]=Ky[131]==Ky[130]I=Ky[128]and 5871531 or 10034259 else z="Character"g=d[z]z="HumanoidRootPart"H=g[z]g="Position"b=H[g]z="Position"g=x[l[2]]H=g[z]E=b-H b="Magnitude"e=E[b]E=50 I=e<=E I=I and 4828192 or 9305143 end else if I<12550794 then s="_G"j=D[s]s="SelectMaterial"r=j[s]j=""J=r~=j n=J I=12826659 else n={j}I=D["lN2o1NwNTQ2vdN"]end end else if I<12575071 then if I<12559478 then S=I k="Parent"C=r[k]Y=not C I=Y and 8362354 or 3121591 s=Y else j="CFrame"I=x[l[1]]r=D[j]j="new"J=r[j]s=149.11068725586 j=-1014.4241943359 S=-14555.962890625 r={J(j,s,S)}n=I(o(r))I=12007480 end else I=D["v5KXbsy8FFbeFv"]n={}end end else if I<12598206 then if I<12590825 then if I<12582183 then r=s I=S I=4177616 else b="Remotes"E=x[l[8]]e=E[b]H="Workspace"E="CommF_"b="Teleport"j=e[E]E="RaceV4Progress"e="InvokeServer"e=j[e]e=e(j,E,b)b="game"E=D[b]b="GetService"b=E[b]b=b(E,H)E="Map"e=b[E]b="Temple of Time"E="FindFirstChild"E=e[E]E=E(e,b)j=not E I=j and 4380245 or 11149333 end else if I<12597410 then Ky[121]="getupvalue"I=Ky[118]Ky[120]=D[Ky[121]]Ky[118]=Ky[120]Ky[119]=I I=Ky[120]and 11118530 or 4192600 else r=G[2]j=G[3]s=G[4]n="getgenv"j=nil J=G[1]s=nil r=nil I=D[n]n=I()S=f(3042006,{})I="Fuck U"J=nil n[I]=S n={}I=D["7EvurTUcrtV5vP"]end end else if I<12604558 then if I<12602622 then j=x[l[8]]I={}r=1 J=I s=j j=1 S=j j=0 I=3148816 Y=S<j j=r-S else I=D["FZ5zt1LJj1ilEX"]n={}end else Ky[459]=-0 Ky[451]="LevelQuest"Ky[447]="Serpent Hunter"Ky[450]="Mon"Ky[467]=.469467044 D[Ky[450]]=Ky[447]Ky[465]=0 Ky[456]=104.596405 Ky[450]=1 D[Ky[451]]=Ky[450]Ky[460]=-0.308980465 Ky[452]="NameQuest"Ky[451]="TikiQuest3"Ky[458]=.951068401 Ky[464]=.308980465 D[Ky[452]]=Ky[451]Ky[453]="NameMon"Ky[466]=.951068401 Ky[452]="Serpent Hunter"Ky[455]="CFrame"D[Ky[453]]=Ky[452]Ky[463]=-0 Ky[454]=D[Ky[455]]Ky[462]=1 Ky[455]="new"Ky[453]=Ky[454][Ky[455]]Ky[461]=0 Ky[455]=-16665.1914 Ky[457]=1579.69434 Ky[454]=Ky[453](Ky[455],Ky[456],Ky[457],Ky[458],Ky[459],Ky[460],Ky[461],Ky[462],Ky[463],Ky[464],Ky[465],Ky[466])Ky[459]=.469467044 Ky[464]=0 Ky[461]=.882950008 Ky[458]=1488.78467 Ky[465]=-0.882950008 Ky[453]="CFrameQuest"Ky[463]=1 Ky[460]=0 I=7654952 D[Ky[453]]=Ky[454]Ky[456]="CFrame"Ky[455]=D[Ky[456]]Ky[456]="new"Ky[457]=106.09285 Ky[466]=0 Ky[453]=Ky[455][Ky[456]]Ky[456]=-16521.0625 Ky[462]=0 Ky[455]=Ky[453](Ky[456],Ky[457],Ky[458],Ky[459],Ky[460],Ky[461],Ky[462],Ky[463],Ky[464],Ky[465],Ky[466],Ky[467])Ky[453]="CFrameMon"D[Ky[453]]=Ky[455]end end end else if I<12628912 then if I<12613596 then if I<12606789 then if I<12606677 then I=10873105 else I=H I=E and 14704410 or 8599345 end else if I<12607662 then Y="CheckItemPlayer"I=5358207 C="God's Chalice"S=D[Y]Y=S(C)j=Y else Ky[10]=c(Ky[10])Ky[6]=c(Ky[6])Ry=c(Ry)I=13630461 Ky[7]=c(Ky[7])Ky[5]=nil Ky[9]=c(Ky[9])Ky[8]=c(Ky[8])end end else if I<12618930 then if I<12617326 then Ky[66]=I Ky[69]="MyLevel"Ky[68]=D[Ky[69]]Ky[69]=400 Ky[67]=Ky[68]>=Ky[69]I=Ky[67]and 887981 or 9380718 Ky[63]=Ky[67]else Ky[393]="MyLevel"Ky[392]=D[Ky[393]]Ky[393]=2299 Ky[391]=Ky[392]<=Ky[393]Ky[387]=Ky[391]I=2509441 end else S=nil Y=nil I=11421838 s=nil end end else if I<12637386 then if I<12633025 then if I<12632180 then S="_G"s=D[S]S="MethodAim"j=s[S]s="Near Player"n=j==s I=n and 481236 or 11591868 else r="task"J=D[r]j="workspace"r="wait"I=J[r]r=.1 J=I(r)r=D[j]j="Map"J=r[j]r="Waterfall"I=J[r]J="FindFirstChild"J=I[J]r="SealedKatana"J=J(I,r)I=J and 11961696 or 2773977 end else I=14512958 end else if I<12644773 then if I<12640934 then j="http_request"n="game"I=D[n]J="HttpService"n="GetService"n=I[n]n=n(I,J)I="JSONEncode"J=x[l[1]]I=n[I]I=I(n,J)r=D[j]J=I I=r and 16571961 or 3202154 n=r else k=nil I=12885933 end else r="game"j="ReplicatedStorage"J=D[r]r="GetService"r=J[r]r=r(J,j)J="Remotes"n=r[J]J="CommF_"I=n[J]n="InvokeServer"J="EliteHunter"r="Progress"n=I[n]n=n(I,J,r)I="ProgressElite"r="ProgressElite"D[I]=n J=D[r]r=30 I=J>=r I=I and 5615030 or 51228 end end end end else if I<12681930 then if I<12668983 then if I<12659234 then if I<12648089 then if I<12647780 then n="pairs"I=D[n]S="GetPlayers"j=x[l[1]]S=j[S]s={S(j)}j={I(o(s))}n=j[1]I=7342597 J=j[2]r=j[3]j=n else I=Ky[456]I=Ky[453]and 9659730 or 14688375 end else if I<12658425 then J="CheckHasQuest"r="Hydra Leader"I=D[J]J=I(r)I=J and 61495 or 11637947 else r="_G"J=D[r]r="ChonDao"n=J[r]J="Mob Island"I=n==J I=I and 7411551 or 8429021 end end else if I<12664990 then if I<12663697 then J=G[1]n=x[l[1]]I=J~=n n={I}I=D["if0adbxE1czEQ"]else I=nil n=x[l[1]]J=I r=""I=n==r I=I and 12680425 or 1583922 end else r="_G"J=D[r]r="ChonDao"n=J[r]J="Pirate Village"I=n==J I=I and 3299838 or 71178 end end else if I<12678198 then if I<12673226 then if I<12671864 then n="wait"I=D[n]J=.1 n=I(J)I=n and 2448152 or 900416 else g="Humanoid"H=Y[g]g="Health"b=H[g]H=0 E=b>H d=E I=10768533 end else if I<12677444 then e="Position"d="HumanoidRootPart"P=S[d]d="Position"k=P[d]d=x[l[2]]P=d[e]C=k-P k="Magnitude"Y=C[k]C="DistMobDestroy"d="DistanceMobDestroy"D[C]=Y P="DistMobDestroy"k=D[P]P=D[d]C=k<P I=C and 330898 or 8712240 else S=nil I=6239001 Y=nil end end else if I<12680507 then if I<12679574 then J=G[1]n="pairs"Y="GetChildren"I=D[n]s=x[l[1]]Y=s[Y]S={Y(s)}s={I(o(S))}j=s[3]r=s[2]n=s[1]s=n I=6744151 else n="game"r="HttpService"S="https://games.roblox.com/v1/games/"I=D[n]n="GetService"n=I[n]j="game"n=n(I,r)P="game"r=D[j]I="JSONDecode"k=D[P]P="PlaceId"I=n[I]C=k[P]k="/servers/Public?sortOrder=Asc&limit=100"Y=C..k s=S..Y S="HttpGet"S=r[S]j={S(r,s)}I=I(n,o(j))J=I I=7462480 end else n="_G"I=D[n]n="StopElite"J=G[1]r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="StopElite"r=J I[n]=r n="SaveSettings"J=nil I=D[n]n=I()I=D["nU0QWVJTZq3WxD"]n={}end end end else if I<12717544 then if I<12686914 then if I<12684157 then if I<12683773 then Ky[85]="Vampire Fang"Ky[84]="Mystic Droplet"Ky[80]="Scrap Metal + Leather"Ky[83]="Radioactive Material"Ky[82]="Ectoplasm"Ky[81]="Magma Ore"Ky[79]={Ky[80],Ky[81],Ky[82],Ky[83],Ky[84];Ky[85]}Ky[76]=Ky[79]I=4270664 else S="SkyMoon"I="SkyMoon"D[I]=r s=D[S]j=s I=s and 10951006 or 15260917 end else if I<12684295 then s=nil S=nil I=14741510 else s="_G"j=D[s]s="Settings"r=j[s]j="AutoStats"J=r[j]n=J I=J and 6159634 or 15206892 end end else if I<12692527 then if I<12690230 then I=n and 4109286 or 8450297 else I=x[l[1]]r="readfile"J=D[r]j=x[l[2]]r={J(j)}J="JSONDecode"J=I[J]n={J(I,o(r))}I=D["Gdkrds0D2UhaY"]n={o(n)}end else I=9244831 end end else if I<12724666 then if I<12724052 then if I<12721948 then J=G[1]n="_G"I=D[n]n="HopFarmSword"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="HopSword"r=J J=nil I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["OcLhCkK1Hzpg4"]else P="task"k=D[P]P="wait"C=k[P]P=.2 k=C(P)e="Handle"C=x[l[1]]d=Y[e]e="CFrame"P=d[e]k=C(P)k=I e="Parent"d=Y[e]P=not d C=P I=P and 1243415 or 14797305 end else s,S=r(j,s)I=s and 15643737 or 10607017 end else if I<12729789 then if I<12726438 then Y=nil S=nil I=11182077 else j="CFrame"I=x[l[1]]r=D[j]s=59.501365661621 S=4105.4458007813 j="new"J=r[j]j=5127.1284179688 r={J(j,s,S)}n=I(o(r))I=12007480 end else I=622428 end end end end end else if I<12865533 then if I<12822906 then if I<12772960 then if I<12749475 then if I<12738345 then if I<12736078 then d="string"P=D[d]e="Name"S=j d="find"k=P[d]d=Y[e]e="Fruit"P=k(d,e)C=P I=P and 718061 or 7107220 else Ky[270]=I Ky[273]="MyLevel"Ky[272]=D[Ky[273]]Ky[273]=1650 Ky[271]=Ky[272]>=Ky[273]Ky[267]=Ky[271]I=Ky[271]and 5336388 or 432498 end else if I<12748028 then I=D["Odl43HHzxH7Ik"]n={}else j="CheckItemPlayer"s="Special Microchip"r=D[j]I=12849321 j=r(s)J=not j n=J end end else if I<12758560 then if I<12758141 then I=11629138 S=nil s=nil else J=G[1]I=J and 564546 or 10037425 n=J end else S="FishReplicated"s=x[l[4]]j=s[S]S=1 s="FishingRequest"J=j[s]I=15999565 s="Catching"j="InvokeServer"j=J[j]j=j(J,s,S)s="task"S="FishReplicated"j=D[s]s="wait"J=j[s]s=.6 j=J(s)s=x[l[4]]j=s[S]S=1 s="FishingRequest"J=j[s]j="InvokeServer"j=J[j]s="Catch"j=j(J,s,S)end end else if I<12786699 then if I<12775012 then if I<12774574 then r="task"n=D[r]r="wait"I=n[r]s="_G"r=.1 n=I(r)n="KillMobAlive"S="Humanoid"I=D[n]j=D[s]s="TapKichHaiTac"r=j[s]n=I(J,r)s=J[S]S="Health"j=s[S]s=0 r=j<=s I=r and 13636376 or 14909107 n=r else n="CheckEspPlayer"I=D[n]n=I()I=16396430 end else if I<12784289 then J="World3"I=D[J]I=I and 16242839 or 9725165 else n="pcall"J=u(14559609,{l[1],l[2],l[3]})I=D[n]n=I(J)I=6652879 end end else if I<12820989 then if I<12804692 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Factory"I=n==J I=I and 4309462 or 3997307 else F="Position"z=Y[F]I=9359352 p=s[e]a=2 q=p[a]p="Position"F=q[p]g=z-F z="Magnitude"H=g[z]E=H end else I=9377353 end end end else if I<12845865 then if I<12831896 then if I<12830781 then if I<12829420 then I=n and 1315613 or 16525478 else Y="InvokeServer"I=x[l[3]]k="GetAttribute"C="StoreFruit"P="OriginalName"k=S[k]Y=I[Y]k=k(S,P)Y=Y(I,C,k,S)C=1 Y="wait"I=D[Y]Y=I(C)I=10143064 end else if I<12831252 then k="tick"C=D[k]k=C()C=4 n=k%C k=1 C=n n=C<k I=n and 1039585 or 427454 else E=x[l[2]]b=1 e=E[b]E=x[l[3]]d=e~=E I=d and 11456298 or 6127258 end end else if I<12840350 then if I<12835831 then e="CheckFactory"k=I d=D[e]e=d()P=not e C=P I=P and 15183615 or 4018151 else d="CurrentSea"P=D[d]d="Sea3"k=P==d I=k and 14122961 or 12109975 end else Ky[327]="MyLevel"Ky[324]=I Ky[326]=D[Ky[327]]Ky[327]=1975 Ky[325]=Ky[326]>=Ky[327]Ky[321]=Ky[325]I=Ky[325]and 10250061 or 6262710 end end else if I<12854121 then if I<12849545 then if I<12847585 then P="Value"I=C[P]n={I}I=D["31yJPXdXSjycJv"]else I=n and 2663201 or 13604715 end else j=nil S=nil J=nil n={}s=nil I=D["9uzyUCCETNvM8C"]Y=nil C=nil r=nil end else if I<12863761 then if I<12859335 then n="_G"I=D[n]n="StopTween"r=true I[n]=r n="wait"I=D[n]s="CFrame"r=.2 n=I(r)I=x[l[1]]j=x[l[2]]r=j[s]n=I(r)r=.2 n="wait"I=D[n]n=I(r)n="_G"r=false I=D[n]n="StopTween"I[n]=r I=15084627 else I=1986070 end else I=D["GvbKeImsCk505"]n={}end end end end else if I<12926185 then if I<12895803 then if I<12886633 then if I<12885303 then if I<12878681 then I=15164173 else n={}I=D["tVFHZ1P2y4Spmt"]end else if I<12885973 then I=6317038 Y=nil C=nil else n="pairs"S="workspace"Y="GetChildren"I=false J=I I=D[n]s=D[S]Y=s[Y]S={Y(s)}s={I(o(S))}r=s[2]j=s[3]n=s[1]s=n I=10041722 end end else if I<12892959 then if I<12887697 then F="DungeonTeleported"j=nil E=D[F]F="FoundPad"q="playernow"D[F]=E I=650421 F=D[q]q="PlayerInPad"D[q]=F else r="CheckTextNotifi"J=D[r]j="loading map..."I=1201847 r=J(j)n=r end else I=Ky[144]I=Ky[141]and 10263297 or 9461589 end end else if I<12918211 then if I<12909320 then if I<12903460 then C=P I=d I=11403539 else I=x[l[1]]j="CFrame"s=733.46051025391 r=D[j]j="new"S=-2667.0180664063 J=r[j]j=-4869.1025390625 r={J(j,s,S)}n=I(o(r))I=12007480 end else I=2498803 J=nil end else if I<12925989 then if I<12925084 then k="OriginalName"S=s C="GetAttribute"C=Y[C]C=C(Y,k)I=C==J I=I and 16643755 or 14957069 else I=Ky[342]I=Ky[339]and 12114795 or 11649114 end else I=D["zvw8rqE0YKXUp"]n={Y}end end end else if I<12973270 then if I<12945476 then if I<12940539 then if I<12936963 then z="StorageKey"g=k[z]b=I H=g==J E=H I=H and 15462626 or 3250116 else E="Character"e=C[E]E="HumanoidRootPart"d=e[E]E="Position"e="Position"P=d[e]e=x[l[1]]d=e[E]k=P-d P="Magnitude"n=k[P]k=n n=k<=r I=n and 5656954 or 12644505 end else if I<12944291 then S=nil Y="Hop"I=D[Y]Y=I()I=16348678 s=nil else I=false n={I}I=D["r7U6utd2Kci53"]end end else if I<12961717 then if I<12949015 then P=k I="FindFirstChild"E="Humanoid"I=d[I]e="HumanoidRootPart"I=I(d,e)e=I I="FindFirstChild"I=d[I]b=e I=I(d,E)E=I I=e and 7048432 or 3704102 else Ky[99]="MyLevel"Ky[98]=D[Ky[99]]Ky[96]=I Ky[99]=625 Ky[97]=Ky[98]>=Ky[99]Ky[93]=Ky[97]I=Ky[97]and 6637763 or 4923453 end else I=e I=j and 8495307 or 7243132 end end else if I<12985839 then if I<12980101 then if I<12973792 then J=G[1]n="_G"I=D[n]r=J n="TweenSpeed"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="SpeedTween"I[n]=r n="SaveSettings"I=D[n]J=nil n=I()n={}I=D["8GI5TR8Z3DxxTj"]else n="wait"I=D[n]J=1 n=I(J)I=n and 15335658 or 1443692 end else J="_G"I=D[J]J="HopElite"r=false I[J]=r I=874859 end else if I<12989862 then if I<12988773 then Ky[168]=I Ky[171]="MyLevel"Ky[170]=D[Ky[171]]Ky[171]=1100 Ky[169]=Ky[170]>=Ky[171]Ky[165]=Ky[169]I=Ky[169]and 4673370 or 1769487 else I=d and 1812983 or 86241 end else J="_G"n=D[J]J="Boss"I=n[J]I=I and 13892813 or 2557161 end end end end end end else if I<13281793 then if I<13206144 then if I<13081163 then if I<13043641 then if I<13027329 then if I<13006130 then if I<12997954 then I=D["HkUx9jMl3EJYT"]n={}else I=14809873 end else if I<13011039 then I=2934922 else Ny=c(Ny)y=nil Gy=nil oy=c(oy)v=c(v)H=nil ny=c(ny)j=c(j)P=c(P)Y=c(Y)p=nil b=nil a=nil ty=nil i=nil jy=nil E=nil my=c(my)r=c(r)Dy=nil V=nil k=nil uy=nil g=nil d=nil ly=nil M=nil C=c(C)sy=nil Jy=c(Jy)Zy=nil L=nil s=nil e=nil X=nil U=nil ry=c(ry)A=nil j=I S=nil cy=nil S="isfile"xy=nil s=D[S]r=s I=s and 4783909 or 14330909 end end else if I<13041238 then if I<13028591 then I=U I=V and 8236441 or 9720620 else I=n and 10513328 or 3157462 end else n="wait"J=1 I=D[n]n=I(J)I=n and 8818407 or 7173650 end end else if I<13050229 then if I<13046077 then if I<13044159 then I=7821891 else I=Ky[450]I=Ky[447]and 12604746 or 4417316 end else if I<13049537 then Ky[79]="Name"Ky[82]="table"Ky[81]=""Ky[78]=Ky[77][Ky[79]]Ky[79]="gsub"Ky[79]=Ky[78][Ky[79]]Ky[80]="%s*%b[]"Ky[79]=Ky[79](Ky[78],Ky[80],Ky[81])Ky[81]=D[Ky[82]]Ky[82]="find"Ky[80]=Ky[81][Ky[82]]Ky[81]=Ky[80](Ky[72],Ky[79])Ky[73]=Ky[76]Ky[78]=not Ky[81]I=Ky[78]and 11387141 or 3174717 else E="HasNearMob"e=D[E]E="Humanoid"d=e[E]e="Health"P=d[e]d=0 S=P<=d j=S I=6553452 end end else if I<13073979 then if I<13065939 then r,S=j(J,r)I=r and 8097759 or 5316309 else ty=I xy="setmetatable"ny=D[xy]xy=x[C]Zy=ny~=xy I=Zy and 3543959 or 10695506 oy=Zy end else C=P I=d I=2932245 end end end else if I<13116124 then if I<13108278 then if I<13103180 then if I<13090721 then J=R(212466,{l[1]})n="pcall"I=D[n]n=I(J)I=10705046 else I=g E=H I=6707969 end else if I<13107932 then k=nil P=c(P)I=1538815 C=nil j=nil else n="GetIslandRaid"I=D[n]r={I()}n=r[1]J=r[2]r=n I=r and 2921081 or 5986607 end end else if I<13109111 then if I<13108923 then I=true I=I and 7495737 or 1074652 else I=P and 12847448 or 2087309 end else Ky[181]=-4851.8383789063 Ky[175]="LevelQuest"Ky[174]="Mon"Ky[171]="Horned Warrior"Ky[177]="NameMon"D[Ky[174]]=Ky[171]Ky[174]=2 D[Ky[175]]=Ky[174]Ky[175]="IceSideQuest"Ky[176]="NameQuest"D[Ky[176]]=Ky[175]Ky[176]="Horned Warrior"D[Ky[177]]=Ky[176]I=6121480 Ky[182]=-5750.7221679688 Ky[179]="CFrame"Ky[180]=82.128692626953 Ky[178]=D[Ky[179]]Ky[179]="new"Ky[177]=Ky[178][Ky[179]]Ky[179]=-6229.7006835938 Ky[178]=Ky[177](Ky[179],Ky[180],Ky[181])Ky[177]="CFrameQuest"Ky[180]="CFrame"D[Ky[177]]=Ky[178]Ky[179]=D[Ky[180]]Ky[180]="new"Ky[177]=Ky[179][Ky[180]]Ky[180]=-6401.6787109375 Ky[181]=29.495052337646 Ky[179]=Ky[177](Ky[180],Ky[181],Ky[182])Ky[177]="CFrameMon"D[Ky[177]]=Ky[179]end end else if I<13192480 then if I<13148943 then if I<13145235 then J=u(5779517,{})n="pcall"I=D[n]n=I(J)I=4074352 else J=G[1]r=J n="_G"I=D[n]n="MethodFishing"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="MethodFish"I[n]=r J=nil n="SaveSettings"I=D[n]n=I()n={}I=D["lW2DS1FDHxLT"]end else I=4844213 end else if I<13203866 then if I<13202721 then I=x[l[2]]n="Attack"n=I[n]n=n(I)I=9826649 else b=nil I=2543565 E=nil end else I=k s=C I=13584449 end end end end else if I<13239919 then if I<13224056 then if I<13214739 then if I<13210909 then if I<13209176 then I=14475204 S=x[l[1]]s=not S n=s else Ky[339]="MyLevel"Ky[336]=I Ky[338]=D[Ky[339]]Ky[339]=2025 Ky[337]=Ky[338]>=Ky[339]I=Ky[337]and 5495225 or 4088300 Ky[333]=Ky[337]end else if I<13212356 then J="task"n=D[J]J="wait"I=n[J]J=2 n=I(J)I=n and 6925110 or 16217400 else p=50.354400634766 b="Mon"d="Gorilla"D[b]=d b=2 q="CFrame"H="LevelQuest"D[H]=b g="NameQuest"z="NameMon"H="JungleQuest"D[g]=H g="Gorilla"i=-598.86212158203 a=173.05662536621 D[z]=g F=D[q]q="new"z=F[q]q=-1685.2711181641 F=z(q,p,a)z="CFrameQuest"D[z]=F p="CFrame"q=D[p]a=16.588897705078 p="new"I=15652541 z=q[p]p=-1270.7570800781 q=z(p,a,i)z="CFrameMon"D[z]=q end end else if I<13221208 then if I<13219326 then b="HumanoidRootPart"e=I E="FindFirstChild"E=Y[E]E=E(Y,b)d=E I=E and 12672069 or 10768533 else n="GetMobAlive"I=D[n]j="_G"r=D[j]j="SelectMob"J=r[j]n=I(J)I="v"D[I]=n J="v"I=D[J]I=I and 10773335 or 11218558 end else s=I C="game"Y=D[C]C="ReplicatedStorage"S=Y[C]C="Cake Prince"Y="FindFirstChild"Y=S[Y]Y=Y(S,C)I=Y and 9678896 or 5157956 j=Y end end else if I<13226722 then if I<13225924 then if I<13224556 then P="v"S=I k=D[P]P="Parent"C=k[P]Y=not C s=Y I=Y and 4572446 or 1246351 else s=Y I=C I=1656547 end else if I<13226411 then I=15465525 d="titQ"P=D[d]d="Text"k=P[d]P="find"P=k[P]P=P(k,J)Y=P else J=h(9513756,{l[1];l[2]})n="pcall"I=D[n]n=I(J)I=14903521 end end else if I<13238872 then if I<13233768 then e="UseNormalClick"I=D["VSM4Tg3L84xHY"]e=J[e]d={e(J,j,r,C)}n={o(d)}else r="task"J=D[r]r="wait"s="ReplicatedStorage"I=J[r]j="game"r=2 J=I(r)r=D[j]j="GetService"j=r[j]j=j(r,s)r="Remotes"J=j[r]r="CommF_"j="CakeQuest1"s=1 I=J[r]J="InvokeServer"r="StartQuest"J=I[J]J=J(I,r,j,s)J="wait"I=D[J]r=.5 J=I(r)I=12865825 end else J=x[l[3]]r="Remotes"n=J[r]J="CommE"I=n[J]J="Ken"n="FireServer"n=I[n]r=true n=n(I,J,r)I=10366057 end end end else if I<13269581 then if I<13250222 then if I<13244161 then if I<13241487 then I=D["SB2fKCWSEKzfbh"]n={}else I=13614454 end else if I<13247489 then I=D["yfWLmihgIGhe0"]n={}else r=nil J=nil I=D["8JUm2YpsqWOaQ"]n={}end end else if I<13264834 then if I<13252699 then I=9854041 else s=65.022590637207 j="CFrame"J="Brute"n="Pirate"I={n;J}n="MobMaterialFarm"D[n]=I I=7266434 r=D[j]j="new"S=4023.408203125 J=r[j]j=-1144.501953125 r=J(j,s,S)Y=4322.3276367188 s="CFrame"j=D[s]s="new"J=j[s]s=-1160.0716552734 S=61.389827728271 j={J(s,S,Y)}J="PosMobMaterial"n={r;o(j)}D[J]=n end else j="_G"r=D[j]I=16292997 j="FarmMob"J=r[j]n=J end end else if I<13276422 then if I<13276171 then if I<13273491 then I=D["CeeMDIKLwbeZC"]n={}else Y=x[l[2]]C="LocalPlayer"S=Y[C]Y="Character"s=S[Y]j=not s J=j I=7526238 end else I=x[l[1]]n=I()n={}I=D["JKgdRlHCHiLV"]end else if I<13280113 then if I<13276940 then I=j and 3026867 or 5760514 C=n n=j else I=15649043 end else J=G[1]n="_G"I=D[n]r=J n="EspPlayer"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="EspPlayers"I[n]=r J=nil n="SaveSettings"I=D[n]n=I()I=D["7RHjphEhFdAp0r"]n={}end end end end end else if I<13457835 then if I<13376009 then if I<13331968 then if I<13307442 then if I<13297886 then if I<13282955 then I=11522602 else E="Fishman Lord"I=2555784 H="Fishman Commando"p=1192.0850830078 q=1322.4691162109 b="Fishman Warrior"e={E,b;H}z=114.28427124023 F=1512.0379638672 E="MobMaterialFarm"g="CFrame"D[E]=e H=D[g]g="new"b=H[g]g=60766.7109375 H=b(g,z,F)z="CFrame"F=52.801666259766 g=D[z]z="new"b=g[z]z=62045.5703125 g=b(z,F,q)F="CFrame"z=D[F]F="new"q=65.228713989258 b=z[F]F=61350.671875 z={b(F,q,p)}b="PosMobMaterial"E={H,g;o(z)}D[b]=E end else if I<13305472 then J=G[1]n="_G"s="_G"I=D[n]n="TpPlayer"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="Tpp"I[n]=r n="SaveSettings"I=D[n]J=nil n=I()n="StopTween"I=D[n]j=D[s]s="TpPlayer"r=j[s]n=I(r)I=D["eIZHvFoFBMwq"]n={}else Ky[332]="NameQuest"Ky[343]=-0 Ky[346]=0 I=7654952 Ky[336]=141.215088 Ky[327]="Living Zombie"Ky[330]="Mon"D[Ky[330]]=Ky[327]Ky[331]="LevelQuest"Ky[345]=0 Ky[344]=-1 Ky[341]=0 Ky[330]=2 Ky[342]=1 D[Ky[331]]=Ky[330]Ky[339]=0 Ky[333]="NameMon"Ky[340]=1 Ky[331]="HauntedQuest1"Ky[337]=5566.09277 D[Ky[332]]=Ky[331]Ky[335]="CFrame"Ky[332]="Living Zombie"D[Ky[333]]=Ky[332]Ky[334]=D[Ky[335]]Ky[338]=0 Ky[335]="new"Ky[333]=Ky[334][Ky[335]]Ky[335]=-9479.2168 Ky[334]=Ky[333](Ky[335],Ky[336],Ky[337],Ky[338],Ky[339],Ky[340],Ky[341],Ky[342],Ky[343],Ky[344],Ky[345],Ky[346])Ky[333]="CFrameQuest"Ky[337]=138.6266784668 Ky[336]="CFrame"Ky[338]=5838.0888671875 D[Ky[333]]=Ky[334]Ky[335]=D[Ky[336]]Ky[336]="new"Ky[333]=Ky[335][Ky[336]]Ky[336]=-10144.131835938 Ky[335]=Ky[333](Ky[336],Ky[337],Ky[338])Ky[333]="CFrameMon"D[Ky[333]]=Ky[335]end end else if I<13325553 then if I<13311688 then x[l[4]]=n I=11655761 J=nil else r="_G"J=D[r]r="ChonDao"n=J[r]J="Marine"I=n==J I=I and 15234539 or 2573600 end else J=x[l[1]]I=J and 731428 or 6916453 n=J end end else if I<13355994 then if I<13342188 then if I<13340805 then n="Hop"I=D[n]n=I()I=4892511 else J="pairs"Y="GetChildren"I=D[J]s=x[l[2]]Y=s[Y]S={Y(s)}s={I(o(S))}r=s[2]J=s[1]j=s[3]I=14462915 end else if I<13348682 then n="_G"I=D[n]n="SelectChip"J=G[1]r=J I[n]=r n={}I=D["deAlq1yOK2imR"]J=nil else I=e I=j and 13610592 or 15797437 end end else if I<13375784 then if I<13367077 then S=C I=k I=6388584 else j,S=J(r,j)I=j and 8778079 or 11394995 end else b="CheckMobDungeon"E=D[b]k=I b="Humanoid"e=E[b]E="Health"d=e[E]e=0 P=d<=e C=P I=P and 2371620 or 4008110 end end end else if I<13428002 then if I<13421834 then if I<13404592 then if I<13381931 then C="ToolTip"s=j Y=S[C]C="Blox Fruit"I=Y==C I=I and 16394640 or 7657440 else I=x[l[1]]s="QUANTITY"j=x[l[2]]r=j[s]n="GetItems"n=I[n]n=n(I,r)r=n n="pairs"I=D[n]S={I(r)}n=S[1]j=S[2]s=S[3]S=n I=9263542 end else if I<13419040 then I=10680017 else Ky[321]="MyLevel"Ky[320]=D[Ky[321]]Ky[321]=1974 I=5495720 Ky[319]=Ky[320]<=Ky[321]Ky[315]=Ky[319]end end else if I<13425973 then if I<13424420 then k="LeftClickRemote"C="FindFirstChild"I=1097383 C=S[C]C=C(S,k)Y=C else n="_G"J=G[1]r=J I=D[n]n="FarmRaid"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="AttackRaid"r=J I[n]=r n="SaveSettings"I=D[n]n=I()n="StopTween"I=D[n]J=nil s="_G"j=D[s]s="FarmRaid"r=j[s]n=I(r)I=D["3jyfma1hEjM5U0"]n={}end else J="_G"n=D[J]J="AutoBuyChip"I=n[J]I=I and 151333 or 9585424 end end else if I<13451792 then if I<13449214 then if I<13447595 then r="Status Moon:"I=x[l[1]]J="Update"j="7 / 7"J=I[J]J=J(I,r,j)I=14424936 else I=13614454 end else z="StorageKey"b=I g=k[z]H=g==J E=H I=H and 8676059 or 11999512 end else if I<13457496 then if I<13456878 then H=z I=F I=963678 else n="warn"s="Send Webhook Error: "I=D[n]n=I(s,r)I=2559106 end else I=true n={}x[l[1]]=I I=D["RxvUY1kPFE8B"]end end end end else if I<13534545 then if I<13502849 then if I<13473602 then if I<13458576 then if I<13458001 then s,Y=r(j,s)I=s and 12925034 or 7098940 else S="task"Y="game"s=D[S]S="wait"j=s[S]S=.2 s=j(S)s=I S=D[Y]Y="IsLoaded"Y=S[Y]Y=Y(S)I=Y and 12361656 or 12090241 j=Y end else if I<13466386 then I=D["1mJHOwdwr3EloI"]n={}J=nil else j="Torch"r="CheckItemPlayer"I=D[r]r=I(j)I=r and 5233832 or 2299450 end end else if I<13488363 then if I<13487021 then I=s and 828154 or 6525455 else I=j I=r and 14219171 or 13564739 end else I=2253769 end end else if I<13529295 then if I<13527803 then if I<13525794 then I=7238577 r=nil else J=1 n="wait"I=D[n]n=I(J)I=n and 6895921 or 4889166 end else n={}I=D["PK3btWQvpmTS"]end else if I<13534139 then if I<13531425 then n="_G"J=G[1]I=D[n]n="Auto_Rainbow_Haki"s="_G"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="Rain"r=J I[n]=r J=nil n="SaveSettings"I=D[n]n=I()n="StopTween"I=D[n]j=D[s]s="Auto_Rainbow_Haki"r=j[s]n=I(r)I=D["EklRf1h54y8z"]n={}else r="ipairs"I=D[r]S=x[l[2]]C="GetChildren"C=S[C]Y={C(S)}S={I(o(Y))}r=S[1]I=11659652 j=S[2]s=S[3]end else S=nil s=nil I=8445942 end end end else if I<13579827 then if I<13565492 then if I<13559124 then if I<13547710 then E=n I=E<=S I=I and 8877089 or 14989165 else I=S I=j and 12524902 or 14256524 end else if I<13563286 then Ky[76],Ky[77]=Ky[74](Ky[75],Ky[76])I=Ky[76]and 13048002 or 12174209 else j="ipairs"C="GetChest"r=D[j]Y=D[C]C={r(Y)}j=C[1]s=C[2]S=C[3]I=1600402 end end else if I<13573325 then if I<13565927 then b=I F="CurrentLocation"z="GetAttribute"g=x[l[9]]z=g[z]z=z(g,F)g="Submerged Island"H=z==g E=H I=H and 6838777 or 1699284 else Dy=nil ty=nil I=15633092 end else I=P I=12412971 C=k end end else if I<13600539 then if I<13598694 then if I<13588257 then I=Y I=s and 8505779 or 6198385 else n={}I=D["DwIlhmiTEVst"]end else S="_G"s=D[S]S="MethodFishing"j=s[S]s="No Animation (Your Pos)"J=j==s I=J and 4522679 or 12509942 end else if I<13605664 then if I<13604033 then Ky[1]=I Ky[2]=x[j]Ry=Ky[2]I=Ky[2]and 15701983 or 4557747 else I=9585424 end else s="MyLevel"j=D[s]I=8850578 s=9 r=j<=s n=r end end end end end end end else if I<14130816 then if I<13861421 then if I<13707719 then if I<13649918 then if I<13631849 then if I<13627908 then if I<13613097 then if I<13609850 then d="World2"P=D[d]I=P and 6120225 or 1196674 else I=3056794 end else if I<13621268 then I=D["FwveN9sZhhnTH2"]n={}else J=G[1]n="_G"r=J I=D[n]n="DistanceAimbot"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="DistanceAim"I[n]=r J=nil n="SaveSettings"I=D[n]n=I()n={}I=D["ru8BmEtdvmw5R"]end end else if I<13630153 then if I<13629259 then n="_G"I=D[n]J=G[1]r=J n="FarmMaterial"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="AutoMaterial"I[n]=r n="SaveSettings"I=D[n]n=I()n="StopTween"I=D[n]s="_G"j=D[s]s="FarmMateterial"r=j[s]J=nil n=I(r)n={}I=D["CL3gMTEtqrzBOb"]else r="_G"J=D[r]r="ChonDao"n=J[r]J="Castle On The Sea"I=n==J I=I and 14206343 or 6315313 end else Ky[5]=not Ky[4]Ky[1]=Ky[1]+Ky[3]Ry=Ky[1]<=Ky[2]Ry=Ky[5]and Ry Ky[5]=Ky[1]>=Ky[2]Ky[5]=Ky[4]and Ky[5]Ry=Ky[5]or Ry Ky[5]=2629789 I=Ry and Ky[5]Ry=13602651 I=I or Ry end end else if I<13639360 then if I<13635723 then if I<13634379 then n="pcall"I=D[n]J=K(6783225,{})n=I(J)n={}I=D["YsyNjCqNsWKxMQ"]else I=e I=10970809 k=d end else if I<13637752 then I=n and 16557321 or 12773509 else S=j k="table"P="Name"C=D[k]S=nil k="insert"I=C[k]k=Y[P]C=I(J,k)I=16727331 Y=nil end end else if I<13648955 then if I<13642017 then J="_G"n=D[J]J="TeleFruits"I=n[J]I=I and 2365996 or 3932455 else E=H I=g I=6838777 end else Ky[111]="MyLevel"Ky[110]=D[Ky[111]]I=14301426 Ky[111]=724 Ky[109]=Ky[110]<=Ky[111]Ky[105]=Ky[109]end end end else if I<13674153 then if I<13664888 then if I<13660608 then if I<13656890 then k=I d="Melee"P=S~=d C=P I=P and 9790103 or 1678707 else n="wait"I=D[n]J=.1 n=I(J)I=n and 6632531 or 9718682 end else if I<13661510 then ry=x[r]jy=ry()I=8173116 else J=B(2283001,{l[1]})n="pcall"I=D[n]n=I(J)I=15266080 end end else if I<13673157 then if I<13670077 then s="math"Y="FloorPresent"j=D[s]s="max"r=j[s]S=D[Y]Y=1 s=S-Y S=1 j=r(s,S)Y="tostring"s="GetDungeon"r="GetBeforeFloor"D[r]=j r=D[s]d="GetBeforeFloor"S=D[Y]k=D[d]Y={S(k)}S="MaxFloor"s="FindFirstChild"s=r[s]s=s(r,o(Y))Y="BeforeFloorDungeon"r="BeforeFloorDungeon"D[r]=s r=D[S]S=D[Y]I=D["TMXlq3txYfkBr"]n={r,S}else Y="_G"j=I S=D[Y]Y="HopFarmChest"s=S[Y]I=s and 3248429 or 13487715 r=s end else p=h(10765039,{l[2]})F=B(8354881,{l[2]})d="__call"Y="__gc"ny=u(9830918,{l[2]})q="__debug"a="__tostring"Ny=h(12017036,{l[2]})s="__metatable"Dy=K(14743838,{l[2]})P="k"ty=W(2072283,{l[2]})oy="__pow"n="__index"k="__mode"Zy="__eq"L=B(13276316,{l[2]})A=B(6566377,{l[2]})y="__add"U=R(9177383,{l[2]})z="__ipairs"Jy=R(2169555,{l[2]})M="__unm"S=false H="__pairs"X="__div"e=h(2004767,{l[2]})Gy=B(14833252,{l[2]})Iy=R(11424071,{l[2]})ry=K(156033,{l[2]})C=u(14868028,{l[2]})b=B(16438982,{l[2]})xy="__lt"V="__concat"j=O(2356305,{l[1],l[2]})E="__len"i=R(2471399,{l[2]})r="__newindex"Qy="__le"w="__sub"ly="__mod"J=G[1]g=K(1525765,{l[2]})v="__mul"I={[n]=J,[r]=j,[s]=S,[Y]=C;[k]=P,[d]=e;[E]=b,[H]=g;[z]=F,[q]=p,[a]=i;[V]=L;[M]=U;[y]=Iy;[w]=A,[v]=Ny;[X]=Dy,[ly]=Gy;[oy]=ty,[Zy]=ny,[xy]=Jy,[Qy]=ry}r=I j={}I=x[l[3]]n={I(j,r)}n={o(n)}I=D["qGk7eYwcinlN"]end end else if I<13698418 then if I<13687692 then if I<13686123 then Y="CFrame"I=x[l[4]]S=r[Y]k="CFrame"C=D[k]k="new"P=60 d=0 Y=C[k]k=0 C=Y(k,P,d)s=S*C j=I(s)I=6233542 else r=x[l[2]]I=10062538 s="n"j=D[s]J=r==j n=J end else k=1 r=r+k I=3479428 end else if I<13706863 then if I<13702558 then J=G[1]s=x[l[1]]j=not s I=j and 988844 or 14101658 n=j r=G[2]else n={J}I=D["hGkHTdcAlgAI"]end else I=C I=Y and 15557048 or 8263554 end end end end else if I<13797852 then if I<13733993 then if I<13716615 then if I<13708844 then if I<13708334 then n="pcall"k=W(15445734,{l[5]})I=D[n]n=I(k)I=8170415 else I=D["F9ZzhaxyTotz6r"]n={}end else if I<13715487 then Ky[118]=Ky[120]I=Ky[121]I=11118530 else P=Y d=I I=Y and 8943847 or 11872203 end end else if I<13731675 then if I<13722586 then Y="_G"I=D[Y]k="Name"C=S[k]Y="SelectWeapon"I[Y]=C S=nil s=nil I=13243087 else Y="FoundBoss"n=true I=10389767 D[Y]=n end else ly="MyLevel"Dy=D[ly]ly=74 X=Dy<=ly I=9176229 w=X end end else if I<13778169 then if I<13762229 then if I<13738368 then n={s;r,j}I=D["ZLVZ5wdfIAhgOv"]else n=J I=r I=3464697 end else if I<13774749 then r={}s="v"I=x[l[2]]j=D[s]J=I(r,j)I=11846237 else s,C=S(j,s)I=s and 2449293 or 6838691 end end else if I<13789254 then if I<13778691 then p="_G"q=D[p]H=2 b="AddPoint"p="Settings"F=q[p]g=3 q="PointStats"z=F[q]E=1 e={[E]=b;[H]=Y,[g]=z}g="Remotes"H=x[l[2]]b=H[g]g="unpack"H="CommF_"E=b[H]b="InvokeServer"H=D[g]g={H(e)}H="task"I=7444630 b=E[b]e=nil b=b(E,o(g))b=D[H]H="wait"E=b[H]H=.1 b=E(H)else F="CurrentLocation"b=I z="GetAttribute"g=x[l[9]]z=g[z]z=z(g,F)g="Cursed Ship"H=z==g I=H and 14823861 or 5912472 E=H end else J="_G"n=D[J]J="TweenFruits"I=n[J]I=I and 12886158 or 2498803 end end end else if I<13838675 then if I<13816415 then if I<13805738 then if I<13804392 then I=8748764 else I=x[l[1]]j="CFrame"r=D[j]S=1819.7841796875 j="new"s=11.6796875 J=r[j]j=61163.8515625 r={J(j,s,S)}n=I(o(r))I=12007480 end else if I<13811449 then Y=n C=not s n=C I=C and 5243866 or 13653160 else S="Instance"Y="Esp Player Blue X"n=D[S]S="new"I=n[S]S="BillboardGui"n=I(S)k="UDim2"S=Q()d=0 x[S]=n E=0 n="Name"I=x[S]I[n]=Y n="Parent"I=x[S]Y=x[r]I[n]=Y P=220 I=x[S]e=80 Y=x[j]n="Adornee"I[n]=Y n="Size"I=x[S]C=D[k]k="new"Y=C[k]k=0 C=Y(k,P,d,e)I[n]=C n="StudsOffset"I=x[S]k="Vector3"P=3 C=D[k]k="new"d=0 Y=C[k]k=0 C=Y(k,P,d)P="UDim2"I[n]=C I=x[S]n="AlwaysOnTop"Y=true I[n]=Y Y="Instance"n=D[Y]Y="new"d=0 I=n[Y]Y="TextLabel"n=I(Y)Y=Q()x[Y]=n n="Parent"I=x[Y]C=x[S]I[n]=C I=x[Y]n="Size"k=D[P]P="new"e=1 C=k[P]P=1 k=C(P,d,e,E)e=255 I[n]=k I=x[Y]C=1 n="BackgroundTransparency"I[n]=C I=x[Y]n="TextColor3"P="Color3"k=D[P]d=255 P="fromRGB"C=k[P]P=255 k=C(P,d,e)C=.2 I[n]=k n="TextStrokeTransparency"I=x[Y]I[n]=C n="Font"d="Enum"I=x[Y]P=D[d]d="Font"k=P[d]P="GothamBold"C=k[P]I[n]=C C=true n="TextScaled"I=x[Y]I[n]=C I=nil C=Q()k="RenderStepped"x[C]=I n=x[l[2]]I=n[k]n="Connect"n=I[n]k=W(4101638,{r;S;C;l[3];j;s,Y,J})Y=c(Y)j=c(j)J=c(J)s=c(s)n=n(I,k)r=c(r)x[C]=n C=c(C)S=c(S)n={}I=D["aBt6qjt0dJwF"]end end else if I<13835030 then if I<13828243 then d="ItemId"k=x[l[3]]Y=s P="getDataFromId"I=k[P]P=C[d]k=I(P)I="unwrap"I=k[I]I=I(k)k=I P=k I=k and 10641326 or 3710777 else r=3 J="wait"I=D[J]J=I(r)J="Hop"I=D[J]J=I()I=9330215 end else I=x[l[1]]J="ReturningToHubShortly"n="FindFirstChild"n=I[n]n=n(I,J)I=n and 3140304 or 4758772 end end else if I<13852230 then if I<13846034 then if I<13842763 then j="CFrame"S=609.2800292969 I=x[l[1]]r=D[j]s=306.1306152344 j="new"J=r[j]j=-281.9370727539 r={J(j,s,S)}J=.2 n=I(o(r))n="wait"I=D[n]n=I(J)j="CFrame"I=x[l[1]]S=255.82550048828 s=77.220390319824 r=D[j]j="new"J=r[j]j=-380.4792785645 r={J(j,s,S)}n=I(o(r))I=12007480 else I=5081658 end else I=J and 3499287 or 14523763 end else if I<13859319 then if I<13856088 then J="task"n=D[J]J="wait"I=n[J]J=2 n=I(J)I=n and 3972680 or 3430854 else s=r P="string"k=D[P]P="find"d="Name"C=k[P]P=S[d]d="Fruit"k=C(P,d)I=k and 16486426 or 4545080 Y=k end else Ky[32]=Ky[35]Ky[40]="Name"Ky[39]="table"Ky[32]=nil Ky[38]=D[Ky[39]]Ky[39]="insert"Ky[37]=Ky[38][Ky[39]]Ky[39]=Ky[36][Ky[40]]Ky[36]=nil Ky[38]=Ky[37](Ky[30],Ky[39])I=5175456 end end end end end else if I<13993852 then if I<13930206 then if I<13888138 then if I<13880653 then if I<13868978 then if I<13863652 then d=E I=b I=16126599 else I=13660240 end else if I<13878136 then I=ry I=xy and 4863621 or 14846934 else E=I g="Type"H=P[g]g="PhysicalMoveset"b=H==g I=b and 2838804 or 14107894 e=b end end else if I<13887334 then if I<13885378 then j=I C="v"Y=D[C]C="Parent"S=Y[C]s=not S I=s and 8402712 or 14131824 r=s else I=Ky[36]I=Ky[33]and 9875135 or 2748476 end else Ky[12]="Mon"Ky[9]="Sky Bandit"Ky[17]="CFrame"Ky[20]=-1079.3662109375 Ky[14]="NameQuest"Ky[13]="LevelQuest"Ky[15]="NameMon"D[Ky[12]]=Ky[9]Ky[12]=1 D[Ky[13]]=Ky[12]Ky[13]="SkyQuest"D[Ky[14]]=Ky[13]Ky[14]="Sky Bandit"D[Ky[15]]=Ky[14]Ky[16]=D[Ky[17]]Ky[17]="new"Ky[19]=-741.99621582031 Ky[15]=Ky[16][Ky[17]]Ky[17]=-4749.3466796875 Ky[18]=967.68072509766 Ky[16]=Ky[15](Ky[17],Ky[18],Ky[19])Ky[18]="CFrame"Ky[15]="CFrameQuest"D[Ky[15]]=Ky[16]Ky[17]=D[Ky[18]]Ky[18]="new"Ky[15]=Ky[17][Ky[18]]Ky[19]=378.30239868164 Ky[18]=-5117.9814453125 I=15652541 Ky[17]=Ky[15](Ky[18],Ky[19],Ky[20])Ky[15]="CFrameMon"D[Ky[15]]=Ky[17]end end else if I<13904727 then if I<13893637 then if I<13893075 then n="pcall"J=W(8650760,{l[1];l[2];l[3]})I=D[n]n=I(J)I=2557161 else I=H I=15070782 e=b end else if I<13896817 then I=C and 12926053 or 12677881 else P=e I=E I=9566715 end end else if I<13922220 then if I<13918166 then n={}I=D["CV6pX2vi3QCR"]else b="Transparency"E=s[b]I=14046213 b=0 e=E==b P=e end else e=d-r E="Magnitude"P=C I=e[E]e=I I=e<j I=I and 8807541 or 10823205 end end end else if I<13985925 then if I<13965347 then if I<13938418 then if I<13937411 then X=ly I=Gy I=3941786 else r="_G"J=D[r]r="ChonDao"n=J[r]J="Sky Island 1"I=n==J I=I and 12904053 or 8417458 end else if I<13950085 then n="_G"I=D[n]n="AutoElitehunter"J=G[1]r=J I[n]=r r="_G"n=D[r]s="_G"r="Settings"I=n[r]n="Elite"r=J I[n]=r J=nil n="SaveSettings"I=D[n]n=I()n="StopTween"I=D[n]j=D[s]s="AutoElitehunter"r=j[s]n=I(r)n={}I=D["zHtRIVrzTNeV"]else r="CheckMoon"j="Moon1"J=D[r]r=D[j]I=J==r I=I and 15823036 or 9382867 end end else if I<13976573 then if I<13972052 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Prison"I=n==J I=I and 2542679 or 14708763 else n={}I=D["xABqi1FiqF37"]end else I=D["YYEdTMSCBN8W"]n={}end end else if I<13990334 then if I<13990000 then if I<13988098 then d="_G"S=I k=D[d]d="MethodAim"C=k[d]k="Select Player"Y=C==k s=Y I=Y and 6870033 or 8703413 else I=2354091 P="Handle"k="FindFirstChild"k=Y[k]k=k(Y,P)C=k end else E="task"e=D[E]E="wait"j=e[E]E=1.1 H="_G"e=j(E)e=I b=D[H]H="StopTween"E=b[H]I=E and 12970327 or 1505059 j=E end else if I<13993476 then if I<13991611 then I=s and 649527 or 4844213 else n="wait"I=D[n]J=.2 n=I(J)I=n and 1687937 or 33397 end else Ky[153]="MyLevel"I=6765488 Ky[152]=D[Ky[153]]Ky[153]=999 Ky[151]=Ky[152]<=Ky[153]Ky[147]=Ky[151]end end end end else if I<14073962 then if I<14047286 then if I<14038775 then if I<14032278 then if I<13998401 then j=x[l[7]]e=j(d)I=7969119 else j=S I=Y I=4946181 end else if I<14032979 then n=x[l[4]]I=not n I=I and 2553006 or 6544438 else C="_G"P="Notification Sike Hub"Y=D[C]k="Title"C="SeenFruits"I=Y[C]H="Name"g=5 Y=true I[S]=Y E="Fruits Spawn: "d="Content"Y="Notify"I=x[l[1]]b=S[H]Y=I[Y]e=E..b b="rbxassetid://112260905957264"E="Image"H="Duration"C={[k]=P;[d]=e;[E]=b,[H]=g}Y=Y(I,C)I=4892620 end end else if I<14046630 then if I<14043955 then J=G[1]r=J n="_G"I=D[n]n="Cake"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J J=nil n="StartCakeNek"I[n]=r n="SaveSettings"I=D[n]n=I()n="StopTween"s="_G"I=D[n]j=D[s]s="Cake"r=j[s]n=I(r)n={}I=D["IBNkipjVvya9"]else I=d n=P I=4189615 end else I=13597226 end end else if I<14071364 then if I<14067947 then if I<14058595 then r=x[l[1]]j="Remotes"J=r[j]j="1"r="CommF_"n=J[r]r="InfoLeviathan"J="InvokeServer"J=n[J]J=J(n,r,j)n=-1 I=J==n I=I and 10012216 or 6130726 else Ky[25]="wait"Ky[26]=.2 Ky[24]=D[Ky[25]]Ky[25]=Ky[24](Ky[26])Ky[25]="game"Ky[24]=D[Ky[25]]Ky[25]="IsLoaded"Ky[25]=Ky[24][Ky[25]]Ky[25]=Ky[25](Ky[24])I=Ky[25]and 5748211 or 14059307 end else n=x[l[1]]I=not n I=I and 13916807 or 3181650 end else if I<14072311 then if I<14071703 then J=r I=j I=6887639 else J="_G"n=D[J]J="UnbreakableSkill"I=n[J]I=I and 15117210 or 1350791 end else k=d I=e I=15434957 end end end else if I<14104621 then if I<14092128 then if I<14084419 then if I<14080438 then J=G[1]r=J n="_G"I=D[n]n="Random_Auto"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="RanFruit"I[n]=r n="SaveSettings"I=D[n]J=nil n=I()n={}I=D["svFFb84DFmdh"]else I=true n={I}I=D["ATEKvUAmIS8drl"]end else if I<14089046 then C="game"I=x[l[1]]Y=D[C]C="Players"S=Y[C]C="SelectPlayer"Y=D[C]s=S[Y]S="Character"j=s[S]s="HumanoidRootPart"r=j[s]j="CFrame"J=r[j]n=I(J)I=3996027 else I=Y and 3736184 or 2507695 end end else if I<14100727 then if I<14099608 then I=d I=k and 11231284 or 12484677 else s="_G"j=D[s]s="MethodFishing"r=j[s]j="Have Animation (Near Water)"J=r==j I=J and 16047153 or 13600362 end else Y="_G"S=D[Y]I=988844 Y="GomQuai"s=S[Y]j=not s n=j end end else if I<14108636 then if I<14107306 then if I<14105270 then n="error"J="Congratulations on your success!"I=D[n]r=0 n=I(J,r)I=D["7hVPDjp28hO6Q"]n={}else I=x[l[2]]s="Enum"j=D[s]n="ChangeState"s="HumanoidStateType"n=I[n]r=j[s]j="Jumping"J=r[j]n=n(I,J)I=13842867 end else I=E I=14185675 d=e end else if I<14129433 then if I<14124083 then P="World3"k=true d="seaText"D[P]=k I=2531507 P="Sea: 3"D[d]=P else I=Ky[372]I=Ky[369]and 9211669 or 16207919 end else Ky[225]="MyLevel"Ky[224]=D[Ky[225]]Ky[225]=1424 I=6604166 Ky[223]=Ky[224]<=Ky[225]Ky[219]=Ky[223]end end end end end end else if I<14454168 then if I<14262664 then if I<14212013 then if I<14171364 then if I<14146795 then if I<14145182 then if I<14144737 then C="_G"Y=D[C]C="AutoFarm"S=Y[C]I=8402712 s=not S r=s else I=14046981 k="CheckBossSelect"J=x[l[2]]C=D[k]k="HumanoidRootPart"Y=C[k]C="CFrame"S=Y[C]C="Pos"Y=D[C]s=S*Y j=J(s)end else if I<14146139 then r,S=j(J,r)I=r and 16066008 or 16086926 else s="Enum"J=G[1]j=D[s]s="PlaybackState"r=j[s]j="Completed"n=r[j]I=J==n I=I and 560070 or 1528618 end end else if I<14159595 then if I<14155962 then j="PosQuestElite"S="PosQuestElite"Y="Position"I=x[l[1]]r=D[j]J=I(r)s=D[S]S="Position"j=s[S]S=x[l[2]]s=S[Y]r=j-s j="Magnitude"J=r[j]r=3 I=J<=r I=I and 12384383 or 3398468 else V="MyLevel"i=D[V]p=I V=30 a=i>=V I=a and 10653434 or 9737905 z=a end else k=B(16018868,{l[3];s})n="pcall"I=D[n]n=I(k)n="pcall"k=h(16572121,{l[2];Y;S})I=D[n]n=I(k)I=8170415 end end else if I<14188485 then if I<14177371 then if I<14175382 then j="_G"r=D[j]j="FarmDungeon"J=r[j]I=J and 6006395 or 10735592 n=J else I=n and 15750669 or 1474956 end else if I<14184823 then I=false n={I}I=D["kvi9FP0fgS3O"]else I=d and 7568916 or 9662387 end end else if I<14211374 then if I<14209676 then I=x[l[1]]j="CFrame"s=314.51550292969 r=D[j]j="new"S=-3150.0224609375 J=r[j]j=-5075.5092773438 r={J(j,s,S)}n=I(o(r))I=12007480 else e="StorageKey"I=P[e]n={I}I=D["stUZFgDy945DU"]end else J=G[1]r=G[2]I=J and 2165657 or 10784335 n=J end end end else if I<14235225 then if I<14219206 then if I<14216723 then if I<14215554 then n="pcall"J=h(7418538,{l[1]})I=D[n]n=I(J)I=1357994 else I=e I=j and 16125819 or 12039791 end else if I<14218817 then j="CheckHasQuest"s="Captain Elephant"I=D[j]j=I(s)I=j and 7767602 or 4638325 else j="Hop"r=D[j]j=r()I=2407111 end end else if I<14227891 then if I<14222003 then s="_G"j=D[s]s="EspFruits"r=j[s]J=not r I=J and 6416639 or 6742082 n=J else n="wait"J=3 I=D[n]n=I(J)I=n and 7794141 or 7376697 end else P=e I=E I=14301133 end end else if I<14256245 then if I<14252807 then if I<14248270 then r="task"J=D[r]j="v"r="wait"I=J[r]r=.2 J=I(r)J="KillMobAlive"I=D[J]S="_G"r=D[j]s=D[S]S="Auto_Rainbow_Haki"j=s[S]J=I(r,j)Y="v"S=D[Y]Y="Humanoid"s=S[Y]S="Health"j=s[S]s=0 r=j<=s J=r I=r and 222031 or 6944448 else H="Character"g="HumanoidRootPart"I=14232967 b=C[H]H="FindFirstChild"H=b[H]H=H(b,g)e=H end else I=14512958 end else if I<14257996 then if I<14256691 then I=6059939 s=nil else n="pcall"I=D[n]J=u(12515064,{l[1]})n=I(J)I=8682232 end else y="Character"U=b[y]I=47202 M=g(U)end end end end else if I<14358582 then if I<14311986 then if I<14301414 then if I<14291697 then if I<14274892 then p="EnemyRootPart"q=J[p]F=not q I=F and 1963787 or 2903223 n=F else I=5201080 Ky[123]="MyLevel"Ky[122]=D[Ky[123]]Ky[123]=799 Ky[121]=Ky[122]<=Ky[123]Ky[117]=Ky[121]end else if I<14297797 then I=J and 15915950 or 15364709 else I=d n=P I=11816066 end end else if I<14305280 then if I<14301949 then I=Ky[108]I=Ky[105]and 8215740 or 8635372 else Ky[135]="MyLevel"Ky[134]=D[Ky[135]]Ky[132]=I Ky[135]=875 Ky[133]=Ky[134]>=Ky[135]I=Ky[133]and 2250474 or 4240697 Ky[129]=Ky[133]end else I=8048143 end end else if I<14325335 then if I<14318065 then if I<14314796 then I=13043549 else n="pcall"k=R(6311937,{l[3],s})I=D[n]n=I(k)n="pcall"k=R(8682247,{l[4];Y,S})I=D[n]n=I(k)I=8170415 end else if I<14321930 then n="_G"J=G[1]I=D[n]r=J n="Auto_StartRaid"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="StartRaid"r=J I[n]=r J=nil n="SaveSettings"I=D[n]n=I()I=D["5UFl2GlR01ZqJ"]n={}else P=nil e=nil d=nil I=8937629 end end else if I<14349377 then if I<14341608 then I=j j="HasExecutorsSupport"D[j]=r s="HasExecutorsSupport"j=D[s]I=j and 450346 or 11396858 else Ky[180]=I Ky[183]="MyLevel"Ky[182]=D[Ky[183]]Ky[183]=1175 Ky[181]=Ky[182]>=Ky[183]I=Ky[181]and 1995977 or 10230921 Ky[177]=Ky[181]end else ty=I xy="MyLevel"ny=D[xy]xy=75 Zy=ny>=xy ly=Zy I=Zy and 3525404 or 6653823 end end end else if I<14420064 then if I<14381781 then if I<14366693 then if I<14360516 then I=J I=n and 8884649 or 1605206 else Ky[375]="MyLevel"Ky[374]=D[Ky[375]]I=14128775 Ky[375]=2224 Ky[373]=Ky[374]<=Ky[375]Ky[369]=Ky[373]end else if I<14373003 then s=r Y="RedeemCode"I=D[Y]s=nil Y=I(S)S=nil I=11361829 else Ky[381]="Baking Staff"Ky[385]="LevelQuest"Ky[384]="Mon"Ky[400]=-0.96804446 D[Ky[384]]=Ky[381]Ky[384]=1 Ky[399]=2.64211941e-08 D[Ky[385]]=Ky[384]Ky[385]="CakeQuest2"Ky[386]="NameQuest"D[Ky[386]]=Ky[385]Ky[394]=.250778586 Ky[387]="NameMon"Ky[395]=4.74911062e-08 Ky[390]=37.7981339 Ky[386]="Baking Staff"I=7654952 Ky[389]="CFrame"D[Ky[387]]=Ky[386]Ky[388]=D[Ky[389]]Ky[398]=-0.250778586 Ky[393]=4.22142143e-08 Ky[397]=1.49904711e-08 Ky[392]=-0.96804446 Ky[389]="new"Ky[387]=Ky[388][Ky[389]]Ky[391]=-12842.5391 Ky[389]=-1927.91602 Ky[396]=1 Ky[388]=Ky[387](Ky[389],Ky[390],Ky[391],Ky[392],Ky[393],Ky[394],Ky[395],Ky[396],Ky[397],Ky[398],Ky[399],Ky[400])Ky[387]="CFrameQuest"D[Ky[387]]=Ky[388]Ky[390]="CFrame"Ky[391]=77.618507385254 Ky[392]=-12998.350585938 Ky[389]=D[Ky[390]]Ky[390]="new"Ky[387]=Ky[389][Ky[390]]Ky[390]=-1887.8099365234 Ky[389]=Ky[387](Ky[390],Ky[391],Ky[392])Ky[387]="CFrameMon"D[Ky[387]]=Ky[389]end end else if I<14406888 then if I<14401028 then n="ipairs"S="GetChildren"I=D[n]j=x[l[1]]S=j[S]s={S(j)}j={I(o(s))}I=14413665 J=j[2]n=j[1]r=j[3]j=n else I=11559410 end else r,S=j(J,r)I=r and 4099565 or 1687134 end end else if I<14443411 then if I<14434474 then if I<14429102 then I=D["90wBw3YL3yspb7"]n={}else n={}I=D["xVAID6vocNH9"]end else I=972558 end else if I<14452224 then if I<14444940 then E="Parent"P=I e=S[E]d=not e I=d and 2053896 or 441228 k=d else Jy,Qy=ny(xy,Jy)I=Jy and 2282708 or 9728111 end else n=J I=r I=2902476 end end end end end else if I<14622361 then if I<14530259 then if I<14504739 then if I<14482474 then if I<14474853 then if I<14465254 then j,S=J(r,j)I=j and 330858 or 2866462 else I=x[l[1]]j="CFrame"s=164.00624084473 r=D[j]j="new"J=r[j]S=5786.0610351562 j=-9515.3720703125 r={J(j,s,S)}n=I(o(r))I=12007480 end else if I<14479783 then I=n and 5048500 or 7377485 else I=565334 s=nil S=nil end end else if I<14504513 then if I<14501394 then n="World1"I=D[n]I=I and 12472684 or 3761373 else I=D["ZDDJYdSPNt6S"]n={}end else I=7898507 end end else if I<14519231 then if I<14515234 then if I<14508274 then n="pcall"I=D[n]J=W(15941527,{l[1]})n=I(J)I=D["of5nFNMu8Lyjf"]n={}else J=nil I=7438729 end else if I<14517811 then S=nil s=nil I=15178919 else I={}J=I r=1 j=x[l[9]]s=j j=1 S=j j=0 I=6289990 Y=S<j j=r-S end end else if I<14525547 then if I<14522246 then Y=nil I=11229178 else r="task"J=D[r]j="v"S="_G"r="wait"I=J[r]r=.2 J=I(r)J="KillMobAlive"I=D[J]r=D[j]s=D[S]S="AutoElitehunter"j=s[S]S="v"J=I(r,j)s=D[S]S="Parent"j=s[S]r=not j I=r and 13846452 or 2356782 J=r end else I=n and 15918629 or 14964614 end end end else if I<14585495 then if I<14560265 then if I<14554860 then if I<14547567 then I=6316792 else Ky[213]="Arctic Warrior"Ky[227]=0 Ky[225]=0 Ky[229]=0 Ky[232]=-0.933587909 Ky[216]="Mon"Ky[222]=26.7997818 Ky[228]=1 D[Ky[216]]=Ky[213]Ky[217]="LevelQuest"Ky[216]=1 Ky[231]=0 Ky[226]=-0.358349502 Ky[219]="NameMon"Ky[230]=.358349502 Ky[218]="NameQuest"Ky[221]="CFrame"D[Ky[217]]=Ky[216]Ky[217]="FrostQuest"Ky[223]=-6486.08984 D[Ky[218]]=Ky[217]Ky[218]="Arctic Warrior"D[Ky[219]]=Ky[218]Ky[220]=D[Ky[221]]Ky[221]="new"Ky[219]=Ky[220][Ky[221]]Ky[224]=-0.933587909 Ky[221]=5667.6582 Ky[220]=Ky[219](Ky[221],Ky[222],Ky[223],Ky[224],Ky[225],Ky[226],Ky[227],Ky[228],Ky[229],Ky[230],Ky[231],Ky[232])Ky[219]="CFrameQuest"Ky[223]=62.970020294189 Ky[222]="CFrame"D[Ky[219]]=Ky[220]Ky[221]=D[Ky[222]]Ky[222]="new"Ky[219]=Ky[221][Ky[222]]Ky[224]=-6179.3828125 Ky[222]=5966.24609375 Ky[221]=Ky[219](Ky[222],Ky[223],Ky[224])Ky[219]="CFrameMon"D[Ky[219]]=Ky[221]I=6121480 end else if I<14559512 then s=I C="_G"Y=D[C]C="TeleFruits"S=Y[C]j=S I=S and 12326780 or 1528719 else n="DungeonWorld"I=D[n]I=I and 6109364 or 16740242 end end else if I<14571590 then if I<14561171 then I=Ky[42]I=Ky[39]and 10447472 or 10778681 else H=z I=F I=8522957 end else i="World2"a=D[i]I=1311988 q=a end end else if I<14606337 then if I<14598890 then if I<14598080 then n="wait"r=3 I=D[n]n=I(r)n="Hop"I=D[n]n=I()I=10225911 else J=.1 n="wait"I=D[n]n=I(J)I=n and 16609102 or 4407052 end else J=G[1]n="_G"I=D[n]r=J n="SelectMaterial"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="MaterialFarm"r=J I[n]=r n="SaveSettings"I=D[n]n=I()J=nil n={}I=D["uMXm0tT9xG5dx"]end else if I<14622242 then if I<14608694 then F="FindFirstChild"z=I q="Humanoid"F=P[F]F=F(P,q)g=F I=F and 9026633 or 1152258 else Ky[282]=I Ky[285]="MyLevel"Ky[284]=D[Ky[285]]Ky[285]=1725 Ky[283]=Ky[284]>=Ky[285]Ky[279]=Ky[283]I=Ky[283]and 9229993 or 2342230 end else jy=3 I=ry ry=Q()my="n"x[ry]=Qy cy=65 Qy=E(jy,cy)cy=I jy="n"D[jy]=Qy uy=D[my]my=3 sy=uy<my jy=sy I=sy and 388442 or 9768321 end end end end else if I<14686583 then if I<14663969 then if I<14656834 then if I<14647843 then if I<14645458 then J="workspace"n=D[J]J="Map"I=n[J]n="FindFirstChild"J="Dungeon"n=I[n]n=n(I,J)I="GetDungeon"D[I]=n r="GetDungeon"J=D[r]I=not J I=I and 9330841 or 2499577 else n=s I=273 end else if I<14651655 then s=nil S=nil I=2997416 else d="StateFishing"C=I P=D[d]d="ReelingIn"k=P==d Y=k I=k and 15124793 or 7638719 end end else if I<14662124 then if I<14660412 then C="Health"Y=x[l[2]]S=Y[C]Y=0 I=3424747 s=S<=Y r=s else I=14311688 end else I=6781448 end end else if I<14680303 then if I<14677187 then if I<14671542 then s=r C="string"Y=D[C]C="find"I=Y[C]k="Name"C=S[k]k="Fruit"Y=I(C,k)I=Y and 15541007 or 7099548 else I=4527482 r="World2"J=D[r]n=J end else Ky[1]="KEYS"my=x[xy]Ky[2]="CheckItemPlayer"uy=my[Ky[1]]Ky[1]=B(2741543,{p,a})my=Q()x[my]=uy D[Ky[2]]=Ky[1]Ky[7]="_G"Ky[2]="_G"Ky[1]=D[Ky[2]]Ky[4]=I Ky[2]="TweenSpeed"uy=u(6448605,{xy,my;ry})Ky[6]=D[Ky[7]]Ky[7]="TweenSpeed"Ky[5]=Ky[6][Ky[7]]Ky[6]=200 Ky[3]=Ky[5]or Ky[6]Ky[1][Ky[2]]=Ky[3]Ky[5]=Q()Ky[2]=h(5020310,{Ny,V})Ky[1]=Q()x[Ky[1]]=Ky[2]Ky[2]=false Ky[3]=Q()x[Ky[3]]=Ky[2]Ky[4]=h(8199350,{Ky[3];V,L,oy})Ky[6]="World1"Ky[2]=Q()x[Ky[2]]=Ky[4]Ky[4]={}x[Ky[5]]=Ky[4]Ky[4]=D[Ky[6]]I=Ky[4]and 10645141 or 12250113 end else if I<14681207 then if I<14680944 then I=9161294 S=nil Y=nil else r="GetMapSimulation"J=D[r]r="Pads"I=J[r]r="FoundPad"j="PlayerInPad"J="GetPadJoin"D[J]=I J=nil D[r]=J I=3070762 r=nil D[j]=r s=3 S=s j=1 s=1 Y=s s=0 C=Y<s s=j-Y end else z="GetAttribute"b=I F="CurrentLocation"g=x[l[9]]z=g[z]z=z(g,F)H=z~=k I=H and 3959098 or 8867246 E=H end end end else if I<14722739 then if I<14708492 then if I<14696986 then if I<14688376 then Ky[462]=I Ky[465]="MyLevel"Ky[464]=D[Ky[465]]Ky[465]=2600 Ky[463]=Ky[464]>=Ky[465]Ky[459]=Ky[463]I=Ky[463]and 725156 or 5725915 else n="pcall"j=B(3731784,{l[2]})I=D[n]n=I(j)n="HumanoidRootPart"I="FindFirstChild"I=r[I]I=I(r,n)j=I I=not j I=I and 6762785 or 12162880 end else if I<14702793 then I=2026087 else z="GetFrame2"g=D[z]z="DisplayName"H=g[z]g="Text"E=H[g]H="GetText"g="GetText"D[H]=E H=D[g]I=H and 11772791 or 15649043 end end else if I<14720202 then if I<14715963 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Magma Village"I=n==J I=I and 2827380 or 1527188 else b="v"P=I E=D[b]b="Parent"e=E[b]d=not e I=d and 6275004 or 7356917 k=d end else I=6193232 end end else if I<14736853 then if I<14728074 then if I<14723966 then s,C=S(j,s)I=s and 1424725 or 9438343 else n=x[J]r=x[l[1]]I=n==r I=I and 3305807 or 10639690 end else k=I d="FindFirstChild"e="Dough King"P=x[l[3]]d=P[d]d=d(P,e)I=d and 15955085 or 12151006 C=d end else if I<14743304 then if I<14741416 then Ky[399]="MyLevel"Ky[398]=D[Ky[399]]I=4644064 Ky[399]=2324 Ky[397]=Ky[398]<=Ky[399]Ky[393]=Ky[397]else r,S=j(J,r)I=r and 9772678 or 3326550 end else I=x[l[1]]n=I()n={}I=D["YnHUNFZtL0J7u"]end end end end end end end end else if I<15735091 then if I<15252253 then if I<14988476 then if I<14854629 then if I<14826835 then if I<14794869 then if I<14779810 then if I<14769191 then if I<14757004 then I=6432667 else I=4314405 end else if I<14775067 then C=5 I=8282605 Y=J==C s=Y else e="Cancel"j=x[s]I=15530056 e=j[e]e=e(j)end end else if I<14788379 then if I<14780374 then I=5514572 else j=16777216 n=x[l[1]]r=1 J=n(r,j)S=1 s="RandomStrings"j=D[s]s="randomString"r=j[s]j=r()r=x[l[1]]Y=16777216 s=r(S,Y)n=j^s j="RandomStrings"I=J-n J=I r=D[j]j="randomString"n=r[j]r=n()I=r/J n={I}I=D["QoEjUGEhJR9I"]end else E=nil r=c(r)r=true j=c(j)S=c(S)Y=nil j=Q()s=c(s)e=nil g=c(g)H=nil P=c(P)C=c(C)x[j]=r d=c(d)C="setmetatable"S="error"b=nil k=nil r=Q()Y="pairs"s=h(4876982,{})x[r]=s s=D[S]S=D[Y]Y=Q()x[Y]=S k="getmetatable"S=D[C]C=Q()x[C]=S d="load"S=D[k]P="type"e="loadstring"g="debug"k=D[P]P=Q()x[P]=k i=I k=D[d]d=D[e]E="pcall"e=D[E]H="math"b=D[H]H="random"E=b[H]H="xpcall"L="debug"b=D[H]p=I H=D[g]V=D[L]I=V and 11906369 or 6892241 a=V end end else if I<14811234 then if I<14800249 then if I<14798682 then b="Parent"E=Y[b]d=I H="workspace"b=D[H]e=E~=b I=e and 8820699 or 4996599 P=e else I=n and 12398302 or 7970972 end else if I<14808934 then J=G[1]n="_G"I=D[n]n="MiniumDungeon"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="PlayerDungeon"J=nil I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["v7pXY17wFTSy1W"]else J="task"n=D[J]J="wait"I=n[J]J=3 n=I(J)I=n and 15745165 or 1432037 end end else if I<14822373 then if I<14819532 then I=2407111 else I=ny I=Dy and 15521634 or 1388187 end else j=E I=b I=13349151 end end end else if I<14836569 then if I<14833458 then if I<14828384 then if I<14827573 then n="setupFruitESP"I=D[n]n=I()I=2676608 else j="NearChest"r=D[j]I=r and 11913116 or 14817322 end else if I<14830958 then my="pcall"cy=0 uy=D[my]jy=0 Ry=W(14788370,{Jy})my={uy(Ry)}sy={o(my)}Ry="tonumber"my=2 I=13630461 uy=sy[my]my=D[Ry]Ky[1]=x[oy]Ky[4]="tostring"Ky[3]=D[Ky[4]]Ky[4]=Ky[3](uy)Ky[3]=":(%d*):"Ky[2]=Ky[1](Ky[4],Ky[3])Ky[1]={Ky[2]()}Ry=my(o(Ky[1]))my=Q()Ky[1]=100 Ky[2]=Ky[1]x[my]=Ry Ry=1 Ky[1]=1 Ky[3]=Ky[1]Ky[1]=0 Ky[4]=Ky[3]<Ky[1]Ky[1]=Ry-Ky[3]else I=x[l[1]]n=I()n={}I=D["Qea7wFJ1wAxuK"]end end else if I<14835314 then if I<14834299 then n="getnamecallmethod"I=D[n]s="tostring"J={Z(1,o(G))}n=I()r=n I={o(J)}j=I n=D[s]s=n(r)n="lower"n=s[n]n=n(s)s="kick"I=n==s I=I and 4596766 or 14944232 else d="FindFirstChild"e="Urban"P=x[l[2]]d=P[d]I=1762934 d=d(P,e)C=d end else I=x[l[1]]n="FindFirstChild"J=G[1]n=I[n]n=n(I,J)I=n and 16361442 or 4542214 end end else if I<14848113 then if I<14845289 then if I<14844392 then I=x[l[8]]S="v"j={}s=D[S]r=I(j,s)I=11574487 else E="game"e=D[E]E="Players"d=e[E]e="LocalPlayer"P=d[e]d="PlayerGui"k=P[d]P="FindFirstChild"P=k[P]d="LoadingScreen"I=2394972 P=P(k,d)C=not P S=C end else Ry=I Ky[3]="MyLevel"Ky[2]=D[Ky[3]]Ky[3]=100 Ky[1]=Ky[2]>=Ky[3]I=Ky[1]and 7326873 or 9658523 sy=Ky[1]end else if I<14853577 then if I<14848273 then j,S=J(r,j)I=j and 15766709 or 8445942 else s="MaxFloor"j=D[s]r=not j I=r and 15403352 or 13667991 end else s="Remotes"j="Cup"r="EquipWeapon"I=D[r]r=I(j)j=x[l[3]]r=j[s]j="CommF_"I=r[j]j="ProQuestProgress"Y=I P="Cup"s="FillCup"k=x[l[6]]C=k[P]I=C and 5643522 or 1800060 S=C end end end end else if I<14944182 then if I<14907023 then if I<14878707 then if I<14856891 then if I<14855253 then p="l2"I=D[p]p="l1"D[p]=I I=14994822 else xy=Qy I=ry I=6482171 end else if I<14863564 then Ky[93]="MyLevel"Ky[92]=D[Ky[93]]Ky[93]=624 I=10707521 Ky[91]=Ky[92]<=Ky[93]Ky[87]=Ky[91]else I=x[l[1]]n=I()I=D["K3wfbirJwla6"]n={}end end else if I<14899149 then if I<14894496 then I=x[l[1]]n=I()I=8850412 else F="table"q="Name"I=16240240 z=D[F]F="find"g=z[F]F=P[q]z=g(J,F)b=z end else J="task"n=D[J]J="wait"I=n[J]J=3 n=I(J)I=n and 13226416 or 8286 end end else if I<14922193 then if I<14915020 then if I<14910006 then j=I Y="Parent"S=J[Y]s=not S I=s and 8676243 or 12459326 r=s else Ky[91]=Ky[95]Ky[100]="Raidslist"Ky[99]="table"Ky[98]=D[Ky[99]]Ky[91]=nil I=8540122 Ky[99]="insert"Ky[97]=Ky[98][Ky[99]]Ky[99]=D[Ky[100]]Ky[98]=Ky[97](Ky[99],Ky[96])Ky[96]=nil end else if I<14919708 then I=q I=12069438 n=F else V="Character"i=d[V]V="Humanoid"a=i[V]I=13454731 i="Health"p=a[i]a=0 q=p>a z=q end end else if I<14933476 then if I<14928283 then P=W(11571542,{})n="tonumber"s="tostring"k="pcall"I=D[n]J=x[l[4]]j=D[s]C=D[k]k={C(P)}C=2 Y={o(k)}S=Y[C]s=j(S)j=":(%d*):"r=J(s,j)J={r()}n=I(o(J))J=n r=x[l[5]]I=r and 1688453 or 8291291 n=r else k="Name"Y="_G"I=D[Y]s=nil Y="SelectWeapon"C=S[k]S=nil I[Y]=C I=7212533 end else Ky[396]="Mon"Ky[398]="NameQuest"Ky[403]=-12201.233398438 Ky[393]="Cocoa Warrior"Ky[399]="NameMon"Ky[397]="LevelQuest"D[Ky[396]]=Ky[393]I=7654952 Ky[404]=-12352.387695313 Ky[396]=1 D[Ky[397]]=Ky[396]Ky[397]="ChocQuest1"D[Ky[398]]=Ky[397]Ky[398]="Cocoa Warrior"Ky[401]="CFrame"D[Ky[399]]=Ky[398]Ky[400]=D[Ky[401]]Ky[402]=29.876001358032 Ky[401]="new"Ky[399]=Ky[400][Ky[401]]Ky[401]=233.22836303711 Ky[400]=Ky[399](Ky[401],Ky[402],Ky[403])Ky[402]="CFrame"Ky[399]="CFrameQuest"D[Ky[399]]=Ky[400]Ky[401]=D[Ky[402]]Ky[402]="new"Ky[403]=80.574996948242 Ky[399]=Ky[401][Ky[402]]Ky[402]=-21.553283691406 Ky[401]=Ky[399](Ky[402],Ky[403],Ky[404])Ky[399]="CFrameMon"D[Ky[399]]=Ky[401]end end end else if I<14964530 then if I<14953688 then if I<14948372 then if I<14944591 then Y="_G"S=D[Y]Y="AimbotSkill"s=S[Y]I=s and 15429527 or 548900 n=s else I=1634155 end else if I<14950748 then Ky[417]="MyLevel"Ky[416]=D[Ky[417]]Ky[414]=I Ky[417]=2375 Ky[415]=Ky[416]>=Ky[417]Ky[411]=Ky[415]I=Ky[415]and 2969021 or 10020539 else n="pcall"J=W(2617679,{l[1];l[2],l[3],l[4]})I=D[n]n=I(J)I=11326122 end end else if I<14964071 then if I<14958311 then I=13457945 S=nil Y=nil else n="game"J="VirtualUser"j="Vector2"I=D[n]n="GetService"n=I[n]n=n(I,J)r=D[j]I="ClickButton2"j="new"s=0 J=r[j]r={J()}j="Vector2"I=n[I]I=I(n,o(r))n="Button2Down"I=x[l[1]]r=D[j]j="new"J=r[j]j=0 r=J(j,s)j=x[l[2]]s="CFrame"J=j[s]n=I[n]j="Vector2"n=n(I,r,J)J=1 n="wait"I=D[n]n=I(J)I=x[l[1]]r=D[j]j="new"J=r[j]s=0 n="Button2Up"j=0 r=J(j,s)n=I[n]j=x[l[2]]s="CFrame"J=j[s]n=n(I,r,J)I=D["4IbZwiBwae3EU"]n={}end else d="getsenv"C="pcall"I=D[C]P=D[d]d={I(P,Y)}k=d[2]C=d[1]P=C I=C and 15583819 or 16693013 end end else if I<14968315 then if I<14964831 then if I<14964777 then S="_G"n="ipairs"I=D[n]s=D[S]S="SelectBuff"j=s[S]s={I(j)}n=s[1]r=s[3]j=n J=s[2]I=2253392 else I=j and 9120332 or 16376778 end else E="FloorPresent"e=D[E]I=788128 d=k>e C=d end else if I<14984741 then if I<14974627 then Ky[177]="MyLevel"Ky[176]=D[Ky[177]]Ky[177]=1174 Ky[175]=Ky[176]<=Ky[177]Ky[171]=Ky[175]I=2266609 else I=D["hzaaOCv6cNc6"]n={}end else j="table"s="GetMeleeList"J=G[1]r=D[j]j="find"n=r[j]j=D[s]s=j()r=n(s,J)n=nil I=r~=n n={I}I=D["LuJZpENQxPdVi"]end end end end end else if I<15124887 then if I<15036282 then if I<15006449 then if I<14994827 then if I<14992709 then if I<14989439 then E=nil e=nil I=15081305 else Ky[447]="MyLevel"Ky[446]=D[Ky[447]]I=5256811 Ky[447]=2550 Ky[445]=Ky[446]<=Ky[447]Ky[441]=Ky[445]end else if I<14994392 then k=Y e=P~=r I=e and 8540204 or 3059798 d=e else I=1269084 end end else if I<14999479 then if I<14995008 then Y="Done Yama"C="Image"j="Title"I=x[l[4]]d=5 k="rbxassetid://112260905957264"J="Notify"P="Duration"s="Notification Sike Hub"S="Content"r={[j]=s;[S]=Y,[C]=k;[P]=d}J=I[J]J=J(I,r)J="wait"r=.5 I=D[J]J=I(r)J="_G"I=D[J]r=false J="AutoYama"I[J]=r I=2559396 else d="string"P=D[d]e="Text"d="find"I=P[d]d=k[e]e="lower"e=d[e]e=e(d)b=true d="lower"E=1 d=J[d]d=d(J)P=I(e,d,E,b)I=P and 2265899 or 5630562 end else n={}I=D["NkpEk74NCoC1r5"]r=nil J=nil end end else if I<15016163 then if I<15009665 then if I<15009162 then j,Y=s(r,j)I=j and 12735124 or 12482331 else P="ToolTip"I=6772057 k=S[P]P="Gun"C=k==P Y=C end else if I<15012328 then I=D["9YJXUnq7p0T6"]n={}else C="CFrame"r=D[C]C="new"n=r[C]H="_G"C=0 b=D[H]H="FarmDistace"E=b[H]b=0 I=12305438 r=n(C,E,b)n="Pos"D[n]=r end end else if I<15030580 then if I<15017292 then b="HumanoidRootPart"E="FindFirstChild"E=S[E]e=I E=E(S,b)I=E and 1743721 or 9362609 d=E else I=D["GXakWv8TIjzVvr"]n={}end else n={}I=D["qLGo6NM1v8Wmi"]end end end else if I<15081049 then if I<15070395 then if I<15049532 then if I<15045293 then Y=S I=x[l[3]]I[s]=Y I=9469382 else j="_G"r=D[j]j="BuyLegendarySword"J=r[j]n=J I=J and 6651811 or 5820843 end else if I<15053136 then e=b I=H I=14107894 else F=e==E z=F I=6820115 end end else if I<15078126 then if I<15073749 then I=E I=3059798 d=e else I=D["2oo0Y1sHWyG9L"]n={}end else C="DungeonReconnectionPrompt"n="firesignal"I=D[n]Y=x[l[1]]S=Y[C]Y="Frame"s=S[Y]S="4"j=s[S]s="3"r=j[s]j="Activated"J=r[j]n=I(J)I=4582401 end end else if I<15086565 then if I<15084851 then if I<15084199 then C=C+P n=C<=k e=not d n=e and n e=C>=k e=d and e n=e or n e=2779020 I=n and e n=8863361 I=I or n else I=D["TUeBsiTPGwqk"]J=nil n={}end else I=Ky[240]I=Ky[237]and 8015632 or 921958 end else if I<15120267 then if I<15114457 then r="✅ Spawn"n="Update"J="Status Kitsune Island:"I=x[l[1]]n=I[n]n=n(I,J,r)I=13241149 else J="GetAttribute"r="UnbreakableAll"n=x[l[1]]J=n[J]J=J(n,r)n=false I=J==n I=I and 595021 or 5815352 end else I=C s=Y I=4331559 end end end end else if I<15183269 then if I<15162240 then if I<15134625 then if I<15128015 then if I<15127072 then e="Humanoid"d="FindFirstChild"P=I d=Y[d]d=d(Y,e)k=d I=d and 488133 or 13573691 else I=x[l[1]]n=I()I=D["uVMaPFPyqHDt"]n={}end else if I<15130814 then I=3834883 S=nil Y=nil else J=x[l[1]]r=J()n=r I=r and 2083613 or 4442968 end end else if I<15154305 then if I<15139876 then I=D["bFdtgSucNPSY"]n={}else C=29.887041091919 I=x[l[5]]k=-37.596477508545 Y="CFrame"S=D[Y]Y="new"s=S[Y]Y=-1471.1016845703 S={s(Y,C,k)}j=I(o(S))s="_G"j=D[s]s="HopFarmSword"I=j[s]I=I and 6986500 or 1113168 end else r=nil I=3785206 end end else if I<15165972 then if I<15164633 then if I<15162844 then I="CFrame"b="CFrame"E=d[b]F="math"z=D[F]F="min"g=z[F]F=25 z=g(e,F)H=z/e b="Lerp"b=E[b]b=b(E,s,H)E=false d[I]=b b=0 I="CanCollide"d[I]=E E="Humanoid"I=P[E]E="WalkSpeed"I[E]=b E="Humanoid"I=P[E]E="JumpPower"b=0 I[E]=b E="Humanoid"b=false I=P[E]E="AutoRotate"I[E]=b I=10702813 else I=5472900 end else j=x[l[3]]s="Remotes"r=j[s]j="CommF_"I=r[j]s="PlaceRelic"j="ProQuestProgress"r="InvokeServer"r=I[r]r=r(I,j,s)r="wait"I=D[r]j=1 r=I(j)I=9015678 end else if I<15178860 then if I<15172009 then I=x[l[1]]j="CFrame"r=D[j]j="new"S=-35248.59375 s=49326.31640625 J=r[j]j=-288.74060058594 r={J(j,s,S)}n=I(o(r))I=12007480 else n="EquipWeapon"S="_G"I=D[n]s=D[S]S="SelectWeapon"j=s[S]n=I(j)n="AutoHaki"Y="HumanoidRootPart"I=D[n]n=I()I=x[l[1]]S=J[Y]Y="CFrame"s=S[Y]Y="Pos"S=D[Y]j=s*S n=I(j)I=15005973 end else r,S=j(J,r)I=r and 13857304 or 9533530 end end end else if I<15211720 then if I<15197489 then if I<15191828 then if I<15189885 then Y=C I=k I=3264953 else k=x[l[1]]n=k I=k and 3383406 or 7166112 end else if I<15193607 then I=Ky[228]I=Ky[225]and 4378472 or 16237666 else H="_G"b=D[H]H="SelectMaterial"E=b[H]b="Fish Tail"e=E==b I=e and 16551120 or 2358408 end end else if I<15210617 then if I<15206331 then k="World1"C=D[k]I=C and 11714880 or 13609614 else I=n and 11100395 or 3087458 end else Ky[315]="MyLevel"Ky[314]=D[Ky[315]]I=744391 Ky[315]=1924 Ky[313]=Ky[314]<=Ky[315]Ky[309]=Ky[313]end end else if I<15223467 then if I<15219711 then if I<15214226 then I=x[l[7]]I=I and 15928942 or 14518885 else Ky[7]="Cursed"Ky[10]="Vector3"Ky[9]=D[Ky[10]]Ky[10]="new"Ky[16]=33182 Ky[8]=Ky[9][Ky[10]]Ky[10]=914 Ky[15]=125 Ky[9]=Ky[8](Ky[10],Ky[15],Ky[16])Ky[6]={[Ky[7]]=Ky[9]}I=6008710 x[Ky[5]]=Ky[6]end else n="ipairs"I=D[n]k="workspace"C=D[k]k="Map"Y=C[k]C="Jungle"S=Y[C]Y="QuestPlates"s=S[Y]Y="GetChildren"Y=s[Y]S={Y(s)}s={I(o(S))}j=s[3]r=s[2]n=s[1]s=n I=10465828 end else if I<15245121 then if I<15243877 then s=6.8556680679321 I=x[l[1]]S=2045.2561035156 j="CFrame"r=D[j]j="new"J=r[j]j=-2566.4296875 r={J(j,s,S)}n=I(o(r))I=12007480 else I=14622268 cy="unpack"jy=D[cy]Qy=jy end else r="_G"J=D[r]r="ChonDao"n=J[r]J="Snow Island"I=n==J I=I and 11395517 or 7630067 end end end end end end else if I<15534400 then if I<15411327 then if I<15316535 then if I<15274510 then if I<15264564 then if I<15260146 then if I<15255540 then C="Distance"Y=J[C]I=1140577 n=Y else I=P I=C and 8724699 or 10310210 end else if I<15261699 then I=j and 4536592 or 9121962 else n=Q()x[n]=S S=n s=j I=6243769 s=nil Y="pcall"n=D[Y]C=R(8982880,{S})Y=n(C)S=c(S)end end else if I<15270832 then if I<15267981 then J="task"n=D[J]J="wait"I=n[J]J=3 n=I(J)I=n and 13661699 or 5605146 else j="6 / 7"I=x[l[1]]r="Status Moon:"J="Update"J=I[J]J=J(I,r,j)I=14424936 end else Y=-6603.7299804688 I=x[l[2]]S=99.204986572266 s="CFrame"j=D[s]s="new"r=j[s]s=5884.126953125 j={r(s,S,Y)}J=I(o(j))I=9233946 end end else if I<15299216 then if I<15285569 then if I<15284551 then J="StarterGui"k=5 n="game"I=D[n]j="Title"S="Text"s="Sike Hub"C="Duration"n="GetService"n=I[n]n=n(I,J)Y="Wait Load Script"J="SendNotification"I="SetCore"I=n[I]r={[j]=s,[S]=Y,[C]=k}I=I(n,J,r)I=D["kPw7yy9gttfwp"]n={}else n=r I=16506269 end else if I<15287200 then n=nil s=Q()x[s]=G[4]Y=Q()J=G[1]j=G[3]r=G[2]S=Q()I="EnemyRootPart"J[I]=n I="EnemyHumanoid"n=nil J[I]=n n="EnemyRootPart"I="GetAllBladeHits"I=J[I]I=I(J,j)x[S]=I I=J[n]n="EnemyHumanoid"x[Y]=I I=J[n]C=I I=x[Y]I=I and 15190947 or 7300657 else P="_G"k=D[P]P="Auto_Saber"I=16695498 C=k[P]Y=not C s=Y end end else if I<15313078 then if I<15302946 then j=I Y="StateFishing"S=D[Y]Y="Biting"s=S==Y I=s and 15863866 or 3973363 J=s else r="pairs"I=D[r]S=x[l[2]]C="GetChildren"C=S[C]Y={C(S)}S={I(o(Y))}s=S[3]j=S[2]r=S[1]I=9161294 end else r="_G"J=D[r]r="ChonDao"n=J[r]J="Hydra Island"I=n==J I=I and 12083483 or 15556935 end end end else if I<15368288 then if I<15360756 then if I<15336120 then if I<15316963 then e="Cancel"j=x[s]I=12039791 e=j[e]e=e(j)else n="pcall"J=u(5329413,{l[1]})I=D[n]n=I(J)I=12974348 end else if I<15342709 then I=4708989 S="pcall"Y=R(3464711,{s})j=D[S]S=j(Y)else Y="Name"I=S[Y]n={I}I=D["SHn0LwnIv3ba"]end end else if I<15364443 then if I<15364193 then j,Y=s(r,j)I=j and 12345191 or 13532341 else z=3 n=b<z I=n and 2008706 or 5271723 end else r="task"J=D[r]r="wait"I=J[r]r=1 J=I(r)J="_G"I=D[J]r=true J="AutoElitehunter"I[J]=r r="_G"J=D[r]r="HopFarmSword"I=J[r]I=I and 362276 or 7609763 end end else if I<15398634 then if I<15397250 then if I<15373325 then Ky[216]=I Ky[219]="MyLevel"Ky[218]=D[Ky[219]]Ky[219]=1350 Ky[217]=Ky[218]>=Ky[219]Ky[213]=Ky[217]I=Ky[217]and 6586537 or 3474524 else I=D["veEnExPhHY7N"]n={}end else Iy="CFrame"M="Mythological Pirate"w=469.6195 L={M}M="MobMaterialFarm"D[M]=L A=-6874.971 y=D[Iy]I=8810732 Iy="new"U=y[Iy]Iy=-13425.0976 y={U(Iy,w,A)}U="PosMobMaterial"M={o(y)}D[U]=M end else if I<15410866 then if I<15403420 then r=nil j=nil n={r,j}I=D["sodAuKYT64BS"]else I=P I=4167484 C=k end else Ky[12]=I Ky[13]=x[j]Ky[11]=Ky[13]I=Ky[13]and 10657147 or 5392958 end end end end else if I<15466741 then if I<15439085 then if I<15424191 then if I<15420713 then if I<15415366 then I=764048 else n=x[J]r="FindFirstChild"j="Handle"r=n[r]r=r(n,j)I=not r I=I and 2360821 or 491000 end else if I<15423114 then I=D["s1nFUkRePuvYU"]n={}else I=5620690 end end else if I<15430512 then if I<15429272 then F=x[r]I=F and 15069644 or 6820115 z=F else I=n and 3695747 or 9874852 end else Y=k I=P I=13225820 end end else if I<15451598 then if I<15442455 then if I<15439749 then I=13852674 else C="Name"I=Y[C]n={I}I=D["IFvfeLtrgAcZd7"]end else if I<15449406 then I=x[l[1]]J=0 s=true n="SendMouseButtonEvent"Y="game"r=0 S=D[Y]Y=1 j=0 n=I[n]n=n(I,J,r,j,s,S,Y)r=0 J="task"Y="game"j=0 n=D[J]J="wait"I=n[J]J=.05 n=I(J)n="SendMouseButtonEvent"J=0 I=x[l[1]]s=false S=D[Y]Y=1 n=I[n]n=n(I,J,r,j,s,S,Y)n={}I=D["KtjlZ3JC0llN"]else n="_G"J=G[1]I=D[n]n="AutoFishing"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="StartFishing"J=nil I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["a2z4YuaDnH5dv"]end end else if I<15463588 then if I<15462429 then n=x[l[1]]J="rz_FastAttack"I=n[J]n={I}I=D["tROsTzoFRNIJy"]else I=3250116 z="Value"g=C[z]z=1 H=g>=z E=H end else I=C I=Y and 11695744 or 3633424 S=Y end end end else if I<15520198 then if I<15490375 then if I<15483130 then if I<15476219 then b=I g="HumanoidRootPart"H="FindFirstChild"H=k[H]H=H(k,g)E=H I=H and 10976445 or 16362852 else H=z I=F I=13095737 end else if I<15489437 then Ky[363]="Ice Cream Commander"Ky[372]=65.819526672363 Ky[376]=-1 Ky[366]="Mon"Ky[375]=0 Ky[373]=-10965.795898438 Ky[367]="LevelQuest"Ky[369]="NameMon"Ky[368]="NameQuest"D[Ky[366]]=Ky[363]Ky[374]=0 Ky[371]="CFrame"Ky[366]=2 D[Ky[367]]=Ky[366]Ky[367]="IceCreamIslandQuest"Ky[379]=0 Ky[380]=1 D[Ky[368]]=Ky[367]I=7654952 Ky[368]="Ice Cream Commander"D[Ky[369]]=Ky[368]Ky[370]=D[Ky[371]]Ky[371]="new"Ky[369]=Ky[370][Ky[371]]Ky[382]=0 Ky[378]=1 Ky[381]=0 Ky[371]=-820.64825439453 Ky[377]=0 Ky[370]=Ky[369](Ky[371],Ky[372],Ky[373],Ky[374],Ky[375],Ky[376],Ky[377],Ky[378],Ky[379],Ky[380],Ky[381],Ky[382])Ky[373]=112.04895782471 Ky[372]="CFrame"Ky[369]="CFrameQuest"D[Ky[369]]=Ky[370]Ky[371]=D[Ky[372]]Ky[372]="new"Ky[369]=Ky[371][Ky[372]]Ky[374]=-11290.774414063 Ky[372]=-558.06103515625 Ky[371]=Ky[369](Ky[372],Ky[373],Ky[374])Ky[369]="CFrameMon"D[Ky[369]]=Ky[371]else I=S I=n and 7908442 or 12207630 end end else if I<15514631 then if I<15503710 then E="FindFirstChild"e=I b="HumanoidRootPart"E=Y[E]E=E(Y,b)I=E and 788219 or 499068 d=E else I=12730134 end else Ky[333]="MyLevel"Ky[332]=D[Ky[333]]I=10559325 Ky[333]=2024 Ky[331]=Ky[332]<=Ky[333]Ky[327]=Ky[331]end end else if I<15523166 then if I<15521822 then if I<15520966 then J="_G"n=D[J]J="AutoFarmNearest"I=n[J]I=I and 14069800 or 5452111 else ry="clock"ny=x[Y]Jy=I Qy=M[ry]I=Qy and 7336172 or 3047878 xy=Qy end else I=10324571 Y=nil S=nil end else if I<15530489 then if I<15527886 then C=nil I=8051727 S=nil k=nil s=nil Y=nil else E="task"e=D[E]F=25.225637435913 E="wait"g=25.225637435913 j=e[E]E=.3 e=j(E)z=1373.4439697266 q=1373.4439697266 j=x[l[6]]H="CFrame"b=D[H]H="new"E=b[H]H=-16269.143554688 b={E(H,g,z)}z="CFrame"e=j(o(b))g=D[z]z="new"H=g[z]z=-16269.143554688 g=H(z,F,q)H="Position"b=g[H]g=x[l[1]]z="Position"H=g[z]E=b-H b="Magnitude"e=E[b]E=5 j=e<=E I=j and 12025663 or 3596830 end else Y="Type"S=D[Y]Y="Below"n=S==Y I=n and 3015806 or 5024032 end end end end end else if I<15634751 then if I<15583769 then if I<15557011 then if I<15542975 then if I<15537933 then if I<15536733 then H="task"b=D[H]H="wait"E=b[H]H=1.8 b=E(H)g="LocalPlayer"b="game"E=D[b]b="GetService"b=E[b]H="Players"a="Players"b=b(E,H)E=Q()x[E]=b H=x[E]L=Q()b=H[g]H=Q()p="game"x[H]=b V=Q()g=D[p]p="GetService"p=g[p]p=p(g,a)U="Character"g="LocalPlayer"b=p[g]a=Q()p=Q()g=nil x[p]=g i=Q()g=nil x[a]=g g=nil x[i]=g g=nil x[V]=g g=nil x[L]=g g=u(16092364,{H,p;a,i;V;L})M=b[U]I=M and 14260082 or 47202 else Ky[75]="MyLevel"Ky[74]=D[Ky[75]]Ky[75]=474 Ky[73]=Ky[74]<=Ky[75]I=7724262 Ky[69]=Ky[73]end else if I<15540762 then I=cy Qy=jy I=14856358 else Y="pairs"d="GetChildren"I=D[Y]d=S[d]P={d(S)}d={I(o(P))}Y=d[1]C=d[2]I=6502218 k=d[3]end end else if I<15555286 then if I<15545576 then I=j J=r I=10437171 else J=G[1]n="_G"r=J I=D[n]n="FarmDistace"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J J=nil n="DistanceFarm"I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["IaYXvokOcTem"]end else r="_G"J=D[r]r="ChonDao"n=J[r]J="Floating Turtle"I=n==J I=I and 7520892 or 11313041 end end else if I<15575743 then if I<15562869 then if I<15559418 then d="HumanoidRootPart"P=S[d]d="Position"e="Position"k=P[d]d=x[l[1]]P=d[e]C=k-P P="GetDistanceMob"k="Magnitude"Y=C[k]C="GetDistanceMob"D[C]=Y d="DistanceFarmNear"k=D[P]P=D[d]C=k<P I=C and 3565628 or 4310801 else Y="GetChildren"J="pairs"I=D[J]s=x[l[1]]Y=s[Y]S={Y(s)}s={I(o(S))}J=s[1]I=1706203 r=s[2]j=s[3]end else if I<15574061 then s=I C="Dough King"Y="FindFirstChild"S=x[l[1]]Y=S[Y]Y=Y(S,C)I=Y and 6266545 or 781483 j=Y else b="_G"E=D[b]b="Auto_Saber"e=E[b]d=not e I=12420238 k=d end end else if I<15581666 then if I<15580695 then F="Character"z=d[F]g=I F="FindFirstChild"F=z[F]q="HumanoidRootPart"F=F(z,q)H=F I=F and 16644102 or 963678 else r="_G"J=D[r]r="ChonDao"n=J[r]J="Shank Room"I=n==J I=I and 11086385 or 12658649 end else Ky[15]=1 I=8867158 Ky[14]=Ky[5][Ky[15]]Ky[12]=Ky[14]end end end else if I<15617229 then if I<15608126 then if I<15597467 then if I<15585510 then P=k I=16693013 else j="NameMon"J="CheckHasQuest"n=D[J]r=D[j]J=n(r)I=not J I=I and 5315936 or 1114872 end else if I<15601233 then Ky[207]="MyLevel"I=1212345 Ky[206]=D[Ky[207]]Ky[207]=1324 Ky[205]=Ky[206]<=Ky[207]Ky[201]=Ky[205]else Y="tostring"S=D[Y]I=2194794 k=2 C=j[k]Y=S(C)S="false"s=Y~=S n=s end end else if I<15615076 then if I<15609310 then d="table"S=s P=D[d]d="find"e="Name"k=P[d]d=Y[e]P=k(J,d)I=P and 3397066 or 4167484 C=P else j=x[l[5]]k={j(J)}Y=k[1]C=k[2]k="ExitMap"j=D[k]e={j(Y)}P=e[2]k=e[1]d=e[3]e=I j=k I=k and 10557667 or 6422372 end else j="IsAlive"r=x[l[2]]S="Character"n=r[j]s=x[l[3]]j=s[S]r=n(j)I=not r I=I and 4319463 or 10378947 end end else if I<15628406 then if I<15627093 then if I<15625809 then n={}I=D["GoYgzmtnPj6zl"]else Ky[27]="MyLevel"I=11151140 Ky[26]=D[Ky[27]]Ky[27]=209 Ky[25]=Ky[26]<=Ky[27]Ky[21]=Ky[25]end else I=6744151 S=nil Y=nil end else if I<15632992 then if I<15632233 then Y=I C=x[l[2]]k="FindFirstChild"P="Diablo"k=C[k]k=k(C,P)I=k and 1453957 or 12107147 S=k else Ky[72]="_G"Ky[63]="Chọn Đảo"Ky[66]="IslandList"Ky[64]="Options"Ky[65]=D[Ky[66]]Ky[61]="Select Island"Ky[70]="_G"Ky[62]="Description"Ky[66]="Default"Ky[60]="Name"Ky[69]=D[Ky[70]]Ky[70]="Settings"Ky[68]=Ky[69][Ky[70]]Ky[69]="Island"Ky[67]=Ky[68][Ky[69]]Ky[58]="AddDropdown"Ky[68]="Callback"Ky[69]=R(5417034,{})Ky[58]=Ky[55][Ky[58]]Ky[59]={[Ky[60]]=Ky[61],[Ky[62]]=Ky[63],[Ky[64]]=Ky[65],[Ky[66]]=Ky[67];[Ky[68]]=Ky[69]}Ky[68]="_G"Ky[60]="Name"Ky[61]="Teleport To Island"Ky[62]="Description"Ky[63]="Dịch Chuyển Đến Đảo"Ky[58]=Ky[58](Ky[55],Ky[59])Ky[64]="Default"Ky[67]=D[Ky[68]]Ky[58]="AddToggle"Ky[68]="Settings"Ky[66]=Ky[67][Ky[68]]Ky[67]="TpIsland"Ky[65]=Ky[66][Ky[67]]Ky[67]=B(2786258,{})Ky[66]="Callback"Ky[75]="_G"Ky[58]=Ky[55][Ky[58]]Ky[59]={[Ky[60]]=Ky[61];[Ky[62]]=Ky[63],[Ky[64]]=Ky[65];[Ky[66]]=Ky[67]}Ky[79]="MAGICBIS"Ky[58]=Ky[58](Ky[55],Ky[59])Ky[59]="spawn"Ky[68]="Default"Ky[61]="Sword"Ky[63]="Fruits"Ky[60]=u(4990755,{Ky[9]})Ky[58]=D[Ky[59]]Ky[59]=Ky[58](Ky[60])Ky[59]="Stats & Code"Ky[62]="Gun"Ky[58]="AddSection"Ky[60]="Defense"Ky[58]=Ky[55][Ky[58]]Ky[66]=true Ky[58]=Ky[58](Ky[55],Ky[59])Ky[67]="Options"Ky[64]="Chọn Stats"Ky[71]=D[Ky[72]]Ky[59]="Melee"Ky[65]="MultiSelect"Ky[81]="STARCODEHEO"Ky[58]={Ky[59];Ky[60],Ky[61];Ky[62],Ky[63]}Ky[62]="Select Stats"Ky[72]="Settings"Ky[63]="Description"Ky[59]="AddDropdown"Ky[76]="JCWK"Ky[70]=Ky[71][Ky[72]]Ky[59]=Ky[55][Ky[59]]Ky[77]="FUDD10_V2"Ky[71]="SelectStats"Ky[61]="Name"Ky[69]=Ky[70][Ky[71]]Ky[70]="Callback"Ky[71]=h(10342079,{})Ky[60]={[Ky[61]]=Ky[62];[Ky[63]]=Ky[64],[Ky[65]]=Ky[66],[Ky[67]]=Ky[58],[Ky[68]]=Ky[69],[Ky[70]]=Ky[71]}Ky[64]="Điểm Stats"Ky[78]="SUB2FER999"Ky[63]="Description"Ky[68]=100 Ky[59]=Ky[59](Ky[55],Ky[60])Ky[71]="Default"Ky[65]="Min"Ky[59]="AddSlider"Ky[74]=D[Ky[75]]Ky[61]="Name"Ky[67]="Max"Ky[75]="Settings"Ky[73]=Ky[74][Ky[75]]Ky[69]="Increment"Ky[59]=Ky[55][Ky[59]]Ky[66]=1 Ky[74]="PointStats"Ky[62]="Point Stats"Ky[72]=Ky[73][Ky[74]]Ky[73]="Callback"Ky[70]=1 Ky[74]=O(4482391,{})Ky[60]={[Ky[61]]=Ky[62],[Ky[63]]=Ky[64];[Ky[65]]=Ky[66],[Ky[67]]=Ky[68];[Ky[69]]=Ky[70],[Ky[71]]=Ky[72];[Ky[73]]=Ky[74]}Ky[65]="Default"Ky[72]="SUB2DAIGROCK"Ky[71]="NOOB_REFUND"Ky[75]="STRAWHATMAINE"Ky[61]="Name"Ky[59]=Ky[59](Ky[55],Ky[60])Ky[73]="AXIORE"Ky[69]="_G"Ky[68]=D[Ky[69]]Ky[64]=""Ky[69]="Settings"Ky[63]="Description"Ky[67]=Ky[68][Ky[69]]Ky[62]="Auto Stats"Ky[59]="AddToggle"Ky[68]="AutoStats"Ky[74]="TANTAIGAMIMG"Ky[66]=Ky[67][Ky[68]]Ky[69]="SUB2NOOBMASTER123"Ky[68]=B(1717792,{})Ky[59]=Ky[55][Ky[59]]Ky[67]="Callback"Ky[60]={[Ky[61]]=Ky[62],[Ky[63]]=Ky[64];[Ky[65]]=Ky[66];[Ky[67]]=Ky[68]}Ky[61]=B(2616808,{H,Ny})Ky[68]="Sub2UncleKizaru"Ky[59]=Ky[59](Ky[55],Ky[60])Ky[70]="SUB2GAMERROBOT_RESET1"Ky[62]="FUDD10"Ky[80]="TY_FOR_WATCHING"Ky[60]="spawn"Ky[64]="THEGREATACE"Ky[66]="STRAWHATMAIME"Ky[59]=D[Ky[60]]Ky[60]=Ky[59](Ky[61])Ky[60]="KITTGAMING"Ky[61]="ENYU_IS_PRO"Ky[67]="SUB2OFFICIALNOOBIE"Ky[63]="BIGNEWS"Ky[65]="SUB2GAMERROBOT_EXP1"Ky[59]={Ky[60],Ky[61],Ky[62];Ky[63],Ky[64];Ky[65],Ky[66];Ky[67],Ky[68],Ky[69],Ky[70],Ky[71],Ky[72],Ky[73];Ky[74];Ky[75];Ky[76],Ky[77];Ky[78],Ky[79];Ky[80];Ky[81]}Ky[66]="Options"Ky[60]=Q()Ky[69]={}Ky[71]=K(16344348,{})x[Ky[60]]=Ky[59]Ky[68]="Default"Ky[70]="Callback"Ky[64]="MultiSelect"Ky[65]=true Ky[59]="AddDropdown"Ky[67]=x[Ky[60]]Ky[59]=Ky[55][Ky[59]]Ky[63]="Select Code"Ky[62]="Name"Ky[61]={[Ky[62]]=Ky[63];[Ky[64]]=Ky[65];[Ky[66]]=Ky[67],[Ky[68]]=Ky[69],[Ky[70]]=Ky[71]}Ky[68]="Callback"Ky[64]="Debounce"Ky[63]="Redeem Code Select"Ky[67]=R(16126031,{})Ky[62]="Name"Ky[65]=.5 Ky[69]=B(7413409,{Ky[60]})Ky[66]="Callback"Ky[59]=Ky[59](Ky[55],Ky[61])Ky[61]={[Ky[62]]=Ky[63];[Ky[64]]=Ky[65],[Ky[66]]=Ky[67]}Ky[65]=""Ky[64]="Description"Ky[62]="Name"Ky[66]="Debounce"Ky[63]="Redeem All Code"Ky[67]=.5 Ky[59]="AddButton"Ky[59]=Ky[55][Ky[59]]Ky[59]=Ky[59](Ky[55],Ky[61])Ky[72]=1 Ky[61]={[Ky[62]]=Ky[63],[Ky[64]]=Ky[65];[Ky[66]]=Ky[67];[Ky[68]]=Ky[69]}Ky[80]="layandikit12"Ky[59]="AddButton"Ky[59]=Ky[55][Ky[59]]Ky[59]=Ky[59](Ky[55],Ky[61])Ky[66]="Default"Ky[65]="Xóa Sương Mù"Ky[62]="Name"Ky[61]="Other"Ky[70]="_G"Ky[59]="AddSection"Ky[64]="Description"Ky[59]=Ky[55][Ky[59]]Ky[59]=Ky[59](Ky[55],Ky[61])Ky[59]="AddToggle"Ky[63]="Remove Fog"Ky[69]=D[Ky[70]]Ky[70]="Settings"Ky[59]=Ky[55][Ky[59]]Ky[68]=Ky[69][Ky[70]]Ky[69]="Fogg"Ky[70]="_G"Ky[77]="_G"Ky[67]=Ky[68][Ky[69]]Ky[68]="Callback"Ky[69]=K(7407779,{})Ky[61]={[Ky[62]]=Ky[63],[Ky[64]]=Ky[65],[Ky[66]]=Ky[67],[Ky[68]]=Ky[69]}Ky[65]="Đi Trên Nước"Ky[62]="Name"Ky[64]="Description"Ky[63]="Walk Water"Ky[66]="Default"Ky[59]=Ky[59](Ky[55],Ky[61])Ky[69]=D[Ky[70]]Ky[70]="Settings"Ky[59]="AddToggle"Ky[68]=Ky[69][Ky[70]]Ky[69]="Water"Ky[59]=Ky[55][Ky[59]]Ky[67]=Ky[68][Ky[69]]Ky[69]=K(11246185,{U})Ky[68]="Callback"Ky[70]=300 Ky[61]={[Ky[62]]=Ky[63];[Ky[64]]=Ky[65],[Ky[66]]=Ky[67],[Ky[68]]=Ky[69]}Ky[64]="Cog"Ky[59]=Ky[59](Ky[55],Ky[61])Ky[63]="Setting"Ky[61]="MakeTab"Ky[73]="Default"Ky[66]=""Ky[69]="Max"Ky[62]={Ky[63],Ky[64]}Ky[59]=x[Ky[26]]Ky[61]=Ky[59][Ky[61]]Ky[61]=Ky[61](Ky[59],Ky[62])Ky[68]=140 Ky[64]="Speed Tween"Ky[62]="Setting Farm"Ky[67]="Min"Ky[71]="Increment"Ky[59]="AddSection"Ky[63]="Name"Ky[59]=Ky[61][Ky[59]]Ky[59]=Ky[59](Ky[61],Ky[62])Ky[59]="AddSlider"Ky[59]=Ky[61][Ky[59]]Ky[76]=D[Ky[77]]Ky[65]="Description"Ky[77]="Settings"Ky[75]=Ky[76][Ky[77]]Ky[76]="SpeedTween"Ky[74]=Ky[75][Ky[76]]Ky[76]=K(12973762,{})Ky[75]="Callback"Ky[62]={[Ky[63]]=Ky[64],[Ky[65]]=Ky[66],[Ky[67]]=Ky[68],[Ky[69]]=Ky[70],[Ky[71]]=Ky[72],[Ky[73]]=Ky[74],[Ky[75]]=Ky[76]}Ky[63]="Name"Ky[66]=""Ky[71]="Increment"Ky[72]=1 Ky[59]=Ky[59](Ky[61],Ky[62])Ky[68]=3 Ky[73]="Default"Ky[70]=50 Ky[59]="AddSlider"Ky[77]="_G"Ky[69]="Max"Ky[76]=D[Ky[77]]Ky[64]="Distance Farm"Ky[65]="Description"Ky[77]="Settings"Ky[67]="Min"Ky[75]=Ky[76][Ky[77]]Ky[76]="DistanceFarm"Ky[74]=Ky[75][Ky[76]]Ky[59]=Ky[61][Ky[59]]Ky[75]="Callback"Ky[76]=K(15546986,{})Ky[79]="drip_mama"Ky[62]={[Ky[63]]=Ky[64],[Ky[65]]=Ky[66],[Ky[67]]=Ky[68],[Ky[69]]=Ky[70];[Ky[71]]=Ky[72],[Ky[73]]=Ky[74],[Ky[75]]=Ky[76]}Ky[59]=Ky[59](Ky[61],Ky[62])Ky[65]="Below"Ky[68]="Options"Ky[67]=""Ky[63]="Horizontal"Ky[73]="_G"Ky[64]="Circle"Ky[66]="Description"Ky[62]="Above"Ky[59]={Ky[62],Ky[63];Ky[64],Ky[65]}Ky[64]="Name"Ky[72]=D[Ky[73]]Ky[69]="Default"Ky[65]="Select Method Farm"Ky[73]="Settings"Ky[71]=Ky[72][Ky[73]]Ky[72]="MethodFarm"Ky[70]=Ky[71][Ky[72]]Ky[72]=B(7857671,{})Ky[62]="AddDropdown"Ky[71]="Callback"Ky[74]="_G"Ky[62]=Ky[61][Ky[62]]Ky[63]={[Ky[64]]=Ky[65];[Ky[66]]=Ky[67];[Ky[68]]=Ky[59],[Ky[69]]=Ky[70],[Ky[71]]=Ky[72]}Ky[70]="Default"Ky[66]="Gun"Ky[69]="Options"Ky[62]=Ky[62](Ky[61],Ky[63])Ky[65]="Fruit"Ky[73]=D[Ky[74]]Ky[64]="Sword"Ky[63]="Melee"Ky[62]={Ky[63];Ky[64],Ky[65],Ky[66]}Ky[68]="Chọn Vũ Khí"Ky[67]="Description"Ky[74]="Settings"Ky[66]="Select Weapon"Ky[72]=Ky[73][Ky[74]]Ky[65]="Name"Ky[73]="Weapon"Ky[71]=Ky[72][Ky[73]]Ky[72]="Callback"Ky[63]="AddDropdown"Ky[73]=u(16511910,{})Ky[64]={[Ky[65]]=Ky[66];[Ky[67]]=Ky[68];[Ky[69]]=Ky[62];[Ky[70]]=Ky[71];[Ky[72]]=Ky[73]}Ky[67]="Default"Ky[63]=Ky[61][Ky[63]]Ky[63]=Ky[63](Ky[61],Ky[64])Ky[68]=true Ky[65]=nil Ky[64]="_G"Ky[70]=O(3925924,{})Ky[66]="Fast Attack & Fast Fruits"Ky[63]=D[Ky[64]]Ky[64]="SelectWeapon"Ky[63][Ky[64]]=Ky[65]Ky[65]="task"Ky[64]=D[Ky[65]]Ky[65]="spawn"Ky[63]=Ky[64][Ky[65]]Ky[65]=h(12242627,{p})Ky[69]="Callback"Ky[64]=Ky[63](Ky[65])Ky[65]="Name"Ky[63]="AddToggle"Ky[73]="_G"Ky[63]=Ky[61][Ky[63]]Ky[64]={[Ky[65]]=Ky[66];[Ky[67]]=Ky[68],[Ky[69]]=Ky[70]}Ky[67]="Description"Ky[66]="Bring Mob"Ky[63]=Ky[63](Ky[61],Ky[64])Ky[63]="AddToggle"Ky[72]=D[Ky[73]]Ky[69]="Default"Ky[65]="Name"Ky[73]="Settings"Ky[71]=Ky[72][Ky[73]]Ky[68]="Gom Quái"Ky[72]="BringMob"Ky[70]=Ky[71][Ky[72]]Ky[72]=h(1388962,{})Ky[75]="Death_King"Ky[63]=Ky[61][Ky[63]]Ky[71]="Callback"Ky[73]="_G"Ky[64]={[Ky[65]]=Ky[66],[Ky[67]]=Ky[68],[Ky[69]]=Ky[70],[Ky[71]]=Ky[72]}Ky[67]="Description"Ky[66]="Auto Active Race V3"Ky[63]=Ky[63](Ky[61],Ky[64])Ky[65]="Name"Ky[77]="TheGreateAced"Ky[68]="Bật Tộc V3"Ky[69]="Default"Ky[72]=D[Ky[73]]Ky[73]="Settings"Ky[71]=Ky[72][Ky[73]]Ky[72]="Active"Ky[73]="_G"Ky[63]="AddToggle"Ky[70]=Ky[71][Ky[72]]Ky[71]="Callback"Ky[72]=O(8514590,{})Ky[63]=Ky[61][Ky[63]]Ky[64]={[Ky[65]]=Ky[66],[Ky[67]]=Ky[68];[Ky[69]]=Ky[70],[Ky[71]]=Ky[72]}Ky[69]="Default"Ky[65]=K(2712632,{})Ky[68]="Bật Tộc V4"Ky[63]=Ky[63](Ky[61],Ky[64])Ky[66]="Auto Active Race V4"Ky[64]="spawn"Ky[63]=D[Ky[64]]Ky[64]=Ky[63](Ky[65])Ky[67]="Description"Ky[65]="Name"Ky[72]=D[Ky[73]]Ky[73]="Settings"Ky[71]=Ky[72][Ky[73]]Ky[72]="ActiveV4"Ky[70]=Ky[71][Ky[72]]Ky[74]="arlthmetic"Ky[71]="Callback"Ky[81]="Hingoi"Ky[72]=R(16434891,{})Ky[63]="AddToggle"Ky[63]=Ky[61][Ky[63]]Ky[64]={[Ky[65]]=Ky[66];[Ky[67]]=Ky[68],[Ky[69]]=Ky[70],[Ky[71]]=Ky[72]}Ky[63]=Ky[63](Ky[61],Ky[64])Ky[64]="spawn"Ky[66]="Hop Server After 30 Minutes"Ky[76]="Lunoven"Ky[63]=D[Ky[64]]Ky[65]=B(4584063,{a,M})Ky[64]=Ky[63](Ky[65])Ky[64]="Setting Misc"Ky[78]="rip_fud"Ky[67]="Description"Ky[68]="Đổi Server Sau 30 Phút"Ky[69]="Default"Ky[63]="AddSection"Ky[65]="Name"Ky[63]=Ky[61][Ky[63]]Ky[73]="_G"Ky[63]=Ky[63](Ky[61],Ky[64])Ky[72]=D[Ky[73]]Ky[73]="Settings"Ky[71]=Ky[72][Ky[73]]Ky[72]="HopAfter"Ky[63]="AddToggle"Ky[70]=Ky[71][Ky[72]]Ky[71]="Callback"Ky[72]=B(12346251,{})Ky[64]={[Ky[65]]=Ky[66],[Ky[67]]=Ky[68];[Ky[69]]=Ky[70];[Ky[71]]=Ky[72]}Ky[65]=u(12702602,{})Ky[69]="Daigrock"Ky[63]=Ky[61][Ky[63]]Ky[68]="wenlocktoad"Ky[63]=Ky[63](Ky[61],Ky[64])Ky[64]="spawn"Ky[63]=D[Ky[64]]Ky[67]="Polkster"Ky[64]=Ky[63](Ky[65])Ky[73]="Azarth"Ky[70]="toilamvidamme"Ky[65]="rip_indra"Ky[66]="Axiore"Ky[72]="Uzoth"Ky[64]="my_game43"Ky[71]="oofficialnoobie"Ky[63]={Ky[64],Ky[65];Ky[66],Ky[67],Ky[68];Ky[69];Ky[70],Ky[71],Ky[72],Ky[73],Ky[74],Ky[75];Ky[76],Ky[77];Ky[78];Ky[79];Ky[80];Ky[81]}Ky[68]="Description"Ky[74]="_G"Ky[70]="Default"Ky[69]="Đổi Server Nếu Admin Join"Ky[64]="AdminName"Ky[67]="Hop Server If Admin Join"Ky[66]="Name"Ky[77]="_G"D[Ky[64]]=Ky[63]Ky[73]=D[Ky[74]]Ky[74]="Settings"Ky[72]=Ky[73][Ky[74]]Ky[73]="HopAdminJoin"Ky[71]=Ky[72][Ky[73]]Ky[73]=R(5151935,{})Ky[72]="Callback"Ky[65]={[Ky[66]]=Ky[67],[Ky[68]]=Ky[69],[Ky[70]]=Ky[71];[Ky[72]]=Ky[73]}Ky[69]="Description"Ky[64]="AddToggle"Ky[66]=u(12822396,{})Ky[64]=Ky[61][Ky[64]]Ky[68]=""Ky[64]=Ky[64](Ky[61],Ky[65])Ky[71]="Default"Ky[65]="spawn"Ky[64]=D[Ky[65]]Ky[65]=Ky[64](Ky[66])Ky[64]=x[Ky[26]]Ky[70]="Cày Cấp"Ky[67]="Main Farm"Ky[75]="_G"Ky[66]={Ky[67];Ky[68]}Ky[67]="Name"Ky[65]="MakeTab"Ky[65]=Ky[64][Ky[65]]Ky[68]="Auto Farm Max Level"Ky[65]=Ky[65](Ky[64],Ky[66])Ky[66]="Main Farm"Ky[64]="AddSection"Ky[64]=Ky[65][Ky[64]]Ky[64]=Ky[64](Ky[65],Ky[66])Ky[74]=D[Ky[75]]Ky[75]="Settings"Ky[73]=Ky[74][Ky[75]]Ky[74]="StartFarmNek"Ky[72]=Ky[73][Ky[74]]Ky[64]="AddToggle"Ky[74]=K(2929461,{})Ky[73]="Callback"Ky[64]=Ky[65][Ky[64]]Ky[66]={[Ky[67]]=Ky[68],[Ky[69]]=Ky[70],[Ky[71]]=Ky[72];[Ky[73]]=Ky[74]}Ky[64]=Ky[64](Ky[65],Ky[66])Ky[70]="Auto Farm Near Mob"Ky[67]=f(8515542,{V;H,A})Ky[64]=Q()Ky[66]=R(13702511,{V;H,A})x[Ky[64]]=Ky[66]Ky[72]="Cày Quái Gần"Ky[68]="spawn"Ky[66]=Q()x[Ky[66]]=Ky[67]Ky[67]=D[Ky[68]]Ky[69]=R(14768773,{Ky[10]})Ky[68]=Ky[67](Ky[69])Ky[69]=K(10266430,{Ky[9],V;Ny;Ky[64]})Ky[68]="spawn"Ky[73]="Default"Ky[71]="Description"Ky[67]=D[Ky[68]]Ky[68]=Ky[67](Ky[69])Ky[69]="Name"Ky[76]=D[Ky[77]]Ky[77]="Settings"Ky[75]=Ky[76][Ky[77]]Ky[76]="NearMob"Ky[74]=Ky[75][Ky[76]]Ky[76]=B(2198154,{})Ky[67]="AddToggle"Ky[77]="_G"Ky[75]="Callback"Ky[67]=Ky[65][Ky[67]]Ky[68]={[Ky[69]]=Ky[70],[Ky[71]]=Ky[72],[Ky[73]]=Ky[74],[Ky[75]]=Ky[76]}Ky[73]="Default"Ky[70]="Auto Farm Bone"Ky[71]="Description"Ky[67]=Ky[67](Ky[65],Ky[68])Ky[69]=u(15911147,{V,A;Ky[9],Ky[66]})Ky[72]="Cày Xương"Ky[68]="spawn"Ky[67]=D[Ky[68]]Ky[68]=Ky[67](Ky[69])Ky[76]=D[Ky[77]]Ky[77]="Settings"Ky[69]="Name"Ky[75]=Ky[76][Ky[77]]Ky[76]="StartBoneNek"Ky[74]=Ky[75][Ky[76]]Ky[76]=R(4613772,{})Ky[67]="AddToggle"Ky[79]="_G"Ky[81]="_G"Ky[75]="Callback"Ky[67]=Ky[65][Ky[67]]Ky[68]={[Ky[69]]=Ky[70],[Ky[71]]=Ky[72];[Ky[73]]=Ky[74],[Ky[75]]=Ky[76]}Ky[67]=Ky[67](Ky[65],Ky[68])Ky[72]="Soul Reaper"Ky[70]="Demonic Soul"Ky[73]="Default"Ky[71]="Posessed Mummy"Ky[68]="Reborn Skeleton"Ky[69]="Living Zombie"Ky[67]={Ky[68],Ky[69],Ky[70],Ky[71];Ky[72]}Ky[68]=Q()Ky[70]="CFrame"x[Ky[68]]=Ky[67]Ky[69]=D[Ky[70]]Ky[70]="new"Ky[71]=172.13984680176 Ky[67]=Ky[69][Ky[70]]Ky[72]=6076.9858398438 Ky[70]=-9517.6572265625 Ky[69]=Ky[67](Ky[70],Ky[71],Ky[72])Ky[70]="spawn"Ky[67]="BonePos"D[Ky[67]]=Ky[69]Ky[77]="_G"Ky[72]="Auto Random Bone"Ky[71]=W(16316397,{Ky[9];V,Ky[68],Ky[64]})Ky[67]=D[Ky[70]]Ky[70]=Ky[67](Ky[71])Ky[71]="Name"Ky[76]=D[Ky[77]]Ky[77]="Settings"Ky[75]=Ky[76][Ky[77]]Ky[76]="RanBone"Ky[74]=Ky[75][Ky[76]]Ky[67]="AddToggle"Ky[67]=Ky[65][Ky[67]]Ky[75]="Callback"Ky[76]=O(6094596,{})Ky[70]={[Ky[71]]=Ky[72];[Ky[73]]=Ky[74];[Ky[75]]=Ky[76]}Ky[67]=Ky[67](Ky[65],Ky[70])Ky[70]="spawn"Ky[71]=h(13633522,{})Ky[67]=D[Ky[70]]Ky[70]=Ky[67](Ky[71])Ky[73]="Description"Ky[71]="Name"Ky[72]="Auto Farm All Cake Island"Ky[74]="Cày Đảo Bánh"Ky[78]=D[Ky[79]]Ky[75]="Default"Ky[79]="Settings"Ky[77]=Ky[78][Ky[79]]Ky[78]="StartCakeNek"Ky[76]=Ky[77][Ky[78]]Ky[78]=R(14039090,{})Ky[67]="AddToggle"Ky[77]="Callback"Ky[70]={[Ky[71]]=Ky[72],[Ky[73]]=Ky[74],[Ky[75]]=Ky[76],[Ky[77]]=Ky[78]}Ky[71]="Cake Guard"Ky[67]=Ky[65][Ky[67]]Ky[72]="Baking Staff"Ky[73]="Head Baker"Ky[74]=-12030.903320313 Ky[67]=Ky[67](Ky[65],Ky[70])Ky[70]="Cookie Crafter"Ky[67]={Ky[70],Ky[71];Ky[72],Ky[73]}Ky[70]=Q()Ky[79]="_G"x[Ky[70]]=Ky[67]Ky[72]="CFrame"Ky[71]=D[Ky[72]]Ky[72]="new"Ky[67]=Ky[71][Ky[72]]Ky[73]=37.833221435547 Ky[72]=-2026.4782714844 Ky[71]=Ky[67](Ky[72],Ky[73],Ky[74])Ky[75]="Default"Ky[72]="spawn"Ky[67]=Q()Ky[74]="Spawn Cake Prince"Ky[73]=K(4030691,{A,H,U,Ky[9];Ky[67],V;Ky[70];Ky[64]})x[Ky[67]]=Ky[71]Ky[71]=D[Ky[72]]Ky[72]=Ky[71](Ky[73])Ky[73]="Name"Ky[78]=D[Ky[79]]Ky[79]="Settings"Ky[77]=Ky[78][Ky[79]]Ky[78]="SpawnCakePrince"Ky[76]=Ky[77][Ky[78]]Ky[77]="Callback"Ky[71]="AddToggle"Ky[78]=O(2317658,{})Ky[71]=Ky[65][Ky[71]]Ky[72]={[Ky[73]]=Ky[74];[Ky[75]]=Ky[76];[Ky[77]]=Ky[78]}Ky[71]=Ky[71](Ky[65],Ky[72])Ky[80]=D[Ky[81]]Ky[76]="Nhận Nhiệm Vụ Cày Xương/Đảo Bánh"Ky[75]="Description"Ky[77]="Default"Ky[81]="Settings"Ky[73]="Name"Ky[79]=Ky[80][Ky[81]]Ky[80]="Quest"Ky[78]=Ky[79][Ky[80]]Ky[79]="Callback"Ky[80]=u(4967643,{})Ky[71]="AddToggle"Ky[71]=Ky[65][Ky[71]]Ky[74]="Accept Quest Farm Bone/Cake Prince"Ky[72]={[Ky[73]]=Ky[74];[Ky[75]]=Ky[76],[Ky[77]]=Ky[78];[Ky[79]]=Ky[80]}Ky[71]=Ky[71](Ky[65],Ky[72])Ky[72]="Farm Misc Sea"Ky[71]="AddSection"Ky[71]=Ky[65][Ky[71]]Ky[71]=Ky[71](Ky[65],Ky[72])Ky[72]="World2"Ky[71]=D[Ky[72]]I=Ky[71]and 11452278 or 7373373 end else oy,ty=ly(Gy,oy)I=oy and 9731542 or 145059 end end end end else if I<15667361 then if I<15647816 then if I<15642719 then if I<15637707 then if I<15636116 then s=nil I=4896838 S=nil else J="_G"n=D[J]J="ChangeBuff"I=n[J]I=I and 3469339 or 2885322 end else if I<15638788 then I=10705046 else j="UsedCup"r=J[j]j=false I=r==j I=I and 3184487 or 11034452 end end else if I<15646079 then if I<15644750 then J=s P="Humanoid"k="FindFirstChild"C=I k=S[k]k=k(S,P)I=k and 1127157 or 13707716 Y=k else I=3022990 Ky[102]="getfenv"Ky[101]=D[Ky[102]]Ky[99]=Ky[101]end else J=G[1]r=not J I=r and 5074220 or 11731911 n=r end end else if I<15656749 then if I<15654066 then if I<15651099 then I=8599345 else I=425602 end else I=P Y=k I=15124793 end else if I<15662360 then if I<15657839 then g="Position"H="HumanoidRootPart"b=S[H]H="Position"E=b[H]H=x[l[1]]b=H[g]e=E-b E="Magnitude"I=12188569 d=e[E]e=400 P=d<=e k=P else j="BonePos"I=x[l[1]]s="_G"r=D[j]J=I(r)J="UnEquipWeapon"I=D[J]j=D[s]s="SelectWeapon"r=j[s]J=I(r)I=10024603 end else S=nil J=nil I=15956021 end end end else if I<15695797 then if I<15682842 then if I<15671775 then if I<15670448 then Ky[87]="Royal Soldier"Ky[96]=5592.1845703125 Ky[90]="Mon"Ky[93]="NameMon"D[Ky[90]]=Ky[87]Ky[95]="CFrame"Ky[91]="LevelQuest"Ky[90]=2 Ky[98]=851.41955566406 D[Ky[91]]=Ky[90]Ky[97]=1354.1031494141 I=15652541 Ky[91]="SkyExp2Quest"Ky[92]="NameQuest"D[Ky[92]]=Ky[91]Ky[92]="Royal Soldier"D[Ky[93]]=Ky[92]Ky[94]=D[Ky[95]]Ky[95]="new"Ky[93]=Ky[94][Ky[95]]Ky[95]=-7027.2954101563 Ky[94]=Ky[93](Ky[95],Ky[96],Ky[97])Ky[96]="CFrame"Ky[93]="CFrameQuest"Ky[97]=5570.5678710938 D[Ky[93]]=Ky[94]Ky[95]=D[Ky[96]]Ky[96]="new"Ky[93]=Ky[95][Ky[96]]Ky[96]=-7100.505859375 Ky[95]=Ky[93](Ky[96],Ky[97],Ky[98])Ky[93]="CFrameMon"D[Ky[93]]=Ky[95]else I=15010825 end else if I<15675439 then I=D["FGVmGp23V48p"]n={}else H="Team"b=C[H]d=I H="Name"E=b[H]b="Marines"e=E~=b I=e and 4975313 or 14301133 P=e end end else if I<15687905 then if I<15687837 then s=S I=Y I=13990733 else I=F I=E and 2616112 or 4862984 end else Ky[75]="Shanda"Ky[84]=5469.4384765625 Ky[81]="NameMon"Ky[79]="LevelQuest"Ky[78]="Mon"Ky[86]=1825.6931152344 D[Ky[78]]=Ky[75]Ky[83]="CFrame"Ky[78]=2 D[Ky[79]]=Ky[78]Ky[80]="NameQuest"Ky[79]="SkyExp1Quest"D[Ky[80]]=Ky[79]Ky[80]="Shanda"Ky[85]=2091.9829101563 D[Ky[81]]=Ky[80]Ky[82]=D[Ky[83]]Ky[83]="new"Ky[81]=Ky[82][Ky[83]]Ky[83]=-5951.7973632813 Ky[82]=Ky[81](Ky[83],Ky[84],Ky[85])Ky[81]="CFrameQuest"Ky[85]=5516.8115234375 Ky[84]="CFrame"D[Ky[81]]=Ky[82]Ky[83]=D[Ky[84]]I=15652541 Ky[84]="new"Ky[81]=Ky[83][Ky[84]]Ky[84]=-6037.6328125 Ky[83]=Ky[81](Ky[84],Ky[85],Ky[86])Ky[81]="CFrameMon"D[Ky[81]]=Ky[83]end end else if I<15727678 then if I<15715864 then if I<15709410 then I=4557747 Ky[2]=jy==cy Ry=Ky[2]else I=7005344 end else I=3119465 g="Humanoid"H=Y[g]g="Health"b=H[g]H=0 E=b>H d=E end else if I<15730013 then if I<15728554 then I=3793145 else P="FloorPresent"C=k d="MaxFloor"D[P]=C P=Y D[d]=P I=2601610 end else j=S I=Y I=3163293 end end end end end end end else if I<16283796 then if I<16048743 then if I<15894489 then if I<15830501 then if I<15767469 then if I<15750205 then if I<15746212 then if I<15744414 then n="_G"J=G[1]I=D[n]n="AimbotCamera"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="AimbotCam"I[n]=r n="SaveSettings"I=D[n]n=I()J=nil I=D["sP7pz9xcODzs50"]n={}else n="pcall"J=B(3969975,{l[1]})I=D[n]n=I(J)I=14809873 end else if I<15747644 then Ky[15]="MyLevel"Ky[14]=D[Ky[15]]Ky[12]=I Ky[15]=150 Ky[13]=Ky[14]>=Ky[15]I=Ky[13]and 6016812 or 9577626 Ky[9]=Ky[13]else n={}I=D["UKA2BrhNf0XUp"]end end else if I<15764038 then if I<15755977 then J="_G"n=D[J]J="QuestAccept"I=n[J]I=I and 6483064 or 10455811 else I=J and 5465226 or 11225707 end else I=S and 9576499 or 1541335 s=j end end else if I<15827719 then if I<15815263 then if I<15796584 then I=J and 12335209 or 5431218 else g=106.22871398926 z=-123.2681350708 F=-123 E="task"e=D[E]H="CFrame"E="wait"j=e[E]E=.3 e=j(E)j=x[l[6]]b=D[H]H="new"E=b[H]H=-6498.7036132813 b={E(H,g,z)}e=j(o(b))g="Vector3"H=D[g]g="new"b=H[g]g=-6498 z=106 H=b(g,z,F)z="Position"g=x[l[1]]b=g[z]E=H-b b="Magnitude"e=E[b]E=5 j=e<=E I=j and 9682131 or 10182406 end else if I<15825649 then J="Update"I=x[l[1]]r="Status Moon:"j="1 / 7"J=I[J]J=J(I,r,j)I=14424936 else d="v"Y=I P=D[d]d="Parent"k=P[d]C=not k I=C and 15687813 or 11979194 S=C end end else if I<15829119 then if I<15828115 then Ky[30]=I Ky[33]="MyLevel"Ky[32]=D[Ky[33]]Ky[33]=210 Ky[31]=Ky[32]>=Ky[33]Ky[27]=Ky[31]I=Ky[31]and 16509865 or 8616299 else Y=C I=k I=7817097 end else Ky[309]="MyLevel"Ky[308]=D[Ky[309]]Ky[309]=1899 Ky[307]=Ky[308]<=Ky[309]I=12097295 Ky[303]=Ky[307]end end end else if I<15868194 then if I<15849980 then if I<15843898 then if I<15831309 then I=5588492 else S=j P="Button"k="FindFirstChild"k=Y[k]k=k(Y,P)C=k I=k and 5253089 or 9254254 end else if I<15847238 then I=Ky[2]my=Ky[1]I=7169322 else I=2569937 Ky[112]=x[Ky[98]]Ky[114]="Locations"Ky[113]=Ky[112](Ky[106],Ky[114])Ky[110]=Ky[113]end end else if I<15867584 then if I<15859497 then I=4680543 else I=j I=J and 12771856 or 15999565 end else I=Y and 434435 or 183022 end end else if I<15886187 then if I<15882046 then if I<15874798 then E="Transparency"e=j[E]E=0 d=e==E k=d I=9231452 else d="Thunder God"Y="Shanda"k="Royal Soldier"P="Wysper"C="Royal Squad"S={Y,C,k;P,d}e=1824.1541748047 P="CFrame"Y="MobMaterialFarm"b=313.77899169922 D[Y]=S k=D[P]P="new"C=k[P]E=1094.0806884766 P=-6054.9614257813 I=8810732 d=5515.2236328125 k=C(P,d,e)e=5591.46875 d="CFrame"P=D[d]d="new"C=P[d]d=-6917.9497070313 P=C(d,e,E)e="CFrame"d=D[e]e="new"C=d[e]e=-7233.12109375 E=5648.9892578125 d={C(e,E,b)}Y={k;P;o(d)}C="PosMobMaterial"D[C]=Y end else r="Arctic Warrior"j="Snow Lurker"n="GetMobAlive"s="Awakened Ice Admiral"J={r;j;s}I=D[n]n=I(J)I="v"J="v"D[I]=n I=D[J]I=I and 16545690 or 15271034 end else if I<15893031 then if I<15888775 then I=12305438 b=nil else I=16141922 Jy=x[ny]Dy=Jy end else k="Defense"C=S==k I=C and 12460747 or 6527149 end end end end else if I<15960113 then if I<15919340 then if I<15918197 then if I<15913172 then if I<15908679 then Ky[60]="Flamingo Mansion"Ky[62]="Green Zone"Ky[63]="Factory"Ky[64]="Colossuim"Ky[57]="The Cafe"Ky[58]="Frist Spot"Ky[70]="Forgotten Island"Ky[71]="Ussop Island"Ky[72]="Mini Sky Island"Ky[66]="Two Snow Mountain"Ky[69]="Ice Castle"Ky[61]="Flamingo Room"Ky[59]="Dark Area"Ky[68]="Cursed Ship"Ky[67]="Punk Hazard"Ky[65]="Zombie Island"I=15632798 Ky[56]={Ky[57],Ky[58];Ky[59];Ky[60];Ky[61];Ky[62],Ky[63];Ky[64],Ky[65],Ky[66];Ky[67],Ky[68];Ky[69],Ky[70];Ky[71];Ky[72]}Ky[57]="IslandList"D[Ky[57]]=Ky[56]else I=8186367 end else if I<15915947 then s="Remotes"j=x[l[3]]r=j[s]j="CommF_"I=r[j]s="GetCup"r="InvokeServer"j="ProQuestProgress"r=I[r]r=r(I,j,s)j=1 r="wait"I=D[r]r=I(j)I=14253898 else J="_G"I=D[J]s="_G"J="AutoElitehunter"r=false I[J]=r J="StopTween"I=D[J]j=D[s]s="AutoElitehunter"r=j[s]J=I(r)r="_G"J=D[r]r="HopFarmSword"I=J[r]I=I and 12982912 or 874859 end end else if I<15919008 then if I<15918757 then I=D["9HieUk3UEH9TRl"]n={}else I=D["fCGaoAixsCg0"]n={}end else I=x[l[1]]s="QUANTITY"j=x[l[2]]n="GetItems"n=I[n]r=j[s]n=n(I,r)r=n n="pairs"I=D[n]S={I(r)}j=S[2]I=13777592 s=S[3]n=S[1]S=n end end else if I<15941655 then if I<15930818 then if I<15921919 then Y="Team"s="_G"j=D[s]I=nil J=I s="DistanceAimbot"r=j[s]j=2500 S=x[l[2]]n=r or j r=n s=S[Y]S="Name"j=s[S]s="Marines"n=j==s I=n and 12632179 or 7027085 else J="error"I=D[J]j=0 r=x[l[8]]J=I(r,j)I=14518885 end else if I<15938822 then Ky[4]=I Ky[7]="package"Ky[6]=D[Ky[7]]Ky[5]=Ky[6]~=p Ky[3]=Ky[5]I=Ky[5]and 8851037 or 6989874 else I=10141732 end end else if I<15955288 then if I<15949161 then I=14462915 S=nil s=nil else I=k I=14017424 S=C end else s,S=r(j,s)I=s and 2947587 or 10325462 end end end else if I<15996506 then if I<15979360 then if I<15973455 then if I<15973020 then I=3214252 else Ky[324]=389.971039 Ky[315]="Musketeer Pirate"Ky[320]="NameQuest"Ky[328]=.996196866 Ky[332]=-0.996196866 Ky[321]="NameMon"Ky[319]="LevelQuest"Ky[318]="Mon"Ky[329]=0 Ky[323]="CFrame"D[Ky[318]]=Ky[315]Ky[327]=0 Ky[318]=2 D[Ky[319]]=Ky[318]Ky[325]=-9902.01953 Ky[334]=-0.0871315002 Ky[319]="DeepForestIsland2"D[Ky[320]]=Ky[319]Ky[320]="Musketeer Pirate"Ky[333]=0 Ky[326]=-0.0871315002 D[Ky[321]]=Ky[320]Ky[331]=0 Ky[330]=1 Ky[322]=D[Ky[323]]I=7654952 Ky[323]="new"Ky[321]=Ky[322][Ky[323]]Ky[323]=-12680.3818 Ky[322]=Ky[321](Ky[323],Ky[324],Ky[325],Ky[326],Ky[327],Ky[328],Ky[329],Ky[330],Ky[331],Ky[332],Ky[333],Ky[334])Ky[324]="CFrame"Ky[321]="CFrameQuest"Ky[326]=-9859.177734375 D[Ky[321]]=Ky[322]Ky[323]=D[Ky[324]]Ky[324]="new"Ky[325]=391.54565429688 Ky[321]=Ky[323][Ky[324]]Ky[324]=-13457.904296875 Ky[323]=Ky[321](Ky[324],Ky[325],Ky[326])Ky[321]="CFrameMon"D[Ky[321]]=Ky[323]end else if I<15979103 then I=n and 56080 or 9995055 else n="writefile"I=D[n]j=x[l[2]]n=I(j,r)I=9884434 end end else if I<15989348 then if I<15984619 then b="Visible"e=I E=k[b]I=E and 8698897 or 281327 d=E else n={}I=D["Iuxjbb0L8hAaAX"]end else I=e I=j and 1699088 or 7887400 end end else if I<16017411 then if I<16009153 then if I<16004699 then I=12509942 else n="pcall"I=D[n]J=u(9892699,{l[1]})n=I(J)I=D["vJwZGHgeJE0dV"]n={}end else b="Humanoid"e=I E="FindFirstChild"E=k[E]E=E(k,b)d=E I=E and 15471974 or 9265394 end else if I<16046686 then if I<16032557 then I=x[l[1]]J=x[l[2]]n="FireServer"n=I[n]n=n(I,J)n={}I=D["pJ9tnRcEdTLT"]else k="StateFishing"C=D[k]S=I k="StartCasting"Y=C==k I=Y and 4331559 or 14655893 s=Y end else j="State"r="RodFishing"J=D[r]r="GetAttribute"Y="StateFishing"r=J[r]r=r(J,j)j=I J="StateFishing"D[J]=r S=D[Y]Y="ReeledIn"s=S==Y J=s I=s and 5360156 or 16046565 end end end end end else if I<16158450 then if I<16094249 then if I<16073610 then if I<16062509 then if I<16049050 then if I<16048985 then I=Ky[198]I=Ky[195]and 4507509 or 2374488 else Ny=1 w=I v=y[Ny]Ny=false A=v==Ny Iy=A I=A and 3482527 or 11391696 end else if I<16052563 then H="tick"b=D[H]H=b()b=4 n=H%b H=1 b=n n=b<H I=n and 4302 or 11608314 else I=x[l[1]]n=I()I=13466297 end end else if I<16066050 then if I<16064142 then I=16668975 else Y="ClickDetector"I="IsA"s=r I=S[I]I=I(S,Y)I=I and 11751313 or 1840619 end else j=S I=Y I=9678896 end end else if I<16089528 then if I<16086510 then if I<16086010 then S,Y=j(s,S)I=S and 4834661 or 14504631 else s=x[l[1]]Y="Saishi"S=s(Y)j=not S J=j I=6593699 end else if I<16087570 then I=9725165 else Ky[141]="MyLevel"Ky[138]=I Ky[140]=D[Ky[141]]Ky[141]=900 Ky[139]=Ky[140]>=Ky[141]Ky[135]=Ky[139]I=Ky[139]and 6981670 or 1121295 end end else if I<16092882 then if I<16091175 then n={n}I=D["ugb4kP7hcrI3n"]else j="WaitForChild"I=x[l[1]]S="Humanoid"s="HumanoidRootPart"r="Backpack"J=G[1]n="WaitForChild"n=I[n]n=n(I,r)x[l[2]]=n r=J j=J[j]I=J x[l[3]]=I x[l[4]]=r j=j(J,s)s="WaitForChild"s=J[s]x[l[5]]=j I=D["zzYX82H5GsAb"]s=s(J,S)J=nil n={}x[l[6]]=s end else I=J and 2588200 or 12632181 end end end else if I<16126876 then if I<16120569 then if I<16111606 then if I<16095369 then k="syn"C=D[k]I=3494645 k="request"Y=C[k]s=Y else Ky[39]="MyLevel"Ky[38]=D[Ky[39]]I=13886683 Ky[39]=274 Ky[37]=Ky[38]<=Ky[39]Ky[33]=Ky[37]end else if I<16115024 then C="Humanoid"Y=J[C]C="Health"S=Y[C]Y=0 I=512953 s=S>Y r=s else I=x[l[3]]P="GetFloor"k=D[P]P="EntranceTeleporter"C=k[P]k="Root"Y=C[k]C="CFrame"S=Y[C]s=I(S)I=8297469 end end else if I<16126592 then if I<16125958 then I=3056794 else S="_G"n="ipairs"I=D[n]s=D[S]S="SelectCode"j=s[S]s={I(j)}r=s[3]J=s[2]I=5701940 n=s[1]j=n end else P=d I=e I=869480 end end else if I<16143212 then if I<16139049 then if I<16137915 then d="table"P=D[d]d="find"S=j e="Name"k=P[d]d=Y[e]P=k(J,d)I=P and 439774 or 13896271 C=P else d=I P=k I=k and 6917909 or 5389283 end else I=xy ry="table"Qy="math"Jy=D[Qy]Qy="random"xy=Jy[Qy]Jy=Q()x[Jy]=xy uy="table"Qy=D[ry]ry="concat"xy=Qy[ry]ry=I sy=D[uy]cy=I I=sy and 5100117 or 6178973 jy=sy end else if I<16150415 then if I<16145211 then n="ipairs"I=D[n]j=x[l[1]]S="GetDescendants"S=j[S]s={S(j)}j={I(o(s))}n=j[1]J=j[2]r=j[3]I=1786548 j=n else I=C I=Y and 10206854 or 16616680 end else n="pcall"J=K(11129383,{})I=D[n]n=I(J)n={}I=D["gCIbXvqcO3Aqk"]end end end end else if I<16211810 then if I<16182434 then if I<16164802 then if I<16162303 then if I<16162011 then I=x[l[1]]s=19.3275260925 j="CFrame"r=D[j]j="new"J=r[j]S=-11666.897460938 j=-1884.7747802734 r={J(j,s,S)}n=I(o(r))I=12007480 else J=G[1]n="_G"r=J I=D[n]n="AutoGetFruit"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="GetFruitM"r=J I[n]=r n="SaveSettings"I=D[n]n=I()I=D["KeGW7SKmnlSz"]J=nil n={}end else if I<16163758 then n=S I=13543691 else j="KilledShanks"r=J[j]j=false I=r==j I=I and 7992994 or 14512958 end end else if I<16176921 then if I<16170795 then s="task"j=D[s]s="wait"I=j[s]s=.2 Y="_G"j=I(s)j="KillMobAlive"I=D[j]S=D[Y]Y="Auto_Saber"C="Humanoid"s=S[Y]j=I(r,s)Y=r[C]C="Health"S=Y[C]Y=0 s=S<=Y j=s I=s and 16728257 or 6326740 else I=n and 4838891 or 8965786 end else I=x[l[1]]s=1682.8092041016 S=-7190.9853515625 j="CFrame"r=D[j]j="new"J=r[j]j=2681.2736816406 r={J(j,s,S)}n=I(o(r))I=12007480 end end else if I<16191163 then if I<16187157 then if I<16184519 then b="Icon"Y="Notifier"k="Notification"E=10 H="rbxassetid://89532376213199"S=D[Y]Y="new"P="Content"e="Duration"d="Done Haki Rainbow"C="Title"I=S[Y]Y={[C]=k;[P]=d,[e]=E;[b]=H}S=I(Y)S="wait"Y=1 I=D[S]S=I(Y)S="_G"I=D[S]Y=false S="Auto_Rainbow_Haki"I[S]=Y I=205947 else n="_G"I=D[n]n="TapKichHaiTac"J=G[1]r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="Piraid"I[n]=r n="SaveSettings"J=nil s="_G"I=D[n]n=I()n="StopTween"I=D[n]j=D[s]s="TapKichHaiTac"r=j[s]n=I(r)I=D["ujHJELhJzBM6"]n={}end else I=x[l[1]]s="getjob"n="InvokeServer"S="InvokeServer"J="teleport"n=I[n]r=x[l[1]]S=r[S]j={S(r,s)}n=n(I,J,o(j))I=D["JonpxCqIWLff"]n={}end else if I<16209434 then if I<16204034 then S=nil I=1706203 s=nil else Ky[381]="MyLevel"Ky[378]=I Ky[380]=D[Ky[381]]Ky[381]=2225 Ky[379]=Ky[380]>=Ky[381]Ky[375]=Ky[379]I=Ky[379]and 3022096 or 7217267 end else Ky[57]="World2"Ky[56]=D[Ky[57]]I=Ky[56]and 15906286 or 8672238 end end end else if I<16249261 then if I<16234293 then if I<16221376 then if I<16215145 then n={}I=D["DErJwxvAZjkC"]else n={}I=D["9UKLoRJr5jnOel"]end else if I<16227783 then b="_G"e=I E=k[b]I=E and 7526386 or 6642430 d=E else e="Cancel"j=x[s]e=j[e]e=e(j)I=7243132 end end else if I<16241255 then if I<16239829 then Ky[235]="MyLevel"Ky[234]=D[Ky[235]]Ky[235]=1450 Ky[231]=Ky[234]>=Ky[235]I=Ky[231]and 1760220 or 6121480 else e=b I=H I=b and 6576644 or 15070782 end else s="CFrame"I=x[l[2]]J="CFrame"Y=-3093.75 j=D[s]S=322.53 s="new"r=j[s]P="Map"s=-5016.93 j=r(s,S,Y)I[J]=j r=.1 J="wait"I=D[J]J=I(r)J="fireclickdetector"I=D[J]k=x[l[3]]C=k[P]k="Boat Castle"Y=C[k]C="RaidSummon2"S=Y[C]Y="Button"s=S[Y]S="Main"j=s[S]s="ClickDetector"r=j[s]J=I(r)I=9725165 end end else if I<16258901 then if I<16255173 then if I<16252641 then n="World3"I=D[n]I=I and 2946236 or 4281786 else r="_G"J=D[r]r="ChonDao"n=J[r]J="Cake Island"I=n==J I=I and 16161498 or 3232399 end else I=e I=d and 5480791 or 962400 end else if I<16280022 then if I<16275099 then I=j and 2307479 or 7821891 else p="maxplayer"q=D[p]I=15687854 E=q end else X=R(13673858,{Ny,r;C})Dy="protectGlobals"v=Q()oy="error"x[v]=X X=W(10218014,{Y;P,Ny,v,C})A[Dy]=X X=u(10246751,{v})Dy="protectTable"A[Dy]=X Dy="protectFunction"X=B(10217498,{C;r})A[Dy]=X Dy=I Gy=D[oy]ly=Gy~=s X=ly I=ly and 3941786 or 10452954 end end end end end end else if I<16526640 then if I<16400135 then if I<16360864 then if I<16320966 then if I<16305124 then if I<16293659 then if I<16291466 then Ky[97]=.5 Ky[94]="Description"Ky[92]=""Ky[90]="AddParagraph"Ky[93]="Teleport To Dungeon"Ky[98]="Callback"Ky[90]=Ky[89][Ky[90]]Ky[96]="Debounce"Ky[99]=B(8725766,{})I=11123588 Ky[91]="Pls Go To Dungeon"Ky[95]=""Ky[90]=Ky[90](Ky[89],Ky[91],Ky[92])Ky[90]="AddButton"Ky[92]="Name"Ky[91]={[Ky[92]]=Ky[93],[Ky[94]]=Ky[95],[Ky[96]]=Ky[97];[Ky[98]]=Ky[99]}Ky[90]=Ky[89][Ky[90]]Ky[90]=Ky[90](Ky[89],Ky[91])else I=n and 13220942 or 622428 end else if I<16297117 then Ky[417]="Candy Pirate"Ky[420]="Mon"D[Ky[420]]=Ky[417]Ky[421]="LevelQuest"Ky[420]=1 D[Ky[421]]=Ky[420]Ky[426]=20.378934860229 Ky[421]="CandyQuest1"Ky[422]="NameQuest"Ky[423]="NameMon"D[Ky[422]]=Ky[421]Ky[422]="Candy Pirate"D[Ky[423]]=Ky[422]Ky[425]="CFrame"Ky[427]=-14446.334960938 Ky[424]=D[Ky[425]]Ky[425]="new"Ky[423]=Ky[424][Ky[425]]Ky[425]=-1150.0400390625 Ky[428]=-14562.404296875 Ky[424]=Ky[423](Ky[425],Ky[426],Ky[427])Ky[427]=26.016523361206 Ky[426]="CFrame"I=7654952 Ky[423]="CFrameQuest"D[Ky[423]]=Ky[424]Ky[425]=D[Ky[426]]Ky[426]="new"Ky[423]=Ky[425][Ky[426]]Ky[426]=-1310.5003662109 Ky[425]=Ky[423](Ky[426],Ky[427],Ky[428])Ky[423]="CFrameMon"D[Ky[423]]=Ky[425]else r="_G"J=D[r]r="ChonDao"n=J[r]J="Dark Area"I=n==J I=I and 10056902 or 5247700 end end else if I<16315269 then if I<16310224 then Dy=x[r]I=6923234 oy=Dy()else Ky[387]="Head Baker"Ky[398]=-0.96804446 Ky[397]=-12842.5391 Ky[391]="LevelQuest"Ky[390]="Mon"D[Ky[390]]=Ky[387]Ky[401]=4.74911062e-08 Ky[406]=-0.96804446 Ky[390]=2 Ky[392]="NameQuest"D[Ky[391]]=Ky[390]I=7654952 Ky[391]="CakeQuest2"Ky[393]="NameMon"Ky[405]=2.64211941e-08 D[Ky[392]]=Ky[391]Ky[400]=.250778586 Ky[392]="Head Baker"D[Ky[393]]=Ky[392]Ky[395]="CFrame"Ky[404]=-0.250778586 Ky[396]=37.7981339 Ky[394]=D[Ky[395]]Ky[395]="new"Ky[393]=Ky[394][Ky[395]]Ky[399]=4.22142143e-08 Ky[403]=1.49904711e-08 Ky[402]=1 Ky[395]=-1927.91602 Ky[394]=Ky[393](Ky[395],Ky[396],Ky[397],Ky[398],Ky[399],Ky[400],Ky[401],Ky[402],Ky[403],Ky[404],Ky[405],Ky[406])Ky[393]="CFrameQuest"Ky[398]=-12869.293945313 Ky[397]=82.884521484375 D[Ky[393]]=Ky[394]Ky[396]="CFrame"Ky[395]=D[Ky[396]]Ky[396]="new"Ky[393]=Ky[395][Ky[396]]Ky[396]=-2216.1882324219 Ky[395]=Ky[393](Ky[396],Ky[397],Ky[398])Ky[393]="CFrameMon"D[Ky[393]]=Ky[395]end else I=14598243 end end else if I<16347639 then if I<16342683 then if I<16324450 then n="pcall"J=K(814455,{l[1];l[2];l[3]})I=D[n]n=I(J)I=4680543 else r,S=j(J,r)I=r and 14669122 or 4338592 end else if I<16344618 then J=G[1]r=J n="_G"I=D[n]J=nil n="SelectCode"I[n]=r I=D["4gGg3fBUsDAI"]n={}else I=D["P1859NG4tObv"]n={}end end else if I<16353745 then if I<16350704 then I=283033 else Ky[444]="Mon"Ky[445]="LevelQuest"Ky[446]="NameQuest"Ky[441]="Isle Champion"D[Ky[444]]=Ky[441]Ky[444]=2 I=7654952 Ky[447]="NameMon"Ky[450]=55.686328887939 D[Ky[445]]=Ky[444]Ky[449]="CFrame"Ky[445]="TikiQuest2"Ky[451]=1051.5738525391 D[Ky[446]]=Ky[445]Ky[446]="Isle Champion"D[Ky[447]]=Ky[446]Ky[448]=D[Ky[449]]Ky[449]="new"Ky[447]=Ky[448][Ky[449]]Ky[452]=1031.2829589844 Ky[449]=-16539.078125 Ky[448]=Ky[447](Ky[449],Ky[450],Ky[451])Ky[447]="CFrameQuest"D[Ky[447]]=Ky[448]Ky[450]="CFrame"Ky[451]=235.78254699707 Ky[449]=D[Ky[450]]Ky[450]="new"Ky[447]=Ky[449][Ky[450]]Ky[450]=-16641.6796875 Ky[449]=Ky[447](Ky[450],Ky[451],Ky[452])Ky[447]="CFrameMon"D[Ky[447]]=Ky[449]end else r=nil I=16434055 end end end else if I<16388237 then if I<16372919 then if I<16363821 then if I<16361836 then n="_G"r=true I=D[n]n="NotAutoEquip"I[n]=r n="wait"I=D[n]r=.5 n=I(r)I=x[l[1]]n="FindFirstChild"n=I[n]n=n(I,J)r=x[l[2]]I="Parent"n[I]=r r=.1 n="wait"I=D[n]n=I(r)r=false n="_G"I=D[n]n="NotAutoEquip"I[n]=r I=4542214 else I=b I=9265394 d=E end else if I<16366071 then n="pairs"I=D[n]Y={I(r)}S=Y[3]s=Y[2]I=4660464 n=Y[1]Y=n else s=j C="ToolTip"Y=S[C]C="Gun"I=Y==C I=I and 11287335 or 16192225 end end else if I<16376984 then if I<16375240 then J="_G"n=D[J]J="AutoCollectChest"I=n[J]I=I and 9228812 or 10107003 else s="task"j=D[s]s="wait"I=j[s]s=1 j=I(s)j="_G"Y="CheckMobRaidFruit"I=D[j]j="Kill_Aura"s=true I[j]=s S=D[Y]Y=S()s=not Y j=s I=s and 14964827 or 11118112 end else d=nil I=9662387 end end else if I<16395583 then if I<16394857 then if I<16393803 then n="tick"I=D[n]n=I()x[l[5]]=n I="GetCombo"I=J[I]H=4 I=I(J)d=I d="Equipped"E=I k=I E=0 b=k>=H H=.05 e=b and H P=e or E e=s I=C+P P=I J[d]=e E="tick"e=D[E]E=e()e="Blox Fruit"d="Debounce"J[d]=E C=P d=S==e I=d and 9295012 or 13231308 else Y="_G"k="Name"I=D[Y]C=S[k]Y="SelectWeapon"S=nil I[Y]=C I=13448646 s=nil end else n="_G"J=G[1]I=D[n]r=J n="ValueChest"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J J=nil n="ValueChestHop"I[n]=r n="SaveSettings"I=D[n]n=I()n={}I=D["RjdgAQW8N2A4V"]end else if I<16397819 then if I<16396607 then I=6310363 else I=13044651 Ky[453]="MyLevel"Ky[452]=D[Ky[453]]Ky[453]=2574 Ky[451]=Ky[452]<=Ky[453]Ky[447]=Ky[451]end else r="_G"J=D[r]r="ChonDao"n=J[r]J="Frist Spot"I=n==J I=I and 10886294 or 16300622 end end end end else if I<16486430 then if I<16426829 then if I<16412604 then if I<16405510 then if I<16400929 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Punk Hazard"I=n==J I=I and 7192898 or 3637328 else S="GetChildren"n="ipairs"s="workspace"I=D[n]j=D[s]S=j[S]s={S(j)}j={I(o(s))}J=j[2]r=j[3]n=j[1]I=10488091 j=n end else if I<16408576 then S="_G"s=D[S]S="QuestAccept"j=s[S]I=5965999 r=not j J=r else C,k=S(Y,C)I=C and 4613359 or 1888878 end end else if I<16420141 then if I<16414916 then I=Ky[6]Ky[3]=Ky[5]I=8851037 else n="World1"I=D[n]I=I and 13254253 or 10694210 end else I=D["0IOQTs4Iu0cB"]n={}end end else if I<16438816 then if I<16434895 then if I<16434795 then I=D["VPTOUzG6TjsJ"]r=0 n={r}else J=G[1]n="_G"I=D[n]r=J n="ActiveRV4"I[n]=r r="_G"n=D[r]r="Settings"I=n[r]r=J n="ActiveV4"I[n]=r n="SaveSettings"J=nil I=D[n]n=I()I=D["DRawT3j2ZrsO"]n={}end else n=x[l[4]]s=x[l[1]]C="TweenInfo"Y=D[C]C="new"d="_G"S=Y[C]P=D[d]d="TweenSpeed"k=P[d]C=r/k e="Enum"d=D[e]e="EasingStyle"P=d[e]d="Linear"k=P[d]j="Create"Y=S(C,k)C="CFrame"j=n[j]S={[C]=J}j=j(n,s,Y,S)S="table"s=Q()x[s]=j j=D[S]S="insert"n=j[S]C="_G"Y=D[C]C="toposTween"S=Y[C]Y=x[s]j=n(S,Y)n=x[s]j="Play"j=n[j]Y="_G"j=j(n)S=D[Y]Y="StopTween"j=S[Y]S=true n=j==S I=n and 9331821 or 15614610 end else if I<16482907 then if I<16463519 then I=x[l[1]]n=I()I=D["RtwfoMXf4dBv4"]n={}else I=C and 3541133 or 3449506 end else k="Handle"C="FindFirstChild"C=S[C]C=C(S,k)Y=C I=4545080 end end end else if I<16507681 then if I<16501815 then if I<16495090 then if I<16492800 then I=E I=14099094 k=e else E="_G"e=D[E]E="FarmMaterial"d=e[E]P=not d C=P I=15828227 end else if I<16499998 then s=nil I=4283215 S=nil else I=513639 end end else if I<16507158 then if I<16506433 then I=n and 11859270 or 11650072 else I=11058438 end else z="CFrame"g=D[z]z="new"n=g[z]q="_G"F=D[q]I=15886542 q="FarmDistace"z=F[q]F=0 q=0 g=n(z,F,q)n="Pos"D[n]=g end end else if I<16513430 then if I<16511676 then if I<16509071 then I=Ky[54]I=Ky[51]and 3459434 or 2435099 else Ky[33]="MyLevel"Ky[32]=D[Ky[33]]I=8616299 Ky[33]=249 Ky[31]=Ky[32]<=Ky[33]Ky[27]=Ky[31]end else n="_G"J=G[1]I=D[n]n="SelectWeaponEquip"r=J I[n]=r r="_G"n=D[r]r="Settings"I=n[r]n="Weapon"r=J I[n]=r J=nil n="SaveSettings"I=D[n]n=I()I=D["zN3INeE4oiIU0"]n={}end else if I<16522818 then if I<16520302 then Ky[153]="Snow Trooper"Ky[158]="NameQuest"Ky[156]="Mon"D[Ky[156]]=Ky[153]Ky[156]=1 Ky[165]=0 Ky[172]=-0.374604106 Ky[159]="NameMon"Ky[157]="LevelQuest"Ky[169]=0 Ky[163]=-5372.25928 Ky[166]=.92718488 D[Ky[157]]=Ky[156]Ky[170]=-0.92718488 Ky[157]="SnowMountainQuest"Ky[167]=0 Ky[168]=1 D[Ky[158]]=Ky[157]Ky[158]="Snow Trooper"Ky[161]="CFrame"D[Ky[159]]=Ky[158]Ky[160]=D[Ky[161]]Ky[171]=0 I=6121480 Ky[162]=400.119904 Ky[161]="new"Ky[159]=Ky[160][Ky[161]]Ky[164]=-0.374604106 Ky[161]=609.858826 Ky[160]=Ky[159](Ky[161],Ky[162],Ky[163],Ky[164],Ky[165],Ky[166],Ky[167],Ky[168],Ky[169],Ky[170],Ky[171],Ky[172])Ky[159]="CFrameQuest"D[Ky[159]]=Ky[160]Ky[162]="CFrame"Ky[161]=D[Ky[162]]Ky[164]=-5563.6987304688 Ky[163]=427.38705444336 Ky[162]="new"Ky[159]=Ky[161][Ky[162]]Ky[162]=549.14733886719 Ky[161]=Ky[159](Ky[162],Ky[163],Ky[164])Ky[159]="CFrameMon"D[Ky[159]]=Ky[161]else r="_G"J=D[r]r="ChonDao"n=J[r]J="Jungle"I=n==J I=I and 4157183 or 12668201 end else n={}I=D["kM5Rc24IZvfl0"]end end end end end else if I<16637871 then if I<16589527 then if I<16565863 then if I<16550844 then if I<16543421 then if I<16537417 then s="NumberIslandRaid"n="ipairs"I=D[n]j=D[s]s={I(j)}r=s[3]J=s[2]n=s[1]j=n I=8051727 else I=10024603 end else if I<16545565 then J="task"n=D[J]J="wait"I=n[J]J=1.5 n=I(J)I=n and 10098275 or 12738422 else I=3722974 end end else if I<16552996 then if I<16551357 then E="World1"e=D[E]I=e and 13295475 or 2487493 else I=Ky[246]I=Ky[243]and 657741 or 3841322 end else I=5389534 end end else if I<16572385 then if I<16572089 then if I<16567079 then I=15139048 else r=n I=r and 5881972 or 6956559 end else if I<16572180 then I=x[l[1]]J=x[l[2]]r=x[l[3]]n=I(J,r)n={}I=D["x4FyYEjwRHQOj"]else I=Ky[288]I=Ky[285]and 8449352 or 12411428 end end else if I<16574518 then if I<16573386 then q=I i="Parent"a=H[i]i=x[l[1]]p=a~=i F=p I=p and 14919319 or 8313636 else n="wait"J=.2 I=D[n]n=I(J)I=n and 10941935 or 4016180 end else C="string"Y=D[C]s=r k="Name"C="find"I=Y[C]C=S[k]k="Fruit"Y=I(C,k)I=Y and 14082649 or 5111420 end end end else if I<16616696 then if I<16608688 then if I<16599235 then if I<16592662 then J="SelectBoss"n=D[J]J=""I=n~=J I=I and 5702722 or 7815905 else Ky[330]=I Ky[333]="MyLevel"Ky[332]=D[Ky[333]]Ky[333]=2000 Ky[331]=Ky[332]>=Ky[333]I=Ky[331]and 15519845 or 10559325 Ky[327]=Ky[331]end else if I<16600363 then I=e and 14210726 or 16380912 else Y=n I=S and 11101336 or 13276446 n=S end end else if I<16614657 then if I<16609954 then J=u(9585108,{l[1];l[2],l[3],l[4]})n="pcall"I=D[n]n=I(J)I=14598243 else I=1456703 end else I=10543649 S=nil J=nil end end else if I<16627677 then if I<16622358 then if I<16619713 then I=4370570 else Ky[350]="NameQuest"Ky[351]="NameMon"Ky[363]=0 Ky[353]="CFrame"Ky[348]="Mon"Ky[359]=0 Ky[360]=1 I=7654952 Ky[345]="Peanut Scout"Ky[364]=0 D[Ky[348]]=Ky[345]Ky[349]="LevelQuest"Ky[348]=1 D[Ky[349]]=Ky[348]Ky[349]="NutsIslandQuest"D[Ky[350]]=Ky[349]Ky[362]=1 Ky[361]=0 Ky[354]=38.104167938232 Ky[355]=-10194.21875 Ky[350]="Peanut Scout"D[Ky[351]]=Ky[350]Ky[352]=D[Ky[353]]Ky[353]="new"Ky[351]=Ky[352][Ky[353]]Ky[358]=-1 Ky[353]=-2104.3908691406 Ky[356]=0 Ky[357]=0 Ky[352]=Ky[351](Ky[353],Ky[354],Ky[355],Ky[356],Ky[357],Ky[358],Ky[359],Ky[360],Ky[361],Ky[362],Ky[363],Ky[364])Ky[354]="CFrame"Ky[351]="CFrameQuest"D[Ky[351]]=Ky[352]Ky[355]=47.721984863281 Ky[356]=-10029.995117188 Ky[353]=D[Ky[354]]Ky[354]="new"Ky[351]=Ky[353][Ky[354]]Ky[354]=-2143.2419433594 Ky[353]=Ky[351](Ky[354],Ky[355],Ky[356])Ky[351]="CFrameMon"D[Ky[351]]=Ky[353]end else I=b I=d and 13214161 or 14157496 end else if I<16635790 then if I<16633714 then I=e I=j and 15316816 or 3056794 else J=G[1]r="IsInitialized"n=x[l[1]]I=n[r]I=I and 15919225 or 2244155 end else q="tostring"I=D[q]a="l1"p=D[a]q=I(p)I="l2"D[I]=q I=14994822 end end end end else if I<16697791 then if I<16670278 then if I<16665158 then if I<16643840 then if I<16639053 then r="task"J=D[r]r="wait"S="_G"j="v"I=J[r]r=.2 J=I(r)J="KillMobAlive"Y="v"I=D[J]r=D[j]s=D[S]S="FarmMob"j=s[S]J=I(r,j)r={}s="v"I=x[l[1]]j=D[s]J=I(r,j)S=D[Y]Y="Humanoid"s=S[Y]S="Health"j=s[S]s=0 r=j<=s J=r I=r and 6887639 or 11484454 else C="Name"I=Y[C]n={I}I=D["IjJMXFS2vzVlh"]end else if I<16644215 then p="Character"a="Humanoid"F=I q=d[p]p="FindFirstChild"p=q[p]p=p(q,a)z=p I=p and 14921866 or 13454731 else sy="MyLevel"cy=D[sy]ry=I sy=90 jy=cy>=sy xy=jy I=jy and 9765032 or 13876629 end end else if I<16668975 then if I<16668391 then Ky[73]="Farm Mob"Ky[72]="AddSection"Ky[74]="pairs"Ky[72]=Ky[65][Ky[72]]Ky[72]=Ky[72](Ky[65],Ky[73])Ky[73]=D[Ky[74]]Ky[79]="workspace"Ky[72]={}Ky[78]=D[Ky[79]]Ky[79]="_WorldOrigin"Ky[77]=Ky[78][Ky[79]]I=13559477 Ky[78]="WaitForChild"Ky[79]="EnemySpawns"Ky[78]=Ky[77][Ky[78]]Ky[78]=Ky[78](Ky[77],Ky[79])Ky[79]="GetChildren"Ky[79]=Ky[78][Ky[79]]Ky[77]={Ky[79](Ky[78])}Ky[78]={Ky[73](o(Ky[77]))}Ky[76]=Ky[78][3]Ky[75]=Ky[78][2]Ky[74]=Ky[78][1]else j="CFrame"I=x[l[1]]r=D[j]j="new"s=50.963626861572 J=r[j]j=-4914.8212890625 S=4281.0278320313 r={J(j,s,S)}n=I(o(r))I=12007480 end else j="task"r=D[j]j="wait"I=r[j]j=.2 r=I(j)s="v"Y="_G"r="KillMobAlive"I=D[r]C="v"j=D[s]S=D[Y]Y="Auto_Rainbow_Haki"s=S[Y]r=I(j,s)Y=D[C]C="Humanoid"S=Y[C]Y="Health"s=S[Y]S=0 j=s<=S r=j I=j and 8599872 or 8248900 end end else if I<16686761 then if I<16678586 then if I<16670526 then C="EquipWeapon"J=nil P="Name"Y=D[C]k=S[P]C=Y(k)I=10325462 S=nil else j=I s=not J I=s and 8119809 or 756863 r=s end else j=u(8965527,{l[2]})r="ChildAdded"I=J[r]J=nil r="Connect"r=I[r]n={}r=r(I,j)I=D["Ll5RPUdQ0G5R"]end else if I<16695418 then if I<16693101 then I=P and 16222739 or 10572377 else I=1970305 end else I=S I=16728257 j=s end end end else if I<16738331 then if I<16723724 then if I<16717432 then if I<16707216 then J="_G"r={}n=D[J]J="toposTween"n[J]=r J=I r=x[l[2]]n=r I=r and 3978082 or 14360271 else d="_G"P=D[d]d="SelectMaterial"k=P[d]P="Magma Ore"C=k==P I=C and 15198479 or 15194503 end else if I<16722563 then n=S S=nil s=nil I=11394995 Y="RodFishing"D[Y]=n else I=Ky[264]I=Ky[261]and 629808 or 12736951 end end else if I<16727728 then if I<16725424 then g="Pad"H="DungeonTeleported"E=I b=D[H]H="FindFirstChild"H=b[H]H=H(b,g)e=H I=H and 8150769 or 16491743 else j,Y=s(r,j)I=j and 13637958 or 11869307 end else I=j and 12860449 or 16165150 end end else if I<16761240 then if I<16757558 then if I<16741588 then r="Remotes"s="GetTextCake"J=x[l[1]]n=J[r]J="CommF_"I=n[J]J="CakePrinceSpawner"r=true n="InvokeServer"n=I[n]n=n(I,J,r)J="tostring"j="RemoteCheckCake"I="RemoteCheckCake"D[I]=n I=D[J]r=D[j]j="string"J=I(r)I="GetTextCake"D[I]=J r=D[j]j="match"I=r[j]j=D[s]s="(%d+)"r=I(j,s)I="MobKillCake"j="MobKillCake"D[I]=r I=D[j]I=I and 7257847 or 8043321 else n={}I=D["y0HUselhkaYcmT"]end else Ky[80]="Description"Ky[88]="_G"Ky[78]="Name"Ky[84]="tableBoss"Ky[79]="Select Boss"Ky[83]=D[Ky[84]]Ky[84]="Default"Ky[81]=""Ky[87]=D[Ky[88]]Ky[88]="Settings"Ky[86]=Ky[87][Ky[88]]Ky[82]="Options"Ky[87]="SBoss"Ky[85]=Ky[86][Ky[87]]Ky[86]="Callback"Ky[76]="AddDropdown"Ky[76]=Ky[65][Ky[76]]Ky[87]=h(2101011,{})Ky[77]={[Ky[78]]=Ky[79];[Ky[80]]=Ky[81];[Ky[82]]=Ky[83],[Ky[84]]=Ky[85],[Ky[86]]=Ky[87]}Ky[76]=Ky[76](Ky[65],Ky[77])Ky[83]="Default"Ky[78]=""Ky[76]="AddParagraph"Ky[76]=Ky[65][Ky[76]]Ky[77]=""Ky[76]=Ky[76](Ky[65],Ky[77],Ky[78])Ky[78]="spawn"Ky[81]="Description"Ky[77]=Q()Ky[82]=""Ky[79]=R(16501430,{Ny;Ky[77]})x[Ky[77]]=Ky[76]Ky[76]=D[Ky[78]]Ky[78]=Ky[76](Ky[79])Ky[80]="Auto Farm Boss Select"Ky[87]="_G"Ky[86]=D[Ky[87]]Ky[79]="Name"Ky[87]="Settings"Ky[85]=Ky[86][Ky[87]]Ky[86]="Boss"Ky[84]=Ky[85][Ky[86]]Ky[76]="AddToggle"Ky[85]="Callback"Ky[86]=h(233179,{})Ky[78]={[Ky[79]]=Ky[80];[Ky[81]]=Ky[82];[Ky[83]]=Ky[84],[Ky[85]]=Ky[86]}Ky[76]=Ky[65][Ky[76]]Ky[79]=h(11823755,{A,Ky[9];Ny})Ky[76]=Ky[76](Ky[65],Ky[78])Ky[78]="spawn"Ky[76]=D[Ky[78]]Ky[78]=Ky[76](Ky[79])Ky[78]="Farm Material"Ky[76]="AddSection"Ky[76]=Ky[65][Ky[76]]Ky[76]=Ky[76](Ky[65],Ky[78])Ky[79]="World1"Ky[76]=nil Ky[78]=D[Ky[79]]I=Ky[78]and 12090366 or 2900284 end else if I<16773237 then if I<16770653 then r="_G"J=D[r]r="ChonDao"n=J[r]J="Tiki Outpost"I=n==J I=I and 5448768 or 8246093 else I=D["xutVBvCRmEqTP"]n={}end else A="Chocolate Bar Battler"w="Cocoa Warrior"Ny="CFrame"Iy={w;A}w="MobMaterialFarm"D[w]=Iy v=D[Ny]X=74.8553 Ny="new"A=v[Ny]Dy=-12577.514 Ny=626.8947 v=A(Ny,X,Dy)X="CFrame"Ny=D[X]Dy=128.8973 X="new"ly=-12203.891 I=8810732 A=Ny[X]X=-63.372 Ny={A(X,Dy,ly)}A="PosMobMaterial"w={v,o(Ny)}D[A]=w end end end end end end end end end end end end I=#t return o(n)end,function(D,N)local o=j(N)local G=function(G,l,t,Z,n,x)return I(D,{G,l;t;Z;n,x},N,o)end return G end,function(D,N)local o=j(N)local G=function(G,l,t,Z,n,x,J)return I(D,{G;l;t;Z,n;x;J},N,o)end return G end,function(D,N)local o=j(N)local G=function()return I(D,{},N,o)end return G end,function(D)for N=1,#D,1 do J[D[N]]=1+J[D[N]]end if G then local I=G(true)local o=t(I)o["__index"],o["__gc"],o["__len"]=D,s,function()return 1033625 end return I else return l({},{["__gc"]=s,["__index"]=D,["__len"]=function()return 1033625 end})end end,{},{},function()r=1+r J[r]=1 return r end,function(D,N)local o=j(N)local G=function(G,l,t,Z,n,x,J,Q)return I(D,{G,l;t,Z,n,x,J,Q},N,o)end return G end,function(D,N)local o=j(N)local G=function(G,l,t,Z,n)return I(D,{G;l;t;Z,n},N,o)end return G end,function(D,N)local o=j(N)local G=function(G)return I(D,{G},N,o)end return G end,function(D,N)local o=j(N)local G=function(G,l)return I(D,{G;l},N,o)end return G end,function(D,N)local o=j(N)local G=function(G,l,t,Z)return I(D,{G,l,t;Z},N,o)end return G end,0,function(D)J[D]=J[D]-1 if J[D]==0 then J[D],x[D]=nil,nil end end,function(D,N)local o=j(N)local G=function(...)return I(D,{...},N,o)end return G end return(m(8663421,{}))(o(n))end)(getfenv and getfenv()or _ENV,unpack or table["unpack"],newproxy,setmetatable,getmetatable,select,{...})end)(...)