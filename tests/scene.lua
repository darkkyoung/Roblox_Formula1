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
CFrame={}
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
local parts={}
local function make(cls)
    local it={ClassName=cls,Name=cls,InputBegan=event(),Activated=event()}
    function it:PivotTo(f) self.frame=f end
    function it:GetVelocityAtPosition() return self.AssemblyLinearVelocity end
    if cls=="Part" then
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
local function child(_,k) return k end
local pack={WaitForChild=child}
local services={RunService=run,Players={LocalPlayer={WaitForChild=child}},UserInputService=input,Lighting={},
    ReplicatedStorage={WaitForChild=function() return pack end}}
game={GetService=function(_,k) return assert(services[k]) end}
local testRig,session
require=function(k)
    local module=dofile("src/"..k..".lua")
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
dofile("src/Lab.server.lua")
dofile("src/Drive.client.lua")
local function frames()
    for i=1,3 do run.PreSimulation.call(1/60) run.draw(1/60) end
end
frames()
local out=arg[1] and assert(io.open(arg[1],"w"))
local function row(name,col,shape,size,f)
    local function flatten(v) return string.format("%.7g %.7g %.7g",v.X,v.Y,v.Z) end
    if out then out:write(name," ",col," ",shape," ",flatten(size)," ",flatten(f.Position)," ",
        flatten(f.RightVector)," ",flatten(f.UpVector)," ",flatten(-f.LookVector),"\n") end
end
row("Camera","000000","Camera",V(),workspace.CurrentCamera.CFrame)
local counts={}
for _,p in ipairs(parts) do
    if p.Transparency~=1 then
        local f=p.Parent.frame and p.Parent.frame*p.CFrame or p.CFrame
        assert(math.abs(f.RightVector.Magnitude-1)<1e-5 and p.Size.X>0 and p.Size.Y>0 and p.Size.Z>0)
        assert(math.max(p.Size.X,p.Size.Y,p.Size.Z)<2048)
        row(p.Name,p.Color,p.Shape or "Block",p.Size,f)
        counts[p.Name]=(counts[p.Name] or 0)+1
    end
end
if out then out:close() end
local function key(name,down)
    local t={UserInputType="Keyboard",KeyCode={Name=name}}
    if down then input.InputBegan.call(t,false) else input.InputEnded.call(t) end
end
key("T",true) key("B",true) key("Return",true) frames()
assert(not session.hard and session.pro and #session.bots==5)
for i=1,190 do run.PreSimulation.call(1/60) end
assert(session.elapsed>0)
key("X",true) key("P",true) frames()
assert(session.practice and #session.bots==0)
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
workspace.wall=true before=r.root.Position
run.PreSimulation.call(1/60)
assert(r.root.Position.X<=before.X+.00001 and r.s.wall>0 and r.speed<5)
workspace.wall=false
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
assert(counts.Asphalt==230 and counts.Tyre==144 and counts.Bodywork>30)
print("PASS | scene + client mock",#parts,"parts",counts.Asphalt,"road segments",counts.Kerb,"kerbs")
-- Exercise the race from lights to results using digital inputs alone on flat test ground.
local track=dofile("src/Circuit.lua")
local director=dofile("src/Race.lua")
director.prepare(track)
key("X",true) key("B",true) key("T",true) key("Up",true)
assert(session.hard and not session.pro)
local refills=0
for i=1,60*300 do
    local distance=session.progress
    local goal=track.sample(distance+math.max(10,r.speed*.29))
    local pos=r.root.Position*.28
    local heading=math.atan2(goal.z-pos.Z,goal.x-pos.X)
    local delta=(heading-r.s.heading+math.pi)%(2*math.pi)-math.pi
    key("Right",delta>.009) key("Left",delta<-.009)
    key("Down",r.speed>director.limit(track,distance+3)*.965)
    key("Space",distance%track.length<450)
    run.PreSimulation.call(1/60)
    if i%120==0 then run.draw(1/30) end
    if #session.records>refills then
        refills=refills+1
        assert(session.records[refills].valid and r.s.boost==r.capacity)
    end
    if session.finished then break end
end
run.draw(1/30)
assert(session.finished and refills==3 and session.rank>=1 and session.rank<=6)
local sum=0
for _,entry in ipairs(session.records) do sum=sum+entry.time end
assert(math.abs(sum-session.finished)<.001)
print(string.format("PASS | keyboard mock, three laps in %.3fs, rank P%d, %d valid refills",sum,session.rank,refills))
key("Return",true) frames()
assert(not session.finished and #session.records==0 and session.elapsed==0 and session.rank==6)

-- Test the actual render callback with known heading changes, across the +/- pi seam.
local function cameraLag()
    local p=(r.root.Position-workspace.CurrentCamera.CFrame.Position)
    return math.deg((r.s.heading-math.atan2(p.Z,p.X)+math.pi)%(2*math.pi)-math.pi)
end
key("C",true) -- Restore default after the input checks above.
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
        assert(math.abs(offset-(high and .31 or 1.59))<.02)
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

-- A continuous plane on either side. Unlike the basic smoke stub, this checks
-- the actual path and rejects initial overlap as a real shapecast would.
for _,side in ipairs({-1,1}) do
    local wall=15/.28
    local part={CFrame=CFrame.lookAt(V(),xx)}
    function workspace:Spherecast(p,radius,dir,params)
        local gap=wall-side*p.Z-radius
        assert(gap>=-.001,"overlap "..gap)
        if dir.Z*side>gap and dir.Z*side>0 then
            return {Distance=dir.Magnitude*gap/(dir.Z*side),Normal=zz*(-side),Instance=part}
        end
    end
    for _,hz in ipairs({30,60,120}) do
        local prev=1
        for _,angle in ipairs({5,30,60,90}) do
            r:reset(CFrame.lookAt(V(),xx),true)
            r.s.heading=side*math.rad(angle)
            r.s.speed=70
            local keep
            for i=1,4*hz do
                local speed=r.s.speed
                r:step(1/hz,1,0,0,false)
                if r.s.wall>0 and not keep then keep=r.speed/speed end
            end
            assert(keep and keep<prev and keep>0)
            assert(angle~=5 or keep>.95)
            assert(angle~=90 or keep<.18)
            assert(not r.s.exitAngle and r.root.CFrame.LookVector.X>.96 and side*r.root.Position.Z<wall-2/.28)
            prev=keep
        end
        r:reset(CFrame.lookAt(V(0,0,side*13/.28),V(1,0,side*13/.28)),true)
        r.s.speed=50
        for _=1,hz*2 do r:step(1/hz,1,0,side,false) end
        assert(r.root.Position.X*.28>70 and r.speed>32)
        for _=1,hz do r:step(1/hz,1,0,-side,false) end
        assert(r.root.Position.Z*.28*side<8)
    end
end
print("PASS | both walls at 5/30/60/90 deg, scrape and steer away at 30/60/120 Hz")
