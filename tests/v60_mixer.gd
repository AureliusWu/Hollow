extends "res://tests/v51_sound_meter.gd"
## Non-Dummy device mix captured only on a test bus in this game instance.
## Muted Master; no microphone, system controls or system audio capture.
const Foley=preload("res://scripts/sound/street_foley.gd")
var foley:=Foley.new()
var screen:=Camera3D.new()
var sound:=Score.new()

func run() -> void:
    var driver:=AudioServer.get_driver_name()
    print("V60_AUDIO ",driver," silent master=",AudioServer.is_bus_mute(0))
    if driver=="Dummy":
        quit(2)
        return
    AudioServer.add_bus()
    var dest:=AudioServer.bus_count-1
    AudioServer.set_bus_name(dest,BUS)
    meter.buffer_length=2.3
    AudioServer.add_bus_effect(dest,meter)
    Score.mix({"music":4,"ambient":4,"effects":4})
    var effects:=AudioServer.get_bus_index(Score.EFFECTS)
    var music:=AudioServer.get_bus_index(Score.MUSIC)
    var air:=AudioServer.get_bus_index(Score.AIR)
    ck(effects>dest and music>dest and air>dest and effects!=music and music!=air and air!=effects,"separate outputs")
    for channel in [music,effects,air]:
        AudioServer.set_bus_send(channel,BUS)
    root.audio_listener_enable_3d=true
    root.add_child(screen)
    screen.current=true
    root.add_child(foley)
    root.add_child(sound)
    sound.studio()
    foley.enter("street")
    ck(foley.emitters[0].bus==Score.EFFECTS and foley.drain.bus==Score.AIR,"3D routing")
    await create_timer(.23).timeout
    for key in Foley.TAKES:
        foley.play(key,Vector3(-.84,0,-1.12))
        var data:=await measure(key,.52)
        ck(data.z>.0002 and data.z<.995,"audible and no clipping "+key)
        foley.stop()
        await create_timer(.1).timeout
    foley.play("seat",Vector3(-1.7,0,-.6))
    var left:=await measure("left",.51)
    foley.stop()
    await create_timer(.1).timeout
    foley.play("seat",Vector3(1.7,0,-.6))
    var right:=await measure("right",.51)
    ck(left.x>left.y*1.15 and right.y>right.x*1.15,"reversed pan")
    foley.stop()
    await create_timer(.13).timeout
    foley.play("seat",Vector3(10.,0,-.6))
    var far_away:=await measure("beyond_room",.42)
    ck(far_away.z<.00005,"no chair at 10 metres")
    foley.stop()
    Score.mix({"music":4,"ambient":4,"effects":0})
    foley.play("click",Vector3(.1,0,-.99))
    var muted:=await measure("effects_off",.37)
    ck(muted.z<.00005 and not AudioServer.is_bus_mute(air) and not AudioServer.is_bus_mute(music),"independent effect mute")
    sound.cue("empty_bench")
    var theme:=await measure("bench_music",1.3)
    ck(theme.z>.002 and theme.z<.995 and sound.beds[sound.slot].bus==Score.MUSIC,"music on")
    sound.stop_street_cue()
    await create_timer(.14).timeout
    var closed:=await measure("menu",.48)
    ck(closed.z<.00005,"no tail")
    Score.mix({"music":0,"ambient":4,"effects":4})
    sound.cue("empty_bench")
    var no_music:=await measure("music_off",.85)
    ck(no_music.z<.00005,"music mute")
    screen.position=foley.drain.position+Vector3(0,1.1,1.)
    foley.drain.play(1.3)
    var wet:=await measure("gutter",.73)
    ck(wet.z>.0003 and wet.z<.995,"rain near gutter")
    # Repeat one span from one listening position, with and without canvas.
    var stage:=Node3D.new()
    root.add_child(stage)
    var porch:=Node3D.new()
    porch.name="StreetLife"
    stage.add_child(porch)
    var roof:=preload("res://scripts/sets/rain_awning.gd").new()
    roof.install(porch,true)
    var listener:={"player":screen,"modal":{"visible":false},"world":stage}
    screen.position=Vector3(10.36,1.52,9.202)
    foley.listen(listener,.5)
    foley.drain.play(1.3)
    await create_timer(.19).timeout
    var bare:=await measure("outside_canvas",.78)
    roof.toggle()
    for i in 24: foley.listen(listener,1./60.)
    ck(is_equal_approx(foley.drain.volume_db,-15.),"sheltered rain level")
    foley.drain.play(1.3)
    await create_timer(.19).timeout
    var under:=await measure("under_canvas",.78)
    var ratio:=Vector2(under.x,under.y).length()/maxf(.000001,Vector2(bare.x,bare.y).length())
    ck(under.z>.00005 and ratio>.29 and ratio<.62,"quieter rain under cover "+str(ratio))
    screen.position.x+=1.4
    foley.listen(listener,.5)
    ck(is_equal_approx(foley.drain.volume_db,-8.),"rain returns on leaving")
    stage.queue_free()
    foley.turn()
    foley.enter("ferry")
    sound.enter("ferry",false,false)
    ck(foley.ticks==0 and not foley.drain.playing and not foley.emitters[0].playing and not foley.emitters[1].playing,"transition stop")
    Score.mix({"music":0,"ambient":0,"effects":0})
    await create_timer(.12).timeout
    foley.play("cover",screen.position+Vector3(.11,0,-.36))
    var quiet:=await measure("all_off",.44)
    ck(quiet.z<.00005,"per-stem silence")
    for layer in [screen,foley,sound]: layer.queue_free()
    # Scene deletion runs on the main thread. Even paused/muted Ogg players
    # can be retained by the device thread for another mix after stop().
    # Reuse the private capture to observe new device buffers, not a number
    # of render frames. Keep the Master muted until the process has ended.
    await process_frame
    meter.clear_buffer()
    var needed:=ceili(AudioServer.get_mix_rate()*.08)
    var deadline:=Time.get_ticks_msec()+1200
    while meter.get_frames_available()<needed and Time.get_ticks_msec()<deadline:
        await process_frame
    ck(meter.get_frames_available()>=needed,"audio device drained after scene removal")
    AudioServer.remove_bus_effect(dest,0)
    for name in [Score.MUSIC,Score.AIR,Score.EFFECTS]:
        AudioServer.remove_bus(AudioServer.get_bus_index(name))
    AudioServer.remove_bus(dest)
    await process_frame
    print("V60_METER checks=",checks," failures=",fail)
    quit(1 if fail else 0)
