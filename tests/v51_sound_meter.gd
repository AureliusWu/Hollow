extends SceneTree
## Optional Windows output-path measurement. Captures only a private game bus before
## its muted Master. Never reads microphone/system loopback, touches OS volume, or opens a GPU window.
const Emitter = preload("res://scripts/sound/slice_emitter.gd")
const Air = preload("res://scripts/ambience.gd")
const Score = preload("res://scripts/sound/soundscape.gd")
var fail := 0
var checks := 0
var meter := AudioEffectCapture.new()
const BUS := "V51 private measurement"

func _initialize() -> void:
    AudioServer.set_bus_mute(0,true)
    run.call_deferred()

func ck(ok: bool, why: String) -> void:
    checks += 1
    if not ok:
        fail += 1
        push_error("V51_METER_FAIL " + why)

func measure(label: String, seconds: float) -> Vector3:
    meter.clear_buffer()
    await create_timer(seconds).timeout
    var count := meter.get_frames_available()
    var pcm := meter.get_buffer(count)
    var peak := 0.0
    var e := Vector2.ZERO
    for s in pcm:
        e.x += s.x*s.x; e.y += s.y*s.y
        peak = maxf(peak,maxf(absf(s.x),absf(s.y)))
    var values := Vector3(sqrt(e.x/maxi(1,count)),sqrt(e.y/maxi(1,count)),peak)
    print("V51_METER ",label," samples=",count," rms_L,R,peak=",values)
    ck(count > 4000,"nonempty private game mix "+label)
    return values

func run() -> void:
    print("V51_METER_DRIVER ",AudioServer.get_driver_name()," MasterMuted=",AudioServer.is_bus_mute(0))
    if AudioServer.get_driver_name()=="Dummy":
        push_error("No device-backed output available; skip physical output validation")
        quit(2);return
    AudioServer.add_bus()
    var bus := AudioServer.bus_count-1
    AudioServer.set_bus_name(bus,BUS)
    meter.buffer_length=2.4
    AudioServer.add_bus_effect(bus,meter)
    var stage := Node3D.new()
    root.add_child(stage)
    root.audio_listener_enable_3d = true
    var camera := Camera3D.new()
    stage.add_child(camera)
    camera.make_current()
    var player := Emitter.new()
    stage.add_child(player)
    player.bus = BUS
    player.select_zone("shop",false,true)
    camera.position = Emitter.FAN_MOTOR + Vector3(1.4,0,.5)
    await create_timer(.35).timeout
    var left := await measure("motor_on_listener_left",.56)
    camera.position = Emitter.FAN_MOTOR + Vector3(-1.4,0,.5)
    await create_timer(.35).timeout
    var right := await measure("motor_on_listener_right",.56)
    ck(left.x>left.y*1.10 and right.y>right.x*1.10 and minf(left.z,right.z)>.0003,"position flips stereo pan")
    camera.position = Emitter.FAN_MOTOR + Vector3(8,0,.5)
    await create_timer(.4).timeout
    var far_away := await measure("beyond_fan_radius",.42)
    ck(far_away.z<.00005,"no fan across unrelated room")
    camera.position = Emitter.TIN_CAP + Vector3(.15,.1,.6)
    player.select_zone("street",false,true)
    var rain := await measure("canopy_near",1.)
    ck(rain.z>.004 and rain.z<.98,"irregular cap droplets are present")
    player.select_zone("post",false,true)
    var tape := AudioStreamPlayer.new(); stage.add_child(tape); tape.bus = BUS
    tape.stream=Score.CUES.between_columns; tape.volume_db=-12; tape.play()
    var score := await measure("score_instrument",1.15)
    ck(score.z>.01 and score.z<.98,"new instrumental sound present")
    tape.stop()
    tape.stream=load("res://assets/sound/v51_ledger_leaf.wav"); tape.volume_db=-10; tape.play()
    var leaf := await measure("paper_leaf",.6)
    ck(leaf.z>.008 and leaf.z<.98,"new paper sound present")
    stage.queue_free()
    await process_frame
    AudioServer.remove_bus_effect(bus,0)
    AudioServer.remove_bus(bus)
    print("V51_METER_END checks=%d failures=%d (process master remained muted)"%[checks,fail])
    quit(1 if fail else 0)
