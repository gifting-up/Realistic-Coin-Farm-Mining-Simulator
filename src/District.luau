-- Сборка физического района из локального плана. part добавляет смещение слота.
local CityLayout=require(game:GetService("ReplicatedStorage"):WaitForChild("CityLayout"))
local StoreCatalog=require(game:GetService("ReplicatedStorage"):WaitForChild("StoreCatalog"))
local District={}
local rgb,v=Color3.fromRGB,Vector3.new
local stone,dark,teal=rgb(146,153,158),rgb(35,51,67),rgb(36,126,126)
local cream,leaf,oak=rgb(221,210,182),rgb(78,133,91),rgb(158,112,72)
local mint,sky,gold=rgb(110,239,181),rgb(112,201,255),rgb(237,192,103)
local coral,red,navy=rgb(226,133,94),rgb(193,62,47),rgb(59,88,121)
local concrete,metal,grass,brick=Enum.Material.Concrete,Enum.Material.Metal,Enum.Material.Grass,Enum.Material.Brick
local wood,planks,glass=Enum.Material.Wood,Enum.Material.WoodPlanks,Enum.Material.Glass
local L=CityLayout
local stores={
    market={"TechShop","TechShop",mint},civic={"ГосПриложение","Civic services",sky},
    grocery={"Продукты","Groceries",gold},hardware={"Стройматериалы","Hardware",coral},
    clothes={"Одежда","Clothing",rgb(206,151,184)},toys={"Игрушки","Toys",rgb(131,190,224)},
}
local controls=setmetatable({},{__mode="k"})
function District.localize(public,ru)
    local prompts=controls[public]
    if not prompts or prompts.ru==ru then return end
    prompts.ru=ru
    for id in public do
        local name=stores[id][if ru then 1 else 2]
        local ui=prompts[id]
        ui.prompt.ActionText=name
        ui.label.Text=name
        local list=StoreCatalog.stores[id]
        if list then
            local min=math.huge
            for _,sku in list do min=math.min(min,StoreCatalog.items[sku].price) end
            ui.prompt.ObjectText=(if ru then "Касса · от " else "Checkout · from ")..tostring(min/600)..(if ru then " Рб" else " Rb")
        else
            ui.prompt.ObjectText=if ru then "Цюриз" else "Tsyuriz"
        end
    end
end

local function waterfront(path,slab)
    local r=L.river
    local mid,depth=(r.front+r.back)/2,r.front-r.back
    local w=r.right-r.left
    local front,back=L.bounds.front+1,L.bounds.back-1
    slab("Residential",0,-8.02,(front+r.front)/2,w,16,front-r.front,leaf,grass)
    slab("OldTown",0,-8.02,(back+r.back)/2,w,16,r.back-back,rgb(131,144,135),concrete)
    slab("Riverbed",0,r.bottom-0.5,mid,w,1,depth,dark,Enum.Material.Slate)
    for _,support in L.waterWorks(path) do
        local kind=support.kind
        local timber=kind=="PierPile" or kind=="PierJoist"
        local steel=kind=="BridgeBeam" or kind=="WingBearing" or kind=="Bearing"
        slab(kind,support.center.x,support.y,support.center.z,support.size.x,support.size.y,support.size.z,
            if timber then oak elseif steel then dark else stone,if timber then wood elseif steel then metal else concrete)
    end
    for _,side in {-1,1} do
        -- Глухие торцы не дают корню выйти за границу слота.
        slab("Breakwater",side*(L.bounds.right+0.35),-6,mid,1.8,20,depth,stone,Enum.Material.Rock)
        local bank=if side==-1 then r.back else r.front
        local z=bank+side*0.52
        slab("Quay",0,-8,bank-side*0.17,w,16.12,0.34,stone,brick)
        local gaps={}
        local function gap(x,half)
            table.insert(gaps,{x-half,x+half})
        end
        for _,x in path.bridges do gap(x,5) end
        for _,track in L.tracks(path) do
            local inner=path.track.inside
            gap(track.center.x+track.outer*(track.refuge-inner)/2,(inner+track.refuge)/2)
        end
        for _,p in L.exits do if p.side==side then gap(p.x,p.width/2+0.05) end end
        if side==1 then
            for _,p in L.piers do gap(p.center.x,p.size.x/2) end
            gap(path.landing(1),5)
        end
        table.sort(gaps,function(a,b) return a[1]<b[1] end)
        local last=r.left
        table.insert(gaps,{r.right,r.right})
        for _,g in gaps do
            local width=g[1]-last
            if width>0.1 then
                slab("Fence",last+width/2,1.17,z,width,2.38,0.33,stone,brick)
                slab("Coping",last+width/2,2.43,z,width,0.14,0.42,cream,concrete)
            end
            last=math.max(last,g[2])
        end
    end
    for _,p in L.exits do
        -- Низ на 3,8 stud ниже поверхности. Подъём 0,54 на ступень, верх вровень с тротуаром.
        local count,run,rise=15,0.96,0.54
        for i=1,count do
            local top=0.07-i*rise
            slab("SwimStep",p.x,top-0.44,p.bank-p.side*(i-0.5)*run,p.width,0.88,run,stone,concrete)
        end
        for _,dx in {-4.25,4.25} do
            -- Косоур идёт под ступенями и опирается на стойки до дна.
            local a=-p.side*math.deg(math.atan(rise/run))
            local beam=slab("SwimStringer",p.x+dx,0.07-rise*(count+1)/2-0.925,p.bank-p.side*count*run/2,
                0.44,0.68,count*math.sqrt(run*run+rise*rise),dark,metal)
            beam.Orientation=v(a,0,0)
            for _,i in {2,13} do
                local top=0.07-i*rise-1.17
                slab("StairPile",p.x+dx,(top+r.bottom)/2,p.bank-p.side*(i-0.5)*run,0.43,top-r.bottom,0.48,stone,concrete)
            end
            local rail=slab("SwimRail",p.x+dx,2.54-rise*(count+1)/2,p.bank-p.side*count*run/2,
                0.21,0.21,count*math.sqrt(run*run+rise*rise),teal,metal)
            rail.Orientation=v(a,0,0)
            for _,i in {1,8,15} do
                slab("Handhold",p.x+dx,1.305-i*rise,p.bank-p.side*(i-0.5)*run,0.18,2.47,0.18,dark,metal)
            end
        end
    end
    for i,p in L.piers do
        local x,z=p.center.x,p.center.z
        slab("PierDeck",x,-0.41,z,p.size.x,1,p.size.z,oak,planks)
        for _,side in {-1,1} do
            local b=L.bollard(i,side,false)
            slab("Bollard",b.X,b.Y,b.Z,0.74,1.06,0.74,dark,metal)
            if i==1 then
                local aft=L.bollard(i,side,true)
                slab("Bollard",aft.X,aft.Y,aft.Z,0.74,1.06,0.74,dark,metal)
            end
            slab("Fender",b.X,-1.7,z-p.size.z/2,1,2.6,0.56,dark,metal)
        end
    end
    for _,x in path.bridges do
        slab("Footbridge",x,-0.43,mid,10,1.2,depth,oak,planks)
        for k=-1,1,2 do
            local side=x+k*4.86
            slab("Guardrail",side,1.74,mid,0.24,3.14,depth,dark,metal).Transparency=1
            slab("Handrail",side,3.23,mid,0.5,0.32,depth,oak,wood)
            for _,y in {0.64,1.46,2.28} do slab("IronRail",side,y,mid,0.18,0.15,depth,dark,metal) end
            for z=r.back+1,r.front-1,5.75 do
                slab("BridgePost",side,1.62,z,0.42,2.90,0.42,teal,metal)
            end
        end
    end
    for _,track in L.tracks(path) do
        local x=track.center.x
        local a,b=track.center.z-track.size.z/2,track.center.z+track.size.z/2
        for _,span in {{a,path.street-4.45},{path.street+4.45,b}} do
            slab("TrackBed",x,-0.4,(span[1]+span[2])/2,track.size.x,track.size.y,span[2]-span[1],dark,concrete)
        end
        for _,side in {-1,1} do
            -- Внешний настил служит безопасной зоной при приближении трамвая.
            local outer=if side==track.outer then track.refuge else path.track.inside
            local inner=track.size.x/2
            slab("Trestle",x+side*(outer+inner)/2,-0.37,mid,outer-inner,1.7,depth,dark,metal)
        end
    end
end

local function streets(path,slab)
    for _,p in L.pavement(path) do
        if p.kind=="reserved" then continue end
        local road=p.kind=="CrossingRoad"
        local h=if road then 0.35 else 0.093
        slab(p.kind,(p.l+p.r)/2,h/2-0.02,(p.b+p.f)/2,p.r-p.l,h,p.f-p.b,stone,if road then Enum.Material.Asphalt else concrete)
    end
    local stripes={-114,path.bridges[1],-13,path.bridges[2],149}
    local function mark(id,x,z,w,d)
        local m=slab(id,x,0.35,z,w,0.04,d,cream,concrete)
        m.CanCollide,m.CanQuery,m.CanTouch,m.CastShadow=false,false,false,false
    end
    for x=-177,184,10 do
        local blocked=false
        for _,ped in stripes do if math.abs(x-ped)<5.6 then blocked=true end end
        if not blocked and math.abs(x-path.track.west)>8 and math.abs(x-path.track.east)>8 then
            mark("LaneMark",x,path.street,4.75,0.24)
        end
    end
    for _,x in stripes do
        for n=-2,2 do mark("Crosswalk",x,path.street+n*1.72,6.1,0.88) end
    end
    local function core(id,site)
        local size=site.size
        local wall=slab(id,site.center.x,size.y/2,site.center.z,size.x-0.1,size.y-0.1,size.z-0.1,stone,brick)
        wall.Orientation=v(0,math.deg(site.yaw),0)
    end
    for _,site in L.houses do
        core("BuildingCore",site)
        local side=math.cos(site.yaw)
        for i=1,3 do
            local h=0.36*(4-i)
            slab("DoorStep",site.center.x,h/2+0.055,site.entrance.z+side*(i-0.5)*1.10,
                7.8,h,1.10,stone,concrete)
        end
    end
    core("AbbeyCore",L.abbey)
    core("TowerCore",L.tower)
    if L.debug then
        local function outline(site)
            local w,d=site.size.x/2+site.clearance,site.size.z/2+site.clearance
            local c,s=math.cos(site.yaw),math.sin(site.yaw)
            local function edge(x,z,sx,sz)
                local b=slab("PlanningOutline",site.center.x+x*c+z*s,0.46,site.center.z+z*c-x*s,sx,0.05,sz,gold)
                b.Orientation=v(0,math.deg(site.yaw),0)
                b.CanCollide,b.CanTouch,b.CanQuery=false,false,false
            end
            for _,k in {-1,1} do edge(k*w,0,0.1,d*2) edge(0,k*d,w*2,0.1) end
        end
        for _,site in L.protected(path) do outline(site) end
        outline(L.home)
        outline(L.tower)
        outline(L.abbey)
        for _,site in L.houses do outline(site) end
        for _,site in L.shops do outline(site) end
    end
end

-- Свободная середина витрины ведёт к кассе. Декор не блокирует движение и камеру.
local function showcase(id,make)
    local function box(name,x,y,z,w,h,d,c,mat)
        local p=make(name,x,y,z,w,h,d,c,mat)
        p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
        return p
    end
    local function ball(name,x,y,z,w,h,d,c)
        box(name,x,y,z,w,h,d,c).Shape=Enum.PartType.Ball
    end
    if id=="grocery" then
        make("FruitStand",-8,1.46,4,5.6,2.4,3.5,oak,planks)
        for _,dx in {-9.3,-6.7} do
            box("Basket",dx,2.86,4,2.44,0.4,2.74,cream,wood)
            for n=1,4 do
                local x,z=dx+(if n%2==0 then 0.51 else -0.51),3.49+math.floor((n-1)/2)
                ball("Apple",x,3.36,z,0.96,0.92,0.96,if dx< -8 then red else leaf)
                box("Stem",x,3.86,z,0.09,0.25,0.09,oak,wood)
            end
        end
        make("Bakery",8,1.53,5,5.3,2.52,2.6,oak,planks)
        for n=1,3 do
            ball("Loaf",4.8+1.6*n,3.08,5,1.3,1.1,2.15,gold)
        end
        make("Chiller",9,2.56,0,4.6,4.58,2.3,dark,metal)
        box("CoolGlass",9,3.3,1.225,4.57,2.8,0.15,sky,glass).Transparency=0.68
        for n=1,4 do
            box("Juice",6.5+n,2.97,1.02,0.72,1.87,0.35,if n%2==0 then gold else coral)
            box("JuiceCap",6.5+n,4,1.02,0.35,0.2,0.25,cream)
        end
    elseif id=="clothes" then
        make("FittingWall",-6.5,4.3,-5.7,0.26,8.1,4.5,navy,metal)
        make("Curtain",-10.9,4.18,-3.3,2.2,7.82,0.18,coral,Enum.Material.Fabric)
        make("WardrobeRail",9,5.4,-3,4.7,0.11,0.11,stone,metal)
        for _,x in {6.72,11.28} do
            make("RackUpright",x,2.8125,-3,0.14,5.085,0.14,dark,metal)
            make("RackFoot",x,0.36,-3,0.34,0.18,2.2,dark,metal)
        end
        make("CurtainRail",-9.25,8.15,-3.3,5.5,0.2,0.28,dark,metal)
        make("CurtainReturn",-6.5,8.15,-3.45,0.26,0.2,0.58,dark,metal)
        for i=1,3 do
            box("Hanger",6.6+i*1.15,5.105,-3,0.13,0.5,1.87,oak,wood)
            box("Jacket",6.6+i*1.15,3.27,-3,0.74,3.31,2.18,if i==2 then teal else navy,Enum.Material.Fabric)
        end
        for _,x in {-8,8} do
            local fabric=if x<0 then coral else navy
            make("Plinth",x,0.56,4.4,4.65,0.58,3.35,dark,metal)
            box("Mannequin",x,4.2,4.4,2.36,2.67,1.28,fabric)
            for _,k in {-1,1} do
                box("Sleeve",x+k*1.5,4.08,4.4,0.64,2.45,0.96,fabric)
                box("Trouser",x+k*0.62,1.86,4.4,0.94,2.02,1.1,if x<0 then dark else navy)
            end
            ball("Dummy",x,6.19,4.4,1.67,1.74,1.67,cream)
            if x>0 then
                ball("Cap",x,6.73,4.4,1.82,1,1.82,gold)
                box("Visor",x,6.67,5.35,1.62,0.11,1,gold)
                box("WorkwearStripe",x,4.86,5.065,2.36,0.28,0.08,gold)
            end
        end
    elseif id=="hardware" then
        make("TimberRack",-9,1,4.1,5,1.46,3.56,dark,metal)
        for n=1,4 do
            box("OakSample",-12.2+n*1.24,4.13,4.1,1.08,4.8,1.1,if n%2==0 then cream else oak,planks)
        end
        make("TileRack",9,3.2,3,5.1,5.86,1.08,dark,metal)
        for j=0,1 do
            for k=0,1 do
                box("TileSample",7.77+j*2.46,1.8+k*2.82,3.62,2.32,2.67,0.16,
                    if j==k then stone else cream,Enum.Material.Marble)
            end
        end
        make("ColourBench",9,0.84,5.41,5.16,1.14,1.81,oak,planks)
        for n,c in {teal,gold,coral} do
            local x=5.8+n*1.6
            local paint=box("PaintTin",x,2.265,5.4,1.71,1.42,1.42,c,metal)
            paint.Shape=Enum.PartType.Cylinder
            paint.Orientation=v(0,0,90)
            local tin=box("PaintLid",x,3.185,5.4,0.16,1.55,1.55,cream,metal)
            tin.Shape=Enum.PartType.Cylinder
            tin.Orientation=v(0,0,90)
        end
    elseif id=="toys" then
        make("ToyIsland",-8.5,1.27,4,5.9,2,4,teal,metal)
        box("MiniTram",-8.5,3.47,4,5.46,2.1,2.3,coral)
        box("Trolley",-8.5,4.61,4,3,0.18,1.36,dark,metal)
        for n=1,4 do box("MiniWindow",-11.7+n*1.28,3.75,5.18,1.05,0.91,0.09,sky) end
        for _,x in {-10,-7} do
            for _,z in {2.89,5.11} do ball("MiniWheel",x,2.64,z,0.78,0.78,0.33,dark) end
        end
        make("ToyIsland",8.6,1.27,4.5,5.8,2,3.3,teal,metal)
        box("MiniTug",8.5,2.84,4.5,5,1.14,2.25,navy)
        box("Bridge",8,4.04,4.5,2.6,1.26,1.94,cream)
        box("BridgeWindow",8,4.17,5.5,2,0.59,0.11,dark)
        box("Stack",10.35,4.6,4.5,0.8,2.38,0.86,red)
        make("ToyIsland",8.6,1.17,-2,4.42,1.8,3.1,teal,metal)
        box("Robot",8.6,4,-2,2,2.68,1.6,coral)
        box("RobotHead",8.6,6.14,-2,2.51,1.6,1.83,gold)
        for _,k in {-1,1} do
            box("RobotEye",8.6+k*0.6,6.23,-1.05,0.45,0.48,0.08,dark)
            box("RobotArm",8.6+k*1.34,4,-2,0.68,2,1,dark)
            box("RobotFoot",8.6+k*0.54,2.465,-2,0.92,0.39,1.91,dark)
        end
    else
        for _,k in {-1,1} do
            local x=k*8
            make("Plinth",x,1.43,2,4,2.32,3,dark,metal)
            -- Витринные ПК и серверный шкаф строятся один раз на клиенте в World.
            if id=="civic" then
                box("ModelTower",x,5,2,2.2,4.9,2.2,cream,brick)
                box("Clock",x,6,3.16,1.55,1.55,0.1,teal,metal)
            end
        end
    end
end

local function pavilion(site,slab,sign,interact,terminals,prompts)
    local x,z=site.center.x,site.center.z
    local id=site.id
    local color=stores[id][3]
    local function make(name,dx,y,dz,w,h,d,c,mat)
        return slab(name,x+dx,y,z+dz,w,h,d,c,mat)
    end
    local width,height,depth=site.size.x,site.size.y,site.size.z
    local door=site.opening
    make("PavilionFloor",0,0.125,0,width,0.29,depth,stone,concrete)
    make("Gallery",0,(height+0.27)/2,-depth/2+0.25,width,height-0.27,0.5,cream,brick)
    make("RoofDeck",0,height+0.3,0,width+1,0.6,depth+1,dark,metal)
    for _,k in {-1,1} do
        make("Gallery",k*(width/2-0.25),(height+0.27)/2,0,0.5,height-0.27,depth-1,cream,brick)
        local panelWidth=(width-door.x)/2-0.28
        local w=make("StoreGlass",k*(width/2-panelWidth/2),door.y/2+0.27,depth/2-0.21,
            panelWidth,door.y,0.19,sky,glass)
        w.Transparency=0.73
        make("DoorPost",k*(door.x/2+0.14),door.y/2+0.27,depth/2-0.21,0.28,door.y,0.4,dark,metal)
    end
    for _,k in {-1,1} do
        for _,side in {-1,1} do
            make("ClerestoryFrame",k*(width/2+0.13),9.2,side*4.15,0.26,4.8,6.21,dark,metal)
            make("Clerestory",k*(width/2+0.31),9.2,side*4.15,0.10,4.23,5.75,navy,glass)
            make("ClerestorySill",k*(width/2+0.27),6.67,side*4.15,0.54,0.26,6.48,color,concrete)
        end
        make("RearFrame",k*5.7,9.2,-depth/2-0.13,8.6,4.8,0.26,dark,metal)
        make("RearPane",k*5.7,9.2,-depth/2-0.31,8.1,4.23,0.1,navy,glass)
        make("RearSill",k*5.7,6.67,-depth/2-0.27,8.95,0.26,0.54,color,concrete)
    end
    local beamHeight=height-door.y-0.27
    make("PavilionLintel",0,height-beamHeight/2,depth/2-0.25,width,beamHeight,0.5,dark,metal)
    make("Trim",0,height-beamHeight+0.13,depth/2+0.07,width,0.26,0.14,color,metal)
    make("Awning",0,height-0.35,depth/2+1.15,width+0.7,0.36,2.3,color,metal)
    for _,k in {-1,1} do
        make("AwningBracket",k*(width/2-1.3),height-0.99,depth/2+1.02,0.29,0.92,2.04,dark,metal)
        make("ShopCorner",k*(width/2-0.13),door.y/2+0.27,depth/2-0.16,0.26,door.y,0.43,dark,metal)
        make("WindowBase",k*(width+door.x)/4,0.48,depth/2+0.07,(width-door.x)/2,0.42,0.3,dark,metal)
    end
    showcase(id,function(name,...) return make("Showcase"..name,...) end)
    local counter=site.counter
    slab("DeskTop",counter.x,1.64,counter.z,9.4,2.74,2.2,dark,metal)
    local screen=slab("CityTerminal",counter.x,4.51,counter.z+0.48,5.25,3,0.32,teal,metal)
    -- Кассовый монитор с основанием и отдельным считывателем.
    make("CheckoutHousing",0,4.46,-2.78,5.51,3.14,0.23,dark,metal)
    make("CheckoutLeg",0,3.51,-3.22,0.76,1.02,0.52,stone,metal)
    make("CheckoutFoot",0,3.04,-3.22,2.42,0.08,0.8,dark,metal)
    make("CardReader",3.48,3.23,-2.6,1.19,0.44,1,dark,metal)
    make("CardReaderScreen",3.48,3.47,-2.69,0.82,0.05,0.43,color)
    make("CardSlot",3.48,3.19,-2.08,0.84,0.09,0.04,stone,metal)
    local label=sign(screen,"",cream)
    label.Parent.MaxDistance=13
    local p=Instance.new("ProximityPrompt")
    p.HoldDuration=0.34
    p.MaxActivationDistance=7
    p.ClickablePrompt=true
    p.RequiresLineOfSight=true
    p.Parent=screen
    p.Triggered:Connect(function(visitor) interact(visitor,id) end)
    terminals[id]=screen
    prompts[id]={prompt=p,label=label}
    for _,k in {-1,1} do
        local l=Instance.new("PointLight")
        l.Brightness=0.57
        l.Color=cream:Lerp(color,0.42)
        l.Range=16
        for _,side in {-1,1} do
            make("LightDrop",k*6+side*1.58,(height+11.22)/2,2,0.09,height-11.22,0.09,dark,metal)
        end
        l.Parent=make("ShopLight",k*6,11.12,2,4.7,0.2,0.94,color)
    end
end

local function grounds(slab)
    local paving={greenbelt=leaf,parking=rgb(90,99,107),garden=rgb(176,164,128),square=rgb(179,156,132),
        arcade=rgb(184,175,149),court=rgb(147,154,134)}
    for _,b in L.blocks do
        local x,z=b.center.x,b.center.z
        local w,d=b.size.x,b.size.z
        local mat=if b.kind=="parking" then Enum.Material.Asphalt elseif b.kind=="square" then brick
            elseif b.kind=="court" or b.kind=="greenbelt" then grass else concrete
        slab("Block_"..b.kind,x,0.0175,z,w,0.075,d,paving[b.kind],mat)
    end
    -- Карманы у рынка, городских касс и речного парка. Машины припаркованы.
    for i,lot in L.parking do
        local x,z=lot.center.x,lot.center.z
        local count=math.floor(lot.size.x/9)
        local sign=if lot.reverse then -1 else 1
        for n=0,count do
            local marker=slab("BayMark",x+(n-count/2)*9,0.072,z,0.15,0.034,15,cream,concrete)
            marker.CanCollide,marker.CanTouch,marker.CanQuery=false,false,false
        end
        for n=1,count do
            local u=x+(n-(count+1)/2)*9
            slab("WheelStop",u,0.24,z-sign*7.35,5.62,0.37,0.36,stone,concrete)
            if n~=(i%count+1) and not (count>=5 and n%3==0) then continue end
            local paint=({navy,coral,teal,cream})[(n+i)%4+1]
            slab("ParkedCar",u,1.955,z,6.45,1.8,12.7,paint,metal)
            slab("CabinGlass",u,3.83,z-sign*0.76,5.9,1.95,7.82,dark,glass)
            slab("CarRoof",u,4.985,z-sign*0.76,6.08,0.36,8.05,paint,metal)
            for _,k in {-1,1} do
                slab("CarPillar",u+k*2.965,3.83,z-sign*0.76,0.12,1.95,0.37,paint,metal)
                for _,j in {-1,1} do
                    local wheel=slab("RoadWheel",u+k*3.11,1.185,z+j*4.02,0.72,2.26,2.26,dark,metal)
                    wheel.Shape=Enum.PartType.Cylinder
                    slab("WheelHub",u+k*3.49,1.185,z+j*4.02,0.08,1.23,1.23,stone,metal).Shape=Enum.PartType.Cylinder
                    slab("CarLens",u+k*2.19,2.25,z+j*6.43,1.56,0.59,0.16,if j==sign then cream else red,glass)
                end
            end
        end
    end
    -- Крытые рыночные прилавки с тентом, стойками и цветочными лотками.
    for _,p in {{-96,-4},{-76,-4},{-24,-154},{123,-98.5},{165,-7},{2,-264}} do
        local x,z=table.unpack(p)
        slab("MarketBench",x,1.665,z,10.8,3.22,4.2,oak,planks)
        for _,side in {-1,1} do
            slab("StallPost",x+side*5.12,6.16,z,0.39,5.77,0.39,dark,metal)
            slab("StallRafter",x+side*5.12,9.245,z,0.44,0.4,6.6,oak,wood)
        end
        for j=-3,3 do
            slab("Canvas",x+j*1.78,9.565,z,1.78,0.24,7.3,if j%2==0 then coral else cream,Enum.Material.Fabric)
        end
        for j=-1,1 do
            slab("MarketCrate",x+j*3,3.62,z,2.74,0.69,2.5,cream,planks)
            slab("Posies",x+j*3,4.1,z,2.38,0.3,2.15,if j==0 then gold else leaf,grass)
        end
    end
end

local function gardens(slab)
    -- Силуэт и единственная коллизия дерева постоянны. Толстый конец у земли.
    for _,t in L.trees do
        local x,y,z=L.trunk(t)
        local trunk=slab("Trunk",(t.x+x)/2,(t.base+y)/2,(t.z+z)/2,t.trunk,t.width,t.width,
            if t.kind=="birch" then cream else oak,wood)
        trunk.Shape=Enum.PartType.Cylinder
        trunk.Orientation=v(0,math.deg(t.angle),90+math.deg(t.lean))
    end
    for _,g in L.gardens do
        local x,z=g.x,g.z
        for side=-1,1,2 do
            local d=(g.d-6.2)/2
            slab("FlowerBed",x,0.2875,z+side*(3.1+d/2),g.w,0.465,d,leaf,grass)
            if g.w<14 or g.d<24 or side<0 then continue end
            local u=x+g.w/4
            local seat=slab("ParkBench",u,1.85,z+4.22,7.4,0.46,2.08,oak,planks,"Seat")
            slab("BenchSlats",u,2.96,z+5.33,7.4,2.38,0.24,oak,planks)
            for _,dx in {-2.94,2.94} do slab("Stool",u+dx,1.07,z+4.22,0.52,1.1,1.73,dark,metal) end
        end
    end
    local pool=L.fountain
    local x,z=pool.center.x,pool.center.z
    slab("Fountain",x,0.735,z,pool.size.x,1.36,pool.size.z,stone,brick)
    slab("BasinWater",x,1.495,z,13,0.16,11,teal,glass)
    slab("Monument",x,4.73,z,3.11,6.31,3.11,cream,concrete)
    slab("Crown",x,8.585,z,4.78,1.4,4.78,gold,metal)
    for _,p in L.lookouts do
        -- Навес на западе у судов и видовая площадка внутри петли T1.
        local x,z=p.x,p.z
        slab("LookoutRoof",x,9.86,z-1.6,13,0.46,7,teal,metal)
        for _,side in {-1,1} do
            slab("LookoutRafter",x+5.25*side,9.44,z-1.6,0.46,0.38,6.8,oak,wood)
        end
        slab("LookoutSeat",x,1.57,z,8.3,0.46,1.7,oak,wood,"Seat")
        slab("LookoutBack",x,2.52,z+0.93,8.3,2.14,0.23,dark,metal)
        for k=-1,1,2 do
            slab("LookoutPost",x+5.25*k,4.615,z,0.37,9.27,0.37,dark,metal)
            slab("LookoutFoot",x+3.1*k,0.66,z,0.46,1.36,1.48,dark,metal)
        end
    end
    for _,bike in L.bikes do
        for n=1,3 do
            local x,z=bike.x+2.5*n,bike.z
            for _,k in {-1,1} do slab("CycleStand",x,1.23,z+1.6*k,0.2,2.5,0.2,dark,metal) end
            slab("CycleBar",x,2.58,z,0.2,0.2,3.4,teal,metal)
        end
    end
end
function District.new(path,part,sign,interact)
    local terminals,prompts={},{}
    local function slab(id,x,y,z,w,h,d,c,mat,kind)
        local b=part(x,y,z,w,h,d,c,mat,kind)
        b.Name=id
        return b
    end
    waterfront(path,slab)
    streets(path,slab)
    grounds(slab)
    gardens(slab)
    for id,site in L.shops do
        if not StoreCatalog.stores[id] or StoreCatalog.enabled.shops then
            pavilion(site,slab,sign,interact,terminals,prompts)
        end
    end
    controls[terminals]=prompts
    District.localize(terminals,true)
    return terminals
end
return District
