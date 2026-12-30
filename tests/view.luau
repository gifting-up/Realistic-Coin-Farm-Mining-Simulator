-- Имитация объектов сцены и событий. Реальный рендер и поведение камеры проверяются в Studio.
local function signal()
    return {Connect=function(self,callback) self.fire=callback end}
end
local vector={}
local function v(x,y,z)
    return setmetatable({x=x,y=y,z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},vector)
end
vector.__add=function(a,b) return v(a.x+b.x,a.y+b.y,a.z+b.z) end
vector.__sub=function(a,b) return v(a.x-b.x,a.y-b.y,a.z-b.z) end
local Vector3={new=v}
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
local items={}
local previewCopy
local Instance={new=function(class,parent)
    local obj={ClassName=class,Parent=parent,Triggered=signal(),Activated=signal(),Visible=true,
        Clone=function(self)
            previewCopy={source=self,Destroy=function(self) self.destroyed=true end}
            return previewCopy
        end,
        AbsoluteSize={X=360,Y=760},GetChildren=function() return {} end,
        GetPropertyChangedSignal=function(self,name)
            self[name.."Changed"]=self[name.."Changed"] or signal()
            return self[name.."Changed"]
        end}
    table.insert(items,obj)
    return obj
end}
local CFrame={lookAt=table.pack}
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
-- ROOM_SOURCE
local data=Farm.new()
local opened
local room=Room.new(1,function(_,id) opened=id end)
room.update(data)
assert(#find("Name","GarageDoor")==1 and #find("Name","Shelf")==1)
assert(#find("Name","PC02")==0 and #find("Name","Case")==1)
assert(#find("Name","Monitor")==1 and #find("ClassName","ProximityPrompt")==1)
local root={Position=v(-4,3,-6)}
local player={Character={FindFirstChild=function() return root end},LocaleId="ru",WaitForChild=function() return {} end}
assert(room.near(player,1) and not room.near(player,"shop") and not room.near(player,2))
one("ObjectText","PC 01  •  MAIN").Triggered.fire(player)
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
local shared={WaitForChild=function(_,key) return if key=="Farm" then Farm else event end}
local services={StarterGui={SetCoreGuiEnabled=function(self,k,v) self[k]=v end},GuiService={},Players={LocalPlayer=player},ReplicatedStorage=shared,UserInputService=input,ProximityPromptService=prompts}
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
local function screen(id) event.OnClientEvent.fire(data,"saved",id,nil,if id=="pause" then room.model else nil) end
local wallpaper=one("Name","Wallpaper")
local menu=one("Name","SideMenu")
local hud=one("Name","Balance")
assert(workspace.CurrentCamera.CameraType=="Scriptable" and workspace.CurrentCamera.CFrame~="start")
assert(menu.Visible and menu.BackgroundTransparency==0 and menu.AnchorPoint[1]==0)
assert(not visible(wallpaper) and not hud.Visible)
click("Как играть")
click("Назад")
click("Войти в мастерскую")
assert(lastAction=="begin")
screen("walk")
assert(workspace.CurrentCamera.CFrame=="start")
assert(prompts.Enabled and services.GuiService.TouchControlsEnabled)
assert(hud.Visible and hud.AnchorPoint[1]==1 and hud.BackgroundTransparency==1 and hud.Position[1]==1 and hud.Position[3]==0)
click("Ⅱ  Пауза")
assert(lastAction=="pause")
screen("pause")
assert(workspace.CurrentCamera.CameraType=="Scriptable" and menu.Visible)
local preview=one("Name","WorkshopPreview")
assert(visible(preview) and preview.BackgroundTransparency==0 and preview.Size[1]<360)
assert(visible(one("Name","PauseBackdrop")) and not visible(wallpaper))
assert(previewCopy.source==room.model and previewCopy.Parent==preview)
assert(preview.CurrentCamera.CFrame=="start" and preview.CurrentCamera.FieldOfView==70)
click("Продолжить")
assert(lastAction=="resume")
screen("walk")
assert(workspace.CurrentCamera.CameraType=="Custom" and previewCopy.destroyed and not visible(preview))
screen(1)
assert(not prompts.Enabled and not services.GuiService.TouchControlsEnabled)
assert(visible(wallpaper) and wallpaper.BackgroundTransparency==0)
assert(wallpaper.Size[1]==1 and wallpaper.Size[2]==1)
assert(one("Name","Taskbar").Position[3]==1)
assert(one("Name","Shortcut1").Size[1]==88)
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
assert(visible(one("Text","4 GB")))
click("—")
assert(not visible(one("Name","Program")))
one("Name","RunningApp").Activated.fire()
assert(visible(one("Name","Program")))
click("Пауза")
screen("pause")
assert(not visible(one("Name","Program")))
screen(1)
assert(visible(one("Text","Vektor Mini   •   PC 01")))
click("×")
click("TechShop")
assert(visible(one("Text","Для покупки не хватает 180.00 Рб")))
click("Открыть кошелёк")
assert(visible(one("Text","Нет монет для продажи")))
assert(not one("Text","Нет монет для продажи").Interactable)
assert(visible(one("Text","Прибыль фермы")))
data.pcs[1].on=true
screen(1)
assert(visible(one("Text","+8.00 Рб/мин")))
assert(visible(one("Text","2.00 Рб/мин")))
data.pcs[1].on=false
data.stock=120
screen(1)
click("Продать всё   •   10.00 Рб")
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
assert(#find("Text","Подтвердить списание 220 Рб")==0)
click("Купить ПК 02")
click("Подтвердить списание 220 Рб")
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
click("Управлять ПК 02")
click("Запустить")
assert(lastAction=="power" and lastIndex==2)
click("ПК 02 → ПК 01")
click("Запустить")
assert(lastIndex==1)
click("Выйти")
assert(lastAction=="close")
local gui=one("Name","FarmOS")
gui.AbsoluteSize={X=640,Y=300}
data.lang="en"
screen(2)
assert(not visible(one("Name","Shortcut4")) and not visible(one("Name","Shortcut3")))
click("Controls")
assert(not visible(hud) and not visible(one("Name","Launcher")))
click("Start")
assert(lastAction=="power" and lastIndex==2)
click("×")
click("Specs")
assert(visible(one("Text","Vektor Core   •   PC 02")))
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
assert(visible(hud) and visible(one("Name","Launcher")))
rotate(320,600)
assert(visible(hud) and not visible(one("Name","Launcher")))
assert(visible(one("Text","Vektor Core   •   PC 02")))
screen("walk")
data.layout=nil
Farm.load(data)
screen(1)
click("TechShop")
click("Install PC 02 for free")
assert(lastAction=="install" and data.cash==0)
assert(Farm.install(data))
screen(1)
click("Manage PC 02")
click("Start")
assert(lastAction=="power" and lastIndex==2)
