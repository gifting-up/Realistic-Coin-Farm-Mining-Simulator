-- Схема Цюриза. Север сверху, мосты и дорожки берём из того же графа, что и тротуары.
local CityGuide={}
local rgb=Color3.fromRGB
local allPoints={"home","Hof","Ufer","Garten","Zentrum","Markt","Seepark","grocery","toys","clothes","hardware","market","civic","pier","pier2"}
local function nearest(route,graph,x,z)
    local best,min=1,math.huge
    for i,name in route.stations do
        local _,d=graph.route(x,z,name)
        if d<min then min,best=d,i end
    end
    return best
end

function CityGuide.new(e,route,layout,graph,catalog,send)
    local points={}
    for _,id in allPoints do
        if catalog.enabled.shops or not catalog.stores[id] then table.insert(points,id) end
    end
    local tr,text,box=e.tr,e.text,e.box
    local ink,tile,white,mint,sky=e.ink,e.tile,e.white,e.mint,e.sky
    local menu=text(e.gui,8,54,88,42,15,white,ink)
    menu.Name="OpenMap"
    local guide=text(e.gui,104,54,180,48,14,white,ink)
    guide.Name="NextTurn"
    guide.Size=UDim2.new(1,-112,0,48)
    local shore=text(e.gui,8,104,96,44,14,ink,mint)
    shore.Name="Shore"
    local frame=box(e.gui,"Frame",0,0,0,0,ink)
    frame.Size=UDim2.fromScale(1,1)
    frame.Active=true
    frame.ZIndex=10
    frame.Name="CityMap"
    menu.Visible,guide.Visible,shore.Visible,frame.Visible=false,false,false,false
    local title=text(frame,12,4,0,40,17,white)
    title.Size=UDim2.new(1,-125,0,40)
    local close=text(frame,0,4,98,40,14,white,tile)
    close.Position=UDim2.new(1,-104,0,4)
    local chart=box(frame,"Frame",0,0,0,0,rgb(24,43,59))
    local list=e.scroll(frame,200,300)
    local river=box(chart,"Frame",0,0,0,0,rgb(36,101,145))
    local lines,marks,rows={}, {}, {}
    local function fill(x,y,w,h,c)
        local f=box(chart,"Frame",x,y,w,h,nil)
        f.BackgroundColor3=c
        f.BackgroundTransparency=0
        return f
    end
    for i,edge in graph.edges do lines[i]=fill(0,0,0,0,sky) end
    for i,id in points do
        local mark=text(chart,0,0,17,16,10,ink,if graph.nodes[id].kind=="stop" then rgb(122,198,251) else rgb(255,215,145))
        mark.Text=tostring(i)
        mark.ZIndex=3
        marks[i]=mark
        local row=text(list,0,0,0,0,14,white,tile)
        row.Name="Map_"..id
        rows[i]=row
    end
    local current=fill(0,0,9,9,rgb(255,89,108))
    current.ZIndex=4
    local tip=text(list,0,0,10,48,14,mint)
    local taskButton=text(list,0,0,0,0,14,white,tile)
    taskButton.Name="Evening"
    local clear=text(list,0,0,0,0,14,white,tile)
    local target,screen,data,origin,scale,wet
    local function toChart(x,z) return (x+198)*scale,(z+380)*scale end
    local function draw()
        local w,h=e.gui.AbsoluteSize.X,e.gui.AbsoluteSize.Y-52
        local stack=w<460 and h>370
        scale=math.min((if stack then h*0.52 else h)/490,(if stack then w-20 else w*0.5)/396)
        local span=396*scale
        chart.Position=UDim2.fromOffset(if stack then (w-span)/2 else 6,49)
        chart.Size=UDim2.fromOffset(span,490*scale)
        river.Position=UDim2.fromOffset(0,300*scale)
        river.Size=UDim2.fromOffset(span,48*scale)
        for i,edge in graph.edges do
            local a,b=graph.nodes[edge[1]],graph.nodes[edge[2]]
            local x,z=toChart(a.x,a.z)
            local dx,dz=(b.x-a.x)*scale,(b.z-a.z)*scale
            local d=math.sqrt(dx*dx+dz*dz)
            local f=lines[i]
            f.Size=UDim2.fromOffset(math.max(1,d),if edge.kind=="bridge" then 4 else 2)
            f.Position=UDim2.fromOffset(x+(dx-d)/2,z+dz/2-1)
            f.Rotation=math.deg(math.atan2(dz,dx))
        end
        local top=if stack then 490*scale+6 else 0
        local left=if stack then 8 else span+14
        list.Position=UDim2.fromOffset(left,49+top)
        list.Size=UDim2.fromOffset(w-left-6,h-top)
        local function row(f,y,size)
            f.Position=UDim2.fromOffset(0,y)
            f.Size=UDim2.new(1,-6,0,size)
            return y+size+5
        end
        local c=data.city
        title.Text=tr("Цюриз   •   Вы здесь  🔴","Tsyuriz   •   You are here  🔴")
        close.Text=tr("Закрыть","Close")
        clear.Text=tr("Убрать маршрут","Clear route")
        local y=row(tip,0,54)
        taskButton.Visible=screen=="walk" and catalog.enabled.errand and catalog.enabled.shops and catalog.enabled.home
        if taskButton.Visible then
            local stage=if c.quest=="done" then tr("Выполнено","Complete")
                elseif c.paused then tr("Продолжить","Resume")
                elseif c.quest=="off" then tr("Начать  ·  бесплатное яблоко","Start  ·  free apple")
                elseif c.quest=="visit" then tr("Выберите товар в магазине  ·  Отложить","Choose a product  ·  Defer")
                else e.name(c.questItem)..tr("  ·  Дом  ·  Отложить","  ·  Home  ·  Defer")
            taskButton.Text=tr("Вечер в Цюризе","Evening in Tsyuriz").."\n"..stage
            taskButton.Interactable=c.quest~="done"
            y=row(taskButton,y,54)
        end
        clear.Visible=target~=nil
        if target then y=row(clear,y,42) end
        for i,id in points do
            local node=graph.nodes[id]
            local x,z=toChart(node.x,node.z)
            marks[i].Position=UDim2.fromOffset(x-8,z-8)
            local label=i.."    "..e.name(id)
            local products=catalog.stores[id]
            if products then
                local prices={}
                for _,itemId in products do
                    local item=catalog.items[itemId]
                    table.insert(prices,tr(item.ru,item.en).." "..item.price/600)
                end
                label..=tr("  ·  Рб","  ·  Rb").."\n"..table.concat(prices,"   /   ")
            end
            rows[i].Text=label
            y=row(rows[i],y,if products then 75 else 43)
        end
        list.CanvasSize=UDim2.fromOffset(0,y)
    end
    -- Поиск станции учитывает мосты, не выбирает противоположный берег по прямой.
    local previous,fromStop,toStop,lastX,lastZ
    local function navigate()
        local root=e.player.Character and e.player.Character:FindFirstChild("HumanoidRootPart")
        if not root or not data then return end
        local x,z=root.Position.X-origin.X,root.Position.Z
        local path,distance={},math.huge
        if target then
            path,distance=graph.route(x,z,target)
            if distance<=(if graph.nodes[target].kind=="stop" then 3 else 6) or (target=="home" and layout.intersects(layout.home,x,z,x,z,0)) then
                target=nil
                if frame.Visible then draw() end
            end
        end
        local hint=tr("Выберите цель  ·  Голубые метки — Т1","Pick a destination  ·  Blue marks show T1")
        if target then
            local destination=graph.nodes[target]
            if target~=previous or (x-lastX)^2+(z-lastZ)^2>64 then
                fromStop=nearest(route,graph,x,z)
                if target~=previous then toStop=nearest(route,graph,destination.x,destination.z) end
                previous,lastX,lastZ=target,x,z
            end
            local a,b=fromStop,toStop
            local from=route.stations[a]
            local alt="T1  "..from.." → "..route.stations[b].."   "..route.eta(data.seconds,a)..tr(" с"," s")
            local bearing=tr("Выйдите к дорожке","Return to the path")
            if wet then bearing=tr("Выйдите на берег","Reach the bank")
            elseif layout.intersects(layout.home,x,z,x,z,0) then bearing=tr("Выйдите из дома","Exit home")
            else
                for _,p in path do
                    local dx,dz=p.x-x,p.z-z
                    if dx*dx+dz*dz<9 then continue end
                    local arrows={"→","↘","↓","↙","←","↖","↑","↗"}
                    local camera=workspace.CurrentCamera
                    local look=camera and camera.CFrame.LookVector
                    local angle=math.atan2(dz,dx)
                    if look then angle-=math.atan2(look.X,-look.Z) end
                    bearing=arrows[math.floor(angle*4/math.pi+0.5)%8+1].." "..math.ceil(math.sqrt(dx*dx+dz*dz))
                    break
                end
            end
            hint=e.name(target).."  ·  "..bearing..(if distance<math.huge then " / "..math.ceil(distance).." stud" else "")
            if a~=b and not wet then hint..="\n"..alt end
        end
        guide.Text=hint
        guide.Visible=screen=="walk" and target~=nil and not frame.Visible
        if frame.Visible then
            tip.Text=hint
            local px,pz=toChart(x,z)
            current.Position=UDim2.fromOffset(px-4,pz-4)
            local selected={}
            if target then
                for i=2,#path do selected[path[i-1].id]=path[i].id end
            end
            for i,edge in graph.edges do
                lines[i].BackgroundColor3=if selected[edge[1]]==edge[2] or selected[edge[2]]==edge[1] then mint
                    elseif edge.kind=="bridge" then white else rgb(91,124,145)
            end
        end
    end
    local function show(value)
        if value and not catalog.enabled.navigation then return end
        frame.Visible=value
        if value then draw() end
        local walking=screen=="walk" and not value
        menu.Visible=walking and catalog.enabled.navigation
        shore.Visible=walking and wet==true
        e.overlay(value,walking)
        if value or walking then navigate() else guide.Visible=false end
    end
    e.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if frame.Visible then draw(); navigate() end end)
    local function open()
        list.CanvasPosition=Vector2.zero
        show(true)
    end
    for i,id in points do
        local function select()
            target=id
            show(false)
        end
        marks[i].Activated:Connect(select)
        rows[i].Activated:Connect(select)
    end
    taskButton.Activated:Connect(function()
        if data.city.quest=="off" or data.city.paused then
            target=if data.city.quest=="use" then "home" else "grocery"
        end
        send("evening","quest")
    end)
    menu.Activated:Connect(open)
    guide.Activated:Connect(open)
    close.Activated:Connect(function() show(false) end)
    clear.Activated:Connect(function() target=nil; show(false) end)
    shore.Activated:Connect(function() e.event:FireServer("shore") end)
    local function sync(snapshot,mode,zero,inWater)
        menu.Text=tr("Карта","Map")
        shore.Text=tr("На берег","To shore")
        local old=screen
        screen,data,origin,wet=mode,snapshot,zero,inWater
        if mode=="menu" or (old=="pause" and data.seconds==0) then target=nil end
        show(frame.Visible and mode==old)
    end
    return {sync=sync,open=open,step=function()
        if frame.Visible or (screen=="walk" and target) then navigate() end
    end}
end
return CityGuide
