local W=dofile("src/Weekend.lua")
local C=dofile("src/Circuit.lua")
local R=dofile("src/Race.lua")
local D=dofile("src/Dynamics.lua")
local Traffic=dofile("src/Traffic.lua")
local Career=dofile("src/Career.lua")
local guide=dofile("src/RacingLine.lua").new(C,dofile("src/LinePoints.lua"),D)
local function event(mode,weather,practice)
    local a=R.new(C,practice,true,true,guide)
    W.setup(a,C,{mode=mode,tyre=1,load=1,weather=weather or 1},Career.fresh())
    return a
end
for _,hz in ipairs({30,60,120,144}) do
    local a=event(1)
    for i=1,6 do
        for j=1,hz do W.limits(a,false,1/hz) end
        for j=1,math.floor(hz*.24) do W.limits(a,true,1/hz) end
        W.limits(a,false,1/hz)
        assert(a.strikes==i and a.timePenalty==3*math.floor(i/3))
        for j=1,math.ceil(hz*.4) do W.limits(a,true,1/hz) end
    end
    local practice=event(1,1,true)
    W.limits(practice,false,.1)
    assert(practice.strikes==0)
    local lap={lap=1,index=#C.gates,gateCount=#C.gates}
    local pos,s={X=-120,Z=11.5},D.new()
    s.speed=50 s.heading=0
    W.limits(a,W.pitTrackContact(a,lap,pos,s),1/hz)
    assert(W.enter(a,lap,pos,s) and a.strikes==6 and a.timePenalty==6)
    assert(a.pitRun.box==W.boxTime(a,a.service))
end
for _,mode in ipairs({1,7}) do
    local a=event(mode)
    for i=1,5 do assert(W.signal(a,"lights",(6-i)*(mode==7 and 1 or .6)-.01)==i) end
    assert(W.signal(a,"race",0)==6)
    a.elapsed=.61
    assert(W.signal(a,"race",0)==0)
end
local a=event(1,2)
a.progress=.91*C.length a.fuel=.35 a.damage=.28
local tip=W.advice(a,C,{lap=1})
assert(tip.tyre==3 and tip.repair and tip.fill and tip.reason=="FUEL")
a.progress=1.9*C.length a.fuel=1.7 a.damage=0 a.tyre=3 a.wet=1
local dry=W.advice(a,C,{lap=2})
assert(dry.tyre==2 and not dry.fill and not dry.repair and dry.reason=="WEATHER")
assert(a.service.tyre==3 and a.service.fill)
print("PASS | 4 rates, off-track latch, penalties survive legal pit, practice, five lights and wet/dry service estimates")
local s=D.new()
s.heading=0 s.speed=53
local function move(a,x,z)
    a.progress=x
    a.decision=0
    R.move(a,C,s,x,z,1/60,1/60,false)
    a.elapsed=a.elapsed+1/60
end
a=event(3) a.elapsed=7
local b=a.bots[1]
b.progress=90 b.lane=0 b.speed=46
move(a,70,1)
assert(b.cover==a.player and b.coverLane>0)
local fixed=b.coverLane
move(a,71,-2)
assert(b.coverLane==fixed and b.cover==a.player)
move(a,90,-2)
assert(not b.cover)
move(a,72,-2)
assert(not b.cover,"second defensive move")
a=event(1) a.elapsed=8
b=a.bots[1]
b.progress=70 b.lane=0 b.speed=55
a.bots[2].progress=71 a.bots[2].lane=3.04 a.bots[2].speed=55
s.speed=40
move(a,87,0)
assert(b.pass==a.player and b.passSide==-1,"occupied side")
print("PASS | one defensive move, no weaving, release on overlap and pass around occupied lane")
for _,mode in ipairs({1,3}) do
    a=event(mode)
    a.finished=140 a.elapsed=140 a.timePenalty=3
    for i,bot in ipairs(a.bots) do
        bot.progress=C.length*a.laps-(i==1 and 38 or i*100)
        bot.speed=48 bot.lane=0 bot.p=C.sample(bot.progress)
    end
    for k=1,120 do
        R.classify(a,C,s,Traffic.resolve,D)
        if a.final then break end
    end
    assert(a.finished==140 and a.adjustedTime==143 and a.rank==2 and a.final[2].you)
    assert(a.final[1].time>140 and a.final[1].time<143)
    assert(#a.final>=math.min(a.field,3))
end
print("PASS | GP and duel podium by adjusted time, raw time preserved")

-- Commit to the box with different fuel, wear and forecast states.
for _,weather in ipairs({1,2,3}) do
    a=event(1,weather)
    a.elapsed=44
    for i,bot in ipairs(a.bots) do
        bot.progress=C.length-168-i*9
        bot.wear=bot.compound==2 and .37 or .18
        bot.speed=44
        bot.fuel=bot.fuel-.9
    end
    R.move(a,C,s,0,0,1/60,1/60,true)
    assert(a.bots[3].refill and a.bots[3].strategy=="fuel")
    if weather==2 then
        assert(a.bots[2].nextTyre==3 and a.bots[2].strategy=="weather")
    else
        assert(not a.bots[2].service)
    end
    if weather==1 then assert(a.bots[1].service and a.bots[1].nextTyre==1) end
end
print("PASS | AI fuel stop, slick to wet, worn soft to hard, healthy hard/wet stay out")
