-- Indexed copies of the generated drive-surface rectangles. This is for tyre
-- contact/material only; the real centre raycast still recovers Y and ground.
local S={}
local floor,abs=math.floor,math.abs
local CELL=18
function S.new(parts)
    local self={cells={}}
    for _,r in ipairs(parts) do
        local ex=abs(r.fx)*r.l+abs(r.fz)*r.w
        local ez=abs(r.fz)*r.l+abs(r.fx)*r.w
        for cx=floor((r.x-ex)/CELL),floor((r.x+ex)/CELL) do
            local col=self.cells[cx] or {}
            self.cells[cx]=col
            for cz=floor((r.z-ez)/CELL),floor((r.z+ez)/CELL) do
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
                if r.top>top and abs(dx*r.fx+dz*r.fz)<=r.l+1e-6 and abs(-dx*r.fz+dz*r.fx)<=r.w+1e-6 then
                    top,name=r.top,r.name
                end
            end
        end
        return name
    end
    local function load(name)
        return name=="Grass" and 1 or name=="Gravel" and .78 or 0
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
