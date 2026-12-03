"""Author the 30 fps one-shot. Run headless with --factory-startup -P."""
import json
import math
from pathlib import Path
import sys

import bpy
import bmesh
from mathutils import Euler, Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from kitlib import Kit, box

ART = Path(__file__).resolve().parents[2] / "art"
BLEND = ART / "blender" / "throw.blend"
DATA = ART / "anim" / "throw.json"
FPS, END, RELEASE = 30, 36, 0.44
# Roblox right, up, back in the Blender scene. Both bases are right-handed.
B = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))
ZERO = (0, 0, 0)
RAD = math.radians


def skeleton():
    # Positions are in Roblox studs above the sole. Classic characterR15.rbxm
    # rest part bounds and RigAttachment positions, rounded to .001 studs.
    parts = [
        ("Root", None, "LowerTorso", (0,2,0), (0,2.2,0), (2,.4,1), "Belt"),
        ("Waist","Root","UpperTorso",(0,2.4,0),(0,3.2,0),(2,1.6,1),"Jersey"),
        ("Neck","Waist","Head",(0,4,0),(0,4.5,0),(2,1,1),"Skin"),
    ]
    for side, s in (("Right",1), ("Left",-1)):
        def limb(joint, parent, part, px, py, cx, cy, height, color):
            parts.append((side+joint, parent, side+part, (s*px,py,0),
                          (s*cx,cy,0), (1,height,1), color))
        limb("Shoulder","Waist","UpperArm",1,3.763,1.5,3.369,1.169,"Sleeve")
        limb("Elbow",side+"Shoulder","LowerArm",1.5,3.034,1.5,2.776,1.052,"Skin")
        limb("Wrist",side+"Elbow","Hand",1.5,2.275,1.5,2.15,.3,"Grip" if s==1 else "Skin")
        limb("Hip","Root","UpperLeg",.5,2,.5,1.579,1.217,"Denim")
        limb("Knee",side+"Hip","LowerLeg",.5,1.178,.5,.799,1.193,"Denim")
        limb("Ankle",side+"Knee","Foot",.5,.252,.5,.15,.3,"Shoe")
    return parts


def build_rig(name):
    hrp = bpy.data.objects.new("HumanoidRootPart",None)
    bpy.context.collection.objects.link(hrp)
    hrp.location = B @ Vector((0,2.35,0))
    hrp.empty_display_size = .18
    arm = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name, arm)
    bpy.context.collection.objects.link(rig)
    rig.parent = hrp
    rig.matrix_parent_inverse = Matrix.Translation(-hrp.location)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    # Short parallel bones place each rotation gizmo at the Motor6D pivot with
    # Roblox parent-frame axes. Limb lengths come from the next pivot offset.
    for joint, parent, _, pivot, *_ in skeleton():
        bone = arm.edit_bones.new(joint)
        bone.head = B @ Vector(pivot)
        bone.tail = bone.head + Vector((0,0,.24))
        bone.align_roll(Vector((0,1,0)))
        if parent:
            bone.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.display_type = "STICK"
    kit = Kit(name + " blocks")
    bindings = {}
    for joint, _, part, _, center, size, color in skeleton():
        label = part + "_" + color
        bm = kit(label)
        origin = B @ Vector(center)
        box(bm, origin, (size[0],size[2],size[1]), .085 if part=="Head" else .055)
        if part.endswith(("Arm","Leg")):
            # Classic mesh bounding boxes overlap at the elbows and knees.
            # Narrow the ends inside their neighbors while keeping the full
            # width at midshaft, so squared proxies don't share surface faces.
            bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                                   plane_co=origin,plane_no=(0,0,1),dist=.00001)
            for v in bm.verts:
                offset = v.co-origin
                taper = 1-.14*abs(offset.z)/(size[1]/2)
                v.co.x = origin.x+offset.x*taper
                v.co.y = origin.y+offset.y*taper
        bindings[label] = joint
    # The face identifies the forward axis in the three-quarter view.
    for s in (-1,1):
        eye = ("R" if s == 1 else "L") + "Eye_Ink"
        box(kit(eye), B @ Vector((s*.35,4.56,-.50)), (.105,.025,.13), .012)
        bindings[eye] = "Neck"
    kit.build()
    kit.paint({"Jersey":(32,133,148), "Belt":(39,85,100), "Sleeve":(68,164,167),
               "Skin":(224,164,115), "Grip":(228,89,39), "Denim":(49,67,93),
               "Shoe":(98,136,155), "Ink":(38,46,52)})
    for label, obj in kit.objs.items():
        material = obj.data.materials[0]
        material.diffuse_color = material.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value
        bone = bindings[label]
        group = obj.vertex_groups.new(name=bone)
        group.add(list(range(len(obj.data.vertices))), 1, "REPLACE")
        mod = obj.modifiers.new("Rigid segment", "ARMATURE")
        mod.object = rig
        obj.parent = rig
        obj.name = label.split("_")[0]
    return rig


def rotation(x=0, y=0, z=0):
    return Euler(tuple(map(RAD,(x,y,z))), "ZYX").to_matrix()


def angle_keys(rig, joint, keys):
    p = rig.pose.bones[joint]
    p.rotation_mode = "ZYX"  # Blender order that evaluates Rx @ Ry @ Rz
    for frame, angles in [(0,ZERO), *keys, (36,ZERO)]:
        p.rotation_euler = tuple(map(RAD,angles))
        p.keyframe_insert(data_path="rotation_euler",frame=frame,group=joint)


def orient_pair(axis, hint):
    a = Vector(axis).normalized()
    b = Vector(hint)
    b = (b - a*b.dot(a)).normalized()
    return Matrix((a,b,a.cross(b))).transposed()


def curves(rig):
    anim = rig.animation_data
    bag = anim.action.layers[0].strips[0].channelbag(anim.action_slot)
    for curve in bag.fcurves:
        for key in curve.keyframe_points:
            key.interpolation = "BEZIER"
            key.handle_left_type = key.handle_right_type = "AUTO_CLAMPED"
        curve.update()


def author(rig):
    scene = bpy.context.scene
    p = rig.pose.bones
    # Body counters the stride, with the pelvis reversing before the chest.
    angle_keys(rig,"Root",[(6,(2,-8,1)),(9,(4,-13,3)),(11,(2,-5,2)),
                           (13,(-4,16,-3)),(16,(-7,21,-4)),(25,(-4,12,-2)),(32,(1,-2,.5))])
    angle_keys(rig,"Waist",[(6,(3,-11,3)),(11,(8,-28,7)),(12,(5,-15,5)),
                            (14,(-10,16,-5)),(18,(-18,23,-8)),(25,(-14,16,-6)),(32,(2,-3,1))])
    angle_keys(rig,"Neck",[(9,(-5,19,-4)),(11,(-6,23,-7)),(14,(6,-18,5)),
                           (20,(15,-26,9)),(26,(10,-19,6)),(32,(-2,3,-1))])
    root = p["Root"]
    for f, pt in [(0,ZERO),(6,(.10,-.07,.06)),(10,(.22,-.13,.13)),
                  (12,(.04,-.17,-.07)),(13,(-.07,-.202,-.19)),(15,(-.18,-.18,-.35)),(20,(-.22,-.18,-.41)),
                  (26,(-.15,-.13,-.31)),(32,(.025,-.03,.025)),(36,ZERO)]:
        root.location = pt
        root.keyframe_insert(data_path="location",frame=f,group="Root")

    angle_keys(rig,"LeftShoulder",[(5,(40,3,-14)),(10,(91,8,-18)),(12,(82,6,-21)),
                                   (15,(39,5,-26)),(20,(-13,-6,-24)),(26,(-17,-3,-14)),(32,(4,0,-3))])
    angle_keys(rig,"LeftElbow",[(6,(18,0,0)),(10,(10,0,0)),(14,(40,0,0)),
                                (18,(60,0,0)),(25,(34,0,0)),(32,(3,0,0))])
    angle_keys(rig,"LeftWrist",[(10,(-9,2,-3)),(16,(12,-5,4)),(25,(6,-3,2)),(32,(-2,0,0))])
    elbow = [(5,36),(9,85),(11,97),(12,91),(13,37),(14,12),(16,9),(20,31),(25,43),(31,9),(33,3)]
    angle_keys(rig,"RightElbow",[(f,(a,0,0)) for f,a in elbow])
    angle_keys(rig,"RightWrist",[(7,(-8,2,4)),(11,(-24,4,9)),(12,(-28,5,10)),
                                 (13,(-17,3,7)),(15,(23,-4,-8)),(19,(15,-3,-6)),(25,(6,0,-4)),(32,(-3,0,1))])
    curves(rig)
    # Direct the elbow and forearm in world space at sparse silhouette keys.
    # The off-centre shoulder attachment has a half-stud lateral lever arm.
    shoulder = p["RightShoulder"]
    shoulder.rotation_mode = "QUATERNION"
    last = None
    for f, direction, forearm in [
        (0,None,None),(5,(.60,-.48,.65),(.25,-.72,.58)),
        (10,(.68,.39,.62),(-.24,.92,.35)),(11,(.72,.52,.50),(-.10,.89,.38)),
        (12,(.81,.52,-.16),(.24,.84,.63)),(13,(.47,.90,-.21),(.12,.96,-.40)),
        (15,(.35,.32,-.88),(-.28,.12,-.96)),(18,(-.29,-.18,-.94),(-.68,-.40,-.53)),
        (24,(-.62,-.61,-.50),(-.82,-.56,.05)),(27,(-.46,-.72,-.52),(-.70,-.69,-.18)),
        (32,(.59,-.79,.14),(.15,-.98,.1)),(36,None,None)]:
        scene.frame_set(f)
        if direction is None:
            q = Matrix.Identity(3).to_quaternion()
        else:
            bend = p["RightElbow"].rotation_euler.x
            rest = orient_pair((.5,-.729,0),(0,-math.cos(bend),-math.sin(bend)))
            desired = orient_pair(direction,forearm) @ rest.transposed()
            chest = B.transposed() @ p["Waist"].matrix.to_3x3()
            q = (chest.transposed() @ desired).to_quaternion()
        if last is not None:
            q.make_compatible(last)
        shoulder.rotation_quaternion = q
        shoulder.keyframe_insert(data_path="rotation_quaternion",frame=f,group="RightShoulder")
        last = q
    curves(rig)
    legs(rig)
    curves(rig)


def legs(rig):
    # Hand-key the feet in ground space. Solve the knee triangle at those poses
    # against the evaluated hip. Roll around a toe/heel edge for contact.
    # Each tuple contains frame, left sole xyz, left pitch, right sole xyz, right pitch.
    steps = [
        (0,(-.5,0,0),0,(.5,0,0),0),(4,(-.51,.025,-.01),2,(.5,0,0),0),
        (7,(-.54,.18,-.16),8,(.5,0,0),0),(10,(-.60,.25,-.42),9,(.5,0,0),0),
        (12,(-.66,.09,-.70),6,(.5,0,0),0),(13,(-.66,0,-.78),3,(.5,0,0),-4),
        (15,(-.66,0,-.78),0,(.5,0,0),-15),(18,(-.66,0,-.78),0,(.5,0,0),-27),
        (21,(-.66,0,-.78),0,(.5,0,0),-31),(25,(-.66,0,-.78),0,(.5,0,0),-22),
        (27,(-.66,.02,-.74),-4,(.5,0,0),-13),(30,(-.58,.12,-.39),-7,(.5,0,0),-3),
        (32,(-.53,.07,-.12),3,(.5,0,0),0),(34,(-.5,0,0),1,(.5,0,0),0),
        (36,(-.5,0,0),0,(.5,0,0),0)]
    previous = {}
    for frame, left, lp, right, rp in steps:
        bpy.context.scene.frame_set(frame)
        root = rig.pose.bones["Root"]
        root_pos = B.transposed() @ root.head
        pelvis = B.transposed() @ root.matrix.to_3x3()
        for side,s,sole,pitch in (("Left",-1,left,lp),("Right",1,right,rp)):
            foot = rotation(pitch)
            edge = Vector((0,0,.5 if pitch>0 else -.5))
            ankle = Vector(sole) + edge + foot @ (Vector((0,.252,0))-edge)
            d = pelvis.transposed() @ (ankle-root_pos) - Vector((s*.5,0,0))
            span = min(d.length,1.748)
            cosine = lambda a: math.acos(max(-1,min(1,a)))
            thigh, shin = .822,.926
            k = math.pi-cosine((thigh**2+shin**2-span**2)/(2*thigh*shin))
            hip_pitch = math.atan2(-d.z,math.hypot(d.x,d.y))+cosine((thigh**2+span**2-shin**2)/(2*thigh*span))
            hip = Matrix.Rotation(math.atan2(d.x,-d.y),3,"Z") @ Matrix.Rotation(hip_pitch,3,"X")
            knee = Matrix.Rotation(-k,3,"X")
            for joint,rot in (("Hip",hip),("Knee",knee),("Ankle",(pelvis@hip@knee).transposed()@foot)):
                name = side+joint
                bone = rig.pose.bones[name]
                bone.rotation_mode = "ZYX"
                e = rot.to_euler("ZYX")
                if name in previous:
                    e.make_compatible(previous[name])
                bone.rotation_euler = e if 0 < frame < END else ZERO
                previous[name] = e
                bone.keyframe_insert(data_path="rotation_euler",frame=frame,group=name)


def export(rig):
    frames, previous = [], {}
    for frame in range(END+1):
        bpy.context.scene.frame_set(frame)
        joints = {}
        for p in rig.pose.bones:
            rest = p.bone.matrix_local
            posed = p.matrix
            if p.parent:
                rest = p.parent.bone.matrix_local.inverted() @ rest
                posed = p.parent.matrix.inverted() @ posed
            # Rotate a parent-relative rest delta into the declared Roblox axes.
            delta = rest.inverted() @ posed
            axes = B.transposed() @ p.bone.matrix_local.to_3x3()
            rot = axes @ delta.to_3x3() @ axes.transposed()
            e = rot.to_euler("ZYX",previous[p.name]) if p.name in previous else rot.to_euler("ZYX")
            previous[p.name] = e
            values = list(axes @ delta.translation) if p.name == "Root" else []
            joints[p.name] = [round(v,7) if abs(v)>5e-7 else 0 for v in [*values,*e]]
        frames.append({"t":round(frame/FPS,8),"joints":joints})
    DATA.parent.mkdir(parents=True,exist_ok=True)
    DATA.write_text(json.dumps(dict(fps=FPS,length=END/FPS,release=RELEASE,frames=frames),allow_nan=False,
                               separators=(",",":")).replace('},{"t"', '},\n{"t"')+"\n",encoding="utf-8")


def preview_toy(grips):
    """Preview prop only. Input matrices are wrist pivots in Blender world space."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,radius=.255)
    toy = bpy.context.object
    toy.name = "Practice ball"
    for name,color in (("Lime rubber",(.60,.86,.07,1)),("Ivory seam",(.97,.88,.60,1))):
        material = bpy.data.materials.new(name)
        material.diffuse_color = color
        toy.data.materials.append(material)
    for face in toy.data.polygons:
        face.use_smooth = True
        face.material_index = int(.02 < abs(face.center.z) < .075)
    # Place the ball just beyond the palm. After the release event, continue
    # along the world-space hand tangent; the game supplies its own projectile.
    palm = Vector((0,-.38,0))
    release_frame = RELEASE*FPS
    lower = int(release_frame)
    release_grip = grips[lower].lerp(grips[lower+1],release_frame-lower)
    origin = release_grip @ palm
    velocity = ((grips[lower+1] @ palm)-(grips[lower-1] @ palm))*(FPS/2)
    for f,grip in enumerate(grips):
        elapsed = (f-release_frame)/FPS
        toy.location = grip@palm if elapsed<=0 else origin+velocity*elapsed+Vector((0,0,-16))*elapsed**2
        toy.rotation_mode = "QUATERNION"
        toy.rotation_quaternion = (grip if elapsed<=0 else release_grip).to_quaternion()
        toy.keyframe_insert(data_path="location",frame=f)
        toy.keyframe_insert(data_path="rotation_quaternion",frame=f)
    # Preserve contact through 0.44 s, between game samples 13 and 14.
    toy.location = origin
    toy.keyframe_insert(data_path="location",frame=release_frame)
    curves(toy)
    return toy


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.frame_start,scene.frame_end,scene.render.fps = 0,END,FPS
    rig = build_rig("R15 Throw")
    author(rig)
    rig.animation_data.action.name = "Overhand toy throw"
    for f,label in [(0,"Ready"),(11,"Loaded"),(13,"Release 0.44 s"),(24,"Across"),(32,"Rebound"),(36,"Rest")]:
        scene.timeline_markers.new(label,frame=f)
    export(rig)
    grips = []
    for f in range(END+1):
        scene.frame_set(f)
        grips.append(rig.pose.bones["RightWrist"].matrix.copy())
    preview_toy(grips)
    scene.frame_set(0)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            view = area.spaces.active
            view.region_3d.view_rotation = Vector((-.55,-1,.15)).to_track_quat("Z","Y")
            view.region_3d.view_distance = 9
            view.region_3d.view_location = (0,-.35,2.5)
            view.shading.color_type = "MATERIAL"
            view.overlay.show_extras = False
    bpy.context.preferences.filepaths.save_version = 0
    BLEND.parent.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))


if __name__ == "__main__":
    main()
