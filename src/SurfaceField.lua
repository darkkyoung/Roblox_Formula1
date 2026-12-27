-- Indexed copies of the generated drive-surface rectangles. This is for tyre
-- contact/material and sporting track limits; the centre raycast recovers Y and ground.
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
    -- Track limits are the outer edge of the painted white line, not
    -- the asphalt/material edge. Use each tyre contact rectangle (metres).
    -- SAT against the actual mitered asphalt strip also covers curved seams
    -- and contact where only the edge of the tyre is still on the white line.
    local LIMIT=7.88
    local function touches(r,x,z,fx,fz,hw,hl)
        local dx,dz=x-r.x,z-r.z
        local a,b=dx*r.fx+dz*r.fz,-dx*r.fz+dz*r.fx
        local lo,hi=math.max(r.lo,-LIMIT),math.min(r.hi,LIMIT)
        if lo>hi then return false end
        if b>=lo and b<=hi and a>=b*r.start and a<=r.len+b*r.finish then return true end
        local u,v=fx*r.fx+fz*r.fz,-fx*r.fz+fz*r.fx
        -- The strip is a convex four-sided polygon. Project both shapes
        -- on the strip face normals and the wheel's two local axes.
        local function overlap(nx,ny)
            local p1=lo*(r.start*nx+ny)
            local p2=nx*r.len+lo*(r.finish*nx+ny)
            local p3=nx*r.len+hi*(r.finish*nx+ny)
            local p4=hi*(r.start*nx+ny)
            local centre=a*nx+b*ny
            local extent=hl*abs(u*nx+v*ny)+hw*abs(-v*nx+u*ny)
            return centre+extent>=math.min(p1,p2,p3,p4)-1e-6 and
                centre-extent<=math.max(p1,p2,p3,p4)+1e-6
        end
        return overlap(0,1) and overlap(1,-r.start) and overlap(1,-r.finish)
            and overlap(u,v) and overlap(-v,u)
    end
    function self:withinLimits(x,z,angle,wheels,delta)
        local fx,fz=math.cos(angle),math.sin(angle)
        local sx,sz=math.cos(angle+(delta or 0)),math.sin(angle+(delta or 0))
        for i,w in ipairs(wheels) do
            local wx,wz=x-w.z*fx-w.x*fz,z-w.z*fz+w.x*fx
            local ux,uz=fx,fz
            if i<=2 then ux,uz=sx,sz end
            for cx=floor((wx-.24)/CELL),floor((wx+.24)/CELL) do
                local col=self.cells[cx]
                if col then
                    for cz=floor((wz-.24)/CELL),floor((wz+.24)/CELL) do
                        for _,r in ipairs(col[cz] or {}) do
                            if r.name=="Asphalt" and r.lo and touches(r,wx,wz,ux,uz,i<=2 and .158 or .1945,.10) then
                                return true
                            end
                        end
                    end
                end
            end
        end
        return false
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
