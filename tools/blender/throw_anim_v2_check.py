"""Blender -b --factory-startup -P this_file. The layouts use system Python/Pillow."""
import json
import math
from pathlib import Path
import subprocess
import sys
from uuid import uuid4

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve()
OUT = HERE.parents[2] / "art" / "anim"
BEATS = [(0,"Ready"),(7,"Gather"),(12,"Full coil"),(15,"Plant / lead"),
         (17,"Release"),(19,"Extension"),(23,"Swing through"),(27,"Landing"),
         (33,"Step back"),(37,"Rebound"),(41,"Nod"),(45,"Rest")]
# Wind-up camera offset relative to its look target, at the start of the dolly.
VIEWS = [("Profile",(-1,0,.095)),("Three-quarter",(-9.5,-11.5,.9))]


def between(frames, f):
    """Match PlayerAnim's endpoint-clamped Catmull-Rom playback."""
    i, k = int(f), f % 1
    around = [frames[max(0,min(len(frames)-1,i+j))]["joints"] for j in (-1,0,1,2)]
    return {name: [b+.5*k*(c-a+k*(2*a-5*b+4*c-d+k*(3*b-a-3*c+d)))
                   for a,b,c,d in zip(*(j[name] for j in around))]
            for name in around[1]}


def layouts(directory):
    from PIL import Image, ImageDraw, ImageFont

    def font(size):
        return ImageFont.truetype("segoeui.ttf",size)

    bg, ink, accent = "#172a31", "#f2f6f1", "#8bddca"
    def make_sheet(target, title, subtitle, groups):
        # Six columns keep neighboring poses readable at full size.
        tile, margin, header, band, footer = 288, 18, 88, 42, 34
        width = margin*2+6*tile
        height = header+len(groups)*(band+2*(tile+footer))+margin
        sheet = Image.new("RGB",(width,height),bg)
        draw = ImageDraw.Draw(sheet)
        draw.text((margin,8),title,font=font(31),fill=ink)
        draw.text((margin,52),subtitle,font=font(18),fill=accent)
        y = header
        for name,version,view in groups:
            draw.text((margin,y+4),name,font=font(23),fill=ink)
            y += band
            for n,(f,beat) in enumerate(BEATS):
                x = margin+(n%6)*tile
                top = y+(n//6)*(tile+footer)
                sample = min(36,f) if version==1 else f
                with Image.open(directory/f"{version}-{view}-{sample}.png") as pic:
                    sheet.paste(pic.resize((tile-2,tile-2),Image.Resampling.LANCZOS),(x,top))
                label = beat if version==2 else ("Release + 3.8f" if f==17 else "Rest held" if f>36 else "v1")
                draw.text((x+6,top+tile),f"F{f:02}   {label}",font=font(18),fill=ink)
            y += 2*(tile+footer)
        sheet.save(OUT/target)
    make_sheet("throw_v2_contact.png","Overhand throw   /   Pose review",
               "30 fps    /    1.50 seconds    /    Ball leaves the glove at F17",
               [("Profile",2,0),("Front-right   /   wind-up camera angle",2,1)])
    make_sheet("throw_v1_vs_v2.png","Overhand throw   /   Same-clock comparison",
               "Identical profile camera and elapsed frames. The original reaches rest at F36.",
               [("Original    /    release 0.44 s",1,0),("Cinematic    /    release 17/30 s",2,0)])
    for view,(name,_) in enumerate(VIEWS):
        tile = 166
        result = Image.new("RGB",(8*tile,6*(tile+21)),bg)
        draw = ImageDraw.Draw(result)
        for f in range(46):
            x,y = (f%8)*tile,(f//8)*(tile+21)
            with Image.open(directory/f"2-{view}-{f}.png") as pic:
                result.paste(pic.resize((tile,tile),Image.Resampling.LANCZOS),(x,y))
            draw.text((x+5,y+tile),f"F{f:02}",font=font(15),fill=ink)
        result.save(OUT/f"throw_v2_{name.lower()}_frames.png")


def main():
    import bpy
    from mathutils import Vector
    sys.path.insert(0,str(HERE.parent))
    from throw_anim import build_rig, skeleton
    from throw_anim_check import replay
    from kitlib import render_rig

    clip = json.loads((OUT/"throw.json").read_text())
    original = json.loads((OUT/"throw_v1.json").read_text())
    frames = clip["frames"]
    assert clip["fps"] == 30 and clip["release"] == 17/30 and clip["length"] == 1.5
    assert len(frames) == 46
    names = {p[0] for p in skeleton()}
    max_delta = 0
    for i,frame in enumerate(frames):
        assert frame["joints"].keys()==names and abs(frame["t"]-i/30)<1e-7
        for joint,v in frame["joints"].items():
            assert len(v)==(6 if joint=="Root" else 3) and all(map(math.isfinite,v))
            if i:
                prev = frames[i-1]["joints"][joint]
                max_delta = max(max_delta,*[abs(a-b) for a,b in zip(v[-3:],prev[-3:])])
    assert max_delta < math.pi
    roots = [Vector(item["joints"]["Root"][:3]) for item in frames]
    assert max(r.z for r in roots)-min(r.z for r in roots)<=1.5 and (roots[-1]-roots[0]).length<=.2

    # Reference matrices are read before discarding the entire author scene.
    # They participate only in the assertions. JSON drives the visible rig.
    bpy.ops.wm.open_mainfile(filepath=str(OUT/"throw_v2.blend"))
    scene = bpy.context.scene
    reference = []
    for f in range(len(frames)):
        scene.frame_set(f)
        reference.append({p.name:p.matrix.copy() for p in bpy.data.objects["R15 cinematic throw"].pose.bones})
    for name in names:
        assert max((reference[0][name].col[k]-reference[-1][name].col[k]).length for k in range(4))<1e-5
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rig = build_rig("Playback from JSON")
    shoot = render_rig(target_z=2.6)
    scene = bpy.context.scene
    scene.camera.data.clip_end = 1500
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "AgX"
    scene.cycles.samples = 5
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 12
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.49,.64,.72,1)
    bpy.ops.mesh.primitive_plane_add(size=1600)
    floor = bpy.context.object
    floor.location.z = -.008
    mat = bpy.data.materials.new("Slate")
    mat.diffuse_color = (.17,.24,.27,1)
    floor.data.materials.append(mat)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,radius=.255)
    ball = bpy.context.object
    for label,col in [("Toy lime",(.56,.88,.045,1)),("Toy seam",(.98,.94,.63,1))]:
        mat = bpy.data.materials.new(label)
        mat.diffuse_color = col
        mat.use_nodes = True
        mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = col
        ball.data.materials.append(mat)
    for face in ball.data.polygons:
        face.use_smooth=True
        face.material_index=int(abs(face.center.z)<.045)

    # Sample subframes with the same Catmull-Rom kernel as PlayerAnim.
    # For a rolling shoe, the toe stays planted even when the heel rises.
    # Lightweight FK for the sole tests between sampled poses.
    from mathutils import Matrix, Euler, Quaternion
    def foot_points(joints,side,weight=1):
        def blended_rotation(angles):
            basis = Euler(angles,"ZYX")
            if weight < 1:
                basis = Quaternion().slerp(basis.to_quaternion(),weight)
            return basis.to_matrix().to_4x4()
        root = joints["Root"]
        world = Matrix.Translation(weight*Vector(root[:3])+Vector((0,2,0)))
        world @= blended_rotation(root[-3:])
        for joint, offset in [("Hip",(.5 if side=="Right" else -.5,0,0)),
                              ("Knee",(0,-.822,0)),("Ankle",(0,-.926,0))]:
            world @= Matrix.Translation(offset) @ blended_rotation(joints[side+joint])
        return [world@Vector((x,-.252,z)) for x in (-.5,.5) for z in (-.5,.5)]

    plants = {"Left":[(0,7),(15,28),(36,45)],"Right":[(0,1),(7,19),(27,36),(43,45)]}
    anchor_delta = penetration = sampled_delta = blended_delta = 0
    for side,windows in plants.items():
        for tick in range(45*4+1):
            f = tick/4
            pose = between(frames,f)
            feet = foot_points(pose,side)
            penetration = max(penetration,-min(p.y for p in feet))
            for first,last in windows:
                if first <= f <= last:
                    start = foot_points(frames[first]["joints"],side)
                    # Front edge, which stays fixed in the rear-foot pivot.
                    err = max((feet[k]-start[k]).length for k in (0,2))
                    anchor_delta=max(anchor_delta,err)
                    if f < .07*30:
                        u = f/(.07*30)
                        onset = foot_points(pose,side,u*u*(3-2*u))
                        blended_delta=max(blended_delta,*[(onset[k]-start[k]).length for k in (0,2)])
                    if tick%4==0:
                        sampled_delta=max(sampled_delta,err)
    print(f"CONTACT sampled={sampled_delta:.7f}, at 120 Hz={anchor_delta:.7f}, "
          f"penetration={penetration:.7f}, blended onset={blended_delta:.7f}",flush=True)
    assert sampled_delta < .001 and max(anchor_delta,penetration,blended_delta)<.025
    directory = OUT/("v2-review-"+uuid4().hex)
    directory.mkdir()
    peaks = []
    max_err=0
    try:
        for version,data in [(2,clip),(1,original)]:
            grips=[]
            for f,entry in enumerate(data["frames"]):
                parts = replay(rig,entry["joints"])
                if version==2:
                    peaks.append(parts["RightWrist"].translation.y)
                    for bone in rig.pose.bones:
                        ref = reference[f][bone.name]
                        max_err = max(max_err,*[(bone.matrix.col[k]-ref.col[k]).length for k in range(4)])
                grips.append(rig.pose.bones["RightWrist"].matrix.copy())
            if version==2:
                assert max_err<.00002 and peaks.index(max(peaks))==17, (max_err,peaks.index(max(peaks)))
            samples = range(46) if version==2 else sorted({min(36,f) for f,_ in BEATS})
            release = data["release"]*30
            i = int(release)
            grip = grips[i].lerp(grips[i+1],release-i)
            palm = Vector((0,-.40,0))
            velocity=(grips[i+1]@palm-grips[i-1]@palm)*15
            for f in samples:
                replay(rig,data["frames"][f]["joints"])
                t = (f-release)/30
                ball.location = grips[f]@palm if t<=0 else grip@palm+velocity*t+Vector((0,0,-16))*t*t
                ball.rotation_mode = "QUATERNION"
                ball.rotation_quaternion = (grips[f] if t<=0 else grip).to_quaternion()
                ball.hide_render = t>.13
                for view,(_,direction) in enumerate(VIEWS if version==2 else VIEWS[:1]):
                    size=512 if f in dict(BEATS) or version==1 else 200
                    shoot(direction,(0,-.88,2.55),8.35,str(directory/f"{version}-{view}-{f}.png"),(size,size))
        subprocess.run(["python","-B",str(HERE),"--layout",str(directory)],check=True)
    finally:
        # Only files from this run have ever been placed in this directory.
        for path in directory.glob("*.png"):
            path.unlink()
        directory.rmdir()
    print(f"690 poses matched; matrix error={max_err:.8f}, maximum component step={max_delta:.4f} rad, "
          f"release hand height={max(peaks):.3f}, root depth span={max(r.z for r in roots)-min(r.z for r in roots):.3f}",flush=True)


def check_mesh_contacts():
    """Report head/limb intersections, distinguishing real contact from camera overlap."""
    import bpy
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    sys.path.insert(0,str(HERE.parent))
    from throw_anim import build_rig
    from throw_anim_check import replay
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rig = build_rig("JSON mesh contact audit")
    graph = bpy.context.evaluated_depsgraph_get()
    frames = json.loads((OUT/"throw.json").read_text())["frames"]
    results = {side+part:[] for side in ("Left","Right") for part in ("UpperArm","LowerArm","Hand")}
    # Rigid proxies share the rig's origin, so the evaluated BVHs are in
    # one coordinate space, including the original bevels and tapers.
    palm = Vector((0,-.40,0))
    closest_ball = (float("inf"), 0)
    for tick in range(4*(len(frames)-1)+1):
        f = tick/4
        replay(rig,between(frames,f))
        head = BVHTree.FromObject(bpy.data.objects["Head"],graph)
        for part,hits in results.items():
            limb = BVHTree.FromObject(bpy.data.objects[part],graph)
            if head.overlap(limb):
                hits.append(f)
        if f <= 17:
            center = rig.pose.bones["RightWrist"].matrix @ palm
            point, normal, _, distance = head.find_nearest(center)
            signed = distance if (center-point).dot(normal) >= 0 else -distance
            closest_ball = min(closest_ball, (signed-.255, f))
    print("HEAD CONTACTS",results,flush=True)
    print("Held ball to head minimum clearance (studs, frame)",closest_ball,flush=True)


if __name__=="__main__":
    if "--layout" in sys.argv:
        layouts(Path(sys.argv[-1]))
    elif "--mesh-contacts" in sys.argv:
        check_mesh_contacts()
    else:
        main()
