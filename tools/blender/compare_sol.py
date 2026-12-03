"""Build the Sol axolotl with the Job A animal kit, then render three views."""

import json
import os
from pathlib import Path
import struct
import sys

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
SCRIPT_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))
from animal_kit import Animal, read_spec


OUT = SCRIPT_DIR.parents[1] / "art" / "compare" / "sol"
SPEC = "Axolotl crawler gecko 3.0 none none FFA8C8 EA82AA FFD6E4 E0407A 302838"
PINK, ROSE, BELLY, GILL, DARK, STEM_DARK, STEM_LIGHT, HIGHLIGHT = range(8)
GILL_AND_EYE_ACCENTS = [(181, 40, 98), (247, 110, 155), (255, 243, 249)]


def round_sweep(part, points, radii, color, sides):
    part.sweep(points, [(radius, radius) for radius in radii], color, sides=sides)


def feather(part, root, crest, tip, axis, color):
    front = Vector((0, 1, 0))
    width = axis * 0.033
    start = len(part.verts)
    part.verts.extend((root, crest + width, crest + front * 0.026,
                       crest - width, crest - front * 0.020, tip))
    for index in range(1, 5):
        following = index % 4 + 1
        part.faces.append((start, start + following, start + index))
        part.faces.append((start + index, start + following, start + 5))
        part.colors.extend((color, color))


class Axolotl(Animal):
    def sculpt(self):
        pink, rose, belly = PINK, ROSE, BELLY
        self.body.pivot = Vector((0, -0.19, 0.46))
        self.body.block(self.body.pivot, (1.00, 1.30, 0.66), pink, bevel=0.25)
        self.body.block((0, -0.15, 0.31), (0.96, 1.14, 0.38), belly, bevel=0.24)
        self.head.pivot = Vector((0, 0.57, 0.62))
        self.head.block(self.head.pivot, (1.26, 0.94, 0.64), pink, bevel=0.25)
        self.head.block((0, 0.65, 0.439), (1.10, 0.77, 0.29), belly, bevel=0.29)

        for side, letter in ((-1, "L"), (1, "R")):
            for end, y in (("F", 0.42), ("B", -0.47)):
                pivot = (side * 0.38, y, 0.38)
                leg = self.part(f"Leg{end}{letter}", pivot, pink)
                round_sweep(
                    leg,
                    [pivot, (side * 0.55, y - 0.025, 0.235), (side * 0.60, y + 0.04, 0.12)],
                    [0.167, 0.144, 0.118],
                    pink,
                    sides=6,
                )
                leg.block((side * 0.582, y + 0.09, 0.09), (0.29, 0.32, 0.18), pink)
                for offset in (-0.088, 0, 0.088):
                    leg.block(
                        (side * 0.582 + offset, y + 0.220, 0.061),
                        (0.079, 0.118, 0.122),
                        rose,
                        bevel=0.27,
                    )

        self.paddle()
        self.markings()

    def paddle(self):
        pink, rose, belly, gill = PINK, ROSE, BELLY, GILL
        pivot = (0, -0.62, 0.40)
        tail = self.part("Tail", pivot, pink)
        # Each slice is (center x, y, center height, half width, half thickness).
        slices = (
            (0.00, -0.62, 0.402, 0.31, 0.18),
            (0.00, -0.91, 0.369, 0.28, 0.13),
            (0.045, -1.20, 0.318, 0.35, 0.092),
            (0.13, -1.51, 0.280, 0.29, 0.073),
            (0.24, -1.76, 0.265, 0.17, 0.047),
            (0.30, -1.87, 0.286, 0.044, 0.023),
        )
        perimeter = ((1, 0), (0.68, 1), (-0.68, 1), (-1, 0), (-0.68, -1), (0.68, -1))
        rings = [
            [(x + w * u, y, z + h * v) for u, v in perimeter]
            for x, y, z, w, h in slices
        ]
        tail.rings(rings, [pink, pink, rose, belly, belly, rose])
        # A low dorsal ridge follows the curve of the paddle.
        ridge = (
            (0.00, -0.73, 0.49, 0.57, 0.069),
            (0.00, -0.95, 0.44, 0.68, 0.076),
            (0.047, -1.21, 0.37, 0.65, 0.068),
            (0.13, -1.52, 0.32, 0.52, 0.048),
            (0.245, -1.76, 0.29, 0.37, 0.027),
            (0.30, -1.87, 0.285, 0.30, 0.012),
        )
        tail.rings(
            [
                [
                    (x + w, y, base),
                    (x + w * 0.48, y, tip - (tip - base) * 0.18),
                    (x, y, tip),
                    (x - w * 0.48, y, tip - (tip - base) * 0.18),
                    (x - w, y, base),
                ]
                for x, y, base, tip, w in ridge
            ],
            [rose, STEM_LIGHT, gill, STEM_LIGHT, rose],
        )

    def markings(self):
        rose, gill, dark = ROSE, GILL, DARK
        for side in (-1, 1):
            x = side * 0.335
            round_sweep(
                self.head,
                [(x, 1.030, 0.705), (x, 1.050, 0.705), (x, 1.062, 0.705)],
                [0.088, 0.087, 0.069],
                dark,
                sides=10,
            )
            round_sweep(
                self.head,
                [(x - 0.021, 1.059, 0.734), (x - 0.021, 1.069, 0.734)],
                [0.024, 0.020],
                HIGHLIGHT,
                sides=7,
            )
            self.head.block((side * 0.431, 1.042, 0.572), (0.126, 0.023, 0.059), rose)
            self.gills(side, gill)

        smile = [
            (-0.259, 1.041, 0.575),
            (-0.198, 1.048, 0.520),
            (-0.099, 1.055, 0.486),
            (0.000, 1.055, 0.480),
            (0.099, 1.055, 0.486),
            (0.198, 1.048, 0.520),
            (0.259, 1.041, 0.575),
        ]
        round_sweep(self.head, smile, [0.016, 0.024, 0.029, 0.029, 0.029, 0.024, 0.016], dark, sides=6)

    def gills(self, side, gill):
        centerlines = (
            ((0.49, 0.59, 0.74), (0.64, 0.63, 0.875), (0.80, 0.68, 1.00), (0.89, 0.68, 1.13)),
            ((0.53, 0.52, 0.63), (0.72, 0.48, 0.715), (0.92, 0.39, 0.81), (1.12, 0.28, 0.88)),
            ((0.51, 0.38, 0.50), (0.75, 0.25, 0.52), (1.01, 0.06, 0.555), (1.21, -0.12, 0.59)),
        )
        for line in centerlines:
            points = [Vector((side * x, y, z)) for x, y, z in line]
            round_sweep(self.head, points, [0.080, 0.058, 0.042, 0.013], STEM_DARK, sides=6)
            axis = (points[-1] - points[0]).normalized()
            ridge_axis = axis.cross(Vector((0, 1, 0))).normalized() * side
            for barb, t in enumerate((0.14, 0.60, 1.06, 1.54, 2.01, 2.40)):
                segment = int(t) + 1
                base = points[segment - 1].lerp(points[segment], t % 1)
                for direction in (-1, 1):
                    reach = (0.106, 0.131, 0.139, 0.128, 0.106, 0.076)[barb]
                    fan = ridge_axis * direction
                    tip = base + axis * 0.107 + fan * reach + Vector((0, 0.033, 0))
                    knuckle = base.lerp(tip, 0.56) + fan * 0.016
                    feather(self.head, base, knuckle, tip, axis, gill if direction < 0 else STEM_LIGHT)


def area(name, position, target, power, size, color):
    data = bpy.data.lights.new(name, "AREA")
    light = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(light)
    light.location = position
    light.rotation_euler = (target - light.location).to_track_quat("-Z", "Y").to_euler()
    data.energy = power
    data.shape = "DISK"
    data.size = size
    data.color = color


def render_views(vertices):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 40
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 768
    scene.render.resolution_y = 768
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Khronos PBR Neutral"

    scene.world.use_nodes = True
    background = scene.world.node_tree.nodes.get("Background")
    background.inputs["Color"].default_value = (0.48, 0.48, 0.48, 1)
    background.inputs["Strength"].default_value = 0.45

    target = Vector((0, 0, max(v.z for v in vertices) * 0.48))
    area("Key", (-3.2, 4.0, 5.6), target, 475, 4.0, (1.0, 0.96, 0.94))
    area("Fill", (3.8, 1.9, 3.5), target, 240, 4.5, (0.92, 0.96, 1.0))
    area("Rim", (0.4, -4.2, 4.5), target, 410, 3.2, (1.0, 0.97, 0.99))

    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -0.012))
    ground = bpy.context.object
    ground.name = "Preview floor"
    ground.is_shadow_catcher = True

    compositor = bpy.data.node_groups.new("Light grey background", "CompositorNodeTree")
    scene.compositing_node_group = compositor
    compositor.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    layers = compositor.nodes.new("CompositorNodeRLayers")
    over = compositor.nodes.new("CompositorNodeAlphaOver")
    output = compositor.nodes.new("NodeGroupOutput")
    over.inputs["Background"].default_value = (0.74, 0.74, 0.74, 1)
    compositor.links.new(layers.outputs["Image"], over.inputs["Foreground"])
    compositor.links.new(over.outputs["Image"], output.inputs["Image"])

    camera = bpy.data.objects.new("Comparison camera", bpy.data.cameras.new("Comparison camera"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 3.85
    camera_distance = 7.3
    views = (
        ("34", (-0.38, 1.0, 0.49)),
        ("side", (-1, 0, 0)),
        ("top", (0, 0, 1)),
    )
    for label, direction in views:
        camera.location = target + Vector(direction).normalized() * camera_distance
        if label == "top":
            camera.rotation_euler = (0, 0, 0)
        else:
            camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(OUT / f"Axolotl_{label}.png")
        bpy.ops.render.render(write_still=True)


def validate_glb(path, manifest):
    """Check the exported rig and retain the Blender color layer's name."""
    with path.open("rb") as glb:
        magic, version, file_size = struct.unpack("<4sII", glb.read(12))
        json_size, json_tag = struct.unpack("<I4s", glb.read(8))
        assert (magic, version, json_tag) == (b"glTF", 2, b"JSON")
        doc = json.loads(glb.read(json_size))
        binary_chunks = glb.read()
        assert file_size == 20 + json_size + len(binary_chunks)
    nodes = {node["name"]: node for node in doc["nodes"] if "mesh" in node}
    assert nodes.keys() == manifest["parts"].keys()
    triangles = {}
    bounds_min = [float("inf")] * 3
    bounds_max = [float("-inf")] * 3
    for name, node in nodes.items():
        shift = node.get("translation", [0, 0, 0])
        assert "rotation" not in node and "scale" not in node and "matrix" not in node
        assert all(abs(a - b) < 1e-5 for a, b in zip(shift, manifest["parts"][name]["pivot"]))
        count = 0
        for primitive in doc["meshes"][node["mesh"]]["primitives"]:
            assert primitive.get("mode", 4) == 4
            attrs = primitive["attributes"]
            color_accessor = doc["accessors"][attrs["COLOR_0"]]
            assert color_accessor["type"] in {"VEC3", "VEC4"}
            color_accessor["name"] = "Col"
            pos = doc["accessors"][attrs["POSITION"]]
            for index, offset in enumerate(shift):
                bounds_min[index] = min(bounds_min[index], pos["min"][index] + offset)
                bounds_max[index] = max(bounds_max[index], pos["max"][index] + offset)
            count += doc["accessors"][primitive["indices"]]["count"] // 3
        triangles[name] = count
    assert sum(triangles.values()) < 3000
    assert abs(bounds_min[1]) < 1e-6
    assert all(abs(b - a - size) < 1e-5 for a, b, size in zip(bounds_min, bounds_max, manifest["size"]))
    assert nodes["Head"]["translation"][2] < nodes["Tail"]["translation"][2]
    # glTF uses COLOR_0 as the semantic. The accessor also carries the source layer name.
    json_chunk = json.dumps(doc, separators=(",", ":")).encode("utf-8")
    json_chunk += b" " * (-len(json_chunk) % 4)
    header = struct.pack("<4sIII4s", magic, version, 20 + len(json_chunk) + len(binary_chunks),
                         len(json_chunk), json_tag)
    path.write_bytes(header + json_chunk + binary_chunks)
    print("VERIFIED", json.dumps({"triangles": triangles, "min": bounds_min, "max": bounds_max}))


def main():
    os.environ["TEMP"] = str(OUT)
    os.environ["TMP"] = str(OUT)
    OUT.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.temporary_directory = str(OUT)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)

    spec = read_spec(0, SPEC)
    spec.rgb.extend(GILL_AND_EYE_ACCENTS)
    axolotl = Axolotl(spec)
    axolotl.sculpt()
    manifest, vertices = axolotl.build()
    for obj in bpy.context.selected_objects:
        attributes = obj.data.color_attributes
        assert attributes.active_color.name == "Col"
    glb_path = OUT / "Axolotl.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_vertex_color="ACTIVE",
    )
    validate_glb(glb_path, manifest)
    (OUT / "Axolotl.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    render_views(vertices)


if __name__ == "__main__":
    main()
