"""Closes small gaps in finished .glb files: pieces that float a few
centimetres next to the rest of the model (a strip curtain that stops short of
its frame, a panel that hovers over its sill) are stretched or moved until they
touch. Larger gaps are left alone and reported.

    blender --background --factory-startup --python tools/blender/fix_glb.py -- [--max-gap 0.06] in.glb out.glb [in.glb out.glb ...]

Only loose pieces that touch nothing at all are changed, and only along z:
a piece hanging under something gets its top stretched up, a piece standing
over something is moved down. Run check_glb.py afterwards.
"""

import os
import sys

import bpy
from mathutils import Vector


sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tidy import TOL, components, contact_graph, parts_in_scene  # noqa: E402
import check_glb  # noqa: E402


def _ray_gap(parts, comp, others, up: bool) -> float:
    """Shortest free distance straight up (or down) from the piece's
    top (bottom) vertices to any other part."""
    d = Vector((0, 0, 1 if up else -1))
    best = 99.0
    for k in comp:
        p = parts[k]
        edge = p.hi.z if up else p.lo.z
        for v in p.verts:
            if abs(v.z - edge) > 1e-4:
                continue
            o = v + d * 0.0005
            for j in others:
                hit = parts[j].bvh.ray_cast(o, d, best)
                if hit[0] is not None and hit[3] < best:
                    best = hit[3]
    return best


def fix(src: str, dst: str, max_gap: float) -> tuple:
    check_glb.load(src)
    objs, parts = parts_in_scene()
    adj = contact_graph(parts)
    comps = components(adj)
    grounded = [any(parts[k].lo.z <= TOL for k in c) for c in comps]
    fixed = left = 0
    for ci, comp in enumerate(comps):
        if grounded[ci]:
            continue
        others = [k for k in range(len(parts)) if k not in comp]
        down = _ray_gap(parts, comp, others, False)
        up = _ray_gap(parts, comp, others, True)
        if down <= max_gap and down <= up:
            for k in comp:
                objs[k].location.z -= down + 0.001
            fixed += 1
        elif up <= max_gap:
            for k in comp:
                me = objs[k].data
                top = max(v.co.z for v in me.vertices)
                for v in me.vertices:
                    if abs(v.co.z - top) < 1e-4:
                        v.co.z += up + 0.001
            fixed += 1
        else:
            left += 1
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    os.makedirs(os.path.dirname(dst) or ".", exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=False, export_apply=True)
    return fixed, left


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    gap = 0.06
    if "--max-gap" in args:
        i = args.index("--max-gap")
        gap = float(args[i + 1])
        del args[i:i + 2]
    for k in range(0, len(args) - 1, 2):
        f, l = fix(args[k], args[k + 1], gap)
        for _ in range(3):              # a moved piece may now rest on another loose one
            f2, l = fix(args[k + 1], args[k + 1], gap)
            f += f2
            if f2 == 0:
                break
        print("FIX %-50s closed %d, left %d" % (os.path.basename(args[k]), f, l))
        sys.stdout.flush()


if __name__ == "__main__":
    main()
