-- Display only. Sample each car every 5m. Compare timestamps at a shared station.
local M={paint={"1DD9C4","FFC033","4869FA","F455A8","9CED32"}}
local max=math.max
local function sample(cache,now,d)
    if not cache.d then
        cache.d,cache.time=d,now
        if d==0 then cache[0]=now end
    end
    local from=cache.d
    if d>from then
        for i=math.floor(from/5)+1,math.floor(d/5) do
            if not cache[i] then cache[i]=cache.time+(now-cache.time)*(i*5-from)/(d-from) end
        end
    end
    cache.d,cache.time=d,now
end
function M.new(c)
    local active,byId,order,nextTime
    return function(a,link)
        if a~=active then active=a byId={} order={} nextTime=-1 end
        if a.elapsed<nextTime then return order end
        nextTime=a.elapsed+.075
        local list={}
        if a.practice then return list end
        local function row(id,name,paint,dist,finish,rank)
            local t=byId[id]
            if not t then t={id=id,name=name,paint=paint,times={}} byId[id]=t end
            t.d,t.finish,t.rank=dist,finish,rank
            sample(t.times,finish or a.elapsed,dist)
            list[#list+1]=t
        end
        row(0,"PLAYER","FF7927",a.progress,a.finished,a.mode==7 and link.result or nil)
        if a.mode==7 then
            for i,b in ipairs(link.peers) do
                if not b.gone then
                    local step=c.length/#c.gates
                    local s=b.steps*step
                    local q=c.sample(s)
                    local dist=s+math.clamp((b.x-q.x)*q.dx+(b.z-q.z)*q.dz,0,step)
                    row(i,b.name or "RIVAL",b.color or M.paint[i],b.distance or dist,b.time,b.rank)
                end
            end
        else
            for i,b in ipairs(a.bots) do row(i,b.spec.name,b.spec.color,b.progress,b.finish,nil) end
        end
        table.sort(list,function(x,y)
            if x.rank or y.rank then return (x.rank or 99)<(y.rank or 99) end
            if a.mode==7 and link.order then
                local xi=x.id==0 and link.id or link.peers[x.id].id
                local yi=y.id==0 and link.id or link.peers[y.id].id
                if link.order[xi] and link.order[yi] then return link.order[xi]<link.order[yi] end
            end
            if x.finish or y.finish then return (x.finish or math.huge)<(y.finish or math.huge) end
            if x.d==y.d then return x.id<y.id end
            return x.d>y.d
        end)
        local lead=list[1]
        for i,v in ipairs(list) do
            local key=math.floor(v.d/5)
            v.gap="—"
            if i==1 then v.gap="LEADER"
            elseif v.rank then v.gap="FIN"
            elseif v.finish and lead.finish then v.gap=string.format("+%.3f",max(0,v.finish-lead.finish))
            elseif lead.d-v.d>=c.length then v.gap="+"..math.floor((lead.d-v.d)/c.length).." LAP"
            elseif lead.times[key] and v.times[key] and key>0 then
                v.gap=string.format("+%.3f",max(0,v.times[key]-lead.times[key]))
            end
        end
        order=list
        return order
    end
end
return M
