"""Blender source for the wire basket, four caster assemblies and footboards.

The road is Blender XY. +Y points forwards and becomes -Z on Godot import.
Each moving group owns one indexed, vertex-painted surface.
"""
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
from build_scooter import Part, material

OUT = HERE.parents[1] / "game" / "characters" / "meshes"
TAU = math.tau
HALF_TRACK, HALF_BASE, RADIUS = .33, .485, .128
SILVER, WIRE, SHADE = "D0DFE0", "95B3BC", "526C7A"
SUN, GOLD, CREAM = "FFD466", "E9A037", "FFF0C5"
ORANGE, RED, CHERRY = "FF7430", "D94C2C", "98302B"
BLUE, DEEP, AQUA = "217CA4", "173E58", "39B8B6"
BLACK, GRIP, TIRE = "192631", "3C454F", "252B35"


def pipe(part, points, r, color, sides=8, loop=False):
    """Parallel transport yields clean joins without internal end caps."""
    path = [Vector(p) for p in points]
    section, across = [], None
    for k, p in enumerate(path):
        before = path[k-1] if loop else path[max(k-1, 0)]
        after = path[(k+1) % len(path)] if loop else path[min(k+1,len(path)-1)]
        tangent = (after-before).normalized()
        if across is None:
            across = Vector((0,0,1)) if abs(tangent.z)<.1 else tangent.orthogonal().normalized()
        across = (across - tangent * across.dot(tangent)).normalized()
        height = tangent.cross(across)
        section.append([part.point(p+r*(math.cos(i*TAU/sides)*across+math.sin(i*TAU/sides)*height))
                        for i in range(sides)])
    part.rings(section,color,True,not loop,loop)


def perimeter(part, width, rear, front, z, r, color, corner=.044):
    corners = [(width-corner, front-corner), (-width+corner, front-corner),
               (-width+corner,rear+corner), (width-corner,rear+corner)]
    points = []
    for j,(x,y) in enumerate(corners):
        for k in range(5):
            a = (j+k/4)*TAU/4
            points.append((x+math.cos(a)*corner,y+math.sin(a)*corner,z))
    pipe(part, points, r, color, 10 if r > .011 else 7, True)


def tire(parent, name, x, y):
    part = Part(name, parent, (x,y,RADIUS))

    def revolve(profile, code, n=28):
        rings = []
        for i in range(n):
            a = i*TAU/n
            rings.append([part.point((x+w,y+r*math.cos(a),RADIUS+r*math.sin(a))) for w,r in profile])
        part.rings(rings,code,True,False,True)

    revolve([(.032,.085),(.036,.102),(.033,.117),(.022,.126),(.011,.128),
             (-.011,.128),(-.022,.126),(-.033,.117),(-.036,.102),(-.032,.085)],TIRE,32)
    revolve([(.031,.070),(.032,.088),(.026,.092),(-.026,.092),(-.032,.088),(-.031,.070)],SILVER,28)
    revolve([(.022,.063),(.024,.071),(-.024,.071),(-.022,.063)],CHERRY,24)
    for i in range(6):
        c, s = math.cos(i*TAU/6), math.sin(i*TAU/6)
        part.tube((x,y+.018*c,RADIUS+.018*s),(x,y+.066*c,RADIUS+.066*s),
                  .017, RED if i else CREAM, 8, .010)
    part.tube((x-.034,y,RADIUS),(x+.034,y,RADIUS),.034,DEEP,16)
    for side in (-1,1):
        part.tube((x+side*.03,y,RADIUS),(x+side*.038,y,RADIUS),.022,SILVER,14)
        # One valve near the sidewall is deliberately asymmetric for rotation.
        part.tube((x+side*.028,y+.077,RADIUS),(x+side*.034,y+.077,RADIUS),.005,BLACK,8)
    return part


def bearing(parent, x, y, front):
    suffix = ("Front" if front else "Rear") + ("L" if x<0 else "R")
    parent.tube((x,y,.277),(x,y,.325),.046,DEEP,16)
    parent.tube((x,y,.272),(x,y,.281),.043,SILVER,16)
    parent.tube((x,y,.252),(x,y,.277),.035,GOLD,16)
    caster = Part("Caster"+suffix, parent, (x,y,RADIUS)) if front else parent
    caster.box((x,y,.263),(.135,.075,.022),BLUE,.014)
    for side in (-1,1):
        u = x+side*.053
        caster.tube((u,y,.266),(u,y,RADIUS),.019,BLUE,10,.021)
        caster.tube((u,y-.014,.245),(u,y-.014,.139),.007,SILVER,7)
        caster.tube((u,y,RADIUS),(u+.016*side,y,RADIUS),.031,DEEP,14)
        caster.tube((u+.016*side,y,RADIUS),(u+.024*side,y,RADIUS),.018,SILVER,6)
        caster.tube((u+.024*side,y,RADIUS),(u+.027*side,y,RADIUS),.008,RED,10)
        if x*side > 0:
            spring = [(u+.023*math.cos(i*TAU/8),y+.023*math.sin(i*TAU/8),.161+i*.002)
                      for i in range(41)]
            pipe(caster, spring,.004,SUN,5)
    caster.tube((x-.058,y,RADIUS),(x+.058,y,RADIUS),.011,SHADE,10)
    return caster, tire(caster,"Wheel"+suffix,x,y)


def chassis(body):
    # Underframe with a small lower bag tray and a reinforced drag bar.
    perimeter(body,.332,-.495,.5,.326,.022,BLUE,.062)
    perimeter(body,.298,-.452,.447,.319,.011,WIRE,.052)
    for i in range(-4,5):
        body.tube((i*.064,-.448,.319),(i*.064,.448,.319),.005,SHADE,6)
    for sign in (-1,1):
        body.tube((-.347,sign*.485,.321),(.347,sign*.485,.321),.019,SILVER,10)
        body.tube((sign*.313,-.454,.337),(sign*.303,.217,.514),.026,BLUE,10)
        body.tube((sign*.313,.45,.338),(sign*.306,.335,.514),.027,SILVER)
        body.tube((sign*.313,-.317,.334),(sign*.308,-.342,.522),.022,WIRE)
        body.box((sign*.294,.533,.323),(.103,.047,.066),ORANGE,.018)
        body.box((sign*.294,.557,.325),(.074,.011,.021),CREAM,.005)
        x = sign*.237
        pipe(body,[(x,-.447,.324),(x,-.515,.319),(x,-.553,.276),(x,-.57,.205),(x,-.838,.187)],.023,DEEP)
        body.box((x,-.715,.191),(.166,.320,.036),GOLD,.028)
        body.box((x,-.715,.209),(.153,.306,.01),SUN,.026)
        body.box((x,-.715,.212),(.133,.29,.008),TIRE,.021)
        for j in range(10):
            body.box((x,-.592-.027*j,.216),(.105,.009,.002),GRIP,.002)
        body.box((x,-.876,.194),(.101,.009,.021),RED,.003)
        body.box((x,-.881,.196),(.069,.004,.009),ORANGE,.001)


def basket(body):
    # Fruit collision faces start just inside this continuous steel grid.
    body.box((0,.0775,.522),(.67,.975,.026),DEEP,.041)
    for j in range(8):
        body.box((0,-.345+j*.12,.535),(.609,.016,.002),BLUE,.006)
    for h in [0.,.23,.53,.79,.934,1.]:
        border = h in [0.,1.]
        perimeter(body,.34+.04*h,-.417-.04*h,.572+.049*h,.535+.47*h,
                  .012 if border else .007, SILVER if border else WIRE)
    for s in (-1,1):
        for j in range(13):
            f = j/12
            body.tube((s*.337,-.364+.882*f,.535),(s*.376,-.406+.976*f,1.005),
                      .006 if j%3 else .008,WIRE if j%3 else SILVER,7)
        for j in range(9):
            f = (j-4)/4
            body.tube((.284*f,.0775+s*.4935,.535),(.321*f,.082+s*.535,1.005),.0066,SILVER,7)
        body.tube((s*.335,-.405,.521),(s*.374,-.45,1.015),.017,BLUE,10)
        body.tube((s*.334,.552,.531),(s*.368,.609,1.009),.017,BLUE,10)
        body.box((s*.355,.593,1.003),(.068,.076,.049),RED,.016)
        body.box((s*.359,-.427,1.003),(.065,.075,.05),RED,.016)
        body.tube((s*.341,-.408,.54),(s*.341,.562,.54),.015,BLUE,10)
        body.tube((s*.38,-.39,1.008),(s*.38,.561,1.008),.016,SILVER,12)
        body.box((s*.367,.091,.779),(.024,.358,.187),BLUE,.006)
        body.box((s*.382,.091,.779),(.011,.329,.158),SUN,.004)
        for j in range(3):
            u = .006+j*.083
            pipe(body,[(s*.393,u-.019,.735),(s*.393,u+.019,.779),(s*.393,u-.019,.823)],.012,RED,7)
        for j in (-1,1):
            body.tube((s*.386,.091+j*.145,.781),(s*.395,.091+j*.145,.781),.008,DEEP,8)
    body.tube((-.325,.62,1.005),(.325,.62,1.005),.017,SILVER,12)
    body.tube((-.322,-.455,1.005),(.322,-.455,1.005),.017,SILVER,10)


def pushbar(body):
    for s in (-1,1):
        pipe(body,[(s*.327,-.425,.326),(s*.338,-.458,.405),(s*.348,-.543,.706),
                   (s*.351,-.663,.966),(s*.35,-.661,1.02),(s*.349,-.65,1.036)],.021,SILVER,12)
        body.tube((s*.35,-.619,.881),(s*.372,-.431,1.007),.014,WIRE,9)
        body.box((s*.345,-.667,1.028),(.055,.077,.056),BLUE,.012)
    body.tube((-.405,-.65,1.036),(.405,-.65,1.036),.022,SUN,18)
    for s in (-1,1):
        body.tube((s*.183,-.65,1.036),(s*.347,-.65,1.036),.026,GOLD,14)
        for j in range(8):
            x = s*(.192+j*.020)
            body.tube((x,-.65,1.036),(x+s*.008,-.65,1.036),.0268,SUN,12)
        body.tube((s*.35,-.65,1.036),(s*.396,-.65,1.036),.031,SUN,14)
        body.tube((s*.396,-.65,1.036),(s*.406,-.65,1.036),.028,DEEP,14)
    body.box((0,-.652,1.033),(.186,.09,.083),RED,.017)
    body.box((0,-.698,1.036),(.154,.006,.066),CHERRY,.002)
    for i in [-1,0,1]:
        pipe(body,[(.045*i-.013,-.705,1.024),(.045*i,-.705,1.047),(.045*i+.013,-.705,1.024)],.006,CREAM,6)
    body.box((-.164,-.644,1.036),(.063,.11,.076),BLUE,.012)
    body.box((-.164,-.658,1.076),(.047,.038,.008),DEEP,.003)
    body.box((-.164,-.658,1.081),(.034,.006,.004),BLACK,.001)


def token(body):
    anchor = (-.166,-.699,1.022)
    chain = Part("Token",body,anchor)
    pipe(chain,[anchor,(-.164,-.71,.942),(-.158,-.718,.876)],.0049,DEEP,6)
    for i in range(6):
        z = 1.01-i*.023
        chain.tube((-.164,-.706-i*.002,z),(-.164,-.707-i*.002,z-.013),.0073,SILVER,7)
    chain.tube((-.158,-.728,.844),(-.158,-.713,.844),.0425,GOLD,22)
    chain.tube((-.158,-.73,.844),(-.158,-.711,.844),.036,SUN,22)
    pipe(chain,[(-.173,-.733,.86),(-.173,-.733,.838),(-.168,-.733,.829),
                (-.158,-.733,.824),(-.148,-.733,.829),(-.143,-.733,.838),(-.143,-.733,.86)],.0044,CHERRY,6)
    return chain


def tether(body):
    # Short coiled lanyard between a clamp on the bar and a wrist cuff.
    # The rig rotates its axis and extends its length with the forearm.
    pin = (-.371,-.65,1.064)
    body.tube((-.376,-.65,1.036),(-.363,-.65,1.036),.034,DEEP,14)
    body.tube((-.371,-.65,1.056),(-.371,-.65,1.077),.011,SILVER,8)
    cord = Part("BrakeCord",body,pin)
    spring = [(-.371 + .009*math.cos(i*TAU/7), -.65 + .009*math.sin(i*TAU/7),
               1.076 + .116*i/63) for i in range(64)]
    pipe(cord,[pin]+spring+[(-.371,-.65,1.204)],.0038,ORANGE,6)
    cuff = Part("Cuff",body,(-.269,-.715,1.109))
    for bottom,top,tone,radius in [(-.017,.017,DEEP,.042),(-.01,.01,RED,.0425),
                                  (-.013,-.01,SUN,.043),(.01,.013,SUN,.043)]:
        cuff.tube(cuff.origin+Vector((0,0,bottom)),cuff.origin+Vector((0,0,top)),
                  radius,tone,16)
    cuff.box(cuff.origin+Vector((-.043,0,0)),(.018,.029,.028),SILVER,.005)
    return [cord,cuff]


def flag(body):
    anchor = (.37,.502,1.019)
    pole = Part("Flag",body,anchor)
    pole.tube(anchor,(.426,.45,1.381),.006,SILVER,8)
    pole.tube((.425,.45,1.377),(.429,.446,1.403),.013,SUN,10,.011)
    for j in range(11):
        a, b = j/11,(j+1)/11
        wall = []
        for t in [a,b]:
            width = .141*(1-t)+.006
            y = .461-.203*t + .016*math.sin(t*TAU)
            wall.append([pole.point((.404+.254*t+.021*u,y,1.303+.037*t+(u-.5)*width)) for u in [0,.16,.84,1]])
        for i in range(3):
            colors = [SUN,RED if j not in (2,3) else CREAM,SUN]
            pole.face((wall[0][i],wall[1][i],wall[1][i+1],wall[0][i+1]),colors[i])
    return pole


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    body = Part("TrolleyBody",None,(0,0,0))
    chassis(body)
    basket(body)
    pushbar(body)
    parts = [body,token(body),flag(body)] + tether(body)
    for x in (-HALF_TRACK,HALF_TRACK):
        for y in (-HALF_BASE,HALF_BASE):
            mount,wheel = bearing(body,x,y,y>0)
            if mount != body:
                parts.append(mount)
            parts.append(wheel)
    mat = material()
    mat.name = "Хром, эмаль, резина"
    triangles = 0
    for part in parts:
        part.finish(mat)
        part.object.select_set(True)
        part.object.data.calc_loop_triangles()
        triangles += len(part.object.data.loop_triangles)
    print("Trolley groups",len(parts),"triangles",triangles)
    bpy.context.view_layer.objects.active = body.object
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"trolley.blend"),compress=True)
    OUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/"trolley.glb"),export_format="GLB",
                              export_yup=True,export_animations=False,export_vertex_color="MATERIAL")


if __name__ == "__main__":
    main()
