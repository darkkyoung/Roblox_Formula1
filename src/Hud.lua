local Hud={}
local ink,white,dim,orange,mint="11161E","F8FAFD","BFC7D1","FF7816","36F0ED"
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
local slant
if Font then
    pcall(function()
        local face=Font.fromEnum(Enum.Font.GothamBlack)
        slant=Font.new(face.Family,face.Weight,Enum.FontStyle.Italic)
    end)
end
local function label(p,x,y,w,h,msg,sz,c,font,align)
    local l=box(p,x,y,w,h,ink,1,nil,"TextLabel")
    l.Font=font or Enum.Font.GothamBold
    if slant and font==Enum.Font.GothamBlack then l.FontFace=slant end
    l.TextColor3=color(c or white)
    l.TextSize=sz
    l.TextXAlignment=align or Enum.TextXAlignment.Left
    l.Text=msg
    return l
end
local center=Enum.TextXAlignment.Center
local right=Enum.TextXAlignment.Right
local mono=Enum.Font.Code
local function paddock(panel,action,Career,W,c,touch)
    local heavy=Enum.Font.GothamBlack
    local function page(name,title,height)
        local root=panel(22,0,356,height,0,.5,.035)
        root.Name=name root.Visible=false
        box(root,0,11,4,height-22,mint,0,2)
        label(root,21,12,245,31,title,22,white,heavy)
        action(root,269,12,68,30,"BACK","home").TextSize=12
        return root
    end
    local live=page("LiveLobby","LIVE GRAND PRIX",495)
    local state=label(live,21,48,318,21,"",14,mint,mono)
    local route=action(live,20,76,316,36,"","track")
    local tyre=action(live,20,119,154,32,"","tyre")
    local fuel=action(live,182,119,154,32,"","fuel")
    local seats={}
    for i=1,6 do
        local y=162+25*(i-1)
        box(live,20,y,316,23,"233746",.5,3)
        label(live,29,y,24,23,"0"..i,13,dim,mono)
        seats[i]=label(live,61,y,261,23,"",14,white)
    end
    local queue=action(live,20,319,316,41,"","race",true)
    local invite=action(live,20,368,316,33,"INVITE ROBLOX FRIENDS","invite")
    local who=action(live,20,408,212,32,"","driver")
    who.TextSize=13
    local send=action(live,240,408,96,32,"INVITE","challenge")
    local note=label(live,20,446,320,18,"",13,orange,mono)
    label(live,20,466,320,15,"3 LAPS   /   EQUAL SPEC   /   NON-CONTACT",12,dim,mono)
    local offer=panel(22,-24,308,46,0,1,.04)
    offer.Name="JoinInvite"
    local accept=action(offer,4,4,300,38,"","accept",true)
    accept.TextSize=13
    local shop=page("PaintShop","PAINT SHOP",338)
    local balance=label(shop,21,48,310,22,"",15,mint,mono)
    local items={}
    for i,item in ipairs(Career.finishes) do
        local y=82+64*(i-1)
        box(shop,21,y,48,51,item[2],0,5)
        box(shop,21,y+36,48,15,item[3],0,3)
        label(shop,83,y,106,49,item[1],16,white,heavy)
        items[i]=action(shop,195,y+4,141,42,"","finish"..i)
        items[i].TextSize=13
    end
    local receipt=label(shop,20,279,317,23,"",14,dim,mono)
    label(shop,20,303,320,16,"Cosmetic only    /    No performance change",12,dim)
    local rank=page("LiveRanking","LIVE RECORDS",363)
    local course=action(rank,20,56,316,36,"","track")
    local scope=label(rank,21,100,315,20,"",13,mint,mono)
    local times={}
    for i=1,6 do
        local y=127+31*(i-1)
        label(rank,24,y,31,28,"0"..i,14,i==1 and orange or dim,mono)
        times[i]={name=label(rank,56,y,166,28,"",14,white),time=label(rank,225,y,108,28,"",15,white,mono,right)}
    end
    local best=label(rank,22,323,309,23,"",15,mint,mono)
    local finish=panel(-22,0,288,252,1,.5,.055)
    finish.Name="LiveClassification"
    label(finish,14,8,260,31,"RACE CONTROL",18,mint,heavy)
    local classification={}
    for i=1,6 do classification[i]=label(finish,14,41+(i-1)*31,262,28,"",14,white,mono) end
    local function trim(name,count)
        return name:sub(1,(utf8.offset(name,count+1) or #name+1)-1)
    end
    return function(phase,a,opt)
        local link=opt.link
        local grid=phase=="grid"
        live.Visible=grid and opt.page=="live"
        shop.Visible=grid and opt.page=="shop"
        rank.Visible=grid and opt.page=="ranking"
        finish.Visible=phase=="finish" and a.mode==7
        local pending=link.invitation
        offer.Visible=grid and opt.page=="race" and pending~=nil and pending.expires>workspace:GetServerTimeNow()
        if offer.Visible then accept.Text="JOIN   "..trim(pending.name,10).."   /   "..W.routes[pending.route] end
        if live.Visible then
            local n=link.waiting and #link.queue or link.counts[c.id] or 0
            local remaining=link.deadline and math.max(0,math.ceil(link.deadline-workspace:GetServerTimeNow()))
            state.Text=string.format("%d / 6    %s",n,remaining and "GRID IN "..remaining.."s" or link.waiting and "WAITING FOR RIVALS" or "SAME SERVER")
            route.Text=c.title..(link.waiting and "    /    LOCKED" or "     ›")
            tyre.Text=W.tyres[opt.tyre].." TYRES"
            route.TextColor3=color(link.waiting and dim or white)
            tyre.TextColor3=route.TextColor3 fuel.TextColor3=route.TextColor3
            fuel.Text=W.loads[opt.load].." FUEL"
            for i,seat in ipairs(seats) do
                local entry=link.queue[i]
                seat.Text=entry and (entry.id==link.id and "YOU" or trim(entry.name,16)) or (not link.waiting and i<=n and "QUEUED" or "—")
                seat.TextColor3=color(entry and (entry.id==link.id and mint or white) or dim)
            end
            if (opt.driver or 1)>#link.drivers then opt.driver=1 end
            local driver=link.drivers[opt.driver or 1]
            who.Text=driver and trim(driver.name,15).."    ›" or "NO OTHER DRIVER"
            send.TextColor3=color(driver and white or dim)
            queue.Text=link.waiting and "CANCEL MATCHMAKING" or (touch and "READY" or "READY    [ENTER]")
            note.Text=link.note or (link.online and "2 drivers to start   /   8s join window" or "CONNECTED SERVER REQUIRED")
        elseif shop.Visible then
            balance.Text=link.data.coins.." CR    /    "..link.store
            for i,b in ipairs(items) do
                local owned=math.floor((link.data.finishes or 0)/2^(i-1))%2==1
                b.Text=link.data.paint==#Career.paint+i and "EQUIPPED" or owned and "EQUIP"
                    or (opt.confirm==i and "BUY  " or "")..Career.finishes[i][4].." CR"
                b.TextColor3=color(opt.confirm==i and orange or white)
            end
            receipt.Text=opt.confirm and "Select again to confirm purchase" or link.note or "Select a finish"
        elseif rank.Visible then
            course.Text=c.title.."     ›"
            local data=link.boards[c.id]
            scope.Text=(data and data.source or link.online and "LOADING" or "OFFLINE").."    /    CLEAN 3-LAP GP"
            for i,r in ipairs(times) do
                local v=data and data.rows[i]
                r.name.Text=v and trim(v.name,14) or "—"
                r.time.Text=v and timer(v.time) or ""
            end
            best.Text="PERSONAL BEST     "..timer(link.data.best[Career.bestKey(c.id,7)])
        elseif finish.Visible then
            local list={{name="YOU",rank=link.result,time=a.adjustedTime,gone=a.failed,flag=true}}
            for _,peer in ipairs(link.peers) do list[#list+1]=peer end
            table.sort(list,function(x,y)
                if x.rank or y.rank then return (x.rank or 99)<(y.rank or 99) end
                if (not x.gone)~=(not y.gone) then return not x.gone end
                return (x.distance or 0)>(y.distance or 0)
            end)
            for i,line in ipairs(classification) do
                local r=list[i]
                line.Text=r and ((r.rank and "P"..r.rank or "– ").."  "..trim(r.name,10).."   "..(r.rank and timer(r.time) or r.gone and "DNF" or r.flag and "REVIEW" or "RACING")) or ""
            end
        end
        return live.Visible or shop.Visible or rank.Visible
    end
end
function Hud.new(c,player,touch,button,W,Career,Intervals)
    local standings=Intervals.new(c)
    local g=Instance.new("ScreenGui")
    g.Name="Race Instruments"
    g.ResetOnSpawn=false
    g.DisplayOrder=12
    g.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    g.Parent=player:WaitForChild("PlayerGui")
    local scales={}
    local function panel(x,y,w,h,ax,ay,alpha)
        local f=box(g,0,0,w,h,ink,alpha or .1,10)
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
    local updateLobby=paddock(panel,action,Career,W,c,touch)
    local home=panel(22,0,308,327,0,.5,.085)
    home.Name="MainMenu"
    box(home,0,9,4,309,orange,0,3)
    label(home,18,10,272,36,"BREAKWATER GP",25,white,heavy)
    local selected=label(home,19,49,270,23,"",15,white,heavy)
    local homeSummary=label(home,19,75,270,17,"",12,dim,mono)
    local homeGo=action(home,18,103,272,43,"","race",true)
    action(home,18,153,272,38,touch and "MULTIPLAYER" or "MULTIPLAYER    [F2]","live")
    action(home,18,198,272,34,touch and "PRACTICE" or "PRACTICE   [P]","practice")
    action(home,18,239,132,32,touch and "GARAGE" or "GARAGE   [K]","garage")
    action(home,158,239,132,32,touch and "SETTINGS" or "SETTINGS   [TAB]","setup")
    action(home,18,278,132,32,"PAINT SHOP","shop")
    action(home,158,278,132,32,"RANKING","ranking")
    local homeNote=label(home,6,-23,302,19,"",12,mint,mono)
    local menu=panel(22,0,348,459,0,.5,.06)
    menu.Name="RaceSettings"
    box(menu,0,9,4,441,orange,0,3)
    label(menu,19,11,306,31,"RACE SETTINGS",23,white,heavy)
    local account=label(menu,19,43,309,20,"",13,dim,mono)
    local route=action(menu,19,72,310,39,"","track")
    local summary=label(menu,19,114,310,18,"",12,dim,mono)
    local event=action(menu,19,135,310,37,"","event")
    local description=label(menu,19,176,310,18,"",12,white)
    local tyre=action(menu,19,202,151,32,"","tyre")
    local level=action(menu,178,202,151,32,"","level")
    local weather=action(menu,19,241,151,32,"","weather")
    local fuel=action(menu,178,241,151,32,"","fuel")
    local strategy=label(menu,19,277,310,15,"",11,dim)
    local soundToggle=action(menu,19,299,151,32,"","mute")
    local lineToggle=action(menu,178,299,151,32,"","line")
    local reduce=action(menu,19,338,151,32,"","reduce")
    action(menu,178,338,151,32,"DRILLS","drills")
    action(menu,19,377,151,32,touch and "FLYING START" or "FLYING START [F]","flying")
    action(menu,178,377,151,32,"GARAGE","garage")
    action(menu,19,418,310,31,"BACK TO GRID","home",true)
    local notes=label(menu,6,-23,342,20,"",12,mint,mono)
    local lab=panel(-18,-17,283,78,1,1,.09)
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
    local result=panel(30,0,388,492,0,.5,.035)
    result.Name="RaceResult"
    box(result,0,0,6,492,mint,0,3)
    for i=0,9 do
        for j=0,1 do box(result,294+i*7,20+j*7,7,7,(i+j)%2==0 and white or "303D4E") end
    end
    local ribbon=panel(0,0,348,57,.5,.115,.03)
    ribbon.Name="FinishRibbon"
    ribbon.Visible=false
    for _,offset in ipairs({7,296}) do
        for x=0,2 do for y=0,2 do
            box(ribbon,offset+x*15,6+y*15,15,15,(x+y)%2==0 and white or "283748")
        end end
    end
    label(ribbon,55,3,238,51,"FINISH",28,white,heavy,center)
    local podium={}
    for i,x in ipairs({136,25,248}) do
        local h=({97,80,67})[i]
        local tile=box(result,x,399-h,109,h,"203040",0,4)
        local tint=({"FFD065","D7E7F0","F49761"})[i]
        box(tile,0,0,109,3,tint)
        label(tile,0,6,109,18,"P"..i,14,tint,heavy,center)
        podium[i]={tile=tile,x=x,h=h,name=label(tile,0,23,109,21,"",16,white,heavy,center),
            time=label(tile,0,43,109,20,"",14,dim,mono,center)}
    end
    local resultName=label(result,25,18,264,22,"BREAKWATER     /     FINISH",14,mint)
    local place=label(result,24,43,340,54,"",32,white,heavy)
    local total=label(result,25,101,336,27,"",20,white,mono)
    local raw=label(result,25,128,336,18,"",13,dim,mono)
    local times={}
    for i=1,3 do times[i]=label(result,25,118+i*30,340,26,"",17,dim,mono) end
    local record=label(result,25,248,340,24,"",16,mint,mono)
    local prize=label(result,25,271,340,22,"",13,white,mono)
    action(result,25,416,203,52,touch and "RACE AGAIN" or "RACE AGAIN    [ENTER]","race",true)
    action(result,236,416,128,52,touch and "GRID" or "GRID    [X]","new")
    local lights=panel(0,0,312,96,.5,.19,.055)
    lights.Name="StartSequence"
    local intro=label(lights,0,64,312,24,"",14,white,heavy,center)
    local bulbs={}
    for i=1,5 do bulbs[i]=box(lights,19+(i-1)*57,12,46,46,"394953",0,23) end
    -- Leave the centreline and rear wing clear, including on short screens.
    local top=racePanel(20,16,252,108,0,0,.14)
    top.Name="LapTiming"
    local clock=label(top,12,1,228,46,"00:00.000",37,white,heavy,center)
    local best=label(top,12,76,228,24,"BEST   --:--.---",16,white,mono,center)
    local splits={}
    for i=1,3 do
        local x=12+77*(i-1)
        local bar=box(top,x,49,73,22,"485363",0,4)
        splits[i]={bar=bar,txt=label(bar,0,0,73,22,"S"..i,14,white,heavy,center)}
    end
    local title=panel(20,132,252,219,0,0,.16)
    title.Name="Standings"
    local lap=label(title,12,4,147,31,"LAP 1 / 3",21,white,heavy)
    local raceTitle=label(title,148,5,92,29,"",14,dim,nil,right)
    box(title,12,36,228,1,"6B7279",.25)
    local rows={}
    for i=1,6 do
        local bg=box(title,7,40+29*(i-1),238,27,"DE5D0B",1,4)
        local band=box(bg,31,6,5,15,orange)
        band.Rotation=17
        rows[i]={bg=bg,band=band,num=label(bg,0,0,27,27,tostring(i),17,white,heavy,center),
            name=label(bg,44,0,110,27,"",15,white,heavy),gap=label(bg,150,0,81,27,"",15,white,mono,right)}
        rows[i].name.TextTruncate=Enum.TextTruncate.AtEnd
    end
    local limits=label(title,12,0,228,21,"",14,orange,mono)
    local cp=label(title,12,39,228,23,"",15,dim,mono)
    local test=panel(18,16,268,150,0,0,.08)
    box(test,0,0,5,150,orange)
    local testName=label(test,17,9,237,22,"",14,mint)
    local entry=label(test,17,34,237,29,"",22,white,heavy)
    local gap=label(test,17,69,237,20,"",16,white,mono)
    local normal=label(test,17,91,237,20,"",15,mint,mono)
    label(test,17,119,237,18,touch and "GRID   /   SELECT ANGLE" or "1  2  3   RETEST      X   GRID",13,dim,mono)
    local gauge=racePanel(-20,16,294,153,1,0,.13)
    gauge.Name="PowerUnit"
    local segments={}
    for i=1,12 do segments[i]=box(gauge,14+(i-1)*22.3,12,19,8,"425667",0,3) end
    local speed=label(gauge,10,22,125,60,"0",52,white,heavy,right)
    label(gauge,142,39,66,30,"KM/H",16,white,heavy)
    box(gauge,210,30,1,45,"BBC6CE")
    local gear=label(gauge,215,22,67,60,"1",44,white,heavy,center)
    local function meter(y,clr)
        local back=box(gauge,14,y,266,24,"434B55",0,4)
        local bar=box(back,0,0,266,24,clr,0,4)
        local txt=label(back,10,0,245,24,"",15,ink,heavy)
        return bar,txt
    end
    local fill,boost=meter(85,"06E6ED")
    local tank,fuelText=meter(116,"FFBD25")
    local map=racePanel(20,-18,212,105,0,1,.31)
    map.Name="TrackMap"
    local left,rightX,low,high=1e9,-1e9,1e9,-1e9
    for _,q in ipairs(c.points) do
        left=math.min(left,q.x) rightX=math.max(rightX,q.x)
        low=math.min(low,q.z) high=math.max(high,q.z)
    end
    local zoom=math.min(180/(rightX-left),73/(high-low))
    local function project(p) return 106+(p.x-(left+rightX)*.5)*zoom,52+(p.z-(low+high)*.5)*zoom end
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
    local posPanel=panel(-20,-18,220,113,1,1,.18)
    posPanel.Name="CarCondition"
    local bodyTint="76828A"
    local chassis=box(posPanel,43,28,19,58,bodyTint,0,7)
    box(posPanel,49,13,7,30,bodyTint,0,3)
    box(posPanel,28,30,48,3,bodyTint)
    box(posPanel,26,77,52,4,bodyTint)
    box(posPanel,35,44,35,28,bodyTint,0,7)
    box(posPanel,47,40,11,20,ink,0,6)
    local wheels,ends={},{}
    for i=1,4 do
        wheels[i]=box(posPanel,i%2==1 and 17 or 73,i<=2 and 20 or 65,15,i<=2 and 22 or 26,mint,0,4)
    end
    for i=1,2 do ends[i]=box(posPanel,29,i==1 and 9 or 94,47,9,mint,0,2) end
    box(posPanel,101,16,1,81,"79828B")
    local compound=label(posPanel,109,13,103,21,"",15,dim,heavy,center)
    local position=label(posPanel,108,34,105,41,"",31,white,heavy,center)
    local energy=label(posPanel,106,78,108,23,"",13,dim,mono,center)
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
    local apply=action(management,11,150,231,30,"","strategy",true)
    apply.TextSize=13
    local fix=action(management,11,115,231,28,"","repair")
    local pitPanel=panel(0,-43,327,133,.5,1,.04)
    label(pitPanel,14,9,298,26,"PIT CREW     /     WHEEL GUN",16,white,heavy,center)
    box(pitPanel,17,46,294,18,"485665",0,2)
    box(pitPanel,119,46,96,18,mint)
    local cursor=box(pitPanel,17,45,5,23,white)
    local strike=action(pitPanel,17,79,294,40,"","gun",true)
    local pitShortcut=panel(-20,177,112,35,1,0,.32)
    local pitBtn=action(pitShortcut,0,0,112,35,touch and "PIT" or "PIT  [I]","pitMenu")
    local pauseButton=panel(0,7,100,36,touch and .5 or 1,0,.4)
    pauseButton.Name="PauseShortcut"
    action(pauseButton,0,0,100,36,touch and "PAUSE" or "PAUSE  [O]","pause")
    local shade=box(g,0,0,0,0,"080A0F",.3,nil)
    shade.Size=UDim2.fromScale(1,1)
    shade.Active=true shade.ZIndex=28
    local pauseMenu=panel(0,0,328,225,.5,.5,.015)
    pauseMenu.ZIndex=29
    box(pauseMenu,0,0,328,4,mint)
    pauseMenu.Name="PauseMenu"
    local pauseTitle=label(pauseMenu,17,13,296,34,"RACE PAUSED",22,white,heavy,center)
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
            local scale=touch and math.clamp(math.min(size.X/1090,size.Y/730),.3,1.0)
                or math.clamp(math.min(size.X/1450,size.Y/850),.35,.94)
            for _,v in ipairs(scales) do v.Scale=scale end
            local edge=touch and 9 or 18
            top.Position=UDim2.new(0,edge,0,edge)
            title.Position=UDim2.new(0,edge,0,edge+115*scale)
            gauge.Position=UDim2.new(1,-edge,0,edge)
            local y=touch and -(22+161*scale) or -edge
            posPanel.Position=UDim2.new(1,-edge,1,y)
            map.Position=UDim2.new(0,edge,1,y)
            textPanel.Position=UDim2.new(0,edge,0,edge+116*scale)
            management.Position=UDim2.new(1,-edge,0,edge+209*scale)
            pitShortcut.Position=UDim2.new(1,-edge,0,edge+161*scale)
            if touch then
                viewPad.Position=UDim2.new(1,-edge-122*scale,0,edge+161*scale)
                pauseButton.Position=UDim2.new(.5,0,0,7)
            else
                pauseButton.Position=UDim2.new(1,-edge-120*scale,0,edge+161*scale)
            end
            hint.Position=UDim2.new(.5,0,0,touch and 12+40*scale or 18)
        end
        local active=(phase=="practice" or phase=="race" or phase=="lights") and not options.paused
        local link=options.link
        local profile=link.data
        local rule=W.events[options.mode]
        local tag=Career.grade(profile)
        garage.Visible=phase=="grid" and options.page=="garage"
        contracts.Visible=garage.Visible
        menu.Visible=phase=="grid" and options.page=="setup" and not link.waiting
        local inLobby=updateLobby(phase,a,options)
        home.Visible=phase=="grid" and not garage.Visible and not menu.Visible and not inLobby
        lab.Visible=menu.Visible and options.drills==true
        result.Visible=phase=="finish"
        ribbon.Visible=result.Visible and not a.failed and not options.reduce and (a.finishAge or 0)<1.65
        lights.Visible=active and W.signal(a,phase,count)>0
        for _,v in ipairs(raceOnly) do v.Visible=active end
        test.Visible=active and options.test~=nil
        top.Visible=active and not test.Visible
        title.Visible=top.Visible and not debug
        map.Visible=top.Visible
        if keys then keys.Visible=active and not test.Visible and (not state.running or debug) end
        posPanel.Visible=active and not options.test
        textPanel.Visible=top.Visible and debug
        hint.Visible=active and not lights.Visible and message~=nil
        info.Text=message or ""
        management.Visible=posPanel.Visible and not debug and options.pitMenu==true
        local pit=a.pitRun
        management.Visible=management.Visible and not pit
        pauseButton.Visible=(phase=="race" or phase=="practice" or phase=="lights") and a.mode~=7 and not options.paused and not test.Visible and not pit
        shade.Visible=options.paused==true
        pauseMenu.Visible=shade.Visible
        pauseTitle.Text=a.practice and "PRACTICE PAUSED" or "RACE PAUSED"
        pitShortcut.Visible=posPanel.Visible and not pit
        pausedSound.Text=options.mute and "MUTED" or "SOUND ON"
        pausedLine.Text=options.line and "LINE ON" or "LINE OFF"
        pitPanel.Visible=active and not options.paused and pit and pit.phase=="BOX" or false
        if pitPanel.Visible then
            cursor.Position=UDim2.fromOffset(17+290*pit.fraction,45)
            strike.Text=pit.tried and (pit.good and "CLEAN STOP     −0.40 s" or "SERVICE IN PROGRESS")
                or (touch and "AUTO SERVICE   /   TAP FOR BONUS" or "AUTO SERVICE   /   SPACE FOR BONUS")
        end
        if options.paused or inLobby then return end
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
            local style=Career.style(profile)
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
        if home.Visible or menu.Visible then
            local function hot(key,name) return (touch and "" or key.."   /   ")..name end
            local live=options.mode==7
            soundToggle.Text=options.mute and "MUTED" or (options.audio and "SOUND ON" or "NO AUDIO")
            lineToggle.Text=options.line and "LINE ON" or "LINE OFF"
            route.Text=live and c.title or hot("Q",c.title)
            event.Text=hot("E",rule.name.."     ›")
            summary.Text=string.format("%.3f KM   •   %d LAP%s   •   %s",c.length/1000,rule.laps,rule.laps==1 and "" or "S",live and "2–6 LIVE" or rule.cars.." CAR"..(rule.cars==1 and "" or "S"))
            account.Text=string.format("%s   %d XP     %d CR   /   %s",Career.licences[tag],profile.xp,profile.coins,link.store)
            description.Text=live and "Live Grand Prix" or options.mode==3 and "Race one rival" or "Full grid race"
            tyre.Text=live and "HARD" or hot("T",W.tyres[options.tyre])
            level.Text=live and "EQUAL CARS" or hot("B",options.pro and "PRO" or "CLUB")
            weather.Text=live and "CLEAR" or options.mode==6 and W.weather[c.id] or hot("N",W.weather[options.weather])
            fuel.Text=live and "FULL" or hot("Y",W.loads[options.load].." FUEL")
            reduce.Text=hot("V",options.reduce and "LOW FX" or "FULL FX")
            strategy.Text=live and "Same server   ·   wait for another player" or
                (options.load>1 and rule.laps>=2 and "Plan a fuel stop on the previous lap" or
                (options.tyre==1 and "Hard tyres   ·   endurance setup" or options.tyre==2 and "Soft tyres   ·   early pit window" or "Wet tyres   ·   rain setup"))
            homeGo.Text=link.waiting and "CANCEL MATCHMAKING" or (touch and "START RACE" or "START RACE   [ENTER]")
            selected.Text=rule.name.."   /   "..c.title
            homeSummary.Text=summary.Text
            local pb=profile.best[Career.bestKey(c.id,options.mode)]
            local note=link.note or (not options.mesh and "MESH FALLBACK  /  SEE SETUP GUIDE") or (pb and "BEST  "..timer(pb) or "")
            notes.Text=note
            homeNote.Text=link.waiting and "WAITING FOR RIVAL" or note
            return
        end
        if result.Visible then
            local age=a.finishAge or 0
            if ribbon.Visible then
                local slide=math.max(0,1-age/.21,(age-1.40)/.25)
                ribbon.Position=UDim2.new(.55,0,.115,-slide*slide*(size.Y*.115+64))
            end
            raw.Text=a.timePenalty>0 and ("ON TRACK   "..timer(a.finished).."   /   PENALTY INCLUDED") or ""
            local board=a.final or {}
            if a.mode==7 then
                if link.result then board[link.result]={name="YOU",you=true,time=a.adjustedTime} end
                for _,b in ipairs(link.peers) do
                    if b.rank then board[b.rank]={name=string.sub(b.name,1,(utf8.offset(b.name,8) or (#b.name+1))-1),time=b.time} end
                end
            end
            for i,pod in ipairs(podium) do
                local row=board[i]
                local rise=options.reduce and 0 or math.clamp(1-(age-.23*(4-i))/.22,0,1)
                pod.tile.Position=UDim2.fromOffset(a.field==2 and (i==1 and 86 or 198) or pod.x,399-pod.h+11*rise*rise)
                pod.tile.Visible=row~=nil and (options.reduce or age>.23*(4-i))
                if row then
                    pod.name.Text=row.name
                    pod.name.TextColor3=color(row.you and mint or white)
                    pod.time.Text=timer(row.time)
                end
            end
            resultName.Text=c.title.."   /   FINISH"
            place.Text=a.failed or (a.mode~=7 and not a.final and "CHEQUERED FLAG") or (a.mode==7 and not link.result and "CHECKING TIME") or (a.field==1 and "COMPLETE" or a.rank==1 and "VICTORY" or string.format("P%d   /   %d",a.rank,a.field))
            prize.Text=link.note or (a.failed and "Try another run" or a.mode==7 and not link.result and "Waiting for server" or "FINISH REGISTERED")
            total.Text="TOTAL   "..timer(a.adjustedTime or a.finished)..(a.timePenalty>0 and ("   +"..a.timePenalty.."s") or "")
            total.TextColor3=color(a.timePenalty>0 and "FFC765" or white)
            for i=1,3 do
                local entry=a.records[i]
                times[i].Text=entry and string.format("LAP %d   %s   %s",i,timer(entry.time),entry.valid and "" or "INVALID") or ""
            end
            record.Text=string.format("BEST  %s    STOPS %d",timer(state.best),a.stops)
            return
        end
        if lights.Visible then
            local stage=W.signal(a,phase,count)
            for i,v in ipairs(bulbs) do v.BackgroundColor3=color(stage==6 and mint or i<=stage and "FF3527" or "394953") end
            intro.Text=stage==6 and "GO" or string.format("%s    /    P%d    /    %d LAP%s",c.title,a.rank,a.laps,a.laps==1 and "" or "S")
            intro.TextColor3=color(stage==6 and mint or white)
        end
        raceTitle.Text=a.practice and "PRACTICE" or ({"GP","TIME","DUEL","KNOCKOUT","GATES","CUP","LIVE"})[a.mode]
        if test.Visible then
            local h=rig.s.impact
            testName.Text=string.format("WALL TEST     /     %d°",options.test)
            entry.Text=h and string.format("%.0f KM/H   ·   %.1f°",h.entry*3.6,h.angle) or "165 KM/H"
            normal.Text=h and string.format("NORMAL OUT   %.1f KM/H",h.outgoing*3.6) or "NORMAL OUT   --"
            gap.Text=h and string.format("REBOUND      %.2f m",h.push) or "ROLLING START"
        end
        local order=standings(a,link)
        local countRows=a.practice and 0 or math.min(#order,6)
        limits.Visible=(a.strikes or 0)>0
        if limits.Visible then
            limits.Position=UDim2.fromOffset(12,40+29*countRows)
            limits.Text=string.format("LIMITS  %d/3     PEN  +%ds",a.strikes%3,a.timePenalty)
        end
        title.Size=UDim2.fromOffset(252,a.practice and 69 or 44+29*countRows+(limits.Visible and 22 or 0))
        cp.Visible=a.practice
        for i,row in ipairs(rows) do
            local v=order[i]
            row.bg.Visible=i<=countRows
            if row.bg.Visible then
                row.bg.BackgroundTransparency=v.id==0 and .04 or 1
                row.band.BackgroundColor3=color(v.id==0 and "FFD599" or v.paint)
                row.name.Text=v.name
                local peer=a.mode==7 and link.peers[v.id]
                row.gap.Text=peer and peer.pit and not peer.rank and "PIT" or v.gap
            end
        end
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
            management.Size=UDim2.fromOffset(254,ready and 190 or 81)
            apply.Visible=ready
            if ready then
                local tip=W.advice(a,c,state)
                pitHint.Text=string.format("%s   /   BOX %.2fs",tip.reason or "OPTIONAL",W.boxTime(a,a.service))
                apply.Text=(touch and "USE  " or "Z   USE  ")..W.tyres[tip.tyre]..(tip.fill and " + FUEL" or "")..(tip.repair and " + FIX" or "")
            end
            compoundPick.Text=(touch and "" or "T  ")..W.tyres[a.service.tyre]
            topOff.Text=(touch and "" or "Y  ")..(a.service.fill and "REFUEL" or "NO FUEL")
            fix.Text=(touch and "" or "U  /  ")..(a.service.repair and "REPAIR DAMAGE" or "SKIP REPAIR")
        end
        local function health(loss) return color(loss>=.8 and "FF5353" or loss>=.45 and "FFD34F" or "75ED55") end
        local wear=math.clamp(a.wear,0,1)
        compound.Text=W.tyres[a.tyre]
        position.Text=string.format("%.0f%%",100*(1-wear))
        position.TextColor3=wear>=.45 and health(wear) or color(white)
        energy.Text=string.format("DMG %.0f%%",100*a.damage)
        energy.TextColor3=a.damage>.1 and health(a.damage) or color(dim)
        for _,w in ipairs(wheels) do w.BackgroundColor3=health(wear) end
        for _,w in ipairs(ends) do w.BackgroundColor3=health(a.damage) end
        if touch and management.Visible then posPanel.Visible=false end
        for i,v in ipairs(rivals) do
            local b=a.mode==7 and link.peers[i] or a.bots[i]
            v.Visible=b~=nil and not b.finish and not b.gone and not b.rank and not b.flag and not b.stale
            if b then
                local x,y=project(b.p or b)
                v.Position=UDim2.fromOffset(x-3.5,y-3.5)
                v.BackgroundColor3=color(b.spec and b.spec.color or b.color or Intervals.paint[i] or mint)
            end
        end
        local s=rig.s
        local pct=s.boost/rig.capacity
        gear.Text=s.reversing and "R" or tostring(s.gear)
        speed.Text=tostring(math.floor(rig.speed*3.6+.5))
        for i,bar in ipairs(segments) do
            bar.BackgroundColor3=color(i<=s.rpm/12000*12 and (i>=11 and "FF4849" or i>=9 and "FFA723" or i>=6 and "F2ED33" or "69EF47") or "384550")
        end
        local fuel=math.clamp(a.fuel/a.fuelLimit,0,1)
        fill.Size=UDim2.fromOffset(266*pct,24)
        fill.BackgroundColor3=color(s.firing and white or "06E6ED")
        boost.Text=string.format("BOOST  %.0f%%",100*pct)
        local function contrast(label,fraction)
            -- Move the legend to the unfilled side before it straddles a colour boundary.
            label.TextXAlignment=fraction>=.50 and Enum.TextXAlignment.Left or right
            label.TextColor3=color(fraction>=.50 and ink or white)
        end
        contrast(boost,pct)
        tank.Size=UDim2.fromOffset(266*fuel,24)
        tank.BackgroundColor3=color(fuel<.17 and "E83D37" or "FFBD25")
        fuelText.Text=a.practice and "FUEL   ∞" or string.format("FUEL   %.0f%%",100*fuel)
        contrast(fuelText,fuel)
        lap.Text=string.format(a.practice and "LAP %02d" or "LAP %d / %d",state.lap,a.laps)
        local sectors=state.sectors
        if sectors and not test.Visible then
            for i,part in ipairs(splits) do
                local split=sectors.completed[i]
                local live=i==sectors.sector
                local tint=live and white or "586675"

                if split then
                    tint=split.tint or (split.valid and "49DF79" or "FF5353")
                end
                part.bar.BackgroundColor3=color(split and tint or live and white or "586675")
                part.txt.TextColor3=color((split or live) and ink or white)
                part.txt.Text="S"..i
            end
        end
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
