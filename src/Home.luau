-- Апартаменты и механизмы. Каждая подвижная створка вращается вокруг своей оси.
local StoreCatalog=require(game:GetService("ReplicatedStorage"):WaitForChild("StoreCatalog"))
local Home={}
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local slate,oak,ivory,teal=rgb(54,73,93),rgb(148,99,63),rgb(177,168,149),rgb(50,121,122)
local silver,porcelain,coal=rgb(157,171,180),rgb(217,222,226),rgb(31,40,47)
local metal,wood,tile=Enum.Material.Metal,Enum.Material.WoodPlanks,Enum.Material.Marble
local fabric=Enum.Material.Fabric
local function model(name,parent)
    local m=Instance.new("Model")
    m.Name=name
    m.Parent=parent
    return m
end
-- Корпус несёт всю сборку, декоративные части не создают собственных столкновений.
function Home.attach(base,b)
    local joint=Instance.new("WeldConstraint")
    joint.Part0=base
    joint.Part1=b
    joint.Parent=b
    b.Massless=true
    b.Anchored=false
end
function Home.new(parent,origin,action,locale)
    local home=model("Apartment",parent)
    local room=home
    local assembly
    local function group(name)
        assembly=if name then model(name,room) else nil
    end
    local function part(name,x,y,z,w,h,d,color,mat,kind,orientation)
        local b=Instance.new(kind or "Part")
        b.Name=name
        b.Anchored=true
        b.Position=origin+v(x,y,z)
        b.Size=v(w,h,d)
        if orientation then b.Orientation=orientation end
        b.Material=mat or Enum.Material.SmoothPlastic
        b.Color=color
        b.Parent=assembly or room
        if assembly then
            if assembly.PrimaryPart then
                if kind~="Seat" then b.CanCollide=false end
                Home.attach(assembly.PrimaryPart,b)
            else assembly.PrimaryPart=b end
        end
        return b
    end
    local function label(b,text)
        local board=Instance.new("SurfaceGui")
        board.Face=Enum.NormalId.Front
        board.LightInfluence=0.65
        board.Parent=b
        local title=Instance.new("TextLabel")
        title.BackgroundTransparency=1
        title.Size=UDim2.fromScale(1,1)
        title.Font=Enum.Font.GothamBold
        title.TextScaled=true
        title.TextColor3=porcelain
        title.Text=text
        title.Parent=board
        return title
    end
    local targets,prompts,lights,doors={},{},{},{}
    local function trigger(b,id,range,hold)
        local p=Instance.new("ProximityPrompt")
        p.Name=id.."Prompt"
        p.Enabled=true
        p.ObjectText=""
        p.RequiresLineOfSight=id~="door" and id~="street" and id~="garage" and id~="sleep" and id~="alarm"
        p.MaxActivationDistance=range
        p.HoldDuration=hold
        p.ClickablePrompt=true
        p.Triggered:Connect(function(visitor) action(visitor,id) end)
        p.Parent=b
        targets[id]=b
        prompts[id]=p
        return p
    end
    -- Панель открывается на сервере. Через стены её не активируют даже при малой дистанции.
    local zones={}
    local function zone(b,id,ru,en,range,key)
        if not StoreCatalog.enabled.home then return end
        local prompt=trigger(b,id,range,0.42)
        prompt.KeyboardKeyCode=key or Enum.KeyCode.E
        zones[id]={ru,en}
        return prompt
    end
    local function stripLight(b,range,brightness,color)
        local l=Instance.new("PointLight")
        l.Shadows=false
        l.Color=color
        l.Range=range
        l.Brightness=brightness
        l.Parent=b
        return l
    end
    local function light(id,x,z,sx,sz)
        group("Fixture")
        local ceiling=part("Pendant",x,10.6,z,2.4,0.28,1.3,rgb(192,168,128))
        part("Cord",x,11.77,z,0.08,2.06,0.08,slate)
        group()
        local lamp=Instance.new("PointLight")
        lamp.Brightness=0.68
        lamp.Range=13
        lamp.Color=rgb(255,230,202)
        lamp.Shadows=false
        lamp.Enabled=true
        lamp.Parent=ceiling
        local switch=part("Switch",sx,4,sz,0.55,0.72,0.15,teal,metal)
        switch.Name=id.."Switch"
        switch.CFrame=cf(origin+v(sx,4,sz))
        switch.CanCollide=false
        switch.CanTouch=false
        lights[id]=lamp
        trigger(switch,id,3.8,0.2)
    end
    local function hinge(id,leaf,dx,dy,degrees,seconds,depth)
        local center=leaf.Position
        local pivot=cf(center+v(dx,dy,depth or 0))
        doors[id]={leaf=leaf,phase=0,open=false,duration=seconds,pose=function(t)
            local a=math.rad(degrees)*t*t*(3-2*t)
            return pivot*rot(if dy~=0 then a else 0,if dx~=0 then a else 0,0)*cf(-dx,-dy,-(depth or 0))
        end}
    end
    room=model("Entryway",home)
    for _,side in {-1,1} do
        part("GarageWall",side*9.5,7,13,13,14,1,slate,Enum.Material.Brick)
        part("Frame",side*2.9,4.5,13,0.2,9,1,oak,wood)
        part("DoorStop",side*2.74,4.45,12.9,0.12,8.9,0.16,oak,wood)
    end
    local finishWall=part("FinishWall",15.75,6.6,25,0.5,13.2,24,rgb(223,214,195))
    part("HallWall",-15.75,6.6,13.6,0.5,13.2,1.2,ivory)
    part("HallWall",-15.75,6.6,28.2,0.5,13.2,17.6,ivory)
    part("StreetHeader",-15.75,11.1,16.8,0.5,4.2,5.2,ivory)
    part("Lintel",0,11.5,13,6,5,1,slate)
    part("DoorHeader",0,8.94,13,5.6,0.12,1,oak,wood)
    local finishFloor=part("FinishFloor",0,-0.27,25.15,32,0.6,24,rgb(168,126,86),wood)
    -- Секции заднего фасада с настоящими оконными проёмами и кирпичным цоколем.
    local brick=Enum.Material.Brick
    local plaster=rgb(223,214,195)
    local terra=rgb(149,76,58)
    part("PlinthBrick",0,1.1,37,32,2.2,0.6,terra,brick)
    part("BackWall",0,3.8,37,32,3.2,0.6,plaster)
    part("BackWall",0,11.18,37,32,3.56,0.6,plaster)
    local edge=-16
    for _,x in {-10.3,-0.7,12.1} do
        local left=x-2.52
        part("WindowPier",(left+edge)/2,7.4,37,left-edge,4,0.6,plaster)
        edge=x+2.52
        local glass=part("ApartmentWindow",x,7.4,37,5.04,4,0.12,rgb(149,203,219),Enum.Material.Glass)
        glass.Transparency=if x>10 then 0.19 else 0.71
        for _,k in {-1,0,1} do part("WindowMullion",x+2.45*k,7.4,37,0.14,4,0.52,slate,metal) end
        for _,k in {-1,1} do part("WindowTrim",x,7.4+1.93*k,37,5.04,0.14,0.54,slate,metal) end
        part("WindowSill",x,5.31,37.34,5.51,0.15,0.46,oak,wood)
    end
    part("WindowPier",(edge+16)/2,7.4,37,16-edge,4,0.6,plaster)
    part("Roof",0,13.12,25,32,0.65,24,ivory)
    part("Runner",0,0.065,16.9,27,0.05,3.8,teal,fabric)
    -- Два ската над мастерской и домом, заделка фронтонов от общей линии карниза.
    room=model("HouseExterior",home)
    do
        local rise,run=5.8,25.25
        local slope=math.atan(rise/run)
        local span=math.sqrt(rise^2+run^2)
        part("Cornice",0,13.93,25.45,32,1.04,23.9,plaster)
        for _,side in {-1,1} do
            local angle=math.deg(slope)*side
            local roof=part("RoofSlope",0,14.53+rise/2,11.95+side*run/2,34.2,0.31,span+1.2,terra,brick,nil,v(angle,0,0))
            roof.CanCollide=false
            for j=1,5 do
                local t=j/5
                local y=14.75+rise*(1-t)
                part("TileBand",0,y,11.95+side*run*t,34.22,0.16,0.14,rgb(121,60,46),brick,nil,v(angle,0,0)).CanCollide=false
            end
            for _,endSide in {-1,1} do
                part("HouseGable",endSide*15.8,14.48+rise/2,11.95+side*run/2,0.4,rise,run,plaster,brick,
                    "WedgePart",v(0,if side==-1 then 0 else 180,0))
            end
            part("RainGutter",0,14.29,11.95+side*(run+0.69),34.2,0.29,0.23,coal,metal)
            part("SideBrick",side*16.52,1.26,-7.7,0.065,2.5,10.15,terra,brick)
            part("SidePlaster",side*16.52,8.24,-7.7,0.065,11.43,10.15,plaster)
        end
        part("RidgeTile",0,20.47,11.95,34.31,0.36,0.49,terra,brick)
        part("GateTrim",16.56,11.76,4,0.16,0.27,13.3,slate,metal)
        for _,z in {-2.83,10.87} do
            local sconce=part("GateSconce",16.68,8.74,z,0.36,1.24,0.4,slate,metal)
            stripLight(sconce,11,0.34,rgb(255,215,159))
        end
    end
    room=home
    group("Entrance")
    local door=part("OakDoor",0,4.455,12.66,5.6,8.85,0.32,oak,wood)
    for _,side in {-1,1} do
        part("Grip",2.18,4,12.66+side*0.24,0.2,1.5,0.16,slate,metal)
    end
    group()
    for _,y in {0.6,2.7,6.2,8.28} do
        local pin=part("Hinge",-2.8,y,12.5,0.58,0.18,0.18,silver,metal,nil,v(0,0,90))
        pin.Shape=Enum.PartType.Cylinder
        pin.CanCollide=false
    end
    trigger(part("DoorControl",-2.96,4,12.94,0.24,0.6,1.18,silver,metal),"door",6.4,0.45)
    hinge("door",door,-2.8,0,90,0.82,-0.16)
    -- Сторона петель в коридоре. Обе двери идут к входящему игроку.
    group("StreetEntrance")
    local street=part("StreetDoor",-15.65,4.515,16.8,0.3,8.95,5.2,teal,metal)
    for _,side in {-1,1} do
        part("StreetGrip",-15.65+side*0.25,4,18.86,0.2,1.4,0.16,silver,metal)
        part("StreetPanel",-15.65+side*0.17,6.92,16.8,0.04,2.52,4.32,slate,metal)
        for k=-1,1 do
            part("StreetPane",-15.65+side*0.20,6.92,16.8+1.36*k,0.04,2.17,1.16,rgb(118,156,169),Enum.Material.Glass)
        end
    end
    group()
    for _,y in {0.66,2.74,6.23,8.31} do
        local pin=part("StreetPin",-15.5,y,14.2,0.52,0.16,0.16,silver,metal,nil,v(0,0,90))
        pin.Shape=Enum.PartType.Cylinder
        pin.CanCollide=false
    end
    trigger(part("StreetButton",-15.75,4,19.65,0.72,0.64,0.29,silver,metal),"street",6.5,0.42)
    hinge("street",street,0.15,0,90,0.8,-2.6)

    -- Полотно на роликах. Секция идёт вверх, затем по дуге под потолок.
    room=model("Shutter",home)
    part("SideWall",16,7,-7.75,1,14,10.5,ivory)
    part("SideWall",16,7,11.75,1,14,2.5,ivory)
    part("GateHeader",16,12,4,1,4,13,ivory)
    for _,z in {-2.65,10.65} do
        part("Guide",15.23,5,z,0.54,10,0.3,slate,metal)
        part("OverheadRail",10.35,11.76,z,9.5,0.21,0.3,silver,metal)
    end
    local control=part("GateButton",15.94,4,11.28,1.32,0.76,0.57,teal,metal)
    trigger(control,"garage",7.5,0.6)
    local rattle=Instance.new("Sound")
    rattle.Name="RollerSound"
    rattle.SoundId="rbxasset://sounds/action_footsteps_plastic.mp3"
    rattle.Volume=0.32
    rattle.Looped=true
    rattle.PlaybackSpeed=0.72
    rattle.RollOffMode=Enum.RollOffMode.LinearSquare
    rattle.RollOffMinDistance=4
    rattle.RollOffMaxDistance=32
    rattle.Parent=control
    local slats={}
    for i=1,10 do
        local window=i==8
        local trim=if window then rgb(120,169,186) elseif i==1 then slate else rgb(105,124,141)
        local panel=part(if i==1 then "GarageDoor" else "GateSlat",15.36,i-0.5,4,0.19,0.985,12.94,trim,
            if window then Enum.Material.Glass else metal)
        if window then panel.Transparency=0.37 end
        slats[i]=panel
    end
    -- Неподвижная преграда держит проём закрытым, пока снизу нет места для аватара.
    local clearance=part("GateClearance",15.57,4,4,0.12,8,12.95,slate)
    clearance.Transparency=1
    clearance.CanTouch=false
    local gate={leaf=slats[1],phase=0,open=false,duration=2.4}
    doors.garage=gate
    function gate.block(value)
        for _,slat in slats do slat.CanCollide=value end
    end
    function gate.apply(t)
        local radius=1.76
        local roll=10.95*t*t*(3-2*t)
        clearance.CanCollide=roll<7.6
        for n,b in slats do
            local y=n-0.5+roll
            local a=math.clamp((y-10)/radius,0,math.pi/2)
            local x=15.36-radius*(1-math.cos(a))-math.max(0,y-10-radius*math.pi/2)
            b.CFrame=cf(origin+v(x,math.min(y,10)+radius*math.sin(a),4))*rot(0,0,a)
        end
    end
    room=home
    local kiosk=part("TramPass",10,4.3,11.82,2.6,3,0.56,rgb(34,99,170),metal)
    label(kiosk,"T1")
    trigger(kiosk,"quay",6,0.65)
    local direct=part("Express",6.4,4.3,11.82,2.4,2.1,0.56,teal,metal)
    label(direct,"T1  ›")
    trigger(direct,"ride",4.4,0.75)
    -- Экран состояния остаётся внутри гаража. Скрытый короб проходит над рабочей зоной.
    room=model("WorkshopWall",home)
    part("CableTrunk",-8.7,9.86,12.34,12,0.24,0.24,coal,metal)
    part("CableFeed",-8.7,9.21,12.34,0.24,1.06,0.24,coal,metal)
    part("ScreenFrame",-8.7,6.75,12.31,7.25,4,0.34,slate,metal)
    local monitors={}
    for i=1,2 do
        local panel=part("Telemetry",-8.7,9-1.5*i,12.08,6.82,1.40,0.1,coal)
        local readout=label(panel,"")
        readout.Name="FarmReadout"..i
        readout.Parent.MaxDistance=24
        monitors[i]=readout
    end
    part("ServiceBench",-8.7,2.95,11.34,7.5,0.3,2.2,oak,wood)
    for _,x in {-11.43,-5.97} do
        part("ToolCabinet",x,1.49,11.49,1.83,2.62,1.9,slate,metal)
        for j=1,3 do part("DrawerPull",x,j*0.79,10.46,1.31,0.09,0.14,silver,metal) end
    end
    local glow=part("WorkbenchBar",-8.7,4.63,12.02,6.8,0.085,0.32,rgb(246,219,182))
    local workLight=stripLight(glow,8,0.48,rgb(255,222,192))
    part("CollectibleShelf",-14.43,3.81,-2.86,2.02,0.2,6.72,oak,wood)
    for _,z in {-5.6,-0.21} do
        part("Bracket",-14.56,3.57,z,1.82,0.24,0.18,coal,metal)
    end
    local collection=part("ShelfControl",-13.42,3.54,-2.86,0.12,0.47,0.96,teal,metal)
    zone(collection,"shelf","Полка миниатюр","Miniature shelf",5)
    room=home
    light("hall",-1,17,-6,13.575)
    local controlPanel=part("HousePanel",5.2,4.2,13.62,1.57,1.08,0.22,slate,metal)
    zone(controlPanel,"lighting","Умный дом","Smart home",4)
    for i=1,3 do part("SceneKey",4.4+i*0.4,4.2,13.755,0.25,0.49,0.05,if i==1 then teal else ivory) end
    local surfaces=part("FinishControl",15.4,4,16.78,0.18,1.85,1.96,coal,metal)
    for i,c in {oak,teal,porcelain} do
        part("Swatch",15.284,4,15.71+i*0.53,0.045,1.53,0.43,c,if i==1 then wood else tile)
    end
    zone(surfaces,"finishes","Отделка","Finishes",4)
    for _,x in {-4,8.8} do part("Partition",x,6.5,28.5,0.4,13,17,ivory) end
    for _,p in {{-13.9,3.2},{-5.45,2.9},{-2.55,3.1},{6.5,4.6},{9.26,0.72},{15.15,0.7}} do
        part("HallPartition",p[1],4.6,20,p[2],9.2,0.45,ivory)
    end
    part("Header",0,10.96,20,31,3.75,0.46,ivory)
    room=model("Bedroom",home)
    light("bedroom",-10,29,-6.25,20.3)
    part("Wardrobe",-14.57,4.34,23.84,1.8,8.59,6.34,oak,wood)
    for _,z in {22.33,25.36} do
        part("WardrobeLeaf",-13.59,4.34,z,0.14,8.12,2.96,plaster)
        part("WardrobeHandle",-13.44,4.2,23.85+(if z<23 then -0.22 else 0.22),0.14,1.95,0.085,coal,metal)
    end
    local closet=part("WardrobeButton",-13.4,5.74,23.86,0.1,0.53,0.61,teal,metal)
    zone(closet,"wardrobe","Гардероб","Wardrobe",5)
    group("BedFrame")
    part("Bed",-10.7,0.79,32,6.3,1.5,8,oak,wood)
    part("Headboard",-10.7,2.28,36,6.4,4.5,0.36,teal,fabric)
    part("Mattress",-10.7,1.94,31.9,6.18,0.8,7.8,ivory,fabric).CanCollide=true
    local blanket=part("Quilt",-10.7,2.48,30.85,6.3,0.34,5.65,rgb(83,152,156),fabric)
    for _,x in {-12.15,-9.25} do part("Pillow",x,2.59,34.8,2.72,0.55,1.56,ivory,fabric) end
    trigger(blanket,"sleep",6.6,1.25)
    group("Nightstand")
    part("Bedside",-6,1.42,34.95,2.4,2.8,2.3,oak,wood)
    local alarm=part("AlarmClock",-6,3.25,34.6,1.87,0.86,0.67,slate,metal)
    part("Snooze",-6,3.73,34.61,0.89,0.1,0.31,teal)
    local display=label(alarm,"07:00")
    trigger(alarm,"alarm",4.4,0.35)
    group()
    room=model("Kitchen",home)
    light("kitchen",2,29,5.4,20.3)
    -- Чаша собрана из дна и бортиков. Сверху остаётся полость до металлического слива.
    local function basin(x,z,w,d,bathroom)
        local function piece(id,u,y,f,width,h,depth,c,material,tilt)
            local p=part(id,x+(if bathroom then f else u),y,z+(if bathroom then u else f),
                if bathroom then depth else width,h,if bathroom then width else depth,c or porcelain,material,nil,tilt)
            p.Reflectance=if material then 0.13 else 0.046
            return p
        end
        local y=3.12
        piece(if bathroom then "Washbasin" else "Basin",0,y,0,w,0.16,d).CanCollide=true
        for _,k in {-1,1} do
            piece("BasinSide",k*(w/2-0.135),3.42,0,0.27,0.44,d).CanCollide=true
        end
        piece("FrontLip",0,3.42,-d/2+0.12,w-0.54,0.44,0.24).CanCollide=true
        piece("TapDeck",0,3.42,d/2-0.25,w-0.54,0.44,0.5)
        for i,r in {0.35,0.22,0.1} do
            local ring=part("Drain",x,3.21+i*0.016,z,0.025,r,r,if i==2 then coal else silver,metal,nil,v(0,0,90))
            ring.Shape=Enum.PartType.Cylinder
        end
        local back=d/2-0.24
        piece("FaucetBase",0,3.7,back,0.34,0.12,0.34,silver,metal)
        piece("Faucet",0,4.09,back,0.15,0.66,0.15,silver,metal)
        piece("Lever",0.24,3.99,back,0.34,0.09,0.11,silver,metal)
        local radius=back*0.49
        for i=1,12 do
            local a=(i-0.5)*math.pi/12
            local tilt=if bathroom then v(0,0,math.deg(a)) else v(-math.deg(a),0,0)
            piece("SwanNeck",0,4.42+radius*math.sin(a),back-radius*(1-math.cos(a)),
                0.15,2*radius*math.sin(math.pi/24)+0.018,0.15,silver,metal,tilt)
        end
        piece("Aerator",0,4.32,back-2*radius,0.18,0.2,0.18,slate,metal)
    end
    group("Sink")
    part("Cupboard",-1.56,1.535,35,3.72,3.01,3.1,teal)
    part("Pull",-1.56,2.5,33.38,1.2,0.1,0.16,slate,metal)
    basin(-1.56,35,3.83,3.2,false)
    local kitchen=room
    room=model("Range",kitchen)
    group("Cooker")
    -- Настоящая камера. Между стенками, рейками и дверью нет сплошного корпуса.
    part("OvenFloor",2.3,0.24,35,3.56,0.42,3.12,coal,metal)
    part("OvenBack",2.3,1.59,36.46,3.14,2.28,0.2,coal,metal).CanCollide=true
    for _,side in {-1,1} do
        part("OvenSide",2.3+side*1.675,1.59,35,0.21,2.28,3.12,slate,metal).CanCollide=true
        for _,y in {0.88,1.33,1.98} do
            part("OvenGuide",2.3+side*1.47,y,34.92,0.2,0.06,2.61,silver,metal)
        end
    end
    for i=-4,4 do part("OvenGrate",2.3+i*0.32,1.3,34.92,0.055,0.06,2.6,silver,metal) end
    for _,z in {33.61,36.23} do part("RackRail",2.3,1.3,z,2.83,0.06,0.07,silver,metal) end
    part("BakingTray",2.3,1.415,34.92,2.88,0.11,2.57,rgb(70,80,87),metal)
    part("TrayLip",2.3,1.525,33.66,2.88,0.11,0.05,silver,metal)
    local ovenLight=stripLight(part("OvenBulb",2.3,2.53,36.31,0.76,0.18,0.1,ivory),4,0.62,rgb(255,172,87))
    ovenLight.Enabled=false
    part("Cooktop",2.3,3.1,35,3.56,0.74,3.12,silver,metal).CanCollide=true
    for _,x in {1.49,3.11} do
        for _,z in {34.25,35.7} do
            part("Hob",x,3.53,z,0.12,1.14,1.14,coal,metal,nil,v(0,0,90)).Shape=Enum.PartType.Cylinder
        end
    end
    part("Controls",2.3,3.09,33.36,3.45,0.62,0.16,slate,metal)
    for _,x in {0.99,1.56,3.04,3.61} do
        part("Knob",x,3.09,33.18,0.2,0.39,0.39,silver,metal,nil,v(0,90,0)).Shape=Enum.PartType.Cylinder
    end
    local timer=part("TimerButton",2.3,3.09,33.22,0.68,0.23,0.12,teal)
    zone(timer,"cooking","Выпечка","Baking",5,Enum.KeyCode.R)
    group("OvenDoor")
    local oven=part("OvenGlass",2.3,1.58,33.31,2.92,1.78,0.09,slate,Enum.Material.Glass)
    oven.Transparency=0.55
    for _,side in {-1,1} do
        part("OvenUpright",2.3+side*1.58,1.58,33.31,0.24,1.78,0.21,silver,metal)
        part("OvenEdge",2.3,1.58+side*1.01,33.31,3.4,0.24,0.21,silver,metal)
    end
    part("OvenHandle",2.3,2.57,33.09,2.81,0.17,0.23,coal,metal)
    hinge("oven",oven,0,-1.13,-83,0.53,-0.105)
    trigger(oven,"oven",4.6,0.38).UIOffset=Vector2.new(0,40)
    group("Overhead")
    part("UpperStorage",2.95,7.55,35.97,2.63,3.4,1.4,oak,wood)
    for _,x in {2.31,3.59} do part("CabinetPanel",x,7.56,35.22,1.24,3.2,0.1,plaster) end
    local kitchenLight=stripLight(part("TaskStrip",2.95,5.79,35.43,2.44,0.12,0.19,ivory),8,0.48,rgb(255,222,177))
    room=model("FridgeSet",kitchen)
    group("Refrigerator")
    part("FridgeBase",6.29,0.36,34.97,3.48,0.22,3.15,silver,metal)
    part("FridgeTop",6.29,7.92,34.97,3.48,0.22,3.15,silver,metal).CanCollide=true
    part("CoolerBack",6.29,4.14,36.455,3.12,7.34,0.18,porcelain).CanCollide=true
    for _,side in {-1,1} do
        part("CoolerSide",6.29+1.65*side,4.14,34.97,0.18,7.34,3.15,silver,metal).CanCollide=true
        for _,dz in {-1.26,1.26} do part("Foot",6.29+1.35*side,0.14,34.97+dz,0.32,0.22,0.32,coal) end
    end
    part("FreezerDivider",6.29,5.55,34.88,3.12,0.15,2.97,porcelain).CanCollide=true
    for _,y in {1.4,2.87,4.36,6.91} do
        local rack=part("Rack",6.29,y,35.07,3.12,0.09,2.43,rgb(165,211,228),Enum.Material.Glass)
        rack.Transparency=0.36
        part("RackTrim",6.29,y,33.81,3.12,0.105,0.09,silver,metal)
    end
    local function drawer(x,y,z,w,h,d)
        part("ClearDrawer",x,y,z,w,h,d,rgb(157,212,220),Enum.Material.Glass).Transparency=0.49
    end
    drawer(6.29,0.53,35.07,2.98,0.1,2.31)
    for _,side in {-1,1} do
        drawer(6.29+1.44*side,0.94,35.07,0.1,0.72,2.31)
        drawer(6.29,0.94,35.07+1.1*side,2.78,0.72,0.11)
    end
    local pad=part("ColdControl",4.42,3.94,33.25,0.25,0.73,0.42,teal,metal)
    zone(pad,"fridgeStore","Хранение","Cold storage",4.8,Enum.KeyCode.G)
    local coldLights={}
    for _,spec in {{"freezer",6.79,2.44},{"fridge",2.88,5.26}} do
        local key,y,h=spec[1],spec[2],spec[3]
        group()
        local bulb=part(key.."Bulb",6.29,y+h/2-0.44,36.31,1.25,0.11,0.09,porcelain)
        coldLights[key]=stripLight(bulb,5,0.62,rgb(201,239,255))
        coldLights[key].Enabled=false
        group(key.."Panel")
        local panel=part("FridgeDoor",6.29,y,33.15,3.48,h,0.28,silver,metal)
        part("FridgeGrip",4.91,y,32.89,0.16,h*0.61,0.24,coal,metal)
        for _,s in {-1,1} do
            part("Gasket",6.29+1.63*s,y,33.343,0.11,h-0.19,0.105,coal)
            part("Gasket",6.29,y+s*(h/2-0.05),33.343,3.37,0.095,0.105,coal)
        end
        for _,base in (if key=="fridge" then {0.72,2.3,3.83} else {5.95}) do
            part("DoorPocket",6.29,base,33.48,2.57,0.1,0.38,porcelain)
            part("PocketRail",6.29,base+0.29,33.625,2.57,0.48,0.09,porcelain).Transparency=0.47
            for _,side in {-1,1} do part("PocketEnd",6.29+side*1.24,base+0.29,33.435,0.09,0.48,0.29,porcelain) end
        end
        if key=="freezer" then label(part("Brand",7.13,7.42,32.99,1.1,0.32,0.04,slate),"NIVA") end
        hinge(key,panel,1.74,0,-91,0.58,-0.14)
        trigger(panel,key,5.5,0.32).KeyboardKeyCode=if key=="freezer" then Enum.KeyCode.F else Enum.KeyCode.E
        if key=="freezer" then prompts[key].UIOffset=Vector2.new(0,-46) end
    end
    room=kitchen
    group("DiningSet")
    local tableTop=part("BreakfastTable",2.25,2.9,26.35,4.1,0.26,3.3,oak,wood)
    zone(tableTop,"tableFood","К столу","Serve food",4.1)
    for _,x in {0.55,3.95} do
        for _,z in {25.04,27.66} do part("TableLeg",x,1.4,z,0.23,2.74,0.23,slate,metal) end
    end
    for _,k in {-1,1} do
        local x=2.25+3.46*k
        group("OakChair")
        part("DiningChair",x,1.67,26.35,1.95,0.32,1.86,teal,fabric,"Seat",v(0,90*k,0))
        part("DiningBack",x+1.04*k,2.68,26.35,0.22,2.34,1.91,oak,wood)
        for _,dx in {-0.77,0.77} do
            for _,dz in {-0.77,0.77} do part("ChairLeg",x+dx,0.77,26.35+dz,0.17,1.48,0.17,oak,wood) end
        end
    end
    group()
    room=model("Toilet",home)
    light("bath",12.2,28,9.32,20.3)
    part("Tiles",12.25,0.055,28.5,6.44,0.045,16.5,rgb(127,153,155),tile)
    group("Porcelain")
    local function china(id,y,z,w,h,d,kind)
        local p=part(id,12.2,y,z,w,h,d,porcelain,nil,kind)
        p.Reflectance=0.065
        return p
    end
    china("Base",0.51,33.97,1.43,0.86,2.39)
    china("Tank",2.67,35.67,2.16,2.91,1.13)
    china("CisternTop",4.18,35.67,2.23,0.11,1.19)
    part("FlushButton",12.2,4.28,35.67,0.09,0.32,0.32,silver,metal,nil,v(0,0,90)).Shape=Enum.PartType.Cylinder
    china("Lid",3.06,34.99,2.15,2.34,0.18)
    local water=part("BowlWater",12.2,1.05,33.54,0.05,1.12,1.12,rgb(117,178,191),Enum.Material.Glass,nil,v(0,0,90))
    water.Shape=Enum.PartType.Cylinder
    water.Transparency=0.27
    -- Секции расширяются от гидрозатвора к ободку. Узлы не занимают центр чаши.
    for layer=1,4 do
        local rx,rz=0.48+0.105*layer,0.61+0.146*layer
        local isSeat=layer==4
        for n=0,19 do
            local t=math.pi*n/10
            local u,w=math.sin(t),math.cos(t)
            local length=math.sqrt((rx*w)^2+(rz*u)^2)
            local angle=math.deg(math.atan2(rz*u,rx*w))
            local p=part(if isSeat then "RimSeat" else "BowlSection",12.2+rx*u,if isSeat then 1.96 else 0.79+0.30*layer,33.54+rz*w,
                length*0.32,if isSeat then 0.2 else 0.30,0.36,porcelain,nil,nil,v(0,angle,0))
            p.Reflectance=0.065
        end
    end
    local seat=china("ToiletSeat",1.96,33.54,2.12,0.2,2.69,"Seat")
    seat.Transparency=1
    seat.Disabled=true
    seat.CanTouch=false
    trigger(seat,"toilet",4.2,0.5)
    seat:GetPropertyChangedSignal("Occupant"):Connect(function()
        seat.Disabled=seat.Occupant==nil
        prompts.toilet.Enabled=seat.Disabled
    end)
    group("Washstand")
    part("Vanity",14.54,1.56,26,1.84,2.96,3.28,teal,wood)
    basin(14.36,26,3.42,2.18,true)
    part("MirrorFrame",15.42,6.52,26,0.14,4.32,3.57,slate,metal)
    part("Mirror",15.325,6.52,26,0.05,4.1,3.34,rgb(165,211,228),metal)
    group()
    -- Витрина отражает серверный профиль. Пересобираем только изменившийся предмет,
    -- без таймеров на деталях и без записи в данные владельца.
    local shown,models={},{}
    local function redraw(slot,token,name,x,y,z,turn)
        if shown[slot]==token then return end
        shown[slot]=token
        if models[slot] then models[slot]:Destroy(); models[slot]=nil end
        if not name then return end
        room=model(name,home)
        models[slot]=room
        local angle=(turn or 0)*math.pi/2
        local s,c=math.sin(angle),math.cos(angle)
        return function(id,u,j,w,width,height,depth,color,material)
            local p=part(id,x+u*c+w*s,y+j,z+w*c-u*s,width,height,depth,color,material,nil,v(0,math.deg(angle),0))
            p.CanCollide=false
            p.CanTouch=false
            p.CanQuery=false
            p.CastShadow=false
            return p
        end
    end
    local function miniature(i,slot)
        local id=slot.id
        local item=StoreCatalog.items[id]
        local block=redraw(i,id..slot.turn,if item then item.model else nil,-14.43,3.91,-2.86+2.10*(i-2),slot.turn)
        if not block then return end
        local amber=rgb(240,166,59)
        if id=="tram" then
            block("T1Body",0,0.27,0,0.63,0.26,1.66,teal)
            block("T1Windows",0,0.56,0,0.6,0.32,1.61,coal)
            block("T1Roof",0,0.77,0,0.63,0.10,1.66,porcelain)
            for _,side in {-1,1} do
                block("T1Wheel",0,0.07,side*0.52,0.55,0.14,0.41,slate)
                block("T1Door",0,0.49,side*0.43,0.65,0.46,0.23,amber)
            end
        elseif id=="tug" then
            block("Keel",0,0.095,0,0.67,0.19,1.43,terra)
            block("Deck",0,0.26,0,0.78,0.14,1.61,slate)
            block("Bow",0,0.41,-0.36,0.62,0.16,0.51,amber)
            block("Wheelhouse",0,0.56,-0.1,0.55,0.46,0.58,porcelain)
            block("Port",0,0.62,-0.41,0.44,0.14,0.04,coal)
            block("Stack",0,0.69,0.48,0.23,0.72,0.26,coal)
            block("Cap",0,1.08,0.48,0.26,0.06,0.29,terra)
        elseif id=="robot" then
            block("Bot",0,0.56,0,0.52,0.54,0.52,teal,metal)
            block("BotHead",0,1.04,0,0.62,0.42,0.58,silver,metal)
            for _,side in {-1,1} do
                block("Boot",side*0.16,0.145,0,0.24,0.29,0.5,coal)
                block("Arm",side*0.35,0.64,0,0.18,0.38,0.23,amber)
                block("Eye",side*0.14,1.05,-0.31,0.105,0.12,0.04,coal)
            end
        end
    end
    local serving={apple=1.07,juice=3.58,pastry=2.3}
    local function foodModel(id,state)
        local x,y,z
        if state=="table" then x,y,z=serving[id],3.03,26.35
        elseif state=="fridge" then x,y,z=if id=="apple" then 5.57 else 7.01,2.915,34.58
        elseif state=="freezer" then x,y,z=6.29,6.955,34.67
        elseif state=="oven" or state=="ready" then x,y,z=2.3,1.47,34.92 end
        local block=redraw(id,state,if x then StoreCatalog.items[id].model else nil,x,y,z)
        if not block then return end
        if id=="apple" then
            block("Fruit",0,0.31,0,0.62,0.62,0.62,rgb(183,54,39)).Shape=Enum.PartType.Ball
            block("Leaf",0.06,0.63,0,0.22,0.08,0.12,rgb(82,138,69))
        elseif id=="juice" then
            block("JuiceCarton",0,0.49,0,0.57,0.98,0.55,rgb(233,170,76))
            block("CartonCap",0,1.04,0,0.19,0.12,0.19,teal)
            block("JuiceLabel",0,0.5,-0.29,0.44,0.48,0.03,ivory)
        else
            local ready=state=="ready" or state=="table"
            block("Puff",0,0.13,0,1.05,0.26,0.69,if ready then rgb(199,114,50) else rgb(229,200,146))
            for k=-1,1 do
                block("Crust",k*0.31,0.30,0,0.21,0.08,0.59,if ready then rgb(247,175,84) else ivory)
            end
        end
    end
    local scenes={
        work={hall=true,kitchen=true,bench=true},
        evening={hall=true,kitchen=true,bedroom=true,bath=true},
        night={hall=true},
    }
    local function setLight(id,on)
        local lamp=lights[id]
        lamp.Enabled=on
        targets[id].Color=if on then teal else slate
        if id=="kitchen" then kitchenLight.Enabled=on end
    end
    local function decorate(city)
        if not city or not StoreCatalog.enabled.home then return end
        if city.light~=shown.light then
            shown.light=city.light
            local scene=scenes[city.light]
            if scene then
                for id,lamp in lights do
                    lamp.Brightness=if city.light=="night" then 0.21 elseif city.light=="evening" then 0.5 else 0.68
                    setLight(id,scene[id]==true)
                end
                workLight.Enabled=scene.bench==true
            end
        end
        if city.finish~=shown.finish then
            shown.finish=city.finish
            finishFloor.Material=if city.finish=="tile" then tile else wood
            finishFloor.Color=if city.finish=="tile" then rgb(195,203,207) elseif city.finish=="wood" then oak else rgb(168,126,86)
            finishWall.Color=if city.finish=="paint" then rgb(107,151,141) else plaster
        end
        for i,slot in city.shelf do miniature(i,slot) end
        for id,state in city.food do foodModel(id,state) end
        ovenLight.Enabled=city.food.pastry=="oven"
    end
    local russian=(locale or ""):sub(1,2)=="ru"
    local function tr(ru,en) return if russian then ru else en end
    local function refresh()
        local names={door=tr("Дверь в дом","House door"),street=tr("Выход на улицу","Street door"),
            garage=tr("Ворота","Garage gate"),oven=tr("Духовка","Oven"),fridge=tr("Холодильник","Fridge"),freezer=tr("Морозилка","Freezer")}
        for key,d in doors do
            prompts[key].ObjectText=names[key]
            prompts[key].ActionText=if d.open then tr("Закрыть","Close") else tr("Открыть","Open")
        end
        for key,lamp in lights do
            prompts[key].ActionText=if lamp.Enabled then tr("Выключить свет","Lights off") else tr("Включить свет","Lights on")
        end
        for id,pair in zones do
            prompts[id].ActionText=tr(pair[1],pair[2])
        end
        prompts.toilet.ActionText=tr("Сесть","Sit")
        prompts.quay.ActionText=tr("К ближайшему T1","Go to next T1 stop")
        prompts.ride.ActionText=tr("Поездка на T1","Ride T1")
        prompts.alarm.ActionText=tr("Сменить время","Change alarm")
    end
    refresh()
    local function update(data)
        local previous=shown.light
        decorate(data.city)
        if previous~=shown.light then refresh() end
        if data.lang~="" and russian~=(data.lang=="ru") then
            russian=data.lang=="ru"
            refresh()
        end
        local time=string.format("%02d:00",data.alarm)
        display.Text=time
        prompts.alarm.ObjectText=tr("Подъём  ","Wake at  ")..time
        prompts.sleep.ActionText=tr("Спать до ","Sleep until ")..time
        local running=false
        for i,monitor in monitors do
            local pc=data.pcs[i]
            local text=if pc then string.format("%d °C  •  ",math.round(pc.heat))..(
                if pc.fault~="" then tr("Ремонт","Service")
                elseif pc.trip then tr("Перегрев","Overheated")
                elseif pc.on then (if pc.turbo then tr("Турбо","Turbo") else tr("Эко","Eco"))
                else tr("Выключен","Offline")) else tr("Нет ПК","No PC")
            monitor.Text=string.format("PC %02d   /   ",i)..text
            monitor.TextColor3=if pc and (pc.fault~="" or pc.trip) then rgb(255,154,124)
                elseif pc and pc.on then rgb(114,231,186) else porcelain
            if pc and pc.on then running=true end
        end
        prompts.sleep.ObjectText=if running then tr("ПК включён • идут расходы","PC on • costs continue") else ""
    end
    local function near(player,id)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root or not targets[id] or not prompts[id].Enabled then return false end
        local p=root.Position-origin
        if p.Y<0.15 or p.Y>12.55 or (root.Position-targets[id].Position).Magnitude>prompts[id].MaxActivationDistance+0.5 then
            return false
        end
        -- Проверка по локальным перегородкам не зависит от того, что показал клиент.
        if id=="street" then return p.Z>=14.15 and p.Z<=19.78 end
        if id=="garage" then return p.Z<12.5 end
        if id=="door" then return p.Z<19.78 end
        if id=="quay" or id=="ride" or id=="shelf" then return p.Z<12.5 and p.Z> -12.5 and math.abs(p.X)<15.5 end
        if math.abs(p.X)>15.5 or p.Z>36.7 then return false end
        if id=="hall" or id=="lighting" or id=="finishes" then return p.Z>=13.5 and p.Z<=19.78 end
        if p.Z<20.225 then return false end
        if id=="sleep" or id=="alarm" or id=="bedroom" or id=="wardrobe" then return p.X< -4.2 end
        if id=="toilet" or id=="bath" then return p.X>9 end
        return p.X> -3.8 and p.X<8.6
    end
    local function obstructed(player,id)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return false end
        local p=root.Position-origin
        if id=="street" then return math.abs(p.X+15.7)<1.65 and math.abs(p.Z-16.8)<3.52 end
        if id=="garage" then return math.abs(p.X-15.36)<1.85 and math.abs(p.Z-4)<7.46 end
        return id=="door" and math.abs(p.X)<3.75 and math.abs(p.Z-12.66)<1.5
    end
    local moving={}
    local function toggle(player,id)
        if id=="toilet" then
            local human=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if human and not human.Sit and not seat.Occupant and near(player,id) then
                seat.Disabled=false
                seat:Sit(human)
                if not seat.Occupant then seat.Disabled=true end
            end
            return
        end
        if lights[id] then
            lights[id].Brightness=0.68
            setLight(id,not lights[id].Enabled)
            refresh()
            return
        end
        local d=doors[id]
        if not d or moving[id] or (d.open and obstructed(player,id)) then return end
        d.open=not d.open
        if coldLights[id] then coldLights[id].Enabled=d.open end
        prompts[id].Enabled=false
        if d.block then
            d.block(false)
            rattle:Play()
        else d.leaf.CanCollide=false end
        moving[id]=d
    end
    local function step(dt,player)
        for id,d in moving do
            if not d.open and obstructed(player,id) then d.open=true end
            d.phase=math.clamp(d.phase+(if d.open then dt else -dt)/d.duration,0,1)
            if d.apply then d.apply(d.phase) else d.leaf.CFrame=d.pose(d.phase) end
            if d.phase==(if d.open then 1 else 0) then
                if d.block then
                    d.block(not d.open)
                    rattle:Stop()
                else d.leaf.CanCollide=not d.open end
                moving[id]=nil
                prompts[id].Enabled=true
                refresh()
            end
        end
    end
    local function rest(player,sleep)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        root.Anchored=true
        root.AssemblyLinearVelocity=v(0,0,0)
        root.AssemblyAngularVelocity=v(0,0,0)
        root.CFrame=if sleep then cf(origin+v(-10.7,3.91,32))*rot(math.pi/2,0,0)
            else cf(origin+v(-9.8,3.65,25.5))
    end
    local function audible(active)
        if not moving.garage then return end
        if active then rattle:Resume() else rattle:Pause() end
    end
    return {near=near,update=update,toggle=toggle,rest=rest,step=step,audible=audible}
end
return Home
