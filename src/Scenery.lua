-- Entire venue is built from local primitives. No external asset loading.
local S={}
local U=1/.28
local V=Vector3.new
local CF=CFrame.new
local color=Color3.fromHex
local black,white,red,sea,teal="17212A","F0F1E7","FF522F","427D93","49DAC5"
local function part(parent,name,frame,sx,sy,sz,tint,solid,mat,kind)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=solid==true
    p.CanQuery=solid==true
    p.CanTouch=false
    p.CastShadow=sy>.45 and sy<35
    p.Material=mat or Enum.Material.SmoothPlastic
    p.Color=color(tint)
    p.Size=V(sx,sy,sz)*U
    if kind then p.Shape=kind end
    p.TopSurface=Enum.SurfaceType.Smooth
    p.BottomSurface=Enum.SurfaceType.Smooth
    p.CFrame=frame
    p.Parent=parent
    return p
end
S.part=part
local function panel(p,txt,tint)
    local gui=Instance.new("SurfaceGui")
    gui.Face=Enum.NormalId.Back
    gui.CanvasSize=Vector2.new(960,960*p.Size.Y/p.Size.X)
    gui.LightInfluence=.12
    gui.Parent=p
    local t=Instance.new("TextLabel")
    t.Size=UDim2.fromScale(1,1)
    t.BackgroundTransparency=1
    t.Text=txt
    t.TextScaled=true
    t.TextColor3=color(tint)
    t.Font=Enum.Font.GothamBold
    t.Parent=gui
end
function S.frame(p)
    local pos=V(p.x,0,p.z)*U
    return CFrame.lookAt(pos,pos+V(p.dx,0,p.dz))
end
function S.build(c)
    local world=Instance.new("Folder")
    world.Name="Breakwater"
    local road=Instance.new("Folder")
    road.Name="DriveSurfaces"
    road.Parent=world
    local barriers=Instance.new("Folder")
    barriers.Name="CollisionBarriers"
    barriers.Parent=world
    local surfaces={}
    local function at(f,x,y,z,w,h,d,tint,solid,mat,name)
        local frame=f*CF(x*U,y*U,z*U)
        if solid=="road" and name~="Grass" then
            local p,v=frame.Position,frame.LookVector
            surfaces[#surfaces+1]={x=p.X/U,z=p.Z/U,fx=v.X,fz=v.Z,w=w/2,l=d/2,top=p.Y/U+h/2,name=name}
        end
        return part(solid=="road" and road or solid==true and barriers or world,name or "Detail",
            frame,w,h,d,tint,solid~=nil,mat)
    end
    local base=CF(265*U,0,130*U)
    -- Each tile stays within the part-size limit, even at the track's extremes.
    for col=-1,1 do
        for _,row in ipairs({-1,1}) do
            at(base,380*col,-.56,145*row,380.04,1,290.04,"748D64","road",Enum.Material.Grass,"Grass")
            at(base,533*col,-4,225*row,533.04,2,450.04,sea)
        end
    end
    local pts=c.points
    for i=1,#pts-1 do
        local a,b=pts[i],pts[i+1]
        local pos=V((a.x+b.x)*.5,0,(a.z+b.z)*.5)*U
        local f=CFrame.lookAt(pos,pos+V(b.x-a.x,0,b.z-a.z))
        local len=b.s-a.s
        local curve=(a.dx*b.dz-a.dz*b.dx)
        local curved=math.abs(curve)>.005
        at(f,0,-.135+(i%2)*.001,0,c.width,.27,len+1.02,"393F47","road",nil,"Asphalt")
        for _,side in ipairs({-1,1}) do
            at(f,side*7.79,.01,0,.19,.015,len+.38,white)
            if curved then
                at(f,side*8.55,-.026,0,1.12,.112,len+.8,i%2==0 and red or white,"road",nil,"Kerb")
            else
                at(f,side*8.55,-.025,0,1.12,.05,len+.1,"347D75","road",nil,"Apron")
            end
            local outside=curve*side<-.005
            if outside then
                at(f,side*11.9,-.065,0,5.65,.06,len+1.17,"BEA37D","road",Enum.Material.Sand,"Gravel")
            end
            at(f,side*15,.52,0,.51,1.27,len+1.48,
                (outside and i%4<2) and red or "CED2D0",true,nil,"Barrier")
            if i%3==0 or not curved then
                at(f,side*15,1.22,0,.54,.19,len+1.46,black)
            end
        end
    end
    for _,warning in ipairs(c.signs) do
        for _,dist in ipairs({150,100,50}) do
            local f=S.frame(c.sample(warning.s-dist))
            for _,side in ipairs({1,-1}) do
                at(f,side*10.8,1,0,.12,2,.12,black)
                local board=at(f,side*10.8,2.0,0,3,1.54,.18,white)
                panel(board,tostring(dist),black)
            end
        end
        local f=S.frame(c.sample(warning.s-15))
        local side=warning.side
        local board=at(f,side*11,2.1,0,4.8,1.68,.2,red)
        panel(board,side==-1 and (warning.kmh.."  >>") or ("<<  "..warning.kmh),white)
    end
    -- Repeated chevron boards on the outside of the corners.
    for i=2,#pts-1,4 do
        local a,b=pts[i],pts[i+1]
        local cross=a.dx*b.dz-a.dz*b.dx
        if math.abs(cross)>.01 then
            local side=cross>0 and -1 or 1
            local f=S.frame(a)*CF(side*14.7*U,2*U,0)*CFrame.Angles(0,-side*.78,0)
            panel(at(f,0,0,0,3.7,1.55,.18,black),side==-1 and ">>>" or "<<<",white)
        end
    end
    local start=S.frame(pts[1])
    for j=0,1 do
        for i=0,31 do
            at(start,i*.5-7.75,.013,j*.5-.25,.5,.018,.5,(i+j)%2==0 and white or black)
        end
    end
    for i=1,12 do
        local sx=i%2==0 and 3 or -3
        local sz=8+i*8
        at(start,sx,.012,sz,3,.018,.15,white)
        for _,side in ipairs({-1,1}) do at(start,sx+side*1.43,.012,sz+.9,.14,.018,1.85,white) end
    end
    for _,s in ipairs({0,435,1237,1790}) do
        local f=S.frame(c.sample(s))
        for _,side in ipairs({-1,1}) do
            at(f,side*12,3.6,0,.9,7.2,1.25,black)
            at(f,side*12,3.9,.66,.44,5.3,.06,red)
        end
        panel(at(f,0,7.3,0,25.5,2.35,1.4,black),
            s==0 and "BREAKWATER    /    START    +    FINISH" or "PHILAMENT     /     FORMULA SERIES",white)
        at(f,0,6.04,0,25.5,.22,1.4,s==0 and red or teal)
    end
    -- Pit garages on the opening straight. Grandstands run along the sea wall.
    for j=0,11 do
        local z=70-j*13
        at(start,25,4.4,z,16,8.8,12.96,"D3D6D0")
        at(start,16.91,2.2,z,.28,4.28,11.7,"303C46")
        at(start,16.78,6.7,z,.43,2.87,12.4,"4C6C7B")
        at(start,23,8.9,z,17,.45,13,black)
        at(start,16.6,4.73,z,.6,.57,12.98,j%3==0 and red or white)
        local f=start*CF(16.45*U,4.7*U,z*U)*CFrame.Angles(0,-math.pi/2,0)
        panel(at(f,0,0,0,3,1.2,.3,black),string.format("%02d",j+1),white)
    end
    for j=1,6 do
        local z=72-j*32
        for i=0,6 do
            at(start,-19-i*1.85,1+i*.94,z,1.9,2+i*1.88,31.7,
                (i+j)%4<2 and "364856" or "9DAAB1")
        end
        at(start,-31,6,z,1,12,1,black)
        at(start,-25,12,z,17,.52,31.8,white)
        at(start,-16.5,11.82,z,.28,.62,31.8,red)
    end
    local rng=Random.new(472)
    for j=1,90 do
        local side=j%2==0 and 1 or -1
        local h=rng:NextNumber(35,112)
        local pos=V(rng:NextNumber(-430,910),-h*.48,130+side*rng:NextNumber(335,490))*U
        part(world,"Coast",CF(pos)*CFrame.Angles(0,rng:NextNumber(0,3),.47),h*1.5,h*2,h*1.7,
            j%3==0 and "58727A" or "6B858B",false,Enum.Material.Slate)
    end
    for j=1,150 do
        local p=c.sample(rng:NextNumber(0,c.length))
        local side=j%2==0 and -1 or 1
        local gap=rng:NextNumber(26,56)
        local px,pz=p.x-p.dz*gap*side,p.z+p.dx*gap*side
        local clear=not (px>-145 and px<130 and pz<40 and pz>-40)
        for _,q in ipairs(pts) do
            if (px-q.x)^2+(pz-q.z)^2<25^2 then clear=false break end
        end
        if clear then
            local f=CF(px*U,0,pz*U)*CFrame.Angles(0,j,0)
            local ht=rng:NextNumber(5,12)
            at(f,0,ht*.25,0,.6,ht*.55,.6,"654E40")
            at(f,0,ht*.68,0,ht*.43,ht*.65,ht*.42,j%2==0 and "225548" or "406E54")
            at(f,0,ht*.97,0,ht*.26,ht*.32,ht*.25,"436D52")
        end
    end
    world.Parent=workspace
    return road,barriers,surfaces
end
return S
