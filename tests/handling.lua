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
