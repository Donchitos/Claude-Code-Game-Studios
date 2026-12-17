"""One small model per product (all 121 from assets/data/factory_products.json).

A product sits on a belt slot (1 m apart, belt surface at 0.28 m) and, scaled
up, on a pallet. So every model fits in about 0.72 x 0.72 m, stands on z = 0,
is centred on the origin and stays low (mostly under 0.55 m). The game draws
hundreds of them at once, so they use fewer bevel segments and round parts
than the machines (about 300-2'000 triangles each).

Looks follow the concept: the real thing in muted, believable colours
(ore in a steel tote, grain in sacks, cows as cows). The product's own colour
from the data file is kept as a small label on every model, so goods can
still be told apart by colour as before.
"""

import json
import math
import os

import bpy
from mathutils import Vector

import kit
from kit import *  # noqa: F401,F403
from machines import battery_pack, pc_case, tire, wafer_stack

_DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "data", "factory_products.json")
PCOL = {p["id"]: p["color"] for p in json.load(open(_DATA, encoding="utf-8"))["products"]}


# ---------------------------------------------------------------- small helpers
def _low():
    kit.SEG = 2


def _onto_surface(pos, facing, h, w=0.12):
    """Moves a label's position onto the first surface behind it, so it never floats."""
    x, y, z = pos
    dg = bpy.context.evaluated_depsgraph_get()
    bpy.context.view_layer.update()
    if facing == "-Y":
        o, d, zc = Vector((x, y - 0.3, z - h / 2)), Vector((0, 1, 0)), 0
    elif facing == "+X":
        o, d, zc = Vector((x + 0.3, y, z - h / 2)), Vector((-1, 0, 0)), 0
    else:
        o, d, zc = Vector((x, y, z + 0.3)), Vector((0, 0, -1)), 0
    best = None
    side = Vector((1, 0, 0)) if facing in ("-Y", "+Z") else Vector((0, 1, 0))
    for k in (-0.4, 0.0, 0.4):                       # three rays across the label, nearest surface wins
        hit, l, _n, _i, _o, _m = bpy.context.scene.ray_cast(dg, o + side * k * w, d, distance=0.6)
        if hit and (best is None or (l - o).dot(d) < (best - o).dot(d)):
            best = l
    if best is None:
        return pos
    loc = best + d * 0.002                           # 2 mm into the surface: glued on, never floating
    if facing == "-Y":
        return (x, loc.y, z)
    if facing == "+X":
        return (loc.x, y, z)
    return (x, y, loc.z)


def tag(pid, pos, w=0.12, h=0.07, facing="-Y"):
    """Label plate in the product's colour on a face; pos = centre of that face."""
    x, y, z = _onto_surface(pos, facing, h, w)
    if facing == "-Y":
        box((w + 0.02, 0.006, h + 0.02), (x, y - 0.003, z - h / 2 - 0.01), "offwhite", bevel=0.0)
        box((w, 0.006, h), (x, y - 0.007, z - h / 2), PCOL[pid], bevel=0.0)
    elif facing == "+Z":
        box((w + 0.02, h + 0.02, 0.006), (x, y, z), "offwhite", bevel=0.0)
        box((w, h, 0.006), (x, y, z + 0.004), PCOL[pid], bevel=0.0)
    elif facing == "+X":
        box((0.006, w + 0.02, h + 0.02), (x + 0.003, y, z - h / 2 - 0.01), "offwhite", bevel=0.0)
        box((0.006, w, h), (x + 0.007, y, z - h / 2), PCOL[pid], bevel=0.0)


def blob(r, pos, color, scale=(1, 1, 1), segs=10, rz=0.0, ry=0.0):
    """Ellipsoid: a sphere scaled per axis, then turned."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=max(5, segs // 2), radius=r, location=pos)
    o = bpy.context.active_object
    o.scale = scale
    o.rotation_euler = (0, ry, rz)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    return kit._finish(o, color, 0)


def rock(r, pos, color, seed=0, flat=0.75):
    """Low-poly rock: an icosphere with deterministic dents (flat shaded)."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=r, location=pos)
    o = bpy.context.active_object
    for i, v in enumerate(o.data.vertices):
        k = 0.72 + 0.5 * (((i * 7 + seed * 13) * 2654435761) % 1000) / 1000.0
        v.co *= k
        v.co.z *= flat
    o.data.materials.append(mat(color))
    for p in o.data.polygons:
        p.use_smooth = False
    return o


def heap(pos, w, d, color, accent=None, n=11, r=0.075, seed=0, h=0.12):
    """Pile of rocks filling a w x d area, higher in the middle."""
    x, y, z = pos
    for i in range(n):
        a = (i * 2.399963) + seed
        f = math.sqrt((i + 0.5) / n)
        px, py = x + math.cos(a) * f * w * 0.34, y + math.sin(a) * f * d * 0.34
        pz = z + (1.0 - f) * h
        rock(r * (0.8 + 0.4 * ((i * 37 + seed) % 7) / 7), (px, py, pz), accent if accent and i % 3 == 0 else color, seed=i + seed)


def tote(w=0.66, d=0.52, h=0.24, color="steel"):
    """Open steel tote with rim and fork pockets; returns the inside floor height."""
    box((w, d, 0.03), (0, 0, 0.05), color, bevel=0.008)
    for sx in (-1, 1):
        box((0.025, d, h), (sx * (w / 2 - 0.0125), 0, 0.05), color, bevel=0.006)
    for sy in (-1, 1):
        box((w, 0.025, h), (0, sy * (d / 2 - 0.0125), 0.05), color, bevel=0.006)
    box((w + 0.02, 0.035, 0.025), (0, -d / 2, 0.05 + h - 0.02), "steel_dark", bevel=0.005)
    box((w + 0.02, 0.035, 0.025), (0, d / 2, 0.05 + h - 0.02), "steel_dark", bevel=0.005)
    for sx in (-1, 1):
        box((0.12, d - 0.04, 0.05), (sx * w * 0.3, 0, 0.0), "steel_dark", bevel=0.005)
    return 0.08


def crate(w=0.64, d=0.48, h=0.24, color="wood_light"):
    """Slatted wooden crate; returns the inside floor height."""
    box((w, d, 0.025), (0, 0, 0.0), color, bevel=0.004)
    for sy in (-1, 1):
        for k in range(2):
            box((w, 0.018, h * 0.36), (0, sy * (d / 2 - 0.009), 0.03 + k * h * 0.5), color, bevel=0.004)
    for sx in (-1, 1):
        box((0.018, d, h), (sx * (w / 2 - 0.009), 0, 0.0), color, bevel=0.004)
        for sy in (-1, 1):
            box((0.04, 0.04, h), (sx * (w / 2 - 0.03), sy * (d / 2 - 0.03), 0.0), "wood", bevel=0.004)
    return 0.025


def sack(pos, color, size=(0.56, 0.36, 0.13), rz=0.0, seam="beige"):
    x, y, z = pos
    box(size, pos, color, bevel=0.055, rz=rz)
    c, s = math.cos(rz), math.sin(rz)
    for e in (-1, 1):
        px, py = x + e * (size[0] / 2 - 0.03) * c, y + e * (size[0] / 2 - 0.03) * s
        box((0.02, size[1] * 0.8, 0.012), (px, py, z + size[2] - 0.02), seam, bevel=0.0, rz=rz)


def sacks(pid, color, n=2, seam="beige"):
    for k in range(n):
        sack((0.0, 0.0, k * 0.125), color, rz=(0.12 if k % 2 else -0.05), seam=seam)
    tag(pid, (0.0, -0.185, 0.12 * n - 0.02), w=0.16, h=0.06)


def strap_box(w, d, h, pos, color, strap="steel_dark", bevel=0.02):
    x, y, z = pos
    box((w, d, h), pos, color, bevel=bevel)
    for sx in (-0.3, 0.3):
        box((0.03, d + 0.008, h + 0.008), (x + sx * w, y, z - 0.004), strap, bevel=0.0)


def drum(pid, color, r=0.2, h=0.52, x=0.0, y=0.0):
    cyl(r, h, (x, y, 0), color, verts=16, bevel=0.012)
    for zz in (0.33, 0.66):
        cyl(r * 1.025, 0.022, (x, y, h * zz), color, verts=16, bevel=0.004)
    cyl(r * 0.9, 0.008, (x, y, h), "steel_dark", verts=16, bevel=0.0)
    cyl(0.03, 0.016, (x + r * 0.5, y, h), "steel_light", verts=8)
    box((0.13, 0.006, 0.1), (x, y - r - 0.002, h * 0.42), PCOL[pid], bevel=0.0)


def ibc(pid, liquid, cage="steel_light"):
    """Intermediate bulk container: steel pallet, white tank showing the liquid colour, bar cage."""
    w, d, h = 0.62, 0.52, 0.5
    box((w, d, 0.06), (0, 0, 0), "steel_dark", bevel=0.008)
    box((w - 0.05, d - 0.05, h - 0.06), (0, 0, 0.07), "offwhite", bevel=0.03)
    box((w - 0.04, d - 0.04, (h - 0.06) * 0.62), (0, 0, 0.075), liquid, bevel=0.025)
    for i in range(5):
        x = -w / 2 + 0.01 + i * (w - 0.02) / 4
        for sy in (-1, 1):
            box((0.014, 0.014, h), (x, sy * d / 2, 0.06), cage, bevel=0.0)
    for i in range(4):
        y = -d / 2 + 0.01 + i * (d - 0.02) / 3
        for sx in (-1, 1):
            box((0.014, 0.014, h), (sx * w / 2, y, 0.06), cage, bevel=0.0)
    for zz in (0.25, 0.55):
        for sy in (-1, 1):
            box((w, 0.014, 0.014), (0, sy * d / 2, zz), cage, bevel=0.0)
        for sx in (-1, 1):
            box((0.014, d, 0.014), (sx * w / 2, 0, zz), cage, bevel=0.0)
    cyl(0.06, 0.03, (0, 0, 0.56), "black", verts=12)
    cyl(0.03, 0.06, (0, -d / 2 - 0.02, 0.1), "steel_dark", axis="Y", verts=10)
    tag(pid, (0.12, -d / 2 - 0.01, 0.48), w=0.14, h=0.08)


def bulk_bag(pid, color="cream", fill=None):
    box((0.6, 0.6, 0.06), (0, 0, 0), "wood", bevel=0.008)
    box((0.56, 0.56, 0.44), (0, 0, 0.06), color, bevel=0.07)
    if fill:
        dome(0.18, (0, 0, 0.48), fill, segs=12, squash=0.4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            torus(0.05, 0.012, (sx * 0.22, sy * 0.22, 0.52), "fabric", axis="X", segs=10)
    tag(pid, (0, -0.282, 0.36), w=0.2, h=0.12)


# ---------------------------------------------------------------- raw: ores and minerals
def _ore(pid, color, accent=None, tote_col="steel", r=0.075):
    _low()
    z = tote(color=tote_col)
    heap((0, 0, z + 0.1), 0.6, 0.46, color, accent, n=13, r=r, h=0.13)
    heap((0, 0, z + 0.04), 0.6, 0.46, color, None, n=7, r=r * 1.1, h=0.0, seed=3)
    tag(pid, (0.0, -0.272, 0.26), w=0.14, h=0.06)


def eisenerz(): _ore("eisenerz", "#6e4434", "#8a5a44")
def kupfererz(): _ore("kupfererz", "#7a5a46", "#3f8f7a")
def bauxit(): _ore("bauxit", "#a8613e", "#c98a5a")
def lithium_erz(): _ore("lithium_erz", "#a9a4b4", "#d6c9dc")
def seltene_erden_erz(): _ore("seltene_erden_erz", "#6b6458", "#a88c5a")
def golderz(): _ore("golderz", "#7c7468", "#d4a73c")
def silbererz(): _ore("silbererz", "#5e646c", "#c8ccd0")
def titan_erz(): _ore("titan_erz", "#3e3c40", "#6a6e74")
def kohle(): _ore("kohle", "#232427", "#34363b", r=0.07)
def kalkstein(): _ore("kalkstein", "#cfc7b2", "#b5ac94", r=0.09)
def ton(): _ore("ton", "#9c6a4e", "#b07e5e", r=0.08)


def uran_erz():
    _low()
    z = tote(color="yellow")
    heap((0, 0, z + 0.09), 0.6, 0.46, "#5c5a48", "#b0ce75", n=12, r=0.075, h=0.13)
    cyl(0.06, 0.006, (0.2, -0.272, 0.18), "black", axis="Y", verts=12)
    tag("uran_erz", (-0.12, -0.272, 0.26), w=0.12, h=0.06)


def rohdiamanten():
    _low()
    box((0.5, 0.4, 0.12), (0, 0, 0), "steel_dark", bevel=0.02)                 # small secure tray
    box((0.44, 0.34, 0.02), (0, 0, 0.11), "black", bevel=0.0)
    for i in range(9):
        x, y = -0.15 + (i % 3) * 0.15, -0.1 + (i // 3) * 0.1
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.035, location=(x, y, 0.16))
        o = bpy.context.active_object
        o.data.materials.append(mat("glass_light"))
    box((0.5, 0.03, 0.38), (0, 0.2, 0.1), "steel", bevel=0.005, rx=-0.3)        # open lid, hinged at the back edge
    for sx in (-1, 1):
        cyl(0.015, 0.06, (sx * 0.18, 0.2, 0.11), "steel_light", axis="X", verts=8, bevel=0.0)   # hinges
    tag("rohdiamanten", (0, -0.2, 0.1), w=0.12, h=0.05)


def sand_quarz():
    _low()
    z = tote(color="steel")
    dome(0.27, (0, 0, z + 0.04), "sand", segs=14, squash=0.45)
    box((0.6, 0.46, 0.06), (0, 0, z), "sand", bevel=0.02)
    tag("sand_quarz", (0.0, -0.272, 0.26), w=0.14, h=0.06)


def kalisalz():
    _low()
    z = tote(color="blue_dark")
    heap((0, 0, z + 0.09), 0.6, 0.46, "#e0c8c0", "#c98b8b", n=14, r=0.06, h=0.12)
    tag("kalisalz", (0.0, -0.272, 0.26), w=0.14, h=0.06)


def schwefel():
    _low()
    z = tote(color="steel_dark")
    heap((0, 0, z + 0.09), 0.6, 0.46, "#e0cc3a", "#c9b42a", n=14, r=0.065, h=0.13)
    tag("schwefel", (0.0, -0.272, 0.26), w=0.14, h=0.06)


# ---------------------------------------------------------------- raw: liquids
def rohoel():
    _low()
    drum("rohoel", "black", x=-0.14, y=0.0)
    drum("rohoel", "black", r=0.16, h=0.44, x=0.2, y=0.05)


def erdgas():
    _low()
    box((0.6, 0.36, 0.04), (0, 0, 0), "steel_dark", bevel=0.006)
    for i in range(4):
        x = -0.21 + i * 0.14
        cyl(0.065, 0.48, (x, 0, 0.04), "#d9b13a", verts=12, bevel=0.006)
        dome(0.065, (x, 0, 0.52), "#d9b13a", segs=12, squash=0.8)
        cyl(0.02, 0.06, (x, 0, 0.56), "steel_light", verts=8)
    for zz in (0.18, 0.4):
        box((0.62, 0.02, 0.03), (0, -0.07, zz), "steel_dark", bevel=0.0)
    tag("erdgas", (0.0, -0.09, 0.36), w=0.14, h=0.06)


def rohwasser(): _low(); ibc("rohwasser", "#6b7f6a")
def schwefelsaeure(): _low(); ibc("schwefelsaeure", "#d8cf72", cage="yellow")
def trinkwasser(): _low(); ibc("trinkwasser", "#4f8fc9")


def milch():
    _low()
    box((0.62, 0.42, 0.03), (0, 0, 0), "wood", bevel=0.005)
    for i in range(3):
        for j in range(2):
            x, y = -0.2 + i * 0.2, -0.1 + j * 0.2
            cyl(0.085, 0.34, (x, y, 0.03), "stainless", verts=14, bevel=0.01)
            cyl(0.06, 0.06, (x, y, 0.37), "stainless", verts=14, r2=0.045)
            cyl(0.05, 0.03, (x, y, 0.43), "white", verts=12)
            box((0.1, 0.012, 0.012), (x, y, 0.46), "steel_dark", bevel=0.0)          # cap handle
    tag("milch", (0, -0.21, 0.2), w=0.12, h=0.06)


def benzin_diesel():
    _low()
    for i in range(2):
        for j in range(2):
            x, y = -0.15 + i * 0.3, -0.11 + j * 0.22
            box((0.26, 0.16, 0.34), (x, y, 0), "red", bevel=0.025)
            box((0.12, 0.04, 0.05), (x - 0.04, y, 0.34), "red", bevel=0.01)
            cyl(0.025, 0.05, (x + 0.08, y, 0.34), "black", verts=8)
    tag("benzin_diesel", (-0.15, -0.19, 0.25), w=0.12, h=0.07)


def ammoniak():
    _low()
    box((0.62, 0.4, 0.04), (0, 0, 0), "steel_dark", bevel=0.006)
    for i in range(3):
        x = -0.2 + i * 0.2
        cyl(0.09, 0.42, (x, 0, 0.04), "white", verts=14, bevel=0.008)
        dome(0.09, (x, 0, 0.46), "white", segs=14, squash=0.7)
        cyl(0.022, 0.06, (x, 0, 0.5), "steel_light", verts=8)
        cyl(0.092, 0.04, (x, 0, 0.36), "yellow", verts=14, bevel=0.0)
    tag("ammoniak", (0.0, -0.095, 0.3), w=0.12, h=0.06)


# ---------------------------------------------------------------- raw: farm and forest
def getreide(): _low(); sacks("getreide", "#c9b98a", n=3)
def zucker(): _low(); sacks("zucker", "#e6e2d8", n=3, seam="steel_light")
def kaffeebohnen(): _low(); sacks("kaffeebohnen", "#9c8058", n=2, seam="brown")


def heilpflanzen():
    _low()
    z = crate()
    for i in range(6):
        x, y = -0.2 + (i % 3) * 0.2, -0.1 + (i // 3) * 0.2
        cyl(0.07, 0.08, (x, y, z), "brown", verts=10, r2=0.08)
        for k in range(3):
            a = k * 2.1 + i
            blob(0.06, (x + math.cos(a) * 0.03, y + math.sin(a) * 0.03, z + 0.13 + k * 0.03), "green_light" if k % 2 else "green",
                 scale=(1, 0.6, 1.3), segs=8, rz=a)
    tag("heilpflanzen", (0, -0.245, 0.2), w=0.14, h=0.06)


def baumwolle():
    _low()
    strap_box(0.62, 0.46, 0.4, (0, 0, 0), "#e8e4da", strap="steel_dark", bevel=0.05)
    for i in range(7):
        blob(0.05, (-0.24 + i * 0.08, -0.05 + (i % 2) * 0.1, 0.4), "white", scale=(1, 1, 0.6), segs=8)
    tag("baumwolle", (0.12, -0.235, 0.3), w=0.12, h=0.07)


def gemuese():
    _low()
    z = crate()
    for i in range(5):                                                      # tomatoes
        blob(0.05, (-0.22 + i * 0.05, -0.12 + (i % 2) * 0.06, z + 0.06), "red", scale=(1, 1, 0.85), segs=10)
    for i in range(5):                                                      # carrots
        y = 0.02 + i * 0.035
        bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.025, radius2=0.004, depth=0.2, location=(-0.12, y, z + 0.04),
                                        rotation=(0, math.pi / 2, 0))
        kit._finish(bpy.context.active_object, "orange", 0)
    for i in range(3):                                                      # lettuce
        blob(0.08, (0.13 + (i % 2) * 0.1, -0.1 + i * 0.1, z + 0.07), "green_light", scale=(1, 1, 0.8), segs=10)
    tag("gemuese", (0, -0.245, 0.2), w=0.14, h=0.06)


def trauben():
    _low()
    z = crate(h=0.18)
    for c in range(4):
        cx, cy = -0.16 + (c % 2) * 0.3, -0.09 + (c // 2) * 0.18
        for i in range(14):                                                     # fuller bunch, lying on the crate floor
            a = i * 2.4
            r = 0.01 + 0.045 * (i % 4) / 3
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.03, location=(cx + math.cos(a) * r, cy + math.sin(a) * r * 1.4, z + 0.028 + (3 - i % 4) * 0.012))
            kit._finish(bpy.context.active_object, "purple", 0)
        blob(0.05, (cx + 0.04, cy, z + 0.1), "green", scale=(1, 0.6, 0.15), segs=8)
    tag("trauben", (0, -0.245, 0.15), w=0.14, h=0.05)


def kakao():
    _low()
    z = crate()
    for i in range(8):
        x, y = -0.21 + (i % 4) * 0.14, -0.09 + (i // 4) * 0.18
        blob(0.06, (x, y, z + 0.07), "#c98a2a" if i % 3 else "#a8622a", scale=(1.7, 1, 1), segs=10, rz=0.3 * (i % 3))
    tag("kakao", (0, -0.245, 0.2), w=0.14, h=0.06)


def naturkautschuk():
    _low()
    box((0.62, 0.46, 0.03), (0, 0, 0), "wood", bevel=0.005)
    for k in range(4):
        box((0.56, 0.4, 0.07), (0, 0, 0.03 + k * 0.075), "#b89060" if k % 2 else "#a87e52", bevel=0.025, rz=0.03 * (k - 1.5))
    tag("naturkautschuk", (0, -0.205, 0.3), w=0.14, h=0.06)


def holz():
    _low()
    for sx in (-1, 1):
        box((0.06, 0.5, 0.04), (sx * 0.22, 0, 0), "wood", bevel=0.005)
    rows = [(-0.13, 0.12, 0.04), (0.0, 0.12, 0.04), (0.13, 0.12, 0.04), (-0.065, 0.11, 0.25), (0.065, 0.11, 0.25)]
    for y, r, z in rows:
        cyl(r * 0.95, 0.68, (0, y, z + r), "#7a5a3e", axis="X", verts=12, bevel=0.0)
        for e in (-1, 1):
            cyl(r * 0.85, 0.01, (e * 0.34, y, z + r), "wood_light", axis="X", verts=12, bevel=0.0)
    tag("holz", (0.33, 0, 0.18), w=0.1, h=0.06, facing="+X")


def fisch():
    _low()
    box((0.62, 0.44, 0.2), (0, 0, 0), "white", bevel=0.03)                     # styrofoam box
    box((0.56, 0.38, 0.02), (0, 0, 0.18), "#dfe8ee", bevel=0.0)                 # ice
    for i in range(4):
        y = -0.13 + i * 0.087
        blob(0.05, (-0.03, y, 0.22), "#7e8f9a", scale=(4.2, 1, 0.75), segs=10)
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.05, radius2=0.0, depth=0.08, location=(0.22, y, 0.22),
                                        rotation=(0, -math.pi / 2, 0))
        kit._finish(bpy.context.active_object, "#6b7b86", 0)
    tag("fisch", (0, -0.22, 0.15), w=0.14, h=0.06)


def wolle():
    _low()
    strap_box(0.6, 0.46, 0.36, (0, 0, 0), "#d9d1bf", strap="brown", bevel=0.06)
    for i in range(8):
        blob(0.055, (-0.24 + i * 0.068, -0.08 + (i % 3) * 0.08, 0.36), "#e8e1d0", scale=(1, 1, 0.55), segs=8)
    tag("wolle", (0.12, -0.235, 0.28), w=0.12, h=0.07)


# ---------------------------------------------------------------- raw: animals
def _legs(xs, ys, h, color, r=0.022):
    for x in xs:
        for y in ys:
            cyl(r, h, (x, y, 0), color, verts=8, bevel=0.0)
            cyl(r * 1.15, 0.03, (x, y, 0), "black", verts=8, bevel=0.0)


def _base_plate(pid, w=0.66, d=0.36):
    box((w, d, 0.025), (0, 0, 0), "#6f7a5a", bevel=0.006)          # straw mat
    tag(pid, (-w / 2 + 0.08, -d / 2, 0.025), w=0.1, h=0.05, facing="+Z")


def rinder():
    _low()
    _base_plate("rinder")
    _legs((-0.17, 0.15), (-0.07, 0.07), 0.2, "white")
    box((0.48, 0.22, 0.2), (0, 0, 0.18), "white", bevel=0.08)
    for x, y, s in ((-0.08, -0.112, 0.1), (0.1, 0.112, 0.09), (0.12, -0.112, 0.06)):
        box((s, 0.006, s * 0.8), (x, y, 0.25), "black", bevel=0.0)
    box((0.14, 0.13, 0.13), (0.3, 0, 0.3), "white", bevel=0.04)
    box((0.06, 0.11, 0.07), (0.38, 0, 0.29), "pink", bevel=0.02)
    for sy in (-1, 1):
        rod((0.3, sy * 0.06, 0.42), (0.31, sy * 0.12, 0.47), 0.012, "cream", verts=6)
        blob(0.03, (0.27, sy * 0.09, 0.4), "white", scale=(0.6, 1.4, 0.6), segs=6)
    rod((-0.24, 0, 0.34), (-0.29, 0, 0.18), 0.01, "white", verts=6)


def pferde():
    _low()
    _base_plate("pferde")
    _legs((-0.16, 0.16), (-0.06, 0.06), 0.28, "#6a4a32", r=0.02)
    box((0.46, 0.18, 0.18), (0, 0, 0.26), "#7a5434", bevel=0.07)
    rod((0.2, 0, 0.38), (0.28, 0, 0.55), 0.055, "#7a5434", verts=10)                 # neck
    box((0.18, 0.09, 0.08), (0.33, 0, 0.52), "#7a5434", bevel=0.03, ry=0.5)          # head
    box((0.16, 0.03, 0.05), (0.21, 0, 0.5), "#2a1f18", bevel=0.01, ry=-1.0)          # mane
    rod((-0.23, 0, 0.4), (-0.29, 0, 0.22), 0.02, "#2a1f18", verts=6)                 # tail
    for sy in (-1, 1):
        cone(0.015, 0.0, 0.05, (0.29, sy * 0.03, 0.6), "#7a5434", verts=6)


def schweine():
    _low()
    _base_plate("schweine")
    _legs((-0.12, 0.12), (-0.07, 0.07), 0.1, "#e0a8a0", r=0.022)
    blob(0.13, (0, 0, 0.21), "#e8b4ac", scale=(1.75, 1, 0.95), segs=12)
    blob(0.08, (0.22, 0, 0.23), "#e8b4ac", scale=(1, 1, 0.95), segs=10)
    cyl(0.04, 0.05, (0.27, 0, 0.225), "#d48e86", axis="X", verts=10)
    for sy in (-1, 1):
        cone(0.035, 0.0, 0.05, (0.21, sy * 0.05, 0.29), "#d9a098", verts=6)
    torus(0.02, 0.006, (-0.23, 0, 0.26), "#d9a098", axis="Y", segs=8)


def laemmer():
    _low()
    _base_plate("laemmer")
    _legs((-0.1, 0.1), (-0.05, 0.05), 0.14, "#2c2c2c", r=0.016)
    for i in range(9):
        a = i * 0.7
        blob(0.07, (-0.13 + (i % 5) * 0.06, math.sin(a) * 0.04, 0.22 + (i % 2) * 0.03), "#ece6d8", scale=(1, 1, 0.9), segs=8)
    blob(0.055, (0.2, 0, 0.27), "#3a3a3a", scale=(1.4, 0.9, 1), segs=10)
    for sy in (-1, 1):
        blob(0.025, (0.18, sy * 0.06, 0.29), "#3a3a3a", scale=(0.7, 1.5, 0.5), segs=6)


def huehner():
    _low()
    box((0.64, 0.44, 0.03), (0, 0, 0), "steel_dark", bevel=0.005)
    for i in range(3):
        x = -0.18 + i * 0.18
        blob(0.07, (x, 0, 0.11), "#e8e0d0" if i != 1 else "#a86a3a", scale=(1.3, 0.9, 1), segs=10)
        sphere(0.04, (x + 0.08, 0, 0.18), "#e8e0d0" if i != 1 else "#a86a3a", segs=8)
        box((0.03, 0.01, 0.03), (x + 0.08, 0, 0.21), "red", bevel=0.0)
        cone(0.015, 0.0, 0.03, (x + 0.12, 0, 0.17), "orange", verts=5)
    for i in range(9):                                                      # wire cage
        x = -0.31 + i * 0.0775
        for sy in (-1, 1):
            box((0.008, 0.008, 0.3), (x, sy * 0.21, 0.03), "steel_light", bevel=0.0)
    for sy in (-1, 1):
        for zz in (0.17, 0.32):
            box((0.64, 0.01, 0.01), (0, sy * 0.21, zz), "steel_light", bevel=0.0)
    for sx in (-1, 1):
        box((0.01, 0.43, 0.01), (sx * 0.315, 0, 0.32), "steel_light", bevel=0.0)
    for i in range(6):
        y = -0.21 + i * 0.084
        box((0.64, 0.008, 0.008), (0, y, 0.33), "steel_light", bevel=0.0)
    tag("huehner", (0, -0.22, 0.12), w=0.1, h=0.05)


# ---------------------------------------------------------------- metals
def _ingots(pid, color, layers=3):
    _low()
    box((0.6, 0.44, 0.04), (0, 0, 0), "wood", bevel=0.005)
    ingots((0, 0, 0.04), color, nx=3, ny=2, layers=layers, size=(0.2, 0.12, 0.07))
    box((0.03, 0.46, 0.04 + layers * 0.07 + 0.01), (0, 0, 0.035), "steel_dark", bevel=0.0)
    tag(pid, (0, -0.22, 0.04), w=0.1, h=0.04, facing="+Z" if False else "-Y")


def eisen(): _ingots("eisen", "#6c7178")
def kupfer(): _ingots("kupfer", "copper")
def aluminium(): _ingots("aluminium", "#c4cad0")
def gold(): _ingots("gold", "gold", layers=2)
def silber(): _ingots("silber", "silver", layers=2)
def lithium(): _ingots("lithium", "#b6b2bc", layers=2)


def seltene_erden():
    _low()
    box((0.6, 0.42, 0.03), (0, 0, 0), "steel_dark", bevel=0.005)
    cols = ["#8a5a8a", "#c9a86a", "#5a7a8a", "#a88a5a", "#6a8a5a", "#b07a6a"]
    for i in range(6):
        x, y = -0.19 + (i % 3) * 0.19, -0.09 + (i // 3) * 0.18
        cyl(0.075, 0.2, (x, y, 0.03), "white", verts=14, bevel=0.008)
        cyl(0.07, 0.12, (x, y, 0.05), cols[i], verts=14, bevel=0.0)
        cyl(0.078, 0.04, (x, y, 0.23), "black", verts=14, bevel=0.005)
    tag("seltene_erden", (0, -0.21, 0.02), w=0.12, h=0.02)


def angereichertes_uran():
    _low()
    drum("angereichertes_uran", "yellow", r=0.22, h=0.52)
    cyl(0.07, 0.006, (0, -0.224, 0.32), "black", axis="Y", verts=12)
    for k in range(3):
        a = k * 2.094 + 0.5
        box((0.04, 0.008, 0.04), (math.cos(a) * 0.05, -0.226, 0.30 + math.sin(a) * 0.05), "yellow", bevel=0.0, ry=a)


def silizium():
    _low()
    z = tote(color="steel_dark")
    heap((0, 0, z + 0.09), 0.6, 0.46, "#6e7480", "#9aa2ae", n=13, r=0.07, h=0.12)
    tag("silizium", (0.0, -0.272, 0.26), w=0.14, h=0.06)


def gereinigtes_silizium():
    _low()
    for sx in (-1, 1):
        box((0.08, 0.3, 0.08), (sx * 0.22, 0, 0), "steel_dark", bevel=0.01)
    cyl(0.11, 0.56, (0, 0, 0.18), "#8a929c", axis="X", verts=18, bevel=0.01)
    for e in (-1, 1):
        cyl(0.07, 0.05, (e * 0.3, 0, 0.18), "#8a929c", axis="X", verts=18, bevel=0.01)
    tag("gereinigtes_silizium", (0.22, -0.15, 0.055), w=0.05, h=0.04)          # on the stand, not the floor


def stahl():
    _low()
    for sx in (-1, 1):
        box((0.06, 0.5, 0.04), (sx * 0.24, 0, 0), "wood", bevel=0.005)
    for k in range(2):                                          # I-beams
        for i in range(3 - k):
            y = -0.13 + i * 0.13 + k * 0.065
            z = 0.04 + k * 0.12
            box((0.7, 0.1, 0.015), (0, y, z), "#7b8590", bevel=0.0)
            box((0.7, 0.012, 0.09), (0, y, z + 0.015), "#7b8590", bevel=0.0)
            box((0.7, 0.1, 0.015), (0, y, z + 0.105), "#7b8590", bevel=0.0)
    tag("stahl", (0.351, 0, 0.12), w=0.1, h=0.05, facing="+X")


def stahlbleche():
    _low()
    box((0.66, 0.5, 0.05), (0, 0, 0), "wood", bevel=0.005)
    sheet_stack((0, 0, 0.05), w=0.64, d=0.48, n=8, color="#8f98a2")
    for sx in (-0.2, 0.2):
        box((0.025, 0.5, 0.27), (sx, 0, 0.045), "steel_dark", bevel=0.0)
    tag("stahlbleche", (0, -0.25, 0.2), w=0.12, h=0.05)


def aluminiumbleche():
    _low()
    box((0.66, 0.5, 0.05), (0, 0, 0), "wood", bevel=0.005)
    sheet_stack((0, 0, 0.05), w=0.64, d=0.48, n=10, color="#c9ced4")
    box((0.64, 0.48, 0.004), (0, 0, 0.31), "#d8dde2", bevel=0.0)
    for sx in (-0.2, 0.2):
        box((0.025, 0.5, 0.32), (sx, 0, 0.045), "blue", bevel=0.0)
    tag("aluminiumbleche", (0, -0.25, 0.25), w=0.12, h=0.05)


def stahlrohre():
    _low()
    for sx in (-1, 1):
        box((0.06, 0.48, 0.05), (sx * 0.24, 0, 0), "wood", bevel=0.005)
    for k in range(3):
        n = 4 - (k % 2)
        for i in range(n):
            y = -(n - 1) * 0.055 + i * 0.11
            p = (0, y, 0.05 + 0.05 + k * 0.095)
            cyl(0.05, 0.7, p, "#7c858f", axis="X", verts=12, bevel=0.0)
            cyl(0.038, 0.71, p, "graphite", axis="X", verts=10, bevel=0.0)
    for sx in (-0.2, 0.2):
        box((0.02, 0.48, 0.34), (sx, 0, 0.04), "steel_dark", bevel=0.0)
    tag("stahlrohre", (0.35, -0.12, 0.1), w=0.08, h=0.05, facing="+X")


def werkzeugstahl():
    _low()
    box((0.66, 0.44, 0.04), (0, 0, 0), "wood", bevel=0.005)
    for k in range(3):
        for i in range(5):
            box((0.64, 0.07, 0.07), (0, -0.16 + i * 0.08, 0.04 + k * 0.072), "#5a6068" if (i + k) % 2 else "#4a5058", bevel=0.008)
    for i in range(5):
        box((0.004, 0.06, 0.06), (0.322, -0.16 + i * 0.08, 0.17), "#5a8ac9", bevel=0.0)   # paint-marked ends
    tag("werkzeugstahl", (0, -0.22, 0.2), w=0.12, h=0.05)


def kupferkabel():
    _low()
    for sy in (-1, 1):
        cyl(0.27, 0.03, (0, sy * 0.19, 0.27), "wood", axis="Y", verts=18, bevel=0.004)
    cyl(0.2, 0.35, (0, 0, 0.27), "copper", axis="Y", verts=18, bevel=0.0)
    for i in range(6):
        torus(0.2, 0.012, (0, -0.15 + i * 0.06, 0.27), "#c27a4a", axis="Y", segs=18)
    cyl(0.06, 0.4, (0, 0, 0.27), "wood_light", axis="Y", verts=10, bevel=0.0)
    box((0.5, 0.3, 0.03), (0, 0, 0), "steel_dark", bevel=0.005)
    for sx in (-1, 1):
        box((0.06, 0.3, 0.06), (sx * 0.2, 0, 0.03), "steel_dark", bevel=0.005)
    tag("kupferkabel", (0, -0.21, 0.4), w=0.12, h=0.06)


def schrauben():
    _low()
    box((0.6, 0.42, 0.2), (0, 0, 0), "blue", bevel=0.02)                       # plastic bin
    box((0.54, 0.36, 0.02), (0, 0, 0.17), "steel_light", bevel=0.0)
    for i in range(14):
        a = i * 2.39
        r = 0.05 + 0.12 * ((i * 7) % 10) / 10
        x, y = math.cos(a) * r * 1.3, math.sin(a) * r * 0.8
        cyl(0.018, 0.008, (x, y, 0.2), "steel", verts=6, bevel=0.0)
        cyl(0.008, 0.06, (x, y, 0.19), "steel_light", axis="X", verts=6, bevel=0.0)
    box((0.3, 0.02, 0.1), (0, -0.205, 0.04), "blue_dark", bevel=0.005)
    tag("schrauben", (0, -0.216, 0.13), w=0.12, h=0.05)


def spezialkomponenten():
    _low()
    box((0.6, 0.44, 0.06), (0, 0, 0), "graphite", bevel=0.01)                 # foam tray
    for i, x in enumerate((-0.16, 0.16)):
        cyl(0.13, 0.05, (x, 0, 0.06), "stainless", verts=18, bevel=0.008)
        cyl(0.07, 0.12, (x, 0, 0.11), "stainless", verts=16, bevel=0.008)
        for k in range(6):
            a = k * math.pi / 3
            cyl(0.012, 0.052, (x + math.cos(a) * 0.1, math.sin(a) * 0.1, 0.06), "graphite", verts=6, bevel=0.0)
        cyl(0.04, 0.125, (x, 0, 0.11), "steel_dark", verts=12, bevel=0.0)
    tag("spezialkomponenten", (0, -0.22, 0.055), w=0.12, h=0.04)


def feinkontakte():
    _low()
    box((0.56, 0.4, 0.05), (0, 0, 0), "black", bevel=0.008)
    for i in range(8):
        for j in range(5):
            x, y = -0.21 + i * 0.06, -0.12 + j * 0.06
            cyl(0.008, 0.05, (x, y, 0.05), "gold", verts=6, bevel=0.0)
    for sy in (-1, 1):                                                          # tray rim the lid rests on
        box((0.56, 0.015, 0.05), (0, sy * 0.1925, 0.05), "black", bevel=0.0)
    for sx in (-1, 1):
        box((0.015, 0.37, 0.05), (sx * 0.2725, 0, 0.05), "black", bevel=0.0)
    box((0.56, 0.4, 0.02), (0, 0, 0.1), "glass_light", bevel=0.005)
    tag("feinkontakte", (0, -0.2, 0.045), w=0.12, h=0.035)


# ---------------------------------------------------------------- process goods
def kunststoff_granulat(): _low(); bulk_bag("kunststoff_granulat", "white", fill="#d9d4c8")
def kunstduenger(): _low(); bulk_bag("kunstduenger", "#d8d0b8", fill="#e8e4f0")
def zement(): _low(); sacks("zement", "#b5aea0", n=3, seam="steel_light")
def mehl(): _low(); sacks("mehl", "#ece8dc", n=3, seam="beige")


def pflanzenextrakt():
    _low()
    z = crate(h=0.16)
    for i in range(4):
        for j in range(3):
            x, y = -0.21 + i * 0.14, -0.13 + j * 0.13
            cyl(0.045, 0.18, (x, y, z), "#9a5a1a", verts=8, bevel=0.0)
            cyl(0.02, 0.04, (x, y, z + 0.18), "#9a5a1a", verts=6, bevel=0.0)
            cyl(0.024, 0.025, (x, y, z + 0.22), "black", verts=6, bevel=0.0)
    tag("pflanzenextrakt", (0, -0.245, 0.14), w=0.14, h=0.05)


def schnittholz_bretter():
    _low()
    for sx in (-1, 1):
        box((0.06, 0.5, 0.04), (sx * 0.24, 0, 0), "wood", bevel=0.005)
    for k in range(5):
        for i in range(3):
            box((0.7, 0.14, 0.035), (0, -0.155 + i * 0.155, 0.04 + k * 0.055), "wood_light" if (i + k) % 2 else "#c6a274", bevel=0.004)
        if k < 4:
            for sx in (-0.25, 0.0, 0.25):
                box((0.03, 0.46, 0.02), (sx, 0, 0.075 + k * 0.055), "wood", bevel=0.0)
    tag("schnittholz_bretter", (0.351, 0, 0.2), w=0.1, h=0.06, facing="+X")


def zellstoff():
    _low()
    for k in range(5):
        box((0.6, 0.44, 0.07), (0, 0, k * 0.072), "#efece4", bevel=0.01)
    for sx in (-0.2, 0.2):
        box((0.012, 0.45, 0.37), (sx, 0, -0.004), "steel_dark", bevel=0.0)
    for sy in (-0.12, 0.12):
        box((0.61, 0.012, 0.37), (0, sy, -0.004), "steel_dark", bevel=0.0)
    tag("zellstoff", (0, -0.222, 0.3), w=0.12, h=0.06)


def garn():
    _low()
    box((0.62, 0.44, 0.04), (0, 0, 0), "wood_light", bevel=0.005)
    cols = ["#c9b8a0", "#8a9cb0", "#b07a7a", "#c9c0a8", "#7a9a8a", "#c9b8a0"]
    for i in range(6):
        x, y = -0.2 + (i % 3) * 0.2, -0.1 + (i // 3) * 0.2
        cyl(0.075, 0.2, (x, y, 0.04), cols[i], verts=14, r2=0.05, bevel=0.0)
        cyl(0.018, 0.24, (x, y, 0.04), "wood", verts=8, bevel=0.0)
    tag("garn", (0, -0.22, 0.04), w=0.12, h=0.035)


def geroestete_kaffeebohnen(): _low(); sacks("geroestete_kaffeebohnen", "#6e5236", n=2, seam="black")


def kakaomasse():
    _low()
    box((0.62, 0.44, 0.03), (0, 0, 0), "wood", bevel=0.005)
    for k in range(3):
        for i in range(2):
            for j in range(2):
                box((0.28, 0.2, 0.09), (-0.15 + i * 0.3, -0.105 + j * 0.21, 0.03 + k * 0.095), "#4a2e22", bevel=0.015)
    tag("kakaomasse", (0, -0.22, 0.25), w=0.12, h=0.05)


def kaese():
    _low()
    box((0.62, 0.44, 0.03), (0, 0, 0), "wood_light", bevel=0.005)
    for i, (x, y) in enumerate(((-0.15, -0.0), (0.15, 0.0))):
        cyl(0.15, 0.11, (x, y, 0.03), "#e0b85a", verts=20, bevel=0.03)
        cyl(0.15, 0.1, (x, y, 0.145), "#d9ae4e", verts=20, bevel=0.03)
    tag("kaese", (0, -0.22, 0.03), w=0.12, h=0.03)


def gummi():
    _low()
    box((0.62, 0.44, 0.03), (0, 0, 0), "wood", bevel=0.005)
    for k in range(4):
        box((0.58, 0.4, 0.08), (0, 0, 0.03 + k * 0.082), "rubber", bevel=0.02, rz=0.02 * (k % 2))
    tag("gummi", (0, -0.2, 0.3), w=0.12, h=0.05)


def ziegel():
    _low()
    box((0.64, 0.46, 0.04), (0, 0, 0), "wood", bevel=0.005)
    for k in range(5):
        rot = k % 2
        for i in range(3 if not rot else 4):
            for j in range(2 if not rot else 1):
                if rot:
                    box((0.14, 0.42, 0.065), (-0.225 + i * 0.15, 0, 0.04 + k * 0.068), "brick", bevel=0.008)
                else:
                    box((0.2, 0.2, 0.065), (-0.21 + i * 0.21, -0.105 + j * 0.21, 0.04 + k * 0.068), "brick", bevel=0.008)
    tag("ziegel", (0, -0.23, 0.3), w=0.12, h=0.06)


def fliesen():
    _low()
    box((0.64, 0.46, 0.04), (0, 0, 0), "wood", bevel=0.005)
    for k in range(3):
        for i in range(2):
            strap_box(0.29, 0.42, 0.09, (-0.155 + i * 0.31, 0, 0.04 + k * 0.092), "cardboard", strap="cream", bevel=0.008)
    box((0.29, 0.42, 0.006), (0.155, 0, 0.316), "#7ab0b8", bevel=0.0)                 # sample tile on top
    tag("fliesen", (-0.155, -0.212, 0.25), w=0.12, h=0.05)


def stahl_beton_block(pid, color):
    box((0.62, 0.44, 0.3), (0, 0, 0), color, bevel=0.015)
    for i in range(3):
        for j in range(2):
            cyl(0.012, 0.08, (-0.2 + i * 0.2, -0.1 + j * 0.2, 0.3), "#7a4a3a", verts=6, bevel=0.0)
    box((0.62, 0.003, 0.3), (0, -0.221, 0), "#9a968c", bevel=0.0)
    tag(pid, (0, -0.225, 0.22), w=0.12, h=0.06)


def beton(): _low(); stahl_beton_block("beton", "concrete")


def glas():
    _low()
    box((0.64, 0.36, 0.05), (0, 0, 0), "steel_dark", bevel=0.006)
    box((0.64, 0.05, 0.4), (0, 0.06, 0.05), "steel_dark", bevel=0.006, rx=-0.2)     # A-frame back
    for i in range(6):
        box((0.6, 0.012, 0.42), (0, -0.02 - i * 0.022, 0.05), "#8fb0bc", bevel=0.0, rx=-0.2)
    tag("glas", (0, -0.18, 0.05), w=0.12, h=0.04, facing="-Y")


def glasfaser():
    _low()
    box((0.5, 0.3, 0.03), (0, 0, 0), "steel_dark", bevel=0.005)
    for sy in (-1, 1):
        cyl(0.24, 0.03, (0, sy * 0.12, 0.25), "steel_dark", axis="Y", verts=18, bevel=0.004)
    cyl(0.19, 0.21, (0, 0, 0.25), "orange", axis="Y", verts=18, bevel=0.0)
    for i in range(4):
        torus(0.19, 0.008, (0, -0.09 + i * 0.06, 0.25), "#e8a04a", axis="Y", segs=18)
    tag("glasfaser", (0, -0.15, 0.48), w=0.1, h=0.05)


def isoliermaterial():
    _low()
    for i in range(3):
        y = -0.15 + i * 0.15
        cyl(0.13, 0.6, (0, y, 0.13), "#e0c050", axis="X", verts=16, bevel=0.0)
        for e in (-1, 1):
            cyl(0.06, 0.004, (e * 0.3, y, 0.13), "cardboard", axis="X", verts=10, bevel=0.0)
    cyl(0.13, 0.6, (0, -0.075, 0.36), "#e0c050", axis="X", verts=16, bevel=0.0)
    cyl(0.13, 0.6, (0, 0.075, 0.36), "#e0c050", axis="X", verts=16, bevel=0.0)
    tag("isoliermaterial", (0.0, -0.285, 0.18), w=0.12, h=0.06)


def papier():
    _low()
    box((0.6, 0.6, 0.03), (0, 0, 0), "wood", bevel=0.005)
    cyl(0.27, 0.46, (0, 0, 0.03), "#ece8dc", verts=24, bevel=0.01)
    cyl(0.07, 0.462, (0, 0, 0.03), "cardboard", verts=14, bevel=0.0)
    cyl(0.272, 0.04, (0, 0, 0.3), "#d8d0bc", verts=24, bevel=0.0)
    tag("papier", (0, -0.272, 0.25), w=0.12, h=0.06)


def schutzlack():
    _low()
    box((0.62, 0.44, 0.03), (0, 0, 0), "wood", bevel=0.005)
    for i in range(3):
        for j in range(2):
            x, y = -0.2 + i * 0.2, -0.1 + j * 0.2
            cyl(0.085, 0.22, (x, y, 0.03), "steel_light", verts=14, bevel=0.006)
            cyl(0.086, 0.1, (x, y, 0.08), "#2f6f9e" if (i + j) % 2 else "#b5483d", verts=14, bevel=0.0)
            cyl(0.07, 0.015, (x, y, 0.25), "steel", verts=14, bevel=0.0)
            torus(0.06, 0.004, (x, y, 0.26), "steel_dark", axis="X", segs=10)
    tag("schutzlack", (0, -0.22, 0.02), w=0.12, h=0.02)


def stoff():
    _low()
    for sx in (-1, 1):
        box((0.06, 0.46, 0.1), (sx * 0.22, 0, 0), "wood", bevel=0.005)
    cols = ["#5a6e8c", "#8c5a5a", "#6e8c6a", "#c9b896", "#4a4a5a"]
    for k, (y, z) in enumerate(((-0.14, 0.1), (0.0, 0.1), (0.14, 0.1), (-0.07, 0.23), (0.07, 0.23))):
        cyl(0.07, 0.66, (0, y, z + 0.0), cols[k], axis="X", verts=14, bevel=0.0)
        cyl(0.022, 0.68, (0, y, z), "cardboard", axis="X", verts=8, bevel=0.0)
    tag("stoff", (0.35, 0, 0.2), w=0.08, h=0.05, facing="+X")


def kunststoffteile():
    _low()
    box((0.6, 0.42, 0.18), (0, 0, 0), "graphite", bevel=0.02)
    box((0.54, 0.36, 0.02), (0, 0, 0.16), "steel_dark", bevel=0.0)
    cols = ["#d9822b", "#2f6f9e", "#d3d7db", "#4f7a52"]
    for i in range(10):
        a = i * 2.2
        x, y = math.cos(a) * 0.16 * (0.4 + (i % 3) * 0.3), math.sin(a) * 0.1 * (0.4 + (i % 3) * 0.3)
        if i % 2:
            box((0.08, 0.05, 0.04), (x, y, 0.18), cols[i % 4], bevel=0.012, rz=a)
        else:
            cyl(0.035, 0.05, (x, y, 0.18), cols[i % 4], verts=10, bevel=0.006)
    tag("kunststoffteile", (0, -0.212, 0.13), w=0.12, h=0.05)


def kunststoffverpackung():
    _low()
    box((0.62, 0.44, 0.03), (0, 0, 0), "wood", bevel=0.005)
    for i in range(3):
        for j in range(2):
            x, y = -0.2 + i * 0.2, -0.1 + j * 0.2
            for k in range(6):
                cyl(0.08 - k * 0.0, 0.05, (x, y, 0.03 + k * 0.045), "#cfd8de", verts=12, r2=0.09, bevel=0.0)
    tag("kunststoffverpackung", (0, -0.21, 0.2), w=0.12, h=0.05)


def kartonverpackung():
    _low()
    box((0.64, 0.46, 0.04), (0, 0, 0), "wood", bevel=0.005)
    for k in range(10):
        box((0.6, 0.42, 0.025), (0.004 * (k % 3), 0.004 * (k % 2), 0.04 + k * 0.026), "cardboard" if k % 2 else "#a87e50", bevel=0.003)
    for sx in (-0.2, 0.2):
        box((0.025, 0.44, 0.3), (sx, 0, 0.035), "steel_dark", bevel=0.0)
    tag("kartonverpackung", (0, -0.215, 0.25), w=0.12, h=0.05)


def brot():
    _low()
    box((0.62, 0.42, 0.08), (0, 0, 0), "#3c5a8a", bevel=0.01)                 # plastic bread tray
    for i in range(3):
        for j in range(2):
            blob(0.09, (-0.2 + i * 0.2, -0.09 + j * 0.18, 0.12), "#b07838", scale=(1.15, 0.85, 0.65), segs=10)
            for k in (-1, 0, 1):                                            # three short score cuts, sunk into the crust
                box((0.04, 0.01, 0.008), (-0.2 + i * 0.2 + k * 0.035, -0.09 + j * 0.18, 0.166), "#d8b070", bevel=0.0, rz=0.7)
    tag("brot", (0, -0.21, 0.07), w=0.12, h=0.04)


def schokolade():
    _low()
    box((0.6, 0.42, 0.12), (0, 0, 0), "cardboard", bevel=0.01)
    for i in range(4):
        for j in range(3):
            box((0.13, 0.12, 0.02), (-0.21 + i * 0.14, -0.13 + j * 0.13, 0.12), "#5a3424" if (i + j) % 2 else "#e8dcc8", bevel=0.004)
    tag("schokolade", (0, -0.21, 0.1), w=0.12, h=0.05)


def kaffee():
    _low()
    box((0.62, 0.44, 0.12), (0, 0, 0), "cardboard", bevel=0.01)
    for i in range(4):
        for j in range(2):
            x, y = -0.22 + i * 0.145, -0.09 + j * 0.18
            box((0.11, 0.07, 0.2), (x, y, 0.12), "#3a2a22" if (i + j) % 2 else "#8a2a2a", bevel=0.02)
            box((0.112, 0.072, 0.03), (x, y, 0.26), "gold", bevel=0.005)
    tag("kaffee", (0, -0.221, 0.1), w=0.12, h=0.05)


def verarbeitete_meeresfruechte():
    _low()
    box((0.62, 0.44, 0.03), (0, 0, 0), "cardboard", bevel=0.005)
    for k in range(2):
        for i in range(5):
            for j in range(3):
                x, y = -0.24 + i * 0.12, -0.13 + j * 0.13
                cyl(0.055, 0.08, (x, y, 0.03 + k * 0.085), "stainless", verts=10, bevel=0.0)
                cyl(0.056, 0.05, (x, y, 0.045 + k * 0.085), "#2f6f9e", verts=10, bevel=0.0)
    tag("verarbeitete_meeresfruechte", (0, -0.22, 0.02), w=0.12, h=0.02)


def pharmazeutische_wirkstoffe():
    _low()
    box((0.62, 0.42, 0.03), (0, 0, 0), "steel_dark", bevel=0.005)
    for i, x in enumerate((-0.15, 0.15)):
        cyl(0.13, 0.36, (x, 0, 0.03), "white", verts=16, bevel=0.012)
        cyl(0.135, 0.05, (x, 0, 0.36), "blue", verts=16, bevel=0.008)
        box((0.12, 0.006, 0.1), (x, -0.13, 0.2), "offwhite", bevel=0.0)
    tag("pharmazeutische_wirkstoffe", (-0.15, -0.135, 0.18), w=0.08, h=0.05)


def medikamente():
    _low()
    box((0.6, 0.42, 0.22), (0, 0, 0), "white", bevel=0.015)
    for i in range(5):
        for j in range(3):
            box((0.1, 0.12, 0.08), (-0.22 + i * 0.11, -0.13 + j * 0.13, 0.22), "white" if (i + j) % 2 else "#d8e8f0", bevel=0.006)
            box((0.1, 0.004, 0.02), (-0.22 + i * 0.11, -0.13 + j * 0.13 - 0.061, 0.26), "red" if j % 2 else "blue", bevel=0.0)
    box((0.08, 0.006, 0.08), (0.2, -0.212, 0.06), "red", bevel=0.0)
    box((0.026, 0.008, 0.06), (0.2, -0.214, 0.07), "white", bevel=0.0)
    box((0.06, 0.008, 0.02), (0.2, -0.214, 0.09), "white", bevel=0.0)
    tag("medikamente", (-0.12, -0.212, 0.18), w=0.12, h=0.05)


def moebel():
    _low()                                                     # armchair
    box((0.62, 0.5, 0.06), (0, 0, 0.04), "wood", bevel=0.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.02, 0.04, (sx * 0.26, sy * 0.2, 0), "wood", verts=8)
    box((0.5, 0.44, 0.12), (0.03, 0, 0.1), "#6a7f8f", bevel=0.05)
    box((0.12, 0.46, 0.42), (-0.24, 0, 0.1), "#6a7f8f", bevel=0.05)
    for sy in (-1, 1):
        box((0.56, 0.1, 0.24), (0, sy * 0.21, 0.1), "#5a6f7f", bevel=0.045)
    blob(0.1, (-0.12, 0.0, 0.32), "#c9b896", scale=(0.6, 1.3, 1), segs=10)
    tag("moebel", (0.2, -0.26, 0.3), w=0.1, h=0.05)


def kleidung():
    _low()
    box((0.6, 0.42, 0.03), (0, 0, 0), "cardboard", bevel=0.005)
    cols = ["#3c4a6a", "#c9c0b0", "#8a3a3a", "#4a6a5a", "#d8d0c0", "#2a2a2e"]
    for s in range(2):
        for k in range(5):
            box((0.26, 0.32, 0.045), (-0.14 + s * 0.29, 0.0, 0.03 + k * 0.047), cols[(k + s * 3) % 6], bevel=0.018)
            box((0.1, 0.006, 0.03), (-0.14 + s * 0.29, -0.162, 0.04 + k * 0.047), "#ffffff" if k % 2 else "#d0c8b8", bevel=0.0)
    tag("kleidung", (0, -0.212, 0.02), w=0.12, h=0.02)


def schmuck():
    _low()
    box((0.38, 0.28, 0.12), (0, 0, 0), "#2a2440", bevel=0.03)
    box((0.34, 0.24, 0.02), (0, 0, 0.1), "#5a3a6a", bevel=0.0)
    box((0.38, 0.04, 0.26), (0, 0.13, 0.1), "#2a2440", bevel=0.02, rx=-0.25)
    torus(0.04, 0.008, (-0.08, 0, 0.16), "gold", axis="X", segs=14)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.018, location=(-0.08, 0, 0.215))
    bpy.context.active_object.data.materials.append(mat("glass_light"))
    torus(0.06, 0.005, (0.08, 0, 0.12), "silver", axis="Z", segs=18)
    tag("schmuck", (0, -0.14, 0.1), w=0.1, h=0.04)


def geschliffene_diamanten():
    _low()
    box((0.46, 0.34, 0.08), (0, 0, 0), "black", bevel=0.02)
    for i in range(4):
        for j in range(3):
            x, y = -0.16 + i * 0.107, -0.1 + j * 0.1
            cone(0.035, 0.0, 0.035, (x, y, 0.06), "glass_light", verts=8, flip=True)
            cone(0.035, 0.022, 0.015, (x, y, 0.095), "glass_light", verts=8)
    tag("geschliffene_diamanten", (0, -0.17, 0.07), w=0.1, h=0.04)


def linsen():
    _low()
    box((0.52, 0.38, 0.05), (0, 0, 0), "graphite", bevel=0.01)
    for i in range(4):
        for j in range(3):
            x, y = -0.18 + i * 0.12, -0.11 + j * 0.11
            cyl(0.045, 0.01, (x, y, 0.05), "steel_dark", verts=14, bevel=0.0)
            dome(0.04, (x, y, 0.055), "glass_light", segs=12, squash=0.35)
    tag("linsen", (0, -0.19, 0.045), w=0.1, h=0.035)


# ---------------------------------------------------------------- components
def motor():
    _low()
    box((0.56, 0.4, 0.06), (0, 0, 0), "steel_dark", bevel=0.01)
    box((0.42, 0.28, 0.22), (0, 0, 0.06), "#5a6068", bevel=0.03)
    box((0.38, 0.2, 0.08), (0, 0, 0.27), "graphite", bevel=0.02)
    for i in range(4):
        cyl(0.03, 0.04, (-0.15 + i * 0.1, 0, 0.36), "steel_light", verts=8)
    cyl(0.09, 0.04, (-0.23, 0, 0.17), "steel_dark", axis="X", verts=14)
    for sy in (-1, 1):
        cyl(0.025, 0.2, (0.0, sy * 0.16, 0.24), "steel_light", axis="X", verts=8, bevel=0.0)
    tag("motor", (0.1, -0.2, 0.06), w=0.1, h=0.04, facing="+Z")


def getriebe():
    _low()
    box((0.56, 0.4, 0.05), (0, 0, 0), "steel_dark", bevel=0.01)
    box((0.36, 0.3, 0.28), (-0.04, 0, 0.05), "#4a6a8a", bevel=0.04)
    cyl(0.13, 0.08, (0.18, 0, 0.2), "#4a6a8a", axis="X", verts=16)
    cyl(0.04, 0.12, (0.26, 0, 0.2), "steel_light", axis="X", verts=10)
    cyl(0.03, 0.1, (-0.26, 0, 0.14), "steel_light", axis="X", verts=10)
    for i in range(5):
        box((0.3, 0.008, 0.02), (-0.04, -0.152, 0.1 + i * 0.04), "#3a5a7a", bevel=0.0)
    tag("getriebe", (-0.04, -0.152, 0.3), w=0.1, h=0.04)


def elektromotor():
    _low()
    box((0.56, 0.36, 0.05), (0, 0, 0), "steel_dark", bevel=0.01)
    for sx in (-1, 1):
        box((0.06, 0.26, 0.1), (sx * 0.15, 0, 0.05), "steel_dark", bevel=0.01)
    cyl(0.14, 0.44, (0, 0, 0.27), "blue", axis="X", verts=18, bevel=0.01)
    for i in range(8):
        a = i * math.pi / 8 + 0.2
        box((0.36, 0.012, 0.035), (0, math.cos(a) * 0.145, 0.27 + math.sin(a) * 0.145 - 0.017), "blue_dark", bevel=0.0, rx=a)
    cyl(0.03, 0.1, (0.26, 0, 0.27), "steel_light", axis="X", verts=10)
    box((0.12, 0.1, 0.07), (0, 0, 0.4), "blue_dark", bevel=0.01)
    tag("elektromotor", (-0.1, -0.18, 0.05), w=0.1, h=0.04, facing="+Z")


def reifen():
    _low()
    for k in range(3):
        tire((0, 0, k * 0.15), r=0.3, w=0.15)
    tag("reifen", (0, -0.0, 0.45), w=0.1, h=0.05, facing="+Z")


def rotorblaetter():
    _low()
    for sx in (-1, 1):
        box((0.08, 0.3, 0.12), (sx * 0.22, 0, 0), "yellow", bevel=0.01)
    blob(0.1, (0.0, 0, 0.2), "#e4e6e8", scale=(3.6, 1.2, 0.35), segs=12)
    cyl(0.07, 0.08, (-0.33, 0, 0.2), "steel_light", axis="X", verts=14)
    tag("rotorblaetter", (0.22, -0.15, 0.06), w=0.06, h=0.04)


def akkupack():
    _low()
    battery_pack((0, 0, 0), color="teal")
    tag("akkupack", (0, -0.225, 0.14), w=0.12, h=0.05)


def lithium_zellen():
    _low()
    box((0.56, 0.4, 0.05), (0, 0, 0), "graphite", bevel=0.008)
    for i in range(7):
        for j in range(5):
            x, y = -0.21 + i * 0.07, -0.14 + j * 0.07
            cyl(0.03, 0.15, (x, y, 0.05), "#3a7a8a", verts=10, bevel=0.0)
            cyl(0.02, 0.008, (x, y, 0.2), "steel_light", verts=8, bevel=0.0)
    tag("lithium_zellen", (0, -0.2, 0.045), w=0.1, h=0.035)


def wafer():
    _low()
    box((0.42, 0.42, 0.04), (0, 0, 0), "white", bevel=0.01)              # wafer carrier (FOUP-like)
    for sx in (-1, 1):                                                   # open cassette: corner posts, wafers visible
        for sy in (-1, 1):
            box((0.03, 0.03, 0.24), (sx * 0.17, sy * 0.17, 0.04), "offwhite", bevel=0.005)
    box((0.06, 0.36, 0.1), (-0.17, 0, 0.04), "offwhite", bevel=0.01)
    wafer_stack((0, 0, 0.04), n=6)
    box((0.4, 0.4, 0.04), (0, 0, 0.28), "white", bevel=0.015)
    box((0.12, 0.06, 0.04), (0, 0, 0.32), "offwhite", bevel=0.01)
    tag("wafer", (0, -0.21, 0.04), w=0.1, h=0.04)


def computerchip():
    _low()
    box((0.56, 0.4, 0.03), (0, 0, 0), "black", bevel=0.005)
    for i in range(5):
        for j in range(3):
            x, y = -0.22 + i * 0.11, -0.12 + j * 0.12
            box((0.08, 0.08, 0.012), (x, y, 0.03), "#5a6a5a", bevel=0.0)
            box((0.06, 0.06, 0.01), (x, y, 0.042), "graphite", bevel=0.003)
            box((0.03, 0.03, 0.004), (x, y, 0.052), "silver", bevel=0.0)
    tag("computerchip", (0, -0.2, 0.028), w=0.1, h=0.02)


def ram_speicher():
    _low()
    box((0.56, 0.4, 0.03), (0, 0, 0), "black", bevel=0.005)
    for j in range(5):
        y = -0.14 + j * 0.07
        box((0.46, 0.012, 0.11), (0, y, 0.03), "#2f6a3a", bevel=0.0)
        box((0.46, 0.014, 0.01), (0, y, 0.03), "gold", bevel=0.0)
        for i in range(6):
            box((0.05, 0.02, 0.04), (-0.19 + i * 0.076, y - 0.004, 0.06), "black", bevel=0.0)
        box((0.46, 0.02, 0.03), (0, y + 0.004, 0.1), "#8a2a2a", bevel=0.004)
    tag("ram_speicher", (0, -0.2, 0.028), w=0.1, h=0.02)


def platine():
    _low()
    box((0.5, 0.36, 0.02), (0, 0, 0.0), "#2f6a3a", bevel=0.004)
    box((0.12, 0.12, 0.015), (-0.08, 0.02, 0.02), "graphite", bevel=0.003)
    for i in range(3):
        box((0.04, 0.1, 0.02), (0.08 + i * 0.05, 0.06, 0.02), "black", bevel=0.002)
    for i in range(5):
        cyl(0.015, 0.04, (0.18, -0.12 + i * 0.05, 0.02), "blue_dark", verts=8, bevel=0.0)
    box((0.08, 0.05, 0.04), (-0.2, -0.13, 0.02), "steel_light", bevel=0.004)
    for i in range(10):
        box((0.25, 0.004, 0.002), (0.0, -0.15 + i * 0.012, 0.02), "gold", bevel=0.0)
    tag("platine", (-0.15, 0.12, 0.02), w=0.08, h=0.04, facing="+Z")


def netzteil():
    _low()
    box((0.36, 0.3, 0.17), (0, 0, 0), "#3a3e44", bevel=0.012)
    torus(0.1, 0.006, (0, 0, 0.17), "steel_light", axis="Z", segs=16)
    for i in range(5):
        box((0.2, 0.006, 0.004), (0, -0.08 + i * 0.04, 0.172), "steel_light", bevel=0.0)
    box((0.006, 0.08, 0.05), (0.18, 0.08, 0.05), "black", bevel=0.0)
    box((0.006, 0.04, 0.03), (0.18, -0.08, 0.06), "red", bevel=0.0)
    tag("netzteil", (0, -0.15, 0.12), w=0.1, h=0.05)


def gehaeuse():
    _low()
    box((0.5, 0.36, 0.02), (0, 0, 0), "steel_light", bevel=0.004)
    for sy in (-1, 1):
        box((0.5, 0.015, 0.28), (0, sy * 0.172, 0.0), "steel_light", bevel=0.003)
    for sx in (-1, 1):
        box((0.015, 0.36, 0.28), (sx * 0.243, 0, 0.0), "steel_light", bevel=0.003)
    box((0.5, 0.36, 0.015), (0, 0, 0.28), "steel_light", bevel=0.003)          # closed lid
    for i in range(5):                                                          # vent slots
        box((0.014, 0.2, 0.003), (-0.12 + i * 0.06, 0.0, 0.294), "steel_dark", bevel=0.0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.009, 0.004, (sx * 0.22, sy * 0.15, 0.294), "steel_dark", verts=8, bevel=0.0)
    for j in range(2):                                                          # connector cut-outs at the back
        box((0.004, 0.07, 0.035), (0.2515, -0.06 + j * 0.12, 0.12), "black", bevel=0.0)
    tag("gehaeuse", (0, -0.18, 0.2), w=0.1, h=0.05)


def gehaeuse_pc():
    _low()
    pc_case((0, 0, 0), color="#c4c8cc")
    tag("gehaeuse_pc", (0, -0.1, 0.3), w=0.08, h=0.05)


def kamera():
    _low()
    box((0.4, 0.3, 0.06), (0, 0, 0), "cardboard", bevel=0.008)
    box((0.22, 0.1, 0.14), (0, 0, 0.06), "black", bevel=0.02)
    box((0.08, 0.1, 0.04), (-0.05, 0, 0.2), "black", bevel=0.01)
    cyl(0.055, 0.1, (0, -0.1, 0.13), "graphite", axis="Y", verts=14)
    cyl(0.04, 0.005, (0, -0.152, 0.13), "glass", axis="Y", verts=14, bevel=0.0)
    cyl(0.012, 0.01, (0.07, 0, 0.2), "red", verts=8)
    tag("kamera", (0.12, -0.15, 0.05), w=0.08, h=0.03)


def brille():
    _low()
    box((0.36, 0.22, 0.1), (0, 0, 0), "white", bevel=0.02)
    for sx in (-1, 1):
        torus(0.045, 0.007, (sx * 0.055, -0.02, 0.15), "black", axis="Y", segs=14)
        cyl(0.042, 0.004, (sx * 0.055, -0.02, 0.15), "glass_light", axis="Y", verts=14, bevel=0.0)
        rod((sx * 0.1, -0.02, 0.16), (sx * 0.1, 0.1, 0.13), 0.005, "black", verts=6)
    rod((-0.012, -0.02, 0.16), (0.012, -0.02, 0.16), 0.005, "black", verts=6)
    tag("brille", (0, -0.11, 0.08), w=0.1, h=0.04)


# ---------------------------------------------------------------- final products (miniatures on a stand)
def _stand(pid, w=0.66, d=0.44):
    box((w, d, 0.04), (0, 0, 0), "graphite", bevel=0.012)
    box((w - 0.04, d - 0.04, 0.008), (0, 0, 0.04), "steel", bevel=0.0)
    tag(pid, (0, -d / 2, 0.035), w=0.12, h=0.025)
    return 0.048


def _car(z, color, length=0.62, electric=False):
    w = 0.3
    box((length, w, 0.11), (0, 0, z + 0.05), color, bevel=0.045)
    box((length * 0.5, w * 0.9, 0.1), (-length * 0.05, 0, z + 0.15), color, bevel=0.04)
    box((length * 0.48, w * 0.92, 0.075), (-length * 0.05, 0, z + 0.16), "glass", bevel=0.025)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.055, 0.04, (sx * length * 0.32, sy * (w / 2 - 0.01), z + 0.055), "rubber", axis="Y", verts=12)
            cyl(0.03, 0.042, (sx * length * 0.32, sy * (w / 2 - 0.01), z + 0.055), "steel_light", axis="Y", verts=10)
    for sy in (-1, 1):
        box((0.01, 0.05, 0.02), (length / 2, sy * 0.1, z + 0.11), "screen" if electric else "lamp_amber", bevel=0.0)
        box((0.01, 0.05, 0.02), (-length / 2, sy * 0.1, z + 0.11), "lamp_red", bevel=0.0)
    if electric:
        box((0.06, 0.006, 0.03), (-length * 0.3, -w / 2 - 0.001, z + 0.12), "teal", bevel=0.0)


def auto(): _low(); _car(_stand("auto"), "#8a2a32")
def elektroauto(): _low(); _car(_stand("elektroauto"), "#d3d7db", electric=True)


def smartphone():
    _low()
    z = _stand("smartphone", w=0.4, d=0.3)
    box((0.26, 0.18, 0.05), (0, 0, z), "white", bevel=0.01)                     # box
    box((0.2, 0.12, 0.012), (0, 0, z + 0.05), "black", bevel=0.004)
    box((0.185, 0.105, 0.003), (0, 0, z + 0.062), "screen", bevel=0.0)


def pc():
    _low()
    z = _stand("pc", w=0.66, d=0.44)
    pc_case((-0.2, 0.05, z), color="graphite")
    box((0.06, 0.04, 0.12), (0.12, 0.08, z), "graphite", bevel=0.008)             # monitor foot
    box((0.36, 0.03, 0.22), (0.12, 0.08, z + 0.1), "black", bevel=0.008)
    box((0.33, 0.004, 0.19), (0.12, 0.064, z + 0.115), "screen", bevel=0.0)
    box((0.28, 0.1, 0.02), (0.12, -0.1, z), "graphite", bevel=0.005)              # keyboard


def windkraftanlage():
    _low()
    z = _stand("windkraftanlage", w=0.44, d=0.44)
    cyl(0.035, 0.52, (0, 0, z), "white", verts=12, r2=0.02, bevel=0.0)
    box((0.04, 0.3, 0.012), (0.0, 0.0, z), "steel", bevel=0.0)
    box((0.1, 0.05, 0.05), (0.01, 0, z + 0.5), "white", bevel=0.015)
    cone(0.025, 0.0, 0.04, (0.06, 0, z + 0.505), "white", verts=10)
    bpy.context.active_object.rotation_euler = (0, math.pi / 2, 0)
    for k in range(3):
        a = k * 2 * math.pi / 3 + 0.3
        tip = (0.07, math.cos(a) * 0.3, z + 0.525 + math.sin(a) * 0.3)
        rod((0.07, 0, z + 0.525), tip, 0.012, "white", verts=6)


def flugzeug():
    _low()
    z = _stand("flugzeug", w=0.7, d=0.6)
    cyl(0.03, 0.11, (0, 0, z), "steel_dark", verts=8)
    zz = z + 0.15
    cyl(0.05, 0.56, (0, 0, zz), "white", axis="X", verts=14, bevel=0.0)
    dome(0.05, (0.28, 0, zz), "white", segs=14, squash=1.4)
    bpy.context.active_object.rotation_euler = (0, math.pi / 2, 0)
    cone(0.05, 0.015, 0.12, (-0.34, 0, zz - 0.06), "white", verts=14)
    bpy.context.active_object.rotation_euler = (0, -math.pi / 2, 0)
    box((0.14, 0.62, 0.012), (0.0, 0, zz - 0.02), "offwhite", bevel=0.004)        # wings
    box((0.07, 0.22, 0.008), (-0.31, 0, zz + 0.01), "offwhite", bevel=0.003)
    box((0.09, 0.008, 0.11), (-0.33, 0, zz + 0.02), "blue", bevel=0.003)          # fin
    for sy in (-1, 1):
        cyl(0.022, 0.08, (0.03, sy * 0.14, zz - 0.045), "steel_light", axis="X", verts=10)
    box((0.3, 0.004, 0.012), (0.05, -0.051, zz + 0.01), "glass", bevel=0.0)


def frachtschiff():
    _low()
    z = _stand("frachtschiff", w=0.72, d=0.3)
    box((0.66, 0.18, 0.08), (0, 0, z), "#2a3a4a", bevel=0.03)
    box((0.66, 0.18, 0.02), (0, 0, z), "red", bevel=0.01)
    cone(0.09, 0.0, 0.09, (0.33, 0, z + 0.0), "#2a3a4a", verts=4)
    box((0.1, 0.16, 0.12), (-0.25, 0, z + 0.08), "white", bevel=0.01)
    box((0.1, 0.162, 0.02), (-0.25, 0, z + 0.17), "glass", bevel=0.0)
    cols = ["#b5483d", "#2f6f9e", "#d9822b", "#4f7a52", "#d3d7db"]
    for i in range(5):
        for k in range(2):
            box((0.075, 0.15, 0.04), (-0.13 + i * 0.08, 0, z + 0.08 + k * 0.042), cols[(i + k) % 5], bevel=0.004)


def kernkraftwerk():
    _low()
    z = _stand("kernkraftwerk", w=0.66, d=0.44)
    cyl(0.16, 0.16, (-0.15, 0, z), "concrete", verts=20, r2=0.11, bevel=0.0)       # cooling tower
    cyl(0.11, 0.16, (-0.15, 0, z + 0.16), "concrete", verts=20, r2=0.13, bevel=0.0)
    cyl(0.1, 0.16, (0.17, 0.05, z), "white", verts=18, bevel=0.0)                   # reactor
    dome(0.1, (0.17, 0.05, z + 0.16), "white", segs=18)
    box((0.18, 0.14, 0.1), (0.15, -0.12, z), "offwhite", bevel=0.008)
    cyl(0.02, 0.2, (0.28, -0.12, z), "red", verts=8)


def gaskraftwerk():
    _low()
    z = _stand("gaskraftwerk", w=0.66, d=0.44)
    box((0.4, 0.26, 0.18), (-0.06, 0, z), "#9aa4ae", bevel=0.01)
    box((0.4, 0.26, 0.02), (-0.06, 0, z + 0.18), "steel_dark", bevel=0.004)
    for i in range(2):
        cyl(0.035, 0.36, (0.22, -0.08 + i * 0.16, z), "steel_light", verts=12, bevel=0.0)
        cyl(0.037, 0.03, (0.22, -0.08 + i * 0.16, z + 0.33), "red", verts=12, bevel=0.0)
    box((0.1, 0.18, 0.08), (0.22, 0, z), "steel", bevel=0.008)
    for i in range(3):
        box((0.06, 0.06, 0.03), (-0.18 + i * 0.12, -0.06, z + 0.2), "steel_dark", bevel=0.005)


def fertighaus_modul():
    _low()
    box((0.66, 0.44, 0.04), (0, 0, 0), "steel_dark", bevel=0.006)
    box((0.6, 0.4, 0.26), (0, 0, 0.04), "cream", bevel=0.01)
    for i in range(3):
        box((0.1, 0.006, 0.09), (-0.2 + i * 0.2, -0.203, 0.15), "glass", bevel=0.0)
        box((0.11, 0.008, 0.012), (-0.2 + i * 0.2, -0.204, 0.14), "white", bevel=0.0)
    box((0.08, 0.006, 0.16), (0.27, -0.203, 0.05), "brown", bevel=0.0)
    box((0.64, 0.24, 0.02), (0, -0.1, 0.33), "#7a3a32", bevel=0.004, rx=0.5)
    box((0.64, 0.24, 0.02), (0, 0.1, 0.33), "#7a3a32", bevel=0.004, rx=-0.5)
    tag("fertighaus_modul", (-0.25, -0.22, 0.04), w=0.1, h=0.03, facing="+Z")


# ---------------------------------------------------------------- registry
PRODUCTS = {pid: globals()[pid] for pid in PCOL}
