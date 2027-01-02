-- Периметр без скрытых стен за стеклом. Каждый фасад раскроен по проёмам.
local Shell={}
local rgb,v=Color3.fromRGB,Vector3.new
local brick,metal,glass=Enum.Material.Brick,Enum.Material.Metal,Enum.Material.Glass
local plaster,terra,oak=rgb(223,214,195),rgb(149,76,58),rgb(148,99,63)
local slate,coal,ivory=rgb(54,73,93),rgb(31,40,47),rgb(232,228,211)
local tile=rgb(122,57,43)

function Shell.build(part,light)
    local inside={}
    -- u — вдоль стены, n — наружу от её внешней плоскости.
    local function facade(side,normal,face,thick,first,last,openings)
        local function block(name,u,y,n,w,h,d,c,mat)
            local a=face+normal*n
            if side then return part(name,a,y,u,d,h,w,c,mat) end
            return part(name,u,y,a,w,h,d,c,mat)
        end
        local function trim(...)
            local p=block(...)
            p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
            return p
        end
        local function wall(a,b,low,high)
            if b<=a or high<=low then return end
            if side and normal==1 and a<13.5 and b>13.5 then
                wall(a,13.5,low,high)
                wall(13.5,b,low,high)
                return
            end
            local finish=side and normal==1 and a>=13.5
            local name=if finish and #inside==0 then "FinishWall" elseif side then "SideWall" else "FacadeWall"
            local panel=block(name,(a+b)/2,(low+high)/2,-thick/2,b-a,high-low,thick,plaster)
            if finish then table.insert(inside,panel) end
            if low==0.03 then
                block("Footing",(a+b)/2,0,-thick/2,b-a,0.06,thick,slate)
                -- Кирпич обрывается у пилястр и портала, не проходит сквозь них.
                local function base(l,r)
                    l,r=math.max(l,a),math.min(r,b)
                    if r<=l then return end
                    block("PlinthBrick",(l+r)/2,1.08,0.07,r-l,2.4,0.14,terra,brick)
                    trim("PlinthCap",(l+r)/2,2.36,0.105,r-l,0.16,0.21,ivory)
                end
                if side then
                    base(first,12.28)
                    if normal<0 then
                        base(13.06,13.72)
                        base(19.88,last)
                    else base(13.06,last) end
                else base(a,b) end
            end
        end
        local function window(a,b,low,high,name,count)
            local w,h=b-a,high-low
            local u,y=(a+b)/2,(low+high)/2
            local panoramic=name=="Panorama"
            local frame=if panoramic then 0.22 else 0.17
            local depth=thick-0.1
            local n=-thick/2
            local pane=block(name,u,y,n,w-2*frame,h-2*frame,0.12,rgb(133,193,215),glass)
            pane.Transparency=if name=="Frosted" then 0.24 elseif panoramic then 0.88 else 0.70
            for _,s in {-1,1} do
                block("WindowTrim",u,y+s*(h-frame)/2,n,w,frame,depth,slate,metal)
                block("WindowJamb",u+s*(w-frame)/2,y,n,frame,h-2*frame,depth,slate,metal)
                trim("WindowReveal",u+s*(w+0.22)/2,y,0.08,0.22,h,0.16,ivory)
            end
            -- Внутренний штапик прижимает стекло к четверти профиля.
            for _,k in {-1,1} do
                trim("GlazingBead",u,y+k*(h/2-frame-0.037),n-0.109,w-2*frame,0.074,0.098,coal,metal)
                trim("PaneSeal",u+k*(w/2-frame-0.037),y,n-0.107,0.074,h-2*frame-0.148,0.094,coal)
            end
            for i=1,count-1 do
                for _,faceSign in {-1,1} do
                    local d=depth/2-0.08
                    trim("WindowMullion",a+w*i/count,y,n+faceSign*(0.06+d/2),0.14,h-2*frame-(if faceSign<0 then 0.148 else 0),d,slate,metal)
                end
            end
            trim("WindowSill",u,low-0.115,0.23,w+0.84,0.23,0.46,slate,metal)
            trim("WindowCrown",u,high+0.14,0.12,w+0.8,0.28,0.24,ivory)
        end
        local edge=first
        for _,hole in openings do
            local a,b,lo,hi,name,bays=table.unpack(hole)
            wall(edge,a,0.03,13.5)
            wall(a,b,0.03,lo)
            wall(a,b,hi,13.5)
            if name then window(a,b,lo,hi,name,bays) end
            edge=b
        end
        wall(edge,last,0.03,13.5)
        trim("EavesBand",(first+last)/2,13.19,0.1,last-first,0.42,0.2,ivory)
    end
    facade(false,-1,-13,1,-16.5,16.5,{{-15.35,15.35,3.8,10.8,"Panorama",6}})
    facade(false,1,37.3,0.6,-16.5,16.5,{
        {-13.65,-7.95,5.4,10.3,"ApartmentWindow",2},
        {-2.94,1.26,5.4,10.3,"ApartmentWindow",2},
        {9.7,14.74,5.4,10.3,"ApartmentWindow",2}})
    facade(true,-1,-16.5,1,-12,36.7,{
        {-5.6,-0.6,6.35,11.38,"SideWindow",2},
        {1,9,8.52,11.38,"SideWindow",3},
        {14,19.6,0.03,9.03},
        {21.35,26.05,9.2,11.38,"SideWindow",2},
        {28.24,34.86,5.4,10.3,"SideWindow",2}})
    facade(true,1,16.5,1,-12,36.7,{
        {-10.85,-4.18,4.52,10.38,"SideWindow",2},
        {-2.5,10.5,0.03,10.03},
        {14.48,18.86,4.52,10.38,"SideWindow",2},
        {21.76,25.86,9.2,11.38,"Frosted",2},
        {29.05,35.27,5.4,10.38,"Frosted",2}})
    for _,side in {-1,1} do
        part("BrickPier",side*16.62,6.68,-12.57,0.24,13.6,1.14,terra,brick)
        part("BrickPier",side*16.62,6.68,37.07,0.24,13.6,0.74,terra,brick)
        for _,z in {-11.7,35.97} do
            part("DrainPipe",side*16.83,7.14,z,14.36,0.26,0.26,coal,metal,nil,v(0,0,90)).Shape=Enum.PartType.Cylinder
            part("DrainElbow",side*16.83,14.22,z+(if z<0 then -1.02 else 1.02),0.28,0.28,2.1,coal,metal)
        end
        part("StoreyPier",side*16.61,6.43,12.67,0.22,13.10,0.78,terra,brick)
    end
    -- Крыльцо со свободным проходом до тротуара. Верх покрытия улицы 0,073.
    part("Porch",-18.21,0.105,16.8,2.98,0.33,7.62,slate,Enum.Material.Slate)
    part("PorchLanding",-16.61,0.105,16.8,0.22,0.33,5.6,slate,Enum.Material.Slate)
    part("PorchStep",-20.05,0.05,16.8,0.7,0.22,7.62,ivory,brick)
    part("PorchRoof",-18.49,10.02,16.8,3.98,0.31,7.44,coal,metal)
    part("PorchFascia",-20.48,10.07,16.8,0.18,0.5,8.4,terra,brick)
    for _,k in {-1,1} do
        part("PorchPost",-19.34,5.0675,16.8+k*3.48,0.36,9.595,0.36,oak,Enum.Material.Wood)
        part("StreetFrame",-16.61,4.455,16.8+k*2.94,0.22,9.15,0.28,slate,metal)
    end
    part("StreetTransom",-16.61,9.23,16.8,0.22,0.40,6.16,slate,metal)
    light(part("PorchLamp",-18.45,9.79,16.8,0.36,0.15,4,ivory),10,0.36,ivory,"hall")
    -- Одна плита потолка, одинаковый карниз на четырёх фасадах и два ската.
    part("Roof",0,14,12.15,33.2,1,50.5,ivory)
    local rise,run=5.8,25.25
    local slope=math.atan(rise/run)
    local span=math.sqrt(rise^2+run^2)
    for _,side in {-1,1} do
        local angle=v(math.deg(slope)*side,0,0)
        local mid=12.15+side*run/2
        part("RoofSlope",0,14.64+rise/2,mid,34.6,0.34,span+1.6,terra,brick,nil,angle)
        for j=1,7 do
            local t=j/7
            part("TileBand",0,14.836+rise*(1-t),12.15+side*run*t,34.64,0.08,0.18,tile,brick,nil,angle).CanCollide=false
        end
        for _,edge in {-1,1} do
            part("HouseGable",edge*16.28,14.5+rise/2,mid,0.48,rise,run,plaster,brick,
                "WedgePart",v(0,if side==-1 then 0 else 180,0))
            part("Bargeboard",edge*17.35,14.56+rise/2,mid,0.1,0.49,span+1.6,slate,metal,nil,angle)
        end
        part("AtticGrille",side*16.61,16.86,12.15,0.18,2.38,4.48,coal,metal)
        for j=-2,2 do part("Louvers",side*16.8,16.86+j*0.41,12.15,0.2,0.13,4.22,oak,metal) end
        part("RainGutter",0,14.24,12.15+side*(run+0.76),34.8,0.31,0.32,coal,metal)
    end
    part("RidgeTile",0,20.54,12.15,34.89,0.41,0.7,tile,brick)
    part("GateTrim",16.58,10.24,4,0.16,0.42,13.68,slate,metal)
    for _,z in {-3.18,11.18} do
        local sconce=part("GateSconce",16.68,8.74,z,0.36,1.24,0.4,slate,metal)
        light(sconce,11,0.34,rgb(255,215,159),"workshop")
    end
    return inside
end
return Shell
