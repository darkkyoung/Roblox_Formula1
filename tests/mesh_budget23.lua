-- Exercise the real MeshFactory with a simulated client memory budget.
-- This is not a Roblox engine or GPU benchmark.
local expected=0
for i=1,4 do
    for _,g in ipairs(dofile("src/MeshData"..i..".lua")) do expected=expected+#g.t/3 end
end
assert(expected>0 and expected<=19500,"project mesh budget exceeded")
local function run(kind)
    local cap,used,peak,active,peakDynamic=160000,0,0,0,0
    local scratchCount,parts,destroyed=0,0,0
    local function alloc(cost,transient)
        if used+cost>cap then return nil end
        used=used+cost peak=math.max(peak,used)
        if transient then
            active=active+1 scratchCount=scratchCount+1
            peakDynamic=math.max(peakDynamic,active)
        end
        local m={vertices=0,triangles=0}
        function m:AddVertex() self.vertices=self.vertices+1 return self.vertices end
        function m:AddNormal() return 1 end
        function m:AddUV() return 1 end
        function m:AddTriangle(a,b,c) assert(a and b and c) self.triangles=self.triangles+1 return self.triangles end
        function m:SetFaceNormals(f,ns) assert(f and #ns==3) end
        function m:SetFaceUVs(f,uv) assert(f and #uv==3) end
        function m:Destroy()
            assert(not self.dead)
            self.dead=true used=used-cost
            if transient then active=active-1 end
        end
        return m
    end
    local function enum()
        return setmetatable({},{__index=function(_,k) return k end})
    end
    Enum=setmetatable({},{__index=function() return enum() end})
    Content={fromObject=function(o) return {object=o} end}
    local V={}
    local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z,Magnitude=1},V) end
    function V.__mul(a,b) return v(a.X*b,a.Y*b,a.Z*b) end
    Vector3={new=v} Vector2={new=function(x,y) return {x,y} end}
    CFrame={new=function() end,Angles=function() end}
    Color3={fromHex=function(s) return s end}
    local imported=nil
    local asset={}
    function asset:CreateEditableMesh(opt)
        assert(opt.FixedSize==false)
        return alloc(20000,true)
    end
    function asset:CreateDataModelContentAsync(c)
        if kind~="baked" then error("data model content disabled") end
        assert(not c.object.dead)
        return "Success",{opaque=true,triangles=c.object.triangles}
    end
    function asset:CreateEditableMeshAsync(c,opt)
        assert(opt.FixedSize==true and not c.object.dead)
        if kind=="fail" and scratchCount==3 then return nil end
        local fixed=alloc(c.object.triangles+16,false)
        fixed.triangles=c.object.triangles
        return fixed
    end
    function asset:CreateMeshPartAsync(c)
        assert(c.opaque or (c.object and not c.object.dead))
        parts=parts+1
        return {content=c,Destroy=function(self) assert(not self.dead) self.dead=true destroyed=destroyed+1 end}
    end
    local storage={FindFirstChild=function() return imported end}
    game={GetService=function(_,k) return k=="AssetService" and asset or storage end}
    local messages={}
    warn=function(msg) messages[#messages+1]=msg end
    local old=require
    require=function(k) return dofile("src/"..k..".lua") end
    local report=dofile("src/MeshFactory.lua").new({WaitForChild=function(_,k) return k end})
    require=old
    if kind=="fail" then
        assert(not report and used==0 and destroyed==parts and active==0 and #messages==1)
        print("PASS | compact allocation failure releases all created templates and reserved mesh memory")
        return
    end
    assert(report and parts==12 and scratchCount==12 and peakDynamic==1 and active==0)
    local count=0
    for _,part in pairs(report.templates) do
        local c=part.content
        if c.opaque then count=count+c.triangles else assert(not c.object.dead) count=count+c.object.triangles end
    end
    assert(count==expected)
    if kind=="baked" then assert(report.modes.baked==12 and used==0 and peak==20000)
    else assert(report.modes.fixed==12 and used==expected+12*16 and peak<40000) end
    report:applySurfaces({Weave="CARBON",Slick="TIRE"})
    assert(report.templates.Carbon.TextureContent=="CARBON")
    assert(report.templates.TireF.TextureContent=="TIRE")
    print("PASS |",kind,parts,"groups",count,"triangles, peak reserved triangle-equivalents",peak)
end
run("baked") run("fixed") run("fail")
