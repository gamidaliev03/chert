"""Generate the editable Blender roster and the matching Godot GLBs.

Run with Blender 4.5 in factory mode:
  blender -b --factory-startup -t 2 --python art/characters/build_roster.py
"""
import math
import sys
import random
import struct
import zlib
from pathlib import Path

import bpy
from mathutils import Euler, Vector


ART = Path(__file__).resolve().parent
sys.path.insert(0, str(ART))
sys.dont_write_bytecode = True
import people_detail

OUTPUT = ART.parent.parent / "game" / "characters" / "meshes"
OUTPUT.mkdir(parents=True, exist_ok=True)

SWATCHES = []
PALETTE = {}
RANDOM = random.Random(82)
SIDES = 18
TILES = 32
TILE_PX = 16
PAINT = {}
ATLAS_PX = TILES * TILE_PX

ROSTER = {
    "hero": {
        "name": "Чёрт", "scale": 1.0, "build": 1.0, "skin": "B78365",
        "jacket": "70393D", "cuffs": "512D35", "stripe": "C2A189",
        "shirt": "625C55", "pants": "343339", "sneakers": "424351",
        "hair": "43342C", "sole": "827668",
    },
    "sanya": {
        "name": "Санёк", "scale": 1.018, "build": 1.04, "skin": "C7926C",
        "jacket": "D39632", "cuffs": "AE702A", "stripe": "EAAF57",
        "shirt": "3F494D", "pants": "4C4840", "sneakers": "695849",
        "hair": "674632", "sole": "B6A184",
    },
    "timur": {
        "name": "Тимур", "scale": 0.993, "build": 0.97, "skin": "B68162",
        "jacket": "4C6C6B", "cuffs": "385756", "stripe": "638680",
        "shirt": "B6AD95", "pants": "625345", "sneakers": "5B4132",
        "hair": "372C2A", "sole": "83674A",
    },
    "lida": {
        "name": "Лида", "scale": 0.941, "build": 1.07, "skin": "BA856C",
        "jacket": "754C66", "cuffs": "B697AB", "stripe": "BC8BA4",
        "shirt": "5D5457", "pants": "443B40", "sneakers": "433737",
        "hair": "533A32", "sole": "302A2B",
    },
}

FRIDAY_CAST = {
    "valentina": {
        "name": "Валентина", "scale": 0.945, "build": 1.09, "skin": "C48E71",
        "jacket": "7D8CB8", "cuffs": "535E86", "stripe": "8C99C1",
        "shirt": "D4BEAD", "pants": "584755", "sneakers": "514149",
        "hair": "8A4932", "sole": "322D31", "skirt": True, "face_width": 1.098,
    },
    "boss": {
        "name": "Начальник", "scale": 1.036, "build": 1.11, "skin": "BF896B",
        "jacket": "36486F", "cuffs": "303945", "stripe": "465666",
        "shirt": "5B6176", "pants": "353F4A", "sneakers": "393332",
        "hair": "423836", "sole": "292624", "face_width": 1.15,
    },
    "olya": {
        "name": "Оля", "scale": 0.960, "build": 0.98, "skin": "D38F69",
        "jacket": "D87054", "cuffs": "AD4D40", "stripe": "DC9581",
        "shirt": "D8BFA1", "pants": "B59A82", "sneakers": "87614D",
        "hair": "A88451", "sole": "684B3E", "skirt": True, "short_sleeves": True,
        "hem": -0.272, "face_width": 1.015,
    },
    "mikhail": {
        "name": "Михалыч", "scale": 1.003, "build": 1.17, "skin": "A97D60",
        "jacket": "6A7353", "cuffs": "514E43", "stripe": "949774",
        "shirt": "7C695E", "pants": "645946", "sneakers": "44463B",
        "hair": "8D8580", "sole": "2B2E2B", "sleeves": "7B685C",
        "face_width": 1.18,
    },
}


def palette(color, tones=(0.85, 0.95, 1.0, 1.06), grain=5):
    colors = []
    for tone in tones:
        rgb = tuple(min(255, round(int(color[i:i + 2], 16) * (tone * .65 + .35))) for i in (0, 2, 4))
        key = rgb, grain
        if key not in PALETTE:
            PALETTE[key] = len(SWATCHES)
            SWATCHES.append(key)
        colors.append(PALETTE[key])
    return colors


def empty(name, parent=None, location=(0, 0, 0)):
    node = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(node)
    node.parent = parent
    node.location = location
    node.empty_display_type = 'PLAIN_AXES'
    node.empty_display_size = 0.07
    return node


def surface(parent, name, vertices, faces, colors, color_indices=None, smooth=False):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    uv_layer = mesh.uv_layers.new(name="Атлас")
    for face in mesh.polygons:
        chosen = colors[color_indices[face.index]] if color_indices else RANDOM.choices(colors, weights=[1, 5, 34, 3][:len(colors)])[0]
        tile_x, tile_y = chosen % TILES, chosen // TILES
        face_size = len(face.loop_indices)
        for offset, loop in enumerate(face.loop_indices):
            theta = math.tau * (offset / face_size)
            uv_layer.data[loop].uv = (
                (tile_x + 0.5 + 0.26 * math.cos(theta)) / TILES,
                1.0 - (tile_y + 0.5 + 0.26 * math.sin(theta)) / TILES,
            )
        # Round silhouettes lit continuously, retaining hard-edged seams.
        face.use_smooth = smooth or (len(face.vertices) == 4 and name not in {
            "Лацкан","Пуговица","Молния","Кармашек","Узел","Лямка","Пряжка","Шашки","Ремень сумки",
        })
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    return obj


def loft(parent, name, rows, colors, sides=SIDES, uneven=0.0, bands=None):
    """Rows are z, lateral offset, forward offset, half-width, half-depth."""
    vertices = []
    if name in ("Плечо рукава", "Предплечье", "Короткий рукав", "Манжета", "Плечо", "Манжета рукава"):
        sides = 16
        uneven *= .42
    for z, x, y, rx, ry in rows:
        for i in range(sides):
            theta = i * math.tau / sides
            jitter = 1.0 + RANDOM.uniform(-uneven, uneven)
            vertices.append((x + math.cos(theta) * rx * jitter, y + math.sin(theta) * ry * jitter, z))
    faces = [tuple(reversed(range(sides)))]
    choices = [min(1, len(colors) - 1)]
    for row in range(len(rows) - 1):
        for i in range(sides):
            a = row * sides + i
            b = row * sides + (i + 1) % sides
            faces.append((a, b, b + sides, a + sides))
            weights = ([1, 6, 42, 4] + [0] * len(colors))[:len(colors)]
            choices.append(RANDOM.choices(range(len(colors)), weights=weights)[0])
            if bands and (override := bands(row, i)) is not None:
                choices[-1] = override
    faces.append(tuple(range(len(vertices) - sides, len(vertices))))
    choices.append(len(colors) - 1)
    if not bands and len(colors) >= 3 and parent is not None:
        # Smoothly lit cloth and skin. A random colour per polygon breaks
        # the silhouette into tiles under the warm interior fill.
        choices[1:-1] = [2] * (len(choices) - 2)
    return surface(parent, name, vertices, faces, colors, choices)


def round_box(parent, name, at, size, colors, rotation=(0, 0, 0), bevel=0.25):
    """A chamfered panel from an octagonal cross section and two bevel rings."""
    x, y, z = size
    spans = [(-z / 2, 1.0 - bevel), (-z / 2 + min(x, y, z) * bevel, 1.0),
             (z / 2 - min(x, y, z) * bevel, 1.0), (z / 2, 1.0 - bevel)]
    cross = [(0.5, 0.34), (0.34, 0.5), (-0.34, 0.5), (-0.5, 0.34),
             (-0.5, -0.34), (-0.34, -0.5), (0.34, -0.5), (0.5, -0.34)]
    if bevel == 0.0:
        spans = [(-z / 2, 1.0), (z / 2, 1.0)]
        cross = [(0.5, 0.5), (-0.5, 0.5), (-0.5, -0.5), (0.5, -0.5)]
    transform = Euler(rotation).to_matrix()
    vertices = [tuple(Vector(at) + transform @ Vector((sx * x * scale, sy * y * scale, h)))
                for h, scale in spans for sx, sy in cross]
    slices = len(cross)
    faces = [tuple(reversed(range(slices)))]
    for ring in range(len(spans) - 1):
        for index in range(slices):
            a = ring * slices + index
            b = ring * slices + (index + 1) % slices
            faces.append((a, b, b + slices, a + slices))
    faces.append(tuple(range(len(vertices) - slices, len(vertices))))
    return surface(parent, name, vertices, faces, colors)


def strip(parent, name, samples, width, colors):
    vertices = [(x, y + side * dx * width / 2, z + side * dy * width / 2)
                for x, y, z, dx, dy in samples for side in (-1, 1)]
    faces = [(i, i + 1, i + 3, i + 2) for i in range(0, len(vertices) - 2, 2)]
    return surface(parent, name, vertices, faces, colors)


def trim_front(parent, name, samples, width, colors):
    vertices = [(x + side * width / 2, y, z)
                for x, y, z in samples for side in (-1, 1)]
    faces = [(i, i + 1, i + 3, i + 2) for i in range(0, len(vertices) - 2, 2)]
    return surface(parent, name, vertices, faces, colors)


def make_face(head, identifier, spec):
    skin = palette(spec["skin"], (0.81, 0.93, 1.0, 1.09), 2)
    hair = palette(spec["hair"])
    broad = spec.get("face_width", {"lida":1.115,"sanya":1.035,"hero":1.025,"olya":.985,"timur":.965}.get(identifier,1.04))
    people_detail.features(sys.modules[__name__], head, identifier, spec, broad, skin, hair)
    haircut = empty("Hair_" + identifier, head)
    if identifier not in ("mayor","boss"):
        loft(haircut, "Волосы", [
        (0.076 if identifier in ("hero", "sanya") else 0.099, 0, -0.065, 0.071, 0.034),
        (0.135, 0, -0.039, 0.093 * broad, 0.076),
        (0.165, 0, -0.011, 0.093 * (1.0 if identifier in ("hero","mikhail") else broad), 0.095),
        (0.193 if identifier == "hero" else 0.204, 0, -0.014,
         0.070 if identifier == "hero" else 0.080*broad, 0.072 if identifier == "hero" else 0.089),
        (0.205 if identifier == "hero" else 0.222, -0.009, -0.012,
         0.036 if identifier == "hero" else 0.046, 0.049 if identifier == "hero" else 0.052),
    ], hair, sides=12, uneven=0.05)
    for side in (-1, 1):
        if identifier in ("boss", "mayor", "valentina", "hero", "olya"):
            continue
        round_box(haircut, "Висок", (side * 0.084 * broad, 0.024, 0.133), (0.023, 0.034, 0.052),
                  hair, (-0.22, side * 0.14, 0))
    if identifier in ("officer", "student", "neighbour", "lekha", "driver_kostya", "timur"):
        for index in range(4):
            round_box(haircut, "Прядь", (-0.053 + 0.033 * index, 0.056 - 0.007 * index, 0.179 + 0.009 * index),
                      (0.052, 0.063, 0.050 - 0.003 * index), hair,
                      (0.15, -0.45 + 0.18 * index, 0.4))
    if identifier == "lida":
        loft(haircut, "Пучок", [
            (0.105, 0.01, -0.087, 0.033, 0.031),
            (0.153, 0.01, -0.102, 0.050, 0.038),
            (0.186, 0.02, -0.094, 0.037, 0.026),
        ], hair, sides=10, uneven=0.06)
        for side in (-1, 1):
            round_box(head, "Серьга", (side * 0.089, 0.026, 0.079), (0.009, 0.01, 0.012),
                      palette("B8A380", (0.88, 1.04), 1))
    if identifier in FRIDAY_CAST:
        friday_face(head, haircut, identifier, spec, skin, hair)
    if identifier == "hero":
        people_detail.track_cap(sys.modules[__name__], head, haircut, spec)


def friday_face(head, haircut, identifier, spec, skin, hair):
    silver = palette("9F9488", (0.87, 1.0, 1.08), 2)
    gold = palette("B49665", (0.82, 1.0, 1.1), 1)
    if identifier == "valentina":
        people_detail.valentina_hair(sys.modules[__name__], head, haircut, spec)
    elif identifier == "boss":
        people_detail.shift_manager(sys.modules[__name__], head, haircut)
    elif identifier == "olya":
        people_detail.hostess(sys.modules[__name__], head, haircut, gold)

    elif identifier == "mikhail":
        beard = empty("Beard_mikhail", head)
        loft(beard, "Борода", [
            (-0.026, 0.003, 0.069, 0.036, 0.041),
            (0.003, -0.001, 0.052, 0.064, 0.064),
            (0.034, -0.002, 0.032, 0.087, 0.078),
            (0.071, 0, 0.008, 0.098, 0.083),
        ], hair, sides=12, uneven=0.055)
        for side in (-1, 1):
            round_box(beard, "Усы", (side * 0.025, 0.096, 0.067),
                      (0.061, 0.025, 0.021), silver, (0.24, 0.34 * side, -0.21 * side))
            round_box(beard, "Бакенбарды", (side * 0.085, 0.036, 0.082),
                      (0.027, 0.031, 0.059), hair, (0.11, 0.12 * side, 0))
        hat = empty("Hat_mikhail", head)
        hat.rotation_euler.y = -0.085
        canvas = palette("777055", (0.80, 0.94, 1.0, 1.08), 5)
        loft(hat, "Поля панамы", [
            (0.14, 0.001, -0.002, 0.138, 0.128),
            (0.140, 0, -0.007, 0.134, 0.124),
            (0.165, 0, -0.011, 0.103, 0.101),
        ], canvas, sides=14, uneven=0.03)
        loft(hat, "Тулья панамы", [
            (0.149, 0.001, -0.006, 0.110, 0.110),
            (0.184, 0, -0.006, 0.109, 0.103),
            (0.231, -0.002, -0.012, 0.079, 0.079),
            (0.237, -0.003, -0.019, 0.058, 0.059),
        ], canvas, sides=12, uneven=0.035, bands=lambda row, face: 0 if row == 0 else None)
        round_box(hat, "Пряжка", (-0.071, 0.065, 0.174),
                  (0.019, 0.008, 0.018), gold, (0.22, 0.15, 0.7), bevel=0.0)


def friday_clothes(torso, identifier, spec, stuff):
    jacket, cuffs, stripe, shirt = stuff
    if identifier == "valentina":
        knit_edge = palette("687AA4", (0.89, 1.0, 1.07), 4)
        pearl = palette("EBD7B6")
        trim_front(torso, "Планка кардигана", [
            (0.002, 0.111, 0.025), (0.004, 0.118, 0.075), (0.004, 0.106, 0.19),
            (0.004, 0.129, 0.324), (0.004, 0.124, 0.363),
        ], 0.023, knit_edge)
        surface(torso, "Блузка в вороте", [
            (-.064,.093,.475), (.064,.093,.475), (-.043,.118,.423), (.043,.118,.423), (0,.133,.352)
        ], [(0, 1, 3, 2), (2, 3, 4)], shirt)
        for z, y in [(.071,.123),(.149,.115),(.226,.117),(.303,.132)]:
            people_detail.orb(sys.modules[__name__],torso,"Пуговица",(.004,y,z),(.008,.005,.008),pearl)
    elif identifier in ("olya", "mikhail"):
        shaping = {"olya": (0.122, 0.128), "mikhail": (0.104, 0.103)}
        across, point = shaping[identifier]
        panel_rows = [
            (0.466, across, 0.095, 0.076),
            (0.411, across * 0.85, 0.121, 0.105),
            (0.374, across * 0.74, 0.120, 0.108),
            (0.327, across * 0.62, 0.127, 0.116),
            (0.263, across * 0.47, 0.122, 0.111),
            (point, across * 0.41, 0.114, 0.110),
            (0.052, across * 0.34, 0.118, 0.113),
        ]
        panel_vertices = [(x, y, z) for z, radius, center, edge in panel_rows
                          for x, y in [(-radius, edge), (0.0, center), (radius, edge)]]
        panel_faces = [(row, row + 3, row + 4, row + 1) for row in range(0, len(panel_vertices) - 3, 3)]
        panel_faces += [(row + 1, row + 4, row + 5, row + 2) for row in range(0, len(panel_vertices) - 3, 3)]
        surface(torso, "Рубашка между полами", panel_vertices, panel_faces, shirt)
        for side in (-1, 1):
            surface(torso, "Лацкан", [
                (side * across * 0.90, 0.084, 0.461), (side * across * 1.16, 0.073, 0.448),
                (side * across * 0.82, 0.113, 0.394), (side * across * 1.34, 0.098, 0.389),
                (side * across * 0.63, 0.122, 0.344), (side * across * 1.07, 0.115, 0.354),
                (side * across * 0.30, 0.121, point), (side * across * 0.52, 0.116, point + 0.018),
            ], [(0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 7, 6)],
                stripe if identifier == "mikhail" else cuffs)
        if identifier == "olya":
            wicker = palette("AE8963", (0.77, 0.96, 1.06, 1.17), 7)
            trim_front(torso, "Плетёный ремешок", [
                (-0.136, 0.087, 0.444), (-0.104, 0.128, 0.384),
                (-0.064, 0.137, 0.33), (0.019, 0.134, 0.23),
                (0.09, 0.126, 0.145), (0.117, 0.108, 0.11), (0.148, 0.073, 0.04),
            ], 0.019, wicker)
            round_box(torso, "Сумочка", (0.176, 0.007, 0.018), (0.137, 0.115, 0.165),
                      wicker, (0.22, 0.13, -0.32))
            round_box(torso, "Клапан сумочки", (0.181, 0.064, 0.048), (0.135, 0.019, 0.084),
                      [wicker[2]], (0.07, 0.12, -0.32))
            round_box(torso, "Застёжка сумочки", (0.176, 0.075, 0.024), (0.019, 0.012, 0.021),
                      palette("AB8B58", (0.89, 1.0), 2), bevel=0.0)
        else:
            for side in (-1, 1):
                round_box(torso, "Карман жилета", (side * 0.112, 0.101, 0.115),
                          (0.103, 0.039, 0.129), jacket, (0, -side * 0.056, -side * 0.23))
                round_box(torso, "Клапан кармана", (side * 0.111, 0.118, 0.167),
                          (0.111, 0.023, 0.041), stripe, (0, -side * 0.056, -side * 0.23))
                round_box(torso, "Заклёпка", (side * 0.112, 0.143, 0.165), (0.017, 0.007, 0.017), cuffs, bevel=0.0)
            round_box(torso, "Накладной карман", (-0.127, 0.099, 0.295), (0.08, 0.021, 0.069),
                      jacket, (0, 0.1, 0.2), bevel=0.0)
            round_box(torso, "Крючок", (-0.112, 0.112, 0.287), (0.02, 0.008, 0.025), stripe, bevel=0.0)


def windbreaker(jacket):
    """Unwrap the horizontal rings of the hero's windbreaker around its side seam."""
    image = bpy.data.images.load(str(ART / "luch_jacket.jpg"), check_existing=True)
    image.pack()
    cloth = bpy.data.materials.new("Бордовый нейлон • районный СК Луч")
    cloth.use_nodes = True
    nodes = cloth.node_tree.nodes
    shader = nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value = 0.83
    tex = nodes.new('ShaderNodeTexImage')
    tex.image = image
    cloth.node_tree.links.new(tex.outputs['Color'], shader.inputs['Base Color'])
    wrap_nylon(jacket, SIDES, cloth)
    return cloth


def wrap_nylon(jacket, sides, cloth, uv_area=(0.0, 0.0, 1.0, 1.0)):
    """Keep the side seam closed and reuse an unprinted panel for the sleeves."""
    mesh = jacket.data
    jacket.data.materials.append(cloth)
    uv = mesh.uv_layers.active.data
    height = [v.co.z for v in mesh.vertices]
    bottom, top = min(height), max(height)
    for poly in mesh.polygons:
        if len(poly.vertices) != 4:
            for loop in poly.loop_indices:
                uv[loop].uv = (uv_area[0] + .57 * uv_area[2], uv_area[1] + .53 * uv_area[3])
            continue
        poly.use_smooth = True
        columns = [v % sides for v in poly.vertices]
        seam = 0 in columns and sides - 1 in columns
        for vertex, loop in zip(poly.vertices, poly.loop_indices):
            column = vertex % sides
            u = 1.0 if seam and column == 0 else column / sides
            uv[loop].uv = (uv_area[0] + uv_area[2] * u, uv_area[1] + uv_area[3] * (height[vertex] - bottom) / (top - bottom))


def make_body(identifier, spec, root):
    width = spec["build"]
    chef = identifier == "lida"
    track = identifier == "hero"
    skirt = chef or spec.get("skirt", False)
    short_sleeves = chef or spec.get("short_sleeves", False)
    skin = palette(spec["skin"], (0.81, 0.93, 1.0, 1.09), 2)
    jacket = palette(spec["jacket"], (0.85, 0.94, 1.0, 1.09), 5)
    cuffs = palette(spec["cuffs"])
    stripe = palette(spec["stripe"], (0.9, 1.0, 1.06), 4)
    pants = palette(spec["pants"], (0.79, 0.94, 1.0, 1.08), 5)
    shirt = palette(spec["shirt"])
    shoe = palette(spec["sneakers"])
    sole = palette(spec["sole"])
    zipper = palette("83786E", (0.87, 1.0, 1.12), 2)
    apron = palette("A8668B", (0.88, 0.95, 1.0, 1.10), 4)
    hips = empty("Hips_" + identifier, root, (0, 0, 0.92))
    torso = empty("Chest_" + identifier, hips)
    upper_width = (0.172 if skirt else 0.184) * width
    skirt_hem = spec.get("hem", -0.383)
    if skirt:
        bottom_width = (0.217 if identifier == "valentina" else 0.198) * width
        loft(hips, "Юбка", [
            (-0.129, 0, 0.012, bottom_width, 0.124),
            (-0.062, 0, 0.013, 0.185 * width, 0.134),
            (0.072, 0, 0.004, 0.150 * width, 0.098),
        ], pants, uneven=0.019)
    else:
        loft(hips, "Брюки, верх", [
            (-0.105, 0, 0, 0.138 * width, 0.070),
            (-0.076, 0, 0, 0.163 * width, 0.091),
            (-0.032, 0, 0, 0.169 * width, 0.101),
            (0.082, 0, 0, 0.128, 0.061) if identifier == "hero" else (0.082, 0, 0, 0.148 * width, 0.089),
        ], pants, uneven=0.035)
    body_cloth = loft(torso, "Куртка" if not chef else "Блуза", [
        (0.019, 0, -0.004, 0.169, 0.115) if identifier == "hero" else (0.022, 0, 0.005, 0.157 * width, 0.098),
        (0.076, 0, 0.001, 0.173, 0.117) if identifier == "hero" else (0.076, 0, 0.005, 0.167 * width, 0.108),
        (0.196, 0, 0.001, 0.152 * width, 0.096),
        (0.327, 0, 0.008, 0.170 * width, 0.119 if chef else 0.110),
        (0.385, 0, 0.005, upper_width*.996, 0.107),
        (0.410, 0, 0.007, upper_width, 0.099),
        (0.441, 0, 0.004, upper_width*.89, 0.094),
        (0.469, 0.002, 0.001, 0.116 * width, 0.078),
    ], jacket, uneven=0.022)
    if identifier == "hero":
        nylon = windbreaker(body_cloth)
    else:
        people_detail.paint_cloth(sys.modules[__name__],body_cloth,identifier,SIDES)
    loft(torso, "Горловина", [
        (0.423, 0, 0.01, 0.080, 0.065),
        (0.480, 0, 0.014, 0.070, 0.064),
        (0.503, 0, 0.025, 0.065, 0.063),
    ], shirt)
    loft(torso, "Шея", [
        (0.466, 0, 0.024, 0.052, 0.048),
        (0.527, 0, 0.028, 0.046, 0.047),
        (0.583, 0, 0.045, 0.044, 0.048),
    ], skin, sides=18)
    head = empty("Head_" + identifier, torso, (0, 0.040 if track else 0.032, 0.529))
    make_face(head, identifier, spec)

    if identifier in FRIDAY_CAST:
        friday_clothes(torso, identifier, spec, (jacket, cuffs, stripe, shirt))
    elif chef:
        surface(torso, "Фартук", [
            (-0.168, 0.096, .022), (-0.144, 0.147, .018), (0.144, 0.147, .019), (0.167, 0.096, .022),
            (-0.148, 0.072, 0.104), (-0.132, 0.114, 0.100), (0.132, 0.114, 0.100), (0.148, 0.072, 0.104),
            (-0.098, 0.104, 0.382), (-0.078, 0.114, 0.389), (0.078, 0.114, 0.389), (0.098, 0.104, 0.382),
        ], [(0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (5, 9, 10, 6),
            (4, 8, 9, 5), (6, 10, 11, 7)], apron, [1, 2, 0, 1, 3, 2])
        for side in (-1, 1):
            trim_front(torso, "Лямка", [
                (side * 0.083, 0.116, 0.359), (side * 0.104, 0.09, 0.427),
                (side * 0.119, 0.057, 0.466), (side * 0.113, -0.029, 0.468),
                (side * 0.09, -0.091, 0.348),
            ], 0.029, stripe)
        trim_front(torso, "Кант передника", [
            (-0.155, 0.119, .024),
            (-0.143, 0.096, 0.114), (-0.09, 0.104, 0.372),
        ], 0.009, stripe)
    else:
        hem = loft(torso, "Резинка олимпийки", [
            (0.024, 0, -0.004, 0.153, 0.094) if identifier == "hero" else (0.024, 0, 0.003, 0.158 * width, 0.101),
            (0.061, 0, -0.003, 0.155, 0.095) if identifier == "hero" else (0.061, 0, 0.004, 0.163 * width, 0.105),
        ], cuffs, sides=12)
        if track:
            wrap_nylon(hem, 12, nylon, (.53, .011, .104, .043))
        if identifier not in ("rita", "lekha", "inspector", "officer", "mayor", "petrovich", "zhenya"):
            trim_front(torso, "Молния", [(0, 0.106, 0.038), (0, 0.115, 0.084), (0, 0.103, 0.19),
                       (0, 0.119, 0.324), (0, 0.109, 0.407)], 0.005, zipper)
            round_box(torso, "Язычок молнии", (0.0, 0.113, 0.393), (0.011, 0.009, 0.025), zipper)
        for side in (-1, 1):
            round_box(torso, "Косой карман", (0.092 * side, 0.099, 0.122), (0.014, 0.009, 0.08),
                      cuffs, (0, 0.45 * side, -0.41 * side))
            if track:
                # Two tapes span the shoulder and follow the turn down each arm.
                # The width is measured front to back on this horizontal piece.
                for offset in (.015, .038):
                    strip(torso, "Плечевая полоса", [
                        (.074 * side, offset, .475, 1, 0),
                        (.094 * side, offset, .472, 1, 0),
                        (.137 * side, offset, .458, 1, 0),
                        (.145 * side, offset, .447, 1, 0),
                    ], .011, stripe)
        if track:
            collar = loft(torso, "Воротник", [
                (0.434, 0, 0.002, 0.099, 0.084),
                (0.465, 0, 0.002, 0.084, 0.077),
                (0.508, 0, 0.006, 0.067, 0.059),
            ], jacket, sides=12, bands=lambda row, i: 1 if (row == 1 and 2 <= i <= 4) else None)
            wrap_nylon(collar, 12, nylon, (.54, .936, .08, .051))
            for side in (-1, 1):
                lapel = surface(torso, "Лацкан", [
                    (side * 0.012, 0.115, 0.397), (side * 0.038, 0.101, 0.453),
                    (side * 0.079, 0.052, 0.485), (side * 0.077, 0.09, 0.425)
                ], [(0, 1, 2, 3)], [jacket[0], jacket[1]])
                wrap_nylon(lapel, 4, nylon, (.54, .936, .08, .051))
        if identifier == "sanya":
            loft(torso, "Капюшон", [
                (0.347, 0, -0.088, 0.076, 0.024),
                (0.402, -0.012, -0.076, 0.108, 0.069),
                (0.459, 0, -0.046, 0.109, 0.067),
                (0.496, 0, -0.008, 0.074, 0.071),
            ], jacket, sides=10, uneven=0.03)
        if identifier in ("sanya", "timur"):
            bag = palette("493B32" if identifier == "sanya" else "63503D")
            trim_front(torso, "Ремень сумки", [
                (0.126, 0.058, 0.45), (0.094, 0.086, 0.41), (0.052, 0.113, 0.34),
                (-0.027, 0.107, 0.20), (-0.111, 0.082, 0.07), (-0.156, 0.066, 0.01),
            ], 0.029, bag)
            round_box(torso, "Сумка", (-0.169, -0.036, 0.022), (0.131, 0.105, 0.149), bag, (0.12, -0.13, 0.14))
            round_box(torso, "Клапан сумки", (-0.179, -0.087, 0.043), (0.139, 0.023, 0.099), [bag[3]], (0.12, -0.13, 0.14))
            round_box(torso, "Пряжка сумки", (-0.170, -0.103, 0.028), (0.04, 0.009, 0.029), zipper)

    sleeve = palette(spec["sleeves"], (0.85, 0.93, 1.0, 1.11), 6) if "sleeves" in spec else jacket
    for side, suffix in ((-1, "L"), (1, "R")):
        arm = empty("Shoulder" + suffix + "_" + identifier, torso, (side * upper_width, 0, 0.407))
        elbow = empty("Elbow" + suffix + "_" + identifier, arm, (side * 0.039, 0.006, -0.240))
        if short_sleeves:
            loft(arm, "Короткий рукав", [
                (-0.14, side * 0.024, 0.005, 0.057, 0.056),
                (-0.105, side * 0.016, 0.005, 0.062, 0.061),
                (-0.028, 0, 0, 0.073, 0.071),
                (0.032, -side * 0.017, 0.0, 0.072, 0.058),
                (0.053, -side * 0.032, 0.0, 0.052, 0.039),
                (0.061, -side * 0.046, 0.0, 0.035, 0.023),
            ], jacket, sides=10)
            loft(arm, "Манжета рукава", [
                (-0.144, side * 0.025, 0.005, 0.061, 0.061),
                (-0.141, side * 0.025, 0.005, 0.063, 0.063),
                (-0.119, side * 0.020, 0.005, 0.066, 0.065),
                (-0.116, side * 0.020, 0.005, 0.064, 0.064),
            ], cuffs, sides=10)
            loft(arm, "Плечо", [
                (-0.251, side * 0.039, 0.007, 0.047, 0.046),
                (-0.18, side * 0.034, 0.004, 0.05, 0.051),
                (-0.137, side * 0.026, 0.002, 0.051, 0.052),
            ], skin, sides=10)
        else:
            upper_sleeve = loft(arm, "Плечо рукава", [
                (-0.259, side * 0.039, 0.006, 0.052, 0.048),
                (-0.179, side * 0.037, -0.005, 0.063, 0.057),
                (-0.093, side * 0.021, -0.005, 0.066, 0.065),
                (-0.013, 0, 0, 0.077, 0.079),
                (0.030, -side * 0.017, -0.001, 0.072, 0.058),
                (0.045, -side * 0.026, -0.001, 0.062, 0.048),
                (0.056, -side * 0.032, -0.001, 0.050, 0.035),
                (0.061, -side * 0.049, -0.001, 0.027, 0.019),
            ], sleeve, sides=10, uneven=0.06)
        fore = skin if short_sleeves else sleeve
        lower_sleeve = loft(elbow, "Предплечье", [
            (-0.218, side * 0.012, 0.013, 0.033, 0.031),
            (-0.178, side * 0.014, 0.010, 0.039 if short_sleeves else 0.046, 0.04 if short_sleeves else 0.044),
            (-0.082, side * 0.011, 0.006, 0.05, 0.048),
            (0.025, 0, 0.001, 0.048, 0.048),
        ], fore, sides=10, uneven=0.05)
        if identifier == "hero":
            # Between back seam and crest on every print. The two sleeve
            # islands meet at the same texel row right at the elbow.
            wrap_nylon(upper_sleeve, 16, nylon, (.532, .485, .106, .238))
            wrap_nylon(lower_sleeve, 16, nylon, (.532, .102, .106, .383))
        if not short_sleeves:
            cuff = loft(elbow, "Манжета", [
                (-0.229, side * 0.012, 0.012, 0.034, 0.034),
                (-0.2, side * 0.013, 0.012, 0.039, 0.038),
            ], cuffs, sides=10)
            if track:
                wrap_nylon(cuff, 16, nylon, (.532, .025, .106, .033))
        loft(elbow, "Ладонь", [
            (-0.302, side * 0.01, 0.021, 0.021, 0.027),
            (-0.273, side * 0.009, 0.022, 0.025, 0.035),
            (-0.211, side * 0.01, 0.014, 0.025, 0.029),
        ], skin, sides=10, uneven=0.04)
        round_box(elbow, "Большой палец", (side * -0.002, 0.044, -0.257), (0.025, 0.033, 0.048), skin,
                  (-0.3, side * 0.17, 0))
        if identifier in ("hero","rita","lekha","sanya","timur","driver_kostya","boss","valentina","lida",
                          "zhenya","mayor","petrovich","mikhail","officer","olya"):
            old_random = RANDOM.getstate()
            # Four relaxed fingers curl inwards from the palm; keep the prop socket at the knuckles.
            for finger_index, (depth, length) in enumerate([(-.001,.035),(.013,.045),(.027,.049),(.041,.041)]):
                loft(elbow, f"Палец {finger_index + 1}", [
                    (-.288-length, -side*.004, depth+.005, .006, .006),
                    (-.281-length, side*.001, depth+.004, .008, .008),
                    (-.301, side*.011, depth, .010, .008),
                    (-.286, side*.009, depth, .009, .008),
                ], skin, sides=6)
            RANDOM.setstate(old_random)
        if track:
            for offset in (0.015, 0.038):
                strip(arm, "Тесьма рукава", [
                    (side * 0.055, offset, 0.025, 1, 0),
                    (side * (0.074 if offset < 0.02 else 0.066), offset, -0.027, 1, 0),
                    (side * (0.097 if offset < 0.02 else 0.086), offset - 0.003, -0.126, 1, 0),
                    (side * (0.096 if offset < 0.02 else 0.081), offset, -0.211, 1, 0),
                    (side * (0.091 if offset < 0.02 else 0.084), offset, -0.24, 1, 0),
                ], 0.011, stripe)
                strip(elbow, "Тесьма рукава", [
                    (side * (0.049 if offset < 0.02 else 0.044), offset, 0.017, 1, 0),
                    (side * (0.061 if offset < 0.02 else 0.05), offset + 0.004, -0.077, 1, 0),
                    (side * (0.061 if offset < 0.02 else 0.055), offset + 0.002, -0.17, 1, 0),
                    (side * (0.05 if offset < 0.02 else 0.043), offset + 0.002, -0.203, 1, 0),
                ], 0.011, stripe)
        thigh = empty("Thigh" + suffix + "_" + identifier, hips, (side * 0.095 * width, 0, -0.015))
        shin = empty("Shin" + suffix + "_" + identifier, thigh, (side * 0.01, 0.012, -0.393))
        foot = empty("Foot" + suffix + "_" + identifier, shin, (side * 0.004, -0.018, -0.431))
        if skirt:
            # Two pleats overlap near the waistband, then open with each step.
            skirt_rng = RANDOM.getstate()
            loft(thigh, "Складка юбки", [
                (skirt_hem, -side * .006, .007, .116 * width, .128),
                (skirt_hem + .021, -side * .006, .007, .115 * width, .127),
                (-.185, -side * .009, .006, .113 * width, .115),
                (-.09, -side * .014, .006, .11 * width, .11),
                (-.032, -side * .023, .0, .088 * width, .097),
            ], pants, sides=12, uneven=.015)
            RANDOM.setstate(skirt_rng)
            if chef:
                surface(thigh, "Полотнище фартука", [
                    (-side * .104, .157, -.304), (side * .059, .126, -.299),
                    (side * .048, .119, .066), (-side * .104, .149, .08),
                ], [(0,1,2,3)], apron)
                if side == 1:
                    round_box(thigh, "Карман", (-.031, .151, -.09), (.104, .021, .08),
                              [apron[3]], (0, -.02, -.184))
        leg = skin if skirt else pants
        loft(thigh, "Бедро", [
            (-0.410, side * 0.010, 0.009, 0.061 if not skirt else 0.046, 0.057 if not skirt else 0.050),
            (-0.382, side * 0.010, 0.010, 0.068 if not skirt else 0.051, 0.064 if not skirt else 0.055),
            (-0.304, side * 0.012, 0.003, 0.068 if not skirt else 0.052, 0.067),
            (-0.12, side * 0.003, 0.0, 0.085 if not skirt else 0.075, 0.086),
            (0.011, -side * .007, 0, .073, .075) if identifier == "hero" else (0.011, 0, -0.013, 0.085, 0.086),
        ], leg, sides=12, uneven=0.055)
        loft(shin, "Голень", [
            (-0.431, side * 0.006, -0.018, 0.051 if not skirt else 0.035, 0.053 if not skirt else 0.04),
            (-0.389, side * 0.006, -0.017, 0.059 if not skirt else 0.039, 0.062 if not skirt else 0.045),
            (-0.247, side * 0.008, -0.023, 0.052 if not skirt else 0.046, 0.06),
            (-0.132, side * 0.005, -0.003, 0.065 if not skirt else 0.057, 0.063),
            (-.016, 0, .001, .066 if not skirt else .05, .063 if not skirt else .055),
            (.016, 0, .001, .060 if not skirt else .046, .057 if not skirt else .051),
        ], leg, sides=12, uneven=0.058)
        if track:
            for offset in (0.0, 0.024):
                strip(thigh, "Лампас", [
                    (side * 0.082, -0.037 - offset, -0.063, 1, 0),
                    (side * 0.09, -0.036 - offset, -0.137, 1, 0),
                    (side * 0.083, -0.029 - offset, -0.245, 1, 0),
                    (side * 0.078, -0.024 - offset, -0.386, 1, 0),
                ], 0.010, stripe)
                strip(shin, "Лампас", [
                    (side * 0.064, -0.028 - offset, 0.02, 1, 0),
                    (side * 0.066, -0.032 - offset, -0.113, 1, 0),
                    (side * 0.061, -0.041 - offset, -0.241, 1, 0),
                    (side * 0.055, -0.034 - offset, -0.39, 1, 0),
                ], 0.010, stripe)
        if not chef:
            # Keep the heel covered through dorsiflexion on hills, when
            # the shoe and the trouser leg rotate in opposite directions.
            state = RANDOM.getstate()
            loft(shin, "Подворот", [
                (-.459, side*.004, -.017, .031, .034),
                (-.428, side*.004, -.017, .039, .044),
                (-.407, side*.004, -.017, .039, .042),
            ], [pants[1]], sides=10)
            RANDOM.setstate(state)
        if chef:
            loft(shin, "Носок", [
                (-0.437, side * 0.005, -0.018, 0.036, 0.044),
                (-0.356, side * 0.005, -0.017, 0.040, 0.049),
            ], pants, sides=10)
        if identifier == "mikhail":
            loft(shin, "Голенище сапога", [
                (-0.426, side * 0.006, -0.018, 0.058, 0.065),
                (-0.341, side * 0.008, -0.015, 0.061, 0.069),
                (-0.208, side * 0.008, -0.018, 0.068, 0.070),
                (-0.178, side * 0.001, -0.005, 0.068, 0.069),
            ], shoe, sides=10, bands=lambda row, face: 0 if row == 2 else None)
        round_box(foot, "Подошва", (0, 0.041, -0.068), (0.12, 0.249, 0.025), sole, (0, 0, side * -0.11))
        loft(foot, "Кроссовок" if track else "Ботинок", [
            (-0.057, 0, 0.042, 0.057, 0.116),
            (-0.034, side * 0.003, 0.050, 0.057, 0.108),
            (-0.012, 0, 0.016, 0.049, 0.086),
            (0.032, 0, -0.005, 0.042, 0.052),
        ], shoe, sides=12, uneven=0.04)
        if track:
            for index in range(3):
                round_box(foot, "Шнурок", (0, 0.054 + index * 0.015, 0.002 - index * 0.007),
                          (0.046, 0.009, 0.006), zipper, (-0.18, 0, 0.1 if index == 0 else -0.14))
            round_box(foot, "Полоса кроссовка", (0.041 * side, 0.028, -0.019),
                      (0.013, 0.033, 0.036), stripe, (0.43, 0, 0))
    return root


def prepare_atlas(filename):
    assert len(SWATCHES) <= TILES * TILES, "Palette does not fit on atlas"
    assert len(SWATCHES) < 512 and len(PAINT) <= 4
    texture_random = random.Random(493)
    def rgb8(h):
        return tuple(int(h[i:i+2], 16) for i in (0,2,4))
    cache = [(id,spec,rgb8(spec["skin"]),rgb8(spec["jacket"])) for id,spec in PAINT.items()]
    rows = []
    for y in range(ATLAS_PX):
        scan = bytearray((0,))
        for x in range(ATLAS_PX):
            if y >= 256:
                scan.extend(people_detail.swatch_pixel(cache, x, y, texture_random))
                continue
            tile = (y // TILE_PX) * TILES + x // TILE_PX
            if tile >= len(SWATCHES):
                scan.extend((51, 48, 48))
                continue
            rgb, grain = SWATCHES[tile]
            speckle = texture_random.uniform(-grain, grain)
            warp = math.sin(x * 2.1 + y * 0.83) * grain * 0.4
            weather = math.sin(x * 0.28 + y * 0.72) * grain * 0.4
            scan.extend(max(0, min(255, round(channel + speckle + warp + weather))) for channel in rgb)
        rows.append(scan)

    def chunk(tag, payload):
        return struct.pack(">I", len(payload)) + tag + payload + struct.pack(">I", zlib.crc32(tag + payload))

    atlas = ART / filename
    atlas.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">2I5B", ATLAS_PX, ATLAS_PX, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(b"".join(rows)))
        + chunk(b"IEND", b"")
    )
    image = bpy.data.images.load(str(atlas))
    image.pack()

    material = bpy.data.materials.new("Ткань, кожа и фурнитура")
    material.diffuse_color = (0.45, 0.31, 0.27, 1.0)
    material.use_nodes = True
    material.use_backface_culling = False
    texture = material.node_tree.nodes.new("ShaderNodeTexImage")
    texture.image = image
    texture.location = (-320, 320)
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = 0.91
    shader.inputs["Specular IOR Level"].default_value = 0.21
    material.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])
    return material


def group_parts(pivot, material):
    for sub_pivot in [child for child in pivot.children if child.type == "EMPTY"]:
        group_parts(sub_pivot, material)
    parts = [child for child in pivot.children if child.type == "MESH"]
    if not parts:
        return
    bpy.ops.object.select_all(action='DESELECT')
    for part in parts:
        if not part.data.materials:
            part.data.materials.append(material)
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1:
        bpy.ops.object.join()
    parts[0].name = "Mesh_" + pivot.name
    parts[0].data.name = parts[0].name


def export(root, identifier):
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for child in root.children_recursive:
        child.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{identifier}.glb"), export_format="GLB",
                             use_selection=True, export_animations=False,
                             export_texcoords=True, export_normals=True, export_materials="EXPORT")


def build_batch(roster, atlas, row=0):
    SWATCHES.clear()
    PALETTE.clear()
    RANDOM.seed(82)
    PAINT.clear()
    PAINT.update(roster)
    roots = {}
    for identifier, spec in roster.items():
        root = empty("Rig_" + identifier)
        root.scale = (spec["scale"],) * 3
        root["character"] = spec["name"]
        roots[identifier] = make_body(identifier, spec, root)
        rng_state = RANDOM.getstate()
        people_detail.extras(sys.modules[__name__], root, identifier, spec)
        RANDOM.setstate(rng_state)
    material = prepare_atlas(atlas)
    for index, (identifier, root) in enumerate(roots.items()):
        group_parts(root, material)
        export(root, identifier)
        root.location = (index * 1.05 - 1.575 + row * 0.50, -row * 0.93, 0)
    return roots


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    roots = build_batch(ROSTER, "cloth_and_skin.png")
    build_batch(FRIDAY_CAST, "friday_cloth_and_skin.png", row=1)
    build_batch(people_detail.COURT, "foodcourt_cloth_and_skin.png", row=2)
    build_batch(people_detail.NEIGHBOURS, "street_cloth_and_skin.png", row=3)
    build_batch(people_detail.TOWN, "town_cloth_and_skin.png", row=4)
    build_batch(people_detail.PASSERS_BY, "locals_cloth_and_skin.png", row=5)
    people_detail.build_accessories(sys.modules[__name__])
    people_detail.mall_knits(sys.modules[__name__])

    bpy.ops.object.select_all(action="DESELECT")
    roots["hero"].select_set(True)
    bpy.context.view_layer.objects.active = roots["hero"]
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.shading.type = "MATERIAL"
                area.spaces.active.region_3d.view_location = (0, 0, 0.91)
                area.spaces.active.region_3d.view_distance = 6.8
                area.spaces.active.region_3d.view_rotation = Euler((math.radians(83), 0, math.radians(167))).to_quaternion()
    for image in bpy.data.images:
        if image.packed_file:
            image.filepath = "//" + Path(image.filepath).name
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(ART / "roster.blend"), compress=True)


if __name__ == "__main__":
    main()
