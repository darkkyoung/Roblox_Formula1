local d=dofile("src/Dynamics.lua")
local c=dofile("src/Circuit.lua")
local Race=dofile("src/Race.lua")
local Traffic=dofile("src/Traffic.lua")
local line=dofile("src/RacingLine.lua").new(c,dofile("src/LinePoints.lua"),d)
local function energy(a)
    return .5*d.mass*(a.vx*a.vx+a.vz*a.vz)+.5*d.inertia*a.omega^2
end
local function close(a,b) assert(math.abs(a-b)<1e-6,string.format("%.8f ~= %.8f",a,b)) end
local count=0
math.randomseed(161)
local function random(k) return (math.random()*2-1)*k end
for i=1,12000 do
    local a={vx=random(100),vz=random(100),omega=random(7)}
    local b={vx=random(85),vz=random(85),omega=random(5)}
    local fixed=i%2==0
    if fixed then b={vx=0,vz=0,omega=0} end
    local angle=random(math.pi)
    local nx,nz=math.cos(angle),math.sin(angle)
    local ax,az=random(.92),random(.92)
    local bx,bz=fixed and 0 or random(.92),fixed and 0 or random(.92)
    local function speed()
        return (a.vx-b.vx-az*a.omega+bz*b.omega)*nx+(a.vz-b.vz+ax*a.omega-bx*b.omega)*nz
    end
    local before=energy(a)+energy(b)
    local x,z=a.vx+b.vx,a.vz+b.vz
    local vn=speed()
    local dynamic=not fixed and b or nil
    local j,t=d.solve(a,dynamic,nx,nz,ax,az,bx,bz,d.restitution,d.friction)
    assert(j>=0 and math.abs(t)<=d.friction*j+1e-6)
    assert(energy(a)+energy(b)<=before+1e-6)
    if dynamic then close(x,a.vx+b.vx) close(z,a.vz+b.vz) end
    if vn>=0 then close(j,0) else close(speed(),-vn*d.restitution) count=count+1 end
end
print("PASS | 12000 rigid-body cases, restitution, friction cone, energy, separating contacts, momentum",count)
local head=d.new()
head.speed=150/3.6
d.hitWall(head,-1,0,1/120,2.86,0)
close(head.impact.outgoing*3.6,30)
close(head.impact.spin,0)
close(head.impact.normalImpulse,40000)
local first=head.impact
for j=1,40 do d.hitWall(head,-1,0,1/120,2.86,0) end
assert(head.impact==first and head.crash.vx<0)
local low=d.new()
low.speed=2
d.hitWall(low,-1,0,1/120,2.86,0)
assert(not low.impact.bounce and low.speed==0)
print("PASS | centred 150 km/h -> 30 km/h back, 40000 N s, no second kick; parking contact inelastic")

local function oneCar(lane)
    local a=Race.new(c,false,true,true,line)
    local b=a.bots[1]
    b.lane=lane b.progress=105 b.p=Race.offset(c,b.progress,b.lane)
    b.speed=20
    a.bots={b}
    return a,b
end
local a,b=oneCar(0)
local s=d.new()
s.speed=50
local x,z=Traffic.resolve(a,c,d,s,100,0)
close(x,99.979) close(z,0)
assert(a.contacts==1 and s.impact.kind=="car" and b.speed>s.speed)
close(s.speed,32.6) close(b.speed,37.4) close(s.crash.omega,0)
assert(not Traffic.overlap(a.carPose,b.p))
for _,side in ipairs({1,-1}) do
    local aa,bb=oneCar(side*1.5)
    local player=d.new()
    player.speed=50
    Traffic.resolve(aa,c,d,player,100,0)
    assert(player.crash.omega*side>0 and bb.omega*side>0)
    local u,v=oneCar(0)
    u.ghost=true
    local q=d.new()
    Traffic.resolve(u,c,d,q,100,0)
    assert(not q.crash and u.ghost)
    Traffic.resolve(u,c,d,q,0,0)
    assert(not u.ghost)
end
print("PASS | player/rival square and offset hits, direction, separation and respawn protection")

local function pass(direction,pro)
    local a,b=oneCar(direction*.4)
    a.pro=pro
    b.speed=53 b.progress=65 b.p=Race.offset(c,65,b.lane)
    local s=d.new()
    s.speed=24
    local peak=0
    for i=1,4*120 do
        local x=100+i*s.speed/120
        a.progress=x
        Race.move(a,c,s,x,0,1/120,i/120)
        Traffic.resolve(a,c,d,s,x,0)
        peak=math.max(peak,math.abs(b.lane))
    end
    assert(b.progress>a.progress+7 and b.passes==1 and a.contacts==0 and peak>2.6)
    assert(math.abs(b.lane)<1 and b.boost>=0 and b.boost<5)
end
for _,pro in ipairs({true,false}) do for _,side in ipairs({-1,1}) do pass(side,pro) end end
print("PASS | four clean overtakes of a moving player, space on both sides and return to line")
