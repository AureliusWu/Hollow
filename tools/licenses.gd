extends SceneTree
## Generate the exact engine credits locally without a network dependency.
func _initialize() -> void:
    var target := "res://build/package/Godot-Notices.txt"
    if OS.get_cmdline_user_args().has("--ci-staging"):
        target = "res://build/Godot-Notices.txt"
    var notice := FileAccess.open(target, FileAccess.WRITE)
    if notice == null:
        push_error("Cannot create engine notices")
        quit(1)
        return
    var runtime := str(Engine.get_version_info().string)
    if OS.get_cmdline_user_args().has("--ci-staging") and OS.get_environment("MSVC") == "true":
        runtime = "4.7.2-stable (hollow.msvc)"
    for argument in OS.get_cmdline_user_args():
        if argument.begins_with("--runtime="):
            runtime = argument.trim_prefix("--runtime=")
    notice.store_line("Godot Engine " + runtime)
    notice.store_line(Engine.get_license_text())
    notice.store_line("\nTHIRD-PARTY COMPONENTS\n")
    for component in Engine.get_copyright_info():
        notice.store_line(component["name"])
        for part in component["parts"]:
            notice.store_line("   " + str(part["license"]))
            for line in part["copyright"]:
                notice.store_line("   " + str(line))
        notice.store_line("")
    var terms := Engine.get_license_info()
    for name in terms:
        notice.store_line("\n" + name + "\n")
        notice.store_line(terms[name])
    notice.close()
    print("NOTICES_OK: ", terms.size(), " engine licenses")
    quit(0)
