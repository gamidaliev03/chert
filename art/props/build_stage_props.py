"""Create the touring theatre's two hand props in local hand coordinates."""
from pathlib import Path
from math import pi, sin, cos
import bpy

here = Path(__file__).resolve().parent
out = here.parents[1] / "game" / "props"
bpy.ops.wm.read_factory_settings(use_empty=True)

def enamel(name, rgb, metal):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    shader = m.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = .51
    return m

plum = enamel("Ежевичная эмаль", (.22,.048,.12), .36)
gold = enamel("Латунная фольга", (.82,.46,.09), .62)
paper = enamel("Афишная бумага", (.76,.64,.42), .0)
rust = enamel("Театральная охра", (.27,.106,.051), .22)

def cylinder(name, radius, length, pos, mat, axis=(0,0,0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=radius, depth=length, location=pos, rotation=axis)
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    return obj

def star(y):
    bpy.ops.mesh.primitive_circle_add(vertices=10, radius=.022, fill_type='NGON',location=(0,y,.043))
    obj=bpy.context.object
    obj.name="Бумажная звезда"
    for i,v in enumerate(obj.data.vertices):
        if i % 2:
            v.co *= .45
    obj.data.materials.append(paper)

def store(name):
    objects=list(bpy.context.scene.objects)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.join()
    prop=bpy.context.object
    prop.name=name
    bpy.context.scene.cursor.location=(0,0,0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.export_scene.gltf(filepath=str(out / (name + ".glb")), export_format="GLB", use_selection=True)
    return prop

cylinder("Рукоять реквизита",.022,.107,(0,-.016,-.049),plum)
cylinder("Тубус конфетти",.043,.179,(0,.040,.012),plum,(pi/2,0,0))
for y in [-.042,-.027,.061,.123]:
    cylinder("Золотая окантовка",.045,.009,(0,y,.012),gold,(pi/2,0,0))
star(.020)
pop=store("stage_popper")
pop.hide_set(True)
pop.select_set(False)
# A painted theatre bar with a frayed tape grip and exaggerated ribs.
cylinder("Стержень",.011,.51,(0,.16,0),rust,(pi/2,0,0))
for i in range(14):
    cylinder("Литое ребро",.014,.008,(0,-.075+i*.035,0),rust,(pi/2,.2,0))
for i in range(6):
    cylinder("Тканевая лента",.015,.012,(0,-.03+i*.012,0),paper,(pi/2,0,0))
bar=store("stage_bar")
pop.hide_set(False)
pop.location.x=-.22
bar.location.x=.22
bpy.ops.wm.save_as_mainfile(filepath=str(here/"stage_props.blend"), compress=True)
