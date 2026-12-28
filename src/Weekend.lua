-- Race rules, tyre conditions and pit service. All distances are metres.
local W={}
local min,max,abs=math.min,math.max,math.abs
local function clamp(x,a,b) return min(b,max(a,x)) end
W.events={
    {name="GRAND PRIX",laps=3,cars=6,brief="Three laps  /  tyre and fuel strategy"},
    {name="TIME ATTACK",laps=1,cars=1,brief="One flying lap  /  finish inside the target"},
    {name="HEAD TO HEAD",laps=2,cars=2,brief="Beat the lead driver in a two-lap duel"},
    {name="KNOCKOUT",laps=3,cars=6,brief="Last two out after laps 1 and 2"},
    {name="GATE RUSH",laps=1,cars=1,brief="Beat the clock  /  +0.82 s per gate"},
    {name="COAST CUP",laps=3,cars=6,brief="Three circuits  /  score 36 points to win"},
    {name="LIVE GRAND PRIX",laps=3,cars=6,brief="Online  /  non-contact  /  simultaneous start"}
}
W.activeModes={1,3,7}
function W.available(mode) return mode==1 or mode==3 or mode==7 end
function W.nextMode(mode) return mode==1 and 3 or mode==3 and 7 or 1 end
W.weather={"CLEAR","SHOWERS","RAIN"}
W.tyres={"HARD","SOFT","WET"}
W.loads={"FULL","LIGHT","SPLASH"}
W.routes={"BREAKWATER","TIDEWAY","IRON HEIGHTS"}
function W.setup(a,c,opt,profile)
    local mode=a.practice and 0 or opt.mode
    local rule=W.events[mode] or W.events[1]
    a.mode,a.laps,a.field=mode,rule.laps,rule.cars
    a.strikes,a.timePenalty,a.cleanTime=0,0,0
    a.title=a.practice and "PRACTICE" or rule.name
    a.forecast=opt.weather
    if mode==6 then a.forecast=c.id end
    if mode==7 then
        local room=opt.link and opt.link.room
        a.laps=room and room.laps or 3
        a.forecast=room and room.weather or 1
    end
    a.tyre=opt.tyre
    a.fuelLimit=a.laps+0.28
    a.fuel=({a.fuelLimit,min(a.fuelLimit,1.88),1.12})[opt.load]
    a.damage,a.wet,a.clock,a.cut=0,a.forecast==3 and 1 or 0,13.5,1
    a.service={tyre=a.forecast==2 and 3 or opt.tyre,fill=true,repair=true}
    a.target=({59.5,51,57.5})[c.id]*(a.pro and .94 or 1.07)
    a.profile=profile
    if a.practice then a.laps=999 a.fuelLimit=3.28 a.fuel=a.fuelLimit return end
    a.rules=true
    if mode==7 then
        a.profile={level={0,0,0,0,0,0},perk=0}
        a.hard=a.tyre==1
        a.service.tyre=a.tyre
    end
    for i=#a.bots,mode==7 and 1 or rule.cars,-1 do a.bots[i]=nil end
    if rule.cars==2 then
        local lead=a.bots[1]
        lead.progress,lead.lane=8,-3
        lead.p=c.sample(8) lead.p.z=-3
        lead.duel=true
    end
    a.rank=mode==7 and 1 or rule.cars
    for i,b in ipairs(a.bots) do
        b.compound=a.wet>.5 and 3 or b.duel and 1 or i%2+1
        b.stall=48+8.5*(i-1)
        b.wear=0
        -- Alternate the two GP stints. The short-fuel car must combine fuel
        -- with the first change, while hard-tyre runners can stay out.
        b.fuel=mode==1 and i==3 and 1.32 or a.fuelLimit
    end
end
function W.tune(a,s)
    if a.drill or not (a.rules or a.practice) then return end
    local l=a.practice and {0,0,0,0,0,0} or a.profile.level
    local mismatch=a.tyre==3 and (1-a.wet)*.18 or (a.tyre==3 and 0 or a.wet*.48)
    local worn=clamp((a.wear-.28)/.72,0,1)
    local tired=worn^.85
    local compound=a.tyre==1 and 1 or a.tyre==2 and 1.10 or .998
    s.power=compound*(1-.76*tired)*(a.draft and 1.2 or 1)*(1+.022*l[1]+.016*(a.fuelLimit-a.fuel))
        *(1-.48*a.damage)*(1-.82*mismatch)
    s.handling=(a.tyre==2 and 1.055 or 1)*(1+.012*l[3])*(1-.49*tired)*(1-.32*a.damage)*(1-mismatch)
    s.topFactor=(1-.69*tired)*(1+.009*l[2])*(1-.38*a.damage)*(1-.85*mismatch)
    s.brakeScale=(1+l[4]*.028)*(1-.35*tired)*(1-.22*mismatch)
    if a.fuel<=0 then s.topFactor,s.power=.22,.29 end
end
function W.conditions(a,c,s,dt,travel)
    if a.drill or not (a.rules or a.practice) then return end
    local pct=a.practice and (a.progress/c.length)%1 or a.progress/c.length
    local rain=a.forecast==3 or (a.forecast==2 and pct/(a.practice and 1 or a.laps)>.29 and pct/(a.practice and 1 or a.laps)<.78)
    a.wet=clamp(a.wet+(rain and .125 or -.083)*dt,0,1)
    if a.pitRun or (a.recovery or 0)>0 then return end
    local ratio=travel/c.length
    if not a.practice then
        a.fuel=max(0,a.fuel-ratio*(.94+(s.firing and .38 or 0))*(a.profile.perk==2 and .86 or 1))
    end
    local wear=({.24,.43,.26+.23*(1-a.wet)})[a.tyre]
    a.wear=min(1,a.wear+ratio*wear*(1-.037*(a.practice and 0 or a.profile.level[5]))*
        (1+(s.firing and .13 or 0)+.6*(s.offroad or 0)))
    if s.impact and a.hit~=s.impact then
        a.hit=s.impact
        a.damage=min(1,a.damage+s.impact.strength*(a.profile.perk==3 and .115 or .195))
    end
end
-- One excursion is latched until sustained contact. Invalid lap timing is owned by Circuit.
function W.penalty(strikes)
    return 3*math.floor(strikes/3)
end
function W.limits(a,contact,dt)
    if not a.rules or a.drill or a.practice or a.finished then return end
    if contact then
        a.cleanTime=a.cleanTime+dt
        if a.cleanTime>=.35 then a.outside=false end
        return
    end
    a.cleanTime=0
    if a.outside then return end
    a.outside=true
    a.strikes=a.strikes+1
    a.timePenalty=W.penalty(a.strikes)
    local stage=a.strikes%3
    a.notice=stage==0 and string.format("LIMITS   +3s   /   TOTAL +%ds",a.timePenalty)
        or stage==2 and "FINAL WARNING   /   NEXT +3s" or "TRACK LIMITS   /   WARNING 1 OF 2"
    a.noticeEnd=a.elapsed+2.6
end
function W.boxTime(a,plan)
    local duration=2.45-.12*a.profile.level[6]+(plan.fill and (a.fuelLimit-a.fuel)*.42 or 0)
        +(plan.repair and 2.25*a.damage or 0)
    if a.profile.perk==1 then duration=duration*.86 end
    return duration
end
function W.advice(a,c,lap)
    local remaining=a.practice and 1 or max(0,a.laps-a.progress/c.length)
    local toLine=1-(a.progress/c.length)%1
    local nextLaps=a.practice and 1 or max(0,a.laps-lap.lap)
    local forecast=a.forecast==2 and (a.practice or (lap.lap+.4)/a.laps<.78)
    local wet=a.forecast==3 or forecast or (a.wet>.55 and a.forecast~=2)
    local tyre=wet and 3 or nextLaps<=1 and 2 or 1
    local fill=not a.practice and a.fuel<remaining*(a.profile.perk==2 and .89 or 1.04)+.08
    local repair=a.damage>=.14
    local wearRate=({.24,.43,.26+.23*(1-a.wet)})[a.tyre]
    local worn=a.wear+wearRate*(toLine+min(1,nextLaps))>.63
    local urgent=fill and a.fuel<toLine+1.1
    local reason=urgent and "FUEL" or (wet~=(a.tyre==3)) and "WEATHER"
        or repair and "DAMAGE" or worn and "WEAR" or nil
    if nextLaps==0 then reason=nil end
    return {tyre=tyre,fill=fill,repair=repair,reason=reason}
end
function W.signal(a,phase,count)
    if phase=="lights" then return clamp(6-math.ceil(count*5/(a.mode==7 and 5 or 3)),1,5) end
    return phase=="race" and a.elapsed<.60 and 6 or 0
end
local function canEnter(a,lap)
    return not a.drill and (a.rules or a.practice) and not a.pitRun and
        a.servicedLap~=lap.lap and (a.practice or lap.lap<a.laps) and lap.index>=lap.gateCount-4
end
function W.pitTrackContact(a,lap,p,s)
    -- The marked entry is legal before the automatic service takes over.
    return a.pitRun~=nil or (canEnter(a,lap) and p.X>=-135 and p.X<=-90 and
        p.Z>=7.5 and p.Z<=13.85 and math.cos(s.heading)>=.65 and not s.reversing)
end
function W.enter(a,lap,p,s)
    if not canEnter(a,lap) then return false end
    -- Capture only once the car's centre is fully in the marked entry lane.
    -- The upstream divider begins at -86m; the autopilot aligns before it.
    if lap.index<lap.gateCount-4 or p.X< -125 or p.X> -90 or p.Z<10.0 or p.Z>13.0 or math.cos(s.heading)<.65 or s.reversing then return false end
    local v0=max(0,s.speed)
    local distance=-39-p.X
    local limit=18
    local rampDist=min(distance*.30,max(2,abs(v0*v0-limit*limit)/36))
    local rampTime=2*rampDist/(v0+limit)
    local stopDist=10
    local cruiseDist=distance-rampDist-stopDist
    local cruiseTime=cruiseDist/limit
    local stopTime=2*stopDist/limit
    local entry=rampTime+cruiseTime+stopTime
    local plan=a.service
    local duration=W.boxTime(a,plan)
    a.pitRun={x=p.X,z=p.Z,speed=v0,entry=entry,box=duration,
        v0=v0,rampDist=rampDist,rampTime=rampTime,cruiseDist=cruiseDist,cruiseTime=cruiseTime,stopDist=stopDist,stopTime=stopTime,
        exit=4.4,t=0,phase="IN",tyre=plan.tyre,fill=plan.fill,repair=plan.repair}
    a.servicedLap=lap.lap
    a.stops=a.stops+1
    a.ghost=true
    return true
end
function W.pitAction(a)
    local p=a.pitRun
    if not p or p.phase~="BOX" or p.tried then return end
    p.tried=true
    p.good=p.fraction>=.35 and p.fraction<=.68
    if p.good then p.box=p.box-.4 end
end
local function smooth(x) return x*x*(3-2*x) end
function W.service(a,dt)
    local p=a.pitRun
    p.t=p.t+dt
    local t=p.t
    local x,z,v,heading=-39,11.55,0,0
    local finished=false
    if t<p.entry then
        local travel
        if t<p.rampTime then
            local u=t/p.rampTime
            v=p.v0+(18-p.v0)*u
            travel=(p.v0+v)*.5*t
        elseif t<p.rampTime+p.cruiseTime then
            v=18
            travel=p.rampDist+18*(t-p.rampTime)
        else
            local rt=t-p.rampTime-p.cruiseTime
            v=18*max(0,1-rt/p.stopTime)
            travel=p.rampDist+p.cruiseDist+(18+v)*.5*rt
        end
        x=p.x+travel
        -- Align in the opening before the divider; stay within the lane.
        local alignment=p.z>=11.55 and 20 or min(16,max(5,-89-p.x))
        local r=clamp(travel/alignment,0,1)
        z=p.z+(11.55-p.z)*smooth(r)
        heading=math.atan2((11.55-p.z)*6*r*(1-r)/alignment,1)
    elseif t<p.entry+p.box then
        p.phase="BOX"
        p.fraction=(t-p.entry)/p.box
        a.pit=p.entry+p.box-t
    else
        if p.phase~="OUT" then
            a.tyre,a.hard,a.wear=p.tyre,p.tyre==1,0
            if p.fill then a.fuel=a.fuelLimit end
            if p.repair then a.damage=0 end
            p.phase="OUT"
            a.pit=0
        end
        local u=min(1,(t-p.entry-p.box)/p.exit)
        x=-39+61*u*u
        local merge=clamp((x+13)/35,0,1)
        z=11.55-5.85*smooth(merge)
        v=122*u/p.exit
        heading=math.atan2(-5.85*6*merge*(1-merge)*v/35,v)
        if u==1 then a.pitRun=nil finished=true end
    end
    return {x=x,z=z,dx=math.cos(heading),dz=math.sin(heading)},v,finished
end
function W.result(a,c,lap,crossed,dt)
    if not a.rules then return end
    if a.mode==5 then
        a.clock=a.clock-dt+(crossed and .82 or 0)
        if a.clock<=0 then a.failed="OUT OF TIME" a.finished=a.elapsed end
    elseif a.mode==2 and a.finished then
        if not a.records[1].valid then a.failed="TRACK LIMITS"
        elseif a.finished>a.target then a.failed="TARGET MISSED" end
    elseif a.mode==4 and a.cut<=2 then
        local order={{b=false,d=a.progress}}
        local front=a.progress
        for _,b in ipairs(a.bots) do
            if not b.out then
                order[#order+1]={b=b,d=b.progress}
                front=max(front,b.progress)
            end
        end
        if front>=a.cut*c.length then
            table.sort(order,function(x,y) return x.d>y.d end)
            for i=#order,#order-1,-1 do
                local b=order[i].b
                if b then b.out=true b.finish=a.elapsed-4 b.speed=0
                else a.failed="KNOCKED OUT" a.rank=i a.finished=a.elapsed end
            end
            a.cut=a.cut+1
            if not a.failed then a.field=a.field-2 end
        end
    end
end
return W
