extends Node
## Real filesystem failures plus a deterministic commit/rollback fault.
const Store = preload("res://scripts/save_store.gd")
const Game = preload("res://scripts/game.gd")
const BASE := "user://qa/persistence-v014"
const SAVE := BASE + "/case.json"
const BEFORE := {"found": ["poster", "ledger"], "finished": false}
const AFTER := {"found": ["poster", "ledger", "log"], "finished": false}
var checks: int = 0
var failed: bool = false

class CommitFailure extends Store:
    var block_rollback: bool = false
    func _rename(source: String, target: String) -> Error:
        if target.ends_with("/case.json") and (source.ends_with(".pending") or (block_rollback and source.ends_with(".rollback"))):
            return ERR_CANT_CREATE
        return super._rename(source, target)

func _ready() -> void:
    call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
    checks += 1
    if not ok:
        failed = true
        push_error("PERSISTENCE_FAILED: " + reason)

func _write(path: String, text: String) -> void:
    var file := FileAccess.open(path, FileAccess.WRITE)
    file.store_string(text)
    file.close()

func _clean(path: String) -> void:
    var absolute: String = ProjectSettings.globalize_path(path)
    if DirAccess.dir_exists_absolute(absolute):
        var dir := DirAccess.open(absolute)
        for child in dir.get_files():
            DirAccess.remove_absolute(absolute.path_join(child))
        for child in dir.get_directories():
            _clean(path.path_join(child))
    DirAccess.remove_absolute(absolute)

func _seed(store: RefCounted) -> void:
    _clean(BASE)
    _check(store.write_record(SAVE, BEFORE), "Seed initial investigation")

func _run() -> void:
    if OS.get_cmdline_user_args().has("--expect-export"):
        _check(not OS.has_feature("editor"), "Run from exported template, not source editor")
        var expected_version: String = ""
        for argument in OS.get_cmdline_user_args():
            if argument.begins_with("--expect-version="):
                expected_version = argument.trim_prefix("--expect-version=")
        var actual_version: String = str(ProjectSettings.get_setting("application/config/version"))
        _check(not expected_version.is_empty() and actual_version == expected_version,
            "Exported version identity: expected " + expected_version + ", got " + actual_version)
        if not failed:
            print("EXPORTED_PACKAGE_OK: " + actual_version)
    var store = Store.new(Game.EVIDENCE.keys(), Game.REQUIRED)
    var legacy := BASE + "/legacy.json"
    var previous := BASE + "/one.json"
    var two := BASE + "/two.json"
    _check(Store.CURRENT == "user://case01-v4.json" and Store.PREVIOUS == "user://case01-v3.json" and Store.V2 == "user://case01-v2.json" and Store.FIRST == "user://case01-v1.json" and Store.LEGACY == "user://case01-save.json", "distinct migration paths")
    _clean(BASE)
    _check(store.write_record(legacy, BEFORE), "Write isolated legacy fixture")
    var original := FileAccess.get_file_as_string(legacy)
    _check(Store.read_path(SAVE, previous, legacy) == legacy, "v0 can skip v1")
    _check(store.write_record(previous, AFTER), "create independent v1 slot")
    var one_bytes := FileAccess.get_file_as_string(previous)
    _check(Store.read_path(SAVE, previous, legacy) == previous, "v1 wins over v0")
    DirAccess.rename_absolute(ProjectSettings.globalize_path(previous), ProjectSettings.globalize_path(previous+".previous"))
    _check(Store.read_path(SAVE,previous,legacy) == previous and store.load_record(previous).get("data")==AFTER and store.recovered,"recognize v1 backup without a primary")
    DirAccess.rename_absolute(ProjectSettings.globalize_path(previous+".previous"), ProjectSettings.globalize_path(previous))
    var migrated := {"found":["poster","ledger","log","lab_envelope","quay_print"],"finished":false,"zone":"studio"}
    _check(Store.read_path(SAVE,two,previous,legacy)==previous,"v1 can skip v2")
    _check(store.write_record(two,migrated) and store.load_record(two).get("data")==migrated,"v2 studio and contact sheet")
    var bytes_two := FileAccess.get_file_as_bytes(two)
    _check(Store.read_path(SAVE,two,previous,legacy)==two,"v2 over earlier versions")
    DirAccess.rename_absolute(ProjectSettings.globalize_path(two),ProjectSettings.globalize_path(two+".previous"))
    _check(Store.read_path(SAVE,two,previous,legacy)==two and store.load_record(two).data==migrated and store.recovered,"fallback v2 backup")
    DirAccess.rename_absolute(ProjectSettings.globalize_path(two+".previous"),ProjectSettings.globalize_path(two))
    var lines: Dictionary=migrated.duplicate(true)
    lines.found.append_array(["wire_tag","wire_shop","wire_order","wire_strip","wire_radio"])
    lines.zone="post"
    _check(store.write_record(SAVE,lines) and store.load_record(SAVE).get("data")==lines,"v3 interruption at the punching desk")
    _check(Store.read_path(SAVE,two,previous,legacy)==SAVE,"v3 wins")
    lines.found.append_array(["wire_patch","wire_limit","wire_desk"])
    _check(store.write_record(SAVE,lines) and store.load_record(SAVE).get("data")==lines,"handover round trip")
    _write(SAVE,"[damaged")
    _check(store.load_record(SAVE).data.found.has("wire_strip") and store.recovered and Store.read_path(SAVE,two,previous,legacy)==SAVE,"v3 backup outranks v2")
    _check(FileAccess.get_file_as_bytes(two)==bytes_two,"2.0 unchanged")
    _check(FileAccess.get_file_as_string(previous) == one_bytes and FileAccess.get_file_as_string(legacy)==original,"read-only old slots")
    _clean(SAVE)
    _check(Store.read_path(SAVE,two,previous,legacy)==SAVE,"v3 backup without primary wins")
    _clean(SAVE+".previous")
    _check(Store.read_path(SAVE, legacy) == legacy, "Read old progression only before first current save")
    _check(store.write_record(SAVE, AFTER) and Store.read_path(SAVE, legacy) == SAVE, "Current saves win")
    _check(FileAccess.get_file_as_string(legacy) == original, "v0 file remains byte-for-byte unchanged")
    _write(SAVE, "damaged")
    _check(Store.read_path(SAVE, legacy) == SAVE, "Broken current slot never silently resumes an obsolete case")
    _write(SAVE, JSON.stringify({"found": [], "finished": false}))
    _check(Store.read_path(SAVE, legacy) == SAVE, "Intentional restart stays empty after upgrade")
    _seed(store)
    var prior: String = FileAccess.get_file_as_string(SAVE)
    _check(store.write_record(SAVE, AFTER), "Commit next investigation")
    _check(FileAccess.get_file_as_string(SAVE + ".previous") == prior, "Exact valid previous bytes")
    _write(SAVE, "{truncated")
    var record: Dictionary = store.load_record(SAVE)
    _check(record.get("data") == BEFORE and store.recovered, "Recover corrupt primary from valid backup")
    _check(store.write_record(SAVE, AFTER), "Save after recovery")
    _check(FileAccess.get_file_as_string(SAVE + ".previous") == prior, "Corrupt primary never overwrites valid backup")
    _write(SAVE, "{}")
    _check(store.load_record(SAVE).get("data") == BEFORE, "Reject structurally invalid JSON primary")
    _write(SAVE, "broken")
    _write(SAVE + ".previous", "broken too")
    _check(store.load_record(SAVE).is_empty(), "No invented progress from two corrupt records")
    _seed(store)
    DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE), ProjectSettings.globalize_path(SAVE + ".rollback"))
    _write(SAVE + ".pending", JSON.stringify(AFTER))
    _check(store.load_record(SAVE).get("data") == BEFORE and store.recovered, "Interrupted rotation restores committed rollback, ignores staging")
    _check(store.write_record(SAVE, AFTER), "Resume writing after interrupted rotation")
    _check(store.load_record(SAVE).get("data") == AFTER, "New committed session wins over old copies")
    _seed(store)
    _write(SAVE, JSON.stringify({"found": ["poster", "unknown", 42, "poster"], "finished": "true"}))
    _check(store.load_record(SAVE).get("data") == {"found": ["poster"], "finished": false}, "Legacy evidence filtering and completion guard")
    for suffix in [".pending", ".previous", ".previous.pending", ".rollback"]:
        _seed(store)
        DirAccess.make_dir_absolute(ProjectSettings.globalize_path(SAVE + suffix))
        var before: String = FileAccess.get_file_as_string(SAVE)
        _check(not store.write_record(SAVE, AFTER), "Blocked " + suffix + " must fail")
        _check(FileAccess.get_file_as_string(SAVE) == before, "Blocked " + suffix + " preserves primary")
    _seed(store)
    _write(BASE + "/blocked-parent", "file")
    _check(not store.write_record(BASE + "/blocked-parent/case.json", AFTER), "Parent file blocks save safely")
    _seed(store)
    var fault = CommitFailure.new(Game.EVIDENCE.keys(), Game.REQUIRED)
    _check(not fault.write_record(SAVE, AFTER), "Injected promotion failure reported")
    _check(store.load_record(SAVE).get("data") == BEFORE, "Promotion failure rolls primary back")
    fault.block_rollback = true
    _check(not fault.write_record(SAVE, AFTER), "Injected rollback failure reported")
    _check(store.load_record(SAVE).get("data") == BEFORE and store.recovered, "Failed rollback remains recoverable")
    # Exercise real game restart, scene/modal state, failure feedback and retry.
    _seed(store)
    var game: Node3D = load("res://scenes/main.tscn").instantiate()
    game.save_path = SAVE
    get_tree().root.add_child(game)
    await get_tree().process_frame
    game._close_modal()
    game._go_to("shop")
    var position: Vector3 = game.player.global_position
    game.collected["log"] = true # an unsaved clue must enter the restart backup too
    DirAccess.make_dir_absolute(ProjectSettings.globalize_path(SAVE + ".pending"))
    game._restart_case()
    _check(game.collected.has("log") and game.current_zone == "shop" and game.player.global_position == position, "Failed restart preserves in-memory progress and location")
    _check(game.modal.visible and not game.player.can_move and game.save_error != "", "Failed restart keeps a usable paused modal")
    game._menu()
    var retry: Button
    for button in game.modal.find_children("*", "Button", true, false):
        if button.text == "重试保存当前调查":
            retry = button
    _check(retry != null, "Failure offers explicit retry")
    _clean(SAVE + ".pending")
    if retry != null:
        retry.pressed.emit()
    var at_shop := AFTER.duplicate(true)
    at_shop["zone"] = "shop"
    at_shop["street_file"] = {"seen":["shop"]} # v4 preserves visits without awarding evidence.
    _check(game.save_error == "" and store.load_record(SAVE).get("data") == at_shop, "Menu retry persists unsaved clue and area")
    game._restart_case()
    _check(game.collected.is_empty() and not game.finished and game.current_zone == "street", "Successful restart resets only after commit")
    _check(store.load_record(SAVE).get("data") == {"found": [], "finished": false}, "Clean next session is committed")
    var backup: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE + ".previous"))
    _check(backup == at_shop, "Restart backup includes current unsaved clues and area")
    game.queue_free()
    await get_tree().process_frame
    _write(SAVE, "broken")
    game = load("res://scenes/main.tscn").instantiate()
    game.save_path = SAVE
    get_tree().root.add_child(game)
    await get_tree().process_frame
    _check(game.save_recovered and game.collected.has("log") and not game.photo_notice.visible and game.photo_notice.text.contains("恢复"), "Scene loads backup without superimposing notice on recovery dialog")
    _check(game.current_zone == "shop" and game.world.current_zone == "shop", "Recovered scene resumes at the saved area entrance")
    var recovery_dialog: bool = false
    for label in game.modal.find_children("*", "Label", true, false):
        if label.text == "调查记录已恢复":
            recovery_dialog = true
    _check(recovery_dialog, "Recovery explanation is inside the opening modal, not hidden behind it")
    if OS.get_cmdline_user_args().has("--expect-export"):
        await get_tree().process_frame
        await RenderingServer.frame_post_draw
        var image: Image = get_tree().root.get_texture().get_image()
        var capture: String = OS.get_executable_path().get_base_dir().path_join("../windows-qa/recovered-investigation.png")
        _check(image != null and not image.is_empty() and image.save_png(capture) == OK, "Rendered Windows EXE recovery screenshot")
    # A slow first draw or a long read used to consume the whole notice.
    game._advance_notice(30.0)
    game._close_modal()
    _check(game.photo_notice.visible, "Recovery notice follows dialog")
    _check(is_equal_approx(game.notice_seconds_left, 8.0), "The recovery caption keeps all eight seconds")
    game._advance_notice(3.0)
    game.hud.hide()
    game._advance_notice(20.0)
    game.hud.show()
    _check(is_equal_approx(game.notice_seconds_left, 5.0), "Hiding the HUD pauses a visible caption")
    game._message("复查", "复查")
    game._advance_notice(20.0)
    game._close_modal()
    _check(game.photo_notice.visible and is_equal_approx(game.notice_seconds_left, 5.0), "Reopening a dialog preserves remaining time")
    game._advance_notice(5.01)
    _check(not game.photo_notice.visible and game.notice_seconds_left == 0.0, "Caption expires after its visible duration")
    game._message("复查", "复查")
    game._close_modal()
    _check(not game.photo_notice.visible, "Expired caption never reappears")
    game._show_notice("复查", 4500)
    game.neighbors.enter("street", true)
    _check(not game.photo_notice.visible and game.notice_seconds_left == 0.0, "New zone discards notices from the previous one")
    game.queue_free()
    await get_tree().process_frame
    # A bad primary AND bad backups: leaving before play must never replace the originals.
    _seed(store)
    _write(SAVE, "historical bad bytes")
    _write(SAVE + ".previous", "also not a playable backup")
    var bad_bytes := FileAccess.get_file_as_bytes(SAVE)
    var old_bad_bytes := FileAccess.get_file_as_bytes(SAVE + ".previous")
    var quarantine := SAVE + ".damaged-" + FileAccess.get_sha256(SAVE)
    var old_quarantine := SAVE + ".previous.damaged-" + FileAccess.get_sha256(SAVE + ".previous")
    game = load("res://scenes/main.tscn").instantiate()
    game.save_path = SAVE
    get_tree().root.add_child(game)
    await get_tree().process_frame
    game._menu()
    var offers_retry := false
    for button in game.modal.find_children("*", "Button", true, false):
        if button.text == "重试保存当前调查":
            offers_retry = true
    _check(not offers_retry, "A load warning never offers to retry writing nonexistent progress")
    # The real title and quit handlers share this gate. Exercise it without
    # quitting the QA process or opening the player's real title/save directory.
    _check(game._save_before_leaving(), "Leaving with no attempted writes needs no retry")
    _check(FileAccess.get_file_as_bytes(SAVE) == bad_bytes and FileAccess.get_file_as_bytes(SAVE + ".previous") == old_bad_bytes, "Leaving without progress keeps every original byte in place")
    game.queue_free()
    await get_tree().process_frame
    game = load("res://scenes/main.tscn").instantiate()
    game.save_path = SAVE
    get_tree().root.add_child(game)
    await get_tree().process_frame
    # A conflicting archive must fail closed; never overwrite it or the live slot.
    _write(quarantine, "do not overwrite this file")
    game._investigate("poster")
    _check(not game.save_error.is_empty() and game.collected.has("poster"), "New clue retained in memory when original cannot be archived")
    _check(FileAccess.get_file_as_bytes(SAVE) == bad_bytes and FileAccess.get_file_as_string(quarantine) == "do not overwrite this file", "Conflicting archive and original both retained")
    _clean(quarantine)
    game._retry_save()
    _check(game.save_error.is_empty() and store.load_record(SAVE).get("data") == {"found":["poster"], "finished":false}, "First genuinely new clue persists on retry")
    _check(FileAccess.file_exists(quarantine) and FileAccess.get_file_as_bytes(quarantine) == bad_bytes, "Original damaged primary retained byte-for-byte outside the playable chain")
    _check(FileAccess.file_exists(old_quarantine) and FileAccess.get_file_as_bytes(old_quarantine) == old_bad_bytes, "Damaged previous retained even after later backup rotation")
    game.queue_free()
    await get_tree().process_frame
    var orphan := BASE + "/orphan.json"
    _write(orphan + ".rollback", "damaged rollback without primary")
    var orphan_game := Game.new()
    orphan_game.save_path = orphan
    orphan_game._load_save()
    _check(not orphan_game.load_warning.is_empty() and orphan_game.save_error.is_empty(), "Warn on an unreadable backup-only slot without offering a write retry")
    _check(orphan_game._save_before_leaving() and not FileAccess.file_exists(orphan), "Leaving an unreadable backup-only slot does not invent a new primary")
    orphan_game.free()
    _clean(BASE)
    if failed:
        get_tree().quit(1)
        return
    print("PERSISTENCE_OK: " + str(checks) + " filesystem, rollback, legacy, restart, retry and scene recovery checks")
    get_tree().quit(0)
