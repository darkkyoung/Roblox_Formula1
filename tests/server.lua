-- Real server callback with a deterministic clock, RemoteEvent, two players,
-- and a revision-checked in-memory store. No production services are called.
math.clamp=function(v,l,h) return math.max(l,math.min(v,h)) end
table.clone=function(t) local q={} for k,v in pairs(t) do q[k]=v end return q end
local function signal() return {Connect=function(self,f) self.call=f end} end
local players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {} end}
local db={}
local data={GetAsync=function(self,key) return db[key] end,
    UpdateAsync=function(self,key,fn)
        local result=fn(db[key])
        if result then db[key]=result end
        return result
    end}
local pack={WaitForChild=function(self,k) return k end}
local services={Players=players,ReplicatedStorage={WaitForChild=function() return pack end},
    DataStoreService={GetDataStore=function() return data end}}
local marks={}
local ordered={}
function ordered:UpdateAsync(k,f) marks[k]=f(marks[k]) return marks[k] end
function ordered:GetSortedAsync(ascending,n)
    assert(ascending and n==6)
    local t={}
    for k,v in pairs(marks) do t[#t+1]={key=k,value=v} end
    table.sort(t,function(a,b) return a.value<b.value end)
    return {GetCurrentPage=function() return t end}
end
function players:GetNameFromUserIdAsync(id) return "Driver "..id end
function services.DataStoreService:GetOrderedDataStore(k) if k=="BreakwaterLive3_1" then return ordered end end
local now=60
game={GetService=function(_,k) return services[k] end, BindToClose=function(self,fn) self.shutdown=fn end}
workspace={GetServerTimeNow=function() return now end}
local remote={OnServerEvent=signal()}
function remote:FireClient(p,cmd,...) p[cmd]={...} p.messages=p.messages+1 end
Instance={new=function(cls) assert(cls=="RemoteEvent") return remote end}
require=function(k) return dofile("src/"..k..".lua") end
local scheduled,loops={},{}
task={
    spawn=function(fn,...) local co=coroutine.create(fn) local ok,err=coroutine.resume(co,...) assert(ok,err) if coroutine.status(co)=="suspended" then table.insert(loops,co) end end,
    wait=coroutine.yield,
    delay=function(dt,fn) scheduled[#scheduled+1]=fn end
}
dofile("src/Lab.server.lua")
local function player(id)
    local p={UserId=id,Parent=true,DisplayName="Driver "..id,messages=0}
    players.PlayerAdded.call(p)
    return p
end
local p,q=player(17),player(23)
local send=remote.OnServerEvent.call
local C=require("Circuit")
assert(p.profile[2]=="CLOUD")
send(p,"part",1) send(p,"part",1) send(p,"part",-1)
assert(p.profile[1].coins==640 and p.profile[1].level[1]==1)
local function create(driver,route,pin,laps,ai,weather)
    send(driver,"create",route,1,pin or "",laps or 3,ai or false,weather or 1)
    return driver.room[1].id
end
local function pair(driver,guest)
    local id=create(driver,1)
    send(guest,"joinRoom",id)
    send(guest,"ready",id,true)
    send(driver,"launch",id)
end
pair(p,q)
assert(p.start[1]==q.start[1] and #p.start[2]==2)
now=p.start[1]
local a=C.gates[1]
send(p,"gate",1,a.x,a.z,true)
send(p,"gate",#C.gates,0,0,true)
send(p,"part",2)
assert(not db.u17 and p.profile[1].level[2]==0)
for lap=1,3 do for i,g in ipairs(C.gates) do
    now=now+.85
    for _,driver in ipairs({p,q}) do
        send(driver,"pose",0,g.x,g.z,math.atan2(g.dz,g.dx),44,driver.start[3],0,0)
        assert(driver.pose[1]==driver.UserId and driver.pose[6]==(lap-1)*#C.gates+i-1)
        send(driver,"gate",i,g.x,g.z,driver~=q or i~=5,0,driver.start[3])
        if lap<3 then assert(not driver.place) end
        if lap==3 and driver==p and i==#C.gates then assert(driver.place[2]==1 and driver.place[1]==17) end
    end
end end
assert(q.place[1]==23 and q.place[2]==2 and db.u17.xp>0 and db.u17.best["1-live3"] and not db.u23.best["1-live3"])
send(p,"board",1)
assert(p.board[3]=="GLOBAL" and #p.board[2]==1 and p.board[2][1].name=="Driver 17")
assert(math.abs(p.board[2][1].time-db.u17.best["1-live3"])<.001)
print("PASS | ordered ranking limits clean results, roundtrip ms")
local xp=db.u17.xp
send(p,"gate",#C.gates,0,0,true)
assert(db.u17.xp==xp)
send(p,"cancel") send(q,"cancel")
send(p,"part",2)
players.PlayerRemoving.call(p)
local back=player(17)
assert(back.profile[1].level[2]==1 and back.profile[1].revision==2)
data.GetAsync=function() error("offline") end
local r=player(39)
assert(r.profile[2]=="SESSION")
send(r,"part",3)
assert(r.profile[1].level[3]==1)
players.PlayerRemoving.call(r)
assert(db.u39==nil)
game.shutdown()
print("PASS | server: two-player start, poses, ordered gates, invalid lap, ranks, duplicate finish, save, rejoin, offline fallback")

send(back,"begin",2,3)
now=now+3
local route=C.route(2)
for lap=1,2 do for i,g in ipairs(route.gates) do
    if i==5 and lap==1 then
        send(back,"pause")
        now=now+50
        send(back,"resume")
    end
    now=now+.8
    send(back,"gate",i,g.x,g.z,true)
end
end
assert(math.abs(db.u17.best["2-3"]-.8*#route.gates*2)<.0001)
print("PASS | server clock excludes solo pause, second course reward saved")

-- A driver one second behind a penalised car should receive P1.
local first,second=player(71),player(72)
local results={}
local fire=remote.FireClient
function remote:FireClient(who,cmd,...)
    if cmd=="place" and who==second then results[#results+1]={...} end
    fire(self,who,cmd,...)
end
pair(first,second)
now=first.start[1]
for lap=1,3 do for i,g in ipairs(C.gates) do
    now=now+.85
    for _,driver in ipairs({first,second}) do
        if lap==3 and i==#C.gates and driver==second then
            assert(#results==0)
            now=now+1
        end
        send(driver,"pose",0,g.x,g.z,math.atan2(g.dz,g.dx),44,driver.start[3],0,0)
        local count=driver==first and math.min(i,3) or 0
        if i==10 then count=0 end
        send(driver,"gate",i,g.x,g.z,count==0,count,driver.start[3])
    end
end end
assert(#results==2 and results[1][1]==72 and results[2][1]==71 and results[2][2]==2)
assert(math.abs(results[2][3]-results[1][3]-2)<.0001)
now=now+3.1
scheduled[#scheduled-1]()
assert(#results==2)
print("PASS | live corrected order, monotone strikes, no duplicate delayed place")

-- One server, two tracks, cancellation during assembly, and expiry of old timers.
local group={}
for i=1,8 do group[i]=player(110+i) end
local host,guest,alternate=group[1],group[2],group[7]
local private=create(host,2,"0701")
send(guest,"roster")
for _,item in ipairs(guest.roster[1]) do assert(not item.pin and not item.entries) end
send(guest,"joinRoom",private,"0000")
assert(guest.notice[1]=="INCORRECT ROOM PIN" and not guest.room)
now=now+3
send(host,"challenge",guest.UserId)
assert(guest.invite[1]==host.DisplayName and guest.invite[4]==private)
send(alternate,"quick",2)
assert(alternate.room[1].id~=private and alternate.room[1].route==2)
send(guest,"joinRoom",private)
send(guest,"setting",private,"laps")
send(guest,"launch",private)
send(host,"launch",private)
assert(not host.start and host.room[1].laps==3 and #host.room[1].entries==2)
send(guest,"ready",private,true)
send(host,"setting",private,"route")
send(host,"launch",private)
assert(not host.start and guest.room[1].route==3 and not guest.room[1].entries[2].ready)
send(guest,"ready",private,true)
send(host,"launch",private)
assert(#host.start[2]==2 and not alternate.start)
send(guest,"cancel")
assert(host.aborted and host.room[1].count==1)
send(alternate,"cancel") send(host,"cancel")
local six=create(host,3)
for i=2,6 do send(group[i],"quick",3) send(group[i],"ready",six,true) end
send(alternate,"joinRoom",six)
assert(alternate.notice[1]=="ROOM UNAVAILABLE")
send(host,"launch",six)
local match=host.start
assert(#match[2]==6)
local slots={}
for i=1,6 do
    local seat=match[2][i]
    local key=seat.x.."x"..seat.z
    assert(not slots[key] and group[i].start[3]==match[3])
    slots[key]=true
end
now=match[1]+.1
send(group[6],"cancel")
assert(host.left[1]==group[6].UserId)
local course=C.route(3)
for lap=1,3 do
    for i,g in ipairs(course.gates) do
        now=now+.92
        for j=1,5 do
            local who=group[j]
            local h=math.atan2(g.dz,g.dx)
            send(who,"pose",0,g.x,g.z,h,42,match[3],.01,0)
            send(who,"gate",i,g.x,g.z,true,0,match[3])
        end
    end
end
assert(host.place[2]==5 and host.place[1]==group[5].UserId)
for i=1,5 do assert(group[i].profile[1].best["3-live3"] and group[i].profile[1].xp>0) end
assert(group[6].profile[1].xp==0)
send(host,"board",3)
assert(#host.board[2]==5)
send(host,"cancel")
local oldCoins=host.profile[1].coins
send(host,"finish",1)
send(host,"finish",1)
assert(host.profile[1].coins==oldCoins-350 and host.profile[1].paint==7)
print("PASS | per-course matching, invitation, cancellation, countdown abort, 6 slots, 5 classified + DNF, ranking and shop")

local invited={UserId=300,Parent=true,messages=0,DisplayName="Friend",GetJoinData=function() return {LaunchData="GP26//42/2"} end}
players.PlayerAdded.call(invited)
send(invited,"hello")
assert(invited.invite[2]==2)
local checks=require("Stewards").build(C,require("SurfaceField"),require("Dynamics"))
local sample={steps=1,index=2,laps=3}
assert(checks(sample,50,8.3,0,0) and not checks(sample,50,10,0,0))
sample.steps=#C.gates-3 sample.index=#C.gates-2
assert(checks(sample,-105,11,0,0))
sample.steps=3*#C.gates-3
assert(not checks(sample,-105,11,0,0))
print("PASS | server-side invite routing, legal partial contact, exclusion and pit window")

data.GetAsync=function(self,key) return db[key] end
local s1,s2,s3,s4=player(700),player(701),player(702),player(703)
local a1=create(s1,1,"0987",1,false,2)
send(s2,"joinRoom",a1,"0987")
send(s1,"cancel")
assert(s2.room[1].host==s2.UserId)
send(s1,"joinRoom",a1,"0987")
send(s1,"ready",a1,true)
local a2=create(s3,1)
send(s4,"quick",1)
assert(s4.room[1].id==a2)
send(s4,"ready",a2,true)
send(s2,"launch",a1) send(s3,"launch",a2)
assert(s2.start[3]~=s3.start[3])
now=s1.start[1]
for i,g in ipairs(C.gates) do
    now=now+.85
    for _,driver in ipairs({s1,s2}) do
        send(driver,"pose",0,g.x,g.z,math.atan2(g.dz,g.dx),44,driver.start[3],0,0)
        send(driver,"gate",i,g.x,g.z,true,0,driver.start[3])
    end
end
assert(not s3.pose and not s3.place and s1.results and not db.u700.best["1-live3"] and db.u700.best["1-custom-1-2"])
send(s2,"returnRoom") send(s1,"returnRoom")
assert(s1.room[1].id==a1 and s1.room[1].count==2 and not s1.room[1].entries[2].ready)
local old=s1.start[3]
send(s1,"ready",a1,true) send(s2,"launch",a1)
assert(s2.start[3]~=old)
scheduled[#scheduled]()
send(s1,"cancel") assert(s2.aborted)
print("PASS | PIN, title/seat privacy, quick join, takeover, same-track isolation, rematch, custom record separation")
local human=player(1000)
local a3=create(human,3,"",1,true,1)
send(human,"launch",a3)
assert(#human.start[2]==6)
now=human.start[1]
local function tick()
    local ok,e=coroutine.resume(loops[2])
    assert(ok,e)
end
for i=1,130*15 do now=now+1/15 tick() end
assert(human.pose and human.place and human.place[2]==5 and not human.results)
now=now+430 tick()
assert(human.timeout and human.results)
scheduled[#scheduled]()
assert(human.room[1].host==1000 and human.room[1].count==1)
print("PASS | five server AI finish, deadline DNF, auto-return to original room")
