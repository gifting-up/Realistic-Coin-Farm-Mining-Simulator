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

local function join(p)
    local slot=table.find(slots,false)
    if not slot then p:Kick("4 workshops / Все мастерские заняты"); return end
    slots[slot]=true
    local a={slot=slot,data=Farm.new(),active=false,owner=session..":"..tostring(os.clock()),last=0}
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
            if not decoded or not Farm.valid(data) then
                a.persistent=false
                p:Kick("Profile error / Ошибка профиля")
                return
            end
            a.data=data
        elseif ok or not Run:IsStudio() then
            p:Kick("Save unavailable. Retry in 3 min / Повторите вход через 3 мин")
            return
        end
    end
    if profiles[p]~=a then sync(p,a,true); return end
    a.room=Room.new(slot)
    a.room.update(a.data)
    p.RespawnLocation=a.room.spawn
    p.CharacterAdded:Connect(function(char)
        local humanoid=char:WaitForChild("Humanoid")
        humanoid.Died:Once(function()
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

local function send(p,a)
    event:FireClient(p,a.data,if a.warning then "warning" elseif a.persistent then "saved" else "demo")
end

event.OnServerEvent:Connect(function(p,action,index)
    local a=profiles[p]
    if not a or not a.room or type(action)~="string" or #action>10 then return end
    if action~="begin" and os.clock()-a.last<0.08 then return end
    a.last=os.clock()
    if action=="ready" then send(p,a); return end
    if action=="begin" then
        if a.active then return end
        a.active=true
    end
    if not a.active or (index~=1 and index~=2) then return end
    Farm.command(a.data,action,index)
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
local elapsed=0
Run.Heartbeat:Connect(function(dt)
    elapsed+=dt
    if elapsed<1 then return end
    local count=math.floor(elapsed)
    elapsed-=count
    for p,a in profiles do
        if a.active then
            for _=1,count do Farm.tick(a.data) end
            a.room.update(a.data)
            send(p,a)
        end
        if a.room and a.persistent and not a.busy and os.clock()-(a.savedAt or 0)>45 then
            a.savedAt=os.clock()
            task.spawn(sync,p,a,false)
        end
    end
end)
