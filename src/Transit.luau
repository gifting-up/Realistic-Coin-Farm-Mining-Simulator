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
        link("Ballast",point(s,0.84),point(s+d,0.84),4.8,0.56,gravel,Enum.Material.Pebble,0.48)
        link("Viaduct",point(s,0.32),point(s+d,0.32),5.18,0.5,rail,Enum.Material.Concrete,0.5)
        for _,side in {-1,1} do
            local x=side*path.gauge/2
            local a=(frame(s,1.34)*cf(x,0,0)).Position
            local b=(frame(s+d,1.34)*cf(x,0,0)).Position
            link("Rail",a,b,0.14,0.18,rail,metal,0.04)
        end
    end)
    spaced(1.25,function(s)
        part("Sleeper",frame(s,1.185),3.7,0.13,0.26,wood,timber)
    end)
    spaced(8.5,function(s,d)
        -- Сдвигаем ряд на полшага, чтобы обе дороги прошли между опорами.
        s+=d*0.5
        local p=frame(s,0)
        part("Pier",p*cf(0,-2.94,0),4,6.12,0.68,rail,Enum.Material.Concrete)
        -- Внутренняя сторона пути свободна от обеих платформ.
        if math.abs(p.Position.Z-path.crossZ)>2.7 then
            part("MastFoot",p*cf(2.6,0.65,0),0.94,0.3,0.86,rail,Enum.Material.Concrete)
            part("CatenaryMast",p*cf(2.76,4.42,0),0.15,7.42,0.15,dark,metal)
            part("Crossarm",p*cf(1.2,8.05,0),3.43,0.1,0.12,dark,metal)
            part("Insulator",p*cf(0,7.86,0),0.16,0.36,0.16,teal)
        end
        for i=0,3 do
            link("ContactWire",point(s+d*i/4,7.67),point(s+d*(i+1)/4,7.67),0.056,0.05,dark,metal)
        end
    end)
    for station,name in path.stations do
        local f=frame(path.start+(station-1)*path.interval,0)
        part("Platform",f*cf(-4.71,1.14,0),3.6,1.62,11.8,rail,Enum.Material.Concrete)
        part("PlatformEdge",f*cf(-3.08,1.975,0),0.26,0.05,11.72,warm)
        part("PlatformStep",f*cf(-2.7,1.81,-2.36),0.42,0.28,7,rail,Enum.Material.Concrete)
        part("Canopy",f*cf(-4.76,8.48,0),3.65,0.24,12.8,blue,metal)
        part("AwningLight",f*cf(-4.3,8.31,0),0.28,0.09,11.5,warm,neon)
        for _,k in {-1,1} do
            part("Column",f*cf(-5.84,5.16,k*5.45),0.19,6.44,0.22,teal,metal)
            part("Footing",f*cf(-4.5,-1.8,k*4.8),3,4.4,0.9,rail)
        end
        local panel=part("StationName",f*cf(-4.72,7.91,5.87),3.57,0.84,0.09,dark)
        sign(panel,"T1   "..name:upper(),pale,Enum.NormalId.Front)
        sign(panel,"T1   "..name:upper(),pale)
        part("Bench",f*cf(-5.32,2.88,0),1.4,0.2,5.4,wood,timber)
        part("BenchBack",f*cf(-5.99,3.54,0),0.16,1.36,5.4,wood,timber)
        for _,k in {-1,1} do part("Leg",f*cf(-5.32,2.37,2*k),1,0.87,0.24,dark,metal) end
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
            local lamp=part("Signal",pivot*cf(0,0.39,0),0.35,0.32,0.36,red,neon)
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
        local root=make(model,name,cf(0,0,0),w*scale,h*scale,d*scale,paint,metal)
        model.PrimaryPart=root
        local function add(id,pose,bw,bh,bd,color,mat)
            local piece=make(model,id,scaled(pose),bw*scale,bh*scale,bd*scale,color,mat)
            piece.Massless=true
            local sliding=(id=="Door" or id=="DoorGlass") and pose.Position.X<0
            local joint=Instance.new(if sliding then "Weld" else "WeldConstraint")
            if sliding then
                joint.C0=scaled(pose)
                table.insert(leaves,{weld=joint,base=scaled(pose),dir=math.sign(pose.Position.Z)})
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
        local function body(name,pose,w,h,d,color,material)
            local pos=seat*pose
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
            add("EntryRail",cf(k*1.79,1.42,side*1.17),0.065,1.91,0.06,warm,metal)
            add("Indicator",cf(k*1.835,1.1,side*4.96),0.04,0.15,0.3,warm,neon)
            for vent=1,3 do
                add("Vent",cf(k*1.83,0.48+vent*0.12,side*3.1),0.025,0.055,1.12,dark,metal)
            end
        end
        for _,side in {-1,1} do
            add("Skirt",cf(k*1.77,0.82,side*3.16),0.1,1.24,4.3,blue)
            add("Trim",cf(k*1.78,1.47,side*3.16),0.12,0.21,4.3,pale)
        end
        add("Eave",cf(k*1.77,3.39,0),0.1,0.28,10.62,pale)
        for _,z in {-5.24,-3.04,-1,1,3.04,5.24} do add("Pillar",cf(k*1.75,2.41,z),0.16,1.82,0.16,pale) end
        for _,z in {-4.14,-2,2,4.14} do
            add("Window",cf(k*1.74,2.405,z),0.04,1.66,1.92,glass,Enum.Material.Glass).Transparency=0.55
        end
        for _,side in {-1,1} do
            add("Headlight",cf(side*1.12,0.79,k*5.42),0.48,0.29,0.08,if k<0 then warm else red,neon)
            add("Door",cf(k*1.855,1.73,side*0.49),0.07,3.12,0.93,teal,metal)
            add("DoorGlass",cf(k*1.905,2.32,side*0.49),0.04,1.44,0.71,dark)
            add("Handrail",cf(k*1.48,1.87,side*1.1),0.067,3.19,0.067,warm,metal)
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
    local fleet={boat,tender,cutter}
    local lastOpen
    return function(t)
        local s,stop,waitTime=path.tram(t)
        -- Ориентацию вагона задаёт хорда между тележками, а не касательная в центре поворота.
        local cx,cz,fx,fz=path.chord(s)
        local cab=CFrame.lookAt(v(cx,2.23,cz)*scale,v(fx,2.23,fz)*scale)+elevated
        tram:PivotTo(cab)
        local amount=math.clamp(math.min(path.dwell-waitTime,waitTime)/0.64,0,1)
        if lastOpen~=amount then
            lastOpen=amount
            for _,leaf in leaves do
                leaf.weld.C0=leaf.base*cf(-0.05*amount*scale,0,leaf.dir*amount*amount*(3-2*amount)*scale)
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
            local x,z,lift,roll,pitch=path.boat(t,i)
            local nx,nz=path.boat(t+0.05,i)
            craft:PivotTo(CFrame.lookAt(v(x,path.water+lift,z),v(nx,path.water+lift,nz))*rot(pitch,0,roll)+origin)
        end
        return cab,stop,waitTime
    end
end
return Transit
