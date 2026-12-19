"""Tailored sleeves, individually posed hands, binding, trousers and shoes."""
from geometry import *
from anatomy import base,joint

def sweep(part,spine,radii,fabric,crumple=.0,sides=24,start=X):
    normal=start.copy();rows=[]
    for i,(p,r) in enumerate(zip(spine,radii)):
        d=unit(spine[min(i+1,len(spine)-1)]-spine[max(i-1,0)])
        second=unit(np.cross(d,normal))
        normal=unit(np.cross(second,d))
        t=i/(len(spine)-1)
        row=[]
        for j in range(sides+1):
            a=TAU*j/sides
            fold=sin(7*a+2.3*sin(t*9))*.035+.025*cos(13*a-6*t)
            fold+=.085*sin(t*64+2.8*sin(2*a))*(exp(-((t-.46)/.15)**2)+.55*exp(-((t-.84)/.13)**2))
            k=r*(1.+crumple*fold)
            q=p+k*(normal*cos(a)+second*sin(a))
            row.append(part.add(q,(j/sides,t)))
        rows.append(row)
    part.strip(rows,fabric)
    part.face(rows[0][:-1],fabric,True);part.face(rows[-1][:-1],fabric)

def hand(part,p,sign,at,direction,thumb,forearm):
    palm=mat('Fingers','B07953',.68)
    side='l-' if sign>0 else 'r-'
    get=lambda name:joint(p,side+name)
    old=get('hand')
    def basis(a,b):
        f=unit(a);out=unit(np.cross(f,b))
        return np.stack([f,np.cross(out,f),out],axis=1)
    frame=basis(get('finger-3-1')-old,get('finger-2-1')-get('finger-5-1'))
    new=basis(direction,thumb)
    local=(p-old)@frame
    pick=set(np.nonzero((p[:13380,0]*sign>.343)&(local[:13380,0]>-.054)&(np.linalg.norm(local[:13380,1:],axis=1)<.138))[0])
    faces=[f for g,f in base()[1] if g=='body' and all(k in pick for k in f)]
    idx={}
    for i in sorted(set(k for f in faces for k in f)):
        q=local[i].copy()
        if sign<0:q[2]*=.79
        else:q[2]*=1.13
        q[1]*=.83
        if q[0]>.068:q[1]*=1.-.29*ease(.068,.144,q[0])
        blend=ease(.038,-.022,q[0])
        orient=new if not blend else basis(unit(mix(direction,forearm,blend)),thumb)
        idx[i]=part.add(at+orient@q,(.5+q[1]*1.85,.83+q[0]*.53))
    for f in faces:part.face([idx[i] for i in f],palm)

def ledger(part,keeper):
    leather=mat('Cover','8A3525' if keeper else '673B23',.74)
    page=mat('Paper','CFB482',.86)
    line=mat('Spine','3B261D',.51)
    bright=mat('Foil','D1AA66',.43,.24)
    width=.192 if keeper else .2
    height=.204 if keeper else .246
    origin=v(-.038,.922 if keeper else 1.086,.245 if keeper else .198)
    def paper(x,y,z):
        return origin+v(x+.105*y,y-.105*x,z-.193*y)
    def block(w,h,depth,mid,finish):
        points=[part.add(paper(x*w,y*h,mid+z*depth),(x+.5,.5-y)) for x,y,z in
            [(-.5,-.5,.5),(.5,-.5,.5),(.5,.5,.5),(-.5,.5,.5),
             (-.5,-.5,-.5),(.5,-.5,-.5),(.5,.5,-.5),(-.5,.5,-.5)]]
        for face in [(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)]:
            part.face([points[j] for j in face],finish)
    block(width-.007,height-.007,.023,0,page)
    for dz in [-.014,.014]:block(width,height,.004,dz,leather)
    part.tube([paper(-width*.5,-height*.5,0),paper(-width*.5,height*.5,0)],.016,leather,16,up=X,flat=.45)
    for t in [-.41,-.345,.34,.405]:
        part.tube([paper(-width*.5,t*height,-.016),paper(-width*.535,t*height,0),paper(-width*.5,t*height,.016)],.0011,bright)
    for frac in [.444,.460]:
        part.tube([paper(width*x*frac,height*y*frac,.0166) for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]],.00077,bright,4,closed=True)
    for y in [.04,.057,.079]:
        part.tube([paper(-.042,y,.0165),paper(.042,y,.0165)],.00074,bright,5)
    if keeper:
        part.tube([paper(.064,-height*.5,.017),paper(.064,height*.5,.017)],.005,line,7,up=Z,flat=.3)

def arms(p,wu,part,suit):
    skin=mat('Fingers','B07953',.70)
    for side in [-1.,1.]:
        active=side<0
        shoulder=v((.174 if wu else .193)*side,1.235 if wu else 1.330,.028 if wu else .001)
        elbow=v(side*(.226 if wu else .240),(.979 if active else 1.0) if wu else (1.076 if active else 1.083),.065 if wu else .018)
        if active:
            wrist=v(-.157,.844 if wu else .997,.294 if wu else .247)
            direction=unit(v(.90,.46,.04));thumb=v(-.42,.96,-.1)
        else:
            wrist=v(.248 if wu else .254,.787 if wu else .86,.174 if wu else .119)
            direction=unit(v(-.055,-.99,.19));thumb=v(-.13,.06,.91)
        forearm=unit(wrist-elbow)
        # Separate upper and lower cuffs interrupt the worn cloth folds at the wrist.
        top=shoulder+v(-.051*side,.057 if wu else .054,-.009)
        points=[top,shoulder+v(-.011*side,.017,0),mix(shoulder,elbow,.26),mix(shoulder,elbow,.55),
                mix(shoulder,elbow,.89),elbow,mix(elbow,wrist,.18)]
        radii=[.024,.063,.077,.075,.067,.069,.068]
        if wu:
            points.extend([mix(elbow,wrist,.27),mix(elbow,wrist,.33)])
            radii.extend([.072,.063])
        else:
            points.extend([mix(elbow,wrist,.52),mix(elbow,wrist,.73),mix(elbow,wrist,.86),mix(elbow,wrist,.93)])
            radii.extend([.069,.064,.061,.049])
        samples=np.array(catmull([(*q,r) for q,r in zip(points,radii)],5))
        sweep(part,samples[:,:3],samples[:,3],suit.fabric,1.)
        if wu:
            bridge=[mix(elbow,wrist,t) for t in [.29,.4,.62,.84,.94,1.]]
            sweep(part,bridge,[.048,.050,.041,.033,.027,.024],skin,0.)
        left,right=(.15,.35) if wu else (.775,.958)
        cuff=catmull([(*mix(elbow,wrist,t),(.068 if r==0 else .074) if wu else (.058 if r==0 else .064)) for t,r in
                   [(left,0),(left+.012,1),(right-.014,1),(right,0)]],3)
        sweep(part,np.array(cuff)[:,:3],np.array(cuff)[:,3],suit.fabric,.46)
        for f in [left+.019,right-.018]:
            q=mix(elbow,wrist,f)
            sweep(part,[q-.0012*forearm,q+.0012*forearm],[.075 if wu else .065]*2,suit.strip)
        if not wu:
            q=mix(elbow,wrist,.969)
            sweep(part,[q-.005*forearm,q+.008*forearm],[.052,.047],mat('Linen','DAC79E'))
        hand(part,p,side,wrist,direction,thumb,forearm)
    ledger(part,wu)

def trousers(keeper):
    root=empty('LowerBody',v(0,0,0))
    leg=Part('Trousers',v(0,0,0),root)
    shoes=Part('Shoes',v(0,0,0),root)
    fabric=mat('TrouserWeave','2A2D31')
    leather=mat('ShoeLeather','322820',.36)
    sole=mat('Rubber','211C1C',.8)
    lace=mat('ShoeLace','594432',.7)
    for s in [-1.,1.]:
        d=.84 if keeper else .925
        def shape(t):
            incline=ease(.49,.83,t)
            return v(s*(.126-.052*t),mix(.079,d,t),s*.040*(1-incline)+(.026 if keeper else 0)*incline+.029*exp(-((t-.48)/.15)**2))
        def legpos(u,t):
            a=TAU*u
            radius=np.interp(t,[0,.022,.06,.18,.41,.54,.69,.87,1],[.069,.079,.082,.077,.073,.083,.092,.095,.078])
            fold=.044*sin(9*a+t*3)+.03*cos(6*a-t*7)
            fold+=.077*sin(100*t+2*cos(a*2))*(exp(-((t-.095)/.095)**2)+exp(-((t-.48)/.08)**2))
            r=radius*(1+fold)
            return shape(t)+v(r*sin(a),0,r*(1.+.17*t)*cos(a))
        leg.surface(32,53,legpos,fabric)
        for t in [0.,.012]:
            leg.tube([legpos(u,t) for u in np.linspace(0,1,33)],.0017,sole)
        foot=shape(0);foot[1]=0
        def boot(u,t):
            a=TAU*u
            radius=np.interp(t,[0,.04,.25,.38,.62,.79,1],[.070,.076,.076,.073,.068,.064,.063])
            q=np.interp(t,[0,.04,.31,.49,.66,.77,1],[.140,.145,.143,.139,.110,.080,.066])
            return foot+v(radius*sin(a)+s*.007*cos(a),t*.132,q-.074+q*cos(a))
        shoes.surface(32,23,boot,leather)
        shoes.surface(32,4,lambda u,t:boot(u,t*.235)+v(.003*sin(u*TAU),0,.003*cos(u*TAU)),sole)
        for j in range(4):
            front=foot+v(0,.075+j*.009,.146-j*.018)
            shoes.tube(curve([front+v(-.043,-.009,0),front+v(0,.009,.005),front+v(.043,-.012,0)],9),.0019,lace)
    def seat(u,t):
        a=TAU*u
        height=.692 if keeper else .78
        k=.82+.18*sin(t*pi)
        return v(.176*sin(a)*k,height+.135*t,.114*cos(a)*k+(.028 if keeper else -.002))
    leg.surface(42,10,seat,fabric)
    leg.finish()
    shoes.finish()

def clothes(points,wu):
    from tailor import Coat
    trousers(wu)
    pivot=v(0,.802 if wu else .924,0)
    parent=empty('Breath',pivot)
    suit=Coat(wu,parent,pivot)
    suit.sew()
    sleeves=Part('Arms',pivot,parent)
    arms(points,wu,sleeves,suit)
    sleeves.finish()
