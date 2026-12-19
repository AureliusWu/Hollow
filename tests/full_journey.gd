extends SceneTree
func _initialize() -> void:
    var driver: Node = load("res://tests/journey_runner.gd").new()
    driver.full_case = true
    root.add_child.call_deferred(driver)
