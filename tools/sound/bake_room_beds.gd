extends SceneTree
## Rebuild the project's own procedural source to small Godot audio resources.
## Only development uses the PCM generator. Never bake into personal saves.
const AIR = preload("res://scripts/ambience.gd")
const DIR := "res://assets/sound/rooms/"
const NAMES := ["street","school","shop","post","radio","studio","ferry","shrine"]
func _initialize() -> void:
    var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
    if err != OK:
        quit(1)
        return
    for zone in NAMES:
        var clip := AIR._make_clip(zone,AIR.LOOP_SECONDS,true)
        err = ResourceSaver.save(clip,DIR+zone+".res",ResourceSaver.FLAG_COMPRESS)
        if err != OK:
            push_error("Could not bake "+zone)
            quit(1)
            return
    print("ROOM_BEDS_BAKED: 8 original 4-second PCM loops")
    quit(0)
