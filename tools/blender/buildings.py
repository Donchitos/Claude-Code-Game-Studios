"""Factory hall parts and decoration (concept: "Deko-Elemente", "sichtbare
Dachträger-Konstruktion, hängende Beleuchtung", cosmetic office floor).

Hall parts are modular so the game can wrap any plot size and floor count:
- gebaeude/wand, wand_tor, wand_fenster: one 2 m wall bay, along X (x -1..1),
  inner face at y = 0, outside toward +Y, one floor high (6 m).
- gebaeude/stuetze: steel column on a plot corner / every few bays.
- gebaeude/dachbinder: 2 m segment of a lattice roof truss along X,
  bottom chord at 5.2 m, top at 6 m; the game tiles it across the hall.
- gebaeude/haengelampe: high-bay lamp hanging from a truss.
Decoration (deko/) is authored at real footprint like the machines
(cells x 2 m - 0.1 m), base centred at the origin.
"""

import math

from kit import *  # noqa: F401,F403

H = 6.0          # one floor
PLINTH = 0.9


# ---------------------------------------------------------------- hall walls
def _panels(x0, x1, z0, z1, color="offwhite"):
    """Corrugated cladding between x0..x1, z0..z1, on the outside of y = 0."""
    w = x1 - x0
    box((w, 0.12, z1 - z0), ((x0 + x1) / 2, 0.06, z0), color, bevel=0.0)
    n = max(1, int(w / 0.16))
    for i in range(n):
        x = x0 + (i + 0.5) * w / n
        box((0.05, 0.03, z1 - z0), (x, 0.13, z0), color, bevel=0.008)


def _plinth(x0, x1):
    box((x1 - x0, 0.22, PLINTH), ((x0 + x1) / 2, 0.08, 0), "concrete", bevel=0.02)
    box((x1 - x0, 0.24, 0.05), ((x0 + x1) / 2, 0.08, PLINTH), "steel_dark", bevel=0.005)


def _top(x0, x1):
    box((x1 - x0, 0.26, 0.2), ((x0 + x1) / 2, 0.08, H - 0.2), "steel_dark", bevel=0.02)       # coping
    box((x1 - x0, 0.02, 0.32), ((x0 + x1) / 2, 0.155, H - 0.85), "blue", bevel=0.0)          # facade stripe on the ribs


def _window_band(x0, x1, z0=3.5, z1=4.5):
    w = x1 - x0
    box((w, 0.1, z1 - z0), ((x0 + x1) / 2, 0.08, z0), "glass", bevel=0.0)
    box((w, 0.16, 0.06), ((x0 + x1) / 2, 0.08, z0 - 0.03), "steel_light", bevel=0.005)
    box((w, 0.16, 0.06), ((x0 + x1) / 2, 0.08, z1 - 0.03), "steel_light", bevel=0.005)
    for i in range(int(w / 0.66) + 1):
        box((0.05, 0.14, z1 - z0), (x0 + i * w / int(w / 0.66), 0.08, z0), "steel_light", bevel=0.0)


def wand():
    _plinth(-1, 1)
    _panels(-1, 1, PLINTH + 0.05, 3.5)
    _window_band(-1, 1)
    _panels(-1, 1, 4.5, H - 0.2)
    _top(-1, 1)
    box((2.0, 0.04, 0.12), (0, -0.01, 2.2), "steel_dark", bevel=0.0)                         # inner girt


def wand_fenster():
    """Wall bay with a tall window (break between plain bays)."""
    _plinth(-1, 1)
    _panels(-1, -0.6, PLINTH + 0.05, H - 0.2)
    _panels(0.6, 1, PLINTH + 0.05, H - 0.2)
    _window_band(-0.6, 0.6, z0=PLINTH + 0.3, z1=H - 0.6)
    _panels(-0.6, 0.6, PLINTH + 0.05, PLINTH + 0.3)
    _panels(-0.6, 0.6, H - 0.6, H - 0.2)
    _top(-1, 1)


def wand_tor():
    """Bay above a truck / train dock: open up to 3.2 m, lintel and canopy above."""
    z = 3.2
    box((2.0, 0.3, 0.3), (0, 0.08, z), "steel_dark", bevel=0.02)                             # lintel beam
    for sx in (-1, 1):                                                                       # door jambs carry it
        box((0.16, 0.3, z), (sx * 0.92, 0.08, 0), "steel_dark", bevel=0.01)
        box((0.17, 0.31, 1.0), (sx * 0.92, 0.08, 0), "yellow", bevel=0.01)
        for i in range(4):
            box((0.175, 0.315, 0.1), (sx * 0.92, 0.08, 0.1 + i * 0.25), "black", bevel=0.0)
    _panels(-1, 1, z + 0.3, 3.5)
    _window_band(-1, 1)
    _panels(-1, 1, 4.5, H - 0.2)
    _top(-1, 1)
    box((2.0, 1.1, 0.1), (0, 0.75, z + 0.35), "steel_light", bevel=0.02, rx=0.08)            # canopy
    for sx in (-0.9, 0.9):
        beam((sx, 0.2, z + 1.2), (sx, 1.25, z + 0.45), 0.05, "steel_dark")
    box((0.5, 0.06, 0.12), (0, 1.28, z + 0.28), "lamp_white", bevel=0.01)


def stuetze():
    box((0.5, 0.5, 0.04), (0, 0, 0), "steel_dark", bevel=0.005)                              # base plate
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.025, 0.06, (sx * 0.18, sy * 0.18, 0.04), "steel_light", verts=6, bevel=0.0)
    box((0.32, 0.03, H - 0.04), (0, -0.14, 0.04), "blue_dark", bevel=0.004)                  # HEB flanges
    box((0.32, 0.03, H - 0.04), (0, 0.14, 0.04), "blue_dark", bevel=0.004)
    box((0.025, 0.28, H - 0.04), (0, 0, 0.04), "blue_dark", bevel=0.0)
    box((0.4, 0.4, 0.04), (0, 0, H - 0.04), "steel_dark", bevel=0.005)
    box((0.36, 0.05, 1.0), (0, 0.0, 0.04), "yellow", bevel=0.005)                            # bump guard
    for i in range(4):
        box((0.37, 0.055, 0.12), (0, 0.0, 0.14 + i * 0.25), "black", bevel=0.0)


def dachbinder():
    """2 m truss segment along X (tile end to end), bottom chord 5.2 m, top chord 6 m."""
    z0, z1 = 5.2, 5.95
    box((2.0, 0.16, 0.1), (0, 0, z0), "steel_light", bevel=0.01)
    box((2.0, 0.16, 0.1), (0, 0, z1 - 0.1), "steel_light", bevel=0.01)
    beam((-1.0, 0, z0 + 0.05), (0.0, 0, z1 - 0.05), 0.07, "steel_light")
    beam((0.0, 0, z1 - 0.05), (1.0, 0, z0 + 0.05), 0.07, "steel_light")
    box((0.06, 0.08, z1 - z0 - 0.1), (0.0, 0, z0 + 0.1), "steel_light", bevel=0.0)
    box((0.06, 0.08, z1 - z0 - 0.1), (-0.97, 0, z0 + 0.1), "steel_light", bevel=0.0)
    box((0.1, 1.9, 0.08), (0, 0, z1), "steel", bevel=0.005)                                   # purlin across
    cable_tray([(-1.0, 0.25, 0), (1.0, 0.25, 0)], z0 - 0.05, w=0.2)
    for x in (-0.5, 0.5):                                                                     # tray hangers
        box((0.03, 0.03, 0.12), (x, 0.25, z0 - 0.04), "steel_dark", bevel=0.0)
        box((0.04, 0.3, 0.03), (x, 0.13, z0 + 0.05), "steel_dark", bevel=0.0)


def haengelampe():
    cyl(0.008, 0.75, (0, 0, 4.45), "black", verts=6, bevel=0.0)
    cyl(0.08, 0.12, (0, 0, 4.4), "steel_dark", verts=12)
    cyl(0.36, 0.22, (0, 0, 4.18), "steel_light", verts=18, r2=0.1, bevel=0.0)
    cyl(0.33, 0.01, (0, 0, 4.17), "lamp_white", verts=18, bevel=0.0)


# ---------------------------------------------------------------- office floor (cosmetic)
def _desk(x, y, rz=0.0):
    c, s = math.cos(rz), math.sin(rz)
    box((1.4, 0.7, 0.04), (x, y, 0.72), "wood_light", bevel=0.01, rz=rz)
    for lx in (-0.65, 0.65):
        box((0.04, 0.66, 0.72), (x + lx * c, y + lx * s, 0), "steel_dark", bevel=0.0, rz=rz)
    box((0.5, 0.04, 0.32), (x - 0.25 * s, y + 0.25 * c, 0.78), "black", bevel=0.01, rz=rz)
    box((0.46, 0.01, 0.28), (x - 0.23 * s, y + 0.23 * c, 0.8), "screen", bevel=0.0, rz=rz)
    box((0.4, 0.14, 0.02), (x + 0.1 * s, y - 0.1 * c, 0.76), "graphite", bevel=0.0, rz=rz)
    chair((x + 0.5 * s, y - 0.5 * c, 0))


def buero_kabine():
    """2 x 2 cells glass office: low wall, glazing, two desks, plant, door."""
    w = d = 3.9
    box((w, d, 0.05), (0, 0, 0), "#9ea6ad", bevel=0.01)
    for side in range(4):
        a = side * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        mx, my = c * w / 2, s * d / 2
        rz = a + math.pi / 2
        box((w, 0.1, 0.9), (mx, my, 0.05), "white", bevel=0.01, rz=rz)
        if side != 3:
            box((w, 0.04, 1.6), (mx, my, 0.95), "glass_light", bevel=0.0, rz=rz)
        else:                                                               # door side
            for k in (-1, 1):
                box((w * 0.35, 0.04, 1.6), (mx + k * w * 0.32 * c * 0 + k * w * 0.32 * -s, my + k * w * 0.32 * c, 0.95),
                    "glass_light", bevel=0.0, rz=rz)
        box((w, 0.12, 0.08), (mx, my, 2.55), "steel_light", bevel=0.005, rz=rz)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.1, 0.1, 2.6), (sx * w / 2, sy * d / 2, 0.05), "steel_light", bevel=0.005)
    _desk(-0.8, 0.9)
    _desk(0.9, 0.9)
    box((0.5, 0.4, 1.2), (1.6, -1.5, 0.05), "steel_light", bevel=0.01)                       # cabinet
    pflanze_at((-1.6, -1.5, 0.05))
    sign((0, -d / 2 - 0.035, 2.32), w=0.8, h=0.24, color="blue", facing="-Y")


def pflanze_at(pos, h=1.0):
    x, y, z = pos
    cyl(0.18, 0.35, pos, "graphite", verts=12, r2=0.22, bevel=0.01)
    cyl(0.2, 0.02, (x, y, z + 0.33), "brown", verts=12, bevel=0.0)
    cyl(0.025, h * 0.5, (x, y, z + 0.35), "brown", verts=6, bevel=0.0)
    for i in range(6):
        a = i * 1.05
        sphere(0.2 - i * 0.015, (x + math.cos(a) * 0.12, y + math.sin(a) * 0.12, z + 0.6 + i * 0.09 * h), "plant" if i % 2 else "plant_dark", segs=10)


def pflanze():
    pflanze_at((0, 0, 0))


def pausenraum():
    """2 x 2 cells: two tables with chairs, vending machine, coffee counter."""
    box((3.9, 3.9, 0.04), (0, 0, 0), "#b8a88a", bevel=0.01)
    for tx in (-0.9, 0.9):
        cyl(0.5, 0.04, (tx, 0.3, 0.72), "white", verts=20)
        cyl(0.05, 0.72, (tx, 0.3, 0), "steel_dark", verts=8)
        for k in range(4):
            a = k * math.pi / 2 + 0.4
            chair((tx + math.cos(a) * 0.7, 0.3 + math.sin(a) * 0.7, 0))
    box((0.8, 0.7, 1.9), (-1.4, -1.45, 0.04), "red", bevel=0.03)                             # vending machine
    box((0.5, 0.02, 1.1), (-1.5, -1.81, 0.7), "glass", bevel=0.0)
    box((0.15, 0.02, 0.5), (-1.08, -1.81, 1.0), "screen", bevel=0.0)
    box((1.8, 0.6, 0.9), (0.6, -1.6, 0.04), "white", bevel=0.02)                             # counter
    box((1.8, 0.62, 0.04), (0.6, -1.6, 0.94), "graphite", bevel=0.005)
    box((0.35, 0.3, 0.4), (0.2, -1.6, 0.98), "black", bevel=0.02)                            # coffee machine
    pflanze_at((1.6, 1.5, 0.04))


def spinde():
    """1 x 1 cell: row of lockers with bench."""
    for i in range(4):
        x = -0.72 + i * 0.48
        box((0.46, 0.5, 1.9), (x, 0.65, 0), "blue" if i % 2 else "blue_light", bevel=0.01)
        for k in range(3):
            box((0.2, 0.02, 0.03), (x, 0.39, 1.6 - k * 0.05), "steel_dark", bevel=0.0)
        box((0.02, 0.02, 0.12), (x + 0.15, 0.39, 1.0), "steel_light", bevel=0.0)
    box((1.6, 0.35, 0.05), (0, -0.2, 0.42), "wood_light", bevel=0.01)
    for sx in (-0.7, 0.7):
        box((0.05, 0.3, 0.42), (sx, -0.2, 0), "steel_dark", bevel=0.0)


def wartebereich():
    """1 x 2 cells: row of seats, low table, plant, info screen."""
    for i in range(4):
        y = -1.3 + i * 0.6
        box((0.5, 0.5, 0.08), (0.3, y, 0.42), "blue_dark", bevel=0.02)
        box((0.08, 0.5, 0.5), (0.58, y, 0.45), "blue_dark", bevel=0.02)
    box((0.1, 2.4, 0.06), (0.3, -0.4, 0.36), "steel_dark", bevel=0.005)
    for y in (-1.5, 0.6):
        box((0.06, 0.06, 0.36), (0.3, y, 0), "steel_dark", bevel=0.0)
    box((0.6, 0.6, 0.04), (-0.4, -0.4, 0.4), "glass_light", bevel=0.005)
    cyl(0.04, 0.4, (-0.4, -0.4, 0), "steel_dark", verts=8)
    pflanze_at((-0.5, 1.4, 0))
    box((0.06, 0.06, 1.4), (0.75, 1.3, 0), "steel_dark", bevel=0.0)
    box((0.4, 0.4, 0.04), (0.75, 1.3, 0), "steel_dark", bevel=0.005)
    box((0.06, 0.9, 0.5), (0.72, 1.3, 1.4), "black", bevel=0.01)
    box((0.01, 0.84, 0.44), (0.69, 1.3, 1.43), "screen", bevel=0.0)


# ---------------------------------------------------------------- outdoor / yard decoration
def container_stapel():
    """1 x 2 cells: three toy-scale shipping containers (two plus one on top)."""
    from vehicles import container
    container((0, -0.9, 0), length=1.85, color="blue", w=0.9, h=0.95, rz=math.pi / 2)
    container((0, 0.95, 0), length=1.85, color="red", w=0.9, h=0.95, rz=math.pi / 2)
    container((0, 0.0, 0.96), length=1.85, color="orange", w=0.9, h=0.95, rz=math.pi / 2 + 0.06)


def wasserturm():
    """1 x 1 cell water tower: lattice legs, tank, ladder."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            beam((sx * 0.7, sy * 0.7, 0), (sx * 0.45, sy * 0.45, 3.6), 0.09, "steel_dark")
    for z in (1.2, 2.4):
        f = 1 - z / 3.6 * 0.36
        for a in range(4):
            ang = a * math.pi / 2
            c, s = math.cos(ang), math.sin(ang)
            p1 = (0.7 * f * (c - s), 0.7 * f * (s + c), z)
            p2 = (0.7 * f * (c + s), 0.7 * f * (s - c), z)
            beam(p1, p2, 0.05, "steel_dark")
    tank(0.75, 1.4, (0, 0, 3.6), color="blue_light", top="cone", rings=2)
    ladder((0.8, 0, 0), 3.6, facing="X", color="steel_light")
    railing([(0.8, -0.4, 0), (0.8, 0.4, 0)], 3.6, h=0.6, color="yellow", post_every=0.4)


def silo():
    """1 x 1 cell silo with cone bottom on legs, ladder with cage."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.12, 0.12, 1.6), (sx * 0.55, sy * 0.55, 0), "steel_dark", bevel=0.01)
    cone(0.15, 0.75, 0.9, (0, 0, 0.7), "white", verts=20)
    tank(0.8, 3.0, (0, 0, 1.6), color="white", top="cone", rings=3)
    ladder((0.85, 0, 1.6), 3.3, facing="X", cage=True, color="steel_light")
    roof_railing((0, 0, 4.6), 0.77, 0.0)
    pipe([(0, 0, 0.7), (0, 0, 0.25), (0.9, 0, 0.25), (0.9, 0, 0.0)], 0.08, color="steel_light")


def schornstein():
    """1 x 1 cell brick chimney with steel bands and red-white top."""
    box((1.6, 1.6, 0.6), (0, 0, 0), "concrete", bevel=0.03)
    cyl(0.6, 7.0, (0, 0, 0.6), "brick", verts=20, r2=0.42, bevel=0.01)
    for k in range(5):
        cyl(0.6 - (k + 1) * 0.033 + 0.02, 0.06, (0, 0, 1.6 + k * 1.2), "steel_dark", verts=20, bevel=0.0)
    cyl(0.44, 0.5, (0, 0, 7.6), "red", verts=20, bevel=0.0)
    cyl(0.44, 0.3, (0, 0, 7.3), "white", verts=20, bevel=0.0)
    cyl(0.36, 0.02, (0, 0, 8.1), "black", verts=20, bevel=0.0)
    ladder((0.7, 0, 0.6), 7.0, facing="X", cage=True, color="steel_light")                # outside the chimney foot (r 0.6)


def klimageraet():
    """1 x 1 cell rooftop / yard air conditioning unit."""
    box((1.8, 1.4, 0.12), (0, 0, 0), "steel_dark", bevel=0.01)
    box((1.7, 1.3, 1.0), (0, 0, 0.12), "offwhite", bevel=0.03)
    for sx in (-0.42, 0.42):
        cyl(0.36, 0.04, (sx, 0, 1.12), "steel_dark", verts=20, bevel=0.0)
        torus(0.34, 0.02, (sx, 0, 1.17), "steel_light", axis="Z", segs=20)
        for k in range(3):
            box((0.66, 0.02, 0.01), (sx, -0.25 + k * 0.25, 1.17), "steel_light", bevel=0.0)
        cyl(0.06, 0.06, (sx, 0, 1.14), "graphite", verts=10)
    louver(1.6, 0.8, (0, -0.64, 0.2), facing="-Y")
    duct([(0.8, 0.3, 0.7), (1.0, 0.3, 0.7)], size=0.3)


def warnbake():
    """1 x 1 cell: two traffic barriers and cones."""
    for sy in (-0.5, 0.5):
        for sx in (-0.75, 0.75):
            box((0.1, 0.4, 0.06), (sx, sy, 0), "black", bevel=0.01)
            box((0.05, 0.05, 1.0), (sx, sy, 0.06), "steel_light", bevel=0.0)
        for k in range(2):
            box((1.6, 0.05, 0.18), (0, sy, 0.6 + k * 0.28), "red" if k % 2 else "white", bevel=0.01)
            for i in range(4):
                box((0.18, 0.055, 0.18), (-0.6 + i * 0.4, sy, 0.6 + k * 0.28), "white" if k % 2 else "red", bevel=0.0)
    for x in (-0.6, 0.0, 0.6):
        box((0.3, 0.3, 0.03), (x, 0, 0), "black", bevel=0.005)
        cone(0.12, 0.02, 0.55, (x, 0, 0.03), "orange", verts=14)
        cone(0.085, 0.06, 0.1, (x, 0, 0.25), "white", verts=14)


def bodenpfeil():
    """1 x 1 cell floor marking: yellow-black safety border and a walkway arrow."""
    box((1.9, 1.9, 0.01), (0, 0, 0), "#7d8288", bevel=0.0)
    hazard_edge(1.86, 1.86, 0.01, width=0.1)
    box((0.9, 0.3, 0.012), (-0.2, 0, 0.01), "yellow", bevel=0.0)
    cone(0.35, 0.0, 0.012, (0.25, 0, 0.01), "yellow", verts=3)


BUILDINGS = {
    "gebaeude/wand": wand,
    "gebaeude/wand_fenster": wand_fenster,
    "gebaeude/wand_tor": wand_tor,
    "gebaeude/stuetze": stuetze,
    "gebaeude/dachbinder": dachbinder,
    "gebaeude/haengelampe": haengelampe,
    "deko/buero_kabine": buero_kabine,
    "deko/pausenraum": pausenraum,
    "deko/spinde": spinde,
    "deko/wartebereich": wartebereich,
    "deko/pflanze": pflanze,
    "deko/container_stapel": container_stapel,
    "deko/wasserturm": wasserturm,
    "deko/silo": silo,
    "deko/schornstein": schornstein,
    "deko/klimageraet": klimageraet,
    "deko/warnbake": warnbake,
    "deko/bodenpfeil": bodenpfeil,
}
