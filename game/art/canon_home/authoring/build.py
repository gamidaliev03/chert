"""Blender 4.5: blender -b -P build.py -- path/to/house_atlas.png output-dir."""
import bpy,sys,math,random
from mathutils import Vector
from pathlib import Path
src,out=map(lambda v:Path(v).resolve(),sys.argv[sys.argv.index('--')+1:]);out.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
mat=bpy.data.materials.new('House painted atlas');mat.use_nodes=True
sh=mat.node_tree.nodes.get('Principled BSDF');sh.inputs['Roughness'].default_value=.91
nt=mat.node_tree.nodes.new('ShaderNodeTexImage');nt.image=bpy.data.images.load(str(src));nt.image.name='painted_house';mat.node_tree.links.new(nt.outputs['Color'],sh.inputs['Base Color'])
names='siding pine roof wallpaper linoleum rug brick curtain sofa cream dusk iron walnut ochre red pale tile linen photo foliage clay print coat leather drain sky teal sun sage ceramic stone ashen'.split()
r=random.Random(123);verts=[];faces=[];uvs=[]
def pt(x,y,z):return Vector((x,y,z))
def tr(p):return (p[0],-p[2],p[1])
def face(corners,m,uv=None):
 n=len(verts);verts.extend(tr(p) for p in corners);faces.append(tuple(range(n,n+len(corners))))
 if uv==None:
  uv=[(0,0),(0,1),(1,1),(1,0)] if len(corners)==4 else [(.5,1),(0,0),(1,0)]
 idx=names.index(m);x=idx%8;y=3-idx//8;uvs.append([((x+.018+u*.964)/8,(y+.018+v*.964)/4) for u,v in uv])
def box(x,y,z,w,h,d,m,yaw=0):
 ps=[];c,s=math.cos(yaw),math.sin(yaw)
 for zz in [-d/2,d/2]:
  for yy in [-h/2,h/2]:
   for xx in [-w/2,w/2]:ps.append(pt(x+xx*c+zz*s,y+yy,z-xx*s+zz*c))
 # Natural local UV along the long axis for facade texture and prints.
 for ids in [(4,5,7,6),(1,0,2,3),(0,4,6,2),(5,1,3,7),(6,7,3,2),(0,1,5,4)]:
  face([ps[i] for i in ids],m,[(0,0),(1,0),(1,1),(0,1)])
def cyl(x,y,z,r1,r2,h,m,n=10):
 a=[pt(x+r1*math.cos(i*math.tau/n),y,z+r1*math.sin(i*math.tau/n)) for i in range(n)]
 b=[pt(x+r2*math.cos(i*math.tau/n),y+h,z+r2*math.sin(i*math.tau/n)) for i in range(n)]
 for j in range(n):
  k=(j+1)%n;face([a[k],b[k],b[j],a[j]],m)
  face([pt(x,y+h,z),b[k],b[j]],m)
def beam(a,b,w,h,m):
 a,b=map(Vector,(a,b));axis=(b-a).normalized();right=axis.cross(pt(0,1,0))
 if right.length<.01:right=pt(1,0,0)
 right.normalize();other=axis.cross(right).normalized()
 rr=[right*w/2+other*h/2,-right*w/2+other*h/2,-right*w/2-other*h/2,right*w/2-other*h/2]
 for j in range(4):k=(j+1)%4;face([a+rr[j],a+rr[k],b+rr[k],b+rr[j]],m)
def mesh(name):
 global verts,faces,uvs
 m=bpy.data.meshes.new(name);m.from_pydata(verts,[],faces);m.update();uv=m.uv_layers.new(name='Painted UV')
 for poly,coords in zip(m.polygons,uvs):
  for j,c in zip(poly.loop_indices,coords):uv.data[j].uv=c
 obj=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(obj);m.materials.append(mat);verts=[];faces=[];uvs=[];return obj
def wall(width,height,holes,side):
 cuts=sorted(set([-width/2,width/2]+[v for lo,hi,_,_ in holes for v in (lo,hi)]))
 for l,t in zip(cuts,cuts[1:]):
  center=(t+l)/2; gaps=sorted([(b,h) for lo,hi,b,h in holes if lo<center<hi]);intervals=[];y=.08
  for g,b in gaps:
   if g>y:intervals.append((y,g))
   y=b
  if y<height:intervals.append((y,height))
  for y0,y1 in intervals:
   if side in ['front','back']:
    zz=3.64 if side=='front' else -3.64;sign=1 if zz>0 else -1
    box(center,(y0+y1)/2,zz,t-l,y1-y0,.16,'siding')
    box(center,(y0+y1)/2,zz-sign*.087,t-l,y1-y0,.014,'wallpaper')
   else:
    xx=3.18 if side=='right' else -3.18;sign=1 if xx>0 else -1
    box(xx,(y0+y1)/2,center,.16,y1-y0,t-l,'siding')
    box(xx-sign*.087,(y0+y1)/2,center,.014,y1-y0,t-l,'wallpaper')
def window(x,z,yaw):
 # A visible window opening with interior curtains behind it. Centre space is clear.
 c,s=math.cos(yaw),math.sin(yaw)
 def b(xx,y,zz,w,h,d,m):box(x+xx*c+zz*s,y,z-xx*s+zz*c,w,h,d,m,yaw)
 for xx in [-.66,.66]:b(xx,1.71,0,.11,1.42,.19,'cream')
 for y in [1.04,2.38]:b(0,y,0,1.44,.11,.2,'cream')
 b(0,1.73,0,.055,1.22,.1,'cream');b(0,1.98,0,1.24,.055,.10,'cream')
 b(0,.95,.04,1.52,.09,.29,'pine')
 b(0,2.51,-.14,1.58,.045,.06,'walnut')
 for sign in (-1,1):
  for k in range(4):
   xx=sign*(.46+.065*k); yy=1.91+.065*math.sin(k)
   b(xx,yy,-.15-.025*(k%2),.095,1.10-.06*k,.035,'curtain')
  px=x+sign*.58*c+.15*s;pz=z-sign*.58*s+.15*c
  cyl(px,.96,pz,.078,.103,.155,'clay',8);cyl(px,1.09,pz,.111,.111,.045,'clay',8)
  cl=pt(px,1.11,pz)
  for n in range(9):
   angle=n*2.4;dr=pt(math.cos(angle),0,math.sin(angle));lat=pt(-dr.z,0,dr.x);tip=cl+dr*(.11+.025*(n%3))+pt(0,.08+.035*(n%4),0);mid=cl.lerp(tip,.5)+pt(0,.045,0)
   face([cl,mid-lat*.041,tip,mid+lat*.041],'foliage')
  if sign>0:
   for n in range(3):
    dx,dz=.05*math.cos(n*2.4),.05*math.sin(n*2.4);cyl(px+dx,1.21,pz+dz,.005,.004,.075,'foliage',5);cyl(px+dx,1.28,pz+dz,.025,.02,.023,'red',7)
def chair(x,z,angle):
 def bit(xx,y,zz,w,h,d,m):
  c,s=math.cos(angle),math.sin(angle);box(x+c*xx+s*zz,y,z-s*xx+c*zz,w,h,d,m,angle)
 bit(0,.54,0,.44,.075,.44,'pine')
 for xx in [-.18,.18]:
  for zz in [-.18,.18]:bit(xx,.32,zz,.052,.43,.052,'walnut')
  bit(xx,.77,-.18,.05,.52,.05,'walnut')
 bit(0,.95,-.18,.44,.16,.055,'pine')
# Dimensions fit the existing parcel and match +Z approach at 4.38 m.
box(0,-.04,0,6.52,.24,7.45,'brick');box(0,.096,0,6.4,.034,7.27,'linoleum')
wall(6.45,2.82,[(-.67,.67,.08,2.29),(-2.72,-1.40,1.04,2.38),(1.40,2.72,1.04,2.38)],'front')
wall(6.45,2.82,[],'back')
wall(7.14,2.82,[(-1.76,-.44,1.04,2.38)],'left')
wall(7.14,2.82,[(.14,1.46,1.04,2.38)],'right')
for x in [-2.06,2.06]:window(x,3.67,0)
window(-3.20,-1.10,-math.pi/2);window(3.20,.80,math.pi/2)
for x in [-3.18,3.18]:
 for z in [-3.64,3.64]:box(x,1.46,z,.17,2.78,.17,'cream')
for x in [-3.17,3.17]:
 box(x,2.76,0,.21,.15,7.49,'cream')
for z in [-3.64,3.64]:
 face([pt(-3.22,2.79,z),pt(3.22,2.79,z),pt(0,4.35,z)],'siding',[(0,0),(1,0),(.5,1)])
 for sg in [-1,1]:beam((sg*3.32,2.72,z),(0,4.37,z),.12,.15,'cream')
for sg in [-1,1]:
 x=sg*3.54
 face([pt(0,4.39,-3.91),pt(0,4.39,3.91),pt(x,2.69,3.91),pt(x,2.69,-3.91)],'roof')
 for kk in range(13):
  z=-3.85+.64*kk;beam((0,4.398,z),(x,2.70,z),.028,.035,'drain')
box(0,4.39,0,.15,.09,7.89,'drain')
box(.96,4.09,-1.7,.44,1.63,.50,'brick');box(.96,4.92,-1.7,.55,.12,.59,'iron')
box(0,2.69,0,6.23,.06,7.16,'pale')
# Covered entry, working hinge and posts outside walking route.
for x in [-.73,.73]:box(x,1.18,3.68,.11,2.26,.19,'cream')
box(0,2.34,3.69,1.56,.14,.2,'cream')
for x in [-1.09,1.09]:
 box(x,1.15,4.56,.095,2.27,.095,'sage')
 beam((x,1.9,4.54),(x,2.42,3.83),.07,.075,'cream')
for z,y in [(3.53,2.61),(4.73,2.34)]:box(0,y,z,2.5,.11,.13,'cream')
face([pt(-1.31,2.65,3.43),pt(1.31,2.65,3.43),pt(1.31,2.37,4.82),pt(-1.31,2.37,4.82)],'roof')
box(0,.04,4.1,2.35,.12,1.07,'stone');box(0,.112,3.99,.88,.02,.49,'rug')
box(-1.03,1.49,3.78,.34,.38,.16,'teal');box(-1.03,1.61,3.88,.24,.032,.04,'iron')
# Wall lamp with enamel shade and glass diffuser.
box(.9,2.06,3.81,.16,.16,.24,'iron');cyl(.9,1.88,3.95,.078,.10,.16,'sun');cyl(.9,2.02,3.95,.17,.065,.105,'iron')
# Front garden strip, fence with gaps and a bench with two boots.
for x in [-2.7,-2.4,-2.1,-1.8]:
 box(x,.4,4.49,.10,.76,.10,'pine')
box(-2.25,.49,4.48,1.06,.09,.07,'sage')
for x in [1.58,2.63]:
 for z in [3.85,4.12]:box(x,.26,z,.074,.45,.07,'walnut')
box(2.10,.48,3.98,1.3,.082,.44,'pine')
for x in [1.70,1.94]:
 cyl(x,.135,4.0,.072,.073,.18,'leather',8);cyl(x,.291,4.0,.078,.078,.026,'walnut',8);box(x,.12,4.10,.132,.082,.175,'leather');cyl(x,.09,4.185,.061,.054,.066,'leather',8)
# Indications of actual domestic life, assembled in one static shell mesh.
# Galley kitchen along the rear wall.
box(-1.43,.57,-3.13,2.7,.91,.64,'teal');box(-1.43,1.05,-3.1,2.81,.075,.71,'cream')
box(-1.45,1.31,-3.51,2.83,.45,.031,'tile')
for x in [-2.37,-1.71,-1.04,-.43]:
 box(x,.59,-2.80,.60,.81,.03,'sage');box(x,.85,-2.765,.14,.026,.038,'iron')
box(-1.47,1.10,-3.00,.59,.032,.43,'iron');box(-1.47,1.119,-3.00,.46,.015,.32,'drain')
cyl(-1.5,1.10,-3.28,.023,.023,.25,'drain',8);box(-1.5,1.34,-3.19,.05,.045,.19,'drain')
box(-.47,1.1,-3.0,.48,.03,.42,'iron');cyl(-.48,1.13,-3.0,.13,.14,.15,'red');cyl(-.48,1.28,-3.0,.15,.115,.033,'iron')
box(-.33,1.21,-3.0,.11,.042,.045,'leather')
box(-2.17,1.99,-3.32,1.02,.58,.41,'cream');box(-2.17,1.99,-3.10,.018,.51,.025,'walnut')
# A refrigerator, crooked magnets, and a photograph on the cupboard.
box(.51,.99,-3.12,.76,1.75,.70,'pale');box(.51,1.36,-2.755,.70,.035,.025,'drain')
box(.78,1.14,-2.725,.043,.24,.048,'iron');box(.51,1.59,-2.74,.28,.25,.024,'photo')
box(.45,1.72,-2.715,.05,.05,.021,'red')
# Kitchen table, chairs, enamel mugs and personal effects.
tx,tz=-1.96,-1.15
for xx in [-.49,.49]:
 for zz in [-.32,.32]:box(tx+xx,.49,tz+zz,.07,.74,.07,'walnut')
box(tx,.89,tz,1.19,.08,.84,'pine');box(tx-.14,.94,tz,.52,.018,.86,'linen')
for dx,dz in [(-.32,.06),(.26,-.1)]:cyl(tx+dx,.95,tz+dz,.059,.069,.11,'ceramic');box(tx+dx+.075,1.013,tz+dz,.043,.045,.036,'cream')
chair(-1.84,-2.02,0);chair(-1.93,-.32,math.pi*.94)
# Sofa-bed and patterned throw on the right, tv stand opposite.
box(2.35,.36,-1.65,1.12,.46,2.72,'walnut');box(2.31,.63,-1.66,.99,.21,2.64,'sofa')
box(2.87,.87,-1.65,.15,.61,2.80,'sofa')
for z in [-2.96,-.32]:box(2.36,.71,z,1.18,.29,.13,'sofa')
box(2.2,.76,-1.81,.91,.052,1.08,'rug')
for z in [-2.44,-.63]:box(2.42,.83,z,.53,.19,.49,'linen',.07)
box(.84,.15,-1.47,1.48,.02,2.13,'rug')
box(-2.71,.48,1.56,.60,.66,1.22,'walnut');box(-2.59,1.06,1.58,.29,.51,.65,'iron')
box(-2.43,1.06,1.58,.02,.40,.52,'dusk')
# A slouched open book and a screwdriver on the kitchen table.
for dx,rise in [(-.054,.008),(.054,.0)]:
 box(-1.59+dx,.957+rise,-1.34,.104,.024,.195,'cream',.15)
box(-2.33,.957,-.90,.16,.024,.036,'ochre',.27)
# Hall rack/toolbag, slippers and framed domestic details.
box(2.91,1.87,2.31,.07,.11,1.43,'pine')
for z,shade in [(1.92,'coat'),(2.46,'red')]:
 box(2.83,1.43,z,.16,.71,.28,shade);box(2.82,1.78,z,.18,.12,.32,shade)
 box(2.75,1.42,z+.17,.10,.52,.11,shade)
for z in [2.02,2.33]:box(2.67,.16,z,.27,.09,.13,'leather')
box(2.83,1.97,-3.49,.55,.49,.055,'walnut');box(2.83,1.97,-3.457,.48,.42,.015,'photo')
box(-2.79,1.87,-3.48,.38,.62,.05,'cream');box(-2.79,1.96,-3.444,.31,.29,.016,'print')
# Pendant and radio, books.
cyl(-1.7,2.29,-.9,.014,.014,.35,'iron',6);cyl(-1.7,2.12,-.9,.275,.073,.18,'teal');cyl(-1.7,2.10,-.9,.145,.152,.04,'sun')
box(2.76,1.55,.0,.47,.05,.61,'pine');box(2.75,1.69,-.02,.28,.23,.36,'walnut')
shell=mesh('HomeShell')
# Door mesh local origin at hinge, facing +Z in Godot.
box(.608,1.16,0,1.216,2.13,.095,'teal')
for xx in [.345,.872]:
 for y,h in [(.68,.72),(1.59,.73)]:box(xx,y,.055,.43,h,.028,'siding')
box(1.06,1.14,.092,.13,.035,.084,'iron');box(1.06,1.14,-.09,.13,.035,.084,'iron')
door=mesh('DoorLeaf')
door.location=tr((-.61,0,3.64))
bpy.ops.object.select_all(action='SELECT');bpy.ops.file.pack_all();bpy.ops.export_scene.gltf(filepath=str(out/'home.glb'),export_format='GLB',export_animations=False,export_yup=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'home.blend'),compress=True)
for obj in [shell,door]:
 obj.data.calc_loop_triangles();print(obj.name,len(obj.data.loop_triangles))
