"""Six original cars on the Brod sedan platform, Blender 4.5.

Y points to the bonnet here. Geometry, bearing origins and sprung parts
are exported through the glTF Y-up conversion to Godot -Z. Every front
door is a real cut-out with trim, inside panel, mirror, glass and hinge.
Colours are baked into CORNER attributes after modelling to minimise draws.
"""
import math
import sys
from pathlib import Path
import bpy
from mathutils import Vector

SRC = Path(__file__).resolve().parent
sys.path.insert(0, str(SRC))
import build_sedan as base

OUT = base.GAME / "friends"
CARS = [
    # ID, body type, paint, highlight, accent, upholstery, owner
    ("cherry", "rally", "B82924", "EF4A32", "FFE3A0", "682A28", "Санёк"),
    ("plum", "coupe", "82338F", "C854BE", "47E6D4", "482046", "Оля"),
    ("touring", "estate", "007D83", "1AAFAC", "FAAD52", "9A5028", "Рита"),
    ("delivery", "van", "E55117", "FE8D19", "F7D657", "753527", "Тимур"),
    ("taxi", "cab", "F0A71B", "FFCC41", "20242A", "525445", "Костя"),
    ("mint", "compact", "1D8976", "34BFA3", "FFF0BD", "684339", "Лёха"),
]


def axle(parent, name, at=(0.,0.,0.)):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    obj.location = at
    return obj


def surface(parent, name, pts, color, normal=None):
    return base.shape(parent, name, pts, [tuple(range(len(pts)))], [color], outward=normal)


def pipe(parent, pts, r, color):
    return base.wire(parent,"Профиль", pts, r, color)


def finish(root):
    flat = base.material("Color", "FFFFFF", .52, .11)
    flat.use_backface_culling = False
    for ob in root.children_recursive:
        if ob.type != 'MESH' or not ob.data.materials:
            continue
        geo = ob.data
        attrs = geo.color_attributes.new(name="Col", domain='CORNER', type='BYTE_COLOR')
        pane = None
        for f in geo.polygons:
            mat = geo.materials[f.material_index]
            if mat.name.startswith("Tint"):
                pane = mat
                for l in f.loop_indices:
                    attrs.data[l].color = (1,1,1,1)
            else:
                rgba = tuple(mat.diffuse_color)
                for l in f.loop_indices:
                    attrs.data[l].color=rgba
        glazing = [geo.materials[f.material_index] == pane for f in geo.polygons]
        geo.materials.clear()
        geo.materials.append(flat)
        if pane:
            geo.materials.append(pane)
        for f, glass in zip(geo.polygons, glazing):
            f.material_index = int(glass)
        geo.update()


def bevel(p, loc, size, c, r=.009):
    return base.detail(p, "Накладка", loc, size, c, r)


def door(root, side, trim, roof, top, style):
    # The meshes use chassis coordinates until all hinge children are merged.
    s=side
    ink=trim
    p=axle(root, "DoorLeft" if s==-1 else "DoorRight")
    x=.799*s
    y=.739
    panel=[(x,.719,.378),(x,.724,.799),(x,-.235,.799),(x,-.235,.378)]
    surface(p,"Дверь",panel,ink["paint"],(s,0,0))
    bevel(p,(s*.767,.24,.589),(.061,.96,.426),ink["paint"],.013)
    bevel(p,(s*.732,.24,.609),(.043,.875,.316),ink["seat"],.014)
    bevel(p,(s*.699,.16,.627),(.047,.32,.043),ink["seal"])
    bevel(p,(s*.698,.077,.704),(.045,.09,.02),ink["chrome"])
    bevel(p,(s*.805,-.124,.725),(.022,.116,.022),ink["chrome"],.005)
    bevel(p,(s*.807,.248,.664),(.016,.956,.038),ink["seal"],.005)
    if style in ["cab","rally","coupe","compact","van"]:
        bevel(p,(s*.808,.248,.551),(.016,.952,.075),ink["accent"],.001)
    if style=="cab":
        for j in range(10):
            bevel(p,(s*.821,-.16+j*.091,.533+(j%2)*.044),(.008,.044,.041),ink["deck"],.0)
    if style=="coupe":
        bevel(p,(s*.808,.248,.49),(.017,.951,.012),ink["accent"],.001)
    glass=[(s*.785,.72,.805),(s*.785,-.219,.805),(s*.642,-.219,roof-.043),(s*.642,top,roof-.043)]
    surface(p, "Опускное стекло",glass,ink["tint"],(s,0,.26))
    pipe(p,glass+[glass[0]],.021,ink["crease"])
    pipe(p,[(s*.79,.73,.801),(s*.79,-.238,.801)],.019,ink["chrome"])
    pipe(p,[(s*.786,.546,.812),(s*.699,.383,roof-.17)],.009,ink["seal"])
    bevel(p,(s*.838,.592,.87),(.153,.052,.039),ink["seal"])
    bevel(p,(s*.937,.581,.89),(.141,.093,.101),ink["paint"],.023)
    bevel(p,(s*.937,.534,.89),(.122,.009,.076),ink["mirror"],.004)
    base.merge_parts(p,"Наружная и внутренняя карта")
    origin=Vector((s*.781,y,.53))
    for node in p.children:
        node.location-=origin
    p.location=origin


def shell(root,ink,style):
    p=axle(root,"Body")
    longback=style in ("van","estate")
    high=style=="van"
    tax=style=="cab"
    coupe=style=="coupe"
    rally=style=="rally"
    top=.156 if coupe else .275
    rear=-1.42 if longback else (-.614 if coupe else (-.82 if tax else -1.04))
    floor=-1.676 if longback else (-1.34 if (tax or coupe) else -1.571)
    roof={"rally":1.406,"coupe":1.343,"cab":1.45,"compact":1.455,"van":1.71,"estate":1.489}[style]
    # Two solid ends around an open cabin, and a set of hand-cut flared arches.
    for end in [-1,1]:
        bevel(p,(0,end*1.346,.648),(1.48,.975,.378),ink["rocker"],.063)
        bevel(p,(0,end*1.307,.783),(1.557,1.039,.14),ink["deck"],.052)
        bevel(p,(0,end*1.397,.477),(1.221,.856,.233),ink["seal"],.023)
        bevel(p,(0,end*1.332,.843),(1.317,.875,.04),ink["crease"],.02)
    bevel(p,(0,.0,.358),(1.48,1.673,.083),ink["seal"])
    bevel(p,(0,-.65,.562),(1.43,.737,.411),ink["rocker"])
    bevel(p,(0,.783,.595),(1.48,.122,.447),ink["gap"])
    for s in [-1,1]:
        for y in base.AXLES:
            start=-1.809 if y<0 else .744
            stop=-.246 if y<0 else 1.817
            ys=sorted([start,stop]+[y+.357*math.cos(i*math.pi/14) for i in range(15)])
            pts=[]
            for yy in ys:
                q=abs(yy-y)/.357
                h=.30+.363*math.sqrt(max(0,1-q*q)) if q<1.0001 else .358
                pts.append((s*.801,yy,h))
                pts.append((s*.801,yy,.80))
            faces=[(i,i+1,i+3,i+2) for i in range(0,len(pts)-2,2)]
            base.shape(p,"Боковина",pts,faces,[ink["paint"]],outward=(s,0,0))
            arc=[(s*.812,y+.354*math.cos(i*math.pi/14),.302+.365*math.sin(i*math.pi/14)) for i in range(15)]
            pipe(p,arc,.021 if rally else .014,ink["seal"] if rally else ink["crease"])
            pipe(p,[(s*.799,start,.802),(s*.759,start,.852),(s*.759,stop,.852),(s*.799,stop,.802)],.012,ink["crease"])
            surface(p,"Пояс",[(s*.801,start,.80),(s*.757,start,.851),(s*.757,stop,.851),(s*.801,stop,.80)],ink["crease"],(s,0,.2))
            for yy,normal in ((start,-1),(stop,1)):
                surface(p,"Торец",[(s*.80,yy,.80),(s*.80,yy,.36),(s*.687,yy,.36),(s*.687,yy,.803)],ink["paint"],(0,normal,0))
            pipe(p,[(s*.808,start,.683),(s*.808,stop,.683)],.014,ink["seal"])
        bevel(p,(s*.776,.0,.351),(.078,1.582,.066),ink["rocker"])
        bevel(p,(s*.78,-.24,.59),(.077,.041,.47),ink["seal"])
        pipe(p,[(s*.75,-.248,.839),(s*.64,-.246,roof-.045)],.037,ink["seal"])
        bevel(p,(s*.793,-.64,.726),(.035,.121,.029),ink["chrome"])
        opening=[(s*.754,-.28,.842),(s*.754,floor,.842),(s*.642,rear,roof-.049),(s*.642,-.279,roof-.049)]
        if high:
            surface(p,"Стенка фургона",opening,ink["paint"],(s,0,.2))
            for i in range(4):
                pipe(p,[(s*(.716-.016*i),-.406,1.12+.097*i),(s*(.716-.016*i),-1.312,1.12+.097*i)],.017,ink["crease"])
        else:
            surface(p,"Заднее стекло",opening,ink["tint"],(s,0,.2))
        pipe(p,opening+[opening[0]],.03,ink["crease"])
        if style in ["compact","coupe","rally"]:
            for j in range(3):
                y=floor+.063+j*.046
                pipe(p,[(s*.766,y,.871),(s*.72,y+.16,1.021)],.012,ink["seal"])
        if longback:
            pipe(p,[(s*.53,top-.16,roof),(s*.53,top-.20,roof+.089),(s*.53,rear+.16,roof+.089),(s*.53,rear+.125,roof)],.021,ink["seal"])
        door(root,s,ink,roof,top,style)
    wind=[(-.772,.761,.818),(.772,.761,.818),(.642,top,roof-.043),(-.642,top,roof-.043)]
    surface(p,"Лобовое стекло",wind,ink["tint"],(0,1,.74))
    pipe(p,wind+[wind[0]],.028,ink["deck"])
    for xx in [-.316,.316]:
        pipe(p,[(xx-.205,.726,.856),(xx+.19,.675,.921)],.011,ink["seal"])
    back=[(-.732,floor,.85),(.732,floor,.85),(.644,rear,roof-.043),(-.644,rear,roof-.043)]
    surface(p,"Заднее окно",back,ink["paint"] if high else ink["tint"],(0,-1,.64))
    pipe(p,back+[back[0]],.032,ink["deck"])
    bevel(p,(0,(top+rear)*.5,roof-.013),(1.358,top-rear+.088,.089),ink["roof"],.039)
    if rally:
        for x in [-.28,.28]:
            bevel(p,(x,1.309,.865),(.116,.878,.009),ink["accent"],.002)
            bevel(p,(x,(top+rear)*.5,roof+.034),(.115,top-rear,.008),ink["accent"],.002)
        for x in [-.51,.51]:
            bevel(p,(x,-1.64,.954),(.06,.087,.211),ink["seal"])
        bevel(p,(0,-1.644,1.046),(1.563,.176,.047),ink["gap"],.023)
    if tax:
        bevel(p,(0,-.213,roof+.109),(.62,.297,.158),ink["accent"],.03)
        for j in range(7):
            bevel(p,(-.24+.079*j,-.213,roof+.109),(.07,.305,.093 if j%2 else .047),ink["deck"],.005)
    if style=="compact":
        for x in [-.412,.412]:
            pipe(p,[(x,-.711,roof+.029),(x,-.428,roof+.105),(x,.18,roof+.029)],.016,ink["chrome"])
        bevel(p,(0,-.352,roof+.152),(.925,.555,.175),ink["seat"],.061)
        for x in [-.32,.32]:
            bevel(p,(x,-.352,roof+.152),(.045,.58,.197),ink["seal"])
    if longback:
        for y in [top-.236,rear+.231]:
            bevel(p,(0,y,roof+.114),(1.25,.054,.047),ink["chrome"])
    base.mask(p,ink)
    interior(p,ink)
    base.merge_parts(p,"Шасси и салон")


def interior(p,ink):
    for x in [-.363,.363]:
        bevel(p,(x,-.089,.488),(.574,.543,.169),ink["seat"],.053)
        seat=bevel(p,(x,-.301,.739),(.54,.146,.532),ink["seat"],.052)
        seat.rotation_euler.x=.16
        for i in range(-2,3):
            pipe(p,[(x+i*.072,-.253,.889),(x+i*.072,-.192,.613),(x+i*.072,.13,.569)],.009,ink["rocker"])
        for dx in [-.071,.071]:
            pipe(p,[(x+dx,-.336,.97),(x+dx,-.336,1.086)],.011,ink["dark_chrome"])
        bevel(p,(x,-.359,1.103),(.304,.153,.167),ink["seat"],.039)
    bevel(p,(0,-.797,.91),(1.26,.205,.263),ink["seat"],.04)
    bevel(p,(0,.561,.766),(1.439,.302,.142),ink["seal"],.025)
    bevel(p,(-.356,.535,.848),(.548,.247,.091),ink["gap"],.037)
    bevel(p,(0,.237,.513),(.138,.48,.267),ink["gap"],.02)
    pipe(p,[(0,.19,.63),(0,.15,.777)],.016,ink["chrome"])
    bevel(p,(0,.15,.797),(.058,.048,.045),ink["gap"])
    pipe(p,[(-.364,.591,.707),(-.364,.29,.863)],.045,ink["gap"])
    pts=[(-.364+.168*math.cos(j*math.tau/24),.286+.078*math.sin(j*math.tau/24),.864+.147*math.sin(j*math.tau/24)) for j in range(25)]
    for j in [0,12,18]:
        pipe(p,[(-.364,.286,.864),pts[j]],.021,ink["dark_chrome"])
    pipe(p,pts,.016,ink["seal"])
    bevel(p,(-.364,.286,.864),(.112,.078,.068),ink["chrome"],.025)
    bevel(p,(0,.213,1.226),(.258,.041,.075),ink["mirror"],.013)


def build(c):
    name,style,paint,highlight,accent,seat,who=c
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root=axle(None, "Dvor")
    root["owner"]=who
    ink=base.palette()
    for k,h in [("paint",paint),("crease",highlight),("deck",highlight),("roof",paint),("seat",seat),("accent",accent)]:
        ink[k]=base.material(k,h)
    glass=base.material("Tint","25414B",.24,.19)
    glass.node_tree.nodes.get("Principled BSDF").inputs["Alpha"].default_value=.41
    glass.surface_render_method="BLENDED"
    glass.use_backface_culling=False
    ink["tint"]=glass
    shell(root,ink,style)
    for side in (-1,1):
        for index,a in enumerate(base.AXLES):
            base.wheel(root,ink,side,a,"Wheel_"+("L" if side==-1 else "R")+("F" if index==1 else "R"))
    finish(root)
    bpy.context.scene.unit_settings.system="METRIC"
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=root
    bpy.ops.wm.save_as_mainfile(filepath=str(SRC/"friends"/(name+".blend")), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")),export_format="GLB",
        use_selection=True, export_animations=False,export_materials="EXPORT",export_vertex_color="ACTIVE",
        export_all_vertex_colors=False,export_yup=True)
    print("DRAW",name)


if __name__=="__main__":
    OUT.mkdir(exist_ok=True, parents=True)
    (SRC/"friends").mkdir(exist_ok=True)
    for item in CARS:
        build(item)

