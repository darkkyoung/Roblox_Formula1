-- Local six-car field. A conservative broadphase gates a four-axis OBB
-- contact test. One collision response is shared by player/bot and bot/bot.
local Traffic={}
local min,max,abs,sqrt=math.min,math.max,math.abs,math.sqrt
local function clamp(v,a,b) return min(b,max(a,v)) end
local function radius(p,x,z)
    return 2.52*abs(p.dx*x+p.dz*z)+1.03*abs(p.dx*z-p.dz*x)
end
local function overlap(p,q)
    local x,z=p.x-q.x,p.z-q.z
    if x*x+z*z>38 then return end
    x,z=x+.34*(p.dx-q.dx),z+.34*(p.dz-q.dz)
    local nx,nz,depth=0,0,math.huge
    for i=1,4 do
        local r=i<3 and p or q
        local ax,az=r.dx,r.dz
        if i%2==0 then ax,az=-az,ax end
        local d=x*ax+z*az
        local pen=radius(p,ax,az)+radius(q,ax,az)-abs(d)
        if pen<=0 then return end
        if pen<depth then
            depth=pen
            local sign=d<0 and -1 or 1
            nx,nz=sign*ax,sign*az
        end
    end
    -- Midpoint of the common edge, so a symmetric rear-end strike has
    -- zero torque and clipping a wheel has a signed yaw moment.
    local tx,tz=-nz,nx
    local t=x*tx+z*tz
    local ap,aq=radius(p,tx,tz),radius(q,tx,tz)
    local offset=(max(-aq,t-ap)+min(aq,t+ap))*.5
    local normal=radius(q,nx,nz)-depth*.5
    local cx=q.x+.34*q.dx+nx*normal+tx*offset
    local cz=q.z+.34*q.dz+nz*normal+tz*offset
    return nx,nz,depth,cx,cz
end
Traffic.overlap=overlap
local function velocity(b)
    return {vx=b.speed*b.p.dx+(b.slideX or 0),vz=b.speed*b.p.dz+(b.slideZ or 0),omega=b.omega or 0}
end
local function setMotion(b,v)
    b.speed=max(0,v.vx*b.p.dx+v.vz*b.p.dz)
    b.slideX,b.slideZ=v.vx-b.speed*b.p.dx,v.vz-b.speed*b.p.dz
    b.omega=v.omega
end
local function shift(c,b,x,z)
    local p=c.sample(b.progress)
    b.progress=b.progress+x*p.dx+z*p.dz
    b.lane=clamp(b.lane+z*p.dx-x*p.dz,-6.7,(b.service or b.leaving) and 11.8 or 6.7)
    local q=c.sample(b.progress)
    b.p.x,b.p.z=q.x-b.lane*q.dz,q.z+b.lane*q.dx
end
local function pair(a,c,d,s,p,b,o)
    local q=o.p
    local nx,nz,depth,x,z=overlap(p,q)
    if not nx then return end
    local u
    if b then
        u=velocity(b)
    else
        local vx,vz,w=d.velocity(s)
        u={vx=vx,vz=vz,omega=w}
    end
    local v=velocity(o)
    local ax,az,bx,bz=x-p.x,z-p.z,x-q.x,z-q.z
    local rx,rz=u.vx-v.vx,u.vz-v.vz
    local approach=-(rx*nx+rz*nz)
    local e=approach>3.5 and .16 or 0
    local j=d.solve(u,v,nx,nz,.32*ax,.32*az,.32*bx,.32*bz,e,.18)
    if j>0 then
        if b then setMotion(b,u) else d.adopt(s,u) end
        setMotion(o,v)
        if approach>3.5 then
            a.contacts=a.contacts+1
            if not b and (not s.impact or s.impact.age>.09) then
                local entry=sqrt(rx*rx+rz*rz)
                s.impact={kind="car",x=nx,z=nz,x0=p.x,z0=p.z,armX=ax,armZ=az,age=0,
                    entry=entry,angle=math.deg(math.asin(clamp(approach/entry,0,1))),
                    lateral=(rz*nx-rx*nz)/entry,strength=clamp(approach/34,0,1),
                    duration=0,push=0,exit=sqrt(u.vx*u.vx+u.vz*u.vz)}
            end
        end
    end
    -- Correct overlap separately from velocity. This cannot add kinetic energy.
    local correction=.5*(depth+.002)
    if b then
        shift(c,b,nx*correction,nz*correction)
    else
        p.x,p.z=p.x+nx*correction,p.z+nz*correction
    end
    shift(c,o,-nx*correction,-nz*correction)
end
function Traffic.resolve(a,c,d,s,x,z)
    local p=a.carPose
    if not p then p={} a.carPose=p end
    p.x,p.z,p.dx,p.dz=x,z,math.cos(s.heading),math.sin(s.heading)
    for i,b in ipairs(a.bots) do
        if not b.finish and not b.box then
            for j=i+1,#a.bots do
                local other=a.bots[j]
                if not other.finish and not other.box then pair(a,c,d,s,b.p,b,other) end
            end
            if a.ghost then
                if overlap(p,b.p) then a.ghostHold=true end
            else
                pair(a,c,d,s,p,nil,b)
            end
        end
    end
    a.ghost,a.ghostHold=a.ghostHold,nil
    return p.x,p.z
end
return Traffic
