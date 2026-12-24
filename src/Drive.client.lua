local players=game:GetService("Players")
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local lighting=game:GetService("Lighting")
local pack=game:GetService("ReplicatedStorage"):WaitForChild("DrivingLab")
local function get(name) return require(pack:WaitForChild(name)) end
local d,c,scene=get("Dynamics"),get("Circuit"),get("Scenery")
local Rig,Body,Hud,Race=get("Rig"),get("Body"),get("Hud"),get("Race")
local U=1/.28
local V=Vector3.new
local function spawnFrame(p) return scene.frame(p)*CFrame.new(0,d.height*U,0) end
local cam=workspace.CurrentCamera
while not cam do run.RenderStepped:Wait() cam=workspace.CurrentCamera end
cam.CameraType=Enum.CameraType.Scriptable
lighting.ClockTime=15.4
lighting.Brightness=2.2
lighting.OutdoorAmbient=Color3.fromRGB(141,151,164)
lighting.FogColor=Color3.fromRGB(184,215,231)
lighting.FogStart=1200
lighting.FogEnd=3500
local preview=workspace:FindFirstChild("StudioPreview")
if preview then preview:Destroy() end
local road,_,surfaces=scene.build(c)
local surfaceField=get("SurfaceField").new(surfaces)
local wallField=get("WallField").new(c)
local Line=get("RacingLine")
local line=Line.new(c,get("LinePoints"),d)
local guide=get("TrackFX").new(scene,c,line)
local motor=get("Motor").new()
local draw=Body.build(scene,d)
local rig=Rig.new(d,road,wallField,spawnFrame(c.points[1]),surfaceField)
rig.capacity=d.boostSeconds
local opponents={}
for i,spec in ipairs(Race.drivers) do
    opponents[i]={draw=Body.build(scene,d,spec),s=d.new()}
end
local options={hard=true,pro=false,line=true,camera=1,high=false,mute=false}
local views={"CHASE","HIGH CHASE","COCKPIT","NOSE"}
local held,hud={},nil
local a,lap,previous
local phase,count,elapsed="grid",0,0
local message,expiry="",0
local best=nil
local function toast(msg,seconds)
    message=msg
    expiry=elapsed+(seconds or 1.65)
end
local missed,wrong=false,false
local trialAngle=nil
local function start(mode)
    trialAngle=nil
    missed,wrong=false,false
    held={}
    phase=mode
    count=mode=="lights" and 3 or 0
    elapsed=0 expiry=0
    lap=c.new()
    if mode=="practice" then lap.best=best end
    rig:reset(spawnFrame(c.points[1]),true)
    previous=rig.root.Position/U
    a=Race.new(c,mode=="practice",options.hard,options.pro)
    for i,car in ipairs(opponents) do
        car.s=d.new()
        car.drawTime=0
        local frame=a.bots[i] and spawnFrame(a.bots[i].p) or CFrame.new(0,-2000,0)
        car.draw(frame,car.s,rig.wheels,0,0)
    end
end
start("grid")
local function recover()
    if phase~="race" and phase~="practice" then return end
    trialAngle=nil
    local p=lap.index==1 and c.points[1] or c.gates[lap.index-1]
    rig:reset(spawnFrame(p),false)
    previous=rig.root.Position/U
    a.progress=Race.project(c,lap,previous)
    lap.valid=false
    if phase=="race" then
        a.recovery=1.25
        toast("RECOVERY    +1.25 s")
    else toast("RECOVERED   /   LAP INVALID") end
end
-- Preview only. Use the existing practice session and physics, with a
-- reproducible rolling start. Never interrupt a running race or record a PB.
local function stageContact(angle)
    start("practice")
    trialAngle=angle
    local rad=math.rad(angle)
    local pose={x=10,z=-4,dx=math.cos(rad),dz=math.sin(rad)}
    rig:reset(spawnFrame(pose),true)
    previous=rig.root.Position/U
    a.progress=Race.project(c,lap,previous)
    lap.valid=false
end
local function press(action,source)
    if phase=="grid" and type(action)=="number" then stageContact(action)
    elseif action=="new" then start("grid")
    elseif action=="reset" then recover()
    elseif action=="debug" then hud:toggle()
    elseif action=="camera" then
        options.camera=options.camera%#views+1
        options.high=options.camera==2
        if phase=="practice" or phase=="race" then toast(views[options.camera],.8) end
    elseif action=="line" then options.line=not options.line
    elseif action=="mute" then options.mute=not options.mute
    elseif action=="tyre" and phase=="grid" then options.hard=not options.hard
    elseif action=="level" and phase=="grid" then options.pro=not options.pro
    elseif action=="practice" and (phase=="grid" or phase=="finish") then start("practice")
    elseif action=="race" and (phase=="grid" or phase=="finish") then start("lights")
    elseif action=="gas" or action=="brake" or action=="boost" or action=="left" or action=="right" then
        if phase=="grid" and action=="gas" then start("lights") end
        held[source]=action
    end
end
local mobile=input.TouchEnabled and not input.KeyboardEnabled
hud=Hud.new(c,players.LocalPlayer,mobile,function(t,action) press(action,t) end)
local keys={W="gas",Up="gas",S="brake",Down="brake",A="left",Left="left",D="right",Right="right",
    Space="boost",LeftControl="boost",RightControl="boost",R="reset",X="new",H="debug",C="camera",
    One=15,Two=45,Three=90,G="line",T="tyre",B="level",P="practice",Return="race",M="mute"}
input.InputBegan:Connect(function(t,processed)
    if t.UserInputType~=Enum.UserInputType.Keyboard then return end
    local name=t.KeyCode.Name
    if not processed then press(keys[name],name) end
end)
input.InputEnded:Connect(function(t)
    if t.UserInputType==Enum.UserInputType.Keyboard then held[t.KeyCode.Name]=nil else held[t]=nil end
end)
input.WindowFocusReleased:Connect(function() held={} end)
input.TextBoxFocused:Connect(function() held={} end)
local function flag(action)
    for _,v in pairs(held) do if v==action then return 1 end end
    return 0
end
local function simulate(dt)
    elapsed=elapsed+dt
    if phase=="grid" or phase=="finish" then return end
    if phase=="lights" then
        count=count-dt
        if count>0 then return end
        dt=-count
        phase="race"
        lap.running=true
        toast("GO",.78)
    end
    if dt<=0 then return end
    local gas=flag("gas")
    if gas>0 then
        if trialAngle then
            rig.s.speed=165/3.6
            trialAngle=nil
        end
        lap.running=true
    end
    if not lap.running then return end
    Race.tune(a,rig.s)
    if a.pit>0 or (a.recovery or 0)>0 then
        a.recovery=math.max(0,(a.recovery or 0)-dt)
        rig.speed=0 rig.velocity=0
        rig.s.speed=0 rig.s.firing=false rig.s.gas=0 rig.s.yaw=0 rig.s.delta=0
        rig.s.rpm=3000 rig.s.gear=1
    else
        rig:step(dt,gas,flag("brake"),flag("right")-flag("left"),flag("boost")>0)
    end
    if not rig.grounded then recover() end
    local pos=rig.root.Position/U
    local prior,oldTime=lap.lap,lap.time
    local valid=c.advance(lap,dt,previous.X,previous.Z,pos.X,pos.Z,rig.road)
    if lap.lap>prior then
        a.records[prior]={time=oldTime+dt-lap.time,valid=valid}
        rig.s.boost=d.boostSeconds
        if valid then
            if a.practice then best=lap.best end
            toast("LAP COMPLETE    /    BOOST 100%")
        else toast("INVALID LAP    /    BOOST REFILLED") end
    end
    Race.tick(a,c,lap,pos,rig.s,dt,(pos-previous).Magnitude)
    previous=pos
    local g=c.gates[lap.index]
    local dx,dz=g.x-pos.X,g.z-pos.Z
    missed=(dx*dx+dz*dz>60*60) or dx*g.dx+dz*g.dz < -2
    wrong=rig.velocity>4 and rig.root.CFrame.LookVector:Dot(V(g.dx,0,g.dz))<-.27
    if a.finished then
        phase="finish"
        held={}
        rig.s.firing=false
        rig.speed=0 rig.velocity=0 rig.s.speed=0 rig.s.rpm=3000 rig.s.gas=0
    elseif Race.service(a,lap,pos,rig.s) then
        rig.s.firing=false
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
    local cf=rig.root.CFrame
    draw(cf,rig.s,rig.wheels,rig.velocity,dt)
    for i,bot in ipairs(a.bots) do
        local car=opponents[i]
        car.s.brake=bot.braking and 1 or 0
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
    local lift=options.high and 5.3 or 2.68
    boostPull=boostPull+((rig.s.firing and 1 or 0)-boostPull)*(1-math.exp(-dt*7))
    local back=(options.high and 10.4 or 7.35)+boostPull
    local view=cf.Position+(V(0,lift,0)-behind*back)*U
    -- Bias framing toward the turn, keeping the car on the outside of the image.
    local ahead=options.high and (behind*.7+front*.3) or (behind*.42+front*.58)
    local aim=cf.Position+(ahead*(options.high and 6 or 5.55)+V(0,options.high and .19 or .12,0))*U
    local target=60+math.clamp(rig.speed/90,0,1)*(options.high and 11 or 10)+boostPull*5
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
    if phase=="grid" or phase=="finish" then
        local side=cf.RightVector
        view=cf.Position+(front*4.7+side*(-4.6+math.sin(elapsed*.33)*.65)+V(0,1.45,0))*U
        aim=cf.Position+V(0,.29*U,0)+(front+side)*1.25*U
        target=42
    end
    cam=workspace.CurrentCamera
    if not cam then return end
    cam.CameraType=Enum.CameraType.Scriptable
    cam.CFrame=CFrame.lookAt(view,aim)
    cam.Focus=cf
    cam.FieldOfView=cam.FieldOfView+(target-cam.FieldOfView)*(1-math.exp(-dt*8))
    local tone=phase=="lights" and math.ceil(count) or phase=="race" and a.elapsed<.6 and 4 or 0
    options.audio=motor(rig.s,tone,options.mute)
    delay=delay+dt
    if delay>=1/30 then
        delay=delay%(1/30)
        local active=phase=="race" or phase=="practice"
        local station=Line.station(c,a.progress,cf.Position.X/U,cf.Position.Z/U)
        guide(station,rig.speed,options.line and active)
        local status
        if a.pit>0 then status=string.format("TYRE CHANGE   %.1f",a.pit)
        elseif elapsed<expiry then status=message
        elseif trialAngle then status=string.format("%d°  WALL TEST    /    UP TO START",trialAngle)
        elseif not lap.running then status=mobile and "HOLD GAS TO DRIVE" or "PRESS W / UP TO DRIVE"
        elseif wrong then status="WRONG WAY"
        elseif missed then status=mobile and "MISSED GATE   /   RESET" or "MISSED GATE   /   PRESS R"
        elseif rig.s.wall>0 then status="WALL CONTACT"
        elseif not rig.road or (rig.s.offroad or 0)>=.5 then status="OFF TRACK"
        elseif phase=="race" and lap.lap<Race.laps and a.servicedLap~=lap.lap
            and a.progress%c.length>c.length-230 then status="PIT RIGHT    /    BELOW 100 KM/H"
        elseif a.draft then status="SLIPSTREAM"
        elseif rig.s.firing then status="BOOST"
        elseif not lap.valid then status="INVALID LAP" end
        hud:update(rig,lap,{x=cf.Position.X/U,z=cf.Position.Z/U},status,a,phase,count,options)
    end
end)
