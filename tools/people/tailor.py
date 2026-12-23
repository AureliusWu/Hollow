"""Original, fully clothed meshes. Layers share a fitted core and seams follow the folds."""
from geometry import *
from anatomy import base,weight,joint

def garment(keeper):
    return mat('CottonGreen','304939') if keeper else mat('TwillBlue','334857')

def band(part,start,end,material,depth=.0015,stitches=None,k=22):
    def f(u,t):
        return mix(start(t),end(t),u)+Z*(depth*sin(pi*u))
    part.surface(6,k,f,material)
    if stitches:
        for u in (.12,.88):
            part.tube([f(u,t)+Z*.0005 for t in np.linspace(0.,1.,k+1)],.00064,stitches,4)
    return f

def piping(part,line,radius,material):
    part.tube([line(t) for t in np.linspace(0,1,28)],radius,material,6)

def button(part,center,size,brass):
    black=mat('Bakelite','302D27',.32)
    part.ellipsoid(center,v(size,size,.003),black,n=16,m=7)
    part.tube([center+v(size*.81*sin(a),size*.81*cos(a),.0019) for a in np.linspace(0,TAU,19)],.00093,brass,5)
    part.tube([center+v(-.002,-.002,.003),center+v(.002,.002,.003)],.00084,brass,5)

class Coat:
    def __init__(self,wu,parent,pivot):
        self.d=.092 if wu else 0.
        self.wu=wu
        self.waist=.850-self.d
        self.bottom=.785-self.d
        self.peak=1.448-self.d
        self.fabric=garment(wu)
        self.strip=mat('WornGreen','596147') if wu else mat('WornBlue','455563')
        self.thread=mat('Topstitch','776046' if not wu else '645837')
        self.tunic=Part('Tunic',pivot,parent)
        self.raised=Part('Stitching',pivot,parent)
        self.canvas=mat('Canvas','D8C497')
        self.ochre=mat('Ochre','A56730',.67)
        shape=[
            (.782,.190,.128,0),(.795,.201,.140,.001),(.823,.206,.147,-.001),(.850,.205,.149,-.001),
            (.90,.194,.142,-.004),(.975,.183,.128,.002),(1.04,.179,.123,.006),(1.09,.183,.128,.006),
            (1.15,.188,.126,.010),(1.21,.192,.125,.009),(1.28,.201,.121,.006),(1.33,.206,.120,.004),
            (1.365,.218,.108,.000),(1.398,.189,.101,-.003),(1.42,.153,.096,.003),
            (1.439,.105,.085,.007),(1.448,.075,.071,.014)]
        self.table=np.array(catmull(shape,5)).T
    def dims(self,y):
        t=y+self.d
        rx,rz,z0=[float(np.interp(t,self.table[0],row)) for row in self.table[1:]]
        if self.wu:
            z0+=.030
            rx=rx*(.892+.06*ease(1.28,1.19,t))+.014*ease(1.34,1.19,t)
            rz+=.02*ease(1.43,1.27,t)+.017*exp(-((t-1.212)/.073)**2)
        return rx,rz,z0
    def sample(self,a,y):
        rx,rz,z0=self.dims(y)
        s=sin(a);c=cos(a)
        t=(y-self.bottom)/(self.peak-self.bottom)
        wav=.0033*sin(12*a+3.0*t+.7*sin(17*a+6*t))+.0023*sin(21*a+2.5*sin(14*t))
        wav+=.003*sin(23*t+a*7)+.0017*cos(38*t+12*a)
        wav+=.007*sin(64*t+sin(3*a)*4)*exp(-((t-.29)/.095)**2)
        wav+=.008*sin(49*t+sin(2*a)*6)*exp(-((t-.12)/.092)**2)
        wav*=ease(.01,.08,t)*ease(1.,.78,t)*(.42+.58*abs(s))
        dz=wav+.006*exp(-(.24-abs(s))**2/.015)*ease(.74,.42,t)
        return v(s*(rx+wav),y,z0+math.copysign(abs(c)**.74,c)*(rz+dz))
    def front(self,x,y,slack=.0):
        a=math.asin(max(-.994,min(.994,x/self.dims(y)[0])))
        sample=self.sample(a,y)
        return v(x,y,sample[2]+slack)
    def patch(self,pt,width,height,target,thread=True):
        def pos(u,t):
            x,y=pt(u,t)
            return self.front(x,y,.005+.003*sin(u*pi)+.003*t*t)
        self.raised.surface(width,height,pos,target)
        if thread:
            for edge in [lambda f:pos(.02,f),lambda f:pos(.98,f),lambda f:pos(f,.018),lambda f:pos(f,.974)]:
                piping(self.raised,edge,.0009,self.thread)
        return pos
    def sew(self):
        p=self.raised
        f=self.front
        def body(u,t):
            a=TAU*(u-.5)
            y=mix(self.bottom+.006*cos(a*3),self.peak-.026*max(0,cos(a)),t)
            return self.sample(a,y)
        self.tunic.surface(72,53,body,self.fabric)
        for t in (0.,.018,.80):
            edge=[body(u,t)+v(0,.001,0) for u in np.linspace(0.,1.,120)]
            p.tube(edge,.0026 if t==0 else .00086,self.strip,5)
        for s in [-1,1]:
            for a in [1.345,2.21]:
                piping(p,lambda t:self.sample(s*a,mix(self.bottom+.008,self.peak-.044,t)),.00140,self.strip)
        neck_y=1.442-self.d
        # Roll the back of the collar above the shoulder.
        def back(u,t):
            a=mix(.58,TAU-.58,u)
            r=(.088-.022*t) if self.wu else (.096-.022*t)
            rise=.032 if self.wu else .05
            return v(sin(a)*r,neck_y-.028+t*rise-.014*cos(a),(.049 if self.wu else .016)+cos(a)*r*.93)
        p.surface(45,8,back,self.fabric)
        # Join the upper shoulder and neck roll with a lining. The head pivots
        # above it. Keep the entire back edge closed when viewed from above.
        def lining(u,t):
            a=mix(.58,TAU-.58,u)
            outer=body(.5+(a if a<pi else a-TAU)/TAU,.997)
            inn=v(.043*sin(a),neck_y-.023,(.052 if self.wu else .018)+.044*cos(a))
            return mix(outer,inn,t)
        p.surface(48,4,lining,self.fabric)
        def insert(u,t):
            a=mix(-.84,.84,u)
            y=self.peak-.032-.006*sin(u*pi)
            high=self.sample(a,y)+Z*.003
            low=v(.039*sin(a),neck_y-.035,(.060 if self.wu else .026)+.034*cos(a))
            return mix(low,high,t)
        p.surface(16,5,insert,self.fabric)
        for end in [0.,1.]:
            piping(p,lambda t:back(end,t),.00165,self.strip)
        piping(p,lambda u:back(u,1.),.0021,self.strip)
        # Button placket with double seam.
        top=1.266-self.d
        def placket(x,t):
            return f(x+.005*sin(t*7.),mix(self.bottom+.005,top+.022,t),.005)
        band(p,lambda t:placket(-.017,t),lambda t:placket(.012,t),self.fabric,.003,self.strip,k=37)
        for j in range(1 if self.wu else 0,5):
            y=top-.101*j
            button(p,f(.001+.004*sin(y*5.4),y,.012),.0108,self.thread)
        linen=mat('Linen','DAC79E') if not self.wu else self.fabric
        # The cream undershirt shows through the open V.
        def facing(u,t):
            x=(u-.5)*(.016+.104*t)
            y=mix(1.266,1.437-.016*sin(pi*u),t)-self.d
            return f(x,y,.013+.00125*cos(u*24+t*5))
        if self.wu:
            # A knit vest under the blouse. Follow the front width
            # of the raised collar and tucking into the neck at the top.
            def throat(u,t):
                x=(u-.5)*(.014+.107*t)
                y=mix(1.208,1.338-.019*sin(pi*u),t)
                high=v(.94*x,1.343-.017*sin(pi*u),.058+.048*math.sqrt(1.-(.89*x/.062)**2))
                edge=f(x,y,.014)
                return mix(edge,high,ease(.89,1.,t))
            p.surface(23,28,throat,mat('Knit','51645A',.85))
            piping(p,lambda u:throat(u,.958)+.001*Z,.0026,self.strip)
            piping(p,lambda u:throat(u,.923)+.001*Z,.00124,self.thread)
            for s in [-1.,1.]:
                def fold_edge(t):
                    q=throat(.025 if s<0 else .975,t)
                    return q+Z*.0028-X*s*.0012
                def hem(t):
                    return f(s*mix(.011,.066,t),mix(1.19,1.337,t),.019)
                band(p,fold_edge,hem,self.fabric,.0041,self.strip)
                piping(p,fold_edge,.00192,self.strip)
            button(p,f(.009,1.201,.022),.0069,self.thread)
        else:
            # Fold the shirt in around the moving neck. The top of the bib
            # is forward of the throat, so connect it to a curved inner band.
            def roll(u,t):
                a=(u-.5)*2.55
                inside=v(.050*sin(a),1.440-.012*cos(a),.018+.040*cos(a))
                return mix(facing(u,1.),inside,t)+Y*(.00185*sin(pi*t))-X*(.008*sin(a)*sin(pi*t))
            p.surface(24,22,facing,linen)
            p.surface(24,9,roll,linen)
            piping(p,lambda u:roll(u,.34),.00089,self.thread)
        if not self.wu:
            band(p,lambda t:facing(.475,t)+.002*Z,lambda t:facing(.56,t)+.002*Z,linen)
            for s in [-1.,1.]:
                def tip(u,t):
                    low=f(.046*s,1.362,.030)
                    top_left=f(s*.004,1.420,.025)
                    top_right=f(s*.055,1.436,.019)
                    return mix(low,mix(top_left,top_right,u),t)+Z*.002*sin(u*pi)
                p.surface(7,8,tip,linen)
                piping(p,lambda t:tip(0,t),.001,self.thread)
            for i in [0,1]:
                button(p,facing(.5,.38+i*.35)+Z*.002,.0055,self.thread)
        for side in [-1.,1.]:
            def fold(t):
                if self.wu:
                    return f(side*mix(.004,.071,t),mix(1.19,1.331,t),.016)
                return f(side*mix(.002,.066,t),mix(1.263,1.421,t)-self.d,.018)
            def point(t):
                return f(side*(.009+.105*sin(pi*.605*t)),mix(1.266,1.355,t)-self.d,.014+.018*sin(pi*t))
            band(p,fold,point,self.fabric,.005,self.strip,23)
            piping(p,fold,.0021,self.thread if not self.wu else self.strip)
            def lapel(u,t):
                if self.wu:
                    top_edge=f(side*mix(.046,.089,u),mix(1.35,1.323,u),.017)
                    tip=f(side*mix(.065,.123,u),mix(1.279,1.246,u),.032-.011*u)
                else:
                    top_edge=f(side*mix(.055,.094,u),mix(1.438,1.410,u)-self.d,.013)
                    tip=f(side*mix(.045,.137,u),mix(1.360,1.330,u)-self.d,.039-.016*u)
                return mix(tip,top_edge,t)+Z*(sin(pi*t)*.014+.002*cos(u*pi))
            p.surface(11,10,lapel,self.fabric)
            piping(p,lambda u:lapel(u,0.),.0024,self.strip)
            piping(p,lambda t:lapel(0.,t),.00165,self.strip)
            piping(p,lambda u:lapel(u,.056),.00080,self.thread)
        if self.wu:self.apron()
        else:self.pockets()
        self.tunic.finish()
        self.raised.finish()
    def pockets(self):
        p=self.raised
        def breast(u,t):
            return .041+u*.110,1.11+.022*abs(u-.5)+.122*t+.0022*sin(u*6.+1.)
        self.patch(breast,17,17,self.fabric)
        flap=self.patch(lambda u,t:(.038+u*.117,1.224+.021*t+.003*sin(u*4)),18,7,self.strip)
        # Brass clip and black lacquer fountain pen.
        steel=mat('PenBrass','C69459',.28,.75)
        nib=mat('Pen','1C2321',.35,.35)
        basept=flap(.73,1.)+v(0,0,.004)
        end=basept+v(.004,.043,-.001)
        p.tube([basept,end],.0068,nib,14)
        p.ellipsoid(end,v(.0067,.004,.0067),steel,n=14,m=6)
        p.tube([end-.005*Y,end-.009*Y],.0071,steel,14)
        p.tube([end-.004*Y+.006*Z,basept+v(-.001,-.018,.004)],.0018,steel,8)
        for side in [-1.,1.]:
            bag=lambda u,t: (.108*side+(u-.5)*.134,.87+t*.127+u*side*.018)
            self.patch(bag,18,18,self.fabric)
            self.patch(lambda u,t:(.108*side+(u-.5)*.137,.975+t*.034+u*side*.018),18,8,self.strip)
    def apron(self):
        p=self.raised;can=self.canvas
        def apron(u,t):
            y=mix(.556,1.116,t)-.014*sin(u*pi)*t**5
            x=(u-.5)*mix(.443,.293,ease(.44,1.,t))
            if y>.73:
                loc=self.front(x,y,.017)
            else:
                loc=v(x,y,.208-.075*abs(2*u-1)**2)
            loc[2]+=.007*sin(26*u+2*t)+.003*cos(43*u-4*t)
            return loc
        p.surface(45,42,apron,can)
        for side in [-1.,1.]:
            def strap(u,t):
                x=side*(.122+.009*sin(t*pi)-.008*ease(.76,1.,t))+(u-.5)*.026
                y=1.088+t*.225
                return self.front(x,y,.031-.024*ease(.558,.762,t))
            p.surface(9,19,strap,can)
            piping(p,lambda t:strap(0,t),.0016,self.ochre)
            piping(p,lambda t:strap(1,t),.0016,self.ochre)
            piping(p,lambda u:strap(u,.009)+Z*.001,.0013,self.ochre)
            button(p,strap(.50,.060)+Z*.002,.006,self.thread)
            # Sample the same surface as the blouse. Straight lines between
            # clavicle and waist cut through the back at the shoulder blades.
            def rear(u,t):
                x=side*mix(.115,-.116,t)+(u-.5)*.03
                y=mix(1.284,.887,t)+(u-.5)*side*.015
                angle=pi-math.asin(x/self.dims(y)[0])
                pad=.010 if side>0 else .006
                return self.sample(angle,y)-Z*(pad+.0015*sin(pi*u))
            def shoulder(u,t):
                start=strap(u,1.)
                stop=rear(u,0.)
                # Solve for the shoulder ridge at each width of the tape.
                # The inner and outer edges pass over different heights.
                x=mix(start[0],stop[0],t)
                lo,hi=1.31,self.peak
                for _ in range(14):
                    mid=(lo+hi)*.5
                    if self.dims(mid)[0]>abs(x):lo=mid
                    else:hi=mid
                front=t<.41
                q=(.41-t)/.41 if front else (t-.41)/.59
                y=mix(lo,start[1] if front else stop[1],q**2.29)
                angle=math.asin(max(-1.,min(1.,x/self.dims(y)[0])))
                origin=self.sample(angle if front else pi-angle,y)
                depth=.007 if front else ((.010 if side>0 else .006)+.0015*sin(pi*u))
                return origin+v(0,.004*(1.-q**2),depth*min(q*2.5,1.)*(1. if front else -1.))
            for piece,count in [(shoulder,23),(rear,37)]:
                p.surface(6,count,piece,can)
                for i in [0.,1.]:
                    piping(p,lambda t:piece(i,t),.0014,self.ochre)
            def tie(u,t):
                angle=side*mix(.84,pi,t)
                y=.878+.035*(u-.5)+.015*sin(2.1*pi*t)*side
                point=self.sample(angle,y)
                return point+.018*v(sin(angle),0,cos(angle))
            p.surface(5,48,tie,can)
            for i in [0.,1.]:
                piping(p,lambda t:tie(i,t),.0018,self.ochre)
            for s in [-1,1]:
                piping(p,lambda t:rear(t,.938+.055*(t if s<0 else 1.-t))-Z*.001,.00075,self.ochre)
            piping(p,lambda t:apron(0 if side<0 else 1,t),.0028,self.ochre)
        for t in [.004,.987,.998,.49]:
            piping(p,lambda u:apron(u,t),.003,self.ochre)
        def pouch(u,t):
            return apron(.245+u*.54,.23+t*.204)+Z*(.008+.003*sin(4*u))
        p.surface(21,10,pouch,can)
        piping(p,lambda u:pouch(u,1.),.004,self.ochre)
        piping(p,lambda t:pouch(.42,t),.0011,self.thread)
        for s in [0.,1.]:
            piping(p,lambda t:pouch(s,t),.0014,self.thread)
        # An apron knot and trailing tapes, touching the fitted waist binding.
        knot=self.sample(pi,.878)-Z*.026
        p.ellipsoid(knot,v(.023,.022,.020),can,n=18,m=11)
        for s in [-1,1]:
            p.tube(curve([knot,knot+v(.125*s,.039,-.045),knot+v(.115*s,-.045,-.038),knot-Y*.006]),.017,can,8,up=Z,flat=.24)
            p.tube(curve([knot,knot+v(.055*s,-.045,-.057),knot+v(.046*s,-.165,-.055),knot+v(.064*s,-.214,-.053)]),.013,can,10,up=Z,flat=.29)
