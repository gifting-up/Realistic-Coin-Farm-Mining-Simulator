-- Клиентские эффекты мастерской. Зеркало находится на левой грани детали у стены +X.
local Effects={}
local v,cf=Vector3.new,CFrame.new

-- Камера за плоскостью и копия сцены с обращённой осью Z.
-- Меняем знак локальной оси X, сохраняя направление лица и вертикаль аватара.
local function reflect(p)
    return v(p.X,p.Y,-p.Z)
end
function Effects.image(p,z)
    return CFrame.fromMatrix(v(p.X,p.Y,2*z-p.Z),reflect(p.RightVector)*-1,reflect(p.UpVector))
end
function Effects.window(eye,center,w,h)
    local dx=math.max(center.X-eye.X,0.12)
    local right,up=eye.Z-center.Z,eye.Y-center.Y
    local half=math.max(w/2+math.abs(right),h/2+math.abs(up))
    local camera=v(center.X+dx,eye.Y,center.Z-right)
    return camera,math.min(119,math.deg(2*math.atan(half/dx))),half*2,0.5+right/w,0.5-up/h
end

local function mirror(b,player)
    local width,height=b.Size.Z,b.Size.Y
    local center=b.Position-v(b.Size.X/2,0,0)
    local surface=Instance.new("SurfaceGui")
    surface.Name="WashroomReflection"
    surface.Face=Enum.NormalId.Left
    surface.CanvasSize=Vector2.new(width*115,height*115)
    surface.LightInfluence=0
    surface.MaxDistance=24
    surface.Active=false
    surface.Enabled=false
    local clip=Instance.new("Frame")
    clip.Size=UDim2.fromScale(1,1)
    clip.ClipsDescendants=true
    clip.BackgroundTransparency=1
    clip.Parent=surface
    local view=Instance.new("ViewportFrame")
    view.AnchorPoint=Vector2.new(0.5,0.5)
    view.BackgroundColor3=Color3.fromRGB(143,160,169)
    view.Ambient=Color3.fromRGB(172,182,193)
    view.LightColor=Color3.fromRGB(237,229,206)
    view.LightDirection=v(-0.65,-0.75,0.25)
    view.Parent=clip
    local world=Instance.new("WorldModel")
    world.Parent=view
    local camera=Instance.new("Camera")
    camera.Parent=view
    view.CurrentCamera=camera
    surface.Adornee=b
    surface.ResetOnSpawn=false
    surface.Parent=player:FindFirstChildOfClass("PlayerGui") or b
    local home=b:FindFirstAncestor("Apartment")
    local function prepare(clone,real)
        clone.Anchored=true
        clone.CanCollide=false
        clone.CanTouch=false
        clone.CanQuery=false
        clone.LocalTransparencyModifier=0
        clone.CFrame=Effects.image(real.CFrame,center.Z)
    end
    -- Не копируем комнату за плоскостью стекла и не запускаем вложенные скрипты.
    if home then
        for _,real in home:GetDescendants() do
            if real:IsA("BasePart") and real~=b and real.Position.X<center.X and real.Position.Z>=19
                and real.Position.X+real.Size.X/2>=center.X-11.8 and real.Transparency<1 then
                local clone=real:Clone()
                if clone then
                    clone:ClearAllChildren()
                    prepare(clone,real)
                    clone.Parent=world
                end
            end
        end
    end
    local avatar,dummy,parts,lastCount=nil,nil,{},0
    local function copyAvatar(char)
        if dummy then dummy:Destroy() end
        table.clear(parts)
        local old=char.Archivable
        char.Archivable=true
        dummy=char:Clone()
        char.Archivable=old
        if not dummy then return end
        -- Сопоставление по имени и порядку сохраняет разные аксессуары с именем Handle.
        local function pair(source,copy)
            local bins={}
            for _,obj in source:GetChildren() do
                if obj.Archivable then
                    local key=obj.Name..obj.ClassName
                    bins[key]=bins[key] or {}
                    table.insert(bins[key],obj)
                end
            end
            for _,obj in copy:GetChildren() do
                local bin=bins[obj.Name..obj.ClassName]
                local real=bin and table.remove(bin,1)
                if not real or obj:IsA("LuaSourceContainer") or obj:IsA("JointInstance") or obj:IsA("Constraint")
                    or obj:IsA("WeldConstraint") or obj:IsA("Sound") or obj:IsA("Tool") or obj:IsA("Animator") then
                    obj:Destroy()
                    continue
                end
                if obj:IsA("BasePart") then
                    prepare(obj,real)
                    parts[obj]=real
                elseif obj:IsA("Humanoid") then
                    obj.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
                    obj.EvaluateStateMachine=false
                    obj.BreakJointsOnDeath=false
                    obj.RequiresNeck=false
                end
                pair(real,obj)
            end
        end
        pair(char,dummy)
        dummy.Parent=world
        avatar=char
        lastCount=#char:GetChildren()
    end
    return function(active)
        local main=workspace.CurrentCamera
        local char=player.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local eye=main and main.CFrame.Position
        local visible=active and root and eye and eye.X<center.X and (root.Position-center).Magnitude<10
            and main.CFrame.LookVector:Dot(center-eye)>0
        surface.Enabled=not not visible
        if not visible then return end
        if char~=avatar or #char:GetChildren()~=lastCount then copyAvatar(char) end
        local pos,fov,size,u,w=Effects.window(eye,center,width,height)
        camera.FieldOfView=fov
        camera.CFrame=CFrame.lookAt(pos,pos-v(1,0,0))
        view.Size=UDim2.fromScale(size/width,size/height)
        view.Position=UDim2.fromScale(u,w)
        for obj,real in parts do
            if real.Parent then obj.CFrame=Effects.image(real.CFrame,center.Z) else obj.Transparency=1 end
        end
    end
end

function Effects.rotate(blades,pcs,dt)
    for _,fan in blades do
        local pc=pcs[fan.index]
        if pc and fan.blade.Parent then
            local front=fan.blade.Name=="FanBlade"
            local broken=pc.fault=="fan" and fan.blade.Name=="CoolerBlade"
            local speed=if broken then 0 elseif not pc.on then 1.65 elseif pc.turbo then 9 else 5
            fan.angle=(fan.angle+dt*speed)%(math.pi*2)
            local spin=if front then CFrame.Angles(0,0,fan.angle) else CFrame.Angles(fan.angle,0,0)
            fan.blade.CFrame=fan.pivot*spin*fan.relative
        end
    end
end

function Effects.new(player)
    local scanIn,blades,reflection=0,{},nil
    return function(dt,spawn,spacing,screen,data)
        if screen=="pause" or screen=="menu" then return end
        scanIn-=dt
        if scanIn<=0 then
            scanIn=1.5
            local model=workspace:FindFirstChild("Workshop_"..(math.floor(spawn.X/spacing+0.5)+1))
            table.clear(blades)
            if not model then return end
            if not reflection then
                local b=model:FindFirstChild("Mirror",true)
                if b then reflection=mirror(b,player) end
            end
            for i in data.pcs do
                local pc=model:FindFirstChild("PC0"..i)
                if pc then
                    for _,b in pc:GetDescendants() do
                        local axis=b:GetAttribute("Axis")
                        if typeof(axis)=="Vector3" then
                            local pivot=cf(axis)
                            table.insert(blades,{blade=b,index=i,pivot=pivot,angle=0,relative=pivot:ToObjectSpace(b.CFrame)})
                        end
                    end
                end
            end
        end
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if root and (root.Position-spawn).Magnitude<42 then Effects.rotate(blades,data.pcs,dt) end
        if reflection then reflection(screen=="walk") end
    end
end
return Effects
