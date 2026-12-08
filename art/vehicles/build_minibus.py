"""Build a short, original municipal bus and export an unanimated GLB."""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_sedan import detail, material, merge_parts, section, shape, wheel, wire


ART = Path(__file__).resolve().parent
GAME = ART.parent.parent / "game" / "vehicles"
WIDTH = 1.095
BOTTOM_WINDOW = 1.375
TOP_WINDOW = 2.233
DOOR = (0.517, 1.544)
AXLES = (-1.958, 2.098)


def node(name, parent=None, at=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    obj.location = at
    obj.empty_display_size = 0.07
    return obj


def tinted_glass():
    glass = material("Дымчатое стекло салона", "779795", 0.25, 0.09)
    shader = glass.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Alpha"].default_value = 0.18
    glass.diffuse_color = (*glass.diffuse_color[:3], 0.18)
    glass.surface_render_method = 'BLENDED'
    return glass


def window(parent, name, points, direction, ink):
    corners = [Vector(v) for v in points]
    center = sum(corners, Vector()) / 4.0
    trim = [c.lerp(center, 0.051) + Vector(direction) * 0.002 for c in corners]
    rubber = [c.lerp(center, 0.082) + Vector(direction) * 0.0035 for c in corners]
    pane = [c.lerp(center, 0.096) + Vector(direction) * 0.0045 for c in corners]
    strips = [(i + row * 4, (i + 1) % 4 + row * 4,
               (i + 1) % 4 + (row + 1) * 4, i + (row + 1) * 4)
              for row in range(2) for i in range(4)]
    shape(parent, name + " — рамка", corners + trim + rubber, strips,
          [ink["cream"], ink["seal"]], [0] * 4 + [1] * 4, outward=direction)
    # Each transparent surface has its own local centre for depth sorting.
    screen = shape(parent, name, [v - center for v in pane], [(0, 1, 2, 3)], [ink["glass"]],
                   outward=direction)
    screen.location = center
    screen["window"] = True
    return screen


def opaque_frame(parent, windows, ink):
    stations = [
        (-3.230, 0.956, 1.330), (-3.157, 1.051, 1.350), (-2.955, WIDTH, 1.367),
        (-2.56, WIDTH, BOTTOM_WINDOW), (-0.90, WIDTH, BOTTOM_WINDOW),
        (0.75, WIDTH, BOTTOM_WINDOW), (1.63, WIDTH, BOTTOM_WINDOW),
        (2.76, WIDTH, BOTTOM_WINDOW), (3.002, 1.068, 1.331),
        (3.178, 0.997, 1.268), (3.258, 0.952, 1.168),
    ]
    y_points = sorted({*DOOR, *(r[0] for r in stations),
                       *(axle + 0.49 * math.cos(i * math.pi / 10) for axle in AXLES for i in range(11))})
    for side in (-1, 1):
        quads = []
        colors = []
        points = []
        for y in y_points:
            width, deck = section(y, stations)
            distance = min(abs(y - axle) for axle in AXLES)
            edge = 0.36
            if distance < 0.490:
                edge = max(edge, 0.403 + 0.468 * math.sqrt(1.0 - (distance / 0.49) ** 2))
            points.extend([(side * (width - 0.048), y, edge),
                           (side * width, y, max(edge + 0.042, 0.471)),
                           (side * width, y, deck - 0.26),
                           (side * (width - 0.005), y, deck - 0.08),
                           (side * (width - 0.013), y, deck)])
        for segment, (a, b) in enumerate(zip(y_points, y_points[1:])):
            if side > 0 and DOOR[0] < (a + b) * 0.5 < DOOR[1]:
                continue
            for cross in range(4):
                i = segment * 5 + cross
                quads.append((i, i + 1, i + 6, i + 5))
                colors.append([0, 1, 1, 2][cross])
        shape(parent, "Нижние панели кузова", points, quads,
              [ink["rocker"], ink["paint"], ink["crease"]], colors, outward=(side, 0, 0))
        for axle in AXLES:
            edge = []
            for step in range(15):
                a = math.radians(18.0 + step * 144.0 / 14)
                y = axle + 0.488 * math.cos(a)
                x, _ = section(y, stations)
                z = 0.403 + 0.466 * math.sin(a)
                edge.extend([(side * (x - 0.005), y, z + 0.024),
                             (side * (x - 0.057), y, z - 0.020)])
            faces = [(i, i + 1, i + 3, i + 2) for i in range(0, len(edge) - 2, 2)]
            shape(parent, "Отбортовка колёсной ниши", edge, faces, [ink["rocker"]], outward=(side, 0, 0))
        window_bounds = [(-3.050, -2.106), (-2.106, -1.230), (-1.230, -0.302),
                         (-0.302, DOOR[0]), (DOOR[0], DOOR[1]), (DOOR[1], 2.347), (2.347, 3.043)]
        for index, (rear, front) in enumerate(window_bounds):
            if side > 0 and index == 4:
                continue
            front_width = 1.022 if index == 6 else WIDTH
            rear_width = 1.025 if index == 0 else WIDTH
            corners = [(side * (rear_width - 0.071), rear + 0.026, TOP_WINDOW),
                       (side * (front_width - 0.071), front - (0.048 if index == 6 else 0.003), TOP_WINDOW),
                       (side * (front_width - 0.011), front, BOTTOM_WINDOW),
                       (side * (rear_width - 0.011), rear, BOTTOM_WINDOW)]
            item = window(windows, "Боковое стекло %s %s" % ("П" if side > 0 else "Л", index + 1),
                          corners, (side, 0, 0), ink)
            near = item.parent
            for piece in [child for child in near.children if child.type == 'MESH' and not child.get("window", False)]:
                piece.parent = parent
        for y in (-2.58, -2.18, 1.851):
            detail(parent, "Поворотник на борту", (side * (WIDTH - 0.006), y, 0.997),
                   (0.023, 0.092, 0.045), ink["amber"], 0.005)
        rail_parts = [(-2.970, DOOR[0] - 0.025), (DOOR[1] + 0.025, 2.92)] if side > 0 else [(-2.97, 2.92)]
        for a, b in rail_parts:
            outside = [(side * (WIDTH - 0.002), a, 1.036),
                       (side * (WIDTH + 0.003), (a + b) * 0.5, 1.036),
                       (side * (WIDTH - 0.003), b, 1.036)]
            wire(parent, "Молдинг кузова", outside, 0.012, ink["rocker"])

    cap_floor = [(-1.04, -3.106, 0.614), (-1.061, 2.960, 0.614), (-0.88, 3.14, 0.614),
                 (0.88, 3.14, 0.614), (1.061, 2.960, 0.614), (1.061, DOOR[1], 0.614),
                 (0.541, DOOR[1], 0.614), (0.541, DOOR[0], 0.614), (1.061, DOOR[0], 0.614),
                 (1.061, -2.94, 0.614), (0.91, -3.165, 0.614), (-0.88, -3.165, 0.614)]
    shape(parent, "Пол с вырезом под ступени", cap_floor,
          [tuple(range(len(cap_floor)))], [ink["floor"]], outward=(0, 0, 1))
    detail(parent, "Середина рамы", (0, -0.267, 0.442), (1.1, 5.48, 0.165), ink["rocker"], 0.056)


def roof(parent, ink):
    silhouette = [
        [(-1.027, -2.996, 2.223), (-1.029, 2.789, 2.223), (-0.897, 3.057, 2.234),
         (0.897, 3.057, 2.234), (1.029, 2.789, 2.223), (1.027, -2.996, 2.223),
         (0.896, -3.151, 2.231), (-0.896, -3.151, 2.231)],
        [(-1.016, -2.984, 2.469), (-1.018, 2.760, 2.469), (-0.889, 2.983, 2.494),
         (0.889, 2.983, 2.494), (1.018, 2.760, 2.469), (1.016, -2.984, 2.469),
         (0.870, -3.103, 2.494), (-0.870, -3.103, 2.494)],
        [(-0.898, -2.862, 2.606), (-0.872, 2.670, 2.620), (-0.758, 2.848, 2.639),
         (0.758, 2.848, 2.639), (0.872, 2.670, 2.620), (0.898, -2.862, 2.606),
         (0.767, -2.977, 2.629), (-0.767, -2.977, 2.629)],
        [(-0.554, -2.533, 2.646), (-0.554, 2.483, 2.656), (-0.48, 2.62, 2.661),
         (0.48, 2.62, 2.661), (0.554, 2.483, 2.656), (0.554, -2.533, 2.646),
         (0.469, -2.67, 2.65), (-0.469, -2.67, 2.65)],
    ]
    pts = [coordinate for row in silhouette for coordinate in row]
    sides = [(level * 8 + i, level * 8 + (i + 1) % 8,
             (level + 1) * 8 + (i + 1) % 8, (level + 1) * 8 + i)
             for level in range(3) for i in range(8)]
    sides.append(tuple(reversed(range(24, 32))))
    sides.append(tuple(range(8)))
    shape(parent, "Гнутая крыша", pts, sides, [ink["cream"], ink["roof"], ink["liner"]],
          [0] * 8 + [0] * 8 + [1] * 8 + [1, 2])
    for side in (-1, 1):
        wire(parent, "Козырёк и водосток", [(side * 1.022, -2.964, 2.323),
              (side * 1.027, 0, 2.323), (side * 1.026, 2.796, 2.323)],
             0.019, ink["crease"])
    detail(parent, "Вентиляционный люк", (0.0, 0.66, 2.643), (0.675, 0.755, 0.046), ink["cream"], 0.018)
    detail(parent, "Вентиляционная щель", (0.0, 0.66, 2.669), (0.525, 0.588, 0.007), ink["roof"], 0.004)
    for y in (-1.8, -0.67, 0.49, 1.7):
        detail(parent, "Плафон", (0.0, y, 2.223), (0.238, 0.31, 0.036), ink["interior_glow"], 0.011)


def ends(parent, glazing, ink):
    for end in (-1, 1):
        y = end * (3.236 if end > 0 else 3.208)
        face = [(-0.925, y, 0.439), (0.925, y, 0.439), (1.021, y - end * 0.117, 0.548),
                (1.026, y - end * 0.138, 1.198), (0.91, y - end * 0.023, 1.293),
                (-0.91, y - end * 0.023, 1.293), (-1.026, y - end * 0.138, 1.198),
                (-1.021, y - end * 0.117, 0.548)]
        shape(parent, "Торец кузова", face, [tuple(range(len(face)))], [ink["paint"]], outward=(0, end, 0))
        upper = [(-0.856, end * (3.063 if end > 0 else 3.128), 2.250),
                 (0.856, end * (3.063 if end > 0 else 3.128), 2.250),
                 (0.920, end * (3.215 if end > 0 else 3.185), 1.281),
                 (-0.920, end * (3.215 if end > 0 else 3.185), 1.281)]
        window(glazing, "Лобовое стекло" if end > 0 else "Заднее стекло",
               upper if end > 0 else list(reversed(upper)), (0, end, 0.17), ink)
        detail(parent, "Бампер", (0, end * 3.224, 0.494), (2.054, 0.174, 0.132), ink["chrome"], 0.041)
        detail(parent, "Накладка бампера", (0, end * 3.304, 0.484), (1.913, 0.018, 0.069), ink["rubber"], 0.008)
        for side in (-1, 1):
            light_x = side * (0.646 if end > 0 else 0.750)
            detail(parent, "Рамка фары", (light_x, end * 3.229, 0.804), (0.377, 0.064, 0.246), ink["seal"], 0.023)
            detail(parent, "Оптика", (light_x, end * 3.261, 0.835), (0.295, 0.021, 0.142),
                   ink["headlamp"] if end > 0 else ink["red"], 0.014)
            detail(parent, "Поворотник", (light_x, end * 3.263, 0.702), (0.305, 0.016, 0.048), ink["amber"], 0.012)
            detail(parent, "Габарит", (side * 0.82, end * 3.125, 2.320), (0.081, 0.039, 0.067),
                   ink["headlamp"] if end > 0 else ink["red"], 0.009)
    for piece in [child for child in glazing.children if child.type == 'MESH' and not child.get("window", False)]:
        piece.parent = parent
    detail(parent, "Решётка радиатора", (0, 3.258, 0.854), (0.777, 0.030, 0.207), ink["seal"], 0.025)
    for i in range(6):
        detail(parent, "Горизонтальная планка", (0, 3.274, 0.779 + i * 0.03),
               (0.735, 0.010, 0.010), ink["chrome"], 0.001)
    for side in (-1, 1):
        start = side * 0.43
        wire(parent, "Дворник", [(start - 0.24, 3.210, 1.361),
             (start - 0.071, 3.197, 1.446), (start + 0.26, 3.185, 1.497)], 0.012, ink["seal"])
        # High side mirrors sit outside the door and windshield.
        wire(parent, "Дуга зеркала", [(side * 0.981, 2.902, 2.090), (side * 1.160, 2.968, 2.099),
             (side * 1.196, 2.984, 1.935)], 0.021, ink["seal"])
        detail(parent, "Зеркало", (side * 1.188, 2.975, 1.940), (0.108, 0.085, 0.214), ink["rocker"], 0.016)
        detail(parent, "Стекло зеркала", (side * 1.183, 2.931, 1.94), (0.080, 0.008, 0.167), ink["chrome"], 0.009)
    detail(parent, "Номер маршрута", (-0.684, 3.090, 2.317), (0.303, 0.042, 0.145), ink["sign"], 0.009)
    for stroke in ([(-0.716, 2.359), (-0.716, 2.308), (-0.657, 2.308)],
                   [(-0.673, 2.379), (-0.673, 2.263)]):
        wire(parent, "Маршрут 4", [(x, 3.116, z) for x, z in stroke], 0.007, ink["headlamp"])


def entry(parent, glazing, ink):
    rear, front = DOOR
    center = (rear + front) * 0.5
    last_tread = 0.130
    for i, (x, top) in enumerate(((1.004, 0.189), (0.868, 0.342), (0.720, 0.496), (0.57, 0.614))):
        detail(parent, "Ступень %d" % (i + 1), (x, center, top - 0.022),
               (0.166, front - rear - 0.070, 0.044), ink["floor"], 0.004)
        detail(parent, "Подступенок", (x + 0.081, center, (top + last_tread) * 0.5),
               (0.016, front - rear - 0.072, top - last_tread), ink["floor"], 0.004)
        detail(parent, "Жёлтая кромка ступени", (x + 0.076, center, top - 0.006),
               (0.018, front - rear - 0.091, 0.017), ink["rail"], 0.003)
        last_tread = top
    for y in (rear + 0.035, front - 0.035):
        world_side = [(1.079, y, 0.130), (1.079, y, 0.189), (0.951, y, 0.189),
                      (0.951, y, 0.342), (0.803, y, 0.342), (0.803, y, 0.496),
                      (0.653, y, 0.496), (0.653, y, 0.614), (0.484, y, 0.614), (0.484, y, 0.130)]
        shape(parent, "Щека лестницы", world_side, [tuple(range(len(world_side)))], [ink["rocker"]])
    for y in (rear - 0.019, front + 0.018):
        detail(parent, "Косяк дверей", (1.055, y, 1.348), (0.126, 0.075, 1.825), ink["cream"], 0.012)
        detail(parent, "Уплотнитель входа", (1.119, y, 1.364), (0.018, 0.043, 1.768), ink["seal"], 0.004)
        wire(parent, "Поручень у ступеней", [(0.653, y, 0.71), (0.646, y, 1.17),
             (0.713, y, 1.48), (0.744, y, 2.183)], 0.026, ink["rail"])
    detail(parent, "Верхняя балка входа", (1.051, center, 2.216), (0.163, 1.087, 0.13), ink["cream"], 0.012)
    detail(parent, "Сложенное полотно", (1.08, rear - 0.102, 1.530),
           (0.052, 0.121, 1.382), ink["paint"], 0.009)
    points = [(1.119, rear - 0.177, 2.100), (1.119, rear - 0.052, 2.100),
              (1.119, rear - 0.052, 1.333), (1.119, rear - 0.177, 1.333)]
    window(glazing, "Сложенная створка", points, (1, 0, 0), ink)


def seats(parent, anchors, ink):
    positions = [(-0.638, y) for y in (0.21, -0.676, -1.57, -2.48)]
    positions.extend((0.638, y) for y in (0.17, -0.708, -1.604, -2.49))
    positions.append((-0.573, 2.088))
    for index, (x, y) in enumerate(positions):
        is_driver = index == len(positions) - 1
        mount = node("DriverSeat" if is_driver else "Seat_%02d" % (index + 1), anchors, (x, y + 0.028, 0.626))
        mount["role"] = "driver" if is_driver else "passenger"
        seat_ink = ink["driver"] if is_driver else ink["seat"]
        detail(parent, "Кронштейн", (x, y - 0.105, 0.781), (0.263, 0.226, 0.336), ink["seat_frame"], 0.018)
        detail(parent, "Основание сиденья", (x, y, 0.927), (0.469, 0.468, 0.085), ink["seat_frame"], 0.032)
        detail(parent, "Подушка сиденья", (x, y + 0.013, 1.003), (0.445, 0.416, 0.105), seat_ink, 0.048)
        rest = detail(parent, "Спинка", (x, y - 0.222, 1.29), (0.452, 0.104, 0.505), seat_ink, 0.050)
        rest.rotation_euler.x = math.radians(8)
        backplate = detail(parent, "Рамка спинки", (x, y - 0.265, 1.285),
                           (0.458, 0.061, 0.496), ink["seat_frame"], 0.022)
        backplate.rotation_euler.x = math.radians(8)
        wire(parent, "Скоба спинки", [(x - 0.167, y - 0.279, 1.460),
             (x - 0.164, y - 0.285, 1.585), (x + 0.164, y - 0.285, 1.585),
             (x + 0.167, y - 0.279, 1.460)], 0.018, ink["rail"])
    detail(parent, "Приборная панель", (0.0, 2.858, 1.274), (1.939, 0.381, 0.188), ink["dashboard"], 0.045)
    detail(parent, "Руль — колонка", (-0.570, 2.645, 1.186), (0.083, 0.089, 0.37), ink["seal"], 0.009)
    wheel_center = Vector((-0.572, 2.587, 1.385))
    circle = [tuple(wheel_center + Vector((0.196 * math.cos(i * math.tau / 20),
               0.110 * math.sin(i * math.tau / 20), 0.145 * math.sin(i * math.tau / 20))))
              for i in range(21)]
    wire(parent, "Обод руля", circle, 0.022, ink["seat_frame"])
    wire(parent, "Поперечина руля", [(wheel_center.x - 0.183, wheel_center.y, wheel_center.z),
             (wheel_center.x + 0.180, wheel_center.y, wheel_center.z)], 0.021, ink["seat_frame"])
    for side in (-1, 1):
        wire(parent, "Длинный поручень", [(side * 0.365, -2.770, 2.063),
              (side * 0.365, 2.034, 2.063)], 0.023, ink["rail"])
        for y in (-2.64, -1.40, -0.16, 0.91, 1.98):
            wire(parent, "Распорка", [(side * 0.365, y, 2.06), (side * 0.412, y, 2.229)], 0.016, ink["rail"])


def advert(parent, root, ink):
    anchor = node("StickerAnchor", root, (1.108, -1.298, 1.196))
    anchor.rotation_euler.z = math.pi * 0.5
    anchor["decal_width_m"] = 1.47
    anchor["decal_height_m"] = 0.278
    anchor["decal_name"] = "Пузырчатый конь"
    pad = detail(parent, "StickerPanel", (1.098, -1.298, 1.196), (0.017, 1.520, 0.301),
                 ink["billboard"], 0.006)
    pad["sticker"] = True


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    GAME.mkdir(parents=True, exist_ok=True)
    root = node("Minibus")
    root["character"] = "Короткий городской автобус Солнечного Брода"
    structure = node("Body", root)
    glass = node("Windows", root)
    interior = node("Interior", root)
    anchors = node("SeatAnchors", root)
    node("Entry", root, (1.46, sum(DOOR) / 2, 0))
    node("EntryFloor", root, (0.533, sum(DOOR) / 2, 0.614))
    ink = {
        "paint": material("Низ — серо-зелёная эмаль", "577468", 0.74, 0.10),
        "cream": material("Сверху — охристый крем", "C6BA98", 0.78, 0.08),
        "roof": material("Кровельная эмаль", "ADAB8F", 0.84, 0.07),
        "rocker": material("Следы дороги", "414D45", 0.88),
        "crease": material("Тонкая зелёная кромка", "729184", 0.72, 0.08),
        "glass": tinted_glass(),
        "seal": material("Оконные уплотнители", "292D2A", 0.77),
        "rubber": material("Колёсная резина", "292A27", 0.94),
        "rubber_side": material("Боковина шины", "3B3933", 0.90),
        "tread": material("Протектор", "232522", 0.91),
        "chrome": material("Потёртый алюминий", "83867C", 0.66, 0.19),
        "dark_chrome": material("Неокрашенный металл", "727567", 0.59, 0.22),
        "slot": material("Щели", "2C302A", 0.94),
        "amber": material("Янтарная оптика", "BE763A", 0.41, 0.11),
        "red": material("Красные фонари", "793B33", 0.43, 0.09),
        "headlamp": material("Лампы", "D8C79A", 0.39, 0.1, 0.13),
        "billboard": material("Площадка под наклейку", "779184", 0.87, 0.03),
        "floor": material("Рифлёный линолеум", "55534C", 0.93),
        "liner": material("Потолок салона", "ADA58A", 0.92),
        "seat": material("Ткань пассажирского сиденья", "846855", 0.94),
        "seat_frame": material("Трубчатый каркас", "524F46", 0.72, 0.06),
        "driver": material("Обивка водительского сиденья", "6D5B49", 0.91),
        "dashboard": material("Панель водителя", "48483D", 0.94),
        "rail": material("Пожелтевшие поручни", "AB944C", 0.76),
        "sign": material("Маршрутная табличка", "4E584C", 0.77),
        "interior_glow": material("Матовый плафон", "E3CF9E", 0.46, glow=0.13),
    }
    opaque_frame(structure, glass, ink)
    roof(structure, ink)
    ends(structure, glass, ink)
    entry(structure, glass, ink)
    advert(root, root, ink)
    seats(interior, anchors, ink)
    merge_parts(structure, "Кузов и площадка")
    merge_parts(interior, "Салон — восемь пассажирских мест и водитель")
    for side in (-1, 1):
        for index, axle in enumerate(AXLES):
            name = "Wheel_" + ("L" if side < 0 else "R") + ("F" if index == 1 else "R")
            wheel(root, ink, side, axle, name)
            assembly = bpy.data.objects[name]
            assembly.location.x = side * 1.057
            assembly.location.z = 0.4025
            assembly.scale = (1.40, 1.393, 1.393)
    bpy.context.scene.unit_settings.system = 'METRIC'
    bpy.context.preferences.filepaths.save_version = 0
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                view = area.spaces.active
                view.shading.type = 'MATERIAL'
                view.region_3d.view_location = (0, 0, 1.22)
                view.region_3d.view_distance = 9.6
                view.region_3d.view_rotation = Euler((math.radians(70), 0, math.radians(-139))).to_quaternion()

    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.wm.save_as_mainfile(filepath=str(ART / "minibus.blend"), compress=True)
    for child in root.children_recursive:
        child.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(GAME / "minibus.glb"), export_format="GLB",
                             use_selection=True, export_animations=False, export_materials="EXPORT")


if __name__ == "__main__":
    build()
