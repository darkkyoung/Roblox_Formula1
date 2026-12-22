local Hud={}
local ink,white,dim,orange,mint="101820","F7F6F0","AABAC6","FF5B32","5DE4CE"
local color=Color3.fromHex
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
    local top=panel(16,14,244,99,0,0)
    box(top,13,14,4,16,orange)
    local lap=label(top,25,9,78,26,"LAP  01",15)
    label(top,94,9,136,26,"BREAKWATER",12,dim,nil,right)
    local clock=label(top,12,33,214,32,"00:00.000",31,white,mono)
    local best=label(top,15,65,215,25,"BEST   --:--.---",16,mint,mono)
    local gauge=panel(0,-15,330,108,.5,1)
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
    local map=panel(-16,14,248,116,1,0)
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
    local dot=box(map,0,0,10,10,orange,0,6)
    local cp=label(map,13,85,220,21,"",14,white,mono,center)
    local textPanel=panel(16,127,382,210,0,0,.04)
    local debugText=label(textPanel,12,7,358,195,"",14,white,mono)
    textPanel.Visible=false
    local hint=panel(0,20,310,36,.5,0,.12)
    local info=label(hint,0,0,310,36,"",15,white,nil,center)
    if not touch then
        local keys=panel(16,-18,278,94,0,1,.22)
        label(keys,12,5,254,21,"WASD / ARROWS   Drive",14,white,mono)
        label(keys,12,26,254,21,"SPACE / CTRL    Boost",14,white,mono)
        label(keys,12,47,254,21,"R   Recover     X   Restart",14,dim,mono)
        label(keys,12,68,254,21,"H   Telemetry   C   Camera",14,dim,mono)
    else
        local l=panel(12,-17,175,157,0,1,1)
        local r=panel(-12,-17,175,157,1,1,1)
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
        pad(l,90,15,80,49,"NEW","new")
        pad(r,0,80,80,74,"BRAKE","brake")
        pad(r,90,80,80,74,"GAS","gas","167562")
        pad(r,0,15,170,51,"BOOST","boost","CE4323")
    end
    local self={}
    function self:toggle() textPanel.Visible=not textPanel.Visible end
    local lastW,lastH
    function self:update(rig,state,p,message)
        local size=workspace.CurrentCamera.ViewportSize
        if size.X~=lastW or size.Y~=lastH then
            lastW,lastH=size.X,size.Y
            local scale=math.clamp(math.min(size.X/945,size.Y/570),.53,1.18)
            for _,v in ipairs(scales) do v.Scale=scale end
            hint.Position=UDim2.new(.5,0,0,size.X<570 and 89 or 18)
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
        cp.Text=string.format("GATE %02d/%02d   LAST %s",state.index,#c.gates,timer(state.last))
        hint.Visible=message~=nil
        info.Text=message or ""
        if textPanel.Visible then
            local rows={string.format("V0.2   GAS %.0f  BRAKE %.0f  TURN %+d",s.gas,s.brake,s.turn),
                string.format("STEER %+5.1f  BODY SLIP %+5.1f deg",math.deg(s.delta),math.deg(s.beta)),
                string.format("YAW %+5.1f / %+5.1f deg/s (actual/aim)",math.deg(s.yaw),math.deg(s.yawTarget)),
                string.format("LAT %.2fg / %.2fg   CONTACTS %d/4",s.ay/9.81,s.ayLimit/9.81,rig.contacts),
                "    Fz N   Fx N   Fy N  SLIP  USE %"}
            for i,w in ipairs(rig.wheels) do
                rows[#rows+1]=string.format("%s %5.0f %6.0f %6.0f %5.1f %3.0f",({"FL","FR","RL","RR"})[i],
                    w.fz,w.fx,w.fy,math.deg(w.slip),w.usage*100)
            end
            rows[#rows+1]=rig.wheels[1].material.." / "..rig.wheels[2].material.." / "..rig.wheels[3].material.." / "..rig.wheels[4].material
            debugText.Text=table.concat(rows,"\n")
        end
    end
    return self
end
return Hud
