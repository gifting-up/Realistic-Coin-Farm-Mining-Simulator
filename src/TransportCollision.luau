-- Серверные оболочки. Одна закреплённая основа на судно/вагон, остальные части
-- следуют за ней через сварку. Позиции не интегрируются из прошлых кадров.
local CityLayout=require(game:GetService("ReplicatedStorage"):WaitForChild("CityLayout"))
local TransportCollision={}
local v,cf=Vector3.new,CFrame.new

function TransportCollision.new(parent,path,offset)
    local fleet={}
    local function vehicle(id,x,y,z)
        local start=path.poseAt(0,id)+offset
        local m=Instance.new("Model")
        m.Name="Collision_"..id
        local function block(name,w,h,d,at,kind)
            local p=Instance.new(kind or "Part")
            p.Name=name
            p.Size=v(w,h,d)
            p.Transparency=1
            p.CastShadow=false
            p.CanCollide=true
            p.CanTouch=false
            p.Anchored=not at
            p.Massless=at~=nil
            p.CFrame=if at then start*at else start
            p.Parent=m
            if at then
                local weld=Instance.new("Weld")
                weld.C0=at
                weld.Part0=m.PrimaryPart
                weld.Part1=p
                weld.Parent=p
                return weld
            end
            return p
        end
        local root=block(if id=="T1" then "TramFloor" else "Hull",x,y,z)
        m.PrimaryPart=root
        fleet[id]=root
        m.Parent=parent
        return block
    end
    local car=path.car
    local w,h,d=car.width,car.height,car.length
    local block=vehicle("T1",w,2*car.deck,d)
    block("ClosedSide",0.22,h,d,cf(w/2-0.11,h/2,0))
    block("DriverCab",w-0.4,h-0.4,car.cabDepth,cf(0,h/2,(-d+car.cabDepth)/2))
    block("TramRoof",w,0.34,d,cf(0,h-0.17,0))
    block("Lintel",0.23,h-car.doorTop,car.door,cf(-w/2+0.11,(h+car.doorTop)/2,0))
    local doors={}
    for _,k in {-1,1} do
        block("EndWall",w,h,0.28,cf(0,h/2,k*(d/2-0.14)))
        block("EntrySide",0.22,h,(d-car.door)/2,cf(-w/2+0.11,h/2,k*(d+car.door)/4))
        local base=path.doorFrame(k)
        local joint=block("DoorLeaf",0.16,car.doorTop-car.deck,car.door/2,base)
        table.insert(doors,{joint=joint,base=base,dir=k})
        for _,z in car.seatRows do
            local seat,back=path.chair(k,z)
            block("PassengerSeat",car.seatWidth,0.36,car.seatDepth,seat)
            block("SeatBack",car.seatWidth,car.backHeight,0.2,back)
        end
    end
    for i,boat in path.fleet do
        local sw,sd,draft=boat.width,boat.length,boat.draft
        local add=vehicle(i,sw,draft*2,sd)
        add("BoatDeck",sw,0.2,sd,cf(0,draft+0.1,0))
        for _,k in {-1,1} do
            add("Gunwale",0.2,0.8,sd-0.2,cf(k*(sw/2-0.1),draft+0.6,-0.1))
            local wedge,rim,edge=path.prow(i,k)
            add("BowHull",2*draft,sw/2,boat.bow,wedge,"WedgePart")
            add("BowDeck",0.2,sw/2,boat.bow,wedge+v(0,draft+0.1,0),"WedgePart")
            add("BowRail",0.15,0.8,edge,rim)
        end
        add("Stem",0.21,0.87,0.19,cf(0,draft+0.61,-sd/2-boat.bow))
        add("Transom",sw,0.8,0.2,cf(0,draft+0.6,sd/2-0.1))
        local cabin=path.cabins[i]
        if cabin then
            local deck=draft+0.2
            add("Wheelhouse",cabin.width,cabin.top-deck,cabin.length,cf(0,(cabin.top+deck)/2,cabin.z))
        end
        if i==1 then
            add("Outboard",1.78,2.85,1.39,cf(0,0,7.95))
        elseif i==2 then
            add("Helm",4.15,1.6,0.75,cf(0,1.58,-2.16))
            add("Windscreen",4.15,1.14,0.12,cf(0,2.95,-2.39))
            add("Outboard",1.5,2.29,1.17,cf(0,0,6.05))
        elseif i==3 then
            add("SailMast",0.3,12.9,0.3,cf(0,7.45,-1.11))
        elseif i==6 then
            add("CraneBase",1.2,4.4,1.2,cf(0,3.33,3))
        end
    end
    local lastTime,lastDoor
    local fromPlatform
    local function move(root,target)
        -- Присваиваем CFrame напрямую, в том числе при промотке ночи. Tween
        -- здесь провёл бы физическое тело через кварталы между двумя точками.
        if root.CFrame~=target then root.CFrame=target end
    end
    local function escape(root,target)
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
        root.CFrame=target
    end
    local function guardRail(player,root,pose,time,arrive,previous)
        local p=pose:ToObjectSpace(cf(root.Position)).Position
        if p.Y< -1.7 or p.Y>h+1 or math.abs(p.Z)>d/2+0.9 then return end
        local _,index,waitTime=path.tram(time)
        local stage=path.stage(time)
        if waitTime>0 then
            -- Пересечение порога с перрона считается посадкой только при
            -- полностью открытых дверях. Действие у табло доступно параллельно.
            if stage=="boarding" and math.abs(p.Z)<car.door/2-0.45
                and p.Y>car.deck+0.4 and p.Y<car.doorTop-0.4 then
                local across=p.X+w/2
                if across>=-3.8 and across<0 then fromPlatform=index end
                if previous==index and across>=0 and across<=1.4 then return index end
            elseif stage=="closing" and p.X>=-w/2-1.6 and p.X<=w/2+0.4 then
                arrive(player,index)
            elseif stage=="opening" and math.abs(p.X)<w/2 and math.abs(p.Z)<car.door/2 then
                arrive(player,index)
            end
        elseif math.abs(p.X)<w/2+0.85 then
            -- Подъезд и отправление защищают обе платформы. На лестницу
            -- нельзя вытолкнуть игрока на уровне земли внутри бетонной секции.
            local pos=root.Position-offset
            for _,station in {index,index%#path.stations+1} do
                local x,z=path.landing(station)
                if math.abs(pos.X-x)<13 and math.abs(pos.Z-z)<path.stop.length/2+path.stop.stair*3 then
                    arrive(player,station)
                    return
                end
            end
            local river=CityLayout.river
            local overWater=pos.Z<river.front and pos.Z>river.back
            local side=if p.X>0 and not overWater then 1 else -1
            local x=side*(w/2+1.9)
            escape(root,pose*cf(x,math.max(p.Y,1.7),p.Z))
        end
    end
    return function(player,time,screen,jump,arrive)
        if lastTime==time and not jump then return end
        local character=player and player.Character
        local root=screen=="walk" and character and character:FindFirstChild("HumanoidRootPart")
        local cab=path.poseAt(time,"T1")+offset
        local previous=if jump then nil else fromPlatform
        fromPlatform=nil
        local board
        if root and not root.Anchored then board=guardRail(player,root,cab,time,arrive,previous) end
        move(fleet.T1,cab)
        local q=path.door(time)
        if lastDoor~=q then
            for _,leaf in doors do
                local dx,dz=path.leaf(time,leaf.dir)
                leaf.joint.C0=leaf.base*cf(dx,0,dz)
            end
            lastDoor=q
        end
        for i,boat in path.fleet do
            if not lastTime or boat.speed~=0 then
                local pose=path.poseAt(time,i)+offset
                if root and not root.Anchored and boat.speed~=0 then
                    local p=pose:ToObjectSpace(cf(root.Position)).Position
                    if p.Y>=-boat.draft-1 and p.Y<boat.draft+1.7 and math.abs(p.X)<boat.width/2+0.55
                        and p.Z> -boat.length/2-boat.bow-0.6 and p.Z<boat.length/2+boat.stern+0.6 then
                        local target=pose*cf((if p.X>0 then 1 else -1)*(boat.width/2+2),p.Y,p.Z)
                        escape(root,target)
                    end
                end
                move(fleet[i],pose)
            end
        end
        lastTime=time
        return board
    end
end
return TransportCollision
