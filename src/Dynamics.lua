-- Direct arcade movement. Steering strength depends on key duration, never angular momentum.
-- Metres, kg, seconds, radians. Rigid-body state exists only following contact.
local D={
    radius=.35,front=1.815,rear=1.485,track=1.60,height=.35,
    boostSeconds=5,maxSpeed=318/3.6,boostMaxSpeed=348/3.6,
    maxStep=1/120, reboundThreshold=3.5, wallClearance=1.55,
    mass=800,inertia=1900,restitution=.20,friction=.17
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
local surfaceSpeed={Asphalt=1,Apron=.98,Kerb=.94,PitLane=1}
local function terrainLoad(surface) return surface=="Grass" and 1 or surface=="Gravel" and .84 or surfaceSpeed[surface] and 0 or 1 end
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
    -- Brake becomes reverse only after coming to a complete stop and
    -- holding brake alone for 0.22 s. Throttle stops reverse before driving.
    if not s.crash and s.brake>0 and gas<=0 and s.speed<.01 then
        s.reverseHold=(s.reverseHold or 0)+dt
    else s.reverseHold=0 end
    if not s.crash and (s.reversing or s.reverseHold>=.22) then
        local old=s.speed
        s.reversing=true s.firing=false s.gas=0
        s.cap=10
        local driving=s.brake>0 and gas<=0
        s.speed=driving and min(s.cap,old+5.8*dt) or max(0,old-(gas>0 and 18 or 7)*dt)
        s.gear=1
        s.rpm=3000+4000*(s.speed/s.cap)
        local v=(old+s.speed)*.5
        s.yaw=-math.rad(64)*min(v/4,1)*s.turn
        s.heading=(s.heading+s.yaw*dt+math.pi)%(2*math.pi)-math.pi
        local visual=s.turn*math.rad(27)
        s.delta=s.delta+(visual-s.delta)*(1-math.exp(-dt*23))
        s.wall=max(0,s.wall-dt)
        if s.speed==0 and not driving then s.reversing=nil s.reverseHold=0 end
        return -math.cos(s.heading)*v*dt,-math.sin(s.heading)*v*dt
    end
    -- A blocked nose cannot store an invisible launch or spend a boost charge.
    local normal=(s.crash or s.contactX) and s.wallLatch
    local blocked=normal and (math.cos(s.heading)*normal.x+math.sin(s.heading)*normal.z)<-.985
    local usable=not blocked and terrain<.5 and (s.topFactor or 1)>.38 and boost and s.gas>0 and s.boost>0
    local used=usable and min(dt,s.boost) or 0
    s.firing=used>0
    s.boost=max(0,s.boost-used)
    local boostPart=used/dt
    s.cap=(D.maxSpeed+(D.boostMaxSpeed-D.maxSpeed)*boostPart)*multiplier*(s.topFactor or 1)
    -- Dirt uses a low fixed cap: boost cannot cancel runoff resistance.
    if terrain>0 then
        local runoff=(s.surface=="Gravel" and 57 or 45)/3.6
        s.cap=math.min(s.cap,runoff+(s.cap-runoff)*(1-terrain)^2.4)
    elseif s.surface=="PitLane" then
        s.cap=math.min(s.cap,100/3.6)
    end
    local old=s.speed
    if s.crash then s.crash.old=old end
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
        local rolling=terrain*(3.8*min(1,old/4)+max(0,kph-40)*.18)
        local pull=curve(accel,kph)*s.gas*(1-.58*terrain)*(1+.35*boostPart*(1-terrain))*(s.power or 1)
        local net=pull-rolling-curve(cornerLoss,kph)*effort
        if s.gas==0 then net=-lift-rolling end
        if old>s.cap then
            local brakingForce=16+42*terrain
            s.speed=max(s.cap,old-brakingForce*dt)
            s.speed=min(s.speed,max(0,old+math.min(0,net)*dt))
        else
            s.speed=clamp(old+net*dt,0,s.cap)
        end
        if s.brake>0 then
            s.speed=min(s.speed,max(0,old-(curve(braking,kph)*s.brake*(s.brakeScale or 1)+rolling)*dt))
        end
    elseif s.brake>0 then
        s.speed=max(0,old-curve(braking,kph)*s.brake*(s.brakeScale or 1)*dt)
    elseif old>s.cap then
        local settle=(s.surface=="PitLane" or (s.topFactor or 1)<.93) and 34 or multiplier<.9 and 17 or 7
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

-- Two planar rigid bodies, or one against a fixed face (b=nil).
-- n points from B to A. Lever arms are relative to the respective centres.
-- Solve normal restitution and tangential sticking together. If the latter
-- exceeds the Coulomb cone, solve again on the sliding boundary.
function D.solve(a,b,nx,nz,ax,az,bx,bz,e,mu)
    local invM,invI=1/D.mass,1/D.inertia
    local tx,tz=-nz,nx
    local an,at=ax*nz-az*nx,ax*tz-az*tx
    local bn,bt=bx*nz-bz*nx,bx*tz-bz*tx
    local vx=a.vx-(b and b.vx or 0)
    local vz=a.vz-(b and b.vz or 0)
    local vn=vx*nx+vz*nz+an*a.omega-bn*(b and b.omega or 0)
    if vn>=-1e-7 then return 0,0 end
    local vt=vx*tx+vz*tz+at*a.omega-bt*(b and b.omega or 0)
    local im=b and 2*invM or invM
    local nn,tt=im+(an*an+bn*bn)*invI,im+(at*at+bt*bt)*invI
    local nt=(an*at+bn*bt)*invI
    local rhs=-(1+e)*vn
    local jt=(-vt*nn-rhs*nt)/(nn*tt-nt*nt)
    local jn=(rhs-nt*jt)/nn
    if abs(jt)>mu*jn then
        local ratio=jt<0 and -mu or mu
        jn=rhs/(nn+ratio*nt)
        jt=jn*ratio
    end
    local dx,dz=(nx*jn+tx*jt)*invM,(nz*jn+tz*jt)*invM
    a.vx,a.vz=a.vx+dx,a.vz+dz
    a.omega=a.omega+(an*jn+at*jt)*invI
    if b then
        b.vx,b.vz=b.vx-dx,b.vz-dz
        b.omega=b.omega-(bn*jn+bt*jt)*invI
    end
    return jn,jt
end

function D.velocity(s)
    local a=s.crash
    if a then return a.vx,a.vz,a.omega end
    local sign=s.reversing and -1 or 1
    return sign*s.speed*math.cos(s.heading),sign*s.speed*math.sin(s.heading),0
end
function D.adopt(s,a)
    s.reversing=nil s.reverseHold=0
    local along=a.vx*math.cos(s.heading)+a.vz*math.sin(s.heading)
    s.speed=max(0,along)
    s.crash=a
    transmission(s)
end

-- Only the surplus motion after an impulse is dynamic. Drive torque still
-- comes from step(). The chassis can briefly roll backwards and slide across
-- the tyres. Friction cannot reverse either residual component.
local function dissipate(v,force,rate,dt)
    local bias=force/rate
    local q=max(0,(abs(v)+bias)*math.exp(-rate*dt)-bias)
    return v<0 and -q or q
end
function D.wallMotion(s,dx,dz,dt)
    local a=s.crash
    if not a then return dx,dz end
    local decay=math.exp(-11*dt)
    local yaw=a.omega*(1-decay)/11
    s.heading=(s.heading+yaw+math.pi)%(2*math.pi)-math.pi
    a.omega=a.omega*decay
    local fx,fz=math.cos(s.heading),math.sin(s.heading)
    local vx,vz=a.vx,a.vz
    local long=vx*fx+vz*fz
    local side=vz*fx-vx*fz
    if long<0 then
        long=dissipate(long,9+3*s.offroad+5*s.gas+15*s.brake,1.34,dt)
    else
        long=max(0,long+s.speed-a.old)
    end
    local n=s.wallLatch
    if n and vx*n.x+vz*n.z>0 then
        side=dissipate(side,6+3*s.offroad,1.32,dt)
    else
        side=dissipate(side,13+6*s.offroad,2.9,dt)
    end
    a.vx,a.vz=fx*long-fz*side,fz*long+fx*side
    s.speed=max(0,long)
    transmission(s)
    if abs(a.omega)<.003 and abs(side)<.002 and long>=0 then s.crash=nil end
    return (vx+a.vx)*dt*.5,(vz+a.vz)*dt*.5
end

function D.hitWall(s,nx,nz,dt,rx,rz)
    local fx,fz=math.cos(s.heading),math.sin(s.heading)
    if not nx then nx,nz=-fx,-fz end
    local norm=math.sqrt(nx*nx+nz*nz)
    if norm<.001 then return end
    nx,nz=nx/norm,nz/norm
    local vx,vz,omega=D.velocity(s)
    local approach=-(vx*nx+vz*nz)
    local same=s.wallLatch and nx*s.wallLatch.x+nz*s.wallLatch.z>.80
    s.contactX,s.contactZ=nx,nz
    s.wall=.30
    -- Position correction alone may bring the tail against the wall.
    if approach<=1e-7 then return end
    local entry=math.sqrt(vx*vx+vz*vz)
    local strike=not same and approach>=D.reboundThreshold
    local a={vx=vx,vz=vz,omega=omega}
    -- The resultant of a deforming wing acts inboard of its outer tip.
    -- A sustained rub is a non-bouncing support constraint at the centre.
    local arm=strike and .155 or 0
    local ax,az=(rx or 0)*arm,(rz or 0)*arm
    local jn,jt=D.solve(a,nil,nx,nz,ax,az,0,0,strike and D.restitution or 0,D.friction)
    if jn==0 then return end
    if not same then
        s.wallLatch={x=nx,z=nz}
        local angle=math.asin(clamp(approach/entry,0,1))
        s.impact={x=nx,z=nz,age=0,entry=entry,angle=math.deg(angle),
            lateral=(vz*nx-vx*nz)/entry,strength=clamp((approach-3.5)/35,0,1),
            push=0,duration=1.6,exit=math.sqrt(a.vx*a.vx+a.vz*a.vz),
            armX=rx,armZ=rz,normalImpulse=jn,frictionImpulse=jt,
            outgoing=a.vx*nx+a.vz*nz,spin=a.omega,bounce=strike}
    end
    D.adopt(s,a)
    if s.speed<6 then s.wallSteer=1.4 end
end
function D.leaveWall(s)
    s.contactX,s.contactZ=nil,nil
end
return D
