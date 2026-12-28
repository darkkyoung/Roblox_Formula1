-- Multiple isolated copies of Lab.server with a deterministic shared cloud.
-- No production API calls. Data crosses a copy boundary just like RemoteEvents.
math.clamp=function(x,a,b) return math.max(a,math.min(x,b)) end
table.clone=function(t) local o={} for k,v in pairs(t) do o[k]=v end return o end
local function copy(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in pairs(t) do out[k]=copy(v) end
    return out
end
Enum={SortDirection={Ascending=1,Descending=-1}}
local now,serial=10000,0
local function guid() serial=serial+1 return "guid-"..serial end
local function signal() return {Connect=function(s,f) s.call=f end} end
local stores={}
local function store(_,name)
    if stores[name] then return stores[name] end
    local values,api={},{}
    function api:GetAsync(k)
        local e=values[k]
        if e and e.ttl>now then return copy(e.value),e.sort end
    end
    function api:SetAsync(k,v,ttl,sort) values[k]={value=copy(v),ttl=now+(ttl or 9999),sort=sort} end
    function api:UpdateAsync(k,f,ttl)
        if api.fail then error("throttle") end
        local nextValue,sort=f(self:GetAsync(k))
        if api.interleave then
            local fn=api.interleave api.interleave=nil fn()
            nextValue,sort=f(self:GetAsync(k))
        end
        if nextValue then self:SetAsync(k,nextValue,ttl,sort) return copy(nextValue),sort end
    end
    function api:RemoveAsync(k) values[k]=nil end
    function api:GetRangeAsync(dir,count,cursor)
        local out={}
        for k in pairs(values) do
            local v,sort=self:GetAsync(k)
            if v and (not cursor or sort>cursor.sortKey) then out[#out+1]={value=v,key=k,sortKey=sort} end
        end
        table.sort(out,function(a,b) return dir*(a.sortKey-b.sortKey)<0 end)
        while #out>count do table.remove(out) end
        return out
    end
    stores[name]=api
    return api
end
local D=dofile("src/Directory.lua")
local map=store(nil,"test")
local dir=D.new(map,function() return now end,guid)
local spec={route=1,laps=3,title="T",weather=1,ai=false,pin=""}
local function open(id)
    local r,_,ticket=dir.create(id,1,spec,{privateId="only"})
    assert(r and not dir.claim(id,2,ticket,"server","only",r.epoch))
    assert(not dir.claim(id,1,ticket,"wrong","bad",r.epoch))
    assert(dir.claim(id,1,ticket,"server","only",r.epoch))
    assert(not dir.claim(id,1,ticket,"server","only",r.epoch))
    return r
end
local row=open(10000)
for uid=2,5 do assert(dir.reserve(row.id,uid,"",row.epoch)) end
map.interleave=function() assert(dir.reserve(row.id,7,"",row.epoch)) end
assert(not dir.reserve(row.id,6,"",row.epoch))
assert(dir.read(row.id).count==6)
assert(not dir.owner(row.id,row.epoch,"server","launch",{revision=0,ids={1},count=1}))
now=now+30 assert(dir.owner(row.id,row.epoch,"server","pulse"))
now=now+21 assert(dir.read(row.id).count==1)
map.fail=true assert(not dir.reserve(row.id,8,"",row.epoch)) map.fail=false
assert(not dir.owner(row.id,row.epoch,"intruder","close"))
now=now+46 assert(not dir.read(row.id))
for i=1,209 do open(11000+i) end
assert(#dir.list()==209)
print("PASS | CAS retry for last seat, wrong destination, replay, failed writes, seat/owner expiry, 209 rooms")
local bus={topics={}}
function bus:SubscribeAsync(topic,f)
    self.topics[topic]=self.topics[topic] or {}
    table.insert(self.topics[topic],f)
end
function bus:PublishAsync(topic,data)
    for _,f in ipairs(self.topics[topic] or {}) do f({Data=copy(data)}) end
end
local function server(job,private)
    local players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {} end}
    local tp={TeleportInitFailed=signal()}
    function tp:TeleportAsync(place,group,opts)
        assert(place==77 and #group==1)
        if self.off then error("network") end
        group[1].trip=opts
    end
    local remote={OnServerEvent=signal()}
    function remote:FireClient(p,cmd,...) p[cmd]=copy({...}) end
    local pack={WaitForChild=function(_,k) return k end}
    local services={Players=players,ReplicatedStorage={WaitForChild=function() return pack end},
        DataStoreService={GetDataStore=store},RunService={IsStudio=function() return false end},
        TeleportService=tp,HttpService={GenerateGUID=guid},MessagingService=bus,
        MemoryStoreService={GetSortedMap=store,GetHashMap=store}}
    local timers={}
    local env=setmetatable({game={JobId=job,PrivateServerId=private or "",PrivateServerOwnerId=0,PlaceId=77,
            GetService=function(_,k) return services[k] end,BindToClose=function(s,fn) s.shutdown=fn end},
        workspace={GetServerTimeNow=function() return now end},os={time=function() return now end},
        Instance={new=function(cls)
            if cls=="RemoteEvent" then return remote end
            assert(cls=="TeleportOptions")
            return {SetTeleportData=function(s,t) s.data=t end,GetTeleportData=function(s) return s.data end}
        end},
        task={spawn=function(f,...) local ok,e=coroutine.resume(coroutine.create(f),...) assert(ok,e) end,
            wait=coroutine.yield,delay=function(dt,f) timers[#timers+1]={at=now+dt,f=f} end}},
        {__index=_G})
    env.require=function(k) return assert(loadfile("src/"..k..".lua","t",env))() end
    env.require("Lab.server")
    local s={send=remote.OnServerEvent.call,tp=tp,close=env.game.shutdown}
    function s.add(id,packet,invite)
        local p={Parent=true,UserId=id,DisplayName="Driver"..id,
            GetJoinData=function() return {TeleportData=packet,LaunchData=invite} end}
        players.PlayerAdded.call(p)
        s.send(p,"hello") s.send(p,"boot")
        return p
    end
    function s.drop(p)
        players.PlayerRemoving.call(p) p.Parent=false
    end
    function s.tick()
        for _,a in ipairs(timers) do if a.at<=now and not a.done then a.done=true a.f() end end
    end
    return s
end
local A,B,C=server("publicA"),server("publicB"),server("publicC")
local a,b,c=A.add(1),B.add(2),C.add(3)
A.send(a,"part",1)
A.send(a,"create",2,2,"1203",1,false,1)
assert(a.trip and a.trip.ReservedServerId)
local R=server("track1",a.trip.ReservedServerId)
local function hop(from,to,p)
    local data=p.trip.data
    from.drop(p)
    return to.add(p.UserId,data)
end
local host=hop(A,R,a)
assert(host.room and host.room[1].route==2 and host.profile[1].level[1]==1)
local id=host.room[1].id
B.send(b,"roster")
local listed=b.roster[1][1]
assert(listed.private and listed.count==1 and not listed.target and not listed.pin and not listed.seats)
B.send(b,"joinRoom",id,"7777",listed.epoch)
assert(b.notice[1]=="INCORRECT ROOM PIN" and not b.trip)
R.send(host,"roster") R.send(host,"challenge",2)
assert(b.invite and b.invite[4]==id)
now=now+3
B.send(b,"joinRoom",id,nil,b.invite[5])
assert(b.trip and b.trip.ReservedServerId==a.trip.ReservedServerId)
R.send(host,"setting",id,"ai")
R.send(host,"launch",id)
assert(not host.start)
R.send(host,"setting",id,"ai")
local guest=hop(B,R,b)
assert(host.room[1].count==2 and guest.room[1].host==1)
C.send(c,"quick",2)
assert(c.trip.ReservedServerId~=a.trip.ReservedServerId)
local T=server("track2",c.trip.ReservedServerId)
local third=hop(C,T,c)
local f=A.add(4,nil,"GP27/"..third.room[1].id.."/"..third.room[1].epoch)
assert(f.invite and f.invite[4]==third.room[1].id)
A.tp.off=true A.send(f,"quick",2)
assert(f.transferFailed and not f.trip)
A.tp.off=false now=now+4
A.send(f,"quick",2)
assert(f.trip.ReservedServerId==c.trip.ReservedServerId)
A.tp.TeleportInitFailed.call(f,nil,nil,77,f.trip)
assert(f.transferFailed)
now=now+4 A.send(f,"quick",2)
local fourth=hop(A,T,f)
assert(fourth.room[1].count==2)
print("PASS | three isolated public jobs, two private jobs, profile save, PIN, direct/social invitations, quick join, both failure paths")
R.send(guest,"ready",id,true)
R.send(host,"launch",id)
assert(host.start and guest.start and not third.start)
local course=dofile("src/Circuit.lua").route(2)
local function gate(p,i)
    local g=course.gates[i]
    R.send(p,"pose",0,g.x,g.z,math.atan2(g.dz,g.dx),44,p.start[3],0,0)
    R.send(p,"gate",i,g.x,g.z,true,0,p.start[3],{fuel=.89,tyre=2,wear=.1,damage=.2,wet=0,boost=1})
end
now=host.start[1]+1
gate(guest,1) gate(host,1)
R.drop(guest)
now=now+3
local back=C.add(2)
assert(back.invite and back.invite[1]=="REJOIN")
C.send(back,"joinRoom",id,nil,back.invite[5])
local rejoined=hop(C,R,back)
assert(rejoined.start[4].steps==1 and rejoined.start[4].car.boost==1 and rejoined.start[1]==host.start[1])
for i=2,#course.gates do
    now=now+1 gate(host,i) gate(rejoined,i)
end
assert(rejoined.results and host.results and not rejoined.profile[1].best["2-custom-1-1"])
now=now+9 R.tick()
assert(rejoined.room[1].count==2 and not rejoined.room[1].racing)
R.send(host,"exit")
assert(host.trip and not host.trip.ReservedServerId)
local exited=hop(R,B,host)
assert(exited.browser and rejoined.room[1].host==2)
R.close()
now=now+5 B.send(exited,"roster")
for _,v in ipairs(exited.roster[1]) do assert(v.id~=id) end
print("PASS | live gate reconnect, elapsed time preserved, leaderboard exclusion, rematch, exit to public job, shutdown")
local A1,A2=server("startA"),server("startB")
local x,y=A1.add(10),A2.add(11)
A1.send(x,"quick",3)
local contender=coroutine.create(function() A2.send(y,"quick",3) end)
assert(coroutine.resume(contender) and not y.trip)
local Z=server("quick-grid",x.trip.ReservedServerId)
local lead=hop(A1,Z,x)
for _=1,3 do
    if coroutine.status(contender)=="dead" then break end
    now=now+2 assert(coroutine.resume(contender))
end
assert(y.trip and y.trip.ReservedServerId==x.trip.ReservedServerId)
local second=hop(A2,Z,y)
assert(second.room[1].count==2)
print("PASS | simultaneous empty quick-join across lobby jobs converges on same grid")
