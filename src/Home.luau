-- Апартаменты и механизмы. Каждая подвижная створка вращается вокруг своей оси.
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
        p.RequiresLineOfSight=id~="door" and id~="sleep" and id~="alarm"
        p.MaxActivationDistance=range
        p.HoldDuration=hold
        p.ClickablePrompt=true
        p.Triggered:Connect(function(visitor) action(visitor,id) end)
        p.Parent=b
        targets[id]=b
        prompts[id]=p
        return p
    end
    local function light(id,x,z,sx,sz)
        group("Fixture")
        local ceiling=part("Pendant",x,10.6,z,2.4,0.28,1.3,rgb(192,168,128))
        part("Cord",x,11.77,z,0.08,2.06,0.08,slate)
        group()
        local lamp=Instance.new("PointLight")
        lamp.Brightness=0.46
        lamp.Range=11.5
        lamp.Color=rgb(255,230,202)
        lamp.Shadows=true
        lamp.Enabled=true
        lamp.Parent=ceiling
        local switch=part("Switch",sx,4,sz,0.55,0.72,0.15,teal,metal)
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
        part("DoorStop",side*2.74,4.45,12.76,0.12,8.9,0.16,oak,wood)
        part("HallWall",side*15.75,6.6,25,0.5,13.2,24,ivory)
    end
    part("Lintel",0,11.5,13,6,5,1,slate)
    part("DoorHeader",0,8.94,13,5.6,0.12,1,oak,wood)
    part("Floor",0,-0.27,25.15,32,0.6,24,oak,wood)
    part("BackWall",0,6.5,37,32,13,0.6,ivory)
    part("Roof",0,13.12,25,32,0.65,24,ivory)
    part("Runner",0,0.065,16.9,27,0.05,3.8,teal,fabric)
    group("Entrance")
    local door=part("OakDoor",0,4.455,13.08,5.6,8.85,0.32,oak,wood)
    for _,side in {-1,1} do
        part("Grip",2.18,4,13.08+side*0.24,0.2,1.5,0.16,slate,metal)
    end
    group()
    for _,y in {0.6,2.7,6.2,8.28} do
        local pin=part("Hinge",-2.8,y,13.26,0.58,0.18,0.18,silver,metal,nil,v(0,0,90))
        pin.Shape=Enum.PartType.Cylinder
        pin.CanCollide=false
    end
    trigger(part("DoorControl",-2.96,4,12.94,0.24,0.6,1.18,silver,metal),"door",6.4,0.45)
    hinge("door",door,-2.8,0,-90,0.82,0.16)
    room=home
    local kiosk=part("TramPass",10,4.3,11.82,2.6,3,0.56,rgb(34,99,170),metal)
    label(kiosk,"T1")
    trigger(kiosk,"quay",6,0.65)
    local direct=part("Express",6.4,4.3,11.82,2.4,2.1,0.56,teal,metal)
    label(direct,"T1  ›")
    trigger(direct,"ride",4.4,0.75)
    light("hall",-1,17,-6,13.58)
    for _,x in {-4,8.8} do part("Partition",x,6.5,28.5,0.4,13,17,ivory) end
    for _,p in {{-13.9,3.2},{-5.45,2.9},{-2.55,3.1},{6.5,4.6},{9.5,1.4},{14.85,1.3}} do
        part("HallPartition",p[1],4.6,20,p[2],9.2,0.45,ivory)
    end
    part("Header",0,10.96,20,31,3.75,0.46,ivory)
    room=model("Bedroom",home)
    light("bedroom",-10,29,-7.7,20.31)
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
    light("kitchen",2,29,5.4,20.31)
    group("Sink")
    part("Cupboard",-1.56,1.55,35,3.72,3.04,3.1,teal)
    part("Pull",-1.56,2.5,33.38,1.2,0.1,0.16,slate,metal)
    part("Counter",-1.56,3.28,35,3.83,0.42,3.2,ivory,tile)
    part("Basin",-1.56,3.535,34.82,2.75,0.09,1.94,slate,metal)
    part("Tap",-1.55,4.18,36,0.16,1.45,0.16,teal,metal)
    part("Spout",-1.55,4.86,35.56,0.16,0.16,1,teal,metal)
    local kitchen=room
    room=model("Range",kitchen)
    group("Cooker")
    part("Stove",2.3,1.75,35,3.56,3.44,3.12,silver,metal)
    for _,x in {1.49,3.11} do
        for _,z in {34.25,35.7} do
            part("Hob",x,3.53,z,0.12,1.14,1.14,coal,metal,nil,v(0,0,90)).Shape=Enum.PartType.Cylinder
        end
    end
    part("Controls",2.3,3.09,33.36,3.45,0.62,0.16,slate,metal)
    for _,x in {0.99,1.56,3.04,3.61} do
        part("Knob",x,3.09,33.18,0.2,0.39,0.39,silver,metal,nil,v(0,90,0)).Shape=Enum.PartType.Cylinder
    end
    for i=-1,1 do part("TimerButton",2.3+i*0.24,3.09,33.24,0.15,0.13,0.08,ivory) end
    part("OvenCavity",2.3,1.58,33.43,3.26,2.2,0.02,coal)
    group("OvenDoor")
    local oven=part("OvenGlass",2.3,1.58,33.31,3.35,2.26,0.21,slate,Enum.Material.Glass)
    oven.Transparency=0.36
    part("OvenHandle",2.3,2.46,33.09,2.81,0.17,0.24,silver,metal)
    hinge("oven",oven,0,-1.13,-83,0.53,-0.105)
    trigger(oven,"oven",4,0.38)
    room=model("FridgeSet",kitchen)
    group("Refrigerator")
    part("Fridge",6.29,4.14,34.97,3.48,7.78,3.15,silver,metal)
    for _,dx in {-1.35,1.35} do
        for _,dz in {-1.26,1.26} do part("Foot",6.29+dx,0.14,34.97+dz,0.32,0.22,0.32,coal) end
    end
    part("CoolerLiner",6.29,4.14,33.38,3.14,7.51,0.03,porcelain)
    for _,y in {1.4,2.87,4.36,5.55,6.91} do part("Rack",6.29,y,33.33,3.13,0.08,0.07,slate) end
    for _,spec in {{"freezer",6.8,2.43},{"fridge",2.88,5.26}} do
        local key,y,h=spec[1],spec[2],spec[3]
        group(key.."Panel")
        local panel=part("FridgeDoor",6.29,y,33.15,3.48,h,0.28,silver,metal)
        part("FridgeGrip",4.91,y,32.89,0.16,h*0.61,0.24,coal,metal)
        if key=="freezer" then label(part("Brand",7.13,7.42,32.99,1.1,0.32,0.04,slate),"NIVA") end
        hinge(key,panel,1.74,0,-96,0.58,-0.14)
        trigger(panel,key,4.5,0.32).KeyboardKeyCode=if key=="freezer" then Enum.KeyCode.F else Enum.KeyCode.E
        if key=="freezer" then prompts[key].UIOffset=Vector2.new(0,-46) end
    end
    room=kitchen
    group("DiningSet")
    part("BreakfastTable",2.25,2.9,26.35,4.1,0.26,3.3,oak,wood)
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
    light("bath",12.2,28,9.65,20.31)
    part("Tiles",12.25,0.055,28.5,6.44,0.045,16.5,rgb(127,153,155),tile)
    group("Porcelain")
    local function china(id,y,z,w,h,d,kind)
        local p=part(id,12.2,y,z,w,h,d,porcelain,nil,kind)
        p.Reflectance=0.065
        return p
    end
    china("Base",0.67,33.97,1.61,1.18,2.39)
    china("Tank",2.67,35.67,2.16,2.91,1.13)
    china("CisternTop",4.18,35.67,2.23,0.11,1.19)
    part("FlushButton",12.2,4.28,35.67,0.09,0.32,0.32,silver,metal,nil,v(0,0,90)).Shape=Enum.PartType.Cylinder
    china("Bowl",1.56,33.62,2.18,0.6,2.88)
    china("Lid",3.06,34.99,2.15,2.34,0.18)
    local seat=china("ToiletSeat",1.96,33.54,2.12,0.2,2.69,"Seat")
    seat.Transparency=1
    -- Сиденье из секций оставляет сквозное отверстие.
    part("BowlInset",12.2,1.873,33.54,1.38,0.025,1.96,slate)
    for n=0,19 do
        local t=math.pi*n/10
        local p=part("RimSeat",12.2+0.87*math.sin(t),1.96,33.54+1.15*math.cos(t),
            0.36,0.19,0.36,porcelain,nil,nil,v(0,math.deg(t),0))
        p.Reflectance=0.065
    end
    group("Washstand")
    part("Washbasin",14.37,3.14,26,2.2,0.91,3.42,ivory)
    part("Mirror",15.37,6.22,26,0.13,4.1,3.34,rgb(165,211,228),metal)
    part("Faucet",15,3.99,26,0.58,0.9,0.25,teal,metal)
    group()
    local russian=(locale or ""):sub(1,2)=="ru"
    local function tr(ru,en) return if russian then ru else en end
    local function refresh()
        local names={door=tr("Дверь","Door"),oven=tr("Духовка","Oven"),fridge=tr("Холодильник","Fridge"),freezer=tr("Морозилка","Freezer")}
        for key,d in doors do
            prompts[key].ObjectText=names[key]
            prompts[key].ActionText=if d.open then tr("Закрыть","Close") else tr("Открыть","Open")
        end
        for key,lamp in lights do
            prompts[key].ActionText=if lamp.Enabled then tr("Выключить свет","Lights off") else tr("Включить свет","Lights on")
        end
        prompts.quay.ActionText=tr("К ближайшему T1","Go to next T1 stop")
        prompts.ride.ActionText=tr("Поездка на T1","Ride T1")
        prompts.alarm.ActionText=tr("Сменить время","Change alarm")
    end
    refresh()
    local function update(data)
        if data.lang~="" and russian~=(data.lang=="ru") then
            russian=data.lang=="ru"
            refresh()
        end
        local time=string.format("%02d:00",data.alarm)
        display.Text=time
        prompts.alarm.ObjectText=tr("Подъём  ","Wake at  ")..time
        prompts.sleep.ActionText=tr("Спать до ","Sleep until ")..time
        local running=false
        for _,pc in data.pcs do if pc.on then running=true end end
        prompts.sleep.ObjectText=if running then tr("ПК включён • идут расходы","PC on • costs continue") else ""
    end
    local function near(player,id)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root or not targets[id] or not prompts[id].Enabled then return false end
        local p=root.Position-origin
        if lights[id] and p.Z<(if id=="hall" then 13.45 else 20.25) then return false end
        return (root.Position-targets[id].Position).Magnitude<=prompts[id].MaxActivationDistance+0.5
            and ((id~="sleep" and id~="alarm") or (p.X< -4.25 and p.Z>20.3)) and ((id~="quay" and id~="ride") or p.Z<12.5)
    end
    local function obstructed(player)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return false end
        local p=root.Position-origin
        return math.abs(p.X)<3.75 and math.abs(p.Z-13.08)<1.36
    end
    local moving={}
    local function toggle(player,id)
        if lights[id] then
            local lamp=lights[id]
            lamp.Enabled=not lamp.Enabled
            targets[id].Color=if lamp.Enabled then teal else slate
            refresh()
            return
        end
        local d=doors[id]
        if not d or moving[id] or (id=="door" and d.open and obstructed(player)) then return end
        d.open=not d.open
        prompts[id].Enabled=false
        d.leaf.CanCollide=false
        moving[id]=d
    end
    local function step(dt,player)
        for id,d in moving do
            if id=="door" and not d.open and obstructed(player) then d.open=true end
            d.phase=math.clamp(d.phase+(if d.open then dt else -dt)/d.duration,0,1)
            d.leaf.CFrame=d.pose(d.phase)
            if d.phase==(if d.open then 1 else 0) then
                d.leaf.CanCollide=not d.open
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
    return {near=near,update=update,toggle=toggle,rest=rest,step=step}
end
return Home
