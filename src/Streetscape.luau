-- Видимые фасады и зелень в координатах города. Столкновения остаются на сервере.
local S={}
local cf,rot,v=CFrame.new,CFrame.Angles,Vector3.new
local rgb,pi=Color3.fromRGB,math.pi
local brick,metal,wood=Enum.Material.Brick,Enum.Material.Metal,Enum.Material.WoodPlanks
local slate,stone,grass=Enum.Material.Slate,Enum.Material.Concrete,Enum.Material.Grass
local ivory,iron,oak=rgb(242,226,194),rgb(46,63,72),rgb(119,74,45)
local pine,brass=rgb(43,105,95),rgb(214,157,83)
-- Известняковые наличники, фахверк, эркеры, ставни, городской дом с лоджией.
local palette={
    {rgb(174,89,66),rgb(115,59,48),ivory,rgb(55,100,103)},
    {rgb(227,206,171),rgb(131,61,44),oak,oak},
    {rgb(164,189,190),rgb(57,95,101),ivory,iron},
    {rgb(235,185,111),rgb(152,74,45),ivory,pine},
    {rgb(192,168,144),rgb(84,84,95),iron,rgb(147,70,53)},
}
-- Мелкие детали выдаются ближайшим объектам, узлы повторно используются.
-- За один кадр собирается не более одной группы. При движении камеры у порога
-- разные дистанции включения и выключения исключают постоянное переключение.
function S.new(city,origin,make,windows,navy)
    local batches,free={},{}
    local function draw(name,pose,w,h,d,c,mat,kind)
        return make(city,name,pose+origin,w,h,d,c,mat,kind)
    end
    local function detail(x,z,radius,build)
        table.insert(batches,{x=x,z=z,range=radius,build=build})
    end
    local function mount(b)
        local active={}
        b.active=active
        b.build(function(name,pose,w,h,d,c,mat,shape)
            local p=table.remove(free)
            if p then
                p.Name,p.Size,p.CFrame=name,v(w,h,d),pose+origin
                p.Material,p.Color=mat,c
                p.Shape=shape or Enum.PartType.Block
                p.Parent=city
            else
                p=draw(name,pose,w,h,d,c,mat)
                if shape then p.Shape=shape end
            end
            table.insert(active,p)
            return p
        end)
    end
    local function unmount(b)
        for _,p in b.active do
            p.Parent=nil
            table.insert(free,p)
        end
        b.active=nil
    end
    local last,low,nextGroup
    local function step(camera,eco)
        if not camera then return end
        local pos=camera-origin
        if not nextGroup and last and low==eco and (last-pos).Magnitude<3 then return end
        last,low=pos,eco
        local best=math.huge
        nextGroup=nil
        for _,b in batches do
            local dist=(pos.X-b.x)^2+(pos.Z-b.z)^2
            local range=b.range*(if eco then 0.56 else 1)
            if b.active then
                if dist>(range+12)^2 then unmount(b) end
            elseif dist<=range^2 and dist<best then
                nextGroup,best=b,dist
            end
        end
        if nextGroup then mount(nextGroup) end
    end
    local function house(site,index)
        local style=site.style
        local paint,roof,trim,accent=table.unpack(palette[style])
        local x,z=site.center.x,site.center.z
        local w,h,d=site.size.x,site.size.y,site.size.z
        local base=cf(x,0,z)*rot(0,site.yaw,0)
        local front=d/2
        local function block(name,dx,y,dz,sx,sy,sz,c,m)
            return draw(name,base*cf(dx,y,dz),sx,sy,sz,c,m)
        end
        local body=block("BrickHouse",0,h/2,0,w,h,d,paint,brick)
        body:SetAttribute("Facade",style)
        body:SetAttribute("LotId",site.id)
        block("StoneBase",0,0.56,0,w+0.38,1.01,d+0.38,iron,stone)
        block("Cornice",0,h-0.33,0,w+0.88,0.66,d+0.88,trim,stone)
        local rise=w*(if style==2 then 0.32 elseif style==5 then 0.17 else 0.235)
        local slope=math.atan(2*rise/w)
        local span=math.sqrt(rise^2+(w/2)^2)+0.85
        for _,k in {-1,1} do
            draw("Gable",base*cf(k*w/4,h+rise/2,0)*rot(0,-k*pi/2,0),d,rise,w/2,paint,brick,"WedgePart")
            local pitch=base*cf(0,h+rise,0)*rot(0,0,-k*slope)
            draw("TileRoof",pitch*cf(k*span/2,0.16,0),span,0.32,d+1.6,roof,brick)
            local endX=math.cos(slope)*span
            local endY=h+rise-math.sin(slope)*span
            block("Gutter",k*endX,endY-0.09,0,0.4,0.39,d+1.72,iron,metal)
            block("Downpipe",k*endX,(endY-0.23)/2,front-0.86,0.33,endY-0.25,0.33,iron,metal)
            for _,y in {2.1,h-1.6} do
                block("DrainClamp",k*(endX+w/2)/2,y,front-0.86,endX-w/2+0.09,0.22,0.42,iron,metal)
            end
        end
        block("RidgeCap",0,h+rise+0.19,0,0.57,0.55,d+1.7,roof,slate)
        local panes={}
        for side=0,3 do
            local depth=if side%2==0 then d else w
            local spanX=if side%2==0 then w else d
            local wall=base*rot(0,side*pi/2,0)*cf(0,0,depth/2)
            for level=1,site.levels do
                local y=5.8+(level-1)*11.4
                local bays=if side==0 or (side==2 and spanX>20) then 2 else 1
                for bay=1,bays do
                    local dx=if bays==1 then 0 else (bay-1.5)*spanX*0.61
                    local width=if bays==2 then math.min(4.05,spanX*0.194) else spanX*0.43
                    local height=if style==3 then 6.35 else 5.18
                    local offset=if style==3 and side==0 then 0.64 else 0
                    local pane=wall*cf(dx,y,0)
                    draw("WindowFrame",pane*cf(0,0,0.12+offset/2),width+0.5,height+0.54,0.24+offset,trim,stone)
                    local win=draw("Window",pane*cf(0,0,0.29+offset),width,height,0.1,navy,metal)
                    if (index+bay+side+level)%3~=0 then table.insert(windows,win) end
                    draw("WindowSill",pane*cf(0,-height/2-0.4,0.31+offset/2),width+0.98,0.32,0.62+offset,trim,stone)
                    table.insert(panes,{pose=pane*cf(0,0,offset),w=width,h=height,front=side==0})
                end
            end
        end
        local top=1.135+8.64
        block("DoorCasing",0,5.635,front+0.14,6.12,9,0.28,trim,stone)
        block("Door",0,top-4.32,front+0.34,5.48,8.64,0.12,accent,wood)
        block("CanopyLintel",0,10.36,front+1.63,7.88,0.41,3.26,roof,metal)
        for _,k in {-1,1} do
            block("CanopyBracket",k*3.32,9.78,front+1.28,0.23,0.75,2.56,iron,metal)
        end
        block("LanternHook",3.32,9.05,front+2.4,0.22,0.73,0.22,iron,metal)
        local lamp=block("Sconce",3.32,8.2,front+2.4,0.86,0.97,0.86,navy,metal)
        table.insert(windows,lamp)
        block("LanternFoot",3.32,7.62,front+2.4,0.92,0.19,0.92,iron,metal)
        local wide=if style==2 then w-1 elseif style==5 then w*0.82 else 8.6
        local height=11.4
        block("Balcony",0,height,front+1.43,wide,0.44,2.86,trim,stone)
        block("BalconyOpening",0,height+4.46,front+0.19,4.92,8.48,0.38,trim,stone)
        for _,k in {-1,1} do
            local door=block("FrenchDoor",k*1.14,height+4.46,front+0.46,2.1,7.96,0.16,navy,metal)
            if index%2==0 then table.insert(windows,door) end
        end
        block("BalconyRail",0,height+2.79,front+2.77,wide,0.22,0.21,accent,metal)
        for _,k in {-1,1} do
            block("BalconyEnd",k*(wide/2-0.105),height+1.56,front+1.38,0.21,2.68,2.76,accent,metal)
        end
        local planterX=math.max(w*0.326,5.99)
        for _,k in {-1,1} do
            local potX=k*planterX
            block("WindowPlanter",potX,0.785,front+1.15,3.8,1.46,1.44,accent,stone)
            block("Hedge",potX,1.695,front+1.15,3.5,0.36,1.32,pine,grass)
        end
        if style==1 then
            for _,k in {-1,1} do block("Quoin",k*(w/2-0.48),h/2,front+0.13,0.96,h,0.26,trim,stone) end
        elseif style==2 then
            for i=1,site.levels-1 do block("TimberCourse",0,i*11.4-0.28,0,w+0.51,0.51,d+0.51,oak,wood) end
            for _,k in {-1,1} do
                draw("HalfTimber",base*cf(k*w*0.195,h+rise*0.38,front+0.13)*rot(0,0,-k*0.71),w*0.31,0.38,0.26,oak,wood)
            end
        elseif style==3 then
            block("BayCrown",0,h-0.36,front+0.46,w+0.5,0.62,0.93,iron,metal)
        elseif style==4 then
            block("AtticFrame",0,h+rise*0.38,front+0.19,2.64,2.51,0.38,trim,stone)
            block("AtticShutter",0,h+rise*0.38,front+0.43,2.14,2.04,0.12,pine,wood)
        else
            block("Loggia",0,height+1.43,front+2.71,wide-0.42,2.42,0.1,accent,metal)
            block("Parapet",0,h-1.28,0,w+0.68,0.47,d+0.68,accent,stone)
        end
        detail(x,z,76,function(add)
            local door=base*cf(0,5.46,front+0.4)
            for _,k in {-1,1} do
                add("EntryRail",door*cf(k*2.38,0,0.054),0.19,7.88,0.108,trim,wood)
                add("LanternCage",base*cf(3.32+k*0.425,8.2,front+2.82),0.085,0.97,0.085,iron,metal)
            end
            add("EntryPlate",door*cf(2,-1.07,0.043),0.39,1.45,0.086,iron,metal)
            add("EntryPull",door*cf(2,-1.07,0.163),0.123,1.12,0.154,brass,metal)
            add("DoorKick",door*cf(0,-3.85,0.04),4.47,0.61,0.08,iron,metal)
            for _,p in panes do
                add("Mullion",p.pose*cf(0,0,0.39),0.17,p.h,0.1,trim,metal)
                if p.front then
                    add("Transom",p.pose*cf(0,1.08,0.395),p.w,0.15,0.11,trim,metal)
                    if style==4 or style==1 then
                        for _,k in {-1,1} do
                            add("ShutterLeaf",p.pose*cf(k*(p.w/2+0.64),0,0.125),0.77,p.h,0.25,accent,wood)
                        end
                    end
                end
            end
            for _,k in {-1,1} do
                for n=-1,1 do
                    add("Blossom",base*cf(k*planterX+n*1.06,1.89,front+1.15),0.94,0.32,0.85,
                        if index%2==0 then brass else rgb(202,77,68),grass,Enum.PartType.Ball)
                end
            end
            if style~=5 then
                local bars=math.floor(wide/1.26)
                for j=1,bars-1 do
                    add("Baluster",base*cf(wide*(j/bars-0.5),12.85,front+2.77),0.13,2.46,0.14,accent,metal)
                end
            end
            add("DoorHandle",base*cf(2.04,5.02,front+0.53),0.26,1.63,0.26,brass,metal)
            add("DoorGlass",base*cf(0,7.49,front+0.45),4.34,2.62,0.1,navy,metal)
            for _,k in {-1,1} do
                local pitch=base*cf(0,h+rise,0)*rot(0,0,-k*slope)
                for n=1,5 do
                    add("TileCourse",pitch*cf(k*span*n/5.5,0.37,0),0.18,0.10,d+1.65,roof,slate)
                end
            end
        end)
        return lamp,base,h+rise
    end
    local function tree(t)
        local height=t.height
        local birch,fir=t.kind=="birch",t.kind=="fir"
        local u=height/22
        local tone=t.seed%34
        local leaves=if fir then rgb(35,91+tone,79) elseif birch then rgb(112,139+tone,69) else rgb(65,109+tone,60)
        local bark=if birch then ivory else oak
        local ground=cf(t.x,t.base,t.z)*rot(0,t.angle,0)
        local axis=ground*rot(0,0,t.lean)
        local function limb(put,id,a,b,width,color)
            local p=put(id,CFrame.lookAt((a+b)*0.5,b)*rot(0,pi/2,0),
                (b-a).Magnitude,width,width,color,Enum.Material.Wood)
            p.Shape=Enum.PartType.Cylinder
        end
        local function at(level) return (axis*cf(0,height*level,0)).Position end
        local kink=axis*cf((t.seed%7-3)*0.103*u,height*0.61,(t.seed%5-2)*0.17*u)
        local endPoint=(kink*cf(-0.49*u,height*0.24,0.27*u)).Position
        limb(draw,"UpperTrunk",at(t.trunk/height-0.01),kink.Position,t.width*0.72,bark)
        limb(draw,"Leader",kink.Position,endPoint,t.width*0.39,bark)
        local function woodAt(level)
            local start=t.trunk/height
            if level<start then return at(level) end
            if level<=0.61 then return at(start)+(kink.Position-at(start))*((level-start)/(0.61-start)) end
            return kink.Position+(endPoint-kink.Position)*((level-0.61)/0.24)
        end
        local function leavesAt(put,p,w,h,d,shade)
            local leaf=put("Crown_"..t.kind,p,w*u,h*u,d*u,leaves:Lerp(ivory,shade),grass)
            leaf.Shape=Enum.PartType.Ball
        end
        if fir then
            for i=0,3 do
                local diameter=10.4-2.27*i
                leavesAt(draw,axis*cf(0,height*(0.46+i*0.15),0),diameter,4,diameter,0.015*i)
            end
        else
            local spread=if birch then 6.4 else 8.8
            for k=-1,1 do
                leavesAt(draw,axis*cf(k*(1.71+t.seed%5*0.12)*u,height*(0.80-math.abs(k)*0.155+k*0.028),k*u*0.86)*rot(0.14*k,0,-k*0.31),
                    spread*(0.92+0.07*k),if birch then 8.4 else 8.55,spread*(0.85-k*0.12),0.041*(1-k))
            end
        end
        detail(t.x,t.z,53,function(add)
            local count=if fir then 6 else 5
            local baseColor=if birch then rgb(105,96,79) else rgb(91,70,53)
            limb(add,"RootCollar",at(0.001),at(0.058),t.width*1.28,baseColor)
            limb(add,"TrunkFlare",at(0.057),at(0.119),t.width*1.11,if birch then rgb(172,162,136) else oak)
            for i=1,4 do
                local root=ground*rot(0,i*1.57+(t.seed*i%17)*0.031,0)
                limb(add,"Root",at(0.037),(root*cf((1.28+t.seed*i%4*0.1)*u,-0.13*u,0)).Position,0.32*u,baseColor)
            end
            if birch then
                -- Короткие чечевички на касательной, с кремовой корой между ними.
                for i=1,11 do
                    local n=(t.seed*53+i*73+i*i*41)%211
                    local spot=axis*rot(0,i*2.39+n/190,0)*cf(0,(2.86+i*0.587+n%9*0.053)*u,t.width/2-0.026)
                    add("BirchMark",spot*rot(0,0,(n%11-5)*0.067),
                        t.width*(0.21+n%7*0.044),0.074+0.019*(n%5),0.105,if i%3==0 then iron else rgb(82,73,62),wood,Enum.PartType.Ball)
                end
            end
            for i=1,count do
                local layer=(i-1)%3
                local ring=axis*rot(0,i*2.4+t.seed%8*0.09,0)
                local radius=if fir then 4.1-layer*1.14 elseif birch then 2.71+(t.seed*i%9)*0.13 else 4.48
                local level=(if fir then 0.42 else 0.56)+layer*0.105
                local tip=ring*cf(radius*u,height*level,0)
                limb(add,"Bough",woodAt(level-(if fir then -0.035 else 0.155)),tip.Position,(0.39-0.06*layer)*u,bark)
                if fir then
                    for j=0,1 do
                        local arm=tip*cf(-0.88*u,j*1.91*u,(j-0.5)*1.59*u)*rot(0.2*i,0,-0.36)
                        leavesAt(add,arm,5.6-layer*0.7,2.6,3.6,j*0.04)
                    end
                else
                    local fork=tip*cf(-0.4*u,2.31*u,1.32*u)
                    limb(add,"Twig",tip.Position,fork.Position,0.21*u,bark)
                    leavesAt(add,tip*rot(0.23*i,0,0.22),if birch then 2.98 else 5.33,4.62,4.11,0.03*layer)
                    leavesAt(add,fork*rot(0,0.47*i,0.42),3.88,3.90,4.35,0.08+0.018*layer)
                    if birch then
                        local fall=1.42+(i*t.seed%9)*0.16
                        local fringe=tip*cf(0.86*u,-fall*u,-0.49*u)*rot(0.1*i,0,0.19)
                        limb(add,"DroopingTwig",tip.Position,fringe.Position,0.103*u,bark)
                        leavesAt(add,fringe,1.67,fall+2.9,1.94,0.05+0.014*i)
                    end
                end
            end
        end)
    end
    local function furniture(layout,path)
        local function seat(pos,w,d,y)
            local x,z=pos.x,pos.z
            local base=cf(x,y,z)
            for j=-1,1 do
                draw("SeatBoard",base*cf(0,0,j*d/3),w,0.46,d/3-0.033,if j==0 then oak else rgb(148,95,60),wood)
                draw("BackBoard",base*cf(0,1.16+j*0.61,d/2+0.12),w,0.565,0.22,oak,wood)
            end
            for _,k in {-1,1} do
                draw("BackStrap",base*cf(k*(w/2-0.73),0.92,d/2+0.25),0.23,2.16,0.14,iron,metal)
                draw("SeatCleat",base*cf(k*(w/2-0.73),-0.19,d/2+0.08),0.26,0.15,0.39,iron,metal)
            end
            detail(x,z,38,function(add)
                for _,k in {-1,1} do for j=-1,1 do
                    add("BenchRivet",base*cf(k*(w/2-0.73),1.16+j*0.61,d/2-0.009)*rot(0,pi/2,0),0.041,0.107,0.107,brass,metal,Enum.PartType.Cylinder)
                end end
            end)
        end
        for _,bin in layout.bins do
            local x,z=bin.center.x,bin.center.z
            local foot=cf(x,bin.base,z)
            local up=rot(0,0,pi/2)
            draw("BinDrum",foot*cf(0,1.09,0)*up,2.18,1.48,1.48,pine,metal).Shape=Enum.PartType.Cylinder
            draw("BinLip",foot*cf(0,2.21,0)*up,0.14,1.57,1.57,iron,metal).Shape=Enum.PartType.Cylinder
            draw("BinShade",foot*cf(0,2.86,0)*up,0.11,1.64,1.64,iron,metal).Shape=Enum.PartType.Cylinder
            for _,k in {-1,1} do
                draw("BinSupport",foot*cf(k*0.61,2.54,0),0.14,0.54,0.17,iron,metal)
            end
            detail(x,z,36,function(add)
                for i=0,9 do
                    add("BinStave",foot*rot(0,pi*i/5,0)*cf(0,1.1,0.735),0.35,1.91,0.073,oak,wood)
                end
            end)
        end
        for _,p in layout.benches do seat(p,7.4,2.08,1.85) end
        for _,p in layout.lookouts do seat(p,8.3,1.7,1.57) end
        for _,x in path.bridges do
            detail(x,-56,68,function(add)
                for _,k in {-1,1} do
                    for z=layout.river.back+1,layout.river.front-1,5.75 do
                        local post=cf(x+4.86*k,0,z)
                        add("PostShoe",post*cf(0,0.285,0),0.68,0.23,0.74,iron,metal)
                        add("RailJoint",post*cf(0,2.98,0),0.55,0.18,0.54,brass,metal)
                    end
                end
            end)
        end
        for _,site in layout.shops do
            local x,z=site.center.x,site.center.z
            detail(x,z,62,function(add)
                for _,k in {-1,1} do
                    local f=cf(x+8.54*k,0,z+8.79)
                    add("DisplayMullion",f*cf(0,5.47,0),0.16,10.4,0.29,iron,metal)
                    add("DisplayLintel",f*cf(0,8.92,0),8.35,0.19,0.32,iron,metal)
                    add("DisplaySill",f*cf(0,0.74,0.38),8.35,0.10,0.44,iron,stone)
                    add("TillPanel",cf(x+2.32*k,1.63,z-1.855),4.51,2.32,0.09,oak,wood)
                    add("CounterEdge",cf(x+2.33*k,2.946,z-1.833),4.66,0.128,0.134,brass,metal)
                    add("DisplayCap",f*cf(0,9.33,0.15),0.37,0.62,0.18,brass,metal)
                    add("CanopyRib",cf(x+11.6*k,14.26,z+10.14),0.34,0.25,2.28,iron,metal)
                    add("InteriorDado",cf(x+12.32*k,1.01,z),0.16,1.48,16.96,oak,wood)
                    add("AwningTie",cf(x+11.6*k,12.68,z+10.04)*rot(-0.74,0,0),0.18,0.18,2.97,iron,metal)
                end
            end)
        end
        for _,p in layout.bikes do
            detail(p.x,p.z,44,function(add)
                for n=1,3 do for _,k in {-1,1} do
                    local x,z=p.x+2.5*n,p.z+k*1.6
                    add("StandFoot",cf(x,layout.surface(x,z).top+0.064,z),0.54,0.128,0.56,iron,metal)
                end end
            end)
        end
    end
    local function landmark(site,clock)
        local w,h,d=site.size.x,site.size.y,site.size.z
        local base=cf(site.center.x,0,site.center.z)
        draw("LandmarkPlinth",base*cf(0,0.63,0),w+0.62,1.15,d+0.62,iron,stone)
        draw("LandmarkCornice",base*cf(0,h-0.42,0),w+1.01,0.84,d+1.01,ivory,stone)
        for side=0,3 do
            local wall=base*rot(0,side*pi/2,0)*cf(0,0,(if side%2==0 then d else w)/2)
            if side==0 then
                draw("LandmarkStep",wall*cf(0,0.205,0.68),6.8,0.3,1.36,ivory,stone)
                if clock then
                    draw("ClockEntry",wall*cf(0,4.51,0.12),4.9,8.31,0.24,oak,wood)
                end
                draw("Portico",wall*cf(0,9.41,0.78),6.38,0.52,1.56,iron,metal)
                for _,k in {-1,1} do
                    draw("StoneColumn",wall*cf(k*2.98,4.75,0.89),0.42,8.80,0.42,ivory,stone)
                end
            else
                for _,k in {-1,1} do
                    local p=wall*cf(k*(if clock then 1.86 else 2.92),7.58,0)
                    draw("ArchFrame",p*cf(0,0,0.21),2.05,8.75,0.42,ivory,stone)
                    local win=draw("ArchWindow",p*cf(0,0,0.49),1.46,8.12,0.14,navy,metal)
                    draw("ArchSill",p*cf(0,-4.58,0.37),2.47,0.41,0.74,iron,stone)
                    table.insert(windows,win)
                end
            end
            if clock then
                draw("TowerLouvre",wall*cf(0,17.41,0.145),2.78,4.62,0.29,iron,metal)
                for i=-2,2 do
                    draw("TowerBlade",wall*cf(0,17.41+i*0.79,0.44),3.12,0.31,0.30,pine,metal)
                end
            end
        end
        if clock then
            draw("ClockBand",base*cf(0,12.85,0),w+0.78,0.62,d+0.78,ivory,stone)
            draw("ClockBand",base*cf(0,20.36,0),w+0.78,0.52,d+0.78,brass,metal)
        end
    end
    return {furniture=furniture,house=house,tree=tree,step=step,landmark=landmark}
end
return S
