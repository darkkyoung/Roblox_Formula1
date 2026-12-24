"""Build the standalone Studio place from source. Python 3 and Lua 5.3 / texlua."""
import itertools
from pathlib import Path
from shutil import which
import subprocess
import tempfile
import xml.etree.ElementTree as ET
import zipfile

OUT = Path('dist')
NAME = "Formula-BreakwaterGP-v2.0.0-rc1"
OUT.mkdir(exist_ok=True)
lua = which('texlua') or which('lua5.3') or 'lua'
subprocess.run([lua, 'tests/bench.lua'], check=True)
subprocess.run([lua, 'tests/handling.lua'], check=True)
subprocess.run([lua, 'tests/race.lua'], check=True)
subprocess.run([lua, 'tests/line.lua'], check=True)
subprocess.run([lua, 'tests/telemetry.lua'], check=True)
subprocess.run([lua, 'tests/contacts.lua'], check=True)
for suite in ('weekend','server','audio'):
    subprocess.run([lua, f'tests/{suite}.lua'], check=True)
# Replay against the preserved release rather than a second copy of its speed math.
baseline = ET.parse(OUT/'Formula-BreakwaterGP-v1.6.1.rbxlx')
with tempfile.TemporaryDirectory() as directory:
    source = Path(directory)/'Dynamics-v1.6.1.lua'
    module = next(m for m in baseline.iter('Item') if m.findtext('Properties/string') == 'Dynamics')
    source.write_text(module.findtext('Properties/ProtectedString'), encoding='utf-8')
    subprocess.run([lua, 'tests/speed_parity.lua', str(source)], check=True)
    baseline = ET.parse(OUT/'Formula-BreakwaterGP-v1.6.0.rbxlx')
    race = Path(directory)/'Race-v1.6.0.lua'
    module = next(m for m in baseline.iter('Item') if m.findtext('Properties/string') == 'Race')
    race.write_text(module.findtext('Properties/ProtectedString'), encoding='utf-8')
    subprocess.run([lua, 'tests/field.lua', str(race)], check=True)
root = ET.Element('roblox', version='4', attrib={'xmlns:xmime':'http://www.w3.org/2005/05/xmlmime',
    'xmlns:xsi':'http://www.w3.org/2001/XMLSchema-instance'})
for tag in ('null','nil'):
    ET.SubElement(root,'External').text = tag
ids = itertools.count(1)


def prop(item,kind,name,value=None):
    p = ET.SubElement(item.find('Properties'),kind,name=name)
    if value is not None:
        p.text = str(value)
    return p


def add(parent,cls,name=None):
    node=ET.SubElement(parent,'Item',{'class':cls,'referent':'RBX%032X'%next(ids)})
    ET.SubElement(node,'Properties')
    prop(node,'string','Name',name or cls)
    return node


def vector(obj,kind,name,names,values):
    field=prop(obj,kind,name)
    for k,v in zip(names,values):
        ET.SubElement(field,k).text='%.7g'%v


def transform(obj,raw):
    vec=raw[3:6]+[raw[6+i+3*j] for i in range(3) for j in range(3)]
    vector(obj,'CoordinateFrame','CFrame',['X','Y','Z']+['R%d%d'%(i,j) for i in range(3) for j in range(3)],vec)


world=add(root,'Workspace')
prop(world,'float','Gravity',9.81/.28)
prop(world,'bool','StreamingEnabled','false')
camera=add(world,'Camera')
prop(world,'Ref','CurrentCamera',camera.get('referent'))
prop(camera,'float','FieldOfView',45)
materials={'SmoothPlastic':272,'Neon':288,'Slate':800,'Concrete':816,'Metal':1088,
           'Grass':1280,'Sand':1296,'Asphalt':1376,'Rubber':2311}
def emit_part(parent,name,col,shape,v,fields):
    alpha,material,casts,shine,face,caption=fields
    p=add(parent,'WedgePart' if shape=='Wedge' else 'Part',name)
    prop(p,'bool','Anchored','true')
    prop(p,'bool','CanCollide','false')
    prop(p,'bool','CanTouch','false')
    prop(p,'bool','CanQuery','false')
    if shape!='Wedge':
        prop(p,'token','shape',{'Block':1,'Ball':0,'Cylinder':2}[shape])
    prop(p,'token','Material',materials[material])
    prop(p,'bool','CastShadow','true' if casts=='1' else 'false')
    if float(alpha)>0: prop(p,'float','Transparency',alpha)
    if float(shine)>0: prop(p,'float','Reflectance',shine)
    prop(p,'Color3uint8','Color3uint8',int(col,16)|0xff000000)
    prop(p,'token','TopSurface',0)
    prop(p,'token','BottomSurface',0)
    vector(p,'Vector3','size','XYZ',v[:3])
    transform(p,v)
    if face!='-':
        gui=add(p,'SurfaceGui','TrackSign')
        prop(gui,'token','Face',2)
        prop(gui,'float','LightInfluence',0.22)
        vector(gui,'Vector2','CanvasSize','XY',[640,640*v[1]/v[0]])
        label=add(gui,'TextLabel','Legend')
        vector(label,'UDim2','Size',['XS','XO','YS','YO'],[1,0,1,0])
        prop(label,'float','BackgroundTransparency',1)
        prop(label,'bool','TextScaled','true')
        prop(label,'string','Text',caption)
        vector(label,'Color3','TextColor3','RGB',[int(face[j:j+2],16)/255 for j in (0,2,4)])


preview=add(world,'Folder','StudioPreview')
# Frozen starting grid for the editor. Play replaces this with the entire course and physical rig.
with tempfile.TemporaryDirectory() as directory:
    table=Path(directory)/'scene.txt'
    subprocess.run([lua,'tests/scene.lua',str(table)],check=True)
    for line in table.read_text(encoding="utf-8").splitlines():
        values=line.split(maxsplit=23)
        name,col,shape=values[:3]
        v=list(map(float,values[3:18]))
        if shape=='Camera':
            transform(camera,v)
            continue
        # Keep one complete player car and the buildings seen from the grid.
        # The five rival cars are spawned by the session director at runtime.
        if name in {"Strut","Tyre","Bodywork","Spoke","Marker"} and v[3]>14:
            continue
        if not (-210<v[3]<79 and abs(v[5])<110) and name!='Grass':
            continue
        if name in {"Detail","Port","Crowd","Mechanic","Tier","Mesh","Seats","PitPaint","Sign","Bay","Glazing"}:
            continue
        emit_part(preview,name,col,shape,v,values[18:])
    # Generate six editable Roblox models directly from their client geometry.
    # Keep the body and each wheel in their own independent submodels.
    subprocess.run([lua,'tests/scene.lua',str(table),'cars'],check=True)
    cars={}
    for line in table.read_text(encoding='utf-8').splitlines():
        values=line.split(maxsplit=23)
        key,col,shape=values[:3]
        if shape=='Camera':
            continue
        team,section,name=key.split('/')
        if team not in cars:
            tree=ET.Element('roblox',attrib=root.attrib)
            for tag in ('null','nil'):
                ET.SubElement(tree,'External').text=tag
            main=add(tree,'Model',team)
            cars[team]=(tree,main,{})
        tree,main,sections=cars[team]
        if section not in sections:
            sections[section]=add(main,'Model',section)
        v=list(map(float,values[3:18]))
        emit_part(sections[section],name,col,shape,v,values[18:])
    assert len(cars)==6
    models={}
    for team,(tree,main,sections) in sorted(cars.items()):
        assert set(sections)=={'Body','Front_L','Front_R','Rear_L','Rear_R'}
        data=ET.tostring(tree,encoding='utf-8',xml_declaration=True)
        copy=ET.fromstring(data)
        assert len(copy.findall(".//Item[@class='WedgePart']"))>=20
        assert len(copy.findall(".//Item[@class='SurfaceGui']"))==4
        assert len(copy.findall(".//Item[@class='Part']"))>=130
        assert len(copy.findall(".//Item[@class='Script']"))==0
        for part in copy.iter('Item'):
            if part.get('class') in {'Part','WedgePart'}:
                assert part.findtext("Properties/bool[@name='Anchored']")=='true'
                assert part.findtext("Properties/bool[@name='CanCollide']")=='false'
        models[team+'.rbxmx']=data
    print('PASS | six editable, script-free cars:', ', '.join(models))
rep=add(root,'ReplicatedStorage')
mod=add(rep,'Folder','DrivingLab')
server=add(root,'ServerScriptService')
starter=add(add(root,'StarterPlayer'),'StarterPlayerScripts')
for path in sorted(Path('src').glob('*.lua')):
    cls,parent=('Script',server) if path.stem.endswith('.server') else (
        ('LocalScript',starter) if path.stem.endswith('.client') else ('ModuleScript',mod))
    assert path.stat().st_size < 200_000
    script=add(parent,cls,path.name.split('.')[0])
    prop(script,'ProtectedString','Source',path.read_text(encoding='utf-8'))
    if cls!='ModuleScript': prop(script,'bool','Disabled','false')
place=OUT/(NAME+'.rbxlx')
ET.ElementTree(root).write(place,encoding='utf-8',xml_declaration=True)
parsed=ET.parse(place)
for path in Path('src').glob('*.lua'):
    items=[item for item in parsed.iter('Item') if item.get('class') in {'ModuleScript','LocalScript','Script'}
           and item.find('Properties/string').text==path.name.split('.')[0]]
    assert len(items)==1 and items[0].find('Properties/ProtectedString').text==path.read_text(encoding='utf-8')
assert len({x.get('referent') for x in parsed.iter('Item')})==len(list(parsed.iter('Item')))
assert len(list(parsed.findall(".//Item[@class='Part']")))>110
assert len(parsed.findall(".//Item[@class='WedgePart']"))>=20
guide=Path('docs/14_BREAKWATER_V20.md')
def archive(filename,entries):
    with zipfile.ZipFile(filename,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
        for name,data in entries.items():
            info=zipfile.ZipInfo(name,date_time=(2026,12,24,0,0,0))
            info.compress_type=zipfile.ZIP_DEFLATED
            z.writestr(info,data)
    with zipfile.ZipFile(filename) as z:
        assert z.testzip() is None and len(z.namelist())==len(entries)
        for name,data in entries.items():
            assert z.read(name)==data
    print('PASS |',filename,filename.stat().st_size,'bytes')
print('PASS |',place,place.stat().st_size,'bytes')
archive(OUT/'Breakwater-Cars-v2.0.0-rc1.zip',models)
archive(OUT/(NAME+'.zip'),{place.name:place.read_bytes(),guide.name:guide.read_bytes(),
        **{str(p):p.read_bytes() for p in Path("audio").glob("*.ogg")},
        **{str(p):p.read_bytes() for p in (Path("tools/audio_ids.json"),Path("tools/bind_audio.py"))},
        **{'Cars/' +name:data for name,data in models.items()}})
