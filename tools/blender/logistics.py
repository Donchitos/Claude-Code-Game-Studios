"""Logistics, warehouse, floor links and docks.

Conventions (Blender, Z up, metres, one cell = 2 m):
- belts, crossings: goods flow along +X, belt surface at about 0.28 m
  (the game draws goods at 0.38 m, pallets at 0.25 m)
- forklift: forks point to -Y (Godot +Z, the driving direction)
- pallet rack: long along Y (1 x 3 cells = 2 x 6 m)
- docks: the outside (truck or track side) is +X; the game turns them to the plot edge
- floor links: one cell, about 3 m high (the game adds the arrow and label)
"""

import math

from kit import *  # noqa: F401,F403

C = 2.0  # cell size


# ---------------------------------------------------------------- belts
def foerderband():
    L, W = C, 1.24
    top = 0.28
    for s in (-1, 1):                                                       # side frames
        box((L, 0.07, 0.14), (0, s * W / 2, top - 0.1), "steel", bevel=0.012)
        box((L, 0.02, 0.06), (0, s * (W / 2 - 0.02), top + 0.02), "yellow", bevel=0.004)  # guide rails
    box((L - 0.02, W - 0.07, 0.035), (0, 0, top - 0.035), "rubber", bevel=0.01)
    for i in range(10):                                                     # belt cleats
        box((0.03, W - 0.16, 0.006), (-L / 2 + 0.1 + i * 0.2, 0, top), "black", bevel=0.0)
    for x in (-L / 2 + 0.25, L / 2 - 0.25):                                 # legs with foot plates
        for s in (-1, 1):
            box((0.06, 0.06, top - 0.1), (x, s * (W / 2 - 0.02), 0.0), "steel_dark", bevel=0.006)
            box((0.14, 0.14, 0.015), (x, s * (W / 2 - 0.02), 0.0), "steel_dark", bevel=0.003)
        rod((x, -W / 2, 0.08), (x, W / 2, 0.08), 0.015, "steel_dark", verts=6)
    for i in range(4):                                                      # return rollers below
        cyl(0.03, W - 0.05, (-L / 2 + 0.25 + i * 0.5, 0, top - 0.12), "steel_light", axis="Y", verts=10, bevel=0.0)
    box((0.34, 0.06, 0.008), (-0.02, 0, top), "yellow", bevel=0.0)                 # flow arrow: flat shaft + chevron
    for s in (-1, 1):
        box((0.24, 0.06, 0.008), (0.25 - 0.085, s * 0.085, top), "yellow", bevel=0.0, rz=-s * math.pi / 4)


def foerderband_kurve():
    """Curved belt (idea from the outside kit's band_kurve, built in our style):
    goods come in on the -y edge and leave on the +x edge (quarter circle
    round the cell corner (+C/2, -C/2)). The game mirrors it for the other side."""
    W = 1.24
    top = 0.28
    cx, cy = C / 2, -C / 2
    n = 16
    t0, t1 = math.pi, math.pi / 2

    def at(r, t):
        return (cx + r * math.cos(t), cy + r * math.sin(t))

    for i in range(n):
        a = t0 + (t1 - t0) * (i + 0.5) / n
        dt = abs(t1 - t0) / n
        tang = a - math.pi / 2                      # direction of travel (angle decreasing)
        for r, w, h, z, mat, bev in ((C / 2, W - 0.07, 0.035, top - 0.035, "rubber", 0.0),):
            x, y = at(r, a)
            box(((C / 2 + W / 2) * dt * 1.08, w, h), (x, y, z), mat, bevel=bev, rz=tang)
        for s in (-1, 1):                            # side frames and guide rails
            r = C / 2 + s * W / 2
            x, y = at(r, a)
            box((r * dt * 1.1 + 0.01, 0.07, 0.14), (x, y, top - 0.1), "steel", bevel=0.0, rz=tang)
            r2 = C / 2 + s * (W / 2 - 0.02)
            x, y = at(r2, a)
            box((r2 * dt * 1.1 + 0.01, 0.02, 0.06), (x, y, top + 0.02), "yellow", bevel=0.0, rz=tang)
        if i % 2 == 1:                               # cleats
            x, y = at(C / 2, a)
            box((0.03, W - 0.16, 0.006), (x, y, top), "black", bevel=0.0, rz=tang)
    for a in (t0 + (t1 - t0) * 0.2, t0 + (t1 - t0) * 0.8):   # legs with foot plates
        for s in (-1, 1):
            x, y = at(C / 2 + s * (W / 2 - 0.02), a)
            box((0.06, 0.06, top - 0.1), (x, y, 0.0), "steel_dark", bevel=0.006)
            box((0.14, 0.14, 0.015), (x, y, 0.0), "steel_dark", bevel=0.003)
        rod((*at(C / 2 - W / 2, a), 0.08), (*at(C / 2 + W / 2, a), 0.08), 0.015, "steel_dark", verts=6)
    a = t0 + (t1 - t0) * 0.62                        # flow arrow along the curve
    x, y = at(C / 2, a)
    tang = a - math.pi / 2
    box((0.34, 0.06, 0.008), (x, y, top), "yellow", bevel=0.0, rz=tang)
    for s in (-1, 1):
        hx = x + math.cos(tang) * 0.17 - math.cos(tang) * 0.085 - s * math.sin(tang) * 0.085
        hy = y + math.sin(tang) * 0.17 - math.sin(tang) * 0.085 + s * math.cos(tang) * 0.085
        box((0.24, 0.06, 0.008), (hx, hy, top), "yellow", bevel=0.0, rz=tang - s * math.pi / 4)


def bandkreuzung():
    top = 0.28
    W = 1.24
    box((1.9, 1.9, top - 0.06), (0, 0, 0), "steel_dark", bevel=0.03)
    for ax in (0, 1):
        size = (C, W - 0.12, 0.03) if ax == 0 else (W - 0.12, C, 0.03)
        box(size, (0, 0, top - 0.06 + 0.002 * ax), "rubber", bevel=0.008)
    cyl(0.5, 0.04, (0, 0, top - 0.03), "steel_light", verts=32, bevel=0.01)       # transfer plate
    for i in range(8):
        a = i * math.pi / 4
        cyl(0.04, 0.012, (math.cos(a) * 0.35, math.sin(a) * 0.35, top + 0.01), "steel_dark", verts=10, bevel=0.0)
    cyl(0.1, 0.02, (0, 0, top + 0.01), "yellow", verts=16, bevel=0.0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.3, 0.3, 0.1), (sx * 0.8, sy * 0.8, top - 0.06), "yellow", bevel=0.02)
            box((0.06, 0.3, 0.012), (sx * 0.8, sy * 0.8, top + 0.04), "black", bevel=0.0, rz=math.pi / 4)
    stack_light((0.8, 0.8, top + 0.04))


def rohrleitung():
    """Gallery piece for the pipe: the game draws pipes itself (they change with neighbours and fluid colour)."""
    z = 1.15
    pipe([(-C / 2, 0, z), (C / 2, 0, z)], 0.26, "steel_light")
    box((0.16, 0.16, z - 0.3), (0, 0, 0), "steel_dark", bevel=0.01)
    box((0.5, 0.12, 0.12), (0, 0, z - 0.38), "steel_dark", bevel=0.01)
    torus(0.28, 0.03, (0, 0, z), "steel_dark", axis="X", segs=20)
    box((0.3, 0.3, 0.02), (0, 0, 0), "steel_dark", bevel=0.004)


# ---------------------------------------------------------------- converters (1 cell)
def _converter_base(color):
    box((1.9, 1.9, 0.14), (0, 0, 0), "steel_dark", bevel=0.03)
    hazard_edge(1.82, 1.82, 0.14, width=0.08)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.12, 0.12, 1.9), (sx * 0.84, sy * 0.84, 0.14), color, bevel=0.015)
    for sy in (-1, 1):
        box((1.8, 0.12, 0.16), (0, sy * 0.84, 1.88), color, bevel=0.02)
    for sx in (-1, 1):
        box((0.12, 1.6, 0.16), (sx * 0.84, 0, 1.88), color, bevel=0.02)


def palettierer():
    _converter_base("yellow")
    roller_conveyor(1.6, (0, 0, 0.14), width=0.9, h=0.3, color="steel")
    top = pallet((0, 0, 0.44))
    crates((0, 0, top), nx=2, ny=2, nz=2, size=(0.55, 0.38, 0.25))
    box((1.6, 0.2, 0.2), (0, 0, 1.68), "steel", bevel=0.02)               # lift beam
    box((0.3, 0.3, 0.3), (0.2, 0, 1.38), "steel_dark", bevel=0.03)
    box((0.6, 0.5, 0.05), (0.2, 0, 1.33), "black", bevel=0.01)
    box((0.3, 0.6, 0.6), (-0.6, -0.6, 0.14), "offwhite", bevel=0.03)      # stretch wrapper column
    spool((-0.6, -0.6, 0.74), r=0.1, w=0.2, color="glass_light", axis="Z")
    stack_light((0.84, -0.84, 2.04))


def entpacker():
    _converter_base("blue")
    roller_conveyor(1.6, (0, 0, 0.14), width=0.9, h=0.3, color="steel")
    top = pallet((-0.2, 0, 0.44))
    crates((-0.2, 0, top), nx=1, ny=2, nz=1, size=(0.55, 0.38, 0.25))
    robot_arm((0.55, -0.55, 0.14), yaw=math.radians(135), reach=0.9, color="blue_light", gripper="suction")
    box((0.6, 0.5, 0.35), (0.5, 0.45, 0.14), "steel", bevel=0.03)
    stack_light((-0.84, 0.84, 2.04))


def fluessig_palettierer():
    _converter_base("orange")
    roller_conveyor(1.6, (0, 0, 0.14), width=0.9, h=0.3, color="steel")
    top = pallet((0, 0, 0.44))
    box((1.0, 0.8, 0.85), (0, 0, top), "white", bevel=0.05)                # IBC container
    for k in range(3):
        box((1.04, 0.84, 0.03), (0, 0, top + 0.1 + k * 0.3), "steel_light", bevel=0.005)
    cyl(0.1, 0.06, (0, 0, top + 0.85), "black", verts=14)
    pipe([(-0.84, 0.6, 1.5), (0, 0.6, 1.5), (0, 0.0, 1.6)], 0.06, "steel_light", flanges=False)
    cyl(0.08, 0.2, (0, 0, 1.55), "steel_dark", verts=12)
    valve((-0.5, 0.6, 1.5), "X", "red", r=0.06)
    stack_light((0.84, -0.84, 2.04))


def fluessig_entpacker():
    _converter_base("teal")
    roller_conveyor(1.6, (0, 0, 0.14), width=0.9, h=0.3, color="steel")
    top = pallet((0, 0, 0.44))
    box((1.0, 0.8, 0.85), (0, 0, top), "white", bevel=0.05)
    for k in range(3):
        box((1.04, 0.84, 0.03), (0, 0, top + 0.1 + k * 0.3), "steel_light", bevel=0.005)
    pipe([(0.45, 0, top + 0.15), (0.75, 0, top + 0.15), (0.75, 0.6, 0.6), (0.84, 0.84, 0.6)], 0.06, "steel_light", flanges=False)
    cyl(0.25, 0.6, (-0.6, -0.6, 0.14), "blue", verts=18)                   # pump
    motor((-0.6, -0.6, 0.95), axis="X", r=0.1, length=0.25, color="blue")
    stack_light((-0.84, 0.84, 2.04))


# ---------------------------------------------------------------- warehouse
def staplerweg():
    """Floor tile of a forklift lane (the game adds the yellow lines toward neighbours)."""
    box((1.96, 1.96, 0.035), (0, 0, 0), "graphite", bevel=0.01)
    for i in range(6):
        for j in range(6):
            box((0.12, 0.12, 0.004), (-0.8 + i * 0.32, -0.8 + j * 0.32, 0.035), "steel_dark", bevel=0.0, rz=math.pi / 4)
    for s in (-1, 1):
        box((1.96, 0.05, 0.006), (0, s * 0.93, 0.035), "white", bevel=0.0)


def palettenregal():
    """1 x 3 cells (2 x 6 m) pallet rack, three levels, pallets visible."""
    w, d = 1.9, 5.9
    for sx in (-1, 1):
        for i in range(4):
            y = -d / 2 + 0.05 + i * (d - 0.1) / 3
            box((0.1, 0.08, 2.75), (sx * (w / 2 - 0.05), y, 0), "blue", bevel=0.01)
            box((0.22, 0.2, 0.012), (sx * (w / 2 - 0.05), y, 0), "steel_dark", bevel=0.002)
            if i in (0, 3):
                box((0.12, 0.25, 0.25), (sx * (w / 2 - 0.05), y, 0), "yellow", bevel=0.02)       # column guards
    for i in range(4):                                                     # frame bracing (short side)
        y = -d / 2 + 0.05 + i * (d - 0.1) / 3
        for k in range(3):
            beam((-w / 2 + 0.08, y, 0.3 + k * 0.75), (w / 2 - 0.08, y, 0.68 + k * 0.75), 0.035, "blue_dark")
        for k in range(4):
            box((w - 0.16, 0.04, 0.04), (0, y, 0.3 + k * 0.75), "blue_dark", bevel=0.004)
    for h in (0.12, 1.32):                                                 # orange beams (two pallet levels)
        for sx in (-1, 1):
            box((0.06, d - 0.1, 0.13), (sx * (w / 2 - 0.05), 0, h), "orange", bevel=0.01)
        for i in range(6):
            box((w - 0.1, 0.04, 0.03), (0, -d / 2 + 0.6 + i * (d - 1.2) / 5, h + 0.1), "steel", bevel=0.003)
    for sx in (-1, 1):
        box((0.06, d - 0.1, 0.1), (sx * (w / 2 - 0.05), 0, 2.62), "blue_dark", bevel=0.008)
    sign((0, -d / 2 + 0.015, 2.3), w=0.8, h=0.3, color="blue", facing="-Y")


def gabelstapler():
    # forks point to -Y; body in orange, overhead guard, mast, LED lights
    box((1.1, 1.55, 0.5), (0, 0.15, 0.14), "orange", bevel=0.1)                 # chassis
    box((1.08, 0.45, 0.62), (0, 0.84, 0.2), "graphite", bevel=0.12)            # counterweight
    for sx in (-1, 1):
        box((0.04, 0.08, 0.06), (sx * 0.4, 1.08, 0.6), "lamp_red", bevel=0.01)
    box((0.95, 0.9, 0.06), (0, 0.1, 0.64), "black", bevel=0.02)                # floor plate
    box((0.55, 0.5, 0.12), (0, 0.28, 0.7), "rubber", bevel=0.04)               # seat
    box((0.5, 0.12, 0.5), (0, 0.5, 0.82), "rubber", bevel=0.05)
    box((0.08, 0.25, 0.4), (0, -0.25, 0.7), "graphite", bevel=0.03, rx=0.4)   # steering column
    torus(0.16, 0.025, (0, -0.3, 1.1), "rubber", segs=20)
    box((0.3, 0.12, 0.2), (0, -0.45, 0.66), "graphite", bevel=0.03)            # dash
    box((0.2, 0.02, 0.1), (0, -0.51, 0.76), "screen", bevel=0.0)
    for sx in (-1, 1):                                                          # overhead guard
        box((0.07, 0.07, 1.45), (sx * 0.5, -0.3, 0.64), "graphite", bevel=0.01)
        beam((sx * 0.5, 0.75, 0.82), (sx * 0.5, 0.6, 2.1), 0.07, "graphite")
    box((1.08, 1.0, 0.05), (0, 0.15, 2.08), "graphite", bevel=0.015)
    for i in range(5):
        box((0.04, 0.95, 0.04), (-0.4 + i * 0.2, 0.15, 2.04), "graphite", bevel=0.005)
    cyl(0.06, 0.06, (0.4, 0.55, 2.13), "lamp_amber", verts=14)                 # beacon
    for sx in (-1, 1):                                                          # mast
        box((0.1, 0.12, 2.4), (sx * 0.33, -0.78, 0.08), "steel_dark", bevel=0.015)
        box((0.07, 0.1, 2.3), (sx * 0.25, -0.8, 0.15), "steel", bevel=0.01)
        cyl(0.05, 1.2, (sx * 0.15, -0.72, 0.2), "steel_light", verts=12)        # lift cylinders
        box((0.06, 0.05, 0.05), (sx * 0.42, -0.62, 0.62), "white", bevel=0.01)  # head lamps
    for z in (0.3, 2.35):
        box((0.78, 0.1, 0.1), (0, -0.78, z), "steel_dark", bevel=0.01)
    rod((0, -0.82, 0.4), (0, -0.82, 2.3), 0.012, "black", verts=6)              # chain
    box((0.85, 0.07, 0.55), (0, -0.88, 0.14), "steel", bevel=0.015)             # carriage
    for i in range(5):
        box((0.85, 0.075, 0.025), (0, -0.88, 0.2 + i * 0.1), "steel_dark", bevel=0.0)
    for sx in (-1, 1):                                                          # forks
        box((0.12, 0.08, 0.45), (sx * 0.25, -0.9, 0.08), "steel_light", bevel=0.01)
        box((0.12, 1.05, 0.05), (sx * 0.25, -1.4, 0.08), "steel_light", bevel=0.01)
    for sx in (-1, 1):                                                          # wheels
        for wy, r in ((-0.45, 0.27), (0.78, 0.22)):
            cyl(r, 0.2, (sx * 0.5, wy, r), "rubber", axis="X", verts=20, bevel=0.03)
            cyl(r * 0.55, 0.21, (sx * 0.5, wy, r), "steel_light", axis="X", verts=16, bevel=0.0)
        box((0.24, 0.6, 0.05), (sx * 0.5, -0.45, 0.58), "graphite", bevel=0.01)  # fenders


# ---------------------------------------------------------------- floor links (1 cell, ~3 m)
def vertikalband():
    H = 3.0
    box((1.3, 1.3, 0.12), (0, 0, 0), "steel_dark", bevel=0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.1, 0.1, H), (sx * 0.55, sy * 0.55, 0.12), "blue", bevel=0.012)
    for k in range(5):
        z = 0.4 + k * 0.6
        for sy in (-1, 1):
            box((1.2, 0.06, 0.06), (0, sy * 0.55, z), "blue_dark", bevel=0.006)
        box((0.8, 0.8, 0.03), (0.05, 0, z + 0.05), "steel_light", bevel=0.005, rz=0.0)   # carrier shelves
    for sy in (-1, 1):
        box((0.04, 0.04, H), (0.4, sy * 0.3, 0.12), "black", bevel=0.0)                 # chains
    box((1.2, 1.2, 0.2), (0, 0, H + 0.12), "blue", bevel=0.03)
    motor((-0.2, 0.0, H + 0.5), axis="Y", r=0.12, length=0.3, color="blue_dark")
    roller_conveyor(0.6, (0.8, 0, 0.0), width=0.8, h=0.3, color="steel")
    for sy in (-1, 1):
        box((1.15, 0.02, H - 0.4), (-0.02, sy * 0.58, 0.3), "glass_light", bevel=0.0)  # guard panels
    stack_light((-0.55, -0.55, H + 0.32))


def lastenaufzug():
    H = 3.0
    box((1.9, 1.9, 0.12), (0, 0, 0), "steel_dark", bevel=0.02)
    hazard_edge(1.82, 1.82, 0.12, width=0.08)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.14, 0.14, H + 0.3), (sx * 0.85, sy * 0.85, 0.12), "yellow", bevel=0.015)
    for sx in (-1, 1):
        box((0.12, 1.84, 0.14), (sx * 0.85, 0, H + 0.3), "yellow", bevel=0.015)
    for sy in (-1, 1):
        box((1.84, 0.12, 0.14), (0, sy * 0.85, H + 0.3), "yellow", bevel=0.015)
    for sy in (-1, 1):                                                                   # cage mesh at the sides
        box((1.56, 0.02, 0.3), (0, sy * 0.86, 0.12), "steel", bevel=0.0)
        for k in range(13):
            box((0.015, 0.015, H - 0.4), (-0.72 + k * 0.12, sy * 0.86, 0.42), "steel_light", bevel=0.0)
        for k in range(4):
            box((1.56, 0.04, 0.04), (0, sy * 0.86, 0.6 + k * 0.7), "yellow", bevel=0.005)
    box((1.58, 1.58, 0.12), (0, 0, 1.0), "steel", bevel=0.02)                            # platform, runs in the posts
    hazard_edge(1.44, 1.44, 1.12, width=0.06)
    for sy in (-1, 1):
        rod((-0.75, sy * 0.7, 1.12), (-0.75, sy * 0.7, 2.1), 0.02, "yellow", verts=6)
    rod((-0.75, -0.7, 2.1), (-0.75, 0.7, 2.1), 0.02, "yellow", verts=6)
    top = pallet((0.1, 0, 1.12))
    crates((0.1, 0, top), nx=2, ny=2, nz=1, size=(0.55, 0.38, 0.28))
    box((1.84, 0.14, 0.14), (0, 0, H + 0.3), "yellow", bevel=0.015)                     # drive beam
    box((0.6, 0.5, 0.4), (-0.4, 0, H + 0.43), "steel_dark", bevel=0.03)
    motor((0.2, 0, H + 0.62), axis="X", r=0.14, length=0.35, color="blue")
    stack_light((0.85, -0.85, H + 0.44))


def steigleitung():
    H = 3.2
    box((1.0, 1.0, 0.12), (0, 0, 0), "steel_dark", bevel=0.02)
    pipe([(0, 0, 0.12), (0, 0, H)], 0.26, "steel_light")
    for k in range(3):
        flange((0, 0, 0.6 + k * 0.9), 0.26, "Z")
        box((0.7, 0.08, 0.08), (0.2, 0, 0.5 + k * 0.9), "steel_dark", bevel=0.008)
    box((0.1, 0.1, H), (0.55, 0, 0.12), "steel_dark", bevel=0.01)
    cyl(0.06, 0.5, (0, -0.26, 1.2), "steel_dark", axis="Y", verts=12)                   # side valve
    torus(0.14, 0.02, (0, -0.52, 1.2), "red", axis="Y", segs=16)
    rod((-0.14, -0.52, 1.2), (0.14, -0.52, 1.2), 0.015, "red", verts=6)                 # wheel spokes
    rod((0, -0.52, 1.06), (0, -0.52, 1.34), 0.015, "red", verts=6)
    gauge((0.27, 0, 1.6), "X")
    cyl(0.27, 0.12, (0, 0, 2.6), "teal", verts=24, bevel=0.0)                           # fluid colour band


# ---------------------------------------------------------------- docks
def _dock(accent, inbound):
    """Truck dock (one cell): concrete apron, gate frame with roll-up door, bumpers, guide lines."""
    box((1.96, 1.96, 0.18), (0, 0, 0), "concrete", bevel=0.03)
    box((1.9, 0.06, 0.006), (0, 0.6, 0.18), "yellow", bevel=0.0)
    box((1.9, 0.06, 0.006), (0, -0.6, 0.18), "yellow", bevel=0.0)
    # gate frame on the outside edge (+X)
    gx = 0.86
    for sy in (-1, 1):
        box((0.22, 0.2, 2.5), (gx, sy * 0.85, 0.18), "offwhite", bevel=0.02)
        box((0.12, 0.25, 0.4), (gx + 0.12, sy * 0.72, 0.3), "rubber", bevel=0.04)     # bumpers on the posts
    box((0.26, 1.9, 0.35), (gx, 0, 2.5), "offwhite", bevel=0.03)
    box((0.08, 1.46, 0.5), (gx - 0.02, 0, 2.15), accent, bevel=0.02)                   # rolled door
    for k in range(4):
        box((0.04, 1.46, 0.02), (gx - 0.06, 0, 2.18 + k * 0.1), "steel_light", bevel=0.0)
    box((0.8, 1.4, 0.04), (gx - 0.5, 0, 0.18), "steel", bevel=0.01)                    # dock leveller
    for i in range(6):
        box((0.6, 0.03, 0.01), (gx - 0.5, -0.55 + i * 0.22, 0.22), "steel_dark", bevel=0.0)
    for sy in (-1, 1):
        cyl(0.08, 0.05, (gx - 0.12, sy * 0.85, 2.25), "lamp_green" if inbound else "lamp_amber", axis="X", verts=14)
    # pallet and crates waiting on the inside
    top = pallet((-0.45, 0, 0.18))
    crates((-0.45, 0, top), nx=2, ny=2, nz=1 if inbound else 2, size=(0.55, 0.38, 0.28),
           color="cardboard" if inbound else "beige")
    box((0.06, 1.0, 0.5), (-0.95, 0, 0.18), accent, bevel=0.02)                         # colour panel inside
    sign((gx - 0.14, 0, 2.86), w=0.9, h=0.28, color=accent, facing="-X")


def dock_eingang():
    _dock("orange", True)


def dock_ausgang():
    _dock("teal", False)


def _train_dock(accent, inbound):
    """Train dock (4 x 1 cells): platform, track on the outside long side (+Y), canopy, buffer stops."""
    L, D = 4 * C - 0.04, C - 0.04
    box((L, D * 0.55, 0.9), (0, -D * 0.22, 0), "concrete", bevel=0.04)                  # platform
    box((L, 0.12, 0.012), (0, -D * 0.22 + D * 0.275 - 0.08, 0.9), "yellow", bevel=0.0)
    box((L, D * 0.45, 0.05), (0, D * 0.27, 0), "graphite", bevel=0.01)                  # track bed
    for i in range(int(L / 0.6)):
        box((0.18, D * 0.42, 0.06), (-L / 2 + 0.3 + i * 0.6, D * 0.27, 0.05), "wood", bevel=0.01)
    for sy in (-1, 1):
        box((L, 0.06, 0.08), (0, D * 0.27 + sy * 0.28, 0.11), "steel_light", bevel=0.01)
    # the train itself is a separate model (fahrzeuge/zug_*) that the game puts on this track
    for sx in (-1, 1):                                                                 # buffer stops
        box((0.12, D * 0.42, 0.35), (sx * (L / 2 - 0.08), D * 0.27, 0.05), "red", bevel=0.02)
    # canopy
    for i in range(4):
        x = -L / 2 + 0.6 + i * (L - 1.2) / 3
        box((0.12, 0.12, 2.4), (x, -D * 0.4, 0.9), "steel_dark", bevel=0.01)
        beam((x, -D * 0.4, 3.2), (x, D * 0.02, 3.35), 0.1, "steel_dark")
    box((L, D * 0.5, 0.06), (0, -D * 0.2, 3.24), accent, bevel=0.02, rx=-0.12)    # over the platform only, the train stays visible
    for i in range(3):                                                                 # platform goods
        top = pallet((-L / 2 + 1.0 + i * 1.5, -D * 0.25, 0.9))
        crates((-L / 2 + 1.0 + i * 1.5, -D * 0.25, top), nx=2, ny=1, nz=1, size=(0.55, 0.38, 0.28))
    sign((L / 2 - 0.6, -D * 0.4 - 0.075, 2.6), w=0.9, h=0.3, color=accent, facing="-Y")


def dock_zug_eingang():
    _train_dock("orange", True)


def dock_zug_ausgang():
    _train_dock("teal", False)


def palette():
    """Euro pallet (1.2 x 0.8 m, long side along X) as drawn under every pallet load."""
    import kit
    kit.SEG = 1   # drawn many times: fewer bevel segments
    pallet((0, 0, 0))


LOGISTICS = {
    "logistik/palette": palette,
    "logistik/foerderband": foerderband,
    "logistik/foerderband_kurve": foerderband_kurve,
    "logistik/bandkreuzung": bandkreuzung,
    "logistik/rohrleitung": rohrleitung,
    "logistik/palettierer": palettierer,
    "logistik/entpacker": entpacker,
    "logistik/fluessig_palettierer": fluessig_palettierer,
    "logistik/fluessig_entpacker": fluessig_entpacker,
    "lager/staplerweg": staplerweg,
    "lager/palettenregal": palettenregal,
    "lager/gabelstapler": gabelstapler,
    "stockwerke/vertikalband": vertikalband,
    "stockwerke/lastenaufzug": lastenaufzug,
    "stockwerke/steigleitung": steigleitung,
    "docks/dock_eingang": dock_eingang,
    "docks/dock_ausgang": dock_ausgang,
    "docks/dock_zug_eingang": dock_zug_eingang,
    "docks/dock_zug_ausgang": dock_zug_ausgang,
}
