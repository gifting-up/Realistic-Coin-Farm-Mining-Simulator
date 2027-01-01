-- Персональная панорама. Только один район и один комплект транспорта на клиент.
local CityLayout=require(script.Parent:WaitForChild("CityLayout"))
local World={}
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local stone,cream,dark,teal=rgb(153,154,143),rgb(235,219,179),rgb(42,59,76),rgb(61,131,136)
local gold,navy=rgb(255,215,132),rgb(57,95,119)
local brick,metal,neon=Enum.Material.Brick,Enum.Material.Metal,Enum.Material.Neon
local pi=math.pi
local function make(owner,name,pose,w,h,d,color,mat,kind)
    local p=Instance.new(kind or "Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=false
    p.CanTouch=false
    p.CanQuery=false
    p.CastShadow=false
    p.Size=v(w,h,d)
    p.CFrame=pose
    p.Color=color
    p.Material=mat or Enum.Material.SmoothPlastic
    p.Parent=owner
    return p
end
local function sign(b,caption,color,side)
    local surface=Instance.new("SurfaceGui")
    surface.Face=side or Enum.NormalId.Back
    surface.PixelsPerStud=45
    surface.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
    surface.LightInfluence=0.1
    surface.MaxDistance=105
    surface.Parent=b
    local text=Instance.new("TextLabel")
    text.Size=UDim2.fromScale(1,1)
    text.TextScaled=true
    text.BackgroundTransparency=1
    text.TextColor3=color
    text.Font=Enum.Font.GothamBold
    text.Text=caption
    text.Parent=surface
end
-- Сетка 4 stud. Крутые борта, эрозионные ложбины и высотные пояса.
-- Записываем только удалённый участок за городом, не затрагивая рельсы и озеро.
local function mountains(origin,terrain)
    local rock,slate,snow=Enum.Material.Rock,Enum.Material.Slate,Enum.Material.Snow
    local peaks={{-82,34,25},{-57,53,22},{-38,28,30},{-18,44,21},
        {2,32,28},{20,57,26},{39,31,24},{56,45,19},{76,38,28}}
    local mats,fill={},{}
    for a=1,88 do
        mats[a],fill[a]={},{}
        for b=1,30 do mats[a][b],fill[a][b]={},{} end
        local x=a*2-89
        for c=1,32 do
            local z=89.375-c*2.75
            local n=math.noise(x/20,z/14,0.73)
            local warp=x+4*n
            local spine=z-45+7*math.sin(x/17)+6*n
            local peak=0
            for _,p in peaks do
                local slope=if warp<p[1] then 1.23 else 0.81
                local dx=(warp-p[1])*slope/p[3]
                local dz=spine/(if spine<0 then 52 else 41)
                peak=math.max(peak,p[2]*(1-math.sqrt(dx*dx+dz*dz)))
            end
            local gully=1-math.min(1,math.abs(math.noise(warp/8,z/32,0.4))*4.2)
            local ledge=math.clamp((z-19+5*n)*1.6,0,9)
            local h=math.max(2,peak+ledge+8*n+5*math.noise(x/7,z/7,2.1)-gully*7)
            h*=1.74*math.clamp(z/12,0,1)
            local snowLine=63+12*math.noise(x/11,z/8,0.8)+gully*6
            for b=1,30 do
                local y=b*4-8
                local coverage=math.clamp((h-y)/4,0,1)
                mats[a][b][c]=if coverage==0 then Enum.Material.Air elseif y>snowLine then snow
                    elseif y<9 and gully<0.7 then Enum.Material.Grass elseif gully>0.52 then slate else rock
                fill[a][b][c]=coverage
            end
        end
    end
    terrain:WriteVoxels(Region3.new(origin+v(-176,-4,-508),origin+v(176,116,-380)),4,mats,fill)
end
-- Сборочные образцы в витринах TechShop. Мелкие детали отключаются вместе с дальними окнами.
local function techDisplay(city,origin,detailGroup)
    local site=CityLayout.shops.market
    local x,z=site.center.x,site.center.z
    local nearby=detailGroup(x,z)
    local graphite,silver,inside=rgb(72,73,78),rgb(199,198,181),rgb(29,31,37)
    local board,copper,blue=rgb(59,139,92),rgb(230,178,101),rgb(39,112,190)
    local ivory,led=rgb(245,237,211),rgb(122,221,169)
    local function box(id,dx,y,dz,w,h,d,c,mat,near)
        return make(if near then nearby else city,"Exhibit"..id,cf(x+dx,y,z+dz)+origin,w,h,d,c,mat)
    end
    local function fan(dx,y,dz,r)
        box("FanShroud",dx,y,dz,r*2,r*2,0.12,inside,metal)
        for i=0,5 do
            local angle=i*pi/3
            local p=cf(x+dx,y,z+dz+0.094)*rot(0,0,angle)*cf(0,r*0.52,0)*rot(0,0,0.34)
            make(nearby,"ExhibitBlade",p+origin,r*0.38,r*0.79,0.055,ivory)
        end
        local hub=box("FanHub",dx,y,dz+0.15,0.08,r*0.56,r*0.56,silver,metal)
        hub.Shape=Enum.PartType.Cylinder
        hub.Orientation=v(0,90,0)
    end
    -- Снятая стенка открывает плату, крепёж и разводку.
    local at=-8
    for _,k in {-1,1} do
        box("CaseSide",at+1.86*k,4.64,2,0.15,4.1,2.52,graphite,metal)
        box("CaseFrame",at,4.64+1.98*k,2,3.58,0.14,2.52,graphite,metal)
    end
    box("CaseBack",at,4.64,0.8,3.58,3.82,0.12,graphite,metal)
    box("Board",at-0.42,5.04,0.97,2.46,2.31,0.14,board,Enum.Material.SmoothPlastic)
    box("CPUSocket",at-0.82,5.31,1.1,0.83,0.87,0.12,ivory)
    box("CPU",at-0.82,5.31,1.21,0.63,0.65,0.11,silver,metal)
    box("PCIe",at-0.52,4.39,1.16,1.93,0.15,0.26,ivory)
    box("GPU",at-0.51,4.13,1.9,2.07,0.34,1.51,inside,metal)
    box("CardEdge",at-0.51,4.32,1.91,2.14,0.06,1.62,board)
    box("Power",at-0.76,3.27,1.83,2.03,0.92,1.87,silver,metal)
    fan(at+1.23,5.39,2.2,0.51)
    for i=0,1 do
        box("DIMM",at+0.02+i*0.35,5.38,1.36,0.15,1.33,0.61,if i==0 then dark else inside,metal)
        for _,k in {-1,1} do
            box("Latch",at+0.02+i*0.35,5.38+k*0.68,1.49,0.2,0.12,0.32,ivory,nil,true)
            box("Fastener",at-0.42+k*1.14,4+i*2.08,1.08,0.08,0.08,0.07,copper,metal,true)
        end
    end
    for i=0,4 do
        box("Trace",at-0.79,5.86+i*0.056,1.05,1.07,0.023,0.025,copper,metal,true)
        box("PowerVent",at-1.42+i*0.17,3.27,2.781,0.08,0.56,0.036,inside,nil,true)
        box("TopVent",at+0.6+i*0.21,6.703,2,0.12,0.026,1.79,inside,nil,true)
    end
    -- Второй постамент показывает стоечное оборудование и сетевой коммутатор.
    at=8
    box("Cabinet",at,4.79,2,3.82,4.4,2.71,graphite,metal)
    for _,k in {-1,1} do box("Upright",at+k*1.79,4.79,3.41,0.16,4.29,0.12,silver,metal) end
    for row=1,3 do
        local y=2.92+row*0.89
        box("Server",at,y,3.43,3.28,0.82,0.16,inside,metal)
        fan(at+1.14,y,3.51,0.34)
        for i=0,3 do
            local bay=at-1.27+i*0.53
            box("Drive",bay,y,3.57,0.47,0.67,0.12,graphite,metal)
            box("DriveGrip",bay,y-0.14,3.654,0.34,0.095,0.06,silver,metal,true)
            box("DriveLight",bay,y+0.17,3.645,0.13,0.08,0.04,if i==3 then copper else led,neon,true)
        end
    end
    box("Switch",at,6.45,3.46,3.28,0.68,0.21,inside,metal)
    for i=0,7 do
        local dx=at-1.365+0.39*i
        box("Ethernet",dx,6.42,3.593,0.32,0.31,0.065,blue,metal)
        box("Socket",dx,6.42,3.635,0.25,0.21,0.048,inside,nil,true)
        box("Link",dx,6.66,3.593,0.13,0.057,0.06,led,neon,true)
    end
    for i=0,13 do box("Perforation",at-1.43+i*0.22,3.02,3.378,0.095,0.42,0.05,inside,nil,true) end
end

local activeCity
function World.new(spawn,path,transit,lighting,terrain,initialTime,initialShift)
    local origin=spawn-v(0,0.05,3)
    local city=Instance.new("Model")
    city.Name="Tsyuriz"
    local k,shift=1,v(0,0,0)
    local function part(name,pose,w,h,d,color,mat,kind)
        return make(city,name,pose+pose.Position*(k-1)+shift+origin,w*k,h*k,d*k,color,mat,kind)
    end
    terrain.WaterColor=rgb(34,78,92)
    terrain.WaterTransparency=0.6
    terrain.WaterReflectance=0.8
    terrain.WaterWaveSize=0.2
    terrain.WaterWaveSpeed=10
    -- Берега и мосты находятся на сервере, дальние склоны видит только владелец.
    for _,side in {-1,1} do
        part("Shore",cf(194*side,-4,-56),6,9,49,stone,Enum.Material.Rock)
        for n=1,18 do
            local hill=part("Hills",cf(side*(222+4*math.cos(n)),-4,n*28-402),51,77+27*math.sin(n*1.7),54,rgb(65,118,98),Enum.Material.Grass)
            hill.Shape=Enum.PartType.Ball
        end
    end
    for n=-5,5 do
        part("Hills",cf(n*39,-2,137+4*math.cos(n)),58,69+21*math.cos(n*4),59,rgb(71,122,103),Enum.Material.Grass).Shape=Enum.PartType.Ball
    end
    mountains(origin,terrain)
    local windows={}
    local distant=Instance.new("Model")
    distant.Name="GardenDistrict"
    distant.Parent=city
    local paints={rgb(222,181,134),rgb(180,113,88),rgb(209,193,166),rgb(187,157,126)}
    local roofs={rgb(139,60,48),rgb(86,109,119),rgb(160,95,65),rgb(97,76,77),rgb(52,112,112)}
    local details={}
    local function detailGroup(x,z)
        local extra=Instance.new("Model")
        extra.Name="NearDetails"
        extra.Parent=distant
        table.insert(details,{group=extra,x=x,z=z})
        return extra
    end
    techDisplay(city,origin,detailGroup)
    local function house(site,j)
        local w,h,d=site.size.x,site.size.y,site.size.z
        local x,z=site.center.x,site.center.z
        local base=cf(x,0,z)*rot(0,site.yaw,0)
        local extra=detailGroup(x,z)
        local function trim(name,pose,sx,sy,sz,c,m)
            return make(extra,name,base*pose+origin,sx,sy,sz,c,m)
        end
        local paint,roof=paints[1+j%4],roofs[1+j%5]
        part("BrickHouse",base*cf(0,h/2,0),w,h,d,paint,brick)
        local rise=3.7+(j%3)*0.34
        local slope=math.atan(rise/(w/2))
        local len=math.sqrt(rise^2+(w/2)^2)
        for _,side in {-1,1} do
            part("Gable",base*cf(side*w/4,h+rise/2,0)*rot(0,-side*pi/2,0),d,rise,w/2,paint,brick,"WedgePart")
            local basis=cf(0,h+rise,0)*rot(0,0,-side*slope)
            local span=len+0.52
            part("TileRoof",base*basis*cf(side*span/2,0.12,0),span,0.24,d+1,roof,brick)
            for n=1,3 do
                trim("TileCourse",basis*cf(side*span*n/3.2,0.294,0),0.17,0.11,d+1.02,roof,Enum.Material.Slate)
            end
        end
        part("RidgeCap",base*cf(0,h+rise+0.15,0),0.48,0.46,d+1.06,roof,Enum.Material.Slate)
        for level=1,math.round(h/10.8)-1 do
            local y=5.4+level*10.8
            for _,side in {-1,1} do
                local win=part("Window",base*cf(side*2.85,y,d/2+0.063),3.12,4.52,0.136,navy)
                if (level+side+j)%3~=0 then table.insert(windows,win) end
                trim("Mullion",cf(side*2.85,y,d/2+0.182),0.17,4.54,0.102,cream)
                trim("WindowBox",cf(side*2.85,y-2.45,d/2+0.19),3.48,0.38,0.5,cream)
            end
        end
        part("Door",base*cf(0,4.2,d/2+0.08),5.14,8.4,0.18,dark)
        local sconce=part("Sconce",base*cf(3.83,6.51,d/2+0.27),0.71,1.08,0.62,navy)
        table.insert(windows,sconce)
        if j%3==0 then
            local glow=Instance.new("PointLight")
            glow.Color=gold
            glow.Range=15
            glow.Brightness=0.64
            glow.Parent=sconce
            table.insert(details,{lamp=glow,x=x,z=z})
        end
        local top=h+rise+2.25
        part("Chimney",base*cf(-2.87,top-2.75,0),1.58,5.5,1.56,paint,brick)
        part("FlueCap",base*cf(-2.87,top,0),1.84,0.31,1.82,dark)
        local vent=part("SmokeOrigin",base*cf(-2.87,top+0.26,0),0.58,0.18,0.58,cream)
        vent.Transparency=1
        local smoke=Instance.new("ParticleEmitter")
        smoke.Name="WhiteSmoke"
        smoke.Texture="rbxasset://textures/particles/smoke_main.dds"
        smoke.Color=ColorSequence.new(rgb(255,255,255))
        smoke.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.53),NumberSequenceKeypoint.new(1,1)})
        smoke.Size=NumberSequence.new(0.66,2.85)
        smoke.Rate=2
        smoke.Lifetime=NumberRange.new(2.1,3.5)
        smoke.Speed=NumberRange.new(1.6,2.2)
        smoke.EmissionDirection=Enum.NormalId.Top
        smoke.SpreadAngle=Vector2.new(5,5)
        smoke.Acceleration=v(0.18,0.4,0)
        smoke.Parent=vent
        table.insert(details,{smoke=smoke,x=x,z=z})
    end
    for j,site in CityLayout.houses do house(site,j) end
    -- Корни и коллизии на сервере. Здесь — крона и детали около камеры.
    for _,t in CityLayout.trees do
        local x,y,z=CityLayout.trunk(t)
        local base=cf(x,y,z)*rot(0,t.angle,0)
        local extra=detailGroup(x,z)
        local hue=t.seed%27
        local color=if t.kind=="fir" then rgb(40,102+hue,88)
            elseif t.kind=="birch" then rgb(109,139+hue,72) else rgb(64,114+hue,68)
        local radius=t.height*0.83
        local function leaf(pose,w,h,d,near)
            local owner=if near then extra else city
            local c=if near then color:Lerp(gold,0.09) else color
            local p=make(owner,"Crown_"..t.kind,base*pose+origin,w,h,d,c,Enum.Material.Grass)
            p.Shape=Enum.PartType.Ball
        end
        if t.kind=="fir" then
            for i=0,3 do
                local scale=radius*(1-i*0.18)
                leaf(cf(0,-1.8+i*1.94,0),scale,3.8,scale*0.94,i==1)
            end
        else
            local white=t.kind=="birch"
            leaf(cf(0,1.25,0),radius*0.76,if white then 6.7 else 5.3,radius*0.77)
            for n=0,2 do
                local arm=rot(0,2*n*math.pi/3,0)*cf(1,-0.23+n*0.46,0)
                local limb=arm*rot(0,0,-0.91)
                make(extra,"Bough",base*limb+origin,0.3,3.24,0.31,if white then cream else dark,Enum.Material.Wood)
                local height=if white then 4.9 else 4.28
                leaf(arm*cf(1.05,if white then -0.62 else 0.9,0),if white then 2.45 else 4.31,height,3.27,true)
            end
        end
    end
    k=path.townScale
    shift=v(-17.2,-0.56*k,-19.2)
    local function landmark(name,site)
        local size=site.size
        make(city,name,cf(site.center.x,size.y/2,site.center.z)+origin,size.x,size.y,size.z,cream,brick)
    end
    landmark("Abbey",CityLayout.abbey)
    part("Arch",cf(-6.9,2.87,-42.41),2.95,4.62,0.2,dark)
    part("RoseWindow",cf(-6.9,7.1,-42.42)*rot(0,pi/2,0),0.26,3,3,navy).Shape=Enum.PartType.Cylinder
    for n=1,3 do part("Rosette",cf(-6.9,7.1,-42.23)*rot(0,0,n*pi/3),0.11,3,0.1,cream) end
    for _,x in {-8.5,-5.3} do
        part("OldTower",cf(x,8.52,-46),2.95,16,3.4,cream,brick)
        for _,dx in {-0.62,0.62} do part("Belfry",cf(x+dx,13.3,-44.22),0.6,2.24,0.15,dark) end
        part("Cupola",cf(x,16.9,-46),3.1,3.8,3.67,teal,metal).Shape=Enum.PartType.Ball
        part("Spire",cf(x,19.1,-46),0.16,1.6,0.16,dark,metal)
    end
    landmark("ClockTower",CityLayout.tower)
    for _,side in {-1,1} do
        part("ClockRoof",cf(14+1.35*side,20.23,-46)*rot(0,-side*pi/2,0),5.36,5.42,2.7,teal,Enum.Material.Slate,"WedgePart")
    end
    local dial=cf(14,14.2,-43.62)
    for _,layer in {{0,4.14,dark},{0.1,3.78,cream}} do
        part("Dial",dial*cf(0,0,layer[1])*rot(0,pi/2,0),0.15,layer[2],layer[2],layer[3],Enum.Material.SmoothPlastic).Shape=Enum.PartType.Cylinder
    end
    for n=0,11 do part("TickMark",dial*rot(0,0,n*pi/6)*cf(0,1.65,0.204),0.09,0.24,0.05,dark) end
    part("ClockPin",dial*cf(0,0,0.39)*rot(0,pi/2,0),0.07,0.31,0.31,teal).Shape=Enum.PartType.Cylinder
    local hour=part("HourHand",dial,0.24,1.12,0.07,rgb(19,31,43))
    local minute=part("MinuteHand",dial,0.16,1.61,0.05,rgb(23,39,52))
    local travel=transit.new(city,origin,path,function(group,id,pose,w,h,d,c,mat,kind)
        return make(group,id,pose+origin,w,h,d,c,mat,kind)
    end,sign)
    local economy,night,lastLight=false,nil,nil
    local detailFrame,cursor=0,1
    local function updateDetails(limit)
        local cam=workspace.CurrentCamera
        local pos=cam and cam.CFrame and cam.CFrame.Position
        for _=1,limit do
            local item=details[cursor]
            local far=pos and ((pos.X-origin.X-item.x)^2+(pos.Z-origin.Z-item.z)^2>145^2)
            if item.group then
                local target=if far then nil else distant
                if item.group.Parent~=target then item.group.Parent=target end
            elseif item.smoke then
                item.smoke.Enabled=not economy and not far
            elseif item.lamp then
                item.lamp.Enabled=night==true and not economy and not far
            end
            cursor=cursor%#details+1
        end
    end
    local function quality(eco)
        economy=eco
        distant.Parent=if eco then nil else city
        updateDetails(#details)
        terrain.WaterReflectance=if eco then 0.15 else 0.8
        lighting.GlobalShadows=not eco
    end
    local lastDark=false
    local function tick(time,clockShift,demoTime,lights,position)
        if city~=activeCity then return end
        local minutes=path.minutes(time,clockShift)
        local daylight=math.clamp(0.55+math.cos((minutes-720)*pi/720)*2.1,0,1)
        local room=position and CityLayout.roomAt(position-origin)
        local dark=if room and lights then lights[room]==false else false
        if lastDark~=dark or not lastLight or math.abs(minutes-lastLight)>0.2 or (minutes%1==0 and minutes~=lastLight) then
            lastDark,lastLight=dark,minutes
            lighting.ClockTime=minutes/60
            lighting.Brightness=if dark then 0.35 else 1.02+daylight*1.02
            lighting.ExposureCompensation=if dark then -0.75 else 0.08-daylight*0.04
            lighting.Ambient=if dark then rgb(18,23,34) else rgb(82,93,123):Lerp(rgb(109,116,132),daylight)
            lighting.OutdoorAmbient=if dark then rgb(37,44,58) else rgb(81,93,122):Lerp(rgb(139,149,164),daylight)
        end
        if night~=(daylight<0.44) then
            night=daylight<0.44
            for _,win in windows do
                win.Color=if night then gold else navy
                win.Material=if night then neon else Enum.Material.SmoothPlastic
            end
        end
        detailFrame+=1
        if detailFrame%6==0 then updateDetails(10) end
        local function hand(angle,y,z)
            local p=dial*rot(0,0,angle)*cf(0,y,z)
            return p+p.Position*(k-1)+shift+origin
        end
        hour.CFrame=hand(-minutes*pi/360,0.51,0.255)
        minute.CFrame=hand(-minutes*pi/30,0.74,0.329)
        return travel(demoTime or time)
    end
    -- Один город на клиенте даже при смене слота. Первая пакетная расстановка
    -- выполняется в Workspace и сразу учитывает время загруженного профиля.
    if activeCity then activeCity:Destroy() end
    activeCity=city
    city.Parent=workspace
    tick(initialTime or 0,initialShift or 0)
    updateDetails(#details)
    return tick,quality
end
return World
