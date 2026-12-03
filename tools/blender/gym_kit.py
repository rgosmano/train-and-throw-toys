"""Four R15 gym stations in five unlock materials, with hand-prop origins."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from prop_kit_common import Model, INK, CREAM, GOLD, TEAL

# Frame, deep edge, trim, pad, badge
TIERS = {
    "Wood": ("BD824D","794830","E6B680","476A63","F5D292"),
    "Iron": ("718B9C","3C5065","BACBD0","384658","E47756"),
    "Gold": ("ECA743","A36B37","FFE391","704368","47BEAF"),
    "Diamond": ("80DBE8","337C9C","CDF6EF","345C8C","BCEDFF"),
    "Cosmic": ("654B92","342E56","B493DF","38365C","6FE8C0"),
}


def foot(m,x,y,length,colors):
    frame, edge, trim, pad, badge = colors
    m.box((x,y,.13),(.64,length-.14,.26),edge,.09)
    for end in (-1,1):
        m.box((x,y+end*(length/2-.15),.17),(.69,.30,.34),pad,.06)


def upright(m,x,y,h,colors,tier):
    frame, edge, trim, pad, badge = colors
    m.box((x,y,h/2+.13),(.40,.42,h),frame,.055)
    m.box((x,y,.52),(.49,.48,.21),trim)
    z=h-.27
    m.box((x,y,z),(.46,.46,.23),edge)
    if tier in {"Diamond","Cosmic"}:
        m.star((x,y-.241,z),(0,-1,0),.17,badge)
    else:
        m.rod((x,y-.225,z),(x,y-.254,z),.085,badge,sides=8)
    m.box((x,y,h+.14),(.45,.47,.13),trim)
    if tier == "Cosmic":
        for offset,sz in ((.31,.078),(.56,.128),(.78,.063)):
            m.star((x+.050,y-.224,h*offset),(0,-1,0),sz,badge)
        m.star((x+.211,y,h*.63),(1,0,0),.125,trim)
    elif tier == "Diamond":
        for side in (-1,1):
            m.rod((x+side*.11,y-.215,h*.34),(x,y-.216,h*.54),.024,badge,sides=5)
            m.rod((x,y-.216,h*.54),(x+side*.11,y-.215,h*.70),.024,badge,sides=5)
    elif tier == "Iron":
        for height in (.85,1.32):
            m.rod((x,y-.211,height),(x,y-.248,height),.059,trim,sides=6)


def cushion(m, center, size, colors):
    frame,edge,trim,pad,badge=colors
    x,y,z=center
    w,d,h=size
    m.box((x,y,z-h*.23),(w+.055,d+.05,h*.72),trim,.12)
    m.box((x,y,z+h*.12),(w,d,h),pad,.14)


def weight(m,x,y,z,length,radius,name,colors,tier):
    frame,edge,trim,pad,badge=colors
    shaft=.095 if radius>.45 else .086
    def segment(a,b,r,c,sides=12):
        m.rod((x+a,y,z),(x+b,y,z),r,c,name,sides)
    segment(-length/2,length/2,shaft,trim)
    for sign in (-1,1):
        def ring(distance,thickness,r,color,n=12):
            a=sign*distance
            segment(a-thickness/2,a+thickness/2,r,color,n)
        if name=="Bar":
            ring(length*.21,.51,shaft+.034,pad)
        else:
            ring(.22,.095,shaft+.033,pad)
        segs=8 if tier in {"Diamond","Cosmic"} else 12
        for offset,r,c in ((.38,radius*.83,edge),(.22,radius,frame),(.08,radius*.68,trim)):
            ring(length/2-offset,.14,r,c,segs)
        ring(length/2+.012,.062,radius*.23,badge,8)


def bench(m,c,t):
    frame,edge,trim,pad,badge=c
    for x in (-1.52,1.52):
        foot(m,x,.15,6.95,c)
        upright(m,x,1.9,3.64,c,t)
        m.box((x,1.65,3.54),(.42,.76,.17),trim)
        m.box((x,1.34,3.68),(.42,.17,.35),edge)
        m.rod((x,2.70,.31),(x,1.9,1.53),.13,frame)
    for y in (-2.05,1.63):
        m.box((0,y,.37),(3.13,.40,.33),frame)
        m.box((0,y,1.02),(.56,.49,1.16),edge)
    m.box((0,-.13,1.47),(.67,5.55,.37),frame)
    cushion(m,(0,-2.13,1.81),(1.50,1.30,.33),c)
    cushion(m,(0,.47,1.81),(1.57,3.72,.33),c)
    weight(m,0,1.62,3.735,4.85,.63,"Bar",c,t)
    return {"Bar":(0,1.62,3.735)}


def dumbbells(m,c,t):
    frame,edge,trim,pad,badge=c
    for x in (-2.06,2.06):
        foot(m,x,0,2.38,c)
        for sign in (-1,1):
            m.rod((x,sign*.86,.30),(x,sign*.20,2.59),.165,frame,sides=8)
        m.box((x,0,2.54),(.50,.80,.30),trim)
        m.rod((x,-.414,2.55),(x,-.45,2.55),.099,badge,sides=8)
    for y in (-.28,.28):
        m.box((0,y,2.37),(4.48,.18,.25),edge)
    m.box((0,.11,1.06),(4.23,.33,.35),frame)
    pivots={}
    for x,name in ((-1.04,"DumbbellL"),(1.04,"DumbbellR")):
        weight(m,x,0,2.79,1.75,.43,name,c,t)
        pivots[name]=(x,0,2.79)
    return pivots


def dips(m,c,t):
    frame,edge,trim,pad,badge=c
    for x in (-1.28,1.28):
        foot(m,x,0,4.52,c)
        for y in (-1.37,1.37):
            upright(m,x,y,2.90,c,t)
        m.rod((x,-1.86,3.18),(x,1.86,3.18),.15,trim)
        m.rod((x,-.75,3.18),(x,.75,3.18),.19,pad)
        for y in (-.76,.76):
            m.rod((x,y-.048,3.18),(x,y+.048,3.18),.20,badge)
    m.box((0,1.36,.35),(2.65,.39,.30),frame)
    return {}


def shoulder(m,c,t):
    frame,edge,trim,pad,badge=c
    for x in (-1.48,1.48):
        foot(m,x,0,4.28,c)
        upright(m,x,1.12,4.84,c,t)
        m.rod((x,1.12,4.50),(x,-.21,4.09),.146,frame)
        m.rod((x-.16,1.12,4.50),(x+.16,1.12,4.50),.26,trim)
    for y in (-.89,1.11):
        m.box((0,y,.38),(3.09,.40,.36),frame)
    m.box((0,1.12,4.69),(3.08,.33,.32),edge)
    m.box((0,-.41,1.01),(.61,.58,1.24),frame)
    cushion(m,(0,-.40,1.65),(1.73,1.57,.32),c)
    m.box((0,.65,2.75),(1.65,.32,2.32),trim,.11)
    m.box((0,.46,2.76),(1.58,.26,2.27),pad,.14)
    m.box((0,.44,4.03),(1.08,.30,.51),pad,.10)
    weight(m,0,-.21,4.09,4.31,.46,"Bar",c,t)
    return {"Bar":(0,-.21,4.09)}


if __name__ == "__main__":
    for station, builder in (("BenchPress",bench),("Dumbbells",dumbbells),("DipBars",dips),("ShoulderPress",shoulder)):
        for tier, colors in TIERS.items():
            model=Model(station+"_"+tier)
            pivots=builder(model,colors,tier)
            metal, roughness = {"Wood":(0,.79),"Iron":(.53,.41),"Gold":(.62,.31),
                                "Diamond":(.13,.20),"Cosmic":(.32,.33)}[tier]
            finishes={col:(tier,metal,roughness) for col in colors[:3]}
            model.finish("gym",pivot=pivots,direction=(.82,-1,.56),finishes=finishes)

