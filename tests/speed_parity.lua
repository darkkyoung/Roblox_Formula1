-- Compare against the actual v1.6.1 module extracted by build.py.
local old=dofile(assert(arg[1]))
local new=dofile("src/Dynamics.lua")
local samples=0
local fields={"speed","gear","rpm","cap","boost","firing","load","gas","brake","yaw","heading","delta"}
local surfaces={"Asphalt","Kerb","Apron"}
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
            if brake>0 then gas=1 end -- compare positive drive and brakes; reverse is a new feature
            local boost=t%6<2.6
            local road=t<10 and "Asphalt" or surfaces[1+math.floor(t)%#surfaces]
            for _=1,n do
                local x,z=old.step(a,dt,gas,brake,turn,boost,road)
                x,z=old.wallMotion(a,x,z,dt)
                local bx,bz=new.step(b,dt,gas,brake,turn,boost,road)
                bx,bz=new.wallMotion(b,bx,bz,dt)
                assert(x==bx and z==bz and not b.crash)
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
print("PASS | v1.6.1 non-contact speed, corner load, transmission and boost identical on matched inputs and surfaces",samples,"steps")
