"""Build the original two-seat 'Mayak' utility helicopter for CHERT."""
from math import cos, pi, sin
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector

REPO = Path(__file__).resolve().parents[2]
OUT = REPO / "game" / "vehicles" / "mayak.glb"
SOURCE = Path(__file__).resolve().with_name("mayak.blend")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.context.preferences.filepaths.save_version = 0

def material(name, color, roughness=.60, metal=0):
    value = bpy.data.materials.new(name)
    value.diffuse_color = (*color, 1)
    value.use_nodes = True
    shader = value.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    return value

petrol = material("Сине-зелёная эмаль", (.105, .29, .27), .54, .14)
sand = material("Светлый алюминий", (.72, .67, .49), .46, .18)
safety = material("Сигнальная охра", (.84, .32, .059), .53, .10)
glass = material("Сине-серые стёкла", (.075, .138, .166), .29, .30)
glint = material("Верхние секции стекла", (.153, .245, .26), .34, .19)
ink = material("Резина и лопасти", (.026, .039, .040), .59, .19)
steel = material("Матовая сталь", (.31, .35, .32), .48, .48)
rear = material("Стоп-фонарь", (.68, .085, .036), .4)

def part(name, vertices, polygons, surface, parent=None):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], polygons)
    mesh.update()
    topology = bmesh.new()
    topology.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(topology, faces=list(topology.faces))
    topology.to_mesh(mesh)
    topology.free()
    actor = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(actor)
    mesh.materials.append(surface)
    actor.parent = parent
    return actor

def box(name, at, size, surface, parent=None, bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at)
    actor = bpy.context.object
    actor.name = name
    actor.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    actor.data.materials.append(surface)
    actor.parent = parent
    if bevel:
        edge = actor.modifiers.new("Закруглённые кромки", "BEVEL")
        edge.width = bevel
        edge.segments = 1
        normal = actor.modifiers.new("Ровные плоскости", "WEIGHTED_NORMAL")
        normal.keep_sharp = True
    return actor

def pipe(name, start, finish, radius, surface, sides=8, parent=None, end_radius=None):
    a, b = Vector(start), Vector(finish)
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=radius, radius2=radius if end_radius is None else end_radius,
                                   depth=(b-a).length, location=(a+b)*.5)
    actor = bpy.context.object
    actor.name = name
    actor.rotation_euler = (b-a).to_track_quat("Z", "Y").to_euler()
    actor.data.materials.append(surface)
    actor.parent = parent
    return actor

def hub(name, at):
    actor = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(actor)
    actor.location = at
    return actor

# Model coordinates are metres. +Y becomes Godot's -Z, the flight direction.
def cabin():
    sections = [(-1.36,.37,1.22,.35), (-1.05,.64,1.18,.55), (-.53,.79,1.18,.64),
                (.46,.80,1.18,.64), (1.11,.69,1.12,.55), (1.50,.43,1.01,.35), (1.70,.12,.97,.15)]
    corners = 12
    points, faces, colours = [], [], []
    for y, width, waist, height in sections:
        for n in range(corners):
            angle = 2*pi*n/corners
            points.append((width*cos(angle), y, waist + height*sin(angle)))
    for section in range(len(sections)-1):
        for col in range(corners):
            nxt = (col + 1) % corners
            faces.append((section*corners+col, section*corners+nxt, (section+1)*corners+nxt, (section+1)*corners+col))
            if section >= 2 and col < 6:
                colours.append(2 if col in (0, 5) else 3)
            elif col in (6, 11):
                colours.append(1)
            else:
                colours.append(0)
    faces.extend([tuple(reversed(range(corners))), tuple(range((len(sections)-1)*corners,len(sections)*corners))])
    colours.extend([0, 1])
    actor = part("Фюзеляж и остекление", points, faces, petrol)
    for item in (sand, glass, glint):
        actor.data.materials.append(item)
    for face, index in zip(actor.data.polygons, colours):
        face.material_index = index

cabin()
for side in [-1,1]:
    box("Бортовой поручень", (side*.795,-.34,1.02), (.07,.32,.055), ink, bevel=.012)
    box("Панель борта", (side*.771,-.66,1.14), (.048,.32,.13), safety, bevel=.01)
    box("Полоз", (side*.75,.01,.095), (.118,2.38,.12), steel, bevel=.055)
    pipe("Нос полоза", (side*.75,1.13,.095), (side*.75,1.33,.25), .062, steel, end_radius=.046)
    for y in [-.75,.69]:
        pipe("Опора полоза", (side*.72,y,.13), (side*.40,y,.58), .052, steel)
    pipe("Выхлоп", (side*.30,-.60,1.98), (side*.58,-.67,2.02), .082, ink)

box("Обтекатель двигателя", (0,-.32,1.89), (.88,1.15,.34), sand, bevel=.13)
for x in [-.23,-.08,.08,.23]:
    box("Щель охлаждения", (x,-.71,2.064), (.042,.27,.013), ink)
pipe("Хвостовая балка", (0,-1.12,1.30), (0,-3.64,1.41), .25, petrol, sides=10, end_radius=.102)
pipe("Полоса хвоста", (0,-2.87,1.37), (0,-3.05,1.38), .145, safety, sides=10, end_radius=.136)
box("Стабилизатор", (0,-2.61,1.46), (1.42,.39,.075), sand, bevel=.034)
fin = [(0,-3.20,1.30),(0,-3.72,1.31),(0,-3.95,2.14),(0,-3.55,2.23)]
body = part("Киль", [((x+side*.053),y,z) for side in [-1,1] for x,y,z in fin],
            [(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)], sand)
pipe("Хвостовой фонарь", (0,-3.91,1.81),(0,-3.99,1.81),.072,rear)
pipe("Габаритный огонь", (0,.17,2.08),(0,.17,2.17),.071,rear)

pipe("Мачта", (0,.08,2.03), (0,.08,2.59), .073, steel, sides=10)
main = hub("MainRotor", (0,.08,2.58))
pipe("Втулка", (0,0,-.1), (0,0,.06), .19, steel, sides=10, parent=main)
for side in [-1,1]:
    pipe("Шарнир лопасти", (side*.12,0,0), (side*.55,0,0), .044, steel, parent=main)
    part("Лопасть", [(side*.48,-.091,-.035),(side*.48,.11,-.035),(side*2.77,.14,-.017),
                    (side*2.98,-.012,-.017),(side*.48,-.091,.030),(side*.48,.11,.030),
                    (side*2.77,.14,.014),(side*2.98,-.012,.014)],
         [(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)], ink, main)
    box("Охряный конец лопасти", (side*2.73,.047,.020), (.19,.15,.022), safety, main)
tail = hub("TailRotor", (.142,-3.71,1.83))
pipe("Ось хвостового ротора", (-.14,0,0), (.071,0,0), .069, steel, parent=tail)
for side in [-1,1]:
    box("Хвостовая лопасть", (.06,0,side*.196), (.039,.11,.40), ink, tail, bevel=.014)
    box("Хвостовая отметка", (.068,0,side*.341), (.043,.105,.073), safety, tail)

# Export only geometry. The flyable rig and its collision shapes are built in Godot.
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE))
bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_yup=True, export_cameras=False, export_lights=False)
