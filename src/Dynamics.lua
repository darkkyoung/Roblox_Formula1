-- All units in SI. Scalar functions are shared by the Studio rig and the test bench.
local D = {
    mass = 800, g = 9.81, radius = .35, front = 1.815, rear = 1.485,
    track = 1.60, height = .34, rest = .55, spring = 45000, damping = 4150,
    dry = 1.35, boostSeconds = 5, boostMultiplier = 1.15,
    gear = {3.20, 2.48, 2.02, 1.70, 1.45, 1.23, 1.08, .95},
    final = 4.8, drag = .735, down = 1.47
}
local abs, min, max = math.abs, math.min, math.max
local function clamp(x,a,b) return min(b,max(a,x)) end
local function curve(points,x)
    for i=3,#points,2 do
        if x <= points[i] then
            local t=clamp((x-points[i-2])/(points[i]-points[i-2]),0,1)
            return points[i-1]+(points[i+1]-points[i-1])*t
        end
    end
    return points[#points]
end
local tq={3000,260,6000,390,8500,480,10500,520,12000,460,12500,380,13000,0}
local steerMax={0,26,50,17,100,10.5,150,6.9,200,5.4,300,4.2,360,3.7}
function D.new()
    return {gear=1, rpm=3000, lock=0, cut=0, steer=0, delta=0,
        boost=D.boostSeconds, firing=false, gas=0, brake=0, force=0}
end
function D.step(s,dt,v,grounded,gas,brake,turn,boost)
    local speed=abs(v)
    s.brake=clamp(brake,0,1)
    s.gas=(brake>0) and 0 or clamp(gas,0,1)
    local tau=(abs(turn)<abs(s.steer) or turn*s.steer<0) and .075 or .135
    s.steer=s.steer+(turn-s.steer)*(1-math.exp(-dt/tau))
    s.delta=s.steer*math.rad(curve(steerMax,speed*3.6))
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
    local mult=1+(D.boostMultiplier-1)*used/max(dt,.00001)
    s.force=s.gas*curve(tq,s.rpm)*ratio*D.final*.92/D.radius*mult*(s.cut>0 and .42 or 1)
end
-- Positive normal speed means the chassis is leaving the road.
function D.load(length,normalSpeed,dt)
    local compression=clamp(D.rest-length,0,.15)
    local bump=max(0,compression-.117)
    local damper=D.damping/(1+max(0,dt-1/90)*26)
    return clamp(compression*D.spring + bump*bump*2250000 - normalSpeed*damper,0,11200)
end
-- A velocity-dependent cap prevents lateral feedback and brake reversal at low speed.
function D.tire(s,front,u,w,fz,mu,dt)
    local limit=fz*mu
    if limit<.01 then return 0,0,0,0 end
    local angle=math.atan2(w,abs(u)+1.5)
    local stiffness=(front and 33800 or 42500)*(fz/1962)^.72
    local fy=clamp(-stiffness*angle,-limit,limit)
    local k=min(1,99*abs(w)/max(dt,.001)/max(abs(fy),.00001))
    fy=fy*k
    local drive=front and 0 or s.force*.5
    local drag=fz*(mu<.75 and .16 or .015)
    if s.gas==0 and not front then drag=drag+min(270,abs(u)*22) end
    local stopping=min(drag+s.brake*(front and 4800 or 3200),abs(u)*110/max(.001,dt))
    local fx=drive-(u>=0 and stopping or -stopping)
    -- Reserve some rear lateral grip on throttle. Front braking still costs steering authority.
    if not front then
        fx=clamp(fx,-math.sqrt(max(0,limit^2-.90*fy^2)),math.sqrt(max(0,limit^2-.94*fy^2)))
    end
    local n=math.sqrt(fx*fx+fy*fy)
    local scale=min(1,limit/max(.001,n))
    return fx*scale,fy*scale,angle,min(1,n/limit)
end
return D
