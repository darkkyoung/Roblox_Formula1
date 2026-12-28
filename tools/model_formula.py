"""Original open-wheel car: sculpted section lofts, aero foils, lathed tyres.
Run blender -b -t 4 --python tools/model_formula.py from repository root."""
import bpy, math, bmesh, os
from mathutils import Vector
from collections import defaultdict
from pathlib import Path
P=Path.cwd(); (P/'assets').mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
G=defaultdict(lambda: [[],[]])
colors={'Paint':(.84,.048,.009),'Trim':(.12,.018,.025),'Accent':(.94,.88,.71),'Carbon':(.009,.013,.019),'Alloy':(.28,.33,.39),'Visor':(.018,.09,.14),'Helmet':(.90,.85,.74),'Light':(.65,.012,.008),'TireF':(.006,.007,.010),'TireR':(.006,.007,.010),'RimF':(.083,.096,.118),'RimR':(.083,.096,.118)}
def add(g,v,f):
    a,b=G[g]; n=len(a); a.extend(v); b.extend(tuple(n+i for i in face) for face in f)
def rings(g,rr,cap=True):
    n=len(rr[0]); m=len(rr)
    f=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m-1) for i in range(n)]
    if cap:f += [tuple(range(n-1,-1,-1)),tuple((m-1)*n+i for i in range(n))]
    add(g,[p for r in rr for p in r],f)
def loft(g,stations,n=16,power=.8):
    # station: longitudinal z, lateral center, lower, upper, half-width
    rr=[]
    for z,x,lo,hi,w in stations:
        rr.append([(x+w*math.copysign(abs(math.cos(a))**power,math.cos(a)),(lo+hi)/2+(hi-lo)/2*math.copysign(abs(math.sin(a))**power,math.sin(a)),z) for a in [i*math.tau/n for i in range(n)]])
    rings(g,rr)
def tube(g,pts,r=.027,n=8):
    rr=[]
    for i,p in enumerate(pts):
        p=Vector(p); t=(Vector(pts[min(len(pts)-1,i+1)])-Vector(pts[max(0,i-1)])).normalized()
        u=t.cross(Vector((0,1,0)))
        if u.length<.01:u=t.cross(Vector((1,0,0)))
        u.normalize(); v=t.cross(u)
        rr.append([tuple(p+r*(u*math.cos(a)+v*math.sin(a))) for a in [i*math.tau/n for i in range(n)]])
    rings(g,rr)
def foil(g,stations,n=12):
    # cross sections along wingspan: x, y, z, chord, thickness, rake
    rr=[]
    for x,y,z,c,h,rake in stations:
        row=[]
        for i in range(n):
            a=i*math.tau/n; t=math.cos(a)*.5
            row.append((x,y+h*.5*math.sin(a)+c*t*rake+.023*(1-4*t*t),z+c*t))
        rr.append(row)
    rings(g,rr)
def oval(g,p,rx,ry,rz):
    x,y,z=p
    loft(g,[(z+rz*math.cos(a),x,y-ry*max(.025,math.sin(a)),y+ry*max(.025,math.sin(a)),rx*max(.025,math.sin(a))) for a in [math.pi*(1-i/8) for i in range(9)]],16,1)
def plate(g,x,yz,t=.035):
    n=len(yz); v=[(x-d*t/2,y,z) for d in (1,-1) for y,z in yz]
    add(g,v,[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)])
loft('Paint',[(-2.74,0,.18,.29,.075),(-2.62,0,.18,.34,.104),(-2.25,0,.20,.38,.12),(-1.76,0,.22,.46,.175),(-1.19,0,.22,.55,.253),(-.83,0,.22,.61,.322),(-.38,0,.22,.63,.345),(.15,0,.22,.64,.35),(.63,0,.22,.60,.29),(1.22,0,.22,.51,.23),(1.87,0,.24,.38,.13),(2.04,0,.25,.33,.075)],24)
loft('Accent',[(-2.65,0,.321,.344,.031),(-2.25,0,.365,.385,.04),(-1.76,0,.443,.465,.057),(-1.19,0,.534,.555,.075),(-.84,0,.59,.615,.085)],10)
loft('Carbon',[(-1.43,0,.086,.135,.39),(-1.00,0,.075,.147,.83),(-.58,0,.075,.147,.91),(.53,0,.075,.147,.92),(1.12,0,.075,.155,.87),(1.66,0,.10,.23,.50),(2.05,0,.19,.24,.39)],20,.25)
for s in (-1,1):
    loft('Paint',[(-.88,s*.54,.32,.53,.24),(-.73,s*.56,.24,.61,.32),(-.30,s*.57,.20,.63,.327),(.10,s*.55,.17,.62,.336),(.40,s*.52,.16,.59,.318),(.69,s*.465,.155,.506,.269),(.95,s*.393,.17,.416,.203),(1.26,s*.316,.19,.35,.105)],20,.53)
    loft('Trim',[(-.77,s*.56,.235,.34,.25),(-.2,s*.58,.162,.30,.29),(.43,s*.53,.155,.29,.26),(1.13,s*.39,.19,.29,.12)],16,.6)
    oval('Carbon',(s*.55,.427,-.884),.228,.095,.034)
    tube('Accent',[(s*.84,.49,-.66),(s*.878,.49,-.35),(s*.879,.435,.18),(s*.78,.355,.68),(s*.57,.286,1.10)],.018,8)
    tube('Carbon',[(s*.31,.55,-.68),(s*.55,.655,-.71),(s*.65,.655,-.71)],.02)
    oval('Paint',(s*.69,.666,-.71),.118,.045,.06)
    for z in (-1.815,1.485):
      for y in (.235,.43):
        for o in (-.30,.30): tube('Carbon',[(s*.20,y,z+o),(s*.79,.35,z)],.024)
      tube('Alloy',[(s*.22,.49,z+.14),(s*.76,.25,z)],.017)
    plate('Paint',s*.965,[(.10,-2.83),(.12,-2.31),(.22,-2.31),(.33,-2.44),(.30,-2.68),(.17,-2.84)],.06)
    plate('Carbon',s*.68,[(.66,1.65),(.67,2.13),(.84,2.21),(1.07,2.2),(1.075,1.73),(.91,1.64)],.045)
    tube('Carbon',[(s*.13,.33,1.66),(s*.18,.69,1.85), (s*.18,.84,1.9)],.036)
foil('Carbon',[(x,y,-2.62+abs(x)*.12,.48-abs(x)*.06,.055,-.18) for x,y in [(-.99,.13),(-.75,.11),(-.39,.105),(0,.12),(.39,.105),(.75,.11),(.99,.13)]])
for s in (-1,1):
    foil('Paint',[(s*x,.19+x*.045,-2.45+x*.075,.29,.047,-.34) for x in (.17,.42,.72,.96)])
    foil('Trim',[(s*x,.265+x*.04,-2.36+x*.065,.14,.035,-.42) for x in (.28,.56,.79,.94)])
foil('Carbon',[(x,.66,1.99,.27,.053,-.24) for x in (-.68,-.35,0,.35,.68)])
foil('Carbon',[(x,.89,1.87,.49,.083,-.21) for x in (-.68,-.35,0,.35,.68)])
foil('Carbon',[(x,1.035,2.06,.29,.068,-.31) for x in (-.68,-.35,0,.35,.68)])
foil('Carbon',[(x,1.08,2.174,.066,.023,-.31) for x in (-.68,-.35,0,.35,.68)])
oval('Carbon',(0,.598,-.22),.277,.071,.44)
oval('Helmet',(0,.792,-.24),.177,.173,.177)
oval('Visor',(0,.818,-.363),.152,.061,.066)
tube('Carbon',[(0,.55,-.77),(0,.87,-.67)],.033)
tube('Carbon',[(-.32,.62,.23),(-.33,.79,.11),(-.31,.886,-.17),(-.27,.9,-.49),(-.17,.902,-.637),(0,.90,-.69),(.17,.902,-.637),(.27,.9,-.49),(.31,.886,-.17),(.33,.79,.11),(.32,.62,.23)],.037,12)
loft('Paint',[(.16,0,.57,.70,.24),(.25,0,.55,1.065,.17),(.43,0,.53,1.04,.17),(.78,0,.47,.88,.125),(1.23,0,.40,.67,.095),(1.80,0,.30,.425,.07)],20,.68)
oval('Carbon',(0,.968,.226),.12,.066,.025)
# Ivory spine follows the summit of the intake and engine cover.
loft('Accent',[(.26,0,1.046,1.071,.054),(.43,0,1.017,1.047,.060),(.78,0,.852,.887,.062),(1.23,0,.643,.68,.056),(1.78,0,.395,.445,.037)],12,.55)
for side in (-1,1):
    # Rear diffuser fences and upper wishbone pullrod.
    for x in (.12,.29,.43):
        plate('Carbon',side*x,[(.081,1.54),(.071,2.10),(.228,2.10),(.192,1.65)],.022)
    tube('Carbon',[(side*.19,.31,1.96),(side*.19,.67,2.03),(side*.36,.84,1.97)],.026)
    tube('Alloy',[(side*.15,.42,1.87),(side*.61,.34,1.5)],.019)
    # Contrasting sculpted sidepod shoulder blades and aerodynamic gills.
    loft('Accent',[(.05,side*.72,.597,.616,.033),(.34,side*.712,.55,.575,.045),(.62,side*.63,.48,.51,.034),(.93,side*.52,.376,.402,.014)],8)
    for j in range(5):
        y=.628-j*.005
        tube('Trim',[(side*.375,y,-.25+j*.064),(side*.616,y+.004,-.19+j*.064)],.012,6)
    tube('Carbon',[(side*.39,.19,1.08),(side*.80,.18,.64),(side*.874,.16,-.57)],.022)
# Raised roll camera and orange visor band.
tube('Carbon',[(0,1.025,.33),(0,1.161,.33)],.021)
tube('Carbon',[(-.165,1.165,.33),(.165,1.165,.33)],.028,12)
oval('Paint',(0,.913,-.241),.136,.06,.143)
# Closed trailing lip, with a raised italic P insignia.
plate('Carbon',0,[(.923,2.078),(.938,2.205),(1.026,2.205),(1.052,2.07)],1.338)
def emblem(xys,z):
    n=len(xys)
    add('Accent',[(x,y,z+d) for d in (0,.005) for x,y in xys],
        [tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)])
emblem([(-.09,.941),(-.043,1.023),(-.001,1.023),(-.048,.941)],2.209)
emblem([(-.034,1.023),(.091,1.023),(.074,1.001),(-.04,1.001)],2.209)
emblem([(.091,1.023),(.058,.975),(.018,.975),(.05,1.023)],2.209)
emblem([(-.017,.975),(.058,.975),(.071,.994),(-.006,.994)],2.209)
# White screen-printed lettering, geometry instead of a separate uploaded decal.
strokes = {
 'P':[(0,0,0,5),(0,5,3,5),(3,5,3,2.6),(0,2.6,3,2.6)],
 'H':[(0,0,0,5),(3,0,3,5),(0,2.5,3,2.5)],
 'I':[(1.5,0,1.5,5)],
 'L':[(0,0,0,5),(0,0,3,0)],
 'A':[(0,0,1.5,5),(1.5,5,3,0),(.6,1.8,2.4,1.8)],
 'M':[(0,0,0,5),(0,5,1.5,2),(1.5,2,3,5),(3,5,3,0)],
 'E':[(0,0,0,5),(0,5,3,5),(0,2.5,2.4,2.5),(0,0,3,0)],
 'N':[(0,0,0,5),(0,5,3,0),(3,0,3,5)],
 'T':[(0,5,3,5),(1.5,5,1.5,0)]
}
for side in [-1,1]:
    for j,letter in enumerate("PHILAMENT"):
        for k,(x,y,u,v) in enumerate(strokes[letter]):
            def ink(a,b):
                dx=(j*4.6+a-19.9)*.0074
                z=.368-b*.011-side*dx*.34
                h=.625-(z-.1)*.104+.00035*k
                return (side*.50+dx,h,z)
            angle=math.atan2(v-y,u-x)
            ax,ay=.31*math.cos(angle),.31*math.sin(angle)
            add('Accent',[ink(x-ax+ay,y-ay-ax),ink(u+ax+ay,v+ay-ax),ink(u+ax-ay,v+ay+ax),ink(x-ax-ay,y-ay+ax)],[(0,1,2,3)])
# Matrix rain light housing and fifteen separate lenses.
plate('Carbon',0,[(.19,1.98),(.19,2.114),(.404,2.114),(.404,1.98)],.145)
for x in (-.038,0,.038):
    for i in range(5):
        tube('Light',[(x,.23+.034*i,2.106),(x,.23+.034*i,2.121)],.013,8)
# Formula 23. A relieved exhaust barrel, gearbox fairing and stacked rear plane.
def barrel(g,profile):
    rings(g,[[(r*math.cos(i*math.tau/24),.492+r*math.sin(i*math.tau/24),z) for i in range(24)] for z,r in profile],False)
barrel('Alloy',[(1.62,.077),(1.89,.086),(2.014,.081),(2.023,.076),(2.023,.065),(1.89,.068)])
barrel('Carbon',[(1.89,.068),(1.79,.02),(1.79,.001)])
loft('Trim',[(1.25,0,.27,.511,.196),(1.62,0,.25,.502,.158),(1.9,0,.264,.46,.115)],12,.6)
foil('Trim',[(x,.59+.08*abs(x),1.86,.235,.04,.27) for x in (-.66,-.44,-.23,0,.23,.44,.66)])
# Actuator and fairing, mounted at the centre of the rear wing
loft('Carbon',[(1.48,0,.837,.875,.019),(1.70,0,.875,.938,.047),(1.966,0,.919,1.02,.033)],10)
tube('Alloy',[(0,.936,1.82),(0,1.048,1.98)],.009)
for side in (-1,1):
    # Swept outer endplate, slashes and rain marker
    plate('Paint',side*.707,[(.746,1.72),(.757,2.096),(.842,2.19),(1.072,2.19),(1.072,1.75),(.918,1.69)],.013)
    plate('Accent',side*.717,[(.758,1.79),(.762,1.915),(1.068,2.096),(1.068,1.97)],.006)
    plate('Trim',side*.717,[(.762,1.955),(.766,2.006),(1.068,2.18),(1.068,2.132)],.006)
    plate('Light',side*.681,[(.862,2.21),(.862,2.224),(1.035,2.224),(1.035,2.21)],.018)
    # Tapered two-colour rear stripe, inset above the black lower plane
    for j,g in enumerate(('Paint','Accent')):
        x=side*(.552-.064*j)
        emblem([(x-.026,.942),(x+.026,.942),(x+.072,1.022),(x+.02,1.022)],2.209)
    tube('Paint',[(side*.079,1.096,2.18),(side*.465,1.096,2.18),(side*.674,1.096,2.18)],.011,8)
    # Outer diffuser lip and serrated floor edge
    for j in range(4):
        x=side*(.065+j*.111)
        plate('Carbon',x,[(.123,1.85),(.101,2.126),(.179,2.124),(.202,1.86)],.009)
    tube('Alloy',[(side*.065,.226,2.095),(side*.28,.222,2.095),(side*.42,.211,2.094)],.009)
    for j in range(3):
        x=side*(.66+j*.109)
        plate('Carbon',x,[(.103,-1.12+j*.11),(.122,-.44+j*.08),(.256,-.64+j*.08),(.227,-.94+j*.10)],.014)
    # Under-cut shoulder streak and raised intake surround
    tube('Trim',[(side*.315,.47,-.895),(side*.423,.508,-.90),(side*.55,.53,-.90),(side*.70,.52,-.899),(side*.786,.465,-.893)],.016)
    tube('Accent',[(side*.358,.495,-.90),(side*.54,.549,-.901),(side*.704,.538,-.90)],.009)
    tube('Trim',[(side*.843,.52,-.617),(side*.879,.52,-.357),(side*.883,.463,.179),(side*.781,.38,.676)],.011)
    # Split cascade flaps, nose pylons, rear-view mirror inserts
    foil('Carbon',[(side*x,.312+.055*x,-2.327+.084*x,.088,.024,.53) for x in (.32,.48,.685,.835,.943)],8)
    plate('Carbon',side*.085,[(.123,-2.69),(.147,-2.396),(.235,-2.39),(.22,-2.64)],.028)
    plate('Accent',side*.998,[(.141,-2.789),(.145,-2.623),(.278,-2.454),(.274,-2.606)],.006)
    tube('Visor',[(side*.613,.667,-.663),(side*.756,.667,-.663)],.024,8)
    # Cockpit padding, intake side scoops, extra rear pushrod
    tube('Trim',[(side*.255,.644,-.46),(side*.301,.65,-.23),(side*.262,.65,.061)],.028)
    tube('Carbon',[(side*.112,.862,.24),(side*.132,.864,.454),(side*.108,.796,.721)],.035)
    tube('Alloy',[(side*.19,.417,1.286),(side*.587,.237,1.523)],.014)
    tube('Accent',[(side*.13,1.165,.33),(side*.175,1.165,.33)],.029,10)
# Curved shark-fin insert between intake and tail
plate('Trim',0,[(.575,.70),(.454,1.52),(.59,1.44),(.81,1.14),(.976,.554)],.024)
for s in (-1,1):
    tube('Accent',[(s*.015,.969,.563),(s*.015,.803,1.14),(s*.015,.602,1.415)],.009)
for suffix,w in [('F',.316),('R',.389)]:
    h=w/2; n=48
    def lathe(g,profile):
        rings(g,[[(x,r*math.cos(i*math.tau/n),r*math.sin(i*math.tau/n)) for i in range(n)] for x,r in profile],False)
    lathe('Tire'+suffix,[(-h,.235),(-h-.003,.292),(-h+.018,.327),(-h+.04,.346),(-h+.07,.35),(h-.07,.35),(h-.04,.346),(h-.018,.327),(h+.003,.292),(h,.235),(-h,.235)])
    lathe('Rim'+suffix,[(-h-.004,.236),(-h-.012,.214),(-h+.041,.193),(h-.041,.193),(h+.012,.214),(h+.004,.236),(-h-.004,.236)])
    for s in (-1,1):
        oval('Rim'+suffix,(s*(h-.015),0,0),.035,.075,.075)
        for j in range(7):
            a=j*math.tau/7
            tube('Rim'+suffix,[(s*(h-.008),.046*math.cos(a),.046*math.sin(a)),(s*(h+.007),.196*math.cos(a+.08),.196*math.sin(a+.08))],.019,6)
    # Turned rim lips, inset carbon brake shrouds and chamfered central locknuts
    for s in (-1,1):
        def face(profile):
            lathe('Rim'+suffix,[(s*(h+d),r) for d,r in profile])
        face([(.006,.225),(.014,.222),(.016,.211),(.009,.207)])
        face([(-.052,.19),(-.043,.178),(-.046,.082),(-.054,.075)])
        face([(.012,.063),(.025,.059),(.028,.038),(.021,.033)])
        for j in range(7):
            a=j*math.tau/7
            tube('Rim'+suffix,[(s*(h+.002),.10*math.cos(a+.04),.10*math.sin(a+.04)),(s*(h+.008),.20*math.cos(a-.15),.20*math.sin(a-.15))],.010,5)
# Blender uses x/right, y/forward, z/up. Mesh data uses Roblox local axes, in meters.
def blendervec(p):return (p[0],-p[2],p[1])
mats={}
for k,c in colors.items():
    m=bpy.data.materials.new(k);m.diffuse_color=(*c,1);m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*c,1)
    bs.inputs['Roughness'].default_value=.27 if k in ('Paint','Trim','Accent','Visor') else .63 if k.startswith('Tire') else .4
    bs.inputs['Metallic'].default_value=.68 if k.startswith(('Rim','Alloy')) else .19 if k in ('Paint','Visor') else .02
    if k in ('Paint','Accent','Trim'):
        bs.inputs['Coat Weight'].default_value=.65
        bs.inputs['Coat Roughness'].default_value=.16
    mats[k]=m
groups=[]; meshes=[]
for k,(v,f) in G.items():
    mesh=bpy.data.meshes.new(k);mesh.from_pydata([blendervec(p) for p in v],[],f);mesh.update()
    bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(mesh);bm.free()
    for p in mesh.polygons:p.use_smooth=True
    mesh.update();mesh.calc_loop_triangles()
    # Planar UVs for carbon weave and tire surface grain.
    uv=mesh.uv_layers.new(name="UVMap")
    for loop in mesh.loops:
        u,v,w=mesh.vertices[loop.vertex_index].co
        uv.data[loop.index].uv=(u+v*.34,w+v*.72)
    # Mesh vertices centered on bounding box for MeshPart creation, full millimeter precision.
    pos=[(p.co.x,p.co.z,-p.co.y) for p in mesh.vertices]
    lo=[min(p[i] for p in pos) for i in range(3)];hi=[max(p[i] for p in pos) for i in range(3)]
    ctr=[(a+b)/2 for a,b in zip(lo,hi)];dims=[b-a for a,b in zip(lo,hi)]
    normals=[(p.normal.x,p.normal.z,-p.normal.y) for p in mesh.vertices]
    vertices=[round((p[i]-ctr[i])*1000) for p in pos for i in range(3)]
    norms=[round(v*1000) for p in normals for v in p]
    def valid(tri):
        a,b,c=[Vector(vertices[3*i:3*i+3]) for i in tri.vertices]
        return (b-a).cross(c-a).length_squared>0
    tris=[i+1 for tri in mesh.loop_triangles if valid(tri) for i in tri.vertices]
    def lua(v):return '{'+','.join(f'{x:.6g}' for x in v)+'}'
    groups.append('{name="'+k+'",center='+lua(ctr)+',size='+lua(dims)+',v='+lua(vertices)+',n='+lua(norms)+',t='+lua(tris)+'}')
    obj=bpy.data.objects.new(k,mesh);bpy.context.collection.objects.link(obj);obj.data.materials.append(mats[k]);meshes.append(obj)
    if k.endswith(('F','R')) and k.startswith(('Tire','Rim')):
        z=-1.815 if k.endswith('F') else 1.485
        obj.location=blendervec((-.80,.35,z))
        du=obj.copy();du.data=obj.data;bpy.context.collection.objects.link(du);du.name=k+'_RHS';du.location=blendervec((.80,.35,z))
# Store groups each in bounded-size modules.
chunks=[[],[],[],[]]
for g in sorted(groups,key=len,reverse=True):min(chunks,key=lambda a:sum(map(len,a))).append(g)
for i,v in enumerate(chunks):(P/'src'/f'MeshData{i+1}.lua').write_text('return {\n'+',\n'.join(v)+'\n}\n')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=str(P/'assets/Formula23.fbx'),use_selection=True,apply_unit_scale=True,add_leaf_bones=False,axis_forward='-Z',axis_up='Y')
bpy.ops.wm.save_as_mainfile(filepath=str(P/'assets/Formula23.blend'),compress=True)
# Offline product render, not an in-game screenshot.
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.004));bpy.context.object.name='Studio floor'
mat=bpy.data.materials.new('Ground');mat.diffuse_color=(.045,.054,.065,1);bpy.context.object.data.materials.append(mat)
world=bpy.data.worlds.new('Studio');bpy.context.scene.world=world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.18,.22,.29,1);world.node_tree.nodes['Background'].inputs[1].default_value=.6
def aim(obj,target):obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
for loc,en,size in [((2,3,6),720,5),((-4,-1,3.5),550,4),((1,-4,4),700,3)]:
    bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.data.energy=en;o.data.shape='DISK';o.data.size=size;aim(o,(0,0,.3))
bpy.ops.object.camera_add(location=(6.6,-8.6,3.5));cam=bpy.context.object;aim(cam,(0,0,.38));cam.data.type='ORTHO';cam.data.ortho_scale=6.15
sc=bpy.context.scene;sc.camera=cam;sc.render.engine='CYCLES';sc.cycles.samples=26;sc.cycles.use_denoising=False;sc.render.resolution_x=1200;sc.render.resolution_y=750;sc.render.resolution_percentage=100;sc.render.image_settings.file_format='JPEG';sc.render.filepath=str(P/'docs/Car-v23.jpg');bpy.ops.render.render(write_still=True)

cam.location=(6.2,9.3,3.4);aim(cam,(0,0,.38));sc.render.filepath=str(P/'docs/Car-v23-front.jpg');bpy.ops.render.render(write_still=True)
