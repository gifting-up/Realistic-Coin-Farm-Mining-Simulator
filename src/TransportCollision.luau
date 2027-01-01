-- Серверные оболочки. Одна закреплённая основа на судно/вагон, остальные части
-- следуют за ней через сварку. Позиции не интегрируются из прошлых кадров.
local CityLayout=require(game:GetService("ReplicatedStorage"):WaitForChild("CityLayout"))
local TransportCollision={}
local v,cf=Vector3.new,CFrame.new

function TransportCollision.new(parent,path,offset)
    local fleet={}
    local function vehicle(id,x,y,z)
        local m=Instance.new("Model")
        m.Name="Collision_"..id
        local function block(name,w,h,d,at)
            local p=Instance.new("Part")
            p.Name=name
            p.Size=v(w,h,d)
            p.Transparency=1
            p.CastShadow=false
            p.CanCollide=true
            p.CanTouch=false
            p.Anchored=not at
            p.Massless=at~=nil
            p.CFrame=at or cf(0,0,0)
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
    local block=vehicle("T1",w,1.04,d)
    block("ClosedSide",0.26,h,d,cf(w/2-0.13,h/2,0))
    block("DriverCab",w-0.4,h-0.6,3.8,cf(0,h/2,-d/2+1.9))
    block("TramRoof",w,0.42,d,cf(0,h-0.21,0))
    local doors={}
    for _,k in {-1,1} do
        block("EndWall",w,h,0.29,cf(0,h/2,k*(d/2-0.145)))
        block("EntrySide",0.26,h,(d-car.door)/2,cf(-w/2+0.13,h/2,k*(d+car.door)/4))
        local base=cf(-w/2-0.09,3.55,k*car.door/4)
        local joint=block("DoorLeaf",0.16,6.45,car.door/2,base)
        table.insert(doors,{joint=joint,base=base,dir=k})
    end
    for i,boat in path.fleet do
        local sw,sd,draft=boat.width,boat.length,boat.draft
        local add=vehicle(i,sw,draft*2,sd)
        add("BoatDeck",sw,0.2,sd,cf(0,draft+0.1,0))
        if i==1 then
            add("Wheelhouse",4.54,4.1,5.75,cf(0,3,-1.42))
            add("Outboard",1.78,2.85,1.39,cf(0,0,7.95))
        elseif i==2 then
            add("Helm",4.15,2.14,0.75,cf(0,1.8,-2.16))
            add("Outboard",1.5,2.29,1.17,cf(0,0,6.05))
        elseif i==3 then
            add("SailMast",0.3,12.9,0.3,cf(0,7.45,-1.11))
        elseif i==5 then
            add("Wheelhouse",5.86,5.9,14.4,cf(0,4.03,-0.65))
        elseif i==6 then
            add("Wheelhouse",4.4,4.6,5.5,cf(0,3.42,-2.3))
            add("CraneBase",1.2,4.4,1.2,cf(0,3.33,3))
        end
    end
    local lastTime,lastDoor
    local function move(root,target)
        -- Присваиваем CFrame напрямую, в том числе при промотке ночи. Tween
        -- здесь провёл бы физическое тело через кварталы между двумя точками.
        root.CFrame=target
    end
    local function escape(root,target)
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
        root.CFrame=target
    end
    local function guardRail(player,root,pose,time,arrive)
        local p=pose:ToObjectSpace(cf(root.Position)).Position
        if p.Y< -1.7 or p.Y>h+1 or math.abs(p.Z)>d/2+0.9 then return end
        local _,index,waitTime=path.tram(time)
        local stage=path.stage(time)
        if waitTime>0 then
            -- Пеший вход не даёт статус пассажира. Освобождаем весь тамбур
            -- до того, как первая створка успеет упереться в аватара.
            if stage=="closing" and p.X>=-w/2-1.6 and p.X<=w/2+0.4 then arrive(player,index) end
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
        if root and not root.Anchored then guardRail(player,root,cab,time,arrive) end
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
                        and math.abs(p.Z)<boat.span/2+0.6 then
                        local target=pose*cf((if p.X>0 then 1 else -1)*(boat.width/2+2),p.Y,p.Z)
                        escape(root,target)
                    end
                end
                move(fleet[i],pose)
            end
        end
        lastTime=time
    end
end
return TransportCollision
