local player=game:GetService("Players").LocalPlayer
local shared=game:GetService("ReplicatedStorage")
local event=shared:WaitForChild("FarmEvent")
local Farm=require(shared:WaitForChild("Farm"))
local TechShop=require(shared:WaitForChild("TechShop"))
local radio=require(shared:WaitForChild("Radio")).new()
local input=game:GetService("UserInputService")
-- При отдалении камеры громкость должна следовать за аватаром владельца.
local ear
local function listener(character)
    local root=character:FindFirstChild("HumanoidRootPart")
    if root and root~=ear then
        ear=root
        pcall(function() game:GetService("SoundService"):SetListener(Enum.ListenerType.ObjectPosition,root) end)
    end
end
player.CharacterAdded:Connect(listener)
if player.Character then listener(player.Character) end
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
local financeTab=1
local update,navigate
local menuTab,resetToken="home",nil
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

-- Для обоев не нужны внешние изображения и доступ к каталогу ассетов.
local function backgrounds()
    local layers={}
    for i=2,4 do
        local bg=solid(wall,0,0,0,0,rgb(255,255,255))
        bg.Name="Wallpaper"..i
        bg.Size=UDim2.fromScale(1,1)
        bg.Visible=false
        layers[i]=bg
        local function shape(x,y,w,h,c,angle,r)
            local p=solid(bg,0,0,0,0,c)
            p.AnchorPoint=Vector2.new(0.5,0.5)
            p.Position=UDim2.fromScale(x,y)
            p.Size=UDim2.fromScale(w,h)
            p.Rotation=angle or 0
            if r then Instance.new("UICorner",p).CornerRadius=UDim.new(r,0) end
            return p
        end
        if i==2 then
            gradient(bg,rgb(52,29,101),rgb(255,145,99),90)
            local sun=shape(0.66,0.43,0.28,0.31,rgb(255,211,149),0,1)
            Instance.new("UIAspectRatioConstraint",sun).AspectRatio=1
            for n=1,16 do
                local far=n<=8
                local c=if far then rgb(100,65,123) else rgb(40,34,81)
                local x=(n%8)/6-0.1
                local h=0.25+math.sin(n*2.7)*0.14
                shape(x,(if far then 0.73 else 0.94)+h/3,0.48,0.79,c,45,0.035)
            end
            shape(0.5,0.93,1.1,0.24,rgb(23,28,64))
            for n=1,12 do shape(0.66,0.81+n*0.015,0.21-n*0.014,0.004,rgb(228,135,122)) end
        elseif i==3 then
            gradient(bg,rgb(4,23,41),rgb(19,113,99),46)
            for n=1,28 do
                local t=n/28
                local ribbon=shape(0.5,0.14+t*0.61,1.5,0.09,rgb(255,255,255),math.sin(t*5)*17,1)
                gradient(ribbon,rgb(11,54,76),rgb(84,237,182),12+n)
                ribbon.BackgroundTransparency=0.64
            end
        else
            gradient(bg,rgb(12,21,54),rgb(54,85,134),89)
            for n=1,26 do shape((n*0.618)%1,(n*0.383)%0.51,0.003,0.005,rgb(170,213,220),0,1) end
            local moon=shape(0.72,0.26,0.21,0.21,rgb(224,241,247),0,1)
            Instance.new("UIAspectRatioConstraint",moon).AspectRatio=1
            for n=0,17 do
                local h=0.18+0.28*(0.5+0.5*math.sin(n*1.41))
                shape(n/17,1-h/2,0.061,h,rgb(9,24,46))
                for j=1,3 do shape(n/17,1-h+0.034*j,0.027,0.011,if n%3==0 then coral else sky) end
            end
        end
    end
    return function(id)
        for i,bg in layers do bg.Visible=id==i end
    end
end
local chooseBackground=backgrounds()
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
version.Text="ALPHA   "..Farm.version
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
    for i,command in {"theme","lang","hints","ecoView"} do
        local button=text(parent,x,y+(i-1)*37,w,34,14,white,tile)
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
    description.Size=UDim2.fromOffset(244,if menuTab=="help" then 143 else 95)
    description.Visible=menuTab=="help" or menuTab=="reset"
    description.Text=if menuTab=="reset" then tr("Стереть текущую ферму, покупки и монеты? Останутся один ПК, 40 Рб и твои настройки. Отменить сброс нельзя.",
        "Erase this farm, its purchases and coins? You will start with one PC and 40 Rb. Settings stay. This cannot be undone.")
        else tr("1. Подойди к монитору и открой FarmOS.\n2. В «Управлении» запусти добычу.\n3. Продай ISK в Aurum R6.\n4. Закажи стол и ПК в TechShop. Распакуй коробки на стеллаже.\n5. За спиной — дверь домой и синий терминал трамвая T1.",
        "1. Open FarmOS at the monitor.\n2. Start mining in Controls.\n3. Sell ISK in Aurum R6.\n4. Order a desk and PC in TechShop. Unpack boxes on the shelf.\n5. Turn around for the apartment door and the blue T1 terminal.")
end

local desktop=box(gui,"Frame",0,0,0,0,nil)
desktop.Name="Desktop"
desktop.Size=UDim2.fromScale(1,1)
desktop.Active=true
local icons=scroll(desktop,180,300)
icons.Name="Launcher"
local shortcuts={}
local captions={}
local iconColors={mint,sky,coral,mint,sky,coral,sky,mint,sky}
local function shortcut(i)
    local button=text(icons,0,0,72,55,11,white,ink)
    button.Name="Shortcut"..i
    button.BackgroundTransparency=1
    local c=iconColors[i]
    local icon=box(button,"Frame",23,4,52,52,c)
    Instance.new("UIScale",icon).Scale=0.49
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
    elseif i==9 then
        mark(8,38,36,4)
        mark(8,14,36,4)
        mark(15,9,22,4)
        for j=0,3 do mark(11+j*9,20,4,16) end
    else
        mark(9,12,34,4)
        for j,w in {26,18,31} do mark(9,13+j*7,w,4) end
    end
    shortcuts[i]=button
    captions[i]=centered(text(button,0,31,72,20,10,white))
    outline(captions[i])
end
for i=1,9 do shortcut(i) end

-- Строка заголовка остаётся на экране даже на узком телефоне.
local window=solid(desktop,0,0,0,0,ink)
window.Name="Program"
window.Size=UDim2.new(1,0,1,-36)
window.Active=true
local title=text(window,14,2,172,42,18,white)
local minimize=text(window,0,2,42,42,19,white,tile)
minimize.Text="—"
local dismiss=text(window,0,2,44,42,22,white,tile)
dismiss.Text="×"
local headerEdge=solid(window,0,43,0,1,tile)
headerEdge.Size=UDim2.new(1,0,0,1)
local body=scroll(window,0,0)
body.Position=UDim2.fromOffset(0,48)
body.Size=UDim2.new(1,0,1,-48)
local content=box(body,"Frame",0,0,404,438,nil)
local contentScale=Instance.new("UIScale",content)
local pages,panes={},{}
for i=1,9 do
    local page=box(content,"Frame",0,0,0,0,nil)
    page.Size=UDim2.fromScale(1,1)
    pages[i]=page
    local shade=if i==6 or i==7 or i==9 then tile else nil
    panes[i]={box(page,"Frame",0,0,404,210,shade),box(page,"Frame",0,0,404,210,shade)}
    if shade then
        for _,panel in panes[i] do
            panel.BackgroundTransparency=0.56
            local edge=Instance.new("UIStroke")
            edge.Color=iconColors[i]
            edge.Transparency=0.75
            edge.Thickness=1
            edge.Parent=panel
        end
    end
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
local telemetry=rows(panes[2][2],5)
local assemble=text(panes[2][2],10,177,384,33,14,ink,sky)
local forecast,billing=table.unpack(panes[3])
local funds=section(forecast)
solid(forecast,0,5,4,23,coral)
local ledger=rows(forecast,6)
local forecastTitle=section(billing)
local rates=rows(billing,3)
local tariff=text(billing,10,125,384,30,14,sky)
local sell=text(billing,10,157,384,46,16,ink,mint)
local shop=TechShop.new({
    farm=Farm,event=event,parent=window,text=text,scroll=scroll,box=box,solid=solid,tr=tr,tone=tone,
    colors={ink,tile,white,muted,sky,mint,coral},language=function() return lang end,
    go=function(...) navigate(...) end,
})
local settingTitle=section(panes[5][1])
local appOptions=options(panes[5][1],10,49,384)
local aboutTitle=section(panes[5][2])
for i,c in colors do solid(panes[5][2],10+(i-1)*35,158,29,5,c) end
local papers={}
for i=1,4 do
    local b=text(panes[5][2],10+((i-1)%2)*195,47+math.floor((i-1)/2)*51,189,44,14,white,tile)
    b.Name="ChooseWallpaper"..i
    b.Activated:Connect(function() event:FireServer("paper",i) end)
    papers[i]=b
end
local performance=text(panes[5][2],10,168,384,28,14,sky)
local visit,kiosk=nil,nil

local minimized=0
local startOpen=false
local dismissStart=text(desktop,0,0,0,0,12,white,ink)
dismissStart.Size=UDim2.fromScale(1,1)
dismissStart.BackgroundTransparency=1
local startMenu=box(desktop,"Frame",8,0,202,224,ink)
startMenu.Name="StartMenu"
startMenu.AnchorPoint=Vector2.new(0,1)
startMenu.Position=UDim2.new(0,8,1,-41)
local startList=scroll(startMenu,202,224)
local header=text(startList,12,4,180,36,14,sky)
local launches={}
local entries={}
for i=1,9 do
    local b=text(startList,8,42+44*(i-1),184,41,14,white,tile)
    entries[i]=text(b,18,0,158,41,14,white)
    solid(b,6,9,3,23,iconColors[i])
    launches[i]=b
end
local bar=solid(desktop,0,0,0,36,ink)
bar.Name="Taskbar"
bar.Size=UDim2.new(1,0,0,36)
bar.Position=UDim2.new(0,0,1,-36)
local start=text(bar,4,1,75,34,13,white,tile)
start.Modal=true
local startLabel=text(start,26,0,46,34,12,white)
for i,c in colors do solid(start,4+i*4,10,3,14,c) end
local taskButton=text(bar,86,1,109,34,12,white,tile)
taskButton.Name="RunningApp"
local activeLine=solid(taskButton,8,31,0,2,mint)
activeLine.Size=UDim2.new(1,-16,0,2)
local osPause=text(bar,0,1,66,34,12,white,tile)
osPause.Position=UDim2.new(1,-138,0,1)
local close=text(bar,0,1,65,34,12,white,tile)
close.Position=UDim2.new(1,-69,0,1)

-- Снимки по времени сервера. Пауза и повторный ответ не удлиняют графики.
local function createHistory()
    local frames,series={},{{},{}}
    local lastTime
    local function chart(panel,title,unit:string,limit:number,accent)
        local holder=box(panel,"Frame",0,0,404,210,nil)
        local name=text(holder,10,0,240,28,17,white)
        local current=text(holder,256,0,138,28,18,accent)
        current.TextXAlignment=Enum.TextXAlignment.Right
        local plot=box(holder,"Frame",10,40,384,132,tile)
        for i=1,3 do
            local rule=solid(plot,8,33*i,368,1,muted)
            rule.BackgroundTransparency=0.77
        end
        local bars={}
        for i=1,40 do
            bars[i]=solid(plot,13+(i-1)*9,125,7,0,accent)
            bars[i].AnchorPoint=Vector2.new(0,1)
        end
        local axis=text(holder,10,177,200,26,13,muted)
        local peak=text(holder,206,177,188,26,13,muted)
        peak.TextXAlignment=Enum.TextXAlignment.Right
        return {holder=holder,draw=function(values)
            local top=0
            name.Text=title()
            local newest=values[#values]
            for i,b in bars do
                local point=values[i-40+#values]
                b.Visible=point~=nil
                if point then
                    local v=point[unit]
                    top=math.max(v,top)
                    b.Size=UDim2.fromOffset(7,math.max(2,math.floor(117*math.min(1,v/limit))))
                    b.BackgroundColor3=tone(if unit=="°C" and v>=80 then coral else accent)
                end
            end
            current.Text=(if newest then tostring(newest[unit]) else "—").." "..unit
            axis.Text=string.format(tr("За %d с  ·  0–%d %s","Last %d s  ·  0–%d %s"),#values,limit,unit)
            peak.Text=tr("Пик  ","Peak  ")..top.." "..unit
        end}
    end
    frames[1]=chart(pages[8],function() return tr("Температура","Temperature") end,"°C",100,mint)
    frames[2]=chart(pages[8],function() return tr("Потребление","Power draw") end,"W",500,sky)
    frames[1].holder.Name="ThermalChart"
    frames[2].holder.Name="PowerChart"
    local api={tab=1}
    function api.sample(d)
        if lastTime and d.seconds<lastTime then series={{},{}} end
        for i,pc in d.pcs do
            local s=series[i]
            if lastTime==d.seconds and #s>0 then table.remove(s) end
            table.insert(s,{["°C"]=pc.heat,W=Farm.watts(pc,i)})
            if #s>40 then table.remove(s,1) end
        end
        if not d.pcs[2] then series[2]={} end
        lastTime=d.seconds
    end
    function api.draw()
        for i,f in frames do
            f.holder.Visible=api.tab>1
            panes[8][i].Visible=api.tab==1
            f.holder.Position=panes[8][i].Position
            if api.tab>1 then f.draw(series[api.tab-1]) end
        end
    end
    return api
end
local historyUI=createHistory()
-- Вкладки видны одновременно. На телефоне занимают отдельную строку.
local function createTabs()
    local buttons={}
    local function labels()
        if app==3 then return {tr("Сводка","Overview"),tr("Счета","Bills"),tr("История","History")},financeTab end
        if app==4 and kiosk then
            return {tr("Каталог","Catalog"),tr("Доставка","Delivery"),tr("Корзина","Cart")},if shop.tab==4 then 3 else shop.tab
        end
        if app==4 then return {tr("Каталог","Catalog"),tr("Доставка","Delivery"),tr("Сборка","Workbench"),tr("Корзина","Cart")},shop.tab end
        if app==8 then
            local titles={tr("Обзор","Overview"),tr("Графики 01","Charts 01")}
            if data.pcs[2] then table.insert(titles,tr("Графики 02","Charts 02")) end
            return titles,historyUI.tab
        end
        if (app==1 or app==2) and screen==1 and data.pcs[2] then
            return {tr("ПК 01","PC 01"),tr("ПК 02","PC 02")},selected
        end
        return {},0
    end
    for i=1,4 do
        local b=text(window,0,0,102,36,14,white,tile)
        b.Name="Tab"..i
        local line=solid(b,6,33,1,3,mint)
        line.Size=UDim2.new(1,-12,0,3)
        buttons[i]={b=b,line=line}
        b.Activated:Connect(function()
            if app==3 then financeTab=i
            elseif app==4 then navigate(4,if kiosk and i==3 then 4 else i); return
            elseif app==8 then historyUI.tab=i
            elseif screen==1 and data.pcs[i] and selected~=i then
                selected=i
                lastActionTime=-1
            end
            body.CanvasPosition=Vector2.zero
            update()
        end)
    end
    return function(w)
        local labelsNow,active=labels()
        local current=#labelsNow
        local separate=(w<535 or (current==4 and w<620)) and current>0
        local begin=if separate then 6 else math.min(200,w*0.27)
        local space=if separate then w-12 else w-100-begin
        local each=math.min(144,space/math.max(1,current))
        local accent=iconColors[app] or sky
        for i,pair in buttons do
            local b=pair.b
            b.Visible=i<=current
            if not b.Visible then continue end
            b.Position=UDim2.fromOffset(begin+(i-1)*each,if separate then 43 else 3)
            b.Size=UDim2.fromOffset(each-4,36)
            b.BackgroundTransparency=if i==active then 0 else 1
            b.Text=labelsNow[i]
            b.TextColor3=tone(if i==active then accent else muted)
            pair.line.Visible=i==active
            pair.line.BackgroundColor3=tone(accent)
        end
        title.Size=UDim2.fromOffset(if current>0 and not separate then begin-22 else w-117,40)
        return if separate then 82 else 44
    end
end
local layoutTabs=createTabs()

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
    local count=if screen==2 then 4 else 9
    -- На коротком экране оставляем место справа под баланс и прокручиваем ярлыки.
    local columns=math.min(math.ceil(count/math.max(1,math.floor((h-42)/55))),math.max(1,math.floor((w-173)/72)))
    icons.Position=UDim2.fromOffset(6,4)
    icons.Size=UDim2.fromOffset(72*columns+4,h-42)
    icons.CanvasSize=UDim2.fromOffset(0,math.ceil(count/columns)*55)
    for i,button in shortcuts do
        local n=if screen==2 and i==5 then 2 elseif screen==2 and i==8 then 3 else i-1
        button.Position=UDim2.fromOffset(n%columns*72,math.floor(n/columns)*55)
        launches[i].Position=UDim2.fromOffset(8,42+44*n)
    end
    -- У приложений общий полноэкранный фон. Столбцы перестраиваются на телефоне.
    local wide=w>=680 or (h<415 and w>=612)
    local top=layoutTabs(w)
    local height=h-top-36
    headerEdge.Position=UDim2.fromOffset(0,top-1)
    body.Position=UDim2.fromOffset(0,top)
    body.Size=UDim2.new(1,0,1,-top)
    shop.resize(w,h,top)
    local span=if wide and app~=7 then 830 else 404
    local tall=if wide or app==7 then 210 else 436
    local z=math.min((w-18)/span,math.clamp((height-12)/tall,0.84,1.34))
    contentScale.Scale=z
    content.Size=UDim2.fromOffset(span,tall)
    content.Position=UDim2.fromOffset((w-span*z)/2,math.max(6,(height-tall*z)/2))
    for i,pair in panes do
        pair[2].Position=if i==7 then UDim2.fromOffset(0,0) elseif wide then UDim2.fromOffset(426,0) else UDim2.fromOffset(0,226)
    end
    historyUI.draw()
    body.CanvasSize=UDim2.fromOffset(0,tall*z+12)
    dismiss.Position=UDim2.fromOffset(w-49,1)
    minimize.Position=UDim2.fromOffset(w-95,1)
    startLabel.Visible=w>=345
    local startWidth=if startLabel.Visible then 75 else 40
    start.Size=UDim2.fromOffset(startWidth,34)
    taskButton.Position=UDim2.fromOffset(startWidth+9,1)
    taskButton.Size=UDim2.fromOffset(math.min(108,w-startWidth-151),34)
    local listHeight=math.min(h-46,44+44*count)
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
    local localPos=root.Position-spawnPosition
    if localPos.Z< -16 or localPos.Z>34 or math.abs(localPos.X)>15.4
        or (localPos.X>9 and math.abs(localPos.Z-1)<8.6)
        or (localPos.X< -9 and math.abs(localPos.Z-13.8)<4.4) then return end
    local pos=current.CFrame.Position-spawnPosition
    local rear=if root.Position.Z-spawnPosition.Z>4.5 then 33.08 else 9.02
    if math.abs(pos.X)<=15.06 and pos.Y>=0.58 and pos.Y<=12.95 and pos.Z>=-14.54 and pos.Z<=rear then return end
    local focus=root.Position-spawnPosition
    local origin=Vector3.new(math.clamp(focus.X,-14.9,14.9),math.clamp(focus.Y+1.4,1,12.7),math.clamp(focus.Z,-14.4,rear-0.1))
    local delta=pos-origin
    local t=1
    local function limit(start,d,low,high)
        if d>0 then t=math.min(t,(high-start)/d)
        elseif d<0 then t=math.min(t,(low-start)/d) end
    end
    limit(origin.X,delta.X,-15.06,15.06)
    limit(origin.Y,delta.Y,0.58,12.95)
    limit(origin.Z,delta.Z,-14.54,rear)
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
local function renderFinance()
    local gross,cost,rent=Farm.forecast(data)
    local rate=tr(" Рб/мин"," Rb/min")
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
    local album=box(left,"Frame",10,0,82,82,ink)
    gradient(album,rgb(255,154,144),rgb(165,119,255),75)
    local disc=solid(album,2,2,78,78,sky)
    Instance.new("UICorner",disc).CornerRadius=UDim.new(1,0)
    for i,diam in {68,55,50,31,9} do
        local ring=solid(disc,39-diam/2,39-diam/2,diam,diam,({ink,tile,ink,coral,white})[i])
        Instance.new("UICorner",ring).CornerRadius=UDim.new(1,0)
    end
    local trackTitle=text(left,108,0,285,32,22,white)
    local artist=text(left,108,33,285,25,14,muted)
    local clockLabel=text(left,108,58,285,20,13,sky)
    local timeline=box(left,"Frame",12,93,380,5,tile)
    local progress=box(timeline,"Frame",0,0,1,5,coral)
    local thumb=box(progress,"Frame",0,0,15,15,white)
    thumb.Position=UDim2.new(1,-7,0,-5)
    local hit=box(left,"TextButton",10,81,384,29,nil)
    hit.Text=""
    hit.Name="Seek"
    local toggle=text(left,77,111,179,42,15,ink,coral)
    local restart=text(left,330,111,64,42,12,white,tile)
    local back=text(left,10,111,61,42,14,white,tile)
    local forward=text(left,262,111,62,42,14,white,tile)
    back.Text,forward.Text="−10","+10"
    local decrease=text(left,10,160,49,42,19,white,tile)
    local level=centered(text(left,62,160,279,42,16,white))
    local increase=text(left,345,160,49,42,19,white,tile)
    local library=text(right,10,0,146,38,17,coral)
    local repeatTrack=text(right,159,0,235,38,14,white,tile)
    local choices={}
    for i,track in radio.tracks do
        local b=text(right,10+((i-1)%3)*130,47+math.floor((i-1)/3)*54,124,48,15,white,tile)
        b.Name="Track"..i
        local number=centered(text(b,6,26,31,18,11,muted))
        local song=text(b,11,2,106,23,14,white)
        song.Text=track.name
        centered(text(b,61,26,56,18,11,muted)).Text=string.format("0:%02d",math.floor(track.duration))
        choices[i]={b=b,number=number,song=song}
    end
    decrease.Text="−"
    increase.Text="+"
    local function drawTime()
        progress.Size=UDim2.fromScale(radio.position/radio.duration,1)
        clockLabel.Text=string.format("0:%02d    /    0:%02d",math.floor(radio.position),math.floor(radio.duration))
    end
    local drag=nil
    local function seekAt(x)
        if app~=6 or not radio.source or screen~=1 then drag=nil; return end
        local t=math.clamp((x-timeline.AbsolutePosition.X)/math.max(1,timeline.AbsoluteSize.X),0,1)
        radio:seek(radio.duration*t)
        drawTime()
    end
    hit.InputBegan:Connect(function(e)
        if e.UserInputType==Enum.UserInputType.Touch or e.UserInputType==Enum.UserInputType.MouseButton1 then
            drag=e
            seekAt(e.Position.X)
        end
    end)
    input.InputChanged:Connect(function(e)
        if drag and (e==drag or (drag.UserInputType==Enum.UserInputType.MouseButton1 and e.UserInputType==Enum.UserInputType.MouseMovement)) then
            seekAt(e.Position.X)
        end
    end)
    input.InputEnded:Connect(function(e)
        if e==drag or e.UserInputType==Enum.UserInputType.MouseButton1 then drag=nil end
    end)
    back.Activated:Connect(function() radio:seek(radio.position-10); drawTime() end)
    forward.Activated:Connect(function() radio:seek(radio.position+10); drawTime() end)
    local function render()
        local playing=radio.tracks[radio.index]
        trackTitle.Text=playing.name
        artist.Text=if radio.failed then tr("Звук недоступен. Повтори запуск.","Audio unavailable. Try again.") else "LO-FI    /    "..playing.bpm.." BPM"
        library.Text=tr("Медиатека","Library")
        disc.BackgroundColor3=colors[(radio.index-1)%#colors+1]
        toggle.Text=if not data.speaker then (if data.boxes.speaker then tr("К доставке","View delivery") else tr("Купить колонку","Buy speaker"))
            elseif not radio.source then tr("Подключение…","Connecting…")
            elseif radio.playing then tr("Приостановить","Pause music") else tr("Воспроизвести","Play")
        toggle.Interactable=not data.speaker or radio.source~=nil
        level.Text=if data.speaker then tr("Громкость   ","Volume   ")..data.volume.."%" elseif data.boxes.speaker then tr("Колонка на стеллаже","Speaker on shelf") else tr("Колонка не куплена","Speaker not installed")
        restart.Text=tr("С начала","Restart")
        repeatTrack.Text=if radio.loop then tr("Повтор трека","Loop track") elseif radio.shuffle then tr("Вперемешку","Shuffle") else tr("По порядку","In order")
        for i,c in choices do
            local selectedTrack=i==radio.index
            c.b.Interactable=data.speaker
            c.b.BackgroundColor3=if selectedTrack then (if data.light then rgb(255,217,208) else rgb(83,41,61)) else tone(tile)
            c.song.TextColor3=tone(if selectedTrack then coral else white)
            c.number.TextColor3=tone(if selectedTrack then coral else muted)
            c.number.Text=if selectedTrack and radio.playing then "▶" else string.format("%02d",i)
        end
        for _,button in {increase,decrease,repeatTrack,restart,back,forward} do
            button.Interactable=data.speaker
            button.TextColor3=tone(if data.speaker then white else muted)
        end
        decrease.Interactable=data.speaker and data.volume>0
        increase.Interactable=data.speaker and data.volume<100
        drawTime()
    end
    for i,choice in choices do
        choice.b.Activated:Connect(function()
            if data.speaker and radio.source then radio:select(i); render() end
        end)
    end
    toggle.Activated:Connect(function()
        if not data.speaker then navigate(4,if data.boxes.speaker then 2 else 1,"speaker"); return end
        if radio.playing then radio:stop() else radio:play() end
        render()
    end)
    decrease.Activated:Connect(function() event:FireServer("volume",-10) end)
    increase.Activated:Connect(function() event:FireServer("volume",10) end)
    restart.Activated:Connect(function() radio:rewind(); radio:play(); render() end)
    repeatTrack.Activated:Connect(function()
        radio:mode(radio.loop,not radio.loop and not radio.shuffle)
        render()
    end)
    game:GetService("RunService").Heartbeat:Connect(function(dt)
        if not radio.playing or radio.paused then return end
        local was=radio.index
        radio:advance(dt)
        if app==6 then
            if radio.playing and was==radio.index then drawTime() else render() end
        end
    end)
    return render
end

-- Локальная сеть города. Текст поиска не покидает устройство.
local function createBrowser()
    local left,right=table.unpack(panes[7])
    local address=box(left,"TextBox",10,8,384,44,ink)
    address.Name="Address"
    address.ClearTextOnFocus=false
    address.Text=""
    address.TextSize=16
    address.Font=Enum.Font.GothamBold
    address.TextTruncate=Enum.TextTruncate.AtEnd
    letters[address]=white
    local words={"госайт гос новости цюриз город gosite civic news","энергия энергосеть тариф свет power grid energy aurum",
        "магазин товар колонка компьютер techshop market pulse speaker vektor","музыка радио music radio riverlight lumawave",
        "помощь сервис ремонт service help"}
    local links={}
    for i=1,#words do
        local b=text(left,0,0,188,42,15,white,tile)
        b.Name="Suggestion"..i
        solid(b,6,12,3,18,sky)
        links[i]=b
    end
    local back=text(right,10,9,92,36,14,white,tile)
    local heading=text(right,114,7,277,39,19,sky)
    local article=text(right,12,51,380,95,15,white)
    local open=text(right,10,156,384,45,15,ink,sky)
    local selectedSite=0
    local first
    local function render()
        local searching=selectedSite==0
        left.Visible=searching
        right.Visible=not searching
        address.PlaceholderText=tr("Поиск по Цюризу","Search Tsyuriz")
        address.PlaceholderColor3=tone(muted)
        back.Text=tr("‹  Поиск","‹  Search")
        local labels={tr("ГоСайт","GoSite"),tr("Энергия","Power"),"TechShop",tr("Радио","Radio"),tr("Сервис","Service")}
        local q=TechShop.normalize(address.Text)
        local n=0
        first=nil
        for i,b in links do
            b.Text=labels[i]
            b.Visible=q=="" or string.find(TechShop.normalize(words[i]),q,1,true)~=nil
            if b.Visible then
                first=first or i
                b.Position=UDim2.fromOffset(10+(n%2)*196,60+math.floor(n/2)*49)
                n+=1
            end
        end
        if searching then return end
        local id=selectedSite
        local titles={tr("ГоСайт   /   Новости","GoSite   /   News"),tr("Энергосеть","City grid"),"TechShop","Riverlight FM",tr("Сервисный центр","Service center")}
        heading.Text=titles[id]
        open.Visible=id~=1
        article.Size=UDim2.fromOffset(380,if id==1 then 147 else 95)
        if id==1 then
            article.Text=tr("ТРАНСПОРТ    •    На кольце T1 обновили остановки. Расписание появилось в ГосПриложении.\n\nГОРОД    •    Набережную соединили с центром пешеходным мостом.\n\nКУЛЬТУРА    •    Riverlight FM представила три новые композиции.",
                "TRANSIT    •    T1 serves new platforms. Find departure times in Civic Desk.\n\nCITY    •    A footbridge now links the waterfront with the centre.\n\nCULTURE    •    Riverlight FM premiered three new tracks.")
        elseif id==2 then
            article.Text=string.format(tr("Сейчас %d Рб/кВт·ч. До смены тарифа %d с. При высоком тарифе сравни режимы.","Now %d Rb/kWh. Rate changes in %d s. Compare modes at peak rates."),Farm.tariff(data),Farm.remaining(data))
            open.Text=tr("Открыть финансы","Open Finance")
        elseif id==3 then
            article.Text=string.format(tr("Системный блок Vektor Core — %d Рб. Колонка Pulse S1 — %d Рб. Стол и периферия отдельно. Коробки ждут на стеллаже.","Vektor Core tower — %d Rb. Pulse S1 speaker — %d Rb. Furniture and peripherals sold separately. Unpack boxes on the shelf."),Farm.price,Farm.speakerPrice)
            open.Text=tr("Перейти в TechShop","Visit TechShop")
        elseif id==4 then
            article.Text=tr("В LumaWave девять треков. Новинки — Quai Vert, Arcade и Last Line. Нужна колонка Pulse S1.","Nine tracks in LumaWave including Quai Vert, Arcade and Last Line. Listen with a Pulse S1 speaker.")
            open.Text=tr("Открыть музыку","Open Music")
        elseif id==5 then
            article.Text=tr("При 80 °C скорость падает вдвое. Выключи питание, очисти фильтр и проверь температуру.","At 80 °C output drops by half. Turn off power, clean the filter and check temperature.")
            open.Text=tr("Открыть диспетчер","Task Manager")
        end
    end
    local function selectSite(id)
        selectedSite=id
        if id==0 then address.Text="" end
        render()
    end
    address:GetPropertyChangedSignal("Text"):Connect(render)
    address.FocusLost:Connect(function(enter)
        if enter then render(); if first then selectSite(first) end end
    end)
    back.Activated:Connect(function() selectSite(0) end)
    for i,b in links do b.Activated:Connect(function() selectSite(i) end) end
    open.Activated:Connect(function()
        local id=({0,3,4,6,8})[selectedSite]
        if id and id>0 then navigate(id) end
    end)
    return render
end

local function createManager()
    local panels={}
    for i,pane in panes[8] do
        local machine={title=section(pane),state=rows(pane,4),
            inspect=text(pane,10,158,188,45,15,white,tile),stop=text(pane,206,158,188,45,15,ink,coral)}
        machine.inspect.Activated:Connect(function()
            if screen==2 and i==1 then return end
            if not data.pcs[i] then navigate(4,1,"pc"); return end
            selected=i
            navigate(1)
        end)
        machine.stop.Activated:Connect(function() if screen==1 or screen==i then event:FireServer("stop",i) end end)
        panels[i]=machine
    end
    return function()
        historyUI.draw()
        if historyUI.tab~=1 then return end
        for i,m in panels do
            local pc=data.pcs[i]
            m.title.Text=Farm.specs[i].model
            m.inspect.Text=if pc then tr("Управление","Controls") else "TechShop"
            local localAccess=screen==1 or screen==i
            m.inspect.Interactable=localAccess
            if not localAccess then m.inspect.Text=tr("Только просмотр","Read only") end
            m.stop.Interactable=localAccess and pc~=nil and pc.on
            m.stop.BackgroundColor3=if m.stop.Interactable then coral else muted
            m.stop.Text=tr("Остановить","Stop")
            local keys={tr("Процесс","Process"),tr("Добыча","Output"),tr("Питание","Power"),tr("Температура","Temperature")}
            if pc then
                local label=if pc.fault~="" then tr("Нужен ремонт","Service needed") elseif pc.trip then tr("Перегрев","Overheated") elseif pc.on then tr("Добыча ISK","Mining ISK") else tr("Остановлен","Stopped")
                fill(m.state,keys,{label,string.format("%g ISK/%s",Farm.output(pc,i),tr("мин","min")),Farm.watts(pc,i).." W",pc.heat.." °C"})
                m.state[1].value.TextColor3=tone(if pc.dirty or pc.trip or pc.fault~="" then coral elseif pc.on then mint else muted)
            else
                fill(m.state,keys,{tr("Не установлен","Not installed"),"—","—","—"})
            end
        end
    end
end
local cityUI=require(shared:WaitForChild("CityUI")).new({
    player=player,gui=gui,event=event,farm=Farm,tr=tr,text=text,box=box,scroll=scroll,
    ink=ink,tile=tile,mint=mint,sky=sky,white=white,
    overlay=function(open,walking)
        overlay.Enabled=not open
        prompts.Enabled=walking
        guiService.TouchControlsEnabled=walking
        desktop.Visible=not open and type(screen)=="number"
    end
},require(shared:WaitForChild("Route")),require(shared:WaitForChild("CityLayout")),
    require(shared:WaitForChild("StoreCatalog")),require(shared:WaitForChild("Residents")),require(shared:WaitForChild("CityGuide")))
local function civicDesk()
    local route=require(shared:WaitForChild("Route"))
    local left,right=table.unpack(panes[9])
    local city,report=section(left),section(right)
    local station=text(left,10,42,384,44,17,white)
    local line=text(left,10,89,384,48,14,sky)
    local zone=text(left,10,142,384,56,15,ink,mint)
    zone.Name="CivicMap"
    zone.Visible=cityUI.enabled
    zone.Activated:Connect(cityUI.open)
    local range=text(right,10,42,384,36,16,mint)
    local totals=text(right,10,81,384,65,15,white)
    local trips=text(right,10,149,384,52,14,coral)
    local function clock(t) return string.format("%02d:%02d",math.floor(t/60),t%60) end
    return function()
        city.Text=tr("Цюриз    /    Транспорт","Tsyuriz    /    Transit")
        local _,at,waitTime=route.tram(data.seconds)
        local nextStop=at%#route.stations+1
        local eta=if waitTime>0 then waitTime else route.travel+route.dwell-data.seconds%(route.travel+route.dwell)
        station.Text="T1    "..route.stations[if waitTime>0 then at else nextStop].."    ·    "..
            (if waitTime>0 then tr("отправление","departs") else tr("прибытие","arrives")).."   "..math.ceil(eta)..tr(" с"," s")
        line.Text=table.concat(route.stations,"   →   ")
        zone.Text=tr("Карта Цюриза  ·  Выбрать маршрут","Map of Tsyuriz  ·  Plan a route")
        report.Text=tr("Отчёт за ночь","Overnight report")
        local r=data.report
        range.Text=if r then clock(r.start).."   →   "..clock((r.start+r.minutes)%1440) else tr("Пока нет данных","No data yet")
        totals.Text=if r then string.format(tr("Добыто   %.3f ISK\nЭнергия   %.2f Рб      Аренда   %.2f Рб\nИтого   %+.2f Рб","Mined   %.3f ISK\nPower   %.2f Rb      Rent   %.2f Rb\nNet   %+.2f Rb"),
            r.stock/120,r.due/600,r.rent/600,(r.stock*Farm.coin*5-r.due-r.rent)/600)
            else tr("После сна здесь появятся добыча, расходы и время остановок.","Sleep to see earnings, expenses and shutdown times.")
        local times={}
        if r and r.trip1>=0 then table.insert(times,tr("ПК 01  ","PC 01  ")..clock(r.trip1)) end
        if r and r.trip2>=0 then table.insert(times,tr("ПК 02  ","PC 02  ")..clock(r.trip2)) end
        trips.Text=if not r then "" elseif #times==0 then tr("Аварийных остановок не было","No shutdowns")
            else tr("Перегрев   ","Overheat   ")..table.concat(times,"  ·  ")
    end
end
local extras={[6]=createPlayer(),[7]=createBrowser(),[8]=createManager(),[9]=civicDesk()}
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
    chooseBackground(data.paper)
    for _,opts in {menuOptions,appOptions} do
        opts.theme.Text=if data.light then tr("Тема   •   Светлая","Theme   •   Light") else tr("Тема   •   Тёмная","Theme   •   Dark")
        opts.lang.Text=tr("Язык   •   Русский","Language   •   English")
        opts.ecoView.Text=if data.ecoView then tr("Графика   •   Эконом","Graphics   •   Low") else tr("Графика   •   Полная","Graphics   •   Full")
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
        if pc.dirty or pc.trip or pc.fault~="" then alert=i; break end
    end
    hint.TextColor3=if alert or status=="warning" then coral else white
    hint.Text=if status=="warning" then save.Text
        elseif visit then
            (if data.hints then tr("Посадка у табло. К гаражу от скамьи.","Board at the display. Return at the bench.") else "")
        elseif alert then tr("Проверь охлаждение ПК 0","Check cooling on PC 0")..alert
        elseif not data.hints then ""
        elseif next(data.boxes) then
            (if not data.gear.desk and not data.boxes.desk and (data.boxes.pc or data.boxes.keyboard or data.boxes.mouse or data.boxes.monitor)
            then tr("Для коробок ПК 02 нужен стол из TechShop","Order the PC 02 desk in TechShop")
            else tr("Стеллаж слева  ·  Удерживай «Распаковать»","Shelf on the left  ·  Hold Unpack"))
        elseif data.reserve then tr("ПК 01 → TechShop → Установить","PC 01 → TechShop → Install")
        elseif not data.sold and not data.pcs[1].on then tr("Подойди к монитору","Go to the monitor")
        else ""
    if not onPC then return end
    local main=screen==1
    local pc=data.pcs[selected]
    start.Visible=not kiosk
    minimize.Visible=not kiosk
    startLabel.Text=tr("Пуск","Start")
    startMenu.Visible=startOpen
    dismissStart.Visible=startOpen
    header.Text="FarmOS"
    osPause.Text=tr("Пауза","Pause")
    close.Text=tr("Выйти","Exit")
    local names={tr("Управление","Controls"),tr("Параметры","Specs"),"Aurum R6","TechShop",tr("Настройки","Settings"),"LumaWave" ,"Alpenet",tr("Диспетчер","Task Manager"),tr("ГосПриложение","Civic Desk")}
    for i,button in shortcuts do
        button.Visible=main or i<=2 or i==5 or i==8
        captions[i].Text=names[i]
        launches[i].Visible=button.Visible
        entries[i].Text=names[i]
        pages[i].Visible=i==app
    end
    local taskId=if app~=0 then app else minimized
    taskButton.Visible=taskId~=0 and not kiosk
    taskButton.Text=names[taskId] or ""
    activeLine.BackgroundColor3=if app~=0 then iconColors[app] else muted
    fitOverlay()
    window.Visible=app~=0
    if app==0 then return end
    title.Text=names[app]
    title.TextColor3=tone(iconColors[app])
    headerEdge.BackgroundColor3=tone(iconColors[app])
    local palette={
        [4]={rgb(10,31,34),rgb(231,248,241)},
        [6]={rgb(35,21,39),rgb(255,239,235)},
        [7]={rgb(11,26,52),rgb(231,241,255)},
        [9]={rgb(18,33,57),rgb(230,239,249)},
    }
    local theme=palette[app]
    window.BackgroundColor3=if theme then theme[if data.light then 2 else 1] else tone(ink)
    if app==4 then shop.show(data,kiosk~=nil) end
    layoutTabs(math.max(gui.AbsoluteSize.X,240))
    body.Visible=app~=4
    shop.root.Visible=app==4
    if app>=6 then renderExtras(); return end
    if app==4 then return end
    if app==3 then renderFinance(); return end
    if app==5 then
        settingTitle.Text=tr("Интерфейс","Interface")
        aboutTitle.Text=tr("Обои рабочего стола","Desktop wallpaper")
        local styles={tr("Ледник","Glacier"),tr("Закат","Sunset"),tr("Сияние","Aurora"),tr("Цюриз","Tsyuriz")}
        for i,b in papers do
            b.Text=(if i==data.paper then "✓  " else "")..styles[i]
            b.TextColor3=tone(if i==data.paper then mint else white)
        end
        return
    end
    local spec=Farm.spec(pc,selected)
    local watts=Farm.watts(pc,selected)
    local cooling=pc.trip and pc.heat>=70
    local label=if pc.on then tr("Работает","Running") elseif pc.trip then tr("Перегрев","Overheated") else tr("Выключен","Offline")
    controlTitle.Text=tr("Питание и уход","Power and maintenance")
    state.Text=string.format("%s    /    %d °C    /    %d W",label,pc.heat,watts)
    heat.Size=UDim2.fromScale(pc.heat/100,1)
    heat.BackgroundColor3=if pc.heat>=80 then coral else mint
    diagnostics.TextColor3=tone(if pc.dirty or pc.fault~="" then coral else sky)
    diagnostics.Text=string.format("%g ISK/%s   •   ",Farm.output(pc,selected),tr("мин","min"))..
        (if pc.fault=="fan" then tr("Вентилятор остановлен","Fan stalled")
        elseif pc.fault=="paste" then tr("Высохла термопаста","Dry thermal paste")
        elseif pc.dirty then tr("Фильтр забит","Clogged filter") else tr("Охлаждение в норме","Cooling normal"))
    power.Text=if pc.on then tr("Выключить","Shut down") elseif cooling then tr("Охлаждение…","Cooling…") else tr("Запустить","Start")
    power.BackgroundColor3=if cooling then muted elseif pc.on then coral else mint
    power.Interactable=not cooling
    mode.Text=if pc.turbo then tr("Турбо → Эко","Turbo → Eco") else tr("Эко → Турбо","Eco → Turbo")
    clean.Text=if pc.fault=="fan" then tr("Заменить вентилятор","Replace fan")
        elseif pc.fault=="paste" then tr("Сменить термопасту","Reapply paste")
        elseif pc.dirty then tr("Очистить фильтр","Clean filter") else tr("Фильтр чист","Filter clean")
    clean.Interactable=(pc.dirty or pc.fault~="") and not pc.on
    clean.TextColor3=tone(if clean.Interactable then mint else muted)
    tip.Text=if pc.fault~="" then (if pc.on then tr("Останови добычу перед ремонтом.","Stop mining before service.") else tr("Обслужи охлаждение и дождись остывания.","Service the cooling system and let it cool."))
        elseif pc.dirty and pc.on then tr("Перед чисткой выключи питание.","Shut down before cleaning.")
        elseif pc.dirty then tr("Теперь очисти фильтр.","Clean the filter now.")
        elseif cooling then tr("Дождись температуры ниже 70 °C.","Wait until below 70 °C.")
        elseif not pc.on then tr("Запусти добычу ISK.","Start mining ISK.")
        elseif Farm.tariff(data)==Farm.peakTariff then tr("Высокий тариф. Сравни доходы в Aurum R6.","Peak rate. Compare profits in Aurum R6.")
        elseif data.hints then tr("Продажа ISK  •  Aurum R6","Sell ISK  •  Aurum R6") else ""
    model.Text=spec.model
    equipment(parts,spec)
    workTitle.Text=spec.socket.."   /   "..spec.memory.."   /   "..spec.capacity.." W"
    assemble.Visible=main
    assemble.Text=tr("Заменить комплектующие","Replace components")
    fill(telemetry,{tr("Температура","Temperature"),tr("Потребление","Power draw"),tr("Добыча","Output"),tr("Работа фильтра","Filter runtime"),tr("Износ охлаждения","Cooling wear")},
        {pc.heat.." °C",watts.." W",string.format("%g ISK/%s",Farm.output(pc,selected),tr("мин","min")),pc.age..tr(" с"," s"),math.floor(pc.wear).."%"})
end
navigate=function(id,tab,sku)
    if kiosk and id~=kiosk then event:FireServer("close"); return end
    if screen==2 and id>2 and id~=5 and id~=8 then return end
    if id==4 then shop.open(tab,sku) end
    if id==8 then historyUI.tab=1 end
    if id==3 then financeTab=1 end
    app=id
    minimized=0
    startOpen=false
    shop.cancel()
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
    shop.reset()
    event:FireServer("newGame",token)
end)
assemble.Activated:Connect(function()
    navigate(4,if next(data.parts) then 3 else 1,if not next(data.parts) then "gpu1" else nil)
end)
play.Activated:Connect(function()
    event:FireServer(if screen=="pause" then "resume" else "begin")
end)
close.Activated:Connect(function() event:FireServer("close") end)
local function toggleStart()
    startOpen=not startOpen
    startList.CanvasPosition=Vector2.zero
    shop.cancel()
    update()
end
start.Activated:Connect(toggleStart)
dismissStart.Activated:Connect(toggleStart)
dismiss.Activated:Connect(function()
    if kiosk then event:FireServer("close"); return end
    selected=screen
    navigate(0)
end)
local function toggleWindow()
    app,minimized=minimized,app
    startOpen=false
    shop.cancel()
    update()
    resize()
end
minimize.Activated:Connect(toggleWindow)
taskButton.Activated:Connect(toggleWindow)
local function togglePause()
    if not data or screen=="menu" or menuTab~="home" or guiService.MenuIsOpen then return end
    event:FireServer(if screen=="pause" then "resume" else "pause")
end
guiService.MenuOpened:Connect(function()
    if cityUI.active(screen) or screen=="walk" or screen=="ride" or screen=="sleep" or type(screen)=="number" then event:FireServer("pause") end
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
for button,command in {[power]="power",[mode]="mode",[clean]="clean",[sell]="sell"} do
    button.Activated:Connect(function()
        local now=os.clock()
        local cooldown=if command=="clean" then 0.65 elseif command=="sell" then 0.5 elseif command=="power" then 0.32 else 0.18
        if now-lastActionTime<cooldown then return end
        lastActionTime=now
        local action=if command=="clean" and data.pcs[selected].fault~="" then "repair" else command
        event:FireServer(action,if command=="sell" then 1 else selected)
    end)
end
-- Сервер перемещает пассажира, локально сглаживаем движение между сетевыми кадрами.
local function createPanorama()
    local route=require(shared:WaitForChild("Route"))
    local transit=require(shared:WaitForChild("Transit"))
    local world=require(shared:WaitForChild("World"))
    local timeLabel=centered(text(desktop,0,0,88,31,16,white))
    timeLabel.Name="LocalTime"
    timeLabel.Position=UDim2.new(1,-93,1,-72)
    outline(timeLabel)
    local leave=text(gui,0,0,146,42,14,white,ink)
    leave.Name="ReturnFromTrip"
    leave.Position=UDim2.new(1,-152,1,-50)
    local view=text(gui,6,0,146,42,14,white,ink)
    view.Position=UDim2.new(0,6,1,-50)
    local message=centered(text(gui,0,0,0,48,17,white, nil))
    message.Size=UDim2.new(1,-16,0,48)
    message.Position=UDim2.fromOffset(8,4)
    outline(message)
    timeLabel.Visible,leave.Visible,view.Visible,message.Visible=false,false,false,false
    local exit=text(gui,0,0,134,42,14,ink,mint)
    exit.Name="LeaveAtStop"
    exit.Visible=false
    exit.Position=UDim2.new(0.5,-67,1,-99)
    exit.Activated:Connect(function()
        if screen=="ride" and exit.Visible then event:FireServer("exit") end
    end)
    local tick,seconds,quality,low
    local fpsSeconds,frames=0,0
    local effects=require(shared:WaitForChild("Effects")).new(player)
    local slotX,stamp,snapshotAt
    local bedLeft=0
    local chase=false
    local previous
    local function refresh(waitTime,stop)
        if screen=="ride" then
            local destination=route.stations[stop]
            exit.Visible=route.open(seconds)
            exit.Text=tr("Выйти","Get off")
            message.Text=if waitTime>0 then "T1   ·   "..destination.."   ·   "..tr("Отправление через ","Departs in ")..math.ceil(waitTime)..tr(" с"," s")
                else "T1   ·   "..tr("Следующая остановка ","Next stop ")..route.stations[stop%#route.stations+1]
            view.Text=if chase then tr("Из салона","Inside") else tr("Снаружи","Outside")
        elseif screen=="sleep" then
            message.Text=string.format(tr("Сон до %02d:00   ·   ","Sleeping until %02d:00   ·   "),data.alarm)..math.max(0,math.ceil(bedLeft))..tr(" с"," s")
        end
    end
    view.Activated:Connect(function() chase=not chase end)
    leave.Activated:Connect(function()
        if screen=="ride" or screen=="sleep" then event:FireServer("close") end
    end)
    local function cityTime()
        if not stamp or screen=="menu" or screen=="pause" or screen=="sleep" then return snapshotAt end
        -- Одна отметка времени с сервером. Время сети и загрузки города не
        -- превращается в постоянное отставание вагона от твёрдой оболочки.
        return snapshotAt+math.clamp(workspace:GetServerTimeNow()-stamp,0,3)
    end
    local function sync(left,serverTime,sentAt)
        stamp,snapshotAt=sentAt,serverTime or data.seconds
        if slotX~=spawnPosition.X then
            slotX=spawnPosition.X
            -- Ошибка декораций не должна блокировать вход, паузу и загрузку FarmOS.
            local ok,result,setQuality=pcall(world.new,spawnPosition,route,transit,game:GetService("Lighting"),
                workspace.Terrain,cityTime(),data.clockShift)
            tick,quality,low=nil,nil,nil
            if ok then tick,quality=result,setQuality else warn("Tsyuriz",result) end
        end
        seconds=cityTime()
        if tick then tick(seconds,data.clockShift) end
        bedLeft=left or 0
        if screen=="ride" and previous=="walk" then chase=false end
        previous=screen
        if quality and low~=data.ecoView then low=data.ecoView; quality(low) end
        timeLabel.Visible=type(screen)=="number" and app==0
        exit.Visible=screen=="ride" and route.open(seconds)
        view.Visible=screen=="ride"
        leave.Visible=screen=="sleep" or view.Visible
        message.Visible=leave.Visible
        leave.Text=if screen=="sleep" then tr("Проснуться","Wake up") else tr("В гараж","Return to garage")
    end
    local delta=0
    game:GetService("RunService").RenderStepped:Connect(function(dt)
        if not data or not seconds then return end
        fpsSeconds+=dt
        frames+=1
        if fpsSeconds>=1 then
            performance.Text=string.format("%d FPS",math.floor(frames/fpsSeconds+0.5))
            fpsSeconds,frames=0,0
        end
        local awake=screen~="menu" and screen~="pause" and screen~="sleep"
        if awake then seconds=if stamp then cityTime() else math.min(seconds+dt,data.seconds+1.4) end
        if screen=="sleep" then bedLeft-=dt end
        cityUI.step(dt,seconds)
        delta+=dt
        if screen~="ride" and delta<(if low then 1/15 else 1/30) then return end
        effects(delta,spawnPosition,route.spacing,screen,data)
        delta=0
        local minutes=math.floor(route.minutes(seconds,data.clockShift))
        timeLabel.Text=string.format("%02d:%02d",math.floor(minutes/60),minutes%60)
        timeLabel.Visible=type(screen)=="number" and app==0
        if type(screen)=="number" then return end
        local cab,stop,waitTime
        if tick then cab,stop,waitTime=tick(seconds,data.clockShift) end
        local camera=workspace.CurrentCamera
        if not camera then return end
        if screen=="ride" then
            if not cab then
                exit.Visible=false
                message.Text=tr("Поездка недоступна","Trip unavailable")
                return
            end
            local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            if root then root.CFrame=cab*CFrame.new(route.passenger()) end
            camera.FieldOfView=74
            if chase then
                -- Камера идёт вдоль маршрута и обходит дома на крутых поворотах.
                local s=route.tram(seconds)
                local x,z=route.point(s-route.camera.behind)
                local eye=spawnPosition+Vector3.new(route.originX+x*route.scale,route.camera.height-0.05,route.originZ+z*route.scale-3)
                camera.CFrame=CFrame.lookAt(eye,cab.Position+Vector3.new(0,route.car.height*0.44,0))
            else
                camera.CFrame=cab*CFrame.new(-0.45,route.camera.inside,-route.car.door/2)
            end
        elseif screen=="sleep" then
            camera.FieldOfView=66
            camera.CFrame=CFrame.lookAt(spawnPosition+Vector3.new(-6.3,9.3,22.4),spawnPosition+Vector3.new(-10.7,2.8,29))
        end
        refresh(waitTime,stop)
    end)
    return sync
end
local syncWorld=createPanorama()

event.OnClientEvent:Connect(function(snapshot,storage,nextScreen,spawn,token,emitter,sleepLeft,station,receipt,wet,serverTime,sentAt)
    visit=station
    local site=if nextScreen=="market" then 4 elseif nextScreen=="civic" then 9 else nil
    if site then nextScreen=1 end
    if player.Character then listener(player.Character) end
    if screen~=nextScreen then
        lastActionTime=-1
        local resuming=screen=="pause" and type(nextScreen)=="number"
        if nextScreen~="pause" and not resuming then
            app,minimized=0,0
            selected=if type(nextScreen)=="number" then nextScreen else 1
            body.CanvasPosition=Vector2.zero
            icons.CanvasPosition=Vector2.zero
        end
        menuTab,startOpen="home",false
        shop.cancel()
        menuList.CanvasPosition=Vector2.zero
    end
    local kioskChanged=site~=kiosk
    kiosk=site
    if kiosk then
        app=kiosk
        if kioskChanged and kiosk==4 and screen~="pause" then shop.open(1) end
    end
    local changed=kioskChanged or not data or (#data.pcs~=#snapshot.pcs or data.speaker~=snapshot.speaker)
    data,status,screen,spawnPosition=snapshot,storage,nextScreen,spawn
    if snapshot.lang~="" then lang=snapshot.lang end
    syncWorld(sleepLeft,serverTime,sentAt)
    historyUI.sample(data)
    if not data.pcs[2] and historyUI.tab==3 then historyUI.tab=1 end
    radio:sync(if data.speaker then emitter else nil,data.volume,screen=="pause" or screen=="menu" or screen=="sleep")
    resetToken=token
    if token then menuTab="reset" elseif menuTab=="reset" then menuTab="home" end
    if changed then body.CanvasPosition=Vector2.zero end
    update()
    if changed then resize() end
    cityUI.sync(data,screen,spawn,receipt,wet)
end)
update()
local loadingSince=os.clock()
while not data do
    event:FireServer("ready")
    task.wait(1)
    if not data and os.clock()-loadingSince>=15 then
        save.Text=tr("Ждём сервер… Повторяем запрос","Waiting for server… Retrying")
    end
end
