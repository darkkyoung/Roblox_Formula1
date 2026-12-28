-- The network advances opponents only. The player's rig stays local.
local Link={}
local function clock() return workspace:GetServerTimeNow() end
function Link.new(remote,player,career,callbacks)
    local self={data=career.fresh(),store=remote and "CONNECTING" or "SESSION",peers={},timer=0,
        id=player.UserId,drivers={},counts={},queue={},boards={},online=remote~=nil}
    function self:send(code,...)
        if remote then remote:FireServer(code,...) end
    end
    function self:clear()
        self:send("cancel")
        self.waiting=false self.peers={} self.queue={} self.start=nil self.result=nil
        self.deadline=nil self.key=nil self.order=nil self.timer=0 self.slot=nil self.grid=nil
    end
    function self:buy(cmd,i)
        if remote then self:send(cmd,i) else
            local _,msg=career.act(self.data,cmd,i)
            self.note=msg
        end
    end
    function self:invite(route)
        if self.prompting then return end
        self.prompting=true
        task.spawn(function()
            local ok=pcall(function()
                local social=game:GetService("SocialService")
                assert(social:CanSendGameInviteAsync(player))
                local options=Instance.new("ExperienceInviteOptions")
                options.LaunchData="BreakwaterGP25-"..route
                social:PromptGameInvite(player,options)
            end)
            self.prompting=nil
            if not ok then self.note="ROBLOX INVITES UNAVAILABLE" end
        end)
    end
    function self:move(dt,p,s,a)
        local now=clock()
        self.timer=self.timer+dt
        if self.timer>=1/15 then
            self.timer=self.timer%(1/15)
            self:send("pose",0,p.X,p.Z,s.heading,s.reversing and -s.speed or s.speed,self.key,s.delta,
                (s.brake>0 and 1 or 0)+(s.firing and 2 or 0)+(a.pitRun and 4 or 0))
        end
        for _,b in ipairs(self.peers) do
            local age=math.max(0,now-b.stamp)
            local lead=math.min(.16,age+.045)*b.speed
            local tx,tz=b.tx+lead*math.cos(b.th),b.tz+lead*math.sin(b.th)
            local k=(tx-b.x)^2+(tz-b.z)^2>25^2 and 1 or 1-math.exp(-dt*23)
            b.x,b.z=b.x+(tx-b.x)*k,b.z+(tz-b.z)*k
            b.h=b.h+((b.th-b.h+math.pi)%(2*math.pi)-math.pi)*k
            b.stale=age>1.5
        end
        a.rank=self.result or self.order and self.order[self.id] or self.slot or 1
    end
    if remote then
        remote.OnClientEvent:Connect(function(cmd,key,x,z,h,v,gates,stamp,steer,flags)
            if cmd=="profile" then
                self.data,self.store=key,x
                if z then self.note=z end
            elseif cmd=="notice" then self.note=key
            elseif cmd=="board" then self.boards[key]={rows=x,source=z}
            elseif cmd=="roster" then self.counts,self.drivers=key,x
            elseif cmd=="invite" then self.invitation={name=key,route=x,expires=z}
            elseif cmd=="queued" and self.waiting then self.queue,self.deadline=key,x
            elseif cmd=="start" and self.waiting then
                self.start,self.waiting,self.key=key,false,z
                self.peers={} self.order={}
                for index,info in ipairs(x) do
                    self.order[info.id]=index
                    if info.id==player.UserId then
                        self.slot,self.grid=index,info
                    else
                        local style=career.style(info)
                        table.insert(self.peers,{id=info.id,name=info.name,x=info.x,z=info.z,h=0,tx=info.x,tz=info.z,
                            th=0,steps=0,speed=0,stamp=key,seen=true,color=style[2],style=style})
                    end
                end
                callbacks.launch()
            elseif cmd=="aborted" and self.key then callbacks.abort()
            elseif cmd=="limits" and self.key then callbacks.limits(key)
            elseif cmd=="unclassified" and self.key then callbacks.timeout("DNF   /   GATE SYNC")
            elseif cmd=="timeout" and self.key then callbacks.timeout()
            elseif cmd=="order" and self.key then
                local order={}
                for i,row in ipairs(key) do
                    order[row.id]=i
                    for _,b in ipairs(self.peers) do if b.id==row.id then b.distance=row.d end end
                end
                self.order=order
            elseif cmd=="place" and key==player.UserId and self.key then
                self.result=x callbacks.place(x,z)
            else
                for _,b in ipairs(self.peers) do
                    if b.id==key then
                        if cmd=="pose" and stamp>=b.stamp then
                            b.tx,b.tz,b.th,b.speed,b.steps,b.stamp,b.delta=x,z,h,v,gates,stamp,steer
                            b.brake,b.boost,b.pit=flags%2,flags%4>=2,flags>=4
                        elseif cmd=="left" then b.gone=true
                        elseif cmd=="flag" then b.flag=true
                        elseif cmd=="place" then b.rank,b.time=x,z end
                    end
                end
            end
        end)
        self:send("hello")
    end
    return self
end
return Link
