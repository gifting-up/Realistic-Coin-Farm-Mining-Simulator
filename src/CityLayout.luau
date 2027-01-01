-- План в stud относительно начала личного города. Смещение слота добавляет создатель Part.
local CityLayout={debug=false}
local L=CityLayout
L.bounds={left=-191,right=191,back=-319,front=87,ceiling=120}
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

L.road={left=-182,right=187}
L.gate=lot("gate","clear",22,4,12,12,17)
L.home=lot("garage","home",0,12.15,33,20.745,50.3)
-- Внутренние границы в stud, без смещения слота. Перегородки задают
-- и геометрию, и допустимые зоны взаимодействий, и затемнение камеры.
L.dividers={bedroom=-3.55,bath=8.65,hall=20,garage=13}
function L.roomAt(p)
    if not p or math.abs(p.X)>15.5 or p.Z< -12 or p.Z>36.7 or p.Y<0.03 or p.Y>=13.5 then return nil end
    if p.Z<L.dividers.garage then return "workshop" end
    if p.Z<L.dividers.hall then return "hall" end
    if p.X<L.dividers.bedroom then return "bedroom" end
    if p.X>L.dividers.bath then return "bath" end
    return "kitchen"
end
L.abbey=lot("abbey","landmark",-29.62,-98.4,11.556,16.506,12.6)
L.tower=lot("tower","landmark",8,-98.4,8.496,30.6,8.28)
L.piers={lot("pier","pier",-107,-37,12,1,10),lot("pier2","pier",132,-36,22,1,8)}
function L.bollard(id,side,shore)
    local site=L.piers[id]
    return Vector3.new(site.center.x+side*(site.size.x/2-0.48),0.62,
        site.center.z+(if shore then 1 else -1)*(site.size.z/2-0.54))
end
-- Дома и дворы занимают ячейки между проездами. Размеры фасадов в stud.
-- На южной стороне двора вход обращён к ближайшей поперечной улице.
L.houses,L.blocks,L.gardens,L.parking={},{},{},{}
local function block(kind,x,z,w,d)
    local site=lot(kind..(#L.blocks+1),kind,x,z,w,0.12,d)
    table.insert(L.blocks,site)
    return site
end
local function house(x,z,w,d,reverse,style,floors)
    local i=#L.houses+1
    local kind=style or (1+(i*3+math.floor(i/4))%5)
    local levels=floors or (if i%3==0 then 3 else 2)
    local site=lot("linden"..i,"house",x,z,w,levels*11.4,d,if reverse then math.pi else 0)
    site.style,site.levels=kind,levels
    site.steps=point(x,z+(if reverse then -1 else 1)*(d/2+1.65))
    table.insert(L.houses,site)
end
local function park(x,z,w,d)
    local site=block("garden",x,z,w,d)
    table.insert(L.gardens,{x=x,z=z,w=w,d=d,id=site.id})
end
local function parking(x,z,w,d,reverse)
    local site=block("parking",x,z,w,d)
    site.reverse=reverse
    table.insert(L.parking,site)
end
local function square(x,z,w,d) block("square",x,z,w,d) end
-- Старый город. Два ряда разного масштаба, садовые разрывы и торговая площадь.
local west={{-160,23},{-132,23},{-96.5,22},{-69.5,22},{-32.5,24}}
for i,p in west do
    local x,w=p[1],p[2]
    block("court",x,-130,w+2.4,29)
    house(x,-134,w,18,false,i,if i==3 or i==4 then 3 else 2)
    if i~=2 then
        block("court",x,-192,w+2.4,29)
        house(x,-191,w-1,18,true,6-i,if i==3 then 4 else 3)
    end
    if i~=3 then
        block("court",x,-230,w+2.4,29)
        house(x,-233,w,19,false)
    end
end
parking(-146,-156,54,20,true)
park(-83,-156,52,20)
square(-32.5,-156,30,20)
park(-132,-192,25,29)
park(-96.5,-230,24,29)
-- Внутри кольца T1 сплошной пешеходный бульвар ведёт от моста к фонтану.
for _,x in {52,85} do
    block("court",x,-133,19,35)
    house(x,-136,16.6,22,false,if x==52 then 2 else 4)
    if x==52 then park(x,-191,19,28)
    else
        block("court",x,-191,19,28)
        house(x,-191,16,17,true,3,3)
    end
    square(x,-159,19,14)
end
-- Шесть торговых и городских касс объединены в два коротких квартала.
for _,z in {-131,-231} do
    for _,x in {5,132,166} do block("arcade",x,z,27,30) end
end
parking(4,-157,26,19,true)
parking(132,-157,26,19,true)
park(166,-157,25,19)
for _,x in {4,132,166} do
    block("court",x,-191,25,29)
    house(x,-191,21,17,true)
end
-- Верхняя терраса и лес у разворотной петли.
square(69,-234,49,35)
park(31,-306,23,23)
park(68,-310,49,13)
park(105.5,-306,23,23)
park(69,-260,29,14)
park(-146,-263,53,28)
parking(-83,-262,50,27,true)
park(-32.5,-262,29,28)
square(4,-263,25,28)
park(132,-262,25,28)
parking(166,-263,26,29,true)
for _,x in {-160,-132,-96.5,-69.5,-32.5,3,132,166} do
    block("court",x,-301,25,27)
    house(x,-302,21.5,18,false,nil,2)
end
-- Площадки вдоль северного берега, между ними просветы на мосты и башни.
park(-146,-98.5,53,15)
square(-83,-98.5,52,15)
square(-30,-98.5,30,15)
square(2,-98.5,22,15)
park(52,-98.5,19,15)
square(85,-98.5,19,15)
square(129,-98.5,34,15)
park(171,-98.5,21,15)
-- Южный берег. Лодочный двор, жилые улочки, парк Seepark и сквер у Hof.
park(-146,-2,53,26)
square(-83,-4,52,34)
park(-37,0,20,37)
for _,x in {-160,-132,-96.5,-69.5} do
    block("court",x,34,25,29)
    house(x,37,21,19,true)
end
parking(-146,66,54,26,false)
park(-83,66,52,26)
block("court",-37,33,20,24)
house(-37,35,16,16,true)
park(-26,64,39,30)
block("court",7,64,25,30)
house(7,66,22,20,true,1,2)
park(52,-4,19,29)
square(85,-4,19,29)
square(68,35,48,34)
park(69,59,27,13)
park(32,80.5,15,12)
park(103,80.5,11,12)
park(142,34,31,31)
parking(169,33,20,30,false)
square(168,-6,16,30)
square(121,-6,13,28)
park(141,-7,8,27)
for _,x in {121,149,175} do
    block("court",x,69,24,29)
    house(x,71,20,18,true)
end
-- Зелёная граница между последней улицей и склонами по краю слота.
for _,strip in {{-187,10},{189.5,5}} do
    block("greenbelt",strip[1],-202,strip[2],236)
    block("greenbelt",strip[1],31,strip[2],114)
end
L.shops={}
for _,spec in {{"market",132,-132},{"civic",132,-232},{"grocery",5,-132},
    {"toys",5,-232},{"clothes",166,-232},{"hardware",166,-132}} do
    local id,x,z=table.unpack(spec)
    local site=lot(id,"shop",x,z,25.8,14.4,18)
    site.cashier=point(x,z-5.8)
    site.counter=point(x,z-3)
    site.opening={x=8.3,y=10.4}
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

-- Габариты задаются вместе с опорами. Суда проверяются по тем же объёмам.
function L.waterWorks(path)
    local list={}
    local function span(kind,x,z,w,d,lo,hi)
        local p=lot(kind..(#list+1),kind,x,z,w,hi-lo,d)
        p.y=(lo+hi)/2
        table.insert(list,p)
    end
    local bed=L.river.bottom
    for _,x in path.bridges do
        for _,k in {-1,1} do
            local leg=x+k*3.97
            span("BridgeBeam",leg,-56,1,48,-1.89,-1.03)
            for _,z in {-69,-43} do
                span("BridgePile",leg,z,1.22,1.32,bed,-2.62)
            end
        end
        for _,z in {-69,-43} do span("BridgeCapBeam",x,z,9.3,1.5,-2.62,-1.89) end
    end
    for _,site in L.piers do
        for _,k in {-1,1} do
            local x,z=site.center.x+k*(site.size.x/2-1.05),site.center.z
            span("PierJoist",x,z,1.14,site.size.z,-1.58,-0.91)
            for _,side in {-1,1} do
                span("PierPile",x,z+side*(site.size.z/2-1),1.1,1.15,bed,-1.58)
            end
        end
    end
    for _,t in L.tracks(path) do
        local x=t.center.x
        for _,z in {-70,-56,-42} do
            span("RailPier",x,z,6.6,2.4,bed,-2.28)
            span("PierHead",x+t.outer*0.325,z,14.45,2.8,-2.28,-1.41)
            span("Bearing",x,z,7.8,2.64,-1.41,-1.125)
            for _,k in {-1,1} do span("WingBearing",x+k*5.8,z,1.85,2.2,-1.41,-1.22) end
        end
    end
    return list
end

L.lookouts={point(-158,-20),point(68,44)}
L.fountain=lot("fountain","landmark",68,-236,14,9,12)
L.bikes={point(-39,-154),point(80,26),point(76,-158),point(-88,-98)}
L.trees={}
local function tree(x,z,base)
    if x<=-182 or x>=187 then base=0.055 end
    local seed=(math.abs(x*146+z*218)+31*#L.trees)%997
    seed=math.floor(seed)
    local kind=({"linden","birch","fir"})[1+seed%3]
    local h=16.25+seed%48/4
    local trunk=h*(if kind=="fir" then 0.39 else 0.46)
    table.insert(L.trees,{x=x,z=z,seed=seed,kind=kind,base=base or -0.02,height=h,
        trunk=trunk,width=0.84+h*0.022,angle=seed*0.31,lean=(seed%13-6)*0.012})
end
for _,g in L.gardens do
    local count=math.max(1,math.floor(g.w/11))
    for _,side in {-1,1} do
        for n=1,count do tree(g.x+g.w*((n-0.5)/count-0.5),g.z+g.d*0.32*side,0.52) end
    end
end
for _,x in {-183,-161,-138,-114,-88,-62,-36,-13,9,149,182} do
    tree(x,-316)
end
for _,x in {-187,188} do
    for _,z in {76,49,23,-6,-99,-135,-177,-219,-253,-292} do tree(x,z) end
end
for _,x in {55,83} do
    tree(x,85)
end
for _,x in {50,86} do
    for _,z in {-246,-223,25,46} do tree(x,z,0.055) end
end
function L.trunk(t)
    local r=t.trunk*math.sin(t.lean)
    return t.x-r*math.cos(t.angle),t.base+t.trunk*math.cos(t.lean),t.z+r*math.sin(t.angle)
end

-- Улицы, мосты и съезды используют одну сеть. Станции добавляются после расчёта Route.
function L.graph(path)
    local nodes,edges={},{}
    local function node(id,x,z,kind)
        local p={id=id,x=x,z=z,kind=kind or "walk"}
        nodes[id]=p
        return id
    end
    local function link(a,b,kind)
        if not kind then
            local x1,x2=nodes[a].x,nodes[b].x
            local left,right=path.track.west,path.track.east
            if (x1-left)*(x2-left)<0 or (x1-right)*(x2-right)<0 then kind="crossing" end
        end
        table.insert(edges,{a,b,kind=kind or "walk"})
    end
    local function line(...)
        local ids={...}
        for i=2,#ids do link(ids[i-1],ids[i]) end
    end
    local west,middle,east=table.unpack(path.bridges)
    for i,x in path.bridges do
        link(node("n"..i,x,-86,"bridge"),node("s"..i,x,-26,"bridge"),"bridge")
    end
    line(node("westEnd",-178,-26),node("look",-158,-26),node("wharf",-114,-26),node("moor",-107,-26),"s1",
        node("bank1",-28,-26),node("yard",-22,-26),node("bank2",10,-26),node("side",18,-26))
    line("yard",node("toDoor",-22,16),node("door",-22,17),node("corner",-22,43),node("court",22,43),node("south",22,12),
        node("home",22,4,"home"),node("entry",22,-3))
    line("side",node("hofWalk",18,-3),"entry")
    line("s2",node("island",middle,12),node("tramView",middle,L.lookouts[2].z-5))
    line("look",node("riverView",L.lookouts[1].x,L.lookouts[1].z-4))
    line("s3",node("lake",east,12))
    line("south","island",node("tramWalk",94,12),node("safeCross",94,-6),
        node("eastSide",120,-6),node("shoreEast",120,12),node("promenade",132,12),"lake")
    line("shoreEast",node("parkEntrance",120,34),node("park",142,34))
    line("s1",node("orchardEntrance",west,16),node("westAlley",west,51),node("southEnd",west,79))
    line("westEnd",node("westLane",-178,16),node("westCourt",-178,51),node("westPark",-178,79))
    line("wharf",node("marina",-114,16),node("green",-114,51),node("pathEnd",-114,79))
    line("westLane","marina","orchardEntrance","toDoor")
    line("westCourt","green","westAlley")
    line("lake",node("eastWalk",183,12),node("eastLane",183,54),node("eastHomes",120,54),"parkEntrance")
    line("promenade",node("quay",132,-26),"s3")
    for i,p in L.piers do
        link(if i==1 then "moor" else "quay",node(p.id,p.center.x,p.center.z,"pier"),"pier")
    end
    line(node("oldWest",-178,-86),node("oldWharf",-114,-86),"n1",node("bank3",-28,-86),
        node("bank4",10,-86),node("ufer",18,-86),"n2","n3",node("oldEast",183,-86))
    local spine={{1,-178},{14,-114},{2,west},{15,-13},{6,middle},{8,149},{16,183}}
    for _,rowSpec in {{"first",-111},{"cross",path.street},{"last",-211}} do
        local name,z=table.unpack(rowSpec)
        local xs={{1,-178},{14,-114},{2,west},{15,-13},{3,5},{4,18},{5,24},{6,middle},{7,113},
            {9,132},{8,149},{11,east},{12,166},{16,183}}
        local previous
        for _,entry in xs do
            local index,x=table.unpack(entry)
            local id=node(name..index,x,z)
            if previous then link(previous,id) end
            previous=id
        end
    end
    for _,p in spine do
        local n=p[1]
        line("first"..n,"cross"..n,"last"..n)
    end
    line("oldWest","first1")
    line("oldWharf","first14")
    line("oldEast","first16")
    line("n1","first2")
    line("n2","first6")
    line("n3","first11")
    line("ufer","first4")
    line("last6",node("plaza",68,-218),node("square",68,-226))
    line("plaza",node("museumLane",57,-218),node("hillCourt",57,-260),node("upperGrove",69,-260))
    line("tramView",node("viewLane",58,39),node("limeWalk",58,59),node("turnGarden",69,59))
    local function terrace(prefix,pairs)
        local last
        for _,spec in pairs do
            local n,x=table.unpack(spec)
            local id=node(prefix..n,x,-282)
            if n~=4 then line("last"..n,id) end
            if last then link(last,id) end
            last=id
        end
    end
    terrace("hill",{{1,-178},{14,-114},{2,west},{15,-13},{4,18}})
    terrace("hill",{{8,149},{16,183}})
    for id,road in {market="first9",hardware="first12",grocery="first3",
        toys="last3",clothes="last12",civic="last9"} do
        local shop=L.shops[id]
        local x=shop.entrance.x
        local door=node(id.."Door",x,shop.entrance.z,"entrance")
        link(road,node(id.."Walk",x,shop.sidewalk.z))
        link(id.."Walk",door)
        link(door,node(id,x,shop.center.z,"shop"),"indoor")
    end
    for i,name in path.stations do
        local x,z,side=path.landing(i)
        x-=side*1.25
        local endZ=z+(if i==6 then -16 else 16)
        local step=node(name.."Step",x,endZ,"stairs")
        local road=({"entry","first5","last5","last7","first7","eastSide"})[i]
        local bend=node(name.."Approach",if i==6 then 120 else x,if i==6 then endZ else nodes[road].z,"walk")
        line(road,bend,step)
        link(step,node(name,x,z,"stop"),"platform")
    end
    -- Короткие ответвления к ступеням жилых домов разрезают улицу в
    -- фактической точке примыкания. Они не ведут через декоративную дверь.
    link("hill8",node("eastTerrace",117,-282))
    line("hill4",node("vineyard",18,-306),node("hillPark",31,-306))
    line("eastTerrace",node("northCourt",117,-306),node("crest",105.5,-306))
    link("court",node("hofLane",22,51))
    link("hofLane",node("westHof",0,51))
    local function junction(x,z,id)
        for key,p in nodes do
            if math.abs(p.x-x)<0.001 and p.z==z then return key end
        end
        for i,edge in edges do
            local a,b=nodes[edge[1]],nodes[edge[2]]
            if a.z==z and b.z==z and (a.x-x)*(b.x-x)<0 then
                table.remove(edges,i)
                node(id,x,z)
                link(a.id,id)
                link(id,b.id)
                return id
            end
        end
        error("Нет примыкания "..id)
    end
    for _,h in L.houses do
        local x,z=h.center.x,h.center.z
        local lineZ=if z< -270 then -282 elseif z< -170 then -211 elseif z< -80 then -111
            elseif z<50 then 16 elseif x>110 then 54 else 51
        local foot=h.entrance.z+3.3*math.cos(h.yaw)
        local at=junction(x,lineZ,h.id.."Street")
        link(at,node(h.id.."Path",x,foot,"porch"),"frontWalk")
    end
    return {nodes=nodes,edges=edges}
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
        cut(x-w,x+w,back,path.street-path.gate.halfRoad,1,"reserved")
        cut(x-w,x+w,path.street+path.gate.halfRoad,top,1,"reserved")
    end
    cut(L.road.left,L.road.right,path.street-path.gate.halfRoad,path.street+path.gate.halfRoad,1,"CrossingRoad")
    cut(16.5,28,-4.5,12.5,1,"Pavement")
    for _,edge in map.edges do
        if edge.kind=="indoor" or edge.kind=="platform" then continue end
        local a,b=map.nodes[edge[1]],map.nodes[edge[2]]
        if edge.kind=="frontWalk" then
            cut(a.x-3.9,a.x+3.9,math.min(a.z,b.z),math.max(a.z,b.z),1,"DoorPath")
            continue
        end
        local radius=if edge.kind=="bridge" then 5 else 4
        cut(math.min(a.x,b.x)-radius,math.max(a.x,b.x)+radius,
            math.min(a.z,b.z)-radius,math.max(a.z,b.z)+radius,1,"Pavement")
    end
    return tiles
end
return CityLayout
