local player=game:GetService("Players").LocalPlayer
local shared=game:GetService("ReplicatedStorage")
local event=shared:WaitForChild("FarmEvent")
local Farm=require(shared:WaitForChild("Farm"))
local input=game:GetService("UserInputService")
local gui=Instance.new("ScreenGui")
gui.Name="FarmOS"
gui.ResetOnSpawn=false
gui.DisplayOrder=5
gui.Parent=player:WaitForChild("PlayerGui")
local rgb=Color3.fromRGB
local ink=rgb(15,27,42)
local tile=rgb(34,52,72)
local mint=rgb(104,244,183)
local sky=rgb(114,200,255)
local muted=rgb(178,201,220)
local white=rgb(242,248,255)
local coral=rgb(255,136,121)
local lang=if player.LocaleId:sub(1,2)=="ru" then "ru" else "en"
local data,status,spawnPosition
local function tr(ru,en)
    return if lang=="ru" then ru else en
end
local function box(parent,kind,x,y,w,h,color)
    local obj=Instance.new(kind)
    obj.Size=UDim2.fromOffset(w,h)
    obj.Position=UDim2.fromOffset(x,y)
    obj.BorderSizePixel=0
    obj.BackgroundColor3=color or ink
    obj.BackgroundTransparency=if color then 0 else 1
    if color then
        local edge=Instance.new("UICorner")
        edge.CornerRadius=UDim.new(0,10)
        edge.Parent=obj
    end
    obj.Parent=parent
    return obj
end
local function text(parent,x,y,w,h,size,color,bg)
    local label=box(parent,if bg then "TextButton" else "TextLabel",x,y,w,h,bg)
    label.Text=""
    label.TextColor3=color
    label.Font=Enum.Font.GothamBold
    label.TextWrapped=true
    label.TextScaled=true
    local max=Instance.new("UITextSizeConstraint")
    max.MaxTextSize=size
    max.MinTextSize=9
    max.Parent=label
    if not bg then label.TextXAlignment=Enum.TextXAlignment.Left end
    return label
end
local prompts=game:GetService("ProximityPromptService")
local guiService=game:GetService("GuiService")
local screen="menu"
local app=0
local selected=1
local help,confirm=false,false
local lastActionTime=-1
local colors={coral,mint,sky}
local function solid(parent,x,y,w,h,c)
    local f=box(parent,"Frame",x,y,w,h,nil)
    f.BackgroundColor3=c
    f.BackgroundTransparency=0
    return f
end
local function band(parent,top)
    for i,c in colors do
        local stripe=solid(parent,0,top,0,3,c)
        stripe.Position=UDim2.new((i-1)/3,0,0,top)
        stripe.Size=UDim2.new(1/3,1,0,3)
    end
end
local function centered(label)
    label.TextXAlignment=Enum.TextXAlignment.Center
    return label
end
local function scroll(parent,width,height)
    local sc=box(parent,"ScrollingFrame",0,0,width,height,nil)
    sc.CanvasSize=UDim2.fromOffset(0,height)
    sc.ScrollBarThickness=4
    sc.ScrollBarImageColor3=sky
    sc.ScrollingDirection=Enum.ScrollingDirection.Y
    return sc
end
local function gradient(frame,a,b,angle)
    local g=Instance.new("UIGradient")
    g.Color=ColorSequence.new(a,b)
    g.Rotation=angle
    g.Parent=frame
end

-- Фон покрывает также вырез и верхнюю полосу, управление остаётся в безопасной зоне.
local backdrop=Instance.new("ScreenGui")
backdrop.Name="FarmWallpaper"
backdrop.DisplayOrder=4
backdrop.ResetOnSpawn=false
backdrop.ScreenInsets=Enum.ScreenInsets.None
backdrop.ClipToDeviceSafeArea=false
backdrop.Enabled=false
backdrop.Parent=gui.Parent
local wall=solid(backdrop,0,0,0,0,rgb(255,255,255))
wall.Name="Wallpaper"
wall.Size=UDim2.fromScale(1,1)
wall.Active=true
wall.ClipsDescendants=true
gradient(wall,rgb(12,21,48),rgb(42,93,136),74)
local function landscape()
    -- Закат над Цюризом: полосатое солнце и три слоя гор.
    local sun=solid(wall,0,0,0,0,rgb(255,255,255))
    sun.Size=UDim2.fromScale(0.27,0.54)
    sun.Position=UDim2.fromScale(0.74,0.43)
    sun.AnchorPoint=Vector2.new(0.5,0.5)
    local ratio=Instance.new("UIAspectRatioConstraint")
    ratio.AspectRatio=1
    ratio.Parent=sun
    Instance.new("UICorner",sun).CornerRadius=UDim.new(1,0)
    gradient(sun,rgb(255,161,142),rgb(251,58,98),90)
    for j=1,5 do
        local cut=solid(wall,0,0,0,0,rgb(30,58,94))
        cut.Position=UDim2.fromScale(0.55,0.43+j*0.032)
        cut.Size=UDim2.fromScale(0.38,0.003*j)
    end
    for layer,color in {sky,mint,coral} do
        for i=0,6 do
            local peak=solid(wall,0,0,0,0,rgb(255,255,255))
            peak.AnchorPoint=Vector2.new(0.5,0.5)
            peak.Size=UDim2.fromScale(0.35,0.35)
            peak.Position=UDim2.fromScale(i/6+layer*0.018,0.65+0.12*layer+math.sin(5*i+2*layer)*0.065)
            peak.Rotation=45
            gradient(peak,color,rgb(12,25,55),48)
            local ridge=solid(peak,0,0,0,0,rgb(14,32,55))
            ridge.Size=UDim2.fromScale(1,1)
            ridge.BackgroundTransparency=0.64
        end
    end
end
landscape()

-- HUD мастерской.
local hud=box(gui,"Frame",0,0,244,52,ink)
hud.Name="Balance"
hud.BackgroundTransparency=0.31
hud.AnchorPoint=Vector2.new(1,0)
hud.Position=UDim2.new(1,-10,0,7)
local cash=text(hud,12,2,122,24,16,mint)
local stock=text(hud,12,26,122,23,14,sky)
local pause=text(hud,137,4,103,44,15,white,tile)
pause.BackgroundTransparency=0.3
local hintPanel=box(gui,"Frame",0,0,280,42,ink)
hintPanel.BackgroundTransparency=0.3
hintPanel.AnchorPoint=Vector2.new(1,0)
hintPanel.Position=UDim2.new(1,-10,0,64)
local hint=text(hintPanel,9,0,262,42,14,white)

-- Меню на левой стороне без затемнения мира справа.
local menu=box(gui,"Frame",0,0,286,322,ink)
menu.Name="SideMenu"
menu.AnchorPoint=Vector2.new(0,0.5)
menu.Position=UDim2.new(0,12,0.5,0)
menu.BackgroundTransparency=0.2
local menuScale=Instance.new("UIScale",menu)
local menuList=scroll(menu,286,318)
band(menuList,4)
local version=text(menuList,16,12,186,20,11,muted)
version.Text="ALPHA   v0.3"
local language=text(menuList,212,12,58,42,15,sky,tile)
language.Modal=true
local wordmark=text(menuList,16,32,190,27,19,white)
wordmark.RichText=true
wordmark.Text='<font color="#ff8879">REALISTIC</font> <font color="#68f4b7">COIN</font> <font color="#72c8ff">FARM</font>'
local subtitle=text(menuList,16,57,246,20,13,white)
subtitle.Text="M I N I N G   S I M U L A T O R"
local play=text(menuList,14,87,258,47,17,ink,mint)
local guide=text(menuList,14,141,258,44,16,white,tile)
local description=text(menuList,16,191,254,96,14,white)
local save=text(menuList,16,290,254,22,12,muted)

-- Панель задач FarmOS и ярлыки.
local desktop=solid(gui,0,0,0,0,ink)
desktop.Name="Desktop"
desktop.Size=UDim2.fromScale(1,1)
desktop.BackgroundTransparency=1
desktop.Active=true
local bar=solid(desktop,0,0,0,54,ink)
bar.Size=UDim2.new(1,0,0,54)
band(bar,51)
local home=text(bar,6,4,112,43,16,mint,tile)
home.Modal=true
local header=text(bar,130,0,124,50,16,white)
local desktopFunds=text(bar,0,0,190,50,14,mint)
desktopFunds.AnchorPoint=Vector2.new(1,0)
desktopFunds.Position=UDim2.new(1,-175,0,0)
local osPause=text(bar,0,4,74,43,14,white,tile)
osPause.Position=UDim2.new(1,-165,0,4)
local close=text(bar,0,4,80,43,14,ink,coral)
close.Position=UDim2.new(1,-86,0,4)
local icons=scroll(desktop,268,255)
icons.Name="Launcher"
local shortcuts={}
local captions={}
local iconColors={mint,sky,coral,mint}
local function shortcut(i)
    local button=text(icons,4+(i-1)%2*128,4+math.floor((i-1)/2)*112,120,104,14,white,ink)
    button.Name="Shortcut"..i
    button.BackgroundTransparency=0.13
    local c=iconColors[i]
    local icon=box(button,"Frame",34,11,52,52,c)
    local function mark(x,y,w,h,col)
        return solid(icon,x,y,w,h,col or ink)
    end
    if i==1 then
        for j,h in {12,21,30} do mark(1+11*j,40-h,7,h) end
    elseif i==2 then
        mark(12,12,28,28)
        mark(18,18,16,16,c)
        for j=1,3 do
            for _,edge in {6,40} do
                mark(9+j*8,edge,3,6)
                mark(edge,9+j*8,6,3)
            end
        end
    elseif i==3 then
        box(icon,"Frame",7,13,37,29,ink)
        mark(13,17,25,2,c)
        box(icon,"Frame",28,23,18,11,c)
        mark(32,27,4,4)
    else
        mark(10,20,32,22)
        mark(18,10,16,13)
        mark(21,13,10,7,c)
        mark(24,24,4,14,c)
        mark(19,29,14,4,c)
    end
    shortcuts[i]=button
    captions[i]=centered(text(button,3,67,114,31,15,white))
end
for i=1,4 do shortcut(i) end
local quick=box(desktop,"Frame",0,0,258,74,ink)
quick.BackgroundTransparency=0.15
local quickName=text(quick,12,4,236,26,16,mint)
local quickTip=text(quick,12,31,236,39,14,white)

-- У каждого приложения своя страница. Заголовок остаётся доступен при прокрутке.
local window=box(desktop,"Frame",0,0,422,310,ink)
window.AnchorPoint=Vector2.new(0.5,0.5)
window.Position=UDim2.new(0.5,0,0.5,27)
local windowScale=Instance.new("UIScale",window)
local title=text(window,14,3,220,43,19,white)
local selector=text(window,240,4,168,42,14,sky,tile)
local body=scroll(window,422,253)
body.Position=UDim2.fromOffset(0,52)
local pages={}
for i=1,4 do pages[i]=box(body,"Frame",0,0,418,251,nil) end
local control,info,wallet,shop=table.unpack(pages)
local state=text(control,14,1,390,32,18,white)
local track=box(control,"Frame",14,40,390,8,tile)
local heat=box(track,"Frame",0,0,1,8,mint)
local diagnostics=text(control,14,52,390,28,15,sky)
local power=text(control,14,88,191,46,16,ink,mint)
local mode=text(control,213,88,191,46,16,white,tile)
local clean=text(control,14,142,390,44,15,white,tile)
local tip=text(control,14,193,390,50,14,muted)
local model=text(info,14,2,390,33,20,sky)
local specs=text(info,14,39,390,120,16,white)
local telemetry=text(info,14,163,390,76,15,mint)
local funds=text(wallet,14,6,390,32,20,mint)
local income=text(wallet,14,45,390,26,16,white)
local tariff=text(wallet,14,78,390,28,15,sky)
local sell=text(wallet,14,120,390,47,16,ink,mint)
local explanation=text(wallet,14,178,390,66,14,muted)
local shopTitle=text(shop,14,0,390,31,18,sky)
local details=text(shop,14,33,390,66,15,white)
local offer=text(shop,14,103,390,44,15,white)
local buy=text(shop,14,152,390,46,16,ink,mint)
local purchaseTip=text(shop,14,202,390,46,14,muted)

local function resize()
    local size=gui.AbsoluteSize
    local w,h=math.max(size.X,240),math.max(size.Y,170)
    local f=math.clamp((w-55)/286,0.72,math.clamp((h-20)/322,0.87,1.15))
    menuScale.Scale=f
    menu.Size=UDim2.fromOffset(286,math.min(322,(h-12)/f))
    menuList.Size=UDim2.fromScale(1,1)
    header.Visible=w>=430
    desktopFunds.Visible=w>=630
    local z=math.clamp((w-12)/422,0.54,math.clamp((h-62)/310,0.85,1.18))
    windowScale.Scale=z
    local height=math.min(310,(h-62)/z)
    window.Size=UDim2.fromOffset(422,height)
    body.Size=UDim2.fromOffset(422,height-56)
    icons.Position=UDim2.new(0,math.min(38,w*0.04),0.5,27)
    icons.AnchorPoint=Vector2.new(0,0.5)
    icons.Size=UDim2.fromOffset(math.min(268,w-14),math.min(228,h-62))
    icons.CanvasSize=UDim2.fromOffset(0,228)
    quick.Visible=app==0 and (w>=590 or h>=492)
    quick.AnchorPoint=Vector2.new(1,1)
    quick.Position=UDim2.new(1,-16,1,-14)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
local function specification()
    local s=Farm.spec
    return string.format("CPU   %s     /     GPU   %s\nRAM   %s     /     %s\n%s   %s   •   200 W / 500 W",
        s.cpu,s.gpu,s.ram,s.disk,tr("Блок питания","PSU"),s.psu)
end

local priorCameraType,priorView
local function pauseCamera(paused)
    local camera=workspace.CurrentCamera
    if not camera then return end
    if paused and not priorCameraType then
        priorCameraType=camera.CameraType
        camera.CameraType=Enum.CameraType.Scriptable
        if screen=="menu" and spawnPosition then
            -- Начальный ракурс оставляет ПК 01 справа от меню.
            priorView=camera.CFrame
            camera.CFrame=CFrame.lookAt(spawnPosition+Vector3.new(0,6,-6),
                spawnPosition+Vector3.new(-7.6,4.5,-13))
        end
    elseif not paused and priorCameraType then
        if priorView then camera.CFrame=priorView; priorView=nil end
        camera.CameraType=priorCameraType
        priorCameraType=nil
    end
end

local lastScreen=nil
local function update()
    local paused=screen=="pause"
    local walking=screen=="walk"
    local onPC=type(screen)=="number"
    if lastScreen~=screen then
        prompts.Enabled=walking
        guiService.TouchControlsEnabled=walking
        backdrop.Enabled=onPC
        desktop.Visible=onPC
        hud.Visible=walking
        menu.Visible=not walking and not onPC
        lastScreen=screen
    end
    pauseCamera(paused or onPC or (screen=="menu" and spawnPosition~=nil))
    language.Text=if lang=="ru" then "EN" else "RU"
    play.Visible=data~=nil
    play.Text=if paused then tr("Продолжить","Resume") else tr("Войти в мастерскую","Enter workshop")
    guide.Text=if help then tr("Назад","Back") else tr("Как играть","How to play")
    description.Text=if help then tr("1. Подойди к ПК 01 → FarmOS.\n2. Управление → Запустить.\n3. Продай ISK в кошельке.\n4. ПК 02 доступен в TechShop.",
        "1. Go to PC 01 → FarmOS.\n2. Controls → Start.\n3. Sell ISK in Wallet.\n4. Get PC 02 from TechShop.")
        elseif paused then tr("ПАУЗА\nПерсонаж и ферма заморожены. Добыча и расходы остановлены.",
        "PAUSED\nYour character and farm are frozen. Mining and costs have stopped.")
        else tr("ЦЮРИЗ   /   МАСТЕРСКАЯ\nНачни с основного ПК. Добывай монеты и следи за расходами.","TSYURIZ   /   WORKSHOP\nStart at the main PC. Mine coins and manage your power bill.")
    resize()
    if not data then save.Text=tr("Загрузка…","Loading…"); return end
    save.Text=if status=="demo" then tr("Без сохранения","Practice • no saving") elseif status=="warning" then tr("Ошибка записи","Save failed") else tr("Автосохранение включено","Autosave enabled")
    save.TextColor3=if status=="saved" then muted else coral
    local unit=tr("Рб","Rb")
    local balance=data.cash/600
    cash.Text=string.format("%.2f %s",balance,unit)
    cash.TextColor3=if balance<0 then coral else mint
    stock.Text=string.format("%.2f ISK",data.stock/120)
    pause.Text=tr("Ⅱ  Пауза","Ⅱ  Pause")
    local alert=nil
    for i,pc in data.pcs do
        if pc.dirty or pc.trip then alert=i; break end
    end
    local reminder=if data.reserve then tr("ПК 02 оплачен. ПК 01 → TechShop → Установить.","PC 02 paid. PC 01 → TechShop → Install.")
        elseif not data.sold then tr("Подойди к ПК 01 и нажми FarmOS","Go to PC 01 and select FarmOS")
        elseif #data.pcs==1 and balance>=Farm.price then tr("ПК 02 в продаже • ПК 01 → TechShop","PC 02 available • PC 01 → TechShop")
        else ""
    hint.TextColor3=if alert or status=="warning" then coral else white
    hint.Text=if status=="warning" then save.Text elseif alert then tr("Проверь охлаждение ПК 0","Check cooling on PC 0")..alert else reminder
    hintPanel.Visible=walking and hint.Text~=""
    if not onPC then return end
    local main=screen==1
    local pc=data.pcs[selected]
    home.Text=if app==0 then "FarmOS" else tr("‹ Домой","‹ Home")
    header.Text=if main then tr("ПК 01 • Главный","PC 01 • Main") else tr("ПК 02","PC 02")
    osPause.Text=tr("Пауза","Pause")
    close.Text=tr("Выйти","Exit")
    desktopFunds.Text=cash.Text.."   /   "..stock.Text
    local names={tr("Управление","Controls"),tr("Параметры","Specs"),tr("Кошелёк","Wallet"),"TechShop"}
    for i,button in shortcuts do
        button.Visible=main or i<=2
        captions[i].Text=names[i]
        pages[i].Visible=i==app
    end
    icons.Visible=app==0
    window.Visible=app~=0
    quickName.Text=header.Text.."   /   "..cash.Text
    quickTip.Text=if not main then tr("Кошелёк и TechShop на ПК 01.","Use PC 01 for Wallet and TechShop.")
        elseif data.reserve then reminder
        elseif alert then hint.Text
        elseif not pc.on then tr("Управление → Запустить","Controls → Start")
        else stock.Text.."   /   "..tr("Кошелёк → Продать","Wallet → Sell")
    if app==0 then return end
    title.Text=names[app]
    title.TextColor3=iconColors[app]
    selector.Visible=app<=2 and main and #data.pcs==2
    selector.Text=if selected==1 then tr("ПК 01 → ПК 02","PC 01 → PC 02") else tr("ПК 02 → ПК 01","PC 02 → PC 01")
    if app==4 then
        local owned=#data.pcs==2
        local affordable=data.cash>=Farm.price*600
        local reserved=data.reserve~=nil
        if not affordable or owned then confirm=false end
        shopTitle.Text=tr("ПК 02   /   ","PC 02   /   ")..Farm.spec.model.."   •   "..Farm.price.." "..unit
        details.Text=specification()
        offer.Text=if owned then tr("Компьютер установлен. Оба места заняты.","PC installed. Both slots in use.")
            elseif reserved then tr("Покупка сохранена. Повторная оплата не нужна.","Previously purchased. No extra charge.")
            elseif affordable then tr("После покупки останется ","After purchase  ")..string.format("%.2f %s",balance-Farm.price,unit)
            else tr("Для покупки не хватает ","Still needed  ")..string.format("%.2f %s",math.ceil((Farm.price*600-data.cash)/6)/100,unit)
        buy.BackgroundColor3=if owned then sky elseif affordable or reserved then mint else muted
        buy.Text=if owned then tr("Управлять ПК 02","Manage PC 02")
            elseif reserved then tr("Установить ПК 02 бесплатно","Install PC 02 for free")
            elseif confirm then tr("Подтвердить списание 340 Рб","Confirm purchase • 340 Rb")
            elseif affordable then tr("Купить ПК 02","Buy PC 02")
            else tr("Открыть кошелёк","Open Wallet")
        purchaseTip.Text=if owned then tr("Можно управлять с ПК 01 или через второй монитор.","Use the main PC or the new monitor.")
            elseif not affordable and not reserved then tr("Продай ISK в кошельке, чтобы пополнить баланс.","Sell ISK in Wallet to increase your balance.")
            else tr("Стол, системный блок, монитор и периферия.","Desk, tower, monitor and peripherals.")
        return
    end
    local watts=if pc.on then Farm.watts(pc) else 0
    local label=if pc.on then tr("Работает","Running") elseif pc.trip then tr("Перегрев","Overheated") else tr("Выключен","Offline")
    state.Text="0"..selected.."   •   "..string.format("%s    /    %d °C    /    %d W",label,pc.heat,watts)
    heat.Size=UDim2.fromScale(pc.heat/100,1)
    heat.BackgroundColor3=if pc.heat>=80 then coral else mint
    diagnostics.TextColor3=if pc.dirty then coral else sky
    diagnostics.Text=if pc.dirty then tr("Фильтр забит • слабый поток","Clogged filter • low airflow") else tr("Охлаждение исправно","Cooling normal")
    power.Text=if pc.on then tr("Выключить","Shut down") elseif pc.trip and pc.heat>=70 then tr("Охлаждение…","Cooling…") else tr("Запустить","Start")
    power.BackgroundColor3=if pc.on then coral else mint
    mode.Text=if pc.turbo then tr("Турбо → Эко","Turbo → Eco") else tr("Эко → Турбо","Eco → Turbo")
    clean.Text=if pc.dirty then tr("Очистить фильтр","Clean filter") else tr("Фильтр чист","Filter clean")
    clean.TextColor3=if pc.dirty and not pc.on then mint else muted
    tip.Text=if pc.dirty and pc.on then tr("Перед чисткой выключи питание.","Shut down before cleaning.")
        elseif pc.dirty then tr("Теперь очисти фильтр.","Clean the filter now.")
        elseif pc.trip and pc.heat>=70 then tr("Дождись температуры ниже 70 °C.","Wait until below 70 °C.")
        elseif not pc.on then tr("Нажми «Запустить» для добычи ISK.","Press Start to mine ISK.")
        elseif Farm.tariff(data)==60 then tr("Тариф вырос. Сравни режимы в кошельке.","Peak tariff. Check net income in Wallet.")
        else tr("Продажа ISK: ПК 01 → Кошелёк.","Sell ISK in Wallet on PC 01.")
    model.Text=Farm.spec.model.."   •   PC 0"..selected
    specs.Text=specification()
    telemetry.Text=string.format(tr("%.1f ISK/мин   •   %d W   •   %d °C\nНаработка фильтра  %d с","%.1f ISK/min   •   %d W   •   %d °C\nFilter runtime  %d s"),Farm.output(pc),watts,pc.heat,pc.age)
    local price=Farm.tariff(data)
    local left=(if price==20 then 240 else 300)-data.seconds%300
    funds.Text=string.format("%.2f %s    /    %.2f ISK",balance,unit,data.stock/120)
    income.Text=string.format(tr("Вся ферма   %+.1f Рб/мин","Whole farm   %+.1f Rb/min"),Farm.net(data))
    tariff.Text=string.format(tr("Тариф  %d Рб/кВт·ч   /   смена через %d с","Tariff  %d Rb/kWh   /   changes in %d s"),price,left)
    sell.Text=string.format(tr("Продать всё   •   %.2f Рб","Sell all   •   %.2f Rb"),data.stock/12)
    sell.BackgroundColor3=if data.stock>0 then mint else muted
    if data.stock==0 then sell.Text=tr("Нет монет для продажи","No coins to sell") end
    explanation.Text=tr("1 ISK = 10 Рб. Расходы уже вычтены из прогноза. Деньги поступают при продаже.","1 ISK = 10 Rb. Forecast includes electricity. Sell coins to receive cash.")
end

local function navigate(id)
    app=id
    confirm=false
    lastActionTime=-1
    body.CanvasPosition=Vector2.zero
    update()
end
guide.Activated:Connect(function() help=not help; update() end)
language.Activated:Connect(function()
    if data then event:FireServer(if lang=="ru" then "en" else "ru") end
end)
play.Activated:Connect(function()
    event:FireServer(if screen=="pause" then "resume" else "begin")
end)
close.Activated:Connect(function() event:FireServer("close") end)
home.Activated:Connect(function()
    selected=screen
    navigate(0)
end)
local function togglePause()
    if not data or screen=="menu" then return end
    event:FireServer(if screen=="pause" then "resume" else "pause")
end
pause.Activated:Connect(togglePause)
osPause.Activated:Connect(togglePause)
input.InputBegan:Connect(function(key,used)
    if not used and key.KeyCode==Enum.KeyCode.P then togglePause() end
end)
for i,button in shortcuts do
    button.Activated:Connect(function() navigate(i) end)
end
selector.Activated:Connect(function()
    if screen==1 and #data.pcs==2 then
        selected=3-selected
        navigate(app)
    end
end)
for button,command in {[power]="power",[mode]="mode",[clean]="clean",[sell]="sell"} do
    button.Activated:Connect(function()
        local now=os.clock()
        if now-lastActionTime<0.18 then return end
        lastActionTime=now
        event:FireServer(command,if command=="sell" then 1 else selected)
    end)
end
buy.Activated:Connect(function()
    if screen~=1 or app~=4 then return end
    if data.pcs[2] then
        selected=2
        navigate(1)
    elseif data.reserve then
        event:FireServer("install")
    elseif data.cash<Farm.price*600 then
        navigate(3)
    elseif confirm then
        confirm=false
        event:FireServer("buy")
    else
        confirm=true
    end
    update()
end)
event.OnClientEvent:Connect(function(snapshot,storage,nextScreen,spawn)
    if screen~=nextScreen then
        app=0
        selected=if type(nextScreen)=="number" then nextScreen else 1
        help=false
        confirm=false
        menuList.CanvasPosition=Vector2.zero
        icons.CanvasPosition=Vector2.zero
    end
    data,status,screen,spawnPosition=snapshot,storage,nextScreen,spawn
    if snapshot.lang~="" then lang=snapshot.lang end
    update()
end)
update()
while not data do event:FireServer("ready"); task.wait(1) end
