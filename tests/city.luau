-- План и физический район проверяются независимо от клиентского рендера.
local L=CityLayout
local function near(a,b) return math.abs(a-b)<0.002 end
local function same(a,b) return near(a.x,b.x) and near(a.z,b.z) end
local function rect(id,x,z,w,d,angle)
    return {id=id,center={x=x,z=z},size={x=w,z=d},yaw=angle or 0,clearance=0}
end
-- Проверяем поворот в собственных осях, а не только ограничивающий прямоугольник.
local rotated=rect("rotated",0,0,10,2,math.pi/4)
assert(L.intersects(rotated,-4,4,4,-4))
assert(not L.intersects(rotated,2,2,3,3))
assert(not L.debug)
assert(L.gate.size.x>=12 and L.gate.size.z>=17)
local protected=L.protected(Route)
for _,group in {L.houses,L.shops} do
    for _,site in group do
        assert(site.id and site.kind and site.size.y>=10 and site.yaw and site.clearance)
        assert(site.entrance and site.sidewalk and site.center)
        for _,free in protected do
            local dx=math.abs(site.center.x-free.center.x)-(site.size.x+free.size.x)/2
            local dz=math.abs(site.center.z-free.center.z)-(site.size.z+free.size.z)/2
            assert(dx>=0 or dz>=0,site.id.." / "..free.id)
        end
    end
end
local tiles=L.pavement(Route)
local function covered(x,z)
    for _,tile in tiles do
        if x>=tile.l and x<=tile.r and z>=tile.b and z<=tile.f then return tile.kind end
    end
end
for i,p in tiles do
    assert(p.l<p.r and p.b<p.f)
    for j=i+1,#tiles do
        local q=tiles[j]
        assert(p.r<=q.l or p.l>=q.r or p.b>=q.f or p.f<=q.b,"повтор покрытия")
    end
end
assert(covered(107.25,12)=="reserved","под путями не должно быть второго тротуара")
assert(covered(22,4)=="Pavement")
local graph=L.graph(Route)
local function natural(id)
    local list={}
    for _,edge in graph.edges do
        if edge[1]==id then table.insert(list,edge[2]) elseif edge[2]==id then table.insert(list,edge[1]) end
    end
    return list
end
local bridgeCount=0
for _,edge in graph.edges do
    local a,b=graph.nodes[edge[1]],graph.nodes[edge[2]]
    assert(a and b and not same(a,b),edge[1].." / "..edge[2])
    if edge.kind=="bridge" then
        bridgeCount+=1
        assert(a.x==b.x and table.find(Route.bridges,a.x))
    elseif edge.kind~="pier" then
        assert((a.z+56)*(b.z+56)>0,"маршрут через воду без моста")
    end
    for _,building in L.houses do
        assert(not L.intersects(building,a.x,a.z,b.x,b.z,2),building.id.." / "..a.id.." / "..b.id)
    end
    for _,shop in L.shops do
        if edge.kind=="indoor" and b.id==shop.id then continue end
        local margin=if b.id==shop.id.."Door" or a.id==shop.id.."Door" then 0 else 2
        assert(not L.intersects(shop,a.x,a.z,b.x,b.z,margin),shop.id.." / "..a.id.." / "..b.id)
    end
    for _,site in {L.tower,L.abbey,L.home} do
        assert(not L.intersects(site,a.x,a.z,b.x,b.z,1.42),site.id.." / "..a.id.." / "..b.id)
    end
    if edge.kind=="walk" or edge.kind=="crossing" then
        for i=0,10 do
            local x,z=a.x+(b.x-a.x)*i/10,a.z+(b.z-a.z)*i/10
            assert(covered(x,z),a.id.." / "..b.id)
        end
    end
end
assert(bridgeCount==3)
-- Проверяем связность настоящих проходов без игрового навигатора.
local seen={home=true}
local queue={"home"}
local i=1
while i<=#queue do
    for _,id in natural(queue[i]) do
        if not seen[id] then seen[id]=true; table.insert(queue,id) end
    end
    i+=1
end
for id in graph.nodes do assert(seen[id],id) end
local distance=0
local last=graph.nodes.home
for _,id in {"entry","HofApproach","HofStep","Hof"} do
    local nextNode=graph.nodes[id]
    assert(table.find(natural(last.id),id) and nextNode.x<28)
    distance+=math.sqrt((nextNode.x-last.x)^2+(nextNode.z-last.z)^2)
    last=nextNode
end
assert(distance>0 and distance<40)
for i,name in Route.stations do
    local x,z,side=Route.landing(i)
    local goal=graph.nodes[name]
    assert(near(goal.z,z) and near(goal.x,x-side*1.25))
end
for _,p in L.exits do
    assert(L.nearestExit(p.x,p.bank)==p)
end
for i,t in L.trees do
    local x,y,z=L.trunk(t)
    assert(near((x-t.x)^2+(y-t.base)^2+(z-t.z)^2,t.trunk^2))
    assert(not L.intersects(L.gate,t.x,t.z,x,z,1))
end

-- Сервер дополняет только пустые воксели и не заливает занятую область заново.
local terrain={writes=0}
function terrain:ReadVoxels(region,step)
    assert(step==4 and region[1].Y==-16 and region[2].Y==-4)
    assert(region[1].X==512*self.writes-192 and region[2].X==512*self.writes+192)
    return {Size=v(1,1,3),{{"Air","Rock","Water"}}},{{{0,0.73,0.26}}}
end
function terrain:WriteVoxels(region,step,mats,fill)
    self.writes+=1
    assert(mats[1][1][1]=="Water" and fill[1][1][1]==1)
    assert(mats[1][1][2]=="Rock" and fill[1][1][2]==0.73)
    assert(mats[1][1][3]=="Water" and fill[1][1][3]==0.26)
end
for i=0,3 do
    local base=v(i*Route.spacing,0,0)
    L.water(base,terrain)
    L.water(base,terrain)
end
assert(terrain.writes==4)

-- Физические входы и кассы. Проверяем локальные координаты четвёртого города.
local origin=v(3*Route.spacing,0,0)
local model=Instance.new("Model")
local function part(x,y,z,w,h,d,c,mat,kind)
    local b=Instance.new(kind or "Part",model)
    b.Position=origin+v(x,y,z)
    b.Size=v(w,h,d)
    b.Color,b.Material=c,mat or Enum.Material.SmoothPlastic
    return b
end
local function label(b)
    local panel=Instance.new("SurfaceGui",b)
    return Instance.new("TextLabel",panel)
end
local current
local terminals=District.new(Route,part,label,function(_,storeId) current=storeId end)
assert(#find("Name","PlanningOutline")==0 and #find("Name","ShopSign")==0 and #find("Name","Fascia")==0)
assert(#find("Name","BuildingCore")==#L.houses and #find("Name","Trunk")==#L.trees)
assert(#find("Name","Footbridge")==3 and #find("Name","SwimRail")==8)
assert(#find("Name","PierDeck")==2)
assert(#find("Name","SwimStep")==60)
assert(#find("Name","StoreGlass")==12 and #find("Name","CityTerminal")==6)
assert(#find("Name","LampPost")==0 and #find("Name","BridgeCap")==0)
for id,site in L.shops do
    local register=terminals[id]
    local pos=register.Position-origin
    assert(near(pos.X,site.counter.x) and near(pos.Z,site.counter.z+0.48))
    assert(L.atCounter(id,v(pos.X,3.8,site.center.z)))
    assert(not L.atCounter(id,v(pos.X,3.8,site.center.z-site.size.z/2-1)))
    assert(not L.atCounter(id,register.Position))
    assert(not L.atCounter(id,v(pos.X,-1,site.center.z)))
    assert(site.opening.x>=5 and site.opening.y>=8)
    local touch
    for _,child in register:GetChildren() do if child.ClassName=="ProximityPrompt" then touch=child end end
    assert(touch and touch.RequiresLineOfSight and touch.ClickablePrompt)
    local name=touch.ActionText
    touch.Triggered.fire({})
    assert(current==id and name~="")
    District.localize(terminals,false)
    if id~="market" then assert(touch.ActionText~=name) end
    District.localize(terminals,true)
    for _,p in items do
        if p.Parent~=model or p.CanCollide==false or not p.Size then continue end
        local at=p.Position-origin
        if at.Y+p.Size.Y/2<=0.4 or at.Y-p.Size.Y/2>=8.28 then continue end
        local span=p.Size.X
        if p.Name=="Trunk" then
            span=p.Size.Y+math.abs(math.cos(math.rad(p.Orientation.Z)))*p.Size.X
        end
        local obstacle=rect(p.Name,at.X,at.Z,span,p.Size.Z)
        assert(not L.intersects(obstacle,site.entrance.x,site.entrance.z+2,site.center.x,site.center.z,1.5),
            site.id.." / "..p.Name)
        assert(not L.intersects(obstacle,site.cashier.x,site.cashier.z,site.cashier.x,site.cashier.z,1.25),
            site.id.." cashier / "..p.Name)
    end
end
for _,id in {"Apple","Juice","Loaf","Jacket","Cap","Mannequin","OakSample","TileSample","PaintTin",
    "MiniTram","MiniTug","Robot"} do assert(#find("Name","Showcase"..id)>0,id) end
for _,p in find("Name","Trestle") do
    local x=p.Position.X-origin.X
    if x<Route.track.west or x>Route.track.east then assert(p.Size.X>=3.2) end
end
for _,exit in L.exits do
    for _,bar in find("Name","Fence") do
        local p=bar.Position-origin
        if math.abs(p.Z-exit.bank)<1 then assert(math.abs(p.X-exit.x)>=bar.Size.X/2+exit.width/2) end
    end
    local low,high=0,-16
    for _,s in find("Name","SwimStep") do
        local p=s.Position-origin
        if near(p.X,exit.x) and math.abs(p.Z-exit.bank)<16 then
            local height=p.Y+s.Size.Y/2
            low,high=math.min(low,height),math.max(high,height)
        end
    end
    assert(low<L.river.surface-3 and high> -0.55)
end
L.debug=true
District.new(Route,part,label,function() end)
assert(#find("Name","PlanningOutline")>=4*#protected)
L.debug=false

-- Сверяем физические препятствия вдоль каждого пути. Маска учитывает проход трёх stud в ширину.
for _,p in items do
    if not p.Position or not p.Size or p.CanCollide==false or p.Parent~=model then continue end
    local at=p.Position-origin
    if at.Y+p.Size.Y/2<=1.55 or at.Y-p.Size.Y/2>=6.8 then continue end
    local span=p.Size.X
    if p.Name=="Trunk" then
        span=p.Size.Y+math.abs(math.cos(math.rad(p.Orientation.Z)))*p.Size.X
    end
    local obstacle=rect(p.Name,at.X,at.Z,span,p.Size.Z)
    for _,edge in graph.edges do
        local a,b=graph.nodes[edge[1]],graph.nodes[edge[2]]
        assert(not L.intersects(obstacle,a.x,a.z,b.x,b.z,1.5),a.id.." / "..b.id.." / "..p.Name)
    end
end

-- Серверное ядро и клиентский фасад по одному адресу, мелкая техника и кроны по дистанции.
local mountain={WriteVoxels=function(_,region) assert(region[2].Z<=-320) end}
local market=L.shops.market
workspace.CurrentCamera.CFrame=CFrame.new(origin+v(market.center.x,5,market.center.z+6))
local tick,quality=World.new(origin+v(0,0.05,3),Route,Transit,{},mountain)
local live=one("Name","Tsyuriz")
for i,house in find("Name","BrickHouse") do
    local core=find("Name","BuildingCore")[i]
    assert((house.CFrame.Position-core.Position).Magnitude<0.001)
    assert(house.Size.X-core.Size.X<0.11 and house.Size.Y-core.Size.Y<0.11 and house.Size.Z-core.Size.Z<0.11)
end
assert(one("Name","ExhibitBoard").Parent==live and #find("Name","ExhibitServer")==3)
assert(#find("Name","ExhibitEthernet")==8 and #find("Name","ExhibitBlade")>=6)
assert(#find("Name","Crown_linden")>0 and #find("Name","Crown_fir")>0 and #find("Name","Crown_birch")>0)
for _,id in {"ExhibitBoard","ExhibitPower","ExhibitGPU","ExhibitEthernet","ExhibitServer"} do
    for _,p in find("Name",id) do
        local dx=p.CFrame.Position.X-origin.X-market.center.x
        assert(math.abs(dx)>5 and math.abs(dx)<11 and not p.CanCollide and not p.CanQuery and not p.CanTouch)
    end
end
local small=find("Name","ExhibitBlade")[1].Parent
assert(small.Parent and small.Parent.Parent==live)
local frameCount=#items
quality(true)
assert(not small.Parent.Parent)
assert(one("Name","ExhibitBoard").Parent==live)
quality(false)
workspace.CurrentCamera.CFrame=CFrame.new(origin)
for i=1,180 do tick(i/10,0) end
assert(small.Parent==nil)
workspace.CurrentCamera.CFrame=CFrame.new(origin+v(market.center.x,5,market.center.z+6))
for i=181,360 do tick(i/10,0) end
assert(small.Parent.Parent==live)
-- Ближняя архитектура выдаётся порциями по мере движения. После прогрева
-- переиспользуем тот же набор на одинаковом маршруте без роста за каждый круг.
local function repeatTrip()
    for _,pos in {origin,origin+v(market.center.x,5,market.center.z+6)} do
        workspace.CurrentCamera.CFrame=CFrame.new(pos)
        for i=1,90 do tick(i/10,0) end
    end
end
repeatTrip()
local peak=#items
repeatTrip()
assert(#items==peak and peak-frameCount<1100)
print("Reused detail pool",peak-frameCount)
