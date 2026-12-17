"""Checks the factory models for parts that float or stick through each other.

Builds each model like build_factory_models.py does, but looks at the parts
before they are joined. Run headless:

    blender --background --factory-startup --python tools/blender/check_models.py -- [--json FILE] [name ...]

Reports, per model:
- FLOAT   a group of parts that touches neither the rest of the model nor
          the ground (z = 0). Tolerance 1 cm.
- POKE    a part that goes deep into another part and comes out on the far
          side (a pipe through a tank, a wheel through a body). Parts sunk in
          a little to be fastened, and small parts in a big one, are fine.
- HIDDEN  a part that is fully inside another one (costs triangles, never seen).
- OPEN    a pipe (pipe() or a rod of 3 cm radius or more) whose end touches
          nothing: every line must end on a nozzle, a tank, a machine or
          another pipe. Ends on the edge of the footprint are inlets/outlets
          and are fine.
- OUT     a machine part sticks out of the machine's footprint (cells in
          assets/data/factory_machines.json, 2 m each) and would reach into
          the neighbour cell in the game.
- CLIP    an add-on that must stand free (operator console, motor, hand
          valve, ladder) is partly sunk into some other part: a console in a
          crane leg, a hand wheel in a tank wall, a ladder cage in a silo.

Hanging models (lamps, roof trusses, wall parts) are allowed to float as a
whole; the check then only asks that all parts hold together.
"""

import json
import re
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_factory_models as bfm  # noqa: E402
from tidy import TOL, _inside, _sample, components, contact_graph, parts_in_scene  # noqa: E402

# models that are not stood on the floor: they hang from the roof or are
# hung in a wall, so only "all parts hold together" is checked
NOT_ON_GROUND = {"gebaeude/haengelampe", "gebaeude/dachbinder"}
# deliberate overlaps, looked at and kept: (model, part, part) -> why
ALLOWED = {
    ("deko/warnbake", "buildings.py cone", "buildings.py cone"): "reflective band on a traffic cone",
    ("maschinen/hochofen", "machines.py platform>box", "machines.py tank>dome"): "work deck around the furnace shaft",
    ("maschinen/zementwerk", "machines.py box", "machines.py cone"): "cyclone decks around the cyclones",
    ("maschinen/zementwerk", "machines.py pipe>flange", "machines.py cyl"): "duct flange inside the cyclone outlet",
    ("maschinen/kautschuk_vulkanisierer", "machines.py hvessel>sphere", "machines.py cyl"): "autoclave door ring on the vessel head",
    ("maschinen/verbundwerkstoff_presse", "machines.py hvessel>sphere", "machines.py cyl"): "autoclave door ring on the vessel head",
}
# models whose open rod ends are meant (riser to the next floor, rotor blades)
OPEN_OK = ("steigleitung", "montageband_windkraftanlage")
# add-ons that must never be partly inside another part (helper names in the part's source)
FREE_STANDING = ("control_panel", "motor", "valve", "ladder")
# trains stand on the rails of the train dock (rail top 0.19 m), not on z = 0
GROUND_Z = {"fahrzeuge/zug_container": 0.19, "fahrzeuge/zug_kessel": 0.19, "fahrzeuge/zug_schuettgut": 0.19}


_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
try:
    with open(os.path.join(_ROOT, "assets", "data", "factory_machines.json")) as _f:
        MACHINE_SIZE = {m["id"]: m["size"] for m in json.load(_f)["machines"]}
except OSError:
    MACHINE_SIZE = {}


def check_scene(name):
    _objs, parts = parts_in_scene()
    n = len(parts)
    adj = contact_graph(parts)
    comps = components(adj)
    issues = []
    mid = name.split("/", 1)[1] if name.startswith("maschinen/") else None
    if mid in MACHINE_SIZE:
        hx, hy = MACHINE_SIZE[mid][0] - 0.03, MACHINE_SIZE[mid][1] - 0.03
        for p in parts:
            out = max(-hx - p.lo.x, p.hi.x - hx, -hy - p.lo.y, p.hi.y - hy)
            if out > 0:
                issues.append({"kind": "OUT", "parts": [p.name], "by": round(out, 2)})
    g = GROUND_Z.get(name, 0.0)
    grounded = [any(parts[k].lo.z <= g + TOL for k in c) for c in comps]
    main = max(range(len(comps)), key=lambda c: len(comps[c]))
    for ci, c in enumerate(comps):
        if name in NOT_ON_GROUND:
            bad = ci != main
        else:
            bad = not grounded[ci]
        if bad:
            p = parts[c[0]]
            issues.append({"kind": "FLOAT", "parts": sorted({parts[k].name for k in c})[:6], "count": len(c),
                           "z": round(min(parts[k].lo.z for k in c), 3)})
    # deep pokes and hidden parts
    for i in range(n):
        a = parts[i]
        for j in adj[i]:
            b = parts[j]
            if not a.bvh.overlap(b.bvh):
                # touching only, or fully inside (no surface crossing)
                inside = sum(1 for v in _sample(a.verts, 40) if _inside(b, v)[0])
                same_src = a.name.split(" ")[0] == b.name.split(" ")[0]
                if inside >= 38 and max(a.size) < max(b.size) and not same_src:
                    issues.append({"kind": "HIDDEN", "parts": [a.name, b.name]})
                continue
            # a pokes through b if a has vertices outside b on two opposite sides of b
            # along a's long axis, and b is not much smaller than a there
            ax = max(range(3), key=lambda k: a.size[k])
            if b.size[ax] < 0.06 or a.size[ax] < b.size[ax] * 0.9:
                continue
            if max(a.size) < 0.05:
                continue
            outs_lo = any(v[ax] < b.lo[ax] - 0.01 for v in a.verts)
            outs_hi = any(v[ax] > b.hi[ax] + 0.01 for v in a.verts)
            # the middle of a along that axis must cross b's interior
            mid = (a.lo + a.hi) / 2
            within = all(b.lo[k] + 0.02 < mid[k] < b.hi[k] - 0.02 for k in range(3) if k != ax)
            same_src = a.name.split(" ")[0] == b.name.split(" ")[0]          # one helper's own overlaps (foliage, pipe joints)
            if outs_lo and outs_hi and within and not same_src:
                deep = 0.0
                for v in _sample(a.verts, 80):
                    ins, d = _inside(b, v)
                    if ins:
                        deep = max(deep, d)
                if deep > 0.05:
                    issues.append({"kind": "POKE", "parts": [a.name, b.name], "depth": round(deep, 3)})
    # free-standing add-ons partly sunk into another part
    for i in range(n):
        a = parts[i]
        if not any(k in a.name for k in FREE_STANDING) or max(a.size) < 0.05:
            continue
        for j in adj[i]:
            b = parts[j]
            if a.name.split(" ")[0] == b.name.split(" ")[0] or "hazard_edge" in b.name or max(b.size) < 0.06:
                continue
            if "valve" in a.name and ("rod" in b.name or "pipe" in b.name):     # the valve sits on its pipe
                continue
            if not a.bvh.overlap(b.bvh):
                continue
            s = _sample(a.verts, 120)
            ins = [d for v in s for (k, d) in [_inside(b, v)] if k]
            if ins and 0.08 <= len(ins) / len(s) <= 0.92 and max(ins) > 0.04:
                issues.append({"kind": "CLIP", "parts": [a.name, b.name], "depth": round(max(ins), 3)})
    # open pipe ends
    if parts:
        lo_x = min(p.lo.x for p in parts); hi_x = max(p.hi.x for p in parts)
        lo_y = min(p.lo.y for p in parts); hi_y = max(p.hi.y for p in parts)
    for i, a in enumerate(parts):
        if not a.ends:
            continue
        chain = a.name.split(" ", 1)[1] if " " in a.name else ""
        if "robot_arm" in chain or not ("pipe" in chain or (chain == "rod" and a.radius >= 0.03)):
            continue
        src = a.name.split(" ")[0]
        for e in a.ends:
            if min(e.x - lo_x, hi_x - e.x, e.y - lo_y, hi_y - e.y) < 0.25:
                continue                                   # inlet/outlet at the footprint edge
            if e.z < 0.05:
                continue                                   # goes into the floor
            if any(k in name for k in OPEN_OK):
                continue                                   # riser to the next floor, rotor blades
            if any(q is not a and q.name.split(" ")[0] == src and any((e - f).length < 0.01 for f in q.ends) for q in parts):
                continue                                   # elbow inside one pipe run
            ok = False
            for j, b in enumerate(parts):
                if j == i or b.name.split(" ")[0] == a.name.split(" ")[0]:
                    continue
                if not all(b.lo[k] - 0.05 <= e[k] <= b.hi[k] + 0.05 for k in range(3)):
                    continue
                ins, dist = _inside(b, e)
                if ins or dist < 0.07:
                    ok = True
                    break
            if not ok:
                issues.append({"kind": "OPEN", "parts": [a.name], "at": [round(v, 2) for v in e]})
    keep = []
    for it in issues:
        if len(it["parts"]) == 2 and it["kind"] != "FLOAT":
            key = (name,) + tuple(re.sub(r":\d+", "", p) for p in it["parts"])
            if key in ALLOWED:
                continue
        keep.append(it)
    return len(parts), keep


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = None
    if "--json" in args:
        i = args.index("--json")
        out = args[i + 1]
        del args[i:i + 2]
    names = [a if a in bfm.MODELS else "maschinen/" + a for a in args] or list(bfm.MODELS)
    report = {}
    for nm in names:
        bfm.clear_scene()
        bfm.MODELS[nm]()
        bfm.tidy.settle(0.15 if nm.startswith("produkte/") else bfm.tidy.MAX_DROP)
        count, issues = check_scene(nm)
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
