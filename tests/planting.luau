local L=CityLayout
local grass={l=-8,r=8,b=-8,f=8,soil=true,top=0.055,kind="grass"}
local brick={l=1,r=3,b=-2,f=2,soil=false,top=0.09,kind="brick"}
assert(L.soilConflict({grass,brick},1.5,0,0.2,0.055)=="brick")
assert(L.soilConflict({brick,grass},0,0,1,0.055)=="brick")
assert(not L.soilConflict({grass,brick},0,0,0.99,0.055))
local rack={center={x=0,z=0},yaw=math.pi/4,size={x=7,z=0.2}}
assert(L.touches(rack,2,-2,0.5) and not L.touches(rack,2,2,0.5))
local function check(ok,kind,x,z,conflict)
    if not ok then error(string.format("%s (%.3f, %.3f) / %s",kind,x,z,tostring(conflict))) end
end
local seams=0
for i,a in L.tiles do
    check(a.r-a.l>=0.001 and a.f-a.b>=0.001,a.kind,a.l,a.b,"size")
    for j=1,i-1 do
        local b=L.tiles[j]
        local w=math.min(a.r,b.r)-math.max(a.l,b.l)
        local d=math.min(a.f,b.f)-math.max(a.b,b.b)
        check(w<0.00001 or d<0.00001,a.kind,a.l,a.b,b.kind)
        if w>0.001 and math.abs(d)<0.001 or d>0.001 and math.abs(w)<0.001 then
            seams+=1
            if a.kind~="CrossingRoad" and b.kind~="CrossingRoad" and a.kind~="Kerb" and b.kind~="Kerb" then
                check(a.top==b.top,a.kind,a.l,a.b,b.kind)
            end
        end
    end
end
assert(seams>#L.tiles and #L.bins>0)
for _,slot in {1,4} do
    local offset=(slot-1)*Route.spacing
    local start=#items
    Room.new(slot,function() end,function() end,Farm,"ru",Home,Route,District)
    local trunk,tiles={},{}
    local function key(x,z) return string.format("%.4f/%.4f",x,z) end
    for i=start+1,#items do
        local p=items[i]
        if not p.Parent or p.Parent.Name~="District" or not p.Position then continue end
        local x,z=p.Position.X-offset,p.Position.Z
        if p.Name=="Trunk" then table.insert(trunk,p)
        elseif p.Name=="CycleStand" or p.Name=="Stool" or p.Name=="LookoutPost" then
            local base=L.surface(x,z)
            check(math.abs(p.Position.Y-p.Size.Y/2-base.top)<0.0001,p.Name,x+offset,z,base.kind)
        elseif p.Size and p.Size.Y<=0.36 and math.abs(p.Position.Y-p.Size.Y/2+0.02)<0.0001 then
            tiles[key(x,z)]=p
        end
    end
    for _,a in L.tiles do
        if a.kind=="reserved" then continue end
        local x,z=(a.l+a.r)/2,(a.b+a.f)/2
        local p=tiles[key(x,z)]
        check(p and math.abs(p.Size.X-a.r+a.l)<0.0001 and math.abs(p.Size.Z-a.f+a.b)<0.0001
            and math.abs(p.Position.Y+p.Size.Y/2-a.top)<0.0001,a.kind,x+offset,z,"District")
        check((p.Material=="Grass")==a.soil,a.kind,x+offset,z,p.Material)
    end
    assert(#trunk==#L.trees and #trunk>10)
    for i,t in L.trees do
        local x,y,z=L.trunk(t)
        check((trunk[i].Position-v(offset+(t.x+x)/2,(t.base+y)/2,(t.z+z)/2)).Magnitude<0.001,t.kind,t.x+offset,t.z,"Trunk")
        local reason=L.conflict(t,t.x,t.z)
        check(not reason,t.kind,t.x+offset,t.z,reason)
        for k=0,48 do
            local a,r=k*math.pi/24,if k==0 then 0 else t.rootRadius
            local u,w=t.x+r*math.cos(a),t.z+r*math.sin(a)
            local p=L.surface(u,w)
            check(p.l and p.soil and p.top==t.base,t.kind,u+offset,w,p.kind)
        end
        for j=1,i-1 do
            local other=L.trees[j]
            check((t.x-other.x)^2+(t.z-other.z)^2>=(t.crown+other.crown)^2,t.kind,t.x+offset,t.z,other.kind)
        end
    end
    print("Plot",slot,#trunk,"trees",#L.tiles,"contours",seams,"joins")
end
