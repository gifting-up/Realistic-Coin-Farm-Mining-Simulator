-- Имитация объектов сцены и событий. Реальный рендер и поведение камеры проверяются в Studio.
local function signal()
    local listeners={}
    return {connected=function() return #listeners>0 end,Connect=function(_,callback) table.insert(listeners,callback) end,
        fire=function(...) for _,callback in listeners do callback(...) end end}
end
local vector={}
local function v(x,y,z)
    return setmetatable({x=x,y=y,z=z,X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},vector)
end
vector.__add=function(a,b) return v(a.x+b.x,a.y+b.y,a.z+b.z) end
vector.__sub=function(a,b) return v(a.x-b.x,a.y-b.y,a.z-b.z) end
vector.__mul=function(a,s) return v(a.x*s,a.y*s,a.z*s) end
local Vector3={new=v,zero=v(0,0,0)}
local Vector2={new=table.pack,zero={}}
local UDim2={fromScale=table.pack,fromOffset=table.pack,new=table.pack}
local UDim={new=table.pack}
local ColorSequence={new=table.pack}
local function color(r,g,b)
    return {r,g,b,Lerp=function(c,other,t)
        return color(c[1]+(other[1]-c[1])*t,c[2]+(other[2]-c[2])*t,c[3]+(other[3]-c[3])*t)
    end}
end
local Color3={fromRGB=color}
local function enum() return setmetatable({},{__index=function(_,key) return key end}) end
local Enum=setmetatable({},{__index=enum})
Enum.RenderPriority={Camera={Value=200}}
local items={}

local Instance={new=function(class,parent)
    local obj={SetAttribute=function(self,k,value) self[k]=value end,ClassName=class,Parent=parent,InputBegan=signal(),Triggered=signal(),MouseClick=signal(),Activated=signal(),Visible=true,
        AbsolutePosition=v(0,0,0),FocusLost=signal(),IsLoaded=true,
        Play=function(self) self.played=(self.played or 0)+1 end,
        Stop=function(self) self.stopped=true end,
        Pause=function(self) self.paused=true end,
        Resume=function(self) self.paused=false end,
        Destroy=function(self) self.destroyed=true end,
        AbsoluteSize={X=360,Y=760},GetChildren=function(self)
            local children={}
            for _,child in items do
                if child.Parent==self and not child.destroyed then table.insert(children,child) end
            end
            return children
        end,
        GetPropertyChangedSignal=function(self,name)
            self[name.."Changed"]=self[name.."Changed"] or signal()
            return self[name.."Changed"]
        end}
    setmetatable(obj,{__newindex=function(t,k,value)
        if k=="Color" or k=="BackgroundColor3" or k=="TextColor3" then
            assert(type(value)=="table",(t.Name or class).."."..k.." must be a colour")
        elseif k=="Material" then
            assert(type(value)=="string",(t.Name or class).."."..k.." must be an enum item")
        end
        rawset(t,k,value)
    end})
    table.insert(items,obj)
    return obj
end}
local meta={__mul=function(a,b) return a end}
local function lookAt(a,b)
    return setmetatable({a,b,Inverse=function(self) return self end},meta)
end
local CFrame={lookAt=lookAt,new=function(pos,y,z)
    return setmetatable({Position=if y then v(pos,y,z) else pos},meta)
end,Angles=function() return setmetatable({},meta) end}
local workspace={Terrain={FillBlock=function(self,at,size,mat) self.water={at.Position,size,mat} end},FindFirstChild=function() return nil end,CurrentCamera={CameraType="Custom",CFrame="start",FieldOfView=70}}
local RaycastParams={new=function() return {} end}
local OverlapParams={new=function() return {} end}
function workspace:Raycast() return nil end
local Region3={new=table.pack}
function workspace.Terrain:ReadVoxels(region,step)
    return {Size=v(1,1,1),{{Enum.Material.Air}}},{Size=v(1,1,1),{{0}}}
end
function workspace.Terrain:WriteVoxels(region,step,mats,fill)
    self.water={region,step,mats,fill}
end
local function find(key,value,clickable)
    local hits={}
    for _,obj in items do
        if obj[key]==value and (not clickable or obj.ClassName=="TextButton") then table.insert(hits,obj) end
    end
    return hits
end
local function one(key,value)
    local hits=find(key,value)
    assert(#hits==1,value)
    return hits[1]
end
-- RADIO_SOURCE
-- HOME_SOURCE
-- SHOP_SOURCE
-- ROOM_SOURCE
local data=Farm.new()
local opened
local room
room=Room.new(1,function(_,id) opened=id end,function(_,id)
    if Farm.unpack(data,id) then room.update(data) end
end,Farm,"ru-RU",Home,Route,District)
room.update(data)
assert(one("Name","Bedroom") and one("Name","Kitchen") and one("Name","Toilet"))
assert(one("Name","Lumbar") and one("Name","LiftGrip") and one("Name","DPI"))
assert(one("Name","SidePanel").Size.Y>4.3 and #find("Name","GPUBlade")==6)
assert(not room.speaker() and #find("Name","PulseS1")==0)
assert(#find("Name","GarageDoor")==1 and #find("Name","Shelf")==1)
assert(#find("Name","PC02")==0 and #find("Name","Case")==1)
assert(#find("Name","Monitor")==1 and #find("ActionText","FarmOS")==1)
local root={Position=v(-4,3,-6)}
local player={Character={FindFirstChild=function() return root end},LocaleId="ru",WaitForChild=function() return {} end}
assert(room.near(player,1) and not room.near(player,"shop") and not room.near(player,2))
local terminal=one("ActionText","FarmOS")
assert(terminal.RequiresLineOfSight and terminal.ObjectText=="")
root.Position=v(-4,-0.5,-8)
assert(room.outside(player) and not room.near(player,1))
player.Character.FindFirstChildOfClass=function() return nil end
player.Character.PivotTo=function(_,cf) root.Position=cf.Position end
room.home(player)
assert(not room.outside(player) and root.AssemblyLinearVelocity==Vector3.zero)
assert(root.Position.Z==3 and root.Position.Y>3 and root.AssemblyAngularVelocity==Vector3.zero)
root.Position=v(-4,3,-11)
assert(not room.near(player,1))
root.Position=v(-4,3,-6)
assert(not room.outside(player))
assert(#find("Name","DeskChair")==1 and one("Name","OakDoor"))
assert(#find("Name","CoolerBlade")==7 and #find("Name","MemoryChip")==8)
terminal.Triggered.fire(player)
assert(opened==1)
assert(#find("ActionText","TechShop")==1 and one("ActionText","TechShop").Parent.Name=="CityTerminal")
assert(one("Name","SidePanel").Material=="Metal")
assert(one("Name","CaseGlass").Material=="Glass" and one("Name","CaseGlass").Transparency>0)
for _,name in {"GPU","CPU","Cooler","PSU","SSD","Mainboard"} do one("Name",name) end
assert(#find("Name","RAM")==2 and #find("Name","GPU_Fan")==1)
assert(#find("Name","Keycap")>50 and #find("Name","MouseButton")==2)
assert(#find("Name","ScrollWheel")==1 and #find("Name","MonitorButton")==4)
assert(#find("Name","AirVent")==0 and #find("Name","FanBlade")==21)
local mainWidth=one("Name","Monitor").Size.x
player.CharacterAdded=signal()
local input={InputBegan=signal(),InputChanged=signal(),InputEnded=signal()}
local prompts={}
local event={OnClientEvent=signal()}
local lastAction,lastIndex,lastSKU
function event:FireServer(action,index,sku)
    lastAction,lastIndex,lastSKU=action,index,sku
    if action=="ready" then self.OnClientEvent.fire(data,"saved","menu",v(0,0,3)) end
end
local visualTime,serverNow,demo
workspace.GetServerTimeNow=function() return serverNow end
local shared={WaitForChild=function(_,key) return if key=="TouchTarget" then TouchTarget elseif key=="Cables" then Cables elseif key=="StoreCatalog" then StoreCatalog elseif key=="Residents" then Residents elseif key=="CityLayout" then CityLayout elseif key=="MenuTour" then MenuTour elseif key=="CityUI" then CityUI elseif key=="Effects" then Effects elseif key=="Farm" then Farm elseif key=="World" then {new=function() return function(t,_,demoTime) visualTime,demo=t,demoTime; return Route.poseAt(demo or t,"T1"),1,25 end end} elseif key=="Route" then Route elseif key=="Radio" then Radio elseif key=="TechShop" then TechShop else event end}
local services={SoundService={SetListener=function(self,mode,ear) self.ear=ear end},StarterGui={SetCoreGuiEnabled=function(self,k,v) self[k]=v end},GuiService={MenuOpened=signal()},RunService={RenderStepped=signal(),Heartbeat=signal(),BindToRenderStep=function(self,_,order,fn) self.render=fn; self.order=order end},Players={LocalPlayer=player},ReplicatedStorage=shared,UserInputService=input,ProximityPromptService=prompts}
local game={GetService=function(_,key) return services[key] end}
local require=function(obj) return obj end
local task={wait=function() end}
-- CLIENT_SOURCE
local function visible(hit)
    while hit do
        if hit.Visible==false or hit.Enabled==false then return false end
        hit=hit.Parent
    end
    return true
end
local function click(label)
    for _,hit in find("Text",label) do
        if not visible(hit) then continue end
        while hit and hit.ClassName~="TextButton" do hit=hit.Parent end
        if hit and hit.Interactable~=false then hit.Activated.fire(); return end
    end
    error("No active button: "..label)
end
local function screen(id,token) event.OnClientEvent.fire(data,"saved",id,v(0,0,3),token,room.speaker()) end
local wallpaper=one("Name","Wallpaper")
local menu=one("Name","SideMenu")
local hud=one("Name","Balance")
assert(workspace.CurrentCamera.CameraType=="Scriptable" and #find("Name","WorkshopPreview")==0)
local initial=workspace.CurrentCamera.CFrame
assert(#find("Name","PauseBackdrop")==0 and wallpaper.Parent.ScreenInsets=="None")
assert(visible(one("Text","Продолжить")) and visible(one("Text","Новая игра")) and visible(one("Text","Настройки")))
assert(menu.Visible and menu.BackgroundTransparency>0 and menu.BackgroundTransparency<0.5 and menu.AnchorPoint[1]==0)
assert(not visible(wallpaper) and not hud.Visible)
do
    assert(menu.Parent==wallpaper.Parent and menu.Size[1]==260 and menu.Size[2]==760)
    assert(not visible(one("Name","Evening")))
    local fade=one("Name","SceneTransition")
    local camera=workspace.CurrentCamera
    local function step(dt)
        camera.CameraType="Custom"
        camera.CFrame="floor"
        services.RunService.render(dt)
        services.RunService.RenderStepped.fire(dt)
        assert(camera.CameraType=="Scriptable" and camera.FieldOfView==52)
        assert(visualTime==data.seconds and demo~=nil)
        return camera.Focus.Position
    end
    player.CharacterAdded.fire(player.Character)
    assert(step(1).Z==initial.Position.Z-7.5 and (camera.CFrame.Position-initial.Position).Magnitude>0.01)
    step(9)
    assert(fade.Visible and fade.BackgroundTransparency==0)
    assert(step(3).Z>30 and not fade.Visible)
    local street=step(9)
    assert(math.abs(street.X-Route.track.west)<0.001 and step(4).Z<street.Z-15)
    local river=step(6)
    assert(river.Z< -32 and river.Z> -80 and river.X< -70 and step(4).X<river.X)
    assert(step(5).Z== -9.6 and demo==Route.dwell+3)
end
click("Как играть")
click("Назад")
click("Настройки")
local dark=menu.BackgroundColor3
click("Тема   •   Тёмная")
assert(lastAction=="theme")
data.light=true
screen("menu")
assert(menu.BackgroundColor3~=dark)
click("Подсказки   •   Вкл.")
assert(lastAction=="hints")
click("Назад")
click("Новая игра")
assert(lastAction=="askReset")
screen("menu","one")
click("Отмена")
assert(lastAction=="cancel" and not visible(one("Name","ConfirmNewGame")))
click("Новая игра")
screen("menu","two")
click("Сбросить и начать")
assert(lastAction=="newGame" and lastIndex=="two" and not visible(one("Name","ConfirmNewGame")))
screen("menu")
click("Продолжить")
assert(lastAction=="begin")
screen("walk")
assert(not visible(one("Name","HardwareFault")))
data.pcs[1].dirty=true
screen("walk")
assert(visible(one("Name","HardwareFault")))
for _,obj in items do
    if obj.Text and visible(obj) then
        assert(not obj.Text:find("Проверь охлаждение") and not obj.Text:find("Посадка у табло")
            and not obj.Text:find("Check cooling") and not obj.Text:find("Return at the bench"))
    end
end
data.pcs[1].dirty=false
screen("walk")
assert(workspace.CurrentCamera.CFrame=="start")
assert(prompts.Enabled and services.GuiService.TouchControlsEnabled)
assert(hud.Visible and hud.AnchorPoint[1]==1 and hud.BackgroundTransparency==1 and hud.Position[1]==1 and hud.Position[3]==0)
local function clip(x,y,z)
    local cf={}
    cf.__add=function(a,d) return setmetatable({Position=a.Position+d},cf) end
    workspace.CurrentCamera.CFrame=setmetatable({Position=v(x,y,z)},cf)
    services.RunService.render()
    return workspace.CurrentCamera.CFrame.Position
end
assert(services.RunService.order==201)
assert(clip(-5,-10,-7).Y>=0.5799)
assert(clip(32,6,0).X<15.1)
assert(clip(0,7,-50).Z> -12)
assert(clip(0,22,0).Y<13 and clip(0,7,30).Z<12.1)
assert(clip(2,5,-4).Y==5)
workspace.CurrentCamera.CFrame="start"
services.GuiService.MenuOpened.fire()
assert(lastAction=="pause")
click("Ⅱ  Пауза")
assert(lastAction=="pause")
screen("pause")
assert(workspace.CurrentCamera.CameraType=="Scriptable" and menu.Visible)
assert(visible(one("Name","Evening")) and not visible(wallpaper))
assert(not visible(one("ClassName","ViewportFrame")))
assert(workspace.CurrentCamera.CFrame.Position.z==initial.Position.z and workspace.CurrentCamera.FieldOfView>30)
assert(visible(one("Text","Новая игра")))
click("Продолжить")
assert(lastAction=="resume")
screen("walk")
assert(workspace.CurrentCamera.CameraType=="Custom" and workspace.CurrentCamera.FieldOfView==70 and not visible(menu) and demo==nil)
screen(1)
assert(not prompts.Enabled and not services.GuiService.TouchControlsEnabled)
assert(visible(wallpaper) and wallpaper.BackgroundTransparency==0)
assert(wallpaper.Size[1]==1 and wallpaper.Size[2]==1)
assert(one("Name","Taskbar").Position[3]==1)
assert(one("Name","Shortcut1").Size[1]==72 and one("Name","Taskbar").Size[4]==36)
assert(visible(one("Name","SafeEdge1")))
assert(one("Name","SafeEdge1").BackgroundColor3==one("Name","Taskbar").BackgroundColor3)
click("Пуск")
assert(visible(one("Name","StartMenu")))
assert(services.StarterGui.PlayerList==false and visible(hud))
assert(one("Name","Launcher").Visible)
local function launchItem(label)
    for _,obj in find("Text",label) do
        if obj.Parent and obj.Parent.Parent and obj.Parent.Parent.Parent==one("Name","StartMenu") then
            assert(visible(obj))
            obj.Parent.Activated.fire()
            return
        end
    end
    error(label)
end
launchItem("Параметры")
assert(not visible(one("Name","StartMenu")))
assert(visible(find("Text","4 GB")[1]))
local window=one("Name","Program")
assert(window.Size[1]==1 and window.Size[3]==1 and window.Size[4]==-36)
assert(not visible(hud) and not visible(wallpaper))
click("—")
assert(not visible(one("Name","Program")))
one("Name","RunningApp").Activated.fire()
assert(visible(one("Name","Program")))
click("Пауза")
screen("pause")
assert(not visible(one("Name","Program")))
screen(1)
assert(visible(one("Text","Vektor Mini")))
click("×")
local function shown(label)
    for _,obj in find("Text",label) do if visible(obj) then return true end end
    return false
end
local function product(id)
    local obj=one("Name","Product_"..id)
    assert(visible(obj),id)
    obj.Activated.fire()
end
local function enterQuery(q)
    local box=one("Name","ShopSearch")
    box.Text=q
    box.TextChanged.fire()
end
local function order(id)
    product(id)
    local price=Farm.byId[id].price
    click("Заказать  ·  "..price.." Рб")
    click("Подтвердить  ·  "..price.." Рб")
    assert(lastAction=="buy" and lastIndex==id)
    assert(Farm.purchase(data,id))
    room.update(data)
    screen(1)
    assert(data.boxes[id] and one("Name","Box_"..id))
end
local function unpackFromShelf(id)
    one("Name","Unpack_"..id).Triggered.fire(player)
    assert(not data.boxes[id] and one("Name","Box_"..id).destroyed)
    screen("walk")
end

click("TechShop")
assert(shown("Каталог") and shown("Доставка") and shown("Сборка"))
assert(shown("Не хватает 100.00 Рб"))
assert(#Farm.catalog==16 and visible(one("Name","ShopSearch")))
enterQuery("ВИДЕОКАРТА")
assert(visible(one("Name","Product_gpu2")) and not visible(one("Name","Product_desk")))
product("gpu2")
assert(shown("Описание   /   "..Farm.byId.gpu2.ru))
assert(shown("ПК 01   Нужен БП мощнее    •    ПК 02   Нужен БП мощнее"))
enterQuery("бп")
assert(visible(one("Name","Product_psu2")) and not visible(one("Name","Product_gpu2")))
enterQuery("DDR3")
assert(visible(one("Name","Product_ram1")) and not visible(one("Name","Product_ram2")))
enterQuery("zzzz")
assert(shown("Ничего не найдено") and not visible(one("Name","ShopAction")))
enterQuery("")
product("pc")
click("Открыть финансы")
assert(shown("Нет монет для продажи") and shown("Прибыль"))
assert(shown("Счета") and shown("История") and shown("Сводка"))
click("История")
assert(shown("История пуста"))
click("Счета")
assert(shown("Аренда гаража"))
click("Сводка")
data.pcs[1].on=true
screen(1)
assert(shown("+7.50 Рб/мин") and shown("2.00 Рб/мин"))
data.pcs[1].on=false
data.stock=120
screen(1)
assert(shown("Баланс   •   40.00 Рб") and shown("50.00 Рб"))
click("Продать все ISK")
assert(lastAction=="sell" and lastIndex==1)
click("×")
click("Управление")
click("Запустить")
assert(lastAction=="power" and lastIndex==1)
data.cash=220*600
screen(1)
click("×")
click("TechShop")
click("Заказать  ·  140 Рб")
assert(lastAction~="buy")
screen(1)
click("—")
one("Name","RunningApp").Activated.fire()
assert(not shown("Подтвердить  ·  140 Рб"))
order("pc")
assert(not data.pcs[2] and #find("Name","PC02")==0)
assert(shown("Найти стол"))
click("Найти стол")
assert(shown("Forma D2"))
for _,id in {"desk","mouse","chair","keyboard","monitor"} do order(id) end
assert(Farm.available(data)==0 and data.held==220*600)
click("Доставка")
assert(visible(one("Name","Product_desk")) and not visible(one("Name","Product_speaker")))
product("desk")
click("Выйти к стеллажу")
assert(lastAction=="close")
screen("walk")
one("Name","Unpack_desk").Triggered.fire(player)
assert(data.boxes.desk and not data.gear.desk)
root.Position=v(-11,3.8,5)
assert(room.nearBox(player,"pc") and not one("Name","Unpack_pc").Enabled)
one("Name","Unpack_pc").Triggered.fire(player)
assert(not data.pcs[2])
one("Name","Unpack_desk").Triggered.fire(player)
assert(data.gear.desk and not data.boxes.desk and one("Name","Unpack_pc").Enabled)
unpackFromShelf("pc")
assert(#find("Name","Case")==2 and #find("Name","Monitor")==1 and #find("Name","DeskChair")==1)
assert(not Farm.ready(data,2))
for _,id in {"keyboard","mouse","monitor","chair"} do unpackFromShelf(id) end
room.update(data)
assert(Farm.ready(data,2) and #find("Name","PC02")==1 and #find("Name","Monitor")==2)
assert(#find("ActionText","FarmOS")==2 and #find("Name","DeskChair")==2)
assert(#find("Name","RAM")==4 and #find("Name","GPU_Fan")==3)
assert(#find("Name","Keycap")>120 and #find("Name","MouseButton")==4)
assert(#find("Name","AirVent")==11 and find("Name","Monitor")[2].Size.x>mainWidth)
screen(1)
click("Управление")
assert(shown("ПК 01") and shown("ПК 02"))
click("ПК 02")
click("Запустить")
assert(lastAction=="power" and lastIndex==2)
click("ПК 01")
click("Запустить")
assert(lastIndex==1)
click("×")
click("Диспетчер")
assert(shown("Графики 01") and shown("Графики 02"))
click("Графики 01")
assert(visible(one("Name","ThermalChart")) and visible(one("Name","PowerChart")))
for i=1,56 do
    data.pcs[1].on=true
    Farm.tick(data)
    screen(1)
end
assert(shown("Пик  100 W") and shown("Пик  53 °C") and shown("За 40 с  ·  0–100 °C"))
click("Графики 02")
assert(shown("Пик  0 W"))
click("Обзор")
click("Остановить")
assert(lastAction=="stop" and lastIndex==1)
data.pcs[1].on=false
data.pcs[1].fault="fan"
screen(1)
click("×")
click("Управление")
click("Заменить вентилятор")
assert(lastAction=="repair" and lastIndex==1)
Farm.command(data,"repair",1)
data.cash+=200*600
screen(1)
click("×")
click("Параметры")
click("Заменить комплектующие")
order("gpu2")
order("psu2")
screen("walk")
unpackFromShelf("gpu2")
unpackFromShelf("psu2")
screen(1)
click("TechShop")
click("Сборка")
product("gpu2")
assert(not one("Name","Fit1").Interactable)
assert(visible(one("Name","AutoBuild1")) and one("Name","AutoBuild1").Interactable)
one("Name","AutoBuild1").Activated.fire()
assert(visible(one("Name","BuildPreview")) and one("Name","BuildPreview").Text:find("Volt 650"))
click("Подтвердить ПК 01")
assert(lastAction=="assemble" and lastIndex==1)
product("psu2")
click("ПК 01  ·  Установить")
assert(lastAction=="fit" and lastIndex==1 and lastSKU=="psu2")
assert(Farm.fit(data,1,"psu2"))
room.update(data)
screen(1)
product("gpu2")
click("ПК 01  ·  Установить")
assert(lastSKU=="gpu2" and Farm.fit(data,1,"gpu2"))
room.update(data)
screen(1)
assert(one("Name","Component_gpu2") and one("Name","Component_psu2"))
assert(not one("Name","Fit1").Interactable and not one("Name","Fit2").Interactable)
click("ПК 01  ·  Заводская")
assert(lastSKU=="gpu" and Farm.fit(data,1,"gpu"))
room.update(data)
assert(one("Name","Component_gpu2").destroyed)
screen(1)
click("×")
click("Alpenet")
click("Энергия")
assert(visible(one("Text","Энергосеть")))
click("‹  Поиск")
click("ГоСайт")
assert(shown("ГоСайт   /   Новости") and not shown("Открыть финансы"))
click("‹  Поиск")
local query=one("Name","Address")
query.Text="https://example.invalid"
query.TextChanged.fire()
assert(not visible(one("Name","Suggestion3")) and not visible(one("Name","Suggestion1")))
query.Text="КОЛОНКА"
query.TextChanged.fire()
assert(visible(one("Name","Suggestion3")) and not visible(one("Name","Suggestion4")))
one("Name","Suggestion3").Activated.fire()
assert(visible(one("Text","Перейти в TechShop")))
click("‹  Поиск")
query.Text="СЕРВИС"
query.FocusLost.fire(true)
click("Открыть диспетчер")
data.pcs[1].on=true
screen(1)
click("Остановить")
assert(lastAction=="stop" and lastIndex==1)
click("×")
click("LumaWave")
click("Купить колонку")
assert(shown("Не хватает 25.00 Рб"))
data.cash+=25*600
screen(1)
order("speaker")
assert(not room.speaker() and shown("Выйти к стеллажу"))
screen("walk")
unpackFromShelf("speaker")
room.update(data)
screen(1)
click("TechShop")
product("speaker")
assert(room.speaker()==one("Name","Woofer") and #find("Name","PulseS1")==1)
click("Открыть музыку")
click("Воспроизвести")
assert(services.SoundService.ear==root and visible(one("Name","Track9")))
click("Вперемешку")
local sound=one("Name","Riverlight1")
sound.IsLoaded=false
services.RunService.Heartbeat.fire(6)
assert(visible(one("Text","Звук недоступен. Повтори запуск.")) and not sound.played)
sound.IsLoaded=true
click("Воспроизвести")
services.RunService.Heartbeat.fire(0.1)
assert(sound.Parent==room.speaker() and sound.played==1 and sound.Volume>0)
click("+10")
assert(shown("0:10    /    0:24"))
click("−10")
assert(shown("0:00    /    0:24"))
local slider=one("Name","Seek")
local finger={UserInputType="Touch",Position=v(180,0,0)}
slider.InputBegan.fire(finger)
assert(shown("0:12    /    0:24"))
finger.Position=v(0,0,0)
input.InputChanged.fire(finger)
input.InputEnded.fire(finger)
services.RunService.Heartbeat.fire(24)
assert(shown("LO-FI    /    96 BPM"))
click("−")
assert(lastAction=="volume" and lastIndex==-10)
click("По порядку")
services.RunService.Heartbeat.fire(24.1)
assert(shown("LO-FI    /    96 BPM"))
one("Name","Track3").Activated.fire()
assert(shown("LO-FI    /    64 BPM"))
one("Name","Track1").Activated.fire()
click("С начала")
services.RunService.Heartbeat.fire(0.1)
screen("pause")
assert(sound.stopped)
local beforePause=sound.played
services.RunService.Heartbeat.fire(3)
assert(sound.played==beforePause)
screen(1)
services.RunService.Heartbeat.fire(3)
assert(sound.played==beforePause+1)
click("Приостановить")
click("Воспроизвести")
click("Выйти")
assert(lastAction=="close")
screen("walk")
services.RunService.Heartbeat.fire(3)
assert(sound.played==beforePause+2)
data.volume=0
screen("walk")
services.RunService.Heartbeat.fire(3)
assert(sound.Volume==0)
local gui=one("Name","FarmOS")
gui.AbsoluteSize={X=640,Y=300}
data.lang="en"
screen(2)
assert(not visible(one("Name","Shortcut6")) and not visible(one("Name","Shortcut7")) and visible(one("Name","Shortcut8")))
assert(not visible(one("Name","Shortcut4")) and not visible(one("Name","Shortcut3")))
click("Task Manager")
assert(shown("Read only") and shown("Charts 01") and shown("Charts 02"))
click("Charts 02")
assert(visible(one("Name","PowerChart")))
click("Overview")
click("Controls")
click("Start")
assert(lastAction=="power" and lastIndex==2)
click("×")
click("Controls")
assert(not visible(hud) and not visible(one("Name","Launcher")))
click("Start")
assert(lastAction=="power" and lastIndex==2)
click("×")
click("Specs")
assert(shown("Vektor Core"))
click("Pause")
assert(lastAction=="pause")
screen("pause")
assert(not visible(wallpaper) and menu.Visible)
local function rotate(w,h)
    gui.AbsoluteSize={X=w,Y=h}
    wallpaper.Parent.AbsoluteSize=gui.AbsoluteSize
    gui.AbsoluteSizeChanged.fire()
end
rotate(320,600)
assert(menu.Size[1]==260 and menu.Size[2]==600)
rotate(900,400)
assert(menu.Size[1]==288 and menu.Size[2]==400)
screen(2)
assert(not visible(hud) and not visible(one("Name","Launcher")))
rotate(320,600)
assert(not visible(hud) and not visible(one("Name","Launcher")))
assert(shown("Vektor Core"))
screen("walk")
data.layout=nil
Farm.load(data)
screen(1)
click("TechShop")
click("Install PC 02 for free")
assert(lastAction=="install" and Farm.available(data)==0)
assert(Farm.install(data))
screen(1)
click("Task Manager")
click("×")
click("Controls")
click("PC 02")
click("Start")
assert(lastAction=="power" and lastIndex==2)

click("×")
click("Settings")
click("Sunset")
assert(lastAction=="paper" and lastIndex==2)
data.paper=2
screen(1)
assert(one("Name","Wallpaper2").Visible and not one("Name","Wallpaper3").Visible)
click("Theme   •   Light")
assert(lastAction=="theme")
local secondStation=one("Name","PC02")
local oldSpeaker=one("Name","PulseS1")
room.update(Farm.new())
assert(secondStation.destroyed and not room.near(player,2))

assert(oldSpeaker.destroyed and not room.speaker())
data=Farm.new()
screen("walk")
assert(sound.destroyed and #find("ClassName","Sound")==15)

-- Отдельная корзина компонентов и доступность кресла для основного ПК.
screen(1)
click("TechShop")
assert(shown("Cart") and shown("Catalog") and shown("Delivery") and shown("Workbench"))
enterQuery("chair")
assert(visible(one("Name","Product_lounge")) and visible(one("Name","Product_chair")))
enterQuery("")
data.cash=1200*600
screen(1)
product("gpu1")
click("+ Cart")
one("Name","AddToCart").Activated.fire()
assert(shown("In cart ×2"))
product("psu1")
click("+ Cart")
click("Cart")
assert(visible(one("Name","Product_gpu1")) and not visible(one("Name","Product_lounge")))
click("Order all")
click("Confirm  ·  198 Rb")
assert(lastAction=="order" and lastIndex.gpu1==2 and lastIndex.psu1==1)
assert(Farm.order(data,lastIndex))
screen(1)
assert(shown("Box ×2") and shown("Box ×1"))
screen("walk")
screen("ride")
assert(#find("Name","ReturnFromTrip")==0 and not visible(one("Name","WakeFromSleep")))
local camera=workspace.CurrentCamera
services.RunService.RenderStepped.fire(0.05)
assert(camera.CameraType=="Scriptable" and camera.FieldOfView==74 and not prompts.Enabled)
assert(math.abs(camera.CFrame.Position.Y-Route.car.base-Route.camera.inside)<0.001)
do
    local function transitSnapshot(mode,t,sent)
        event.OnClientEvent.fire(data,"saved",mode,v(0,0.05,3),nil,nil,nil,nil,false,t,sent)
    end
    serverNow=955.16
    transitSnapshot("ride",35.73,955)
    assert(math.abs(visualTime-35.89)<0.001)
    serverNow+=0.23
    services.RunService.RenderStepped.fire(0.23)
    assert(math.abs(visualTime-36.12)<0.001)
    transitSnapshot("pause",36.15,955.39)
    serverNow+=11
    services.RunService.RenderStepped.fire(1)
    assert(visualTime==36.15)
    transitSnapshot("ride",36.15,serverNow)
    assert(visualTime==36.15)
    screen("ride")
end
click("Outside")
services.RunService.RenderStepped.fire(0.05)
assert(math.abs(camera.CFrame.Position.Y+0.05-Route.camera.height)<0.001 and shown("Inside"))
assert(not shown("Return to garage"))
data.seconds=2
screen("ride")
services.RunService.RenderStepped.fire(0.05)
click("Get off")
assert(lastAction=="exit")
screen("walk")
assert(camera.CameraType=="Custom" and camera.FieldOfView==70 and prompts.Enabled)
screen("sleep")
services.RunService.RenderStepped.fire(0.05)
assert(camera.CameraType=="Scriptable" and camera.FieldOfView==66 and camera.CFrame.Position.Z>20)
click("Wake up")
assert(lastAction=="close")
screen("walk")
assert(not visible(one("Name","WakeFromSleep")))
assert(camera.CameraType=="Custom" and camera.FieldOfView==70 and prompts.Enabled)
assert(not visible(one("Name","LocalTime")))
screen(1)
services.RunService.RenderStepped.fire(0.05)
assert(visible(one("Name","LocalTime")) and shown("Aurum R6") and shown("Alpenet") and shown("LumaWave"))
click("Aurum R6")
services.RunService.RenderStepped.fire(0.05)
assert(not visible(one("Name","LocalTime")))


click("×")
click("Civic Desk")
assert(shown("Overnight report"))
screen("walk")
screen("market")
assert(shown("Catalog") and shown("Cart") and not shown("Workbench"))
click("Cart")
assert(shown("Cart") and not shown("Workbench"))
click("×")
assert(lastAction=="close")
screen("walk")
screen("civic")
assert(shown("Overnight report"))
click("×")
assert(lastAction=="close")

-- Телефон. У карты и кассы разные состояния. Проверяем ответ с задержкой и освобождение ввода.
do
    local function tap(id)
        local b=one("Name",id)
        assert(visible(b) and b.Interactable~=false,id)
        b.Activated.fire()
    end
    local panel=one("Name","CityPanel")
    for _,id in {"CityMap","OpenMap","CivicMap","NextTurn","Map_grocery"} do assert(#find("Name",id)==0,id) end
    local function snapshot(mode,receipt,wet)
        event.OnClientEvent.fire(data,"saved",mode,v(0,0.05,3),nil,nil,nil,receipt,wet)
    end
    data.lang="ru"
    root.Position=v(20,3.8,4)
    snapshot("walk")
    assert(not visible(one("Name","Evening")) and prompts.Enabled)
    snapshot("pause")
    tap("Evening")
    assert(lastAction=="city" and lastIndex.action=="quest" and lastIndex.storeId=="pause")
    assert(not one("Name","Evening").Interactable)
    data.city.quest="visit"
    data.city.sequence=1
    snapshot("pause",{id=1,code="ok"})
    assert(one("Name","Evening").Text:find("Отложить"))
    snapshot("grocery")
    assert(visible(panel) and not prompts.Enabled and not visible(menu))
    assert(one("Name","CityQuote").Text:find("1.00") and one("Name","CityQuote").Text:find("Холодильник"))
    tap("CityConfirm")
    local first=lastIndex
    assert(lastAction=="city" and first.itemId=="apple" and first.requestId==2 and not first.price and first.count==1)
    local confirm=one("Name","CityConfirm")
    confirm.Activated.fire()
    assert(lastIndex==first and not confirm.Interactable)
    services.RunService.RenderStepped.fire(4.1)
    assert(confirm.Interactable and confirm.Text=="Повторить запрос")
    tap("CityConfirm")
    assert(first==lastIndex)
    snapshot("grocery",{id=2,code="funds"})
    assert(shown("Недостаточно средств"))
    tap("CityOption")
    assert(lastIndex.action=="trial")
    data.city.inventory.apple=1
    data.city.food.apple="bag"
    data.city.trialUsed=true
    data.city.sequence=2
    snapshot("grocery",{id=2,code="ok"})
    assert(not confirm.Interactable and not visible(one("Name","CityOption")))
    tap("LeaveCityPanel")
    assert(lastAction=="close")
    snapshot("walk",nil,true)
    assert(not visible(panel) and prompts.Enabled)
    click("На берег")
    assert(lastAction=="shore")
    snapshot("walk",nil,false)
    assert(not visible(one("Name","Shore")))
    data.lang="en"
    snapshot("clothes")
    click("Try on")
    assert(visible(one("ClassName","ViewportFrame")))
    click("Cancel preview")
    assert(not visible(one("ClassName","ViewportFrame")) and data.city.outfit=="default")
    click("Try on")
    snapshot("pause")
    assert(not visible(panel) and not visible(one("ClassName","ViewportFrame")))
    snapshot("hardware")
    click("Preview at home")
    assert(visible(one("ClassName","ViewportFrame")))
    snapshot("walk")
    assert(not visible(one("ClassName","ViewportFrame")) and data.city.finish=="default" and prompts.Enabled)
    snapshot("civic")
    assert(shown("Overnight report"))
    snapshot("walk")
    data.city.inventory.wood=1
    snapshot("hardware")
    click("Apply")
    assert(lastIndex.itemId=="wood" and lastIndex.action=="apply" and lastIndex.storeId=="hardware")
    data.city.finish="wood"
    snapshot("hardware",{id=lastIndex.requestId,code="ok"})
    assert(not visible(confirm) and visible(one("Name","CityStatus")) and shown("In use"))
    for i=1,3 do tap("NextProduct") end
    click("Apply")
    assert(lastIndex.itemId=="default" and lastIndex.storeId=="hardware")
    snapshot("wardrobe")
    assert(not visible(confirm) and shown("Wearing"))
    data.city.inventory.jacket=1
    tap("NextProduct")
    tap("CityConfirm")
    assert(lastIndex.storeId=="wardrobe" and lastIndex.itemId=="jacket" and lastIndex.action=="apply")
    for zone,action in {fridgeStore="store",toys="buy"} do
        snapshot(zone)
        tap("CityConfirm")
        assert(lastIndex.storeId==zone and lastIndex.action==action)
        snapshot("walk")
    end
end

-- У всех кнопок и подсказок, созданных в этих сценариях, есть обработчики.
for _,item in items do
    if item.ClassName=="TextButton" or item.ClassName=="ImageButton" then
        assert(item.Activated.connected() or item.InputBegan.connected(),item.Name or item.Text)
    elseif item.ClassName=="ProximityPrompt" then
        assert(item.Triggered.connected(),item.Name or item.ActionText)
    end
end

-- При любом смещении слота объектив остаётся в той же комнате или над
-- открытой частью города. Проверяем и точку фокуса относительно панели.
for _,width in {320,1280} do
    local height=if width==320 then 640 else 572
    local panel=math.max(260,width*0.32)
    for slot=0,3 do
        local shift=v(Route.spacing*slot,0,0)
        local camera,fade={},{}
        local tour=MenuTour.new(Route,fade)
        tour.resize(panel,width,height)
        for frame=1,800 do
            tour.step(0.05,camera,shift+v(0,0.05,3))
            if fade.Visible and fade.BackgroundTransparency<0.01 then continue end
            local eye=camera.CFrame.Position-shift
            local target=camera.Focus.Position-shift
            local localFocus=camera.CFrame:ToObjectSpace(camera.Focus).Position
            local pixel=width/2-localFocus.X/localFocus.Z*height/(2*math.tan(math.rad(26)))
            assert(math.abs(pixel-(width+panel)/2)<0.001)
            if frame<200 then
                assert(eye.Y>6 and eye.Y<10 and eye.Z<0 and eye.Z> -5 and math.abs(eye.X)<4)
            elseif frame<400 then
                assert(eye.X> -3.8 and eye.X<8.6 and eye.Y<9 and eye.Z>20.3 and eye.Z<23)
            elseif frame<600 then
                for _,building in {CityLayout.home,CityLayout.abbey,CityLayout.tower} do
                    assert(not CityLayout.intersects(building,eye.X,eye.Z,target.X,target.Z,1))
                end
                for _,building in CityLayout.houses do
                    assert(not CityLayout.intersects(building,eye.X,eye.Z,target.X,target.Z,1))
                end
            else
                local river=CityLayout.river
                assert(eye.X>river.left and eye.X<river.right and eye.Z>river.back and eye.Z<river.front and eye.Y>6)
            end
        end
    end
end
