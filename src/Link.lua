-- Network traffic never steers the local rig. Live cars are non-contact
-- interpolated opponents so a slow connection cannot push another driver.
local Link={}
function Link.new(remote,player,career,callbacks)
    local self={data=career.fresh(),store=remote and "CONNECTING" or "SESSION",peers={},timer=0}
    function self:send(code,...)
        if remote then remote:FireServer(code,...) end
    end
    function self:clear()
        self:send("cancel")
        self.waiting=false self.peers={} self.start=nil self.result=nil self.outcome=nil
    end
    function self:buy(cmd,i)
        if remote then self:send(cmd,i) else
            local _,msg=career.act(self.data,cmd,i)
            self.note=msg
        end
    end
    function self:move(dt,p,s,a)
        self.timer=self.timer+dt
        if self.timer>=.08 then
            self.timer=0 self:send("pose",0,p.X,p.Z,s.heading,s.speed)
        end
        local ahead=0
        for _,b in pairs(self.peers) do
            local k=1-math.exp(-dt*15)
            b.x=b.x+(b.tx-b.x)*k b.z=b.z+(b.tz-b.z)*k
            b.h=b.h+((b.th-b.h+math.pi)%(2*math.pi)-math.pi)*k
            local g=a.progress/a.length
            if not b.gone and (b.rank or b.steps/a.gates>g) then ahead=ahead+1 end
        end
        a.rank=self.result or ahead+1
    end
    if remote then
        remote.OnClientEvent:Connect(function(cmd,key,x,z,h,v,gates)
            if cmd=="profile" then
                self.data,self.store=key,x
                if z then self.note=z end
            elseif cmd=="start" and self.waiting then
                self.start=key self.waiting=false
                self.peers={}
                for _,info in ipairs(x) do
                    if info.id~=player.UserId then
                        table.insert(self.peers,{id=info.id,name=info.name,x=0,z=0,h=0,tx=0,tz=0,th=0,steps=0,speed=0})
                    end
                end
                callbacks.launch()
            elseif cmd=="timeout" then callbacks.timeout()
            elseif cmd=="place" and key==player.UserId then
                self.result=x callbacks.place(x,z)
            else
                for _,b in ipairs(self.peers) do
                    if b.id==key then
                        if cmd=="pose" then b.tx,b.tz,b.th,b.speed,b.steps=x,z,h,v,gates b.seen=true
                        elseif cmd=="left" then b.gone=true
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
