-- Client-local, anchored arcade car. Planar inertia is restricted to collisions.
-- Raycast = surface material/height only. A continuous wall field resolves the full vehicle footprint.
local Rig={}
local U=1/.28
local V=Vector3.new
function Rig.new(d,road,wallField,frame,surfaceField)
    local root=Instance.new("Part")
    root.Name="Arcade carrier"
    root.Size=V(1.88,.36,4.38)*U
    root.Transparency=1
    root.Anchored=true
    root.CanCollide=false
    root.CanQuery=false
    root.CanTouch=false
    root.CFrame=frame
    root.Parent=workspace
    local roadParams=RaycastParams.new()
    roadParams.FilterType=Enum.RaycastFilterType.Include
    roadParams.FilterDescendantsInstances={road}
    local wheels={}
    for i=1,4 do
        wheels[i]={x=(i%2==0 and 1 or -1)*d.track/2,y=0,
            z=i<=2 and -d.front or d.rear,length=d.height}
    end
    local rig={root=root,wheels=wheels,s=d.new(),velocity=0,speed=0,road=true,grounded=true}
    local function surface(p)
        local hit=workspace:Raycast(p+V(0,2*U,0),V(0,-6*U,0),roadParams)
        if not hit then return nil end
        return hit.Instance.Name,hit.Position.Y
    end
    local function updateSurface(self,name)
        self.grounded=name~=nil
        self.road=name=="Asphalt" or name=="Apron" or name=="Kerb" or name=="PitLane"
        self.s.surface=name or "Air"
    end
    function rig:reset(f,resetCharge)
        local old=self.s.boost
        self.s=d.new()
        if not resetCharge then self.s.boost=old end
        local forward=f.LookVector
        self.s.heading=math.atan2(forward.Z,forward.X)
        root.CFrame=f
        self.velocity=0
        self.speed=0
        updateSurface(self,surface(f.Position))
    end
    function rig:step(dt,gas,brake,turn,boost,traffic)
        if dt<=0 then return end
        dt=math.min(dt,.12)
        local count=math.ceil(dt/d.maxStep)
        local h=dt/count
        local pos=root.Position
        local name,ground=surface(pos)
        local x,z=pos.X/U,pos.Z/U
        for i=1,count do
            if not name then break end
            local s=self.s
            local burden=surfaceField and surfaceField:penalty(x,z,s.heading,wheels,name)
            local dx,dz=d.step(s,h,gas,brake,turn,boost,name,burden)
            dx,dz=d.wallMotion(s,dx,dz,h)
            local px,pz=x+dx,z+dz
            if traffic then px,pz=traffic(s,px,pz,h,i*h) end
            local hit,nx,nz,tx,tz,rx,rz
            x,z,hit,nx,nz,tx,tz,rx,rz=wallField:resolve(px,pz,s.heading)
            if hit then
                local last=s.impact
                d.hitWall(s,nx,nz,h,rx,rz)
                if s.impact and s.impact~=last then
                    s.impact.x0,s.impact.z0=x,z
                end
            elseif s.contactX then
                -- Keep contact while resting, even though there is no new
                -- penetration. Never apply another impact while stationary.
                local nearX,nearZ=wallField:touch(x,z,s.heading)
                if nearX then
                    s.contactX,s.contactZ=nearX,nearZ
                    if s.speed<6 then s.wallSteer=1.4 end
                else d.leaveWall(s) end
            end
            local hitData=s.impact
            if hitData and hitData.x0 and hitData.age<=hitData.duration+h then
                -- Measured displacement of the centre, normal to the first
                -- face, including position corrections from neighbouring faces.
                local out=(x-hitData.x0)*hitData.x+(z-hitData.z0)*hitData.z
                hitData.push=math.max(hitData.push,out)
            end
            -- A resting nose must not keep re-bouncing on held throttle.
            if s.wallLatch and not s.contactX and not s.crash then
                local n=s.wallLatch
                local facing=math.cos(s.heading)*n.x+math.sin(s.heading)*n.z
                if facing>-.95 and not wallField:touch(x,z,s.heading,d.wallClearance) then
                    s.wallLatch=nil
                end
            end
            if dx~=0 or dz~=0 or hit or traffic then
                pos=V(x*U,pos.Y,z*U)
                name,ground=surface(pos)
                if ground then pos=V(pos.X,ground+d.height*U,pos.Z) end
            end
        end
        updateSurface(self,name)
        if surfaceField then self.s.offroad=surfaceField:penalty(x,z,self.s.heading,wheels,name) end
        self.velocity=self.s.speed*(self.s.reversing and -1 or 1)
        self.speed=self.s.speed
        if self.s.crash then
            local vx,vz=d.velocity(self.s)
            self.velocity=vx*math.cos(self.s.heading)+vz*math.sin(self.s.heading)
            self.speed=math.sqrt(vx*vx+vz*vz)
        end
        local forward=V(math.cos(self.s.heading),0,math.sin(self.s.heading))
        root.CFrame=CFrame.lookAt(pos,pos+forward)
    end
    rig:reset(frame,true)
    return rig
end
return Rig
