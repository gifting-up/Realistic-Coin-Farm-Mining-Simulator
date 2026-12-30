--!strict
local Farm = {}
Farm.price = 220
Farm.coin = 10
Farm.speakerPrice = 25
Farm.rentPerMinute = 0.5
Farm.baseTariff = 20
Farm.peakTariff = 70
Farm.cycle = 300
Farm.lowSeconds = 240

-- Конфигурацию определяет место. Профили до версии 0.5 дополняются при загрузке.
Farm.specs = table.freeze({
    table.freeze({
        model="Vektor Mini", cpu="Orbis 2C", gpu="Flux S2 · 2 GB",
        ram="4 GB", disk="128 GB SSD", psu="300 W",
        eco=100, turbo=200, ecoRate=1, turboRate=1.5,
    }),
    table.freeze({
        model="Vektor Core", cpu="Orbis 4C", gpu="Flux P4 · 4 GB",
        ram="8 GB", disk="256 GB SSD", psu="450 W",
        eco=150, turbo=350, ecoRate=1.5, turboRate=2.5,
    }),
})
local function machine()
    return {on=false, turbo=false, heat=25, age=0, dirty=false, trip=false}
end

function Farm.new()
    return {speaker=false,volume=50,rent=0,history={} :: {{[string]: number}},
        cash=24000, stock=0, seconds=0, sold=false, repaired=false,
        lang="", light=false, hints=true, due=0, held=0, pcs={machine()}, layout=3, reserve=nil :: typeof(machine())?}
end
export type State = typeof(Farm.new())

-- Старый второй ПК принадлежит игроку. Храним его целиком до бесплатной установки.
local function validMachine(pc: any): boolean
    if type(pc)~="table" then return false end
    for key,default in machine() do
        if type(pc[key])~=type(default) then return false end
    end
    return pc.heat>=25 and pc.heat<=90 and pc.age>=0
end

function Farm.valid(value: any): boolean
    if type(value)~="table" then return false end
    for key,default in Farm.new() do
        local optional=key=="layout" or key=="light" or key=="hints" or key=="due" or key=="held"
            or key=="rent" or key=="history" or key=="speaker" or key=="volume"
        if not (optional and value[key]==nil) and type(value[key])~=type(default) then return false end
    end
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
    for i=1,#value.pcs do
        if not validMachine(value.pcs[i]) then return false end
    end
    return value.reserve==nil or (#value.pcs==1 and validMachine(value.reserve))
end

function Farm.load(value: any): State?
    if not Farm.valid(value) then return nil end
    -- До версии 0.5 энергия уже была оплачена. Повторно её не списываем.
    if value.light==nil then value.light=false end
    if value.hints==nil then value.hints=true end
    value.rent=value.rent or 0
    value.history=value.history or {}
    value.speaker=value.speaker or false
    value.volume=value.volume or 50
    value.due=value.due or 0
    value.held=value.held or 0
    if value.layout==nil then
        if #value.pcs==2 then value.reserve=table.remove(value.pcs,2) end
        value.layout=3
    end
    return value
end

function Farm.install(s: State): boolean
    local reserved=s.reserve
    if not reserved or #s.pcs~=1 then return false end
    s.reserve=nil
    table.insert(s.pcs,reserved)
    return true
end

function Farm.tariff(s: State): number
    return if s.seconds % Farm.cycle >= Farm.lowSeconds then Farm.peakTariff else Farm.baseTariff
end

function Farm.remaining(s: State): number
    local offset=s.seconds%Farm.cycle
    return (if offset<Farm.lowSeconds then Farm.lowSeconds else Farm.cycle)-offset
end

function Farm.watts(pc: typeof(machine()), index: number): number
    if not pc.on then return 0 end
    local spec=Farm.specs[index]
    return if pc.turbo then spec.turbo else spec.eco
end

function Farm.output(pc: typeof(machine()), index: number): number
    if not pc.on then return 0 end
    local spec=Farm.specs[index]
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
            local target = if pc.dirty then 98 elseif pc.turbo then 74 else 53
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
end

-- Деньги за оборудование сразу недоступны. Общий расчёт происходит при продаже ISK.
function Farm.available(s: State): number
    return s.cash-s.held
end

function Farm.settlement(s: State): number
    return s.stock*Farm.coin*5-s.due-s.held-s.rent
end

function Farm.buySpeaker(s: State): boolean
    if s.speaker or Farm.available(s)<Farm.speakerPrice*600 then return false end
    s.held+=Farm.speakerPrice*600
    s.speaker=true
    return true
end

function Farm.purchase(s: State): boolean
    if s.reserve or #s.pcs~=1 or Farm.available(s)<Farm.price*600 then return false end
    s.held+=Farm.price*600
    table.insert(s.pcs,machine())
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
