local C=dofile("src/Circuit.lua")
local D=dofile("src/Dynamics.lua")
local R=dofile("src/Race.lua")
local data=dofile("src/LinePoints.lua")
local Line=dofile("src/RacingLine.lua")
local sample=Line.new(C,data,D)
local function offset(d)
    local a,b=C.sample(d),sample(d)
    return (b.z-a.z)*a.dx-(b.x-a.x)*a.dz
end
assert(offset(600)<-5 and offset(730)>5 and offset(840)<-5)
assert(offset(1090)<-5 and offset(1160)>5)
assert(offset(1540)<-5 and offset(1620)>5 and offset(1720)<-5)
local bound=0
for i=0,math.ceil(4*C.length) do
    local s=i*.25
    local a=sample(s)
    local l=offset(s)
    bound=math.max(bound,math.abs(l))
    assert(math.abs(l)<6.2 and a.limit>15 and a.limit<=D.boostMaxSpeed)
    assert(s<C.length-85 or s>C.length-22 or l<2.5)
    assert(math.abs(a.x-sample(s-C.length).x)<1e-6)
end
local function measure(fn)
    local n=#data.points
    local length,cost=0,0
    for i=1,n do
        local a,b,c=fn((i-1)*C.length/n),fn(i*C.length/n),fn((i+1)*C.length/n)
        local u,v=b.x-a.x,b.z-a.z
        local x,y=c.x-b.x,c.z-b.z
        local p,q=math.sqrt(u*u+v*v),math.sqrt(x*x+y*y)
        cost=cost+((x/q-u/p)^2+(y/q-v/p)^2)*2/(p+q)
        length=length+p
    end
    return length,cost
end
local old,base=measure(C.sample)
local distance,bend=measure(sample)
assert(bend<base*.7 and distance<old)
print(string.format("PASS | %.1f m vs %.1f m sampled centre, integrated curvature squared %.4f vs %.4f, max offset %.3f",distance,old,bend,base,bound))
-- No auto steering in the game. Here an external digital driver follows the guide.
local function lapTest(hz)
    local lap=C.new()
    lap.running=true
    local car=D.new()
    local x,z,worst=0,0,0
    for frame=1,120*hz do
        local s=R.project(C,lap,{X=x,Z=z})
        s=Line.station(C,s,x,z)
        local goal=sample(s+math.max(8,car.speed*.25))
        local angle=math.atan2(goal.z-z,goal.x-x)
        local delta=(angle-car.heading+math.pi)%(2*math.pi)-math.pi
        local input=delta>.009 and 1 or delta<-.009 and -1 or 0
        local brake=car.speed>sample(s+5).limit*.955 and 1 or 0
        local n=math.ceil(120/hz)
        for _=1,n do
            local h=1/(hz*n)
            local dx,dz=D.step(car,h,1,brake,input,false,"Asphalt")
            C.advance(lap,h,x,z,x+dx,z+dz,true)
            x,z=x+dx,z+dz
        end
        local p=C.sample(Line.station(C,s,x,z))
        local lateral=(z-p.z)*p.dx-(x-p.x)*p.dz
        worst=math.max(worst,math.abs(lateral))
        if lap.lap>1 then break end
    end
    print("digital lap",hz,lap.lap,lap.best,worst)
    assert(lap.best and worst<8)
end
for _,hz in ipairs({30,60,120}) do lapTest(hz) end
