"""Verify the shipped GLBs, compose five contact sheets, and tabulate rig measurements.

Run with system Python (Pillow) after animal_kit.py has completed in Blender.
"""
import ast
import json
import math
import re
import struct
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/exports/animals"
ZONES = ["Backyard Meadow", "Whispering Woods", "Sunny Savanna", "Frosty Tundra", "Magma Peaks"]
ACCENTS = ["#46694d", "#385953", "#8e5b2c", "#496782", "#774b55"]


def roster():
    source = (ROOT / "tools/blender/animal_kit.py").read_text(encoding="utf-8")
    tree = ast.parse(source)
    value = next(node.value for node in tree.body if isinstance(node, ast.Assign)
                 and any(getattr(target, "id", None) == "ROSTER" for target in node.targets))
    return [s.split() for s in ast.literal_eval(value).strip().splitlines()]


def inspect(row, zone):
    name, family, profile, length, ears, tail, *palette = row
    raw = (OUT / f"{name}.glb").read_bytes()
    assert struct.unpack_from("<4sII", raw) == (b"glTF", 2, len(raw))
    json_len, = struct.unpack_from("<I", raw, 12)
    gltf = json.loads(raw[20:20+json_len])
    binary = memoryview(raw)[28+json_len:]
    manifest = json.loads((OUT / f"{name}.json").read_text())
    assert (manifest["id"], manifest["zone"], manifest["bodyType"]) == (name, zone, family)
    assert not any(key in gltf for key in ("animations", "skins", "materials"))
    expected = {"Head", "Body"}
    two_legs = family in ("bird", "flyer") and profile != "dragon"
    expected.update(("LegL", "LegR") if two_legs else ("LegFL", "LegFR", "LegBL", "LegBR"))
    if family in ("bird", "flyer"):
        expected.update(("WingL", "WingR"))
    if ears != "none":
        expected.update(("EarL", "EarR"))
    if tail != "none":
        expected.add("Tail")
    parts = manifest["parts"]
    assert {node["name"] for node in gltf["nodes"]} == expected == set(parts)
    assert len(gltf["meshes"]) == len(gltf["nodes"]) == len(expected)
    lo, hi = [math.inf]*3, [-math.inf]*3
    tris = 0
    accessors = gltf["accessors"]
    animal_colors = set()
    expected_colors = {tuple(bytes.fromhex(value)) for value in palette}
    for node in gltf["nodes"]:
        part = parts[node["name"]]
        pivot = node.get("translation", (0, 0, 0))
        assert set(node) <= {"name", "mesh", "translation"}
        assert max(abs(a-b) for a,b in zip(pivot,part["pivot"])) < 1e-5
        assert bytes(part["color"]).hex().upper() in palette
        mesh = gltf["meshes"][node["mesh"]]
        assert mesh["name"] == node["name"]
        part_colors = set()
        for primitive in mesh["primitives"]:
            assert primitive.get("mode",4) == 4
            position = accessors[primitive["attributes"]["POSITION"]]
            color = accessors[primitive["attributes"]["COLOR_0"]]
            assert color["count"] == position["count"]
            assert color["componentType"] == 5123 and color["normalized"] and color["type"] == "VEC4"
            color_view = gltf["bufferViews"][color["bufferView"]]
            color_start = color_view.get("byteOffset",0) + color.get("byteOffset",0)
            color_stride = color_view.get("byteStride",8)
            rgba_values = {struct.unpack_from("<4H",binary,color_start+i*color_stride) for i in range(color["count"])}
            for *rgb,alpha in rgba_values:
                assert alpha == 65535
                linear = [channel/65535 for channel in rgb]
                srgb = tuple(round(255*(12.92*c if c <= .0031308 else 1.055*c**(1/2.4)-.055)) for c in linear)
                part_colors.add(srgb)
            assert position["componentType"] == 5126
            view = gltf["bufferViews"][position["bufferView"]]
            start = view.get("byteOffset",0) + position.get("byteOffset",0)
            for i in range(position["count"]):
                v = struct.unpack_from("<3f",binary,start+i*view.get("byteStride",12))
                for j in range(3):
                    lo[j] = min(lo[j], v[j]+pivot[j])
                    hi[j] = max(hi[j], v[j]+pivot[j])
            count = accessors[primitive["indices"]]["count"]
            assert count % 3 == 0
            tris += count//3
        assert tuple(part["color"]) in part_colors, (name,node["name"],part["color"],part_colors)
        animal_colors.update(part_colors)
    assert animal_colors <= expected_colors and 3 <= len(animal_colors) <= 5
    dims = [b-a for a,b in zip(lo,hi)]
    assert abs(lo[1]) < 1e-5 and abs(dims[2]-float(length)) < 1e-5
    assert max(abs(a-b) for a,b in zip(dims,manifest["size"])) < 1e-5
    assert 0 < tris < 3000
    # Upright species can swivel on a neck joint directly above the torso.
    head = next(n for n in gltf["nodes"] if n["name"] == "Head")
    head_pos = gltf["meshes"][head["mesh"]]["primitives"][0]["attributes"]["POSITION"]
    assert parts["Head"]["pivot"][2] + accessors[head_pos]["min"][2] < parts["Body"]["pivot"][2]
    assert (ROOT / "art/blender/animals" / f"{name}.blend").stat().st_size > 1000
    with Image.open(OUT / f"{name}.png") as im:
        assert im.size == (512,512) and im.format == "PNG"
        x,y,r,b = im.getchannel("A").getbbox()
        assert min(x,y,512-r,512-b) > 8
    return tris, dims, list(parts)


def font(size, bold=False):
    for face in (("segoeuib.ttf" if bold else "segoeui.ttf"), "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(face,size)
        except OSError:
            pass
    return ImageFont.load_default(size=size)


def sheet(zone, rows, *, card_color=None):
    paper = "#f1f0ec"
    canvas = Image.new("RGB",(1680,840),paper)
    d = ImageDraw.Draw(canvas)
    d.text((32,22), ZONES[zone-1], font=font(40,True), fill="#22262c")
    d.text((1648,43), f"ZONE {zone:02d}   /   ANIMAL MODELS", font=font(18,True),
           fill=ACCENTS[zone-1], anchor="rm")
    d.line((32,88,1648,88), fill=ACCENTS[zone-1],width=3)
    for i,row in enumerate(rows):
        name = row[0]
        left,top = 32+(i%5)*326,108+(i//5)*361
        d.rounded_rectangle((left,top,left+312,top+342),radius=14,
                            fill=card_color or ("#dce4e9" if zone==4 else "#fbfaf7"))
        with Image.open(OUT / f"{name}.png") as im:
            cutout = im.convert("RGBA").resize((290,290),Image.Resampling.LANCZOS)
            canvas.paste(cutout,(left+11,top+5),cutout)
        label = re.sub(r"(?<!^)(?=[A-Z])"," ",name)
        d.text((left+156,top+309),label,font=font(23,True),fill="#262b31",anchor="mm")
    canvas.save(OUT / f"zone{zone}_contact.png")


def main():
    animals = roster()
    assert len(animals) == len({row[0] for row in animals}) == 50
    report = ["# Animal rig measurements","",
              "Bounds are measured from exported GLB vertices, in studs, in X × Y × Z order (width × height × length). "
              "Part origins and manifest pivots use +Y up and −Z forward. Manifest colours are sRGB integers from 0 to 255.",""]
    for zone,title in enumerate(ZONES,1):
        rows = animals[(zone-1)*10:zone*10]
        report += [f"## {title}","", "| Animal ID | Triangles | Bounds (studs) | Rigid parts |",
                   "|---|---:|---|---|"]
        for row in rows:
            tris,dims,parts = inspect(row,zone)
            size = " × ".join(f"{v:.2f}" for v in dims)
            report.append(f"| {row[0]} | {tris:,} | {size} | {', '.join(parts)} |")
        sheet(zone,rows)
        report.append("")
    (OUT / "animal_report.md").write_text("\n".join(report),encoding="utf-8")
    print("Verified 50 GLBs and manifests and saved five contact sheets.")


if __name__ == "__main__":
    main()
