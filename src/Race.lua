-- Local sprint director. Progress is bounded by the next ordered gate.
local Race={laps=3,drivers={
    {name="MIRA",color="39DBCE",lane=-3.6,pace=1.03},
    {name="SOL", color="FFC540",lane= 2.8,pace=1.00},
    {name="NIKO",color="668BFF",lane=-1.9,pace=.975},
    {name="JIN", color="ED69B4",lane= 3.9,pace=.94},
    {name="RIO", color="ACEE52",lane=-3.0,pace=.91}
}}
local min,max,abs,sqrt=math.min,math.max,math.abs,math.sqrt
local function clamp(x,l,h) return max(l,min(x,h)) end
function Race.prepare(c)
    if c.profile then return end
    local n=math.ceil(c.length/4)
    c.profile={}
    c.stride=c.length/n
    -- Curve approach speeds are advice on the player HUD and pace targets for opponents.
    for i=1,n do
        local at=(i-1)*c.stride
        local a,b=c.sample(at-6),c.sample(at+6)
        local curvature=abs(a.dx*b.dz-a.dz*b.dx)/12
        local speed=min(82,sqrt(21/max(curvature,.001)))
        c.profile[i]=speed
    end
    for i=n*2,1,-1 do
        local index=(i-1)%n+1
        local upcoming=c.profile[i%n+1]
        c.profile[index]=min(c.profile[index],sqrt(upcoming^2+2*17*c.stride))
    end
end
function Race.limit(c,s)
    return c.profile[math.floor((s%c.length)/c.stride)%#c.profile+1]
end
function Race.offset(c,s,lane)
    local p=c.sample(s)
    p.x=p.x-p.dz*lane
    p.z=p.z+p.dx*lane
    return p
end
function Race.new(c,practice,hard,pro)
    Race.prepare(c)
    local a={practice=practice,hard=hard,pro=pro,elapsed=0,rank=6,
        wear=0,pit=0,stops=0,servicedLap=0,progress=0,bots={},draft=false,records={}}
    if practice then a.rank=1 return a end
    for i,spec in ipairs(Race.drivers) do
        local dist=(6-i)*8
        a.bots[i]={spec=spec,progress=dist,lane=spec.lane,speed=0,
            p=Race.offset(c,dist,spec.lane),braking=false}
    end
    return a
end
-- Avoid counting arbitrary teleports or crossed sections as progress.
function Race.project(c,lap,pos)
    local g=c.gates[lap.index]
    local span=c.length/#c.gates
    local delta=(g.x-pos.X)*g.dx+(g.z-pos.Z)*g.dz
    return (lap.lap-1)*c.length+span*lap.index-clamp(delta,0,span)
end
function Race.service(a,lap,p,s)
    if a.practice or lap.lap>=Race.laps or a.servicedLap==lap.lap or a.pit>0 then return false end
    if lap.index<lap.gateCount-2 then return false end
    if p.X>=-85 and p.X<=-22 and p.Z>=4 and p.Z<=8.9 and s.speed<=100/3.6
        and math.cos(s.heading)>.6 then
        a.pit=2.8
        a.servicedLap=lap.lap
        a.stops=a.stops+1
        return true
    end
    return false
end
function Race.tune(a,s)
    local tired=clamp((a.wear-.69)/.31,0,1)
    s.power=(a.practice and 1 or (a.hard and .975 or 1.10))*(1-.32*tired)*(a.draft and 1.20 or 1)
    s.handling=(a.practice and 1 or (a.hard and 1 or 1.055))*(1-.16*tired)
    s.topFactor=1-.15*tired
end
function Race.tick(a,c,lap,pos,s,dt,travel)
    if a.finished then return end
    a.elapsed=a.elapsed+dt
    a.progress=Race.project(c,lap,pos)
    a.draft=false
    if a.practice then return end
    if a.pit>0 then
        a.pit=max(0,a.pit-dt)
        if a.pit==0 then a.wear=0 end
    else
        a.wear=min(1,a.wear+travel/c.length*(a.hard and .19 or .405)*(1+(s.firing and .15 or 0)))
    end
    local total=Race.laps*c.length
    local rank=1
    local finish=lap.lap>Race.laps and (a.elapsed-lap.time) or nil
    for i,bot in ipairs(a.bots) do
        if not bot.finish then
            local v=Race.limit(c,bot.progress)*bot.spec.pace*(a.pro and 1.04 or .84)
            local old=bot.speed
            bot.braking=old>v+.6
            bot.speed=clamp(v,max(0,old-22*dt),old+8*dt)
            local advance=(bot.speed+old)*.5*dt
            bot.progress=bot.progress+advance
            if bot.progress>=total then
                bot.finish=a.elapsed-dt*(bot.progress-total)/max(advance,.001)
            end
        else
            -- Clear the line after taking the flag.
            bot.speed=max(0,bot.speed-dt*15)
            bot.progress=bot.progress+dt*bot.speed
        end
        local target=bot.spec.lane+.7*math.sin(bot.progress/60+i)
        local ahead=bot.progress-a.progress
        local p=Race.offset(c,bot.progress,bot.lane)
        local side=(pos.X-p.x)*(-p.dz)+(pos.Z-p.z)*p.dx
        if abs(ahead)<16 and abs(side)<2.6 then
            target=clamp(bot.lane+(side>0 and -2.8 or 2.8),-5.6,5.6)
        end
        bot.lane=bot.lane+clamp(target-bot.lane,-dt*4,dt*4)
        bot.p=Race.offset(c,bot.progress,bot.lane)
        if ahead>4 and ahead<30 and abs(side)<2.3 and s.speed>22 and
            math.cos(s.heading)*p.dx+math.sin(s.heading)*p.dz>.92 and not bot.finish then a.draft=true end
        if (finish and bot.finish and bot.finish<=finish) or
            (not finish and (bot.finish or bot.progress>a.progress)) then rank=rank+1 end
    end
    a.rank=rank
    a.finished=finish
end
return Race
