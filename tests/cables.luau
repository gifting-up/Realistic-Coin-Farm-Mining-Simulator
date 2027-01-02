-- Настоящие разъёмы генератора, события репликации заменены локальными.
local rig=Cables.new()
local function event()
    return {Connect=function(self,f) self.send=f; return {Disconnect=function() self.send=nil end} end}
end
local function tally(flex,static)
    local f,s,parts=0,0,0
    for _,l in rig.lines do
        if l.q then f+=1 else s+=1 end
        for _,p in l.parts do
            assert(not p.CanTouch and not p.CastShadow and not p.CanQuery and not p.CanCollide and not p.destroyed)
            parts+=1
        end
    end
    print("Harness",f,s,parts)
    assert(f==flex and s==static)
end
local function audit(t)
    for id,l in rig.lines do
        local q=l.q
        if not q then continue end
        local a,b=l.a.Position-t,l.b.Position-t
        for _=1,240 do Cables.advance(q,1/60,a,b) end
        local length=0
        for i=1,q.n do
            length+=(q.x[i]-q.x[i-1]).Magnitude
        end
        assert(q.sleep and math.abs(length/q.length-1)<0.04,id)
        assert((q.x[0]-a).Magnitude<1e-5 and (q.x[q.n]-b).Magnitude<1e-5)
        for i=1,q.n do
            for sample=0,10 do
                local p=q.x[i-1]+(q.x[i]-q.x[i-1])*(sample/10)
                for _,box in q.boxes do
                    if box.clearance then continue end
                    local lo,hi,r=box[1],box[2],q.r-1e-5
                    assert(p.X<=lo.X-r or p.X>=hi.X+r or p.Y<=lo.Y-r or p.Y>=hi.Y+r
                        or p.Z<=lo.Z-r or p.Z>=hi.Z+r,id.." segment "..i)
                end
            end
        end
    end
end
local function impulse(line)
    local q=line.q
    local mid=math.floor(q.n/2)
    local a,b,start=q.x[0],q.x[q.n],q.x[mid]
    assert(q.sleep and not Cables.advance(q,1,a,b))
    local touch={{center=start+v(-0.2,0,0),radius=0.46}}
    local peak=0
    for t=0,240 do
        if t>0 then Cables.advance(q,1/60,a,b,if t<=8 then touch else nil) end
        if t==0 or t==8 or t==20 or t==60 or t==240 then
            local points={}
            for i=0,q.n do
                local p=q.x[i]
                table.insert(points,string.format("%.5f,%.5f,%.5f",p.X,p.Y,p.Z))
            end
            print("WIRE",t,table.concat(points," "))
        end
        peak=math.max(peak,(q.x[mid]-start).Magnitude)
    end
    print("Deflection",peak,(q.x[mid]-start).Magnitude,q.sleep)
    assert(peak>0.06 and q.sleep and (q.x[mid]-q.old[mid]).Magnitude<0.0005)
    local n=q.steps
    local changed=b+v(0.13,0,0)
    assert(Cables.advance(q,2,a,changed) and q.steps-n<=4 and q.x[q.n]==changed)
end
for _,slot in {1,4} do
    local base=v((slot-1)*Route.spacing,0,0)
    local room=Room.new(slot,function() end,function() end,Farm,"ru",Home,Route,District)
    local data=Farm.new()
    room.update(data)
    local model=room.model
    model.DescendantAdded,model.DescendantRemoving=event(),event()
    local known={}
    local function scan()
        local result={}
        for _,p in items do
            if not p.WirePort or known[p] then continue end
            local root=p
            while root and root~=model do root=root.Parent end
            if not root then continue end
            p.IsA=function(_,kind) return kind=="BasePart" end
            p.GetAttribute=function(self,k) return self[k] end
            table.insert(result,p)
            known[p]=true
        end
        return result
    end
    model.GetDescendants=scan
    rig.bind(model,base)
    rig.step(1/60,base,nil,false,false)
    tally(10,2)
    local power=rig.lines.power
    local n=power.q.steps
    rig.step(1,base,nil,false,true)
    rig.step(1,base+v(0,0,120),nil,true,false)
    assert(power.q.steps==n and not power.parts[1].Parent.Parent)
    data.cash=10000*600
    for _,sku in {"desk","pc","monitor","keyboard","mouse","chair","speaker"} do
        assert(Farm.purchase(data,sku) and Farm.unpack(data,sku))
        room.update(data)
        for _,p in scan() do model.DescendantAdded.send(p) end
        rig.step(1/30,base,nil,true,false)
    end
    tally(20,4)
    if slot==1 then
        audit(base)
        impulse(power)
        -- Контакт через сам цикл клиента и макет руки. Стол остаётся опорой.
        local line=rig.lines.mouse1
        local q=line.q
        local index=math.floor(q.n/2)
        local at=q.x[index]
        local hand={Position=at+v(0,0.19,0),Size=v(0.54,0.58,0.54)}
        local avatar={FindFirstChild=function(_,name)
            if name=="RightHand" or name=="HumanoidRootPart" then return hand end
        end}
        for tick=1,7 do
            rig.step(1/30,at,avatar,true,false)
            for i=1,q.n-1 do assert(q.x[i].Y>=3.175+q.r-0.0001) end
        end
        assert((q.x[index]-at).Magnitude>0.001)
        audit(base)
    end
    local original=rig.lines.mouse1
    local removed=rig.lines.mouse2
    for p in known do if p.WirePort:sub(-1)=="2" then model.DescendantRemoving.send(p) end end
    rig.step(1/30,base,nil,true,false)
    tally(11,2)
    assert(removed.parts[1].destroyed and rig.lines.mouse1==original)
    for p in known do if p.WirePort:sub(-1)=="2" then model.DescendantAdded.send(p) end end
    rig.step(1/30,base,nil,true,false)
    tally(20,4)
    assert(rig.lines.mouse2~=removed and rig.lines.mouse1==original)
    rig.bind(nil,Vector3.zero)
    assert(not next(rig.lines) and not model.DescendantAdded.send and power.parts[1].Parent.destroyed)
end
