-- На полном стеллаже должны быть доступны все 15 коробок.
local data=Farm.new()
local opened
local room
local calls=0
local function onOpen(p,sku)
    calls+=1
    assert(Farm.unpack(data,sku))
    room.update(data)
end
room=Room.new(1,function(_,id) opened=id end,onOpen,Farm,"ru-RU")
room.update(data)
assert(one("Name","Abbey") and not one("Name","Tram").CanCollide)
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
    if prod.kind~="gear" then one("Name","Pick_"..prod.id).MouseClick.fire(player) end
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
