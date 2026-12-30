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
local selected=1
local started=false
local boot=true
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
local function place(obj,x,y)
    obj.AnchorPoint=Vector2.new(x,y)
    obj.Position=UDim2.fromScale(x,y)
end
local menu=box(gui,"Frame",0,0,350,264,ink)
place(menu,0.5,0.5)
local menuScale=Instance.new("UIScale",menu)
local brand=text(menu,20,16,226,32,15,mint)
brand.Text="Becorn i.    /    ALPHA  0.1"
local language=text(menu,266,10,66,44,15,white,tile)
local title=text(menu,20,60,310,88,31,white)
title.Text="Realistic Coin Farm\nMining Simulator"
local caption=text(menu,20,151,310,36,14,muted)
local play=text(menu,18,202,314,46,19,ink,mint)
local open=text(gui,0,0,132,46,16,ink,mint)
open.Position=UDim2.new(1,-142,0,8)
open.Visible=false
local panel=box(gui,"ScrollingFrame",0,0,354,520,ink)
panel.ScrollBarThickness=4
panel.ScrollBarImageColor3=sky
panel.CanvasSize=UDim2.fromOffset(0,520)
panel.ScrollingDirection=Enum.ScrollingDirection.Y
panel.Visible=false
local scale=Instance.new("UIScale",panel)
local function resize()
    local size=gui.AbsoluteSize
    menuScale.Scale=math.clamp(math.min((size.X-12)/350,(size.Y-12)/264),0.4,1.15)
    scale.Scale=math.clamp((size.X-16)/354,0.65,1)
    panel.Size=UDim2.fromOffset(354,math.clamp((size.Y-16)/scale.Scale,120,520))
    panel.AnchorPoint=Vector2.new(1,0)
    panel.Position=UDim2.new(1,-8,0,8)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local header=text(panel,14,6,150,44,22,white)
header.Text="FarmOS  /  01"
local locale=text(panel,209,6,64,44,14,white,tile)
local close=text(panel,282,6,56,44,22,white,tile)
close.Text="×"
local totals=text(panel,14,56,326,32,21,mint)
local forecast=text(panel,14,89,326,22,14,muted)
local tariff=text(panel,14,112,326,22,14,sky)
local tabs={text(panel,14,142,158,44,16,ink,sky),text(panel,180,142,158,44,16,white,tile)}
local machine=text(panel,14,193,326,28,18,white)
local track=box(panel,"Frame",14,228,324,7,tile)
local heat=box(track,"Frame",0,0,10,7,mint)
local diagnosis=text(panel,14,239,326,26,14,sky)
local power=text(panel,14,271,158,46,16,ink,mint)
local mode=text(panel,180,271,158,46,15,white,tile)
local clean=text(panel,14,324,158,46,14,white,tile)
local sell=text(panel,180,324,158,46,14,white,tile)
local buy=text(panel,14,377,324,44,15,ink,sky)
local tip=text(panel,14,426,326,59,15,white)
local save=text(panel,14,488,326,23,12,muted)
local notice=""
local untilTime=0
local function update()
    language.Text=if lang=="ru" then "EN" else "RU"
    locale.Text=language.Text
    play.Visible=data~=nil and not boot
    play.Text=tr("Войти в мастерскую","Enter workshop")
    caption.Text=tr("Загрузка мастерской…","Loading workshop…")
    if not data then return end
    local temporary=status=="demo"
    caption.Text=if temporary then tr("Пробный режим без сохранения","Practice mode • no saving") else tr("Цюриз   /   Домашняя мастерская","Tsyuriz   /   Home workshop")
    save.Text=if temporary then caption.Text elseif status=="warning" then tr("Ошибка записи • повторим позже","Save failed • retry pending") else tr("Автосохранение включено","Autosave enabled")
    save.TextColor3=if status=="saved" then muted else coral
    local pc=data.pcs[selected]
    local price=Farm.tariff(data)
    local nextChange=(if price==20 then 240 else 300)-data.seconds%300
    local profit=Farm.net(data)
    open.Text=if pc.dirty then "FarmOS   !" else "FarmOS   +"
    open.BackgroundColor3=if pc.dirty then coral else mint
    totals.Text=string.format("%.2f %s     /     %.2f ISK",data.cash/600,tr("Рб","Rb"),data.stock/120)
    forecast.Text=string.format(tr("Прогноз  %+.1f Рб/мин   •   1 ISK = 10 Рб","Forecast  %+.1f Rb/min   •   1 ISK = 10 Rb"),profit)
    tariff.Text=string.format(tr("Тариф  %d Рб/кВт·ч   /   смена через %d с","Power  %d Rb/kWh   /   changes in %d s"),price,nextChange)
    for i,button in tabs do
        button.Text=if data.pcs[i] then tr("ПК 0","PC 0")..i..(if data.pcs[i].dirty then "  !" else "") else tr("Свободно","Empty")
        button.BackgroundColor3=if i==selected then sky else tile
        button.TextColor3=if i==selected then ink else muted
    end
    local state=if pc.on then tr("Работает","Running") elseif pc.trip then tr("Перегрев","Overheated") else tr("Отключён","Offline")
    machine.Text=string.format("%s   /   %d °C   /   %d W",state,pc.heat,if pc.on then (if pc.turbo then 500 else 200) else 0)
    heat.Size=UDim2.fromScale(pc.heat/100,1)
    heat.BackgroundColor3=if pc.heat>=80 then coral else mint
    diagnosis.TextColor3=if pc.dirty then coral else muted
    diagnosis.Text=if pc.dirty then tr("Слабый поток воздуха • фильтр забит","Airflow low • clogged filter") else tr("Поток воздуха в норме","Airflow normal")
    power.Text=if pc.on then tr("Выключить","Shut down") else tr("Запустить","Start")
    power.BackgroundColor3=if pc.on then coral else mint
    mode.Text=if pc.turbo then tr("Турбо → Эко","Turbo → Eco") else tr("Эко → Турбо","Eco → Turbo")
    clean.Text=tr("Чистка фильтра","Clean filter")
    clean.TextColor3=if pc.dirty and not pc.on then mint else muted
    sell.Text=string.format(tr("Продать • %.1f Рб","Sell • %.1f Rb"),data.stock/12)
    buy.Text=if #data.pcs==1 then tr("Купить ПК 02   /   340 Рб","Buy PC 02   /   340 Rb") else tr("Оба ПК установлены","Both PCs installed")
    buy.BackgroundColor3=if #data.pcs==1 and data.cash>=204000 then mint else muted
    if os.clock()<untilTime then
        tip.Text=notice
    elseif pc.dirty then
        tip.Text=if pc.on then tr("Выключи ПК перед чисткой фильтра.","Switch off the PC before cleaning.") else tr("Нажми «Чистка фильтра». Обслуживание бесплатно.","Tap Clean filter. Maintenance is free.")
    elseif pc.trip and pc.heat>=70 then
        tip.Text=tr("Подожди, пока температура упадёт ниже 70 °C.","Wait until the PC cools below 70 °C.")
    elseif not pc.on then
        tip.Text=tr("Запусти ПК. Он начнёт добывать монеты ISK и расходовать электричество.","Start the PC to mine ISK and consume power.")
    elseif not data.sold then
        tip.Text=tr("Продай добытые ISK. На баланс поступают только деньги от продажи.","Sell your ISK to turn mined coins into cash.")
    elseif price==60 then
        tip.Text=tr("Пиковый тариф. Эко приносит больше прибыли. Проверь прогноз.","Peak tariff. Eco earns more. Check the forecast.")
    elseif not data.repaired then
        tip.Text=tr("Сравни режимы. Следи за нагревом и потоком воздуха.","Compare modes. Watch temperature and airflow.")
    elseif #data.pcs==1 then
        tip.Text=tr("Копи на второй ПК. Продавай ISK, чтобы пополнять баланс.","Save for PC 02. Sell ISK to increase your balance.")
    else
        tip.Text=tr("Управляй двумя ПК через вкладки. Прогноз общий.","Switch tabs to manage both PCs. Forecast covers both.")
    end
end

local function toggle()
    if not started then return end
    panel.Visible=not panel.Visible
    open.Visible=not panel.Visible
    panel.CanvasPosition=Vector2.zero
end
local function switch()
    lang=if lang=="ru" then "en" else "ru"
    if started then event:FireServer(lang,selected) end
    update()
end
language.Activated:Connect(switch)
locale.Activated:Connect(switch)
open.Activated:Connect(toggle)
close.Activated:Connect(toggle)
play.Activated:Connect(function()
    if started or not data then return end
    started=true
    menu.Visible=false
    toggle()
    event:FireServer("begin",selected)
    task.delay(0.25,function() event:FireServer(lang,selected) end)
end)
for i,button in tabs do
    button.Activated:Connect(function()
        if data.pcs[i] then selected=i; update() end
    end)
end
for button,command in {[power]="power",[mode]="mode",[clean]="clean",[sell]="sell",[buy]="buy"} do
    button.Activated:Connect(function()
        local pc=data.pcs[selected]
        untilTime=0
        if command=="clean" and (pc.on or not pc.dirty) then
            notice=if pc.on then tr("Сначала отключи питание.","Switch the PC off first.") else tr("Фильтр уже чист.","Filter is already clean.")
        elseif command=="buy" and #data.pcs==2 then
            notice=tr("В этой мастерской два места.","This workshop has two slots.")
        elseif command=="buy" and data.cash<204000 then
            notice=string.format(tr("Не хватает %.2f Рб. Продай монеты.","Need %.2f more Rb. Sell your coins."),340-data.cash/600)
        elseif command=="sell" and data.stock==0 then
            notice=tr("Нет монет для продажи.","No coins to sell yet.")
        else
            event:FireServer(command,selected)
            return
        end
        untilTime=os.clock()+2
        update()
    end)
end
input.InputBegan:Connect(function(key,used)
    if not used and key.KeyCode==Enum.KeyCode.F then toggle() end
end)
event.OnClientEvent:Connect(function(snapshot,storage)
    if not data and snapshot.lang~="" then lang=snapshot.lang end
    if data and #snapshot.pcs>#data.pcs then selected=2 end
    data=snapshot
    status=storage
    update()
end)
update()
task.delay(1.2,function() boot=false; update() end)
while not data do event:FireServer("ready",1); task.wait(1) end
