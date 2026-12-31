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
    local parent=model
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
    local function lamp(b,c,r,power)
        local light=Instance.new("PointLight")
        light.Color=c
        light.Range=r
        light.Brightness=power
        light.Parent=b
    end
    local function strip(x,y,z,length)
        for i,c in spectrum do
            part(x+(i-2)*length/3,y,z,length/3-0.04,0.12,0.1,c,neon)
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
        prompt.RequiresLineOfSight=false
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
    for i,name in path.stations do
        local x,z,side=path.landing(i)
        local y=path.lift+1.95*path.scale
        local deck=part(x+side*0.9,y/2-0.03,z,7.7,y,11.8*path.scale,steel,Enum.Material.Concrete)
        deck.Name="Promenade"
        for _,k in {-1,1} do
            for n=1,3 do
                local h=y*(1-n/4)
                part(x+side*0.85,h/2,z+k*(path.scale*5.9+n-0.5),7.4,h,1,steel,Enum.Material.Concrete).Name="StationStair"
            end
        end
        -- Физические опоры и скамья совпадают с локальными элементами Transit.
        local k=path.scale
        local function support(dx,dy,dz,w,h,d)
            local p=part(x+side*dx*k,path.lift+dy*k,z+dz*k,w*k,h*k,d*k,steel)
            p.Transparency=1
            p.Name="PlatformSolid"
            return p
        end
        for _,signZ in {-1,1} do support(1.13,5.16,signZ*5.45,0.19,6.44,0.22) end
        support(0.61,2.88,0,1.4,0.2,5.4)
        support(1.28,3.54,0,0.16,1.36,5.4)
        local awning=support(0.05,8.48,0,3.65,0.24,12.8)
        lamp(awning,rgb(238,232,215),14,0.42)
        local marker=part(x-side*2.31,y+1.52,z+3.75,0.42,3.04,0.42,blue,metal)
        local back=part(x+side*3.86,y+1.52,z-4.3,0.46,3.04,0.46,green,metal)
        local board=boardingPrompt(marker,"board")
        board.ObjectText="T1  ·  "..name
        local exit=boardingPrompt(back,"return")
        local info=part(x+side*0.74,y+7.82,z-6.55,6.1,1.56,0.2,dark,metal)
        info.Name="Timetable"
        part(x+side*0.74,y+9.58,z-6.55,0.09,2.01,0.1,steel,metal)
        local label=sign(info,"T1",green)
        stops[i]={landing=offset+Vector3.new(x-side*1.25,y+3.4,z+6.75),board=board,exit=exit,
            x=x,z=z,side=side,label=label}
    end
    parent=model
    local function zone(player)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return nil end
        local p=root.Position-offset
        for i,stop in stops do
            if math.abs(p.X-stop.x)<7 and math.abs(p.Z-stop.z)<14 then return i end
        end
        return nil
    end
    local function atTerminal(player,id)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        return root and public[id] and (root.Position-public[id].Position).Magnitude<=8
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
        local s=path.tram(time)
        local x,z,fx,fz=path.chord(s)
        local base=offset+Vector3.new(path.originX,path.lift+2.23*path.scale,path.originZ)
        local cab=CFrame.lookAt(base+Vector3.new(x,0,z)*path.scale,base+Vector3.new(fx,0,fz)*path.scale)
        root.CFrame=cab*CFrame.new(path.passenger())
    end
    local function unseat(player)
        local char=player.Character
        local human=char and char:FindFirstChildOfClass("Humanoid")
        if human then human.Sit=false end
    end
    local function within(player,i,id)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root or not stops[i] then return false end
        return (root.Position-stops[i][id].Parent.Position).Magnitude<=5.7
    end
    local function outside(player)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return false end
        local pos=root.Position-offset
        -- Восстановление только при падении под карту, в реку или за границу своего района.
        return pos.Y<0.15 or pos.Y>120 or math.abs(pos.X)>191 or pos.Z< -379 or pos.Z>103
    end
    local function near(player,id)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local target=targets[id]
        return root and target and not outside(player) and root.Position.Z>target.Position.Z
            and (root.Position-target.Position).Magnitude<=9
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
    part(0,-3,0,33,6,27,steel).Name="Foundation"
    for x=-14,14,4 do
        for z=-10,10,4 do part(x,0,z,3.96,0.06,3.96,rgb(142,159,172)) end
    end
    local apartment=Home.new(model,offset,interact,locale)
    part(0,14,0,33,1,27,white)
    for _,x in {-7,7} do
        local lampBar=decorative(part(x,11.86,-3,3.6,0.12,0.68,rgb(218,227,235)))
        lampBar.Name="WorkshopLight"
        lamp(lampBar,rgb(229,240,255),13.5,0.48)
    end
    part(-16,7,0,1,14,26,white)
    part(-15.45,2,0,0.15,4,26,steel)
    for i,c in spectrum do
        part(-15.4,4,(i-2)*8.5,0.16,0.12,8.45,c,neon)
        part(15.43,12.51,(i-2)*8.5,0.2,0.12,8.45,c,neon)
        -- Рельсы под потолком и разметка мастерской
        part(0,13,(i-2)*8,31,0.35,0.32,steel,metal)
        part(0,12.8,(i-2)*8,24,0.06,0.12,c,neon)
        part((i-2)*6,0.045,-5.7,5.9,0.02,0.09,c)
    end
    for _,x in {-8,8} do
        part(x,13.4,0,1,0.2,19,steel)
        part(x,13.25,0,0.6,0.12,18,white,neon)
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
    for _,x in {-15,-12.7} do
        for _,z in {1,9} do part(x,4,z,0.2,8,0.25,dark,metal) end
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
        return delta.X>0.95 and delta.Magnitude<=7.5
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
        local tape=wraps[product.kind] or blue
        decorative(part(-13.65,y+height/2+0.013,z,1.92,0.026,0.21,tape))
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
        prompt.RequiresLineOfSight=false
        prompt.MaxActivationDistance=7
        prompt.ClickablePrompt=true
        prompt.UIOffset=Vector2.new(0,-72)
        prompt.Parent=carton
        local function open(visitor)
            if prompt.Enabled and deliveries[sku] and deliveries[sku].carton==carton and nearBox(visitor,sku) then
                unpackItem(visitor,sku)
            end
        end
        prompt.Triggered:Connect(open)
        parcel.Parent=shelf
        parent=model
        return {model=parcel,carton=carton,prompt=prompt,label=label}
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

    -- Вид из окна. Разные фасады и узкие вертикальные рамы.
    part(0,1.9,-12.5,32,3.8,1,steel)
    part(0,12.4,-12.5,32,3.2,1,steel)
    part(0,7.3,-12.5,32,7,0.24,blue).Transparency=0.88
    part(0,3.9,-12,32,0.22,1,white)
    for x=-15,15,5 do part(x,7.3,-12.2,0.25,7,0.42,dark) end
    strip(0,11,-11.92,30)
    -- Настенная разметка вместо отдельной стойки магазина.
    for i,c in spectrum do
        part(12+(i-2)*1.25,2,-11.8,0.78,3,0.12,c,neon).Orientation=Vector3.new(0,0,-20)
    end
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
        local graphite=rgb(39,44,52)
        local rubber=rgb(19,23,29)
        local silver=rgb(148,159,168)
        local trim=if main then white else graphite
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
        -- Кабели уходят за стойку через втулку, а не пересекают клавиши.
        local function wire(px,pz,tx,tz)
            local dx,dz=tx-px,tz-pz
            local cable=detail("Cable",(px+tx)/2,3.221,(pz+tz)/2,0.037,0.037,math.sqrt(dx*dx+dz*dz),rubber)
            cable.Orientation=Vector3.new(0,math.deg(math.atan2(dx,dz)),0)
        end
        local function addDesk()
            part(x,3,-9.6,8.5,0.35,4.35,if main then wood else rgb(91,91,93),Enum.Material.Wood).Name="Desk"
            for _,dx in {-3.8,3.8} do
                part(x+dx,1.5,-9.6,0.28,3,4,graphite,metal)
                part(x+dx,0.13,-9.6,0.48,0.17,4.1,rubber)
            end
            if main then strip(x,2.73,-7.55,8.45) end
            part(x,0.06,-8.05,8.45,0.06,5.8,dark)
            detail("DeskMat",x+1.23,3.19,-8.68,5.68,0.026,2.22,if main then dark else rubber)
            detail("Grommet",x+2.42,3.20,-10.96,0.26,0.05,0.27,rubber)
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
            local seat=part(seatX,1.78,-5.67,2.1,0.36,1.94,cushion,fabric,"Seat")
            seat.Name="DeskChair"
            chairModel.PrimaryPart=seat
            detail("SeatPan",seatX,1.52,-5.67,2.05,0.16,1.91,rubber)
            detail("SeatPost",seatX,0.99,-5.67,0.34,0.90,0.34,silver,metal)
            for k=0,4 do
                local angle=k*math.pi*2/5
                local dx,dz=math.sin(angle),math.cos(angle)
                detail("ChairFoot",seatX+dx*0.54,0.46,-5.67+dz*0.54,0.19,0.16,1.15,graphite,metal).Orientation=Vector3.new(0,k*72,0)
                detail("Caster",seatX+dx,0.24,-5.67+dz,0.22,0.3,0.3,rubber).Shape=Enum.PartType.Cylinder
            end
            local high=premium or not main
            local h=if high then 2.67 else 2.21
            detail("Backrest",seatX,1.55+h/2,-4.55,2.06,h,0.30,cushion,fabric)
            detail("Lumbar",seatX,2.53,-4.77,1.79,0.8,0.14,cushion,fabric)
            if high then detail("Headrest",seatX,4.52,-4.59,1.55,0.6,0.38,cushion,fabric) end
            for _,dir in {-1,1} do
                detail("Stitch",seatX+dir*0.92,1.55+h/2,-4.708,0.024,h-0.15,0.016,if premium then blue else silver,fabric)
                detail("ArmPost",seatX+dir*1.12,2.04,-5.53,0.14,1.12,0.24,graphite,metal)
                detail("Armrest",seatX+dir*1.12,2.68,-5.58,0.29,0.16,1.33,rubber,fabric)
            end
            detail("LiftHandle",seatX+0.56,1.34,-5.57,0.9,0.095,0.14,graphite)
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
            part(mx,cy,-10.6,width+2*bezel,height+2*bezel,0.28,rubber)
            detail("MonitorChin",mx,4.15,-10.42,width+2*bezel,0.22,0.12,graphite)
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
            wire(kx,-8.97,x+2.42,-9.76)
            local boardWidth=if main then 3.19 else 3.92
            detail("Keyboard",kx,3.263,-8.47,boardWidth,0.12,1.24,graphite)
            local first=kx-boardWidth/2+0.18
            local function key(px,z,span,color)
                detail("Keycap",px+(span-1)*0.105,3.375,z,0.21*span-0.033,0.105,0.177,color)
            end
            for row=1,4 do
                local shift=({0,0.25,0.5,1.25})[row]
                local count=({12,12,11,10})[row]
                local z=-9.105+row*0.215
                local cap=if main then rgb(96,116,132) else rgb(62,68,76)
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
            wire(mouse,-9.06,x+2.42,-9.76)
            local casing=Instance.new("Model")
            casing.Name="MouseAssembly"
            casing.Parent=station
            parent=casing
            casing.PrimaryPart=detail("MouseBase",mouse,3.251,-8.49,0.69,0.098,1.17,rubber)
            detail("MousePalm",mouse,3.465,-8.26,0.64,0.134,0.64,graphite)
            detail("MouseCableBoot",mouse,3.26,-9.048,0.103,0.099,0.212,rubber)
            detail("DPI",mouse,3.55,-8.51,0.081,0.046,0.13,if main then blue else silver)
            for k=0,1 do
                detail("ThumbKey",mouse-0.321,3.372,-8.543+k*0.21,0.074,0.07,0.168,silver)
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
                component("Rim",1.14,5.51+2.25*k,0,2.1,0.16,4.01,trim)
                component("EndPlate",1.14,5.51,k*1.95,2.1,4.34,0.11,if k==1 then graphite else trim)
                component("Seal",2.22,5.51,k*1.9,0.06,4.34,0.19,rubber)
                component("GlassEdge",2.224,5.51+k*2.18,0,0.04,0.044,3.8,blue)
                for _,j in {-1,1} do
                    component("CaseScrew",2.26,5.51+j*2.06,1.9*k,0.02,0.1,0.1,silver).Shape=Enum.PartType.Cylinder
                end
            end
            local glass=component("CaseGlass",2.16,5.51,0,0.05,4.32,3.77,rgb(53,99,123),Enum.Material.Glass)
            glass.Transparency=0.72
            glass.Reflectance=0.055
            local stripLight=component("CaseLight",1.82,7.63,0,0.14,0.05,3.54,if main then blue else white,neon)
            lamp(stripLight,rgb(203,233,255),3.5,0.42)
            component("Mainboard",0.19,6,-0.13,0.15,3.1,3.32,if main then dark else rubber)
            for n=1,7 do
                component("VRM",0.345,7.36,-1.59+n*0.22,0.14,0.15,0.14,steel)
                component("SinkFin",0.41,5.69+n*0.18,-1.44,0.27,0.082,0.42,silver)
            end
            component("PCIe",0.34,4.93,-0.14,0.14,0.14,2.76,graphite)
            component("NVMe",0.32,5.387,-0.42,0.09,0.13,1.48,green)
            for j=0,3 do component("Flash",0.38,5.387,-0.93+0.31*j,0.026,0.107,0.23,rubber) end
            component("SSD",0.62,3.84,0.91,0.84,0.58,0.86,if main then red else steel)
            component("DriveLabel",1.055,3.84,0.91,0.025,0.26,0.59,silver)
            for n=0,2 do
                component("PowerLead",0.36,5.91,1.56+0.071*n,0.1,2.34,0.045,if main then spectrum[n+1] else graphite)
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
                    local blade=detail("FanBlade",tower+math.sin(a)*0.314,y+math.cos(a)*0.314,z0+2.08,0.12,0.302,0.02,steel)
                    blade.Orientation=Vector3.new(0,0,22-k*360/7)
                    blade:SetAttribute("Axis",offset+Vector3.new(tower,y,z0+2.08))
                end
            end
            statusLight(tower+0.61,7.4,z0+2.04,0.14,0.14,0.06)
            for n=0,1 do detail("USB",tower-0.58+n*0.43,7.4,z0+2.031,0.29,0.11,0.04,steel) end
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
            local tint=accent(id,if main then blue else silver)
            component("CPU",0.325,6,-0.13,0.11,1,1,silver)
            component("Cooler",0.79,6,-0.13,0.8,1,1,tint).Shape=Enum.PartType.Cylinder
            component("FanShroud",1.215,6,-0.13,0.04,0.92,0.92,graphite).Shape=Enum.PartType.Cylinder
            component("Hub",1.276,6,-0.13,0.065,0.25,0.25,tint).Shape=Enum.PartType.Cylinder
            for n=0,6 do
                local t=2*math.pi*n/7
                local blade=component("CoolerBlade",1.266,6+0.3*math.cos(t),-0.13+0.3*math.sin(t),0.04,0.21,0.077,silver)
                blade.Orientation=Vector3.new(20+n*360/7,0,0)
                blade:SetAttribute("Axis",offset+Vector3.new(tower-1.11+1.266,6,z0-0.13))
            end
            for j=1,3 do component("CPUHeatPipe",0.45,5.59+0.21*j,-0.91,0.32,0.087,0.45,copper) end
        end
        function builders.ram(id)
            for n=0,1 do
                -- Межосевое расстояние 0,48 минус толщина 0,18 = 0,30 stud.
                local z=0.67+n*0.48
                component("RAM",0.572,6.37,z,0.6,1.47,0.18,accent(id,if main then green else steel))
                for k=1,4 do component("MemoryChip",0.89,5.675+k*0.265,z,0.032,0.17,0.14,rubber) end
                for _,y in {5.56,7.18} do component("Latch",0.418,y,z,0.25,0.11,0.18,silver) end
            end
        end
        function builders.gpu(id)
            local count=if not id then i elseif id=="gpu2" then 3 else 2
            local length=if count==1 then 1.94 else 2.77
            component("GPU",1.06,4.93,-0.14,1.28,0.65,length,accent(id,steel))
            component("HeatPipe",1.06,4.525,-0.14,0.46,0.08,length-0.14,copper)
            component("GPUBackplate",1.06,5.288,-0.14,1.28,0.054,length,silver)
            for n=1,count do
                local z=-0.14+(n-(count+1)/2)*0.82
                component("GPU_Fan",1.732,4.93,z,0.057,0.55,0.55,rubber).Shape=Enum.PartType.Cylinder
                component("Hub",1.79,4.93,z,0.05,0.15,0.15,silver).Shape=Enum.PartType.Cylinder
                for k=0,5 do
                    local angle=math.pi*k/3
                    local blade=component("GPUBlade",1.79,4.93+0.18*math.cos(angle),z+0.18*math.sin(angle),0.041,0.13,0.054,steel)
                    blade.Orientation=Vector3.new(60*k+17,0,0)
                    blade:SetAttribute("Axis",offset+Vector3.new(tower-1.11+1.79,4.93,z0+z))
                end
            end
        end
        function builders.psu(id)
            component("PSU",0.89,3.87,-0.72,1.54,1.02,2.03,accent(id,silver))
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
                wire(x+2.42,-9.76,x+2.42,-10.96)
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
        local box=part(x,3.96,-10.41,0.86,1.53,0.85,dark,metal)
        box.Name="Speaker"
        part(x,3.245,-10.41,0.92,0.13,0.91,steel)
        for _,y in {3.73,4.36} do
            local d=if y<4 then 0.71 else 0.38
            for n,c in {steel,rgb(12,21,30),rgb(73,98,118)} do
                local size=d*({1,0.85,0.39})[n]
                local driver=part(x,y,-10+n*0.043,0.055,size,size,c)
                driver.Orientation=Vector3.new(0,90,0)
                driver.Shape=Enum.PartType.Cylinder
                driver.CanCollide=false
                if n==3 and y<4 then emitter=driver; driver.Name="Woofer" end
            end
        end
        part(x+0.32,4.6,-9.967,0.06,0.053,0.05,green,neon)
        parent=model
    end
    model.Parent=workspace
    return {atTerminal=atTerminal,zone=zone,ride=ride,unseat=unseat,arrive=arrive,within=within,spawn=spawn,model=model,apartment=apartment,near=near,nearBox=nearBox,home=home,outside=outside,
        speaker=function() return emitter end,update=function(data)
        apartment.update(data)
        local ru=isRussian(data)
        local _,at,waitTime=path.tram(data.seconds)
        for i,stop in stops do
            local period=path.dwell+path.travel
            local remaining=math.ceil(((i-1)*period-data.seconds)%(period*#stops))
            stop.label.Text="T1   "..path.stations[i].."   ·   "..(if at==i and waitTime>0 then
                (if ru then "Отправление  " else "Departs  ")..math.ceil(waitTime) else
                (if ru then "Прибытие  " else "Arrives  ")..remaining)..(if ru then " с" else " s")
            stop.board.Enabled=at==i and path.open(data.seconds)
            stop.board.ActionText=if ru then "Сесть в трамвай" else "Board tram"
            stop.exit.ActionText=if ru then "Вернуться в гараж" else "Return to garage"
            stop.exit.ObjectText=if stop.board.Enabled then "T1  ·  "..path.stations[i] else "T1  ·  "..remaining..(if ru then " с" else " s")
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
