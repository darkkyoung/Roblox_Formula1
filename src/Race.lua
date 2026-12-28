-- Local sprint director. Progress is bounded by the next ordered gate.
local Race={laps=3,drivers={
    {name="MIRA",number="08",accent="E0FFF4",trim="0B3136",style=1,color="1DD9C4",lane=-3.6,pace=1.03},
    {name="SOL",number="23",accent="FF5A19",trim="261C34",style=2,color="FFC033",lane= 2.8,pace=1.00},
    {name="NIKO",number="44",accent="97E9FF",trim="112059",style=3,color="4869FA",lane=-1.9,pace=.975},
    {name="JIN",number="72",accent="F8E4F7",trim="441D49",style=4,color="F455A8",lane= 3.9,pace=.94},
    {name="RIO",number="95",accent="D9FF7E",trim="173527",style=5,color="9CED32",lane=-3.0,pace=.91}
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
-- The guide is sampled once, independent of whether the HUD displays it.
-- Store a signed lateral position and a braking envelope for every station.
local function makePlan(c,line)
    if c.plan then return end
    c.plan={}
    for i,v in ipairs(c.profile) do
        local s=(i-1)*c.stride
        local p,q=c.sample(s),line(s)
        local u,w=c.sample(s-6),c.sample(s+6)
        local radiusInv=(u.dx*w.dz-u.dz*w.dx)/12
        local lane=(q.z-p.z)*p.dx-(q.x-p.x)*p.dz
        c.plan[i]={lane=clamp(lane,-6,6),speed=.74*q.limit+.26*v,curve=radiusInv}
    end
    for i=#c.plan*2,1,-1 do
        local p,q=c.plan[(i-1)%#c.plan+1],c.plan[i%#c.plan+1]
        p.speed=min(p.speed,sqrt(q.speed^2+2*17*c.stride))
    end
end
local function plan(c,at)
    local t=(at%c.length)/c.stride
    local j=math.floor(t)
    local a,b=c.plan[j%#c.plan+1],c.plan[(j+1)%#c.plan+1]
    local f=t-j
    return a.lane+(b.lane-a.lane)*f,a.speed+(b.speed-a.speed)*f,a.curve+(b.curve-a.curve)*f
end
function Race.new(c,practice,hard,pro,line)
    Race.prepare(c)
    local a={practice=practice,hard=hard,pro=pro,elapsed=0,rank=6,
        wear=0,pit=0,stops=0,servicedLap=0,progress=0,bots={},draft=false,records={},
        player={speed=0,progress=0,lane=0,lat=0},contacts=0,bestSectors={}}
    if practice then a.rank=1 return a end
    makePlan(c,line)
    for i,spec in ipairs(Race.drivers) do
        local dist=(6-i)*8
        a.bots[i]={spec=spec,progress=dist,lane=spec.lane,speed=0,lat=0,boost=5,
            p=Race.offset(c,dist,spec.lane),braking=false,delta=0,passes=0,
            reach=(pro and .895 or .78)-.013*i,limit=100,chargedLap=0}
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
-- Positive gaps mean "in front". Use cyclic distance to see lapped cars too.
local function gap(c,b,o)
    return (o.progress-b.progress+c.length*.5)%c.length-c.length*.5
end
local function openLane(a,c,b,lead,lane)
    if abs(lane)>5.87 then return false end
    for index=0,#a.bots do
        local o=a.bots[index] or a.player
        if o~=b and o~=lead and not o.finish and not o.absent then
            local dist=gap(c,b,o)
            local future=dist+.55*(o.speed-b.speed)
            if (min(abs(dist),abs(future))<8.5 or dist*future<0)
                and (abs(o.lane+.32*o.lat-lane)<2.65 or abs(o.lane-lane)<2.65) then return false end
        end
    end
    return true
end
-- Look through the braking zone and prefer the inside of the next meaningful bend.
local function inside(c,b)
    for i=1,4 do
        local _,_,curve=plan(c,b.progress+i*clamp(b.speed*.5,16,36))
        if abs(curve)>.004 then return curve>0 and 1 or -1 end
    end
    return 0
end
local function decide(a,c,b)
    local threat,rear=nil,36
    local closest,front,sideCar,sideGap,blocked=1e4,nil,nil,9,false
    b.limit=100
    b.tow=false
    if b.service or b.leaving then
        b.pass,b.neighbour,b.cover=nil,nil,nil
        return
    end
    if b.pass then
        local g=gap(c,b,b.pass)
        if g< -7 or g>(b.duel and 66 or 49) or b.pass.finish or b.pass.absent then
            if g< -7 and g> -15 then b.passes=b.passes+1 end
            b.pass=nil
        end
    end
    for index=0,#a.bots do
        local o=a.bots[index] or a.player
        if o~=b and not o.finish and not o.absent then
            local dist=gap(c,b,o)
            local lateral=o.lane-b.lane
            if a.rules and dist<0 and -dist<rear and not o.service and not o.leaving
                and o.progress<b.progress and o.speed>b.speed+1.5 and b.speed>24 then
                threat,rear=o,-dist
            end
            if dist>5 and dist<32 and abs(lateral)<2.1 and b.speed>25 then b.tow=true end
            if dist>0 and dist<closest and dist<clamp(15+1.12*(b.speed-o.speed),14,47) then
                -- A clear lane now may cross the lead car at the apex.
                local t=clamp((dist-5)/max(1,b.speed-o.speed),0,.8)
                local at=plan(c,b.progress+b.speed*t)*b.reach
                local predicted=o.lane+clamp(o.lat*t,-2,2)-at
                if abs(lateral)<2.65 or math.abs(predicted)<2.8 or predicted*lateral<0 then
                    front,closest,blocked=o,dist,abs(lateral)<2.65
                end
            end
            if abs(dist)<sideGap and abs(lateral)<3.4 then
                sideGap,sideCar=abs(dist),o
            end
        end
    end
    -- In a duel, a trailing rival commits early, including when the
    -- player takes a slightly different line. No speed teleport/rubber band.
    local rivalGap=a.player.progress-b.progress
    if b.duel and not b.pass and not a.player.absent and rivalGap>0 and rivalGap<64
        and b.speed>=a.player.speed-2 then
        front,closest,blocked=a.player,rivalGap,abs(a.player.lane-b.lane)<2.65
    end
    if front and not b.pass and (b.duel and b.speed>=front.speed-2 or b.speed-front.speed>1.1 or closest<9) then
        local direction=front.lane>b.lane and -1 or 1
        if abs(front.lane-b.lane)<.28 then direction=front.lane>0 and -1 or 1 end
        local apex,best=inside(c,b),-math.huge
        for _,sign in ipairs({direction,-direction}) do
            local lane=front.lane+sign*3.04
            local forecast=lane+clamp(front.lat*.35,-1.1,1.1)
            local score=sign*apex*1.6-abs(lane-b.lane)*.26-abs(forecast)*.09
            if score>best and openLane(a,c,b,front,lane)
                and (not a.rules or openLane(a,c,b,front,forecast)) then
                b.pass,b.passSide,best=front,sign,score
                if not a.rules then break end
            end
        end
    end
    if front and (blocked or not b.pass) then
        local loss=b.pass and 4.9 or 8.2
        local braking=math.max(0,closest-loss)
        b.limit=max(0,min(front.speed+(closest-loss)*2.05,sqrt(front.speed^2+38*braking)))
    end
    -- One fixed move per challenge. Do not reactively weave at overlap.
    if b.cover and (b.pass or front or sideCar or a.elapsed>=b.holdUntil
        or b.cover.absent or b.cover.finish or gap(c,b,b.cover)>-8
        or not openLane(a,c,b,b.cover,b.coverLane)) then b.cover=nil end
    if b.mark and (b.mark.absent or b.mark.finish or abs(gap(c,b,b.mark))>42) then b.mark=nil end
    if threat and not b.mark and not b.pass and not front and not sideCar and rear>12
        and a.elapsed>(b.cooldown or 3) and rear/(threat.speed-b.speed)>1 then
        local sign=inside(c,b)
        if sign==0 then sign=threat.lane<0 and -1 or 1 end
        local lane=clamp(b.lane+clamp(sign*3.6-b.lane,-2.9,2.9),-5.5,5.5)
        if openLane(a,c,b,nil,lane) then
            b.cover,b.mark,b.coverLane=threat,threat,lane
            b.holdUntil,b.cooldown=a.elapsed+1.35,a.elapsed+4.5
        end
    end
    b.neighbour=sideCar
end
local function drive(a,c,b,dt,now)
    local old,dist=b.speed,b.progress
    local lane,base,curvature=plan(c,dist)
    local preview=clamp(4+old*.20,4,17)
    local nextLane,upcoming=plan(c,dist+preview)
    local _,future=plan(c,dist+max(38,old*1.16))
    local target=b.cover and b.coverLane or nextLane*b.reach
    if b.pass then
        -- Stay on the selected side until our rear wing clears the other car.
        local boundary=b.pass.lane+b.passSide*3.04
        target=b.passSide>0 and max(target,boundary) or min(target,boundary)
    end
    local other=b.neighbour
    if other and abs(gap(c,b,other))<8 then
        local side=other.lane-b.lane
        if abs(side)>.05 then
            target=side>0 and min(target,other.lane-2.66) or max(target,other.lane+2.66)
        end
    end
    target=clamp(target,-5.85,5.85)
    if b.compound and a.laps>1 then
        local rest=c.length-dist%c.length
        if not b.service and rest<220 and rest>142 and dist<(a.laps-1)*c.length then
            local lap=math.floor(dist/c.length)+1
            local left=a.laps-lap
            local wet=a.forecast==3 or (a.forecast==2 and (lap+.4)/a.laps<.78) or (a.wet>.55 and a.forecast~=2)
            local worn=b.wear+(b.compound==2 and .40 or .20)*(1+rest/c.length)>.69
            local undercut=(b.pass or b.tow) and b.wear>.17 and left==2 and b.spec.pace>=1 and not wet
            local low=b.fuel<left+rest/c.length+.04
            if low or worn or undercut or ((b.compound==3)~=wet) then
                b.service,b.pass,b.cover,b.limit=true,nil,nil,100
                b.nextTyre=wet and 3 or left==1 and 2 or 1
                b.refill=low
                b.strategy=low and "fuel" or ((b.compound==3)~=wet) and "weather" or undercut and "undercut" or "wear"
            end
        end
        if b.service then
            target=rest>162 and 5.65 or 11.55
            if rest<=b.stall then
                b.box=(b.box or (2.45+(b.refill and .42*(a.fuelLimit-b.fuel) or 0)))-dt
                b.speed,b.lat,b.firing,b.braking=0,0,false,true
                if b.box<=0 then
                    b.box,b.service,b.wear,b.compound,b.fuel=nil,nil,0,b.nextTyre,b.refill and a.fuelLimit or b.fuel
                    b.stops=(b.stops or 0)+1
                    b.leaving=true
                end
                return
            end
            base=min(base,math.sqrt(2*16*math.max(1,rest-b.stall))+1.5,
                math.sqrt(25^2+2*16*math.max(0,rest-125)))
        elseif b.leaving then
            target=rest>15 and rest<c.length-30 and 11.55 or 5.6
            if b.lane<6 then b.leaving=nil end
        end
        base=base*(1-.39*clamp((b.wear-.38)/.62,0,1))*(b.compound==3 and 1-(1-a.wet)*.10 or 1-.15*a.wet)
    end
    local error=abs(b.lane-lane*b.reach)
    local accel=old<26 and 10.35 or old<48 and 8.0 or old<65 and 4.55 or 2.25
    local pace=(b.duel and (a.pro and 1.09 or .99) or (a.pro and .969 or .797))*b.spec.pace
    local desired=min(base*pace,b.limit)
    if error>2.2 and abs(curvature)>.005 then desired=desired*(1-min(.13,.019*(error-2.2))) end
    -- Save the last second for a fight or the run to the line.
    local reserve=a.rules and not b.pass and not b.cover and dist%c.length<c.length-360 and 1 or 0
    local charge=not b.service and not b.leaving and b.boost>reserve and old>31 and (future>old+4 or b.duel and b.pass and upcoming>65) and (b.duel and desired>old-1 or desired>old+1.1) and upcoming>58
        and (b.pass or b.cover or future>68 or dist%c.length>c.length-240)
    b.firing=charge
    local use=charge and min(dt,b.boost-reserve) or 0
    b.boost=b.boost-use
    local cap=charge and 348/3.6 or 318/3.6
    accel=accel*(1+.35*use/dt)*(b.tow and 1.17 or 1)
    b.speed=clamp(min(cap,desired),max(0,old-(b.limit<base*pace and 25 or 20)*dt),old+accel*dt)
    b.braking=b.speed<old-.6*dt
    -- Lateral travel consumes part of the speed budget. Correct the station
    -- increment for the shorter radius on the inside of a bend.
    local speed=(old+b.speed)*.5
    local want=clamp((target-b.lane)*speed/preview,-11,11)*min(1,speed/18)
    b.lat=b.lat+clamp(want-b.lat,-31*dt,31*dt)
    b.lat=clamp(b.lat,-speed*.32,speed*.32)
    local sideStep,alongStep=0,0
    if b.slideX then
        local path=c.sample(dist)
        local fade=math.exp(-5.5*dt)
        local scale=(1-fade)/5.5
        sideStep=(b.slideZ*path.dx-b.slideX*path.dz)*scale
        alongStep=(b.slideX*path.dx+b.slideZ*path.dz)*scale
        b.slideX,b.slideZ=b.slideX*fade,b.slideZ*fade
        b.spin=(b.spin or 0)+b.omega*(1-math.exp(-11*dt))/11
        b.omega=b.omega*math.exp(-11*dt)
        if abs(b.slideX)+abs(b.slideZ)+abs(b.omega)<.001 then
            b.slideX,b.slideZ,b.omega=nil,nil,nil
        end
    end
    b.lane=clamp(b.lane+b.lat*dt+sideStep,-6.7,(b.service or b.leaving) and 11.8 or 6.7)
    local along=sqrt(max(0,speed*speed-b.lat*b.lat))
    local advance=(along*dt+alongStep)/max(.74,1-curvature*b.lane)
    b.progress=dist+advance
    if b.compound then
        b.wear=min(1,b.wear+max(0,advance)/c.length*(b.compound==2 and .40 or .20))
        b.fuel=max(0,b.fuel-max(0,advance)/c.length*(charge and 1.32 or .94))
    end
    local lap=math.floor(b.progress/c.length)
    if lap>b.chargedLap then b.boost,b.chargedLap=5,lap end
    if b.progress>=(a.laps or Race.laps)*c.length then
        b.finish=now-dt*(b.progress-(a.laps or Race.laps)*c.length)/max(advance,.001)
        b.firing=false
    end
    local p=Race.offset(c,b.progress,b.lane)
    local yaw=math.atan2(b.lat,max(.05,along))+(b.spin or 0)
    local x,z=math.cos(yaw),math.sin(yaw)
    p.dx,p.dz=p.dx*x-p.dz*z,p.dz*x+p.dx*z
    b.p=p
    b.delta=clamp(curvature*3.3+.038*(want-b.lat),-.43,.43)
    if b.spin then b.spin=b.spin*math.exp(-4*dt) end
end
function Race.move(a,c,s,x,z,dt,offset,absent)
    if a.practice or dt<=0 then return end
    local player=a.player
    player.absent=absent
    local station=a.progress
    for _=1,2 do
        local p=c.sample(station)
        station=station+clamp((x-p.x)*p.dx+(z-p.z)*p.dz,-12,12)
    end
    local p=c.sample(station)
    player.lane=(z-p.z)*p.dx-(x-p.x)*p.dz
    player.progress=station
    player.speed=(s.reversing and -s.speed or s.speed)*(math.cos(s.heading)*p.dx+math.sin(s.heading)*p.dz)
    player.lat=s.speed*(math.sin(s.heading)*p.dx-math.cos(s.heading)*p.dz)
    -- All five decisions see the same snapshot. The path follower runs every
    -- substep, tactical decisions are refreshed at 20 Hz.
    a.decision=(a.decision or 0)-dt
    if a.decision<=0 then
        a.decision=.05
        for _,b in ipairs(a.bots) do if not b.finish then decide(a,c,b) end end
    end
    for _,b in ipairs(a.bots) do
        if not b.finish then
            local prior=b.progress
            drive(a,c,b,dt,a.elapsed+offset)
            -- Timestamp sector/lap crossings on the same ordered cut stations
            -- as the player, including pit time. No fabricated fastest times.
            if b.progress>prior then
                local n=#c.gates
                local cuts={math.floor(n/3+.5),math.floor(n*2/3+.5),n}
                local sector=b.timingSector or 1
                local lap=b.timingLap or 0
                local mark=b.timingMark or 0
                local station=lap*c.length+c.length*cuts[sector]/n
                if prior<station and b.progress>=station then
                    local t=a.elapsed+offset-dt+dt*(station-prior)/(b.progress-prior)
                    local duration=t-mark
                    a.bestSectors[sector]=math.min(a.bestSectors[sector] or math.huge,duration)
                    b.timingMark=t
                    if sector==3 then
                        local total=t-(b.lapMark or 0)
                        b.lapMark=t
                        a.fastestLap=math.min(a.fastestLap or math.huge,total)
                        b.timingSector=1 b.timingLap=lap+1
                    else b.timingSector=sector+1 end
                end
            end
        else
            b.speed=max(0,b.speed-dt*15)
            b.progress=b.progress+dt*b.speed
            b.p=Race.offset(c,b.progress,b.lane)
        end
    end
    a.moved=true
end
function Race.tick(a,c,lap,pos,s,dt,travel)
    if a.finished then return end
    if not a.moved and not a.practice then
        local n=math.ceil(dt*60)
        for j=1,n do Race.move(a,c,s,pos.X,pos.Z,dt/n,j*dt/n,a.pitRun~=nil or a.pit>0 or (a.recovery or 0)>0) end
    end
    a.moved=false
    a.elapsed=a.elapsed+dt
    a.progress=Race.project(c,lap,pos)
    a.draft=false
    if a.practice then return end
    if a.rules then
        -- Weekend owns strategy wear, damage and service.
    elseif a.pit>0 then
        a.pit=max(0,a.pit-dt)
        if a.pit==0 then a.wear=0 end
    else
        a.wear=min(1,a.wear+travel/c.length*(a.hard and .19 or .405)*(1+(s.firing and .15 or 0)))
    end
    local rank=1
    local finish=lap.lap>(a.laps or Race.laps) and (a.elapsed-lap.time) or nil
    for i,bot in ipairs(a.bots) do
        local ahead=bot.progress-a.progress
        local p=Race.offset(c,bot.progress,bot.lane)
        local side=(pos.X-p.x)*(-p.dz)+(pos.Z-p.z)*p.dx
        if ahead>4 and ahead<30 and abs(side)<2.3 and s.speed>22 and
            math.cos(s.heading)*p.dx+math.sin(s.heading)*p.dz>.92 and not bot.finish then a.draft=true end
        if not bot.out and ((finish and bot.finish and bot.finish<=finish) or
            (not finish and (bot.finish or bot.progress>a.progress))) then rank=rank+1 end
    end
    a.rank=rank
    a.finished=finish
end
-- Continue the race off-camera after the flag in bounded slices. Use the same
-- path follower and contact solver. Never extrapolate a podium from track distance.
function Race.classify(a,c,s,resolve,d)
    if a.final or not a.finished or a.failed or a.mode==7 then return end
    a.adjustedTime=a.finished+a.timePenalty
    local sim=a.afterFlag
    if not sim then
        sim={bots=a.bots,elapsed=a.elapsed,player={},progress=a.progress,decision=0,contacts=0,
            rules=true,pro=a.pro,wet=a.wet,forecast=a.forecast,laps=a.laps,
            bestSectors={},fuelLimit=a.fuelLimit}
        a.afterFlag=sim
    end
    for step=1,64 do
        local done=0
        for _,b in ipairs(sim.bots) do if b.finish then done=done+1 end end
        if done==#sim.bots or (done>=2 and sim.elapsed>=a.adjustedTime) or sim.elapsed>a.adjustedTime+180 then
            local rows={{name="YOU",time=a.adjustedTime,you=true}}
            for _,b in ipairs(sim.bots) do
                if b.finish and not b.out then
                    rows[#rows+1]={name=b.spec.name,time=b.finish}
                end
            end
            table.sort(rows,function(x,y)
                if x.time==y.time then return (not x.you and (y.you or x.name<y.name)) end
                return x.time<y.time
            end)
            for i,row in ipairs(rows) do if row.you then a.rank=i end end
            a.final,a.afterFlag=rows,nil
            return
        end
        Race.move(sim,c,s,0,0,1/60,1/60,true)
        sim.ghost=true
        resolve(sim,c,d,s,0,0)
        sim.elapsed=sim.elapsed+1/60
    end
end
return Race
