"""Blender --background --python build.py -- game/art/barber"""
import bpy,math,sys
from mathutils import Vector
from pathlib import Path
out=Path(sys.argv[-1]).resolve()
def clear():
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def color(s): return tuple((v/255)**2.2 for v in bytes.fromhex(s))+(1,)
def mat(n,hex,rough=.65,metal=0):
 m=bpy.data.materials.new(n);m.diffuse_color=color(hex);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=m.diffuse_color;p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal;return m
def point(p):return Vector((p[0],-p[2],p[1]))
def finish(ob,m,n):
 ob.name=n;ob.data.materials.append(m);return ob
def box(p,s,m,n,bevel=.025):
 bpy.ops.mesh.primitive_cube_add(size=1,location=point(p));o=bpy.context.object;o.dimensions=(s[0],s[2],s[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if bevel:
  mod=o.modifiers.new('Rounded join','BEVEL');mod.width=bevel;mod.segments=3;bpy.ops.object.modifier_apply(modifier=mod.name)
 return finish(o,m,n)
def rod(a,b,r,m,n,r2=None,sides=12):
 va=point(a);vb=point(b);axis=vb-va
 bpy.ops.mesh.primitive_cone_add(vertices=sides,radius1=r,radius2=r if r2 is None else r2,depth=axis.length,location=(va+vb)/2)
 o=bpy.context.object;o.rotation_euler=axis.to_track_quat('Z','Y').to_euler()
 for face in o.data.polygons:face.use_smooth=len(face.vertices)==4
 return finish(o,m,n)
def ell(p,s,m,n):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=14,ring_count=7,location=point(p));o=bpy.context.object;o.scale=(s[0],s[2],s[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 for face in o.data.polygons:face.use_smooth=True
 return finish(o,m,n)
def export(name):
 bpy.ops.object.select_all(action='SELECT')
 bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
 bpy.ops.object.join();obj=bpy.context.object;obj.name=name
 bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
 bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',use_selection=True,export_apply=True)
clear()
vinyl=mat('Wine vinyl','753734',.58);bs=vinyl.node_tree.nodes.get('Principled BSDF');tex=vinyl.node_tree.nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(Path(__file__).parent/'chair_vinyl.png'));vinyl.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
chrome=mat('Nickel','a7a39b',.27,.48);dark=mat('Ribbed rubber','393735');pipe=mat('Cream piping','bf9e80');red=mat('Wine seam','542d30')
rod((0,.035,0),(0,.095,0),.37,chrome,'Cast base',r2=.33,sides=24)
rod((0,.016,0),(0,.035,0),.375,dark,'Rubber base seal',sides=24)
rod((0,.07,0),(0,.29,0),.119,dark,'Pump barrel',r2=.09)
rod((0,.24,0),(0,.47,0),.065,chrome,'Piston')
box((0,.445,0),(.52,.08,.51),chrome,'Tilt cradle')
box((0,.515,-.025),(.63,.14,.57),red,'Seat welt',.062)
box((0,.56,-.023),(.635,.115,.57),vinyl,'Stitched seat',.053)
back=box((0,.88,.262),(.615,.64,.115),vinyl,'Padded back',.065);back.rotation_euler.x=.10
for x in [-.22,-.11,0,.11,.22]:box((x,.90,.192),(.007,.42,.008),red,'Stitched channel',.003)
for side in [-1,1]:
 x=side*.337
 for z in [-.173,.19]:rod((x,.48,z),(x,.77,z),.024,chrome,'Arm post')
 box((x,.781,.015),(.087,.066,.47),dark,'Bakelite arm',.029)
 rod((x*.77,.442,-.17),(x*.77,.25,-.47),.018,chrome,'Footrest tube')
rod((-.255,.244,-.475),(.255,.244,-.475),.023,chrome,'Foot rail')
box((0,.237,-.48),(.51,.043,.14),dark,'Footrest plate',.014)
for z in [-.525,-.49,-.455]:box((0,.260,z),(.46,.008,.009),chrome,'Footrest tread',.002)
rod((.03,.14,.12),(.12,.12,.41),.019,chrome,'Pump pedal')
box((.12,.122,.41),(.135,.033,.055),dark,'Pedal')
for x in [-.078,.078]:rod((x,1.135,.276),(x,1.3,.283),.012,chrome,'Headrest rail')
box((0,1.34,.29),(.32,.145,.105),vinyl,'Neck rest',.044)
export('barber_chair')
def hair(kind):
 clear();base=mat('Fade' if kind=='buzz' else 'Chestnut','735b4d' if kind=='buzz' else '46352f');shadow=mat('Temples','856850' if kind=='buzz' else '49382f');ridge=mat('Comb ridges','5e4638')
 n=22;vs=[];fs=[]
 for ring in range(5):
  for i in range(n):
   a=math.tau*i/n;front=math.cos(a);side=math.sin(a)
   if ring==0:
    y=.114+.036*front+.007*abs(side)
    rx,rz,zz,dx=.088,.089,.005,0
   elif ring==1:y=.157+.010*front;rx,rz,zz,dx=.091,.091,.004,0
   elif ring==2:y=.185+.006*front;rx,rz,zz,dx=.077,.079,.008,0
   elif ring==3:y=.214;rx,rz,zz,dx=.053,.059,.008,0
   else:y=.222;rx,rz,zz,dx=.015,.016,.006,0
   if kind=='polka' and ring>1:
    y+=(.018 if ring==2 else .039)+.020*max(front,0)
    rx*=1.12;rz*=1.15;dx=-(ring-1)*.006;zz-=.008
   vs.append(tuple(point((dx+rx*side,y,zz-rz*front))))
 for r in range(4):
  for i in range(n):fs.append((r*n+i,r*n+(i+1)%n,(r+1)*n+(i+1)%n,(r+1)*n+i))
 fs.append(tuple(range(4*n,5*n)))
 mesh=bpy.data.meshes.new('Groomed silhouette');mesh.from_pydata(vs,[],[tuple(reversed(face)) for face in fs]);mesh.update();o=bpy.data.objects.new('Haircut',mesh);bpy.context.collection.objects.link(o);o.data.materials.append(base);o.data.materials.append(shadow)
 for i,f in enumerate(mesh.polygons):f.material_index=int(i<n);f.use_smooth=True
 if kind=='polka':
  for i in range(6):
   x=(i-2.5)*.020
   o=ell((x-.008,.223+.015*(1-abs(x)/.06),-.043),(.024,.020,.064),ridge if i%3==0 else base,'Side part')
   o.rotation_euler.z=-.49;o.rotation_euler.x=-.34
 export(kind)
hair('buzz');hair('polka')
