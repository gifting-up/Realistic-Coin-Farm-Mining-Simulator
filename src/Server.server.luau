local Players=game:GetService("Players")
local Storage=game:GetService("DataStoreService")
local Shared=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Farm=require(Shared.Farm)
local Room=require(script.Parent.Room)
local event=Shared.FarmEvent
local profiles,slots={},{false,false,false,false}
local session=game:GetService("HttpService"):GenerateGUID(false)
local store
if game.GameId~=0 then store=Storage:GetDataStore("CoinFarmAlpha1") end
Players.CharacterAutoLoads=false

-- Блокировка предотвращает перезапись нового сеанса старым сервером.
local function sync(p,profile,closing)
    if not profile.persistent then return end
    while profile.busy do task.wait() end
    profile.busy=true
    local snapshot=game:GetService("HttpService"):JSONEncode(profile.data)
    local ok,result
    for attempt=1,(if closing then 3 else 1) do
        ok,result=pcall(function()
            return store:UpdateAsync(tostring(p.UserId),function(old)
                if not old or old.owner~=profile.owner then return nil end
                return {owner=if closing then "" else profile.owner,expires=os.time()+150,data=snapshot}
            end)
        end)
        if ok then break end
        if closing then task.wait(attempt) end
    end
    if not ok then warn("Save failed",p.UserId) end
    profile.busy=false
    profile.warning=not ok
    if ok and not result and not closing then
        profile.active=false
        p:Kick("Session expired / Сеанс истёк")
    end
end

-- screen: menu, walk, pause либо номер активного компьютера.
local function send(p,a)
    local status=if a.warning then "warning" elseif a.persistent then "saved" else "demo"
    event:FireClient(p,a.data,status,a.screen,if a.screen=="menu" then a.room.spawn.Position else nil,
        if a.screen=="pause" then a.room.model else nil)
end

local function freeze(p,a)
    local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    if root then root.Anchored=a.screen~="walk" end
end

local function join(p)
    local slot=table.find(slots,false)
    if not slot then p:Kick("4 workshops / Все мастерские заняты"); return end
    slots[slot]=true
    local a={slot=slot,data=Farm.new(),active=false,screen="menu",elapsed=0,owner=session..":"..tostring(os.clock()),savedAt=os.clock()}
    profiles[p]=a
    if store then
        local ok,record=pcall(function()
            return store:UpdateAsync(tostring(p.UserId),function(old)
                if old and old.owner~="" and old.expires>os.time() then return nil end
                return {owner=a.owner,expires=os.time()+150,data=if old then old.data else game:GetService("HttpService"):JSONEncode(a.data)}
            end)
        end)
        if ok and record then
            a.persistent=true
            local decoded,data=pcall(function() return game:GetService("HttpService"):JSONDecode(record.data) end)
            local loaded=if decoded then Farm.load(data) else nil
            if not loaded then
                a.persistent=false
                p:Kick("Profile error / Ошибка профиля")
                return
            end
            a.data=loaded
        elseif ok or not Run:IsStudio() then
            p:Kick("Save unavailable. Retry in 3 min / Повторите вход через 3 мин")
            return
        end
    end
    if profiles[p]~=a then sync(p,a,true); return end
    a.room=Room.new(slot,function(visitor,station)
        if visitor~=p or profiles[p]~=a or not a.active or a.screen~="walk" then return end
        if not a.data.pcs[station] or not a.room.near(p,station) then return end
        a.screen=station
        freeze(p,a)
        send(p,a)
    end)
    a.room.update(a.data)
    p.RespawnLocation=a.room.spawn
    p.CharacterAdded:Connect(function(char)
        char:WaitForChild("HumanoidRootPart")
        freeze(p,a)
        local humanoid=char:WaitForChild("Humanoid")
        humanoid.Died:Once(function()
            if a.active then a.screen="walk" end
            task.wait(3)
            if profiles[p]==a then p:LoadCharacterAsync() end
        end)
    end)
    p:LoadCharacterAsync()
end

local pending=0
local function leave(p)
    local a=profiles[p]
    if not a then return end
    profiles[p]=nil
    slots[a.slot]=false
    if a.room then a.room.model:Destroy() end
    pending+=1
    sync(p,a,true)
    pending-=1
end

local commands={power=true,mode=true,clean=true,sell=true}
event.OnServerEvent:Connect(function(p,action,index)
    local a=profiles[p]
    if not a or not a.room or type(action)~="string" or #action>10 then return end
    -- Не теряем нажатие паузы сразу после другой команды.
    local now=os.clock()
    if now-(a.window or -1)>=1 then a.window=now; a.requests=0 end
    if a.requests>=20 then return end
    a.requests+=1
    if action=="ready" then send(p,a); return end
    if action=="pause" and a.active then
        a.pausedFrom=a.screen
        a.active=false
        a.screen="pause"
        freeze(p,a)
    elseif (action=="begin" and a.screen=="menu") or (action=="resume" and a.screen=="pause") then
        a.active=true
        local last=a.pausedFrom
        a.screen=if type(last)=="number" and a.room.near(p,last) then last else "walk"
        a.pausedFrom=nil
        freeze(p,a)
    elseif action=="ru" or action=="en" then
        Farm.command(a.data,action,1)
    elseif not a.active then
        return
    elseif action=="close" then
        a.screen="walk"
    elseif a.screen=="walk" or not a.room.near(p,a.screen) then
        a.screen="walk"
    elseif action=="buy" and a.screen==1 then
        Farm.purchase(a.data)
    elseif action=="install" and a.screen==1 then
        Farm.install(a.data)
    elseif commands[action] and (index==1 or index==2) and a.data.pcs[index] then
        -- ПК 01 управляет всей фермой. ПК 02 только локальными режимами.
        if a.screen~=1 and (index~=a.screen or action=="sell") then return end
        Farm.command(a.data,action,index)
    else
        return
    end
    if a.screen=="walk" then freeze(p,a) end
    a.room.update(a.data)
    send(p,a)
end)

Players.PlayerRemoving:Connect(leave)
Players.PlayerAdded:Connect(join)
for _,p in Players:GetPlayers() do task.spawn(join,p) end
game:BindToClose(function()
    for p in profiles do task.spawn(leave,p) end
    while pending>0 do task.wait() end
end)
Run.Heartbeat:Connect(function(dt)
    for p,a in profiles do
        if a.active then
            -- Доли секунды принадлежат игроку и сохраняются на паузе.
            a.elapsed+=dt
            local count=math.floor(a.elapsed)
            if count>0 then
                a.elapsed-=count
                for _=1,count do Farm.tick(a.data) end
                if a.screen~="walk" and not a.room.near(p,a.screen) then
                    a.screen="walk"
                    freeze(p,a)
                end
                a.room.update(a.data)
                send(p,a)
            end
        end
        if a.room and a.persistent and not a.busy and os.clock()-(a.savedAt or 0)>45 then
            a.savedAt=os.clock()
            task.spawn(sync,p,a,false)
        end
    end
end)
