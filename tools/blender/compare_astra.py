"""Build the Astra comparison axolotl with Blender in background mode."""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from animal_kit import Animal, read_spec

OUT = HERE.parents[1] / "art" / "compare" / "astra"
COAT, CORAL, BELLY, GILL, EYE = range(5)
SPEC = "Axolotl crawler lizard 3.0 none none FFA8C8 FA799F FFD6E4 E0407A 302838"


def toy_shell(part, center, size):
    """A broad, shallow dome with a belly band cut into the mesh itself."""
    x, y, z = center
    w, d, h = (n * .5 for n in size)
    rim = [(-.57,-1),(.57,-1),(.91,-.70),(1,-.25),(1,.46),
           (.87,.75),(.58,.96),(0,1),(-.58,.96),(-.87,.75),(-1,.46),(-1,-.25),(-.91,-.70)]
    levels = [(-1,.70),(-.70,.91),(-.46,1),(.40,1),(.80,.87),(1,.60)]
    rings = [[(x+a*w*r, y+b*d*r, z+c*h) for a,b in rim] for c,r in levels]
    part.rings(rings, [BELLY,BELLY,COAT,COAT,COAT])


def disc(part, center, normal, rx, rz, depth, color):
    """A slightly proud, bevelled inset on a vertical or slanted cheek."""
    tangent = Vector((normal.y,-normal.x,0)).normalized()
    up = tangent.cross(normal).normalized()
    rings = []
    for offset, scale in [(-.020,.84),(0,1),(depth,.88)]:
        rings.append([center + normal*offset
                      + tangent*(rx*scale*math.cos(i*math.tau/12))
                      + up*(rz*scale*math.sin(i*math.tau/12)) for i in range(12)])
    part.rings(rings,[color,color])


class Axolotl(Animal):
    def sculpt(self):
        self.head.pivot = Vector((0,.48,.47))
        toy_shell(self.body,(0,-.04,.45),(.94,1.51,.58))
        toy_shell(self.head,(0,.80,.59),(1.46,.86,.76))
        self.face()
        self.legs()
        self.tail()
        self.markings()

    def face(self):
        for side in (-1,1):
            normal = Vector((side*.32,.94,.07)).normalized()
            center = Vector((side*.455,1.197,.700))
            disc(self.head,center,normal,.124,.129,.023,EYE)
            glint = center + normal*.028 + Vector((-.026,0,.039))
            disc(self.head,glint,normal,.037,.035,.006,BELLY)
            normal = Vector((side*.40,.916,0)).normalized()
            disc(self.head,Vector((side*.535,1.175,.518)),normal,.085,.040,.008,CORAL)
        # Follow the shallow bow of the front plane to keep the entire smile seated.
        smile = [(-.322,1.221,.612),(-.273,1.225,.552),(-.147,1.231,.502),
                 (0,1.236,.487),(.147,1.231,.502),(.273,1.225,.552),(.322,1.221,.612)]
        self.head.sweep(smile,[(r,r) for r in (.015,.026,.029,.031,.029,.026,.015)],EYE,sides=8)

    def legs(self):
        for side, label in ((-1,"L"),(1,"R")):
            for front, y in (("F",.21),("B",-.50)):
                hip = Vector((side*.335,y,.39))
                foot = Vector((side*(.695 if front=="F" else .55),y+.02,.088))
                leg = self.part("Leg"+front+label,hip,COAT)
                leg.sweep([hip,(side*.48,y-.10,.24),foot],
                          [(.130,.135),(.124,.119),(.093,.083)],COAT,sides=8)
                leg.block(foot,(.229,.228,.133),COAT,.32)
                for toe in (-1,0,1):
                    x = foot.x + .073*toe
                    end = (x+.024*toe,foot.y+.157-.035*abs(toe),.043)
                    leg.sweep([(x,foot.y+.049,.069),end],
                              [(.049,.046),(.044,.035)],COAT,sides=8)
        # Different ankle angles move the lowest point of each octagonal section
        # slightly. Snap the contact vertices of all four feet to one plane.
        legs = [part for name,part in self.parts.items() if name.startswith("Leg")]
        sole = min(v.z for leg in legs for v in leg.verts)
        for leg in legs:
            for v in leg.verts:
                if v.z < sole+.001:
                    v.z = sole

    def tail(self):
        root = (0,-.65,.44)
        tail = self.part("Tail",root,COAT)
        # Each transverse section describes one solid paddle and its thinner fin.
        # The central belt leads the eye from the body to the upturned tip.
        spine = [(0,-.63,.42,.275,.235),(-.015,-.86,.407,.212,.270),
                 (-.078,-1.12,.40,.151,.324),(-.203,-1.38,.414,.118,.302),
                 (-.350,-1.61,.464,.089,.224),(-.440,-1.78,.548,.054,.122),
                 (-.476,-1.85,.605,.018,.033)]
        outline = [(0,1),(.31,.86),(.51,.46),(1,.18),(.92,-.20),(.46,-.43),
                   (0,-.69),(-.46,-.43),(-.92,-.20),(-1,.18),(-.51,.46),(-.31,.86)]
        tail.rings([[(x+a*w,y,z+b*h) for a,b in outline] for x,y,z,w,h in spine],
                   [COAT]*(len(spine)-1))
        band = [CORAL,CORAL,COAT,COAT,COAT,BELLY,BELLY,COAT,COAT,COAT,CORAL,CORAL]
        for j in range(len(spine)-1):
            start = 1+j*len(band)
            tail.colors[start:start+len(band)] = band

    def markings(self):
        # Gills are integral to the head. The lower, middle, and upper gills
        # spread in depth as well as elevation, so the top silhouette also forks.
        fans = [((.60,.83,.48),(.55,.16,-.045),.168),
                ((.63,.65,.61),(.60,-.13,.25),.185),
                ((.52,.47,.71),(.29,-.33,.55),.175)]
        for side in (-1,1):
            for base, length, width in fans:
                self.feather(side,Vector(base),Vector(length),width)
        # Low dorsal fold extends onto the trunk and meets the taller paddle at its joint.
        fold = [(.39,.70,.035,.047),(.20,.725,.054,.063),(-.12,.73,.067,.111),
                (-.40,.716,.069,.133),(-.64,.674,.061,.096),(-.77,.597,.038,.046)]
        rings = [[(-w,y,z-.034),(-w*.72,y,z+h*.42),(0,y,z+h),
                  (w*.72,y,z+h*.42),(w,y,z-.034)] for y,z,w,h in fold]
        self.body.rings(rings,[CORAL]*(len(fold)-1))
        # Flat, paired pigment spots hug the crown. The smaller pair falls away
        # from the forehead, leaving the face clear around the eyes and mouth.
        for side in (-1,1):
            for x,y,rx,ry in ((.275,.82,.050,.043),(.17,.92,.033,.029),(.31,.70,.029,.025)):
                ring = [(side*x+rx*math.cos(i*math.tau/8),y+ry*math.sin(i*math.tau/8),.9705)
                        for i in range(8)]
                self.head.badge(ring,(0,0,.003),CORAL)

    def feather(self, side, base, shaft, width):
        # A notched frond with a peaked cross-section and a rounded central tip.
        # Each pair of pinnae is joined to the spine along its full lower edge.
        axis = shaft.normalized()
        across = Vector((-axis.z,0,axis.x)).normalized()
        across = (across*.83-across.cross(axis)*.55).normalized()
        front = across.cross(axis).normalized()
        def point(t, lateral, depth):
            p = base + t*shaft + (lateral*width+.043*math.sin(math.pi*t))*across + depth*front
            return (side*p.x,p.y,p.z)
        # Paired edge rows allow deep notches without triangulating a concave cap.
        rows = [(0,.32),(.23,.49),(.38,1.00),(.45,1.05),(.48,.94),(.43,.46),
                (.62,.88),(.69,.93),(.72,.82),(.65,.35),(.85,.57),(.94,.46),(1,.12)]
        # Edge tips sweep past the corresponding midrib station.
        mid = [0,.17,.25,.30,.34,.44,.50,.54,.59,.665,.74,.87,1]
        rings = []
        for (tip,w),t in zip(rows,mid):
            bulge = .045*(1-.52*t)
            rings.append([point(t,0,bulge),point(tip,w,0),point(t,0,-bulge),point(tip,-w,0)])
        self.head.rings(rings,[GILL]*(len(rings)-1))
        self.head.sweep([point(t,0,.039*(1-.51*t)) for t in (0,.20,.46,.68,.90)],
                        [(r,r*.73) for r in (.050,.041,.030,.020,.008)],CORAL,sides=6)


def studio(vertices):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = scene.render.resolution_y = 768
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.exposure = -.40
    world = bpy.data.worlds.new("Soft grey studio")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (.8,.8,.8,1)
    world.node_tree.nodes["Background"].inputs[1].default_value = .43
    # Match camera rays to the floor on the exactly horizontal profile camera.
    nodes, links = world.node_tree.nodes, world.node_tree.links
    camera_bg = nodes.new("ShaderNodeBackground")
    camera_bg.inputs[0].default_value = (.91,.91,.91,1)
    mix = nodes.new("ShaderNodeMixShader")
    links.new(nodes.new("ShaderNodeLightPath").outputs["Is Camera Ray"],mix.inputs[0])
    links.new(nodes["Background"].outputs[0],mix.inputs[1])
    links.new(camera_bg.outputs[0],mix.inputs[2])
    links.new(mix.outputs[0],nodes["World Output"].inputs["Surface"])
    scene.world = world
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.004))
    floor = bpy.context.object
    floor.name = "Studio floor"
    material = bpy.data.materials.new("Light grey")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    contact = nodes.new("ShaderNodeAmbientOcclusion")
    contact.inputs["Distance"].default_value = .64
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (.43,.40,.42,1)
    ramp.color_ramp.elements[1].color = (.91,.91,.91,1)
    emission = nodes.new("ShaderNodeEmission")
    links.new(contact.outputs["AO"],ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"],emission.inputs[0])
    links.new(emission.outputs[0],nodes["Material Output"].inputs["Surface"])
    floor.visible_diffuse = False
    floor.visible_glossy = False
    floor.data.materials.append(material)
    for name,loc,energy,size in [("Key",(-3,4,5),305,4),("Fill",(4,2,3),150,4),
                                  ("Rim",(1,-4,5),260,3),("Low bounce",(-3,3,.85),73,3)]:
        light = bpy.data.lights.new(name,"AREA")
        light.energy, light.shape, light.size = energy, "DISK", size
        ob = bpy.data.objects.new(name,light)
        scene.collection.objects.link(ob)
        ob.location = loc
        ob.rotation_euler = (-ob.location).to_track_quat("-Z","Y").to_euler()
    data = bpy.data.cameras.new("Model views")
    data.type = "ORTHO"
    cam = bpy.data.objects.new("Model views",data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    views = []
    max_extent = 0
    for label, ray in [("34",(-.86,1.22,.57)),("side",(-1,0,0)),("top",(0,0,1))]:
        direction = Vector(ray).normalized()
        rot = Quaternion((1,0,0,0)) if label=="top" else (-direction).to_track_quat("-Z","Y")
        center = Vector((0,0,0))
        for i,axis in enumerate((rot@Vector((1,0,0)),rot@Vector((0,1,0)),direction)):
            coords = [v.dot(axis) for v in vertices]
            center += axis*((max(coords)+min(coords))*.5)
            if i<2:
                max_extent = max(max_extent,max(coords)-min(coords))
        views.append((label,center+direction*10,rot))
    data.ortho_scale = max_extent*1.16
    for label,location,rotation in reversed(views):
        cam.location, cam.rotation_euler = location, rotation.to_euler()
        scene.render.filepath = str(OUT/f"Axolotl_{label}.png")
        bpy.ops.render.render(write_still=True)
    # Keep the source on its three-quarter camera and the model selected.
    bpy.ops.object.select_all(action="DESELECT")
    body = bpy.data.objects["Body"]
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_perspective = "CAMERA"
            area.spaces.active.shading.color_type = "VERTEX"
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"Axolotl.blend"),compress=True)


def main():
    OUT.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    spec = read_spec(0,SPEC)
    spec.zone = 0
    animal = Axolotl(spec)
    animal.sculpt()
    manifest, vertices = animal.build()
    bpy.context.view_layer.objects.active = bpy.data.objects["Body"]
    bpy.ops.export_scene.gltf(filepath=str(OUT/"Axolotl.glb"),export_format="GLB",
                              use_selection=True,export_yup=True,export_materials="NONE",
                              export_vertex_color="ACTIVE",export_all_vertex_colors=True,
                              export_active_vertex_color_when_no_material=True)
    (OUT/"Axolotl.json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
    studio(vertices)


if __name__ == "__main__":
    main()
