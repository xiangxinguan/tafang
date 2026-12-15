import numpy as np
from mesh import X, Y, Z, rgb


def fox_ears(m, pt, side, coat):
    def ear(depth, top, width, thick, color, start):
        n = round(m.scale*11)
        u = np.arange(n)*np.pi*2/n
        t = np.linspace(0,1,n)[:,None]
        radius = (1-t**1.64)*(.84+.28*np.sin(t*np.pi))+.001
        x = side*(.678+.38*t)+width*radius*np.cos(u)
        z = depth-.108*t-thick*radius*np.sin(u)
        y = start+t*(top-start)+np.zeros_like(z)
        coords = np.stack([x,y,z],-1)
        m.surface(np.asarray(pt(0,0,0)) + coords*np.linalg.norm(pt(1,0,0)-pt(0,0,0)),color,'Head')
    ear(-.215,1.77,.405,.218,'392121',.39)
    ear(-.105,1.621,.351,.16,coat,.48)
    ear(.013,1.454,.244,.102,'f7b195',.572)


def brush(m, dark, coat):
    fox = m.kind == 'fox'
    raccoon = m.kind == 'raccoon'
    m.bone('Tail',(0,.66,-.74))
    m.bone('Tip',(.29,.53,-1.56),'Tail')
    path = [[0,.68,-.73],[.17,.52,-1.18],[.29,.51,-1.54],[.39,.55,-1.92],
            [.44,.66,-2.32],[.46,.83,-2.69]]
    weights = ('Tail','Tip',lambda p: np.clip((-p[...,2]-1.32)*2,0,1))
    if raccoon:
        path = np.array(path)*[1.32,.90,.84]
        m.tube(path,[.16,.193,.212,.206,.159,.002],dark,weights,13)
        attrs, faces = m.parts['coat'].pop()
        # Keep the ring boundaries sharp while sharing the same continuous center line.
        rows = faces[:,0] // (1+round(13*m.scale))
        for parity, color in enumerate([dark, 'aaa79d']):
            ring = np.floor(np.maximum(0,rows-1)*10/rows.max()).astype(int) % 2 == parity
            copy = list(attrs)
            copy[2] = np.broadcast_to(rgb(color),attrs[2].shape)
            m.parts['coat'].append((copy,faces[ring]))
    elif fox:
        m.tube(path[:5],[.138,.23,.306,.331,.226],coat,weights,16)
        m.tube([path[3]+.95*(np.array(path[4])-path[3]),path[4],path[5]],
               [.232,.237,.001],'fff1da',weights,15)
        for j in range(18 if m.hi else 8):
            a = j*2.4
            offset = np.array([np.cos(a),np.sin(a),0])
            p = path[3]+offset*.26
            m.tube([p+.27*Z,p,p-.235*Z+.09*Y-offset*.043],
                   [.069,.068,.001],'cc4722',weights,7)
    else:
        m.tube(path,[.108,.127,.136,.108,.08,.002],dark,weights,11)


def basket(m):
    m.bone('Basket',(0,1.02,-.142))
    m.bone('Cargo',(0,1.02,-.142),'Basket')
    for s in [-1,1]:
        m.tube([(s*.25,1.06,.13),(s*.44,.89,.29),(s*.463,.69,.26),(s*.39,.46,.19),
                (s*.23,.34,.152),(0,.31,.12)], [.048]*6,'643018','Spine',7)
    # The four walls surround a hollow opening. Weave the stakes through alternating bands.
    for j in range(8):
        h = 1.02+j*.061
        w = .244+j*.011
        for s in [-1,1]:
            for axis in [X,Z]:
                at = [0,h,-.142]+s*axis*w
                other = Z if axis is X else X
                m.tube([at-w*other,at+w*other],[.042,.042],
                       ['c0762b','f1ae51','df8c39'][j%3],'Basket',7)
    for a in np.linspace(-1,1,7):
        for s in [-1,1]:
            for axis in [X,Z]:
                other = Z if axis is X else X
                bottom = [0,1.01,-.142]+(s*axis+a*other)*.265
                top = [0,1.475,-.142]+(s*axis+a*other)*.346
                m.tube([bottom,top],[.023,.022],'975020','Basket',6)
    m.ball((0,1.039,-.142),(.32,.045,.32),'6a341e','Basket',9)
