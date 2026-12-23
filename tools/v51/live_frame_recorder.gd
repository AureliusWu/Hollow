extends Node
## Capture only this game's native viewport and Master mix, never the desktop/mic.
var folder := ""
var start_us := 0
var last_us := 0
var stamps: Array[int] = []
var effect: AudioEffectRecord
var audio_slot := -1
var active := false
func begin(out: String) -> void:
    folder=out.path_join("frames")
    DirAccess.make_dir_recursive_absolute(folder)
    start_us=Time.get_ticks_usec()
    effect=AudioEffectRecord.new()
    effect.format=AudioStreamWAV.FORMAT_16_BITS
    audio_slot=AudioServer.get_bus_effect_count(0)
    AudioServer.add_bus_effect(0,effect)
    effect.set_recording_active(true)
    active=true
    RenderingServer.frame_post_draw.connect(frame_done)
    print("LIVE_CAPTURE_BEGIN sound_driver=",AudioServer.get_driver_name()," mix=",AudioServer.get_mix_rate()," size=",get_viewport().get_visible_rect().size)
func frame_done() -> void:
    if not active: return
    var now:=Time.get_ticks_usec()
    if now-last_us<33000:return
    var image:=get_viewport().get_texture().get_image()
    if image==null or image.is_empty():return
    var err:=image.save_jpg(folder.path_join("f%06d.jpg"%stamps.size()),.86)
    if err!=OK:return
    stamps.append(now-start_us)
    last_us=now
func finish() -> void:
    active=false
    if RenderingServer.frame_post_draw.is_connected(frame_done): RenderingServer.frame_post_draw.disconnect(frame_done)
    var end:=Time.get_ticks_usec()-start_us
    effect.set_recording_active(false)
    var recording:=effect.get_recording()
    var wave:=folder.get_base_dir().path_join("game-master.wav")
    var aud_error:=recording.save_to_wav(wave) if recording else ERR_CANT_CREATE
    AudioServer.remove_bus_effect(0,audio_slot)
    var f:=FileAccess.open(folder.path_join("frames.ffconcat"),FileAccess.WRITE)
    f.store_line("ffconcat version 1.0")
    for i in stamps.size():
        f.store_line("file 'f%06d.jpg'"%i)
        var next:=stamps[i+1] if (i+1)<stamps.size() else end
        f.store_line("duration %.6f"%(maxf(.001,(next-stamps[i])/1000000.0)))
    if not stamps.is_empty(): f.store_line("file 'f%06d.jpg'"%(stamps.size()-1))
    f.close()
    var j:=FileAccess.open(folder.get_base_dir().path_join("live-capture.json"),FileAccess.WRITE)
    j.store_string(JSON.stringify({"driver":AudioServer.get_driver_name(),"frames":stamps.size(),"first_frame_us":stamps.front(),"duration_us":end,"mix_rate":AudioServer.get_mix_rate(),"wav_error":aud_error,"wav_duration":recording.get_length() if recording else 0,"raw_stamps_us":stamps},"  "));j.close()
    print("LIVE_CAPTURE_DONE frames=",stamps.size()," duration_ms=",end/1000," wave=",aud_error)
