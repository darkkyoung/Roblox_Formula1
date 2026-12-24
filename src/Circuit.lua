-- Breakwater. Coordinates in metres, +X opens the lap, +Z turns right.
local function make(id)
local C={id=id,width=16,points={},gates={},signs={},length=0}
local x,z,h=0,0,0
local function append()
    local t=C.points
    if #t>0 then
        local p=t[#t]
        C.length=C.length+math.sqrt((x-p.x)^2+(z-p.z)^2)
    end
    t[#t+1]={x=x,z=z,dx=math.cos(h),dz=math.sin(h),s=C.length}
end
local function straight(n)
    assert(n>0)
    local count=math.ceil(n/36)
    for i=1,count do
        x=x+n*math.cos(h)/count
        z=z+n*math.sin(h)/count
        append()
    end
end
local function bend(r,a,advice)
    if advice then C.signs[#C.signs+1]={s=C.length,side=a>0 and -1 or 1,kmh=advice} end
    local n=math.ceil(math.abs(a)/5)
    local rad=a>0 and r or -r
    for i=1,n do
        local nextH=h+math.rad(a/n)
        x=x+rad*(math.sin(nextH)-math.sin(h))
        z=z+rad*(math.cos(h)-math.cos(nextH))
        h=nextH
        append()
    end
end
append()
if id==2 then
    C.title,C.kerb,C.apron,C.asphalt="TIDEWAY","FFAB24","246681","434955"
    straight(600)
    bend(90,90,128)
    straight(70)
    bend(100,90,136)
    straight(220)
    bend(69,50,110)
    bend(69,-50)
    straight(x+156)
    bend(84,90,120)
    straight(z-84)
    bend(84,90)
    straight(-x)
elseif id==3 then
    C.title,C.kerb,C.apron,C.asphalt="IRON HEIGHTS","02B8B6","624170","393F4C"
    straight(630)
    bend(70,90,110)
    straight(150)
    bend(70,90,110)
    straight(145)
    bend(62,75,98)
    bend(62,-75)
    straight(65)
    bend(58,-70,96)
    bend(58,70)
    straight(x+132)
    bend(81,90,116)
    straight(z-81)
    bend(81,90)
    straight(-x)
else
C.title="BREAKWATER"
straight(670)
bend(80,90,112)
straight(85)
bend(55,90,92)
straight(95)
bend(60,-60,92)
bend(60,60)
straight(x-460)
bend(95,55)
bend(95,-55)
straight(x-215)
bend(50,-90,80)
bend(35,180)
bend(50,-90)
straight(x+130)
bend(90,90,118)
straight(z-90)
bend(90,90)
straight(-x)
end
assert(math.abs(z)<.001 and math.abs(x)<.001)
function C.sample(s)
    s=s%C.length
    local lo,hi=1,#C.points
    while hi>lo+1 do
        local m=math.floor((lo+hi)/2)
        if C.points[m].s<=s then lo=m else hi=m end
    end
    local a,b=C.points[lo],C.points[hi]
    local t=(s-a.s)/(b.s-a.s)
    local dx,dz=a.dx+(b.dx-a.dx)*t,a.dz+(b.dz-a.dz)*t
    local l=math.sqrt(dx*dx+dz*dz)
    return {x=a.x+(b.x-a.x)*t,z=a.z+(b.z-a.z)*t,dx=dx/l,dz=dz/l,s=s}
end
-- Ordered gates approximately 37 m apart, including finish. Check side at interpolated crossing.
local count=math.ceil(C.length/37)
for i=1,count do C.gates[i]=C.sample(C.length*i/count) end
function C.new()
    return {gateCount=#C.gates,index=1,lap=1,time=0,running=false,best=nil,last=nil,valid=true,split=0}
end
function C.advance(state,dt,x0,z0,x1,z1,onRoad)
    if not state.running then return false end
    state.time=state.time+dt
    local p=C.gates[state.index]
    local before=(x0-p.x)*p.dx+(z0-p.z)*p.dz
    local after=(x1-p.x)*p.dx+(z1-p.z)*p.dz
    if not onRoad then state.valid=false end
    if before>=0 or after<0 then return false end
    local t=-before/(after-before)
    local across=(z0+(z1-z0)*t-p.z)*p.dx-(x0+(x1-x0)*t-p.x)*p.dz
    if math.abs(across)>14 then return false end
    local pit=p.x>=-128 and p.x<=70 and math.abs(p.z)<.01 and across>=8 and across<=13.6
    if (math.abs(across)>C.width/2+1.35 and not pit) or not onRoad then state.valid=false end
    local remaining=dt*(1-t)
    local crossedAt=state.time-remaining
    if state.index<#C.gates then
        state.index=state.index+1
        return false,crossedAt
    end
    local valid=state.valid
    if valid then
        state.last=state.time-remaining
        state.best=math.min(state.best or math.huge,state.last)
    end
    state.lap=state.lap+1
    state.index=1
    state.valid=true
    state.time=remaining
    return valid,crossedAt
end
C.route=make
return C
end
return make(1)
