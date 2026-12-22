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
    local rig={root=root,wheels=wheels,s=d.new(),velocity=0,road=true,contacts=0}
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
    end
    function rig:step(dt,gas,brake,turn,boost)
        if dt<=0 then return end
        local cf=root.CFrame
        local up=cf.UpVector
        local v=root.AssemblyLinearVelocity/U
        local forward=v:Dot(cf.LookVector)
        local s=self.s
        local conversion=root.AssemblyMass/d.mass*U
        self.velocity=forward
        local hits,legal,rear=0,0,false
        for i,w in ipairs(wheels) do
            local hit=workspace:Raycast(cf:PointToWorldSpace(w.origin),-up*d.rest*U,rp)
            if hit and hit.Normal:Dot(up)>.56 and hit.Normal.Y>.48 then
                w.hit=hit
                w.length=hit.Distance/U
                w.material=hit.Instance.Name
                if w.material~="Grass" and w.material~="Gravel" then legal=legal+1 end
                hits=hits+1
                if i>2 then rear=true end
            else
                w.hit=nil
                w.length=d.rest
                w.material="Air"
            end
        end
        self.road=legal>=2
        self.contacts=hits
        d.step(s,dt,forward,rear,gas,brake,turn,boost)
        local frontDirection=cf.LookVector*math.cos(s.delta)+cf.RightVector*math.sin(s.delta)
        for i,w in ipairs(wheels) do
            local hit=w.hit
            if hit then
                local n=hit.Normal
                local direction=i<=2 and frontDirection or cf.LookVector
                local lateral=direction:Cross(n).Unit
                local rolling=n:Cross(lateral)
                local velocity=root:GetVelocityAtPosition(hit.Position)/U
                w.fz=d.load(w.length,velocity:Dot(n),dt)
                w.fx,w.fy,w.slip,w.usage=d.tire(s,i<=2,velocity:Dot(rolling),velocity:Dot(lateral),
                    w.fz,grip[w.material] or d.dry,dt)
                w.act.Attachment0.Position=cf:PointToObjectSpace(hit.Position)
                w.act.Force=(n*w.fz+rolling*w.fx+lateral*w.fy)*conversion
            else
                w.fz,w.fx,w.fy,w.slip,w.usage=0,0,0,0,0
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
