"""Build modular pen pieces and four original hub landmarks."""
import sys
from math import cos, sin, pi
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from prop_kit_common import Model, circle, CREAM, CORAL, GOLD, INK, TEAL

WOOD="A5663D"
HONEY="DAA467"
GREEN="459A72"
PINE="356747"
PLUM="714678"


def pitched(m,x,y,z,w,d,h,slope,color,part):
    """Slab with its back edge higher by slope times depth."""
    bm=m.mesh(color,part)
    corners=[(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]
    rings=[[bm.verts.new((x+i,y+j,z+j*slope+offset)) for i,j in corners] for offset in (0,h)]
    a,b=rings
    bm.faces.new(a[::-1])
    bm.faces.new(b)
    for i in range(4):
        j=(i+1)%4
        bm.faces.new((a[i],a[j],b[j],b[i]))


def paw(m,x,y,z,s,color,part):
    m.oval((x,y,z-.12*s),(.29*s,.071*s,.215*s),color,part,12,6)
    for dx,dz in ((-.28,.13),(-.10,.26),(.10,.26),(.28,.13)):
        m.oval((x+dx*s,y,z+dz*s),(.087*s,.063*s,.125*s),color,part,10,6)


def fencepost(m,x,height):
    m.box((x,0,height*.5),(.49,.53,height),CREAM,.06)
    m.box((x,0,.22),(.61,.64,.44),HONEY,.07)
    m.box((x,0,height),(.62,.65,.23),"FFDD98",.075)


def fence(m):
    for x in (-3.69,3.69):
        fencepost(m,x,2.44)
    for z in (.79,1.82):
        m.box((0,0,z),(7.22,.28,.40),GREEN,.05)
        for x in (-3.49,3.49):
            m.rod((x,-.145,z),(x,-.17,z),.069,GOLD,sides=8)


def gate(m):
    for x in (-3.63,3.63):
        fencepost(m,x,6.45)
    m.box((0,0,6.50),(7.98,.66,.36),HONEY,.09)
    for x in (-1.14,1.14):
        m.rod((x,0,6.42),(x,0,5.95),.078,INK)
    m.box((0,0,5.61),(2.93,.28,.82),WOOD,.13)
    paw(m,0,-.165,5.59,.95,CREAM,"PenSign")
    for side in (-1,1):
        group="GateL" if side<0 else "GateR"
        for i in range(5):
            x=side*(.37+i*.648)
            h=2.39+.40*cos(i*pi/9)
            m.box((x,0,.24+h/2),(.60,.26,h),TEAL if i%2 else GREEN,.07,group)
        for z in (.51,2.19):
            m.box((side*1.65,-.17,z),(3.17,.15,.23),CREAM,.03,group)
        m.rod((side*.13,-.19,.61),(side*3.13,-.19,2.17),.109,CREAM,group,6)
        for z in (.66,2.14):
            m.box((side*3.34,-.20,z),(.55,.17,.20),INK,.03,group)
        m.rod((side*.24,-.23,1.36),(side*.24,-.23,1.70),.083,GOLD,group)
    return {"GateL":(-3.38,0,0),"GateR":(3.38,0,0)}


def frame(m,w,d,h,color,trim,slope=0):
    for x in (-w/2,w/2):
        for y in (-d/2,d/2):
            post_h=h+y*slope
            m.box((x,y,post_h/2),(.56,.55,post_h),color,.08,"Posts")
            m.box((x,y,.33),(.78,.77,.66),trim,.08,"Posts")
            m.box((x,y,post_h-.35),(.65,.64,.22),trim,.05,"Posts")


def plaque(m,label,y,z,w,h,trim,part="Lettering"):
    m.box((0,y,z),(w,.38,h),WOOD,.16,"Signs")
    m.box((0,y-.20,z),(w-.28,.105,h-.23),trim,.105,"Signs")
    m.sign(label,(0,y-.274,z),w-.69,h-.39,INK,part)


def kiosk(m):
    frame(m,9,5.8,6.4,TEAL,CREAM)
    m.box((0,2.95,3.21),(9.05,.29,5.87),"408B76",.06,"ShopShell")
    for x in (-4.49,4.49):
        m.box((x,0,1.13),(.30,5.8,2.10),"438C78",.05,"ShopShell")
        m.box((x,0,2.20),(.54,5.81,.23),HONEY,.05,"ShopShell")
    m.box((0,-2.57,1.06),(8.69,.76,1.99),TEAL,.10,"Counter")
    for i in range(-5,6):
        m.box((i*.73,-2.97,1.03),(.09,.09,1.72),GREEN,.02,"Counter")
    m.box((0,-2.64,2.15),(9.43,1.29,.31),CREAM,.07,"Counter")
    m.box((0,2.50,3.23),(8.5,.96,.20),HONEY,.06,"Stock")
    for i in (-1,0,1):
        m.oval((i*2.36,2.36,3.72),(.47,.46,.44),(CORAL,GOLD,"76CBC2")[i+1],"Stock",12,6)
    for i in range(3):
        m.lathe((2.2,-2.58,2.30+i*.18),[(.46,0),(.57,.08),(.41,.18)],(TEAL,GOLD,CORAL)[i],"Stock",16)
    m.oval((-2.28,-2.58,2.76),(.48,.48,.48),CORAL,"Stock",16,8)
    m.tube([(-2.28+.48*cos(a),-2.58+.48*sin(a),2.76) for a in circle(24)],.035,CREAM,"Stock",closed=True)
    m.rod((-.65,-2.55,2.58),(.44,-2.55,2.58),.14,GOLD,"Stock")
    for x in (-.67,.46):
        for y in (-2.67,-2.43):
            m.oval((x,y,2.58),(.20,.16,.16),GOLD,"Stock",10,6)
    m.box((0,.15,6.40),(10.35,7.0,.40),"297668",.10,"Roof")
    for i in range(9):
        x=(i-4)*1.14
        c=CORAL if i%2==0 else CREAM
        pitched(m,x,-3.29,6.12,1.14,1.72,.20,.36,c,"Awning")
        m.box((x,-4.11,5.75),(1.14,.19,.36),c,.08,"Awning")
    m.oval((0,.18,7.41),(.99,.99,.99),CORAL,"Roof",20,10)
    m.tube([(.99*cos(a),.18+.99*sin(a),7.41) for a in circle(32)],.058,CREAM,"Roof",closed=True)
    plaque(m,"Toy Shop",-3.47,6.85,4.8,1.24,CREAM)


def sell(m):
    frame(m,7.8,5.15,6.07,WOOD,CREAM,-.18)
    for i in range(6):
        m.box((0,2.54,.61+.82*i),(7.77,.35,.79),(WOOD,HONEY)[i%2],.055,"Siding")
    for x in (-3.91,3.91):
        for i in range(6):
            m.box((x,0,.61+i*.81),(.35,5.12,.785),(HONEY,"BB8454")[i%2],.06,"Siding")
    m.box((0,-2.53,1.26),(7.55,.65,2.49),WOOD,.09,"Counter")
    for i in range(9):
        m.box(((i-4)*.80,-2.88,1.30),(.75,.15,2.14),(HONEY,"CC9356")[i%2],.05,"Counter")
    m.box((0,-2.52,2.57),(8.7,1.36,.31),"F3C47D",.09,"Counter")
    for i in range(8):
        pitched(m,(i-3.5)*1.19,0,6.03,1.18,6.67,.37,-.18,(PINE,"447954")[i%2],"Roof")
    m.box((0,-3.33,6.65),(9.52,.23,.39),PINE,.05,"Roof")
    plaque(m,"Sell Shack",-3.47,6.27,5.66,1.19,CREAM)
    for i in range(3):
        m.lathe((.12*i,-3.03,6.94+i*.165),[(.47,0),(.53,.039),(.53,.127),(.46,.163)],GOLD,"Coins",16)
    m.rod((3.52,-2.88,6.55),(3.52,-2.88,5.50),.072,INK,"Lantern")
    m.lathe((3.52,-2.88,4.66),[(.29,0),(.35,.10),(.28,.18)],INK,"Lantern",6)
    m.lathe((3.52,-2.88,4.82),[(.26,0),(.30,.47),(.26,.56)],"FFCE69","Lantern",6)
    m.lathe((3.52,-2.88,5.34),[(.36,0),(.37,.09),(.12,.24)],INK,"Lantern",6)
    for x,y,z in ((-2.16,.64,1.0),(1.18,1.05,1.02),(.53,1.24,2.84)):
        m.box((x,y,z),(1.86,1.56,1.72),HONEY,.07,"Crates")
        for sign in (-1,1):
            m.box((x+sign*.76,y-.80,z),(.18,.12,1.71),WOOD,.03,"Crates")


def stall(m):
    frame(m,8.28,5.4,5.59,PLUM,GOLD)
    # Truncated hip canopy with gold eaves.
    m.box((0,0,5.60),(9.86,6.83,.36),GOLD,.11,"Canopy")
    bm=m.mesh(PLUM,"Canopy")
    rings=[]
    for w,d,z in ((9.79,6.78,5.75),(4.58,2.02,7.39)):
        rings.append([bm.verts.new((x*w/2,y*d/2,z)) for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))])
    a,b=rings
    bm.faces.new(a[::-1])
    bm.faces.new(b)
    for i in range(4):
        j=(i+1)%4
        bm.faces.new((a[i],a[j],b[j],b[i]))
        m.rod(a[i].co,b[i].co,.087,"D69769","Canopy",8)
    m.lathe((0,0,7.39),[(.38,0),(.41,.15),(.29,.27)],GOLD,"Finial",8)
    m.lathe((0,0,7.63),[(.13,0),(.68,.57),(.48,.84)],"EF82AE","Finial",8)
    for i,x in enumerate((-2.52,0,2.52)):
        m.box((x,-1.52,1.02),(1.91,1.76,2.04),PLUM,.13,"Displays")
        m.box((x,-1.52,2.09),(2.11,1.92,.27),CREAM,.09,"Displays")
        if i==0:
            m.lathe((x,-1.52,2.23),[(.12,0),(.52,.46),(.38,.68)],"EF82AE","Displays",8)
        elif i==1:
            for k in range(3):
                m.lathe((x,-1.52,2.23+k*.16),[(.46,0),(.52,.04),(.51,.16)],GOLD,"Displays",12)
        else:
            m.star((x,-1.52,2.85),(0,-1,0),.67,GOLD,"Displays")
            m.rod((x,-1.52,2.22),(x,-1.52,2.64),.08,GOLD,"Displays")
    plaque(m,"Robux Stall",-3.45,5.87,5.63,1.18,CREAM)


def index(m):
    for x in (-3.55,3.55):
        m.box((x,0,.22),(1.15,2.77,.44),WOOD,.09,"Stand")
        m.box((x,.23,3.02),(.51,.54,5.5),HONEY,.07,"Stand")
        m.rod((x,1.13,.35),(x,.27,2.78),.19,WOOD,"Stand",8)
    for s in (-1,1):
        x=1.99*s
        m.box((x,.10,3.76),(3.98,.51,4.86),PINE,.18,"Binding")
        m.box((x,-.19,3.78),(3.83,.24,4.58),"E8C694",.13,"Pages")
        m.box((x,-.325,3.80),(3.68,.12,4.40),CREAM,.115,"Pages")
    m.box((0,-.26,3.77),(.16,.22,4.47),HONEY,.06,"Binding")
    m.sign("Index",(-1.96,-.418,5.23),2.91,.64,INK,"Title")
    paw(m,-1.94,-.40,3.82,1.60,WOOD,"Stamp")
    for i,w in enumerate((2.54,1.88)):
        m.box((-2.03,-.406,2.60-.21*i),(w,.058,.09),HONEY,.025,"Stamp")
    for i,c in enumerate((CORAL,TEAL,"9DC769","BA94D4")):
        x=1.10+(i%2)*1.53
        z=4.77-(i//2)*1.65
        m.box((x,-.412,z),(1.22,.10,1.27),HONEY,.1,"Stamp")
        m.box((x,-.476,z),(1.08,.065,1.13),c,.08,"Stamp")
        paw(m,x,-.53,z,.94,CREAM,"Stamp")
    for i,c in enumerate((GOLD,CORAL,TEAL)):
        m.box((4.04,-.03,5.35-i*.88),(.56,.29,.60),c,.09,"Tabs")


if __name__ == "__main__":
    for name,build in (("PenFence",fence),("PenGate",gate),("ToyShop",kiosk),
                       ("SellShack",sell),("RobuxStall",stall),("IndexBoard",index)):
        model=Model(name)
        pivots=build(model)
        model.finish("buildings",pivot=pivots,direction=(.47,-1,.35))

