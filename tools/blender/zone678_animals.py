"""Job G. Use headless Blender -P this_file [-- [mode] [AnimalId ...]].

Modes: --build, --measure, --bake, --checks, --distance, --verify-sources.

Author in kit coordinates (+Y forward, +Z up); Animal.build owns the game transform.
The length column is the Config length, before applying the job A display scale.
"""
import json
import math
import sys
from pathlib import Path
from uuid import uuid4

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from animal_kit import Animal, BLENDS, OUT, PROFILES, preview, read_spec
from exclusive_animals import sparkle
import bake_textures

# zone, ID, rig, sculpt, Config length, ears, tail, coat / marking / light / detail / ink.
ROSTER = """
6 Crab crawler crab 2.0 none none F0503C FFAA78 FFF0CC FFAA78 282832
6 SeaTurtle crawler turtle 2.8 none bud 5AAA6E 967850 E9C997 70BD8B 282832
6 Pelican bird duck 2.6 none feather FAFAF5 ECA45A FFF5DB FFC846 282832
6 Flamingo bird flamingo 2.4 none feather FF8CB4 FFC8D7 FFF0E9 F39175 282832
6 Otter crawler otter 2.6 round taper 8C5F41 674636 D7B996 F5DDAD 282832
6 Parrot bird owl 2.0 none feather E63232 3C78F0 FFF0C5 FFDC3C 302D3B
6 SeaLion crawler seal 3.6 none none 785F4B 715246 AA8C6E E7D2AE 282832
6 Capybara quad capy 3.2 round nub A57850 825F41 DEB893 B9926E 282832
6 MantaRay flyer ray 3.2 none whip 283C64 789ABE EBF0FA 78DCFF 202B45
6 LagoonSerpent crawler serpent 6.0 none sea 28AABE 21677F 78F0DC FFE678 213751
7 TreeFrog hopper frog 1.6 none none 50D246 FF8C28 ECFFB4 E62828 30273A
7 Toucan bird duck 2.0 none feather 1E1E23 FF961E FFF0C8 FFC353 292632
7 Lemur quad pup 2.4 round lemur 9696A0 383748 F5F5F5 FFAA28 292635
7 Chameleon crawler gecko 2.2 none spiral 5AC85A 399451 E6F9AF FFD23C 282832
7 Monkey quad monkey 2.6 round spiral 8C5F3C 684635 F0D2AA D7AB89 282832
7 Sloth crawler sloth 2.8 none nub AA8C69 6E553C E9D3A8 F2DFBA 282832
7 Okapi quad okapi 3.6 leaf flag 5A3228 F5F0E6 D1A78C 92664E 282832
7 Gorilla quad gorilla 4.2 round none 323237 6E696E BDB3AB 605C65 282832
7 Jaguar quad catbig 3.8 round rings F0B446 322823 FFE6AD CC843C 282832
7 JadeTiger quad catbig 4.6 round rings 46C88C 143C2D E4FFCB FFF0A0 233734
8 CloudSheep quad sheep 2.6 drop bob FFFFFF C8BEF0 FFF6EB E4CEF1 282832
8 SkyBunny hopper rabbit 2.2 long bob C8E1FF AED2EF FFFFFF E8BADA 282832
8 Hummingbird bird hummer 1.4 none feather 3CC8B4 FF5A8C B1F9DE 75A4EF 282832
8 MoonMoth flyer moth 1.8 none none BEF0C8 78A0FF FFFADC 647FAD 303954
8 NimbusFox quad fox 2.8 point brush EBE6FF AA96FF FCF5DA D4F7FF 282832
8 AuroraOwl bird owl 2.0 none feather 96C8FF E6A0FF F1FCFF FFE678 33314A
8 Griffin quad griffin 3.8 none flag DCB45A FAFAF5 FFF0C9 FFC828 3C3340
8 Pegasus quad horse 4.0 short mane FAFAFF BED2FF FBEFE6 FFE696 45435D
8 Thunderbird flyer phoenix 3.2 none feather 3C50AA FFE63C FFFFFF 739CEE 263056
8 CelestialDragon quad dragon 6.8 leaf taper F0EBFF AA8CFF FFF7DD FFE178 484467
"""

PROFILES.update({
    "flamingo": (.90,1.36,.70,1.38,.62,.59,1.50),
    "otter": (.82,1.70,.70,.25,1.00,.83,.29),
    "capy": (1.18,1.72,1.10,.37,1.05,.93,.30),
    "ray": (.97,1.56,.40,.10,.83,.34,.00),
    "serpent": (.78,1.75,.74,.21,.98,.74,.63),
    "frog": (1.08,1.08,.64,.23,1.27,.57,.18),
    "monkey": (.86,1.13,.92,.58,1.09,1.02,.53),
    "sloth": (1.09,1.35,.90,.46,1.16,.93,.22),
    "gorilla": (1.34,1.50,1.25,.51,1.02,.90,.56),
    "hummer": (.76,.96,.72,.20,.71,.68,.38),
    "moth": (.41,1.27,.47,.24,.57,.53,.13),
    "griffin": (1.10,1.68,1.03,.64,1.00,.94,.56),
    "okapi": (1.02,1.82,1.02,.91,.93,.89,.91),
})

SIDES = ((-1,"L"),(1,"R"))
CHECKS = ("LagoonSerpent", "JadeTiger", "MoonMoth")
GLOW = {"LagoonSerpent":3, "JadeTiger":3, "NimbusFox":3, "Thunderbird":1, "CelestialDragon":3}


def line(part, points, radii, color, bands=None, sides=6):
    part.sweep(points, [(r,r) for r in radii], color, bands, sides)


class ZoneAnimal(Animal):
    def sculpt(self):
        self.name = self.s.id
        if self.name == "CloudSheep":
            self.head.main = 1
        if self.name == "Griffin":
            self.head.main = 1
        super().sculpt()

    def eyes(self, side, x, y, z, radius, iris=None):
        p = self.head
        if iris is not None:
            p.orb((side*x,y,z),(radius*1.40,radius*.90,radius*1.34),iris)
        p.orb((side*x,y+radius*.67,z),(radius*.88,radius*.41,radius),4)
        p.orb((side*x-radius*.19,y+radius*1.03,z+radius*.31),
              (radius*.23,radius*.13,radius*.25),2)

    def face(self):
        n, p, w, y, z = self.name, self.head, self.hw, self.hy+self.hd*.48, self.hz
        bills = {
            # Forward reach, height, half-width, half-depth, colour of the following band.
            "Pelican": [(-.07,-.12,.21,.15,3),(.18,-.21,.27,.235,3),(.62,-.20,.23,.195,3),(1.05,-.07,.035,.044,3)],
            "Flamingo": [(-.06,-.06,.13,.13,1),(.21,-.04,.15,.13,1),(.37,-.12,.14,.14,4),(.38,-.25,.095,.095,4),(.30,-.37,.02,.02,4)],
            "Parrot": [(-.09,-.01,.21,.16,3),(.16,.01,.23,.20,3),(.31,-.09,.16,.17,3),(.24,-.30,.025,.03,3)],
            "Toucan": [(-.09,.01,.22,.18,1),(.17,.04,.28,.23,1),(.64,.045,.23,.22,1),(.95,-.015,.19,.16,4),(1.14,-.15,.04,.055,4)],
            "Hummingbird": [(-.07,-.04,.065,.07,4),(.30,-.04,.054,.052,4),(.93,-.07,.016,.015,4)],
            "Griffin": [(-.06,-.06,.19,.15,3),(.19,-.065,.21,.16,3),(.33,-.13,.15,.13,3),(.29,-.32,.025,.025,3)],
            "Thunderbird": [(-.09,-.06,.16,.14,1),(.17,-.05,.18,.16,1),(.34,-.17,.06,.085,1),(.30,-.27,.02,.025,1)],
        }
        if n in bills:
            if n in ("Toucan","Parrot"):
                p.block((0,y-.075,z-.10),(w*.90,.18,self.hh*.61),2,.34)
            for k,_ in SIDES:
                self.eyes(k,w*.32,y+.008,z+self.hh*.17,w*.12)
            shape = bills[n]
            p.sweep([(0,y+a,z+b) for a,b,_,_,_ in shape],[(u,v) for _,_,u,v,_ in shape],
                    shape[0][-1],[v[-1] for v in shape[:-1]])
            if n == "Pelican":
                p.sweep([(0,y-.04,z-.025),(0,y+.27,z-.016),(0,y+.75,z-.035),(0,y+1.02,z-.05)],
                        [(.22,.05),(.28,.06),(.19,.05),(.035,.02)],1)
            return
        if n in ("Crab","TreeFrog","Chameleon","MoonMoth","MantaRay","Sloth","Monkey","Capybara","LagoonSerpent","Gorilla"):
            for k,_ in SIDES:
                x,ey,ez,r = w*.31,y,z+self.hh*.10,w*.115
                iris = None
                if n=="Crab":
                    x,ey,ez,r = w*.39,y-.06,z+.51,.11
                    line(p,[(k*x*.70,ey-.05,z+.10),(k*x,ey,ez)],[.068,.058],1)
                    iris=1
                elif n in ("TreeFrog","Chameleon"):
                    x,ey,ez,r=w*.40,y-.08,z+self.hh*.44,.165
                    iris=3
                elif n=="Sloth":
                    p.orb((k*x,y-.014,z+.04),(.246,.099,.181),1)
                    line(p,[(k*(x-.075),y+.089,z+.075),(k*x,y+.105,z+.097),(k*(x+.085),y+.085,z+.071)],[.025,.032,.015],4)
                    continue
                elif n=="Monkey":
                    p.orb((k*x*.80,y-.047,z+.02),(.29,.10,.29),2)
                    ey+=.041
                elif n=="MantaRay":
                    x,ey,ez,r=w*.42,y-.045,z+.13,.083
                    iris=3
                self.eyes(k,x,ey,ez,r,iris)
            if n in ("Monkey","Gorilla","Capybara","LagoonSerpent","Sloth"):
                depth=.44 if n=="Capybara" else .27
                p.block((0,y+.06,z-.155),(w*.70,depth,.29),1 if n in ("Capybara","Gorilla") else 2,.35)
                for k,_ in SIDES:
                    p.orb((k*.096,y+depth/2+.06,z-.125),(.033,.014,.024),4)
            if n in ("TreeFrog","Sloth","Crab"):
                front=y+(.205 if n=="Sloth" else .023)
                line(p,[(-.19,front,z-.13),(0,front+.035,z-.176),(.19,front,z-.13)],[.014,.024,.014],4)
            return
        super().face()

    def legs(self):
        n=self.name
        if n=="Flamingo":
            for k,side in SIDES:
                x=k*.207
                root=(x,-.03,self.leg+.14)
                p=self.part("Leg"+side,root,3)
                foot=(x,.04,.069) if k<0 else (x,.38,.67)
                hock=(x,-.08,.73) if k<0 else (x,-.40,.65)
                line(p,[root,hock,foot],[.069,.057,.041],3)
                p.block((x,foot[1]+.055,foot[2]),(.18,.265,.10),3)
            return
        if n=="Okapi":
            for k,side in SIDES:
                for front,label in ((True,"F"),(False,"B")):
                    x,y=k*self.w*.34,self.d*(.29 if front else -.29)
                    height=self.leg+self.h*.26
                    p=self.part("Leg"+label+side,(x,y,height),0)
                    levels=[(1,.16),(.72,.134),(.59,.123),(.52,.119),(.44,.116),
                            (.37,.114),(.29,.11),(.22,.11),(.13,.10),(.08,.105)]
                    p.sweep([(x,y+(.035 if front else -.085)*math.sin(math.pi*t),t*height) for t,r in levels],
                            [(r,r) for t,r in levels],0,[0,0,1,0,1,0,1,0,1])
                    p.block((x,y+.03,.096),(.253,.29,.19),4)
            return
        if n=="LagoonSerpent":
            # Four paired swimming fins occupy the crawler's hip sockets.
            for k,side in SIDES:
                for end,y in (("F",.44),("B",-.55)):
                    root=(k*.27,y,self.z-.13)
                    p=self.part("Leg"+end+side,root,2)
                    p.sweep([root,(k*.43,y-.08,.19),(k*.64,y-.29,.12),(k*.70,y-.38,.105)],
                            [(.095,.10),(.14,.10),(.085,.062),(.012,.015)],2)
            return
        if n in ("MantaRay","MoonMoth"):
            for k,side in SIDES:
                root=(k*self.w*.27,-.29,self.z-.09)
                p=self.part("Leg"+side,root,2)
                if n=="MantaRay":
                    p.sweep([root,(k*.29,-.54,.11),(k*.37,-.71,.072)],[(.10,.07),(.12,.08),(.03,.035)],2)
                else:
                    for i in range(3):
                        y=.33-i*.28
                        line(p,[(root[0],y,self.z-.055),(k*.28,y+.09,.14),(k*.31,y+.14,.035)],[.035,.028,.016],3)
            return
        if n in ("SeaTurtle","TreeFrog"):
            for k,side in SIDES:
                for front,label in ((True,"F"),(False,"B")):
                    x,y=k*self.w*.34,self.d*(.28 if front else -.27)
                    root=(x,y,self.leg+.14)
                    p=self.part("Leg"+label+side,root,0)
                    if n=="SeaTurtle":
                        reach=.61 if front else .37
                        p.sweep([root,(x+k*reach*.45,y-.025,.19),(x+k*reach,y-.17,.10),(x+k*(reach+.09),y-.35,.06)],
                                [(.14,.14),(.18,.115),(.15,.077),(.03,.037)],0)
                    else:
                        toe=(x+k*(.16 if front else .30),y+.12,.075)
                        line(p,[root,(x+k*(.17 if front else .32),y-.22,.23),toe],[.13,.16 if not front else .09,.066],0)
                        for j in (-1,0,1):
                            tip=(toe[0]+j*.11,toe[1]+.14-.035*abs(j),.065)
                            line(p,[toe,tip],[.039,.037],1)
                            p.orb(tip,(.060,.066,.041),1)
            return
        super().legs()

    def tail(self):
        kind=self.s.tail
        if kind not in ("lemur","spiral","sea","whip"):
            super().tail()
            return
        root=Vector((0,-self.d*.42,self.z+.04))
        p=self.part("Tail",root,0)
        if kind=="lemur":
            steps=[(i*.022,-i*.13,.038*i**1.43) for i in range(11)]
            radii=[.16-.006*i for i in range(10)]+[.045]
            bands=[1 if i%2==0 else 2 for i in range(10)]
        elif kind=="spiral":
            steps=[(0,0,0),(0,-.24,-.055)]
            for i in range(14):
                a=math.radians(-85-i*23)
                r=(.50 if self.name=="Monkey" else .38)*(1-i*.050)
                steps.append((-.10*i/13,-.40+r*math.cos(a),.43+r*math.sin(a)))
            radii=[.125*(1-.64*i/(len(steps)-1)) for i in range(len(steps))]
            bands=[0]*(len(steps)-1)
        elif kind=="sea":
            steps=[(0,0,0),(.12,-.34,-.04),(.27,-.68,-.16),(.28,-.99,-.19),
                   (.10,-1.33,-.12),(-.14,-1.63,.02),(-.29,-1.89,.22),(-.31,-2.11,.45)]
            radii=[.34,.34,.29,.26,.22,.16,.105,.032]
            bands=[0,1,0,2,0,1,3]
        else:
            steps=[(0,0,0),(0,-.42,-.03),(.07,-.84,.04),(.16,-1.32,.12),(.24,-1.68,.21)]
            radii=[.11,.079,.05,.029,.009]
            bands=[0,0,0,3]
        line(p,[root+Vector(v) for v in steps],radii,0,bands,8)

    def wings(self):
        n=self.name
        feathers={
            "SkyBunny":(.62,[2,0,2,2]), "Parrot":(1.08,[0,3,1,1]),
            "Hummingbird":(1.23,[0,2,3,3]), "AuroraOwl":(1.13,[0,1,2,1]),
            "Griffin":(1.43,[1,2,0,0]), "Pegasus":(1.49,[0,1,0,1]),
            "Thunderbird":(1.62,[0,3,1,0]),
        }
        if n not in feathers and n not in ("MantaRay","MoonMoth","CelestialDragon"):
            return super().wings()
        for k,side in SIDES:
            root=Vector((k*self.w*.38,self.d*.12,self.z+self.h*(.05 if n in ("MantaRay","MoonMoth") else .29)))
            p=self.part("Wing"+side,root,0)
            def pos(x,y,z):
                return root+Vector((k*x,y,z))
            if n in feathers:
                scale,colors=feathers[n]
                def featherpos(x,y,z):
                    return pos(x*scale,y*scale,z*scale)
                shoulder=featherpos(.48,-.07,.39)
                p.sweep([root,featherpos(.20,.02,.24),shoulder,featherpos(.72,-.14,.58)],
                        [(.13*scale,.12*scale),(.21*scale,.19*scale),(.20*scale,.15*scale),(.09*scale,.08*scale)],colors[0])
                for j,col in enumerate(colors):
                    a=featherpos(.15+j*.085,-.05+j*.035,.14+j*.047)
                    b=featherpos(.40+j*.134,-.39+j*.09,.16+j*.113)
                    c=featherpos(.48+j*.20,-.96+j*.232,.01+j*.218)
                    p.sweep([a,b,c],[(.16*scale,.13*scale),(.175*scale,.135*scale),(.019*scale,.026*scale)],col,sides=6)
                if n=="Thunderbird":
                    bolt=[(.12,.17),(.53,.51),(.45,.32),(.80,.60),(.48,.20),(.52,.34)]
                    p.badge([pos(a*scale,-.012*scale,b*scale) for a,b in bolt],(0,.036,0),1)
                continue
            if n=="MantaRay":
                # A kite-shaped upper deck and contiguous white underside.
                outline=[(0,.52,0),(.55,.39,.07),(1.37,.03,.17),(1.80,-.39,.33),
                         (1.18,-.48,.07),(.65,-.36,-.01),(.16,-.59,-.055),(0,-.57,-.06)]
                upper=[pos(*v) for v in outline]
                keel=pos(.48,-.03,.115)
                for a,b in zip(upper,upper[1:]+upper[:1]):
                    p.badge([keel,a,b],(0,0,-.038),0)
                p.badge([v+Vector((0,0,-.046)) for v in upper],(0,0,-.025),2)
                for x,y,z in ((.49,.15,.102),(.70,.04,.127),(.91,-.07,.14)):
                    p.orb(pos(x,y,z),(.083,.065,.022),3)
            elif n=="MoonMoth":
                # Luna-style forewings and the trailing, ribbon-shaped hindwing.
                for outline,base in [
                    ([(0,.38,0),(.66,.61,.30),(1.41,.63,.52),(1.67,.48,.55),
                      (1.38,-.03,.35),(.79,-.37,.13),(.14,-.28,0)],0),
                    ([(.09,.02,.012),(.74,.07,.20),(1.13,-.30,.25),(1.00,-.58,.18),
                      (.70,-.72,.06),(.77,-1.16,-.06),(.52,-.93,-.05),(.21,-.42,0)],2)]:
                    # All paint follows one wing plane, clear of both faces.
                    plane=lambda x,y:.32*x+.06*y-(.065 if base==2 else 0)
                    face=[pos(x,y,plane(x,y)) for x,y,_ in outline]
                    p.badge(face,(0,0,-.055),base)
                for x,y,r in ((.98,.21,.205),(.63,-.39,.141)):
                    for f,col,offset in ((1,3,.009),(.72,1,.020),(.41,2,.030)):
                        ring=[(x+r*f*math.cos(j*math.tau/10),y+r*f*math.sin(j*math.tau/10)) for j in range(10)]
                        p.badge([pos(u,v,.32*u+.06*v+offset-(.065 if y<0 else 0)) for u,v in ring],(0,0,.007),col)
                panel=[(.18,.39),(.73,.55),(1.39,.58),(1.58,.46),(1.41,.46),(.73,.44)]
                p.badge([pos(x,y,.32*x+.06*y+.009) for x,y in panel],(0,0,.008),1)
            else:
                wrist=pos(.68,-.10,.98)
                tips=[pos(1.64,-.17,.77),pos(1.46,-.68,.33),pos(1.03,-.90,.17),pos(.54,-.84,.06)]
                edge=[tips[0],pos(1.44,-.34,.62),tips[1],pos(1.14,-.54,.43),tips[2],pos(.78,-.58,.32),tips[3],root]
                for a,b in zip(edge,edge[1:]):
                    p.badge([wrist,a,b],(0,-.045,0),1)
                for tip in (root,*tips):
                    line(p,[wrist,tip],[.068,.025],0)
                p.orb(wrist,(.090,.08,.09),3)

    def markings(self):
        n=self.name
        if n in ("Crab","SeaTurtle","Pelican","Flamingo","Otter","Parrot","SeaLion","Capybara","MantaRay","LagoonSerpent"):
            self.lagoon()
        elif self.s.zone==7:
            self.jungle()
        else:
            self.cloud()

    def crest(self, color, height, count=3):
        for i in range(count):
            k=i-(count-1)/2
            x,y,z=k*.12,self.hy,self.hz+self.hh*.41
            lift=height*(1-.21*abs(k))
            self.head.sweep([(x,y,z),(x*1.5,y-.055,z+lift*.47),(x*1.85,y-.27,z+lift)],
                            [(.105,.115),(.093,.112),(.016,.022)],color,sides=6)

    def lagoon(self):
        n,p,b=self.name,self.head,self.body
        z,w,d,h=self.z,self.w,self.d,self.h
        if n=="SeaTurtle":
            b.block((0,-.07,z+.10),(w*1.15,d*1.10,.19),2,.22)
            def scute(theta,rise,radius):
                return Vector((w*.567*radius*math.cos(theta),-.07+d*.54*radius*math.sin(theta),z+rise))
            levels=[(.14,1),(.34,.97),(.54,.75),(.67,.42)]
            b.rings([[scute(i*math.tau/10,rise,radius) for i in range(10)] for rise,radius in levels],[1,1,1])
            for j in range(10):
                # Raised tiles follow the dome, separated by the brown shell underneath.
                aa,bb=(j+.055)*math.tau/10,(j+.945)*math.tau/10
                for row in (1,2):
                    lo,lr=levels[row-1]
                    hi,hr=levels[row]
                    points=[scute(t,a+.014,r+.022) for t,a,r in
                            ((aa,lo+.015,lr),(bb,lo+.015,lr),(bb,hi-.014,hr),(aa,hi-.014,hr))]
                    b.badge(points,(0,0,.014),3 if j%3 else 0)
            b.block((0,-.07,z+.678),(.43,.53,.055),2,.25)
        elif n=="Flamingo":
            b.sweep([(0,.29,z+.16),(0,.69,z+.53),(0,.66,z+.87),(0,.37,z+1.17),(0,self.hy,self.hz)],
                    [(.18,.16),(.126,.13),(.095,.11),(.111,.12),(.13,.13)],0)
        elif n in ("Otter","SeaLion"):
            for k,_ in SIDES:
                for i in range(3):
                    y=self.hy+self.hd*.5+.17
                    line(p,[(k*.19,y,self.hz-.13-i*.045),(k*.39,y+.035,self.hz-.10-i*.069),
                            (k*(.56+i*.035),y-.025,self.hz-.09-i*.094)],[.024,.020,.009],3)
        elif n=="Parrot":
            self.crest(0,.44)
            self.parts["Tail"].colors[-9:]=[1]*9
        elif n=="MantaRay":
            b.verts.clear()
            b.faces.clear()
            b.colors.clear()
            stations=[(-.88,.11,.082),(-.60,.32,.15),(-.16,.54,.20),(.24,.59,.21),(.54,.42,.15),(.77,.26,.11)]
            b.sweep([(0,y,z) for y,_,_ in stations],[(r,t) for _,r,t in stations],0)
            b.sweep([(0,y,z-.073) for y,_,_ in stations],[(r*.99,t*.83) for _,r,t in stations],2)
            for k,_ in SIDES:
                p.sweep([(k*.29,self.hy+.08,self.hz),(k*.36,self.hy+.36,self.hz+.04),(k*.41,self.hy+.51,self.hz+.13)],
                        [(.13,.12),(.11,.085),(.055,.06)],0,[0,2])
        elif n=="LagoonSerpent":
            b.verts.clear()
            b.faces.clear()
            b.colors.clear()
            b.sweep([(0,-.84,z+.04),(.06,-.62,z+.02),(.10,-.35,z-.012),(.10,-.15,z-.02),
                     (.045,.10,z+.02),(0,.28,z+.10),(0,.48,z+.26),(0,.56,z+.48),(0,self.hy,self.hz)],
                    [(.33,.32),(.38,.35),(.40,.36),(.38,.35),(.37,.34),(.33,.32),(.32,.31),(.29,.28),(.28,.26)],
                    0,[0,0,2,0,1,0,2,0])
            self.crest(3,.58)
            for i in range(5):
                y=.43-i*.26
                b.sweep([(0,y,z+h*.43),(0,y-.035,z+h*.68),(0,y-.20,z+h*(1.02-.06*i))],
                        [(.12,.14),(.095,.12),(.016,.02)],2,[2,3],sides=5)
            for k,_ in SIDES:
                p.badge([(k*.39,self.hy,self.hz+.16),(k*.80,self.hy-.18,self.hz+.41),
                         (k*.69,self.hy-.23,self.hz+.13),(k*.86,self.hy-.30,self.hz+.08),
                         (k*.65,self.hy-.27,self.hz-.06),(k*.41,self.hy,self.hz-.10)],(0,.045,0),2)
                for i in range(4):
                    y=-.51+i*.32
                    center=.04 if i<3 else 0
                    b.orb((center+k*(.37 if i<3 else .31),y,z+(.10 if i>=2 else .015)),(.063,.087,.088),3)

    def jungle(self):
        n,p,b=self.name,self.head,self.body
        w,d,h,z=self.w,self.d,self.h,self.z
        if n=="Chameleon":
            y=self.hy
            p.badge([(-.10,y+.21,self.hz+.25),(-.10,y-.24,self.hz+.72),
                     (-.10,y-.39,self.hz+.26),(-.10,y-.20,self.hz+.15)],(.20,0,0),3)
            for k,_ in SIDES:
                for j in range(3):
                    b.orb((k*w*.5,-.33+.29*j,z+.04),(.036,.075,.14),3)
        elif n=="Lemur":
            for k,_ in SIDES:
                # Back the kit eyes with black fur, keeping the pupils in front.
                p.orb((k*self.hw*.29,self.hy+self.hd*.48-.053,self.hz+.11),(.245,.065,.219),1)
                p.orb((k*self.hw*.29,self.hy+self.hd*.50+.029,self.hz+.11),(.087,.040,.105),3)
                p.orb((k*self.hw*.29,self.hy+self.hd*.50+.059,self.hz+.11),(.042,.025,.074),4)
        elif n=="Sloth":
            for side,label in SIDES:
                for j in (-1,0,1):
                    leg=self.parts["LegF"+label]
                    x=leg.pivot.x+j*.075
                    line(leg,[(x,leg.pivot.y+.13,.13),(x,leg.pivot.y+.27,.12),(x,leg.pivot.y+.34,.055)],[.044,.039,.016],3)
        elif n=="Okapi":
            b.sweep([(0,self.d*.23,z+.09),(0,self.hy-.10,self.hz-.11)],[(.37,.39),(.28,.29)],0)
            for k,label in SIDES:
                x=k*.22
                line(p,[(x,self.hy,self.hz+.29),(x+k*.038,self.hy-.02,self.hz+.65)],[.083,.064],3)
                p.orb((x+k*.038,self.hy-.02,self.hz+.66),(.088,.082,.092),1)
                for i in range(3):
                    y=-.48+i*.15
                    b.badge([(k*w*.505,y,z+.19),(k*w*.505,y+.072,z+.20),
                             (k*w*.505,y+.11,z-.15),(k*w*.505,y+.079,z-.18)],(k*.01,0,0),1)
        elif n=="Gorilla":
            b.block((0,-.18,z+.26),(w*.99,d*.86,h*.71),1,.40)
            for k,label in SIDES:
                root=self.parts["LegF"+label].pivot
                leg=self.parts["LegF"+label]
                leg.sweep([(k*.45,root.y,z+.38),(k*.71,root.y+.05,z+.13),(k*.73,root.y+.12,.55),(k*.69,root.y+.22,.19)],
                          [(.27,.29),(.38,.34),(.25,.26),(.20,.20)],0)
                leg.block((k*.69,root.y+.24,.14),(.42,.49,.27),1)
        elif n=="Jaguar":
            for k,_ in SIDES:
                for j,(y,up,r) in enumerate(((-.53,.11,.13),(-.28,-.12,.12),(-.15,.16,.13),(.07,-.065,.12),(.31,.13,.13))):
                    for frac,col,xoff in ((1,1,0),(.48,3,.015)):
                        rim=[(k*(w*.50+xoff),y+r*frac*math.cos(i*math.tau/7),z+up+r*frac*math.sin(i*math.tau/7)) for i in range(7)]
                        b.badge(rim,(k*.012,0,0),col)
                for dx,dy in ((.18,.10),(.35,-.07)):
                    p.orb((k*dx,self.hy+dy,self.hz+self.hh*.494),(.068,.071,.025),1)
        elif n=="JadeTiger":
            for k,_ in SIDES:
                for i,y in enumerate((-.55,-.24,.07,.38)):
                    path=[(k*w*.07,y,z+h*.504),(k*w*.325,y+.005,z+h*.504),
                          (k*w*.505,y+.072,z+h*.263),(k*w*.505,y+.15,z-h*(.25 if i%2==0 else .15))]
                    for j,(a,e) in enumerate(zip(path,path[1:])):
                        width=(.155,.14,.115,.015)
                        b.badge([a,(a[0],a[1]+width[j],a[2]),(e[0],e[1]+width[j+1],e[2]),e],(k*.006,0,.006),1)
                for i in range(2):
                    p.badge([(k*self.hw*.501,self.hy-.12+i*.20,self.hz+.13),
                             (k*self.hw*.501,self.hy-.01+i*.20,self.hz+.10),
                             (k*self.hw*.501,self.hy+.025+i*.20,self.hz-.12)],(k*.009,0,0),1)
            self.forehead_star(.14,3)

    def forehead_star(self,r,color):
        outline=[]
        for dx,dz in sparkle(r):
            height=self.hh*.29+dz
            inset=max(0,height/self.hh-.262)*.34/.238
            outline.append((dx,self.hy+self.hd*.50*(1-inset)+.012,self.hz+height))
        self.head.badge(outline,(0,.012,0),color)

    def cloud(self):
        n,p,b=self.name,self.head,self.body
        w,d,h,z=self.w,self.d,self.h,self.z
        if n=="CloudSheep":
            for k in (-1,0,1):
                p.orb((k*.24,self.hy+.055,self.hz+self.hh*.43),(.245,.255,.205),0)
                for y in (-.45,.02,.45):
                    b.orb((k*w*.32,y,z+.27),(.32,.34,.34-.045*abs(k)),0)
            for k,_ in SIDES:
                for y in (-.45,.03,.45):
                    b.orb((k*w*.44,y,z-.03),(.21,.32,.34),0)
        elif n=="MoonMoth":
            for k,_ in SIDES:
                def point(t):
                    return Vector((k*(.11+.44*t),self.hy+.04+.13*t,self.hz+.20+.62*t))
                line(p,[point(0),point(1)],[.042,.014],3)
                for j in range(1,6):
                    start=point(j/7)
                    for side in (-1,1):
                        end=start+Vector((k*side*.094,.015,.135))
                        line(p,[start,end],[.039,.008],3, sides=5)
        elif n=="NimbusFox":
            tail=self.parts["Tail"]
            tail.colors[:]=[3 if col==2 else (1 if i>16 else col) for i,col in enumerate(tail.colors)]
            for v in tail.verts:
                local=v-tail.pivot
                v.x=tail.pivot.x+1.45*local.x
                v.y=tail.pivot.y+1.15*local.y
                v.z=tail.pivot.z+1.32*local.z
            for k,_ in SIDES:
                p.sweep([(k*self.hw*.33,self.hy+.02,self.hz-.10),(k*self.hw*.46,self.hy+.04,self.hz-.19),
                         (k*self.hw*.62,self.hy-.06,self.hz-.32)],[(.16,.17),(.16,.12),(.018,.02)],2,sides=6)
            y=self.hy+self.hd*.5
            p.sweep([(0,y+.03,self.hz-.15),(0,y+.18,self.hz-.14),(0,y+.34,self.hz-.115)],
                    [(.24,.15),(.19,.12),(.071,.063)],2,[2,2])
            p.orb((0,y+.335,self.hz-.10),(.087,.064,.07),4)
            for _,label in SIDES:
                ear=self.parts["Ear"+label]
                for i,face in enumerate(ear.faces):
                    if min(ear.verts[v].z for v in face)>ear.pivot.z+.10:
                        ear.colors[i]=3
        elif n in ("AuroraOwl","Griffin","Thunderbird"):
            if n=="AuroraOwl":
                for k,_ in SIDES:
                    line(p,[(k*.38,self.hy,self.hz+.35),(k*.49,self.hy-.04,self.hz+.54),
                            (k*.66,self.hy-.15,self.hz+.78)],[.16,.105,.016],1)
            else:
                self.crest(1 if n=="Thunderbird" else 2,.58)
                if n=="Thunderbird":
                    self.forehead_star(.112,2)
                    # High-contrast lightning bib on the curved breast.
                    bolt=[(-.12,.28),(.15,.28),(.015,.072),(.18,.11),(-.12,-.25),(-.043,-.047),(-.18,-.075)]
                    for sign in (-1,1):
                        p.badge([(sign*(self.hw*.28+x*.52),self.hy+self.hd*.511,self.hz+y*.62-.14)
                                 for x,y in bolt],(0,.018,0),1)
                    b.badge([(x,d*.535-.06*abs(y),z+y) for x,y in bolt],(0,.030,0),1)
                else:
                    for k,label in SIDES:
                        leg=self.parts["LegF"+label]
                        for j in (-1,0,1):
                            x,y=leg.pivot.x+j*.086,leg.pivot.y+.11
                            line(leg,[(x,y,.112),(x,y+.14,.109),(x,y+.209,.04)],[.047,.044,.012],3)
                    for i in (-1,0,1):
                        line(p,[(i*.20,self.hy+.10,self.hz-.28),(i*.23,self.hy+.09,self.hz-.46),
                                (i*.28,self.hy-.01,self.hz-.71+.06*abs(i))],[.15,.13,.018],1)
        elif n=="Hummingbird":
            b.orb((0,d*.42,z+.06),(w*.35,.17,h*.35),1)
            p.block((0,self.hy+.18,self.hz-.20),(self.hw*.79,.29,.22),1,.36)
        elif n=="Pegasus":
            p.sweep([(-.02,self.hy+.025,self.hz+self.hh*.46),(-.12,self.hy+.24,self.hz+self.hh*.53),
                     (-.24,self.hy+.38,self.hz+self.hh*.30)],[(.19,.17),(.17,.13),(.05,.04)],1)
            for i in range(6):
                y=self.hy-.08-i*.12
                height=self.hz+self.hh*.44-i*.13
                owner=p if i<3 else b
                owner.sweep([(0,y,height-.08),(0,y-.03,height+.11),(-.09,y-.19,height+.02)],
                            [(.15,.13),(.16,.16),(.04,.04)],1,[1,3] if i in (1,4) else None)
        elif n=="CelestialDragon":
            for k,_ in SIDES:
                line(p,[(k*.30,self.hy,self.hz+.38),(k*.39,self.hy-.04,self.hz+.67),
                        (k*.47,self.hy-.28,self.hz+.93),(k*.58,self.hy-.45,self.hz+1.05)],[.15,.14,.078,.016],3,[1,3,3])
                for y,up,r in ((-.48,.08,.17),(-.18,-.08,.09),(.08,.10,.13)):
                    b.badge([(k*w*.505,y+a,z+up+c) for a,c in sparkle(r)],(k*.015,0,0),3)
            self.forehead_star(.14,3)
            for i in range(5):
                y=.52-i*.28
                line(b,[(0,y,z+h*.40),(0,y-.04,z+h*.60),(0,y-.16,z+h*(.88-.042*i))],[.14,.11,.014],1,[1,3])


def add_glow(name, rgb):
    # Use the existing per-face pigment as the mask so it survives the one-PNG bake.
    mat=bpy.data.materials["Toy lacquer"].copy()
    mat.name=name+" luminous inlay"
    shader=mat.node_tree.nodes.get("Principled BSDF")
    linear=[((v/255+.055)/1.055)**2.4 if v>10 else v/255/12.92 for v in rgb]
    shader.inputs["Emission Color"].default_value=(*linear,1)
    shader.inputs["Emission Strength"].default_value=.40
    found=0
    for ob in bpy.context.scene.objects:
        mesh=ob.data
        paint=mesh.color_attributes["Col"]
        matches=[f for f in mesh.polygons if tuple(round(v*255) for v in paint.data[f.loop_start].color_srgb[:3])==rgb]
        if matches:
            mesh.materials.append(mat)
            for face in matches:
                face.material_index=1
            found+=len(matches)
    assert found, name


def specs():
    for row in ROSTER.strip().splitlines():
        zone,line_spec=row.split(maxsplit=1)
        spec=read_spec(0,line_spec)
        spec.zone=int(zone)
        spec.length=min(10 if spec.id=="CelestialDragon" else 8,max(2.5,spec.length*10/6.8))
        yield spec


def distance_check():
    bpy.ops.wm.open_mainfile(filepath=str(BLENDS/"Toucan.blend"),load_ui=False)
    scene=bpy.context.scene
    camera=scene.camera
    forward=camera.rotation_euler.to_quaternion() @ Vector((0,0,-1))
    # The kit portrait is 25 studs from its target. Preserve its three-quarter angle.
    camera.location-=forward*75
    camera.data.type="PERSP"
    camera.data.sensor_fit="VERTICAL"
    camera.data.lens=camera.data.sensor_height/(2*math.tan(math.radians(35)))
    camera.data.clip_end=150
    render=scene.render
    render.resolution_x,render.resolution_y=1920,1080
    render.use_border=render.use_crop_to_border=True
    render.border_min_x,render.border_max_x=.475,.525
    render.border_min_y,render.border_max_y=.45,.55
    scene.cycles.samples=32
    scene.cycles.use_denoising=False
    render.filepath=str(bake_textures.OUT/"toucan_100_studs.png")
    bpy.ops.render.render(write_still=True)


def main():
    assert bpy.app.background
    args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    mode=args.pop(0) if args and args[0].startswith("--") else "--build"
    if mode=="--distance":
        distance_check()
        return
    assert mode in ("--build","--measure","--bake","--checks","--verify-sources")
    roster=list(specs())
    assert len(roster)==len({s.id for s in roster})==30 and set(args)<={s.id for s in roster}
    for spec in roster:
        if args and spec.id not in args:
            continue
        source=OUT/(spec.id+".glb")
        target=bake_textures.OUT/"animals"/source.name
        if mode=="--bake":
            # Job C's paint routine, scoped to this exact animal path.
            temp=target.parent/(".jobG-"+uuid4().hex)
            temp.mkdir()
            try:
                bake_textures.paint(source,target,temp)
            finally:
                for item in temp.iterdir():
                    item.unlink()
                temp.rmdir()
        elif mode=="--verify-sources":
            bpy.ops.wm.open_mainfile(filepath=str(BLENDS/(spec.id+".blend")),load_ui=False)
            meshes={o.name:o for o in bpy.context.scene.objects if o.type=="MESH"}
            rig=json.loads(source.with_suffix(".json").read_bytes())
            assert meshes.keys()==rig["parts"].keys()
            for ob in meshes.values():
                attr=ob.data.color_attributes.active_color
                assert attr.name=="Col" and attr.domain=="CORNER"
                assert not ob.parent and not ob.modifiers
                for face in ob.data.polygons:
                    assert len({tuple(attr.data[i].color_srgb) for i in face.loop_indices})==1
        elif mode=="--checks":
            if spec.id not in CHECKS:
                continue
            bake_textures.render_check(source,bake_textures.OUT/("check_"+spec.id+".png"))
        else:
            bpy.ops.wm.read_factory_settings(use_empty=True)
            animal=ZoneAnimal(spec)
            animal.sculpt()
            manifest,vertices=animal.build()
            if mode=="--measure":
                print("MEASURED",spec.id,sum(len(o.data.loop_triangles) for o in bpy.context.scene.objects),flush=True)
                continue
            if spec.id in GLOW:
                add_glow(spec.id,spec.rgb[GLOW[spec.id]])
            bpy.context.view_layer.objects.active=bpy.data.objects["Body"]
            bpy.ops.export_scene.gltf(filepath=str(source),export_format="GLB",use_selection=True,
                export_materials="EXPORT" if spec.id in GLOW else "NONE",export_vertex_color="ACTIVE",
                export_all_vertex_colors=True,export_active_vertex_color_when_no_material=True,export_yup=True)
            source.with_suffix(".json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
            BLENDS.mkdir(parents=True,exist_ok=True)
            views={"MoonMoth":(-.52,1.08,1.47),"MantaRay":(-.70,1.05,1.04),
                   "Pelican":(-1.21,1.04,.49),"Toucan":(-1.21,1.04,.51),
                   "LagoonSerpent":(-1.37,.98,.67),"CelestialDragon":(-1.12,.98,.70)}
            exposure=-1.02 if spec.zone==8 or spec.id=="Pelican" else -.58
            preview(spec.id,vertices,view=views.get(spec.id,(-.86,1.16,.51)),exposure=exposure)
        print("FINISHED",mode,spec.id,flush=True)


if __name__=="__main__":
    main()
