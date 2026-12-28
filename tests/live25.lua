-- Run an actual client and server in one process, recording delivery to the
-- other driver. Only engine objects and the network transport are substituted.
return function(services,event)
    local host=services.Players.LocalPlayer
    host.UserId=12 host.DisplayName="Host" host.Parent=true
    local rival={UserId=46,DisplayName="Guest",Parent=true}
    local now=100
    workspace.GetServerTimeNow=function() return now end
    local remote={OnServerEvent=event(),OnClientEvent=event()}
    local delayed={}
    task={wait=coroutine.yield,
        delay=function(dt,fn) delayed[#delayed+1]={at=now+dt,call=fn} end,
        spawn=function(fn,...) local ok,err=coroutine.resume(coroutine.create(fn),...) assert(ok,err) end}
    function remote:FireServer(...) self.OnServerEvent.call(host,...) end
    function remote:FireClient(p,cmd,...)
        p[cmd]={...}
        if p==host and self.OnClientEvent.call then self.OnClientEvent.call(cmd,...) end
    end
    function game:BindToClose(fn) end
    services.Players.PlayerAdded=event() services.Players.PlayerRemoving=event()
    services.Players.GetPlayers=function() return {host,rival} end
    local make=Instance.new
    Instance.new=function(cls) if cls=="RemoteEvent" then return remote end return make(cls) end
    services.ReplicatedStorage.FindFirstChild=function(_,k) if k=="Tour" then return remote end end
    local function step()
        now=now+1/60
        for _,v in ipairs(delayed) do
            if not v.done and now>=v.at then v.done=true v.call() end
        end
        services.RunService.PreSimulation.call(1/60)
    end
    local function key(name,down)
        local u=services.UserInputService
        local input=down and u.InputBegan or u.InputEnded
        input.call({UserInputType="Keyboard",KeyCode={Name=name}},false)
    end
    return function(get)
        local run=services.RunService
        local track=dofile("src/Circuit.lua")
        local director=dofile("src/Race.lua")
        director.prepare(track)
        key("F2",true) step() run.draw(.04)
        remote.OnServerEvent.call(rival,"begin",1,7)
        key("Return",true)
        for i=1,510 do step() if i%5==0 then run.draw(.1) end end
        local session,r=get()
        assert(session.mode==7 and session.field==2 and session.rank==2 and session.laps==3)
        assert(math.abs(r.root.Position.Z*.28-2.9)<.01)
        key("Up",true)
        local ticks=0
        for i=1,60*320 do
            local distance=session.progress
            local goal=track.sample(distance+math.max(10,r.speed*.29))
            local pos=r.root.Position*.28
            local heading=math.atan2(goal.z-pos.Z,goal.x-pos.X)
            local delta=(heading-r.s.heading+math.pi)%(2*math.pi)-math.pi
            key("Right",delta>.009) key("Left",delta<-.009)
            key("Down",r.speed>director.limit(track,distance+3)*.965)
            key("Space",distance%track.length<450)
            if now>host.start[1] and ticks%5==0 then
                remote.OnServerEvent.call(rival,"pose",0,1,-2,0,0,host.start[3],0,0)
            end
            ticks=ticks+1
            if i==650 then services.Players.PlayerRemoving.call(rival) end
            step()
            if i%24==0 then run.draw(.04) end
            if session.finished then break end
        end
        run.draw(.05)
        assert(session.finished and session.rank==1 and #session.records==3)
        assert(host.left and host.left[1]==46 and host.place and host.place[2]==1)
        assert(host.profile[1].xp>0 and session.fuel<1 and session.wear>.6)
        print(string.format("PASS | client/server loop, P2 spawn, opponent DNF, 195 gates, %.3fs, P1 and reward",host.place[3]))
        key("X",true) step() run.draw(.04)
        local fresh=get()
        assert(fresh.mode==1 and not fresh.finished)
    end
end
