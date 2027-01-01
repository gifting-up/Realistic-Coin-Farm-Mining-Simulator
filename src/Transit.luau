-- Координаты маршрута относительны центру мастерской. Движение и декорации локальные.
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
    local sx,sy,sz=car.width/3.62,car.height/3.77,car.length/10.8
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
        link("Ballast",point(s,0.84),point(s+d,0.84),4.8,0.56,gravel,Enum.Material.Pebble)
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
    local contact=(car.base+5.38*sy-path.lift)/scale+0.07
    spaced(8.5,function(s,d)
        -- Сдвигаем ряд на полшага, чтобы обе дороги прошли между опорами.
        s+=d*0.5
        local p=frame(s,0)
        part("Pier",p*cf(0,-2.94,0),4,6.12,0.68,rail,Enum.Material.Concrete)
        -- Внутренняя сторона пути свободна от обеих платформ.
        if math.abs(p.Position.Z-path.crossZ)>2.7 then
            part("MastFoot",p*cf(3.14,0.65,0),0.94,0.3,0.86,rail,Enum.Material.Concrete)
            part("CatenaryMast",p*cf(3.21,(contact+1.17)/2,0),0.15,contact-0.25,0.15,dark,metal)
            part("Crossarm",p*cf(1.45,contact+0.38,0),3.82,0.1,0.12,dark,metal)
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
        stopPart("AwningLight",-0.6,10.23,0,0.42,0.16,19,warm,neon)
        for _,k in {-1,1} do
            stopPart("Column",2.94,5.2,k*9.72,0.34,10.4,0.34,teal,metal)
            stopPart("Leg",2.41,0.7,k*3.2,1.3,1.4,0.36,dark,metal)
        end
        local panel=stopPart("StationName",0,9.3,10.68,6.96,1.52,0.15,dark)
        sign(panel,"T1   "..name:upper(),pale,Enum.NormalId.Front)
        sign(panel,"T1   "..name:upper(),pale)
        stopPart("Bench",2.41,1.56,0,1.96,0.32,8,wood,timber)
        stopPart("BenchBack",3.28,2.52,0,0.22,1.9,8,wood,timber)
    end
    local gates={}
    local elevated=origin+offset
    -- Дорожное полотно и переходы пешеходов принадлежат серверной модели района.
    local atStreet=-27-path.crossZ
    for _,cross in {{8,atStreet},{path.center+path.radius,path.half+path.straight-atStreet}} do
        local x,at=cross[1],cross[2]
        part("CrossingDeck",cf(x,1.24,path.crossZ),1.91,0.24,5.4,rail,metal)
        for _,k in {-1,1} do
            local pivot=cf(x+k*4,2.96,path.crossZ+k*2.65)
            part("GatePost",pivot*cf(0,-0.87,0),0.45,1.94,0.46,dark,metal)
            part("SignalArm",pivot*cf(0,0.38,-0.5*k),0.24,0.24,1.47,dark,metal)
            local lamp=part("Signal",pivot*cf(0,0.39,-1.13*k),0.35,0.32,0.36,red,neon)
            local bar=part("Barrier",pivot,0.16,0.17,5.04,pale,metal)
            local stripes={}
            for n=1,4 do stripes[n]=part("Stripe",pivot,0.18,0.19,0.54,red) end
            table.insert(gates,{pivot=pivot,arm=bar,dir=k,at=at,light=lamp,stripes=stripes})
        end
    end
    local leaves={}
    local function vehicle(name,w,h,d,paint)
        local model=Instance.new("Model")
        model.Name=name.."Assembly"
        local train=name=="Tram"
        local x,y,z=scale,scale,scale
        if train then x,y,z=sx,sy,sz end
        local root=make(model,name,cf(0,0,0),w*x,h*y,d*z,paint,metal)
        model.PrimaryPart=root
        local function add(id,pose,bw,bh,bd,color,mat)
            local wheel=train and (id=="Bogie" or id=="Wheel" or id=="AxleCap")
            local dx,dy,dz=x,y,z
            if wheel then dx,dy,dz=scale,scale,scale end
            local p=pose.Position
            local frame=pose+v(p.X*(dx-1),p.Y*(dy-1),p.Z*(z-1))
            local piece=make(model,id,frame,bw*dx,bh*dy,bd*dz,color,mat)
            piece.Massless=true
            local sliding=(id=="Door" or id=="DoorGlass") and pose.Position.X<0
            local joint=Instance.new(if sliding then "Weld" else "WeldConstraint")
            if sliding then
                joint.C0=frame
                table.insert(leaves,{weld=joint,base=frame,dir=math.sign(pose.Position.Z)})
            end
            joint.Part0=root
            joint.Part1=piece
            joint.Parent=piece
            piece.Anchored=false
            return piece
        end
        return model,add
    end
    -- Локальные R6-манекены с сидячей позой и формой. Мотор соединяет каждую часть с торсом.
    local function operator(craft,build,seat,jacket,skin,role)
        local rig=Instance.new("Model")
        rig.Name="Driver"
        local scale=path.scale
        local anchor=seat
        if role=="Conductor" then
            local p=seat.Position
            anchor=cf(p.X*sx/scale,p.Y*sy/scale,p.Z*sz/scale)
        end
        local function body(name,pose,w,h,d,color,material)
            local pos=anchor*pose
            return make(rig,name,pos+pos.Position*(scale-1),w*scale,h*scale,d*scale,color,material)
        end
        local root=body("HumanoidRootPart",cf(0,0.58,0),0.84,0.82,0.42,dark)
        root.Transparency=1
        rig.PrimaryPart=root
        local function joint(base,b,name)
            local j=Instance.new("Motor6D")
            j.Name=name
            j.Part0=base
            j.Part1=b
            j.C0=base.CFrame:ToObjectSpace(b.CFrame)
            j.Parent=base
            b.Massless=true
            b.Anchored=false
            return b
        end
        joint(craft.PrimaryPart,root,"DriverMount")
        local fabric=Enum.Material.Fabric
        local torso=joint(root,body("Torso",cf(0,0.58,0),0.84,0.86,0.43,jacket,fabric),"RootJoint")
        local head=joint(torso,body("Head",cf(0,1.28,0),0.57,0.54,0.54,skin),"Neck")
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Head
        mesh.Scale=v(1.17,1.02,1.17)
        mesh.Parent=head
        local face=Instance.new("Decal")
        face.Name="face"
        face.Face=Enum.NormalId.Front
        face.Texture="rbxasset://textures/face.png"
        face.Parent=head
        local function wear(id,pose,w,h,d,c)
            joint(torso,body(id,pose,w,h,d,c,fabric),id)
        end
        local capColor=if role=="Captain" then pale elseif role=="Pilot" then red else dark
        wear("Cap",cf(0,1.57,0),0.69,0.19,0.66,capColor)
        wear("Visor",cf(0,1.49,-0.4),0.67,0.05,0.21,dark)
        wear("Badge",cf(0,1.58,-0.34),0.125,0.09,0.025,warm)
        for _,k in {-1,1} do
            local side=if k==1 then "Right" else "Left"
            joint(torso,body(side.." Leg",cf(k*0.215,0.19,-0.38)*rot(math.pi/2,0,0),0.41,0.89,0.37,dark,fabric),side.." Hip")
            joint(torso,body(side.." Arm",cf(k*0.56,0.67,-0.32)*rot(1,0,0),0.27,0.81,0.29,jacket,fabric),side.." Shoulder")
            wear("Hand",cf(k*0.56,0.42,-0.73),0.24,0.21,0.23,skin)
            if role=="Pilot" or role=="Sailor" then
                wear("LifeVest",cf(k*0.24,0.6,-0.26),0.26,0.68,0.12,rgb(230,93,37))
                wear("Tape",cf(k*0.24,0.67,-0.33),0.26,0.075,0.02,pale)
            else
                wear("Epaulet",cf(k*0.31,1.022,0),0.18,0.035,0.31,warm)
                wear("Pocket",cf(k*0.23,0.72,-0.23),0.19,0.09,0.03,pale)
            end
        end
        if role=="Conductor" then wear("Tie",cf(0,0.78,-0.235),0.1,0.43,0.04,red) end
        local human=Instance.new("Humanoid")
        human.DisplayName=role
        human.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
        human.EvaluateStateMachine=false
        human.AutoRotate=false
        human.BreakJointsOnDeath=false
        human.Parent=rig
        rig.Parent=craft
        build("Dashboard",seat*cf(0,0.25,-0.84),1.31,0.18,0.3,dark,metal)
    end
    local door=car.door/(2*sz)
    local tram,add=vehicle("Tram",3.62,0.4,10.8,blue)
    add("Aisle",cf(0,0.23,0),3.45,0.06,10.44,wood,timber)
    add("Roof",cf(0,3.65,0),3.76,0.24,10.96,pale,metal)
    add("InteriorLamp",cf(0,3.5,0),0.33,0.07,8.9,warm,neon)
    for _,k in {-1,1} do
        add("Bogie",cf(0,-0.29,3*k),2.3,0.32,1.79,dark,metal)
        add("Cab",cf(0,0.77,5.32*k),3.54,1.12,0.16,blue)
        add("Windshield",cf(0,2.31,5.31*k),3.32,1.91,0.06,glass,Enum.Material.Glass).Transparency=0.76
        add("Bumper",cf(0,-0.05,5.53*k),3.12,0.25,0.28,dark,metal)
        local dest=add("RoutePlate",cf(0,3.39,5.38*k),3.6,0.46,0.1,dark)
        sign(dest,"T1   SEE",warm,if k<0 then Enum.NormalId.Front else Enum.NormalId.Back)
        add("Sill",cf(k*1.819,0.31,0),0.04,0.1,10.5,teal,metal)
        for _,side in {-1,1} do
            add("EntryRail",cf(k*1.79,1.42,side*1.41),0.065,1.91,0.06,warm,metal)
            add("Indicator",cf(k*1.835,1.1,side*4.96),0.04,0.15,0.3,warm,neon)
            for vent=1,3 do
                add("Vent",cf(k*1.83,0.48+vent*0.12,side*3.1),0.025,0.055,1.12,dark,metal)
            end
        end
        for _,side in {-1,1} do
            add("Skirt",cf(k*1.77,0.82,side*3.28),0.1,1.24,4.05,blue)
            add("Trim",cf(k*1.78,1.47,side*3.28),0.12,0.21,4.05,pale)
        end
        add("Eave",cf(k*1.77,3.39,0),0.1,0.28,10.62,pale)
        for _,z in {-5.24,-3.18,-1.34,1.34,3.18,5.24} do add("Pillar",cf(k*1.75,2.41,z),0.16,1.82,0.16,pale) end
        for _,z in {-4.18,-2.26,2.26,4.18} do
            add("Window",cf(k*1.74,2.405,z),0.04,1.66,if math.abs(z)<3 then 1.68 else 1.9,glass,Enum.Material.Glass).Transparency=0.55
        end
        for _,side in {-1,1} do
            add("Headlight",cf(side*1.12,0.79,k*5.42),0.48,0.29,0.08,if k<0 then warm else red,neon)
            add("Door",cf(k*1.855,1.73,side*door/2),0.07,3.12,door,teal,metal)
            add("DoorGlass",cf(k*1.905,2.32,side*door/2),0.04,1.44,door-0.2,dark)
            add("Handrail",cf(k*1.48,1.87,side*1.42),0.067,3.19,0.067,warm,metal)
            for _,wheel in {-0.53,0.53} do
                local z=side*3+wheel
                add("Wheel",cf(k*1.1,-0.38,z),0.26,0.84,0.84,dark,metal).Shape=Enum.PartType.Cylinder
                add("AxleCap",cf(k*1.26,-0.38,z),0.07,0.38,0.38,rail,metal).Shape=Enum.PartType.Cylinder
            end
        end
        for _,z in {-3,-1.7,1.7,3.1} do
            add("PassengerSeat",cf(k*1.04,0.74,z),0.93,0.94,0.87,teal)
            add("SeatBack",cf(k*1.04,1.65,z+0.4),0.94,1.15,0.16,blue)
        end
        -- Плечи ромбовидного токоприёмника.
        for _,h in {-1,1} do
            add("Pantograph",cf(0,4.585+h*0.391,k*0.62)*rot(k*h*0.562,0,0),0.1,0.1,1.48,dark,metal)
        end
    end
    add("Collector",cf(0,5.38,0),1.52,0.095,0.19,dark,metal)
    add("DriverSeat",cf(0.84,0.71,-4.21),0.89,0.9,0.83,blue)
    operator(tram,add,cf(0.84,1.16,-4.21),blue,rgb(179,119,76),"Conductor")
    tram.Parent=parent

    local boat,attach=vehicle("Launch",3.58,0.98,8.8,pale)
    attach("Deck",cf(0,0.53,0),3.53,0.17,8.67,wood,timber)
    attach("Cabin",cf(0,1.05,-0.86),2.62,0.9,3.45,teal)
    attach("CabinRoof",cf(0,2.99,-0.86),3.04,0.17,3.93,pale,metal)
    attach("Motor",cf(0,0,4.82),1.08,1.73,0.84,dark,metal)
    attach("Mast",cf(0,3.69,-0.58),0.09,1.47,0.09,rail,metal)
    attach("Pennant",cf(0,4.12,-0.1),0.06,0.56,0.95,red,Enum.Material.Fabric)
    attach("MastLamp",cf(0,4.51,-0.58),0.15,0.18,0.15,warm,neon)
    for _,k in {-1,1} do
        attach("Gunwale",cf(k*1.73,0.88,0),0.16,0.65,8.69,pale)
        attach("GuardRail",cf(k*1.72,1.73,-2.14),0.06,0.06,4.42,rail,metal)
        for n=0,3 do
            attach("Stanchion",cf(k*1.72,1.45,-4.27+n*1.43),0.06,0.56,0.06,rail,metal)
        end
        attach("Cushion",cf(k*1.16,1.5,3.8),0.93,1.12,0.14,teal,Enum.Material.Fabric)
        attach("Waterline",cf(k*1.8,0.13,0),0.07,0.18,8.68,blue)
        attach("SideGlass",cf(k*1.27,2.15,-0.86),0.1,1.35,3.45,dark,Enum.Material.Glass).Transparency=0.26
        attach("CabinGlass",cf(0,2.16,-0.86+k*1.68),2.58,1.35,0.08,glass,Enum.Material.Glass).Transparency=0.33
        attach("NavigationLight",cf(k*1.57,3.04,-2.14),0.18,0.19,0.21,if k<0 then red else rgb(80,255,140),neon)
        for _,side in {-1,1} do
            attach("CabinPost",cf(k*1.27,2.18,-0.86+side*1.67),0.15,1.45,0.15,pale)
            attach("BoatSeat",cf(k*1.16,1.04,2.5+side*0.68),0.89,0.81,1.07,blue)
            attach("Fender",cf(k*1.91,0.4,side*2.72),0.23,0.79,0.79,dark).Shape=Enum.PartType.Cylinder
        end
    end
    operator(boat,attach,cf(0,1.12,-1.36),red,rgb(230,166,107),"Captain")
    boat.Parent=parent
    local tender,fit=vehicle("Tender",2.84,0.7,6.68,red)
    fit("TeakDeck",cf(0,0.41,0),2.69,0.12,6.43,wood,timber)
    fit("Outboard",cf(0,0.04,3.67),0.91,1.39,0.71,dark,metal)
    fit("Helm",cf(0,0.75,-1.2),1.58,0.56,0.49,pale)
    fit("Windscreen",cf(0,1.37,-1.36)*rot(-0.28,0,0),2.6,0.87,0.1,glass,Enum.Material.Glass).Transparency=0.48
    for _,k in {-1,1} do
        fit("Side",cf(1.34*k,0.65,0),0.16,0.6,6.64,red)
        fit("Seat",cf(0,0.68,0.99+k*1.18),2.43,0.42,0.83,pale)
        fit("RunningLight",cf(k*1.34,1,-1.48),0.14,0.1,0.32,warm,neon)
    end
    operator(tender,fit,cf(0,0.89,-0.19),teal,rgb(120,74,57),"Pilot")
    tender.Parent=parent
    local cutter,rig=vehicle("Cutter",3.42,0.92,9.78,blue)
    rig("Deck",cf(0,0.52,0),3.29,0.12,9.63,wood,timber)
    rig("Mast",cf(0,4.51,-0.67),0.11,7.86,0.11,pale,metal)
    rig("Boom",cf(0,2.1,1.05),0.14,0.14,3.54,pale,metal)
    for n=1,12 do
        local d=(13-n)*0.28
        rig("Mainsail",cf(0,1.92+0.5*n,-0.6+d/2),0.056,0.5,d,if n==8 or n==9 then teal else pale,Enum.Material.Fabric)
    end
    for _,k in {-1,1} do
        rig("Side",cf(k*1.64,0.75,0),0.14,0.58,9.69,blue)
        rig("Bench",cf(1.02*k,0.82,2.5),0.92,0.48,3.54,pale)
        rig("BowLamp",cf(k*1.64,1.1,-4.3),0.19,0.12,0.26,warm,neon)
    end
    operator(cutter,rig,cf(-0.89,1.06,2.64),warm,rgb(216,149,106),"Sailor")
    cutter.Parent=parent
    -- Малый флот задан в stud. Размеры обшивки берутся из того же паспорта,
    -- что и серверные оболочки. Ось −Z соответствует носу.
    local function moored(i,name,paint)
        local hull=path.fleet[i]
        local w,d,h=hull.width,hull.length,hull.draft
        local model,put=vehicle(name,w/scale,2*h/scale,d/scale,paint)
        local function detail(id,x,y,z,bw,bh,bd,color,mat,angle)
            return put(id,cf(x/scale,y/scale,z/scale)*(angle or rot(0,0,0)),bw/scale,bh/scale,bd/scale,color,mat)
        end
        detail("BoatDeck",0,h+0.1,0,w-0.1,0.2,d-0.1,wood,timber)
        detail("Stem",0,h+0.34,-d/2,0.44,0.78,0.38,pale)
        detail("Transom",0,h+0.38,d/2-0.12,w,0.8,0.24,paint,metal)
        for _,k in {-1,1} do
            detail("Gunwale",k*(w/2-0.1),h+0.42,0,0.2,0.8,d,paint,metal)
            detail("BowRail",k*(w/2-0.36),h+0.91,-d/2+0.52,0.2,0.24,1.32,pale,metal,rot(0,k*0.45,0))
        end
        model.Parent=parent
        return model,detail
    end
    local rowboat,oar=moored(4,"Rowboat",teal)
    for _,k in {-1,1} do
        oar("Thwart",0,1,k*1.7,2.8,0.2,1.12,wood,timber)
        oar("Oarlock",1.48*k,1.32,0,0.21,0.45,0.26,dark,metal)
        oar("Oar",1.74*k,1.49,0,3.3,0.15,0.15,wood,timber,rot(0,k*0.69,0))
        oar("Blade",3.12*k,1.49,-1.16,0.82,0.19,0.47,pale,timber,rot(0,k*0.69,0))
    end
    local bus,busPart=moored(5,"RiverBus",blue)
    busPart("BusRoof",0,6.91,-0.65,6,0.34,14.4,pale,metal)
    busPart("SunRoof",0,7.1,-0.3,3.9,0.08,9.4,dark,metal)
    for _,k in {-1,1} do
        busPart("BusGlass",2.78*k,4.8,-0.65,0.12,3.6,14.4,glass,Enum.Material.Glass).Transparency=0.46
        busPart("BusGlass",0,4.8,-0.65+7.13*k,5.47,3.6,0.12,glass,Enum.Material.Glass).Transparency=0.46
        busPart("BusStripe",2.79*k,2.03,-0.65,0.26,1.96,14.4,blue)
        for j=0,5 do
            busPart("BusPost",2.81*k,4.86,-7.76+2.84*j,0.24,3.79,0.21,pale)
            busPart("BoatSeat",1.56*k,1.93,-6.4+j*2.35,1.65,1.71,1.58,teal)
            busPart("Back",1.56*k,3.38,-5.7+j*2.35,1.65,1.62,0.21,teal)
        end
    end
    local tug,crane=moored(6,"Tug",red)
    crane("PilotHouse",0,2.5,-2.3,4.4,2.8,5.5,pale,metal)
    crane("PilotGlass",0,4.76,-2.3,4.25,1.76,5.26,dark,Enum.Material.Glass)
    crane("PilotRoof",0,5.73,-2.3,4.65,0.22,5.87,warm,metal)
    crane("CraneBase",0,3.33,3,1.2,4.4,1.2,warm,metal)
    crane("CraneArm",0,6.3,4.3,0.48,0.52,4.43,warm,metal,rot(-0.65,0,0))
    crane("Hoist",0,5.93,6,0.09,3.54,0.09,dark,metal)
    crane("Hook",0,4.2,6,0.48,0.54,0.32,dark,metal)
    for _,k in {-1,1} do
        crane("BoatSeat",k*1.68,1.68,1.81,1.35,1.1,1.6,wood,timber)
        crane("Exhaust",k*1.67,4.41,0.97,0.72,6.71,0.73,dark,metal)
        for n=-1,1 do
            crane("Tyre",k*2.85,0.62,4.22*n,0.38,1.46,1.46,dark).Shape=Enum.PartType.Cylinder
            crane("TyreRim",k*3.04,0.62,4.22*n,0.08,0.72,0.72,rail,metal).Shape=Enum.PartType.Cylinder
        end
    end
    local fleet={boat,tender,cutter,rowboat,bus,tug}
    local mooredPlaced=false
    local lastOpen
    return function(t)
        local s,stop,waitTime=path.tram(t)
        local cab=path.poseAt(t,"T1")+origin
        -- Подвижные створки задаются Weld.C0. Перемещаем только основу,
        -- чтобы не перезаписывать положение подвижных частей при полном PivotTo.
        tram.PrimaryPart.CFrame=cab
        local amount=path.door(t)
        if lastOpen~=amount then
            lastOpen=amount
            for _,leaf in leaves do
                local dx,dz=path.leaf(t,leaf.dir)
                leaf.weld.C0=leaf.base*cf(dx,0,dz)
            end
        end
        for _,gate in gates do
            local q=path.crossing(s,gate.at,waitTime)
            if q~=gate.last then
                gate.last=q
                local arm=gate.pivot*rot(gate.dir*(1-q)*1.45,0,0)
                gate.arm.CFrame=scaled(arm*cf(0,0,-2.52*gate.dir))+elevated
                for n,stripe in gate.stripes do stripe.CFrame=scaled(arm*cf(0,0,-gate.dir*(n*1.21-0.54)))+elevated end
                gate.light.Color=if q>0 then red else teal
            end
        end
        for i,craft in fleet do
            if not mooredPlaced or path.fleet[i].speed>0 then
                craft.PrimaryPart.CFrame=path.poseAt(t,i)+origin
            end
        end
        mooredPlaced=true
        return cab,stop,waitTime
    end
end
return Transit
