-- Progression, global room transfers and non-contact Grand Prix.
local players=game:GetService("Players")
players.CharacterAutoLoads=false
workspace.Gravity=9.81/.28
if not players.PlayerAdded then return end
local rs=game:GetService("ReplicatedStorage")
local pack=rs:WaitForChild("DrivingLab")
local Career=require(pack:WaitForChild("Career"))
local C=require(pack:WaitForChild("Circuit"))
local W=require(pack:WaitForChild("Weekend"))
local tracks={C,C.route(2),C.route(3)}
local db
pcall(function() db=game:GetService("DataStoreService"):GetDataStore("BreakwaterGarage02") end)
local users,waiting,matches={},{},{}
local remote=Instance.new("RemoteEvent")
remote.Name="Tour"
local now=function() return workspace:GetServerTimeNow() end
local function offer(p,s)
    if s.hello and s.ready and s.invited then
        remote:FireClient(p,"invite","FRIEND",s.invited,now()+120,s.invitedRoom)
        s.invited=nil
    end
end
local function notify(p,s,msg)
    if p.Parent then remote:FireClient(p,"profile",s.data,s.store and "CLOUD" or "SESSION",msg) end
end
local handle,cloud
local function join(p)
    if users[p] then return end
    local s={data=Career.fresh(),last=0,tokens=50,time=now()}
    users[p]=s
    pcall(function()
        local data=p:GetJoinData().LaunchData or ""
        local job,id,route=data:match("^GP26/([^/]*)/(%d+)/([123])$")
        if job and job==(game.JobId or "") then s.invitedRoom=tonumber(id) s.invited=tonumber(route) end
    end)
    local ok,result=pcall(function() return db:GetAsync("u"..p.UserId) end)
    if users[p]~=s then return end
    if ok and type(result)=="table" and result.level and result.cup then s.data=result end
    s.store=ok and (not result or result==s.data)
    s.ready=true
    offer(p,s)
    notify(p,s)
    if cloud then cloud.boot(p,s) end
    if s.pending then
        local request=s.pending
        s.pending=nil
        handle(p,"begin",request[1],request[2])
        if s.session and not s.session.match then
            local r=s.session
            r.start=request[3]+3 r.last=r.start r.time=r.start
            for _,gate in ipairs(request.gates) do handle(p,"gate",gate[1],gate[2],gate[3],gate[4],gate[5]) end
        end
    end
end
local function save(p,s)
    if not s.ready or not s.store or not s.dirty or s.busy then return end
    s.busy=true
    local copy=table.clone(s.data)
    copy.level=table.clone(copy.level)
    copy.best=table.clone(copy.best)
    copy.cup=table.clone(copy.cup)
    local rev=s.data.revision
    copy.revision=rev+1
    s.dirty=false
    local ok,updated=pcall(function()
        return db:UpdateAsync("u"..p.UserId,function(old)
            if old and old.revision~=rev then return nil end
            return copy
        end)
    end)
    if ok and updated then s.data.revision=updated.revision
    elseif ok then s.store=false notify(p,s,"SAVE CONFLICT")
    else s.dirty=true notify(p,s,"SAVE DELAYED") end
    s.busy=false
end
local function persist(p,s)
    local untilTime=now()+12
    repeat
        save(p,s)
        if not s.store or not (s.dirty or s.busy) then break end
        task.wait(.45)
    until now()>untilTime
end
local function broadcast(m,cmd,...)
    for _,p in ipairs(m.list) do if p.Parent and users[p] and users[p].session and users[p].session.match==m then
        remote:FireClient(p,cmd,...)
    end end
end
-- A later clean finisher can still beat a penalised car. Publish only places
-- that can no longer be overtaken, or flush immediately when the field is done.
local function classify(m,force)
    table.sort(m.pending,function(a,b)
        if a.time==b.time then return a.order<b.order end
        return a.time<b.time
    end)
    while m.pending[1] and (force or m.remaining==0 or m.pending[1].time<=now()-m.start) do
        local row=table.remove(m.pending,1)
        m.places=m.places+1
        m.classified[m.places]=row
        broadcast(m,"place",row.id,m.places,row.time)
    end
end
local Stewards=require(pack:WaitForChild("Stewards"))
local Surface=require(pack:WaitForChild("SurfaceField"))
local Dynamics=require(pack:WaitForChild("Dynamics"))
local fields,boards,cache={},{},{}
for i,c in ipairs(tracks) do
    fields[i]=Stewards.build(c,Surface,Dynamics)
    pcall(function() boards[i]=game:GetService("DataStoreService"):GetOrderedDataStore("BreakwaterLive3_"..i) end)
end
local function bestList(p,route)
    local rows={}
    for other,s in pairs(users) do
        local time=s.data.best[Career.bestKey(route,7)]
        if time then table.insert(rows,{name=other.DisplayName,time=time}) end
    end
    table.sort(rows,function(a,b) return a.time<b.time end)
    remote:FireClient(p,"board",route,rows,"SERVER")
    if not boards[route] then return end
    local state=cache[route]
    if state and state.untilTime>now() then
        if state.rows then remote:FireClient(p,"board",route,state.rows,"GLOBAL") end
        return
    end
    state={untilTime=now()+30}
    cache[route]=state
    task.spawn(function()
        local ok,page=pcall(function() return boards[route]:GetSortedAsync(true,6):GetCurrentPage() end)
        if not ok then return end
        local results={}
        for _,item in ipairs(page) do
            local found,name=pcall(function() return players:GetNameFromUserIdAsync(tonumber(item.key)) end)
            table.insert(results,{name=found and name or "DRIVER",time=item.value/1000})
        end
        state.rows=results
        if users[p] then remote:FireClient(p,"board",route,results,"GLOBAL") end
    end)
end
local function publish(p,route,time)
    if not boards[route] or p.UserId<=0 then return end
    local key=tostring(p.UserId)
    task.spawn(function()
        local ms=math.floor(time*1000+.5)
        local ok=pcall(function()
            boards[route]:UpdateAsync(key,function(old) return math.min(old or ms,ms) end)
        end)
        if ok then cache[route]=nil end
    end)
end
local function ticket(route,mode,start)
    return {track=tracks[route],route=route,mode=mode,index=1,steps=0,start=start,last=start,
        time=start,lastX=0,lastZ=0,valid=true,laps=W.events[mode].laps,
        limits={rules=true,elapsed=0,strikes=0,timePenalty=0,cleanTime=0}}
end
local Race=require(pack:WaitForChild("Race"))
local Line=require(pack:WaitForChild("RacingLine"))
local lines={}
for i,c in ipairs(tracks) do
    lines[i]=Line.new(c,require(pack:WaitForChild(i==1 and "LinePoints" or "LinePoints"..i)),Dynamics)
end
local raceID,rooms=0
local function launch(q)
    raceID=raceID+1
    local start=now()+5
    local m={list=table.clone(q.list),room=q,start=start,remaining=#q.list,places=0,pending={},key=raceID,nextOrder=0}
    matches[m]=true q.match=m m.classified={} m.away={}
    local entries=rooms.snapshot(q)
    for i,p in ipairs(m.list) do
        local r=ticket(q.route,7,start)
        r.match=m r.slot=i r.laps=q.laps
        r.lastX,r.lastZ=Stewards.grid(i)
        entries[i].x,entries[i].z=r.lastX,r.lastZ
        users[p].session=r
    end
    if q.ai and #entries<6 then
        local c=tracks[q.route]
        local sim=Race.new(c,false,true,true,lines[q.route])
        W.setup(sim,c,{mode=1,weather=q.weather,tyre=1,load=1},Career.fresh())
        sim.laps=q.laps
        m.sim,m.course=sim,c
        for i=6-#entries+1,5 do sim.bots[i]=nil end
        for i,b in ipairs(sim.bots) do
            local slot=#entries+1
            b.progress,b.lane=Stewards.grid(slot)
            b.p=Race.offset(c,b.progress,b.lane)
            b.id,b.slot=-1000000-i,slot
            b.fuel=q.laps+.28
            entries[slot]={id=b.id,name="AI "..b.spec.name,paint=(i+1)%6+1,x=b.progress,z=b.lane}
            m.remaining=m.remaining+1
        end
    end
    m.grid=entries
    broadcast(m,"start",start,entries,m.key)
end
local Rooms=require(pack:WaitForChild("Rooms"))
local function sync(q) if cloud then cloud.sync(q) end end
rooms=Rooms.new(users,waiting,remote,now,function(q)
    if cloud then cloud.start(q,launch) else launch(q) end
end,sync)
local function reopen(m)
    if not matches[m] then return end
    matches[m]=nil
    local q=m.room
    q.match=nil q.ready={}
    for _,p in ipairs(q.list) do
        local u=users[p]
        if u and u.session and u.session.match==m then u.session=nil end
    end
    rooms.refresh(q)
    sync(q)
end
local function endCheck(m)
    if m.remaining>0 or m.closing then return end
    classify(m,true)
    m.closing=now()+8
    broadcast(m,"results",m.closing)
    task.delay(8,function() reopen(m) end)
end
local function leave(p,s,lost)
    local q=waiting[p]
    rooms.remove(p)
    local hold=cloud and lost and q and #q.list>0 and not (s.session and s.session.complete)
    if cloud and q then task.spawn(cloud.depart,p,q,hold==true) end
    local r=s.session
    s.session=nil
    if not r or not r.match then return end
    local m=r.match
    if #m.room.list==0 then matches[m]=nil return end
    if r.complete then return end
    if hold and not m.closing then
        m.away[p.UserId]=r
        task.delay(60,function()
            if matches[m] and not m.closing and m.away[p.UserId]==r then
                m.away[p.UserId]=nil
                m.remaining=m.remaining-1
                broadcast(m,"left",p.UserId)
                classify(m)
                endCheck(m)
            end
        end)
        return
    end
    m.remaining=m.remaining-1
    if now()<m.start and m.remaining<2 then
        broadcast(m,"aborted")
        reopen(m)
        return
    end
    broadcast(m,"left",p.UserId)
    classify(m)
    endCheck(m)
end
-- The match clock and last accepted gate belong to the destination server.
-- A reconnect restores the same ticket, never a new result or lap credit.
local function restore(p,u,q)
    local m=q and q.match
    local r=m and m.away[p.UserId]
    if not r or m.closing or r.complete then return end
    m.away[p.UserId]=nil
    m.list[r.slot]=p
    u.session=r
    r.valid=false
    local c=r.track
    local pt=c.sample(c.length*r.steps/#c.gates)
    r.lastX,r.lastZ,r.time=pt.x,pt.z,math.max(m.start,now())
    r.last=r.time r.credit=20
    local driver=m.grid[r.slot]
    driver.x,driver.z,driver.dx,driver.dz=pt.x,pt.z,pt.dx,pt.dz
    local recovery={steps=r.steps,completed=r.completed or {},strikes=r.strikes or 0,car=r.car,
        lastLap=r.lastLap or m.start}
    return function()
        remote:FireClient(p,"start",m.start,m.grid,m.key,recovery)
        for i,row in ipairs(m.classified) do remote:FireClient(p,"place",row.id,i,row.time) end
        for i,prior in ipairs(m.list) do
            local other=users[prior] and users[prior].session
            if not other or other.match~=m then
                if not m.away[prior.UserId] then remote:FireClient(p,"left",prior.UserId) end
            elseif other.complete then remote:FireClient(p,"flag",prior.UserId) end
        end
    end
end
cloud=require(pack:WaitForChild("GlobalRooms")).new(require(pack:WaitForChild("Directory")),
    Rooms.titles,users,waiting,remote,persist,rooms.admit,restore)
local function positions(m,t)
    if t<m.nextOrder then return end
    m.nextOrder=t+.16
    local rows={}
    for _,who in ipairs(m.list) do
        local r=users[who] and users[who].session
        if r and r.match==m then
            table.insert(rows,{id=who.UserId,d=r.complete and r.track.length*r.laps or Stewards.distance(r),slot=r.slot})
        end
    end
    if m.sim then
        for _,b in ipairs(m.sim.bots) do
            table.insert(rows,{id=b.id,d=math.min(m.course.length*m.sim.laps,b.progress),slot=b.slot})
        end
    end
    table.sort(rows,function(a,b)
        if a.d==b.d then return a.slot<b.slot end
        return a.d>b.d
    end)
    broadcast(m,"order",rows)
end
local function finite(x) return type(x)=="number" and x==x and math.abs(x)<10000 end
local function validRoute(route) return finite(route) and tracks[route] end
handle=function(p,cmd,i,x,z,angle,v,token,delta,flags)
    local u=users[p]
    if not u then return end
    local t=now()
    if cmd=="hello" then u.hello=true offer(p,u) end
    if cmd=="boot" and cloud then u.boot=true cloud.boot(p,u) return end
    if not u.ready then
        if cloud and cloud.reserved then return end
        if cmd=="begin" and validRoute(i) and finite(x) and x~=7 and W.available(x) then u.pending={i,x,t,gates={}}
        elseif cmd=="cancel" then u.pending=nil
        elseif cmd=="gate" and u.pending and #u.pending.gates<20 and finite(i) and finite(x) and finite(z) then
            table.insert(u.pending.gates,{i,x,z,angle==true,v})
        end
        return
    end
    u.tokens=math.min(50,u.tokens+(t-u.time)*30)
    u.time=t
    if u.tokens<1 then return end
    u.tokens=u.tokens-1
    local r=u.session
    if cloud and cloud.command(p,u,cmd,i,x,z,angle,v,token) then return end
    if cmd=="hello" then notify(p,u)
    elseif cmd=="cancel" then leave(p,u)
    elseif cmd=="returnRoom" and r and r.match and r.match.closing then
        -- Unanimous votes skip the remaining results countdown.
        local m=r.match
        if not r.returned then
            r.returned=true
            remote:FireClient(p,"returning")
        end
        for _,other in ipairs(m.room.list) do if not users[other].session.returned then return end end
        reopen(m)
    elseif cmd=="verify" and r and r.match and i==r.match.key and not r.complete then
        if cloud then
            r.complete=true
            r.match.remaining=r.match.remaining-1
            broadcast(r.match,"left",p.UserId)
            endCheck(r.match)
        else leave(p,u) end
        remote:FireClient(p,"unclassified")

    elseif cmd=="roster" and t>=(u.nextRoster or 0) then
        u.nextRoster=t+.35 rooms.roster(p)
    elseif cmd=="board" and validRoute(i) and t>=(u.nextBoard or 0) then
        u.nextBoard=t+.4 bestList(p,i)
    elseif cmd=="create" or cmd=="quick" or cmd=="joinRoom" or cmd=="ready" or cmd=="setting"
        or cmd=="launch" or cmd=="challenge" then
        rooms.command(p,cmd,i,x,z,angle,v,token)
    elseif cmd=="part" or cmd=="perk" or cmd=="paint" or cmd=="finish" then
        if waiting[p] or r and not r.complete then return end
        local ok,msg=Career.act(u.data,cmd,i)
        if ok then u.dirty=true end
        notify(p,u,msg)
    elseif cmd=="begin" and validRoute(i) and finite(x) and W.available(x) then
        if x==7 or waiting[p] then return end
        leave(p,u)
        u.session=ticket(i,x,t+3)
    elseif r and not r.match and not r.complete and cmd=="pause" and not r.paused then
        r.paused=t
    elseif r and not r.match and cmd=="resume" and r.paused then
        r.start=r.start+t-r.paused r.paused=nil
    elseif r and not r.complete and not r.paused and t>=r.start-(r.match and 0 or .35) then
        if r.match and token~=r.match.key then return end
        if cmd=="pose" and r.match and t>=r.time+.035 and finite(x) and finite(z) and finite(angle) and finite(v) then
            local dx,dz=x-r.lastX,z-r.lastZ
            local dt=t-r.time
            if dx*dx+dz*dz>(104*dt+6)^2 or math.abs(v)>103 then return end
            local steer=finite(delta) and math.clamp(delta,-.7,.7) or 0
            r.lastX,r.lastZ,r.time=x,z,t
            local l=r.limits
            l.elapsed=t-r.start
            local contact=fields[r.route](r,x,z,angle,steer)
            W.limits(l,contact,math.min(.13,dt))
            if not contact then r.valid=false end
            broadcast(r.match,"pose",p.UserId,x,z,angle,v,r.steps,t,steer,finite(flags) and flags or 0)
            positions(r.match,t)
        elseif cmd=="gate" and i==r.index and finite(x) and finite(z) then
            local gate=r.track.gates[i]
            local count=#r.track.gates
            local span=r.track.length/count
            local elapsed=t-r.start
            if (x-gate.x)^2+(z-gate.z)^2>27^2 or (r.steps+1)*span>elapsed*105+32 then return end
            if r.match then
                local along=(x-gate.x)*gate.dx+(z-gate.z)*gate.dz
                local across=(z-gate.z)*gate.dx-(x-gate.x)*gate.dz
                if along<-.5 or along>13 or math.abs(across)>15 or r.time==r.start
                    or (r.lastX-x)^2+(r.lastZ-z)^2>math.min(90,23+107*(t-r.time))^2 then return end
            end
            if r.match then
                -- Check sustained gate pace independently of the start clock.
                -- A short burst allowance absorbs coalesced RemoteEvents.
                local available=math.min(span*2.5,(r.credit or 20)+105*(t-r.last))
                if available<span then return end
                r.credit=available-span
                r.last=t
            end
            r.index=i%count+1 r.steps=r.steps+1
            if r.match then
                if i==count then
                    r.completed=r.completed or {}
                    table.insert(r.completed,t-(r.lastLap or r.start))
                    r.lastLap=t
                end
                if type(delta)=="table" and finite(delta.fuel) and finite(delta.wear) and
                    finite(delta.damage) and finite(delta.tyre) and finite(delta.boost) and finite(delta.wet) then
                    r.car={fuel=math.clamp(delta.fuel,0,r.laps+.28),wear=math.clamp(delta.wear,0,1),
                        damage=math.clamp(delta.damage,0,1),tyre=math.clamp(math.floor(delta.tyre),1,3),
                        boost=i==count and Dynamics.boostSeconds or math.clamp(delta.boost,0,Dynamics.boostSeconds),
                        wet=math.clamp(delta.wet,0,1)}
                end
            end
            if finite(v) and v%1==0 and v>(r.strikes or 0) and v<=elapsed/.35+1 then r.strikes=v end
            if r.match then
                r.strikes=math.max(r.strikes or 0,r.limits.strikes)
                if r.strikes>0 then remote:FireClient(p,"limits",r.strikes) end
            end
            r.valid=r.valid and angle==true and (r.strikes or 0)==0
            if r.steps==count*r.laps then
                r.complete=true
                local penalty=W.penalty(r.strikes or 0)
                elapsed=elapsed+penalty
                if r.match then
                    local m=r.match
                    m.remaining=m.remaining-1
                    table.insert(m.pending,{id=p.UserId,time=elapsed,order=r.slot})
                    broadcast(m,"flag",p.UserId)
                    classify(m)
                    if penalty>0 then task.delay(penalty+.01,function() classify(m) end) end
                    if r.valid and u.store and r.laps==3 and m.room.weather==1 then publish(p,r.route,elapsed) end
                    m.cutoff=m.cutoff or t+60
                    endCheck(m)
                end
                local msg=Career.reward(u.data,r.route,r.mode,elapsed,r.valid,r.laps,r.match and r.match.room.weather)
                u.dirty=true notify(p,u,msg)
                task.spawn(save,p,u)
            end
        end
    end
end
remote.OnServerEvent:Connect(handle)
players.PlayerAdded:Connect(join)
players.PlayerRemoving:Connect(function(p)
    local s=users[p]
    if s then leave(p,s,not s.travel) users[p]=nil persist(p,s) end
end)
remote.Parent=rs
for _,p in ipairs(players:GetPlayers()) do task.spawn(join,p) end
game:BindToClose(function()
    if cloud then cloud.shutdown() end
    local active=0
    for p,s in pairs(users) do
        active=active+1
        task.spawn(function() persist(p,s) active=active-1 end)
    end
    while active>0 do task.wait(.1) end
end)
task.spawn(function()
    while true do
        task.wait(12)
        for p,s in pairs(users) do task.spawn(save,p,s) end
    end
end)
-- One simulation per room. Only the server can submit AI times and standings.
local function updateRace(m,t)
    if m.closing or t<m.start then return end
    if t>math.min(m.start+420,m.cutoff or math.huge) then
        for _,driver in ipairs(m.list) do
            local u=users[driver]
            if u and u.session and u.session.match==m and not u.session.complete then
                u.session.complete=true
                broadcast(m,"left",driver.UserId)
            end
        end
        if m.sim then for _,b in ipairs(m.sim.bots) do if not b.finish then broadcast(m,"left",b.id) end end end
        m.remaining=0
        classify(m,true)
        broadcast(m,"timeout")
        endCheck(m)
        return
    end
    local sim=m.sim
    if not sim then return end
    local c=m.course
    local target=math.min(t-m.start,sim.elapsed+.5)
    while sim.elapsed+1/60<=target do
        local rain=sim.forecast==3 or sim.forecast==2 and sim.elapsed>16*sim.laps and sim.elapsed<43*sim.laps
        sim.wet=math.clamp(sim.wet+(rain and .09 or -.07)/60,0,1)
        Race.move(sim,c,{speed=0,heading=0},0,0,1/60,1/60,true)
        sim.elapsed=sim.elapsed+1/60
    end
    for _,b in ipairs(sim.bots) do
        if b.finish and not b.sent then
            b.sent=true
            m.remaining=m.remaining-1
            table.insert(m.pending,{id=b.id,time=b.finish,order=b.slot})
            broadcast(m,"flag",b.id)
        elseif not b.finish then
            local pt=b.p
            broadcast(m,"pose",b.id,pt.x,pt.z,math.atan2(pt.dz,pt.dx),b.speed,
                math.max(0,math.floor(b.progress/c.length*#c.gates)),t,b.delta,
                (b.braking and 1 or 0)+(b.firing and 2 or 0)+(b.service and 4 or 0))
        end
    end
    positions(m,t)
    classify(m)
    endCheck(m)
end
task.spawn(function()
    while true do
        task.wait(1/15)
        local t=now()
        for m in pairs(matches) do updateRace(m,t) end
    end
end)
