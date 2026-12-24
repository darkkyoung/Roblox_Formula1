local W=dofile("src/Weekend.lua")
local C=dofile("src/Circuit.lua")
local R=dofile("src/Race.lua")
local D=dofile("src/Dynamics.lua")
local Career=dofile("src/Career.lua")
local L=dofile("src/RacingLine.lua")
local function event(c,mode,profile)
    local data=dofile("src/LinePoints"..(c.id==1 and "" or c.id)..".lua")
    local guide=L.new(c,data,D)
    local race=R.new(c,false,true,true,guide)
    W.setup(race,c,{mode=mode,tyre=1,load=1,weather=2},profile or Career.fresh())
    return race,guide
end
for route=1,3 do
    local c=C.route(route)
    for mode=1,7 do
        local a,line=event(c,mode)
        assert(#a.bots==(mode==7 and 0 or W.events[mode].cars-1))
        if mode==6 then assert(a.forecast==route) end
        if mode==7 then assert(a.forecast==1 and a.tyre==1) end
        if mode==1 then
            local offset=0
            for i=0,math.floor(c.length*4) do
                local s=i/4
                local p,g=c.sample(s),line(s)
                local diff=math.abs((g.z-p.z)*p.dx-(g.x-p.x)*p.dz)
                offset=math.max(diff,offset)
                assert(g.limit>15 and g.limit<=D.boostMaxSpeed and diff<6.3)
            end
            print(string.format("PASS | %s %.2f m, %d ordered gates, guide max offset %.3f",c.title,c.length,#c.gates,offset))
        end
    end
    for _,hz in ipairs({30,60,120,144}) do
        local a=event(c,1)
        local lap=c.new()
        lap.running=true
        local s=D.new()
        local dt=1/hz
        local x,z=-115,10
        for i=#c.gates-5,#c.gates do if c.gates[i].x>=x then lap.index=i break end end
        assert(lap.index==#c.gates-3)
        s.speed=115/3.6
        assert(not W.enter(a,lap,{X=x,Z=z},s))
        s.speed=92/3.6
        a.damage,a.fuel,a.wear=.65,.57,.9
        assert(W.enter(a,lap,{X=x,Z=z},s))
        local clicked=false
        for n=1,15*hz do
            local pt,speed,ended=W.service(a,dt)
            assert(pt.x>=x-.0001 and pt.x<=-3.999 and pt.z<=11.1001 and pt.z>=5.699)
            c.advance(lap,dt,x,z,pt.x,pt.z,true)
            x,z=pt.x,pt.z
            if a.pitRun and a.pitRun.phase=="BOX" and not clicked and a.pitRun.fraction>.4 then
                local initial=a.pitRun.box
                W.pitAction(a) W.pitAction(a)
                assert(a.pitRun.good and math.abs(initial-a.pitRun.box-.4)<.0001)
                clicked=true
            end
            if ended then assert(speed>0) break end
        end
        assert(clicked and not a.pitRun and a.stops==1 and a.wear==0 and a.damage==0 and a.fuel==a.fuelLimit and a.tyre==3)
        assert(lap.index==#c.gates and lap.valid)
        local valid=c.advance(lap,.15,x,z,1,5.7,true)
        assert(valid and lap.lap==2 and lap.index==1)
        assert(not W.enter(a,lap,{X=-87,Z=11},s))
    end
    local a=event(c,1)
    local s=D.new()
    a.progress=c.length
    s.firing=true s.impact={strength=.8}
    for i=1,12 do W.conditions(a,c,s,1,c.length/12) end
    assert(a.wet==1 and a.wear>.19 and a.fuel<2.1 and math.abs(a.damage-.156)<.001)
    W.tune(a,s)
    local grip=s.handling
    a.tyre=3 W.tune(a,s) assert(s.handling>grip)
    a.fuel=0 W.tune(a,s) assert(s.topFactor==.22)
    local field=event(c,1)
    local stopped={}
    for k=1,60*250 do
        field.elapsed=k/60
        R.move(field,c,s,0,0,1/60,0,true)
        local finished=true
        for j,b in ipairs(field.bots) do
            if b.box then stopped[j]=true end
            if not b.finish then finished=false end
        end
        if finished then break end
    end
    assert(stopped[1] and stopped[3] and stopped[5])
    for j,b in ipairs(field.bots) do assert(b.finish and b.finish>0 and b.finish<245 and not b.box) end
end
local a=event(C,4)
a.progress=C.length+1
W.result(a,C,{},false,.1) assert(a.field==4 and not a.failed)
a.progress=C.length*2+1
W.result(a,C,{},false,.1) assert(a.field==2 and not a.failed)
a=event(C,4)
a.bots[1].progress=C.length+1
W.result(a,C,{},false,.1) assert(a.failed=="KNOCKED OUT")
a=event(C,5)
W.result(a,C,{},true,.82) assert(math.abs(a.clock-13.5)<.001)
W.result(a,C,{},false,13.6) assert(a.failed=="OUT OF TIME")
a=event(C,2)
a.finished=a.target+1 a.records[1]={valid=true}
W.result(a,C,{},false,.1) assert(a.failed=="TARGET MISSED")
a.records[1].valid=false W.result(a,C,{},false,.1) assert(a.failed=="TRACK LIMITS")
local p=Career.fresh()
assert(Career.act(p,"part",4) and p.coins==640)
assert(not Career.act(p,"part",4) and not Career.act(p,"part",0))
assert(not Career.act(p,"perk",2))
for route=1,3 do Career.reward(p,route,6,150,true) end
assert(p.cups==1 and p.cup[1]==0 and p.best["2-6"]==150)
assert(Career.act(p,"perk",2) and p.perk==2)
assert(Career.act(p,"part",4))
print("PASS | 3 routes x 7 grids, AI stops, rain, 12 pit sequences, lap validity, knockout, target, gate clock, licence and cup")
local custom=Career.fresh()
assert(Career.act(custom,"paint",2) and not Career.act(custom,"paint",3))
assert(Career.reward(custom,1,1,180,true):match("CONTRACT"))
assert(not Career.reward(custom,1,1,175,true):match("CONTRACT"))
assert(Career.medals(custom,1)==1 and Career.medals(custom,2)==0)
assert(Career.act(custom,"paint",3))
print("PASS | timed contracts, one-time bonuses, licence paint unlock")
