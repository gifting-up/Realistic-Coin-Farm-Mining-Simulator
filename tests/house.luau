-- Сборка дома, свет, перемещение и приближённые лучи. Движок Roblox не запускается.
local profile=Farm.new()
local root,head={},{}
local char={HumanoidRootPart=root,Head=head}
function char:FindFirstChild(name) return self[name] end
local player={Character=char}
local function stand(x,z)
    root.Position=v(x,3.2,z)
    head.Position=root.Position+v(0,1.52,0)
end
local deliveries=0
local r=Room.new(1,function() end,function() deliveries+=1 end,Farm,"ru",Home,Route,District)
local home=r.apartment
r.update(profile)
local function get(name) return one("Name",name) end
local function close(x,y) assert(math.abs(x-y)<0.0001,tostring(x).." / "..tostring(y)) end
local function ancestor(p,name)
    while p do
        if p.Name==name then return true end
        p=p.Parent
    end
    return false
end

-- Прилегание плит и ламелей проверяем по границам, не по цвету или числу объектов.
local rows={}
for _,p in find("Name","FloorTile") do
    local z=p.Position.Z
    if not rows[z] then rows[z]={} end
    table.insert(rows[z],p)
    close(p.Position.Y+p.Size.Y/2,0.03)
end
local depths={}
for center,row in rows do
    table.insert(depths,center)
    table.sort(row,function(a,b) return a.Position.X<b.Position.X end)
    local x=-15.5
    for _,p in row do
        close(p.Position.X-p.Size.X/2,x)
        close(p.Size.Z,row[1].Size.Z)
        x+=p.Size.X
    end
    close(x,15.5)
end
table.sort(depths)
local edge=-12
for _,z in depths do
    local d=rows[z][1].Size.Z
    close(z-d/2,edge)
    edge+=d
end
close(edge,12.5)
for _,n in {"Threshold","FinishFloor"} do
    local p=get(n)
    close(p.Position.Z-p.Size.Z/2,edge)
    close(p.Position.Y+p.Size.Y/2,0.03)
    edge+=p.Size.Z
end
close(edge,36.7)
local slats=find("Name","GateSlat")
table.insert(slats,1,get("GarageDoor"))
edge=0.03
for _,slat in slats do
    close(slat.Position.Y-slat.Size.Y/2,edge)
    close(slat.Size.Z,13)
    edge+=slat.Size.Y
end
close(edge,get("GateSeal").Position.Y-get("GateSeal").Size.Y/2)
local roof=get("Roof")
close(roof.Position.Y-roof.Size.Y/2,13.5)
assert(roof.Size.Z>=50.3 and roof.Size.X>=33 and #find("Name","RoofSlope")==2)
assert(get("PorchStep") and get("PorchRoof") and #find("Name","PlinthBrick")>4)
local panes=0
local faces={}
for _,b in find("Material","Glass") do
    if ancestor(b,"HouseExterior") then
        local p=b.Position
        faces[if p.X>15.5 then "east" elseif p.X< -15.5 then "west" elseif p.Z>36 then "south" else "north"]=true
        panes+=1
    end
end
assert(faces.east and faces.west and faces.south and faces.north)
assert(#find("Name","WindowJamb")==2*panes and #find("Name","WindowTrim")==2*panes)

-- Учитываем сиденья, ручки и видимые детали на высоте прохода.
local function bounds(p)
    local size=p.Size
    local o=p.Orientation
    if o and math.abs(o.Z)==90 then size=v(size.Y,size.X,size.Z)
    elseif o and math.abs(o.Y)==90 then size=v(size.Z,size.Y,size.X) end
    return p.Position-size*0.5,p.Position+size*0.5
end
-- Грани с одной нормалью не могут перекрывать друг друга в одной плоскости.
-- Смежные детали, касающиеся торцами, допустимы.
local facesAt={}
local function inspect(part,axis,u,w,side,at,a,b)
    local key=axis..side..math.round(at*10000)
    local list=facesAt[key] or {}
    for _,other in list do
        assert(math.min(b[u],other.b[u])-math.max(a[u],other.a[u])<1e-4
            or math.min(b[w],other.b[w])-math.max(a[w],other.a[w])<1e-4,
            (part.Name or part.Parent.Name).." / "..(other.p.Name or other.p.Parent.Name).." "..axis)
    end
    table.insert(list,{a=a,b=b,p=part})
    facesAt[key]=list
end
for _,p in items do
    if p.ClassName=="Part" and p.Position and p.Size and p.Transparency~=1
        and not p.Orientation and not p.Shape and not ancestor(p,"District") then
        local a,b=bounds(p)
        for _,side in {"min","max"} do
            local pt=if side=="min" then a else b
            inspect(p,"X","Y","Z",side,pt.X,a,b)
            inspect(p,"Y","Z","X",side,pt.Y,a,b)
            inspect(p,"Z","X","Y",side,pt.Z,a,b)
        end
    end
end
local function walk(x,z,w,d)
    assert(w>=5 and d>=5)
    for _,p in items do
        if p.Position and p.Size and (p.ClassName=="Part" or p.ClassName=="Seat") and not ancestor(p,"District") then
            local a,b=bounds(p)
            if a.Y<8.03 and b.Y>0.15 and a.X<x+w/2-0.001 and b.X>x-w/2+0.001 and a.Z<z+d/2-0.001 and b.Z>z-d/2+0.001 then
                error((p.Name or p.ClassName).." in passage "..x.." / "..z)
            end
        end
    end
end
walk(0,16.98,30,5)
walk(-9.6,22,5,10)
walk(-6.32,27.5,5,13.4)
walk(5.15,24.5,5,14)
walk(12.45,20.55,5,6.6)
walk(11.4,26.8,5,10)
walk(7,3,14,5)
walk(0,4.2,5,15.6)

-- Первая встреченная деталь на луче от головы. Статические прямоугольники
-- имитируют преграды, а не физику цилиндров и MeshPart.
local blocked=false
local casts=0
local function hit(eye,ray,part)
    local a,b=bounds(part)
    local t0,t1=0,1
    for _,axis in {"X","Y","Z"} do
        local u,d=eye[axis],ray[axis]
        if math.abs(d)<1e-5 then
            if u<a[axis] or u>b[axis] then return end
        else
            local l,h=(a[axis]-u)/d,(b[axis]-u)/d
            t0,t1=math.max(t0,math.min(l,h)),math.min(t1,math.max(l,h))
            if t0>t1 then return end
        end
    end
    return t0
end
local first
function workspace:Raycast(eye,ray,params)
    assert(eye==head.Position and params.FilterDescendantsInstances[1]==char and params.FilterType=="Exclude")
    casts+=1
    if blocked then return {Instance=roof} end
    local nearest=2
    first=nil
    for _,p in items do
        if p.Position and p.Size and (p.ClassName=="Part" or p.ClassName=="Seat") and p.CanQuery~=false and not p.destroyed then
            local distance=hit(eye,ray,p)
            if distance and distance<nearest then first,nearest=p,distance end
        end
    end
    return if first then {Instance=first} else nil
end
local function check(id,test)
    blocked=false
    local start=casts
    assert(test(),id.." hidden by "..(first and first.Name or "?"))
    blocked=true
    assert(not test() and casts==start+2,id.." LOS")
    blocked=false
end
local points={door={2,9},doorHall={2,16},street={-12,17},streetOutside={-18,17},
    garage={12,9},garageOutside={19,9},sleep={-10,26},alarm={-7,32},
    bedroom={-7,23},bath={11,23},kitchen={4,23},hall={-5,16},workshop={6,10},
    shelf={-10,-3},wardrobe={-11,23},toilet={12,31},fridge={6,30},freezer={6,30},
    oven={2.3,30},fridgeStore={5,30},cooking={2.3,30},tableFood={0,27}}
for id,pos in points do
    stand(pos[1],pos[2])
    check(id,function() return home.near(player,id) end)
end
for a,b in {door="doorHall",street="streetOutside",garage="garageOutside"} do
    stand(table.unpack(points[a]))
    assert(not home.near(player,b))
    stand(table.unpack(points[b]))
    assert(not home.near(player,a))
end
stand(-5,-6)
check("PC",function() return r.near(player,1) end)
for id,site in CityLayout.shops do
    stand(site.center.x,site.center.z+1)
    check(id,function() return r.atTerminal(player,id) end)
end
for i=1,6 do
    local x,z=Route.landing(i)
    stand(x,z)
    check("T1",function() return r.within(player,i,"board") end)
    stand(x,z-5.7)
    check("exit",function() return r.within(player,i,"exit") end)
end
profile.cash=10000*600
for _,prod in Farm.catalog do assert(Farm.purchase(profile,prod.id)) end
r.update(profile)
for _,prod in Farm.catalog do
    local box=get("Package_"..prod.id)
    stand(-10.2,box.Position.Z)
    check(prod.id,function() return r.nearBox(player,prod.id) end)
end
blocked=true
get("Unpack_desk").Triggered.fire(player)
assert(deliveries==0)
blocked=false
for _,p in find("ClassName","ProximityPrompt") do assert(p.RequiresLineOfSight==true) end

-- Движущаяся створка не становится твёрдой, если персонаж шагнул в проём.
for id,pair in {door={"doorHall","OakDoor"},street={"streetOutside","StreetDoor"},garage={"garageOutside","GarageDoor"}} do
    local other,name=pair[1],pair[2]
    local part=get(name)
    stand(table.unpack(points[other]))
    home.toggle(player,other)
    assert(not get(id.."Prompt").Enabled and not get(other.."Prompt").Enabled)
    home.step(3,player)
    assert(not part.CanCollide and get(other.."Prompt").ActionText=="Закрыть")
    home.toggle(player,other)
    home.step(0.1,player)
    stand(part.Position.X,part.Position.Z)
    home.step(3,player)
    assert(not part.CanCollide and get(id.."Prompt").ActionText=="Закрыть")
    stand(table.unpack(points[id]))
    home.toggle(player,id)
    home.step(3,player)
    assert(part.CanCollide and get(other.."Prompt").ActionText=="Открыть")
end
-- Рука осталась в проёме на последнем шаге. Корень уже вне зоны.
stand(2,9)
local arm=false
function workspace:GetPartBoundsInBox(center,size,params)
    assert(params.FilterType=="Include" and params.FilterDescendantsInstances[1]==char)
    close(center.Position.Z,12.66)
    assert(size.X>=5.6)
    return if arm then {head} else {}
end
home.toggle(player,"door")
home.step(1,player)
local leaf=get("OakDoor")
local grip=find("Name","Grip")[2]
local handle=(leaf.CFrame*CFrame.new(grip.Position-leaf.Position)).Position
assert(2.68-(handle.X+grip.Size.Z/2)>=5)
home.toggle(player,"door")
arm=true
home.step(1,player)
assert(not leaf.CanCollide and get("doorHallPrompt").Enabled)
arm=false
home.toggle(player,"door")
home.step(1,player)
assert(leaf.CanCollide)
workspace.GetPartBoundsInBox=nil
stand(-12,17)
home.toggle(player,"street")
home.step(1,player)
local outside=get("StreetDoor")
for _,h in find("Name","StreetGrip") do
    local pos=(outside.CFrame*CFrame.new(h.Position-outside.Position)).Position
    assert(19.595-pos.Z-h.Size.X/2>=5)
end
home.toggle(player,"street")
home.step(1,player)
stand(12,9)
home.toggle(player,"garage")
for step=1,24 do
    home.step(0.1,player)
    local link=get("DriveArm")
    local carriage=get("Carriage").CFrame.Position
    local pivot=get("DrivePin").CFrame.Position
    local last=slats[#slats].CFrame
    assert(((last*CFrame.new(-0.09,0.5,0)).Position-pivot).Magnitude<0.015)
    close(((link.CFrame*CFrame.new(link.Size.X/2,0,0)).Position-pivot).Magnitude,0)
    close(((link.CFrame*CFrame.new(-link.Size.X/2,0,0)).Position-carriage).Magnitude,0)
    assert(carriage.X>2.44 and carriage.X<14.64)
    for i=2,#slats do
        local top=(slats[i-1].CFrame*CFrame.new(0,0.5,0)).Position
        local bottom=(slats[i].CFrame*CFrame.new(0,-0.5,0)).Position
        assert((top-bottom).Magnitude<0.015)
    end
end
assert(not get("GateClearance").CanCollide and not get("GateClearance").CanQuery)
local fixed,moving=find("Name","ColdHingeFixed"),find("Name","ColdHingeMoving")
assert(#fixed==4 and #moving==4 and #find("Name","ColdHingeLeaf")==4)
for _,id in {"fridge","freezer"} do
    stand(5,30)
    local leaf=get(id.."Prompt").Parent
    home.toggle(player,id)
    for i=1,12 do
        home.step(0.05,player)
        for k,b in moving do
            if b.Parent==leaf.Parent then
                assert(b:GetChildren()[1].Part0==leaf and fixed[k].Anchored)
                local m=leaf.CFrame*CFrame.new(b.Position-leaf.Position)
                close(m.Position.X,fixed[k].Position.X)
                close(m.Position.Z,fixed[k].Position.Z)
                close(m.Position.Y-fixed[k].Position.Y,0.30)
            end
        end
    end
end
home.rest(player,true)
close(root.CFrame.Position.X,get("Bed").Position.X)
home.rest(player,false)
assert(root.CFrame.Position.Z<27 and CityLayout.roomAt(root.CFrame.Position)=="bedroom")

-- Все группы выключены. Готовка и открытые створки не обходят выключатель.
profile.city.food.pastry="oven"
r.update(profile)
local function bulb(id)
    for _,l in get(id):GetChildren() do if l.ClassName=="PointLight" then return l.Enabled end end
end
assert(bulb("OvenBulb") and bulb("freezerBulb") and bulb("fridgeBulb"))
local groups={"workshop","hall","bedroom","bath","kitchen"}
for _,id in groups do
    assert(home.toggle(player,id) and profile.city.lights[id]==false)
    assert(get(id.."Prompt").ActionText=="Включить свет")
end
for _,sku in {"desk","pc","monitor","keyboard","mouse","speaker"} do
    assert(Farm.unpack(profile,sku))
    r.update(profile)
end
assert(#find("Name","Monitor")==2)
local function unlit()
    for _,p in items do
        if not ancestor(p,"District") then
            if p.ClassName=="PointLight" then assert(p.Enabled==false,p.Parent.Name or "?") end
            assert(p.Material~="Neon",p.Name or "?")
        end
    end
end
unlit()
home.audible(false)
home.audible(true)
profile.city.food.pastry=""
local before=profile.cash
assert(Farm.load(profile) and Farm.load(profile) and profile.cash==before)
for _,id in groups do assert(profile.city.lights[id]==false) end
r.update(profile)
unlit()
for _,id in groups do
    assert(home.toggle(player,id) and profile.city.lights[id])
    assert(get(id.."Prompt").ActionText=="Выключить свет")
end
assert(bulb("freezerBulb") and bulb("fridgeBulb") and not bulb("OvenBulb"))
assert(get("WorkbenchBar").Material=="Neon" and get("TaskStrip").Material=="Neon")
for _,id in groups do assert(home.toggle(player,id)) end
unlit()
local loaded=Farm.new()
loaded.city.lights=nil
loaded.city.light="night"
assert(Farm.load(loaded))
for _,id in groups do assert(loaded.city.lights[id]) end
local four=Room.new(4,function() end,function() end,Farm,"en",Home,Route,District)
four.update(profile)
unlit()
r.update(loaded)
assert(find("Name","WorkshopLight")[1].Material=="Neon" and find("Name","WorkshopLight")[3].Material~="Neon")
assert(find("Name","TaskStrip")[1].Material=="Neon" and find("Name","TaskStrip")[2].Material~="Neon")
local lighting={}
local tick=World.new(four.spawn.Position,Route,Transit,lighting,workspace.Terrain)
local base=v(Route.spacing*3,0,0)
for _,t in {600,1320} do
    tick(t,0,nil,profile.city.lights,base+v(20,3,4))
    local normal=lighting.Ambient[1]
    for _,id in groups do
        local pos=base+v(points[id][1],3,points[id][2])
        tick(t,0,nil,profile.city.lights,pos)
        assert(lighting.Ambient[1]<normal/3 and lighting.ExposureCompensation<0)
        tick(t,0,nil,loaded.city.lights,pos)
        close(lighting.Ambient[1],normal)
    end
    tick(t,0,nil,profile.city.lights,base+v(6,3,10))
    tick(t,0,nil,profile.city.lights,base+v(20,3,4))
    close(lighting.Ambient[1],normal)
end
