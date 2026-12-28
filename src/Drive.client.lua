local players=game:GetService("Players")
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local lighting=game:GetService("Lighting")
local pack=game:GetService("ReplicatedStorage"):WaitForChild("DrivingLab")
local function get(name) return require(pack:WaitForChild(name)) end
local d,c,scene=get("Dynamics"),get("Circuit"),get("Scenery")
local Rig,Body,Hud,Race=get("Rig"),get("Body"),get("Hud"),get("Race")
local Effects,Splits=get("ImpactFX"),get("Splits")
local Traffic=get("Traffic")
local W,Career=get("Weekend"),get("Career")
local link,changeRoute
local remote=game:GetService("ReplicatedStorage"):FindFirstChild("Tour")
if not remote and players.PlayerAdded then remote=game:GetService("ReplicatedStorage"):WaitForChild("Tour",12) end
local U=1/.28
local V=Vector3.new
local function spawnFrame(p) return scene.frame(p)*CFrame.new(0,d.height*U,0) end
local cam=workspace.CurrentCamera
while not cam do run.RenderStepped:Wait() cam=workspace.CurrentCamera end
cam.CameraType=Enum.CameraType.Scriptable
lighting.ClockTime=15.75
lighting.GeographicLatitude=32
lighting.GlobalShadows=true
lighting.ShadowSoftness=.33
lighting.EnvironmentDiffuseScale=.54
lighting.EnvironmentSpecularScale=.73
lighting.Ambient=Color3.fromRGB(69,74,88)
lighting.Brightness=2.55
lighting.OutdoorAmbient=Color3.fromRGB(122,138,162)
lighting.FogColor=Color3.fromRGB(181,207,225)
lighting.FogStart=650
lighting.FogEnd=3400
local grade=Instance.new("ColorCorrectionEffect")
grade.Name="Marina daylight"
grade.Contrast=.075
grade.Saturation=.045
grade.TintColor=Color3.fromRGB(255,251,244)
grade.Parent=lighting
local rays=Instance.new("SunRaysEffect")
rays.Name="Harbor rays" rays.Intensity=.025 rays.Spread=.66 rays.Parent=lighting
local preview=workspace:FindFirstChild("StudioPreview")
if preview then preview:Destroy() end
-- Prioritize the car geometry over optional surface maps during allocation.
local factory
if Content then factory=get("MeshFactory").new(pack) end
local Finishes=get("Finishes")
local maps=Finishes.new()
if factory then
    get("Materials").new(maps)
    factory:applySurfaces(maps)
end
local road,_,surfaces,signals,venue=scene.build(c,get("Marina"))
Finishes.apply(venue,maps)
local crew=get("PitLane").new(scene,c,venue)
local surfaceField=get("SurfaceField").new(surfaces)
local wallField=get("WallField").new(c)
local Line=get("RacingLine")
local lineData={get("LinePoints"),get("LinePoints2"),get("LinePoints3")}
local line=Line.new(c,lineData[1],d)
local guide,markings=get("TrackFX").new(scene,c,line)
local samples=get("Samples")
for k,v in pairs(get("SamplesB")) do samples[k]=v end
for k,v in pairs(get("SamplesC")) do samples[k]=v end
local motor=get("Motor").new(get("AudioIds"),samples)
local builder=factory or Body
local function buildCar(spec)
    if factory then return builder:build(scene,d,spec) end
    return builder.build(scene,d,spec)
end
local draw,livery=buildCar()
local effects=Effects.new(scene)
local rig=Rig.new(d,road,wallField,spawnFrame(c.points[1]),surfaceField)
local Wake=get("Wake")
local wake=Wake.new(rig.root)
rig.capacity=d.boostSeconds
local opponents={}
for i,spec in ipairs(Race.drivers) do
    local render,paint=buildCar(spec)
    opponents[i]={draw=render,paint=paint,s=d.new(),base={spec.name,spec.color,spec.trim}}
end
local options={hard=true,pro=false,line=true,camera=1,high=false,mute=false,mode=1,
    route=1,tyre=1,load=1,weather=1,page="race",reduce=false,mesh=factory~=nil}
local views={"CHASE","HIGH CHASE","COCKPIT","NOSE"}
local held,hud={},nil
local a,lap,previous
local phase,count,elapsed="grid",0,0
local message,expiry="",0
local best=nil
local bests={}
local function toast(msg,seconds)
    message=msg
    expiry=elapsed+(seconds or 1.65)
end
local missed,wrong=false,false
local trialAngle=nil
local function start(mode,keepRoom)
    trialAngle=nil
    options.confirm=nil
    options.test=nil
    options.paused=false
    options.pitMenu=false
    options.rolling=nil
    missed,wrong=false,false
    held={}
    phase=mode
    count=mode=="lights" and 3 or 0
    elapsed=0 expiry=0
    lap=c.new()
    lap.sectors=Splits.new(lap)
    if mode=="practice" then lap.best=best end
    local seat=mode=="lights" and options.mode==7 and link.grid
    rig:reset(spawnFrame(seat and {x=seat.x,z=seat.z,dx=seat.dx or 1,dz=seat.dz or 0} or c.points[1]),true)
    previous=rig.root.Position/U
    if not keepRoom and (mode=="grid" or mode=="practice") then link:clear() end
    if mode=="grid" then options.page="race" end
    a=Race.new(c,mode=="practice",options.hard,options.pro,line)
    W.setup(a,c,options,link.data)
    a.length,a.gates=c.length,#c.gates
    if mode=="lights" then
        link.note=nil
        if a.mode==7 then
            a.field=#link.peers+1
            a.rank=link.slot
            a.progress=link.grid.x
            count=math.max(0,link.start-workspace:GetServerTimeNow())
        else
            link:send("begin",c.id,a.mode)
        end
    end
    for i,car in ipairs(opponents) do
        local peer=a.mode==7 and link.peers[i]
        if peer then car.paint(peer.style) car.live=true
        elseif car.live then car.paint(car.base) car.live=nil end
        car.s=d.new()
        car.drawTime=0
        local frame=a.bots[i] and spawnFrame(a.bots[i].p) or CFrame.new(0,-2000,0)
        car.draw(frame,car.s,rig.wheels,0,0)
    end
end
link=get("Link").new(remote,players.LocalPlayer,Career,{
    browser=function()
        options.mode=7 options.page="live" link:send("roster")
    end,
    launch=function(rejoin)
        start("lights")
        if not rejoin then return end
        local n=#c.gates
        lap.index=rejoin.steps%n+1
        lap.lap=math.floor(rejoin.steps/n)+1
        lap.valid=false
        local t=workspace:GetServerTimeNow()
        lap.time=math.max(0,t-rejoin.lastLap)
        a.elapsed=math.max(0,t-link.start)
        a.progress=c.length*rejoin.steps/n
        a.strikes=rejoin.strikes a.timePenalty=W.penalty(a.strikes)
        for i,time in ipairs(rejoin.completed) do a.records[i]={time=time,valid=false,tint="FF5353"} end
        for i=1,2 do if lap.index>lap.sectors.cuts[i] then lap.sectors.sector=i+1 end end
        local car=rejoin.car
        if car then
            a.fuel,a.wear,a.damage,a.tyre,a.wet=car.fuel,car.wear,car.damage,car.tyre,car.wet
            a.hard=car.tyre==1 a.service.tyre=car.tyre
            rig.s.boost=car.boost
        end
        if t>=link.start then phase="race" lap.running=true end
    end,
    room=function(q,changed,returning)
        options.mode=7
        if returning then start("grid",true) end
        if changed and c.id~=q.route then changeRoute(q.route,true) end
        options.page="live"
        if link.aborted then link.note="START CANCELLED   /   RIVAL LEFT" link.aborted=nil end
    end,
    limits=function(n)
        if a.mode==7 and n>a.strikes then
            a.strikes=n a.timePenalty=W.penalty(n) lap.valid=false
            a.notice="RACE CONTROL   /   LIMITS "..n a.noticeEnd=a.elapsed+2
        end
    end,
    place=function(rank,time) if a.mode==7 then a.rank,a.adjustedTime=rank,time end end,
    timeout=function(reason) if a.mode==7 and not link.result then
        a.failed=reason or "DNF   /   TIME LIMIT" a.finished=a.elapsed phase="finish" held={}
        rig.s.speed=0 rig.speed=0 rig.velocity=0 rig.s.firing=false
        for _,car in ipairs(opponents) do car.draw(CFrame.new(0,-2000,0),car.s,rig.wheels,0,0) end
    end end
})
options.link=link
start("grid",true)
local function requestStart()
    if options.mode==7 then
        options.page="live"
        link:enter("quick",0)
    else
        start("lights")
    end
end
local function recover()
    if (phase~="race" and phase~="practice") or a.pitRun or a.mode==7 then return end
    trialAngle=nil
    options.test=nil
    options.rolling=nil
    local p=lap.index==1 and c.points[1] or c.gates[lap.index-1]
    rig:reset(spawnFrame(p),false)
    previous=rig.root.Position/U
    a.progress=Race.project(c,lap,previous)
    lap.valid=false
    if phase=="race" then
        a.ghost=true
        a.recovery=1.25
        toast("RECOVERY    +1.25 s")
    else toast("RECOVERED   /   LAP INVALID") end
end
-- Use the existing practice session and physics, with a
-- reproducible rolling start. Never interrupt a running race or record a PB.
local function stageContact(angle)
    local repeatGas={}
    if options.test then
        for source,action in pairs(held) do if action=="gas" then repeatGas[source]=action end end
    end
    start("practice")
    a.drill=true
    held=repeatGas
    trialAngle=angle
    options.test=angle
    local rad=math.rad(angle)
    -- The entry is kept short so grass does not erase the high-speed test.
    local pose={x=135,z=1,dx=math.cos(rad),dz=math.sin(rad)}
    lap.index=1+math.floor(pose.x*lap.gateCount/c.length)
    rig:reset(spawnFrame(pose),true)
    previous=rig.root.Position/U
    a.progress=Race.project(c,lap,previous)
    lap.valid=false
end
local function canPause()
    return a and a.mode~=7 and (phase=="race" or phase=="practice" or phase=="lights")
end
local function press(action,source)
    if link.transferring then return end
    if action=="new" and link.reserved then link:send("exit") return end
    if type(action)=="function" then action() return end
    if phase=="finish" and a.mode==7 and action~="new" then
        if action=="race" then
            if link.returnAt then link:send("returnRoom")
            elseif not link.room then start("grid") options.page="live"
            else link.note="WAITING FOR FINISHERS" end
        end
        return
    end
    if action=="new" then
        if options.mode==7 then options.mode=1 end
        start("grid") return
    end
    if action=="pitMenu" and phase~="grid" then options.pitMenu=not options.pitMenu return end
    if action=="pause" and canPause() then
        options.paused=not options.paused
        held={}
        if not a.practice then link:send(options.paused and "pause" or "resume") end
        return
    end
    if options.paused then
        if action=="mute" then options.mute=not options.mute end
        if action=="line" then options.line=not options.line end
        return
    end
    if phase=="grid" then
        if action=="accept" and link.invitation and not link.waiting then
            local offer=link.invitation
            options.mode=7 options.page="live"
            link:send("roster")
            if offer.needsPin then
                link.invitation=nil link.focusRoom=offer.id link.note="ENTER ROOM PIN"
            else link:enter("joinRoom",offer.id,nil,offer.epoch) end
            return
        end
        if action=="home" then
            if options.page=="live" then link:clear() end
            if options.mode==7 then options.mode=1 end
            options.page="race" options.confirm=nil link.note=nil return
        end
        if options.page=="live" then
            if options.liveAction then options.liveAction(action) end
            return
        end
        if action=="live" or action=="shop" or action=="ranking" then
            options.page=action link.note=nil options.confirm=nil
            if action=="live" then
                options.mode=7
                if options.tyre==3 then options.tyre=1 options.hard=true end
                link:send("roster")
            elseif action=="ranking" then link:send("board",c.id) end
            return
        elseif options.page=="shop" then
            local idx=type(action)=="string" and tonumber(action:match("^finish(%d)$"))
            if idx then
                local owned=math.floor((link.data.finishes or 0)/2^(idx-1))%2==1
                if owned or options.confirm==idx then link:buy("finish",idx) options.confirm=nil
                else options.confirm=idx end
            end
            return
        elseif options.page=="ranking" then
            if action=="track" then
                changeRoute(c.id%3+1) options.page="ranking"
                link:send("board",c.id)
            end
            return
        end
    end
    if phase=="grid" then
        if action=="garage" then options.page=options.page=="garage" and "race" or "garage" link.note=nil return end
        if action=="setup" then options.page=options.page=="setup" and "race" or "setup" return end
        if action=="home" then options.page="race" return end
        if action=="drills" then options.drills=not options.drills return end
        if action=="reduce" then options.reduce=not options.reduce return end
        if options.page=="garage" then
            if type(action)=="string" and action:sub(1,4)=="part" then link:buy("part",tonumber(action:sub(5))) end
            if action=="paint" then
                link:buy("paint",(link.data.paint or 1)%(Career.grade(link.data)+1)+1)
            end
            if action=="perk" then link:buy("perk",link.data.perk%math.min(3,Career.grade(link.data))+1) end
            return
        end
        if action=="event" then
            options.mode=W.nextMode(options.mode)
            if options.mode==7 then options.page="live" link:send("roster") end
            return
        elseif action=="track" then
            if options.mode~=7 then local page=options.page changeRoute(c.id%3+1) options.page=page end
            return
        elseif options.mode==7 and (action=="tyre" or action=="weather" or action=="level" or action=="fuel") then return
        elseif action=="weather" then
            if options.mode~=6 then options.weather=options.weather%3+1 end
            return
        elseif action=="fuel" then options.load=options.load%3+1 return end
    end
    if (phase=="race" or phase=="practice") and (a.rules or a.practice) and lap.lap<a.laps and not a.pitRun then
        if action=="strategy" and options.pitMenu then
            a.service=W.advice(a,c,lap)
            toast("PIT PLAN SET   /   "..W.tyres[a.service.tyre],1.2)
            return
        elseif action=="tyre" then a.service.tyre=a.service.tyre%3+1 return
        elseif action=="fuel" then a.service.fill=not a.service.fill return
        elseif action=="repair" then a.service.repair=not a.service.repair return end
    end
    if action=="gun" or (a.pitRun and action=="boost") then W.pitAction(a) return end
    if (phase=="grid" or options.test) and type(action)=="number" then stageContact(action)
    elseif action=="flying" and (phase=="grid" or phase=="finish") then
        start("practice")
        options.rolling=true
    elseif action=="reset" then recover()
    elseif action=="debug" then hud:toggle()
    elseif action=="camera" then
        options.camera=options.camera%#views+1
        options.high=options.camera==2
        if phase=="practice" or phase=="race" then toast(views[options.camera],.8) end
    elseif action=="line" then options.line=not options.line
    elseif action=="mute" then options.mute=not options.mute
    elseif action=="tyre" and phase=="grid" then options.tyre=options.tyre%3+1 options.hard=options.tyre==1
    elseif action=="level" and phase=="grid" then options.pro=not options.pro
    elseif action=="practice" and (phase=="grid" or phase=="finish") then start("practice")
    elseif action=="race" and (phase=="grid" or phase=="finish") then if options.mode==7 then start("grid") end requestStart()
    elseif action=="gas" or action=="brake" or action=="boost" or action=="left" or action=="right" then
        if phase=="grid" and action=="gas" then requestStart() end
        held[source]=action
    end
end
options.closeRooms=function() press("home","back") end
local mobile=input.TouchEnabled and not input.KeyboardEnabled
local screen=get("WeatherFX").new(players.LocalPlayer,lighting,grade,mobile)
local function makeHud()
    return Hud.new(c,players.LocalPlayer,mobile,function(t,action) press(action,t) end,W,Career,get("Intervals"),get("RoomUI"),get("Rooms").titles)
end
hud=makeHud()
changeRoute=function(id,keepRoom)
    if phase~="grid" then return end
    venue:Destroy()
    if markings then markings:Destroy() end
    rig.root:Destroy()
    hud:destroy()
    c=c.route(id)
    options.route=id
    best=bests[id]
    road,_,surfaces,signals,venue=scene.build(c,get("Marina"))
    Finishes.apply(venue,maps)
    crew=get("PitLane").new(scene,c,venue)
    surfaceField=get("SurfaceField").new(surfaces)
    wallField=get("WallField").new(c)
    line=Line.new(c,lineData[id],d)
    guide,markings=get("TrackFX").new(scene,c,line)
    rig=Rig.new(d,road,wallField,spawnFrame(c.points[1]),surfaceField)
    rig.capacity=d.boostSeconds
    wake=Wake.new(rig.root)
    hud=makeHud()
    start("grid",keepRoom)
end
-- Studio/CoreScripts may consume O as a camera shortcut, even if the
-- ContextActionService binding succeeded. Keep both input paths active.
-- One physical down/up cycle must toggle only once, regardless of event order.
local pauseKeyDown=false
local function keyboardPause()
    if input:GetFocusedTextBox() or not canPause() then return false end
    if not pauseKeyDown then
        pauseKeyDown=true
        press("pause","O")
    end
    return true
end
local keys={W="gas",Up="gas",S="brake",Down="brake",A="left",Left="left",D="right",Right="right",
    F2="live",I="pitMenu",Z="strategy",O="pause",Space="boost",LeftControl="boost",RightControl="boost",R="reset",X="new",H="debug",C="camera",
    E="event",Q="track",K="garage",Tab="setup",Y="fuel",N="weather",U="repair",V="reduce",J="perk",L="paint",
    F="flying",One=15,Two=45,Three=90,G="line",T="tyre",B="level",P="practice",Return="race",M="mute"}
input.InputBegan:Connect(function(t,processed)
    if t.UserInputType~=Enum.UserInputType.Keyboard then return end
    local name=t.KeyCode.Name
    if name=="O" then keyboardPause()
    elseif not processed and not input:GetFocusedTextBox() then press(keys[name],name) end
end)
input.InputEnded:Connect(function(t)
    if t.UserInputType==Enum.UserInputType.Keyboard then
        if t.KeyCode.Name=="O" then pauseKeyDown=false end
        held[t.KeyCode.Name]=nil
    else held[t]=nil end
end)
input.WindowFocusReleased:Connect(function() held={} pauseKeyDown=false end)
input.TextBoxFocused:Connect(function() held={} end)
-- CAS is helpful when a CoreScript handles O first, but successful
-- registration is not proof the action will be delivered in Studio.
pcall(function()
    local cas=game:GetService("ContextActionService")
    cas:BindActionAtPriority("FormulaPause",function(_,state)
        if state==Enum.UserInputState.Begin then
            return keyboardPause() and Enum.ContextActionResult.Sink or Enum.ContextActionResult.Pass
        end
        if state==Enum.UserInputState.End then pauseKeyDown=false end
        return Enum.ContextActionResult.Pass
    end,false,3000,Enum.KeyCode.O)
end)
local function flag(action)
    for _,v in pairs(held) do if v==action then return 1 end end
    return 0
end
local function advanceTraffic(s,x,z,h,offset)
    Race.move(a,c,s,x,z,h,offset,false)
    return Traffic.resolve(a,c,d,s,x,z)
end
local function simulate(dt)
    if options.paused then return end
    elapsed=elapsed+dt
    if phase=="finish" then
        a.finishAge=(a.finishAge or 0)+dt
        if a.mode==7 and not a.failed and not link.result and a.finishAge>5+a.timePenalty and not a.checked then
            link:send("verify",link.key)
            a.checked=true
        end
        Race.classify(a,c,rig.s,Traffic.resolve,d)
        return
    end
    if phase=="grid" then
        if options.page=="live" and elapsed>=(a.pollAt or 0) then
            a.pollAt=elapsed+2 link:send("roster")
        end
        return
    end
    if phase=="lights" then
        if a.mode==7 then count=link.start-workspace:GetServerTimeNow() else count=count-dt end
        if count>0 then return end
        dt=math.min(.12,-count)
        phase="race"
        if a.mode==2 then rig.s.speed=220/3.6 end
        lap.running=true
        toast("GO",.78)
    end
    if dt<=0 then return end
    local gas=flag("gas")
    if gas>0 then
        if trialAngle then
            rig.s.speed=165/3.6
            trialAngle=nil
        elseif options.rolling then
            rig.s.speed=220/3.6
            options.rolling=nil
        end
        lap.running=true
    end
    if flag("brake")>0 and phase=="practice" then lap.running=true end
    if not lap.running then return end
    Race.tune(a,rig.s)
    W.tune(a,rig.s)
    if a.pitRun then
        local point,speed,done=W.service(a,dt)
        local pose=spawnFrame(point)
        rig.root.CFrame=pose
        rig.speed=speed rig.velocity=speed rig.s.speed=speed rig.s.firing=false
        rig.s.heading=math.atan2(point.dz,point.dx)
        rig.s.brake=a.pit>0 and 1 or 0
        rig.road=true rig.grounded=true
        if done then
            rig:reset(pose,false)
            rig.s.speed=speed rig.velocity=speed rig.speed=speed
            toast("PIT EXIT   /   GO",.9)
        end
    elseif a.pit>0 or (a.recovery or 0)>0 then
        a.recovery=math.max(0,(a.recovery or 0)-dt)
        a.ghost=true
        rig.speed=0 rig.velocity=0
        rig.s.crash=nil
        rig.s.speed=0 rig.s.firing=false rig.s.gas=0 rig.s.yaw=0 rig.s.delta=0
        rig.s.rpm=3000 rig.s.gear=1
    else
        rig:step(dt,gas,flag("brake"),flag("right")-flag("left"),flag("boost")>0 and (not a.fuel or a.fuel>0),not a.practice and a.mode~=7 and advanceTraffic or nil)
    end
    if not rig.grounded then recover() end
    local pos=rig.root.Position/U
    local prior,gate,personal=lap.lap,lap.index,lap.best
    lap.trackContact=surfaceField:withinLimits(pos.X,pos.Z,rig.s.heading,rig.wheels,rig.s.delta)
        or W.pitTrackContact(a,lap,pos,rig.s)
    W.limits(a,lap.trackContact,dt)
    local valid,crossedAt=c.advance(lap,dt,previous.X,previous.Z,pos.X,pos.Z,lap.trackContact)
    if crossedAt then
        if not a.practice then link:send("gate",gate,pos.X,pos.Z,valid or (lap.lap==prior and lap.valid),a.strikes,link.key,
            a.mode==7 and link.reserved and {fuel=a.fuel,wear=a.wear,damage=a.damage,tyre=a.tyre,
                wet=a.wet,boost=rig.s.boost} or nil) end
        Splits.advance(lap.sectors,gate,crossedAt,valid or (lap.lap==prior and lap.valid),a.bestSectors)
    end
    if lap.lap>prior then
        options.test=nil
        local tint="FF5353"
        if valid then
            if not a.fastestLap or crossedAt<a.fastestLap-.001 then
                tint="D079FF" a.fastestLap=crossedAt
            elseif not personal or crossedAt<personal-.001 then tint="49DF79"
            else tint="FFD34F" end
        end
        a.lastLapTint=tint a.lastLapAt=elapsed a.lastLapTime=crossedAt
        a.records[prior]={time=crossedAt,valid=valid,tint=tint}
        rig.s.boost=d.boostSeconds
        if valid then
            if a.practice then best=lap.best bests[c.id]=best end
            toast("LAP COMPLETE    /    BOOST 100%")
        else toast("INVALID LAP    /    BOOST REFILLED") end
    end
    W.conditions(a,c,rig.s,dt,(pos-previous).Magnitude)
    Race.tick(a,c,lap,pos,rig.s,dt,(pos-previous).Magnitude)
    W.result(a,c,lap,crossedAt,dt)
    if a.mode==7 and link.key then link:move(dt,pos,rig.s,a) end
    previous=pos
    local g=c.gates[lap.index]
    local dx,dz=g.x-pos.X,g.z-pos.Z
    missed=(dx*dx+dz*dz>60*60) or dx*g.dx+dz*g.dz < -2
    wrong=math.abs(rig.velocity)>4 and rig.root.CFrame.LookVector:Dot(V(g.dx,0,g.dz))*rig.velocity< -1.08
    if a.finished then
        phase="finish"
        a.finishAge=0
        a.adjustedTime=a.adjustedTime or a.finished+a.timePenalty
        for _,car in ipairs(opponents) do
            car.draw(CFrame.new(0,-2000,0),car.s,rig.wheels,0,0)
        end
        if not remote and not a.failed then
            local clean=true
            for _,row in ipairs(a.records) do if not row.valid then clean=false end end
            link.note=Career.reward(link.data,c.id,a.mode,a.adjustedTime,clean)
        elseif a.failed and #a.records<a.laps then link:send("cancel") end
        held={}
        rig.s.firing=false
        rig.speed=0 rig.velocity=0 rig.s.speed=0 rig.s.rpm=3000 rig.s.gas=0
    elseif W.enter(a,lap,pos,rig.s) then
        options.pitMenu=false
        toast("AUTOMATIC PIT STOP",1.3)
        rig.s.firing=false rig.s.crash=nil rig.s.gas=0
        rig.s.wallLatch=nil rig.s.contactX=nil rig.s.contactZ=nil
    end
end
run.PreSimulation:Connect(function(dt)
    simulate(math.min(.12,dt))
end)
local delay,boostPull=0,0
-- Orbit around the current position. Only the view can trail the heading.
local followed,previousHeading,lag,lastView=nil,0,0,0
local function chaseHeading(s,dt)
    local heading=s.heading
    local change=(heading-previousHeading+math.pi)%(2*math.pi)-math.pi
    if followed~=s or lastView~=options.camera or phase=="grid" or phase=="finish" or s.speed<1
        or math.abs(change)>math.rad(14) or dt>.15 then
        lag=0
    elseif dt>0 then
        -- Integrate a linear heading change across the frame, including +/- pi.
        -- Let the nose rotate into view on a sustained bend. Recenter promptly
        -- on release or an S-bend without carrying the old orbit into the next turn.
        local returning=s.yaw==0 or change*lag<0
        local tau=options.high and .065 or (returning and .09 or .145)
        local decay=math.exp(-dt/tau)
        local limit=math.rad(options.high and 2.8 or 6.4)
        lag=math.clamp(lag*decay+change*(1-decay)*tau/dt,-limit,limit)
    end
    followed,previousHeading,lastView=s,heading,options.camera
    return heading-lag
end
run:BindToRenderStep("FormulaCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
    local renderDt=dt
    if options.paused then dt=0 end
    local cf=rig.root.CFrame
    livery(phase=="grid" and link.room and options.previewPaint or phase=="grid" and options.page=="shop" and Career.finishes[options.confirm] or Career.style(link.data))
    draw(cf,rig.s,rig.wheels,rig.velocity,dt)
    crew(a.pitRun)
    if a.mode==7 then
        for i,peer in ipairs(link.peers) do
            local car=opponents[i]
            if peer.seen and not peer.gone and not peer.stale and not peer.flag and phase~="finish" then
                car.s.delta=peer.delta or 0
                car.s.brake=peer.brake or 0
                car.s.firing=peer.boost or false
                local p={x=peer.x,z=peer.z,dx=math.cos(peer.h),dz=math.sin(peer.h)}
                local dx,dz=peer.x-cf.Position.X/U,peer.z-cf.Position.Z/U
                if dx*dx+dz*dz>9 and not peer.rank then
                    car.draw(spawnFrame(p),car.s,rig.wheels,peer.speed,dt)
                else car.draw(CFrame.new(0,-2000,0),car.s,rig.wheels,0,dt) end
            elseif peer.gone or peer.flag or peer.stale then car.draw(CFrame.new(0,-2000,0),car.s,rig.wheels,0,dt) end
        end
    end
    effects(rig.s,cf,options.reduce)
    wake(rig.s,a.wet or 0,options.reduce,dt)
    for i,bot in ipairs(a.bots) do
        local car=opponents[i]
        car.s.brake=bot.braking and 1 or 0
        car.s.delta=bot.delta
        car.s.firing=bot.firing
        if phase~="finish" and phase~="grid" then
            if bot.finish and a.elapsed-bot.finish>3 then
                if not bot.hidden then
                    car.draw(CFrame.new(0,-2000,0),car.s,rig.wheels,0,0)
                    bot.hidden=true
                end
            else
                -- Position/physics remains at full simulation frequency; only
                -- distant rival assemblies reduce their render update rate.
                local dx,dz=bot.p.x-cf.Position.X/U,bot.p.z-cf.Position.Z/U
                local distance=dx*dx+dz*dz
                local interval=distance>180^2 and 1/15 or distance>85^2 and 1/30 or 0
                car.drawTime=(car.drawTime or 0)+dt
                if car.drawTime>=interval then
                    car.draw(spawnFrame(bot.p),car.s,rig.wheels,bot.speed,car.drawTime)
                    car.drawTime=0
                end
            end
        end
    end
    local front=V(math.cos(rig.s.heading),0,math.sin(rig.s.heading))
    local angle=chaseHeading(rig.s,dt)
    local behind=V(math.cos(angle),0,math.sin(angle))
    local lift=options.high and 4.15 or 1.78
    boostPull=boostPull+((rig.s.firing and not options.reduce and 1 or 0)-boostPull)*(1-math.exp(-dt*7))
    local back=(options.high and 10.4 or 5.15)+boostPull*.38
    local view=cf.Position+(V(0,lift,0)-behind*back)*U
    -- Bias framing toward the turn, keeping the car on the outside of the image.
    local ahead=options.high and (behind*.7+front*.3) or (behind*.42+front*.58)
    local aim=cf.Position+(ahead*(options.high and 6 or 5.55)+V(0,options.high and .19 or -.49,0))*U
    local target=(options.high and 56 or 48)+math.clamp(rig.speed/90,0,1)*(options.high and 14 or 7)+boostPull*6
    if options.camera==3 then
        -- Driver eye line, ahead of the helmet mesh and behind the halo.
        view=cf.Position+(front*.48+V(0,.62,0))*U
        aim=view+(front*18+V(0,-.36,0))*U
        target=72+math.clamp(rig.speed/90,0,1)*5+boostPull*3
    elseif options.camera==4 then
        -- Front bumper lens, just above the wing and clear of the nose mesh.
        view=cf.Position+(front*2.89+V(0,.27,0))*U
        aim=view+(front*18+V(0,-.30,0))*U
        target=68+math.clamp(rig.speed/90,0,1)*7+boostPull*3
    end
    local compress,sideways,rise=Effects.offset(rig.s,options.camera)
    if compress>0 then
        local offset=(front*compress+cf.RightVector*sideways)*U
        view=view+offset+V(0,rise*U,0)
        aim=aim+offset-V(0,rise*.7*U,0)
    end
    if a.pitRun and a.pitRun.phase=="BOX" then
        view=cf.Position+(front*3.95-cf.RightVector*4.6+V(0,2.05,0))*U
        aim=cf.Position+V(0,.15*U,0)
        target=43
    elseif phase=="finish" then
        local side=cf.RightVector
        local u=options.reduce and 1 or math.min(1,(a.finishAge or 0)/3.5)
        u=u*u*(3-2*u)
        view=cf.Position+(front*(7.2-2.4*u)-side*(3.2+1.8*u)+V(0,2.35-1.15*u,0))*U
        aim=cf.Position+((front+side)*1.32+V(0,.38,0))*U
        target=math.clamp(math.deg(2*math.atan(.74*cam.ViewportSize.Y/math.max(1,cam.ViewportSize.X))),43,95)
    elseif phase=="grid" then
        local side=cf.RightVector
        view=cf.Position+(front*5.05+side*(-4.85+math.sin(elapsed*.33)*.48)+V(0,1.30,0))*U
        local size=cam.ViewportSize
        local aspect=math.max(.55,size.X/math.max(1,size.Y))
        -- Leave the left side of the grid for setup controls, also at 4:3.
        aim=cf.Position+V(0,.30*U,0)+(front+side)*1.46*U
        target=math.clamp(math.deg(2*math.atan(.70/aspect)),42,95)
        if options.page=="live" and link.room then
            aim=cf.Position+V(0,.30*U,0)-(front+side)*1.52*U
            target=math.clamp(math.deg(2*math.atan(.90/aspect)),49,95)
        end
    end
    cam=workspace.CurrentCamera
    if not cam then return end
    cam.CameraType=Enum.CameraType.Scriptable
    cam.CFrame=CFrame.lookAt(view,aim)
    cam.Focus=cf
    cam.FieldOfView=cam.FieldOfView+(target-cam.FieldOfView)*(1-math.exp(-dt*8))
    local tone=W.signal(a,phase,count)
    if signals then signals(tone) end
    rays.Enabled=not options.reduce and (a.wet or 0)<.4
    screen(dt,cam,c,a.wet or 0,boostPull,options.reduce)
    options.lastLapHold=a.lastLapAt and elapsed-a.lastLapAt<2.3
    options.audio=motor(rig.s,tone,options.mute or options.paused,a,dt,options.camera)
    delay=delay+renderDt
    if delay>=1/30 then
        delay=delay%(1/30)
        local active=phase=="race" or phase=="practice"
        local station=Line.station(c,a.progress,cf.Position.X/U,cf.Position.Z/U)
        guide(station,rig.speed,options.line and active and not options.test and not a.pitRun and rig.s.surface~="PitLane")
        local status
        if options.rolling then status=mobile and "HOLD GAS    /    220 KM/H" or "UP    /    FLYING START    220 KM/H"
        elseif a.pitRun then status=a.pit>0 and string.format("SERVICE   %.1f",a.pit) or "PIT LANE   /   LIMITER"
        elseif a.noticeEnd and a.elapsed<a.noticeEnd then status=a.notice
        elseif elapsed<expiry then status=message
        elseif trialAngle then status=mobile and "HOLD GAS TO TEST" or "HOLD UP TO TEST"
        elseif options.test then status=nil
        elseif not lap.running then status=mobile and "HOLD GAS TO DRIVE" or "PRESS W / UP TO DRIVE"
        elseif wrong then status="WRONG WAY"
        elseif missed then status=mobile and "MISSED GATE   /   RESET" or "MISSED GATE   /   PRESS R"
        elseif rig.s.wall>0 then status="WALL CONTACT"
        elseif rig.s.impact and rig.s.impact.kind=="car" and rig.s.impact.age<.32 then status="CAR CONTACT"
        elseif lap.trackContact==false then status="TRACK LIMITS   /   INVALID"
        elseif not rig.road or (rig.s.offroad or 0)>0 then status="RUNOFF   /   GRIP REDUCED"
        elseif (phase=="race" or phase=="practice") and lap.lap<a.laps and a.servicedLap~=lap.lap
            and a.progress%c.length>c.length-380 then
            local plan=W.advice(a,c,lap)
            status=plan.reason and ("BOX   /   "..plan.reason.."   •   "..W.tyres[plan.tyre].."   [I]") or "PIT ENTRY   •   AUTO SERVICE"
        elseif not lap.valid then status="INVALID LAP"
        elseif a.wear>=.8 then status="TYRES WORN   •   PIT"
        elseif a.rules and a.fuel<=.4 then status=lap.lap<a.laps and "LOW FUEL    /    BOX THIS LAP" or "LOW FUEL"
        elseif a.draft then status="SLIPSTREAM"
        elseif rig.s.firing then status="BOOST"
        end
        hud:update(rig,lap,{x=cf.Position.X/U,z=cf.Position.Z/U},status,a,phase,count,options)
    end
end)

-- Announce readiness only after the camera, route loader and HUD exist.
link:send("boot")
