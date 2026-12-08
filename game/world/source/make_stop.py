"""Build the Sadovaya bus shelter in Blender and export its GLB.

Run Blender 4.5 in background with --python pointing to this file.
Outputs are written inside game/world.
"""
from pathlib import Path
from mathutils import Vector

import bpy

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "source" / "stop_sadovaya.blend"
MODEL = ROOT / "models" / "stop_sadovaya.glb"
MATERIALS = {}


def linear_channel(value):
    if value <= 0.04045:
        return value / 12.92
    return ((value + 0.055) / 1.055) ** 2.4


def pigment(name, hex_color, roughness, metallic=0.0):
    srgb = tuple(int(hex_color[i:i + 2], 16) / 255 for i in (0, 2, 4))
    rgba = (*map(linear_channel, srgb), 1)
    material = bpy.data.materials.new(name)
    material.diffuse_color = rgba
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    MATERIALS[name] = material


def coordinates(point):
    """Accept Godot's XYZ and put the corresponding point in Blender."""
    x, y, z = point
    return (x, -z, y)


def finish(mesh, name, paint, bevel):
    mesh.name = name
    mesh.data.materials.append(MATERIALS[paint])
    if bevel:
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        modifier = mesh.modifiers.new("Production bevel", "BEVEL")
        modifier.width = bevel
        modifier.segments = 1
    return mesh


def box(name, at, size, paint, bevel=0.004):
    bpy.ops.mesh.primitive_cube_add(size=1, location=coordinates(at))
    mesh = bpy.context.object
    mesh.scale = (size[0], size[2], size[1])
    return finish(mesh, name, paint, bevel)


def bar(name, p1, p2, diameter, paint):
    v1 = Vector(coordinates(p1))
    v2 = Vector(coordinates(p2))
    axis = v2 - v1
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=8, radius=diameter / 2.0, depth=axis.length, location=(v1 + v2) / 2.0
    )
    mesh = bpy.context.object
    mesh.rotation_euler = axis.to_track_quat("Z", "Y").to_euler()
    return finish(mesh, name, paint, 0)


def shell():
    # Roll-formed sheet metal with a faceted crown. Roof overhang is
    # conservative near the street and deeper on the waiting side.
    vertices = []
    rings = 9
    for ix in range(rings):
        x = -0.87 + ix * 1.74 / (rings - 1)
        top = 2.40 + 0.26 * (1 - (x / 0.87) ** 2)
        for y in (top, top - 0.057):
            for z in (-1.56, 1.56):
                vertices.append(coordinates((x, y, z)))
    faces = []
    for index in range(rings - 1):
        a = index * 4
        b = a + 4
        faces.extend(
            [
                (a, b, b + 1, a + 1),
                (a + 2, a + 3, b + 3, b + 2),
                (a, a + 2, b + 2, b),
                (a + 1, b + 1, b + 3, a + 3),
            ]
        )
    faces.extend([(0, 1, 3, 2), (32, 34, 35, 33)])
    data = bpy.data.meshes.new("Folded roof")
    data.from_pydata(vertices, [], faces)
    data.update()
    roof = bpy.data.objects.new("Folded roof", data)
    bpy.context.collection.objects.link(roof)
    roof.data.materials.append(MATERIALS["Painted steel"])
    # Recalculate normals after defining the roof in gameplay coordinates.
    bpy.context.view_layer.objects.active = roof
    bpy.ops.object.select_all(action="DESELECT")
    roof.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    for z in (-1.49, -0.81, 0.0, 0.81, 1.49):
        for index in range(rings - 1):
            xa = -0.86 + 1.72 * index / (rings - 1)
            xb = -0.86 + 1.72 * (index + 1) / (rings - 1)
            ya = 2.41 + 0.26 * (1 - (xa / 0.87) ** 2)
            yb = 2.41 + 0.26 * (1 - (xb / 0.87) ** 2)
            bar("Crimped roof seam", (xa, ya, z), (xb, yb, z), 0.032, "Patinated edges")


def shelter():
    shell()
    for x in (-0.64, 0.63):
        for z in (-1.40, 1.40):
            box("Welded box post", (x, 1.22, z), (0.066, 2.44, 0.067), "Patinated edges")
            box("Foot plate", (x, 0.034, z), (0.19, 0.065, 0.19), "Steel")
    for z in (-0.43, 0.43):
        box("Rear pane", (0.643, 1.56, z), (0.043, 1.13, 0.82), "Opaque green glass")
        box("Rear pane reflection", (0.618, 1.72, z), (0.003, 0.032, 0.77), "Reflected sky", 0)
    for z in (-1.32, -0.45, 0.43, 1.31):
        box("Pane mullion", (0.625, 1.56, z), (0.078, 1.22, 0.073), "Steel")
    for y in (0.946, 2.17):
        box("Pane rail", (0.631, y, 0), (0.079, 0.068, 2.78), "Steel")
    for z in (-0.82, 0.82):
        box("Bench trestle", (0.14, 0.24, z), (0.55, 0.48, 0.12), "Steel")
    for x in (-0.095, 0.052, 0.20, 0.347):
        box("Knotty bench slat", (x, 0.51, 0), (0.123, 0.072, 2.48), "Oiled wood")
    box("Enamel plaque", (0.02, 2.145, 1.44), (1.22, 0.31, 0.108), "Enamel red")
    for x in (-0.53, 0.57):
        for y in (2.045, 2.245):
            box("Fastener", (x, y, 1.499), (0.037, 0.037, 0.018), "Reflected sky")
    box("Route notice frame", (0.606, 1.57, 1.035), (0.061, 0.99, 0.43), "Steel")
    box("Route notice", (0.566, 1.57, 1.035), (0.026, 0.87, 0.342), "Cream enamel")
    for index in range(12):
        box("Schedule ruled line", (0.551, 1.28 + index * 0.051, 1.06), (0.007, 0.013, 0.16), "Oiled wood", 0)
    box("Electric conduit", (0.6, 2.316, 0), (0.042, 0.042, 2.31), "Steel")
    box("Overhead lamp housing", (-0.08, 2.49, 0), (0.42, 0.15, 0.21), "Steel")
    box("Overhead diffuser", (-0.08, 2.413, 0), (0.32, 0.036, 0.154), "Cream enamel")


def merge_export_meshes():
    # Retain editable component objects in the .blend.
    # The GLB has a single indexed primitive per material.
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    merged = bpy.context.object
    merged.name = "Sadovaya shelter"
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"
    pigment("Painted steel", "626d67", 0.88, 0.1)
    pigment("Patinated edges", "66786d", 0.77, 0.13)
    pigment("Steel", "454a46", 0.87, 0.15)
    pigment("Opaque green glass", "74827d", 0.42)
    pigment("Reflected sky", "9ba9a2", 0.64)
    pigment("Oiled wood", "805841", 0.93)
    pigment("Enamel red", "873e39", 0.79)
    pigment("Cream enamel", "d2bea1", 0.83)
    shelter()
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE))
    merge_export_meshes()
    bpy.ops.export_scene.gltf(filepath=str(MODEL), export_format="GLB", export_apply=True)


if __name__ == "__main__":
    main()
