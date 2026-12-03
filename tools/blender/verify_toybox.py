"""Verify Job D from the delivered files and assemble the prop inventory."""
from pathlib import Path
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps

from verify_baked_textures import GLB

ROOT=Path(__file__).resolve().parents[2]
ART=ROOT/"art"
PROPS=ART/"exports_tex/props"
TILES=ART/"exports/textures"
UI=ART/"exports/ui"
GROUPS=[
    ("Shared","GiantCrayon RubberDuck SpinningTop StackingRings ToyBlockStack Marble PegTree LollipopTree Cloud ZoneGate"),
    ("Backyard Meadow","FlowerPinwheel PicnicBasket WateringCan"),
    ("Whispering Woods","CardboardPine ToadstoolStool AcornPlush"),
    ("Sunny Savanna","SandPail SandCastle CardboardAcacia"),
    ("Frosty Tundra","IceCubeStack SnowGlobe CottonPine"),
    ("Magma Peaks","PlayDoughVolcano CrayonSpike LavaLamp")]
HEIGHTS={"GiantCrayon":12,"RubberDuck":6,"SpinningTop":5,"StackingRings":8,"ToyBlockStack":9,
         "Marble":3,"PegTree":14,"LollipopTree":12,"ZoneGate":30,"CardboardPine":16,
         "CardboardAcacia":14,"CottonPine":14,"PlayDoughVolcano":20}
WIDTHS={"Cloud":30,"ZoneGate":90}
TEXTURES=["playmat_"+s for s in "abc"]+["block_"+s for s in "ABCDEFGH"]+["block_plain","felt","crayon"]
UI_SIZES={**{"banner_"+s:(512,160) for s in ("lucky","superlucky","insane","legendary")},
          "lucky_paw":(256,256),"header_stripes":(256,64),"meter_frame":(128,512)}


def font(n,bold=False):
    return ImageFont.truetype("C:/Windows/Fonts/"+("segoeuib.ttf" if bold else "segoeui.ttf"),n)


def label(name):
    return re.sub(r"(?<=[a-z])(?=[A-Z])"," ",name).replace("Play Dough","Play-Dough")


def contact():
    canvas=Image.new("RGB",(1256,1378),"#F4EBDB")
    d=ImageDraw.Draw(canvas)
    d.text((34,20),"Giant Toy Box",fill="#3D3642",font=font(40,True))
    d.text((1220,48),"WORLD PROPS   /   25",font=font(17,True),fill="#675968",anchor="rm")
    shared=GROUPS[0][1].split()
    zones=[names.split() for _,names in GROUPS[1:]]
    for row in range(5):
        for col in range(5):
            i=0 if row<2 else col+1
            name=shared[row*5+col] if row<2 else zones[col][row-2]
            x=26+col*242
            y=91+row*252
            d.rounded_rectangle((x,y,x+233,y+243),14,fill="#FFFCF6")
            portrait=Image.open(PROPS/(name+".png")).convert("RGBA")
            portrait.thumbnail((210,183),Image.Resampling.LANCZOS)
            canvas.paste(portrait,(x+(233-portrait.width)//2,y+8),portrait)
            d.text((x+15,y+191),label(name),font=font(19,True),fill="#3D3642")
            d.text((x+15,y+217),GROUPS[i][0],font=font(14),fill=["#635A54","#547952","#377364","#916333","#467994","#966154"][i])
    canvas.save(PROPS/"props_contact.png")


def review_images():
    # The full 1024-pixel repeats are formed before scaling the review contact.
    sheet=Image.new("RGB",(1040,900),"#35323C")
    d=ImageDraw.Draw(sheet)
    for i,name in enumerate(TEXTURES):
        img=Image.open(TILES/(name+".png"))
        repeat=Image.new("L",(1024,1024))
        for x in (0,512):
            for y in (0,512):
                repeat.paste(img,(x,y))
        x,y=i%5*208,i//5*296
        thumb=repeat.resize((200,200),Image.Resampling.LANCZOS)
        sheet.paste(thumb,(x+4,y+14))
        # Show a native-resolution sample centred on the four-way join.
        sheet.paste(repeat.crop((412,490,612,532)),(x+4,y+220))
        d.text((x+6,y+265),name,font=font(16),fill="white")
    sheet.save(ART/".jobd-tiles.png")
    sheet=Image.new("RGB",(650,385),"#52576D")
    for i,(name,size) in enumerate(UI_SIZES.items()):
        img=Image.open(UI/(name+".png")).resize(tuple(s//2 for s in size),Image.Resampling.LANCZOS)
        xy=[(15,10),(15,98),(15,186),(15,274),(300,40),(302,224),(530,57)][i]
        sheet.paste(img,xy,img)
    sheet.save(ART/".jobd-ui.png")


def inspect_prop(name):
    g=GLB(PROPS/(name+".glb"))
    atlas=g.paint(256)
    total=0
    bounds=[]
    for node in g.doc["nodes"]:
        assert set(node)<={"mesh","name","translation"},name
        offset=node.get("translation",[0,0,0])
        tris=g.triangles(node["name"],atlas)
        assert len({pixel for tri in tris for pos,pixel in tri})>=2,name
        total+=tris.total()
        bounds.extend(np.asarray(pos)+offset for tri in tris for pos,pixel in tri)
        for prim in g.doc["meshes"][node["mesh"]]["primitives"]:
            assert not any(key.startswith("COLOR_") for key in prim["attributes"]),name
    lo,hi=np.min(bounds,axis=0),np.max(bounds,axis=0)
    dims=hi-lo
    assert 0<total<5000 and abs(lo[1])<.0001,(name,total,lo)
    assert np.max(np.abs((hi+lo)[[0,2]]))<.0001,(name,lo,hi)
    if name in HEIGHTS:
        assert abs(dims[1]-HEIGHTS[name])<.001,(name,dims)
    if name in WIDTHS:
        assert abs(dims[0]-WIDTHS[name])<.001,(name,dims)
    return total,dims


def report():
    report_path=PROPS/"report.md"
    lines=["# Giant Toy Box asset inventory","",
           "The 25 placement-ready GLBs use glTF +Y up with the display face toward −Z and a floor-centred origin. Dimensions are measured from exported triangle positions in studs. Each model uses one embedded 256 × 256 PNG, one material and UV-mapped colour. The previews show the reimported GLBs.","",
           "The snow globe and lava lamp have open-front shells so their interiors stay visible with opaque paint. Unspecified prop heights were chosen against the five-stud character.","",
           "| File | Bytes | Dimensions (studs or px) | Triangles |",
           "|---|---:|---|---:|"]
    def row(path,size="—",tris="—"):
        import os
        rel=os.path.relpath(path,PROPS).replace("\\","/")
        link=path.relative_to(ROOT).as_posix()
        lines.append(f"| [{link}]({rel}) | {path.stat().st_size:,} | {size} | {tris} |")
    def raster(path,expected=None):
        with Image.open(path) as img:
            img.load()
            assert img.format=="PNG"
            if expected:
                assert img.size==expected
            row(path,f"{img.width} × {img.height}")
    for group,names in GROUPS:
        for name in names.split():
            tris,dims=inspect_prop(name)
            row(PROPS/(name+".glb")," × ".join(f"{v:.2f}" for v in dims),f"{tris:,}")
            raster(PROPS/(name+".png"),(480,480))
            row(ART/"blender/props"/(name+".blend"))
    for name in TEXTURES:
        path=TILES/(name+".png")
        with Image.open(path) as img:
            assert img.mode=="L"
            field=np.array(img)
            assert np.mean(field>=170)>.90
        raster(path,(512,512))
    for name,size in UI_SIZES.items():
        path=UI/(name+".png")
        with Image.open(path) as img:
            assert img.mode=="RGBA" and img.getchannel("A").getextrema()[0]==0
            if name=="meter_frame":
                assert img.getchannel("A").crop((51,45,78,467)).getextrema()==(0,0)
        raster(path,size)
    raster(PROPS/"props_contact.png")
    for rel in ("prompts/toybox-world.md","tools/blender/toybox_tiles.py","tools/blender/toybox_props.py",
                "tools/blender/toybox_ui.py","tools/blender/verify_toybox.py"):
        row(ROOT/rel)
    lines+=["","All 14 grayscale textures were reviewed as 2 × 2 repeats. All seven UI pieces were checked at 50% display size.",""]
    report_path.write_text("\n".join(lines),encoding="utf-8")


if __name__=="__main__":
    if "--review" in sys.argv:
        contact()
        review_images()
    else:
        report()

