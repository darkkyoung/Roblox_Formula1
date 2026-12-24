-- Regression windows from a 60 Hz input overlay. The clip uses integer mph.
-- Replay keys only, without the track, a target speed or race assists.
local D=dofile("src/Dynamics.lua")
local mph=.44704
local function run(start,events)
    local state=D.new()
    state.speed=start*mph
    local angle=0
    for _,e in ipairs(events) do
        for i=1,e[1]*2 do
            D.step(state,1/120,e[2],e[3],e[4],false,"Asphalt")
            angle=angle+math.deg(state.yaw)/120
        end
    end
    return state.speed/mph,angle
end
local function check(name,start,events,expected,tolerance,rotation)
    local finish,angle=run(start,events)
    assert(math.abs(finish-expected)<=tolerance,name)
    if rotation then assert(math.abs(angle-rotation)<8,name) end
    print(string.format("%s | %.1f mph, %.1f deg",name,finish,angle))
end
-- Entries are frames, throttle, brake, turn. Map headings are approximate.
check("straight 20.00-25.00",130,{{300,1,0,0}},150,3)
check("right 26.80-29.87",94,{{43,1,0,1},{2,1,0,0},{52,1,0,1},
    {13,0,0,1},{74,1,0,1}},85,6,134)
check("corrections 30.63-33.87",92,{{8,1,0,1},{27,1,0,0},{17,1,0,1},
    {20,1,0,0},{18,1,0,1},{4,1,0,0},{18,1,0,1},{9,1,0,0},{14,1,0,1},
    {13,1,0,0},{7,1,0,1},{9,1,0,0},{6,1,0,1},{16,1,0,0},{8,1,0,1}},127,5,48)
check("brake 43.62-43.73",119,{{7,0,1,1}},114,2)
check("lift 196.88-198.08",88,{{72,0,0,-1}},68,4)
for _,speed in ipairs({120,160,200,240}) do
    local v=speed/3.6/mph
    local _,tap=run(v,{{6,1,0,1}})
    local _,hold=run(v,{{60,1,0,1}})
    local _,reverse=run(v,{{6,1,0,-1}})
    assert(tap>0 and tap<hold*.085 and math.abs(tap+reverse)<1e-7)
    local s=D.new()
    s.speed=v*mph
    for i=1,120 do D.step(s,1/120,1,0,-1,false,"Asphalt") end
    local prev=s.heading
    D.step(s,1/120,1,0,0,false,"Asphalt")
    assert(s.yaw==0 and s.heading==prev and s.brake==0)
    D.step(s,1/120,1,0,1,false,"Asphalt")
    assert(s.yaw>0 and s.press<=1/120)
end
print("PASS | handling windows, tap, hold, mirrored input, release and reversal")

-- Isolate the command response from the separate speed curve.
for _,kph in ipairs({120,160,200,240}) do
    local s=D.new()
    local function pulse(dir,ticks)
        local angle=0
        for _=1,ticks do
            s.speed=kph/3.6
            D.step(s,1/120,1,0,dir,false,"Asphalt")
            angle=angle+math.deg(s.yaw)/120
        end
        return angle
    end
    local first=pulse(1,12)
    for _=1,2 do
        assert(pulse(0,6)==0)
        assert(math.abs(pulse(1,12)-first)<.001)
    end
    assert(math.abs(pulse(-1,12)+first)<.001)
    print(string.format("%d km/h | three 100 ms taps at 50 ms gaps: %.2f deg each, mirrored reversal",kph,first))
end

-- At fixed total steering time, momentary key-up must not bypass corner drag.
local shortest,longest=math.huge,0
for _,n in ipairs({1,2,3,4,6,8,12}) do
    local s=D.new()
    s.speed=200/3.6
    for _=1,n do
        for i=1,240/n do
            D.step(s,1/120,1,0,i<=216/n and 1 or 0,false,"Asphalt")
            assert(s.brake==0)
        end
    end
    local kph=s.speed*3.6
    assert(kph>165 and kph<183 and math.deg(s.heading)>48)
    shortest,longest=math.min(shortest,kph),math.max(longest,kph)
    print(string.format("200 km/h | 1.8 s in %2d presses: %.2f km/h, %.2f deg",n,kph,math.deg(s.heading)))
end
assert(longest-shortest<4)

local function switch(gap,dir)
    local s=D.new()
    local function input(key,frames)
        local angle=0
        for i=1,frames do
            s.speed=160/3.6
            D.step(s,1/120,1,0,key,false,"Asphalt")
            angle=angle+s.yaw/120
        end
        return math.deg(angle)
    end
    input(1,36)
    assert(input(0,gap)==0)
    return math.abs(input(dir,12))
end
local fresh=switch(12,-1)
assert(switch(0,-1)>fresh and switch(6,-1)>fresh)
assert(math.abs(switch(6,1)-fresh)<.001)
print(string.format("PASS | 160 km/h, 100 ms reversal %.3f vs fresh %.3f deg",switch(6,-1),fresh))
