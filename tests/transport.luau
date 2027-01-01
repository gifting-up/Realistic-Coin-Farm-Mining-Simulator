-- Сборки Roblox здесь представлены таблицами. Сверяем размеры, матрицы,
-- ограничения посадки и действия сервера. Контакты Humanoid проверяются в движке.
local function close(a,b)
    return (a-b).Magnitude<0.001
end
local function child(root,id)
    for _,obj in root:GetChildren() do if obj.Name==id then return obj end end
    error(id)
end
local function under(root,id)
    for _,obj in root:GetChildren() do if obj.ClassName==id then return obj end end
    error(id)
end
local function assertPose(actual,expected)
    assert(close(actual.Position,expected.Position))
    for n=1,9 do assert(math.abs(actual.r[n]-expected.r[n])<0.0001) end
end

local function run(slot)
    local offset=v((slot-1)*Route.spacing,0,0)
    local root={Position=offset+v(0,4,0),Anchored=false}
    local human={Sit=false}
    local player={Character={
        FindFirstChild=function(_,name) if name=="HumanoidRootPart" then return root end end,
        FindFirstChildOfClass=function(_,class) if class=="Humanoid" then return human end end,
    }}
    local room=Room.new(slot,function() end,function() end,Farm,"ru-RU",Home,Route,District)
    local data=Farm.new()
    room.update(data)
    local district=child(room.model,"District")
    local body=child(district,"Collision_T1")
    local floor=body.PrimaryPart
    local cfg=Route.car
    assert(floor.Name=="TramFloor" and floor.Anchored and floor.Size.X==cfg.width and floor.Size.Z==cfg.length)
    local doors={}
    local counts={}
    for _,b in body:GetChildren() do
        assert(b.CanCollide and b.Transparency==1 and not b.CanTouch and not b.CastShadow)
        counts[b.Name]=(counts[b.Name] or 0)+1
        if b==floor then continue end
        local joint=under(b,"Weld")
        assert(not b.Anchored and b.Massless and joint.Part0==floor and joint.Part1==b)
        local p=joint.C0.Position
        if b.Name=="EntrySide" then
            assert(p.X<0 and math.abs(math.abs(p.Z)-b.Size.Z/2-cfg.door/2)<0.001)
        elseif b.Name=="ClosedSide" then
            assert(p.X>0 and b.Size.Z==cfg.length)
        elseif b.Name=="DoorLeaf" then
            assert(b.Size.Z==cfg.door/2 and b.Size.Y>6 and p.X<0)
            table.insert(doors,{joint=joint,base=joint.C0})
        end
    end
    assert(#doors==2 and counts.EntrySide==2 and counts.ClosedSide==1 and counts.EndWall==2)
    assert(counts.DriverCab==1 and counts.TramRoof==1)
    local hulls={}
    for i,boat in Route.fleet do
        local model=child(district,"Collision_"..i)
        local hull=model.PrimaryPart
        assert(hull.Name=="Hull" and hull.Anchored and hull.CanCollide)
        assert(close(hull.Size,v(boat.width,boat.draft*2,boat.length)))
        assert(child(model,"BoatDeck").CanCollide)
        if i==1 or i==5 or i==6 then assert(child(model,"Wheelhouse").CanCollide) end
        for _,b in model:GetChildren() do
            if b==hull then continue end
            assert(b.CanCollide and not b.Anchored and under(b,"Weld").Part0==hull)
        end
        hulls[i]=hull
    end
    local boards,exits={},{}
    for _,p in district:GetChildren() do
        if p.Name=="Timetable" then
            local attach=child(p,"boardAction")
            local prompt=under(attach,"ProximityPrompt")
            assert(attach.ClassName=="Attachment" and prompt.ClickablePrompt and prompt.MaxActivationDistance<=5.7)
            table.insert(boards,{at=p.Position+attach.Position,prompt=prompt})
        elseif p.Name=="PlatformSolid" then
            for _,a in p:GetChildren() do
                if a.Name=="returnAction" then
                    table.insert(exits,{at=p.Position+a.Position,prompt=under(a,"ProximityPrompt")})
                end
            end
        end
    end
    assert(#boards==6 and #exits==6)
    local initial=#items
    for i,station in Route.stations do
        local t=(i-1)*(Route.travel+Route.dwell)
        root.Position=boards[i].at
        assert(room.within(player,i,"board") and room.zone(player)==i)
        assert(not room.within(player,i%6+1,"board"))
        root.Anchored=true
        assert(not room.within(player,i,"board"))
        root.Anchored=false
        root.Position=boards[i].at+v(Route.spacing,0,0)
        assert(not room.within(player,i,"board"))
        root.Position=exits[i].at
        assert(room.within(player,i,"exit"))
        for _,dt in {0,0.325,0.65,7,29.3,29.65,30,39,47,51} do
            local time=t+dt
            root.Position=offset+v(0,3,0)
            room.transportStep(player,time,"walk",false)
            local target=Route.poseAt(time,"T1")+offset
            assertPose(floor.CFrame,target)
            for k,board in boards do
                assert(board.prompt.Enabled==(i==k and Route.open(time)),station)
                assert(exits[k].prompt.Enabled)
            end
            for k,hull in hulls do assertPose(hull.CFrame,Route.poseAt(time,k)+offset) end
            for _,leaf in doors do
                local dx,dz=Route.leaf(time,math.sign(leaf.base.Position.Z))
                local pos=leaf.joint.C0.Position
                assert(close(pos,leaf.base.Position+v(dx,0,dz)))
                local gap=math.abs(pos.Z)*2-cfg.door/2
                if Route.open(time) then assert(gap>=cfg.door)
                elseif dt>=30 or dt==0 then assert(math.abs(gap)<0.001) end
            end
            room.ride(player,time)
            assert(root.Anchored and human.Sit)
            assertPose(root.CFrame,target*CFrame.new(Route.passenger()))
            room.unseat(player)
            assert(not root.Anchored and not human.Sit)
        end
        -- Пешеход в проёме должен оказаться на платформе до начала движения.
        root.Position=((Route.poseAt(t+29.5,"T1")+offset)*CFrame.new(-cfg.width/2,3,0)).Position
        room.transportStep(player,t+29.5,"walk",false)
        local tx,tz=Route.disembark(i)
        assert(close(root.CFrame.Position,offset+v(tx,Route.stop.level+3.4,tz)),station)
        assert(root.AssemblyLinearVelocity==Vector3.zero and not human.Sit and not root.Anchored)
    end
    room.transportStep(player,6,"ride",true)
    room.ride(player,6)
    local frozen=floor.CFrame
    room.transportStep(player,6,"pause",false)
    assertPose(frozen,floor.CFrame)
    for i,button in boards do assert(not button.prompt.Enabled and not exits[i].prompt.Enabled) end
    room.transportStep(player,6,"ride",false)
    assertPose(root.CFrame,frozen*CFrame.new(Route.passenger()))
    room.unseat(player)
    room.transportStep(player,3691.75,"sleep",true)
    assertPose(floor.CFrame,Route.poseAt(3691.75,"T1")+offset)
    for i,hull in hulls do assertPose(hull.CFrame,Route.poseAt(3691.75,i)+offset) end
    room.transportStep(player,0,"walk",true)
    assertPose(floor.CFrame,Route.poseAt(0,"T1")+offset)

    -- Возврат на берег доступен только в воде и ведёт на сторону пловца в том же слоте.
    for _,z in {-56,-70} do
        for _,x in {-170,90} do
            root.Position=offset+v(x,-5,z)
            assert(room.swimming(player) and room.rescue(player))
            local p=CityLayout.nearestExit(x,z)
            assert(close(root.CFrame.Position,offset+v(p.x,3.7,p.z)))
            root.Position=root.CFrame.Position
            assert(not room.swimming(player) and not room.rescue(player))
        end
    end
    root.Position=offset+v(Route.spacing,-4,-56)
    assert(not room.rescue(player))
    -- Защита при тесном проходе рядом с движущимся корпусом и под путями.
    root.Position=offset+v(Route.track.west,-4,-56)
    local original=root.CFrame
    for time=30,54 do room.transportStep(player,time,"walk",false) end
    assert(root.CFrame==original,"Пловца под путями нельзя перемещать")
    -- На эстакаде пешеход уходит на боковую полку без рывка вдоль пути.
    local passes={}
    for t=0,323 do
        local cab=Route.poseAt(t,"T1")+offset
        local pos=cab.Position
        if pos.Z< -45 and pos.Z> -67 then
            root.Position=pos+v(0,1.9,0)
            room.transportStep(player,t,"walk",true)
            local safe=cab:ToObjectSpace(root.CFrame).Position
            assert(safe.X< -cfg.width/2-1.8 and safe.X> -Route.track.refuge+1 and math.abs(safe.Z)<0.001)
            passes[if pos.X-offset.X<60 then 1 else 2]=true
        end
    end
    assert(passes[1] and passes[2])
    -- При подходе направляем на ближайший перрон, не внутрь его бетонного основания.
    for i=1,6 do
        local t=54*i-1.6
        local cab=Route.poseAt(t,"T1")+offset
        local dest=i%6+1
        local x,z=Route.disembark(dest)
        root.Position=cab.Position+v(0,1.9,0)
        room.transportStep(player,t,"walk",true)
        assert(close(root.CFrame.Position,offset+v(x,Route.stop.level+3.4,z)))
    end
    for i,boat in Route.fleet do
        if boat.speed==0 then continue end
        for t=0,89 do
            local target=Route.poseAt(t,i)+offset
            for _,side in {-1,1} do
                for _,where in {{boat.width/2,0},{0.15,-boat.length/2-boat.bow},{0.15,boat.length/2+boat.stern}} do
                    root.Position=(target*CFrame.new(side*where[1],0,where[2])).Position
                    room.transportStep(player,t,"walk",true)
                    local safe=target:ToObjectSpace(root.CFrame).Position
                    assert(safe.X*side>=boat.width/2+1.9)
                    local p=root.CFrame.Position-offset
                    assert(CityLayout.inRiver(p.X,p.Y,p.Z) and not CityLayout.outside(p.X,p.Y,p.Z))
                    assert(root.AssemblyLinearVelocity==Vector3.zero)
                end
            end
        end
    end
    assert(#items==initial,"Повторное позиционирование создало новые объекты")
    room.model:Destroy()
    assert(room.model.destroyed and district.Parent==room.model and floor.Parent.Parent==district)
end
local _,hof=Route.landing(1)
local total=Route.stop.length/2+3*Route.stop.stair
assert(hof-total>CityLayout.river.front and hof+total<CityLayout.gate.center.z-CityLayout.gate.size.z/2)
assert(Route.eta(29.8,1)==295 and not Route.open(29.8))
assert(#Route.stations==6 and #Route.fleet==6)
assert((Route.poseAt(0,1).Position-Route.poseAt(0,4).Position).Magnitude>10)
run(1)
run(4)
