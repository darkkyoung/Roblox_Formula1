-- Continuous inner faces of the visible track barriers. Flat, closed course.
-- A miter at each course vertex removes the end faces of the overlapping Parts.
-- All distances are metres; index once, query only nearby faces in the hot loop.
local W={}
local sqrt,min,max,abs,floor=math.sqrt,math.min,math.max,math.abs,math.floor
local CELL,PAD=12,5.5
local function clamp(v,a,b) return max(a,min(b,v)) end
function W.new(c)
    local field={cells={},faces={},queries=0,near=0}
    local pts=c.points
    local n=#pts-1
    local dist=14.60 -- visible inner face 14.745; reserve seam/wing clearance
    local dx,dz={},{}
    for i=1,n do
        local a,b=pts[i],pts[i+1]
        local x,z=b.x-a.x,b.z-a.z
        local l=sqrt(x*x+z*z)
        dx[i],dz[i]=x/l,z/l
    end
    for _,side in ipairs({-1,1}) do
        local vertices={}
        for i=1,n do
            local j=(i-2)%n+1
            local nx,nz=-(dz[j]+dz[i])*side,(dx[j]+dx[i])*side
            local scale=dist/(nx*(-dz[i]*side)+nz*dx[i]*side)
            vertices[i]={x=pts[i].x+nx*scale,z=pts[i].z+nz*scale}
        end
        for i=1,n do
            local a,b=vertices[i],vertices[i%n+1]
            local x,z=b.x-a.x,b.z-a.z
            local l=sqrt(x*x+z*z)
            local tx,tz=x/l,z/l
            local f={x=a.x,z=a.z,tx=tx,tz=tz,nx=tz*side,nz=-tx*side,len=l}
            field.faces[#field.faces+1]=f
            for cx=floor((min(a.x,b.x)-PAD)/CELL),floor((max(a.x,b.x)+PAD)/CELL) do
                local col=field.cells[cx] or {}
                field.cells[cx]=col
                for cz=floor((min(a.z,b.z)-PAD)/CELL),floor((max(a.z,b.z)+PAD)/CELL) do
                    local bucket=col[cz] or {}
                    col[cz]=bucket
                    bucket[#bucket+1]=f
                end
            end
        end
    end
    local function candidates(self,x,z)
        local col=self.cells[floor(x/CELL)]
        return col and col[floor(z/CELL)]
    end
    -- Four conservative wing/body corners + two side points. The footprint
    -- encloses the rendered car, not just the carrier or its centre.
    local offsets={2.86,1.03,2.86,-1.03,-2.18,1.03,-2.18,-1.03,0,1.03,0,-1.03}
    local function contact(bucket,x,z,angle,margin)
        local fx,fz=math.cos(angle),math.sin(angle)
        local deepest,normalX,normalZ,alongX,alongZ,armX,armZ=0
        for k=1,#offsets,2 do
            local a,b=offsets[k],offsets[k+1]
            local px,pz=x+fx*a-fz*b,z+fz*a+fx*b
            local best,face,qx,qz=math.huge
            for _,f in ipairs(bucket) do
                local vx,vz=px-f.x,pz-f.z
                local t=clamp(vx*f.tx+vz*f.tz,0,f.len)
                local ex,ez=vx-f.tx*t,vz-f.tz*t
                local ds=ex*ex+ez*ez
                if ds<best then best,face,qx,qz=ds,f,ex,ez end
            end
            if face and best<25 then
                local signed=qx*face.nx+qz*face.nz
                -- At miter vertices use the face normal, never the wall-part end cap.
                local penetration=(margin or .045)-signed
                if penetration>deepest then
                    deepest,normalX,normalZ=penetration,face.nx,face.nz
                    alongX,alongZ=face.tx,face.tz
                    -- Compress a flat bumper symmetrically instead of choosing
                    -- a random corner for a square-on strike.
                    local front=math.min(1,math.abs(fx*face.nz-fz*face.nx)/.14)
                    local side=math.min(1,math.abs(fx*face.nx+fz*face.nz)/.13)
                    armX,armZ=fx*a*side-fz*b*front,fz*a*side+fx*b*front
                end
            end
        end
        return deepest,normalX,normalZ,alongX,alongZ,armX,armZ
    end
    function field:resolve(x,z,angle)
        local bucket=candidates(self,x,z)
        self.queries=self.queries+1
        if not bucket then return x,z end
        local close=false
        for _,f in ipairs(bucket) do
            local vx,vz=x-f.x,z-f.z
            local t=clamp(vx*f.tx+vz*f.tz,0,f.len)
            local ex,ez=vx-f.tx*t,vz-f.tz*t
            if ex*ex+ez*ez<3.6^2 then close=true break end
        end
        if not close then return x,z end
        self.near=self.near+1
        local hit,nx,nz,tx,tz,rx,rz
        for _=1,5 do
            bucket=candidates(self,x,z)
            if not bucket then break end
            local depth,a,b,u,v,ax,az=contact(bucket,x,z,angle)
            if depth<=1e-8 then break end
            if not hit then hit,nx,nz,tx,tz,rx,rz=true,a,b,u,v,ax,az end
            x,z=x+a*depth,z+b*depth
        end
        return x,z,hit,nx,nz,tx,tz,rx,rz
    end
    -- A stationary car at the resolved clearance is still touching. Keep
    -- steering recovery available without repeatedly applying impact braking.
    function field:touch(x,z,angle,margin)
        local bucket=candidates(self,x,z)
        if not bucket then return nil end
        local depth,nx,nz=contact(bucket,x,z,angle,margin or .075)
        if depth>0 then return nx,nz end
    end
    function field:penetration(x,z,angle)
        local bucket=candidates(self,x,z)
        return bucket and contact(bucket,x,z,angle) or 0
    end
    return field
end
return W
