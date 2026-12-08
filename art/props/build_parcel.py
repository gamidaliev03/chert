"""Build the original grocery parcel in Blender 4.5."""
import math
import random
import struct
import sys
import zlib
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_props import ART, INK, OUTPUT, SIZE, TILE, empty, export, material, mesh


LETTERS = {
    "Д": ["00110", "01010", "01010", "01010", "11011", "10001", "10001"],
    "Л": ["00111", "01001", "01001", "01001", "01001", "10001", "10001"],
    "Я": ["01111", "10001", "10001", "01111", "00101", "01001", "10001"],
    "А": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "В": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
    "К": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
    "И": ["10001", "10011", "10011", "10101", "11001", "11001", "10001"],
}


def letters(text, start, top, scale=3):
    points = set()
    for index, char in enumerate(text):
        offset = start + index * 6 * scale
        for row, pattern in enumerate(LETTERS[char]):
            for column, value in enumerate(pattern):
                if value == "1":
                    for py in range(scale):
                        for px in range(scale):
                            points.add((offset + column * scale + px, top + row * scale + py))
    return points


def atlas():
    rng = random.Random(681)
    print_ink = letters("ДЛЯ", 37, 23) | letters("ЛАВКИ", 20, 53)
    scratches = [(0.093, .13, .085), (.407, .57, .15), (.11, .87, .20), (.61, .81, .18),
                 (.8, .29, .17), (.74, .49, .11), (.53, .15, .14)]
    rows = []
    for row in range(SIZE):
        line = bytearray((0,))
        for column in range(SIZE):
            tile_index = (row // TILE) * 4 + column // TILE
            px, py = column % TILE, row % TILE
            x, y = px / (TILE - 1), py / (TILE - 1)
            grain = rng.uniform(-6, 5)
            if tile_index == 0:
                rgb = (145, 111, 73)
                grain += math.sin(y * 147 + x * 8.1) * 2.2 + math.cos(x * 83 + y * 11) * 1.4
                grain += 4.0 * math.sin(y * math.tau)
                for sx, sy, span in scratches:
                    if 0 < x - sx < span and abs((y - sy) - (x - sx) * 0.28) < .0027:
                        grain += 15
                if min(x, y, 1 - x, 1 - y) < 0.045:
                    grain -= 9
            elif tile_index == 1:
                rgb = (176, 136, 83)
                grain += 3.4 * math.sin(x * 210) + 2.0 * math.sin(y * 53)
                if 0.32 < y < 0.39 or 0.62 < y < 0.65:
                    grain -= 5
                if px % 13 <= 2 and (py % 19) < 7:
                    grain += 7
            elif tile_index == 2:
                rgb = (212, 193, 152)
                grain *= 0.55
                if (px, py) in print_ink:
                    rgb = (58, 67, 64)
                if 14 < px < 114 and py in (13, 91, 93, 100, 111):
                    rgb = (117, 103, 76)
                if 18 < px < 107 and 100 < py < 112 and (px % 7) in (0, 1, 4):
                    rgb = (83, 76, 63)
            else:
                rgb = (111, 82, 54)
                grain = 0.0
            line.extend(max(0, min(255, round(value + grain))) for value in rgb)
        rows.append(line)

    def chunk(tag, content):
        return struct.pack(">I", len(content)) + tag + content + struct.pack(">I", zlib.crc32(tag + content))

    path = ART / "parcel_atlas.png"
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">2I5B", SIZE, SIZE, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(b"".join(rows), 9)) + chunk(b"IEND", b""))
    texture = bpy.data.images.load(str(path))
    texture.pack()
    return texture


def carton(parent):
    # Y is forward in Blender, and the damaged end is the near-right corner.
    outline = [(-0.152, -0.122), (0.129, -0.122), (0.165, -0.098), (0.165, -0.021),
               (0.165, 0.092), (0.143, 0.121), (-0.130, 0.121), (-0.165, 0.095),
               (-0.165, -0.104)]
    levels = [(0, 0.942), (0.008, 1.0), (0.085, 0.998),
              (0.152, 1.002), (0.211, 0.994), (0.222, 0.957)]
    points = []
    for row, (lift, spread) in enumerate(levels):
        for i, (x, y) in enumerate(outline):
            damage = (-0.024 if row == 3 else -0.015 if row == 4 else
                      -0.009 if row == 5 else 0.0) if i in (2, 3) else 0.0
            crumple = -0.01 if row >= 4 and i in (2, 3) else 0.0
            z = lift + math.sin(i * 0.7 + row) * 0.003 if row else 0.0
            points.append((x * spread + damage, y * spread + crumple, z))
    count = len(outline)
    faces = [tuple(reversed(range(count)))]
    uvs = [None]
    types = [1]
    for row in range(len(levels) - 1):
        for i in range(count):
            j = row * count + i
            k = row * count + (i + 1) % count
            faces.append((j, k, k + count, j + count))
            low = 1.0 - levels[row][0] / 0.226
            high = 1.0 - levels[row + 1][0] / 0.226
            uvs.append([(0.002, low), (0.995, low), (0.995, high), (0.002, high)])
            types.append(1 if row == 0 else 0)
    faces.append(tuple(range(len(points) - count, len(points))))
    uvs.append([((x + .165) / .33, (.122 - y) / .244) for x, y in outline])
    types.append(0)
    mesh(parent, "Помятый корпус", points, faces, ["card", "edge"], types, tile=0, projected=uvs)
    strip = [(-.023, -.114, .225), (.032, -.114, .225), (.035, .111, .225), (-.020, .111, .225)]
    letter = [(0, 1), (1, 1), (1, 0), (0, 0)]
    mesh(parent, "Лента на крышке", strip, [(0, 1, 2, 3)], ["tape"], tile=1, projected=[letter])
    for side in (-1, 1):
        strip = [(-.027, side * .1221, .219), (.034, side * .1221, .219),
                 (.037, side * .1231, .169), (-.025, side * .1231, .178)]
        mesh(parent, "Подворот ленты", strip, [(0, 1, 2, 3)], ["tape"], tile=1, projected=[letter])
    side_mark = [(0.168, -0.053, 0.167), (0.168, 0.075, 0.166),
                 (0.168, 0.072, 0.078), (0.168, -0.050, 0.079)]
    mesh(parent, "ДЛЯ ЛАВКИ — бортовая наклейка", side_mark, [(0, 1, 2, 3)], ["label"],
         tile=2, projected=[[(0, 0), (1, 0), (1, 1), (0, 1)]])
    top_mark = [(-.132, .046, .228), (-.039, .043, .228), (-.041, -.033, .228), (-.134, -.030, .228)]
    mesh(parent, "ДЛЯ ЛАВКИ — верхняя наклейка", top_mark, [(0, 1, 2, 3)], ["label"],
         tile=2, projected=[[(0, 0), (1, 0), (1, 1), (0, 1)]])
    creases = [
        [(0.160, -0.068, .098), (0.148, -0.032, .132), (0.147, -0.028, .139), (0.161, -.068, .104)],
        [(-.151, -.122, .082), (-.114, -.1224, .147), (-.107, -.1224, .154), (-.147, -.122, .088)],
        [(-.158, -.123, .12), (-.074, -.1227, .108), (-.067, -.123, .105), (-.158, -.123, .115)],
    ]
    for points in creases:
        mesh(parent, "Продавленная складка", points, [(0, 1, 2, 3)], ["dent"])


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    image = atlas()
    INK.update({
        "card": material("Мятый картон", "947349", 0.91, texture=image),
        "edge": material("Нижняя кромка", "775638", 0.97),
        "dent": material("Тёмная складка", "6D5036", 0.98),
        "tape": material("Крафтовая лента", "AA7E47", 0.81, texture=image),
        "label": material("Этикетка «ДЛЯ ЛАВКИ»", "C9B690", 0.95, texture=image),
    })
    root = empty("Parcel")
    root["marking"] = "ДЛЯ ЛАВКИ"
    carton(root)
    export(root, "parcel.glb")
    image.filepath = "//parcel_atlas.png"
    bpy.context.scene.unit_settings.system = 'METRIC'
    bpy.context.preferences.filepaths.save_version = 0
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                view = area.spaces.active
                view.shading.type = 'MATERIAL'
                view.region_3d.view_location = (0, 0, 0.1)
                view.region_3d.view_distance = 0.66
    bpy.ops.wm.save_as_mainfile(filepath=str(ART / "parcel.blend"), compress=True)


if __name__ == "__main__":
    main()
