-- Координаты и смена поз на имитации. Проверять анимацию Motor6D и внешность нужно в движке.
local graph=CityLayout.graph(Route)
local base=v(Route.spacing*3,0,0)
local step=Residents.new(base,Route,CityLayout,graph)
local folder=one("Name","TsyurizResidents")
local count=#items
local styles={}
local function resident(id) return one("Name","Resident"..id) end
local function loc(id) return resident(id).PrimaryPart.CFrame.Position-base end
for i=1,12 do
    local actor=resident(i)
    assert(not styles[actor.Style])
    styles[actor.Style]=true
    assert(actor.PrimaryPart.Anchored and actor.PrimaryPart.Name=="HumanoidRootPart")
    local body={}
    for _,obj in actor:GetChildren() do
        if obj.ClassName=="Part" then
            body[obj.Name]=obj
            assert(not obj.CanCollide and not obj.CanQuery and not obj.CanTouch)
        end
    end
    for _,name in {"Left Arm","Right Arm","Left Leg","Right Leg","Head","Torso"} do assert(body[name],name) end
end
assert(#find("Name","Neck")==12 and #find("Name","Right Shoulder")==12)
assert(#find("Role","Vendor")==4 and #find("Role","Passenger")==2)
assert(#find("Role","Mechanic")==2 and #find("Role","Shopper")==4)
function workspace:Raycast(eye,direction)
    for _,shop in CityLayout.shops do
        if math.abs(eye.X-base.X-shop.center.x)<4 then
            local counter=shop.counter.z+1.1
            if eye.Z>counter and eye.Z+direction.Z<=counter then return true end
        end
    end
end
for i,id in {"grocery","toys","clothes","hardware"} do
    local site=CityLayout.shops[id]
    local eye=base+v(site.center.x,3,site.center.z+6)
    step(i*100,eye,false)
    local p=loc(i)
    assert(p.Z<site.counter.z and math.abs(p.X-site.center.x)<4.7)
    assert(resident(i).Parent==folder and resident(i+8).Parent==folder)
    local outside,inside,waited=false,false,false
    local prev
    for k=1,260 do
        step(i*100+k*0.25,eye+v(9,0,0),false)
        local pos=loc(i+8)
        assert(not CityLayout.inRiver(pos.X,-5,pos.Z))
        assert(not CityLayout.intersects(CityLayout.gate,pos.X,pos.Z,pos.X,pos.Z,1))
        assert(math.abs(pos.X-Route.track.west)>5 and math.abs(pos.X-Route.track.east)>5)
        if pos.Z<site.entrance.z then
            inside=true
            assert(math.abs(pos.X-site.entrance.x)<0.2)
            if prev and (prev-pos).Magnitude<0.001 then waited=true end
        else
            outside=true
        end
        prev=pos
    end
    assert(inside and outside and waited,id)
end
for n,station in {1,4} do
    local x,z=Route.landing(station)
    step(n*100,base+v(x,4,z),false)
    local p=loc(n+4)
    assert(math.abs(p.X-x)<Route.stop.width/2-1.6 and math.abs(p.Z-z)<Route.stop.length/2-1.6)
    assert(not CityLayout.intersects(CityLayout.gate,p.X,p.Z,p.X,p.Z,1.5))
    local tx,tz=Route.disembark(station)
    assert((tx-p.X)^2+(tz-p.Z)^2>6)
end
for i,site in CityLayout.piers do
    local eye=base+v(site.center.x+8,3,site.center.z)
    local onDeck,onBank=false,false
    for k=0,120 do
        step(800+0.25*k,eye,false)
        local p=loc(i+6)
        assert(math.abs(p.X-site.center.x)<0.1)
        if p.Z<CityLayout.river.front then
            assert(math.abs(p.Z-site.center.z)<=site.size.z/2)
            onDeck=true
        else onBank=true end
    end
    assert(onDeck and onBank)
end
-- При преграде на проходе к причалу механик уходит назад, без прыжка через препятствие.
local eye=base+v(-100,3,-32)
step(0,eye,false)
local obstacle=false
function workspace:Raycast(origin,delta)
    if obstacle and math.abs(origin.X-base.X+107)<1 then return true end
end
local reversal=false
for k=1,240 do
    local t=k*0.1
    local before=loc(7)
    step(t,eye,false)
    local current=loc(7)
    if math.abs(current.Z-before.Z)>0.1 and current.Z< -29 and current.Z> -34 then
        obstacle=true
        step(t+0.1,eye,false)
        local turn=loc(7)
        obstacle=false
        step(t+0.2,eye,false)
        local after=loc(7)
        assert((turn-current).Magnitude<0.4 and (after-turn).Magnitude<0.4)
        assert((current.Z-before.Z)*(after.Z-turn.Z)<0)
        reversal=true
        break
    end
end
assert(reversal)
local hair=one("Name","Resident7")
local cap
for _,o in hair:GetChildren() do if o.Name=="Cap" then cap=o end end
assert(cap.LocalTransparencyModifier==0)
step(40000,eye+v(55,0,0),true)
assert(cap.LocalTransparencyModifier==1 and hair.Parent==folder)
local paused=hair.PrimaryPart.CFrame
step(40000,eye,true)
assert(hair.PrimaryPart.CFrame==paused)
step(40100,eye+v(120,0,0),true)
assert(hair.Parent==nil)
step(40200,eye,false)
assert(cap.LocalTransparencyModifier==0 and hair.Parent==folder and #items==count)
local reduced=Residents.new(Vector3.zero,Route,CityLayout,graph,false)
reduced(1,v(0,3,-10),false)
assert(folder.destroyed and #find("Role","Vendor")==4 and #find("Role","Passenger")==4)
