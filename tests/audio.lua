-- Check that the approved-asset mixer responds to game state and that
-- one-shot sounds are triggered on transitions only. No device required.
local D=dofile("src/Dynamics.lua")
local M=dofile("src/Motor.lua")
local clips=dofile("src/Samples.lua")
for k,v in pairs(dofile("src/SamplesB.lua")) do clips[k]=v end
local keys={"engine","boost","impact","pit","skid","rain"}
local ids,sounds={},{}
for i,key in ipairs(keys) do
    assert(#clips[key]>20000 and #clips[key]%4==0 and clips[key]:match("^[A-Za-z0-9+/=]+$"))
    ids[key]=100000000000000+i
end
game={GetService=function(_,name) assert(name=="SoundService") return {} end}
Instance={new=function(cls)
    assert(cls=="Sound")
    local sound={plays=0}
    function sound:Play() self.plays=self.plays+1 self.IsPlaying=true end
    function sound:Stop() self.IsPlaying=false end
    sounds[#sounds+1]=sound
    return sound
end}
local mix=M.new(ids,clips)
local s=D.new()
local a={pit=0,wet=0}
assert(mix(s,0,false,a) and #sounds==6 and sounds[1].plays==1)
assert(sounds[1].SoundId=="rbxassetid://100000000000001")
local idle=sounds[1].PlaybackSpeed
s.firing=true s.speed=79 s.gas=1 s.rpm=10800
assert(mix(s,0,false,a) and mix(s,0,false,a))
assert(sounds[2].plays==1 and sounds[1].PlaybackSpeed>idle)
s.firing=false s.brake=1 s.impact={strength=.8}
a.wet=1
assert(mix(s,0,false,a))
a.pit=2
assert(mix(s,0,false,a))
for _,sound in ipairs(sounds) do assert(sound.plays==1 and sound.Volume>0) end
assert(mix(s,0,true,a))
for _,sound in ipairs(sounds) do assert(sound.Volume==0) end
print("PASS | six packed clips, live mixer mock, RPM, boost, impact, skid, pit, rain, mute")
