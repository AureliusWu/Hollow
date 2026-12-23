"""Tailored sleeves, individually posed hands, binding, trousers and shoes."""
from geometry import *
from anatomy import base,joint,weight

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

def v_offsets(t):
    return np.array([-.006,-.019,.000,.014,.017])*t

def hand(part,p,sign,at,direction,thumb,forearm,arm,rolled):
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
    # Continue the open wrist loops all the way up the exposed forearm.
    # The only cut, inside the sleeve, stays covered in both animation keys.
    ulna=(get('elbow')-old)@frame
    cut=ulna[0]*(.870 if rolled else .32)
    pick=set(np.nonzero((p[:13380,0]*sign>.20)&(local[:13380,0]>cut)&(np.linalg.norm(local[:13380,1:],axis=1)<.097))[0])
    faces=[f for g,f in base()[1] if g=='body' and all(k in pick for k in f)]
    idx={}
    nails=set()
    nail=mat('Keratin','AF7557',.64)
    # Use each phalanx's own span; narrowing the spaces between digits by
    # simply scaling the whole hand would also make the fingers too thin.
    suffix='.R' if sign<0 else '.L'
    influence=np.stack([sum(weight('finger%d-%d'%(n,bone)+suffix) for bone in range(1,4))
                        for n in range(1,6)])
    skeleton=[(np.stack([get('finger-%d-%d'%(n,b)) for b in range(1,5)])-old)@frame
              for n in range(1,6)]
    for i in sorted(set(k for f in faces for k in f)):
        q=local[i].copy()
        # Preserve the finger widths. Bring their axes together after the
        # knuckles and flatten the bend where the fingertips meet the ledger.
        across=q[1]
        depth=q[2]
        finger=np.argmax(influence[:,i])
        amount=min(1.,influence[:,i].sum())
        a=skeleton[finger]
        progress=q[0]/a[-1,0]
        center=float(np.interp(q[0],a[:,0],a[:,2]))
        relief=(depth-center)*(-sign)
        if finger>0 and progress>.928 and relief>.0028 and amount>.72:
            nails.add(i)
        t=ease(.072,.151,q[0])
        if sign<0:
            q[1]=across*1.025+influence[:,i]@v_offsets(t)
            q[2]=depth*1.05+.022*ease(.073,.171,q[0])+.028*ease(.03,.064,across)
            q[0]*=.949
        else:
            q[1]=across*.953-.005*math.tanh(across*40)*t
            q[2]=depth*1.04+.010*ease(.088,.15,q[0])
        q[1]*=1.+.09*ease(.088,.015,q[0])
        blend=ease(.038,-.022,q[0])
        orient=new if not blend else basis(unit(mix(direction,forearm,blend)),thumb)
        loc=at+orient@q
        if local[i,0]<0.:
            t=local[i,0]/ulna[0]
            along=1.-t
            tangent=arm(along+.002)-arm(along-.002)
            radius=(local[i,1:]-t*ulna[1:])*(1.057+.052*ease(.21,.64,t))
            skin=arm(along)+basis(tangent,thumb)@v(0.,*radius)
            loc=mix(loc,skin,ease(0.,.121,t))
        if sign<0:
            # Let the curved tips meet the sloped plane of the ledger. Preserve
            # the relief of the knuckles instead of flattening them onto it.
            dy=loc[1]-(.922 if at[1]<.9 else 1.086)+.105*(loc[0]+.038)
            surface=(.245 if at[1]<.9 else .198)-.193*dy/1.011+.016
            rise=.006+.0029*(1.-ease(.70,.92,progress))
            if finger==0:rise+=.0012
            loc[2]=mix(loc[2],surface+rise+relief,amount*ease(.13,.67,progress))
        # UV 0 follows the undeformed hand. In UV 1 store joint phase and the
        # back of the hand, so skin folds follow each finger through both poses.
        # Value 1.0 is reserved for the uninterrupted skin above the wrist.
        phase=float(np.interp(local[i,0],a[:,0],[.24,.48,.72,.938]))
        phase=mix(.045,phase,ease(.025,.077,local[i,0])*ease(.12,.84,amount))
        back=ease(-.008,.009,relief)
        # Rounded nail beds. Distance in each local phalanx gives a stable
        # edge instead of tracing the triangular boundary of the material.
        if phase>.63:
            midline=float(np.interp(local[i,0],a[:,0],a[:,1]))
            d=(local[i,1]-midline-.00065)/(.0042 if finger==4 else .00495)
            bed=max(.0,.982-.447*d*d)*ease(.0016,.00335,relief) if finger else .23
            back=mix(back,bed,ease(.63,.778,phase))
        idx[i]=part.add(loc,(.5+local[i,1]*5.25,.914-local[i,0]*4.56),(phase,back))
    for f in faces:
        part.face([idx[i] for i in f],nail if sum(k in nails for k in f)>=3 else palm)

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
    for y in [.030,.034]:
        part.tube([paper(-.042,y,.0165),paper(.042,y,.0165)],.00074,bright,5)
    if keeper:
        part.tube([paper(.064,-height*.5,.017),paper(.064,height*.5,.017)],.005,line,7,up=Z,flat=.3)

def articulation(points,start,hand_at,stop,elbow,wrist,active):
    # Two corrective poses share the sleeve with the hand and any held prop.
    # Rotate the rigid forearm around the sampled elbow, then feather its seam.
    ax=-.177 if active else -.869
    ay=.041 if active else -.238
    rx=np.array([[1,0,0],[0,cos(ax),-sin(ax)],[0,sin(ax),cos(ax)]])
    ry=np.array([[cos(ay),0,sin(ay)],[0,1,0],[-sin(ay),0,cos(ay)]])
    axis=unit(wrist-elbow)
    q=np.array(points[start:stop])-elbow
    diff=q@(ry@rx).T-q
    t=np.clip(((q@axis)+.022)/.114,0,1)
    t=t*t*(3.-2.*t)
    # The top sleeve belongs to the shoulder even if the arm is tightly folded.
    t*=1.-np.clip((q[:,1]-.044)/.068,0,1)
    t[hand_at-start:]=1.
    return diff*t[:,None]

def arms(p,wu,part,suit):
    ranges=[]
    for side in [-1.,1.]:
        start=len(part.xyz)
        active=side<0
        shoulder=v((.174 if wu else .193)*side,1.235 if wu else 1.330,.028 if wu else .001)
        elbow=v(side*(.226 if wu else .240),(.979 if active else 1.0) if wu else (1.076 if active else 1.083),.065 if wu else .018)
        if active:
            wrist=v(-.141,.855 if wu else 1.015,.297 if wu else .253)
            direction=unit(v(.93,.40,-.081));thumb=v(-.42,.96,-.1)
        else:
            wrist=v(.248 if wu else .254,.787 if wu else .86,.174 if wu else .119)
            direction=unit(v(-.082,-.954,.31));thumb=v(-.13,.06,.91)
        forearm=unit(wrist-elbow)
        # The wrist starts to turn towards the book a little before the palm.
        # Sweep the cuff on that same curve and leave a short exposed wrist.
        axis=unit(mix(forearm,direction,.44 if active else .21))
        def arm(t):
            turn=(forearm-axis)*np.linalg.norm(wrist-elbow)
            return mix(elbow,wrist,t)+turn*(1.-t)*ease(.37,.917,t)
        # Separate upper and lower cuffs interrupt the worn cloth folds at the wrist.
        top=shoulder+v(-.051*side,.057 if wu else .054,-.009)
        points=[top,shoulder+v(-.011*side,.017,0),mix(shoulder,elbow,.26),mix(shoulder,elbow,.55),
                mix(shoulder,elbow,.89),elbow,mix(elbow,wrist,.18)]
        radii=[.024,.063,.077,.075,.067,.069,.068]
        if wu:
            points.extend([mix(elbow,wrist,.27),mix(elbow,wrist,.33)])
            radii.extend([.072,.063])
        else:
            points.extend([arm(t) for t in [.52,.685,.774,.811,.843]])
            radii.extend([.063,.058,.052,.048,.041])
        samples=np.array(catmull([(*q,r) for q,r in zip(points,radii)],5))
        sweep(part,samples[:,:3],samples[:,3],suit.fabric,1.)
        left,right=(.15,.35) if wu else (.679,.853)
        sizes=(.068,.074,.074,.068) if wu else (.056,.061,.053,.047)
        cuff=catmull([(*arm(t),r) for t,r in zip([left,left+.012,right-.014,right],sizes)],4)
        sweep(part,np.array(cuff)[:,:3],np.array(cuff)[:,3],suit.fabric,.35,32)
        for t,r in zip([left+.019,right-.018],sizes[1:3]):
            sweep(part,[arm(t-.004),arm(t+.004)],[r+.0012]*2,suit.strip,0.,32)
        if not wu:
            linen=mat('Linen','DAC79E')
            hem=[arm(t) for t in [.813,.855,.88,.905,.916,.923,.926]]
            sweep(part,hem,[.040,.043,.042,.040,.038,.032,.020],linen,.23,32)
            sweep(part,[arm(.891),arm(.899)],[.0418,.0413],suit.thread,0.,32)
            # Cufflinks sit on the side of the sleeve, outside the palm.
            base=arm(.788)
            outward=unit(-X if active else X+Z*.7)
            outward=unit(outward-axis*(axis@outward))
            part.ellipsoid(base+outward*.055,v(.008,.008,.0035),mat('Bakelite','302D27',.32),
                           axis=axes(outward,axis),n=16,m=9)
        hand_at=len(part.xyz)
        hand(part,p,side,wrist,direction,thumb,axis,arm,wu)
        ranges.append((start,hand_at,len(part.xyz),elbow,wrist,active))
    pivot=ranges[0][3]
    binding=empty("Binding",pivot,part.parent,part.pivot)
    book=Part('Volume',pivot,binding)
    ledger(book,wu)
    book.finish()
    shapes={}
    for start,hand_at,stop,elbow,wrist,active in ranges:
        delta=np.zeros((len(part.xyz),3))
        delta[start:stop]=articulation(part.xyz,start,hand_at,stop,elbow,wrist,active)
        shapes["Hold" if active else "Offer"]=delta
    return shapes

def trousers(keeper):
    root=empty('LowerBody',v(0,0,0))
    leg=Part('Trousers',v(0,0,0),root)
    shoes=Part('Shoes',v(0,0,0),root)
    fabric=mat('TrouserWeave','2A2D31')
    leather=mat('ShoeLeather','322820',.36)
    sole=mat('Rubber','211C1C',.8)
    lace=mat('ShoeLace','695440',.79)
    welt=mat('Welt','513928',.74)
    eyelet=mat('Eyelet','8B7053',.49,.41)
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
            toe=.95-.16*ease(.53,.99,cos(a))
            size=.923 if keeper else 1.
            return foot+v(radius*toe*sin(a)+s*.006*cos(a),t*.132,q-.074+q*cos(a))*v(size,1.,size)
        shoes.surface(36,27,boot,leather)
        shoes.surface(36,5,lambda u,t:boot(u,t*.203)+v(.003*sin(u*TAU),0,.003*cos(u*TAU)),sole)
        for t,radius,thread in [(.218,.0027,welt),(.243,.0016,lace)]:
            shoes.tube([boot(u,t) for u in np.linspace(0.,1.,46)[:-1]],radius,thread,5,closed=True)
        def tab(u,t):
            a=(u-.5)*.148
            return boot(a,.463+.396*t)+v(0,.003,.003)
        shoes.surface(12,12,tab,welt)
        for edge in [0.,1.]:
            shoes.tube([tab(edge,t)+.001*Y for t in np.linspace(0.,1.,17)],.0014,lace,5)
        def hook(side,j):
            return tab(.087 if side==-1 else .913,.118+.19*j)+v(0,.0014,.0014)
        for j in range(5):
            for side in [-1.,1.]:
                rim=hook(side,j)
                shoes.ellipsoid(rim,v(.0045,.003,.0034),eyelet,n=8,m=5)
                if not j:continue
                a=hook(-side,j-1)
                b=rim
                arch=tab(.5,.024+.19*j)+v(0,.012,.015+side*.002)
                shoes.tube(curve([a,arch,b],8),.00196,lace,5)
        seam=[boot(u,.425-.028*cos(u*TAU))+.0012*Z for u in np.linspace(-.174,.174,23)]
        shoes.tube(seam,.0016,welt,5)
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
    keys=arms(points,wu,sleeves,suit)
    sleeves.finish(keys)
