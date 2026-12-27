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
    local time,lastWet,lastId,lastLight=0,-1,0,-1
    local wasFast,wasWet=false,false
    return function(dt,cam,c,wet,boost,reduce)
        time=time+dt
        local size=cam.ViewportSize
        local w,h=size.X,size.Y
        if w<1 or h<1 then return end
        if math.abs(lastWet-wet)>.01 or c.id~=lastId or math.abs(lastLight-boost)>.018 then
            local day=({14.85,16.73,9.73})[c.id]
            lighting.ClockTime=day
            lighting.Brightness=2.46-1.15*wet+boost*.18
            lighting.FogColor=Color3.fromRGB(181-57*wet,207-64*wet,225-60*wet)
            lighting.FogStart=495-280*wet
            lighting.FogEnd=3710-2400*wet
            grade.TintColor=Color3.fromRGB(255-26*wet-20*boost,252-10*wet,249+6*boost)
            grade.Contrast=.083+.055*boost
            grade.Saturation=.026+.095*boost-.23*wet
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
                    local distance=(.27+.40*t)/math.max(math.abs(math.cos(angle)),math.abs(math.sin(angle)))
                    f.Position=UDim2.fromOffset(w*.5+x*distance,h*.44+y*distance)
                    f.Size=UDim2.fromOffset((.023+.14*t)*w*(i%2==0 and .72 or 1),1+i%3)
                    f.Rotation=math.deg(math.atan2(y,x))
                    f.BackgroundTransparency=1-.58*boost*math.sin(math.pi*t)^2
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
