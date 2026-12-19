extends RefCounted
## Complete pending renderer work before the current scene releases its last
## references. Only needed on the multithreaded desktop Vulkan backend.
static func _marker() -> void:
    pass

static func finish() -> void:
    if not OS.has_feature("windows") or not OS.has_feature("hollow_msvc"):
        return
    if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus":
        return
    var start:=Time.get_ticks_msec()
    print_verbose("Hollow: renderer exit started")
    RenderingServer.force_sync()
    # Place the marker behind low-priority pipeline work. It indicates that
    # earlier queued jobs have been taken up, not that every GPU task has
    # completed. The renderer still performs the final synchronisation.
    var task:=WorkerThreadPool.add_task(_marker,false,"Hollow render drain")
    var status:=WorkerThreadPool.wait_for_task_completion(task)
    print_verbose("Hollow: renderer queue reached marker in ",Time.get_ticks_msec()-start," ms, status ",status)
