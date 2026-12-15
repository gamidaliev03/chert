"""The last family breakfast on Sadovaya, original table prop for Godot.

Rebuild with blender -b --factory-startup -P game/world/source/make_olivier.py.
Models use metres, Y up and +Z facing the dining chair. Colour values are
linear vertex attributes, with hand-painted contact shade in the enamel.
"""
import math
from math import sin, cos, pi, tau, sqrt
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector, Matrix

ROOT = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
rng = Random(247)
X, Y, Z = Vector((1., 0., 0.)), Vector((0., 1., 0.)), Vector((0., 0., 1.))
CENTER = Vector((-.062, 0., -.102))
CHINA = 'fff1d3'
BLUE = '233a50'
RUSSET = 'd84223'
SPICE = 'ffb52f'
LEAF = '348255'
SILVER = 'e3e2dd'


def rgb(hexcode, level=1.0):
    return tuple(min(1., (int(hexcode[i:i+2], 16)/255.) * level) for i in (0, 2, 4)) + (1.,)


class Part:
    def __init__(self):
        self.vertices, self.colors, self.faces, self.shading = [], [], [], []

    def point(self, pos, dye, amount=1.0):
        index = len(self.vertices)
        self.vertices.append((pos[0], -pos[2], pos[1]))
        self.colors.append(rgb(dye, amount))
        return index

    def face(self, ids, smooth=True):
        self.faces.append(tuple(ids))
        self.shading.append(smooth)

    def strip(self, lower, upper, smooth=True):
        for i in range(len(lower)):
            k = (i+1) % len(lower)
            self.face((lower[i], lower[k], upper[k], upper[i]), smooth)

    def save(self, name, roughness, metal):
        geo = bpy.data.meshes.new(name)
        geo.from_pydata(self.vertices, [], self.faces)
        geo.update()
        for face, flag in zip(geo.polygons, self.shading):
            face.use_smooth = flag
        paint = geo.color_attributes.new(name='Glaze', type='FLOAT_COLOR', domain='POINT')
        for sample, color in zip(paint.data, self.colors):
            sample.color = color
        material = bpy.data.materials.new(name)
        material.use_nodes = True
        shader = material.node_tree.nodes.get('Principled BSDF')
        shader.inputs['Roughness'].default_value = roughness
        shader.inputs['Metallic'].default_value = metal
        colors = material.node_tree.nodes.new('ShaderNodeVertexColor')
        colors.layer_name = 'Glaze'
        material.node_tree.links.new(colors.outputs['Color'], shader.inputs['Base Color'])
        geo.materials.append(material)
        obj = bpy.data.objects.new(name, geo)
        bpy.context.collection.objects.link(obj)
        print(name, len(self.vertices), 'vertices,', sum(len(f)-2 for f in self.faces), 'triangles')


clay, paint, vegetables, steel, pastry, tea = (Part() for _ in range(6))


def lathe(part, at, profile, dye, n=48, gap=False):
    last = []
    for row in profile:
        radius, y = row[:2]
        tone = row[2] if len(row)>2 else 1.
        ring = [part.point(at + Vector((sin(i*tau/n)*radius, y, cos(i*tau/n)*radius)), dye, tone)
                for i in range(n)]
        if last:
            part.strip(last, ring)
        elif not gap:
            part.face(reversed(ring), False)
        last = ring
    if not gap:
        part.face(last, False)


def pipe(part, path, radius, dye, n=8, closed=False, width=1., normal=None):
    first = None
    for i, p in enumerate(path):
        following = path[(i+1) % len(path)] if closed else path[min(i+1, len(path)-1)]
        before = path[i-1] if closed else path[max(0, i-1)]
        direction = (following-before).normalized()
        if normal is None:
            normal = X if abs(direction.x)<.86 else Z
        side = direction.cross(normal).normalized()
        normal = side.cross(direction).normalized()
        r = radius[i] if isinstance(radius, list) else radius
        ring = []
        for j in range(n):
            angle = tau*j/n
            d = normal*cos(angle)*width + side*sin(angle)
            ring.append(part.point(p+d*r, dye, .92+.08*d.y))
        if first is not None:
            part.strip(last, ring)
        else:
            first = ring
            if not closed:
                part.face(reversed(ring), False)
        last = ring
    if closed:
        part.strip(last, first)
    else:
        part.face(last, False)


def hoop(part, at, radius, thick, dye, n=48, sides=6, squash=1., tilt=0.):
    path = [at+Vector((sin(i*tau/n)*radius, sin(i*tau/n)*tilt, cos(i*tau/n)*radius*squash)) for i in range(n)]
    pipe(part, path, thick, dye, sides, True, normal=Y)


def radial(angle):
    return Vector((sin(angle), .0, cos(angle)))


def petal(at, rotation, w, h, dye, z=.0, size=.22):
    # A flat hand-painted motif following the curvature of the enamel.
    def dot(q, k, level):
        u, v = at[0] + q*cos(rotation)-k*sin(rotation), at[1]+q*sin(rotation)+k*cos(rotation)
        return paint.point(CENTER+radial(u/size)*(.2196+z+v*.009)+Y*v, dye, level)
    c = dot(.0,.0,.98)
    ring = [dot(sin(i*tau/10)*w,cos(i*tau/10)*h, .95+.08*sin(i*1.74)) for i in range(10)]
    for i in range(10):
        paint.face([c,ring[i],ring[i-1]],False)


# Foot, rolled edge and two-tone navy lines. A little darkening underneath
# and on the inner wall keep the pot grounded in the morning backlight.
lathe(clay, CENTER, [(.133,.001,.43),(.175,.001,.47),(.196,.006,.68),(.212,.017,.82),
     (.218,.033,.93),(.219,.065,.98),(.220,.151,1.),(.221,.177,.97),(.220,.187,.92),
     (.217,.193,.86),(.214,.192,.83),(.211,.178,.74),(.208,.133,.61)], CHINA,64)
hoop(clay,CENTER+Y*.005,.177,.0047,BLUE,56)
hoop(clay,CENTER+Y*.191,.219,.0066,BLUE,64,8)
hoop(clay,CENTER+Y*.172,.221,.0021,RUSSET,64)
hoop(clay,CENTER+Y*.045,.219,.0018,BLUE,64)
for turn in [-.102,.586]:
    for side in [-1,1]:
        for i in range(3):
            u = turn+side*(.067+.020*i)
            petal((u,.098+.016*(i%2)), side*(-1.03 if i%2==0 else .52), .0058,.0129,
                  '579242' if i==0 else LEAF)
        petal((turn+side*.082,.078),side*1.29,.0054,.0127,LEAF)
        petal((turn+side*.057,.132),side*.4,.004,.0085,LEAF)
        petal((turn+side*.074,.132),.0,.0046,.0044,SPICE)
    for u,v,r in [(turn,.108,.035),(turn-.046,.089,.018),(turn+.042,.089,.019)]:
        for i in range(7):
            a=tau*i/7+.25
            petal((u-r*.54*sin(a),v+r*.54*cos(a)),a,r*.291,r*.545,
                  'eb5926' if i%2 else RUSSET,.0005)
        petal((u,v),.0,r*.337,r*.337,SPICE,.0011)
        petal((u,v),.0,r*.158,r*.158,'793e23',.0015)
for side in [-1,1]:
    curve = []
    for i in range(15):
        a = pi*i/14.
        curve.append(CENTER+Vector((side*(.201+.087*sin(a)**.65),.136+.024*sin(a),.070*cos(a))))
    pipe(clay,curve,.0127,BLUE,10)
    for end in [-.07,.07]:
        p = CENTER+Vector((side*.197,.135,end))
        pipe(clay,[p,p+X*(side*.017)],.0254,CHINA,12)
    pipe(clay,curve[3:12],.0136,CHINA,10)


# A low mound of dressed potatoes, ham, carrot, cucumber, peas and chopped egg.
def mound(x,z):
    r = math.hypot(x,z)
    return .184+.046*(1.-(r/.211)**2)+.0021*sin(x*124+z*78)+.0016*sin(x*157-z*136)


for i in range(14):
    radius=.211*(1.-i/14.)
    row=[]
    for j in range(48):
        offset=radial(tau*j/48.+i*.021)*radius
        y=mound(offset.x,offset.z)
        row.append(vegetables.point(CENTER+offset+Y*y,'e4cc8c',(.77+.17*i/14.)*rng.uniform(.86,1.08)))
    if i:
        vegetables.strip(previous,row)
    previous=row
vegetables.face(previous)


def diced(pos,dye,radius,pea=False):
    rot=Matrix.Rotation(rng.uniform(-.72,.72),3,'X') @ Matrix.Rotation(rng.uniform(-.58,.58),3,'Z')
    phase=rng.uniform(.0,tau)
    if pea:
        rings=[(-.76,.62),(-.13,1.),(.63,.76),(.94,.31)]
        steps=6
    else:
        rings=[(-.83,.89),(.50,1.),(.79,.815)]
        steps=8
    b=rng.uniform(.74,1.12) if not pea else 1.
    t=rng.uniform(.86,1.12)
    for y,r in rings:
        row=[]
        for j in range(steps):
            if pea:
                a=phase+tau*j/steps
            else:
                a=phase+pi*.5*(j//2)+(.598 if j%2==0 else .973)
            coord=Vector((sin(a)*r,y*t,cos(a)*r*b))*radius
            rot_coord=rot@coord
            tone=(.83+.191*rot_coord.y/radius)*rng.uniform(.957,1.033)
            row.append(vegetables.point(pos+rot_coord,dye,tone))
        if y>-.7:
            vegetables.strip(previous,row,pea)
        previous=row
    vegetables.face(previous,pea)


for ring in range(11):
    count = max(1, round(tau*ring))
    for j in range(count):
        a=tau*(j+rng.uniform(-.23,.23))/count+ring*.37
        r=(ring+rng.uniform(-.16,.16))*.01968
        offset=radial(a)*r
        y=mound(offset.x,offset.z)+rng.uniform(-.003,.0013)
        p=CENTER+offset+Y*y
        if (offset-Vector((.079,.0,-.019))).length<.033:
            continue
        n=rng.random()
        tone = rng.choice(['fa9834','f67c1f','f79225']) if n<.18 else (
            rng.choice(['969c39','4b884e','80a645']) if n<.31 else
            rng.choice(['ef9c85','ebaf9d','dc8d7e']) if n<.49 else
            rng.choice(['fff2c4','f8d889','ffe09b','fbf1cc','eeeecc']))
        pea = n>.78
        if pea: tone = rng.choice(['57a848','6da238','529333','87b544'])
        radius=rng.uniform(.0067,.0097) if pea else rng.uniform(.0109,.0143)
        diced(p,tone,radius,pea)
for j in range(93):
    u = radial(rng.uniform(.0,tau))*sqrt(rng.random())*.202
    p = CENTER+u+Y*(mound(u.x,u.z)+.0102)
    angle=rng.uniform(.0,tau)
    t=radial(angle)
    half=rng.uniform(.003,.007)
    side=t.cross(Y)*.0014
    vegetables.face([vegetables.point(q,'458749',rng.uniform(.78,1.03)) for q in
                    [p+side-t*half,p-side-t*half,p-side+t*half,p+side+t*half]],False)


# Hollow spoon bowl half buried, tapered embossed handle above the rim.
root = CENTER+Vector((.079,.224,-.028))
up = Vector((.72,.68,-.28)).normalized()
face = Vector((-.4,.8,.61)).normalized()
right = up.cross(face).normalized()
face = right.cross(up).normalized()
for side in [-1.,1.]:
    for r in [.09,.27,.56,.78,.94,1.]:
        layer=[]
        for i in range(20):
            a=i*tau/20
            pos = root + right*(sin(a)*r*.038*(1.-.19*cos(a))) + up*(cos(a)*r*.058)
            pos += face*(.017*r*r+side*.0011)
            layer.append(steel.point(pos,SILVER,.79+.18*r))
        if r>.1:
            if side>0.: steel.strip(layer,prior)
            else: steel.strip(prior,layer)
        else:
            steel.face(layer if side<0. else reversed(layer))
        prior=layer
positions=[.047,.055,.068,.092,.127,.166,.195,.224,.246,.258,.264,.267]
sizes=[.013,.009,.007,.0068,.0084,.0102,.012,.0141,.016,.0148,.009,.0038]
handle=[]
for distance in positions:
    handle.append(root+up*distance+face*(.013+.008*sin(distance*21.)+.008*distance))
pipe(steel,handle,[v*.28 for v in sizes],SILVER,12,width=3.57,normal=right)
for side in [-1.,1.]:
    piping = [p + right*side*w*.72 + face*w*.24 for p,w in zip(handle,sizes)]
    pipe(steel,piping,.0012,'fff7d8',5)

# A saucer of vanilla sushki, glazed brown and speckled with poppy seed.
plate = Vector((-.159,.0,.263))
lathe(clay,plate,[(.052,.001,.48),(.084,.007,.72),(.121,.021,.97),(.128,.027,1.),
                  (.122,.031,1.),(.09,.018,.89),(.047,.014,.76)],CHINA,40)
hoop(clay,plate+Y*.028,.126,.003,BLUE,40)
hoop(clay,plate+Y*.022,.098,.0015,RUSSET,40)
for x,y,z,a in [(-.046,.036,-.011,.005),(.045,.035,.0,-.008),(.0,.073,.013,.007)]:
    p=plate+Vector((x,y,z))
    hoop(pastry,p,.041,.0153,'ce7a30',24,8,.87,a)
    for j in range(12):
        angle=rng.uniform(.0,tau)
        d=radial(angle)
        q=p+Vector((.04*d.x,.015+d.x*a,.035*d.z))
        pipe(pastry,[q,q+d*.0031],.00116,'f5bb68' if j%4 else '553932',4)

# Tea in the brass holder. Reflected window strips break up the amber.
glass=Vector((.248,.0,.245))
lathe(steel,glass,[(.053,.002,.71),(.056,.004,.9),(.056,.01,1.),
                   (.042,.015,.83),(.042,.068,.97),(.044,.072,1.),(.044,.076,1.)],'d1a760',36)
lathe(tea,glass,[(.038,.073,.67),(.041,.083,.89),(.043,.14,1.),
                 (.042,.144,1.),(.039,.141,.83)],'ae4c12',36)
lathe(tea,glass+Y*.142,[(.04,.0,.96),(.04,.001,.79)],'571f0e',36)
hoop(steel,glass+Y*.145,.0422,.0024,'fff2d5',36)
hoop(steel,glass+Y*.069,.044,.0022,'fde5a9',36)
hoop(steel,glass+Y*.016,.044,.0024,'fde5a9',36)
for i in range(15):
    angle=tau*i/15.
    path = [glass+radial(angle+.185*sin(tau*j/8.))*.0428+Y*(.043+.023*cos(tau*j/8.)) for j in range(8)]
    pipe(steel,path,.0019,'ffe5a2',4,True)
pipe(steel, [glass+Vector((.037+.035*sin(pi*i/12),.059+.041*cos(pi*i/12),.0))
            for i in range(13)],.0044,'e9bc6b',8)
pipe(steel,[glass+Y*.134,glass+Vector((.024,.211,.0))],.0022,SILVER,8)

# A few garden flowers in the blue pottery bottle, tucked past the keys.
vase=Vector((-.623,.0,-.323))
lathe(clay,vase,[(.048,.001,.54),(.063,.011,.77),(.069,.053,.88),
      (.064,.102,1.),(.041,.124,.97),(.032,.147,.96),(.032,.178,1.),
      (.037,.185,1.),(.033,.189,.79),(.028,.181,.72),(.026,.162,.46)],'327881',32)
hoop(clay,vase+Y*.182,.036,.0034,SPICE,32)
hoop(clay,vase+Y*.037,.0688,.0046,CHINA,32)
hoop(clay,vase+Y*.101,.0644,.003,CHINA,32)


def leaf(at,kernel,direction,radius,bend,dye):
    # Cupped and creased surface. The fold catches the light at the window.
    center=at+direction*.52
    side=direction.cross(kernel).normalized()*radius
    end=at+direction+kernel*bend
    left=center+side+kernel*(bend+.16*radius)
    right=center-side+kernel*(bend+.16*radius)
    mid=center-kernel*(.28*radius)
    spots=[at,left,end,right,mid]
    inds=[paint.point(p,dye,l) for p,l in zip(spots,[.69,.97,1.03,.89,.84])]
    for i in range(4):
        paint.face([inds[i],inds[(i+1)%4],inds[4]],False)
        paint.face([inds[(i+1)%4],inds[i],inds[4]],False)


for i in range(10):
    phase=2.38*i-.57
    reach = .088 if i<7 else .036
    head=vase+radial(phase)*reach+Y*(.307+.036*(i%3)+(.018 if i>=7 else .0))
    stem=vase+radial(phase)*.016+Y*.18
    joint=stem.lerp(head,.47)-radial(phase)*.018
    pipe(paint,[stem,joint,head],.0029,'3f7737',5)
    leaf(joint,Y,radial(phase+.87)*.079,.016,.009,'2d7251' if i%2 else '7ba037')
    leaf(stem.lerp(joint,.62),Y,radial(phase-.13)*.057,.014,-.008,LEAF)
    front=(radial(phase)*.71+Y*.6+Z*.37).normalized()
    side=X.cross(front).normalized()
    other=front.cross(side)
    dye=['fff2ce','fff8df','ffa825','eb572f','ffefd3'][i%5]
    for j in range(10):
        a=tau*j/10
        leaf(head,front,(side*sin(a)+other*cos(a))*rng.uniform(.029,.041),.0093,.0047,dye)
    pipe(paint,[head-front*.003,head+front*.007],.009,'f4ae33',8)

# Fork beside a folded napkin at the unoccupied place.
p=Vector((.546,.012,.411))
shaft=Vector((.526,.0,-.85))
cross=Vector((.85,.0,.526))
pipe(steel,[p,p+shaft*.004,p+shaft*.024,p+shaft*.125,p+shaft*.146],
     [.0026,.0033,.003,.0019,.0039],SILVER,8,width=3.,normal=cross)
for i in range(4):
    a=p+shaft*.146+cross*((i-1.5)*.0062)
    pipe(steel,[a,a+shaft*.016,a+shaft*.049+Y*.007],[.0024,.0015,.00069],SILVER,5)

clay.save('Porcelain',.25,.09)
paint.save('FieldFlowers',.33,.02)
vegetables.save('Olivier',.46,.0)
steel.save('Silverplate',.21,.56)
pastry.save('VanillaRings',.65,.0)
tea.save('BlackTea',.24,.0)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'source'/'olivier.blend'), compress=True)
bpy.ops.export_scene.gltf(filepath=str(ROOT/'models'/'olivier.glb'),export_format='GLB',
                          export_yup=True,export_animations=False,
                          export_cameras=False,export_lights=False)

