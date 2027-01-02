-- Сборка реальных генераторов Luau в четвёртом слоте. Опора должна
-- доходить до заданной поверхности и касаться следующей детали в цепочке.
local L=CityLayout
local r=Room.new(4,function() end,function() end,Farm,"ru",Home,Route,District)
r.update(Farm.new())
local origin=v(Route.spacing*3,0,0)
local function near(a,b) return math.abs(a-b)<0.001 end
local function hi(p) return p.Position.Y+p.Size.Y/2 end
local function lo(p) return p.Position.Y-p.Size.Y/2 end
local function bearing(lower,name,parts)
    for _,upper in parts do
        if not near(hi(lower),lo(upper)) then continue end
        local d=upper.Position-lower.Position
        if math.abs(d.X)<(lower.Size.X+upper.Size.X)/2 and math.abs(d.Z)<(lower.Size.Z+upper.Size.Z)/2 then
            return upper
        end
    end
    error(lower.Name.." -> "..name)
end
local function stack(kinds,expected)
    local list=find("Name",kinds[1])
    assert(#list==expected,kinds[1])
    local pieces={}
    for i=2,#kinds do pieces[i]=find("Name",kinds[i]) end
    for _,p in list do
        assert(near(lo(p),L.river.bottom))
        for i=2,#kinds do p=bearing(p,kinds[i],pieces[i]) end
    end
end
stack({"BridgePile","BridgeCapBeam","BridgeBeam","Footbridge"},12)
stack({"PierPile","PierJoist","PierDeck"},8)
stack({"RailPier","PierHead","Bearing","TrackBed"},6)
stack({"RailPier","PierHead","WingBearing","Trestle"},6)
for _,p in find("Name","StairPile") do assert(near(lo(p),L.river.bottom)) end
for _,p in find("Name","SwimStringer") do
    local slope=math.rad(p.Orientation.X)
    assert(near(math.abs(p.Size.Z*math.cos(slope)),15*0.96))
    assert(near(math.abs(p.Size.Z*math.sin(slope)),15*0.54))
end
assert(#find("Name","SwimStringer")==8 and #find("Name","StairPile")==16)
assert(#find("Name","PlatformStringer")==24)
for _,p in find("Name","BoardHanger") do
    assert(near(lo(p),Route.stop.level+9.23) and near(hi(p),Route.stop.level+10.32))
end
for _,p in find("Name","LightDrop") do assert(near(lo(p),11.22) and near(hi(p),14.4)) end
assert(#find("Name","ShowcaseRackUpright")==2 and #find("Name","LightDrop")==24 and #find("Name","BoardHanger")==12)
for _,p in find("Name","ShowcaseRackUpright") do assert(near(lo(p),0.27) and near(hi(p),5.355)) end
for _,p in find("Name","ParkBench") do
    local count=0
    for _,leg in find("Name","Stool") do
        if math.abs(leg.Position.X-p.Position.X)<3.1 and near(leg.Position.Z,p.Position.Z) and near(hi(leg),lo(p)) and near(lo(leg),L.surface(leg.Position.X-origin.X,leg.Position.Z).top) then count+=1 end
    end
    assert(count==2)
end
for _,p in find("Name","RoadWheel") do assert(near(p.Position.Y-p.Size.Y/2,0.055)) end
assert(#find("Name","ParkedCar")>=#L.parking)
local drops=find("Name","GarageLampDrop")
assert(#drops==2 and #find("Name","Cord")==4)
for i,p in drops do
    assert(near(lo(p),hi(find("Name","WorkshopLight")[i])) and near(hi(p),13.5))
end
for _,p in find("Name","Cord") do assert(near(lo(p),10.74) and near(hi(p),13.5)) end
for _,p in find("Name","Bracket") do
    assert(near(p.Position.X-origin.X-p.Size.X/2,-15.38))
    assert(near(hi(p),lo(one("Name","CollectibleShelf"))))
end
local trees=find("Name","Trunk")
local kinds,variations={},{}
for i,t in L.trees do
    local tree=trees[i]
    assert(t.height>=16 and t.height<=28 and tree.CanCollide~=false)
    local angle=math.rad(tree.Orientation.Y)
    local roll=math.rad(tree.Orientation.Z)
    local dir=v(math.cos(angle)*math.cos(roll),math.sin(roll),-math.sin(angle)*math.cos(roll))
    local foot=tree.Position-dir*(tree.Size.X/2)-origin
    assert((foot-v(t.x,t.base,t.z)).Magnitude<0.0001)
    local x,y,z=L.trunk(t)
    assert((tree.Position+dir*(tree.Size.X/2)-origin-v(x,y,z)).Magnitude<0.0001)
    kinds[t.kind]=t
    variations[t.kind]=variations[t.kind] or {}
    variations[t.kind][t.height]=t.angle
end
for _,kind in {"linden","birch","fir"} do
    local first=next(variations[kind])
    assert(kinds[kind] and next(variations[kind],first))
end

local function look(x,z)
    workspace.CurrentCamera.CFrame=CFrame.new(origin+v(x,6,z))
end
look(-80,-110)
local tick,quality=World.new(r.spawn.Position,Route,Transit,{},workspace.Terrain)
local city=one("Name","Tsyuriz")
local function at(x,z)
    look(x,z)
    for j=1,65 do tick(j/20,0) end
end
local function live(name)
    local count=0
    for _,p in find("Name",name) do if p.Parent==city then count+=1 end end
    return count
end
local bodies=find("Name","BrickHouse")
local frames=find("Name","WindowFrame")
local sills={}
for _,sill in find("Name","WindowSill") do if sill.Parent==city then table.insert(sills,sill) end end
assert(#sills==#frames)
local doorSteps=find("Name","DoorStep")
local graph=L.graph(Route)
assert(#bodies==#L.houses and #doorSteps==3*#bodies)
assert(#find("Name","ShopSign")==0 and #find("Name","Fascia")==0)
assert(#find("Name","CanopyLintel")==#bodies and #find("Name","Balcony")==#bodies)
assert(#find("Name","FrenchDoor")==2*#bodies and #find("Name","Downpipe")==2*#bodies)
assert(#find("Name","Gutter")==2*#bodies and #find("Name","Chimney")==#bodies)
for i,site in L.houses do
    local b=bodies[i]
    assert(b.LotId==site.id and b.Facade==site.style)
    local path=graph.nodes[site.id.."Path"]
    assert(near(path.x,site.center.x) and near(math.abs(path.z-site.entrance.z),3.3))
    local sides={}
    for j,frame in frames do
        local delta=b.CFrame:ToObjectSpace(frame.CFrame).Position
        if math.abs(delta.X)>site.size.x/2+1 or math.abs(delta.Z)>site.size.z/2+1 then continue end
        local pos=frame.CFrame.Position-sills[j].CFrame.Position
        assert(pos.Y>2.6 and pos.Y<3.8)
        if math.abs(delta.Z)>site.size.z/2 then sides[if delta.Z>0 then "front" else "back"]=true end
        if math.abs(delta.X)>site.size.x/2 then sides[if delta.X>0 then "right" else "left"]=true end
    end
    assert(sides.front and sides.back and sides.right and sides.left,site.id)
    assert(near(hi(doorSteps[i*3-2]),1.135))
end
assert(#find("Name","NameHanger")==12 and #find("Name","Column")==12)
local wet=0
for _,p in find("Name","MastFoot") do
    local z=p.CFrame.Position.Z
    local water=z>L.river.back and z<L.river.front
    if water then wet+=1 end
    assert(near(p.CFrame.Position.Y-p.Size.Y/2,if water then 0.48 else L.surface(p.CFrame.Position.X-origin.X,z).top))
end
assert(wet>=4)
at(-80,-110)
assert(live("TileCourse")>0 and live("Baluster")>0 and live("Mullion")>0)
for kind,t in kinds do
    at(t.x,t.z)
    assert(live("Root")>=4 and live("Bough")>=5)
    assert(live("Crown_"..kind)>0)
    if kind=="birch" then
        assert(live("DroopingTwig")>=5 and live("BirchMark")>=11)
        for _,mark in find("Name","BirchMark") do
            assert(mark.Shape=="Ball" and mark.Size.Z<0.15 and mark.Size.Y<0.2 and mark.Size.X<0.87)
            assert(not mark.CanCollide and not mark.CanTouch and not mark.CanQuery and not mark.CastShadow)
        end
    end
end
local count=#items
at(0,-510)
assert(live("Root")==0 and live("Bough")==0 and live("TileCourse")==0)
assert(live("Crown_linden")>0 and live("Crown_fir")>0 and live("Crown_birch")>0)
quality(true)
at(-80,-110)
assert(live("BrickHouse")==#L.houses and live("WindowFrame")==#frames and live("Sconce")==#L.houses)
assert(#items==count)
