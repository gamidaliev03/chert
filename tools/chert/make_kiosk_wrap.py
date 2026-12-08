"""Rebuild the handheld paper-wrapped shawarma with Blender 4.5 in background mode."""
from math import cos, sin, tau
from pathlib import Path
from random import Random
import bpy

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
verts, faces, colors = [], [], []
rng = Random(71)
def face(points, tint):
    base = len(verts)
    verts.extend(points)
    faces.append(tuple(range(base, base + len(points))))
    colors.extend([tint] * len(points))
def point(radius, angle, level):
    return (radius * (1 + .045 * sin(3 * angle)) * cos(angle), .88 * radius * sin(angle), level)
paper=(.72,.56,.37,1); bread=(.84,.58,.27,1); ink=(.45,.09,.07,1)
rings=[(-.096,.029),(-.087,.036),(-.052,.039),(-.047,.0395),(-.032,.040),(.031,.043),(.046,.0415),(.09,.041),(.111,.039)]
for row, ((z, r), (z2, r2)) in enumerate(zip(rings,rings[1:])):
    for i in range(16):
        a, b = tau*i/16, tau*(i+1)/16
        shade = ink if row==2 or (row==4 and i%4==2) else (paper if row<=4 else bread)
        color=tuple(min(1,max(0,v*rng.uniform(.92,1.04))) for v in shade[:3])+(1,)
        ztop=lambda alpha:z2 + (.005*sin(3*alpha) if row in [4,7] else 0)
        face([point(r,a,z),point(r,b,z),point(r2,b,ztop(b)),point(r2,a,ztop(a))],color)
for i in range(16):
    a,b=tau*i/16,tau*(i+1)/16
    face([(0,0,-.096),point(.029,b,-.096),point(.029,a,-.096)],paper)
    face([point(.039,a,.111+.005*sin(3*a)),point(.039,b,.111+.005*sin(3*b)),(0,0,.104)],(.32,.16,.08,1))
filling=[(.48,.14,.08,1),(.18,.38,.09,1),(.77,.55,.34,1),(.64,.14,.06,1),(.42,.52,.15,1)]
for i in range(31):
    a,dist=rng.uniform(0,tau),rng.uniform(.002,.027)
    x,y=dist*cos(a),dist*sin(a)*.88
    h=rng.uniform(.109,.118);radius=rng.uniform(.003,.0075)
    outline=[(x+radius*cos(a+tau*k/5),y+radius*.55*sin(a+tau*k/5),h) for k in range(5)]
    face(outline, filling[i%len(filling)])
mesh=bpy.data.meshes.new("Лаваш, печать и начинка")
mesh.from_pydata(verts,[],faces)
attr=mesh.color_attributes.new(name="Color", type='FLOAT_COLOR', domain='POINT')
for item,tint in zip(attr.data,colors):item.color=tint
mat=bpy.data.materials.new("Тёплый лаваш в крафтовой бумаге")
mat.use_nodes=True
nodes=mat.node_tree.nodes
color=nodes.new("ShaderNodeVertexColor");color.layer_name="Color"
bsdf=nodes.get("Principled BSDF");bsdf.inputs["Roughness"].default_value=.86
mat.node_tree.links.new(color.outputs["Color"],bsdf.inputs["Base Color"])
obj=bpy.data.objects.new("Шаурма у поворота",mesh);bpy.context.collection.objects.link(obj)
obj.data.materials.append(mat);obj.select_set(True);bpy.context.view_layer.objects.active=obj
out=Path(__file__).resolve().parents[2]/"game/props/kiosk_wrap.glb"
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_vertex_color='ACTIVE',use_selection=True)
