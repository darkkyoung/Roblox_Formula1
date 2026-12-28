-- Shared 64x64 microstructure, generated once after the transient meshes are released.
local M={}
local kinds={"Carbon","Rubber","Paint","Metal"}
local floor,sin,cos=math.floor,math.sin,math.cos
local function byte(x) return math.clamp(floor(x+.5),0,255) end
function M.new(maps)
    if not (Content and buffer and maps.Weave and maps.Slick) then return end
    local assets=game:GetService("AssetService")
    local rng=Random.new(2317)
    local n=64
    local function image(name,fn)
        local img=assert(assets:CreateEditableImage({Size=Vector2.new(n,n)}))
        local pixels=buffer.create(n*n*4)
        for y=0,n-1 do for x=0,n-1 do
            local r,g,b=fn(x,y,rng:NextNumber(-1,1))
            local i=(y*n+x)*4
            buffer.writeu8(pixels,i,byte(r))
            buffer.writeu8(pixels,i+1,byte(g or r))
            buffer.writeu8(pixels,i+2,byte(b or r))
            buffer.writeu8(pixels,i+3,255)
        end end
        img:WritePixelsBuffer(Vector2.new(0,0),Vector2.new(n,n),pixels)
        maps.images[name]=img
        return Content.fromObject(img)
    end
    maps.pbr={}
    local white
    local made=0
    for _,k in ipairs(kinds) do
        local ok,res=pcall(function()
            local color=k=="Carbon" and maps.Weave or k=="Rubber" and maps.Slick
            if not color then
                white=white or image("Enamel",function() return 255 end)
                color=white
            end
            local rough=({Carbon=97,Rubber=192,Paint=53,Metal=75})[k]
            local metal=({Carbon=12,Rubber=0,Paint=62,Metal=222})[k]
            local a=math.pi/4
            local function weave(x,y) return sin((x+y)*a)*cos((x-y)*a) end
            local roughness=image(k.."R",function(x,y,r)
                return rough+(k=="Carbon" and 16*weave(x,y) or k=="Rubber" and r*14 or k=="Metal" and 6*sin(y*a) or 0)+r*3
            end)
            local metallic=image(k.."M",function() return metal end)
            local normal=image(k.."N",function(x,y,r)
                local dx,dy=r,r*.45
                if k=="Carbon" then dx=10*(weave(x+1,y)-weave(x-1,y)) dy=10*(weave(x,y+1)-weave(x,y-1))
                elseif k=="Rubber" then dx=r*6 dy=3*sin(y*a)+rng:NextNumber(-5,5)
                elseif k=="Metal" then dy=4*cos(y*a) end
                return 128+dx,128+dy,math.sqrt(127*127-dx*dx-dy*dy)+128
            end)
            return assert(assets:CreateSurfaceAppearanceAsync({
                ColorMap=color,RoughnessMap=roughness,MetalnessMap=metallic,NormalMap=normal
            }))
        end)
        if ok then maps.pbr[k]=res made=made+1
        else warn("Formula23 material fallback ("..k.."): "..tostring(res)) break end
    end
    print("Formula23 PBR groups: "..made.."/4")
end
return M
