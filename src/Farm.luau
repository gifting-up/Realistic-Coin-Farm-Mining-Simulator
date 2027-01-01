--!strict
local Catalog=require(script.Parent:WaitForChild("StoreCatalog"))
local Farm = {}
Farm.version = "v0.2.0"
Farm.internalVersion = "v0.20"
Farm.price = 140
Farm.coin = 10
Farm.speakerPrice = 25
Farm.rentPerMinute = 0.5
Farm.baseTariff = 20
Farm.peakTariff = 70
Farm.cycle = 300
Farm.lowSeconds = 240

-- Заводская комплектация. Мощность видеокарты указана для системы в сборе.
Farm.specs = table.freeze({
    table.freeze({
        model="Vektor Mini", cpu="Orbis 2C", gpu="Flux S2 · 2 GB",
        ram="4 GB", disk="128 GB SSD", psu="300 W", socket="A1", memory="DDR3", capacity=300,
        eco=100, turbo=200, ecoRate=1, turboRate=1.5,
    }),
    table.freeze({
        model="Vektor Core", cpu="Orbis 4C", gpu="Flux P4 · 4 GB",
        ram="8 GB", disk="256 GB SSD", psu="450 W", socket="A2", memory="DDR4", capacity=450,
        eco=150, turbo=350, ecoRate=1.5, turboRate=2.5,
    }),
})

type Item = {id:string, kind:string, name:string, price:number, ru:string, en:string,
    capacity:number?, socket:string?, memory:string?, eco:number?, turbo:number?, ecoRate:number?, turboRate:number?}
local catalog: {Item} = {
    {id="pc", kind="gear", name="Vektor Core", price=Farm.price,
        ru="Системный блок ПК 02. Orbis 4C, Flux P4, 8 ГБ DDR4, SSD 256 ГБ, 450 Вт. До 2,5 ISK/мин. Нужен стол. Управление с ПК 01.",
        en="PC 02 tower. Orbis 4C, Flux P4, 8 GB DDR4, 256 GB SSD, 450 W. Up to 2.5 ISK/min. Needs a desk. Control it from PC 01."},
    {id="desk", kind="gear", name="Forma D2", price=30,
        ru="Стол ПК 02 на стальной раме. Распакуй его первым, чтобы поставить системный блок, монитор, клавиатуру и мышь.",
        en="Steel frame desk for PC 02. Unpack it first to place the tower, monitor, keyboard and mouse."},
    {id="chair", kind="gear", name="Forma C2", price=14,
        ru="Кресло ПК 02 с подголовником и поддержкой поясницы. Ставится у второго места. Нужно для работы за вторым монитором.",
        en="PC 02 chair with headrest and lumbar support. Fits at the second station. Required to work at its monitor."},
    {id="monitor", kind="gear", name="Vista 24", price=22,
        ru="Монитор 24″ с тонкой рамкой для ПК 02. Нужен стол. Локальный доступ к FarmOS откроется после сборки всего места.",
        en="24-inch slim bezel monitor for PC 02. Needs a desk. Local FarmOS access opens once the station is complete."},
    {id="keyboard", kind="gear", name="Keyline 2", price=9,
        ru="Проводная клавиатура ПК 02 с цифровым блоком. Устанавливается перед монитором на втором столе. Нужна для локального управления.",
        en="Wired PC 02 keyboard with number pad. Sits in front of the monitor on the second desk. Required for local control."},
    {id="mouse", kind="gear", name="Vector M2", price=5,
        ru="Проводная мышь ПК 02 с колесом и боковыми клавишами. Ставится справа на втором столе. Нужна для локального управления.",
        en="Wired PC 02 mouse with scroll wheel and side keys. Sits on the right of the second desk. Required for local control."},
    {id="speaker", kind="gear", name="Pulse S1", price=Farm.speakerPrice,
        ru="Активная USB-колонка с двумя динамиками. Ставится на основной стол. После распаковки открой LumaWave на ПК 01.",
        en="Powered USB speaker with two drivers. Fits on the main desk. Open LumaWave on PC 01 after unpacking."},
    {id="gpu1", kind="gpu", name="Flux M6 · 6 GB", price=82, eco=180, turbo=250, ecoRate=2, turboRate=2.75,
        ru="Видеокарта 6 ГБ. На штатной системе 2 / 2,75 ISK/мин при 180 / 250 Вт. Нужен БП от 300 Вт. Учитывай остальные улучшения.",
        en="6 GB graphics card. On a stock system 2 / 2.75 ISK/min at 180 / 250 W. Needs at least 300 W PSU. Allow for other upgrades."},
    {id="gpu2", kind="gpu", name="Flux X8 · 8 GB", price=145, eco=270, turbo=440, ecoRate=3, turboRate=4.5,
        ru="Видеокарта 8 ГБ. На штатной системе 3 / 4,5 ISK/мин при 270 / 440 Вт. Нужен БП от 528 Вт. Сначала установи Volt 650.",
        en="8 GB graphics card. On a stock system 3 / 4.5 ISK/min at 270 / 440 W. Needs at least 528 W PSU. Fit Volt 650 first."},
    {id="cpu1", kind="cpu", name="Orbis 4S", price=32, socket="A1", eco=10, turbo=20, ecoRate=0.25, turboRate=0.25,
        ru="Процессор 4 ядра для сокета A1, ПК 01. Даёт ещё 0,25 ISK/мин. Потребление выше на 10 Вт в Эко и 20 Вт в Турбо.",
        en="4-core CPU for socket A1, PC 01. Adds 0.25 ISK/min. Draws an extra 10 W in Eco and 20 W in Turbo."},
    {id="cpu2", kind="cpu", name="Orbis 6S", price=48, socket="A2", eco=20, turbo=20, ecoRate=0.25, turboRate=0.5,
        ru="Процессор 6 ядер для сокета A2, ПК 02. В Эко добавляет 0,25 ISK/мин и 20 Вт, в Турбо 0,5 ISK/мин и 20 Вт.",
        en="6-core CPU for socket A2, PC 02. Adds 0.25 ISK/min and 20 W in Eco, 0.5 ISK/min and 20 W in Turbo."},
    {id="ram1", kind="ram", name="Lumen 8 GB", price=18, memory="DDR3", eco=10, turbo=10, ecoRate=0.125, turboRate=0.125,
        ru="Память 8 ГБ DDR3 для ПК 01. Заменяет 4 ГБ. Обработка заданий быстрее на 0,125 ISK/мин при дополнительных 10 Вт.",
        en="8 GB DDR3 memory for PC 01. Replaces 4 GB. Adds 0.125 ISK/min of processing and 10 W to power draw."},
    {id="ram2", kind="ram", name="Lumen 16 GB", price=28, memory="DDR4", eco=10, turbo=10, ecoRate=0.25, turboRate=0.25,
        ru="Память 16 ГБ DDR4 для ПК 02. Заменяет 8 ГБ. Обработка заданий быстрее на 0,25 ISK/мин при дополнительных 10 Вт.",
        en="16 GB DDR4 memory for PC 02. Replaces 8 GB. Adds 0.25 ISK/min of processing and 10 W to power draw."},
    {id="psu1", kind="psu", name="Volt 500", price=34, capacity=500,
        ru="Блок питания 500 Вт для обоих ПК. Допускает нагрузку до 416 Вт в Турбо с запасом 20%. Подходит для Flux M6.",
        en="500 W power supply for either PC. Supports up to 416 W in Turbo with 20% reserve. Suitable for Flux M6."},
    {id="psu2", kind="psu", name="Volt 650", price=55, capacity=650,
        ru="Блок питания 650 Вт для обоих ПК. Допускает нагрузку до 541 Вт в Турбо с запасом 20%. Подходит для Flux X8.",
        en="650 W power supply for either PC. Supports up to 541 W in Turbo with 20% reserve. Suitable for Flux X8."},
    {id="lounge",kind="gear",name="Forma Air",price=20,
        ru="Кресло для ПК 01 с высокой спинкой, мягким подголовником и новой обивкой. Заменяет стартовое кресло. Не влияет на добычу.",
        en="High-back chair with a padded headrest for PC 01. Replaces the starter chair. No mining bonus."},
}
local byId: {[string]:Item}={}
local slots: {[string]:boolean}={gpu=true, cpu=true, ram=true, psu=true}
local onDesk: {[string]:boolean}={pc=true, monitor=true, keyboard=true, mouse=true}
Farm.onDesk=table.freeze(onDesk)
local gear={"desk","chair","monitor","keyboard","mouse"}
Farm.stationPrice=0
for _,item in catalog do
    byId[item.id]=item
    table.freeze(item)
    if item.kind=="gear" and item.id~="speaker" and item.id~="lounge" then Farm.stationPrice+=item.price end
end
Farm.catalog=table.freeze(catalog)
Farm.byId=table.freeze(byId)

type Owned = {[string]:boolean|number}
type Installed = {[string]:string}
type Sale = {time:number, gross:number, power:number, rent:number, orders:number, net:number, balance:number}
local function machine()
    return {on=false, turbo=false, heat=25, age=0, dirty=false, trip=false,
        parts={} :: Installed, fault="", wear=0, services=0}
end
type Machine = typeof(machine())
type Report = {start:number,minutes:number,stock:number,due:number,rent:number,trip1:number,trip2:number}

function Farm.new()
    return {city=Catalog.new(),paper=1,report=nil :: Report?,alarm=7,ecoView=false,clockShift=0,speaker=false,volume=80,rent=0,history={} :: {Sale},
        boxes={} :: Owned, gear={} :: Owned, parts={} :: Owned,
        cash=24000, stock=0, seconds=0, sold=false, repaired=false,
        lang="", light=false, hints=true, due=0, held=0, pcs={machine()}, layout=3, reserve=nil :: Machine?}
end
export type State = typeof(Farm.new())

-- Производительность вычисляется из установленных деталей на сервере и в прогнозах.
-- У видеокарты своя базовая кривая, у CPU и памяти прибавки к ней.
local function calculate(index:number, parts:Installed)
    local base=Farm.specs[index]
    local gpu,cpu,ram,psu=byId[parts.gpu],byId[parts.cpu],byId[parts.ram],byId[parts.psu]
    local capacity=(psu and psu.capacity) or base.capacity
    return {
        model=base.model, disk=base.disk, socket=base.socket, memory=base.memory, capacity=capacity,
        cpu=if cpu then cpu.name else base.cpu, ram=if ram then ram.name else base.ram,
        gpu=if gpu then gpu.name else base.gpu,
        psu=if psu then psu.name.." · "..capacity.." W" else base.psu,
        eco=((gpu and gpu.eco) or base.eco)+((cpu and cpu.eco) or 0)+((ram and ram.eco) or 0),
        turbo=((gpu and gpu.turbo) or base.turbo)+((cpu and cpu.turbo) or 0)+((ram and ram.turbo) or 0),
        ecoRate=((gpu and gpu.ecoRate) or base.ecoRate)+((cpu and cpu.ecoRate) or 0)+((ram and ram.ecoRate) or 0),
        turboRate=((gpu and gpu.turboRate) or base.turboRate)+((cpu and cpu.turboRate) or 0)+((ram and ram.turboRate) or 0),
    }
end

function Farm.spec(pc:Machine?,index:number)
    if not pc or not next(pc.parts) then return Farm.specs[index] end
    return calculate(index,pc.parts)
end

local function checkParts(index:number,parts:Installed):(boolean,string)
    local spec=calculate(index,parts)
    if parts.cpu and byId[parts.cpu].socket~=spec.socket then return false,"socket" end
    if parts.ram and byId[parts.ram].memory~=spec.memory then return false,"memory" end
    if spec.capacity*5<spec.turbo*6 then return false,"power" end
    return true,"ok"
end

-- SKU детали устанавливает её. Имя слота возвращает штатную деталь.
local function slotFor(sku:string):string?
    if slots[sku] then return sku end
    local item=byId[sku]
    return if item and item.kind~="gear" then item.kind else nil
end

function Farm.compatible(pc:Machine?,index:number,sku:string):(boolean,string)
    if not Farm.specs[index] then return false,"missing" end
    local slot=slotFor(sku)
    if not slot then return false,"stock" end
    local parts:Installed=if pc then table.clone(pc.parts) else {}
    parts[slot]=if slot==sku then nil else sku
    return checkParts(index,parts)
end

-- Профили 0.7 используют true для одной единицы. В партии храним число.
function Farm.qty(value:any):number
    return if value==true then 1 elseif type(value)=="number" then value else 0
end
function Farm.inUse(s:State,sku:string):number
    local n=0
    local slot=byId[sku].kind
    for _,other in s.pcs do
        if other.parts[slot]==sku then n+=1 end
    end
    return n
end
function Farm.canFit(s:State,index:number,sku:string):(boolean,string)
    local pc=s.pcs[index]
    if not pc then return false,"missing" end
    local slot=slotFor(sku)
    if not slot or (slot~=sku and not s.parts[sku]) then return false,"stock" end
    if (pc.parts[slot] or slot)==sku then return false,"same" end
    if pc.on then return false,"on" end
    if sku~=slot and Farm.inUse(s,sku)>=Farm.qty(s.parts[sku]) then return false,"used" end
    return Farm.compatible(pc,index,sku)
end

function Farm.fit(s:State,index:number,sku:string):boolean
    if not Farm.canFit(s,index,sku) then return false end
    local slot=slotFor(sku) :: string
    s.pcs[index].parts[slot]=if slot==sku then nil else sku
    return true
end

-- Перебор ограничен четырьмя слотами и текущим каталогом (не более 81 варианта).
-- При одинаковой добыче выбираем меньшую нагрузку, затем оставляем текущий набор.
function Farm.plan(s:State,index:number):Installed?
    local pc=s.pcs[index]
    if not pc or pc.on then return nil end
    local order={"psu","gpu","cpu","ram"}
    local options:{[string]:{string}}={}
    for _,kind in order do options[kind]={""} end
    for _,item in catalog do
        if item.kind~="gear" and (pc.parts[item.kind]==item.id or Farm.qty(s.parts[item.id])>Farm.inUse(s,item.id)) then
            table.insert(options[item.kind],item.id)
        end
    end
    local function score(parts:Installed)
        local spec=calculate(index,parts)
        return if pc.turbo then spec.turboRate*10000-spec.turbo else spec.ecoRate*10000-spec.eco
    end
    local best=score(pc.parts)
    local result:Installed?=nil
    local parts:Installed={}
    local function trySlot(i:number)
        local kind=order[i]
        if i>#order then
            if checkParts(index,parts) then
                local value=score(parts)
                if value>best then
                    best,result=value,table.clone(parts)
                end
            end
            return
        end
        for _,id in options[kind] do
            parts[kind]=if id=="" then nil else id
            trySlot(i+1)
        end
    end
    trySlot(1)
    return result
end
function Farm.assemble(s:State,index:number):boolean
    local parts=Farm.plan(s,index)
    if not parts then return false end
    s.pcs[index].parts=parts
    return true
end
function Farm.compare(pc:Machine?,index:number,sku:string):(number,number)
    local item=byId[sku]
    local parts:Installed=if pc then table.clone(pc.parts) else {}
    local before=calculate(index,parts)
    parts[item.kind]=sku
    local after=calculate(index,parts)
    if pc and pc.turbo then return after.turboRate-before.turboRate,after.turbo-before.turbo end
    return after.ecoRate-before.ecoRate,after.eco-before.eco
end

function Farm.ready(s:State,index:number):boolean
    if not s.pcs[index] then return false end
    if index==2 then
        for _,id in gear do
            if not s.gear[id] then return false end
        end
    end
    return true
end

function Farm.status(s:State,sku:string):string
    if not byId[sku] then return "unknown" end
    if s.boxes[sku] then return "boxed" end
    if s.reserve and byId[sku].kind=="gear" and sku~="speaker" and sku~="lounge" then return "reserved" end
    if s.gear[sku] or s.parts[sku] or (sku=="pc" and s.pcs[2]) or (sku=="speaker" and s.speaker) then return "owned" end
    return "available"
end

-- Старые профили могли не иметь отдельных полей периферии и технического обслуживания.
local function validMachine(pc:any,index:number,owned:Owned,used:{[string]:number}):boolean
    if type(pc)~="table" then return false end
    for key,default in machine() :: {[string]:any} do
        local optional=key=="parts" or key=="wear" or key=="fault" or key=="services"
        if not (optional and pc[key]==nil) and type(pc[key])~=type(default) then return false end
    end
    if pc.fault and pc.fault~="" and pc.fault~="fan" and pc.fault~="paste" then return false end
    if (pc.wear or 0)<0 or (pc.wear or 0)>100 or (pc.services or 0)<0 then return false end
    if pc.parts then
        for slot,sku in pc.parts do
            if not slots[slot] or not owned[sku] or byId[sku].kind~=slot or (used[sku] or 0)>=Farm.qty(owned[sku]) then return false end
            used[sku]=(used[sku] or 0)+1
        end
        if not checkParts(index,pc.parts) then return false end
    end
    return pc.heat>=25 and pc.heat<=90 and pc.age>=0
end

function Farm.valid(value:any):boolean
    if type(value)~="table" then return false end
    for key,default in Farm.new() :: {[string]:any} do
        local optional=key=="city" or key=="paper" or key=="alarm" or key=="ecoView" or key=="clockShift" or key=="layout" or key=="light" or key=="hints" or key=="due" or key=="held"
            or key=="rent" or key=="history" or key=="speaker" or key=="volume"
            or key=="boxes" or key=="parts" or key=="gear"
        if not (optional and value[key]==nil) and type(value[key])~=type(default) then return false end
    end
    if not Catalog.valid(value.city) then return false end
    if (value.due or 0)<0 or (value.held or 0)<0 then return false end
    if (value.rent or 0)<0 or (value.volume or 0)<0 or (value.volume or 0)>100 then return false end
    if value.history then
        if #value.history>5 then return false end
        for _,entry in value.history do
            if type(entry)~="table" then return false end
            for _,key in {"time","gross","power","rent","orders","net","balance"} do
                if type(entry[key])~="number" then return false end
            end
        end
    end
    if value.layout~=nil and value.layout~=3 then return false end
    if #value.pcs<1 or #value.pcs>2 or value.stock<0 or value.seconds<0 then return false end
    if value.paper and (value.paper%1~=0 or value.paper<1 or value.paper>4) then return false end
    if value.report~=nil then
        if type(value.report)~="table" then return false end
        for _,id in {"start","minutes","stock","due","rent","trip1","trip2"} do
            local n=value.report[id]
            if type(n)~="number" or not (math.abs(n)<math.huge) then return false end
            if id=="start" or id=="trip1" or id=="trip2" or id=="minutes" then
                local min=if id=="trip1" or id=="trip2" then -1 else 0
                local max=if id=="minutes" then 1440 else 1439
                if n%1~=0 or n<min or n>max then return false end
            elseif n<0 then return false end
        end
    end
    if value.alarm and (value.alarm%1~=0 or value.alarm<0 or value.alarm>=24) then return false end
    if (value.clockShift or 0)%1~=0 or (value.clockShift or 0)<0 or (value.clockShift or 0)>=1440 then return false end
    local installed=value.gear or {}
    local owned=value.parts or {}
    for id,flag in installed do
        if flag~=true or (id~="lounge" and (not table.find(gear,id) or value.reserve)) then return false end
        if onDesk[id] and not installed.desk then return false end
    end
    for id,flag in owned do
        if Farm.qty(flag)<1 or Farm.qty(flag)>4 or Farm.qty(flag)%1~=0 or not byId[id] or byId[id].kind=="gear" then return false end
    end
    for id,flag in (value.boxes or {}) do
        if not byId[id] or installed[id] then return false end
        if byId[id].kind=="gear" and flag~=true then return false end
        if Farm.qty(flag)<1 or Farm.qty(flag)%1~=0 or Farm.qty(flag)+Farm.qty(owned[id])>4 then return false end
        if id=="speaker" and value.speaker or id=="pc" and value.pcs[2] then return false end
        if value.reserve and byId[id].kind=="gear" and id~="speaker" and id~="lounge" then return false end
    end
    local used={}
    for i=1,#value.pcs do
        if not validMachine(value.pcs[i],i,owned,used) then return false end
    end
    return value.reserve==nil or (#value.pcs==1 and validMachine(value.reserve,2,owned,used))
end

local function grantGear(s:State)
    for _,id in gear do s.gear[id]=true end
end

local function migrateMachine(pc:Machine)
    pc.parts=pc.parts or {}
    pc.fault=pc.fault or ""
    pc.wear=pc.wear or 0
    pc.services=pc.services or 0
end

function Farm.load(value:any):State?
    if not Farm.valid(value) then return nil end
    value.city=Catalog.load(value.city)
    if value.light==nil then value.light=false end
    if value.hints==nil then value.hints=true end
    value.rent=value.rent or 0
    value.history=value.history or {}
    value.speaker=value.speaker or false
    value.paper=value.paper or 1
    value.alarm=value.alarm or 7
    value.ecoView=value.ecoView or false
    value.clockShift=value.clockShift or 0
    value.volume=value.volume or 80
    value.due=value.due or 0
    value.held=value.held or 0
    value.boxes=value.boxes or {}
    value.parts=value.parts or {}
    local wasBundle=value.gear==nil
    value.gear=value.gear or {}
    for _,pc in value.pcs do migrateMachine(pc) end
    if value.layout==nil then
        if #value.pcs==2 then
            value.reserve=table.remove(value.pcs,2)
            value.gear={}
        end
        value.layout=3
    end
    if value.reserve then migrateMachine(value.reserve) end
    if wasBundle and #value.pcs==2 then grantGear(value) end
    return value
end

function Farm.install(s:State):boolean
    local reserved=s.reserve
    if not reserved or #s.pcs~=1 then return false end
    s.reserve=nil
    table.insert(s.pcs,reserved)
    grantGear(s)
    return true
end

function Farm.tariff(s: State): number
    return if s.seconds % Farm.cycle >= Farm.lowSeconds then Farm.peakTariff else Farm.baseTariff
end

function Farm.remaining(s: State): number
    local offset=s.seconds%Farm.cycle
    return (if offset<Farm.lowSeconds then Farm.lowSeconds else Farm.cycle)-offset
end

function Farm.watts(pc: Machine, index: number): number
    if not pc.on then return 0 end
    local spec=Farm.spec(pc,index)
    return if pc.turbo then spec.turbo else spec.eco
end

function Farm.output(pc: Machine, index: number): number
    if not pc.on then return 0 end
    local spec=Farm.spec(pc,index)
    return (if pc.turbo then spec.turboRate else spec.ecoRate) * (if pc.heat >= 80 then 0.5 else 1)
end

-- Прогноз за минуту. 60 секунд игры соответствуют часу работы.
function Farm.forecast(s: State): (number, number, number)
    local coins,watts=0,0
    for i,pc in s.pcs do
        coins+=Farm.output(pc,i)
        watts+=Farm.watts(pc,i)
    end
    return coins*Farm.coin, watts*Farm.tariff(s)/1000, if watts>0 then Farm.rentPerMinute else 0
end

-- stock измеряется в 1/120 монеты, cash в 1/600 рубеля.
function Farm.tick(s: State)
    local tariff = Farm.tariff(s)
    local occupied=false
    for i,pc in s.pcs do
        if pc.on then
            occupied=true
            -- Половина деления при перегреве хранится точно, без округления на тике.
            s.stock += Farm.output(pc,i)*2
            s.due += Farm.watts(pc,i)*tariff/100
            pc.age += 1
            -- Износ системы охлаждения растёт быстрее в Турбо и при перегреве.
            -- Поломка вентилятора перегревает ПК в обоих режимах, паста в Эко снижает скорость.
            local load=if pc.turbo then 2 else 1
            if pc.heat>=80 then load+=4 end
            pc.wear=math.min(100,pc.wear+load/32)
            if pc.wear>=100 and pc.fault=="" then
                pc.fault=if pc.services%2==0 then "fan" else "paste"
            end
            local target=if pc.dirty or pc.fault=="fan" then 98
                elseif pc.fault=="paste" then (if pc.turbo then 96 else 84)
                elseif pc.turbo then 74 else 53
            pc.heat += math.clamp(target-pc.heat,-2,1)
            if pc.age >= (if s.repaired then 420 else 90) then pc.dirty=true end
            if pc.heat >= 90 then pc.on=false; pc.trip=true end
        else
            pc.heat = math.max(25,pc.heat-3)
        end
    end
    -- Один гараж независимо от числа включённых компьютеров.
    if occupied then s.rent+=Farm.rentPerMinute*10 end
    s.seconds += 1
    Catalog.tick(s.city,s.seconds)
end

-- Отчёт является разницей счётчиков за ночь, повторного начисления нет.
function Farm.sleepTick(s:State,minutes:number)
    local r=s.report
    if not r then return end
    local oldStock,oldDue,oldRent=s.stock,s.due,s.rent
    for _=1,minutes do
        local first,second=s.pcs[1].on,s.pcs[2] and s.pcs[2].on
        Farm.tick(s)
        r.minutes+=1
        if first and not s.pcs[1].on then r.trip1=(r.start+r.minutes)%1440 end
        if second and not s.pcs[2].on then r.trip2=(r.start+r.minutes)%1440 end
    end
    r.stock+=s.stock-oldStock
    r.due+=s.due-oldDue
    r.rent+=s.rent-oldRent
end

function Farm.available(s: State): number
    return s.cash-s.held
end

function Farm.settlement(s: State): number
    return s.stock*Farm.coin*5-s.due-s.held-s.rent
end

-- Заказ резервирует деньги сразу. Сервер открывает коробку после взаимодействия со стеллажом.
function Farm.purchase(s:State,sku:string):boolean
    if Farm.status(s,sku)~="available" then return false end
    local cost=byId[sku].price*600
    if Farm.available(s)<cost then return false end
    s.held+=cost
    s.boxes[sku]=true
    return true
end

-- Единый резерв для всей корзины. Отклоняем весь заказ при неверном товаре.
function Farm.order(s:State,bag:any):boolean
    if type(bag)~="table" or not next(bag) then return false end
    local cost=0
    for id,n in bag do
        if type(id)~="string" or not byId[id] or byId[id].kind=="gear" then return false end
        if type(n)~="number" or n%1~=0 or n<1 or n+Farm.qty(s.parts[id])>4 or s.boxes[id] then return false end
        cost+=n*byId[id].price*600
    end
    if Farm.available(s)<cost then return false end
    s.held+=cost
    for id,n in bag do s.boxes[id]=n end
    return true
end

function Farm.unpack(s:State,sku:string):boolean
    if not s.boxes[sku] or not byId[sku] then return false end
    if onDesk[sku] and not s.gear.desk then return false end
    if sku=="pc" then
        if s.pcs[2] or s.reserve then return false end
        table.insert(s.pcs,machine())
    elseif sku=="speaker" then
        s.speaker=true
    elseif byId[sku].kind=="gear" then
        s.gear[sku]=true
    else
        s.parts[sku]=Farm.qty(s.parts[sku])+Farm.qty(s.boxes[sku])
    end
    s.boxes[sku]=nil
    return true
end

function Farm.command(s: State, action: string, index: number)
    local pc = s.pcs[index]
    if action=="ru" or action=="en" then
        s.lang=action
    elseif action=="sell" and s.stock>0 then
        local change=Farm.settlement(s)
        s.cash+=change
        table.insert(s.history,1,{time=s.seconds,gross=s.stock*Farm.coin*5,power=s.due,
            rent=s.rent,orders=s.held,net=change,balance=s.cash})
        if #s.history>5 then table.remove(s.history) end
        s.due,s.held,s.rent=0,0,0
        s.stock=0
        s.sold=true
    elseif pc then
        if action=="power" then
            if pc.on then pc.on=false
            elseif pc.heat<70 or not pc.trip then pc.on=true; pc.trip=false end
        elseif action=="stop" then
            pc.on=false
        elseif action=="mode" then
            pc.turbo=not pc.turbo
        elseif action=="repair" and not pc.on and pc.fault~="" then
            pc.fault=""
            pc.wear=0
            pc.services+=1
        elseif action=="clean" and not pc.on and pc.dirty then
            pc.dirty=false
            pc.age=0
            s.repaired=true
        end
    end
end
function Farm.net(s: State): number
    local gross,cost,rent=Farm.forecast(s)
    return gross-cost-rent
end
return Farm
