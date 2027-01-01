--!strict
-- Две прямые и две полуокружности. Путь задан в единицах конструктора, габариты — в stud.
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
-- Меняется только вагон. Колея, радиус и масштаб всего района остаются прежними.
Route.car={width=7.2,length=22,height=7.7,door=5.1,bogie=6.1,base=Route.lift+2.23*Route.scale}
Route.stop={width=7.0,length=22,gap=8.2,level=Route.car.base+0.52,stair=0.88}
Route.distances={} :: {number}
for i=1,#Route.stations do Route.distances[i]=Route.start+(i-1)*Route.interval end
-- Hof остаётся на стороне мастерской. Противоположный перрон потребовал бы перехода через пути.
-- Обе лестницы между кромкой воды (−32) и границей коридора перед воротами (−4,5).
Route.distances[1]=(Route.originZ+18.25)/Route.scale-27
function Route.stationDistance(i:number):number
    return Route.distances[i]
end
function Route.eta(t:number,i:number):number
    local period=Route.dwell+Route.travel
    local remaining=((i-1)*period-t)%(period*#Route.stations)
    -- После начала закрытия посадка возможна только на следующем круге.
    return if remaining>period*#Route.stations-Route.dwell+0.7 then 0 else math.ceil(remaining)
end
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
    local start=Route.stationDistance(stop+1)
    local distance=(Route.stationDistance((stop+1)%#Route.stations+1)-start)%Route.length
    return (start+eased*distance)%Route.length,stop+1,math.max(0,Route.dwell-dt)
end

-- Серверный пассажир и клиентский вагон используют одну хорду между тележками.
function Route.chord(s:number):(number,number,number,number)
    local pitch=Route.car.bogie/Route.scale
    local ax,az=Route.point(s+pitch)
    local bx,bz=Route.point(s-pitch)
    return (ax+bx)/2,(az+bz)/2,ax,az
end
function Route.passenger():(number,number,number)
    return Route.car.width/3.62*1.04,Route.car.height/3.77*1.21+1,Route.car.length/10.8*1.7
end

function Route.crossing(s:number,at:number,waitTime:number?):number
    local delta=(at-s+Route.half)%Route.length-Route.half
    if delta<0 then return math.clamp((delta+13)/5,0,1) end
    -- Не перекрываем улицу на всю 30-секундную стоянку.
    local afterStation=Route.length
    for _,start in Route.distances do afterStation=math.min(afterStation,(at-start)%Route.length) end
    if delta>afterStation+1e-5 then return 0 end
    if afterStation<13 then return math.clamp((4-(waitTime or 0))/3,0,1) end
    return math.clamp((math.min(21,afterStation)-delta)/8,0,1)
end

function Route.platform(index:number):(number,number,number)
    local x,z=Route.point(Route.stationDistance(index))
    local side=if x<Route.center then -1 else 1
    return x+side*Route.stop.gap/Route.scale,z,side
end
function Route.landing(i:number):(number,number,number)
    local x,z,side=Route.platform(i)
    return Route.originX+Route.scale*x,Route.originZ+Route.scale*z,side
end
function Route.disembark(i:number):(number,number)
    local x,z,side=Route.landing(i)
    return x-side*1.25,z+7
end
function Route.open(t:number):boolean
    local dt=t%(Route.dwell+Route.travel)
    return dt>=0.65 and dt<Route.dwell-0.7
end
function Route.stage(t:number):string
    local dt=t%(Route.dwell+Route.travel)
    if dt<0.65 then return "opening" end
    if Route.open(t) then return "boarding" end
    if dt<Route.dwell then return "closing" end
    return if dt>=Route.dwell+Route.travel-5 then "approach" else "moving"
end
function Route.door(t:number):number
    local dt=t%(Route.dwell+Route.travel)
    local u=math.clamp(math.min(dt/0.65,(Route.dwell-dt)/0.7),0,1)
    return u*u*(3-2*u)
end
-- Смещение створки снаружи вдоль борта, в stud.
function Route.leaf(t:number,side:number):(number,number)
    local q=Route.door(t)
    return -0.10*q,side*q*(Route.car.door/2+0.08)
end
-- Размеры рабочего корпуса и консервативный габарит с мотором, вёслами и кранцами.
-- Первые три судна ходят в открытой западной акватории, остальные швартуются вне фарватера.
local basin={x=-113,z=-59.6,rx=39,rz=10.4}
Route.fleet={
    {routeId="launch",phase=0,speed=1/90,bounds=basin,width=5.91,length=14.52,beam=6.8,span=17.4,draft=0.81},
    {routeId="tender",phase=0.34,speed=1/90,bounds=basin,width=4.69,length=11.02,beam=4.8,span=13.4,draft=0.58},
    {routeId="cutter",phase=0.67,speed=1/90,bounds=basin,width=5.64,length=16.14,beam=5.7,span=16.3,draft=0.76},
    {routeId="rowboat",phase=0,speed=0,bounds={x=-95,z=-38,rx=0,rz=0},width=3.1,length=8.8,beam=7.2,span=9.4,draft=0.39},
    {routeId="bus",phase=0.25,speed=0,bounds={x=132,z=-46,rx=0,rz=0},width=6.2,length=18.6,beam=6.7,span=19.2,draft=0.91},
    {routeId="tug",phase=0.25,speed=0,bounds={x=-123,z=-37,rx=0,rz=0},width=5.4,length=13.4,beam=6.1,span=14.5,draft=0.92},
}
function Route.boat(t:number,id:number?):(number,number,number,number,number)
    local boat=Route.fleet[id or 1]
    local bounds=boat.bounds
    local a=2*math.pi*(boat.speed*t+boat.phase)
    if boat.speed==0 then return bounds.x,bounds.z,0,0,0 end
    return bounds.x+bounds.rx*math.cos(a),bounds.z+bounds.rz*math.sin(a),
        0.075*math.sin(24*a),0.04*math.sin(17*a),0.019*math.sin(24*a+1)
end
-- Абсолютное время личного города. Смещение слота добавляет вызывающий код ровно один раз.
function Route.poseAt(t:number,id:string|number):CFrame
    local v=Vector3.new
    if id=="T1" then
        local x,z,fx,fz=Route.chord(Route.tram(t))
        local base=v(Route.originX,Route.car.base,Route.originZ)
        return CFrame.lookAt(base+v(x,0,z)*Route.scale,base+v(fx,0,fz)*Route.scale)
    end
    assert(type(id)=="number")
    local boat=Route.fleet[id]
    local x,z,lift,roll,pitch=Route.boat(t,id)
    local a=2*math.pi*(boat.speed*t+boat.phase)
    local direction=if boat.speed==0 then v(math.sin(a),0,-math.cos(a))
        else v(-boat.bounds.rx*math.sin(a),0,boat.bounds.rz*math.cos(a))
    local p=v(x,Route.water+lift,z)
    return CFrame.lookAt(p,p+direction)*CFrame.Angles(pitch,0,roll)
end
function Route.minutes(seconds:number,shift:number):number
    return (840+seconds+shift)%1440
end
function Route.morning(seconds:number):number
    return (420-840-seconds)%1440
end
return Route
