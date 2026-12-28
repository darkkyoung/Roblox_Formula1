-- Server-side room lease. A single sorted-map entry serializes admissions
-- from all lobby jobs, arrivals, departures and the start lock.
local D={}
local TTL,HOLD,GRACE=90,50,60
local function user(id) return "u"..id end
local function trim(r,t)
    local n,pending=0,0
    for k,s in pairs(r.seats) do
        if s.untilAt and s.untilAt<=t then r.seats[k]=nil
        else
            n=n+1
            if s.token then pending=pending+1 end
        end
    end
    return n,pending
end
local function alive(r,t)
    return r and not r.closed and (r.pulse or 0)>t
end
local function public(r,t)
    if not alive(r,t) or not r.owner then return end
    local n=trim(r,t)
    if n==0 then return end
    return {id=r.id,host=r.host,title=r.title,route=r.route,laps=r.laps,weather=r.weather,
        count=n,ai=r.ai,private=r.pin~="",racing=r.racing,created=r.created,epoch=r.epoch}
end
function D.new(map,clock,guid)
    local api={}
    local function update(id,fn)
        local why
        local ok,result=pcall(function()
            return map:UpdateAsync(tostring(id),function(r)
                local changed,reason=fn(r,clock())
                why=reason
                if not changed then return nil end
                return changed,changed.id
            end,TTL)
        end)
        if not ok then return nil,"DIRECTORY BUSY" end
        if why or not result then return nil,why or "ROOM UNAVAILABLE" end
        return result
    end
    function api.create(id,uid,settings,target)
        local token,epoch=guid(),guid()
        local r,err=update(id,function(old,t)
            if old then return nil,"COLLISION" end
            return {id=id,epoch=epoch,created=t,pulse=t+HOLD,host=uid,route=settings.route,
                title=settings.title,laps=settings.laps,weather=settings.weather,pin=settings.pin,
                ai=settings.ai,racing=false,target=target,revision=0,
                seats={[user(uid)]={token=token,untilAt=t+HOLD}}}
        end)
        return r,err,token
    end
    function api.reserve(id,uid,pin,epoch,pass,filter)
        local token=guid()
        local k=user(uid)
        local r,err=update(id,function(old,t)
            if not alive(old,t) or not old.owner or old.epoch~=epoch then return nil,"ROOM EXPIRED" end
            local n=trim(old,t)
            local seat=old.seats[k]
            if seat and seat.token then return nil,"ALREADY JOINING" end
            if seat and not seat.away then return nil,"ALREADY IN ROOM" end
            if not seat then
                if old.racing or n>=6 or n==0 then return nil,"ROOM UNAVAILABLE" end
                if filter and filter~=0 and filter~=old.route then return nil,"COURSE CHANGED" end
                if old.pin~="" and pin~=old.pin and not pass then return nil,"INCORRECT ROOM PIN" end
            end
            old.seats[k]={token=token,away=seat and seat.away,untilAt=seat and seat.untilAt or t+HOLD}
            return old
        end)
        return r,err,token
    end
    function api.claim(id,uid,token,job,privateId,epoch)
        local k=user(uid)
        return update(id,function(r,t)
            if not alive(r,t) or r.epoch~=epoch or r.target.privateId~=privateId or
                (r.owner and r.owner~=job) or (not r.owner and r.host~=uid) then return nil,"WRONG SERVER" end
            trim(r,t)
            local seat=r.seats[k]
            if not seat or not seat.token or seat.token~=token or (r.racing and not seat.away) then
                return nil,"SEAT EXPIRED"
            end
            r.owner=job r.pulse=t+45
            r.seats[k]={active=true}
            return r
        end)
    end
    function api.cancel(id,uid,epoch,token)
        return update(id,function(r,t)
            if not r or r.epoch~=epoch then return nil,"STALE" end
            local k=user(uid)
            local seat=r.seats[k]
            if not seat or not token or seat.token~=token then return nil,"STALE" end
            if seat.away then seat.token=nil else r.seats[k]=nil end
            if trim(r,t)==0 then r.closed=true end
            return r
        end)
    end
    function api.owner(id,epoch,job,op,data)
        return update(id,function(r,t)
            if not alive(r,t) or r.epoch~=epoch or r.owner~=job then return nil,"LEASE LOST" end
            local n,pending=trim(r,t)
            if op=="close" then r.closed=true
            elseif op=="leave" then
                local k=user(data.uid)
                if data.away then r.seats[k]={away=true,untilAt=t+GRACE} else r.seats[k]=nil end
                if data.host then r.host=data.host end
                if trim(r,t)==0 then r.closed=true end
            elseif op=="launch" then
                if r.racing or pending>0 or n~=data.count or r.revision~=data.revision then
                    return nil,"WAIT FOR ALL ARRIVALS"
                end
                for _,uid in ipairs(data.ids) do
                    local seat=r.seats[user(uid)]
                    if not seat or not seat.active then return nil,"GRID CHANGED" end
                end
                r.racing=true r.revision=r.revision+1
            elseif op=="sync" and data.revision>=r.revision then
                r.host=data.host r.revision=data.revision r.route=data.route r.ai=data.ai
                r.laps=data.laps r.weather=data.weather r.racing=data.racing
            end
            r.pulse=t+45
            return r
        end)
    end
    function api.read(id)
        local ok,r=pcall(function() return map:GetAsync(tostring(id)) end)
        if ok and r then return public(r,clock()) end
    end
    function api.list()
        local result,cursor,seen={},nil,{}
        repeat
            local ok,page=pcall(function()
                return map:GetRangeAsync(Enum.SortDirection.Ascending,100,cursor)
            end)
            if not ok then return nil,"DIRECTORY BUSY" end
            for _,item in ipairs(page) do
                local v=public(item.value,clock())
                if v and not seen[v.id] then
                    seen[v.id]=true
                    table.insert(result,v)
                end
            end
            if #page<100 then break end
            cursor={key=page[#page].key,sortKey=page[#page].sortKey}
        until false
        return result
    end
    return api
end
function D.choose(list,filter)
    local candidates={}
    for _,r in ipairs(list) do
        if not r.private and not r.racing and r.count<6 and (filter==0 or r.route==filter) then
            table.insert(candidates,r)
        end
    end
    table.sort(candidates,function(a,b)
        if a.count~=b.count then return a.count>b.count end
        if a.created~=b.created then return a.created<b.created end
        return a.id<b.id
    end)
    return candidates
end
return D
