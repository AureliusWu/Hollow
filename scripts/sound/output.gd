extends RefCounted
## Godot Movie Maker renders PCM through Dummy, including on machines with
## a real audio device. Ordinary silent/headless tests still skip playback.
static func available() -> bool:
    return AudioServer.get_driver_name()!="Dummy" or not Engine.get_write_movie_path().is_empty()
