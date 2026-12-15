import numpy as np
from mesh import X, Y, Z, bananas


def carapace(m):
    teal, brass, black = '125254','db8834','202933'
    m.bone('Neck',(0,.39,.31))
    m.bone('Head',(0,.412,.48),'Neck')
    m.ball((0,.409,-.194),(.542,.36,.823),black,'Spine',21,finish='matte')
    m.ball((0,.498,.272),(.494,.278,.332),brass,'Neck',17)
    m.ball((0,.544,.289),(.49,.281,.324),teal,'Neck',21)
    m.ball((0,.421,.638),(.382,.254,.334),black,'Head',18)
    m.ball((0,.504,.663),(.353,.209,.295),teal,'Head',17)
    for s in (-1,1):
        m.ball((s*.173,.514,-.397),(.381,.416,.677),brass,'Spine',20)
        m.ball((s*.173,.552,-.395),(.373,.421,.665),teal,'Spine',24)
        for j in range(1,5):
            x = .17+.076*j
            path = []
            for z in np.linspace(-.92,.033,9):
                d = 1-((x-.173)/.373)**2-((z+.395)/.665)**2
                path.append((s*x,.552+.421*np.sqrt(max(0,d)),z))
            m.tube(path,[.005 if j%2 else .009]*9,'337370','Spine',6)
        m.ball((s*.319,.489,.794),(.082,.091,.096),brass,'Head',12,finish='gloss')
        m.ball((s*.337,.496,.837),(.066,.073,.076),'2a1314','Head',12,finish='gloss')
        m.ball((s*.35,.52,.893),(.02,.021,.023),'ffdf72','Head',8)
        m.tube([(s*.151,.40,.775),(s*.285,.374,1.079),(s*.241,.477,1.341),(s*.091,.612,1.475)],
               [.128,.085,.056,.001],black,'Head',13)
        m.tube([(s*.241,.434,1.181),(s*.055,.491,1.229)],[.069,.001],brass,'Head',8)
        feeler = (s*.59,.806,1.044)
        m.tube([(s*.239,.592,.773),(s*.431,.741,.833),feeler],[.031,.02,.016],black,'Head',8)
        m.ball(feeler,(.051,.045,.047),brass,'Head',9)
        for j in range(3):
            name = 'Foot'+str(j+(3 if s>0 else 0))
            z = .41-j*.381
            base = np.array([.28*s,.334,z])
            m.bone(name,base)
            knee = base+[s*.338,.047,(1-j)*.177]
            ankle = knee+[s*.114,-.287,(1-j)*.217]
            toe = ankle+[s*.121,-.074,(1-j)*.135]
            m.tube([base,knee,ankle,toe],[.089,.075,.044,.014],black,name,10,finish='matte')
            m.ball(knee,(.079,.082,.081),brass,name,9)
            m.ball(ankle,(.046,.051,.053),black,name,8,finish='matte')
            m.ball(toe,(.046,.021,.055),black,name,7,finish='matte')
        if m.hi:
            rng = np.random.default_rng(12)
            for i in range(93):
                v,a = rng.uniform(0,1.37),rng.uniform(-1.31,1.31)
                p = [s*(.173+.373*np.cos(a)*np.sin(v)),.552+.421*np.cos(v),-.395+.665*np.sin(a)*np.sin(v)]
                m.ball(p,(.011,.007,.016),'164342' if i%4 else '948449','Spine',6)
    m.tube([(0,.623,-1.01),(0,.889,-.71),(0,.934,-.42),(0,.881,-.08),(0,.728,.143)],
           [.007,.022,.019,.016,.007],black,'Spine',8)
    bananas(m,1.002,-.264)
