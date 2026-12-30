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
local Color3={fromRGB=table.pack}
local function enum() return setmetatable({},{__index=function(_,key) return key end}) end
local Enum=setmetatable({},{__index=enum})
local items={}
local Instance={new=function(class,parent)
    local obj={ClassName=class,Parent=parent,Triggered=signal(),Activated=signal(),Visible=true,
        AbsoluteSize={X=360,Y=760},GetChildren=function() return {} end,
        GetPropertyChangedSignal=function() return signal() end}
    table.insert(items,obj)
    return obj
end}
local CFrame={lookAt=table.pack}
local workspace={CurrentCamera={CameraType="Custom",CFrame="start"}}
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
assert(#find("Name","RAM")==3)
local input={InputBegan=signal()}
local prompts={}
local event={OnClientEvent=signal()}
local lastAction,lastIndex
function event:FireServer(action,index)
    lastAction,lastIndex=action,index
    if action=="ready" then self.OnClientEvent.fire(data,"saved","menu",v(0,0,3)) end
end
local shared={WaitForChild=function(_,key) return if key=="Farm" then Farm else event end}
local services={GuiService={},Players={LocalPlayer=player},ReplicatedStorage=shared,UserInputService=input,ProximityPromptService=prompts}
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
        if hit then hit.Activated.fire(); return end
    end
    error("No active button: "..label)
end
local function screen(id) event.OnClientEvent.fire(data,"saved",id) end
local wallpaper=one("Name","Wallpaper")
local menu=one("Name","SideMenu")
local hud=one("Name","Balance")
assert(workspace.CurrentCamera.CameraType=="Scriptable" and workspace.CurrentCamera.CFrame~="start")
assert(menu.Visible and menu.BackgroundTransparency>0 and menu.AnchorPoint[1]==0)
assert(not visible(wallpaper) and not hud.Visible)
click("Как играть")
click("Назад")
click("Войти в мастерскую")
assert(lastAction=="begin")
screen("walk")
assert(workspace.CurrentCamera.CFrame=="start")
assert(prompts.Enabled and services.GuiService.TouchControlsEnabled)
assert(hud.Visible and hud.AnchorPoint[1]==1 and hud.BackgroundTransparency>0)
click("Ⅱ  Пауза")
assert(lastAction=="pause")
screen("pause")
assert(workspace.CurrentCamera.CameraType=="Scriptable" and menu.Visible)
click("Продолжить")
assert(lastAction=="resume")
screen("walk")
assert(workspace.CurrentCamera.CameraType=="Custom")
screen(1)
assert(not prompts.Enabled and not services.GuiService.TouchControlsEnabled)
assert(visible(wallpaper) and wallpaper.BackgroundTransparency==0)
assert(wallpaper.Size[1]==1 and wallpaper.Size[2]==1)
click("Параметры")
assert(visible(one("Text","Vektor M1   •   PC 01")))
click("‹ Домой")
click("TechShop")
assert(visible(one("Text","Для покупки не хватает 300.00 Рб")))
click("Открыть кошелёк")
assert(visible(one("Text","Нет монет для продажи")))
data.stock=120
screen(1)
click("Продать всё   •   10.00 Рб")
assert(lastAction=="sell" and lastIndex==1)
click("‹ Домой")
click("Управление")
click("Запустить")
assert(lastAction=="power" and lastIndex==1)
data.cash=204000
screen(1)
click("‹ Домой")
click("TechShop")
click("Купить ПК 02")
assert(lastAction~="buy")
screen(1)
click("Подтвердить списание 340 Рб")
assert(lastAction=="buy")
assert(Farm.purchase(data))
room.update(data)
room.update(data)
assert(#find("Name","PC02")==1 and #find("Name","Case")==2 and #find("Name","Monitor")==2)
assert(#find("ClassName","ProximityPrompt")==2)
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
click("Start")
assert(lastAction=="power" and lastIndex==2)
click("‹ Home")
click("Specs")
assert(visible(one("Text","Vektor M1   •   PC 02")))
click("Pause")
assert(lastAction=="pause")
screen("pause")
assert(not visible(wallpaper) and menu.Visible)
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
