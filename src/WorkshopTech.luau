-- Материалы, маркировка и оборудование мастерской. Узоры создаём внутри Place,
-- без внешнего контента и отдельных Part на каждое отверстие.
local Tech={}
local rgb,v=Color3.fromRGB,Vector3.new
local metal=Enum.Material.Metal
local frame,black,alloy=rgb(71,70,69),rgb(23,26,29),rgb(188,188,176)
local cream,gold,blue=rgb(237,226,194),rgb(232,179,73),rgb(51,140,214)
local teal,red=rgb(29,128,107),rgb(194,64,43)
local back,top,right=Enum.NormalId.Back,Enum.NormalId.Top,Enum.NormalId.Right

function Tech.print(p,face,value,ink,w,h)
    local surface=Instance.new("SurfaceGui")
    surface.Name="ScreenPrint"
    surface.Face=face
    surface.CanvasSize=Vector2.new(w or 340,h or 70)
    surface.MaxDistance=22
    surface.LightInfluence=0.78
    surface.Active=false
    local label=Instance.new("TextLabel")
    label.BackgroundTransparency=1
    label.Size=UDim2.fromScale(1,1)
    label.TextColor3=ink
    label.Font=Enum.Font.Code
    label.TextScaled=true
    label.Text=value
    label.Parent=surface
    surface.Parent=p
    return label
end
function Tech.grid(p,face,cols,rows,ink,mark)
    local row=string.rep(mark or "• ",cols-1)..(mark or "•")
    Tech.print(p,face,string.rep(row.."\n",rows-1)..row,ink,cols*15,rows*15)
end

-- Дополнительная оснастка обоих корпусов, в локальных осях нынешнего слота.
function Tech.chassis(c,detail,x,z,spec)
    local green=rgb(32,109,78)
    -- Латунные стойки между поддоном и платой, колодки и шлейфы.
    for _,y in {4.585,7.415} do
        for _,dz in {-1.635,1.375} do
            c("Standoff",0.1025,y,dz,0.025,0.122,0.122,gold).Shape=Enum.PartType.Cylinder
        end
    end
    c("ATXHeader",0.397,6.968,1.548,0.263,0.416,0.235,cream)
    c("ATXBoot",0.52,6.724,1.62,0.213,0.162,0.227,black)
    c("HarnessEntry",0.52,4.522,1.62,0.34,0.182,0.33,black)
    c("SATAPlug",0.976,4.184,0.91,0.125,0.121,0.268,black)
    c("DataLead",0.976,4.488,1.12,0.089,0.098,0.505,red)
    c("DataLead",0.976,4.633,1.33,0.092,0.216,0.091,red)
    c("DataLead",0.725,4.78,1.33,0.515,0.093,0.096,red)
    local socket=c("SocketFrame",0.276,6,-0.13,0.02,1.21,1.21,cream)
    Tech.print(socket,right,spec.socket,black)
    c("RetentionLever",0.308,6,-0.79,0.055,1.13,0.04,alloy)
    for _,k in {-1,1} do
        for _,j in {-1,1} do
            local pin=c("PCBMount",0.285,6+1.415*k,-0.13+1.505*j,0.046,0.096,0.096,gold)
            pin.Shape=Enum.PartType.Cylinder
        end
        c("CableGland",0.108,6+0.88*k,1.73,0.046,0.44,0.172,black)
        c("BoardRail",0.15,6+1.59*k,-0.14,0.1,0.07,3.55,alloy)
    end
    for j=0,1 do
        for _,k in {-1,1} do
            c("DimmLatch",0.409,6.37+0.865*k,0.67+0.48*j,0.123,0.141,0.178,frame)
        end
        c("DIMM",0.328,6.37,0.67+0.48*j,0.115,1.73,0.23,cream)
        c("SATA",0.369,4.78+j*0.268,1.33,0.202,0.185,0.295,if j==0 then blue else cream)
    end
    for j=0,4 do
        c("Trace",0.271,5.51+j*0.015,-1.036,0.012,0.012,0.6-0.09*j,rgb(166,173,104))
        c("Capacitor",0.404,7.045,-1.06+j*0.246,0.25,0.128,0.128,alloy).Shape=Enum.PartType.Cylinder
    end
    c("M2Key",0.395,5.387,0.32,0.074,0.159,0.089,gold)
    c("Chipset",0.357,5.28,0.96,0.15,0.45,0.48,green)
    for j=0,3 do c("ChipFin",0.486,5.17+0.077*j,0.96,0.101,0.035,0.45,alloy) end
    detail("RearIO",x-0.604,6.328,z-2.022,0.664,2.1,0.033,alloy,metal)
    for j=0,5 do
        local y=7.059-math.floor(j/2)*0.236
        detail("DataPort",x-0.737+j%2*0.262,y,z-2.051,0.201,0.093,0.035,if j>3 then blue else black)
    end
    detail("EthernetBezel",x-0.6,6.12,z-2.052,0.396,0.332,0.036,blue)
    detail("Ethernet",x-0.6,6.12,z-2.084,0.315,0.249,0.044,black)
    for j=0,2 do
        local pin=detail("AudioJack",x-0.794+j*0.187,5.661,z-2.064,0.042,0.134,0.134,({teal,blue,red})[j+1],metal)
        pin.Shape=Enum.PartType.Cylinder
        pin.Orientation=v(0,90,0)
    end
    local exhaust=detail("Exhaust",x+0.426,6.44,z-2.027,0.052,1.224,1.224,black)
    exhaust.Shape=Enum.PartType.Cylinder
    exhaust.Orientation=v(0,90,0)
    for n=1,7 do
        local a=2*math.pi*n/7
        detail("ExhaustFin",x+0.426+0.324*math.sin(a),6.44+0.324*math.cos(a),z-2.065,0.151,0.355,0.027,cream).Orientation=v(0,0,21-n*360/7)
    end
    local guard=detail("HexGuard",x+0.426,6.44,z-2.089,1.18,1.18,0.012,black)
    guard.Transparency=0.92
    Tech.grid(guard,Enum.NormalId.Front,7,6,frame,"O")
    local exhaustHub=detail("ExhaustHub",x+0.426,6.44,z-2.068,0.042,0.298,0.298,alloy)
    exhaustHub.Shape,exhaustHub.Orientation=Enum.PartType.Cylinder,v(0,90,0)
    for j=0,3 do detail("ExpansionSlot",x+0.111,4.58+0.173*j,z-2.039,1.38,0.093,0.045,black) end
    detail("ACSocket",x-0.47,3.84,z-2.043,0.524,0.291,0.046,black)
    detail("RockerSwitch",x+0.047,3.84,z-2.058,0.204,0.234,0.076,red)
    for _,sign in {-1,1} do
        for _,k in {-1,1} do
            local bolt=detail("FanStud",x+0.426+0.547*k,6.44+sign*0.547,z-2.067,0.086,0.109,0.109,alloy,metal)
            bolt.Shape,bolt.Orientation=Enum.PartType.Cylinder,v(0,90,0)
        end
        detail("IOStud",x-0.607,6.328+sign*0.973,z-2.057,0.05,0.09,0.09,black).Shape=Enum.PartType.Ball
        c("FanLatch",1.197,6+sign*0.55,-0.13,0.11,0.056,0.56,alloy)
    end
    local grille=c("TopMesh",1.14,7.793,0,1.72,0.025,3.55,black)
    grille.Transparency=0.63
    Tech.grid(grille,top,12,24,black,"+")
    for n=1,2 do
        local zc=-0.915+(n-1)*1.83
        c("FilterBrace",1.14,7.735,zc,1.74,0.049,0.041,frame)
    end
    local panel=detail("VektorBadge",x,3.412,z+2.034,1.281,0.164,0.047,black,metal)
    Tech.print(panel,back,string.upper(spec.model),cream)
end

function Tech.workshop(parent,origin,power)
    local scene=Instance.new("Model")
    scene.Name="ServiceEquipment"
    local function part(name,x,y,z,w,h,d,color,mat)
        local p=Instance.new("Part")
        p.Anchored=true
        p.Name=name
        p.Size=v(w,h,d)
        p.Position=origin+v(x,y,z)
        p.Material=mat or metal
        p.Color=color
        p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
        p.Parent=scene
        if mat==Enum.Material.Neon then power.neon("workshop",p) end
        return p
    end
    -- Глухая левая стена заканчивается на X = −15,5. Задняя стена застеклена.
    part("RouterPlate",-15.44,6.17,-9.25,0.12,1.35,4.52,alloy)
    for _,dy in {-0.51,0.51} do
        for _,dz in {-2.11,2.11} do
            part("MountScrew",-15.35,6.17+dy,-9.25+dz,0.06,0.105,0.105,black)
        end
    end
    part("AlpenetRouter",-15.04,6.17,-9.25,0.68,0.92,4,black)
    local vent=part("RouterVent",-14.94,6.643,-9.25,0.267,0.026,3.54,frame)
    Tech.grid(vent,top,2,24,black,"▪")
    for j=-1,1 do
        local z=-9.25+j*1.47
        part("AntennaPivot",-15.19,6.673,z,0.25,0.188,0.188,alloy).Shape=Enum.PartType.Cylinder
        part("Antenna",-15.19,7.428,z,0.10,1.54,0.10,black)
    end
    part("RouterInput",-14.602,5.921,-11.113,0.196,0.143,0.159,alloy):SetAttribute("WirePort","routerDC")
    part("RouterAdapter",-14.86,3.464,-11.113,0.721,0.354,0.59,frame)
    part("WallOutlet",-15.24,3.481,-11.113,0.28,0.692,0.756,cream)
    part("DCBoot",-14.477,3.632,-11.113,0.107,0.146,0.157,black):SetAttribute("WirePort","adapter")
    local indicators={}
    for i=1,8 do
        local z=-10.825+(i-1)*0.45
        part("RJ45",-14.67,6.12,z,0.06,0.338,0.372,blue)
        part("PortInset",-14.62,6.12,z,0.044,0.253,0.304,black)
        indicators[i]=part("LinkLED",-14.66,6.44,z,0.08,0.053,0.104,frame,Enum.Material.Neon)
    end
    scene.Parent=parent
    local active=rgb(95,236,163)
    return function(data)
        for i=1,2 do
            local pc=data.pcs[i]
            local color=if pc and (pc.trip or pc.fault~="") then red elseif pc and pc.on then active else frame
            if indicators[i].Color~=color then
                indicators[i].Color=color
            end
        end
    end
end
return Tech
