-- Аппроксимация преобразований Roblox для проверки геометрии и маршрутов вне Studio.
local matrix={}
local function apply(m,p)
    local f=m.r
    return v(f[1]*p.X+f[2]*p.Y+f[3]*p.Z,f[4]*p.X+f[5]*p.Y+f[6]*p.Z,f[7]*p.X+f[8]*p.Y+f[9]*p.Z)
end
local function pose(p,r)
    return setmetatable({Position=p,r=r or {1,0,0,0,1,0,0,0,1}},matrix)
end
matrix.__mul=function(m,n)
    local out={}
    for i=0,2 do
        for j=1,3 do
            local x=0
            for k=1,3 do x+=m.r[3*i+k]*n.r[(k-1)*3+j] end
            out[3*i+j]=x
        end
    end
    return pose(m.Position+apply(m,n.Position),out)
end
function matrix:ToObjectSpace(other)
    local f=self.r
    local inverse=pose(Vector3.zero,{f[1],f[4],f[7],f[2],f[5],f[8],f[3],f[6],f[9]})
    return inverse*pose(other.Position-self.Position,other.r)
end
function matrix:Inverse()
    return self:ToObjectSpace(pose(Vector3.zero))
end
matrix.__index=matrix
matrix.__add=function(m,p) return pose(m.Position+p,m.r) end
CFrame.new=function(x,y,z) return pose(if type(x)=="table" then x else v(x,y,z)) end
CFrame.Angles=function(x,y,z)
    local c,s=math.cos,math.sin
    return pose(Vector3.zero,{1,0,0,0,c(x),-s(x),0,s(x),c(x)})
        *pose(Vector3.zero,{c(y),0,s(y),0,1,0,-s(y),0,c(y)})
        *pose(Vector3.zero,{c(z),-s(z),0,s(z),c(z),0,0,0,1})
end
CFrame.lookAt=function(a,b)
    local d=b-a
    local pitch=math.atan2(d.Y,math.sqrt(d.X*d.X+d.Z*d.Z))
    return pose(a)*CFrame.Angles(0,math.atan2(-d.X,-d.Z),0)*CFrame.Angles(pitch,0,0)
end
local Region3={new=table.pack}
local NumberRange,NumberSequence,NumberSequenceKeypoint={new=table.pack},{new=table.pack},{new=table.pack}
local new=Instance.new
function Instance.new(class,parent)
    local p=new(class,parent)
    if class=="Model" then p.PivotTo=function(self,m) self.pivot=m end end
    return p
end
-- В тесте нет активных WeldConstraint или физического решателя Roblox.
-- BulkMoveTo применяет переданные клиентом абсолютные позы без вычисления смещений.
function workspace:BulkMoveTo(parts,frames,mode)
    assert(#parts==#frames and mode==Enum.BulkMoveMode.FireCFrameChanged)
    for i,part in parts do
        assert(part.Anchored and not part.CanCollide)
        part.CFrame=frames[i]
    end
end
-- WORLD_SOURCE
local lighting={}
local terrain={FillBlock=function(self,at,size,mat) self.water={at.Position,size,mat} end}
local materialCounts={}
function terrain:WriteVoxels(region,step,mats,fill)
    local size=region[2]-region[1]
    assert(step==4 and region[2].Z<=-80 and #mats==size.X/step)
    for x,column in mats do
        assert(#column==size.Y/step)
        for y,row in column do
            assert(#row==size.Z/step)
            for z,m in row do
                local amount=fill[x][y][z]
                assert(amount>=0 and amount<=1 and (m=="Air")== (amount==0))
                materialCounts[m]=(materialCounts[m] or 0)+1
            end
        end
    end
end
local tick,quality=World.new(v(180,0.05,3),Route,Transit,lighting,terrain)
-- Первая версия перемещала в тесте только PrimaryPart. Проверяем каждую
-- жёсткую деталь, включая тех, кто находится в подмодели водителя.
local function verifyAssembly()
    local rigid={}
    for _,part in items do
        if part.ClassName~="Part" and part.ClassName~="WedgePart" then continue end
        local model=part.Parent
        if model.Name=="Driver" then model=model.Parent end
        if not model.PrimaryPart or model.PrimaryPart==part then continue end
        local root=model.PrimaryPart
        local frame=root.CFrame:ToObjectSpace(part.CFrame)
        if part.Name:sub(1,4)=="Door" then continue end
        table.insert(rigid,{part=part,root=root,frame=frame})
    end
    for _,t in {0.32,1,39,49,139,145,263,301,317,324,324,4560.5,0} do
        tick(t,0)
        for _,check in rigid do
            local actual=check.root.CFrame:ToObjectSpace(check.part.CFrame)
            local label=check.root.Name.."/"..check.part.Name.." t="..t
            assert((actual.Position-check.frame.Position).Magnitude<0.001,label)
            for i=1,9 do assert(math.abs(actual.r[i]-check.frame.r[i])<0.0001,label) end
        end
    end
    assert(#rigid>250)
    print("Fixed offsets",#rigid)
end
verifyAssembly()
assert(not terrain.water,"Воду создаёт только сервер при инициализации участка")
assert(terrain.WaterColor[1]==34 and terrain.WaterColor[2]==78 and terrain.WaterColor[3]==92)
assert(terrain.WaterWaveSize==0.2 and terrain.WaterWaveSpeed==10 and terrain.WaterTransparency==0.6 and terrain.WaterReflectance==0.8)
assert(#find("Name","Tram")==1 and #find("Name","Launch")==1 and #find("Name","Wheel")==8)
assert(#find("Name","PassengerSeat")==8 and #find("Name","Pantograph")==4)
assert(#find("Name","Sleeper")==math.ceil(Route.length/1.25) and #find("Name","Rail")==math.ceil(Route.length/2)*2)
assert(#find("Name","CatenaryMast")>=55 and #find("Name","ContactWire")==math.ceil(Route.length/8.5)*4)
for _,post in find("Name","CatenaryMast") do assert(math.abs(post.CFrame.Position.Z-Route.street)>2.7*Route.scale) end
assert(#find("Name","Platform")==6 and #find("Name","Barrier")==4)
assert(#find("Name","BrickHouse")>6 and one("Name","Abbey") and one("Name","ClockTower"))
assert(#find("Name","TileRoof")==#find("Name","BrickHouse")*2 and #find("Name","Gable")==#find("Name","TileRoof"))
for _,id in {"ShopSign","Fascia","BridgeCap","LampPost"} do assert(#find("Name",id)==0,id) end
assert(#find("Name","WhiteSmoke")>0,"Нет дыма над дымоходами")
assert(materialCounts.Snow>20 and materialCounts.Rock>120 and materialCounts.Slate>50 and materialCounts.Grass>120)
for _,house in find("Name","BrickHouse") do
    local x=house.CFrame.Position.X-180
    assert(house.Material=="Brick" and math.abs(x-Route.track.west)>10.5 and math.abs(x-Route.track.east)>10.5)
end
for _,smoke in find("Name","WhiteSmoke") do
    assert(smoke.Parent.Transparency==1 and not smoke.Parent.CanCollide and smoke.EmissionDirection=="Top")
end
assert(#find("ClassName","WeldConstraint")==0 and #find("ClassName","Weld")==0)
assert(#find("Name","SaloonLight")==2 and #find("Name","DoorLeaf")==2)
assert(#find("Name","Driver")==7 and #find("Name","Head")==7 and #find("ClassName","Humanoid")==7)
assert(#find("Name","HelmColumn")==6 and #find("Name","Hand")==14 and #find("Name","Controller")==2)
assert(#find("Name","MooringLine")==12 and #find("Name","Cleat")==6)
assert(#find("Name","SeatFrame")==8 and #find("Name","SeatBack")==8 and #find("Name","SeatPedestal")==8)
for _,dial in find("Name","Dial") do assert(dial.Material~="Neon") end
for _,p in find("ClassName","Part") do
    if p.Parent.PrimaryPart then assert(p.Anchored and not p.CanCollide,p.Name) end
end
local count=#items
local a,station,waitTime=tick(0,0)
assert(station==1 and waitTime==30 and math.abs(a.Position.X-212.65)<0.001 and math.abs(a.Position.Z+18.25)<1e-4)
local before=one("Name","MinuteHand").CFrame.Position
do
    local frozen=lighting.ClockTime
    local boat=one("Name","Launch")
    local initial=boat.CFrame.Position
    for _,demo in {36,40,44} do
        local tram=tick(0,0,demo)
        assert((tram.Position-(Route.poseAt(demo,"T1").Position+v(180,0,0))).Magnitude<0.001)
        assert((boat.CFrame.Position-initial).Magnitude>1)
        initial=boat.CFrame.Position
        assert(lighting.ClockTime==frozen and (one("Name","MinuteHand").CFrame.Position-before).Magnitude<0.001)
    end
    assert((tick(0,0).Position-a.Position).Magnitude<0.001)
end
local _,_,left=tick(29.5,0)
assert(left==0.5 and (before-one("Name","MinuteHand").CFrame.Position).Magnitude>1)
local b,s,t=tick(54,0)
for i,name in {"Tram","Launch","Tender","Cutter","Rowboat","RiverBus","Tug"} do
    local expected=Route.poseAt(54,if i==1 then "T1" else i-1)+v(180,0,0)
    local actual=one("Name",name).CFrame
    assert((actual.Position-expected.Position).Magnitude<0.001,name)
    for k=1,9 do assert(math.abs(actual.r[k]-expected.r[k])<0.001) end
end
assert(s==2 and t==30 and math.abs(b.Position.X-212.65)<0.001 and math.abs(b.Position.Z+129.5)<0.001)
assert((tick(83.99,0).Position-b.Position).Magnitude<0.001)
assert((tick(324,0).Position-a.Position).Magnitude<0.001)
assert(Route.tram(30.1)-Route.tram(30)<Route.tram(42.1)-Route.tram(42))
assert(Route.tram(54)-Route.tram(53.9)<Route.tram(42.1)-Route.tram(42))
assert(Route.crossing(25,25)==1 and Route.crossing(0,25)==0)
assert(Route.crossing(Route.stationDistance(4),Route.stationDistance(4)+1,29)==0)
assert(Route.crossing(Route.stationDistance(4),Route.stationDistance(4)+1,1)==1)
assert(Route.minutes(109,Route.morning(109))==420)
-- Путь Seepark → Hof после переноса стал длиннее. Ограничиваем максимальный ход за кадр производной smoothstep.
local longest=0
for i,at in Route.distances do
    longest=math.max(longest,(Route.distances[i%6+1]-at)%Route.length)
end
local allowed=1.5*longest*Route.scale/Route.travel/10+0.002
local last=a
for step=1,3240 do
    local cab=Route.poseAt(step*0.1,"T1")+v(180,0,0)
    if step%40==0 then assert((tick(step*0.1,0).Position-cab.Position).Magnitude<0.001) end
    assert((cab.Position-last.Position).Magnitude<allowed,"скачок трамвая")
    last=cab
    local x,z,dy,roll,pitch=Route.boat(step*0.1)
    assert(x<0 and z< -48 and z> -71 and math.abs(dy)<0.08 and math.abs(roll)<0.05 and math.abs(pitch)<0.02)
end
tick(600,0)
assert(lighting.ClockTime==0 and lighting.Brightness<1.2)
tick(1320,0)
assert(lighting.ClockTime==12 and lighting.Brightness>=2 and lighting.ExposureCompensation>=0 and #items==count)
-- Проверка бокового габарита вагона при заходе на дуги и в створ домов.
local fixed={}
for _,id in {"CatenaryMast","BrickHouse","ClockTower","Abbey","GatePost","Platform","PlatformStep","Canopy","StationName","Column","Trunk","Shore","Hills"} do
    for _,object in find("Name",id) do table.insert(fixed,object) end
end
-- Используем реальные повернутые рамки и габариты нового вагона с наружными створками.
for _,site in {CityLayout.home,CityLayout.gate,CityLayout.tower,CityLayout.abbey} do
    table.insert(fixed,{Name=site.id,Size=v(site.size.x,site.size.y,site.size.z),CFrame=CFrame.new(180+site.center.x,0,site.center.z)})
end
for _,site in CityLayout.shops do
    table.insert(fixed,{Name=site.id,Size=v(site.size.x,site.size.y,site.size.z),CFrame=CFrame.new(180+site.center.x,0,site.center.z)})
end
for i=1,6 do
    local x,z=Route.landing(i)
    table.insert(fixed,{Name="StationStair"..i,Size=v(Route.stop.width,Route.stop.level,Route.stop.length+6*Route.stop.stair),
        CFrame=CFrame.new(180+x,0,z)})
end
local car=Route.car
local hw,hd=car.width/2+0.35,car.length/2+0.16
local radius=math.sqrt(hw^2+hd^2)
local function clear(cab,obj)
    local x,z=obj.CFrame.Position.X-cab.Position.X,obj.CFrame.Position.Z-cab.Position.Z
    local w,d=obj.Size.X/2,obj.Size.Z/2
    if math.abs(x)>w+radius or math.abs(z)>d+radius then return true end
    local ca,sa=cab.r[1],cab.r[3]
    local c,s=math.abs(ca),math.abs(sa)
    return math.abs(ca*x-sa*z)>hw+c*w+s*d or math.abs(sa*x+ca*z)>hd+s*w+c*d
        or math.abs(x)>w+c*hw+s*hd or math.abs(z)>d+s*hw+c*hd
end
quality(true)
assert(not find("Name","WhiteSmoke")[1].Enabled and terrain.WaterReflectance<0.2)
quality(false)
assert(find("Name","WhiteSmoke")[1].Enabled and terrain.WaterReflectance==0.8)
assert(Route.length*Route.scale>800 and Route.length*Route.scale<840 and Route.lift+1.34*Route.scale-Route.water>4.5)
for n=0,480 do
    local cab=Route.poseAt(30+n/20,"T1")+v(180,0,0)
    for _,object in fixed do assert(clear(cab,object),object.Name.." / "..n) end
    for station=1,5 do
        cab=Route.poseAt(30+54*station+n/20,"T1")+v(180,0,0)
        for _,object in fixed do assert(clear(cab,object),object.Name.." / "..station.." / "..n) end
    end
end
-- Проверяем все 15 пар на полном периоде вместе с поворотами, габаритами и качкой.
-- Применяем теорему о разделяющей оси в плане воды (отдельно против обоих причалов).
local function hull(frame,beam,span)
    local f=frame.r
    local x,z=frame.Position.X,frame.Position.Z
    local ax,az=f[1],f[7]
    local size=math.sqrt(ax*ax+az*az)
    ax,az=ax/size,az/size
    return {x=x,z=z,w=beam/2,d=span/2,a=ax,b=az}
end
local function separate(p,q)
    local x,z=q.x-p.x,q.z-p.z
    local c=math.abs(p.a*q.a+p.b*q.b)
    local s=math.abs(p.a*q.b-p.b*q.a)
    return math.abs(p.a*x+p.b*z)>p.w+c*q.w+s*q.d or math.abs(p.a*z-p.b*x)>p.d+c*q.d+s*q.w
end
local function clearOf(a,b)
    return separate(a,b) or separate(b,a)
end
local fixedWater={}
for _,pier in CityLayout.piers do
    table.insert(fixedWater,hull(CFrame.new(pier.center.x,0,pier.center.z),pier.size.x,pier.size.z))
end
for _,x in Route.bridges do table.insert(fixedWater,hull(CFrame.new(x,0,-56),10,48)) end
for _,x in {Route.track.west,Route.track.east} do table.insert(fixedWater,hull(CFrame.new(x,0,-56),9.2,48)) end
-- В том числе оба ряда свай каждого причала, все мостовые балки и быки путей.
for _,p in CityLayout.waterWorks(Route) do
    table.insert(fixedWater,hull(CFrame.new(p.center.x,p.y,p.center.z),p.size.x,p.size.z))
end
for _,p in CityLayout.exits do
    table.insert(fixedWater,hull(CFrame.new(p.x,-2,p.bank-p.side*7.2),p.width,14.4))
end
local craftNames={"Launch","Tender","Cutter","Rowboat","RiverBus","Tug"}
assert(#Route.fleet==6 and Route.water==CityLayout.river.surface)
for i,id in craftNames do
    local craft=one("Name",id)
    assert(math.abs(craft.Size.X-Route.fleet[i].width)<0.02 and math.abs(craft.Size.Z-Route.fleet[i].length)<0.02)
end
assert(one("Name","CraneArm") and #find("Name","Oar")==2 and #find("Name","BusGlass")==4)
for frame=0,1800 do
    local points={}
    for i,boat in Route.fleet do
        local pose=Route.poseAt(frame/20,i)
        -- В запас входят крен до 0,04 рад даже для вершины 14-stud мачты и шаг между кадрами.
        local buffer=if boat.speed==0 then 0.12 else 1.48
        local current=hull(pose,boat.beam+buffer,boat.span+buffer)
        local extent=math.abs(current.b)*current.w+math.abs(current.a)*current.d
        local reach=math.abs(current.a)*current.w+math.abs(current.b)*current.d
        assert(current.x-reach>CityLayout.river.left and current.x+reach<CityLayout.river.right,boat.routeId)
        assert(current.z-extent>CityLayout.river.back and current.z+extent<CityLayout.river.front,boat.routeId)
        for j,previous in points do assert(clearOf(previous,current),boat.routeId.." / "..j.." / "..frame) end
        for j,fixed in fixedWater do assert(clearOf(fixed,current),boat.routeId.." pier/bridge "..j.." / "..frame) end
        table.insert(points,current)
    end
end
for i=1,6 do
    local x,z=Route.landing(i)
    local f=(i-1)*54
    local cf,station,waitTime=tick(f+2,0)
    assert(math.abs(cf.Position.Z-z)<1e-4 and math.abs(math.abs(cf.Position.X-180-x)-Route.stop.gap)<1e-4)
    assert(station==i and waitTime==28 and Route.open(f+1))
    assert(Route.eta(f-4.3,i)==5 and Route.eta(f+5,i)==0)
    assert(Route.stage(f)=="opening" and Route.stage(f+1)=="boarding")
    assert(Route.stage(f+29.85)=="closing" and Route.stage(f+32)=="moving" and Route.stage(f+53)=="approach")
    local deck=find("Name","Platform")[i]
    assert(math.abs(deck.CFrame.Position.X-180-x)<0.001 and math.abs(deck.CFrame.Position.Z-z)<0.001)
    assert(deck.Size.X>=6 and deck.Size.Z>=Route.car.length)
    for _,leaf in find("Name","DoorLeaf") do
        assert(math.abs(cf:ToObjectSpace(leaf.CFrame).Position.Z)>Route.car.door/2)
    end
    tick(f+32,0)
    assert(not Route.open(f+32))
    for _,leaf in find("Name","DoorLeaf") do
        assert(math.abs(one("Name","Tram").CFrame:ToObjectSpace(leaf.CFrame).Position.Z)<=Route.car.door/4+0.01)
    end
end

local virtual,fov,size,u,w=Effects.window(v(12,6,26),v(15,6,26),3,4)
assert(virtual.X==18 and virtual.Z==26 and size==4 and u==0.5 and w==0.5 and fov>60 and fov<70)
local fanParts={}
for _,name in {"FanBlade","CoolerBlade","GPUBlade"} do
    table.insert(fanParts,{index=1,angle=0,blade={Parent=true,Name=name},relative=CFrame.new(0,1,0),pivot=CFrame.new(0,0,0)})
end
Effects.rotate(fanParts,{{on=false}},0.2)
for _,fan in fanParts do assert((fan.blade.CFrame.Position-v(0,1,0)).Magnitude>0.1) end
Effects.rotate(fanParts,{{on=true,turbo=true}},0.2)
for _,fan in fanParts do assert(fan.angle>2) end

-- Камера смещается в противоположную сторону стекла. Проверяем оси отражённого аватара.
CFrame.fromMatrix=function(pos,right,up) return {Position=pos,RightVector=right,UpVector=up} end
local face={X=12,Y=6,Z=27,RightVector=v(0,0,1),UpVector=v(0,1,0)}
local image=Effects.image(face,26)
assert(image.Position.Z==25 and image.RightVector.Z==1 and image.UpVector.Y==1)
local pos,_,_,dx,dy=Effects.window(v(13,6.5,27),v(15,6,26),3,4)
assert(pos.X==17 and pos.Z==25 and dx>0.5 and dy<0.5)
-- Проверяем не только движение камеры, но и совпадение сиденья и тела на всём маршруте.
local seatFound=false
local sx,sy,sz=Route.passenger()
for _,seat in find("Name","PassengerSeat") do
    local seatTop=one("Name","Tram").CFrame:ToObjectSpace(seat.CFrame).Position+v(0,seat.Size.Y/2+1,0)
    if (seatTop-v(sx,sy,sz)).Magnitude<0.002 then seatFound=true end
end
assert(seatFound,"Серверная посадка не совпадает с креслом")
for n=0,324 do
    local t=n+0.25
    local cab=tick(t,0)
    local x,z,fx,fz=Route.chord(Route.tram(t))
    local base=v(180+Route.originX,car.base,Route.originZ)
    local seat=CFrame.new(Route.passenger())
    local target=CFrame.lookAt(base+v(x,0,z)*Route.scale,base+v(fx,0,fz)*Route.scale)*seat
    assert(((cab*seat).Position-target.Position).Magnitude<0.001)
end
