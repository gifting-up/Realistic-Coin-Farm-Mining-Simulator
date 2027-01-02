-- Снимок серверного интерьера. Luau-макет не решает WeldConstraint сам:
-- переносим исходные смещения от реального Part0 вручную.
local room=Room.new(1,function() end,function() end,Farm,"ru",Home,Route,District)
local home=room.apartment
local data=Farm.new()
data.city=nil
assert(Farm.load(data) and Farm.load(data))
room.update(data)
local function get(name) return one("Name",name) end
local function near(a,b) assert(math.abs(a-b)<0.0001,tostring(a).." / "..tostring(b)) end
local function live(name)
    local list={}
    for _,obj in find("Name",name) do
        local p=obj
        while p and not p.destroyed and p~=workspace do p=p.Parent end
        if p==workspace then table.insert(list,obj) end
    end
    return list
end
local joints={}
for _,w in find("ClassName","WeldConstraint") do
    assert(not joints[w.Part1])
    joints[w.Part1]=w.Part0
end
local fittings=get("Fittings")
for _,p in items do
    if p.Parent==fittings then
        assert(p.CanCollide==false and p.CanTouch==false and p.CanQuery==false and p.CastShadow==false,p.Name)
    end
end
assert(#find("Name","SeatPivot")==2 and get("ToiletSeat").Transparency==1)
local top=get("ServiceBench")
assert(top.Transparency==1 and #find("Name","BeechPlank")==5)
near(get("VisePlate").Position.Y-get("VisePlate").Size.Y/2,top.Position.Y+top.Size.Y/2)
assert(#find("Name","SpindleStop")==2 and #find("Name","BaseNut")==4 and #find("Name","JawKnurl")==18)
assert(#find("Name","RackFoot")==4 and #find("Name","UprightFlange")==4)
for _,id in {"KnuckleBolt","GripCollar"} do
    for _,p in find("Name",id) do assert(joints[p] and not p.CanQuery and not p.CanTouch,id) end
end
local entry=get("StreetDoor")
assert(entry.Transparency==1 and #find("Name","StreetPane")==3)
for _,pane in find("Name","StreetPane") do
    assert(joints[pane]==entry and pane.Transparency>0 and pane.Transparency<1)
    for _,p in entry.Parent:GetChildren() do
        if p~=entry and p~=pane and p.ClassName=="Part" then
            local d=p.Position-pane.Position
            assert(math.abs(d.Y)>=(pane.Size.Y+p.Size.Y)/2-0.0001 or math.abs(d.Z)>=(pane.Size.Z+p.Size.Z)/2-0.0001)
        end
    end
end
local water=get("BowlWater")
for _,p in find("Name","BowlSection") do
    assert(p.Orientation.X>0 and p.Orientation.X<40)
    local delta=p.Position-water.Position
    assert(math.sqrt(delta.X^2+delta.Z^2)-p.Size.Z/2>0.48)
end
-- Через каждые полградуса в плане должен быть материал сиденья, центр пуст.
local rim=find("Name","RimSeat")
for i=0,719 do
    local a=i*math.pi/360
    local point=v(12.2+1.021*math.sin(a),2.06,33.54+1.293*math.cos(a))
    local hit=false
    for _,p in rim do
        local yaw=math.rad(p.Orientation.Y)
        local d=point-p.Position
        if math.abs(d.X*math.cos(yaw)-d.Z*math.sin(yaw))<=p.Size.X/2
            and math.abs(d.X*math.sin(yaw)+d.Z*math.cos(yaw))<=p.Size.Z/2 then hit=true; break end
    end
    assert(hit,i)
end
assert(#find("Name","BurnerRing")==4 and #find("Name","BurnerCap")==4 and #find("Name","PanRest")==16)
assert(#find("Name","HandleStand")==2 and #find("Name","ColdHandlePost")==4)
for _,name in {"Basin","Washbasin"} do
    local b=get(name)
    for _,p in items do
        if p.ClassName=="Part" and p.Position and p.Size and p.Transparency~=1 then
            local d=p.Position-b.Position
            if math.abs(d.X)<p.Size.X/2 and math.abs(d.Z)<p.Size.Z/2 then
                assert(math.abs(d.Y-0.31)>=p.Size.Y/2,p.Name or name)
            end
        end
    end
end
local front=math.huge
for _,p in find("Name","RackTrim") do front=math.min(front,p.Position.Z-p.Size.Z/2) end
for _,id in {"fridge","freezer","oven"} do
    local leaf=get(id.."Prompt").Parent
    local initial=leaf.Position
    local duration=if id=="oven" then 0.53 else 0.58
    local handles,pockets=0,0
    for _,p in leaf.Parent:GetChildren() do
        if p.ClassName=="Part" and p~=leaf then
            assert(joints[p]==leaf,p.Name)
            if p.Name=="HandleStand" or p.Name=="ColdHandlePost" then handles+=1 end
            if p.Name=="DoorPocket" then pockets+=1 end
        end
    end
    assert(handles==2 and pockets==(if id=="oven" then 0 elseif id=="freezer" then 1 else 3))
    for _,opening in {true,false} do
        home.toggle({},id)
        for step=1,20 do
            home.step(if step==20 then duration/10 else duration/20,{})
            local pose=leaf.CFrame
            for _,p in leaf.Parent:GetChildren() do
                if p.Name=="DoorPocket" or p.Name=="PocketRail" or p.Name=="PocketEnd" then
                    for _,a in {-1,1} do
                        for _,b in {-1,1} do
                            local point=p.Position-initial+v(a*p.Size.X/2,0,b*p.Size.Z/2)
                            assert((pose*CFrame.new(point)).Position.Z<front)
                        end
                    end
                elseif p.Name=="OvenHandle" then
                    assert((pose*CFrame.new(p.Position-initial)).Position.Y>0.15)
                end
            end
            if step==10 then assert((pose.Position-initial).Magnitude>0.7 and leaf.CanCollide==false) end
        end
        if opening then assert(leaf.CFrame.Position.Z<32.3)
        else near((leaf.CFrame.Position-initial).Magnitude,0); assert(leaf.CanCollide) end
    end
end
local tray=get("BakingTray")
near(tray.Position.Y-tray.Size.Y/2,find("Name","OvenGrate")[1].Position.Y+0.03)
local timer=get("OvenCountdown")
assert(timer.Text=="--:--")
local function pastry(zone,action,expect)
    local result=StoreService.apply(data,zone,{storeId=zone,itemId="pastry",count=1,requestId=data.city.sequence+1,action=action})
    assert(result==expect,result)
    room.update(data)
    room.update(data)
end
local function serving(top)
    local p=live("Puff")
    assert(#p==1)
    near(p[1].Position.Y-p[1].Size.Y/2,top)
end
pastry("grocery","buy","ok")
assert(#live("Puff")==0)
pastry("fridgeStore","store","ok")
serving(6.955)
pastry("cooking","cook","ok")
pastry("cooking","cook","stage")
serving(tray.Position.Y+tray.Size.Y/2)
assert(timer.Text=="00:30")
for t=1,30 do
    Farm.tick(data)
    if t==11 then assert(Farm.load(data)) end
    room.update(data)
    assert(timer.Text==string.format("00:%02d",30-t))
    serving(1.47)
end
pastry("tableFood","serve","ok")
pastry("tableFood","serve","stage")
serving(3.2)
assert(timer.Text=="--:--")
pastry("tableFood","eat","ok")
assert(#live("Puff")==0)
local keys=find("Name","Rocker")
assert(#keys==5)
for _,key in keys do
    local angle=key.Orientation.X
    assert(home.toggle({},key.Room) and key.Orientation.X==-angle and angle~=0)
end
assert(Farm.load(data))
room.update(data)
for _,key in keys do assert(data.city.lights[key.Room]==false) end
data.pcs[1].on=true
local stock=data.stock
Farm.tick(data)
room.update(data)
assert(data.stock>stock and get("CaseLight").Material~="Neon")
assert(#live("LAN2Plug")==0 and #live("Case")==1)
data.cash=10000*600
for _,sku in {"desk","pc","gpu1","speaker","keyboard","mouse","monitor","chair"} do
    assert(Farm.purchase(data,sku))
    room.update(data)
    assert(#live("CartonFlap")==1 and #live("Unpack_"..sku)==1)
    assert(Farm.unpack(data,sku))
    room.update(data)
    assert(#live("CartonFlap")==0)
    if sku=="desk" then assert(#live("Case")==1 and #live("LAN2Plug")==0) end
    if sku=="pc" then assert(#live("Case")==2 and #live("LAN2Plug")==2 and #live("Monitor")==1) end
end
assert(Farm.fit(data,2,"gpu1"))
room.update(data)
assert(#live("Component_gpu1")==1 and #live("GPU")==2)
assert(Farm.fit(data,2,"gpu"))
room.update(data)
assert(#live("Component_gpu1")==0 and #live("GPU")==2)
assert(room.speaker()==get("Woofer") and #live("PulseDial")==1 and #live("Monitor")==2)
for _,id in {"CaseLight","StatusLED","WorkshopLight"} do
    for _,p in live(id) do assert(p.Material~="Neon") end
end
for _,caster in live("Caster") do
    local contact=false
    for _,mat in live("ChairMat") do
        local d=caster.Position-mat.Position
        if math.abs(d.X)<mat.Size.X/2 and math.abs(d.Z)<mat.Size.Z/2 then
            near(d.Y,(mat.Size.Y+caster.Size.Y)/2)
            contact=true
        end
    end
    assert(contact)
end
