-- Progression and optional same-server, non-contact sprint.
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
local function notify(p,s,msg)
    if p.Parent then remote:FireClient(p,"profile",s.data,s.store and "CLOUD" or "SESSION",msg) end
end
local handle
local function join(p)
    if users[p] then return end
    local s={data=Career.fresh(),last=0,tokens=50,time=now()}
    users[p]=s
    local ok,result=pcall(function() return db:GetAsync("u"..p.UserId) end)
    if users[p]~=s then return end
    if ok and type(result)=="table" and result.level and result.cup then s.data=result end
    s.store=ok and (not result or result==s.data)
    s.ready=true
    notify(p,s)
    if s.pending then
        local request=s.pending
        s.pending=nil
        handle(p,"begin",request[1],request[2])
        if s.session then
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
local function leave(p,s)
    waiting[p]=nil
    local r=s.session
    if r and r.match then
        broadcast(r.match,"left",p.UserId)
        if not r.complete then r.match.remaining=r.match.remaining-1 classify(r.match) end
    end
    s.session=nil
end
local function ticket(route,mode,start)
    return {track=tracks[route],route=route,mode=mode,index=1,steps=0,start=start,last=start,
        time=start,lastX=0,lastZ=0,valid=true,laps=W.events[mode].laps}
end
local function launch()
    local list,ids={},{}
    for p in pairs(waiting) do
        if users[p] and p.Parent and #list<6 then
            table.insert(list,p) table.insert(ids,{id=p.UserId,name=p.DisplayName})
        end
    end
    if #list<2 then return end
    local start=now()+5
    local m={list=list,start=start,remaining=#list,places=0,pending={}}
    matches[m]=true
    for _,p in ipairs(list) do
        local r=ticket(1,7,start)
        r.match=m users[p].session=r waiting[p]=nil
    end
    broadcast(m,"start",start,ids)
end
local function finite(x) return type(x)=="number" and x==x and math.abs(x)<10000 end
handle=function(p,cmd,i,x,z,angle,v)
    local u=users[p]
    if not u then return end
    local t=now()
    if not u.ready then
        if cmd=="begin" and finite(i) and finite(x) and tracks[i] and W.available(x) then u.pending={i,x,t,gates={}}
        elseif cmd=="cancel" then u.pending=nil
        elseif cmd=="gate" and u.pending and #u.pending.gates<20 and finite(i) and finite(x) and finite(z) then
            table.insert(u.pending.gates,{i,x,z,angle==true,v})
        end
        return
    end
    u.tokens=math.min(50,u.tokens+(t-u.time)*24)
    u.time=t
    if u.tokens<1 then return end
    u.tokens=u.tokens-1
    local r=u.session
    if cmd=="hello" then notify(p,u)
    elseif cmd=="cancel" then leave(p,u)
    elseif cmd=="part" or cmd=="perk" or cmd=="paint" then
        if r and not r.complete then return end
        local ok,msg=Career.act(u.data,cmd,i)
        if ok then u.dirty=true end
        notify(p,u,msg)
    elseif cmd=="begin" and finite(i) and finite(x) and tracks[i] and W.available(x) then
        leave(p,u)
        if x==7 then
            waiting[p]=true
            remote:FireClient(p,"queued")
            task.delay(1.5,launch)
        else u.session=ticket(i,x,t+3) end
    elseif r and not r.match and not r.complete and cmd=="pause" and not r.paused then
        r.paused=t
    elseif r and not r.match and cmd=="resume" and r.paused then
        r.start=r.start+t-r.paused r.paused=nil
    elseif r and not r.complete and not r.paused and t>=r.start-.35 then
        if cmd=="pose" and r.match and t>=r.time+.055 and finite(x) and finite(z) and finite(angle) and finite(v) then
            local dx,dz=x-r.lastX,z-r.lastZ
            if dx*dx+dz*dz>(110*(t-r.time)+12)^2 then return end
            r.lastX,r.lastZ,r.time=x,z,t
            broadcast(r.match,"pose",p.UserId,x,z,angle,math.clamp(v,0,100),r.steps)
        elseif cmd=="gate" and i==r.index and finite(x) and finite(z) then
            local gate=r.track.gates[i]
            local count=#r.track.gates
            local dist=(x-gate.x)^2+(z-gate.z)^2
            local elapsed=t-r.start
            if dist>27^2 or (r.steps+1)*r.track.length/count>elapsed*105+32 then return end
            if r.match and (r.lastX-x)^2+(r.lastZ-z)^2>math.min(130,25+110*math.max(.4,t-r.time))^2 then return end
            r.index=i%count+1 r.steps=r.steps+1
            -- Contact is measured on the owning client. Only accept plausible,
            -- monotone counters. The server alone calculates the time charge.
            if finite(v) and v%1==0 and v>(r.strikes or 0) and v<=elapsed/.35+1 then r.strikes=v end
            r.valid=r.valid and angle==true and not r.strikes
            if r.steps==count*r.laps then
                r.complete=true
                local penalty=W.penalty(r.strikes or 0)
                elapsed=elapsed+penalty
                if r.match then
                    local m=r.match
                    m.remaining=m.remaining-1
                    table.insert(m.pending,{id=p.UserId,time=elapsed,order=#m.list-m.remaining})
                    classify(m)
                    if penalty>0 then task.delay(penalty+.01,function() classify(m) end) end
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
            if m.remaining<=0 or now()-m.start>210 then
                if m.remaining>0 then
                    classify(m,true)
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
