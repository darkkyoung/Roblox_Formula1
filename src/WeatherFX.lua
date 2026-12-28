-- Camera-space speed streaks, rain, grade and cockpit tint. Reuse frames.
local FX={}
function FX.new(player,lighting,grade,touch)
    local gui=Instance.new("ScreenGui")
    gui.Name="Visor"
    gui.IgnoreGuiInset=true
    gui.DisplayOrder=2 gui.ResetOnSpawn=false
    gui.Parent=player:WaitForChild("PlayerGui")
    local function rect(tint)
        local f=Instance.new("Frame")
        f.BackgroundColor3=Color3.fromHex(tint)
        f.AnchorPoint=Vector2.new(.5,.5)
        f.BorderSizePixel=0 f.Visible=false f.Parent=gui
        return f
    end
    local streaks,drops={},{}
    for i=1,touch and 19 or 34 do
        local f=rect(i%3==0 and "9CFFEE" or "E7FBFF")
        streaks[i]=f
    end
    for i=1,touch and 30 or 56 do
        local f=rect("D5E8F9") f.Rotation=104
        drops[i]=f
    end
    local glow=Instance.new("BloomEffect")
    glow.Name="Signal bloom" glow.Threshold=1.25 glow.Intensity=.12 glow.Size=17 glow.Parent=lighting
    local air=Instance.new("Atmosphere")
    air.Name="Coastal haze" air.Offset=.09 air.Parent=lighting
    local sky={
        {14.18,2.64,{180,215,242},{255,246,230},{114,138,157},.213,.27,.065},
        {17.17,2.95,{255,197,149},{255,229,203},{140,124,135},.265,.55,.12},
        {8.07,2.38,{169,196,217},{226,241,255},{106,128,156},.252,.4,.055}
    }
    local function tint(t,w)
        return Color3.fromRGB(t[1]+(153-t[1])*w,t[2]+(172-t[2])*w,t[3]+(192-t[3])*w)
    end
    local time,lastWet,lastId,lastLight=0,-1,0,-1
    local wasFast,wasWet=false,false
    return function(dt,cam,c,wet,boost,reduce)
        time=time+dt
        if reduce then boost=0 end
        glow.Enabled=not reduce
        local size=cam.ViewportSize
        local w,h=size.X,size.Y
        if w<1 or h<1 then return end
        if math.abs(lastWet-wet)>.01 or c.id~=lastId or math.abs(lastLight-boost)>.018 then
            local p=sky[c.id]
            lighting.ClockTime=p[1]
            lighting.Brightness=p[2]*(1-.48*wet)+boost*.12
            lighting.Ambient=Color3.fromRGB(54+wet*12,61+wet*15,78+wet*18)
            lighting.OutdoorAmbient=tint(p[5],wet*.34)
            lighting.EnvironmentDiffuseScale=.69-.15*wet
            lighting.EnvironmentSpecularScale=.82+.16*wet
            lighting.ShadowSoftness=.18+.58*wet
            lighting.ExposureCompensation=(c.id==2 and .09 or -.03)-.08*wet
            air.Color=tint(p[3],wet)
            air.Decay=tint(p[5],wet)
            air.Density=p[6]+wet*.098
            air.Haze=p[7]+wet*.9
            air.Glare=p[8]*(1-wet)
            glow.Intensity=.09+boost*.29+.035*wet
            grade.TintColor=tint(p[4],wet*.38+boost*.15)
            grade.Contrast=.072+.046*boost-.022*wet
            grade.Saturation=.062+.055*boost-.21*wet
            lastWet,lastId,lastLight=wet,c.id,boost
        end
        local show=not reduce and boost>.02
        if show or wasFast then
            for i,f in ipairs(streaks) do
                f.Visible=show
                if show then
                    local t=(time*(1.47+(i%7)*.14)+i*.618)%1
                    local angle=i*2.39996
                    local x,y=math.cos(angle)*w,math.sin(angle)*h
                    local distance=(.305+.31*t*t)/math.max(math.abs(math.cos(angle)),math.abs(math.sin(angle)))
                    f.Position=UDim2.fromOffset(w*.5+x*distance,h*.44+y*distance)
                    f.Size=UDim2.fromOffset((.016+.122*t*t)*w*(i%2==0 and .72 or 1),1+i%3)
                    f.Rotation=math.deg(math.atan2(y,x))
                    f.BackgroundTransparency=1-.49*boost*math.sin(math.pi*t)^2
                end
            end
        end
        wasFast=show
        local rain=not reduce and wet>.03
        if rain or wasWet then
            for i,f in ipairs(drops) do
                local visible=rain and i<=wet*#drops
                f.Visible=visible
                if visible then
                    local t=(time*(1.26+.13*(i%7))+i*.237)%1
                    f.Position=UDim2.fromScale((i*.618-t*.115)%1,t)
                    f.Size=UDim2.fromOffset(15+4*(i%5),1)
                    f.BackgroundTransparency=.73+.06*(i%3)
                end
            end
        end
        wasWet=rain
    end
end
return FX
