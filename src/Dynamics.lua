-- Arcade driving model: the entire motion state is scalar speed and heading.
-- Units: metres, seconds, radians. No simulated tyres, forces, yaw inertia or slip.
local D={
    radius=.35,front=1.815,rear=1.485,track=1.60,height=.35,
    boostSeconds=5,maxSpeed=318/3.6,boostMaxSpeed=348/3.6,
    collisionRadius=2.30,collisionMargin=.06,maxStep=1/120
}
local min,max,abs=math.min,math.max,math.abs
local function clamp(x,a,b) return min(b,max(a,x)) end
local function curve(points,x)
    for i=3,#points,2 do
        if x<=points[i] then
            local t=clamp((x-points[i-2])/(points[i]-points[i-2]),0,1)
            return points[i-1]+t*(points[i+1]-points[i-1])
        end
    end
    return points[#points]
end
local accel={0,10.7,60,10.3,120,9.1,180,7.5,240,5.5,300,2.6,318,1.4,348,1.1}
-- Full digital press turns the actual heading, not a simulated wheel angle.
-- Speed dependence only balances precision and manoeuvrability; no grip/friction solver.
local turnRate={0,0,5,32,20,76,50,82,80,67,120,53,160,41,200,32,240,26,280,22,320,18,350,16}
local shifts={0,64,102,140,178,216,255,291,348}
local surfaceSpeed={Asphalt=1,Apron=.98,Kerb=.94,Grass=.48,Gravel=.57}
local function gearFor(speed,current)
    local kph=speed*3.6
    local gear=current
    while gear<8 and kph>=shifts[gear+1] do gear=gear+1 end
    while gear>1 and kph<shifts[gear]-4 do gear=gear-1 end
    return gear
end
function D.new()
    return {speed=0,heading=0,turn=0,delta=0,gas=0,brake=0,boost=D.boostSeconds,
        firing=false,gear=1,rpm=3000,yaw=0,surface="Asphalt",cap=D.maxSpeed,wall=0}
end
function D.step(s,dt,gas,brake,turn,boost,surface)
    if dt<=0 then return 0,0 end
    s.brake=clamp(brake,0,1)
    s.gas=s.brake>0 and 0 or clamp(gas,0,1)
    s.turn=clamp(turn,-1,1)
    s.surface=surface or "Grass"
    local multiplier=surfaceSpeed[s.surface] or .48
    local usable=boost and s.gas>0 and s.boost>0
    local used=usable and min(dt,s.boost) or 0
    s.firing=used>0
    s.boost=max(0,s.boost-used)
    local boostPart=used/dt
    s.cap=(D.maxSpeed+(D.boostMaxSpeed-D.maxSpeed)*boostPart)*multiplier*(s.topFactor or 1)
    local old=s.speed
    local kph=old*3.6
    if s.brake>0 then
        s.speed=max(0,old-(19+min(8,old*.10))*s.brake*dt)
    elseif old>s.cap then
        local settle=multiplier<.9 and 17 or 7
        s.speed=max(s.cap,old-settle*dt)
        if s.gas==0 then s.speed=min(s.speed,max(0,old-(5+old*.075)*dt)) end
    elseif s.gas>0 then
        local gain=curve(accel,kph)*(1+.35*boostPart)*s.gas*(s.power or 1)
        s.speed=min(s.cap,old+gain*dt)
    else
        s.speed=max(0,old-(5+old*.075)*dt)
    end
    s.gear=gearFor(s.speed,s.gear)
    local ratio=clamp((s.speed*3.6-shifts[s.gear])/(shifts[s.gear+1]-shifts[s.gear]),0,1)
    s.rpm=(s.gear==1 and 3000 or 8100)+ratio*(s.gear==1 and 9000 or 3900)
    -- Turn stops immediately on key release. Cosmetic wheel steering alone may ease.
    local rate=curve(turnRate,s.speed*3.6)
    if s.gas>0 and s.speed<2 then rate=max(rate,24) end -- manoeuvre off a wall at crawl speed
    s.yaw=math.rad(rate)*s.turn*(s.handling or 1)
    s.heading=(s.heading+s.yaw*dt+math.pi)%(2*math.pi)-math.pi
    local visual=s.turn*math.rad(curve({0,27,50,24,120,16,200,9,350,6},s.speed*3.6))
    s.delta=s.delta+(visual-s.delta)*(1-math.exp(-dt*23))
    s.wall=max(0,s.wall-dt)
    local distance=(old+s.speed)*.5*dt
    return math.cos(s.heading)*distance,math.sin(s.heading)*distance
end
function D.hitWall(s,nx,nz)
    -- Catch glancing impacts, then point just clear of the barrier.
    local vx,vz=math.cos(s.heading),math.sin(s.heading)
    local dot=nx and (vx*nx+vz*nz) or -1
    if dot<0 and dot>-.94 then
        s.heading=math.atan2(vz+(.10-dot)*nz,vx+(.10-dot)*nx)
        s.speed=s.speed*(.93+.47*dot)
    else
        s.speed=s.speed*.18
    end
    if s.speed<1 then s.speed=0 end
    s.wall=.45
end
return D
