-- One mixer plan shared by ordinary Roblox Sound assets and the offline
-- Studio player. No synthesized tones, HTTP calls or public audio dependencies.
local Motor={}
local keys={"engine","boost","impact","pit","skid","rain"}
local function live(ids)
    local sounds={}
    for i,key in ipairs(keys) do
        if not ids[key] or ids[key]<=0 then return end
    end
    for i,key in ipairs(keys) do
        local s=Instance.new("Sound")
        s.Name="Breakwater_"..key
        s.Looped=i==1 or i>=5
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
        position[i]=(i==1 or i>=5) and 0 or buffer.len(clips[i])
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
        for i=1,6 do if trigger[i] then position[i]=0 end end
        local amount=math.min(writer:Space(),math.ceil(rate*.06))
        if amount<1 then return end
        local samples=buffer.create(amount*4)
        for i=1,6 do
            local src,at,level=clips[i],position[i],gain[i]
            local size=buffer.len(src)
            local step=16000*pitch[i]/rate
            local loop=i==1 or i>=5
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
    return function(s,tone,muted,race)
        if not ok then return false end
        local pit=race and race.pit>0
        local rain=race and race.wet or 0
        local speed=math.min(1,s.speed/95)
        if s.impact and s.impact~=hit then hitVolume=.22+.55*s.impact.strength end
        start[2],start[3],start[4]=s.firing and not firing,s.impact and s.impact~=hit and s.impact.strength>.02,pit and not service
        volume[1],pitch[1]=.18+.24*s.gas+.09*speed,.52+math.max(0,s.rpm-3000)/11500
        volume[2],pitch[2]=.59,1
        volume[3],pitch[3]=hitVolume,.93
        volume[4],pitch[4]=.58,1
        volume[5],pitch[5]=math.min(.32,math.max(s.brake*speed*.38,(s.load-.64)*speed*.81)),.81+speed*.28
        volume[6],pitch[6]=rain*.36,1
        firing,hit,service=s.firing,s.impact,pit
        if muted then for i=1,6 do volume[i]=0 start[i]=false end end
        ok=pcall(play,volume,pitch,start)
        return ok
    end
end
return Motor
