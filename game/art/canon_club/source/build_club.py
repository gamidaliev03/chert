"""Blender 4.5 asset builder. Run blender -b -P build_club.py -- <asset dir>."""
import bpy,math,sys
from mathutils import Vector
from pathlib import Path
root=Path(sys.argv[sys.argv.index('--')+1]).resolve()
here=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
materials={}
def mat(name,color,emit=0,tex=False):
    m=bpy.data.materials.new(name);m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    rgb=tuple((int(color[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
    bs.inputs['Base Color'].default_value=rgb;bs.inputs['Roughness'].default_value=.82
    if emit:
        bs.inputs['Emission Color'].default_value=rgb;bs.inputs['Emission Strength'].default_value=emit
    if tex:
        t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(here/'club_atlas.png'),check_existing=True)
        m.node_tree.links.new(t.outputs['Color'],bs.inputs['Base Color'])
        if emit:m.node_tree.links.new(t.outputs['Color'],bs.inputs['Emission Color'])
    materials[name]=m
mat('aged plaster','bcb092',tex=True);mat('petrol enamel','3f6160');mat('roof zinc','586568')
mat('baked clay tile','805c50');mat('iron dark','384044');mat('warm brass','aa8f65')
mat('honey light','f5c78c',1.0);mat('damson velvet','654852')
mat('painted sign','ffffff',.55,True);mat('print','ffffff',0,True);mat('floor terrazzo','8e8172')
geo=[];collision=[]
def mesh(name,verts,faces,uvs,material):
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
    ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob)
    me.materials.append(materials[material]);uv=me.uv_layers.new(name='UVMap')
    for i,f in enumerate(me.polygons):
        for li,coord in zip(f.loop_indices,uvs[i]):
            uv.data[li].uv=coord
    geo.append(ob);return ob
def rect(box):
    x,y,w,h=box;return [(x/1024,1-(y+h)/1024),((x+w)/1024,1-(y+h)/1024),((x+w)/1024,1-y/1024),(x/1024,1-y/1024)]
def box(name,x,y,z,w,d,h,ma,solid=False,bev=0):
    vs=[(x+i*w/2,y+j*d/2,z+k*h/2) for i,j,k in [(-1,-1,-1),(1,-1,-1),(1,-1,1),(-1,-1,1),(-1,1,-1),(1,1,-1),(1,1,1),(-1,1,1)]]
    faces=[[0,1,2,3],[5,4,7,6],[4,0,3,7],[1,5,6,2],[3,2,6,7],[4,5,1,0]]
    ob=mesh(name,vs,faces,[rect((3,644,1016,373))]*6,ma)
    if bev:
        mod=ob.modifiers.new('soft manufactured edge','BEVEL');mod.width=bev;mod.segments=1
        bpy.context.view_layer.objects.active=ob;bpy.ops.object.modifier_apply(modifier=mod.name)
    if solid:collision.append((name,x,z,-y,w,h,d))
def panel(name,x,y,z,w,h,uv,ma='print'):
    mesh(name,[(x-w/2,y,z-h/2),(x+w/2,y,z-h/2),(x+w/2,y,z+h/2),(x-w/2,y,z+h/2)],[[0,1,2,3]],[rect(uv)],ma)
def marquee():
    top=[(-5.95,-2.41),(5.95,-2.41),(5.95,-3.81),(5.68,-4.15),(-5.67,-4.15),(-5.95,-3.81)]
    for z,h,m in [(3.21,.27,'petrol enamel'),(3.38,.07,'warm brass')]:
        vs=[(x,y,z+dh) for dh in (-h/2,h/2) for x,y in top]
        faces=[list(range(6)),list(reversed(range(6,12)))]+[[i,(i+1)%6,(i+1)%6+6,i+6] for i in range(6)]
        # Make normals outward: polygon winds clockwise seen from above.
        ob=mesh('chamfered canopy',vs,faces,[rect((4,646,1000,370)) for f in faces],m)
        import bmesh
        bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(ob.data);bm.free()
# Main shell, two open doorways through it, vertices in metres.
for x,w in [(-2.52,7.56),(5.11,2.38)]:
    box('front masonry',x,-2.4,2.48,w,.28,4.96,'aged plaster',True)
    box('socle',x,-2.565,.31,w,.09,.62,'baked clay tile')
for x,w in [(-2.52,7.56),(5.11,2.38)]:box('rear shell',x,2.4,2.48,w,.25,4.96,'aged plaster',True)
for y in (-2.4,2.4):box('portal lintel',2.59,y,4.0,2.66,.29,1.92,'aged plaster',True)
box('west wall',-6.17,0,2.48,.26,4.83,4.96,'aged plaster',True)
# east side access: 1.35m clear, separate threshold and lintel
for y,d in [(-1.33,2.18),(1.69,1.44)]:box('east wing',6.17,y,2.48,.26,d,4.96,'aged plaster',True)
box('side door head',6.17,.36,3.76,.26,1.23,2.4,'aged plaster',True)
box('ceiling',0,0,4.85,12.6,5.0,.2,'iron dark',True)
box('flat roof cap',0,0,5.01,12.88,5.24,.15,'roof zinc',False,.035)
box('vestibule floor',0,0,-.045,12.6,5,.09,'floor terrazzo',True)
for x in (-6.16,-4.85,4.92,6.16):
    box('stucco pilaster',x,-2.58,2.37,.23,.22,4.7,'aged plaster',False,.037)
    box('cap',x,-2.62,4.64,.36,.25,.15,'warm brass')
for x in (1.26,3.92):
    box('painted jamb',x,-2.56,1.5,.14,.18,3.0,'petrol enamel')
box('warm transom',2.59,-2.58,2.92,2.6,.12,.16,'honey light')
for x in (1.50,3.68):
    # Door leaves swung inside against jambs, clear central footpath.
    box('open door leaf',x,-1.96,1.32,.10,.90,2.63,'petrol enamel',True)
    box('handle',x+(.08 if x<2 else -.08),-2.19,1.04,.09,.27,.05,'warm brass')
box('cross wall behind ticket counter',-.60,.4,1.68,.22,3.2,3.36,'damson velvet',True)
box('ticket shelf',-.82,-1.38,1.05,3.0,.65,.16,'warm brass',True)
box('ticket front',-.82,-1.21,.52,2.9,.35,1.04,'petrol enamel',True)
# Surface rhythm: fluted lintel and tile joint marks.
for x in range(-6,7):
    box('masonry flute',x,-2.57,4.77,.025,.035,.27,'warm brass')
for x in [-5.88+i*.48 for i in range(25)]:
    if x<1.22 or x>3.94:box('grout',x,-2.615,.3,.012,.012,.59,'floor terrazzo')
marquee()
for x in (-4.7,-1.6,1.6,4.7):box('marquee underside light',x,-3.74,3.065,1.36,.066,.025,'honey light')
box('main sign box',0,-2.59,4.02,8.65,.42,1.22,'iron dark',False,.06)
panel('main enamel sign',0,-2.808,4.02,8.53,1.12,(1,1,1022,254),'painted sign')
# Old cinema display case: posters and ticket window. UVs isolate each print.
for j,x in enumerate((-4.26,-3.13)):
    box('poster case',x,-2.65,1.66,1.02,.17,1.5,'warm brass',False,.035)
    panel('screen print',x,-2.742,1.66,.93,1.40,(j*256+2,258,252,380))
box('cashier window',-.81,-2.62,1.70,2.48,.12,1.45,'iron dark',False,.025)
box('shutter',-.81,-2.70,1.51,2.26,.065,.73,'petrol enamel')
for x in (-1.43,-.8,-.18):box('window strip',x,-2.741,1.49,.03,.03,.65,'warm brass')
box('ticket sill',-.81,-2.79,1.08,2.56,.44,.1,'warm brass',False,.025)
panel('cashier lettering',-.81,-2.703,2.12,2.12,.52,(515,451,506,185),'painted sign')
box('service board',5.06,-2.63,1.82,1.8,.16,.74,'iron dark',False,.025)
panel('side entrance notice',5.06,-2.72,1.82,1.72,.65,(515,259,506,185))
# Open interior: warm fixtures visible past threshold, rear opening free.
for x in (1.3,3.9):
    box('wall fixture frame',x,.9,2.6,.24,.23,.47,'iron dark')
    box('wall fixture diffuser',x,.75,2.61,.18,.10,.32,'honey light')
for y in (-1.85,-1.23,-.61,.01,.63,1.25,1.87):box('runner seam',2.58,y,.008,1.75,.016,.008,'warm brass')
# Merge visual into a mesh with one primitive per material.
bpy.ops.object.select_all(action='DESELECT')
for ob in geo:ob.select_set(True)
bpy.context.view_layer.objects.active=geo[0];bpy.ops.object.join()
ob=bpy.context.object;ob.name='Полночь'
# Join creates repeated slots. Collapse identical materials by material name.
slots=list(ob.data.materials);uniq=list(dict.fromkeys(slots));ids=[uniq.index(slots[f.material_index]) for f in ob.data.polygons]
ob.data.materials.clear()
for m in uniq:ob.data.materials.append(m)
for f,idx in zip(ob.data.polygons,ids):f.material_index=idx
bpy.ops.export_scene.gltf(filepath=str(root/'polnoch.glb'),export_format='GLB',use_selection=True,export_yup=True,export_texcoords=True,export_animations=False)
lines=['[gd_scene load_steps=%d format=3]'%(len(collision)+2),'','[ext_resource type="PackedScene" path="res://art/canon_club/polnoch.glb" id="1"]','']
for i,(name,x,y,z,w,h,d) in enumerate(collision):
    lines.extend([f'[sub_resource type="BoxShape3D" id="C{i}"]',f'size = Vector3({w:.3f}, {h:.3f}, {d:.3f})',''])
lines+=['[node name="Polnoch" type="Node3D"]','','[node name="Building" parent="." instance=ExtResource("1")]','','[node name="Solid" type="StaticBody3D" parent="."]','']
for i,(name,x,y,z,w,h,d) in enumerate(collision):
    lines+=[f'[node name="Box{i:02}" type="CollisionShape3D" parent="Solid"]',f'position = Vector3({x:.3f}, {y:.3f}, {z:.3f})',f'shape = SubResource("C{i}")','']
for label,x,y,z in [('Entrance',2.59,0,3.20),('InteriorSocket',2.59,0,-3.05),('SideEntrance',6.85,0,-.36)]:
    lines+=[f'[node name="{label}" type="Marker3D" parent="."]',f'position = Vector3({x}, {y}, {z})','']
lines+=['[node name="EntryLight" type="OmniLight3D" parent="."]','position = Vector3(2.62, 2.40, 1.55)','light_color = Color(1, 0.72, 0.43, 1)','light_energy = 1.55','omni_range = 4.5','shadow_enabled = false']
(root/'polnoch.tscn').write_text('\n'.join(lines)+'\n')
