"""Portrait registration, facial actions, separate eyeballs and metalwork."""
from geometry import *
from anatomy import group,base,weight,joint

def eye_data(p,wu):
    # Use the inner edge loops of the eyelids, not the brow.
    level=(p[0,1]+p[44,1])*.5
    front=p[0,2]+.0002
    return v(.0300 if wu else .0311,level,front)

def portrait(p,wu,pivot,parent):
    face=Part('Visage',pivot,parent)
    skin=mat('PaintedSkin','C18965',.61)
    fwidth,fheight=1122.,1402.
    eye=eye_data(p,wu)
    nose,ala,dry,lip,chin=p[294,1],p[317,1],p[468,1],p[537,1],p[747,1]
    zeye=eye[2]
    levels=[chin-.07,chin-.023,chin,lip-.011,lip,dry+.004,ala,nose,eye[1],eye[1]+.016,p[:13380,1].max()]
    artwork=([1365,1203,1104,966,915,883,809,767,603,529,120] if wu else
             [1395,1231,1114,965,922,893,810,775,579,505,72])
    # Only the bust above the tailoring and collar is passed to the character.
    def head_face(f):
        return all(p[k,1]>pivot[1]-.11 and abs(p[k,0])<.144 for k in f)
    faces=[f for g,f in base()[1] if g=='body' and head_face(f)]
    ids=sorted(set(k for f in faces for k in f))
    idx={key:i for i,key in enumerate(ids)}
    upper=weight("orbicularis03.L")+weight("orbicularis03.R")
    lower=weight("orbicularis04.L")+weight("orbicularis04.R")
    jaw=weight('jaw');under=weight('oris01')
    shifts={k:[] for k in ('Blink','Speak','Doubt')}
    for k in ids:
        x,y,z=p[k]; w=abs(x)
        # Keep the back of the head and the shadowed areas under the jaw on the
        # neck/top of cheek field. This avoids projecting a second mouth at the nape.
        py=float(np.interp(y,levels,artwork))
        cx=579 if wu else 574
        scale=(4440 if wu else 4700)
        scale*=1.0+(.115 if wu else .075)*ease(eye[1]-.036,lip,y)*ease(.068,.024,w)
        px=cx+scale*x
        eye_mask=ease(.020,.013,abs(w-eye[0]))*ease(.018,.010,abs(y-eye[1]))
        # Avoid printing irises on the moving eyelids.
        halfy=603 if wu else 578
        if eye_mask>0:
            if upper[k]>lower[k] or (upper[k]==lower[k] and y>=eye[1]):
                py=mix(py,min(halfy-24-max(0.,y-eye[1]-.004)*2530,py),eye_mask)
            else:
                py=mix(py,max(halfy+25+max(0.,eye[1]-.003-y)*2080,py),eye_mask)
        tint=ease(zeye-.070,zeye-.026,z)
        # Ear fold, temples and neck use a continuous skin field in the shader.
        tint*=ease(chin-.012,chin+.008,y)
        tint*=ease(.079,.063,w)
        tint*=ease(.046,.017,max(0,w-.03)+.3*max(0,zeye-z))*.57+.43
        tint*=ease(.014,.044,z)
        # An ambient occlusion term for the inside of the mouth and nose.
        # The lip line recedes towards the cheeks. Depth measured from a
        # flat plane darkens both mouth corners, especially on the round face.
        depth=(p[474,2]-z)-(13.6 if wu else 10.4)*w*w
        occlude=ease(.0006,.0063,depth)*ease(.025,.016,w)*ease(.009,.003,abs(y-lip))
        nostril=ease(.019,.011,w)*ease(.009,.004,abs(y-ala))*ease(.011,.000,abs(z-p[312,2]))
        shadow=(1.-.84*occlude)*(1.-.20*nostril)
        vertex=p[k].copy()
        # Keep the back of the shoulder under the garment during head turns.
        # Limit the horizontal neck section before it reaches the neckband.
        neck=1.-ease(pivot[1]-.009,pivot[1]+.009,y)
        center=pivot[2]-.008
        if neck>0.:
            radius=sqrt((x/.056)**2+((z-center)/.055)**2)
            shrink=1. if radius<=.84 else (.84+.22*math.tanh((radius-.84)/.22))/radius
            vertex[0]=mix(x,x*shrink,neck)
            vertex[2]=mix(z,center+(z-center)*shrink,neck)
        vertex[1]+=lower[k]*(.00029 if wu else .00051)+upper[k]*(.00022 if wu else -.00021)
        face.add(vertex,(max(0,min(1,px/fwidth)),max(0,min(1,py/fheight))),(tint,shadow))
        top=upper[k]; low=lower[k]
        squeeze=ease(.017,.007,abs(w-eye[0]))
        blink=(top*(-.0085 if wu else -.0081)+low*(.00265 if wu else .0025))*(.25+.75*squeeze)
        lid=v(0.,blink,(top*.0005+low*.0017)*squeeze)
        chin_w=min(1.,jaw[k]+under[k]+.65*ease(lip+.0005,lip-.002,y)*ease(.024,.002,w)*ease(.033,.006,abs(y-lip)))
        talk=v(0,-.0060*chin_w,-.0023*chin_w)
        question=exp(-((w-.025)/.023)**2-((y-eye[1]-.021)/.012)**2)*ease(zeye-.043,zeye-.012,z)
        shifts['Blink'].append(lid)
        shifts['Speak'].append(talk)
        shifts['Doubt'].append(v(-x*.029, .0035 if x<0 else -.0019, .0007)*question)
    for f in faces:face.face([idx[k] for k in f],skin)
    face.finish(shifts)
    lips=Part('MouthInterior',pivot,parent)
    lips.ellipsoid(v(0,lip-.0035,p[474,2]-.011),v(.023,.010,.0057),mat('MouthUmber','1D0908'),n=32,m=12)
    lips.ellipsoid(v(0,lip-.0004,p[474,2]-.008),v(.011,.00175,.0044),mat('Ivory','977D68'),n=24,m=9)
    lips.finish()
    for s in [-1,1]:
        eyeball(eye,s,pivot,parent,wu)
    if not wu:
        glasses(p,eye,pivot,parent)
    else:
        adornments(p,eye,pivot,parent)
    return eye

def eyeball(eye,s,pivot,parent,wu):
    mid=eye.copy()
    mid[0]*=s
    mid[2]-=.01702
    pivotname='EyeR' if s<0 else 'EyeL'
    joint_obj=empty(pivotname,mid,parent,pivot)
    orb=Part('Orb'+pivotname,mid,joint_obj)
    scale=v(.016,.015,.0164)
    orb.ellipsoid(mid,scale,mat('Sclera','AC8272',.23),n=48,m=28)
    orb.finish()

def glasses(p,eye,pivot,parent):
    trim=Part('Spectacles',pivot,parent)
    brass=mat('Tarnish','B38856',.29,.68)
    nickel=mat('Steel','88847B',.28,.75)
    dark=mat('Enamel','483B2D',.46,.3)
    center=eye+v(.001,-.007,.0090)
    for s in [-1.,1.]:
        def lens(a):
            cx=math.copysign(abs(cos(a))**.61,cos(a))
            sy=math.copysign(abs(sin(a))**.71,sin(a))
            return v(s*(center[0]+.0254*cx),center[1]+.0187*sy+.0011*cx,center[2]-.0043*cx-.0013*cx*cx-.0014*sy)
        outline=[lens(TAU*j/64) for j in range(64)]
        trim.tube(outline,.00084,brass,8,closed=True)
        trim.tube([f+v(0,0,-.00070) for f in outline],.00056,dark,6,closed=True)
        rim=lens(.35)
        hinge=rim+v(.007*s,0,-.0003)
        trim.tube([rim,hinge],.00148,brass,8)
        trim.ellipsoid(hinge,v(.0027,.0019,.002),nickel, n=12,m=8)
        arm=catmull([hinge,v(.069*s,eye[1]+.002,eye[2]-.001),v(.076*s,eye[1]+.005,eye[2]-.053),v(.078*s,eye[1]+.003,eye[2]-.082),v(.078*s,eye[1]-.009,eye[2]-.101)])
        trim.tube(arm,.00112,brass,7)
        trim.tube(arm[-9:],.00145,dark,7)
        pad=lens(pi+.14)
        trim.tube([pad,pad+v(.004*s,-.003,-.009)],.0007,nickel)
        trim.ellipsoid(pad+v(.004*s,-.003,-.010),v(.00155,.0048,.003),mat('Pad','8D705A',.49))
        lens_mat=mat('Lens','DDDCC7',.18)
        m=center.copy();m[0]*=s;m[2]+=.002
        trim.surface(48,5,lambda a,t:mix(lens(a*TAU),m,t)+v(0,0,.0008*sin(pi*t)),lens_mat)
    low=center[1]+.0056
    brim=center[2]+.0035
    trim.tube(curve([(-.007,low,brim),(-.004,low+.0035,brim+.003),(.004,low+.0035,brim+.003),(.007,low,brim)]),.00117,brass,9)
    trim.finish()

def adornments(p,eye,pivot,parent):
    gem=Part('Hairpin',pivot,parent)
    jade=mat('Jade','537C68',.26,.15)
    gold=mat('Tarnish','B38856',.29,.68)
    for s in [-1.,1.]:
        gem.ellipsoid(v(.0758*s,eye[1]-.0445,eye[2]-.064),v(.004,.004,.004),gold)
    end=v(-.114,eye[1]+.012,eye[2]-.154)
    gem.tube([end,v(-.021,eye[1]-.01,eye[2]-.163)],.0024,gold)
    gem.ellipsoid(end,v(.0063,.0065,.0065),jade)
    gem.finish()
