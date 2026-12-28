table.clone=function(t) local out={} for k,v in pairs(t) do out[k]=v end return out end
-- Run an actual client and server in one process, recording delivery to the
-- other driver. Only engine objects and the network transport are substituted.
return function(services,event,widgets)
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
        local function click(caption)
            for i=#widgets,1,-1 do
                local b=widgets[i]
                if b.ClassName=="TextButton" and b.Text==caption then
                    local ancestor=b
                    while type(ancestor)=="table" and not ancestor.destroyed and ancestor.Visible~=false do ancestor=ancestor.Parent end
                    if type(ancestor)~="table" then
                        b.Activated.call()
                        step() run.draw(.04)
                        return
                    end
                end
            end
            error("Missing action "..caption)
        end
        click("+   CREATE ROOM")
        click("3 LAPS    ›")
        click("AI FILL    OFF    ›")
        click("CREATE ROOM")
        assert(host.room[1].ai and host.room[1].laps==1)
        click("BREAKWATER    ›")
        assert(host.room[1].route==2)
        click("CLEAR    ›")
        click("HARD  ›") click("FULL  ›")
        click("SOFT  ›") click("WET  ›") click("LIGHT  ›") click("SPLASH  ›")
        assert(host.room[1].weather==2)
        click("LEAVE ROOM")
        click("▶▶   QUICK JOIN")
        assert(host.room[1].route==1 and not host.room[1].ai)
        click("LEAVE ROOM")
        print("PASS | UI create, laps, AI, circuit rebuild, weather, setup, leave and quick host")
        remote.OnServerEvent.call(rival,"create",1,1,"",3,false,1)
        for i=1,135 do step() end
        run.draw(.04)
        click("JOIN ROOM   ›")
        assert(host.room and host.room[1].count==2)
        key("Return",true)
        remote.OnServerEvent.call(rival,"launch",rival.room[1].id)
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
        assert(host.results)
        for i=1,492 do step() end
        run.draw(.04)
        assert(host.room[1].count==1 and host.room[1].host==12 and not get().finished)
        print("PASS | timed client return and host succession")
        key("X",true) step() run.draw(.04)
        local fresh=get()
        assert(fresh.mode==1 and not fresh.finished)
        -- Deliver the reserved-server bootstrap and a second-course resume to a running client.
        local course=track.route(2)
        local point=course.gates[4]
        local entries={{id=12,name="Host",paint=1,x=point.x,z=point.z,dx=point.dx,dz=point.dz},
            {id=46,name="Other",paint=2,x=0,z=2.9}}
        remote:FireClient(host,"arriving")
        remote:FireClient(host,"room",{id=31722,epoch="test",host=12,title="PRO GRID",route=2,
            count=2,entries=entries,weather=1,laps=3,ai=false})
        remote:FireClient(host,"start",now-76,entries,800,{steps=#course.gates+4,completed={71},
            strikes=3,car={fuel=1.72,damage=.06,wear=.25,tyre=2,wet=0,boost=2},lastLap=now-5})
        step() run.draw(.04)
        local active,vehicle=get()
        assert(active.mode==7 and active.field==2 and active.strikes==3 and active.timePenalty==3)
        assert(active.elapsed>=76 and active.elapsed<77 and active.records[1].time==71)
        assert(math.abs(vehicle.root.Position.X*.28-point.x)<.1 and math.abs(vehicle.root.Position.Z*.28-point.z)<.1)
        assert(active.tyre==2 and active.wear>=.25 and vehicle.s.boost==2)
        print("PASS | client restores course 2, checkpoint, elapsed time, tyres, boost and penalty")
    end
end
