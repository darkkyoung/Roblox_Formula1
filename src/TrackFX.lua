-- Lightweight speed guide and service strip for the flat Breakwater course.
local FX={}
local U=1/.28
function FX.new(scene,c,line)
    local parent=Instance.new("Folder")
    parent.Name="Sprint markings"
    parent.Parent=workspace
    local strip={}
    local function mark(name,d,offset,y,w,h,len,tint)
        local cf=scene.frame(c.sample(d))*CFrame.new(offset*U,y*U,0)
        return scene.part(parent,name,cf,w,h,len,tint,false,Enum.Material.Neon)
    end
    for i=1,34 do
        local p=mark("PaceMark",0,0,.038,.66,.018,2.24,"98E442")
        p.Transparency=1
        strip[i]=p
    end
    -- Low-opacity rubber paths through the braking and apex zones.
    -- Cosmetic only, below the guide. Endpoints share the sampled driving line.
    local countMarks=math.ceil(c.length/6)
    for i=0,countMarks-1 do
        local t=i*c.length/countMarks
        local p,q=line(t),line(t+c.length/countMarks)
        if p.limit<50 and math.abs(p.z)>.3 then
            local dx,dz=q.x-p.x,q.z-p.z
            local len=math.sqrt(dx*dx+dz*dz)
            local m={x=(p.x+q.x)*.5,z=(p.z+q.z)*.5,dx=dx/len,dz=dz/len}
            local f=scene.frame(m)
            for _,side in ipairs({-1,1}) do
                local rubber=scene.part(parent,"RubberTrace",f*CFrame.new(side*.79*U,.007*U,0),.32,.009,len,
                    "17191E",false,Enum.Material.Asphalt)
                rubber.Transparency=.84+.035*math.sin(i*.42)
                rubber.CastShadow=false
            end
        end
    end
    local prev,active
    local limits,states={},{}
    local colors={Color3.fromHex("FF5039"),Color3.fromHex("FFB531"),Color3.fromHex("98E442")}
    local count=math.ceil(c.length/5)
    local step=c.length/count
    return function(progress,speed,enabled)
        if not enabled then
            if active then for _,p in ipairs(strip) do p.Transparency=1 end end
            active=false
            return
        end
        local base=math.floor(progress/step)
        if not active or prev~=base then
            for i,p in ipairs(strip) do
                local point=line((base+i)*step)
                limits[i]=point.limit
                p.CFrame=scene.frame(point)*CFrame.new(0,.042*U,0)
                p.Transparency=.28+math.max(0,i-24)*.06
            end
            active=true prev=base
        end
        for i,p in ipairs(strip) do
            local limit=limits[i]
            local excess=speed-limit
            local state=excess>2 and 1 or excess>-3 and 2 or 3
            if states[i]~=state then
                p.Color=colors[state]
                states[i]=state
            end
        end
    end,parent
end
return FX
