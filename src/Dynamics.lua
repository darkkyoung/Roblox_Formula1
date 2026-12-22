-- Direct arcade movement. Steering strength depends on key duration, never angular momentum.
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
-- km/h -> m/s². Strong acceleration at corner exit, diminishing gain above 180 km/h.
-- Keep the car's existing top speed and boost rules outside the observed speed band.
local accel={0,10.7,60,10.3,100,9.8,125,9.0,150,7.65,175,6.1,195,4.6,
    210,3.45,225,2.25,240,1.1,250,.84,280,.82,318,.68,348,.6}
local coast={0,5,60,5.4,110,6.0,140,6.9,160,8.1,185,9.3,220,10.4,260,11.0,348,12.2}
local braking={0,17.5,60,18,110,18.4,150,18.8,190,19.1,225,19.5,280,21,348,23}
-- Steering costs speed in sustained corners. No track lookup or brake input.
local cornerLoss={0,0,80,0,110,.4,130,2.8,145,5.7,160,8.2,185,10.4,210,10.7,260,11,348,11.5}
local driveInTurn={0,1,65,.94,100,.74,125,.57,140,.55,165,.64,185,.68,205,.51,240,.48}
local liftInTurn={0,0,100,1.1,125,1.55,155,2.15,185,2.5,215,1.4,250,.65}
-- Degrees/s for a sustained press. Short corrections only use part of this rate.
local turnRate={0,0,5,30,20,69,50,75,80,61,100,52,120,45.5,140,44,160,44,
    180,42,200,38,220,34,240,31,280,26,320,22,350,20}
local initial={0,1,60,.75,105,.54,150,.425,190,.36,240,.34}
local ramp={0,.09,60,.14,105,.18,150,.21,190,.23,240,.25}
local function steer(s,kph,dt)
    if s.turn==0 then
        -- No rotation or lateral motion while released. A rapid same-key re-tap
        -- can resume part-way through the ramp, avoiding a stutter in long bends.
        s.press=max(0,s.press-.75*dt)
        return 0
    end
    if s.turn*s.lastDir<=0 then s.press=0 end
    s.lastDir=s.turn
    local duration=curve(ramp,kph)
    local base=curve(initial,kph)
    local before=min(duration,s.press)
    s.press=min(duration,before+dt)
    -- Average the ramp over this time step, including a possible plateau.
    local gain=1-(1-base)*(1-(before+s.press)*.5/duration)*(s.press-before)/dt
    local rate=curve(turnRate,kph)
    if s.gas>0 and s.speed<2 then rate=max(rate,24) end
    return math.rad(rate)*s.turn*gain*(s.handling or 1)
end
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
    return {speed=0,heading=0,press=0,lastDir=0,heldTime=0,turn=0,delta=0,gas=0,brake=0,boost=D.boostSeconds,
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
    if s.turn==0 then s.heldTime=0
    elseif s.turn*s.lastDir<=0 then s.heldTime=dt
    else s.heldTime=s.heldTime+dt end
    local steering=0
    if s.turn*s.lastDir>0 then steering=abs(s.turn)*min(1,s.press/curve(ramp,kph)) end
    local lift=curve(coast,kph)+steering*curve(liftInTurn,kph)
    if s.brake>0 then
        s.speed=max(0,old-curve(braking,kph)*s.brake*dt)
    elseif old>s.cap then
        local settle=multiplier<.9 and 17 or 7
        s.speed=max(s.cap,old-settle*dt)
        if s.gas==0 then s.speed=min(s.speed,max(0,old-lift*dt)) end
    elseif s.gas>0 then
        local corner=1-steering*(1-curve(driveInTurn,kph))
        local gain=corner*curve(accel,kph)*(1+.35*boostPart)*s.gas*(s.power or 1)
        local loss=curve(cornerLoss,kph)*abs(s.turn)*clamp((s.heldTime-.19)/.28,0,1)
        s.speed=clamp(old+(gain-loss)*dt,0,s.cap)
    else
        s.speed=max(0,old-lift*dt)
    end
    s.gear=gearFor(s.speed,s.gear)
    local ratio=clamp((s.speed*3.6-shifts[s.gear])/(shifts[s.gear+1]-shifts[s.gear]),0,1)
    s.rpm=(s.gear==1 and 3000 or 8100)+ratio*(s.gear==1 and 9000 or 3900)
    s.yaw=steer(s,s.speed*3.6,dt)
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
