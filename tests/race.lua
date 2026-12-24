local c=dofile("src/Circuit.lua")
local race=dofile("src/Race.lua")
local d=dofile("src/Dynamics.lua")
local line=dofile("src/RacingLine.lua").new(c,dofile("src/LinePoints.lua"),d)
local function finish(speed,pro)
    local a=race.new(c,false,true,pro,line)
    local lap=c.new()
    local s=d.new()
    s.speed=speed
    lap.running=true
    local p=c.sample(0)
    for i=1,6000 do
        local q=c.sample(i*.1*speed)
        s.heading=math.atan2(q.dz,q.dx)
        c.advance(lap,.1,p.x,p.z,q.x,q.z,true)
        race.tick(a,c,lap,{X=q.x,Z=q.z},s,.1,.1*speed)
        p=q
        if a.finished then break end
    end
    assert(math.abs(a.finished-3*c.length/speed)<.001)
    return a
end
assert(finish(80,true).rank==1)
local club,pro=finish(16,false),finish(16,true)
assert(club.rank==6 and pro.rank==6)
for i,b in ipairs(pro.bots) do
    assert(b.finish<club.bots[i].finish)
    if i>1 then assert(b.finish~=pro.bots[i-1].finish) end -- rivals may swap positions
end
print(string.format("PASS | fast/slow rank, Club leader %.2fs, Pro leader %.2fs",club.bots[1].finish,pro.bots[1].finish))
local a=race.new(c,false,false,false)
local lap,s=c.new(),d.new()
s.speed=26
local p={X=0,Z=2.8}
race.tick(a,c,lap,p,s,.01,0)
assert(a.draft)
race.tune(a,s)
assert(s.power>1.2)
p.Z=10
race.tick(a,c,lap,p,s,.01,0)
assert(not a.draft)
p.X=-55 p.Z=6
assert(not race.service(a,lap,p,s))
lap.index=#c.gates-1
lap.lap=2
a.wear=.81
s.speed=28
assert(not race.service(a,lap,p,s))
s.speed=27
assert(race.service(a,lap,p,s))
for i=1,27 do race.tick(a,c,lap,p,s,.1,0) end
assert(a.wear>.8 and a.pit>0)
race.tick(a,c,lap,p,s,.11,0)
assert(a.stops==1 and a.wear==0 and a.pit==0 and not race.service(a,lap,p,s))
lap.lap=3
assert(not race.service(a,lap,p,s))
local practice=race.new(c,true,false,true)
race.tick(practice,c,lap,p,s,1,100)
assert(#practice.bots==0 and practice.wear==0 and not race.service(practice,lap,p,s))
print("PASS | slipstream, pit zone and speed, service time, fresh tyres, practice")
