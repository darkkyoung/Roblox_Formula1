-- Progression and same-server, non-contact Grand Prix.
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
        remote:FireClient(p,"invite","FRIEND",s.invited,now()+120)
        s.invited=nil
    end
end
local function notify(p,s,msg)
    if p.Parent then remote:FireClient(p,"profile",s.data,s.store and "CLOUD" or "SESSION",msg) end
end
local handle
local function join(p)
    if users[p] then return end
    local s={data=Career.fresh(),last=0,tokens=50,time=now()}
    users[p]=s
    pcall(function()
        s.invited=tonumber((p:GetJoinData().LaunchData or ""):match("^BreakwaterGP25%-([123])$"))
    end)
    local ok,result=pcall(function() return db:GetAsync("u"..p.UserId) end)
    if users[p]~=s then return end
    if ok and type(result)=="table" and result.level and result.cup then s.data=result end
    s.store=ok and (not result or result==s.data)
    s.ready=true
    offer(p,s)
    notify(p,s)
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
local queues={{list={}},{list={}},{list={}}}
local function roster(p)
    local counts,drivers={},{ }
    for i,q in ipairs(queues) do counts[i]=#q.list end
    for who,u in pairs(users) do
        if who~=p and u.ready and (not u.session or u.session.complete) then
            table.insert(drivers,{id=who.UserId,name=who.DisplayName,route=waiting[who]})
        end
    end
    table.sort(drivers,function(a,b) return a.id<b.id end)
    remote:FireClient(p,"roster",counts,drivers)
end
local function snapshot(q)
    local entries={}
    for i,p in ipairs(q.list) do entries[i]={id=p.UserId,name=p.DisplayName,paint=users[p].data.paint} end
    return entries
end
local function refresh(q)
    local entries=snapshot(q)
    for _,who in ipairs(q.list) do remote:FireClient(who,"queued",entries,q.deadline) end
end
local raceID=0
local function launch(route,q)
    if queues[route]~=q or #q.list<2 then return end
    queues[route]={list={}}
    raceID=raceID+1
    local start=now()+5
    local m={list=q.list,start=start,remaining=#q.list,places=0,pending={},key=raceID,nextOrder=0}
    matches[m]=true
    local entries=snapshot(q)
    for i,p in ipairs(m.list) do
        local r=ticket(route,7,start)
        r.match=m r.slot=i
        r.lastX,r.lastZ=Stewards.grid(i)
        entries[i].x,entries[i].z=r.lastX,r.lastZ
        users[p].session=r waiting[p]=nil
    end
    broadcast(m,"start",start,entries,m.key)
end
local function joinQueue(p,route)
    local q=queues[route]
    table.insert(q.list,p)
    waiting[p]=route
    if #q.list==2 then
        local stamp=now()+8
        q.deadline=stamp
        task.delay(8,function() if q.deadline==stamp then launch(route,q) end end)
    end
    refresh(q)
    if #q.list==6 then launch(route,q) end
end
local function leave(p,s)
    local route=waiting[p]
    if route then
        waiting[p]=nil
        local q=queues[route]
        for i,v in ipairs(q.list) do if p==v then table.remove(q.list,i) break end end
        if #q.list<2 then q.deadline=nil end
        refresh(q)
    end
    local r=s.session
    s.session=nil
    if not r or not r.match or r.complete then return end
    local m=r.match
    m.remaining=m.remaining-1
    if now()<m.start and m.remaining<2 then
        broadcast(m,"aborted")
        for _,other in ipairs(m.list) do
            local u=users[other]
            if u and u.session and u.session.match==m then u.session=nil end
        end
        matches[m]=nil
        return
    end
    broadcast(m,"left",p.UserId)
    classify(m)
end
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
    if not u.ready then
        if cmd=="begin" and validRoute(i) and finite(x) and W.available(x) then u.pending={i,x,t,gates={}}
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
    if cmd=="hello" then notify(p,u)
    elseif cmd=="cancel" then leave(p,u)
    elseif cmd=="verify" and r and r.match and i==r.match.key and not r.complete then
        leave(p,u)
        remote:FireClient(p,"unclassified")

    elseif cmd=="roster" and t>=(u.nextRoster or 0) then
        u.nextRoster=t+1 roster(p)
    elseif cmd=="board" and validRoute(i) and t>=(u.nextBoard or 0) then
        u.nextBoard=t+.4 bestList(p,i)
    elseif cmd=="challenge" and waiting[p] and t>=(u.nextInvite or 0) then
        for who,target in pairs(users) do
            if who.UserId==i and who~=p and not target.session and not waiting[who] then
                u.nextInvite=t+8
                remote:FireClient(who,"invite",p.DisplayName,waiting[p],t+30)
                remote:FireClient(p,"notice","INVITE SENT")
                return
            end
        end
        remote:FireClient(p,"notice","DRIVER UNAVAILABLE")
    elseif cmd=="part" or cmd=="perk" or cmd=="paint" or cmd=="finish" then
        if waiting[p] or r and not r.complete then return end
        local ok,msg=Career.act(u.data,cmd,i)
        if ok then u.dirty=true end
        notify(p,u,msg)
    elseif cmd=="begin" and validRoute(i) and finite(x) and W.available(x) then
        leave(p,u)
        if x==7 then joinQueue(p,i) else u.session=ticket(i,x,t+3) end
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
                    table.insert(m.pending,{id=p.UserId,time=elapsed,order=#m.list-m.remaining})
                    broadcast(m,"flag",p.UserId)
                    classify(m)
                    if penalty>0 then task.delay(penalty+.01,function() classify(m) end) end
                    if r.valid and u.store then publish(p,r.route,elapsed) end
                end
                local msg=Career.reward(u.data,r.route,r.mode,elapsed,r.valid)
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
    if s then leave(p,s) users[p]=nil persist(p,s) end
end)
remote.Parent=rs
for _,p in ipairs(players:GetPlayers()) do task.spawn(join,p) end
game:BindToClose(function()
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
        for m in pairs(matches) do
            if m.remaining<=0 or now()-m.start>420 then
                if m.remaining>0 then
                    classify(m,true)
                    for _,driver in ipairs(m.list) do
                        local u=users[driver]
                        if u and u.session and u.session.match==m and not u.session.complete then
                            broadcast(m,"left",driver.UserId)
                        end
                    end
                    broadcast(m,"timeout")
                    for _,p in ipairs(m.list) do
                        local u=users[p]
                        if u and u.session and u.session.match==m then u.session=nil end
                    end
                end
                matches[m]=nil
            end
        end
    end
end)
