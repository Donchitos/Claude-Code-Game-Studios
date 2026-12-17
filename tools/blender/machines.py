"""One detailed model per machine (all 84 from assets/data/factory_machines.json).

Each machine is built at its real footprint: cells x 2 m, minus a 5 cm margin
per side, base centre at the origin, output side +X. The models share
archetypes (smelter, rolling mill, chemical plant, clean room, assembly line,
...) but every machine gets its own layout and its own product on the output
side, so they can be told apart from above.
"""

import math

from kit import *  # noqa: F401,F403  (parts and palette)

H0 = 0.16  # top of the foundation


def fp(cx, cy, color="steel_dark", stripes=True):
    """Foundation for a footprint of cx x cy cells; returns (w, d)."""
    w, d = cx * 2.0 - 0.1, cy * 2.0 - 0.1
    base(w, d, color, h=H0, stripes=stripes)
    return w, d


# ================================================================ products (props)
def car_body(pos, color="blue", length=1.9, electric=False):
    x, y, z = pos
    box((length, 0.85, 0.42), (x, y, z + 0.18), color, bevel=0.14)
    box((length * 0.52, 0.78, 0.36), (x - length * 0.05, y, z + 0.56), color, bevel=0.13)
    box((length * 0.5, 0.8, 0.26), (x - length * 0.05, y, z + 0.6), "glass", bevel=0.08)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.17, 0.12, (x + sx * length * 0.32, y + sy * 0.4, z + 0.17), "rubber", axis="Y", verts=16)
            cyl(0.09, 0.13, (x + sx * length * 0.32, y + sy * 0.4, z + 0.17), "steel_light", axis="Y", verts=12)
    box((0.04, 0.6, 0.08), (x + length / 2 + 0.005, y, z + 0.38), "lamp_amber" if not electric else "screen", bevel=0.01)
    if electric:
        box((0.25, 0.1, 0.12), (x - length * 0.3, y - 0.43, z + 0.4), "teal", bevel=0.02)


def engine_block(pos, color="steel"):
    x, y, z = pos
    box((0.6, 0.45, 0.4), (x, y, z), color, bevel=0.03)
    box((0.62, 0.32, 0.12), (x, y, z + 0.4), "graphite", bevel=0.02)
    for i in range(4):
        cyl(0.045, 0.06, (x - 0.21 + i * 0.14, y, z + 0.52), "steel_light", verts=10)
    cyl(0.12, 0.06, (x - 0.33, y, z + 0.2), "steel_dark", axis="X", verts=16)


def gear(pos, r=0.25, w=0.08, color="steel_light", axis="Z", teeth=14):
    x, y, z = pos
    cyl(r * 0.88, w, pos, color, axis=axis, verts=24)
    for i in range(teeth):
        a = i * 2 * math.pi / teeth
        if axis == "Z":
            box((r * 0.2, r * 0.15, w), (x + math.cos(a) * r * 0.92, y + math.sin(a) * r * 0.92, z), color, bevel=0.003, rz=a)
        elif axis == "X":
            box((w, r * 0.15, r * 0.2), (x, y + math.cos(a) * r * 0.92, z + math.sin(a) * r * 0.92 - r * 0.1), color, bevel=0.003, rx=a)
    cyl(r * 0.25, w + 0.01, (x, y, z - 0.005) if axis == "Z" else pos, "steel_dark", axis=axis, verts=12, bevel=0.0)


def tire(pos, r=0.36, w=0.24, axis="Z"):
    x, y, z = pos
    p = (x, y, z) if axis == "Z" else pos
    torus(r * 0.72, r * 0.3, (x, y, z + w / 2) if axis == "Z" else pos, "rubber", axis=axis, segs=28)
    cyl(r * 0.45, w * 0.6, (x, y, z + w * 0.2) if axis == "Z" else pos, "steel_dark", axis=axis, verts=20)


def phone(pos, rz=0.0):
    x, y, z = pos
    box((0.16, 0.08, 0.012), pos, "black", bevel=0.004, rz=rz)
    box((0.145, 0.07, 0.002), (x, y, z + 0.012), "screen", bevel=0.0, rz=rz)


def pc_case(pos, color="graphite"):
    x, y, z = pos
    box((0.45, 0.2, 0.45), pos, color, bevel=0.02)
    box((0.005, 0.16, 0.38), (x + 0.226, y, z + 0.035), "glass_light", bevel=0.0)
    cyl(0.012, 0.005, (x - 0.12, y - 0.102, z + 0.38), "lamp_green", axis="Y", verts=8)


def battery_pack(pos, color="teal"):
    x, y, z = pos
    box((0.7, 0.45, 0.18), pos, color, bevel=0.03)
    for i in range(3):
        box((0.62, 0.02, 0.02), (x, y - 0.15 + i * 0.15, z + 0.18), "steel_light", bevel=0.0)
    box((0.08, 0.1, 0.05), (x + 0.3, y, z + 0.18), "lamp_red", bevel=0.005)


def wafer_stack(pos, n=5):
    x, y, z = pos
    for i in range(n):
        cyl(0.15, 0.008, (x, y, z + i * 0.0105), "silver", verts=28, bevel=0.0)
        cyl(0.13, 0.002, (x, y, z + i * 0.0105 + 0.008), "purple", verts=28, bevel=0.0)


def cheese_wheel(pos, r=0.2, h=0.12):
    cyl(r, h, pos, "yellow", verts=24, bevel=0.03)


def bread_tray(pos):
    x, y, z = pos
    box((0.6, 0.4, 0.06), pos, "steel_light", bevel=0.01)
    for i in range(3):
        for j in range(2):
            box((0.16, 0.12, 0.08), (x - 0.18 + i * 0.18, y - 0.08 + j * 0.16, z + 0.06), "wood_light", bevel=0.04)


def choco_bars(pos, n=4):
    x, y, z = pos
    for i in range(n):
        box((0.22, 0.09, 0.02), (x, y - (n - 1) * 0.055 + i * 0.11, z), "brown", bevel=0.006)


def bag(pos, color="white", rz=0.0):
    x, y, z = pos
    box((0.55, 0.35, 0.16), pos, color, bevel=0.06, rz=rz)


def bag_pallet(pos, color="white", layers=3, label="green"):
    x, y, z = pos
    zz = pallet(pos)
    for k in range(layers):
        for i in range(2):
            for j in range(2):
                bag((x - 0.28 + i * 0.56, y - 0.19 + j * 0.38, zz + k * 0.16), color, rz=0.0)
        box((0.3, 0.004, 0.08), (x - 0.28, y - 0.37, zz + k * 0.16 + 0.04), label, bevel=0.0)


def glass_sheets(pos, n=6, w=1.2, h=0.9):
    x, y, z = pos
    box((w + 0.1, 0.5, 0.08), pos, "steel_dark", bevel=0.01)
    box((0.06, 0.06, h), (x - w / 2, y + 0.2, z), "steel_dark", bevel=0.005)
    box((0.06, 0.06, h), (x + w / 2, y + 0.2, z), "steel_dark", bevel=0.005)
    for i in range(n):
        box((w, 0.012, h), (x, y - 0.15 + i * 0.05, z + 0.08), "glass_light", bevel=0.0, rx=-0.12)


def paper_roll(pos, r=0.35, w=1.2, color="white", axis="Y"):
    cyl(r, w, pos, color, axis=axis, verts=28, bevel=0.015)
    cyl(r * 0.25, w + 0.02, pos, "beige", axis=axis, verts=14, bevel=0.0)


def log(pos, r=0.2, length=2.0, axis="X"):
    cyl(r, length, pos, "wood", axis=axis, verts=14, bevel=0.02)
    x, y, z = pos
    for e in (-1, 1):
        p = (x + e * length / 2, y, z) if axis == "X" else (x, y + e * length / 2, z)
        cyl(r * 0.95, 0.01, p, "wood_light", axis=axis, verts=14, bevel=0.0)


def planks(pos, n=6, length=1.6):
    x, y, z = pos
    for k in range(3):
        for i in range(n // 3 + 1):
            box((length, 0.18, 0.05), (x, y - 0.2 + i * 0.2, z + k * 0.07), "wood_light", bevel=0.005)


def bricks(pos, color="brick", rows=3):
    x, y, z = pos
    zz = pallet(pos)
    for k in range(rows):
        for i in range(4):
            for j in range(3):
                box((0.24, 0.115, 0.07), (x - 0.4 + i * 0.26 + (0.06 if k % 2 else 0), y - 0.25 + j * 0.25, zz + k * 0.075), color, bevel=0.008)


def tiles(pos, color="cream"):
    x, y, z = pos
    zz = pallet(pos)
    for i in range(2):
        for j in range(2):
            for k in range(8):
                box((0.5, 0.36, 0.015), (x - 0.27 + i * 0.54, y - 0.19 + j * 0.38, zz + k * 0.018), color if k % 4 else "white", bevel=0.002)


def garment_rack(pos, colors=("fabric", "red", "green", "beige", "blue")):
    x, y, z = pos
    for s in (-1, 1):
        box((0.04, 0.4, 0.04), (x + s * 0.6, y, z), "steel_dark", bevel=0.005)
        cyl(0.02, 1.4, (x + s * 0.6, y, z), "steel_light", verts=8)
    rod((x - 0.6, y, z + 1.38), (x + 0.6, y, z + 1.38), 0.015, "steel_light", verts=8)
    for i, c in enumerate(colors * 2):
        box((0.06, 0.38, 0.75), (x - 0.5 + i * 0.11, y, z + 0.62), c, bevel=0.025)


def sofa(pos, color="fabric"):
    x, y, z = pos
    box((1.2, 0.6, 0.28), (x, y, z + 0.1), color, bevel=0.06)
    for fx in (-0.52, 0.52):
        for fy in (-0.22, 0.22):
            box((0.06, 0.06, 0.12), (x + fx, y + fy, z), "black", bevel=0.01)
    box((1.2, 0.16, 0.4), (x, y + 0.24, z + 0.3), color, bevel=0.06)
    for s in (-1, 1):
        box((0.14, 0.6, 0.3), (x + s * 0.6, y, z + 0.25), color, bevel=0.05)


def table_furniture(pos):
    x, y, z = pos
    box((0.9, 0.6, 0.04), (x, y, z + 0.6), "wood_light", bevel=0.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.05, 0.05, 0.6), (x + sx * 0.4, y + sy * 0.25, z), "wood", bevel=0.005)


def plane_fuselage(pos, length=7.0, r=0.75):
    x, y, z = pos
    cyl(r, length * 0.7, (x, y, z), "white", axis="X", verts=32)
    sphere(r, (x + length * 0.35, y, z), "white", segs=28)
    cyl(r, length * 0.3, (x - length * 0.5, y, z + r * 0.1), "white", axis="X", verts=32, r2=r * 0.35)
    box((0.3, 0.55, 0.22), (x + length * 0.35 + r * 0.55, y, z + r * 0.42), "glass", bevel=0.05, ry=0.5)   # cockpit
    for i in range(10):
        box((0.12, 0.02, 0.14), (x - length * 0.28 + i * 0.42, y - r * 0.968 - 0.002, z + r * 0.25 - 0.07), "glass", bevel=0.01)
    box((length * 0.75, 0.02, 0.06), (x - length * 0.05, y - r - 0.004, z - r * 0.05), "blue", bevel=0.0)
    for s in (-1, 1):
        box((1.6, 2.4, 0.12), (x - 0.4, y + s * (r + 1.1), z - r * 0.35), "offwhite", bevel=0.04, rz=s * 0.3)
        cyl(0.32, 1.0, (x + 0.1, y + s * (r + 1.0), z - r * 0.6), "steel_light", axis="X", verts=20)
    box((0.9, 0.12, 1.2), (x - length * 0.62, y, z + r * 0.2), "offwhite", bevel=0.04)


def ship_hull(pos, length=8.0, beam_w=3.0, h=2.0, color="red"):
    x, y, z = pos
    box((length * 0.8, beam_w, h * 0.45), (x - length * 0.05, y, z), color, bevel=0.2)
    box((length * 0.8, beam_w, h * 0.55), (x - length * 0.05, y, z + h * 0.45), "blue_dark", bevel=0.1)
    cyl(beam_w / 2, h * 0.98, (x + length * 0.35, y, z), "blue_dark", verts=24, r2=beam_w * 0.3)
    box((length * 0.78, beam_w + 0.02, 0.06), (x - length * 0.05, y, z + h * 0.43), "white", bevel=0.0)
    box((length * 0.15, beam_w * 0.8, h * 0.9), (x - length * 0.38, y, z + h), "white", bevel=0.05)
    box((length * 0.16, beam_w * 0.82, 0.25), (x - length * 0.38, y, z + h * 1.65), "glass", bevel=0.03)
    for i in range(3):
        for j in range(2):
            box((length * 0.14, beam_w * 0.38, 0.45), (x - 0.4 + i * length * 0.16, y - beam_w * 0.2 + j * beam_w * 0.4, z + h),
                ("orange", "blue", "green", "steel_light", "red", "yellow")[i * 2 + j], bevel=0.02)


def nacelle(pos, length=3.0, r=0.8):
    x, y, z = pos
    box((length, r * 1.8, r * 1.8), (x, y, z), "white", bevel=0.35)
    sphere(r * 0.75, (x + length / 2 + 0.2, y, z + r * 0.9), "white", segs=24)
    for k in range(3):
        a = k * 2 * math.pi / 3 + 0.3
        rod((x + length / 2 + 0.35, y, z + r * 0.9),
            (x + length / 2 + 0.45, y + math.cos(a) * 1.3, z + r * 0.9 + math.sin(a) * 1.3), 0.16, "offwhite", verts=14)
    box((0.05, 0.4, 0.2), (x - length / 2 - 0.02, y, z + r * 1.2), "steel_light", bevel=0.01)


def house_panel(pos, w=2.4, h=2.2, window=True, rz=0.0):
    x, y, z = pos
    box((w, 0.2, h), pos, "cream", bevel=0.02, rz=rz)
    if window:
        box((0.7, 0.22, 0.8), (x - w * 0.15 * math.cos(rz), y - w * 0.15 * math.sin(rz), z + 0.9), "glass", bevel=0.02, rz=rz)
        box((0.8, 0.23, 0.06), (x - w * 0.15 * math.cos(rz), y - w * 0.15 * math.sin(rz), z + 0.86), "white", bevel=0.01, rz=rz)


def bottles(pos, color="glass_light", nx=4, ny=3):
    x, y, z = pos
    for i in range(nx):
        for j in range(ny):
            px, py = x - (nx - 1) * 0.06 + i * 0.12, y - (ny - 1) * 0.06 + j * 0.12
            cyl(0.045, 0.2, (px, py, z), color, verts=12, bevel=0.0)
            cyl(0.02, 0.06, (px, py, z + 0.2), color, verts=8, bevel=0.0)


def pill_boxes(pos, nx=4, ny=3):
    x, y, z = pos
    for i in range(nx):
        for j in range(ny):
            box((0.12, 0.07, 0.05), (x - (nx - 1) * 0.07 + i * 0.14, y - (ny - 1) * 0.045 + j * 0.09, z), "white", bevel=0.008)
            box((0.06, 0.071, 0.02), (x - (nx - 1) * 0.07 + i * 0.14, y - (ny - 1) * 0.045 + j * 0.09, z + 0.015), "teal", bevel=0.0)


def paint_cans(pos, colors=("red", "blue", "yellow", "green")):
    x, y, z = pos
    for i, c in enumerate(colors):
        for j in range(2):
            px, py = x - 0.3 + i * 0.2, y - 0.1 + j * 0.2
            cyl(0.08, 0.2, (px, py, z), "silver", verts=16)
            cyl(0.081, 0.08, (px, py, z + 0.06), c, verts=16, bevel=0.0)


def coffee_bags(pos, color="brown"):
    x, y, z = pos
    for i in range(3):
        for j in range(2):
            box((0.14, 0.09, 0.24), (x - 0.18 + i * 0.18, y - 0.06 + j * 0.13, z), color, bevel=0.025)
            box((0.1, 0.092, 0.06), (x - 0.18 + i * 0.18, y - 0.06 + j * 0.13, z + 0.1), "cream", bevel=0.0)


def fish_crate(pos):
    x, y, z = pos
    box((0.6, 0.4, 0.18), pos, "blue_light", bevel=0.02)
    box((0.54, 0.34, 0.02), (x, y, z + 0.15), "white", bevel=0.0)
    for i in range(3):
        box((0.42, 0.08, 0.04), (x, y - 0.1 + i * 0.1, z + 0.16), "silver", bevel=0.02)


def cable_drum(pos, color="copper"):
    x, y, z = pos
    spool((x, y, z + 0.45), r=0.45, w=0.5, color=color, axis="Y")


def lens_tray(pos):
    x, y, z = pos
    box((0.5, 0.35, 0.03), pos, "black", bevel=0.005)
    for i in range(4):
        for j in range(3):
            dome(0.045, (x - 0.18 + i * 0.12, y - 0.11 + j * 0.11, z + 0.03), "glass_light", segs=14, squash=0.35)


# ================================================================ archetypes
def smelter_crucible(w, d, metal="copper", n=2, hood=True):
    """Induction furnaces in a steel frame, fume hood, ingot casting line to +X."""
    platform(w * 0.5, d * 0.62, (-w * 0.18, 0.1, H0), 0.9, rails="nsw")
    for i in range(n):
        cy = 0.1 - d * 0.16 + i * (d * 0.32 / max(1, n - 1)) if n > 1 else 0.1
        cx = -w * 0.18
        box((0.9, 0.9, 0.95), (cx, cy, H0), "blue_dark", bevel=0.04)
        cyl(0.42, 0.55, (cx, cy, H0 + 0.95), "steel_dark", verts=24)
        cyl(0.34, 0.03, (cx, cy, H0 + 1.5), "glow_hot", verts=24, bevel=0.0)
        torus(0.4, 0.05, (cx, cy, H0 + 1.48), "brick", segs=24)
        cyl(0.07, 0.25, (cx + 0.42, cy, H0 + 1.3), "steel_dark", axis="X", verts=10)
    if hood:
        box((1.4, d * 0.7, 0.35), (-w * 0.18, 0.1, H0 + 2.35), "steel_light", bevel=0.05)
        cone(0.7, 0.25, 0.5, (-w * 0.18, 0.1, H0 + 2.7), "steel_light", verts=4)
        duct([(-w * 0.18, 0.1, H0 + 3.4), (-w * 0.4, d * 0.38, H0 + 3.4)], 0.32)
        chimney((-w * 0.4, d * 0.38, H0), r=0.2, h=4.2)
        for sx in (-1, 1):
            box((0.1, 0.1, 2.35), (-w * 0.18 + sx * 0.65, 0.1 + d * 0.33, H0), "steel_dark", bevel=0.01)
            box((0.1, 0.1, 2.35), (-w * 0.18 + sx * 0.65, 0.1 - d * 0.33, H0), "steel_dark", bevel=0.01)
    # ingot casting conveyor
    roller_conveyor(w * 0.42, (w * 0.28, -0.05, H0), width=0.7, h=0.7, belt=True)
    for i in range(4):
        x = w * 0.1 + i * 0.36
        box((0.3, 0.5, 0.08), (x, -0.05, H0 + 0.72), "steel_dark", bevel=0.01)
        box((0.24, 0.12, 0.06), (x, -0.05, H0 + 0.78), metal, bevel=0.015)
    ingots((w * 0.36, d * 0.33, H0), metal, nx=3, ny=2, layers=3)
    control_panel((-w * 0.42, -d * 0.36, H0), "+X")
    gas_bottle((w * 0.42, -d * 0.4, H0), "blue")
    gas_bottle((w * 0.42 - 0.25, -d * 0.4, H0), "blue")


def blast_furnace(w, d):
    x0 = -0.35
    for k, (r, h) in enumerate(((0.95, 1.2), (1.05, 1.4), (0.85, 1.0))):
        z = H0 + sum(hh for _, hh in ((0.95, 1.2), (1.05, 1.4), (0.85, 1.0))[:k])
        cyl(r, h, (x0, 0, z), "steel" if k != 1 else "steel_dark", verts=32, r2=(r * 0.95 if k == 2 else None))
        cyl(r * 1.04, 0.08, (x0, 0, z + h - 0.04), "steel_light", verts=32, bevel=0.01)
    for i in range(8):
        a = i * math.pi / 4
        rod((x0 + math.cos(a) * 1.15, math.sin(a) * 1.15, H0 + 1.1), (x0 + math.cos(a) * 0.95, math.sin(a) * 0.95, H0 + 1.0), 0.06, "steel_light", verts=8)
    torus(1.25, 0.12, (x0, 0, H0 + 1.15), "steel_light", segs=32)                       # bustle pipe
    cone(0.6, 0.35, 0.6, (x0, 0, H0 + 3.6), "steel_dark", verts=24)
    for a in (0.6, 2.2, 4.0):
        pipe([(x0 + math.cos(a) * 0.4, math.sin(a) * 0.4, H0 + 4.1), (x0 + math.cos(a) * 0.55, math.sin(a) * 0.55, H0 + 5.2),
              (x0 - 1.1, -1.3, H0 + 5.2), (x0 - 1.1, -1.3, H0 + 2.2)], 0.12, "steel_light", flanges=False) if a == 0.6 else \
            pipe([(x0 + math.cos(a) * 0.4, math.sin(a) * 0.4, H0 + 4.1), (x0 + math.cos(a) * 0.55, math.sin(a) * 0.55, H0 + 5.2),
                  (x0 + math.cos(0.6) * 0.55, math.sin(0.6) * 0.55, H0 + 5.2)], 0.1, "steel_light", flanges=False)   # uptakes join the downcomer
    tank(0.45, 2.0, (x0 - 1.1, -1.3, H0), "steel", top="dome", rings=2, nozzles=False)    # dust catcher
    platform(2.6, 2.6, (x0, 0, H0), 2.7, rails="all", legs=True)
    ladder((x0 - 1.4, 1.1, H0), 2.7, facing="X", cage=True)
    # tapping trough and ladle car at +X
    box((1.0, 0.3, 0.12), (x0 + 1.4, 0, H0 + 0.55), "brick", bevel=0.02)
    box((0.95, 0.18, 0.04), (x0 + 1.4, 0, H0 + 0.65), "glow", bevel=0.0)
    cyl(0.4, 0.55, (0.95, -1.25, H0 + 0.12), "steel_dark", verts=24, r2=0.46)
    cyl(0.36, 0.02, (0.95, -1.25, H0 + 0.66), "glow", verts=24, bevel=0.0)
    box((1.0, 0.6, 0.12), (0.95, -1.25, H0), "steel", bevel=0.02)
    output_bay(w)
    control_panel((w / 2 - 0.5, d / 2 - 0.45, H0), "-Y")


def aluminium_potline(w, d):
    for i in range(4):
        x = -w / 2 + 0.55 + i * 0.72
        box((0.6, d * 0.62, 0.55), (x, -0.15, H0), "steel_dark", bevel=0.03)
        box((0.5, d * 0.55, 0.03), (x, -0.15, H0 + 0.55), "glow", bevel=0.0)
        for j in range(4):
            box((0.12, 0.12, 0.5), (x, -0.15 - d * 0.22 + j * d * 0.145, H0 + 0.55), "graphite", bevel=0.01)
            cyl(0.03, 0.7, (x, -0.15 - d * 0.22 + j * d * 0.145, H0 + 1.0), "copper", verts=8)
        box((0.66, 0.12, 0.1), (x, -0.15, H0 + 1.6), "copper", bevel=0.01, rz=math.pi / 2)
        box((0.14, d * 0.66, 0.12), (x, -0.15, H0 + 1.65), "copper", bevel=0.01)
    box((w * 0.74, 0.16, 0.16), (-w * 0.12, -0.15, H0 + 1.76), "copper", bevel=0.02)               # busbar
    tank(0.5, 2.4, (w * 0.25, d * 0.3, H0), "offwhite", top="cone", bottom="flat", rings=2, legs=0.5)
    pipe([(w * 0.25, d * 0.3, H0 + 3.28), (w * 0.25, d * 0.3, H0 + 4.0), (-w * 0.12, d * 0.3, H0 + 4.0), (-w * 0.12, -0.15, H0 + 1.9)], 0.08, "steel_light")
    gantry(w * 0.72, d * 0.72, 2.8, (-w * 0.12, -0.15, H0), trolley_at=0.6)
    ingots((w * 0.32, -d * 0.3, H0), "silver", nx=3, ny=2, layers=3)
    output_bay(w)
    control_panel((w * 0.38, d * 0.05, H0), "+X")


def converter_steel(w, d):
    # BOF converter on trunnions, ladle, off-gas hood, continuous caster to +X
    cx = -w * 0.26
    for sy in (-1, 1):
        box((0.5, 0.4, 2.0), (cx, sy * 1.15, H0), "blue_dark", bevel=0.04)
        cyl(0.2, 0.3, (cx, sy * 0.98, H0 + 1.8), "steel_light", axis="Y", verts=16)
    torus(1.0, 0.1, (cx, 0, H0 + 1.8), "steel_light", axis="Z", segs=28)                         # trunnion ring
    cyl(0.95, 1.8, (cx, 0, H0 + 0.95), "steel_dark", verts=32, r2=None)
    cone(0.95, 0.55, 0.7, (cx, 0, H0 + 2.75), "steel_dark", verts=32)
    cyl(0.45, 0.02, (cx, 0, H0 + 3.45), "glow_hot", verts=24, bevel=0.0)
    cone(1.2, 0.5, 0.9, (cx, 0, H0 + 3.9), "steel_light", verts=24, flip=True)
    duct([(cx, 0, H0 + 4.8), (cx, 0, H0 + 5.2), (-w / 2 + 0.6, d / 2 - 0.6, H0 + 5.2)], 0.5)
    chimney((-w / 2 + 0.6, d / 2 - 0.6, H0), r=0.32, h=5.5)
    # ladle on a transfer car
    rx = -w * 0.02
    box((1.3, 1.0, 0.25), (rx, -0.9, H0), "yellow", bevel=0.03)
    cyl(0.5, 0.9, (rx, -0.9, H0 + 0.25), "steel_dark", verts=28, r2=0.55)
    cyl(0.47, 0.02, (rx, -0.9, H0 + 1.15), "glow", verts=24, bevel=0.0)
    for k in (-1, 1):
        cyl(0.08, 0.15, (rx + k * 0.58, -0.9, H0 + 0.95), "steel_light", axis="X", verts=12)
    # caster: tundish, curved strand, roller table, slabs
    box((1.0, 0.5, 0.5), (w * 0.12, 0.6, H0 + 1.6), "steel_dark", bevel=0.04)
    for sx in (-1, 1):                                                                             # tundish stand
        box((0.12, 0.12, 1.62), (w * 0.12 + sx * 0.42, 0.6 + 0.3, H0), "steel_dark", bevel=0.01)
    for sy in (-1, 1):                                                                             # strand side frames
        beam((w * 0.12 + 0.15, 0.6 + sy * 0.39, H0 + 1.48), (w * 0.12 + 0.15 + 7 * 0.22, 0.6 + sy * 0.39, H0 + 1.4 - 7 * 0.12), 0.09, "steel_dark")
        box((0.1, 0.1, 1.5), (w * 0.12 + 0.15, 0.6 + sy * 0.39, H0), "steel_dark", bevel=0.01)
    box((0.9, 0.4, 0.04), (w * 0.12, 0.6, H0 + 2.1), "glow", bevel=0.0)
    for k in range(8):
        a = k / 7 * math.pi / 2
        p = (w * 0.12 + math.sin(a) * 1.3, 0.6, H0 + 1.5 - (1 - math.cos(a)) * 1.3 * 0.0 - math.sin(a) * 1.0)
        cyl(0.08, 0.7, (w * 0.12 + 0.15 + k * 0.22, 0.6, H0 + 1.4 - k * 0.12), "steel_light", axis="Y", verts=12)
    roller_conveyor(w * 0.35, (w * 0.32, 0.6, H0), width=0.8, h=0.6, color="steel")
    for k in range(2):
        box((0.9, 0.6, 0.18), (w * 0.24 + k * 1.0, 0.6, H0 + 0.62), "glow" if k == 0 else "steel_dark", bevel=0.02)
    platform(1.8, 0.9, (w * 0.12, 0.6 - 0.95, H0), 1.5, rails="s")
    output_bay(w)
    control_panel((w / 2 - 0.45, -d / 2 + 0.45, H0), "+Y")


def rolling_mill(w, d, product="coil", stands=2, axis_len=None, color="blue"):
    """Mill stands with rolls and drive motors on a line along X, coiler or stack at +X."""
    line_y = -0.25 if d > 2.5 else 0.0
    roller_conveyor(w * 0.92, (0, line_y, H0), width=0.9, h=0.75)
    for i in range(stands):
        x = -w * 0.25 + i * min(1.2, w * 0.5 / max(1, stands - 1) if stands > 1 else 0)
        for sy in (-1, 1):
            box((0.5, 0.25, 1.9), (x, line_y + sy * 0.6, H0), color, bevel=0.04)
        box((0.5, 1.45, 0.3), (x, line_y, H0 + 1.9), color, bevel=0.04)
        for k, rr in ((0, 0.16), (1, 0.16), (-1, 0.28), (2, 0.28)):
            zz = H0 + 0.95 + (0.17 if k == 1 else 0) + (0.48 if k == 2 else 0) - (0.31 if k == -1 else 0)
            cyl(rr, 1.0, (x, line_y, zz), "steel_light", axis="Y", verts=24)
        if d > 2.5:
            cyl(0.13, 0.45, (x, line_y + 0.95, H0 + 1.0), "steel", axis="Y", verts=14)                # drive spindle
            motor((x, line_y + 1.45, H0 + 1.0), axis="Y", r=0.3, length=0.7, color=color, flip=True)   # shaft towards the coupling
            box((0.7, 0.8, 0.65), (x, line_y + 1.45, H0), "steel_dark", bevel=0.03)                 # motor plinth
        for k in (-1, 1):
            cyl(0.1, 0.4, (x + k * 0.12, line_y, H0 + 2.2), "steel", verts=12)
    if product == "coil":
        box((0.9, 0.9, 0.5), (w / 2 - 0.9, line_y, H0), "steel_dark", bevel=0.03)
        cyl(0.42, 0.75, (w / 2 - 0.9, line_y, H0 + 0.95), "silver", axis="Y", verts=28)
        cyl(0.15, 0.8, (w / 2 - 0.9, line_y, H0 + 0.95), "steel_dark", axis="Y", verts=14)
        if d > 2.5:
            coil((w * 0.25, d / 2 - 0.55, H0), r=0.38, color="silver", axis="X")
    elif product == "sheet":
        box((1.1, 0.85, 0.8), (w / 2 - 0.75, line_y, H0), "steel_dark", bevel=0.03)                  # stacking table
        sheet_stack((w / 2 - 0.75, line_y, H0 + 0.8), w=1.0, d=0.75, n=8)
    elif product == "tube":
        tube_rack((w * 0.3 + 0.1, d / 2 - 0.55, H0), length=1.2)                              # clear of the mill motors
    elif product == "wire":
        cable_drum((w / 2 - 0.75, line_y, H0), "copper")
    control_panel((-w / 2 + 0.32, d / 2 - 0.35, H0), "-Y")
    platform(1.2, 0.7, (-w * 0.25, -d / 2 + 0.45, H0), 1.3, rails="s") if d > 2.5 else None


def wire_drawing(w, d, metal="copper"):
    for i in range(4):
        x = -w / 2 + 0.7 + i * 0.75
        box((0.6, 1.1, 0.75), (x, -0.4, H0), "green", bevel=0.04)
        cyl(0.26, 0.18, (x, -0.4, H0 + 0.75), "steel_light", verts=24)
        cyl(0.2, 0.1, (x, -0.4, H0 + 0.93), metal, verts=24, bevel=0.0)
        box((0.15, 0.2, 0.2), (x + 0.3, -0.4, H0 + 0.55), "steel_dark", bevel=0.02)
    rod((-w / 2 + 0.2, -0.4, H0 + 1.0), (w / 2 - 0.9, -0.4, H0 + 1.0), 0.008, metal, verts=6)
    for k in range(2):
        cable_drum((w / 2 - 0.75, -0.6 + k * 1.1, H0), metal)
    spool((-w / 2 + 0.6, d / 2 - 0.5, H0 + 0.35), r=0.35, w=0.4, color=metal)
    box((0.9, 0.5, 0.2), (-w / 2 + 0.6, d / 2 - 0.5, H0), "steel_dark", bevel=0.02)
    tank(0.3, 0.8, (0.2, d / 2 - 0.5, H0), "blue", top="flat", rings=1, nozzles=False)
    pipe([(0.2, d / 2 - 0.5, H0 + 0.84), (0.2, d / 2 - 0.5, H0 + 1.3), (0.2, -0.4, H0 + 1.3), (0.2, -0.4, H0 + 1.0)], 0.04, "steel_light", flanges=False)
    control_panel((w / 2 - 0.4, d / 2 - 0.4, H0), "-Y")


def heat_treatment(w, d):
    furnace_box(1.6, 1.4, 1.7, (-w * 0.2, 0.55, H0), "steel_dark", door_side="+X")
    box((0.12, 1.5, 0.12), (-w * 0.2 + 0.86, 0.55, H0 + 1.69), "steel_dark", bevel=0.01)
    chimney((-w * 0.2 - 0.5, 0.95, H0 + 1.7), r=0.12, h=1.4, bands=False)
    box((1.4, 1.0, 0.8), (w * 0.12, -0.8, H0), "steel", bevel=0.04)                                # quench tank
    box((1.28, 0.88, 0.02), (w * 0.12, -0.8, H0 + 0.79), "blue_dark", bevel=0.0)
    box((0.5, 0.4, 0.06), (w * 0.12, -0.8, H0 + 0.82), "steel_dark", bevel=0.01)
    gantry(2.6, 1.2, 2.6, (-w * 0.03, -0.8, H0), trolley_at=0.65)
    for i in range(3):
        box((0.9, 0.5, 0.05), (w * 0.3, 0.6 + i * 0.0, H0 + 0.6 + i * 0.32), "steel_dark", bevel=0.01)
        for j in range(4):
            box((0.12, 0.35, 0.08), (w * 0.3 - 0.3 + j * 0.2, 0.6, H0 + 0.65 + i * 0.32), "graphite", bevel=0.01)
    frame(1.0, 0.6, 1.6, (w * 0.3, 0.6, H0), "steel_dark", t=0.06, braces=False)
    output_bay(w)
    control_panel((w / 2 - 0.4, d / 2 - 0.4, H0), "-Y")                                  # clear of the gantry and the furnace


def small_press(w, d, part="bolts"):
    press_frame(0.9, 0.7, 1.4, (-0.25, 0.25, H0), "blue")
    box((0.5, 0.5, 0.45), (0.45, -0.45, H0), "steel", bevel=0.03)
    box((0.42, 0.42, 0.02), (0.45, -0.45, H0 + 0.45), "steel_dark", bevel=0.0)
    for i in range(6):
        cyl(0.025, 0.1, (0.35 + (i % 3) * 0.1, -0.5 + (i // 3) * 0.1, H0 + 0.46), "silver", verts=8)
    spool((-0.55, -0.55, H0 + 0.3), r=0.28, w=0.25, color="steel_light", axis="X")
    box((0.3, 0.3, 0.12), (-0.55, -0.55, H0), "steel_dark", bevel=0.01)
    stack_light((0.7, 0.7, H0))


def chem_plant(w, d, theme="white", columns=1, tanks=2, sphere_tanks=0, accent="teal", product=None, flare=False):
    """Chemical plant on 3 x 3 cells with one readable flow, every pipe ends on a nozzle:
    feed from the -X edge -> preheater -> column -> side draws -> tanks -> valves ->
    header -> filling at +X; column vapour line and flare line on the pipe rack at +Y."""
    hr = H0 + 2.455                                                     # rack pipe height
    ry = d / 2 - 0.45
    n_posts = int(w / 1.3) + 1
    for i in range(n_posts):                                            # pipe rack along the back (+Y)
        x = -w / 2 + 0.3 + i * (w - 0.6) / max(1, n_posts - 1)
        box((0.1, 0.1, 2.4), (x, ry, H0), "steel_dark", bevel=0.01)
        box((0.1, 0.7, 0.1), (x, ry, H0 + 2.3), "steel_dark", bevel=0.01)
    for k, c in enumerate(("steel_light", accent, "yellow")):
        rod((-w / 2 + 0.2, ry - 0.22 + k * 0.22, hr), (w / 2 - 0.2, ry - 0.22 + k * 0.22, hr), 0.06, c, verts=12)
    cable_tray([(-w / 2 + 0.2, ry), (w / 2 - 0.2, ry)], H0 + 2.0, w=0.35)
    # column
    cx, cy = -w / 2 + 1.3, 0.4
    color = "stainless" if theme != "dark" else "steel"
    top = column((cx, cy, H0), r=0.38, h=4.2, color=color, ladder_a=-math.pi / 2)
    pipe([(cx, cy, top - 0.05), (cx, cy, top + 0.2), (cx + 0.6, cy, top + 0.2), (cx + 0.6, ry - 0.22, hr)], 0.08, "steel_light", flanges=False)
    # feed: -X edge -> preheater (top nozzles) -> column base
    ex, ey = cx + 0.1, -d / 2 + 1.0
    heat_exchanger((ex, ey, H0), length=1.4, r=0.2)
    nz = H0 + 0.3 + 0.4 + 0.2 + 0.03                                    # top of the exchanger nozzles
    pipe([(-w / 2 + 0.02, ey, H0 + 1.15), (ex - 0.42, ey, H0 + 1.15), (ex - 0.42, ey, nz)], 0.06, "steel_light")
    pipe([(ex + 0.42, ey, nz), (ex + 0.42, ey, H0 + 1.15), (ex + 0.7, ey, H0 + 1.15), (ex + 0.7, cy - 0.3, H0 + 1.15),
          (cx + 0.3, cy - 0.3, H0 + 1.15)], 0.06, "steel_light")
    # storage: tanks or a sphere, fed by side draws from the column
    slots = [(0.55, 0.45), (0.55, -1.45)]
    stores = []
    for i in range(min(tanks, 2)):
        tx, ty = slots[i]
        tank(0.48, 1.9, (tx, ty, H0), "white" if theme == "white" else ("stainless" if theme == "steel" else "steel_light"),
             top="dome", rings=2, legs=0.0, band=accent)
        stores.append((tx, ty, 0.48, "tank"))
    for i in range(sphere_tanks):
        sx, sy = slots[len(stores)]
        for k in range(4):
            a = math.pi / 4 + k * math.pi / 2
            box((0.08, 0.08, 1.0), (sx + math.cos(a) * 0.45, sy + math.sin(a) * 0.45, H0), "steel_dark", bevel=0.01)
        sphere(0.65, (sx, sy, H0 + 1.5), "white", segs=28)
        torus(0.66, 0.03, (sx, sy, H0 + 1.5), "steel_light", segs=28)
        stores.append((sx, sy, 0.65, "sphere"))
    for k, (tx, ty, tr, kind) in enumerate(stores):
        zz = H0 + 1.4 + k * 0.35
        if abs(ty - cy) < 0.3:                                          # straight across
            pipe([(cx + 0.36, ty, zz), (tx - tr * 0.96, ty, zz)], 0.06, "steel_light")
        else:                                                           # round the preheater side
            pipe([(cx + 0.36, cy - 0.15, zz), (cx + 0.85, cy - 0.15, zz), (cx + 0.85, ty, zz), (tx - tr * 0.96, ty, zz)], 0.06, "steel_light")
    # outlets: valve -> header at x hx -> filling at +X
    hx = 1.45
    ys = [ty for (_tx, ty, _tr, _k) in stores]
    for (tx, ty, tr, kind) in stores:
        oz = H0 + 0.5 if kind == "tank" else H0 + 1.5                 # sphere: outlet at its equator
        rod((tx + tr * 0.97, ty, oz), (hx, ty, oz), 0.04, "steel_light", verts=10)
        valve((tx + tr + 0.17, ty, oz), "X", "red", r=0.06)
        if kind == "sphere":
            rod((hx, ty, oz), (hx, ty, H0 + 0.5), 0.04, "steel_light", verts=10)
    fy = -d / 2 + 0.75                                                  # filling point
    if stores:
        pipe([(hx, max(ys), H0 + 0.5), (hx, fy, H0 + 0.5), (hx + 0.5, fy, H0 + 0.5), (hx + 0.5, fy, H0 + 1.3),
              (w / 2 - 0.4, fy, H0 + 1.3), (w / 2 - 0.4, fy, H0 + 1.12)], 0.05, "steel_light")
        cyl(0.07, 0.12, (w / 2 - 0.4, fy, H0 + 1.0), "steel_dark", verts=12, r2=0.03)  # filling nozzle
        box((0.1, 0.1, 1.25), (hx + 0.5, fy + 0.12, H0), "steel_dark", bevel=0.01)   # support post
        box((0.1, 0.22, 0.1), (hx + 0.5, fy + 0.06, H0 + 1.2), "steel_dark", bevel=0.01)
    if flare:
        fx, fyy = -w / 2 + 0.35, -d / 2 + 0.35
        chimney((fx, fyy, H0), r=0.12, h=4.6)
        cyl(0.1, 0.12, (fx, fyy, H0 + 5.05), "glow", verts=12)
        pipe([(fx + 0.02, ry - 0.22, hr), (fx + 0.02, fyy + 0.1, hr)], 0.06, "steel_light")   # relief line from the rack
    output_bay(w)
    if product == "barrels":
        for i in range(2):
            barrel((w / 2 - 0.4, fy + (i - 0.5) * 0.62, H0), accent)
    elif product:
        product((w / 2 - 0.65, fy, H0))
    control_panel((w / 2 - 0.6, d / 2 - 1.4, H0), "-Y")


def cleanroom(w, d, inner="litho", roof_fans=True, color="white", glass=True, product=None):
    """White clean room hall with window band, fan filter units on the roof, gowning airlock."""
    hw, hd, hh = w - 0.9, d - 1.1, 2.3                       # room for the airlock in front (-Y)
    hx = -0.35
    box((hw, hd, hh), (hx, 0, H0), color, bevel=0.06)
    box((hw + 0.06, hd + 0.06, 0.08), (hx, 0, H0), "graphite", bevel=0.01)
    box((hw + 0.08, hd + 0.08, 0.1), (hx, 0, H0 + hh - 0.05), "steel_light", bevel=0.02)
    if glass:
        window_strip(hw - 0.6, 0.7, (hx, -hd / 2, H0 + 0.9), axis="X", facing=-1)
        window_strip(hw - 0.6, 0.7, (hx, hd / 2, H0 + 0.9), axis="X", facing=1)
    for i in range(int(hw / 1.0)):
        x = hx - hw / 2 + 0.5 + i * (hw - 1.0) / max(1, int(hw / 1.0) - 1)
        box((0.025, 0.01, hh - 0.2), (x, -hd / 2 - 0.006, H0 + 0.1), "steel_light", bevel=0.0) if i % 2 else None
    if roof_fans == "exhaust":
        for i in range(3):
            chimney((hx - hw / 2 + 0.8 + i * (hw - 1.6) / 2, -hd / 4, H0 + hh), r=0.14, h=1.0, color="stainless", bands=False)
        box((hw * 0.4, hd * 0.35, 0.6), (hx + hw * 0.2, hd * 0.15, H0 + hh), "offwhite", bevel=0.04)
        louver(hd * 0.3, 0.4, (hx + hw * 0.4 + 0.0, hd * 0.15, H0 + hh + 0.1), "+X")
    elif roof_fans:
        nx, ny = max(1, int(hw / 1.1)), max(1, int(hd / 1.2))
        for i in range(nx):
            for j in range(ny):
                fan_unit((hx - hw / 2 + (i + 0.5) * hw / nx, -hd / 2 + (j + 0.5) * hd / ny, H0 + hh + 0.05), 0.7)
    duct([(hx - hw / 2 + 0.3, hd / 2 - 0.3, H0 + hh + 0.17), (hx + hw / 2 - 0.3, hd / 2 - 0.3, H0 + hh + 0.17)], 0.35)
    # airlock on -Y
    box((0.9, 0.5, 2.0), (hx - hw / 2 + 0.8, -hd / 2 - 0.2, H0), "offwhite", bevel=0.04)
    box((0.6, 0.02, 1.6), (hx - hw / 2 + 0.8, -hd / 2 - 0.46, H0 + 0.1), "glass_light", bevel=0.004)
    sign((hx - hw / 2 + 0.8, -hd / 2 - 0.47, H0 + 1.75), w=0.5, h=0.18, color="blue")
    # through-wall output pass box at +X
    box((0.5, 0.9, 0.9), (hx + hw / 2 + 0.2, 0, H0 + 0.3), "stainless", bevel=0.04)
    output_bay(w)
    # what you see through the windows
    if inner == "litho":
        box((1.6, 1.0, 1.4), (hx, -0.2, H0), "offwhite", bevel=0.05)
    elif inner == "benches":
        for i in range(max(1, int(hw / 1.6))):
            bench((hx - hw / 2 + 0.9 + i * 1.6, -hd / 2 + 0.55, H0), w=1.3, d=0.6, color="white", items=False)
    if product:
        product((w / 2 - 0.45, d / 2 - 0.45, H0))


def assembly_line(w, d, item, robots=2, robot_color="orange", fence=True, tool="claw", lane_y=0.0, gantry_over=False,
                  stations=0, item_step=1.4):
    """Belt along X with products, robot arms on both sides, safety fence, operator stations."""
    L = w - 0.4
    roller_conveyor(L, (0, lane_y, H0), width=1.0 if item_step > 1 else 0.7, h=0.6, belt=True, color="steel")
    n = max(1, int((L - 1.2) / item_step))
    for i in range(n):
        item((-L / 2 + 0.8 + i * (L - 1.6) / max(1, n - 1) if n > 1 else 0, lane_y, H0 + 0.62))
    for i in range(robots):
        side = -1 if i % 2 == 0 else 1
        x = -L / 2 + 1.0 + (i // 2 + 0.5 * (i % 2)) * (L - 2.0) / max(1, (robots + 1) // 2)
        y = lane_y + side * 1.15
        box((0.7, 0.7, 0.2), (x, y, H0), "steel_dark", bevel=0.02)
        robot_arm((x, y, H0 + 0.2), yaw=-side * math.pi / 2 + 0.25, reach=1.2, color=robot_color, gripper=tool)
    if fence:
        for side in (-1, 1):
            fy = lane_y + side * (d / 2 - 0.25)
            fence_panel((-w / 2 + 0.3, fy, H0), (w / 2 - 1.1, fy, H0), h=1.4)
    for i in range(stations):
        x = -L / 2 + 0.8 + i * 1.4
        control_panel((x, lane_y + (d / 2 - 0.65), H0), "-Y")
    if gantry_over:
        gantry(w - 1.4, d - 0.8, 3.2, (-0.4, 0, H0), trolley_at=0.4)
    output_bay(w, width=1.0)


# ================================================================ machines
M = {}


def machine(mid, cx, cy):
    def deco(fn):
        M[mid] = (cx, cy, fn)
        return fn
    return deco


# ---- metall ---------------------------------------------------------
@machine("hochofen", 2, 2)
def _():
    w, d = fp(2, 2)
    blast_furnace(w, d)


@machine("kupferschmelze", 2, 2)
def _():
    w, d = fp(2, 2)
    smelter_crucible(w, d, "copper", n=2)


@machine("aluminiumhuette", 2, 2)
def _():
    w, d = fp(2, 2)
    aluminium_potline(w, d)


@machine("goldschmelze", 2, 2)
def _():
    w, d = fp(2, 2, "graphite")
    smelter_crucible(w, d, "gold", n=1)
    box((0.9, 0.6, 1.4), (-w * 0.38, -d * 0.05, H0), "steel_dark", bevel=0.04)              # safe
    torus(0.15, 0.025, (-w * 0.38 + 0.46, -d * 0.05, H0 + 0.8), "silver", axis="X", segs=16)


@machine("silberschmelze", 2, 2)
def _():
    w, d = fp(2, 2, "graphite")
    smelter_crucible(w, d, "silver", n=1)
    gas_bottle((-w * 0.42, d * 0.42, H0), "steel_light")
    gas_bottle((-w * 0.42 + 0.25, d * 0.42, H0), "steel_light")


@machine("stahlwerk", 3, 2)
def _():
    w, d = fp(3, 2)
    converter_steel(w, d)


@machine("kabelzieherei", 2, 2)
def _():
    w, d = fp(2, 2)
    wire_drawing(w, d, "copper")


@machine("aluminiumwalzwerk", 2, 2)
def _():
    w, d = fp(2, 2)
    rolling_mill(w, d, "coil", stands=1, color="blue")


@machine("blechwalzwerk", 3, 1)
def _():
    w, d = fp(3, 1)
    rolling_mill(w, d, "sheet", stands=3, color="blue_dark")


@machine("rohrwerk", 2, 2)
def _():
    w, d = fp(2, 2)
    rolling_mill(w, d, "tube", stands=2, color="green")
    coil((w * 0.3, -d / 2 + 0.55, H0), r=0.38, color="steel_light", axis="X")             # clear of the mill motors


@machine("feinkontakt_fertiger", 2, 2)
def _():
    w, d = fp(2, 2, "steel")
    for i in range(2):
        press_frame(0.8, 0.6, 1.2, (-w * 0.25 + i * 1.1, d * 0.2, H0), "teal")
    bench((-0.2, -d * 0.25, H0), w=1.8, d=0.7, color="offwhite")
    cyl(0.04, 0.35, (-0.5, -d * 0.25, H0 + 0.9), "steel_dark", verts=8)                     # microscope
    box((0.12, 0.2, 0.12), (-0.5, -d * 0.25 - 0.05, H0 + 1.22), "black", bevel=0.02)
    chair((-0.2, -d * 0.25 - 0.6, H0))
    spool((-w * 0.25, -d * 0.0, H0 + 0.19), r=0.2, w=0.2, color="gold", axis="X")
    output_bay(w)
    stack_light((w / 2 - 0.3, d / 2 - 0.3, H0))


@machine("schraubenpresse", 1, 1)
def _():
    w, d = fp(1, 1, stripes=False)
    hazard_edge(w - 0.06, d - 0.06, H0, width=0.07)
    small_press(w, d)


@machine("werkzeugstahl_haerterei", 2, 2)
def _():
    w, d = fp(2, 2)
    heat_treatment(w, d)


# ---- mineral --------------------------------------------------------
def rotary_kiln(w, d, drum="beige", length=None, glow=True, preheater=True, silo=True, product=None):
    L = length or w * 0.72
    if preheater:
        L = min(L, w - 1.72)                                  # preheater tower stays inside the footprint
    y = -d * 0.15
    for k in (-0.3, 0.3):
        box((0.5, 0.9, 0.85), (k * L, y, H0), "concrete", bevel=0.04)
        torus(0.62, 0.07, (k * L, y, H0 + 1.4), "steel_dark", axis="X", segs=28)
        for s in (-1, 1):
            cyl(0.12, 0.2, (k * L, y + s * 0.35, H0 + 0.88), "steel_light", axis="X", verts=12)
    cyl(0.56, L, (-0.15, y, H0 + 1.4), drum, axis="X", verts=28)
    gear((-0.15 + 0.05 * L, y, H0 + 1.4), r=0.68, w=0.1, axis="X")
    torus(0.68, 0.05, (-0.15 + 0.05 * L, y, H0 + 1.4), "steel_dark", axis="X", segs=28)
    motor((-0.15 + 0.05 * L, y - 0.85, H0 + 0.6), axis="X", r=0.18, length=0.45, color="blue")
    box((0.5, 0.42, 0.37), (-0.15 + 0.05 * L, y - 0.85, H0), "steel_dark", bevel=0.02)                # motor plinth
    hood = -0.15 + L / 2 + 0.25
    box((0.5, 1.3, 1.7), (hood, y, H0 + 0.4), "steel_dark", bevel=0.04)
    if glow:
        cyl(0.4, 0.04, (hood - 0.26, y, H0 + 1.4), "glow_hot", axis="X", verts=24, bevel=0.0)
    if preheater:
        px = -0.15 - L / 2 - 0.25
        frame(0.8, 0.8, 3.6, (px, y, H0), "steel_dark", t=0.1)
        for k in range(3):
            cone(0.32, 0.12, 0.5, (px, y, H0 + 1.4 + k * 0.85), "steel_light", verts=20, flip=True)
            box((0.8, 0.8, 0.04), (px, y, H0 + 1.86 + k * 0.85), "steel_dark", bevel=0.005)            # cyclone deck
            cyl(0.32, 0.3, (px, y, H0 + 1.9 + k * 0.85), "steel_light", verts=20)
        pipe([(px, y, H0 + 3.6), (px, y, H0 + 4.0), (px + 0.6, y, H0 + 4.0), (px + 0.6, y, H0 + 1.9)], 0.12, "steel_light")   # into the kiln inlet
    if silo:
        tank(0.55, 2.4, (w * 0.28 - 0.06, d * 0.3, H0), "offwhite", top="cone", bottom="cone", legs=0.6, rings=2,
             ladder_side=0 if w > 5 else None)                  # roof ladder only where it fits
    output_bay(w)
    if product:
        product((w / 2 - 0.6, -d / 2 + 0.6, H0))
    control_panel((-w / 2 + 0.4, d / 2 - 0.45, H0), "-Y")


def refinery_tanks(w, d, color="white", accent="green", crystal="white", n=4):
    for i in range(n):
        x = -w / 2 + 0.7 + (i % 2) * 1.2
        y = -d / 2 + 0.8 + (i // 2) * 1.35
        tank(0.45, 1.3, (x, y, H0), color, top="flat", rings=1, legs=0.25, band=accent)
        cyl(0.06, 0.5, (x, y, H0 + 1.85), "steel", verts=10)
        motor((x, y, H0 + 2.45), axis="X", r=0.1, length=0.22, color="blue")
    pipe([(-w / 2 + 0.7, -d / 2 + 0.8, H0 + 0.5), (-w / 2 + 0.7, d / 2 - 0.2, H0 + 0.5), (w * 0.05, d / 2 - 0.2, H0 + 0.5)], 0.06, "steel_light")
    hvessel(0.35, 1.5, (w * 0.18, -d * 0.25, H0), "stainless", axis="X")
    box((1.2, 0.9, 0.9), (w * 0.18, d * 0.2, H0), "offwhite", bevel=0.05)
    box((1.0, 0.7, 0.02), (w * 0.18, d * 0.2, H0 + 0.9), crystal, bevel=0.0)
    output_bay(w)
    bag_pallet((w / 2 - 0.7, -d / 2 + 0.55, H0), crystal if crystal != "white" else "offwhite", layers=2, label=accent)
    control_panel((w / 2 - 0.4, d / 2 - 0.4, H0), "-Y")


@machine("lithium_raffinerie", 2, 2)
def _():
    w, d = fp(2, 2, "steel")
    refinery_tanks(w, d, "white", "teal", "white")


@machine("seltene_erden_raffinerie", 2, 2)
def _():
    w, d = fp(2, 2, "steel")
    refinery_tanks(w, d, "stainless", "purple", "pink")


@machine("uran_anreicherungsanlage", 2, 2)
def _():
    w, d = fp(2, 2, "offwhite")
    box((w - 0.8, d - 0.4, 0.05), (-0.25, 0, H0), "graphite", bevel=0.0)
    for i in range(5):
        for j in range(4):
            x, y = -w / 2 + 0.45 + i * 0.52, -d / 2 + 0.55 + j * 0.62
            cyl(0.13, 1.7, (x, y, H0), "silver", verts=18)
            cyl(0.14, 0.06, (x, y, H0 + 1.7), "steel_dark", verts=18)
            cyl(0.03, 0.12, (x, y, H0 + 1.76), "steel_light", verts=8)
    for j in range(4):
        y = -d / 2 + 0.55 + j * 0.62
        rod((-w / 2 + 0.3, y, H0 + 1.95), (w / 2 - 1.1, y, H0 + 1.95), 0.03, "yellow", verts=8)
        for px in (-w / 2 + 0.3, w / 2 - 1.1):
            box((0.06, 0.06, 1.95), (px, y, H0), "steel_dark", bevel=0.005)
    for i in range(5):
        x = -w / 2 + 0.45 + i * 0.52
        rod((x, -d / 2 + 0.55, H0 + 2.0), (x, -d / 2 + 0.55 + 3 * 0.62, H0 + 2.0), 0.025, "steel_light", verts=8)  # rests on the first and last rail
    for i in range(2):
        barrel((w / 2 - 0.4, -d / 2 + 0.5 + i * 0.65, H0), "yellow")
    sign((w / 2 - 0.4, d / 2 - 0.2, H0 + 1.2), w=0.4, h=0.4, color="yellow")
    box((0.06, 0.06, 1.5), (w / 2 - 0.4, d / 2 - 0.2 + 0.045, H0), "steel_dark", bevel=0.005)       # sign post
    output_bay(w)


@machine("zementwerk", 2, 2)
def _():
    w, d = fp(2, 2, "concrete")
    rotary_kiln(w, d, "beige", product=lambda p: bag_pallet(p, "concrete", label="red"))


@machine("ziegelei", 2, 2)
def _():
    w, d = fp(2, 2, "concrete")
    box((w * 0.9, 1.3, 1.5), (-0.2, -0.65, H0), "brick", bevel=0.06)                        # tunnel kiln
    for i in range(6):
        box((0.06, 1.34, 1.52), (-0.2 - w * 0.4 + i * w * 0.16, -0.65, H0), "steel_dark", bevel=0.005)
    box((0.04, 0.8, 0.6), (-0.2 + w * 0.45 + 0.01, -0.65, H0 + 0.25), "glow", bevel=0.005)
    for i in range(3):
        chimney((-w * 0.35 + i * 1.0, -0.65, H0 + 1.5), r=0.11, h=0.9, bands=False)
    rod((-w / 2, -0.65 - 0.4, H0 + 0.08), (w / 2, -0.65 - 0.4, H0 + 0.08), 0.03, "steel_dark", verts=6)
    rod((-w / 2, -0.65 + 0.4, H0 + 0.08), (w / 2, -0.65 + 0.4, H0 + 0.08), 0.03, "steel_dark", verts=6)
    hopper((-w * 0.32, d * 0.3, H0), top=0.9, bottom=0.3, h=0.8, color="steel", legs=0.6)
    press_frame(0.9, 0.7, 1.2, (0.4, d * 0.3, H0), "green")
    bricks((w / 2 - 0.7, d / 2 - 0.55, H0))
    output_bay(w)


@machine("fliesenfabrik", 2, 2)
def _():
    w, d = fp(2, 2, "concrete")
    press_frame(1.0, 0.8, 1.5, (-w * 0.3, d * 0.22, H0), "blue")
    roller_conveyor(w * 0.75, (0.1, -0.35, H0), width=0.7, h=0.75)
    box((w * 0.5, 1.0, 1.0), (0.0, -0.35, H0 + 0.1), "offwhite", bevel=0.06)               # roller kiln
    box((w * 0.5 + 0.04, 0.6, 0.04), (0.0, -0.35, H0 + 1.1), "steel_light", bevel=0.0)
    for i in range(4):
        cyl(0.1, 0.4, (-w * 0.2 + i * 0.4, -0.35, H0 + 1.1), "steel", verts=12)
    for i in range(4):
        box((0.3, 0.25, 0.012), (w * 0.33 + (i % 2) * 0.32 - 0.16, -0.35, H0 + 0.78), "cream", bevel=0.002)
    tiles((w / 2 - 0.7, d / 2 - 0.55, H0))
    hopper((-w * 0.33, -d * 0.3, H0), top=0.8, bottom=0.25, h=0.7, color="steel_light", legs=0.8)
    output_bay(w)


@machine("glaswerk", 2, 2)
def _():
    w, d = fp(2, 2)
    furnace_box(1.6, 1.4, 1.3, (-w * 0.25, 0.35, H0), "brick", door_side="+X")
    for k in range(3):
        cyl(0.06, 0.4, (-w * 0.25 - 0.5 + k * 0.5, 0.35, H0 + 1.3), "steel_light", verts=10)
    chimney((-w * 0.25 - 0.55, 0.95, H0 + 1.3), r=0.14, h=2.0)
    box((1.7, 0.9, 0.45), (w * 0.2, 0.35, H0), "steel_dark", bevel=0.03)                     # float bath
    box((1.6, 0.8, 0.02), (w * 0.2, 0.35, H0 + 0.45), "glow", bevel=0.0)
    box((1.65, 0.85, 0.35), (w * 0.2, 0.35, H0 + 0.65), "steel", bevel=0.04)
    glass_sheets((w * 0.15, -d * 0.33, H0), n=6)
    hopper((-w * 0.38, -d * 0.3, H0), top=0.7, bottom=0.2, h=0.6, color="sand", legs=0.6)
    output_bay(w)


@machine("betonmischer", 2, 2)
def _():
    w, d = fp(2, 2, "concrete")
    tank(0.55, 2.0, (-w * 0.3, d * 0.25, H0), "offwhite", top="cone", bottom="cone", legs=0.8, rings=2)
    tank(0.45, 1.6, (-w * 0.3, -d * 0.28, H0), "concrete", top="cone", bottom="cone", legs=0.8, rings=1)
    frame(1.2, 1.2, 1.4, (w * 0.08, 0, H0), "yellow", t=0.1)
    cyl(0.5, 1.0, (w * 0.08, 0, H0 + 1.9), "orange", axis="X", verts=24, r2=0.35)
    for k in range(4):
        torus(0.48 - k * 0.03, 0.03, (w * 0.08 - 0.35 + k * 0.25, 0, H0 + 1.9), "steel_dark", axis="X", segs=20)
    pipe([(-w * 0.3, d * 0.25, H0 + 1.0), (w * 0.08 - 0.5, 0.2, H0 + 2.2)], 0.1, "steel")
    pipe([(-w * 0.3, -d * 0.28, H0 + 1.0), (w * 0.08 - 0.5, -0.2, H0 + 2.2)], 0.1, "steel")
    cone(0.25, 0.12, 0.4, (w * 0.08, 0, H0 + 1.02), "steel", verts=16, flip=True)
    roller_conveyor(1.2, (w * 0.32, 0, H0), width=0.7, h=0.6, belt=True)
    output_bay(w)
    control_panel((w / 2 - 0.4, d / 2 - 0.4, H0), "-Y")


# ---- chemie ---------------------------------------------------------
@machine("raffinerie_kraftstoff", 3, 3)
def _():
    w, d = fp(3, 3)
    chem_plant(w, d, "white", columns=1, tanks=2, accent="orange", product="barrels", flare=True)


@machine("raffinerie_kunststoff", 3, 3)
def _():
    w, d = fp(3, 3)
    chem_plant(w, d, "white", columns=1, tanks=2, accent="blue", product=lambda p: bag_pallet(p, "white", label="blue"))


@machine("chemiewerk_ammoniak", 3, 3)
def _():
    w, d = fp(3, 3)
    chem_plant(w, d, "white", columns=1, tanks=1, sphere_tanks=1, accent="teal", product="barrels")


@machine("chemiewerk_schwefelsaeure", 3, 3)
def _():
    w, d = fp(3, 3)
    chem_plant(w, d, "steel", columns=1, tanks=2, accent="yellow", product="barrels")


@machine("pflanzenextrakt_fabrik", 2, 2)
def _():
    w, d = fp(2, 2, "offwhite")
    for i in range(3):
        tank(0.38, 1.3, (-w / 2 + 0.6 + i * 0.9, d * 0.22, H0), "stainless", top="dome", bottom="cone", legs=0.45, rings=1, band="green")
        motor((-w / 2 + 0.6 + i * 0.9, d * 0.22, H0 + 2.55), axis="X", r=0.09, length=0.2, color="green")
    xe = -w / 2 + 0.6 + 2 * 0.9
    for i in range(3):                                                                          # cone outlets down to the header
        rod((-w / 2 + 0.6 + i * 0.9, d * 0.22, H0 + 0.45), (-w / 2 + 0.6 + i * 0.9, d * 0.22, H0 + 0.3), 0.04, "stainless", verts=10)
        rod((-w / 2 + 0.6 + i * 0.9, d * 0.22, H0 + 0.3), (-w / 2 + 0.6 + i * 0.9, d * 0.22 - 0.4, H0 + 0.3), 0.04, "stainless", verts=10)
    pipe([(-w / 2 + 0.6, d * 0.22 - 0.4, H0 + 0.3), (xe, d * 0.22 - 0.4, H0 + 0.3), (xe, -d * 0.2, H0 + 0.6)], 0.05, "stainless")
    hvessel(0.3, 1.2, (-w * 0.15, -d * 0.28, H0), "stainless", axis="X")
    box((0.9, 0.7, 1.0), (w * 0.2, -d * 0.2, H0), "white", bevel=0.05)
    for i in range(3):
        box((0.14, 0.14, 0.2), (w * 0.08 + i * 0.16, -d * 0.2 - 0.36, H0 + 0.6), "green_light", bevel=0.03)
    bottles((w / 2 - 0.5, -d / 2 + 0.45, H0), "green_light", 3, 3)
    output_bay(w)
    control_panel((w / 2 - 0.4, d / 2 - 0.4, H0), "-Y")


@machine("kautschuk_vulkanisierer", 2, 2)
def _():
    w, d = fp(2, 2)
    hvessel(0.6, 2.0, ((-w * 0.12 + 0.12), d * 0.18, H0), "steel", axis="X")
    cyl(0.68, 0.12, ((-w * 0.12 + 0.12) + 1.15, d * 0.18, H0 + 0.9), "steel_dark", axis="X", verts=28)
    for k in range(8):
        a = k * math.pi / 4
        cyl(0.04, 0.2, ((-w * 0.12 + 0.12) + 1.2, d * 0.18 + math.cos(a) * 0.62, H0 + 0.9 + math.sin(a) * 0.62), "steel_light", axis="X", verts=8)
    pipe([((-w * 0.12 + 0.12), d * 0.18, H0 + 1.5), ((-w * 0.12 + 0.12), d * 0.18, H0 + 1.9), (-w / 2 + 0.3, d * 0.18, H0 + 1.9), (-w / 2 + 0.3, d * 0.18, H0)], 0.07, "steel_light")
    gauge(((-w * 0.12 + 0.12) - 0.4, d * 0.18 - 0.6, H0 + 1.2), "Y")
    box((0.04, 0.04, 1.13), ((-w * 0.12 + 0.12) - 0.4, d * 0.18 - 0.6, H0), "steel_dark", bevel=0.0)          # gauge post
    rolling = (-w * 0.2, -d * 0.3)
    box((1.4, 0.7, 0.7), (rolling[0], rolling[1], H0), "green", bevel=0.04)
    for k in (0, 1):
        cyl(0.17, 1.2, (rolling[0], rolling[1] - 0.15 + k * 0.3, H0 + 0.88), "steel_light", axis="X", verts=20)
    sheet_stack((w * 0.25, -d * 0.3, H0), w=0.8, d=0.6, n=8, color="rubber")
    output_bay(w)


@machine("duengerfabrik", 3, 2)
def _():
    w, d = fp(3, 2)
    rotary_kiln(w, d, "green", length=w * 0.45, glow=False, preheater=False, silo=True,
                product=lambda p: bag_pallet(p, "white", label="green"))
    ty = d * 0.25 - 0.45                                                                       # leaves room for the console
    tank(0.45, 1.5, (-w * 0.38, ty, H0), "white", top="dome", rings=1, band="green")
    pipe([(-w * 0.38, ty, H0 + 1.86), (-w * 0.38, ty, H0 + 2.1), (-w * 0.38, -d * 0.15, H0 + 2.1), (-0.15 - w * 0.45 / 2 + 0.3, -d * 0.15, H0 + 1.93)], 0.07, "steel_light")


@machine("pharma_labor", 3, 2)
def _():
    w, d = fp(3, 2, "offwhite")
    cleanroom(w, d, inner="benches", roof_fans="exhaust", color="offwhite", product=lambda p: bottles(p, "glass_light", 3, 3))
    for i in range(3):
        gas_bottle((-w / 2 + 0.3 + i * 0.25, d / 2 - 0.15, H0), ("blue", "green", "steel_light")[i], r=0.09, h=1.1)


@machine("lackfabrik", 2, 2)
def _():
    w, d = fp(2, 2)
    for i, c in enumerate(("red", "blue", "yellow")):
        x = -w / 2 + 0.6 + i * 0.9
        tank(0.38, 1.1, (x, d * 0.22, H0), "stainless", top="flat", rings=1, legs=0.3, band=c)
        cyl(0.05, 0.4, (x, d * 0.22, H0 + 1.5), "steel", verts=10)
        motor((x, d * 0.22, H0 + 2.0), axis="X", r=0.1, length=0.24, color=c)
    platform(w * 0.75, 0.6, (-w * 0.11, d * 0.22 - 0.7, H0), 1.0, rails="s")
    box((1.2, 0.7, 0.85), (-w * 0.15, -d * 0.3, H0), "offwhite", bevel=0.05)                 # filling machine
    for i in range(3):
        cyl(0.03, 0.25, (-w * 0.15 - 0.3 + i * 0.3, -d * 0.3, H0 + 0.6), "steel_light", verts=8)
    paint_cans((w * 0.2, -d * 0.3, H0 + 0.0))
    output_bay(w)
    control_panel((w / 2 - 0.4, d / 2 - 0.4, H0), "-Y")


def injection_molding(length, pos, color="blue", y=0.0):
    x, _, z = pos
    box((length, 0.9, 0.8), (x, y, z), color, bevel=0.05)
    box((length * 0.4, 0.8, 0.7), (x - length * 0.15, y, z + 0.8), "white", bevel=0.05)
    box((length * 0.38, 0.03, 0.4), (x - length * 0.15, y - 0.41, z + 0.95), "glass_light", bevel=0.005)
    cyl(0.16, length * 0.45, (x + length * 0.22, y, z + 1.0), "steel_light", axis="X", verts=18)
    for k in range(6):
        cyl(0.18, 0.05, (x + length * 0.05 + k * 0.12, y, z + 1.0), "orange", axis="X", verts=18, bevel=0.0)
    hopper((x + length * 0.38, y, z + 1.15), top=0.45, bottom=0.12, h=0.4, color="steel")
    box((0.3, 0.12, 0.45), (x - length * 0.45, y - 0.5, z + 0.75), "graphite", bevel=0.02)
    box((0.2, 0.02, 0.15), (x - length * 0.45, y - 0.565, z + 1.05), "screen", bevel=0.0)


@machine("kunststoff_spritzguss", 2, 2)
def _():
    w, d = fp(2, 2)
    injection_molding(w * 0.78, (-0.25, 0, H0), "blue", y=d * 0.2)
    robot_arm((-0.6, -d * 0.25, H0), yaw=math.pi / 2, reach=1.0, color="orange", gripper="suction")
    crates((w * 0.2, -d * 0.3, H0), nx=2, ny=2, nz=2, size=(0.45, 0.35, 0.25), color="blue_light")
    output_bay(w)


@machine("glasfaser_weberei", 2, 2)
def _():
    w, d = fp(2, 2)
    furnace_box(1.2, 0.9, 0.8, (-w * 0.28, d * 0.25, H0 + 1.3), "steel_dark", door_side="-")
    frame(1.2, 0.9, 1.3, (-w * 0.28, d * 0.25, H0), "steel_dark", t=0.08)
    for k in range(6):
        rod((-w * 0.28 - 0.4 + k * 0.16, d * 0.25, H0 + 1.3), (-w * 0.28, d * 0.25 - 0.4, H0 + 0.6), 0.006, "glow_hot", verts=4)
    spool((-w * 0.28, d * 0.25 - 0.45, H0 + 0.55), r=0.2, w=0.4, color="white", axis="X")
    for i in range(2):                                                                        # looms
        x = -w * 0.15 + i * 1.3
        box((1.0, 1.1, 0.8), (x, -d * 0.25, H0), "green", bevel=0.04)
        cyl(0.12, 1.1, (x - 0.35, -d * 0.25, H0 + 0.95), "white", axis="Y", verts=16)
        box((0.6, 1.0, 0.02), (x + 0.05, -d * 0.25, H0 + 0.85), "offwhite", bevel=0.0)
        for k in range(2):
            box((0.05, 1.12, 0.5), (x - 0.1 + k * 0.3, -d * 0.25, H0 + 0.8), "steel_dark", bevel=0.005)
    paper_roll((w / 2 - 0.5, d / 2 - 0.5, H0 + 0.35), r=0.3, w=0.9, color="offwhite", axis="X")
    output_bay(w)


@machine("daemmstoff_fabrik", 2, 2)
def _():
    w, d = fp(2, 2)
    furnace_box(1.0, 0.9, 1.2, (-w * 0.33, d * 0.2, H0), "steel_dark", door_side="+X")
    pipe([(-w * 0.33 + 0.45, d * 0.2, H0 + 0.7), (w * 0.12 - w * 0.275 + 0.35, d * 0.2, H0 + 0.7),
          (w * 0.12 - w * 0.275 + 0.35, -d * 0.12 + 0.45, H0 + 0.7)], 0.14, "steel_light")            # hot air to the oven
    box((w * 0.55, 1.0, 0.9), (w * 0.12, -d * 0.12, H0), "offwhite", bevel=0.05)             # curing oven
    box((w * 0.55 + 0.04, 0.85, 0.04), (w * 0.12, -d * 0.12, H0 + 0.92), "steel_light", bevel=0.0)
    duct([(w * 0.12, -d * 0.12, H0 + 0.94), (w * 0.12, -d * 0.12, H0 + 1.6), (-w / 2 + 0.3, -d / 2 + 0.3, H0 + 1.6)], 0.3)
    for i in range(2):
        for j in range(2):
            cyl(0.28, 0.9, (w / 2 - 0.45 - j * 0.6, d / 2 - 0.4, H0 + 0.3 + i * 0.58), "yellow", axis="X", verts=20)
    output_bay(w)


@machine("kunststoffverpackung_presse", 2, 2)
def _():
    w, d = fp(2, 2)
    spool((-w * 0.38, 0, H0 + 0.55), r=0.45, w=0.8, color="glass_light", axis="Y")
    box((0.6, 1.0, 0.25), (-w * 0.38, 0, H0), "steel_dark", bevel=0.02)
    box((w * 0.5, 1.0, 0.75), (0.0, 0, H0), "blue", bevel=0.04)
    box((w * 0.48, 0.02, 0.02), (0.0, 0, H0 + 0.76), "glass_light", bevel=0.0)
    press_frame(1.0, 1.0, 1.0, (0.0, 0, H0 + 0.75), "blue", glow=True)
    crates((w * 0.15, -d * 0.35, H0), nx=2, ny=1, nz=2, size=(0.5, 0.4, 0.3))
    output_bay(w)
    control_panel((w / 2 - 0.4, d / 2 - 0.4, H0), "-Y")


@machine("verbundwerkstoff_presse", 3, 2)
def _():
    w, d = fp(3, 2)
    press_frame(1.8, 1.5, 2.2, (-w * 0.25, 0.2, H0), "blue_dark", glow=True)
    hvessel(0.7, 2.0, (w * 0.12, d * 0.15, H0), "steel", axis="X")                           # autoclave
    cyl(0.78, 0.15, (w * 0.12 + 1.25, d * 0.15, H0 + 1.0), "steel_dark", axis="X", verts=28)
    for k in range(4):
        box((1.1, 0.7, 0.02), (w * 0.2, -d * 0.35, H0 + k * 0.05), "graphite", bevel=0.002)
    roller_conveyor(1.4, (w * 0.25, -d * 0.35, H0), width=0.8, h=0.6)
    sheet_stack((w * 0.25, -d * 0.35, H0 + 0.592), w=1.1, d=0.7, n=5, color="graphite")
    output_bay(w)
    control_panel((-w / 2 + 0.4, -d / 2 + 0.45, H0), "+Y")


@machine("medikamenten_fabrik", 3, 2)
def _():
    w, d = fp(3, 2, "offwhite")
    cleanroom(w, d, inner="litho", product=lambda p: pill_boxes(p, 3, 3))
    for i in range(2):
        tank(0.3, 0.8, (-0.35 - 1.2 + i * 0.75, 0.55, H0 + 2.3 + 0.05), "stainless", top="dome", rings=1, nozzles=False, band="teal")


# ---- elektronik -----------------------------------------------------
@machine("silizium_reiniger", 2, 2)
def _():
    w, d = fp(2, 2, "offwhite")
    for i in range(2):
        for j in range(2):
            x, y = -w * 0.28 + i * 1.1, -d * 0.2 + j * 1.2
            box((0.9, 0.9, 0.4), (x, y, H0), "steel", bevel=0.03)
            cyl(0.38, 1.3, (x, y, H0 + 0.4), "stainless", verts=28)
            dome(0.38, (x, y, H0 + 1.7), "stainless", segs=28, squash=0.8)
            box((0.06, 0.2, 0.12), (x + 0.38, y, H0 + 1.1), "glass", bevel=0.01)
            pipe([(x, y, H0 + 2.0), (x, y, H0 + 2.3), (w * 0.15, y, H0 + 2.3)], 0.05, "stainless", flanges=False)
    pipe([(w * 0.15, -d * 0.2, H0 + 2.3), (w * 0.15, d * 0.3, H0 + 2.3), (w * 0.33, d * 0.3, H0 + 2.3)], 0.08, "steel_light", flanges=False)
    rod((w * 0.33, d * 0.3, H0 + 2.3), (w * 0.33, d * 0.3, H0 + 1.93), 0.045, "steel_light", verts=10)   # header down into the gas tank
    tank(0.3, 1.6, (w * 0.33, d * 0.3, H0), "white", top="dome", rings=1, band="teal")
    box((0.7, 0.5, 0.5), (w * 0.3, -d * 0.35, H0), "steel_dark", bevel=0.02)
    for k in range(5):
        cyl(0.04, 0.4, (w * 0.3 - 0.24 + k * 0.12, -d * 0.35, H0 + 0.5), "silver", verts=10)
    output_bay(w)


@machine("silizium_veredler", 2, 2)
def _():
    w, d = fp(2, 2, "offwhite")
    for i in range(2):
        x = -w * 0.25 + i * 1.3
        box((0.9, 0.9, 1.0), (x, d * 0.15, H0), "white", bevel=0.05)
        cyl(0.32, 0.8, (x, d * 0.15, H0 + 1.0), "stainless", verts=24)
        cyl(0.16, 1.4, (x, d * 0.15, H0 + 1.8), "stainless", verts=20)
        box((0.5, 0.5, 0.25), (x, d * 0.15, H0 + 3.2), "offwhite", bevel=0.03)
        box((0.04, 0.25, 0.15), (x + 0.33, d * 0.15, H0 + 1.3), "glass", bevel=0.01)
        box((0.3, 0.3, 1.2), (x + 0.6, d * 0.15 + 0.3, H0), "graphite", bevel=0.03)
        box((0.02, 0.2, 0.15), (x + 0.6 + 0.16, d * 0.15 + 0.3, H0 + 0.9), "screen", bevel=0.0)
    for k in range(3):
        cyl(0.09, 0.9, (w * 0.1 + k * 0.25, -d * 0.35, H0 + 0.2), "silver", axis="X", verts=16)
    box((1.2, 0.5, 0.2), (w * 0.2, -d * 0.35, H0), "steel_dark", bevel=0.02)
    output_bay(w)


@machine("lithium_zellen_fertiger", 2, 2)
def _():
    w, d = fp(2, 2, "offwhite")
    box((w * 0.7, 1.0, 1.3), (-0.3, d * 0.2, H0), "white", bevel=0.05)
    window_strip(w * 0.6, 0.5, (-0.3, d * 0.2 - 0.5, H0 + 0.6), axis="X", facing=-1)
    for k in range(3):
        spool((-0.9 + k * 0.6, d * 0.2 - 0.25, H0 + 1.47), r=0.18, w=0.15, color=("copper", "silver", "graphite")[k], axis="Y")
    roller_conveyor(w * 0.8, (0.0, -d * 0.25, H0), width=0.6, h=0.6, belt=True)
    for i in range(7):
        cyl(0.05, 0.2, (-w * 0.3 + i * 0.3, -d * 0.25, H0 + 0.62), "teal", verts=12)
    stack_light((-w / 2 + 0.3, -d / 2 + 0.3, H0))
    output_bay(w)


@machine("diamantschleiferei", 2, 2)
def _():
    w, d = fp(2, 2, "steel")
    for i in range(3):
        x = -w / 2 + 0.6 + i * 0.95
        bench((x, d * 0.25, H0), w=0.8, d=0.6, color="offwhite", items=False)
        cyl(0.18, 0.05, (x, d * 0.25, H0 + 0.9), "steel_light", verts=24)
        box((0.15, 0.15, 0.35), (x + 0.25, d * 0.25 + 0.1, H0 + 0.9), "steel_dark", bevel=0.02)
        dome(0.1, (x + 0.25, d * 0.25 - 0.05, H0 + 1.25), "lamp_amber", segs=12, squash=0.5)
        chair((x, d * 0.25 - 0.55, H0))
    box((0.8, 0.5, 1.2), (-w * 0.3, -d * 0.3, H0), "steel_dark", bevel=0.04)                 # safe
    box((0.6, 0.4, 0.3), (w * 0.15, -d * 0.3, H0 + 0.6), "glass_light", bevel=0.02)
    box((0.7, 0.5, 0.6), (w * 0.15, -d * 0.3, H0), "offwhite", bevel=0.03)
    for k in range(5):
        sphere(0.035, (w * 0.15 - 0.2 + k * 0.1, -d * 0.3, H0 + 0.65), "silver", segs=8)
    output_bay(w)


@machine("display_sensor_fertiger", 2, 2)
def _():
    w, d = fp(2, 2, "offwhite")
    cleanroom(w, d, inner="litho", product=lambda p: [box((0.5, 0.35, 0.02), (p[0], p[1] - 0.05, p[2] + i * 0.03), "black", bevel=0.004) for i in range(5)])


@machine("linsenschleiferei", 2, 2)
def _():
    w, d = fp(2, 2, "offwhite")
    for i in range(2):
        lathe_cnc(1.1, 0.9, 1.5, (-w * 0.25 + i * 1.3, d * 0.22, H0), "white")
    bench((-0.2, -d * 0.28, H0), w=1.6, d=0.7, color="white", items=False)
    lens_tray((-0.5, -d * 0.28, H0 + 0.9))
    lens_tray((0.1, -d * 0.28, H0 + 0.9))
    chair((-0.2, -d * 0.28 - 0.6, H0))
    output_bay(w)


@machine("wafer_schneider", 3, 2)
def _():
    w, d = fp(3, 2, "offwhite")
    for i in range(2):
        x = -w * 0.3 + i * 1.7
        box((1.4, 1.2, 1.2), (x, d * 0.15, H0), "white", bevel=0.06)
        box((1.0, 0.03, 0.5), (x, d * 0.15 - 0.61, H0 + 0.55), "glass_light", bevel=0.005)
        for k in range(3):
            cyl(0.12, 1.0, (x - 0.3 + k * 0.3, d * 0.15, H0 + 1.35), "steel_light", axis="Y", verts=16)
        box((1.4, 1.2, 0.1), (x, d * 0.15, H0 + 1.2), "steel_light", bevel=0.01)
        box((0.35, 0.3, 1.0), (x + 0.85, d * 0.15, H0), "graphite", bevel=0.03)
    roller_conveyor(w * 0.6, (w * 0.05, -d * 0.32, H0), width=0.6, h=0.7, belt=True)
    for k in range(4):
        wafer_stack((-w * 0.15 + k * 0.5, -d * 0.32, H0 + 0.72), n=4)
    output_bay(w)


@machine("akkupack_montage", 3, 2)
def _():
    w, d = fp(3, 2)
    assembly_line(w, d, battery_pack, robots=2, robot_color="orange", tool="claw", item_step=1.1)


@machine("schmuckmanufaktur", 3, 2)
def _():
    w, d = fp(3, 2, "graphite")
    for i in range(4):
        x = -w / 2 + 0.7 + i * 1.15
        bench((x, d * 0.25, H0), w=1.0, d=0.6, color="wood", items=True)
        dome(0.08, (x - 0.3, d * 0.25 + 0.15, H0 + 1.4), "lamp_amber", segs=12, squash=0.6)
        rod((x - 0.3, d * 0.25 + 0.25, H0 + 0.9), (x - 0.3, d * 0.25 + 0.15, H0 + 1.44), 0.015, "steel_dark", verts=6)
        chair((x, d * 0.25 - 0.55, H0))
    for i in range(3):                                                                         # display cases
        x = -w * 0.25 + i * 1.0
        box((0.8, 0.5, 0.9), (x, -d * 0.3, H0), "wood", bevel=0.03)
        box((0.76, 0.46, 0.3), (x, -d * 0.3, H0 + 0.9), "glass_light", bevel=0.01)
        for k in range(3):
            torus(0.05, 0.012, (x - 0.2 + k * 0.2, -d * 0.3, H0 + 0.93), ("gold", "silver", "gold")[k], segs=14)
    smelter = (-w / 2 + 0.4, -d / 2 + 0.45)
    box((0.5, 0.5, 0.8), (smelter[0], smelter[1], H0), "steel_dark", bevel=0.03)
    cyl(0.12, 0.02, (smelter[0], smelter[1], H0 + 0.8), "glow_hot", verts=14, bevel=0.0)
    output_bay(w)


@machine("ram_fertiger", 3, 2)
def _():
    w, d = fp(3, 2, "offwhite")
    smt_line(w, d, item=lambda p: [box((0.3, 0.06, 0.012), (p[0], p[1] - 0.15 + k * 0.1, p[2]), "green", bevel=0.002) for k in range(4)])


@machine("netzteil_fertiger", 3, 2)
def _():
    w, d = fp(3, 2)
    assembly_line(w, d, lambda p: [box((0.3, 0.2, 0.12), p, "graphite", bevel=0.01),
                                   box((0.12, 0.005, 0.06), (p[0], p[1] - 0.1, p[2] + 0.03), "steel_light", bevel=0.0)],
                  robots=1, robot_color="blue", fence=False, item_step=0.7, stations=3)


def bending_cell(w, d, case_fn):
    press_frame(1.5, 0.8, 1.7, (-w * 0.3, d * 0.22, H0), "yellow")
    box((1.5, 0.1, 1.0), (-w * 0.3, d * 0.22 - 0.42, H0), "steel_dark", bevel=0.01)
    lathe_cnc(1.3, 1.0, 1.6, (w * 0.05, d * 0.22, H0), "white")
    sheet_stack((-w * 0.3, -d * 0.28, H0), w=1.1, d=0.7, n=10)
    robot_arm((-0.2, -d * 0.2, H0), yaw=math.pi / 2, reach=1.0, color="orange", gripper="suction")
    roller_conveyor(w * 0.35, (w * 0.25, -d * 0.28, H0), width=0.7, h=0.6, belt=True)
    for k in range(3):
        case_fn((w * 0.12 + k * 0.6, -d * 0.28, H0 + 0.62))
    output_bay(w)


@machine("gehaeusefertigung", 3, 2)
def _():
    w, d = fp(3, 2)
    bending_cell(w, d, lambda p: box((0.4, 0.3, 0.2), p, "steel_light", bevel=0.02))


@machine("gehaeusefertigung_pc", 3, 2)
def _():
    w, d = fp(3, 2)
    bending_cell(w, d, pc_case)


@machine("kamerafabrik", 3, 2)
def _():
    w, d = fp(3, 2, "offwhite")
    def cam(p):
        box((0.22, 0.12, 0.14), p, "black", bevel=0.02)
        cyl(0.06, 0.1, (p[0] + 0.14, p[1], p[2] + 0.07), "graphite", axis="X", verts=16)
        cyl(0.045, 0.01, (p[0] + 0.195, p[1], p[2] + 0.07), "glass_light", axis="X", verts=16, bevel=0.0)
    assembly_line(w, d, cam, robots=2, robot_color="white", fence=False, tool="suction", item_step=0.6, stations=2)


@machine("brillenmanufaktur", 3, 2)
def _():
    w, d = fp(3, 2, "steel")
    for i in range(2):
        lathe_cnc(1.0, 0.8, 1.4, (-w * 0.35 + i * 1.2, d * 0.25, H0), "white")
    for i in range(3):
        x = -w * 0.2 + i * 1.1
        bench((x, -d * 0.3, H0), w=0.9, d=0.6, color="offwhite", items=False)
        for k in range(2):
            p = (x - 0.15 + k * 0.3, -d * 0.3, H0 + 0.9)
            torus(0.06, 0.01, (p[0] - 0.065, p[1], p[2] + 0.06), "black", axis="Y", segs=14)
            torus(0.06, 0.01, (p[0] + 0.065, p[1], p[2] + 0.06), "black", axis="Y", segs=14)
        chair((x, -d * 0.3 - 0.55, H0))
    lens_tray((w * 0.33, d * 0.25, H0 + 0.0))
    output_bay(w)


@machine("chip_fertigungsanlage", 3, 3)
def _():
    w, d = fp(3, 3, "offwhite")
    cleanroom(w, d, inner="litho", product=lambda p: wafer_stack(p, 6))
    for i in range(2):                                                     # gas tanks beside the clean room
        tank(0.25, 1.4, (w / 2 - 0.4, -d / 2 + 0.45 + i * 0.6, H0), "white", top="dome", rings=1, nozzles=False, band="purple")


def smt_line(w, d, item=None, length=None):
    L = length or w * 0.8
    x0 = -0.3
    roller_conveyor(L, (x0, 0, H0), width=0.5, h=0.85, belt=True, color="steel_light")
    machines = [("white", 0.9, 1.3), ("white", 1.0, 1.4), ("offwhite", 1.4, 1.2)]
    x = x0 - L / 2 + 0.8
    for i, (c, ln, hh) in enumerate(machines):
        if x + ln / 2 > x0 + L / 2 - 0.4:
            break
        box((ln, 1.2, hh), (x, 0, H0), c, bevel=0.05)
        box((ln * 0.7, 0.03, 0.35), (x, -0.61, H0 + hh * 0.55), "glass_light", bevel=0.005)
        box((ln * 0.6, 0.5, 0.06), (x, 0, H0 + hh), "steel_light", bevel=0.01)
        stack_light((x + ln / 2 - 0.12, 0.45, H0 + hh))
        x += ln + 0.35
    for k in range(2):
        box((0.6, 0.4, 1.2), (x0 - L / 2 + 0.5 + k * 0.7, d / 2 - 0.4, H0), "steel_light", bevel=0.03)
        for j in range(5):
            spool((x0 - L / 2 + 0.5 + k * 0.7, d / 2 - 0.62, H0 + 0.2 + j * 0.2), r=0.09, w=0.05, color="black", axis="Y")
    control_panel((x0, -d / 2 + 0.4, H0), "+Y")
    if item:
        item((w / 2 - 0.45, -d / 2 + 0.6, H0 + 0.0))
    output_bay(w, width=0.6)


@machine("platinenbestuecker", 3, 3)
def _():
    w, d = fp(3, 3, "offwhite")
    smt_line(w, d, item=lambda p: [box((0.35, 0.25, 0.015), (p[0], p[1], p[2] + k * 0.03), "green", bevel=0.002) for k in range(6)])
    box((w * 0.5, 0.8, 1.0), (-0.5, d / 2 - 1.2, H0), "white", bevel=0.05)                    # reflow oven (2nd row)
    box((w * 0.5 + 0.04, 0.5, 0.03), (-0.5, d / 2 - 1.2, H0 + 1.0), "steel_light", bevel=0.0)
    for k in range(5):
        box((0.06, 0.01, 0.06), (-0.5 - w * 0.2 + k * w * 0.1, d / 2 - 1.61, H0 + 0.75), ("lamp_red", "lamp_amber")[k % 2], bevel=0.0)


@machine("montageband_smartphone", 5, 3)
def _():
    w, d = fp(5, 3, "offwhite")
    assembly_line(w, d, lambda p: [phone((p[0] - 0.1 + k * 0.2, p[1], p[2])) for k in range(2)],
                  robots=4, robot_color="white", fence=False, tool="suction", item_step=0.8, stations=4)
    box((1.4, 1.0, 1.4), (-w / 2 + 0.9, -d / 2 + 0.7, H0), "white", bevel=0.05)
    crates((w / 2 - 1.6, -d / 2 + 0.5, H0), nx=2, ny=2, nz=3, size=(0.35, 0.25, 0.18), color="white")


@machine("montageband_pc", 5, 3)
def _():
    w, d = fp(5, 3, "steel")
    assembly_line(w, d, pc_case, robots=2, robot_color="blue", fence=False, tool="suction", item_step=0.9, stations=4)
    for k in range(2):
        pc_case((w / 2 - 1.6 + k * 0.5, -d / 2 + 0.45, H0))


# ---- fahrzeug -------------------------------------------------------
@machine("reifenpresse", 3, 2)
def _():
    w, d = fp(3, 2)
    for i in range(2):
        x = -w * 0.3 + i * 1.7
        box((1.4, 1.3, 0.8), (x, d * 0.15, H0), "blue_dark", bevel=0.05)
        cyl(0.55, 0.3, (x, d * 0.15, H0 + 0.8), "steel_dark", verts=28)
        box((1.4, 0.2, 1.6), (x, d * 0.15 + 0.6, H0 + 0.8), "blue_dark", bevel=0.04)
        box((1.2, 1.1, 0.25), (x, d * 0.15 - 0.05, H0 + 2.15), "blue_dark", bevel=0.04)
        cyl(0.5, 0.2, (x, d * 0.15 - 0.25, H0 + 2.1), "steel_dark", verts=28)
        tire((x, d * 0.15, H0 + 1.1), r=0.42, w=0.22)
        pipe([(x - 0.69, d * 0.15, H0 + 0.5), (x - 0.75, d * 0.15 + 0.8, H0 + 0.5), (x - 0.75, d / 2 - 0.1, H0 + 2.2)], 0.05, "steel_light", flanges=False)
    for k in range(4):
        tire((w * 0.2 + (k // 2) * 0.85, -d * 0.3, H0 + (k % 2) * 0.26), r=0.38, w=0.22)
    output_bay(w)
    control_panel((-w / 2 + 0.4, -d / 2 + 0.45, H0), "+Y")


@machine("motorenwerk", 3, 2)
def _():
    w, d = fp(3, 2)
    assembly_line(w, d, engine_block, robots=2, robot_color="orange", tool="claw", item_step=1.1)


@machine("getriebefabrik", 3, 2)
def _():
    w, d = fp(3, 2)
    for i in range(2):
        lathe_cnc(1.4, 1.1, 1.7, (-w * 0.3 + i * 1.65, d * 0.2, H0), "white")
    for k in range(3):
        gear((-w * 0.2 + k * 0.7, -d * 0.3, H0 + 0.6), r=0.22 + k * 0.04, w=0.08)
    box((2.6, 0.8, 0.6), (-w * 0.05, -d * 0.3, H0), "steel", bevel=0.04)
    for k in range(2):
        box((0.5, 0.4, 0.35), (w * 0.3 + k * 0.6 - 0.3, -d * 0.3, H0 + 0.6), "blue_dark", bevel=0.04)
        cyl(0.07, 0.12, (w * 0.3 + k * 0.6 - 0.3, -d * 0.3 - 0.25, H0 + 0.78), "steel_light", axis="Y", verts=12)
    box((1.3, 0.8, 0.6), (w * 0.3, -d * 0.3, H0), "steel", bevel=0.04)
    output_bay(w)


@machine("elektromotorenwerk", 3, 2)
def _():
    w, d = fp(3, 2)
    for i in range(3):
        x = -w * 0.35 + i * 1.0
        box((0.8, 0.8, 0.9), (x, d * 0.25, H0), "white", bevel=0.04)
        cyl(0.22, 0.3, (x, d * 0.25, H0 + 0.9), "copper", verts=24)
        cyl(0.1, 0.32, (x, d * 0.25, H0 + 0.9), "steel_dark", verts=16, bevel=0.0)
        box((0.9, 0.24, 0.04), (x, d * 0.25 + 0.52, H0 + 1.3), "steel_dark", bevel=0.0)          # spool shelf
        for sx in (-0.4, 0.4):
            box((0.05, 0.05, 1.3), (x + sx, d * 0.25 + 0.6, H0), "steel_dark", bevel=0.0)
        for k in range(4):
            spool((x - 0.25 + k * 0.17, d * 0.25 + 0.55, H0 + 1.395), r=0.06, w=0.06, color="copper", axis="X")
    roller_conveyor(w * 0.75, (0.1, -d * 0.28, H0), width=0.7, h=0.6, belt=True)
    for k in range(4):
        motor((-w * 0.2 + k * 0.8, -d * 0.28, H0 + 0.82), axis="X", r=0.16, length=0.4, color="blue")
    output_bay(w)


@machine("montageband_auto", 5, 3)
def _():
    w, d = fp(5, 3)
    assembly_line(w, d, lambda p: car_body(p, "red"), robots=4, robot_color="orange", tool="weld", item_step=2.4)


@machine("montageband_elektroauto", 5, 3)
def _():
    w, d = fp(5, 3, "steel")
    assembly_line(w, d, lambda p: car_body(p, "white", electric=True), robots=4, robot_color="blue", tool="claw", item_step=2.4)
    for k in range(2):
        battery_pack((-w / 2 + 0.8 + k * 0.9, -d / 2 + 0.55, H0))


@machine("montageband_flugzeug", 6, 4)
def _():
    w, d = fp(6, 4)
    for sx in (-1, 0, 1):                                                                    # jigs
        box((0.6, 2.4, 0.8), (sx * 3.0, 0, H0), "yellow", bevel=0.04)
        torus(0.85, 0.08, (sx * 3.0, 0, H0 + 1.75), "yellow", axis="X", segs=32)
    plane_fuselage((0.2, 0, H0 + 1.75), length=8.5, r=0.75)
    for side in (-1, 1):                                                                     # scaffolding
        y = side * 1.75
        platform(6.0, 0.8, (-0.6, y, H0), 1.6, rails=("n" if side > 0 else "s"))
        stairs((-4.4, y, H0), 1.0, 1.6, width=0.7, axis="X")
    gantry(w - 0.6, d - 0.4, 5.0, (0, 0, H0), trolley_at=0.7)
    output_bay(w, width=1.2)
    control_panel((w / 2 - 1.0, d / 2 - 0.5, H0), "-Y")


@machine("montageband_frachtschiff", 6, 4)
def _():
    w, d = fp(6, 4, "concrete")
    box((w - 0.6, d - 1.6, 0.25), (0, 0, H0), "concrete", bevel=0.05)
    for k in range(6):
        box((0.4, 1.6, 0.35), (-w / 2 + 1.5 + k * 1.6, 0, H0 + 0.25), "wood", bevel=0.02)
    ship_hull((0.0, 0, H0 + 0.6), length=9.5, beam_w=2.6, h=1.8)
    gantry(w - 0.4, d - 0.3, 5.2, (0, 0, H0), trolley_at=0.35)
    for side in (-1, 1):
        platform(4.0, 0.7, (-1.5, side * 2.1, H0), 1.4, rails=("n" if side > 0 else "s"))
    output_bay(w, width=1.2)


# ---- lebensmittel ---------------------------------------------------
@machine("roestanlage", 2, 2)
def _():
    w, d = fp(2, 2, "steel")
    box((1.2, 1.1, 0.9), (-w * 0.25, d * 0.15, H0), "red", bevel=0.05)
    cyl(0.5, 0.9, (-w * 0.25 + 0.05, d * 0.15, H0 + 1.45), "steel_dark", axis="X", verts=28)
    cyl(0.46, 0.05, (-w * 0.25 + 0.52, d * 0.15, H0 + 1.45), "glass", axis="X", verts=24, bevel=0.0)
    hopper((-w * 0.25 - 0.15, d * 0.15, H0 + 1.95), top=0.6, bottom=0.2, h=0.5, color="stainless")
    chimney((-w * 0.25 - 0.5, d * 0.15 + 0.4, H0 + 0.9), r=0.12, h=2.4, bands=False)
    cyl(0.6, 0.25, (w * 0.12, -d * 0.2, H0 + 0.5), "stainless", verts=32)                       # cooling tray
    cyl(0.55, 0.02, (w * 0.12, -d * 0.2, H0 + 0.74), "brown", verts=32, bevel=0.0)
    for k in range(3):
        box((0.08, 0.08, 0.5), (w * 0.12 + math.cos(k * 2.1) * 0.45, -d * 0.2 + math.sin(k * 2.1) * 0.45, H0), "steel_dark", bevel=0.01)
    for k in range(3):
        box((0.5, 0.35, 0.6), (w * 0.38, d * 0.25 - k * 0.0, H0 + k * 0.0), "beige", bevel=0.08) if k == 0 else None
    coffee_bags((w / 2 - 0.5, -d / 2 + 0.45, H0))
    output_bay(w)


@machine("kakaopresse", 2, 2)
def _():
    w, d = fp(2, 2, "steel")
    box((w * 0.6, 1.0, 0.7), (-0.3, d * 0.15, H0), "offwhite", bevel=0.05)
    for k in range(4):
        cyl(0.18, 0.7, (-0.3 - w * 0.22 + k * w * 0.15, d * 0.15, H0 + 0.7), "stainless", verts=20)
    cyl(0.2, w * 0.55, (-0.3, d * 0.15, H0 + 1.55), "steel", axis="X", verts=20)
    box((0.5, 0.4, 0.4), (-0.3 - w * 0.33, d * 0.15, H0 + 1.4), "blue", bevel=0.04)
    tank(0.35, 0.9, (w * 0.2, -d * 0.25, H0), "stainless", top="flat", rings=1, legs=0.3, band="brown")
    for k in range(3):
        cyl(0.17, 0.2, (-0.6 + k * 0.4, -d * 0.3, H0), "brown", verts=20, bevel=0.03)
        cyl(0.17, 0.2, (-0.6 + k * 0.4, -d * 0.3, H0 + 0.2), "brown", verts=20, bevel=0.03)
    output_bay(w)
    control_panel((w / 2 - 0.4, d / 2 - 0.4, H0), "-Y")


@machine("muehle", 2, 2)
def _():
    w, d = fp(2, 2, "steel")
    tank(0.55, 2.2, (-w * 0.3, d * 0.25, H0), "offwhite", top="cone", bottom="cone", legs=0.7, rings=2)
    for i in range(2):
        x = -w * 0.25 + i * 0.95
        box((0.8, 0.6, 1.1), (x, -d * 0.22, H0), "blue", bevel=0.05)
        box((0.6, 0.4, 0.45), (x, -d * 0.22, H0 + 1.1), "offwhite", bevel=0.04)
        cyl(0.07, 0.6, (x, -d * 0.22, H0 + 1.55), "stainless", verts=12)
    box((1.1, 1.0, 1.2), (w * 0.18, d * 0.22, H0 + 0.7), "white", bevel=0.05)                 # plansifter
    for sx in (-1, 1):
        for sy in (-1, 1):
            rod((w * 0.18 + sx * 0.45, d * 0.22 + sy * 0.4, H0), (w * 0.18 + sx * 0.45, d * 0.22 + sy * 0.4, H0 + 0.7), 0.03, "steel_dark", verts=6)
    pipe([(-w * 0.25, -d * 0.22, H0 + 1.7), (-w * 0.25, -d * 0.22, H0 + 2.4), (w * 0.18, d * 0.22, H0 + 2.4), (w * 0.18, d * 0.22, H0 + 1.9)], 0.07, "stainless")
    bag_pallet((w / 2 - 0.7, -d / 2 + 0.55, H0), "white", layers=2, label="yellow")
    output_bay(w)


@machine("kaeserei", 2, 2)
def _():
    w, d = fp(2, 2, "offwhite")
    for i in range(2):
        hvessel(0.42, 1.2, (-w * 0.3 + 0.25, -d * 0.25 + i * 1.1, H0), "stainless", axis="X", saddles=True)
        motor((-w * 0.3 + 0.55, -d * 0.25 + i * 1.1, H0 + 1.14 + 0.12 + 0.1), axis="Z", r=0.08, length=0.2, color="blue")   # upright stirrer drive on top
    for lvl in range(4):                                                                       # ripening rack
        box((1.2, 0.5, 0.03), (w * 0.2, d * 0.25, H0 + 0.2 + lvl * 0.45), "wood", bevel=0.005)
        for k in range(3):
            cheese_wheel((w * 0.2 - 0.38 + k * 0.38, d * 0.25, H0 + 0.23 + lvl * 0.45), r=0.16, h=0.12)
    frame(1.25, 0.55, 1.9, (w * 0.2, d * 0.25, H0), "steel_light", t=0.04, braces=False)
    for k in range(2):
        cheese_wheel((w * 0.18 + k * 0.4, -d * 0.3, H0), r=0.18, h=0.13)
    output_bay(w)


@machine("wasseraufbereitungsanlage", 2, 2)
def _():
    w, d = fp(2, 2, "concrete")
    for i in range(2):
        x = -w * 0.25 + i * 1.3
        box((1.2, 1.2, 0.7), (x, d * 0.2, H0), "concrete", bevel=0.04)
        box((1.05, 1.05, 0.02), (x, d * 0.2, H0 + 0.66), "teal", bevel=0.0)
        box((0.1, 1.2, 0.1), (x, d * 0.2, H0 + 0.85), "steel_dark", bevel=0.01)
        cyl(0.04, 0.3, (x, d * 0.2, H0 + 0.55), "steel", verts=8)
    railing([(-w * 0.25 - 0.6, d * 0.2 - 0.62), (w * 0.12 + 0.6, d * 0.2 - 0.62)], H0 + 0.7, h=0.8)
    for i in range(3):
        tank(0.28, 1.4, (-w * 0.3 + i * 0.65, -d * 0.3, H0), "blue", top="dome", rings=1, nozzles=False)
    py = -d * 0.3 + 0.42                                                                       # header pipe in front of the tanks
    pipe([(-w * 0.3, py, H0 + 0.4), (w * 0.12 + 0.25, py, H0 + 0.4), (w * 0.12 + 0.25, d * 0.2 - 0.4, H0 + 0.4)], 0.06, "steel_light", flanges=False)   # into the basin
    for k in range(3):
        rod((-w * 0.3 + k * 0.65, -d * 0.3 + 0.25, H0 + 0.4), (-w * 0.3 + k * 0.65, py, H0 + 0.4), 0.04, "steel_light", verts=10)
    for k in range(2):
        valve((-w * 0.3 + k * 0.65 + 0.325, py, H0 + 0.4), "X", "blue")
    for k in range(3):
        cyl(0.18, 0.45, (w / 2 - 0.4, -d / 2 + 0.4 + k * 0.4, H0), "blue_light", verts=16)
    output_bay(w)


@machine("baeckerei", 2, 2)
def _():
    w, d = fp(2, 2, "offwhite")
    box((1.0, 0.9, 0.9), (-w * 0.33, d * 0.25, H0), "white", bevel=0.05)                     # spiral mixer
    cyl(0.32, 0.4, (-w * 0.33 + 0.1, d * 0.25, H0 + 0.6), "stainless", verts=24)
    box((0.35, 0.5, 0.5), (-w * 0.33 - 0.25, d * 0.25, H0 + 0.9), "white", bevel=0.04)
    box((w * 0.75, 1.0, 1.0), (0.1, -d * 0.18, H0), "stainless", bevel=0.05)                # tunnel oven
    box((w * 0.7, 0.03, 0.2), (0.1, -d * 0.18 - 0.51, H0 + 0.45), "glass", bevel=0.005)
    box((w * 0.7, 0.02, 0.1), (0.1, -d * 0.18 - 0.53, H0 + 0.5), "glow", bevel=0.0)
    for k in range(3):
        cyl(0.1, 0.35, (-w * 0.15 + k * 0.7, -d * 0.18, H0 + 1.0), "steel_light", verts=12)
    for lvl in range(4):
        bread_tray((w * 0.25, d * 0.25, H0 + 0.1 + lvl * 0.3))
    frame(0.65, 0.45, 1.3, (w * 0.25, d * 0.25, H0), "steel_light", t=0.03, braces=False)
    output_bay(w)


@machine("fischverarbeitung", 3, 2)
def _():
    w, d = fp(3, 2, "offwhite")
    assembly_line(w, d, fish_crate, robots=0, fence=False, item_step=0.9, stations=0)
    for i in range(3):
        x = -w * 0.3 + i * 1.3
        box((1.0, 0.6, 0.9), (x, d * 0.32, H0), "stainless", bevel=0.03)
        box((0.9, 0.5, 0.02), (x, d * 0.32, H0 + 0.9), "white", bevel=0.0)
    box((1.4, 1.0, 2.0), (-w / 2 + 0.8, -d / 2 + 0.6, H0), "white", bevel=0.05)              # cold store
    box((0.6, 0.03, 1.6), (-w / 2 + 0.8, -d / 2 + 0.09, H0 + 0.1), "steel_light", bevel=0.01)
    box((0.5, 0.4, 0.3), (-w / 2 + 0.8, -d / 2 + 0.6, H0 + 2.0), "steel_light", bevel=0.03)
    cyl(0.15, 0.05, (-w / 2 + 0.8, -d / 2 + 0.6, H0 + 2.3), "steel_dark", verts=16)


@machine("kaffeeroesterei_endprodukt", 3, 2)
def _():
    w, d = fp(3, 2, "steel")
    box((1.3, 1.2, 0.9), (-w * 0.32, d * 0.15, H0), "red", bevel=0.05)
    cyl(0.55, 1.0, (-w * 0.32 + 0.05, d * 0.15, H0 + 1.45), "steel_dark", axis="X", verts=28)
    hopper((-w * 0.32 - 0.15, d * 0.15, H0 + 1.96), top=0.6, bottom=0.2, h=0.5, color="stainless")
    chimney((-w * 0.32 - 0.6, d * 0.15 + 0.45, H0 + 0.9), r=0.12, h=2.6, bands=False)
    box((1.0, 0.9, 1.6), (w * 0.08, d * 0.2, H0), "white", bevel=0.05)                       # packer
    hopper((w * 0.08, d * 0.2, H0 + 1.6), top=0.5, bottom=0.15, h=0.4, color="stainless")
    box((0.8, 0.03, 0.5), (w * 0.08, d * 0.2 - 0.46, H0 + 0.6), "glass_light", bevel=0.005)
    roller_conveyor(w * 0.5, (w * 0.18, -d * 0.28, H0), width=0.5, h=0.7, belt=True)
    for k in range(3):
        coffee_bags((w * 0.0 + k * 0.6, -d * 0.28, H0 + 0.72))
    output_bay(w)


@machine("schokoladenfabrik", 3, 2)
def _():
    w, d = fp(3, 2, "offwhite")
    for i in range(2):
        x = -w * 0.33 + i * 1.2
        cyl(0.45, 0.8, (x, d * 0.22, H0), "stainless", verts=28)
        dome(0.45, (x, d * 0.22, H0 + 0.8), "stainless", segs=28, squash=0.4)
        motor((x, d * 0.22, H0 + 1.1), axis="X", r=0.1, length=0.25, color="blue")
        cyl(0.4, 0.02, (x, d * 0.22, H0 + 0.81), "brown", verts=24, bevel=0.0)
    tank(0.35, 1.2, (w * 0.12, d * 0.25, H0), "stainless", top="dome", rings=1, legs=0.3, band="brown")
    roller_conveyor(w * 0.85, (0.0, -d * 0.25, H0), width=0.6, h=0.8, belt=True)
    box((1.4, 0.8, 0.8), (-w * 0.05, -d * 0.25, H0 + 0.4), "white", bevel=0.05)              # cooling tunnel
    for k in range(4):
        choco_bars((w * 0.15 + k * 0.32, -d * 0.25, H0 + 0.82), n=3)
    pipe([(-w * 0.33, d * 0.22 - 0.45, H0 + 0.3), (-w * 0.33, -d * 0.05, H0 + 0.3), (-w * 0.33, -d * 0.05, H0 + 1.4),
          (-w * 0.05 - 0.5, -d * 0.05, H0 + 1.4), (-w * 0.05 - 0.5, -d * 0.25 + 0.25, H0 + 1.4), (-w * 0.05 - 0.5, -d * 0.25 + 0.25, H0 + 1.18)],
         0.05, "stainless", flanges=False)                                                        # into the top of the cooling tunnel
    output_bay(w)


# ---- holz und textil ------------------------------------------------
@machine("saegewerk_verarbeitung", 2, 2)
def _():
    w, d = fp(2, 2)
    roller_conveyor(w * 0.85, (-0.1, 0, H0), width=0.8, h=0.6)
    log((-w * 0.25, 0, H0 + 0.82), r=0.22, length=1.6)
    box((0.5, 1.6, 1.8), (0.15, 0, H0), "green", bevel=0.05)                                  # band saw
    cyl(0.4, 0.15, (0.15, -0.45, H0 + 1.5), "steel_light", axis="X", verts=24)
    cyl(0.4, 0.15, (0.15, -0.45, H0 + 0.4), "steel_light", axis="X", verts=24)
    box((0.02, 0.06, 1.1), (0.41, -0.05, H0 + 0.45), "silver", bevel=0.0)
    for k in range(3):
        log((-w * 0.25, d * 0.32 + (k % 2) * 0.0, H0 + 0.22 + k * 0.4), r=0.2, length=1.5)
    for s in (-1, 1):
        box((0.12, 0.12, 1.2), (-w * 0.25 + s * 0.7, d * 0.32 + 0.3, H0), "steel_dark", bevel=0.01)
    planks((w * 0.25, -d * 0.3, H0))
    chimney((w * 0.3, d * 0.3, H0), r=0.15, h=1.6, bands=False)
    output_bay(w)


@machine("zellstofffabrik", 2, 2)
def _():
    w, d = fp(2, 2)
    tank(0.55, 3.0, (-w * 0.28, d * 0.2, H0), "steel_light", top="dome", bottom="cone", legs=0.5, rings=3)
    tank(0.42, 1.6, (-w * 0.28, -d * 0.3, H0), "offwhite", top="flat", rings=1, band="green")
    hvessel(0.35, 1.3, (w * 0.12, d * 0.25, H0), "stainless", axis="X")
    for k in range(3):
        cyl(0.18, 1.0, (w * 0.05 + k * 0.4, -d * 0.2, H0 + 0.55), "steel_light", axis="Y", verts=18)
    box((1.3, 1.1, 0.4), (w * 0.15, -d * 0.2, H0), "steel", bevel=0.03)
    pipe([(-w * 0.28, d * 0.2, H0 + 4.0), (-w * 0.28, d * 0.2, H0 + 4.3), (w * 0.12, d * 0.25, H0 + 4.3), (w * 0.12, d * 0.25, H0 + 1.0)], 0.07, "steel_light")
    for k in range(3):
        box((0.6, 0.45, 0.25), (w / 2 - 0.45, -d / 2 + 0.4, H0 + k * 0.25), "cream", bevel=0.03)
    output_bay(w)


@machine("spinnerei", 2, 2)
def _():
    w, d = fp(2, 2, "steel")
    for i in range(2):
        y = -d * 0.22 + i * 1.3
        box((w * 0.72, 0.6, 0.9), (-0.35, y, H0), "green", bevel=0.04)
        box((w * 0.72, 0.4, 0.06), (-0.35, y, H0 + 1.5), "steel_light", bevel=0.01)
        for sx in (-1, 1):                                                                         # creel posts
            box((0.06, 0.06, 1.5), (-0.35 + sx * (w * 0.36 - 0.05), y, H0), "steel_dark", bevel=0.005)
        for k in range(8):
            x = -0.35 - w * 0.33 + k * w * 0.095
            cyl(0.04, 0.3, (x, y - 0.2, H0 + 0.895), "white", verts=10)
            cyl(0.06, 0.14, (x, y + 0.1, H0 + 1.56), ("beige", "red")[i], verts=12)
        box((0.24, 0.62, 1.2), (-w / 2 + 0.16, y, H0), "steel", bevel=0.03)                       # gearbox end
    for k in range(4):
        spool((w * 0.32, -d * 0.35 + k * 0.32, H0 + 0.145), r=0.15, w=0.3, color="beige", axis="X")
    output_bay(w)


def loom(pos, w=1.2, d=0.9, color="green", cloth="fabric"):
    x, y, z = pos
    box((w, d, 0.7), (x, y, z), color, bevel=0.04)
    cyl(0.15, w - 0.1, (x, y + d / 2 - 0.15, z + 0.85), "steel_light", axis="X", verts=18)
    box((w - 0.2, d * 0.7, 0.015), (x, y - 0.05, z + 0.75), cloth, bevel=0.0)
    for k in range(2):
        box((w + 0.04, 0.06, 0.6), (x, y - 0.1 + k * 0.25, z + 0.7), "steel_dark", bevel=0.005)
    cyl(0.18, w - 0.1, (x, y - d / 2 + 0.1, z + 0.5), cloth, axis="X", verts=18)
    box((w + 0.04, d * 0.6, 0.1), (x, y, z + 1.3), color, bevel=0.02)


@machine("weberei", 2, 2)
def _():
    w, d = fp(2, 2, "steel")
    for i in range(2):
        for j in range(2):
            loom((-w * 0.22 + i * 1.35, -d * 0.22 + j * 1.25, H0), w=1.1, d=0.9, cloth=("fabric", "beige")[j])
    for k in range(2):
        paper_roll((w / 2 - 0.45, -d / 2 + 0.4 + k * 0.6, H0 + 0.22), r=0.2, w=0.7, color="fabric", axis="X")
    output_bay(w)


@machine("papierfabrik", 2, 2)
def _():
    w, d = fp(2, 2)
    box((w * 0.85, 1.3, 0.5), (-0.15, 0, H0), "steel_dark", bevel=0.04)
    for k in range(6):
        cyl(0.22 if k % 2 else 0.3, 1.2, (-w * 0.35 + k * 0.48, 0, H0 + 0.8 + (k % 2) * 0.2), "steel_light", axis="Y", verts=22)
    box((w * 0.75, 1.0, 0.01), (-0.15, 0, H0 + 1.12), "white", bevel=0.0)
    for s in (-1, 1):
        box((w * 0.85, 0.15, 1.4), (-0.15, s * 0.72, H0 + 0.3), "blue", bevel=0.03)
    duct([(-w * 0.3, 0, H0 + 2.0), (w * 0.15, 0, H0 + 2.0)], 0.35)
    box((w * 0.6, 1.5, 0.3), (-0.05, 0, H0 + 1.69), "offwhite", bevel=0.04)
    paper_roll((w / 2 - 0.7, -d / 2 + 0.45, H0 + 0.35), r=0.32, w=1.0, axis="X")
    output_bay(w)


@machine("kartonfabrik", 2, 2)
def _():
    w, d = fp(2, 2)
    for k in range(2):
        paper_roll((-w * 0.38, -0.5 + k * 1.0, H0 + 0.35), r=0.32, w=0.9, color="cardboard", axis="Y")
        box((0.6, 0.4, 0.05), (-w * 0.38, -0.5 + k * 1.0, H0), "steel_dark", bevel=0.01)
    box((w * 0.5, 1.2, 0.9), (0.0, 0, H0), "blue", bevel=0.05)
    for k in range(4):
        cyl(0.12, 1.1, (-w * 0.2 + k * 0.4, 0, H0 + 1.0), "steel_light", axis="Y", verts=16)
    box((w * 0.5, 1.0, 0.02), (0.0, 0, H0 + 0.92), "cardboard", bevel=0.0)
    for k in range(6):
        box((0.9, 0.7, 0.05), (w * 0.3, d * 0.3, H0 + k * 0.06), "cardboard", bevel=0.005)
    crates((w * 0.3, -d * 0.32, H0), nx=2, ny=1, nz=2, size=(0.5, 0.4, 0.3))
    output_bay(w)


@machine("moebelfabrik", 3, 2)
def _():
    w, d = fp(3, 2)
    box((2.2, 1.4, 0.8), (-w * 0.25, d * 0.15, H0), "steel", bevel=0.04)                     # CNC router
    box((2.0, 1.2, 0.04), (-w * 0.25, d * 0.15, H0 + 0.8), "wood_light", bevel=0.005)
    for s in (-1, 1):
        box((0.15, 0.15, 0.9), (-w * 0.25 + 0.2, d * 0.15 + s * 0.72, H0 + 0.8), "orange", bevel=0.02)
    box((0.25, 1.6, 0.25), (-w * 0.25 + 0.2, d * 0.15, H0 + 1.6), "orange", bevel=0.03)
    box((0.25, 0.25, 0.5), (-w * 0.25 + 0.2, d * 0.15 - 0.2, H0 + 1.2), "steel_dark", bevel=0.03)
    duct([(-w * 0.25 + 0.2, d * 0.15 - 0.2, H0 + 1.9), (-w / 2 + 0.3, d / 2 - 0.3, H0 + 1.9)], 0.2)
    planks((-w * 0.25, -d * 0.32, H0))
    bench((w * 0.08, -d * 0.3, H0), w=1.4, d=0.7, color="wood")
    sofa((w * 0.18, d * 0.25, H0))
    table_furniture((w * 0.32, -d * 0.05, H0))
    output_bay(w)


@machine("konfektionsfabrik", 3, 2)
def _():
    w, d = fp(3, 2, "steel")
    for i in range(3):
        for j in range(2):
            x, y = -w * 0.33 + i * 1.05, -d * 0.25 + j * 0.95
            box((0.9, 0.55, 0.05), (x, y, H0 + 0.75), "offwhite", bevel=0.01)
            for sx in (-1, 1):
                box((0.04, 0.5, 0.75), (x + sx * 0.4, y, H0), "steel_dark", bevel=0.005)
            box((0.35, 0.15, 0.25), (x, y + 0.1, H0 + 0.8), "white", bevel=0.03)              # sewing machine
            box((0.08, 0.15, 0.12), (x - 0.12, y + 0.1, H0 + 0.95), "white", bevel=0.02)
            box((0.3, 0.3, 0.01), (x + 0.15, y - 0.12, H0 + 0.8), ("fabric", "red", "green")[i], bevel=0.0)
            chair((x, y - 0.5, H0))
    garment_rack((w * 0.3, d * 0.25, H0))
    for k in range(3):
        paper_roll((w * 0.3, -d * 0.35 + k * 0.0, H0 + 0.15 + k * 0.3), r=0.14, w=1.0, color=("fabric", "red", "beige")[k], axis="X")
    output_bay(w)


# ---- schwerbau ------------------------------------------------------
@machine("fertighaus_montage", 3, 3)
def _():
    w, d = fp(3, 3, "concrete")
    for k in range(3):
        house_panel((-w * 0.18 + k * 0.0, -d * 0.3 + k * 0.6, H0), w=3.2, h=2.2, window=k != 1)
        for s in (-1, 1):
            box((0.12, 0.6, 0.4), (-w * 0.18 + s * 1.7, -d * 0.3 + k * 0.6, H0), "steel_dark", bevel=0.01)
    box((2.4, 1.8, 0.1), (-w * 0.1, d * 0.3, H0 + 0.3), "steel", bevel=0.02)                 # framing table
    for fx in (-1.1, 1.1):
        for fy in (-0.8, 0.8):
            box((0.1, 0.1, 0.31), (-w * 0.1 + fx, d * 0.3 + fy, H0), "steel_dark", bevel=0.01)
    for k in range(6):
        box((0.06, 1.7, 0.12), (-w * 0.1 - 1.1 + k * 0.44, d * 0.3, H0 + 0.4), "wood_light", bevel=0.005)
    gantry(w - 0.6, d - 0.6, 3.4, (-0.1, 0, H0), trolley_at=0.45)
    planks((w * 0.33, d * 0.3, H0))
    output_bay(w, width=1.0)


@machine("montageband_windkraftanlage", 5, 3)
def _():
    w, d = fp(5, 3)
    for sx in (-2.0, 1.2):
        box((0.6, 2.0, 0.7), (sx, 0, H0), "steel", bevel=0.04)
    nacelle((-0.3, 0, H0 + 0.7), length=4.2, r=0.9)
    for k in range(2):                                                                         # blade on stands
        y = -d / 2 + 0.45 + k * (d - 0.9)
        box((w - 2.0, 0.35, 0.12), (-0.8, y, H0 + 0.7), "offwhite", bevel=0.05)
        for s in (-1, 0, 1):
            box((0.3, 0.4, 0.7), (-0.8 + s * 2.8, y, H0), "yellow", bevel=0.02)
    gantry(w - 0.6, d - 0.3, 4.2, (0, 0, H0), trolley_at=0.45)
    control_panel((w / 2 - 1.0, d / 2 - 0.5, H0), "-Y")
    output_bay(w, width=1.2)


@machine("kraftwerk_montage_kernkraftwerk", 5, 4)
def _():
    w, d = fp(5, 4, "concrete")
    x0 = -w * 0.18
    box((2.6, 2.6, 0.5), (x0, 0, H0), "concrete", bevel=0.05)
    cyl(1.0, 2.8, (x0, 0, H0 + 0.5), "steel_light", verts=36)                                   # pressure vessel
    dome(1.0, (x0, 0, H0 + 3.3), "steel_light", segs=36, squash=0.6)
    cyl(1.12, 0.3, (x0, 0, H0 + 3.0), "steel", verts=36)
    for k in range(12):
        a = k * math.pi / 6
        cyl(0.05, 0.4, (x0 + math.cos(a) * 1.08, math.sin(a) * 1.08, H0 + 2.95), "steel_dark", verts=8)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        rod((x0 + math.cos(a) * 1.0, math.sin(a) * 1.0, H0 + 2.3), (x0 + math.cos(a) * 1.6, math.sin(a) * 1.6, H0 + 2.3), 0.22, "steel")
        flange((x0 + math.cos(a) * 1.6, math.sin(a) * 1.6, H0 + 2.3), 0.22, "X" if abs(math.cos(a)) > 0.5 else "Y")
    for k in range(2):                                                                         # steam generators
        y = -d * 0.3 + k * d * 0.6
        tank(0.5, 2.6, (w * 0.18, y, H0), "white", top="dome", rings=3, legs=0.3, band="yellow", ladder_side=0)
    platform(3.4, 3.4, (x0, 0, H0), 2.2, rails="all", legs=True)
    gantry(w - 0.4, d - 0.4, 5.6, (0, 0, H0), trolley_at=0.75)
    for k in range(2):
        barrel((w / 2 - 0.4, -d / 2 + 0.5 + k * 0.65, H0), "yellow")
    output_bay(w, width=1.2)


@machine("kraftwerk_montage_gaskraftwerk", 5, 3)
def _():
    w, d = fp(5, 3)
    for sx in (-2.6, -0.3, 1.8):
        box((0.6, 1.6, 0.6), (sx, 0, H0), "steel", bevel=0.04)
    cyl(0.6, 1.8, (-1.6, 0, H0 + 1.35), "steel_light", axis="X", verts=32, r2=0.9)            # compressor
    cyl(0.95, 1.2, (-0.1, 0, H0 + 1.35), "steel", axis="X", verts=32)                         # combustor
    for k in range(8):
        a = k * math.pi / 4
        cyl(0.1, 0.4, (-0.1, math.cos(a) * 1.0, H0 + 1.35 + math.sin(a) * 1.0), "steel_dark", axis="Y" if abs(math.cos(a)) > 0.7 else "X", verts=10)
    cyl(0.9, 1.4, (1.2, 0, H0 + 1.35), "steel_light", axis="X", verts=32, r2=1.15)            # turbine
    cyl(1.0, 0.8, (2.4, 0, H0 + 1.35), "steel_dark", axis="X", verts=32)
    gantry(w - 0.4, d - 0.3, 4.0, (0, 0, H0), trolley_at=0.55)
    platform(3.0, 0.7, (-0.5, -d / 2 + 0.6, H0), 1.4, rails="s")
    control_panel((w / 2 - 1.0, d / 2 - 0.5, H0), "-Y")
    output_bay(w, width=1.2)
