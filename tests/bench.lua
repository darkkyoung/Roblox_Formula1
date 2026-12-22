-- Standalone planar regression model (not Roblox rigid body or collision simulation).
-- Shares the v0.2 force allocator. Integrates actual world-space velocity to avoid
-- artificial acceleration from a rotating body-coordinate Euler integrator.
local D,C=dofile("src/Dynamics.lua"),dofile("src/Circuit.lua")
for _,file in ipairs({"Body","Circuit","Drive.client","Dynamics","Hud","Lab.server","Rig","Scenery"}) do
    assert(loadfile("src/"..file..".lua"))
end
local abs,min,max,sqrt=math.abs,math.min,math.max,math.sqrt
local function clamp(x,l,h) return max(l,min(h,x)) end
local function create(speed,slip,r)
    return {s=D.new(),vx=speed*math.cos(slip or 0),vy=speed*math.sin(slip or 0),
        h=0,r=r or 0,x=0,y=0,fx=0,fy=0,peak=0,dist=0}
end
local function tick(m,dt,gas,brake,turn,boost,mu,air)
    local c,sn=math.cos(m.h),math.sin(m.h)
    local u,w=m.vx*c+m.vy*sn,-m.vx*sn+m.vy*c
    local speed=sqrt(u*u+w*w)
    local normal=air and 0 or D.mass*D.g+D.down*max(0,u)^2
    local fLoad=clamp(normal*D.rear/(D.front+D.rear)-m.fx*D.height/(D.front+D.rear),0,normal)
    local rLoad=normal-fLoad
    local transfer=m.fy*D.height/D.track
    local ft=clamp(transfer*fLoad/max(normal,.1),-fLoad*.5,fLoad*.5)
    local rt=clamp(transfer*rLoad/max(normal,.1),-rLoad*.5,rLoad*.5)
    local load={fLoad*.5+ft,fLoad*.5-ft,rLoad*.5+rt,rLoad*.5-rt}
    mu=mu or D.dry
    local grip=type(mu)=="table" and mu or {mu,mu,mu,mu}
    D.step(m.s,dt,u,not air,gas,brake,turn,boost)
    local q=D.forces(m.s,dt,u,w,m.r,load,grip)
    local fx,fy,moment=0,0,0
    for i,a in ipairs(q) do
        assert(a.fx==a.fx and a.fy==a.fy and a.usage>=0 and a.usage<=1.000001)
        assert(a.fx^2+a.fy^2<=(load[i]*grip[i])^2+.01)
        fx=fx+a.fx fy=fy+a.fy
        local x=(i%2==0 and 1 or -1)*D.track/2
        moment=moment+(i<=2 and D.front or -D.rear)*a.fy-x*a.fx
    end
    m.fx,m.fy=fx,fy
    local oldSpeed=speed
    local ax=(c*fx-sn*fy-D.drag*m.vx*speed)/D.mass
    local ay=(sn*fx+c*fy-D.drag*m.vy*speed)/D.mass
    m.vx=m.vx+ax*dt m.vy=m.vy+ay*dt
    m.r=m.r+moment/D.yawInertia*dt
    m.h=m.h+m.r*dt
    m.x=m.x+m.vx*dt m.y=m.y+m.vy*dt
    speed=sqrt(m.vx^2+m.vy^2)
    m.dist=m.dist+(speed+oldSpeed)*.5*dt
    m.peak=max(m.peak,abs(m.s.beta))
    assert(speed<120 and abs(m.r)<9 and speed==speed)
    return speed
end
local function straight(hz,initial,brake,boost,coast)
    local m=create(initial)
    local a,b,t,v=nil,nil,0,initial
    for i=1,hz*55 do
        t=i/hz
        v=tick(m,1/hz,(brake or coast) and 0 or 1,brake and 1 or 0,0,boost)
        if not a and v>=100/3.6 then a=t end
        if not b and v>=200/3.6 then b=t end
        if brake and v<=.1 then break end
    end
    assert(abs(m.y)<1e-6 and abs(m.r)<1e-6)
    return a,b,v*3.6,m.dist,t,m
end
local function turnRelease(hz,speed,mu,brake)
    local m=create(speed/3.6)
    local dt=1/hz
    local esc,stopYaw,stopBeta
    for i=1,hz*3 do
        local turn=i<=hz and 1 or 0
        tick(m,dt,brake and 0 or 1,brake and i<=hz and 1 or 0,turn,false,mu)
        if i==hz then esc=math.deg(m.h) end
        if i==math.floor(hz*1.5) then stopYaw,stopBeta=math.deg(abs(m.r)),math.deg(abs(m.s.beta)) end
    end
    return esc,math.deg(m.peak),stopYaw,stopBeta,m
end
local result={}
for _,hz in ipairs({30,60,120}) do
    local a,b,top=straight(hz,0,false,false)
    local _,bt,_,_,_,boost=straight(hz,0,false,true)
    local _,_,_,d100=straight(hz,100/3.6,true,false)
    local _,_,_,d200=straight(hz,200/3.6,true,false)
    assert(a>0 and b>a and bt<b and boost.s.boost<.0001 and d200>d100 and top>250)
    local _,_,_,_,_,coast=straight(hz,120/3.6,false,false,true)
    assert(coast.dist>0 and coast.s.brake==0 and coast.s.force==0)
    print(string.format("%3d Hz | 0-100 %.2fs 0-200 %.2fs top %.1f km/h | braking %.1f / %.1f m | boosted %.2fs",hz,a,b,top,d100,d200,bt))
    for _,speed in ipairs({90,120,200,270}) do
        local h,peak,yaw,beta=turnRelease(hz,speed,D.dry,false)
        print(string.format("  %3d km/h | heading at 1s %+5.1f deg | peak slip %.2f deg | release +0.5s yaw %.2f deg/s slip %.2f deg",speed,h,peak,yaw,beta))
        assert(h>3 and h<90 and peak<8 and yaw<8 and beta<4)
        local _,pb,yb,bb=turnRelease(hz,speed,D.dry,true)
        assert(pb<15 and yb<15 and bb<8)
    end
    local _,_,_,_,grass=turnRelease(hz,120,.55,false)
    local _,_,_,_,road=turnRelease(hz,120,D.dry,false)
    assert(grass.h<road.h and grass.dist<road.dist)
    -- Alternate steering at high speed: direction of yaw follows each input.
    local slalom=create(200/3.6)
    local reversals=0
    for i=1,hz*6 do
        local direction=math.floor((i-1)/hz)%2==0 and 1 or -1
        tick(slalom,1/hz,1,0,direction,false)
        if i%hz==0 then
            assert(slalom.r*direction>.05)
            reversals=reversals+1
        end
    end
    assert(reversals==6 and math.deg(slalom.peak)<10)
    local bumped=create(120/3.6,math.rad(26),1.1)
    for i=1,hz*2 do tick(bumped,1/hz,0,0,0,false) end
    assert(math.deg(abs(bumped.s.beta))<6 and abs(bumped.r)<.1)
    local air=create(40,0,.3)
    tick(air,1/hz,1,0,1,true,D.dry,true)
    assert(air.fx==0 and air.fy==0 and air.s.boost==D.boostSeconds and abs(air.r-.3)<1e-9)
    local y,vy=.55,0
    for k=1,5*hz do
        local ay=4*D.load(y,vy,1/hz)/D.mass-D.g
        y=y+vy/hz+.5*ay/hz^2
        vy=vy+ay/hz
    end
    assert(abs(y-(D.rest-D.mass*D.g/4/D.spring))<.0005)
    result[#result+1]=a
end
assert(abs(result[1]-result[3])<.15)
-- Stress mixed surfaces, partial/zero contact, hard brakes, reverse rolling and collisions.
for _,hz in ipairs({30,60,120}) do
    local s=D.new()
    for i=0,500 do
        local u=math.sin(i*.19)*85
        local w=math.cos(i*.17)*25
        local r=math.sin(i*.1)*3
        local load={i%5*1100,i%7*1000,i%3*2000,i%4*1700}
        local grip={1.35,.55,1.05,.65}
        D.step(s,1/hz,u,true,i%2,i%3==0 and 1 or 0,i%3-1,i%5==0)
        local q=D.forces(s,1/hz,u,w,r,load,grip)
        for j,p in ipairs(q) do
            assert(p.fx==p.fx and p.fy==p.fy and abs(p.usage)<=1.000001)
            assert(p.fx^2+p.fy^2<=(load[j]*grip[j])^2+.001)
        end
    end
end
local s=D.new()
D.step(s,1,45,true,1,1,0,true)
assert(s.gas==0 and not s.firing and s.brake==1)
local fuel=s.boost
D.step(s,.25,40,false,1,0,1,true)
assert(not s.firing and s.boost==fuel)
local function complete(hz,invalid)
    local lap=C.new() lap.running=true
    local pos=C.sample(0)
    local refills=0
    local speed=86
    for i=1,math.ceil(C.length*3*hz/speed)+2 do
        local p=C.sample(speed*i/hz)
        if C.advance(lap,1/hz,pos.x,pos.z,p.x,p.z,not invalid) then refills=refills+1 end
        pos=p
    end
    assert(lap.lap==4 and refills==(invalid and 0 or 3))
    if not invalid then assert(abs(lap.best-C.length/speed)<.003) end
end
for _,hz in ipairs({30,60,120}) do complete(hz,false) complete(hz,true) end
local lap=C.new() lap.running=true
local gate=C.gates[1]
C.advance(lap,.1,gate.x+5,0,gate.x-5,0,true)
C.advance(lap,.1,gate.x-1,20,gate.x+1,20,true)
C.advance(lap,.1,-1,0,1,0,true)
assert(lap.index==1 and lap.lap==1)
print("PASS | allocation, pulse/release, brake/steer, split grip, air, reversal, settling, boost and lap regression")
