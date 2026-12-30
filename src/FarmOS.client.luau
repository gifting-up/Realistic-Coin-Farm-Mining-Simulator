local player=game:GetService("Players").LocalPlayer
local shared=game:GetService("ReplicatedStorage")
local event=shared:WaitForChild("FarmEvent")
local Farm=require(shared:WaitForChild("Farm"))
local input=game:GetService("UserInputService")
local gui=Instance.new("ScreenGui")
gui.Name="FarmOS"
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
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
-- «Ледник». Три складки из градиентных слоёв без сетевых изображений.
gradient(wall,rgb(5,16,43),rgb(27,92,169),24)
local function fold(x,y,width,height,tilt,twist,light,shadow)
    for n=0,15 do
        local f=n/15
        local leaf=solid(wall,0,0,0,0,rgb(255,255,255))
        leaf.AnchorPoint=Vector2.new(0.5,0.5)
        leaf.Position=UDim2.fromScale(x+0.12*f,y+0.22*f)
        leaf.Size=UDim2.fromScale(width*(1-0.42*f),height*(1-0.36*f))
        leaf.Rotation=tilt+twist*f
        Instance.new("UICorner",leaf).CornerRadius=UDim.new(0.42,0)
        gradient(leaf,light:Lerp(shadow,f*0.78),shadow,74+35*f)
    end
end
fold(0.73,0.58,0.55,0.82,32,-62,rgb(127,246,243),rgb(8,33,121))
fold(0.57,0.71,0.61,0.65,-35,49,rgb(147,204,255),rgb(10,31,104))
fold(0.85,0.95,0.86,0.69,-24,-23,rgb(58,212,255),rgb(5,20,61))

-- В правом углу только цифры. Системные кнопки Roblox находятся слева.
game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
local overlay=Instance.new("ScreenGui")
overlay.Name="FarmBalance"
overlay.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets
overlay.ResetOnSpawn=false
overlay.DisplayOrder=6
overlay.Parent=gui.Parent
local hud=box(overlay,"Frame",0,0,158,46,nil)
hud.Name="Balance"
hud.AnchorPoint=Vector2.new(1,0)
hud.Position=UDim2.new(1,-5,0,3)
local cash=text(hud,0,0,158,24,17,mint)
local stock=text(hud,0,23,158,21,14,sky)
local function outline(label)
    label.TextStrokeTransparency=0.25
    label.TextStrokeColor3=rgb(4,13,28)
end
for _,label in {cash,stock} do
    label.TextXAlignment=Enum.TextXAlignment.Right
    outline(label)
end
local pause=text(gui,8,6,88,42,14,white,ink)
local hint=text(gui,105,6,0,42,13,white)
hint.Size=UDim2.new(1,-115,0,42)
outline(hint)

-- На паузе мастерская видна только в маленьком статичном окне.
local matte=solid(backdrop,0,0,0,0,ink)
matte.Name="PauseBackdrop"
matte.Size=UDim2.fromScale(1,1)
matte.Active=true
local preview=box(gui,"ViewportFrame",0,0,0,0,nil)
preview.Name="WorkshopPreview"
preview.AnchorPoint=Vector2.new(0.5,0.5)
preview.BackgroundColor3=rgb(151,192,218)
preview.BackgroundTransparency=0
preview.Ambient=rgb(180,198,215)
preview.LightColor=rgb(255,247,233)
preview.LightDirection=Vector3.new(-0.45,-1,-0.65)
local camera=Instance.new("Camera",preview)
preview.CurrentCamera=camera
local frozen
local function snapshotRoom(room)
    if frozen then frozen:Destroy(); frozen=nil end
    preview.Visible=false
    local current=workspace.CurrentCamera
    if not room or not current then return end
    camera.CFrame=current.CFrame
    camera.FieldOfView=current.FieldOfView
    frozen=room:Clone()
    if frozen then
        frozen.Parent=preview
        preview.Visible=true
    end
end
local menu=solid(gui,0,0,0,0,ink)
menu.Name="SideMenu"
menu.AnchorPoint=Vector2.new(0,0)
local menuList=scroll(menu,280,266)
local menuScale=Instance.new("UIScale",menuList)
local version=text(menuList,18,6,175,20,11,muted)
version.Text="ALPHA   v0.4"
local language=text(menuList,214,3,48,40,14,sky,tile)
language.Modal=true
local wordmark=text(menuList,18,27,182,25,15,white)
wordmark.RichText=true
wordmark.Text='<font color="#ff8879">REALISTIC</font> <font color="#68f4b7">COIN</font> <font color="#72c8ff">FARM</font>'
local subtitle=text(menuList,18,52,244,20,12,muted)
local play=text(menuList,18,85,244,44,16,ink,mint)
local guide=text(menuList,18,135,244,42,15,white,tile)
local description=text(menuList,18,181,244,62,13,white)
local save=text(menuList,18,244,244,20,11,muted)

local desktop=box(gui,"Frame",0,0,0,0,nil)
desktop.Name="Desktop"
desktop.Size=UDim2.fromScale(1,1)
desktop.Active=true
local icons=scroll(desktop,180,300)
icons.Name="Launcher"
local shortcuts={}
local captions={}
local iconColors={mint,sky,coral,mint}
local function shortcut(i)
    local button=text(icons,0,0,88,72,12,white,ink)
    button.Name="Shortcut"..i
    button.BackgroundTransparency=1
    local c=iconColors[i]
    local icon=box(button,"Frame",28,6,52,52,c)
    Instance.new("UIScale",icon).Scale=0.62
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
    captions[i]=centered(text(button,0,40,88,24,12,white))
    outline(captions[i])
end
for i=1,4 do shortcut(i) end

-- Строка заголовка остаётся на экране даже на узком телефоне.
local window=box(desktop,"Frame",0,0,422,310,ink)
window.Name="Program"
window.Active=true
window.AnchorPoint=Vector2.new(0.5,0.5)
window.Position=UDim2.new(0.5,0,0.5,-23)
local windowScale=Instance.new("UIScale",window)
local title=text(window,14,2,172,42,18,white)
local selector=text(window,184,3,135,40,14,sky,tile)
local minimize=text(window,326,2,42,42,19,white,tile)
minimize.Text="—"
local dismiss=text(window,372,2,44,42,22,white,tile)
dismiss.Text="×"
solid(window,0,47,422,1,tile)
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
local function row(parent,y)
    local key=text(parent,14,y,163,26,14,muted)
    local value=text(parent,182,y,222,26,15,white)
    value.TextXAlignment=Enum.TextXAlignment.Right
    return {key=key,value=value}
end
local parts={}
for i=1,6 do parts[i]=row(info,34+27*(i-1)) end
local telemetry=text(info,14,202,390,36,14,mint)
local funds=text(wallet,14,2,390,30,18,mint)
local grossRow=row(wallet,37)
local costRow=row(wallet,64)
local netRow=row(wallet,91)
local tariff=text(wallet,14,121,390,30,14,sky)
local sell=text(wallet,14,155,390,46,16,ink,mint)
local explanation=text(wallet,14,205,390,37,13,muted)
local shopTitle=text(shop,14,0,390,31,18,sky)
local details=text(shop,14,33,390,66,15,white)
local offer=text(shop,14,103,390,44,15,white)
local buy=text(shop,14,152,390,46,16,ink,mint)
local purchaseTip=text(shop,14,202,390,46,14,muted)

local minimized=0
local startOpen=false
local dismissStart=text(desktop,0,0,0,0,12,white,ink)
dismissStart.Size=UDim2.fromScale(1,1)
dismissStart.BackgroundTransparency=1
local startMenu=box(desktop,"Frame",8,0,202,224,ink)
startMenu.Name="StartMenu"
startMenu.AnchorPoint=Vector2.new(0,1)
startMenu.Position=UDim2.new(0,8,1,-52)
local startList=scroll(startMenu,202,224)
local header=text(startList,12,4,180,36,14,sky)
local launches={}
local entries={}
for i=1,4 do
    local b=text(startList,8,42+44*(i-1),184,41,14,white,tile)
    entries[i]=text(b,18,0,158,41,14,white)
    solid(b,6,9,3,23,iconColors[i])
    launches[i]=b
end
local bar=solid(desktop,0,0,0,46,ink)
bar.Name="Taskbar"
bar.Size=UDim2.new(1,0,0,46)
bar.Position=UDim2.new(0,0,1,-46)
local start=text(bar,4,2,87,42,14,white,tile)
start.Modal=true
local startLabel=text(start,29,1,55,40,13,white)
for i,c in colors do solid(start,4+i*5,12,4,18,c) end
local taskButton=text(bar,96,2,115,42,13,white,tile)
taskButton.Name="RunningApp"
local activeLine=solid(taskButton,8,39,0,2,mint)
activeLine.Size=UDim2.new(1,-16,0,2)
local stationName=text(bar,0,0,140,46,13,muted)
stationName.Position=UDim2.new(1,-293,0,0)
local osPause=text(bar,0,2,69,42,13,white,tile)
osPause.Position=UDim2.new(1,-149,0,2)
local close=text(bar,0,2,72,42,13,white,tile)
close.Position=UDim2.new(1,-76,0,2)

local function fitOverlay()
    -- На коротком экране открытая программа занимает верхний угол.
    local w,h=gui.AbsoluteSize.X,gui.AbsoluteSize.Y
    icons.Visible=app==0 or (w>=720 and h>=340)
    local roomForFunds=w>=850 or h>=510
    hud.Visible=screen=="walk" or (type(screen)=="number" and (app==0 or roomForFunds))
end
local function resize()
    fitOverlay()
    local size=gui.AbsoluteSize
    local w,h=math.max(size.X,240),math.max(size.Y,170)
    local stacked=w<480 and h>=420
    local mw=if stacked then math.min(320,w) else math.min(306,math.max(210,w*0.46),w)
    local mh=if stacked then math.min(320,h*0.62) else h
    local f=math.min(mw/280,math.clamp(mh/266,0.84,1.08))
    menu.Size=UDim2.fromOffset(mw,mh)
    menu.Position=UDim2.fromOffset(0,if stacked and screen=="pause" then h-mh else 0)
    menuScale.Scale=f
    menuList.Size=UDim2.fromOffset(280,math.min(266,mh/f))
    menuList.Position=UDim2.fromOffset((mw-280*f)/2,math.max(0,(mh-266*f)/2))
    local pw=if stacked then w else w-mw
    local ph=if stacked then h-mh else h
    local ratio=math.clamp(w/h,1.1,2.1)
    local width=math.min(pw*0.84,ph*ratio*0.72,760)
    preview.Size=UDim2.fromOffset(width,width/ratio)
    preview.Position=UDim2.fromOffset(w-pw/2,ph/2)
    local rows=math.clamp(math.floor((h-52)/72),1,4)
    local count=if screen==2 then 2 else 4
    local columns=math.min(math.ceil(count/rows),math.floor((w-10)/88))
    icons.Position=UDim2.fromOffset(6,4)
    icons.Size=UDim2.fromOffset(88*columns+4,h-52)
    icons.CanvasSize=UDim2.fromOffset(0,math.ceil(count/columns)*72)
    for i,button in shortcuts do
        button.Position=UDim2.fromOffset(((i-1)%columns)*88,math.floor((i-1)/columns)*72)
    end
    local z=math.clamp((w-12)/422,0.54,math.clamp((h-58)/310,0.9,1.2))
    windowScale.Scale=z
    local height=math.min(310,(h-58)/z)
    window.Size=UDim2.fromOffset(422,height)
    body.Size=UDim2.fromOffset(422,height-56)
    startLabel.Visible=w>=345
    local startWidth=if startLabel.Visible then 87 else 44
    start.Size=UDim2.fromOffset(startWidth,42)
    taskButton.Position=UDim2.fromOffset(startWidth+9,2)
    taskButton.Size=UDim2.fromOffset(math.min(115,w-startWidth-162),42)
    stationName.Visible=w>=522
    local listHeight=math.min(h-58,if screen==2 then 134 else 224)
    startMenu.Size=UDim2.fromOffset(202,listHeight)
    startList.Size=UDim2.fromScale(1,1)
    startList.CanvasSize=UDim2.fromOffset(0,if screen==2 then 134 else 224)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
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
local roomModel
local function update()
    local paused=screen=="pause"
    local walking=screen=="walk"
    local onPC=type(screen)=="number"
    if lastScreen~=screen then
        prompts.Enabled=walking
        guiService.TouchControlsEnabled=walking
        backdrop.Enabled=onPC or paused
        wall.Visible=onPC
        matte.Visible=paused
        desktop.Visible=onPC
        pause.Visible=walking
        hint.Visible=walking
        menu.Visible=not walking and not onPC
        snapshotRoom(if paused then roomModel else nil)
        lastScreen=screen
        resize()
    end
    pauseCamera(paused or onPC or (screen=="menu" and spawnPosition~=nil))
    language.Text=if lang=="ru" then "EN" else "RU"
    play.Visible=data~=nil
    subtitle.Text=if paused then tr("ПАУЗА","PAUSED") else "M I N I N G   S I M U L A T O R"
    play.Text=if paused then tr("Продолжить","Resume") else tr("Войти в мастерскую","Enter workshop")
    guide.Text=if help then tr("Назад","Back") else tr("Как играть","How to play")
    description.Text=if help then tr("1. ПК 01 → FarmOS → Управление\n2. Запусти добычу и продай ISK в кошельке.\n3. Купи ПК 02 в TechShop.",
        "1. PC 01 → FarmOS → Controls\n2. Start mining and sell ISK in Wallet.\n3. Buy PC 02 in TechShop.")
        elseif paused then tr("Добыча и расходы остановлены.","Mining and power charges are paused.")
        else tr("Цюриз   /   Мастерская","Tsyuriz   /   Workshop")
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
    hint.TextColor3=if alert or status=="warning" then coral else white
    hint.Text=if status=="warning" then save.Text
        elseif alert then tr("Проверь охлаждение ПК 0","Check cooling on PC 0")..alert
        elseif data.reserve then tr("ПК 01 → TechShop → Установить","PC 01 → TechShop → Install")
        elseif not data.sold and not data.pcs[1].on then tr("Подойди к ПК 01 → FarmOS","Go to PC 01 → FarmOS")
        else ""
    if not onPC then return end
    local main=screen==1
    local pc=data.pcs[selected]
    startLabel.Text=tr("Пуск","Start")
    startMenu.Visible=startOpen
    dismissStart.Visible=startOpen
    header.Text=if main then tr("ПК 01  •  Главный","PC 01  •  Main") else tr("ПК 02  •  Узел","PC 02  •  Node")
    stationName.Text=header.Text
    osPause.Text=tr("Пауза","Pause")
    close.Text=tr("Выйти","Exit")
    local names={tr("Управление","Controls"),tr("Параметры","Specs"),tr("Кошелёк","Wallet"),"TechShop"}
    for i,button in shortcuts do
        button.Visible=main or i<=2
        captions[i].Text=names[i]
        launches[i].Visible=button.Visible
        entries[i].Text=names[i]
        pages[i].Visible=i==app
    end
    local taskId=if app~=0 then app else minimized
    taskButton.Visible=taskId~=0
    taskButton.Text=names[taskId] or ""
    activeLine.BackgroundColor3=if app~=0 then iconColors[app] else muted
    fitOverlay()
    window.Visible=app~=0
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
        local offerSpec=Farm.specs[2]
        local price=Farm.price.." "..unit
        shopTitle.Text=tr("ПК 02   /   ","PC 02   /   ")..offerSpec.model.."   •   "..price
        details.Text=string.format("%s    /    %s\n%s RAM    /    %s\n%g – %g ISK/%s    /    %d – %d W",
            offerSpec.cpu,offerSpec.gpu,offerSpec.ram,offerSpec.disk,offerSpec.ecoRate,offerSpec.turboRate,
            tr("мин","min"),offerSpec.eco,offerSpec.turbo)
        offer.Text=if owned then tr("Оба рабочих места заняты.","Both stations installed.")
            elseif reserved then tr("Покупка сохранена. Повторная оплата не нужна.","Previously purchased. No extra charge.")
            elseif affordable then tr("После покупки останется ","After purchase  ")..string.format("%.2f %s",balance-Farm.price,unit)
            else tr("Для покупки не хватает ","Still needed  ")..string.format("%.2f %s",math.ceil((Farm.price*600-data.cash)/6)/100,unit)
        buy.BackgroundColor3=if owned then sky elseif affordable or reserved then mint else muted
        buy.Text=if owned then tr("Управлять ПК 02","Manage PC 02")
            elseif reserved then tr("Установить ПК 02 бесплатно","Install PC 02 for free")
            elseif confirm then tr("Подтвердить списание ","Confirm purchase • ")..price
            elseif affordable then tr("Купить ПК 02","Buy PC 02")
            else tr("Открыть кошелёк","Open Wallet")
        purchaseTip.Text=if owned then tr("Управление доступно с обоих ПК.","Use either monitor to manage PC 02.")
            elseif not affordable and not reserved then tr("Продай ISK в кошельке, чтобы пополнить баланс.","Sell ISK in Wallet to increase your balance.")
            else tr("В комплекте стол, монитор, клавиатура и мышь.","Includes desk, monitor, keyboard and mouse.")
        return
    end
    local spec=Farm.specs[selected]
    local watts=Farm.watts(pc,selected)
    local cooling=pc.trip and pc.heat>=70
    local label=if pc.on then tr("Работает","Running") elseif pc.trip then tr("Перегрев","Overheated") else tr("Выключен","Offline")
    state.Text=tr("ПК ","PC ").."0"..selected.."   •   "..string.format("%s    /    %d °C    /    %d W",label,pc.heat,watts)
    heat.Size=UDim2.fromScale(pc.heat/100,1)
    heat.BackgroundColor3=if pc.heat>=80 then coral else mint
    diagnostics.TextColor3=if pc.dirty then coral else sky
    diagnostics.Text=string.format("%g ISK/%s   •   ",Farm.output(pc,selected),tr("мин","min"))..
        (if pc.dirty then tr("Фильтр забит","Clogged filter") else tr("Охлаждение в норме","Cooling normal"))
    power.Text=if pc.on then tr("Выключить","Shut down") elseif cooling then tr("Охлаждение…","Cooling…") else tr("Запустить","Start")
    power.BackgroundColor3=if cooling then muted elseif pc.on then coral else mint
    power.Interactable=not cooling
    mode.Text=if pc.turbo then tr("Турбо → Эко","Turbo → Eco") else tr("Эко → Турбо","Eco → Turbo")
    clean.Text=if pc.dirty then tr("Очистить фильтр","Clean filter") else tr("Фильтр чист","Filter clean")
    clean.Interactable=pc.dirty and not pc.on
    clean.TextColor3=if clean.Interactable then mint else muted
    tip.Text=if pc.dirty and pc.on then tr("Перед чисткой выключи питание.","Shut down before cleaning.")
        elseif pc.dirty then tr("Теперь очисти фильтр.","Clean the filter now.")
        elseif cooling then tr("Дождись температуры ниже 70 °C.","Wait until below 70 °C.")
        elseif not pc.on then tr("Запусти добычу ISK.","Start mining ISK.")
        elseif Farm.tariff(data)==Farm.peakTariff then tr("Высокий тариф. Эко выгоднее.","Peak tariff. Eco is more profitable.")
        else tr("Продажа ISK  •  ПК 01 → Кошелёк","Sell ISK  •  PC 01 → Wallet")
    model.Text=spec.model.."   •   PC 0"..selected
    local keys={tr("Процессор","CPU"),tr("Видеокарта","GPU"),tr("Память","Memory"),tr("Накопитель","Storage"),tr("Блок питания","PSU"),tr("Эко / Турбо","Eco / Turbo")}
    local values={spec.cpu,spec.gpu,spec.ram,spec.disk,spec.psu,spec.eco.." / "..spec.turbo.." W"}
    for i,entry in parts do
        entry.key.Text=keys[i]
        entry.value.Text=values[i]
    end
    telemetry.Text=string.format(tr("%d °C    •    %d W    •    Фильтр  %d с","%d °C    •    %d W    •    Filter  %d s"),pc.heat,watts,pc.age)
    local gross,cost=Farm.forecast(data)
    local rate=" "..unit..tr("/мин","/min")
    funds.Text=cash.Text.."     /     "..stock.Text
    grossRow.key.Text=tr("Добыча","Mining value")
    grossRow.value.Text=string.format("%.2f",gross)..rate
    costRow.key.Text=tr("Электричество","Power cost")
    costRow.value.Text=string.format("%.2f",cost)..rate
    netRow.key.Text=tr("Прибыль фермы","Net profit")
    netRow.value.Text=string.format("%+.2f",gross-cost)..rate
    netRow.value.TextColor3=if gross<cost then coral else mint
    tariff.Text=string.format(tr("Тариф  %d Рб/кВт·ч   /   смена через %d с","Tariff  %d Rb/kWh   /   changes in %d s"),Farm.tariff(data),Farm.remaining(data))
    sell.Text=string.format(tr("Продать всё   •   %.2f Рб","Sell all   •   %.2f Rb"),data.stock/120*Farm.coin)
    sell.Interactable=data.stock>0
    sell.BackgroundColor3=if sell.Interactable then mint else muted
    if not sell.Interactable then sell.Text=tr("Нет монет для продажи","No coins to sell") end
    explanation.Text=string.format(tr("1 ISK = %d Рб. Деньги поступают при продаже.","1 ISK = %d Rb. Sell coins to receive cash."),Farm.coin)
end
local function navigate(id)
    app=id
    minimized=0
    startOpen=false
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
local function toggleStart()
    startOpen=not startOpen
    startList.CanvasPosition=Vector2.zero
    confirm=false
    update()
end
start.Activated:Connect(toggleStart)
dismissStart.Activated:Connect(toggleStart)
dismiss.Activated:Connect(function()
    selected=screen
    navigate(0)
end)
local function toggleWindow()
    app,minimized=minimized,app
    startOpen=false
    confirm=false
    update()
end
minimize.Activated:Connect(toggleWindow)
taskButton.Activated:Connect(toggleWindow)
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
    launches[i].Activated:Connect(function() navigate(i) end)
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
event.OnClientEvent:Connect(function(snapshot,storage,nextScreen,spawn,room)
    if screen~=nextScreen then
        lastActionTime=-1
        local resuming=screen=="pause" and type(nextScreen)=="number"
        if nextScreen~="pause" and not resuming then
            app,minimized=0,0
            selected=if type(nextScreen)=="number" then nextScreen else 1
            body.CanvasPosition=Vector2.zero
            icons.CanvasPosition=Vector2.zero
        end
        help,confirm,startOpen=false,false,false
        menuList.CanvasPosition=Vector2.zero
    end
    data,status,screen,spawnPosition,roomModel=snapshot,storage,nextScreen,spawn,room
    if snapshot.lang~="" then lang=snapshot.lang end
    update()
end)
update()
while not data do event:FireServer("ready"); task.wait(1) end
