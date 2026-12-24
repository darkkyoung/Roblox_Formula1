local Hud={}
local ink,white,dim,orange,mint="10141C","F8FAFD","A0ACB9","FF644F","67E0CE"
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
function Hud.new(c,player,touch,button,W,Career)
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
    -- Left setup column leaves the working car and pit buildings visible.
    local menu=panel(24,0,350,450,0,.5,.06)
    box(menu,0,0,4,450,orange)
    
    label(menu,21,12,305,31,"BREAKWATER GP",23,white,heavy)
    local account=label(menu,21,43,309,20,"",13,dim,mono)
    local route=action(menu,21,72,308,47,"","track")
    route.Font=heavy route.TextSize=20
    local summary=label(menu,21,124,308,19,"",14,dim,mono)
    local event=action(menu,21,150,308,41,"","event")
    local description=label(menu,21,194,309,20,"",13,white)
    local tyre=action(menu,21,225,150,34,"","tyre")
    local level=action(menu,179,225,150,34,"","level")
    local weather=action(menu,21,265,150,34,"","weather")
    local fuel=action(menu,179,265,150,34,"","fuel")
    local strategy=label(menu,21,300,308,13,"",11,dim)
    local go=action(menu,21,318,308,46,"","race",true)
    action(menu,21,371,150,32,touch and "PRACTICE" or "PRACTICE   [P]","practice")
    action(menu,179,371,150,32,touch and "FLYING START" or "FLYING START   [F]","flying")
    action(menu,21,409,150,32,touch and "GARAGE" or "GARAGE   [K]","garage")
    local reduce=action(menu,179,409,150,32,"","reduce")
    local notes=label(menu,21,-23,308,20,"",12,white,mono)
    local settings=panel(-18,-17,360,55,1,1,.08)
    local soundToggle=action(settings,8,8,108,39,"","mute")
    local lineToggle=action(settings,123,8,108,39,"","line")
    action(settings,238,8,114,39,"DRILLS","drills")
    local lab=panel(-18,-83,283,78,1,1,.09)
    label(lab,13,5,260,21,"IMPACT LAB   /   WALL ANGLE",12,dim)
    for j,degrees in ipairs({15,45,90}) do
        local title=(touch and "" or ("["..j.."]   "))..degrees.."°"
        action(lab,12+(j-1)*88,30,83,37,title,degrees).TextColor3=color(mint)
    end
    local garage=panel(24,0,412,552,0,.5,.03)
    box(garage,0,0,5,552,mint)
    label(garage,21,15,370,37,"WORKS GARAGE",26,white,heavy)
    local balance=label(garage,22,56,367,23,"",14,mint,mono)
    local parts={}
    for i=1,6 do
        local y=86+(i-1)*51
        label(garage,22,y,172,23,Career.parts[i],16,white,heavy)
        label(garage,22,y+21,188,20,Career.effects[i],13,dim)
        parts[i]=action(garage,214,y,177,40,"","part"..i)
    end
    local perk=action(garage,22,398,369,39,"","perk")
    local progress=label(garage,22,446,369,20,"",14,mint)
    local garageHint=label(garage,22,468,368,20,"",13,dim,mono)
    action(garage,22,496,369,40,"BACK TO GRID","garage",true)
    local contracts=panel(-18,-18,330,209,1,1,.06)
    box(contracts,0,0,330,3,orange)
    local sponsor=label(contracts,15,10,302,23,"",14,mint,heavy)
    local goals={}
    for i=1,3 do goals[i]=label(contracts,15,14+25*i,304,24,"",15,white,mono) end
    label(contracts,15,116,302,23,"Clean run   /   +350 CR   +35 XP each",14,dim)
    local paint=action(contracts,15,151,300,42,"","paint")
    local result=panel(30,0,388,376,0,.5,.035)
    box(result,0,0,7,376,mint,0,3)
    local resultName=label(result,25,18,334,22,"BREAKWATER     /     FINISH",14,mint)
    local place=label(result,24,43,340,54,"",32,white,heavy)
    local total=label(result,25,101,336,27,"",20,white,mono)
    local times={}
    for i=1,3 do times[i]=label(result,25,118+i*30,340,26,"",17,dim,mono) end
    local record=label(result,25,248,340,24,"",16,mint,mono)
    local prize=label(result,25,271,340,22,"",13,white,mono)
    action(result,25,297,203,52,touch and "RACE AGAIN" or "RACE AGAIN    [ENTER]","race",true)
    action(result,236,297,128,52,touch and "GRID" or "GRID    [X]","new")
    local lights=panel(0,0,273,94,.5,.19,.08)
    local bulbs={}
    for i=1,3 do bulbs[i]=box(lights,25+(i-1)*79,16,61,61,"394953",0,31) end
    -- Leave the centreline and rear wing clear, including on short screens.
    local top=racePanel(-20,18,230,111,1,0,.19)
    local splits={}
    for i=1,3 do
        local x=12+70*(i-1)
        splits[i]={bar=box(top,x,91,65,4,"586675"),txt=label(top,x,70,65,18,"S"..i,14,dim,mono,center)}
    end
    local clock=label(top,11,5,209,44,"00:00.000",33,white,heavy,right)
    local best=label(top,12,47,208,20,"BEST   --:--.---",14,mint,mono,right)
    local title=panel(20,18,200,83,0,0,.20)
    box(title,0,0,3,83,orange)
    local lap=label(title,12,10,103,26,"LAP  01",19,white,heavy)
    local raceTitle=label(title,110,10,79,26,"PRACTICE",12,mint,nil,right)
    local cp=label(title,12,40,176,22,"",15,dim,mono)
    local test=panel(18,16,268,150,0,0,.08)
    box(test,0,0,5,150,orange)
    local testName=label(test,17,9,237,22,"",14,mint)
    local entry=label(test,17,34,237,29,"",22,white,heavy)
    local gap=label(test,17,69,237,20,"",16,white,mono)
    local normal=label(test,17,91,237,20,"",15,mint,mono)
    label(test,17,119,237,18,touch and "GRID   /   SELECT ANGLE" or "1  2  3   RETEST      X   GRID",13,dim,mono)
    local gauge=racePanel(touch and 0 or -20,-18,298,128,touch and .5 or 1,1,.15)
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
    local map=racePanel(20,touch and 185 or -18,250,117,0,touch and 0 or 1,.30)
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
    local posPanel=panel(20,108,200,59,0,0,.30)
    local position=label(posPanel,12,5,71,35,"",25,white,heavy)
    local compound=label(posPanel,82,8,106,25,"",13,dim,nil,right)
    box(posPanel,12,44,176,5,"384550",0,3)
    local tread=box(posPanel,12,44,176,5,mint,0,3)
    local textPanel=panel(18,touch and 307 or 184,350,141,0,0,.04)
    local debugText=label(textPanel,12,7,326,127,"",14,white,mono)
    textPanel.Visible=false
    local hint=panel(0,20,310,33,.5,0,.35)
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
    local management=panel(-20,touch and 196 or 148,248,152,1,0,.13)
    box(management,0,0,254,3,orange)
    local weatherNow=label(management,12,7,232,20,"",13,mint,mono)
    local condition=label(management,12,30,230,21,"",15,white,mono)
    local pitHint=label(management,12,55,230,21,"",13,dim,mono)
    local compoundPick=action(management,11,81,104,29,"","tyre")
    local topOff=action(management,121,81,121,29,"","fuel")
    local fix=action(management,11,115,231,28,"","repair")
    local pitPanel=panel(0,-43,327,133,.5,1,.04)
    label(pitPanel,14,9,298,26,"PIT CREW     /     WHEEL GUN",16,white,heavy,center)
    box(pitPanel,17,46,294,18,"485665",0,2)
    box(pitPanel,119,46,96,18,mint)
    local cursor=box(pitPanel,17,45,5,23,white)
    local strike=action(pitPanel,17,79,294,40,"","gun",true)
    local pitShortcut=panel(-20,-151,112,35,1,1,.32)
    local pitBtn=action(pitShortcut,0,0,112,35,touch and "PIT" or "PIT  [I]","pitMenu")
    local energy=label(posPanel,12,29,176,15,"",11,dim,mono,right)
    local pauseButton=panel(0,-17,100,32,.5,1,.4)
    action(pauseButton,0,0,100,36,touch and "PAUSE" or "PAUSE  [O]","pause")
    local shade=box(g,0,0,0,0,"080A0F",.3,nil)
    shade.Size=UDim2.fromScale(1,1)
    shade.Active=true shade.ZIndex=28
    local pauseMenu=panel(0,0,328,225,.5,.5,.015)
    pauseMenu.ZIndex=29
    box(pauseMenu,0,0,328,4,mint)
    label(pauseMenu,17,13,296,34,"RACE PAUSED",22,white,heavy,center)
    action(pauseMenu,17,55,294,46,"RESUME","pause",true)
    local pausedSound=action(pauseMenu,17,110,143,41,"","mute")
    local pausedLine=action(pauseMenu,168,110,143,41,"","line")
    action(pauseMenu,17,161,294,46,"LEAVE TO GRID","new")
    local self={}
    function self:destroy() g:Destroy() end
    local debug=false
    function self:toggle() debug=not debug end
    local lastW,lastH
    function self:update(rig,state,p,message,a,phase,count,options)
        local size=workspace.CurrentCamera.ViewportSize
        if size.X~=lastW or size.Y~=lastH then
            lastW,lastH=size.X,size.Y
            local scale=math.clamp(math.min(size.X/975,size.Y/600),.32,1.19)
            for _,v in ipairs(scales) do v.Scale=scale end
            posPanel.Position=UDim2.new(0,20,0,23+83*scale)
            textPanel.Position=UDim2.new(0,18,0,29+(touch and 284 or 149)*scale)
            management.Position=UDim2.new(1,-20,0,22+(touch and 170 or 111)*scale)
            pitShortcut.Position=touch and UDim2.new(1,-20,0,25+160*scale) or UDim2.new(1,-20,1,-24-128*scale)
            if touch then
                map.Position=UDim2.new(0,18,0,30+149*scale)
                viewPad.Position=UDim2.new(1,-18,0,22+124*scale)
            end
            hint.Position=UDim2.new(.5,0,0,size.X<570 and 84 or 18)
        end
        local active=(phase=="practice" or phase=="race" or phase=="lights") and not options.paused
        local link=options.link
        local profile=link.data
        local rule=W.events[options.mode]
        local tag=Career.grade(profile)
        garage.Visible=phase=="grid" and options.page=="garage"
        contracts.Visible=garage.Visible
        menu.Visible=phase=="grid" and not garage.Visible
        settings.Visible=menu.Visible and not link.waiting
        lab.Visible=settings.Visible and options.drills==true
        result.Visible=phase=="finish"
        lights.Visible=phase=="lights"
        for _,v in ipairs(raceOnly) do v.Visible=active end
        test.Visible=active and options.test~=nil
        title.Visible=active and not test.Visible
        top.Visible=title.Visible
        map.Visible=title.Visible
        if keys then keys.Visible=active and not test.Visible and (not state.running or debug) end
        posPanel.Visible=active and not options.test
        textPanel.Visible=active and debug
        hint.Visible=active and phase~="lights" and message~=nil
        info.Text=message or ""
        management.Visible=posPanel.Visible and not debug and a.mode~=7 and options.pitMenu==true
        local pit=a.pitRun
        pauseButton.Visible=(phase=="race" or phase=="practice" or phase=="lights") and a.mode~=7 and not options.paused and not test.Visible and not pit
        if touch then pauseButton.Position=UDim2.new(.5,0,0,70) end
        shade.Visible=options.paused==true
        pauseMenu.Visible=shade.Visible
        pitShortcut.Visible=posPanel.Visible and a.mode~=7 and not pit
        pausedSound.Text=options.mute and "MUTED" or "SOUND ON"
        pausedLine.Text=options.line and "LINE ON" or "LINE OFF"
        pitPanel.Visible=active and not options.paused and pit and pit.phase=="BOX" or false
        if pitPanel.Visible then
            cursor.Position=UDim2.fromOffset(17+290*pit.fraction,45)
            strike.Text=pit.tried and (pit.good and "CLEAN STOP     −0.40 s" or "SERVICE IN PROGRESS")
                or (touch and "TAP IN GREEN" or "SPACE   /   HIT THE GREEN")
        end
        if options.paused then return end
        if garage.Visible then
            local medals=0
            for i=1,3 do medals=medals+Career.medals(profile,i) end
            sponsor.Text=c.title.."   /   CONTRACTS"
            for i,l in ipairs(goals) do
                l.Visible=W.available(i)
                local t=Career.target(c.id,i)
                local done=(profile.best[c.id.."-"..i] or math.huge)<=t
                l.Text=string.format("%-14s   %02d:%02d     %s",W.events[i].name,math.floor(t/60),t%60,done and "WON" or "OPEN")
                l.TextColor3=color(done and mint or white)
            end
            local style=Career.paint[profile.paint or 1]
            paint.Text=(touch and "" or "L   /   ").."PAINT    "..style[1].."     ›"
            paint.TextColor3=color(style[2])
            balance.Text=string.format("%s    %d XP    /    %d CR",Career.licences[tag],profile.xp,profile.coins)
            for i,b in ipairs(parts) do
                local lvl=profile.level[i]
                b.Text=string.format("LV %d    %s",lvl,lvl==5 and "MAX" or lvl>=tag and "LOCKED" or Career.price(profile,i).." CR")
                b.TextColor3=color(lvl>=tag and dim or mint)
            end
            perk.Text="STAFF   /   "..Career.perks[profile.perk]
            local nextGrade=Career.thresholds[tag+1]
            progress.Text=nextGrade and ("Next licence   "..Career.licences[tag+1].."   /   "..nextGrade.." XP") or "Elite licence attained"
            garageHint.Text=link.note or "Complete events for credits and XP"
            return
        end
        if menu.Visible then
            local function hot(key,name) return (touch and "" or key.."   /   ")..name end
            local live=options.mode==7
            soundToggle.Text=options.mute and "MUTED" or (options.audio and "SOUND ON" or "NO AUDIO")
            lineToggle.Text=options.line and "LINE ON" or "LINE OFF"
            route.Text=live and c.title or hot("Q",c.title)
            event.Text=hot("E",rule.name.."     ›")
            summary.Text=string.format("%.3f KM   •   %d LAP%s   •   %s",c.length/1000,rule.laps,rule.laps==1 and "" or "S",live and "2–6 LIVE" or rule.cars.." CAR"..(rule.cars==1 and "" or "S"))
            account.Text=string.format("%s   %d XP     %d CR   /   %s",Career.licences[tag],profile.xp,profile.coins,link.store)
            description.Text=live and "Multiplayer sprint" or options.mode==3 and "Race one rival" or "Full grid race"
            tyre.Text=live and "HARD" or hot("T",W.tyres[options.tyre])
            level.Text=live and "EQUAL CARS" or hot("B",options.pro and "PRO" or "CLUB")
            weather.Text=live and "CLEAR" or options.mode==6 and W.weather[c.id] or hot("N",W.weather[options.weather])
            fuel.Text=live and "FULL" or hot("Y",W.loads[options.load].." FUEL")
            reduce.Text=hot("V",options.reduce and "LOW FX" or "FULL FX")
            strategy.Text=live and "Same server   ·   wait for another player" or
                (options.load>1 and rule.laps>=2 and "Plan a fuel stop on the previous lap" or
                (options.tyre==1 and "Hard tyres   ·   endurance setup" or options.tyre==2 and "Soft tyres   ·   early pit window" or "Wet tyres   ·   rain setup"))
            go.Text=link.waiting and "WAITING FOR RIVAL    /    CANCEL" or (touch and "START RACE" or "START RACE     [ENTER]")
            local pb=profile.best[c.id.."-"..options.mode]
            notes.Text=link.note or (not options.mesh and "MESH FALLBACK  /  SEE SETUP GUIDE") or (pb and "BEST  "..timer(pb) or "")
            return
        end
        if result.Visible then
            resultName.Text=c.title.."    /    "..a.title
            place.Text=a.failed or (a.mode==7 and not link.result and "CHECKING TIME") or (a.field==1 and "COMPLETE" or a.rank==1 and "VICTORY" or string.format("P%d   /   %d",a.rank,a.field))
            prize.Text=link.note or (a.failed and "Try another run" or a.mode==7 and not link.result and "Waiting for server" or "FINISH REGISTERED")
            total.Text="TOTAL   "..timer(a.finished)
            for i=1,3 do
                local entry=a.records[i]
                times[i].Text=entry and string.format("LAP %d   %s   %s",i,timer(entry.time),entry.valid and "" or "INVALID") or ""
            end
            record.Text=string.format("BEST  %s    STOPS %d",timer(state.best),a.stops)
            return
        end
        if lights.Visible then
            for i,v in ipairs(bulbs) do v.BackgroundColor3=color(i<=4-math.ceil(count) and "FF452F" or "394953") end
        end
        raceTitle.Text=a.practice and "PRACTICE" or ({"GP","TIME","DUEL","KNOCKOUT","GATES","CUP","LIVE"})[a.mode]
        if test.Visible then
            local h=rig.s.impact
            testName.Text=string.format("WALL TEST     /     %d°",options.test)
            entry.Text=h and string.format("%.0f KM/H   ·   %.1f°",h.entry*3.6,h.angle) or "165 KM/H"
            normal.Text=h and string.format("NORMAL OUT   %.1f KM/H",h.outgoing*3.6) or "NORMAL OUT   --"
            gap.Text=h and string.format("REBOUND      %.2f m",h.push) or "ROLLING START"
        end
        position.Text=a.practice and "TYRE" or a.field==1 and "P1" or string.format("P%d/%d",a.rank,a.field)
        if management.Visible then
            weatherNow.Text=string.format("%s    /    WET %d%%",W.weather[a.forecast],math.floor(a.wet*100))
            condition.Text=string.format("%.2f LAP    DMG %d%%",a.fuel,math.floor(a.damage*100))
            pitHint.Text=a.mode==5 and string.format("GATE CLOCK    %.1f s",math.max(0,a.clock)) or
                a.mode==2 and "TARGET  "..timer(a.target) or a.mode==4 and "CUT   /   LAST TWO" or "NEXT STOP   /   RIGHT LANE"
            if pit then
                pitHint.Text=W.tyres[pit.tyre].."   "..(pit.fill and "REFUEL" or "NO FUEL").."   "..(pit.repair and "REPAIR" or "")
            elseif state.lap>=a.laps and a.laps>1 then pitHint.Text="FINAL LAP   /   PIT CLOSED" end
            local ready=state.lap<a.laps and not pit
            compoundPick.Visible=ready topOff.Visible=ready fix.Visible=ready
            management.Size=UDim2.fromOffset(254,ready and 152 or 81)
            compoundPick.Text=(touch and "" or "T  ")..W.tyres[a.service.tyre]
            topOff.Text=(touch and "" or "Y  ")..(a.service.fill and "REFUEL" or "NO FUEL")
            fix.Text=(touch and "" or "U  /  ")..(a.service.repair and "REPAIR DAMAGE" or "SKIP REPAIR")
        end
        compound.Text=string.format("%s  %d%%",W.tyres[a.tyre],math.floor((1-a.wear)*100+.5))
        compound.TextColor3=color(a.wear>=.8 and "FF5353" or a.wear>=.45 and "FFD34F" or white)
        energy.Text=a.mode==7 and "EQUAL SPEC" or a.practice and "" or string.format("FUEL %.1fLAP  DMG %d%%",a.fuel,math.floor(100*a.damage))
        energy.TextColor3=color(a.fuel<.45 and "FF5353" or dim)
        tread.Size=UDim2.fromOffset(176*(1-a.wear),5)
        tread.BackgroundColor3=color(a.wear>=.8 and "FF5353" or a.wear>=.45 and "FFD34F" or mint)
        for i,v in ipairs(rivals) do
            local b=a.mode==7 and link.peers[i] or a.bots[i]
            v.Visible=b~=nil and not b.finish and not b.gone and not b.rank
            if b then
                local x,y=project(b.p or b)
                v.Position=UDim2.fromOffset(x-3.5,y-3.5)
                v.BackgroundColor3=color(b.spec and b.spec.color or mint)
            end
        end
        local s=rig.s
        local pct=s.boost/rig.capacity
        gear.Text=s.reversing and "R" or tostring(s.gear)
        speed.Text=tostring(math.floor(rig.speed*3.6+.5))
        rpm.Text=string.format("%d RPM",math.floor(s.rpm))
        for i,bar in ipairs(segments) do
            bar.BackgroundColor3=color(i<=s.rpm/12000*24 and (i>=20 and "FF4849" or i>16 and "FFAD4B" or mint) or "384550")
        end
        fill.Size=UDim2.fromOffset(162*pct,9)
        fill.BackgroundColor3=color(s.firing and white or mint)
        charge.Text=string.format("%.0f%%",pct*100)
        boost.TextColor3=fill.BackgroundColor3
        lap.Text=string.format(a.practice and "LAP %02d" or "LAP %d/%d",state.lap,a.laps)
        local sectors=state.sectors
        if sectors and not test.Visible then
            for i,part in ipairs(splits) do
                local split=sectors.completed[i]
                local live=i==sectors.sector
                local tint=live and white or "586675"
                local text="S"..i
                if split then
                    tint=split.tint or (split.valid and "49DF79" or "FF5353")
                    text=not split.valid and "INVALID" or split.delta and string.format("%+.3f",split.delta) or string.format("%.3f",split.time)
                end
                part.bar.BackgroundColor3=color(split and tint or live and white or "586675")
                part.txt.TextColor3=color((split or live) and tint or dim)
                part.txt.Text=text
            end
        end
        local remaining=(c.length-a.progress%c.length)
        mark.Text=string.format("%4d M   /   %s",math.floor(remaining+.5),state.valid and "TO LINE" or "INVALID")
        clock.Text=timer(options.lastLapHold and a.lastLapTime or state.time)
        clock.TextColor3=color(options.lastLapHold and a.lastLapTint or state.valid and white or "FF5353")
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
