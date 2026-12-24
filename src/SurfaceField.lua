-- Indexed copies of the generated drive-surface rectangles. This is for tyre
-- contact/material only; the real centre raycast still recovers Y and ground.
local S={}
local floor,abs=math.floor,math.abs
local CELL=18
function S.new(parts)
    local self={cells={}}
    for _,r in ipairs(parts) do
        local x,z,ex,ez
        if r.lo then
            x,z=r.x+r.fx*r.len*.5,r.z+r.fz*r.len*.5
            local width=math.max(abs(r.lo),abs(r.hi))
            local l=r.len*.5+width*math.max(abs(r.start),abs(r.finish))
            ex,ez=abs(r.fx)*l+abs(r.fz)*width,abs(r.fz)*l+abs(r.fx)*width
        else
            x,z=r.x,r.z
            ex,ez=abs(r.fx)*r.l+abs(r.fz)*r.w,abs(r.fz)*r.l+abs(r.fx)*r.w
        end
        for cx=floor((x-ex)/CELL),floor((x+ex)/CELL) do
            local col=self.cells[cx] or {}
            self.cells[cx]=col
            for cz=floor((z-ez)/CELL),floor((z+ez)/CELL) do
                local bucket=col[cz] or {}
                col[cz]=bucket
                bucket[#bucket+1]=r
            end
        end
    end
    function self:at(x,z)
        local col=self.cells[floor(x/CELL)]
        local bucket=col and col[floor(z/CELL)]
        local top,name=-math.huge,"Grass"
        if bucket then
            for _,r in ipairs(bucket) do
                local dx,dz=x-r.x,z-r.z
                if r.top>top then
                    local along,across=dx*r.fx+dz*r.fz,-dx*r.fz+dz*r.fx
                    if r.lo then
                        if across>=r.lo-1e-6 and across<=r.hi+1e-6 and along>=across*r.start-1e-6
                            and along<=r.len+across*r.finish+1e-6 then top,name=r.top,r.name end
                    elseif abs(along)<=r.l+1e-6 and abs(across)<=r.w+1e-6 then
                        top,name=r.top,r.name
                    end
                end
            end
        end
        return name
    end
    local function load(name)
        return name=="Grass" and 1 or name=="Gravel" and .84 or 0
    end
    function self:penalty(x,z,angle,wheels,centre)
        local fx,fz=math.cos(angle),math.sin(angle)
        local total=0
        for _,wheel in ipairs(wheels) do
            -- Vehicle-local Z is rearwards, X is right.
            total=total+load(self:at(x-wheel.z*fx-wheel.x*fz,z-wheel.z*fz+wheel.x*fx))
        end
        -- Keep a centre-raycast safeguard at overlaps/edge seams.
        -- Centre off-road implies at least half the footprint is off track.
        return math.max(total/#wheels,load(centre)*.5)
    end
    return self
end
return S
