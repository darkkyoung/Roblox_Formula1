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
local now=60
game={GetService=function(_,k) return services[k] end, BindToClose=function(self,fn) self.shutdown=fn end}
workspace={GetServerTimeNow=function() return now end}
local remote={OnServerEvent=signal()}
function remote:FireClient(p,cmd,...) p[cmd]={...} p.messages=p.messages+1 end
Instance={new=function(cls) assert(cls=="RemoteEvent") return remote end}
require=function(k) return dofile("src/"..k..".lua") end
local scheduled={}
task={
    spawn=function(fn,...) local co=coroutine.create(fn) assert(coroutine.resume(co,...)) end,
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
send(p,"begin",1,7) send(q,"begin",1,7)
now=now+1.5
for _,f in ipairs(scheduled) do f() end
assert(p.start[1]==q.start[1] and #p.start[2]==2)
now=p.start[1]
local a=C.gates[1]
send(p,"gate",1,a.x,a.z,true)
send(p,"gate",#C.gates,0,0,true)
send(p,"part",2)
assert(not db.u17 and p.profile[1].level[2]==0)
for i,g in ipairs(C.gates) do
    now=now+.85
    for _,driver in ipairs({p,q}) do
        send(driver,"pose",0,g.x,g.z,0,44)
        assert(driver.pose[1]==driver.UserId and driver.pose[6]==i-1)
        send(driver,"gate",i,g.x,g.z,driver~=q or i~=5)
        if driver==p and i==#C.gates then assert(driver.place[2]==1 and driver.place[1]==17) end
    end
end
assert(q.place[1]==23 and q.place[2]==2 and db.u17.xp>0 and db.u17.best["1-7"] and not db.u23.best["1-7"])
local xp=db.u17.xp
send(p,"gate",#C.gates,0,0,true)
assert(db.u17.xp==xp)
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
