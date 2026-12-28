-- All cloud calls run in the server. The same place can serve the public
-- lobby or one private race. Never replicate directory rows or routing keys.
local G={}
local function int(x,max) return type(x)=="number" and x>=1 and x<=max and x%1==0 end
local function number(id) return int(id,99999) and id>=10000 end
function G.new(Directory,titles,users,member,remote,persist,admit,restore)
    if not game.PlaceId or game.PlaceId==0 or not game.JobId or game.JobId=="" or
        game:GetService("RunService"):IsStudio() then return nil end
    local memory=game:GetService("MemoryStoreService")
    local bus=game:GetService("MessagingService")
    local tp=game:GetService("TeleportService")
    local http=game:GetService("HttpService")
    local function guid() return http:GenerateGUID(false) end
    local clock=os.time
    local prefix="BGP27_"..game.PlaceId
    local job=game.JobId
    local reserved=game.PrivateServerId~="" and game.PrivateServerOwnerId==0
    local directory=Directory.new(memory:GetSortedMap(prefix.."_rooms"),clock,guid)
    local opening=memory:GetSortedMap(prefix.."_opening")
    local friends=memory:GetSortedMap(prefix.."_drivers")
    local history=memory:GetHashMap(prefix.."_resume")
    local global={reserved=reserved}
    local current,stopped
    local cache,expires,refreshAt,dirty={},0,0,false
    local drivers,nextDrivers={},0
    local function fire(p,...)
        if users[p] and p.Parent then remote:FireClient(p,...) end
    end
    local function notice(p,msg) fire(p,"notice",msg) end
    local function signal()
        task.spawn(function() pcall(function() bus:PublishAsync(prefix.."_change",true) end) end)
    end
    local function listen(topic,fn)
        task.spawn(function()
            while not stopped do
                local ok=pcall(function() bus:SubscribeAsync(topic,fn) end)
                if ok then break end
                task.wait(12)
            end
        end)
    end
    if not reserved then
        listen(prefix.."_change",function() dirty=true end)
        listen(prefix.."_"..job,function(msg)
            local data=msg.Data
            if type(data)~="table" or not number(data.id) or data.expiry<=clock() then return end
            for p,u in pairs(users) do
                if p.UserId==data.to and u.ready and not u.travel and (not u.session or u.session.complete) then
                    u.invite=data
                    fire(p,"invite",data.from,data.route,data.expiry,data.id,data.epoch)
                end
            end
        end)
    end
    local reading=false
    local function list(force)
        local t=clock()
        if not reading and (t>=expires or (dirty or force) and t>=refreshAt) then
            reading=true dirty=false
            local rows=directory.list()
            reading=false
            refreshAt=t+math.max(3,math.ceil(#(rows or cache)/25))
            if rows then cache=rows expires=math.max(t+10,refreshAt)
            else expires=t+4 return nil end
        end
        if reading and #cache==0 then return nil end
        return cache
    end
    local function advertise(p,u)
        if reserved or (u.advertised or 0)>clock() then return end
        u.advertised=clock()+18
        task.spawn(function()
            pcall(function()
                friends:SetAsync(tostring(p.UserId),{id=p.UserId,name=p.DisplayName,job=job},35,clock())
            end)
        end)
    end
    if not reserved then
        task.spawn(function()
            while not stopped do
                task.wait(20)
                for who,u in pairs(users) do
                    if u.ready and not u.travel and (not u.session or u.session.complete) then advertise(who,u) end
                end
            end
        end)
    end
    local function roster(p,u)
        if reserved then
            if nextDrivers<=clock() then
                nextDrivers=clock()+9
                local ok,rows=pcall(function() return friends:GetRangeAsync(Enum.SortDirection.Descending,16) end)
                if ok then
                    drivers={}
                    for _,item in ipairs(rows) do drivers[#drivers+1]=item.value end
                end
            end
            local visible={}
            for _,d in ipairs(drivers) do
                local other=true
                for who in pairs(users) do if who.UserId==d.id then other=false end end
                if other then visible[#visible+1]={id=d.id,name=d.name} end
            end
            fire(p,"roster",{},visible,true)
        else
            advertise(p,u)
            local rows=list(false)
            if rows then
                if u.lastRows~=rows or (u.fullAt or 0)<=clock() then
                    u.lastRows=rows u.fullAt=clock()+12
                    fire(p,"roster",rows,{},true)
                end
            else notice(p,"UPDATING GLOBAL ROOMS") end
        end
    end
    local function rollback(p,u,ticket,why)
        if u.travel~=ticket then return end
        u.travel=nil
        if ticket.id then
            task.spawn(function() directory.cancel(ticket.id,p.UserId,ticket.epoch,ticket.token) end)
        end
        fire(p,"transferFailed",why)
        dirty=true
    end
    local function travel(p,u,row,token)
        local ticket={id=row and row.id,epoch=row and row.epoch,token=token or guid()}
        u.travel=ticket
        if row and (u.abort or users[p]~=u) then
            rollback(p,u,ticket,"JOIN CANCELLED")
            return
        end
        fire(p,"transfer",row and "JOINING ROOM..." or "RETURNING TO LOBBY...")
        persist(p,u)
        if u.travel~=ticket or not users[p] then return end
        if u.store and (u.dirty or u.busy) then rollback(p,u,ticket,"SAVE PENDING   /   RETRY") return end
        local ok=pcall(function()
            local opts=Instance.new("TeleportOptions")
            if row then
                if row.target.legacy then opts.ReservedServerAccessCode=row.target.legacy
                else opts.ReservedServerId=row.target.privateId end
            end
            opts:SetTeleportData({gp=27,room=ticket.id,epoch=ticket.epoch,nonce=ticket.token})
            tp:TeleportAsync(game.PlaceId,{p},opts)
        end)
        if not ok then rollback(p,u,ticket,"TRANSFER FAILED   /   RETRY") return end
        task.delay(40,function()
            if users[p]==u and u.travel==ticket then rollback(p,u,ticket,"TRANSFER TIMED OUT") end
        end)
    end
    tp.TeleportInitFailed:Connect(function(p,_,_,_,options)
        local u=users[p]
        if not u or not u.travel then return end
        local ok,data=pcall(function() return options:GetTeleportData() end)
        if ok and data and data.nonce==u.travel.token then
            rollback(p,u,u.travel,"TRANSFER FAILED   /   RETRY")
        end
    end)
    local function challenge(p,u,id)
        if not member[p] or member[p].match or #member[p].list>=6 or clock()<(u.nextInvite or 0) then return end
        u.nextInvite=clock()+5
        for _,d in ipairs(drivers) do
            if d.id==id and id~=p.UserId then
                local q=member[p]
                local ok=pcall(function()
                    bus:PublishAsync(prefix.."_"..d.job,{id=q.id,epoch=current.epoch,route=q.route,
                        from=p.DisplayName,to=id,expiry=clock()+30})
                end)
                return notice(p,ok and "INVITE SENT" or "DRIVER UNAVAILABLE")
            end
        end
        notice(p,"DRIVER UNAVAILABLE")
    end
    local function newRoom(p,u,route,title,pin,laps,ai,weather)
        if not int(route,3) or not int(title,#titles) or not int(laps,3) or not int(weather,3)
            or type(ai)~="boolean" then return notice(p,"INVALID ROOM") end
        if type(pin)~="string" or (pin~="" and not pin:match("^%d%d%d%d$")) then
            return notice(p,"ENTER A 4-DIGIT ROOM PIN")
        end
        local target={privateId=guid()}
        local modern=pcall(function() Instance.new("TeleportOptions").ReservedServerId=target.privateId end)
        if not modern then
            target.legacy,target.privateId=tp:ReserveServerAsync(game.PlaceId)
        end
        for _=1,6 do
            local row,err,key=directory.create(math.random(10000,99999),p.UserId,
                {route=route,title=titles[title],pin=pin,laps=laps,ai=ai,weather=weather},target)
            if row then return travel(p,u,row,key) end
            if err~="COLLISION" then break end
        end
        notice(p,"DIRECTORY BUSY   /   RETRY")
    end
    local function request(p,u,cmd,id,x,z,h,v,w)
        if cmd=="create" then return newRoom(p,u,id,x,z,h,v,w) end
        if cmd=="quick" then
            if id~=0 and not int(id,3) then return end
            local rows=list(true)
            if not rows then return notice(p,"REFRESH GLOBAL ROOMS") end
            for i,r in ipairs(Directory.choose(rows,id)) do
                if i>5 then break end
                local row,err,key=directory.reserve(r.id,p.UserId,"",r.epoch,false,id)
                if row then return travel(p,u,row,key) end
                if err=="DIRECTORY BUSY" then return notice(p,err) end
            end
            -- Avoid opening two empty rooms when two lobbies request their first
            -- quick match together. Wait briefly for the elected host to load.
            local route=id==0 and 1 or id
            local lock="route"..route
            local nonce=guid()
            local elected=opening:UpdateAsync(lock,function(old)
                if old then return nil end
                return nonce
            end,14)
            if elected~=nonce then
                notice(p,"FINDING A GLOBAL ROOM...")
                for _=1,7 do
                    task.wait(2)
                    if u.abort or users[p]~=u then return end
                    local fresh=list(true)
                    if fresh then
                        local best=Directory.choose(fresh,id)[1]
                        if best then
                            local row,err,key=directory.reserve(best.id,p.UserId,"",best.epoch,false,id)
                            if row then return travel(p,u,row,key) end
                        end
                    end
                end
            end
            return newRoom(p,u,route,1,"",3,false,1)
        end
        if not number(id) or type(z)~="string" or #z>64 then return notice(p,"REFRESH GLOBAL ROOMS") end
        if (u.retry or 0)>clock() then return notice(p,"WAIT BEFORE RETRYING") end
        local grant=u.invite
        local pass=grant and grant.id==id and grant.epoch==z and grant.expiry>clock()
        local row,err,key=directory.reserve(id,p.UserId,x,z,pass)
        if not row then
            if err=="INCORRECT ROOM PIN" then
                u.errors=math.min(5,(u.errors or 0)+1)
                u.retry=clock()+2^u.errors
            end
            dirty=true return notice(p,err)
        end
        return travel(p,u,row,key)
    end
    local function state(q,racing)
        local ids={}
        for _,who in ipairs(q.list) do ids[#ids+1]=who.UserId end
        return {host=ids[1],count=#ids,ids=ids,route=q.route,laps=q.laps,ai=q.ai,
            weather=q.weather,racing=racing or q.match~=nil,revision=q.revision or 0}
    end
    local function change(op,data)
        if not current or stopped then return nil,"ROOM CLOSED" end
        return directory.owner(current.id,current.epoch,job,op,data)
    end
    function global.sync(q)
        if not current or not q.list[1] or q.lock then return end
        q.revision=(q.revision or 0)+1
        local snapshot=state(q)
        task.spawn(function()
            if change("sync",snapshot) then signal() end
        end)
    end
    function global.start(q,start)
        if q.lock or q.match then return end
        q.lock=true
        local info=state(q,true)
        local r,why=change("launch",info)
        q.lock=nil
        if r then q.revision=r.revision end
        if r and q.list[1] and #q.list==info.count and not q.changed then
            start(q)
            signal()
        elseif q.list[1] then
            notice(q.list[1],why or "GRID CHANGED")
            global.sync(q)
        end
        q.changed=nil
    end
    local function admission(p,u,packet)
        if type(packet)~="table" or packet.gp~=27 or not number(packet.room) or type(packet.nonce)~="string" then
            return false
        end
        local r=directory.claim(packet.room,p.UserId,packet.nonce,job,game.PrivateServerId,packet.epoch)
        if not r then return false end
        if users[p]~=u then
            directory.owner(r.id,r.epoch,job,"leave",{uid=p.UserId})
            return false
        end
        if not current then current=r end
        local q=current.q
        if q and q.lock then q.changed=true end
        local resume=restore(p,u,q)
        if q and q.match and not resume then
            change("leave",{uid=p.UserId})
            return false
        end
        fire(p,"arriving")
        current.q=admit(p,r,resume)
        if not current.q then return false end
        if resume then resume() end
        task.spawn(function() pcall(function() history:RemoveAsync(tostring(p.UserId)) end) end)
        signal()
        return true
    end
    function global.boot(p,u)
        if not u.boot or not u.ready or u.initialized then return end
        u.initialized=true
        local data=p:GetJoinData()
        if reserved then
            fire(p,"transfer","CONNECTING TO GRID...")
            u.loading=true
            local ok,entered=pcall(admission,p,u,data.TeleportData)
            u.loading=nil
            if users[p]==u and (not ok or not entered) then travel(p,u) end
        else
            advertise(p,u)
            if type(data.TeleportData)=="table" and data.TeleportData.gp==27 then
                fire(p,"browser")
                return
            end
            local id,epoch=(data.LaunchData or ""):match("^GP27/(%d+)/([%w%-]+)$")
            local name="FRIEND"
            if not id then
                local ok,prior=pcall(function() return history:GetAsync(tostring(p.UserId)) end)
                if not ok or not prior or prior.untilAt<=clock() then return end
                id,epoch,name=prior.id,prior.epoch,"REJOIN"
            end
            id=tonumber(id)
            local r=number(id) and directory.read(id)
            if r and r.epoch==epoch then
                fire(p,"invite",name,r.route,clock()+60,id,epoch,r.private and name=="FRIEND")
            end
        end
    end
    function global.command(p,u,cmd,i,x,z,h,v,w)
        if u.loading and cmd=="cancel" and not reserved then u.abort=true end
        if u.travel or u.loading then return true end
        if cmd=="roster" then
            if clock()>=(u.poll or 0) then u.poll=clock()+1 roster(p,u) end
            return true
        end
        if reserved then
            if cmd=="cancel" or cmd=="exit" then
                if not u.travel then travel(p,u) end
                return true
            end
            if not member[p] then
                if cmd=="quick" or cmd=="create" or cmd=="joinRoom" then travel(p,u) end
                return true
            end
            if member[p].lock then return true end
            if cmd=="challenge" then challenge(p,u,i) return true end
            if cmd=="create" or cmd=="quick" or cmd=="joinRoom" or cmd=="begin" then return true end
        elseif cmd=="quick" or cmd=="create" or cmd=="joinRoom" then
            if u.session and not u.session.complete then return true end
            if (u.nextRoom or 0)>clock() then notice(p,"PLEASE WAIT") return true end
            u.nextRoom=clock()+1 u.loading=true u.abort=nil
            local ok=pcall(request,p,u,cmd,i,x,z,h,v,w)
            u.loading=nil
            if not ok then notice(p,"ROOM SERVICE BUSY") end
            return true
        elseif cmd=="challenge" or cmd=="ready" or cmd=="setting" or cmd=="launch" then return true end
        return false
    end
    function global.depart(p,q,away)
        if not reserved or not current or not q then return end
        if q.lock then q.changed=true end
        local uid=p.UserId
        if away then
            task.spawn(function()
                pcall(function() history:SetAsync(tostring(uid),
                    {id=q.id,epoch=current.epoch,untilAt=clock()+60},60) end)
            end)
        end
        local payload={uid=uid,host=q.list[1] and q.list[1].UserId,away=away}
        for _=1,3 do
            local r,why=change("leave",payload)
            if r or why~="DIRECTORY BUSY" then break end
            task.wait(.5)
        end
        signal()
    end
    function global.shutdown()
        if current then change("close") signal() end
        stopped=true
    end
    if reserved then
        task.spawn(function()
            while not stopped do
                task.wait(12)
                if current and current.q and current.q.list[1] and not current.q.lock then
                    change("sync",state(current.q))
                end
            end
        end)
    end
    return global
end
return G
