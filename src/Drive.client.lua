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
local held,touches={},{}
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
local function press(action)
    if action=="reset" then reset(false)
    elseif action=="new" then reset(true)
    elseif action=="debug" then hud:toggle()
    elseif action=="camera" then highCam=not highCam
    elseif action then held[action]=true end
end
local function beginTouch(t,a)
    touches[t]=a
    press(a)
end
local mobile=input.TouchEnabled and not input.KeyboardEnabled
hud=Hud.new(c,players.LocalPlayer,mobile,beginTouch)
local keys={W="gas",S="brake",A="left",D="right",Space="boost",R="reset",X="new",H="debug",C="camera"}
input.InputBegan:Connect(function(t,processed)
    if not processed and t.UserInputType==Enum.UserInputType.Keyboard then press(keys[t.KeyCode.Name]) end
end)
input.InputEnded:Connect(function(t)
    local a=touches[t] or keys[t.KeyCode.Name]
    if a then held[a]=false end
    touches[t]=nil
end)
input.WindowFocusReleased:Connect(function() held={} touches={} end)
input.TextBoxFocused:Connect(function() held={} end)
local function flag(a) return held[a] and 1 or 0 end
run.PreSimulation:Connect(function(dt)
    if held.gas then lap.running=true end
    rig:step(dt,flag("gas"),flag("brake"),flag("right")-flag("left"),held.boost)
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
local delay=0
run:BindToRenderStep("FormulaCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
    local cf=rig.root.CFrame
    draw(cf,rig.s,rig.wheels,rig.velocity,dt)
    local flat=V(cf.LookVector.X,0,cf.LookVector.Z)
    local yaw=math.atan2(flat.Z,flat.X)
    if heading==nil then heading=yaw end
    local delta=(yaw-heading+math.pi)%(2*math.pi)-math.pi
    heading=heading+delta*(1-math.exp(-dt*13))
    local front=V(math.cos(heading),0,math.sin(heading))
    local lift=highCam and 4.5 or 2.32
    local back=highCam and 9.5 or 7.55
    local view=cf.Position+(V(0,lift,0)-front*back)*U
    local aim=cf.Position+(front*(highCam and 5.7 or 8.5)+V(0,.16,0))*U
    cam=workspace.CurrentCamera
    if not cam then return end
    cam.CameraType=Enum.CameraType.Scriptable
    cam.CFrame=CFrame.lookAt(view,aim)
    cam.Focus=cf
    local target=63+math.clamp(rig.velocity/90,0,1)*10+(rig.s.firing and 5 or 0)
    cam.FieldOfView=cam.FieldOfView+(target-cam.FieldOfView)*(1-math.exp(-dt*6))
    delay=delay+dt
    if delay>=1/45 then
        local status=nil
        if os.clock()<expiry then status=message
        elseif not lap.running then status=mobile and "HOLD GAS TO DRIVE" or "PRESS W TO DRIVE"
        elseif wrong then status="WRONG WAY"
        elseif missed then status=mobile and "MISSED GATE   /   RESET" or "MISSED GATE   /   PRESS R"
        elseif not lap.valid then status="PRACTICE   /   INVALID LAP"
        elseif not rig.road then status="OFF TRACK" end
        hud:update(rig,lap,{x=cf.Position.X/U,z=cf.Position.Z/U},status)
        delay=0
    end
end)
