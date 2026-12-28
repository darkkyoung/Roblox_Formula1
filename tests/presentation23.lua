-- Instrument the four map sets and optional fallback without rendering.
math.clamp=function(x,a,b) return math.max(a,math.min(b,x)) end
local function tuple(...) return {...} end
Vector2={new=tuple} Vector3={new=function(x,y,z) return setmetatable({x,y,z},{__mul=function(v,s) return {v[1]*s,v[2]*s,v[3]*s} end}) end}
Color3={fromHex=function(s) return s end,fromRGB=tuple}
NumberSequence={new=tuple} ColorSequence={new=tuple}
NumberSequenceKeypoint={new=tuple} NumberRange={new=tuple}
Enum={NormalId={Back="Back"}}
Content={fromObject=function(o) return o end}
Random={new=function() return {NextNumber=function(_,a,b) return a+math.random()*(b-a) end} end}
local writes=0
buffer={create=function(n) return {size=n} end,writeu8=function(t,i,v)
    assert(i>=0 and i<t.size and v==math.floor(v) and v>=0 and v<=255)
    writes=writes+1
end}
local service={CreateEditableImage=function() return {WritePixelsBuffer=function() end} end,
    CreateSurfaceAppearanceAsync=function(_,props)
        for _,key in ipairs({"ColorMap","MetalnessMap","NormalMap","RoughnessMap"}) do assert(props[key]) end
        return props
    end}
game={GetService=function() return service end}
local warnCount=0
warn=function() warnCount=warnCount+1 end
local mat=dofile("src/Materials.lua")
local m={images={},Weave={},Slick={}}
mat.new(m)
assert(writes==13*64*64*4 and m.pbr.Carbon.ColorMap==m.Weave and m.pbr.Rubber.ColorMap==m.Slick)
assert(m.pbr.Metal.RoughnessMap~=m.pbr.Paint.RoughnessMap)
service.CreateSurfaceAppearanceAsync=function() error("unavailable") end
mat.new(m)
assert(warnCount==1 and next(m.pbr)==nil and m.Weave and m.Slick)
local objects={}
Instance={new=function(class)
    local obj={ClassName=class,Clear=function(self) self.cleared=true end}
    objects[#objects+1]=obj
    return obj
end}
local effects=dofile("src/Wake.lua").new({})
local state={speed=75,brake=1,load=.8,offroad=0,firing=false}
local function check(name,n)
    local found=0
    for _,o in ipairs(objects) do if o.Name==name and o.Enabled then found=found+1 end end
    assert(found==n,name)
end
effects(state,0,false,.016)
check("Brake smoke",2) check("Rain spray",0)
state.brake=0 state.offroad=.8
effects(state,0,false,.016)
check("Runoff dust",2) check("Brake smoke",0)
state.offroad=0 state.firing=true
effects(state,1,false,.016)
check("Rain spray",2) check("Boost slipstream",2)
local total=#objects
for j=1,500 do effects(state,1,true,.016) end
check("Boost slipstream",0) check("Rain spray",0)
assert(total==#objects)
print("PASS | PBR image bytes, four map sets, fallback, smoke, spray, dust, boost, reduced effects, instance reuse")
