-- Bay centre at (-39, 11.55). Leave the main racing surface unobstructed.
local Pit={}
local U=1/.28
local CF,A=CFrame.new,CFrame.Angles
local navy,mint,gold,white="112232","2BF2CF","FFBD42","F6F3E6"
function Pit.new(scene,c,world)
    local start=scene.frame(c.points[1])
    local function pose(x,y,z) return CF(x*U,y*U,z*U) end
    local function put(x,y,z,w,h,l,tint,angle)
        return scene.part(world,"PitPaint",start*pose(z,y,-x)*(angle or CF()),w,h,l,tint,false)
    end
    for i=0,27 do put(-118+4*i,.039,.0+10.0,.13,.017,3,mint) end
    for i=1,3 do
        local x=-133+9*i
        for _,s in ipairs({-1,1}) do
            put(x,.043,11.08+.52*s,.19,.016,1.95,white,A(0,s*.63,0))
        end
    end
    for _,s in ipairs({-1,1}) do
        put(-39,.038,11.55+1.62*s,.13,.018,7.85,gold)
        put(-39+3.85*s,.038,11.55,3.43,.018,.13,gold)
        for i=1,5 do put(-73+i*4,.034,11.55+s*1.69,.15,.024,1.7,white) end
    end
    local frame=start*pose(11.55,0,39)
    local crew=Instance.new("Model")
    crew.Name="Service crew"
    local anchor=scene.part(crew,"Base",CF(),.05,.05,.05,navy,false)
    anchor.Transparency=1 crew.PrimaryPart=anchor
    local guns={}
    local function body(x,y,z,w,h,l,col,rot,shape)
        return scene.part(crew,"Mechanic",pose(x,y,z)*(rot or CF()),w,h,l,col,false,nil,shape)
    end
    for _,s in ipairs({-1,1}) do
        for _,z in ipairs({-1.815,1.485}) do
            local x=s*1.58
            body(x,.29,z,.48,.52,.47,navy)
            body(x-s*.08,.72,z,.42,.49,.49,"EA4A27",A(0,0,s*.25))
            body(x-s*.18,1.097,z,.393,.393,.393,white,nil,Enum.PartType.Ball)
            body(x-s*.331,1.12,z,.13,.149,.331,navy)
            body(x-s*.35,.59,z,.49,.15,.22,"EA4A27",A(0,0,s*.57))
            body(s*1.206,.391,z,.324,.168,.168,navy,nil,Enum.PartType.Cylinder)
            guns[#guns+1]=body(s*1.19,.476,z,.197,.04,.116,gold)
            body(s*1.72,.351,z+.62,.365,.70,.70,"19222C",nil,Enum.PartType.Cylinder)
        end
    end
    crew.Parent=world
    local last
    return function(p)
        local show=p and p.phase=="BOX" or false
        if last~=show then crew:PivotTo(show and frame or CF(0,-1700,0)) last=show end
        if show then
            local col=Color3.fromHex(p.good and mint or p.tried and "FF422C" or gold)
            for _,gun in ipairs(guns) do gun.Color=col end
        end
    end
end
return Pit
