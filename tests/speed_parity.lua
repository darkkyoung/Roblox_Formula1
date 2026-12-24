-- Compare against the actual v1.2.0 module extracted by build.py.
local old=dofile(assert(arg[1]))
local new=dofile("src/Dynamics.lua")
local samples=0
local fields={"speed","gear","rpm","cap","boost","firing","load","gas","brake"}
local surfaces={"Asphalt","Kerb","Apron","Grass","Gravel"}
for _,hz in ipairs({30,60,120,144}) do
    local n=math.ceil(120/hz)
    local dt=1/(hz*n)
    for _,start in ipairs({0,60,110,160,200,240,300,348}) do
        local a,b=old.new(),new.new()
        a.speed=start/3.6 b.speed=a.speed
        for frame=1,20*hz do
            local t=(frame-1)/hz
            local turn=t<1 and 0 or t<3 and 1 or t<5 and -1 or
                ({1,0,-1,1,-1,0,0,1})[1+math.floor(t*10)%8]
            local gas=t%4<3 and 1 or 0
            local brake=(t%5>4.55 or (t>2 and t<2.5)) and 1 or 0
            local boost=t%6<2.6
            local road=t<10 and "Asphalt" or surfaces[1+math.floor(t)%5]
            for _=1,n do
                old.step(a,dt,gas,brake,turn,boost,road)
                new.step(b,dt,gas,brake,turn,boost,road)
                for _,field in ipairs(fields) do
                    assert(a[field]==b[field],string.format("%s differs at %d Hz, t=%.4f",field,hz,t))
                end
                if turn==0 then assert(a.yaw==0 and b.yaw==0) end
                if (t>1.2 and t<3) or (t>3.2 and t<5) then
                    assert(math.abs(a.yaw-b.yaw)<.0001)
                end
                samples=samples+1
            end
        end
    end
end
print("PASS | v1.2.0 speed, corner load, transmission and boost identical on matched inputs and surfaces",samples,"steps")
for _,speed in ipairs({120,160,200,240}) do
    for _,ticks in ipairs({6,12,120}) do
        local function angle(d)
            local s=d.new()
            for i=1,ticks do
                s.speed=speed/3.6
                d.step(s,1/120,1,0,1,false,"Asphalt")
            end
            return math.deg(s.heading),s.yaw
        end
        local first,rate=angle(old)
        local second,newRate=angle(new)
        if ticks==120 then
            assert(rate==newRate and second>first*.99)
        else
            assert(second>first and second<first*1.85)
        end
        print(string.format("%d km/h, %d ms | %.3f -> %.3f deg",speed,ticks*1000/120,first,second))
    end
end
