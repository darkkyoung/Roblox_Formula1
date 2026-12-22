-- SI units. v0.2: grip-limited lateral/yaw control, independent from track geometry.
local D={
    mass=800,g=9.81,radius=.35,front=1.815,rear=1.485,
    track=1.60,height=.34,rest=.55,spring=45000,damping=4150,
    dry=1.35,boostSeconds=5,boostMultiplier=1.15,
    gear={3.20,2.48,2.02,1.70,1.45,1.23,1.08,.95},
    final=4.8,drag=.735,down=1.47,
    -- Editable starting values, not measurements of another game.
    yawInertia=800*(1.88^2+4.38^2)/12,
    steerIn=.075,steerOut=.055,yawResponse=.16,slipResponse=.24,
    cornerReserve=.86,maxCornerG=2.5,brakeForce=16000,brakeBias=.60
}
local abs,min,max,sqrt=math.abs,math.min,math.max,math.sqrt
local function clamp(x,a,b) return min(b,max(a,x)) end
local function curve(points,x)
    for i=3,#points,2 do
        if x<=points[i] then
            local t=clamp((x-points[i-2])/(points[i]-points[i-2]),0,1)
            return points[i-1]+(points[i+1]-points[i-1])*t
        end
    end
    return points[#points]
end
local tq={3000,260,6000,390,8500,480,10500,520,12000,460,12500,380,13000,0}
local steerMax={0,26,50,18,100,12,150,7.5,200,5.2,300,3.6,360,3.0}
local L=D.front+D.rear
function D.new()
    return {gear=1,rpm=3000,lock=0,cut=0,steer=0,turn=0,delta=0,
        boost=D.boostSeconds,firing=false,gas=0,brake=0,force=0,
        yaw=0,yawTarget=0,beta=0,ay=0,ayLimit=0}
end
function D.step(s,dt,v,grounded,gas,brake,turn,boost)
    dt=max(dt,.0001)
    s.brake=clamp(brake,0,1)
    s.gas=s.brake>0 and 0 or clamp(gas,0,1)
    s.turn=clamp(turn,-1,1)
    local tau=(abs(s.turn)<abs(s.steer) or s.turn*s.steer<0) and D.steerOut or D.steerIn
    s.steer=s.steer+(s.turn-s.steer)*(1-math.exp(-dt/tau))
    s.delta=s.steer*math.rad(curve(steerMax,abs(v)*3.6))
    local inputRPM=max(0,v)*60/(2*math.pi*D.radius)*D.final
    local gear=s.gear
    s.lock=max(0,s.lock-dt)
    s.cut=max(0,s.cut-dt)
    if s.lock==0 and grounded then
        if inputRPM*D.gear[gear]>12000 and gear<#D.gear then
            gear=gear+1
        elseif gear>1 and inputRPM*D.gear[gear]<8100 and inputRPM*D.gear[gear-1]<11600 then
            gear=gear-1
        end
        if gear~=s.gear then
            s.cut=gear>s.gear and .095 or .04
            s.lock=.165
            s.gear=gear
        end
    end
    local ratio=D.gear[gear]
    s.rpm=max(3000+1800*s.gas,inputRPM*ratio)
    local available=boost and grounded and s.gas>0 and s.boost>0 and v>=-.5
    local used=available and min(s.boost,dt) or 0
    s.firing=used>0
    s.boost=max(0,s.boost-used)
    local mult=1+(D.boostMultiplier-1)*used/dt
    s.force=s.gas*curve(tq,s.rpm)*ratio*D.final*.92/D.radius*mult*(s.cut>0 and .42 or 1)
end
function D.load(length,normalSpeed,dt)
    local compression=clamp(D.rest-length,0,.15)
    local bump=max(0,compression-.117)
    local damper=D.damping/(1+max(0,dt-1/90)*26)
    return clamp(compression*D.spring+bump*bump*2250000-normalSpeed*damper,0,11200)
end
-- Returns a feasible force vector at each of four contact patches.
-- u/w: forward/right COM velocity; r: rightward yaw rate. No track/waypoint input.
-- Closed-loop yaw/heading tracking is assisted, but the forces share real traction budgets.
-- There are no CFrame rotations, velocity snaps, or automatic brakes.
function D.forces(s,dt,u,w,r,loads,grips)
    dt=max(dt,.0001)
    local caps,fxWant,latCap={}, {}, {}
    local frontCap,rearCap=0,0
    for i=1,4 do
        caps[i]=max(0,loads[i]*grips[i])
        if i<=2 then frontCap=frontCap+caps[i] else rearCap=rearCap+caps[i] end
    end
    local total=frontCap+rearCap
    local speed=sqrt(u*u+w*w)
    s.beta=math.atan2(w,abs(u)+.5)
    s.yaw=r
    -- Longitudinal requests: manual brake, rolling resistance and automatic engine braking.
    -- No braking requirement is inferred from corners or steering.
    local engineBrake=(s.gas==0 and s.brake==0) and
        min(950,abs(u)*43)*( .72+.28*clamp((s.rpm-3000)/7000,0,1)) or 0
    local sign=u>=0 and 1 or -1
    for i=1,4 do
        local front=i<=2
        local axleCap=front and frontCap or rearCap
        local share=axleCap>0 and caps[i]/axleCap or 0
        local bias=front and D.brakeBias or 1-D.brakeBias
        local stopping=D.brakeForce*s.brake*bias*share+
            loads[i]*(grips[i]<.75 and .16 or .015)+(front and 0 or engineBrake*share)
        stopping=min(stopping,abs(u)*D.mass*.25/dt)
        fxWant[i]=(front and 0 or s.force*share)-sign*stopping
        -- Reserve braking authority in a corner; acceleration gets softer as lateral demand rises.
        local reserve=min(abs(fxWant[i]),caps[i]*(s.brake>0 and .66 or .46))
        latCap[i]=sqrt(max(0,caps[i]^2-reserve^2))*.97
    end
    local cf,cr=latCap[1]+latCap[2],latCap[3]+latCap[4]
    local ayLimit=min(D.maxCornerG*D.g,D.cornerReserve*(cf+cr)/D.mass)
    -- At high speed a full keyboard press requests the maximum usable curvature,
    -- not the geometrical full-lock angle of a real steering rack.
    local positive=max(0,u)
    local yawGeom=positive*math.tan(s.delta)/L
    local yawMax=ayLimit/max(speed,5)
    local target=clamp(yawGeom,-yawMax*abs(s.steer),yawMax*abs(s.steer))
    -- If the vehicle is already sideways, prioritize settling rather than tightening the turn.
    local slipFade=1-.70*clamp((abs(s.beta)-.14)/.75,0,1)
    target=target*slipFade
    s.yawTarget=target
    s.ayLimit=ayLimit
    local wantMoment=D.yawInertia*(target-r)/max(D.yawResponse,dt)
    -- Avoid excessive yaw impulse near rest; forward traction must move the car to turn it.
    if speed<.5 then wantMoment= -D.yawInertia*r/max(D.yawResponse,dt) end
    local momentLimit=D.front*cf+D.rear*cr
    -- Wanted lateral velocity has a small outward slip in a normal corner, then decays.
    local wantW=-positive*.035*s.steer
    local wantFy=D.mass*(u*r+(wantW-w)/max(D.slipResponse,dt))
    local result={}
    local actualFy=0
    local longitudinalMoment=0
    -- A loaded outside wheel may produce more drive/brake force than the inside wheel,
    -- generating yaw of its own. Correct that within the same force bounds.
    for pass=1,3 do
        local moment=clamp(wantMoment-longitudinalMoment,-momentLimit,momentLimit)
        -- Feasible interval for total lateral force for this moment.
        local lo=max((-L*cf-moment)/D.rear,(moment-L*cr)/D.front)
        local hi=min(( L*cf-moment)/D.rear,(moment+L*cr)/D.front)
        if lo>hi then lo=(lo+hi)*.5 hi=lo end
        local fy=clamp(wantFy,lo,hi)
        local ff=clamp((moment+D.rear*fy)/L,-cf,cf)
        local fr=clamp(fy-ff,-cr,cr)
        actualFy=0
        longitudinalMoment=0
        for i=1,4 do
            local axle=i<=2 and cf or cr
            local lateral=axle>0 and (i<=2 and ff or fr)*latCap[i]/axle or 0
            local longLimit=sqrt(max(0,caps[i]^2-lateral^2))
            local longitudinal=clamp(fxWant[i],-longLimit,longLimit)
            result[i]={fx=longitudinal,fy=lateral,
                usage=caps[i]>0 and sqrt(longitudinal^2+lateral^2)/caps[i] or 0}
            actualFy=actualFy+lateral
            longitudinalMoment=longitudinalMoment-(i%2==0 and 1 or -1)*D.track*.5*longitudinal
        end
    end
    s.ay=actualFy/D.mass
    return result
end
return D
