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
        c("DIMM",0.328,6.37,0.67+0.48*j,0.115,1.73,0.23,cream)
        c("SATA",0.369,4.78+j*0.268,1.33,0.202,0.185,0.295,if j==0 then blue else cream)
    end
    for j=0,4 do
        c("Trace",0.272,5.51+j*0.015,-0.64,0.012,0.012,1.03-0.09*j,rgb(166,173,104))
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
    for j=0,3 do detail("ExpansionSlot",x+0.111,4.58+0.173*j,z-2.039,1.38,0.093,0.045,black) end
    detail("ACSocket",x-0.47,3.84,z-2.043,0.524,0.291,0.046,black)
    detail("RockerSwitch",x+0.047,3.84,z-2.058,0.204,0.234,0.076,red)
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

function Tech.workshop(parent,origin,farm)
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
        return p
    end
    -- Сетевое оборудование принадлежит мастерской и не даёт дополнительного дохода.
    part("RouterShelf",-0.65,5.019,-11.285,4.26,0.125,1.369,frame)
    part("AlpenetRouter",-0.65,5.396,-11.33,3.996,0.629,1.044,black)
    for j=-1,1 do part("Antenna",-0.65+j*1.471,6.386,-11.64,0.099,1.54,0.102,black) end
    local indicators={}
    for i=1,8 do
        local x=-2.676+0.45*i
        part("RJ45",x,5.351,-10.785,0.372,0.338,0.059,blue)
        part("PortInset",x,5.351,-10.742,0.304,0.253,0.045,black)
        indicators[i]=part("LinkLED",x,5.602,-10.762,0.104,0.053,0.069,frame,Enum.Material.Neon)
    end
    local rack=part("ServerRack",12.29,3.026,-10.665,4.17,6,2.641,frame)
    rack.CanCollide,rack.CanQuery=true,true
    part("RackBackplane",12.29,3.148,-9.327,3.847,5.44,0.056,black)
    for _,side in {-1,1} do
        part("RackRail19",12.29+1.871*side,3.148,-9.251,0.124,5.44,0.11,alloy)
        part("RackFoot",12.29+1.742*side,0.162,-9.582,0.271,0.268,0.956,black)
    end
    local ups=part("UPS",12.29,1.114,-9.165,3.55,1.26,0.24,frame)
    Tech.print(ups,back,"ALPENET    /    UPS",cream)
    for row=1,2 do
        local y=1.22+row*1.14
        part("RackServer",12.29,y,-9.159,3.55,1.047,0.255,alloy)
        for i=1,4 do
            local x=10.685+i*0.446
            part("DriveCaddy",x,y,-8.985,0.403,0.807,0.121,black)
            part("DriveTab",x,y-0.19,-8.911,0.268,0.116,0.058,frame)
        end
        local vent=part("ServerGrille",13.194,y,-9.011,1.425,0.791,0.068,black)
        Tech.grid(vent,back,10,5,alloy)
        indicators[8+row]=part("NodeLED",13.801,y+0.434,-8.999,0.158,0.068,0.074,teal,Enum.Material.Neon)
    end
    part("PowerRail",12.29,4.423,-9.174,3.54,0.642,0.235,frame)
    for i=0,5 do
        local x=11.016+i*0.5
        part("Breaker",x,4.423,-9.024,0.381,0.493,0.103,cream)
        part("BreakerTab",x,4.498,-8.947,0.221,0.124,0.084,if i==0 then red else black)
    end
    local display=part("RackDisplay",12.29,5.278,-9.18,3.488,0.739,0.22,black)
    local label=Tech.print(display,back,"",rgb(140,224,208),480,94)
    label.Name="RackWatts"
    scene.Parent=parent
    local active=rgb(95,236,163)
    return function(data)
        local watts=0
        for i=1,2 do
            local pc=data.pcs[i]
            local color=if pc and (pc.trip or pc.fault~="") then red elseif pc and pc.on then active else frame
            if indicators[i].Color~=color then
                indicators[i].Color=color
                indicators[8+i].Color=color
            end
            if pc and pc.on then watts+=farm.watts(pc,i) end
        end
        local message="ALPENET   /   "..watts.." W"
        if label.Text~=message then label.Text=message end
    end
end
return Tech
