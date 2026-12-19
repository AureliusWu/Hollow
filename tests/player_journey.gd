extends SceneTree
## CI and Windows package use the same keyboard/mouse route.
func _initialize() -> void:
    var runner: Node = load("res://tests/journey_runner.gd").new()
    root.add_child.call_deferred(runner)
