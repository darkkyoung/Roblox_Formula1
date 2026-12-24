local c=dofile("src/Circuit.lua")
local splits=dofile("src/Splits.lua")
local d=dofile("src/Dynamics.lua")
local fx=dofile("src/ImpactFX.lua")
local lap=c.new()
lap.running=true
local sector=splits.new(lap)
assert(sector.cuts[1]==22 and sector.cuts[2]==43 and sector.cuts[3]==65)
local function lapAt(speed,invalid)
    local span=c.length/lap.gateCount
    for i,gate in ipairs(c.gates) do
        local segment=span/speed
        local px,pz=gate.x-gate.dx*1.5,gate.z-gate.dz*1.5
        local qx,qz=gate.x+gate.dx*.5,gate.z+gate.dz*.5
        local duration=2/speed
        lap.time=(i*span-1.5)/speed
        local ok,at=c.advance(lap,duration,px,pz,qx,qz,not(invalid and i==60))
        assert(at and math.abs(at-i*segment)<1e-6,"sector timestamp not interpolated")
        splits.advance(sector,i,at,i==#c.gates and ok or i<#c.gates and lap.valid)
    end
    local sum=0
    for _,b in ipairs(sector.completed) do sum=sum+b.time end
    assert(#sector.completed==3 and math.abs(sum-c.length/speed)<1e-5)
end
lapAt(40,false)
local best=sector.best[1]
lapAt(55,true)
assert(sector.best[1]==best and not sector.completed[3].valid,"invalid split changed PB")
lapAt(45,false)
for i,s in ipairs(sector.completed) do
    assert(s.delta<0 and sector.best[i]==s.time)
end
print("PASS | 3 interpolated sectors, best only on valid laps, delta and boundary reset")

for _,side in ipairs({-1,1}) do
    local state=d.new()
    state.heading=side*math.pi/2
    state.speed=150/3.6
    d.hitWall(state,0,-side)
    local budget=state.boost
    local force=state.impact
    assert(force.angle>89.9 and state.rebound and force.entry==150/3.6)
    for j=1,120 do
        local dx,dz=d.step(state,1/120,1,0,0,true,"Asphalt")
        assert(state.boost==budget and not state.firing and state.speed<.01,"boost used on pinned nose")
        if state.rebound then
            local _,push=d.wallMotion(state,dx,dz,1/120)
            assert(push*side<0)
        end
        if j==11 then
            local chase,lat,lift=fx.offset(state,1)
            assert(chase>0 and chase<.34 and math.abs(lat)<.00001 and lift<.1)
            assert(fx.offset(state,3)<chase*.26 and fx.offset(state,4)<chase*.14)
        end
        if j>39 then assert(fx.offset(state,1)==0) end
    end
    d.hitWall(state,0,-side)
    assert(force==state.impact and not state.rebound,"double impulse")
    local m=d.new()
    m.speed=150/3.6 m.heading=side*math.pi/4
    d.hitWall(m,0,-side)
    local h=m.impact
    h.age=.07
    local _,lat=fx.offset(m,1)
    assert(lat*side>0 and math.abs(lat)<.22)
    assert(h.exit/h.entry>.50 and h.exit/h.entry<.55)
end
print("PASS | contact response in all views, lateral sign, settled camera, no boost loss with nose pinned")
