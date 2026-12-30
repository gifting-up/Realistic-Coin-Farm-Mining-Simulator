local Room={}
local rgb=Color3.fromRGB
local steel=rgb(54,73,93)
local dark=rgb(24,37,52)
local white=rgb(224,236,237)
local blue=rgb(74,204,255)
local wood=rgb(201,147,94)
local green=rgb(79,237,157)
local red=rgb(255,87,68)
local amber=rgb(255,184,59)
local neon=Enum.Material.Neon
local metal=Enum.Material.Metal

function Room.new(slot,interact)
    local model=Instance.new("Model")
    model.Name="Workshop_"..slot
    local offset=Vector3.new((slot-1)*180,0,0)
    local parent=model
    local function part(x,y,z,w,h,d,c,mat,class)
        local b=Instance.new(class or "Part")
        b.Anchored=true
        b.Size=Vector3.new(w,h,d)
        b.Position=offset+Vector3.new(x,y,z)
        b.Material=mat or Enum.Material.SmoothPlastic
        b.Color=c
        b.Parent=parent
        return b
    end
    local function sign(b,text,color)
        local panel=Instance.new("SurfaceGui")
        panel.Face=Enum.NormalId.Back
        panel.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
        panel.PixelsPerStud=60
        panel.LightInfluence=0
        panel.Parent=b
        local label=Instance.new("TextLabel")
        label.Size=UDim2.fromScale(1,1)
        label.BackgroundTransparency=1
        label.TextColor3=color
        label.Font=Enum.Font.GothamBold
        label.TextScaled=true
        label.Text=text
        label.Parent=panel
        return label
    end
    local function lamp(b,c,r,power)
        local light=Instance.new("PointLight")
        light.Color=c
        light.Range=r
        light.Brightness=power
        light.Parent=b
    end
    local targets={}
    local function terminal(b,id,name)
        targets[id]=b
        local prompt=Instance.new("ProximityPrompt")
        prompt.ObjectText=name
        prompt.ActionText=if id=="shop" then "TechShop" else "FarmOS"
        prompt.RequiresLineOfSight=false
        prompt.MaxActivationDistance=8
        prompt.ClickablePrompt=true
        prompt.Parent=b
        prompt.Triggered:Connect(function(visitor) interact(visitor,id) end)
    end
    local function near(player,id)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        return root and targets[id] and (root.Position-targets[id].Position).Magnitude<=9
    end

    local spawn=part(0,0.05,3,3,0.1,3,steel,nil,"SpawnLocation")
    spawn.Transparency=1
    spawn.Duration=0
    spawn.CanCollide=false
    for _,v in spawn:GetChildren() do if v:IsA("Decal") then v:Destroy() end end
    part(0,-0.5,0,32,1,26,steel)
    for x=-14,14,4 do
        for z=-10,10,4 do part(x,0,z,3.96,0.06,3.96,rgb(142,159,172)) end
    end
    part(0,7,13,32,14,1,white)
    part(0,14,0,33,1,27,white)
    part(-16,7,0,1,14,26,white)
    part(-15.45,2,0,0.15,4,26,steel)
    part(-15.4,4,0,0.16,0.12,26,blue,neon)
    for _,x in {-8,8} do
        part(x,13.4,0,1,0.2,19,steel)
        part(x,13.25,0,0.6,0.12,18,white,neon)
    end

    -- Единственные подъёмные ворота справа. Пол перед ними свободен.
    part(16,7,0,1,14,26,white)
    local door=part(15.42,5,4,0.2,10,13,steel,metal)
    door.Name="GarageDoor"
    for j=0,8 do
        part(15.24,0.65+j*1.08,4,0.2,1.01,12.4,rgb(101,123,144),metal)
    end
    for _,z in {-2.6,10.6} do
        part(15,5, z,0.7,10.2,0.6,dark)
        part(14.62,5,z,0.08,9,0.14,blue,neon)
    end
    for z=0,8,4 do
        part(15,7.15,z,0.19,0.85,3.4,dark)
        part(14.87,7.15,z,0.09,0.64,3.1,rgb(151,212,246),neon)
    end
    part(15,10.38,4,0.9,0.7,14,dark)
    part(13,0.05,4,0.86,0.04,13,dark)
    for z=-2,10 do
        part(13,0.08,z,0.95,0.03,0.42,amber).Orientation=Vector3.new(0,27,0)
    end

    -- Один пустой стеллаж.
    local shelf=Instance.new("Model")
    shelf.Name="Shelf"
    shelf.Parent=model
    parent=shelf
    for _,x in {-15,-12.7} do
        for _,z in {1,9} do part(x,4,z,0.2,8,0.25,dark,metal) end
    end
    for y=1,7,2 do part(-13.85,y,5,2.6,0.18,8.35,wood,Enum.Material.Wood) end
    parent=model

    -- Вид из окна. Разные фасады и узкие вертикальные рамы.
    part(0,1.9,-12.5,32,3.8,1,steel)
    part(0,12.4,-12.5,32,3.2,1,steel)
    part(0,7.3,-12.5,32,7,0.24,blue).Transparency=0.88
    part(0,3.9,-12,32,0.22,1,white)
    for x=-15,15,5 do part(x,7.3,-12.2,0.25,7,0.42,dark) end
    part(0,11,-11.95,30,0.08,0.15,blue,neon)
    sign(part(0,12,-11.9,7,0.92,0.1,steel),"WORKSHOP   /   0"..slot,white)
    part(0,-3,-35,96,2,50,rgb(87,156,136))
    for i=-6,6 do
        local h=7+(i*7)%14
        local z=-40+(i%3)*4
        part(i*7,h/2-2,z,6.8,h,7,rgb(98+6*(i%4),147,177))
        for y=2,h-3,3 do part(i*7,y,z+3.55,5,0.85,0.2,white) end
    end

    -- Покупка проходит только через отдельную стойку TechShop.
    part(12,2,-6,3.5,4,2.8,dark)
    part(12,2,-4.55,0.24,3.5,0.1,amber,neon)
    part(12,5.25,-6,4,3.3,1,steel)
    local shop=part(12,5.3,-5.43,3.6,2.7,0.16,dark)
    shop.Name="TechShop"
    sign(shop,"TECH\nSHOP  +",amber)
    lamp(part(12,7,-6,3.9,0.15,1,amber,neon),amber,6,0.6)
    terminal(shop,"shop","Vektor M1")

    local stations={}
    local function install(i)
        local station=Instance.new("Model")
        station.Name="PC0"..i
        station.Parent=model
        parent=station
        local x=if i==1 then -5 else 4
        local tower=x-2.85
        part(x,3,-9.6,8.5,0.35,4.35,wood,Enum.Material.Wood)
        for _,dx in {-3.8,3.8} do part(x+dx,1.5,-9.6,0.28,3,4,dark,metal) end
        part(x,2.73,-7.55,8.45,0.15,0.15,blue,neon)
        part(x+0.8,3.26,-10.65,2.5,0.18,1.5,dark)
        part(x+0.8,4,-10.65,0.32,1.6,0.42,steel)
        part(x+0.8,5.55,-10.6,5.1,3.05,0.4,dark)
        local screen=part(x+0.8,5.6,-10.36,4.8,2.65,0.12,dark)
        screen.Name="Monitor"
        local display=sign(screen,"FarmOS",blue)
        terminal(screen,i,"PC 0"..i)
        part(x+0.7,3.28,-8.4,3.6,0.16,1.28,dark)
        for row=1,4 do part(x+0.7,3.38,-9+row*0.24,3.2,0.03,0.1,steel) end
        part(x+3.25,3.29,-8.45,0.63,0.23,1,dark)
        local case=part(tower,5.14,-9.6,2.22,3.92,3.6,dark,metal)
        case.Name="Case"
        part(tower,5.14,-7.76,2,3.72,0.12,steel)
        part(tower+1.14,5.14,-9.6,0.06,3.45,3.3,rgb(31,107,129),Enum.Material.Glass)
        part(tower+1.2,4.84,-9.6,0.09,0.16,2.8,blue,neon)
        local leds={}
        for _,y in {4.31,5.99} do
            for j=1,3 do
                local r=({1.56,1.28,0.36})[j]
                local fan=part(tower,y,-7.7+j*0.065,0.09,r,r,dark)
                fan.Shape=Enum.PartType.Cylinder
                fan.Orientation=Vector3.new(0,90,0)
                if j==1 then fan.Material=neon; table.insert(leds,fan) end
            end
        end
        lamp(screen,blue,5,0.45)
        parent=model
        stations[i]=function(pc)
            local color=if pc.dirty or pc.trip then red elseif pc.on then green else blue
            for _,led in leds do led.Color=color end
            display.TextColor3=color
            display.Text=string.format("FarmOS   /   0%d\n%s    %d °C",i,if pc.on then "ON" else "OFF",pc.heat)
        end
    end
    model.Parent=workspace
    return {spawn=spawn,model=model,near=near,update=function(data)
        for i,pc in data.pcs do
            if not stations[i] then install(i) end
            stations[i](pc)
        end
    end}
end
return Room
