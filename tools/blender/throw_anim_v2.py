"""Author the cinematic R15 throw. Run with Blender -b --factory-startup -P."""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from throw_anim import B, DATA, ZERO, build_rig, curves, orient_pair, rotation
import throw_anim

END, RELEASE = 45, 17
BLEND = DATA.with_name("throw_v2.blend")
BACKUP = DATA.with_name("throw_v1.json")


def track(rig, name, keys, location=False):
    bone = rig.pose.bones[name]
    bone.rotation_mode = "ZYX"
    for frame, value in [(0, ZERO), *keys, (END, ZERO)]:
        if location:
            bone.location = value
        else:
            bone.rotation_euler = tuple(map(math.radians, value))
        bone.keyframe_insert(data_path="location" if location else "rotation_euler",
                             frame=frame, group=name)


def ease(t):
    return t*t*t*(10 + t*(-15 + 6*t))


def foot_target(frame, side):
    # The coordinates refer to the neutral sole, with pitch around its
    # heel or toe edge. Horizontal translation occurs only in the air.
    if side == "Left":
        start = (-.5, 0)
        flights = [(7, 15, (-.72, -1.05), .38, 11),
                   (28, 36, (-.5, 0), .27, 8)]
    else:
        start = (.5, 0)
        flights = [(1, 7, (.59, .43), .18, -7),
                   (19, 27, (.60, -.86), .57, -23),
                   (36, 43, (.5, 0), .16, 6)]
    x, z = start
    y = pitch = 0
    for first, last, dest, lift, roll in flights:
        if frame < first:
            break
        if frame < last:
            t = (frame-first)/(last-first)
            arc = math.sin(math.pi*t)**2
            mix = ease(t)
            x, z = x+(dest[0]-x)*mix, z+(dest[1]-z)*mix
            y, pitch = lift*arc, roll*arc
            break
        x, z = dest
    if side == "Right" and 14 < frame < 24:
        if frame <= 19:
            pitch -= 28*ease((frame-14)/5)
        else:
            pitch -= 28*(1-ease((frame-19)/5))
    foot = rotation(pitch)
    edge = Vector((0, 0, .5 if pitch > 0 else -.5))
    ankle = Vector((x, y, z)) + edge + foot @ (Vector((0,.252,0))-edge)
    return ankle, foot


def solve_lower_body(rig):
    # Solve every exported sample. Lower the pelvis where either leg would
    # otherwise overextend, so planted soles never have to chase the hips.
    root = rig.pose.bones["Root"]
    ground_poses = []
    for f in range(END+1):
        bpy.context.scene.frame_set(f)
        pelvis = root.rotation_euler.to_matrix()
        origin = Vector(root.location) + Vector((0,2,0))
        targets = []
        for side, sign in (("Left",-1), ("Right",1)):
            ankle, foot = foot_target(f, side)
            offset = pelvis @ Vector((sign*.5,0,0))
            reach = ankle-origin-offset
            # Leave a little knee bend at full stride so interpolating the
            # exported angles never has to pass through a locked knee.
            reserve = .027*ease(min(1,f/4,(END-f)/4))
            cap = math.sqrt(max(0, (1.748-reserve)**2-reach.x**2-reach.z**2))
            targets.append((side, ankle, foot, offset, ankle.y-offset.y+cap))
        origin.y = min(origin.y, *(target[-1] for target in targets))
        ground_poses.append((origin,pelvis,targets))
    heights = [pose[0].y for pose in ground_poses]
    for f,(origin,pelvis,targets) in enumerate(ground_poses):
        # Ease into reach constraints on the way in and out of a contact.
        if 1 < f < END-1:
            nearby = (heights[f-2]+4*heights[f-1]+6*heights[f]+4*heights[f+1]+heights[f+2])/16
            origin.y = min(origin.y,nearby)
        root.location = origin-Vector((0,2,0))
        root.keyframe_insert(data_path="location", index=1, frame=f, group="Root")
        for side, ankle, foot, offset, _ in targets:
            d = pelvis.transposed() @ (ankle-origin-offset)
            thigh, shin = .822, .926
            acos = lambda v: math.acos(max(-1,min(1,v)))
            span = d.length
            knee = math.pi-acos((thigh**2+shin**2-span**2)/(2*thigh*shin))
            pitch = math.atan2(-d.z, math.hypot(d.x,d.y))
            pitch += acos((thigh**2+span**2-shin**2)/(2*thigh*span))
            hip = Matrix.Rotation(math.atan2(d.x,-d.y),3,"Z") @ Matrix.Rotation(pitch,3,"X")
            shin_rot = Matrix.Rotation(-knee,3,"X")
            for suffix, mat in (("Hip",hip), ("Knee",shin_rot),
                                ("Ankle",(pelvis@hip@shin_rot).transposed()@foot)):
                bone = rig.pose.bones[side+suffix]
                bone.rotation_mode = "ZYX"
                bone.rotation_euler = mat.to_euler("ZYX") if 0 < f < END else ZERO
                bone.keyframe_insert(data_path="rotation_euler",frame=f,group=bone.name)


def author(rig):
    track(rig,"Root",[(4,(-.07,-.10,.03)),(10,(.20,-.23,.24)),
                      (13,(.18,-.38,.14)),(14,(.12,-.43,-.01)),(16,(-.13,-.31,-.39)),
                      (20,(-.34,-.23,-.66)),(25,(-.31,-.28,-.72)),
                      (29,(-.05,-.18,-.63)),(34,(.16,-.17,-.42)),
                      (39,(-.05,-.065,.02)),(43,(0,-.015,0))], True)
    track(rig,"Root",[(7,(4,-15,3)),(11,(6,-20,5)),(14,(0,12,-2)),
                      (17,(-7,29,-5)),(22,(-11,35,-6)),(29,(-5,16,-4)),
                      (37,(2,-4,1))])
    track(rig,"Waist",[(8,(4,-18,3)),(12,(7,-30,7)),(14,(5,-33,6)),
                       (16,(2,-7,9)),(18,(-10,13,-2)),(23,(-22,20,-9)),
                       (29,(-17,13,-5)),(37,(4,-3,1)),(41,(1,-1,0))])
    track(rig,"LeftShoulder",[(6,(34,10,-8)),(11,(93,17,-22)),
                              (14,(99,9,-21)),(17,(33,12,-12)),(21,(-16,0,-10)),
                              (28,(-12,2,7)),(37,(6,1,-4))])
    track(rig,"LeftElbow",[(8,(14,0,0)),(13,(6,0,0)),(18,(65,0,0)),
                           (22,(86,0,0)),(30,(41,0,0)),(39,(4,0,0))])
    track(rig,"LeftWrist",[(12,(-11,3,-4)),(19,(14,-4,3)),(30,(5,0,0))])
    track(rig,"RightElbow",[(5,(31,0,0)),(10,(84,0,0)),(13,(106,0,0)),
                            (15,(102,0,0)),(16,(78,0,0)),(17,(39,0,0)),
                            (19,(12,0,0)),(22,(25,0,0)),(26,(47,0,0)),
                            (32,(34,0,0)),(38,(7,0,0)),(42,(4,0,0))])
    track(rig,"RightWrist",[(8,(-12,4,6)),(14,(-30,5,12)),(16,(-34,6,14)),
                            (17,(-13,3,7)),(19,(31,-4,-11)),(23,(17,-2,-7)),
                            (29,(5,0,-3)),(38,(-3,0,1))])
    curves(rig)
    # Specify upper-arm direction and bend plane in world axes. The offset
    # upper-arm attachment is included when constructing the rest basis.
    shoulder = rig.pose.bones["RightShoulder"]
    shoulder.rotation_mode = "QUATERNION"
    previous = None
    for f, upper, lower in [
        (0,None,None),(5,(.62,-.57,.54),(.29,-.42,.85)),
        (10,(.841,.166,.515),(-.259,.920,.294)),(13,(.974,.218,.061),(-.413,.613,.673)),
        (15,(.830,.370,-.418),(.130,.310,.942)),(16,(.656,.468,-.592),(.491,.541,.683)),
        (17,(.249,.650,-.718),(.371,.926,.073)),(19,(-.070,.148,-.987),(-.398,.592,-.701)),
        (22,(-.48,-.31,-.82),(-.73,-.43,-.49)),
        (26,(-.62,-.65,-.48),(-.85,-.52,.06)),(30,(-.43,-.78,-.46),(-.70,-.68,-.20)),
        (37,(.60,-.79,.07),(.10,-.99,.05)),(45,None,None)]:
        bpy.context.scene.frame_set(f)
        q = Matrix.Identity(3).to_quaternion()
        if upper:
            bend = rig.pose.bones["RightElbow"].rotation_euler.x
            rest = orient_pair((.5,-.729,0),(0,-math.cos(bend),-math.sin(bend)))
            chest = B.transposed() @ rig.pose.bones["Waist"].matrix.to_3x3()
            q = (chest.transposed() @ orient_pair(upper,lower) @ rest.transposed()).to_quaternion()
        if previous:
            q.make_compatible(previous)
        shoulder.rotation_quaternion = q
        shoulder.keyframe_insert(data_path="rotation_quaternion",frame=f,group=shoulder.name)
        previous = q
    # Gaze stays on the lane. A small delayed fraction of chest movement
    # carries into the head, followed by a single independent finishing nod.
    neck = rig.pose.bones["Neck"]
    neck.rotation_mode = "ZYX"
    history = []
    for f in range(END+1):
        bpy.context.scene.frame_set(f)
        chest = B.transposed() @ rig.pose.bones["Waist"].matrix.to_3x3()
        history.append(chest.to_quaternion())
        carry = .105 * (1-ease(max(0,(f-41)/4)))
        gaze = Matrix.Identity(3).to_quaternion().slerp(history[max(0,f-2)],carry).to_matrix()
        nod = -9*math.sin(math.pi*(f-36)/9)**2 if f >= 36 else 0
        # Tip the head away from the tucked sleeve as the rear foot takes weight.
        t = min(1, max(0, (f-22)/5), max(0, (36-f)/6))
        landing = t*t*(3-2*t)
        neck.rotation_euler = (chest.transposed() @ gaze
                               @ rotation(nod, -4*landing, -2*landing)).to_euler("ZYX")
        neck.keyframe_insert(data_path="rotation_euler",frame=f,group="Neck")
    solve_lower_body(rig)
    curves(rig)


def main():
    if not BACKUP.exists():
        original = DATA.read_bytes()
        if json.loads(original)["release"] != .44:
            raise ValueError("The original v1 clip is required before authoring.")
        BACKUP.write_bytes(original)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end, scene.render.fps = 0, END, 30
    rig = build_rig("R15 cinematic throw")
    author(rig)
    rig.animation_data.action.name = "Throw v2"
    for f,title in [(0,"Ready"),(12,"Coil"),(15,"Plant"),(17,"Release"),
                    (26,"Wrap"),(37,"Rebound"),(41,"Nod"),(45,"Rest")]:
        scene.timeline_markers.new(title,frame=f)
    throw_anim.END, throw_anim.RELEASE = END, RELEASE/30
    throw_anim.export(rig)
    scene.frame_set(0)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))


if __name__ == "__main__":
    main()
