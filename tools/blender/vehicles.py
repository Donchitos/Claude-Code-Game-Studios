"""Vehicles at the docks, in the same toy scale as the dock models.

Conventions:
- Road vehicles: rear at x = 0, front toward +X, centred on y = 0, wheels on z = 0.
  The game parks them outside a truck dock with their rear at the plot edge.
- Trains: authored in the train dock's own frame (4 x 1 cells, track centre at
  y = TRACK_Y, rail top at z = RAIL_Z, locomotive at +X), so the game places a
  train exactly like the dock model it stands on.
"""

import math

from kit import *  # noqa: F401,F403

C = 2.0
TRACK_Y = (C - 0.04) * 0.27   # matches logistics._train_dock
RAIL_Z = 0.19


def wheel(pos, r=0.26, w=0.2, hub="steel_light"):
    x, y, z = pos
    cyl(r, w, (x, y, r), "rubber", axis="Y", verts=18, bevel=0.03)
    cyl(r * 0.55, w + 0.01, (x, y, r), hub, axis="Y", verts=14, bevel=0.0)
    cyl(r * 0.2, w + 0.03, (x, y, r), "steel_dark", axis="Y", verts=8, bevel=0.0)
    for k in range(6):                                                                  # wheel nuts
        a = k * math.pi / 3
        cyl(r * 0.06, w + 0.022, (x + math.cos(a) * r * 0.36, y, r + math.sin(a) * r * 0.36), "steel_dark", axis="Y", verts=6, bevel=0.0)


def _cab(x0, length, w=1.3, z0=0.45, h=1.45, color="blue", sleeper=True):
    """Truck cab between x0 and x0 + length, windscreen on +X."""
    x1 = x0 + length
    cx = (x0 + x1) / 2
    box((length, w, h), (cx, 0, z0), color, bevel=0.08)
    box((0.04, w * 0.84, h * 0.34), (x1 - 0.005, 0, z0 + h * 0.52), "glass", bevel=0.02)       # windscreen
    for sy in (-1, 1):
        box((length * 0.42, 0.02, h * 0.3), (x1 - length * 0.3, sy * (w / 2 + 0.004), z0 + h * 0.55), "glass", bevel=0.01)
        box((length * 0.36, 0.02, h * 0.5), (x1 - length * 0.32, sy * (w / 2 + 0.004), z0 + 0.05), color, bevel=0.0)
        box((0.04, 0.06, 0.32), (x1 - 0.05, sy * (w / 2 + 0.12), z0 + h * 0.55), "black", bevel=0.01)   # mirrors
        box((0.12, 0.17, 0.03), (x1 - 0.08, sy * (w / 2 + 0.07), z0 + h * 0.55 + 0.26), "black", bevel=0.0)    # mirror arm
        box((0.22, 0.12, 0.08), (x1 - length * 0.55, sy * (w / 2 - 0.02), z0 - 0.12), "steel_dark", bevel=0.01)   # step
        box((0.05, 0.16, 0.1), (x1 + 0.0, sy * (w / 2 - 0.16), z0 + 0.12), "lamp_white", bevel=0.01)          # headlight
    for sy in (-1, 1):
        box((0.012, w * 0.3, 0.015), (x1 + 0.016, sy * w * 0.18, z0 + h * 0.52 + 0.03), "black", bevel=0.0, rx=sy * 0.35)  # wipers
        box((0.06, 0.02, 0.025), (x1 - length * 0.5, sy * (w / 2 + 0.008), z0 + h * 0.47), "steel_light", bevel=0.0)   # door handle
    box((0.1, w * 0.9, 0.03), (x1 + 0.02, 0, z0 + h * 0.86 + 0.005), "black", bevel=0.0)       # sun visor
    box((0.03, w * 0.5, h * 0.26), (x1 + 0.005, 0, z0 + 0.06), "graphite", bevel=0.005)         # grille
    for i in range(4):
        box((0.035, w * 0.5, 0.012), (x1 + 0.006, 0, z0 + 0.09 + i * 0.07), "steel_light", bevel=0.0)
    box((0.12, w + 0.04, 0.16), (x1 + 0.02, 0, z0 - 0.12), "graphite", bevel=0.03)              # bumper
    if sleeper:
        box((length * 0.7, w * 0.94, 0.3), (cx - length * 0.12, 0, z0 + h), color, bevel=0.1)    # roof spoiler
    for i in range(4):
        box((0.06, 0.08, 0.03), (x1 - 0.1, -0.3 + i * 0.2, z0 + h - 0.01), "lamp_amber", bevel=0.0)


def sattelzug(color="white", accent="blue", cab="blue"):
    """Tractor with a box trailer; rear doors at x = 0."""
    T = 3.0           # trailer length
    box((T, 0.9, 0.12), (T / 2 + 0.05, 0, 0.42), "graphite", bevel=0.01)                     # trailer chassis
    box((T, 1.32, 1.5), (T / 2 + 0.05, 0, 0.54), color, bevel=0.04)                          # box body
    for i in range(11):                                                                     # side ribs
        for sy in (-1, 1):
            box((0.03, 0.02, 1.46), (0.15 + i * 0.28, sy * 0.665, 0.56), "steel_light", bevel=0.0)
    for sy in (-1, 1):
        box((T * 0.8, 0.01, 0.16), (T / 2 + 0.25, sy * 0.676, 1.6), accent, bevel=0.0)
        box((T * 0.8, 0.01, 0.05), (T / 2 + 0.25, sy * 0.676, 1.4), accent, bevel=0.0)
    # rear doors
    box((0.02, 1.3, 1.46), (0.04, 0, 0.56), "offwhite", bevel=0.0)
    box((0.025, 0.012, 1.44), (0.035, 0, 0.57), "steel_dark", bevel=0.0)
    for sy in (-0.35, -0.12, 0.12, 0.35):
        cyl(0.012, 1.4, (0.025, sy, 0.58), "steel_light", verts=6, bevel=0.0)
    for sy in (-1, 1):
        box((0.03, 0.1, 0.06), (0.03, sy * 0.55, 0.62), "lamp_red", bevel=0.005)
    box((0.06, 1.1, 0.08), (0.06, 0, 0.26), "steel_dark", bevel=0.01)                          # underride bar
    for sy in (-1, 1):
        box((0.05, 0.05, 0.2), (0.1, sy * 0.4, 0.3), "steel_dark", bevel=0.0)
    for x in (0.55, 0.98, 1.41):                                                            # trailer axles
        for sy in (-1, 1):
            wheel((x, sy * 0.5, 0), r=0.24, w=0.22)
        box((0.5, 0.04, 0.3), (x, -0.62, 0.3), "graphite", bevel=0.0) if x == 0.98 else None
    for sy in (-1, 1):
        box((1.1, 0.04, 0.25), (0.98, sy * 0.63, 0.27), "graphite", bevel=0.01)                  # mudguards
        box((0.03, 0.4, 0.5), (2.55, sy * 0.55, 0.04), "steel_dark", bevel=0.0)                  # landing legs
    # tractor
    box((1.7, 0.8, 0.16), (3.55, 0, 0.32), "graphite", bevel=0.01)
    _cab(3.2, 1.25, color=cab)
    for sy in (-1, 1):
        wheel((3.45, sy * 0.52, 0), r=0.27, w=0.24)
        wheel((4.12, sy * 0.52, 0), r=0.27, w=0.22)
        cyl(0.13, 0.45, (3.0, sy * 0.5, 0.42), "steel_light", axis="X", verts=12)            # tanks
    cyl(0.05, 1.0, (3.17, 0.55, 0.7), "steel_light", verts=10, bevel=0.0)                      # exhaust stack
    box((0.3, 1.0, 0.05), (3.05, 0, 0.47), "steel", bevel=0.005)                               # fifth wheel


def lieferwagen(color="white", accent="orange"):
    L = 2.4
    box((L - 0.1, 1.05, 1.0), (L / 2 - 0.05, 0, 0.32), color, bevel=0.1)
    box((0.9, 1.05, 0.7), (L - 0.45, 0, 0.3), color, bevel=0.18)
    box((0.03, 0.92, 0.26), (L - 0.085, 0, 1.0), "glass", bevel=0.01)
    for sy in (-1, 1):
        box((0.35, 0.02, 0.3), (L - 0.55, sy * 0.53, 0.88), "glass", bevel=0.01)
        box((L * 0.6, 0.01, 0.1), (L * 0.36, sy * 0.53, 0.65), accent, bevel=0.0)
        wheel((0.45, sy * 0.45, 0), r=0.2, w=0.16)
        wheel((L - 0.55, sy * 0.45, 0), r=0.2, w=0.16)
        box((0.04, 0.12, 0.1), (L - 0.02, sy * 0.36, 0.5), "lamp_white", bevel=0.01)
        box((0.03, 0.08, 0.18), (0.0, sy * 0.45, 0.7), "lamp_red", bevel=0.005)
    box((0.03, 0.012, 0.9), (0.005, 0, 0.36), "steel_dark", bevel=0.0)
    for sy in (-1, 1):
        box((0.012, 0.32, 0.014), (L - 0.064, sy * 0.2, 1.0), "black", bevel=0.0)                  # wipers
        box((0.06, 0.02, 0.025), (L - 0.72, sy * 0.533, 0.8), "steel_light", bevel=0.0)          # door handle
        box((0.03, 0.04, 0.025), (0.008, sy * 0.25, 0.86), "steel_light", bevel=0.0)             # rear door handle
        box((0.03, 0.12, 0.03), (L - 0.42, sy * 0.58, 0.88), "black", bevel=0.0)                 # mirror arm
        box((0.04, 0.05, 0.16), (L - 0.42, sy * 0.66, 0.82), "black", bevel=0.01)                # mirror
    for i in range(3):
        box((0.04, 0.9, 0.04), (0.4 + i * 0.6, 0, 1.31), "steel_light", bevel=0.0)               # roof rack bars
    for sy in (-1, 1):
        box((1.3, 0.03, 0.04), (1.0, sy * 0.43, 1.345), "steel_light", bevel=0.0)
    box((0.1, 1.08, 0.14), (L - 0.07, 0, 0.22), "graphite", bevel=0.03)
    box((0.1, 1.08, 0.14), (0.0, 0, 0.22), "graphite", bevel=0.03)


def kipper(color="yellow"):
    """Works dump truck (mine / quarry), big wheels, tipping body."""
    box((3.0, 1.0, 0.25), (1.6, 0, 0.55), "graphite", bevel=0.02)
    # body, tipped slightly
    box((2.0, 1.5, 0.8), (1.0, 0, 0.85), color, bevel=0.06, ry=-0.08)
    box((2.2, 1.6, 0.1), (1.0, 0, 1.6), color, bevel=0.03, ry=-0.08)
    box((0.6, 1.5, 0.1), (2.1, 0, 1.7), color, bevel=0.03)                                     # canopy over cab
    for i in range(4):
        for sy in (-1, 1):
            box((0.08, 0.04, 0.6), (0.3 + i * 0.5, sy * 0.76, 0.95), "steel_dark", bevel=0.0)
    # cab
    box((0.7, 0.75, 0.75), (2.55, -0.3, 0.8), color, bevel=0.05)
    box((0.04, 0.6, 0.35), (2.9, -0.3, 1.1), "glass", bevel=0.01)
    box((0.3, 0.02, 0.3), (2.6, -0.68, 1.1), "glass", bevel=0.0)
    box((0.6, 0.7, 0.5), (2.6, 0.35, 0.8), "graphite", bevel=0.04)                             # engine
    for i in range(5):
        box((0.02, 0.6, 0.03), (2.905, 0.35, 0.86 + i * 0.08), "steel_light", bevel=0.0)
    for sy in (-1, 1):
        wheel((0.6, sy * 0.62, 0), r=0.42, w=0.34, hub="yellow")
        wheel((2.5, sy * 0.62, 0), r=0.42, w=0.34, hub="yellow")
    stack_light((2.3, -0.3, 1.8))
    box((0.03, 0.1, 0.03), (2.75, -0.7, 1.32), "black", bevel=0.0)                              # mirror arm
    box((0.04, 0.05, 0.18), (2.75, -0.76, 1.2), "black", bevel=0.01)                            # mirror
    cyl(0.04, 0.55, (2.75, 0.62, 1.3), "graphite", verts=10)                                     # exhaust
    ladder((3.12, 0.55, 0.15), 0.6, facing="X", color="steel_dark")                           # on the front of the chassis


# ---------------------------------------------------------------- trains
def _bogie(x, y=TRACK_Y, z=RAIL_Z):
    box((0.7, 0.5, 0.1), (x, y, z + 0.16), "steel_dark", bevel=0.01)
    for k in (-0.2, 0.2):
        for sy in (-1, 1):
            cyl(0.13, 0.05, (x + k, y + sy * 0.28, z + 0.13), "steel_dark", axis="Y", verts=14, bevel=0.0)
            cyl(0.06, 0.06, (x + k, y + sy * 0.3, z + 0.13), "steel_light", axis="Y", verts=8, bevel=0.0)
    box((0.14, 0.62, 0.08), (x, y, z + 0.1), "graphite", bevel=0.005)
    cyl(0.16, 0.07, (x, y, z + 0.255), "steel", verts=16, bevel=0.005)                     # pivot bolster up to the deck
    for sy in (-1, 1):                                                                     # springs
        for k in (-0.1, 0.1):
            cyl(0.03, 0.06, (x + k, y + sy * 0.2, z + 0.2), "yellow", verts=8, bevel=0.0)


def _coupler(x, y=TRACK_Y, z=RAIL_Z):
    box((0.2, 0.08, 0.06), (x, y, z + 0.34), "steel_dark", bevel=0.005)


def lokomotive(x0, length=2.3, color="red", y=TRACK_Y, z=RAIL_Z):
    """Diesel-electric locomotive between x0 and x0 + length, front at +X."""
    cx = x0 + length / 2
    fz = z + 0.32
    box((length, 0.84, 0.1), (cx, y, fz), "graphite", bevel=0.01)
    box((length - 0.5, 0.78, 0.9), (cx - 0.05, y, fz + 0.1), "steel_light", bevel=0.05)            # long hood
    box((0.55, 0.86, 1.15), (x0 + length - 0.3, y, fz + 0.1), color, bevel=0.06)               # cab
    box((0.03, 0.66, 0.32), (x0 + length - 0.02, y, fz + 0.78), "glass", bevel=0.01)
    for sy in (-1, 1):
        box((0.3, 0.02, 0.26), (x0 + length - 0.32, y + sy * 0.434, fz + 0.8), "glass", bevel=0.0)
        box((length - 0.5, 0.012, 0.12), (cx - 0.05, y + sy * 0.396, fz + 0.15), color, bevel=0.0)
        box((0.05, 0.1, 0.06), (x0 + length + 0.0, y + sy * 0.28, fz + 0.24), "lamp_white", bevel=0.005)
    for i in range(6):
        for sy in (-1, 1):
            box((0.16, 0.012, 0.36), (x0 + 0.3 + i * 0.26, y + sy * 0.396, fz + 0.45), "steel", bevel=0.0)
    fan_unit((x0 + 0.5, y, fz + 1.0), size=0.36, color="steel")
    for sy in (-1, 1):                                                                           # walkway handrails
        for i in range(5):
            cyl(0.012, 0.3, (x0 + 0.24 + i * 0.36, y + sy * 0.34, fz + 1.0), "yellow", verts=6)
        box((1.5, 0.024, 0.024), (x0 + 0.96, y + sy * 0.34, fz + 1.28), "yellow", bevel=0.0)
    cyl(0.03, 0.06, (x0 + length - 0.3, y, fz + 1.25), "steel_light", verts=8)                 # horn
    cyl(0.06, 0.2, (x0 + 1.15, y, fz + 1.0), "graphite", verts=10)
    box((0.12, 0.9, 0.2), (x0 + length + 0.02, y, fz - 0.06), "yellow", bevel=0.02)            # front plow
    box((0.12, 0.9, 0.2), (x0 - 0.02, y, fz - 0.06), "yellow", bevel=0.02)
    _bogie(x0 + 0.5, y, z)
    _bogie(x0 + length - 0.5, y, z)
    for sy in (-1, 1):
        box((0.7, 0.1, 0.26), (cx, y + sy * 0.38, z + 0.05), "graphite", bevel=0.01)           # fuel tank side


def _flat(x0, length, y=TRACK_Y, z=RAIL_Z):
    cx = x0 + length / 2
    box((length, 0.86, 0.12), (cx, y, z + 0.32), "steel_dark", bevel=0.01)
    for i in range(int(length / 0.4)):
        for sy in (-1, 1):
            box((0.04, 0.02, 0.14), (x0 + 0.2 + i * 0.4, y + sy * 0.43, z + 0.3), "graphite", bevel=0.0)
    _bogie(x0 + 0.45, y, z)
    _bogie(x0 + length - 0.45, y, z)
    _coupler(x0 - 0.05, y, z)
    _coupler(x0 + length + 0.05, y, z)
    return cx, z + 0.44


def container(pos, length=1.2, color="blue", w=0.8, h=0.85, rz=0.0):
    """Shipping container (toy scale) with corrugated sides and door bars on its -X end."""
    x, y, z = pos
    c, s = math.cos(rz), math.sin(rz)

    def at(lx, ly):
        return (x + lx * c - ly * s, y + lx * s + ly * c)

    box((length, w, h), pos, color, bevel=0.02, rz=rz)
    n = int(length / 0.08)
    for i in range(n):
        for sy in (-1, 1):
            px, py = at(-length / 2 + 0.04 + i * (length - 0.08) / max(1, n - 1), sy * (w / 2 + 0.002))
            box((0.03, 0.012, h - 0.08), (px, py, z + 0.04), color, bevel=0.0, rz=rz)
    for sy in (-0.25, -0.08, 0.08, 0.25):
        px, py = at(-length / 2 - 0.006, sy)
        cyl(0.01, h - 0.1, (px, py, z + 0.05), "steel_light", verts=6, bevel=0.0)
    for cxs in (-1, 1):
        for cys in (-1, 1):
            px, py = at(cxs * (length / 2 - 0.025), cys * (w / 2 - 0.025))
            box((0.05, 0.05, 0.05), (px, py, z + h - 0.045), "steel_dark", bevel=0.0, rz=rz)


def wagon_container(x0, length=2.55, colors=("blue", "orange")):
    cx, top = _flat(x0, length)
    container((cx - length / 4 + 0.02, TRACK_Y, top), length=length / 2 - 0.08, color=colors[0])
    container((cx + length / 4 - 0.02, TRACK_Y, top), length=length / 2 - 0.08, color=colors[1])


def wagon_kessel(x0, length=2.55, color="steel_light"):
    cx, top = _flat(x0, length)
    cyl(0.4, length - 0.3, (cx, TRACK_Y, top + 0.42), color, axis="X", verts=22, bevel=0.02)
    for e in (-1, 1):
        dome(0.4, (cx + e * (length - 0.3) / 2, TRACK_Y, top + 0.42), color, segs=20, squash=0.35)
        import bpy
        bpy.context.active_object.rotation_euler = (0, e * math.pi / 2, 0)
    cyl(0.12, 0.1, (cx, TRACK_Y, top + 0.8), color, verts=14)
    cyl(0.13, 0.03, (cx, TRACK_Y, top + 0.9), "steel_dark", verts=14)
    for e in (-1, 1):
        box((0.06, 0.5, 0.3), (cx + e * (length / 2 - 0.4), TRACK_Y, top), "steel_dark", bevel=0.005)
    box((length - 0.4, 0.04, 0.02), (cx, TRACK_Y - 0.41, top + 0.4), "orange", bevel=0.0)
    railing([(cx - 0.3, TRACK_Y - 0.2, 0), (cx + 0.3, TRACK_Y - 0.2, 0)], top + 0.83, h=0.3, color="yellow", post_every=0.3)


def wagon_schuettgut(x0, length=2.55, color="#5a6470", load="#3a3634"):
    cx = x0 + length / 2
    z = RAIL_Z
    box((length - 0.1, 0.9, 0.75), (cx, TRACK_Y, z + 0.42), color, bevel=0.04)
    for i in range(6):
        for sy in (-1, 1):
            box((0.05, 0.02, 0.7), (x0 + 0.25 + i * (length - 0.5) / 5, TRACK_Y + sy * 0.455, z + 0.44), "steel_dark", bevel=0.0)
    box((length - 0.2, 0.8, 0.08), (cx, TRACK_Y, z + 1.05), load, bevel=0.03)
    for i in range(5):
        rock_like = (cx - length * 0.35 + i * length * 0.17, TRACK_Y + (0.12 if i % 2 else -0.12), z + 1.1)
        dome(0.14, rock_like, load, segs=8, squash=0.6)
    for k in range(3):
        cone(0.18, 0.05, 0.2, (x0 + 0.6 + k * 0.65, TRACK_Y, z + 0.22), color, verts=4, flip=True)
    _bogie(x0 + 0.45)
    _bogie(x0 + length - 0.45)
    _coupler(x0)
    _coupler(x0 + length)


def _train(wagon):
    L = 4 * C - 0.04
    x = -L / 2 + 0.05
    wagon(x)
    wagon(x + 2.65)
    lokomotive(x + 5.3, length=2.45)


def zug_container():
    def w(x0, _c=[0]):
        cols = (("blue", "orange"), ("red", "teal"))[_c[0] % 2]
        _c[0] += 1
        wagon_container(x0, colors=cols)
    _train(w)


def zug_kessel():
    _train(lambda x0: wagon_kessel(x0))


def zug_schuettgut():
    _train(lambda x0: wagon_schuettgut(x0))


VEHICLES = {
    "fahrzeuge/sattelzug": sattelzug,
    "fahrzeuge/lieferwagen": lieferwagen,
    "fahrzeuge/kipper": kipper,
    "fahrzeuge/zug_container": zug_container,
    "fahrzeuge/zug_kessel": zug_kessel,
    "fahrzeuge/zug_schuettgut": zug_schuettgut,
}
