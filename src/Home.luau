-- Пристройка открывается прямо из гаража. Не используем телепорты между комнатами.
local Home={}
local v=Vector3.new
local rgb=Color3.fromRGB
local slate,oak,ivory,teal=rgb(54,73,93),rgb(171,116,76),rgb(238,231,211),rgb(50,121,122)
local metal,wood,tile=Enum.Material.Metal,Enum.Material.WoodPlanks,Enum.Material.Marble
local function model(name,parent)
    local m=Instance.new("Model")
    m.Name=name
    m.Parent=parent
    return m
end
function Home.new(parent,origin,action,locale)
    local home=model("Apartment",parent)
    local room=home
    local function part(name,x,y,z,w,h,d,color,mat)
        local b=Instance.new("Part")
        b.Name=name
        b.Anchored=true
        b.Position=origin+v(x,y,z)
        b.Size=v(w,h,d)
        b.Material=mat or Enum.Material.SmoothPlastic
        b.Color=color
        b.Parent=room
        return b
    end
    local function light(x,z)
        local ceiling=part("Pendant",x,11.3,z,2.4,0.28,1.3,rgb(255,230,187),Enum.Material.Neon)
        part("Cord",x,12.15,z,0.08,1.6,0.08,slate)
        local lamp=Instance.new("PointLight")
        lamp.Brightness=1.6
        lamp.Range=18
        lamp.Color=rgb(255,222,178)
        lamp.Parent=ceiling
    end
    local targets,prompts={},{}
    local function trigger(b,id,range)
        local p=Instance.new("ProximityPrompt")
        p.Name=id.."Prompt"
        p.ObjectText=""
        p.RequiresLineOfSight=false
        p.MaxActivationDistance=range
        p.ClickablePrompt=true
        p.Triggered:Connect(function(visitor) action(visitor,id) end)
        p.Parent=b
        targets[id]=b
        prompts[id]=p
    end
    for _,side in {-1,1} do
        part("GarageWall",side*9.5,7,13,13,14,1,slate,Enum.Material.Brick)
        part("Frame",side*2.9,4.6,12.5,0.23,9.2,0.5,oak,wood)
        part("HallWall",side*15.75,6.6,25,0.5,13.2,24,ivory)
    end
    part("Lintel",0,11.5,13,6,5,1,slate)
    part("Floor",0,-0.27,25.15,32,0.6,24,oak,wood)
    part("BackWall",0,6.5,37,32,13,0.6,ivory)
    part("Roof",0,13.12,25,32,0.65,24,ivory)
    part("Runner",0,0.065,16.9,27,0.05,3.8,teal,Enum.Material.Fabric)
    local door=part("SlidingDoor",0,4.45,12.28,5.7,8.9,0.32,oak,wood)
    local pull=part("Grip",2.18,4,12.28,0.2,1.5,0.7,slate,metal)
    part("Track",0,9.15,12.24,12,0.19,0.35,slate,metal)
    trigger(part("DoorControl",-2.99,4,12.83,0.34,0.7,1.5,teal),"door",6)
    local kiosk=part("TramPass",10,4.3,11.82,2.6,3,0.56,rgb(34,99,170),metal)
    local board=Instance.new("SurfaceGui")
    board.Face=Enum.NormalId.Front
    board.Parent=kiosk
    local title=Instance.new("TextLabel")
    title.BackgroundTransparency=1
    title.Size=UDim2.fromScale(1,1)
    title.Font=Enum.Font.GothamBold
    title.TextScaled=true
    title.TextColor3=ivory
    title.Text="T1"
    title.Parent=board
    trigger(kiosk,"ride",6)
    light(-9,17); light(8,17)
    for _,x in {-4,6.5} do part("Partition",x,6.5,28.5,0.4,13,17,ivory) end
    for _,p in {{-13.9,3.2},{-5.45,2.9},{-2.55,3.1},{5.26,2.68},{7.55,2.15},{14.55,2.1}} do
        part("HallPartition",p[1],4.6,20,p[2],9.2,0.45,ivory)
    end
    part("Header",0,10.96,20,31,3.75,0.46,ivory)
    room=model("Bedroom",home)
    light(-10,26)
    part("Bed",-10.7,0.79,32,6.3,1.5,8,oak,wood)
    part("Headboard",-10.7,2.28,36,6.4,4.5,0.36,teal,Enum.Material.Fabric)
    part("Mattress",-10.7,1.94,31.9,6.18,0.8,7.8,ivory,Enum.Material.Fabric)
    local blanket=part("Quilt",-10.7,2.48,30.85,6.3,0.34,5.65,rgb(83,152,156),Enum.Material.Fabric)
    for _,x in {-12.15,-9.25} do part("Pillow",x,2.59,34.8,2.72,0.55,1.56,ivory,Enum.Material.Fabric) end
    part("Bedside",-6,1.42,34.95,2.4,2.8,2.3,oak,wood)
    part("LampBase",-6,3.44,35,0.3,1.24,0.3,slate)
    part("ReadingLamp",-6,4.21,35,1.47,1.12,1.47,rgb(250,203,137),Enum.Material.Neon)
    trigger(blanket,"sleep",6.6)
    room=model("Kitchen",home)
    light(1,27)
    for i=0,2 do
        local x=-2+2.35*i
        part("Cupboard",x,1.55,35,2.29,3.05,3.1,teal)
        part("Pull",x,2.5,33.38,1.2,0.1,0.16,slate,metal)
        part("Cabinet",x,7.3,35.6,2.3,3,1.95,oak,wood)
    end
    part("Counter",0.35,3.28,35,7.18,0.42,3.2,ivory,tile)
    part("Fridge",4.92,4.23,34.68,2.46,8.4,3.83,rgb(167,189,193),metal)
    part("Handle",4.15,4.5,32.63,0.14,3.4,0.24,slate,metal)
    part("Basin",-1.56,3.51,34.82,2.75,0.09,1.94,slate,metal)
    part("Tap",-1.55,4.18,36,0.16,1.45,0.16,teal,metal)
    part("Spout",-1.55,4.86,35.56,0.16,0.16,1,teal,metal)
    for _,x in {1.33,2.87} do
        for _,z in {34.25,35.7} do
            local ring=part("Hob",x,3.56,z,0.12,1.04,1.04,slate,metal)
            ring.Shape=Enum.PartType.Cylinder
            ring.Orientation=v(0,0,90)
        end
    end
    part("BreakfastTable",1.3,3.1,26,4.8,0.26,2.9,oak,wood)
    part("Plinth",1.3,1.54,26,1,2.92,1,slate,metal)
    room=model("Toilet",home)
    light(11,26)
    part("Tiles",11,0.055,28.5,8.57,0.045,16.5,rgb(173,197,196),tile)
    part("Tank",10.9,2.93,35.64,2.6,3.55,1.52,ivory)
    part("Base",10.9,1,33.98,1.7,1.94,2.1,ivory)
    part("Bowl",10.9,2.03,33.6,2.9,1.6,3.46,ivory).Shape=Enum.PartType.Ball
    part("Lid",10.9,2.79,33.6,2.9,0.19,3.43,teal)
    part("Washbasin",14.37,3.14,26,2.2,0.91,3.42,ivory)
    part("Mirror",15.37,6.22,26,0.13,4.1,3.34,rgb(165,211,228),metal)
    part("Faucet",15,3.99,26,0.58,0.9,0.25,teal,metal)
    local open=false
    local russian=(locale or ""):sub(1,2)=="ru"
    local function update(lang)
        if lang~="" then russian=lang=="ru" end
        prompts.door.ActionText=if open then (if russian then "Закрыть дверь" else "Close door") else (if russian then "Открыть дверь" else "Open door")
        prompts.sleep.ActionText=if russian then "Спать до 07:00" else "Sleep until 07:00"
        prompts.ride.ActionText=if russian then "Поездка на T1" else "Ride T1"
    end
    update("")
    local function near(player,id)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root or not targets[id] then return false end
        local p=root.Position-origin
        return (root.Position-targets[id].Position).Magnitude<=prompts[id].MaxActivationDistance+0.5
            and (id~="sleep" or (p.X< -4.25 and p.Z>20.3)) and (id~="ride" or p.Z<12.5)
    end
    local function toggle(player)
        local p=player.Character.HumanoidRootPart.Position-origin
        if open and math.abs(p.X)<3.8 and math.abs(p.Z-12.28)<1.9 then return end
        open=not open
        local dx=if open then -6.1 else 0
        door.Position=origin+v(dx,4.45,12.28)
        pull.Position=origin+v(2.18+dx,4,12.28)
        update("")
    end
    local function rest(player,sleep)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        root.Anchored=true
        root.AssemblyLinearVelocity=v(0,0,0)
        root.AssemblyAngularVelocity=v(0,0,0)
        root.CFrame=if sleep then CFrame.new(origin+v(-10.7,3.91,32))*CFrame.Angles(math.pi/2,0,0)
            else CFrame.new(origin+v(-9.8,3.65,25.5))
    end
    return {near=near,update=update,toggle=toggle,rest=rest}
end
return Home
