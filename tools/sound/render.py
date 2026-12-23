"""Offline deterministic audio rendering. Only the 1804 printed notes are used.
Run with Python 3, numpy, scipy and soundfile. No samples or online services.
"""
from pathlib import Path
import sys
import numpy as np
import scipy.signal as sig
import soundfile as sf

from old_airs import events, JASMINE, AIR_I, AIR_II

HZ = 44100
TAU = 2 * np.pi
OUT = Path(__file__).resolve().parents[2] / "assets" / "sound"
# Tune, bar excerpt, quarter bpm, lead transposition, doubling and room tail.
# No spatial effects are baked into the monophonic in-world loudspeaker clip.
CUES = {
    "letter": (JASMINE, 0, 14, 56, [("piano", -12, .78), ("silk", -24, .43), ("reed", 0, .18)], 3.9),
    "darkroom": (AIR_II, 10, 21, 45, [("glass", -12, .46), ("reed", -24, .65)], 5.1),
    "classroom": (AIR_II, 0, 10, 64, [("box", 0, .75), ("piano", -12, .46)], 3.3),
    "ferryman": (AIR_II, 21, 30, 52, [("silk", -12, .92), ("reed", -12, .24)], 4.8),
    "signal": (JASMINE, 0, 4, 71, [("box", 0, .8), ("silk", -12, .48)], 1.3),
    "after_rain": (JASMINE, 0, 14, 65, [("silk", -12, .68), ("reed", 0, .46), ("piano", -24, .5)], 5.1),
    # One 31-bar air across three locations. Only printed pitches in unison
    # and octave doublings. Do not add a bass line, percussion or a cadence.
    "tins": (AIR_I, 0, 9, 55, [("silk", -24, .61), ("felt", -12, .62)], 2.7),
    "brass": (AIR_I, 9, 19, 51, [("tine", -12, .74), ("felt", -24, .56)], 3.6),
    "coil": (AIR_I, 19, 31, 48, [("bellows", -24, .69), ("felt", -12, .42)], 3.8),
    "carbon": (JASMINE, 0, 14, 47, [("piano", -12, .85), ("glass", 0, .18)], 4.8),
}


def time(seconds):
    return np.arange(round(seconds * HZ), dtype=np.float64) / HZ


def filt(x, cutoff, kind="lowpass", order=2):
    return sig.sosfilt(sig.butter(order, cutoff, btype=kind, fs=HZ, output="sos"), x, axis=0)


def noise(rng, count, freq):
    y = filt(rng.normal(size=count), freq, "bandpass")
    return y / max(.000001, np.std(y))


def note(timbre, midi, duration, weight, rng):
    """Modal synthesis. Shorter partials impart a real change of colour across a note."""
    frequency = 440 * 2 ** ((midi - 69) / 12)
    t = time(min(6.5, duration + (1.25 if timbre == "reed" else 3.65)))
    jitter = rng.uniform(-.00085, .00085)
    if timbre == "bellows":
        # A small free-reed instrument. One detuned reed bank, opening under
        # growing air pressure, and a quiet non-pitched key release.
        breath = noise(rng, len(t), (700, 3700))
        attack = (1 - np.exp(-t * 15.0))**1.68
        pitch = 1 + jitter + .00082 * np.sin(TAU * 3.77 * t) - .0045 * np.exp(-t * 19.0)
        phase = TAU * frequency * np.cumsum(pitch) / HZ
        y = np.zeros_like(t)
        for ix, amp in enumerate((.81, .33, .24, .065, .14, .034, .05), 1):
            y += amp * (.59*np.sin(ix*phase)+.41*np.sin(ix*phase*1.00239+.19*ix))
        y += .021 * breath
        y *= attack * (.75+.25*np.exp(-t*1.47)) * np.exp(-10.3*np.maximum(0,t-duration*.872))
        y += .018 * breath * np.exp(-108*np.abs(t-duration*.94))
    elif timbre == "reed":
        # Air onset, shallow vibrato and a soft drop-off at the end of a breath.
        breath = noise(rng, len(t), (1100, 6500))
        onset = 1 - np.exp(-t * 13)
        bend = .0033 * np.sin(TAU * (4.2 + jitter*80) * t) * onset
        drift = 1 + jitter + bend - .011 * np.exp(-t * 29)
        phase = TAU * frequency * np.cumsum(drift) / HZ
        y = np.sin(phase) + .18 * np.sin(2*phase) + .072 * np.sin(3*phase + 1.5)
        y += .043 * breath * (.32 + .68 * np.exp(-t*11))
        y *= onset * (1 - np.exp(-t * 60)) * np.exp(-9 * np.maximum(0, t-duration*.84))
        y *= .73 + .1*np.sin(t*5.1) + .17*np.exp(-t*.5)
    else:
        phase = TAU * frequency * (1+jitter) * t
        if timbre == "piano":
            ratios = np.arange(1, 13)
            strengths = [1, .55, .33, .164, .097, .052, .022, .027, .025, .008, .005, .003]
            stiffness, attack, damp, release = .00014, 225, 1.17, 2.25
        elif timbre == "silk":
            ratios = np.arange(1, 14)
            strengths = [.78, .5, .44, .33, .25, .12, .036, .012, .013, .035, .038, .023, .014]
            stiffness, attack, damp, release = .00009, 750, 1.63, 1.34
            phase += TAU * frequency * (.00066 * (1 - np.exp(-t * 14)))
        elif timbre == "tine":
            # A hammer and a cantilever. A drifting, rapidly damped high partial
            # keeps these notes distinct from the in-world armature / bell sound.
            ratios = np.array([1., 1.001, 2., 3., 4.07, 5.94, 6.21, 10.11])
            strengths = [.84, .195, .148, .053, .012, .018, .043, .011]
            stiffness, attack, damp, release = .000028, 123., .84, 1.62
        elif timbre == "felt":
            ratios = np.array([1., .9984, 2., 3., 4., 5., 6., 7., 8.])
            strengths = [.75, .25, .42, .185, .044, .025, .011, .016, .009]
            stiffness, attack, damp, release = .000095, 63., 1.48, 2.46
        elif timbre == "box":
            ratios = np.array([1., 2.004, 3.05, 5.22, 6.24, 9.4, 11.7])
            strengths = [.84, .16, .04, .036, .089, .038, .009]
            stiffness, attack, damp, release = 0, 1450, 2.8, .8
        else:
            ratios = np.array([1, 1.0024, 2.008, 3.035, 4.19, 5.44, 6.8])
            strengths = [.67, .32, .12, .15, .067, .057, .01]
            stiffness, attack, damp, release = 0, 36, .58, .93
        y = np.zeros_like(t)
        for harmonic, strength in zip(ratios, strengths):
            ratio = harmonic * np.sqrt(1 + stiffness * harmonic**2)
            k = damp * (1 + .13 * (harmonic - 1)) * (frequency/300)**.22
            a = ratio * phase + rng.uniform(-.16, .16)
            osc = np.sin(a)
            if timbre == "piano" and harmonic <= 5:
                osc = .57*osc + .43*np.sin(a*1.00136+.04)
            y += strength * (weight**(.045*harmonic)) * osc * np.exp(-k * t)
        y *= (1 - np.exp(-attack*t)) * np.exp(-release * np.maximum(0, t-duration))
        attack_sound = noise(rng, len(t), (390, 3800)) * np.exp(-75*t)
        y += attack_sound * (1 - np.exp(-1050*t)) * (.078 if timbre == "box" else .028)
        if timbre == "piano":
            y += .055 * noise(rng, len(t), (55, 184)) * np.exp(-37*t) * (1-np.exp(-380*t))
    y[-882:] *= np.linspace(1,0,882)
    return y * weight


def space(mix, decay, rng):
    # Different early reflections per ear. A single diffuse tail anchors the room.
    mono = mix.mean(axis=1)
    for channel in range(2):
        t = time(decay)
        early = np.zeros_like(t)
        for delay, gain in [(.027,.28),(.035,-.16),(.057,.13),(.081,.09)]:
            early[round((delay+rng.uniform(-.005,.005))*HZ)] = gain
        decay_env = (1-np.exp(-22*t)) * np.exp(-6.9*t/decay)
        ir = filt(rng.normal(size=len(t)) * decay_env, (130, 4900), "bandpass")
        ir = ir * (.41 / np.linalg.norm(ir)) + early
        mix[:,channel] += sig.oaconvolve(mono, ir)[:len(mono)]
    return mix


def master(mix, peak=.76):
    mix = filt(mix, 43, "highpass")
    mix = filt(mix, 13400, order=3)
    mix *= .093 / max(.00001, np.sqrt(np.mean(mix**2)))
    mix = np.tanh(mix*1.2)
    mix[:512] *= np.linspace(0,1,512).reshape((-1,)+(1,)*(mix.ndim-1))
    mix[-HZ:] *= np.linspace(1,0,HZ).reshape((-1,)+(1,)*(mix.ndim-1))
    mix *= peak / max(.01, np.max(np.abs(mix)))
    return mix


def export(name, mix, peak=.76):
    mix = master(mix, peak)
    OUT.mkdir(exist_ok=True, parents=True)
    dest = OUT / (name + ".ogg")
    # A bounded write also avoids libsndfile's stack-sized channel buffers on Windows.
    channels = 1 if mix.ndim == 1 else mix.shape[1]
    with sf.SoundFile(dest, "w", HZ, channels, subtype="VORBIS", compression_level=.36) as writer:
        for offset in range(0, len(mix), 8192):
            writer.write(mix[offset:offset+8192])
    decoded, rate = sf.read(dest)
    maximum = np.max(np.abs(decoded))
    assert len(decoded) == len(mix) and rate == HZ and np.isfinite(maximum) and .1 < maximum < .96
    energy = 10*np.log10(np.mean(decoded**2))
    print(f"{name:13} {len(mix)/HZ:7.3f} s   rms {energy:5.2f} dBFS   peak {20*np.log10(maximum):5.2f} dBFS   {dest.stat().st_size:8} bytes", flush=True)


def perform(name, spec):
    tune, start, end, bpm, voices, decay = spec
    rng = np.random.default_rng(20030717 + sum(map(ord, name)))
    ms = 30 / bpm
    # A modest rubato at the end of a phrase. The printed rhythm is retained.
    pulses = np.arange((end-start)*8)
    rubato = 1 + .026*np.sin(pulses*.23) + .013*np.cos(pulses*.48)
    rubato += .089 * ((pulses%16) >= 14) + .24 * (pulses >= len(pulses)-5)
    times = .18 + np.cumsum(np.r_[0, ms*rubato])
    mix = np.zeros((round(HZ*(times[-1]+decay+.5)), 2))
    for bar, beat, key, duration in events(tune):
        if not start <= bar < end:
            continue
        local = (bar-start)*8+beat
        here, then = np.interp([local,local+duration], np.arange(len(times)), times)
        weight = .77 + (.159 if beat == 0 else 0) + .10*np.sin(local*.29+.09)
        strength = weight * rng.uniform(.92, 1.045)
        for index, (kind, shift, gain) in enumerate(voices):
            dynamic = 1.
            if name == "letter" and kind == "reed":
                dynamic = 0 if bar < 4 else (.38 if bar < 8 else .82)
            if name == "letter" and kind == "silk" and bar < 2:
                dynamic = .30
            if name == "after_rain" and kind == "reed":
                dynamic = .035 if bar < 2 else (.5 if bar < 4 else 1)
            if name=="tins" and kind=="silk":
                dynamic = .29 if bar in [1,5] else .87
            if name=="brass" and kind=="felt":
                dynamic = .39+.54*np.sin(np.pi*local/len(pulses))**2
            if name=="coil" and kind=="bellows":
                dynamic = (.28 if bar < 23 else .63 if bar < 26 else .86)
            if name == "carbon" and kind == "glass":
                dynamic = .25 if bar < 4 else 1
            if not dynamic:
                continue
            sound = note(kind, key + shift, then-here, strength*dynamic, rng)
            pos = round(HZ*(here + index*.011 + rng.normal(0,.006)))
            pan = np.clip([-.18,.25,-.047][index]+(key-72)*.008, -.75, .75)
            count = min(len(sound), len(mix)-pos)
            mix[pos:pos+count] += gain*sound[:count,None]*np.sqrt([1-pan,1+pan])
    mix = space(mix, decay, rng)
    if name in ["letter", "signal", "darkroom", "classroom", "coil"]:
        rate = .00024 if name != "signal" else .0008
        t = np.arange(len(mix))/HZ
        wobble = rate * (np.sin(TAU*.54*t) + .086*np.sin(TAU*3.5*t))
        for ch in range(2):
            mix[:,ch] = np.interp(t+wobble, t, mix[:,ch])
    if name == "coil":
        mix = filt(mix, (88,3980), "bandpass", 2)
    if name == "signal":
        mix = filt(np.tanh(mix.mean(axis=1)*1.4), (423,3450), "bandpass", 3)
    return mix


def render(name, spec):
    export(name, perform(name, spec))


if __name__ == "__main__":
    for key in sys.argv[1:] or CUES:
        render(key, CUES[key])
