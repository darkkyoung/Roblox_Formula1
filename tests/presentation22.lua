-- Geometry payload and presentation-only telemetry. Run from the repository root.
math.clamp=function(v,a,b) return math.max(a,math.min(v,b)) end
local C=dofile("src/Circuit.lua")
local M=dofile("src/Intervals.lua")
local show=M.new(C)
local b={progress=0,spec={name="MIRA",color="1DD9C4"}}
local a={mode=3,progress=0,elapsed=0,bots={b}}
local order=show(a,{})
assert(order[1].id==0 and order[2].gap=="—")
a.elapsed=1 a.progress=15 b.progress=20
order=show(a,{})
assert(order[1].name=="MIRA" and order[2].gap=="+0.250" and order[2].id==0)
a.elapsed=2 a.progress=35 b.progress=25
order=show(a,{})
assert(order[1].id==0 and order[2].gap=="+0.500")
a.elapsed=3 a.finished=2.81 b.finish=2.6
order=show(a,{})
assert(order[1].id==1 and order[2].gap=="+0.210")
local live={mode=7,elapsed=0,progress=0}
local p={name="TEST",steps=1,x=C.gates[1].x,z=C.gates[1].z}
local link={peers={p}}
order=show(live,link)
assert(#order==2 and order[1].name=="TEST" and order[2].gap=="—")
p.gone=true live.elapsed=1
assert(#show(live,link)==1)
assert(#show({practice=true,elapsed=0},{})==0)
print("PASS | shared-station timing, overtakes, finish order, disconnects, practice mode")
local groups,verts,triangles=0,0,0
local seen={}
for i=1,3 do
    for _,g in ipairs(dofile("src/MeshData"..i..".lua")) do
        assert(not seen[g.name] and #g.v==#g.n and #g.v%3==0 and #g.t%3==0)
        seen[g.name]=true
        groups=groups+1 verts=verts+#g.v/3 triangles=triangles+#g.t/3
        for j=1,#g.t,3 do
            local function sub(a,b)
                a,b=g.t[a]*3,g.t[b]*3
                assert(a<=#g.v and a>0 and b<=#g.v and b>0)
                return g.v[a-2]-g.v[b-2],g.v[a-1]-g.v[b-1],g.v[a]-g.v[b]
            end
            local x,y,z=sub(j+1,j)
            local u,v,w=sub(j+2,j)
            assert(y*w~=z*v or z*u~=x*w or x*v~=y*u,g.name.." degenerate face")
        end
    end
end
assert(groups==12 and seen.Light and seen.Carbon and seen.TireF and seen.TireR)
print("PASS | mesh groups / template vertices / triangles",groups,verts,triangles)
-- Exercise all texture byte writes and both wedge orientations without GPU services.
local count=0
local function tuple(...) return {...} end
Content={fromObject=function(i) return i end}
Vector2={new=tuple}
buffer={create=function(n) return {n=n,min=255,max=0} end,writeu8=function(t,i,c)
    assert(i>=0 and i<t.n and c>=0 and c<256 and c==math.floor(c))
    if i%4~=3 then t.min=math.min(t.min,c) t.max=math.max(t.max,c) end
    count=count+1
end}
Random={new=function() return {NextNumber=function() return math.random()*2-1 end} end}
local assets={CreateEditableImage=function() return {WritePixelsBuffer=function(self,_,_,data) self.min=data.min self.max=data.max end} end}
game={GetService=function() return assets end}
warn=error
local F=dofile("src/Finishes.lua")
local maps=F.new()
assert(count==128*128*4*5 and maps.Sea and maps.Turf and maps.Road and maps.Weave and maps.Slick)
assert(maps.Weave.min>=20 and maps.Weave.max<=55,"carbon map must be dark")
assert(maps.Slick.min>=15 and maps.Slick.max<=35,"slick map must be dark")
print("PASS | dark baked RGB ranges",maps.Weave.min,maps.Weave.max,maps.Slick.min,maps.Slick.max)
local textures={}
Instance={new=function(k) assert(k=="Texture") local t={} textures[#textures+1]=t return t end}
Enum={NormalId={Top="Top",Right="Right",Left="Left"}}
local function part(name,axis)
    local cls=axis and "WedgePart" or "Part"
    return {Name=name,IsA=function(_,s) return cls==s end,CFrame={RightVector={Y=axis}}}
end
F.apply({GetDescendants=function() return {part("Asphalt"),part("Asphalt",1),part("Asphalt",-1),part("Kerb")} end},maps)
assert(#textures==3 and textures[1].Face=="Top" and textures[2].Face=="Right" and textures[3].Face=="Left")
print("PASS | texture RGBA ranges, road and joint face assignment")
