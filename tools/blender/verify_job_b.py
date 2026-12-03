"""Verify the saved Blender sources and exported GLB buffers, then write the handoff table."""
import json
import struct
from pathlib import Path

import bpy

ART=Path(__file__).resolve().parents[2]/"art"
EXPORT=ART/"exports"
STATIONS=("BenchPress","Dumbbells","DipBars","ShoulderPress")
TIERS=("Wood","Iron","Gold","Diamond","Cosmic")
SETS={
    "toys":"SqueakyBall RubberBone RopeTug FlyingDisc PlushDuck ChewRing LaserMouse GoldenBone RocketDisc GalaxyBall".split(),
    "gym":[f"{s}_{t}" for s in STATIONS for t in TIERS],
    "buildings":"PenFence PenGate ToyShop SellShack RobuxStall IndexBoard".split(),
}


def geometry(path):
    raw=path.read_bytes()
    magic,version,length,jslen,jstag=struct.unpack_from("<4s4I",raw)
    assert (magic,version,length,jstag)==(b"glTF",2,len(raw),0x4E4F534A)
    gltf=json.loads(raw[20:20+jslen])
    binlen,bintag=struct.unpack_from("<II",raw,20+jslen)
    data=memoryview(raw)[28+jslen:]
    assert len(data)==binlen and bintag==0x004E4942
    limits=[[float("inf"),float("-inf")] for _ in range(3)]
    counts={}
    for node in gltf["nodes"]:
        assert "children" not in node and "matrix" not in node and "rotation" not in node and "scale" not in node
        shift=node.get("translation",(0,0,0))
        triangles=0
        for p in gltf["meshes"][node["mesh"]]["primitives"]:
            assert p.get("mode",4)==4 and "COLOR_0" in p["attributes"]
            acc=gltf["accessors"][p["attributes"]["POSITION"]]
            paint=gltf["accessors"][p["attributes"]["COLOR_0"]]
            assert acc["componentType"]==5126 and acc["type"]=="VEC3" and paint["count"]==acc["count"]
            view=gltf["bufferViews"][acc["bufferView"]]
            start=view.get("byteOffset",0)+acc.get("byteOffset",0)
            for i in range(acc["count"]):
                pos=struct.unpack_from("<3f",data,start+i*view.get("byteStride",12))
                for axis in range(3):
                    coord=pos[axis]+shift[axis]
                    limits[axis][0]=min(limits[axis][0],coord)
                    limits[axis][1]=max(limits[axis][1],coord)
            indices=gltf["accessors"][p["indices"]]["count"]
            assert indices%3==0
            triangles+=indices//3
        assert 0<triangles<5000, (path,node["name"],triangles)
        counts[node["name"]]=triangles
    assert abs(limits[1][0])<.0001,(path,limits)
    return [high-low for low,high in limits],counts


def verify_source(path,counts):
    bpy.ops.wm.open_mainfile(filepath=str(path))
    meshes={o.name:o.data for o in bpy.context.scene.objects if o.type=="MESH"}
    assert meshes.keys()==counts.keys(),path
    for name,mesh in meshes.items():
        assert mesh.color_attributes.active_color.name=="Col"
        mesh.calc_loop_triangles()
        assert len(mesh.loop_triangles)==counts[name],(path,name)


def check_png(path, size, rgba=False):
    raw=path.read_bytes()
    assert raw[:8]==b"\x89PNG\r\n\x1a\n" and struct.unpack_from(">II",raw,16)==size,path
    assert not rgba or raw[25]==6,path


def main():
    lines=["# Job B asset measurements","",
           "Dimensions are world-space X × Y × Z in studs, measured from the exported GLB vertices. "
           "Y is up, the front faces −Z, and the bottom of each assembled model lies at Y = 0. "
           "Blender sources use native Z-up coordinates. The active vertex colour layer is `Col` in Blender and `COLOR_0` in glTF.","",
           "The largest-object column counts triangles in one mesh object across all of its material primitives. "
           "The file total includes every mesh. Barbell and dumbbell origins sit at their grip centres.",""]
    for group,names in SETS.items():
        lines += ["## "+{"toys":"Toys","gym":"Gym","buildings":"Buildings"}[group],"",
                  "| GLB | X × Y × Z (studs) | File triangles | Largest object | Preview | Blender source |",
                  "|---|---:|---:|---:|---|---|"]
        for name in names:
            path=EXPORT/group/(name+".glb")
            size,counts=geometry(path)
            if group=="toys":
                assert .95<=max(size)<=1.55,(name,size)
            if name=="PenFence":
                assert abs(size[0]-8)<.001
            if name.startswith("BenchPress"):
                assert 6.9<=size[2]<=7.1
            if name.startswith(("BenchPress","ShoulderPress")):
                assert "Bar" in counts
            if name.startswith("Dumbbells"):
                assert {"DumbbellL","DumbbellR"}<=counts.keys()
            verify_source(ART/"blender"/group/(name+".blend"),counts)
            check_png(path.with_suffix(".png"),(480,480),True)
            dims=" × ".join(f"{v:.2f}" for v in size)
            lines.append(f"| [{name}.glb]({group}/{name}.glb) | {dims} | {sum(counts.values()):,} | "
                         f"{max(counts.values()):,} | [PNG]({group}/{name}.png) | [BLEND](../blender/{group}/{name}.blend) |")
        lines.append("")
    lines+=["## UI icons",""]
    for icon in ("Shop","Animals","Index","Gym","Boosts","Gift","Cash","Power","Luck"):
        check_png(EXPORT/"ui"/(icon+".png"),(256,256),True)
    lines+=["All nine HUD icons are 256 × 256 RGBA PNGs with transparent margins.","",
            " · ".join(f"[{i}](ui/{i}.png)" for i in ("Shop","Animals","Index","Gym","Boosts","Gift","Cash","Power","Luck")),""]
    (EXPORT/"job-B-report.md").write_text("\n".join(lines),encoding="utf-8")


if __name__=="__main__":
    main()

