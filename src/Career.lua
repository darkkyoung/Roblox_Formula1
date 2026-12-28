-- Account-wide garage. Remote requests carry one action and one index;
-- all prices, rewards and progression live here and run on the server.
local C={}
C.parts={"ENGINE","GEARING","AERO","BRAKES","TYRES","PIT CREW"}
C.effects={"Power +2.2%","Top speed +0.9%","Steering +1.2%","Stopping force +2.8%","Wear -3.7%","Stop -0.12 s"}
C.perks={"Quick jacks  /  service -14%","Fuel map  /  burn -14%","Reinforced wing  /  less damage"}
C.licences={"ROOKIE","CLUB","NATIONAL","PRO","ELITE"}
C.thresholds={0,100,260,520,950}
C.paint={
    {"EMBER","F33819","511723"},{"GLACIER","F4F7F2","245D72"},
    {"OCEAN","018BC7","192458"},{"JADE","0CB691","08373B"},
    {"IRIS","9752EC","311960"},{"GOLD","FFB526","332019"}
}
C.finishes={{"VOLT","CBFF28","233722",350},{"LAGOON","32F0DB","05364B",500},{"NEBULA","BE78FF","301454",650}}
function C.style(p)
    local i=p.paint or 1
    return C.paint[i] or C.finishes[i-#C.paint] or C.paint[1]
end
function C.bestKey(route,mode)
    return route..(mode==7 and "-live3" or "-"..mode)
end
-- The nine contract bonuses are derived solely from server-held personal
-- bests. Repeating an already beaten target does not pay the bonus again.
local targets={{196,60,123},{173,53,108},{192,59,121}}
function C.target(route,mode) return targets[route][mode] end
function C.medals(p,route)
    local sum=0
    for mode,goal in ipairs(targets[route]) do
        if (p.best[route.."-"..mode] or math.huge)<=goal then sum=sum+1 end
    end
    return sum
end
function C.fresh()
    return {paint=1,coins=900,xp=0,level={0,0,0,0,0,0},perk=1,best={},cup={0,0,0},cups=0,revision=0}
end
function C.grade(p)
    for i=#C.thresholds,1,-1 do if p.xp>=C.thresholds[i] then return i end end
    return 1
end
function C.price(p,i) return 260+220*p.level[i] end
function C.act(p,cmd,i)
    if type(i)~="number" or i%1~=0 then return false,"INVALID" end
    if cmd=="finish" and C.finishes[i] then
        local item=C.finishes[i]
        local bit=2^(i-1)
        local owned=p.finishes or 0
        if math.floor(owned/bit)%2==0 then
            if p.coins<item[4] then return false,"INSUFFICIENT CREDITS" end
            p.coins=p.coins-item[4]
            p.finishes=owned+bit
        end
        p.paint=#C.paint+i
        return true,item[1].." EQUIPPED"
    elseif cmd=="paint" and i>0 and i<=math.min(#C.paint,C.grade(p)+1) then
        p.paint=i
        return true,C.paint[i][1].." PAINT"
    elseif cmd=="perk" and i>=1 and i<=3 then
        if C.grade(p)<i then return false,"NEEDS "..C.licences[i] end
        p.perk=i
        return true,"PERK EQUIPPED"
    elseif cmd=="part" and i>=1 and i<=6 then
        local lvl=p.level[i]
        if lvl>=5 then return false,"MAX LEVEL" end
        if lvl>=C.grade(p) then return false,"NEEDS "..C.licences[lvl+1] end
        local cost=C.price(p,i)
        if cost>p.coins then return false,"INSUFFICIENT CREDITS" end
        p.coins=p.coins-cost
        p.level[i]=lvl+1
        return true,C.parts[i].."  /  LV "..(lvl+1)
    end
    return false,"INVALID"
end
function C.reward(p,route,mode,elapsed,valid,liveLaps,weather)
    local par=({59.5,51,57.5})[route]
    local laps=({3,1,2,3,1,3,3})[mode]
    if mode==7 and liveLaps then laps=liveLaps end
    local lap=elapsed/laps
    local key=C.bestKey(route,mode)
    if mode==7 and (laps~=3 or (weather or 1)~=1) then key=route.."-custom-"..laps.."-"..(weather or 1) end
    local grade=C.grade(p)
    local target=C.target(route,mode)
    local contract=(mode~=7 or key==C.bestKey(route,mode)) and target and valid and elapsed<=target and (not p.best[key] or p.best[key]>target)
    local reward=math.floor(90+laps*60+math.max(0,par+6-lap)*6)
    local points=20+laps*9
    if valid and (not p.best[key] or elapsed<p.best[key]) then
        p.best[key]=elapsed reward=reward+60 points=points+12
    end
    local extra=""
    if contract then
        reward=reward+350 points=points+35
        extra="   CONTRACT"
    end
    if mode==6 then
        local score=lap<=par*.90 and 20 or lap<=par and 15 or lap<=par*1.12 and 12 or 7
        if not valid then score=math.min(7,score) end
        p.cup[route]=math.max(p.cup[route],score)
        local sum=p.cup[1]+p.cup[2]+p.cup[3]
        extra="   CUP "..sum.."/36"
        if sum>=36 and math.min(p.cup[1],p.cup[2],p.cup[3])>0 then
            p.cups=p.cups+1 p.cup={0,0,0}
            reward=reward+850 points=points+120 extra="   CUP WON"
        end
    end
    p.coins=p.coins+reward p.xp=p.xp+points
    if C.grade(p)>grade then extra=extra.."  "..C.licences[C.grade(p)] end
    return "+"..reward.." CR   +"..points.." XP"..extra
end
return C
