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
            dx,dz=d.wallMotion(s,dx,dz,h)
            local hit,nx,nz
            x,z,hit,nx,nz=wallField:resolve(x+dx,z+dz,s.heading)
            if hit then
                local last=s.impact
                d.hitWall(s,nx,nz,h)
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
            -- The longest pulse travels 1.193 m. Only re-arm after genuine
            -- separation, so holding the gas cannot make the car pogo.
            if s.wallLatch and not s.contactX and not s.rebound and not s.release
                and not wallField:touch(x,z,s.heading,d.wallClearance) then
                s.wallLatch=nil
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
        local pulse=self.s.rebound or self.s.release
        if pulse then
            -- Report rebound speed on the HUD. A head-on recoil rolls the
            -- wheels backwards without putting the forward gearbox in reverse.
            local kick=self.s.rebound and pulse.peak*pulse.left/pulse.duration or 0
            local dot=math.cos(self.s.heading)*pulse.x+math.sin(self.s.heading)*pulse.z
            local v=self.s.speed
            local along=math.sqrt(math.max(0,1-dot*dot))
            local tangent=dot<0 and v*math.min(1,along/.18) or v*along
            local normal=kick+math.max(0,dot)*v
            if self.s.release and dot<0 then
                local free=self.s.motionBlend or 0
                tangent=tangent+(v*along-tangent)*free
                normal=dot*v*free
            end
            self.velocity=tangent*along+normal*dot
            self.speed=math.sqrt(tangent^2+normal^2)
        end
        local forward=V(math.cos(self.s.heading),0,math.sin(self.s.heading))
        root.CFrame=CFrame.lookAt(pos,pos+forward)
    end
    rig:reset(frame,true)
    return rig
end
return Rig
