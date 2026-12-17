"""Shared part-level helpers for the factory models: contact graph and settling.

build_factory_models.py calls settle() after a model's parts are made and
before they are joined: any loose group of parts that hovers up to MAX_DROP
above something below it is lowered onto it (goods a little above a belt,
stacked boxes with a gap). Bigger gaps are real modelling errors and are left
for check_models.py to report.
"""

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

TOL = 0.01
MAX_DROP = 0.06


class Part:
    def __init__(self, obj, dg):
        ev = obj.evaluated_get(dg)
        me = ev.to_mesh()
        mw = obj.matrix_world
        self.verts = [mw @ v.co for v in me.vertices]
        self.polys = [tuple(p.vertices) for p in me.polygons]
        ev.to_mesh_clear()
        self.name = obj.get("src", obj.name)
        e = obj.get("ends")
        self.ends = [Vector(e[0:3]), Vector(e[3:6])] if e is not None else []
        self.radius = float(obj.get("radius", 0.0))
        self.bvh = BVHTree.FromPolygons(self.verts, self.polys, epsilon=0.0)
        xs = [v.x for v in self.verts]
        ys = [v.y for v in self.verts]
        zs = [v.z for v in self.verts]
        self.lo = Vector((min(xs), min(ys), min(zs)))
        self.hi = Vector((max(xs), max(ys), max(zs)))
        self.size = self.hi - self.lo

    def bottom_points(self, n=40):
        """Centres of the downward faces near the part's bottom (boxes have no vertex there)."""
        pts = []
        for poly in self.polys:
            vs = [self.verts[i] for i in poly]
            c = sum(vs, Vector()) / len(vs)
            if c.z < self.lo.z + 0.02:
                pts.append(c)
                for v in vs:                       # and halfway to each corner
                    pts.append((c + v) / 2)
        return pts[:: max(1, len(pts) // n)]

    def near_box(self, o, tol):
        return all(self.lo[i] - tol <= o.hi[i] and o.lo[i] - tol <= self.hi[i] for i in range(3))


def _sample(verts, n=160):
    if len(verts) <= n:
        return verts
    step = len(verts) / n
    return [verts[int(i * step)] for i in range(n)]


def _min_dist(a, b):
    best = 1e9
    for v in _sample(a.verts):
        hit = b.bvh.find_nearest(v)
        if hit[0] is not None and hit[3] < best:
            best = hit[3]
            if best < TOL:
                break
    return best


def _inside(p, v):
    """Signed: is point v inside part p (closed mesh)? Uses nearest-face normal."""
    loc, nor, _i, dist = p.bvh.find_nearest(v)
    if loc is None:
        return False, 0.0
    return (v - loc).dot(nor) < -1e-5, dist



def parts_in_scene():
    dg = bpy.context.evaluated_depsgraph_get()
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    return objs, [Part(o, dg) for o in objs]


def contact_graph(parts):
    n = len(parts)
    adj = [set() for _ in range(n)]
    for i in range(n):
        for j in range(i + 1, n):
            a, b = parts[i], parts[j]
            if not a.near_box(b, TOL):
                continue
            if a.bvh.overlap(b.bvh) or _min_dist(a, b) < TOL or _min_dist(b, a) < TOL:
                adj[i].add(j)
                adj[j].add(i)
    return adj


def components(adj):
    n = len(adj)
    comp = [-1] * n
    comps = []
    for s in range(n):
        if comp[s] >= 0:
            continue
        stack, members = [s], []
        comp[s] = len(comps)
        while stack:
            k = stack.pop()
            members.append(k)
            for m in adj[k]:
                if comp[m] < 0:
                    comp[m] = len(comps)
                    stack.append(m)
        comps.append(members)
    return comps


def settle(max_drop=MAX_DROP, rounds=14):
    """Lower loose part groups that hover a little above what is under them."""
    moved = 0
    for _ in range(rounds):
        objs, parts = parts_in_scene()
        comps = components(contact_graph(parts))
        if len(comps) <= 1:
            break
        changed = False
        for c in sorted(comps, key=lambda c: min(parts[k].lo.z for k in c)):
            lo = min(parts[k].lo.z for k in c)
            if lo <= TOL:
                continue
            others = [k for k in range(len(parts)) if k not in set(c)]
            best = None
            for k in c:
                p = parts[k]
                low = [v for v in p.verts if v.z < p.lo.z + 0.02] or p.verts
                low = low[:: max(1, len(low) // 60)] + p.bottom_points()
                for v in low:
                    for o in others:
                        q = parts[o]
                        if not (q.lo.x - 0.001 <= v.x <= q.hi.x + 0.001 and q.lo.y - 0.001 <= v.y <= q.hi.y + 0.001):
                            continue
                        if q.lo.z > v.z + 0.001:
                            continue
                        hit = q.bvh.ray_cast(v + Vector((0, 0, 0.0005)), Vector((0, 0, -1)), max_drop + 0.001)
                        if hit[0] is not None and (best is None or hit[3] < best):
                            best = hit[3]
            if best is None and lo <= max_drop:
                best = lo                      # drop onto the floor
            if best is not None and TOL * 0.5 < best <= max_drop:
                for k in c:
                    objs[k].location.z -= best + 0.002     # sink 2 mm so the contact is solid
                moved += 1
                changed = True
        bpy.context.view_layer.update()
        if not changed:
            break
    return moved
