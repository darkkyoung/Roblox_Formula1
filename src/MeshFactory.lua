-- One mesh per material group, shared by six liveries.
-- All meshes are cosmetic; the kinematic contact footprint is unchanged.
local M={}
local U=1/.28
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local function vector(t,scale) return V(t[1]*scale,t[2]*scale,t[3]*scale) end
local function pose(x,y,z) return CF(x*U,y*U,z*U) end
local base={Paint="F33819",Trim="511723",Accent="FFF7E7",Carbon="15181E",Alloy="8796A5",
    Visor="153044",Helmet="FFFFFF",Light="FF3512",TireF="111317",TireR="111317",RimF="747F8A",RimR="747F8A"}
local function finish(p,name,surfaces)
    if name~="Carbon" and not name:match("^Tire") then return end
    p.Color=Color3.fromHex(base[name])
    -- Clear an imported/stale map first. If an editable image fails, the
    -- native dark material remains rather than showing a bright texture.
    pcall(function() p.TextureID="" end)
    local tex=surfaces and surfaces[name=="Carbon" and "Weave" or "Slick"]
    if tex then pcall(function() p.TextureContent=tex end) end
end
function M.new(pack,surfaces)
    local data={}
    for i=1,4 do for _,g in ipairs(require(pack:WaitForChild("MeshData"..i))) do data[#data+1]=g end end
    local storage=game:GetService("ReplicatedStorage")
    local imported=storage:FindFirstChild("FormulaMeshTemplates")
    local templates,live={},{}
    local scratch,pending,loading
    local modes={baked=0,fixed=0,imported=0}
    local ok,err=pcall(function()
        local assets=game:GetService("AssetService")
        for _,g in ipairs(data) do
            local p=imported and imported:FindFirstChild(g.name)
            if p then assert(p:IsA("MeshPart")) p=p:Clone() modes.imported=modes.imported+1
            else
                local mesh=assert(assets:CreateEditableMesh({FixedSize=false}),"No transient mesh budget ("..g.name..")")
                scratch=mesh
                local vv,nn,uv={},{},{}
                for i=1,#g.v,3 do
                    local j=(i+2)/3
                    vv[j]=mesh:AddVertex(V(g.v[i],g.v[i+1],g.v[i+2])*(U/1000))
                    local x,y,z=(g.v[i]/1000+g.center[1]),(g.v[i+1]/1000+g.center[2]),(g.v[i+2]/1000+g.center[3])
                    if g.name~="Light" then
                        uv[j]=mesh:AddUV(Vector2.new(x-z*.34,y-z*.72))
                    end
                    local n=V(g.n[i],g.n[i+1],g.n[i+2])
                    nn[j]=mesh:AddNormal(n.Magnitude>.001 and n.Unit or V(0,1,0))
                end
                for i=1,#g.t,3 do
                    local a,b,c=g.t[i],g.t[i+1],g.t[i+2]
                    local face=mesh:AddTriangle(vv[a],vv[b],vv[c])
                    mesh:SetFaceNormals(face,{nn[a],nn[b],nn[c]})
                    if uv[a] then mesh:SetFaceUVs(face,{uv[a],uv[b],uv[c]}) end
                end
                -- Release the expensive, variable-size mesh before allocating the next group.
                local cfg={CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise}
                local baked,part=pcall(function()
                    local result,content=assets:CreateDataModelContentAsync(Content.fromObject(mesh))
                    assert(result==Enum.CreateContentResult.Success and content,"Baking unavailable")
                    return assert(assets:CreateMeshPartAsync(content,cfg))
                end)
                if baked then
                    p=part modes.baked=modes.baked+1
                else
                    -- Stable API for clients without DataModelContent support.
                    local fixed=assert(assets:CreateEditableMeshAsync(Content.fromObject(mesh),{FixedSize=true}),
                        "Unable to compact "..g.name)
                    pending=fixed
                    p=assert(assets:CreateMeshPartAsync(Content.fromObject(fixed),cfg))
                    live[#live+1]=fixed pending=nil
                    modes.fixed=modes.fixed+1
                end
                mesh:Destroy() scratch=nil
            end
            loading=p
            p.Name=g.name
            p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
            p.Size=vector(g.size,U)
            p.Material=(g.name:match("^Tire") and Enum.Material.Rubber) or
                ((g.name:match("^Rim") or g.name=="Alloy") and Enum.Material.Metal) or
                g.name=="Light" and Enum.Material.Neon or Enum.Material.SmoothPlastic
            p.Color=Color3.fromHex(base[g.name])
            p.Reflectance=(g.name=="Paint" or g.name=="Trim") and .07 or g.name=="Visor" and .18 or 0
            finish(p,g.name,surfaces)
            templates[g.name]=p loading=nil
        end
    end)
    if not ok then
        if loading then loading:Destroy() end
        for _,p in pairs(templates) do p:Destroy() end
        if scratch then scratch:Destroy() end
        if pending then pending:Destroy() end
        for _,mesh in ipairs(live) do mesh:Destroy() end
        warn("Formula mesh preparation failed; fallback active: "..tostring(err))
        return nil
    end
    print(string.format("Formula mesh ready: %d baked, %d fixed-size, %d imported",modes.baked,modes.fixed,modes.imported))
    return {
        -- Retain compact content for references shared by all cars.
        live=live,templates=templates,modes=modes,
        applySurfaces=function(self,maps)
            surfaces=maps
            for _,name in ipairs({"Carbon","TireF","TireR"}) do
                finish(templates[name],name,maps)
            end
        end,
        build=function(self,scene,d,spec)
            local team=spec or {name="PHILAMENT",number="01",color=base.Paint,trim=base.Trim,accent=base.Accent}
            local function model(name)
                local m=Instance.new("Model") m.Name=name
                local root=scene.part(m,"Pivot",CF(),.05,.05,.05,"0C1119",false)
                root.Transparency=1 m.PrimaryPart=root m.Parent=workspace
                return m
            end
            local shell=model(team.number.." "..team.name)
            local wheels={}
            for i=1,4 do wheels[i]=model(i<=2 and "Front" or "Rear") end
            local paint,trim,accent,helmet,light
            local finishes={}
            local function tint(p,col)
                p.Color=Color3.fromHex(col)
                if finishes[p] then finishes[p].Color=p.Color end
            end
            local function clone(g,parent,wheel)
                local p=templates[g.name]:Clone()
                finish(p,g.name,surfaces)
                p.CFrame=CF(vector(g.center,U)-(wheel and V(0,0,0) or V(0,d.height*U,0)))
                if g.name=="Paint" then p.Color=Color3.fromHex(team.color) paint=p end
                if g.name=="Trim" then p.Color=Color3.fromHex(team.trim) trim=p end
                if g.name=="Accent" or g.name=="Helmet" then p.Color=Color3.fromHex(team.accent) end
                if g.name=="Light" then light=p end
                local name=g.name
                if name=="Accent" then accent=p elseif name=="Helmet" then helmet=p end
                local k=name=="Carbon" and "Carbon" or name:match("^Tire") and "Rubber"
                    or (name:match("^Rim") or name=="Alloy") and "Metal"
                    or name~="Light" and "Paint"
                local proto=k and surfaces and surfaces.pbr and surfaces.pbr[k]
                if proto then
                    local ok=pcall(function()
                        local skin=proto:Clone()
                        local dark=k=="Carbon" or k=="Rubber"
                        skin.Color=dark and Color3.fromHex("FFFFFF") or p.Color
                        local old=p:FindFirstChildOfClass("SurfaceAppearance")
                        if old then old:Destroy() end
                        skin.Parent=p
                        if not dark then finishes[p]=skin end
                    end)
                    if not ok then finish(p,name,surfaces) end
                end
                p.Parent=parent
            end
            for _,g in ipairs(data) do
                if g.name:match("^Tire") or g.name:match("^Rim") then
                    for i=1,4 do if (i<=2 and g.name:sub(-1)=="F") or (i>2 and g.name:sub(-1)=="R") then clone(g,wheels[i],true) end end
                else clone(g,shell,false) end
            end
            local spin,pitch,roll=0,0,0
            local previous,applied
            return function(f,s,contacts,v,dt)
                if previous~=s then previous=s pitch=0 roll=0 end
                local factor=1-math.exp(-dt*16)
                local speed=math.min(1,math.abs(v)/8)
                pitch=pitch+(((s.gas or 0)*.0045-s.brake*.016)*speed-pitch)*factor
                roll=roll+(-s.delta*.071*speed-roll)*factor
                local hit=s.impact
                local recoil=hit and hit.age<.25 and hit.strength*math.sin(hit.age*math.pi/.25)*(1-hit.age/.25) or 0
                shell:PivotTo(f*A(pitch-recoil*.035,0,roll))
                spin=(spin-v*dt/d.radius)%(2*math.pi)
                for i,a in ipairs(contacts) do
                    wheels[i]:PivotTo(f*pose(a.x,a.y-a.length+d.radius,a.z)*A(0,i<=2 and -s.delta or 0,0)*A(spin,0,0))
                end
                light.Color=Color3.fromHex(s.brake>0 and "FF1608" or s.firing and "45FFF0" or base.Light)
            end,function(palette)
                if applied==palette then return end applied=palette
                tint(paint,palette[2]) tint(trim,palette[3])
                local contrast=({GLACIER="162D44",OCEAN="57E8FF",JADE="F9E399",IRIS="F7B3FF",GOLD="312732"})[palette[1]] or base.Accent
                tint(accent,contrast) tint(helmet,contrast)
            end
        end
    }
end
return M
