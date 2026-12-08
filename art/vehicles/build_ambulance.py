"""Build Brod's municipal patient transport van, artwork and four articulated wheels."""
from pathlib import Path
from math import pi, sqrt
import bpy
from mathutils import Vector

ART = Path(__file__).resolve().parent
GAME = ART.parent.parent / "game" / "vehicles"
bpy.ops.wm.read_factory_settings(use_empty=True)
palette = {}
def material(name, rgb, rough=.68):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Roughness"].default_value = rough
    palette[name] = mat
for n,c in {"ivory":(.78,.78,.63),"rubber":(.026,.033,.035),"glass":(.078,.148,.16),"chrome":(.36,.40,.39),"panel":(.54,.65,.60),"orange":(.75,.16,.052),"blue":(.042,.29,.49),"lamp":(.96,.82,.49),"red":(.58,.045,.024)}.items():
    material(n,c)
def empty(name,pos=(0,0,0)):
    obj=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(obj);obj.location=pos
    return obj
def finish(obj,name,mat,parent=None):
    obj.name=name;obj.data.materials.append(palette[mat]);obj.parent=parent
    return obj
def box(name,xyz,dimensions,mat,bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=xyz)
    ob=bpy.context.object;ob.dimensions=dimensions
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bevel:
        mod=ob.modifiers.new("Штампованное ребро","BEVEL");mod.width=bevel;mod.segments=2
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return finish(ob,name,mat)
def panel(name,verts,mat):
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],[tuple(range(len(verts)))]);mesh.update()
    obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj);return finish(obj,name,mat)
def join(parts,name):
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:part.select_set(True)
    bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();parts[0].name=name
    return parts[0]
root=empty("BrodMedical12");parts=[]
def block(*args):parts.append(box(*args))
def face(*args):parts.append(panel(*args))
# Fore-and-aft sections of the stamped body. The hood stands below the divided windscreen.
profile=[(-2.25,1.99,.91),(-2.16,2.11,.97),(.77,2.10,.96),(1.01,2.00,.93),(1.62,1.25,.91),(2.20,1.12,.88),(2.31,.93,.84)]
for i,((y,z,w),(ey,ez,ew)) in enumerate(zip(profile,profile[1:])):
    for side in (-1,1):
        knees=sorted(set([y,ey]+[c+t for c in (-1.435,1.435) for t in (-.37,-.30,-.19,0,.19,.30,.37) if y<c+t<ey]))
        def edge(at):
            blend=(at-y)/(ey-y);radius=.38
            floor=.48
            for axle in (-1.435,1.435):
                if abs(at-axle)<radius:
                    floor=max(floor,.326+sqrt(radius*radius-(at-axle)**2))
            return side*(w+(ew-w)*blend),z+(ez-z)*blend,floor
        for a,b in zip(knees,knees[1:]):
            x1,z1,f1=edge(a);x2,z2,f2=edge(b)
            quad=[(x1,a,f1),(x2,b,f2),(x2,b,z2),(x1,a,z1)]
            face("Крыло с выштамповкой",quad if side>0 else quad[::-1],"ivory")
    face("Ветровое стекло" if i==3 else "Крыша и капот",[(-w,y,z),(w,y,z),(ew,ey,ez),(-ew,ey,ez)],"glass" if i==3 else "ivory")
for i in [0,-1]:
    y,z,w=profile[i]
    face("Торец",[(-w,y,.48),(w,y,.48),(w,y,z),(-w,y,z)] if i==0 else [(w,y,.48),(-w,y,.48),(-w,y,z),(w,y,z)],"ivory")
for side in [-1,1]:
    def sx(v):return side*v
    face("Стекло кабины",[(sx(.975),.08,1.28),(sx(.926),1.46,1.28),(sx(.948),.95,1.91),(sx(.976),.08,1.94)],"glass")
    for y in [-1.58,-.61]:
        block("Матовое окно",(sx(.972),y,1.57),(.022,.76,.39),"panel",.009)
    block("Бортовая полоса",(sx(.976),-.66,1.04),(.027,3.13,.13),"orange")
    block("Дверной шов",(sx(.977),.021,1.25),(.022,.018,1.37),"chrome")
    block("Ручка",(sx(.99),.20,1.20),(.047,.16,.036),"rubber",.012)
    block("Зеркало",(sx(1.05),1.02,1.51),(.15,.21,.15),"rubber",.032)
    block("Габарит",(sx(.905),2.26,.84),(.23,.08,.16),"lamp",.02)
    block("Задний фонарь",(sx(.77),-2.28,.91),(.14,.08,.31),"red",.03)
    block("Окно задней двери",(sx(.44),-2.257,1.57),(.68,.03,.42),"panel",.04)
    block("Синий маяк",(sx(.46),.31,2.17),(.45,.20,.12),"blue",.048)
block("Ножка маяка",(0,.31,2.108),(1.53,.19,.041),"rubber",.017)
block("Решётка",(0,2.306,.82),(.84,.025,.20),"rubber")
for z in (.755,.815,.875):block("Ребро решётки",(0,2.324,z),(.81,.02,.014),"chrome")
for y in (-2.28,2.28):block("Бампер",(0,y,.50),(1.91,.18,.16),"rubber",.047)
block("Двери",(0,-2.272,1.25),(.019,.023,1.47),"rubber")
for side in [-1,1]:
    bpy.ops.object.text_add(location=(side*.997,-.61 if side>0 else -.71,1.11))
    txt=bpy.context.object;txt.data.body="03   /   12";txt.data.align_x='CENTER';txt.data.size=.18
    txt.rotation_euler=(pi/2,0,side*pi/2)
    bpy.ops.object.convert(target='MESH');parts.append(finish(bpy.context.object,'Номер бригады','blue'))
# Windscreen trim and wiper blades follow the glass rather than floating on the hood.
def rod(name,start,end,thickness,mat):
    a,b=Vector(start),Vector(end)
    ob=box(name,(a+b)/2,(thickness,thickness,(b-a).length),mat,thickness*.22)
    ob.rotation_euler=(b-a).to_track_quat("Z","Y").to_euler();parts.append(ob)
for side in [-1,1]:
    rod("Уплотнитель стекла",(side*.90,1.627,1.26),(side*.926,1.017,2.008),.029,"rubber")
    rod("Щётка",(side*.84,1.556,1.357),(side*.22,1.497,1.427),.024,"rubber")
    rod("Поводок",(side*.08,1.624,1.286),(side*.53,1.522,1.394),.017,"rubber")
    block("Порог",(side*.975,-.02,.48),(.047,1.83,.074),"rubber",.018)
    block("Ручка двери",(side*.986,-1.93,1.17),(.035,.18,.028),"chrome",.012)
    # Doors and intake slots give the blank side wall its working proportions.
    for y in [-1.97,-.18]:
        block("Вертикальный шов",(side*.973,y,1.36),(.017,.015,1.15),"chrome")
    for k in range(5):
        block("Приточная решетка",(side*.978,-1.51+k*.082,1.904),(.019,.041,.087),"chrome",.006)
    for ix,width in [(0,.24),(1,.14)]:
        block("Передняя оптика",(side*(.53+ix*.20),2.304,.919),(width,.044,.123),"lamp",.013)
    block("Указатель",(side*.79,2.305,.924),(.09,.049,.11),"orange",.014)
    bpy.ops.object.text_add(location=(side*.994,-1.14,1.057))
    txt=bpy.context.object
    txt.data.font=bpy.data.fonts.load(str(GAME.parent/"ui/fonts/GolosText.ttf"),check_existing=True)
    txt.data.body="СОЛНЕЧНЫЙ БРОД";txt.data.align_x='CENTER';txt.data.size=.103
    txt.rotation_euler=(pi/2,0,side*pi/2)
    bpy.ops.object.convert(target='MESH');parts.append(finish(bpy.context.object,"Надпись части","ivory"))
block("Номерной знак",(0,2.382,.512),(.42,.016,.095),"panel")
block("Номерной знак",(0,-2.383,.527),(.42,.015,.093),"panel")
body=join(parts,"Фургон подстанции");bpy.context.scene.cursor.location=(0,0,0)
bpy.ops.object.origin_set(type='ORIGIN_CURSOR');body.parent=root
for side in [-1,1]:
    for front in [True,False]:
        y=1.435 if front else -1.435
        joint=empty("Wheel_"+("L" if side<0 else "R")+("F" if front else "R"),(side*.915,y,.326));joint.parent=root
        wheel=[]
        for radius,depth,x,mat in [(.326,.19,0,'rubber'),(.207,.202,0,'chrome'),(.125,.018,side*.11,'rubber'),(.085,.023,side*.121,'chrome')]:
            bpy.ops.mesh.primitive_cylinder_add(vertices=20,radius=radius,depth=depth,location=(x,0,0),rotation=(0,pi/2,0))
            wheel.append(finish(bpy.context.object,"Диск",mat))
        ob=join(wheel,"Шина");bpy.ops.object.origin_set(type='ORIGIN_CURSOR');ob.parent=joint
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(ART/'ambulance.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(GAME/'ambulance.glb'),export_format='GLB',export_animations=False)
