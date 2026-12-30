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
while s.cash<220*600 and s.seconds<2000 do maintain() end
print("PC 02 purchased at second",s.seconds)
assert(s.seconds<1300 and s.cash>=220*600)
local before=s.cash
act("buy")
assert(#s.pcs==1 and s.cash==before)
assert(Farm.purchase(s))
assert(not Farm.purchase(s))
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
assert(not Farm.purchase(legacy) and legacy.cash==381*600)
Farm.tick(legacy)
assert(Farm.net(legacy)==0 and legacy.stock==777 and spare.age==215)
assert(Farm.install(legacy) and legacy.pcs[2]==spare and legacy.cash==381*600)
assert(not Farm.install(legacy) and not Farm.purchase(legacy))
assert(Farm.load(legacy) and legacy.reserve==nil and #legacy.pcs==2)
assert(legacy.pcs[2].on and legacy.pcs[2].turbo and Farm.net(legacy)==17.5)
local new=Farm.new()
assert(not Farm.install(new) and not Farm.purchase(new))
new.cash=220*600-1
assert(not Farm.purchase(new))
new.cash+=1
assert(Farm.purchase(new) and Farm.available(new)==0 and #new.pcs==2)
assert(Farm.load(new) and #new.pcs==2)
new.reserve=spare
assert(not Farm.load(new))

-- Отдельная проверка четырёх вариантов каждого комплекта, включая пик тарифа.
local farm=Farm.new()
farm.cash=220*600
assert(Farm.purchase(farm))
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
assert(Farm.purchase(ledger) and Farm.available(ledger)==10*600)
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
assert(Farm.buySpeaker(upgraded) and not Farm.buySpeaker(upgraded))
assert(not Farm.purchase(upgraded))
upgraded.cash+=200
assert(Farm.purchase(upgraded) and Farm.available(upgraded)==0)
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
