-- P01 and five team variants. Dimensions in metres, local -Z is forward.
-- All geometry is native to Studio. Nothing here owns the contact footprint.
local Body={}
local U=1/.28
local CF,A,V=CFrame.new,CFrame.Angles,Vector3.new
local pi=math.pi
local function pose(x,y,z) return CF(x*U,y*U,z*U) end
local ink,carbon,rubber,snow,alloy="0C1119","232B35","191B21","FFF7E7","98A5B2"
local cylinder,ball=Enum.PartType.Cylinder,Enum.PartType.Ball
local neon,metal=Enum.Material.Neon,Enum.Material.Metal
local works={name="PHILAMENT",number="01",color="F33819",trim="511723",accent=snow,style=0}
function Body.build(scene,d,spec)
    local team=spec or works
    local paint,light,trim,k=team.color,team.accent,team.trim,team.style
    local function model(name)
        local m=Instance.new("Model")
        m.Name=name
        local r=scene.part(m,"Pivot",CF(),.05,.05,.05,ink,false)
        r.Transparency=1
        m.PrimaryPart=r
        m.Parent=workspace
        return m
    end
    local painted={}
    local shell=model(team.number.." "..team.name)
    local function part(f,w,h,l,c,shape,mat,name,parent)
        local p=scene.part(parent or shell,name or "Bodywork",f,w,h,l,c,false,mat,shape)
        p.CastShadow=w*l>.09 or h>.19
        if c==paint or c==trim then
            p.Reflectance=.065
            if not spec then painted[p]=c==paint and 2 or 3 end
        end
        return p
    end
    local function center(x,y,z) return pose(x,y-d.height,z) end
    local function block(x,y,z,w,h,l,c,rot,shape,mat)
        return part(center(x,y,z)*(rot or CF()),w,h,l,c,shape,mat)
    end
    -- A rectangular web and two triangular prisms form a continuous taper.
    -- End stations specify the centre heights and FULL widths of each section.
    local function taper(x,z0,y0,w0,z1,y1,w1,h,c)
        local dz,dy=z1-z0,y1-y0
        local length=math.sqrt(dz*dz+dy*dy)
        local f=center(x,(y1+y0)*.5,(z0+z1)*.5)*A(-math.atan2(dy,dz),0,0)
        local narrow=math.min(w0,w1)
        local edge=math.abs(w1-w0)*.5
        part(f,narrow,h,length,c)
        if edge>.004 then
            for _,s in ipairs({-1,1}) do
                local r=A(0,0,-s*pi/2)*A(0,w1<w0 and pi or 0,0)
                part(f*pose(s*(narrow+edge)*.5,0,0)*r,h,edge,length,c,"Wedge")
            end
        end
        return f
    end
    local function bar(x,y,z,a,b,c,w,tint)
        local p,q=V(x,y-d.height,z)*U,V(a,b-d.height,c)*U
        return part(CFrame.lookAt((p+q)*.5,q)*A(0,pi/2,0),(p-q).Magnitude/U+.012,w,w,
            tint,cylinder,nil,"Strut")
    end
    local function badge(p,text,col)
        local face=Instance.new("SurfaceGui")
        face.CanvasSize=Vector2.new(720,720*p.Size.Y/p.Size.X)
        face.Face=Enum.NormalId.Back
        face.MaxDistance=140
        face.LightInfluence=.22
        face.Parent=p
        local t=Instance.new("TextLabel")
        t.Size=UDim2.fromScale(1,1)
        t.BackgroundTransparency=1
        t.Font=Enum.Font.GothamBlack
        t.TextScaled=true
        t.TextColor3=Color3.fromHex(col)
        t.Text=text
        t.Parent=face
    end
    -- Ground effect floor and upswept diffuser.
    taper(0,-1.32,.103,.71,-.73,.103,1.78,.055,ink)
    block(0,.103,.153,1.78,.055,1.77,ink)
    taper(0,1.03,.103,1.78,1.30,.103,1.09,.055,ink)
    block(0,.162,1.69,1.09,.084,.82,carbon,A(-.15,0,0))
    for i=-2,2 do block(i*.245,.151,1.79,.021,.131,.66,ink,A(-.11,0,0)) end
    -- Low nose. The top stripe and shoulders follow the same rake as the tub.
    local tip=.205+.012*(k%3)
    taper(0,-2.72,.222,tip,-1.14,.413,.51,.195,paint)
    taper(0,-2.708,.326,tip*.39,-1.14,.517,.157,.012,light)
    taper(0,-1.166,.367,.51,-.72,.406,.662,.307,paint)
    taper(0,-1.15,.525,.16,-.74,.566,.19,.014,light)
    local tab=block(0,.516,-1.29,.19,.26,.014,ink,A(-pi/2-.12,0,0))
    badge(tab,team.number,snow)
    block(0,.333,-.21,.645,.398,1.16,trim)
    block(0,.57,-.33,.548,.119,.865,ink)
    -- Front wing elements use separate chords, slots, fences and end plates.
    block(0,.106,-2.68,1.988,.045,.32,ink)
    block(0,.135,-2.805,1.95,.018,.061,light)
    block(0,.178,-2.552,1.88,.039,.23,carbon,A(-.219,0,0))
    local podWidth=.568+.012*(k%3)
    for _,s in ipairs({-1,1}) do
        block(s*.555,.221,-2.444,.802,.037,.166,paint,A(-.305,s*.052,0))
        block(s*.576,.281,-2.375,.732,.028,.111,ink,A(-.40,s*.042,0))
        block(s*.345,.212,-2.487,.019,.16,.292,carbon,A(-.29,s*.08,0))
        block(s*.959,.165,-2.551,.038,.131,.534,paint)
        block(s*.959,.268,-2.551,.038,.075+.012*k,.534,paint,nil,"Wedge")
        block(s*.959,.113,-2.57,.062,.031,.536,carbon)
        -- Sidepod is hollow at the mouth, then contracts to the gearbox.
        local x=s*.551
        block(s*.879,.159,.027,.027,.076,1.974,carbon)
        block(s*.865,.194,.04,.03,.016,1.90,light)
        taper(x,-.721,.29,.354,.31,.26,.468,.238,trim)
        taper(x,-.786,.496,podWidth,.22,.424,podWidth,.186,paint)
        taper(x,.206,.42,podWidth,1.101,.259,.145,.176,paint)
        block(s*.55,.415,-.811,podWidth-.065,.20,.062,ink,A(-.065,0,0))
        block(s*.55,.537,-.831,podWidth+.01,.059,.117,paint,A(-.06,0,0))
        block(s*(.54+podWidth/2),.427,-.81,.037,.206,.087,paint)
        block(s*.55,.318,-.809,podWidth,.034,.089,carbon)
        -- Contrasting belt, number and cut-back tail.
        local belt=k==2 or k==5
        local panel=block(s*(.557+podWidth/2),.427,-.284,1.016,.136,.015,belt and ink or light,
            A(0,s*pi/2,-s*.071))
        badge(panel,team.number.."    "..team.name,belt and light or ink)
        block(s*.744,.359,.645,.035,.101,.89,belt and ink or light,A(.169,-s*.233,0))
        block(s*.338,.542,-.249,.164,.157,1.102,paint)
        block(s*.393,.588,-.239,.042,.078,1.03,light)
        if not spec then
            for i=0,4 do
                block(s*.55,.56-i*.007,-.357+i*.099,.188,.018,.048,trim,A(.071,-s*.246,0))
            end
        end
        -- Mirror, upper and lower wishbones and diagonal pushrod.
        bar(s*.28,.539,-.77,s*.662,.654,-.706,.028,carbon)
        block(s*.67,.681,-.711,.204,.082,.115,paint,A(0,-s*.16,0))
        block(s*.68,.681,-.652,.162,.055,.012,alloy,A(0,-s*.16,0),nil,metal)
        for _,z in ipairs({-d.front,d.rear}) do
            for _,y in ipairs({.205,.437}) do
                for _,o in ipairs({-.3,.30}) do
                    bar(s*.189,y,z+o,s*.759,.344,z,.032,carbon)
                end
            end
            bar(s*.227,.417,z+.14,s*.72,.23,z,.026,alloy)
        end
    end
    -- Helmet, metallic visor, curved halo and roll hoop intake.
    block(0,.779,-.246,.363,.363,.363,light,nil,ball)
    block(0,.796,-.27,.104,.364,.364,"153044",A(0,0,pi/2),cylinder,metal).Reflectance=.16
    block(0,.864,-.246,.028,.329,.329,paint,A(0,0,pi/2),cylinder)
    bar(0,.553,-.808,0,.889,-.677,.042,ink)
    bar(-.116,.891,-.676,.116,.891,-.676,.049,carbon)
    for _,s in ipairs({-1,1}) do
        bar(s*.113,.891,-.676,s*.24,.895,-.622,.049,carbon)
        bar(s*.24,.895,-.622,s*.308,.893,-.52,.049,carbon)
        bar(s*.308,.893,-.52,s*.321,.842,.059,.049,carbon)
        bar(s*.321,.842,.059,s*.284,.596,.223,.062,ink)
        block(s*.251,.642,.259,.168,.29,.277,trim,A(-.23,0,0))
    end
    taper(0,.195,.427,.874,1.776,.338,.308,.378,trim)
    taper(0,.187,.666,.589,1.613,.487,.217,.222,paint)
    block(0,.796,.721,.277,.404,1.177,paint,A(0,pi,0),"Wedge")
    block(0,.834,.946,.048,.50,1.547,light,A(0,pi,0),"Wedge")
    block(0,.913,.227,.297,.286,.274,paint,A(.17,0,0))
    block(0,.97,.077,.227,.112,.043,ink,A(.17,0,0))
    block(0,1.078,.218,.109,.079,.152,carbon)
    block(0,1.138,.219,.335,.058,.078,k%2==0 and light or paint)
    -- Rear assembly. Lower beam, split pylons, main plane and movable flap.
    block(0,.402,1.801,.186,.146,.455,ink)
    block(0,.52,1.876,.171,.155,.155,alloy,A(0,pi/2,0),cylinder,metal)
    block(0,.52,1.965,.014,.129,.129,ink,A(0,pi/2,0),cylinder)
    local lamp=block(0,.339,2.036,.106,.136,.03,ink)
    local indicators={}
    if not spec then
        for i=-1,1 do for j=-2,2 do
            indicators[#indicators+1]=block(i*.032,.339+j*.03,2.059,.022,.021,.015,"FF3512",nil,nil,neon)
        end end
    end
    local wing=.648+.014*(k%3)
    for _,s in ipairs({-1,1}) do
        block(s*.131,.645,1.829,.037,.502,.139,carbon,A(.191,0,0))
        block(s*wing,.864,1.885,.039,.435,.50,carbon)
        block(s*wing,.644,1.947,.045,.158,.372,trim,A(.12,0,0))
        block(s*wing,.996,1.885,.046,.058,.51,paint)
        block(s*wing,.784,1.885,.047,.076,.51,trim)
        indicators[#indicators+1]=block(s*wing,.764,2.144,.027,.18,.018,"681C1B",nil,nil,neon)
    end
    block(0,.665,1.974,wing*2,.038,.271,carbon,A(-.23,0,0))
    block(0,.83,1.863,wing*2,.074,.442,ink,A(-.23,0,0))
    block(0,.981,1.987,wing*2,.085,.29,trim,A(-.29,0,0))
    block(0,1.075,2.09,wing*2,.031,.111,carbon,A(-.23,0,0))
    badge(block(0,.962,2.117,wing*2-.02,.156,.043,ink),spec and team.name or "P",snow)
    -- Three-step rounded slicks. All cars share exactly the same rolling radius.
    local wheels={}
    for i=1,4 do
        local m=model(i<=2 and "Front" or "Rear")
        wheels[i]=m
        local side=i%2==0 and 1 or -1
        local width=i<=2 and .316 or .389
        local function rim(x,w,r,c,mat)
            local p=part(pose(side*x,0,0),w,r,r,c,cylinder,mat,"Tyre",m)
            p.CastShadow=w>.1 and r==.7
        end
        rim(0,width-.033,.70,rubber,Enum.Material.Rubber)
        rim(0,width-.014,.683,rubber,Enum.Material.Rubber)
        rim(0,width,.649,rubber,Enum.Material.Rubber)
        local x=width*.5
        rim(x,.006,.592,light)
        rim(x+.003,.008,.565,rubber)
        rim(x+.007,.007,.477,alloy,metal)
        rim(x+.010,.01,.437,ink)
        if not spec then
            for j=0,6 do
                part(A(j*2*pi/7,0,0)*pose(side*(x+.017),.126,0)*A(.18,0,0),
                    .012,.169,.029,carbon,nil,metal,"Spoke",m)
            end
        end
        rim(x+.014,.018,.147,trim)
        rim(x+.019,.019,.088,alloy,metal)
        part(pose(side*(x+.007),.289,0),.007,.023,.066,snow,nil,nil,"Marker",m)
    end
    local spin=0
    local previous,prevLamp,lastFrame,lastDelta,lastSpeed
    local pitch,roll=0,0
    local lampColors={Color3.fromHex("FF1608"),Color3.fromHex("45FFF0"),Color3.fromHex("FF3512")}
    local applied
    local function livery(palette)
        if applied==palette then return end
        applied=palette
        local colors={[2]=Color3.fromHex(palette[2]),[3]=Color3.fromHex(palette[3])}
        for p,i in pairs(painted) do p.Color=colors[i] end
    end
    return function(f,s,contacts,v,dt)
        local lampState=s.brake>0 and 1 or s.firing and 2 or 3
        if prevLamp~=lampState then
            if spec then lamp.Color=lampColors[lampState] end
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
    end,livery
end
return Body
