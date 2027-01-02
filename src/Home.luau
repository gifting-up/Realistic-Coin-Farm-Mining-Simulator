-- Апартаменты и механизмы. Каждая подвижная створка вращается вокруг своей оси.
local StoreCatalog=require(game:GetService("ReplicatedStorage"):WaitForChild("StoreCatalog"))
local CityLayout=require(game:GetService("ReplicatedStorage"):WaitForChild("CityLayout"))
local HouseShell=require(script.Parent.HouseShell)
local Interaction=require(script.Parent.Interaction)
local Fittings=require(script.Parent.Fittings)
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
function Home.new(parent,origin,action,locale,power)
    local home=model("Apartment",parent)
    local add=Fittings.new(home,origin)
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
                if kind~="Seat" then
                    b.CanCollide,b.CanTouch,b.CanQuery,b.CastShadow=false,false,false,false
                end
                Home.attach(assembly.PrimaryPart,b)
            else assembly.PrimaryPart=b end
        end
        return b
    end
    local function solid(id,x,y,z,w,h,d)
        local b=part(id,x,y,z,w,h,d,coal)
        b.Transparency,b.CastShadow,b.CanTouch=1,false,false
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
        p.RequiresLineOfSight=true
        p.MaxActivationDistance=range
        p.HoldDuration=hold
        p.ClickablePrompt=true
        p.Triggered:Connect(function(visitor) action(visitor,id) end)
        b.CanQuery=true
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
    local function stripLight(b,range,brightness,color,id)
        local l=Instance.new("PointLight")
        l.Shadows=false
        l.Color=color
        l.Range=range
        l.Brightness=brightness
        l.Parent=b
        if id then
            power.lamp(id,l)
            power.neon(id,b)
        end
        return l
    end
    local rockers={}
    local function light(id,x,z,sx,sz)
        if id~="workshop" then
            local ceiling=add("Pendant",x,10.6,z,3.2,0.28,1.54,rgb(238,212,176))
            add("Cord",x,12.12,z,0.095,2.76,0.095,slate)
            add("CeilingRose",x,13.43,z,0.14,0.66,0.66,slate,metal,v(0,0,90),Enum.PartType.Cylinder)
            add("LampShade",x,10.725,z,3.32,0.185,1.66,slate,metal)
            add("Diffuser",x,10.431,z,3.087,0.058,1.41,porcelain,Enum.Material.Glass).Transparency=0.36
            stripLight(ceiling,13,0.68,rgb(255,230,202),id)
        end
        local switch=part(id.."Switch",sx,4,sz,0.72,0.95,0.15,teal,metal)
        switch.CanCollide,switch.CanTouch=false,false
        local side=if id=="workshop" then -1 else 1
        rockers[id]=add("Rocker",sx,4,sz+side*0.101,0.531,0.729,0.091,porcelain)
        rockers[id]:SetAttribute("Room",id)
        lights[id]=switch
        trigger(switch,id,4.6,0.2)
    end
    -- У каждой кнопки своё положение и свой идентификатор для проверки стороны.
    local opposite={door="doorHall",street="streetOutside",garage="garageOutside"}
    local primary={doorHall="door",streetOutside="street",garageOutside="garage"}
    local function button(name,id,x,z,side,range,hold)
        local b=part(name,x,4,z,if side then 0.06 else 0.72,0.88,if side then 0.72 else 0.06,teal,metal)
        b.CanCollide,b.CanTouch=false,false
        trigger(b,id,range,hold)
        return b
    end
    local function hinge(id,leaf,dx,dy,degrees,seconds,depth)
        local center=leaf.Position
        local pivot=cf(center+v(dx,dy,depth or 0))
        doors[id]={leaf=leaf,phase=0,open=false,duration=seconds,pose=function(t)
            local a=math.rad(degrees)*t*t*(3-2*t)
            return pivot*rot(if dy~=0 then a else 0,if dx~=0 then a else 0,0)*cf(-dx,-dy,-(depth or 0))
        end}
    end
    room=model("HouseExterior",home)
    local finishWalls=HouseShell.build(part,stripLight)
    local plaster,terra=rgb(223,214,195),rgb(149,76,58)
    room=model("Entryway",home)
    for _,side in {-1,1} do
        part("GarageWall",side*9.25,6.765,13,12.5,13.47,1,slate,Enum.Material.Brick)
        part("Frame",side*2.9,4.515,13,0.2,8.97,1,oak,wood)
        part("DoorStop",side*2.74,4.455,12.9,0.12,8.85,0.16,oak,wood)
    end
    part("Lintel",0,11.25,13,6,4.5,1,slate)
    part("DoorHeader",0,8.94,13,5.6,0.12,1,oak,wood)
    local finishFloor=part("FinishFloor",0,-0.27,25.1,31,0.6,23.2,rgb(168,126,86),wood)
    part("Runner",0,0.055,16.9,27,0.05,3.8,teal,fabric)
    room=home
    group("Entrance")
    local door=part("OakDoor",0,4.455,12.66,5.6,8.85,0.32,oak,wood)
    for _,side in {-1,1} do
        part("Grip",2.18,4,12.66+side*0.278,0.2,1.5,0.076,slate,metal)
        part("Escutcheon",2.18,4,12.66+side*0.185,0.39,1.86,0.05,silver,metal)
        for _,k in {-1,1} do
            part("GripPost",2.18,4+0.568*k,12.66+side*0.225,0.12,0.13,0.03,slate,metal)
        end
        add("DoorCasingLeg",side*3.097,4.515,12.445,0.318,8.97,0.11,oak,wood)
        add("DoorCasingLeg",side*3.097,4.515,13.555,0.318,8.97,0.11,oak,wood)
        add("StreetCasing",-15.453,4.53,16.8+side*2.88,0.094,9,0.16,slate,metal)
    end
    group()
    for _,z in {12.445,13.555} do add("CasingHead",0,9.151,z,6.512,0.302,0.11,oak,wood) end
    add("StreetCrown",-15.453,9.147,16.8,0.094,0.234,5.92,slate,metal)
    for _,y in {0.6,2.7,6.2,8.28} do
        local pin=add("Hinge",-2.8,y,12.5,0.58,0.18,0.18,silver,metal,v(0,0,90))
        pin.Shape=Enum.PartType.Cylinder
        pin.CanCollide,pin.CanTouch,pin.CanQuery,pin.CastShadow=false,false,false,false
    end
    button("DoorControl","door",3.76,12.47,false,6.4,0.45)
    button("DoorControlHall","doorHall",3.76,13.53,false,6.4,0.45)
    hinge("door",door,-2.8,0,90,0.82,-0.16)
    -- Сторона петель в коридоре. Обе двери идут к входящему игроку.
    group("StreetEntrance")
    local street=part("StreetDoor",-15.65,4.53,16.8,0.3,9,5.6,teal,metal)
    for _,side in {-1,1} do
        part("StreetGrip",-15.65+side*0.326,4,18.86,0.12,1.4,0.16,silver,metal)
        part("StreetLock",-15.65+side*0.173,4,18.86,0.046,1.74,0.376,coal,metal)
        for _,k in {-1,1} do
            part("StreetHandlePost",-15.65+side*0.231,4+k*0.505,18.86,0.07,0.12,0.13,silver,metal)
        end
    end
    -- Коллайдер остаётся единым. Вокруг трёх стёкол собран сквозной проём.
    street.Transparency,street.CastShadow=1,false
    part("StreetPanel",-15.65,2.9325,16.8,0.3,5.805,5.6,teal,metal)
    part("StreetPanel",-15.65,8.5175,16.8,0.3,1.025,5.6,teal,metal)
    for _,k in {-1,1} do
        part("StreetStile",-15.65,6.92,16.8+2.42*k,0.3,2.17,0.76,teal,metal)
        part("StreetMullion",-15.65,6.92,16.8+0.69*k,0.34,2.17,0.12,slate,metal)
    end
    for k=-1,1 do
        local pane=part("StreetPane",-15.65,6.92,16.8+1.395*k,0.098,2.17,
            if k==0 then 1.26 else 1.29,rgb(118,156,169),Enum.Material.Glass)
        pane.Transparency=0.36
    end
    group()
    for _,y in {0.66,2.74,6.23,8.31} do
        local pin=add("StreetPin",-15.5,y,14,0.52,0.16,0.16,silver,metal,v(0,0,90))
        pin.Shape=Enum.PartType.Cylinder
        pin.CanCollide,pin.CanTouch,pin.CanQuery,pin.CastShadow=false,false,false,false
    end
    button("StreetButton","street",-14.76,19.745,false,6.5,0.42)
    button("StreetButtonOutside","streetOutside",-16.53,20.44,true,6.5,0.42)
    hinge("street",street,0.15,0,90,0.8,-2.8)

    -- Полотно на роликах. Секция идёт вверх, затем по дуге под потолок.
    room=model("Shutter",home)
    part("GateSeal",15.42,10.13,4,0.16,0.2,13,coal)
    part("GateSill",16,0,4,1,0.06,13,slate,metal)
    part("PorchSill",-16,0,16.8,1,0.06,5.6,slate,metal)
    for _,z in {-2.65,10.65} do
        part("Guide",15.23,5.03,z,0.54,10,0.3,slate,metal)
        part("OverheadRail",10.35,11.79,z,9.5,0.21,0.3,silver,metal)
        for _,x in {6,13.55} do part("TrackHanger",x,12.6975,z,0.12,1.605,0.16,coal,metal) end
        for n=1,6 do
            local a=(n-0.5)*math.pi/12
            part("TrackBend",13.6+1.76*math.cos(a),10.03+1.76*math.sin(a),z,
                0.18,0.47,0.23,silver,metal,nil,v(0,0,math.deg(a)))
        end
    end
    add("DriveMount",1.58,13.365,4,1.62,0.27,1.98,slate,metal)
    add("GateMotor",1.58,12.796,4,1.36,0.868,1.76,coal,metal)
    add("DriveRail",8.54,12.562,4,12.56,0.15,0.38,slate,metal)
    add("DriveAnchor",15.16,12.26,4,0.68,0.294,0.26,silver,metal)
    add("DriveEar",14.939,12.539,4,0.238,0.264,0.24,silver,metal)
    add("DriveBelt",8.54,12.442,4,12.56,0.09,0.11,coal)
    -- Конец тяги закреплён на верхней секции. Каретка идёт по ремню,
    -- расстояние между шарнирами постоянно на прямой и на изгибе.
    local carriage=add("Carriage",0,0,4,0.36,0.182,0.345,coal,metal)
    local arm=add("DriveArm",0,0,4,2.7,0.096,0.14,silver,metal)
    local axle=add("DrivePin",0,0,4,0.29,0.192,0.192,slate,metal,v(0,90,0),Enum.PartType.Cylinder)
    local function drive(x,y)
        local dy=12.35-y
        local dx=math.sqrt(arm.Size.X^2-dy*dy)
        carriage.CFrame=cf(origin+v(x-dx,12.35,4))
        arm.CFrame=cf(origin+v(x-dx/2,y+dy/2,4))*rot(0,0,-math.atan2(dy,dx))
        axle.CFrame=cf(origin+v(x,y,4))*rot(0,math.pi/2,0)
    end
    drive(15.27,10.03)
    local control=button("GateButton","garage",15.47,11.55,true,7.5,0.6)
    button("GateButtonOutside","garageOutside",16.53,11.55,true,7.5,0.6)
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
        local panel=part(if i==1 then "GarageDoor" else "GateSlat",15.36,i-0.47,4,0.19,1,13,trim,
            if window then Enum.Material.Glass else metal)
        if window then panel.Transparency=0.37 end
        if not window then
            local rib=add("SlatJoint",15.253,i-0.034,4,0.024,0.074,12.956,slate,metal)
            local section=model("Section",room)
            panel.Parent,rib.Parent=section,section
            section.PrimaryPart=panel
            Home.attach(panel,rib)
        end
        slats[i]=panel
    end
    -- Неподвижная преграда держит проём закрытым, пока снизу нет места для аватара.
    local clearance=part("GateClearance",15.57,4,4,0.12,8,12.95,slate)
    clearance.Transparency=1
    clearance.CanTouch=false
    clearance.CanCollide=true
    local gate={leaf=slats[1],phase=0,open=false,duration=2.4}
    doors.garage=gate
    function gate.block(value)
        for _,slat in slats do slat.CanCollide=value end
    end
    function gate.apply(t)
        local radius=1.76
        local roll=10.95*t*t*(3-2*t)
        clearance.CanCollide=roll<7.6 and (not gate.open or clearance.CanCollide)
        clearance.CanQuery=clearance.CanCollide
        -- Концы соседних секций лежат на одной точке направляющей.
        local function track(y)
            local a=math.clamp((y-10)/radius,0,math.pi/2)
            return 15.36-radius*(1-math.cos(a))-math.max(0,y-10-radius*math.pi/2),
                0.03+math.min(y,10)+radius*math.sin(a)
        end
        local x0,y0=track(roll)
        for n,b in slats do
            local x1,y1=track(n+roll)
            local a=math.atan2(x0-x1,y1-y0)
            b.CFrame=cf(origin+v((x0+x1)/2,(y0+y1)/2,4))*rot(0,0,a)
            if n==#slats then drive(x1-0.09*math.cos(a),y1-0.09*math.sin(a)) end
            x0,y0=x1,y1
        end
    end
    room=model("WorkshopWall",home)
    solid("ServiceBench",-8.7,3.14,11.25,7.9,0.32,2.5)
    Fittings.workshop(add)
    for _,x in {-11.43,-5.97} do
        solid("ToolCabinet",x,1.505,11.35,2.05,2.95,2.2)
    end
    local glow=add("WorkbenchBar",-8.7,4.63,12.34,7.2,0.12,0.32,rgb(246,219,182))
    stripLight(glow,8,0.48,rgb(255,222,192),"workshop")
    light("workshop",0,0,6.25,12.425)
    part("CollectibleShelf",-14.37,3.81,-2.86,2.02,0.2,6.72,oak,wood)
    for _,z in {-5.6,-0.21} do
        add("Bracket",-14.5,3.59,z,1.76,0.24,0.18,coal,metal)
    end
    local collection=part("ShelfControl",-13.29,3.67,-2.86,0.14,0.62,1.06,teal,metal)
    zone(collection,"shelf","Полка миниатюр","Miniature shelf",5)
    room=home
    light("hall",-1,17,-6,13.575)
    for _,x in {CityLayout.dividers.bedroom,CityLayout.dividers.bath} do
        part("Partition",x,6.765,28.4625,0.4,13.47,16.475,ivory)
    end
    -- Входы 5,4 / 5,5 / 5,3. Проход на кухню справа от обеденной группы.
    for _,span in {{-15.5,-12.3},{-6.9,2.4},{7.9,9.8},{15.1,15.5}} do
        part("HallPartition",(span[1]+span[2])/2,4.615,20,span[2]-span[1],9.17,0.45,ivory)
    end
    for _,k in {-1,1} do
        if k<0 then add("HallSkirt",-2.25,0.217,19.735,9.3,0.374,0.08,slate,metal) end
        add("JambTrim",-2.25+k*4.565,4.802,19.721,0.17,8.796,0.108,oak,wood)
    end
    part("Header",0,11.35,20,31,4.3,0.45,ivory)
    room=model("Bedroom",home)
    light("bedroom",-10,29,-6.25,20.3)
    Fittings.bedroom(add)
    solid("Wardrobe",-14.41,4.53,23.425,2.18,9,6.4)
    for _,side in {-1,1} do
        add("WardrobeLeaf",-13.40,4.65,23.425+side*1.54,0.16,8.43,3.036,plaster)
        add("WardrobeHandle",-13.235,4.2,23.425+side*0.26,0.17,2.1,0.12,coal,metal)
    end
    local closet=part("WardrobeButton",-13.26,5.94,23.425,0.12,0.73,0.8,teal,metal)
    zone(closet,"wardrobe","Гардероб","Wardrobe",5.5)
    group("BedFrame")
    solid("Bed",-12.2,1.565,31.9,6.6,1.97,8.8)
    part("Headboard",-12.2,2.53,36.5,6.6,5,0.4,teal,fabric).CanCollide=true
    part("Mattress",-12.2,2.10,31.95,6.52,0.9,8.7,ivory,fabric)
    local blanket=part("Quilt",-12.2,2.74,30.77,6.58,0.38,6.34,rgb(83,152,156),fabric)
    for _,x in {-13.78,-10.62} do part("Pillow",x,2.88,35.12,3,0.66,1.84,ivory,fabric) end
    trigger(blanket,"sleep",7.2,1.25)
    group("Nightstand")
    solid("Bedside",-7.55,1.69,35.5,2.69,2.60,2.4)
    part("NightBody",-7.55,1.592,35.6,2.68,2.404,2.2,slate,metal)
    local alarm=part("AlarmClock",-7.55,3.60,35.03,2.28,0.972,0.85,slate,metal)
    local face=part("AlarmFace",-7.55,3.60,34.575,2.08,0.764,0.06,coal)
    part("Snooze",-7.55,4.156,35.03,1.06,0.14,0.41,teal)
    local display=label(face,"")
    display.Name="BedClock"
    display.Font=Enum.Font.Code
    display.TextColor3=rgb(161,226,210)
    trigger(alarm,"alarm",5.4,0.35)
    group()
    room=model("Kitchen",home)
    light("kitchen",2,29,1.72,20.3)
    -- Чаша собрана из дна и бортиков. Сверху остаётся полость до металлического слива.
    local function basin(x,z,w,d,bathroom)
        local function piece(id,u,y,f,width,h,depth,c,material,tilt)
            local p=part(id,x+(if bathroom then f else u),y,z+(if bathroom then u else f),
                if bathroom then depth else width,h,if bathroom then width else depth,c or porcelain,material)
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
            local ring=add("Drain",x,3.196+i*0.016,z,0.025,r,r,if i==2 then coal else silver,metal,v(0,0,90))
            ring.Shape=Enum.PartType.Cylinder
        end
        for i=-1,1 do
            piece("DrainGrid",i*0.046,3.257,0,0.015,0.019,0.14,coal,metal)
        end
        piece("BasinEdge",0,3.658,-d/2+0.078,w,0.036,0.156,silver,metal)
        local back=d/2-0.24
        piece("FaucetBase",0,3.7,back,0.34,0.12,0.34,silver,metal)
        piece("Faucet",0,4.09,back,0.15,0.66,0.15,silver,metal)
        piece("TapPivot",0.109,3.99,back,0.078,0.2,0.196,slate,metal)
        piece("Lever",0.29,3.99,back,0.284,0.09,0.11,silver,metal)
        local radius=back*0.49
        for i=1,12 do
            local a=(i-0.5)*math.pi/12
            local f=back-radius*(1-math.cos(a))
            local tilt=if bathroom then v(0,0,90+math.deg(a)) else v(-math.deg(a),0,90)
            add("SwanNeck",x+(if bathroom then f else 0),4.42+radius*math.sin(a),z+(if bathroom then 0 else f),
                2*radius*math.sin(math.pi/24)+0.026,0.15,0.15,silver,metal,tilt,Enum.PartType.Cylinder)
        end
        piece("Aerator",0,4.32,back-2*radius,0.18,0.2,0.18,slate,metal)
    end
    group("Sink")
    solid("Cupboard",-1.415,1.535,35.08,3.87,3.01,3.24)
    add("SinkBase",-1.415,0.203,35.195,3.68,0.346,2.95,slate,metal)
    add("SinkShell",-1.415,1.708,35.165,3.87,2.664,3.07,slate,metal)
    for _,k in {-1,1} do add("SinkDoor",-1.415+k*0.959,1.702,33.545,1.881,2.566,0.17,teal,wood) end
    part("Pull",-1.415,2.5,33.38,1.48,0.1,0.16,slate,metal)
    basin(-1.415,35.06,3.87,3.28,false)
    group()
    part("RangeSpacer",4.315,1.75,35.05,0.47,3.44,3.3,slate,metal)
    part("RangeDuct",2.3,1.75,36.63,3.56,3.44,0.14,slate,metal)
    part("FridgeDuct",6.29,4.03,36.6225,3.48,8,0.155,slate,metal)
    part("FridgeReturn",8.24,4.03,35.05,0.42,8,3.3,slate,metal)
    part("FridgeKick",6.29,0.14,33.55,3.48,0.22,0.31,coal,metal)
    local kitchen=room
    room=model("Range",kitchen)
    group("Cooker")
    -- Настоящая камера. Между стенками, рейками и дверью нет сплошного корпуса.
    part("OvenFloor",2.3,0.24,35,3.56,0.42,3.12,coal,metal)
    part("OvenBack",2.3,1.59,36.46,3.14,2.28,0.2,coal,metal).CanCollide=true
    for _,side in {-1,1} do
        part("OvenSide",2.3+side*1.675,1.59,35,0.21,2.28,3.12,slate,metal).CanCollide=true
        for _,y in {0.88,1.33,1.98} do
            add("OvenGuide",2.3+side*1.47,y,34.92,0.2,0.06,2.61,silver,metal)
        end
    end
    for i=-4,4 do add("OvenGrate",2.3+i*0.32,1.33,34.92,0.055,0.06,2.55,silver,metal) end
    for _,z in {33.61,36.23} do add("RackRail",2.3,1.33,z,2.736,0.06,0.07,silver,metal) end
    add("BakingTray",2.3,1.415,34.92,2.88,0.11,2.57,rgb(70,80,87),metal)
    for _,k in {-1,1} do
        add("TrayEdge",2.3+k*1.41,1.525,34.92,0.06,0.11,2.47,silver,metal)
        add("BurnerTrim",2.3+k*1.738,3.514,35,0.084,0.088,3.12,slate,metal)
        add("OvenGasket",2.3+k*1.531,1.59,33.48,0.102,2.08,0.09,coal)
        add("OvenPivot",2.3+k*1.58,0.45,33.23,0.28,0.158,0.158,silver,metal,nil,Enum.PartType.Cylinder)
    end
    for _,y in {0.5,2.68} do add("SealRail",2.3,y,33.486,3.12,0.1,0.092,coal) end
    add("TrayBack",2.3,1.525,36.18,2.88,0.11,0.05,silver,metal)
    add("OvenLens",2.3,2.53,36.239,0.81,0.223,0.042,porcelain,Enum.Material.Glass).Transparency=0.31
    add("TrayLip",2.3,1.525,33.66,2.88,0.11,0.05,silver,metal)
    local ovenLight=stripLight(add("OvenBulb",2.3,2.53,36.31,0.76,0.18,0.1,ivory),4,0.62,rgb(255,172,87))
    ovenLight.Enabled=false
    part("Cooktop",2.3,3.1,35,3.56,0.74,3.12,silver,metal).CanCollide=true
    for _,x in {1.49,3.11} do
        for _,z in {34.25,35.7} do
            add("BurnerRing",x,3.629,z,0.078,0.826,0.826,silver,metal,v(0,0,90),Enum.PartType.Cylinder)
            add("BurnerCap",x,3.691,z,0.046,0.621,0.621,slate,metal,v(0,0,90),Enum.PartType.Cylinder)
            for k=0,3 do
                local a=k*math.pi/2
                add("PanRest",x+0.47*math.sin(a),3.676,z+0.47*math.cos(a),0.081,0.186,0.447,coal,metal,v(0,k*90,0))
            end
            part("Hob",x,3.53,z,0.12,1.14,1.14,coal,metal,nil,v(0,0,90)).Shape=Enum.PartType.Cylinder
        end
    end
    part("Controls",2.3,3.09,33.36,3.45,0.62,0.16,slate,metal)
    for _,x in {0.99,1.56,3.04,3.61} do
        add("DialMark",x,3.205,33.068,0.039,0.119,0.024,coal)
        for i=-1,1 do
            local a=math.rad(i*49)
            add("DialTick",x+0.241*math.sin(a),3.09+0.241*math.cos(a),33.268,0.023,0.063,0.024,porcelain,nil,v(0,0,-49*i))
        end
        add("Knob",x,3.09,33.18,0.2,0.39,0.39,silver,metal,v(0,90,0)).Shape=Enum.PartType.Cylinder
    end
    local timer=part("TimerButton",2.3,3.09,33.22,0.813,0.328,0.12,coal)
    local countdown=label(timer,"")
    countdown.Name="OvenCountdown"
    countdown.Font=Enum.Font.Code
    zone(timer,"cooking","Выпечка","Baking",5,Enum.KeyCode.R)
    group("OvenDoor")
    local oven=part("OvenGlass",2.3,1.59,33.335,3.08,1.8,0.09,slate,Enum.Material.Glass)
    oven.Transparency=0.55
    for _,side in {-1,1} do
        part("OvenUpright",2.3+side*1.66,1.59,33.335,0.24,1.8,0.21,silver,metal)
        part("OvenEdge",2.3,1.59+side*1.02,33.335,3.56,0.24,0.21,silver,metal)
    end
    for _,k in {-1,1} do
        part("HandleStand",2.3+1.285*k,2.61,33.148,0.156,0.178,0.164,silver,metal)
        part("GripCollar",2.3+1.285*k,2.61,33.211,0.041,0.221,0.221,slate,metal,nil,v(0,90,0)).Shape=Enum.PartType.Cylinder
        part("HingeTab",2.3+1.582*k,0.577,33.216,0.16,0.26,0.028,silver,metal)
    end
    part("OvenHandle",2.3,2.61,32.965,2.96,0.2,0.202,coal,metal)
    hinge("oven",oven,0,-1.14,-85,0.53,-0.105)
    trigger(oven,"oven",5.3,0.38).UIOffset=Vector2.new(0,40)
    group()
    add("ExtractorFlue",2.4,10.42,36.02,1.81,6.16,1.36,slate,metal)
    add("Hood",2.3,7.064,35.05,3.538,0.552,3.3,silver,metal)
    add("FilterFrame",2.3,6.746,35.05,3.28,0.084,2.82,coal,metal)
    local filter=add("Filter",2.3,6.683,35.05,2.99,0.042,2.53,slate,metal)
    local mesh=label(filter,string.rep("≡ ≡ ≡ ≡ ≡ ≡ ≡ ≡\n",7))
    mesh.Parent.Face,mesh.Parent.MaxDistance=Enum.NormalId.Bottom,12
    add("HoodControls",2.3,7.074,33.373,1.63,0.285,0.054,coal)
    for i=-1,1 do add("HoodKey",2.3+i*0.416,7.074,33.32,0.225,0.096,0.052,silver,metal) end
    stripLight(add("TaskStrip",2.3,6.73,33.531,2.84,0.116,0.17,ivory),8,0.48,rgb(255,222,177),"kitchen")
    room=model("FridgeSet",kitchen)
    group("Refrigerator")
    part("FridgeBase",6.29,0.36,34.97,3.48,0.22,3.15,silver,metal)
    part("FridgeTop",6.29,7.92,34.97,3.48,0.22,3.15,silver,metal).CanCollide=true
    part("CoolerBack",6.29,4.14,36.455,3.12,7.34,0.18,porcelain).CanCollide=true
    for _,side in {-1,1} do
        add("FridgeLiner",6.29+1.558*side,4.14,35.083,0.026,7.284,2.56,porcelain)
        part("CoolerSide",6.29+1.65*side,4.14,34.97,0.18,7.34,3.15,silver,metal).CanCollide=true
        for _,dz in {-1.1,1.26} do add("Foot",6.29+1.35*side,0.14,34.97+dz,0.32,0.22,0.32,coal) end
    end
    part("FreezerDivider",6.29,5.55,34.88,3.12,0.15,2.97,porcelain).CanCollide=true
    for _,y in {1.4,2.87,4.36,6.91} do
        local rack=part("Rack",6.29,y,35.07,3.12,0.09,2.43,rgb(165,211,228),Enum.Material.Glass)
        rack.Transparency=0.36
        add("RackTrim",6.29,y,33.81,3.12,0.105,0.09,silver,metal)
    end
    local function drawer(x,y,z,w,h,d)
        part("ClearDrawer",x,y,z,w,h,d,rgb(157,212,220),Enum.Material.Glass).Transparency=0.49
    end
    drawer(6.29,0.525,35.07,2.98,0.11,2.31)
    for _,side in {-1,1} do
        drawer(6.29+1.44*side,0.94,35.07,0.1,0.72,2.31)
        if side>0 then
            drawer(6.29,0.94,36.17,2.78,0.72,0.11)
        else
            drawer(6.29,0.826,33.97,2.78,0.492,0.11)
            for _,k in {-1,1} do
                add("DrawerCheek",6.29+k*0.935,1.186,33.97,0.91,0.228,0.11,porcelain,Enum.Material.Glass).Transparency=0.49
            end
        end
    end
    group()
    part("ControlSpine",4.315,5.75,35.05,0.47,4.56,3.3,slate,metal)
    local pad=part("ColdControl",4.315,3.94,33.25,0.44,0.92,0.3,teal,metal)
    zone(pad,"fridgeStore","Хранение","Cold storage",4.8,Enum.KeyCode.G)
    local coldLights={}
    -- Граница двух створок точно совпадает с серединой перегородки.
    for _,spec in {{"freezer",6.79,2.48},{"fridge",2.9,5.30}} do
        local key,y,h=spec[1],spec[2],spec[3]
        group()
        add("ColdLens",6.29,y+h/2-0.44,36.249,1.302,0.165,0.052,porcelain,Enum.Material.Glass).Transparency=0.29
        local bulb=add(key.."Bulb",6.29,y+h/2-0.44,36.32,1.25,0.11,0.09,porcelain)
        coldLights[key]=stripLight(bulb,5,0.62,rgb(201,239,255))
        coldLights[key].Enabled=false
        -- Общая ось (8,03; 33,01) в плоскости XZ. Нижняя втулка
        -- остаётся на корпусе. Верхняя и карта петли входят в сборку двери.
        local axisX,axisZ=8.03,33.01
        local function knuckle(name,height,length,c)
            local pin=part(name,axisX,height,axisZ,length,0.22,0.22,c,metal,nil,v(0,0,90))
            pin.Shape=Enum.PartType.Cylinder
            pin.CanCollide,pin.CanTouch,pin.CanQuery,pin.CastShadow=false,false,false,false
        end
        for _,sign in {-1,1} do
            local at=y+sign*(h/2-0.44)
            add("ColdHingeBracket",axisX+0.07,at-0.15,33.205,0.14,0.28,0.39,slate,metal).CanCollide=false
            knuckle("ColdHingeFixed",at-0.15,0.30,slate)
        end
        group(key.."Panel")
        local panel=part("FridgeDoor",6.29,y,33.15,3.48,h,0.28,silver,metal)
        part("FridgeGrip",4.91,y,32.734,0.18,h*0.64,0.18,coal,metal)
        for _,k in {-1,1} do
            part("ColdHandlePost",4.91,y+k*(h*0.32-0.097),32.917,0.159,0.167,0.186,slate,metal)
        end
        for _,sign in {-1,1} do
            local at=y+sign*(h/2-0.44)
            part("KnuckleBolt",axisX-0.399,at+0.15,32.915,0.032,0.102,0.102,silver,metal,nil,v(0,90,0)).Shape=Enum.PartType.Cylinder
            part("ColdHingeLeaf",axisX-0.26,at+0.15,32.97,0.52,0.26,0.08,slate,metal)
            knuckle("ColdHingeMoving",at+0.15,0.30,silver)
        end
        for _,s in {-1,1} do
            part("Gasket",6.29+1.63*s,y,33.3425,0.11,h-0.19,0.105,coal)
            part("Gasket",6.29,y+s*(h/2-0.0475),33.3425,3.37,0.095,0.105,coal)
        end
        for _,base in (if key=="fridge" then {0.72,2.3,3.83} else {5.95}) do
            part("DoorPocket",6.29,base,33.48,2.57,0.1,0.38,porcelain)
            part("PocketRail",6.29,base+0.29,33.625,2.57,0.48,0.09,porcelain).Transparency=0.47
            for _,side in {-1,1} do part("PocketEnd",6.29+side*1.24,base+0.29,33.435,0.09,0.48,0.29,porcelain) end
        end
        if key=="freezer" then label(part("Brand",7.13,7.42,32.99,1.1,0.32,0.04,slate),"NIVA") end
        hinge(key,panel,axisX-6.29,0,-90,0.58,axisZ-33.15)
        trigger(panel,key,6.1,0.32).KeyboardKeyCode=if key=="freezer" then Enum.KeyCode.F else Enum.KeyCode.E
        if key=="freezer" then prompts[key].UIOffset=Vector2.new(0,-46) end
    end
    room=kitchen
    Fittings.dining(add)
    group("DiningSet")
    -- Стол примыкает к перегородке, обе посадки смотрят на стол.
    local tableTop=part("BreakfastTable",-1.75,3.04,23.52,3.2,0.32,4.76,oak,wood)
    zone(tableTop,"tableFood","К столу","Serve food",6.2)
    for _,x in {-3.03,-0.47} do
        for _,z in {21.46,25.58} do part("TableLeg",x,1.455,z,0.28,2.85,0.28,slate,metal).CanCollide=true end
    end
    for _,z in {22.33,24.71} do
        group("OakChair")
        part("DiningChair",1,1.82,z,2.18,0.36,2.06,teal,fabric,"Seat",v(0,90,0))
        part("DiningBack",2.15,3.01,z,0.24,2.74,2.18,oak,wood)
        for _,dx in {-0.84,0.84} do
            for _,dz in {-0.91,0.91} do part("ChairLeg",1+dx,0.79,z+dz,0.2,1.32,0.2,oak,wood) end
        end
    end
    group()
    room=model("Toilet",home)
    light("bath",12.2,28,9.32,20.3)
    part("Tiles",12.175,0.055,28.4625,6.65,0.05,16.475,rgb(127,153,155),tile)
    group("Porcelain")
    local function china(id,y,z,w,h,d,kind)
        local p=part(id,12.2,y,z,w,h,d,porcelain,nil,kind)
        p.Reflectance=0.065
        return p
    end
    local base=china("Base",0.51,33.54,0.86,1.564,1.905)
    base.Shape,base.Orientation=Enum.PartType.Cylinder,v(0,0,90)
    china("FootBridge",0.49,34.78,1.035,0.78,1.26)
    Fittings.bath(add)
    china("Pedestal",0.72,35.86,1.86,1.28,1.42).CanCollide=true
    china("Tank",2.75,35.92,2.46,2.78,1.56).CanCollide=true
    china("CisternTop",4.25,35.9,2.56,0.14,1.6)
    part("FlushButton",12.2,4.435,35.67,0.11,0.44,0.44,silver,metal,nil,v(0,0,90)).Shape=Enum.PartType.Cylinder
    china("Lid",3.19,35.02,2.34,2.36,0.237).Shape=Enum.PartType.Ball
    local water=part("BowlWater",12.2,1.05,33.54,0.05,1.19,1.63,rgb(117,178,191),Enum.Material.Glass,nil,v(0,0,90))
    water.Shape=Enum.PartType.Cylinder
    water.Transparency=0.27
    local seat=china("ToiletSeat",2.06,33.54,2.4,0.2,2.99,"Seat")
    seat.Transparency=1
    seat.CastShadow=false
    seat.Disabled=true
    seat.CanTouch=false
    trigger(seat,"toilet",4.8,0.5)
    seat:GetPropertyChangedSignal("Occupant"):Connect(function()
        seat.Disabled=seat.Occupant==nil
        prompts.toilet.Enabled=seat.Disabled
    end)
    group("Washstand")
    part("Vanity",14.76,1.56,26,1.48,2.96,3.84,teal,wood)
    basin(14.725,26,4,1.55,true)
    part("MirrorFrame",15.42,6.46,26,0.16,4.64,4.12,slate,metal)
    part("Mirror",15.315,6.46,26,0.05,4.38,3.86,rgb(165,211,228),metal)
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
    local serving={apple=22.12,juice=24.98,pastry=23.52}
    local function foodModel(id,state)
        local x,y,z
        if state=="table" then x,y,z=-1.42,3.2,serving[id]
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
    local currentCity
    local function appliances()
        local lit=power.on("kitchen")
        for id,bulb in coldLights do bulb.Enabled=lit and doors[id].open end
        ovenLight.Enabled=lit and currentCity~=nil and currentCity.food.pastry=="oven"
    end
    local function decorate(city)
        if not city or not StoreCatalog.enabled.home then return end
        if city.finish~=shown.finish then
            shown.finish=city.finish
            finishFloor.Material=if city.finish=="tile" then tile else wood
            finishFloor.Color=if city.finish=="tile" then rgb(195,203,207) elseif city.finish=="wood" then oak else rgb(168,126,86)
            for _,wall in finishWalls do
                wall.Color=if city.finish=="paint" then rgb(107,151,141) else plaster
            end
        end
        for i,slot in city.shelf do miniature(i,slot) end
        for id,state in city.food do foodModel(id,state) end
    end
    local russian=(locale or ""):sub(1,2)=="ru"
    local function tr(ru,en) return if russian then ru else en end
    local function refresh()
        local names={door=tr("Дверь в дом","House door"),street=tr("Выход на улицу","Street door"),
            garage=tr("Ворота","Garage gate"),oven=tr("Духовка","Oven"),fridge=tr("Холодильник","Fridge"),freezer=tr("Морозилка","Freezer")}
        for key,d in doors do
            prompts[key].ObjectText=names[key]
            prompts[key].ActionText=if d.open then tr("Закрыть","Close") else tr("Открыть","Open")
            local other=prompts[opposite[key]]
            if other then
                other.ObjectText=names[key]
                other.ActionText=prompts[key].ActionText
            end
        end
        local roomNames={workshop=tr("Гараж","Garage"),hall=tr("Прихожая","Hall"),
            bedroom=tr("Спальня","Bedroom"),kitchen=tr("Кухня","Kitchen"),bath=tr("Санузел","Bathroom")}
        for key,switch in lights do
            prompts[key].ObjectText=roomNames[key]
            local sign=if key=="workshop" then -1 else 1
            rockers[key].Orientation=v(sign*(if power.on(key) then 7 else -7),0,0)
            switch.Color=if power.on(key) then teal else slate
            prompts[key].ActionText=if power.on(key) then tr("Выключить свет","Lights off") else tr("Включить свет","Lights on")
        end
        for id,pair in zones do
            prompts[id].ActionText=tr(pair[1],pair[2])
        end
        prompts.toilet.ActionText=tr("Сесть","Sit")
        prompts.alarm.ActionText=tr("Сменить время","Change alarm")
    end
    refresh()
    local function update(data,minutes)
        currentCity=data.city
        local remaining=math.max(0,math.ceil(currentCity.readyAt-data.seconds))
        local value=if currentCity.food.pastry=="oven" then string.format("%02d:%02d",math.floor(remaining/60),remaining%60)
            elseif currentCity.food.pastry=="ready" then "00:00" else "--:--"
        if countdown.Text~=value then countdown.Text=value end
        local changed=false
        for id in lights do
            if power.apply(id,currentCity.lights[id]~=false) then changed=true end
        end
        decorate(currentCity)
        appliances()
        if data.lang~="" and russian~=(data.lang=="ru") then
            russian=data.lang=="ru"
            changed=true
        end
        if changed then refresh() end
        local time=string.format("%02d:00",data.alarm)
        display.Text=if minutes then string.format("%02d:%02d",math.floor(minutes/60),minutes%60) else time
        prompts.alarm.ObjectText=tr("Подъём  ","Wake at  ")..time
        prompts.sleep.ActionText=tr("Спать до ","Sleep until ")..time
        local running=false
        for _,pc in data.pcs do
            if pc.on then running=true; break end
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
        if not Interaction.visible(player,targets[id]) then return false end
        local zoneId=CityLayout.roomAt(p)
        if id=="streetOutside" then return p.X<=-16.5 and p.Z>=13 and p.Z<=24 end
        if id=="garageOutside" then return p.X>=16.5 and p.Z<=12.5 end
        if id=="street" or id=="doorHall" or id=="hall" then
            return zoneId=="hall" and p.Z>=13.5 and p.Z<=19.775
        end
        if id=="door" or id=="garage" or id=="workshop" or id=="shelf" then
            return zoneId=="workshop" and p.Z<=12.5
        end
        if p.Z<20.225 then return false end
        if id=="sleep" or id=="alarm" or id=="bedroom" or id=="wardrobe" then return zoneId=="bedroom" end
        if id=="toilet" or id=="bath" then return zoneId=="bath" end
        return zoneId=="kitchen"
    end
    -- Сохраняем объём ЗАКРЫТОЙ двери до её первого перемещения.
    local zonesToClose={}
    for id,d in doors do
        local b=d.leaf
        zonesToClose[id]={center=b.Position,size=b.Size}
    end
    zonesToClose.garage={center=origin+v(15.44,5.03,4),size=v(0.54,10,13)}
    local function obstructed(player,id)
        local char=player.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if not root then return false end
        local bounds=zonesToClose[id]
        local delta=root.Position-bounds.center
        local size=bounds.size
        -- Запас под тело и отдельная проверка конечностей крупных аватаров.
        if math.abs(delta.X)<size.X/2+1.25 and math.abs(delta.Z)<size.Z/2+1.25
            and math.abs(delta.Y)<size.Y/2+3.1 then return true end
        if workspace.GetPartBoundsInBox then
            local params=OverlapParams.new()
            params.FilterType=Enum.RaycastFilterType.Include
            params.FilterDescendantsInstances={char}
            return #workspace:GetPartBoundsInBox(cf(bounds.center),size+v(0.38,0.2,0.38),params)>0
        end
        return false
    end
    local function enable(id,value)
        prompts[id].Enabled=value
        if opposite[id] then prompts[opposite[id]].Enabled=value end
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
            if not currentCity then return end
            currentCity.lights[id]=not power.on(id)
            power.apply(id,currentCity.lights[id])
            appliances()
            refresh()
            return true
        end
        id=primary[id] or id
        local d=doors[id]
        if not d or moving[id] or (d.open and obstructed(player,id)) then return end
        d.open=not d.open
        if coldLights[id] then appliances() end
        enable(id,false)
        if d.block then
            d.block(false)
            rattle:Play()
        else d.leaf.CanCollide=false end
        moving[id]=d
    end
    local function step(dt,player)
        for id,d in moving do
            if not d.open and obstructed(player,id) then
                d.open=true
                if coldLights[id] then appliances() end
            end
            d.phase=math.clamp(d.phase+(if d.open then dt else -dt)/d.duration,0,1)
            if d.apply then d.apply(d.phase) else d.leaf.CFrame=d.pose(d.phase) end
            if d.phase==(if d.open then 1 else 0) then
                if d.block then
                    d.block(not d.open)
                    rattle:Stop()
                else d.leaf.CanCollide=not d.open end
                moving[id]=nil
                enable(id,true)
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
        root.CFrame=if sleep then cf(origin+v(-12.2,4.13,32.05))*rot(math.pi/2,0,0)
            else cf(origin+v(-9.6,3.7,24.85))
    end
    local function audible(active)
        if not moving.garage then return end
        if active then rattle:Resume() else rattle:Pause() end
    end
    return {near=near,update=update,toggle=toggle,rest=rest,step=step,audible=audible}
end
return Home
