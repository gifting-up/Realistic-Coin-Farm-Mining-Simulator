-- План в stud относительно начала личного города. Смещение слота добавляет создатель Part.
local CityLayout={debug=false}
local L=CityLayout
L.bounds={left=-191,right=191,back=-379,front=103,ceiling=120}
L.river={left=-192,right=192,back=-80,front=-32,bottom=-16,surface=-4}
L.exits={}
for _,x in {-28,10} do
    for _,side in {-1,1} do
        local bank=if side==-1 then L.river.back else L.river.front
        table.insert(L.exits,{x=x,z=bank+side*6,side=side,bank=bank,width=9})
    end
end
function L.inRiver(x,y,z)
    local r=L.river
    if y<r.bottom-2 or y>1 or x<r.left or x>r.right then return false end
    if z>=r.back and z<=r.front then return true end
    for _,p in L.exits do
        if math.abs(p.x-x)<=p.width/2 and math.abs(p.bank-z)<=1.5 and y>=-3 then return true end
    end
    return false
end
function L.outside(x,y,z)
    local b=L.bounds
    if x<b.left or x>b.right or z<b.back or z>b.front or y>b.ceiling then return true end
    return y<0.15 and not L.inRiver(x,y,z)
end
function L.nearestExit(x,z)
    local side=if z<(L.river.back+L.river.front)*0.5 then -1 else 1
    local best
    for _,p in L.exits do
        if p.side==side and (not best or math.abs(x-p.x)<math.abs(x-best.x)) then best=p end
    end
    return best
end

-- Серверный Terrain живёт дольше комнаты. Повторный вход не перезаписывает участок.
local filled=setmetatable({},{__mode="k"})
function L.water(origin,terrain)
    if not terrain then return end
    local slots=filled[terrain] or {}
    if slots[origin.X] then return end
    local r=L.river
    local lo=origin+Vector3.new(r.left,r.bottom,r.back)
    local hi=origin+Vector3.new(r.right,r.surface,r.front)
    local region=Region3.new(lo,hi)
    local materials,density=terrain:ReadVoxels(region,4)
    -- ReadVoxels также возвращает служебный Size. Обходим только ячейки.
    for i=1,#materials do
        local plane=materials[i]
        for j=1,#plane do
            local row=plane[j]
            for k=1,#row do
                local material=row[k]
                if material==Enum.Material.Air then
                    row[k]=Enum.Material.Water
                    density[i][j][k]=1
                end
            end
        end
    end
    terrain:WriteVoxels(region,4,materials,density)
    slots[origin.X]=true
    filled[terrain]=slots
end

local function point(x,z) return {x=x,z=z} end
local function lot(id,kind,x,z,w,h,d,yaw)
    local a=yaw or 0
    local function front(depth) return point(x+math.sin(a)*depth,z+math.cos(a)*depth) end
    return {id=id,kind=kind,center=point(x,z),size={x=w,y=h,z=d},yaw=a,
        entrance=front(d/2),clearance=1,sidewalk=front(d/2+4)}
end
-- Проверяем отрезок в системе координат участка, включая поворот вокруг Y.
local function localPoint(site,x,z)
    local c,s=math.cos(site.yaw),math.sin(site.yaw)
    local dx,dz=x-site.center.x,z-site.center.z
    return dx*c-dz*s,dz*c+dx*s
end
function L.intersects(site,x,z,tx,tz,margin)
    local ax,az=localPoint(site,x,z)
    local bx,bz=localPoint(site,tx,tz)
    local low,high=0,1
    local function clip(a,b,width)
        local limit=width/2+(margin or site.clearance)
        if math.abs(a-b)<0.00001 then return math.abs(a)<limit end
        local t,u=(-limit-a)/(b-a),(limit-a)/(b-a)
        low,high=math.max(low,math.min(t,u)),math.min(high,math.max(t,u))
        return low<high
    end
    return clip(ax,bx,site.size.x) and clip(az,bz,site.size.z)
end

L.gate=lot("gate","clear",22,4,12,12,17)
L.home=lot("garage","home",0,12,33,15,51)
L.abbey=lot("abbey","landmark",-29.62,-102,11.556,16.506,12.6)
L.tower=lot("tower","landmark",8,-102,8.496,30.6,8.28)
L.piers={lot("pier","pier",-107,-37,12,1,10),lot("pier2","pier",132,-36,22,1,8)}
function L.bollard(id,side,shore)
    local site=L.piers[id]
    return Vector3.new(site.center.x+side*(site.size.x/2-0.48),0.62,
        site.center.z+(if shore then 1 else -1)*(site.size.z/2-0.54))
end
L.houses={}
local function row(z,xs,yaw)
    for _,x in xs do
        local i=#L.houses+1
        local h=if i%3==0 then 32.4 else 21.6
        table.insert(L.houses,lot("linden"..i,"house",x,z,12,h,11,yaw))
    end
end
row(-102,{-151,-133,-115,-97,-79,-64,-9,48,86,125,141,174})
row(-186,{-157,-140,-123,-106,-89,-72,-34,-16,0,51,86,136,172})
row(-258,{-145,-123,-101,-79,-64,-35,-16,1,47,85,134,173},math.pi)
row(58,{-155,-136,-117,-98,-79,-60,-41,-22,1,132,151,170},math.pi)
L.shops={}
for _,spec in {{"market",135,-161},{"civic",139,-313},{"grocery",-5,-161},
    {"toys",-5,-313},{"clothes",170,-313},{"hardware",172,-161}} do
    local id,x,z=table.unpack(spec)
    local site=lot(id,"shop",x,z,25,12,17)
    site.cashier=point(x,z-5.8)
    site.counter=point(x,z-3)
    site.opening={x=7.8,y=9.4}
    L.shops[id]=site
end
-- Позиция корня в пределах прикассового прохода. Окно нельзя открыть из-за задней стены.
function L.atCounter(id,pos)
    local site=L.shops[id]
    if not site or not pos then return false end
    local x,z=localPoint(site,pos.X,pos.Z)
    return math.abs(x)<6 and z> -1.9 and z<site.size.z/2 and pos.Y>0.27 and pos.Y<site.size.y
end

function L.tracks(path)
    local out={}
    local top=path.originZ+path.head*path.scale
    local length=path.straight*path.scale
    for i,x in {path.track.west,path.track.east} do
        local track=lot("track"..i,"track",x,top-length/2,path.track.bed,1.45,length)
        track.outer=if i==1 then -1 else 1
        track.refuge=path.track.refuge
        table.insert(out,track)
    end
    return out
end

-- Свободные площадки задаются так же, как здания, с полем допуска.
function L.protected(path)
    local r=L.river
    local zones={L.gate,lot("river","water",(r.left+r.right)/2,(r.back+r.front)/2,
        r.right-r.left,r.surface-r.bottom,r.front-r.back)}
    for _,track in L.tracks(path) do table.insert(zones,track) end
    for i,name in path.stations do
        local x,z=path.landing(i)
        table.insert(zones,lot(name,"stop",x,z,path.stop.width,13,path.stop.length+6*path.stop.stair))
    end
    for i,x in path.bridges do table.insert(zones,lot("bridge"..i,"bridge",x,-56,10,9,60)) end
    for i,p in L.exits do table.insert(zones,lot("bank"..i,"exit",p.x,p.z,p.width,9,12)) end
    return zones
end

L.lookouts={point(-158,-20),point(68,44)}
L.fountain=lot("fountain","landmark",139,-241,12,8,9)
L.bikes={point(-67,-151),point(78,22),point(84,-309),point(-153,-298)}
L.gardens={point(-40,-309),point(142,32),point(-83,7),point(-133,-309)}
L.trees={}
local function tree(x,z,base)
    local seed=(math.abs(x*73+z*109)+31*#L.trees)%997
    table.insert(L.trees,{x=x,z=z,seed=seed,kind=({"linden","birch","fir"})[1+seed%3],
        base=base or -0.02,height=6.4+seed%19*0.1,angle=seed*0.31,lean=(seed%13-6)*0.014})
end
for _,g in L.gardens do
    for _,side in {-1,1} do
        for n=-2,2 do tree(g.x+8*n,g.z+9*side,0.535) end
    end
end
for _,x in {-87,-71,-37,-20,-3,49,84,131,144,174} do tree(x,-116) end
for _,x in {-179,184} do
    for _,z in {73,27,-5,-109,-147,-185,-235,-264,-322,-348} do tree(x,z) end
end
function L.trunk(t)
    local r=t.height*math.sin(t.lean)
    return t.x-r*math.cos(t.angle),t.base+t.height*math.cos(t.lean),t.z+r*math.sin(t.angle)
end

local function length(a,b)
    return math.sqrt((b.x-a.x)^2+(b.z-a.z)^2)
end
-- Улицы, мосты и съезды используют одну сеть. Станции добавляются после расчёта Route.
function L.graph(path)
    local nodes,edges,targets,adj={},{},{},{}
    local function node(id,x,z,kind,target)
        local p={id=id,x=x,z=z,kind=kind or "walk"}
        nodes[id],adj[id]=p,{}
        if target then targets[id]=p end
        return id
    end
    local function link(a,b,kind)
        local dist=length(nodes[a],nodes[b])
        if not kind then
            local x1,x2=nodes[a].x,nodes[b].x
            local left,right=path.track.west,path.track.east
            if (x1-left)*(x2-left)<0 or (x1-right)*(x2-right)<0 then kind="crossing" end
        end
        table.insert(edges,{a,b,kind=kind or "walk"})
        adj[a][b],adj[b][a]=dist,dist
    end
    local function line(...)
        local ids={...}
        for i=2,#ids do link(ids[i-1],ids[i]) end
    end
    local west,middle,east=table.unpack(path.bridges)
    for i,x in path.bridges do
        link(node("n"..i,x,-86,"bridge"),node("s"..i,x,-26,"bridge"),"bridge")
    end
    line(node("westEnd",-158,-26),node("moor",-107,-26),"s1",
        node("bank1",-28,-26),node("yard",-22,-26),node("bank2",10,-26),node("side",18,-26))
    line("yard",node("door",-22,17),node("corner",-22,43),node("court",22,43),node("south",22,12),
        node("home",22,4,"home",true),node("entry",22,-3))
    line("side",node("hofWalk",18,-3),"entry")
    line("s2",node("island",middle,12),node("tramView",middle,L.lookouts[2].z-5))
    line("westEnd",node("riverView",L.lookouts[1].x,L.lookouts[1].z-4))
    line("s3",node("lake",east,12))
    line("south","island",node("tramWalk",94,12),node("safeCross",94,-6),
        node("eastSide",120,-6),node("shoreEast",120,12),node("promenade",132,12),"lake")
    line("shoreEast",node("parkEntrance",120,32),node("park",142,32))
    line("s1",node("orchardEntrance",west,7),node("orchard",-83,7))
    line("promenade",node("quay",132,-26),"s3")
    for i,p in L.piers do
        link(if i==1 then "moor" else "quay",node(p.id,p.center.x,p.center.z,"pier",true),"pier")
    end
    line("n1",node("bank3",-28,-86),node("bank4",10,-86),node("ufer",18,-86),"n2","n3")
    for _,rowSpec in {{"first",-123},{"cross",path.street},{"last",-278}} do
        local name,z=table.unpack(rowSpec)
        local sequence={}
        local ufer=name=="first"
        local x12=if ufer then L.shops.hardware.entrance.x else 167
        local x13=if ufer then 181 else L.shops.clothes.entrance.x
        for i,x in {-166,west,-5,13,24,middle,113,119,L.shops.market.entrance.x,L.shops.civic.entrance.x,east,x12,x13} do
            if name=="cross" and (i==3 or i==5 or i==7 or i==9 or i==10 or i>11) then continue end
            if name=="first" and i==5 then
                table.insert(sequence,node("bend",18,z))
                link(sequence[#sequence-1],"bend")
            elseif name=="last" and i==2 then
                table.insert(sequence,node("gardenEntrance",-65,z))
                link(sequence[#sequence-1],"gardenEntrance")
            end
            local id=node(name..i,x,z)
            if #sequence>0 then link(sequence[#sequence],id) end
            table.insert(sequence,id)
        end
    end
    for _,i in {1,2,4,6,11} do line("first"..i,"cross"..i,"last"..i) end
    line("first8","cross8",node("plaza",119,L.fountain.center.z),"last8")
    line("plaza",node("square",L.fountain.center.x-10,L.fountain.center.z))
    line("n1","first2")
    line("gardenEntrance",node("grove",-65,-309),node("garden",-40,-309))
    line("last1",node("slope",-166,-309),node("pineGarden",-133,-309))
    line("n2","first6")
    line("n3","first11")
    line("ufer","bend")
    for id,road in {market="first9",hardware="first12",grocery="first3",
        toys="last3",clothes="last13",civic="last10"} do
        local shop=L.shops[id]
        local x=shop.entrance.x
        local door=node(id.."Door",x,shop.entrance.z,"entrance")
        link(road,node(id.."Walk",x,shop.sidewalk.z))
        link(id.."Walk",door)
        link(door,node(id,x,shop.center.z,"shop",true),"indoor")
    end
    for i,name in path.stations do
        local x,z,side=path.landing(i)
        x-=side*1.25
        local endZ=z+(if i==6 then -16 else 16)
        local step=node(name.."Step",x,endZ,"stairs")
        local road=({"entry","first5","last5","last7","first7","eastSide"})[i]
        local bend=node(name.."Approach",if i==6 then 120 else x,if i==6 then endZ else nodes[road].z,"walk")
        line(road,bend,step)
        link(step,node(name,x,z,"stop",true),"platform")
    end
    local obstacles={L.home,L.abbey,L.tower,L.fountain}
    for _,h in L.houses do table.insert(obstacles,h) end
    local function visible(a,b)
        local r=L.river
        if math.max(a.z,b.z)>r.back and math.min(a.z,b.z)<r.front then
            -- Допустим подход вдоль настила, но не через воду или боковую ограду.
            local connected=false
            for _,x in path.bridges do
                if math.abs(a.x-x)<5 and math.abs(b.x-x)<5 then connected=true end
            end
            for _,pier in L.piers do
                local x=pier.center.x
                if math.min(a.z,b.z)>=pier.center.z-pier.size.z/2
                    and math.abs(a.x-x)<pier.size.x/2 and math.abs(b.x-x)<pier.size.x/2 then connected=true end
            end
            if not connected then return false end
        end
        for _,h in obstacles do
            if L.intersects(h,a.x,a.z,b.x,b.z,0) then return false end
        end
        for _,h in L.shops do
            if L.intersects(h,a.x,a.z,b.x,b.z,0) then
                if math.abs(a.x-h.center.x)>h.size.x/2 or math.abs(a.z-h.center.z)>h.size.z/2 then return false end
                if math.abs(b.x-h.center.x)>h.size.x/2 or math.abs(b.z-h.center.z)>h.size.z/2 then return false end
            end
        end
        return true
    end
    -- Один обратный поиск на выбранную цель. При движении меняется только подход к сети.
    local cache={}
    local function search(goal)
        if cache[goal] then return cache[goal] end
        local costs,nextHop,pending={[goal]=0},{},{[goal]=true}
        while next(pending) do
            local current
            for id in pending do
                if not current or costs[id]<costs[current] then current=id end
            end
            pending[current]=nil
            for id,dist in adj[current] do
                local cost=costs[current]+dist
                if not costs[id] or costs[id]>cost then
                    costs[id],nextHop[id],pending[id]=cost,current,true
                end
            end
        end
        cache[goal]={cost=costs,hop=nextHop}
        return cache[goal]
    end
    local function route(x,z,goal)
        if not nodes[goal] then return {},math.huge end
        local start=point(x,z)
        if L.intersects(L.home,x,z,x,z,0) then start=nodes[if z<13 then "home" else "door"] end
        local lookup=search(goal)
        local best,via,distance,approach=nil,nil,math.huge,math.huge
        for _,edge in edges do
            local a,b=nodes[edge[1]],nodes[edge[2]]
            local dx,dz=b.x-a.x,b.z-a.z
            local t=math.clamp(((start.x-a.x)*dx+(start.z-a.z)*dz)/math.max(0.001,dx*dx+dz*dz),0,1)
            local p=point(a.x+t*dx,a.z+t*dz)
            local d=length(start,p)
            if d>approach+0.001 or not visible(start,p) then continue end
            for _,e in {a,b} do
                local cost=d+length(p,e)+lookup.cost[e.id]
                if d<approach-0.001 or cost<distance then
                    best,via,distance,approach=e,p,cost,d
                end
            end
        end
        if not best then return {},math.huge end
        local out={}
        if start.id and start~=best then table.insert(out,start) end
        if approach>2 and length(via,best)>1 then
            via.id,via.kind="approach","walk"
            table.insert(out,via)
        end
        while best do
            table.insert(out,best)
            best=nodes[lookup.hop[best.id]]
        end
        return out,distance+length(point(x,z),start)
    end
    return {nodes=nodes,targets=targets,edges=edges,route=route}
end

-- Разность прямоугольников. Уже вымощенные пересечения, настил и вода не дублируются.
function L.pavement(path)
    local map=L.graph(path)
    local tiles={}
    local function cut(l,r,b,f,start,kind)
        if r-l<0.05 or f-b<0.05 then return end
        for i=start,#tiles do
            local t=tiles[i]
            if l>=t.r or r<=t.l or b>=t.f or f<=t.b then continue end
            cut(l,t.l,b,f,i+1,kind)
            cut(t.r,r,b,f,i+1,kind)
            cut(math.max(l,t.l),math.min(r,t.r),b,t.b,i+1,kind)
            cut(math.max(l,t.l),math.min(r,t.r),t.f,f,i+1,kind)
            return
        end
        table.insert(tiles,{l=l,r=r,b=b,f=f,kind=kind})
    end
    local function reserve(site)
        local x,z=site.center.x,site.center.z
        local w,d=site.size.x/2,site.size.z/2
        cut(x-w,x+w,z-d,z+d,1,"reserved")
    end
    reserve(L.home)
    for _,shop in L.shops do reserve(shop) end
    for _,zone in L.protected(path) do if zone.kind=="stop" then reserve(zone) end end
    cut(L.river.left,L.river.right,L.river.back,L.river.front,1,"reserved")
    for _,track in L.tracks(path) do
        local top=track.center.z+track.size.z/2
        local back=track.center.z-track.size.z/2
        local x,w=track.center.x,track.size.x/2
        cut(x-w,x+w,back,path.street-4.45,1,"reserved")
        cut(x-w,x+w,path.street+4.45,top,1,"reserved")
    end
    cut(-46,177,path.street-4.45,path.street+4.45,1,"CrossingRoad")
    cut(16.5,28,-4.5,12.5,1,"Pavement")
    for _,edge in map.edges do
        if edge.kind=="indoor" or edge.kind=="platform" then continue end
        local a,b=map.nodes[edge[1]],map.nodes[edge[2]]
        local radius=if edge.kind=="bridge" then 5 else 4
        cut(math.min(a.x,b.x)-radius,math.max(a.x,b.x)+radius,
            math.min(a.z,b.z)-radius,math.max(a.z,b.z)+radius,1,"Pavement")
    end
    return tiles
end
return CityLayout
