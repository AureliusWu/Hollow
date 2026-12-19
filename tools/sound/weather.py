"""Nonmusical stereo rain and water foley. No field recordings."""
import numpy as np
from render import HZ, TAU, time, noise, export, filt


def render(name, seed, room):
    rng = np.random.default_rng(seed)
    t = time(27.5)
    layers = []
    for ch in range(3):
        stage = noise(rng, len(t), (70, 490)) * .27
        stage += noise(rng, len(t), (280, 2950)) * .39
        stage += noise(rng, len(t), (2950, 9800)) * .28
        if not room:
            stage += noise(rng, len(t), (1700, 5600)) * .13
        swell = noise(rng, len(t), (0.06, .24))*.058
        layers.append(stage * (1+swell))
    stereo = np.stack([layers[0] + .72 * layers[n] for n in [1,2]], axis=1)
    for i in range(1950 if not room else 360):
        at = rng.integers(0, len(t)-HZ//4)
        tau = t[:HZ//5]
        f = rng.uniform(490, 3800)
        run = rng.uniform(35, 179)
        water = np.sin(TAU*f*(tau + rng.uniform(1,6)*tau*tau))
        spray = rng.normal(size=len(tau)) + water*.47
        wet = spray * (1 - np.exp(-5910*tau)) * np.exp(-run*tau)
        side = rng.uniform(-.91,.91)
        stereo[at:at+len(tau)] += wet[:,None]*np.array([1+side,1-side])*rng.lognormal(-1.3,.83)
    # A loose downspout, or water coming off a distant eave.
    for at in [2.13,2.62,7.35,12.35,12.56,13.2,16.9,21.9,24.6]:
        tau = t[:HZ//3]
        f = rng.uniform(430, 1310)
        v = np.sin(TAU*f*(tau + tau*tau*4.3)) * np.exp(-tau*36)
        v += rng.normal(size=len(tau))*.68*np.exp(-tau*47)
        v *= (1-np.exp(-1210*tau)) * rng.uniform(1.35,2.7)
        i = round(HZ*at)
        stereo[i:i+len(v)] += v[:,None]*np.array([1.,.54])
    if room:
        stereo = filt(stereo, 1330)
    thunder = noise(rng, len(t), (42,125))
    stereo += (thunder*.53*np.exp(-((t-9.85)/2.55)**2))[:,None]
    export(name, stereo, .54)


if __name__ == "__main__":
    render("gutters", 3248, False)
    render("on_glass", 1953, True)
