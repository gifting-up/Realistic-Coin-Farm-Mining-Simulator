-- На полном стеллаже должны быть доступны все 16 коробок.
local data=Farm.new()
local opened
local room
local calls=0
local function onOpen(p,sku)
    calls+=1
    assert(Farm.unpack(data,sku))
    room.update(data)
end
room=Room.new(1,function(_,id) opened=id end,onOpen,Farm,"ru-RU",Home,Route,District)
room.update(data)
assert(one("Name","Apartment") and one("Name","Bed"))
local root={Position=v(-4,3,-6)}
local player={Character={FindFirstChild=function() return root end},LocaleId="ru",WaitForChild=function() return {} end}
data.cash=10000*600
for _,prod in Farm.catalog do
    assert(Farm.purchase(data,prod.id))
end
room.update(data)
assert(not room.nearBox(player,"pc") and not room.nearBox(player,"desk"))
one("Name","Unpack_desk").Triggered.fire(player)
assert(calls==0)
root.Position=v(-11,3.8,5)
for _,prod in Farm.catalog do
    assert(room.nearBox(player,prod.id),prod.id)
end
local before=#items
for _=1,10 do room.update(data) end
assert(before==#items)
assert(not one("Name","Unpack_pc").Enabled)
one("Name","Unpack_pc").Triggered.fire(player)
assert(calls==0)
one("Name","Unpack_chair").Triggered.fire(player)
assert(calls==1 and one("Name","Box_chair").destroyed)
assert(#find("Name","DeskChair")==2 and #find("Name","Desk")==1 and #find("Name","Case")==1)
assert(not room.nearBox(player,"chair"))
one("Name","Unpack_desk").Triggered.fire(player)
assert(calls==2 and #find("Name","Desk")==2)
assert(one("Name","Unpack_pc").Enabled)
one("Name","Unpack_desk").Triggered.fire(player)
assert(calls==2)
one("Name","Unpack_monitor").Triggered.fire(player)
assert(#find("Name","Monitor")==2 and #find("ActionText","FarmOS")==1)
one("Name","Unpack_pc").Triggered.fire(player)
assert(#find("Name","Case")==2 and #find("ActionText","FarmOS")==1)
one("Name","Unpack_keyboard").Triggered.fire(player)
assert(#find("Name","Keyboard")==2 and #find("ActionText","FarmOS")==1)
one("Name","Unpack_mouse").Triggered.fire(player)
assert(#find("Name","Mouse")==2 and #find("ActionText","FarmOS")==2)
one("Name","Unpack_speaker").Triggered.fire(player)
assert(room.speaker() and #find("Name","PulseS1")==1)
for _,prod in Farm.catalog do
    if prod.kind~="gear" or prod.id=="lounge" then one("Name","Unpack_"..prod.id).Triggered.fire(player) end
end
assert(calls==#Farm.catalog and next(data.boxes)==nil)
for _,prod in Farm.catalog do assert(not room.nearBox(player,prod.id)) end
for i=1,2 do
    for _,kind in {"psu","cpu","ram","gpu"} do
        local id=kind..i
        assert(Farm.fit(data,i,id))
        room.update(data)
        assert(one("Name","Component_"..id))
    end
end
assert(#find("ActionText","FarmOS")==2)
assert(#find("Name","CaseGlass")==2)
local count=#items
for _=1,100 do room.update(data) end
assert(#items==count)
local pc2=one("Name","PC02")
data=Farm.new()
room.update(data)
assert(pc2.destroyed and not room.near(player,2) and not room.speaker())
assert(one("Name","Component_ram1").destroyed)

-- Размер корпуса прежний, память и вентиляторы заданы в физических единицах.
local body=find("Name","Case")[1]
assert(body.Size.X==1.86 and body.Size.Y==4.66 and body.Size.Z==4.01)
local banks=find("Name","RAM")
assert(math.abs(banks[2].Position.Z-banks[1].Position.Z-banks[1].Size.Z-0.3)<1e-5)
assert(#find("Name","Intake")==6 and #find("Name","FormaAir")==1)
local board=find("Name","Mainboard")[1]
local fan=find("Name","Cooler")[1]
assert(board.Position.Y==fan.Position.Y and board.Position.Z==fan.Position.Z)
local card=find("Name","GPU")[1]
assert(card.Position.Y==find("Name","PCIe")[1].Position.Y)
assert(find("Name","PSU")[1].Position.Y<card.Position.Y)
local function overlaps(a,b)
    for _,axis in {"X","Y","Z"} do
        if math.abs(a.Position[axis]-b.Position[axis])>=(a.Size[axis]+b.Size[axis])*0.5-1e-5 then return false end
    end
    return true
end
local modules={board,fan,banks[1],banks[2],card,find("Name","PSU")[1],find("Name","PCIe")[1],find("Name","CaseGlass")[1]}
for i,p in modules do
    for j=i+1,#modules do assert(not overlaps(p,modules[j]),p.Name.." / "..modules[j].Name) end
end
root.Position=v(0,3.8,10)
player.Character.HumanoidRootPart=root
assert(room.apartment.near(player,"door") and not room.apartment.near(player,"sleep"))
local door=one("Name","OakDoor")
local prompt=one("Name","doorPrompt")
assert(prompt.HoldDuration==0.45 and one("Name","sleepPrompt").HoldDuration>prompt.HoldDuration)
room.apartment.toggle(player,"door")
assert(not prompt.Enabled and not door.CanCollide)
room.apartment.step(0.35,player)
assert(not prompt.Enabled and door.CFrame)
local halfway=door.CFrame.Position
assert(halfway.X> -2.64 and halfway.X<0 and halfway.Z<12.66 and halfway.Z>9.7)
room.apartment.step(0.55,player)
assert(math.abs(door.CFrame.Position.X+2.64)<1e-4 and math.abs(door.CFrame.Position.Z-9.7)<1e-4)
assert(prompt.Enabled and not door.CanCollide and prompt.ActionText=="Закрыть")
room.apartment.toggle(player,"door")
room.apartment.step(1,player)
assert((door.CFrame.Position-door.Position).Magnitude<1e-4)
assert(door.CanCollide and prompt.Enabled and prompt.ActionText=="Открыть")
assert(#find("Name","Hinge")==4 and #find("Name","DiningChair")==2 and #find("Name","Hob")==4)
assert(#find("Name","FridgeDoor")==2 and one("Name","ToiletSeat").ClassName=="Seat")
assert(one("Name","AlarmClock") and one("Name","FlushButton"))
assert(#find("Name","SeatBolster")==0 and #find("Name","AirWing")==0)
assert(find("Name","CaseGlass")[1].Position.X>body.Position.X)
assert(find("Name","IdleClock")[1].Text=="14:00")
for _,lamp in find("ClassName","PointLight") do assert(lamp.Brightness<=0.7) end
root.Position=v(-9.8,3.8,26)
assert(not room.outside(player) and room.apartment.near(player,"sleep"))
root.Position=v(-10,3.8,38)
assert(not room.outside(player))
root.Position=v(200,4,0)
assert(room.outside(player))
assert(#find("Name","PlatformSolid")==30)
assert(#find("Name","Footbridge")==3 and #find("Name","Timetable")==6)
assert(#find("Name","BuildingCore")==#Route.blocks and #find("Name","CityTerminal")==2)
for i=1,6 do
    local x,z,side=Route.landing(i)
    root.Position=v(x,4.7,z+3.75)
    assert(room.within(player,i,"board") and room.zone(player)==i and not room.outside(player))
    root.Position=v(x+side*35,6.6,z)
    assert(not room.outside(player) and not room.zone(player))
end
local off=one("Name","kitchenPrompt")
room.apartment.toggle(player,"kitchen")
assert(off.ActionText=="Включить свет")
room.apartment.toggle(player,"kitchen")
assert(off.ActionText=="Выключить свет")
root.Position=v(0,4,10)
room.apartment.toggle(player,"door")
room.apartment.step(1,player)
root.Position=v(0,4,13)
room.apartment.toggle(player,"door")
assert(not door.CanCollide and prompt.ActionText=="Закрыть")
assert(one("Name","Unpack_pc").HoldDuration>find("ActionText","FarmOS")[1].HoldDuration)
assert(find("Name","FanBlade")[1].Axis and find("Name","GPUBlade")[1].Axis)

local attached={}
for _,joint in find("ClassName","WeldConstraint") do
    assert(joint.Part0==joint.Part1.Parent.PrimaryPart and not joint.Part1.Anchored)
    attached[joint.Part1]=true
end
for _,id in {"Hob","OvenHandle","FridgeGrip","ToiletSeat","DiningBack","Lumbar","MouseButton","Armrest","Grip","AlarmClock"} do
    for _,piece in find("Name",id) do assert(attached[piece],id) end
end

local switch=one("Name","bedroomSwitch")
assert(switch.Anchored and not switch.CanCollide and switch.Position.X> -6.9 and switch.Position.X< -4.35)
assert(math.abs(switch.Position.Z-switch.Size.Z/2-20.225)<1e-4)
assert(#find("Name","Drain")==6 and #find("Name","SwanNeck")==24)
local human={}
player.Character.FindFirstChildOfClass=function() return human end
room.ride(player,0)
local seated=root.CFrame.Position
room.ride(player,46)
assert(human.Sit and root.Anchored and (root.CFrame.Position-seated).Magnitude>30)
room.unseat(player)
assert(not human.Sit)

local street=one("Name","StreetDoor")
root.Position=v(-12,3,17)
assert(room.apartment.near(player,"street"))
room.apartment.toggle(player,"street")
room.apartment.step(0.35,player)
assert(street.CFrame.Position.X> -15.65 and street.CFrame.Position.X< -12.9)
room.apartment.step(1,player)
assert(math.abs(street.CFrame.Position.X+12.9)<1e-4 and not street.CanCollide)
root.Position=v(-18,3,17)
assert(room.apartment.near(player,"street") and not room.outside(player))
room.apartment.toggle(player,"street")
room.apartment.step(1,player)
assert(street.CanCollide and (street.CFrame.Position-street.Position).Magnitude<1e-4)
local gate=one("Name","GarageDoor")
local motor=one("Name","RollerSound")
local panels=find("Name","GateSlat")
assert(#panels==9)
root.Position=v(12,4,8)
assert(room.apartment.near(player,"garage"))
room.apartment.toggle(player,"garage")
room.apartment.step(1.2,player)
assert(not gate.CanCollide and gate.CFrame.Position.Y>5 and panels[9].CFrame.Position.X<15)
assert(one("Name","GateClearance").CanCollide)
assert(motor.played==1 and not motor.stopped)
room.apartment.audible(false)
assert(motor.paused)
room.apartment.audible(true)
assert(not motor.paused)
room.apartment.step(1.2,player)
assert(gate.CFrame.Position.Y>10 and motor.stopped and not one("Name","GateClearance").CanCollide)
for _,panel in panels do assert(panel.CFrame.Position.Y>11 and panel.CFrame.Position.Y<12) end
root.Position=v(18.5,4,8)
assert(room.apartment.near(player,"garage"))
room.apartment.toggle(player,"garage")
room.apartment.step(1.3,player)
root.Position=v(15.6,4,4)
room.apartment.step(2,player)
assert(not gate.CanCollide and gate.CFrame.Position.Y>10)
root.Position=v(18.5,4,8)
room.apartment.toggle(player,"garage")
room.apartment.step(3,player)
assert(gate.CanCollide and math.abs(gate.CFrame.Position.Y-0.5)<1e-4)
for _,panel in panels do assert(panel.CanCollide and (panel.CFrame.Position-panel.Position).Magnitude<1e-4) end

-- Пешеходный обход на сетке в один stud. Обе наружные двери открыты.
-- Отбрасываем проёмы уже двух stud и зоны без пола, в том числе русло реки.
local blocked,visited={},{}
local district=one("Name","District")
local function cell(x,z) return (z+394)*400+x+200 end
local function area(x,z,w,d,state)
    for i=math.ceil(x-w/2),math.floor(x+w/2) do
        for j=math.ceil(z-d/2),math.floor(z+d/2) do blocked[cell(i,j)]=state end
    end
end
area(0,-56,384,47,true)
for _,x in Route.bridges do area(x,-56,8,48,nil) end
area(0,12,33,51,true)
for _,b in items do
    if b.Parent==district and b.Position and b.Size and b.CanCollide~=false then
        local y=b.Position.Y
        if y+b.Size.Y/2>1.8 and y-b.Size.Y/2<5.4 then
            area(b.Position.X,b.Position.Z,b.Size.X+2,b.Size.Z+2,true)
        end
    end
end
local queue={cell(-19,17)}
visited[queue[1]]=true
local cursor=1
while cursor<=#queue do
    local at=queue[cursor]
    cursor+=1
    for _,delta in {-1,1,-400,400} do
        local nextCell=at+delta
        local x=nextCell%400-200
        local z=math.floor(nextCell/400)-394
        if x>=-188 and x<=188 and z>=-375 and z<=99 and not blocked[nextCell] and not visited[nextCell] then
            visited[nextCell]=true
            table.insert(queue,nextCell)
        end
    end
end
assert(visited[cell(18,4)] and visited[cell(135,-161)] and visited[cell(139,-313)])
for _,x in Route.bridges do assert(visited[cell(x,-56)]) end
for i,stop in Route.stations do
    room.arrive(player,i)
    local landing=root.CFrame.Position
    assert(visited[cell(math.round(landing.X),math.round(landing.Z))],stop)
end
