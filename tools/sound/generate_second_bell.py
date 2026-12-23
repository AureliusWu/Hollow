"""Original fictional Second Bell cues. Python 3 stdlib. Outputs go ONLY to the named directory."""
import argparse, array, hashlib, json, math, sys, wave
from pathlib import Path
R = 44100
TAU = math.tau
META = {
    "test_bell": {
      "evidence": "eaves_shop", "recorded_time": "17:58", "duration_ms": 2400,
      "cues": [
        [0,200,"檐下试音记录 · 17:58","纸面钟记"],
        [200,1350,"［店门号筒：短铃一响，尾音散去。］","一个上升标记、一条渐细尾线"],
        [1350,2400,"檐下试音记录 · 到此为止。","留白"]]},
    "monitor_bell": {
      "evidence": "eaves_monitor", "recorded_time": "18:00", "duration_ms": 4400,
      "cues": [
        [0,230,"室内监听带 · 18:00","纸面钟记"],
        [230,1350,"［监听带：一声铃，带底轻响。］","单个标记及渐细尾线"],
        [1350,4400,"［同期逐字稿 · 无配音］招领：蓝布套钥匙一串。","逐字稿保持可读"]]}
}
# One synthesized electronic strike per file. Early reflections belong to the SAME stroke.
# No recorded sample, speech, external font, instrument, alert pattern or melody.
def clamp(x): return min(1.0,max(0.0,x))
def ease(x): x=clamp(x); return x*x*(3-2*x)
def single(t, monitor):
    if t < 0: return 0.0
    strike = (0.0045 if monitor else 0.006)
    env = ease(t/strike) * math.exp(-t/(0.210 if monitor else 0.245))
    pitch = 628.4 if monitor else 652.0
    flutter = (.00032*math.sin(TAU*3.8*t) if monitor else 0)
    phase = TAU*pitch*(t+flutter) + (1-math.exp(-t/.027))*.25
    # Small differences reflect the apparatus, NEVER a code used to identify a circuit.
    return env*(math.sin(phase) + .31*math.exp(-t/.105)*math.sin(phase*2.002+.06)
                + .12*math.exp(-t/.14)*math.sin(phase*3.011+.16)
                + .075*math.exp(-t/.075)*math.sin(phase*4.034+.19))
def make(stem,out):
    mon = stem=="monitor_bell"
    params=META[stem]
    dur=params["duration_ms"]/1000.0; n=round(R*dur); onset=.230 if mon else .200
    raw=[]; drive=0.; lp=0.; slow=0.; mid=0.; air=0.; lowair=0.; st=887441 if mon else 87273
    ah=1-math.exp(-TAU*(147 if mon else 350)/R)
    al=1-math.exp(-TAU*(2910 if mon else 2460)/R)
    for i in range(n):
        t=i/R; a=t-onset
        st=(st*1664525+1013904223)&0xffffffff; white=st/(2.0**31)-1
        air += .30*(white-air); lowair += .027*(white-lowair)
        base=single(a,mon)
        drive = (.86*base + .055*single(a-.011,True)) if mon else (base + .16*single(a-.024,False) + .074*single(a-.049,False))
        if not mon: drive = math.tanh(drive*1.55)*.87
        lp += al*(drive-lp); slow += ah*(lp-slow)
        signal=lp-slow
        if mon:
            bed=.0053*(air-lowair)+.0008*math.sin(TAU*62*t)  # fictional transport bed; no speech present
        else:
            bed=.0030*(air-lowair)*(.8+.16*math.sin(TAU*.72*t))
        v=(signal+bed)*ease(t/.066)*ease((dur-t-1/R)/.135)
        raw.append(v)
    peak=max(map(abs,raw)); target=10**((-7.8 if mon else -8.7)/20)
    pcm=array.array("h",(round(v*32767*target/peak) for v in raw))
    if sys.byteorder=="big": pcm.byteswap()
    path=out/(stem+".wav")
    with wave.open(str(path),"wb") as f:
        f.setnchannels(1);f.setsampwidth(2);f.setframerate(R);f.writeframes(pcm.tobytes())
    def db(v): return round(20*math.log10(max(1e-15,v)),2)
    # Independently reopen written PCM, then derive all evidence from the file, not the synthesis array.
    with wave.open(str(path),"rb") as f:
        measured_frames=f.getnframes()
        assert f.getframerate()==R and f.getnchannels()==1 and f.getsampwidth()==2 and measured_frames==n
        decoded=array.array("h");decoded.frombytes(f.readframes(n))
    if sys.byteorder=="big": decoded.byteswap()
    assert len(decoded)==n and decoded[0]==0 and decoded[-1]==0
    pk=max(map(abs,decoded)); assert 0<pk<32000
    def rms(data): return (sum(x*x for x in data)/len(data))**.5
    # Compare automated 125ms windows before/after the only strike; tests are NOT a human listening claim.
    beg=round(onset*R); win=round(.125*R)
    a_rms=rms(decoded[beg:beg+win]); b_rms=rms(decoded[beg-win:beg])
    assert a_rms/b_rms>30
    return dict(params,rate_hz=R,channels=1,pcm_bits=16,frames=n,loop=False,
        peak_dbfs=db(pk/32768),rms_dbfs=db(rms(decoded)/32768),
        attack_to_prior_rms_db=db(a_rms/b_rms),bytes=path.stat().st_size,
        sha256=hashlib.sha256(path.read_bytes()).hexdigest())
def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument("output",type=Path);args=parser.parse_args()
    out=args.output; out.mkdir(parents=True,exist_ok=True)
    result={"schema":"hollow-second-bell-audio-1","units":"ms; intervals [start,end)",
            "files":{stem:make(stem,out) for stem in META}}
    (out/"second_bell_audio.json").write_text(json.dumps(result,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    print(json.dumps({name:{k:v for k,v in m.items() if k not in ("cues","evidence","recorded_time")} for name,m in result["files"].items()},indent=2))
if __name__=="__main__": main()
