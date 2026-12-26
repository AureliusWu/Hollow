extends SceneTree
## Capture only buses created by this game. No device input or OS loopback.
const Score = preload("res://scripts/sound/soundscape.gd")
const Reel = preload("res://scripts/sound/reel.gd")
const Settings = preload("res://scripts/options/player_options.gd")
const Landmarks = preload("res://scripts/landmarks.gd")
var checks := 0
var failed := false
var config := Settings.new()
var mixer := Score.new()
var deck := Reel.new()

func _initialize() -> void:
    _run.call_deferred()

func _check(result: bool, reason: String) -> void:
    checks += 1
    if not result:
        failed = true
        push_error("AUDIO_FAILED: "+reason)

func _run() -> void:
    var total := 0.0
    var seen := {}
    for entry in Reel.TRACKS:
        var track: AudioStream = entry[2]
        total += track.get_length()
        if track is AudioStreamWAV:
            _check(track.get_length()>7.5 and track.loop_mode==AudioStreamWAV.LOOP_DISABLED,"one-shot short " + str(entry[0]))
        else:
            _check(track.get_length()>10 and not track.loop, "one-shot performance " + str(entry[0]))
        _check(not seen.has(track), "repeated audio file")
        seen[track]=true
    _check(seen.size()==12 and total>558.7 and total<559.1, "length changed %.3f"%total)
    Score.mix(config.values)
    root.add_child(mixer)
    mixer.cover()
    _check(mixer.tune=="letter" and mixer.open_air, "rainy cover")
    _check(mixer.weather[0].stream.loop and mixer.weather[1].stream.loop,"looping foley")
    mixer.enter("street",false,false)
    _check(mixer.speaker.position.is_equal_approx(Landmarks.RELAY_POLE + Landmarks.RELAY_HORN), "wrong speaker position")
    mixer.listen(true,true)
    _check(mixer.duck < -20.0,"music competes with intelligibility")
    mixer.listen(false,true)
    _check(mixer.duck > -12.0 and mixer.duck < 0.0,"reading level")
    mixer.listen(false,false)
    for area in ["school","studio","ferry","post","shop","radio"]:
        mixer.enter(area,false,false)
        _check(mixer.tune=={"school":"classroom","studio":"darkroom","ferry":"ferryman","post":"brass","shop":"tins","radio":"coil"}[area],"cue "+area)
        _check(mixer.open_air == (area=="ferry"), "weather "+area)
        mixer.enter("street",true,false)
        mixer.enter(area,false,false)
        _check(mixer.tune=="","cue retriggered on backtracking")
    var clips := []
    for bits in preload("res://scripts/lines/circuit.gd").CALLS:
        var bell := preload("res://scripts/sound/relay.gd").render(bits)
        var duration: float = .129+.103*bits.size()
        for bit in bits:
            duration+=.342 if bit else .139
        _check(absf(bell.get_length()-duration)<.002,"relay duration")
        _check(not clips.has(bell.data) and bell.mix_rate==16000,"distinct unpitched contacts")
        clips.append(bell.data)
        var offset:=0.
        for bit in bits:
            var activity:=0
            for sample in 350:
                activity+=absi(bell.data.decode_s16((roundi(offset*16000)+sample)*2))
            _check(activity>40000,"silent relay")
            offset+=.103+(.342 if bit else .139)
    mixer.ending("end_air")
    _check(mixer.tune=="after_rain","air ending")
    mixer.ending("end_paper")
    _check(mixer.tune=="carbon","paper ending")
    mixer.reset()
    _check(mixer.seen.is_empty() and not mixer.settled and mixer.tune=="","restart")
    var music := AudioServer.get_bus_index(Score.MUSIC)
    var rain := AudioServer.get_bus_index(Score.AIR)
    _check(music>0 and rain>0 and music!=rain, "bus layout")
    for a in 5:
        for b in 5:
            config.values.music = a
            config.values.ambient = b
            Score.mix(config.values)
            _check(AudioServer.is_bus_mute(music) == (a==0), "music mute")
            _check(AudioServer.is_bus_mute(rain) == (b==0), "ambience mute")
            if a>0:
                _check(absf(db_to_linear(AudioServer.get_bus_volume_db(music))-float(a)*0.25)<0.001, "music gain")
            if b>0:
                _check(absf(db_to_linear(AudioServer.get_bus_volume_db(rain))-float(b)*0.25)<0.001, "weather gain")
    var capture := OS.get_cmdline_user_args().has("--measure-audio")
    if capture:
        _check(mixer.active,"a real audio driver is required for measurement")
        if mixer.active:
            await _measure(music,rain)
    mixer.queue_free()
    if not deck.is_inside_tree():
        deck.free()
    else:
        deck.queue_free()
    await process_frame
    if not failed:
        print("AUDIO_OK: %d checks, %.3f seconds, %s, capture=%s"%[checks,total,AudioServer.get_driver_name(),str(capture)])
    quit(1 if failed else 0)

func _sample(bus: AudioEffectCapture, seconds: float) -> Array:
    bus.clear_buffer()
    await create_timer(seconds).timeout
    var frames := bus.get_frames_available()
    var samples := bus.get_buffer(frames)
    var peak := 0.0
    var energy := 0.0
    for frame in samples:
        peak = maxf(peak,maxf(absf(frame.x),absf(frame.y)))
        energy += frame.length_squared()
    return [frames, peak, sqrt(energy/maxf(2.0*frames,1.0))]

func _measure(music: int, rain: int) -> void:
    var meter := AudioEffectCapture.new()
    var drops := AudioEffectCapture.new()
    meter.buffer_length = 2.0
    drops.buffer_length = 2.0
    AudioServer.add_bus_effect(music,meter)
    AudioServer.add_bus_effect(rain,drops)
    mixer.cover()
    await create_timer(1.8).timeout
    var air := await _sample(drops,0.40)
    print("AIR_MEASURE: ",air)
    _check(air[0]>5000 and air[1]>0.0001 and air[1]<1,"ambient rain")
    mixer.studio()
    root.add_child(deck)
    for i in Reel.TRACKS.size():
        deck.choose(i)
        await create_timer(0.38).timeout
        var data := await _sample(meter,0.61)
        print("MUSIC_MEASURE: %d samples=%d peak=%.6f RMS=%.6f" % [i+1,data[0],data[1],data[2]])
        _check(data[0]>5000 and data[1]>0.001 and data[1]<0.999 and data[2]>0.0001, "output level "+str(i+1))
    deck.choose(9)
    deck.toggle()
    await create_timer(0.4).timeout
    var quiet := await _sample(meter,0.32)
    var dry := await _sample(drops,0.32)
    _check(quiet[1]<0.00001 and dry[1]<0.0001,"pause or weather leak "+str([quiet,dry]))
    deck.wind(28.5)
    deck.wind(17.2)
    var scrub := await _sample(meter,0.32)
    _check(deck.paused and scrub[1]<0.00001, "seeking while paused leaked sound")
    _check(absf(deck.position_seconds()-17.2)<0.02, "paused playhead snapped back")
    deck.wind(deck.position_seconds()-5.0)
    _check(absf(deck.position_seconds()-12.2)<0.02, "paused rewind")
    deck.toggle()
    await create_timer(0.35).timeout
    var resumed := deck.position_seconds()
    _check(absf(resumed-12.55)<0.28, "ignored paused seek")
    print("SCRUB_MEASURE: held=12.20, paused peak=%.8f, playback after 350ms=%.3f"%[scrub[1],resumed])
    deck.wind(7.0)
    await create_timer(0.26).timeout
    _check(absf(deck.position_seconds()-7.25)<0.4, "wind seek")
    deck.choose(2)
    deck.wind(deck.stream.get_length()-0.3)
    await create_timer(0.8).timeout
    _check(deck.current==3,"album advance")
    deck.stop()
    mixer.cover()
    await create_timer(1.8).timeout
    var restored := await _sample(drops,0.36)
    _check(restored[1] > 0.001, "rain did not resume")
    print("SILENCE_MEASURE: paused peak=%.8f, rain off peak=%.8f, rain on peak=%.6f"%[quiet[1],dry[1],restored[1]])
    AudioServer.remove_bus_effect(music,0)
    AudioServer.remove_bus_effect(rain,0)
