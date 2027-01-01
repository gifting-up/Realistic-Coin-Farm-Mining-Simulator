-- Одно окно кассы / домашнего действия. Клиент отправляет только намерение, итог приходит с сервера.
local CityUI={}
local rgb,v,cf=Color3.fromRGB,Vector3.new,CFrame.new
local names={
    grocery={"Продукты","Groceries"}, clothes={"Одежда","Clothing"}, hardware={"Стройматериалы","Hardware"},
    toys={"Игрушки","Toys"},
    fridgeStore={"Холодильник","Cold storage"}, cooking={"Духовка","Oven"},
    tableFood={"Обеденный стол","Dining table"}, wardrobe={"Гардероб","Wardrobe"},
    shelf={"Полка в гараже","Garage shelf"}, default={"Исходный вид","Original appearance"},
    bag={"В сумке","In bag"}, freezer={"В морозилке","In freezer"}, fridge={"На полке","Chilled"},
    oven={"В духовке","Baking"}, ready={"Готово","Ready"}, ["table"]={"На столе","Served"},
    owned={"Нет свободного места для этого товара","Already owned or full"}, funds={"Недостаточно средств","Insufficient funds"},
    invalid={"Запрос отклонён","Invalid request"}, stage={"Проверьте этап приготовления","Check food stage"},
    slot={"Выберите свободное место","Choose an empty slot"}, missing={"Нет такого предмета","Item not owned"},
    ok={"Готово","Done"}, distance={"Подойдите ближе","Move closer"},paused={"Игра на паузе","Game paused"},
    ["repeat"]={"Уже выполнено","Already processed"},
}
-- Временные накладки поверх R6 / R15. Исходная одежда и описание аватара не перезаписываются.
local function clothes(character,id)
    if not character or id=="default" then return end
    local torso=character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
    local head=character:FindFirstChild("Head")
    if not torso or not head or not torso.Size then return end
    local container=Instance.new("Model")
    container.Name="CityOutfit"
    local function fabric(target,size,offset,color)
        local p=Instance.new("Part")
        p.Size=size
        p.Color=color
        p.Material=Enum.Material.Fabric
        p.CanCollide,p.CanTouch,p.CanQuery,p.Massless=false,false,false,true
        p.CFrame=target.CFrame*cf(offset)
        local joint=Instance.new("WeldConstraint")
        joint.Part0,joint.Part1=target,p
        joint.Parent=p
        p.Parent=container
    end
    local blue=rgb(35,83,115)
    if id=="cap" then
        local s=head.Size
        fabric(head,v(s.X+0.12,0.42,s.Z+0.24),v(0,s.Y*0.48,0),blue)
        fabric(head,v(s.X,0.11,0.62),v(0,s.Y*0.33,-s.Z/2-0.18),rgb(245,179,93))
    else
        local s=torso.Size
        local base=if id=="jacket" then rgb(164,76,51) else blue
        fabric(torso,s+v(0.17,0.12,0.23),Vector3.zero,base)
        fabric(torso,v(0.1,s.Y,0.04),v(0,0,-s.Z/2-0.13),rgb(238,213,168))
        for _,side in {"Left","Right"} do
            local arm=character:FindFirstChild(side.."UpperArm") or character:FindFirstChild(side.." Arm")
            if arm then fabric(arm,arm.Size+v(0.12,0,0.12),Vector3.zero,base) end
            if id=="suit" then
                local leg=character:FindFirstChild(side.."UpperLeg") or character:FindFirstChild(side.." Leg")
                if leg then fabric(leg,leg.Size+v(0.12,0.1,0.12),Vector3.zero,blue) end
                fabric(torso,v(0.21,s.Y,0.06),v(if side=="Left" then -0.5 else 0.5,0,-s.Z/2-0.13),rgb(250,198,62))
            end
        end
    end
    container.Parent=character
    return container
end

function CityUI.new(e,route,layout,catalog,residents)
    local tr,text,box=e.tr,e.text,e.box
    local ink,tile,white,mint,sky=e.ink,e.tile,e.white,e.mint,e.sky
    local function name(id)
        local item=catalog.items[id]
        if item then return tr(item.ru,item.en) end
        return if names[id] then tr(table.unpack(names[id])) else id
    end
    local graph=layout.graph(route)
    local frame=box(e.gui,"Frame",0,0,0,0,ink)
    frame.Name,frame.ZIndex,frame.Visible="CityPanel",9,false
    frame.Active=true
    local header=text(frame,12,4,0,42,18,white)
    header.Size=UDim2.new(1,-116,0,42)
    local exit=text(frame,0,4,92,42,15,white,tile)
    exit.Position=UDim2.new(1,-98,0,4)
    exit.Name="LeaveCityPanel"
    local list=e.scroll(frame,300,300)
    list.Position=UDim2.fromOffset(6,51)
    list.Size=UDim2.new(1,-12,1,-105)
    local function fill(y,h,n,color,bg)
        local f=text(list,0,y,0,h,n,color,bg)
        f.Size=UDim2.new(1,-6,0,h)
        return f
    end
    local prev=text(list,0,0,48,44,22,white,tile)
    local nextItem=text(list,0,0,48,44,22,white,tile)
    nextItem.Position=UDim2.new(1,-54,0,0)
    prev.Text,nextItem.Text="‹","›"
    nextItem.Name="NextProduct"
    local title=text(list,55,0,0,44,17,white)
    title.Size=UDim2.new(1,-114,0,44)
    title.TextXAlignment=Enum.TextXAlignment.Center
    local details=fill(48,58,15,sky)
    details.Name="CityQuote"
    local notice=fill(107,37,14,mint)
    local aux=fill(147,42,14,white,tile)
    aux.Name="CityOption"
    local viewport=box(list,"ViewportFrame",0,194,0,165,rgb(53,78,95))
    viewport.Size=UDim2.new(1,-6,0,165)
    local main=text(frame,6,0,0,45,16,ink,mint)
    main.Position=UDim2.new(0,6,1,-50)
    main.Size=UDim2.new(1,-12,0,45)
    main.Name="CityConfirm"
    local status=text(frame,6,0,0,45,15,sky)
    status.Name="CityStatus"
    status.Position,status.Size=main.Position,main.Size
    status.TextXAlignment=Enum.TextXAlignment.Center
    viewport.Visible=false
    local data,screen,origin,stepResidents,request,preview,answer
    local avatar,worn,outfit
    local index,elapsed,slot=1,0,1
    local render
    local function dress()
        local character=e.player.Character
        local id=if preview and catalog.items[preview].kind=="clothes" then preview else data.city.outfit
        if avatar==character and worn==id and (id=="default" or (outfit and outfit.Parent==character)) then return end
        if outfit then outfit:Destroy() end
        avatar,worn=character,id
        outfit=clothes(character,id)
    end
    -- Снимок для примерки. В окне нет исполняемых скриптов и лишних физических связей.
    local function showPreview(id)
        for _,obj in viewport:GetChildren() do obj:Destroy() end
        preview=id
        viewport.Visible=id~=nil
        dress()
        if not id then return end
        local camera=Instance.new("Camera")
        camera.Parent=viewport
        viewport.CurrentCamera=camera
        camera.FieldOfView=47
        local function copy(part)
            if not part or not part.Archivable then return end
            local clone=part:Clone()
            if not clone then return end
            for _,child in clone:GetChildren() do
                if not (child:IsA("DataModelMesh") or child:IsA("Decal") or child:IsA("SurfaceAppearance")) then child:Destroy() end
            end
            clone.Anchored=true
            clone.LocalTransparencyModifier=0
            clone.Parent=viewport
            return clone
        end
        if catalog.items[id].kind=="clothes" then
            local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
            if not root or not root.CFrame or not avatar.GetDescendants then return end
            for _,part in avatar:GetDescendants() do
                if part:IsA("BasePart") and part~=root and part.Transparency<1 then copy(part) end
            end
            camera.CFrame=CFrame.lookAt(root.Position+root.CFrame.LookVector*8+v(0,0.8,0),root.Position)
        else
            local plot=workspace:FindFirstChild("Workshop_"..(math.floor(origin.X/route.spacing+0.5)+1))
            for _,key in {"FinishWall","FinishFloor"} do
                local wall=key=="FinishWall"
                local part=copy(plot and plot:FindFirstChild(key,true)) or Instance.new("Part",viewport)
                part.Size=if wall then v(1,13.47,23.2) else v(31,0.6,23.2)
                part.CFrame=if wall then cf(16,6.765,25.1) else cf(0,-0.27,25.1)
                part.Material=if wall then Enum.Material.SmoothPlastic elseif id=="tile" then Enum.Material.Marble else Enum.Material.WoodPlanks
                part.Color=if wall then (if id=="paint" then rgb(107,151,141) else rgb(223,214,195))
                    elseif id=="tile" then rgb(195,203,207) elseif id=="wood" then rgb(148,99,63) else rgb(168,126,86)
            end
            camera.CFrame=CFrame.lookAt(v(6,6,20),v(15,1,25))
        end
        list.CanvasPosition=Vector2.new(0,142)
    end
    local function send(id,action,position)
        if request then
            if elapsed<4 then return end
        else
            request={requestId=data.city.sequence+1,storeId=screen,itemId=id,count=1,action=action,slot=position}
        end
        elapsed=0
        answer=nil
        e.event:FireServer("city",request)
        render()
    end
    local shore=text(e.gui,8,54,104,44,14,ink,mint)
    shore.Name,shore.Visible="Shore",false
    shore.Activated:Connect(function()
        if shore.Visible then e.event:FireServer("shore") end
    end)
    local evening=e.evening
    evening.Activated:Connect(function()
        if screen=="pause" and evening.Visible and evening.Interactable then send("evening","quest") end
    end)
    local function taskStatus()
        evening.Text=""
        if screen~="pause" or not (catalog.enabled.errand and catalog.enabled.shops and catalog.enabled.home) then return end
        local c=data.city
        if c.quest=="done" then return end
        local stage=if request then (if elapsed>=4 then tr("Повторить запрос","Retry") else tr("Ожидание…","Pending…"))
            elseif c.paused then tr("Продолжить","Resume")
            elseif c.quest=="off" and not c.trialUsed then tr("Начать  ·  бесплатное яблоко","Start  ·  free apple")
            elseif c.quest=="off" then tr("Начать","Start")
            elseif c.quest=="visit" then tr("Выбрать товар  ·  Отложить","Pick a product  ·  Defer")
            else name(c.questItem)..tr("  ·  Дом  ·  Отложить","  ·  Home  ·  Defer")
        evening.Text=tr("Вечер в Цюризе","Evening in Tsyuriz").."\n"..stage
        evening.Interactable=not request or elapsed>=4
    end
    local finishes=table.clone(catalog.stores.hardware)
    table.insert(finishes,"default")
    local primary,secondary
    render=function()
        taskStatus()
        if not frame.Visible then return end
        local c=data.city
        local store=catalog.stores[screen]~=nil
        local kind=if store then screen else catalog.zones[screen]
        local options=if screen=="hardware" then finishes elseif screen=="cooking" then {"pastry"}
            elseif screen=="wardrobe" then {"default",table.unpack(catalog.stores[kind])} else catalog.stores[kind]
        index=(index-1)%#options+1
        local id=options[index]
        local item=catalog.items[id]
        local state=c.food[id]
        local has=c.inventory[id]~=nil
        header.Text=name(screen)
        exit.Text=tr("Выйти","Leave")
        prev.Visible,nextItem.Visible=#options>1,#options>1
        title.Text=name(id)..(if #options>1 then "  "..index.."/"..#options else "")
        local function money(n) return string.format("%.2f",n/600)..tr(" Рб"," Rb") end
        local available=e.farm.available(data)
        notice.Text=if answer then name(answer) else ""
        aux.Visible=false
        primary,secondary=nil,nil
        local function button(label,action,pos)
            main.Text=label
            primary=function() send(id,action,pos) end
        end
        local function extra(label,callback)
            aux.Visible=true
            aux.Text=label
            secondary=callback
        end
        if screen=="hardware" and (has or id=="default") then
            details.Text=tr("Сейчас  ·  ","Now  ·  ")..name(c.finish).."\n"..tr("Смена без оплаты","Switch for free")
            if c.finish~=id then button(tr("Применить","Apply"),"apply")
            else main.Text=tr("Уже применено","In use") end
        elseif store then
            local price=if id=="apple" and c.trialActive then 0 else item.price
            details.Text=tr("1 × ","1 × ")..money(price)..tr("  ·  Итого ","  ·  Total ")..money(price)
                .."\n"..tr("Доступно ","Available ")..money(available)..(if has then "" else " → "..money(available-price))
                .."\n"..(if kind=="hardware" then tr("Сразу после покупки","Applied on purchase") else tr("Дома  ·  ","At home  ·  ")..name(item.zone))
            if has then main.Text=tr("Уже есть","Owned") else button(tr("Купить  ·  ","Buy  ·  ")..money(price),"buy") end
            if kind=="hardware" or kind=="clothes" then
                extra(if preview then tr("Отменить просмотр","Cancel preview") elseif kind=="clothes" then tr("Примерить","Try on")
                    else tr("Показать дома","Preview at home"),function()
                        showPreview(if preview then nil else id)
                        render()
                    end)
            elseif id=="apple" and not c.trialUsed and not has and catalog.enabled.errand then
                extra(tr("Вечер в Цюризе  ·  взять бесплатно","Evening in Tsyuriz  ·  free sample"),function() send(id,"trial") end)
            end
            if not answer and has then notice.Text=tr("Остаток  ","Remaining  ")..money(available) end
            if has and c.quest=="use" and not c.paused and c.questItem==id and (not answer or answer=="ok") then
                notice.Text=tr("Вечер в Цюризе  ·  Дом → ","Evening in Tsyuriz  ·  Home → ")..name(item.zone)
            end
        elseif id~="default" and not has then
            details.Text=tr("Купить в городе  ·  ","Find in town  ·  ")..name(kind)
            main.Text=tr("Нет в сумке","Not owned")
        elseif screen=="shelf" then
            local at=catalog.onShelf(c,id)
            if at then slot=at end
            local contents={}
            for i,s in c.shelf do table.insert(contents,i.."  "..(if s.id=="" then "—" else name(s.id))) end
            details.Text=table.concat(contents,"   /   ")
            if at then
                button(tr("Повернуть на 90°","Rotate 90°"),"rotate",slot)
                extra(tr("Убрать","Put away"),function() send(id,"remove",slot) end)
            else
                button(tr("Поставить  ·  место ","Place in slot ")..slot,"place",slot)
                extra(tr("Выбрать другое место","Change slot"),function() slot=slot%3+1; render() end)
            end
        elseif kind=="grocery" then
            details.Text=name(state)
            if screen=="fridgeStore" and state=="bag" then button(if id=="pastry" then tr("В морозилку","Freeze") else tr("В холодильник","Chill"),"store")
            elseif screen=="cooking" and state=="freezer" then button(tr("Разогреть  ·  30 с","Heat  ·  30 s"),"cook")
            elseif screen=="tableFood" and (state=="ready" or state=="fridge") then button(tr("Подать на стол","Serve"),"serve")
            elseif screen=="tableFood" and state=="table" then button(if id=="juice" then tr("Выпить","Drink") else tr("Съесть","Eat"),"eat")
            else
                main.Text=if state=="oven" then math.max(0,c.readyAt-data.seconds)..tr(" с"," s") else
                    tr("Далее  ·  ","Next  ·  ")..name(if state=="bag" then "fridgeStore" elseif state=="freezer" then "cooking" else "tableFood")
            end
        else
            details.Text=tr("Сейчас  ·  ","Now  ·  ")..name(c.outfit)
            if c.outfit~=id then button(tr("Применить","Apply"),"apply")
            else main.Text=tr("Уже надето","Wearing") end
        end
        if request then
            secondary=nil
            if elapsed<4 then main.Text=tr("Ожидание…","Pending…"); primary=nil
            else main.Text=tr("Повторить запрос","Retry request"); primary=function() send() end end
        end
        aux.Interactable=secondary~=nil
        prev.Interactable,nextItem.Interactable=not request,not request
        main.Interactable=primary~=nil
        main.Visible=primary~=nil
        status.Visible=not main.Visible
        status.Text=if status.Visible then main.Text else ""
        list.CanvasSize=UDim2.fromOffset(0,if preview then 365 elseif aux.Visible then 195 else 146)
    end
    local function resize()
        local w,h=math.min(410,math.max(210,e.gui.AbsoluteSize.X-10)),math.min(if preview then 475 else 310,math.max(172,e.gui.AbsoluteSize.Y-10))
        frame.Size=UDim2.fromOffset(w,h)
        frame.Position=UDim2.new(0.5,-w/2,0.5,-h/2)
    end
    e.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    local function change(n)
        if request then return end
        index+=n
        answer=nil
        list.CanvasPosition=Vector2.zero
        showPreview(nil)
        render()
        resize()
    end
    prev.Activated:Connect(function() change(-1) end)
    nextItem.Activated:Connect(function() change(1) end)
    main.Activated:Connect(function() if primary then primary() end end)
    aux.Activated:Connect(function() if secondary then secondary(); resize() end end)
    exit.Activated:Connect(function() showPreview(nil); e.event:FireServer("close") end)
    local function sync(snapshot,mode,spawn,receipt,wet)
        local changed=screen~=mode
        screen,data=mode,snapshot
        if not origin or spawn.X~=origin.X then
            origin=v(spawn.X,0,0)
            stepResidents=nil
        end
        if changed then
            if preview then showPreview(nil) end
            request,answer,index,slot=nil,nil,1,1
            list.CanvasPosition=Vector2.zero
        end
        if request and ((receipt and receipt.id==request.requestId) or data.city.sequence>=request.requestId) then
            answer=if receipt then receipt.code else "ok"
            request=nil
            if preview then showPreview(nil) end
        end
        frame.Visible=catalog.zone(screen)
        dress()
        resize()
        render()
        shore.Visible=screen=="walk" and wet==true
        shore.Text=tr("На берег","To shore")
    end
    local delta=0
    local function step(dt,seconds)
        if request then
            elapsed+=dt
            if elapsed>=4 and elapsed-dt<4 then render() end
        end
        delta+=dt
        if delta<(if data.ecoView then 0.15 else 0.08) then return end
        delta=0
        if screen=="pause" or screen=="menu" or screen=="sleep" then return end
        if stepResidents==nil and catalog.enabled.residents then
            stepResidents=false
            stepResidents=residents.new(origin,route,layout,graph,catalog.enabled.shops)
        end
        local root=e.player.Character and e.player.Character:FindFirstChild("HumanoidRootPart")
        if root and stepResidents then stepResidents(seconds,root.Position,data.ecoView) end
    end
    return {sync=sync,step=step,active=catalog.zone}
end
return CityUI
