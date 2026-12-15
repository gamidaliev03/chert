"""Rebuild the original provincial sedan with Blender 4.5 LTS."""
import math
from pathlib import Path

import bpy
from mathutils import Euler, Vector


ART = Path(__file__).resolve().parent
GAME = ART.parent.parent / "game" / "vehicles"
AXLES = (-1.156, 1.131)
WHEEL_RADIUS = 0.289
WHEEL_OUTER = 0.812


def srgb(value):
    return value / 12.92 if value < 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def material(name, color, roughness=0.72, metallic=0.0, glow=0.0):
    rgb = [srgb(int(color[index:index + 2], 16) / 255) for index in (0, 2, 4)]
    shader = bpy.data.materials.new(name)
    shader.diffuse_color = (*rgb, 1)
    shader.use_nodes = True
    node = shader.node_tree.nodes.get("Principled BSDF")
    node.inputs["Base Color"].default_value = (*rgb, 1)
    node.inputs["Metallic"].default_value = metallic
    node.inputs["Roughness"].default_value = roughness
    if glow:
        node.inputs["Emission Color"].default_value = (*rgb, 1)
        node.inputs["Emission Strength"].default_value = glow
    return shader


def shape(parent, name, points, faces, inks, indices=None, outward=None, smooth_faces=()):
    mesh = bpy.data.meshes.new(name)
    corrected = list(faces)
    if outward is not None:
        flipped = []
        for face in faces:
            a, b, c = [Vector(points[i]) for i in face[:3]]
            flipped.append(tuple(reversed(face)) if (b - a).cross(c - a).dot(Vector(outward)) < 0 else face)
        corrected = flipped
    mesh.from_pydata(points, [], corrected)
    mesh.update()
    for ink in inks:
        mesh.materials.append(ink)
    for i, polygon in enumerate(mesh.polygons):
        if indices:
            polygon.material_index = indices[i]
        if i in smooth_faces:
            polygon.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    return obj


def detail(parent, name, at, dims, ink, bevel=0.014, rotation=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=(0, 0, rotation))
    cube = bpy.context.object
    cube.name = name
    cube.parent = parent
    cube.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    cube.data.materials.append(ink)
    if bevel > 0:
        control = cube.modifiers.new("Фаски", 'BEVEL')
        control.affect = 'EDGES'
        control.width = bevel
        control.segments = 1
        bpy.ops.object.modifier_apply(modifier=control.name)
    return cube


def wire(parent, name, points, radius, ink):
    curve = bpy.data.curves.new(name, 'CURVE')
    curve.dimensions = '3D'
    curve.resolution_u = 1
    curve.bevel_depth = radius
    curve.bevel_resolution = 0
    spline = curve.splines.new('POLY')
    spline.points.add(len(points) - 1)
    for point, value in zip(spline.points, points):
        point.co = (*value, 1)
    path = bpy.data.objects.new(name, curve)
    path.data.materials.append(ink)
    bpy.context.collection.objects.link(path)
    bpy.ops.object.select_all(action='DESELECT')
    path.select_set(True)
    bpy.context.view_layer.objects.active = path
    bpy.ops.object.convert(target='MESH')
    path.parent = parent
    return path


def quad_ribbon(a, b, c, d, start, stop):
    return [Vector(a).lerp(Vector(d), start), Vector(b).lerp(Vector(c), start),
            Vector(b).lerp(Vector(c), stop), Vector(a).lerp(Vector(d), stop)]


def window(parent, name, outer, normal, glass, glint, frame):
    center = sum((Vector(point) for point in outer), Vector()) / 4
    lip = [Vector(point).lerp(center, 0.073) + Vector(normal) * 0.0015 for point in outer]
    seal = [Vector(point).lerp(center, 0.105) + Vector(normal) * 0.003 for point in outer]
    pane = [Vector(point).lerp(center, 0.125) + Vector(normal) * 0.0045 for point in outer]
    points = [*outer, *lip, *seal, *pane]
    rings = [(base + i, base + ((i + 1) % 4), base + ((i + 1) % 4) + 4, base + i + 4)
             for base in (0, 4, 8) for i in range(4)]
    shape(parent, name + " — рамка", points, rings, frame,
          [0] * 4 + [1] * 4 + [2] * 4, outward=normal)
    glass_pts = quad_ribbon(*pane, 0.0, 0.36) + quad_ribbon(*pane, 0.36, 1.0)
    shape(parent, name + " — стекло", glass_pts,
          [(0, 1, 2, 3), (4, 5, 6, 7)], [glass, glint], [0, 1], outward=normal)


def section(y, stations):
    for front, back in zip(stations, stations[1:]):
        if front[0] <= y <= back[0]:
            ratio = (y - front[0]) / (back[0] - front[0])
            return tuple(a + (b - a) * ratio for a, b in zip(front[1:], back[1:]))
    return stations[-1][1:]


def coachwork(parent, ink):
    stations = [
        (-1.831, 0.738, 0.724, 0.790), (-1.765, 0.783, 0.779, 0.839),
        (-1.584, 0.806, 0.799, 0.850), (-1.235, 0.811, 0.808, 0.867),
        (-0.814, 0.809, 0.810, 0.862), (-0.352, 0.799, 0.820, 0.860),
        (0.363, 0.798, 0.820, 0.866), (0.745, 0.814, 0.818, 0.872),
        (1.09, 0.817, 0.809, 0.867), (1.49, 0.816, 0.789, 0.850),
        (1.747, 0.790, 0.773, 0.822), (1.833, 0.739, 0.712, 0.767),
    ]
    ys = [row[0] for row in stations]
    for axle in AXLES:
        ys.extend(axle + 0.342 * math.cos(index * math.pi / 12) for index in range(13))
    ys = sorted(ys)
    points = []
    for y in ys:
        width, shoulder, hood = section(y, stations)
        near_axle = min(abs(y - axle) for axle in AXLES)
        arch = 0.331
        if near_axle <= 0.342:
            arch = max(arch, 0.292 + 0.347 * math.sqrt(max(0.0, 1.0 - (near_axle / 0.342) ** 2)))
        points.extend([
            (-width * 0.92, y, arch), (-width, y, max(arch + 0.025, 0.538)),
            (-width, y, shoulder - 0.031), (-width * 0.963, y, shoulder),
            (-width * 0.88, y, hood - 0.019), (-width * 0.50, y, hood),
            (width * 0.50, y, hood), (width * 0.88, y, hood - 0.019),
            (width * 0.963, y, shoulder), (width, y, shoulder - 0.031),
            (width, y, max(arch + 0.025, 0.538)), (width * 0.92, y, arch),
        ])
    corners = 12
    faces = []
    labels = []
    for row in range(len(ys) - 1):
        for col in range(corners - 1):
            i = row * corners + col
            faces.append((i, i + 1, i + 1 + corners, i + corners))
            labels.append([0, 1, 2, 2, 3, 3, 3, 2, 2, 1, 0][col])
    faces += [tuple(reversed(range(corners))), tuple(range(len(points) - corners, len(points)))]
    labels += [1, 1]
    # The open lower shell leaves genuine gaps for the tyres.
    shape(parent, "Крылья, капот и багажник", points, faces,
          [ink["rocker"], ink["paint"], ink["crease"], ink["deck"]], labels)

    for side in (-1, 1):
        outward = (side, 0, 0)
        for axle in AXLES:
            arc = []
            for segment in range(13):
                theta = math.radians(15 + segment * 150.0 / 12)
                y = axle + 0.342 * math.cos(theta)
                z = 0.292 + 0.347 * math.sin(theta)
                width, _shoulder, _hood = section(y, stations)
                arc.append((side * width * 0.922, y, z + 0.002))
                arc.append((side * width * 0.885, y, z - 0.024))
            faces = [(i, i + 1, i + 3, i + 2) for i in range(0, len(arc) - 2, 2)]
            shape(parent, "Кромка колёсной арки", arc, faces, [ink["crease"]], outward=outward)
        for y in (-0.75, -0.33, 0.69):
            width, shoulder, _hood = section(y, stations)
            wire(parent, "Зазор двери", [
                (side * (width - 0.021), y, shoulder - 0.012),
                (side * (width + 0.002), y - 0.015, shoulder - 0.049),
                (side * (width + 0.002), y - 0.028, 0.544),
                (side * (width - 0.045), y - 0.025, 0.395),
            ], 0.0031, ink["gap"])
        for location in (-0.64, -0.18):
            width, shoulder, _hood = section(location, stations)
            detail(parent, "Ручка двери", (side * (width - 0.002), location, shoulder - 0.09),
                   (0.016, 0.106, 0.023), ink["dark_chrome"], 0.004)
        paint_strip = []
        for j in range(7):
            y = -1.47 + j * 0.49
            width, _shoulder, _hood = section(y, stations)
            paint_strip.append((side * min(width + 0.002, 0.814), y, 0.655))
        wire(parent, "Боковой молдинг", paint_strip, 0.006, ink["gap"])
        detail(parent, "Крепление зеркала", (side * 0.774, 0.57, 0.892),
               (0.064, 0.078, 0.039), ink["gap"], 0.01)
        detail(parent, "Корпус зеркала", (side * 0.790, 0.585, 0.935),
               (0.050, 0.12, 0.070), ink["paint"], 0.014)
        detail(parent, "Зеркало", (side * 0.790, 0.527, 0.935),
               (0.035, 0.007, 0.049), ink["mirror"], 0.004)
        lower_width = section(-0.2, stations)[0]
        detail(parent, "Накладка порога", (side * lower_width * 0.931, -0.009, 0.355),
               (0.027, 1.54, 0.028), ink["rocker"], 0.004)
    for y, cut in ((1.52, 0.004), (-1.42, 0.0034)):
        width, _shoulder, hood = section(y, stations)
        wire(parent, "Зазор крышки", [(-width * 0.825, y, hood - 0.015),
             (-width * 0.48, y, hood + 0.002), (width * 0.48, y, hood + 0.002),
             (width * 0.825, y, hood - 0.015)], cut, ink["gap"])
    detail(parent, "Днище", (0, 0, 0.365), (1.13, 3.2, 0.115), ink["gap"], 0.028)


def cabin(parent, ink):
    # Four A/C-pillar base points follow the raised beltline. The roof cap overlaps each window gasket.
    front_base = [(-0.738, 0.86, 0.861), (0.738, 0.86, 0.861)]
    rear_base = [(-0.738, -1.186, 0.861), (0.738, -1.186, 0.861)]
    front_top = [(-0.572, 0.468, 1.329), (0.572, 0.468, 1.329)]
    rear_top = [(-0.565, -0.749, 1.328), (0.565, -0.749, 1.328)]
    trims = [ink["paint"], ink["dark_chrome"], ink["seal"]]
    window(parent, "Лобовое", [front_top[0], front_top[1], front_base[1], front_base[0]],
           (0, 0.78, 0.60), ink["glass_top"], ink["glass"], trims)
    window(parent, "Заднее", [rear_top[1], rear_top[0], rear_base[0], rear_base[1]],
           (0, -0.80, 0.58), ink["glass_top"], ink["glass"], trims)
    splits = [(-1.186, -0.749), (-0.354, -0.197), (0.86, 0.468)]
    for sign in (-1, 1):
        for i in range(2):
            s0, t0 = splits[i]
            s1, t1 = splits[i + 1]
            name = "Переднее боковое" if i == 1 else "Заднее боковое"
            window(parent, name, [(sign * 0.570, t0, 1.328), (sign * 0.571, t1, 1.329),
                                  (sign * 0.738, s1, 0.861), (sign * 0.738, s0, 0.861)],
                   (sign * 0.93, 0, 0.36), ink["glass_top"], ink["glass"], trims)

    rings = [
        [(-0.582, -0.775, 1.313), (-0.589, 0.475, 1.314), (-0.538, 0.513, 1.322),
         (0.538, 0.513, 1.322), (0.589, 0.475, 1.314), (0.582, -0.775, 1.313),
         (0.536, -0.803, 1.319), (-0.536, -0.803, 1.319)],
        [(-0.569, -0.744, 1.360), (-0.575, 0.448, 1.361), (-0.517, 0.468, 1.371),
         (0.517, 0.468, 1.371), (0.575, 0.448, 1.361), (0.569, -0.744, 1.36),
         (0.512, -0.767, 1.368), (-0.512, -0.767, 1.368)],
        [(-0.440, -0.681, 1.396), (-0.445, 0.389, 1.400), (-0.415, 0.414, 1.400),
         (0.415, 0.414, 1.400), (0.445, 0.389, 1.400), (0.44, -0.681, 1.396),
         (0.403, -0.703, 1.396), (-0.403, -0.703, 1.396)],
    ]
    pts = [point for ring in rings for point in ring]
    faces = [(i + row * 8, (i + 1) % 8 + row * 8, (i + 1) % 8 + (row + 1) * 8, i + (row + 1) * 8)
             for row in range(2) for i in range(8)]
    faces.append(tuple(reversed(range(16, 24))))
    shape(parent, "Крыша", pts, faces, [ink["crease"], ink["paint"], ink["roof"]],
          [0] * 8 + [1] * 8 + [2])
    for side in (-1, 1):
        wire(parent, "Водоотвод", [(side * 0.588, -0.746, 1.332),
             (side * 0.593, -0.098, 1.332), (side * 0.592, 0.449, 1.333)],
             0.009, ink["dark_chrome"])
    for offset in (-0.25, 0.20):
        wire(parent, "Стеклоочиститель", [(offset - 0.16, 0.831, 0.904),
             (offset + 0.08, 0.810, 0.940), (offset + 0.188, 0.800, 0.952)],
             0.008, ink["seal"])
    detail(parent, "Ручка багажника", (0.0, -1.794, 0.785),
           (0.16, 0.017, 0.026), ink["dark_chrome"], 0.002)


def mask(parent, ink):
    detail(parent, "Передняя облицовка", (0.0, 1.814, 0.647),
           (1.49, 0.052, 0.209), ink["rocker"], 0.029)
    detail(parent, "Решётка, окантовка", (0.0, 1.838, 0.652),
           (0.676, 0.027, 0.148), ink["dark_chrome"], 0.010)
    detail(parent, "Радиатор", (0.0, 1.852, 0.651),
           (0.630, 0.007, 0.105), ink["slot"], 0.001)
    for row in range(4):
        detail(parent, "Ламель", (0.0, 1.857, 0.614 + row * 0.024),
               (0.612, 0.010, 0.007), ink["dark_chrome"], 0.0)

    for side in (-1, 1):
        detail(parent, "Обод фары", (side * 0.539, 1.838, 0.658),
               (0.375, 0.036, 0.155), ink["dark_chrome"], 0.015)
        detail(parent, "Стекло фары", (side * 0.523, 1.860, 0.660),
               (0.305, 0.018, 0.124), ink["headlamp"], 0.011)
        detail(parent, "Поворотник", (side * 0.694, 1.847, 0.654),
               (0.071, 0.022, 0.119), ink["amber"], 0.012)
        for stripe in (-2, -1, 0, 1, 2):
            detail(parent, "Рифление стекла", (side * 0.522 + stripe * 0.039, 1.871, 0.665),
                   (0.003, 0.003, 0.100), ink["light_rib"], 0.0)
        detail(parent, "Подложка фонаря", (side * 0.540, -1.818, 0.650),
               (0.405, 0.056, 0.142), ink["seal"], 0.014)
        detail(parent, "Задний фонарь", (side * 0.564, -1.851, 0.655),
               (0.303, 0.018, 0.104), ink["red"], 0.011)
        detail(parent, "Задний поворотник", (side * 0.686, -1.862, 0.668),
               (0.055, 0.011, 0.069), ink["amber"], 0.005)
        detail(parent, "Стекло заднего хода", (side * 0.389, -1.856, 0.651),
               (0.035, 0.01, 0.062), ink["headlamp"], 0.003)
        for end in (-1, 1):
            detail(parent, "Клык бампера", (side * 0.500, end * 1.846, 0.451),
                   (0.083, 0.054, 0.104), ink["seal"], 0.014)
    for sign in (-1, 1):
        detail(parent, "Бампер", (0.0, sign * 1.811, 0.471),
               (1.583, 0.112, 0.105), ink["chrome"], 0.019)
        detail(parent, "Резина бампера", (0.0, sign * 1.866, 0.447),
               (1.510, 0.018, 0.050), ink["seal"], 0.008)

    for facing in (-1, 1):
        y = facing
        z = 0.552 if facing < 0 else 0.543
        detail(parent, "Рамка номера", (0.0, y * 1.838, z),
               (0.302, 0.020, 0.073), ink["seal"], 0.004)
        detail(parent, "Номер", (0.0, y * 1.850, z),
               (0.284, 0.008, 0.061), ink["plate"], 0.003)
        glyphs = [
            [(0, 1), (0, 0.52), (0.7, 0.52), (0.7, 1), (0.7, 0)],
            [(0, 0), (0, 1), (0.7, 1), (0.7, 0.54), (0, 0.54)],
            [(0, 0), (0, 1), (0.7, 1), (0.7, 0), (0, 0)],
            [(0.06, 1), (0, 0.44), (0.7, 0.44), (0.57, 1), (0.57, 0)],
            [(0, 0), (0.7, 0), (0.7, 1), (0, 1), (0.7, 1), (0.7, 0.49), (0.17, 0.49)],
        ]
        for i, glyph in enumerate(glyphs):
            wire(parent, "Символ номера", [(y * (0.105 - i * 0.044 - k * 0.027), y * 1.858,
                 z - 0.014 + h * 0.028) for k, h in glyph], 0.0017, ink["slot"])
    detail(parent, "Труба", (-0.506, -1.817, 0.315), (0.094, 0.102, 0.056), ink["dark_chrome"], 0.008)
    detail(parent, "Выход глушителя", (-0.506, -1.870, 0.315), (0.069, 0.006, 0.034), ink["slot"], 0.006)


def wheel(root, ink, side, axle, name):
    pivot = bpy.data.objects.new(name, None)
    pivot.parent = root
    bpy.context.collection.objects.link(pivot)
    pivot.location = (side * WHEEL_OUTER, axle, WHEEL_RADIUS)
    count = 24

    def disc(label, profile, colors, bands, smooth_faces=()):
        points = []
        for depth, radius in profile:
            for i in range(count):
                theta = math.tau * i / count
                points.append((side * depth, radius * math.sin(theta), radius * math.cos(theta)))
        faces = []
        mats = []
        for ring in range(len(profile) - 1):
            for i in range(count):
                a = ring * count + i
                b = ring * count + (i + 1) % count
                face = (a, b, b + count, a + count)
                faces.append(face if side > 0 else tuple(reversed(face)))
                mats.append(bands[ring])
        return shape(pivot, label, points, faces, colors, mats, smooth_faces=smooth_faces)

    disc("Шина", [(-0.199, 0.195), (-0.199, 0.242), (-0.174, 0.279), (-0.146, 0.289),
         (-0.063, 0.289), (-0.039, 0.280), (-0.016, 0.249), (-0.010, 0.180),
         (-0.026, 0.129)],
         [ink["rubber_side"], ink["rubber"], ink["tread"], ink["seal"]],
         [0, 1, 1, 2, 1, 0, 0, 3], smooth_faces=range(24, 7 * 24))
    disc("Диск колеса", [(-0.012, 0.184), (-0.005, 0.172), (-0.017, 0.155),
         (-0.031, 0.113), (-0.014, 0.072), (-0.015, 0.0)],
         [ink["dark_chrome"], ink["chrome"], ink["tread"]],
         [0, 1, 0, 2, 0], smooth_faces=range(24))
    disc("Колпак", [(-0.022, 0.075), (0, 0.060), (0, 0.0)],
         [ink["chrome"], ink["dark_chrome"]], [1, 0])
    for index in range(8):
        a = math.tau * index / 8
        points = []
        for radial, angle in ((0.124, a - 0.08), (0.148, a - 0.073),
                               (0.148, a + 0.073), (0.124, a + 0.08)):
            points.append((side * -0.015, radial * math.sin(angle), radial * math.cos(angle)))
        shape(pivot, "Вентиляция диска", points, [(0, 1, 2, 3)], [ink["slot"]], outward=(side, 0, 0))
    merge_parts(pivot, "Детали колеса")


def merge_parts(parent, name):
    parts = [node for node in parent.children if node.type == 'MESH']
    if not parts:
        return
    bpy.ops.object.select_all(action='DESELECT')
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    parts[0].name = name


def palette():
    return {
        "paint": material("Эмаль", "707D62", 0.65, 0.14),
        "crease": material("Фаски эмали", "89947A", 0.61, 0.13),
        "deck": material("Капот", "839074", 0.68, 0.13),
        "roof": material("Матовая крыша", "94A082", 0.75, 0.09),
        "rocker": material("Грязь на порогах", "525A4C"),
        "gap": material("Щели", "353830"),
        "slot": material("Решётка", "242628"),
        "seal": material("Уплотнитель", "333536"),
        "tread": material("Протектор", "242628"),
        "rubber": material("Шина", "2E2E2D"),
        "rubber_side": material("Боковина шины", "3C3B36"),
        "chrome": material("Хром", "A6AAA3", 0.43, 0.37),
        "dark_chrome": material("Потёртый хром", "7B8178", 0.57, 0.23),
        "glass": material("Дымчатое стекло", "344442", 0.29, 0.08),
        "glass_top": material("Отражение неба", "576962", 0.30, 0.06),
        "mirror": material("Зеркала", "ABB8B2", 0.34, 0.26),
        "headlamp": material("Стекло фар", "DECD99", 0.27, 0.10, 0.11),
        "light_rib": material("Рифление", "F5E5B6", 0.31, 0.0, 0.06),
        "amber": material("Янтарные поворотники", "C4763E", 0.33, 0.04),
        "red": material("Задние фонари", "813A35", 0.32, 0.09, 0.04),
        "plate": material("Эмаль номера", "DAD6BC", 0.67, 0.04),
    }


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    GAME.mkdir(parents=True, exist_ok=True)
    root = bpy.data.objects.new("Sedan", None)
    bpy.context.collection.objects.link(root)
    root["body"] = "Седан Солнечного Брода"
    root["dimensions_m"] = "1.64 × 1.40 × 3.75"
    ink = palette()
    shell = bpy.data.objects.new("Body", None)
    shell.parent = root
    bpy.context.collection.objects.link(shell)
    coachwork(shell, ink)
    cabin(shell, ink)
    mask(shell, ink)
    merge_parts(shell, "Кузов")
    for side in (-1, 1):
        for index, axle in enumerate(AXLES):
            wheel(root, ink, side, axle, "Wheel_" + ("L" if side < 0 else "R") + ("F" if index == 1 else "R"))
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    bpy.context.view_layer.objects.active = root
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                view = area.spaces.active
                view.shading.type = 'MATERIAL'
                view.region_3d.view_location = (0, 0, 0.65)
                view.region_3d.view_distance = 6.4
                view.region_3d.view_rotation = Euler((math.radians(68), 0, math.radians(137))).to_quaternion()
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(ART / "sedan.blend"), compress=True)
    for obj in root.children_recursive:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(GAME / "sedan.glb"), export_format='GLB',
                             use_selection=True, export_animations=False, export_materials="EXPORT")


if __name__ == "__main__":
    main()
