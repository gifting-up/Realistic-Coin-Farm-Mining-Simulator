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

function Room.new(slot,interact)
    local model=Instance.new("Model")
    model.Name="Workshop_"..slot
    local offset=Vector3.new((slot-1)*180,0,0)
    local parent=model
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
        prompt.RequiresLineOfSight=true
        prompt.MaxActivationDistance=8
        prompt.ClickablePrompt=true
        prompt.Parent=b
        prompt.Triggered:Connect(function(visitor) interact(visitor,id) end)
    end
    local function outside(player)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return false end
        local pos=root.Position-offset
        return pos.Y<0.25 or pos.Y>13.6 or math.abs(pos.X)>15.8 or math.abs(pos.Z)>12.6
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
    part(0,-6,0,164,2,170,rgb(87,132,110)).Name="Ground"
    for x=-14,14,4 do
        for z=-10,10,4 do part(x,0,z,3.96,0.06,3.96,rgb(142,159,172)) end
    end
    part(0,7,13,32,14,1,steel)
    for i,c in spectrum do
        part((i-2)*9,6.55,12.4,8.85,12.9,0.14,dark,metal)
        part((i-2)*9,6.55,12.26,0.18,11,0.12,c,neon).Orientation=Vector3.new(0,0,-28)
        part((i-2)*9+0.65,6.55,12.26,0.08,11,0.12,c,neon).Orientation=Vector3.new(0,0,-28)
    end
    part(0,14,0,33,1,27,white)
    part(-16,7,0,1,14,26,white)
    part(-15.45,2,0,0.15,4,26,steel)
    for i,c in spectrum do
        part(-15.4,4,(i-2)*8.5,0.16,0.12,8.45,c,neon)
        part(15.43,11.8,(i-2)*8.5,0.2,0.12,8.45,c,neon)
        -- Рельсы под потолком и разметка мастерской
        part(0,13,(i-2)*8,31,0.35,0.32,steel,metal)
        part(0,12.8,(i-2)*8,24,0.06,0.12,c,neon)
        part((i-2)*6,0.045,-5.7,5.9,0.02,0.09,c)
    end
    for _,x in {-8,8} do
        part(x,13.4,0,1,0.2,19,steel)
        part(x,13.25,0,0.6,0.12,18,white,neon)
    end

    -- Единственные подъёмные ворота справа. Пол перед ними свободен.
    part(16,7,0,1,14,26,white)
    local door=part(15.42,5,4,0.2,10,13,steel,metal)
    door.Name="GarageDoor"
    for j=0,8 do
        part(15.24,0.65+j*1.08,4,0.2,1.01,12.4,rgb(101,123,144),metal)
    end
    for _,z in {-2.6,10.6} do
        part(15,5, z,0.7,10.2,0.6,dark)
        part(14.62,5,z,0.08,9,0.14,blue,neon)
    end
    for z=0,8,4 do
        part(15,7.15,z,0.19,0.85,3.4,dark)
        part(14.87,7.15,z,0.09,0.64,3.1,rgb(151,212,246),neon)
    end
    part(15,10.38,4,0.9,0.7,14,dark)
    part(13,0.05,4,0.86,0.04,13,dark)
    for z=-2,10 do
        part(13,0.08,z,0.95,0.03,0.42,red).Orientation=Vector3.new(0,27,0)
    end

    -- Один пустой стеллаж.
    local shelf=Instance.new("Model")
    shelf.Name="Shelf"
    shelf.Parent=model
    parent=shelf
    for _,x in {-15,-12.7} do
        for _,z in {1,9} do part(x,4,z,0.2,8,0.25,dark,metal) end
    end
    for y=1,7,2 do part(-13.85,y,5,2.6,0.18,8.35,wood,Enum.Material.Wood) end
    parent=model

    -- Вид из окна. Разные фасады и узкие вертикальные рамы.
    part(0,1.9,-12.5,32,3.8,1,steel)
    part(0,12.4,-12.5,32,3.2,1,steel)
    part(0,7.3,-12.5,32,7,0.24,blue).Transparency=0.88
    part(0,3.9,-12,32,0.22,1,white)
    for x=-15,15,5 do part(x,7.3,-12.2,0.25,7,0.42,dark) end
    strip(0,11,-11.92,30)
    -- Панорама Цюриза. Набережная, мост, старый город и парные башни.
    local district=Instance.new("Model")
    district.Name="Tsyuriz"
    district.Parent=model
    parent=district
    part(0,-2.6,-27,146,1,29,rgb(48,148,174)).Name="River"
    part(0,-2.7,-43,146,3.8,9,rgb(169,164,144),Enum.Material.Concrete)
    part(0,-2,-14,146,3.4,1.5,steel)
    for j=-4,4 do
        part(j*13,1,-69,46,16+(j*13)%14,29,rgb(104,145,151)).Shape=Enum.PartType.Ball
    end
    local facades={rgb(225,202,165),rgb(207,163,138),rgb(219,217,201),rgb(190,201,194)}
    for j=-8,8 do
        local x=j*6.8
        local h=6+(j*7)%5
        local z=-45-(j%3)*1.5
        part(x,h/2-1,z,6.6,h,6,facades[1+j%4])
        for _,k in {-1,1} do
            part(x+k*1.72,h-0.18,z,4,0.42,6.4,rgb(151,77+j%3*12,61)).Orientation=Vector3.new(0,0,-k*27)
        end
        for y=1,h-2,2.4 do
            part(x,y,z+3.06,5.1,1.04,0.15,rgb(80,113,132))
        end
        for _,k in {-1,1} do
            part(x+k*0.98,h/2-1,z+3.17,0.68,h,0.09,facades[1+j%4])
        end
    end
    for _,x in {-10,-5.7} do
        part(x,7,-46,3.4,18,3.4,rgb(201,193,166)).Name="OldTower"
        for _,dx in {-0.68,0.68} do part(x+dx,13.2,-44.25,0.6,2.2,0.12,dark) end
        part(x,15.2,-46,3.85,0.5,3.85,steel)
        part(x,16.3,-46,3.55,3.8,3.55,rgb(64,123,122)).Shape=Enum.PartType.Ball
        part(x,18.55,-46,0.14,1.7,0.14,steel)
    end
    part(8,0,-26.5,4.7,0.65,26,steel).Name="Bridge"
    for _,x in {5.76,10.24} do
        part(x,1.37,-26.5,0.12,0.12,26,dark)
        for z=-38,-14,4 do part(x,0.82,z,0.18,1.18,0.18,steel) end
    end
    for z=-35,-17,6 do part(8,-1.2,z,4.5,2.6,1.1,steel) end
    for x=-33,33,6 do
        if x>5 and x<11 then continue end
        part(x,1,-40,0.39,3.7,0.39,wood)
        part(x,3,-40,3.4,4.5,3.3,rgb(67,132,103)).Shape=Enum.PartType.Ball
    end
    -- Городские часы и шпиль на противоположном берегу.
    part(14,8,-49,4.7,19,4.4,rgb(218,210,182)).Name="ClockTower"
    for j=0,5 do
        part(14,17.74+j*0.88,-49,5-j*0.81,1.05,5-j*0.81,rgb(51,110,110))
    end
    for j,col in {dark,rgb(255,230,156)} do
        local r=if j==1 then 3.8 else 3.41
        local dial=part(14,14.4,-46.8+j*0.11,0.13,r,r,col)
        dial.Shape=Enum.PartType.Cylinder
        dial.Orientation=Vector3.new(0,90,0)
    end
    part(14,15.08,-46.45,0.14,1.42,0.09,dark)
    part(14.55,14.6,-46.45,1.15,0.17,0.09,dark).Orientation=Vector3.new(0,0,20)
    -- Сине-белый трамвай с пантографом на мосту.
    for _,x in {7.28,8.72} do part(x,0.35,-26.5,0.11,0.07,26,steel,metal) end
    part(8,1.18,-28,3.05,1.28,10.7,rgb(37,103,166)).Name="Tram"
    part(8,2.52,-28,2.92,1.51,10.5,white)
    part(8,2.47,-22.67,2.57,1.02,0.18,dark)
    for k=1,5 do part(6.51,2.49,-33.5+k*1.94,0.13,0.95,1.54,dark) end
    for _,dir in {-1,1} do
        part(8+dir*1.02,1.26,-22.58,0.43,0.33,0.18,white,neon)
        part(8,3.99,-28+dir,0.11,0.12,2.46,steel,metal).Orientation=Vector3.new(dir*33,0,0)
    end
    part(8,4.68,-27,0.07,0.07,28,dark)
    for _,x in {5.8,10.2} do
        for _,z in {-19,-35} do
            part(x,2.55,z,0.17,4.95,0.17,dark)
            part(x,5,z,0.43,0.57,0.43,rgb(255,224,165),neon)
        end
    end
    part(-14,-1.78,-29,6,0.9,2.47,white).Name="Launch"
    part(-14,-1.12,-29,3.2,0.87,2.13,dark)
    part(-14,-0.62,-29,3.5,0.16,2.31,white)
    for n=1,16 do
        local x=(n*17)%47-24
        if x<5 or x>11 then
            part(x,-2.085,-17-(n*7)%20,1.8+n%4,0.04,0.13,rgb(127,196,202))
        end
    end
    for _,x in {-22,-18,-3,1,18,23} do
        part(x,-0.05,-38.5,0.18,2,0.18,steel)
        part(x,1.05,-38.5,0.33,0.59,0.33,white,neon)
    end
    parent=model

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
        local x=if i==1 then -5 else 4
        local tower=x-2.85
        local main=i==1
        local graphite=rgb(39,44,52)
        local rubber=rgb(19,23,29)
        local silver=rgb(148,159,168)
        local trim=if main then white else graphite
        local leds={}
        -- Декоративные детали не участвуют в столкновениях и поиске пути.
        local function detail(name,px,y,z,w,h,d,c,mat)
            local p=part(px,y,z,w,h,d,c,mat)
            p.Name=name
            p.CanCollide=false
            p.CanQuery=false
            p.CanTouch=false
            p.CastShadow=false
            return p
        end
        local function statusLight(px,y,z,w,h,d)
            local led=detail("StatusLED",px,y,z,w,h,d,blue,neon)
            table.insert(leds,led)
        end
        part(x,3,-9.6,8.5,0.35,4.35,if main then wood else rgb(91,91,93),Enum.Material.Wood)
        for _,dx in {-3.8,3.8} do
            part(x+dx,1.5,-9.6,0.28,3,4,graphite,metal)
            part(x+dx,0.13,-9.6,0.48,0.17,4.1,rubber)
        end
        if main then strip(x,2.73,-7.55,8.45) end
        part(x,0.06,-8.05,8.45,0.06,5.8,dark)
        -- Кресло развёрнуто к монитору. У второго рабочего места выше спинка.
        local seatX=x+0.9
        local cushion=if main then steel else graphite
        part(seatX,1.76,-5.67,2.12,0.36,1.94,cushion,nil,"Seat").Name="DeskChair"
        detail("SeatPost",seatX,1,-5.67,0.35,1.45,0.35,silver,metal)
        for k=0,4 do
            local angle=k*math.pi*2/5
            local dx,dz=math.sin(angle),math.cos(angle)
            detail("ChairFoot",seatX+dx*0.54,0.45,-5.67+dz*0.54,0.19,0.15,1.15,graphite,metal).Orientation=Vector3.new(0,k*72,0)
            detail("Caster",seatX+dx,0.27,-5.67+dz,0.22,0.34,0.34,rubber).Shape=Enum.PartType.Cylinder
        end
        detail("Backrest",seatX,3.01,-4.65,2.08,if main then 2.14 else 2.65,0.26,cushion).Orientation=Vector3.new(8,0,0)
        for _,dx in {-1.08,1.08} do
            detail("ArmPost",seatX+dx,2.21,-5.48,0.11,0.99,0.18,graphite)
            detail("Armrest",seatX+dx,2.69,-5.57,0.22,0.14,1.33,rubber)
        end
        -- Раздельная обивка, поясничная опора, шарнир и регулировка высоты.
        detail("SeatPan",seatX,1.51,-5.67,1.93,0.16,1.85,rubber)
        detail("SeatCushion",seatX,1.9,-5.79,2.08,0.29,1.79,cushion).Shape=Enum.PartType.Ball
        detail("Lumbar",seatX,2.53,-4.88,1.64,0.7,0.48,rubber).Shape=Enum.PartType.Ball
        detail("ChairSpine",seatX,2.82,-4.43,0.3,2.37,0.17,graphite,metal).Orientation=Vector3.new(8,0,0)
        detail("LiftHandle",seatX+0.78,1.34,-5.57,0.93,0.095,0.14,graphite)
        detail("LiftGrip",seatX+1.12,1.33,-5.57,0.36,0.15,0.26,rubber)
        for _,dir in {-1,1} do
            detail("SeatBolster",seatX+dir*0.91,3.15,-4.66,0.27,2.02,0.47,rubber).Shape=Enum.PartType.Ball
            detail("Stitch",seatX+dir*0.76,3.06,-4.487,0.038,1.8,0.045,if main then blue else silver).Orientation=Vector3.new(8,0,0)
            detail("ReclineHinge",seatX+dir*0.97,1.78,-4.89,0.16,0.38,0.38,silver,metal).Shape=Enum.PartType.Cylinder
            detail("ElbowPad",seatX+dir*1.08,2.75,-5.57,0.28,0.14,1.34,graphite).Shape=Enum.PartType.Ball
        end
        for n=1,5 do
            detail("BackMesh",seatX,2.45+n*0.23,-4.57+n*0.032,1.37,0.039,0.04,graphite)
        end
        if not main then detail("Headrest",seatX,4.55,-4.47,1.46,0.53,0.41,rubber) end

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
        local screen=part(mx,cy,-10.425,width,height,0.08,rgb(9,22,44))
        screen.Name="Monitor"
        local display=sign(screen,"FarmOS",blue)
        display.Size=UDim2.fromScale(0.82,0.48)
        display.Position=UDim2.fromScale(0.09,0.2)
        for n,c in spectrum do
            local segment=Instance.new("Frame")
            segment.BackgroundColor3=if main then c else steel
            segment.BorderSizePixel=0
            segment.Size=UDim2.fromScale(0.23,0.025)
            segment.Position=UDim2.fromScale(0.14+(n-1)*0.245,0.78)
            segment.Parent=display.Parent
        end
        terminal(screen,i)
        lamp(screen,blue,4,0.32)

        -- Кабели уходят за стойку через втулку, а не пересекают клавиши.
        local function wire(px,pz,tx,tz)
            local dx,dz=tx-px,tz-pz
            local cable=detail("Cable",(px+tx)/2,3.221,(pz+tz)/2,0.037,0.037,math.sqrt(dx*dx+dz*dz),rubber)
            cable.Orientation=Vector3.new(0,math.deg(math.atan2(dx,dz)),0)
        end
        local kx=x+0.49
        local mouse=x+3.23
        detail("DeskMat",x+1.23,3.19,-8.68,5.68,0.026,2.22,if main then dark else rubber)
        detail("Grommet",x+2.42,3.20,-10.96,0.26,0.05,0.27,rubber)
        wire(kx,-8.97,x+2.42,-9.76)
        wire(mouse,-9.06,x+2.42,-9.76)
        wire(x+2.42,-9.76,x+2.42,-10.96)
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
        detail("MouseBase",mouse,3.253,-8.49,0.69,0.14,1.17,rubber).Shape=Enum.PartType.Ball
        detail("MousePalm",mouse,3.355,-8.28,0.68,0.365,0.77,graphite).Shape=Enum.PartType.Ball
        detail("MouseCableBoot",mouse,3.26,-9.048,0.103,0.099,0.212,rubber)
        detail("DPI",mouse,3.502,-8.51,0.081,0.046,0.13,if main then blue else silver)
        for k=0,1 do
            detail("ThumbKey",mouse-0.321,3.372,-8.543+k*0.21,0.074,0.07,0.168,silver)
        end
        local mouseBody=detail("Mouse",mouse,3.318,-8.49,0.67,0.34,1.15,graphite)
        mouseBody.Shape=Enum.PartType.Ball
        for _,side in {-1,1} do
            detail("SideGrip",mouse+side*0.297,3.318,-8.45,0.11,0.143,0.63,rubber).Shape=Enum.PartType.Ball
            detail("WheelTrim",mouse+side*0.042,3.463,-8.73,0.017,0.17,0.17,silver).Shape=Enum.PartType.Cylinder
            local button=detail("MouseButton",mouse+side*0.145,3.386,-8.75,0.27,0.195,0.61,if main then silver else steel)
            button.Shape=Enum.PartType.Ball
            button.Orientation=Vector3.new(-9,0,0)
        end
        detail("ScrollWheel",mouse,3.463,-8.73,0.077,0.19,0.19,rubber).Shape=Enum.PartType.Cylinder
        detail("MouseLogo",mouse,3.531,-8.24,0.09,0.025,0.13,if main then blue else silver)

        -- Глухая панель с рельефом компонентов. Одна планка и один вентилятор у Mini.
        local case=part(tower,5.51,-9.805,2.22,4.66,4.01,trim,metal)
        case.Name="Case"
        local function component(name,y,z,h,d,color,thickness)
            local cy=5.51+(y-5.14)*1.17
            local cz=-9.805+(z+9.6)*1.115
            return detail(name,tower+1.11+thickness/2,cy,cz,thickness,h*1.16,d*1.11,color,metal)
        end
        component("SidePanel",5.14,-9.6,3.78,3.44,trim,0.06)
        component("Mainboard",5.55,-9.68,2.56,2.96,if main then dark else rubber,0.1)
        component("CPU",6.01,-10.25,1.02,1.02,silver,0.17)
        component("Cooler",6.01,-10.25,0.84,0.84,graphite,0.2).Shape=Enum.PartType.Cylinder
        component("Hub",6.01,-10.25,0.31,0.31,if main then blue else silver,0.23).Shape=Enum.PartType.Cylinder
        for n=1,i do
            component("RAM",6,-9.45+n*0.26,1.24,0.18,if main then green else steel,0.18)
        end
        component("GPU",4.91,-9.68,0.65,if main then 1.83 else 2.64,steel,0.22)
        for n=1,i do
            local z=-9.68+(n-(i+1)/2)*0.94
            component("GPU_Fan",4.91,z,0.55,0.55,rubber,0.26).Shape=Enum.PartType.Cylinder
            component("Hub",4.91,z,0.19,0.19,silver,0.28).Shape=Enum.PartType.Cylinder
        end
        component("PSU",3.8,-10.27,0.83,1.7,silver,0.17)
        for n=1,4 do component("PSU_Vent",3.45+n*0.14,-10.27,0.06,1.16,rubber,0.19) end
        component("SSD",3.8,-8.72,0.6,0.91,if main then red else steel,0.16)
        -- Дорожки платы, фазы питания, оребрение, чипы памяти и разъёмы.
        for n=1,5 do
            component("HeatsinkFin",6.18,-10.93+n*0.06,0.86,0.033,silver,0.15)
            component("VRM",6.68,-10.97+n*0.24,0.14,0.17,steel,0.16)
            component("Trace",5.37+n*0.055,-8.71,0.023,0.61,rgb(182,140,75),0.12)
        end
        for n=1,i do
            for k=1,4 do component("MemoryChip",5.34+k*0.26,-9.45+n*0.26,0.185,0.14,rubber,0.202) end
        end
        for n=0,6 do
            local t=2*math.pi*n/7
            local blade=component("CoolerBlade",6.01+0.27*math.cos(t),-10.25+0.27*math.sin(t),0.25,0.086,silver,0.221)
            blade.Orientation=Vector3.new(20+n*360/7,0,0)
        end
        component("HeatPipe",4.48,-9.6,0.07,1.92,rgb(199,133,67),0.17)
        component("DriveLabel",3.81,-8.72,0.26,0.55,silver,0.19)
        component("ATX",6.17,-8.47,0.72,0.19,graphite,0.18)
        for n=0,2 do
            component("PowerLead",5.06,-8.16-n*0.065,1.92,0.045,if main then spectrum[n+1] else graphite,0.19)
        end
        for _,y in {3.35,7} do component("Rim",y,-9.6,0.11,3.52,graphite,0.25) end
        for _,z in {-11.29,-7.91} do component("Rim",5.14,z,3.7,0.1,graphite,0.25) end

        -- Линии PCIe, резервная память, питание и крепёж на увеличенной плате.
        component("PCIe",4.35,-9.68,0.07,2.4,rubber,0.135)
        component("PCIeLock",4.35,-8.52,0.12,0.15,silver,0.164)
        component("NVMe",5.4,-10.07,0.15,1.52,rgb(32,108,97),0.175)
        for k=0,3 do
            component("Flash",5.4,-10.62+k*0.3,0.114,0.23,rubber,0.188)
            component("Capacitor",6.53-k*0.233,-9.565,0.128,0.124,silver,0.184).Shape=Enum.PartType.Cylinder
        end
        for _,y in {3.35,7} do
            for _,z in {-11.25,-7.95} do
                component("CaseScrew",y,z,0.075,0.075,silver,0.27).Shape=Enum.PartType.Cylinder
            end
        end
        for n=1,i do
            for k=0,5 do
                local angle=math.pi*k/3
                local z=-9.68+(n-(i+1)/2)*0.94
                component("GPUBlade",4.91+0.18*math.cos(angle),z+0.18*math.sin(angle),0.15,0.064,steel,0.272).Orientation=Vector3.new(60*k+17,0,0)
            end
        end
        detail("FrontExtension",tower,7.36,-7.76,2,0.67,0.12,graphite)
        for n=-3,3 do
            detail("IntakeSlot",tower+n*0.23,7.34,-7.687,0.081,0.39,0.05,rubber)
        end

        -- Передняя панель, USB, кнопка питания и забор воздуха.
        detail("Fascia",tower,5.14,-7.76,2,3.72,0.12,graphite)
        for n=1,2 do
            detail("USB",tower-0.78+n*0.34,6.65,-7.68,0.26,0.15,0.05,rubber)
            detail("USBTab",tower-0.78+n*0.34,6.62,-7.646,0.19,0.04,0.03,silver)
        end
        statusLight(tower+0.63,6.65,-7.66,0.21,0.21,0.08)
        sign(detail("Badge",tower,5.98,-7.66,1.48,0.32,0.07,graphite),if main then "MINI" else "CORE",silver)
        if main then
            strip(tower,6.93,-7.62,1.92)
            for n,r in {1.65,1.51,0.43} do
                local fan=detail("Intake",tower,4.62,-7.71+n*0.06,0.085,r,r,if n==1 then blue else rubber)
                fan.Shape=Enum.PartType.Cylinder
                fan.Orientation=Vector3.new(0,90,0)
                if n==1 then fan.Material=neon; table.insert(leds,fan) end
            end
            for n=0,6 do
                local angle=n*math.pi*2/7
                local blade=detail("FanBlade",tower+math.sin(angle)*0.47,4.62+math.cos(angle)*0.47,-7.53,0.18,0.48,0.055,steel)
                blade.Orientation=Vector3.new(0,0,19-n*360/7)
            end
        else
            for n=1,11 do detail("AirVent",tower,3.37+n*0.19,-7.684,1.67,0.087,0.06,rubber) end
            detail("FasciaTrim",tower,6.32,-7.68,1.91,0.035,0.05,silver)
        end
        parent=model
        stations[i]=function(pc)
            local color=if pc.dirty or pc.trip then red elseif pc.on then green else blue
            for _,led in leds do led.Color=color end
            display.TextColor3=color
            display.Text=string.format("FarmOS\n%s    %d °C",if pc.on then "ON" else "OFF",pc.heat)
        end
    end
    local speakerModel,emitter
    local function installSpeaker()
        speakerModel=Instance.new("Model")
        speakerModel.Name="PulseS1"
        speakerModel.Parent=model
        parent=speakerModel
        local x=-1.24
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
    return {spawn=spawn,model=model,near=near,home=home,outside=outside,
        speaker=function() return emitter end,update=function(data)
        if data.speaker and not speakerModel then installSpeaker() end
        if not data.speaker and speakerModel then
            speakerModel:Destroy()
            speakerModel,emitter=nil,nil
        end
        if models[2] and not data.pcs[2] then
            models[2]:Destroy()
            models[2],stations[2],targets[2]=nil,nil,nil
        end
        for i,pc in data.pcs do
            if not stations[i] then install(i) end
            stations[i](pc)
        end
    end}
end
return Room
