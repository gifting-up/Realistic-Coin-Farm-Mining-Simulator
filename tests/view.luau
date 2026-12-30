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
local workspace={CurrentCamera={CameraType="Custom"}}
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
assert(#find("Name","Monitor")==1 and #find("ClassName","ProximityPrompt")==2)
local root={Position=v(-4,3,-6)}
local player={Character={FindFirstChild=function() return root end},LocaleId="ru",WaitForChild=function() return {} end}
assert(room.near(player,1) and not room.near(player,"shop") and not room.near(player,2))
one("ObjectText","PC 01").Triggered.fire(player)
assert(opened==1)
one("ActionText","TechShop").Triggered.fire(player)
assert(opened=="shop")
local input={InputBegan=signal()}
local prompts={}
local event={OnClientEvent=signal()}
local lastAction,lastIndex
function event:FireServer(action,index)
    lastAction,lastIndex=action,index
    if action=="ready" then self.OnClientEvent.fire(data,"saved","menu") end
end
local shared={WaitForChild=function(_,key) return if key=="Farm" then Farm else event end}
local services={Players={LocalPlayer=player},ReplicatedStorage=shared,UserInputService=input,ProximityPromptService=prompts}
local game={GetService=function(_,key) return services[key] end}
local require=function(obj) return obj end
local task={wait=function() end}
-- CLIENT_SOURCE
local function click(label)
    local hit=find("Text",label,true)[1]
    assert(hit,label)
    local current=hit
    while current do
        assert(current.Visible~=false,label)
        current=current.Parent
    end
    hit.Activated.fire()
end
local function screen(id) event.OnClientEvent.fire(data,"saved",id) end
click("Как играть")
click("Назад")
click("Войти в мастерскую")
assert(lastAction=="begin")
screen("walk")
assert(prompts.Enabled)
click("Ⅱ  Пауза")
assert(lastAction=="pause")
screen("pause")
assert(workspace.CurrentCamera.CameraType=="Scriptable")
click("Продолжить")
assert(lastAction=="resume")
screen(1)
assert(workspace.CurrentCamera.CameraType=="Custom")
assert(not prompts.Enabled)
click("Параметры")
assert(one("Text","Vektor M1").Parent.Visible)
click("Кошелёк")
click("Продать всё   •   0.00 Рб")
assert(lastAction=="sell" and lastIndex==1)
click("Управление")
click("Запустить")
assert(lastAction=="power" and lastIndex==1)
data.cash=204000
screen("shop")
click("Купить ПК 02")
assert(lastAction~="buy")
click("Подтвердить списание 340 Рб")
assert(lastAction=="buy")
assert(Farm.purchase(data))
room.update(data)
room.update(data)
assert(#find("Name","PC02")==1 and #find("Name","Case")==2 and #find("Name","Monitor")==2)
assert(#find("ClassName","ProximityPrompt")==3)
one("ClassName","ScreenGui").AbsoluteSize={X=640,Y=300}
data.lang="en"
screen(2)
click("Start")
assert(lastAction=="power" and lastIndex==2)
click("Wallet")
click("Sell all   •   0.00 Rb")
assert(lastAction=="sell" and lastIndex==2)
