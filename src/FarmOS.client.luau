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
local data,status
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
local amber=rgb(255,195,83)
local screen="menu"
local tab=1
local help=false
local confirm=false
local pauseUntil=0
local lastActionTime=-1

-- Числа видны и при закрытом терминале. Все суммы считаются на сервере.
local hud=box(gui,"Frame",0,0,350,48,ink)
hud.AnchorPoint=Vector2.new(0.5,0)
hud.Position=UDim2.new(0.5,0,0,4)
local cash=text(hud,12,0,106,48,17,mint)
local stock=text(hud,122,0,117,48,15,white)
local pause=text(hud,244,3,102,42,15,white,tile)
local hudScale=Instance.new("UIScale",hud)
local banner=box(gui,"Frame",0,0,340,46,ink)
banner.AnchorPoint=Vector2.new(0.5,0)
banner.Position=UDim2.new(0.5,0,0,57)
local bannerScale=Instance.new("UIScale",banner)
local hint=text(banner,12,2,316,42,14,sky)

local shade=box(gui,"Frame",0,0,0,0,ink)
shade.BackgroundTransparency=0.36
shade.Size=UDim2.new(1,0,1,-54)
shade.Position=UDim2.fromOffset(0,54)
shade.Active=true
local panel=box(shade,"Frame",0,0,420,336,ink)
panel.AnchorPoint=Vector2.new(0.5,0.5)
panel.Position=UDim2.fromScale(0.5,0.5)
local scale=Instance.new("UIScale",panel)
local header=text(panel,14,4,272,46,21,white)
local language=text(panel,296,5,55,44,15,sky,tile)
local close=text(panel,359,5,48,44,22,white,tile)
close.Text="×"
-- В первом лице освободить указатель только при открытой панели.
language.Modal=true
local content=box(panel,"ScrollingFrame",0,56,420,278,nil)
content.ScrollBarThickness=4
content.ScrollBarImageColor3=sky
content.ScrollingDirection=Enum.ScrollingDirection.Y
content.CanvasSize=UDim2.fromOffset(0,278)

local function resize()
    local size=gui.AbsoluteSize
    hudScale.Scale=math.clamp((size.X-8)/350,0.5,1)
    bannerScale.Scale=hudScale.Scale
    local top=if hud.Visible then 54 else 0
    shade.Position=UDim2.fromOffset(0,top)
    shade.Size=UDim2.new(1,0,1,-top)
    local available=size.Y-top-10
    local factor=math.min(1.2,math.max(0.84,available/336))
    scale.Scale=math.clamp((size.X-12)/420,0.5,factor)
    local h=math.clamp(available/scale.Scale,132,336)
    panel.Size=UDim2.fromOffset(420,h)
    content.Size=UDim2.fromOffset(420,h-58)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
local function page()
    return box(content,"Frame",0,0,414,278,nil)
end
local menu,shop,osPage=page(),page(),page()
local title=text(menu,16,2,388,52,24,mint)
local play=text(menu,14,61,392,49,18,ink,mint)
local guide=text(menu,14,118,392,44,16,white,tile)
local description=text(menu,16,167,388,79,15,white)
local save=text(menu,16,246,388,24,13,muted)
local shopTitle=text(shop,14,2,390,34,21,amber)
local details=text(shop,14,40,390,78,16,white)
local offer=text(shop,14,122,390,44,16,muted)
local buy=text(shop,14,174,392,48,16,ink,amber)
local purchaseTip=text(shop,14,228,390,42,14,sky)
local tabs={}
for i=1,3 do
    tabs[i]=text(osPage,14+(i-1)*132,0,128,44,15,white,tile)
end
local function subpage()
    return box(osPage,"Frame",0,54,414,220,nil)
end
local control,info,wallet=subpage(),subpage(),subpage()
local state=text(control,14,0,390,28,18,white)
local track=box(control,"Frame",14,33,390,7,tile)
local heat=box(track,"Frame",0,0,1,7,mint)
local diagnostics=text(control,14,44,390,26,15,sky)
local power=text(control,14,74,191,46,16,ink,mint)
local mode=text(control,213,74,191,46,16,white,tile)
local clean=text(control,14,127,390,44,15,white,tile)
local tip=text(control,14,176,390,42,14,muted)
local model=text(info,14,0,390,32,20,sky)
local specs=text(info,14,36,390,108,16,white)
local telemetry=text(info,14,148,390,62,15,mint)
local funds=text(wallet,14,0,390,32,20,mint)
local income=text(wallet,14,36,390,26,16,white)
local tariff=text(wallet,14,67,390,28,15,sky)
local sell=text(wallet,14,105,390,47,16,ink,mint)
local explanation=text(wallet,14,159,390,58,14,muted)

local function specification()
    local s=Farm.spec
    return string.format("CPU   %s     /     GPU   %s\nRAM   %s     /     %s\n%s   %s   •   200 W / 500 W",
        s.cpu,s.gpu,s.ram,s.disk,tr("Блок питания","PSU"),s.psu)
end

local priorCameraType
local function pauseCamera(paused)
    local camera=workspace.CurrentCamera
    if not camera then return end
    if paused and not priorCameraType then
        priorCameraType=camera.CameraType
        camera.CameraType=Enum.CameraType.Scriptable
    elseif not paused and priorCameraType then
        camera.CameraType=priorCameraType
        priorCameraType=nil
    end
end

local function update()
    local paused=screen=="pause"
    pauseCamera(paused)
    local inMenu=screen=="menu" or paused
    local walking=screen=="walk"
    local onPC=type(screen)=="number"
    hud.Visible=not inMenu
    shade.Visible=not walking
    banner.Visible=walking
    prompts.Enabled=walking
    menu.Visible=inMenu
    shop.Visible=screen=="shop"
    osPage.Visible=onPC
    close.Visible=not inMenu
    language.Text=if lang=="ru" then "EN" else "RU"
    resize()
    header.Text=if paused then tr("Пауза  /  0.2","Paused  /  0.2") else "ALPHA   /   0.2"
    title.Text=if paused then tr("Ферма остановлена","Farm paused") else "Realistic Coin Farm Mining Simulator"
    play.Visible=data~=nil
    play.Text=if paused then tr("Продолжить","Resume") else tr("Войти в мастерскую","Enter workshop")
    guide.Text=if help then tr("Назад","Back") else tr("Как играть","How to play")
    description.Text=if help then tr("Подойди к монитору → FarmOS → Запустить. Продай ISK в кошельке. При засоре выключи ПК и очисти фильтр. Второй ПК продаётся в TechShop.",
        "Walk to the monitor → FarmOS → Start. Sell ISK in Wallet. Shut down before cleaning the filter. Buy PC 02 at TechShop.")
        elseif paused then tr("Добыча, счета, нагрев и тариф заморожены. У других игроков время идёт.",
        "Mining, bills, temperature and tariff are frozen. Other players continue.")
        else tr("Цюриз   /   Мастерская\nЗапусти ферму, следи за расходами и накопи на второй компьютер.",
        "Tsyuriz   /   Workshop\nStart mining, manage costs and save up for a second PC.")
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
    hint.TextColor3=if alert or status=="warning" then coral else sky
    hint.Text=if status=="warning" then save.Text
        elseif alert then tr("Проверь охлаждение ПК 0","Check cooling on PC 0")..alert
        elseif #data.pcs==1 and balance>=Farm.price then tr("За ПК 02 — к жёлтой стойке TechShop","Visit the yellow TechShop kiosk for PC 02")
        elseif not data.sold then tr("Подойди к монитору и нажми FarmOS","Walk to a monitor and select FarmOS")
        elseif #data.pcs==1 then tr("ПК 02 • 340 Рб в TechShop справа","PC 02 • 340 Rb at TechShop on the right")
        else tr("Для управления подойди к нужному ПК","Approach a PC to manage it")
    if shop.Visible then
        header.Text="TechShop   /   01"
        shopTitle.Text=Farm.spec.model.."   •   "..Farm.price.." "..unit
        details.Text=specification()
        local owned=#data.pcs==2
        local affordable=data.cash>=Farm.price*600
        if not affordable then confirm=false end
        offer.Text=if owned then tr("Оба рабочих места установлены","Both stations installed")
            elseif affordable then tr("После покупки останется ","After purchase  ")..string.format("%.2f %s",balance-Farm.price,unit)
            else tr("Не хватает ","Still needed  ")..string.format("%.2f %s",Farm.price-balance,unit)
        buy.Visible=not owned and affordable
        buy.Text=if confirm then tr("Подтвердить списание 340 Рб","Confirm purchase • 340 Rb") else tr("Купить ПК 02","Buy PC 02")
        purchaseTip.Text=if owned then tr("Запусти второй ПК у нового монитора.","Start PC 02 at its monitor.") else tr("В комплекте стол, корпус, монитор и периферия.","Includes desk, tower, monitor and peripherals.")
    end
    if not onPC then return end
    local pc=data.pcs[screen]
    header.Text="FarmOS   /   PC 0"..screen
    local names={tr("Управление","Controls"),tr("Параметры","Specs"),tr("Кошелёк","Wallet")}
    for i,button in tabs do
        button.Text=names[i]
        button.BackgroundColor3=if tab==i then sky else tile
        button.TextColor3=if tab==i then ink else white
    end
    control.Visible=tab==1
    info.Visible=tab==2
    wallet.Visible=tab==3
    local watts=if pc.on then Farm.watts(pc) else 0
    local label=if pc.on then tr("Работает","Running") elseif pc.trip then tr("Перегрев","Overheated") else tr("Выключен","Offline")
    state.Text=string.format("%s    /    %d °C    /    %d W",label,pc.heat,watts)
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
        else tr("Продавай ISK во вкладке «Кошелёк».","Sell ISK in Wallet.")
    model.Text=Farm.spec.model
    specs.Text=specification()
    telemetry.Text=string.format(tr("%.1f ISK/мин   •   %d W   •   %d °C\nНаработка фильтра  %d с","%.1f ISK/min   •   %d W   •   %d °C\nFilter runtime  %d s"),Farm.output(pc),watts,pc.heat,pc.age)
    local price=Farm.tariff(data)
    local left=(if price==20 then 240 else 300)-data.seconds%300
    funds.Text=string.format("%.2f %s    /    %.2f ISK",balance,unit,data.stock/120)
    income.Text=string.format(tr("Вся ферма   %+.1f Рб/мин","Whole farm   %+.1f Rb/min"),Farm.net(data))
    tariff.Text=string.format(tr("Тариф  %d Рб/кВт·ч   /   смена через %d с","Tariff  %d Rb/kWh   /   changes in %d s"),price,left)
    sell.Text=string.format(tr("Продать всё   •   %.2f Рб","Sell all   •   %.2f Rb"),data.stock/12)
    sell.BackgroundColor3=if data.stock>0 then mint else muted
    explanation.Text=tr("1 ISK = 10 Рб. Прогноз учитывает электричество. Деньги поступают при продаже.","1 ISK = 10 Rb. Forecast includes electricity. Sell coins to receive cash.")
end

local function resetScroll() content.CanvasPosition=Vector2.zero end
guide.Activated:Connect(function() help=not help; update() end)
language.Activated:Connect(function()
    if data then event:FireServer(if lang=="ru" then "en" else "ru") end
end)
play.Activated:Connect(function()
    event:FireServer(if screen=="pause" then "resume" else "begin")
end)
close.Activated:Connect(function() event:FireServer("close") end)
local function togglePause()
    if not data or screen=="menu" or os.clock()<pauseUntil then return end
    pauseUntil=os.clock()+0.2
    event:FireServer(if screen=="pause" then "resume" else "pause")
end
pause.Activated:Connect(togglePause)
input.InputBegan:Connect(function(key,used)
    if not used and key.KeyCode==Enum.KeyCode.P then togglePause() end
end)
for i,button in tabs do
    button.Activated:Connect(function() tab=i; lastActionTime=-1; resetScroll(); update() end)
end
for button,command in {[power]="power",[mode]="mode",[clean]="clean",[sell]="sell"} do
    button.Activated:Connect(function()
        local now=os.clock()
        if now-lastActionTime<0.18 then return end
        lastActionTime=now
        event:FireServer(command,screen)
    end)
end
buy.Activated:Connect(function()
    if confirm then
        confirm=false
        event:FireServer("buy")
    else
        confirm=true
    end
    update()
end)
event.OnClientEvent:Connect(function(snapshot,storage,nextScreen)
    if screen~=nextScreen then
        lastActionTime=-1
        tab=1
        help=false
        confirm=false
        resetScroll()
    end
    data,status,screen=snapshot,storage,nextScreen
    if snapshot.lang~="" then lang=snapshot.lang end
    update()
end)
update()
while not data do event:FireServer("ready"); task.wait(1) end
