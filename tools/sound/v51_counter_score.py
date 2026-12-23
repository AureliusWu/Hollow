"""Original Hollow v5.1: re-render from stdlib only. No field recordings/samples/scores."""
from array import array
from pathlib import Path
from math import sin, cos, exp, pi
import hashlib, json, random, struct, wave

OUT = Path(__file__).resolve().parents[2] / "assets" / "sound"
SR = 24000
TAU = 2 * pi
manifest = {}


def save(key, frames, peak, loop):
    top = max(abs(x) for x in frames)
    pcm = b"".join(struct.pack("<h", int(32766 * peak * x / top)) for x in frames)
    path = OUT / (key + ".wav")
    with wave.open(str(path), "wb") as w:
        w.setparams((1, 2, SR, len(frames), "NONE", "not compressed"))
        w.writeframes(pcm)
    manifest[key] = dict(rate=SR, channels=1, bits=16, frames=len(frames), loop=loop,
                         peak_dbfs=round(20 * __import__("math").log10(peak), 2),
                         sha256=hashlib.sha256(path.read_bytes()).hexdigest())


def blank(sec):
    return array("f", [0]) * round(SR * sec)


def add(a, at, sec, tone):
    offset = round(at * SR)
    for i in range(min(round(sec*SR), len(a) - offset)):
        a[offset + i] += tone(i / SR)


def sill():
    # Irregular water droplets on the existing folded zinc cap above the poster.
    a = blank(7.1)
    rng = random.Random(51001)
    for at, strength in [(.47,.66),(.62,.19),(1.75,.53),(3.06,.84),(3.13,.24),(5.46,.61),(6.31,.32)]:
        f = rng.uniform(620, 880)
        def hit(t):
            metal = (.65*sin(TAU*f*t)+.24*sin(TAU*(1.83*f)*t))*exp(-35*t)
            attack = rng.uniform(-1,1)*exp(-170*t)
            return strength*(metal + .48*attack) * min(1,t*1900) * min(1,max(0,(.35-t)*80))
        add(a,at,.35,hit)
    save("v51_notice_canopy", a, .46, True)


def fan():
    # Cyclic motor load and 3 blade passes; all oscillators span integral cycles.
    a = blank(8)
    for i in range(len(a)):
        t = i / SR
        load = (.5 + .5*cos(TAU*1.5*t))**4
        air = sum(sin(TAU*f*t+p) for f,p in [(283,.2),(401,1.1),(517,2.2),(655,.9),(811,.4)])/5
        a[i] = (.34 + .095*load)*(sin(TAU*50*t)+.32*sin(TAU*100*t)) + .18*load*air
    # Make endpoints continuous even on first play from silence; 35 ms fades, not a click.
    for i in range(840):
        k = .5 - .5*cos(pi*i/839)
        a[i] *= k
        a[-i-1] *= k
    save("v51_counter_fan", a, .24, True)


def paper():
    rng = random.Random(51003)
    a = blank(.57)
    last = [0.]
    for at,d,weight in [(.014,.11,.43),(.11,.29,.72),(.39,.126,.36)]:
        def flutter(t):
            x = rng.uniform(-1.,1.)
            last[0] += .44*(x-last[0])
            env = sin(pi*t/d)**2 * (.66 + .34*sin(TAU*(33*t+18*t*t)))
            return weight*env*(.74*last[0]+.26*(x-last[0]))
        add(a,at,d,flutter)
    save("v51_ledger_leaf", a, .49, False)


def music():
    # Four short answering phrases: a pinched wire zither and a low, woody struck bar.
    # Unresolved fourth at the finish. Deliberately contains no bells / coded rhythms.
    a = blank(7.8)
    beat = 60/70
    notes = [(0,50,.46),(.22,62,.53),(1.0,65,.43),(1.5,64,.36),(2.72,55,.37),
             (3.05,62,.51),(4.05,57,.49),(5.66,62,.40),(6.16,67,.30)]
    for j,(b,midi,amp) in enumerate(notes):
        hz = 440*2**((midi-69)/12)
        def note(t):
            attack = min(1,t/.016)
            release = min(1,max(0,(2.35-t)/.27))
            y = sum(g*sin(TAU*hz*r*t)*exp(-q*t) for r,g,q in
                    [(1,1,2.05),(2.002,.29,2.9),(3.008,.12,5.5),(4.17,.05,8.5)])
            return amp*attack*release*y
        add(a,b*beat+.23,2.35,note)
        # Quiet room first reflection, baked into original performance.
        add(a,b*beat+.23+.058,2.35,lambda t: .105*note(t))
    save("v51_between_the_columns", a, .56, False)


if __name__ == "__main__":
    sill(); fan(); paper(); music()
    print(json.dumps(manifest, indent=2))
