"""Builds the factory models (forklift, pallet rack, one base model per
machine sector) from simple parts and exports them as .glb into
assets/models/. Run headless:

    blender --background --factory-startup --python tools/blender/build_factory_models.py -- [name ...]

Without names every model is built. Style: calm, clean low-poly industrial
look from the concept (muted greys, steel blue, small accent colours, soft
bevels, no outlines). Units are metres, Blender Z up; the glTF exporter
turns that into Godot's Y up. Machines face +X (output side), the forklift's
forks point to -Y in Blender (= +Z in Godot, the direction it drives).
The game scales every model to its footprint (ModelCatalog), so sizes here
only need the right proportions.
"""

import math
import os
import sys

import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models")

# ---------------------------------------------------------------- palette
COL = {
    "steel": "#5b636c", "steel_dark": "#3a4048", "steel_light": "#8d969f",
    "white": "#c9ced3", "offwhite": "#b3b9bf", "blue": "#2f6f9e", "blue_dark": "#24506f",
    "orange": "#d9822b", "yellow": "#d9b13a", "black": "#25282c", "rubber": "#1d1f22",
    "glow": "#f08a2e", "glass": "#2b3b48", "green": "#4f7a52", "beige": "#a89878",
    "wood": "#8a6a48", "stainless": "#a9b2ba", "red": "#b5483d", "teal": "#3f8f8a",
    "screen": "#4fb3c9",
}
_mats = {}


def hex_rgba(h):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    lin = lambda c: c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (lin(r), lin(g), lin(b), 1.0)


def mat(name):
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new("M_" + name)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = hex_rgba(COL[name])
    metal = name in ("steel", "steel_dark", "steel_light", "stainless")
    p.inputs["Metallic"].default_value = 0.55 if metal else 0.05
    p.inputs["Roughness"].default_value = 0.45 if metal else 0.7
    if name in ("glow", "screen"):
        p.inputs["Emission Color"].default_value = hex_rgba(COL[name])
        p.inputs["Emission Strength"].default_value = 2.0
    _mats[name] = m
    return m


# ---------------------------------------------------------------- parts
def _finish(obj, color, bevel):
    obj.data.materials.append(mat(color))
    if bevel > 0:
        b = obj.modifiers.new("Bevel", "BEVEL")
        b.width = bevel
        b.segments = 2
        b.limit_method = "ANGLE"
    bpy.ops.object.shade_smooth()
    obj.data.use_auto_smooth = True
    obj.data.auto_smooth_angle = math.radians(35)
    return obj


def box(size, pos, color, bevel=0.04, rot=(0, 0, 0)):
    """Box of size (x, y, z) whose base centre sits at pos."""
    x, y, z = size
    bpy.ops.mesh.primitive_cube_add(size=1, location=(pos[0], pos[1], pos[2] + z / 2), rotation=rot)
    o = bpy.context.active_object
    o.scale = (x, y, z)
    bpy.ops.object.transform_apply(scale=True)
    return _finish(o, color, min(bevel, min(size) * 0.3))


def cyl(radius, height, pos, color, axis="Z", verts=20, bevel=0.03):
    """Cylinder; along Z its base sits at pos, along X/Y it is centred on pos."""
    rot = {"Z": (0, 0, 0), "X": (0, math.pi / 2, 0), "Y": (math.pi / 2, 0, 0)}[axis]
    loc = (pos[0], pos[1], pos[2] + height / 2) if axis == "Z" else pos
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=height, location=loc, rotation=rot)
    return _finish(bpy.context.active_object, color, min(bevel, radius * 0.3))


def sphere(radius, pos, color):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=radius, location=pos)
    return _finish(bpy.context.active_object, color, 0)


def pipe_run(points, radius, color):
    """Straight pipe pieces between consecutive points, with round joints."""
    for a, b in zip(points, points[1:]):
        d = [b[i] - a[i] for i in range(3)]
        length = math.sqrt(sum(v * v for v in d))
        mid = [(a[i] + b[i]) / 2 for i in range(3)]
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=radius, depth=length, location=mid)
        o = bpy.context.active_object
        o.rotation_mode = "QUATERNION"
        from mathutils import Vector
        o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(Vector(d).normalized())
        _finish(o, color, 0)
    for p in points[1:-1]:
        sphere(radius * 1.15, p, color)


def base_plate(w, d, color="steel_dark", h=0.18):
    return box((w, d, h), (0, 0, 0), color, bevel=0.05)


def hazard_strip(w, d, z):
    box((w, 0.08, 0.04), (0, -d / 2 + 0.04, z), "yellow", bevel=0.01)
    box((w, 0.08, 0.04), (0, d / 2 - 0.04, z), "yellow", bevel=0.01)


def control_panel(pos, facing_x=True):
    box((0.35, 0.5, 1.1), pos, "offwhite", bevel=0.03)
    off = (0.18, 0, 0.85) if facing_x else (0, -0.26, 0.85)
    box((0.04 if facing_x else 0.3, 0.3 if facing_x else 0.04, 0.22),
        (pos[0] + off[0], pos[1] + off[1], pos[2] + off[2]), "screen", bevel=0.005)


def robot_arm(pos, yaw=0.0, color="orange"):
    x, y, z = pos
    cyl(0.32, 0.25, (x, y, z), "steel_dark")
    cyl(0.22, 0.45, (x, y, z + 0.25), color)
    c, s = math.cos(yaw), math.sin(yaw)
    p1 = (x, y, z + 0.7)
    p2 = (x + 0.6 * c, y + 0.6 * s, z + 1.6)
    p3 = (x + 1.3 * c, y + 1.3 * s, z + 1.25)
    p4 = (x + 1.45 * c, y + 1.45 * s, z + 0.9)
    pipe_run([p1, p2], 0.14, color)
    pipe_run([p2, p3], 0.11, color)
    pipe_run([p3, p4], 0.06, "steel_dark")
    for p in (p1, p2, p3):
        sphere(0.17, p, "steel_dark")


def conveyor(length, pos, width=0.9, along_x=True):
    x, y, z = pos
    if along_x:
        box((length, width, 0.12), (x, y, z + 0.55), "black", bevel=0.02)
        box((length, 0.08, 0.2), (x, y - width / 2, z + 0.5), "steel", bevel=0.01)
        box((length, 0.08, 0.2), (x, y + width / 2, z + 0.5), "steel", bevel=0.01)
        for i in range(int(length // 1.2) + 1):
            lx = x - length / 2 + 0.2 + i * 1.2
            for sy in (-1, 1):
                box((0.08, 0.08, 0.5), (lx, y + sy * width / 2, z), "steel_dark", bevel=0.01)
    else:
        box((width, length, 0.12), (x, y, z + 0.55), "black", bevel=0.02)


# ---------------------------------------------------------------- models
def forklift():
    # chassis (forks point to -Y)
    box((1.1, 1.6, 0.55), (0, 0.15, 0.18), "orange", bevel=0.08)
    box((1.05, 0.5, 0.55), (0, 0.85, 0.25), "black", bevel=0.06)      # counterweight
    box((0.6, 0.55, 0.12), (0, 0.15, 0.73), "rubber", bevel=0.03)       # seat base
    box((0.5, 0.15, 0.5), (0, 0.38, 0.85), "rubber", bevel=0.04)        # backrest
    for sx in (-1, 1):                                                   # overhead guard
        box((0.07, 0.07, 1.35), (sx * 0.48, -0.3, 0.73), "black", bevel=0.01)
        box((0.07, 0.07, 1.35), (sx * 0.48, 0.6, 0.73), "black", bevel=0.01)
    box((1.05, 1.0, 0.06), (0, 0.15, 2.08), "black", bevel=0.02)
    for sx in (-1, 1):                                                   # mast
        box((0.1, 0.12, 2.3), (sx * 0.32, -0.75, 0.1), "steel_dark", bevel=0.02)
    box((0.75, 0.1, 0.12), (0, -0.75, 2.3), "steel_dark", bevel=0.02)
    box((0.8, 0.08, 0.5), (0, -0.85, 0.15), "steel", bevel=0.02)        # carriage
    for sx in (-1, 1):                                                   # forks
        box((0.12, 1.05, 0.06), (sx * 0.25, -1.4, 0.12), "steel_light", bevel=0.01)
    for sx in (-1, 1):                                                   # wheels
        for wy in (-0.45, 0.75):
            cyl(0.26, 0.2, (sx * 0.52, wy, 0.26), "rubber", axis="X", verts=16)
    box((0.08, 0.3, 0.3), (0, -0.35, 0.75), "rubber", bevel=0.02)       # steering column
    cyl(0.16, 0.04, (0, -0.25, 1.02), "rubber", verts=16)


def palettenregal():
    # 1 x 3 cells = 2 m x 6 m, two shelf levels with beams on the long sides
    w, d = 1.9, 5.9
    for sx in (-1, 1):
        for sy in (-1, 0, 1):
            box((0.1, 0.1, 2.7), (sx * w / 2, sy * (d / 2 - 0.05), 0), "blue", bevel=0.01)
    for h in (0.15, 1.3, 2.45):
        for sx in (-1, 1):
            box((0.08, d, 0.12), (sx * w / 2, 0, h), "orange", bevel=0.01)
        for sy in (-1, 0, 1):
            box((w, 0.06, 0.06), (0, sy * (d / 2 - 0.05), h + 0.03), "blue_dark", bevel=0.005)


def sektor_metall():
    # 4 x 4 m: blast furnace style unit, dark steel, chimney, glowing mouth
    base_plate(4.0, 4.0)
    hazard_strip(4.0, 4.0, 0.18)
    cyl(1.15, 3.2, (-0.3, 0, 0.18), "steel", verts=24)
    cyl(1.25, 0.25, (-0.3, 0, 0.9), "steel_dark", verts=24)
    cyl(1.25, 0.25, (-0.3, 0, 2.3), "steel_dark", verts=24)
    cyl(0.8, 0.8, (-0.3, 0, 3.38), "steel_dark", verts=20)
    cyl(0.28, 3.6, (-0.3, 0, 4.1), "steel_dark", verts=16)               # chimney
    cyl(0.33, 0.2, (-0.3, 0, 7.5), "red", verts=16)
    box((0.9, 1.0, 0.8), (0.95, 0, 0.18), "steel_dark", bevel=0.05)      # tapping spout to +X
    box((0.08, 0.6, 0.4), (1.38, 0, 0.35), "glow", bevel=0.01)
    pipe_run([(-1.7, -1.3, 0.3), (-1.7, -1.3, 3.0), (-0.9, -0.8, 3.6)], 0.16, "steel_light")
    pipe_run([(-1.7, 1.3, 0.3), (-1.7, 1.3, 2.6), (-1.1, 0.8, 2.6)], 0.16, "steel_light")
    box((0.7, 0.9, 1.2), (1.4, -1.4, 0.18), "offwhite", bevel=0.04)       # charge hopper
    control_panel((1.55, 1.45, 0.18))


def sektor_chemie():
    # 4 x 4 m: two white tanks, external pipes and valves, light housing
    base_plate(4.0, 4.0, "steel")
    hazard_strip(4.0, 4.0, 0.18)
    cyl(0.75, 3.0, (-0.9, -0.9, 0.18), "white", verts=24)
    sphere(0.75, (-0.9, -0.9, 3.18), "white")
    cyl(0.75, 3.0, (-0.9, 0.9, 0.18), "white", verts=24)
    sphere(0.75, (-0.9, 0.9, 3.18), "white")
    for ty in (-0.9, 0.9):
        cyl(0.8, 0.12, (-0.9, ty, 1.2), "teal", verts=24)
    box((1.6, 2.6, 1.6), (0.9, 0, 0.18), "offwhite", bevel=0.06)          # reactor housing
    box((0.06, 1.2, 0.5), (1.72, 0, 1.0), "glass", bevel=0.01)
    pipe_run([(-0.9, -0.9, 3.9), (-0.9, -0.9, 4.2), (0.6, -0.9, 4.2), (0.6, -0.9, 1.78)], 0.12, "steel_light")
    pipe_run([(-0.9, 0.9, 3.9), (-0.9, 0.9, 4.2), (0.6, 0.9, 4.2), (0.6, 0.9, 1.78)], 0.12, "steel_light")
    pipe_run([(1.7, -1.0, 0.6), (1.95, -1.0, 0.6)], 0.14, "steel_light")
    for vy in (-0.9, 0.9):
        cyl(0.09, 0.25, (0.6, vy, 3.0), "red", axis="X", verts=10)       # valve wheels
    box((0.4, 0.4, 2.6), (1.5, 1.5, 0.18), "steel_dark", bevel=0.03)     # small stack
    cyl(0.12, 0.6, (1.5, 1.5, 2.78), "steel_dark", verts=12)


def sektor_elektronik():
    # 6 x 4 m: clean closed cabinets, dark glass windows, cable tray, screens
    base_plate(6.0, 4.0, "offwhite", h=0.12)
    box((4.6, 2.6, 1.9), (-0.4, 0, 0.12), "white", bevel=0.08)
    box((4.4, 0.05, 0.7), (-0.4, -1.32, 0.9), "glass", bevel=0.01)
    box((4.4, 0.05, 0.7), (-0.4, 1.32, 0.9), "glass", bevel=0.01)
    box((4.8, 2.8, 0.12), (-0.4, 0, 2.02), "steel_light", bevel=0.03)
    for i in range(4):
        box((0.7, 0.7, 0.35), (-2.0 + i * 1.1, 0, 2.14), "offwhite", bevel=0.04)   # filter units
        box((0.5, 0.5, 0.04), (-2.0 + i * 1.1, 0, 2.49), "steel", bevel=0.01)
    box((0.9, 2.0, 0.75), (2.4, 0, 0.12), "offwhite", bevel=0.05)         # output tray
    box((0.8, 1.6, 0.05), (2.4, 0, 0.87), "black", bevel=0.01)
    box((0.35, 0.6, 0.45), (2.15, -1.55, 1.0), "black", bevel=0.02)      # screen arm
    box((0.03, 0.5, 0.33), (2.33, -1.55, 1.06), "screen", bevel=0.005)
    box((0.1, 0.1, 0.9), (2.15, -1.55, 0.12), "steel", bevel=0.01)
    cyl(0.08, 0.3, (-2.7, -1.1, 2.14), "blue", verts=10)                  # status light
    sphere(0.1, (-2.7, -1.1, 2.5), "screen")


def sektor_fahrzeug():
    # 6 x 4 m: conveyor with a car body part, two orange robot arms, fence
    base_plate(6.0, 4.0)
    hazard_strip(6.0, 4.0, 0.18)
    conveyor(5.6, (0, 0, 0.18))
    box((1.8, 0.9, 0.55), (0.3, 0, 0.85), "blue", bevel=0.12)            # car body shell
    box((1.0, 0.8, 0.4), (0.1, 0, 1.4), "blue", bevel=0.12)
    box((0.6, 0.78, 0.32), (0.05, 0, 1.42), "glass", bevel=0.05)
    robot_arm((-0.6, -1.4, 0.18), yaw=math.radians(60))
    robot_arm((1.2, 1.4, 0.18), yaw=math.radians(-120))
    for fx in (-2.9, 2.9):                                                # fence posts
        for fy in (-1.9, 1.9):
            box((0.08, 0.08, 1.3), (fx, fy, 0.18), "yellow", bevel=0.01)
    for fy in (-1.9, 1.9):
        box((5.8, 0.04, 0.9), (0, fy, 0.45), "steel_light", bevel=0.005)
        box((5.8, 0.06, 0.06), (0, fy, 1.42), "yellow", bevel=0.01)
    control_panel((-2.5, 1.3, 0.18))


def sektor_mineral():
    # 4 x 4 m: rotating kiln drum on supports, silo, hopper
    base_plate(4.0, 4.0, "steel_dark")
    for sx in (-1.1, 0.4):
        box((0.5, 1.2, 0.9), (sx, 0.3, 0.18), "steel", bevel=0.04)
    cyl(0.65, 3.6, (-0.2, 0.3, 1.55), "beige", axis="X", verts=20)
    for rx in (-1.1, 0.4):
        cyl(0.72, 0.15, (rx, 0.3, 1.55), "steel_dark", axis="X", verts=20)
    cyl(0.5, 0.4, (1.75, 0.3, 1.55), "glow", axis="X", verts=16)
    cyl(0.7, 2.6, (-1.0, -1.2, 0.18), "offwhite", verts=20)              # silo
    bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=0.7, radius2=0.1, depth=0.6, location=(-1.0, -1.2, 3.08))
    _finish(bpy.context.active_object, "offwhite", 0)
    pipe_run([(-1.0, -1.2, 0.9), (-1.0, -0.3, 1.2), (-1.6, 0.3, 1.55)], 0.15, "steel")
    box((0.9, 0.9, 0.9), (1.3, -1.3, 0.18), "beige", bevel=0.04)          # product bin
    box((0.6, 0.6, 1.4), (1.3, 1.4, 0.18), "steel", bevel=0.03)          # dust filter
    cyl(0.12, 1.0, (1.3, 1.4, 1.58), "steel_dark", verts=10)


def sektor_lebensmittel():
    # 4 x 4 m: polished stainless tanks, hopper, short conveyor
    base_plate(4.0, 4.0, "offwhite", h=0.12)
    for ty in (-0.9, 0.9):
        cyl(0.7, 2.2, (-0.9, ty, 0.5), "stainless", verts=24)
        bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=0.7, radius2=0.15, depth=0.5, location=(-0.9, ty, 0.25), rotation=(math.pi, 0, 0))
        _finish(bpy.context.active_object, "stainless", 0)
        sphere(0.7, (-0.9, ty, 2.7), "stainless")
        for lx in (-0.5, 0.5):
            box((0.07, 0.07, 0.6), (-0.9 + lx, ty + lx * 0.5, 0.12), "steel", bevel=0.01)
    box((1.3, 1.4, 1.1), (0.75, 0, 0.12), "stainless", bevel=0.06)
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.75, radius2=0.25, depth=0.6, location=(0.75, 0, 1.52), rotation=(math.pi, 0, math.pi / 4))
    _finish(bpy.context.active_object, "stainless", 0)
    conveyor(1.4, (1.45, 0, -0.25), width=0.7)
    pipe_run([(-0.9, -0.9, 0.35), (0.1, -0.9, 0.35), (0.1, -0.3, 0.6)], 0.1, "stainless")
    pipe_run([(-0.9, 0.9, 0.35), (0.1, 0.9, 0.35), (0.1, 0.3, 0.6)], 0.1, "stainless")
    control_panel((1.5, -1.5, 0.12))


def sektor_holz_textil():
    # 4 x 4 m: green painted frame with big rollers and spools
    base_plate(4.0, 4.0)
    for sx in (-1, 1):
        box((3.4, 0.2, 1.8), (0, sx * 1.1, 0.18), "green", bevel=0.05)
    for i, r in enumerate((0.45, 0.3, 0.3, 0.45)):
        cyl(r, 2.3, (-1.2 + i * 0.8, 0, 1.0 + (0.15 if r < 0.4 else 0)), "steel_light", axis="Y", verts=20)
    cyl(0.55, 1.9, (1.5, 0, 0.75), "white", axis="Y", verts=24)          # product roll
    cyl(0.2, 2.3, (1.5, 0, 0.75), "steel_dark", axis="Y", verts=12)
    for i in range(4):                                                    # yarn spools
        cyl(0.13, 0.45, (-1.5 + i * 0.35, -1.65, 0.18), "beige", verts=12)
        cyl(0.13, 0.45, (-1.5 + i * 0.35, 1.65, 0.18), "red", verts=12)
    box((3.0, 0.5, 0.12), (-0.2, 0, 2.0), "green", bevel=0.03)
    box((0.9, 0.4, 0.5), (-1.6, 0, 2.12), "steel", bevel=0.03)            # drive motor
    control_panel((1.6, -1.55, 0.18))


def sektor_schwerbau():
    # 10 x 6 m: assembly bay with yellow gantry crane over a turbine nacelle
    base_plate(10.0, 6.0)
    hazard_strip(10.0, 6.0, 0.18)
    for sx in (-4.6, 4.6):                                                # gantry legs
        for sy in (-2.6, 2.6):
            box((0.35, 0.35, 5.0), (sx, sy, 0.18), "yellow", bevel=0.04)
        box((0.35, 5.6, 0.45), (sx, 0, 5.0), "yellow", bevel=0.04)
    for sy in (-2.6, 2.6):
        box((9.6, 0.4, 0.5), (0, sy, 4.9), "yellow", bevel=0.04)
    box((0.9, 5.4, 0.55), (0.6, 0, 5.4), "yellow", bevel=0.05)           # bridge
    box((1.0, 1.0, 0.6), (0.6, 0.4, 4.8), "steel_dark", bevel=0.04)       # trolley
    cyl(0.03, 1.6, (0.6, 0.4, 3.2), "black", verts=6)
    box((0.5, 0.3, 0.25), (0.6, 0.4, 2.95), "orange", bevel=0.03)        # hook block
    for sx in (-2.0, 1.5):                                                # cradles
        box((0.6, 2.2, 0.8), (sx, 0, 0.18), "steel", bevel=0.04)
    box((5.0, 2.2, 2.0), (-0.3, 0, 0.98), "white", bevel=0.25)            # nacelle
    sphere(1.15, (-3.2, 0, 1.98), "white")                                # hub
    for a in range(3):                                                    # blade roots
        ang = a * 2 * math.pi / 3
        pipe_run([(-3.5, 0, 1.98), (-3.6, math.cos(ang) * 1.6, 1.98 + math.sin(ang) * 1.6)], 0.25, "offwhite")
    box((1.4, 1.0, 1.8), (4.2, -2.0, 0.18), "offwhite", bevel=0.05)       # tool station
    control_panel((4.3, 2.2, 0.18))


MODELS = {
    "lager/gabelstapler": forklift,
    "lager/palettenregal": palettenregal,
    "maschinen/sektor_metall": sektor_metall,
    "maschinen/sektor_chemie": sektor_chemie,
    "maschinen/sektor_elektronik": sektor_elektronik,
    "maschinen/sektor_fahrzeug": sektor_fahrzeug,
    "maschinen/sektor_mineral": sektor_mineral,
    "maschinen/sektor_lebensmittel": sektor_lebensmittel,
    "maschinen/sektor_holz_textil": sektor_holz_textil,
    "maschinen/sektor_schwerbau": sektor_schwerbau,
}


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for block in (bpy.data.meshes, bpy.data.materials):
        for item in list(block):
            block.remove(item)
    _mats.clear()


def build(name):
    clear_scene()
    MODELS[name]()
    bpy.ops.object.select_all(action="SELECT")
    path = os.path.join(OUT, name + ".glb")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True)
    tris = sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == "MESH"
               for p in o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.polygons)
    print("BUILT %s  %d triangles  -> %s" % (name, tris, os.path.relpath(path, ROOT)))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n in (args or list(MODELS)):
        build(n)
