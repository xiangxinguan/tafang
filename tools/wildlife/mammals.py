import numpy as np
from faces import face
from markings import brush, basket
from mesh import bananas, X, Y, Z


# Flank sections run from the hips to the neck.
BREEDS = {
    'weasel': ('b4602c','653320','ffedc4',.50,.268,.659,.998,.307,.178,.192,.83),
    'raccoon': ('8d8984','322c2c','f7ead3',.649,.442,.772,.82,.384,.225,.295,1.097),
    'fox': ('df5121','3d2526','fff1d2',.814,.316,.988,.854,.341,.188,.232,1.18),
    'mouse': ('99989b','696671','efe3d2', .508, .324, .52, .78, .326, .17, .235, .942),
    'bear': ('473933','2d2526','e5c898', .91, .61, 1.18, 1.01, .505, .41, .404, 1.77)
}


def sculpt(m):
    coat, dark, light, height, width, head_y, head_z, radius, leg, spread, back = BREEDS[m.kind]
    bear = m.kind == 'bear'
    mouse = m.kind == 'mouse'
    hip, shoulder = -.47, .45
    m.bone('Neck', (0,height,shoulder))
    high = back-height
    rows = [(-.91,height,.002,.008),(-.82,height,width*.65,high*.61),
            (-.56,height+.06,width,high*.89),(-.24,height+.05,width*.98,high*.92),
            (.12,height,width*.92,high*.91),(.41,height+.055,width*.91,high*.78),
            (.71,head_y,width*.68,radius*.82),(.89,head_y,.004,.002)]
    if m.kind == 'weasel':
        rows[3:6] = [(-.25,.579,.214,.272),(.138,.54,.212,.22),(.462,.506,.241,.248)]
    if bear:
        rows[3:6] = [(-.24,.93,.611,.68),(.15,1.02,.60,.73),(.43,1.08,.635,.69)]
    m.loft(rows,coat,('Spine','Neck',lambda p: np.clip((p[...,2]-.21)*2,0,1)),22,.44 if mouse else .18)
    center = np.array([0.,head_y,head_z])
    face(m,center,radius,coat,dark,light)
    if m.kind in ('fox','weasel'):
        m.tube([(0,head_y-.1,.887),(0,head_y-.243,.734),(0,height-.216,.552),
                (0,height-.252,.141)], [.184,.229,.16,.035],light,'Neck',12)
    if bear:
        m.ball((0,.638,.816),(.088,.066,.067),light,'Neck',11)
    for side in (-1,1):
        if m.kind == 'fox':
            for j in range(6):
                p = np.array([side*(.201+j*.027),head_y-.15+j*.057,.69])
                m.tube([p,p+[side*.028,-.119,-.075],p+[side*.065,-.234,-.24]],
                       [.107,.098,.001],light,'Neck',7)
        for i,z in enumerate((shoulder,hip)):
            foot(m, side, i, z, height, spread, leg, dark, coat)
        if bear:
            m.tube([(side*.45,1.04,.795),(side*.34,.824,.848),(side*.175,.699,.833),
                    (0,.638,.817)], [.004,.08,.098,.074],light,'Neck',10)
            for j in range(7):
                a = j*.35-.84
                point = np.array([side*.53*np.cos(a),1.11+.63*np.sin(a),.53])
                m.tube([point*.91,point,point+[side*.112,-.29,-.41]],
                       [.138,.111,.001],coat if j%3 else dark,'Neck',9)
    if m.hi:
        rng = np.random.default_rng(427)
        for j in range(190):
            z = rng.uniform(-.56,.51)
            y,w,h = [np.interp(z,*np.array(rows).T[[0,i]]) for i in (1,2,3)]
            a = rng.uniform(-.35,3.49)
            normal = np.array([w*np.cos(a),h*np.sin(a),0])
            p = np.array([0,y,z])+normal
            m.tube([p-.12*normal,p-.022*normal,p+.01*normal-.16*Z-.02*Y],
                   [.026,.021,.001],coat,'Spine',4,flat=.67)
    if mouse or bear:
        tail(m,dark,coat)
    else:
        brush(m,dark,coat)
    if m.kind == 'raccoon':
        basket(m)
        bananas(m,1.49,-.14)
    else:
        bananas(m,back+.027 if not bear else back-.012,-.10)


def foot(m, s, i, z, h, spread, width, dark, coat):
    name = 'Foot'+str(i+(2 if s>0 else 0))
    x = spread*s
    m.bone(name,(x,h,z))
    w = width * (.88 if i==0 else 1)
    if m.kind == 'fox':
        m.ball((x,h*.845,z),(w*.75,h*.51,w),coat,name,13)
    else:
        m.ball((x,h*.88,z),(w*.75,h*.66,w),coat,name,13)
    ankle = z + (-.083 if i else .057)
    m.tube([(x,h*.75,z),(x,h*.44,z+(.11 if i else -.071)),(x,w*.335,ankle),(x,w*.156,ankle)],
           [w*.61,w*.51,w*.389,.014],dark,name,9)
    pad = .23*w
    m.ball((x,pad,ankle+.22*w),(.53*w,pad,.69*w),dark,name,9)
    for j in (-1,0,1):
        tip = np.array([x+j*.27*w,pad*.82,ankle+w*(.82-.09*abs(j))])
        m.ball(tip,(.193*w,pad*.82,.37*w),dark,name,7)
        if m.hi or m.kind == 'bear':
            m.tube([tip+.21*w*Z,tip+.398*w*Z,tip+w*(.601*Z-.14*Y)],
                   [.085*w,.067*w,.001],'d2ac84',name,5)


def tail(m,dark,coat):
    m.bone('Tail',(0,.46,-.75))
    if m.kind == 'bear':
        m.ball((0,.93,-.836),(.139,.161,.161),dark,'Tail')
        return
    m.bone('Tip',(.27,.12,-1.41),'Tail')
    points = [[0,.48,-.76],[.056,.28,-1.04],[.27,.12,-1.41],[.57,.063,-1.68],
              [.632,.046,-2.01],[.55,.075,-2.24]]
    weights = ('Tail','Tip',lambda p: np.clip((-p[...,2]-1.21)*2.5,0,1))
    m.tube(points,[.087,.067,.057,.042,.025,.001],dark,weights,11)
    if m.hi:
        for j in range(1,33):
            u = j/7
            a,b = np.array(points[int(u):int(u)+2])
            p = a+(b-a)*(u%1)
            w = np.interp(u,range(6),[.087,.067,.057,.042,.025,.001])
            m.tube([p,p+.037*(b-a)],[w+.002,w],coat,weights,6)
