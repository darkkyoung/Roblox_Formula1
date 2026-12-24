-- Visual effects share the same one-shot contact event as the physical impulse.
-- No forces are written here. Geometry is pooled once, including for repeated tests.
local Effects={}
local U=1/.28
local function smooth(t) return t*t*(3-2*t) end
function Effects.offset(s,mode)
    local hit=s.impact
    if not hit or hit.age>.32 or hit.strength<=0 then return 0,0,0 end
    -- A single short compression and settle, no noise on rubbing contacts.
    local t=hit.age/.32
    local weight=math.sin(math.pi*t)*(1-smooth(t))*hit.strength
    local amp=mode==1 and 1 or mode==2 and .70 or mode==3 and .25 or .13
    return .32*weight*amp,.22*weight*hit.lateral*amp,.090*weight*amp
end
function Effects.new(scene)
    local V=Vector3.new
    local parent=Instance.new("Folder")
    parent.Name="Contact flecks"
    parent.Parent=workspace
    local parts={}
    for i=1,9 do
        local p=scene.part(parent,"Fleck",CFrame.new(),.018,.018,.074+.028*(i%4),
            i%3==0 and "FFF3B5" or "FFAD49",false,Enum.Material.Neon)
        p.Transparency=1
        parts[i]=p
    end
    local active,origin,visible
    return function(s,cf)
        local h=s.impact
        if not h or h.age>.23 or h.strength<.09 then
            if visible then
                for _,p in ipairs(parts) do p.Transparency=1 end
                visible=false
            end
            return
        end
        if active~=h then
            local side=h.lateral<0 and -1 or 1
            origin=V(h.x0*U,cf.Position.Y-.13*U,h.z0*U)+cf.LookVector*2.70*U
            if math.abs(h.lateral)>.08 then origin=origin+cf.RightVector*(.96*side*U) end
            active=h
        end
        visible=true
        local n=V(h.x,0,h.z)
        local t=V(-h.z,0,h.x)
        for i,p in ipairs(parts) do
            local age=h.age
            local life=.116+.022*(i%6)
            if age>=life then
                p.Transparency=1
            else
                local velocity=n*(1.4+i*.38)+t*((i%2==0 and -1 or 1)*(1.7+(i%5)*1.44))
                    +V(0,1.6+(i%4)*.9,0)
                local start=origin
                if math.abs(h.lateral)<=.08 then start=start+t*((i-5)*.21*U) end
                local position=start+(velocity*age-V(0,11*age*age,0))*U
                p.CFrame=CFrame.lookAt(position,position+velocity-V(0,22*age,0))
                p.Transparency=.08+.90*(age/life)^2
            end
        end
    end
end
return Effects
