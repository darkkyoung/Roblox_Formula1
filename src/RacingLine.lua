-- Advice only. Positions use centreline stations for compatibility with gate progress.
local Line={}
local function distance(a,b)
    return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)
end
-- The race director estimates progress on the next gate's tangent. Refine
-- locally so the guide doesn't jump ahead at the 35 m radius hairpin.
function Line.station(course,progress,x,z)
    local s=progress
    for _=1,4 do
        local a=course.sample(s)
        local advance=(x-a.x)*a.dx+(z-a.z)*a.dz
        s=math.max(progress-15,math.min(progress+15,s+advance))
        if math.abs(advance)<.01 then break end
    end
    return s
end
function Line.new(course,data,d)
    assert(math.abs(course.length-data.length)<.001,"Regenerate Breakwater line")
    local points=data.points
    local n=#points
    local stride=course.length/n
    local edges,limits={},{}
    for i,p in ipairs(points) do edges[i]=distance(p,points[i%n+1]) end
    for i,p in ipairs(points) do
        local prev=(i-2)%n+1
        local a,b=points[prev],points[i%n+1]
        local cross=(p[1]-a[1])*(b[2]-p[2])-(p[2]-a[2])*(b[1]-p[1])
        local curvature=2*math.abs(cross)/(edges[prev]*edges[i]*distance(a,b))
        -- Leave some steering travel for corrections and anticipate braking.
        local lo,hi=0,d.boostMaxSpeed
        for _=1,14 do
            local v=(lo+hi)*.5
            if v*curvature <= .86*d.turnRate(v*3.6) and v*v*curvature<=22 then
                lo=v
            else
                hi=v
            end
        end
        limits[i]=lo
    end
    for j=2*n,1,-1 do
        local i=(j-1)%n+1
        limits[i]=math.min(limits[i],math.sqrt(limits[i%n+1]^2+2*16*edges[i]))
    end
    local function sample(s)
        local u=(s%course.length)/stride
        local i=math.floor(u)%n+1
        local blend=u-math.floor(u)
        local a,b=points[i],points[i%n+1]
        local x,z=b[1]-a[1],b[2]-a[2]
        local speed=limits[i]+blend*(limits[i%n+1]-limits[i])
        return {x=a[1]+x*blend,z=a[2]+z*blend,dx=x/edges[i],dz=z/edges[i],limit=speed}
    end
    return sample
end
return Line
