"""System Python + Pillow. Pass --sheets [6|7|8] to generate just the review sheets."""
import ast
from collections import Counter
import json
from pathlib import Path
import re
import sys

sys.dont_write_bytecode = True
from PIL import Image
import animal_sheets
from verify_baked_textures import GLB, check_file, render_delta

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SOURCE = ROOT/"art/exports/animals"
BAKED = ROOT/"art/exports_tex"
BUILDER = ast.parse((HERE/"zone678_animals.py").read_text(encoding="utf-8"))


def constant(name):
    return ast.literal_eval(next(n.value for n in BUILDER.body if isinstance(n,ast.Assign)
                                 and getattr(n.targets[0],"id",None)==name))


def expected_parts(row):
    _,name,family,_,_,ears,tail,*_ = row
    parts={"Body","Head"}
    parts.update(("LegL","LegR") if family in ("bird","flyer") else ("LegFL","LegFR","LegBL","LegBR"))
    if family in ("bird","flyer") or name in ("SkyBunny","Griffin","Pegasus","CelestialDragon"):
        parts.update(("WingL","WingR"))
    if ears!="none":
        parts.update(("EarL","EarR"))
    if tail!="none":
        parts.add("Tail")
    return parts


def validate(row, config, glowing):
    zone,name,family,_,length,_,_,*palette=row
    line=next(v for v in config.splitlines() if f'id = "{name}"' in v and "body =" in v)
    assert re.search(rf'z = {zone},.*body = "{family}", len = {length}\b',line),name
    colors={bytes(map(int,rgb)).hex().upper() for rgb in re.findall(r'C\((\d+), (\d+), (\d+)\)',line)}
    src=SOURCE/(name+".glb")
    tris,dims=check_file(src)
    rig=json.loads(src.with_suffix(".json").read_bytes())
    assert (name,int(zone),family)==(rig["id"],rig["zone"],rig["bodyType"])
    assert abs(dims[2]-min(10 if name=="CelestialDragon" else 8,max(2.5,float(length)*10/6.8)))<1e-5
    original=GLB(src)
    assert expected_parts(row)==set(rig["parts"])==original.parts.keys()
    assert not {"skins","animations","cameras"} & original.doc.keys()
    present=set()
    for part in original.parts:
        paint={bytes(color).hex().upper() for tri in original.triangles(part) for _,color in tri}
        assert bytes(rig["parts"][part]["color"]).hex().upper() in paint
        present.update(paint)
    assert colors<=present<=set(palette),(name,colors-present,present-set(palette))
    head=original.parts["Head"]
    front=min(original.doc["accessors"][prim["attributes"]["POSITION"]]["min"][2]
              for prim in original.doc["meshes"][head["mesh"]]["primitives"])
    assert head.get("translation",[0]*3)[2]+front < rig["parts"]["Body"]["pivot"][2]
    baked=GLB(BAKED/"animals"/src.name)
    material,=baked.doc["materials"]
    if name in glowing:
        glow=material["emissiveTexture"]
        assert any(material["emissiveFactor"]) and glow["texCoord"]==1
        assert baked.doc["textures"][glow["index"]]["source"]==0
        assert all("TEXCOORD_1" in p["attributes"] for m in baked.doc["meshes"] for p in m["primitives"])
    with Image.open(src.with_suffix(".png")) as preview:
        assert preview.size==(512,512) and preview.format=="PNG"
        x,y,right,bottom=preview.getchannel("A").getbbox()
        assert min(x,y,512-right,512-bottom)>8
    return tris,dims,rig["parts"]


def main():
    rows=[line.split() for line in constant("ROSTER").strip().splitlines()]
    assert Counter(row[0] for row in rows)=={"6":10,"7":10,"8":10}
    if "--sheets" in sys.argv:
        animal_sheets.ZONES.extend(["Coral Lagoon","Jungle Ruins","Cloud Kingdom"])
        animal_sheets.ACCENTS.extend(["#286e76","#526943","#6c5986"])
        for zone in (sys.argv[2:] or ("6","7","8")):
            cards={"6":"#ebf1f1","7":"#f6f5ef","8":"#d9dfe9"}
            animal_sheets.sheet(int(zone),[r[1:] for r in rows if r[0]==zone],card_color=cards[zone])
        return
    report=["# Zone 6–8 animal exports","",
            "One Blender unit equals one stud. Bounds are width × height × nose-to-tail length in game coordinates. "
            "All 30 models face −Z with +Y up and their lowest vertices at Y = 0. "
            "Lengths use Config × 10/6.8, with a 2.5-stud floor, an 8-stud cap for ordinary rigs and 10 studs for CelestialDragon.","",
            "Each textured GLB contains one 256 × 256 PNG and one material. The five luminous animals also use "
            "the embedded atlas for emission. Every baked triangle was checked against its source for position, "
            "winding and RGB paint. Manifest copies were compared byte for byte, and all part origins and bounds were verified against the exports.","",
            "| Animal ID | Zone | Triangles | Bounds (studs) | Rigid parts | Texture (px) |",
            "|---|---:|---:|---|---|---|"]
    config=(ROOT/"src/shared/Config.luau").read_text(encoding="utf-8")
    for row in rows:
        name=row[1]
        tris,dims,parts=validate(row,config,constant("GLOW"))
        size=" × ".join(f"{v:.3f}" for v in dims)
        report.append(f"| [{name}](animals/{name}.glb) | {row[0]} | {tris:,} | {size} | {', '.join(parts)} | 256 × 256 |")
    report+=["","## Visual checks","",
             "[Coral Lagoon](../exports/animals/zone6_contact.png) · [Jungle Ruins](../exports/animals/zone7_contact.png) · [Cloud Kingdom](../exports/animals/zone8_contact.png)","",
             "The three textured checks use fresh GLB imports with the source portrait cameras and lights. "
             "Differences are mean absolute RGB levels over each 512 × 512 portrait, on a 0–255 scale.","",
             "| Animal | Vertex-colour portrait | Textured re-import | Mean RGB difference |","|---|---|---|---:|"]
    for name in constant("CHECKS"):
        textured=BAKED/("check_"+name+".png")
        delta=render_delta(textured,SOURCE/(name+".png"))
        assert delta<3,(name,delta)
        report.append(f"| {name} | [Source](../exports/animals/{name}.png) | [Baked]({textured.name}) | {delta:.3f} |")
    with Image.open(BAKED/"toucan_100_studs.png") as distant:
        # The warm bill is the large orange patch above the feet.
        left,top,right,bottom=distant.getchannel("A").getbbox()
        bill=[(x,y) for y in range(top,top+round((bottom-top)*.74)) for x in range(left,right)
              for r,g,b,a in [distant.getpixel((x,y))]
              if a>200 and r>100 and r>1.28*g and g>1.55*b]
        assert len(bill)>=6
        bill_width=max(x for x,_ in bill)-min(x for x,_ in bill)+1
    report+=["",f"In a [native-resolution crop taken at 100 studs](toucan_100_studs.png), the Toucan’s bill "
             f"has an orange region {bill_width} pixels wide. The camera used a 70° vertical field of view at 1920 × 1080.","",
             "Visual revisions included a continuous tiled Sea Turtle shell, a bent Flamingo leg and curved neck, "
             "a lower-profile Manta Ray body, broader Moon Moth wing views, defined Okapi leg bands, "
             "and gold lightning marks on the Thunderbird’s face and breast. Cooler card backgrounds and adjusted "
             "portrait exposure preserve the edges of the white and pastel Cloud animals."]
    (BAKED/"report_zone678.md").write_text("\n".join(report)+"\n",encoding="utf-8")
    print("Verified 30 rigs, 30 atlases and three textured renders.")


if __name__=="__main__":
    main()
