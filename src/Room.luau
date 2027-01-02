local CityLayout=require(game:GetService("ReplicatedStorage"):WaitForChild("CityLayout"))
local TransportCollision=require(script.Parent.TransportCollision)
local WorkshopTech=require(script.Parent.WorkshopTech)
local Interaction=require(script.Parent.Interaction)
local HousePower=require(script.Parent.HousePower)
local Room={}
local rgb=Color3.fromRGB
local steel=rgb(54,73,93)
local dark=rgb(24,37,52)
local white=rgb(224,236,237)
local blue=rgb(74,204,255)
local wood=rgb(201,147,94)
local green=rgb(79,237,157)
local red=rgb(255,87,68)
local spectrum={red,green,blue}
local neon=Enum.Material.Neon
local metal=Enum.Material.Metal

function Room.new(slot,interact,unpackItem,farm,locale,Home,path,District)
    local model=Instance.new("Model")
    model.Name="Workshop_"..slot
    local offset=Vector3.new((slot-1)*path.spacing,0,0)
    CityLayout.water(offset,workspace.Terrain)
    local parent=model
    local power=HousePower.new()
    local interior=false
    local function decorative(b)
        b.CanCollide=false
        b.CanQuery=false
        b.CanTouch=false
        b.CastShadow=false
        return b
    end
    local function part(x,y,z,w,h,d,c,mat,class)
        local b=Instance.new(class or "Part")
        b.Anchored=true
        b.Size=Vector3.new(w,h,d)
        b.Position=offset+Vector3.new(x,y,z)
        b.Material=mat or Enum.Material.SmoothPlastic
        b.Color=c
        b.Parent=parent
        if interior and mat==neon then power.neon("workshop",b) end
        return b
    end
    local function sign(b,text,color)
        local panel=Instance.new("SurfaceGui")
        panel.Face=Enum.NormalId.Back
        panel.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
        panel.PixelsPerStud=60
        panel.MaxDistance=36
        panel.Active=false
        panel.LightInfluence=0
        panel.Parent=b
        if interior then power.connect("workshop",panel,"LightInfluence",0,1) end
        local label=Instance.new("TextLabel")
        label.Size=UDim2.fromScale(1,1)
        label.BackgroundTransparency=1
        label.TextColor3=color
        label.Font=Enum.Font.GothamBold
        label.TextScaled=true
        label.Text=text
        label.Parent=panel
        return label
    end
    local function lamp(b,c,r,brightness)
        local light=Instance.new("PointLight")
        light.Color=c
        light.Range=r
        light.Brightness=brightness
        light.Parent=b
        if interior then power.lamp("workshop",light) end
    end
    local function strip(x,y,z,length)
        for i,c in spectrum do
            part(x+(i-2)*length/3,y,z,length/3,0.12,0.1,c,neon)
        end
    end
    local targets={}
    local function terminal(b,id)
        targets[id]=b
        local prompt=Instance.new("ProximityPrompt")
        prompt.ObjectText=""
        prompt.ActionText="FarmOS"
        prompt.HoldDuration=0.28
        prompt.RequiresLineOfSight=true
        prompt.MaxActivationDistance=8
        prompt.ClickablePrompt=true
        prompt.Parent=b
        prompt.Triggered:Connect(function(visitor) interact(visitor,id) end)
    end
    -- Серверные настилы совпадают с локальными остановками даже у разных игроков.
    local stops={}
    local function boardingPrompt(b,id)
        local prompt=Instance.new("ProximityPrompt")
        prompt.HoldDuration=0.55
        prompt.RequiresLineOfSight=true
        prompt.MaxActivationDistance=5
        prompt.ClickablePrompt=true
        prompt.Parent=b
        prompt.Triggered:Connect(function(visitor) interact(visitor,id) end)
        return prompt
    end
    local district=Instance.new("Model")
    district.Name="District"
    district.Parent=model
    parent=district
    local public=District.new(path,part,sign,interact)
    local moveTransport=TransportCollision.new(district,path,offset)
    for i,name in path.stations do
        local x,z,side=path.landing(i)
        local cfg=path.stop
        local y=cfg.level
        local deck=part(x,(y-0.02)/2,z,cfg.width,y+0.02,cfg.length,steel,Enum.Material.Concrete)
        deck.Name="Promenade"
        for _,k in {-1,1} do
            for n=1,3 do
                local h=y*(1-n/4)
                part(x,(h-0.02)/2,z+k*(cfg.length/2+(n-0.5)*cfg.stair),cfg.width,h+0.02,cfg.stair,steel,Enum.Material.Concrete).Name="StationStair"
            end
        end
        for _,k in {-1,1} do
            for _,sideX in {-1,1} do
                local run,rise=cfg.stair*3,y*0.75
                local beam=decorative(part(x+sideX*cfg.width/2,rise/2,z+k*(cfg.length/2+run/2),
                    0.17,0.36,math.sqrt(run*run+rise*rise),steel,metal))
                beam.Name="PlatformStringer"
                beam.Orientation=Vector3.new(k*math.deg(math.atan(rise/run)),0,0)
            end
        end
        -- Визуальные элементы Transit используют ту же систему координат перрона.
        local function support(dx,dy,dz,w,h,d)
            local p=part(x+side*dx,y+dy,z+dz,w,h,d,steel)
            p.Transparency=1
            p.Name="PlatformSolid"
            return p
        end
        for _,k in {-1,1} do support(2.94,5.2,k*9.72,0.34,10.4,0.34) end
        support(2.41,1.56,0,1.96,0.32,8)
        support(3.28,2.52,0,0.22,1.9,8)
        local awning=support(0,10.5,0,cfg.width,0.36,cfg.length)
        lamp(awning,rgb(238,232,215),14,0.42)
        local info=part(x,y+8.45,z-6.55,6.1,1.56,0.2,dark,metal)
        info.Name="Timetable"
        for _,sideX in {-1,1} do
            part(x+sideX*2.56,y+9.775,z-6.55,0.12,1.09,0.15,steel,metal).Name="BoardHanger"
        end
        local function promptAt(source,id,dx,dz)
            local point=offset+Vector3.new(x+side*dx,y+2.5,z+dz)
            local attachment=Instance.new("Attachment")
            attachment.Name=id.."Action"
            attachment.Position=point-source.Position
            attachment.Parent=source
            local prompt=boardingPrompt(attachment,id)
            prompt.Enabled=false
            return prompt,point
        end
        local board,boardAt=promptAt(info,"board",-1.92,0)
        board.ObjectText="T1  ·  "..name
        local tx,tz=path.disembark(i)
        stops[i]={landing=offset+Vector3.new(tx,y+3.4,tz),board=board,
            boardAt=boardAt,x=x,z=z,side=side,label=sign(info,"T1",green)}
    end
    parent=model
    local function atTerminal(player,id)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        return root and public[id] and (root.Position-public[id].Position).Magnitude<=8
            and CityLayout.atCounter(id,root.Position-offset) and Interaction.visible(player,public[id])
    end
    local function arrive(player,i)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local stop=stops[i]
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
        root.CFrame=CFrame.lookAt(stop.landing,stop.landing+Vector3.new(-stop.side,0,-0.45))
    end
    local function ride(player,time)
        local char=player.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local human=char:FindFirstChildOfClass("Humanoid")
        if human and not human.Sit then human.Sit=true end
        root.Anchored=true
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
        root.CFrame=(path.poseAt(time,"T1")+offset)*CFrame.new(path.passenger())
    end
    local function unseat(player)
        local char=player.Character
        local human=char and char:FindFirstChildOfClass("Humanoid")
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if human then human.Sit=false end
        if root then root.Anchored=false end
    end
    local function within(player,i,id)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local stop=stops[i]
        if not root or not stop or id~="board" or root.Anchored then return false end
        local p=root.Position-offset
        local onDeck=math.abs(p.X-stop.x)<=path.stop.width/2+0.4
        local doorX=stop.x-stop.side*(path.stop.gap-path.car.width/2)
        local threshold=id=="board" and math.abs(p.X-doorX)<=1.4 and math.abs(p.Z-stop.z)<path.car.door/2-0.45
        return (onDeck or threshold) and p.Y>path.stop.level
            and (root.Position-stop.boardAt).Magnitude<=5.7
            and Interaction.visible(player,nil,stop.boardAt)
    end
    local function outside(player)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return false end
        local pos=root.Position-offset
        return CityLayout.outside(pos.X,pos.Y,pos.Z)
    end
    local function swimming(player)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root or outside(player) then return false end
        local p=root.Position-offset
        return p.Y<=CityLayout.river.surface+2.5 and CityLayout.inRiver(p.X,p.Y,p.Z)
    end
    local function rescue(player)
        if not swimming(player) then return false end
        local root=player.Character:FindFirstChild("HumanoidRootPart")
        local p=root.Position-offset
        local nearest=CityLayout.nearestExit(p.X,p.Z)
        if not nearest then return false end
        local function tryExit(target)
            local at=CFrame.new(offset+Vector3.new(target.x,3.7,target.z))
            if workspace.GetPartBoundsInBox then
                for _,b in workspace:GetPartBoundsInBox(at,Vector3.new(3.4,5.8,3.4)) do
                    if b.CanCollide and not b:IsDescendantOf(player.Character) then return false end
                end
            end
            unseat(player)
            root.AssemblyLinearVelocity=Vector3.zero
            root.AssemblyAngularVelocity=Vector3.zero
            root.CFrame=at
            return true
        end
        if tryExit(nearest) then return true end
        for _,target in CityLayout.exits do
            if target~=nearest and target.side==nearest.side and tryExit(target) then return true end
        end
        return false
    end
    local lastScreen,activeBoard
    local function transportStep(player,time,screen,jump)
        local crossing=moveTransport(player,time,screen,jump,arrive)
        if crossing and within(player,crossing,"board") then interact(player,"board") end
        local _,at=path.tram(time)
        local enabled=screen=="walk" and path.open(time) and at or nil
        if enabled~=activeBoard or lastScreen~=screen then
            for i,stop in stops do
                stop.board.Enabled=i==enabled
            end
            lastScreen,activeBoard=screen,enabled
        end
    end
    local function near(player,id)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local target=targets[id]
        return root and target and not outside(player) and root.Position.Z>target.Position.Z
            and (root.Position-target.Position).Magnitude<=8.5
            and CityLayout.roomAt(root.Position-offset)=="workshop" and Interaction.visible(player,target)
    end

    local spawn=part(0,0.05,3,3,0.1,3,steel,nil,"SpawnLocation")
    local function home(player)
        local char=player.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local human=char:FindFirstChildOfClass("Humanoid")
        if human and human.SeatPart then
            local weld=human.SeatPart:FindFirstChild("SeatWeld")
            if weld and weld.Part1 and weld.Part1:IsDescendantOf(char) then weld:Destroy() end
            human.Sit=false
        end
        char:PivotTo(CFrame.new(spawn.Position+Vector3.new(0,3.8,0)))
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
    end
    spawn.Transparency=1
    spawn.Duration=0
    spawn.CanCollide=false
    for _,v in spawn:GetChildren() do if v:IsA("Decal") then v:Destroy() end end
    interior=true
    spawn.CanQuery=false
    part(0,-3.015,12.15,33,5.97,50.3,steel).Name="Foundation"
    -- Крайние плиты подрезаны по внутренним граням стен. Последний ряд
    -- доходит до порога. Один уровень чистого пола в обеих частях дома.
    for i=0,7 do
        local left,right=math.max(-15.5,-16+i*4),math.min(15.5,-12+i*4)
        for j=0,5 do
            local a,b=-12+j*4,if j==5 then 12.5 else -8+j*4
            local tint=if (i+j)%2==0 then rgb(142,159,172) else rgb(138,155,168)
            part((left+right)/2,0,(a+b)/2,right-left,0.06,b-a,tint).Name="FloorTile"
        end
    end
    part(0,0,13,31,0.06,1,steel,metal).Name="Threshold"
    local apartment=Home.new(model,offset,interact,locale,power)
    for _,x in {-7,7} do
        decorative(part(x,12.71,-4,0.11,1.58,0.11,steel,metal)).Name="GarageLampDrop"
        decorative(part(x,13.428,-4,0.81,0.142,0.62,steel,metal)).Name="LampMount"
        decorative(part(x,11.98,-4,3.75,0.14,0.79,steel,metal)).Name="WorkshopShade"
        local lampBar=decorative(part(x,11.86,-4,3.6,0.12,0.68,rgb(218,227,235),neon))
        lampBar.Name="WorkshopLight"
        lamp(lampBar,rgb(229,240,255),13.5,0.48)
    end
    part(-15.44,2,0.25,0.12,3.94,24.5,steel)
    for i,c in spectrum do
        part(-15.4,4.03,0.25+(i-2)*24.5/3,0.2,0.12,24.5/3,c,neon)
        part(15.4,12.51,0.25+(i-2)*24.5/3,0.2,0.12,24.5/3,c,neon)
        -- Рельсы под потолком и разметка мастерской
        part(0,13,(i-2)*8,31,0.35,0.32,steel,metal)
        part(0,12.795,(i-2)*8,24,0.06,0.12,c,neon)
        part((i-2)*6,0.04,-4.06,6,0.02,0.09,c)
    end
    for _,x in {-8,8} do
        part(x,13.4,0,1,0.2,19,steel)
        part(x,13.24,0,0.6,0.12,18,white,neon)
    end

    -- Проём и механизм ворот собираются в Home.
    part(13,0.05,4,0.86,0.04,13,dark)
    for z=-2,10 do
        part(13,0.08,z,0.95,0.03,0.42,red).Orientation=Vector3.new(0,27,0)
    end

    local function isRussian(data)
        return data.lang=="ru" or (data.lang=="" and (locale or ""):sub(1,2)=="ru")
    end

    -- Каждый товар имеет постоянную ячейку, чтобы соседние коробки не прыгали
    -- при распаковке. На телефоне и ПК используется одно удержание.
    local shelf=Instance.new("Model")
    shelf.Name="Shelf"
    shelf.Parent=model
    parent=shelf
    local function rack(name,x,y,z,w,h,d)
        local p=decorative(part(x,y,z,w,h,d,steel,metal))
        p.Name=name
        return p
    end
    for _,k in {-1,1} do
        rack("RackBrace",-15.1465,4,5,0.093,0.109,10.81).Orientation=Vector3.new(k*42.7,0,0)
    end
    for _,x in {-15,-12.7} do
        for _,z in {1,9} do
            part(x,4,z,0.2,8,0.25,dark,metal)
            rack("RackFoot",x,0.11,z,0.46,0.16,0.48)
            local flange=rack("UprightFlange",x+0.126,4,z,0.052,7.62,0.16)
            WorkshopTech.grid(flange,Enum.NormalId.Right,1,30,dark,"▪")
            for _,y in {1,7} do rack("ShelfBolt",x+0.174,y,z,0.05,0.123,0.123).Shape=Enum.PartType.Cylinder end
        end
    end
    for y=1,7,2 do
        part(-13.85,y,5,2.6,0.18,8.35,wood,Enum.Material.Wood)
        decorative(part(-12.52,y,5,0.06,0.16,8.35,steel,metal))
    end
    local deliveries={}
    local function nearBox(player,sku)
        local entry=deliveries[sku]
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not entry or not root or outside(player) then return false end
        local delta=root.Position-entry.carton.Position
        return delta.X>0.95 and (root.Position-entry.face).Magnitude<=7.5
            and CityLayout.roomAt(root.Position-offset)=="workshop"
            and Interaction.visible(player,entry.carton,entry.face)
    end
    local wraps={gear=blue,cpu=green,gpu=red,ram=green,psu=red}
    local function pack(product,index)
        local sku=product.id
        local column=(index-1)%4
        local level=math.floor((index-1)/4)
        local z=2.15+1.9*column
        local height=if product.kind=="gear" then 1.48 elseif product.kind=="ram" then 0.76 else 1.08
        local y=1.09+2*level+height/2
        local parcel=Instance.new("Model")
        parcel.Name="Box_"..sku
        parent=parcel
        local carton=part(-13.65,y,z,1.92,height,1.76,rgb(194,143,89))
        carton.Name="Package_"..sku
        local flap=decorative(part(-13.65,y+height/2+0.007,z,1.937,0.014,0.349,rgb(151,102,62)))
        flap.Name="CartonFlap"
        for _,k in {-1,1} do
            local fold=decorative(part(-13.65+k*0.762,y+height/2+0.006,z,0.021,0.012,1.749,dark))
            fold.Name="BoxFold"
        end
        local tape=wraps[product.kind] or blue
        decorative(part(-13.65,y+height/2+0.027,z,1.92,0.026,0.21,tape))
        decorative(part(-12.674,y,z,0.03,height,0.21,tape))
        local label=sign(carton,product.name,dark)
        label.Parent.Face=Enum.NormalId.Right
        label.Parent.MaxDistance=20
        label.Parent.ZOffset=0.045
        label.BackgroundTransparency=0
        label.BackgroundColor3=white
        label.Size=UDim2.fromScale(0.9,0.54)
        label.Position=UDim2.fromScale(0.05,0.23)
        label.TextWrapped=true
        local prompt=Instance.new("ProximityPrompt")
        prompt.Name="Unpack_"..sku
        prompt.Exclusivity=Enum.ProximityPromptExclusivity.OnePerButton
        prompt.ObjectText=product.name
        prompt.HoldDuration=0.72
        prompt.RequiresLineOfSight=true
        prompt.MaxActivationDistance=7
        prompt.ClickablePrompt=true
        prompt.UIOffset=Vector2.new(0,-72)
        -- Луч к центру верхней коробки мог упираться в край полки.
        local face=Instance.new("Attachment")
        face.Name="ParcelFace"
        face.Position=Vector3.new(1.16,0,0)
        face.Parent=carton
        prompt.Parent=face
        local function open(visitor)
            if prompt.Enabled and deliveries[sku] and deliveries[sku].carton==carton and nearBox(visitor,sku) then
                unpackItem(visitor,sku)
            end
        end
        prompt.Triggered:Connect(open)
        parcel.Parent=shelf
        parent=model
        return {model=parcel,carton=carton,face=carton.Position+face.Position,prompt=prompt,label=label}
    end
    local function updateDeliveries(data)
        local ru=isRussian(data)
        for index,product in farm.catalog do
            local sku=product.id
            local entry=deliveries[sku]
            if data.boxes[sku] then
                if not entry then
                    entry=pack(product,index)
                    deliveries[sku]=entry
                end
                local blocked=farm.onDesk[sku] and not data.gear.desk
                if entry.ru~=ru or entry.blocked~=blocked then
                    entry.ru,entry.blocked=ru,blocked
                    entry.prompt.Enabled=not blocked
                    entry.prompt.ActionText=if ru then "Распаковать" else "Unpack"
                    entry.label.BackgroundColor3=if blocked then rgb(255,209,148) else white
                    entry.label.Text=product.name..(if farm.qty(data.boxes[sku])>1 then " ×"..data.boxes[sku] else "")..(if blocked then (if ru then "\nНужен стол" else "\nDesk required") else "")
                end
            elseif entry then
                entry.model:Destroy()
                deliveries[sku]=nil
            end
        end
    end
    parent=model

    -- Оконный проём и наружная часть рамы заданы в HouseShell.
    strip(0,11,-11.95,30)
    local updateEquipment=WorkshopTech.workshop(model,offset,power)
    local stations={}
    local models={}
    local function install(i)
        local station=Instance.new("Model")
        station.Name="PC0"..i
        models[i]=station
        station.Parent=model
        parent=station
        local x=if i==1 then -6 else 5.5
        local tower=x-2.96
        local main=i==1
        local graphite=rgb(52,51,50)
        local rubber=rgb(19,23,29)
        local silver=rgb(184,185,176)
        local trim=if main then rgb(105,101,96) else rgb(68,71,73)
        local ivory=rgb(233,225,199)
        local pcb=if main then rgb(64,135,94) else rgb(32,99,81)
        local printFace=WorkshopTech.print
        local right=Enum.NormalId.Right
        local leds={}
        -- Декоративные детали не участвуют в столкновениях и поиске пути.
        local function detail(name,px,y,z,w,h,d,c,mat)
            local p=decorative(part(px,y,z,w,h,d,c,mat))
            p.Name=name
            return p
        end
        local function statusLight(px,y,z,w,h,d)
            local led=detail("StatusLED",px,y,z,w,h,d,blue,neon)
            table.insert(leds,led)
        end
        local screen,display
        local function port(id,...)
            local p=detail(...)
            p:SetAttribute("WirePort",id..i)
            return p
        end
        local function addDesk()
            part(x,3,-9.6,8.5,0.35,4.35,if main then wood else rgb(91,91,93),Enum.Material.Wood).Name="Desk"
            for _,dx in {-3.8,3.8} do
                part(x+dx,1.5425,-9.6,0.28,2.565,4,graphite,metal)
                part(x+dx,0.175,-9.6,0.48,0.17,4.1,rubber)
            end
            -- В задней поперечине оставлен вывод к закреплённому жгуту.
            detail("DeskCrossbar",x-3.355,2.61,-11.43,0.61,0.326,0.202,graphite,metal)
            detail("DeskCrossbar",x+0.405,2.61,-11.43,6.51,0.326,0.202,graphite,metal)
            detail("WireGuide",x-2.95,2.742,-11.43,0.2,0.166,0.202,steel,metal)
            for _,k in {-1,1} do
                detail("DeskBracket",x+k*3.53,2.722,-9.18,0.26,0.206,2.82,silver,metal)
            end
            if main then strip(x,2.765,-7.55,8.45) end
            part(x,0.06,-8.1,8.45,0.06,7.44,dark).Name="ChairMat"
            detail("DeskMat",x+1.23,3.19,-8.68,5.68,0.026,2.22,if main then dark else rubber,Enum.Material.Fabric)
            detail("DeskEdge",x,3.01,-7.407,8.48,0.187,0.041,if main then rgb(164,103,54) else graphite,Enum.Material.Wood)
            detail("CableBasket",x,2.422,-11.266,6.192,0.079,0.521,graphite,metal)
            detail("TrayRim",x-0.4125,2.643,-11.04,5.365,0.363,0.068,steel,metal)
            detail("TrayRim",x+2.8325,2.643,-11.04,0.525,0.363,0.068,steel,metal)
            for _,side in {-1,1} do
                detail("TrayClip",x+side*2.15,2.643,-11.478,0.16,0.364,0.085,steel,metal)
            end
            local grommet=detail("Grommet",x+2.42,3.20,-10.96,0.05,0.36,0.36,rubber)
            grommet.Shape,grommet.Orientation=Enum.PartType.Cylinder,Vector3.new(0,0,90)
            port("hub","CordInlet",x+2.42,3.254,-10.96,0.245,0.067,0.238,steel,metal)
            port("under","CableBushing",x+2.42,2.77,-10.96,0.19,0.11,0.16,rubber)
        end
        local chairModel
        local function addChair(premium)
            if chairModel then chairModel:Destroy() end
            chairModel=Instance.new("Model")
            chairModel.Name=if premium then "FormaAir" else "StandardChair"
            chairModel.Parent=station
            parent=chairModel
            -- Кресло развёрнуто к монитору. У второго рабочего места выше спинка.
            local seatX=x+0.9
            local cushion=if premium then rgb(38,109,117) elseif main then steel else graphite
            local fabric=Enum.Material.Fabric
            local seat=part(seatX,1.86,-5.67,2.22,0.4,2.12,cushion,fabric,"Seat")
            seat.Name="DeskChair"
            chairModel.PrimaryPart=seat
            detail("SeatPan",seatX,1.56,-5.67,2.17,0.2,2.06,rubber)
            detail("SeatPost",seatX,1,-5.67,0.34,0.92,0.34,silver,metal)
            for k=0,4 do
                local angle=k*math.pi*2/5
                local dx,dz=math.sin(angle),math.cos(angle)
                detail("ChairFoot",seatX+dx*0.54,0.46,-5.67+dz*0.54,0.19,0.16,1.15,graphite,metal).Orientation=Vector3.new(0,k*72,0)
                detail("Caster",seatX+dx,0.24,-5.67+dz,0.22,0.3,0.3,rubber).Shape=Enum.PartType.Cylinder
            end
            local high=premium or not main
            local h=if high then 3.04 else 2.62
            detail("Backrest",seatX,1.65+h/2,-4.55,2.06,h,0.30,cushion,fabric)
            detail("Lumbar",seatX,2.53,-4.77,1.79,0.8,0.14,cushion,fabric)
            if high then detail("Headrest",seatX,4.99,-4.59,1.55,0.6,0.38,cushion,fabric) end
            for _,dir in {-1,1} do
                detail("Stitch",seatX+dir*0.92,1.65+h/2,-4.708,0.024,h-0.15,0.016,if premium then blue else silver,fabric)
                detail("ArmPost",seatX+dir*1.2,2.04,-5.53,0.14,1.12,0.24,graphite,metal)
                detail("Armrest",seatX+dir*1.2,2.68,-5.58,0.29,0.16,1.33,rubber,fabric)
            end
            detail("LiftHandle",seatX+0.62,1.34,-5.57,0.9,0.095,0.14,graphite)
            detail("LiftGrip",seatX+1.12,1.34,-5.57,0.27,0.15,0.21,rubber)
            for _,b in chairModel:GetChildren() do
                if b~=seat then Home.attach(seat,b) end
            end
            parent=station
        end
        local function addMonitor()
            -- Экран, опора, нижняя рамка с кнопками и индикатором.
            local mx=x+0.92
            local width=if main then 4.12 else 4.78
            local height=width*9/16
            local bezel=if main then 0.14 else 0.06
            local cy=4.26+height/2
            part(mx,3.26,-10.65,2.08,0.16,1.17,graphite,metal)
            part(mx,4.02,-10.78,0.36,1.55,0.34,if main then graphite else silver,metal)
            detail("StandInlay",mx,3.79,-10.59,0.12,0.72,0.04,rubber)
            part(mx,cy,-10.6,width+2*bezel,height+2*bezel,0.28,rubber,metal)
            detail("VesaArm",mx,4.785,-10.972,0.64,0.518,0.178,graphite,metal)
            port("display","DisplayPlug",mx+0.663,4.742,-10.999,0.278,0.21,0.148,rubber)
            local shield=detail("DisplayShell",mx,cy,-10.835,width*0.86,height*0.79,0.18,trim,metal)
            for _,side in {-1,1} do
                detail("TiltBearing",mx+side*0.33,4.785,-10.972,0.048,0.176,0.176,silver,metal).Shape=Enum.PartType.Cylinder
                detail("MonitorPad",mx+side*0.79,3.18,-10.65,0.219,0.012,0.79,rubber)
                detail("VentSlot",mx+side*width*0.31,cy+height*0.39,-10.929,width*0.18,0.061,0.026,rubber)
            end
            WorkshopTech.grid(shield,Enum.NormalId.Front,20,7,rubber,"|")
            detail("DisplayLine",mx,cy+height/2+bezel*0.55,-10.449,width,0.027,0.025,trim,metal)
            detail("MonitorChin",mx,4.15,-10.4,width+2*bezel,0.22,0.12,graphite)
            for j=1,4 do
                detail("MonitorButton",mx+width/2-0.18-j*0.14,4.14,-10.345,0.08,0.04,0.04,silver)
            end
            statusLight(mx+width/2-0.1,4.14,-10.345,0.11,0.05,0.04)
            sign(detail("BezelLogo",mx,4.15,-10.35,0.62,0.13,0.04,graphite),"VEKTOR",silver)
            screen=part(mx,cy,-10.425,width,height,0.08,rgb(9,22,44))
            screen.Name="Monitor"
            display=sign(screen,"",blue)
            display.Name="IdleClock"
            display.Size=UDim2.fromScale(0.82,0.48)
            display.Position=UDim2.fromScale(0.09,0.26)
            lamp(screen,blue,4,0.32)
        end
        local function addKeyboard()
            local kx=x+0.86
            port("keys","KeyBoot",kx,3.275,-9.155,0.185,0.106,0.147,rubber)
            local boardWidth=if main then 3.19 else 3.92
            detail("Keyboard",kx,3.263,-8.47,boardWidth,0.12,1.24,trim,metal)
            detail("KeyboardEdge",kx,3.267,-7.846,boardWidth-0.1,0.061,0.021,if main then ivory else silver,metal)
            local first=kx-boardWidth/2+0.18
            local function key(px,z,span,color)
                detail("Keycap",px+(span-1)*0.105,3.375,z,0.21*span-0.033,0.105,0.177,color)
            end
            for row=1,4 do
                local shift=({0,0.25,0.5,1.25})[row]
                local count=({12,12,11,10})[row]
                local z=-9.105+row*0.215
                local cap=if main then rgb(182,185,177) else rgb(87,92,93)
                if shift>0 then key(first,z,1+shift,steel) end
                for col=1,count do
                    local hot=main and ((row==2 and col==2) or (row==3 and col<=3))
                    local pos=if shift==0 then col-1 else col+shift
                    key(first+pos*0.21,z,1,if hot then blue elseif main and row==1 and col==1 then red else cap)
                end
                local used=if shift==0 then count else count+1+shift
                key(first+used*0.21,z,14-used,if main and row==3 then green else steel)
            end
            for col=0,2 do
                key(first+col*0.21,-8.03,1,steel)
                key(first+(11+col)*0.21,-8.03,1,steel)
            end
            key(first+0.21*3,-8.03,8,if main then silver else steel)
            if not main then
                for row=0,4 do
                    for col=0,2 do
                        key(first+3.09+0.21*col,-8.89+0.215*row,1,steel)
                    end
                end
            end
        end
        local function addMouse()
            local mouse=x+3.23
            local casing=Instance.new("Model")
            casing.Name="MouseAssembly"
            casing.Parent=station
            parent=casing
            casing.PrimaryPart=detail("MouseBase",mouse,3.251,-8.49,0.69,0.098,1.17,rubber)
            detail("MousePalm",mouse,3.442,-8.26,0.656,0.21,0.716,trim).Shape=Enum.PartType.Ball
            detail("MouseSeam",mouse,3.406,-8.672,0.584,0.05,0.032,rubber)
            port("mouse","MouseCableBoot",mouse,3.26,-9.048,0.103,0.099,0.212,rubber)
            detail("DPI",mouse,3.55,-8.51,0.081,0.046,0.13,if main then blue else silver)
            for k=0,1 do
                detail("ThumbKey",mouse-0.321,3.382,-8.543+k*0.21,0.074,0.07,0.168,silver)
            end
            detail("Mouse",mouse,3.349,-8.49,0.66,0.098,1.15,graphite)
            for _,side in {-1,1} do
                detail("SideGrip",mouse+side*0.297,3.318,-8.45,0.11,0.143,0.63,rubber)
                detail("WheelTrim",mouse+side*0.042,3.463,-8.73,0.017,0.17,0.17,silver).Shape=Enum.PartType.Cylinder
                local button=detail("MouseButton",mouse+side*0.145,3.435,-8.817,0.245,0.088,0.48,if main then silver else steel)
                button.Orientation=Vector3.new(-9,0,0)
            end
            detail("ScrollWheel",mouse,3.463,-8.73,0.077,0.19,0.19,rubber).Shape=Enum.PartType.Cylinder
            detail("MouseLogo",mouse,3.543,-8.24,0.09,0.025,0.13,if main then blue else silver)
            for _,b in casing:GetChildren() do
                if b~=casing.PrimaryPart then Home.attach(casing.PrimaryPart,b) end
            end
            parent=station
        end
        -- Стекло смотрит вправо к монитору. u — глубина от стенки к наблюдателю.
        local z0=-9.6
        local function component(name,u,y,z,thick,h,d,color,mat)
            return detail(name,tower-1.11+u,y,z0+z,thick,h,d,color,mat or metal)
        end
        local copper=rgb(214,143,71)
        local function addCase()
            -- Сохраняем габарит и коллайдер 1.86 × 4.66 × 4.01. Стенки полые.
            local shell=part(tower-0.18,5.51,z0,1.86,4.66,4.01,trim,metal)
            shell.Name="Case"
            shell.Transparency=1
            component("SidePanel",0.045,5.51,0,0.09,4.66,4.01,trim)
            for _,k in {-1,1} do
                component("RoofRail",1.14+0.957*k,7.76,0,0.185,0.16,4.01,trim)
                component("RoofEnd",1.14,7.76,1.89*k,1.729,0.16,0.23,trim)
                component("EndPlate",1.14,5.51,k*1.95,2.1,4.34,0.11,if k==1 then graphite else trim)
                component("Seal",2.22,5.51,k*1.9,0.06,4.34,0.19,rubber)
                component("GlassEdge",2.224,5.51+k*2.18,0,0.04,0.044,3.8,blue)
                for _,j in {-1,1} do
                    component("CaseScrew",2.26,5.51+j*2.06,1.9*k,0.02,0.1,0.1,silver).Shape=Enum.PartType.Cylinder
                end
            end
            component("Rim",1.14,3.26,0,2.1,0.16,4.01,trim)
            WorkshopTech.chassis(component,detail,tower,z0,farm.specs[i])
            -- Открытое сервисное окно над коротким стеклом отсека питания.
            component("ServiceRail",2.16,4.438,0,0.085,0.071,3.781,trim)
            local glass=component("CaseGlass",2.16,3.871,0,0.05,1.063,3.77,rgb(53,99,123),Enum.Material.Glass)
            glass.Transparency=0.70
            glass.Reflectance=0.055
            local stripLight=component("CaseLight",1.82,7.63,0,0.14,0.05,3.54,if main then blue else white,neon)
            lamp(stripLight,rgb(203,233,255),3.5,0.42)
            local motherboard=component("Mainboard",0.19,6,-0.13,0.15,3.1,3.32,pcb,Enum.Material.SmoothPlastic)
            WorkshopTech.grid(motherboard,right,21,21,rgb(147,171,103),".")
            for n=1,7 do
                component("VRM",0.345,7.36,-1.59+n*0.22,0.14,0.15,0.14,steel)
                component("SinkFin",0.41,5.69+n*0.18,-1.44,0.27,0.082,0.42,silver)
            end
            component("PCIe",0.34,4.93,-0.14,0.14,0.14,2.76,ivory)
            component("NVMe",0.32,5.387,-0.42,0.09,0.13,1.48,pcb)
            for j=0,3 do component("Flash",0.38,5.387,-0.93+0.31*j,0.026,0.107,0.23,rubber) end
            component("SSD",0.62,3.84,0.91,0.84,0.58,0.86,trim)
            local drive=component("DriveLabel",1.055,3.84,0.91,0.025,0.39,0.69,ivory)
            printFace(drive,right,farm.specs[i].disk.."\n||| ||| | ||",rubber,270,112)
            component("SATACable",0.97,4.287,0.91,0.09,0.31,0.119,red)
            component("HarnessPlug",0.391,6.69,1.592,0.38,0.18,0.309,graphite)
            component("HarnessBoot",0.326,4.522,1.614,0.5,0.219,0.292,rubber)
            for n=0,2 do
                local wire=component("PowerLead",0.52,5.628,1.549+0.071*n,2.03,0.063,0.063,if main then spectrum[n+1] else graphite)
                wire.Shape,wire.Orientation=Enum.PartType.Cylinder,Vector3.new(0,0,90)
            end
            detail("ACShank",tower-0.47,3.84,-11.666,0.19,0.147,0.057,steel,metal)
            port("ac","ACPlug",tower-0.47,3.84,-11.768,0.252,0.206,0.205,rubber)
            detail("ACOutlet",tower-0.47,3.382,-11.901,0.448,0.347,0.198,ivory)
            port("supply","MainsBoot",tower-0.47,3.379,-11.743,0.205,0.142,0.118,rubber)
            detail("BusShank",tower-0.475,6.587,-11.681,0.16,0.077,0.147,graphite,metal)
            port("usb","HubPlug",tower-0.475,6.587,-11.761,0.184,0.095,0.19,steel,metal)
            port("usbClip","HubTie",x-2.95,2.776,-11.86,0.138,0.127,0.28,graphite,metal)
            local jack=tower-0.6
            local plug=if main then "PatchPlug" else "LAN2Plug"
            port("lan",plug,jack,6.12,-11.796,0.19,0.175,0.21,blue)
            port("patch",plug,-14.46,6.12,if main then -10.825 else -10.375,0.29,0.175,0.19,blue)
            local runY=if main then 3.568 else 2.162
            port("elbow","CableElbow",if main then -13.94 else -13.47,4.35,-11.89,0.17,0.145,0.22,steel,metal)
            port("tie","WallTie",if main then -13.59 else -13.07,runY,-11.899,0.158,0.174,0.202,steel,metal)
            port("lanClip","PatchTie",jack-0.368,runY,-11.895,0.159,0.182,0.21,steel,metal)
            if not main then
                for _,at in {-10,-6,-2,1} do
                    detail("WallTie",at,runY,-11.896,0.141,0.149,0.208,steel,metal)
                end
            end
            -- Три впускных вентилятора в одной вертикальной плоскости.
            for n=0,2 do
                local y=4.05+1.24*n
                local function front(name,z,r,d,col)
                    local p=detail(name,tower,y,z0+z,d,r,r,col,metal)
                    p.Shape=Enum.PartType.Cylinder
                    p.Orientation=Vector3.new(0,90,0)
                end
                front("Intake",2.028,1.16,0.045,if main then spectrum[n+1] else silver)
                front("IntakeInset",2.058,1.04,0.015,rubber)
                front("IntakeHub",2.087,0.24,0.04,silver)
                for k=0,6 do
                    local a=k*math.pi*2/7
                    local blade=detail("FanBlade",tower+math.sin(a)*0.314,y+math.cos(a)*0.314,z0+2.08,0.154,0.323,0.03,ivory)
                    blade.Orientation=Vector3.new(0,0,22-k*360/7)
                    blade:SetAttribute("Axis",offset+Vector3.new(tower,y,z0+2.08))
                end
            end
            statusLight(tower+0.61,7.4,z0+2.04,0.14,0.14,0.06)
            for n=0,1 do detail("USB",tower-0.58+n*0.43,7.4,z0+2.031,0.29,0.11,0.04,rgb(45,111,182)) end
            if not main then
                for n=1,11 do component("AirVent",2.257,3.81+n*0.236,-1.89,0.012,0.075,0.117,steel) end
            end
        end
        local builders={}
        local function accent(id,stock)
            if not id then return stock end
            return if id:sub(-1)=="2" then copper else blue
        end
        function builders.cpu(id)
            local tint=accent(id,if main then silver else trim)
            component("CpuSubstrate",0.313,6,-0.13,0.069,1.089,1.089,pcb)
            for k=0,4 do component("ThermalFin",0.462+k*0.154,6,-0.13,0.043,1.064,1.071,if k==4 then trim else silver) end
            component("CPU",0.325,6,-0.13,0.11,1,1,silver)
            component("Cooler",0.79,6,-0.13,0.8,1,1,tint).Shape=Enum.PartType.Cylinder
            component("FanShroud",1.215,6,-0.13,0.04,0.92,0.92,graphite).Shape=Enum.PartType.Cylinder
            component("Hub",1.276,6,-0.13,0.065,0.25,0.25,tint).Shape=Enum.PartType.Cylinder
            for n=0,6 do
                local t=2*math.pi*n/7
                local blade=component("CoolerBlade",1.266,6+0.3*math.cos(t),-0.13+0.3*math.sin(t),0.04,0.241,0.096,ivory)
                blade.Orientation=Vector3.new(20+n*360/7,0,0)
                blade:SetAttribute("Axis",offset+Vector3.new(tower-1.11+1.266,6,z0-0.13))
            end
            for j=1,3 do component("CPUHeatPipe",0.45,5.59+0.21*j,-0.91,0.32,0.087,0.45,copper) end
        end
        function builders.ram(id)
            for n=0,1 do
                -- Межосевое расстояние 0,48 минус толщина 0,18 = 0,30 stud.
                local z=0.67+n*0.48
                component("RAM",0.572,6.37,z,0.6,1.47,0.18,if id then accent(id,pcb) else pcb)
                component("DIMMContacts",0.54,6.37,z+0.096,0.032,1.255,0.018,copper)
                component("DIMMStrip",0.852,6.37,z+0.092,0.071,1.29,0.021,if id then silver else ivory)
                for k=1,4 do component("MemoryChip",0.89,5.675+k*0.265,z,0.032,0.17,0.14,rubber) end
                for _,y in {5.56,7.18} do component("Latch",0.476,y,z,0.181,0.11,0.18,silver) end
            end
        end
        function builders.gpu(id)
            local count=if not id then i elseif id=="gpu2" then 3 else 2
            local length=if count==1 then 1.94 else 2.77
            component("GPU",1.06,4.93,-0.14,1.28,0.65,length,accent(id,graphite))
            component("GPUTrim",1.731,5.23,-0.14,0.043,0.081,length-0.071,if id then silver else ivory)
            component("GPUBoard",1.045,5.264,-0.14,1.198,0.016,length,pcb)
            component("HeatPipe",1.06,4.525,-0.14,0.46,0.08,length-0.14,copper)
            local backplate=component("GPUBackplate",1.06,5.305,-0.14,1.28,0.054,length,trim)
            printFace(backplate,Enum.NormalId.Top,if id then farm.byId[id].name else farm.specs[i].gpu,ivory)
            for n=1,count do
                local z=-0.14+(n-(count+1)/2)*0.82
                component("GPU_Fan",1.732,4.93,z,0.057,0.55,0.55,rubber).Shape=Enum.PartType.Cylinder
                component("Hub",1.79,4.93,z,0.05,0.15,0.15,silver).Shape=Enum.PartType.Cylinder
                for k=0,5 do
                    local angle=math.pi*k/3
                    local blade=component("GPUBlade",1.79,4.93+0.18*math.cos(angle),z+0.18*math.sin(angle),0.041,0.146,0.066,ivory)
                    blade.Orientation=Vector3.new(60*k+17,0,0)
                    blade:SetAttribute("Axis",offset+Vector3.new(tower-1.11+1.79,4.93,z0+z))
                end
            end
        end
        function builders.psu(id)
            component("PSU",0.89,3.87,-0.72,1.54,1.02,2.03,trim)
            local shroud=component("PSUShroud",1.06,4.411,-0.13,1.862,0.041,3.514,graphite)
            WorkshopTech.grid(shroud,Enum.NormalId.Top,12,22,silver)
            component("PSUBand",1.69,3.5,-0.17,0.037,0.045,0.825,accent(id,ivory))
            for n=1,5 do component("PSU_Vent",1.682,3.48+n*0.13,-1.16,0.032,0.05,0.94,rubber) end
            local plate=component("PSUPlate",1.69,3.85,-0.17,0.032,0.45,0.82,graphite)
            local rating=sign(plate,if id then farm.byId[id].name else farm.specs[i].psu,white)
            rating.Parent.Face=Enum.NormalId.Right
            rating.TextWrapped=true
        end
        local modules={}
        local function updateParts(pc)
            for kind,build in builders do
                local id=pc.parts[kind]
                local current=modules[kind]
                if not current or current.id~=id then
                    if current then current.model:Destroy() end
                    local piece=Instance.new("Model")
                    piece.Name="Component_"..(id or kind)
                    parent=piece
                    build(id)
                    piece.Parent=station
                    modules[kind]={model=piece,id=id}
                    parent=station
                end
            end
        end
        local accessories={desk=addDesk,monitor=addMonitor,keyboard=addKeyboard,mouse=addMouse}
        local installed={}
        parent=model
        stations[i]=function(data)
            local pc=data.pcs[i]
            parent=station
            local premium=main and data.gear.lounge==true
            if (main or data.gear.chair) and installed.chair~=premium then
                addChair(premium)
                installed.chair=premium
            end
            for item,build in accessories do
                if not installed[item] and (main or data.gear[item]) then
                    build()
                    installed[item]=true
                end
            end
            if not installed.cable and (installed.keyboard or installed.mouse) then
                port("comb","CableComb",x+2.42,3.267,-9.772,0.31,0.128,0.129,steel,metal)
                installed.cable=true
            end
            if pc then
                if not installed.pc then addCase(); installed.pc=true end
                updateParts(pc)
            end
            parent=model
            local ready=farm.ready(data,i)
            if ready and screen and not targets[i] then terminal(screen,i) end
            local fault=pc and (pc.dirty or pc.trip or pc.fault~="")
            local color=if fault then red elseif pc and pc.on then green else blue
            for _,led in leds do led.Color=color end
            if display then
                local minutes=path.minutes(data.seconds,data.clockShift)
                display.TextColor3=rgb(171,201,218)
                display.Text=string.format("%02d:%02d",math.floor(minutes/60),minutes%60)
            end
        end
    end
    local speakerModel,emitter
    local function installSpeaker()
        speakerModel=Instance.new("Model")
        speakerModel.Name="PulseS1"
        speakerModel.Parent=model
        parent=speakerModel
        local x=-2.24
        local box=part(x,3.96,-10.41,0.86,1.53,0.85,rgb(88,65,48),Enum.Material.Wood)
        local baffle=decorative(part(x,3.96,-9.969,0.803,1.479,0.035,dark,Enum.Material.Fabric))
        baffle.Name="AcousticBaffle"
        WorkshopTech.grid(baffle,Enum.NormalId.Back,8,14,steel)
        box.Name="Speaker"
        decorative(part(x,3.238,-10.41,0.92,0.126,0.91,steel,metal)).Name="PulseBase"
        local dial=decorative(part(x,4.806,-10.39,0.162,0.376,0.376,steel,metal))
        dial.Name,dial.Shape,dial.Orientation="PulseDial",Enum.PartType.Cylinder,Vector3.new(0,0,90)
        decorative(part(x,4.897,-10.288,0.036,0.02,0.149,dark))
        local jack=decorative(part(x,3.58,-10.926,0.24,0.15,0.182,steel,metal))
        jack.Name="PulseJack"
        jack:SetAttribute("WirePort","pulse")
        for _,y in {3.73,4.36} do
            local d=if y<4 then 0.71 else 0.38
            for n,c in {steel,rgb(12,21,30),rgb(73,98,118)} do
                local size=d*({1,0.85,0.39})[n]
                local driver=part(x,y,-10+n*0.043,0.055,size,size,c)
                driver.Orientation=Vector3.new(0,90,0)
                driver.Shape=Enum.PartType.Cylinder
                decorative(driver)
                if n==3 and y<4 then emitter=driver; driver.Name="Woofer" end
            end
        end
        decorative(part(x+0.32,4.6,-9.927,0.06,0.053,0.05,green,neon))
        parent=model
    end
    model.Parent=workspace
    return {transportStep=transportStep,swimming=swimming,rescue=rescue,atTerminal=atTerminal,ride=ride,unseat=unseat,arrive=arrive,within=within,spawn=spawn,model=model,apartment=apartment,near=near,nearBox=nearBox,home=home,outside=outside,
        speaker=function() return emitter end,update=function(data)
        apartment.update(data,path.minutes(data.seconds,data.clockShift))
        updateEquipment(data)
        local ru=isRussian(data)
        District.localize(public,ru)
        local _,at,waitTime=path.tram(data.seconds)
        for i,stop in stops do
            local remaining=path.eta(data.seconds,i)
            stop.label.Text="T1   "..path.stations[i].."   ·   "..(if at==i and waitTime>0 then
                (if ru then "Отправление  " else "Departs  ")..math.ceil(waitTime) else
                (if ru then "Прибытие  " else "Arrives  ")..remaining)..(if ru then " с" else " s")
            stop.board.ActionText=if ru then "Сесть в трамвай" else "Board tram"
        end
        updateDeliveries(data)
        if data.speaker and not speakerModel then installSpeaker() end
        if not data.speaker and speakerModel then
            speakerModel:Destroy()
            speakerModel,emitter=nil,nil
        end
        local second=data.pcs[2] or data.gear.desk or data.gear.chair
        if models[2] and not second then
            models[2]:Destroy()
            models[2],stations[2],targets[2]=nil,nil,nil
        end
        for i=1,(if second then 2 else 1) do
            if not stations[i] then install(i) end
            stations[i](data)
        end
    end}
end
return Room
