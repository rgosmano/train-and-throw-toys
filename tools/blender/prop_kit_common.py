"""Shared geometry, vertex paint and headless output for the Job B prop kits."""
from collections import defaultdict
from math import cos, pi, sin
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

import kitlib

ART = Path(__file__).resolve().parents[2] / "art"
INK = "352940"
CREAM = "FFEDC2"
CORAL = "F36A54"
TEAL = "29BBA6"
GOLD = "FFBE4B"


class Model:
    """Author in Blender Z-up with the shopfront toward -Y; convert at build."""
    def __init__(self, name):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name = name
        self.parts = defaultdict(dict)

    def mesh(self, color, part):
        colors = self.parts[part or self.name]
        if color not in colors:
            colors[color] = bmesh.new()
        return colors[color]

    def box(self, center, size, color, bevel=.04, part=None):
        kitlib.box(self.mesh(color, part), center, size, min(bevel, min(size) * .23))

    def oval(self, center, radii, color, part=None, seg=16, rings=8):
        kitlib.ell(self.mesh(color, part), center, radii, useg=seg, vseg=rings)

    def rod(self, start, end, radius, color, part=None, sides=12):
        kitlib.tube(self.mesh(color, part), [start, end], radius, segs=sides)

    def tube(self, points, radius, color, part=None, sides=8, closed=False):
        kitlib.tube(self.mesh(color, part), points, radius, segs=sides, closed=closed)

    def lathe(self, center, profile, color, part=None, sides=24):
        x, y, z = center
        kitlib.lathe(self.mesh(color, part), [(r, z+h) for r,h in profile], sides, x, y)

    def prism(self, xy, low, high, color, part=None):
        bm = self.mesh(color, part)
        a = [bm.verts.new((x,y,low)) for x,y in xy]
        b = [bm.verts.new((x,y,high)) for x,y in xy]
        bm.faces.new(a[::-1])
        bm.faces.new(b)
        for i in range(len(a)):
            j = (i+1) % len(a)
            bm.faces.new((a[i],a[j],b[j],b[i]))

    def star(self, center, normal, size, color, part=None):
        kitlib.star4(self.mesh(color, part), center, normal, size, thick=size*.09)

    def sign(self, label, center, width, height, color, part):
        # Convert actual lettering to polygons so GLB and .blend match.
        font = bpy.data.curves.new(label, "FONT")
        font.body = label
        font.align_x = "CENTER"
        font.align_y = "CENTER"
        font.extrude = .018
        font.resolution_u = 3
        ob = bpy.data.objects.new(label, font)
        bpy.context.scene.collection.objects.link(ob)
        ob.rotation_euler.x = pi/2
        ob.location = center
        bpy.context.view_layer.update()
        local_width = max(v[0] for v in ob.bound_box)-min(v[0] for v in ob.bound_box)
        local_height = max(v[1] for v in ob.bound_box)-min(v[1] for v in ob.bound_box)
        scale = min(width/local_width, height/local_height)
        ob.scale = (scale,)*3
        bpy.context.view_layer.update()
        evaluated = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        mesh = evaluated.to_mesh()
        bm = self.mesh(color, part)
        verts = [bm.verts.new(ob.matrix_world @ v.co) for v in mesh.vertices]
        for poly in mesh.polygons:
            bm.faces.new([verts[i] for i in poly.vertices])
        evaluated.to_mesh_clear()
        bpy.data.objects.remove(ob, do_unlink=True)

    def finish(self, category, pivot=None, direction=(.50,-1,.55), finishes=None):
        export = ART / "exports" / category
        source = ART / "blender" / category
        export.mkdir(parents=True, exist_ok=True)
        source.mkdir(parents=True, exist_ok=True)
        # The final GLB maps Blender +Y to -Z. Face that axis in the source.
        all_points = []
        material = bpy.data.materials.new("Paint")
        material.use_nodes = True
        nodes = material.node_tree.nodes
        attr = nodes.new("ShaderNodeVertexColor")
        attr.layer_name = "Col"
        shader = nodes.get("Principled BSDF")
        shader.inputs["Roughness"].default_value = .52
        material.node_tree.links.new(attr.outputs["Color"], shader.inputs["Base Color"])
        materials = {None: material}
        for key, (label, metal, roughness) in (finishes or {}).items():
            if label not in materials:
                surface = material.copy()
                surface.name = label
                bsdf = surface.node_tree.nodes.get("Principled BSDF")
                bsdf.inputs["Metallic"].default_value = metal
                bsdf.inputs["Roughness"].default_value = roughness
                materials[label] = surface
            materials[key] = materials[label]
        floor = min(v.co.z for colors in self.parts.values() for bm in colors.values() for v in bm.verts)
        for name, colors in self.parts.items():
            vertices, faces, paint, face_slots, slots = [], [], [], [], []
            center = (pivot or {}).get(name, (0,0,floor))
            origin = Vector((-center[0],-center[1],center[2]-floor))
            for hexcolor, bm in colors.items():
                bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
                bm.verts.index_update()
                offset = len(vertices)
                for v in bm.verts:
                    world = Vector((-v.co.x,-v.co.y,v.co.z-floor))
                    vertices.append(world-origin)
                    all_points.append(world)
                faces.extend(tuple(offset+v.index for v in f.verts) for f in bm.faces)
                surface = materials.get(hexcolor, material)
                if surface not in slots:
                    slots.append(surface)
                face_slots.extend([slots.index(surface)]*len(bm.faces))
                rgba = tuple(int(hexcolor[i:i+2],16)/255 for i in (0,2,4))+(1.,)
                paint.extend([rgba]*len(bm.verts))
                bm.free()
            mesh = bpy.data.meshes.new(name)
            mesh.from_pydata(vertices, [], faces)
            mesh.update()
            mesh.calc_loop_triangles()
            assert len(mesh.loop_triangles) < 5000, (name, len(mesh.loop_triangles))
            col = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="POINT")
            for dest, rgba in zip(col.data, paint):
                dest.color_srgb = rgba
            mesh.color_attributes.active_color = col
            for surface in slots:
                mesh.materials.append(surface)
            for polygon, slot in zip(mesh.polygons, face_slots):
                polygon.material_index = slot
            ob = bpy.data.objects.new(name, mesh)
            bpy.context.scene.collection.objects.link(ob)
            ob.location = origin
        scene = bpy.context.scene
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.export_scene.gltf(filepath=str(export/(self.name+".glb")), export_format="GLB",
                                  use_selection=True, export_yup=True, export_vertex_color="ACTIVE")
        lower = Vector([min(v[i] for v in all_points) for i in range(3)])
        upper = Vector([max(v[i] for v in all_points) for i in range(3)])
        target = (lower+upper)*.5
        facing = Vector((-direction[0],-direction[1],direction[2])).normalized()
        rotation = (-facing).to_track_quat("-Z","Y")
        view = [rotation.inverted() @ (v-target) for v in all_points]
        bounds = [(min(v[i] for v in view), max(v[i] for v in view)) for i in (0,1)]
        target += rotation @ Vector(((bounds[0][0]+bounds[0][1])/2,(bounds[1][0]+bounds[1][1])/2,0))
        scale = max(b-a for a,b in bounds)*1.18
        shoot = kitlib.render_rig(target.z)
        for ob in scene.objects:
            if ob.type == "LIGHT":
                # Rig positions are expressed in units of a three-stud subject.
                offset = Vector((-ob.location.x,-ob.location.y,ob.location.z)) * scale/5
                ob.location = target + offset
                ob.rotation_euler = (-offset).to_track_quat("-Z","Y").to_euler()
                ob.data.energy *= (scale/5)**2
                ob.data.size *= scale/5
        scene.cycles.samples = 10
        scene.render.threads_mode = "FIXED"
        scene.render.threads = 6
        scene.render.image_settings.color_mode = "RGBA"
        scene.world.node_tree.nodes["Background"].inputs[1].default_value = .32
        scene.view_settings.view_transform = "Standard"
        scene.view_settings.exposure = -.32
        bpy.context.preferences.filepaths.save_version = 0
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
        shoot(facing, target, scale, str(export/(self.name+".png")), res=(480,480))
        scene.render.filepath = "//../../exports/"+category+"/"+self.name+".png"
        for area in bpy.context.screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.region_3d.view_rotation = rotation
                area.spaces.active.region_3d.view_distance = scale*1.5
                area.spaces.active.region_3d.view_location = target
                area.spaces.active.shading.color_type = "VERTEX"
        bpy.ops.wm.save_as_mainfile(filepath=str(source/(self.name+".blend")))


def circle(count):
    return [i*2*pi/count for i in range(count)]

