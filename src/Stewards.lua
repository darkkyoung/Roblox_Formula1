-- Pure server geometry, in metres. Same strip end planes as Scenery.
local S={}
function S.build(c,Surface,d)
    local pts=c.points
    local n=#pts-1
    local edges,road,wheels={},{},{}
    for i=1,n do
        local a,b=pts[i],pts[i+1]
        local len=b.s-a.s
        edges[i]={x=(b.x-a.x)/len,z=(b.z-a.z)/len,len=len}
    end
    local function cut(a,b) return (a.x*b.z-a.z*b.x)/(1+a.x*b.x+a.z*b.z) end
    for i,e in ipairs(edges) do
        road[i]={x=pts[i].x,z=pts[i].z,fx=e.x,fz=e.z,lo=-8,hi=8,len=e.len,
            start=cut(edges[(i-2)%n+1],e),finish=-cut(e,edges[i%n+1]),top=0,name="Asphalt"}
    end
    for i=1,4 do wheels[i]={x=(i%2==0 and 1 or -1)*d.track/2,z=i<=2 and -d.front or d.rear} end
    local field=Surface.new(road)
    return function(r,x,z,h,steer)
        local lap=math.floor(r.steps/#c.gates)+1
        local pit=lap<r.laps and r.index>=#c.gates-4 and x>=-136 and x<=0
            or lap>1 and r.index==1 and x>=-1 and x<=23
        if pit and z>=7 and z<=13.85 and math.cos(h)>.6 then return true end
        return field:withinLimits(x,z,h,wheels,steer)
    end
end
function S.distance(r)
    local span=r.track.length/#r.track.gates
    local g=r.track.gates[r.index]
    local to=(g.x-r.lastX)*g.dx+(g.z-r.lastZ)*g.dz
    return r.steps*span+math.clamp(span-to,r.steps==0 and -25 or 0,span)
end
function S.grid(i)
    return -math.floor((i-1)/2)*8,(i%2==1 and -2.9 or 2.9)
end
return S
