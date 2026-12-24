-- Both releases face the same slower centreline reference car at 16 m/s.
-- Replay its path exactly, including on contact, to compare AI times.
local d=dofile("src/Dynamics.lua")
local c=dofile("src/Circuit.lua")
local Race=dofile("src/Race.lua")
local old=dofile(assert(arg[1]))
local Traffic=dofile("src/Traffic.lua")
local line=dofile("src/RacingLine.lua").new(c,dofile("src/LinePoints.lua"),d)
local function run(r,pro,hz)
    local a=r.new(c,false,true,pro,line)
    local lap,s=c.new(),d.new()
    lap.running=true
    local p=c.sample(0)
    local speed=16
    s.speed=speed
    local peak,out,passes=0,0,0
    for i=1,hz*230 do
        local q=c.sample(i*speed/hz)
        s.heading=math.atan2(q.dz,q.dx)
        s.speed=speed s.crash=nil
        if r.move then
            local n=math.ceil(120/hz)
            for j=1,n do
                local rt=(i-1+j/n)*speed/hz
                local qq=c.sample(rt)
                r.move(a,c,s,qq.x,qq.z,1/(n*hz),j/(n*hz))
                Traffic.resolve(a,c,d,s,qq.x,qq.z)
            end
        end
        c.advance(lap,1/hz,p.x,p.z,q.x,q.z,true)
        r.tick(a,c,lap,{X=q.x,Z=q.z},s,1/hz,speed/hz)
        p=q
        for _,b in ipairs(a.bots) do
            if not b.finish then
                if b.boost then assert(b.boost>=0 and b.boost<=5) end
                peak=math.max(peak,b.speed)
                out=math.max(out,math.abs(b.lane))
            end
        end
        if a.bots[5].finish then break end
    end
    for i,b in ipairs(a.bots) do
        assert(b.finish and b.finish>0)
        passes=passes+(b.passes or 0)
        io.write(string.format("%s %.2f  ",b.spec.name,b.finish))
    end
    print(string.format("Hz %d, contacts %d, pass %d, top %.2f, max lane %.2f",hz,a.contacts or 0,passes,peak*3.6,out))
    if r.move then
        assert(peak<=d.boostMaxSpeed+.001 and out<6.7)
        assert(a.contacts==0 and passes>=5,"reference traffic clearance")
    end
    return a
end
for _,pro in ipairs({false,true}) do
    local base=run(old,pro,60)
    local newer=run(Race,pro,60)
    for i,b in ipairs(newer.bots) do
        assert(b.finish<base.bots[i].finish,"failed to improve "..b.spec.name)
    end
end
