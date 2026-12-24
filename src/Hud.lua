local Hud={}
local ink,white,dim,orange,mint="0A1823","F8F6EA","B2C6CE","FF6037","42F1D3"
local colors={}
local function color(hex)
    if not colors[hex] then colors[hex]=Color3.fromHex(hex) end
    return colors[hex]
end
local function timer(t)
    if not t then return "--:--.---" end
    local ms=math.floor(t*1000+.5)
    return string.format("%02d:%02d.%03d",math.floor(ms/60000),math.floor(ms/1000)%60,ms%1000)
end
local function box(parent,x,y,w,h,c,alpha,radius,cls)
    local f=Instance.new(cls or "Frame")
    f.Size=UDim2.fromOffset(w,h)
    f.Position=UDim2.fromOffset(x,y)
    f.BackgroundColor3=color(c or ink)
    f.BackgroundTransparency=alpha or 0
    f.BorderSizePixel=0
    f.Parent=parent
    if radius then
        local corner=Instance.new("UICorner")
        corner.CornerRadius=UDim.new(0,radius)
        corner.Parent=f
    end
    return f
end
local function label(p,x,y,w,h,msg,sz,c,font,align)
    local l=box(p,x,y,w,h,ink,1,nil,"TextLabel")
    l.Font=font or Enum.Font.GothamBold
    l.TextColor3=color(c or white)
    l.TextSize=sz
    l.TextXAlignment=align or Enum.TextXAlignment.Left
    l.Text=msg
    return l
end
local center=Enum.TextXAlignment.Center
local right=Enum.TextXAlignment.Right
local mono=Enum.Font.Code
function Hud.new(c,player,touch,button)
    local g=Instance.new("ScreenGui")
    g.Name="Race Instruments"
    g.ResetOnSpawn=false
    g.DisplayOrder=12
    g.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    g.Parent=player:WaitForChild("PlayerGui")
    local scales={}
    local function panel(x,y,w,h,ax,ay,alpha)
        local f=box(g,0,0,w,h,ink,alpha or .1,5)
        f.AnchorPoint=Vector2.new(ax,ay)
        f.Position=UDim2.new(ax,x,ay,y)
        local scale=Instance.new("UIScale")
        scale.Parent=f
        scales[#scales+1]=scale
        return f
    end
    local raceOnly={}
    local function racePanel(...)
        local p=panel(...)
        p.Visible=false
        raceOnly[#raceOnly+1]=p
        return p
    end
    local function action(p,x,y,w,h,txt,cmd,primary)
        local b=box(p,x,y,w,h,primary and mint or "233746",0,4,"TextButton")
        b.Text=txt
        b.Font=Enum.Font.GothamBold
        b.TextColor3=color(primary and ink or white)
        b.TextSize=15
        b.AutoButtonColor=true
        b.Activated:Connect(function() button(b,cmd) end)
        return b
    end
    local heavy=Enum.Font.GothamBlack
    local menu=panel(26,0,374,430,0,.5,.055)
    box(menu,0,0,374,5,orange,0,2)
    label(menu,22,21,334,18,"PHILAMENT   /   FORMULA SERIES   ·   v1.6.1",13,mint)
    label(menu,20,43,334,47,"BREAKWATER",39,white,heavy)
    label(menu,22,91,332,25,"2.369 KM     /     3 LAPS     /     6 CARS",14,dim)
    local tyre=action(menu,21,130,161,41,"","tyre")
    local level=action(menu,190,130,162,41,"","level")
    local strategy=label(menu,22,175,331,25,"",14,dim)
    action(menu,21,211,331,48,touch and "START RACE" or "START RACE     [ENTER]","race",true)
    action(menu,21,268,160,43,touch and "PRACTICE" or "PRACTICE   [P]","practice")
    action(menu,190,268,162,43,touch and "FLYING START" or "FLYING START   [F]","flying")
    box(menu,21,329,331,1,"425463")
    label(menu,22,340,330,19,"WALL TEST     /     APPROACH ANGLE",12,dim)
    for j,degrees in ipairs({15,45,90}) do
        local title=(touch and "" or ("["..j.."]   "))..degrees.."°"
        local btn=action(menu,21+(j-1)*113,368,105,40,title,degrees)
        btn.TextColor3=color(mint)
    end
    local result=panel(30,0,388,376,0,.5,.035)
    box(result,0,0,7,376,mint,0,3)
    label(result,25,18,334,22,"BREAKWATER     /     FINISH",14,mint)
    local place=label(result,24,43,340,54,"",43,white,heavy)
    local total=label(result,25,101,336,27,"",20,white,mono)
    local times={}
    for i=1,3 do times[i]=label(result,25,118+i*30,340,26,"",17,dim,mono) end
    local record=label(result,25,248,340,24,"",16,mint,mono)
    action(result,25,297,203,52,"RACE AGAIN    [ENTER]","race",true)
    action(result,236,297,128,52,"GRID    [X]","new")
    local lights=panel(0,0,273,94,.5,.19,.08)
    local bulbs={}
    for i=1,3 do bulbs[i]=box(lights,25+(i-1)*79,16,61,61,"394953",0,31) end
    -- Leave the centreline and rear wing clear, including on short screens.
    local top=racePanel(-18,16,268,124,1,0,.12)
    local splits={}
    for i=1,3 do
        local x=12+83*(i-1)
        splits[i]={bar=box(top,x,10,77,3,"586675"),txt=label(top,x,15,77,21,"S"..i,14,dim,mono,center)}
    end
    local clock=label(top,11,37,244,44,"00:00.000",39,white,heavy,right)
    local best=label(top,12,88,243,22,"BEST   --:--.---",17,mint,mono,right)
    local title=panel(18,16,240,74,0,0,.12)
    box(title,0,0,5,74,orange)
    local lap=label(title,18,9,109,31,"LAP  01",21,white,heavy)
    local raceTitle=label(title,128,11,98,26,"PRACTICE",13,mint,nil,right)
    local cp=label(title,18,40,209,24,"",15,dim,mono)
    local test=panel(18,16,268,150,0,0,.08)
    box(test,0,0,5,150,orange)
    local testName=label(test,17,9,237,22,"",14,mint)
    local entry=label(test,17,34,237,29,"",22,white,heavy)
    local gap=label(test,17,69,237,20,"",16,white,mono)
    local normal=label(test,17,91,237,20,"",15,mint,mono)
    label(test,17,119,237,18,touch and "GRID   /   SELECT ANGLE" or "1  2  3   RETEST      X   GRID",13,dim,mono)
    local gauge=racePanel(touch and 0 or -18,-16,298,128,touch and .5 or 1,1,.11)
    local segments={}
    for i=1,24 do segments[i]=box(gauge,13+(i-1)*11.45,12,9,6,"425667",0,1) end
    box(gauge,13,28,53,59,"243644",0,4)
    local gear=label(gauge,13,28,53,57,"1",41,mint,heavy,center)
    local speed=label(gauge,67,22,127,69,"0",58,white,heavy,right)
    label(gauge,208,36,77,22,"KM/H",15,white)
    local rpm=label(gauge,208,57,86,22,"3000",14,dim,mono)
    local boost=label(gauge,14,95,59,21,"BOOST",12,mint)
    box(gauge,73,101,162,9,"344750",0,2)
    local fill=box(gauge,73,101,162,9,mint,0,2)
    local charge=label(gauge,235,95,50,21,"100%",14,mint,mono,right)
    local map=racePanel(18,touch and 185 or -16,250,117,0,touch and 0 or 1,.22)
    local function project(p) return 19+(p.x+220)*.218,15+p.z*.218 end
    for i=1,#c.points-1 do
        local x,y=project(c.points[i])
        local a,b=project(c.points[i+1])
        local dx,dy=a-x,b-y
        local line=box(map,(a+x)/2,(b+y)/2,math.sqrt(dx^2+dy^2)+1.5,3.2,"AFBEC5",0,2)
        line.AnchorPoint=Vector2.new(.5,.5)
        line.Rotation=math.deg(math.atan2(dy,dx))
    end
    local mx,my=project(c.points[1])
    box(map,mx-1,my-6,3,12,white)
    local rivals={}
    for i=1,5 do rivals[i]=box(map,0,0,7,7,dim,0,4) end
    local dot=box(map,0,0,10,10,orange,0,6)
    local mark=label(map,12,84,225,23,"",15,mint,mono,center)
    local posPanel=panel(18,97,240,75,0,0,.10)
    local position=label(posPanel,12,7,88,42,"",32,white,heavy)
    local compound=label(posPanel,90,10,140,28,"",15,dim,nil,right)
    box(posPanel,14,53,215,7,"384550",0,3)
    local tread=box(posPanel,14,53,215,7,mint,0,3)
    local textPanel=panel(18,touch and 307 or 184,350,141,0,0,.04)
    local debugText=label(textPanel,12,7,326,127,"",14,white,mono)
    textPanel.Visible=false
    local hint=panel(0,20,310,36,.5,0,.12)
    local info=label(hint,0,0,310,36,"",15,white,nil,center)
    result.Visible=false
    lights.Visible=false
    posPanel.Visible=false
    hint.Visible=false
    local keys,viewPad
    if not touch then
        keys=panel(0,-16,346,66,.5,1,.16)
        label(keys,9,8,328,23,"ARROWS / WASD    CTRL / SPACE  BOOST",15,white,mono,center)
        label(keys,9,34,328,22,"R RESET    X GRID    C VIEW    G LINE    H DATA",13,dim,mono,center)
    else
        local l=racePanel(12,-17,175,157,0,1,1)
        local r=racePanel(-12,-17,175,157,1,1,1)
        local function pad(parent,x,y,w,h,title,action,tint)
            local b=box(parent,x,y,w,h,tint or ink,.17,13,"TextButton")
            b.Font=Enum.Font.GothamBold
            b.Text=title
            b.TextSize=18
            b.TextColor3=color(white)
            b.AutoButtonColor=true
            b.InputBegan:Connect(function(t)
                if t.UserInputType==Enum.UserInputType.Touch then button(t,action) end
            end)
        end
        pad(l,0,80,80,74,"<","left")
        pad(l,90,80,80,74,">","right")
        pad(l,0,15,80,49,"RESET","reset")
        pad(l,90,15,80,49,"GRID","new")
        pad(r,0,80,80,74,"BRAKE","brake")
        pad(r,90,80,80,74,"GAS","gas","167562")
        pad(r,0,15,170,51,"BOOST","boost","CE4323")
        viewPad=racePanel(-18,149,101,38,1,0,.16)
        action(viewPad,0,0,101,38,"VIEW","camera")
    end
    local self={}
    local debug=false
    function self:toggle() debug=not debug end
    local lastW,lastH
    function self:update(rig,state,p,message,a,phase,count,options)
        local size=workspace.CurrentCamera.ViewportSize
        if size.X~=lastW or size.Y~=lastH then
            lastW,lastH=size.X,size.Y
            local scale=math.clamp(math.min(size.X/975,size.Y/600),.32,1.19)
            for _,v in ipairs(scales) do v.Scale=scale end
            posPanel.Position=UDim2.new(0,18,0,23+74*scale)
            textPanel.Position=UDim2.new(0,18,0,29+(touch and 284 or 149)*scale)
            if touch then
                map.Position=UDim2.new(0,18,0,30+149*scale)
                viewPad.Position=UDim2.new(1,-18,0,22+124*scale)
            end
            hint.Position=UDim2.new(.5,0,0,size.X<570 and 84 or 18)
        end
        local active=phase=="practice" or phase=="race" or phase=="lights"
        menu.Visible=phase=="grid"
        result.Visible=phase=="finish"
        lights.Visible=phase=="lights"
        for _,v in ipairs(raceOnly) do v.Visible=active end
        test.Visible=active and options.test~=nil
        title.Visible=active and not test.Visible
        top.Visible=title.Visible
        map.Visible=title.Visible
        if keys then keys.Visible=active and not test.Visible and (not state.running or debug) end
        posPanel.Visible=active and not a.practice
        textPanel.Visible=active and debug
        hint.Visible=active and phase~="lights" and message~=nil
        info.Text=message or ""
        if menu.Visible then
            tyre.Text=(touch and "" or "T   /   ")..(options.hard and "HARD" or "SOFT")
            level.Text=(touch and "" or "B   /   ")..(options.pro and "PRO" or "CLUB")
            strategy.Text=options.hard and "Endurance   ·   No pit stop needed" or "Faster starts   ·   Pit after lap 2"
            return
        end
        if result.Visible then
            place.Text=a.rank==1 and "VICTORY" or string.format("P%d   /   6",a.rank)
            total.Text="TOTAL   "..timer(a.finished)
            for i,entry in ipairs(a.records) do
                times[i].Text=string.format("LAP %d   %s   %s",i,timer(entry.time),entry.valid and "" or "INVALID")
            end
            record.Text=string.format("BEST  %s    STOPS %d",timer(state.best),a.stops)
            return
        end
        if lights.Visible then
            for i,v in ipairs(bulbs) do v.BackgroundColor3=color(i<=4-math.ceil(count) and "FF452F" or "394953") end
        end
        raceTitle.Text=a.practice and "PRACTICE" or "SPRINT"
        if test.Visible then
            local h=rig.s.impact
            testName.Text=string.format("WALL TEST     /     %d°",options.test)
            entry.Text=h and string.format("%.0f KM/H   ·   %.1f°",h.entry*3.6,h.angle) or "165 KM/H"
            normal.Text=h and string.format("NORMAL OUT   %.1f KM/H",h.outgoing*3.6) or "NORMAL OUT   --"
            gap.Text=h and string.format("REBOUND      %.2f m",h.push) or "ROLLING START"
        end
        position.Text=string.format("P%d/6",a.rank)
        compound.Text=string.format("%s    %d%%",a.hard and "HARD" or "SOFT",math.floor((1-a.wear)*100+.5))
        tread.Size=UDim2.fromOffset(215*(1-a.wear),7)
        tread.BackgroundColor3=color(a.wear>.7 and orange or mint)
        for i,v in ipairs(rivals) do
            local b=a.bots[i]
            v.Visible=b~=nil and not b.finish
            if b then
                local x,y=project(b.p)
                v.Position=UDim2.fromOffset(x-3.5,y-3.5)
                v.BackgroundColor3=color(b.spec.color)
            end
        end
        local s=rig.s
        local pct=s.boost/rig.capacity
        gear.Text=tostring(s.gear)
        speed.Text=tostring(math.floor(rig.speed*3.6+.5))
        rpm.Text=string.format("%d RPM",math.floor(s.rpm))
        for i,bar in ipairs(segments) do
            bar.BackgroundColor3=color(i<=s.rpm/12000*24 and (i>=20 and "FF4849" or i>16 and "FFAD4B" or mint) or "384550")
        end
        fill.Size=UDim2.fromOffset(162*pct,9)
        fill.BackgroundColor3=color(s.firing and white or mint)
        charge.Text=string.format("%.0f%%",pct*100)
        boost.TextColor3=fill.BackgroundColor3
        lap.Text=string.format(a.practice and "LAP  %02d" or "LAP  %d / 3",state.lap)
        local sectors=state.sectors
        if sectors and not test.Visible then
            for i,part in ipairs(splits) do
                local split=sectors.completed[i]
                local live=i==sectors.sector
                local tint=live and white or "586675"
                local text="S"..i
                if split then
                    if not split.valid then
                        tint=orange text="INVALID"
                    elseif split.delta then
                        tint=split.delta>0 and orange or mint
                        text=string.format("%+.3f",split.delta)
                    else
                        tint=mint text=string.format("%.3f",split.time)
                    end
                end
                part.bar.BackgroundColor3=color(live and white or tint)
                part.txt.TextColor3=color((split or live) and tint or dim)
                part.txt.Text=text
            end
        end
        local remaining=(c.length-a.progress%c.length)
        mark.Text=string.format("%4d M   /   %s",math.floor(remaining+.5),state.valid and "TO LINE" or "INVALID")
        clock.Text=timer(state.time)
        clock.TextColor3=color(state.valid and white or orange)
        best.Text="BEST   "..timer(state.best)
        local x,y=project(p)
        dot.Position=UDim2.fromOffset(x-5,y-5)
        if a.practice then
            cp.Text="LAST   "..timer(state.last)
        else
            cp.Text=string.format("TIME %s   PIT %d",timer(a.elapsed),a.stops)
        end
        if textPanel.Visible then
            local rows={string.format("SPRINT GP      GAS %.0f  BRAKE %.0f",s.gas,s.brake),
                string.format("TURN %+d   YAW %+4.0f deg/s",s.turn,math.deg(s.yaw)),
                string.format("SPEED %3.0f   LIMIT %3.0f km/h",s.speed*3.6,s.cap*3.6),
                string.format("HEADING %+5.1f deg",math.deg(s.heading)),
                string.format("SURFACE %-8s WALL %s",s.surface,s.wall>0 and "YES" or "NO"),
                string.format("BOOST %s    GEAR %d",s.firing and "ON" or "OFF",s.gear)}
            debugText.Text=table.concat(rows,"\n")
        end
    end
    return self
end
return Hud
