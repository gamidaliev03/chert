"""Build the original Copper Circle cabinet and export the Godot model."""
import math
import random
import struct
import sys
import zlib
from pathlib import Path

import bpy
from mathutils import Euler

ART = Path(__file__).resolve().parent
REPO = ART.parents[1]
GAME = REPO / "game/art/kunis_slot"
sys.dont_write_bytecode = True
sys.path.insert(0, str(REPO / "art/props"))
sys.path.insert(0, str(REPO / "art/vehicles"))
from build_props import INK, empty, material, mesh
from build_sedan import detail, merge_parts, shape

GLYPHS = {
    "М": ["10001","11011","10101","10101","10001","10001","10001"],
    "Е": ["11111","10000","10000","11110","10000","10000","11111"],
    "Д": ["00110","01010","01010","01010","11011","10001","10001"],
    "Н": ["10001","10001","10001","11111","10001","10001","10001"],
    "Ы": ["10001","10001","10001","11101","10101","10101","11101"],
    "Й": ["01010","00100","10001","10011","10101","11001","10001"],
    "К": ["10001","10010","10100","11000","10100","10010","10001"],
    "Р": ["11110","10001","10001","11110","10000","10000","10000"],
    "У": ["10001","10001","01010","00100","00100","01000","10000"],
    "Г": ["11111","10000","10000","10000","10000","10000","10000"],
    "П": ["11111","10001","10001","10001","10001","10001","10001"],
    "С": ["01111","10000","10000","10000","10000","10000","01111"],
    "7": ["11111","00001","00010","00010","00100","01000","01000"],
}


def printed(text, x, y, pixel, advance=None, vertical=None):
    marks = set()
    step_y = vertical or pixel
    for i, char in enumerate(text):
        if char == " ":
            continue
        for row, stripe in enumerate(GLYPHS[char]):
            for col, mark in enumerate(stripe):
                if mark == "1":
                    for sy in range(step_y):
                        for sx in range(pixel):
                            marks.add((x + i*(advance or 6*pixel) + col*pixel + sx, y + row*step_y + sy))
    return marks


def atlas():
    rng = random.Random(193)
    title = printed("МЕДНЫЙ КРУГ", 4, 36, 2, advance=11, vertical=7)
    launch = printed("ПУСК", 17, 49, 4)
    seven = printed("7", 39, 27, 10)
    rows = []
    for py in range(512):
        scan = bytearray((0,))
        for px in range(512):
            tile = (py//128)*4 + px//128
            ax, ay = px%128, py%128
            x, y = ax/127, ay/127
            grain = rng.uniform(-4, 4)
            if tile == 0:
                color = (93, 71, 55)
                grain += math.sin(y*161)*2.4 + math.cos(y*84-x*9)*3.1
                grain += math.sin(x*16+y*11)*math.sin(y*22)*6
                if min(x, y, 1-x, 1-y) < .056:
                    grain += 12 * math.sin(x*46+y*52)
            elif tile in (1, 2, 3):
                color = (179, 166, 139)
                grain += -24 * (abs(y-.50)*2.0)**3
                if min(x,1-x) < .033 or min(y,1-y) < .024:
                    color = (138, 109, 78)
                if tile == 1:
                    if (x-.402)**2+(y-.605)**2 < .126**2 or (x-.622)**2+(y-.645)**2 < .114**2:
                        color = (139, 53, 54)
                    if (x-.365)**2+(y-.584)**2 < .03**2 or (x-.589)**2+(y-.627)**2 < .023**2:
                        color = (212, 103, 85)
                    if (.40 < y < .58 and abs(x-(.402+.57*(.59-y))) < .018 or
                            .35 < y < .63 and abs(x-(.622-.20*(.63-y))) < .013):
                        color = (71, 96, 69)
                    if ((x-.586)/.083)**2+((y-.349+(x-.6)*.40)/.038)**2 < 1:
                        color = (72, 108, 75)
                elif tile == 2:
                    dist = math.hypot((x-.50)*1.02, (y-.485)*.96)
                    if (y > .456 and .16 < dist < .266) or (.24 < y < .50 and .150 < abs(x-.50) < .26):
                        color = (103, 105, 79) if dist < .203 else (139, 137, 96)
                    if y > .47 and .194 < dist < .232 and (int(x*25+y*10)%4==0):
                        color = (196, 175, 114)
                elif (ax, ay) in seven:
                    color = (143, 49, 48)
            elif tile == 4:
                color = (43, 59, 56)
                grain *= .67
                if (ax, ay) in title:
                    color = (220, 176, 102)
                if ay in (24, 93) and 4 < ax < 123:
                    color = (140, 110, 70)
                if abs(y-.84) < .016 and abs(x-.5) < .27:
                    color = (73, 103, 92)
            elif tile == 5:
                color = (48, 61, 55)
                ridges = math.hypot(x-.5, (.50-y)*1.12)
                if abs(ridges-.311) < .027 or abs(ridges-.197) < .017:
                    color = (173, 112, 64)
                angle = math.atan2(y-.5, x-.5)
                if .059 < ridges < .156 and (math.sin(angle*3+.34) > .66):
                    color = (112, 94, 62)
                if ridges < .034:
                    color = (188, 126, 71)
            elif tile == 6:
                color = (113, 67, 49)
                if (ax, ay) in launch:
                    color = (224, 180, 112)
                elif min(x, y, 1-x, 1-y) < .021:
                    color = (155, 107, 66)
            else:
                color = (61, 58, 47)
                grain = 0
            scan.extend(max(0, min(255, round(channel+grain))) for channel in color)
        rows.append(scan)

    def chunk(tag, data):
        return struct.pack(">I", len(data))+tag+data+struct.pack(">I", zlib.crc32(tag+data))

    path = ART / "copper_circle_atlas.png"
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">2I5B",512,512,8,2,0,0,0))
                     + chunk(b"IDAT",zlib.compress(b"".join(rows),9)) + chunk(b"IEND",b""))
    image = bpy.data.images.load(str(path))
    image.pack()
    return image


def world(p):
    x, y, z = p
    return x, -z, y


def solid(layer, name, pos, dims, ink, bevel=.009):
    return detail(layer, name, world(pos), (dims[0], dims[2], dims[1]), INK[ink], bevel)


def plain(layer, name, vertices, sides, inks, indices=None, outward=None):
    return shape(layer, name, [world(p) for p in vertices], sides, [INK[k] for k in inks], indices,
                 world(outward) if outward else None)


def face(layer, name, corners, tile, ink="atlas"):
    return mesh(layer, name, [world(p) for p in corners], [(0,1,2,3)], [ink], tile=tile,
                projected=[[(0,1),(1,1),(1,0),(0,0)]])


def clip_outline(x, low, high, chamfer):
    return [(-x+chamfer,low), (x-chamfer,low), (x,low+chamfer), (x,high-chamfer),
            (x-chamfer,high),(-x+chamfer,high),(-x,high-chamfer),(-x,low+chamfer)]


def bezel(layer, name, outline, inner, front, material_name, lift=.0):
    points = [(x,y,front(y)+lift) for ring in (outline,inner) for x,y in ring]
    faces = [(j,(j+1)%len(outline),(j+1)%len(outline)+len(outline),j+len(outline)) for j in range(len(outline))]
    return plain(layer,name,points,faces,[material_name],outward=(0,0,1))


def cabinet(parent):
    layer = empty("Cabinet", parent)
    profile = [
        (0.000,.286,-.297,.272,.041), (.033,.322,-.318,.302,.048),
        (.075,.326,-.325,.313,.047), (.115,.311,-.310,.299,.033),
        (.573,.310,-.308,.270,.042), (.680,.334,-.315,.306,.046),
        (.735,.345,-.322,.325,.049), (.784,.322,-.320,.289,.044),
        (.870,.310,-.317,.229,.039), (1.144,.318,-.320,.199,.040),
        (1.264,.328,-.320,.183,.045), (1.344,.350,-.320,.175,.052),
        (1.408,.343,-.325,.168,.049), (1.450,.317,-.314,.152,.045),
    ]
    points = []
    for y, half_w, back, front, trim in profile:
        octagon = [(-half_w+trim,back),(half_w-trim,back),(half_w,back+trim),
                   (half_w,front-trim),(half_w-trim,front),(-half_w+trim,front),
                   (-half_w,front-trim),(-half_w,back+trim)]
        points.extend((x,y,z) for x,z in octagon)
    surfaces = [tuple(range(8))]
    shapes = []
    for row in range(len(profile)-1):
        for pos in range(8):
            a, b = 8*row+pos, 8*row+(pos+1)%8
            shapes.append((a,a+8,b+8,b))
    surfaces.extend(shapes)
    surfaces.append(tuple(reversed(range(len(points)-8,len(points)))))
    colors = [0]
    for row in range(len(profile)-1):
        colors.extend(([1,2,1,2,1,2,1,2] if row not in (0,2,5,10,12) else
                       [2,3,2,3,2,3,2,3]))
    colors.append(2)
    plain(layer,"Штампованный скруглённый корпус",points,surfaces,["seal","bronze","rim","dark"],colors)
    for side in (-1,1):
        x=side*.314
        curved = [(x,.15,-.208),(side*.312,.49,-.213),(side*.325,.687,-.166),(side*.315,.712,.138),
                  (side*.310,.51,.23),(side*.313,.19,.215)]
        plain(layer,"Боковая широкая выштамповка",curved,[(0,1,2,3,4,5)],["dark"])
        plaque=[(side*.315,.27,-.13),(side*.312,.48,-.15),(side*.324,.574,.14),(side*.313,.365,.18)]
        mesh(layer,"Латунная пластина корпуса",[world(p) for p in plaque],[(0,1,2,3)],["atlas"],tile=0,
             projected=[[(0,1),(1,1),(1,0),(0,0)]])
        solid(layer,"Сухая вентиляционная щель",(side*.302,.268,-.222),(.009,.199,.038),"seal",0)
        for y in (.189,.238,.287):
            solid(layer,"Низкий боковой крепёж",(side*.312,y,-.193),(.008,.024,.023),"rim",.004)
    lower_front=lambda y:.302 - (y-.24)*.049
    outer=clip_outline(.239,.161,.538,.035)
    inner=clip_outline(.209,.187,.506,.027)
    bezel(layer,"Латунный кант нижней панели",outer,inner,lower_front,"rim",.003)
    fill=[(-.211,.181,lower_front(.181)),(.211,.181,lower_front(.181)),(.211,.510,lower_front(.510)),(-.211,.510,lower_front(.510))]
    face(layer,"Медная эмблема и нижняя панель",fill,5)
    solid(layer,"Рамка лотка",(0,.123,.299),(.386,.066,.025),"rim",.012)
    solid(layer,"Тёмный лоток",(0,.128,.314),(.332,.034,.004),"seal",.005)
    for x in (-.210,.212):
        solid(layer,"Опора",(x,.022,.220),(.105,.041,.155),"dark",0)
    return layer


def screen(parent):
    layer=empty("Screen",parent)
    front=lambda y:.24 - .125*(y-.89)
    bezel(layer,"Объёмный контур витрины",clip_outline(.286,.878,1.275,.023),
          clip_outline(.258,.907,1.247,.019),front,"rim",.0035)
    bezel(layer,"Внутренняя зелёная прокладка",clip_outline(.259,.907,1.248,.019),
          clip_outline(.230,.948,1.209,.019),front,"dark",.0025)
    panel=[(-.232,.946,front(.946)),(.232,.946,front(.946)),(.232,1.211,front(1.211)),(-.232,1.211,front(1.211))]
    plain(layer,"Тёмное стекло витрины",panel,[(0,1,2,3)],["glass"],outward=(0,0,1))
    for index,x in enumerate((-.150,0,.150)):
        center_y=1.084
        center_z=front(center_y)+.009
        reel=empty("Reel_%02d" % (index+1),layer)
        reel.location=world((x,center_y,center_z))
        rows=[(.988,-.014), (1.022,-.003), (1.081,.004), (1.142,-.004), (1.178,-.016)]
        points=[]
        for y,bow in rows:
            p=front(y)+.009+bow
            for d in (-.061,.061):
                points.append((d,y-center_y,p-center_z))
        faces=[(i,i+1,i+3,i+2) for i in range(0,len(points)-2,2)]
        uv=[]
        for i in range(4):
            ya=1-(rows[i][0]-rows[0][0])/(rows[-1][0]-rows[0][0])
            yb=1-(rows[i+1][0]-rows[0][0])/(rows[-1][0]-rows[0][0])
            uv.append([(0,ya),(1,ya),(1,yb),(0,yb)])
        mesh(reel,"Криволинейная лента барабана",[world(p) for p in points],faces,
             ["reel"],tile=index+1,projected=uv)
    for x in (-.224,-.074,.074,.224):
        points=[(x-.008,.978,front(.978)+.012), (x+.008,.978,front(.978)+.012),
                (x+.008,1.179,front(1.179)+.012),(x-.008,1.179,front(1.179)+.012)]
        plain(layer,"Узкая перегородка",points,[(0,1,2,3)],["seal"],outward=(0,0,1))
    for side in (-1,1):
        x=side*.264
        a,b=.925,1.216
        plain(layer,"Линия подсветки витрины",[(x-.006,a,front(a)+.006),
              (x+.006,a,front(a)+.006),(x+.006,b,front(b)+.006),(x-.006,b,front(b)+.006)],
              [(0,1,2,3)],["cyan" if side<0 else "amber"],outward=(0,0,1))
    return layer


def controls(parent):
    layer=empty("Controls",parent)
    title_front=lambda y:.191 - (y-1.291)*.113
    bezel(layer,"Контур медной вывески",clip_outline(.288,1.285,1.396,.020),
          clip_outline(.270,1.301,1.380,.016),title_front,"rim",.006)
    face(layer,"МЕДНЫЙ КРУГ",[(-.273,1.298,title_front(1.298)+.005),(.273,1.298,title_front(1.298)+.005),
         (.273,1.383,title_front(1.383)+.005),(-.273,1.383,title_front(1.383)+.005)],4,"title")
    for x in (-.307,.307):
        solid(layer,"Янтарный габарит",(x,1.343,.169),(.029,.079,.018),"amber",.007)
    solid(layer,"Панель управления",(0,.791,.27),(.572,.071,.101),"rim",.022)
    for i,(x,tint) in enumerate(((-.185,"cyan"),(-.102,"rust"),(.108,"amber"))):
        width=.049 if i!=2 else .081
        solid(layer,"Окантовка кнопки",(x,.824,.284),(width+.014,.042,.067),"seal",.012)
        button=solid(layer,"Кнопка ПУСК" if i==2 else "Кнопка выбора",(x,.849,.285),(width,.027,.047),tint,.010)
        if i==2:
            button.name="PlayButton"
    face(layer,"ПУСК",[(.073,.863,.306),(.145,.863,.306),(.145,.863,.264),(.073,.863,.264)],6,"title")
    token=empty("TokenSlot",layer)
    token.location=world((.183,.702,.310))
    bars=[((0,.016,.006),(.094,.014,.013)),((0,-.016,.006),(.094,.014,.013)),
          ((-.044,0,.006),(.014,.025,.013)),((.044,0,.006),(.014,.025,.013))]
    for at,dims in bars:
        solid(token,"Планка прорези",at,dims,"rim",.004)
    solid(token,"Глубина прорези",(0,0,.004),(.075,.016,.004),"seal",.0015)
    solid(token,"Янтарная метка",(0,.030,.006),(.054,.008,.007),"amber",.001)
    return layer


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    GAME.mkdir(parents=True,exist_ok=True)
    texture=atlas()
    INK.update({
        "atlas":material("Кунис / общий атлас","886e51",rough=.86,texture=texture),
        "title":material("Кунис / лицевая подсветка","d2a869",rough=.78,texture=texture,glow=.21),
        "reel":material("Кунис / бумажные барабаны","dfd0a9",rough=.83,texture=texture,glow=.09),
        "bronze":material("Кунис / выцветшая бронза","695747",rough=.74,metal=.14),
        "rim":material("Кунис / латунный кант","a28259",rough=.61,metal=.21),
        "dark":material("Кунис / потемневшая патина","4b4a3e",rough=.83,metal=.10),
        "glass":material("Кунис / дымчатое стекло","2f3837",rough=.42,metal=.11),
        "seal":material("Кунис / резина","2f3028",rough=.88),
        "cyan":material("Кунис / сине-зелёный диод","567e77",rough=.63,glow=.41),
        "amber":material("Кунис / янтарный диод","e2a25a",rough=.50,glow=.54),
        "rust":material("Кунис / красная кнопка","8b5049",rough=.71,glow=.07),
    })
    root=empty("CopperCircle")
    root["venue"]="Медный круг"
    cabinet(root)
    screen(root)
    controls(root)
    texture.filepath="//copper_circle_atlas.png"
    bpy.context.scene.unit_settings.system='METRIC'
    bpy.context.preferences.filepaths.save_version=0
    for s in bpy.data.screens:
        for area in s.areas:
            if area.type=='VIEW_3D':
                view=area.spaces.active
                view.shading.type='MATERIAL'
                view.region_3d.view_location=(0,0,.91)
                view.region_3d.view_distance=3.22
                view.region_3d.view_rotation=Euler((math.radians(75),0,math.radians(22))).to_quaternion()
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    bpy.context.view_layer.objects.active=root
    bpy.ops.wm.save_as_mainfile(filepath=str(ART/"copper_circle.blend"),compress=True)
    for child in root.children_recursive:
        if child.type == 'MESH' and child.data.uv_layers.get("UVMap") is not None:
            child.data.uv_layers["UVMap"].name = "Атлас"
    front_controls = bpy.data.objects["Controls"]
    static_trim = empty("ControlTrim", front_controls)
    for child in list(front_controls.children):
        if child.type == 'MESH' and child.name != "PlayButton":
            child.parent = static_trim
    for name in ("Cabinet", "Screen", "TokenSlot", "ControlTrim"):
        merge_parts(bpy.data.objects[name], name + "_Mesh")
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    for child in root.children_recursive:
        child.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(GAME/"slot.glb"),export_format='GLB',
                             use_selection=True,export_animations=False,export_materials='EXPORT')


if __name__=="__main__":
    main()
