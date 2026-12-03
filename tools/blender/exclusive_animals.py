"""Build the three zone-zero rigid animals using the job A body, rig and studio lights."""
import json
import math
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from animal_kit import Animal, OUT, preview, read_spec


EXCLUSIVES = (
    "CrystalUnicorn quad horse 3.8 short mane DCF0FF FF96E6 F2FCFF 96DCFF 302E52",
    "CosmicCat quad cat 2.8 point cat 3C2878 966EFF FFFFC8 B9A7FF 211938",
    "ThunderPup quad pup 2.8 drop wag FFE13C 354772 FFFFFF 465AA0 252439",
)
HORN_LIGHT = (.26, .68, 1.0)


def sparkle(radius):
    return [(math.cos(i * math.tau / 8) * (radius if i % 2 == 0 else radius * .29),
             math.sin(i * math.tau / 8) * (radius if i % 2 == 0 else radius * .29))
            for i in range(8)]


class Exclusive(Animal):
    def markings(self):
        if self.s.id == "CrystalUnicorn":
            self.unicorn()
        elif self.s.id == "CosmicCat":
            self.cat()
        else:
            self.pup()

    def unicorn(self):
        y, z = self.hy, self.hz + self.hh * .48
        # A cut gemstone with a broad girdle, long taper, and alternating facets.
        rings = []
        for dy, dz, radius, turn in ((.15,-.05,.12,0), (.17,.12,.15,.18),
                                     (.22,.34,.105,.40), (.31,.68,.007,.60)):
            rings.append([(radius*math.cos(i*math.tau/6+turn),
                           y+dy+radius*math.sin(i*math.tau/6+turn), z+dz) for i in range(6)])
        start = len(self.head.colors)
        self.head.rings(rings, [3, 3, 3])
        for facet in (2, 8, 14):
            self.head.colors[start+facet] = 2
        # Sweep the forelock around the horn, then layer the mane down the neck.
        self.head.sweep([(-.06,y-.16,z), (-.15,y+.04,z+.11), (-.24,y+.21,z+.08),
                         (-.24,y+.31,z-.06)], [(.13,.10),(.14,.11),(.10,.09),(.018,.03)], 1)
        for i in range(5):
            height = z+.06 - i*.18
            yy = y-.22-i*.14
            owner = self.head if i < 2 else self.body
            owner.sweep([(0,yy,height-.11), (.015,yy-.03,height+.05),
                         (0,yy-.17,height+.09), (-.045,yy-.27,height-.02)],
                        [(.13,.12),(.16,.15),(.115,.12),(.012,.02)],1,sides=6)
        for side in (-1,1):
            for cy,cz,r in ((-.26,.07,.105),(-.42,-.04,.052)):
                x = side*self.w*.501
                self.body.badge([(x,cy+a,self.z+cz+b) for a,b in sparkle(r)],
                                (side*.009,0,0), 3)

    def cat(self):
        # Different star sizes make the flank read as a little constellation.
        for side in (-1,1):
            for cy,cz,r,c in ((-.31,.06,.12,2),(-.12,-.055,.046,3),
                              (.02,.115,.063,2),(.21,-.04,.083,3),(-.40,-.12,.03,2)):
                x = side*self.w*.5
                self.body.badge([(x,cy+a,self.z+cz+b) for a,b in sparkle(r)], (side*.012,0,0), c)
            for i in range(2):
                self.head.sweep([(side*.22,self.hy+self.hd*.53+.065,self.hz-.19-i*.06),
                                 (side*(.44+i*.035),self.hy+self.hd*.53+.06,self.hz-.15-i*.105)],
                                [(.014,.013),(.006,.006)],1,sides=5)
        # Follow the forehead bevel so the star touches the face at its upper point.
        star = []
        for dx,dz in sparkle(.084):
            height = .255 + dz
            inset = max(0, height/self.hh-.262)*.34/.238
            star.append((dx,self.hy+self.hd*.5*(1-inset)+.006,self.hz+height))
        self.head.badge(star,(0,.009,0),2)
        tail = self.parts["Tail"]
        # Attach the bright end to the raised tail, including its moving pivot.
        end = tail.pivot
        tail.badge([(end.x+a,end.y-.19,end.z+.82+b) for a,b in sparkle(.135)],(0,.045,0),2)

    def pup(self):
        bolt = [(-.23,.16),(.035,.16),(-.055,.045),(.17,.075),
                (-.09,-.19),(-.025,-.045),(-.22,-.065)]
        for side,label in ((-1,"L"),(1,"R")):
            x = side*self.w*.5
            self.body.badge([(x,y-.14,self.z+z) for y,z in bolt],(side*.013,0,0),1)
            ear = self.parts["Ear"+label]
            ear.colors[:] = [3]*len(ear.colors)
            ear.badge([(ear.pivot.x+side*(.225+.47*y),ear.pivot.y+.092,ear.pivot.z-.28+.5*z)
                       for y,z in bolt],(0,.012,0),2)
        # The asymmetric patch is readable even in a front-on portrait.
        self.head.badge([(-.035+.46*y,self.hy+self.hd*.503,self.hz+.17+.48*z)
                         for y,z in bolt],(0,.012,0),1)


def light_horn():
    head = bpy.data.objects["Head"].data
    surface = head.materials[0].copy()
    surface.name = "Luminous crystal"
    shader = surface.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Emission Color"].default_value = (*HORN_LIGHT,1)
    shader.inputs["Emission Strength"].default_value = .75
    head.materials.append(surface)
    # The horn begins above the forehead. Select only its carved crystal faces.
    col = head.color_attributes["Col"]
    for face in head.polygons:
        rgb = tuple(round(v*255) for v in col.data[face.loop_start].color_srgb[:3])
        if rgb in ((150,220,255),(242,252,255)) and face.center.z > .72:
            face.material_index = 1
    assert any(p.material_index == 1 for p in head.polygons)


def main():
    for line in EXCLUSIVES:
        spec = read_spec(0,line)
        spec.zone = 0
        bpy.ops.wm.read_factory_settings(use_empty=True)
        animal = Exclusive(spec)
        animal.sculpt()
        manifest, vertices = animal.build()
        if spec.id == "CrystalUnicorn":
            light_horn()
        bpy.context.view_layer.objects.active = bpy.data.objects["Body"]
        bpy.ops.export_scene.gltf(filepath=str(OUT/(spec.id+".glb")), export_format="GLB",
                                  use_selection=True, export_vertex_color="ACTIVE", export_yup=True)
        (OUT/(spec.id+".json")).write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
        preview(spec.id,vertices)


if __name__ == "__main__":
    main()
