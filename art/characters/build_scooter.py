"""Collapsible kick scooter for the hero. Blender 4.5, metre-scale XY ground plane."""
from pathlib import Path
from math import sin, cos, pi, tau
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / "game" / "characters" / "meshes"
TEAL, BLUE, GLINT = "0B949D", "17415A", "5AC7BD"
GOLD, TOAST = "FFC34E", "C17126"
DARK, GRIP, TIRE = "292D36", "404455", "24272B"
STEEL, SILVER, OFFWHITE = "899B9E", "C4D1CB", "F1E3C3"
RED, EMBER = "D84C32", "FF7542"
FRONT, BACK, AXLE, RAD = .455, -.439, .425, .091


def tint(code, shade=1.0):
    return tuple(min(1., int(code[k:k+2], 16)/255*shade) for k in (0,2,4)) + (1.,)


def material():
    mat = bpy.data.materials.new("Эмаль, алюминий, резина")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    source = nodes.new("ShaderNodeVertexColor")
    source.layer_name = "Paint"
    shader = nodes.get("Principled BSDF")
    shader.inputs["Metallic"].default_value = .19
    shader.inputs["Roughness"].default_value = .59
    mat.node_tree.links.new(source.outputs["Color"], shader.inputs["Base Color"])
    return mat


class Part:
    """One shared, painted surface per animated group."""
    def __init__(self, name, parent, origin):
        self.origin = Vector(origin)
        self.object = bpy.data.objects.new(name, bpy.data.meshes.new(name))
        if parent:
            self.object.parent = parent.object
            self.object.location = self.origin - parent.origin
        else:
            self.object.location = self.origin
        bpy.context.collection.objects.link(self.object)
        self.verts, self.faces, self.colors, self.smooth = [], [], [], []

    def point(self, p):
        self.verts.append(tuple(Vector(p) - self.origin))
        return len(self.verts) - 1

    def face(self, indices, code, shade=1., soft=False):
        self.faces.append(tuple(indices))
        self.colors.append(tint(code, shade))
        self.smooth.append(soft)

    def rings(self, rows, code, soft, caps=True, wrap=False):
        n = len(rows[0])
        if caps:
            self.face(reversed(rows[0]), code, .79)
        for a,b in zip(rows, rows[1:] + ([rows[0]] if wrap else [])):
            for i in range(n):
                j = (i+1) % n
                self.face((a[i], a[j], b[j], b[i]), code, soft=soft)
        if caps:
            self.face(rows[-1], code, 1.05)

    def tube(self, a,b,r,code,n=10,end=None):
        a, b = Vector(a), Vector(b)
        axis = (b-a).normalized()
        x = axis.orthogonal().normalized()
        y = axis.cross(x)
        rows = []
        for p, radius in [(a,r),(b,r if end is None else end)]:
            rows.append([self.point(p+radius*(x*cos(i*tau/n)+y*sin(i*tau/n))) for i in range(n)])
        self.rings(rows,code,True)

    def bead(self, points, radius, code):
        for p,q in zip(points, points[1:]):
            self.tube(p,q,radius,code,n=7)

    def box(self, center, dims, code, corner=.003, angle=0):
        cx,cy,cz = center
        w,l,h = (d*.5 for d in dims)
        c = min(corner,w*.61,l*.61)
        v = [(w-c,l),(-w+c,l),(-w,l-c),(-w,-l+c),
             (-w+c,-l),(w-c,-l),(w,-l+c),(w,l-c)]
        rows = [[self.point((cx+x*cos(angle)-y*sin(angle),cy+x*sin(angle)+y*cos(angle),cz+z))
                 for x,y in v] for z in [-h,h]]
        self.rings(rows,code,False)

    def wheel_ring(self, y, code, cross_section, n=36):
        # Revolve a profile around the wheel axle, including the rim's sidewall.
        rows = []
        for i in range(n):
            a = tau*i/n
            rows.append([self.point((x,y+r*cos(a),RAD+r*sin(a))) for x,r in cross_section])
        self.rings(rows,code,True,False,True)

    def finish(self, mat):
        mesh = self.object.data
        mesh.from_pydata(self.verts,[],self.faces)
        mesh.update()
        mesh.materials.append(mat)
        layer = mesh.color_attributes.new(name="Paint",type="BYTE_COLOR",domain="CORNER")
        mesh.color_attributes.active_color_index = 0
        for face, color, soft in zip(mesh.polygons,self.colors,self.smooth):
            face.use_smooth = soft
            for k in face.loop_indices:
                layer.data[k].color_srgb = color
        assert not mesh.validate(), "Invalid mesh in " + self.object.name


def wheel(name, root, y):
    p = Part(name, root, (0,y,RAD))
    p.wheel_ring(y,TIRE,[
        (.016,.065),(.021,.073),(.021,.082),(.016,.089),(.008,.091),
        (-.008,.091),(-.016,.089),(-.021,.082),(-.021,.073),(-.016,.065)])
    p.wheel_ring(y,GOLD,[(.018,.059),(.019,.064),(.017,.068),(-.017,.068),(-.019,.064),(-.018,.059)],32)
    p.wheel_ring(y,DARK,[(.013,.053),(.016,.059),(-.016,.059),(-.013,.053)],32)
    p.tube((-.028,y,RAD),(.028,y,RAD),.021,BLUE,20)
    for side in [-1,1]:
        p.tube((side*.025,y,RAD),(side*.029,y,RAD),.014,STEEL,12)
    for i in range(5):
        a = tau*i/5
        p.tube((0,y+.014*cos(a),RAD+.014*sin(a)),(0,y+.059*cos(a+.34),RAD+.059*sin(a+.34)),
               .008, SILVER if i!=2 else RED, 7,.006)
    for k in [0,1,2,16,17]:
        a, b = tau*k/36, tau*(k+1)/36
        for side in [-1,1]:
            p.tube((side*.021,y+.077*cos(a),RAD+.077*sin(a)),
                   (side*.021,y+.077*cos(b),RAD+.077*sin(b)),.0026, OFFWHITE,6)
    return p


def deck():
    p = Part("Deck",None,(0,AXLE,.126))
    p.box((0,-.017,.077),(.158,.675,.052),TEAL,.042)
    p.box((0,-.013,.104),(.143,.625,.011),GRIP,.037)
    for side in [-1,1]:
        p.box((side*.078,-.012,.077),(.01,.576,.017),GOLD)
        p.box((side*.08,.127,.077),(.009,.21,.019),RED)
        p.tube((side*.062,.216,.088),(side*.025,.416,.172),.019,TEAL,n=13)
        p.tube((side*.064,-.287,.081),(side*.039,BACK,RAD),.014,BLUE)
        for x in [.245,.177,-.212,-.271]:
            p.tube((side*.051,x,.104),(side*.051,x,.112),.005,SILVER,n=8)
    for i in range(12):
        p.box((.0,.232-.043*i,.11),(.098,.007,.0024),DARK)
    for i in range(3):
        p.box((.0,-.205+.029*i,.112),(.113,.012,.003),GOLD if i==1 else RED,angle=.229)
    for i in range(9):
        p.box((-.004+i*.004,.162+.006*i,.112),(.009,.009,.003),OFFWHITE)
    p.tube((0,.295,.06),(0,AXLE,.167),.036,BLUE,16)
    p.tube((0,AXLE,.104),(0,AXLE,.191),.042,TEAL,18)
    p.tube((0,AXLE,.17),(0,AXLE,.184),.046,GOLD,18)
    p.tube((-.047,BACK,RAD),(.047,BACK,RAD),.009,STEEL,12)
    for s in [-1,1]:
        p.tube((s*.037,BACK,RAD),(s*.049,BACK,RAD),.013,SILVER,6)
    # The rear guard doubles as the foot brake.
    rows = []
    for i in range(19):
        t = .18 + 2.28*i/18
        rows.append([p.point((x,BACK+r*cos(t),RAD+r*sin(t))) for x,r in [
            (.030,.099),(.032,.108),(.025,.112),(-.025,.112),(-.032,.108),(-.030,.099)]])
    p.rings(rows,RED,True)
    p.box((0,BACK+.01,.205),(.062,.068,.009),DARK,.009)
    for i in range(4):
        p.box((0,BACK-.014+i*.016,.211),(.052,.005,.005),GRIP)
    p.box((0,BACK-.087,.162),(.056,.017,.024),BLUE)
    p.box((0,BACK-.095,.163),(.046,.009,.016),EMBER)
    return p


def fork():
    p = Part("Fork",None,(0,AXLE,.126))
    p.tube((-.047,FRONT,RAD),(.047,FRONT,RAD),.009,SILVER,10)
    for s in [-1,1]:
        p.tube((s*.034,FRONT,RAD),(s*.03,AXLE,.194),.014,GOLD)
        p.tube((s*.038,FRONT,RAD),(s*.05,FRONT,RAD),.012,STEEL,6)
    p.tube((-.041,AXLE,.208),(.041,AXLE,.208),.028,BLUE,14)
    p.tube((-.043,AXLE,.208),(.043,AXLE,.208),.012,SILVER,8)
    return p


def column(fork):
    p = Part("Bar",fork,(0,AXLE,.208))
    def point(z):
        return (0,AXLE-(z-.208)*.100,z)
    for z0,z1,r,color in [
        (.218,.74,.023,TEAL),(.224,.27,.029,BLUE),(.25,.275,.03,GOLD),
        (.276,.282,.024,SILVER),(.321,.336,.024,GLINT),(.545,.628,.024,BLUE),
        (.564,.593,.025,RED),(.632,.645,.0245,OFFWHITE),(.723,.777,.027,GOLD),
        (.769,1.045,.0175,SILVER),(.784,.811,.019,STEEL),(1.001,1.07,.022,BLUE)]:
        p.tube(point(z0),point(z1),r,color,n=16)
    p.box((.029,.398,.26),(.016,.024,.104),RED)
    p.box((.028,.351,.747),(.016,.043,.03),TOAST)
    p.box((0,.392,.896),(.043,.027,.035),BLUE)
    p.box((0,.407,.896),(.039,.008,.028),OFFWHITE)
    p.tube((-.255,.34,1.061),(.255,.34,1.061),.015,TEAL,16)
    for side in [-1,1]:
        p.tube((side*.129,.34,1.061),(side*.26,.34,1.061),.021,DARK,16)
        p.tube((side*.124,.34,1.061),(side*.14,.34,1.061),.024,GOLD,14)
        p.tube((side*.247,.34,1.061),(side*.26,.34,1.061),.023,RED,14)
        for k in range(5):
            x = side*(.151+.02*k)
            p.tube((x,.34,1.061),(x+.007*side,.34,1.061),.022,GRIP,12)
    p.tube((.106,.34,1.061),(.112,.397,1.045),.009,BLUE)
    p.tube((.108,.39,1.045),(.213,.385,1.045),.006,STEEL)
    p.bead([(.111,.396,1.045),(.083,.439,.991),(.054,.484,.888),(.02,.49,.773),
            (-.008,.471,.648),(-.021,.407,.387),(-.018,.4,.233)],.003,DARK)
    p.tube((-.102,.34,1.061),(-.102,.34,1.091),.009,STEEL)
    p.tube((-.102,.34,1.084),(-.102,.34,1.099),.021,GOLD,16,.015)
    return p


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    body, front = deck(), fork()
    groups = [body, front, column(front), wheel("FrontWheel",front,FRONT), wheel("RearWheel",body,BACK)]
    shared = material()
    for part in groups:
        part.finish(shared)
        part.object.select_set(True)
    bpy.context.view_layer.objects.active = body.object
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"samokat.blend"),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/"samokat.glb"),export_format="GLB",
                              export_yup=True,export_animations=False,export_vertex_color="MATERIAL")


if __name__ == "__main__":
    main()
