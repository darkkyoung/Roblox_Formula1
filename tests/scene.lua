-- Minimal Roblox geometry and event harness, for source-level smoke tests and edit preview.
-- This is not a solver. Ground checks use a flat raycast substitute.
math.clamp=function(v,a,b) return math.max(a,math.min(v,b)) end
local vec={}
local function V(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},vec) end
vec.__add=function(a,b) return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
vec.__sub=function(a,b) return V(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
vec.__unm=function(a) return V(-a.X,-a.Y,-a.Z) end
vec.__mul=function(a,b) return V(a.X*b,a.Y*b,a.Z*b) end
vec.__div=function(a,b) return a*(1/b) end
function vec:Cross(b) return V(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X) end
function vec:Dot(b) return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
vec.__index=function(a,k)
    if k=="Unit" then return a/a.Magnitude elseif k=="Magnitude" then return math.sqrt(a:Dot(a)) else return vec[k] end
end
Vector3={new=V}
local cf={}
cf.__index=cf
local function frame(p,x,y,z) return setmetatable({Position=p,RightVector=x,UpVector=y,LookVector=-z},cf) end
local xx,yy,zz=V(1,0,0),V(0,1,0),V(0,0,1)
function cf:vec(q) return self.RightVector*q.X+self.UpVector*q.Y-self.LookVector*q.Z end
function cf:PointToWorldSpace(q) return self.Position+self:vec(q) end
function cf:PointToObjectSpace(q)
    q=q-self.Position
    return V(q:Dot(self.RightVector),q:Dot(self.UpVector),-q:Dot(self.LookVector))
end
cf.__mul=function(a,b)
    return frame(a:PointToWorldSpace(b.Position),a:vec(b.RightVector),a:vec(b.UpVector),a:vec(-b.LookVector))
end
CFrame={fromMatrix=frame}
function CFrame.new(x,y,z) return frame(type(x)=="table" and x or V(x,y,z),xx,yy,zz) end
function CFrame.lookAt(p,q)
    local f=(q-p).Unit
    local x=f:Cross(yy).Unit
    return frame(p,x,x:Cross(f),-f)
end
function CFrame.Angles(x,y,z)
    local s,c=math.sin,math.cos
    return frame(V(),xx,V(0,c(x),s(x)),V(0,-s(x),c(x)))*
           frame(V(),V(c(y),0,-s(y)),yy,V(s(y),0,c(y)))*
           frame(V(),V(c(z),s(z),0),V(-s(z),c(z),0),zz)
end
local function dummy(...) return {...} end
local function event() return {Connect=function(self,f) self.call=f end} end
local function enum() return setmetatable({},{__index=function(_,k) return k end}) end
Enum=setmetatable({RenderPriority={Camera={Value=200}}},{__index=function() return enum() end})
Color3={fromHex=function(c) assert(#c==6) return c end,fromRGB=dummy}
UDim2={fromScale=dummy,fromOffset=dummy,new=dummy}
UDim={new=dummy}
Vector2={new=dummy}
Random={new=function(seed)
    local n=seed
    return {NextNumber=function(_,a,b) n=n*48271%2147483647 return a+(b-a)*n/2147483647 end}
end}
PhysicalProperties={new=dummy}
RaycastParams={new=dummy}
local parts,labels,widgets={},{},{}
local function make(cls)
    local it={ClassName=cls,Name=cls,InputBegan=event(),Activated=event()}
    if cls=="ScreenGui" or cls=="Frame" or cls=="TextLabel" or cls=="TextButton" or cls=="UIScale" or cls=="UICorner" then widgets[#widgets+1]=it end
    function it:Destroy() self.destroyed=true end
    function it:PivotTo(f) self.frame=f end
    function it:GetVelocityAtPosition() return self.AssemblyLinearVelocity end
    if cls=="TextLabel" or cls=="TextButton" then labels[#labels+1]=it end
    if cls=="Part" or cls=="WedgePart" then
        it.AssemblyMass=800/21.952
        parts[#parts+1]=it
    end
    return setmetatable(it,{__index=function(t,k) if k=="Position" then return t.CFrame.Position end end})
end
Instance={new=make}
workspace={CurrentCamera={FieldOfView=70,ViewportSize=V(1440,900,0)},FindFirstChild=function() end}
function workspace:Raycast(p,d)
    if p.Y< -d.Y and not self.noGround then return {Position=V(p.X,0,p.Z),Distance=p.Y,Normal=yy,Instance={Name=self.surface or "Asphalt"}} end
end
function workspace:Spherecast(p,r,dir,params)
    assert(r>0 and dir.Magnitude>0 and params.FilterDescendantsInstances[1].Name=="CollisionBarriers")
    if self.wall then return {Distance=0,Normal=V(-1,0,0),Instance={Name="Barrier",CFrame=CFrame.lookAt(V(),zz)}} end
end
local run={PreSimulation=event(),PostSimulation=event(),BindToRenderStep=function(self,n,i,f) self.draw=f end}
local input={KeyboardEnabled=true,TouchEnabled=false,InputBegan=event(),InputEnded=event(),WindowFocusReleased=event(),TextBoxFocused=event()}
function input:GetFocusedTextBox() return self.focusedTextBox end
local cas={}
function cas:BindActionAtPriority(name,callback,touch,priority,key)
    assert(name=="FormulaPause" and not touch and priority==3000 and key=="O")
    self.callback=callback
end
local function child(_,k) return k end
local pack={WaitForChild=child,FindFirstChild=function() end}
local services={ContextActionService=cas,RunService=run,Players={LocalPlayer={WaitForChild=child}},UserInputService=input,Lighting={},
    ReplicatedStorage={FindFirstChild=function() end,WaitForChild=function() return pack end}}
game={GetService=function(_,k) return assert(services[k]) end}
local testRig,session,activeLap
require=function(k)
    local module=dofile("src/"..k..".lua")
    if k=="Circuit" then
        local function instrument(course)
            local new,route=course.new,course.route
            course.new=function(...) activeLap=new(...) return activeLap end
            course.route=function(...) return instrument(route(...)) end
            return course
        end
        instrument(module)
    end
    if k=="Race" then
        local original=module.new
        module.new=function(...) session=original(...) return session end
    end
    if k=="Rig" then
        local original=module.new
        module.new=function(...) testRig=original(...) return testRig end
    end
    return module
end
local liveRun=(arg[2]=="live26" or arg[2]=="live27") and dofile("tests/"..arg[2]..".lua")(services,event,widgets)
dofile("src/Lab.server.lua")
dofile("src/Drive.client.lua")
local function frames()
    for i=1,3 do run.PreSimulation.call(1/60) run.draw(1/60) end
end
frames()
if liveRun then liveRun(function() return session,testRig end) return end
-- Inspect the actual HUD hierarchy and effective scaled bounds in the test client.
local function layout(width,height,outfile)
    workspace.CurrentCamera.ViewportSize=V(width,height,0)
    for i=1,3 do run.draw(1/60) end
    local gui,scales,corners,panels=nil,{},{},{}
    for _,v in ipairs(widgets) do
        if v.Name=="Race Instruments" then gui=v end
        if v.ClassName=="UIScale" then scales[v.Parent]=v.Scale end
        if v.ClassName=="UICorner" then corners[v.Parent]=v.CornerRadius[2] end
    end
    local rects={[gui]={x=0,y=0,w=width,h=height,s=1}}
    local output=outfile and assert(io.open(outfile,"w"))
    for _,v in ipairs(widgets) do
        local parent=rects[v.Parent]
        if parent and v.Visible~=false and v.Size and v.ClassName~="SurfaceGui" and v.BackgroundTransparency then
            local pos,size,anchor=v.Position,v.Size,v.AnchorPoint or {0,0}
            local s=parent.s*(scales[v] or 1)
            local function offset(p,axis)
                if #p==2 then return p[axis]*parent.s end
                return p[axis*2]*parent.s+p[axis*2-1]*(axis==1 and parent.w or parent.h)
            end
            local w,h=size[1]*s,size[2]*s
            local r={x=parent.x+offset(pos,1)-anchor[1]*w,y=parent.y+offset(pos,2)-anchor[2]*h,w=w,h=h,s=s}
            rects[v]=r
            if v.Parent==gui then
                panels[v.Name]=r
                assert(r.x>=-1 and r.y>=-1 and r.x+r.w<=width+1 and r.y+r.h<=height+1,v.Name.." clipped")
            end
            if output then
                output:write(table.concat({r.x,r.y,w,h,(corners[v] or 0)*s,v.Rotation or 0,v.BackgroundColor3,1-v.BackgroundTransparency,
                    v.TextColor3 or "FFFFFF",(v.TextSize or 0)*s,v.TextXAlignment or "Center",v.Font or "-",v.Text or ""},"\t"),"\n")
            end
        end
    end
    if output then output:close() end
    local t,l,g,c,m=panels.LapTiming,panels.Standings,panels.PowerUnit,panels.CarCondition,panels.TrackMap
    if t then
        assert(t.x==l.x and t.w==l.w and t.y+t.h<l.y and l.y+l.h<m.y)
        assert(g.x>t.x+t.w and g.y+g.h<c.y and c.x>m.x+m.w)
        if input.KeyboardEnabled then assert(t.w<=252*.94+.01 and g.w<=294*.94+.01) end
    else
        assert(panels.MainMenu or panels.RaceSettings or panels.RaceResult or panels.LiveLobby or panels.PaintShop or panels.LiveRanking)
    end
end
if arg[2]=="harbor" then
    -- Staged car positions for a repeatable previsualization, never used in the game.
    input.InputBegan.call({UserInputType="Keyboard",KeyCode={Name="Return"}},false)
    for i=1,285 do run.PreSimulation.call(1/60) end
    local c,race=dofile("src/Circuit.lua"),dofile("src/Race.lua")
    local lane=-3.2
    local pos=V(652,.35,lane)/.28
    testRig.root.CFrame=CFrame.lookAt(pos,pos+xx)
    testRig.s.heading=0 testRig.s.boost=testRig.capacity*.64
    testRig.s.gear=5 testRig.s.rpm=10800 testRig.speed=48 testRig.velocity=48
    activeLap.running=true activeLap.lap=2 activeLap.time=10.821 activeLap.best=57.96
    session.fuel=.58*session.fuelLimit session.wear=.28
    for k=0,120 do
        session.elapsed=68.781+(k-120)*.1
        session.progress=c.length+652+(k-120)*4.8
        for i,b in ipairs(session.bots) do
            b.progress=session.progress+({26,-10,-40,-85,-100})[i]
            b.p=race.offset(c,b.progress,i==1 and -1 or b.lane)
        end
        run.draw(.05)
    end
    layout(1600,900,arg[1]..".hud")
end
-- Optional export at the same chase pose the client uses for a rolling start.
-- The default build takes the start menu camera, then continues with all tests.
if arg[2]=="grid" then
    workspace.CurrentCamera.ViewportSize=V(1600,900,0)
    for i=1,90 do run.draw(1/60) end
    layout(1600,900,arg[1]..".hud")
elseif arg[2]=="lineup" then
    -- Photo staging only. Use the same six rigs and paint as the actual grid.
    workspace.CurrentCamera.CFrame=CFrame.lookAt(V(97.7,9.5,-6.84)/.28,V(88.55,.085,-.4)/.28)
    workspace.CurrentCamera.FieldOfView=47
elseif arg[2]=="chase" then
    input.InputBegan.call({UserInputType="Keyboard",KeyCode={Name="F"}},false)
    input.InputBegan.call({UserInputType="Keyboard",KeyCode={Name="Up"}},false)
    for i=1,9 do run.PreSimulation.call(1/60) run.draw(1/60) end
    for i=1,54 do run.draw(1/60) end
end
local captions={}
for _,label in ipairs(labels) do
    if label.Parent and label.Parent.ClassName=="SurfaceGui" then
        captions[label.Parent.Parent]={text=label.Text,color=label.TextColor3}
    end
end
local out=arg[1] and assert(io.open(arg[1],"w"))
local function row(name,col,shape,size,f,part)
    local function flatten(v) return string.format("%.7g %.7g %.7g",v.X,v.Y,v.Z) end
    local caption=captions[part]
    part=part or {}
    if out then out:write(name," ",col," ",shape," ",flatten(size)," ",flatten(f.Position)," ",
        flatten(f.RightVector)," ",flatten(f.UpVector)," ",flatten(-f.LookVector)," ",part.Transparency or 0," ",
        part.Material or "SmoothPlastic"," ",part.CastShadow and "1" or "0"," ",part.Reflectance or 0," ",
        caption and caption.color or "-", " ",caption and caption.text or "-","\n") end
end
row("Camera","000000","Camera",V(),workspace.CurrentCamera.CFrame)
local counts={}
for _,p in ipairs(parts) do
    if p.Transparency~=1 then
        local f=p.Parent.frame and p.Parent.frame*p.CFrame or p.CFrame
        assert(math.abs(f.RightVector.Magnitude-1)<1e-5 and p.Size.X>0 and p.Size.Y>0 and p.Size.Z>0)
        assert(math.max(p.Size.X,p.Size.Y,p.Size.Z)<2048)
        if arg[2]=="lineup" and p.Parent.frame then
            local i=math.floor(f.Position.X*.28/8+.5)+1
            local lane=({0,-3,2.8,-1.9,3.9,-3.6})[i]
            local u=({0,1,-1,-1,0,1})[i]
            local a=(i<=3 and 89.7 or 83.55)-u*.55
            f=CFrame.new(V(a-(i-1)*8,0,u*3.55-lane+(i<=3 and -.6 or .6))/.28)*f
        end
        local name=p.Name
        if arg[2]=="cars" then
            if p.Parent.frame then
                local m=p.Parent.Name
                local i=math.floor(f.Position.X*.28/8+.5)
                local driver=session.bots[6-i]
                local number=driver and driver.spec.number or "01"
                local team=driver and driver.spec.name or "PHILAMENT"
                local lane=driver and driver.spec.lane or 0
                if m=="Front" or m=="Rear" then
                    m=m..(f.Position.Z*.28<lane and "_L" or "_R")
                else m="Body" end
                name=number.."-"..team.."/"..m.."/"..name
                -- Every standalone model has the same local origin.
                f=CFrame.new(V(-i*8,0,-lane)/.28)*f
            else name=nil end
        end
        if name then row(name,p.Color,p.ClassName=="WedgePart" and "Wedge" or p.Shape or "Block",p.Size,f,p) end
        counts[p.Name]=(counts[p.Name] or 0)+1
    end
end
if out then out:close() end
if arg[2] then print("SCENE",arg[2],"FOV",workspace.CurrentCamera.FieldOfView,#parts) return end
local function key(name,down)
    local t={UserInputType="Keyboard",KeyCode={Name=name}}
    if down then input.InputBegan.call(t,false) else input.InputEnded.call(t) end
end
do
    local function panel(name)
        for i=#widgets,1,-1 do if widgets[i].Name==name then return widgets[i] end end
    end
    local function buttonCount(p)
        local n=0
        for _,v in ipairs(widgets) do if v.Parent==p and v.ClassName=="TextButton" then n=n+1 end end
        return n
    end
    assert(panel("MainMenu").Visible and buttonCount(panel("MainMenu"))==7 and not panel("RaceSettings").Visible)
    layout(1430,690) layout(1920,1080)
    key("Tab",true) frames()
    assert(panel("RaceSettings").Visible and not panel("MainMenu").Visible)
    layout(1430,690)
    key("Tab",true) frames()
    assert(panel("MainMenu").Visible and not panel("RaceSettings").Visible)
    for _,cmd in ipairs({"PAINT SHOP","RANKING","MULTIPLAYER    [F2]"}) do
        for _,b in ipairs(widgets) do
            if b.Parent==panel("MainMenu") and b.Text==cmd then b.Activated.call() break end
        end
        frames()
        assert(not panel("MainMenu").Visible)
        layout(1024,768) layout(1430,690)
        key("X",true) frames()
    end
    print("PASS | lobby navigation, shop, rankings, room browser, separate setup")
end
key("T",true) key("B",true) key("Return",true) frames()
assert(not session.hard and session.pro and #session.bots==5)
for i=1,190 do run.PreSimulation.call(1/60) end
assert(session.elapsed>0)
key("I",true) frames()
key("Z",true) frames()
assert(session.service.fill==false and not session.service.repair)
key("Y",true) frames()
assert(session.service.fill)
key("I",true) frames()
layout(1920,1080) layout(1366,768) layout(1024,768) layout(1440,900)
print("PASS | stopwatch above standings, separated corner panels at four desktop sizes")
key("X",true) key("P",true) frames()
assert(session.practice and #session.bots==0)
-- Full input regression. In Studio the registered CAS callback may not
-- actually fire; UserInputService must still toggle when gameProcessed=true.
do
    assert(cas.callback,"CAS binding not exercised")
    local t={UserInputType="Keyboard",KeyCode={Name="O"}}
    local function direct(processed) input.InputBegan.call(t,processed) end
    local function action(state) return cas.callback("FormulaPause",state,t) end
    local function release() input.InputEnded.call(t) action("End") end
    local function panel(name)
        for i=#widgets,1,-1 do if widgets[i].Name==name then return widgets[i] end end
    end
    local function click(parent,name)
        for _,v in ipairs(widgets) do
            if v.Parent==panel(parent) and v.ClassName=="TextButton" and v.Text==name then
                v.Activated.call() return
            end
        end
        error("missing button "..name)
    end
    local function paused(expected)
        frames()
        assert(panel("PauseMenu").Visible==expected,"pause menu visibility")
        assert(panel("PauseShortcut").Visible~=expected,"pause shortcut visibility")
    end
    direct(true) paused(true) release()
    direct(false) paused(false) release()
    -- Both dispatch orders, duplicate Begin/auto-repeat, and CAS-only.
    action("Begin") direct(true) direct(true) paused(true) release()
    direct(false) action("Begin") action("Begin") paused(false) release()
    action("Begin") paused(true) release()
    action("Begin") paused(false) release()
    input.focusedTextBox={}
    direct(true) assert(action("Begin")=="Pass") paused(false) release()
    input.focusedTextBox=nil
    -- Pause at speed: freeze the actual car, timing, tyre, fuel and boost.
    key("Up",true) key("Space",true)
    for _=1,60 do run.PreSimulation.call(1/60) end
    assert(testRig.speed>5 and activeLap.time>0)
    direct(true) paused(true)
    local clock,lapTime,pose,speed,boost,wear,fuel=
        session.elapsed,activeLap.time,testRig.root.Position,testRig.speed,testRig.s.boost,session.wear,session.fuel
    for _=1,120 do run.PreSimulation.call(1/60) run.draw(1/60) end
    assert(session.elapsed==clock and activeLap.time==lapTime and (testRig.root.Position-pose).Magnitude==0
        and testRig.speed==speed and testRig.s.boost==boost and session.wear==wear and session.fuel==fuel)
    release()
    click("PauseMenu","RESUME") paused(false)
    assert(session.elapsed>clock and testRig.s.gas==0 and not testRig.s.firing)
    key("Up",false) key("Space",false)
    click("PauseShortcut","PAUSE  [O]") paused(true)
    direct(false) paused(false) release()
    -- Practice is not dependent on the selected online event.
    local original=session.mode
    session.mode=7
    direct(true) assert(action("Begin")=="Pass") frames()
    assert(not panel("PauseMenu").Visible)
    release() session.mode=original frames()
    print("PASS | pause via processed input, CAS-only, both dispatch orders, duplicate events, textbox, HUD and frozen driving state")
    key("X",true) key("P",true) frames()
end
key("W",true) key("Up",true) frames()
assert(testRig.s.gas==1)
key("W",false) frames()
assert(testRig.s.gas==1)
key("LeftControl",true) frames()
assert(testRig.s.firing)
key("Right",true) frames()
assert(testRig.s.turn==1 and testRig.s.delta>0)
key("Left",true) frames()
assert(testRig.s.turn==0)
key("Down",true) frames()
assert(testRig.s.gas==0 and testRig.s.brake==1 and not testRig.s.firing)
key("Down",false) key("Left",false) key("Right",false) key("LeftControl",false) key("Up",false)
frames()
assert(testRig.s.gas==0 and testRig.s.brake==0 and testRig.s.turn==0)
for _,name in ipairs({"W","Space","D","C","H","R","X"}) do
    key(name,true) frames() key(name,false)
end
key("P",true) key("Up",true) key("RightControl",true) frames()
input.WindowFocusReleased.call()
frames()
assert(testRig.s.gas==0 and not testRig.s.firing)
-- Verify actual integration at speed, wall stop/no penetration and loss-of-ground recovery.
local r=testRig
assert(r.root.Anchored and r.root.CanCollide==false)
key("Up",true)
for i=1,120 do run.PreSimulation.call(1/60) end
assert(r.speed>15)
local before=r.root.Position
local heading=r.s.heading
key("Right",true)
run.PreSimulation.call(1/60)
assert(r.s.heading>heading and r.s.yaw>0)
key("Right",false)
heading=r.s.heading
before=r.root.Position
run.PreSimulation.call(1/60)
local movement=r.root.Position-before
assert(r.s.heading==heading and math.abs(movement:Dot(r.root.CFrame.RightVector))<1e-7)
r:reset(CFrame.lookAt(V(100/.28,0,11/.28),V(100/.28,0,12/.28)),true)
r.s.speed=70
for i=1,6 do r:step(1/120,1,0,0,false) end
assert(r.s.wall>0 and r.speed<15 and r.root.Position.Z*.28<13)
r:reset(CFrame.lookAt(V(),xx),true)
workspace.surface="Grass"
run.PreSimulation.call(1/60)
assert(not r.road and r.s.surface=="Grass")
workspace.surface="Asphalt" workspace.noGround=true
run.PreSimulation.call(1/60)
assert(not r.grounded)
key("Up",false)
workspace.noGround=false
run.PreSimulation.call(1/60)
assert(r.grounded and r.speed==0)
key("Up",false)
assert(counts.Asphalt>500 and counts.Tyre==216 and counts.Bodywork>500 and counts.Spoke==28)
print("PASS | scene + client mock",#parts,"parts",counts.Asphalt,"road segments",counts.Kerb,"kerbs")
-- Exercise the race from lights to results using digital inputs alone on flat test ground.
local track=dofile("src/Circuit.lua")
local director=dofile("src/Race.lua")
director.prepare(track)
key("X",true) key("B",true) key("T",true) key("T",true) key("Up",true)
assert(session.hard and not session.pro)
local refills=0
local limitsExcursion=false
for i=1,60*300 do
    local distance=session.progress
    local goal=track.sample(distance+math.max(10,r.speed*.29))
    local pos=r.root.Position*.28
    local heading=math.atan2(goal.z-pos.Z,goal.x-pos.X)
    local delta=(heading-r.s.heading+math.pi)%(2*math.pi)-math.pi
    key("Right",delta>.009) key("Left",delta<-.009)
    key("Down",r.speed>director.limit(track,distance+3)*.965)
    key("Space",distance%track.length<450)
    -- At the open start straight, move the car all the way outside the line
    -- for one step, then restore its pose. Surface colour alone is not a violation.
    if refills==0 and not limitsExcursion and distance>25 and distance<45 then
        local saved=r.root.CFrame
        local p=saved.Position
        local outside=Vector3.new(p.X,p.Y,10/.28)
        r.root.CFrame=CFrame.lookAt(outside,outside+xx)
        run.PreSimulation.call(1/60)
        assert(not activeLap.valid and activeLap.trackContact==false)
        r.root.CFrame=saved
        limitsExcursion=true
    end
    run.PreSimulation.call(1/60)
    if i%120==0 then run.draw(1/30) end
    if #session.records>refills then
        refills=refills+1
        if refills==2 then assert(session.records[refills].valid) end
        assert((refills~=1 or not session.records[refills].valid) and r.s.boost==r.capacity)
    end
    if session.finished then break end
end
run.draw(1/30)
assert(session.finished and refills==3 and session.rank>=1 and session.rank<=6)
assert(session.strikes>=1)
for frame=1,180 do run.PreSimulation.call(1/60) run.draw(1/60) end
assert(session.final and session.final[session.rank].you)
layout(1024,768) layout(1430,690)
print("PASS | strategy recommendation + manual override, classification, podium and finish camera")
local sum=0
for _,entry in ipairs(session.records) do sum=sum+entry.time end
assert(math.abs(sum-session.finished)<.001)
print(string.format("PASS | keyboard mock, three laps in %.3fs, rank P%d, %d refills (first lap INVALID)",sum,session.rank,refills))
key("Return",true) frames()
assert(not session.finished and #session.records==0 and session.elapsed==0 and session.rank==6)

-- Test the actual render callback with known heading changes, across the +/- pi seam.
local function cameraLag()
    local p=(r.root.Position-workspace.CurrentCamera.CFrame.Position)
    return math.deg((r.s.heading-math.atan2(p.Z,p.X)+math.pi)%(2*math.pi)-math.pi)
end
for _=1,3 do key("C",true) end -- Restore chase after the input checks above.
for _,high in ipairs({false,true}) do
    if high then key("C",true) end
    for _,hz in ipairs({30,60,120}) do
        key("X",true) key("P",true)
        local function drawAt(deg)
            local angle=(math.rad(deg)+math.pi)%(2*math.pi)-math.pi
            r.s.yaw=((angle-r.s.heading+math.pi)%(2*math.pi)-math.pi)*hz
            r.s.heading=angle
            r.s.speed=160/3.6 r.speed=r.s.speed
            local p=r.root.Position
            r.root.CFrame=CFrame.lookAt(p,p+V(math.cos(angle),0,math.sin(angle)))
            run.draw(1/hz)
            assert(r.s.heading==angle)
            assert(math.abs(cameraLag())<=(high and 2.801 or 6.401))
        end
        drawAt(170)
        assert(math.abs(cameraLag())<.001)
        for i=1,hz do
            drawAt(170+44*i/hz)
            assert(cameraLag()>0)
        end
        local lag=cameraLag()
        assert(math.abs(lag-(high and 2.8 or 6.37))<.01)
        -- Heading of the view should point into the bend relative to the orbit.
        local function framing()
            local look=workspace.CurrentCamera.CFrame.LookVector
            return cameraLag()+math.deg((math.atan2(look.Z,look.X)-r.s.heading+math.pi)%(2*math.pi)-math.pi)
        end
        local offset=framing()
        assert(math.abs(offset-(high and .31 or 1.92))<.02)
        for i=1,hz/2 do drawAt(214) end
        assert(math.abs(cameraLag())<.03)
        for i=1,hz/2 do drawAt(214-70*i/hz) end
        assert(cameraLag()<-2.7 and framing()<0)
        -- A direct reversal must cross center within 100 ms at 44 degrees/s.
        for i=1,hz/10 do drawAt(179+44*i/hz) end
        assert(cameraLag()>0 and framing()>0)
        key("R",true) run.draw(1/hz)
        assert(math.abs(cameraLag())<.001)
        print(string.format("PASS | camera high=%s %d Hz, %.2f deg orbit, wrap, release, reverse, recovery",tostring(high),hz,lag))
    end
end

-- Actual circuit wall field, including both sides of every mitered corner.
key("X",true) key("P",true)
local wall=dofile("src/WallField.lua").new(track)
for _,mode in ipairs({3,4}) do
    key("C",true)
    r:reset(CFrame.lookAt(V(),xx),true)
    run.draw(1/60)
    local cam=workspace.CurrentCamera.CFrame
    local p=(cam.Position-r.root.Position)*.28
    assert(math.abs(p.X-(mode==3 and .48 or 2.89))<.00001)
    assert(math.abs(p.Y-(mode==3 and .62 or .27))<.00001)
    assert(cam.LookVector.X>.999 and cam.LookVector.Y<0)
    r.s.heading=math.pi/2
    r.root.CFrame=CFrame.lookAt(V(),zz)
    run.draw(1/60)
    assert(workspace.CurrentCamera.CFrame.LookVector.Z>.999)
end
key("C",true)
run.draw(1/60)
assert(workspace.CurrentCamera.CFrame.Position.Z<r.root.Position.Z)
print("PASS | C cycles chase, high chase, cockpit, nose and back")

-- Compare the analytic footprint with the actual generated barrier rectangles,
-- not only a mock plane or the solver's own signed distance.
local boxes={}
for _,p in ipairs(parts) do
    if p.Name=="Barrier" and p.ClassName=="Part" then
        local f=p.CFrame.LookVector
        boxes[#boxes+1]={x=p.Position.X*.28,z=p.Position.Z*.28,fx=f.X,fz=f.Z,
            l=p.Size.Z*.28/2,w=p.Size.X*.28/2}
    end
end
local function noVisibleOverlap(x,z,angle)
    local fx,fz=math.cos(angle),math.sin(angle)
    local rx,rz=-fz,fx
    x,z=x+.34*fx,z+.34*fz
    for _,b in ipairs(boxes) do
        local dx,dz=x-b.x,z-b.z
        if math.abs(dx)<b.l+3.5 and math.abs(dz)<b.l+3.5 then
            local bx,bz=b.fx,b.fz
            local sx,sz=-bz,bx
            local function separated(ax,az)
                return math.abs(dx*ax+dz*az)>=
                    2.52*math.abs(ax*fx+az*fz)+1.03*math.abs(ax*rx+az*rz)+
                    b.l*math.abs(ax*bx+az*bz)+b.w*math.abs(ax*sx+az*sz)-.001
            end
            assert(separated(fx,fz) or separated(rx,rz) or separated(bx,bz) or separated(sx,sz),"rendered wall overlap")
        end
    end
end
local function trial(face,angle,hz,initial)
    local angleR=math.rad(angle)
    local fx=face.tx*math.cos(angleR)-face.nx*math.sin(angleR)
    local fz=face.tz*math.cos(angleR)-face.nz*math.sin(angleR)
    initial=2.86*math.sin(angleR)+1.03*math.cos(angleR)+.17
    local x,z=face.x+face.tx*face.len*.5+face.nx*initial,
        face.z+face.tz*face.len*.5+face.nz*initial
    local p=V(x/.28,0,z/.28)
    r:reset(CFrame.lookAt(p,p+V(fx,0,fz)),true)
    r.s.speed=70
    local startHeading=r.s.heading
    local keep
    for i=1,math.floor(.9*hz) do
        local v=r.s.speed
        r:step(1/hz,1,0,0,false)
        local pos=r.root.Position*.28
        local rotation=math.abs((r.s.heading-startHeading+math.pi)%(2*math.pi)-math.pi)
        assert(rotation<.64 and r.s.turn==0,"excessive deflection")
        if not r.s.impact then assert(rotation<1e-6) end
        assert(wall:penetration(pos.X,pos.Z,r.s.heading)<.006,"footprint penetrates track wall")
        noVisibleOverlap(pos.X,pos.Z,r.s.heading)
        if r.s.wall>0 and not keep then keep=r.speed/v end
    end
    return assert(keep,string.format("no contact at angle %d, %d Hz, face %.1f %.1f",angle,hz,face.x,face.z))
end
for _,hz in ipairs({30,60,120}) do
    for _,index in ipairs({10,25,31,#track.points+9,#track.points+24,#track.points+30}) do
        for _,angle in ipairs({10,30,60,90}) do
            local keep=trial(wall.faces[index],angle,hz,3.2)
            assert(keep>=0 and keep<1.01,string.format("keep %.5f, face %d, angle %d, hz %d",keep,index,angle,hz))
            if angle>=85 then assert(keep<.25,"head-on not slowed") end
        end
    end
end
-- Directly resolve every visible seam, including the closing seam and hairpin.
for _,face in ipairs(wall.faces) do
    local x,z=face.x+face.nx*.5,face.z+face.nz*.5
    local angle=math.atan2(face.tz,face.tx)+math.pi/4
    local xx,zz,hit=wall:resolve(x,z,angle)
    assert(hit and wall:penetration(xx,zz,angle)<.006,"seam")
    noVisibleOverlap(xx,zz,angle)
end
for _,side in ipairs({-1,1}) do
    for _,hz in ipairs({30,60,120}) do
        -- Head-on at speed, then keep throttle held for two seconds:
        -- no automatic rotation or meaningful creep along the wall.
        local pos=V(100/.28,0,side*11/.28)
        r:reset(CFrame.lookAt(pos,pos+zz*side),true)
        r.s.speed=65
        for i=1,2*hz do r:step(1/hz,1,0,0,false) end
        local at=r.root.Position*.28
        assert(r.s.speed<.1 and math.abs(at.X-100)<.01,"frontal crash crept sideways")
        assert(math.abs(r.s.heading-side*math.pi/2)<1e-8,"frontal crash rotated")
        -- Releasing throttle still allows deliberate steering away.
        for i=1,hz do r:step(1/hz,0,0,0,false) end
        for i=1,math.ceil(1.1*hz) do r:step(1/hz,0,0,-side,false) end
        assert(r.s.heading*side<.1,"blocked car cannot steer")
        for i=1,2*hz do r:step(1/hz,1,0,-side,false) end
        local p=r.root.Position*.28
        assert(side*p.Z<at.Z*side-2,"steer away failed")
        -- Light scrape along the same wall. The nose is not auto-aligned,
        -- and the runoff slows the car even with gas held.
        local angle=side*math.rad(10)
        local p0=V(100/.28,0,side*12.9/.28)
        r:reset(CFrame.lookAt(p0,p0+V(math.cos(angle),0,math.sin(angle))),true)
        r.s.speed=50
        for i=1,2*hz do
            r:step(1/hz,1,0,0,false)
            local p=r.root.Position*.28
            noVisibleOverlap(p.X,p.Z,r.s.heading)
        end
        assert(r.s.heading*side>0 and r.s.heading*side<math.abs(angle),"scrape side or excessive spin")
        assert(r.root.Position.X*.28>110 and r.s.speed<26,"scrape or runoff speed")
    end
end
-- Actual tyre-position classification on the long straight using scene geometry.
-- Centre stays on the paved apron while the right-side tyres touch grass.
do
    local scene=dofile("src/Scenery.lua")
    local _,_,rects=scene.build(track)
    local surface=dofile("src/SurfaceField.lua").new(rects)
    assert(surface:at(100,0)=="Asphalt")
    assert(surface:at(100,8.5)=="Apron")
    assert(surface:at(100,10)=="Grass")
    assert(surface:penalty(100,0,0,r.wheels,"Asphalt")==0)
    assert(surface:penalty(100,8.7,0,r.wheels,"Apron")==.5)
    assert(surface:penalty(100,10.5,0,r.wheels,"Grass")==1)
    local p=V(100/.28,0,10.5/.28)
    r:reset(CFrame.lookAt(p,p+xx),true)
    r.s.speed=150/3.6
    workspace.surface="Grass"
    for i=1,60 do r:step(1/60,1,0,0,true) end
    assert(r.speed*3.6<=81 and r.s.offroad==1,"full grass did not slow")
    workspace.surface="Asphalt"
    p=V(100/.28,0,0)
    r:reset(CFrame.lookAt(p,p+xx),true)
    r.s.speed=80/3.6
    for i=1,60 do r:step(1/60,1,0,0,false) end
    assert(r.speed*3.6>100 and r.s.offroad==0,"normal acceleration did not recover")
end
-- Regression for the owner's 147–153 s recording: gas only on an
-- outside bend. A curved barrier must not silently supply steering.
do
    local target
    for i=2,#track.points-1 do
        local a,b=track.points[i],track.points[i+1]
        local turn=a.dx*b.dz-a.dz*b.dx
        if turn>.08 and a.s>track.length-450 then
            target=wall.faces[i] -- outer side for a right-hand bend
            break
        end
    end
    assert(target,"missing outside bend")
    local angle=math.atan2(target.tz,target.tx)
    local fx,fz=math.cos(angle),math.sin(angle)
    local p=V((target.x+target.tx*target.len*.5+target.nx*1.3)/.28,0,
        (target.z+target.tz*target.len*.5+target.nz*1.3)/.28)
    r:reset(CFrame.lookAt(p,p+V(fx,0,fz)),true)
    r.s.speed=191/3.6
    local touched=false
    for i=1,360 do
        r:step(1/60,1,0,0,false)
        local q=r.root.Position*.28
        assert(math.abs((r.s.heading-angle+math.pi)%(2*math.pi)-math.pi)<.45,"wall supplied sustained turning")
        noVisibleOverlap(q.X,q.Z,r.s.heading)
        if r.s.wall>0 then touched=true end
        if i==120 then assert(r.speed*3.6<100,"runoff stayed too fast") end
    end
    assert(touched and r.speed*3.6<80,"outside bend remained a guide rail")
end
local q,n=wall.queries,wall.near
for i=1,120 do wall:resolve(100+i*.5,0,0) end
assert(wall.queries-q==120 and wall.near==n,"broadphase did not skip open track")
print("PASS | 10-90 degree impacts, bounded post-contact yaw, blocked nose and manual recovery, real tyre surface checks, "..#wall.faces.." seams")

-- Compare travel normal to the wall against the known straight inner face.
-- Report clearance gained after contact, not initial distance to the wall.
local function straightImpact(side,degrees,kph,hz,gas)
    local angle=side*math.rad(degrees)
    local fx,fz=math.cos(angle),math.sin(angle)
    local limit=14.60-.045-2.86*math.abs(fz)-1.03*math.abs(fx)
    local p=V(100/.28,.35/.28,side*(limit-.006)/.28)
    r:reset(CFrame.lookAt(p,p+V(fx,0,fz)),true)
    r.s.speed=kph/3.6
    local impulses,separation,touched,active=0,0,false,nil
    local firstX,forward
    for i=1,hz*2 do
        r:step(1/hz,gas,0,0,false)
        local q=r.root.Position*.28
        local rot=(r.s.heading-angle+math.pi)%(2*math.pi)-math.pi
        if degrees==90 then assert(math.abs(rot)<1e-6,"symmetry") end
        if degrees==45 and i>hz*.2 then assert(rot*side<-.05 and math.abs(rot)<.25,"wrong deflection") end
        if r.s.wall>0 then touched=true end
        if r.s.impact and r.s.impact.bounce and r.s.impact~=active then
            impulses=impulses+1
            active=r.s.impact
            firstX=q.X
        end
        if touched then
            local clearance=r.s.impact.push
            assert(wall:penetration(q.X,q.Z,r.s.heading)<.002,"wall penetration at rebound")
            separation=math.max(separation,clearance)
            if i<=hz*.25 then
                noVisibleOverlap(q.X,q.Z,r.s.heading)
                forward=q.X-(firstX or q.X)
            end
        end
    end
    assert(touched and impulses<=1,"retrigger or missing contact")
    if degrees==90 then
        assert(math.abs(r.root.Position.X*.28-100)<.001 and r.s.speed<.01,"head-on drift")
    end
    return separation,impulses,forward
end
workspace.surface="Grass"
local baseline={}
for _,hz in ipairs({30,60,120,144}) do
    for _,side in ipairs({-1,1}) do
        local previous=0
        for _,degs in ipairs({15,30,45,54,55,56,60,75,90}) do
            local normal,hits,forward=straightImpact(side,degs,150,hz,1)
            assert(normal>0 and hits==1,"missing rebound")
            local out=r.s.impact.outgoing
            assert(out>previous and out<=150/3.6*.20+.01,"normal velocity did not scale with angle")
            if degs<55 then assert(forward>1,"oblique component lost") end
            if baseline[degs] then assert(math.abs(normal-baseline[degs])<.07,string.format("frame or side bias %.3f %.3f at %d %d",normal,baseline[degs],hz,degs)) end
            baseline[degs]=normal
            previous=out
            if hz==60 and side==1 then print(string.format("150 km/h approach | %d deg | %.3f m rebound",degs,normal)) end
        end
        local prev=-1
        for _,kph in ipairs({8,30,60,100,150,240,348}) do
            local distance,hits=straightImpact(side,90,kph,hz,0)
            assert(distance+.001>=prev and distance<10)
            assert((kph==8 and hits==0) or (kph>8 and hits==1))
            prev=distance
        end
    end
end
-- Take the impact, release the throttle and wait. The driver retains the
-- option to steer from rest even after the short HUD warning has expired.
straightImpact(1,90,150,60,0)
assert(not r.s.crash and r.s.speed==0)
for i=1,65 do r:step(1/60,0,0,-1,false) end
assert(r.s.heading<.05,"delayed escape steering unavailable")
for i=1,120 do r:step(1/60,1,0,-1,false) end
assert(not r.s.wallLatch and r.root.Position.Z*.28<9,"new impacts never re-arm")
print("PASS | rebound scale, both walls, 30/60/120/144 Hz, no repeated kick, delayed escape and rearming")

-- Smoke-test the actual grid shortcuts, reset and race isolation.
workspace.surface="Asphalt"
for i,name in ipairs({"One","Two","Three"}) do
    key("X",true) key(name,true) frames()
    assert(session.practice and r.speed==0 and math.abs(math.deg(r.s.heading)-({15,45,90})[i])<.001)
    key("Up",true)
    local hit=false
    for j=1,135 do
        run.PreSimulation.call(1/60)
        run.draw(1/60)
        if r.s.impact and r.s.impact.bounce then hit=true end
    end
    assert(hit,"practice shortcut missed the wall")
    key("Up",false)
end
key("X",true) key("Three",true) key("R",true) key("Up",true) frames()
assert(r.speed<1 and not r.s.crash and not r.s.wallLatch,"R did not disarm the shortcut")
key("X",true) key("Return",true) key("Two",true) frames()
assert(not session.practice and #session.bots==5 and r.speed==0,"shortcut affected race")
print("PASS | grid 1/2/3 staged approaches, reset cancellation and race isolation")

-- Run the staged approaches on the surfaces actually generated by the game.
-- The host raycast normally uses flat asphalt; this block queries the spatial
-- index for the centre material too, to include the actual grass approach.
do
    local scene=dofile("src/Scenery.lua")
    local _,_,rects=scene.build(track)
    local original=workspace.Raycast
    local field=dofile("src/SurfaceField.lua").new(rects)
    function workspace:Raycast(p,d)
        self.surface=field:at(p.X*.28,p.Z*.28)
        return original(self,p,d)
    end
    local function visibleText(pattern)
        for _,l in ipairs(labels) do
            if l.Text and l.Text:find(pattern,1,true) and l.Parent.Visible then return true end
        end
    end
    for _,hz in ipairs({30,60,120,144}) do
        key("X",true)
        local prior=0
        for index,button in ipairs({"One","Two","Three"}) do
            key(button,true)
            frames()
            assert(session.practice and r.speed==0 and not r.s.impact and session.progress>125)
            key("Up",true)
            local seen,backwards=0,false
            local maxImpulse,firstHit
            for frame=1,math.floor(2.5*hz) do
                run.PreSimulation.call(1/hz)
                if frame%2==0 then run.draw(2/hz) end
                if r.s.impact and firstHit~=r.s.impact then
                    firstHit=r.s.impact
                    seen=seen+1
                end
                if r.velocity<-1 then backwards=true end
            end
            key("Up",false)
            frames()
            local hit=r.s.impact
            assert(hit and hit.push>prior and seen==1)
            assert(math.abs(hit.angle-({15,45,90})[index])<.001)
            assert(visibleText(string.format("NORMAL OUT   %.1f KM/H",hit.outgoing*3.6)))
            assert(visibleText(string.format("REBOUND      %.2f m",hit.push)),"HUD measurement missing")
            assert(visibleText(string.format("%.0f KM/H   ·   %.1f°",hit.entry*3.6,hit.angle)))
            assert(hit.entry<165/3.6 and hit.entry>35/3.6 and hit.age>.36,string.format("hit %.1f kph age %.2f",hit.entry*3.6,hit.age))
            if index==3 then assert(backwards and r.speed<.05,"nose did not reverse then settle") end
            prior=hit.push
            if hz==60 then
                print(string.format("60 Hz | wall test %d | %.1f deg, %.2f km/h on entry, %.3f m max displacement",index,hit.angle,hit.entry*3.6,hit.push))
            end
        end
    end
    key("R",true) frames()
    assert(not r.s.impact and not visibleText("WALL TEST     /     90°"))
    workspace.Raycast=original
    workspace.surface="Asphalt"
    key("X",true) key("F",true) frames()
    assert(session.practice and r.speed==0 and #session.bots==0 and visibleText("FLYING START    220"))
    key("Up",true) frames()
    assert(r.speed*3.6>220 and r.speed*3.6<221 and r.s.gear==6)
    key("Three",true) frames()
    assert(r.speed*3.6>220 and math.abs(r.s.heading)<.001,"wall key interrupted free practice")
    key("X",true) key("F",true) key("R",true) key("Up",true) frames()
    assert(r.speed<1,"R did not clear flying start")
    key("X",true) key("Return",true) key("F",true) frames()
    assert(not session.practice and r.speed==0)
    print("PASS | real surface index under trial, rebound HUD, retest, rolling start, no leakage into practice or race")
end

-- Exercise button callbacks and simultaneous touch release on a fresh client.
do
    local previousLabels=#labels
    input.TouchEnabled=true
    input.KeyboardEnabled=false
    workspace.CurrentCamera.ViewportSize=V(844,390,0)
    dofile("src/Drive.client.lua")
    frames()
    local function control(text)
        for i=previousLabels+1,#labels do
            local l=labels[i]
            if l.ClassName=="TextButton" and l.Text==text and l.Parent.Visible then return l end
        end
        error("missing visible touch control "..text)
    end
    local function tap(text)
        control(text).Activated.call()
        frames()
    end
    local function hold(text)
        local touch={UserInputType="Touch"}
        control(text).InputBegan.call(touch)
        frames()
        return touch
    end
    local function release(t) input.InputEnded.call(t) frames() end
    tap("SETTINGS") tap("FLYING START")
    local rig=testRig
    assert(session.practice and rig.speed==0)
    layout(740,360) layout(844,390)
    print("PASS | touch HUD at 740x360 and 844x390")
    local gas=hold("GAS")
    assert(rig.speed*3.6>220)
    local right=hold(">")
    assert(rig.s.turn==1 and rig.s.gas==1)
    local boost=hold("BOOST")
    assert(rig.s.firing)
    release(right)
    assert(rig.s.turn==0 and rig.s.firing)
    local brake=hold("BRAKE")
    assert(rig.s.brake==1 and rig.s.gas==0 and not rig.s.firing)
    release(brake) release(boost) release(gas)
    assert(rig.s.gas==0 and rig.s.turn==0)
    tap("VIEW")
    local move=hold("GRID") release(move)
    tap("SETTINGS") tap("DRILLS") tap("90°")
    local start=hold("GAS")
    for i=1,45 do run.PreSimulation.call(1/60) run.draw(1/60) end
    release(start)
    assert(rig.s.impact and rig.s.impact.push>1)
    local reset=hold("RESET") release(reset)
    assert(not rig.s.impact and rig.speed==0)
    print("PASS | touch mock: launch, brake, steer, boost, individual releases, view, grid, trial and reset")
end

-- Compare actual horizontal Part and WedgePart faces with the mitered
-- boundaries. A sample just before and just after every join must lie on
-- exactly one polygon. This is independent from SurfaceField:at().
do
    local scene=dofile("src/Scenery.lua")
    local surface=dofile("src/SurfaceField.lua")
    local samples,joints=0,0
    for id=1,3 do
        local course=track.route(id)
        local first=#parts+1
        local _,_,rects=scene.build(course)
        local field=surface.new(rects)
        local asphalt={}
        local area=0
        for i=first,#parts do
            local p=parts[i]
            if p.Name=="Asphalt" then
                asphalt[#asphalt+1]=p
                local wedge=p.ClassName=="WedgePart"
                local height=wedge and p.Size.X or p.Size.Y
                assert(math.abs(p.CFrame.Position.Y+height*.5)<1e-5)
                area=area+(wedge and p.Size.Y*.5 or p.Size.X)*p.Size.Z*.28^2
            end
        end
        assert(math.abs(area-course.length*16)<1e-4,"asphalt area changed")
        local function count(x,z)
            local total=0
            for _,p in ipairs(asphalt) do
                local loc=p.CFrame.Position
                if math.abs(loc.X*.28-x)<45 and math.abs(loc.Z*.28-z)<45 then
                    local q=p.CFrame:PointToObjectSpace(V(x,-.1,z)/.28)
                    local dx,dy,dz=q.X/p.Size.X,q.Y/p.Size.Y,q.Z/p.Size.Z
                    if math.max(math.abs(dx),math.abs(dy),math.abs(dz))<=.50000001
                        and (p.ClassName~="WedgePart" or dy<=dz+1e-8) then total=total+1 end
                end
            end
            return total
        end
        local last
        for _,r in ipairs(rects) do
            if r.name=="Asphalt" then
                joints=joints+1
                for _,offset in ipairs({-7.8,-3.3,0,3.3,7.8}) do
                    for _,shift in ipairs({-.002,.002}) do
                        local station=offset*r.start+shift
                        local x=r.x+r.fx*station-r.fz*offset
                        local z=r.z+r.fz*station+r.fx*offset
                        assert(field:at(x,z)=="Asphalt")
                        local n=count(x,z)
                        assert(n==1,string.format("track %d station %.4f, %.4f / offset %.3f covered %d times",id,x,z,offset,n))
                        samples=samples+1
                    end
                end
                last=r
            end
        end
        for x=-115,-4 do assert(field:at(x,11.1)=="PitLane","pit lane surface") end
    end
    print("PASS | physical asphalt faces, planar area and exactly one surface at both sides of",joints,"joints,",samples,"probes")
end
key("X",true) frames()
for i=2,4 do
    local old=testRig
    key("Q",true) frames()
    assert(testRig~=old and old.root.destroyed and math.abs(session.length-track.route((i-1)%3+1).length)<.001)
    key("P",true) key("Up",true) frames()
    assert(session.practice and testRig.speed>0)
    local stamp=session.elapsed
    key("O",true) frames()
    assert(session.elapsed==stamp)
    key("O",false) key("O",true) frames() key("O",false)
    assert(session.elapsed>stamp)
    key("X",true) frames()
end
key("K",true) frames()
key("K",true) key("E",true) key("Up",true)
for j=1,183 do run.PreSimulation.call(1/60) end
run.draw(1/30)
assert(session.mode==3 and #session.bots==1)
print("PASS | route rotation, rig replacement, practice, garage navigation, duel launch")


-- Stage the final approach, then let the real client, controls, race
-- director and HUD take the car all the way through the box and finish line.
key("X",true) key("N",true) key("Return",true) frames()
for i=1,185 do run.PreSimulation.call(1/60) end
assert(session.mode==3 and #session.bots==1)
key("T",true) key("U",true)
local chosen=session.service.tyre
session.damage,session.wear,session.fuel=.27,.67,.75
session.progress=track.length-114
activeLap.index=#track.gates-3
local point=V(-114,0,10.55)/.28
testRig:reset(CFrame.lookAt(point,point+xx),false)
testRig.s.speed=23
run.PreSimulation.call(1/60)
assert(session.pitRun and session.ghost)
local success=false
for i=1,900 do
    run.PreSimulation.call(1/60)
    if i%3==0 then run.draw(.05) end
    local pit=session.pitRun
    if not pit then break end
    if not success and pit.phase=="BOX" and pit.fraction>.4 then
        key("Space",true) key("Space",false)
        success=pit.good
    end
end
assert(success and not session.pitRun and session.stops==1)
assert(session.tyre==chosen and math.abs(session.damage-.27)<.001 and session.wear<.01 and session.fuel>session.fuelLimit-.01)
key("Up",true)
for i=1,18 do run.PreSimulation.call(1/60) end
assert(activeLap.lap==2 and session.records[1].valid and testRig.s.boost==testRig.capacity)
print("PASS | full pit approach, wheel gun, selective service, drivable exit, clean gate crossing and boost refill")

-- Route rebuilding leaves old mock geometry in the inspection arrays; run this
-- only after all geometric collision assertions.
key("Up",false) key("X",true) key("Tab",true) frames()
for i=1,3 do
    key("Q",true) frames()
    local newest
    for j=#widgets,1,-1 do if widgets[j].Name=="RaceSettings" then newest=widgets[j] break end end
    assert(newest and newest.Visible)
end
print("PASS | setup remains open when changing circuits")
