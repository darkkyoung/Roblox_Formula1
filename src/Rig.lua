-- Client-local single driver rig. Forces in newtons are converted only at this boundary.
local Rig={}
local U=1/.28
local V=Vector3.new
local zero=V(0,0,0)
function Rig.new(d,road,f)
    local root=Instance.new("Part")
    root.Name="Dynamic chassis"
    root.Size=V(1.88,.36,4.38)*U
    local vol=root.Size.X*root.Size.Y*root.Size.Z
    root.CustomPhysicalProperties=PhysicalProperties.new(d.mass/21.952/vol,.16,.03,100,100)
    root.Transparency=1
    root.Anchored=true
    root.CanTouch=false
    root.CFrame=f
    root.Parent=workspace
    local function actuator(p)
        local attach=Instance.new("Attachment")
        attach.Position=p*U
        attach.Parent=root
        local force=Instance.new("VectorForce")
        force.Attachment0=attach
        force.RelativeTo=Enum.ActuatorRelativeTo.World
        force.ApplyAtCenterOfMass=false
        force.Force=zero
        force.Parent=root
        return force
    end
    local aero=actuator(zero)
    local wheels={}
    for i=1,4 do
        local front=i<=2
        local x=(i%2==0 and 1 or -1)*d.track/2
        local z=front and -d.front or d.rear
        local y=d.rest-d.height-d.mass*d.g*(front and .45 or .55)*.5/d.spring
        local pos=V(x,y,z)
        wheels[i]={x=x,y=y,z=z,origin=pos*U,length=d.height+y,act=actuator(pos),fz=0,
            fx=0,fy=0,usage=0,slip=0,material="Air"}
    end
    local rp=RaycastParams.new()
    rp.FilterType=Enum.RaycastFilterType.Include
    rp.FilterDescendantsInstances={road}
    local rig={root=root,wheels=wheels,s=d.new(),velocity=0,speed=0,road=true,contacts=0}
    local grip={Asphalt=d.dry,Apron=1.16,Kerb=1.05,Grass=.55,Gravel=.65}
    function rig:reset(frame,resetCharge)
        local old=self.s.boost
        self.s=d.new()
        if not resetCharge then self.s.boost=old end
        aero.Force=zero
        for _,w in ipairs(wheels) do
            w.act.Force=zero
            w.length=d.height+w.y
        end
        root.CFrame=frame
        root.Anchored=false
        root.AssemblyLinearVelocity=zero
        root.AssemblyAngularVelocity=zero
        self.velocity=0
        self.speed=0
    end
    function rig:step(dt,gas,brake,turn,boost)
        if dt<=0 then return end
        local cf=root.CFrame
        local up=cf.UpVector
        local v=root.AssemblyLinearVelocity/U
        local flat=V(cf.LookVector.X,0,cf.LookVector.Z)
        local forwardDir=flat.Magnitude>.01 and flat.Unit or cf.LookVector
        local rightDir=forwardDir:Cross(V(0,1,0))
        local forward,lateral=v:Dot(forwardDir),v:Dot(rightDir)
        local yaw=-root.AssemblyAngularVelocity.Y
        local s=self.s
        local conversion=root.AssemblyMass/d.mass*U
        self.velocity=forward
        self.speed=math.sqrt(v.X^2+v.Z^2)
        local hits,legal,rear=0,0,false
        local loads,grips={},{}
        for i,w in ipairs(wheels) do
            local hit=workspace:Raycast(cf:PointToWorldSpace(w.origin),-up*d.rest*U,rp)
            if hit and hit.Normal:Dot(up)>.56 and hit.Normal.Y>.48 then
                w.hit=hit
                w.length=hit.Distance/U
                w.material=hit.Instance.Name
                if w.material~="Grass" and w.material~="Gravel" then legal=legal+1 end
                hits=hits+1
                local velocity=root:GetVelocityAtPosition(hit.Position)/U
                w.fz=d.load(w.length,velocity:Dot(hit.Normal),dt)
                if i>2 and w.fz>10 then rear=true end
            else
                w.hit=nil
                w.length=d.rest
                w.material="Air"
                w.fz=0
            end
            loads[i]=w.fz
            grips[i]=grip[w.material] or 0
        end
        self.road=legal>=2
        self.contacts=hits
        d.step(s,dt,forward,rear,gas,brake,turn,boost)
        local commands=d.forces(s,dt,forward,lateral,yaw,loads,grips)
        local steerDirection=cf.LookVector*math.cos(s.delta)+cf.RightVector*math.sin(s.delta)
        for i,w in ipairs(wheels) do
            local hit=w.hit
            if hit then
                local n=hit.Normal
                local side=forwardDir:Cross(n).Unit
                local rolling=n:Cross(side)
                local velocity=root:GetVelocityAtPosition(hit.Position)/U
                local steerSide=(i<=2 and steerDirection or cf.LookVector):Cross(n).Unit
                local steerRoll=n:Cross(steerSide)
                -- Wheel slip is a diagnostic only; allocator uses body-axis forces.
                w.slip=math.atan2(velocity:Dot(steerSide),math.abs(velocity:Dot(steerRoll))+.5)
                local q=commands[i]
                w.fx,w.fy,w.usage=q.fx,q.fy,q.usage
                w.act.Attachment0.Position=cf:PointToObjectSpace(hit.Position)
                w.act.Force=(n*w.fz+rolling*w.fx+side*w.fy)*conversion
            else
                w.fx,w.fy,w.slip,w.usage=0,0,0,0
                w.act.Force=zero
            end
        end
        -- Centre of pressure coincides with the mass centre at the baseline 45/55 split.
        local df=(hits>=2 and up.Y>.64) and d.down*math.max(0,forward)^2 or 0
        aero.Force=(-v*(v.Magnitude*d.drag)-up*df)*conversion
    end
    rig:reset(f,true)
    return rig
end
return Rig
