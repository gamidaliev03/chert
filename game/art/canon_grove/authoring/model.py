"""Blender 4.5: blender -b -P model.py -- TEXTURE_DIR OUTPUT_DIR."""
import math,random,sys,json
from pathlib import Path
import bpy
from mathutils import Vector
src,out=map(lambda x:Path(x).resolve(),sys.argv[sys.argv.index('--')+1:]);out.mkdir(exist_ok=True,parents=True)
up=Vector((0,0,1))
def vec(x,y,z):return Vector((x,y,z))
def horizontal(a):return vec(math.cos(a),math.sin(a),0)
class Surface:
 def __init__(self):self.vertices=[];self.faces=[];self.uv=[];self.radii=[]
 def face(self,indices,uvs):self.faces.append(indices);self.uv.append(uvs)
 def points(self,vs):
  n=len(self.vertices);self.vertices.extend([tuple(v) for v in vs]);return n
 def tube(self,path,radii,sides,rng):
  height=0;phase=rng.uniform(0,2*math.pi);scale=[rng.uniform(.92,1.07) for _ in range(sides)]
  ref=horizontal(phase);prev=0;ring=None
  for i,p in enumerate(path):
   axis=(path[min(i+1,len(path)-1)]-path[max(0,i-1)]).normalized()
   if abs(ref.dot(axis))>.95:ref=up if abs(axis.z)<.9 else vec(1,0,0)
   right=(ref-axis*ref.dot(axis)).normalized();back=axis.cross(right).normalized()
   if i:height+=(p-path[i-1]).length
   n=self.points([p+(right*math.cos(j*math.tau/sides)+back*math.sin(j*math.tau/sides))*radii[i]*scale[j] for j in range(sides)])
   self.radii.extend([radii[i]]*sides)
   if ring is not None:
    for j in range(sides):
     jj=(j+1)%sides
     self.face((ring+j,ring+jj,n+jj,n+j),[(j/sides,prev*.65),((j+1)/sides,prev*.65),((j+1)/sides,height*.65),(j/sides,height*.65)])
   prev=height;ring=n
  self.face(tuple(n+j for j in range(sides)),[(.5+.35*math.cos(j*math.tau/sides),.5+.35*math.sin(j*math.tau/sides)) for j in range(sides)])
 def spray(self,base,tip,width,tilt,rng):
  axis=(tip-base);side=axis.normalized().cross(up)
  if side.length<.09:side=horizontal(rng.random()*math.tau)
  side.normalize();other=axis.normalized().cross(side).normalized()
  side=side*math.cos(tilt)+other*math.sin(tilt);mid=base+axis*.54
  ridge=up*(axis.length*rng.uniform(.07,.14))
  tab=rng.randrange(2);uv=lambda u,v:((tab+.02+.96*u)/2,.02+.96*v)
  # A folded six-triangle spray changes pitch at the rachis.
  p=self.points([base-side*width*.55,base+side*width*.55,mid-side*width*.57,mid+ridge,mid+side*width*.57,tip-side*width*.47,tip+side*width*.47])
  for ids,uc in [((0,1,3),[(0,0),(1,0),(.5,.53)]),((0,3,2),[(0,0),(.5,.53),(0,.53)]),((1,4,3),[(1,0),(1,.53),(.5,.53)]),((2,3,5),[(0,.53),(.5,.53),(0,1)]),((3,6,5),[(.5,.53),(1,1),(0,1)]),((3,4,6),[(.5,.53),(1,.53),(1,1)])]:
   self.face(tuple(p+i for i in ids),[uv(*v) for v in uc])
 def object(self,name,material,smooth):
  m=bpy.data.meshes.new(name);m.from_pydata(self.vertices,[],self.faces);m.update();uv=m.uv_layers.new(name='AtlasUV')
  for poly,coords in zip(m.polygons,self.uv):
   poly.use_smooth=smooth
   for li,co in zip(poly.loop_indices,coords):uv.data[li].uv=co
  if self.radii:
   attr=m.color_attributes.new(name='Bark tone',type='BYTE_COLOR',domain='POINT')
   for j,rad in enumerate(self.radii):
    t=max(.18,min(1,rad/.065)) if name.startswith('birch') else max(.65,min(1,rad/.038))
    attr.data[j].color=(t,t*.98,t*.93,1)
  o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o);m.materials.append(material);return o
def material(species,part):
 name=species+'_'+part
 mat=bpy.data.materials.new(name);mat.use_nodes=True
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.88
 tx=nt.nodes.new('ShaderNodeTexImage');tx.image=bpy.data.images.load(str(src/(name+'.png')));tx.image.name=name
 nt.links.new(tx.outputs['Color'],bs.inputs['Base Color'])
 if part=='bark':
  vc=nt.nodes.new('ShaderNodeVertexColor');vc.layer_name='Bark tone'
  blend=nt.nodes.new('ShaderNodeMixRGB');blend.blend_type='MULTIPLY';blend.inputs['Fac'].default_value=1.
  nt.links.new(vc.outputs['Color'],blend.inputs[1]);nt.links.new(tx.outputs['Color'],blend.inputs[2]);nt.links.new(blend.outputs[0],bs.inputs['Base Color'])
 if part=='sprays':
  nt.links.new(tx.outputs['Alpha'],bs.inputs['Alpha']);mat.surface_render_method='DITHERED'
  mat.alpha_threshold=.43
 return mat
def linear(path,t):
 f=t*(len(path)-1);i=min(len(path)-2,int(f));return path[i].lerp(path[i+1],f-i)
def birch(wood,leaf,r):
 h=10.4
 def spine(t):return vec(.47*math.sin(t*4.1)-.13*t,.29*math.sin(t*5.8)+.35*t,h*t)
 path=[spine(i/12) for i in range(13)]
 wood.tube(path,[.207*(1-i/12)**.85+.014+(.075 if i==0 else 0) for i in range(13)],9,r)
 forkroot=spine(.35);fork=[forkroot+vec(1.65*t+.13*math.sin(t*6),-.65*t+.13*math.sin(t*4),5.65*t) for t in [i/8 for i in range(9)]]
 wood.tube(fork,[.109*(1-i/8)**.9+.011 for i in range(9)],7,r)
 for stem,count,isfork in [(path,22,False),(fork,12,True)]:
  for j in range(count):
   tt=(.32+.65*(j+.3)/count) if not isfork else (.18+.79*(j+.3)/count)
   p=linear(stem,tt);a=j*2.39996+(1.4 if isfork else .15)+r.uniform(-.27,.27);d=horizontal(a);side=horizontal(a+math.pi/2)
   depth=1-(p.z/h)
   length=(1.05+depth*3.9)*r.uniform(.83,1.15);rise=length*r.uniform(.35,.69);twist=r.uniform(-.28,.28)*length
   arm=[p,p+d*length*.26+up*rise*.38,p+d*length*.59+side*twist*.4+up*rise*.86,p+d*length+side*twist+up*rise]
   rad=.018+depth*.071;wood.tube(arm,[rad,rad*.78,rad*.51,.009],5,r)
   for k in range(6):
    side_sign=(-1 if k%2 else 1);bt=.20+.71*k/5;origin=linear(arm,bt);angle=a+side_sign*(r.uniform(.64,1.16) if k<5 else .42)
    outward=horizontal(angle);seg=length*r.uniform(.29,.47)+.27;peak=origin+outward*seg*.59+up*r.uniform(.12,.42);last=origin+outward*seg+up*r.uniform(-.24,.24)
    if k in (1,4):wood.tube([origin,peak,last],[.019,.010,.005],3,r)
    for si in (-1,0,1):
     root=peak.lerp(last,r.uniform(.05,.72));direction=horizontal(angle+si*r.uniform(.56,1.0))
     tail=root+direction*r.uniform(.48,1.02)+up*r.uniform(-1.02,.09)
     leaf.spray(root,tail,r.uniform(.68,1.06),r.uniform(-.7,.7),r)
 # A few old twigs below the live canopy expose bark and break symmetry.
 for a,t in [(1.6,.24),(4.1,.29)]:
  p=spine(t);d=horizontal(a);wood.tube([p,p+d*.43+up*.23,p+d*.67+up*.25],[.053,.029,.012],5,r)
def pine(wood,leaf,r):
 h=12.7
 def spine(t):return vec(-.24*math.sin(t*5)+.16*t,.18*math.sin(t*6),h*t)
 path=[spine(i/13) for i in range(14)];wood.tube(path,[.28*(1-i/13)**.88+.018+(.10 if i==0 else 0) for i in range(14)],9,r)
 for level in range(11):
  t=.29+.665*level/10
  cnt=6 if level in (1,2,4,5) else 5 if level<8 else 4
  for j in range(cnt):
   if (level in (0,3,6) and j in (1,2)) or (level==0 and j==3): continue
   a=level*1.71+j*math.tau/cnt+r.uniform(-.22,.22);d=horizontal(a);sd=horizontal(a+math.pi/2)
   p=spine(t+r.uniform(-.015,.015));l=(.58+3.15*(1-(level/10)**1.18))*r.uniform(.75,1.1)*(1+.09*math.cos(a-.6))
   dy=r.uniform(-.22,.22)*l;lift=r.uniform(.35,.68) if level<9 else .8
   arm=[p,p+d*l*.3-up*.13,p+d*l*.63+sd*dy*.5+up*.03,p+d*l+sd*dy+up*lift]
   rad=.025+(1-t)*.077;wood.tube(arm,[rad,rad*.74,rad*.38,.014],6,r)
   for k in range(6):
    u=.19+.70*(k//2)/2;sgn=-1 if k%2 else 1;origin=linear(arm,u);ang=a+sgn*r.uniform(.48,1.07);dd=horizontal(ang)
    le=(.29+.23*l)*(1.20-u*.48);kink=origin+dd*le*.60+up*.06;end=origin+dd*le+up*(.18+r.random()*.19)
    if k in (0,3):wood.tube([origin,kink,end],[.018,.010,.005],3,r)
    for v in (-1,1):
     f=kink.lerp(end,r.uniform(.08,.48));dd2=horizontal(ang+v*r.uniform(.20,.62));extent=(.62+.18*l)*r.uniform(.8,1.18)
     leaf.spray(f,f+dd2*extent+up*r.uniform(.06,.48),extent*r.uniform(.86,1.05),r.uniform(-.48,.48),r)
   tip=arm[-2].lerp(arm[-1],.68);leaf.spray(tip,tip+d*(.65+.14*l)+up*.46,.76,r.uniform(-.16,.16),r)
 for j in range(5):
  p=spine(.97);dd=horizontal(j*2.4);leaf.spray(p,p+dd*.45+up*.61,.45,r.uniform(-.3,.3),r)
 for a,t,le in [(1.1,.16,.63),(4.6,.20,.85),(2.7,.23,1.19),(5.6,.28,.66)]:
  p=spine(t);d=horizontal(a);wood.tube([p,p+d*le*.56-up*.05,p+d*le+up*.25],[.06,.035,.012],5,r)
reports={}
bpy.ops.wm.read_factory_settings(use_empty=True)
for species,generator,seed in [('birch',birch,2701),('pine',pine,748)]:
 wood=Surface();leaf=Surface();generator(wood,leaf,random.Random(seed))
 objects=[wood.object(species+'_wood',material(species,'bark'),True),leaf.object(species+'_foliage',material(species,'sprays'),False)]
 bpy.ops.object.select_all(action='DESELECT')
 for ob in objects:ob.select_set(True)
 bpy.context.view_layer.objects.active=objects[0]
 bpy.ops.export_scene.gltf(filepath=str(out/(species+'.glb')),export_format='GLB',use_selection=True,export_apply=True,export_texcoords=True,export_normals=True,export_yup=True,export_animations=False)
 stats={}
 allvs=[v for o in objects for v in [i.co for i in o.data.vertices]]
 for o in objects:
  o.data.calc_loop_triangles();stats[o.name]=len(o.data.loop_triangles)
 stats['metres_xyz_blender']=[round(max(v[j] for v in allvs)-min(v[j] for v in allvs),2) for j in range(3)]
 reports[species]=stats
print('TREE_STATS '+json.dumps(reports))
if '--' in sys.argv:
 for obj in bpy.context.scene.objects:
  obj.location.x = -5.5 if obj.name.startswith('birch_') else 5.5
 bpy.ops.file.pack_all()
 bpy.ops.wm.save_as_mainfile(filepath=str(out/'grove_source.blend'),compress=True)
