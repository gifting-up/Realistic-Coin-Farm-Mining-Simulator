--!strict
-- Две прямые и две полуокружности. Путь задан в единицах конструктора, габариты — в stud.
local Route={radius=22, straight=222, head=-21, dwell=30, travel=24, gauge=2.46}
Route.half=Route.straight+math.pi*Route.radius
Route.length=2*Route.half
Route.sleep=6
Route.stations={"Hof","Ufer","Garten","Zentrum","Markt","Seepark"}
-- Путь в координатах конструктора, город в stud. Уровень воды −4.
Route.scale=1.65
Route.lift=-1.5
Route.originX,Route.originZ=19.45,76.35
Route.spacing=512
Route.water=-4
Route.street=-212
Route.crossZ=(Route.street-Route.originZ)/Route.scale
Route.center=8+Route.radius
Route.townScale=1.8
Route.bridges={-52,68,155}
-- Ось кольца отодвинута от ворот на 0,65 stud. Масштаб города прежний.
Route.track={west=Route.originX+8*Route.scale,east=Route.originX+(8+2*Route.radius)*Route.scale,
    railTop=Route.lift+1.43*Route.scale,bed=8.24,refuge=7.55,inside=4.75}
Route.car={
    width=7.9,length=23.2,height=8.32,door=5.5,doorTop=7.42,deck=0.23,
    bogie=6.9,wheelRadius=0.65,wheelPitch=0.81,base=Route.track.railTop+1.55,
    seatX=2.36,seatTop=1.95,seatRows={-4.34,3.83,6.85,9.87},cabDepth=4.45,
    seatWidth=1.98,seatDepth=1.72,backHeight=2.32,collector=11.11,
}
local car=Route.car
Route.stop={width=7.4,length=car.length,gap=car.width/2+0.52+3.7,level=car.base+car.deck,stair=0.70}
Route.gate={halfRoad=4.45,offset=car.width/2+3.1,span=8.53}
Route.camera={height=car.height+6.6,behind=(car.length/2+7.6)/Route.scale,inside=5.37}
Route.distances={} :: {number}
-- Оставляем перроны у прежних тротуаров, начало обеих дуг отодвинуто
-- на 9,9 stud. Так хвост длинного кузова покидает перрон до поворота.
-- На Hof все ступени между берегом (−32) и проходом у гаража (−4,5).
local stationZ={-18.25,-141.51327,-295.02654,-294.9,-141.38673,12.12654}
for i,z in stationZ do
    local along=Route.head+(Route.originZ-z)/Route.scale
    Route.distances[i]=if i<=3 then along else Route.half+Route.straight-along
end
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
    local x,z=8,Route.head-d
    if d>Route.straight then
        local a=(d-Route.straight)/Route.radius
        x=Route.center-Route.radius*math.cos(a)
        z=Route.head-Route.straight-Route.radius*math.sin(a)
    end
    if second then return 2*Route.center-x,2*Route.head-Route.straight-z end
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
    return car.seatX,car.seatTop+1,car.seatRows[2]
end

function Route.crossing(s:number,at:number,waitTime:number?):number
    local delta=(at-s+Route.half)%Route.length-Route.half
    -- Шлагбаум опущен, пока над дорогой находится хотя бы один конец вагона.
    local limit=(car.length/2+Route.gate.halfRoad+1.9)/Route.scale
    if delta<0 then return math.clamp((delta+limit+5)/5,0,1) end
    -- Не перекрываем улицу на всю 30-секундную стоянку.
    local afterStation=Route.length
    for _,start in Route.distances do afterStation=math.min(afterStation,(at-start)%Route.length) end
    if delta>afterStation+1e-5 then return 0 end
    if afterStation<limit+2 then return math.clamp((4-(waitTime or 0))/3,0,1) end
    local begin=math.min(limit+12,afterStation)
    return math.clamp((begin-delta)/(begin-limit),0,1)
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
-- Опорные плоскости дверного полотна и кресел общие у картинки и физики.
function Route.doorFrame(side:number):CFrame
    return CFrame.new(-car.width/2-0.09,(car.deck+car.doorTop)/2,side*car.door/4)
end
function Route.chair(side:number,z:number):(CFrame,CFrame)
    local seat=CFrame.new(side*car.seatX,car.seatTop-0.18,z)
    local back=CFrame.new(side*car.seatX,car.seatTop+car.backHeight/2,z+car.seatDepth/2-0.09)
    return seat,back
end
-- Размеры рабочего корпуса и консервативный габарит с мотором, вёслами и кранцами.
-- Первые три судна ходят в открытой западной акватории, остальные швартуются вне фарватера.
local basin={x=-117,z=-60.8,rx=45,rz=9.6}
-- Секции надстройки над палубой. Ось Z идёт от носа к корме.
Route.cabins={
    [1]={width=4.54,length=5.75,z=-1.42,top=5.64},
    [5]={width=5.86,length=14.4,z=-0.65,top=7.08},
    [6]={width=4.4,length=5.5,z=-2.3,top=5.98},
}

Route.fleet={
    {routeId="launch",phase=0,speed=1/90,bounds=basin,width=5.91,length=14.52,beam=6.8,span=20.0,bow=2.52,stern=1.39,draft=0.81},
    {routeId="tender",phase=0.34,speed=1/90,bounds=basin,width=4.69,length=11.02,beam=4.9,span=16.2,bow=2.37,stern=1.13,draft=0.58},
    {routeId="cutter",phase=0.67,speed=1/90,bounds=basin,width=5.64,length=16.14,beam=5.96,span=22.3,bow=2.91,stern=0,draft=0.76},
    {routeId="rowboat",phase=0,speed=0,bounds={x=-95,z=-38,rx=0,rz=0},width=3.1,length=8.8,beam=7.2,span=11.6,bow=1.25,stern=0,draft=0.39},
    {routeId="bus",phase=0.25,speed=0,bounds={x=132,z=-46,rx=0,rz=0},width=6.2,length=18.6,beam=6.7,span=22.0,bow=1.52,stern=0,draft=0.91},
    {routeId="tug",phase=0.25,speed=0,bounds={x=-123,z=-37,rx=0,rz=0},width=5.4,length=13.4,beam=6.35,span=17.5,bow=1.89,stern=0,draft=0.92},
}
-- Отрицательная Z указывает к носу. Левый и правый клинья в сумме
-- образуют треугольник. У WedgePart длинная вертикальная грань сзади.
function Route.prow(id:number,k:number):(CFrame,CFrame,number)
    local boat=Route.fleet[id]
    local x,z=k*boat.width/4,-(boat.length+boat.bow)/2
    local wedge=CFrame.new(x,0,z)*CFrame.Angles(0,0,-k*math.pi/2)
    local rim=CFrame.new(x,boat.draft+0.6,z)*CFrame.Angles(0,k*math.atan(boat.width/(2*boat.bow)),0)
    return wedge,rim,math.sqrt((boat.width/2)^2+boat.bow^2)
end
-- Две прямые и два плавных разворота вместо острых концов эллипса.
-- Вектор касательной вычисляется на той же дуге, что и центр судна.
function Route.boat(t:number,id:number?):(number,number,number,number,number,number,number)
    local boat=Route.fleet[id or 1]
    local bounds=boat.bounds
    local phase=(boat.speed*t+boat.phase)%1
    local a=2*math.pi*phase
    if boat.speed==0 then return bounds.x,bounds.z,0,0,0,math.sin(a),-math.cos(a) end
    local r=bounds.rz
    local run=2*(bounds.rx-r)
    local half=run+math.pi*r
    local s=phase*2*half
    local side=if s>=half then -1 else 1
    s=s%half
    local x,z,dx,dz=s-run/2,-r,1,0
    if s>run then
        local angle=(s-run)/r
        dx,dz=math.cos(angle),math.sin(angle)
        x,z=run/2+r*dz,-r*dx
    end
    return bounds.x+side*x,bounds.z+side*z,
        0.075*math.sin(24*a),0.04*math.sin(17*a),0.019*math.sin(24*a+1),side*dx,side*dz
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
    local x,z,lift,roll,pitch,dx,dz=Route.boat(t,id)
    local direction=v(dx,0,dz)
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
