-- Подмена границ Roblox. Серверный код вызывается без изменений.
local function signal()
    return {Connect=function(self,callback) self.fire=callback end}
end
local Players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {} end}
local heartbeat=signal()
local event={OnServerEvent=signal(),FireClient=function(_,p,data,status,screen,spawn,token,emitter,left,receipt,wet,gameTime,sent)
    assert(type(sent)=="number" and gameTime>=data.seconds and gameTime<data.seconds+1)
    p.updates=(p.updates or 0)+1
    p.receipt=receipt
    p.resetToken=token
    p.emitter=emitter
    p.data=data
    p.status=status
    p.screen=screen
end}
local function copy(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in t do out[k]=copy(v) end
    return out
end
local db={}
local fail=false
local store={UpdateAsync=function(_,key,fn)
    if fail then error("offline") end
    local v=fn(db[key])
    if v then db[key]=v end
    return v
end}
local function identity(_,x) return copy(x) end
local services={
    Players=Players,
    HttpService={GenerateGUID=function() return "alpha-test" end,JSONEncode=identity,JSONDecode=identity},
    DataStoreService={GetDataStore=function() return store end},
    ReplicatedStorage={StoreCatalog=StoreCatalog,Route=Route,Farm=Farm,FarmEvent=event},
    RunService={Heartbeat=heartbeat,IsStudio=function() return false end}
}
local game={GameId=1,GetService=function(_,key) return services[key] end,BindToClose=function(self,fn) self.close=fn end}
local stations={}
local shelves={}
local room={new=function(slot,interact,unpackItem,farm)
    assert(farm==Farm)
    stations[slot]=interact
    shelves[slot]=unpackItem
    return {transportStep=function(p,t) p.transit=t end, swimming=function(p) return p.wet==true end,
        rescue=function(p) p.rescued=true; p.wet=false; return true end,atTerminal=function(p,id) return not p.far and p.kiosk==id end,apartment={
        near=function(p,id) return not p.far and (id=="door" or id=="alarm" or id=="sleep" or p.zone==id) end,
        step=function() end,audible=function() end,
        toggle=function(p,id)
            p.toggled=true
            if id=="bedroom" then
                p.data.city.lights.bedroom=not p.data.city.lights.bedroom
                return true
            end
        end,
        rest=function(p,state) p.sleeping=state end,
    },ride=function(p,t) p.tripTime=t; p.seated=true end,unseat=function(p) p.seated=false; p.root.Anchored=false end,
        within=function(p,i) return i==p.station and not p.far end,arrive=function(p,i) p.station=i end,spawn={Position=slot},model={Destroy=function() end},speaker=function() return nil end,update=function() end,
        home=function(p) p.far=false; p.outside=false; p.recovered=true end,
        outside=function(p) return p.outside end,
        nearBox=function(p,sku) return not p.far and p.data.boxes[sku] end,
        near=function(p,id) return not p.far and p.data.pcs[id]~=nil end}
end}
local script={Parent={Room=room,StoreService=StoreService}}
local require=function(x) return x end
local task={spawn=function(fn,...) fn(...) end,wait=function() error("unexpected wait") end}
local clock=100
local workspace={GetServerTimeNow=function() return clock end}
local os={clock=function() return clock end,time=function() return clock end}
-- SERVER_SOURCE

local function joinTest(id)
    local p={UserId=id,CharacterAdded=signal(),LoadCharacterAsync=function() end,
        Kick=function(self) self.kicked=true end}
    p.root={Anchored=false}
    p.Character={FindFirstChild=function() return p.root end}
    Players.PlayerAdded.fire(p)
    return p
end
local function cmd(p,action,i,sku)
    clock+=0.1
    event.OnServerEvent.fire(p,action,i or 1,sku)
end
local a,b,c,d=joinTest(1),joinTest(2),joinTest(3),joinTest(4)
assert(a.RespawnLocation.Position==1 and d.RespawnLocation.Position==4)
assert(joinTest(5).kicked)
cmd(a,"ready")
cmd(a,"power")
assert(not a.data.pcs[1].on and a.status=="saved")
cmd(a,"begin")
cmd(b,"begin")
cmd(a,"power")
assert(a.screen=="walk" and not a.data.pcs[1].on)
stations[1](b,1)
assert(b.screen=="walk")
stations[1](a,2)
assert(a.screen=="walk")
stations[1](a,1)
assert(a.screen==1)
cmd(a,"power")
assert(a.data.pcs[1].on)
cmd(a,"pause")
assert(a.screen=="pause" and a.root.Anchored and not a.emitter)
cmd(a,"mode")
cmd(a,"begin")
stations[1](a,1)
heartbeat.fire(301)
assert(a.data.seconds==0 and a.data.cash==24000 and a.data.stock==0 and a.data.pcs[1].heat==25)
assert(a.data.pcs[1].age==0 and not a.data.pcs[1].turbo and b.data.seconds==301)
cmd(a,"resume")
assert(a.root.Anchored and a.screen==1 and not a.emitter)
heartbeat.fire(0.7)
assert(a.data.seconds==0)
heartbeat.fire(0.4)
assert(a.data.seconds==1 and a.data.stock==2 and b.data.stock==0)
cmd(a,"power",99)
cmd(a,{},1)
heartbeat.fire(59)
assert(a.data.stock==120 and a.data.cash==40*600 and a.data.due==2*600)
a.far=true
cmd(a,"sell")
assert(a.screen=="walk" and a.data.stock==120)
a.far=false
stations[1](a,1)
cmd(a,"pause")
a.far=true
cmd(a,"resume")
assert(a.screen=="walk" and not a.root.Anchored)
a.far=false
stations[1](a,1)
cmd(a,"sell")
cmd(a,"pause")
heartbeat.fire(600)
assert(a.data.seconds==60 and a.data.cash==47.5*600)
Players.PlayerRemoving.fire(a)
assert(db["1"].owner=="")
clock+=86400
local again=joinTest(1)
cmd(again,"ready")
assert(again.RespawnLocation.Position==1 and again.data.cash==47.5*600 and again.data.seconds==60)
cmd(again,"begin")
cmd(again,"buy")
assert(#again.data.pcs==1)
stations[1](again,1)
assert(again.root.Anchored)
cmd(again,"buy")
assert(#again.data.pcs==1 and again.data.cash==47.5*600)
again.data.cash=220*600
cmd(again,"buy",{})
cmd(again,"buy","free")
cmd(again,"buy","chairchairchairchair")
assert(again.data.held==0)
for _,sku in {"pc","desk","chair","monitor","keyboard","mouse"} do cmd(again,"buy",sku) end
cmd(again,"buy","pc")
assert(#again.data.pcs==1 and Farm.available(again.data)==0 and again.data.boxes.pc)
shelves[1](again,"desk")
assert(not again.data.gear.desk)
cmd(again,"close")
shelves[1](b,"desk")
assert(not again.data.gear.desk and not b.data.gear.desk)
cmd(again,"unpack","desk")
assert(not again.data.gear.desk)
again.far=true
shelves[1](again,"desk")
again.far=false
assert(not again.data.gear.desk)
shelves[1](again,"pc")
assert(again.data.boxes.pc and not again.data.pcs[2])
cmd(again,"pause")
shelves[1](again,"desk")
assert(not again.data.gear.desk)
cmd(again,"resume")
shelves[1](again,"desk")
shelves[1](again,"pc")
shelves[1](again,"pc")
assert(#again.data.pcs==2 and again.data.gear.desk)
stations[1](again,2)
assert(again.screen=="walk")
local former=shelves[1]
Players.PlayerRemoving.fire(again)
again=joinTest(1)
cmd(again,"begin")
assert(again.data.boxes.mouse and again.data.gear.desk and #again.data.pcs==2)
former(again,"chair")
assert(not again.data.gear.chair)
for _,sku in {"chair","monitor","keyboard","mouse"} do shelves[1](again,sku) end
assert(Farm.ready(again.data,2) and not next(again.data.boxes))
stations[1](again,1)
cmd(again,"mode",2)
assert(again.data.pcs[2].turbo)
cmd(again,"close")
assert(not again.root.Anchored)
stations[1](again,2)
assert(again.screen==2)
again.data.stock=42
cmd(again,"sell",2)
assert(again.data.stock==42)
cmd(again,"buy","speaker")
assert(Farm.available(again.data)==0)
cmd(again,"power",1)
assert(again.data.pcs[1].on)
cmd(again,"power",2)
assert(again.data.pcs[2].on)
cmd(again,"pause")
heartbeat.fire(120)
assert(again.data.seconds==60 and again.data.pcs[2].age==0)
cmd(again,"resume")
heartbeat.fire(1)
assert(again.data.pcs[2].age==1)
local owed=again.data.due
assert(owed>0 and again.data.held==220*600)
Players.PlayerRemoving.fire(again)
again=joinTest(1)
cmd(again,"begin")
assert(again.data.held==220*600 and again.data.due==owed and #again.data.pcs==2)
stations[1](again,1)
local after=again.data.cash+Farm.settlement(again.data)
cmd(again,"sell")
assert(again.data.cash==after and again.data.held==0 and again.data.due==0)
cmd(again,"sell")
assert(again.data.cash==after)

-- Покупка, установка и ремонт привязаны к активному месту и состоянию конкретного ПК.
again.data.cash=400*600
cmd(again,"buy","cpu1")
cmd(again,"buy","psu2")
cmd(again,"buy","gpu2")
cmd(again,"stop",1)
cmd(again,"fit",1,"cpu1")
assert(not again.data.pcs[1].parts.cpu and again.data.boxes.cpu1)
cmd(again,"close")
for _,id in {"cpu1","psu2","gpu2"} do shelves[1](again,id) end
cmd(again,"fit",1,"cpu1")
assert(not again.data.pcs[1].parts.cpu)
stations[1](again,2)
cmd(again,"fit",1,"cpu1")
cmd(again,"buy","speaker")
assert(not again.data.pcs[1].parts.cpu and not again.data.boxes.speaker)
cmd(again,"close")
stations[1](again,1)
cmd(again,"fit",1,"gpu2")
cmd(again,"fit",2,"cpu1")
cmd(again,"fit",1,{})
cmd(again,"fit",99,"cpu1")
cmd(again,"fit","1","cpu1")
assert(not again.data.pcs[1].parts.gpu and not again.data.pcs[2].parts.cpu)
cmd(again,"fit",1,"cpu1")
cmd(again,"fit",1,"psu2")
cmd(again,"fit",1,"gpu2")
assert(again.data.pcs[1].parts.gpu=="gpu2" and again.data.pcs[1].parts.cpu=="cpu1")
cmd(again,"fit",1,"psu")
assert(again.data.pcs[1].parts.psu=="psu2")
cmd(again,"power",1)
cmd(again,"fit",1,"gpu")
assert(again.data.pcs[1].parts.gpu=="gpu2")
again.data.pcs[1].fault="fan"
cmd(again,"repair",1)
assert(again.data.pcs[1].fault=="fan")
cmd(again,"stop",1)
cmd(again,"repair",1)
assert(again.data.pcs[1].fault=="")
cmd(again,"pause")
cmd(again,"fit",1,"gpu")
assert(again.data.pcs[1].parts.gpu=="gpu2")
Players.PlayerRemoving.fire(again)
again=joinTest(1)
cmd(again,"begin")
assert(again.data.pcs[1].parts.gpu=="gpu2" and again.data.parts.gpu2)
stations[1](again,1)
cmd(again,"fit",1,"gpu")
assert(not again.data.pcs[1].parts.gpu and again.data.parts.gpu2)
Players.PlayerRemoving.fire(c)
local second=joinTest(1)
assert(second.kicked)
Players.PlayerRemoving.fire(second)
fail=true
local bad=joinTest(7)
assert(bad.kicked and db["7"]==nil)
Players.PlayerRemoving.fire(bad)
fail=false
local previous=Farm.new()
previous.layout=nil
previous.pcs[2]=table.clone(previous.pcs[1])
db["8"]={owner="",expires=0,data=previous}
local owner=joinTest(8)
cmd(owner,"begin")
assert(#owner.data.pcs==1 and owner.data.reserve)
stations[3](owner,1)
cmd(owner,"install")
assert(#owner.data.pcs==2 and owner.data.cash==24000)
Players.PlayerRemoving.fire(owner)
owner=joinTest(8)
cmd(owner,"begin")
assert(#owner.data.pcs==2 and owner.data.reserve==nil)
cmd(owner,"buy","speaker")
assert(not owner.data.boxes.speaker)
stations[3](owner,2)
cmd(owner,"buy","speaker")
assert(not owner.data.boxes.speaker)
cmd(owner,"close")
stations[3](owner,1)
cmd(owner,"buy","speaker")
cmd(owner,"buy","speaker")
assert(owner.data.boxes.speaker and not owner.data.speaker and owner.data.held==25*600)
cmd(owner,"close")
shelves[3](owner,"speaker")
assert(owner.data.speaker and not owner.data.boxes.speaker)
stations[3](owner,1)
cmd(owner,"volume",-10)
cmd(owner,"volume",900)
assert(owner.data.volume==70)
cmd(owner,"stop")
cmd(owner,"stop")
assert(not owner.data.pcs[1].on)
cmd(owner,"close")
cmd(owner,"theme")
cmd(owner,"hints")
cmd(owner,"newGame","bad")
assert(#owner.data.pcs==2)
cmd(owner,"pause")
cmd(owner,"askReset")
local code=owner.resetToken
assert(code and owner.screen=="pause")
cmd(owner,"cancel")
cmd(owner,"newGame",code)
assert(#owner.data.pcs==2 and not owner.resetToken)
cmd(owner,"askReset")
clock+=46
cmd(owner,"newGame",owner.resetToken)
assert(#owner.data.pcs==2 and not owner.resetToken)
cmd(owner,"askReset")
cmd(owner,"newGame","wrong")
assert(#owner.data.pcs==2)
cmd(owner,"newGame",owner.resetToken)
assert(#owner.data.pcs==1 and owner.data.cash==24000 and owner.data.seconds==0)
assert(owner.screen=="walk" and owner.data.light and not owner.data.hints and not owner.resetToken)
assert(not owner.data.speaker and owner.data.volume==70 and owner.data.held==0)
assert(not next(owner.data.gear) and not next(owner.data.boxes) and not next(owner.data.parts))
assert(#db["8"].data.pcs==1 and #again.data.pcs==2)
heartbeat.fire(2)
cmd(owner,"newGame",code)
assert(owner.data.seconds==2)
owner.outside=true
owner.recovered=false
heartbeat.fire(0.1)
assert(owner.recovered and not owner.root.Anchored)
clock+=2
owner.far=true
stations[3](owner,"sleep")
assert(owner.screen=="walk")
owner.far=false
stations[3](owner,"door")
assert(owner.toggled and owner.screen=="walk")
owner.zone="bedroom"
local sent=owner.updates
stations[3](owner,"bedroom")
assert(owner.updates==sent+1 and not owner.data.city.lights.bedroom)
cmd(owner,"ecoView")
assert(owner.data.ecoView)
stations[3](owner,"alarm")
assert(owner.data.alarm==10)
for _=1,5 do stations[3](owner,"alarm") end
assert(owner.data.alarm==7)
owner.data.pcs[1].on=true
local snapshot=copy(owner.data)
local skip=(420-Route.minutes(snapshot.seconds,snapshot.clockShift))%1440
for _=1,skip do Farm.tick(snapshot) end
stations[3](owner,"sleep")
assert(owner.sleeping and owner.screen=="sleep" and owner.root.Anchored)
local atBed=owner.data.seconds
heartbeat.fire(2)
local pausedAt=owner.data.seconds
cmd(owner,"pause")
stations[3](owner,"bedroom")
assert(not owner.data.city.lights.bedroom)
heartbeat.fire(8)
assert(owner.sleeping and owner.screen=="pause" and owner.data.seconds==pausedAt and pausedAt>atBed)
cmd(owner,"resume")
assert(owner.screen=="sleep")
heartbeat.fire(4)
assert(not owner.sleeping and not owner.root.Anchored and owner.screen=="walk")
assert(not owner.data.city.lights.bedroom)
owner.zone=nil
assert(owner.data.seconds==snapshot.seconds and Route.minutes(snapshot.seconds,owner.data.clockShift)==420)
assert(owner.data.stock>0 and owner.data.stock==snapshot.stock and owner.data.rent==snapshot.rent)
assert(owner.data.report.minutes==skip and owner.data.report.stock==snapshot.stock)
assert(owner.data.report.trip1>=0 and owner.data.report.trip2==-1 and Farm.valid(owner.data))
cmd(owner,"paper",3)
cmd(owner,"paper",8)
assert(owner.data.paper==3)
assert(owner.data.due==snapshot.due and owner.data.cash==snapshot.cash and owner.data.pcs[1].trip)
stations[3](owner,"board")
assert(owner.screen=="walk")
owner.data.seconds=1
owner.station=nil
stations[3](owner,"quay")
stations[3](owner,"ride")
assert(owner.screen=="walk" and not owner.station)
owner.station=1
owner.recovered=false
stations[3](owner,"return")
assert(not owner.recovered and owner.screen=="walk")
stations[3](owner,"board")
assert(owner.screen=="ride" and owner.root.Anchored)
heartbeat.fire(2)
assert(owner.screen=="ride" and owner.data.seconds==3 and owner.seated and owner.tripTime>=3)
owner.data.seconds=32
cmd(owner,"exit")
assert(owner.screen=="ride")
owner.data.seconds=58
cmd(owner,"exit")
assert(owner.screen=="walk" and owner.station==2 and not owner.seated)
stations[3](owner,"board")
cmd(owner,"pause")
cmd(owner,"resume")
assert(owner.screen=="ride")
cmd(owner,"close")
assert(owner.screen=="ride" and not owner.recovered)
cmd(owner,"exit")
assert(owner.screen=="walk" and not owner.root.Anchored)
cmd(owner,"order",{ram1=2})
assert(not owner.data.boxes.ram1)
stations[3](owner,1)
cmd(owner,"order",{ram1=2})
assert(owner.data.boxes.ram1==2 and owner.data.held==36*600)
cmd(owner,"close")
shelves[3](owner,"ram1")
assert(owner.data.parts.ram1==2 and not owner.data.boxes.ram1)
clock+=2
cmd(owner,"assemble",1)
assert(not owner.data.pcs[1].parts.ram)
stations[3](owner,1)
cmd(owner,"assemble",1)
assert(owner.data.pcs[1].parts.ram=="ram1")
cmd(owner,"close")
local idle=copy(owner.data)
stations[3](owner,"sleep")
heartbeat.fire(1)
cmd(owner,"close")
assert(owner.screen=="walk" and idle.seconds<owner.data.seconds and idle.seconds+1440>owner.data.seconds)
assert(idle.stock==owner.data.stock and idle.due==owner.data.due and idle.rent==owner.data.rent)
owner.station,owner.data.seconds=1,1
stations[3](owner,"board")
assert(owner.screen=="ride" and owner.root.Anchored)
cmd(owner,"exit")
clock+=2
owner.data.cash=60000
owner.kiosk="market"
owner.far=true
stations[3](owner,"market")
assert(owner.screen=="walk")
owner.far=false
stations[3](owner,"market")
assert(owner.screen=="market" and owner.root.Anchored)
local running=owner.data.pcs[1].on
cmd(owner,"power",1)
assert(owner.data.pcs[1].on==running)
cmd(owner,"pause")
cmd(owner,"resume")
assert(owner.screen=="market")
cmd(owner,"order",{ram1=1})
assert(owner.data.boxes.ram1==1)
cmd(owner,"close")
owner.kiosk="civic"
stations[3](owner,"civic")
assert(owner.screen=="civic" and owner.root.Anchored)
cmd(owner,"order",{ram1=2})
assert(owner.data.boxes.ram1==1)
cmd(owner,"close")
assert(owner.screen=="walk" and not owner.root.Anchored)
game.close()
assert(db["1"].owner=="" and db["2"].owner=="" and db["4"].owner=="")

-- Одна касса, одна проверенная цена. Копии запроса также после перезахода.
local buyer=joinTest(51)
local stranger=joinTest(52)
cmd(buyer,"begin")
cmd(stranger,"begin")
local function sendOrder(packet)
    buyer.receipt=nil
    cmd(buyer,"city",packet)
    return buyer.receipt and buyer.receipt.code
end
local sale={requestId=1,storeId="grocery",itemId="pastry",count=1,action="buy"}
assert(sendOrder(sale)=="distance")
stranger.kiosk="grocery"
buyer.kiosk="grocery"
stations[1](stranger,"grocery")
assert(stranger.screen=="walk")
stations[1](buyer,"grocery")
assert(buyer.screen=="grocery")
cmd(buyer,"pause")
assert(sendOrder(sale)=="paused")
cmd(buyer,"resume")
assert(buyer.screen=="grocery")
for _,bad in {-1,0,1.5,2,1e9,0/0,1/0} do
    local packet=table.clone(sale)
    packet.count=bad
    assert(sendOrder(packet)=="invalid")
end
local fake=table.clone(sale)
fake.price=0
assert(sendOrder(fake)=="invalid")
fake.price=nil
fake.storeId="toys"
assert(sendOrder(fake)=="invalid")
cmd(buyer,"buy","desk")
assert(buyer.data.held==0 and not next(buyer.data.city.inventory))
buyer.data.cash=600
assert(sendOrder(sale)=="funds" and buyer.data.held==0)
buyer.data.cash=24000
buyer.far=true
assert(sendOrder(sale)=="distance" and buyer.screen=="walk" and not buyer.root.Anchored)
buyer.far=false
stations[1](buyer,"grocery")
assert(sendOrder(sale)=="ok" and buyer.data.held==1800)
assert(sendOrder(sale)=="repeat" and buyer.data.held==1800)
clock+=50
heartbeat.fire(1)
assert(sendOrder(sale)=="repeat")
Players.PlayerRemoving.fire(buyer)
local neighbour=joinTest(53)
buyer=joinTest(51)
cmd(buyer,"begin")
assert(buyer.RespawnLocation.Position==3 and buyer.data.held==1800)
buyer.kiosk="grocery"
stations[3](buyer,"grocery")
assert(sendOrder(sale)=="repeat")
cmd(buyer,"close")
local function zoneAction(zone,action)
    buyer.zone=zone
    stations[3](buyer,zone)
    assert(buyer.screen==zone)
    local result=sendOrder({storeId=zone,action=action,itemId="pastry",requestId=buyer.data.city.sequence+1,count=1})
    cmd(buyer,"close")
    return result
end
assert(zoneAction("fridgeStore","store")=="ok")
assert(zoneAction("cooking","cook")=="ok")
heartbeat.fire(9)
cmd(buyer,"pause")
local frozen=buyer.data.seconds
heartbeat.fire(45)
assert(buyer.screen=="pause" and buyer.data.seconds==frozen and buyer.data.city.food.pastry=="oven")
cmd(buyer,"resume")
assert(zoneAction("cooking","cook")=="stage")
heartbeat.fire(22)
assert(zoneAction("tableFood","serve")=="ok" and buyer.data.city.food.pastry=="table")
cmd(buyer,"shore")
assert(not buyer.rescued)
buyer.wet=true
cmd(buyer,"shore")
assert(buyer.rescued and buyer.screen=="walk" and not buyer.root.Anchored)
-- Персонаж умирает во время поездки или у кассы. Обработчик сервера снимает режим до рестарта.
do
    local waited,reloaded,died=0,0,nil
    local saveWait=task.wait
    task.wait=function(sec) waited+=sec end
    local human={Died={Once=function(_,callback) died=callback end}}
    buyer.Character.WaitForChild=function(_,key) return if key=="Humanoid" then human else buyer.root end
    buyer.LoadCharacterAsync=function(self) reloaded+=1; self.CharacterAdded.fire(self.Character) end
    buyer.CharacterAdded.fire(buyer.Character)
    buyer.station,buyer.data.seconds=1,1
    stations[3](buyer,"board")
    assert(buyer.screen=="ride" and buyer.root.Anchored)
    died()
    assert(reloaded==1 and waited==3 and buyer.screen=="walk" and not buyer.root.Anchored and not buyer.seated)
    stations[3](buyer,"grocery")
    assert(buyer.screen=="grocery")
    died()
    assert(reloaded==2 and buyer.screen=="walk" and not buyer.root.Anchored)
    task.wait=saveWait
end
cmd(buyer,"pause")
cmd(buyer,"askReset")
cmd(buyer,"newGame",buyer.resetToken)
assert(not next(buyer.data.city.inventory) and buyer.data.city.sequence==4 and buyer.data.held==0)
game.close()
assert(db["51"].owner=="" and db["53"].owner=="")

-- Полный круг настоящего обработчика Server с подменённой комнатой.
-- На каждой остановке пробуем чужую платформу, езду, паузу в пути и высадку.
local guest=joinTest(71)
cmd(guest,"begin")
local errand={storeId="pause",itemId="evening",action="quest",requestId=1,count=1}
cmd(guest,"city",errand)
assert(guest.data.city.quest=="off")
cmd(guest,"pause")
local before=copy(guest.data)
cmd(guest,"city",errand)
cmd(guest,"city",errand)
heartbeat.fire(41)
assert(guest.screen=="pause" and guest.data.city.quest=="visit" and not guest.data.city.paused)
for _,key in {"seconds","cash","due","rent","stock","held"} do assert(guest.data[key]==before[key],key) end
cmd(guest,"resume")
heartbeat.fire(1)
local period=Route.dwell+Route.travel
for i,name in Route.stations do
    local nextId=i%#Route.stations+1
    guest.station=nextId
    stations[1](guest,"board")
    assert(guest.screen=="walk")
    guest.station=i
    stations[1](guest,"board")
    assert(guest.screen=="ride" and guest.seated and guest.root.Anchored,name)
    heartbeat.fire(34)
    cmd(guest,"exit")
    assert(guest.screen=="ride")
    local freeze=guest.tripTime
    cmd(guest,"pause")
    heartbeat.fire(4)
    assert(guest.screen=="pause" and guest.tripTime==freeze and guest.transit==freeze)
    cmd(guest,"resume")
    assert(guest.screen=="ride" and guest.tripTime==freeze)
    heartbeat.fire(period-34)
    cmd(guest,"exit")
    assert(guest.screen=="walk" and guest.station==nextId and not guest.seated and not guest.root.Anchored)
    assert(guest.data.seconds==i*period+1)
end
stations[1](guest,"board")
heartbeat.fire(39)
cmd(guest,"pause")
local savedSeconds=guest.data.seconds
Players.PlayerRemoving.fire(guest)
assert(not guest.seated and not guest.root.Anchored)
local first=joinTest(73)
local returned=joinTest(71)
assert(returned.RespawnLocation.Position==2 and returned.transit==savedSeconds)
cmd(returned,"begin")
assert(returned.screen=="walk" and not returned.root.Anchored and not returned.seated)
game.close()
