"""Run in headless Blender with -P. Optional arguments after -- select model stems.

Renders use --checks in a separate Blender process. The original .blend supplies only
the camera, lights, world and render settings. Every visible mesh comes from the GLB.
"""
import json
import math
from pathlib import Path
import random
import shutil
import struct
import sys
from uuid import uuid4
import zlib

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import kitlib
from exclusive_animals import EXCLUSIVES

ART = Path(__file__).resolve().parents[2] / "art"
SOURCE = ART / "exports"
OUT = ART / "exports_tex"
SIZES = {"animals": 256, "toys": 256, "gym": 512, "buildings": 512}


def glb_chunks(path):
    blob = path.read_bytes()
    length = struct.unpack_from("<I", blob, 12)[0]
    return json.loads(blob[20:20+length]), blob[20+length:]


def add_finish_map(path):
    # glTF defines roughness (G) and metalness (B) as linear data. Reference the
    # same PNG at a second UV set, without Blender generating another packed image.
    doc, binary_chunk = glb_chunks(path)
    pbr = doc["materials"][0]["pbrMetallicRoughness"]
    for mesh in doc["meshes"]:
        assert all("TEXCOORD_1" in p["attributes"] for p in mesh["primitives"])
    pbr.update(metallicFactor=1, roughnessFactor=1,
               metallicRoughnessTexture={"index": pbr["baseColorTexture"]["index"], "texCoord": 1})
    chunk = json.dumps(doc, separators=(",", ":")).encode()
    chunk += b" " * (-len(chunk) % 4)
    path.write_bytes(struct.pack("<4sIII4s", b"glTF", 2, 20+len(chunk)+len(binary_chunk),
                                 len(chunk), b"JSON") + chunk + binary_chunk)


def to_srgb(value):
    return round(255 * (12.92*value if value <= .0031308 else 1.055*value**(1/2.4)-.055))


def finish(material, animal):
    if material is None:
        return (0, .55 if animal else .52), (0, 0, 0)
    shader = next(n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    values = shader.inputs
    return ((values["Metallic"].default_value, values["Roughness"].default_value),
            tuple(to_srgb(c*values["Emission Strength"].default_value)
                  for c in values["Emission Color"].default_value[:3]))


def faces(objects, animal, authored_materials):
    result = []
    for ob in objects:
        mesh = ob.data
        col = mesh.color_attributes.active_color
        slots = [finish(m, animal) for m in mesh.materials] if authored_materials else []
        for face in mesh.polygons:
            looks = slots[face.material_index] if slots else finish(None, animal)
            indices = face.loop_indices if col.domain == "CORNER" else face.vertices
            colors = {tuple(round(255*c) for c in col.data[i].color_srgb[:3]) for i in indices}
            if len(colors) != 1 or face.loop_total != 3:
                raise ValueError(f"{ob.name} face {face.index} requires a gradient bake")
            result.append((mesh, face.index, colors.pop(), *looks))
    return result


class Atlas:
    def __init__(self, size, colors):
        self.size = size
        self.side = math.ceil(math.sqrt(len(colors)))
        self.colors = sorted(colors)
        self.slots = {c: divmod(i, self.side) for i, c in enumerate(self.colors)}

    def uv(self, color, corner):
        # Give each flat triangle positive UV area and a quarter-tile gutter.
        row, column = self.slots[color]
        u, v = ((0,0),(1,0),(0,1))[corner]
        return ((column + kitlib.lerp(.25, .75, u)) / self.side,
                1 - (row + kitlib.lerp(.25, .75, v)) / self.side)

    def save(self, path):
        def chunk(tag, data):
            return struct.pack(">I",len(data)) + tag + data + struct.pack(">I",zlib.crc32(tag+data))
        rows = []
        for y in range(self.size):
            row = (y*self.side//self.size)*self.side
            rows.append(b"\0" + b"".join(bytes(self.colors[min(row+x*self.side//self.size,
                                                             len(self.colors)-1)]) for x in range(self.size)))
        header = struct.pack(">2I5B",self.size,self.size,8,2,0,0,0)
        path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR",header) +
                         chunk(b"IDAT",zlib.compress(b"".join(rows),9)) + chunk(b"IEND",b""))


def finish_pixel(pair):
    metallic, roughness = pair
    return (0, round(255*roughness), round(255*metallic))


def paint(source, target, temp):
    group = source.parent.name
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    objects = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
    original, _ = glb_chunks(source)
    painted = faces(objects, group == "animals", bool(original.get("materials")))
    palette = {rgb for _, _, rgb, _, _ in painted}
    finishes = {surface for _, _, _, surface, _ in painted}
    emission = {light for _, _, _, _, light in painted}
    has_finish = len(finishes) > 1
    has_glow = any(any(light) for light in emission)
    if has_finish:
        palette.update(finish_pixel(pair) for pair in finishes)
    if has_glow:
        palette.update(emission)
    atlas = Atlas(SIZES[group], palette)
    png = temp / (source.stem+".png")
    atlas.save(png)
    image = bpy.data.images.load(str(png))
    image.pack()
    mat = bpy.data.materials.new(source.stem+" Paint")
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = nodes.get("Principled BSDF")
    metal, rough = min(finishes)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = rough

    def map_texture(uv_name, socket):
        uv = nodes.new("ShaderNodeUVMap")
        uv.uv_map = uv_name
        texture = nodes.new("ShaderNodeTexImage")
        texture.image = image
        texture.interpolation = "Closest"
        links.new(uv.outputs["UV"], texture.inputs["Vector"])
        links.new(texture.outputs["Color"], shader.inputs[socket])

    map_texture("Paint", "Base Color")
    if has_glow:
        map_texture("Glow", "Emission Color")
        shader.inputs["Emission Strength"].default_value = 1

    for ob in objects:
        mesh = ob.data
        assert not mesh.uv_layers
        mesh.uv_layers.new(name="Paint")
        if has_finish:
            mesh.uv_layers.new(name="Finish")
        if has_glow:
            mesh.uv_layers.new(name="Glow")
        mesh.materials.clear()
        mesh.materials.append(mat)
    for mesh, index, rgb, surface, light in painted:
        face = mesh.polygons[index]
        face.material_index = 0
        tiles = [("Paint", rgb)]
        if has_finish:
            tiles.append(("Finish", finish_pixel(surface)))
        if has_glow:
            tiles.append(("Glow", light))
        for name, color in tiles:
            layer = mesh.uv_layers[name]
            for corner, loop in enumerate(face.loop_indices):
                layer.uv[loop].vector = atlas.uv(color,corner)

    path = temp / source.name
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True,
                              export_vertex_color="NONE", export_image_format="AUTO")
    if has_finish:
        add_finish_map(path)
    path.replace(target)
    if group == "animals":
        shutil.copyfile(source.with_suffix(".json"), target.with_suffix(".json"))


def render_check(source, output):
    relative = source.relative_to(SOURCE)
    bpy.ops.wm.open_mainfile(filepath=str((ART/"blender"/relative).with_suffix(".blend")),load_ui=False)
    for ob in list(bpy.context.scene.objects):
        if ob.type == "MESH":
            bpy.data.objects.remove(ob,do_unlink=True)
    bpy.ops.import_scene.gltf(filepath=str(OUT/relative))
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.filepath = str(output)
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    sources = [p for group in SIZES for p in sorted((SOURCE/group).glob("*.glb"))]
    if args == ["--checks"]:
        # A repeatable stratified draw covers a small asset, a toy and a large asset.
        rng = random.Random(20261123)
        for categories in ({"animals"},{"toys"},{"gym","buildings"}):
            src = rng.choice([p for p in sources if p.parent.name in categories])
            render_check(src, OUT/("check_"+src.stem+".png"))
        for line in EXCLUSIVES:
            src = SOURCE/"animals"/(line.split()[0]+".glb")
            render_check(src,(OUT/"animals"/src.name).with_suffix(".png"))
        return
    for src in sources:
        if args and src.stem not in args:
            continue
        target = OUT/src.relative_to(SOURCE)
        target.parent.mkdir(parents=True,exist_ok=True)
        temp = target.parent / (".bake-"+uuid4().hex)
        temp.mkdir()
        try:
            paint(src,target,temp)
        finally:
            for item in temp.iterdir():
                item.unlink()
            temp.rmdir()
        print("BAKED", target, flush=True)


if __name__ == "__main__":
    main()
