"""Build the original river launch «Аванс» in Blender 4.5.

Run blender -b --factory-startup -P game/world/source/make_motorboat.py.
Editable parts remain in .blend. The GLB uses one static mesh per paint.
The deck uses the Godot origin and the bow points towards positive Z.
"""
from math import sin, cos, pi
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
BASENAME = 'avans'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0

paints = {}


def paint(name, rgb, rough=.68, metal=.0, glow=0.):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    color = tuple((int(rgb[i:i+2],16)/255.) ** 2.2 for i in (0,2,4)) + (1.,)
    mat.diffuse_color = color
    b = mat.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value = color
    b.inputs['Metallic'].default_value = metal
    b.inputs['Roughness'].default_value = rough
    if name == 'Windshield':
        b.inputs['Alpha'].default_value = .16
        mat.surface_render_method = 'BLENDED'
    if glow:
        b.inputs['Emission Color'].default_value = color
        b.inputs['Emission Strength'].default_value = glow
    paints[name] = mat


paint('Cabin', 'efe0b8', .50)
paint('Petrol', '1c595e', .36, .25)
paint('Float', 'c35c35', .63)
paint('Lettering', 'e8bf6e', .43, .37)
paint('Teak', 'a26b44')
paint('Chrome', 'c0b9a8', .31, .62)
paint('Rubber', '2c383a', .62)
paint('Windshield', '487380', .24, .27)
paint('Lamp', 'ffbf66', .23, .15, 1.6)


def coord(at):
    return Vector((at[0], -at[2], at[1]))


def finish(label, shade, bevel=0.):
    item = bpy.context.object
    item.name = label
    item.data.materials.append(paints[shade])
    if bevel > 0:
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        edge = item.modifiers.new('Chamfer','BEVEL')
        edge.width = bevel
        edge.segments = 2
    return item


def box(name, at, size, shade, bevel=.008):
    bpy.ops.mesh.primitive_cube_add(size=1., location=coord(at))
    bpy.context.object.scale = tuple(abs(v) for v in coord(size))
    return finish(name, shade, bevel)


def rod(name, a, b, radius, shade='Chrome', sides=10):
    delta = coord(b) - coord(a)
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=radius, depth=delta.length,
                                        location=(coord(a)+coord(b)) / 2)
    bpy.context.object.rotation_euler = delta.to_track_quat('Z', 'Y').to_euler()
    return finish(name, shade)


def ring(name, at, radius, thickness, shade, axis=(0,0,1)):
    bpy.ops.mesh.primitive_torus_add(major_radius=radius,minor_radius=thickness,major_segments=20,
                                    minor_segments=7, location=coord(at))
    bpy.context.object.rotation_euler=coord(axis).to_track_quat('Z','Y').to_euler()
    return finish(name,shade)


def shell(name, rows, shade):
    vertices = []
    faces = []
    # Width narrows at the bow, while the sheer line rises by 28 cm.
    for depth, scale, rise in rows:
        for side in [-1.,1.]:
            for z, w in outline:
                vertices.append(coord((w * side * scale, depth + max(0., z-1.8)**2 * rise, z)))
    n=len(outline)
    for j in range(len(rows)-1):
        below=2*n*j
        for i in range(n-1):
            for side in [0,1]:
                k=below+side*n+i
                faces.append((k, k+1, k+1+2*n, k+2*n))
        for end in [0,n-1]:
            k=below+end
            faces.append((k, k+n, k+3*n, k+2*n))
    for layer in [0,2*n*(len(rows)-1)]:
        for j in range(n-1):
            k=layer+j
            faces.append((k, k+1, k+n+1, k+n))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    finish(name,shade)


outline=[(-3.64,1.28),(-3.41,1.50),(-2.41,1.59),(-.52,1.64),(1.61,1.63),
         (2.57,1.51),(3.31,1.18),(3.98,.66),(4.41,.09)]
shell('Keel',[(-1.15,.58,.033),(-.69,.85,.046),(-.60,.88,.052)],'Float')
shell('Hull',[(-.61,.864,.052),(-.27,.969,.054),(-.19,.99,.054)],'Petrol')
shell('Gold stripe',[(-.25,.986,.054),(-.195,1.002,.054)],'Lettering')
shell('Gunwale',[(-.20,.99,.054),(-.066,1.02,.054)],'Cabin')
shell('Rub strip',[(-.085,1.02,.054),(-.02,1.038,.054)],'Rubber')
shell('Teak deck',[(-.027,1.01,.054),(.0,1.,.054)],'Teak')
for i in range(-7,8):
    box('Deck caulking',(i*.18,.002,-.65),(.012,.004,5.89),'Rubber',0.)
for side in [-1.,1.]:
    # Open stern and generous side boarding gap.
    for j in [0,1,3,4,5,6,7,8]:
        z,w=outline[j]
        x=side*w*.975
        y=max(0.,z-1.8)**2*.054
        rod('Stanchion',(x,y,z),(x,y+.62,z),.025)
        if j in (0,3,4,5,6,7):
            z1,w1=outline[j+1]
            x1=side*w1*.975
            y1=max(0.,z1-1.8)**2*.054
            for s in [.34,.62]:
                rod('Bow rail',(x,y+s,z),(x1,y1+s,z1),.024 if s>.5 else .014)
        if j in [1,3,5]:
            f = x*1.114
            rod('Fender rope',(x,y+.39,z),(f,y-.22,z),.020,'Cabin')
            rod('Fender',(f,y-.14,z),(f,y-.58,z),.092,'Cabin')
            rod('Fender cap',(f,y-.15,z),(f,y-.23,z),.096,'Petrol')
    box('Seat pedestal',(side*1.12,.20,-.17),(.44,.40,1.17),'Cabin',.024)
    box('Seat cushion',(side*1.12,.44,-.17),(.55,.13,1.26),'Float',.032)
    box('Seat backrest',(side*1.34,.66,-.17),(.13,.51,1.26),'Cabin',.015)
    for i in range(6):
        box('Upholstery seam',(side*1.12,.505,-.69+.2*i),(.48,.008,.012),'Lettering',0.)
    for z in [-.74,1.97]:
        rod('Canopy support',(side*1.27,.02,z),(side*1.23,2.24,z-.13),.058,'Cabin')
        rod('Polished strut',(side*1.27,.50,z),(side*1.23,2.25,z-.13),.029,'Chrome')
    box('Sunshade trim',(side*1.34,2.23,.64),(.085,.14,3.26),'Lettering',.016)
    box('Running light',(side*1.32,2.34,1.75),(.12,.12,.31),'Lamp',.022)
    box('Fanlight',(side*.608,1.42,1.94),(1.13,.85,.05),'Windshield',.011)
    for y in [1.045,1.865]:
        rod('Windscreen frame',(side*.025,y,1.94),(side*1.22,y,1.94),.041,'Cabin')
    box('Side moulding',(side*1.52,.089,.76),(.11,.16,2.48),'Petrol',.008)
box('Wheelhouse',(0,.52,1.77),(2.48,1.04,.52),'Cabin',.038)
box('Trim',(0,1.03,1.71),(2.55,.12,.73),'Teak',.026)
box('Chart console',(0,.84,1.395),(1.17,.51,.31),'Rubber',.07)
box('Summer awning',(0,2.27,.65),(2.71,.132,3.22),'Petrol',.061)
box('Canopy rail',(0,2.17,.70),(2.45,.078,3.09),'Cabin',.024)
box('Ceiling lantern',(0,2.10,.63),(.64,.10,.32),'Lamp',.026)
rod('Canopy crown',(0,1.09,1.94),(0,2.18,1.94),.046,'Cabin')
rod('Antenna',(0,2.32,1.74),(0,2.98,1.74),.038)
rod('Beacon',(0,2.93,1.74),(0,3.09,1.74),.11,'Lamp')
rod('Horn',(0,2.72,1.65),(0,2.72,2.15),.069,'Cabin')
rod('Horn flare',(0,2.72,2.13),(0,2.72,2.22),.12,'Lettering')
rod('Horn mouth',(0,2.72,2.21),(0,2.72,2.23),.091,'Rubber')
for j in range(3):
    x=(j-1)*.25
    rod('Instrument',(x,1.14,1.50),(x,1.14,1.39),.105,'Rubber',16)
    rod('Dial',(x,1.14,1.39),(x,1.14,1.38),.084,'Cabin',16)
    rod('Needle',(x,1.14,1.372),(x-.044,1.18,1.372),.008,'Float')
rod('Wheel spindle',(0,.92,1.37),(0,.92,1.064),.05,'Chrome')
ring('Helm',(0,.92,1.065),.232,.022,'Rubber')
for a in range(3):
    rod('Spoke',(0,.92,1.06),(.228*cos(a*2*pi/3),.92+.228*sin(a*2*pi/3),1.06),.014,'Chrome')
for side in [-1.,1.]:
    rod('Cleat',(.49*side,.14,3.09),(.49*side,.27,3.09),.055,'Chrome')
    rod('Cleat',(.49*side-.19,.25,3.09),(.49*side+.19,.25,3.09),.052,'Chrome')
    ring('Lifebuoy',(side*1.42,.64,.05),.271,.060,'Float',(1,0,0))
    for angle in range(4):
        rod('Buoy band',(side*1.42,.64+.27*cos(angle*pi/2-.13),.05+.27*sin(angle*pi/2-.13)),
            (side*1.42,.64+.27*cos(angle*pi/2+.13),.05+.27*sin(angle*pi/2+.13)),.066,'Cabin')
box('Bow panel',(0,.49,2.039),(1.62,.44,.075),'Petrol',.028)
for x in [-.52,.52]:
    box('Stern vent',(x,-.34,-3.61),(.50,.28,.10),'Rubber',.021)
    for s in [-1,0,1]:
        box('Stern grille',(x,-.34+.071*s,-3.68),(.40,.022,.037),'Chrome',0.)

# Keep the editable Blender file independent of the game-facing optimisation.
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'source'/(BASENAME+'.blend')),compress=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.convert(target='MESH')
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.join()
bpy.context.object.name='Avans'
bpy.ops.export_scene.gltf(filepath=str(ROOT/'models'/(BASENAME+'.glb')),export_format='GLB',
                           export_yup=True,export_animations=False,export_cameras=False,export_lights=False)
