extends SceneTree
const Air = preload("res://scripts/ambience.gd")
func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var controller := Air.new()
    root.add_child(controller)
    var failed := false
    var exact := 0
    for zone in ["street","school","shop","post","radio","studio","ferry","shrine"]:
        var t := Time.get_ticks_usec()
        var old := Air._make_clip(zone,Air.LOOP_SECONDS,true)
        var old_us := Time.get_ticks_usec()-t
        t = Time.get_ticks_usec()
        var baked := load("res://assets/sound/rooms/"+zone+".res") as AudioStreamWAV
        var load_us := Time.get_ticks_usec()-t
        if baked == null or baked.format != old.format or baked.stereo != old.stereo or baked.mix_rate != old.mix_rate or baked.loop_mode != old.loop_mode or baked.loop_begin != old.loop_begin or baked.loop_end != old.loop_end:
            push_error("PCM or loop changed for "+zone)
            failed=true
            continue
        if baked.data == old.data:
            exact += 1
        elif OS.get_name() == "Windows" or baked.data.size() != old.data.size():
            push_error("Reference PCM did not match for "+zone)
            failed=true
        else:
            # libm rounding can differ by +/- one last bit on another OS.
            var reference := old.data
            var samples := baked.data
            for i in range(0,samples.size(),2):
                if absi(samples.decode_s16(i)-reference.decode_s16(i)) > 1:
                    push_error("PCM deviation exceeded 1 LSB for "+zone)
                    failed=true
                    break
        controller.play_zone(zone)
        if controller.ambient_player.stream != baked:
            push_error("Runtime did not use the baked loop for "+zone)
            failed=true
        print("ROOM_PCM ",zone," samples=",baked.loop_end," synthesis_ms=",old_us/1000.0," resource_load_ms=",load_us/1000.0)
    controller.queue_free()
    await process_frame
    if not failed:
        print("ROOM_BEDS_OK: 8 loop assets verified, ",exact," bit-identical, runtime identity and loop metadata")
    quit(1 if failed else 0)
