-- Optional local Studio synthesis. Missing or restricted audio APIs never block play.
local Motor={}
function Motor.new()
    local function connect()
        local writer=Instance.new("AudioStreamWriter")
        local output=Instance.new("AudioDeviceOutput")
        writer.Layout=Enum.AudioChannelLayout.Mono
        writer.Parent=workspace
        output.Parent=workspace
        local wire=Instance.new("Wire")
        wire.SourceInstance=writer
        wire.TargetInstance=output
        wire.Parent=writer
        local rate=writer.SampleRate
        assert(rate>=8000 and buffer and writer:Space()>=0)
        local phase,t,level,frequency=0,0,0,100
        local prevTone,beep=0,0
        local sin=math.sin
        return function(state,tone,muted)
            if tone~=prevTone and tone~=0 then beep=.13 end
            prevTone=tone
            local amount=math.min(writer:Space(),math.ceil(rate*.04))
            if amount<1 then return end
            local samples=buffer.create(amount*4)
            local hz=state.rpm/60
            local target=muted and 0 or (.025+.038*state.gas+.03*state.speed/96)
            local pitch=tone==4 and 1140 or 750
            for n=0,amount-1 do
                frequency=frequency+(hz-frequency)*.002
                phase=(phase+frequency/rate)%1
                level=level+(target-level)*.003
                t=t+1/rate
                local a=phase*6.2831853
                local wave=level*(sin(a)+.70*sin(3*a)+.32*sin(6*a)+.14*sin(9*a))
                if state.firing then wave=wave+level*.45*sin(a*8) end
                if beep>0 and not muted then
                    wave=wave+.10*sin(t*6.2831853*pitch)*math.min(1,beep*28)
                end
                beep=math.max(0,beep-1/rate)
                buffer.writef32(samples,4*n,wave)
            end
            writer:Write({samples})
        end
    end
    local ok,write=pcall(connect)
    return function(state,tone,muted)
        if ok then ok=pcall(write,state,tone,muted) end
        return ok
    end
end
return Motor
