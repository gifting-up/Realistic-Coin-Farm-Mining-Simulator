--!strict
-- Две прямые и две полуокружности. Расстояния вдоль пути измерены в студиях Roblox (stud).
local Route={radius=22, straight=210, dwell=30, travel=24, gauge=2.2}
Route.half=Route.straight+math.pi*Route.radius
Route.length=2*Route.half
Route.sleep=6
Route.start=12
Route.stations={"Hof","Ufer","Garten","Zentrum","Markt","Seepark"}
Route.interval=Route.length/#Route.stations
-- Путь в координатах конструктора, город в stud. Уровень воды −4.
Route.scale=1.65
Route.lift=-1.5
Route.originX,Route.originZ=18.8,76.35
Route.spacing=512
Route.water=-4
Route.street=-212
Route.crossZ=(Route.street-Route.originZ)/Route.scale
Route.center=8+Route.radius
Route.townScale=1.8
Route.bridges={-52,68,155}
Route.blocks={} :: {{number}}
local function row(z:number,xs:{number})
    for _,x in xs do table.insert(Route.blocks,{x,z}) end
end
row(-102,{-151,-133,-115,-97,-79,-65,-9,48,86,125,141,174})
row(-186,{-157,-140,-123,-106,-89,-72,-34,-16,3,51,86,133,152,171})
row(-258,{-145,-123,-101,-79,-57,-35,-13,9,47,85,130,148,166})
row(51,{-155,-136,-117,-98,-79,-60,-41,-22,1,132,151,170})
function Route.point(s:number):(number,number)
    local d=s%Route.length
    local second=d>=Route.half
    if second then d-=Route.half end
    local x,z=8,-27-d
    if d>Route.straight then
        local a=(d-Route.straight)/Route.radius
        x=Route.center-Route.radius*math.cos(a)
        z=-27-Route.straight-Route.radius*math.sin(a)
    end
    if second then return 2*Route.center-x,-54-Route.straight-z end
    return x,z
end

function Route.tram(t:number):(number,number,number)
    local period=Route.dwell+Route.travel
    local stop=math.floor(t/period)%#Route.stations
    local dt=t%period
    local u=math.clamp((dt-Route.dwell)/Route.travel,0,1)
    local eased=u*u*(3-2*u)
    return (Route.start+(stop+eased)*Route.interval)%Route.length,stop+1,math.max(0,Route.dwell-dt)
end

-- Серверный пассажир и клиентский вагон используют одну хорду между тележками.
function Route.chord(s:number):(number,number,number,number)
    local ax,az=Route.point(s+3)
    local bx,bz=Route.point(s-3)
    return (ax+bx)/2,(az+bz)/2,ax,az
end
function Route.passenger():(number,number,number)
    return Route.scale*1.04,Route.scale*1.21+1,Route.scale*1.7
end

function Route.crossing(s:number,at:number,waitTime:number?):number
    local delta=(at-s+Route.half)%Route.length-Route.half
    if delta<0 then return math.clamp((delta+13)/5,0,1) end
    -- Не перекрываем улицу на всю 30-секундную стоянку.
    local afterStation=(at-Route.start)%Route.interval
    if delta>afterStation+1e-5 then return 0 end
    if afterStation<13 then return math.clamp((4-(waitTime or 0))/3,0,1) end
    return math.clamp((math.min(21,afterStation)-delta)/8,0,1)
end

function Route.platform(index:number):(number,number,number)
    local x,z=Route.point(Route.start+(index-1)*Route.interval)
    local side=if x<Route.center then -1 else 1
    return x+side*4.71,z,side
end
function Route.landing(i:number):(number,number,number)
    local x,z,side=Route.platform(i)
    return Route.originX+Route.scale*x,Route.originZ+Route.scale*z,side
end
function Route.open(t:number):boolean
    local dt=t%(Route.dwell+Route.travel)
    return dt>=0.65 and dt<Route.dwell-0.7
end
function Route.boat(t:number,id:number?):(number,number,number,number,number)
    local a=t*math.pi/45+((id or 1)-1)*2*math.pi/3
    return -113+42*math.cos(a),-56+13*math.sin(a),0.075*math.sin(1.7*t),0.04*math.sin(1.17*t),0.019*math.sin(1.7*t+1)
end
function Route.minutes(seconds:number,shift:number):number
    return (840+seconds+shift)%1440
end
function Route.morning(seconds:number):number
    return (420-840-seconds)%1440
end
return Route
