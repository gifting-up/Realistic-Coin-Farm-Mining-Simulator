--!strict
-- Две прямые и две полуокружности. Расстояния вдоль пути измерены в студиях Roblox (stud).
local Route={radius=10, straight=96, dwell=30, travel=24, gauge=2.2}
Route.half=Route.straight+math.pi*Route.radius
Route.length=2*Route.half
Route.sleep=6
Route.start=5
Route.stations={"Ufer","Garten","Berg","Markt"}
Route.interval=Route.length/#Route.stations
Route.lift=1.6
function Route.point(s:number):(number,number)
    local d=s%Route.length
    local second=d>=Route.half
    if second then d-=Route.half end
    local x,z=8,-27-d
    if d>Route.straight then
        local a=(d-Route.straight)/Route.radius
        x=18-Route.radius*math.cos(a)
        z=-27-Route.straight-Route.radius*math.sin(a)
    end
    if second then return 36-x,-54-Route.straight-z end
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
    local side=if x<18 then -1 else 1
    return x+side*4.71,z,side
end
function Route.open(t:number):boolean
    local dt=t%(Route.dwell+Route.travel)
    return dt>=0.65 and dt<Route.dwell-0.7
end
function Route.boat(t:number,id:number?):(number,number,number,number,number)
    local a=t*math.pi/45+((id or 1)-1)*2*math.pi/3
    return -66+32*math.cos(a),-28+6.7*math.sin(a),0.075*math.sin(1.7*t),0.04*math.sin(1.17*t),0.019*math.sin(1.7*t+1)
end
function Route.minutes(seconds:number,shift:number):number
    return (840+seconds+shift)%1440
end
function Route.morning(seconds:number):number
    return (420-840-seconds)%1440
end
return Route
