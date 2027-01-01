-- Только сервер. Проверка места и владельца выполняется в Server до вызова.
local Catalog=require(game:GetService("ReplicatedStorage"):WaitForChild("StoreCatalog"))
local Farm=require(game:GetService("ReplicatedStorage"):WaitForChild("Farm"))
local Service={}
local allowed={requestId=true,storeId=true,itemId=true,count=true,action=true,slot=true}
local function used(c,id)
    if c.quest=="use" and c.questItem==id then c.quest="done"; c.paused=false end
end
-- Все проверки идут до изменения состояния, операция не уступает управление.
function Service.apply(data,zone,r)
    local c=data.city
    if type(r)~="table" or not Catalog.integer(r.requestId,2^52) or r.requestId<1 then return "invalid" end
    if r.requestId<=c.sequence then return "repeat" end
    if r.requestId~=c.sequence+1 or r.storeId~=zone or type(r.itemId)~="string"
        or #r.itemId>16 or not Catalog.integer(r.count,1) or r.count~=1 then return "invalid" end
    for k in r do if not allowed[k] then return "invalid" end end
    local id,action=r.itemId,r.action
    local item=Catalog.items[id]
    if zone=="pause" and Catalog.enabled.errand and Catalog.enabled.home and Catalog.enabled.shops and action=="quest" then
        if c.quest=="done" or id~="evening" then return "invalid" end
        if c.quest=="off" then c.quest="visit"; c.paused=false else c.paused=not c.paused end
    elseif not Catalog.zone(zone) then return "distance"
    elseif (zone=="wardrobe" or zone=="hardware") and action=="apply" then
        if id~="default" and (not item or not c.inventory[id] or item.zone~=zone) then return "missing" end
        if zone=="wardrobe" then c.outfit=id else c.finish=id end
        used(c,id)
    elseif Catalog.stores[zone] then
        if not item or item.storeId~=zone then return "invalid" end
        local free=action=="trial" and Catalog.enabled.errand and id=="apple" and not c.trialUsed
        if not free and action~="buy" then return "invalid" end
        if (c.inventory[id] or 0)+r.count>item.limit then return "owned" end
        local price=if free then 0 else item.price*r.count
        if price>0 and Farm.available(data)<price then return "funds" end
        data.held+=price
        c.inventory[id]=1
        if item.kind=="grocery" then c.food[id]="bag" end
        if free then c.trialUsed,c.trialActive=true,true end
        if (free and c.quest~="done") or c.quest=="visit" then
            c.quest,c.questItem="use",id
            if free then c.paused=false end
        end
        if zone=="hardware" then
            c.finish=id
            used(c,id)
        end
    elseif not item or not c.inventory[id] then return "missing"
    elseif zone=="shelf" and item.kind=="toys" then
        if not Catalog.integer(r.slot,3) or r.slot<1 then return "slot" end
        local current=c.shelf[r.slot]
        if action=="place" and current.id=="" and not Catalog.onShelf(c,id) then
            current.id,current.turn=id,0
            used(c,id)
        elseif action=="rotate" and current.id==id then current.turn=(current.turn+1)%4
        elseif action=="remove" and current.id==id then current.id,current.turn="",0
        else return "slot" end
    elseif item.kind=="grocery" then
        local state=c.food[id]
        if zone=="fridgeStore" and action=="store" and state=="bag" then
            c.food[id]=if id=="pastry" then "freezer" else "fridge"
            if id~="pastry" then used(c,id) end
        elseif zone=="cooking" and action=="cook" and state=="freezer" and id=="pastry" then
            c.food[id],c.readyAt="oven",data.seconds+Catalog.cookTime
        elseif zone=="tableFood" and action=="serve" and (state=="fridge" or state=="ready") then
            c.food[id]="table"
            used(c,id)
        elseif zone=="tableFood" and action=="eat" and state=="table" then
            c.inventory[id],c.food[id]=nil,""
            if id=="apple" then c.trialActive=false end
        else return "stage" end
    else return "invalid" end
    c.sequence=r.requestId
    return "ok"
end
return Service
