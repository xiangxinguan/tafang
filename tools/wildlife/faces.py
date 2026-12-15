import numpy as np
from mesh import X, Y, Z
from markings import fox_ears


def face(m, center, r, coat, dark, light):
    mouse = m.kind == 'mouse'
    bear = m.kind == 'bear'
    m.bone('Head', center - .55*r*Z, 'Neck')

    def pt(x, y, z):
        return center + np.array([x, y, z])*r

    def ball(where, size, color, res=11, **options):
        m.ball(pt(*where), np.array(size)*r, color, 'Head', res, **options)

    def tube(points, widths, color, res=6, **options):
        m.tube([pt(*p) for p in points], np.array(widths)*r, color, 'Head', res, **options)

    muzzle = 'b27d51' if bear else 'e2ceb6' if mouse else light
    length = 1.64 if mouse or m.kind=='fox' else 1.35
    ball((0,.03,0), (1,.87,1.02), coat, 21)
    ball((0,-.24,.75), (.58,.46,length-.79), muzzle, 18)
    ball((0,-.50,.76), (.47,.21,length-.89), dark)
    ball((0,-.57,.76), (.45,.20,length-.93), muzzle)
    ball((0,-.17,length-.12), (.29 if bear else .19,.165,.18), '281f23' if not mouse else '865858',
         13, finish='gloss')
    for s in (-1, 1):
        ball((.12*s,-.17,length+.024),(.058,.039,.028),'170f13',8)
        ball((.263*s,-.34,length-.49), (.30,.234,.375), muzzle, 14)
        tube([(.06*s,-.49,length-.15),(.3*s,-.53,length-.32),(.50*s,-.47,.86)],
             [.01,.037,.012], '271817')
        if not mouse:
            tube([(.36*s,-.47,length-.36),(.36*s,-.56,length-.34),(.33*s,-.67,length-.33)],
                 [.063,.046,.001], 'ffeac2', 8)
        if mouse and m.hi:
            for j in range(5):
                tube([(.43*s,-.26-j*.04,1.29),(.78*s,-.22-j*.065,1.39-j*.11),
                      ((1.28+j*.1)*s,-.13-j*.13,1.50-j*.23)], [.013,.008,.001], 'd5c5b6', 4)
        ball((s*.73,-.19,.12),(.34,.44,.53),coat,13)
        if m.kind == 'raccoon':
            ball((s*.68,.126,.571),(.592,.38,.236),dark,16,tilt=-s*.18,yaw=s*.64)
            ball((s*.612,.498,.557),(.477,.156,.201),light,12,tilt=s*.135,yaw=s*.52)
        eye = .195 if mouse else .145
        ball((s*.565,.132,.775),(.301,eye+.069,.11),'332022',13,tilt=s*.23,yaw=s*.52)
        ball((s*.57,.132,.818),(.218,eye,.10),'170f10',14,yaw=s*.48,finish='gloss')
        ball((s*.571,.127,.884),(.138,eye*.885,.086),'e69021',14,yaw=s*.43,finish='gloss')
        ball((s*.569,.135,.922),(.067,eye*.71,.062),'21120c',11,finish='gloss')
        ball((s*.548-.042,.185,.986),(.039,.038,.026),'fffee5',8,finish='gloss')
        ball((s*.565,.344,.747),(.436,.129,.153),dark,12,tilt=s*.32,yaw=s*.54)
        ball((s*.52,.429,.677),(.417,.134,.145),coat,11,tilt=s*.35,yaw=s*.53)
        if m.kind == 'fox':
            fox_ears(m,pt,s,coat)
        ear = .55 if mouse else .328
        if m.kind != 'fox':
            ball((s*.75,.65,-.50 if m.kind=='weasel' else -.26),(ear,ear*1.16,.195),dark,15,tilt=-s*.23,notch=mouse,yaw=s*.31)
            ball((s*.776,.67,-.369 if m.kind=='weasel' else -.129),(ear*.82,ear*.91,.104),'bb7a75' if mouse else '835747',
             13,tilt=-s*.23,yaw=s*.31,notch=mouse)
            ball((s*.796,.66,-.317 if m.kind=='weasel' else -.077),(ear*.62,ear*.71,.072),'884e4f' if mouse else '54342c',
             12,tilt=-s*.23,yaw=s*.31)
        for i in range(6 if m.hi else 3):
            y = -.54+i*.16
            tube([(.73*s,y,.42),(.96*s,y-.1,.06),((1.03+.07*(i%2))*s,y-.27,-.46)],
                 [.136,.154,.003], coat if i%2 else dark, 7, flat=.71)
    if bear:
        tube([(.03,.24,1.008),(.15,.118,1.12),(.25,-.05,1.258)], [.01,.035,.002], 'e7be93')
    if m.hi:
        # Short overlapping tufts follow the cheek and forehead contours.
        rng = np.random.default_rng(188)
        for i in range(175):
            a, v = rng.uniform(-1.4,1.4), rng.uniform(-.35,.96)
            if abs(a)<.84 and v<.6:
                continue
            start = np.array([np.sin(a)*np.cos(v), .87*np.sin(v)+.03, np.cos(a)*np.cos(v)])
            end = start + np.array([.117*np.sin(a), .118*np.sin(v)-.06, -.21])
            tube([start*.96,start*.994,end], [.028,.036,.001], coat, 4, flat=.54)
