extends "res://tests/title.gd"
## Movie Maker renders the deck to a local file without using the system output.
func _test() -> void:
    if Engine.get_write_movie_path().is_empty():
        push_error("Use --write-movie and --fixed-fps 30 for this capture")
        quit(2)
        return
    title=load("res://scenes/title.tscn").instantiate()
    title.preview=true
    root.add_child(title)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    for i in 7: await process_frame
    await _key(KEY_TAB)
    await _key(KEY_TAB)
    await _key(KEY_ENTER)
    if title.stage!="listening":
        push_error("No music room")
        quit(1)
        return
    var deck=title.listening.player
    title.listening.rows[-1].grab_focus()
    await _key(KEY_ENTER)
    for i in 82: await process_frame
    _check(deck.has_output and deck.current==11 and deck.playing,"empty bench cue")
    _check(deck.position_seconds()>1. and deck.position_seconds()<5.,"advancing playhead")
    await _capture("08_street")
    print("LISTEN_CAPTURE track=",deck.current," seconds=",deck.position_seconds()," failed=",failed)
    await _key(KEY_ESCAPE)
    title.queue_free()
    await process_frame
    quit(1 if failed else 0)
