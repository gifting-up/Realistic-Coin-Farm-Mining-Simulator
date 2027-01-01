assert(R.canStart(false, false, 2, 3))
assert(not R.canStart(false, false, 3, 3))
assert(not R.canStart(false, true, 0, 3))
assert(R.canStart(true, true, 4, 3))
assert(R.inspection(false, false, 3, 3) == "ok")
assert(R.inspection(false, false, 4, 3) == "violation")
assert(R.inspection(false, true, 1, 3) == "violation")
assert(R.inspection(true, true, 4, 3) == "ok")
assert(R.assess(10, 10, 0, true) == "solvent")
assert(R.assess(0, 10, 0, false) == "recovery")
assert(R.assess(0, 10, 10, true) == "recovery")
assert(R.assess(0, 10, 9, true) == "report")
local workstation={"desk","pc","chair","monitor","keyboard","mouse"}
local function setup(s)
    for _,sku in workstation do
        assert(Farm.purchase(s,sku))
        assert(Farm.unpack(s,sku))
    end
    return Farm.ready(s,2)
end
local s=Farm.new()
local pc=s.pcs[1]
local function advance(n)
    for _=1,n do Farm.tick(s) end
end
local function act(key,i) Farm.command(s,key,i or 1) end
assert(s.cash==40*600 and not pc.on)
act("buy")
assert(#s.pcs==1)
act("power")
assert(Farm.net(s)==7.5)
act("mode")
assert(Farm.net(s)==10.5)
advance(60)
assert(s.stock==180 and s.cash==40*600 and s.due==4*600)
act("sell")
act("sell")
assert(s.cash==50.5*600 and s.stock==0 and s.sold)
advance(30)
assert(pc.dirty and pc.on)
act("clean")
assert(pc.dirty)
advance(6)
assert(pc.heat==80 and Farm.net(s)==3.0)
advance(10)
assert(pc.trip and pc.heat==90 and not pc.on)
local stock=s.stock
act("power")
assert(not pc.on)
act("clean")
assert(not pc.dirty and s.repaired)
advance(7)
assert(s.stock==stock and pc.heat==69)
act("power")
assert(pc.on)
advance(127)
assert(Farm.tariff(s)==70 and Farm.net(s)==0.5)
act("mode")
assert(Farm.net(s)==2.5)
advance(60)
assert(Farm.tariff(s)==20)
act("mode")
local function maintain()
    if pc.dirty then act("power"); act("clean"); act("power") end
    if Farm.tariff(s)==70 and pc.turbo or Farm.tariff(s)==20 and not pc.turbo then act("mode") end
    advance(1)
    act("sell")
end
while s.cash<(Farm.price+Farm.byId.desk.price)*600 and s.seconds<2000 do maintain() end
print("Desk + tower affordable at second",s.seconds)
assert(s.seconds==876 and s.cash>=170*600)
while s.cash<Farm.stationPrice*600 and s.seconds<2000 do maintain() end
print("Complete PC 02 station affordable at second",s.seconds)
assert(s.seconds==1226 and s.cash>=220*600)
-- Одинаковая игра с одной необязательной тратой. Время на поход считаем отдельно.
do
    local control,initial=s,pc
    for _,id in {"apple","pastry","suit"} do
        s=table.clone(control)
        pc=table.clone(initial)
        s.city,s.pcs,s.history=StoreCatalog.new(),{pc},{}
        local item=StoreCatalog.items[id]
        assert(StoreService.apply(s,item.storeId,{storeId=item.storeId,itemId=id,count=1,requestId=1,action="buy"})=="ok")
        while Farm.available(s)<Farm.stationPrice*600 and s.seconds<2000 do maintain() end
        assert(s.seconds>1226 and s.seconds<1400 and Farm.available(s)>=Farm.stationPrice*600)
        print("Extra purchase",id,"station at",s.seconds,"delay",s.seconds-1226)
    end
    s,pc=control,initial
end
local before=s.cash
act("buy")
assert(#s.pcs==1 and s.cash==before)
assert(setup(s))
assert(not Farm.purchase(s,"pc"))
assert(#s.pcs==2 and s.cash==before and Farm.available(s)==before-220*600)
act("power",2)
assert(s.pcs[2].on and s.pcs[1]~=s.pcs[2])
act("power",3)
assert(#s.pcs==2)
local other=Farm.new()
assert(other.cash==24000 and #other.pcs==1)
act("ru")
assert(s.lang=="ru" and other.lang=="")
assert(Farm.valid(s) and Farm.valid(other))
assert(not Farm.valid(nil) and not Farm.valid({}))
other.pcs[1].heat=500
assert(not Farm.valid(other))
assert(R.inspection(false,true,1,3)=="violation")
assert(s.cash==before and Farm.available(s)==before-220*600)
local resumed=table.clone(s)
resumed.pcs={table.clone(s.pcs[1]),table.clone(s.pcs[2])}
Farm.tick(resumed)
assert(resumed.seconds==s.seconds+1 and resumed.stock>s.stock)
assert(resumed.pcs[2].age==1 and s.pcs[2].age==0)
local prior=s.stock
local balance=s.cash
for _=1,100 do Farm.net(s) end
assert(s.stock==prior and s.cash==balance)

-- Старые профили с оплаченным компьютером, включая повторную загрузку до установки.
local legacy=Farm.new()
legacy.layout=nil
legacy.cash=381*600
legacy.stock=777
local spare=table.clone(legacy.pcs[1])
spare.on=true
spare.turbo=true
spare.age=215
legacy.pcs[2]=spare
assert(Farm.load(legacy) and #legacy.pcs==1 and legacy.reserve==spare)
assert(Farm.load(legacy) and legacy.reserve==spare)
assert(not Farm.purchase(legacy,"pc") and legacy.cash==381*600)
Farm.tick(legacy)
assert(Farm.net(legacy)==0 and legacy.stock==777 and spare.age==215)
assert(Farm.install(legacy) and legacy.pcs[2]==spare and legacy.cash==381*600)
assert(not Farm.install(legacy) and not Farm.purchase(legacy,"pc"))
assert(Farm.load(legacy) and legacy.reserve==nil and #legacy.pcs==2)
assert(legacy.pcs[2].on and legacy.pcs[2].turbo and Farm.net(legacy)==17.5)
local new=Farm.new()
assert(not Farm.install(new) and not Farm.purchase(new,"pc"))
new.cash=140*600-1
assert(not Farm.purchase(new,"pc"))
new.cash+=1
assert(Farm.purchase(new,"pc") and Farm.available(new)==0 and #new.pcs==1)
assert(Farm.load(new) and not Farm.unpack(new,"pc"))
assert(Farm.status(new,"pc")=="boxed" and not new.gear.desk)
new.cash+=30*600
assert(Farm.purchase(new,"desk") and Farm.unpack(new,"desk"))
assert(Farm.unpack(new,"pc") and not Farm.ready(new,2))
assert(Farm.load(new) and #new.pcs==2 and not new.gear.keyboard)
new.reserve=spare
assert(not Farm.load(new))

-- Отдельная проверка четырёх вариантов каждого комплекта, включая пик тарифа.
local farm=Farm.new()
farm.cash=220*600
assert(setup(farm))
for i,expected in {{8,11,3,1},{12,18,4.5,0.5}} do
    local node=farm.pcs[i]
    node.on=true
    for k=1,4 do
        farm.seconds=if k>2 then 240 else 0
        node.turbo=k%2==0
        assert(Farm.net(farm)==expected[k]-0.5)
    end
    node.on=false
end
farm.seconds=239
assert(Farm.remaining(farm)==1)
farm.pcs[1].on=true
farm.pcs[2].on=true
farm.pcs[1].heat=80
farm.pcs[1].dirty=true
Farm.tick(farm)
assert(farm.stock==6.5 and farm.cash==220*600 and farm.due==110 and Farm.remaining(farm)==60)
Farm.command(farm,"sell",1)
assert(farm.cash==210 and farm.stock==0)
Farm.command(farm,"sell",1)
assert(farm.cash==210)

local old04=Farm.new()
old04.light,old04.hints,old04.due,old04.held=nil,nil,nil,nil
old04.stock=120
assert(Farm.load(old04) and not old04.light and old04.hints and old04.due==0 and old04.held==0)
Farm.command(old04,"sell",1)
assert(old04.cash==50*600)
local ledger=Farm.new()
ledger.cash=230*600
assert(setup(ledger) and Farm.available(ledger)==10*600)
ledger.pcs[1].on=true
for _=1,60 do Farm.tick(ledger) end
assert(ledger.cash==230*600 and ledger.due==2*600 and ledger.stock==120)
assert(Farm.load(ledger) and Farm.settlement(ledger)==-212.5*600)
Farm.command(ledger,"sell",1)
assert(ledger.cash==17.5*600 and ledger.due==0 and ledger.held==0)
Farm.command(ledger,"sell",1)
assert(ledger.cash==17.5*600)

local upgraded=Farm.new()
upgraded.speaker,upgraded.rent,upgraded.history,upgraded.volume=nil,nil,nil,nil
upgraded.held=200
assert(Farm.load(upgraded) and upgraded.rent==0 and upgraded.held==200 and #upgraded.history==0)
Farm.tick(upgraded)
assert(upgraded.rent==0 and Farm.net(upgraded)==0)
upgraded.cash=245*600
assert(Farm.purchase(upgraded,"speaker") and not Farm.purchase(upgraded,"speaker"))
assert(not upgraded.speaker and Farm.unpack(upgraded,"speaker") and upgraded.speaker)
assert(not Farm.purchase(upgraded,"speaker") and not Farm.unpack(upgraded,"speaker"))
assert(Farm.available(upgraded)==Farm.stationPrice*600-200)
upgraded.cash+=200
assert(setup(upgraded) and Farm.available(upgraded)==0)
upgraded.pcs[1].on=true
upgraded.pcs[2].on=true
for _=1,60 do Farm.tick(upgraded) end
assert(upgraded.rent==300 and upgraded.due==3000 and Farm.net(upgraded)==19.5)
assert(Farm.load(upgraded) and upgraded.rent==300 and upgraded.speaker)
Farm.command(upgraded,"sell",1)
assert(upgraded.cash==19.5*600 and upgraded.rent==0 and #upgraded.history==1)
assert(upgraded.history[1].rent==300 and upgraded.history[1].gross==25*600)
Farm.command(upgraded,"sell",1)
assert(#upgraded.history==1)
for _=1,7 do
    Farm.tick(upgraded)
    Farm.command(upgraded,"sell",1)
end
assert(#upgraded.history==5 and upgraded.history[1].time==68 and upgraded.history[5].time==64)
assert(Farm.load(upgraded))
upgraded.history[1].net=nil
assert(not Farm.load(upgraded))

-- Перенос реального формата 0.6. Покупки не списываются заново.
local prior06=Farm.new()
prior06.cash=240*600
assert(setup(prior06))
prior06.volume=0
prior06.speaker=true
prior06.gear,prior06.boxes,prior06.parts=nil,nil,nil
for _,node in prior06.pcs do
    node.wear,node.services,node.fault,node.parts=nil,nil,nil,nil
end
assert(Farm.load(prior06) and Farm.ready(prior06,2) and prior06.speaker)
assert(prior06.volume==0 and prior06.held==220*600 and Farm.available(prior06)==20*600)
assert(Farm.load(prior06) and not Farm.purchase(prior06,"keyboard") and prior06.pcs[2].parts)
assert(Farm.status(prior06,"pc")=="owned" and Farm.status(prior06,"speaker")=="owned")

-- Проверяем все позиции, включая повторную покупку, распаковку до стола и промежуточную продажу.
local inventory=Farm.new()
inventory.cash=2000*600
assert(Farm.stationPrice==220 and #Farm.catalog==16 and Farm.ready(inventory,1))
assert(not Farm.purchase(inventory,"invalid") and not Farm.unpack(inventory,"speaker"))
local total=0
for _,item in Farm.catalog do
    assert(#item.ru>35 and #item.en>35 and #item.name>0 and item.price>0)
    assert(Farm.status(inventory,item.id)=="available")
    assert(Farm.purchase(inventory,item.id) and not Farm.purchase(inventory,item.id))
    assert(Farm.status(inventory,item.id)=="boxed")
    total+=item.price
end
assert(Farm.load(inventory) and inventory.held==600*total and #inventory.pcs==1)
assert(not Farm.unpack(inventory,"monitor") and not Farm.unpack(inventory,"keyboard"))
assert(not Farm.unpack(inventory,"mouse") and not Farm.unpack(inventory,"pc"))
assert(Farm.unpack(inventory,"chair") and not inventory.gear.desk)
inventory.stock=120
Farm.command(inventory,"sell",1)
assert(inventory.held==0 and inventory.cash==(2010-total)*600 and inventory.boxes.pc)
assert(Farm.load(inventory) and Farm.unpack(inventory,"desk") and Farm.unpack(inventory,"pc"))
assert(not Farm.ready(inventory,2) and Farm.valid(inventory))
Farm.command(inventory,"power",2)
Farm.tick(inventory)
assert(inventory.stock==3 and inventory.pcs[2].on)
Farm.command(inventory,"stop",2)
for _,item in Farm.catalog do
    if inventory.boxes[item.id] then assert(Farm.unpack(inventory,item.id)) end
    assert(not Farm.unpack(inventory,item.id) and not Farm.purchase(inventory,item.id))
    assert(Farm.status(inventory,item.id)=="owned")
end
assert(Farm.load(inventory) and Farm.ready(inventory,2) and not next(inventory.boxes))

-- Сокет, память, запас мощности и запрет замены под напряжением.
local board1,board2=inventory.pcs[1],inventory.pcs[2]
local function reason(index,sku)
    local ok,code=Farm.canFit(inventory,index,sku)
    assert(ok==(code=="ok"))
    return code
end
assert(reason(1,"cpu2")=="socket" and reason(2,"cpu1")=="socket")
assert(reason(1,"ram2")=="memory" and reason(2,"ram1")=="memory")
assert(reason(1,"gpu2")=="power" and reason(2,"gpu2")=="power")
assert(reason(1,"mouse")=="stock" and reason(3,"gpu1")=="missing")
assert(Farm.compatible(nil,2,"cpu2") and not Farm.compatible(nil,2,"cpu1"))
assert(Farm.fit(inventory,1,"gpu1") and reason(1,"gpu1")=="same")
assert(reason(2,"gpu1")=="used" and not Farm.fit(inventory,2,"gpu1"))
assert(reason(1,"cpu1")=="power" and not Farm.fit(inventory,1,"cpu1"))
assert(Farm.spec(board1,1).turbo==250 and Farm.spec(board1,1).capacity==300)
assert(Farm.fit(inventory,1,"psu1") and Farm.fit(inventory,1,"cpu1") and Farm.fit(inventory,1,"ram1"))
assert(not Farm.fit(inventory,1,"psu") and reason(1,"psu")=="power")
assert(Farm.fit(inventory,2,"psu2") and Farm.fit(inventory,2,"gpu2"))
assert(Farm.fit(inventory,2,"cpu2") and Farm.fit(inventory,2,"ram2"))
assert(Farm.load(inventory) and Farm.spec(board2,2).turbo==470 and Farm.spec(board2,2).turboRate==5.25)
Farm.command(inventory,"power",1)
assert(not Farm.fit(inventory,1,"gpu") and reason(1,"gpu")=="on")
assert(Farm.output(board1,1)==2.375 and Farm.watts(board1,1)==200)
Farm.command(inventory,"mode",1)
assert(Farm.output(board1,1)==3.125 and Farm.watts(board1,1)==280)
Farm.command(inventory,"stop",1)
assert(Farm.fit(inventory,1,"gpu") and inventory.parts.gpu1 and board1.parts.gpu==nil)
assert(Farm.fit(inventory,2,"gpu1") and not Farm.fit(inventory,1,"gpu1"))
assert(Farm.fit(inventory,2,"gpu2") and Farm.fit(inventory,1,"gpu1"))
assert(Farm.fit(inventory,1,"gpu") and Farm.fit(inventory,1,"ram") and Farm.fit(inventory,1,"cpu"))
assert(Farm.fit(inventory,1,"psu") and not next(board1.parts) and Farm.spec(board1,1)==Farm.specs[1])
assert(Farm.valid(inventory) and Farm.specs[2].turbo==350)
board1.parts.gpu="gpu2"
assert(not Farm.valid(inventory))
board1.parts.gpu=nil
inventory.boxes.speaker=true
assert(not Farm.valid(inventory))
inventory.boxes.speaker=nil
inventory.parts.monitor=true
assert(not Farm.valid(inventory))
inventory.parts.monitor=nil
assert(Farm.valid(inventory))

-- Износ зависит от нагрузки, простой его замораживает. Сервис не отменяет охлаждение.
local cooling=Farm.new()
local hot=cooling.pcs[1]
hot.on=true
Farm.tick(cooling)
assert(hot.wear==1/32)
hot.turbo=true
Farm.tick(cooling)
assert(hot.wear==3/32)
hot.wear=99.96875
hot.heat=74
Farm.tick(cooling)
assert(hot.wear==100 and hot.fault=="fan" and hot.heat==75 and not hot.dirty)
Farm.command(cooling,"repair",1)
assert(hot.fault=="fan")
for _=1,15 do Farm.tick(cooling) end
assert(hot.trip and not hot.on and hot.heat==90 and Farm.load(cooling))
local cashBefore=cooling.cash
Farm.command(cooling,"repair",1)
Farm.command(cooling,"repair",1)
assert(hot.fault=="" and hot.services==1 and hot.wear==0 and cooling.cash==cashBefore)
Farm.command(cooling,"power",1)
assert(not hot.on)
for _=1,7 do Farm.tick(cooling) end
assert(hot.wear==0 and hot.heat==69)
hot.turbo=false
hot.wear=99.96875
Farm.command(cooling,"power",1)
for _=1,20 do Farm.tick(cooling) end
assert(hot.fault=="paste" and hot.heat==84 and Farm.output(hot,1)==0.5)
Farm.command(cooling,"stop",1)
Farm.command(cooling,"repair",1)
assert(hot.fault=="" and hot.services==2 and hot.age>0 and Farm.valid(cooling))
hot.fault="missing"
assert(not Farm.valid(cooling))

-- Корзина проверяется и резервируется целиком. Покупки одного типа попадают в одну коробку.
local parts=Farm.new()
parts.cash=700*600
assert(not Farm.order(parts,{gpu1=1,chair=1}) and not next(parts.boxes))
assert(not Farm.order(parts,{psu1=1.5}) and not Farm.order(parts,{psu1=-2}))
assert(not Farm.order(parts,{psu1=5}) and not Farm.order(parts,{gpu1=0/0}))
assert(not Farm.order(parts,{gpu2=4,psu2=4}) and parts.held==0)
assert(Farm.order(parts,{psu2=2,ram1=1,gpu1=2}) and parts.held==292*600)
assert(not Farm.order(parts,{ram1=1,gpu2=1}) and not parts.boxes.gpu2)
assert(Farm.load(parts) and Farm.unpack(parts,"gpu1") and parts.parts.gpu1==2)
assert(Farm.load(parts) and Farm.unpack(parts,"ram1") and Farm.unpack(parts,"psu2"))
assert(Farm.purchase(parts,"desk") and Farm.purchase(parts,"pc"))
assert(Farm.unpack(parts,"desk") and Farm.unpack(parts,"pc"))
assert(Farm.fit(parts,1,"gpu1") and Farm.fit(parts,2,"gpu1") and Farm.valid(parts))
assert(Farm.inUse(parts,"gpu1")==2 and not Farm.order(parts,{gpu1=3}))
assert(Farm.order(parts,{gpu1=2}) and Farm.load(parts) and Farm.unpack(parts,"gpu1"))
assert(Farm.qty(parts.parts.gpu1)==4 and Farm.inUse(parts,"gpu1")==2)
assert(not Farm.order(parts,{gpu1=1}) and Farm.load(parts))
assert(Farm.purchase(parts,"lounge") and Farm.unpack(parts,"lounge") and parts.gear.lounge)
assert(not parts.gear.chair and Farm.valid(parts))
parts.clockShift=nil
assert(Farm.load(parts) and parts.clockShift==0)

-- Настройки предыдущей версии необязательны. Быстрая сборка не меняет цены и резервы.
local old=Farm.new()
old.alarm,old.ecoView=nil,nil
assert(Farm.load(old) and old.alarm==7 and old.ecoView==false)
old.alarm=24
assert(not Farm.valid(old))
old.alarm=7.5
assert(not Farm.valid(old))
local auto=Farm.new()
auto.cash=900*600
assert(Farm.purchase(auto,"desk") and Farm.unpack(auto,"desk") and Farm.purchase(auto,"pc") and Farm.unpack(auto,"pc"))
assert(Farm.order(auto,{gpu2=1,psu2=1,cpu1=1,ram1=1,cpu2=1}))
assert(not Farm.assemble(auto,1))
for _,id in {"gpu2","psu2","cpu1","ram1","cpu2"} do assert(Farm.unpack(auto,id)) end
local balance,reserved=auto.cash,auto.held
local more,deltaPower=Farm.compare(auto.pcs[1],1,"cpu1")
assert(more==0.25 and deltaPower==10 and not next(auto.pcs[1].parts))
auto.pcs[1].on=true
assert(not Farm.plan(auto,1) and not Farm.assemble(auto,1))
auto.pcs[1].on=false
local plan=Farm.plan(auto,1)
assert(plan.gpu=="gpu2" and plan.psu=="psu2" and plan.cpu=="cpu1" and plan.ram=="ram1")
assert(not next(auto.pcs[1].parts))
assert(Farm.assemble(auto,1) and not Farm.assemble(auto,1))
assert(Farm.assemble(auto,2) and auto.pcs[2].parts.cpu=="cpu2" and auto.pcs[2].parts.gpu==nil)
assert(Farm.inUse(auto,"gpu2")==1 and Farm.valid(auto))
assert(auto.cash==balance and auto.held==reserved)

-- Загрузка профиля до альфы и отчёта после ночной смены с двумя ПК.
assert(Farm.version=="v0.2.0" and Farm.internalVersion=="v0.20")
auto.paper=nil
assert(Farm.load(auto) and auto.paper==1 and not auto.report and auto.cash==balance)
auto.paper=0
assert(not Farm.load(auto))
auto.paper=4
auto.report={start=1370,minutes=0,stock=0,due=0,rent=0,trip1=-1,trip2=-1}
for _,pc in auto.pcs do pc.on=true end
Farm.sleepTick(auto,120)
Farm.sleepTick(auto,105)
assert(Farm.load(auto) and auto.paper==4 and auto.report.minutes==225)
assert(auto.report.trip1>0 and auto.report.trip2>0)
assert(auto.report.stock==auto.stock and auto.report.due==auto.due and auto.report.rent==auto.rent)
assert(auto.cash==balance and auto.held==reserved)
auto.report.start=1/0
assert(not Farm.load(auto))
auto.report.start=0
auto.report.minutes=-1
assert(not Farm.load(auto))

-- Профили 0.1.0, удалённая модель и повторная миграция.
local oldCity=Farm.new()
oldCity.city=nil
oldCity.cash,oldCity.held,oldCity.stock=123456,123,77
oldCity.boxes.desk=true
assert(Farm.load(oldCity) and oldCity.city.version==1)
oldCity.city.inventory.retired=1
oldCity.city.shelf[2]={id="retired",turn=2}
oldCity.city.outfit="retired"
assert(Farm.load(oldCity) and Farm.load(oldCity))
assert(oldCity.city.shelf[2].id=="" and oldCity.city.outfit=="default" and not oldCity.city.inventory.retired)
assert(oldCity.boxes.desk and oldCity.held==123 and oldCity.stock==77 and oldCity.cash==123456)
local player=Farm.new()
local function request(zone,id,action,slot)
    return StoreService.apply(player,zone,{storeId=zone,itemId=id,count=1,requestId=player.city.sequence+1,action=action,slot=slot})
end
assert(request("grocery","pastry","buy")=="ok" and player.held==1800)
assert(request("grocery","pastry","buy")=="owned")
assert(request("cooking","pastry","cook")=="stage")
assert(request("fridgeStore","pastry","store")=="ok")
assert(request("cooking","pastry","cook")=="ok")
assert(request("cooking","pastry","cook")=="stage")
for _=1,10 do Farm.tick(player) end
assert(Farm.load(player) and player.city.food.pastry=="oven" and player.city.readyAt==30)
assert(request("tableFood","pastry","serve")=="stage")
for _=1,20 do Farm.tick(player) end
assert(player.city.food.pastry=="ready" and request("tableFood","pastry","serve")=="ok")
assert(request("tableFood","pastry","serve")=="stage" and request("tableFood","pastry","eat")=="ok")
assert(request("grocery","apple","trial")=="ok" and player.held==1800)
assert(request("fridgeStore","apple","store")=="ok" and player.city.quest=="done")
assert(request("tableFood","apple","serve")=="ok" and request("tableFood","apple","eat")=="ok")
assert(Farm.load(player) and request("grocery","apple","trial")=="invalid")
assert(request("clothes","cap","buy")=="ok" and request("wardrobe","cap","apply")=="ok")
assert(request("hardware","wood","buy")=="ok" and player.city.finish=="wood")
assert(request("finishes","wood","apply")=="distance" and request("hardware","paint","apply")=="missing")
assert(request("hardware","cap","apply")=="missing" and player.city.finish=="wood")
assert(request("toys","tram","buy")=="ok" and request("shelf","tram","place",1)=="ok")
assert(request("shelf","tram","place",2)=="slot" and request("shelf","tram","rotate",1)=="ok")
player.city.light="night"
assert(request("lighting","night","light")=="distance" and Farm.load(player) and Farm.load(player))
assert(player.city.shelf[1].turn==1 and player.city.light==nil and player.city.finish=="wood" and player.city.outfit=="cap")
assert(request("shelf","tram","remove",1)=="ok" and request("shelf","tram","place",2)=="ok")
assert(player.held==19*600 and Farm.available(player)==21*600)
assert(request("wardrobe","default","apply")=="ok" and request("hardware","default","apply")=="ok" and player.city.finish=="default")
assert(request("wardrobe","cap","apply")=="ok" and request("hardware","wood","apply")=="ok" and player.city.finish=="wood" and player.held==19*600)
player.stock=120
Farm.command(player,"sell",1)
assert(player.held==0 and player.cash==31*600 and player.city.inventory.cap==1)
-- Состояние выпечки переносит прерывание сна в том же масштабе времени, что и ферма.
do
    local a=Farm.new()
    a.city={version=1,inventory={pastry=1},food={pastry="oven"},readyAt=30}
    a.report={start=600,minutes=0,stock=0,due=0,rent=0,trip1=-1,trip2=-1}
    assert(Farm.load(a) and Farm.load(a) and a.city.shelf[3].id=="")
    Farm.sleepTick(a,29)
    assert(Farm.load(a) and a.city.food.pastry=="oven" and a.report.minutes==29)
    Farm.sleepTick(a,1)
    assert(a.city.food.pastry=="ready" and a.report.minutes==30)
    a.city.version=2
    assert(not Farm.load(a))
end
do
    local s=Farm.new()
    local function taskAction()
        return StoreService.apply(s,"pause",{requestId=s.city.sequence+1,storeId="pause",itemId="evening",action="quest",count=1})
    end
    assert(taskAction()=="ok" and s.city.quest=="visit")
    assert(taskAction()=="ok" and s.city.paused)
    assert(Farm.load(s) and taskAction()=="ok" and not s.city.paused)
    assert(s.held==0 and s.cash==40*600)
end
