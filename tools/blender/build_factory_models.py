"""Builds every factory model (84 machines, logistics, warehouse, floor
links, docks, 121 products, vehicles, hall parts, decoration) from the parts in kit.py and exports them as .glb into
assets/models/. Run headless:

    blender --background --factory-startup --python tools/blender/build_factory_models.py -- [options] [name ...]

Names are output paths without .glb ("maschinen/hochofen", "lager/gabelstapler")
or a bare machine id ("hochofen"). Without names every model is built.
Options:
    --icons DIR    also render a 160 px icon with transparent background per model
                   into DIR (assets/ui/icons holds the build-menu icons)
    --render DIR   also render a preview PNG per model into DIR (needs a display:
                   run under xvfb-run in a container)
    --list         print the model names and exit

Machines are authored at their real footprint (cell = 2 m, output side +X),
see machines.py; logistics conventions are in logistics.py. All parts of a
model are joined into one mesh so the game draws it with few draw calls.
"""

import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402
import logistics  # noqa: E402
import machines  # noqa: E402
import buildings  # noqa: E402
import products  # noqa: E402
import vehicles  # noqa: E402
import tidy  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models")

MODELS = {}
for _mid, (_cx, _cy, _fn) in machines.M.items():
    MODELS["maschinen/" + _mid] = _fn
MODELS.update(logistics.LOGISTICS)
for _pid, _fn in products.PRODUCTS.items():
    MODELS["produkte/" + _pid] = _fn
MODELS.update(vehicles.VEHICLES)
MODELS.update(buildings.BUILDINGS)


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for item in list(block):
            block.remove(item)
    kit.reset()


def join_all(name):
    """Apply modifiers and join every mesh into one object named after the model."""
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name.split("/")[-1]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    return obj


def build(name):
    clear_scene()
    MODELS[name]()
    tidy.settle(0.15 if name.startswith("produkte/") else tidy.MAX_DROP)
    obj = join_all(name)
    path = os.path.join(OUT, name + ".glb")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True)
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    dims = obj.dimensions
    print("BUILT %-45s %7d tris  %.1f x %.1f x %.1f m" % (name, tris, dims.x, dims.y, dims.z))
    return obj


# ---------------------------------------------------------------- preview renders
def render(obj, path, size=(960, 720), icon=False):
    """Three-quarter view from the front-left, soft studio light, neutral floor.
    icon=True: transparent background and no floor, framed tight (build-menu icons)."""
    from mathutils import Vector
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 32
    sc.eevee.use_gtao = True
    sc.eevee.gtao_distance = 1.0
    sc.eevee.use_soft_shadows = True
    sc.eevee.shadow_cube_size = "1024"
    sc.eevee.shadow_cascade_size = "2048"
    sc.view_settings.view_transform = "Filmic"
    sc.view_settings.look = "Medium High Contrast"
    sc.render.resolution_x, sc.render.resolution_y = size
    sc.render.film_transparent = icon
    world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
    sc.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.42, 0.45, 0.5, 1.0)
    bg.inputs["Strength"].default_value = 0.55
    if not icon:                                       # floor
        bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -0.001))
        floor = bpy.context.active_object
        fm = bpy.data.materials.new("floor")
        fm.use_nodes = True
        fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = kit.hex_rgba("#5a5e63")
        fm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
        floor.data.materials.append(fm)
    # lights
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.2
    sun.data.angle = math.radians(6)
    sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
    sc.collection.objects.link(sun)
    fill = bpy.data.objects.new("fill", bpy.data.lights.new("fill", "SUN"))
    fill.data.energy = 0.8
    fill.data.use_shadow = False
    fill.rotation_euler = (math.radians(60), 0, math.radians(150))
    sc.collection.objects.link(fill)
    # camera framing the bounding box
    corners = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    lo = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
    hi = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
    center = (lo + hi) / 2
    radius = (hi - lo).length / 2
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = 50
    sc.collection.objects.link(cam)
    sc.camera = cam
    direction = Vector((0.55, -1.0, 0.75)).normalized()
    dist = radius / math.tan(cam.data.angle / 2) * (0.98 if icon else 1.12)
    cam.location = center + direction * dist
    cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = dist * 4
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "--list" in args:
        print("\n".join(MODELS))
        return
    render_dir = None
    if "--render" in args:
        i = args.index("--render")
        render_dir = args[i + 1]
        del args[i:i + 2]
    icon_dir = None
    if "--icons" in args:
        i = args.index("--icons")
        icon_dir = args[i + 1]
        del args[i:i + 2]
    names = []
    for a in args:
        names.append(a if a in MODELS else "maschinen/" + a)
    for n in (names or list(MODELS)):
        obj = build(n)
        if render_dir:
            os.makedirs(render_dir, exist_ok=True)
            render(obj, os.path.join(render_dir, n.replace("/", "__") + ".png"))
        if icon_dir:
            os.makedirs(icon_dir, exist_ok=True)
            render(obj, os.path.join(icon_dir, n.replace("/", "__") + ".png"), size=(160, 160), icon=True)


if __name__ == "__main__":
    main()
