-- Decorative, locally rendered assemblies. The only dynamic part is the chassis in Rig.
local Body={}
local U=1/.28
local CF,A=CFrame.new,CFrame.Angles
local function pose(x,y,z) return CF(x*U,y*U,z*U) end
local ink,carbon,paint,snow,orange="12171D","262F39","E63F25","F4ECE2","FF7131"
local neon=Enum.Material.Neon
local cylinder,sphere=Enum.PartType.Cylinder,Enum.PartType.Ball
function Body.build(scene,d,spec)
    local paint=spec and spec.color or paint
    local orange=spec and spec.color or orange
    local function model(name)
        local m=Instance.new("Model")
        m.Name=name
        local r=scene.part(m,"Pivot",CF(),.05,.05,.05,ink,false)
        r.Transparency=1
        m.PrimaryPart=r
        m.Parent=workspace
        return m
    end
    local shell=model("F01 • Works")
    local function piece(x,y,z,w,h,l,c,angle,shape,mat)
        return scene.part(shell,"Bodywork",pose(x,y-d.height,z)*(angle or CF()),w,h,l,c,false,mat,shape)
    end
    local function rod(x,y,z,a,b,c,r,tint)
        local p,q=Vector3.new(x,y-d.height,z)*U,Vector3.new(a,b-d.height,c)*U
        local f=CFrame.lookAt((p+q)/2,q)
        return scene.part(shell,"Strut",f,r,r,(p-q).Magnitude/U,tint,false)
    end
    piece(0,.125,.08,1.47,.084,3.32,ink)
    piece(0,.33,-.25,.62,.39,2.94,paint)
    piece(0,.36,-1.92,.35,.245,1.42,paint,A(-.105,0,0))
    piece(0,.491,-1.95,.107,.022,1.25,snow,A(-.105,0,0))
    piece(0,.226,-2.54,1.87,.06,.38,carbon,A(.09,0,0))
    piece(0,.149,-2.66,1.96,.055,.36,ink)
    piece(0,.179,-2.818,1.86,.04,.061,orange)
    piece(0,.322,1.17,.55,.42,1.61,carbon)
    piece(0,.57,1.0,.53,.34,1.59,paint,A(.17,0,0))
    piece(0,.827,.49,.32,.42,.79,paint,A(.30,0,0))
    piece(0,1.018,.275,.23,.115,.3,ink)
    piece(0,1.124,.37,.41,.07,.13,orange)
    piece(0,.58,-.32,.48,.17,.86,ink)
    piece(0,.786,-.29,.342,.355,.365,snow,nil,sphere)
    piece(0,.815,-.352,.36,.127,.302,"203747",nil,sphere)
    piece(0,.946,-.29,.077,.032,.124,orange)
    rod(0,.59,-.85,0,.92,-.675,.047,ink)
    piece(0,.913,-.68,.35,.052,.062,carbon)
    for _,k in ipairs({-1,1}) do
        piece(k*.57,.31,.24,.48,.34,1.86,paint)
        piece(k*.573,.51,.19,.476,.135,1.73,snow,A(.061,0,0))
        piece(k*.57,.352,-.704,.4,.237,.05,ink)
        piece(k*.798,.31,.22,.045,.083,1.85,orange)
        piece(k*.486,.344,1.10,.32,.26,.75,paint,A(.15,k*-.25,0))
        piece(k*.945,.244,-2.56,.07,.285,.49,paint)
        rod(k*.17,.918,-.68,k*.311,.90,-.50,.058,ink)
        rod(k*.311,.90,-.50,k*.335,.845,.13,.058,ink)
        rod(k*.335,.845,.13,k*.29,.55,.19,.071,ink)
        rod(k*.34,.567,-.77,k*.64,.64,-.68,.039,carbon)
        piece(k*.636,.673,-.68,.208,.095,.13,paint)
        piece(k*.636,.673,-.61,.15,.066,.017,"90ADBA")
        for _,z in ipairs({-d.front,d.rear}) do
            for _,y in ipairs({.226,.463}) do
                for _,offset in ipairs({-.27,.27}) do
                    rod(k*.24,y,z+offset,k*.76,.34,z,.044,carbon)
                end
            end
        end
        piece(k*.175,.615,1.81,.05,.75,.15,ink,A(-.12,0,0))
        piece(k*.667,.855,1.855,.045,.51,.57,paint)
        piece(k*.667,.98,1.855,.048,.056,.58,snow)
        piece(k*.25,.26,1.86,.09,.11,.41,carbon)
    end
    piece(0,.80,1.90,1.32,.087,.46,ink,A(.15,0,0))
    piece(0,.975,1.90,1.31,.105,.43,carbon,A(.14,0,0))
    piece(0,1.053,2.067,1.31,.085,.136,orange)
    local badge=piece(0,.944,2.10,1.28,.159,.079,ink)
    local face=Instance.new("SurfaceGui")
    face.CanvasSize=Vector2.new(800,100)
    face.Face=Enum.NormalId.Back
    face.Parent=badge
    local logo=Instance.new("TextLabel")
    logo.Size=UDim2.fromScale(1,1)
    logo.BackgroundTransparency=1
    logo.TextColor3=Color3.fromHex(snow)
    logo.Text=spec and spec.name or "P H I L A M E N T     /     0 1"
    logo.Font=Enum.Font.GothamBold
    logo.TextScaled=true
    logo.Parent=face
    local lamp=piece(0,.374,2.012,.135,.154,.045,paint,nil,nil,neon)
    local wheels={}
    for i=1,4 do
        local m=model(i<=2 and "Front" or "Rear")
        wheels[i]=m
        local width=i<=2 and .318 or .395
        local side=i%2==0 and 1 or -1
        local function rim(x,w,r,c)
            local p=scene.part(m,"Tyre",pose(x,0,0),w,r,r,c,false,nil,cylinder)
            -- The main rubber alone casts the wheel shadow; nested trim does not.
            p.CastShadow=w>.1
            return p
        end
        rim(0,width,.7,"16171B")
        rim(side*width*.5,.013,.62,orange)
        rim(side*(width*.5+.006),.016,.586,"16171B")
        rim(side*(width*.5+.011),.018,.476,"56606B")
        rim(side*(width*.5+.018),.021,.416,ink)
        rim(side*(width*.5+.027),.027,.125,"CBC2B0")
        for j=0,4 do
            scene.part(m,"Spoke",A(j*math.pi*.4,0,0)*pose(side*(width*.5+.03),.126,0),
                .018,.156,.039,carbon,false)
        end
        scene.part(m,"Marker",pose(side*(width*.5+.017),.298,0),.017,.026,.086,snow,false)
    end
    local jets={}
    if not spec then
        for _,side in ipairs({-1,1}) do
            local p=piece(.23*side,.34,2.42,.088,.09,1.13,"44E9FF",nil,nil,neon)
            p.Transparency=1
            jets[#jets+1]=p
        end
    end
    local spin=0
    local prevFire,prevLamp,lastFrame,lastDelta,lastSpeed
    local lampColors={Color3.fromHex("FF1608"),Color3.fromHex("45FFF0"),Color3.fromHex("681C1B")}
    return function(f,s,contacts,v,dt)
        -- A small visual steering angle gives feedback while the path stays exact.
        if prevFire~=s.firing then
            for _,p in ipairs(jets) do p.Transparency=s.firing and .23 or 1 end
            prevFire=s.firing
        end
        local lampState=s.brake>0 and 1 or s.firing and 2 or 3
        if prevLamp~=lampState then lamp.Color=lampColors[lampState] prevLamp=lampState end
        if v==0 and lastSpeed==0 and f==lastFrame and s.delta==lastDelta then return end
        lastFrame,lastDelta,lastSpeed=f,s.delta,v
        f=f*A(0,0,-s.delta*.065)
        shell:PivotTo(f)
        spin=(spin-v*dt/d.radius)%(2*math.pi)
        for i=1,4 do
            local a=contacts[i]
            wheels[i]:PivotTo(f*pose(a.x,a.y-a.length+d.radius,a.z)*A(0,i<=2 and -s.delta or 0,0)*A(spin,0,0))
        end
    end
end
return Body
