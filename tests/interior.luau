-- Одинаковая конфигурация на каждом участке. Включает физический район,
-- исключает клиентские World/Residents и ранее удалённую упаковку.
local lots={}
local function measure(count,only)
    local totals={0,0,0,0}
    local inside={0,0,0,0}
    for _,obj in items do
        local group=obj
        local district,include=false,not only
        while group and group~=workspace and not group.destroyed do
            if group==only then include=true end
            if group.Name=="District" then district=true end
            group=group.Parent
        end
        if not include or group~=workspace then continue end
        local function inc(i)
            totals[i]+=1
            if not district then inside[i]+=1 end
        end
        local class=obj.ClassName
        if class=="Seat" or class=="SpawnLocation" or class=="Part" or class=="WedgePart" then
            inc(1)
            if obj.CanCollide~=false then inc(2) end
        elseif class=="PointLight" or class=="SpotLight" or class=="SurfaceLight" then inc(3)
        elseif class=="SurfaceGui" then inc(4) end
    end
    print("Lots",count,table.concat(totals,"/"),"without District",table.concat(inside,"/"))
    return totals
end
local function make(i)
    local r=Room.new(i,function() end,function() end,Farm,"ru",Home,Route,District)
    local data=Farm.new()
    r.update(data)
    return {room=r,data=data}
end
lots[1]=make(1)
local single=measure(1)
for i=2,4 do lots[i]=make(i) end
local all=measure(4)
for i,n in single do assert(all[i]==n*4) end
for _,lot in lots do
    local data=lot.data
    data.cash=10000*600
    for _,sku in {"desk","pc","monitor","keyboard","mouse","chair","speaker"} do
        assert(Farm.purchase(data,sku) and Farm.unpack(data,sku))
    end
    lot.room.update(data)
end
local equipped=measure(1,lots[1].room.model)
local full=measure(4)
for i,n in equipped do assert(full[i]==n*4) end
for _,lot in lots do lot.room.update(lot.data) end
for i,n in measure(4) do assert(full[i]==n) end

-- Старый слот полностью уходит из workspace, повторный вход создаёт один комплект.
lots[4].room.model:Destroy()
lots[4]=make(4)
for i,n in measure(4) do assert(n==3*equipped[i]+single[i]) end
lots[4].room.apartment.toggle({},"kitchen")
assert(lots[4].data.city.lights.kitchen==false and lots[1].data.city.lights.kitchen==true)
for _,lot in lots do lot.room.model:Destroy() end
for _,n in measure(0) do assert(n==0) end
