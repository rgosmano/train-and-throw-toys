"""Job H animal rigs. Blender -b -P zone911_animals.py [-- build|checks|measure [Id ...]].

Geometry uses the animal kit's Z-up, +Y-forward authoring space. Use 'h2 Id ...'
to rebuild only the revised exports. With system Python -B, 'animal-sheets'
rebuilds the three zone sheets and 'report' audits the shipped GLBs.
"""
import json
import math
from pathlib import Path
import re
import sys

sys.dont_write_bytecode = True
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
ROOT=HERE.parents[1]
ART=ROOT/"art"
SOURCE=ART/"exports/animals"
BAKED=ART/"exports_tex"
ZONES={9:"Bamboo Grove",10:"Crystal Caverns",11:"Starlight Moon"}
CHECKS=("Peacock","GeodeBear","CosmicWhale")
TOY_IDS=("CometBone","AuroraRing","StarlightBall","BambooBoomerang","PrismOrb","MoonRocket")

# profile, ears, tail, five paint swatches in kit order. A/B/C pull sRGB
# directly from Config. The remaining two swatches are sculpt-specific.
DESIGNS="""
9 RedPanda pup round rings A C B E5A26E 272530
9 Crane ostrich none feather A B FFF4CE C 292930
9 Tanuki pig round brush A B C 846046 292530
9 Pangolin low none taper A B EAC197 D69B63 C
9 GiantPanda bear round bud A B FFF3E7 B C
9 SnowMonkey monkey round nub A B F2E4D9 D8A59C C
9 Peacock peafowl none fan A B E4FFE6 C 233453
9 GoldenTakin heavy leaf nub A B F9DA95 D9A64E C
9 Kirin elk leaf flag A B FFF0C7 C 453B49
9 NineTailedFox fox point nine A B FFFBF5 C 4E4054
10 GemBeetle beetle none none A B C 4FA6B9 202B40
10 CaveMole low none bud A B F3C7BC A498A0 C
10 CaveBat bat spear none A B FFF4E0 C 2D2539
10 Axolotl lizard none paddle A FA799F B C 302838
10 QuartzTortoise turtle none bud A B F1E8FC C 363347
10 CrystalFox fox point brush A B ECFBFF 68B1DF C
10 AmethystRam sheep fold bob B A FFF6F9 C 393148
10 GlowSalamander lizard none taper A 465C99 C B 232A49
10 GeodeBear bear round bud A B E3CFFF C 312D41
10 PrismStag elk leaf flag A B FAFCFF C 444058
11 MoonRabbit rabbit long bob A B FCF9FF C 3C394A
11 StardustKitten cat point cat A B E2CDE8 B C
11 AstroPup pup drop wag A B FCE9D1 C 433847
11 CometChick duck none feather A B FFF0BA C 3E3444
11 OrbitOwl owl none feather A B C C 33304D
11 NebulaJelly jelly none none A B C D698FF 402C63
11 CometFox fox point comet A B F8F4EE C 353855
11 LunarDeer elk leaf flag A B F4F3FE C 454255
11 GalaxyWolf dog spear brush A B C ACA7EF 232039
11 CosmicWhale whale none flukes A B F5FBFF C 272442
"""


def roster():
    config=(ROOT/"src/shared/Config.luau").read_text(encoding="utf-8").splitlines()
    for row in DESIGNS.strip().splitlines():
        zone,name,profile,ear,tail,*paint=row.split()
        line=next(s for s in config if f'id = "{name}"' in s and 'body = ' in s)
        assert int(zone)==int(re.search(r' z = (\d+)',line)[1])
        rgb=[bytes(int(x) for x in triple).hex() for triple in re.findall(r'C\((\d+), (\d+), (\d+)\)',line)]
        palette=[dict(zip("ABC",rgb)).get(color,color) for color in paint]
        yield (int(zone),name,re.search(r'body = "(\w+)"',line)[1],profile,
               float(re.search(r'len = ([\d.]+)',line)[1]),ear,tail,palette,"glow = true" in line)


if __name__=="__main__" and len(sys.argv)>1 and sys.argv[1] in ("sheets","animal-sheets","report","distance-sheet"):
    # Blender's embedded Python need not install Pillow.
    from animal_sheets import sheet, font, ZONES as sheet_names, ACCENTS
    from verify_baked_textures import GLB, check_file, render_delta
    from verify_zone678_animals import expected_parts
    from PIL import Image, ImageDraw
else:
    import bpy
    from mathutils import Vector
    from animal_kit import Animal, PROFILES, read_spec, preview
    from zone678_animals import line, add_glow, SIDES
    from compare_astra import Axolotl
    from toys_extra import bake_asset
    import bake_textures

    PROFILES.update(peafowl=(.94,1.30,.87,.53,.77,.73,.78),
                    beetle=(1.20,1.52,.58,.21,.75,.49,-.02),
                    jelly=(1.43,1.21,.83,.93,1.32,.67,.10),
                    whale=(1.47,2.04,1.21,.30,1.54,1.12,.04))


def poly(part,outline,thickness,color):
    part.badge(outline,thickness,color)


def spindle(part,points,radii,colors,sides=7):
    part.sweep(points,[(r,r) for r in radii],colors[0],colors,sides)


def gem(part,start,end,radius,color,tip):
    a,b=Vector(start),Vector(end)
    spindle(part,[a,a.lerp(b,.52),a.lerp(b,.73),b],[radius*.80,radius,radius*.86,.009],
            [color,color,tip],6)


def disc(part,x,y,z,w,h,color,tilt=0):
    shape=[]
    for i in range(12):
        a=i*math.tau/12
        u,v=w*math.cos(a),h*math.sin(a)
        shape.append((x+u*math.cos(tilt)-v*math.sin(tilt),y,z+u*math.sin(tilt)+v*math.cos(tilt)))
    poly(part,shape,(0,.017,0),color)


def burst(radius):
    return [(math.cos(k*math.pi/4)*radius*(.30 if k%2 else 1),
             math.sin(k*math.pi/4)*radius*(.30 if k%2 else 1)) for k in range(8)]


def crescent():
    # Joined outer and inner arcs terminate at the two horns.
    outer=[(math.cos(math.radians(a)),math.sin(math.radians(a))) for a in range(58,303,12)]
    inner=[(.74+.87*math.cos(math.radians(a)),.87*math.sin(math.radians(a))) for a in range(254,104,-12)]
    return outer+inner


Base=Animal if "bpy" in globals() else object


class HabitatAnimal(Base):
    def __init__(self,spec):
        super().__init__(spec)
        self.name=spec.id
        self.front=self.hy+self.hd*.50
        self.top=self.hz+self.hh*.47

    def face(self):
        n,p,y,z,w=self.name,self.head,self.front,self.hz,self.hw
        if n in ("Pangolin","GlowSalamander"):
            self.simple_eyes(y,z+.065,w*.29,.076 if n=="Pangolin" else .088)
            if n=="GlowSalamander":
                spindle(p,[(-.22,y+.012,z-.069),(-.13,y+.026,z-.116),(0,y+.031,z-.126),
                           (.13,y+.026,z-.116),(.22,y+.012,z-.069)],
                        [.015,.018,.019,.018,.015],[4]*4)
            return
        if n in ("NebulaJelly","CosmicWhale","GemBeetle"):
            p.verts.clear()
            p.faces.clear()
            p.colors.clear()
            if n=="NebulaJelly":
                self.bell()
            elif n=="CosmicWhale":
                self.whale_head()
            else:
                p.block((0,self.hy,z),(w,self.hd,.47),1,.43)
                for k,_ in SIDES:
                    spindle(p,[(k*.21,self.hy+.11,z+.14),(k*.29,y+.10,z+.32),(k*.37,y+.16,z+.39)],
                            [.047,.039,.057],[1,2])
                self.simple_eyes(y,z,.19,.078)
            return
        if n in ("RedPanda","Tanuki","GiantPanda","SnowMonkey","CaveMole","Peacock","Crane","GoldenTakin","CometChick"):
            if n=="SnowMonkey":
                p.block((0,y-.035,z-.01),(w*.86,.18,self.hh*.79),1,.34)
                y+=.059
            if n=="Tanuki":
                # Cream cheeks below a continuous band that turns the bevel onto each temple.
                for i,face in enumerate(p.faces):
                    if sum(p.verts[j].y for j in face)/len(face)>self.hy:
                        p.colors[i]=2
                stations=[(0,y+.012,-.012,.119),(.22*w,y+.012,-.135,.201),
                          (.34*w,y+.012,-.105,.212),(.506*w,self.hy+.34*self.hd,-.07,.16),
                          (.506*w,self.hy-.018,.038,.103)]
                for k,_ in SIDES:
                    for a,b in zip(stations,stations[1:]):
                        poly(p,[(k*x,depth,z+height) for x,depth,height in
                                ((a[0],a[1],a[2]),(b[0],b[1],b[2]),
                                 (b[0],b[1],b[3]),(a[0],a[1],a[3]))],(0,.008,0),1)
                y+=.028
            for k,_ in SIDES:
                x=k*w*.285
                if n in ("Tanuki","GiantPanda","RedPanda"):
                    if n!="Tanuki":
                        disc(p,x,y-.004,z+.075,w*.191,self.hh*.212,2 if n=="RedPanda" else 1,k*.52)
                    disc(p,x,y+.019,z+.093,w*.082,.106,4)
                    disc(p,x-.018,y+.038,z+.126,.025,.028,2)
                else:
                    disc(p,x,y,z+.07,w*.092,self.hh*.124,4)
                    disc(p,x-.015,y+.019,z+.100,.025,.028,2)
            if n in ("Crane","Peacock","CometChick"):
                reach={"Crane":.68,"Peacock":.27,"CometChick":.24}[n]
                p.sweep([(0,y-.08,z-.06),(0,y+.07,z-.068),(0,y+reach,z-.13)],
                        [(.14,.11),(.133,.095),(.015,.014)],{"Crane":2,"Peacock":3,"CometChick":1}[n])
            elif n=="SnowMonkey":
                p.orb((0,y+.065,z-.11),(.208,.106,.163),1)
                for k,_ in SIDES:
                    disc(p,k*.057,y+.167,z-.068,.020,.017,4)
                spindle(p,[(-.11,y+.136,z-.155),(0,y+.166,z-.178),(.11,y+.136,z-.155)],
                        [.011,.015,.011],[4,4])
            elif n=="CaveMole":
                p.sweep([(0,y-.07,z-.09),(0,y+.19,z-.095),(0,y+.30,z-.09)],[(.27,.18),(.19,.14),(.085,.09)],0)
                for i in range(10):
                    a=i*math.tau/10
                    spindle(p,[(.03*math.cos(a),y+.30,z-.09+.03*math.sin(a)),
                               (.17*math.cos(a),y+.35,z-.09+.15*math.sin(a)),
                               (.22*math.cos(a),y+.335,z-.09+.20*math.sin(a))],[.046,.045,.022],[1,1])
                p.orb((0,y+.34,z-.09),(.084,.064,.076),1)
            else:
                p.block((0,y+.045,z-.155),(w*(.80 if n=="GoldenTakin" else .54),.25,.26),
                        1 if n in ("SnowMonkey","GoldenTakin") else 2,.35)
                if n in ("GoldenTakin","SnowMonkey"):
                    for k,_ in SIDES:
                        disc(p,k*.072,y+.168,z-.125,.034,.025,4)
                else:
                    p.orb((0,y+.177,z-.110),(.104,.048,.067),4)
            return
        super().face()

    def simple_eyes(self,y,z,x,r):
        for k,_ in SIDES:
            disc(self.head,k*x,y,z,r,r*1.14,4)
            disc(self.head,k*x-r*.22,y+.019,z+r*.33,r*.29,r*.31,2)

    def bell(self):
        p=self.head
        rings=[]
        for height,r in ((-.15,.85),(-.082,1),(.08,1.02),(.29,.89),(.48,.57),(.55,.25)):
            rings.append([(.73*r*math.cos(a*math.tau/12),.63*r*math.sin(a*math.tau/12),
                          self.z+height+(.045*(a%2) if height<0 else 0)) for a in range(12)])
        p.rings(rings,[1,3,0,0,3])
        for k,_ in SIDES:
            p.orb((k*.231,.594,self.z+.116),(.074,.046,.085),4)
            p.orb((k*.233-.010,.626,self.z+.145),(.021,.015,.021),2)
        spindle(p,[(-.081,.64,self.z+.051),(0,.655,self.z+.015),(.081,.64,self.z+.051)],
                [.013,.019,.013],[4,4])
        p.pivot=Vector((0,0,self.z-.10))

    def whale_head(self):
        p,y,z=self.head,self.hy,self.hz
        # A deep blunt bow, with cream pleats running across its underside.
        sections=[(-.47,.63,.43),(-.17,.78,.55),(.22,.78,.56),(.49,.64,.45),(.61,.38,.28)]
        pts=[(0,y+a,z) for a,w,h in sections]
        p.sweep(pts,[(w,h) for a,w,h in sections],0,sides=12)
        for i,face in enumerate(p.faces):
            avg=sum(p.verts[j].z for j in face)/len(face)
            if avg<z-.10:
                p.colors[i]=2
        for k,_ in SIDES:
            p.orb((k*.705,y+.35,z+.10),(.145,.231,.209),2)
            p.orb((k*.804,y+.416,z+.103),(.072,.109,.117),4)
            p.orb((k*.858,y+.45,z+.148),(.030,.036,.038),2)
            for i in range(3):
                t=i*.12
                spindle(p,[(k*(.61-t),y+.49+t*.42,z-.19),(k*(.54-t),y+.50+t*.42,z-.29),
                           (k*(.42-t),y+.49+t*.42,z-.37)],[.018,.019,.01],[1,1])

    def legs(self):
        n=self.name
        if n in ("NebulaJelly","CosmicWhale","GemBeetle"):
            for k,side in SIDES:
                if n=="NebulaJelly":
                    root=(k*.27,.23,self.z-.10)
                    p=self.part("Leg"+side,root,1)
                    self.ribbon(p,root,k*.15,1.03,1)
                elif n=="CosmicWhale":
                    root=(k*.40,-.61,self.z-.24)
                    p=self.part("Leg"+side,root,1)
                    p.sweep([root,(k*.49,-.76,self.z-.34),(k*.54,-.99,self.z-.38)],
                            [(.13,.11),(.15,.10),(.025,.028)],1)
                else:
                    for tag,ys in (("F",[.44,.04]),("B",[-.40])):
                        pivot=(k*.40,ys[0],self.z-.015)
                        p=self.part("Leg"+tag+side,pivot,1)
                        for y in ys:
                            spindle(p,[(k*.38,y,self.z),(k*.63,y-.08,.36),(k*.76,y+.02,.11),(k*.84,y+.07,.048)],
                                    [.074,.081,.044,.035],[1,1,1],6)
            return
        super().legs()
        if n in ("GiantPanda","RedPanda"):
            for name,p in self.parts.items():
                if name.startswith("Leg"):
                    p.colors[:]=[1]*len(p.colors)
        if n=="CaveMole":
            for k,side in SIDES:
                p=self.parts["LegF"+side]
                x,y=p.pivot.x,p.pivot.y
                p.block((x+k*.17,y+.11,.13),(.40,.36,.21),3,.33)
                for j in (-1,0,1):
                    spindle(p,[(x+k*.17+j*.115,y+.22,.16),(x+k*.17+j*.134,y+.33,.102),
                               (x+k*.17+j*.15,y+.48-.04*abs(j),.05)],[.063,.060,.013],[2,2])

    def wings(self):
        if self.name not in ("NebulaJelly","CosmicWhale"):
            super().wings()
            if self.name=="CaveBat":
                for side in ("L","R"):
                    p=self.parts["Wing"+side]
                    p.colors[:]=[1 if col==3 else 0 for col in p.colors]
            return
        for k,side in SIDES:
            root=(k*.48,.21,self.z-.04)
            p=self.part("Wing"+side,root,1)
            if self.name=="NebulaJelly":
                self.ribbon(p,root,k*.57,.85,1)
            else:
                p.sweep([root,(k*.81,.15,self.z-.10),(k*1.14,-.07,self.z-.18),
                         (k*1.48,-.38,self.z-.16),(k*1.71,-.64,self.z+.035)],
                        [(.18,.15),(.30,.16),(.33,.15),(.21,.10),(.030,.032)],3,[1,3,3,3])

    def ribbon(self,p,root,span,drop,color):
        x,y,z=root
        points=[(x+span*t+.11*math.sin(t*math.tau),y+.13*math.sin(t*math.pi*1.6),z-drop*t)
                for t in (0,.20,.44,.65,.83,1)]
        spindle(p,points,[.109,.096,.078,.082,.057,.014],[color,color,3,color,2],6)

    def tail(self):
        kind=self.s.tail
        if kind not in ("fan","nine","comet","flukes"):
            super().tail()
            if self.name=="RedPanda":
                p=self.parts["Tail"]
                p.colors[:]=[3 if col==2 else (0 if col==1 else 3) for col in p.colors]
                for v in p.verts:
                    v.x*=1.45
                    v.z=p.pivot.z+(v.z-p.pivot.z)*1.48
            return
        root=Vector((0,-self.d*.42,self.z+.08))
        p=self.part("Tail",root,1 if kind=="fan" else 0)
        if kind=="fan":
            for i in range(-5,6):
                a=math.radians(i*13)
                axis=Vector((math.sin(a),-.28,math.cos(a)))
                across=Vector((math.cos(a),0,-math.sin(a)))
                offsets=[(.00,.06),(.71,.13),(1.24,.23),(1.53,.21),(1.69,.06)]
                def pos(t,u,depth=0):
                    return root+axis*t+across*u+Vector((0,depth,0))
                outline=[pos(t,-w) for t,w in offsets]+[pos(t,w) for t,w in reversed(offsets)]
                poly(p,outline,(0,-.055,0),1)
                for r,t,col,offset in ((.178,1.40,3,.013),(.125,1.40,0,.033),(.061,1.40,2,.055)):
                    ring=[pos(t+r*1.14*math.sin(j*math.tau/9),r*math.cos(j*math.tau/9),offset) for j in range(9)]
                    poly(p,ring,(0,.009,0),col)
                spindle(p,[pos(.10,0,.004),pos(.74,0,.011),pos(1.23,0,.011)],[.018,.023,.012],[3,3],5)
        elif kind=="nine":
            # An oblique fan has horizontal separation in both rear and side projections.
            for i in range(-4,5):
                angle=math.radians(i*19)
                axis=Vector((.74*math.sin(angle),-.67*math.sin(angle),math.cos(angle)))
                points=[root+axis*length+Vector((0,-back,0)) for length,back in
                        ((.04,.02),(.56,.73),(1.13,1.17),(1.65,1.46),(1.98,1.57),(2.20,1.58))]
                p.sweep(points,[(.050,.054),(.084,.085),(.127,.135),(.154,.167),
                                (.112,.130),(.013,.016)],0,[0,0,0,1,1],8)
        elif kind=="comet":
            for i in (-1,0,1):
                p.sweep([root,root+Vector((i*.09,-.38,.05)),root+Vector((i*.18,-.73,.23)),
                         root+Vector((i*.29,-.99+.14*i,.56+.20*i)),
                         root+Vector((i*.45,-1.22+.40*i,1.22-.44*abs(i)+.15*i))],
                        [(.15,.14),(.19,.19),(.22,.22),(.12,.15),(.012,.017)],0,[0,3,3,1],7)
        elif kind=="flukes":
            p.sweep([root,(0,-1.12,self.z-.05),(0,-1.50,self.z+.08),(0,-1.78,self.z+.37)],
                    [(.46,.39),(.40,.31),(.25,.18),(.14,.13)],0,[0,0,1])
            for k,_ in SIDES:
                p.sweep([(0,-1.72,self.z+.33),(k*.34,-1.87,self.z+.40),
                         (k*.63,-2.03,self.z+.47),(k*.84,-2.17,self.z+.60)],
                        [(.13,.12),(.22,.135),(.14,.09),(.018,.018)],1,[1,1,3])

    def markings(self):
        if self.s.zone==9:
            self.grove()
        elif self.s.zone==10:
            self.cavern()
        else:
            self.moon()

    def brow(self,symbol,color,r,zoff):
        # Follow the bevel above the flat front panel.
        coords=[]
        for dx,dz in symbol:
            h=zoff+dz*r
            shrink=max(0,h/self.hh-.262)*.34/.238
            coords.append((dx*r,self.hy+self.hd*.5*(1-shrink)+.014,self.hz+h))
        poly(self.head,coords,(0,.014,0),color)

    def tuft(self,part,base,delta,width,color,tip=None):
        a=Vector(base)
        b=a+Vector(delta)
        part.sweep([a,a.lerp(b,.47)+Vector((0,.028,.026)),b],
                   [(width*.83,width*.75),(width,width*.75),(.013,.017)],color,
                   [color,color if tip is None else tip],6)

    def flank_stars(self,pattern,color):
        for k,_ in SIDES:
            for y,up,r in pattern:
                poly(self.body,[(k*(self.w*.50+.003),y+a,self.z+up+b) for a,b in burst(r)],
                     (k*.012,0,0),color)

    def scales(self):
        b,z=self.body,self.z
        # Two rows follow each side of the arch. The rear point overhangs the
        # next plate, with a separate ridge along the midline.
        for j in range(5):
            y=.49-j*.263
            for i in (-2,-1,0,1,2):
                angle=i*.57
                normal=Vector((math.sin(angle),0,math.cos(angle)))
                across=Vector((math.cos(angle),0,-math.sin(angle)))
                center=Vector((.62*math.sin(angle),y-.085*(abs(i)%2),z+.49*math.cos(angle)))
                outline=[center+across*u+Vector((0,v,0))+normal*h for u,v,h in
                         ((-.16,.13,0),(.16,.13,0),(.19,-.02,.045),(.0,-.25,.095),(-.19,-.02,.045))]
                poly(b,outline,normal*.045,3 if (j+i)%3==0 else 0)

    def grove(self):
        n,p,b=self.name,self.head,self.body
        y,z,h=self.hy,self.hz,self.top
        if n in ("RedPanda","Tanuki"):
            for k,_ in SIDES:
                self.tuft(p,(k*self.hw*.38,y+.06,z-.04),(k*.25,-.04,-.23),.16,2 if n=="RedPanda" else 0)
            if n=="Tanuki":
                b.orb((0,-.06,self.z+.015),(.77,.85,.64),0)
                b.orb((0,.23,self.z-.095),(.73,.59,.50),3)
                p=self.parts["Tail"]
                p.colors[:]=[1 if col==2 else 0 for col in p.colors]
        elif n=="Crane":
            b.verts.clear()
            b.faces.clear()
            b.colors.clear()
            b.orb((0,-.015,self.z),(self.w*.55,self.d*.57,self.h*.58),0)
            b.sweep([(0,.36,self.z+.18),(0,.56,self.z+.60),(0,y-.09,z-.39),(0,y,z-.19)],
                    [(.23,.25),(.16,.16),(.13,.14),(.15,.15)],1)
            p.block((0,y+.025,h+.009),(.33,.28,.094),3,.36)
            for _,side in SIDES:
                wing=self.parts["Wing"+side]
                wing.colors[:]=[1 if sum(wing.verts[i].y for i in face)/len(face)<-.33 else 0
                                for face in wing.faces]
                k=-1 if side=="L" else 1
                for j in range(3):
                    self.tuft(wing,(k*.65,-.13-j*.13,self.z+.04-j*.05),
                              (k*.06,-.43,-.16),.104,1)
                leg=self.parts["Leg"+side]
                leg.colors[:]=[1]*len(leg.colors)
        elif n=="Pangolin":
            b.verts.clear()
            b.faces.clear()
            b.colors.clear()
            b.orb((0,0,self.z),(.66,.88,.55),1)
            self.scales()
            p.sweep([(0,self.front-.08,z-.09),(0,self.front+.19,z-.13),(0,self.front+.43,z-.21)],
                    [(.26,.22),(.20,.15),(.060,.058)],0,[0,1])
        elif n=="GiantPanda":
            b.block((0,self.d*.24,self.z),(self.w*1.022,.46,self.h*1.025),1,.33)
            for _,side in SIDES:
                ear=self.parts["Ear"+side]
                ear.colors[:]=[1]*len(ear.colors)
        elif n=="SnowMonkey":
            for k,_ in SIDES:
                for j in range(3):
                    self.tuft(p,(k*(.40-j*.025),y+.09,z+.23-.18*j),
                              (k*(.20-.025*j),-.035,-.22),.149,2 if j==1 else 0)
            for j in (-1,0,1):
                self.tuft(p,(j*.17,y+.05,h-.13),(j*.12,-.05,.24-.04*abs(j)),.14,2)
        elif n=="Peacock":
            b.sweep([(0,.33,self.z+.10),(0,.57,self.z+.47),(0,y,z-.14)],
                    [(.25,.25),(.19,.22),(.16,.16)],0)
            for j in (-1,0,1):
                tip=(j*.142,y-.055,h+.33-.069*abs(j))
                spindle(p,[(j*.061,y,h-.04),tip],[.028,.020],[0],6)
                p.orb(tip,(.063,.058,.077),3)
        elif n=="GoldenTakin":
            b.block((0,.29,self.z+.24),(self.w*1.02,.96,self.h*.91),0,.38)
            for k,_ in SIDES:
                spindle(p,[(k*.30,y+.04,h-.08),(k*.45,y+.015,h+.10),(k*.63,y-.07,h+.11),
                           (k*.68,y-.20,h+.25),(k*.62,y-.30,h+.40)],[.14,.15,.12,.084,.016],[1,1,1,1])
                for j in range(4):
                    self.tuft(b,(k*self.w*.43,.56-j*.32,self.z+.08),
                              (k*.08,-.14,-.48+.05*(j%2)),.196,0 if j%2 else 3)
            self.tuft(p,(0,self.front-.02,z-.26),(0,-.06,-.44),.19,1)
        elif n=="Kirin":
            spindle(p,[(0,y+.10,h-.04),(0,y+.18,h+.22),(0,y+.16,h+.49),
                       (0,y+.03,h+.69),(0,y-.10,h+.83)],[.15,.14,.099,.058,.011],[3,0,3,2],6)
            for i in range(7):
                base=(0,y+.09-i*.14,h-.05-max(0,i-1)*.12)
                self.tuft(p if i<3 else b,base,(.02,-.37,.39+.055*(i%2)),.19,1)
            for k,_ in SIDES:
                for j in range(3):
                    self.tuft(p,(k*.33,y-.01-j*.085,z+.20-j*.095),(k*.18,-.37,-.10),.142,1)
                for j in range(4):
                    yy=-.59+j*.32
                    coords=[(k*(self.w*.5+.008),yy+a,self.z+c) for a,c in
                            ((-.12,.13),(0,.21),(.13,.13),(.10,-.01),(0,-.13),(-.10,-.01))]
                    poly(b,coords,(k*.012,0,0),3 if j%2==0 else 2)
        elif n=="NineTailedFox":
            self.brow(burst(.98),3,.121,.20)
            for k,_ in SIDES:
                self.tuft(p,(k*.44,y+.12,z-.08),(k*.30,-.09,-.24),.18,0,1)

    def cavern(self):
        n,p,b=self.name,self.head,self.body
        y,z,h=self.hy,self.hz,self.top
        if n=="GemBeetle":
            for k,_ in SIDES:
                # Two independently faceted elytra leave a dark dividing seam.
                b.orb((k*.267,-.065,self.z+.14),(.335,.85,.405),0)
                gem(b,(k*.26,.06,self.z+.42),(k*.27,-.02,self.z+.68),.21,3,2)
                for yy in (-.41,.33):
                    b.orb((k*.42,yy,self.z+.422),(.066,.087,.047),2)
        elif n=="CaveBat":
            for k,side in SIDES:
                ear=self.parts["Ear"+side]
                for v in ear.verts:
                    v.x=ear.pivot.x+(v.x-ear.pivot.x)*1.58+k*(v.z-ear.pivot.z)*.20
                ear.colors[:]=[1 if c==3 else c for c in ear.colors]
                self.tuft(p,(k*.13,self.front+.11,z-.19),(0,.015,-.12),.052,2)
        elif n=="QuartzTortoise":
            b.orb((0,-.05,self.z+.16),(.76,.92,.51),1)
            for x,yy,r,lift in ((0,-.24,.22,.91),(-.32,-.40,.18,.63),(.32,-.40,.18,.63),
                                 (-.37,.08,.18,.55),(.37,.08,.18,.55),(0,.30,.17,.66)):
                gem(b,(x,yy,self.z+.37),(x*1.42,yy-.12,self.z+.36+lift),r,1,3)
        elif n=="CrystalFox":
            for k,side in SIDES:
                gem(p,(k*.43,y+.06,z-.02),(k*.71,y-.16,z+.26),.13,1,3)
                gem(p,(k*.43,y+.08,z-.13),(k*.67,y-.12,z-.23),.113,3,1)
            self.brow(burst(1),1,.125,.20)
            tail=self.parts["Tail"]
            tail.colors[:]=[1 if col==2 else col for col in tail.colors]
        elif n=="AmethystRam":
            for k,_ in SIDES:
                points=[(k*(.44+.315*math.sin(a)),y+.05+.029*i,h-.10+.33*math.cos(a))
                        for i,a in enumerate([-.85,-.33,.22,.81,1.42,2.02,2.62,3.16,3.74,4.29])]
                spindle(p,points,[.13,.18,.187,.18,.17,.144,.12,.090,.063,.016],
                        [1,1,3,1,1,3,1,1,3],6)
            for x in (-.37,0,.37):
                for yy in (-.50,0,.42):
                    b.orb((x,yy,self.z+.34),(.33,.34,.295),0)
        elif n=="GlowSalamander":
            b.verts.clear()
            b.faces.clear()
            b.colors.clear()
            b.sweep([(0,-.77,self.z-.04),(0,-.47,self.z),(0,.05,self.z),(0,.48,self.z),(0,.69,self.z)],
                    [(.23,.17),(.41,.27),(.46,.29),(.40,.25),(.26,.18)],0,sides=12)
            for k,_ in SIDES:
                for i in range(4):
                    yy=-.49+i*.29
                    b.orb((k*(.395 if i in (0,3) else .433),yy,self.z+.022*(-1)**i),(.047,.107,.083),3)
                    b.orb((k*.18,yy+.035,self.z+.242),(.097,.100,.041),3)
                p.orb((k*.245,y+.04,h),(.105,.115,.049),3)
        elif n=="GeodeBear":
            for k,_ in SIDES:
                for r,col,offset in ((1,4,.0),(.78,1,.021),(.46,3,.044)):
                    poly(b,[(k*(self.w*.50+offset),-.19+a*r,self.z+c*r)
                            for a,c in ((-.45,.13),(-.20,.34),(.25,.29),(.38,.02),(.05,-.25),(-.25,-.24))],
                         (k*.018,0,0),col)
            for x,yy,r,lift in ((0,-.31,.23,.89),(-.36,-.42,.20,.68),(.36,-.42,.20,.68),
                                 (0,.18,.18,.61),(-.42,.05,.14,.50),(.42,.05,.14,.50)):
                gem(b,(x,yy,self.z+.44),(x*1.45,yy-.25,self.z+.44+lift),r,1,3)
        elif n=="PrismStag":
            for k,_ in SIDES:
                self.prism_antler(k)
            self.brow(burst(1),3,.12,.21)

    def prism_antler(self,side):
        # One continuous faceted solid. Each tine shares an edge with the beam.
        # The horizontal root cap sits on the flat poll, forward of the ear joint.
        shape=[(.12,0),(.28,0),(.30,.38),(.46,.29),(.67,.56),(.78,.40),
               (1.16,.72),(1.24,.56),(1.61,.92),(1.48,1.06),(1.84,1.34),
               (.36,.92),(.46,.88),(.32,1.23),(.89,1.07),(1.01,1.01),(.95,1.43)]
        facets=[((0,1,3,2),1),((2,3,5,4),1),((4,5,7,6),1),((6,7,8,9),1),
                ((9,8,10),3),((2,4,12,11),1),((11,12,13),3),
                ((4,6,15,14),1),((14,15,16),3)]
        p=self.head
        base=len(p.verts)
        count=len(shape)
        boundary={}
        for depth in (-1,1):
            for x,height in shape:
                half_depth=.058 if height<.8 else .032
                p.verts.append(Vector((side*x,self.hy+.128+depth*half_depth,
                                       self.hz+self.hh*.5+height)))
        for face,color in facets:
            for offset in (0,count):
                rim=[base+offset+i for i in face]
                center=sum((p.verts[i] for i in rim),Vector((0,0,0)))/len(rim)
                center.y+=.063 if offset else -.063
                ridge=len(p.verts)
                p.verts.append(center)
                for a,b in zip(rim,rim[1:]+rim[:1]):
                    p.faces.append([a,b,ridge])
                    p.colors.append(color)
            for a,b in zip(face,face[1:]+face[:1]):
                edge=tuple(sorted((a,b)))
                if edge in boundary:
                    del boundary[edge]
                else:
                    boundary[edge]=color
        for (a,b),color in boundary.items():
            p.faces.append([base+a,base+b,base+b+count,base+a+count])
            p.colors.append(color)

    def moon(self):
        n,p,b=self.name,self.head,self.body
        y,z,h=self.hy,self.hz,self.top
        if n=="MoonRabbit":
            self.brow(crescent(),3,.155,.25)
        elif n in ("StardustKitten","GalaxyWolf"):
            self.flank_stars([(-.40,.07,.14),(-.16,-.08,.08),(.045,.12,.093),(.29,.016,.069)],
                             1 if n=="StardustKitten" else 2)
            self.brow(burst(1),1,.135,.25)
            if n=="GalaxyWolf":
                for k,_ in SIDES:
                    for j in range(3):
                        self.tuft(p,(k*.43,y+.12-j*.06,z+.10-j*.105),
                                  (k*(.32+.03*j),-.13,-.26),.173,1 if j!=0 else 0)
                p.sweep([(0,self.front+.04,z-.19),(0,self.front+.23,z-.16),(0,self.front+.41,z-.12)],
                        [(.29,.161),(.22,.133),(.092,.070)],3,[3,3])
                p.orb((0,self.front+.40,z-.105),(.102,.066,.070),4)
                tail=self.parts["Tail"]
                tail.colors[:]=[1 if c==2 else c for c in tail.colors]
        elif n=="AstroPup":
            # Open-faced space helmet. The uninterrupted visor rim frames the
            # face and leaves the pupils visible with a single opaque atlas.
            for radius,col,width,depth in ((1,2,.11,.0),(.978,3,.042,.084)):
                points=[(.646*radius*math.cos(a*math.tau/20),y+.31+depth,
                         z+.57*radius*math.sin(a*math.tau/20)) for a in range(21)]
                spindle(p,points,[width]*len(points),[col]*20,7)
            for k,_ in SIDES:
                p.orb((k*.59,y+.14,z),(.146,.24,.23),1)
                ear=self.parts["Ear"+("L" if k<0 else "R")]
                ear.colors[:]=[1]*len(ear.colors)
                for v in ear.verts:
                    v.x+=k*.068
                    v.z-=.035
            b.block((0,-.41,self.z+.25),(.75,.45,.67),1,.29)
            b.block((0,.12,self.z),(self.w*1.03,.23,self.h*1.03),1,.29)
            for k,_ in SIDES:
                b.orb((k*.51,.12,self.z+.04),(.040,.066,.072),3)
        elif n=="CometChick":
            for j in (-1,0,1):
                self.tuft(p,(j*.115,y+.02,h-.09),(j*.18,-.90+.20*abs(j),.55-.17*abs(j)),.139,1,3)
            for _,side in SIDES:
                leg=self.parts["Leg"+side]
                leg.colors[:]=[1]*len(leg.colors)
        elif n=="OrbitOwl":
            for k,_ in SIDES:
                self.tuft(p,(k*.34,y,h-.10),(k*.31,-.07,.38),.143,0,1)
            points=[(.94*math.cos(i*math.tau/32),y+.71*math.sin(i*math.tau/32),
                     h+.18+.16*math.cos(i*math.tau/32)) for i in range(33)]
            spindle(p,points,[.040]*33,[1]*32,6)
            p.orb(points[17],(.086,.083,.080),2)
        elif n=="NebulaJelly":
            b.verts.clear()
            b.faces.clear()
            b.colors.clear()
            b.orb((0,0,self.z-.09),(.60,.49,.19),1)
            for k in (-1,0,1):
                self.ribbon(b,(k*.26,-.16,self.z-.16),k*.14,.85+.13*(k==0),0)
            for k,_ in SIDES:
                for dx,dy,dz,r in ((.60,.24,.24,.071),(.49,.13,.38,.043)):
                    p.orb((k*dx,dy,self.z+dz),(r,r,r*.8),2)
        elif n=="CometFox":
            self.brow(burst(1),3,.14,.24)
            for k,_ in SIDES:
                self.tuft(p,(k*.45,y+.09,z-.032),(k*.23,-.08,-.20),.13,1)
        elif n=="LunarDeer":
            # Twin open crescents are separate silhouettes growing from the poll.
            for k,_ in SIDES:
                outline=[(k*(.39+.44*a),y-.055,h+.43+.50*b) for a,b in crescent()]
                poly(p,outline,(0,.112,0),3)
                spindle(p,[(k*.20,y,h-.06),(k*.25,y,h+.13),(k*.20,y,h+.29)],
                        [.10,.082,.068],[1,3])
        elif n=="CosmicWhale":
            b.verts.clear()
            b.faces.clear()
            b.colors.clear()
            b.sweep([(0,-1.05,self.z-.03),(0,-.64,self.z),(0,-.04,self.z+.03),
                     (0,.52,self.z+.024),(0,.84,self.z)],
                    [(.40,.32),(.63,.475),(.765,.574),(.76,.55),(.67,.46)],0,sides=12)
            for k,_ in SIDES:
                for yy,xx,up,r in ((-.60,.60,.11,.125),(-.34,.68,.15,.089),(-.12,.727,.06,.145),
                                    (.15,.716,.16,.091)):
                    pts=[(k*(xx-.26*dz),yy+dy,self.z+up+dz) for dy,dz in burst(r)]
                    poly(b,pts,(k*.018,0,.006),3)
            self.tuft(b,(0,-.32,self.z+.43),(0,-.32,.36),.16,1)


VIEWS={"Peacock":(-.41,1.4,.47),"NineTailedFox":(.57,1.35,.37),
       "Crane":(-1.02,1.10,.38),"Pangolin":(-1.21,1,.68),"CaveBat":(-.44,1.38,.42),
       "GemBeetle":(-.86,1.12,.84),"QuartzTortoise":(-1.10,.96,.68),
       "CosmicWhale":(-1.30,1.05,.68),"CometFox":(-1.13,1,.50),"PrismStag":(-.28,1.36,.32)}
GLOW_INDEX={"Kirin":3,"NineTailedFox":1,"QuartzTortoise":3,"CrystalFox":1,"AmethystRam":3,
            "GlowSalamander":3,"GeodeBear":3,"PrismStag":3,"NebulaJelly":1,"CometFox":3,
            "GalaxyWolf":1,"CosmicWhale":3}


def build(mode,ids):
    assert bpy.app.background
    if mode=="h2":
        from zone911_review import render_baked
        assert ids and set(ids)<={"Crane","Tanuki","NineTailedFox","PrismStag","CosmicWhale"}
    rows=list(roster())
    assert len(rows)==len({row[1] for row in rows})==30 and set(ids)<={r[1] for r in rows}
    for zone,name,family,profile,length,ear,tail,palette,glow in rows:
        if ids and name not in ids:
            continue
        source=SOURCE/(name+".glb")
        if mode=="checks":
            if name in CHECKS:
                bake_textures.render_check(source,BAKED/("check_"+name+".png"))
            continue
        if mode=="distance":
            bpy.ops.wm.open_mainfile(filepath=str(ART/"blender/animals"/(name+".blend")),load_ui=False)
            scene=bpy.context.scene
            camera=scene.camera
            forward=camera.rotation_euler.to_quaternion() @ Vector((0,0,-1))
            camera.location-=forward*75
            camera.data.type="PERSP"
            camera.data.sensor_fit="VERTICAL"
            camera.data.lens=camera.data.sensor_height/(2*math.tan(math.radians(35)))
            camera.data.clip_end=160
            r=scene.render
            r.resolution_x,r.resolution_y=1920,1080
            r.use_border=r.use_crop_to_border=True
            r.border_min_x,r.border_max_x=.4625,.5375
            r.border_min_y,r.border_max_y=7/16,9/16
            scene.cycles.samples=12
            scene.cycles.use_denoising=False
            folder=BAKED/"zone911_distance_frames"
            folder.mkdir(exist_ok=True)
            r.filepath=str(folder/(name+".png"))
            bpy.ops.render.render(write_still=True)
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.file_preview_type="NONE"
        spec=read_spec(0," ".join([name,family,profile,str(length),ear,tail,*palette]))
        spec.zone=zone
        spec.length=max(2.5,min(8,length*10/6.8))
        animal=Axolotl(spec) if name=="Axolotl" else HabitatAnimal(spec)
        animal.sculpt()
        manifest,vertices=animal.build()
        tris=sum(len(ob.data.loop_triangles) for ob in bpy.context.scene.objects)
        print("SCULPT",name,tris,flush=True)
        if mode=="measure":
            continue
        assert glow==(name in GLOW_INDEX)
        if glow:
            add_glow(name,spec.rgb[GLOW_INDEX[name]])
        bpy.context.view_layer.objects.active=bpy.data.objects["Body"]
        bpy.ops.export_scene.gltf(filepath=str(source),export_format="GLB",use_selection=True,
            export_materials="EXPORT" if glow else "NONE",export_vertex_color="ACTIVE",
            export_all_vertex_colors=True,export_active_vertex_color_when_no_material=True,export_yup=True)
        source.with_suffix(".json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
        view=VIEWS.get(name,(-.86,1.16,.51))
        if mode!="h2":
            preview(name,vertices,view=view,
                    exposure=-.94 if name in ("Crane","GiantPanda","NineTailedFox","CrystalFox","PrismStag","MoonRabbit") else -.68)
        bake_asset(source)
        if mode=="h2":
            render_baked(source,view)
        print("FINISHED",name,flush=True)


if __name__=="__main__" and "bpy" in globals():
    args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    mode=args.pop(0) if args else "build"
    assert mode in ("measure","build","h2","checks","distance")
    build(mode,args)


def review_sheets(animals_only=False):
    sheet_names.extend(["Coral Lagoon","Jungle Ruins","Cloud Kingdom",*ZONES.values()])
    ACCENTS.extend(["#286e76","#526943","#6c5986","#52694a","#544e76","#555677"])
    for zone,card in ((9,"#e3e8df"),(10,"#dde3e9"),(11,"#dbe0ec")):
        sheet(zone,[[r[1]] for r in roster() if r[0]==zone],card_color=card)
    if animals_only:
        return
    canvas=Image.new("RGB",(1080,780),"#f1f0ec")
    d=ImageDraw.Draw(canvas)
    d.text((29,15),"Throw toys",font=font(35,True),fill="#292c38")
    d.line((30,69,1050,69),fill="#746389",width=3)
    for i,name in enumerate(TOY_IDS):
        x,y=30+(i%3)*344,87+(i//3)*342
        d.rounded_rectangle((x,y,x+330,y+327),radius=14,fill="#e2e4ed")
        with Image.open(ART/"exports/toys"/(name+".png")) as png:
            im=png.convert("RGBA").resize((273,273),Image.Resampling.LANCZOS)
            canvas.paste(im,(x+28,y+5),im)
        d.text((x+165,y+295),re.sub(r"(?<!^)(?=[A-Z])"," ",name),font=font(22,True),fill="#262b31",anchor="mm")
    canvas.save(ART/"exports/toys/extra_contact.png")


def distance_sheet():
    folder=BAKED/"zone911_distance_frames"
    canvas=Image.new("RGB",(1224,938),"#e0e4e9")
    d=ImageDraw.Draw(canvas)
    d.text((20,14),"100 studs",font=font(28,True),fill="#222639")
    d.text((20,51),"1920 × 1080    /    70° vertical field of view    /    native pixels at left, 2× at right",
           font=font(16),fill="#353941")
    for i,row in enumerate(roster()):
        name=row[1]
        x,y=12+(i%5)*241,89+(i//5)*140
        with Image.open(folder/(name+".png")) as png:
            im=png.convert("RGBA")
            box=im.getchannel("A").getbbox()
            assert box and min(box[0],box[1],im.width-box[2],im.height-box[3])>1,(name,box)
            im=im.crop(box)
            for offset,scale in ((56,1),(159,2)):
                cut=im.resize((im.width*scale,im.height*scale),Image.Resampling.NEAREST)
                canvas.paste(cut,(x+offset-cut.width//2,y+61-cut.height//2),cut)
        d.text((x+118,y+115),name,font=font(16,True),fill="#262b31",anchor="mm")
    canvas.save(BAKED/"zone911_distance.png")
    for row in roster():
        (folder/(row[1]+".png")).unlink()
    folder.rmdir()


def report():
    lines=["# Zones 9–11 animal and toy exports","",
           "H2 rebuilt five animal rigs. The measurements below come from all 30 animal GLBs and all six toy GLBs. "
           "Bounds are width × height × depth in studs (X × Y × Z). Each texture link opens the GLB containing "
           "the named 256 × 256 PNG atlas.","",
           "## Fixes in H2","",
           "| Animal | Before | After |","|---|---|---|",
           "| Crane | The neck read red below the white head. | The neck is black from breast to jaw. "
           "A small red crown sits on top of the head. |",
           "| PrismStag | The crystal branches crossed in projection and crowded the ears. | "
           "Two faceted antlers meet the top of the head ahead of the ears. Each has three integral pink-tipped "
           "tines. Both silhouettes and the gap between them read at 100 studs. "
           "[Native-resolution crop](../exports/animals/zone911_PrismStag_100studs.png) |",
           "| CosmicWhale | Small dark eyes and mostly purple fins blended into the indigo body. | "
           "Ice-white eyes surround dark pupils. The broad outer surfaces of WingL and WingR use the "
           "same luminous gold as the flank stars. |",
           "| Tanuki | Two dark eye patches read as separate spots on brown fur. | A dark band crosses "
           "the nose bridge and wraps onto both temples, framed by a cream forehead and cheeks. |",
           "| NineTailedFox | The tail tips overlapped in profile. | Nine individually tapered plumes "
           "radiate at 19° intervals in an angled fan, all in one Tail part. The pink tips can be counted "
           "in both views. [Rear](../exports/animals/zone911_NineTailedFox_rear.png) · "
           "[Side](../exports/animals/zone911_NineTailedFox_side.png) |","",
           "The three contact sheets use the final portraits. Each revised portrait was rendered from its "
           "re-imported textured GLB. The stag distance check used a 1920 × 1080 camera with a 70° vertical "
           "field of view, 100 studs from the center of the framed model. "
           "[Bamboo Grove](../exports/animals/zone9_contact.png) · "
           "[Crystal Caverns](../exports/animals/zone10_contact.png) · "
           "[Starlight Moon](../exports/animals/zone11_contact.png)","",
           "## Animals","",
           "| ID | Zone | Triangles | Bounds (studs) | Rigid parts | Embedded texture |",
           "|---|---:|---:|---|---|---|"]

    def measure(source):
        triangles,dims=check_file(source)
        relative=source.relative_to(ART/"exports")
        baked=GLB(BAKED/relative)
        atlas,=baked.doc["images"]
        bounds=" × ".join(f"{d:.3f}" for d in dims)
        texture=f"[{atlas['name']}.png]({relative.as_posix()})"
        return triangles,dims,bounds,texture

    for row in roster():
        zone,name,family,_,length=row[:5]
        source=SOURCE/(name+".glb")
        triangles,dims,bounds,texture=measure(source)
        rig=json.loads(source.with_suffix(".json").read_bytes())
        parts=rig["parts"]
        assert (rig["id"],rig["zone"],rig["bodyType"])==(name,zone,family)
        assert set(parts)==expected_parts(row)
        assert abs(dims[2]-max(2.5,min(8,length*10/6.8)))<1e-5
        raw=GLB(source)
        front=min(v[2] for tri in raw.triangles("Head") for v,_ in tri)+parts["Head"]["pivot"][2]
        assert front<parts["Body"]["pivot"][2]
        lines.append(f"| {name} | {zone} | {triangles:,} | {bounds} | {', '.join(parts)} | {texture} |")
    lines+=["","## Toys","","| ID | Triangles | Bounds (studs) | Embedded texture |","|---|---:|---|---|"]
    for name in TOY_IDS:
        triangles,_,bounds,texture=measure(ART/"exports/toys"/(name+".glb"))
        assert triangles<1500
        lines.append(f"| {name} | {triangles:,} | {bounds} | {texture} |")
    lines+=["","## Verification","",
            "For all 36 models, the baked GLB matched the raw GLB triangle by triangle for vertex positions, "
            "winding and base color. All 30 animals matched their rig manifests for part names, pivots and "
            "bounding boxes. Each faces −Z with +Y up, has its lowest vertex at Y = 0, and uses fewer than "
            "3,000 triangles. Each toy uses fewer than 1,500 triangles.","",
            "All H2 deliverables were completed. The visual checks used headless Blender."]
    (BAKED/"report_zone911.md").write_text("\n".join(lines)+"\n",encoding="utf-8")


if __name__=="__main__" and "bpy" not in globals():
    if sys.argv[1] in ("sheets","animal-sheets"):
        review_sheets(animals_only=sys.argv[1]=="animal-sheets")
    elif sys.argv[1]=="distance-sheet":
        distance_sheet()
    elif sys.argv[1]=="report":
        report()
