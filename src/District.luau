-- Коллизии, улицы и доступные помещения. Геометрия домов берётся из общего плана Route.
local District={}
local rgb,v=Color3.fromRGB,Vector3.new
local stone,dark,teal=rgb(146,153,158),rgb(35,51,67),rgb(36,126,126)
local cream,leaf,oak=rgb(221,210,182),rgb(78,133,91),rgb(158,112,72)
local mint,sky,gold=rgb(110,239,181),rgb(112,201,255),rgb(237,192,103)
local concrete,metal,grass,brick=Enum.Material.Concrete,Enum.Material.Metal,Enum.Material.Grass,Enum.Material.Brick

function District.new(path,part,sign,interact)
    local terminals={}
    local function slab(id,x,y,z,w,h,d,c,mat,kind)
        local b=part(x,y,z,w,h,d,c,mat,kind)
        b.Name=id
        return b
    end
    local function label(b,text,c)
        local l=sign(b,text,c)
        l.Parent.MaxDistance=85
        l.Parent.LightInfluence=0.28
        return l
    end
    local function street(x,z,w,d)
        slab("Pavement",x,if w>d then 0.02 else 0.008,z,w,0.074,d,stone,concrete)
    end
    local function tree(x,z,n)
        slab("Trunk",x,3.55,z,0.72,7.1,0.72,oak,Enum.Material.Wood)
        local crown=slab("Linden",x,8.1,z,6.8,6.8,6.8,rgb(49,109+n%4*10,86),grass)
        crown.Shape=Enum.PartType.Ball
        crown.CanCollide=false
    end
    -- Берега и пролёты встык. Перепад на стыках тротуаров меньше одной ступени аватара.
    slab("Residential",0,-3.02,36,384,6,136,leaf,grass)
    slab("OldTown",0,-3.02,-230,384,6,300,rgb(131,144,135),concrete)
    for _,z in {-81.4,-30.6} do
        slab("Quay",0,-3.02,z,384,6.2,2.8,stone,brick)
        local last=-192
        for _,x in {-52,32,68,104.6,155,197} do
            local width=x-5-last
            if width>0 then
                slab("Fence",last+width/2,1.22,z,width,2.28,0.33,stone,brick)
                slab("Coping",last+width/2,2.4,z,width,0.13,0.42,cream,concrete)
            end
            last=x+5
        end
    end
    for _,x in path.bridges do
        slab("Footbridge",x,-0.43,-56,10,1.2,48,oak,Enum.Material.WoodPlanks)
        for k=-1,1,2 do
            slab("Guardrail",x+k*4.86,1.54,-56,0.24,2.76,48,dark,metal)
            for z=-78,-34,11 do
                slab("BridgePost",x+k*4.86,1.72,z,0.42,3.1,0.42,teal,metal)
                local cap=slab("BridgeCap",x+k*4.86,3.34,z,0.46,0.14,0.46,gold,metal)
                if z==-56 then
                    local beacon=Instance.new("PointLight")
                    beacon.Brightness=0.46
                    beacon.Range=13
                    beacon.Color=cream
                    beacon.Parent=cap
                end
            end
        end
        street(x,-23,10,18)
        street(x,-121,10,82)
    end
    -- Настил под обеими ветвями путей. Верхние рельсы и шпалы рисует Transit.
    for _,x in {path.originX+8*path.scale,path.originX+(8+2*path.radius)*path.scale} do
        local first=path.originZ-27*path.scale
        local length=path.straight*path.scale
        slab("TrackBed",x,-0.4,first-length/2,7.75,1.45,length,dark,concrete)
        for _,side in {-1,1} do
            slab("Trestle",x+side*4.21,-0.37,-56,0.63,1.7,48,dark,metal)
        end
    end
    -- Подкладка чуть тоньше фасада. У стен есть опора камеры, через дом нельзя пройти.
    local k=path.townScale
    for j,site in path.blocks do
        local h=(7.6+(j*7)%5)*k
        slab("BuildingCore",site[1],h/2,site[2],6.52*k-0.09,h-0.06,6*k-0.09,stone,brick)
    end
    slab("AbbeyCore",-29.62,8,-102,11.44,15.98,12.41,stone,brick)
    slab("TowerCore",8,15.18,-102,8.4,30.36,8.21,cream,brick)
    street(69,-143,224,13)
    slab("CrossingRoad",path.originX+path.center*path.scale,0.08,path.street,140*path.scale,0.5,5.4*path.scale,stone,Enum.Material.Asphalt)
    street(68,-230,12,164)
    street(71,-292,176,12)
    street(-43,-20,155,9)
    street(-19,18,6,72)
    street(2,42,110,7)
    street(52.5,12,44,8)
    street(131,12,48,9)
    street(91,12,33,8)
    street(18,4,4,9)
    for _,x in {-87,-71,-37,-20,-3,14,49,84,125,141,174} do
        tree(x,-119,math.floor(x))
    end
    for _,signpost in {{-26,13,"HOF     /     T1  >"},{-36,-87,"UFER     /     T1  >"},
        {62,-120,"ZENTRUM     ↑"},{143,-134,"MARKT"},{145,29,"SEEPARK"}} do
        local x,z=signpost[1],signpost[2]
        slab("Post",x,2.1,z,0.26,4.2,0.26,dark,metal)
        local panel=slab("Direction",x,5,z,7.4,1.6,0.23,teal,metal)
        label(panel,signpost[3],cream)
        label(panel,signpost[3],cream).Parent.Face=Enum.NormalId.Front
    end
    -- Два действующих городских павильона. Входы обращены к остановкам.
    local function pavilion(x,z,id,title,color)
        slab("Entrance",x,0.11,z,25,0.33,17,stone,concrete)
        slab("Gallery",x,5.95,z-8.28,25,12,0.45,cream,brick)
        slab("RoofDeck",x,12.15,z,26,0.6,18,dark,metal)
        for _,k in {-1,1} do
            slab("Gallery",x+k*12.23,5.98,z,0.54,11.92,16.1,cream,brick)
            local w=slab("StoreGlass",x+k*8,5,z+8.05,7.92,9.5,0.19,sky,Enum.Material.Glass)
            w.Transparency=0.64
            slab("DoorPost",x+k*4,5,z+8.08,0.27,9.55,0.37,dark,metal)
            slab("Plinth",x+k*8,1.42,z+1,4,2.32,3,dark,metal)
            if id=="market" then
                slab("ShowCase",x+k*8,4.57,z+1,2.24,3.98,2.61,teal,metal)
                for n=1,3 do
                    local ring=slab("ShowFan",x+k*8,2.96+n,z+2.35,0.08,0.79,0.79,mint,metal)
                    ring.Shape=Enum.PartType.Cylinder
                    ring.Orientation=v(0,90,0)
                end
            else
                slab("ModelTower",x+k*8,5,z+1,2.2,4.9,2.2,cream,brick)
                slab("Clock",x+k*8,6,z+2.15,1.55,1.55,0.1,teal,metal)
            end
        end
        label(slab("Fascia",x,10.8,z+8.1,24.5,2.3,0.43,dark,metal),title,color)
        slab("Trim",x,9.56,z+8.1,24.5,0.16,0.49,color,metal)
        slab("DeskTop",x,1.64,z-3,11,2.74,2.2,dark,metal)
        local screen=slab("CityTerminal",x,4.7,z-3,5.5,3.4,0.32,teal,metal)
        label(screen,title,cream)
        local p=Instance.new("ProximityPrompt")
        p.ObjectText="Цюриз  ·  T1"
        p.ActionText=title
        p.HoldDuration=0.34
        p.MaxActivationDistance=7
        p.ClickablePrompt=true
        p.Parent=screen
        p.Triggered:Connect(function(visitor) interact(visitor,id) end)
        terminals[id]=screen
        local l=Instance.new("PointLight")
        l.Brightness=0.66
        l.Range=14
        l.Parent=slab("ShopLight",x,11.79,z,6,0.1,1,cream)
    end
    pavilion(135,-161,"market","TechShop",mint)
    pavilion(139,-313,"civic","ZENTRUM",sky)
    street(135,-151.0,22,3)
    street(139,-301.25,18,6.5)
    -- Сад, клумбы, лавки и фонтан на ратушной площади.
    for _,garden in {{-18,-304},{148,3},{-83,7}} do
        local x,z=garden[1],garden[2]
        street(x,z,43,5)
        for side=-1,1,2 do
            slab("FlowerBed",x,0.26,z+side*9,37,0.55,8,leaf,grass)
            for n=-2,2 do tree(x+n*8,z+side*9,n+2) end
            local seat=slab("ParkBench",x,1.64,z+side*3.7,6,0.43,1.74,oak,Enum.Material.Wood,"Seat")
            if side<0 then seat.Orientation=v(0,180,0) end
            for _,dx in {-2.6,2.6} do slab("Stool",x+dx,0.72,z+side*3.7,0.43,1.44,1.45,dark,metal) end
        end
    end
    slab("Fountain",139,0.63,-282,12,1.29,9,stone,brick)
    slab("BasinWater",139,1.31,-282,11,0.08,8,teal,Enum.Material.Glass)
    slab("Monument",139,4.14,-282,2.81,5.57,2.81,cream,concrete)
    slab("Crown",139,7.56,-282,4.14,1.27,4.14,gold,metal)
    return terminals
end
return District
