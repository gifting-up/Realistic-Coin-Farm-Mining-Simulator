-- Координаты в stud относительно гаража. Сеть передаёт только оборудование.
-- Каждый свободный пролёт заканчивается на штекере, втулке или клипсе.
local Cables={}
local v=Vector3.new
local step=1/60
local function clip(p,obstacles,r)
    for _,box in obstacles do
        local lo,hi=box[1],box[2]
        if p.X<=lo.X-r or p.X>=hi.X+r or p.Y<=lo.Y-r or p.Y>=hi.Y+r or p.Z<=lo.Z-r or p.Z>=hi.Z+r then continue end
        local dx=math.min(p.X-lo.X,hi.X-p.X)
        local dy=math.min(p.Y-lo.Y,hi.Y-p.Y)
        local dz=math.min(p.Z-lo.Z,hi.Z-p.Z)
        if dy<=dx and dy<=dz then
            p=v(p.X,if 2*p.Y<lo.Y+hi.Y then lo.Y-r else hi.Y+r,p.Z)
        elseif dx<=dz then
            p=v(if 2*p.X<lo.X+hi.X then lo.X-r else hi.X+r,p.Y,p.Z)
        else
            p=v(p.X,p.Y,if 2*p.Z<lo.Z+hi.Z then lo.Z-r else hi.Z+r)
        end
    end
    return p
end
function Cables.chain(a,b,slack,r,boxes,bias)
    local n=math.clamp(math.ceil((b-a).Magnitude/0.32),5,11)
    local length=(b-a).Magnitude*(1+slack)
    local q={x={},old={},n=n,length=length,r=r,boxes=boxes or {},mass=length*0.09/n,
        friction={},quiet=0,sleep=false,acc=0,steps=0}
    for i=0,n do
        local f=i/n
        local p=a+(b-a)*f+(bias or v(0,-0.05,0))*(4*f*(1-f))
        q.x[i],q.old[i]=p,p
    end
    return q
end

local function solve(q,a,b,touches,dt)
    local x,old,n=q.x,q.old,q.n
    x[0],x[n]=a,b
    -- Упругость к изгибу, вязкое сопротивление и сила тяжести.
    local force=v(0,-36*q.mass,0)
    local peak=0
    local contact=false
    for i=1,n-1 do
        local p=x[i]
        local bend=(old[i-1]+x[i+1]-p*2)*0.064
        local velocity=(p-old[i])*(if q.friction[i] then 0.18 else 0.896)
        q.friction[i]=false
        old[i]=p
        x[i]=p+velocity+bend+force*(dt*dt/q.mass)
    end
    old[0],old[n]=a,b
    -- При реальном переносе разъёма выдаём запас из втулки. На штатных
    -- маршрутах ограничение всегда равно исходной длине.
    local rest=math.max(q.length,(a-b).Magnitude)/n

    for pass=1,7 do
        for j=1,n do
            local i=if pass%2==1 then j else n+1-j
            local d=x[i]-x[i-1]
            local distance=d.Magnitude
            if distance<1e-6 then continue end
            local corr=d*((distance-rest)/distance*(if i==1 or i==n then 1 else 0.5))
            if i>1 then x[i-1]+=corr end
            if i<n then x[i]-=corr end
        end
        for i=1,n-1 do
            local p=x[i]
            if touches and pass<=3 then
                for _,hit in touches do
                    local d=p-hit.center
                    local depth=hit.radius+q.r-d.Magnitude
                    if depth>0 then
                        contact=true
                        local normal=if d.Magnitude<0.0001 then v(1,0,0) else d*(1/d.Magnitude)
                        p+=normal*math.min(0.055,depth)
                    end
                end
            end
            local hit=clip(p,q.boxes,q.r)
            if hit.Y>p.Y then q.friction[i]=true end
            x[i]=hit
        end
    end
    for i=1,n-1 do peak=math.max(peak,(x[i]-old[i]).Magnitude) end
    q.quiet=if peak<0.00045 then q.quiet+1 else 0
    q.sleep=q.quiet>=12
    q.contacts=if contact then touches else nil
    q.steps+=1
end
function Cables.advance(q,dt,a,b,touches)
    if dt<=0 then return false end
    local moved=(q.x[0]-a).Magnitude>0.0001 or (q.x[q.n]-b).Magnitude>0.0001
    if moved then q.sleep=false; q.quiet=0 end
    if q.sleep and touches then
        local changed=q.contacts~=nil and #q.contacts~=#touches
        for i,hit in touches do
            local old=q.contacts and q.contacts[i]
            if not old or (hit.center-old.center).Magnitude>0.004 or hit.radius~=old.radius then
                changed=true
                break
            end
        end
        if not changed then return false end
        if q.contacts then q.sleep=false; q.quiet=0 end
        for _,hit in touches do
            for i=1,q.n-1 do
                if (q.x[i]-hit.center).Magnitude<hit.radius+q.r then q.sleep=false; q.quiet=0; break end
            end
            if not q.sleep then break end
        end
    end
    if q.sleep and q.contacts and not touches then
        q.sleep=false
        q.quiet=0
    end
    if q.sleep then return false end
    q.acc=math.min(q.acc+dt,step*4)
    local before=q.steps
    while q.acc>=step and not q.sleep do
        q.acc-=step
        solve(q,a,b,touches,step)
    end
    return before~=q.steps
end

local black,blue,grey=Color3.fromRGB(28,32,39),Color3.fromRGB(39,92,139),Color3.fromRGB(66,74,85)
-- Проводка, попадающая за границу стола, проходит в заднем зазоре
-- между столом (−11,775) и стеной (−12). Радиусы включены в ограничители.
local function layout(link)
    local wall={v(-16,0,-13),v(16,14,-12)}
    local floor={v(-16,-1,-13),v(16,0.03,13)}
    local left={v(-16,0,-12),v(-15.5,14,13)}
    local exposed={wall,floor,left}
    link("power","routerDC","adapter",0.042,black,0.058,exposed,v(0.28,0,0.14))
    for i,x in {-6,5.5} do
        local function key(s) return s..i end
        local function box(x0,y0,z0,x1,y1,z1)
            return {v(x+x0,y0,z0),v(x+x1,y1,z1)}
        end
        local desk=box(-4.25,2.825,-11.775,4.25,3.175,-7.425)
        local tower=box(-4.07,3.18,-11.61,-1.79,7.84,-7.59)
        local tray=box(-3.1,2.39,-11.55,3.1,2.825,-11)
        local rear={wall,floor,desk,tray,tower}
        -- Направляющая над задней кромкой оставляет запас и для прямого
        -- отрезка между узлами при огибании угла столешницы.
        local guide=box(-4.25,2.77,-11.792,4.25,3.59,-11.31)
        guide.clearance=true
        local chase={wall,floor,desk,tray,tower,guide}
        local top={desk,wall,tower,box(-1.61,3.175,-9.79,4.07,3.203,-7.57),
            box(-0.12,3.175,-11.235,1.96,3.34,-10.065),
            box(-1.54,4.08,-10.93,3.39,7.1,-10.45),
            box(-1.11,3.203,-9.09,2.83,3.49,-7.85)}
        link(key("keyboard"),key("keys"),key("comb"),0.032,black,0.041,top,v(-0.06,0.07,-0.19))
        link(key("mouse"),key("mouse"),key("comb"),0.032,grey,0.063,top,v(-0.066,0.04,-0.155))
        link(key("bundle"),key("comb"),key("hub"),0.043,black,0.016,top,v(0.09,0.04,0))
        link(key("screen"),key("display"),key("hub"),0.038,black,0.052,top,v(0.13,0,-0.21))
        if i==1 then
            table.insert(top,box(3.3,3.175,-10.87,4.22,4.79,-9.95))
            link("pulse","pulse","hub1",0.032,grey,0.044,top,v(0,0,-0.19))
        end
        link(key("mains"),key("ac"),key("supply"),0.042,black,0.08,rear,v(0.08,0,0))
        link(key("bus"),key("usbClip"),key("usb"),0.044,grey,0.019,chase,v(0.21,0,0))
        link(key("patch"),key("patch"),key("elbow"),0.042,blue,0.045,exposed,v(0.29,0,0))
        link(key("feed"),key("elbow"),key("tie"),0.042,blue,0.028,rear,v(0.23,0,0.08))
        link(key("tail"),key("lanClip"),key("lan"),0.042,blue,0.016,chase,v(-0.18,0,0))
        -- Каналы с клипсами не колеблются.
        link(key("under"),key("under"),key("usbClip"),0.044,grey,0,{
            v(x+2.42,2.64,-10.96),v(x+2.42,2.56,-11.055),v(x+2.42,2.56,-11.174),
            v(x+2.334,2.56,-11.26),v(x-2.864,2.56,-11.26),v(x-2.95,2.56,-11.346),
            v(x-2.95,2.56,-11.774),v(x-2.95,2.646,-11.86)})
        link(key("conduit"),key("tie"),key("lanClip"),0.042,blue,0,{})
    end
end
Cables.layout=layout

local function segment(folder,id,color)
    local p=Instance.new("Part")
    p.Name=id
    p.Shape=Enum.PartType.Cylinder
    p.Color,p.Material=color,Enum.Material.SmoothPlastic
    p.Anchored=true
    p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
    p.Parent=folder
    return p
end
local function draw(line,origin)
    local points=line.q and line.q.x or line.fixed
    for i,p in line.parts do
        local a,b=points[i-1],points[i]
        local delta=b-a
        local length=delta.Magnitude
        p.Size=v(math.max(0.01,length+line.r*0.44),line.r*2,line.r*2)
        if length>1e-6 then
            p.CFrame=CFrame.lookAt(origin+(a+b)*0.5,origin+b)*CFrame.Angles(0,math.pi/2,0)
        end
    end
end
-- Единственный владелец видимых пролётов для своего участка. Смена слота,
-- распаковка и сброс игры меняют только связи затронутых разъёмов.
function Cables.new()
    local ports,lines,subscriptions={},{},{}
    local model,folder,origin
    local dirty,elapsed=true,0
    local function remove(line)
        for _,p in line.parts do p:Destroy() end
    end
    local function wire(id,start,finish,r,color,slack,boxes,bias)
        local a,b=ports[start],ports[finish]
        local old=lines[id]
        if old then
            if old.a==a and old.b==b then return end
            remove(old)
            lines[id]=nil
        end
        if not a or not b then return end
        local from,to=a.Position-origin,b.Position-origin
        local line={a=a,b=b,r=r,parts={}}
        local n
        if slack>0 then
            line.q=Cables.chain(from,to,slack,r,boxes,bias)
            n=line.q.n
        else
            line.fixed={[0]=from}
            for _,p in boxes do table.insert(line.fixed,p) end
            table.insert(line.fixed,to)
            n=#line.fixed
        end
        for j=1,n do line.parts[j]=segment(folder,id,color) end
        lines[id]=line
        draw(line,origin)
    end
    local function changed(p,added)
        if not p:IsA("BasePart") then return end
        local id=p:GetAttribute("WirePort")
        if id and (added or ports[id]==p) then
            ports[id]=if added then p else nil
            dirty=true
        end
    end
    local function bind(owner,base)
        if model==owner then return end
        for _,connection in subscriptions do connection:Disconnect() end
        table.clear(subscriptions)
        table.clear(ports)
        table.clear(lines)
        if folder then folder:Destroy(); folder=nil end
        model,origin=owner,base
        if not owner then return end
        folder=Instance.new("Folder")
        folder.Name="LocalHarness"
        folder.Parent=workspace
        subscriptions[1]=owner.DescendantAdded:Connect(function(p) changed(p,true) end)
        subscriptions[2]=owner.DescendantRemoving:Connect(function(p) changed(p,false) end)
        for _,p in owner:GetDescendants() do changed(p,true) end
        dirty=true
    end
    local function stepAll(dt,cam,character,eco,paused)
        if not model then return end
        if dirty then layout(wire); dirty=false end
        local far=cam and (cam-origin-v(0,4,-9)).Magnitude>(if eco then 27 else 52)
        if far then
            if folder.Parent then folder.Parent=nil end
            return
        end
        if not folder.Parent then folder.Parent=workspace end
        if paused then elapsed=0; return end
        elapsed+=dt
        if elapsed<(if eco then 1/30 else step) then return end
        local hits={}
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if root and (root.Position-origin-v(-2,4,-10)).Magnitude<19 then
            for _,name in {"LeftHand","RightHand","Left Arm","Right Arm","HumanoidRootPart","LeftFoot","RightFoot","Left Leg","Right Leg"} do
                local limb=character:FindFirstChild(name)
                if limb then
                    table.insert(hits,{center=limb.Position-origin,radius=math.min(1.05,limb.Size.Magnitude*0.39)})
                end
            end
        end
        for _,line in lines do
            local q=line.q
            if not q then continue end
            local a,b=line.a.Position-origin,line.b.Position-origin
            if cam and (cam-origin-a).Magnitude>(if eco then 14 else 26) and q.sleep then continue end
            local close=false
            for _,hit in hits do
                if (hit.center-a).Magnitude<q.length+hit.radius+q.r then close=true; break end
            end
            if Cables.advance(q,elapsed,a,b,if close then hits else nil) then draw(line,origin) end
        end
        elapsed=0
    end
    return {bind=bind,step=stepAll,lines=lines}
end
return Cables
