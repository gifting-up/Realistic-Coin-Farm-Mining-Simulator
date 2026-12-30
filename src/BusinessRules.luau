--!strict
local Rules = {}

-- Для запуска следующего ПК. Лимит задаёт конфигурация города.
function Rules.canStart(licensed: boolean, industrial: boolean, running: number, limit: number): boolean
    return licensed or (not industrial and running < limit)
end

-- Проверяется уже установленное оборудование, включая нарушения после смены условий.
function Rules.inspection(licensed: boolean, industrial: boolean, running: number, limit: number): string
    if not licensed and (industrial or running > limit) then
        return "violation"
    end
    return "ok"
end

-- Только просроченные обязательства. Оценка активов включает непроданные монеты.
function Rules.assess(cash: number, overdue: number, resale: number, reviewComplete: boolean): string
    if cash >= overdue then return "solvent" end
    if not reviewComplete or cash + resale >= overdue then return "recovery" end
    return "report"
end

function Rules.net(turbo: boolean, tariff: number): number
    if turbo then return 30 - tariff / 2 end
    return 20 - tariff / 5
end

return Rules
