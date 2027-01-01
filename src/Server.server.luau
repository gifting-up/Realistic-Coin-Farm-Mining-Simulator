local Players=game:GetService("Players")
local Storage=game:GetService("DataStoreService")
local Shared=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Farm=require(Shared.Farm)
local StoreCatalog=require(Shared.StoreCatalog)
local StoreService=require(script.Parent.StoreService)
local Room=require(script.Parent.Room)
local District=require(script.Parent.District)
local event=Shared.FarmEvent
local Route=require(Shared.Route)
local Home=require(script.Parent.Home)
type Session = {
    slot:number, owner:string, data:Farm.State, savedAt:number, elapsed:number,
    screen:string|number, active:boolean, room:any?, pausedFrom:(number|string)?,
    sleepLeft:number?, skip:number?, sleepSpan:number?, visit:number?, resetToken:string?, resetUntil:number?, window:number?, requests:number?,
    busy:boolean?, persistent:boolean?, warning:boolean?,
}
local profiles:{[Player]:Session}={}
local slots={false,false,false,false}
local session=game:GetService("HttpService"):GenerateGUID(false)
local store
if game.GameId~=0 then store=Storage:GetDataStore("CoinFarmAlpha1") end
Players.CharacterAutoLoads=false

-- Блокировка предотвращает перезапись нового сеанса старым сервером.
local function sync(p,profile,closing)
    if not profile.persistent then return end
    while profile.busy do task.wait() end
    profile.busy=true
    local encoded,snapshot=pcall(function()
        return game:GetService("HttpService"):JSONEncode(profile.data)
    end)
    if not encoded then
        profile.busy=false
        profile.warning=true
        warn("Cannot encode save",p.UserId)
        return
    end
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

-- screen: menu, walk, ride, sleep, market, civic, pause либо номер активного компьютера.
local function atZone(p,a,id)
    if not StoreCatalog.zone(id) then return false end
    if StoreCatalog.stores[id] then return a.room.atTerminal(p,id) end
    return a.room.apartment.near(p,id)
end

local function send(p,a,receipt)
    local status=if a.warning then "warning" elseif a.persistent then "saved" else "demo"
    event:FireClient(p,a.data,status,a.screen,a.room.spawn.Position,a.resetToken,a.room.speaker(),a.sleepLeft,a.visit,receipt,a.room.swimming(p),
        a.data.seconds+a.elapsed,workspace:GetServerTimeNow())
end

local function freeze(p,a)
    a.room.apartment.audible(a.active)
    local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    if root then root.Anchored=a.screen~="walk" end
    if a.screen=="ride" then a.room.ride(p,a.data.seconds+a.elapsed) end
end

local function join(p)
    local slot=table.find(slots,false)
    if not slot then p:Kick("4 workshops / Все мастерские заняты"); return end
    slots[slot]=true
    local a:Session={slot=slot,data=Farm.new(),active=false,screen="menu",elapsed=0,owner=session..":"..tostring(os.clock()),savedAt=os.clock()}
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
        if type(station)=="string" then
            local apartment=a.room.apartment
            if atZone(p,a,station) or ((station=="market" or station=="civic") and a.room.atTerminal(p,station)) then
                a.screen=station
                freeze(p,a)
                send(p,a)
                return
            end
            if station=="board" then
                local t=a.data.seconds+a.elapsed
                local _,stop=Route.tram(t)
                if not Route.open(t) or not a.room.within(p,stop,"board") then return end
                a.screen="ride"
                freeze(p,a)
                send(p,a)
                return
            elseif station=="return" and a.room.within(p,a.room.zone(p),"exit") then
                a.visit=nil
                a.room.home(p)
                send(p,a)
                return
            end
            if not apartment.near(p,station) then return end
            if station=="alarm" then
                local hours={7,10,14,19,23,3}
                a.data.alarm=hours[(table.find(hours,a.data.alarm) or 0)%#hours+1]
                a.room.update(a.data)
            elseif station=="quay" then
                -- Направляем на ближайшую по расписанию остановку.
                local _,stop,waitTime=Route.tram(a.data.seconds+a.elapsed)
                a.visit=if waitTime>=5 then stop else stop%#Route.stations+1
                a.room.arrive(p,a.visit)
            elseif station=="ride" then
                a.screen="ride"
                freeze(p,a)
            elseif station=="sleep" then
                a.skip=(a.data.alarm*60-Route.minutes(a.data.seconds,a.data.clockShift))%1440
                if a.skip==0 then a.skip=1440 end
                a.data.report={start=Route.minutes(a.data.seconds,a.data.clockShift),minutes=0,
                    stock=0,due=0,rent=0,trip1=-1,trip2=-1}
                a.sleepSpan=a.skip
                a.sleepLeft=Route.sleep
                apartment.rest(p,true)
                a.screen=station
                freeze(p,a)
            else
                if StoreCatalog.manual[station] then a.data.city.light="manual" end
                apartment.toggle(p,station)
                return
            end
            send(p,a)
            return
        end
        if not Farm.ready(a.data,station) or not a.room.near(p,station) then return end
        a.screen=station
        freeze(p,a)
        send(p,a)
    end,function(visitor,sku)
        if visitor~=p or profiles[p]~=a or not a.active or a.screen~="walk" then return end
        if not a.data.boxes[sku] or not a.room.nearBox(p,sku) then return end
        if Farm.unpack(a.data,sku) then
            a.room.update(a.data)
            send(p,a)
        end
    end,Farm,p.LocaleId,Home,Route,District)
    a.room.update(a.data)
    a.room.transportStep(p,a.data.seconds,a.screen,true)
    p.RespawnLocation=a.room.spawn
    p.CharacterAdded:Connect(function(char)
        local root=char:WaitForChild("HumanoidRootPart",15)
        local humanoid=char:WaitForChild("Humanoid",15)
        if profiles[p]~=a or not root or not humanoid then return end
        freeze(p,a)
        humanoid.Died:Once(function()
            a.sleepLeft,a.pausedFrom,a.visit,a.skip=nil,nil,nil,nil
            if profiles[p]~=a then return end
            a.room.unseat(p)
            if a.active then a.screen="walk" end
            send(p,a)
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
    if a.room then
        if a.screen=="ride" or a.pausedFrom=="ride" then a.room.unseat(p) end
        a.room.model:Destroy()
    end
    pending+=1
    sync(p,a,true)
    pending-=1
end

local commands={stop=true,power=true,mode=true,clean=true,repair=true,sell=true}
event.OnServerEvent:Connect(function(p,action,index,sku)
    local a=profiles[p]
    if not a or not a.room or type(action)~="string" or #action>10 then return end
    -- Не теряем нажатие паузы сразу после другой команды.
    local now=os.clock()
    if now-(a.window or -1)>=1 then a.window=now; a.requests=0 end
    if a.requests>=20 then return end
    a.requests+=1
    if action=="ready" then send(p,a); return end
    if action=="city" then
        if type(index)~="table" or not StoreCatalog.integer(index.requestId,2^52) then return end
        local code="distance"
        if not a.active then code="paused"
        elseif a.screen=="walk" and index.action=="quest" then
            code=StoreService.apply(a.data,"walk",index)
        elseif StoreCatalog.zone(a.screen) then
            if atZone(p,a,a.screen) then
                code=StoreService.apply(a.data,a.screen,index)
            else
                a.screen="walk"
                freeze(p,a)
            end
        end
        if code=="ok" then a.room.update(a.data) end
        send(p,a,{id=index.requestId,code=code})
        return
    end
    local atMenu=a.screen=="menu" or a.screen=="pause"
    if action=="askReset" and atMenu then
        a.resetToken=game:GetService("HttpService"):GenerateGUID(false)
        a.resetUntil=now+45
    elseif action=="cancel" and atMenu then
        a.resetToken=nil
    elseif action=="newGame" and atMenu then
        if not a.resetToken or index~=a.resetToken then return end
        a.resetToken=nil
        if now>a.resetUntil then send(p,a); return end
        local fresh=Farm.new()
        fresh.lang,fresh.light,fresh.hints=a.data.lang,a.data.light,a.data.hints
        fresh.paper=a.data.paper
        fresh.ecoView,fresh.alarm=a.data.ecoView,a.data.alarm
        a.visit,a.skip=nil,nil
        fresh.volume=a.data.volume
        -- Просроченный запрос не должен попасть в новую попытку.
        fresh.city.sequence=a.data.city.sequence
        fresh.city.trialUsed=a.data.city.trialUsed
        a.data=fresh
        a.room.transportStep(p,0,"walk",true)
        a.sleepLeft=nil
        a.pausedFrom=nil
        a.elapsed=0
        a.active=true
        a.screen="walk"
        a.room.unseat(p)
        a.room.home(p)
        if a.persistent then
            a.savedAt=now
            task.spawn(sync,p,a,false)
        end
    elseif action=="paper" then
        if type(index)~="number" or index%1~=0 or index<1 or index>4 then return end
        a.data.paper=index
    elseif action=="theme" then
        a.data.light=not a.data.light
    elseif action=="ecoView" then
        a.data.ecoView=not a.data.ecoView
    elseif action=="hints" then
        a.data.hints=not a.data.hints
    elseif action=="pause" and a.active then
        a.pausedFrom=a.screen
        a.active=false
        a.screen="pause"
        freeze(p,a)
    elseif (action=="begin" and a.screen=="menu") or (action=="resume" and a.screen=="pause") then
        a.active=true
        a.resetToken=nil
        local last=a.pausedFrom
        a.screen=if atZone(p,a,last) then last elseif (last=="market" or last=="civic") and a.room.atTerminal(p,last) then last
            elseif last=="ride" or (last=="sleep" and a.sleepLeft) then last elseif type(last)=="number" and Farm.ready(a.data,last) and a.room.near(p,last) then last else "walk"
        a.pausedFrom=nil
        freeze(p,a)
    elseif action=="ru" or action=="en" then
        Farm.command(a.data,action,1)
    elseif not a.active then
        return
    elseif action=="shore" and a.screen=="walk" then
        if not a.room.swimming(p) or not a.room.rescue(p) then return end
        a.visit=nil
    elseif action=="exit" and a.screen=="ride" then
        local t=a.data.seconds+a.elapsed
        if not Route.open(t) then return end
        local _,stop=Route.tram(t)
        a.visit=stop
        a.room.unseat(p)
        a.room.arrive(p,stop)
        a.screen="walk"
    elseif action=="close" then
        if a.screen=="sleep" then a.room.apartment.rest(p,false); a.sleepLeft,a.skip=nil,nil end
        if a.screen=="ride" then
            a.room.unseat(p)
            a.visit=nil
            a.room.home(p)
        end
        a.screen="walk"
    elseif StoreCatalog.zone(a.screen) then
        return
    elseif a.screen=="market" or a.screen=="civic" then
        if not a.room.atTerminal(p,a.screen) then
            a.screen="walk"
        elseif a.screen=="market" and action=="buy" and type(index)=="string" and #index<=16 then
            Farm.purchase(a.data,index)
        elseif a.screen=="market" and action=="order" then
            Farm.order(a.data,index)
        else return end
    elseif a.screen=="sleep" or a.screen=="ride" then
        return
    elseif a.screen=="walk" or not a.room.near(p,a.screen) then
        a.screen="walk"
    elseif action=="volume" and a.screen==1 and a.data.speaker then
        if index~=10 and index~=-10 then return end
        a.data.volume=math.clamp(a.data.volume+index,0,100)
    elseif action=="order" and a.screen==1 then
        Farm.order(a.data,index)
    elseif action=="buy" and a.screen==1 then
        if type(index)~="string" or #index>16 then return end
        Farm.purchase(a.data,index)
    elseif action=="fit" and a.screen==1 then
        if (index~=1 and index~=2) or type(sku)~="string" or #sku>16 then return end
        Farm.fit(a.data,index,sku)
    elseif action=="assemble" and a.screen==1 and (index==1 or index==2) then
        Farm.assemble(a.data,index)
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
            a.room.apartment.step(dt,p)
            if StoreCatalog.zone(a.screen) and not atZone(p,a,a.screen) then
                a.screen="walk"
                freeze(p,a)
                send(p,a)
            end
        end
        if a.room and a.screen~="ride" and a.pausedFrom~="ride" and a.room.outside(p,a.visit) then
            a.room.home(p)
            a.sleepLeft,a.pausedFrom,a.visit,a.skip=nil,nil,nil,nil
            if a.active then a.screen="walk" end
            freeze(p,a)
            send(p,a)
        end
        if a.active and a.screen=="sleep" then
            -- За каждую игровую минуту выполняется тот же расчёт, что и при бодрствовании.
            local left=a.sleepLeft or 0
            local skip=a.skip or 0
            local count=skip-math.ceil((a.sleepSpan or 0)*math.max(0,left-dt)/Route.sleep)
            Farm.sleepTick(a.data,count)
            a.skip=skip-count
            if count>0 then a.room.transportStep(p,a.data.seconds+a.elapsed,a.screen,true) end
            a.sleepLeft=math.max(0,left-dt)
            if a.sleepLeft<=0 then
                a.skip=nil
                a.room.update(a.data)
                a.sleepLeft=nil
                a.room.apartment.rest(p,false)
                a.screen="walk"
                freeze(p,a)
                send(p,a)
            elseif math.ceil(a.sleepLeft)~=math.ceil(left) then
                a.room.update(a.data)
                send(p,a)
            end
        elseif a.active then
            -- Доли секунды принадлежат игроку и сохраняются на паузе.
            a.elapsed+=dt
            a.room.transportStep(p,a.data.seconds+a.elapsed,a.screen,dt>0.3)
            if a.screen=="ride" then a.room.ride(p,a.data.seconds+a.elapsed) end
            local count=math.floor(a.elapsed)
            if count>0 then
                a.elapsed-=count
                for _=1,count do Farm.tick(a.data) end
                if a.screen=="walk" then a.visit=a.room.zone(p) end
                if type(a.screen)=="number" and not a.room.near(p,a.screen) then
                    a.screen="walk"
                    freeze(p,a)
                end
                a.room.update(a.data)
                send(p,a)
            end
        end
        if a.resetToken and os.clock()>a.resetUntil then
            a.resetToken=nil
            send(p,a)
        end
        if a.room and a.persistent and not a.busy and os.clock()-(a.savedAt or 0)>45 then
            a.savedAt=os.clock()
            task.spawn(function()
                local warned=a.warning
                sync(p,a,false)
                if warned~=a.warning and profiles[p]==a then send(p,a) end
            end)
        end
    end
end)
