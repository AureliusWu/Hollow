"""Hollow / workshop audio. No dependencies, samples, network, or MIDI.
Run: py -3 build_workshop.py [out_dir]. Output: mono 44100 Hz PCM16."""
import array, hashlib, json, math, random, struct, sys, wave
from pathlib import Path
from math import cos, sin, exp, pi, tau
S = 44100
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent
OUT.mkdir(exist_ok=True, parents=True)

def empty(sec):
    return array.array("d", [0.0]) * round(S*sec)

def foley(kind):
    rng = random.Random(9011 if kind=="press" else 2111)
    dx=0.; lp=0.; bass=0.
    b=empty(.450 if kind=="press" else .305)
    def mark(t,p,a,d):
        x=t-p
        if x<0: return 0
        return (1.-exp(-x/a))*exp(-x/d)
    def modes(t,p,data):
        x=t-p
        return 0 if x<0 else sum(a*sin(tau*f*x)*mark(t,p,.00085,d) for f,a,d in data)
    for i in range(len(b)):
        t=i/S
        n=rng.uniform(-1,1); lp+=.32*(n-lp); bass+=.055*(lp-bass); grain=lp-bass
        if kind=="press":
            # Lever travels, die bottoms on stacked cards; the return spring breathes out.
            friction=.28*mark(t,.006,.010,.027)*(.65+.27*sin(131*t))
            cut=.96*mark(t,.037,.00065,.011)+.21*mark(t,.061,.002,.016)
            release=.34*mark(t,.151,.0014,.018)
            body=modes(t,.037,[(127,.45,.028),(232,.21,.020),(474,.12,.043),(851,.10,.021)])
            body+=modes(t,.151,[(238,.13,.026),(586,.08,.032),(1017,.05,.018)])
            x=grain*(friction+cut+release)+body
        else:
            # Fingertips slide the sleeve; a single compact contact, not a counted pulse.
            slide=.31*mark(t,.005,.007,.019)*(.88+.12*sin(t*169))
            contact=.92*mark(t,.046,.00045,.0055)
            body=modes(t,.046,[(293,.32,.017),(684,.24,.026),(1174,.085,.018),(1789,.038,.013)])
            x=grain*(slide+contact)+body
        b[i] = x
    return b

def music():
    """'Carbon copy at closing' / a new compact two-phrase cue in D, 66 BPM.
    Felt wire, bass soundboard, tape flute. No use of the game's 1804 notation."""
    b=empty(17.8); beat=60/66.
    def add(pos,dur,voice,midi,vel):
        start=round(pos*S); n=min(round(dur*S),len(b)-start)
        f=440*2**((midi-69)/12)
        for k in range(n):
            t=k/S; remain=dur-t
            if voice=='felt':
                e=(1-exp(-t/.010))*exp(-t/.76)*(1-exp(-max(0,remain)/.12))
                u=t+.00011*sin(1.3*t)
                wavelet=sin(tau*f*u)+.25*exp(-t/.56)*sin(tau*2.001*f*u+.12)+.14*exp(-t/.28)*sin(tau*3.013*f*u+.41)+.035*exp(-t/.14)*sin(tau*5.028*f*u)
            elif voice=='bass':
                e=(1-exp(-t/.038))*exp(-t/1.65)*(1-exp(-max(0,remain)/.20))
                wavelet=.70*sin(tau*f*t)+.33*sin(tau*f*2.001*t)+.12*exp(-t/.43)*sin(tau*f*3.003*t)
            else:
                e=(1-exp(-t/.36))*(1-exp(-max(0,remain)/.45))*(.81+.10*sin(2.4*t+.2))
                ph=tau*f*t+.018*sin(16.1*t)
                wavelet=sin(ph)+.17*sin(2*ph+.26)+.08*sin(3*ph+.42)
            b[start+k]+=vel*e*wavelet
    for at,n,v in [(0,50,.42),(3.35,45,.23),(6.4,48,.32),(9.6,43,.18),(12.3,50,.38)]:
        add(at*beat+.11,3.8,'bass',n,v)
    # Space for the unseen writer, then a quieter answer in a lower register.
    for at,n,v in [(0.38,62,.47),(1.65,65,.39),(2.45,64,.36),(4.2,57,.28),
                   (6.0,60,.38),(7.45,62,.33),(8.30,67,.34),(10.25,64,.23),
                   (12.0,65,.32),(13.50,62,.24),(15.15,57,.17)]:
        add(at*beat,2.32,'felt',n,v)
    for at,d,n,v in [(3.3,2.3,57,.075),(7.6,2.9,55,.067),(11.9,2.7,57,.074)]:
        add(at*beat,d,'flute',n,v)
    # One small room, fixed early reflections; not an indefinitely repeating loop.
    dry=b[:]
    for delay,g in [(0.037,.14),(.071,.081),(.113,.057),(.173,.033),(.251,.016)]:
        d=round(delay*S)
        for i in range(d,len(b)): b[i]+=g*dry[i-d]
    return b

def write(name,raw,peak_db,fade):
    n=len(raw); peak=0.; peak_gain=10**(peak_db/20)
    for i,v in enumerate(raw):
        gain=min(1.,i/max(1,round(.001*S)),(n-1-i)/max(1,round(fade*S)))
        raw[i]=v*max(0,gain); peak=max(peak,abs(raw[i]))
    scale=32767*peak_gain/peak
    samples=array.array('h',(int(round(v*scale)) for v in raw))
    if sys.byteorder!='little':samples.byteswap()
    file=OUT/(name+'.wav')
    with wave.open(str(file),'wb') as w:
        w.setparams((1,2,S,0,'NONE','not compressed'));w.writeframes(samples.tobytes())
    with wave.open(str(file),'rb') as w:
        assert w.getparams()[:4] == (1,2,S,n)
        vals=struct.unpack('<'+'h'*n,w.readframes(n))
    assert vals[0]==0 and vals[-1]==0 and max(map(abs,vals))<32767
    def db(x):return round(20*math.log10(max(1e-12,x)),2)
    return {'name':file.name,'seconds':round(n/S,4),'peak_dbfs':db(max(map(abs,vals))/32768),
            'rms_dbfs':db(math.sqrt(sum(v*v for v in vals)/n)/32768),'first_last_pcm':[vals[0],vals[-1]],
            'sha256':hashlib.sha256(file.read_bytes()).hexdigest()}
items=[
    write('press_stock',foley('press'),-7,.035),
    write('sleeve_contact',foley('plug'),-9,.027),
    write('carbon_copy_at_closing',music(),-7,.28)]
(OUT/'workshop-audio-checks.json').write_text(json.dumps({'format':'mono PCM16 little-endian 44100 Hz','items':items},indent=2)+'\n',encoding='utf-8')
print(json.dumps(items))
