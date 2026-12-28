-- Generate small repeating surface maps once. No external asset IDs.
local F={}
local function texel(kind,x,y,rand)
    local noise=rand:NextNumber(-1,1)
    if kind=="Weave" then
        local u,v=(x+y)%16,(x-y)%16
        local t=(u<8)==(v<8) and u%8 or v%8
        -- Texture pixels are actual colour, not a reliable multiplier of Part.Color.
        local w=math.floor(35+8*math.sin(t*.449)+3*noise)
        return w,w+2,w+5,255
    elseif kind=="Slick" then
        local v=math.floor(24+noise*4+2*math.cos(y*.785398))
        return v,v+1,v+2,255
    elseif kind=="Road" then
        local stripe=math.sin(x*math.pi/64)*math.sin(x*math.pi/8)
        local chips=noise>.88 and 28 or noise<-.83 and -10 or 0
        local seam=math.cos(x*math.pi/32+math.sin(y*math.pi/32)*.22)
        local value=math.floor(52+noise*27+stripe*6+chips+(seam>.992 and -7 or 0))
        return value,value+2,value+5,86
    elseif kind=="Sea" then
        local ripple=math.sin(y*math.pi/4+math.cos(x*math.pi/32))+.36*math.cos((y+x)*math.pi/16)+.21*noise
        local v=math.floor(83+38*ripple)
        return v,v+45,v+68,100
    end
    local v=math.floor(111+noise*46+10*math.cos(y*math.pi/64))
    return v-9,v+12,v-47,72
end
function F.new()
    local maps={images={}}
    if not Content or not buffer then return maps end
    local ok,why=pcall(function()
        local svc=game:GetService("AssetService")
        local rng=Random.new(22117)
        for _,kind in ipairs({"Road","Weave","Slick","Sea","Turf"}) do
            local n=128
            local img=assert(svc:CreateEditableImage({Size=Vector2.new(n,n)}))
            local data=buffer.create(n*n*4)
            for y=0,n-1 do for x=0,n-1 do
                local i=(y*n+x)*4
                local r,g,b,a=texel(kind,x,y,rng)
                buffer.writeu8(data,i,r) buffer.writeu8(data,i+1,g)
                buffer.writeu8(data,i+2,b) buffer.writeu8(data,i+3,a)
            end end
            img:WritePixelsBuffer(Vector2.new(0,0),Vector2.new(n,n),data)
            maps.images[kind]=img
            maps[kind]=Content.fromObject(img)
        end
    end)
    if not ok then warn("Surface detail reduced: "..tostring(why)) end
    return maps
end
function F.apply(world,maps)
    if not maps.Road then return end
    local kinds={Asphalt="Road",Grass="Turf",Sea="Sea",PitLane="Road"}
    local ok,why=pcall(function()
        for _,p in ipairs(world:GetDescendants()) do
            local key=kinds[p.Name]
            if key and maps[key] and (p:IsA("Part") or p:IsA("WedgePart")) then
                local tex=Instance.new("Texture")
                -- Joint wedges are rotated onto their sides. Paint the upward triangle.
                tex.Face=p:IsA("WedgePart") and (p.CFrame.RightVector.Y>0 and Enum.NormalId.Right or Enum.NormalId.Left) or Enum.NormalId.Top
                tex.ColorMapContent=maps[key]
                tex.StudsPerTileU=(key=="Sea" and 16 or key=="Turf" and 9 or 3.2)/.28
                tex.StudsPerTileV=key=="Sea" and 19 or tex.StudsPerTileU
                tex.Parent=p
            end
        end
    end)
    if not ok then warn("Using native track materials: "..tostring(why)) end
end
return F
