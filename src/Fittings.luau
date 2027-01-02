-- Неподвижная отделка. Один раз при создании личного дома, без физики и событий.
local Fittings={}
local rgb,v=Color3.fromRGB,Vector3.new
local metal,wood,cloth=Enum.Material.Metal,Enum.Material.WoodPlanks,Enum.Material.Fabric
local steel,iron,black=rgb(177,185,188),rgb(54,73,93),rgb(30,38,44)
local white,cream,oak=rgb(225,229,231),rgb(232,222,199),rgb(149,100,64)
local teal,brass=rgb(44,119,124),rgb(203,149,80)
local cyl=Enum.PartType.Cylinder
local up=v(0,0,90)
function Fittings.new(parent,origin)
    local group=Instance.new("Model")
    group.Name="Fittings"
    group.Parent=parent
    return function(name,x,y,z,w,h,d,c,mat,orientation,shape)
        local p=Instance.new("Part")
        p.Anchored=true
        p.Name,p.Size,p.Position=name,v(w,h,d),origin+v(x,y,z)
        p.Color,p.Material=c,mat or Enum.Material.SmoothPlastic
        if orientation then p.Orientation=orientation end
        if shape then p.Shape=shape end
        p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
        p.Parent=group
        return p
    end
end

function Fittings.bath(add)
    -- Стыки соседних хорд перекрываются внутри керамики. Локальная Y наклонена
    -- по нормали к овалу. Наклон постепенно переходит в горизонтальный ободок.
    for i=0,19 do
        local angle=math.pi*i/10
        local u,w=math.sin(angle),math.cos(angle)
        local function band(name,y,rx,rz,h,depth,pitch,color)
            local length=math.sqrt((rx*w)^2+(rz*u)^2)
            local yaw=math.deg(math.atan2(rz*u,rx*w))
            local width=2*math.tan(math.pi/20)*(length+0.215*rx*rz/(length*length))
            add(name,12.2+rx*u,y,33.54+rz*w,width,h,depth,color,nil,v(pitch,yaw,0)).Reflectance=0.07
        end
        band("BowlSection",1.064,0.64,0.81,0.49,0.26,32,white)
        band("BowlSection",1.471,0.875,1.10,0.56,0.31,29,white)
        band("BowlSection",1.812,1.015,1.302,0.255,0.374,5,white)
        band("RimSeat",2.06,1.021,1.293,0.2,0.342,4,rgb(245,244,233))
    end
    for _,k in {-1,1} do
        add("SeatPivot",12.2+k*0.68,2.1,34.853,0.34,0.2,0.2,steel,metal,nil,cyl)
        add("PivotFoot",12.2+k*0.68,1.96,34.95,0.21,0.27,0.28,steel,metal)
        add("LidHinge",12.2+k*0.68,2.25,34.935,0.158,0.346,0.12,steel,metal,v(16,0,0))
        add("SeatPad",12.2+k*1.02,1.941,33.54,0.19,0.066,0.38,black)
        add("LidStop",12.2+k*0.66,3.8,34.94,0.09,0.15,0.15,cream,nil,v(0,90,0),cyl)
        add("FloorBolt",12.2+k*0.71,0.18,33.52,0.12,0.27,0.27,steel,metal,up,cyl)
    end
    add("FlushBezel",12.2,4.35,35.67,0.06,0.59,0.59,black,metal,up,cyl)
    add("CisternSeam",12.2,4.16,35.92,2.458,0.04,1.55,iron)
    add("SupplyValve",10.57,1.13,36.41,0.58,0.26,0.26,steel,metal,v(0,90,0),cyl)
    add("Stopcock",10.57,1.13,36.08,0.12,0.41,0.41,teal,metal,v(0,90,0),cyl)
    -- Гибкая подводка от вентиля к нижнему патрубку бачка.
    local a=v(10.57,1.13,36.28)
    for i=1,7 do
        local t=math.pi*i/7
        local b=v(11.25-0.68*math.cos(t),1.13-0.61*math.sin(t)+0.25*i/7,36.28)
        local mid=(a+b)*0.5
        add("BraidedHose",mid.X,mid.Y,mid.Z,(b-a).Magnitude+0.033,0.093,0.093,steel,metal,
            v(0,0,math.deg(math.atan2(b.Y-a.Y,b.X-a.X))),cyl)
        a=b
    end
    add("RollBracket",15.175,2.73,32.89,0.65,0.18,0.17,iron,metal)
    add("RollAxle",14.91,2.73,32.26,1.38,0.16,0.16,steel,metal,v(0,90,0),cyl)
    add("PaperRoll",14.91,2.73,32.25,1.01,0.98,0.98,cream,nil,v(0,90,0),cyl)
    add("PaperTail",14.395,2.37,32.25,0.035,0.83,0.97,white,nil,v(0,0,-6))
    add("BrushCup",14.57,0.601,35.2,1.042,0.78,0.78,teal,metal,up,cyl)
    add("BrushCollar",14.57,1.132,35.2,0.09,0.8,0.8,steel,metal,up,cyl)
    add("BrushStem",14.57,1.87,35.2,1.5,0.102,0.102,black,metal,up,cyl)
    add("BrushHandle",14.57,2.75,35.2,0.67,0.184,0.184,steel,metal,up,cyl)
    add("WasteBin",9.78,0.961,34.41,1.762,1.46,1.46,iron,metal,up,cyl)
    add("BinRim",9.78,1.86,34.41,0.106,1.57,1.57,black,nil,up,cyl)
    add("BinLid",9.78,1.97,34.41,0.14,1.54,1.54,steel,metal,up,cyl)
    add("Pedal",9.78,0.25,33.54,0.63,0.1,0.54,steel,metal,v(8,0,0))
    add("VanityDoor",13.975,1.682,26,0.09,2.52,3.7,oak,wood)
    add("VanityBar",13.917,2.55,26,0.026,0.135,1.52,iron,metal)
    for _,k in {-1,1} do
        add("LedgeGusset",15.28,3.806,26+1.6*k,0.526,0.082,0.116,steel,metal,v(0,0,-44))
        add("VanityHinge",13.956,1.682+0.88*k,27.707,0.241,0.102,0.102,steel,metal,up,cyl)
    end
    add("MirrorLedge",15.11,4.066,26,0.78,0.148,4.18,iron,metal)
end

function Fittings.bedroom(add)
    add("ClosetBase",-14.405,0.226,23.425,2.09,0.392,6.17,iron,metal)
    add("ClosetCap",-14.38,8.955,23.425,2.24,0.15,6.4,oak,wood)
    for _,k in {-1,1} do
        add("ClosetSide",-14.49,4.651,23.425+3.137*k,2.02,8.458,0.126,oak,wood)
        for _,h in {3.224,5.176} do
            add("ClosetSocket",-13.307,h,23.425+0.26*k,0.062,0.193,0.193,brass,metal,nil,cyl)
        end
        add("BedRail",-12.2+k*3.21,1.115,31.9,0.18,1.07,8.8,oak,wood)
        add("DuvetDrop",-12.2+k*3.283,2.335,30.77,0.046,0.79,6.318,teal,cloth)
        add("PillowSeam",-12.2+k*1.58,2.87,34.21,2.86,0.043,0.055,cream,cloth)
        for _,z in {27.86,35.89} do
            add("BedFoot",-12.2+k*2.9,0.305,z,0.38,0.55,0.4,iron,metal)
        end
        for _,z in {34.55,36.45} do
            add("NightFoot",-7.55+k*1.064,0.21,z,0.24,0.36,0.24,iron,metal)
        end
        add("AlarmFoot",-7.55+k*0.83,3.052,35.03,0.29,0.124,0.64,black)
        add("AlarmKey",-7.55+k*0.808,4.13,35.03,0.26,0.092,0.34,steel,metal)
    end
    add("ClosetShadow",-13.499,4.65,23.425,0.038,8.44,6.144,black)
    add("Footboard",-12.2,1.115,27.61,6.24,1.07,0.22,oak,wood)
    for _,y in {1.707,2.485} do add("MattressPiping",-12.2,y,27.589,6.515,0.048,0.04,cream,cloth) end
    add("DuvetFold",-12.2,2.97,33.53,6.47,0.16,0.79,rgb(155,191,181),cloth)
    for i=-1,1 do add("Tuft",-12.2+i*1.95,3.882,36.237,1.9,1.93,0.126,teal,cloth) end
    add("NightTop",-7.55,2.892,35.5,2.7,0.196,2.4,oak,wood)
    for i=1,2 do
        local y=0.398+(i-0.5)*1.193
        add("NightDrawer",-7.55,y,34.4,2.58,1.151,0.2,oak,wood)
        for _,k in {-1,1} do
            add("DrawerStud",-7.55+k*0.435,y+0.152,34.298,0.086,0.122,0.122,iron,metal,v(0,90,0),cyl)
        end
        add("DrawerGrip",-7.55,y+0.152,34.257,1.02,0.123,0.086,brass,metal)
    end
end
function Fittings.workshop(add)
    -- Клеёная столешница. Торцевые планки стягивают пять отдельных досок.
    for j=0,4 do
        local z=10.25+j*0.5
        add("BeechPlank",-8.7,3.14,z,7.58,0.32,0.488,rgb(173+j%3*9,108+j%2*13,62+j%4*4),Enum.Material.Wood)
        if j>0 then add("BenchJoint",-8.7,3.131,z-0.25,7.58,0.302,0.012,iron,metal) end
    end
    for _,k in {-1,1} do
        local x=-8.7+k*3.87
        add("EndCleat",x,3.14,11.25,0.16,0.32,2.5,oak,Enum.Material.Wood)
        add("BenchAngle",x-k*0.025,2.899,11.25,0.15,0.162,2.3,iron,metal)
        for _,z in {10.22,12.28} do
            add("BenchFerrule",x-0.204*k,3.293,z,0.023,0.167,0.167,iron,metal,up,cyl)
            add("BenchScrew",x-0.204*k,3.302,z,0.014,0.108,0.108,steel,metal,up,cyl)
            add("BenchSlot",x-0.204*k,3.309,z,0.072,0.005,0.016,black,metal,v(0,29*k,0))
        end
    end
    add("BarChannel",-8.7,4.782,12.315,7.29,0.184,0.37,iron,metal)
    -- Сварная рама верстака и две тумбы с выдвижными секциями.
    for _,z in {10.305,12.182} do add("BenchStringer",-8.7,2.833,z,3.41,0.294,0.17,iron,metal) end
    add("BenchBrace",-8.7,0.549,12.192,3.41,0.244,0.19,iron,metal)
    for _,x in {-11.43,-5.97} do
        add("CabinetShell",x,1.661,11.44,2.05,2.638,2.02,iron,metal)
        for j=1,3 do
            local y=0.36+(j-0.5)*0.86
            add("ToolDrawer",x,y,10.34,1.917,0.81,0.18,if j==3 then teal else steel,metal)
            add("ToolSlide",x,y+0.322,10.232,1.783,0.056,0.036,black,metal)
            add("DrawerPull",x,y+0.148,10.166,1.31,0.104,0.168,iron,metal)
        end
        for _,k in {-1,1} do add("CabinetSkid",x+k*0.814,0.186,11.39,0.23,0.312,1.892,black) end
    end
    add("VisePlate",-10.965,3.389,10.815,1.94,0.178,1.484,iron,metal)
    add("ViseSwivel",-10.965,3.569,10.815,0.182,1.315,1.315,steel,metal,up,cyl)
    add("ViseSlide",-10.965,3.875,10.492,0.825,0.43,1.817,teal,metal)
    for _,k in {-1,1} do
        for _,side in {-1,1} do
            add("BaseNut",-10.965+0.822*side,3.537,10.815+k*0.574,0.118,0.187,0.187,steel,metal,up,cyl)
        end
        local a=math.rad(64)
        add("SpindleStop",-10.965+0.731*k*math.cos(a),3.862+0.731*k*math.sin(a),9.205,
            0.116,0.19,0.19,steel,metal,v(0,0,64),cyl)
        for j=-4,4 do
            add("JawKnurl",-10.965+j*0.136,4.449,10.4+k*0.155,0.024,0.241,0.012,iron,metal,v(0,0,21*k))
        end
        add("ViseJaw",-10.965,4.173,10.4+k*0.419,1.257,0.728,0.333,teal,metal)
        add("JawInsert",-10.965,4.449,10.4+k*0.204,1.34,0.263,0.097,steel,metal)
    end
    add("ViseSpindle",-10.965,3.883,9.356,0.52,0.262,0.262,steel,metal,v(0,90,0),cyl)
    for j=1,5 do
        add("LeadThread",-10.965,3.883,9.338+0.042*j,0.022,0.289,0.289,iron,metal,v(0,86,0),cyl)
    end
    add("SpindleCollar",-10.965,3.883,9.604,0.091,0.395,0.395,brass,metal,v(0,90,0),cyl)
    add("TommyBar",-10.965,3.862,9.205,1.47,0.105,0.105,iron,metal,v(0,0,64),cyl)
end

function Fittings.dining(add)
    for _,k in {-1,1} do
        add("Apron",-1.75+1.28*k,2.724,23.52,0.14,0.312,3.84,oak,wood)
        add("EndApron",-1.75,2.724,23.52+2.06*k,2.28,0.312,0.134,iron,metal)
        if k>0 then add("EdgeBand",-1.75+k*1.623,3.041,23.52,0.046,0.215,4.739,brass,metal) end
    end
    for _,z in {22.33,24.71} do
        add("ChairBase",1,1.545,z,1.971,0.19,1.92,iron,metal)
        for _,k in {-1,1} do
            add("ChairBrace",1,0.839,z+k*0.91,1.48,0.138,0.113,iron,metal)
            for _,x in {0.16,1.84} do add("ChairPad",x,0.08,z+k*0.91,0.227,0.1,0.222,black) end
        end
        add("ChairCushion",1.979,3.318,z,0.102,1.761,1.935,teal,cloth)
    end
end
return Fittings
