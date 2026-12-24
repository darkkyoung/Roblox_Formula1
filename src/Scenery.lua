-- Entire venue is built from local primitives. No external asset loading.
local S={}
local U=1/.28
local V=Vector3.new
local CF=CFrame.new
local color=Color3.fromHex
local black,white,red,sea="152732","F6F4E9","FF502C","227F99"
local function part(parent,name,frame,sx,sy,sz,tint,solid,mat,kind)
    local p=Instance.new(kind=="Wedge" and "WedgePart" or "Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=solid==true
    p.CanQuery=solid==true
    p.CanTouch=false
    p.CastShadow=sy>.45 and sy<35 and name~="Grass" and name~="Sea"
    p.Material=mat or Enum.Material.SmoothPlastic
    p.Color=color(tint)
    p.Size=V(sx,sy,sz)*U
    if kind and kind~="Wedge" then p.Shape=kind end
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
    gui.LightInfluence=.25
    gui.MaxDistance=850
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
function S.build(c,venue)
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
            at(base,352*col,-.56,87*row,352.04,1,174.04,"759452","road",Enum.Material.Grass,"Grass")
            at(base,550*col,-3.80,270*row,550.04,2,540.04,sea,nil,Enum.Material.SmoothPlastic,"Sea").Reflectance=.12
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
        at(f,0,-.135+(i%2)*.001,0,c.width,.27,len+1.02,"50565B","road",Enum.Material.Asphalt,"Asphalt")
        for _,side in ipairs({-1,1}) do
            at(f,side*7.79,.01,0,.19,.015,len+.38,white)
            if curved then
                at(f,side*8.55,-.026,0,1.12,.112,len+.8,i%2==0 and red or white,"road",nil,"Kerb")
            else
                at(f,side*8.55,-.025,0,1.12,.05,len+.1,"178E89","road",nil,"Apron")
            end
            local outside=curve*side<-.005
            if outside then
                at(f,side*11.9,-.065,0,5.65,.06,len+1.17,"CDB68C","road",Enum.Material.Sand,"Gravel")
            end
            at(f,side*15,.52,0,.51,1.27,len+1.48,
                outside and (i%4<2 and red or white) or (curved and "C3CACA" or "223440"),
                true,Enum.Material.Concrete,"Barrier")
            if outside or not curved then
                at(f,side*15,1.22,0,.54,.19,len+1.46,black)
            end
        end
    end
    for _,warning in ipairs(c.signs) do
        for _,dist in ipairs({150,100,50}) do
            local f=S.frame(c.sample(warning.s-dist))
            for _,side in ipairs({1,-1}) do
                at(f,side*15.65,1.72,0,.14,3.65,.14,black)
                local board=at(f,side*15.65,3.56,0,2.8,1.51,.18,white)
                panel(board,tostring(dist),black)
            end
        end
        local f=S.frame(c.sample(warning.s-15))
        local side=warning.side
        local board=at(f,side*16,3.32,0,4.8,1.68,.2,red)
        panel(board,side==-1 and (warning.kmh.."  >>") or ("<<  "..warning.kmh),white)
    end
    -- Repeated chevron boards on the outside of the corners.
    for i=2,#pts-1,4 do
        local a,b=pts[i],pts[i+1]
        local cross=a.dx*b.dz-a.dz*b.dx
        if math.abs(cross)>.01 then
            local side=cross>0 and -1 or 1
            local f=S.frame(a)*CF(side*16.05*U,2.22*U,0)*CFrame.Angles(0,-side*.78,0)
            panel(at(f,0,0,0,3.7,1.55,.18,black),side==-1 and ">>>" or "<<<",white)
        end
    end
    local start=S.frame(pts[1])
    for j=0,1 do
        for i=0,31 do
            at(start,i*.5-7.75,.013,j*.5-.25,.5,.018,.5,(i+j)%2==0 and white or black)
        end
    end
    -- The starting boxes sit under the actual six cars, including the front row.
    for i=0,11 do
        local sx=({0,-3,3.9,-1.9,2.8,-3.6})[i+1] or (i%2==0 and 3 or -3)
        local sz=(i<6 and -i*8 or (i-5)*8)-2.8
        at(start,sx,.012,sz,3,.018,.15,white)
        for _,side in ipairs({-1,1}) do at(start,sx+side*1.43,.012,sz+.9,.14,.018,1.85,white) end
    end
    local signals=venue and venue.build(S,c,world,panel)
    world.Parent=workspace
    return road,barriers,surfaces,signals
end
return S
