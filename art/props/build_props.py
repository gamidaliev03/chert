"""Build the editable reference props and Godot glTF exports in Blender 4.5."""
import math
import random
import struct
import zlib
from pathlib import Path

import bpy
from mathutils import Vector


ART = Path(__file__).resolve().parent
OUTPUT = ART.parent.parent / "game" / "props"
TILE = 128
SIZE = 512
INK = {}


def transfer(value):
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def material(name, hex_rgb, rough=0.75, metal=0.0, texture=None, glow=0.0):
    rgb = tuple(transfer(int(hex_rgb[i:i + 2], 16) / 255) for i in (0, 2, 4))
    source = bpy.data.materials.new(name)
    source.diffuse_color = (*rgb, 1)
    source.use_nodes = True
    nodes = source.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Metallic"].default_value = metal
    if texture:
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = texture
        tex.extension = 'EXTEND'
        tex.location = (-330, 160)
        source.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
        if glow:
            source.node_tree.links.new(tex.outputs["Color"], shader.inputs["Emission Color"])
    elif glow:
        shader.inputs["Emission Color"].default_value = (*rgb, 1)
    shader.inputs["Emission Strength"].default_value = glow
    return source


def rect_ink(x, y, a, b, c, d):
    return a <= x <= c and b <= y <= d


def make_atlas():
    rng = random.Random(1260)
    scuffs = [(rng.random(), rng.random(), rng.uniform(0.012, 0.14), rng.uniform(0.2, 3.0))
              for i in range(27)]
    starts = [0.16, 0.22, 0.27, 0.32, 0.45, 0.50, 0.55, 0.61, 0.69, 0.76]
    scan_lines = []
    for row in range(SIZE):
        scan = bytearray((0,))
        for col in range(SIZE):
            tile = (row // TILE) * 4 + col // TILE
            x, y = (col % TILE) / (TILE - 1), (row % TILE) / (TILE - 1)
            noise = rng.uniform(-4.0, 5.0)
            if tile == 0:
                color = (104, 50, 55)
                depth = max(abs(x - 0.5), abs(y - 0.5))
                noise += math.sin(x * 150 + math.cos(y * 88.0)) * 3.0
                if 0.448 < depth < 0.463 and (int(min(x, y) * 79) + int(max(x, y) * 57)) % 3 < 2:
                    color = (141, 96, 70)
                if depth > 0.475:
                    color = (120, 72, 55)
                for sx, sy, length, slope in scuffs:
                    dx, dy = x - sx, y - sy
                    if 0 < dx < length and abs(dy - dx * slope) < 0.0027:
                        noise += 22 - dx * 86
            elif tile == 1:
                color = (225, 209, 170)
                noise += abs(math.sin(y * 31 + math.sin(x * 8.0) * 0.14)) * 6
                if any(abs(y - q) < 0.007 for q in (0.27, 0.63, 0.83)):
                    noise -= 19
                if rect_ink(x, y, 0.29, 0.078, 0.71, 0.108) and int(x * 59) % 5:
                    color = (82, 73, 62)
                for line, position in enumerate(starts):
                    if (abs(y - position) < 0.005 and
                            (0.12 < x < 0.57 - 0.025 * (line % 3) or 0.72 < x < 0.88)):
                        if int(x * 133) % 6 != 1:
                            color = (102, 90, 73)
                if rect_ink(x, y, 0.24, 0.855, 0.76, 0.916) and int(x * 85) % 4 > 0:
                    color = (84, 73, 62)
            elif tile == 2:
                color = (35, 49, 58)
                noise *= 0.25
                if ((x - 0.5) * 1.8) ** 2 + (y - 0.37) ** 2 < 0.193 ** 2:
                    color = (66, 82, 92)
                if (((x - 0.5) * 1.88) ** 2 + (y - 0.347) ** 2 < 0.049 ** 2 or
                        (((x - 0.5) * 1.8) ** 2 + (y - 0.427) ** 2 < 0.064 ** 2 and y < 0.463)):
                    color = (146, 157, 158)
                for button, b_color in ((0.28, (74, 146, 83)), (0.72, (176, 64, 60))):
                    bx = (x - button) * 1.88
                    by = y - 0.752
                    if bx * bx + by * by < 0.116 ** 2:
                        color = b_color
                        bend = -by if button > 0.5 else by
                        if abs(math.hypot(bx, bend + 0.061) - 0.071) < 0.011 and bend > -0.018:
                            color = (236, 222, 202)
                        if 0.045 < abs(bx) < 0.071 and -0.025 < bend < 0.016:
                            color = (236, 222, 202)
                if abs(y - (0.84 - x * 0.53)) < 0.0018:
                    noise += 19
            elif tile == 3:
                color = (55, 75, 68)
                edge = min(x, y, 1 - x, 1 - y)
                if edge < 0.075 and (math.sin(x * 71 + y * 73) + math.cos(x * 28 - y * 43)) > 1.4:
                    color = (137, 113, 85)
            elif tile == 4:
                color = (194, 132, 48)
                if 0.34 < y < 0.69 and (int(x * 14) + int((y - 0.34) * 5.9)) % 2 == 0:
                    color = (65, 62, 46)
                if (y < 0.05 or y > 0.94) and math.sin(x * 110 + y * 79) > 0.76:
                    color = (140, 112, 77)
            else:
                color = (93, 84, 66)
                noise = 0.0
            scan.extend(max(0, min(255, round(channel + noise))) for channel in color)
        scan_lines.append(scan)
    path = ART / "prop_atlas.png"

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))

    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">2I5B", SIZE, SIZE, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(b"".join(scan_lines), level=9)) + chunk(b"IEND", b""))
    image = bpy.data.images.load(str(path))
    image.pack()
    return image


def empty(name, parent=None):
    node = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(node)
    node.parent = parent
    node.empty_display_size = 0.015
    return node


def mesh(parent, name, points, faces, material_names, inks=None, tile=None, projected=None):
    stock = bpy.data.meshes.new(name)
    stock.from_pydata(points, [], faces)
    stock.update()
    for name_of_ink in material_names:
        stock.materials.append(INK[name_of_ink])
    if tile is not None:
        uv = stock.uv_layers.new(name="Атлас")
    for index, face in enumerate(stock.polygons):
        if inks:
            face.material_index = inks[index]
        if tile is None:
            continue
        project = projected[index] if isinstance(projected, list) else projected
        if project is None:
            project = ((0.12, 0.13), (0.88, 0.13), (0.88, 0.86), (0.12, 0.86))
        for j, slot in enumerate(face.loop_indices):
            u, v = project[j % len(project)]
            uv.data[slot].uv = (
                (tile % 4 + 0.025 + u * 0.95) / 4,
                1 - (tile // 4 + 0.025 + v * 0.95) / 4,
            )
    obj = bpy.data.objects.new(name, stock)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    return obj


def bevel_outline(width, length, cut):
    half_w, half_l = width * 0.5, length * 0.5
    return [(-half_w + cut, -half_l), (half_w - cut, -half_l), (half_w, -half_l + cut),
            (half_w, half_l - cut), (half_w - cut, half_l), (-half_w + cut, half_l),
            (-half_w, half_l - cut), (-half_w, -half_l + cut)]


def panel(parent, name, outline, at, levels, inks, tile=None):
    x, y, z = at
    points = [(x + px * scale, y + py * scale, z + thickness) for thickness, scale in levels for px, py in outline]
    n = len(outline)
    faces = [tuple(reversed(range(n)))]
    uvs = [None]
    for ring in range(len(levels) - 1):
        for i in range(n):
            a = i + ring * n
            b = (i + 1) % n + ring * n
            faces.append((a, b, b + n, a + n))
            uvs.append(None)
    faces.append(tuple(range(len(points) - n, len(points))))
    xs, ys = [px for px, _py in outline], [py for _px, py in outline]
    uvs.append([((px - min(xs)) / (max(xs) - min(xs)), 1.0 - (py - min(ys)) / (max(ys) - min(ys)))
                for px, py in outline])
    return mesh(parent, name, points, faces, inks,
                [min(1, len(inks) - 1)] + [min(1, len(inks) - 1)] * (len(faces) - 2) + [0],
                tile, uvs)


def ring(parent, name, at, radius, tube, ink, segments=17, sides=5, split=0.0, flatten=1.0):
    x, y, z = at
    points = []
    for i in range(segments + 1):
        a = split * 0.5 + (math.tau - split) * i / segments
        for j in range(sides):
            b = math.tau * j / sides
            contour = radius + tube * math.cos(b)
            points.append((x + contour * math.cos(a), y + flatten * contour * math.sin(a),
                           z + tube * math.sin(b) + i * split * 0.0009))
    faces = [(i * sides + j, (i + 1) * sides + j,
              (i + 1) * sides + (j + 1) % sides, i * sides + (j + 1) % sides)
             for i in range(segments) for j in range(sides)]
    if split:
        faces += [tuple(reversed(range(sides))), tuple(range(len(points) - sides, len(points)))]
    return mesh(parent, name, points, faces, [ink])


def bill(parent):
    points = []
    # The pull edge has small tears, and the paper's long axis follows -Y in Blender.
    for y, angle in ((-0.123, 0.004), (-0.107, 0.006), (-0.083, 0.009), (-0.062, 0.007),
                     (-0.034, 0.0045), (-0.011, 0.006), (0.004, 0.003), (0.009, 0.002)):
        for j in range(6):
            x = -0.0345 + j * 0.0138
            rip = 0.0022 * (j % 2) if y < -0.12 else 0
            points.append((x + 0.0015 * math.sin((x + y) * 43), y + rip,
                           angle + 0.0013 * math.sin(j * 1.23) * math.cos(y * 32)))
    faces = [(i, i + 1, i + 7, i + 6) for i in range(len(points) - 6) if i % 6 != 5]
    uv = [tuple(((points[j][0] + 0.036) / 0.072, (0.009 - points[j][1]) / 0.132) for j in face)
          for face in faces]
    return mesh(parent, "Бумага", points, faces, ["paper"], tile=1, projected=uv)


def folder():
    root = empty("CheckFolder")
    profile = bevel_outline(0.109, 0.19, 0.007)
    panel(root, "Основание", profile, (0, 0, 0),
          [(0, 0.97), (0.0025, 1.0), (0.0064, 0.987)], ["leather", "binding"], tile=0)
    panel(root, "Внутренняя подкладка", bevel_outline(0.103, 0.181, 0.007), (0, 0, 0.0065),
          [(0, 0.98), (0.0014, 1)], ["lining"])
    retaining = [(0.027, -0.077, 0.0098), (0.052, -0.079, 0.0115),
                 (0.052, -0.031, 0.0115), (0.039, -0.043, 0.0113)]
    mesh(root, "Уголок под чек", retaining, [(0, 1, 2, 3)], ["binding"])
    retaining = [(0.025, 0.081, 0.0098), (0.049, 0.021, 0.0115),
                 (0.052, 0.033, 0.0115), (0.052, 0.086, 0.0113)]
    mesh(root, "Верхний уголок", retaining, [(0, 1, 2, 3)], ["binding"])
    cover = empty("Cover", root)
    cover.location = (-0.053, 0, 0.009)
    cover.rotation_euler.y = -0.405
    panel(cover, "Крышка", profile, (0.053, 0, 0),
          [(0, 0.97), (0.0020, 1.0), (0.0050, 0.982)], ["leather", "binding"], tile=0)
    receipt = empty("Receipt", root)
    receipt.location = (0.011, 0.009, 0.007)
    receipt.rotation_euler.z = 0.035
    bill(receipt)
    return root


def phone():
    root = empty("Chertophone")
    panel(root, "Сине-зелёный корпус", bevel_outline(0.074, 0.15, 0.009), (0, 0, 0),
          [(0, 0.92), (0.002, 1), (0.012, 1), (0.014, 0.942)], ["case", "case"], tile=3)
    panel(root, "Рамка экрана", bevel_outline(0.069, 0.145, 0.008), (0, 0, 0.0134),
          [(0, 0.98), (0.0016, 1)], ["bezel"])
    glass = empty("Screen", root)
    panel(glass, "Иконки звонка", bevel_outline(0.061, 0.125, 0.007), (0, -0.002, 0.015),
          [(0, 1), (0.0006, 0.99)], ["screen"], tile=2)
    panel(root, "Динамик", bevel_outline(0.016, 0.0017, 0.00045), (0, 0.066, 0.0151),
          [(0, 1), (0.0003, 0.98)], ["hole"])
    panel(root, "Камера", bevel_outline(0.003, 0.003, 0.0007), (0.013, 0.0668, 0.0151),
          [(0, 1), (0.00035, 0.98)], ["hole"])
    for width, y in ((0.011, 0.029), (0.015, 0.005)):
        panel(root, "Клавиша", bevel_outline(0.0016, width, 0.00065), (0.0355, y, 0.006),
              [(0, 1), (0.0035, 0.91)], ["button"])
    return root


def key_bow(parent, name, at, xs, ys, colors, height=0.004, hole_size=0.0047):
    points = []
    n = 10
    for ring_index in range(4):
        z = height if ring_index in (0, 1) else 0.0
        for j in range(n):
            a = math.tau * j / n
            c, s = math.cos(a), math.sin(a)
            if ring_index in (1, 2):
                x, y = c * hole_size, s * hole_size
            else:
                x = math.copysign(abs(c) ** 0.68, c) * xs
                y = math.copysign(abs(s) ** 0.68, s) * ys - 0.004
            points.append((at[0] + x, at[1] + y, at[2] + z))
    faces = [(r * n + i, r * n + ((i + 1) % n), ((r + 1) % 4) * n + ((i + 1) % n), ((r + 1) % 4) * n + i)
             for r in range(4) for i in range(n)]
    return mesh(parent, name, points, faces, colors, [0] * n + [1] * (3 * n))


def keys():
    root = empty("SanyaKeys")
    ring(root, "Кольцо", (0, 0.012, 0.0080), 0.016, 0.0015, "silver", segments=13, sides=4, split=0.15)
    shapes = [
        ("CarKey", -0.011, -0.001, -0.22, 0.0118, 0.0134, 0.0064, ["rubber", "rubber_edge"], "silver",
         [(-0.005, -0.007), (0.004, -0.007), (0.004, -0.024), (0.005, -0.027),
          (0.004, -0.032), (0.006, -0.036), (0.004, -0.040), (0.004, -0.052),
          (0.002, -0.057), (-0.003, -0.055), (-0.005, -0.048)]),
        ("HouseKey", 0.011, -0.002, 0.24, 0.0092, 0.0093, 0.0048, ["brass", "brass_shadow"], "brass",
         [(-0.004, -0.007), (0.005, -0.008), (0.005, -0.019), (0.006, -0.021),
          (0.004, -0.025), (0.006, -0.028), (0.003, -0.033), (0.005, -0.036),
          (0.005, -0.042), (0.002, -0.050), (-0.003, -0.049), (-0.004, -0.045)]),
    ]
    for label, x, y, angle, bow_x, bow_y, thickness, bow_inks, shaft, points in shapes:
        joint = empty(label, root)
        joint.location = (x, y, 0.003)
        joint.rotation_euler.z = angle
        key_bow(joint, "Головка ключа", (0, 0, 0), bow_x, bow_y, bow_inks, thickness)
        panel(joint, "Нарезка", list(reversed(points)), (0, -0.004, 0.0006),
              [(0, 1), (0.002, 0.98)], [shaft])
        panel(joint, "Продольная насечка", bevel_outline(0.0018, 0.027, 0.00065), (0, -0.036, 0.00265),
              [(0, 1), (0.0006, 0.87)], ["brass_shadow" if shaft == "brass" else "silver_shadow"])
    tag = empty("Tag", root)
    tag.location = (0.024, -0.002, 0.006)
    tag.rotation_euler.z = 0.6
    key_bow(tag, "Красный жетон", (0, 0, 0), 0.009, 0.011, ["red_tag", "tag_edge"], 0.0030, 0.0027)
    return root


def taxi():
    root = empty("TaxiLamp")
    panel(root, "Резиновое основание", bevel_outline(0.32, 0.119, 0.018), (0, 0, 0),
          [(0, 0.966), (0.006, 1), (0.016, 1), (0.022, 0.961)], ["rubber_edge", "rubber"])
    lens = empty("Lens", root)
    outline = bevel_outline(0.293, 0.102, 0.014)
    panel(lens, "Янтарный рассеиватель", outline, (0, 0, 0.020),
          [(0, 1), (0.024, 0.98), (0.056, 0.86), (0.063, 0.75)], ["amber", "amber"])
    for side in (-1, 1):
        p = [(-0.126, side * 0.0545, 0.025), (0.126, side * 0.0545, 0.025),
             (0.102, side * 0.048, 0.079), (-0.102, side * 0.048, 0.079)]
        face = (0, 1, 2, 3) if side < 0 else (3, 2, 1, 0)
        uv = [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)]
        if side > 0:
            uv.reverse()
        mesh(lens, "Шашечки", p, [face], ["checks"], tile=4, projected=[uv])
    return root


def export(root, filename):
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    for child in root.children_recursive:
        child.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / filename), export_format='GLB',
                             use_selection=True, export_animations=False, export_materials='EXPORT')


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    atlas = make_atlas()
    INK.update({
        "leather": material("Бордовая кожа", "673238", texture=atlas),
        "binding": material("Кожаный кант", "432A2D", 0.82),
        "lining": material("Подкладка", "59353A", 0.96),
        "paper": material("Термобумага", "DACAA8", 0.92, texture=atlas),
        "case": material("Пластик с потертостями", "3D524D", 0.74, texture=atlas),
        "bezel": material("Рамка", "252B2D", 0.61),
        "screen": material("Экран вызова", "27353C", 0.29, texture=atlas, glow=0.35),
        "hole": material("Чёрные отверстия", "181C1C"),
        "button": material("Клавиши", "64675B", 0.74),
        "silver": material("Матовый никель", "B0A594", 0.46, 0.38),
        "silver_shadow": material("Насечка на никеле", "716B60", 0.6, 0.23),
        "brass": material("Латунь", "AA8955", 0.43, 0.42),
        "brass_shadow": material("Насечка на латуни", "74603D", 0.6, 0.29),
        "rubber": material("Тёмный пластик", "302D2D", 0.86),
        "rubber_edge": material("Тёмная кромка", "211D1D", 0.92),
        "red_tag": material("Красный брелок", "9C4D43", 0.56),
        "tag_edge": material("Кромка брелока", "743932", 0.80),
        "amber": material("Рассеиватель", "CF902D", 0.47, glow=0.16),
        "checks": material("Шашечки такси", "C68E3A", 0.74, texture=atlas),
    })
    props = [(folder(), "check_folder.glb"), (phone(), "chertophone.glb"), (keys(), "sanya_keys.glb"),
             (taxi(), "taxi_lamp.glb")]
    loose = empty("LooseReceipt")
    bill(loose)
    props.append((loose, "receipt.glb"))
    display = [(-0.225, 0.057, 0), (-0.05, 0.041, 0), (0.031, 0.032, 0),
               (0.079, -0.105, 0), (0.157, 0.047, 0)]
    for (root, output), offset in zip(props, display):
        export(root, output)
        root.location = offset
    atlas.filepath = "//prop_atlas.png"
    bpy.context.scene.unit_settings.system = 'METRIC'
    bpy.context.preferences.filepaths.save_version = 0
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                view = area.spaces.active
                view.shading.type = 'MATERIAL'
                view.region_3d.view_location = (0, 0, 0)
                view.region_3d.view_distance = 0.78
    bpy.ops.wm.save_as_mainfile(filepath=str(ART / "city_props.blend"), compress=True)


if __name__ == "__main__":
    main()
