-- Имитация объектов сцены и событий. Реальный рендер и поведение камеры проверяются в Studio.
local function signal()
    return {Connect=function(self,callback) self.fire=callback end}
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
    local obj={ClassName=class,Parent=parent,Triggered=signal(),Activated=signal(),Visible=true,
        AbsolutePosition=v(0,0,0),FocusLost=signal(),IsLoaded=true,
        Play=function(self) self.played=(self.played or 0)+1 end,
        Stop=function(self) self.stopped=true end,
        Destroy=function(self) self.destroyed=true end,
        AbsoluteSize={X=360,Y=760},GetChildren=function() return {} end,
        GetPropertyChangedSignal=function(self,name)
            self[name.."Changed"]=self[name.."Changed"] or signal()
            return self[name.."Changed"]
        end}
    table.insert(items,obj)
    return obj
end}
local meta={__mul=function(a,b) return a end}
local function lookAt(a,b)
    return setmetatable({a,b,Inverse=function(self) return self end},meta)
end
local CFrame={lookAt=lookAt,new=function(pos) return {Position=pos} end}
local workspace={CurrentCamera={CameraType="Custom",CFrame="start",FieldOfView=70}}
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
-- ROOM_SOURCE
local data=Farm.new()
local opened
local room=Room.new(1,function(_,id) opened=id end)
room.update(data)
assert(one("Name","Tram") and one("Name","ClockTower") and one("Name","Launch"))
assert(one("Name","Lumbar") and one("Name","LiftGrip") and one("Name","DPI"))
assert(one("Name","SidePanel").Size.Y>4.3 and #find("Name","GPUBlade")==6)
assert(not room.speaker() and #find("Name","PulseS1")==0)
assert(#find("Name","GarageDoor")==1 and #find("Name","Shelf")==1)
assert(#find("Name","PC02")==0 and #find("Name","Case")==1)
assert(#find("Name","Monitor")==1 and #find("ClassName","ProximityPrompt")==1)
local root={Position=v(-4,3,-6)}
local player={Character={FindFirstChild=function() return root end},LocaleId="ru",WaitForChild=function() return {} end}
assert(room.near(player,1) and not room.near(player,"shop") and not room.near(player,2))
local terminal=one("ClassName","ProximityPrompt")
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
assert(#find("ClassName","Seat")==1 and #find("Name","OldTower")==2)
assert(#find("Name","CoolerBlade")==7 and #find("Name","MemoryChip")==4)
terminal.Triggered.fire(player)
assert(opened==1)
assert(#find("ActionText","TechShop")==0)
assert(one("Name","SidePanel").Material=="Metal")
for _,name in {"GPU","CPU","Cooler","PSU","SSD","Mainboard"} do one("Name",name) end
assert(#find("Name","RAM")==1 and #find("Name","GPU_Fan")==1)
assert(#find("Name","Keycap")>50 and #find("Name","MouseButton")==2)
assert(#find("Name","ScrollWheel")==1 and #find("Name","MonitorButton")==4)
assert(#find("Name","AirVent")==0 and #find("Name","FanBlade")==7)
local mainWidth=one("Name","Monitor").Size.x
local input={InputBegan=signal()}
local prompts={}
local event={OnClientEvent=signal()}
local lastAction,lastIndex
function event:FireServer(action,index)
    lastAction,lastIndex=action,index
    if action=="ready" then self.OnClientEvent.fire(data,"saved","menu",v(0,0,3)) end
end
local shared={WaitForChild=function(_,key) return if key=="Farm" then Farm elseif key=="Radio" then Radio else event end}
local services={StarterGui={SetCoreGuiEnabled=function(self,k,v) self[k]=v end},GuiService={MenuOpened=signal()},RunService={Heartbeat=signal(),BindToRenderStep=function(self,_,order,fn) self.render=fn; self.order=order end},Players={LocalPlayer=player},ReplicatedStorage=shared,UserInputService=input,ProximityPromptService=prompts}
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
assert(workspace.CurrentCamera.CameraType=="Scriptable" and visible(one("Name","WorkshopPreview")))
local initial=workspace.CurrentCamera.CFrame
assert(visible(one("Name","PauseBackdrop")) and wallpaper.Parent.ScreenInsets=="None")
assert(menu.Visible and menu.BackgroundTransparency==0 and menu.AnchorPoint[1]==0)
assert(not visible(wallpaper) and not hud.Visible)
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
local preview=one("Name","WorkshopPreview")
assert(visible(preview) and preview.BackgroundTransparency==1 and preview.Size[1]<360)
assert(visible(one("Name","PauseBackdrop")) and not visible(wallpaper))
assert(#find("ClassName","ViewportFrame")==0)
assert(workspace.CurrentCamera.CFrame[1].z==initial[1].z and workspace.CurrentCamera.FieldOfView>30)
assert(visible(one("Text","Новая игра")))
click("Продолжить")
assert(lastAction=="resume")
screen("walk")
assert(workspace.CurrentCamera.CameraType=="Custom" and workspace.CurrentCamera.FieldOfView==70 and not visible(preview))
screen(1)
assert(not prompts.Enabled and not services.GuiService.TouchControlsEnabled)
assert(visible(wallpaper) and wallpaper.BackgroundTransparency==0)
assert(wallpaper.Size[1]==1 and wallpaper.Size[2]==1)
assert(one("Name","Taskbar").Position[3]==1)
assert(one("Name","Shortcut1").Size[1]==88)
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
assert(window.Size[1]==1 and window.Size[3]==1 and window.Size[4]==-46)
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
click("TechShop")
assert(visible(one("Text","Для покупки не хватает 180.00 Рб")))
click("Открыть финансы")
assert(visible(one("Text","Нет монет для продажи")))
assert(not one("Text","Нет монет для продажи").Interactable)
assert(visible(one("Text","Прибыль")))
click("Счета  ›")
assert(visible(one("Text","Аренда гаража")))
click("История  ›")
assert(visible(one("Text","История пуста")))
click("Сводка  ›")
data.pcs[1].on=true
screen(1)
assert(visible(one("Text","+7.50 Рб/мин")))
assert(visible(one("Text","2.00 Рб/мин")))
data.pcs[1].on=false
data.stock=120
screen(1)
assert(visible(one("Text","Баланс   •   40.00 Рб")))
assert(visible(one("Text","50.00 Рб")))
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
click("Купить ПК 02")
assert(lastAction~="buy")
screen(1)
click("—")
one("Name","RunningApp").Activated.fire()
assert(#find("Text","Подтвердить резерв 220.00 Рб")==0)
click("Купить ПК 02")
click("Подтвердить резерв 220.00 Рб")
assert(lastAction=="buy")
assert(Farm.purchase(data))
room.update(data)
room.update(data)
assert(#find("Name","PC02")==1 and #find("Name","Case")==2 and #find("Name","Monitor")==2)
assert(#find("ClassName","ProximityPrompt")==2)
assert(#find("Name","RAM")==3 and #find("Name","GPU_Fan")==3)
assert(#find("Name","Keycap")>120 and #find("Name","MouseButton")==4)
assert(#find("Name","AirVent")==11 and find("Name","Monitor")[2].Size.x>mainWidth)
screen(1)
assert(visible(one("Name","NoOffers")) and #find("ClassName","Seat")==2)
assert(visible(one("Text","В резерве до продажи ISK   •   220.00 Рб")))
assert(not visible(one("Text","Купить ПК 02")))
click("Управлять ПК 02")
click("Запустить")
assert(lastAction=="power" and lastIndex==2)
click("ПК 02 → ПК 01")
click("Запустить")
assert(lastIndex==1)
click("×")
click("Браузер")
click("Энергия")
assert(visible(one("Text","Энергосеть")))
click("‹")
assert(visible(one("Text","Сеть Цюриза")))
click("›")
assert(visible(one("Text","Энергосеть")))
one("Name","Address").Text="https://example.invalid"
click("Найти")
assert(visible(one("Text","Страница не найдена")))
one("Name","Address").Text="КОЛОНКА"
click("Найти")
assert(visible(one("Text","Перейти в TechShop")))
one("Name","Address").Text="СЕРВИС"
one("Name","Address").FocusLost.fire(true)
click("Открыть диспетчер")
data.pcs[1].on=true
screen(1)
click("Остановить")
assert(lastAction=="stop" and lastIndex==1)
click("×")
click("Музыка")
click("Купить колонку")
assert(visible(find("Text","Pulse S1")[1]) and visible(one("Text","Для покупки не хватает 25.00 Рб")))
data.cash+=25*600
screen(1)
click("Купить колонку")
click("Подтвердить резерв 25.00 Рб")
assert(lastAction=="speaker")
assert(Farm.buySpeaker(data))
room.update(data)
room.update(data)
screen(1)
assert(room.speaker()==one("Name","Woofer") and #find("Name","PulseS1")==1)
click("Открыть музыку")
click("Воспроизвести")
local sound=one("Name","Riverlight1")
sound.IsLoaded=false
services.RunService.Heartbeat.fire(6)
assert(visible(one("Text","Звук не загрузился. Повтори запуск.")) and not sound.played)
sound.IsLoaded=true
click("Воспроизвести")
services.RunService.Heartbeat.fire(0.1)
assert(sound.Parent==room.speaker() and sound.played==1 and sound.Volume>0)
services.RunService.Heartbeat.fire(24)
assert(sound.played==2)
click("−")
assert(lastAction=="volume" and lastIndex==-10)
click("Повтор   •   Вкл.")
services.RunService.Heartbeat.fire(24.1)
assert(visible(one("Text","Воспроизвести")))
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
assert(not visible(one("Name","Shortcut6")) and not visible(one("Name","Shortcut7")) and not visible(one("Name","Shortcut8")))
assert(not visible(one("Name","Shortcut4")) and not visible(one("Name","Shortcut3")))
click("Controls")
assert(not visible(hud) and not visible(one("Name","Launcher")))
click("Start")
assert(lastAction=="power" and lastIndex==2)
click("×")
click("Specs")
assert(visible(find("Text","Vektor Core")[1]))
click("Pause")
assert(lastAction=="pause")
screen("pause")
assert(not visible(wallpaper) and menu.Visible)
assert(visible(preview) and preview.Size[2]<300 and preview.Position[1]>320)
local function rotate(w,h)
    gui.AbsoluteSize={X=w,Y=h}
    gui.AbsoluteSizeChanged.fire()
end
rotate(320,600)
assert(preview.Position[2]+preview.Size[2]/2<menu.Position[2])
rotate(900,400)
assert(preview.Position[1]-preview.Size[1]/2>menu.Size[1])
screen(2)
assert(not visible(hud) and not visible(one("Name","Launcher")))
rotate(320,600)
assert(not visible(hud) and not visible(one("Name","Launcher")))
assert(visible(find("Text","Vektor Core")[1]))
screen("walk")
data.layout=nil
Farm.load(data)
screen(1)
click("TechShop")
click("Install PC 02 for free")
assert(lastAction=="install" and Farm.available(data)==0)
assert(Farm.install(data))
screen(1)
click("Manage PC 02")
click("Start")
assert(lastAction=="power" and lastIndex==2)

click("×")
click("Settings")
click("Theme   •   Light")
assert(lastAction=="theme")
local secondStation=one("Name","PC02")
local oldSpeaker=one("Name","PulseS1")
room.update(Farm.new())
assert(secondStation.destroyed and not room.near(player,2))

assert(oldSpeaker.destroyed and not room.speaker())
data=Farm.new()
screen("walk")
assert(sound.destroyed and #find("ClassName","Sound")==7)
