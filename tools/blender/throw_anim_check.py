"""Rebuild and render JSON playback, then compare with the saved Blender action."""
import json
import math
import subprocess
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Vector
import OpenImageIO as oiio

sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from throw_anim import BLEND, DATA, build_rig, skeleton, preview_toy
from kitlib import render_rig

REVIEW = (0,6,12,13,15,18,24,30,36)
PHASE = ("Ready","Load","Elbow leads","Release","Extension","Follow-through","Across","Recovery","Rest")
VIEWS = (("SIDE",(-1,0,.065)),("THREE-QUARTER",(.55,-1,.18)))
# Explicit Roblox-to-Blender change of basis. Rebuild in Roblox space first.
WORLD = Matrix(((-1,0,0,0),(0,0,1,0),(0,1,0,0),(0,0,0,1)))


def data_frames():
    clip = json.loads(DATA.read_text(encoding="utf-8"))
    assert (clip["fps"],clip["length"],clip["release"]) == (30,1.2,.44)
    frames = clip["frames"]
    assert len(frames) == 37
    names = {part[0] for part in skeleton()}
    for i,frame in enumerate(frames):
        assert abs(frame["t"]-i/30) < 1e-7 and frame["joints"].keys() == names
        for name,values in frame["joints"].items():
            assert len(values)==(6 if name=="Root" else 3) and all(map(math.isfinite,values))
    return frames


def authored_positions():
    bpy.ops.wm.open_mainfile(filepath=str(BLEND))
    rig = bpy.data.objects["R15 Throw"]
    poses = []
    for f in range(37):
        bpy.context.scene.frame_set(f)
        poses.append({p.name:p.matrix.copy() for p in rig.pose.bones})
    return poses


def replay(rig, joints):
    # Motor6D equation: child = parent @ C0 @ Transform @ inverse(C1).
    # Part origins are at box centers, while bone origins are joint pivots.
    parts,centers = {},{}
    for joint,parent,_,pivot,center,*_ in skeleton():
        vec = joints[joint]
        translation = vec[:3] if joint=="Root" else (0,0,0)
        rx,ry,rz = vec[-3:]
        transform = Matrix.Translation(translation)
        for axis,ang in zip("XYZ",(rx,ry,rz)):
            transform = transform @ Matrix.Rotation(ang,4,axis)
        parent_center = centers[parent] if parent else Vector((0,2.35,0))
        parent_world = parts[parent] if parent else Matrix.Translation(parent_center)
        pivot,center = Vector(pivot),Vector(center)
        at_joint = parent_world @ Matrix.Translation(pivot-parent_center) @ transform
        centers[joint] = center
        parts[joint] = at_joint @ Matrix.Translation(center-pivot)
        # Assign the pose directly on a clean rig. The basis conversion at the
        # right maps native Blender bone axes to the R15 rest frame.
        p = rig.pose.bones[joint]
        rest_axes = WORLD.transposed() @ p.bone.matrix_local.to_3x3().to_4x4()
        p.matrix = WORLD @ at_joint @ rest_axes
        bpy.context.view_layer.update()
    return parts


def contact_sheet(paths):
    width,height = 2*512,554
    sheet = oiio.ImageBuf(oiio.ImageSpec(width*3,height*3,3,oiio.UINT8))
    alg = oiio.ImageBufAlgo
    alg.fill(sheet,(.092,.138,.17))
    labels = []
    for i,f in enumerate(REVIEW):
        x,y = (i%3)*width,(i//3)*height
        for j,(label,_) in enumerate(VIEWS):
            img = oiio.ImageBuf(str(paths[f,j]))
            assert alg.paste(sheet,x+j*512,y+42,0,0,alg.channels(img,(0,1,2)))
            title = f"F{f:02}   {f/30:.2f}s    {PHASE[i]}" if j==0 else label
            if j==0:
                title += "    /    SIDE"
            labels.append(f"drawtext=fontfile='C\\:/Windows/Fonts/segoeui.ttf':text='{title}':"
                          f"x={x+j*512+18}:y={y+9}:fontsize=20:fontcolor=white")
    target = DATA.with_name("throw_contact.png")
    subprocess.run(["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","rgb24",
                    "-s",f"{width*3}x{height*3}","-i","pipe:0","-vf",",".join(labels),
                    "-frames:v","1",str(target)],input=sheet.get_pixels(oiio.UINT8).tobytes(),check=True)
    print("CONTACT",target,flush=True)


def main():
    frames = data_frames()
    reference = authored_positions()
    for name,first in reference[0].items():
        assert all((first.col[c]-reference[-1][name].col[c]).length < .00001 for c in range(4)),name
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rig = build_rig("R15 JSON playback")
    shoot = render_rig(target_z=2.6)
    scene = bpy.context.scene
    scene.cycles.samples = 6
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "AgX"
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.56,.66,.72,1)
    bpy.ops.mesh.primitive_plane_add(size=200)
    floor = bpy.context.object
    floor.name = "Ground"
    floor.location.z = -.005
    mat = bpy.data.materials.new("Ground slate")
    mat.diffuse_color = (.22,.29,.32,1)
    floor.data.materials.append(mat)
    paths,hand_heights = {},[]
    grips = []
    max_pos,max_axis = 0,0
    directory = DATA.parent / "throw_frames"
    directory.mkdir(exist_ok=True)
    for f,frame in enumerate(frames):
        parts = replay(rig,frame["joints"])
        for p in rig.pose.bones:
            expected = reference[f][p.name]
            pos_error = (expected.translation-p.head).length
            axis_error = max((expected.col[c].xyz-p.matrix.col[c].xyz).length for c in range(3))
            max_pos,max_axis = max(pos_error,max_pos),max(axis_error,max_axis)
            assert max(pos_error,axis_error)<.00002, (f,p.name,pos_error,axis_error)
        hand = parts["RightWrist"].translation
        hand_heights.append(hand.y)
        grips.append(rig.pose.bones["RightWrist"].matrix.copy())
        if f in REVIEW:
            soles = [min((parts[s+"Ankle"]@Vector((x,-.15,z))).y for x in (-.5,.5) for z in (-.5,.5))
                     for s in ("Left","Right")]
            if f in (13,15):
                assert abs(soles[0]) < .001, (f,"left foot plant",soles[0])
            print(f"F{f:02} hand {tuple(round(v,3) for v in hand)} soles {soles}",flush=True)
    preview_toy(grips)
    for f in REVIEW:
        scene.frame_set(f)
        replay(rig,frames[f]["joints"])
        for j,(_,direction) in enumerate(VIEWS):
            path = directory/f"{f:02}-{j}.png"
            shoot(direction,(0,-.80,2.7),7.45,str(path),(512,512))
            paths[f,j] = path
    contact_sheet(paths)
    peak = hand_heights.index(max(hand_heights))
    assert peak == round(.44*30), ("release apex",peak)
    print(f"37 x 15 poses matched. Max pivot {max_pos:.8f} studs, max unit axis {max_axis:.8f}. "
          f"Highest throwing hand F{peak} at {max(hand_heights):.3f} studs.",flush=True)


if __name__ == "__main__":
    main()
