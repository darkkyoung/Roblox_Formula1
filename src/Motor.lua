-- One mixer plan shared by ordinary Roblox Sound assets and the offline
-- Studio player. RPM harmonics, shift transients, wind and surface texture.
local Motor={}
local keys={"engine","boost","impact","pit","skid","rain","intake","wind","road","shift"}
local function looped(i) return i==1 or (i>=5 and i<=9) end
local function live(ids)
    local sounds={}
    for i,key in ipairs(keys) do
        if i<=6 and (not ids[key] or ids[key]<=0) then return end
    end
    for i,key in ipairs(keys) do
        if not ids[key] or ids[key]<=0 then break end
        local s=Instance.new("Sound")
        s.Name="Breakwater_"..key
        s.Looped=looped(i)
        s.Volume=0
        s.SoundId="rbxassetid://"..string.format("%.0f",ids[key])
        s.Parent=game:GetService("SoundService")
        sounds[i]=s
    end
    return function(volume,pitch,trigger)
        for i,s in ipairs(sounds) do
            s.Volume=volume[i]
            s.PlaybackSpeed=pitch[i]
            if trigger[i] then
                s.TimePosition=0
                s:Play()
            elseif s.Looped then
                if volume[i]>.002 and not s.IsPlaying then s:Play()
                elseif volume[i]<=.002 and s.IsPlaying then s:Stop() end
            end
        end
    end
end
local function studio(data)
    local writer=Instance.new("AudioStreamWriter")
    writer.Layout=Enum.AudioChannelLayout.Mono
    local rate=writer.SampleRate
    assert(rate>=8000 and buffer and writer:Space()>=0)
    local codec=game:GetService("EncodingService")
    local clips,position,gain={}, {}, {}
    local decode={}
    for byte=0,255 do
        local v=255-byte
        local mag=((v%16)*8+132)*2^(math.floor(v/16)%8)-132
        decode[byte]=(v>=128 and -mag or mag)/32768
    end
    for i,k in ipairs(keys) do
        clips[i]=codec:Base64Decode(buffer.fromstring(data[k]))
        position[i]=(looped(i)) and 0 or buffer.len(clips[i])
        gain[i]=0
    end
    local output=Instance.new("AudioDeviceOutput")
    output.Parent=workspace
    local wire=Instance.new("Wire")
    writer.Parent=workspace
    wire.SourceInstance=writer
    wire.TargetInstance=output
    wire.Parent=writer
    return function(vol,pitch,trigger)
        for i=1,#keys do if trigger[i] then position[i]=0 end end
        local amount=math.min(writer:Space(),math.ceil(rate*.06))
        if amount<1 then return end
        local samples=buffer.create(amount*4)
        for i=1,#keys do
            local src,at,level=clips[i],position[i],gain[i]
            local size=buffer.len(src)
            local step=16000*pitch[i]/rate
            local loop=looped(i)
            if at<size and (vol[i]>.001 or level>.001) then
                for j=0,amount-1 do
                    local a=math.floor(at)
                    local x=decode[buffer.readu8(src,a)]
                    local y=decode[buffer.readu8(src,(a+1)%size)]
                    level=level+(vol[i]-level)*.008
                    local sample=buffer.readf32(samples,j*4)+(x+(y-x)*(at-a))*level
                    buffer.writef32(samples,j*4,math.clamp(sample,-1,1))
                    at=at+step
                    if at>=size then
                        if loop then at=at-size else break end
                    end
                end
            end
            position[i],gain[i]=at,level
        end
        writer:Write({samples})
    end
end
function Motor.new(ids,data)
    local ok,play=pcall(live,ids)
    if not ok or not play then ok,play=pcall(studio,data) end
    local firing,hit,service=false,nil,false
    local volume,pitch,start={},{},{}
    local hitVolume=0
    local signal=0
    local last,gear,cut,shiftPitch=nil,nil,0,1
    return function(s,tone,muted,race,dt,camera)
        if not ok then return false end
        local pit=race and race.pit>0
        local rain=race and race.wet or 0
        local speed=math.min(1,math.abs(s.speed)/95)
        local rpm=math.clamp((s.rpm-3000)/9000,0,1)
        local cab=camera==3
        if last~=s then
            last,gear,cut,signal=s,s.gear,0,0
            hit,firing,service=nil,false,false
        end
        start[10]=gear~=s.gear and speed>.07 and not pit and not s.reversing
        if start[10] then
            shiftPitch=s.gear>gear and 1.12 or .84
            cut=.086
        end
        gear=s.gear
        local torque=1-.56*cut/.086
        cut=math.max(0,cut-(dt or 1/60))
        if s.impact and s.impact~=hit then hitVolume=.22+.55*s.impact.strength end
        start[2],start[3],start[4]=s.firing and not firing,s.impact and s.impact~=hit and s.impact.strength>.02,pit and not service
        volume[1],pitch[1]=(.17+.20*s.gas+.065*speed)*torque*(cab and .86 or 1),.52+.82*rpm
        volume[2],pitch[2]=.47,1+.06*speed
        volume[3],pitch[3]=hitVolume,.93
        volume[4],pitch[4]=.58,1
        volume[5],pitch[5]=math.min(.32,math.max(s.brake*speed*.38,(s.load-.64)*speed*.81)),.81+speed*.28
        volume[6],pitch[6]=rain*.32,.94+.12*speed
        volume[7]=(.016+.19*rpm)*(.34+.66*s.gas)*torque*(s.firing and 1.24 or 1)
        pitch[7]=.36+.98*rpm
        volume[8]=speed*speed*(cab and .31 or .21)+(s.firing and .065 or 0)
        pitch[8]=.75+.44*speed
        local curb=s.surface=="Kerb"
        local terrain=math.max(s.offroad or 0,curb and .59 or 0)
        volume[9]=math.min(.36,(.018+.52*terrain)*math.sqrt(speed))
        pitch[9]=(curb and .57 or s.surface=="Gravel" and 1.16 or .84)+speed*.53
        -- A short mechanical click per light, with a higher release cue.
        -- Trigger downstream of the transmission model, so no torque cut.
        if tone and tone>0 and tone~=signal then
            start[10]=true
            shiftPitch=tone==6 and 1.82 or 1.30
        end
        signal=tone or 0
        volume[10],pitch[10]=(signal>0 and signal<6) and .25 or .44,shiftPitch
        firing,hit,service=s.firing,s.impact,pit
        if muted then for i=1,#keys do volume[i]=0 start[i]=false end end
        ok=pcall(play,volume,pitch,start)
        return ok
    end
end
return Motor
