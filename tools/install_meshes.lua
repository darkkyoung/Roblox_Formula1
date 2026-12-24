-- Studio Command Bar, after importing Formula21.fbx into Workspace.
-- Select the imported model before running. All 12 material groups must be present.
local root=game:GetService("Selection"):Get()[1]
assert(root,"Select the imported Formula21 model")
local keys={"Paint","Trim","Accent","Carbon","Alloy","Visor","Helmet","Light","TireF","TireR","RimF","RimR"}
local pack=game:GetService("ReplicatedStorage"):WaitForChild("DrivingLab")
local data={}
for i=1,3 do for _,g in ipairs(require(pack:WaitForChild("MeshData"..i))) do data[g.name]=g end end
local found={}
for _,k in ipairs(keys) do
    local p=root:FindFirstChild(k,true)
    assert(p and p:IsA("MeshPart"),"Missing MeshPart: "..k)
    local g=data[k]
    local s=g.size
    local v=Vector3.new(s[1],s[2],s[3])
    local ratio=p.Size/v
    assert(math.max(ratio.X,ratio.Y,ratio.Z)/math.min(ratio.X,ratio.Y,ratio.Z)<1.10,"Axes or scale mismatch: "..k)
    found[k]=p
end
local folder=Instance.new("Folder"); folder.Name="FormulaMeshTemplates"
for _,k in ipairs(keys) do local p=found[k]:Clone();p.Name=k;p.Anchored=true;p.CanCollide=false;p.Parent=folder end
local storage=game:GetService("ReplicatedStorage")
assert(not storage:FindFirstChild(folder.Name),"Remove old FormulaMeshTemplates before reinstalling.")
folder.Parent=storage
print("Formula21: 12 MeshPart templates installed")
