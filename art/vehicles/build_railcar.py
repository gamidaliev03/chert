"""Rebuild the original electric railcar for the Brod–Zavodskoe line."""
import math
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
ART = Path(__file__).resolve().parent
sys.path.insert(0, str(ART))
from build_sedan import detail, material, merge_parts, wire

GAME = ART.parent.parent / "game" / "vehicles"


def anchor(name, parent=None, location=(0.0, 0.0, 0.0)):
    item = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(item)
    item.parent = parent
    item.location = location
    return item


def wheel(parent, name, location, radius, width, shade):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=12, radius=radius, depth=width, location=location,
        rotation=(0.0, math.pi / 2.0, 0.0),
    )
    mesh = bpy.context.object
    mesh.name = name
    mesh.parent = parent
    mesh.data.materials.append(shade)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    GAME.mkdir(parents=True, exist_ok=True)
    root = anchor("ElectricRailcar")
    coach = anchor("Состав", root)
    paint = material("Зелёная эмаль", "53715C", 0.83)
    deep = material("Нижний зелёный пояс", "324B3E", 0.82)
    cream = material("Светлая полоса", "DCCFA8", 0.79)
    grey = material("Окрашенная сталь", "9C9C88", 0.85)
    steel = material("Сталь тележек", "484D4A", 0.75, 0.18)
    rim = material("Бандажи колёс", "828C88", 0.56, 0.22)
    soot = material("Чёрная резина", "252B29", 0.93)
    glass = material("Холодное стекло", "46616B", 0.27)
    glint = material("Отражение в стекле", "7C9A9D", 0.40)
    red = material("Сигнальный красный", "9E4339", 0.63)
    lamp = material("Головные огни", "E6DAB3", 0.33, glow=0.65)
    stop = material("Сигнальные огни", "B84231", 0.42, glow=0.29)

    detail(coach, "Кузов", (0, 0, 1.94), (2.85, 14.76, 2.56), paint, 0.19)
    detail(coach, "Рама", (0, 0, 0.73), (2.66, 14.45, 0.32), deep, 0.068)
    detail(coach, "Скат крыши", (0, 0, 3.32), (2.81, 14.38, 0.42), grey, 0.18)
    detail(coach, "Ребро крыши", (0, 0, 3.52), (1.40, 12.96, 0.16), grey, 0.065)
    for side in [-1, 1]:
        detail(coach, "Светлый пояс", (side * 1.425, 0.00, 1.69), (0.038, 14.29, 0.17), cream, 0.011)
        detail(coach, "Верхний поручень", (side * 1.4, 0.00, 3.02), (0.062, 14.32, 0.08), cream, 0.018)
        for y in [-3.95, -2.59, -1.27, 0.05, 1.37, 2.69, 4.01]:
            detail(coach, "Оконная рама", (side * 1.43, y, 2.39), (0.038, 1.14, 0.83), soot, 0.035)
            detail(coach, "Стекло", (side * 1.454, y, 2.39), (0.019, 1.02, 0.72), glass, 0.028)
            detail(coach, "Блик", (side * 1.466, y + 0.03, 2.61), (0.008, 0.79, 0.056), glint, 0.003)
        for y in [-5.33, 5.34]:
            detail(coach, "Рамка тамбура", (side * 1.427, y, 1.94), (0.081, 1.42, 2.20), soot, 0.027)
            for offset in [-0.309, 0.309]:
                detail(coach, "Створка двери", (side * 1.473, y + offset, 1.94), (0.065, 0.595, 2.06), deep, 0.025)
                detail(coach, "Окно створки", (side * 1.509, y + offset, 2.32), (0.018, 0.414, 0.63), glass, 0.020)
            detail(coach, "Подножка", (side * 1.335, y, 0.67), (0.59, 1.44, 0.15), steel, 0.033)
        for y in [-6.61, 6.59]:
            detail(coach, "Рамка бокового окна кабины", (side * 1.43, y, 2.52), (0.046, 0.69, 0.71), soot, 0.031)
            detail(coach, "Окно кабины сбоку", (side * 1.456, y, 2.53), (0.018, 0.59, 0.59), glass, 0.020)

    for direction in [-1, 1]:
        length = direction * 7.31
        detail(coach, "Маска кабины", (0, length, 1.99), (2.66, 0.41, 2.36), paint, 0.14)
        detail(coach, "Сигнальная полоса", (0, direction * 7.535, 1.48), (2.47, 0.064, 0.33), red, 0.025)
        detail(coach, "Брус сцепки", (0, direction * 7.61, 0.7), (1.37, 0.48, 0.23), steel, 0.048)
        detail(coach, "Головной прожектор", (0, direction * 7.551, 3.02), (0.41, 0.09, 0.22), lamp, 0.060)
        for x in [-0.65, 0.65]:
            detail(coach, "Рамка лобового стекла", (x, direction * 7.53, 2.47), (1.08, 0.077, 0.76), soot, 0.077)
            detail(coach, "Лобовое стекло", (x, direction * 7.577, 2.47), (0.91, 0.025, 0.61), glass, 0.052)
            detail(coach, "Буферный фонарь", (x * 1.52, direction * 7.588, 1.29), (0.34, 0.09, 0.24), lamp, 0.048)
        for x in [-1.186, 1.186]:
            detail(coach, "Хвостовой огонь", (x, direction * 7.587, 1.62), (0.15, 0.09, 0.15), stop, 0.042)

    for y in [-4.78, 4.78]:
        detail(coach, "Рама тележки", (0, y, 0.64), (1.96, 2.47, 0.27), steel, 0.040)
        for axle in [y - 0.79, y + 0.79]:
            wheel(coach, "Ось", (0, axle, 0.376), 0.132, 1.62, steel)
            for side in [-1, 1]:
                wheel(coach, "Колесо", (side * 0.708, axle, 0.376), 0.376, 0.162, steel)
                wheel(coach, "Обод", (side * 0.793, axle, 0.376), 0.306, 0.035, rim)

    detail(coach, "Контейнер тягового оборудования", (0, -0.77, 3.60), (1.36, 2.58, 0.24), deep, 0.052)
    for x in [-0.49, 0.49]:
        wire(coach, "Складывающаяся рама токоприёмника",
             [(x, -1.59, 3.73), (x, -0.44, 4.55), (x, -1.18, 5.13),
              (x, -2.28, 4.58), (x, -1.59, 3.73)], 0.052, red)
        detail(coach, "Изолятор", (x, -1.59, 3.72), (0.25, 0.31, 0.22), cream, 0.042)
    wire(coach, "Токосъёмная лыжа", [(-0.94, -1.18, 5.14), (0.94, -1.18, 5.14)], 0.06, steel)
    for y in [0.71, 1.81]:
        detail(coach, "Решётка вентиляции", (0, y, 3.63), (1.43, 0.47, 0.15), steel, 0.030)

    merge_parts(coach, "Электричка — кузов и ходовая")
    anchor("TrainSeat", root, (-0.64, -0.41, 1.30))
    bpy.ops.wm.save_as_mainfile(filepath=str(ART / "railcar.blend"))
    bpy.ops.export_scene.gltf(filepath=str(GAME / "railcar.glb"), export_format="GLB",
                              export_extras=True, export_yup=True)


if __name__ == "__main__":
    build()
