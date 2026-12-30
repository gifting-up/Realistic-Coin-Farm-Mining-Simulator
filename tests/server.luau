-- Подмена границ Roblox. Серверный код вызывается без изменений.
local function signal()
    return {Connect=function(self,callback) self.fire=callback end}
end
local Players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {} end}
local heartbeat=signal()
local event={OnServerEvent=signal(),FireClient=function(_,p,data,status,screen,spawn,preview)
    p.preview=preview
    p.data=data
    p.status=status
    p.screen=screen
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
local stations={}
local room={new=function(slot,interact)
    stations[slot]=interact
    return {spawn={Position=slot},model={Destroy=function() end},update=function() end,
        near=function(p,id) return not p.far and p.data.pcs[id]~=nil end}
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
    p.root={Anchored=false}
    p.Character={FindFirstChild=function() return p.root end}
    Players.PlayerAdded.fire(p)
    return p
end
local function cmd(p,action,i)
    clock+=0.1
    event.OnServerEvent.fire(p,action,i or 1)
end
local a,b,c,d=joinTest(1),joinTest(2),joinTest(3),joinTest(4)
assert(a.RespawnLocation.Position==1 and d.RespawnLocation.Position==4)
assert(joinTest(5).kicked)
cmd(a,"ready")
cmd(a,"power")
assert(not a.data.pcs[1].on and a.status=="saved")
cmd(a,"begin")
cmd(b,"begin")
cmd(a,"power")
assert(a.screen=="walk" and not a.data.pcs[1].on)
stations[1](b,1)
assert(b.screen=="walk")
stations[1](a,2)
assert(a.screen=="walk")
stations[1](a,1)
assert(a.screen==1)
cmd(a,"power")
assert(a.data.pcs[1].on)
cmd(a,"pause")
assert(a.screen=="pause" and a.root.Anchored and a.preview)
cmd(a,"mode")
cmd(a,"begin")
stations[1](a,1)
heartbeat.fire(301)
assert(a.data.seconds==0 and a.data.cash==24000 and a.data.stock==0 and a.data.pcs[1].heat==25)
assert(a.data.pcs[1].age==0 and not a.data.pcs[1].turbo and b.data.seconds==301)
cmd(a,"resume")
assert(a.root.Anchored and a.screen==1 and not a.preview)
heartbeat.fire(0.7)
assert(a.data.seconds==0)
heartbeat.fire(0.4)
assert(a.data.seconds==1 and a.data.stock==2 and b.data.stock==0)
cmd(a,"power",99)
cmd(a,{},1)
heartbeat.fire(59)
assert(a.data.stock==120 and a.data.cash==38*600)
a.far=true
cmd(a,"sell")
assert(a.screen=="walk" and a.data.stock==120)
a.far=false
stations[1](a,1)
cmd(a,"pause")
a.far=true
cmd(a,"resume")
assert(a.screen=="walk" and not a.root.Anchored)
a.far=false
stations[1](a,1)
cmd(a,"sell")
cmd(a,"pause")
heartbeat.fire(600)
assert(a.data.seconds==60 and a.data.cash==48*600)
Players.PlayerRemoving.fire(a)
assert(db["1"].owner=="")
clock+=86400
local again=joinTest(1)
cmd(again,"ready")
assert(again.RespawnLocation.Position==1 and again.data.cash==48*600 and again.data.seconds==60)
cmd(again,"begin")
cmd(again,"buy")
assert(#again.data.pcs==1)
stations[1](again,1)
assert(again.root.Anchored)
cmd(again,"buy")
assert(#again.data.pcs==1 and again.data.cash==48*600)
again.data.cash=220*600
cmd(again,"buy")
cmd(again,"buy")
assert(#again.data.pcs==2 and again.data.cash==0)
cmd(again,"mode",2)
assert(again.data.pcs[2].turbo)
cmd(again,"close")
assert(not again.root.Anchored)
stations[1](again,2)
again.data.stock=42
cmd(again,"sell",2)
assert(again.data.stock==42)
cmd(again,"buy")
assert(again.data.cash==0)
cmd(again,"power",1)
assert(again.data.pcs[1].on)
cmd(again,"power",2)
assert(again.data.pcs[2].on)
cmd(again,"pause")
heartbeat.fire(120)
assert(again.data.seconds==60 and again.data.pcs[2].age==0)
cmd(again,"resume")
heartbeat.fire(1)
assert(again.data.pcs[2].age==1)
Players.PlayerRemoving.fire(c)
local second=joinTest(1)
assert(second.kicked)
Players.PlayerRemoving.fire(second)
fail=true
local bad=joinTest(7)
assert(bad.kicked and db["7"]==nil)
Players.PlayerRemoving.fire(bad)
fail=false
local previous=Farm.new()
previous.layout=nil
previous.pcs[2]=table.clone(previous.pcs[1])
db["8"]={owner="",expires=0,data=previous}
local owner=joinTest(8)
cmd(owner,"begin")
assert(#owner.data.pcs==1 and owner.data.reserve)
stations[3](owner,1)
cmd(owner,"install")
assert(#owner.data.pcs==2 and owner.data.cash==24000)
Players.PlayerRemoving.fire(owner)
owner=joinTest(8)
cmd(owner,"begin")
assert(#owner.data.pcs==2 and owner.data.reserve==nil)
game.close()
assert(db["1"].owner=="" and db["2"].owner=="" and db["4"].owner=="")
