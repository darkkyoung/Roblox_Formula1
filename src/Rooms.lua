-- Session-local room directory. Only whitelisted fields ever leave the server.
local Rooms={}
Rooms.titles={"COASTAL SPRINT","ROOKIE CUP","PRO GRID","PIT CREW","LAST LAP","OPEN WHEEL"}
local function index(n,max)
    return type(n)=="number" and n>=1 and n<=max and n%1==0
end
function Rooms.new(users,member,remote,clock,launch,changed)
    local api,rooms,nextId={},{},0
    local function send(p,...) if p.Parent then remote:FireClient(p,...) end end
    local function note(p,text) send(p,"notice",text) end
    local function summary(q)
        return {id=q.id,title=q.title,host=q.list[1].UserId,route=q.route,laps=q.laps,ai=q.ai,
            weather=q.weather,epoch=q.epoch,count=#q.list,private=q.pin~="",racing=q.match~=nil}
    end
    function api.snapshot(q)
        local entries={}
        for i,p in ipairs(q.list) do
            entries[i]={id=p.UserId,name=p.DisplayName,paint=users[p].data.paint,ready=i==1 or q.ready[p]==true}
        end
        return entries
    end
    function api.refresh(q)
        if #q.list==0 then return end
        local state=summary(q)
        state.entries=api.snapshot(q)
        for _,p in ipairs(q.list) do send(p,"room",state) end
    end
    function api.roster(p)
        local out,drivers={},{}
        for _,q in pairs(rooms) do table.insert(out,summary(q)) end
        for other,u in pairs(users) do
            if other~=p and u.ready and not member[other] and (not u.session or u.session.complete) then
                table.insert(drivers,{id=other.UserId,name=other.DisplayName})
            end
        end
        table.sort(out,function(a,b) return a.id<b.id end)
        table.sort(drivers,function(a,b) return a.id<b.id end)
        send(p,"roster",out,drivers)
    end
    local function chat(q,p)
        if not q.channel then return end
        task.spawn(function()
            local ok,source=pcall(function() return q.channel:AddUserAsync(p.UserId) end)
            if ok and source then
                if member[p]==q then q.sources[p]=source else source:Destroy() end
            end
        end)
    end
    function api.remove(p)
        local q=member[p]
        if not q then return end
        member[p]=nil
        q.ready[p]=nil
        if q.sources[p] then q.sources[p]:Destroy() q.sources[p]=nil end
        for i,v in ipairs(q.list) do if v==p then table.remove(q.list,i) break end end
        if #q.list==0 then
            rooms[q.id]=nil
            if q.channel then q.channel:Destroy() end
        elseif not q.match then api.refresh(q) end
    end
    local function enter(p,q,resume)
        if not q or (q.match and not resume) or #q.list>=6 then note(p,"ROOM UNAVAILABLE") api.roster(p) return end
        local u=users[p]
        if not resume then u.session=nil end
        u.pass=nil
        member[p]=q
        table.insert(q.list,p)
        if resume then
            local state=summary(q)
            state.entries=api.snapshot(q)
            send(p,"room",state)
        else api.refresh(q) end
        chat(q,p)
        return q
    end
    local function create(p,route,title,pin,laps,ai,weather,cloud)
        if not index(route,3) or not index(title,#Rooms.titles) or not index(laps,3)
            or not index(weather,3) or type(ai)~="boolean" then return end
        if type(pin)~="string" or (pin~="" and not pin:match("^%d%d%d%d$")) then
            return note(p,"ENTER A 4-DIGIT ROOM PIN")
        end
        nextId=nextId+1
        local q={id=cloud and cloud.id or nextId,epoch=cloud and cloud.epoch,list={},ready={},route=route,title=Rooms.titles[title],
            pin=pin,laps=laps,weather=weather,ai=ai,sources={}}
        rooms[q.id]=q
        pcall(function()
            local service=game:GetService("TextChatService")
            if not service then return end
            local ch=Instance.new("TextChannel")
            ch.Name="GP_Room_"..q.id
            ch.ShouldDeliverCallback=function(msg,to)
                for who,source in pairs(q.sources) do
                    if source==to and member[who]==q then
                        for sender,origin in pairs(q.sources) do
                            if origin==msg.TextSource and member[sender]==q then return true end
                        end
                    end
                end
                return false
            end
            ch.Parent=service
            q.channel=ch
        end)
        return enter(p,q)
    end
    function api.admit(p,r,resume)
        if rooms[r.id] then return enter(p,rooms[r.id],resume) end
        if not r.owner or r.racing then return end
        for i,title in ipairs(Rooms.titles) do
            if title==r.title then return create(p,r.route,i,r.pin,r.laps,r.ai,r.weather,r) end
        end
    end
    function api.command(p,cmd,id,x,z,h,v,w)
        local u,q,t=users[p],member[p],clock()
        if not q then
            if u.session and not u.session.complete then return end
            if cmd=="create" then create(p,id,x,z,h,v,w)
            elseif cmd=="quick" then
                local pick
                for _,r in pairs(rooms) do
                    if not r.match and r.pin=="" and #r.list<6 and (id==0 or r.route==id)
                        and (not pick or #r.list>#pick.list or (#r.list==#pick.list and r.id<pick.id)) then pick=r end
                end
                if pick then enter(p,pick) else create(p,index(id,3) and id or 1,1,"",3,false,1) end
            elseif cmd=="joinRoom" and index(id,nextId) then
                local r=rooms[id]
                if r and r.pin~="" and not (u.pass==id and t<u.expiry) then
                    if t<(u.retry or 0) then return note(p,"PLEASE WAIT BEFORE RETRYING") end
                    if x~=r.pin then
                        u.errors=math.min(5,(u.errors or 0)+1)
                        u.retry=t+2^u.errors
                        return note(p,"INCORRECT ROOM PIN")
                    end
                    u.errors=0
                end
                enter(p,r)
            end
            return
        end
        if q.match then return end
        if cmd=="challenge" and t>=(u.nextInvite or 0) and #q.list<6 then
            for who,a in pairs(users) do
                if who.UserId==id and a.ready and not member[who] and (not a.session or a.session.complete) then
                    a.pass,a.expiry=q.id,t+30
                    u.nextInvite=t+5
                    send(who,"invite",p.DisplayName,q.route,t+30,q.id)
                    return note(p,"INVITE SENT")
                end
            end
            return note(p,"DRIVER UNAVAILABLE")
        end
        if q.id~=id then return end
        if cmd=="ready" and q.list[1]~=p then
            q.ready[p]=x==true
            api.refresh(q)
        elseif q.list[1]==p then
            if cmd=="setting" then
                if x=="ai" then q.ai=not q.ai
                elseif x=="route" or x=="laps" or x=="weather" then q[x]=q[x]%3+1
                else return end
                q.ready={}
                api.refresh(q)
                if changed then changed(q) end
            elseif cmd=="launch" then
                if #q.list<2 and not q.ai then return note(p,"INVITE A DRIVER OR ENABLE AI") end
                for i=2,#q.list do
                    if not q.ready[q.list[i]] then return note(p,"WAITING FOR READY") end
                end
                launch(q)
            end
        end
    end
    return api
end
return Rooms
