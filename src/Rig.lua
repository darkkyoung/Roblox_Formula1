-- Client-local, anchored arcade car. The nose only follows player steering.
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
        self.road=name=="Asphalt" or name=="Apron" or name=="Kerb"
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
    function rig:step(dt,gas,brake,turn,boost)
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
            dx,dz=d.wallMotion(s,dx,dz)
            local hit,nx,nz,tx,tz
            x,z,hit,nx,nz,tx,tz=wallField:resolve(x+dx,z+dz,s.heading)
            if hit then
                d.hitWall(s,nx,nz,tx,tz,h)
            elseif s.contactX then
                -- Keep contact while resting, even though there is no new
                -- penetration. Never apply another impact while stationary.
                local nearX,nearZ=wallField:touch(x,z,s.heading)
                if nearX then
                    s.contactX,s.contactZ=nearX,nearZ
                    if s.speed<6 then s.wallSteer=1.4 end
                else d.leaveWall(s) end
            end
            if dx~=0 or dz~=0 or hit then
                pos=V(x*U,pos.Y,z*U)
                name,ground=surface(pos)
                if ground then pos=V(pos.X,ground+d.height*U,pos.Z) end
            end
        end
        updateSurface(self,name)
        if surfaceField then self.s.offroad=surfaceField:penalty(x,z,self.s.heading,wheels,name) end
        self.velocity=self.s.speed
        self.speed=self.s.speed
        local forward=V(math.cos(self.s.heading),0,math.sin(self.s.heading))
        root.CFrame=CFrame.lookAt(pos,pos+forward)
    end
    rig:reset(frame,true)
    return rig
end
return Rig
