"""Prepare the original 48 kHz Sound takes. Run with local masters in build/qa60."""
import hashlib
import wave
from pathlib import Path
import numpy as np

root = Path(__file__).resolve().parents[2]
src = root / "build/qa60"
out = root / "assets/sound/street"
out.mkdir(exist_ok=True, parents=True)


def take(tag):
    path = next((src / ("audio-" + tag)).glob("*.wav"))
    with wave.open(str(path)) as fh:
        assert fh.getframerate() == 48000 and fh.getsampwidth() == 2
        print(tag, hashlib.sha256(path.read_bytes()).hexdigest(), fh.getnframes())
        return np.frombuffer(fh.readframes(fh.getnframes()), "<i2").reshape(-1, fh.getnchannels()) / 32768.


def cut(dst, name, x, peak=-5, ramp=.009):
    data = x.copy()
    data -= data.mean(axis=0)
    data *= 10 ** (peak/20) / max(1e-8, np.abs(data).max())
    n = min(int(ramp*48000), len(data)//3)
    data[:n] *= np.linspace(0, 1, n)[:,None]
    data[-n:] *= np.linspace(1, 0, n)[:,None]
    with wave.open(str(dst / (name+".wav")), "wb") as f:
        f.setnchannels(data.shape[1])
        f.setframerate(48000)
        f.setsampwidth(2)
        f.writeframes(np.round(data*32767).astype("<i2").tobytes())


cut(out, "empty_bench", take("seat"), -3, .096)
foley = take("streetfx").mean(axis=1, keepdims=True)
shots = []
for name, start, end in [("click",3.415,3.593),("cover",4.67,5.67),("chime",12.355,13.777),
                         ("seat",15.57,16.36),("linen",2.368,3.141),("hinge",17.063,17.832)]:
    samples = foley[round(48000*start):round(48000*end)]
    cut(out, name, samples, -6)
    shots.extend([samples/np.abs(samples).max(),np.zeros((18000,1))])
cut(src, "foley_check", np.concatenate(shots))
