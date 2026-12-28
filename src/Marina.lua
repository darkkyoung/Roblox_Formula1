-- Breakwater | harbour front. All local geometry. Props outside the legal
-- footprint never participate in surface queries or wall resolution.
local Marina={}
local U=1/.28
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local ink,navy,salt,alloy,red,aqua="10202C","203848","F2EFE1","A7BABE","FA4B26","14C6BC"
local light,glass,brass="DFE8E5","315365","FFC350"
local concrete,metal=Enum.Material.Concrete,Enum.Material.Metal
local function pose(f,x,y,z) return f*CF(x*U,y*U,z*U) end
function Marina.build(scene,c,world,panel)
    local start=scene.frame(c.points[1])
    local red,aqua=c.kerb or red,c.apron or aqua
    local function block(f,x,y,z,w,h,l,tint,name,angle,mat,shape)
        return scene.part(world,name or "Port",pose(f,x,y,z)*(angle or CF()),w,h,l,tint,false,mat,shape)
    end
    local function strut(f,x,y,z,a,b,d,size,tint)
        local p,q=pose(f,x,y,z).Position,pose(f,a,b,d).Position
        local part=scene.part(world,"Beam",CFrame.lookAt((p+q)/2,q),size,size,(q-p).Magnitude/U,tint,false,metal)
        part.CastShadow=size>.13
    end
    local function sign(f,x,y,z,w,h,angle,tint,words,fg)
        local p=block(f,x,y,z,w,h,.07,tint,"Sign",A(0,angle,0))
        panel(p,words,fg)
        return p
    end
    local lights={}
    local function bridge(station,title,main)
        local f=scene.frame(c.sample(station))
        for _,k in ipairs({-1,1}) do
            local x=15.84*k
            block(f,x,3.75,0,.92,7.72,1.72,navy,"Pylon",nil,metal)
            block(f,x,3.42,.91,.24,6.92,.1,main and red or aqua)
            strut(f,x,4,.68,k*12.88,6.56,.68,.34,navy)
            strut(f,x,4,-.68,k*12.88,6.56,-.68,.34,navy)
        end
        block(f,0,7.86,0,33,3.18,1.63,ink,"Bridge")
        block(f,0,6.26,0,33,.14,1.68,main and red or aqua)
        block(f,0,9.47,0,33,.12,1.67,salt)
        sign(f,0,7.92,.84,16.25,2.06,0,ink,title,salt)
        for _,k in ipairs({-1,1}) do
            for b=0,2 do
                block(f,k*12.35+b*.96,7.86,.86,.66,2.95,.076,({red,salt,aqua})[b+1],
                    "Bands",A(0,0,-.32))
            end
        end
        if main then
            block(f,0,5.52,.04,5.8,1.45,.78,ink)
            for i=-2,2 do
                for j=1,2 do
                    local p=block(f,i*1.08,4.59+j*.61,.47,.16,.5,.5,"401D21","Signal",
                        A(0,math.pi/2,0),Enum.Material.Neon,Enum.PartType.Cylinder)
                    lights[#lights+1]=p
                end
            end
        end
    end
    bridge(55,c.title.."   GP",true)
    bridge(435,({"MARINA   STRAIGHT","DOCK   ROAD","STEEL   DISTRICT"})[c.id],false)
    bridge(1245,"PHILAMENT",false)
    bridge(1790,({"NORTH   QUAY","SOUTH   PIER","THE   FOUNDRY"})[c.id],false)
    -- Working container terminal beyond the opening corner. World coordinates
    -- are in metres, with the dock well beyond every route boundary.
    local dock=CF(857*U,0,42*U)
    block(dock,0,-2,0,38,4,208,"6E808A","Wharf",nil,concrete)
    local cargo={"E6693D","294963","5B98A8","B84B33","D9C29B","357679"}
    for k=0,2 do
        local f=pose(dock,0,0,-42+k*50)
        for _,x in ipairs({-12,12}) do
            for _,z in ipairs({-6,6}) do
                block(f,x,12.5,z,1.45,25,1.45,"31617D","Quay",nil,metal)
                strut(f,x,2,z,x,24,-z,.49,"507694")
            end
            block(f,x,25,0,2,2,17,"234960","Quay",nil,metal)
        end
        block(f,-13,26,0,82,1.9,4,"316589","Quay",nil,metal)
        block(f,-12,34,0,2,17,2,"315776","Quay",nil,metal)
        strut(f,-12,42,0,-53,27,0,.42,"41617A")
        strut(f,-12,42,0,25,27,0,.42,"41617A")
        block(f,-24,23.7,0,4,3.2,4,"E3E4D8","CraneCab")
        for j=-2,2 do
            for level=1,2+(j+k)%3 do
                block(f,-5,level*2.55-1.26,j*4.4,11.95,2.48,4.28,cargo[1+(k+j+level)%6],"Freight",nil,metal)
            end
        end
    end
    local ship=pose(dock,-42,0,9)
    block(ship,0,-.75,0,23,4.9,130,"223948","Hull",nil,metal)
    block(ship,0,-1.78,0,23.25,1.51,130.1,"9E3628","Keel")
    block(ship,0,7.5,53,18,12,12,salt,"BridgeHouse")
    block(ship,0,13.3,53,21,2.3,15,glass,"BridgeHouse")
    for j=0,7 do for l=0,2 do
        block(ship,-5,3.2+l*2.64,-54+j*13,11.8,2.57,12.65,cargo[1+(j+l*2)%6],"Freight",nil,metal)
    end end
    if c.id==2 then
        -- Harbour cranes beyond the right-hand wall of the first straight.
        for j=0,2 do
            local f=pose(start,0,0,-274-55*j)
            for _,x in ipairs({23,39}) do
                block(f,x,13,0,2,26,2,red,"Crane",nil,metal)
                strut(f,x,13,0,x-8,25,0,.72,red)
                block(f,x,1.6,0,4,3,6,navy,"Crane")
            end
            block(f,23.5,25.9,0,44,2,3,red,"Crane",nil,metal)
            block(f,37,24.3,0,9,3.8,5,navy,"Crane")
            strut(f,23,26,0,23,34,0,.75,salt)
            strut(f,23,34,0,3,27,0,.33,navy)
            strut(f,23,34,0,43,27,0,.33,navy)
            for i=1,3 do
                block(f,27,1.3+(i-1)*2.64,10,12,2.6,3,i%2==0 and aqua or red,"Cargo")
            end
        end
    elseif c.id==3 then
        -- Steel gallery on the approach to the first braking boards.
        for j=0,9 do
            local f=pose(start,0,0,-218-17*j)
            for _,k in ipairs({-1,1}) do
                block(f,k*16.9,5,0,1.65,10,1.2,navy,"Iron")
                strut(f,k*16.9,4,0,k*10,10,0,.74,red)
                block(f,k*13.8,9.5,0,.45,.24,16.92,salt,"Strip",nil,Enum.Material.Neon)
            end
            block(f,0,10.33,0,35,1.26,1.18,navy,"Iron")
            block(f,0,11.1,0,35.1,.31,16.98,aqua,"Roof")
        end
    end

    -- Twelve numbered garages, recessed bay doors and a long tinted skybox.
    for j=0,11 do
        local z=79-j*14.4
        local team=({red,aqua,brass,"498BE4","F76045","49BF96"})[math.floor(j/2)+1]
        block(start,25.25,4.95,z,16,10.1,14.37,light,"Garage",nil,concrete)
        block(start,17.13,2.33,z,.46,4.45,13.68,ink,"Garage")
        block(start,16.85,2.14,z,.19,4.24,11.84,"354956","Bay",nil,metal)
        block(start,16.72,3.91,z,.12,.22,11.64,team)
        block(start,16.75,7.16,z,1.96,3.5,14.28,glass,"Glazing").Reflectance=.17
        block(start,16.55,5.28,z,2.91,.58,14.39,salt,"Canopy")
        block(start,15.08,5.28,z,.095,.47,14.4,team)
        block(start,23.3,10.11,z,17.4,.48,14.32,navy,"Canopy")
        block(start,14.54,10.14,z,.23,.58,14.33,salt)
        for a=-1,1 do block(start,15.71,7.22,z+a*4.76,.19,3.24,.17,alloy) end
        sign(start,16.47,2.82,z+6.36,1.34,1.35,-math.pi/2,team,string.format("%02d",j+1),ink)
        strut(start,15.05,5.63,z+6.94,15.71,9.9,z+5.18,.24,salt)
    end
    -- Control tower at pit exit. A stepped promenade with a horizontal beacon.
    for k=0,4 do
        local y=2.54+k*4.55
        block(start,26.9,y,-102,17+1.65*k,4.48,15+1.32*k,k<2 and alloy or glass,"Tower").Reflectance=.12
        block(start,26.9,y+2.12,-102,18.1+1.65*k,.51,16+1.32*k,k==4 and red or salt,"Tower")
    end
    block(start,27,24.2,-102,.23,6.9,.23,alloy)
    sign(start,26.9,17.08,-91.93,16.3,2.38,0,navy,"PHILAMENT",salt)

    -- Raked spectator stands, paired cantilevers, cladding and seat blocks.
    local colours={aqua,navy,"E06242","5E93AB","C8D3C6","235169","B77C58","217F88"}
    local function grandstand(f,bank,count)
        for j=0,count-1 do
            local z=bank-28*j
            for i=0,6 do
                local x=-17.35-i*1.94
                local h=2.14+i*1.06
                block(f,x,h/2-.12,z,1.95,h,27.92,i%2==0 and alloy or "708C99","Tier",nil,concrete)
                block(f,x-.11,h+.23,z,1.17,.68,27.45,colours[(i*3+j)%#colours+1],"Seats")
                -- Alternate stretches of filled seats under the canopy.
                for k=-1,1 do
                    block(f,x+.19,h+.61,z+8.83*k+.6*math.cos(i+j),.59,.80,4.12+(i*2+j+k)%5,
                        colours[(i+j*3+k*2)%#colours+1],"Crowd")
                end
            end
            block(f,-31.1,7.47,z,.94,15.11,27.97,navy,"Stand")
            block(f,-23.18,13.91,z,20.87,.44,27.94,salt,"Canopy",A(0,0,-.115))
            block(f,-12.84,12.72,z,.27,.72,27.91,navy)
            block(f,-12.68,12.63,z,.12,.23,27.88,aqua)
            for _,k in ipairs({-1,1}) do
                local dz=z+k*11.79
                block(f,-31,8.44,dz,.51,17.05,.51,alloy)
                strut(f,-30.87,16.81,dz,-13.01,12.97,dz,.24,alloy)
                strut(f,-30.94,11.18,dz,-16.56,12.90,dz,.35,navy)
            end
        end
    end
    grandstand(start,64,7)
    grandstand(scene.frame(c.sample(529)),13,3)
    grandstand(scene.frame(c.sample(1863)),20,3)
    -- Long runoff sightlines, wire rails and low sponsor rails. Keep everything
    -- outside the body sweep, including the wall test at x=135.
    for _,k in ipairs({-1,1}) do
        for j=0,16 do
            local z=91-j*15
            block(start,15.34*k,2.14,z,.104,4.52,.11,alloy)
            if j%2==0 then
                block(start,15.36*k,4.28,z-15,.09,.092,30,alloy)
                block(start,15.36*k,2.83,z-15,.057,.052,30,alloy)
            end
            block(start,15.35*k,2.19,z-7.5,.039,1.76,14.95,"648898","Mesh").Transparency=.83
            sign(start,14.689*k,.609,z-7.5,10.75,.79,-k*math.pi/2,navy,j%3==0 and c.title or "PHILAMENT",j%3==0 and aqua or salt)
            block(start,14.69*k,.095,z-7.5,.08,.145,14.98,j%3==0 and red or aqua)
        end
        for j=0,4 do
            local z=80-63*j
            local x=k*(k>0 and 36 or 31)
            block(start,x,9.6,z,.32,19.35,.32,navy)
            block(start,x,19.32,z,.54,2.6,8.6,ink)
            for a=-2,2 do block(start,x-k*.31,19.36,z+a*1.62,.11,2.10,1.44,salt,"Lamps") end
        end
    end
    -- Shoreline details. A different silhouette in each direction gives the
    -- driver identifiable braking landmarks on a flat course.
    local rng=Random.new(472)
    local function random(lo,hi) return rng:NextNumber(lo,hi) end
    local function beacon(x,z,yaw)
        local f=CF(x*U,0,z*U)*A(0,yaw,0)
        block(f,0,-2.5,0,30,7,28,"687677","Islet",A(.1,.4,0),Enum.Material.Slate)
        for j=0,5 do
            local w=10.7-j*.88
            block(f,0,3+j*5,0,5.05,w,w,j%2==0 and salt or red,"Beacon",A(0,0,math.pi/2),concrete,Enum.PartType.Cylinder)
        end
        block(f,0,30.6,0,1.25,9,9,navy,"Beacon",A(0,0,math.pi/2),metal,Enum.PartType.Cylinder)
        block(f,0,33,0,3.65,4.88,4.88,"FFDE88","Light",A(0,0,math.pi/2),Enum.Material.Neon,Enum.PartType.Cylinder)
        block(f,0,35.5,0,1.3,7.4,7.4,red,"Beacon",A(0,0,math.pi/2),metal,Enum.PartType.Cylinder)
        block(f,0,37.6,0,.21,4,.21,navy)
    end
    beacon(812,177,.55)
    beacon(-281,159,-.5)
    for i=1,13 do
        local f=CF((-165+i*66)*U,0,(i%2==0 and -92-i*7 or 366+i*9)*U)*A(0,i,0)
        local h=random(11,23)
        block(f,0,-2.41,0,5.0,2.3,16,salt,"Yacht",A(.05,0,0))
        block(f,0,-1.27,.55,3.24,1.6,6.7,glass,"Yacht")
        block(f,0,h/2-1,0,.18,h,.18,alloy)
        strut(f,0,h-1,0,0,.2,-7.1,.105,alloy)
        block(f,0,h*.41,2.19,.24,h*.69,4.1,i%3==0 and red or salt,"Sail",A(.23,0,0))
    end
    local function ridge(x,z,w,h,idx)
        local f=CF(x*U,-.41*h*U,z*U)*A(0,random(0,6),0)
        block(f,0,0,0,w,h*1.65,w*1.06,({"617B65","506C5B","849588","536B66"})[idx%4+1],
            "Ridge",A(.21,0,random(.15,.48)),Enum.Material.Slate,Enum.PartType.Ball)
    end
    for i=1,26 do
        local x=-490+55*i
        ridge(x,random(575,775),random(90,238),random(60,217),i)
        ridge(x,random(-500,-335),random(130,235),random(45,177),i+1)
    end
    for i=1,13 do
        ridge(random(1090,1220),i*71-375,random(137,248),random(76,240),i)
        ridge(random(-650,-554),i*71-375,random(150,209),random(100,223),i+1)
    end
    for i=1,36 do
        local x,z=random(-100,620),random(69,129)
        local h=random(7,29)
        local clear=true
        for _,q in ipairs(c.points) do if (q.x-x)^2+(q.z-z)^2<41^2 then clear=false break end end
        if clear then
        local f=CF(x*U,0,z*U)
        block(f,0,h*.5,0,17,h,15,i%2==0 and light or alloy,"Town",nil,concrete)
        block(f,0,h*.8,0,17.3,h*.22,15.25,glass,"Town")
        block(f,0,h,0,17.45,.66,15.58,i%4==0 and red or salt,"Town")
        end
    end
    for j=1,221 do
        local p=c.sample(random(0,c.length))
        local side=j%2==0 and 1 or -1
        local gap=random(24,49)
        local px,pz=p.x-p.dz*gap*side,p.z+p.dx*gap*side
        local clear=px>-258 and px<787 and pz>-41 and pz<301 and not (px>-145 and px<155 and math.abs(pz)<46)
        for _,q in ipairs(c.points) do
            if (px-q.x)^2+(pz-q.z)^2<24^2 then clear=false break end
        end
        if clear then
            local f=CF(px*U,0,pz*U)*A(0,j,0)
            local h=random(5,15)
            block(f,0,h*.29,0,.55,h*.58,.55,"675541","Trunk")
            local canopy=h*random(.32,.55)
            block(f,0,h*.68,0,canopy,h*.65,canopy,j%2==0 and "2F6351" or "446D45","Crown",
                A(.18,0,.19),Enum.Material.Grass,Enum.PartType.Ball)
            block(f,.75,h*.92,0,canopy*.74,h*.39,canopy*.68,"598654","Crown",nil,Enum.Material.Grass,Enum.PartType.Ball)
        end
    end
    -- A glass gallery follows the approach to the harbour turn.
    for i=0,7 do
        local f=pose(start,-28,0,-(574+i*11))
        block(f,0,4.3,0,14,8.6,10.99,"C5CACB","Gallery",nil,concrete)
        block(f,6.99,5.6,0,.42,4.8,10.94,"345469","Glazing",nil,metal).Reflectance=.23
        for j=-1,1 do block(f,7.25,5.6,j*3.64,.15,4.91,.132,navy,"Mullion",nil,metal) end
        block(f,0,8.8,0,18,.44,11,salt,"GalleryRoof")
        block(f,7.3,3.2,0,2.5,.21,11,navy,"GalleryRail")
    end
    -- Angled debris fence, lower cables, with no query or collision flags.
    for i=0,48 do
        local s=572+i*6
        local a,b=c.sample(s),c.sample(s+6)
        local ax,az=a.x+a.dz*15.55,a.z-a.dx*15.55
        local bx,bz=b.x+b.dz*15.55,b.z-b.dx*15.55
        local f=CF(ax*U,0,az*U)
        block(f,0,2.3,0,.115,3.4,.115,alloy,"WirePost",nil,metal)
        strut(CF(),ax,3.95,az,ax-a.dz*.57,4.63,az+a.dx*.57,.105,alloy)
        for _,y in ipairs({1.48,2.8,3.94}) do strut(CF(),ax,y,az,bx,y,bz,.055,alloy) end
    end
    -- Route-specific landmarks. All distances in metres, independent of the drive surfaces.
    local neon=Enum.Material.Neon
    local warm="FFCD86"
    local function flood(f,x,y,z)
        block(f,x,y*.5,z,.19,y,.19,alloy,"FloodPost",nil,metal)
        local face=x<0 and 1 or -1
        block(f,x,y,z,.35,1.55,4.82,ink,"FloodCase",A(0,0,-face*.29),metal)
        for i=-1,1 do
            block(f,x+.24*face,y-.08,z+i*1.53,.09,1.23,1.41,c.id==2 and warm or "CFF6FF","FloodPanel",A(0,0,-face*.29),neon)
        end
    end
    for j=0,5 do flood(start,-32,19,65-33*j) end
    for j=0,4 do
        local x=17.1
        local z=-148-j*17
        block(start,x,4,z,.10,8,.10,alloy,"Mast",nil,metal)
        block(start,x,6.81,z-1.3,.05,1.84,2.56,j%2==0 and red or aqua,"Burgee",A(.09,.03,0))
        block(start,x-.04,6.85,z-.72,.04,1.83,.22,salt,"Burgee",A(.09,.03,0))
    end
    -- Directional strips at the pit approach and illuminated garage thresholds.
    for j=0,11 do
        block(start,16.54,4.32,79-j*14.4,.15,.09,11.67,c.id==2 and warm or "D3F7FF","ServiceLamp",nil,neon)
    end
    for i=0,4 do
        block(start,14.6,.73,134-i*5,.14,.32,2.95,"42F1D3","PitMarker",nil,neon)
    end
    if c.id==1 then
        -- Harbour observation wheel. Its rim and cabins frame the end of the straight.
        local hub=pose(start,-68,0,-414)*A(0,-.48,0)
        local tau=2*math.pi
        for _,k in ipairs({-1,1}) do
            for _,s in ipairs({-1,1}) do strut(hub,k*11,0,s*6,0,26,s*1.2,1.19,salt) end
        end
        block(hub,0,26,0,3.8,6,6,red,"WheelHub",A(0,math.pi/2,0),metal,Enum.PartType.Cylinder)
        for j=0,27 do
            local a,b=tau*j/28,tau*(j+1)/28
            local x,y=22*math.sin(a),26+22*math.cos(a)
            for _,z in ipairs({-1.25,1.25}) do
                strut(hub,x,y,z,22*math.sin(b),26+22*math.cos(b),z,.42,salt)
                if j%2==0 then strut(hub,0,26,-z,x,y,z,.154,alloy) end
            end
            block(hub,x,y-.69,0,2.27,1.97,3.36,glass,"Gondola",nil,metal).Reflectance=.13
            block(hub,x,y+.37,0,2.4,.31,3.49,j%2==0 and aqua or red,"GondolaCap")
            block(hub,x,y-1.56,0,2.36,.52,3.48,salt,"Gondola")
        end
        -- A coastal beacon beyond the first hairpin.
        local tower=pose(start,-39,0,-744)
        for i=0,4 do
            block(tower,0,3.5+i*7,0,7,10-i*.85,10-i*.85,i%2==0 and salt or red,"BeaconTower",
                A(0,0,math.pi/2),concrete,Enum.PartType.Cylinder)
        end
        for _,r in ipairs({{35,8,navy},{36,5,warm},{37,5,warm},{38,6,red}}) do
            block(tower,0,r[1],0,1,r[2],r[2],r[3],"Beacon",A(0,0,math.pi/2),r[3]==warm and neon or metal,Enum.PartType.Cylinder)
        end
    elseif c.id==2 then
        -- Cable-stayed elevated crossing over the back straight.
        local f=scene.frame(c.sample(1035))
        block(f,0,11.8,0,159,1.7,12.7,navy,"Viaduct",nil,concrete)
        block(f,0,12.67,6.44,159,.45,.25,warm,"QuayLamp",nil,neon)
        for _,side in ipairs({-1,1}) do
            for _,z in ipairs({-5.8,5.8}) do
                strut(f,side*31,0,z,side*33,44,z,1.85,red)
                for j=1,6 do
                    local y=25+j*3
                    strut(f,side*32.9,y,z,side*(32-5*j),12.65,z,.15,salt)
                    strut(f,side*32.9,y,z,side*(32+6*j),12.65,z,.15,salt)
                end
            end
            block(f,side*33,44,0,2,1.32,14.6,salt,"SkyRail")
            block(f,side*33,44.84,0,.67,.48,1.7,"FF4C2C","SignalLamp",nil,neon)
        end
        for j=0,6 do
            local p=scene.frame(c.sample(1205+j*36))
            flood(p,-22,13,0)
            for k=0,2 do
                block(p,-28,1.31+2.64*k,0,3,2.55,12.5,cargo[(j+k)%#cargo+1],"Container",nil,metal)
            end
        end
    else
        -- Steelworks in the distance and a lit overhead pipe rack.
        local f=pose(start,-88,0,-589)
        for i=0,3 do
            local x=-21*i
            local height=47+(i%3)*9
            block(f,x,11,0,20.8,22,29,navy,"Mill",nil,metal)
            for j=1,4 do block(f,x,j*4,14.6,19,.6,.19,j==3 and warm or glass,"MillWindows",nil,j==3 and neon or metal) end
            for j=0,4 do
                block(f,x,22+(height-22)*(j+.5)/5,0,(height-22)/5,6.8-.45*j,6.8-.45*j,j%2==0 and "954432" or alloy,
                    "Chimney",A(0,0,math.pi/2),metal,Enum.PartType.Cylinder)
            end
            block(f,x,height,0,.6,5.75,5.75,"FF6324","StackLight",A(0,0,math.pi/2),neon,Enum.PartType.Cylinder)
        end
        for j=0,5 do
            local g=scene.frame(c.sample(839+j*18))
            for _,side in ipairs({-1,1}) do
                block(g,side*17,5,0,.72,10,.88,navy,"Foundry",nil,metal)
                strut(g,side*17,4,0,side*11.5,9.5,0,.43,brass)
                block(g,side*16.61,4.5,0,.12,7,.42,aqua,"Pilot",nil,neon)
            end
            block(g,0,9.65,0,36,.7,1.22,navy,"Foundry",nil,metal)
            if j%2==0 then
                for i=-1,1 do block(g,0,10.65,i*1.4,49,1.11,1.11,i==0 and brass or alloy,"Pipe",nil,metal,Enum.PartType.Cylinder) end
            end
        end
    end
    -- Outer runoff graphics and approach identifiers. Do not mask the white line.
    local palettes={{"116D79","F05738","E1EAE0"},{"193B57","FF9D37","FFE8CC"},{"253146","10C6C0","CDD8EB"}}
    local stripe=palettes[c.id]
    for i,turn in ipairs(c.signs) do
        local side=turn.side
        local point=scene.frame(c.sample(turn.s-26))
        local x=side*15.42
        block(point,x,2.77,0,.18,3.1,.18,alloy,"CornerPole",nil,metal)
        sign(point,x,4.25,0,2.72,1.16,0,stripe[1],string.format("T%02d",i),salt)
        block(point,x,4.9,0,2.78,.12,.12,stripe[2],"CornerFlag",nil,neon)
        -- Short diagonals in the gravel convey corner direction at speed.
        for j=0,9 do
            local q=scene.frame(c.sample(turn.s+3+j*3.3))
            local sample=c.sample(turn.s+4+j*3.3)
            local prev=c.sample(turn.s+2+j*3.3)
            if (sample.dx*prev.dz-sample.dz*prev.dx)*side>.001 then
                block(q,side*11.96,-.029,0,4.47,.012,.81,stripe[1+(j%3)],"RunoffChevron",A(0,side*.32,0))
            end
        end
        for j=1,5 do
            local q=scene.frame(c.sample(turn.s-6-j*10))
            block(q,-side*8.47,.062,0,.55,.011,.31,stripe[3],"KerbTick")
        end
    end
    local previous=-1
    return function(tone)
        if tone==previous then return end
        previous=tone
        for i,p in ipairs(lights) do
            local on=tone>0 and math.ceil(i/2)<=math.ceil((4-tone)*5/3)
            p.Color=Color3.fromHex(tone==4 and "30F5B6" or on and "FF2315" or "381F27")
        end
    end
end
return Marina
