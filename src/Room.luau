local Room={}
local rgb=Color3.fromRGB
local steel=rgb(49,67,84)
local dark=rgb(23,36,51)
local white=rgb(221,235,239)
local blue=rgb(65,190,255)
local wood=rgb(196,145,96)
local green=rgb(75,239,166)
local red=rgb(255,83,70)
local neon=Enum.Material.Neon

function Room.new(slot)
    local model=Instance.new("Model")
    model.Name="Workshop_"..slot
    local offset=Vector3.new((slot-1)*180,0,0)
    local function part(x,y,z,w,h,d,c,mat,class)
        local b=Instance.new(class or "Part")
        b.Anchored=true
        b.Size=Vector3.new(w,h,d)
        b.Position=offset+Vector3.new(x,y,z)
        b.Material=mat or Enum.Material.SmoothPlastic
        b.Color=c
        b.Parent=model
        return b
    end
    local function sign(b,text,color)
        local panel=Instance.new("SurfaceGui")
        panel.Face=Enum.NormalId.Back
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
    local spawn=part(0,0.05,4,4,0.1,4,steel,nil,"SpawnLocation")
    spawn.Transparency=1
    spawn.Duration=0
    part(0,-0.5,0,32,1,26,steel)
    for x=-14,14,4 do
        for z=-10,10,4 do part(x,0,z,3.96,0.06,3.96,rgb(131,151,164)) end
    end
    part(0,7,13,32,14,1,white)
    part(0,14,0,33,1,27,white)
    for _,side in {-1,1} do
        part(16*side,7,0,1,14,26,white)
        part(15.45*side,2,0,0.15,4,26,steel)
        part(15.4*side,4,0,0.16,0.12,26,blue,neon)
        part(7*side,13.4,0,0.65,0.3,19,white,neon)
        part(10*side,7,-12.5,12,14,1,white)
        part(10*side,5,-11.9,11.8,10,0.2,steel)
        for y=1,9 do part(10*side,y,-11.7,11,0.05,0.1,dark) end
        -- Стеллажи с коробками
        for z=-3,5,8 do part(14*side,4,z,2,8,0.18,dark) end
        for y=1,7,3 do
            part(14*side,y,1,2.4,0.17,8,steel)
            for z=-1,3,2 do
                part(14*side,y+0.9,z,2,1.6,1.9,wood)
                part(12.98*side,y+1,z,0.08,0.4,0.9,white)
            end
        end
    end
    -- Панорамное окно с городским силуэтом
    part(0,2,-12.5,8,4,1,white)
    part(0,8,-12.5,8,10,0.3,blue).Transparency=0.87
    part(0,8,-12.2,0.16,10,0.2,steel)
    part(0,12,-12.2,8,3,0.5,dark)
    sign(part(0,12,-11.87,7,1,0.1,dark),"BECORN   /   LAB  0"..slot,white)
    part(0,-3,-33,80,2,44,rgb(92,159,126))
    for i=-5,5 do
        local height=6+(i*7)%13
        part(i*6,height/2-2,-38,5,height,7,rgb(114,147,177))
        for y=2,height-3,3 do part(i*6,y,-34.4,4,1,0.2,white) end
    end
    part(0,3,-7,22,0.4,5,wood,Enum.Material.Wood)
    for x=-10,10,10 do part(x,1.5,-7,0.45,3,4.5,dark) end
    part(0,2.55,-4.8,22,0.14,0.1,blue,neon)
    local stations={}
    for i=1,2 do
        local x=if i==1 then -4 else 4
        local dir=if i==1 then -1 else 1
        part(x,4,-8,0.5,1.6,0.5,steel)
        part(x,5.6,-8,5.2,3.2,0.4,dark)
        local display=sign(part(x,5.6,-7.76,4.7,2,0.12,dark),"FarmOS",blue)
        part(x,3.3,-5.7,3.6,0.16,1.25,dark)
        for row=1,4 do part(x,3.4,-6.3+row*0.24,3.2,0.03,0.1,steel) end
        local built=false
        local leds={}
        local function update(pc)
            if not pc then display.Text="SLOT 02"; return end
            if not built then
                built=true
                local xx=x+dir*4.3
                part(xx,5.4,-7.2,2.6,4.4,3.8,dark)
                part(xx,5.4,-5.27,2.4,4.2,0.12,steel)
                for _,y in {4.55,6.35} do
                    for j=1,2 do
                        local r=if j==1 then 1.65 else 1.32
                        local fan=part(xx,y,-5.18+j*0.06,0.1,r,r,dark)
                        fan.Shape=Enum.PartType.Cylinder
                        fan.Orientation=Vector3.new(0,90,0)
                        if j==1 then table.insert(leds,fan) end
                    end
                end
            end
            local color=if pc.dirty then red elseif pc.on then green else blue
            for _,led in leds do led.Material=neon; led.Color=color end
            display.TextColor3=color
            display.Text=string.format("PC 0%d   /   %s\n%d °C",i,if pc.on then "ON" else "OFF",pc.heat)
        end
        stations[i]=update
    end
    model.Parent=workspace
    return {spawn=spawn,model=model,update=function(data)
        for i,update in stations do update(data.pcs[i]) end
    end}
end
return Room
