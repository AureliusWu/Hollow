extends SceneTree
## Headless scene fixture, not a recording, a hearing test or a genuine first-time player's route.
const Main = preload("res://scenes/main.tscn")
const Near = preload("res://scripts/sound/slice_emitter.gd")
const Score = preload("res://scripts/sound/soundscape.gd")
const FILES := [
    [Near.TIN, 7.1, true],
    [Near.FAN, 8.0, true],
    [preload("res://assets/sound/v51_ledger_leaf.wav"), .57, false],
    [Score.CUES.between_columns, 7.8, false]]
var checks := 0
var errors := 0

func _initialize() -> void:
    run.call_deferred()

func ck(result: bool, reason: String) -> void:
    checks += 1
    if not result:
        errors += 1
        push_error("V51_AUDIO_FAIL: "+reason)

func contains_text(parent: Node, value: String) -> bool:
    for label in parent.find_children("*","Label",true,false):
        if value in label.text: return true
    return false

func run() -> void:
    for entry in FILES:
        var wav: AudioStreamWAV = entry[0]
        ck(wav.mix_rate == 24000 and not wav.stereo and wav.format == AudioStreamWAV.FORMAT_16_BITS, "24kHz 16-bit mono source/import")
        ck(absf(wav.get_length()-entry[1])<.002,"duration")
        ck((wav.loop_mode == AudioStreamWAV.LOOP_FORWARD)==bool(entry[2]),"loop mode")
        ck(wav.data.decode_s16(0) == 0 and absi(wav.data.decode_s16(wav.data.size()-2))<64,"clean start/end")
    var n = Main.instantiate()
    n.persistence_enabled = false
    n.save_path = "user://qa/v51-route-audio-%d.json"%Time.get_ticks_usec()
    root.add_child(n)
    await process_frame
    n._close_modal()
    var fx = n.sound.near_field
    ck(fx.stream == Near.TIN and fx.position.is_equal_approx(Vector3(-4.55,2.20,12.0)),"at real notice board cap")
    ck(is_equal_approx(fx.max_distance,8.5) and fx.bus==Score.AIR,"rain is local + on ambience bus")
    n.sound.listen(true,true)
    ck(is_equal_approx(fx.volume_db,fx.target_gain-29.0),"falls back while listening")
    n.sound.listen(false,false)
    n._go_to("shop")
    ck(fx.stream == Near.FAN and fx.position.is_equal_approx(Vector3(.34,2.77,-1.71)),"at shop fan motor")
    ck(is_equal_approx(fx.max_distance,6.5),"indoor attenuation")
    Score.mix({"music":0,"ambient":0})
    ck(AudioServer.is_bus_mute(AudioServer.get_bus_index(Score.AIR)) and AudioServer.is_bus_mute(AudioServer.get_bus_index(Score.MUSIC)),"both buses muted")
    n._investigate("ledger")
    ck(n.collected.has("ledger") and contains_text(n.modal,"汽水"),"ledger can be understood with both buses muted")
    ck(n.ambience.foley_player.stream == FILES[2][0] and n.ambience.foley_player.bus==Score.AIR,"paper, not drawer, on muted air bus")
    ck(n.sound.tune == "between_columns" and n.sound.beds[n.sound.slot].bus == Score.MUSIC,"real ledger handling selects original theme once")
    n._close_modal()
    n.sound.cue("")
    n._investigate("ledger")
    ck(n.sound.tune=="" and n.collected.has("ledger"),"reread doesn't restart music")
    n._close_modal()
    n._go_to("post")
    ck(fx.stream == null and not fx.playing,"local spot does not follow to other rooms")
    n.sound.enter("shop",false,true)
    n.sound.ending("end_paper")
    n.sound.ledger_opened()
    ck(n.sound.tune=="carbon" and fx.stream==null,"cannot steal ending/restart environmental loop")
    n.sound.reset()
    ck(not n.sound.seen.has("ledger_score"),"new investigation resets transient marker")
    n.queue_free()
    await process_frame
    await process_frame
    print("V51_ROUTE_AUDIO checks=%d failures=%d driver=%s"%[checks,errors,AudioServer.get_driver_name()])
    quit(1 if errors else 0)
