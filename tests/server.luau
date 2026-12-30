-- Подмена границ Roblox. Серверный код вызывается без изменений.
local function signal()
    return {Connect=function(self,callback) self.fire=callback end}
end
local Players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {} end}
local heartbeat=signal()
local event={OnServerEvent=signal(),FireClient=function(_,p,data,status)
    p.data=data
    p.status=status
end}
local function copy(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in t do out[k]=copy(v) end
    return out
end
local db={}
local fail=false
local store={UpdateAsync=function(_,key,fn)
    if fail then error("offline") end
    local v=fn(db[key])
    if v then db[key]=v end
    return v
end}
local function identity(_,x) return copy(x) end
local services={
    Players=Players,
    HttpService={GenerateGUID=function() return "alpha-test" end,JSONEncode=identity,JSONDecode=identity},
    DataStoreService={GetDataStore=function() return store end},
    ReplicatedStorage={Farm=Farm,FarmEvent=event},
    RunService={Heartbeat=heartbeat,IsStudio=function() return false end}
}
local game={GameId=1,GetService=function(_,key) return services[key] end,BindToClose=function(self,fn) self.close=fn end}
local room={new=function(slot)
    return {spawn=slot,model={Destroy=function() end},update=function() end}
end}
local script={Parent={Room=room}}
local require=function(x) return x end
local task={spawn=function(fn,...) fn(...) end,wait=function() error("unexpected wait") end}
local clock=100
local os={clock=function() return clock end,time=function() return clock end}
-- SERVER_SOURCE

local function joinTest(id)
    local p={UserId=id,CharacterAdded=signal(),LoadCharacterAsync=function() end,
        Kick=function(self) self.kicked=true end}
    Players.PlayerAdded.fire(p)
    return p
end
local function cmd(p,action,i)
    clock+=0.1
    event.OnServerEvent.fire(p,action,i or 1)
end
local a,b,c,d=joinTest(1),joinTest(2),joinTest(3),joinTest(4)
assert(a.RespawnLocation==1 and d.RespawnLocation==4)
assert(joinTest(5).kicked)
cmd(a,"ready")
cmd(a,"power")
assert(not a.data.pcs[1].on and a.status=="saved")
cmd(a,"begin")
cmd(a,"power")
cmd(b,"begin")
heartbeat.fire(0.7)
assert(a.data.seconds==0)
heartbeat.fire(0.4)
assert(a.data.seconds==1 and a.data.stock==4 and b.data.stock==0)
cmd(a,"power",99)
cmd(a,{},1)
heartbeat.fire(59)
assert(a.data.stock==240 and a.data.cash==36*600)
cmd(a,"sell")
Players.PlayerRemoving.fire(a)
assert(db["1"].owner=="")
clock+=86400
local again=joinTest(1)
cmd(again,"ready")
assert(again.RespawnLocation==1 and again.data.cash==56*600 and again.data.seconds==60)
Players.PlayerRemoving.fire(c)
local second=joinTest(1)
assert(second.kicked)
Players.PlayerRemoving.fire(second)
fail=true
local bad=joinTest(7)
assert(bad.kicked and db["7"]==nil)
Players.PlayerRemoving.fire(bad)
fail=false
game.close()
assert(db["1"].owner=="" and db["2"].owner=="" and db["4"].owner=="")
