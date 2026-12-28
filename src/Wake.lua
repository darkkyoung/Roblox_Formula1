-- Local rear-wheel and exhaust effects. Each emitter is attached once and reused.
local Wake={}
function Wake.new(root)
    if not NumberSequence or not ColorSequence then return function() end end
    local U=1/.28
    local wheels={}
    local function anchor(x,y,z)
        local a=Instance.new("Attachment")
        a.Position=Vector3.new(x,y,z)*U
        a.Parent=root
        return a
    end
    local function smoke(a,kind,color,life,size)
        local p=Instance.new("ParticleEmitter")
        p.Name=kind
        p.Texture="rbxasset://textures/particles/smoke_main.dds"
        p.EmissionDirection=Enum.NormalId.Back
        p.Color=ColorSequence.new(Color3.fromHex(color))
        p.Lifetime=NumberRange.new(life*.55,life)
        p.Size=NumberSequence.new(.32,size*U)
        p.Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,.81),NumberSequenceKeypoint.new(.24,.69),NumberSequenceKeypoint.new(1,1)})
        p.Rotation=NumberRange.new(0,360)
        p.RotSpeed=NumberRange.new(-65,65)
        p.Acceleration=Vector3.new(0,4.1,0)
        p.Speed=NumberRange.new(3.6,9)
        p.VelocityInheritance=0
        p.SpreadAngle=Vector2.new(19,13)
        p.Rate=0 p.Enabled=false p.Parent=a
        return p
    end
    for _,sign in ipairs({-1,1}) do
        local a=anchor(.8*sign,-.28,1.64)
        local trail=Instance.new("Trail")
        trail.Name="Boost slipstream"
        trail.Attachment0=anchor(.655*sign,.53,2.214)
        trail.Attachment1=anchor(.655*sign,.64,2.214)
        trail.Color=ColorSequence.new(Color3.fromHex("C5FFFC"),Color3.fromHex("13C5FA"))
        trail.Transparency=NumberSequence.new(.34,1)
        trail.WidthScale=NumberSequence.new(1,0)
        trail.FaceCamera=true trail.Lifetime=.072 trail.MaxLength=16
        trail.LightEmission=.86 trail.Enabled=false trail.Parent=a
        wheels[#wheels+1]={trail=trail,tyre=smoke(a,"Brake smoke","DCE0E5",.57,1.62),
            dirt=smoke(a,"Runoff dust","C1A476",.43,1.17),spray=smoke(a,"Rain spray","E0EEFB",.34,.96)}
    end
    local lamp=Instance.new("PointLight")
    lamp.Range=5.5 lamp.Brightness=0 lamp.Shadows=false lamp.Parent=anchor(0,.04,2.17)
    local prev
    local function set(p,rate)
        if p.Rate~=rate then p.Rate=rate end
        if p.Enabled~=(rate>0) then p.Enabled=rate>0 end
    end
    return function(s,wet,reduce,dt)
        local v=math.min(1,s.speed/63)
        local show=not reduce and dt>0
        local dust=show and (s.offroad or 0)>.05
        local lock=show and not dust and s.brake>.8 and v>.37 and (s.load>.38 or v>.79)
        local rapid=show and s.firing
        for _,w in ipairs(wheels) do
            if w.trail.Enabled~=rapid then w.trail.Enabled=rapid end
            if prev~=s or not show then
                w.trail:Clear() w.tyre:Clear() w.dirt:Clear() w.spray:Clear()
            end
            set(w.tyre,lock and math.floor(29*v*(1-wet)) or 0)
            set(w.dirt,dust and math.floor(59*v*math.sqrt(s.offroad)) or 0)
            set(w.spray,show and not dust and math.floor(wet*v*66) or 0)
        end
        lamp.Color=Color3.fromHex(rapid and "51E9FF" or "FF2916")
        lamp.Brightness=show and (rapid and 1.75 or s.brake>.4 and .88 or .0) or 0
        prev=s
    end
end
return Wake
