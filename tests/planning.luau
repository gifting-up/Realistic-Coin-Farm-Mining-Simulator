-- Независимая проверка участков в горизонтальной плоскости. Дорогу проверяем
-- ДО вычитания занимающих место зданий, иначе наложение скроет нарезка плит.
local L=CityLayout
local function rect(name,x,z,w,d,a)
    local c,s=math.cos(a or 0),math.sin(a or 0)
    return {name=name,x=x,z=z,w=w/2,d=d/2,c=c,s=s}
end
local function shape(p)
    return rect(p.id,p.center.x,p.center.z,p.size.x,p.size.z,p.yaw)
end
local function axis(a,b)
    local dx,dz=b.x-a.x,b.z-a.z
    local c=math.abs(a.c*b.c+a.s*b.s)
    local s=math.abs(a.s*b.c-a.c*b.s)
    return math.abs(dx*a.c-dz*a.s)>=a.w+c*b.w+s*b.d-0.0001
        or math.abs(dz*a.c+dx*a.s)>=a.d+c*b.d+s*b.w-0.0001
end
local function apart(a,b) return axis(a,b) or axis(b,a) end
local function test(a,b) assert(apart(a,b),a.name.." / "..b.name) end
local buildings={shape(L.home),shape(L.abbey),shape(L.tower)}
for _,lots in {L.houses,L.shops} do
    for _,p in lots do table.insert(buildings,shape(p)) end
end
local r=L.river
local water=rect("river",(r.left+r.right)/2,(r.back+r.front)/2,r.right-r.left,r.front-r.back)
local road=rect("CrossingRoad",(L.road.right+L.road.left)/2,Route.street,L.road.right-L.road.left,2*Route.gate.halfRoad)
local function everyBuilding(other)
    for _,p in buildings do test(p,other) end
end
everyBuilding(road)
everyBuilding(water)
for i,p in buildings do
    for j=i+1,#buildings do test(p,buildings[j]) end
end
for _,tile in L.pavement(Route) do
    if tile.kind~="reserved" then
        everyBuilding(rect(tile.kind.." "..tile.l..","..tile.b,(tile.l+tile.r)/2,(tile.f+tile.b)/2,tile.r-tile.l,tile.f-tile.b))
    end
end
local count=math.ceil(Route.length/2)
local function rails(n)
    local x,z=Route.point(Route.length*n/count)
    return Route.originX+Route.scale*x,Route.originZ+Route.scale*z
end
local rail={}
for i=1,count do
    local x,z=rails(i-1)
    local tx,tz=rails(i)
    local len=math.sqrt((tx-x)^2+(tz-z)^2)
    -- Радиус проверки включает выступы шпал и зазор до крыши вагона.
    local b=rect("T1 "..i,(tx+x)/2,(tz+z)/2,11,len+0.6,math.atan2(tx-x,tz-z))
    rail[i]=b
    everyBuilding(b)
end
assert(not apart(rail[1],rect("bad",rail[1].x,rail[1].z,3,7,0.6)))
assert(not apart(road,rect("bad",0,Route.street+5,4,4)))
assert(not apart(water,rect("bad",0,r.front-0.001,1,1)))
for i,p in L.blocks do
    local b=shape(p)
    test(b,water)
    test(b,road)
    for j=i+1,#L.blocks do test(b,shape(L.blocks[j])) end
    for _,part in rail do test(b,part) end
    if p.kind~="court" and p.kind~="arcade" then
        for _,building in buildings do
            if building.name~="tower" and building.name~="abbey" then test(b,building) end
        end
    end
end
local kinds={}
for _,p in L.houses do
    assert(p.size.x>=16 and p.size.z>=16 and p.size.y>=22)
    kinds[p.style]=true
    local steps=rect("entry "..p.id,p.steps.x,p.steps.z,7.8,3.3)
    everyBuilding(steps)
    for _,span in rail do test(steps,span) end
end
for i=1,5 do assert(kinds[i]) end
local graph=L.graph(Route)
for _,t in L.trees do
    local trunk=rect("trunk "..t.x..","..t.z,t.x,t.z,2.4,2.4)
    everyBuilding(trunk)
    for _,part in rail do test(part,trunk) end
    for _,edge in graph.edges do
        local a,b=graph.nodes[edge[1]],graph.nodes[edge[2]]
        test(trunk,rect(a.id.." to "..b.id,(a.x+b.x)/2,(a.z+b.z)/2,math.abs(a.x-b.x)+5,math.abs(a.z-b.z)+5))
    end
end
-- Проверяем достижимость узлов и сравниваем кратчайшие пути по тем же рёбрам.
local function distance(from,to)
    local best={[from]=0}
    for _=1,#graph.edges do
        local any=false
        for _,edge in graph.edges do
            local a,b=graph.nodes[edge[1]],graph.nodes[edge[2]]
            local length=math.sqrt((a.x-b.x)^2+(a.z-b.z)^2)
            if (best[b.id] or math.huge)>(best[a.id] or math.huge)+length then
                best[b.id]=best[a.id]+length; any=true
            elseif (best[a.id] or math.huge)>(best[b.id] or math.huge)+length then
                best[a.id]=best[b.id]+length; any=true
            end
        end
        if not any then break end
    end
    return best[to]
end
local before={grocery=286,toys=438,civic=450,market=294,clothes=481,hardware=331}
for _,id in {"grocery","toys","civic","market","clothes","hardware"} do
    local d=distance("home",id)
    assert(d and d<before[id],id)
    print("Walk",id,math.round(d*10)/10)
end
-- На сетке ищем пустыри, не считая незастроенным местом реку, улицу или путь.
local land={}
for _,p in L.blocks do table.insert(land,shape(p)) end
for _,p in L.protected(Route) do table.insert(land,shape(p)) end
for _,p in buildings do table.insert(land,p) end
for _,p in rail do table.insert(land,p) end
for _,p in L.pavement(Route) do
    if p.kind~="reserved" then table.insert(land,rect(p.kind,(p.l+p.r)/2,(p.b+p.f)/2,p.r-p.l,p.f-p.b)) end
end
local worst,xx,zz=0,0,0
for x=-188,188,4 do
    for z=L.bounds.back+3,L.bounds.front-3,4 do
        local best=100
        for _,p in land do
            local u,w=x-p.x,z-p.z
            local d=math.max(math.abs(u*p.c-w*p.s)-p.w,math.abs(w*p.c+u*p.s)-p.d)
            best=math.min(best,d)
            if best<0 then break end
        end
        if best>worst then worst,xx,zz=best,x,z end
    end
end
print("Vacant",worst,xx,zz)
assert(worst<13,"Large vacant area "..xx..", "..zz)
print("Plan",#buildings,#L.blocks,#rail,#L.trees,math.round(Route.length*Route.scale))
