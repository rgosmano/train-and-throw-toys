"""Render H2 from the packed texture using Job H's existing portrait lighting."""
import math

import bpy
from mathutils import Vector


def render_baked(source, view):
    art = source.parents[2]
    name = source.stem
    lighting = art / "blender/animals" / (name + ".blend")
    bpy.ops.wm.open_mainfile(filepath=str(lighting), load_ui=False)
    scene = bpy.context.scene
    for obj in list(scene.objects):
        if obj.type == "MESH":
            bpy.data.objects.remove(obj, do_unlink=True)
    bpy.ops.import_scene.gltf(filepath=str(art / "exports_tex/animals" / source.name))
    points = [obj.matrix_world @ v.co for obj in scene.objects if obj.type == "MESH"
              for v in obj.data.vertices]
    camera = scene.camera
    render = scene.render

    def portrait(direction, output, distant=False):
        forward = Vector(direction).normalized()
        rotation = (-forward).to_track_quat("-Z", "Y")
        axes = [rotation @ Vector((1, 0, 0)), rotation @ Vector((0, 1, 0)), forward]
        spans = []
        center = Vector((0, 0, 0))
        for axis in axes:
            coords = [point.dot(axis) for point in points]
            center += axis * ((min(coords) + max(coords)) / 2)
            spans.append(max(coords) - min(coords))
        camera.rotation_euler = rotation.to_euler()
        camera.location = center + forward * (100 if distant else 25)
        if distant:
            camera.data.type = "PERSP"
            camera.data.sensor_fit = "VERTICAL"
            camera.data.lens = camera.data.sensor_height / (2 * math.tan(math.radians(35)))
            camera.data.clip_end = 160
            render.resolution_x, render.resolution_y = 1920, 1080
            render.use_border = render.use_crop_to_border = True
            render.border_min_x, render.border_max_x = .45, .55
            render.border_min_y, render.border_max_y = .425, .575
            scene.cycles.use_denoising = False
        else:
            camera.data.type = "ORTHO"
            camera.data.ortho_scale = max(spans[:2]) * 1.19
        render.filepath = str(output)
        bpy.ops.render.render(write_still=True)

    portrait(view, source.with_suffix(".png"))
    if name == "NineTailedFox":
        for label, direction in (("rear", (0, -1, .07)), ("side", (-1, 0, .07))):
            portrait(direction, source.parent / f"zone911_{name}_{label}.png")
    if name == "PrismStag":
        portrait(view, source.parent / "zone911_PrismStag_100studs.png", distant=True)
