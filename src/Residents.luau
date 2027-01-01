-- Декоративные R6 живут только на клиенте своего города. Один планировщик, без Humanoid и сетевой физики.
local Residents={}
local v,cf,rot,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local cloth,metal=Enum.Material.Fabric,Enum.Material.Metal
local ink,cream,gold=rgb(33,46,61),rgb(245,233,206),rgb(251,187,74)
local skin={rgb(218,159,116),rgb(127,81,61),rgb(239,193,157),rgb(174,109,76)}
local hair={rgb(48,33,27),rgb(109,71,41),rgb(180,108,71),rgb(225,183,116),rgb(161,156,147)}
-- Роль, рост, цвет кожи, волос, крой, цвет куртки, аксессуар.
local cast={
    {"Vendor",0.97,1,1,"bun",rgb(57,133,103),"Apron"},
    {"Vendor",1.07,2,2,"crop",rgb(213,152,67),"Vest"},
    {"Vendor",1.01,3,3,"bob",rgb(172,88,121),"Tape"},
    {"Vendor",1.04,4,1,"cap",rgb(65,118,144),"Toolbelt"},
    {"Passenger",0.93,2,1,"puff",rgb(79,152,168),"Backpack"},
    {"Passenger",1.08,3,5,"crop",rgb(106,111,135),"Briefcase"},
    {"Mechanic",1.03,4,1,"cap",rgb(38,99,114),"Wrench"},
    {"Mechanic",0.98,3,4,"bun",rgb(183,94,58),"Wrench"},
    {"Shopper",1.00,2,1,"bob",rgb(211,132,90),"Bag"},
    {"Shopper",0.92,1,2,"cap",rgb(129,147,87),"Backpack"},
    {"Shopper",1.07,4,3,"puff",rgb(87,109,167),"Bag"},
    {"Shopper",0.96,3,5,"bob",rgb(126,91,140),"Scarf"},
}
local stores={"grocery","toys","clothes","hardware"}
local walks={
    {"first2","first15","first3","groceryWalk","groceryDoor","grocery"},
    {"last2","last15","last3","toysWalk","toysDoor","toys"},
    {"last9","last8","last11","last12","clothesWalk","clothesDoor","clothes"},
    {"first11","first12","hardwareWalk","hardwareDoor","hardware"},
}

local function rig(index)
    local role,h,tone,colour,cut,coat,accessory=table.unpack(cast[index])
    local model=Instance.new("Model")
    model.Name="Resident"..index
    model:SetAttribute("Role",role)
    model:SetAttribute("Style",cut.."/"..accessory)
    local actor={model=model,role=role,trim={},joints={},height=2.7*h}
    local function part(name,w,y,d,c,mat)
        local p=Instance.new("Part")
        p.Name=name
        p.Size=v(w,y,d)*h
        p.Material=mat or Enum.Material.SmoothPlastic
        p.Color=c
        p.Anchored=false
        p.Massless=true
        p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
        p.Parent=model
        return p
    end
    local root=part("HumanoidRootPart",1.75,1.8,0.84,ink)
    root.Transparency=1
    root.Anchored=true
    model.PrimaryPart=root
    local function attach(base,p,name,x,y,z,offset)
        local joint=Instance.new("Motor6D")
        joint.Name=name
        joint.Part0,joint.Part1=base,p
        joint.C0=cf(x*h,y*h,z*h)
        joint.C1=cf(0,(offset or 0)*h,0)
        joint.Parent=base
        if offset then actor.joints[name]={joint,joint.C0} end
        return p
    end
    local torso=attach(root,part("Torso",1.78,1.8,0.9,coat,cloth),"RootJoint",0,0,0)
    local head=attach(torso,part("Head",1.1,1.1,1.1,skin[tone]),"Neck",0,0.9,0,-0.55)
    local mesh=Instance.new("SpecialMesh")
    mesh.MeshType,mesh.Scale=Enum.MeshType.Head,v(1.15,1,1.15)
    mesh.Parent=head
    local face=Instance.new("Decal")
    face.Name,face.Face,face.Texture="face",Enum.NormalId.Front,"rbxasset://textures/face.png"
    face.Parent=head
    local function trim(base,name,x,y,z,w,sy,d,color,mat)
        local p=part(name,w,sy,d,color,mat or cloth)
        attach(base,p,name.."Joint",x,y,z)
        table.insert(actor.trim,p)
        return p
    end
    local right
    for _,sign in {-1,1} do
        local side=if sign<0 then "Left" else "Right"
        local arm=attach(torso,part(side.." Arm",0.76,1.58,0.79,coat,cloth),side.." Shoulder",1.28*sign,0.72,0,0.61)
        trim(arm,"Hand",0,-0.85,0,0.72,0.41,0.73,skin[tone],Enum.Material.SmoothPlastic)
        if sign>0 then right=arm end
        local leg=attach(torso,part(side.." Leg",0.85,1.8,0.82,ink,cloth),side.." Hip",0.45*sign,-0.9,0,0.9)
        trim(leg,"Shoe",0,-0.76,-0.09,0.87,0.28,1.05,if index%2==1 then cream else rgb(94,71,51))
    end
    trim(head,"Hair",0,0.43,0,1.29,0.36,1.29,hair[colour])
    if cut=="cap" then
        trim(head,"Cap",0,0.58,0,1.35,0.29,1.31,ink)
        trim(head,"Peak",0,0.46,-0.79,1.35,0.09,0.49,gold)
    elseif cut=="bob" then
        for _,k in {-1,1} do trim(head,"Bob",0.62*k,0,0.1,0.2,1.14,1.07,hair[colour]) end
    elseif cut~="crop" then
        local puff=cut=="puff"
        trim(head,cut,0,0.61,if puff then 0 else 0.63,if puff then 1.65 else 0.74,0.9,
            if puff then 1.55 else 0.8,hair[colour]).Shape=Enum.PartType.Ball
    end
    if role=="Vendor" then trim(torso,"Pin",0.47,0.48,-0.47,0.54,0.2,0.07,cream) end
    if accessory=="Wrench" then
        trim(right,"Wrench",0,-0.86,-0.57,0.13,0.15,1.28,cream,metal)
        for _,k in {-1,1} do trim(right,"Jaw",0.12*k,-0.86,-1.27,0.1,0.2,0.34,cream,metal) end
        trim(torso,"Reflector",0,0.27,-0.47,1.77,0.19,0.07,gold)
    elseif accessory=="Bag" or accessory=="Briefcase" then
        trim(right,accessory,0.15,-1.44,0,0.62,0.93,1.33,if accessory=="Bag" then gold else rgb(99,74,63))
    elseif accessory=="Backpack" then
        trim(torso,accessory,0,0.08,0.73,1.27,1.5,0.65,ink)
        trim(torso,"Pocket",0,-0.28,1.12,1.02,0.51,0.18,gold)
    elseif accessory=="Scarf" then
        trim(torso,accessory,0,0.82,0,1.86,0.27,1.11,cream)
        trim(torso,"Fringe",-0.36,0.23,-0.53,0.34,1,0.11,cream)
    elseif accessory=="Tape" then
        for _,k in {-1,1} do trim(torso,accessory,0.26*k,0,-0.5,0.13,1.58,0.1,gold) end
    elseif accessory=="Apron" then
        trim(torso,accessory,0,-0.45,-0.49,1.27,1.72,0.1,cream)
    elseif accessory=="Toolbelt" then
        trim(torso,accessory,0,-0.64,0,1.85,0.31,0.96,gold)
    else
        for _,k in {-1,1} do trim(torso,accessory,0.47*k,-0.23,-0.5,0.32,1.29,0.12,ink) end
    end
    return actor
end

local function animate(actor,seconds,walking,acting)
    local stride=if walking then 0.43*math.sin(6.6*seconds) else 0
    local gesture=if acting then 1.1+0.25*math.sin(seconds*4) else 0
    local function move(name,x,y)
        local joint=actor.joints[name]
        joint[1].C0=joint[2]*rot(x,y or 0,0)
    end
    move("Left Hip",stride)
    move("Right Hip",-stride)
    move("Left Shoulder",-stride)
    move("Right Shoulder",stride+gesture)
    move("Neck",if acting and actor.role=="Mechanic" then -0.5 else 0,0.24*math.sin(seconds*1.1))
end

-- Путь туда и обратно по одной стороне рельсов. Поворот при блокировке сохраняет текущую точку.
local function plan(a,index,route,layout,graph)
    a.speed=2.65+0.2*(index%4)
    a.shift=index*3
    a.wait=4*a.speed
    a.length=0
    a.segments={}
    if a.role=="Vendor" then
        local point=layout.shops[stores[index]].cashier
        a.idle=v(point.x+(if index%2==0 then -3.72 else 3.72),0.27,point.z)
        a.facing=v(0,0,1)
    elseif a.role=="Passenger" then
        local x,z,side=route.landing(if index==5 then 1 else 4)
        a.idle=v(x+side*1.35,route.stop.level+0.03,z+6.6)
        a.facing=v(-side,0,0)
    else
        local ids=if index==7 then {"moor","pier"} elseif index==8 then {"quay","pier2"} else walks[index-8]
        local prev
        for _,id in ids do
            local node=graph.nodes[id]
            local h=if node.kind=="pier" then 0.09 elseif node.kind=="shop" or node.kind=="entrance" then 0.27 else 0.073
            local p=v(node.x,h,node.z)
            if prev then
                local delta=p-prev
                local d=delta.Magnitude
                table.insert(a.segments,{base=prev,dir=delta*(1/d),length=d,start=a.length})
                a.length+=d
            end
            prev=p
        end
    end
end
local function sample(a,seconds,origin,player,check)
    if a.idle then return a.idle,a.facing,false,(seconds+a.shift)%6>4 end
    local half=a.length+a.wait
    local phase=(seconds*a.speed+a.shift)%(half*2)
    local back=phase>=half
    local dist=phase%half
    local walking=dist<a.length
    local t=if back then math.max(0,a.length-dist) else math.min(a.length,dist)
    for _,s in a.segments do
        if t>s.start+s.length+0.001 then continue end
        local pos=s.base+s.dir*(t-s.start)
        local dir=if back then s.dir*(-1) else s.dir
        if check and walking and seconds>=(a.nextTurn or 0) then
            local eye=origin+pos+v(0,a.height,0)
            local distance=player-eye
            local blocked=distance.Magnitude<3.6 and distance.X*dir.X+distance.Z*dir.Z>0
            -- Не считаем прилавок за конечной точкой препятствием перед покупателем.
            local ahead=math.min(2.7,a.length-dist)
            if blocked or (workspace.Raycast and workspace:Raycast(eye,dir*ahead)) then
                a.shift+=(a.length-dist*2)+(if back then -half else half)
                a.nextTurn=seconds+1.5
                dir=dir*(-1)
            end
        end
        return pos,dir,walking,dist>a.length+a.speed
    end
end

local active
function Residents.new(origin,route,layout,graph,shopsEnabled)
    if active then active:Destroy() end
    local group=Instance.new("Folder")
    group.Name="TsyurizResidents"
    group.Parent=workspace
    active=group
    local actors={}
    for i,style in cast do
        if shopsEnabled==false and (style[1]=="Vendor" or style[1]=="Shopper") then continue end
        local a=rig(i)
        plan(a,i,route,layout,graph)
        table.insert(actors,a)
    end
    local frame,last,quality=0,nil,nil
    -- Смена видимости порциями. Вдали прячем аксессуары и не двигаем суставы.
    return function(seconds,player,low)
        if active~=group or (last==seconds and quality==low) then return end
        local jump=not last or seconds<last or seconds-last>1.5 or quality~=low
        frame=(frame+1)%4
        for i,a in actors do
            if not jump and not a.near and i%4~=frame then continue end
            if jump then a.nextTurn=nil end
            local pos,dir,walking,acting=sample(a,seconds,origin,player,a.near and not jump)
            local feet=origin+pos
            local d=(player-feet).Magnitude
            local near=d<(if low then 38 else 70)
            local visible=d<(if low then 88 else 165)
            if a.near~=near then
                for _,p in a.trim do p.LocalTransparencyModifier=if near then 0 else 1 end
                if not near then animate(a,0,false,false) end
                a.near=near
            end
            if visible then
                local center=feet+v(0,a.height,0)
                a.model.PrimaryPart.CFrame=CFrame.lookAt(center,center+v(dir.X,0,dir.Z))
                if near then animate(a,seconds+i,walking,acting) end
            end
            if a.visible~=visible then
                a.model.Parent=if visible then group else nil
                a.visible=visible
            end
        end
        last,quality=seconds,low
    end
end
return Residents
