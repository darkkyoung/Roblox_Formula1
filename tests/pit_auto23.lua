local W=dofile("src/Weekend.lua")
local C=dofile("src/Circuit.lua")
local wall=dofile("src/WallField.lua").new(C)
local function session(mode,lapNo,x,z)
    local a={mode=mode,practice=mode==0,rules=mode~=0,servicedLap=0,stops=0,laps=mode==0 and 999 or 3,
        fuelLimit=3.28,fuel=1,wear=.85,damage=.6,profile={level={0,0,0,0,0,0},perk=1},
        service={tyre=2,fill=true,repair=true}}
    local lap={index=#C.gates-3,gateCount=#C.gates,lap=lapNo}
    return a,lap,{X=x,Z=z}
end
local count=0
for _,mode in ipairs({1,7}) do for _,hz in ipairs({30,60,120,144}) do
    for _,kmh in ipairs({0,40,100,150,220,318}) do
        for _,x in ipairs({-125,-115,-100,-90}) do
            for _,z in ipairs({10,11.55,13}) do
                local a,l,p=session(mode,1,x,z)
                local s={speed=kmh/3.6,heading=0}
                assert(W.enter(a,l,p,s))
                local pos,lastV=x,kmh/3.6
                local countBox=0
                for i=1,20*hz do
                    local q,v,done=W.service(a,1/hz)
                    assert(q.x>=pos-1e-6 and q.x<=22.001 and q.z>=5.69 and q.z<=13.001)
                    assert(v>=0 and v<90)
                    assert(wall:penetration(q.x,q.z,math.atan2(q.dz,q.dx))<.001,string.format("divider overlap %.3f %.3f",q.x,q.z))
                    if a.pitRun and a.pitRun.phase=="BOX" then countBox=countBox+1 assert(v==0) end
                    pos,lastV=q.x,v
                    if done then break end
                end
                assert(not a.pitRun and countBox>0 and a.stops==1 and a.wear==0 and a.damage==0 and a.fuel==a.fuelLimit and a.tyre==2)
                count=count+1
            end
        end
    end
end
end
for _,case in ipairs({{1,1,-126,11,0},{1,1,-89,11,0},{1,1,-115,6,0},{1,1,-115,14,0},
    {7,3,-115,11,0},{1,3,-115,11,0},{1,1,-115,11,math.pi}}) do
    local a,l,p=session(table.unpack(case,1,4))
    assert(not W.enter(a,l,p,{speed=30,heading=case[5]}))
end
print("PASS | automatic pit service without any wheel-gun input:",count,"runs; rejects main track, wrong way, final laps including live")
