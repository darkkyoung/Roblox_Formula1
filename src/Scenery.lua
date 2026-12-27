-- Entire venue is built from local primitives. No external asset loading.
local S={}
local U=1/.28
local V=Vector3.new
local CF=CFrame.new
local color=Color3.fromHex
local black,white,red,sea="152732","F6F4E9","DA3429","337398"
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
            at(base,352*col,-.56,87*row,352,1,174,"79994D","road",Enum.Material.Grass,"Grass")
            at(base,550*col,-3.80,270*row,550,2,540,sea,nil,Enum.Material.SmoothPlastic,"Sea").Reflectance=.12
        end
    end
    local pts=c.points
    -- Cross sections at a joint share the angle bisector. In the segment's
    -- tangent frame the cut station is affine in signed lateral offset.
    local n=#pts-1
    local edges={}
    for i=1,n do
        local a,b=pts[i],pts[i+1]
        local length=b.s-a.s
        edges[i]={x=(b.x-a.x)/length,z=(b.z-a.z)/length,len=length}
    end
    local function miter(a,b)
        return (a.x*b.z-a.z*b.x)/(1+a.x*b.x+a.z*b.z)
    end
    for i=1,n do
        local a,b=pts[i],pts[i+1]
        local e=edges[i]
        local start=miter(edges[(i-2)%n+1],e)
        local finish=-miter(e,edges[i%n+1])
        local f=CFrame.lookAt(V(a.x,0,a.z)*U,V(b.x,0,b.z)*U)
        local function ribbon(lo,hi,y,h,tint,solid,mat,name)
            if lo>hi then lo,hi=hi,lo end
            local w,x=hi-lo,(hi+lo)*.5
            local a0,a1=lo*start,hi*start
            local b0,b1=e.len+lo*finish,e.len+hi*finish
            -- Narrow ornamental strips need only one part per segment.
            if name=="Armco" or name=="PaintBorder" then
                local a,b=(a0+a1)*.5,(b0+b1)*.5
                part(world,name,f*CF(x*U,y*U,-(a+b)*U*.5),w,h,b-a,tint,false,mat)
                return
            end
            local first,last=math.max(a0,a1),math.min(b0,b1)
            assert(last>first,"Inverted road section")
            local base=f*CF(x*U,y*U,-(first+last)*U*.5)
            local parent=solid=="road" and road or solid==true and barriers or world
            part(parent,name,base,w,h,last-first,tint,solid~=nil,mat)
            local function tip(z0,z1,sign)
                local span=math.abs(z1-z0)
                if span<.00035 then return end
                local up=V(0,0,sign)
                local back=V((z0-z1)*sign>0 and 1 or -1,0,0)
                local rot=CFrame.fromMatrix(V(),up:Cross(back),up,back)
                local frame=f*CF(x*U,y*U,-(z0+z1)*U*.5)*rot
                part(parent,name,frame,h,span,w,tint,solid~=nil,mat,"Wedge")
            end
            tip(a0,a1,1)
            tip(b0,b1,-1)
            if solid=="road" then
                surfaces[#surfaces+1]={x=a.x,z=a.z,fx=e.x,fz=e.z,lo=lo,hi=hi,
                    start=start,finish=finish,len=e.len,top=y+h/2,name=name}
            end
        end
        local curve=a.dx*b.dz-a.dz*b.dx
        local curved=math.abs(curve)>.005
        ribbon(-8,8,-.135,.27,c.asphalt or "484951","road",Enum.Material.Asphalt,"Asphalt")
        for _,side in ipairs({-1,1}) do
            ribbon(side*7.69,side*7.88,.011,.016,white,nil,nil,"Edge")
            if curved then
                ribbon(side*8,side*9.1,-.022,.112,i%2==0 and (c.kerb or red) or white,"road",Enum.Material.Concrete,"Kerb")
            else
                ribbon(side*8,side*9.1,-.027,.054,c.apron or "6D897D","road",nil,"Apron")
            end
            if not curved and side==1 and a.x> -161 and b.x<=85 and math.abs(a.z)<.0001 then
                ribbon(9.1,13.85,-.084,.168,"374856","road",Enum.Material.Asphalt,"PitLane")
                ribbon(13.34,13.51,.013,.014,"FBC747",nil,nil,"PitPaint")
            end
            if curved then
                ribbon(side*8.94,side*9.09,.036,.012,white,nil,nil,"PaintBorder")
                -- Metallic horizontal rails on the outside of turns.
                if curve*side<0 then
                    for k=1,3 do
                        ribbon(side*14.68,side*14.75,.265*k,.112,k==2 and "778591" or "B6BEC4",nil,Enum.Material.Metal,"Armco")
                    end
                end
            end
            local outside=curve*side<-.005
            if outside then
                ribbon(side*9.1,side*14.745,-.065,.06,"B9AD96","road",Enum.Material.Sand,"Gravel")
            end
            ribbon(side*14.745,side*15.255,.52,1.27,
                outside and "47525B" or (curved and "97A2A8" or "263742"),
                true,Enum.Material.Concrete,"Barrier")
            if outside or not curved then
                ribbon(side*14.73,side*15.27,1.25,.19,black,nil,nil,"Coping")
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
    -- Physical pit wall with a clear entrance before the upstream end,
    -- protected service apron, and unobstructed merge after the downstream end.
    at(start,9.05,.46,52,.42,.92,68,"B9C3CA",true,Enum.Material.Concrete,"PitDivider")
    at(start,9.05,.97,52,.50,.14,68,"273744",nil,Enum.Material.Metal,"PitRail")
    for i=0,16 do
        at(start,9.05,1.27,85-i*4,.10,.59,.11,"D2D9DC",nil,Enum.Material.Metal,"PitFence")
    end
    for _,x in ipairs({-86,-18}) do
        at(start,9.05,.53,-x,.48,1.06,.26,"F3B737",nil,nil,"PitEnd")
    end
    at(start,11.50,.016,125,3.0,.023,.36,"F4C54B",nil,nil,"PitEntry")
    at(start,11.50,.016,90,3.0,.023,.36,"F4C54B",nil,nil,"PitEntry")
    at(start,10.95,.016,20,3.07,.023,.36,"F4C54B",nil,nil,"PitExit")
    local entry=at(start,12.1,3.25,119,4.0,1.05,.15,"142638",nil,nil,"PitSign")
    panel(entry,"AUTO PIT",white)
    local endSign=at(start,12.1,3.25,-19,4.0,1.05,.15,"142638",nil,nil,"PitSign")
    panel(endSign,"EXIT",white)
    local signals=venue and venue.build(S,c,world,panel)
    world.Parent=workspace
    return road,barriers,surfaces,signals,world
end
return S
