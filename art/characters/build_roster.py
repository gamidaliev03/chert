"""Generate the editable Blender roster and the matching Godot GLBs.

Run with Blender 4.5 in factory mode:
  blender -b --factory-startup -t 2 --python art/characters/build_roster.py
"""
import math
import random
import struct
import zlib
from pathlib import Path

import bpy
from mathutils import Euler, Vector


ART = Path(__file__).resolve().parent
OUTPUT = ART.parent.parent / "game" / "characters" / "meshes"
OUTPUT.mkdir(parents=True, exist_ok=True)

SWATCHES = []
PALETTE = {}
RANDOM = random.Random(82)
SIDES = 12
TILES = 16
TILE_PX = 16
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
        "jacket": "B48136", "cuffs": "8A6028", "stripe": "D1A050",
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
        "jacket": "5D5457", "cuffs": "BFB1A3", "stripe": "BDAE9D",
        "shirt": "5D5457", "pants": "443B40", "sneakers": "433737",
        "hair": "533A32", "sole": "302A2B",
    },
}


def palette(color, tones=(0.85, 0.95, 1.0, 1.06), grain=5):
    colors = []
    for tone in tones:
        rgb = tuple(min(255, round(int(color[i:i + 2], 16) * tone)) for i in (0, 2, 4))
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
        chosen = colors[color_indices[face.index]] if color_indices else RANDOM.choices(colors, weights=[1, 3, 6, 2][:len(colors)])[0]
        tile_x, tile_y = chosen % TILES, chosen // TILES
        face_size = len(face.loop_indices)
        for offset, loop in enumerate(face.loop_indices):
            theta = math.tau * (offset / face_size)
            uv_layer.data[loop].uv = (
                (tile_x + 0.5 + 0.26 * math.cos(theta)) / TILES,
                1.0 - (tile_y + 0.5 + 0.26 * math.sin(theta)) / TILES,
            )
        face.use_smooth = smooth
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    return obj


def loft(parent, name, rows, colors, sides=SIDES, uneven=0.0, bands=None):
    """Rows are z, lateral offset, forward offset, half-width, half-depth."""
    vertices = []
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
            weights = ([1, 4, 11, 3] + [0] * len(colors))[:len(colors)]
            choices.append(RANDOM.choices(range(len(colors)), weights=weights)[0])
            if bands and (override := bands(row, i)) is not None:
                choices[-1] = override
    faces.append(tuple(range(len(vertices) - sides, len(vertices))))
    choices.append(len(colors) - 1)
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
    lip = palette("775048", (0.92, 1.0), 1)
    beard = palette("956E59", (0.86, 0.95, 1.03, 1.08), 3)
    broad = 1.08 if identifier == "sanya" else 1.04
    if identifier == "lida":
        broad = 0.98
    profile = [
        (0.011, 0, 0.034, 0.039 * broad, 0.055),
        (0.035, 0, 0.010, 0.061 * broad, 0.080),
        (0.067, 0, 0.001, 0.077 * broad, 0.093),
        (0.093, 0, 0.001, 0.085 * broad, 0.092),
        (0.118, 0, 0.001, 0.082 * broad, 0.081),
        (0.144, 0, -0.005, 0.082 * broad, 0.082),
        (0.176, 0, -0.011, 0.075 * broad, 0.077),
        (0.211, 0, -0.008, 0.041 * broad, 0.048),
    ]
    if identifier in ("hero", "sanya"):
        def face_tone(row, face):
            if row == 0 and 0 <= face < 8:
                return 4 + (face % 3)
            if row == 1 and face in (1, 2, 5, 6):
                return 6
            if row == 4 and face in (2, 3, 4, 5):
                return 1
            return None
        loft(head, "Лицо и щетина", profile, skin + beard, sides=16, bands=face_tone)
    else:
        loft(head, "Лицо", profile, skin, sides=16,
             bands=lambda row, face: 1 if row == 4 and face in (2, 3, 4, 5) else None)
    bridge = 0.013 if identifier == "hero" else 0.008
    surface(head, "Нос", [
        (-0.012, 0.080, 0.139), (0.012, 0.080, 0.139),
        (-0.019, 0.089, 0.084), (0.018, 0.089, 0.084),
        (-0.012, 0.106 + bridge, 0.090), (0.011, 0.110 + bridge, 0.090),
        (0.002, 0.112, 0.122), (0, 0.106, 0.079),
    ], [(0, 2, 4, 6), (0, 6, 1), (1, 6, 5, 3), (6, 4, 5),
        (2, 7, 4), (3, 5, 7), (4, 7, 5)], skin, [2, 2, 1, 3, 1, 0, 0])
    round_box(head, "Рот", (0, 0.088, 0.056), (0.041, 0.004, 0.005), lip,
              (0, 0.05 if identifier == "hero" else -0.07, 0))
    for side in (-1, 1):
        lean = -side * 0.28
        round_box(head, "Ухо", (side * 0.082 * broad, 0.005, 0.10), (0.032, 0.041, 0.055),
                  skin, (0.14, side * 0.22, side * -0.3))
        round_box(head, "Ушная раковина", (side * 0.093 * broad, 0.023, 0.101),
                  (0.013, 0.011, 0.029), [skin[0]], (0.12, side * 0.12, 0))
        round_box(head, "Тень глазницы", (side * 0.034, 0.075, 0.119),
                  (0.04, 0.008, 0.018), [skin[0]], (0, lean * 0.35, -side * 0.26))
        round_box(head, "Глаз", (side * 0.034, 0.08, 0.119),
                  (0.033, 0.010, 0.010), palette("C6BBA2", (0.92, 1.0), 1),
                  (0, lean * 0.36, -side * 0.22))
        round_box(head, "Зрачок", (side * 0.034 - 0.002, 0.085, 0.120),
                  (0.011, 0.007, 0.012), palette("3A362E", (0.9, 1.0), 1))
        round_box(head, "Бровь", (side * 0.037, 0.082, 0.134),
                  (0.047, 0.013, 0.009), hair,
                  (0, lean if identifier == "hero" else lean * 0.5, -side * 0.29))
        if identifier == "timur":
            frame = palette("362D2E", (0.93, 1.0))
            x = side * 0.037
            for dz in (-0.016, 0.018):
                round_box(head, "Оправа", (x, 0.099, 0.119 + dz), (0.057, 0.007, 0.005), frame,
                          (0, 0, -side * 0.28), bevel=0.0)
            for dx in (-0.026, 0.026):
                round_box(head, "Оправа", (x + dx, 0.099 - side * dx * 0.24, 0.12), (0.005, 0.008, 0.035), frame, bevel=0.0)
    if identifier == "timur":
        round_box(head, "Переносица оправы", (0, 0.103, 0.126), (0.028, 0.008, 0.005),
                  palette("362D2E", (0.93, 1.0)))

    haircut = empty("Hair_" + identifier, head)
    loft(haircut, "Волосы", [
        (0.076 if identifier in ("hero", "sanya") else 0.099, 0, -0.065, 0.071, 0.034),
        (0.135, 0, -0.039, 0.089, 0.063),
        (0.165, 0, -0.011, 0.090, 0.087),
        (0.193 if identifier == "hero" else 0.204, 0, -0.014,
         0.070 if identifier == "hero" else 0.074, 0.072 if identifier == "hero" else 0.078),
        (0.205 if identifier == "hero" else 0.222, -0.009, -0.012,
         0.036 if identifier == "hero" else 0.046, 0.049 if identifier == "hero" else 0.052),
    ], hair, sides=12, uneven=0.05)
    for side in (-1, 1):
        round_box(haircut, "Висок", (side * 0.076, 0.024, 0.129), (0.023, 0.034, 0.055),
                  hair, (-0.22, side * 0.14, 0))
    if identifier != "hero":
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
    if identifier == "hero":
        cap = empty("Cap_" + identifier, head)
        cap_cloth = palette("2F2C2E", (0.78, 0.91, 1.0, 1.15), 3)
        loft(cap, "Кепка", [
            (0.152, 0, -0.012, 0.091, 0.092),
            (0.171, 0, -0.011, 0.093, 0.096),
            (0.212, 0.003, -0.015, 0.070, 0.072),
            (0.231, 0.001, -0.019, 0.037, 0.049),
        ], cap_cloth, sides=14, bands=lambda row, i: 1 if row == 0 else None)
        brim_outline = [(-0.071, 0.041, 0.161), (-0.079, 0.079, 0.156), (-0.064, 0.123, 0.148),
                        (-0.035, 0.147, 0.148), (0, 0.157, 0.152), (0.048, 0.143, 0.151),
                        (0.072, 0.113, 0.149), (0.078, 0.071, 0.156), (0.068, 0.045, 0.161)]
        brim_vertices = brim_outline + [(x, y, z - 0.008) for x, y, z in brim_outline]
        n = len(brim_outline)
        brim_faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
        for i in range(n):
            following = (i + 1) % n
            brim_faces.append((i, following, following + n, i + n))
        surface(cap, "Козырёк", brim_vertices, brim_faces, cap_cloth,
                [2, 0] + [1] * n)
        round_box(cap, "Застёжка", (0, -0.102, 0.154), (0.051, 0.011, 0.015),
                  palette("403B38", (0.9, 1.0), 2))
        round_box(cap, "Пуговица", (0, -0.021, 0.234), (0.023, 0.022, 0.009), cap_cloth)


def make_body(identifier, spec, root):
    width = spec["build"]
    chef = identifier == "lida"
    track = identifier == "hero"
    skin = palette(spec["skin"], (0.81, 0.93, 1.0, 1.09), 2)
    jacket = palette(spec["jacket"], (0.85, 0.94, 1.0, 1.09), 5)
    cuffs = palette(spec["cuffs"])
    stripe = palette(spec["stripe"], (0.9, 1.0, 1.06), 4)
    pants = palette(spec["pants"], (0.79, 0.94, 1.0, 1.08), 5)
    shirt = palette(spec["shirt"])
    shoe = palette(spec["sneakers"])
    sole = palette(spec["sole"])
    zipper = palette("83786E", (0.87, 1.0, 1.12), 2)
    apron = palette("633C43", (0.88, 0.95, 1.0, 1.10), 4)
    hips = empty("Hips_" + identifier, root, (0, 0, 0.92))
    torso = empty("Chest_" + identifier, hips)
    upper_width = (0.177 if chef else 0.199) * width
    loft(hips, "Брюки, верх" if not chef else "Юбка", [
        (-0.383 if chef else -0.103, 0, 0, 0.182 * width if chef else 0.173 * width, 0.136 if chef else 0.104),
        (-0.052, 0, 0, 0.177 * width if chef else 0.167 * width, 0.105 if chef else 0.095),
        (0.082, 0, 0, 0.148 * width, 0.089),
    ], pants, uneven=0.035)
    loft(torso, "Куртка" if not chef else "Блуза", [
        (0.022, 0, 0.005, 0.157 * width, 0.098),
        (0.076, 0, 0.005, 0.167 * width, 0.108),
        (0.196, 0, 0.001, 0.152 * width, 0.096),
        (0.327, 0, 0.008, 0.170 * width, 0.119 if chef else 0.110),
        (0.410, 0, 0.007, upper_width, 0.096),
        (0.469, 0.002, 0.001, 0.116 * width, 0.078),
    ], jacket, uneven=0.045)
    loft(torso, "Горловина", [
        (0.423, 0, 0.01, 0.080, 0.065),
        (0.480, 0, 0.014, 0.070, 0.064),
        (0.518, 0, 0.022, 0.055, 0.052),
    ], shirt)
    loft(torso, "Шея", [
        (0.466, 0, 0.024, 0.052, 0.048),
        (0.527, 0, 0.033, 0.045, 0.046),
        (0.583, 0, 0.045, 0.044, 0.048),
    ], skin, sides=10)
    head = empty("Head_" + identifier, torso, (0, 0.040 if track else 0.032, 0.542))
    make_face(head, identifier, spec)

    if chef:
        surface(torso, "Фартук", [
            (-0.168, 0.096, -0.306), (-0.144, 0.147, -0.312), (0.144, 0.147, -0.309), (0.167, 0.096, -0.302),
            (-0.148, 0.072, 0.104), (-0.132, 0.114, 0.100), (0.132, 0.114, 0.100), (0.148, 0.072, 0.104),
            (-0.098, 0.104, 0.382), (-0.078, 0.114, 0.389), (0.078, 0.114, 0.389), (0.098, 0.104, 0.382),
        ], [(0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (5, 9, 10, 6),
            (4, 8, 9, 5), (6, 10, 11, 7)], apron, [1, 2, 0, 1, 3, 2])
        round_box(torso, "Карман", (0.034, 0.148, -0.110), (0.119, 0.016, 0.084), [apron[3]], (0, -0.03, 0))
        for side in (-1, 1):
            trim_front(torso, "Лямка", [
                (side * 0.083, 0.116, 0.359), (side * 0.104, 0.09, 0.427),
                (side * 0.119, 0.057, 0.466), (side * 0.113, -0.029, 0.468),
                (side * 0.09, -0.091, 0.348),
            ], 0.029, stripe)
        trim_front(torso, "Кант передника", [
            (-0.155, 0.119, -0.292), (-0.143, 0.114, -0.08),
            (-0.143, 0.096, 0.114), (-0.09, 0.104, 0.372),
        ], 0.009, stripe)
    else:
        loft(torso, "Резинка олимпийки", [
            (0.024, 0, 0.003, 0.158 * width, 0.101),
            (0.061, 0, 0.004, 0.163 * width, 0.105),
        ], cuffs, sides=12)
        trim_front(torso, "Молния", [(0, 0.106, 0.038), (0, 0.115, 0.084), (0, 0.103, 0.19),
                   (0, 0.119, 0.324), (0, 0.109, 0.407)], 0.005, zipper)
        round_box(torso, "Язычок молнии", (0.0, 0.113, 0.393), (0.011, 0.009, 0.025), zipper)
        for side in (-1, 1):
            round_box(torso, "Косой карман", (0.092 * side, 0.099, 0.122), (0.014, 0.009, 0.08),
                      cuffs, (0, 0.45 * side, -0.41 * side))
            if track:
                trim_front(torso, "Плечевая полоса", [
                    (0.080 * side, 0.053, 0.464), (0.137 * side, 0.047, 0.451),
                    (0.177 * side, 0.041, 0.431), (0.205 * side, 0.036, 0.412),
                ], 0.021, stripe)
        if track:
            loft(torso, "Воротник", [
                (0.434, 0, 0.002, 0.099, 0.084),
                (0.465, 0, 0.002, 0.084, 0.077),
                (0.508, 0, 0.006, 0.067, 0.059),
            ], jacket, sides=12, bands=lambda row, i: 1 if (row == 1 and 2 <= i <= 4) else None)
            for side in (-1, 1):
                surface(torso, "Лацкан", [
                    (side * 0.012, 0.115, 0.397), (side * 0.038, 0.101, 0.453),
                    (side * 0.079, 0.052, 0.485), (side * 0.077, 0.09, 0.425)
                ], [(0, 1, 2, 3)], [jacket[0], jacket[1]])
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

    for side, suffix in ((-1, "L"), (1, "R")):
        arm = empty("Shoulder" + suffix + "_" + identifier, torso, (side * upper_width, 0, 0.407))
        elbow = empty("Elbow" + suffix + "_" + identifier, arm, (side * 0.039, 0.006, -0.240))
        if chef:
            loft(arm, "Короткий рукав", [
                (-0.14, side * 0.024, 0.005, 0.057, 0.056),
                (-0.105, side * 0.016, 0.005, 0.062, 0.061),
                (-0.028, 0, 0, 0.073, 0.071),
                (0.046, -side * 0.025, 0.0, 0.051, 0.047),
            ], jacket, sides=10)
            loft(arm, "Манжета рукава", [
                (-0.141, side * 0.025, 0.005, 0.057, 0.058),
                (-0.118, side * 0.023, 0.004, 0.060, 0.059),
            ], cuffs, sides=10)
            loft(arm, "Плечо", [
                (-0.251, side * 0.039, 0.007, 0.047, 0.046),
                (-0.18, side * 0.034, 0.004, 0.05, 0.051),
                (-0.137, side * 0.026, 0.002, 0.051, 0.052),
            ], skin, sides=10)
        else:
            loft(arm, "Плечо рукава", [
                (-0.259, side * 0.039, 0.006, 0.052, 0.048),
                (-0.179, side * 0.037, -0.005, 0.063, 0.057),
                (-0.093, side * 0.021, -0.005, 0.066, 0.065),
                (-0.013, 0, 0, 0.073, 0.076),
                (0.044, -side * 0.023, -0.001, 0.050, 0.053),
            ], jacket, sides=10, uneven=0.06)
        fore = skin if chef else jacket
        loft(elbow, "Предплечье", [
            (-0.218, side * 0.012, 0.013, 0.033, 0.031),
            (-0.178, side * 0.014, 0.010, 0.046 if not chef else 0.039, 0.044 if not chef else 0.04),
            (-0.082, side * 0.011, 0.006, 0.05, 0.048),
            (0.025, 0, 0.001, 0.048, 0.048),
        ], fore, sides=10, uneven=0.05)
        if not chef:
            loft(elbow, "Манжета", [
                (-0.229, side * 0.012, 0.012, 0.034, 0.034),
                (-0.2, side * 0.013, 0.012, 0.039, 0.038),
            ], cuffs, sides=10)
        loft(elbow, "Ладонь", [
            (-0.302, side * 0.01, 0.021, 0.021, 0.027),
            (-0.273, side * 0.009, 0.022, 0.025, 0.035),
            (-0.226, side * 0.01, 0.014, 0.025, 0.029),
        ], skin, sides=10, uneven=0.04)
        round_box(elbow, "Большой палец", (side * -0.002, 0.044, -0.257), (0.025, 0.033, 0.048), skin,
                  (-0.3, side * 0.17, 0))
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
        leg = skin if chef else pants
        loft(thigh, "Бедро", [
            (-0.420, side * 0.010, 0.008, 0.067 if not chef else 0.049, 0.058 if not chef else 0.052),
            (-0.304, side * 0.012, 0.003, 0.068 if not chef else 0.052, 0.067),
            (-0.12, side * 0.003, 0.0, 0.085 if not chef else 0.075, 0.086),
            (0.011, 0, -0.013, 0.085, 0.086),
        ], leg, sides=12, uneven=0.055)
        loft(shin, "Голень", [
            (-0.431, side * 0.006, -0.018, 0.051 if not chef else 0.035, 0.053 if not chef else 0.04),
            (-0.389, side * 0.006, -0.017, 0.059 if not chef else 0.039, 0.062 if not chef else 0.045),
            (-0.247, side * 0.008, -0.023, 0.052 if not chef else 0.046, 0.06),
            (-0.132, side * 0.005, -0.003, 0.065 if not chef else 0.057, 0.063),
            (0.033, 0, 0.003, 0.067 if not chef else 0.05, 0.062),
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
        if chef:
            loft(shin, "Носок", [
                (-0.437, side * 0.005, -0.018, 0.036, 0.044),
                (-0.356, side * 0.005, -0.017, 0.040, 0.049),
            ], pants, sides=10)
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


def prepare_atlas():
    assert len(SWATCHES) <= TILES * TILES, "Palette does not fit on atlas"
    texture_random = random.Random(493)
    rows = []
    for y in range(ATLAS_PX):
        scan = bytearray((0,))
        for x in range(ATLAS_PX):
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

    atlas = ART / "cloth_and_skin.png"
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


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    roots = {}
    for identifier, spec in ROSTER.items():
        root = empty("Rig_" + identifier)
        root.scale = (spec["scale"],) * 3
        root["character"] = spec["name"]
        roots[identifier] = make_body(identifier, spec, root)
    material = prepare_atlas()
    for index, (identifier, root) in enumerate(roots.items()):
        group_parts(root, material)
        export(root, identifier)
        root.location.x = index * 1.05 - 1.575

    bpy.ops.object.select_all(action="DESELECT")
    roots["hero"].select_set(True)
    bpy.context.view_layer.objects.active = roots["hero"]
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.shading.type = "MATERIAL"
                area.spaces.active.region_3d.view_location = (0, 0, 0.91)
                area.spaces.active.region_3d.view_distance = 5
                area.spaces.active.region_3d.view_rotation = Euler((math.radians(83), 0, math.radians(167))).to_quaternion()
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(ART / "roster.blend"), compress=True)


if __name__ == "__main__":
    main()
