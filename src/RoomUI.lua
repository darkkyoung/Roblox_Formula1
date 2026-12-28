-- Race Lobby and ready room. All interactions use the server snapshot's room id.
return function(panel,action,box,label,color,Career,W,c,titles)
    local white,mint,orange,dim="F5FAFF","34F1DC","FF852C","AEC4D1"
    local dark,card,row="081521","0C1E2B","193445"
    local heavy,mono=Enum.Font.GothamBlack,Enum.Font.Code
    local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
    local root=panel(0,0,1040,550,.5,.5,1)
    root.Name="LiveLobby" root.Visible=false
    local function txt(parent,x,y,w,h,text,size,tint,font,align)
        local t=label(parent,x,y,w,h,text,size,tint or white,font,align)
        t.TextTruncate=Enum.TextTruncate.AtEnd
        return t
    end
    local function field(parent,x,y,w,h,hint)
        local f=box(parent,x,y,w,h,dark,0,6,"TextBox")
        f.Text="" f.TextSize=16 f.PlaceholderText=hint f.Font=Enum.Font.GothamMedium
        f.ClearTextOnFocus=false f.TextColor3=color(white) f.PlaceholderColor3=color(dim)
        f.ClipsDescendants=true
        return f
    end
    local opt,link,q
    local draft,selected,view,routeFilter,page,onlyOpen=nil,nil,{},0,1,false
    local function btn(parent,x,y,w,h,caption,fn,primary)
        local b=action(parent,x,y,w,h,caption,fn,primary)
        b.TextTruncate=Enum.TextTruncate.AtEnd
        return b
    end
    local bar=box(root,0,0,1040,62,dark,.035,9)
    for i,tint in ipairs({orange,white,mint}) do
        local stripe=box(bar,12+i*12,16,8,30,tint) stripe.Rotation=19
    end
    local heading=txt(bar,76,0,448,62,"RACE LOBBY",27,white,heavy)
    local subtitle=txt(bar,530,0,480,62,"",16,mint,mono,right)
    local browser=box(root,0,72,1040,414,card,.045,9)
    local footer=box(root,0,496,1040,54,dark,.02,9)
    local note=txt(footer,164,0,460,54,"",16,orange,mono)
    local function leave()
        if q then
            if link.reserved then link:send("exit") return end
            link:clear() link.note=nil link:send("roster") opt.preview=nil
        elseif draft then draft=nil link.note=nil
        else opt.closeRooms() end
    end
    local back=btn(footer,8,7,142,40,"BACK",leave)
    local function quick() link:enter("quick",routeFilter) end
    local fast=btn(footer,826,6,206,42,"▶▶   QUICK JOIN",quick,true)
    fast.TextSize=18
    local refresh=btn(footer,706,6,112,42,"REFRESH",function() link:send("roster") end)
    local filter=btn(browser,16,15,179,39,"",function() routeFilter=(routeFilter+1)%4 page=1 selected=nil end)
    local open=btn(browser,203,15,145,39,"",function() onlyOpen=not onlyOpen page=1 selected=nil end)
    local search=field(browser,356,15,280,39,"Room, # or circuit")
    local pass
    local function create()
        pass.Text=""
        draft={route=routeFilter>0 and routeFilter or c.id,laps=3,weather=1,ai=false,title=1}
        link.note=nil
    end
    btn(browser,646,15,166,39,"+   CREATE ROOM",create)
    local prev=btn(browser,822,15,48,39,"‹",function() page=math.max(1,page-1) selected=nil end)
    local pages=txt(browser,874,15,98,39,"",15,dim,mono,center)
    btn(browser,976,15,48,39,"›",function() page=page+1 selected=nil end)
    local list=box(browser,16,66,620,332,dark,.18,6)
    for _,t in ipairs({{15,"ROOM"},{236,"CIRCUIT"},{423,"GRID"},{503,"STATUS"}}) do
        txt(list,t[1],0,105,32,t[2],14,dim,mono)
    end
    local empty=txt(list,8,78,604,130,"NO ROOMS YET",19,dim,heavy,center)
    local rows={}
    local function choose(i)
        local r=view[i]
        if r then selected=r.id link.note=nil end
    end
    for i=1,5 do
        local b=btn(list,0,33+(i-1)*60,620,55,"",function() choose(i) end)
        rows[i]={b=b,line=box(b,0,5,4,45,mint),id=txt(b,12,0,54,55,"",15,mint,mono),
            title=txt(b,71,0,158,55,"",15,white,heavy),course=txt(b,236,0,178,55,"",15),
            count=txt(b,422,0,76,55,"",16,white,mono),status=txt(b,503,0,112,55,"",15,mint,mono)}
    end
    local detail=box(browser,646,66,378,332,dark,.05,6)
    local trackName=txt(detail,16,6,347,38,"",21,white,heavy)
    local map=box(detail,15,47,348,116,row,.35,5)
    local circuits={c.route(1),c.route(2),c.route(3)}
    local function outline(parent,w,h)
        local parts,old={}
        for i=1,104 do
            local f=box(parent,0,0,1,3,white,0,2)
            f.AnchorPoint=Vector2.new(.5,.5) parts[i]=f
        end
        local dot=box(parent,0,0,10,10,orange,0,5)
        return function(id)
            if old==id then return end
            old=id
            local course=circuits[id]
            local x,z,X,Z=math.huge,math.huge,-math.huge,-math.huge
            for _,p in ipairs(course.points) do
                x=math.min(x,p.x) z=math.min(z,p.z) X=math.max(X,p.x) Z=math.max(Z,p.z)
            end
            local k=math.min((w-38)/(X-x),(h-22)/(Z-z))
            local function at(i)
                local p=course.sample(course.length*i/#parts)
                return (p.x-(x+X)/2)*k+w/2,(p.z-(z+Z)/2)*k+h/2
            end
            local u,v=at(0)
            dot.Position=UDim2.fromOffset(u-5,v-5)
            for i,f in ipairs(parts) do
                local a,b=at(i)
                f.Position=UDim2.fromOffset((u+a)/2,(v+b)/2)
                f.Size=UDim2.fromOffset(math.sqrt((a-u)^2+(b-v)^2)+2,3)
                f.Rotation=math.deg(math.atan2(b-v,a-u))
                u,v=a,b
            end
        end
    end
    local drawMap=outline(map,348,116)
    local facts=txt(detail,16,166,350,31,"",15,dim,mono)
    local pin=field(detail,15,201,348,49,"4-digit room PIN")
    local info=txt(detail,15,200,348,49,"",16,mint,mono,center)
    local current
    local function join()
        if not current then create()
        elseif current.racing or current.count==6 then link.note="ROOM UNAVAILABLE"
        else link:enter("joinRoom",current.id,pin.Text,current.epoch) end
    end
    local joinButton=btn(detail,15,264,348,53,"JOIN ROOM",join,true)
    joinButton.TextSize=19
    local form=box(root,0,72,1040,414,dark,.035,9)
    txt(form,25,19,410,38,"ROOM SETUP",21,white,heavy)
    local titleBtn=btn(form,25,72,430,52,"",function() draft.title=draft.title%#titles+1 end)
    txt(form,25,140,430,27,"ACCESS   /   Leave blank for public entry",15,dim,mono)
    pass=field(form,25,176,430,52,"Optional 4-digit PIN")
    txt(form,25,247,430,24,"EQUAL SPEC     /     NON-CONTACT",15,mint,mono)
    txt(form,25,274,430,29,"AI fills empty seats up to six cars.",16,dim)
    local function submit()
        if draft then link:enter("create",draft.route,draft.title,pass.Text,draft.laps,draft.ai,draft.weather) end
    end
    btn(form,25,335,430,55,"CREATE ROOM",submit,true).TextSize=19
    local function settings(parent,x,y,w)
        local labels={}
        for i,name in ipairs({"route","laps","weather","ai"}) do
            labels[i]=btn(parent,x,y+48*(i-1),w,42,"",function()
                if q then
                    if q.host==link.id then link:send("setting",q.id,name) else link.note="HOST CONTROL" end
                elseif draft then
                    if name=="ai" then draft.ai=not draft.ai else draft[name]=draft[name]%3+1 end
                end
            end)
        end
        return function(r,host)
            local suffix=host and "    ›" or ""
            labels[1].Text=W.routes[r.route]..suffix
            labels[2].Text=r.laps..(r.laps==1 and " LAP" or " LAPS")..suffix
            labels[3].Text=W.weather[r.weather]..suffix
            labels[4].Text=(r.ai and "AI FILL    ON" or "AI FILL    OFF")..suffix
            for _,b in ipairs(labels) do b.TextColor3=color(host and white or dim) b.AutoButtonColor=host end
        end
    end
    local createMap=outline(box(form,482,21,532,157,row,.25,7),532,157)
    local formSettings=settings(form,482,194,532)
    local garage=box(root,0,72,1040,414,dark,1)
    local grid=box(garage,361,0,378,414,card,.05,8)
    local name=txt(grid,15,0,340,41,"",17,white,heavy)
    local slots={}
    for i=1,6 do
        local b=btn(grid,10,41+48*(i-1),358,43,"",function()
            local e=q and q.entries[i]
            if e then
                if opt.preview==e.id or e.id==link.id then opt.preview=nil else opt.preview=e.id end
            end
        end)
        local paint={}
        for _,v in ipairs({{8,12,5,19},{14,10,8,8},{14,25,8,8},{35,12,6,7},{35,24,6,7},{43,14,3,15}}) do box(b,v[1],v[2],v[3],v[4],dark,0,2) end
        for _,v in ipairs({{12,19,32,5},{21,15,12,13},{8,13,4,17},{43,14,3,15}}) do
            table.insert(paint,box(b,v[1],v[2],v[3],v[4],mint,0,2))
        end
        box(b,26,19,6,5,dark,0,3)
        slots[i]={paint=paint,driver=txt(b,57,0,189,43,"",15),status=txt(b,246,0,101,43,"",14,dim,mono,right)}
    end
    local who=btn(grid,10,340,232,37,"",function() opt.driver=(opt.driver or 1)%math.max(1,#link.drivers)+1 end)
    btn(grid,250,340,118,37,"INVITE",function()
        local d=link.drivers[opt.driver or 1]
        if d then link:send("challenge",d.id) else link.note="NO AVAILABLE DRIVER" end
    end)
    txt(grid,13,377,350,35,"Select a driver to preview their paint",14,dim)
    local controls=box(garage,749,0,291,414,card,.035,8)
    txt(controls,13,0,265,42,"RACE SETTINGS",17,white,heavy)
    local roomMap=outline(box(controls,10,42,271,88,dark,.1,5),271,88)
    local roomSettings=settings(controls,10,141,271)
    local function tyre() opt.tyre=opt.tyre%3+1 opt.hard=opt.tyre==1 end
    local function fuel() opt.load=opt.load%3+1 end
    local tyres=btn(controls,10,357,132,44,"",tyre)
    local load=btn(controls,149,357,132,44,"",fuel)
    txt(controls,12,326,265,31,"YOUR TYRES   /   FUEL",14,mint,mono)
    local chat=box(garage,0,265,351,149,dark,.1,8)
    txt(chat,13,2,317,29,"ROOM CHAT",14,mint,heavy)
    local messages={}
    for i=1,3 do messages[i]=txt(chat,13,31+(i-1)*23,326,23,"",15,white) end
    local input=field(chat,10,104,253,35,"Message")
    local function send()
        local text=input.Text input.Text=""
        link:say(text)
    end
    btn(chat,269,104,72,35,"SEND",send)
    if input.FocusLost then input.FocusLost:Connect(function(enter) if enter then send() end end) end
    local function ready()
        if q.host==link.id then link:send("launch",q.id) return end
        for _,e in ipairs(q.entries) do if e.id==link.id then link:send("ready",q.id,not e.ready) end end
    end
    local go=btn(footer,826,6,206,42,"",ready,true)
    local invite=btn(footer,640,6,178,42,"INVITE FRIEND",function() link:invite(q) end)
    local function shortcuts(cmd)
        if cmd=="race" then
            if q then ready() elseif draft then submit() elseif current then join() else quick() end
        elseif q and cmd=="tyre" then tyre()
        elseif q and cmd=="fuel" then fuel()
        elseif q and cmd=="track" and q.host==link.id then link:send("setting",q.id,"route") end
    end
    local previous,query,lastList,lastRoute,lastOpen
    local filtered={}
    return root,function(options)
        opt=options link=opt.link q=link.room
        opt.liveAction=shortcuts
        if q then draft=nil pass.Text="" pin.Text="" end
        browser.Visible=not q and not draft
        garage.Visible=q~=nil form.Visible=draft~=nil
        go.Visible=garage.Visible invite.Visible=garage.Visible
        fast.Visible=browser.Visible refresh.Visible=browser.Visible
        back.Text=q and "LEAVE ROOM" or "BACK"
        heading.Text=q and string.format("ROOM  #%03d    /    %s",q.id,q.title) or draft and "CREATE ROOM" or "RACE LOBBY"
        subtitle.Text=q and (q.private and "PRIVATE ROOM" or "PUBLIC ROOM").."    /    EQUAL SPEC" or "PHILAMENT    /    BREAKWATER GP"
        note.Text=link.note or (not link.online and "SERVER REQUIRED" or "")
        if q then
            local host=q.host==link.id
            roomMap(q.route) roomSettings(q,host)
            name.Text="DRIVERS     "..q.count.." / 6"
            local all,me,preview=true,false,nil
            for i,s in ipairs(slots) do
                local e=q.entries[i]
                local ai=not e and q.ai
                local tint=e and Career.style(e)[2] or ai and Career.paint[(i-q.count+1)%6+1][2] or "486070"
                for _,f in ipairs(s.paint) do f.BackgroundColor3=color(tint) end
                s.driver.Text=e and (e.id==link.id and "YOU   /   " or "")..e.name or ai and "AI DRIVER" or "OPEN SEAT"
                s.driver.TextColor3=color(e and e.id==link.id and mint or e and white or dim)
                s.status.Text=e and (i==1 and "HOST" or e.ready and "READY" or "NOT READY") or ai and "AUTO" or ""
                s.status.TextColor3=color(i==1 and orange or e and e.ready and mint or dim)
                if e and not e.ready then all=false end
                if e and e.id==link.id then me=e.ready end
                if e and e.id==opt.preview then preview=e end
            end
            opt.previewPaint=preview and Career.style(preview)
            local d=link.drivers[opt.driver or 1]
            who.Text=d and d.name.."   ›" or "NO OTHER DRIVER"
            tyres.Text=W.tyres[opt.tyre].."  ›" load.Text=W.loads[opt.load].."  ›"
            go.Text=host and "START RACE" or me and "CANCEL READY" or "READY"
            local can=all and (q.count>=2 or q.ai)
            go.BackgroundColor3=color(host and not can and "8299A5" or mint)
            if note.Text=="" then note.Text=host and (can and "GRID READY" or q.count==1 and "Invite a driver or enable AI" or "Waiting for drivers") or me and "Waiting for host" or "Choose tyres and fuel, then ready up" end
            for i,m in ipairs(messages) do m.Text=link.messages[i] or "" end
        elseif draft then
            titleBtn.Text=titles[draft.title].."    ›"
            formSettings(draft,true) createMap(draft.route)
        else
            if link.focusRoom then
                search.Text="#"..link.focusRoom
                link.focusRoom=nil routeFilter=0 onlyOpen=false
            end
            if search.Text~=query or lastList~=link.rooms or lastRoute~=routeFilter or lastOpen~=onlyOpen then
                if search.Text~=query then query=search.Text page=1 selected=nil end
                lastList,lastRoute,lastOpen=link.rooms,routeFilter,onlyOpen
                filtered={}
                for _,r in ipairs(link.rooms) do
                    local key=string.format("#%03d %s %s",r.id,r.title,W.routes[r.route])
                    if (routeFilter==0 or r.route==routeFilter) and (not onlyOpen or not r.private and not r.racing and r.count<6)
                        and key:find(query:upper(),1,true) then filtered[#filtered+1]=r end
                end
            end
            local n=math.max(1,math.ceil(#filtered/5))
            page=math.min(page,n) pages.Text=page.." / "..n
            filter.Text=(W.routes[routeFilter] or "ALL CIRCUITS").."   ›"
            open.Text=onlyOpen and "OPEN ONLY   ›" or "ALL ROOMS   ›"
            empty.Visible=#filtered==0
            empty.Text=#link.rooms==0 and "NO ROOMS YET" or "NO MATCHING ROOMS"
            current=nil
            for i=1,5 do
                local r=filtered[5*(page-1)+i]
                view[i]=r
                if r and r.id==selected then current=r end
            end
            current=current or view[1]
            if previous~=(current and current.id) then pin.Text="" previous=current and current.id end
            for i,s in ipairs(rows) do
                local r=view[i] s.b.Visible=r~=nil
                if r then
                    s.b.BackgroundColor3=color(current==r and "124953" or row)
                    s.line.Visible=current==r
                    s.id.Text=string.format("#%03d",r.id)
                    s.title.Text=r.title s.course.Text=W.routes[r.route]
                    s.count.Text=r.count.." / 6"
                    s.status.Text=r.racing and "RACING" or r.count==6 and "FULL" or r.private and "PRIVATE" or "WAITING"
                    s.status.TextColor3=color(r.racing and orange or r.count==6 and dim or r.private and "FFC45A" or mint)
                end
            end
            local r=current or {route=routeFilter>0 and routeFilter or c.id,laps=3,weather=1}
            local blocked=r.racing or r.count==6
            trackName.Text=W.routes[r.route]
            drawMap(r.route)
            facts.Text=string.format("%.3f KM  /  %d LAP%s  /  %s",circuits[r.route].length/1000,r.laps,r.laps==1 and "" or "S",W.weather[r.weather])
            pin.Visible=r.private==true and not blocked info.Visible=not pin.Visible
            info.Text=not current and "Open a room and invite friends" or (r.ai and "AI FILL ON" or "AI OFF").."    /    EQUAL SPEC"
            joinButton.Text=blocked and "UNAVAILABLE" or current and "JOIN ROOM   ›" or "CREATE ROOM   ›"
            joinButton.BackgroundColor3=color(blocked and "8299A5" or mint)
            if note.Text=="" then note.Text=link.global and "GLOBAL    /    Quick join or create a room" or "This server    /    Quick join opens a room if needed" end
        end
    end
end
