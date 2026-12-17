"""Detailed, clean building kit for the factory models.

Every function adds finished parts (material, small bevels, smooth shading)
to the current Blender scene. Units are metres, Z is up, positions are the
base centre of a part unless a docstring says otherwise. Machines face +X
(output side). build_factory_models.py joins all parts of a model into one
mesh before export, so detail costs triangles but not draw calls.

Style rules (concept: calm, clean industrial look):
- one shared palette (COL), muted greys and steel blue, few accents
- every hard edge gets a small bevel, nothing is perfectly sharp
- details sit 3-5 mm proud of a surface so nothing z-fights
- glow only for hot openings, screens and status lights
"""

import math

import bpy
from mathutils import Vector

# ---------------------------------------------------------------- palette
COL = {
    "steel": "#5b636c", "steel_dark": "#3a4048", "steel_light": "#8d969f",
    "graphite": "#2c3137", "white": "#d3d7db", "offwhite": "#b8bec4",
    "blue": "#2f6f9e", "blue_dark": "#24506f", "blue_light": "#5d93bd",
    "orange": "#d9822b", "yellow": "#d9b13a", "black": "#25282c", "rubber": "#1d1f22",
    "glow": "#e8742a", "glow_hot": "#f59a3a", "glass": "#2b3b48", "glass_light": "#7d97a8",
    "green": "#4f7a52", "green_light": "#7da36a", "beige": "#a89878", "sand": "#c2ad86",
    "wood": "#8a6a48", "wood_light": "#b08d62", "stainless": "#aab3bb", "red": "#b5483d",
    "teal": "#3f8f8a", "screen": "#4fb3c9", "copper": "#b06a3c", "gold": "#d4a73c",
    "silver": "#c8ccd0", "brick": "#a4553a", "concrete": "#8c8a84", "brown": "#5e4632",
    "cream": "#d8cfb8", "lamp_red": "#e0463a", "lamp_green": "#5ad06a", "lamp_amber": "#f2b33d",
    "purple": "#6a5a8c", "cardboard": "#b08a5a", "fabric": "#7a8fa8", "pink": "#c98b8b",
    "lamp_white": "#fff1d6", "plant": "#4f8a4a", "plant_dark": "#3a6a3a",
}
METAL = {"steel", "steel_dark", "steel_light", "stainless", "copper", "gold", "silver", "graphite"}
EMIT = {"glow": 1.8, "glow_hot": 2.0, "screen": 1.6, "lamp_red": 2.5, "lamp_green": 2.5, "lamp_amber": 2.5, "lamp_white": 3.0}
_mats = {}
SEG = 3  # bevel segments; products.py lowers this for small, many-times-drawn models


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
    # a palette name, or a raw "#rrggbb" (product colours from the data files)
    p.inputs["Base Color"].default_value = hex_rgba(COL.get(name, name))
    p.inputs["Metallic"].default_value = 0.6 if name in METAL else 0.0
    p.inputs["Roughness"].default_value = 0.4 if name in METAL else 0.62
    if name in ("glass", "glass_light"):
        p.inputs["Roughness"].default_value = 0.12
        p.inputs["Metallic"].default_value = 0.2
    if name in ("stainless", "silver", "gold"):
        p.inputs["Roughness"].default_value = 0.28
    if name in EMIT:
        p.inputs["Emission Color"].default_value = hex_rgba(COL[name])
        p.inputs["Emission Strength"].default_value = EMIT[name]
    _mats[name] = m
    return m


def reset():
    global SEG
    _mats.clear()
    SEG = 3


# ---------------------------------------------------------------- primitives
def _src():
    """Where a part was made: first caller outside kit.py ("machines.py:812 tank")."""
    import sys
    f = sys._getframe(2)
    chain = []
    while f is not None:
        fn = f.f_code.co_filename.replace("\\", "/").split("/")[-1]
        if fn != "kit.py":
            return "%s:%d %s" % (fn, f.f_lineno, ">".join(reversed(chain[-2:])))
        chain.append(f.f_code.co_name)
        f = f.f_back
    return "?"


def _finish(obj, color, bevel, segments=None):
    obj["src"] = _src()
    obj.data.materials.append(mat(color))
    if bevel > 0.0005:
        b = obj.modifiers.new("Bevel", "BEVEL")
        b.width = bevel
        b.segments = segments or SEG
        b.limit_method = "ANGLE"
        b.harden_normals = False
    for p in obj.data.polygons:
        p.use_smooth = True
    obj.data.use_auto_smooth = True
    obj.data.auto_smooth_angle = math.radians(32)
    return obj


def box(size, pos, color, bevel=0.025, rz=0.0, rx=0.0, ry=0.0):
    """Box of size (x, y, z) whose base centre sits at pos (rotation about that centre)."""
    x, y, z = size
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.active_object
    o.scale = (x, y, z)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.transform(_mat_translate((0, 0, z / 2)))
    o.rotation_euler = (rx, ry, rz)
    o.location = pos
    return _finish(o, color, min(bevel, min(size) * 0.3))


def _mat_translate(v):
    from mathutils import Matrix
    return Matrix.Translation(Vector(v))


_AXIS_ROT = {"Z": (0, 0, 0), "X": (0, math.pi / 2, 0), "Y": (math.pi / 2, 0, 0)}


def cyl(r, h, pos, color, axis="Z", verts=24, bevel=0.02, r2=None):
    """Cylinder (or cone frustum with r2). Along Z its base sits at pos; along X/Y it is centred on pos."""
    loc = (pos[0], pos[1], pos[2] + h / 2) if axis == "Z" else tuple(pos)
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=loc, rotation=_AXIS_ROT[axis])
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=h, location=loc, rotation=_AXIS_ROT[axis])
    return _finish(bpy.context.active_object, color, min(bevel, r * 0.25, h * 0.25))


def cone(r1, r2, h, pos, color, verts=24, flip=False):
    """Frustum standing on pos (flip: wide end up)."""
    loc = (pos[0], pos[1], pos[2] + h / 2)
    rot = (math.pi, 0, 0) if flip else (0, 0, 0)
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=h, location=loc, rotation=rot)
    return _finish(bpy.context.active_object, color, 0.0)


def sphere(r, pos, color, segs=24):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=max(8, segs // 2), radius=r, location=pos)
    return _finish(bpy.context.active_object, color, 0)


def dome(r, pos, color, segs=24, squash=1.0):
    """Upper half sphere sitting on pos."""
    o = sphere(r, pos, color, segs)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.001], context="VERTS")
    for v in bm.verts:
        v.co.z *= squash
    bm.to_mesh(o.data)
    bm.free()
    return o


def torus(r, tube, pos, color, axis="Z", segs=28):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=tube, major_segments=segs, minor_segments=8,
                                     location=pos, rotation=_AXIS_ROT[axis])
    return _finish(bpy.context.active_object, color, 0)


def rod(a, b, r, color, verts=12):
    """Cylinder between two points (centre line)."""
    d = Vector(b) - Vector(a)
    mid = (Vector(a) + Vector(b)) / 2
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=d.length, location=mid)
    o = bpy.context.active_object
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    o["ends"] = [float(v) for v in (*a, *b)]           # for the open-pipe-end check
    o["radius"] = float(r)
    return _finish(o, color, 0)


def beam(a, b, t, color):
    """Square section beam between two points."""
    d = Vector(b) - Vector(a)
    mid = (Vector(a) + Vector(b)) / 2
    bpy.ops.mesh.primitive_cube_add(size=1, location=mid)
    o = bpy.context.active_object
    o.scale = (t, t, d.length)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    return _finish(o, color, t * 0.15)


# ---------------------------------------------------------------- pipes and fittings
def flange(pos, r, axis, color="steel_dark"):
    cyl(r * 1.45, r * 0.45, pos, color, axis=axis, verts=20, bevel=0.01)


def pipe(points, r, color="steel_light", flanges=True, joint_color=None):
    """Pipe through points with rounded elbows and flanges at both ends."""
    for a, b in zip(points, points[1:]):
        rod(a, b, r, color, verts=16)
    for p in points[1:-1]:
        sphere(r * 1.08, p, joint_color or color, segs=16)
    if flanges:
        for end, nxt in ((points[0], points[1]), (points[-1], points[-2])):
            d = Vector(end) - Vector(nxt)
            ax = "X" if abs(d.x) > max(abs(d.y), abs(d.z)) else ("Y" if abs(d.y) > abs(d.z) else "Z")
            p = Vector(end) - d.normalized() * r * 0.3
            fp = (p.x, p.y, p.z - (r * 0.225 if ax == "Z" else 0))
            flange(fp, r, ax)


def valve(pos, axis="X", color="red", r=0.09):
    """Gate valve with hand wheel; pos is the pipe centre."""
    x, y, z = pos
    cyl(r * 1.5, r * 3.0, pos, "steel_dark", axis=axis, verts=16)
    cyl(r * 0.35, r * 4.0, (x, y, z), "steel", verts=8)
    torus(r * 2.0, r * 0.28, (x, y, z + r * 4.0), color, segs=20)
    for a in (0, math.pi / 2):
        box((r * 4.0, r * 0.3, r * 0.3), (x, y, z + r * 3.85), color, bevel=0.003, rz=a)


def gauge(pos, facing="X"):
    x, y, z = pos
    cyl(0.07, 0.03, pos, "white", axis=facing, verts=16)
    torus(0.07, 0.012, pos, "steel_dark", axis=facing, segs=16)


def bolt(pos, axis="Z", r=0.016, color="steel_dark", sgn=1):
    """Hex bolt head with washer, sitting on a surface at pos (axis = surface normal, sgn = its sign)."""
    x, y, z = pos
    if axis == "Z":
        cyl(r * 1.5, 0.004, (x, y, z - 0.002), "steel", verts=8, bevel=0.0)
        cyl(r, r * 0.8, (x, y, z), color, verts=6, bevel=0.0)
    else:
        o = 0.002 * sgn
        k = r * 0.4 * sgn
        p1 = (x + o, y, z) if axis == "X" else (x, y + o, z)
        p2 = (x + k, y, z) if axis == "X" else (x, y + k, z)
        cyl(r * 1.5, 0.004, p1, "steel", axis=axis, verts=8, bevel=0.0)
        cyl(r, r * 0.8, p2, color, axis=axis, verts=6, bevel=0.0)


def bolt_row(a, b, z, step=0.6, inset=0.0, r=0.016):
    """Bolts every `step` metres on the line a -> b (x, y) at height z."""
    a, b = Vector((a[0], a[1], 0)), Vector((b[0], b[1], 0))
    n = max(1, int((b - a).length / step))
    for i in range(n + 1):
        p = a + (b - a) * (i / n)
        bolt((p.x, p.y, z), r=r)


# ---------------------------------------------------------------- structural
def base(w, d, color="steel_dark", h=0.16, stripes=True, out_marker=True):
    """Machine foundation: chamfered plinth, hazard edge, output marker on +X."""
    box((w, d, h), (0, 0, 0), color, bevel=0.04)
    box((w - 0.16, d - 0.16, 0.01), (0, 0, h), "graphite", bevel=0.0)
    for sx in (-1, 1):                                                             # anchor bolts on the rim
        bolt_row((sx * (w / 2 - 0.045), -d / 2 + 0.12), (sx * (w / 2 - 0.045), d / 2 - 0.12), h - 0.001, step=0.9)
    for sy in (-1, 1):
        bolt_row((-w / 2 + 0.5, sy * (d / 2 - 0.045)), (w / 2 - 0.5, sy * (d / 2 - 0.045)), h - 0.001, step=0.9)
    if stripes:
        hazard_edge(w - 0.06, d - 0.06, h)
    if out_marker:
        # green arrow plate on the output side
        box((0.36, 0.5, 0.012), (w / 2 - 0.3, 0, h + 0.005), "green", bevel=0.0)
        box((0.18, 0.18, 0.013), (w / 2 - 0.16, 0, h + 0.006), "green_light", bevel=0.0, rz=math.pi / 4)
    return h


def hazard_edge(w, d, z, width=0.1):
    """Yellow-black diagonal stripes round the edge of a w x d area at height z."""
    for sy in (-1, 1):
        y = sy * (d / 2 - width / 2)
        box((w, width, 0.012), (0, y, z), "yellow", bevel=0.0)
        n = max(2, int(w / 0.4))
        for i in range(n):
            x = -w / 2 + (i + 0.5) * w / n
            box((0.06, width * 1.15, 0.013), (x, y, z + 0.001), "black", bevel=0.0, rz=math.radians(40))
    for sx in (-1, 1):
        x = sx * (w / 2 - width / 2)
        box((width, d - 2 * width, 0.012), (x, 0, z), "yellow", bevel=0.0)
        n = max(2, int((d - 2 * width) / 0.4))
        for i in range(n):
            y = -(d - 2 * width) / 2 + (i + 0.5) * (d - 2 * width) / n
            box((width * 1.15, 0.06, 0.013), (x, y, z + 0.001), "black", bevel=0.0, rz=math.radians(40))


def railing(points, z, h=1.0, color="yellow", post_every=1.2):
    """Hand rail along a poly line at floor height z: posts, top rail, knee rail, toe board."""
    for a, b in zip(points, points[1:]):
        a3 = Vector((a[0], a[1], z))
        b3 = Vector((b[0], b[1], z))
        seg = b3 - a3
        n = max(1, int(math.ceil(seg.length / post_every)))
        for i in range(n + 1):
            p = a3 + seg * (i / n)
            box((0.05, 0.05, h), (p.x, p.y, z), color, bevel=0.008)
            box((0.09, 0.09, 0.012), (p.x, p.y, z), "steel_dark", bevel=0.002)        # post foot
        for hh, t in ((h, 0.045), (h * 0.5, 0.035)):
            rod(a3 + Vector((0, 0, hh)), b3 + Vector((0, 0, hh)), t * 0.5, color, verts=8)
        mid = (a3 + b3) / 2
        ang = math.atan2(seg.y, seg.x)
        box((seg.length, 0.015, 0.1), (mid.x, mid.y, z), color, bevel=0.0, rz=ang)


def grating(w, d, pos, color="steel"):
    """Walkway floor: frame plus slats (top at pos.z + 0.06)."""
    x, y, z = pos
    box((w, d, 0.06), (x, y, z), "steel_dark", bevel=0.01)
    n = max(2, int(w / 0.12))
    for i in range(n):
        box((0.025, d - 0.06, 0.012), (x - w / 2 + (i + 0.5) * w / n, y, z + 0.06), color, bevel=0.0)


def platform(w, d, pos, z, rails="all", color="yellow", legs=True):
    """Raised platform at height z with legs and railing ('all', 'xy', list of sides 'n s e w')."""
    x, y, _ = pos
    grating(w, d, (x, y, z), "steel")
    if legs:
        for sx in (-1, 1):
            for sy in (-1, 1):
                box((0.1, 0.1, z), (x + sx * (w / 2 - 0.08), y + sy * (d / 2 - 0.08), pos[2]), "steel_dark", bevel=0.01)
    sides = {"all": "nsew", "xy": "ns"}.get(rails, rails) if isinstance(rails, str) else "".join(rails)
    corners = {
        "s": [(x - w / 2, y - d / 2), (x + w / 2, y - d / 2)], "n": [(x - w / 2, y + d / 2), (x + w / 2, y + d / 2)],
        "w": [(x - w / 2, y - d / 2), (x - w / 2, y + d / 2)], "e": [(x + w / 2, y - d / 2), (x + w / 2, y + d / 2)],
    }
    for s in sides:
        railing(corners[s], z + 0.06, color=color)


def ladder(pos, h, facing="X", cage=False, color="yellow", angle=None):
    """Vertical ladder; pos is the foot centre, facing is the side the climber stands on
    ("X", "-X", "Y", "-Y", or any direction as angle in radians). The safety cage is
    always on the climber side, away from the wall the ladder is fixed to."""
    x, y, z = pos
    if angle is None:
        angle = {"X": 0.0, "+X": 0.0, "-X": math.pi, "Y": math.pi / 2, "+Y": math.pi / 2, "-Y": -math.pi / 2}[facing]
    nx, ny = math.cos(angle), math.sin(angle)          # towards the climber
    tx, ty = -ny, nx                                    # along the rungs
    for s in (-1, 1):
        box((0.04, 0.04, h + 0.35), (x + s * 0.2 * tx, y + s * 0.2 * ty, z), color, bevel=0.005, rz=angle)
    n = int(h / 0.3)
    for i in range(1, n + 1):
        rod((x - 0.2 * tx, y - 0.2 * ty, z + i * 0.3), (x + 0.2 * tx, y + 0.2 * ty, z + i * 0.3), 0.014, color, verts=6)
    if cage and h > 2.4:
        # hoops centred 0.3 m out on the climber side, passing through both rails
        rr = math.hypot(0.3, 0.2)
        cx, cy = x + 0.3 * nx, y + 0.3 * ny
        n = int((h - 2.2) / 0.7) + 1
        z_lo, z_hi = z + 2.2, z + 2.2 + (n - 1) * 0.7
        for k in range(n):
            torus(rr, 0.015, (cx, cy, z_lo + k * 0.7), color, segs=16)
        for a in (-1.2, -0.6, 0.0, 0.6, 1.2):
            dx = math.cos(a) * rr * nx + math.sin(a) * rr * tx
            dy = math.cos(a) * rr * ny + math.sin(a) * rr * ty
            rod((cx + dx, cy + dy, z_lo), (cx + dx, cy + dy, z_hi + 0.01), 0.012, color, verts=6)


def stairs(pos, run, rise, width=0.8, axis="X", color="yellow"):
    """Straight stair from pos (bottom) climbing along +axis."""
    x, y, z = pos
    steps = max(3, int(rise / 0.2))
    for i in range(steps):
        t = (i + 0.5) / steps
        if axis == "X":
            box((run / steps * 1.05, width, 0.04), (x + run * t, y, z + rise * (i + 1) / steps - 0.04), "steel", bevel=0.005)
        else:
            box((width, run / steps * 1.05, 0.04), (x, y + run * t, z + rise * (i + 1) / steps - 0.04), "steel", bevel=0.005)
    for s in (-1, 1):
        if axis == "X":
            beam((x, y + s * width / 2, z), (x + run, y + s * width / 2, z + rise), 0.06, "steel_dark")
            rod((x, y + s * width / 2, z + 0.95), (x + run, y + s * width / 2, z + rise + 0.95), 0.022, color, verts=8)
        else:
            beam((x + s * width / 2, y, z), (x + s * width / 2, y + run, z + rise), 0.06, "steel_dark")
            rod((x + s * width / 2, y, z + 0.95), (x + s * width / 2, y + run, z + rise + 0.95), 0.022, color, verts=8)
        for t, zz in ((0.0, z), (1.0, z + rise)):                                     # rail posts
            px, py = (x + run * t, y + s * width / 2) if axis == "X" else (x + s * width / 2, y + run * t)
            box((0.04, 0.04, 0.97), (px, py, zz), color, bevel=0.005)


def frame(w, d, h, pos, color="steel_dark", t=0.12, top=True, braces=True):
    """Open steel frame (columns + top beams + diagonal braces)."""
    x, y, z = pos
    for sx in (-1, 1):
        for sy in (-1, 1):
            px, py = x + sx * (w / 2 - t / 2), y + sy * (d / 2 - t / 2)
            box((t, t, h), (px, py, z), color, bevel=0.01)
            box((t + 0.12, t + 0.12, 0.02), (px, py, z), "steel_dark", bevel=0.003)          # base plate
            for bx, by in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
                bolt((px + bx * (t / 2 + 0.035), py + by * (t / 2 + 0.035), z + 0.02), r=0.012)
    if top:
        for sy in (-1, 1):
            box((w, t, t), (x, y + sy * (d / 2 - t / 2), z + h - t), color, bevel=0.01)
        for sx in (-1, 1):
            box((t, d, t), (x + sx * (w / 2 - t / 2), y, z + h - t), color, bevel=0.01)
    if braces:
        for sy in (-1, 1):
            yy = y + sy * (d / 2 - t / 2)
            beam((x - w / 2 + t, yy, z + 0.2), (x - w / 2 + min(w, h) * 0.5, yy, z + min(w, h) * 0.5 + 0.2), t * 0.4, color)


# ---------------------------------------------------------------- enclosures
def cabinet(w, d, h, pos, color="white", doors=2, door_side="-Y", vents=True, seam_color="steel_light",
            roof="trim", window=False, rz=0.0):
    """Machine housing with panel seams, doors with handles, louvers and roof trim."""
    x, y, z = pos
    box((w, d, h), pos, color, bevel=0.035, rz=rz)
    box((w + 0.04, d + 0.04, 0.08), (x, y, z), "graphite", bevel=0.01, rz=rz)                  # plinth
    if roof == "trim":
        box((w + 0.04, d + 0.04, 0.06), (x, y, z + h - 0.03), seam_color, bevel=0.012, rz=rz)
    if rz:
        return
    side_y = -1 if door_side == "-Y" else 1
    fy = y + side_y * (d / 2 + 0.004)
    if door_side in ("-Y", "+Y"):
        for i in range(doors):
            dx = x - w / 2 + (i + 0.5) * w / doors
            dw = w / doors - 0.12
            box((dw, 0.012, h - 0.4), (dx, fy, z + 0.18), seam_color, bevel=0.0)              # door outline
            box((dw - 0.04, 0.016, h - 0.44), (dx, fy, z + 0.2), color, bevel=0.004)
            box((0.03, 0.04, 0.22), (dx + dw / 2 - 0.1, fy + side_y * 0.01, z + h * 0.5), "steel_dark", bevel=0.005)
            cyl(0.018, 0.012, (dx + dw / 2 - 0.1, fy + side_y * 0.012, z + h * 0.5 + 0.28), "steel_light", axis="Y", verts=8, bevel=0.0)  # lock
            for hz in (z + 0.32, z + h - 0.36):                                                       # hinges
                cyl(0.014, 0.1, (dx - dw / 2 + 0.02, fy + side_y * 0.012, hz), "steel_dark", verts=8, bevel=0.0)
            box((0.12, 0.006, 0.08), (dx - dw / 2 + 0.14, fy + side_y * 0.009, z + h - 0.38), "yellow", bevel=0.0)  # warning label
            box((0.07, 0.007, 0.045), (dx - dw / 2 + 0.14, fy + side_y * 0.01, z + h - 0.362), "black", bevel=0.0)
            if window and h > 1.2:
                box((dw * 0.6, 0.02, 0.35), (dx, fy + side_y * 0.004, z + h - 0.75), "glass", bevel=0.004)
    if vents:
        louver(min(0.6, d * 0.5), 0.35, (x - w / 2 - 0.004, y, z + h - 0.6), "-X")
    # cable gland box and conduit down to the plinth on the back
    gy = y - side_y * (d / 2 + 0.04)
    box((0.22, 0.08, 0.16), (x + w * 0.3, gy, z + 0.5), "graphite", bevel=0.01)
    cyl(0.022, 0.42, (x + w * 0.3, gy, z + 0.08), "black", verts=8, bevel=0.0)
    return


def louver(w, h, pos, facing="+X", color="steel_dark"):
    """Ventilation grille on a wall; pos is the bottom centre on the wall surface."""
    x, y, z = pos
    n = max(3, int(h / 0.06))
    ax = facing[-1]
    sgn = -1 if facing[0] == "-" else 1
    if ax == "X":
        box((0.02, w, h), (x + sgn * 0.01, y, z), color, bevel=0.0)
        for i in range(n):
            box((0.03, w - 0.04, 0.018), (x + sgn * 0.025, y, z + (i + 0.5) * h / n), "steel_light", bevel=0.0, ry=sgn * 0.5)
    else:
        box((w, 0.02, h), (x, y + sgn * 0.01, z), color, bevel=0.0)
        for i in range(n):
            box((w - 0.04, 0.03, 0.018), (x, y + sgn * 0.025, z + (i + 0.5) * h / n), "steel_light", bevel=0.0, rx=-sgn * 0.5)


def window_strip(length, h, pos, axis="X", facing=-1):
    """Glass strip with mullions, flush on a wall facing -Y/+Y (axis X) or -X/+X (axis Y)."""
    x, y, z = pos
    n = max(1, int(length / 0.8))
    if axis == "X":
        box((length, 0.03, h), (x, y + facing * 0.012, z), "glass", bevel=0.004)
        for i in range(n + 1):
            box((0.04, 0.04, h + 0.04), (x - length / 2 + i * length / n, y + facing * 0.02, z - 0.02), "steel_light", bevel=0.005)
    else:
        box((0.03, length, h), (x + facing * 0.012, y, z), "glass", bevel=0.004)
        for i in range(n + 1):
            box((0.04, 0.04, h + 0.04), (x + facing * 0.02, y - length / 2 + i * length / n, z - 0.02), "steel_light", bevel=0.005)


def control_panel(pos, facing="+X", color="offwhite"):
    """Standing operator console with tilted screen, buttons and a stack light."""
    x, y, z = pos
    box((0.32, 0.32, 0.9), (x, y, z), "steel", bevel=0.02)
    box((0.5, 0.6, 0.35), (x, y, z + 0.9), color, bevel=0.03)
    sx = {"+X": (1, 0), "-X": (-1, 0), "+Y": (0, 1), "-Y": (0, -1)}[facing]
    ang = 0.0 if sx[1] == 0 else math.pi / 2
    tilt = 0.0                                          # screen stands straight on the front face
    if sx[0] != 0:
        box((0.02, 0.44, 0.28), (x + sx[0] * 0.26, y, z + 1.0), "screen", bevel=0.004, ry=tilt)
        for i in range(3):
            cyl(0.025, 0.02, (x + sx[0] * 0.26, y - 0.15 + i * 0.15, z + 0.93), ("lamp_green", "lamp_amber", "lamp_red")[i], axis="X", verts=10)
    else:
        box((0.44, 0.02, 0.28), (x, y + sx[1] * 0.31, z + 1.0), "screen", bevel=0.004, rx=-tilt)
        for i in range(3):
            cyl(0.025, 0.02, (x - 0.15 + i * 0.15, y + sx[1] * 0.31, z + 0.93), ("lamp_green", "lamp_amber", "lamp_red")[i], axis="Y", verts=10)
    stack_light((x - sx[0] * 0.18, y - sx[1] * 0.2, z + 1.25))
    # emergency stop on the top, key switch, conduit into the floor
    ex, ey = x + sx[0] * 0.12 + sx[1] * 0.17, y + sx[1] * 0.12 - sx[0] * 0.17
    box((0.1, 0.1, 0.02), (ex, ey, z + 1.25), "yellow", bevel=0.004)
    cyl(0.025, 0.03, (ex, ey, z + 1.27), "red", verts=12, bevel=0.0)
    cyl(0.035, 0.02, (ex, ey, z + 1.3), "red", verts=12, bevel=0.006)
    cyl(0.02, 0.02, (ex - sx[1] * 0.12, ey + sx[0] * 0.12, z + 1.25), "steel_light", verts=8, bevel=0.0)
    cyl(0.03, 0.9, (x - sx[0] * 0.17, y - sx[1] * 0.17, z), "black", verts=8, bevel=0.0)


def stack_light(pos):
    x, y, z = pos
    cyl(0.025, 0.25, pos, "steel_dark", verts=8)
    cyl(0.045, 0.02, pos, "steel_dark", verts=10, bevel=0.0)                      # mounting flange
    for i, c in enumerate(("lamp_green", "lamp_amber", "lamp_red")):
        cyl(0.055, 0.1, (x, y, z + 0.25 + i * 0.105), c, verts=14, bevel=0.01)
    cyl(0.05, 0.03, (x, y, z + 0.565), "black", verts=14)


def screen_panel(pos, w=0.6, h=0.4, facing="-Y"):
    x, y, z = pos
    sgn = -1 if facing[0] == "-" else 1
    if facing[1] == "Y":
        box((w + 0.06, 0.05, h + 0.06), (x, y, z), "black", bevel=0.01)
        box((w, 0.01, h), (x, y + sgn * 0.028, z + 0.03), "screen", bevel=0.0)
    else:
        box((0.05, w + 0.06, h + 0.06), (x, y, z), "black", bevel=0.01)
        box((0.01, w, h), (x + sgn * 0.028, y, z + 0.03), "screen", bevel=0.0)


# ---------------------------------------------------------------- mechanical
def motor(pos, axis="X", r=0.18, length=0.5, color="blue", flip=False):
    """Electric motor with cooling fins, fan cover and terminal box; pos is the axis centre.
    The shaft comes out at the +axis end (-axis end with flip, downwards for axis "Z"),
    so point it at the coupling or gearbox it drives."""
    x, y, z = pos
    if axis == "Z":                                     # upright drive, e.g. a stirrer on a vessel
        cyl(r * 1.15, 0.03, (x, y, z - length / 2 - 0.03), "steel_dark", verts=20, bevel=0.005)   # mounting flange
        cyl(r, length, (x, y, z - length / 2), color, verts=20)
        for i in range(6):
            cyl(r * 1.08, 0.025, (x, y, z - length / 2 + (i + 0.5) * length / 6 - 0.0125), color, verts=20, bevel=0.003)
        cyl(r * 0.95, 0.12, (x, y, z + length / 2), "steel_dark", verts=20)                       # fan cover on top
        cyl(r * 0.25, 0.16, (x, y, z - length / 2 - 0.16), "steel_light", verts=12)               # shaft down
        box((r * 0.5, r * 0.9, r * 0.9), (x + r * 0.95, y, z - r * 0.45), color, bevel=0.01)      # terminal box
        return
    sg = -1 if flip else 1
    cyl(r, length, pos, color, axis=axis, verts=20)
    for i in range(6):
        t = -length / 2 + (i + 0.5) * length / 6
        p = (x + t, y, z) if axis == "X" else (x, y + t, z)
        cyl(r * 1.08, 0.025, p, color, axis=axis, verts=20, bevel=0.003)
    e = -sg * (length / 2 + 0.06)
    end = (x + e, y, z) if axis == "X" else (x, y + e, z)
    cyl(r * 0.95, 0.12, end, "steel_dark", axis=axis, verts=20)                                   # fan cover
    box((r * 0.9, r * 0.9, r * 0.5), (x, y, z + r * 0.95), color, bevel=0.01)
    e = sg * (length / 2 + 0.08)
    shaft = (x + e, y, z) if axis == "X" else (x, y + e, z)
    cyl(r * 0.25, 0.16, shaft, "steel_light", axis=axis, verts=12)
    box((length * 0.9 if axis == "X" else r * 1.6, r * 1.6 if axis == "X" else length * 0.9, 0.06), (x, y, z - r - 0.06), "steel_dark", bevel=0.01)
    box((r * 0.5, r * 0.5, 0.006), (x, y, z + r * 1.45 - 0.002), "steel_light", bevel=0.0)                 # name plate on the terminal box
    gp = (x, y - r * 0.6, z + r * 1.1) if axis == "X" else (x - r * 0.6, y, z + r * 1.1)
    cyl(r * 0.12, r * 0.5, gp, "black", axis="Y" if axis == "X" else "X", verts=8, bevel=0.0)                 # cable gland


def gearbox(pos, size=(0.4, 0.35, 0.4), color="blue_dark"):
    box(size, pos, color, bevel=0.04)
    x, y, z = pos
    for sx in (-1, 1):
        cyl(0.08, 0.06, (x + sx * size[0] * 0.25, y - size[1] / 2 - 0.02, z + size[2] * 0.6), "steel_light", axis="Y", verts=12)


def roller_conveyor(length, pos, width=0.8, axis="X", h=0.75, color="steel", rollers=True, belt=False):
    """Conveyor: side frames, rollers or a belt, legs with braces. pos is the centre at floor height."""
    x, y, z = pos
    along = (1, 0) if axis == "X" else (0, 1)
    across = (0, 1) if axis == "X" else (1, 0)
    for s in (-1, 1):
        sx, sy = x + across[0] * s * width / 2, y + across[1] * s * width / 2
        size = (length, 0.06, 0.16) if axis == "X" else (0.06, length, 0.16)
        box(size, (sx, sy, z + h - 0.12), color, bevel=0.01)
    if belt:
        size = (length - 0.1, width - 0.06, 0.05) if axis == "X" else (width - 0.06, length - 0.1, 0.05)
        box(size, (x, y, z + h - 0.05), "rubber", bevel=0.015)
        for e in (-1, 1):
            p = (x + along[0] * e * (length / 2 - 0.05), y + along[1] * e * (length / 2 - 0.05), z + h - 0.025)
            cyl(0.06, width - 0.04, p, "steel_light", axis="Y" if axis == "X" else "X", verts=14)
    if rollers:
        n = int(length / 0.16) if not belt else 0
        for i in range(n):
            t = -length / 2 + (i + 0.5) * length / n
            p = (x + along[0] * t, y + along[1] * t, z + h - 0.04)
            cyl(0.035, width - 0.04, p, "steel_light", axis="Y" if axis == "X" else "X", verts=10, bevel=0.0)
    nl = max(2, int(length / 1.2) + 1)
    for i in range(nl):
        t = -length / 2 + 0.1 + i * (length - 0.2) / (nl - 1)
        for s in (-1, 1):
            lx = x + along[0] * t + across[0] * s * (width / 2 - 0.03)
            ly = y + along[1] * t + across[1] * s * (width / 2 - 0.03)
            box((0.05, 0.05, h - 0.12), (lx, ly, z), "steel_dark", bevel=0.006)
        a = (x + along[0] * t - across[0] * width / 2, y + along[1] * t - across[1] * width / 2, z + 0.15)
        b = (x + along[0] * t + across[0] * width / 2, y + along[1] * t + across[1] * width / 2, z + 0.15)
        rod(a, b, 0.018, "steel_dark", verts=6)


def output_bay(w, h0=0.16, length=0.9, width=0.8):
    """Short roller stub on the +X edge where products leave the machine."""
    roller_conveyor(length, (w / 2 - length / 2 - 0.02, 0, h0), width=width, h=0.7, color="steel")
    box((0.04, width + 0.1, 0.18), (w / 2 - 0.04, 0, h0 + 0.58), "green", bevel=0.01)


def robot_arm(pos, yaw=0.0, reach=1.4, color="orange", pose=0.5, gripper="claw"):
    """Six-axis style arm: base, turntable, upper and lower arm with joints, wrist and tool."""
    x, y, z = pos
    cyl(0.32, 0.12, (x, y, z), "steel_dark", verts=24)
    cyl(0.27, 0.32, (x, y, z + 0.12), color, verts=24)
    box((0.36, 0.38, 0.3), (x, y, z + 0.38), color, bevel=0.06, rz=yaw)
    c, s = math.cos(yaw), math.sin(yaw)
    sh = Vector((x, y, z + 0.62))
    up = reach * 0.55
    el = sh + Vector((c * up * 0.35, s * up * 0.35, up * (0.95 - pose * 0.2)))
    wr = el + Vector((c * reach * 0.6, s * reach * 0.6, -reach * 0.25 * pose))
    tip = wr + Vector((c * 0.12, s * 0.12, -0.22))
    side = Vector((-s, c, 0)) * 0.19
    for k in (-1, 1):
        cyl(0.15, 0.1, tuple(sh + side * k), "steel_dark", axis="Y", verts=18) if abs(s) > 0.7 else None
    for p in (sh, el):
        sphere(0.15, tuple(p), "steel_dark", segs=18)
    beam(tuple(sh), tuple(el), 0.2, color)
    beam(tuple(el), tuple(wr), 0.15, color)
    cyl(0.12, 0.05, tuple(el + side * 0.75), "steel_light", axis="Y" if abs(c) > 0.7 else "X", verts=16)
    sphere(0.09, tuple(wr), "steel_dark", segs=14)
    rod(tuple(wr), tuple(tip), 0.06, "steel_light", verts=12)
    if gripper == "claw":
        for k in (-1, 1):
            box((0.04, 0.04, 0.16), tuple(tip + side * 0.4 * k - Vector((0, 0, 0.14))), "steel_dark", bevel=0.005)
    elif gripper == "weld":
        rod(tuple(tip), tuple(tip + Vector((c * 0.12, s * 0.12, -0.18))), 0.025, "copper", verts=8)
    elif gripper == "suction":
        cyl(0.12, 0.04, tuple(tip - Vector((0, 0, 0.06))), "black", verts=14)
    # cable loom
    pipe([tuple(sh + Vector((0, 0, 0.2)) - side * 0.6), tuple(el - side * 0.6 + Vector((0, 0, 0.1)))], 0.025, "black", flanges=False)


def gantry(w, d, h, pos, color="yellow", trolley_at=0.5):
    """Overhead gantry crane covering w x d with a hook."""
    x, y, z = pos
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.24, 0.24, h), (x + sx * (w / 2 - 0.12), y + sy * (d / 2 - 0.12), z), color, bevel=0.02)
    for sy in (-1, 1):                                                         # runways along X
        box((w, 0.26, 0.36), (x, y + sy * (d / 2 - 0.12), z + h - 0.36), color, bevel=0.03)
    bx = x - w / 2 + 0.3 + trolley_at * (w - 0.6)
    box((0.5, d - 0.1, 0.4), (bx, y, z + h), color, bevel=0.04)
    for sy in (-1, 1):
        box((0.6, 0.3, 0.3), (bx, y + sy * (d / 2 - 0.15), z + h - 0.05), "steel_dark", bevel=0.02)
    box((0.7, 0.6, 0.35), (bx, y, z + h - 0.3), "steel_dark", bevel=0.03)
    for k in (-1, 1):
        rod((bx + k * 0.08, y, z + h - 0.3), (bx + k * 0.08, y, z + h * 0.45), 0.012, "black", verts=6)
    box((0.3, 0.22, 0.25), (bx, y, z + h * 0.45 - 0.25), "orange", bevel=0.03)
    torus(0.08, 0.02, (bx, y, z + h * 0.45 - 0.35), "steel_dark", axis="Y", segs=12)


def hopper(pos, top=1.0, bottom=0.3, h=0.9, color="steel", legs=0.0):
    """Square hopper (wide top) standing on optional legs."""
    x, y, z = pos
    if legs > 0:
        for sx in (-1, 1):
            for sy in (-1, 1):
                box((0.08, 0.08, legs + h), (x + sx * top * 0.45, y + sy * top * 0.45, z), "steel_dark", bevel=0.01)
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=bottom * 0.707, radius2=top * 0.707, depth=h,
                                    location=(x, y, z + legs + h / 2), rotation=(0, 0, math.pi / 4))
    _finish(bpy.context.active_object, color, 0.01)
    box((top + 0.06, top + 0.06, 0.08), (x, y, z + legs + h), "steel_dark", bevel=0.01)


def tank(r, h, pos, color="white", top="dome", bottom="flat", rings=2, ladder_side=None, legs=0.0,
         nozzles=True, band=None, verts=32):
    """Vertical tank with optional legs, cone bottom, stiffening rings, top fittings and a ladder."""
    x, y, z = pos
    z0 = z
    if legs > 0:
        leg_h = legs + (r * 0.8 if bottom == "cone" else 0.0) + 0.05
        for i in range(4):
            a = math.pi / 4 + i * math.pi / 2
            lx, ly = x + math.cos(a) * r * 0.8, y + math.sin(a) * r * 0.8
            box((0.1, 0.1, leg_h), (lx, ly, z), "steel_dark", bevel=0.01)
            box((0.2, 0.2, 0.02), (lx, ly, z), "steel_dark", bevel=0.004)                 # foot plate
        for i in range(4):                                                                # bracing ring
            a0, a1 = math.pi / 4 + i * math.pi / 2, math.pi / 4 + (i + 1) * math.pi / 2
            rod((x + math.cos(a0) * r * 0.8, y + math.sin(a0) * r * 0.8, z + legs * 0.4),
                (x + math.cos(a1) * r * 0.8, y + math.sin(a1) * r * 0.8, z + legs * 0.4), 0.025, "steel_dark", verts=6)
        z0 = z + legs
    if bottom == "cone":
        cone(r * 0.18, r, r * 0.8, (x, y, z0), color, verts=verts)
        cyl(r * 0.12, 0.2, (x, y, z0 - 0.2), "steel_dark", verts=12)
        z0 += r * 0.8
    cyl(r, h, (x, y, z0), color, verts=verts, bevel=0.03)
    for i in range(rings):
        zz = z0 + (i + 1) * h / (rings + 1)
        cyl(r * 1.025, 0.06, (x, y, zz - 0.03), band or "steel_light", verts=verts, bevel=0.01)
    ztop = z0 + h
    if top == "dome":
        dome(r, (x, y, ztop - 0.012), color, segs=verts, squash=0.45)
        ztop += r * 0.45
    elif top == "cone":
        cone(r, r * 0.15, r * 0.4, (x, y, ztop - 0.012), color, verts=verts)
        ztop += r * 0.4
    elif top == "flat":
        cyl(r * 1.02, 0.06, (x, y, ztop), "steel_light", verts=verts, bevel=0.01)
        ztop += 0.06
    if h > 0.8 and r > 0.3:
        a = (ladder_side if ladder_side is not None else 0.0) + 1.0
        px, py = x + math.cos(a) * (r + 0.004), y + math.sin(a) * (r + 0.004)
        box((0.012, 0.22, 0.14), (px, py, z0 + h * 0.55), "offwhite", bevel=0.002, rz=a)        # name plate
        for k in (-1, 1):
            cyl(0.012, 0.01, (px + math.cos(a) * 0.006 - math.sin(a) * k * 0.09, py + math.sin(a) * 0.006 + math.cos(a) * k * 0.09,
                              z0 + h * 0.55 + 0.12), "steel_dark", axis="X" if abs(math.cos(a)) > 0.7 else "Y", verts=6, bevel=0.0)
    if nozzles:
        cyl(r * 0.18, 0.25, (x, y, ztop - 0.05), "steel_light", verts=14)
        flange((x, y, ztop + 0.18), r * 0.18, "Z")
        rho = math.hypot(r * 0.45, r * 0.2) / r                                           # side nozzle sits on the roof surface
        if top == "dome":
            zs = ztop - r * 0.45 + r * 0.45 * math.sqrt(1 - rho * rho)
        elif top == "cone":
            zs = ztop - r * 0.4 + r * 0.4 * (1 - rho) / 0.85
        else:
            zs = ztop
        cyl(0.12, 0.1, (x + r * 0.45, y + r * 0.2, zs - 0.03), "steel_dark", verts=12)
        cyl(0.14, 0.025, (x + r * 0.45, y + r * 0.2, zs + 0.07), "steel_dark", verts=12, bevel=0.004)   # flange
    if ladder_side is not None:
        a = ladder_side
        lx, ly = x + math.cos(a) * (r + 0.12), y + math.sin(a) * (r + 0.12)
        top = z0 + h + 0.2
        ladder((lx, ly, z), top - z, angle=a, cage=top - z > 2.5)
        zz = max(z0, z + 0.6) + 0.4
        while zz < top - 0.2:                                                             # wall brackets
            rod((lx, ly, zz), (x + math.cos(a) * (r - 0.02), y + math.sin(a) * (r - 0.02), zz), 0.02, "steel_dark", verts=6)
            zz += 1.2
        roof_railing((x, y, z0 + h), r * 0.96, a)                                         # the ladder leads onto a guarded roof
    return ztop


def roof_railing(pos, rr, gap_a, gap=0.35, color="yellow"):
    """Guard rail round a tank roof, open where the ladder arrives (angle gap_a)."""
    x, y, z = pos
    angs = [gap_a + gap, gap_a - gap] + [k * math.pi / 4 for k in range(8)]
    for b in angs:
        dd = math.atan2(math.sin(b - gap_a), math.cos(b - gap_a))
        if abs(dd) < gap - 1e-6:
            continue
        rod((x + math.cos(b) * rr, y + math.sin(b) * rr, z), (x + math.cos(b) * rr, y + math.sin(b) * rr, z + 0.95), 0.018, color, verts=6)
    for zz in (z + 0.5, z + 0.95):
        _rail_arc(x, y, zz, rr, gap_a, gap, color, t=0.018, segs=24)


def hvessel(r, length, pos, color="white", axis="X", saddles=True):
    """Horizontal pressure vessel on saddles; pos is the floor centre."""
    x, y, z = pos
    zc = z + r + (0.3 if saddles else 0)
    cyl(r, length, (x, y, zc), color, axis=axis, verts=28)
    for e in (-1, 1):
        p = (x + e * length / 2, y, zc) if axis == "X" else (x, y + e * length / 2, zc)
        sphere(r, p, color, segs=24)
    if saddles:
        for e in (-0.3, 0.3):
            p = (x + e * length, y, z) if axis == "X" else (x, y + e * length, z)
            box((0.2 if axis == "X" else r * 1.6, r * 1.6 if axis == "X" else 0.2, 0.3 + r * 0.5), p, "steel_dark", bevel=0.02)
    cyl(r * 0.2, 0.2, (x, y, zc + r - 0.05), "steel_light", verts=12)
    for i in range(3):
        t = -length / 3 + i * length / 3
        p = (x + t, y, zc) if axis == "X" else (x, y + t, zc)
        cyl(r * 1.03, 0.05, p, "steel_light", axis=axis, verts=28, bevel=0.005)
    return zc + r


def chimney(pos, r=0.25, h=4.0, color="steel_light", bands=True):
    x, y, z = pos
    cyl(r * 1.3, 0.4, pos, "steel_dark", verts=20)
    cyl(r, h, (x, y, z + 0.4), color, verts=20, r2=r * 0.85)
    if bands:
        cyl(r * 0.92, 0.35, (x, y, z + h - 0.25), "red", verts=20, bevel=0.005)
        cyl(r * 0.9, 0.3, (x, y, z + h - 0.65), "white", verts=20, bevel=0.005)
    torus(r * 0.86, 0.03, (x, y, z + h + 0.4), "steel_dark", segs=20)


def _rail_arc(x, y, z, rr, gap_a, gap, color, t=0.02, segs=24):
    """Ring railing made of straight pieces, open over +-gap around angle gap_a."""
    for k in range(segs):
        a0, a1 = k * 2 * math.pi / segs, (k + 1) * 2 * math.pi / segs
        mid = (a0 + a1) / 2
        d = math.atan2(math.sin(mid - gap_a), math.cos(mid - gap_a))
        if abs(d) < gap:
            continue
        rod((x + math.cos(a0) * rr, y + math.sin(a0) * rr, z), (x + math.cos(a1) * rr, y + math.sin(a1) * rr, z), t, color, verts=6)


def column(pos, r=0.35, h=5.0, color="stainless", trays=6, platforms=2, ladder_a=math.pi):
    """Distillation column with tray rings, ring platforms, an outside ladder that
    reaches every platform over a landing (gap in the railing there) and a top flange."""
    x, y, z = pos
    cyl(r * 1.15, 0.5, pos, "concrete", verts=20)
    cyl(r, h, (x, y, z + 0.5), color, verts=24)
    dome(r, (x, y, z + 0.5 + h), color, segs=24, squash=0.6)
    for i in range(trays):
        cyl(r * 1.04, 0.04, (x, y, z + 0.5 + (i + 1) * h / (trays + 1)), "steel_light", verts=24, bevel=0.005)
    R = r + 0.4                                       # platform radius
    lr = R + 0.18                                     # ladder distance from the axis
    lx, ly = x + math.cos(ladder_a) * lr, y + math.sin(ladder_a) * lr
    top_z = z
    for k in range(platforms):
        zz = z + 0.5 + (k + 1) * h / (platforms + 1)
        top_z = zz
        cyl(R, 0.05, (x, y, zz), "steel", verts=24, bevel=0.005)
        for k2 in range(6):                           # brackets under the deck
            a = k2 * math.pi / 3 + 0.3
            rod((x + math.cos(a) * r, y + math.sin(a) * r, zz - 0.35), (x + math.cos(a) * (R - 0.05), y + math.sin(a) * (R - 0.05), zz), 0.025, "steel_dark", verts=6)
        # landing between the deck and the ladder
        box((0.3, 0.34, 0.05), (x + math.cos(ladder_a) * (R + 0.08), y + math.sin(ladder_a) * (R + 0.08), zz), "steel", bevel=0.005, rz=ladder_a)
        _rail_arc(x, y, zz + 1.0, R - 0.03, ladder_a, 0.32, "yellow", t=0.022)
        _rail_arc(x, y, zz + 0.5, R - 0.03, ladder_a, 0.32, "yellow", t=0.016)
        for k2 in range(6):
            a = k2 * math.pi / 3 + ladder_a + math.pi / 6
            box((0.04, 0.04, 1.0), (x + math.cos(a) * (R - 0.03), y + math.sin(a) * (R - 0.03), zz + 0.05), "yellow", bevel=0.005)
    ladder((lx, ly, z), top_z - z + 0.05, angle=ladder_a, cage=True)
    return z + 0.5 + h + r * 0.6


def heat_exchanger(pos, length=1.6, r=0.22, axis="X"):
    hvessel(r, length, pos, "steel_light", axis=axis)
    x, y, z = pos
    for e in (-1, 1):
        p = (x + e * length * 0.3, y, z + 0.3 + 2 * r) if axis == "X" else (x, y + e * length * 0.3, z + 0.3 + 2 * r)
        cyl(0.07, 0.2, p, "steel_light", verts=10)
        flange((p[0], p[1], p[2] + 0.2), 0.07, "Z")


def furnace_box(w, d, h, pos, color="steel_dark", door_side="+X", glow=True):
    """Brick-lined furnace: steel shell, refractory lip, glowing door slot, burner nozzles."""
    x, y, z = pos
    box((w, d, h), pos, color, bevel=0.05)
    box((w + 0.06, d + 0.06, 0.12), (x, y, z + h - 0.12), "steel", bevel=0.02)
    for i in range(int(w / 0.5)):
        box((0.06, d + 0.03, h - 0.2), (x - w / 2 + (i + 0.5) * w / int(w / 0.5), y, z + 0.05), "steel", bevel=0.01)
    if door_side == "+X":
        box((0.06, d * 0.6, h * 0.45), (x + w / 2 + 0.02, y, z + h * 0.2), "brick", bevel=0.01)
        if glow:
            box((0.04, d * 0.45, h * 0.25), (x + w / 2 + 0.05, y, z + h * 0.28), "glow", bevel=0.005)
    for k in (-1, 1):
        cyl(0.07, 0.3, (x - w * 0.2, y + k * (d / 2 + 0.15), z + h * 0.35), "steel_light", axis="Y", verts=10)
        cyl(0.11, 0.1, (x - w * 0.2, y + k * (d / 2 + 0.28), z + h * 0.35), "red", axis="Y", verts=12)


def pallet(pos, color="wood"):
    """Euro pallet 1.2 x 0.8 m (along X), top at pos.z + 0.144."""
    x, y, z = pos
    for sx in (-0.5, 0, 0.5):
        for sy in (-0.35, 0, 0.35):
            box((0.14, 0.1, 0.08), (x + sx, y + sy, z + 0.022), color, bevel=0.005)
    for sy in (-0.35, 0, 0.35):
        box((1.2, 0.1, 0.022), (x, y + sy, z), color, bevel=0.003)
        box((1.2, 0.1, 0.022), (x, y + sy, z + 0.102), color, bevel=0.003)
    for i in range(5):
        box((0.1 if i % 2 else 0.14, 0.8, 0.022), (x - 0.5 + i * 0.25, y, z + 0.122), color, bevel=0.003)
    return z + 0.144


def crates(pos, nx=2, ny=2, nz=1, size=(0.55, 0.38, 0.3), color="cardboard"):
    x, y, z = pos
    for i in range(nx):
        for j in range(ny):
            for k in range(nz):
                cx = x - (nx - 1) * size[0] / 2 + i * size[0]
                cy = y - (ny - 1) * size[1] / 2 + j * size[1]
                box((size[0] - 0.02, size[1] - 0.02, size[2]), (cx, cy, z + k * size[2]), color, bevel=0.012)
                box((size[0] - 0.02, 0.05, 0.004), (cx, cy, z + (k + 1) * size[2] - 0.002), "beige", bevel=0.0)
                if j == 0:
                    box((size[0] * 0.3, 0.004, size[2] * 0.3), (cx - size[0] * 0.18, cy - size[1] / 2 + 0.009, z + k * size[2] + size[2] * 0.45),
                        "white", bevel=0.0)


def barrel(pos, color="blue", r=0.29, h=0.88):
    x, y, z = pos
    cyl(r, h, pos, color, verts=20, bevel=0.015)
    for zz in (0.3, 0.6):
        cyl(r * 1.02, 0.03, (x, y, z + h * zz), color, verts=20, bevel=0.005)
    cyl(r * 0.92, 0.01, (x, y, z + h), "steel_dark", verts=20, bevel=0.0)
    cyl(0.04, 0.02, (x + r * 0.5, y, z + h), "steel_light", verts=8)


def gas_bottle(pos, color="green", r=0.11, h=1.3):
    x, y, z = pos
    cyl(r, h - r, pos, color, verts=14)
    dome(r, (x, y, z + h - r), color, segs=14, squash=0.9)
    cyl(0.03, 0.12, (x, y, z + h - r * 0.1), "steel_light", verts=8)


def coil(pos, r=0.45, w=0.5, color="steel_light", axis="Y"):
    """Metal coil lying on a saddle."""
    x, y, z = pos
    box((0.5 if axis == "Y" else 0.6, 0.6 if axis == "Y" else 0.5, 0.1), (x, y, z), "steel_dark", bevel=0.01)
    cyl(r, w, (x, y, z + r + 0.05), color, axis=axis, verts=28, bevel=0.02)
    cyl(r * 0.35, w + 0.01, (x, y, z + r + 0.05), "graphite", axis=axis, verts=20, bevel=0.0)


def ingots(pos, color="steel_light", nx=3, ny=2, layers=2, size=(0.32, 0.12, 0.08)):
    x, y, z = pos
    for k in range(layers):
        rot = k % 2
        for i in range(nx):
            for j in range(ny):
                if rot:
                    p = (x - (ny - 1) * 0.14 / 2 * 0 + (j - (ny - 1) / 2) * size[0] * 1.05, y + (i - (nx - 1) / 2) * size[1] * 1.3, z + k * size[2])
                    box((size[0], size[1], size[2]), p, color, bevel=0.015, rz=0)
                else:
                    p = (x + (i - (nx - 1) / 2) * size[1] * 1.3, y + (j - (ny - 1) / 2) * size[0] * 1.05, z + k * size[2])
                    box((size[1], size[0], size[2]), p, color, bevel=0.015)


def sheet_stack(pos, w=1.0, d=0.8, n=6, color="steel_light"):
    x, y, z = pos
    for i in range(n):
        box((w, d, 0.022), (x, y, z + i * 0.026), color, bevel=0.004)


def tube_rack(pos, length=1.6, n=6, r=0.06, color="steel_light"):
    x, y, z = pos
    for s in (-1, 1):
        box((0.08, 0.6, 0.52), (x + s * length * 0.35, y, z), "steel_dark", bevel=0.01)
    for i in range(n):
        row = i // 3
        cyl(r, length, (x, y - 0.18 + (i % 3) * 0.18, z + 0.56 + row * r * 1.95), color, axis="X", verts=12, bevel=0.0)


def spool(pos, r=0.22, w=0.3, color="copper", axis="Y"):
    x, y, z = pos
    cyl(r * 0.7, w, pos, color, axis=axis, verts=20)
    for e in (-1, 1):
        p = (x, y + e * w / 2, z) if axis == "Y" else (x + e * w / 2, y, z)
        cyl(r, 0.03, p, "steel_dark", axis=axis, verts=20, bevel=0.004)


def bench(pos, w=1.4, d=0.7, color="offwhite", rz=0.0, items=True):
    """Work bench with tool shelf and lamp."""
    x, y, z = pos
    box((w, d, 0.05), (x, y, z + 0.85), "wood_light" if color == "wood" else color, bevel=0.01, rz=rz)
    c, s = math.cos(rz), math.sin(rz)
    for sx in (-1, 1):
        for sy in (-1, 1):
            lx, ly = sx * (w / 2 - 0.05), sy * (d / 2 - 0.05)
            box((0.05, 0.05, 0.85), (x + lx * c - ly * s, y + lx * s + ly * c, z), "steel_dark", bevel=0.005)
    ly = d / 2 - 0.04
    box((w, 0.03, 0.6), (x - ly * -s, y + ly * c, z + 0.9), "steel_light", bevel=0.005, rz=rz)
    if items:
        box((0.3, 0.2, 0.12), (x - w * 0.25 * c, y - w * 0.25 * s, z + 0.9), "steel", bevel=0.01, rz=rz)
        cyl(0.05, 0.4, (x + w * 0.3 * c + 0.15 * -s, y + w * 0.3 * s, z + 0.9), "steel_dark", verts=8)


def chair(pos):
    x, y, z = pos
    cyl(0.2, 0.06, (x, y, z), "black", verts=10)
    cyl(0.025, 0.45, (x, y, z), "steel_dark", verts=6)
    cyl(0.2, 0.06, (x, y, z + 0.45), "blue_dark", verts=14)


def fence_panel(a, b, h=1.6, color="yellow"):
    """Safety fence (posts, frame and mesh infill) between two floor points."""
    a3, b3 = Vector((a[0], a[1], a[2])), Vector((b[0], b[1], b[2]))
    seg = b3 - a3
    ang = math.atan2(seg.y, seg.x)
    n = max(1, int(math.ceil(seg.length / 1.4)))
    for i in range(n + 1):
        p = a3 + seg * (i / n)
        box((0.06, 0.06, h), tuple(p), color, bevel=0.008)
        box((0.16, 0.16, 0.015), tuple(p), "steel_dark", bevel=0.003)
        for k in (-1, 1):
            bolt((p.x + k * 0.055, p.y - k * 0.055, p.z + 0.015), r=0.01)
    mid = (a3 + b3) / 2
    nrm = Vector((-math.sin(ang), math.cos(ang), 0)) * 0.009
    if seg.length > 1.0:                                                          # "no entry" sign on the mesh
        box((0.24, 0.006, 0.18), (mid.x - nrm.x, mid.y - nrm.y, mid.z + 1.0), "yellow", bevel=0.0, rz=ang)
        box((0.1, 0.007, 0.1), (mid.x - nrm.x * 1.1, mid.y - nrm.y * 1.1, mid.z + 1.04), "black", bevel=0.0, rz=ang)
    box((seg.length, 0.012, 0.3), (mid.x, mid.y, mid.z + 0.05), "steel", bevel=0.0, rz=ang)
    m = max(2, int(seg.length / 0.12))
    for i in range(m):
        p = a3 + seg * ((i + 0.5) / m)
        box((0.012, 0.012, h - 0.45), (p.x, p.y, p.z + 0.35), "steel_light", bevel=0.0)
    for hh in (0.35, h - 0.1):
        box((seg.length, 0.035, 0.035), (mid.x, mid.y, mid.z + hh), color, bevel=0.005, rz=ang)


def cable_tray(points, z, w=0.3):
    for a, b in zip(points, points[1:]):
        a3, b3 = Vector((a[0], a[1], z)), Vector((b[0], b[1], z))
        seg = b3 - a3
        mid = (a3 + b3) / 2
        ang = math.atan2(seg.y, seg.x)
        box((seg.length + w, w, 0.02), tuple(mid), "steel_light", bevel=0.0, rz=ang)
        for s in (-1, 1):
            off = Vector((-math.sin(ang), math.cos(ang), 0)) * s * w / 2
            box((seg.length + w, 0.015, 0.08), tuple(mid + off), "steel_light", bevel=0.0, rz=ang)
        box((seg.length, w * 0.8, 0.04), tuple(mid + Vector((0, 0, 0.02))), "black", bevel=0.01, rz=ang)


def duct(points, size=0.4, color="steel_light"):
    """Rectangular air duct with joints."""
    for a, b in zip(points, points[1:]):
        beam(a, b, size, color)
    for p in points[1:-1]:
        box((size * 1.05, size * 1.05, size * 1.05), (p[0], p[1], p[2] - size * 0.525), color, bevel=0.02)


def fan_unit(pos, size=0.8, color="offwhite"):
    """Roof fan filter unit."""
    x, y, z = pos
    box((size, size, 0.25), pos, color, bevel=0.03)
    cyl(size * 0.36, 0.06, (x, y, z + 0.25), "steel_dark", verts=24)
    for i in range(4):
        box((size * 0.7, 0.025, 0.02), (x, y, z + 0.31), "steel_light", bevel=0.0, rz=i * math.pi / 4)


def press_frame(w, d, h, pos, color="blue", ram_color="steel_light", glow=False):
    """C-frame / column hydraulic press with cylinders on top."""
    x, y, z = pos
    box((w, d, 0.5), pos, color, bevel=0.05)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.09, h - 0.5, (x + sx * (w / 2 - 0.15), y + sy * (d / 2 - 0.15), z + 0.5), "steel_light", verts=16)
    box((w, d, 0.55), (x, y, z + h - 0.05), color, bevel=0.05)
    box((w - 0.4, d - 0.4, 0.25), (x, y, z + h * 0.55), ram_color, bevel=0.03)
    box((w - 0.45, d - 0.45, 0.1), (x, y, z + 0.5), "steel_dark", bevel=0.01)
    if glow:
        box((w - 0.6, d - 0.6, 0.04), (x, y, z + 0.6), "glow", bevel=0.005)
    cyl(0.22, 0.6, (x, y, z + h + 0.5), "steel", verts=20)
    for sx in (-1, 1):
        cyl(0.12, 0.45, (x + sx * w * 0.28, y, z + h + 0.5), "steel", verts=16)
    rod((x, y, z + h + 1.1), (x, y, z + h * 0.8), 0.06, "steel_light")


def lathe_cnc(w, d, h, pos, color="white", door_glass=True):
    """Closed CNC machining centre with sliding door window and chip conveyor."""
    x, y, z = pos
    box((w, d, h), pos, color, bevel=0.06)
    box((w * 0.55, 0.03, h * 0.55), (x - w * 0.1, y - d / 2 - 0.01, z + h * 0.25), "steel_light", bevel=0.01)
    if door_glass:
        box((w * 0.42, 0.03, h * 0.38), (x - w * 0.1, y - d / 2 - 0.025, z + h * 0.33), "glass_light", bevel=0.005)
    box((w * 0.18, 0.12, h * 0.4), (x + w * 0.34, y - d / 2 - 0.02, z + h * 0.35), "graphite", bevel=0.02)
    box((w * 0.12, 0.02, h * 0.18), (x + w * 0.34, y - d / 2 - 0.085, z + h * 0.53), "screen", bevel=0.003)
    box((w * 0.9, d * 0.15, 0.06), (x, y, z + h), "blue", bevel=0.01)
    stack_light((x + w / 2 - 0.12, y + d / 2 - 0.12, z + h))
    box((0.4, d * 0.5, h * 0.35), (x - w / 2 - 0.2, y, z), "steel", bevel=0.02)


def sign(pos, w=0.6, h=0.3, color="blue", facing="-Y"):
    x, y, z = pos
    if facing[1] == "Y":
        box((w, 0.03, h), pos, color, bevel=0.01)
        box((w * 0.7, 0.035, h * 0.2), (x, y, z + h * 0.4), "white", bevel=0.0)
    else:
        box((0.03, w, h), pos, color, bevel=0.01)
        box((0.035, w * 0.7, h * 0.2), (x, y, z + h * 0.4), "white", bevel=0.0)


def extinguisher(pos):
    x, y, z = pos
    cyl(0.07, 0.45, pos, "red", verts=12)
    dome(0.07, (x, y, z + 0.45), "red", segs=12)
    box((0.03, 0.1, 0.05), (x, y, z + 0.5), "black", bevel=0.0)
