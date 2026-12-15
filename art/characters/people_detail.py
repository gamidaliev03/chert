"""Дополнительный состав, мимика и реквизит. Запускается из build_roster.py.

Все координаты заданы в метрах в системе Blender. Лицевая анимация не
привязана к длительности звука: Godot двигает суставы во время реплики.
"""
import math
from mathutils import Vector


COURT = {
    "rita": {
        "name": "Рита Шестакова", "scale": .967, "build": .928, "skin": "CB906D",
        "jacket": "287E83", "cuffs": "17545B", "stripe": "D4A439", "shirt": "F9DCAC",
        "pants": "344256", "sneakers": "9B5A45", "hair": "8F4330", "sole": "C4AB90",
        "short_sleeves": True, "face_width": 1.005,
    },
    "lekha": {
        "name": "Алексей Белов", "scale": 1.07, "build": 1.144, "skin": "BD8869",
        "jacket": "345D8B", "cuffs": "273855", "stripe": "D67636", "shirt": "555054",
        "pants": "484856", "sneakers": "6B5246", "hair": "47332C", "sole": "383237",
        "short_sleeves": True, "face_width": 1.155,
    },
    "driver_kostya": {
        "name": "Костя Фомин", "scale": .983, "build": 1.12, "skin": "B78062",
        "jacket": "684237", "cuffs": "573B37", "stripe": "DCA442", "shirt": "856353",
        "pants": "4A4B54", "sneakers": "4C3533", "hair": "584440", "sole": "35292B",
        "face_width": 1.125,
    },
}
NEIGHBOURS = {
    "neighbour": {
        "name": "Сосед", "scale": 1.01, "build": 1.00, "skin": "B47A5F",
        "jacket": "80634E", "cuffs": "533B37", "stripe": "BC8B5B", "shirt": "D4B893",
        "pants": "414757", "sneakers": "453738", "hair": "3C2E2A", "sole": "332923",
        "face_width": 1.01,
    },
    "student": {
        "name": "Студентка", "scale": .98, "build": .93, "skin": "CA9473",
        "jacket": "8D4A61", "cuffs": "62384E", "stripe": "D7A376", "shirt": "E8D7B2",
        "pants": "3C505F", "sneakers": "915654", "hair": "613A2F", "sole": "AE987C",
        "face_width": 1.01,
    },
    "retired": {
        "name": "Соседка со двора", "scale": .928, "build": 1.115, "skin": "BC8A74",
        "jacket": "775C7C", "cuffs": "604760", "stripe": "E6BF8D", "shirt": "C69C8C",
        "pants": "3C3B48", "sneakers": "463236", "hair": "9F9489", "sole": "302D32",
        "face_width": 1.135, "skirt": True, "hem": -.416,
    },
    "foreman": {
        "name": "Мастер", "scale": 1.038, "build": 1.10, "skin": "B68970",
        "jacket": "71775A", "cuffs": "4B5849", "stripe": "CF9958", "shirt": "A18E71",
        "pants": "4C4951", "sneakers": "594339", "hair": "8B776C", "sole": "393335",
        "face_width": 1.113, "sleeves": "7D6B5A",
    },
}


def face_rig(b, head, identifier, spec):
    """Move the separate eyelids, brows and lips without disturbing the UV atlas."""
    head.scale = (1.184, 1.14, 1.17)
    # Individual model origins make speaking, blinking and frowning inexpensive.
    eyes = b.empty("Eyes_" + identifier, head, (0, .08, .119))
    groups = {"Eyes": eyes, "Gaze": b.empty("Gaze_" + identifier, eyes)}
    for part in list(head.children):
        if part.type != "MESH":
            continue
        prefix = part.name.split(".")[0]
        center = sum((v.co for v in part.data.vertices), Vector()) / len(part.data.vertices)
        side = -1 if center.x < 0 else 1
        suffix = "L" if side < 0 else "R"
        if prefix == "Рот":
            kind, pivot = "Mouth", (0, .088, .056)
        elif prefix in ("Зубы", "Губы"):
            kind, pivot = ("Teeth" if prefix == "Зубы" else "Lip"), (0, .088, .056)
        elif prefix == "Бровь":
            kind, pivot = "Brow" + suffix, (side * .037, .082, .134)
        elif prefix in ("Глаз", "Веко"):
            kind, pivot = "Eyes", (0, .08, .119)
        elif prefix in ("Зрачок", "Блик", "Радужка"):
            kind, pivot = "Gaze", (0, .08, .119)
        else:
            continue
        if kind not in groups:
            groups[kind] = b.empty(kind + "_" + identifier, head, pivot)
        for vertex in part.data.vertices:
            vertex.co -= Vector(pivot)
            if kind in ("Eyes", "Gaze"):
                vertex.co.z *= 1.06
            if kind in ("Mouth", "Teeth", "Lip"):
                # Slight smile with the weight on one side.
                vertex.co.y += .002
                vertex.co.z += .0009 * (vertex.co.x / .023) ** 2
        part.parent = groups[kind]


def brim(b, hair):
    cloth = b.palette("4D515A")
    edge = b.palette("6F6C65")
    b.loft(hair, "Кепка", [
        (.15, 0, -.01, .098, .096),
        (.17, 0, -.01, .10, .104),
        (.21, -.005, -.007, .092, .093),
        (.24, 0, -.01, .064, .065),
        (.246, 0, -.018, .028, .029),
    ], cloth, sides=12)
    b.round_box(hair, "Козырёк", (0, .084, .151), (.165, .111, .010), edge, (-.08, .035, 0))


def vest(b, torso, spec):
    lining = b.palette(spec["cuffs"])
    band = b.palette(spec["stripe"])
    jacket = b.palette(spec["jacket"])
    under = b.palette(spec["shirt"])
    b.loft(torso, "Рабочий жилет", [
        (.015, 0, .006, .188, .113), (.073, 0, .005, .200, .123),
        (.200, 0, .002, .190, .114), (.31, 0, .006, .21, .133),
        (.394, 0, .004, .222, .11), (.465, .002, .002, .144, .092),
    ], jacket, sides=12, uneven=.026)
    # Front placket, shoulder patches and stitched pockets.
    b.trim_front(torso, "Разрез", [
        (0, .125, .015), (0, .131, .077), (0, .127, .20), (0, .147, .318),
        (0, .126, .414), (0, .10, .462)], .028, lining)
    for side in (-1, 1):
        b.round_box(torso, "Карман", (side * .109, .108, .232), (.09, .024, .104),
                    lining, (0, 0, -side * .34))
        b.round_box(torso, "Клапан", (side * .111, .121, .273), (.098, .017, .032),
                    jacket, (0, 0, -side * .34))
        b.trim_front(torso, "Отстрочка", [
            (side * .083, .136, .311), (side * .106, .111, .393), (side * .14, .053, .465),
            (side * .149, -.046, .448), (side * .106, -.094, .365),
            (side * .101, -.116, .31)], .046, band)
    b.loft(torso, "Светлая полоса", [
        (.296, 0, .006, .216, .138), (.330, 0, .006, .217, .14)], band, sides=12)
    b.loft(torso, "Стойка", [(.412, 0, .005, .109, .106), (.463, 0, .005, .095, .091),
                            (.5, 0, .007, .085, .076)], lining, sides=12)
    b.round_box(torso, "Бирка", (.109, .127, .233), (.067, .008, .032),
                    under, (0, 0, -.34), bevel=0.)


def hair_band(b, hair, spec):
    pony = b.palette(spec["hair"], (.70, .91, 1.0, 1.19))
    mustard = b.palette("E9A737")
    flax = b.palette("F6E4B8")
    b.loft(hair, "Узел", [(.16, .01, -.078, .028, .032), (.205, .01, -.087, .057, .061),
           (.249, .02, -.08, .064, .052), (.281, .025, -.076, .037, .033)], pony,
           sides=11, uneven=.065)
    b.loft(hair, "Повязка", [(.146, 0, -.006, .093, .095), (.171, 0, -.008, .097, .107),
            (.183, 0, -.008, .095, .105), (.201, 0, -.012, .089, .09)], mustard + flax,
            sides=14, bands=lambda row, i: 6 if row == 1 else None)
    for i in (-1, 1):
        b.round_box(hair, "Концы платка", (.056 + .034 * i, -.074, .23 + i * .011),
                    (.065, .031, .037), mustard, (.08, -i * .67, .11))


def apron(b, torso, hips):
    linen = b.palette("F2DFB4")
    shade = b.palette("D3BC8E")
    tip = b.palette("D89533")
    band = b.palette("277276")
    for side in (-1, 1):
        b.trim_front(torso, "Лямка", [
            (side * .069, .128, .329), (side * .095, .105, .394), (side * .101, .065, .463),
            (side * .094, .015, .48), (side * .091, -.044, .47),
            (side * .063, -.102, .37), (side * -.082, -.116, .09)], .035, linen)
    b.surface(torso, "Нагрудник", [
        (-.123, .098, .042), (0, .129, .04), (.123, .098, .042),
        (-.103, .111, .209), (0, .128, .213), (.103, .111, .212),
        (-.094, .122, .355), (.002, .135, .356), (.094, .121, .358),
    ], [(0,1,4,3), (1,2,5,4), (3,4,7,6), (4,5,8,7)], linen, [1,2,2,3])
    b.round_box(torso, "Бейдж", (.052, .138, .300), (.071, .009, .038), band, (.0, .06, -.12))
    b.round_box(torso, "Полоска", (.052, .144, .305), (.046, .003, .007), linen, (.0, .06, -.12), 0.)
    b.round_box(torso, "Завязки", (.013, -.112, .08), (.151, .060, .047), shade,
                (-.08,.17,.12))
    b.loft(hips, "Пояс", [(.043, 0, .0, .168, .134), (.081, 0, .0, .17, .136)], shade, sides=12)
    # Split apron panels follow the corresponding thigh while walking.
    for side, letter in ((-1, "L"), (1, "R")):
        thigh = next(c for c in hips.children if c.name.startswith("Thigh" + letter))
        x = -side * .089
        b.surface(thigh, "Край фартука", [
            (x, .135, .095), (side * .079, .088, .085), (side * .093, .098, -.203),
            (x, .143, -.208)], [(0,1,2,3)], linen)
        b.round_box(thigh, "Обшивка", (0, .122, -.189), (.178, .01, .016), tip,
                    (0, .04 * side, -side * .23), 0.)
        if side == 1:
            b.round_box(thigh, "Карман", (.002, .134, -.080), (.105, .02, .078), shade,
                        (.025, -.02, -.25))
            b.round_box(thigh, "Карандаш", (-.02, .136, -.025), (.009, .009, .075), band,
                        (0, -.07, -.25), 0.)


def extras(b, root, identifier, spec):
    parts = {p.name.split("_")[0]: p for p in root.children_recursive if p.type == "EMPTY"}
    head, hair, torso, hips = (parts[k] for k in ("Head", "Hair", "Chest", "Hips"))
    face_rig(b, head, identifier, spec)
    uniform = "officer" if identifier == "inspector" else identifier
    town_outfits(b, torso, head, hair, hips, uniform, spec)
    if identifier in ("timur", "sanya"):
        fit_trim(torso, "Куртка", "Ремень сумки", (0, 1, 0), .0045)
    if identifier == "valentina":
        reading_glasses(b, head)
    if identifier == "hero":
        fit_trim(torso, "Куртка", "Плечевая полоса", (0, 0, 1), .0023)
        fit_trim(torso, "Куртка", "Молния", (0, 1, 0), .0022)
        for side, sign in (("L", -1), ("R", 1)):
            for part, cloth, trim in (("Shoulder", "Плечо рукава", "Тесьма рукава"),
                                     ("Elbow", "Предплечье", "Тесьма рукава"),
                                     ("Thigh", "Бедро", "Лампас"), ("Shin", "Голень", "Лампас")):
                fit_trim(parts[part+side], cloth, trim, (sign, 0, 0), .0021)
    if identifier in PASSERS_BY:
        local_details(b, torso, head, hair, identifier, spec)
    for side in ("L","R"):
        is_skirt=spec.get("skirt",False) or identifier=="lida"
        fabric=b.palette(spec["skin"] if is_skirt else spec["pants"])
        size=.052 if is_skirt else .067
        orb(b,parts["Shin"+side],"Сгиб",(0,0,-.003),(size,.06,.06),fabric)
        bare_arm = spec.get("short_sleeves", False) or identifier == "lida"
        elbow = spec["skin"] if bare_arm else spec.get("sleeves", spec["jacket"])
        hinge = parts["Elbow"+side]
        cover = orb(b, hinge, "Локоть", (0,0,-.003), (.049,.048,.048), b.palette(elbow))
        if identifier == "hero":
            sleeve = next(mesh for mesh in hinge.children if mesh.name.split(".")[0] == "Предплечье")
            b.wrap_nylon(cover, 12, sleeve.data.materials[0], (.534, .459, .081, .050))
    if identifier == "rita":
        for side, sign in (("L",-1),("R",1)):
            b.loft(parts["Shoulder"+side], "Вышивка манжеты", [
                (-.113, .018*sign, .005, .064, .063),
                (-.106, .016*sign, .005, .064, .064),
            ], b.palette("F0D19A"), sides=16)
        hair_band(b, hair, spec)
        apron(b, torso, hips)
        for s in (-1, 1):
            b.round_box(head, "Серьги", (s * .091, .016, .077), (.013, .018, .016), b.palette("D9AB5C"))
    if identifier == "lekha":
        vest(b, torso, spec)
    if identifier == "foreman":
        brim(b, hair)
    if identifier in ("student", "neighbour"):
        strap = b.palette("704F43")
        pouch = b.palette("A97B48" if identifier == "student" else "37515B")
        for side in (-1, 1):
            b.trim_front(torso, "Лямка", [
                (side * .122, -.105, .077), (side * .143, .065, .14),
                (side * .111, .112, .361), (side * .114, .033, .474),
                (side * .119, -.058, .456), (side * .104, -.127, .39)], .032, strap)
        b.round_box(torso, "Ранец", (0, -.151, .231), (.293, .145, .372), pouch)
        b.round_box(torso, "Наружный карман", (0, -.222, .171), (.246, .052, .154), strap)
        b.round_box(torso, "Молния", (0, -.254, .215), (.220, .007, .011), pouch, bevel=0.)
        if identifier == "student":
            locks = b.palette(spec["hair"])
            b.loft(hair, "Хвост", [(-.022, -.022, -.132, .034, .031), (.051, -.012, -.122, .048, .043),
                                   (.158, .012, -.092, .032, .04), (.205, .012, -.083, .031, .028)], locks,
                   sides=10, uneven=.07)
            b.round_box(hair, "Заколка", (.0, -.123, .135), (.061, .046, .027), pouch)
    if identifier == "retired":
        scarf = b.palette("B0734B")
        knit = b.palette("E5C882")
        b.loft(hair, "Косынка", [(.022, 0, -.066, .075, .064), (.11, 0, -.055, .104, .071),
                                 (.17, 0, -.012, .109, .103), (.222, .005, -.012, .095, .111),
                                 (.259, .009, -.025, .057, .075)], scarf + knit, sides=12,
               bands=lambda row, i: 5 if row == 2 else None)
        b.loft(torso, "Шарф", [(.4, 0, 0, .113, .12), (.45, 0, 0, .142, .119),
                                (.50, 0, 0, .107, .112)], scarf, sides=12)
        b.round_box(torso, "Конец шарфа", (.064, .122, .316), (.078, .032, .241), knit,
                    (.01, -.2, -.089))


def reading_glasses(b, head):
    # Low on the nose. Her eyes and independent brows stay above the rims.
    frame = b.palette("63343A", (.78,1.08))
    brass = b.palette("CE9054", (.81,1.12))
    reflection = b.palette("FFDAAA", (.94,1.))
    for sign in (-1,1):
        ring = []
        for i in range(25):
            t = i * math.tau / 24
            x = .044 + .0305*math.cos(t)
            y = .115 - x*.271
            z = .093 + .013*math.sin(t) + .072*(x-.044)
            ring.append((sign*x,y,z,.00165 + .00045*max(0.,math.sin(t))))
        sweep(b,head,"Бордовая оправа",ring,frame,sides=7,steps=1)
        sweep(b,head,"Блик на оправе",[(x,y+.00165,z+.0004,.00072) for x,y,z,r in ring[3:8]],
              brass,sides=5,steps=1)
        sweep(b,head,"Отражение окна",[(sign*.033,.107,.101,.0004),(sign*.028,.108,.097,.0008),
              (sign*.026,.108,.094,.0002)],reflection,sides=4)
        sweep(b,head,"Заушник",[(sign*.074,.094,.1,.002), (sign*.082,.082,.105,.0018),
              (sign*.094,.043,.121,.002),(sign*.095,.006,.122,.0019),
              (sign*.093,-.003,.108,.002)],frame,sides=6)
        orb(b,head,"Шарнир очков",(sign*.075,.096,.1),(.0031,.0032,.0026),brass)
    sweep(b,head,"Переносица", [(-.015,.111,.095,.0018),(-.009,.114,.102,.0018),
          (0,.115,.104,.002),(.009,.114,.102,.0018),(.015,.111,.095,.0018)],frame,sides=7)


def fit_trim(joint, body, name, direction, thickness):
    """Drape the ribbon along its actual sleeve, including between control points."""
    from mathutils.bvhtree import BVHTree
    base = next(o.data for o in joint.children if o.name.split(".")[0] == body)
    target = BVHTree.FromPolygons([v.co for v in base.vertices], [p.vertices[:] for p in base.polygons])
    axis = Vector(direction)
    for obj in joint.children:
        if obj.name.split(".")[0] != name:
            continue
        strip = obj.data
        old = [v.co.copy() for v in strip.vertices]
        shoulder = body == "Плечо рукава"
        if shoulder:
            old = old[2:]
        uv = [v.uv.copy() for v in strip.uv_layers.active.data[:4]]
        verts = []
        for i in range(0, len(old)-2, 2):
            steps = max(1, math.ceil((old[i]-old[i+2]).length/.014))
            for j in range(steps):
                for k in (i, i+1):
                    verts.append(old[k].lerp(old[k+2], j/steps))
        verts += old[-2:]
        for i, vertex in enumerate(verts):
            hit, normal, _, _ = target.ray_cast(vertex + .25*axis, -axis, .5)
            if hit is not None:
                verts[i] = hit + thickness * normal
        if shoulder:
            # The sleeve summit faces up. A horizontal projection there
            # clips through the folds, so wrap both edges radially instead.
            cap = []
            for sample in range(13):
                angle = -.51 + 2.115 * sample/12
                out = axis * math.sin(angle) + Vector((0,0,math.cos(angle)))
                for edge in old[:2]:
                    hub = Vector((-.024 * axis.x, edge.y, -.024))
                    hit, normal, _, _ = target.ray_cast(hub + .22*out, -out, .38)
                    assert hit is not None
                    cap.append(hit + thickness * normal)
            verts = cap + verts
        faces = [(i, i+1, i+3, i+2) for i in range(0,len(verts)-2,2)]
        strip.clear_geometry()
        strip.from_pydata(verts, [], faces)
        for face in strip.polygons:
            face.use_smooth = True
        strip.update()
        atlas = strip.uv_layers.active or strip.uv_layers.new(name="Атлас")
        for loop in strip.loops:
            atlas.data[loop.index].uv = uv[loop.index%4]


def folded_jacket(b):
    cloth = b.palette("37677C")
    seam = b.palette("244252")
    cuffs = b.palette("294557")
    stripe = b.palette("EFB15C")
    zip_color = b.palette("DDD4B3")
    prop = b.empty("SanyaWindbreaker")
    # The collar is the grip. The elastic hem and the two hanging sleeves
    # sit at different heights so the silhouette still reads in side view.
    b.loft(prop, "Куртка", [
        (-.334, .007, .001, .093, .054), (-.313, .010, .002, .108, .061),
        (-.289, .008, .008, .111, .069), (-.266, .012, .005, .107, .064),
        (-.151, .0, .002, .103, .06), (-.086, .0, .004, .112, .069),
        (-.065, .0, .0, .113, .062), (-.024, .003, -.005, .074, .047),
        (-.004, .0, .0, .046, .026)], cloth + seam, sides=16, uneven=.055,
        bands=lambda r,i: 6 if r == 0 or (r < 7 and i in [6,14]) else 2)
    b.loft(prop, "Воротник", [(-.044,0,.0,.081,.054),(-.009,0,.0,.061,.051),
        (.017,.0,.0,.054,.029)], cuffs, sides=14, uneven=.06)
    for side in [-1,1]:
        drop = .035 if side > 0 else 0.
        b.loft(prop, "Свободный рукав", [
            (-.371+drop,.095*side,.014+side*.031,.033,.037),
            (-.331+drop,.102*side,.014+side*.031,.034,.039),
            (-.311+drop,.109*side,.017+side*.036,.049,.048),
            (-.285+drop,.10*side,.018+side*.038,.047,.042),
            (-.184,.112*side,.018+side*.021,.042,.052),
            (-.115,.11*side,.012,.052,.052),
            (-.095,.105*side,.01,.052,.051),
            (-.064,.097*side,.011,.056,.047),
            (-.036,.086*side,.005,.034,.039),(-.023,.046*side,0,.025,.02)],
            cloth + cuffs + stripe, sides=12, uneven=.05,
            bands=lambda r,i: 6 if r == 0 else 10 if r == 5 else 2)
        b.round_box(prop, "Лацкан", (.038*side,.054,-.068), (.025,.013,.083), seam,
                    (.29, -.69*side, .0))
    b.trim_front(prop,"Молния",[(.007,.059,-.32),(.004,.081,-.289),(.0,.069,-.15),
                (.0,.078,-.089),(.0,.062,-.051)],.009,zip_color)
    b.round_box(prop,"Собачка",(.003,.081,-.104),(.015,.009,.035),zip_color, (.0,.18,.2))
    b.round_box(prop,"Нашивка",(-.048,.065,-.118),(.045,.01,.025),stripe, (.1,.0,.45))
    return prop


def build_accessories(b):
    b.PAINT.clear()
    b.SWATCHES.clear()
    b.PALETTE.clear()
    umbrella = b.empty("Umbrella")
    steel = b.palette("5F6169")
    lacquer = b.palette("403533")
    cloth = b.palette("E9E4D2")
    piping = b.palette("918F87")
    b.loft(umbrella, "Ручка", [(-.11, 0, 0, .016, .016), (.06, 0, 0, .016, .016)], lacquer, sides=8)
    b.loft(umbrella, "Стержень", [(.04, 0, 0, .006, .006), (.993, 0, 0, .006, .006)], steel, sides=8)
    # Open beneath the canopy. No blocking underside polygon.
    for n in range(10):
        a, e = n * math.tau / 10, (n+1) * math.tau / 10
        verts = []
        for j in range(3):
            theta = a + (e-a) * j / 2
            for r, z in ((.0,.957), (.28,.907), (.49,.807), (.616,.708), (.617,.694)):
                radius = r - (.019 if j == 1 and r > .6 else 0)
                verts.append((math.cos(theta)*radius, math.sin(theta)*radius,
                              z + (.010 if j == 1 and r > .42 else 0)))
        b.surface(umbrella, "Сектор", verts,
            [(s+i, s+i+1, s+i+6, s+i+5) for s in (0,5) for i in range(4)], cloth + piping,
            [(2 + n % 2 if i < 3 else 5) for _ in range(2) for i in range(4)])
        b.trim_front(umbrella, "Спица", [(r * math.cos(a), r * math.sin(a), z)
            for r,z in ((.004,.95),(.28,.9),(.49,.8),(.613,.696))], .006, steel)
    bag = b.empty("CourierBag")
    navy = b.palette("253848")
    faded = b.palette("3D5963")
    thread = b.palette("D9A243")
    b.round_box(bag, "Сумка", (0, .027, -.213), (.311, .152, .201), navy)
    b.round_box(bag, "Карман", (0, .105, -.230), (.216, .025, .115), faded)
    b.round_box(bag, "Кант", (0, .115, -.192), (.215, .012, .016), thread, bevel=0)
    for s in (-1, 1):
        for x in (-.08, .08):
            b.round_box(bag, "Ушко", (x, .027 + .043*s, -.064), (.021, .016, .137), faded, (-s * .52, 0, 0))
        b.round_box(bag, "Вышивка", (-.047, .122, -.25), (.057, .006, .008), thread, (0, s * .68, 0), 0.)
    b.round_box(bag, "Ремень", (0, .03, -.004), (.179, .027, .025), faded)
    props = [(umbrella, "umbrella"), (bag, "crew_bag")] + belongings(b) + [(folded_jacket(b), "jacket")]
    material = b.prepare_atlas("people_props.png")
    for idx, (prop, name) in enumerate(props):
        b.group_parts(prop, material)
        b.export(prop, name)
        prop.location = (2.6+idx*.65, -.6, 1.07)

TOWN = {
    "zhenya": {
        "name": "Женя Лаптев", "scale": 1.005, "build": .96, "skin": "B87C56",
        "jacket": "80934E", "cuffs": "51633C", "stripe": "7D638E", "shirt": "989B65",
        "pants": "6A567A", "sneakers": "72533C", "hair": "9B4828", "sole": "3B3032",
        "short_sleeves": True, "face_width": 1.0,
    },
    "petrovich": {
        "name": "Валерий Петрович", "scale": 1.006, "build": 1.18, "skin": "BA896C",
        "jacket": "AE9275", "cuffs": "6E534C", "stripe": "384D67", "shirt": "D1B89F",
        "pants": "4A5870", "sneakers": "4F443F", "hair": "614941", "sole": "2D292A",
        "short_sleeves": True, "face_width": 1.17,
    },
    "officer": {
        "name": "Лаврин", "scale": 1.04, "build": 1.038, "skin": "BF8F72",
        "jacket": "354267", "cuffs": "263152", "stripe": "B74436", "shirt": "91A6C5",
        "pants": "313B58", "sneakers": "282937", "hair": "A26A43", "sole": "312D38",
        "face_width": 1.05,
    },
    "mayor": {
        "name": "Мэр Куниса", "scale": .998, "build": 1.17, "skin": "CF9774",
        "jacket": "DEC8A6", "cuffs": "C7A985", "stripe": "8B4973", "shirt": "E5B5BB",
        "pants": "C6AA89", "sneakers": "653A36", "hair": "623F36", "sole": "352D33",
        "face_width": 1.216,
    },
}


def orb(b, parent, name, center, radius, col, roll=0, sides=8, lean=0, bands=4):
    """An oval built around the Z axis. Azimuth follows the local profile."""
    from mathutils import Euler
    if max(radius) > .017:
        sides = max(12, sides)
        bands = max(7, bands)
    elif max(radius) > .006:
        bands = max(5, bands)
    mat = Euler((0, roll, lean)).to_matrix()
    verts = []
    for ring in range(1, bands):
        theta = .075 + (ring-1)*(math.pi-.15)/(bands-2)
        for i in range(sides):
            u = i*math.tau/sides
            xyz = (radius[0]*math.cos(u)*math.sin(theta), radius[1]*math.sin(u)*math.sin(theta), -radius[2]*math.cos(theta))
            verts.append(tuple(mat @ Vector(xyz)+Vector(center)))
    faces = [tuple(reversed(range(sides)))]
    for ring in range(bands-2):
        for i in range(sides):
            a = ring*sides+i
            c = ring*sides+(i+1)%sides
            faces.append((a,c,c+sides,a+sides))
    faces.append(tuple(range(len(verts)-sides,len(verts))))
    return b.surface(parent,name,verts,faces,col,[min(1,len(col)-1)]*len(faces),True)


def curved(b, parent, name, controls, col, sides=6):
    """Width and height after each XYZ point. Runs from left to right."""
    verts = []
    for x,y,z,ry,rz in controls:
        for i in range(sides):
            t = i * math.tau/sides
            verts.append((x,y+ry*math.cos(t),z+rz*math.sin(t)))
    faces = [tuple(reversed(range(sides)))]
    for row in range(len(controls)-1):
        for i in range(sides):
            a=row*sides+i
            c=row*sides+(i+1)%sides
            faces.append((a,c,c+sides,a+sides))
    faces.append(tuple(range(len(verts)-sides,len(verts))))
    return b.surface(parent,name,verts,faces,col,[min(1,len(col)-1)]*len(faces),True)


def iris_ring(b, head, x, z, side, palette):
    """A shallow curved iris with a dark limbus and a lighter lower crescent."""
    verts, faces, shades = [], [], []
    n = 16
    for radius, front in ((.39,.0896), (.72,.0892), (.87,.0887), (1.,.0879)):
        for i in range(n):
            azimuth = math.tau*i/n
            dx = .0076*radius*math.cos(azimuth)
            dz = .0080*radius*math.sin(azimuth)
            verts.append((x+dx, front - side*.14*dx, z+dz))
    for row in range(3):
        for i in range(n):
            a = n*row+i
            nxt = n*row+(i+1)%n
            faces.append((a,nxt,nxt+n,a+n))
            shades.append(0 if row == 2 else 2 if n*.55 < i < n*.93 else 1)
    b.surface(head, "Радужка", verts, faces, palette, shades, True)


def features(b, head, identifier, spec, broad, skin, hair):
    """Aim for distinct silhouettes both head-on and in silhouette."""
    female = identifier in ("rita","lida","olya","valentina","retired","student","gardener","inspector")
    strong = identifier in ("lekha","officer","boss","petrovich","driver_kostya")
    rounder = identifier in ("retired","lida","valentina","mayor","petrovich","tenant")
    stubble = identifier in ("hero","sanya","lekha","foreman","zhenya")
    hero = identifier == "hero"
    cheek = 1.075 if rounder else .98 if identifier in ("timur","hero") else 1
    jaw = 1.23 if strong or rounder else .98 if female else 1.10
    skin_dark = b.palette(spec["skin"], (.66,.78,.87), 2)
    # Separate values for forehead, eyelids, cheek and warmer nose.
    light = b.palette(spec["skin"], (.89,1.02,1.08), 2)
    chins = b.palette("98735F" if identifier in ("sanya","zhenya") else "846557", (.8,.93,1), 4)
    profile = [
        (-.005 if strong else .003,0,.027,.031*jaw,.044),
        (.016,0,.021,.053*jaw,.066),
        (.035,0,.013,.064*jaw,.077),
        (.054,0,.006,.072*cheek,.087),
        (.069,0,.002,.078*cheek,.091),
        (.087,0,-.001,.084*cheek,.092),
        (.101,0,-.002,.086*cheek,.089),
        (.117,0,-.004,.083,.082),
        (.129,0,-.001,.084,.086),
        (.149,0,-.002,.085,.088),
        (.174,0,-.008,.080,.084),
        (.199,0,-.011,.065,.069),
        (.214,0,-.011,.043,.047),
        (.217,0,-.011,.021,.024)
    ]
    sides = 36 if identifier in ("hero", "sanya", "boss", "valentina", "rita", "lekha", "driver_kostya") else 28
    verts=[]
    for row,(z,x,y,w,d) in enumerate(profile):
        if row >= 9 and identifier in ("mikhail","hero","sanya","retired"):
            d *= .935
        for i in range(sides):
            t=i*math.tau/sides
            sx=math.cos(t)
            sy=math.sin(t)
            sx *= broad
            if row <= 2:
                sx /= broad
            if row >= 7:
                sx /= 1+(broad-1)*min(1,(row-7)/4)
            if row >= 9 and identifier in ("mikhail","hero","sanya","retired"):
                sx *= .94
            yy=math.copysign(abs(sy)**.78,sy)
            # The lower face projects slightly further at the lip and chin.
            xx=sx*w
            upper=max(0,sy)
            if row in (3,4,5):
                yy-=.009*upper**9
            if row==6:
                yy+=.035*upper*(1-upper**8)
            # Shape the cheekbones and chin under the warm face texture.
            # The old continuous horizontal rings made cheeks look cylindrical.
            if row in (4, 5, 6):
                yy += (.095 if rounder else .062)*upper*math.exp(-((abs(xx)-.046)/.021)**2)
            lower = (1-upper)*min(1,max(0, (.066-z)/.05))
            lift = .015*lower + (.0035*math.sin(t*2)*upper if row in (4,5) else 0.)
            verts.append((x+xx,y+d*yy,z+lift))
    faces=[tuple(reversed(range(sides)))]
    values=[0]
    for row in range(len(profile)-1):
        for i in range(sides):
            a=row*sides+i
            c=row*sides+(i+1)%sides
            faces.append((a,c,c+sides,a+sides))
            if stubble and (row<2 or (row<3 and (i not in (4,5))) or (row<5 and i in (0,1,8,9))):
                values.append(len(skin)+1)
            else:
                values.append(1 if row in (0,6) or (row==5 and i in (3,6)) else 2)
    faces.append(tuple(range(len(verts)-sides,len(verts))))
    values.append(2)
    face=b.surface(head,"Лицо",verts,faces,skin+chins,values,True)
    paint_face(b,face,identifier)
    # The bridge of the nose is rounded in profile; small nostrils stay put.
    tip = .123 if hero else .120 if strong else .109 if female else .115
    nose = .93 if female else 1.13 if strong else 1.0
    b.loft(head,"Нос",[
        (.078,0,.089,.008*nose,.003),
        (.082,0,.095,.015*nose,.011),
        (.087,.0006,.099,.016*nose,tip-.102),
        (.092,.0009,.100,.014*nose,tip-.100),
        (.097,.0007,.100,.012*nose,tip-.102),
        (.104,0,.095,.010*nose,.014),
        (.110,0,.091,.009*nose,.012),
        (.124,0,.082,.008*nose,.010),
        (.14,0,.077,.01*nose,.010),
    ], light,sides=16,bands=lambda r,i:0 if r < 2 else 1)
    tip_tone = b.palette(spec["skin"],(.89,1.00))
    for s in (-1,1):
        orb(b,head,"Крыло носа",(.013*s*nose,.096,.086),(.007,.008,.005),tip_tone,sides=10)
    brow_color = "66524B" if identifier == "boss" else "653D2D" if identifier in ("olya","rita") else spec["hair"]
    eyebrow = b.palette(brow_color,(.68,.86,.93))
    eye_color = {"timur":"46635E", "olya":"58685C", "rita":"397571", "officer":"476271",
                 "valentina":"79503A", "lekha":"735435", "student":"596B4E", "sanya":"826037"}
    iris = b.palette(eye_color.get(identifier,"724832"),(.43,.84,1.37),1)
    pupil = b.palette("271F24",(.8,1))
    white = b.palette("F6EAD8",(.95,1.0))
    glint = b.palette("FFFEF8",(.98,1.0))
    gold = b.palette("DEAD63",(.8,1))
    for s in (-1,1):
        orb(b,head,"Ухо",(s*.084*broad,.004,.099),(.016,.019,.030),skin,-s*.22,sides=16)
        orb(b,head,"Ушная раковина",(s*.089*broad,.018,.103),(.008,.006,.015),skin_dark,-s*.24)
        sweep(b,head,"Завиток",[
            (s*.089*broad,.019,.094,.002),(s*.095*broad,.016,.110,.003),
            (s*.091*broad,.016,.118,.004),(s*.084*broad,.020,.113,.002),
        ],[light[1]],sides=6,steps=3)
        orb(b,head,"Ноздря",(s*.013*nose,.102,.085),(.005,.004,.003),skin_dark)
        eyex=.0338*s
        eyey=.0802
        eyez=.1178
        orb(b,head,"Тень глазницы",(eyex,.0756,.116),(.022,.006,.012),[skin_dark[2]],-s*.05,14,-s*.29)
        orb(b,head,"Глаз",(eyex,eyey,eyez),(.019,.0077,.0097 if female else .0087),white,-s*.04,16,-s*.28)
        iris_ring(b,head,eyex,eyez+.0005,s,iris)
        orb(b,head,"Зрачок",(eyex,.08965,eyez+.0008),(.00445,.00175,.0051),pupil,sides=12)
        orb(b,head,"Блик",(eyex-.00235,.09135,eyez+.00355),(.0018,.0011,.0018),glint,sides=8)
        curved(b,head,"Веко",sorted([
            (.014*s,.089,.119,.001,.001),
            (.025*s,.090,.125,.0018,.00125),
            (.037*s,.088,.127,.002,.0015),
            (.047*s,.0831,.125,.0017,.0015),
            (.054*s,.078,.121,.001,.0008)]),eyebrow,6)
        brow = .0054 if strong else .003 if female else .0047
        angle = .003 if hero or strong else .001
        raised = .004 if s==1 and identifier in ("hero","sanya","rita","olya","timur","boss","valentina") else 0
        curved(b,head,"Бровь",sorted([
            (.012*s,.086,.136-angle+raised,.002,.0011),
            (.021*s,.086,.135-angle+raised,.0036,brow*.91),
            (.035*s,.083,.137+raised,.0046,brow),
            (.047*s,.079,.139+raised,.0036,brow*.85),
            (.056*s,.071,.138+angle,.0029,brow*.61),
            (.065*s,.061,.131+angle,.001,.0006)]),eyebrow,8)
        if identifier in ("boss","hero","mayor","valentina","foreman","retired"):
            curved(b,head,"Морщинка", sorted([
                (.021*s,.087,.104,.001,.0007),(.035*s,.085,.101,.001,.0014),(.052*s,.076,.105,.001,.001)]),skin_dark,4)
        if identifier=="timur":
            frame=b.palette("362D2E",(.93,1))
            ring=[]
            for index in range(12):
                theta=index*math.tau/12
                for r in (.020,.024):
                    x=.034*s+math.cos(theta)*(r+.004)
                    ring.append((x,.103-abs(x)*.212,.116+math.sin(theta)*r))
            b.surface(head,"Оправа",ring,[(i,i+1,(i+3)%24,(i+2)%24) for i in range(0,24,2)],frame)
            b.round_box(head,"Дужка очков",(.072*s,.057,.124),(.005,.079,.004),frame,(.05,0,.3*s),0)
    if identifier=="lida":
        orb(b,head,"Родинка",(.045,.080,.069),(.003,.002,.003),eyebrow)
    if identifier=="timur":
        b.round_box(head,"Переносица оправы", (0,.104,.12), (.019,.005,.005),frame,bevel=.0)
    # The mouth pivots with the game voice and follows two independent brows.
    mouth=b.palette("6A3A39" if female else "4D3430",(.87,1.0))
    lower=b.palette("AB5F5B" if female else "9D6452",(.93,1.0))
    # Mouth and lower lip scale independently with the recorded voice.
    # Keep the corner arc shallow so a stressed vowel does not reach the nose.
    smile = .0028 if identifier in ("hero","sanya","olya","mayor","zhenya") else -.0018 if identifier in ("boss","officer","lida") else .0012
    radius=.03 if not female else .025
    lip=[]
    for u in (-1,-.65,-.25,0,.25,.65,1):
        x=radius*u
        y=.093-(.004*u*u)
        z=.054+smile*(u**2)+(.0011*u if identifier in ("hero","rita","timur") else 0)
        lip.append((x,y,z,.0027,.0025-.00195*u*u))
    curved(b,head,"Рот",lip,mouth)
    curved(b,head,"Зубы",[(x,y+.0029,z+.0011,.001,.00155) for x,y,z,_,_ in lip[1:-1]],white)
    curved(b,head,"Губы",[(x,y+.0002,z-.003,.002,.0019) for x,y,z,_,_ in lip[1:-1]],lower,8)


def town_outfits(b, torso, head, hair, hips, identifier, spec):
    jacket = b.palette(spec["jacket"])
    accent = b.palette(spec["stripe"])
    shirt = b.palette(spec["shirt"])
    shadow = b.palette(spec["cuffs"])
    brass = b.palette("C69A54")
    if identifier in ("driver_kostya","officer","mayor","boss"):
        collar = b.palette("C7493D") if identifier=="boss" else shadow
        point = .315 if identifier=="boss" else .300 if identifier in ("officer","mayor") else .24
        b.surface(torso,"Выходная рубашка", [
            (-.076,.090,.477),(.076,.090,.477),(-.061,.119,.403),(.061,.119,.403),
            (-.043,.125,.358),(.043,.125,.358),(0,.127,point)],
            [(0,1,3,2),(2,3,5,4),(4,5,6)],shirt,smooth=True)
        for s in (-1,1):
            b.surface(torso,"Ворот", [
                (.055*s,.099,.496),(.104*s,.064,.486),(.048*s,.126,.432),(.117*s,.103,.452),
                (.033*s,.134,.379),(.094*s,.118,.414),(.002*s,.133,point),(.016*s,.136,point-.014)],
                [(0,1,3,2),(2,3,5,4),(4,5,7,6)],[collar[2]],smooth=True)
        if identifier in ("officer","mayor"):
            tie = b.palette("212638") if identifier=="officer" else accent
            b.round_box(torso,"Галстук",(0,.133,.435),(.042,.021,.045),tie)
            b.surface(torso,"Узел", [
                (-.009,.135,.42),(.009,.135,.42),(.019,.146,.336),(0,.146,.307),(-.019,.146,.336)],
                [(0,1,2,3,4)],tie)
            for i in range(3):
                orb(b,torso,"Пуговица",(.013,.13-i*.006,.259-i*.079),(.008,.008,.008),brass)
        if identifier=="officer":
            for s in (-1,1):
                b.round_box(torso,"Погон",(s*.169,.004,.459),(.114,.06,.017),accent,(0,s*.15,0))
                b.round_box(torso,"Лычка",(s*.169,.004,.467),(.106,.055,.012),jacket,(0,s*.15,0))
                for i in (-1,0,1):
                    orb(b,torso,"Значок",(s*.168+.025*i,.006,.479-s*.004*i),(.008,.008,.007),brass,sides=6)
            b.round_box(torso,"Нагрудный знак",(.123,.145,.34),(.058,.013,.032),brass,(0,0,-.29))
            b.loft(hips,"Пояс",[(.045,0,0,.19,.126),(.09,0,0,.19,.126)],shadow)
        elif identifier=="driver_kostya":
            for i in range(4):
                b.round_box(torso,"Клетка", (0,.141,.28+.043*i),(.104,.008,.009), b.palette("B87C60"), bevel=0.)
            b.round_box(torso,"Линия", (.022,.145,.349),(.01,.007,.163), shadow, bevel=0.)
        elif identifier=="boss":
            tape=b.palette("C1CACC")
            b.loft(torso,"Полоса",[(.198,0,0,.177,.104),(.232,0,.001,.182,.111)],tape,sides=22)
            b.round_box(torso,"Кармашек",(.124,.100,.327),(.077,.014,.092),shadow,(0,0,-.48))
            for i in range(3):
                b.round_box(torso,"Знак медслужбы",(.125,.112,.332),(.012,.008,.060),tape,
                    (0,i*math.pi/3,-.48),0.)
            cord=b.palette("24212A")
            for s in (-1,1):
                sweep(b,torso,"Трубка стетоскопа",[
                    (.074*s,-.023,.468,.005),(.099*s,.041,.498,.006),(.105*s,.090,.471,.006),
                    (.074*s,.137,.379,.006),(.065*s,.139,.308,.006),
                    (.042*s,.136,.27,.006),(.0,.134,.247,.005)],cord,sides=9,steps=3)
            orb(b,torso,"Мембрана",(0,.137,.247),(.021,.009,.021),b.palette("7492B1"))
            orb(b,torso,"Сердцевина",(0,.146,.247),(.016,.003,.016),tape)
        elif identifier=="mayor":
            b.round_box(torso,"Платочек",(.115,.118,.343),(.084,.016,.022),shirt,(0,.06,-.27))
            orb(b,torso,"Значок",(.095,.123,.404),(.014,.007,.017),brass)
            for s in (-1,1):
                orb(b,hair,"Висок с проседью",(s*.088,-.024,.145),(.02,.049,.053),b.palette("705248"))
    if identifier in ("petrovich","zhenya"):
        denim = b.palette(spec["pants"])
        b.surface(torso,"Комбинезон", [
            (-.149,.091,.038),(0,.139,.027),(.149,.091,.038),(-.107,.117,.299),
            (0,.142,.316),(.107,.117,.299)],[(0,1,4,3),(1,2,5,4)],denim)
        b.round_box(torso,"Карман",(.0,.143,.21),(.138,.021,.106),denim)
        for s in (-1,1):
            b.trim_front(torso,"Лямка",[
                (s*.084,.126,.278),(s*.108,.124,.368),(s*.148,.056,.458),
                (s*.142,-.046,.466), (s*.104,-.099,.331),(s*-.065,-.112,.064)],.049,accent)
            b.round_box(torso,"Пряжка", (s*.09,.137,.310), (.055,.015,.037), brass, bevel=0.)
            b.round_box(torso,"Щель", (s*.09,.146,.310), (.041,.007,.021), denim, bevel=0.)
    if identifier in ("petrovich","mayor","driver_kostya","foreman"):
        whisker=b.palette(spec["hair"])
        for s in (-1,1):
            curved(b,head,"Ус",sorted([
                (s*.0001,.099,.070,.009,.006),(s*.014,.101,.068,.011,.010),
                (s*.03,.096,.065,.010,.009), (s*.046,.086,.060,.006,.006),(s*.051,.082,.057,.001,.002)]),whisker,8)
        if identifier=="petrovich":
            frame=b.palette("463935")
            glass=b.palette("667385")
            for s in (-1,1):
                orb(b,hair,"Очки",(.039*s,.083,.188),(.039,.022,.029),frame,lean=-s*.3)
                orb(b,hair,"Стекло",(.039*s,.093,.191),(.031,.019,.023),glass,lean=-s*.3)
            b.round_box(hair,"Перемычка",(0,.086,.19),(.036,.016,.011),brass)
    if identifier in ("rita","zhenya","sanya","petrovich","olya","lida"):
        curls=b.palette(spec["hair"],(.87,1,1.08))
        for i in range(9):
            theta=i*math.tau/9
            y=.069*math.sin(theta)-.003
            x=.074*math.cos(theta)
            z=.184+.022*math.sin(theta)+.01*math.sin(theta*3)
            if identifier=="sanya" and y<0:
                continue
            if identifier=="rita":
                z+=.024
            orb(b,hair,"Прядка",(x,y,z),(.036,.033,.04),curls,
                roll=.57*math.cos(theta),lean=.8*math.sin(theta))
    if identifier=="sanya":
        cap=b.palette("4D4D64")
        b.loft(hair,"Кепка задом наперёд", [
            (.143,0,-.026,.099,.095),(.164,0,-.026,.101,.099),
            (.210,.004,-.027,.091,.089),(.243,.0,-.024,.055,.064),(.25,0,-.023,.022,.02),
        ],cap,sides=14)
        b.round_box(hair,"Козырёк", (0,-.114,.159),(.163,.131,.012),cap,(.056,-.022,.03))
        b.round_box(hair,"Фиксатор",(0,.074,.161),(.092,.017,.013),b.palette("292D38"),bevel=0.)
    if identifier=="rita":
        b.loft(torso,"Воротник",[(.434,0,.008,.102,.091),(.478,0,.011,.099,.089),
               (.491,0,.012,.094,.086),(.496,0,.012,.086,.078)],jacket)
    if identifier=="valentina":
        decorative_collar(b, torso)
        for s in (-1,1):
            b.surface(torso,"Воротничок",[(s*.058,.061,.491),(s*.12,.049,.462),(s*.109,.112,.403),
                (s*.021,.13,.374)],[(0,1,2,3)],accent)
            for y in (.0,.032):
                orb(b,torso,"Вышивка",(s*(.058+y), .126-y*.4,.403+y),(.011,.008,.011),shirt,sides=6)
    if identifier=="lida":
        b.round_box(torso,"Пояс", (0,.136,.116),(.264,.013,.026),accent,bevel=0)


def belongings(b):
    flowers=b.empty("MarketFlowers")
    green=b.palette("4F8147")
    paper=b.palette("D4A374")
    wrap=b.palette("994959")
    center=b.palette("EDB13C")
    petal=[b.palette(c) for c in ("F8E7C3","BD758D","9671B4","F9F4CA")]
    b.loft(flowers,"Бумага",[(-.109,0,0,.026,.026),(.024,0,0,.017,.018),(.19,0,.01,.087,.087)],paper,sides=10,uneven=.045)
    b.loft(flowers,"Тесьма",[(.025,0,0,.025,.025),(.046,0,0,.03,.03)],wrap,sides=10)
    for i in range(9):
        angle=math.tau*i/8.
        r=.087 if i<8 else .007
        x=math.cos(angle)*r
        y=math.sin(angle)*r
        z=.23+.015*math.sin(angle*3)+(.032 if i==8 else 0)
        b.loft(flowers,"Стебель",[(.033,0,0,.0035,.0035),(z,x,y,.004,.004)],green,sides=5)
        orb(b,flowers,"Листик",(x*.92,y*.92,.19),(.013,.018,.05),green,roll=-math.cos(angle)*.6,sides=6,bands=3)
        orb(b,flowers,"Бутон",(x,y,z),(.024,.026,.016),petal[i%4],sides=7,bands=3)
        for k in range(5):
            t=k*math.tau/5.
            orb(b,flowers,"Лепесток",(x+math.cos(t)*.024,y+math.sin(t)*.024,z+.003),
                (.015,.014,.012),petal[i%4],sides=5,bands=3)
        orb(b,flowers,"Пыльца",(x,y,z+.012),(.011,.011,.011),center,sides=7,bands=3)
    disc=b.empty("Sleeve")
    sleeve=b.palette("315366")
    groove=b.palette("272432")
    label=b.palette("D85336")
    b.round_box(disc,"Конверт",(.071,.012,.03),(.287,.012,.297),sleeve,bevel=0)
    # The record peeks out of the angled sleeve.
    for i,(r,color) in enumerate([(.132,groove),(.046,label),(.009,paper)]):
        y=.022+.004*i
        points=[(.114+r*math.cos(k*math.tau/32),y,.059+r*math.sin(k*math.tau/32)) for k in range(32)]
        b.surface(disc,"Винил",points,[tuple(range(32))],color)
    b.surface(disc,"Уголок",[(-.072,.033,-.118),(.214,.033,-.118),(-.072,.033,.179)],[(0,1,2)],sleeve)
    for i in range(2):
        b.round_box(disc,"Узор",(-.006,.037,-.069+i*.027),(.086,.004,.018),center if i else label,bevel=0.)
    star=b.empty("FairStar")
    magnet = b.palette("523F3C")
    red=b.palette("A34235")
    for ring,(r,y,paint) in enumerate(((.095,-.004,magnet),(.085,.008,center),(.052,.011,red))):
        outline=[(math.sin(k*math.tau/10)*r*(1 if k%2==0 else .49),y,
                  .055+math.cos(k*math.tau/10)*r*(1 if k%2==0 else .49)) for k in range(10)]
        vertices=outline+[(x,y-.012,z) for x,y,z in outline]
        faces=[tuple(reversed(range(10))),tuple(range(10,20))]+[
            (i,(i+1)%10,(i+1)%10+10,i+10) for i in range(10)]
        b.surface(star,"Звезда",vertices,faces,paint)
    return [(flowers,"flowers"),(disc,"disc"),(star,"star")]


def paint_face(b, head_mesh, identifier):
    slot=list(b.PAINT.keys()).index(identifier)
    for polygon in head_mesh.data.polygons:
        for loop in polygon.loop_indices:
            v=head_mesh.data.vertices[head_mesh.data.loops[loop].vertex_index].co
            x=min(.98,max(.02,.5+v.x/.245))
            y=min(.98,max(.02,(v.z+.011)/.238))
            head_mesh.data.uv_layers.active.data[loop].uv=((slot+x)*.25,.25+.25*y)


def paint_cloth(b, garment, identifier, sides):
    slot=list(b.PAINT.keys()).index(identifier)
    uv=garment.data.uv_layers.active.data
    count=len(garment.data.vertices)//sides
    for polygon in garment.data.polygons:
        if len(polygon.vertices)!=4:
            continue
        last=any(v%sides==sides-1 for v in polygon.vertices)
        for loop in polygon.loop_indices:
            v=garment.data.loops[loop].vertex_index
            u=1.0 if v%sides==0 and last else (v%sides)/sides
            t=(v//sides)/(count-1)
            uv[loop].uv=((slot+.025+.95*u)*.25,.25*(.025+.95*t))


def swatch_pixel(cache,x,y,rng):
    """Tonal modelling for the small face and fabric UV islands, in linear rows."""
    width = 128
    slot = x//width
    if slot>=len(cache):
        return (54,45,40)
    hero,spec,skin,jacket=cache[slot]
    u=(x%width+.5)/width
    v=1.-(y%width+.5)/width
    if y<384:
        px=(u-.5)*.245
        p=abs(px)
        z=v*.238-.011
        grain=rng.uniform(-1.25,1.25)
        # Soft cheek flush and occlusion under eyelids and chin.
        shade = (.895+.163*min(1,z/.078)-.092*(p/.11)**2-
                 .128*math.exp(-((p-.034)/.022)**2-((z-.117)/.016)**2))
        blush = math.exp(-((p-.048)/.022)**2-((z-.088)/.019)**2)
        shade -= .095*math.exp(-((p-.018)/.011)**2-((z-.080)/.007)**2)
        shade -= .102*math.exp(-((p-.000)/.026)**2-((z-.044)/.004)**2)
        shade += .106*math.exp(-((p-.049)/.028)**2-((z-.095)/.010)**2)
        shade += .076*math.exp(-((p-.003)/.038)**2-((z-.147)/.015)**2)
        shade += .067*math.exp(-(p/.023)**2-((z-.029)/.008)**2)
        if hero in ("boss","mayor","petrovich","mikhail","valentina","hero","driver_kostya"):
            # Laughter lines and brow folds, kept soft enough to read at eye level.
            age = 1.0 if hero in ("boss","mayor","mikhail") else .6
            edge = .019 + .3*(.085-z) + .008*math.sin((z-.045)*67)
            shade -= age*.149*math.exp(-((p-edge)/.0025)**2-((z-.065)/.016)**2)
            shade -= age*.115*math.exp(-((p-.010)/.003)**2-((z-.141)/.009)**2)
            shade -= age*.113*math.exp(-((z-.104+.002*math.cos(p*132))/.002)**2-((p-.035)/.017)**2)
            for j in range(2):
                crease = z-.154-j*.009+.004*math.cos(p*47+j)
                shade -= age*.069*math.exp(-(p/.048)**2-(crease/.0018)**2)
                shade += age*.052*math.exp(-(p/.048)**2-((crease-.003)/.0023)**2)
        values=[shade*c+grain+light*blush for c,light in zip(skin,(16,-9,-5))]
        if hero in ("hero","lekha","sanya","zhenya","foreman"):
            stubble = .048+.008*(p/.052)**2+.51*max(0,p-.051)
            if hero=="lekha":
                stubble+=.006
            fill=max(0,min(1,.5+(stubble-z)*63))
            if z<.07 and z>.058 and p<.027:
                fill=max(fill,.31)
            weight=fill*(.75 if hero=="lekha" else .44 if hero=="hero" else .245)
            fibre=rng.uniform(-16,10)*fill
            values=[c*(1-weight)+e*weight+fibre for c,e in zip(values,(76,55,49))]
        if hero in ("rita","zhenya","sanya") and blush>.21 and rng.random()<.066:
            values=[c*.76 for c in values]
    else:
        # Faded cloth has broad, soft folds. Tiny thread contrast survives mipmaps.
        crease=math.exp(-((v-.27+.038*math.sin(u*math.tau*1.65))/.034)**2)
        cap=math.exp(-((v-.72+.026*math.sin(u*math.tau))/.036)**2)
        fade=.91+.11*v+.053*math.cos(u*math.tau*2.0-1.4)-.081*crease+.045*cap
        fade-=.031*math.sin(v*math.tau*3+u*math.tau*2)
        # Side-seam shading, soft compression folds at the waist, fine twill.
        side = abs(math.sin(math.tau*u))
        fade -= .088*math.exp(-((side-.09)/.19)**2-((v-.76)/.22)**2)
        pull = v + .085*math.sin(math.tau*u*1.95)
        fade += (.047*math.cos(pull*59)-.037*math.sin(pull*36))*math.exp(-((v-.19)/.145)**2)
        grain=rng.uniform(-2.7,2.7)+1.8*math.sin(x*1.9+y*2.2)
        values=[c*fade+grain for c in jacket]
    return tuple(max(0,min(255,round(c))) for c in values)

PASSERS_BY = {
    "courier": {
        "name": "Парень на подработке", "scale": 1.018, "build": .922, "skin": "B27554",
        "jacket": "33817B", "cuffs": "1F494C", "stripe": "D79533", "shirt": "F2DBB4",
        "pants": "344052", "sneakers": "C0753B", "hair": "3F322E", "sole": "CEB598",
        "face_width": .988,
    },
    "tenant": {
        "name": "Сосед с четвёртого", "scale": .986, "build": 1.156, "skin": "BA856C",
        "jacket": "6F5975", "cuffs": "443C52", "stripe": "CCAF8D", "shirt": "497685",
        "pants": "51423D", "sneakers": "363235", "hair": "77554A", "sole": "393238",
        "face_width": 1.112,
    },
    "gardener": {
        "name": "Соседка с дачи", "scale": .977, "build": 1.015, "skin": "BD8B6E",
        "jacket": "557C67", "cuffs": "464451", "stripe": "E5B650", "shirt": "CC9F6C",
        "pants": "3D4551", "sneakers": "965647", "hair": "914E3A", "sole": "382F35",
        "face_width": 1.024,
    },
    "inspector": {
        "name": "Сотрудница патруля", "scale": .981, "build": .98, "skin": "C28A73",
        "jacket": "354267", "cuffs": "263152", "stripe": "B74436", "shirt": "91A6C5",
        "pants": "313B58", "sneakers": "282937", "hair": "44352F", "sole": "312D38",
        "face_width": .993,
    },
}


def local_details(b, torso, head, hair, identifier, spec):
    wool = b.palette(spec["stripe"])
    edge = b.palette(spec["cuffs"])
    shirt = b.palette(spec["shirt"])
    lock = b.palette(spec["hair"])
    if identifier == "courier":
        b.loft(hair, "Вязаная шапка", [
            (.147, 0, -.008, .103, .105), (.164, 0, -.007, .108, .112),
            (.185, .001, -.007, .107, .110), (.187, 0, -.007, .100, .106),
            (.226, .004, -.015, .091, .086), (.268, .011, -.034, .05, .049),
            (.273, .019, -.044, .021, .031),
        ], wool, sides=14, uneven=.017)
        b.round_box(hair, "Нашивка", (.04, .100, .165), (.036,.008,.019), edge, (0,0,-.37))
        b.round_box(hair, "Стежок", (.042, .104, .165), (.021,.002,.004), wool, (0,0,-.37), bevel=0.)
        b.trim_front(torso, "Широкая лямка", [
            (-.114,.052,.453), (-.078,.114,.393), (.007,.128,.254), (.141,.092,.082),
            (.174,.004,.076), (.100,-.104,.222), (-.095,-.083,.394), (-.114,.052,.453)
        ], .043, edge)
        b.round_box(torso, "Сумка курьера", (.019,.131,.23), (.246,.088,.121), edge, (-.031,.58,0))
        b.round_box(torso, "Молния", (.031,.178,.247), (.201,.008,.011), shirt, (-.031,.58,0), 0)
    if identifier == "tenant":
        for s in (-1,1):
            orb(b,head, "Усы", (s*.026,.092,.069), (.032,.01,.01), lock, roll=s*.23)
            b.round_box(torso, "Клапан", (.092*s,.105,.293), (.083,.023,.028), edge, (.05,0,-s*.32))
            b.round_box(torso, "Карман", (.092*s,.094,.244), (.082,.022,.088), b.palette(spec["jacket"]), (.11,0,-s*.32))
        for y in range(5):
            orb(b,torso, "Пуговица", (0,.132 if y<2 else .114,.363-y*.069), (.008,.008,.008), wool)
        for i in range(5):
            orb(b,hair, "Чёлка", (-.054+i*.028,.060-.006*i,.183+i*.003), (.034,.03,.041), lock, roll=.86)
    if identifier == "gardener":
        for s in (-1,1):
            for i in range(6):
                orb(b,hair, "Каре", (s*(.078+.01*math.sin(i)),.015-.017*i,.107-.006*i),
                    (.034,.044,.081), lock, roll=-.17*s, lean=.26)
            orb(b,head, "Серьга", (.086*s,.019,.072), (.009,.007,.013), wool)
        for i in range(4):
            orb(b,hair,"Чёлка", (-.048+.032*i,.059,.174+.008*i),(.034,.022,.036),lock,roll=-.59)
        b.loft(torso, "Шейный платок", [
            (.402,0,0,.132,.11),(.461,0,0,.128,.104),(.486,0,.01,.093,.107)], wool)
        for s in (-1,1):
            b.round_box(torso, "Узел", (.059+s*.023,.121,.387),(.044,.036,.126),wool,(.019,-.46*s,.16))
        b.round_box(torso,"Сумка",(-.158,-.088,.049),(.114,.136,.241),edge,(.04,-.12,.21))
        b.trim_front(torso, "Ремень", [
            (-.165,-.107,.108),(-.115,-.086,.417),(-.117,.023,.479),
            (-.115,.097,.401),(-.141,.066,.224),(-.172,-.001,.102)
        ], .029, shirt)
    if identifier == "inspector":
        orb(b,hair, "Пучок", (0,-.102,.121),(.067,.067,.069),lock)
        for i in range(5):
            orb(b,hair, "Чёлка", (-.052+.027*i,.056,.182+.002*i),(.03,.027,.037),lock,roll=-.7)



def sweep(b, parent, name, controls, tint, sides=7, steps=2):
    """Tapered Catmull-Rom tube. Transport a normal along the strand."""
    guide = list(map(Vector, controls))
    line = []
    for index in range(len(guide) - 1):
        a, d = guide[max(0, index - 1)], guide[min(index + 2, len(guide)-1)]
        c, e = guide[index], guide[index + 1]
        for j in range(steps):
            t = j / steps
            line.append(.5 * (2*c + t*(-a+e) + t*t*(2*a-5*c+4*e-d) + t**3*(-a+3*c-3*e+d)))
    line.append(guide[-1])
    tangent = (line[1].xyz - line[0].xyz).normalized()
    across = tangent.orthogonal().normalized()
    verts = []
    for idx, p in enumerate(line):
        tangent = (line[min(idx+1,len(line)-1)].xyz - line[max(0,idx-1)].xyz).normalized()
        across = (across - tangent * tangent.dot(across)).normalized()
        normal = tangent.cross(across)
        for i in range(sides):
            t = math.tau*i/sides
            verts.append(tuple(p.xyz + max(.00025,p.w) * (across*math.cos(t)+normal*math.sin(t))))
    faces = [tuple(reversed(range(sides)))]
    for j in range(len(line)-1):
        for i in range(sides):
            k = j*sides + i
            q = j*sides + (i+1)%sides
            faces.append((k,q,q+sides,k+sides))
    faces.append(tuple(range(len(verts)-sides,len(verts))))
    return b.surface(parent,name,verts,faces,tint,[min(1,len(tint)-1)]*len(faces),True)


def track_cap(b, head, hair, spec):
    cap = b.empty("Cap_hero",head)
    twill = b.palette("403943", (.74,.89,1,1.09), 3)
    piping = b.palette("625555", (.92,1), 2)
    colours = b.palette(spec["hair"], (.75,.91,1.12,1.21), 3)
    # Overlapping curls extend from under the band, with a taper at the nape.
    b.loft(hair,"Затылок", [
        (.042,0,-.066,.036,.022),(.059,0,-.062,.064,.039),
        (.076,0,-.055,.084,.057),(.119,0,-.037,.098,.084),
        (.156,0,-.023,.094,.088),(.191,.003,-.024,.073,.074),
    ], colours, sides=20, uneven=.011, bands=lambda row,i: min(2,1+int(row>2)))
    for n in range(16):
        t = (n+.5)/16*math.pi
        x,y = math.cos(t),-math.sin(t)
        f = .012*math.sin(n*2.31)
        points = [
            (x*.081, y*.083-.024, .15,.016),
            (x*.084+.006*y+f*.45, y*.089-.036,.126,.018),
            (x*.092+.013*y+f*.6, y*.087-.034,.098-f,.015),
            (x*.082+.017*y+f, y*.083-.031,.074+f,.011),
            (x*.102+.026*y+f*.85, y*.091-.02,.059+f,.001),
        ]
        sweep(b,hair,"Вихор",points,[colours[1 + (n*17%2)]],sides=6)
        if n % 2 == 1:
            sweep(b,hair,"Блик на пряди",[(px+x*r*.979, py+y*r*.979,pz,.0013 if i<4 else .0003)
                  for i,(px,py,pz,r) in enumerate(points)], [colours[3]],sides=4)
    for s in (-1,1):
        for i in range(3):
            sweep(b,hair,"Под козырьком",[
                (s*.026,.052,.178,.012),
                (s*(.041+.011*i),.074-.013*i,.16,.014),
                (s*(.067+.011*i),.057-.021*i,.130,.009),
                (s*(.077+.012*i),.048-.021*i,.096+.009*i,.001),
            ],[colours[1+i%3]])
    stitch_cap(b, cap, twill, piping)


def stitch_cap(b, cap, twill, piping):
    # Double-stitched panels meet at the brass cloth-covered button.
    crown = [
        (.144,0,-.01,.103,.115),(.149,0,-.01,.105,.117),(.16,0,-.01,.105,.117),
        (.181,0,-.013,.102,.115),(.205,.002,-.014,.093,.104),
        (.221,.003,-.014,.079,.092),(.234,.004,-.015,.058,.068),
        (.242,.005,-.017,.031,.037),(.245,.005,-.018,.011,.013),
    ]
    b.loft(cap,"Тулья",crown,twill,sides=36,uneven=.004,bands=lambda row,i: 1 if row<=1 else 2+int(i//6==1))
    for n in range(6):
        t = (n+.5)*math.tau/6
        seam = [(x+(w+.0009)*math.cos(t),y+(d+.0009)*math.sin(t),z,.0015) for z,x,y,w,d in crown[1:]]
        sweep(b,cap,"Отстрочка",seam,piping,sides=5)
        orb(b,cap,"Люверс",seam[3][:3],(.0033,.0033,.0033),[twill[0]])
    orb(b,cap,"Пуговица",(.005,-.018,.246),(.012,.012,.006),twill,sides=12)
    verts, faces = [],[]
    for ystep in range(6):
        v = ystep / 5
        for i in range(25):
            u = (i-12)/12
            x = u*(.080+.011*math.sin(v*math.pi)-.018*v**4)
            y = .052+v*(.126-.025*abs(u)**3)
            z = .173-.011*v-.014*u**2*(1+v*.46)+.004*math.sin(v*math.pi)
            verts.append((x,y,z))
    for j in range(5):
        for i in range(24):
            k=j*25+i
            faces.append((k,k+1,k+26,k+25))
    b.surface(cap,"Изогнутый козырёк",verts,faces,[twill[2]],smooth=True)
    edge = verts[::25] + verts[-24:] + list(reversed(verts[24:-1:25]))
    sweep(b,cap,"Окантовка козырька",[(*p,.0031) for p in edge],piping,steps=1)
    b.round_box(cap,"Хлястик",(.003,-.129,.155),(.076,.007,.013),[twill[1]],(.04,0,.0))
    b.round_box(cap,"Застёжка",(-.015,-.133,.155),(.021,.007,.015),b.palette("A88D63"))
    b.round_box(cap,"Пряжка",(-.015,-.137,.155),(.013,.004,.009),[twill[1]],bevel=0)
    for i in range(2):
        orb(b,cap,"Петля",(.005+i*.011,-.132,.155),(.002,.002,.002),[twill[0]])


def mall_knits(b):
    """The club cap clips to Cap_hero, scarf to Chest_hero, cuffs to each shin."""
    b.PAINT.clear()
    b.SWATCHES.clear()
    b.PALETTE.clear()
    b.RANDOM.seed(214)
    teal = b.palette("1D6068")
    blue = b.palette("34467B")
    cherry = b.palette("9A3748")
    honey = b.palette("EDAD43")
    snow = b.palette("FFEEBC")
    cap = b.empty("HorseCap")
    stitch_cap(b, cap, teal, honey)
    # A curved embroidered badge sits above the peak. The golden horse is
    # built from a filled profile and a raised edge at its mane.
    def badge(x, z, lift=0.):
        return x, .100 - (z - .19)*.61 - 4.*x*x + lift, z
    contour = [(-.017,.18),(-.013,.19),(-.007,.195),(-.015,.195),(-.02,.192),
               (-.023,.197),(-.013,.207),(-.01,.215),(-.005,.211),(.001,.216),
               (.007,.208),(.016,.203),(.022,.192),(.018,.193),(.02,.179)]
    b.surface(cap, "Конь", [badge(x,z,.0035) for x,z in contour],
              [tuple(range(len(contour)))], [honey[3]])
    sweep(b,cap,"Грива",[(*badge(x,z,.0047),.0016)
        for x,z in ((.002,.212),(.012,.204),(.017,.196),(.018,.183))],snow,sides=5)
    orb(b,cap,"Глаз",badge(-.009,.204,.005),(.0017,.0017,.0017),[teal[0]])
    sock = b.empty("NightSock")
    b.loft(sock,"Резинка носка",[
        (-.432,0,-.018,.053,.059),(-.398,0,-.018,.066,.068),
        (-.371,0,-.018,.065,.069),(-.364,0,-.018,.065,.069),
        (-.351,0,-.018,.064,.068),(-.342,0,-.018,.065,.069),
        (-.333,0,-.018,.065,.069),(-.328,0,-.018,.061,.064)],
        blue + snow + honey, sides=20, bands=lambda j,i: (1,2,6,2,10,2,1)[j])
    scarf = b.empty("KunisScarf")
    b.loft(scarf,"Шерстяной шарф",[
        (.395,.004,.018,.106,.106),(.42,.0,.012,.134,.118),
        (.434,.0,.016,.133,.113),(.446,.003,.012,.123,.114),
        (.452,-.006,.008,.12,.114),(.47,-.008,.016,.117,.108),
        (.481,-.011,.022,.111,.099),(.495,.003,.023,.103,.092),
        (.512,.006,.02,.099,.088),(.524,.002,.018,.096,.082),
        (.527,.0,.018,.081,.073)],cherry + honey + snow, sides=24, uneven=.016,
        bands=lambda j,i:(0,2,6,10,1,0,2,2,3,1)[j])
    for side,length in ((1,.198),(-1,.097)):
        for line in range(8):
            x = .012 + (.073 if side > 0 else -.017) + (line-3.5)*.008
            y = .137 if side > 0 else .151
            sweep(b,scarf,"Кисть",[(x,y,.431-length,.0032),(x+.002,y,.414-length,.003),
                  (x+.0015*math.sin(line*4),y-.003,.404-length-.002*(line%3),.0018)],
                  honey if line % 2 else snow,sides=5)
        b.loft(scarf,"Конец шарфа",[
            (.425-length, .085 if side>0 else -.005,.137 if side>0 else .151,.035,.015),
            (.435-length, .085 if side>0 else -.005,.138 if side>0 else .15,.037,.014),
            (.449-length, .083 if side>0 else -.003,.137 if side>0 else .151,.037,.016),
            (.458-length, .084 if side>0 else -.001,.134 if side>0 else .153,.038,.017),
            (.468-length, .083 if side>0 else .002,.134 if side>0 else .152,.038,.017),
            (.402,.058 if side>0 else .029,.142 if side>0 else .149,.042,.018),
            (.445,.042,.122,.047,.026),(.473,.043,.094,.041,.034)],
            cherry+honey+snow, sides=12, uneven=.026, bands=lambda j,i:(1,6,2,10,2,1,0)[j])
    material = b.prepare_atlas("mall_threads.png")
    for i,(root,name) in enumerate(((cap,"mall_cap"),(scarf,"mall_scarf"),(sock,"mall_sock"))):
        b.group_parts(root,material)
        b.export(root,name)
        root.location = (2.8+i*.427,-1.28,1.)


def valentina_hair(b, head, hair, spec):
    colors = b.palette(spec["hair"], (.78,.93,1.13,1.25), 3)
    gold = b.palette("C88D4B",(.92,1.2))
    pearl = b.palette("F5DCAC")
    for i in range(11):
        t = math.tau*(i+.5)/11
        x,y = math.cos(t),math.sin(t)
        # Sweep around the head in opposite directions from the parting.
        top = .218+.022*math.sin(t*3-.24)
        bottom = (.153 if y>.3 else .062)+.018*math.sin(t*4)
        strand = [
            (.005*x, .009*y-.013,.189,.019),
            (.051*x,.062*y-.015,top,.036),
            (.083*x,.076*y-.011,top-.014,.033),
            (.094*x-.008*y,.097*y-.019,(top+bottom)*.50,.032),
            (.096*x-.016*y,.089*y-.014,bottom+.007,.019),
            (.109*x-.031*y,.097*y-.008,bottom+.022,.002),
        ]
        sweep(b,hair,"Локон",strand,[colors[1+i%2]],sides=9,steps=3)
        sweep(b,hair,"Просвет",[(px+x*r,py+y*r,pz+.003,r*.076) for px,py,pz,r in strand],
              [colors[3]],sides=5,steps=3)
        if y>.17:
            curl = []
            for j in range(10):
                a = -.31 + j*.56
                r = .022-j*.0018
                curl.append((.093*x+.001+r*math.cos(a),
                             .10*y+.013+r*.22*math.sin(a),
                             bottom+.038+r*math.sin(a),
                             .007-j*.00067))
            sweep(b,hair,"Кудряшка",curl,[colors[2]],sides=7)
            sweep(b,hair,"Блик кудряшки",[(cx,cy+cr*.94,cz,cr*.17) for cx,cy,cz,cr in curl], [colors[3]],sides=5)
    for s in (-1,1):
        orb(b,head,"Кольцо серьги",(s*.094,.019,.077),(.007,.006,.008),gold)
        orb(b,head,"Жемчужина",(s*.096,.021,.063),(.010,.008,.012),pearl)
        sweep(b,head,"Лучик",[(s*.049,.071,.108,.001),(s*.058,.061,.104,.0013),
            (s*.068,.052,.102,.0005)],b.palette("9A6657"),sides=4)
    sweep(b,hair,"Чёлка",[
        (-.013,.076,.211,.013),(.012,.080,.227,.024),
        (.052,.083,.207,.023),(.066,.069,.169,.016),(.055,.074,.147,.002),
    ],[colors[2]],sides=9,steps=3)


def decorative_collar(b, torso):
    leaf = b.palette("85999F")
    floss = b.palette("DBD7CD")
    bead = b.palette("BD8D61")
    for s in (-1,1):
        for j in range(3):
            x=(.086+.017*math.sin(j*2))*s
            y=.105+.011*j
            z=.435-.04*j
            for n in range(5):
                a=(n+.18*j)*math.tau/5
                orb(b,torso,"Лепесток",(x+.010*math.sin(a),y,z+.010*math.cos(a)),
                    (.0045,.004,.008),floss,roll=a,sides=5)
            orb(b,torso,"Зёрнышко",(x,y+.004,z),(.005,.005,.005),bead,sides=6)
            if j<2:
                orb(b,torso,"Листочек",(x-.013*s,y+.006,z-.019),(.005,.004,.011),leaf,roll=-.63*s,sides=6)



def hostess(b, head, hair, gold):
    blonde = b.palette("D5A968", (.71,.89,1.0,1.12),4)
    # Side-swept fringe, short curls at the nape and larger locks at the temples.
    for i in range(16):
        t = i*math.tau/16 + .11
        x, y = math.cos(t), math.sin(t)
        drop = .13 + .038*y + .010*math.sin(3*t)
        strand = [
            (.037*x-.007,.039*y-.018,.215,.016),
            (.072*x+.017*y,.068*y-.011,.192+.013*x,.023),
            (.094*x+.023*y,.090*y-.018,drop+.015,.024),
            (.096*x+.009*y,.096*y-.011,drop-.01,.017),
            (.087*x-.014*y,.098*y-.002,drop-.012,.009),
            (.094*x-.021*y,.101*y-.004,drop+.001,.001),
        ]
        sweep(b,hair,"Волна",strand,[blonde[1+i%2]],sides=8,steps=3)
        sweep(b,hair,"Блик волос",[(px+x*r*.92,py+y*r*.94,pz+.001,r*.117) for px,py,pz,r in strand],
            [blonde[3]],sides=5,steps=3)
    sweep(b,hair,"Чёлка",[
        (-.05,.035,.212,.006),(-.024,.055,.213,.023),(.016,.079,.187,.022),
        (.049,.073,.167,.010),(.064,.064,.158,.001)],blonde,sides=9,steps=3)
    frames = b.empty("Glasses_olya", head)
    rim = b.palette("9B5037")
    lens = b.palette("543239")
    for s in (-1,1):
        orb(b,frames,"Оправа",(s*.037,.085,.207),(.036,.009,.026),rim,-s*.20,18,-s*.19)
        orb(b,frames,"Линза",(s*.037,.089,.208),(.033,.009,.022),lens,-s*.20,18,-s*.19)
        sweep(b,frames,"Блеск линзы",[
            (s*.025,.101,.215,.0005),(s*.039,.099,.223,.002),(s*.054,.093,.221,.0005)],
            [blonde[3]],sides=6)
        sweep(b,frames,"Дужка",[
            (s*.069,.079,.211,.004),(s*.096,.048,.183,.003),(s*.091,-.004,.145,.002)],rim)
        hoop = [(s*(.092+.009*math.cos(i*math.pi/8)),.021,.067+.014*math.sin(i*math.pi/8),.0026)
                for i in range(17)]
        sweep(b,head,"Серьга",hoop,gold,steps=1)
    sweep(b,frames,"Мостик",[(-.012,.091,.214,.003),(0,.094,.216,.003),(.012,.091,.214,.003)],rim)


def shift_manager(b, head, hair):
    silver = b.palette("928477", (.69,.88,1.07,1.22))
    temple = b.palette("76675C", (.85,1))
    # A receding hairline leaves a continuous patch of skin at the temples.
    b.loft(hair,"Седина",[
        (.081,0,-.064,.075,.041),(.111,0,-.053,.091,.065),
        (.146,0,-.041,.1,.084),(.175,0,-.034,.098,.087),
        (.201,0,-.034,.082,.088),(.22,-.005,-.032,.061,.059),(.225,-.012,-.027,.031,.031),
    ],silver,sides=22,uneven=.009,bands=lambda row,i: min(2,1+row//3))
    for i in range(9):
        x=(i-4)*.019
        z=.207-.010*((i-4)/4)**2
        depth=.056-abs(i-4)*.006
        sweep(b,hair,"Проседь",[
            (x-.012, .002,z-.01,.014),
            (x-.007, depth-.031,z+.006,.017),
            (x+.001, depth-.021,z+.008*math.sin(i*1.77),.014),
            (x+.015, depth-.008,z-.011,.008),
            (x+.021, depth,z-.020,.001),
        ],[silver[i%3]],sides=9,steps=3)
    for s in (-1,1):
        for j in range(3):
            sweep(b,hair,"Висок",[
                (s*.081,-.028,.186,.018),
                (s*.089,-.002,.173,.016),
                (s*.088,.016-.014*j,.148,.013),
                (s*.090,.029-.014*j,.117,.008),
                (s*.088,.034-.014*j,.107,.001),
            ],[silver[j+1]],sides=6)
        sweep(b,hair,"Бакенбарда",[
            (s*.089,.013,.143,.011),(s*.089,.031,.121,.01),
            (s*.087,.024,.096,.002)
        ],temple,sides=7)
