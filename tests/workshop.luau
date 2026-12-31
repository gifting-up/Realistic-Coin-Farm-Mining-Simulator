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
room=Room.new(1,function(_,id) opened=id end,onOpen,Farm,"ru-RU",Home)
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
one("Name","Pick_desk").MouseClick.fire(player)
assert(calls==0)
root.Position=v(-11,3.8,5)
for _,prod in Farm.catalog do
    assert(room.nearBox(player,prod.id),prod.id)
end
local before=#items
for _=1,10 do room.update(data) end
assert(before==#items)
assert(not one("Name","Unpack_pc").Enabled)
one("Name","Pick_pc").MouseClick.fire(player)
assert(calls==0)
one("Name","Unpack_chair").Triggered.fire(player)
assert(calls==1 and one("Name","Box_chair").destroyed)
assert(#find("ClassName","Seat")==2 and #find("Name","Desk")==1 and #find("Name","Case")==1)
assert(not room.nearBox(player,"chair"))
one("Name","Pick_desk").MouseClick.fire(player)
assert(calls==2 and #find("Name","Desk")==2)
assert(one("Name","Unpack_pc").Enabled)
one("Name","Pick_desk").MouseClick.fire(player)
assert(calls==2)
one("Name","Unpack_monitor").Triggered.fire(player)
assert(#find("Name","Monitor")==2 and #find("ActionText","FarmOS")==1)
one("Name","Unpack_pc").Triggered.fire(player)
assert(#find("Name","Case")==2 and #find("ActionText","FarmOS")==1)
one("Name","Unpack_keyboard").Triggered.fire(player)
assert(#find("Name","Keyboard")==2 and #find("ActionText","FarmOS")==1)
one("Name","Pick_mouse").MouseClick.fire(player)
assert(#find("Name","Mouse")==2 and #find("ActionText","FarmOS")==2)
one("Name","Pick_speaker").MouseClick.fire(player)
assert(room.speaker() and #find("Name","PulseS1")==1)
for _,prod in Farm.catalog do
    if prod.kind~="gear" or prod.id=="lounge" then one("Name","Pick_"..prod.id).MouseClick.fire(player) end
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
room.apartment.toggle(player)
assert(one("Name","SlidingDoor").Position.X< -6)
root.Position=v(-9.8,3.8,26)
assert(not room.outside(player) and room.apartment.near(player,"sleep"))
root.Position=v(-10,3.8,38)
assert(room.outside(player))
