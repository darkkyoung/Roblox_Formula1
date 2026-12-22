-- Optional same-integrator A/B check. Supply both archived Dynamics.lua files from v0.1 and v0.2.
-- Not an engine replay; shared planar geometry, load transfer and aero.
local old=assert(arg[1],"Usage: texlua tests/compare.lua <v0.1 Dynamics.lua> <v0.2 Dynamics.lua>")
local second=assert(arg[2],"Provide the archived v0.2 Dynamics.lua; main now uses v0.3 arcade.")
local function run(path,version,speed,hz)
    local d=dofile(path)
    local state=d.new()
    local dt=1/hz
    local vx,vy,h,r,fx,fy=speed/3.6,0,0,0,0,0
    local peak,after,yawAfter,heading=0
    local inertia=d.mass*(1.88^2+4.38^2)/12
    local clamp=function(x,a,b) return math.min(b,math.max(a,x)) end
    for frame=1,hz*3 do
        local c,s=math.cos(h),math.sin(h)
        local u,w=vx*c+vy*s,-vx*s+vy*c
        local v=math.sqrt(u*u+w*w)
        local fz=d.mass*d.g+d.down*math.max(0,u)^2
        local front=clamp(fz*d.rear/(d.front+d.rear)-fx*d.height/(d.front+d.rear),0,fz)
        local rear=fz-front
        local tr=fy*d.height/d.track
        local tf=clamp(tr*front/fz,-front/2,front/2)
        local rr=clamp(tr*rear/fz,-rear/2,rear/2)
        local loads={front/2+tf,front/2-tf,rear/2+rr,rear/2-rr}
        d.step(state,dt,u,true,1,0,frame<=hz and 1 or 0,false)
        local forces=version==2 and d.forces(state,dt,u,w,r,loads,{d.dry,d.dry,d.dry,d.dry}) or nil
        local torque=0
        fx,fy=0,0
        local beta=math.abs(math.deg(math.atan2(w,math.abs(u)+.5)))
        peak=math.max(peak,beta)
        if frame==math.floor(hz*1.5)+1 then after,yawAfter=beta,math.abs(math.deg(r)) end
        for i=1,4 do
            local x=(i%2==0 and 1 or -1)*d.track/2
            local z=i<=2 and d.front or -d.rear
            local a,b
            if forces then
                a,b=forces[i].fx,forces[i].fy
            else
                local cs,ss=math.cos(i<=2 and state.delta or 0),math.sin(i<=2 and state.delta or 0)
                local wu,ww=u-x*r,w+z*r
                a,b=d.tire(state,i<=2,wu*cs+ww*ss,ww*cs-wu*ss,loads[i],d.dry,dt)
                a,b=a*cs-b*ss,a*ss+b*cs
            end
            fx,fy=fx+a,fy+b
            torque=torque+z*b-x*a
        end
        vx=vx+(c*fx-s*fy-d.drag*vx*v)/d.mass*dt
        vy=vy+(s*fx+c*fy-d.drag*vy*v)/d.mass*dt
        r=r+torque/inertia*dt
        h=h+r*dt
        if frame==hz then heading=math.deg(h) end
    end
    return heading,peak,after,yawAfter
end
for _,speed in ipairs({90,120,200,270}) do
    for version,path in ipairs({old,second}) do
        local h,p,b,r=run(path,version,speed,60)
        print(string.format("v0.%d %d km/h: heading@1s %.2f deg, peak body slip %.2f deg, release+0.5s slip %.2f deg/yaw %.2f deg/s",version,speed,h,p,b,r))
    end
end
