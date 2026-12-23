"""Layered hair built from a closed scalp, ridged tapered locks and fine stray strands."""
from geometry import *
import random

def comb(eye,wu,pivot,parent):
    rng=random.Random(155 if wu else 42)
    section=Part('Locks',pivot,parent)
    deep=mat('HairRoots','261F1C',.62)
    strand=[mat('Hair%02d'%i,c,.52) for i,c in enumerate(['251D19','3B302A','463A32','30261F','554942','5D544D','726561','7A7364','968A75'])]
    center_z=.073 if wu else .036
    rx=.073 if wu else .080
    rz=.092 if wu else .112
    top=.110 if wu else .126
    def line(a):
        degree=abs((a+pi)%TAU-pi)/pi*180
        region=[0,12,28,40,49,58,64,71,76,80,88,96,105,120,148,180]
        offset=[.071,.074,.069,.061,.053,.042,.012,-.015,-.008,.002,.008,.004,-.025,-.065,-.084,-.084] if wu else [.077,.080,.070,.061,.055,.030,.009,-.018,-.003,.011,.016,.011,-.022,-.057,-.065,-.064]
        return np.interp(degree,region,offset)+.0015*sin(17*a)+.003*sin(4*a)
    def skull(a,h,r):
        k=max(0,(h-.025)/(top-.025))
        profile=max(0.0,1.-k*k)**.42
        back=max(0.,-cos(a))
        scale=1.0-.28*ease(-.008,-.080,h)
        hz=eye[1]+h+(r*1.22)*k
        wx=(rx+r+.004*back)*profile*scale
        wz=(rz+r+.002*back)*profile*scale
        return v(wx*sin(a),hz,center_z+wz*cos(a)+.005*max(cos(a),0.)*sin(k*pi))
    def cap(u,t):
        a=u*TAU
        h=mix(line(a)-.002,top,sin(t*pi*.5))
        return skull(a,h,.002)
    section.surface(96,20,cap,deep)
    def lock(path,width,tint,brightness):
        rows=[];count=len(path)
        outside=[]
        for i,pos in enumerate(path):
            t=i/(count-1)
            tangent=unit(path[min(i+1,count-1)]-path[max(i-1,0)])
            norm=unit((pos-v(0,eye[1]+.018,center_z))*v(1.3,1,1))
            lateral=unit(np.cross(tangent,norm))
            norm=unit(np.cross(lateral,tangent))
            w=(.06+.94*sin(pi*(t**.9))**.54)*width
            row=[]
            for u in [-1,-.55,-.1,.31,.67,1]:
                shape=(1.-u*u)*.36+.048*cos(9*u)
                point=pos+lateral*w*u+norm*w*shape
                row.append(section.add(point,(u*.5+.5,t)))
                if u==.31:outside.append(point)
            rows.append(row)
        section.strip(rows,tint)
        if brightness>=3:
            section.tube(outside,.00045 if brightness>3 else .00034,strand[brightness],4,lambda t:.10+.9*sin(pi*t)**.36)
    # A diagonal part and two directional fields rather than a symmetric crown.
    for s,nlocks in [(-1,50),(1,40)]:
        for j in range(nlocks):
            off=j/(nlocks-1)
            begin=(.11 if wu else .42)+s*(off*.80)
            end=s*(.96+off*2.45)
            noise=rng.uniform(-.006,.006)
            width=rng.uniform(.0045,.0090)
            first=min(top-.003,line(begin)+.001+off*.078)
            last=line(end)+rng.uniform(-.009,.005)
            path=[]
            for i in range(23):
                t=i/22.
                a=mix(begin,end,t**(.82 if wu else .89))+.065*sin(t*TAU+off*5)*sin(pi*t)
                h=mix(first,last,t**1.7)+(.018+.049*off+noise)*sin(pi*t)
                h=max(h,line(a)-.007)
                h=min(top-.0002,h)
                path.append(skull(a,h,.001+.008*sin(pi*t)**.58+noise*.47))
            lock(path,width,strand[rng.choice([0,1,1,2,3,3,4,4,5])],rng.choice([1,2,3,4,5,6,7,8]))
    for j in range(61):
        a=-pi+TAU*j/61
        path=[skull(a+.60*(1-t),mix(top-.0005,line(a)+.005+.003*sin(4*a),t),.003+.005*sin(t*pi)) for t in np.linspace(0,1,13)]
        lock(path,.0065,strand[rng.choice([0,1,2,3,4])],rng.choice([1,2,3,5,6]))
    # Thin sweeps low on Chen's temples, distinct in a quarter turn.
    if not wu:
        for s in [-1.,1.]:
            for j in range(14):
                a=s*(1.068+.025*j)
                path=[skull(a+.2*s*t,mix(.054,line(a+.2*s*t)-.011,t),.004+.002*sin(j)+.003*sin(pi*t))
                      for t in np.linspace(0,1,12)]
                lock(path,.0021+.0004*sin(j),strand[rng.choice([5,6,6,7])],rng.choice([1,2,3]))
    # A distinct sweep at the front. Chen has an uneven side part and grey
    # waves above his glasses. Wu's greying fringe is pinned back in two rolls.
    hairline=random.Random(740 if wu else 910)
    for s in [-1.,1.]:
        for j in range(18 if wu else 22):
            off=j/(17. if wu else 21.)
            start=(.105 if wu else .385)+s*off*.264
            end=s*((1.297 if wu else 1.04)+.726*off)
            base_h=line(start)+.018*off
            tip_h=line(end)+hairline.uniform(-.003,.008)
            depth=hairline.uniform(.002,.008)
            lift=hairline.uniform(.003,.007)
            path=[]
            for i in range(25):
                t=i/24.
                a=mix(start,end,t**(.96 if wu else .77))
                wave=sin(2.15*pi*t+.54*off)*sin(pi*t)
                droop=0. if wu or s>0 else -.022*(1.-off)**2*sin(pi*t)
                h=mix(base_h,tip_h,t**1.55)
                h+=(.013+off*.034+lift)*sin(pi*t)+droop+.005*wave
                h=max(h,line(a)-(.002 if wu else .013))
                rise=(.014+depth+.004*sin(3*pi*t+off))*sin(pi*t)**.72
                if wu: rise+=.004*sin(t*pi)
                p=skull(a,min(h,top-.002),.0004+rise)
                path.append(p)
            tone=hairline.choice([2,3,3,4,5,6] if wu else [3,4,5,5,6,6,7])
            lock(path,hairline.uniform(.0036,.0057),strand[tone],hairline.choice([2,2,5,7,8]))
    # Silver flyaways break the silhouette at the temples.
    for s in [-1.,1.]:
        for j in range(35):
            end=s*rng.uniform(.83,2.2)
            begin=end-s*rng.uniform(.35,1.26)
            start_h=line(begin)+rng.uniform(.001,.033)
            final_h=line(end)-rng.uniform(.003,.023)
            span=rng.uniform(.005,.032);lift=rng.uniform(.007,.017)
            path=[]
            for i in range(15):
                t=i/14.
                a=mix(begin,end,t)
                h=mix(start_h,final_h,t**1.6)+span*sin(t*pi)
                path.append(skull(a,min(h,top-.003),.004+lift*sin(t*pi)+.0015*sin(t*10+j)))
            section.tube(path,rng.uniform(.00036,.00051),strand[rng.randrange(1,7)],4,lambda t:.035+.96*sin(pi*t)**.5)
    # Loosen the hair at the ear and nape. Wisps have varying taper,
    # a separate random stream, and roots ending inside the solid cap.
    for s in [-1.,1.]:
        for j in range(13):
            t0=hairline.uniform(1.051,1.57)
            t1=hairline.uniform(1.54,1.96) if wu else hairline.uniform(1.21,1.69)
            length=hairline.uniform(.043,.082) if wu else hairline.uniform(.023,.056)
            width=hairline.uniform(.00039,.00079)
            phase=j*.397
            path=[]
            for t in np.linspace(0.,1.,21):
                a=s*mix(t0,t1,t)
                p=skull(a,mix(.056,.001,t),.002+.012*sin(2.52*t))
                p[1]-=length*t*t
                p[0]+=s*(.006*sin(12.*t+phase)*t+.007*t)
                p[2]-=.021*t
                path.append(p)
            section.tube(path,width,strand[hairline.choice([2,2,3,4,5,6,7])],5,lambda t:.03+.97*sin(pi*t)**.58)
    if wu:
        center=v(0,eye[1]-.021,-.024)
        section.ellipsoid(center,v(.062,.052,.043),deep,n=34,m=18)
        for j in range(30):
            a=TAU*j/30
            path=[center+v(.060*sin(a+1.3*t)*cos(t*2.-.5),.057*cos(a+1.3*t)*cos(t*2.-.5),-.040*sin(t*2.-.5)) for t in np.linspace(0,1,16)]
            lock(path,.010,strand[rng.choice([1,2,3])],rng.choice([2,3,4,5,6]))
    section.finish()
