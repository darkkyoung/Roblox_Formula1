local players=game:GetService("Players")
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local lighting=game:GetService("Lighting")
local pack=game:GetService("ReplicatedStorage"):WaitForChild("DrivingLab")
local function get(name) return require(pack:WaitForChild(name)) end
local d,c,scene=get("Dynamics"),get("Circuit"),get("Scenery")
local Rig,Body,Hud=get("Rig"),get("Body"),get("Hud")
local U=1/.28
local V=Vector3.new
local function spawnFrame(p) return scene.frame(p)*CFrame.new(0,(d.height+.018)*U,0) end
local cam=workspace.CurrentCamera
while not cam do run.RenderStepped:Wait() cam=workspace.CurrentCamera end
cam.CameraType=Enum.CameraType.Scriptable
workspace.Gravity=d.g*U
lighting.ClockTime=15.4
lighting.Brightness=2.2
lighting.OutdoorAmbient=Color3.fromRGB(141,151,164)
lighting.FogColor=Color3.fromRGB(184,215,231)
lighting.FogStart=1200
lighting.FogEnd=3500
local preview=workspace:FindFirstChild("StudioPreview")
if preview then preview:Destroy() end
local road=scene.build(c)
local draw=Body.build(scene,d)
local rig=Rig.new(d,road,spawnFrame(c.points[1]))
rig.capacity=d.boostSeconds
local lap=c.new()
local held={}
local hud,heading
local previous=rig.root.Position/U
local message,expiry="",0
local highCam=false
local flip=0
local function toast(msg)
    message=msg
    expiry=os.clock()+2.1
end
local function reset(fresh)
    local p=c.points[1]
    if fresh then
        local best=lap.best
        lap=c.new()
        lap.best=best
        toast("NEW RUN")
    else
        if lap.index>1 then p=c.gates[lap.index-1] end
        lap.valid=false
        toast("RECOVERED   /   LAP INVALID")
    end
    rig:reset(spawnFrame(p),fresh)
    previous=rig.root.Position/U
    heading=nil
    flip=0
end
local function press(action,source)
    if action=="reset" then reset(false)
    elseif action=="new" then reset(true)
    elseif action=="debug" then hud:toggle()
    elseif action=="camera" then highCam=not highCam
    elseif action then held[source]=action end
end
local function beginTouch(t,a)
    press(a,t)
end
local mobile=input.TouchEnabled and not input.KeyboardEnabled
hud=Hud.new(c,players.LocalPlayer,mobile,beginTouch)
local keys={W="gas",Up="gas",S="brake",Down="brake",A="left",Left="left",D="right",Right="right",
    Space="boost",LeftControl="boost",RightControl="boost",R="reset",X="new",H="debug",C="camera"}
input.InputBegan:Connect(function(t,processed)
    if not processed and t.UserInputType==Enum.UserInputType.Keyboard then press(keys[t.KeyCode.Name],t.KeyCode.Name) end
end)
input.InputEnded:Connect(function(t)
    if t.UserInputType==Enum.UserInputType.Keyboard then held[t.KeyCode.Name]=nil else held[t]=nil end
end)
input.WindowFocusReleased:Connect(function() held={} end)
input.TextBoxFocused:Connect(function() held={} end)
local function flag(action)
    for _,a in pairs(held) do if a==action then return 1 end end
    return 0
end
run.PreSimulation:Connect(function(dt)
    local gas,brake,boost=flag("gas"),flag("brake"),flag("boost")
    if gas>0 then lap.running=true end
    rig:step(dt,gas,brake,flag("right")-flag("left"),boost>0)
end)
local wrong,missed=false,false
run.PostSimulation:Connect(function(dt)
    local root=rig.root
    local pos=root.Position/U
    if root.CFrame.UpVector.Y<.38 then flip=flip+dt else flip=0 end
    if pos.Y< -3 or flip>1.45 then reset(false) return end
    local index=lap.index
    if c.advance(lap,dt,previous.X,previous.Z,pos.X,pos.Z,rig.road) then
        rig.s.boost=d.boostSeconds
        toast("LAP COMPLETE    /    BOOST 100%")
    elseif index>lap.index then
        toast("INVALID LAP    /    NO REFILL")
    end
    previous=pos
    local g=c.gates[lap.index]
    local dx,dz=g.x-pos.X,g.z-pos.Z
    missed=(dx*dx+dz*dz>60*60) or dx*g.dx+dz*g.dz < -2
    wrong=rig.velocity>4 and root.CFrame.LookVector:Dot(V(g.dx,0,g.dz))<-.27
end)
local delay,boostPull=0,0
run:BindToRenderStep("FormulaCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
    local cf=rig.root.CFrame
    draw(cf,rig.s,rig.wheels,rig.velocity,dt)
    local flat=V(cf.LookVector.X,0,cf.LookVector.Z)
    local yaw=math.atan2(flat.Z,flat.X)
    local velocity=rig.root.AssemblyLinearVelocity/U
    local travel=V(velocity.X,0,velocity.Z)
    if travel.Magnitude>4 then
        local moveYaw=math.atan2(travel.Z,travel.X)
        local offset=(moveYaw-yaw+math.pi)%(2*math.pi)-math.pi
        -- Stable chase frame: follow path more than chassis during modest slip.
        -- Cap the look offset in a spin and avoid turning the camera backwards at rest.
        local blend=math.clamp((travel.Magnitude-4)/12,0,1)*.67
        yaw=yaw+math.clamp(offset,-math.rad(65),math.rad(65))*blend
    end
    if heading==nil then heading=yaw end
    local delta=(yaw-heading+math.pi)%(2*math.pi)-math.pi
    heading=heading+delta*(1-math.exp(-dt*9))
    local front=V(math.cos(heading),0,math.sin(heading))
    local lift=highCam and 4.8 or 3.1
    boostPull=boostPull+((rig.s.firing and .75 or 0)-boostPull)*(1-math.exp(-dt*6))
    local back=(highCam and 10 or 8.2)+boostPull
    local view=cf.Position+(V(0,lift,0)-front*back)*U
    local aim=cf.Position+(front*(highCam and 5.7 or 8.5)+V(0,.16,0))*U
    cam=workspace.CurrentCamera
    if not cam then return end
    cam.CameraType=Enum.CameraType.Scriptable
    cam.CFrame=CFrame.lookAt(view,aim)
    cam.Focus=cf
    local target=63+math.clamp(rig.speed/90,0,1)*10+(rig.s.firing and 5 or 0)
    cam.FieldOfView=cam.FieldOfView+(target-cam.FieldOfView)*(1-math.exp(-dt*6))
    delay=delay+dt
    if delay>=1/45 then
        local status=nil
        if os.clock()<expiry then status=message
        elseif not lap.running then status=mobile and "HOLD GAS TO DRIVE" or "PRESS W / UP TO DRIVE"
        elseif wrong then status="WRONG WAY"
        elseif missed then status=mobile and "MISSED GATE   /   RESET" or "MISSED GATE   /   PRESS R"
        elseif not lap.valid then status="PRACTICE   /   INVALID LAP"
        elseif not rig.road then status="OFF TRACK" end
        hud:update(rig,lap,{x=cf.Position.X/U,z=cf.Position.Z/U},status)
        delay=0
    end
end)
