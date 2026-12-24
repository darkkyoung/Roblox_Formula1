local Hud={}
local ink,white,dim,orange,mint="101820","F7F6F0","AABAC6","FF5B32","5DE4CE"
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
        local f=box(g,0,0,w,h,ink,alpha or .1,9)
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
        local b=box(p,x,y,w,h,primary and mint or "263542",0,6,"TextButton")
        b.Text=txt
        b.Font=Enum.Font.GothamBold
        b.TextColor3=color(primary and ink or white)
        b.TextSize=15
        b.AutoButtonColor=true
        b.Activated:Connect(function() button(b,cmd) end)
        return b
    end
    local heavy=Enum.Font.GothamBlack
    local menu=panel(30,0,388,384,0,.5,.035)
    box(menu,0,0,7,384,orange,0,3)
    label(menu,25,19,335,20,"PHILAMENT     /     FORMULA SERIES",13,mint)
    label(menu,23,49,353,44,"BREAKWATER",40,white,heavy)
    label(menu,25,94,337,26,"SPRINT    /    3 LAPS    /    6 CARS",15,dim)
    local tyre=action(menu,24,138,168,42,"","tyre")
    local level=action(menu,200,138,164,42,"","level")
    local strategy=label(menu,25,187,340,25,"",14,dim)
    action(menu,24,226,340,51,"START RACE     [ENTER]","race",true)
    action(menu,24,286,340,39,"FREE PRACTICE     [P]","practice")
    label(menu,25,338,343,23,"ARROWS / WASD      CTRL / SPACE  BOOST",13,white,mono)
    if not touch then
        label(menu,25,358,343,21,"WALL TEST     1  15°    2  45°    3  90°",13,mint,mono)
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
    local lights=panel(0,0,273,94,.5,.28,.08)
    local bulbs={}
    for i=1,3 do bulbs[i]=box(lights,25+(i-1)*79,16,61,61,"394953",0,31) end
    local top=racePanel(16,14,244,99,0,0)
    box(top,13,14,4,16,orange)
    local lap=label(top,25,9,78,26,"LAP  01",15)
    local raceTitle=label(top,94,9,136,26,"BREAKWATER",12,dim,nil,right)
    local clock=label(top,12,33,214,32,"00:00.000",31,white,mono)
    local best=label(top,15,65,215,25,"BEST   --:--.---",16,mint,mono)
    local gauge=racePanel(0,-15,330,108,.5,1)
    local segments={}
    for i=1,22 do segments[i]=box(gauge,13+(i-1)*13.9,11,11.5,6,"384550",0,2) end
    local gear=label(gauge,10,18,54,55,"1",43,orange,Enum.Font.GothamBlack,center)
    box(gauge,67,29,1,38,"43505B")
    local speed=label(gauge,73,18,106,56,"0",47,white,Enum.Font.GothamBlack,right)
    label(gauge,187,43,59,24,"KM/H",13,dim)
    local rpm=label(gauge,229,27,86,22,"3000",18,white,mono,right)
    label(gauge,240,48,74,15,"RPM",11,dim,nil,right)
    local boost=label(gauge,14,75,69,23,"BOOST",12,mint)
    box(gauge,72,82,192,8,"344750",0,3)
    local fill=box(gauge,72,82,192,8,mint,0,3)
    local charge=label(gauge,263,75,52,23,"100%",14,mint,mono,right)
    local map=racePanel(-16,14,248,116,1,0)
    local function project(p) return 20+(p.x+220)*.213,17+p.z*.213 end
    for i=1,#c.points-1 do
        local x,y=project(c.points[i])
        local a,b=project(c.points[i+1])
        local dx,dy=a-x,b-y
        local line=box(map,(a+x)/2,(b+y)/2,math.sqrt(dx^2+dy^2)+1.5,3.3,"A9B8BF",0,2)
        line.AnchorPoint=Vector2.new(.5,.5)
        line.Rotation=math.deg(math.atan2(dy,dx))
    end
    local mx,my=project(c.points[1])
    box(map,mx-1,my-6,3,12,white)
    local rivals={}
    for i=1,5 do rivals[i]=box(map,0,0,7,7,dim,0,4) end
    local dot=box(map,0,0,10,10,orange,0,6)
    local cp=label(map,13,85,220,21,"",14,white,mono,center)
    local posPanel=panel(16,121,244,77,0,0,.10)
    local position=label(posPanel,12,7,88,42,"",32,white,heavy)
    local compound=label(posPanel,90,10,140,28,"",15,dim,nil,right)
    box(posPanel,14,53,215,7,"384550",0,3)
    local tread=box(posPanel,14,53,215,7,mint,0,3)
    local textPanel=panel(16,204,350,141,0,0,.04)
    local debugText=label(textPanel,12,7,326,127,"",14,white,mono)
    textPanel.Visible=false
    local hint=panel(0,20,310,36,.5,0,.12)
    local info=label(hint,0,0,310,36,"",15,white,nil,center)
    result.Visible=false
    lights.Visible=false
    posPanel.Visible=false
    hint.Visible=false
    if not touch then
        local keys=racePanel(16,-18,278,94,0,1,.22)
        label(keys,12,5,254,21,"WASD / ARROWS   Drive",14,white,mono)
        label(keys,12,26,254,21,"SPACE / CTRL    Boost",14,white,mono)
        label(keys,12,47,254,21,"R  Recover   X  Grid   M  Audio",14,dim,mono)
        label(keys,12,68,254,21,"H Data  C 4 Views  G Line",14,dim,mono)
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
        local viewPad=racePanel(-16,142,101,38,1,0,.16)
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
            local scale=math.clamp(math.min(size.X/975,size.Y/580),.36,1.18)
            for _,v in ipairs(scales) do v.Scale=scale end
            hint.Position=UDim2.new(.5,0,0,size.X<570 and 89 or 18)
        end
        local active=phase=="practice" or phase=="race" or phase=="lights"
        menu.Visible=phase=="grid"
        result.Visible=phase=="finish"
        lights.Visible=phase=="lights"
        for _,v in ipairs(raceOnly) do v.Visible=active end
        posPanel.Visible=active and not a.practice
        textPanel.Visible=active and debug
        hint.Visible=active and phase~="lights" and message~=nil
        info.Text=message or ""
        if menu.Visible then
            tyre.Text=options.hard and "T   /   HARD" or "T   /   SOFT"
            level.Text=options.pro and "B   /   PRO" or "B   /   CLUB"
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
        raceTitle.Text=a.practice and "PRACTICE" or "SPRINT   /   3 LAPS"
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
        rpm.Text=tostring(math.floor(s.rpm))
        for i,bar in ipairs(segments) do
            bar.BackgroundColor3=color(i<=s.rpm/12500*22 and (i>=20 and "FF4849" or i>16 and "FFAD4B" or mint) or "384550")
        end
        fill.Size=UDim2.fromOffset(192*pct,8)
        fill.BackgroundColor3=color(s.firing and white or mint)
        charge.Text=string.format("%.0f%%",pct*100)
        boost.TextColor3=fill.BackgroundColor3
        lap.Text=string.format("LAP  %02d",state.lap)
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
