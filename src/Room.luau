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
    local function terminal(b,id,name)
        targets[id]=b
        local prompt=Instance.new("ProximityPrompt")
        prompt.ObjectText=name
        prompt.ActionText="FarmOS"
        prompt.RequiresLineOfSight=false
        prompt.MaxActivationDistance=8
        prompt.ClickablePrompt=true
        prompt.Parent=b
        prompt.Triggered:Connect(function(visitor) interact(visitor,id) end)
    end
    local function near(player,id)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        return root and targets[id] and (root.Position-targets[id].Position).Magnitude<=9
    end

    local spawn=part(0,0.05,3,3,0.1,3,steel,nil,"SpawnLocation")
    spawn.Transparency=1
    spawn.Duration=0
    spawn.CanCollide=false
    for _,v in spawn:GetChildren() do if v:IsA("Decal") then v:Destroy() end end
    part(0,-0.5,0,32,1,26,steel)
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
    sign(part(0,12,-11.9,7,0.92,0.1,steel),"WORKSHOP   /   0"..slot,white)
    part(0,-3,-35,96,2,50,rgb(87,156,136))
    for i=-6,6 do
        local h=6+(i*5)%13
        local z=-40+(i%3)*4
        part(i*7,h/2-2,z,6.8,h,7,rgb(98+6*(i%4),147,177))
        for y=2,h-3,3 do part(i*7,y,z+3.55,5,0.85,0.2,white) end
    end

    -- Настенная разметка вместо отдельной стойки магазина.
    for i,c in spectrum do
        part(12+(i-2)*1.25,2,-11.8,0.78,3,0.12,c,neon).Orientation=Vector3.new(0,0,-20)
    end
    local stations={}
    local function install(i)
        local station=Instance.new("Model")
        station.Name="PC0"..i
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
        sign(part(x,2.28,-7.65,3.35,0.57,0.12,graphite),if main then "01   /   MAIN" else "02   /   NODE",white)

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
        terminal(screen,i,if main then "PC 01  •  MAIN" else "PC 02")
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
        local mouseBody=detail("Mouse",mouse,3.318,-8.49,0.67,0.34,1.15,graphite)
        mouseBody.Shape=Enum.PartType.Ball
        for _,side in {-1,1} do
            local button=detail("MouseButton",mouse+side*0.145,3.386,-8.75,0.27,0.195,0.61,if main then silver else steel)
            button.Shape=Enum.PartType.Ball
            button.Orientation=Vector3.new(-9,0,0)
        end
        detail("ScrollWheel",mouse,3.463,-8.73,0.077,0.19,0.19,rubber).Shape=Enum.PartType.Cylinder
        detail("MouseLogo",mouse,3.472,-8.26,0.09,0.025,0.13,if main then blue else silver)

        -- Глухая панель с рельефом компонентов. Одна планка и один вентилятор у Mini.
        local case=part(tower,5.14,-9.6,2.22,3.92,3.6,trim,metal)
        case.Name="Case"
        local function component(name,y,z,h,d,color,thickness)
            return detail(name,tower+1.11+thickness/2,y,z,thickness,h,d,color,metal)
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
        for _,y in {3.35,7} do component("Rim",y,-9.6,0.11,3.52,graphite,0.25) end
        for _,z in {-11.29,-7.91} do component("Rim",5.14,z,3.7,0.1,graphite,0.25) end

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
            display.Text=string.format("FarmOS   /   0%d\n%s    %d °C",i,if pc.on then "ON" else "OFF",pc.heat)
        end
    end
    model.Parent=workspace
    return {spawn=spawn,model=model,near=near,update=function(data)
        for i,pc in data.pcs do
            if not stations[i] then install(i) end
            stations[i](pc)
        end
    end}
end
return Room
