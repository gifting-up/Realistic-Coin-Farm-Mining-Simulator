-- Каталог, очередь на распаковку и стенд для замены деталей.
-- Все изменения имущества выполняет сервер. Здесь только предпросмотр.
local TechShop={}

function TechShop.normalize(query)
    local chars={}
    for offset,code in utf8.codes(query) do
        if offset>160 then break end
        if code>=0x410 and code<=0x42F then code+=32 end
        if code==0x401 or code==0x451 then code=0x435 end
        table.insert(chars,utf8.char(code))
    end
    return (string.lower(table.concat(chars)):gsub("[%s%-]+",""))
end

local function category(id,kind,tr)
    local labels={lounge=tr("Кресло ПК 01","PC 01 chair"),pc=tr("Системный блок","Computer"),desk=tr("Стол","Desk"),chair=tr("Кресло ПК 02","PC 02 chair"),
        mouse=tr("Мышь","Mouse"),keyboard=tr("Клавиатура","Keyboard"),monitor=tr("Монитор","Monitor"),
        speaker=tr("Колонка","Speaker"),ram=tr("Оперативная память","RAM"),psu=tr("Блок питания","PSU"),
        gpu=tr("Видеокарта","GPU"),cpu=tr("Процессор","CPU")}
    return labels[id] or labels[kind]
end

local function reason(code,tr)
    local reasons={on=tr("Останови добычу","Stop mining first"),used=tr("В другом ПК","In another PC"),
        socket=tr("Другой сокет","Socket mismatch"),memory=tr("Другой тип памяти","RAM mismatch"),
        power=tr("Нужен БП мощнее","Upgrade the PSU"),stock=tr("Нет в запасе","Not in stock"),
        missing=tr("Нет ПК","No PC"),same=tr("Установлено","Installed"),ok=tr("Совместимо","Compatible")}
    return reasons[code] or tr("Недоступно","Unavailable")
end

function TechShop.new(ui)
    local box,text,solid,scroll,tone=ui.box,ui.text,ui.solid,ui.scroll,ui.tone
    local tr:(string,string)->string=ui.tr
    local Farm=ui.farm
    local ink,tile,white,muted,sky,mint,coral=table.unpack(ui.colors)
    local colors={gpu=mint,psu=coral,ram=sky,cpu=sky,gear=mint}
    local root=box(ui.parent,"Frame",0,0,0,0,nil)
    root.Name="Storefront"
    root.Visible=false
    local search=box(root,"TextBox",0,0,0,38,tile)
    search.Name="ShopSearch"
    search.ClearTextOnFocus=false
    search.Text=""
    search.Font=Enum.Font.GothamBold
    search.TextSize=14
    search.TextTruncate=Enum.TextTruncate.AtEnd
    local clear=text(root,0,0,40,38,19,white,tile)
    clear.Text="×"
    clear.Name="ClearSearch"
    local lens=solid(clear,10,7,18,18,muted)
    Instance.new("UICorner",lens).CornerRadius=UDim.new(1,0)
    local center=solid(lens,3,3,12,12,tile)
    Instance.new("UICorner",center).CornerRadius=UDim.new(1,0)
    solid(lens,13,16,10,3,muted).Rotation=45
    local list=scroll(root,0,0)
    list.Name="Products"
    local zero=text(list,7,0,0,45,14,muted)
    zero.Size=UDim2.new(1,-14,0,45)
    local detail=scroll(root,0,0)
    detail.Name="ProductDetail"
    local cover=box(detail,"Frame",0,0,0,72,tile)
    local stripe=solid(cover,0,0,4,0,mint)
    stripe.Size=UDim2.new(0,4,1,0)
    local outline=Instance.new("UIStroke")
    outline.Color=mint
    outline.Transparency=0.73
    outline.Parent=cover
    list.ScrollBarImageColor3=mint
    detail.ScrollBarImageColor3=mint
    cover.Size=UDim2.new(1,-6,0,72)
    local label=text(cover,82,6,0,23,13,mint)
    label.Size=UDim2.new(1,-94,0,23)
    local name=text(cover,82,27,0,38,21,white)
    name.Size=UDim2.new(1,-94,0,38)
    local summary=text(detail,4,77,0,68,15,white)
    summary.Size=UDim2.new(1,-14,0,68)
    local notes=text(detail,4,145,0,55,14,muted)
    notes.Size=UDim2.new(1,-14,0,55)
    local specs=text(detail,4,0,0,50,14,mint)
    specs.Name="ProductSpecs"
    specs.Size=UDim2.new(1,-14,0,50)
    local preview=text(detail,6,0,0,122,15,white)
    preview.Name="BuildPreview"
    preview.Size=UDim2.new(1,-16,0,122)
    preview.Visible=false
    local data,sku,confirm,render,review
    local apiPreviewY=0
    local quick={}
    for i=1,2 do
        local b=text(detail,0,0,0,40,14,white,tile)
        b.Name="AutoBuild"..i
        b.Size=UDim2.new(0.5,-8,0,42)
        quick[i]=b
        b.Activated:Connect(function()
            if not b.Visible or not b.Interactable then return end
            if review==i then
                review=nil
                ui.event:FireServer("assemble",i)
            else
                review=i
                detail.CanvasPosition=Vector2.new(0,math.max(0,apiPreviewY-40))
            end
            render()
        end)
    end
    local footer=box(root,"Frame",0,0,0,0,nil)
    local buttons={}
    local function actionButton(id)
        local b=text(footer,0,0,0,40,14,ink,mint)
        b.Name=id
        return b
    end
    local bag={}
    local function total()
        local count,cost=0,0
        for id,n in bag do count+=n; cost+=n*Farm.byId[id].price end
        return count,cost
    end
    local primary=actionButton("ShopAction")
    local plus=actionButton("AddToCart")
    local minus=actionButton("RemoveFromCart")
    plus.BackgroundColor3=sky
    minus.BackgroundColor3=coral
    plus.Position=UDim2.new(1,-99,0,30)
    plus.Size=UDim2.fromOffset(99,40)
    minus.Position=UDim2.new(1,-142,0,30)
    minus.Size=UDim2.fromOffset(39,40)
    minus.Text="−"
    local balance=text(footer,3,0,0,29,13,muted)
    balance.Size=UDim2.new(1,-6,0,29)
    primary.Size=UDim2.new(1,0,0,40)
    primary.Position=UDim2.fromOffset(0,30)
    for i=1,2 do
        local install,restore=actionButton("Fit"..i),actionButton("Stock"..i)
        install.Size=UDim2.new(0.5,-3,0,40)
        install.Position=UDim2.new((i-1)/2,3,0,0)
        restore.Size=UDim2.new(0.5,-3,0,34)
        restore.Position=UDim2.new((i-1)/2,3,0,44)
        buttons[i]={install=install,restore=restore}
    end

    -- Оригинальные пиктограммы в едином масштабе для разных групп товаров.
    local art={}
    local function diagram(id)
        if art[id] then return end
        local bg=box(cover,"Frame",8,8,56,56,ink)
        art[id]=bg
        local function line(x,y,w,h,c) return solid(bg,x,y,w,h,c or sky) end
        local function disk(x,y,d,c)
            local p=line(x,y,d,d,c)
            Instance.new("UICorner",p).CornerRadius=UDim.new(1,0)
        end
        if id=="cpu" then
            for i=0,3 do
                line(16+i*7,8,3,40)
                line(8,16+i*7,40,3)
            end
            line(12,12,32,32,muted); line(17,17,22,22,ink); line(21,21,14,14,mint)
        elseif id=="gpu" or id=="psu" then
            line(6,14,44,26,muted); line(9,17,38,20,ink)
            for x=11,30,19 do disk(x,19,16,if id=="gpu" then mint else coral); disk(x+4,23,8,ink) end
            if id=="gpu" then line(12,40,24,3,mint) else line(4,9,47,3,coral) end
        elseif id=="ram" or id=="keyboard" then
            for j=0,1 do
                line(6,15+j*15,44,12,if id=="ram" then mint else muted)
                for k=0,4 do line(9+k*8,18+j*15,5,6,ink) end
            end
        elseif id=="speaker" or id=="pc" then
            line(14,6,28,44,muted); line(17,9,22,38,ink)
            disk(19,26,18,mint); disk(23,30,10,ink)
            if id=="speaker" then disk(23,12,10,sky) else line(20,14,16,3,coral) end
        elseif id=="mouse" then
            disk(14,10,28,muted); disk(14,21,28,muted)
            line(14,22,28,2,ink); line(27,10,2,14,ink); line(25,14,6,7,sky)
        elseif id=="monitor" then
            line(6,10,44,29,muted); line(9,13,38,23,ink); line(26,38,4,6,muted); line(16,44,24,3,muted)
            for j=1,3 do line(10+j*7,34-5*j,4,5*j,mint) end
        elseif id=="desk" then
            line(6,18,44,5,mint); line(10,23,4,21,muted); line(42,23,4,21,muted)
        else
            line(17,8,22,20,muted); line(13,29,30,5,mint); line(26,34,4,10,muted); line(14,44,28,3,muted)
        end
    end
    local rows={}
    local api={tab=1,root=root}
    local function pick(id)
        sku=id
        review=nil
        confirm=false
        detail.CanvasPosition=Vector2.zero
    end
    for _,item in Farm.catalog do
        local id=item.id
        diagram(if item.kind=="gear" then id else item.kind)
        local b=text(list,0,0,0,44,12,white,tile)
        b.Size=UDim2.new(1,-6,0,44)
        b.Name="Product_"..id
        local mark=solid(b,3,7,4,30,colors[item.kind] or mint)
        local title=text(b,15,2,0,23,14,white)
        title.Size=UDim2.new(1,-121,0,23)
        title.Text=item.name
        local sub=text(b,15,23,0,18,12,muted)
        sub.Size=UDim2.new(1,-121,0,18)
        local status=text(b,0,0,98,44,13,sky)
        status.Position=UDim2.new(1,-106,0,0)
        status.TextXAlignment=Enum.TextXAlignment.Right
        rows[id]={b=b,mark=mark,sub=sub,status=status,title=title}
        b.Activated:Connect(function() pick(id); render() end)
    end
    function api.resize(w,h,top)
        local wide=w>=604 or h<425
        local width=math.min(w-20,1050)
        local total=h-top-36-14
        local left=if wide then math.floor(width*0.43) else width
        local offset=if wide then left+19 else 0
        local first=if wide then 0 else math.clamp(math.floor(total*0.39),98,260)
        root.Position=UDim2.fromOffset((w-width)/2,top+7)
        root.Size=UDim2.fromOffset(width,total)
        search.Size=UDim2.fromOffset(left-46,38)
        clear.Position=UDim2.fromOffset(left-40,0)
        list.Position=UDim2.fromOffset(0,44)
        list.Size=UDim2.fromOffset(left,math.max(40,(if wide then total else first-5)-44))
        local bottom=if api.tab==3 then 78 else 70
        local right=width-offset
        detail.Position=UDim2.fromOffset(offset,first)
        -- При малой высоте главные параметры и совместимость остаются над кнопкой.
        local viewHeight=math.max(1,total-first-bottom-2)
        detail.Size=UDim2.fromOffset(right,viewHeight)
        local compact=viewHeight<201
        local headerHeight=if compact then 39 else 72
        cover.Size=UDim2.new(1,-6,0,headerHeight)
        label.Visible=not compact
        name.Position=UDim2.fromOffset(if compact then 9 else 82,if compact then 0 else 27)
        name.Size=UDim2.new(1,if compact then -18 else -94,0,38)
        local bodyHeight=if right>=334 then 65 else 88
        summary.Position=UDim2.fromOffset(4,headerHeight+3)
        summary.Size=UDim2.new(1,-14,0,bodyHeight)
        notes.Position=UDim2.fromOffset(4,headerHeight+bodyHeight+4)
        local noteHeight=if right>=334 then 48 else 68
        notes.Size=UDim2.new(1,-14,0,noteHeight)
        local line=headerHeight+bodyHeight+noteHeight+6
        specs.Position=UDim2.fromOffset(4,line)
        for i,b in quick do b.Position=UDim2.new((i-1)*0.5,3,0,line+53) end
        apiPreviewY=line+100
        preview.Position=UDim2.fromOffset(6,apiPreviewY)
        detail.CanvasSize=UDim2.fromOffset(0,line+(if api.tab==3 then 225 else 54))
        for id,icon in art do
            local item=Farm.byId[sku]
            icon.Visible=not compact and item~=nil and id==(if item.kind=="gear" then item.id else item.kind)
        end
        for _,r in rows do
            local statusWidth=if left<265 then 71 else 98
            r.status.Size=UDim2.fromOffset(statusWidth,44)
            r.status.Position=UDim2.new(1,-statusWidth-8,0,0)
            r.title.Size=UDim2.new(1,-statusWidth-23,0,23)
            r.sub.Size=UDim2.new(1,-statusWidth-23,0,18)
        end
        footer.Position=UDim2.fromOffset(offset,total-bottom)
        footer.Size=UDim2.fromOffset(right,bottom)
    end
    local function statusName(item,st)
        if st=="boxed" then return tr("Коробка ×","Box ×")..Farm.qty(data.boxes[item.id]) end
        if st=="reserved" then return tr("Оплачено","Prepaid") end
        if st=="available" then return item.price..tr(" Рб"," Rb") end
        if item.kind~="gear" then
            local spare=Farm.qty(data.parts[item.id])-Farm.inUse(data,item.id)
            return if spare>0 then tr("В запасе ×","Spare ×")..spare else tr("В ПК","Installed")
        end
        return tr("На месте","Installed")
    end
    local function fitLabel(item,i)
        local ok,why=Farm.compatible(data.pcs[i],i,item.id)
        return tr("ПК 0","PC 0")..i.."   "..reason(if ok then "ok" else why,tr)
    end
    local function fitButton(b,i,id,isStock)
        local ok,why=Farm.canFit(data,i,id)
        b.Interactable=ok
        b.BackgroundColor3=if ok then (if isStock then sky else mint) else tone(tile)
        b.TextColor3=if ok then ink else tone(muted)
        local prefix=tr("ПК 0","PC 0")..i.."  ·  "
        b.Text=prefix..(if isStock and why=="power" then tr("Штатный БП слаб","Stock PSU too weak") elseif isStock then tr("Заводская","Factory") elseif ok then tr("Установить","Install") else reason(why,tr))
    end
    local function describe(item,st)
        local id,kind=item.id,item.kind
        local working=api.tab==3
        local currency=tr(" Рб"," Rb")
        label.Text=category(id,kind,tr).."    /    "..item.price..currency
        name.Text=item.name
        summary.Text=tr("Описание   /   ","Overview   /   ")..(if ui.language()=="ru" then item.ru else item.en)
        local details={
            pc="A2   ·   DDR4   ·   450 W   ·   150 / 350 W",
            desk=tr("Сталь и дерево   ·   8,5 × 4,35 stud","Steel and wood   ·   8.5 × 4.35 stud"),
            lounge=tr("ПК 01   ·   ткань   ·   металл   ·   5 колёс","PC 01   ·   fabric   ·   metal   ·   5 wheels"),
            chair=tr("ПК 02   ·   ткань   ·   высокая спинка","PC 02   ·   fabric   ·   high back"),
            monitor=tr("ПК 02   ·   24″   ·   FarmOS","PC 02   ·   24″   ·   FarmOS"),
            keyboard=tr("ПК 02   ·   проводная   ·   NumPad","PC 02   ·   wired   ·   NumPad"),
            mouse=tr("ПК 02   ·   проводная   ·   2 боковые кнопки","PC 02   ·   wired   ·   2 side buttons"),
            speaker=tr("ПК 01   ·   USB   ·   LumaWave   ·   9 треков","PC 01   ·   USB   ·   LumaWave   ·   9 tracks"),
        }
        specs.Text=tr("Параметры   /   ","Specs   /   ")..(details[id] or "")
        local tag=if kind=="gear" then id else kind
        for key,icon in art do icon.Visible=label.Visible and key==tag end
        notes.TextColor3=tone(muted)
        if kind~="gear" then
            notes.Text=fitLabel(item,1).."    •    "..fitLabel(item,2)
            local comparisons={}
            for i=1,2 do
                local pc=data.pcs[i]
                local mode=if pc and pc.turbo then tr("Турбо","Turbo") else tr("Эко","Eco")
                local ok,why=Farm.compatible(pc,i,id)
                local rate,watts=Farm.compare(pc,i,id)
                local change=if ok then string.format(tr("%+.3f ISK/мин   %+d Вт","%+.3f ISK/min   %+d W"),rate,watts)
                    else reason(why,tr)
                comparisons[i]=tr("ПК 0","PC 0")..i.."   ·   "..mode.."   ·   "..change
            end
            specs.Text=table.concat(comparisons,"\n")
            if working then
                local info={}
                for i,pc in data.pcs do
                    local current=Farm.spec(pc,i)
                    info[i]=tr("ПК 0","PC 0")..i.."   "..current[kind].."   /   "..current.socket.."   "..current.memory.."   "..current.capacity.." W"
                end
                notes.Text=table.concat(info,"\n")
            end
        elseif id=="lounge" then
            notes.Text=tr("Распакуй на стеллаже. Для второго места выбери Forma C2.","Unpack on the shelf. For the second desk choose Forma C2.")
        elseif id=="speaker" then
            notes.Text=tr("Подключается к основному ПК. Управление в LumaWave.","Connects to your main PC. Use LumaWave to control playback.")
        else
            notes.Text=tr("Для ПК 02. Сначала распакуй стол. Системником можно управлять с ПК 01.","For PC 02. Unpack the desk first. Control the tower remotely from PC 01.")
        end
        if kind=="gear" then notes.Text=tr("Установка   /   ","Installation   /   ")..notes.Text end
        preview.Visible=working
        preview.Text=tr("Выбери ПК для предпросмотра всех четырёх комплектующих.","Select a PC to preview all four components.")
        for i,pair in buttons do
            local b=quick[i]
            b.Visible=working and data.pcs[i]~=nil
            if b.Visible then
                local plan=Farm.plan(data,i)
                b.Interactable=plan~=nil
                b.Text=tr("ПК 0","PC 0")..i.."  ·  "..(if b.Interactable then tr("Быстрая сборка","Quick build")
                    elseif data.pcs[i].on then tr("Останови добычу","Stop mining") else tr("Нет улучшений","No upgrades"))
                if plan and review==i then
                    local test=table.clone(data.pcs[i])
                    test.parts=plan
                    local spec=Farm.spec(test,i)
                    local power=if test.turbo then spec.turbo else spec.eco
                    local output=if test.turbo then spec.turboRate else spec.ecoRate
                    preview.Text=string.format(tr("ПК 0%d   /   %.3f ISK/мин   ·   %d Вт\nCPU     %s\nGPU     %s\nRAM     %s\nPSU     %s",
                        "PC 0%d   /   %.3f ISK/min   ·   %d W\nCPU     %s\nGPU     %s\nRAM     %s\nPSU     %s"),i,output,power,spec.cpu,spec.gpu,spec.ram,spec.psu)
                    b.Text=tr("Подтвердить ПК 0","Confirm PC 0")..i
                end
            end
            pair.install.Visible=working
            pair.restore.Visible=working
            if working then
                fitButton(pair.install,i,id,false)
                fitButton(pair.restore,i,kind,true)
            end
        end
        primary.Visible=not working
        balance.Visible=not working
        local cart=api.tab==4
        local n=bag[id] or 0
        plus.Visible=(cart or api.tab==1) and kind~="gear" and st~="boxed"
        minus.Visible=plus.Visible and n>0
        plus.Interactable=n+Farm.qty(data.parts[id])<4
        plus.Text=if n>0 then tr("+  Ещё  ·  ","+  Add  ·  ")..n elseif plus.Interactable then tr("+ В корзину","+ Cart") else tr("Лимит 4","Limit 4")
        plus.BackgroundColor3=if plus.Interactable then sky else muted
        primary.Size=UDim2.new(1,if minus.Visible then -146 elseif plus.Visible then -103 else 0,0,40)
        if working then return end
        primary.Interactable=true
        primary.BackgroundColor3=mint
        primary.TextColor3=ink
        local left=Farm.available(data)/600
        balance.TextColor3=tone(muted)
        balance.Text=string.format(tr("Доступно %.2f Рб","Available %.2f Rb"),left)
        if cart or n>0 then
            local count,cost=total()
            balance.Text=string.format(tr("Корзина  ·  %d шт. за %d Рб  ·  доступно %.2f","Cart  ·  %d for %d Rb  ·  available %.2f"),count,cost,left)
            if not cart then primary.Text=tr("К корзине","Open cart")
            elseif left<cost then primary.Text=tr("Открыть финансы","Open Finance")
            else primary.Text=if confirm then tr("Подтвердить  ·  ","Confirm  ·  ")..cost..currency else tr("Заказать всё","Order all") end
        elseif st=="boxed" then
            local waitForDesk=Farm.onDesk[id] and not data.gear.desk
            balance.Text=if waitForDesk then tr("Сначала нужен распакованный стол.","Unpack a desk first.") else tr("Удерживай «Распаковать» у стеллажа.","Hold Unpack at the shelf.")
            balance.TextColor3=tone(if waitForDesk then coral else mint)
            primary.Text=if waitForDesk then tr("Найти стол","Find desk") else tr("Выйти к стеллажу","Leave PC for shelf")
        elseif st=="reserved" then
            primary.Text=tr("Установить ПК 02 бесплатно","Install PC 02 for free")
        elseif st=="owned" then
            primary.Text=if kind~="gear" then tr("Перейти к сборке","Open workbench") elseif id=="speaker" then tr("Открыть музыку","Open Music") else tr("В диспетчер","Task Manager")
        elseif left<item.price then
            confirm=false
            balance.Text=string.format(tr("Не хватает %.2f Рб","Need %.2f Rb"),math.ceil((item.price-left)*100-1e-8)/100)
            primary.Text=tr("Открыть финансы","Open Finance")
        elseif confirm then
            balance.Text=tr("Резерв сейчас, оплата при продаже ISK.","Reserve now, pay at the next ISK sale.")
            primary.Text=tr("Подтвердить  ·  ","Confirm  ·  ")..item.price..currency
            primary.BackgroundColor3=sky
        else
            primary.Text=tr("Заказать  ·  ","Order  ·  ")..item.price..currency
        end
        if api.kiosk then
            local _,cost=total()
            local unavailable=if cart then left<cost else not bag[id] and (st=="reserved" or st=="owned"
                or (st=="available" and left<item.price))
            if unavailable then
                primary.Text=tr("Доступно на ПК в гараже","Use the garage PC")
                primary.Interactable=false
                primary.BackgroundColor3=tone(tile)
                primary.TextColor3=tone(muted)
            elseif st=="boxed" and not (Farm.onDesk[id] and not data.gear.desk) then
                primary.Text=tr("Выйти из магазина","Leave shop")
            end
        end
    end
    render=function()
        if not data then return end
        search.PlaceholderText=tr("Поиск по названию или типу","Search by name or type")
        search.TextColor3=tone(white)
        search.PlaceholderColor3=tone(muted)
        local query=TechShop.normalize(search.Text)
        lens.Visible=query==""
        clear.Text=if query=="" then "" else "×"
        local first,count,chosen=nil,0,false
        for _,item in Farm.catalog do
            local id=item.id
            local r=rows[id]
            local st=Farm.status(data,id)
            local categoryName=category(id,item.kind,tr)
            local alias=if id=="chair" or id=="lounge" then "стул" elseif id=="pc" then "компьютер пк" elseif item.kind=="ram" then "озу" elseif item.kind=="psu" then "бп" else ""
            local word=if query=="" then "" else TechShop.normalize(item.name.." "..id.." "..item.kind.." "..categoryName.." "..alias.." "..(item.memory or item.socket or ""))
            local include=api.tab==1 or (api.tab==2 and st~="available") or (api.tab==3 and data.parts[id]~=nil) or (api.tab==4 and bag[id]~=nil)
            r.b.Visible=include and (query=="" or string.find(word,query,1,true)~=nil)
            if not r.b.Visible then continue end
            first=first or id
            if sku==id then chosen=true end
            r.b.Position=UDim2.fromOffset(0,count*48)
            r.sub.Text=categoryName
            r.status.Text=if bag[id] and (api.tab==1 or api.tab==4) then tr("В корзине ×","In cart ×")..bag[id] else statusName(item,st)
            count+=1
        end
        if not chosen then pick(first) end
        list.CanvasSize=UDim2.fromOffset(0,count*48)
        zero.Visible=count==0
        zero.Text=if query~="" then tr("Ничего не найдено","No matches") elseif api.tab==4 then tr("Добавь детали из каталога кнопкой «+ В корзину»","Choose + Cart on parts in the catalog") elseif api.tab==3 then tr("Распакуй деталь на стеллаже","Unpack a component on the shelf") else tr("Заказов пока нет","No orders yet")
        detail.Visible,footer.Visible=sku~=nil,sku~=nil
        if not sku then return end
        for id,r in rows do
            if not r.b.Visible then continue end
            local chosenRow=id==sku
            r.b.BackgroundColor3=if chosenRow then (if data.light then Color3.fromRGB(191,232,218) else Color3.fromRGB(23,69,62)) else tone(ink)
            r.mark.Visible=chosenRow
            r.title.TextColor3=if chosenRow then tone(mint) else tone(white)
        end
        describe(Farm.byId[sku],Farm.status(data,sku))
    end
    function api.show(snapshot,kiosk)
        api.kiosk=kiosk
        data=snapshot
        local filled=false
        for id in bag do
            if data.boxes[id] then bag[id]=nil; filled=true end
        end
        if filled and api.tab==4 and not next(bag) then
            api.tab=2
            search.Text=""
            confirm=false
        end
        render()
    end
    function api.open(tab,id)
        api.tab=tab or 1
        search.Text=""
        pick(id)
        list.CanvasPosition=Vector2.zero
    end
    function api.cancel() confirm=false; review=nil end
    function api.reset() table.clear(bag); confirm=false end
    local function change(n)
        if not sku or Farm.byId[sku].kind=="gear" or data.boxes[sku] then return end
        local nextCount=math.clamp((bag[sku] or 0)+n,0,4-Farm.qty(data.parts[sku]))
        bag[sku]=if nextCount>0 then nextCount else nil
        confirm=false
        render()
    end
    plus.Activated:Connect(function() change(1) end)
    minus.Activated:Connect(function() change(-1) end)
    search:GetPropertyChangedSignal("Text"):Connect(function()
        review=nil
        confirm=false
        list.CanvasPosition=Vector2.zero
        render()
    end)
    clear.Activated:Connect(function()
        if search.Text=="" then search:CaptureFocus(); return end
        search.Text=""
        render()
    end)
    primary.Activated:Connect(function()
        if not sku or api.tab==3 or not primary.Interactable then return end
        local item=Farm.byId[sku]
        local st=Farm.status(data,sku)
        if api.tab==4 then
            local count,cost=total()
            if count==0 then return end
            if Farm.available(data)<cost*600 then ui.go(3)
            elseif confirm then
                confirm=false
                ui.event:FireServer("order",table.clone(bag))
            else confirm=true end
        elseif bag[sku] then ui.go(4,4,sku)
        elseif st=="boxed" then
            if Farm.onDesk[sku] and not data.gear.desk then ui.go(4,1,"desk")
            else ui.event:FireServer("close") end
        elseif st=="reserved" then ui.event:FireServer("install")
        elseif st=="owned" then
            if item.kind~="gear" then ui.go(4,3,sku)
            elseif sku=="speaker" then ui.go(6) else ui.go(8) end
        elseif Farm.available(data)<item.price*600 then ui.go(3)
        elseif confirm then
            confirm=false
            ui.event:FireServer("buy",sku)
        else confirm=true end
        render()
    end)
    for i,pair in buttons do
        local function fit(stock)
            if not sku or api.tab~=3 then return end
            local id=if stock then Farm.byId[sku].kind else sku
            if Farm.canFit(data,i,id) then
                review=nil
                ui.event:FireServer("fit",i,id)
            end
        end
        pair.install.Activated:Connect(function() fit(false) end)
        pair.restore.Activated:Connect(function() fit(true) end)
    end
    return api
end

return TechShop
