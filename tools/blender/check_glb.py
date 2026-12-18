"""Checks finished .glb files (for example models from outside) with the same
rules as check_models.py: FLOAT, POKE, HIDDEN (and OUT for machines).

The file is imported and split into its loose parts, so each separate piece
counts as one part. OPEN and CLIP need the part names of our own build
scripts and are not checked here; look at those by eye.

    blender --background --factory-startup --python tools/blender/check_glb.py -- [--json FILE] [--name-root DIR] file.glb ...

--name-root DIR: the report name of a file is its path relative to DIR
without ".glb" (e.g. "maschinen/hochofen"), so the machine footprint and
the hanging-model list apply.
"""

import json
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_models as cm  # noqa: E402

MAX_PARTS = 900   # contact graph is n^2; larger files are reported as SKIP


def load(path: str) -> int:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.import_scene.gltf(filepath=path)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    if meshes:
        bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.remove_doubles(threshold=0.0005)   # glTF splits vertices at hard edges
        bpy.ops.mesh.separate(type="LOOSE")
        bpy.ops.object.mode_set(mode="OBJECT")
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for i, o in enumerate(parts):
        o.name = "p%d box" % i          # every loose piece its own source
    return len(parts)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = None
    root = None
    if "--json" in args:
        i = args.index("--json")
        out = args[i + 1]
        del args[i:i + 2]
    if "--name-root" in args:
        i = args.index("--name-root")
        root = args[i + 1]
        del args[i:i + 2]
    report = {}
    for path in args:
        nm = os.path.relpath(path, root)[:-4] if root else os.path.basename(path)[:-4]
        n = load(path)
        if n > MAX_PARTS:
            report[nm] = [{"kind": "SKIP", "parts": [], "count": n}]
            print("CHECK %-45s %4d parts  SKIP (too many loose parts)" % (nm, n))
            continue
        count, issues = cm.check_scene(nm)
        issues = [it for it in issues if it["kind"] in ("FLOAT", "POKE", "HIDDEN", "OUT")]
        report[nm] = issues
        kinds = {}
        for it in issues:
            kinds[it["kind"]] = kinds.get(it["kind"], 0) + 1
        print("CHECK %-45s %4d parts  %s" % (nm, count, " ".join("%s=%d" % kv for kv in sorted(kinds.items())) or "ok"))
        sys.stdout.flush()
    if out:
        with open(out, "w") as f:
            json.dump(report, f, indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
