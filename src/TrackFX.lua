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
    for k=1,20 do
        mark("ServiceStripe",-85+(k-.5)*3.15,4,.025,.13,.012,2.65,"46F1D0")
        mark("ServiceStripe",-85+(k-.5)*3.15,8,.025,.13,.012,2.65,"46F1D0")
    end
    for i=1,6 do
        mark("ServiceBox",-75+i*7,6,.03,3.6,.014,.45,"46F1D0").Transparency=.42
    end
    for i=1,34 do
        local p=mark("PaceMark",0,0,.038,.53,.018,2.8,"55DEBB")
        p.Transparency=1
        strip[i]=p
    end
    local prev,active
    local limits={}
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
            p.Color=Color3.fromHex(excess>2 and "FF5039" or excess>-3 and "FFBD36" or "53E3C5")
        end
    end
end
return FX
