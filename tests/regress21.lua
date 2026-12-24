local D=dofile("src/Dynamics.lua")
local C=dofile("src/Circuit.lua")
local W=dofile("src/Weekend.lua")
local R=dofile("src/Race.lua")
local Career=dofile("src/Career.lua")
local Traffic=dofile("src/Traffic.lua")
local Splits=dofile("src/Splits.lua")
local Line=dofile("src/RacingLine.lua").new(C,dofile("src/LinePoints.lua"),D)
local function event(pro)
    local a=R.new(C,false,true,pro,Line)
    W.setup(a,C,{mode=3,weather=1,tyre=1,load=1},Career.fresh())
    return a
end
for _,hz in ipairs({30,60,120,144}) do
    local s=D.new(); s.speed=100/3.6
    local x,z=0,0
    for i=1,5*hz do
        local dx,dz=D.step(s,1/hz,0,1,0,true,"Asphalt")
        x=x+dx z=z+dz
    end
    assert(s.reversing and s.speed==10 and x<0 and math.abs(z)<1e-9 and s.boost==D.boostSeconds)
    local old=s.heading
    D.step(s,1/hz,0,1,1,false,"Asphalt")
    assert(s.heading<old)
    for i=1,3*hz do D.step(s,1/hz,1,0,0,false,"Asphalt") end
    assert(not s.reversing and s.speed>10)
    s=D.new() s.speed=200/3.6
    for i=1,hz do D.step(s,1/hz,1,0,0,true,"Grass",1) end
    assert(s.speed*3.6<48 and s.boost==D.boostSeconds)
    s=D.new()
    for i=1,hz*8 do D.step(s,1/hz,1,0,0,true,"Grass",1) end
    assert(s.speed>1 and s.speed*3.6<=45.001,"stuck on grass")
end
print("PASS | reverse at 30/60/120/144 Hz, reverse yaw and gear transition, no boost on grass, grass launch")
local a=event(false)
local last=1e4
for _,wear in ipairs({0,.5,.8,1}) do
    local s=D.new(); s.speed=300/3.6 a.wear=wear
    W.tune(a,s)
    for i=1,120*3 do D.step(s,1/120,1,0,0,false,"Asphalt") end
    local speed=s.speed*3.6
    print(string.format("wear %d%% -> %.1f km/h, grip %.2f",wear*100,speed,s.handling))
    assert(speed<last)
    if wear==1 then assert(speed<100) end
    last=speed
end
for _,pro in ipairs({false,true}) do
    local a=event(pro)
    local b=a.bots[1]
    b.progress,b.lane,b.speed=100,0,44
    b.p=R.offset(C,b.progress,b.lane)
    local s=D.new()
    local progress=117
    s.speed=32
    local passed=false
    for i=1,120*12 do
        local dt=1/120
        progress=progress+s.speed*dt
        a.progress=progress a.elapsed=(i-1)*dt
        local p=C.sample(progress)
        s.heading=math.atan2(p.dz,p.dx)
        R.move(a,C,s,p.x,p.z,dt,dt,false)
        Traffic.resolve(a,C,D,s,p.x,p.z)
        s.speed=32
        if b.progress>progress+8 then passed=true print(string.format("PASS | %s duel regained lead in %.2fs, contacts %d",pro and "Pro" or "Club",i*dt,a.contacts));break end
    end
    assert(passed and a.contacts==0)
end
local t=Splits.new(C.new())
local best={15,20,25}
Splits.advance(t,t.cuts[1],14,true,best)
assert(t.completed[1].tint=="D079FF")
Splits.advance(t,t.cuts[2],34,true,best)
assert(t.completed[2].tint=="49DF79")
Splits.advance(t,t.cuts[3],60,false,best)
assert(t.completed[3].tint=="FF5353")
print("PASS | purple session fastest, green personal, red invalid")
assert(W.nextMode(1)==3 and W.nextMode(3)==7 and W.nextMode(7)==1)
for _,i in ipairs({2,4,5,6}) do assert(not W.available(i)) end
-- Divider uses both side normals and finite ends; no crossing through concrete.
local wall=dofile("src/WallField.lua").new(C)
for _,x in ipairs({-80,-52,-24}) do
    for _,z in ipairs({8.8,9.3}) do
        local xx,zz,hit=wall:resolve(x,z,0)
        assert(hit and wall:penetration(xx,zz,0)<.001)
        assert((z-9.05)*(zz-9.05)>0)
    end
end
assert(wall:penetration(-108,11.55,0)==0 and wall:penetration(18,6,0)==0)
print("PASS | pit divider, finite ends, both normals and open entry/exit")
