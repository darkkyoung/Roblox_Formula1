local S=dofile("src/SurfaceField.lua")
local C=dofile("src/Circuit.lua")
local W=dofile("src/Weekend.lua")
local d=dofile("src/Dynamics.lua")
local wheels={}
for i=1,4 do wheels[i]={x=(i%2==0 and 1 or -1)*d.track/2,z=i<=2 and -d.front or d.rear} end
local s=S.new({
    {name="Asphalt",x=0,z=0,fx=1,fz=0,lo=-8,hi=8,start=0,finish=0,len=100,top=0},
    {name="Kerb",x=0,z=0,fx=1,fz=0,lo=8,hi=9.1,start=0,finish=0,len=100,top=.03},
    {name="Gravel",x=50,z=12,fx=1,fz=0,w=3,l=50,top=-.1},
})
local function on(z,h,delta) return s:withinLimits(30,z,h or 0,wheels,delta or 0) end
assert(on(0) and on(8.5) and on(-8.5),"two wheels out remains valid")
assert(on(7.88+d.track/2+.1945-.001),"last tyre edge still touching line")
assert(not on(7.88+d.track/2+.1945+.001),"all contact patches outside line")
assert(not on(9.0) and not on(-9.0),"kerbs do not count")
assert(on(9.2,math.pi/2) and not on(10.5,math.pi/2),"rotated car contact uses front/rear offsets")
assert(s:penalty(30,8.5,0,wheels,"Grass")>=.5,"grass penalty independent")
local p=C.gates[1]
local lap=C.new() lap.running=true
C.advance(lap,.1,p.x-p.dx,p.z-p.dz,p.x+p.dx,p.z+p.dz,true)
assert(lap.valid and lap.index==2)
C.advance(lap,.1,30,10,31,10,false)
assert(not lap.valid)
C.advance(lap,.1,31,0,32,0,true)
assert(not lap.valid,"re-entry does not restore lap")
local race={practice=true,laps=3,mode=1}
local pl={index=#C.gates-2,gateCount=#C.gates,lap=1}
assert(W.pitTrackContact(race,pl,{X=-126,Z=9.5},{heading=0}))
assert(not W.pitTrackContact(race,pl,{X=-70,Z=11},{heading=0}))
race.pitRun={}
assert(W.pitTrackContact(race,pl,{X=-39,Z=11.55},{heading=0}))
print("PASS | tyre contact, white line, kerb, yaw, invalid lap persistence and legal pit entry")
