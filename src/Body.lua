-- Decorative, locally rendered assemblies. The only dynamic part is the chassis in Rig.
local Body={}
local U=1/.28
local CF,A=CFrame.new,CFrame.Angles
local function pose(x,y,z) return CF(x*U,y*U,z*U) end
local ink,carbon,paint,snow,orange="10161D","222D38","EC341A","FFF4DB","FF7634"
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
    local shell=model(spec and spec.name or "F01 • Works")
    local function piece(x,y,z,w,h,l,c,angle,shape,mat)
        local p=scene.part(shell,"Bodywork",pose(x,y-d.height,z)*(angle or CF()),w,h,l,c,false,mat,shape)
        p.CastShadow=(w*l>.12 or h>.20)
        if c==paint then p.Reflectance=.075 end
        return p
    end
    local function rod(x,y,z,a,b,c,r,tint)
        local p,q=Vector3.new(x,y-d.height,z)*U,Vector3.new(a,b-d.height,c)*U
        local f=CFrame.lookAt((p+q)/2,q)
        return scene.part(shell,"Strut",f,r,r,(p-q).Magnitude/U,tint,false)
    end
    piece(0,.125,.08,1.47,.084,3.32,ink)
    piece(0,.217,1.62,1.13,.11,.94,carbon,A(.087,0,0))
    for i=-2,2 do piece(i*.224,.18,1.751,.029,.177,.81,ink,A(.113,0,0)) end
    piece(0,.33,-.25,.62,.39,2.94,paint)
    piece(0,.36,-1.92,.35,.245,1.42,paint,A(-.105,0,0))
    piece(0,.491,-1.95,.107,.022,1.25,snow,A(-.105,0,0))
    piece(0,.540,-1.02,.108,.018,.57,snow)
    piece(0,.562,-1.108,.150,.03,.152,ink)
    piece(0,.308,-2.56,.314,.175,.30,paint,A(-.12,0,0),sphere)
    piece(0,.226,-2.54,1.87,.06,.38,carbon,A(.09,0,0))
    piece(0,.149,-2.66,1.96,.055,.36,ink)
    piece(0,.179,-2.818,1.86,.04,.061,orange)
    piece(0,.322,1.17,.55,.42,1.61,carbon)
    piece(0,.57,1.0,.53,.34,1.59,paint,A(.17,0,0))
    piece(0,.827,.49,.32,.42,.79,paint,A(.30,0,0))
    piece(0,.891,.95,.119,.117,1.255,paint,A(.34,0,0))
    piece(0,.836,1.129,.044,.071,.935,snow,A(.34,0,0))
    piece(0,.51,1.98,.19,.16,.19,ink,A(.24,0,0))
    piece(0,1.018,.275,.23,.115,.3,ink)
    piece(0,1.124,.37,.41,.07,.13,orange)
    piece(0,.58,-.32,.48,.17,.86,ink)
    piece(0,.786,-.29,.342,.355,.365,snow,nil,sphere)
    piece(0,.815,-.352,.36,.127,.302,"152D3D",nil,sphere).Reflectance=.20
    piece(0,.946,-.29,.077,.032,.124,orange)
    rod(0,.59,-.85,0,.92,-.675,.047,ink)
    piece(0,.913,-.68,.35,.052,.062,carbon)
    for _,k in ipairs({-1,1}) do
        piece(k*.57,.31,.24,.48,.34,1.86,paint)
        piece(k*.53,.31,.985,.391,.31,1.13,paint,A(.13,-k*.20,0))
        piece(k*.775,.152,.25,.094,.095,2.13,carbon)
        piece(k*.806,.423,.06,.058,.109,1.47,snow,A(.062,0,0))
        piece(k*.69,.277,-2.473,.50,.078,.319,paint,A(.27,0,0))
        piece(k*.426,.299,-2.41,.021,.168,.42,carbon,A(.19,0,0))
        piece(k*.738,.595,-.474,.112,.035,.42,paint,A(.045,0,0))
        if not spec then
            for n=0,3 do
                piece(k*.52,.578-n*.008,-.04+n*.125,.24,.023,.059,ink,A(.066,k*.25,0))
            end
        end
        piece(k*.573,.51,.19,.476,.135,1.73,snow,A(.061,0,0))
        piece(k*.57,.352,-.704,.4,.237,.05,ink)
        piece(k*.798,.31,.22,.045,.083,1.85,orange)
        piece(k*.486,.344,1.10,.32,.26,.75,paint,A(.15,k*-.25,0))
        if not spec then
            local plate=piece(k*.837,.407,.095,1.347,.214,.018,snow,A(0,k*math.pi/2,-k*.04))
            local face=Instance.new("SurfaceGui")
            face.CanvasSize=Vector2.new(640,102)
            face.Face=Enum.NormalId.Back
            face.LightInfluence=.2
            face.MaxDistance=165
            face.Parent=plate
            local no=Instance.new("TextLabel")
            no.Size=UDim2.fromScale(1,1)
            no.BackgroundTransparency=1
            no.TextColor3=Color3.fromHex(ink)
            no.Text="01    PHILAMENT"
            no.TextScaled=true
            no.Font=Enum.Font.GothamBlack
            no.Parent=face
            piece(k*.845,.292,.12,.026,.057,1.468,ink,A(.04,0,0))
            piece(k*.67,.685,.08,.061,.08,.293,carbon,A(.12,-k*.17,0))
        end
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
    piece(0,1.065,2.067,1.31,.055,.136,paint)
    piece(0,.735,1.92,1.23,.046,.316,carbon,A(.15,0,0))
    local badge=piece(0,.944,2.10,1.28,.159,.079,ink)
    local face=Instance.new("SurfaceGui")
    face.CanvasSize=Vector2.new(640,80)
    face.MaxDistance=185
    face.LightInfluence=.12
    face.Face=Enum.NormalId.Back
    face.Parent=badge
    local logo=Instance.new("TextLabel")
    logo.Size=UDim2.fromScale(1,1)
    logo.BackgroundTransparency=1
    logo.TextColor3=Color3.fromHex(snow)
    logo.Text=spec and spec.name or "P H I L A M E N T"
    logo.Font=Enum.Font.GothamBold
    logo.TextScaled=true
    logo.Parent=face
    local lamp=piece(0,.374,2.042,.124,.16,.047,paint,nil,nil,neon)
    local indicators={}
    if not spec then
        for _,side in ipairs({-1,1}) do
            indicators[#indicators+1]=piece(side*.653,.79,2.145,.039,.243,.029,paint,nil,nil,neon)
        end
    end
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
            if w>.1 then p.Material=Enum.Material.Rubber end
            return p
        end
        rim(0,width,.7,"16171B")
        rim(side*width*.5,.013,.62,orange)
        rim(side*(width*.5+.006),.016,.586,"16171B")
        rim(side*(width*.5+.011),.018,.476,"56606B")
        rim(side*(width*.5+.018),.021,.416,ink)
        rim(side*(width*.5+.027),.027,.125,"CBC2B0")
        if not spec then
            for j=0,4 do
                scene.part(m,"Spoke",A(j*math.pi*.4,0,0)*pose(side*(width*.5+.03),.126,0),
                    .018,.156,.039,carbon,false)
            end
        end
        scene.part(m,"Marker",pose(side*(width*.5+.017),.298,0),.017,.026,.086,snow,false)
    end
    local spin=0
    local previous,prevLamp,lastFrame,lastDelta,lastSpeed
    local pitch,roll=0,0
    local lampColors={Color3.fromHex("FF1608"),Color3.fromHex("45FFF0"),Color3.fromHex("681C1B")}
    return function(f,s,contacts,v,dt)
        local lampState=s.brake>0 and 1 or s.firing and 2 or 3
        if prevLamp~=lampState then
            lamp.Color=lampColors[lampState]
            for _,p in ipairs(indicators) do p.Color=lampColors[lampState] end
            prevLamp=lampState
        end
        if previous~=s then pitch,roll,previous,lastFrame=0,0,s,nil end
        local hit=s.impact
        local recoil=0
        if hit and hit.age<.25 then
            recoil=hit.strength*math.sin(hit.age*math.pi/.25)*(1-hit.age/.25)
        end
        if v==0 and lastSpeed==0 and f==lastFrame and s.delta==lastDelta and
            math.abs(pitch)+math.abs(roll)<.0001 and recoil==0 and not (hit and hit.age<.3) then return end
        lastFrame,lastDelta,lastSpeed=f,s.delta,v
        local response=1-math.exp(-dt*16)
        local velocity=math.min(1,math.abs(v)/8)
        pitch=pitch+(((s.gas or 0)*.0045-s.brake*.016)*velocity-pitch)*response
        roll=roll+(-s.delta*.071*velocity-roll)*response
        -- Let the sprung body compress and bank; keep all four wheels planted.
        shell:PivotTo(f*A(pitch-recoil*.035,0,roll))
        spin=(spin-v*dt/d.radius)%(2*math.pi)
        for i=1,4 do
            local a=contacts[i]
            wheels[i]:PivotTo(f*pose(a.x,a.y-a.length+d.radius,a.z)*A(0,i<=2 and -s.delta or 0,0)*A(spin,0,0))
        end
    end
end
return Body
