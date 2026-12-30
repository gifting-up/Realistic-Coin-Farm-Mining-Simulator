local player=game:GetService("Players").LocalPlayer
local shared=game:GetService("ReplicatedStorage")
local event=shared:WaitForChild("FarmEvent")
local Farm=require(shared:WaitForChild("Farm"))
local radio=require(shared:WaitForChild("Radio")).new()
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
-- Запоминаем исходные цвета, чтобы при смене темы не создавать интерфейс заново.
local faces,letters={},{}
local lightTheme={[ink]=rgb(237,242,248),[tile]=rgb(212,224,237),[white]=ink,
    [muted]=rgb(67,89,113),[mint]=rgb(0,105,73),[sky]=rgb(12,82,153),[coral]=rgb(165,43,33)}
local function tone(color)
    return if data and data.light then lightTheme[color] or color else color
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
    if color==ink or color==tile then faces[obj]=color end
    obj.Parent=parent
    return obj
end
local function text(parent,x,y,w,h,size,color,bg)
    local label=box(parent,if bg then "TextButton" else "TextLabel",x,y,w,h,bg)
    label.Text=""
    if color~=ink then letters[label]=color end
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
local shopItem,financeTab=1,1
local update,navigate
local menuTab,confirm,resetToken="home",false,nil
local lastActionTime=-1
local colors={coral,mint,sky}
local function solid(parent,x,y,w,h,c)
    local f=box(parent,"Frame",x,y,w,h,nil)
    if c==ink or c==tile then faces[f]=c end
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
    letters[label]=nil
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

-- Настоящая 3D-сцена видна между четырьмя непрозрачными полями.
-- Видеопамять не расходуется на вторую копию мастерской.
local matte=solid(backdrop,0,0,0,0,ink)
matte.Name="ProgramBackdrop"
matte.Size=UDim2.fromScale(1,1)
local mask=box(backdrop,"Frame",0,0,0,0,nil)
mask.Name="PauseBackdrop"
mask.Size=UDim2.fromScale(1,1)
local edges={}
local borders={}
for i=1,4 do
    edges[i]=solid(mask,0,0,0,0,ink)
    borders[i]=solid(backdrop,0,0,0,0,ink)
    borders[i].Name="SafeEdge"..i
    borders[i].ZIndex=3
end
local preview=box(gui,"Frame",0,0,0,0,nil)
preview.Name="WorkshopPreview"
preview.AnchorPoint=Vector2.new(0.5,0.5)
local function frameAround(list,x,y,w,h,W,H)
    local function rect(i,l,t,a,b)
        list[i].Position=UDim2.fromOffset(l,t)
        list[i].Size=UDim2.fromOffset(math.max(0,a),math.max(0,b))
    end
    rect(1,0,0,W,y)
    rect(2,0,y+h,W,H-y-h)
    rect(3,0,y,x,h)
    rect(4,x+w,y,W-x-w,h)
end
local function frameCamera(w,h,cx,cy,width,height)
    local W,H=backdrop.AbsoluteSize.X,backdrop.AbsoluteSize.Y
    local x=gui.AbsolutePosition.X-backdrop.AbsolutePosition.X
    local y=gui.AbsolutePosition.Y-backdrop.AbsolutePosition.Y
    frameAround(borders,x,y,w,h,W,H)
    frameAround(edges,x+cx-width/2,y+cy-height/2,width,height,W,H)
    if not spawnPosition or not mask.Visible or W<=0 or H<=0 or height<=1 then return end
    local camera=workspace.CurrentCamera
    if not camera then return end
    -- Сдвигаем композицию в центр открытой части экрана даже после поворота телефона.
    local lens=math.clamp(0.39*H/height,0.38,1.3)
    local direction=Vector3.new((2*(x+cx)-W)*lens/H,(H-2*(y+cy))*lens/H,-1)
    local angle=CFrame.lookAt(Vector3.zero,direction)
    camera.FieldOfView=math.deg(2*math.atan(lens))
    camera.CFrame=CFrame.lookAt(spawnPosition+Vector3.new(2.4,7.15,-5.7),
        spawnPosition+Vector3.new(-4,4.7,-12.1))*angle:Inverse()
end
local menu=solid(gui,0,0,0,0,ink)
menu.Name="SideMenu"
menu.AnchorPoint=Vector2.new(0,0)
local menuList=scroll(menu,280,300)
local menuScale=Instance.new("UIScale",menuList)
local version=text(menuList,18,3,200,20,11,muted)
version.Text="ALPHA   v0.6"
local wordmark=text(menuList,18,23,244,27,19,white)
wordmark.RichText=true
local subtitle=text(menuList,18,48,244,19,12,muted)
subtitle.Text="M I N I N G   S I M U L A T O R"
local play=text(menuList,18,77,244,44,16,ink,mint)
play.Modal=true
local newGame=text(menuList,18,126,244,44,15,white,tile)
local settings=text(menuList,18,175,244,44,15,white,tile)
local guide=text(menuList,18,224,244,44,15,white,tile)
local description=text(menuList,18,73,244,95,14,white)
local save=text(menuList,18,273,244,22,11,muted)
local function options(parent,x,y,w)
    local list={}
    for i,command in {"theme","lang","hints"} do
        local button=text(parent,x,y+(i-1)*49,w,44,15,white,tile)
        list[command]=button
        button.Activated:Connect(function()
            if not data then return end
            event:FireServer(if command=="lang" then (if lang=="ru" then "en" else "ru") else command)
        end)
    end
    return list
end
local menuOptions=options(menuList,18,77,244)
local confirmReset=text(menuList,18,175,244,44,15,ink,coral)
confirmReset.Name="ConfirmNewGame"
local function renderMenu()
    local main=menuTab=="home"
    local canUse=data~=nil
    wordmark.Text=if data and data.light then '<font color="#ab3835">REALISTIC</font> <font color="#00714f">COIN</font> <font color="#145ba1">FARM</font>'
        else '<font color="#ff8879">REALISTIC</font> <font color="#68f4b7">COIN</font> <font color="#72c8ff">FARM</font>'
    play.Visible=main and canUse
    play.Text=tr("Продолжить","Continue")
    newGame.Visible=main and canUse
    newGame.Text=tr("Новая игра","New game")
    settings.Visible=main and canUse
    settings.Text=tr("Настройки","Settings")
    guide.Text=if main then tr("Как играть","How to play") elseif menuTab=="reset" then tr("Отмена","Cancel") else tr("Назад","Back")
    confirmReset.Visible=menuTab=="reset" and resetToken~=nil
    confirmReset.Modal=true
    confirmReset.Text=tr("Сбросить и начать","Reset and start")
    for _,button in menuOptions do button.Visible=menuTab=="settings" end
    description.Visible=menuTab=="help" or menuTab=="reset"
    description.Text=if menuTab=="reset" then tr("Стереть текущую ферму, покупки и монеты? Останутся один ПК, 40 Рб и твои настройки. Отменить сброс нельзя.",
        "Erase this farm, its purchases and coins? You will start with one PC and 40 Rb. Settings stay. This cannot be undone.")
        else tr("1. Подойди к монитору и открой FarmOS.\n2. В «Управлении» запусти добычу.\n3. Продай ISK в «Финансах».\n4. Купи второй ПК в TechShop.",
        "1. Open FarmOS at the monitor.\n2. Start mining in Controls.\n3. Sell ISK in Finance.\n4. Buy a second PC in TechShop.")
end

local desktop=box(gui,"Frame",0,0,0,0,nil)
desktop.Name="Desktop"
desktop.Size=UDim2.fromScale(1,1)
desktop.Active=true
local icons=scroll(desktop,180,300)
icons.Name="Launcher"
local shortcuts={}
local captions={}
local iconColors={mint,sky,coral,mint,sky,coral,sky,mint}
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
    elseif i==4 then
        mark(10,20,32,22)
        mark(18,10,16,13)
        mark(21,13,10,7,c)
        mark(24,24,4,14,c)
        mark(19,29,14,4,c)
    elseif i==5 then
        for j,y in {14,25,36} do
            mark(10,y,32,3)
            mark(if j==2 then 29 else 16,y-3,6,9)
        end
    elseif i==6 then
        mark(18,13,4,23)
        mark(34,10,4,23)
        mark(18,10,20,6)
        box(icon,"Frame",9,30,13,10,ink)
        box(icon,"Frame",25,27,13,10,ink)
    elseif i==7 then
        box(icon,"Frame",7,8,38,36,ink)
        box(icon,"Frame",11,12,30,28,c)
        mark(24,11,4,31)
        mark(11,24,30,4)
        mark(15,17,22,2)
        mark(15,33,22,2)
    else
        mark(9,12,34,4)
        for j,w in {26,18,31} do mark(9,13+j*7,w,4) end
    end
    shortcuts[i]=button
    captions[i]=centered(text(button,0,40,88,24,12,white))
    outline(captions[i])
end
for i=1,8 do shortcut(i) end

-- Строка заголовка остаётся на экране даже на узком телефоне.
local window=solid(desktop,0,0,0,0,ink)
window.Name="Program"
window.Size=UDim2.new(1,0,1,-46)
window.Active=true
local title=text(window,14,2,172,42,18,white)
local selector=text(window,0,3,135,40,14,sky,tile)
local minimize=text(window,0,2,42,42,19,white,tile)
minimize.Text="—"
local dismiss=text(window,0,2,44,42,22,white,tile)
dismiss.Text="×"
solid(window,0,47,0,1,tile).Size=UDim2.new(1,0,0,1)
local body=scroll(window,0,0)
body.Position=UDim2.fromOffset(0,48)
body.Size=UDim2.new(1,0,1,-48)
local content=box(body,"Frame",0,0,404,438,nil)
local contentScale=Instance.new("UIScale",content)
local pages,panes={},{}
for i=1,8 do
    local page=box(content,"Frame",0,0,0,0,nil)
    page.Size=UDim2.fromScale(1,1)
    pages[i]=page
    panes[i]={box(page,"Frame",0,0,404,210,nil),box(page,"Frame",0,0,404,210,nil)}
end
local function row(parent,y)
    local key=text(parent,10,y,158,27,14,muted)
    local value=text(parent,170,y,224,27,15,white)
    value.TextXAlignment=Enum.TextXAlignment.Right
    return {key=key,value=value}
end
local function section(parent)
    local label=text(parent,10,0,384,32,19,sky)
    solid(parent,10,35,384,1,tile)
    return label
end
local function rows(parent,n)
    local list={}
    for i=1,n do list[i]=row(parent,41+27*(i-1)) end
    return list
end
local control,actions=table.unpack(panes[1])
local state=section(control)
local track=box(control,"Frame",10,59,384,8,tile)
local heat=box(track,"Frame",0,0,1,8,mint)
local diagnostics=text(control,10,77,384,37,16,sky)
local tip=text(control,10,126,384,58,15,muted)
local controlTitle=section(actions)
local power=text(actions,10,49,384,46,16,ink,mint)
local mode=text(actions,10,103,384,46,16,white,tile)
local clean=text(actions,10,157,384,46,15,white,tile)
local model=section(panes[2][1])
local parts=rows(panes[2][1],6)
local workTitle=section(panes[2][2])
local telemetry=rows(panes[2][2],4)
local forecast,billing=table.unpack(panes[3])
local funds=section(forecast)
local ledger=rows(forecast,6)
local forecastTitle=section(billing)
local rates=rows(billing,3)
local tariff=text(billing,10,125,384,30,14,sky)
local sell=text(billing,10,157,384,46,16,ink,mint)
local shopTitle=section(panes[4][1])
local specs=rows(panes[4][1],6)
local shopInfo=section(panes[4][2])
local shopSpeed=row(panes[4][2],42)
local details=text(panes[4][2],10,69,384,30,14,white)
local offer=text(panes[4][2],10,103,384,47,15,muted)
local buy=text(panes[4][2],10,157,384,46,16,ink,mint)
local emptyShop=box(pages[4],"Frame",0,0,404,210,nil)
emptyShop.Name="NoOffers"
local emptyTitle=section(emptyShop)
local emptyNote=text(emptyShop,10,47,384,64,16,muted)
local manage=text(emptyShop,10,130,384,48,16,ink,mint)
local settingTitle=section(panes[5][1])
local appOptions=options(panes[5][1],10,49,384)
local aboutTitle=section(panes[5][2])
local about=text(panes[5][2],10,45,384,100,15,muted)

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
for i=1,8 do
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
local osPause=text(bar,0,2,69,42,13,white,tile)
osPause.Position=UDim2.new(1,-149,0,2)
local close=text(bar,0,2,72,42,13,white,tile)
close.Position=UDim2.new(1,-76,0,2)

local function fitOverlay()
    local onDesktop=type(screen)=="number" and app==0
    icons.Visible=onDesktop
    hud.Visible=screen=="walk" or onDesktop
    wall.Visible=onDesktop
    matte.Visible=type(screen)=="number" and app~=0
    mask.Visible=screen=="menu" or screen=="pause"
    preview.Visible=mask.Visible
    for _,edge in borders do edge.Visible=type(screen)=="number" end
end
local function resize()
    fitOverlay()
    local size=gui.AbsoluteSize
    local w,h=math.max(size.X,240),math.max(size.Y,170)
    local stacked=w<480 and h>=420
    local mw=if stacked then w else math.min(324,math.max(210,w*0.46),w)
    local mh=if stacked then math.min(345,h*0.66) else h
    local f=math.min(mw/280,math.clamp(mh/300,0.84,1.1))
    menu.Size=UDim2.fromOffset(mw,mh)
    menu.Position=UDim2.fromOffset(0,if stacked then h-mh else 0)
    menuScale.Scale=f
    menuList.Size=UDim2.fromOffset(280,math.min(300,mh/f))
    menuList.Position=UDim2.fromOffset((mw-280*f)/2,math.max(0,(mh-300*f)/2))
    local pw,ph=if stacked then w else w-mw,if stacked then h-mh else h
    local width=math.floor(math.min(pw*0.955,ph*1.65))
    preview.Size=UDim2.fromOffset(width,width/1.76)
    preview.Position=UDim2.fromOffset(w-pw/2,ph/2)
    frameCamera(w,h,w-pw/2,ph/2,width,width/1.76)
    local count=if screen==2 then 3 else 8
    -- На коротком экране оставляем место справа под баланс и прокручиваем ярлыки.
    local columns=math.min(math.ceil(count/math.max(1,math.floor((h-52)/72))),math.max(1,math.floor((w-173)/88)))
    icons.Position=UDim2.fromOffset(6,4)
    icons.Size=UDim2.fromOffset(88*columns+4,h-52)
    icons.CanvasSize=UDim2.fromOffset(0,math.ceil(count/columns)*72)
    for i,button in shortcuts do
        local n=if screen==2 and i==5 then 2 else i-1
        button.Position=UDim2.fromOffset(n%columns*88,math.floor(n/columns)*72)
        launches[i].Position=UDim2.fromOffset(8,42+44*n)
    end
    -- У приложений общий полноэкранный фон. Столбцы перестраиваются на телефоне.
    local wide=w>=680 or (h<415 and w>=612)
    local onePane=app==4 and data and ((shopItem==1 and #data.pcs==2) or (shopItem==2 and data.speaker))
    local span=if wide and not onePane then 830 else 404
    local tall=if wide or onePane then 210 else 436
    local z=math.min((w-18)/span,math.clamp((h-106)/tall,0.85,1.34))
    contentScale.Scale=z
    content.Size=UDim2.fromOffset(span,tall)
    content.Position=UDim2.fromOffset((w-span*z)/2,math.max(6,(h-94-tall*z)/2))
    for _,pair in panes do
        pair[2].Position=if wide then UDim2.fromOffset(426,0) else UDim2.fromOffset(0,226)
    end
    body.CanvasSize=UDim2.fromOffset(0,tall*z+12)
    dismiss.Position=UDim2.fromOffset(w-49,2)
    minimize.Position=UDim2.fromOffset(w-95,2)
    local switchWidth=if w<390 then 82 else 128
    selector.Size=UDim2.fromOffset(switchWidth,40)
    selector.Position=UDim2.fromOffset(w-102-switchWidth,3)
    title.Size=UDim2.fromOffset(math.max(40,w-122-(if selector.Visible then switchWidth else 0)),42)
    startLabel.Visible=w>=345
    local startWidth=if startLabel.Visible then 87 else 44
    start.Size=UDim2.fromOffset(startWidth,42)
    taskButton.Position=UDim2.fromOffset(startWidth+9,2)
    taskButton.Size=UDim2.fromOffset(math.min(115,w-startWidth-162),42)
    local listHeight=math.min(h-58,44+44*count)
    startMenu.Size=UDim2.fromOffset(202,listHeight)
    startList.Size=UDim2.fromScale(1,1)
    startList.CanvasSize=UDim2.fromOffset(0,44+44*count)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(resize)
backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
local priorView,priorFov
local function pauseCamera(paused)
    local current=workspace.CurrentCamera
    if not current then return end
    if paused then
        if not priorView then priorView,priorFov=current.CFrame,current.FieldOfView end
        current.CameraType=Enum.CameraType.Scriptable
    elseif priorView then
        current.CFrame=priorView
        current.FieldOfView=priorFov
        priorView=nil
        current.CameraType=Enum.CameraType.Custom
    end
end

-- Последняя проверка после штатного модуля камеры. Ограничиваем луч от персонажа,
-- чтобы при вращении не заглядывать через пол, стены или потолок.
player.CameraMaxZoomDistance=10.5
game:GetService("RunService"):BindToRenderStep("WorkshopBounds",Enum.RenderPriority.Camera.Value+1,function()
    if screen~="walk" or not spawnPosition then return end
    local current=workspace.CurrentCamera
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root or not current then return end
    local pos=current.CFrame.Position-spawnPosition
    if math.abs(pos.X)<=15.06 and pos.Y>=0.58 and pos.Y<=12.95 and pos.Z>=-14.54 and pos.Z<=9.02 then return end
    local focus=root.Position-spawnPosition
    local origin=Vector3.new(math.clamp(focus.X,-14.9,14.9),math.clamp(focus.Y+1.4,1,12.7),math.clamp(focus.Z,-14.4,8.9))
    local delta=pos-origin
    local t=1
    local function limit(start,d,low,high)
        if d>0 then t=math.min(t,(high-start)/d)
        elseif d<0 then t=math.min(t,(low-start)/d) end
    end
    limit(origin.X,delta.X,-15.06,15.06)
    limit(origin.Y,delta.Y,0.58,12.95)
    limit(origin.Z,delta.Z,-14.54,9.02)
    local newPosition=spawnPosition+origin+delta*t
    current.CFrame=current.CFrame+(newPosition-current.CFrame.Position)
end)

local activeTheme
local function applyTheme()
    if activeTheme==data.light then return end
    activeTheme=data.light
    for obj,original in faces do obj.BackgroundColor3=tone(original) end
    for obj,original in letters do obj.TextColor3=tone(original) end
    save.TextColor3=tone(muted)
end
local function fill(list,keys,values)
    for i,entry in list do
        entry.key.Text=keys[i]
        entry.value.Text=values[i]
    end
end
local function equipment(list,spec)
    fill(list,{tr("Процессор","CPU"),tr("Видеокарта","GPU"),tr("Память","Memory"),tr("Накопитель","Storage"),tr("Блок питания","PSU"),tr("Эко / Турбо","Eco / Turbo")},
        {spec.cpu,spec.gpu,spec.ram,spec.disk,spec.psu,spec.eco.." / "..spec.turbo.." W"})
end
local function formatMoney(amt)
    return string.format("%.2f %s",amt/600,tr("Рб","Rb"))
end
local function renderShop()
    local audio=shopItem==2
    local owned=if audio then data.speaker else #data.pcs==2
    local reserved=not audio and data.reserve~=nil
    selector.Text=if audio then tr("Компьютер","Computer") else tr("Колонка","Speaker")
    for _,pane in panes[4] do pane.Visible=not owned end
    emptyShop.Visible=owned
    if owned then
        confirm=false
        emptyTitle.Text=if audio then tr("Колонка установлена","Speaker installed") else tr("Оба места заняты","Both stations installed")
        emptyNote.Text=if data.held>0 then tr("В резерве до продажи ISK   •   ","Reserved until next sale   •   ")..formatMoney(data.held)
            elseif audio then tr("Управляй звуком в «Музыке».","Open Music to control playback.") else tr("Второй компьютер готов к работе.","Your second PC is ready.")
        manage.Text=if audio then tr("Открыть музыку","Open Music") else tr("Управлять ПК 02","Manage PC 02")
        return
    end
    local available=Farm.available(data)
    local price=(if audio then Farm.speakerPrice else Farm.price)*600
    local affordable=available>=price
    if not affordable then confirm=false end
    local spec=Farm.specs[2]
    shopTitle.Text=spec.model
    equipment(specs,spec)
    shopInfo.Text=if reserved then tr("Оплачено","Paid") else tr("Комплект   •   ","Bundle   •   ")..formatMoney(price)
    shopSpeed.key.Text=tr("Добыча","Output")
    shopSpeed.value.Text=string.format(tr("%g – %g ISK/мин","%g – %g ISK/min"),spec.ecoRate,spec.turboRate)
    details.Text=tr("Стол, кресло, монитор, клавиатура и мышь","Desk, chair, monitor, keyboard and mouse")
    if audio then
        shopTitle.Text="Pulse S1"
        fill(specs,{tr("Тип","Type"),tr("Динамики","Drivers"),tr("Подключение","Connection"),tr("Управление","Controls"),tr("Размещение","Placement"),tr("Питание","Power")},
            {tr("Активная","Powered"),"2", "USB",tr("Основной ПК","Main PC"),tr("На столе","Desktop"),"5 V"})
        shopInfo.Text=tr("Колонка   •   ","Speaker   •   ")..formatMoney(price)
        shopSpeed.key.Text=tr("Программа","Player")
        shopSpeed.value.Text=tr("Музыка","Music")
        details.Text="Riverlight   /   Lo-fi"
    end
    offer.Text=if reserved then tr("Установка без повторной оплаты.","No extra charge to install.")
        elseif confirm then tr("Сумма уйдёт в резерв. Списание при следующей продаже ISK.","Funds will be reserved now and deducted when you next sell ISK.")
        elseif affordable then tr("После резерва доступно ","After reservation  ")..formatMoney(available-price)
        else tr("Для покупки не хватает ","Still needed  ")..formatMoney(math.ceil((price-available)/6)*6)
    buy.Text=if reserved then tr("Установить ПК 02 бесплатно","Install PC 02 for free")
        elseif confirm then tr("Подтвердить резерв ","Confirm reservation  ")..formatMoney(price)
        elseif affordable and audio then tr("Купить колонку","Buy speaker")
        elseif affordable then tr("Купить ПК 02","Buy PC 02")
        else tr("Открыть финансы","Open Finance")
end
local function renderFinance()
    local gross,cost,rent=Farm.forecast(data)
    local rate=tr(" Рб/мин"," Rb/min")
    selector.Text=({tr("Счета  ›","Bills  ›"),tr("История  ›","History  ›"),tr("Сводка  ›","Overview  ›")})[financeTab]
    local net=Farm.settlement(data)
    local sales=data.stock*Farm.coin*5
    local function money(x) return formatMoney(x) end
    funds.Text=tr("Баланс   •   ","Balance   •   ")..money(data.cash)
    fill(ledger,{tr("Накоплено","Mined"),tr("Продажа","Coin value"),tr("Счета","Bills"),tr("Покупки","Orders"),tr("Доступно","Available"),tr("После продажи","After sale")},
        {stock.Text,money(sales),money(data.due+data.rent),money(data.held),money(Farm.available(data)),money(data.cash+net)})
    ledger[6].value.TextColor3=tone(if net<0 then coral else mint)
    forecastTitle.Text=tr("Прогноз фермы","Farm forecast")
    fill(rates,{tr("Добыча","Mining value"),tr("Электричество","Power cost"),tr("Прибыль","Net profit")},
        {string.format("%.2f",gross)..rate,string.format("%.2f",cost)..rate,string.format("%+.2f",gross-cost-rent)..rate})
    rates[3].value.TextColor3=tone(if gross<cost+rent then coral else mint)
    tariff.Text=string.format(tr("Аренда %.2f Рб/мин   •   тариф %d   •   %d с","Rent %.2f Rb/min   •   tariff %d   •   %d s"),rent,Farm.tariff(data),Farm.remaining(data))
    if financeTab==2 then
        funds.Text=tr("Счета гаража","Garage bills")
        fill(ledger,{tr("Электричество","Power"),tr("Аренда гаража","Garage rent"),tr("Расходы фермы","Operating costs"),tr("Покупки","Orders"),tr("Всего к оплате","Amount due"),tr("После продажи","After sale")},
            {money(data.due),money(data.rent),money(data.due+data.rent),money(data.held),money(data.due+data.rent+data.held),money(data.cash+net)})
        forecastTitle.Text=tr("Условия","Terms")
        fill(rates,{tr("Минута аренды","Rent per minute"),tr("Энергия","Power"),"1 ISK"},
            {money(Farm.rentPerMinute*600),Farm.tariff(data)..tr(" Рб/кВт·ч"," Rb/kWh"),money(Farm.coin*600)})
        tariff.Text=tr("Аренда общая, пока идёт добыча.","One garage fee while mining.")
    elseif financeTab==3 then
        funds.Text=tr("Последние продажи","Recent sales")
        local total,keys,values=0,{},{}
        for i=1,5 do
            local sale=data.history[i]
            keys[i]=if sale then string.format("%02d:%02d",math.floor(sale.time/60),sale.time%60) else "—"
            values[i]=if sale then money(sale.net) else ""
            if sale then total+=sale.net end
        end
        keys[6],values[6]=tr("Итого","Net change"),money(total)
        fill(ledger,keys,values)
        ledger[6].value.TextColor3=tone(if total<0 then coral else mint)
        local last=data.history[1]
        forecastTitle.Text=if not last then tr("История пуста","No sales yet") else tr("Последний расчёт","Latest sale")
        fill(rates,{tr("Выручка","Proceeds"),tr("Счета и покупки","Bills and orders"),tr("Остаток","Balance")},
            {if last then money(last.gross) else "—",if last then money(last.power+last.rent+last.orders) else "—",if last then money(last.balance) else "—"})
        tariff.Text=tr("Время указано с начала игры.","Time since starting the game.")
    end
    sell.Interactable=data.stock>0
    sell.BackgroundColor3=if sell.Interactable then mint else muted
    sell.Text=if sell.Interactable then tr("Продать все ISK","Sell all ISK") else tr("Нет монет для продажи","No coins to sell")
end

local lastScreen=nil
-- Программы основного компьютера. Плеер остаётся активным при выходе на рабочий стол.
local function createPlayer()
    local left,right=table.unpack(panes[6])
    local trackTitle=section(left)
    local artist=text(left,10,47,384,32,15,muted)
    local timeline=box(left,"Frame",10,95,384,6,tile)
    local progress=box(timeline,"Frame",0,0,1,6,mint)
    local clockLabel=text(left,10,111,384,28,14,muted)
    local toggle=text(left,10,157,384,46,16,ink,mint)
    local speaker=section(right)
    local decrease=text(right,10,49,53,44,21,white,tile)
    local level=centered(text(right,70,49,264,44,16,white))
    local increase=text(right,341,49,53,44,21,white,tile)
    local restart=text(right,10,102,384,44,15,white,tile)
    local repeatTrack=text(right,10,155,384,44,15,white,tile)
    decrease.Text="−"
    increase.Text="+"
    local function drawTime()
        progress.Size=UDim2.fromScale(radio.position/radio.duration,1)
        clockLabel.Text=string.format("0:%02d    /    0:%02d",math.floor(radio.position),radio.duration)
    end
    local function render()
        trackTitle.Text="Riverlight"
        artist.Text=if radio.failed then tr("Звук не загрузился. Повтори запуск.","Audio unavailable. Try playing again.") else "LO-FI    /    80 BPM"
        speaker.Text="Pulse S1"
        toggle.Text=if not data.speaker then tr("Купить колонку","Buy speaker")
            elseif not radio.source then tr("Подключение…","Connecting…")
            elseif radio.playing then tr("Приостановить","Pause music") else tr("Воспроизвести","Play")
        toggle.Interactable=not data.speaker or radio.source~=nil
        level.Text=if data.speaker then tr("Громкость   ","Volume   ")..data.volume.."%" else tr("Колонка не куплена","Speaker not installed")
        restart.Text=tr("С начала","Restart")
        repeatTrack.Text=if radio.loop then tr("Повтор   •   Вкл.","Loop   •   On") else tr("Повтор   •   Выкл.","Loop   •   Off")
        for _,button in {increase,decrease,repeatTrack,restart} do
            button.Interactable=data.speaker
            button.TextColor3=tone(if data.speaker then white else muted)
        end
        decrease.Interactable=data.speaker and data.volume>0
        increase.Interactable=data.speaker and data.volume<100
        drawTime()
    end
    toggle.Activated:Connect(function()
        if not data.speaker then navigate(4,2); return end
        if radio.playing then radio:stop() else radio:play() end
        render()
    end)
    decrease.Activated:Connect(function() event:FireServer("volume",-10) end)
    increase.Activated:Connect(function() event:FireServer("volume",10) end)
    restart.Activated:Connect(function() radio:rewind(); radio:play(); render() end)
    repeatTrack.Activated:Connect(function() radio.loop=not radio.loop; render() end)
    game:GetService("RunService").Heartbeat:Connect(function(dt)
        if not radio.playing or radio.paused then return end
        radio:advance(dt)
        if app==6 then
            if radio.playing then drawTime() else render() end
        end
    end)
    return render
end

-- Локальная сеть города. Текст поиска не покидает устройство.
local function createBrowser()
    local left,right=table.unpack(panes[7])
    local address=box(left,"TextBox",10,0,282,42,tile)
    address.Name="Address"
    address.ClearTextOnFocus=true
    address.Text=""
    address.TextSize=15
    address.Font=Enum.Font.GothamBold
    address.TextTruncate=Enum.TextTruncate.AtEnd
    letters[address]=white
    local go=text(left,300,0,94,42,14,ink,mint)
    local back=text(left,10,51,58,42,18,white,tile)
    local home=text(left,74,51,256,42,14,white,tile)
    local nextPage=text(left,336,51,58,42,18,white,tile)
    back.Text="‹"
    nextPage.Text="›"
    local links={}
    for i=1,4 do
        links[i]=text(left,10+(i-1)%2*195,102+math.floor((i-1)/2)*51,189,43,14,white,tile)
    end
    local heading=section(right)
    local article=text(right,10,42,384,105,16,white)
    local open=text(right,10,156,384,45,15,ink,mint)
    local history={0}
    local pos=1
    local routes={"power","market","radio","service"}
    local function render()
        go.Text=tr("Найти","Search")
        home.Text=tr("Цюриз   /   Главная","Tsyuriz   /   Home")
        address.PlaceholderText=tr("Поиск по Цюризу","Search Tsyuriz")
        address.PlaceholderColor3=tone(muted)
        back.Interactable=pos>1
        nextPage.Interactable=pos<#history
        back.TextColor3=tone(if back.Interactable then white else muted)
        nextPage.TextColor3=tone(if nextPage.Interactable then white else muted)
        local labels={tr("Энергия","Power"),"TechShop",tr("Радио","Radio"),tr("Сервис","Service")}
        for i,b in links do b.Text=labels[i] end
        local id=history[pos]
        local titles={[0]=tr("Сеть Цюриза","Tsyuriz network"),tr("Энергосеть","City grid"),"TechShop","Riverlight FM",tr("Сервисный центр","Service center")}
        heading.Text=titles[id] or tr("Страница не найдена","Page not found")
        open.Visible=id>0
        if id==1 then
            article.Text=string.format(tr("Сейчас %d Рб/кВт·ч. До смены тарифа %d с. При высоком тарифе выгоднее Эко.","Now %d Rb/kWh. Rate changes in %d s. Eco performs better at peak rates."),Farm.tariff(data),Farm.remaining(data))
            open.Text=tr("Открыть финансы","Open Finance")
        elseif id==2 then
            article.Text=string.format(tr("Компьютер Vektor Core — %d Рб. Колонка Pulse S1 — %d Рб. Установка в гараже включена.","Vektor Core PC — %d Rb. Pulse S1 speaker — %d Rb. Includes installation."),Farm.price,Farm.speakerPrice)
            open.Text=tr("Перейти в TechShop","Visit TechShop")
        elseif id==3 then
            article.Text=tr("В эфире Riverlight. Для прослушивания нужна колонка Pulse S1.","Now playing Riverlight. Listen with a Pulse S1 speaker.")
            open.Text=tr("Открыть музыку","Open Music")
        elseif id==4 then
            article.Text=tr("При 80 °C скорость падает вдвое. Выключи питание, очисти фильтр и проверь температуру.","At 80 °C output drops by half. Turn off power, clean the filter and check temperature.")
            open.Text=tr("Открыть диспетчер","Task Manager")
        elseif id==0 then
            article.Text=tr("Городские страницы, тарифы, техника и помощь. Выбери раздел или введи его название.","City pages, rates, equipment and help. Choose a section or search by name.")
        else
            article.Text=tr("Здесь доступны только страницы города. Попробуй «Энергия» или «Сервис».","Only city pages are available. Try Power or Service.")
        end
    end
    local function change(n)
        pos=n
        address.Text=routes[history[pos]] or ""
        render()
    end
    local function visit(id)
        while #history>pos do table.remove(history) end
        table.insert(history,id)
        if #history>16 then table.remove(history,1) end
        change(#history)
    end
    local function search()
        local chars={}
        for offset,code in utf8.codes(address.Text) do
            if offset>96 then break end
            if code>=0x410 and code<=0x42F then code+=32 end
            table.insert(chars,utf8.char(code))
        end
        local q=string.lower(table.concat(chars)):gsub("%s+","")
        if q=="" then visit(0); return end
        for i,words in {"энергия энергосеть тариф свет power grid energy","магазин товар колонка компьютер techshop market pulse speaker vektor","музыка радио music radio riverlight","помощь сервис ремонт service help"} do
            if string.find(words,q,1,true) then visit(i); return end
        end
        visit(-1)
    end
    address.FocusLost:Connect(function(enter) if enter then search() end end)
    go.Activated:Connect(search)
    back.Activated:Connect(function() if pos>1 then change(pos-1) end end)
    nextPage.Activated:Connect(function() if pos<#history then change(pos+1) end end)
    home.Activated:Connect(function() visit(0) end)
    for i,b in links do b.Activated:Connect(function() visit(i) end) end
    open.Activated:Connect(function()
        local id=({3,4,6,8})[history[pos]]
        if id then navigate(id) end
    end)
    return render
end

local function createManager()
    local panels={}
    for i,pane in panes[8] do
        local machine={title=section(pane),state=rows(pane,4),
            inspect=text(pane,10,158,188,45,15,white,tile),stop=text(pane,206,158,188,45,15,ink,coral)}
        machine.inspect.Activated:Connect(function()
            if not data.pcs[i] then navigate(4,1); return end
            selected=i
            navigate(1)
        end)
        machine.stop.Activated:Connect(function() event:FireServer("stop",i) end)
        panels[i]=machine
    end
    return function()
        for i,m in panels do
            local pc=data.pcs[i]
            m.title.Text=Farm.specs[i].model
            m.inspect.Text=if pc then tr("Управление","Controls") else "TechShop"
            m.stop.Interactable=pc~=nil and pc.on
            m.stop.BackgroundColor3=if m.stop.Interactable then coral else muted
            m.stop.Text=tr("Остановить","Stop")
            local keys={tr("Процесс","Process"),tr("Добыча","Output"),tr("Питание","Power"),tr("Температура","Temperature")}
            if pc then
                local label=if pc.trip then tr("Перегрев","Overheated") elseif pc.on then tr("Добыча ISK","Mining ISK") else tr("Остановлен","Stopped")
                fill(m.state,keys,{label,string.format("%g ISK/%s",Farm.output(pc,i),tr("мин","min")),Farm.watts(pc,i).." W",pc.heat.." °C"})
                m.state[1].value.TextColor3=tone(if pc.dirty or pc.trip then coral elseif pc.on then mint else muted)
            else
                fill(m.state,keys,{tr("Не установлен","Not installed"),"—","—","—"})
            end
        end
    end
end
local extras={[6]=createPlayer(),[7]=createBrowser(),[8]=createManager()}
local function renderExtras() extras[app]() end

update=function()
    local paused=screen=="pause"
    local walking=screen=="walk"
    local onPC=type(screen)=="number"
    local atMenu=paused or screen=="menu"
    pauseCamera(not walking and data~=nil)
    if lastScreen~=screen then
        prompts.Enabled=walking
        guiService.TouchControlsEnabled=walking
        backdrop.Enabled=not walking
        desktop.Visible=onPC
        pause.Visible=walking
        hint.Visible=walking
        menu.Visible=atMenu
        lastScreen=screen
        resize()
    end
    renderMenu()
    if not data then save.Text=tr("Загрузка…","Loading…"); return end
    applyTheme()
    for _,opts in {menuOptions,appOptions} do
        opts.theme.Text=if data.light then tr("Тема   •   Светлая","Theme   •   Light") else tr("Тема   •   Тёмная","Theme   •   Dark")
        opts.lang.Text=tr("Язык   •   Русский","Language   •   English")
        opts.hints.Text=if data.hints then tr("Подсказки   •   Вкл.","Hints   •   On") else tr("Подсказки   •   Выкл.","Hints   •   Off")
    end
    save.Text=if status=="demo" then tr("Без сохранения","Practice • no saving") elseif status=="warning" then tr("Ошибка записи","Save failed") else tr("Автосохранение включено","Autosave enabled")
    save.TextColor3=tone(if status=="saved" then muted else coral)
    cash.Text=formatMoney(data.cash)
    cash.TextColor3=if data.cash<0 then coral else mint
    stock.Text=string.format("%.2f ISK",data.stock/120)
    pause.Text=tr("Ⅱ  Пауза","Ⅱ  Pause")
    local alert=nil
    for i,pc in data.pcs do
        if pc.dirty or pc.trip then alert=i; break end
    end
    hint.TextColor3=if alert or status=="warning" then coral else white
    hint.Text=if status=="warning" then save.Text
        elseif alert then tr("Проверь охлаждение ПК 0","Check cooling on PC 0")..alert
        elseif not data.hints then ""
        elseif data.reserve then tr("ПК 01 → TechShop → Установить","PC 01 → TechShop → Install")
        elseif not data.sold and not data.pcs[1].on then tr("Подойди к монитору","Go to the monitor")
        else ""
    if not onPC then return end
    local main=screen==1
    local pc=data.pcs[selected]
    startLabel.Text=tr("Пуск","Start")
    startMenu.Visible=startOpen
    dismissStart.Visible=startOpen
    header.Text="FarmOS"
    osPause.Text=tr("Пауза","Pause")
    close.Text=tr("Выйти","Exit")
    local names={tr("Управление","Controls"),tr("Параметры","Specs"),tr("Финансы","Finance"),"TechShop",tr("Настройки","Settings"),tr("Музыка","Music"),tr("Браузер","Browser"),tr("Диспетчер","Task Manager")}
    for i,button in shortcuts do
        button.Visible=main or i<=2 or i==5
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
    title.TextColor3=tone(iconColors[app])
    selector.Visible=app==3 or app==4 or (app<=2 and main and #data.pcs==2)
    selector.Text=if selected==1 then tr("ПК 01 → ПК 02","PC 01 → PC 02") else tr("ПК 02 → ПК 01","PC 02 → PC 01")
    if app>=6 then renderExtras(); return end
    if app==4 then renderShop(); return end
    if app==3 then renderFinance(); return end
    if app==5 then
        settingTitle.Text=tr("Интерфейс","Interface")
        aboutTitle.Text="FarmOS"
        about.Text=tr("Настройки общие для всех твоих ПК и сохраняются после выхода.","Your settings apply to all your computers and persist between sessions.")
        return
    end
    local spec=Farm.specs[selected]
    local watts=Farm.watts(pc,selected)
    local cooling=pc.trip and pc.heat>=70
    local label=if pc.on then tr("Работает","Running") elseif pc.trip then tr("Перегрев","Overheated") else tr("Выключен","Offline")
    controlTitle.Text=tr("Питание и уход","Power and maintenance")
    state.Text=string.format("%s    /    %d °C    /    %d W",label,pc.heat,watts)
    heat.Size=UDim2.fromScale(pc.heat/100,1)
    heat.BackgroundColor3=if pc.heat>=80 then coral else mint
    diagnostics.TextColor3=tone(if pc.dirty then coral else sky)
    diagnostics.Text=string.format("%g ISK/%s   •   ",Farm.output(pc,selected),tr("мин","min"))..
        (if pc.dirty then tr("Фильтр забит","Clogged filter") else tr("Охлаждение в норме","Cooling normal"))
    power.Text=if pc.on then tr("Выключить","Shut down") elseif cooling then tr("Охлаждение…","Cooling…") else tr("Запустить","Start")
    power.BackgroundColor3=if cooling then muted elseif pc.on then coral else mint
    power.Interactable=not cooling
    mode.Text=if pc.turbo then tr("Турбо → Эко","Turbo → Eco") else tr("Эко → Турбо","Eco → Turbo")
    clean.Text=if pc.dirty then tr("Очистить фильтр","Clean filter") else tr("Фильтр чист","Filter clean")
    clean.Interactable=pc.dirty and not pc.on
    clean.TextColor3=tone(if clean.Interactable then mint else muted)
    tip.Text=if pc.dirty and pc.on then tr("Перед чисткой выключи питание.","Shut down before cleaning.")
        elseif pc.dirty then tr("Теперь очисти фильтр.","Clean the filter now.")
        elseif cooling then tr("Дождись температуры ниже 70 °C.","Wait until below 70 °C.")
        elseif not pc.on then tr("Запусти добычу ISK.","Start mining ISK.")
        elseif Farm.tariff(data)==Farm.peakTariff then tr("Высокий тариф. Эко выгоднее.","Peak tariff. Eco is more profitable.")
        elseif data.hints then tr("Продажа ISK  •  Финансы","Sell ISK  •  Finance") else ""
    model.Text=spec.model
    equipment(parts,spec)
    workTitle.Text=tr("Состояние","Live readings")
    fill(telemetry,{tr("Температура","Temperature"),tr("Потребление","Power draw"),tr("Добыча","Output"),tr("Работа фильтра","Filter runtime")},
        {pc.heat.." °C",watts.." W",string.format("%g ISK/%s",Farm.output(pc,selected),tr("мин","min")),pc.age..tr(" с"," s")})
end
navigate=function(id,tab)
    if screen==2 and id>2 and id~=5 then return end
    if id==4 then shopItem=tab or (if #data.pcs==2 and not data.speaker then 2 else 1) end
    if id==3 then financeTab=1 end
    app=id
    minimized=0
    startOpen=false
    confirm=false
    lastActionTime=-1
    body.CanvasPosition=Vector2.zero
    update()
    resize()
end
guide.Activated:Connect(function()
    if menuTab=="reset" then
        resetToken=nil
        event:FireServer("cancel")
    end
    menuTab=if menuTab=="home" then "help" else "home"
    update()
end)
settings.Activated:Connect(function() menuTab="settings"; update() end)
newGame.Activated:Connect(function()
    if data and menuTab=="home" then event:FireServer("askReset") end
end)
confirmReset.Activated:Connect(function()
    if menuTab~="reset" or not resetToken then return end
    local token=resetToken
    resetToken=nil
    confirmReset.Visible=false
    event:FireServer("newGame",token)
end)
manage.Activated:Connect(function()
    if shopItem==2 then navigate(6) elseif screen==1 and data.pcs[2] then selected=2; navigate(1) end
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
    if not data or screen=="menu" or menuTab~="home" or guiService.MenuIsOpen then return end
    event:FireServer(if screen=="pause" then "resume" else "pause")
end
guiService.MenuOpened:Connect(function()
    if screen=="walk" or type(screen)=="number" then event:FireServer("pause") end
end)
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
    if app==4 then
        navigate(4,3-shopItem)
    elseif app==3 then
        financeTab=financeTab%3+1
        body.CanvasPosition=Vector2.zero
        update()
    elseif screen==1 and #data.pcs==2 then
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
    local audio=shopItem==2
    if (audio and data.speaker) or (not audio and data.pcs[2]) then return end
    if not audio and data.reserve then
        event:FireServer("install")
    elseif Farm.available(data)<(if audio then Farm.speakerPrice else Farm.price)*600 then
        navigate(3)
    elseif confirm then
        confirm=false
        event:FireServer(if audio then "speaker" else "buy")
    else
        confirm=true
    end
    update()
end)
event.OnClientEvent:Connect(function(snapshot,storage,nextScreen,spawn,token,emitter)
    if screen~=nextScreen then
        lastActionTime=-1
        local resuming=screen=="pause" and type(nextScreen)=="number"
        if nextScreen~="pause" and not resuming then
            app,minimized=0,0
            selected=if type(nextScreen)=="number" then nextScreen else 1
            body.CanvasPosition=Vector2.zero
            icons.CanvasPosition=Vector2.zero
        end
        menuTab,confirm,startOpen="home",false,false
        menuList.CanvasPosition=Vector2.zero
    end
    local changed=not data or (#data.pcs~=#snapshot.pcs or data.speaker~=snapshot.speaker)
    data,status,screen,spawnPosition=snapshot,storage,nextScreen,spawn
    radio:sync(if data.speaker then emitter else nil,data.volume,screen=="pause" or screen=="menu")
    resetToken=token
    if token then menuTab="reset" elseif menuTab=="reset" then menuTab="home" end
    if changed then body.CanvasPosition=Vector2.zero end
    if snapshot.lang~="" then lang=snapshot.lang end
    update()
    if changed then resize() end
end)
update()
while not data do event:FireServer("ready"); task.wait(1) end
