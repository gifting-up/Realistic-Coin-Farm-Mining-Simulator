-- Совмещённый клиент и сервер. Применяется заданная Roblox формула Weld:
-- Part0.CFrame * C0 == Part1.CFrame (C1 тождественная). Физических контактов здесь нет.
local cf=CFrame.new
local car=Route.car
local offset=v(Route.spacing*3,0,0)
local function near(a,b,epsilon) return math.abs(a-b)<(epsilon or 0.001) end
local function equalPose(a,b,label)
    assert((a.Position-b.Position).Magnitude<0.001,label)
    for n=1,9 do assert(near(a.r[n],b.r[n],0.0001),label) end
end
local hits=0
local person={Position=offset+v(0,4,0)}
local player={Character={FindFirstChild=function(_,key) if key=="HumanoidRootPart" then return person end end}}
local room=Room.new(4,function(visitor,action)
    assert(visitor==player and action=="board")
    hits+=1
end,function() end,Farm,"ru-RU",Home,Route,District)
local tick,quality=World.new(room.spawn.Position,Route,Transit,{},workspace.Terrain,145.2,0)
local city=one("Name","Tsyuriz")
local function group(name)
    local model=one("Name",name)
    local out={root=model.PrimaryPart,parts={},joints={}}
    for _,obj in items do
        if (obj.ClassName=="Part" or obj.ClassName=="WedgePart") and (obj.Parent==model or
            obj.Parent and obj.Parent.Name=="Driver" and obj.Parent.Parent==model) then
            table.insert(out.parts,obj)
        elseif obj.ClassName=="Weld" and obj.Part0==out.root then
            out.joints[obj.Part1]=obj
        end
    end
    return out
end
local function frame(model,p)
    if p==model.root then return cf(0,0,0) end
    local weld=model.joints[p]
    return if weld then weld.C0 else model.root.CFrame:ToObjectSpace(p.CFrame)
end
local function contains(model,x,y,z,name)
    for _,part in model.parts do
        if name and part.Name~=name then continue end
        local c=frame(model,part).Position
        local s=part.Size
        if math.abs(x-c.X)<=s.X/2+0.00001 and math.abs(y-c.Y)<=s.Y/2+0.00001
            and math.abs(z-c.Z)<=s.Z/2+0.00001 then return true end
    end
    return false
end

local visual,physical={},{}
local wheels={}
for i,id in {"Tram","Launch","Tender","Cutter","Rowboat","RiverBus","Tug"} do
    local key=if i==1 then "T1" else i-1
    local view=group(id.."Assembly")
    local body=group("Collision_"..key)
    visual[key],physical[key]=view,body
    equalPose(view.root.CFrame,Route.poseAt(145.2,key)+offset,id)
    equalPose(body.root.CFrame,Route.poseAt(0,key)+offset,id)
    assert((view.root.Size-body.root.Size).Magnitude<0.001,id)
    local heads,hands,controls=0,{},{}
    for _,part in view.parts do
        local rel=frame(view,part)
        if part.Name=="Head" then
            assert((part.Transparency or 0)<0.1 and part.Parent.Name=="Driver")
            heads+=1
        elseif part.Name=="Hand" then table.insert(hands,rel.Position)
        elseif part.Name=="ControllerGrip" or part.Name=="HelmRim" then table.insert(controls,rel.Position)
        elseif part.Name=="Wheel" then
            local pos=rel.Position
            assert(near(pos.Y+car.base-part.Size.Y/2,Route.track.railTop))
            assert(near(math.abs(pos.X),Route.scale*Route.gauge/2))
            assert(near(math.abs(math.abs(pos.Z)-car.bogie),car.wheelPitch))
            table.insert(wheels,{x=pos.X,z=pos.Z,half=part.Size.X/2})
        elseif key=="T1" and rel.Position.Y< -car.deck then
            assert(part.Name=="Bogie" or part.Name=="Axle" or part.Name=="AxleCap",part.Name)
        elseif key=="T1" and part.Name=="PassengerSeat" then
            assert(part.Size.Y<0.5 and part.Material=="Fabric")
        end
        if key~="T1" then
            local boat=Route.fleet[key]
            local p,r=rel.Position,rel.r
            local s=part.Size
            local dx=(math.abs(r[1])*s.X+math.abs(r[2])*s.Y+math.abs(r[3])*s.Z)/2
            local dz=(math.abs(r[7])*s.X+math.abs(r[8])*s.Y+math.abs(r[9])*s.Z)/2
            assert(math.abs(p.X)+dx<=boat.beam/2+0.001 and math.abs(p.Z)+dz<=boat.span/2+0.001,
                id.."/"..part.Name.." exceeds beam or span")
        end
    end
    assert(heads==1 and #hands==2)
    for _,hand in hands do
        local dist=math.huge
        for _,grip in controls do dist=math.min(dist,(hand-grip).Magnitude) end
        assert(dist<0.08,id.." grip")
    end
    for _,part in body.parts do
        assert(part.CanCollide and part.Transparency==1 and not part.CanTouch)
        equalPose(part.CFrame,body.root.CFrame*frame(body,part),id.."/"..part.Name)
        if table.find({"PassengerSeat","SeatBack","BoatDeck","BowDeck","BowHull","BowRail","Gunwale","Stem","Transom","Outboard",
                "Windscreen","Helm","CraneBase","SailMast","TramRoof"},part.Name) then
            local target=if part.Name=="TramRoof" then "Roof" else part.Name
            local match=false
            for _,p in view.parts do
                if p.Name==target and (frame(view,p).Position-frame(body,part).Position).Magnitude<0.001
                    and (p.Size-part.Size).Magnitude<0.001 then
                    assert(p.ClassName==part.ClassName)
                    equalPose(frame(view,p),frame(body,part),id.."/"..part.Name)
                    match=true
                    break
                end
            end
            assert(match,id.." "..part.Name)
        end
    end
end
assert(#wheels==8)
local tram=physical.T1
local function probeBox(model,center,width,height,depth,name)
    for _,side in {-1,1} do
        for step=-8,8 do
            local q=step/16
            assert(contains(model,center.X+side*width/2,center.Y,center.Z+q*depth,name))
            assert(contains(model,center.X+q*width,center.Y,center.Z+side*depth/2,name))
            assert(contains(model,center.X+q*width,center.Y+side*height/2,center.Z+q*depth,name))
        end
    end
end
for i,boat in Route.fleet do
    local model=physical[i]
    probeBox(model,Vector3.zero,boat.width,boat.draft*2,boat.length,"Hull")
    probeBox(model,v(0,boat.draft+0.1,0),boat.width,0.2,boat.length,"BoatDeck")
    local wedges=0
    for _,p in model.parts do
        if p.Name~="BowHull" and p.Name~="BowDeck" then continue end
        assert(p.ClassName=="WedgePart")
        local at=frame(model,p)
        local tip=(at*cf(0,-p.Size.Y/2,-p.Size.Z/2)).Position
        local shoulder=(at*cf(0,p.Size.Y/2,p.Size.Z/2)).Position
        assert(near(tip.X,0) and near(tip.Z,-boat.length/2-boat.bow))
        assert(near(math.abs(shoulder.X),boat.width/2) and near(shoulder.Z,-boat.length/2))
        wedges+=1
    end
    assert(wedges==4)
    local c=Route.cabins[i]
    if c then
        local deck=boat.draft+0.2
        probeBox(model,v(0,(c.top+deck)/2,c.z),c.width,c.top-deck,c.length,"Wheelhouse")
        for _,p in visual[i].parts do
            local loc=frame(visual[i],p).Position
            if p.Name=="CabinRoof" then
                assert(near(loc.Y+p.Size.Y/2,c.top) and near(loc.Z,c.z))
                assert(near(p.Size.X,c.width) and near(p.Size.Z,c.length))
            elseif p.Name=="Head" then
                assert(loc.Y+p.Size.Y/2<c.top-0.22 and math.abs(loc.Z-c.z)<c.length/2-0.5)
            end
        end
    end
end
-- Проверяем оба конца каждого каната. Промежуточный узел должен встречаться дважды.
local endpoints={}
for _,line in find("Name","MooringLine") do
    for _,k in {-1,1} do table.insert(endpoints,(line.CFrame*cf(0,0,k*line.Size.Z/2)).Position) end
end
local function matches(eye)
    local count=0
    for _,p in endpoints do if (p-eye).Magnitude<0.001 then count+=1 end end
    return count
end
assert(#endpoints==24)
for _,p in find("Name","Cleat") do assert(matches(p.CFrame.Position)==1) end
for _,p in find("Name","Bollard") do assert(matches(p.Position)==1) end
local midCount=0
for _,p in endpoints do if matches(p)==2 then midCount+=1 end end
assert(midCount==12)
local count=#items
for i,name in Route.stations do
    local t=(i-1)*(Route.dwell+Route.travel)
    for _,dt in {0,0.3,1,25,29.4,29.99,30,38.2,43.5,50.7} do
        local now=t+dt
        local cab=tick(now,0)
        room.transportStep(player,now,"walk",true)
        for key,model in visual do equalPose(model.root.CFrame,physical[key].root.CFrame,name) end
        for _,p in visual.T1.parts do
            if p.Name:sub(1,4)=="Door" then
                local loc=cab:ToObjectSpace(p.CFrame).Position
                local side=math.sign(loc.Z)
                local dx,dz=Route.leaf(now,side)
                local center=Route.doorFrame(side).Position+v(dx,0,dz)
                assert(math.abs(loc.X-center.X)<0.11 and math.abs(loc.Z-center.Z)<car.door/4)
                assert(contains(tram,center.X,loc.Y,loc.Z,"DoorLeaf"))
            end
        end
        -- Зондируем оба борта и торцы на уровнях панелей и окон, пол и крышу.
        for _,y in {0.5,2.4,4.35,6.8,7.85} do
            for step=-57,57 do
                local z=step/5
                assert(contains(tram,car.width/2-0.08,y,z,"ClosedSide"))
                assert(contains(tram,0,0,z,"TramFloor") and contains(tram,0,car.height-0.1,z,"TramRoof"))
                if math.abs(z)>car.door/2 then
                    assert(contains(tram,-car.width/2+0.08,y,z,"EntrySide"))
                elseif y>car.doorTop then
                    assert(contains(tram,-car.width/2+0.08,y,z,"Lintel"))
                elseif Route.open(now) then
                    assert(not contains(tram,-car.width/2-0.19,y,z) and not contains(tram,-car.width/2+0.08,y,z))
                elseif dt==0 or dt>=30 then
                    assert(contains(tram,-car.width/2-0.09,y,z,"DoorLeaf"))
                end
            end
            for _,k in {-1,1} do
                for n=-18,18 do assert(contains(tram,n/5,y,k*(car.length/2-0.08),"EndWall")) end
            end
        end
    end
    -- С платформы сквозь открытый проём. Аналогичный проход справа не даёт посадку.
    local open=t+3
    for _,k in {1,-1} do
        for n=0,3 do
            person.Position=((Route.poseAt(open,"T1")+offset)*cf(k*(car.width/2+1.25-n*0.52),3.2,0)).Position
            room.transportStep(player,open+n*0.025,"walk",false)
        end
        assert(hits==i-(if k>0 then 1 else 0),name)
    end
    local p=tick(t+40.5,0)
    room.transportStep(player,t+40.5,"ride",true)
    room.transportStep(player,t+40.5,"pause",false)
    quality(i%2==0)
    equalPose(p,tick(t+40.5,0),name)
    equalPose(p,tram.root.CFrame,name)
end
assert(hits==6 and #items==count)
-- Вычисляем расстояние каждого колеса до реально построенного отрезка рельса.
local rails=find("Name","Rail")
local segments=#rails/2
local worst,checks=0,0
for step=0,3240 do
    local t=step/10
    local s,_,waitTime=Route.tram(t)
    local cab=Route.poseAt(t,"T1")+offset
    for _,wheel in wheels do
        local q=(cab*cf(wheel.x,0,wheel.z)).Position
        local index=math.floor((s-wheel.z/Route.scale)*segments/Route.length)
        local best=math.huge
        for j=index-1,index+1 do
            local rail=rails[2*(j%segments)+(if wheel.x<0 then 1 else 2)]
            local at=rail.CFrame.Position
            local dx,dz=q.X-at.X,q.Z-at.Z
            local axis,az=rail.CFrame.r[3],rail.CFrame.r[9]
            local distance=math.clamp(dx*axis+dz*az,-rail.Size.Z/2,rail.Size.Z/2)
            best=math.min(best,math.sqrt((dx-axis*distance)^2+(dz-az*distance)^2))
            assert(near(at.Y+rail.Size.Y/2,Route.track.railTop))
        end
        assert(best<wheel.half,"rail miss t="..t.." distance="..best)
        worst=math.max(worst,best)
        checks+=1
    end
    if math.abs(cab.Position.Z-Route.street)<car.length/2+Route.gate.halfRoad then
        local along=Route.head-Route.crossZ
        local at=if cab.Position.X-offset.X<60 then along else Route.half+Route.straight-along
        assert(near(Route.crossing(s,at,waitTime),1),"barrier t="..t)
    end
end
print("Wheel samples",checks,"maximum centre offset",worst)
-- Смена персонального слота и новая начальная фаза без второго вагона или следа старой позы.
room.model:Destroy()
local again=World.new(v(0,0.05,3),Route,Transit,{},workspace.Terrain,311.23,0)
assert(city.destroyed and not tick(7,0))
local active=0
for _,p in find("Name","Tram") do
    if not p.Parent.Parent.destroyed then
        active+=1
        equalPose(p.CFrame,Route.poseAt(311.23,"T1"),"rejoin")
    end
end
assert(active==1)
equalPose(again(324,0),Route.poseAt(0,"T1"),"loop")
