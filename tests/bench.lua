-- Run from the repository root using Lua 5.3 or texlua. No Roblox engine is simulated.
local D,C=dofile("src/Dynamics.lua"),dofile("src/Circuit.lua")
for _,file in ipairs({"Body","Circuit","Drive.client","Dynamics","Hud","Lab.server","Rig","Scenery"}) do
    assert(loadfile("src/"..file..".lua"))
end
local function bench(fps,boost,braking,initial,turn)
    local dt=1/fps
    local s=D.new()
    local v,dist,first,second,t,wy,yaw=initial or 0,0,nil,nil,0,0,0
    local frontLoad=.45*D.mass*D.g
    local maxRoll=0
    for frame=1,fps*55 do
        if turn and v>30 then turn=1 end
        D.step(s,dt,v,true,braking and 0 or 1,braking and 1 or 0,turn or 0,boost)
        local down=D.down*v*v
        local rearLoad=D.mass*D.g+down-frontLoad
        local latF=wy+yaw*D.front
        local latR=wy-yaw*D.rear
        local cs,sn=math.cos(s.delta),math.sin(s.delta)
        local fx,fy=D.tire(s,true,v*cs+latF*sn,latF*cs-v*sn,frontLoad*.5,D.dry,dt)
        fx,fy=fx*cs-fy*sn,fx*sn+fy*cs
        local rx,ry=D.tire(s,false,v,latR,rearLoad*.5,D.dry,dt)
        local a=(2*(fx+rx)-D.drag*v*v)/D.mass
        frontLoad=.45*(D.mass*D.g+down)-2*(fx+rx)*D.height/(D.front+D.rear)
        local old=v
        v=v+(a+wy*yaw)*dt
        wy=wy+(2*(fy+ry)/D.mass-old*yaw)*dt
        yaw=yaw+2*(D.front*fy-D.rear*ry)/1515*dt
        dist=dist+(old+v)*.5*dt
        t=t+dt
        if v>=100/3.6 and not first then first=t end
        if v>=200/3.6 and not second then second=t end
        if braking and v<.1 then break end
        if turn then assert(v==v and math.abs(yaw)<5 and math.abs(wy)<12) end
    end
    return first,second,v*3.6,dist,s
end
for _,fps in ipairs({30,60,120}) do
    local first,second,top=bench(fps,false,false)
    local _,_,_,b1=bench(fps,false,true,100/3.6)
    local _,_,_,b2=bench(fps,false,true,200/3.6)
    local _,bt,_,_,s=bench(fps,true,false)
    print(string.format("%3d Hz   0-100 %.2fs   0-200 %.2fs   vmax %.1f   braking %.1f / %.1f m   boosted 0-200 %.2fs",
        fps,first,second,top,b1,b2,bt))
    assert(s.boost<.001 and bt<second and b1>0 and b2>b1)
    bench(fps,false,false,0,1)
    -- Free drop and settle with no wheel-rotation/rolling dynamics.
    local y,vy=.55,0
    for k=1,5*fps do
        local ay=4*D.load(y,vy,1/fps)/D.mass-D.g
        y=y+vy/fps+.5*ay/fps^2
        vy=vy+ay/fps
    end
    assert(math.abs(y-(D.rest-D.mass*D.g/4/D.spring))<.0005)
end
local s=D.new()
for _,mu in ipairs({.55,.65,1.05,1.35}) do
    for i=-40,40 do
        D.step(s,.01,40,true,1,0,1,true)
        local fx,fy=D.tire(s,false,40,i,4000,mu,.01)
        assert(fx^2+fy^2<=(4000*mu)^2+.01 and fy*i<=0)
    end
end
D.step(s,1,45,true,1,1,0,true)
assert(s.gas==0 and not s.firing)
local fuel=s.boost
D.step(s,.25,40,false,1,0,1,true)
assert(not s.firing and s.boost==fuel)
local function complete(fps,invalid)
    local lap=C.new()
    lap.running=true
    local pos=C.sample(0)
    local refills=0
    local speed=86
    for i=1,math.ceil(C.length*3*fps/speed)+2 do
        local p=C.sample(speed*i/fps)
        if C.advance(lap,1/fps,pos.x,pos.z,p.x,p.z,not invalid) then refills=refills+1 end
        pos=p
    end
    assert(lap.lap==4 and refills==(invalid and 0 or 3))
    if not invalid then assert(math.abs(lap.best-C.length/speed)<.003) end
end
for _,hz in ipairs({30,60,120}) do complete(hz,false) complete(hz,true) end
local lap=C.new()
lap.running=true
local gate=C.gates[1]
C.advance(lap,.1,gate.x+5,0,gate.x-5,0,true)
C.advance(lap,.1,gate.x-1,20,gate.x+1,20,true)
C.advance(lap,.1,-1,0,1,0,true)
assert(lap.index==1 and lap.lap==1)
print(string.format("PASS | %.2f m, %d gates, friction bounds, vertical settling, gear/boost, lap checks",C.length,#C.gates))
