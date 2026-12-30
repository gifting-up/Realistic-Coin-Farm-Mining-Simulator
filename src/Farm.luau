--!strict
local Farm = {}
Farm.price = 340
Farm.spec = table.freeze({
    model="Vektor M1", cpu="Orbis 4C", gpu="Flux G8 · 8 GB",
    ram="16 GB", disk="512 GB SSD", psu="650 W",
})
local function machine()
    return {on=false, turbo=false, heat=25, age=0, dirty=false, trip=false}
end

function Farm.new()
    return {cash=24000, stock=0, seconds=0, sold=false, repaired=false,
        lang="", pcs={machine()}}
end
export type State = typeof(Farm.new())

-- Проверка данных до первой записи загруженной компании.
function Farm.valid(value: any): boolean
    if type(value)~="table" then return false end
    for key,default in Farm.new() do
        if type(value[key])~=type(default) then return false end
    end
    if #value.pcs<1 or #value.pcs>2 or value.stock<0 or value.seconds<0 then return false end
    for i=1,#value.pcs do
        local pc=value.pcs[i]
        if type(pc)~="table" then return false end
        for key,default in machine() do
            if type(pc[key])~=type(default) then return false end
        end
        if pc.heat<25 or pc.heat>90 or pc.age<0 then return false end
    end
    return true
end

function Farm.tariff(s: State): number
    return if s.seconds % 300 >= 240 then 60 else 20
end

function Farm.watts(pc: typeof(machine())): number
    return if pc.turbo then 500 else 200
end

function Farm.output(pc: typeof(machine())): number
    if not pc.on then return 0 end
    return (if pc.turbo then 3 else 2) * (if pc.heat >= 80 then 0.5 else 1)
end

local function rates(pc: typeof(machine()), tariff: number): (number, number)
    -- Учитываем половинную производительность и расход без округления на тиках.
    return Farm.output(pc)*2, tariff * (Farm.watts(pc)/100)
end

-- stock измеряется в 1/120 монеты, cash в 1/600 рубеля.
function Farm.tick(s: State)
    local tariff = Farm.tariff(s)
    for _, pc in s.pcs do
        if pc.on then
            local output, cost = rates(pc, tariff)
            s.stock += output
            s.cash -= cost
            pc.age += 1
            local target = if pc.dirty then 98 elseif pc.turbo then 74 else 53
            pc.heat += math.clamp(target-pc.heat,-2,1)
            if pc.age >= (if s.repaired then 420 else 90) then pc.dirty=true end
            if pc.heat >= 90 then pc.on=false; pc.trip=true end
        else
            pc.heat = math.max(25,pc.heat-3)
        end
    end
    s.seconds += 1
end

function Farm.purchase(s: State): boolean
    if #s.pcs~=1 or s.cash<Farm.price*600 then return false end
    s.cash-=Farm.price*600
    table.insert(s.pcs,machine())
    return true
end

function Farm.command(s: State, action: string, index: number)
    local pc = s.pcs[index]
    if action=="ru" or action=="en" then
        s.lang=action
    elseif action=="sell" and s.stock>0 then
        s.cash += s.stock*50
        s.stock=0
        s.sold=true
    elseif pc then
        if action=="power" then
            if pc.on then pc.on=false
            elseif pc.heat<70 or not pc.trip then pc.on=true; pc.trip=false end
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
    local total = 0
    for _,pc in s.pcs do
        if pc.on then
            local output,cost=rates(pc,Farm.tariff(s))
            total += (50*output-cost)/10
        end
    end
    return total
end
return Farm
