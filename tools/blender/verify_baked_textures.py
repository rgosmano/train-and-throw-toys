"""Run with system Python and Pillow after bake_textures.py and its --checks pass."""
from collections import Counter
from functools import lru_cache
from io import BytesIO
import json
from pathlib import Path
import struct

from PIL import Image, ImageChops, ImageDraw, ImageStat
from animal_sheets import font

ART = Path(__file__).resolve().parents[2] / "art"
SOURCE = ART / "exports"
OUT = ART / "exports_tex"
SIZES = {"animals":256, "toys":256, "gym":512, "buildings":512}
EXCLUSIVES = {"CrystalUnicorn":"Crystal Unicorn", "CosmicCat":"Cosmic Cat", "ThunderPup":"Thunder Pup"}


class GLB:
    def __init__(self, path):
        data = path.read_bytes()
        magic,version,size,n,tag = struct.unpack_from("<4sIII4s",data)
        assert (magic,version,size,tag) == (b"glTF",2,len(data),b"JSON")
        self.doc = json.loads(data[20:20+n])
        self.binary = memoryview(data)[28+n:]
        self.parts = {node["name"]:node for node in self.doc["nodes"]}

    def view(self, index):
        v = self.doc["bufferViews"][index]
        start = v.get("byteOffset",0)
        return self.binary[start:start+v["byteLength"]]

    def read(self, index):
        a = self.doc["accessors"][index]
        fmt = {5121:"B",5123:"H",5125:"I",5126:"f"}[a["componentType"]]
        width = {"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}[a["type"]]
        unpack = struct.Struct("<"+fmt*width)
        view = self.doc["bufferViews"][a["bufferView"]]
        stride = view.get("byteStride",unpack.size)
        payload = self.view(a["bufferView"])
        start = a.get("byteOffset",0)
        return [unpack.unpack_from(payload,start+i*stride) for i in range(a["count"])]

    def paint(self, size):
        mat, = self.doc["materials"]
        img, = self.doc["images"]
        assert img["mimeType"] == "image/png" and "uri" not in img
        assert all("uri" not in b for b in self.doc["buffers"])
        base = mat["pbrMetallicRoughness"]
        assert base.get("baseColorFactor",[1]*4) == [1]*4
        ref = base["baseColorTexture"]
        assert ref.get("texCoord",0) == 0 and self.doc["textures"][ref["index"]]["source"] == 0
        image = Image.open(BytesIO(self.view(img["bufferView"])))
        assert image.format == "PNG" and image.size == (size,size)
        return image.convert("RGB")

    def triangles(self, name, paint=None):
        mesh = self.doc["meshes"][self.parts[name]["mesh"]]
        result = Counter()
        for p in mesh["primitives"]:
            attrs = p["attributes"]
            assert p.get("mode",4) == 4
            indices = [row[0] for row in self.read(p["indices"])]
            positions = self.read(attrs["POSITION"])
            if paint is None:
                index = attrs["COLOR_0"]
                assert self.doc["accessors"][index]["componentType"] == 5123
                colors = [srgb(raw) for raw in self.read(index)]
            else:
                assert "COLOR_0" not in attrs and p["material"] == 0
                colors = [paint.getpixel((int(u*paint.width),int(v*paint.height)))
                          for u,v in self.read(attrs["TEXCOORD_0"])]
            corners = list(zip(positions, colors))
            for i in range(0,len(indices),3):
                a,b,c = [corners[k] for k in indices[i:i+3]]
                assert a[1] == b[1] == c[1]
                # Canonicalize cyclic permutations but retain winding and multiplicity.
                result[min((a,b,c),(b,c,a),(c,a,b))] += 1
        return result


@lru_cache(None)
def srgb(rgba):
    assert rgba[3] == 65535
    return tuple(round(255*(12.92*x if x <= .0031308 else 1.055*x**(1/2.4)-.055))
                 for x in (c/65535 for c in rgba[:3]))


def check_file(path):
    group = path.parent.name
    rel = path.relative_to(SOURCE)
    source, baked = GLB(path), GLB(OUT/rel)
    image = baked.paint(SIZES[group])
    assert source.parts.keys() == baked.parts.keys()
    bounds = [[float("inf"),-float("inf")] for _ in range(3)]
    total = 0
    for name, node in baked.parts.items():
        assert set(node) <= {"mesh","name","translation"}
        assert {k:v for k,v in node.items() if k!="mesh"} == {
            k:v for k,v in source.parts[name].items() if k!="mesh"}
        original = source.triangles(name)
        actual = baked.triangles(name,image)
        assert actual == original, (rel,name,actual.total(),original.total(),
                                    next(iter(actual-original),None),next(iter(original-actual),None))
        assert 0 < actual.total() < 10000
        total += actual.total()
        offset = node.get("translation",(0,0,0))
        for triangle in actual:
            for vertex, _ in triangle:
                for axis,(low,high) in enumerate(bounds):
                    coord = vertex[axis]+offset[axis]
                    bounds[axis] = [min(low,coord),max(high,coord)]
    dims = [hi-lo for lo,hi in bounds]
    assert abs(bounds[1][0]) < 1e-5
    if group == "animals":
        manifest = path.with_suffix(".json")
        assert manifest.read_bytes() == (OUT/rel).with_suffix(".json").read_bytes()
        rig = json.loads(manifest.read_bytes())
        assert set(rig["parts"]) == set(baked.parts)
        assert max(abs(a-b) for a,b in zip(rig["size"],dims)) < 1e-5
        for name, part in rig["parts"].items():
            assert max(abs(a-b) for a,b in zip(part["pivot"],baked.parts[name].get("translation",(0,0,0)))) < 1e-5
        assert total < 3000
        if path.stem in EXCLUSIVES:
            assert rig["zone"] == 0 and rig["bodyType"] == "quad" and len(rig["parts"]) == 9
    return total,dims


def contact_sheet():
    canvas = Image.new("RGB",(1116,422),"#eef0f4")
    draw = ImageDraw.Draw(canvas)
    for i,(name,label) in enumerate(EXCLUSIVES.items()):
        x = 18+i*366
        draw.rounded_rectangle((x,18,x+348,403),radius=16,fill="#faf9f6")
        with Image.open(SOURCE/"animals"/(name+".png")) as img:
            portrait = img.convert("RGBA").resize((324,324),Image.Resampling.LANCZOS)
            canvas.paste(portrait,(x+12,25),portrait)
        draw.text((x+174,370),label,font=font(24,True),fill="#262b39",anchor="mm")
    canvas.save(SOURCE/"animals/exclusives_contact.png")


def render_delta(path, reference):
    def composite(p):
        with Image.open(p) as img:
            foreground = img.convert("RGBA")
            assert foreground.getchannel("A").getbbox()
            bg = Image.new("RGBA",img.size,"#e6e6e6")
            return Image.alpha_composite(bg,foreground).convert("RGB")
    a,b = composite(path),composite(reference)
    assert a.size == b.size
    return sum(ImageStat.Stat(ImageChops.difference(a,b)).mean)/3


def main():
    lines = ["# Textured model measurements","",
             "Each GLB contains one PNG atlas and one material. Bounds use game coordinates in studs "
             "(X width × Y height × Z depth), with +Y up and −Z forward. "
             "The triangle checks compare local positions, winding and paint on every face against the source GLB.",""]
    refs = {}
    for group,res in SIZES.items():
        paths = sorted((SOURCE/group).glob("*.glb"))
        assert {p.name for p in paths} == {p.name for p in (OUT/group).glob("*.glb")}
        lines.extend(["## "+group.title(),"","| File | Triangles | Texture (px) | Bounds (studs) |",
                      "|---|---:|---:|---|"])
        for path in paths:
            refs[path.stem] = path.with_suffix(".png")
            tris,dims = check_file(path)
            size = " × ".join(f"{x:.3f}" for x in dims)
            lines.append(f"| [{path.name}]({group}/{path.name}) | {tris:,} | {res} × {res} | {size} |")
        lines.append("")
    lines.extend(["## Cycles render checks","",
                  "A fresh Blender run rendered the textured meshes with their original studio cameras and lights. "
                  "Mean absolute RGB difference uses composited 8-bit previews, on a scale of 0–255.","",
                  "| Sample | Vertex-colour preview | Textured render | Mean absolute RGB difference |","|---|---|---|---:|"])
    checks = sorted(OUT.glob("check_*.png"))
    assert len(checks) == 3
    for p in checks:
        name = p.stem.removeprefix("check_")
        original = refs[name]
        delta = render_delta(p,original)
        assert delta < 3, (name,delta)
        lines.append(f"| {name} | [Original](../exports/{original.relative_to(SOURCE).as_posix()}) | "
                     f"[Textured]({p.name}) | {delta:.2f} |")
    for name in EXCLUSIVES:
        delta = render_delta(OUT/"animals"/(name+".png"),refs[name])
        assert delta < 3, (name,delta)
    contact_sheet()
    (OUT/"report.md").write_text("\n".join(lines)+"\n",encoding="utf-8")
    print(f"Verified {len(refs)} models and {len(checks)} sample renders.")


if __name__ == "__main__":
    main()
