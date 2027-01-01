-- Снимок размера сцены. Считаем вызовы Instance.new в имитации, это не замер памяти.
local data=Farm.new()
local room=Room.new(1,function() end,function() end,Farm,"ru-RU",Home,Route,District)
room.update(data)
for _,part in items do
    if part.ClassName=="Part" and part.Transparency~=1 then assert(part.Color and part.Size,part.Name or "Part") end
end
local count=#items
print("Mock Room, one PC",count)
-- Владелец убрал стенд целиком. В проёме за столом не остаётся отдельных инструментов.
assert(#find("Name","Pegboard")==0 and #find("Name","ToolFrame")==0)
for _,id in {"Meter","Probe","CableDrum","PlierHandle","DrillHead","Bit","HammerHead","PartsTray","HexKey","DriverGrip"} do
    assert(#find("Name",id)==0,id)
end
for _,p in one("Name","ServiceEquipment"):GetChildren() do
    local loc=p.Position
    assert(not (loc and loc.Y>7.8 and loc.X<0 and loc.Z< -11.2),p.Name)
end
assert(one("Name","ServiceBench") and one("Name","AlpenetRouter"))
assert(one("Name","TopMesh").Transparency>0)
assert(#find("Name","RJ45")==8 and #find("Name","Antenna")==3)
assert(#find("Name","RackServer")==2 and #find("Name","DriveCaddy")==8)
assert(one("Name","ServerRack").Position.X>10 and one("Name","UPS"))
assert(#find("Name","DataPort")==6 and one("Name","Ethernet") and one("Name","HexGuard"))
local motherboard=one("Name","Mainboard")
assert(motherboard.Color[2]>motherboard.Color[1] and #find("Name","PCBMount")==4)
assert(one("Name","SocketFrame").Position.Y==one("Name","CPU").Position.Y)
assert(#find("Name","DIMM")==2 and #find("Name","ThermalFin")==5)
assert(one("Name","RackWatts").Text:find("0 W"))
Farm.command(data,"power",1)
room.update(data)
assert(one("Name","RackWatts").Text:find("100 W"))
Farm.command(data,"mode",1)
room.update(data)
assert(one("Name","RackWatts").Text:find("200 W"))
for _=1,10 do room.update(data) end
assert(count==#items)
local tick,quality=World.new(room.spawn.Position,Route,Transit,{},workspace.Terrain)
local city=#items
print("Mock World",city-count)
local people=Residents.new(Vector3.zero,Route,CityLayout,CityLayout.graph(Route))
local populated=#items
print("Mock Residents",populated-city)
local root={Position=v(19,3,4)}
local avatar={Character={FindFirstChildOfClass=function() return nil end,FindFirstChild=function() return root end}}
for i=1,60 do
    local low=i%2==0
    quality(low)
    tick(i,0)
    people(i,root.Position,low)
    room.transportStep(avatar,i,"walk",false)
    if i%10==0 then root.Position=v(-5,3,-161) else root.Position=v(19,3,4) end
end
assert(#items==populated)
assert(room.atTerminal(avatar,"grocery") and not room.atTerminal(avatar,"hardware"))
root.Position=v(-5,3,-171)
assert(not room.atTerminal(avatar,"grocery"))
root.Position=v(Route.spacing-5,3,-161)
assert(not room.atTerminal(avatar,"grocery"))
root.Position=v(-5,-4,-56)
assert(room.swimming(avatar) and not room.outside(avatar))
assert(room.rescue(avatar) and root.CFrame.Position.Z== -26)
root.Position=v(-5,-4,-65)
assert(room.rescue(avatar) and root.CFrame.Position.Z== -86)
root.Position=v(0,3,0)
assert(not room.rescue(avatar))
data.cash=10000*600
for _,sku in {"desk","pc","monitor","keyboard","mouse","chair","speaker"} do
    assert(Farm.purchase(data,sku) and Farm.unpack(data,sku))
end
room.update(data)
assert(#find("Name","TopMesh")==2 and #find("Name","Ethernet")==2 and #find("Name","DIMM")==4)
Farm.command(data,"power",2)
room.update(data)
assert(one("Name","RackWatts").Text:find("350 W"))
for i=1,2 do
    Farm.command(data,"power",i)
    for _,kind in {"psu","cpu","ram","gpu"} do
        local id=kind..i
        assert(Farm.purchase(data,id) and Farm.unpack(data,id) and Farm.fit(data,i,id))
        room.update(data)
        assert(one("Name","Component_"..id))
    end
    Farm.command(data,"power",i)
    room.update(data)
end
assert(one("Name","RackWatts").Text:find(tostring(Farm.watts(data.pcs[1],1)+Farm.watts(data.pcs[2],2)).." W"))
