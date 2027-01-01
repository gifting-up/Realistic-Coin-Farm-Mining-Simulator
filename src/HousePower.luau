-- Электрика одной мастерской. Регистрация при создании нужна и для поздних
-- покупок. Не обходим весь город каждый кадр и не затрагиваем городской свет.
local HousePower={}
function HousePower.new()
    local state,groups={},{}
    local function on(id)
        return state[id]~=false
    end
    local function connect(id,object,property,lit,unlit)
        if not groups[id] then groups[id]={} end
        groups[id][object]={key=property,lit=lit,unlit=unlit}
        object[property]=if on(id) then lit else unlit
    end
    local function apply(id,value)
        if state[id]==value then return false end
        state[id]=value
        for object,rule in groups[id] or {} do
            if object.Parent then
                object[rule.key]=if value then rule.lit else rule.unlit
            else
                groups[id][object]=nil
            end
        end
        return true
    end
    local function neon(id,part)
        connect(id,part,"Material",Enum.Material.Neon,Enum.Material.SmoothPlastic)
    end
    local function lamp(id,source)
        connect(id,source,"Enabled",true,false)
    end
    return {on=on,apply=apply,connect=connect,neon=neon,lamp=lamp}
end
return HousePower
