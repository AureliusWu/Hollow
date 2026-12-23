extends RefCounted
## Nonmusical foley. A relay pulls in, buzzes against the stops, then releases.
## The lengths below are also the printed marks and animation durations.
const RATE := 16000
const SHORT := .139
const LONG := .342
const GAP := .103

static func render(bits: Array) -> AudioStreamWAV:
    var sample := PackedByteArray()
    var length := .129
    for bit in bits:
        length+=(LONG if bit else SHORT)+GAP
    sample.resize(2*ceili(length*RATE))
    var r := RandomNumberGenerator.new()
    r.seed=29837
    var start:=0
    for bit in bits:
        var hold := LONG if bit else SHORT
        var smooth:=0.
        for i in int((hold+.097)*RATE):
            var t:=float(i)/RATE
            smooth=lerpf(smooth,r.randf_range(-1,1),.41)
            var metal := sin(3911.*t)+.42*sin(6825.1*t)+.49*sin(5573.*t)
            # Running armature. Broadband contact noise and mechanical chatter,
            # all ports use the same mechanism. Only the hold times change.
            var buzz := (.047+.111*absf(sin(301.*t)))*smooth
            var click := (.37*smooth+.243*metal)*exp(-69.*t)
            var release := (.41*smooth+.147*metal)*exp(-68.*absf(t-hold))
            var sound := click+release+buzz*minf(1.,maxf(0.,(hold-t)*339.))
            sample.encode_s16((start+i)*2,clampi(roundi(sound*30440.),-30700,30700))
        start+=roundi((hold+GAP)*RATE)
    var clip := AudioStreamWAV.new()
    clip.format=AudioStreamWAV.FORMAT_16_BITS
    clip.mix_rate=RATE
    clip.data=sample
    return clip
