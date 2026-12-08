"""blender -b -P tools/chert/art/build_lost_effects.py -- /absolute/path/to/game/props/lost_effects"""
import math
import random
from pathlib import Path
import sys

import bpy
from mathutils import Vector

output = Path(sys.argv[sys.argv.index("--") + 1])
output.mkdir(parents=True, exist_ok=True)

def material(name, rgb, roughness, metal=0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    node = m.node_tree.nodes.get("Principled BSDF")
    node.inputs["Base Color"].default_value = (*rgb, 1)
    node.inputs["Roughness"].default_value = roughness
    node.inputs["Metallic"].default_value = metal
    return m

def box(name, p, size, mat, bevel):
    bpy.ops.mesh.primitive_cube_add(size=1, location=p)
    o = bpy.context.object
    o.name = name
    o.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    b = o.modifiers.new('soft corners', 'BEVEL')
    b.width, b.segments = bevel, 3
    bpy.ops.object.modifier_apply(modifier=b.name)
    o.modifiers.new('weighted faces', 'WEIGHTED_NORMAL')
    o.data.materials.append(mat)
    return o

def tube(name, points, radius, mat, close=False):
    curve = bpy.data.curves.new(name, 'CURVE')
    curve.dimensions = '3D'
    curve.bevel_depth, curve.bevel_resolution = radius, 2
    s = curve.splines.new('POLY')
    s.points.add(len(points)-1)
    for pt, co in zip(s.points, points): pt.co = (*co, 1)
    s.use_cyclic_u = close
    o = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(mat)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.convert(target='MESH')
    bpy.ops.object.select_all(action='DESELECT')
    return o

def save(name):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join()
    o = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.name = name
    bpy.ops.export_scene.gltf(filepath=str(output / (name+'.glb')),export_format='GLB',export_apply=True)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()

bpy.ops.wm.read_factory_settings(use_empty=True)
leather=material('Коричневый кожзам',(.115,.050,.030),.47)
edge=material('Тёмный кант',(.042,.024,.019),.64)
flap=material('Потёртая крышка',(.170,.082,.046),.52)
brass=material('Латунь с патиной',(.48,.32,.15),.46,.63)
stitch=material('Вощёная нить',(.48,.32,.17),.94)
# Seamless pebbled cowhide, baked at 128². Both faces use the cubes' authored UVs.
grain = bpy.data.images.new("Тиснение кожи", width=128, height=128, alpha=False)
rng = random.Random(329)
seeds = [(x+rng.random(), y+rng.random()) for y in range(24) for x in range(24)]
pixels = []
for y in range(128):
    for x in range(128):
        u, v = x * 24/128, y * 24/128
        near = []
        for j in range(-1, 2):
            for i in range(-1, 2):
                cell_x, cell_y = math.floor(u)+i, math.floor(v)+j
                sx, sy = seeds[(cell_y%24)*24+cell_x%24]
                dx = cell_x + (sx % 1.0) - u
                dy = cell_y + (sy % 1.0) - v
                near.append(dx*dx+dy*dy)
        near.sort()
        grain_value = min(1.0, (near[1]**.5-near[0]**.5)*4.2)
        tone = .76 + grain_value*.20 + rng.uniform(-.025,.025)
        pixels.extend([tone, tone, tone, 1])
grain.pixels = pixels
grain.pack()
for mat in (leather, flap):
    nodes = mat.node_tree.nodes
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = grain
    shader = nodes.get("Principled BSDF")
    # Grayscale roughness preserves the leather dye and changes the reflected light.
    mat.node_tree.links.new(tex.outputs["Color"], shader.inputs["Roughness"])

box('Корпус',(0,0,.103),(.32,.11,.20),leather,.03)
box('Передний карман',(0,-.049,.087),(.292,.042,.138),edge,.018)
box('Клапан',(0,-.068,.135),(.309,.025,.104),flap,.012)
box('Замок',(0,-.087,.091),(.043,.014,.027),brass,.006)
box('Язычок',(0,-.095,.094),(.024,.007,.011),edge,.002)
tube('Кант крышки',[(-.146,-.082,.177),(-.145,-.082,.10),(-.133,-.082,.093),(.134,-.082,.093),(.145,-.082,.10),(.146,-.082,.177)],.0023,edge)
for i in range(31):
    x=-.134+.009*i
    tube('Стежок',[(x,-.0825,.099),(x+.005,-.0825,.099)],.00085,stitch)
tube('Ручка',[(-.080,0,.197),(-.076,.006,.238),(-.056,.012,.254),(.058,.012,.254),(.076,.006,.238),(.080,0,.197)],.009,edge)
for x in [-.081,.081]:
    box('Латунная скоба',(x,0,.204),(.032,.024,.013),brass,.003)
tube('Ремешок',[(.138,.011,.184),(.167,.011,.213),(.194,.022,.183),(.21,.027,.097),(.197,.021,.084),(.179,.008,.103),(.155,.005,.167)],.004,edge,True)
save('fishers_satchel')

# Revolved wall, shoulder and rim, open lid with pull tab and real recessed opening.
def lathe(name, profile, mat, steps=32):
    pts=[]; faces=[]
    for z,r in profile:
        for i in range(steps):
            a=2*math.pi*i/steps
            pts.append((r*math.cos(a),r*math.sin(a),z))
    for j in range(len(profile)-1):
        for i in range(steps):
            a=j*steps+i; b=j*steps+(i+1)%steps
            faces.append((a,b,b+steps,a+steps))
    mesh=bpy.data.meshes.new(name); mesh.from_pydata(pts,[],faces); mesh.update()
    o=bpy.data.objects.new(name,mesh); bpy.context.collection.objects.link(o); o.data.materials.append(mat)
    for p in mesh.polygons: p.use_smooth=True
    return o
metal=material('Матовый алюминий',(.56,.57,.54),.29,.76)
ink=material('Вишнёвая банка',(.48,.042,.059),.40,.27)
black=material('Чернильный кот',(.055,.025,.052),.52)
cream=material('Выцветшая бумага',(.92,.71,.43),.54)
liquid=material('Остаток лимонада',(.12,.044,.014),.20)
lathe('Банка',[(.002,.027),(.008,.032),(.015,.034),(.129,.034),(.139,.028),(.143,.028)],ink)
lathe('Донышко',[(.000,.026),(.002,.029),(.005,.029)],metal)
lathe('Верх',[(.140,.029),(.147,.029),(.147,.0255),(.143,.0245),(.143,.001)],metal)
for z in [.020,.118]:
    lathe('Печатная полоса',[(z,.0342),(z+.002,.0342)],cream)
# Flattened black opening and silver pull ring.
def disc(name,co,scale,mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=8,location=co)
    o=bpy.context.object; o.name=name; o.scale=scale; o.data.materials.append(mat);return o
disc('Открытый клапан',(0,-.008,.144),(.010,.014,.0014),black)
disc('Отблеск напитка',(.003,-.011,.145),(.004,.006,.0006),liquid)
tube('Чека',[(.009*math.cos(i*math.pi/10),.009+.008*math.sin(i*math.pi/10),.146) for i in range(20)],.0016,metal,True)
# Painted cat profile on curved metal. Front = negative Y.
def on_face(x,z,offset=.0006):
    return (x,-math.sqrt(max(.00001,.034**2-x*x))-offset,z)
outline=[(-.022,.084),(-.022,.103),(-.009,.095),(.003,.097),(.018,.110),(.019,.089),(.022,.080),(.016,.069),(.004,.064),(-.010,.067),(-.021,.074)]
vertices=[on_face(x,z,.00095) for x,z in outline]+[on_face(0,.081,.0018)]
mesh=bpy.data.meshes.new('Профиль');mesh.from_pydata(vertices,[],[(len(outline),i,(i+1)%len(outline)) for i in range(len(outline))]);mesh.update()
o=bpy.data.objects.new('Кошачья морда',mesh);bpy.context.collection.objects.link(o);o.data.materials.append(cream)
for x in [-.009,.009]:
    tube('Прищур',[on_face(x-.005,.084,.0022),on_face(x,.086,.0022),on_face(x+.003,.084,.0022)],.0015,black)
for side in [-1,1]:
    for z in [.073,.078]:
        tube('Усы',[on_face(.010*side,z,.0020),on_face(.025*side,z+.002,.0015)],.00065,black)
font_path='/System/Library/Fonts/Supplemental/Arial Bold.ttf'
font=bpy.data.fonts.load(font_path) if Path(font_path).exists() else None
for word,z,size in [('КОШКА',.044,.014),('ГРУША',.029,.007)]:
    data=bpy.data.curves.new(word,'FONT'); data.body=word; data.size=size; data.align_x='CENTER'
    if font:data.font=font
    o=bpy.data.objects.new(word,data);bpy.context.collection.objects.link(o)
    o.location=(0,-.0355,z);o.rotation_euler.x=math.pi/2;o.data.materials.append(cream)
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.convert(target='MESH')
save('yard_cat_can')
