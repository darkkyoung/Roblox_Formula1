-- Direct arcade movement. Steering strength depends on key duration, never angular momentum.
-- Units: metres, seconds, radians. No simulated tyres, forces, yaw inertia or slip.
local D={
    radius=.35,front=1.815,rear=1.485,track=1.60,height=.35,
    boostSeconds=5,maxSpeed=318/3.6,boostMaxSpeed=348/3.6,
    maxStep=1/120, reboundThreshold=3.5, reboundMax=9.0, wallClearance=1.55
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
local turnRate={0,0,5,30,20,69,50,74,80,60,100,51,120,45,140,44,160,44,
    180,41.5,200,38.5,220,35.5,240,32,280,26,320,22,350,20}
local initial={0,1,60,.70,105,.48,150,.34,190,.27,240,.24}
local ramp={0,.08,60,.085,105,.095,150,.11,190,.115,240,.13}
-- Independent yaw envelope. Integrate smoothstep so the same tap has the
-- same area across substep sizes. The original ramp still drives speed.
local attack={0,1,60,.71,120,.53,160,.47,200,.405,240,.34,348,.28}
local response={0,.09,120,.134,160,.14,200,.15,240,.16,348,.17}
local function area(u)
    if u>=1 then return u-.5 end
    return u*u*u*(1-.5*u)
end
function D.turnRate(kph)
    return math.rad(curve(turnRate,kph))
end
local function steer(s,kph,dt)
    -- Allow a few neutral frames between keys in a chicane. The car
    -- never turns in neutral, and same-direction taps receive no bonus.
    if s.turn*s.lastDir<=0 then
        if s.lastDir~=0 then
            s.reverseFrom=s.lastDir
            s.reverseTime=s.held>=.15 and .065 or 0
        end
        s.quick=s.turn*(s.reverseFrom or 0)<0 and s.reverseTime>0
        s.held=0
        s.press=0
    end
    s.lastDir=s.turn
    if s.turn==0 then
        s.reverseTime=math.max(0,s.reverseTime-dt)
        return 0,0
    end
    local duration=curve(ramp,kph)
    local base=curve(initial,kph)
    local before=min(duration,s.press)
    s.press=min(duration,before+dt)
    -- Average the ramp over this time step, including a possible plateau.
    local gain=1-(1-base)*(1-(before+s.press)*.5/duration)*(s.press-before)/dt
    local age=s.held
    s.held=math.min(.3,age+dt)
    local span=curve(response,kph)*(s.quick and .72 or 1)
    local first=math.min(1,curve(attack,kph)+(s.quick and .08 or 0))
    local fraction=age>=span and 1 or clamp((area((age+dt)/span)-area(age/span))*span/dt,0,1)
    local yawGain=fraction==1 and 1 or first+(1-first)*fraction
    return s.turn*gain,s.turn*yawGain
end
local shifts={0,64,102,140,178,216,255,291,348}
local surfaceSpeed={Asphalt=1,Apron=.98,Kerb=.94}
local function terrainLoad(surface) return surface=="Grass" and 1 or surface=="Gravel" and .78 or surfaceSpeed[surface] and 0 or 1 end
local function gearFor(speed,current)
    local kph=speed*3.6
    local gear=current
    while gear<8 and kph>=shifts[gear+1] do gear=gear+1 end
    while gear>1 and kph<shifts[gear]-4 do gear=gear-1 end
    return gear
end
local function transmission(s)
    s.gear=gearFor(s.speed,s.gear)
    local ratio=clamp((s.speed*3.6-shifts[s.gear])/(shifts[s.gear+1]-shifts[s.gear]),0,1)
    s.rpm=(s.gear==1 and 3000 or 8100)+ratio*(s.gear==1 and 9000 or 3900)
end
function D.new()
    return {speed=0,heading=0,press=0,lastDir=0,held=0,reverseTime=0,load=0,turn=0,delta=0,gas=0,brake=0,boost=D.boostSeconds,
        firing=false,gear=1,rpm=3000,yaw=0,surface="Asphalt",cap=D.maxSpeed,wall=0}
end
function D.step(s,dt,gas,brake,turn,boost,surface,offroad)
    if dt<=0 then return 0,0 end
    s.brake=clamp(brake,0,1)
    s.gas=s.brake>0 and 0 or clamp(gas,0,1)
    s.turn=clamp(turn,-1,1)
    s.surface=surface or "Grass"
    local multiplier=surfaceSpeed[s.surface] or 1
    local terrain=clamp(offroad or terrainLoad(s.surface),0,1)
    s.offroad=terrain
    local hit=s.impact
    if hit and hit.age<2 then hit.age=hit.age+dt end
    -- A blocked nose cannot store an invisible launch or spend a boost charge.
    local normal=s.rebound or (s.contactX and s.wallLatch)
    local blocked=normal and (math.cos(s.heading)*normal.x+math.sin(s.heading)*normal.z)<-.985
    local usable=not blocked and boost and s.gas>0 and s.boost>0
    local used=usable and min(dt,s.boost) or 0
    s.firing=used>0
    s.boost=max(0,s.boost-used)
    local boostPart=used/dt
    s.cap=(D.maxSpeed+(D.boostMaxSpeed-D.maxSpeed)*boostPart)*multiplier*(s.topFactor or 1)
    -- Dirt uses a low fixed cap: boost cannot cancel runoff resistance.
    if terrain>0 then
        local runoff=80/3.6
        s.cap=math.min(s.cap,runoff+(s.cap-runoff)*(1-terrain)^2)
    end
    local old=s.speed
    local kph=old*3.6
    local command,yawCommand=steer(s,kph,dt)
    local steering=abs(command)
    -- Corner load affects speed only. Brief gaps bleed it off gradually,
    -- but a straight exit immediately gets full throttle and zero turn drag.
    local demand=.65*abs(s.turn)+.35*steering
    s.load=s.load+(demand-s.load)*(1-math.exp(-dt/.32))
    local u=clamp((s.load-.50)/.26,0,1)
    local weight=u*u*(3-2*u)
    local effort=abs(s.turn)*weight
    local lift=curve(coast,kph)+steering*curve(liftInTurn,kph)
    if terrain>0 then
        -- Four tyres off-road: visibly slow even with throttle held. A single
        -- wheel progressively adds rolling resistance instead of a hard cap.
        local rolling=terrain*(2.1+max(0,kph-55)*.10)
        local pull=curve(accel,kph)*s.gas*(1-.60*terrain)*(1+.35*boostPart*(1-terrain))*(s.power or 1)
        local net=pull-rolling-curve(cornerLoss,kph)*effort
        if s.gas==0 then net=-lift-rolling end
        if old>s.cap then
            local brakingForce=9+21*terrain
            s.speed=max(s.cap,old-brakingForce*dt)
            s.speed=min(s.speed,max(0,old+math.min(0,net)*dt))
        else
            s.speed=clamp(old+net*dt,0,s.cap)
        end
        if s.brake>0 then
            s.speed=min(s.speed,max(0,old-(curve(braking,kph)*s.brake+rolling)*dt))
        end
    elseif s.brake>0 then
        s.speed=max(0,old-curve(braking,kph)*s.brake*dt)
    elseif old>s.cap then
        local settle=multiplier<.9 and 17 or 7
        s.speed=max(s.cap,old-settle*dt)
        if s.gas==0 then s.speed=min(s.speed,max(0,old-lift*dt)) end
    elseif s.gas>0 then
        local corner=1-effort*(1-curve(driveInTurn,kph))
        local gain=corner*curve(accel,kph)*(1+.35*boostPart)*s.gas*(s.power or 1)
        local loss=curve(cornerLoss,kph)*effort
        s.speed=clamp(old+(gain-loss)*dt,0,s.cap)
    else
        s.speed=max(0,old-lift*dt)
    end
    if blocked then s.speed=min(old,s.speed) end
    transmission(s)
    local rate=curve(turnRate,s.speed*3.6)
    if s.gas>0 and s.speed<2 then rate=max(rate,24) end
    -- At a blocked wall the driver may steer out at walking speed. No
    -- automatic steering and no need to keep the throttle pressed to turn.
    if s.speed>=6 then
        s.wallSteer=0
    elseif s.contactX or s.wallLatch then
        -- Keep enough time to finish turning when the wing swings clear.
        s.wallSteer=1.4
    else
        s.wallSteer=max(0,(s.wallSteer or 0)-dt)
    end
    if s.wallSteer>0 then rate=max(rate,95*(1-s.speed/6)) end
    s.yaw=math.rad(rate)*yawCommand*(s.handling or 1)
    s.heading=(s.heading+s.yaw*dt+math.pi)%(2*math.pi)-math.pi
    local visual=s.turn*math.rad(curve({0,27,50,24,120,16,200,9,350,6},s.speed*3.6))
    s.delta=s.delta+(visual-s.delta)*(1-math.exp(-dt*23))
    s.wall=max(0,s.wall-dt)
    local distance=(old+s.speed)*.5*dt
    return math.cos(s.heading)*distance,math.sin(s.heading)*distance
end

-- During impact, s.speed carries the surviving drive along the barrier.
-- Keep the push normal to the struck face. Linear decay integrates exactly
-- even if a long frame straddles the end of the impulse.
function D.wallMotion(s,dx,dz,dt)
    local pulse=s.rebound
    local handoff=s.release
    if not pulse and not s.contactX and not handoff then return dx,dz end
    local nx,nz=s.contactX,s.contactZ
    local push,free=0,0
    if pulse then
        nx,nz=pulse.x,pulse.z
        local before=pulse.left
        pulse.left=max(0,before-dt)
        push=pulse.peak*(before^2-pulse.left^2)/(2*pulse.duration)
        if pulse.left==0 then
            s.rebound=nil
            -- Blend the normal component back in instead of snapping into
            -- the wall one frame after the bounce ends.
            pulse.left=.125
            s.release=pulse
            s.motionBlend=0
        end
    elseif handoff then
        nx,nz=handoff.x,handoff.z
        handoff.left=max(0,handoff.left-dt)
        local u=1-handoff.left/.125
        free=u*u*(3-2*u)
        if handoff.left==0 then s.release=nil end
    end
    local inward=dx*nx+dz*nz
    if inward>=0 then
        if handoff then s.release=nil end
        return dx+nx*push,dz+nz*push
    end
    local distance=math.sqrt(dx*dx+dz*dz)
    local tx,tz=dx-inward*nx,dz-inward*nz
    local along=math.sqrt(tx*tx+tz*tz)
    local scale=distance/max(along,distance*.18,1e-9)
    if handoff then
        scale=scale+(1-scale)*free
        push=inward*free
        s.motionBlend=free
    elseif not pulse then
        push=-min(-inward,.025)
    end
    return tx*scale+nx*push,tz*scale+nz*push
end

function D.hitWall(s,nx,nz,dt)
    local vx,vz=math.cos(s.heading),math.sin(s.heading)
    if not nx then nx,nz=-vx,-vz end
    local norm=math.sqrt(nx*nx+nz*nz)
    if norm<.001 then return end
    nx,nz=nx/norm,nz/norm
    local impact=clamp(-(vx*nx+vz*nz),0,1)
    local same=s.wallLatch and nx*s.wallLatch.x+nz*s.wallLatch.z>.80
    s.contactX,s.contactZ=nx,nz
    s.wall=.30
    -- The tail can touch while steering out. Correct overlap without kicking.
    if impact<.00001 then return end
    s.release=nil
    if same then
        -- A seam can shift the face normal a little mid-pulse. Retain the
        -- outgoing impulse. Repeated pressure on the wall adds only friction.
        if not s.rebound then
            s.speed=max(0,s.speed-(1.4+35*impact^1.65)*(dt or D.maxStep))
            if impact>.995 then s.speed=0 end
        end
    else
        s.wallLatch={x=nx,z=nz}
        local entry=s.speed
        local normalSpeed=entry*impact
        local tangent=math.sqrt(max(0,1-impact*impact))
        local fade=clamp((tangent-.035)/.46,0,1)
        -- Light sideswipes keep almost all of their speed. Near a direct
        -- hit, bleed off the last sideways component rather than picking a side.
        s.speed=entry*tangent*(1-.38*impact)*fade*fade*(3-2*fade)
        local peak=min(D.reboundMax,.22*max(0,normalSpeed-D.reboundThreshold)*(.48+.52*impact))
        local duration=.155+.11*impact
        s.rebound=nil
        if peak>.18 then
            s.rebound={x=nx,z=nz,peak=peak,duration=duration,left=duration}
        end
        s.impact={x=nx,z=nz,age=0,entry=entry,angle=math.deg(math.asin(impact)),
            lateral=vz*nx-vx*nz,strength=clamp((normalSpeed-3.5)/35,0,1),
            push=0,duration=duration,exit=s.speed}
    end
    if s.speed<6 then s.wallSteer=1.4 end
    transmission(s)
end
function D.leaveWall(s)
    s.contactX,s.contactZ=nil,nil
end
return D
