-- Координаты маршрута относительны центру мастерской. Движение и декорации локальные.
local CityLayout=require(script.Parent:WaitForChild("CityLayout"))
local Transit={}
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local rail,gravel,dark,pale=rgb(120,139,145),rgb(104,101,94),rgb(29,48,62),rgb(239,234,217)
local blue,teal,wood,red=rgb(29,107,174),rgb(58,150,155),rgb(152,97,65),rgb(214,63,46)
local warm,glass=rgb(255,223,152),rgb(139,205,223)
local metal,neon,timber=Enum.Material.Metal,Enum.Material.Neon,Enum.Material.WoodPlanks

function Transit.new(parent,origin,path,make,sign)
    local scale=path.scale
    local car=path.car
    local offset=v(path.originX,path.lift,path.originZ)
    local function scaled(pose)
        return pose+pose.Position*(scale-1)
    end
    local railbed=Instance.new("Model")
    railbed.Name="LakeLine"
    railbed.Parent=parent
    local function part(name,pose,w,h,d,color,mat)
        return make(railbed,name,scaled(pose)+offset,w*scale,h*scale,d*scale,color,mat)
    end
    local function point(s,y)
        local x,z=path.point(s)
        return v(x,y,z)
    end
    local function frame(s,y)
        return CFrame.lookAt(point(s,y),point(s+0.02,y))
    end
    local function link(name,a,b,w,h,c,mat,extra)
        return part(name,CFrame.lookAt((a+b)*0.5,b),w,h,(b-a).Magnitude+(extra or 0),c,mat)
    end
    -- Вписываем целое число интервалов в кольцо, чтобы последний шаг совпадал с первым.
    local function spaced(step,build)
        local n=math.ceil(path.length/step)
        for k=0,n-1 do build(k*path.length/n,path.length/n) end
    end
    spaced(2,function(s,d)
        link("Ballast",point(s,0.84),point(s+d,0.84),path.track.bed/scale,0.56,gravel,Enum.Material.Pebble)
        link("Viaduct",point(s,0.32),point(s+d,0.32),5.18,0.5,rail,Enum.Material.Concrete)
        for _,side in {-1,1} do
            local x=side*path.gauge/2
            local a=(frame(s,1.34)*cf(x,0,0)).Position
            local b=(frame(s+d,1.34)*cf(x,0,0)).Position
            link("Rail",a,b,0.14,0.18,rail,metal)
        end
    end)
    spaced(1.25,function(s)
        part("Sleeper",frame(s,1.185),3.7,0.13,0.26,wood,timber)
    end)
    local contact=(car.base+car.collector+0.095-path.lift)/scale
    spaced(8.5,function(s,d)
        -- Сдвигаем ряд на полшага, чтобы обе дороги прошли между опорами.
        s+=d*0.5
        local p=frame(s,0)
        -- Опоры под водой общие с физической моделью District. На берегу
        -- башмак стоит на земле, над рекой — на боковой консоли настила.
        if math.abs(p.Position.Z-path.crossZ)>3.3 then
            local foot=(p*cf(3.58,0,0)).Position*scale+offset
            local z=foot.Z
            local wet=z>CityLayout.river.back and z<CityLayout.river.front
            local ground=((if wet then 0.48 else CityLayout.surface(foot.X,z).top)-path.lift)/scale
            part("MastFoot",p*cf(3.58,ground+0.14,0),0.94,0.28,0.86,rail,Enum.Material.Concrete)
            local bottom,top=ground+0.28,contact+0.43
            part("CatenaryMast",p*cf(3.58,(top+bottom)/2,0),0.17,top-bottom,0.17,dark,metal)
            part("Crossarm",p*cf(1.56,contact+0.38,0),4.22,0.1,0.12,dark,metal)
            part("Insulator",p*cf(0,contact+0.19,0),0.16,0.36,0.16,teal)
        end
        for i=0,3 do
            link("ContactWire",point(s+d*i/4,contact),point(s+d*(i+1)/4,contact),0.056,0.05,dark,metal)
        end
    end)
    for station,name in path.stations do
        local cfg=path.stop
        local f=frame(path.stationDistance(station),0)
        local function stopPart(id,dx,dy,dz,w,h,d,color,material)
            local p=scaled(f)+offset
            return make(railbed,id,p*cf(-cfg.gap-dx,cfg.level-path.lift+dy,dz),w,h,d,color,material)
        end
        stopPart("Platform",0,0.016,0,cfg.width,0.032,cfg.length,rail,Enum.Material.Concrete)
        stopPart("PlatformEdge",-cfg.width/2+0.24,0.055,0,0.42,0.046,cfg.length,warm)
        stopPart("Canopy",0,10.5,0,cfg.width,0.36,cfg.length,blue,metal)
        stopPart("AwningLight",-0.6,10.24,0,0.42,0.16,19,warm,neon)
        for _,k in {-1,1} do
            stopPart("Column",2.94,5.2,k*9.72,0.34,10.4,0.34,teal,metal)
            stopPart("Leg",2.41,0.7,k*3.2,1.3,1.4,0.36,dark,metal)
            stopPart("CanopyBeam",0,10.095,k*9.72,cfg.width-0.36,0.45,0.42,dark,metal)
            stopPart("NameHanger",k*2.66,10.19,cfg.length/2-0.32,0.15,0.26,0.15,rail,metal)
        end
        local panel=stopPart("StationName",0,9.3,cfg.length/2-0.32,cfg.width-0.04,1.52,0.15,dark)
        sign(panel,"T1   "..name:upper(),pale,Enum.NormalId.Front)
        sign(panel,"T1   "..name:upper(),pale)
        for j=-1,1 do
            stopPart("Bench",2.41+j*0.65,1.56,0,0.616,0.32,8,wood,Enum.Material.Wood)
            stopPart("BenchBack",3.28,2.55+j*0.61,0,0.22,0.57,8,wood,Enum.Material.Wood)
        end
        for _,k in {-1,1} do
            stopPart("BenchBracket",3.416,2.41,k*3.2,0.116,2.12,0.22,rail,metal)
            stopPart("FootRail",2.93,1.35,k*3.2,1.14,0.1,0.24,rail,metal)
            stopPart("ColumnBase",2.94,0.23,k*9.72,0.63,0.44,0.67,rail,metal)
            stopPart("CanopyFrame",k*(cfg.width/2-0.09),10.202,0,0.18,0.236,cfg.length,dark,metal)
            for j=-1,1 do
                stopPart("BenchBolt",2.41+j*0.65,1.722,k*3.2,0.122,0.024,0.122,rail,metal)
            end
        end
    end
    local gates={}
    local elevated=origin+offset
    -- Дорожное полотно и переходы пешеходов принадлежат серверной модели района.
    local atStreet=path.head-path.crossZ
    local gateSize=path.gate
    for _,cross in {{8,atStreet},{path.center+path.radius,path.half+path.straight-atStreet}} do
        local x,at=cross[1],cross[2]
        part("CrossingDeck",cf(x,1.24,path.crossZ),path.gauge-0.16,0.24,gateSize.halfRoad*2/scale,rail,metal)
        for _,k in {-1,1} do
            local pivot=cf(x+k*gateSize.offset/scale,2.96,path.crossZ+k*gateSize.halfRoad/scale)
            part("GatePost",pivot*cf(0,-0.87,0),0.45,1.94,0.46,dark,metal)
            part("GateFoot",pivot*cf(0,-1.96,0),0.76,0.28,0.81,rail,Enum.Material.Concrete)
            part("SignalMount",pivot*cf(0,0.18,0),0.18,0.27,0.19,dark,metal)
            part("SignalArm",pivot*cf(0,0.38,-0.5*k),0.24,0.24,1.47,dark,metal)
            local lamp=part("Signal",pivot*cf(0,0.39,-1.13*k),0.35,0.32,0.36,red,neon)
            local bar=part("Barrier",pivot,0.16,0.17,gateSize.span/scale,pale,metal)
            local stripes={}
            for n=1,4 do stripes[n]=part("Stripe",pivot,0.18,0.19,0.54,red) end
            table.insert(gates,{pivot=pivot,arm=bar,dir=k,at=at,light=lamp,stripes=stripes})
        end
    end
    -- Никаких неявных смещений сборки. Даже первый кадр до активации физики
    -- строится из одной позы и сохранённых локальных CFrame. Массивы переиспользуются.
    local bodies={}
    local function register(model,part,frame,sliding)
        local body=bodies[model]
        local n=#body.parts+1
        body.parts[n]=part
        body.localFrames[n]=frame
        if sliding then body.leaves[n]=math.sign(frame.Position.Z) end
        return part
    end
    local function move(model,pose,time)
        local body=bodies[model]
        local open=path.door(time)
        if body.pose==pose and body.open==open then return end
        body.pose,body.open=pose,open
        for n,frame in body.localFrames do
            local dir=body.leaves[n]
            if dir then
                local dx,dz=path.leaf(time,dir)
                frame=frame*cf(dx,0,dz)
            end
            body.worldFrames[n]=pose*frame
        end
        workspace:BulkMoveTo(body.parts,body.worldFrames,Enum.BulkMoveMode.FireCFrameChanged)
    end
    local fabric=Enum.Material.Fabric
    local cream,ink,amber=rgb(248,241,213),rgb(23,39,55),rgb(247,175,66)
    local function vehicle(name,w,h,d,paint)
        local model=Instance.new("Model")
        model.Name=name.."Assembly"
        local root=make(model,name,cf(0,0,0),w,h,d,paint,metal)
        model.PrimaryPart=root
        bodies[model]={parts={},localFrames={},worldFrames={},leaves={}}
        register(model,root,cf(0,0,0))
        local function add(id,frame,bw,bh,bd,color,mat,sliding,kind)
            return register(model,make(model,id,frame,bw,bh,bd,color,mat,kind),frame,sliding)
        end
        model.Parent=parent
        return model,add
    end
    -- Сидящий манекен Roblox. Голова, руки и кисти относятся к той же
    -- системе координат, что и сиденье. На манекене нет анимации или физики.
    local function operator(craft,build,seat,jacket,skin,role)
        local rig=Instance.new("Model")
        rig.Name="Driver"
        local function body(name,pose,w,h,d,color,material)
            local frame=seat*pose
            return register(craft,make(rig,name,frame,w,h,d,color,material or fabric),frame)
        end
        local root=body("HumanoidRootPart",cf(0,0.8,0),1.26,1.52,0.7,dark)
        root.Transparency=1
        rig.PrimaryPart=root
        body("Torso",cf(0,1.02,0),1.38,1.47,0.72,jacket)
        local head=body("Head",cf(0,2.25,-0.05),0.97,1,0.95,skin,Enum.Material.SmoothPlastic)
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Head
        mesh.Scale=v(1.17,1.02,1.17)
        mesh.Parent=head
        local face=Instance.new("Decal")
        face.Name="face"
        face.Face=Enum.NormalId.Front
        face.Texture="rbxasset://textures/face.png"
        face.Parent=head
        local capColor=if role=="Captain" then pale elseif role=="Pilot" then red else dark
        body("Cap",cf(0,2.78,-0.05),1.15,0.31,1.1,capColor)
        body("Visor",cf(0,2.65,-0.71),1.08,0.09,0.36,dark)
        body("Badge",cf(0,2.82,-0.61),0.22,0.15,0.04,warm)
        for _,k in {-1,1} do
            local side=if k==1 then "Right" else "Left"
            body(side.." Leg",cf(k*0.35,0.27,-0.53),0.63,0.55,1.57,ink)
            body("Shin",cf(k*0.35,-0.48,-1.14),0.58,1.22,0.55,dark)
            body("Boot",cf(k*0.35,-1.17,-1.31),0.62,0.34,0.93,ink)
            body(side.." Arm",cf(k*0.88,1.2,-0.24)*rot(0.54,0,0),0.43,1.08,0.5,jacket)
            body("Sleeve",cf(k*0.87,0.97,-0.95)*rot(0.38,0,0),0.41,0.41,1.14,jacket)
            body("Hand",cf(k*0.86,1.17,-1.53),0.39,0.36,0.37,skin,Enum.Material.SmoothPlastic)
            if role=="Pilot" or role=="Sailor" then
                body("LifeVest",cf(k*0.4,1.07,-0.4),0.46,1.17,0.2,rgb(230,93,37))
                body("Tape",cf(k*0.4,1.17,-0.51),0.46,0.13,0.035,pale)
            else
                body("Epaulet",cf(k*0.55,1.77,0),0.33,0.06,0.51,warm)
                body("Pocket",cf(k*0.39,1.23,-0.38),0.31,0.14,0.06,pale)
            end
        end
        local function item(name,pose,w,h,d,c,mat)
            return build(name,seat*pose,w,h,d,c,mat or metal)
        end
        if role=="Conductor" then
            body("Tie",cf(0,1.29,-0.41),0.15,0.78,0.07,red)
            item("Dashboard",cf(0,0.81,-1.97),3.42,0.31,1.06,ink)
            item("ControlPanel",cf(0,1.14,-2.16)*rot(-0.45,0,0),1.11,0.51,0.12,teal,neon)
            for _,side in {-1,1} do
                item("Controller",cf(side*0.86,1.12,-1.54),0.12,0.43,0.12,rail)
                item("ControllerGrip",cf(side*0.86,1.19,-1.53),0.53,0.16,0.16,dark)
                item("Switch",cf(side*1.35,1.01,-2.13),0.23,0.12,0.23,if side==1 then red else teal,neon)
            end
        else
            -- Штурвал, стойка и спицы во всех шести лодках. Руки касаются обода.
            item("HelmColumn",cf(0,0.08,-1.72),0.19,2.26,0.19,rail)
            item("WheelHub",cf(0,1.17,-1.64),0.33,0.33,0.38,amber)
            for j=0,7 do
                local angle=math.pi*j/4
                local base=cf(0,1.17,-1.55)*rot(0,0,angle)
                item("HelmRim",base*cf(0.86,0,0),0.12,0.77,0.14,wood)
                if j%2==0 then item("Spoke",base*cf(0.42,0,0),0.87,0.075,0.07,rail) end
            end
        end
        local human=Instance.new("Humanoid")
        human.DisplayName=role
        human.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
        human.EvaluateStateMachine=false
        human.AutoRotate=false
        human.RequiresNeck=false
        human.BreakJointsOnDeath=false
        human.Parent=rig
        rig.Parent=craft
    end

    local w,h,d=car.width,car.height,car.length
    local tram,add=vehicle("Tram",w,car.deck*2,d,blue)
    add("Aisle",cf(0,car.deck+0.013,0),w-0.46,0.026,d-0.46,wood,timber)
    add("Roof",cf(0,h-0.17,0),w,0.34,d,cream,metal)
    add("RoofVent",cf(0,h+0.15,6.49),4.5,0.3,4,dark,metal)
    local door=car.door
    local wheelY=path.track.railTop+car.wheelRadius-car.base
    local rim=car.wheelRadius*2
    local halfGauge=path.gauge*scale/2
    local sill=2.82
    local glassHeight=car.doorTop-sill
    for _,k in {-1,1} do
        -- Две компактные тележки. Оси отсчитываются от колеи, а не от ширины кузова.
        add("Bogie",cf(0,wheelY+0.18,k*car.bogie),2*halfGauge-0.83,0.54,3.06,ink,metal)
        for _,axle in {-1,1} do
            local z=k*car.bogie+axle*car.wheelPitch
            add("Axle",cf(0,wheelY,z),2*halfGauge,0.32,0.32,rail,metal).Shape=Enum.PartType.Cylinder
            for _,side in {-1,1} do
                local x=side*halfGauge
                add("Wheel",cf(x,wheelY,z),0.68,rim,rim,dark,metal).Shape=Enum.PartType.Cylinder
                add("AxleCap",cf(x+side*0.38,wheelY,z),0.09,0.82,0.82,rail,metal).Shape=Enum.PartType.Cylinder
                add("AxleCap",cf(x+side*0.46,wheelY,z),0.07,0.42,0.42,ink,metal).Shape=Enum.PartType.Cylinder
            end
        end
        -- Торцы, световой маршрутный указатель и низкая окантовка кузова.
        local endZ=k*(d/2-0.14)
        add("Cab",cf(0,(car.deck+sill)/2,endZ),w-0.2,sill-car.deck,0.28,blue,metal)
        add("Windshield",cf(0,sill+glassHeight/2,endZ),w-0.44,glassHeight,0.12,glass,Enum.Material.Glass).Transparency=0.76
        add("Bumper",cf(0,0.32,k*(d/2+0.04)),w-0.54,0.39,0.18,ink,metal)
        local dest=add("RoutePlate",cf(0,h-0.47,endZ),w-0.08,0.9,0.28,ink)
        sign(dest,"T1   ZÜRIZ",warm,if k<0 then Enum.NormalId.Front else Enum.NormalId.Back)
        local x=k*(w/2-0.11)
        add("Skirt",cf(k*w/2,-0.05,0),0.085,0.46,d-0.12,teal,metal)
        add("Eave",cf(x,(car.doorTop+h)/2,0),0.23,h-car.doorTop,d-0.45,cream)
        local lamp=add("InteriorLamp",cf(k*1.68,h-0.41,0),0.43,0.14,d-2.7,warm,neon)
        local light=Instance.new("SurfaceLight")
        light.Name="SaloonLight"
        light.Face=Enum.NormalId.Bottom
        light.Range=8
        light.Angle=105
        light.Brightness=0.46
        light.Shadows=false
        light.Color=warm
        light.Parent=lamp
        add("GrabBar",cf(k*1.43,h-1.38,0.91),0.11,0.11,16.9,amber,metal)
        for _,z in {-6.61,-2.93,2.93,7.83} do
            add("CeilingMount",cf(k*1.43,h-0.86,z),0.09,1.06,0.1,rail,metal)
        end
        for _,side in {-1,1} do
            add("Headlight",cf(side*2.52,1.48,k*(d/2+0.025)),1.12,0.46,0.1,if k<0 then warm else red,neon)
            add("EntryRail",cf(k*1.55,(car.deck+h-1.38)/2,side*(door/2+0.18)),0.12,h-1.38-car.deck,0.12,amber,metal)
            local length=(d-door)/2
            local z=side*(d+door)/4
            add("LowerPanel",cf(x,(car.deck+sill)/2,z),0.22,sill-car.deck,length,blue,metal)
            add("Trim",cf(k*(w/2+0.008),sill-0.34,z),0.032,0.24,length,cream)
            for j=-1,1 do
                add("Pillar",cf(x,sill+glassHeight/2,z+j*(length-0.22)/2),0.23,glassHeight,0.22,cream)
            end
            for _,seg in {-1,1} do
                add("Window",cf(x,sill+glassHeight/2,z+seg*(length-0.22)/4),0.08,glassHeight,length/2-0.31,glass,Enum.Material.Glass).Transparency=0.66
            end
        end
        -- По правому борту постоянное остекление. Слева две раздвижные створки.
        local panel=path.doorFrame(k)
        local doorHeight=car.doorTop-car.deck
        add("DoorLeaf",panel*cf(0,-doorHeight/2+1.25,0),0.16,2.5,door/2,teal,metal,true)
        add("DoorGlass",panel*cf(0,1.16,0),0.095,doorHeight-2.67,door/2-0.22,glass,Enum.Material.Glass,true).Transparency=0.51
        add("DoorHeader",panel*cf(0,doorHeight/2-0.09,0),0.16,0.18,door/2,teal,metal,true)
        for _,edge in {-1,1} do
            add("DoorFrame",panel*cf(0,1.18,edge*(door/4-0.055)),0.16,doorHeight-2.64,0.11,teal,metal,true)
        end
        add("DoorSeal",panel*cf(0,0,-k*(door/4-0.024)),0.172,doorHeight-0.04,0.047,ink,metal,true)
        add("DoorGasket",panel*cf(0,-doorHeight/2+2.525,0),0.159,0.054,door/2-0.22,ink,metal,true)
        add("DoorButton",panel*cf(-0.1,-0.9,-k*0.97),0.09,0.36,0.33,amber,neon,true)
        for _,z in car.seatRows do
            local cushion,back=path.chair(k,z)
            add("PassengerSeat",cushion,car.seatWidth,0.36,car.seatDepth,teal,fabric)
            add("SeatBack",back,car.seatWidth,car.backHeight,0.2,blue,fabric)
            add("SeatFrame",cushion*cf(0,-0.3,0),car.seatWidth-0.21,0.24,car.seatDepth-0.15,rail,metal)
            add("SeatJoint",back*cf(0,-car.backHeight/2,0),car.seatWidth-0.17,0.16,0.25,ink,metal)
            add("SeatPedestal",cf(k*car.seatX,(car.seatTop-0.6+car.deck)/2,z),0.34,car.seatTop-0.6-car.deck,0.68,dark,metal)
            add("SeatHandle",back*cf(0,car.backHeight/2,0),1.45,0.13,0.27,amber,metal)
        end
        -- Ромб токоприёмника с контактной лыжей над центром тележек.
        local rise=(car.collector-h)/2
        for _,level in {-1,1} do
            local dz=1.76
            add("Pantograph",cf(0,h+rise*(1+level/2),k*dz/2)*rot(k*level*math.atan(rise/dz),0,0),
                0.13,0.13,math.sqrt(dz*dz+rise*rise),dark,metal)
        end
    end
    add("LowerPanel",cf(w/2-0.11,(car.deck+sill)/2,0),0.22,sill-car.deck,door,blue,metal)
    add("Trim",cf(w/2+0.008,sill-0.34,0),0.032,0.24,door,cream)
    add("Window",cf(w/2-0.11,sill+glassHeight/2,0),0.08,glassHeight,door,glass,Enum.Material.Glass).Transparency=0.66
    add("Collector",cf(0,car.collector,0),2.95,0.13,0.32,ink,metal)
    local cabZ=-d/2+car.cabDepth
    add("CabDivider",cf(0,1.38,cabZ),w-0.34,2.3,0.14,cream)
    add("CabScreen",cf(0,5.08,cabZ),w-0.36,5.1,0.09,glass,Enum.Material.Glass).Transparency=0.84
    add("CabRail",cf(0,2.61,cabZ),w-0.4,0.15,0.15,rail,metal)
    local driver=cf(1.09,2.08,-d/2+2.99)
    add("DriverSeat",driver*cf(0,-0.19,0),2.14,0.38,1.82,dark,fabric)
    add("DriverBack",driver*cf(0,0.79,0.7),2.11,1.7,0.3,ink,fabric)
    add("DriverBase",driver*cf(0,-1.1,0),0.67,1.52,0.79,rail,metal)
    add("Console",driver*cf(0,-0.48,-2.13),3.04,2.64,0.6,dark,metal)
    operator(tram,add,driver,blue,rgb(201,143,98),"Conductor")

    local fleet={}
    local names={"Launch","Tender","Cutter","Rowboat","RiverBus","Tug"}
    local colors={pale,red,blue,teal,blue,red}
    local uniforms={red,teal,warm,teal,blue,amber}
    local helmZ={-0.83,0.2,2.77,1.77,-4.47,-1.27}
    local roles={"Captain","Pilot","Sailor","Sailor","Captain","Pilot"}
    local skins={rgb(230,166,107),rgb(120,74,57),rgb(216,149,106),rgb(169,107,78),rgb(233,174,128),rgb(143,87,63)}
    -- Швартовы соединяют утки с реальными кнехтами. Точки в локальных stud
    -- города, преобразование слота выполняет только make.
    local function moor(i,add,cleat,side,shore)
        local a=(path.poseAt(0,i)*cleat).Position
        local b=CityLayout.bollard(if i==5 then 2 else 1,side,shore)
        add("Cleat",cleat,0.44,0.23,0.39,rail,metal)
        local mid=(a+b)*0.5-v(0,0.37,0)
        for _,p in {a,b} do
            make(railbed,"MooringLine",CFrame.lookAt((mid+p)*0.5,p),0.105,0.105,(p-mid).Magnitude,cream,fabric)
        end
    end
    for i,boat in path.fleet do
        local bw,bd,depth=boat.width,boat.length,boat.draft
        local deck=depth+0.2
        local paint=colors[i]
        local model,put=vehicle(names[i],bw,2*depth,bd,paint)
        fleet[i]=model
        put("BoatDeck",cf(0,deck-0.1,0),bw,0.2,bd,wood,timber)
        put("Stem",cf(0,deck+0.41,-bd/2-boat.bow),0.21,0.87,0.19,pale,metal)
        put("Transom",cf(0,deck+0.4,bd/2-0.1),bw,0.8,0.2,paint,metal)
        for _,k in {-1,1} do
            local wedge,rim,edge=path.prow(i,k)
            put("BowHull",wedge,2*depth,bw/2,boat.bow,paint,metal,false,"WedgePart")
            put("BowDeck",wedge+v(0,depth+0.1,0),0.2,bw/2,boat.bow,wood,timber,false,"WedgePart")
            put("BowRail",rim,0.15,0.8,edge,paint,metal)
            put("BowTrim",rim+v(0,0.42,0),0.16,0.07,edge,pale,metal)
            put("Gunwale",cf(k*(bw/2-0.1),deck+0.4,-0.1),0.2,0.8,bd-0.2,paint,metal)
            put("RubRail",cf(k*(bw/2-0.1),deck+0.835,0),0.216,0.07,bd,pale,metal)
            put("SternChockBase",cf(k*(bw/2-0.46),deck+0.078,bd/2-0.61),0.31,0.156,0.35,rail,metal)
            put("SternChock",cf(k*(bw/2-0.46),deck+0.222,bd/2-0.61),0.16,0.132,0.73,dark,metal)
            put("Waterline",cf(k*bw/2,0.13,0),0.045,0.17,bd-0.04,if i==1 then blue else pale)
            put("RunningLight",cf(k*(bw/2-0.14),deck+0.94,-bd/2+0.89),0.21,0.14,0.35,
                if k<0 then red else rgb(80,255,140),neon)
        end
        local cabin=path.cabins[i]
        local seat=cf(if i==3 then -1.12 else 0,deck+1.41,helmZ[i])
        put("HelmSeat",seat*cf(0,-0.16,0),1.87,0.32,1.43,dark,fabric)
        put("HelmBase",seat*cf(0,-0.86,0),0.44,1.1,0.56,rail,metal)
        put("HelmBack",seat*cf(0,0.71,0.64),1.86,1.57,0.2,teal,fabric)
        operator(model,put,seat,uniforms[i],skins[i],roles[i])
        if cabin then
            local cw,cd,z,top=cabin.width,cabin.length,cabin.z,cabin.top
            local windows=top-deck-1.74
            local y=deck+1.52+windows/2
            local id=if i==5 then "BusGlass" elseif i==6 then "PilotGlass" else "CabinGlass"
            put("CabinRoof",cf(0,top-0.11,z),cw,0.22,cd,pale,metal)
            for _,k in {-1,1} do
                put("CabinBase",cf(k*(cw/2-0.1),deck+0.76,z),0.2,1.52,cd,paint)
                put("CabinBase",cf(0,deck+0.76,z+k*(cd/2-0.1)),cw-0.4,1.52,0.2,paint)
                put(id,cf(k*(cw/2-0.07),y,z),0.1,windows,cd,glass,Enum.Material.Glass).Transparency=0.73
                put(id,cf(0,y,z+k*(cd/2-0.07)),cw-0.24,windows,0.1,glass,Enum.Material.Glass).Transparency=0.76
                local bays=if i==5 then 5 else 1
                for j=0,bays do
                    put("CabinPost",cf(k*(cw/2-0.105),y,z+(cd-0.21)*(j/bays-0.5)),0.21,windows,0.21,pale)
                end
            end
        end
        if i==1 then
            put("Outboard",cf(0,0,7.95),1.78,2.85,1.39,dark,metal)
            put("Mast",cf(0,6.51,-0.95),0.15,1.87,0.15,rail,metal)
            put("Pennant",cf(0,6.85,-0.16),0.09,0.89,1.58,red,fabric)
            put("MastLamp",cf(0,7.52,-0.95),0.25,0.3,0.25,warm,neon)
            for _,k in {-1,1} do
                put("GuardRail",cf(k*2.83,2.96,-3.52),0.1,0.1,6.94,rail,metal)
                for n=0,3 do put("Stanchion",cf(k*2.83,2.35,-6.94+n*2.29),0.1,1.26,0.1,rail,metal) end
                put("BoatSeat",cf(k*1.86,1.95,4.29),1.44,0.31,4.1,teal,fabric)
                put("Cushion",cf(k*2.49,2.43,4.29),0.19,1.17,4.08,blue,fabric)
                for _,j in {-1,1} do
                    put("Fender",cf(k*3.13,0.66,j*4.48),0.38,1.29,1.29,dark).Shape=Enum.PartType.Cylinder
                end
            end
        elseif i==2 then
            put("Outboard",cf(0,0,6.05),1.5,2.29,1.17,dark,metal)
            put("Helm",cf(0,1.58,-2.16),4.15,1.6,0.75,pale)
            put("Windscreen",cf(0,2.95,-2.39),4.15,1.14,0.12,glass,Enum.Material.Glass).Transparency=0.54
            put("BoatSeat",cf(0,1.75,3.83),3.94,0.31,1.56,cream,fabric)
            put("Cushion",cf(0,2.36,4.53),3.94,1.49,0.24,cream,fabric)
        elseif i==3 then
            put("SailMast",cf(0,7.45,-1.11),0.3,12.9,0.3,pale,metal)
            put("Boom",cf(0,5.75,1.79),0.22,0.22,5.84,pale,metal)
            for n=1,12 do
                local panelLength=(13-n)*0.465
                put("Mainsail",cf(0,5.55+0.65*n,-1+panelLength/2),0.09,0.65,panelLength,
                    if n==8 or n==9 then teal else pale,fabric)
            end
            put("Bench",cf(1.75,1.84,4.11),1.37,0.28,5.3,pale)
        elseif i==4 then
            put("Thwart",cf(0,1.18,-2.36),2.85,0.23,1.16,wood,timber)
            for _,k in {-1,1} do
                put("Oarlock",cf(1.48*k,1.55,-0.47),0.21,0.45,0.26,dark,metal)
                put("Oar",cf(1.77*k,1.72,-0.7)*rot(0,k*0.69,0),3.3,0.15,0.15,wood,timber)
                put("Blade",cf(3.08*k,1.72,-1.78)*rot(0,k*0.69,0),0.82,0.19,0.47,pale,timber)
                moor(i,put,cf(-1.41,1.45,k*3.27),1,k>0)
            end
        elseif i==5 then
            put("SunRoof",cf(0,7.13,-0.3),3.9,0.1,9.4,dark,metal)
            for _,k in {-1,1} do
                for j=0,3 do
                    put("BoatSeat",cf(1.56*k,2.25,-2+j*2.35),1.65,0.34,1.58,teal,fabric)
                    put("Back",cf(1.56*k,3.11,-1.3+j*2.35),1.65,1.69,0.21,teal,fabric)
                end
                moor(i,put,cf(2.98,2.02,-k*8.46),k,false)
            end
        else
            put("CraneBase",cf(0,3.33,3),1.2,4.4,1.2,warm,metal)
            put("CraneArm",cf(0,6.3,4.3)*rot(-0.65,0,0),0.48,0.52,4.43,warm,metal)
            put("Hoist",cf(0,5.93,6),0.09,3.54,0.09,dark,metal)
            put("Hook",cf(0,4.2,6),0.48,0.54,0.32,dark,metal)
            for _,k in {-1,1} do
                put("BoatSeat",cf(k*1.68,1.68,1.81),1.35,1.1,1.6,wood,timber)
                put("Exhaust",cf(k*1.67,4.41,0.97),0.72,6.71,0.73,dark,metal)
                for n=-1,1 do
                    put("Tyre",cf(k*2.85,0.62,4.22*n),0.38,1.46,1.46,dark).Shape=Enum.PartType.Cylinder
                    put("TyreRim",cf(k*3.04,0.62,4.22*n),0.08,0.72,0.72,rail,metal).Shape=Enum.PartType.Cylinder
                end
                moor(i,put,cf(k*2.46,2.06,-6.29),-1,k>0)
            end
        end
    end
    local mooredPlaced=false
    local lastTime
    return function(t)
        local s,stop,waitTime=path.tram(t)
        local cab=path.poseAt(t,"T1")+origin
        if t==lastTime then return cab,stop,waitTime end
        lastTime=t
        move(tram,cab,t)
        for _,gate in gates do
            local q=path.crossing(s,gate.at,waitTime)
            if q~=gate.last then
                gate.last=q
                local arm=gate.pivot*rot(gate.dir*(1-q)*1.45,0,0)
                gate.arm.CFrame=scaled(arm*cf(0,0,-gateSize.span*gate.dir/(2*scale)))+elevated
                for n,stripe in gate.stripes do stripe.CFrame=scaled(arm*cf(0,0,-gate.dir*(n-0.5)*gateSize.span/(4*scale)))+elevated end
                gate.light.Color=if q>0 then red else teal
            end
        end
        for i,craft in fleet do
            if not mooredPlaced or path.fleet[i].speed>0 then
                move(craft,path.poseAt(t,i)+origin,t)
            end
        end
        mooredPlaced=true
        return cab,stop,waitTime
    end
end
return Transit
