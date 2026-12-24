-- v0.3 deterministic arcade controller tests; no tyre simulation or Studio physics.
local D,C=dofile("src/Dynamics.lua"),dofile("src/Circuit.lua")
for _,file in ipairs({"Body","Circuit","Drive.client","Dynamics","Hud","Lab.server","Rig","Scenery","WallField","SurfaceField"}) do
    assert(loadfile("src/"..file..".lua"))
end
local abs,sqrt=math.abs,math.sqrt
local function step(s,dt,gas,brake,turn,boost,surface)
    local n=math.ceil(dt/D.maxStep)
    local h=dt/n
    local x,z=0,0
    for _=1,n do
        local dx,dz=D.step(s,h,gas,brake,turn,boost,surface)
        -- Every movement vector is parallel to the current heading, by construction.
        assert(abs(dx*math.sin(s.heading)-dz*math.cos(s.heading))<1e-9)
        assert(dx*math.cos(s.heading)+dz*math.sin(s.heading)>=-1e-9)
        assert(s.speed>=0 and s.gear>=1 and s.gear<=8 and s.boost>=0)
        x=x+dx z=z+dz
    end
    return x,z
end
local function accel(hz,boost)
    local s=D.new()
    local a,b
    for i=1,60*hz do
        step(s,1/hz,1,0,0,boost,"Asphalt")
        if not a and s.speed>=100/3.6 then a=i/hz end
        if not b and s.speed>=200/3.6 then b=i/hz end
    end
    assert(s.speed<=D.maxSpeed+.001)
    return a,b,s
end
local function braking(hz,speed)
    local s=D.new() s.speed=speed/3.6
    local distance,time=0,0
    while s.speed>0 do
        local x=step(s,1/hz,1,1,0,true,"Asphalt")
        distance=distance+x time=time+1/hz
        assert(s.gas==0 and not s.firing and s.boost==D.boostSeconds)
    end
    return distance,time
end
local previous
for _,hz in ipairs({30,60,120}) do
    local a,b,s=accel(hz,false)
    local ba,bb,boost=accel(hz,true)
    local d100=braking(hz,100)
    local d200=braking(hz,200)
    assert(ba<a and bb<b and boost.boost<.0001 and d200>d100)
    local p=D.new() p.speed=120/3.6
    step(p,1/hz,1,0,1,false,"Asphalt")
    assert(p.yaw>0 and p.heading>0)
    local start=p.heading
    step(p,1/hz,1,0,0,false,"Asphalt")
    assert(p.yaw==0 and abs(p.heading-start)<1e-10)
    step(p,1/hz,1,0,-1,false,"Asphalt")
    assert(p.yaw<0 and p.heading<start)
    local turn=D.new() turn.speed=120/3.6
    for i=1,hz do step(turn,1/hz,1,0,1,false,"Asphalt") end
    local after=turn.heading
    for i=1,hz do step(turn,1/hz,1,0,0,false,"Asphalt") end
    assert(abs(turn.heading-after)<1e-10)
    local coast=D.new() coast.speed=120/3.6
    step(coast,1/hz,0,0,0,false,"Asphalt")
    assert(coast.speed<120/3.6 and coast.brake==0)
    local grass=D.new() grass.speed=200/3.6
    for i=1,hz*6 do step(grass,1/hz,1,0,0,false,"Grass") end
    assert(grass.speed<=80/3.6+.001)
    for _,kph in ipairs({100,150,200,300}) do
        local s=D.new() s.speed=kph/3.6
        for i=1,hz do step(s,1/hz,1,0,0,true,"Grass") end
        assert(s.speed<kph/3.6 and s.cap<=80/3.6+.001,"grass boost cancels drag")
        if kph<=150 then assert(s.speed*3.6<=81) end
        print(string.format("%d Hz grass + boost %.0f -> %.1f km/h in 1 s",hz,kph,s.speed*3.6))
    end
    local hit=D.new() hit.speed=70
    D.hitWall(hit)
    assert(hit.speed<15 and hit.wall>0)
    local yaw=math.deg(after)
    if previous then assert(abs(previous.a-a)<.04 and abs(previous.b-b)<.04 and abs(previous.yaw-yaw)<.1) end
    previous={a=a,b=b,yaw=yaw}
    print(string.format("%3d Hz | 0-100 %.2fs  0-200 %.2fs  vmax %.0fkm/h | boost 0-200 %.2fs | brake %.1f/%.1fm | 120km/h 1s turn %.1fdeg, release 0deg/s",
        hz,a,b,s.speed*3.6,bb,d100,d200,yaw))
end
local boost=D.new() boost.speed=D.maxSpeed
for i=1,600 do step(boost,1/120,1,0,0,true,"Asphalt") end
assert(boost.boost<.0001 and boost.speed>D.maxSpeed and boost.speed<=D.boostMaxSpeed)
local function complete(hz,invalid)
    local lap=C.new() lap.running=true
    local pos=C.sample(0)
    local validLaps=0
    local speed=86
    for i=1,math.ceil(C.length*3*hz/speed)+2 do
        local p=C.sample(speed*i/hz)
        if C.advance(lap,1/hz,pos.x,pos.z,p.x,p.z,not invalid) then validLaps=validLaps+1 end
        pos=p
    end
    assert(lap.lap==4 and validLaps==(invalid and 0 or 3))
    if not invalid then assert(abs(lap.best-C.length/speed)<.003) end
end
for _,hz in ipairs({30,60,120}) do complete(hz,false) complete(hz,true) end
local lap=C.new() lap.running=true
local gate=C.gates[1]
C.advance(lap,.1,gate.x+5,0,gate.x-5,0,true)
C.advance(lap,.1,gate.x-1,20,gate.x+1,20,true)
C.advance(lap,.1,-1,0,1,0,true)
assert(lap.index==1 and lap.lap==1)
print("PASS | direct heading (zero side drift), key release and reversal, speed/boost/brake, surface penalty, wall penalty, ordered laps")
