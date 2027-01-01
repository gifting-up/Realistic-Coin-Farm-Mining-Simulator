-- Каталог Цюриза. Цены пробные, в тех же долях рубеля, что и Farm.cash.
local Catalog = {}
Catalog.enabled = table.freeze({shops=true, home=true, residents=true, errand=true})
Catalog.stores = {grocery={"apple","juice","pastry"}, clothes={"jacket","suit","cap"},
    hardware={"wood","tile","paint"}, toys={"tram","tug","robot"}}
Catalog.zones = {wardrobe="clothes", shelf="toys",
    fridgeStore="grocery", cooking="grocery", tableFood="grocery"}
Catalog.items = {}
local function item(store,id,ru,en,price,model,zone)
    Catalog.items[id]=table.freeze({itemId=id,storeId=store,ru=ru,en=en,kind=store,
        price=price*600,limit=1,model=model,zone=zone})
end
item("grocery","apple","Яблоко","Apple",1,"Apple","fridgeStore")
item("grocery","juice","Яблочный сок","Apple juice",2,"Juice","fridgeStore")
item("grocery","pastry","Замороженная слойка","Frozen pastry",3,"Pastry","fridgeStore")
item("clothes","jacket","Куртка","Jacket",8,"Jacket","wardrobe")
item("clothes","suit","Рабочий комплект","Workwear",12,"Overalls","wardrobe")
item("clothes","cap","Кепка","Cap",4,"Cap","wardrobe")
item("hardware","wood","Тёплый дуб","Warm oak",6,"Oak","hardware")
item("hardware","tile","Каменная плитка","Stone tile",8,"Tile","hardware")
item("hardware","paint","Шалфейная краска","Sage paint",5,"Paint","hardware")
item("toys","tram","Трамвай T1","T1 tram",6,"MiniTram","shelf")
item("toys","tug","Буксир","Tugboat",5,"MiniTug","shelf")
item("toys","robot","Робот","Robot",7,"MiniRobot","shelf")
Catalog.cookTime=30
function Catalog.zone(id)
    return Catalog.enabled.shops and Catalog.stores[id]~=nil or Catalog.enabled.home and Catalog.zones[id]~=nil
end

-- Отдельные ручные выключатели. У прежних профилей все комнаты освещены.
local function switches()
    return {workshop=true,hall=true,bedroom=true,kitchen=true,bath=true}
end
function Catalog.new()
    return {version=1,sequence=0,inventory={},food={apple="",juice="",pastry=""},readyAt=0,
        outfit="default",finish="default",lights=switches(),
        shelf={{id="",turn=0},{id="",turn=0},{id="",turn=0}},
        trialUsed=false,trialActive=false,quest="off",paused=false,questItem=""}
end
function Catalog.integer(value,limit)
    return type(value)=="number" and value>=0 and value<=limit and value%1==0
end
function Catalog.valid(c)
    if c==nil then return true end
    if type(c)~="table" or (c.version~=nil and c.version~=1) then return false end
    if not Catalog.integer(c.sequence or 0,2^52) or not Catalog.integer(c.readyAt or 0,2^52) then return false end
    for _,field in {"inventory","shelf","food"} do
        if c[field]~=nil and type(c[field])~="table" then return false end
    end
    for id,n in c.inventory or {} do
        if type(id)~="string" or not Catalog.integer(n,1) then return false end
    end
    return true
end
-- Старый профиль не получает новых покупок. Незнакомые идентификаторы не дают прав.
function Catalog.load(raw)
    if not Catalog.valid(raw) then return nil end
    local c=Catalog.new()
    if not raw then return c end
    c.sequence=raw.sequence or 0
    if type(raw.lights)=="table" then
        for id in c.lights do c.lights[id]=raw.lights[id]~=false end
    end
    for id,n in raw.inventory or {} do
        if Catalog.items[id] and n==1 then c.inventory[id]=1 end
    end
    for _,id in Catalog.stores.grocery do
        if c.inventory[id] then
            local state=(raw.food or {})[id]
            local valid=if id=="pastry" then {freezer=true,oven=true,ready=true} else {fridge=true}
            c.food[id]=if valid[state] or state=="table" then state else "bag"
        end
    end
    if c.food.pastry=="oven" then c.readyAt=raw.readyAt or 0 end
    local used={}
    for i,slot in c.shelf do
        local old=(raw.shelf or {})[i]
        if type(old)=="table" and c.inventory[old.id] and Catalog.items[old.id].kind=="toys" and not used[old.id] then
            slot.id,slot.turn=old.id,if Catalog.integer(old.turn,3) then old.turn else 0
            used[old.id]=true
        end
    end
    for key,kind in {outfit="clothes",finish="hardware"} do
        local id=raw[key]
        if c.inventory[id] and Catalog.items[id].kind==kind then c[key]=id end
    end
    c.trialUsed=raw.trialUsed==true
    c.trialActive=c.trialUsed and raw.trialActive==true and c.inventory.apple==1
    if raw.quest=="done" or raw.quest=="visit" then c.quest=raw.quest
    elseif raw.quest=="use" then
        if c.inventory[raw.questItem] then c.quest,c.questItem="use",raw.questItem else c.quest="visit" end
    end
    c.paused=raw.paused==true
    return c
end
function Catalog.tick(c,seconds)
    if c and c.food.pastry=="oven" and seconds>=c.readyAt then
        c.food.pastry,c.readyAt="ready",0
    end
end
function Catalog.onShelf(c,id)
    for i,s in c.shelf do if s.id==id then return i end end
end
return Catalog
