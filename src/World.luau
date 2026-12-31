-- Персональная панорама. Только один район и один комплект транспорта на клиент.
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
    for a=1,44 do
        mats[a],fill[a]={},{}
        for b=1,18 do mats[a][b],fill[a][b]={},{} end
        local x=a*4-90
        for c=1,22 do
            local z=90-c*4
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
            h*=math.clamp(z/12,0,1)
            local snowLine=36+7*math.noise(x/11,z/8,0.8)+gully*6
            for b=1,18 do
                local y=b*4-8
                local coverage=math.clamp((h-y)/4,0,1)
                mats[a][b][c]=if coverage==0 then Enum.Material.Air elseif y>snowLine then snow
                    elseif y<9 and gully<0.7 then Enum.Material.Grass elseif gully>0.52 then slate else rock
                fill[a][b][c]=coverage
            end
        end
    end
    terrain:WriteVoxels(Region3.new(origin+v(-88,-4,-168),origin+v(88,68,-80)),4,mats,fill)
end
function World.new(spawn,path,transit,lighting,terrain)
    local origin=spawn-v(0,0.05,3)
    local city=Instance.new("Model")
    city.Name="Tsyuriz"
    local function part(name,pose,w,h,d,color,mat,kind)
        return make(city,name,pose+origin,w,h,d,color,mat,kind)
    end
    terrain.WaterColor=rgb(34,78,92)
    terrain.WaterTransparency=0.6
    terrain.WaterReflectance=0.8
    terrain.WaterWaveSize=0.2
    terrain.WaterWaveSpeed=10
    terrain:FillBlock(cf(origin+v(0,-4,-28)),v(240,8,24),Enum.Material.Water)
    part("Quay",cf(0,-1.7,-14.5),238,4.4,3.2,stone,Enum.Material.Cobblestone)
    part("OldTown",cf(0,-2.36,-94),240,5.75,108,stone,Enum.Material.Concrete)
    part("Embankment",cf(0,-1.65,-40.22),240,4.82,0.69,stone,brick)
    -- С обратной ветки виден берег за гаражом и дальний край озера.
    part("Lawn",cf(0,-2.62,33),240,5.08,92,rgb(81,136,97),Enum.Material.Grass)
    for _,side in {-1,1} do
        part("Shore",cf(121*side,-2,-27),6,5.16,28,stone,Enum.Material.Rock)
        for n=1,14 do
            local hill=part("Hills",cf(side*(120+4*math.cos(n)),-2,n*16-159),31,42+18*math.sin(n*1.7),39,rgb(65,118,98),Enum.Material.Grass)
            hill.Shape=Enum.PartType.Ball
        end
    end
    for n=-3,3 do
        part("Hills",cf(n*21,-1,65+4*math.cos(n)),39,42+13*math.cos(n*4),41,rgb(71,122,103),Enum.Material.Grass).Shape=Enum.PartType.Ball
    end
    mountains(origin+v(0,0,-60),terrain)
    local windows,emitters={},{}
    local distant=Instance.new("Model")
    distant.Name="GardenDistrict"
    distant.Parent=city
    local paints={rgb(222,181,134),rgb(180,113,88),rgb(209,193,166),rgb(187,157,126)}
    local roofs={rgb(139,60,48),rgb(86,109,119),rgb(160,95,65),rgb(97,76,77),rgb(52,112,112)}
    local names={"LINDEN","CAFÉ","WERK","BROT","UFER","MARKT","POST","HAUS"}
    local function house(x,z,j)
        local h=7.6+(j*7)%5
        local y=h+0.56
        local w=6.52
        local paint=paints[1+j%4]
        local roof=roofs[1+j%5]
        part("BrickHouse",cf(x,h/2+0.56,z),w,h,6,paint,brick)
        local rise=1.94+(j%3)*0.22
        local slope=math.atan(rise/(w/2))
        local len=math.sqrt(rise^2+(w/2)^2)
        for _,side in {-1,1} do
            -- Сплошной треугольный фронтон и скат от общего конька, свес 0,38.
            part("Gable",cf(x+side*w/4,y+rise/2,z)*rot(0,-side*pi/2,0),6,rise,w/2,paint,brick,"WedgePart")
            local basis=cf(x,y+rise,z)*rot(0,0,-side*slope)
            local span=len+0.38
            part("TileRoof",basis*cf(side*span/2,0.065,0),span+0.07,0.15,6.64,roof,Enum.Material.Brick)
            for n=1,4 do
                part("TileCourse",basis*cf(side*(span-0.09)*n/4,0.154,0),0.105,0.09,6.65,roof,Enum.Material.Slate)
            end
        end
        part("RidgeCap",cf(x,y+rise+0.095,z),0.25,0.23,6.67,roof,Enum.Material.Slate)
        for level=1,math.floor((h-2.4)/2.35) do
            for _,side in {-1,1} do
                local win=part("Window",cf(x+side*1.47,2.4+level*2.35,z+3.035),1.6,1.42,0.085,navy)
                if (level+side+j)%3~=0 then table.insert(windows,win) end
                part("Mullion",cf(x+side*1.47,2.4+level*2.35,z+3.09),0.09,1.44,0.06,cream)
            end
        end
        part("Door",cf(x,1.97,z+3.06),1.56,2.82,0.15,dark)
        sign(part("ShopSign",cf(x,3.74,z+3.18),3.12,0.67,0.24,teal,metal),names[1+j%#names],cream)
        local top=y+rise+1.25
        part("Chimney",cf(x-1.6,top-1.5,z),0.88,3,0.87,paint,brick)
        part("FlueCap",cf(x-1.6,top,z),1.02,0.17,1.01,dark)
        local vent=part("SmokeOrigin",cf(x-1.6,top+0.16,z),0.33,0.1,0.33,cream)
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
        table.insert(emitters,smoke)
    end
    -- Под обе ветви пути зарезервированы коридоры по x=8 и x=28.
    local function safe(x,half)
        return math.abs(x-8)>half+2.7 and math.abs(x-28)>half+2.7
    end
    for j=-8,8 do
        local x=j*6.92
        if j~=-1 and j~=2 and j~=5 and safe(x,3.75) then house(x,-45.7-(j%2)*0.52,j) end
    end
    local oldCity=city
    city=distant
    for j=0,6 do
        house(-23-j*7.7,-88-(j%2)*2,j+3)
        house(54+j*7.7,-110,j)
    end
    for _,x in {-13,44} do
        part("Avenue",cf(x,0.59,-96),5.2,0.18,68,dark,Enum.Material.Asphalt)
        for n=1,14 do
            local z=-60-n*5
            part("LaneMark",cf(x,0.69,z),0.14,0.02,2.4,cream)
            if n%2==0 then
                local post=x-math.sign(x)*3.25
                part("LampPost",cf(post,3.47,z),0.17,5.9,0.17,dark,metal)
                table.insert(windows,part("StreetLamp",cf(post,6.58,z),0.61,0.32,0.61,navy))
            end
            part("ParkTree",cf(x+math.sign(x)*4,2.64,z),0.49,4.25,0.49,dark,Enum.Material.Wood)
            part("ParkCrown",cf(x+math.sign(x)*4,5.09,z),3.7,3.8,3.65,rgb(51,109+n*2,76),Enum.Material.Grass).Shape=Enum.PartType.Ball
        end
    end
    city=oldCity
    for x=-54,54,6 do
        if not safe(x,1.6) then continue end
        part("Trunk",cf(x,2.17,-40.94),0.51,3.3,0.52,rgb(106,81,57),Enum.Material.Wood)
        part("Linden",cf(x,4.35,-40.94),3.1,3.95,2.58,rgb(70,136,92),Enum.Material.Grass).Shape=Enum.PartType.Ball
        part("Lantern",cf(x+0.62,3.2,-40.55),0.19,0.63,0.18,gold,neon)
    end
    part("Abbey",cf(-6.9,5.13,-46),6.42,9.17,7,cream,brick)
    part("Arch",cf(-6.9,2.25,-42.41),1.81,3.4,0.2,dark)
    part("RoseWindow",cf(-6.9,6.2,-42.42)*rot(0,pi/2,0),0.26,3,3,navy).Shape=Enum.PartType.Cylinder
    for n=1,3 do part("Rosette",cf(-6.9,6.2,-42.23)*rot(0,0,n*pi/3),0.11,3,0.1,cream) end
    for _,x in {-8.5,-5.3} do
        part("OldTower",cf(x,8.52,-46),2.95,16,3.4,cream,brick)
        for _,dx in {-0.62,0.62} do part("Belfry",cf(x+dx,13.3,-44.22),0.6,2.24,0.15,dark) end
        part("Cupola",cf(x,16.9,-46),3.1,3.8,3.67,teal,metal).Shape=Enum.PartType.Ball
        part("Spire",cf(x,19.1,-46),0.16,1.6,0.16,dark,metal)
    end
    part("ClockTower",cf(14,9.05,-46),4.72,17,4.6,cream,brick)
    for _,k in {-1,1} do
        part("ClockRoof",cf(14+1.35*k,20.23,-46)*rot(0,-k*pi/2,0),5.36,5.42,2.7,teal,Enum.Material.Slate,"WedgePart")
    end
    local dial=cf(14,14.2,-43.62)
    for _,layer in {{0,4.14,dark},{0.1,3.78,cream}} do
        part("Dial",dial*cf(0,0,layer[1])*rot(0,pi/2,0),0.15,layer[2],layer[2],layer[3],Enum.Material.SmoothPlastic).Shape=Enum.PartType.Cylinder
    end
    for n=0,11 do part("TickMark",dial*rot(0,0,n*pi/6)*cf(0,1.65,0.204),0.09,0.24,0.05,dark) end
    part("ClockPin",dial*cf(0,0,0.39)*rot(0,pi/2,0),0.07,0.31,0.31,teal).Shape=Enum.PartType.Cylinder
    local hour=part("HourHand",dial,0.24,1.12,0.07,rgb(19,31,43))
    local minute=part("MinuteHand",dial,0.16,1.61,0.05,rgb(23,39,52))
    local travel=transit.new(city,origin,path,function(group,id,pose,w,h,d,c,mat)
        return make(group,id,pose+origin,w,h,d,c,mat)
    end,sign)
    local function quality(eco)
        distant.Parent=if eco then nil else city
        for _,smoke in emitters do smoke.Enabled=not eco end
        terrain.WaterReflectance=if eco then 0.15 else 0.8
        lighting.GlobalShadows=not eco
    end
    local night,lastLight
    local function tick(time,shift)
        local minutes=path.minutes(time,shift)
        local daylight=math.clamp(0.55+math.cos((minutes-720)*pi/720)*2.1,0,1)
        if not lastLight or math.abs(minutes-lastLight)>0.2 or (minutes%1==0 and minutes~=lastLight) then
            lastLight=minutes
            lighting.ClockTime=minutes/60
            lighting.Brightness=0.76+daylight*0.76
            lighting.Ambient=rgb(66,78,111):Lerp(rgb(83,92,102),daylight)
            lighting.OutdoorAmbient=rgb(49,62,97):Lerp(rgb(109,121,133),daylight)
        end
        if night~=(daylight<0.44) then
            night=daylight<0.44
            for _,win in windows do
                win.Color=if night then gold else navy
                win.Material=if night then neon else Enum.Material.SmoothPlastic
            end
        end
        hour.CFrame=dial*rot(0,0,-minutes*pi/360)*cf(0,0.51,0.255)+origin
        minute.CFrame=dial*rot(0,0,-minutes*pi/30)*cf(0,0.74,0.329)+origin
        return travel(time)
    end
    tick(0,0)
    city.Parent=workspace
    return tick,quality
end
return World
